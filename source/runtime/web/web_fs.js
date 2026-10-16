  /* The file system is in memory. The files of the page are in it from the start, and what the program writes is kept in the browser. */


  const ERRNO = {
    EPERM: 1, ENOENT: 2, EBADF: 9, EACCES: 13, EFAULT: 14, EEXIST: 17, ENOTDIR: 20, EISDIR: 21, EINVAL: 22,
    EMFILE: 24, ERANGE: 34, ENOTEMPTY: 39,
  };
  const ERRTEXT = {
    1: "Operation not permitted", 2: "No such file or directory", 9: "Bad file descriptor", 13: "Permission denied",
    14: "Bad address", 17: "File exists", 20: "Not a directory", 21: "Is a directory", 22: "Invalid argument",
    24: "Too many open files", 34: "Numerical result out of range", 39: "Directory not empty",
  };

  class FsError extends Error {
    constructor(errno) { super(ERRTEXT[errno] || "error " + errno); this.errno = errno; }
  }

  const HOME = "/home/web";
  const DIRS = { 0: HOME, 1: "/tmp", 2: HOME + "/.local/share", 3: HOME + "/.config", 4: HOME + "/.cache", 5: "/app" };
  const MAX_HANDLES = 64;

  const fs = {
    files: new Map(),     /* path -> { data: Uint8Array, size, mtime } */
    dirs: new Map(),      /* path -> Set of the names inside */
    cwd: "/",
    last: 0,
    handles: new Array(MAX_HANDLES).fill(null),
    listing: new Uint8Array(0),
    dirty: new Set(),
    db: null,
    timer: 0,

    init() {
      this.dirs.set("/", new Set());
      for (const k of Object.keys(DIRS)) { this.mkdirp(DIRS[k]); }
    },

    /* An absolute path without `.`, `..` or repeated slashes. */
    resolve(path) {
      const parts = [];
      const all = (path.charAt(0) === "/" ? path : this.cwd + "/" + path).split("/");
      for (const p of all) {
        if (p === "" || p === ".") { continue; }
        if (p === "..") { parts.pop(); } else { parts.push(p); }
      }
      return "/" + parts.join("/");
    },

    parent(path) {
      const i = path.lastIndexOf("/");
      return i <= 0 ? "/" : path.slice(0, i);
    },

    name(path) { return path.slice(path.lastIndexOf("/") + 1); },

    kind(path) { return this.files.has(path) ? 1 : this.dirs.has(path) ? 2 : 0; },

    mkdirp(path) {
      if (this.dirs.has(path)) { return; }
      const up = this.parent(path);
      this.mkdirp(up);
      this.dirs.get(up).add(this.name(path));
      this.dirs.set(path, new Set());
    },

    /* The file at path, made empty when it does not exist and create is set. */
    file(path, create) {
      let f = this.files.get(path);
      if (f) { return f; }
      if (this.dirs.has(path)) { throw new FsError(ERRNO.EISDIR); }
      if (!create) { throw new FsError(ERRNO.ENOENT); }
      const up = this.parent(path);
      if (!this.dirs.has(up)) { throw new FsError(this.files.has(up) ? ERRNO.ENOTDIR : ERRNO.ENOENT); }
      f = { data: new Uint8Array(64), size: 0, mtime: Date.now() };
      this.files.set(path, f);
      this.dirs.get(up).add(this.name(path));
      this.touched(path);
      return f;
    },

    /* Makes the file the given bytes, for the files of the page. */
    put(path, bytes) {
      this.mkdirp(this.parent(path));
      const f = this.file(path, true);
      f.data = bytes;
      f.size = bytes.length;
    },

    reserve(f, size) {
      if (size <= f.data.length) { return; }
      const grown = new Uint8Array(Math.max(size, f.data.length * 2));
      grown.set(f.data.subarray(0, f.size));
      f.data = grown;
    },

    /* Writes at pos, filling with zeros what lies between the end of the file and pos. */
    write(f, pos, bytes) {
      this.reserve(f, pos + bytes.length);
      if (pos > f.size) { f.data.fill(0, f.size, pos); }
      f.data.set(bytes, pos);
      f.size = Math.max(f.size, pos + bytes.length);
      f.mtime = Date.now();
    },

    truncate(f) { f.size = 0; f.mtime = Date.now(); },

    mkdir(path) {
      if (this.kind(path)) { throw new FsError(ERRNO.EEXIST); }
      const up = this.parent(path);
      if (!this.dirs.has(up)) { throw new FsError(this.files.has(up) ? ERRNO.ENOTDIR : ERRNO.ENOENT); }
      this.dirs.get(up).add(this.name(path));
      this.dirs.set(path, new Set());
      this.touched(path);
    },

    remove(path) {
      if (this.files.has(path)) {
        this.files.delete(path);
      } else if (this.dirs.has(path)) {
        if (path === "/") { throw new FsError(ERRNO.EPERM); }
        if (this.dirs.get(path).size) { throw new FsError(ERRNO.ENOTEMPTY); }
        this.dirs.delete(path);
      } else {
        throw new FsError(ERRNO.ENOENT);
      }
      this.dirs.get(this.parent(path)).delete(this.name(path));
      this.touched(path);
    },

    rename(from, to) {
      const kind = this.kind(from);
      if (!kind) { throw new FsError(ERRNO.ENOENT); }
      if (from === to) { return; }
      if (kind === 2 && (to + "/").startsWith(from + "/")) { throw new FsError(ERRNO.EINVAL); }
      const up = this.parent(to);
      if (!this.dirs.has(up)) { throw new FsError(ERRNO.ENOENT); }
      const there = this.kind(to);
      if (there === 2 && kind === 1) { throw new FsError(ERRNO.EISDIR); }
      if (there === 1 && kind === 2) { throw new FsError(ERRNO.ENOTDIR); }
      if (there === 2 && this.dirs.get(to).size) { throw new FsError(ERRNO.ENOTEMPTY); }
      if (there) { this.remove(to); }
      if (kind === 1) {
        this.files.set(to, this.files.get(from));
        this.files.delete(from);
      } else {
        for (const p of [...this.dirs.keys()]) {
          if (p === from || p.startsWith(from + "/")) { this.dirs.set(to + p.slice(from.length), this.dirs.get(p)); this.dirs.delete(p); }
        }
        for (const p of [...this.files.keys()]) {
          if (p.startsWith(from + "/")) { this.files.set(to + p.slice(from.length), this.files.get(p)); this.files.delete(p); this.touched(to + p.slice(from.length)); this.touched(p); }
        }
      }
      this.dirs.get(this.parent(from)).delete(this.name(from));
      this.dirs.get(up).add(this.name(to));
      this.touched(from);
      this.touched(to);
    },

    list(path) {
      const names = this.dirs.get(path);
      if (!names) { throw new FsError(this.files.has(path) ? ERRNO.ENOTDIR : ERRNO.ENOENT); }
      return [...names].sort();
    },

    /* What the program wrote is kept in IndexedDB and comes back on the next visit. */

    touched(path) {
      if (path === "/tmp" || path.startsWith("/tmp/") || path.startsWith("/app/")) { return; }
      this.dirty.add(path);
      if (!this.timer) { this.timer = setTimeout(() => this.flush(), 300); }
    },

    open() {
      return new Promise((resolve) => {
        if (!window.indexedDB) { resolve(null); return; }
        let request;
        try { request = indexedDB.open("cherry:" + location.pathname, 1); } catch (e) { resolve(null); return; }
        request.onupgradeneeded = () => { request.result.createObjectStore("fs"); };
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => resolve(null);
        request.onblocked = () => resolve(null);
      });
    },

    async restore() {
      this.db = await this.open();
      if (!this.db) { return; }
      await new Promise((resolve) => {
        const store = this.db.transaction("fs", "readonly").objectStore("fs");
        const keys = store.getAllKeys();
        const values = store.getAll();
        store.transaction.oncomplete = () => {
          for (let i = 0; i < keys.result.length; i++) {
            const path = keys.result[i], v = values.result[i];
            if (v && v.dir) { this.mkdirp(path); }
            else if (v && v.data) { this.put(path, new Uint8Array(v.data)); this.files.get(path).mtime = v.mtime; }
          }
          this.dirty.clear();
          resolve();
        };
        store.transaction.onerror = () => resolve();
        store.transaction.onabort = () => resolve();
      });
    },

    flush() {
      this.timer = 0;
      if (!this.db || !this.dirty.size) { this.dirty.clear(); return; }
      const paths = [...this.dirty];
      this.dirty.clear();
      try {
        const store = this.db.transaction("fs", "readwrite").objectStore("fs");
        for (const p of paths) {
          const f = this.files.get(p);
          if (f) { store.put({ data: f.data.slice(0, f.size).buffer, mtime: f.mtime }, p); }
          else if (this.dirs.has(p)) { store.put({ dir: true }, p); }
          else { store.delete(p); }
        }
      } catch (e) { console.warn("cherry: could not save files:", e); }
    },
  };

  /* Runs a file system call: its result, or -1 with the reason kept for fs_errno. */
  function fsCall(fn) {
    try { return fn(); } catch (e) {
      if (e instanceof FsError) { fs.last = e.errno; return -1; }
      throw e;
    }
  }

  function fitsMemory(dst, n) { return dst >= 0 && n >= 0 && dst + n <= view().length; }

  function putText(dst, cap, text) {
    const bytes = encoder.encode(text);
    if (!fitsMemory(dst, cap)) { throw new FsError(ERRNO.EFAULT); }
    if (bytes.length > cap) { throw new FsError(ERRNO.ERANGE); }
    view().set(bytes, dst);
    return bytes.length;
  }

  function putBytes(dst, cap, bytes) {
    if (!fitsMemory(dst, cap)) { throw new FsError(ERRNO.EFAULT); }
    const n = Math.min(bytes.length, cap);
    view().set(bytes.subarray(0, n), dst);
    return n;
  }

  function handleOf(h) {
    const handle = fs.handles[h | 0];
    if (!(h >= 1) || !handle) { throw new FsError(ERRNO.EBADF); }
    return handle;
  }

  const fsNatives = {
    fs_errno: () => fs.last,
    fs_strError: (code, dst, cap) => fsCall(() => putText(dst, cap, ERRTEXT[code] || "Unknown error " + code)),
    fs_kind: (path) => { const p = fs.resolve(cstr(path)); const k = fs.kind(p); if (!k) { fs.last = ERRNO.ENOENT; } return k; },
    fs_size: (path) => fsCall(() => fs.file(fs.resolve(cstr(path)), false).size),
    fs_mtime: (path) => fsCall(() => {
      const p = fs.resolve(cstr(path));
      if (fs.dirs.has(p)) { return 0; }
      return Math.floor(fs.file(p, false).mtime / 1000) * 1000;
    }),
    fs_read: (path, dst, cap) => fsCall(() => {
      if (!fitsMemory(dst, cap)) { throw new FsError(ERRNO.EFAULT); }
      const f = fs.file(fs.resolve(cstr(path)), false);
      return putBytes(dst, cap, f.data.subarray(0, f.size));
    }),
    fs_write: (path, src, n, append) => fsCall(() => {
      if (!fitsMemory(src, n)) { throw new FsError(ERRNO.EFAULT); }
      const p = fs.resolve(cstr(path));
      const f = fs.file(p, true);
      if (!append) { fs.truncate(f); }
      fs.write(f, f.size, view().slice(src, src + n));
      fs.touched(p);
      return n;
    }),
    fs_mkdir: (path) => fsCall(() => { fs.mkdir(fs.resolve(cstr(path))); return 0; }),
    fs_remove: (path) => fsCall(() => { fs.remove(fs.resolve(cstr(path))); return 0; }),
    fs_rename: (from, to) => fsCall(() => { fs.rename(fs.resolve(cstr(from)), fs.resolve(cstr(to))); return 0; }),
    fs_touch: (path, ms) => fsCall(() => {
      const p = fs.resolve(cstr(path));
      if (!fs.kind(p)) { throw new FsError(ERRNO.ENOENT); }
      if (fs.files.has(p)) { fs.files.get(p).mtime = ms; fs.touched(p); }
      return 0;
    }),
    fs_list: (path) => fsCall(() => {
      const names = fs.list(fs.resolve(cstr(path)));
      fs.listing = encoder.encode(names.map((n) => n + "\n").join(""));
      return fs.listing.length;
    }),
    fs_listRead: (dst, cap) => fsCall(() => {
      if (fs.listing.length > cap) { throw new FsError(ERRNO.ERANGE); }
      return putBytes(dst, cap, fs.listing);
    }),
    fs_getCwd: (dst, cap) => fsCall(() => putText(dst, cap, fs.cwd)),
    fs_chdir: (path) => fsCall(() => {
      const p = fs.resolve(cstr(path));
      if (!fs.dirs.has(p)) { throw new FsError(fs.files.has(p) ? ERRNO.ENOTDIR : ERRNO.ENOENT); }
      fs.cwd = p;
      return 0;
    }),
    fs_realPath: (path, dst, cap) => fsCall(() => {
      const p = fs.resolve(cstr(path));
      if (!fs.kind(p)) { throw new FsError(ERRNO.ENOENT); }
      return putText(dst, cap, p);
    }),
    fs_dir: (which, dst, cap) => fsCall(() => {
      if (!(which in DIRS)) { throw new FsError(ERRNO.EINVAL); }
      return putText(dst, cap, DIRS[which]);
    }),
    fs_open: (path, mode) => fsCall(() => {
      mode = mode | 0;
      if (mode < 0 || mode > 3) { throw new FsError(ERRNO.EINVAL); }
      const p = fs.resolve(cstr(path));
      const f = fs.file(p, mode !== 0);
      if (mode === 1) { fs.truncate(f); fs.touched(p); }
      for (let i = 1; i < MAX_HANDLES; i++) {
        if (!fs.handles[i]) { fs.handles[i] = { path: p, file: f, pos: 0, mode }; return i; }
      }
      throw new FsError(ERRNO.EMFILE);
    }),
    fs_handleRead: (h, dst, n) => fsCall(() => {
      const handle = handleOf(h);
      if (!fitsMemory(dst, n)) { throw new FsError(ERRNO.EFAULT); }
      const f = handle.file;
      const got = Math.max(0, Math.min(n, f.size - handle.pos));
      view().set(f.data.subarray(handle.pos, handle.pos + got), dst);
      handle.pos += got;
      return got;
    }),
    fs_handleWrite: (h, src, n) => fsCall(() => {
      const handle = handleOf(h);
      if (!fitsMemory(src, n)) { throw new FsError(ERRNO.EFAULT); }
      if (handle.mode === 0) { throw new FsError(ERRNO.EBADF); }
      if (handle.mode === 2) { handle.pos = handle.file.size; }
      fs.write(handle.file, handle.pos, view().slice(src, src + n));
      handle.pos += n;
      fs.touched(handle.path);
      return n;
    }),
    fs_handleSeek: (h, pos) => fsCall(() => { handleOf(h).pos = pos; return 0; }),
    fs_handleTell: (h) => fsCall(() => handleOf(h).pos),
    fs_handleSize: (h) => fsCall(() => handleOf(h).file.size),
    fs_handleFlush: (h) => fsCall(() => { handleOf(h); return 0; }),
    fs_handleClose: (h) => fsCall(() => { handleOf(h); fs.handles[h | 0] = null; return 0; }),
  };
