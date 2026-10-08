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

/* Breaks programs that exist in small ways (cuts, copies, swaps, a token put where it does not belong, bytes changed) and compiles each
** one in a process of its own, to find what makes the compiler crash, hang or end in a way it never should: it must compile or print
** its errors. The compiler is the one of source/, included here, so it needs no X11 and no window.
**
**   tests/fuzz/fuzz.sh mutate [-n runs] [-j workers] [-s seed] [-t seconds] [-o dir] [-m kept] dir-or-file...
**   tests/fuzz/fuzz.sh check file.as     compiles one file, with what the sanitizers say, to see what a crash is
**
** The runs are shared among the workers, one process each (half the cores unless -j says), each with its own seed: the same seed,
** workers and programs to start from make the same runs again.
**
** A program that crashes or hangs is kept in the output folder as `crash-N.as` or `hang-N.as`, and the line printed says why. Build
** with the address sanitizer (fuzz.sh does) so that a write out of bounds that does not crash yet is found too. */

#define _POSIX_C_SOURCE 200809L

#include <dirent.h>
#include <signal.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
#include "../../source/common/cherry_array.c"
#include "../../source/common/cherry_arena.c"
#include "../../source/common/cherry_string.c"
#include "../../source/common/cherry_file.c"
#include "../../source/cherry_lexer.c"
#include "../../source/cherry_ast.c"
#include "../../source/cherry_walk.c"
#include "../../source/cherry_parser.c"
#include "../../source/sema/cherry_sema.c"
#include "../../source/sema/cherry_sema_types.c"
#include "../../source/sema/cherry_sema_scope.c"
#include "../../source/sema/cherry_sema_member.c"
#include "../../source/sema/cherry_sema_decl.c"
#include "../../source/sema/cherry_sema_expr.c"
#include "../../source/sema/cherry_sema_layout.c"
#include "../../source/cherry_wasm.c"
#include "../../source/codegen/cherry_cg.c"
#include "../../source/codegen/cherry_cg_emit.c"
#include "../../source/codegen/cherry_cg_runtime.c"
#include "../../source/codegen/cherry_cg_closure.c"
#include "../../source/codegen/cherry_cg_expr.c"
#include "../../source/codegen/cherry_cg_stmt.c"
#include "../../source/codegen/cherry_cg_inline.c"
#include "../../source/codegen/cherry_cg_entry.c"
#include "../../source/cherry_compiler.c"

#define MAX_FILES 4096
#define MAX_SIZE 65536
#define EXIT_COMPILE_ERROR 1

static const Cherry_TargetCallback fuzz_callbacks[] = {
  { "dispatchInit" }, { "dispatchFrame" }, { "dispatchEvent" }, { "dispatchClose" },
  { "dispatchResize" }, { "dispatchFocus" }, { "dispatchCloseRequest" }, { "dispatchDrop" }
};

static const Cherry_Target fuzz_target = {
  .base_class = "Window",
  .dispatcher_export = "__cherry_dispatch_callback",
  .callbacks = fuzz_callbacks,
  .callback_count = sizeof(fuzz_callbacks) / sizeof(*fuzz_callbacks)
};

/* what a program is made of: the pieces that are put in, to reach what random bytes seldom do */
static const char *const pieces[] = {
  "{", "}", "(", ")", "[", "]", ";", ":", ",", ".", "=", "==", "===", "+", "-", "*", "/", "%", "&&", "||", "!", "?", "<", ">", "++", "--",
  "+=", "<<", ">>>", "...", "=>", "<int>", ".<int>", "package", "class", "interface", "extends", "implements", "function", "var", "const",
  "new", "this", "super", "return", "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "try", "catch",
  "finally", "throw", "import", "public", "private", "static", "override", "get", "set", "native", "null", "true", "false", "undefined",
  "in", "is", "as", "typeof", "delete", "each", "int", "uint", "Number", "String", "Boolean", "Object", "Array", "Vector", "*", "void",
  "0", "1", "-1", "2147483648", "4294967296", "1e999", "0x", "0xFFFFFFFF", "\"", "'", "\"abc\"", "/* ", " */", "//", "/(a|b)*/", "\\", "\n",
  "x", "y", "Main", "trace", "length", "__get", "__set", "...rest", "label:", "[0]", "()", "{}", "[]", "function():void {}", "x:int"
};
#define NPIECES ((int) (sizeof pieces / sizeof *pieces))

static char *files[MAX_FILES];
static int nfiles;
static unsigned long long rng_state;

static unsigned rnd(void) {
  rng_state ^= rng_state << 13;
  rng_state ^= rng_state >> 7;
  rng_state ^= rng_state << 17;
  return (unsigned) (rng_state >> 11);
}

static unsigned below(unsigned n) { return n ? rnd() % n : 0; }

static int has_suffix(const char *s, const char *suffix) {
  size_t a = strlen(s), b = strlen(suffix);
  return a >= b && strcmp(s + a - b, suffix) == 0;
}

static int by_name(const void *a, const void *b) { return strcmp(*(char* const*) a, *(char* const*) b); }

static void collect(const char *path) {
  struct stat st;
  if (stat(path, &st) != 0) { return; }
  if (S_ISDIR(st.st_mode)) {
    DIR *d = opendir(path);
    struct dirent *e;
    if (!d) { return; }
    while ((e = readdir(d)) != NULL) {
      char child[4096];
      if (e->d_name[0] == '.') { continue; }
      snprintf(child, sizeof child, "%s/%s", path, e->d_name);
      collect(child);
    }
    closedir(d);
  } else if (has_suffix(path, ".as") && st.st_size > 0 && st.st_size <= MAX_SIZE && nfiles < MAX_FILES) {
    files[nfiles++] = strdup(path);
  }
}

static size_t load(const char *path, char *buf) {
  FILE *f = fopen(path, "rb");
  size_t n;
  if (!f) { return 0; }
  n = fread(buf, 1, MAX_SIZE, f);
  fclose(f);
  return n;
}

/* one change to the text of a program; returns the new length */
static size_t mutate(char *buf, size_t n, char *other, size_t on) {
  size_t at, len;
  switch (below(10)) {
    case 0:
      if (n < 2) { return n; }
      at = below((unsigned) n); len = 1 + below(20);
      if (at + len > n) { len = n - at; }
      memmove(buf + at, buf + at + len, n - at - len);
      return n - len;
    case 1:
      if (n < 2 || n > MAX_SIZE - 64) { return n; }
      at = below((unsigned) n); len = 1 + below(40);
      if (at + len > n) { len = n - at; }
      {
        size_t to = below((unsigned) n);
        memmove(buf + to + len, buf + to, n - to);
        if (at >= to) { at += len; }
        memmove(buf + to, buf + at, len);
      }
      return n + len;
    case 2: case 3: case 4: {
      const char *p = pieces[below(NPIECES)];
      len = strlen(p);
      if (n + len + 2 > MAX_SIZE) { return n; }
      at = below((unsigned) n + 1);
      memmove(buf + at + len + 1, buf + at, n - at);
      buf[at] = ' ';
      memcpy(buf + at + 1, p, len);
      return n + len + 1;
    }
    case 5:
      if (n < 2) { return n; }
      at = below((unsigned) n); len = 1 + below(6);
      if (at + len > n) { len = n - at; }
      {
        const char *p = pieces[below(NPIECES)];
        size_t pl = strlen(p);
        if (n - len + pl > MAX_SIZE) { return n; }
        memmove(buf + at + pl, buf + at + len, n - at - len);
        memcpy(buf + at, p, pl);
        return n - len + pl;
      }
    case 6:
      if (n) { buf[below((unsigned) n)] = (char) rnd(); }
      return n;
    case 7:
      return n ? 1 + below((unsigned) n) : n;
    case 8:
      if (!on || n > MAX_SIZE - 512) { return n; }
      at = below((unsigned) n + 1);
      {
        size_t from = below((unsigned) on);
        len = 1 + below(400);
        if (from + len > on) { len = on - from; }
        memmove(buf + at + len, buf + at, n - at);
        memcpy(buf + at, other + from, len);
        return n + len;
      }
    default: {
      size_t a = below((unsigned) n + 1), b = below((unsigned) n + 1);
      while (a > 0 && buf[a - 1] != '\n') { a--; }
      while (b > 0 && buf[b - 1] != '\n') { b--; }
      if (a != b && n > 2) {
        size_t ae = a, be = b;
        while (ae < n && buf[ae] != '\n') { ae++; }
        while (be < n && buf[be] != '\n') { be++; }
        if (a > b) { size_t t = a; a = b; b = t; t = ae; ae = be; be = t; }
        if (ae <= b) {
          size_t la = ae - a, lb = be - b, mid = b - ae;
          char *tmp = malloc(n);
          memcpy(tmp, buf + b, lb);
          memcpy(tmp + lb, buf + ae, mid);
          memcpy(tmp + lb + mid, buf + a, la);
          memcpy(buf + a, tmp, la + mid + lb);
          free(tmp);
        }
      }
      return n;
    }
  }
}

/* what the compiler does with a file: 0 compiled, 1 refused it with errors */
static int compile_file(const char *path) {
  Arena arena;
  Node *root;
  int errors = 0;
  size_t size = 0;
  unsigned char *wasm;
  cherry_frontend(&arena, &root, path, 0, NULL, &errors);
  if (errors) { return EXIT_COMPILE_ERROR; }
  wasm = codegen_build(&arena, root, path, &size, &errors, &fuzz_target);
  if (!wasm || errors) { free(wasm); return EXIT_COMPILE_ERROR; }
  free(wasm);
  return 0;
}

static int save(const char *dir, const char *kind, int n, const char *buf, size_t len) {
  char path[4096];
  FILE *f;
  snprintf(path, sizeof path, "%s/%s-%d.as", dir, kind, n);
  f = fopen(path, "wb");
  if (!f) { return 0; }
  fwrite(buf, 1, len, f);
  fclose(f);
  return 1;
}

/* what the workers count together, in memory they share */
typedef struct Totals {
  long built, refused, crashes, hangs, kept;
} Totals;

static Totals *totals;
static const char *out_dir = "fuzz-out";
static int limit_seconds = 30, kept_max = 20;

static void work(int w, long runs) {
  char current[4096];
  char *buf = malloc(MAX_SIZE + 4096), *other = malloc(MAX_SIZE + 4096);
  long i;
  snprintf(current, sizeof current, "%s/current-%d.as", out_dir, w);
  for (i = 0; i < runs; i++) {
    size_t n = load(files[below((unsigned) nfiles)], buf), on = load(files[below((unsigned) nfiles)], other);
    int changes = 1 + (int) below(4), status;
    pid_t pid;
    FILE *f;
    while (changes--) { n = mutate(buf, n, other, on); }
    f = fopen(current, "wb");
    if (!f) { fprintf(stderr, "cannot write %s\n", current); exit(2); }
    fwrite(buf, 1, n, f);
    fclose(f);
    fflush(NULL);
    pid = fork();
    if (pid == 0) {
      freopen("/dev/null", "w", stderr);
      freopen("/dev/null", "w", stdout);
      alarm((unsigned) limit_seconds);
      _exit(compile_file(current));
    }
    waitpid(pid, &status, 0);
    if (WIFEXITED(status) && WEXITSTATUS(status) == 0) { __sync_fetch_and_add(&totals->built, 1); continue; }
    if (WIFEXITED(status) && WEXITSTATUS(status) == EXIT_COMPILE_ERROR) { __sync_fetch_and_add(&totals->refused, 1); continue; }
    if (WIFSIGNALED(status) && WTERMSIG(status) == SIGALRM) {
      long id = __sync_add_and_fetch(&totals->hangs, 1);
      if (__sync_fetch_and_add(&totals->kept, 1) < kept_max && save(out_dir, "hang", (int) id, buf, n)) {
        printf("worker %d, run %ld: no end in %d s, kept hang-%ld.as\n", w, i, limit_seconds, id);
      }
    } else {
      long id = __sync_add_and_fetch(&totals->crashes, 1);
      if (__sync_fetch_and_add(&totals->kept, 1) < kept_max && save(out_dir, "crash", (int) id, buf, n)) {
        if (WIFSIGNALED(status)) { printf("worker %d, run %ld: signal %d, kept crash-%ld.as\n", w, i, WTERMSIG(status), id); }
        else { printf("worker %d, run %ld: exit status %d, kept crash-%ld.as\n", w, i, WEXITSTATUS(status), id); }
      }
    }
    fflush(stdout);
  }
  free(buf);
  free(other);
}

int main(int argc, char **argv) {
  long runs = 2000, seed = 1;
  int workers = (int) sysconf(_SC_NPROCESSORS_ONLN) / 2, w;
  int a, status, failed = 0;
  long done;
  if (workers < 1) { workers = 1; }
  for (a = 1; a < argc; a++) {
    if (!strcmp(argv[a], "-n") && a + 1 < argc) { runs = atol(argv[++a]); }
    else if (!strcmp(argv[a], "-j") && a + 1 < argc) { workers = atoi(argv[++a]); }
    else if (!strcmp(argv[a], "-s") && a + 1 < argc) { seed = atol(argv[++a]); }
    else if (!strcmp(argv[a], "-t") && a + 1 < argc) { limit_seconds = atoi(argv[++a]); }
    else if (!strcmp(argv[a], "-o") && a + 1 < argc) { out_dir = argv[++a]; }
    else if (!strcmp(argv[a], "-m") && a + 1 < argc) { kept_max = atoi(argv[++a]); }
    else if (!strcmp(argv[a], "-c") && a + 1 < argc) { return compile_file(argv[a + 1]); }
    else { collect(argv[a]); }
  }
  qsort(files, (size_t) nfiles, sizeof *files, by_name);
  if (!nfiles) { fprintf(stderr, "no .as files: give folders or files to start from\n"); return 2; }
  if (workers < 1) { workers = 1; }
  mkdir(out_dir, 0777);
  totals = mmap(NULL, sizeof *totals, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS, -1, 0);
  if (totals == MAP_FAILED) { fprintf(stderr, "no shared memory\n"); return 2; }
  fprintf(stderr, "%d programs to start from, %ld runs in %d workers, seed %ld\n", nfiles, runs, workers, seed);
  fflush(NULL);
  for (w = 0; w < workers; w++) {
    long share = runs / workers + (w < runs % workers ? 1 : 0);
    pid_t pid = fork();
    if (pid < 0) { fprintf(stderr, "cannot fork\n"); return 2; }
    if (pid == 0) {
      rng_state = 0x9E3779B97F4A7C15ull ^ (((unsigned long long) seed * 1000 + (unsigned long long) w) * 0xD1B54A32D192ED03ull);
      for (a = 0; a < 8; a++) { rnd(); }
      work(w, share);
      _exit(0);
    }
  }
  while (wait(&status) > 0) { if (!WIFEXITED(status) || WEXITSTATUS(status)) { failed++; } }
  done = totals->built + totals->refused + totals->crashes + totals->hangs;
  printf("%ld runs: %ld compiled, %ld refused with errors, %ld crashes, %ld hangs\n", done, totals->built, totals->refused, totals->crashes, totals->hangs);
  if (failed || done != runs) { fprintf(stderr, "%d workers failed, %ld of %ld runs done\n", failed, done, runs); return 2; }
  return totals->crashes || totals->hangs ? 1 : 0;
}
