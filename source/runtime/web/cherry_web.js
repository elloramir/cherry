/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

/* The web runtime: loads the module and gives it what the desktop runtime gives it, with the browser instead of sokol and the driver:
** the natives of the language (numbers, math, time), a file system in memory (the files of the page, and what the program writes, kept in
** IndexedDB), the window (a canvas, the keyboard, the mouse) and OpenGL ES 3 (WebGL 2). The same module runs here and on the desktop.
**
**   Cherry.start({ wasm: "game.wasm", title: "game", files: [["assets/a.png", 1234], ...] })
*/
(function () {
  "use strict";

  const CALLBACK = { INIT: 0, FRAME: 1, EVENT: 2, CLOSE: 3, RESIZE: 4, FOCUS: 5, CLOSE_REQUEST: 6, DROP: 7 };

  /* ---- the page: the canvas and what is shown around it ---- */

  const ui = {
    canvas: null, status: null, bar: null, fill: null, message: null,
    init() {
      this.canvas = document.getElementById("cherry-canvas");
      this.status = document.getElementById("cherry-status");
      this.bar = document.getElementById("cherry-bar");
      this.fill = document.getElementById("cherry-fill");
      this.message = document.getElementById("cherry-message");
    },
    loading(text, fraction) {
      if (this.status) { this.status.hidden = false; this.status.firstElementChild.textContent = text; }
      if (this.bar) { this.bar.hidden = fraction === undefined; }
      if (this.fill && fraction !== undefined) { this.fill.style.width = Math.round(Math.max(0, Math.min(1, fraction)) * 100) + "%"; }
    },
    ready() { if (this.status) { this.status.hidden = true; } },
    /* a text over the canvas: the program ended, or failed */
    say(text, failed) {
      if (!this.message) { return; }
      this.message.textContent = text;
      this.message.hidden = false;
      this.message.className = failed ? "failed" : "";
    },
  };

  /* ---- memory ---- */

  let memory = null;
  let u8 = null, dv = null;
  const decoder = new TextDecoder("utf-8");
  const encoder = new TextEncoder();

  /* the views are made again when the memory grows (its buffer is replaced) */
  function view() {
    if (u8 === null || u8.buffer !== memory.buffer) {
      u8 = new Uint8Array(memory.buffer);
      dv = new DataView(memory.buffer);
    }
    return u8;
  }

  function cstr(ptr) {
    const m = view();
    ptr >>>= 0;
    let end = m.indexOf(0, ptr);
    if (end < 0) { end = m.length; }
    return decoder.decode(m.subarray(ptr, end));
  }

  /* copies a text to `dst` (room for `cap` bytes, NUL included) and returns its length; with no room, only the length of the text */
  function copyText(text, dst, cap) {
    const bytes = encoder.encode(text || "");
    dst >>>= 0;
    if (cap < 1 || !dst) { return bytes.length; }
    const m = view();
    if (dst >= m.length) { return 0; }
    if (dst + cap > m.length) { cap = m.length - dst; }
    const n = Math.min(bytes.length, cap - 1);
    m.set(bytes.subarray(0, n), dst);
    m[dst + n] = 0;
    return n;
  }

  /* views of the memory as numbers, for the calls of OpenGL that take an array */
  function f32(ptr, n) {
    view();
    if ((ptr & 3) === 0) { return new Float32Array(memory.buffer, ptr, n); }
    return new Float32Array(u8.slice(ptr, ptr + n * 4).buffer);
  }

  /* ---- the numbers of the language ---- */

  function isSpace(c) { return c === " " || c === "\t" || c === "\n" || c === "\r"; }

  const NUMBER_PREFIX = /^[+-]?(?:\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)/;

  /* the number a string starts with, as strtod reads it: returns [value, length] or null */
  function strtod(s) {
    const inf = /^([+-]?)Infinity/.exec(s);
    if (inf) { return [inf[1] === "-" ? -Infinity : Infinity, inf[0].length]; }
    const m = NUMBER_PREFIX.exec(s);
    return m ? [Number(m[0]), m[0].length] : null;
  }

  function trimStart(s) { let i = 0; while (i < s.length && isSpace(s[i])) { i++; } return s.slice(i); }

  function parseFloatText(text) {
    const s = trimStart(text);
    if (s.startsWith("Infinity")) { return Infinity; }
    if (s.startsWith("-Infinity")) { return -Infinity; }
    if (!/^[0-9.+-]/.test(s)) { return NaN; }
    const r = strtod(s);
    return r ? r[0] : NaN;
  }

  function toNumberText(text) {
    const s = trimStart(text);
    if (!s) { return 0; }
    if (s.startsWith("Infinity") || s.startsWith("+Infinity")) { return Infinity; }
    if (s.startsWith("-Infinity")) { return -Infinity; }
    let v, rest;
    if (s[0] === "0" && (s[1] === "x" || s[1] === "X")) {
      const m = /^[0-9a-fA-F]*/.exec(s.slice(2))[0];
      if (!m) { return NaN; }
      v = parseInt(m, 16);
      rest = s.slice(2 + m.length);
    } else {
      if (!/^[0-9.+-]/.test(s)) { return NaN; }
      const r = strtod(s);
      if (!r) { return NaN; }
      v = r[0];
      rest = s.slice(r[1]);
    }
    return trimStart(rest) ? NaN : v;
  }

  function parseIntText(text, radix) {
    let s = trimStart(text), neg = false, digits = 0, v = 0, i = 0;
    radix = radix | 0;
    if (s[i] === "-") { neg = true; i++; } else if (s[i] === "+") { i++; }
    if ((radix === 0 || radix === 16) && s[i] === "0" && (s[i + 1] === "x" || s[i + 1] === "X")) { i += 2; radix = 16; }
    if (radix === 0) { radix = 10; }
    if (radix < 2 || radix > 36) { return NaN; }
    for (;; i++) {
      const c = s.charCodeAt(i);
      let d;
      if (c >= 48 && c <= 57) { d = c - 48; }
      else if (c >= 97 && c <= 122) { d = c - 97 + 10; }
      else if (c >= 65 && c <= 90) { d = c - 65 + 10; }
      else { break; }
      if (d >= radix) { break; }
      v = v * radix + d;
      digits++;
    }
    if (!digits) { return NaN; }
    return neg ? -v : v;
  }

  /* %e as C prints it: an exponent of at least two digits */
  function formatE(v, digits) {
    return v.toExponential(digits).replace(/e([+-])(\d)$/, "e$10$2");
  }

  /* %.{p}g as C prints it: the shortest of %f and %e, without the zeros at the end */
  function formatG(v, p) {
    if (v === 0) { return "0"; }
    const x = parseInt(v.toExponential(p - 1).split("e")[1], 10);
    if (x < -4 || x >= p) {
      return formatE(v, p - 1).replace(/(\.\d*?)0+e/, "$1e").replace(/\.e/, "e");
    }
    const s = v.toFixed(Math.max(0, p - 1 - x));
    return s.indexOf(".") >= 0 ? s.replace(/\.?0+$/, "") : s;
  }

  /* number -> text the way ActionScript prints it: the shortest text that reads back to the same number */
  function numberText(v) {
    if (v !== v) { return "NaN"; }
    if (v === 0) { return "0"; }
    return String(v);
  }

  function formatNumber(mode, v, digits) {
    if (mode === 0) { return numberText(v); }
    if (v !== v) { return "NaN"; }
    if (v === Infinity || v === -Infinity) { return String(v); }
    digits = digits | 0;
    if (mode === 1) {
      digits = Math.max(0, Math.min(20, digits));
      return v > 1e21 || v < -1e21 ? numberText(v) : v.toFixed(digits);
    }
    if (mode === 2) { return formatG(v, Math.max(1, Math.min(21, digits))); }
    return formatE(v, Math.max(0, Math.min(20, digits)));
  }

  /* ---- the file system: in memory, with what the program writes kept in the browser ---- */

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

    /* an absolute path with no `.`, `..` or repeated slashes */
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

    /* the file at `path`; with `create`, one that is made empty when it does not exist */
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

    /* the file is the bytes it is given (for the files of the page) */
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

    /* writes the bytes at `pos`, filling with zeros what lies between the end of the file and `pos` */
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

    /* ---- what the program wrote is kept in IndexedDB, and comes back with the next visit ---- */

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

  /* runs a file system call: its number, or -1 and the reason for `fs_errno` */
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

  /* ---- the window ---- */

  const win = {
    used: false, ready: false, failed: false, stopped: false,
    title: "cherry", width: 960, height: 540,
    keys: new Uint8Array(512), keysPressed: new Uint8Array(512), keysReleased: new Uint8Array(512),
    mouse: new Uint8Array(8), mousePressed: new Uint8Array(8), mouseReleased: new Uint8Array(8),
    mx: 0, my: 0, wx: 0, wy: 0, mdx: 0, mdy: 0,
    chars: [], events: 0,
    focused: true, minimized: false, vsync: true, targetFps: 0, cancelClose: false,
    hidden: false, cursor: 0, locked: false, wantLock: null, wantFullscreen: false,
    started: 0, fps: 0, fpsSince: 0, fpsFrames: 0,
    frameStart: 0, delta: 0, frameEnd: 0, lastCb: 0, lastIdle: 0, lastEvents: 0, frames: 0,
    clipboard: "", dropped: [],
    quitRequested: false, depth: 0, raf: 0, dpr: 1,
  };

  let instance = null, dispatch = null;

  /* calls the callback of the program; it says it ended with an exception (which it printed) by returning 1 */
  function callback(which) {
    if (!dispatch || !win.used || win.failed || win.stopped) { return; }
    let status = 0;
    win.depth++;
    try { status = dispatch(which); } catch (e) { win.depth--; fail(e); return; }
    win.depth--;
    if (status) { fail(null); return; }
    if (win.depth === 0) { processQuit(); }
  }

  let lastError = "";

  function fail(error) {
    win.failed = true;
    cancelAnimationFrame(win.raf);
    const text = lastError || (error && error.message) || "uncaught exception";
    console.error("cherry: the program stopped:", error || text);
    ui.say(text, true);
  }

  function processQuit() {
    if (!win.quitRequested) { return; }
    win.quitRequested = false;
    win.cancelClose = false;
    win.events++;
    callback(CALLBACK.EVENT);
    callback(CALLBACK.CLOSE_REQUEST);
    if (win.cancelClose || win.failed) { return; }
    shutdown("closed");
  }

  function shutdown(why) {
    if (win.stopped) { return; }
    callback(CALLBACK.CLOSE);
    win.stopped = true;
    cancelAnimationFrame(win.raf);
    fs.flush();
    if (document.fullscreenElement) { document.exitFullscreen().catch(() => {}); }
    ui.say(why === "closed" ? "The program closed. Reload the page to run it again." : why, false);
  }

  /* the keys, in the codes of Keyboard (GLFW layout, as the desktop runtime has them) */
  const KEYS = {
    Escape: 27, Enter: 13, Tab: 9, Backspace: 8, Insert: 45, Delete: 46, ArrowRight: 39, ArrowLeft: 37, ArrowDown: 40, ArrowUp: 38,
    PageUp: 33, PageDown: 34, Home: 36, End: 35, CapsLock: 20, ScrollLock: 145, NumLock: 144, Pause: 19,
    NumpadDecimal: 110, NumpadDivide: 111, NumpadMultiply: 106, NumpadSubtract: 109, NumpadAdd: 107, NumpadEnter: 13,
    ShiftLeft: 16, ShiftRight: 16, ControlLeft: 17, ControlRight: 17, AltLeft: 18, AltRight: 18, MetaLeft: 91, MetaRight: 92,
    Space: 32, Quote: 39, Comma: 44, Minus: 45, Period: 46, Slash: 47, Semicolon: 59, Equal: 61,
    BracketLeft: 91, Backslash: 92, BracketRight: 93, Backquote: 96,
  };
  for (let i = 0; i < 26; i++) { KEYS["Key" + String.fromCharCode(65 + i)] = 65 + i; }
  for (let i = 0; i < 10; i++) { KEYS["Digit" + i] = 48 + i; KEYS["Numpad" + i] = 96 + i; }
  for (let i = 1; i <= 12; i++) { KEYS["F" + i] = 111 + i; }

  const CURSORS = ["default", "default", "text", "crosshair", "pointer", "ew-resize", "ns-resize", "nwse-resize", "nesw-resize", "move", "not-allowed"];

  function perfNow() { return performance.now(); }

  function canvasSize() {
    const rect = ui.canvas.getBoundingClientRect();
    win.dpr = window.devicePixelRatio || 1;
    return [Math.max(1, Math.round(rect.width * win.dpr)), Math.max(1, Math.round(rect.height * win.dpr))];
  }

  /* the canvas has as many pixels as the page shows it with */
  function fitCanvas() {
    const [w, h] = canvasSize();
    if (w === ui.canvas.width && h === ui.canvas.height) { return false; }
    ui.canvas.width = w;
    ui.canvas.height = h;
    return true;
  }

  function toCanvas(e) {
    const rect = ui.canvas.getBoundingClientRect();
    win.mx = (e.clientX - rect.left) * ui.canvas.width / Math.max(1, rect.width);
    win.my = (e.clientY - rect.top) * ui.canvas.height / Math.max(1, rect.height);
  }

  /* an event that was handled: the program is told of it */
  function event() {
    win.events++;
    callback(CALLBACK.EVENT);
  }

  /* what the browser lets only a gesture do is done at the next one */
  function gesture() {
    if (win.wantFullscreen) {
      win.wantFullscreen = false;
      if (document.fullscreenElement) { document.exitFullscreen().catch(() => {}); }
      else if (ui.canvas.requestFullscreen) { ui.canvas.requestFullscreen().catch(() => {}); }
    }
    if (win.wantLock !== null) {
      const want = win.wantLock;
      win.wantLock = null;
      if (want && document.pointerLockElement !== ui.canvas) { ui.canvas.requestPointerLock(); }
      else if (!want && document.pointerLockElement) { document.exitPointerLock(); }
    }
  }

  function addInput() {
    const canvas = ui.canvas;
    const MOUSE_BUTTON = [0, 2, 1];

    window.addEventListener("keydown", (e) => {
      if (!win.ready) { return; }
      const code = KEYS[e.code];
      if (code !== undefined) {
        win.keys[code & 511] = 1;
        if (!e.repeat) { win.keysPressed[code & 511] = 1; }
      }
      if (e.key && !e.ctrlKey && !e.metaKey) {
        const chars = Array.from(e.key);
        if (chars.length === 1) {
          const c = chars[0].codePointAt(0);
          if (c >= 32 && c !== 127 && win.chars.length < 64) { win.chars.push(c); }
        }
      }
      if ((e.ctrlKey || e.metaKey) && e.code === "KeyV" && navigator.clipboard && navigator.clipboard.readText) {
        navigator.clipboard.readText().then((t) => { win.clipboard = t; }, () => {});
      }
      gesture();
      event();
      const browser = e.ctrlKey || e.metaKey || e.code === "F5" || e.code === "F11" || e.code === "F12";
      if (!browser && (code !== undefined || e.key === "Tab")) { e.preventDefault(); }
    });

    window.addEventListener("keyup", (e) => {
      if (!win.ready) { return; }
      const code = KEYS[e.code];
      if (code !== undefined) {
        win.keys[code & 511] = 0;
        win.keysReleased[code & 511] = 1;
      }
      gesture();
      event();
    });

    window.addEventListener("paste", (e) => {
      if (e.clipboardData) { win.clipboard = e.clipboardData.getData("text") || win.clipboard; }
    });

    canvas.addEventListener("pointerdown", (e) => {
      if (!win.ready) { return; }
      const b = e.pointerType === "mouse" ? (MOUSE_BUTTON[e.button] !== undefined ? MOUSE_BUTTON[e.button] : 0) : 0;
      try { canvas.setPointerCapture(e.pointerId); } catch (err) { /* not capturable */ }
      toCanvas(e);
      win.mouse[b] = 1;
      win.mousePressed[b] = 1;
      canvas.focus();
      gesture();
      event();
      e.preventDefault();
    });

    const release = (e) => {
      if (!win.ready) { return; }
      const b = e.pointerType === "mouse" ? (MOUSE_BUTTON[e.button] !== undefined ? MOUSE_BUTTON[e.button] : 0) : 0;
      toCanvas(e);
      win.mouse[b] = 0;
      win.mouseReleased[b] = 1;
      gesture();
      event();
    };
    canvas.addEventListener("pointerup", release);
    canvas.addEventListener("pointercancel", release);

    canvas.addEventListener("pointermove", (e) => {
      if (!win.ready) { return; }
      const before = [win.mx, win.my];
      toCanvas(e);
      if (win.locked || e.pointerType === "mouse") {
        win.mdx += (e.movementX || 0) * win.dpr;
        win.mdy += (e.movementY || 0) * win.dpr;
      } else {
        win.mdx += win.mx - before[0];
        win.mdy += win.my - before[1];
      }
      event();
    });

    canvas.addEventListener("wheel", (e) => {
      if (!win.ready) { return; }
      const k = e.deltaMode === 1 ? 1 / 3 : e.deltaMode === 2 ? 1 : 1 / 100;
      win.wx -= e.deltaX * k;
      win.wy -= e.deltaY * k;
      event();
      e.preventDefault();
    }, { passive: false });

    canvas.addEventListener("contextmenu", (e) => e.preventDefault());

    document.addEventListener("pointerlockchange", () => { win.locked = document.pointerLockElement === canvas; });

    window.addEventListener("focus", () => { win.focused = true; focusChanged(); });
    window.addEventListener("blur", () => {
      win.focused = false;
      /* what is held when the window loses the keyboard is let go of */
      for (let i = 0; i < 512; i++) { if (win.keys[i]) { win.keys[i] = 0; win.keysReleased[i] = 1; } }
      for (let i = 0; i < 8; i++) { if (win.mouse[i]) { win.mouse[i] = 0; win.mouseReleased[i] = 1; } }
      focusChanged();
    });
    document.addEventListener("visibilitychange", () => {
      win.minimized = document.hidden;
      win.frameStart = 0;
      focusChanged();
      if (document.hidden) { fs.flush(); }
    });

    window.addEventListener("beforeunload", (e) => {
      if (!win.ready || win.stopped || win.failed) { return; }
      win.cancelClose = false;
      win.events++;
      callback(CALLBACK.EVENT);
      callback(CALLBACK.CLOSE_REQUEST);
      if (win.cancelClose) { e.preventDefault(); e.returnValue = ""; }
    });
    window.addEventListener("pagehide", () => { if (win.ready && !win.stopped) { shutdown("closed"); } fs.flush(); });

    window.addEventListener("dragover", (e) => { e.preventDefault(); });
    window.addEventListener("drop", (e) => {
      e.preventDefault();
      if (!win.ready || !e.dataTransfer || !e.dataTransfer.files.length) { return; }
      const files = Array.from(e.dataTransfer.files).slice(0, 16);
      Promise.all(files.map((f) => f.arrayBuffer().then((buffer) => [f.name, new Uint8Array(buffer)]))).then((list) => {
        fs.mkdirp("/dropped");
        win.dropped = list.map(([name, bytes]) => {
          const path = "/dropped/" + name.replace(/[\/\\]/g, "_");
          fs.put(path, bytes);
          return path;
        });
        win.events++;
        callback(CALLBACK.EVENT);
        callback(CALLBACK.DROP);
      });
    });
  }

  function focusChanged() {
    if (!win.ready) { return; }
    win.events++;
    callback(CALLBACK.EVENT);
    callback(CALLBACK.FOCUS);
  }

  function resized() {
    if (!fitCanvas()) { return; }
    win.events++;
    callback(CALLBACK.EVENT);
    callback(CALLBACK.RESIZE);
  }

  function runFrame() {
    win.raf = requestAnimationFrame(runFrame);
    if (!win.ready || win.failed || win.stopped) { return; }
    const start = perfNow();
    if (win.targetFps > 0 && win.frameEnd > 0 && start - win.frameStart < 1000 / win.targetFps - 1) { return; }
    resized();
    if (win.failed || win.stopped) { return; }
    win.delta = win.frameStart > 0 ? (start - win.frameStart) / 1000 : 0;
    win.frameStart = start;
    callback(CALLBACK.FRAME);
    win.wx = 0; win.wy = 0; win.mdx = 0; win.mdy = 0;
    win.keysPressed.fill(0);
    win.keysReleased.fill(0);
    win.mousePressed.fill(0);
    win.mouseReleased.fill(0);
    win.lastCb = perfNow() - start;
    win.lastIdle = win.frameEnd > 0 ? start - win.frameEnd : 0;
    win.lastEvents = win.events;
    win.events = 0;
    win.frames++;
    win.fpsFrames++;
    if (start - win.fpsSince >= 500) {
      win.fps = win.fpsFrames * 1000 / (start - win.fpsSince);
      win.fpsSince = start;
      win.fpsFrames = 0;
    }
    win.frameEnd = perfNow();
  }

  /* the window of the program is the canvas: it is made once `main` returned with the window open */
  function startWindow() {
    const canvas = ui.canvas;
    canvas.hidden = false;
    fitCanvas();
    addInput();
    window.addEventListener("resize", () => { if (win.ready && !win.stopped) { resized(); } });
    document.title = win.title;
    win.ready = true;
    win.started = perfNow();
    win.fpsSince = win.started;
    win.focused = document.hasFocus();
    canvas.focus();
    ui.ready();
    callback(CALLBACK.INIT);
    if (!win.failed && !win.stopped) { win.raf = requestAnimationFrame(runFrame); }
  }

  function requireReady() {
    if (!win.ready) { throw new Error("the window is not ready: use it from the init event on"); }
  }

  function requireWindow() {
    if (!win.used) { throw new Error("the window is not open yet"); }
  }

  const windowNatives = {
    window_open(title, w, h) {
      win.used = true;
      win.width = w > 0 ? Math.floor(w) : 960;
      win.height = h > 0 ? Math.floor(h) : 540;
      win.title = title ? cstr(title) : "cherry";
    },
    window_ready: () => (win.ready ? 1 : 0),
    window_close() { requireWindow(); win.quitRequested = true; if (win.depth === 0) { processQuit(); } },
    window_width() { requireWindow(); return win.ready ? ui.canvas.width : win.width; },
    window_height() { requireWindow(); return win.ready ? ui.canvas.height : win.height; },
    window_deltaTime() { requireWindow(); return win.delta > 0 ? win.delta : 1 / 60; },
    window_stat(which) {
      switch (which | 0) {
        case 0: return win.lastCb;
        case 1: return win.lastIdle;
        case 2: return win.lastEvents;
        default: return win.frames;
      }
    },
    window_setTitle(text) { requireReady(); if (text) { win.title = cstr(text); document.title = win.title; } },
    window_isFullscreen() { requireReady(); return document.fullscreenElement ? 1 : 0; },
    window_toggleFullscreen() { requireReady(); win.wantFullscreen = true; },
    window_isFocused() { requireWindow(); return win.focused ? 1 : 0; },
    window_isMinimized() { requireWindow(); return win.minimized ? 1 : 0; },
    window_dpiScale() { requireReady(); return win.dpr; },
    window_time() { requireWindow(); return win.ready ? (perfNow() - win.started) / 1000 : 0; },
    window_fps() { requireWindow(); return win.fps; },
    window_getClipboard(buf, cap) { requireReady(); return copyText(win.clipboard, buf, cap); },
    window_setClipboard(text) {
      requireReady();
      if (!text) { return; }
      win.clipboard = cstr(text);
      if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText(win.clipboard).catch(() => {}); }
    },
    window_setVsync(on) { requireWindow(); win.vsync = !!on; },
    window_isVsync() { requireWindow(); return win.vsync ? 1 : 0; },
    window_setTargetFps(fps) { requireWindow(); win.targetFps = fps > 0 ? Math.floor(fps) : 0; },
    window_cancelClose() { requireWindow(); win.cancelClose = true; },
    window_droppedCount() { requireReady(); return win.dropped.length; },
    window_droppedPath(index, buf, cap) {
      requireReady();
      if (index < 0 || index >= win.dropped.length) { return 0; }
      return copyText(win.dropped[index | 0], buf, cap);
    },

    keyboard_isDown: (k) => win.keys[k & 511],
    keyboard_isPressed: (k) => win.keysPressed[k & 511],
    keyboard_isReleased: (k) => win.keysReleased[k & 511],
    keyboard_nextChar: () => (win.chars.length ? win.chars.shift() : 0),

    mouse_x: () => win.mx,
    mouse_y: () => win.my,
    mouse_isDown: (b) => win.mouse[b & 7],
    mouse_isPressed: (b) => win.mousePressed[b & 7],
    mouse_isReleased: (b) => win.mouseReleased[b & 7],
    mouse_wheelX: () => win.wx,
    mouse_wheelY: () => win.wy,
    mouse_deltaX: () => win.mdx,
    mouse_deltaY: () => win.mdy,
    mouse_show(on) { requireReady(); win.hidden = !on; ui.canvas.style.cursor = on ? CURSORS[win.cursor] : "none"; },
    mouse_isHidden() { requireReady(); return win.hidden ? 1 : 0; },
    mouse_lock(on) { requireReady(); win.wantLock = !!on; },
    mouse_isLocked() { requireReady(); return win.locked ? 1 : 0; },
    mouse_setCursor(shape) {
      requireReady();
      if (shape >= 0 && shape < CURSORS.length) {
        win.cursor = shape | 0;
        if (!win.hidden) { ui.canvas.style.cursor = CURSORS[win.cursor]; }
      }
    },
  };

  /* ---- OpenGL ES 3: WebGL 2, with the objects named by numbers as the driver names them ---- */

  let gl = null;
  const objects = { buffer: [null], texture: [null], vertexArray: [null], framebuffer: [null], renderbuffer: [null], shader: [null], program: [null] };
  const names = new WeakMap();
  const locations = [];

  const GL_CREATE = {
    buffer: "createBuffer", texture: "createTexture", vertexArray: "createVertexArray", framebuffer: "createFramebuffer",
    renderbuffer: "createRenderbuffer",
  };
  const GL_DELETE = {
    buffer: "deleteBuffer", texture: "deleteTexture", vertexArray: "deleteVertexArray", framebuffer: "deleteFramebuffer",
    renderbuffer: "deleteRenderbuffer", shader: "deleteShader", program: "deleteProgram",
  };

  function nameOf(type, object) {
    if (!object) { return 0; }
    const list = objects[type];
    list.push(object);
    names.set(object, list.length - 1);
    return list.length - 1;
  }

  function glObject(type, id) { return objects[type][id | 0] || null; }

  /* the typed array that holds the pixels (or the data) of a call, from `ptr` to the end of the memory: the driver reads what it needs */
  function pixelView(type, ptr) {
    view();
    switch (type) {
      case 0x1406: /* FLOAT */
        if ((ptr & 3) === 0) { return new Float32Array(memory.buffer, ptr, (u8.length - ptr) >> 2); }
        break;
      case 0x1403: case 0x8033: case 0x8034: case 0x8363: case 0x140B: /* UNSIGNED_SHORT, 4_4_4_4, 5_5_5_1, 5_6_5, HALF_FLOAT */
        if ((ptr & 1) === 0) { return new Uint16Array(memory.buffer, ptr, (u8.length - ptr) >> 1); }
        break;
      case 0x1405: case 0x8368: case 0x84FA: case 0x8C3E: case 0x8C3B: /* UNSIGNED_INT and the packed ones */
        if ((ptr & 3) === 0) { return new Uint32Array(memory.buffer, ptr, (u8.length - ptr) >> 2); }
        break;
      default:
        break;
    }
    return new Uint8Array(memory.buffer, ptr, u8.length - ptr);
  }

  function activeInfo(program, index, buf, cap, info, query) {
    if (cap < 1) { return 0; }
    const a = gl[query](glObject("program", program), index);
    if (!a) { return 0; }
    const n = copyText(a.name, buf, cap);
    view();
    dv.setInt32(info, a.size, true);
    dv.setInt32(info + 4, a.type, true);
    return n;
  }

  function parameter(value) {
    if (typeof value === "number") { return value; }
    if (typeof value === "boolean") { return value ? 1 : 0; }
    if (value && value.length !== undefined) { return value[0] || 0; }
    if (value && names.has(value)) { return names.get(value); }
    return 0;
  }

  function buildGL() {
    const n = {};

    /* what only passes its numbers to the driver */
    const direct = {
      gl_enable: "enable", gl_disable: "disable", gl_blendEquationSeparate: "blendEquationSeparate",
      gl_blendFuncSeparate: "blendFuncSeparate", gl_viewport: "viewport", gl_scissor: "scissor", gl_clearColor: "clearColor",
      gl_clearDepthf: "clearDepth", gl_clear: "clear", gl_depthFunc: "depthFunc", gl_drawArrays: "drawArrays",
      gl_drawElements: "drawElements", gl_enableVertexAttribArray: "enableVertexAttribArray", gl_activeTexture: "activeTexture",
      gl_texParameteri: "texParameteri", gl_pixelStorei: "pixelStorei", gl_renderbufferStorage: "renderbufferStorage",
      gl_uniform1i: "uniform1i", gl_uniform1f: "uniform1f", gl_uniform2f: "uniform2f", gl_uniform3f: "uniform3f",
      gl_uniform4f: "uniform4f",
    };
    for (const [name, method] of Object.entries(direct)) {
      const isUniform = method.startsWith("uniform");
      n[name] = isUniform
        ? (loc, ...rest) => gl[method](locations[loc | 0] || null, ...rest)
        : (...args) => gl[method](...args);
    }
    n.gl_depthMask = (f) => gl.depthMask(!!f);
    n.gl_colorMask = (r, g, b, a) => gl.colorMask(!!r, !!g, !!b, !!a);
    n.gl_compileShader = (s) => gl.compileShader(glObject("shader", s));
    n.gl_linkProgram = (p) => gl.linkProgram(glObject("program", p));

    /* objects: one name instead of an array of names */
    const kinds = [
      ["Buffer", "buffer", "bindBuffer"], ["Texture", "texture", "bindTexture"], ["VertexArray", "vertexArray", "bindVertexArray"],
      ["Framebuffer", "framebuffer", "bindFramebuffer"], ["Renderbuffer", "renderbuffer", "bindRenderbuffer"],
    ];
    for (const [Single, type, bind] of kinds) {
      n["gl_gen" + Single] = () => nameOf(type, gl[GL_CREATE[type]]());
      n["gl_delete" + Single] = (id) => {
        const object = glObject(type, id);
        if (object) { gl[GL_DELETE[type]](object); objects[type][id | 0] = null; }
      };
      n["gl_" + bind] = type === "vertexArray"
        ? (id) => gl.bindVertexArray(glObject(type, id))
        : (target, id) => gl[bind](target, glObject(type, id));
    }

    n.gl_bufferData = (target, size, data, usage) => {
      if (size < 0) { throw new Error("a negative size"); }
      if (data === 0) { gl.bufferData(target, size, usage); } else { gl.bufferData(target, view(), usage, data, size); }
    };
    n.gl_bufferSubData = (target, offset, size, data) => {
      if (size < 0 || offset < 0) { throw new Error("a negative size"); }
      gl.bufferSubData(target, offset, view(), data, size);
    };
    n.gl_vertexAttribPointer = (index, size, type, normalized, stride, offset) => gl.vertexAttribPointer(index, size, type, !!normalized, stride, offset);

    n.gl_texImage2D = (target, level, internal, w, h, border, format, type, pixels) => {
      if (w < 0 || h < 0) { throw new Error("a negative size"); }
      gl.texImage2D(target, level, internal, w, h, border, format, type, pixels === 0 ? null : pixelView(type, pixels));
    };
    n.gl_texSubImage2D = (target, level, x, y, w, h, format, type, pixels) => {
      if (w < 0 || h < 0) { throw new Error("a negative size"); }
      gl.texSubImage2D(target, level, x, y, w, h, format, type, pixelView(type, pixels));
    };
    n.gl_readPixels = (x, y, w, h, format, type, pixels) => {
      if (w < 0 || h < 0) { throw new Error("a negative size"); }
      gl.readPixels(x, y, w, h, format, type, pixelView(type, pixels));
    };

    n.gl_framebufferTexture2D = (target, attachment, textarget, texture, level) => gl.framebufferTexture2D(target, attachment, textarget, glObject("texture", texture), level);
    n.gl_framebufferRenderbuffer = (target, attachment, rbtarget, rb) => gl.framebufferRenderbuffer(target, attachment, rbtarget, glObject("renderbuffer", rb));
    n.gl_checkFramebufferStatus = (target) => gl.checkFramebufferStatus(target);

    n.gl_createShader = (type) => nameOf("shader", gl.createShader(type));
    n.gl_shaderSource = (shader, source) => gl.shaderSource(glObject("shader", shader), cstr(source));
    n.gl_getShaderiv = (shader, pname) => parameter(gl.getShaderParameter(glObject("shader", shader), pname));
    n.gl_getShaderInfoLog = (shader, buf, cap) => (cap < 1 ? 0 : copyText(gl.getShaderInfoLog(glObject("shader", shader)), buf, cap));
    n.gl_deleteShader = (id) => { const o = glObject("shader", id); if (o) { gl.deleteShader(o); objects.shader[id | 0] = null; } };
    n.gl_createProgram = () => nameOf("program", gl.createProgram());
    n.gl_attachShader = (program, shader) => gl.attachShader(glObject("program", program), glObject("shader", shader));
    n.gl_bindAttribLocation = (program, index, name) => gl.bindAttribLocation(glObject("program", program), index, cstr(name));
    n.gl_getProgramiv = (program, pname) => parameter(gl.getProgramParameter(glObject("program", program), pname));
    n.gl_getProgramInfoLog = (program, buf, cap) => (cap < 1 ? 0 : copyText(gl.getProgramInfoLog(glObject("program", program)), buf, cap));
    n.gl_deleteProgram = (id) => { const o = glObject("program", id); if (o) { gl.deleteProgram(o); objects.program[id | 0] = null; } };
    n.gl_useProgram = (program) => gl.useProgram(glObject("program", program));

    n.gl_getUniformLocation = (program, name) => {
      const loc = gl.getUniformLocation(glObject("program", program), cstr(name));
      if (!loc) { return -1; }
      locations.push(loc);
      return locations.length - 1;
    };
    n.gl_getAttribLocation = (program, name) => gl.getAttribLocation(glObject("program", program), cstr(name));
    n.gl_getActiveUniform = (program, index, buf, cap, info) => activeInfo(program, index, buf, cap, info, "getActiveUniform");
    n.gl_getActiveAttrib = (program, index, buf, cap, info) => activeInfo(program, index, buf, cap, info, "getActiveAttrib");
    n.gl_uniform4fv = (loc, count, value) => {
      if (count < 0) { throw new Error("a negative count"); }
      gl.uniform4fv(locations[loc | 0] || null, f32(value, count * 4));
    };
    n.gl_uniformMatrix4fv = (loc, count, transpose, value) => {
      if (count < 0) { throw new Error("a negative count"); }
      let m = f32(value, count * 16);
      if (transpose) {
        const t = new Float32Array(count * 16);
        for (let k = 0; k < count; k++) {
          for (let r = 0; r < 4; r++) { for (let c = 0; c < 4; c++) { t[k * 16 + c * 4 + r] = m[k * 16 + r * 4 + c]; } }
        }
        m = t;
      }
      gl.uniformMatrix4fv(locations[loc | 0] || null, false, m);
    };

    n.gl_getError = () => gl.getError();
    n.gl_getInteger = (pname) => parameter(gl.getParameter(pname));
    n.gl_getString = (name, buf, cap) => {
      const text = gl.getParameter(name);
      return typeof text === "string" && cap >= 1 ? copyText(text, buf, cap) : 0;
    };
    return n;
  }

  /* ---- the module ---- */

  const coreNatives = {
    parseFloat: (s) => parseFloatText(cstr(s)),
    __toNumber: (s) => toNumberText(cstr(s)),
    parseInt: (s, radix) => parseIntText(cstr(s), radix),
    date_now: () => Date.now(),
    date_tzEast: (ms) => -new Date(ms).getTimezoneOffset(),
    sin: Math.sin, cos: Math.cos, tan: Math.tan, asin: Math.asin, acos: Math.acos, atan: Math.atan,
    exp: Math.exp, log: Math.log, pow: Math.pow, atan2: Math.atan2,
    random: Math.random,
    getTimer: () => perfNow() - timerStart,
    number_format: (mode, v, digits, buf) => {
      const bytes = encoder.encode(formatNumber(mode | 0, v, digits));
      const m = view();
      m.set(bytes, buf);
      m[buf + bytes.length] = 0;
      return bytes.length;
    },
    /* what trace prints: a value as the module boxes it (magic, tag, the number or the address of its text) */
    trace_print(ptr) {
      if (!ptr) { console.log("null"); return; }
      view();
      const tag = dv.getUint32(ptr + 4, true);
      const v = dv.getFloat64(ptr + 8, true);
      if (tag === 0) { console.log(numberText(v)); }
      else if (tag === 1) { console.log(v !== 0 ? "true" : "false"); }
      else if (tag === 2) { console.log(v === 0 ? "null" : cstr(v)); }
      else if (tag === 4) { console.log("null"); }
      else { console.log("[object]"); }
    },
    trace_error(ptr) {
      if (!ptr) { return; }
      view();
      if (dv.getUint32(ptr, true) !== 0x424f5831) { return; }
      const tag = dv.getUint32(ptr + 4, true) & 0xff;
      const v = dv.getFloat64(ptr + 8, true);
      if (tag === 2 && v) { lastError = cstr(v); console.error(lastError); }
    },
  };

  let timerStart = 0;

  function imports(module) {
    const table = Object.assign({}, coreNatives, fsNatives, windowNatives);
    let glTable = null;
    const env = {};
    for (const imp of WebAssembly.Module.imports(module)) {
      if (imp.module !== "env" || imp.kind !== "function") { continue; }
      let fn = table[imp.name];
      if (!fn && imp.name.startsWith("gl_")) {
        glTable = glTable || buildGL();
        fn = glTable[imp.name];
      }
      env[imp.name] = fn || (() => { throw new Error("'" + imp.name + "' is not available in the web runtime"); });
    }
    return env;
  }

  /* ---- loading ---- */

  async function download(url, onProgress) {
    const response = await fetch(url);
    if (!response.ok) { throw new Error(url + ": " + response.status + " " + response.statusText); }
    const total = Number(response.headers.get("content-length")) || 0;
    if (!response.body || !response.body.getReader) { return new Uint8Array(await response.arrayBuffer()); }
    const reader = response.body.getReader();
    const chunks = [];
    let got = 0;
    for (;;) {
      const { done, value } = await reader.read();
      if (done) { break; }
      chunks.push(value);
      got += value.length;
      onProgress(got, total);
    }
    const bytes = new Uint8Array(got);
    let at = 0;
    for (const c of chunks) { bytes.set(c, at); at += c.length; }
    return bytes;
  }

  function encodePath(path) { return path.split("/").map(encodeURIComponent).join("/"); }

  async function loadFiles(files) {
    let loaded = 0;
    const total = files.reduce((sum, f) => sum + f[1], 0) || 1;
    const queue = files.slice();
    const worker = async () => {
      for (let f = queue.shift(); f; f = queue.shift()) {
        const bytes = await download(encodePath(f[0]), () => {});
        fs.put(fs.resolve(f[0]), bytes);
        loaded += f[1];
        ui.loading("Loading files", 0.05 + 0.15 * Math.min(1, loaded / total));
      }
    };
    await Promise.all([worker(), worker(), worker(), worker(), worker(), worker()]);
  }

  async function start(config) {
    ui.init();
    if (!ui.canvas) { throw new Error("cherry: the page has no canvas#cherry-canvas"); }
    try {
      if (!window.WebAssembly) { throw new Error("this browser has no WebAssembly"); }
      fs.init();
      timerStart = perfNow();
      document.title = config.title || document.title;
      ui.loading("Loading", 0);
      const files = config.files || [];
      const wasm = download(config.wasm, (got, total) => ui.loading("Loading", total ? Math.min(0.95, 0.2 + 0.8 * got / total) : undefined));
      const [bytes] = await Promise.all([wasm, loadFiles(files)]);
      await fs.restore();
      ui.loading("Starting");
      const module = await WebAssembly.compile(bytes);
      instance = await WebAssembly.instantiate(module, { env: imports(module) });
      memory = instance.exports.memory;
      dispatch = instance.exports.__cherry_dispatch_callback;
      timerStart = perfNow();
      try {
        instance.exports.main();
      } catch (e) {
        ui.ready();
        fail(e);
        return;
      }
      if (!win.used) {
        ui.ready();
        ui.say("The program finished.", false);
        return;
      }
      gl = ui.canvas.getContext("webgl2", { alpha: false, antialias: false, depth: true, stencil: true, powerPreference: "high-performance" });
      if (!gl) { throw new Error("this browser has no WebGL 2"); }
      startWindow();
    } catch (e) {
      console.error(e);
      ui.loading("");
      ui.say(String(e && e.message || e), true);
    }
  }

  window.Cherry = { start, fs };
})();
