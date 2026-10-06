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

/* File system natives: paths are NUL-terminated strings in linear memory, buffers are addresses.
** Every function returns a number: a count or handle on success, -1 on failure (see fs_errno). */

#include <dirent.h>
#include <errno.h>
#include <sys/stat.h>
#include <unistd.h>
#include <utime.h>

#define FS_FN(name) static const char* name(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem)
#define FS_ENTER() rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem
#define FS_STR(p) ((const char*) (rt.mem + (uint32_t) (p)))
#define FS_MAXFILES 64

static int fs_last;
static FILE *fs_files[FS_MAXFILES];
static char *fs_listing;
static size_t fs_listing_len;

static double fs_fail(void) {
  fs_last = errno;
  return -1.0;
}

static int fs_fits(double dst, double n) {
  return dst >= 0 && n >= 0 && (uint64_t) dst + (uint64_t) n <= rt.mem_size;
}

static double fs_put(double dst, double cap, const char *s, size_t n) {
  if (!fs_fits(dst, cap)) { errno = EFAULT; return fs_fail(); }
  if (n > (size_t) cap) { errno = ERANGE; return fs_fail(); }
  memcpy(rt.mem + (uint32_t) dst, s, n);
  return (double) n;
}

FS_FN(host_fs_errno) {
  m3ApiReturnType(double);
  FS_ENTER();
  m3ApiReturn((double) fs_last);
}

FS_FN(host_fs_strerror) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, code);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, cap);
  const char *msg;
  FS_ENTER();
  msg = strerror((int) code);
  m3ApiReturn(fs_put(dst, cap, msg, strlen(msg)));
}

FS_FN(host_fs_kind) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  struct stat st;
  FS_ENTER();
  if (stat(FS_STR(path), &st) != 0) { fs_last = errno; m3ApiReturn(0.0); }
  m3ApiReturn(S_ISREG(st.st_mode) ? 1.0 : (S_ISDIR(st.st_mode) ? 2.0 : 3.0));
}

FS_FN(host_fs_size) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  struct stat st;
  FS_ENTER();
  if (stat(FS_STR(path), &st) != 0) { m3ApiReturn(fs_fail()); }
  m3ApiReturn((double) st.st_size);
}

FS_FN(host_fs_mtime) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  struct stat st;
  FS_ENTER();
  if (stat(FS_STR(path), &st) != 0) { m3ApiReturn(fs_fail()); }
  m3ApiReturn((double) st.st_mtime * 1000.0);
}

FS_FN(host_fs_read) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, cap);
  FILE *fp;
  size_t n;
  FS_ENTER();
  if (!fs_fits(dst, cap)) { errno = EFAULT; m3ApiReturn(fs_fail()); }
  fp = fopen(FS_STR(path), "rb");
  if (!fp) { m3ApiReturn(fs_fail()); }
  n = fread(rt.mem + (uint32_t) dst, 1, (size_t) cap, fp);
  fclose(fp);
  m3ApiReturn((double) n);
}

FS_FN(host_fs_write) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  m3ApiGetArg(double, src);
  m3ApiGetArg(double, n);
  m3ApiGetArg(double, append);
  FILE *fp;
  size_t w;
  FS_ENTER();
  if (!fs_fits(src, n)) { errno = EFAULT; m3ApiReturn(fs_fail()); }
  fp = fopen(FS_STR(path), append != 0.0 ? "ab" : "wb");
  if (!fp) { m3ApiReturn(fs_fail()); }
  w = n > 0 ? fwrite(rt.mem + (uint32_t) src, 1, (size_t) n, fp) : 0;
  if (fclose(fp) != 0 || w != (size_t) n) { m3ApiReturn(fs_fail()); }
  m3ApiReturn((double) w);
}

FS_FN(host_fs_mkdir) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  FS_ENTER();
  m3ApiReturn(mkdir(FS_STR(path), 0777) == 0 ? 0.0 : fs_fail());
}

FS_FN(host_fs_remove) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  FS_ENTER();
  m3ApiReturn(remove(FS_STR(path)) == 0 ? 0.0 : fs_fail());
}

FS_FN(host_fs_rename) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, from);
  m3ApiGetArg(uint32_t, to);
  FS_ENTER();
  m3ApiReturn(rename(FS_STR(from), FS_STR(to)) == 0 ? 0.0 : fs_fail());
}

FS_FN(host_fs_touch) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  m3ApiGetArg(double, ms);
  struct utimbuf t;
  FS_ENTER();
  t.actime = t.modtime = (time_t) (ms / 1000.0);
  m3ApiReturn(utime(FS_STR(path), &t) == 0 ? 0.0 : fs_fail());
}

static int fs_name_cmp(const void *a, const void *b) {
  return strcmp(*(char* const*) a, *(char* const*) b);
}

FS_FN(host_fs_list) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  DIR *d;
  struct dirent *e;
  char **names = NULL;
  size_t count = 0, cap = 0, total = 0, i;
  FS_ENTER();
  d = opendir(FS_STR(path));
  if (!d) { m3ApiReturn(fs_fail()); }
  while ((e = readdir(d))) {
    if (strcmp(e->d_name, ".") == 0 || strcmp(e->d_name, "..") == 0) { continue; }
    if (count == cap) { cap = cap ? cap * 2 : 32; names = realloc(names, cap * sizeof *names); }
    names[count++] = strdup(e->d_name);
    total += strlen(e->d_name) + 1;
  }
  closedir(d);
  if (count > 1) { qsort(names, count, sizeof *names, fs_name_cmp); }
  free(fs_listing);
  fs_listing = malloc(total + 1);
  fs_listing_len = 0;
  for (i = 0; i < count; i++) {
    size_t n = strlen(names[i]);
    memcpy(fs_listing + fs_listing_len, names[i], n);
    fs_listing_len += n;
    fs_listing[fs_listing_len++] = '\n';
    free(names[i]);
  }
  free(names);
  m3ApiReturn((double) fs_listing_len);
}

FS_FN(host_fs_list_read) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, cap);
  FS_ENTER();
  m3ApiReturn(fs_put(dst, cap, fs_listing ? fs_listing : "", fs_listing_len));
}

FS_FN(host_fs_getcwd) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, cap);
  char buf[4096];
  FS_ENTER();
  if (!getcwd(buf, sizeof buf)) { m3ApiReturn(fs_fail()); }
  m3ApiReturn(fs_put(dst, cap, buf, strlen(buf)));
}

FS_FN(host_fs_chdir) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  FS_ENTER();
  m3ApiReturn(chdir(FS_STR(path)) == 0 ? 0.0 : fs_fail());
}

FS_FN(host_fs_realpath) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, cap);
  char buf[4096];
  FS_ENTER();
  if (!realpath(FS_STR(path), buf)) { m3ApiReturn(fs_fail()); }
  m3ApiReturn(fs_put(dst, cap, buf, strlen(buf)));
}

/* 0 home, 1 temp, 2 user data, 3 user config, 4 cache, 5 directory of the executable */
FS_FN(host_fs_dir) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, which);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, cap);
  char buf[4096];
  const char *home = getenv("HOME");
  const char *env;
  FS_ENTER();
  if (!home) { home = "/"; }
  switch ((int) which) {
    case 0: snprintf(buf, sizeof buf, "%s", home); break;
    case 1: env = getenv("TMPDIR"); snprintf(buf, sizeof buf, "%s", env ? env : "/tmp"); break;
    case 2: env = getenv("XDG_DATA_HOME"); if (env) { snprintf(buf, sizeof buf, "%s", env); } else { snprintf(buf, sizeof buf, "%s/.local/share", home); } break;
    case 3: env = getenv("XDG_CONFIG_HOME"); if (env) { snprintf(buf, sizeof buf, "%s", env); } else { snprintf(buf, sizeof buf, "%s/.config", home); } break;
    case 4: env = getenv("XDG_CACHE_HOME"); if (env) { snprintf(buf, sizeof buf, "%s", env); } else { snprintf(buf, sizeof buf, "%s/.cache", home); } break;
    case 5: {
      ssize_t k = readlink("/proc/self/exe", buf, sizeof buf - 1);
      char *slash;
      if (k <= 0) { errno = ENOENT; m3ApiReturn(fs_fail()); }
      buf[k] = '\0';
      slash = strrchr(buf, '/');
      if (slash && slash != buf) { *slash = '\0'; }
      break;
    }
    default: errno = EINVAL; m3ApiReturn(fs_fail());
  }
  m3ApiReturn(fs_put(dst, cap, buf, strlen(buf)));
}

/* Open handles: mode 0 read, 1 write (truncate), 2 append, 3 update (read and write, created if missing). */
FS_FN(host_fs_open) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, path);
  m3ApiGetArg(double, mode);
  static const char *modes[] = { "rb", "wb", "ab", "r+b" };
  FILE *fp;
  int i, m = (int) mode;
  FS_ENTER();
  if (m < 0 || m > 3) { errno = EINVAL; m3ApiReturn(fs_fail()); }
  fp = fopen(FS_STR(path), modes[m]);
  if (!fp && m == 3 && errno == ENOENT) { fp = fopen(FS_STR(path), "w+b"); }
  if (!fp) { m3ApiReturn(fs_fail()); }
  for (i = 1; i < FS_MAXFILES; i++) {
    if (!fs_files[i]) { fs_files[i] = fp; m3ApiReturn((double) i); }
  }
  fclose(fp);
  errno = EMFILE;
  m3ApiReturn(fs_fail());
}

static FILE* fs_handle(double h) {
  int i = (int) h;
  if (i < 1 || i >= FS_MAXFILES || !fs_files[i]) { errno = EBADF; return NULL; }
  return fs_files[i];
}

FS_FN(host_fs_hread) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, dst);
  m3ApiGetArg(double, n);
  FILE *fp = fs_handle(h);
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  if (!fs_fits(dst, n)) { errno = EFAULT; m3ApiReturn(fs_fail()); }
  m3ApiReturn((double) fread(rt.mem + (uint32_t) dst, 1, (size_t) n, fp));
}

FS_FN(host_fs_hwrite) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, src);
  m3ApiGetArg(double, n);
  FILE *fp = fs_handle(h);
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  if (!fs_fits(src, n)) { errno = EFAULT; m3ApiReturn(fs_fail()); }
  m3ApiReturn((double) fwrite(rt.mem + (uint32_t) src, 1, (size_t) n, fp));
}

FS_FN(host_fs_hseek) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, pos);
  FILE *fp = fs_handle(h);
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  m3ApiReturn(fseek(fp, (long) pos, SEEK_SET) == 0 ? 0.0 : fs_fail());
}

FS_FN(host_fs_htell) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  FILE *fp = fs_handle(h);
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  m3ApiReturn((double) ftell(fp));
}

FS_FN(host_fs_hsize) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  FILE *fp = fs_handle(h);
  long here, end;
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  here = ftell(fp);
  fseek(fp, 0, SEEK_END);
  end = ftell(fp);
  fseek(fp, here, SEEK_SET);
  m3ApiReturn((double) end);
}

FS_FN(host_fs_hflush) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  FILE *fp = fs_handle(h);
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  m3ApiReturn(fflush(fp) == 0 ? 0.0 : fs_fail());
}

FS_FN(host_fs_hclose) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  FILE *fp = fs_handle(h);
  FS_ENTER();
  if (!fp) { m3ApiReturn(fs_fail()); }
  fs_files[(int) h] = NULL;
  m3ApiReturn(fclose(fp) == 0 ? 0.0 : fs_fail());
}

static void desktop_fs_link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "fs_errno", "F()", host_fs_errno }, { "fs_strerror", "F(FFF)", host_fs_strerror },
    { "fs_kind", "F(i)", host_fs_kind }, { "fs_size", "F(i)", host_fs_size }, { "fs_mtime", "F(i)", host_fs_mtime },
    { "fs_read", "F(iFF)", host_fs_read }, { "fs_write", "F(iFFF)", host_fs_write },
    { "fs_mkdir", "F(i)", host_fs_mkdir }, { "fs_remove", "F(i)", host_fs_remove }, { "fs_rename", "F(ii)", host_fs_rename },
    { "fs_touch", "F(iF)", host_fs_touch },
    { "fs_list", "F(i)", host_fs_list }, { "fs_list_read", "F(FF)", host_fs_list_read },
    { "fs_getcwd", "F(FF)", host_fs_getcwd }, { "fs_chdir", "F(i)", host_fs_chdir },
    { "fs_realpath", "F(iFF)", host_fs_realpath }, { "fs_dir", "F(FFF)", host_fs_dir },
    { "fs_open", "F(iF)", host_fs_open }, { "fs_hread", "F(FFF)", host_fs_hread }, { "fs_hwrite", "F(FFF)", host_fs_hwrite },
    { "fs_hseek", "F(FF)", host_fs_hseek }, { "fs_htell", "F(F)", host_fs_htell }, { "fs_hsize", "F(F)", host_fs_hsize },
    { "fs_hflush", "F(F)", host_fs_hflush }, { "fs_hclose", "F(F)", host_fs_hclose },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
}
