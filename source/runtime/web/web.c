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

/* The web runtime: a page that runs the module with the browser as the host. `cherry build --target=web` writes a folder with
**
**   index.html   the page: a canvas, the loading bar, and the call that starts the program
**   cherry.js    the runtime: what the desktop runtime does (the natives of the language, files, the window, OpenGL), in JavaScript on WebGL 2
**   <name>.wasm  the program
**   <assets>/    the files the program reads at run time (--assets), listed in the page, and copied as they are
**
** Any static server shows it (a page cannot load a module from file://). The runtime itself is source/runtime/web/cherry_web.js, and the
** page source/runtime/web/index.html: both are embedded in the compiler. */

#include <dirent.h>
#include <sys/stat.h>

#include "cherry_web_js.inc"
#include "cherry_web_html.inc"

typedef struct {
  char *buf;
  size_t len;
  size_t cap;
} WebText;

static void web_add(WebText *t, const char *s, size_t n) {
  if (t->len + n + 1 > t->cap) {
    t->cap = (t->len + n + 1) * 2;
    t->buf = realloc(t->buf, t->cap);
  }
  memcpy(t->buf + t->len, s, n);
  t->len += n;
  t->buf[t->len] = '\0';
}

static void web_add_str(WebText *t, const char *s) { web_add(t, s, strlen(s)); }

/* A JSON string, safe inside a <script>: no `<` is left in it. */
static void web_add_json(WebText *t, const char *s) {
  web_add(t, "\"", 1);
  for (; *s; s++) {
    unsigned char c = (unsigned char) *s;
    char esc[8];
    if (c == '"' || c == '\\') { esc[0] = '\\'; esc[1] = (char) c; web_add(t, esc, 2); }
    else if (c < 0x20 || c == '<' || c == '>' || c == '&') { snprintf(esc, sizeof esc, "\\u%04x", c); web_add(t, esc, 6); }
    else { web_add(t, s, 1); }
  }
  web_add(t, "\"", 1);
}

static void web_add_html(WebText *t, const char *s) {
  for (; *s; s++) {
    if (*s == '&') { web_add_str(t, "&amp;"); }
    else if (*s == '<') { web_add_str(t, "&lt;"); }
    else if (*s == '>') { web_add_str(t, "&gt;"); }
    else { web_add(t, s, 1); }
  }
}

static int web_mkdir_p(const char *path) {
  char tmp[CHERRY_PATHMAX];
  char *p;
  snprintf(tmp, sizeof tmp, "%s", path);
  for (p = tmp + 1; *p; p++) {
    if (*p == '/') {
      *p = '\0';
      if (mkdir(tmp, 0777) != 0 && !is_folder(tmp)) { return 0; }
      *p = '/';
    }
  }
  return (mkdir(tmp, 0777) == 0) || is_folder(tmp);
}

typedef struct {
  WebText files;
  int count;
  size_t bytes;
} WebAssets;

/* Copies the files of `src` (and of its folders) to `<out>/<rel>`, and lists them, as `[path, size]`, for the page. Names that begin with a
** dot are left out. */
static int web_copy_tree(const char *src, const char *rel, const char *out, WebAssets *assets) {
  char **names;
  int n = file_names(src, NULL, &names), i, ok = 1;
  if (n < 0) { fail_msg("could not read '%s'", src); return 0; }
  for (i = 0; i < n && ok; i++) {
    char from[CHERRY_PATHMAX], to[CHERRY_PATHMAX], path[CHERRY_PATHMAX];
    snprintf(from, sizeof from, "%s/%s", src, names[i]);
    snprintf(path, sizeof path, "%s/%s", rel, names[i]);
    snprintf(to, sizeof to, "%s/%s", out, path);
    if (is_folder(from)) {
      ok = web_copy_tree(from, path, out, assets);
    } else {
      size_t size = 0;
      char *data = file_read(from, &size);
      char dir[CHERRY_PATHMAX];
      if (!data) { fail_msg("could not read '%s'", from); ok = 0; break; }
      snprintf(dir, sizeof dir, "%s", to);
      dir[path_dirlen(dir) ? path_dirlen(dir) - 1 : 0] = '\0';
      if (!web_mkdir_p(dir) || !file_write(to, data, size)) { fail_msg("could not write '%s'", to); ok = 0; }
      else {
        char num[32];
        if (assets->count) { web_add_str(&assets->files, ","); }
        web_add_str(&assets->files, "[");
        web_add_json(&assets->files, path);
        snprintf(num, sizeof num, ",%zu]", size);
        web_add_str(&assets->files, num);
        assets->count++;
        assets->bytes += size;
      }
      free(data);
    }
  }
  file_names_free(names, n);
  return ok;
}

/* The page, with the title and the start call in place of the marks of the template. */
static char* web_page(const char *title, const char *wasm_name, const WebAssets *assets, size_t *size) {
  WebText page = {0}, config = {0};
  const char *html = (const char*) cherry_web_html;
  size_t n = cherry_web_html_len, i = 0;
  web_add_str(&config, "{\"wasm\":");
  web_add_json(&config, wasm_name);
  web_add_str(&config, ",\"title\":");
  web_add_json(&config, title);
  web_add_str(&config, ",\"files\":[");
  if (assets->count) { web_add_str(&config, assets->files.buf); }
  web_add_str(&config, "]}");
  while (i < n) {
    if (n - i >= 9 && memcmp(html + i, "__TITLE__", 9) == 0) { web_add_html(&page, title); i += 9; }
    else if (n - i >= 10 && memcmp(html + i, "__CONFIG__", 10) == 0) { web_add_str(&page, config.buf); i += 10; }
    else { web_add(&page, html + i, 1); i++; }
  }
  free(config.buf);
  *size = page.len;
  return page.buf;
}

/* `name` titles the page and names the module; `out` is the folder to write; `assets` is a folder of files for the program to read at run
** time (NULL for none), found under its own name in the page, as the program reads them from the folder it runs in. */
static int web_build(const char *name, const unsigned char *wasm, size_t size, const char *out, const char *assets_dir) {
  char path[CHERRY_PATHMAX], wasm_name[CHERRY_PATHMAX], safe[CHERRY_PATHMAX];
  WebAssets assets = {0};
  char *page;
  size_t page_size, i;
  int ok = 1;

  for (i = 0; name[i] && i < sizeof safe - 1; i++) {
    unsigned char c = (unsigned char) name[i];
    safe[i] = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '-' || c == '_' ? (char) c : '_';
  }
  safe[i] = '\0';
  if (!safe[0]) { snprintf(safe, sizeof safe, "game"); }
  snprintf(wasm_name, sizeof wasm_name, "%s.wasm", safe);

  if (!web_mkdir_p(out)) { fail_msg("could not make the folder '%s'", out); return 0; }

  if (assets_dir) {
    char root[CHERRY_PATHMAX];
    const char *base;
    size_t n;
    snprintf(root, sizeof root, "%s", assets_dir);
    n = strlen(root);
    while (n > 1 && root[n - 1] == '/') { root[--n] = '\0'; }
    if (!is_folder(root)) { fail_msg("'%s' is not a folder (--assets)", assets_dir); return 0; }
    if (strcmp(root, ".") == 0 || strcmp(root, "..") == 0) {
      char *real = realpath(root, NULL);
      if (real) { snprintf(root, sizeof root, "%s", real); free(real); }
    }
    base = strrchr(root, '/');
    base = base && base[1] ? base + 1 : root;
    ok = web_copy_tree(root, base, out, &assets);
    if (!ok) { free(assets.files.buf); return 0; }
  }

  snprintf(path, sizeof path, "%s/%s", out, wasm_name);
  ok = file_write(path, wasm, size);
  if (!ok) { fail_msg("could not write '%s'", path); }
  if (ok) {
    snprintf(path, sizeof path, "%s/cherry.js", out);
    ok = file_write(path, cherry_web_js, cherry_web_js_len);
    if (!ok) { fail_msg("could not write '%s'", path); }
  }
  if (ok) {
    page = web_page(name, wasm_name, &assets, &page_size);
    snprintf(path, sizeof path, "%s/index.html", out);
    ok = file_write(path, page, page_size);
    if (!ok) { fail_msg("could not write '%s'", path); }
    free(page);
  }
  if (ok && assets.count) { printf("%d file(s), %.1f KB of assets\n", assets.count, (double) assets.bytes / 1024.0); }
  free(assets.files.buf);
  return ok;
}

static int web_start(const unsigned char *wasm, size_t size) {
  (void) wasm;
  (void) size;
  fprintf(stderr, "the web target is a page, not a program to run here: use `cherry build game.as --target=web -o dir`, "
    "and open dir with any static server (python3 -m http.server)\n");
  return 0;
}
