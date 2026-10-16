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
**   <name>.data  the files the program reads at run time (--embed-data), a list of where each one is, then the files
**
** Any static server shows it (a page cannot load a module from file://). The runtime is the web_*.js files of this folder, in the order of
** the desktop runtime (base, fs, window, opengl, then web.js), joined into one script by bundle.sh; with index.html, it is embedded in the
** compiler by build.sh. */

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
  WebText bytes;
  WebText entries;
  int count;
} WebData;

/* Appends a file to the data, and its [path, offset, size] to the list of the page. */
static int web_pack_file(const char *from, const char *path, WebData *pack) {
  size_t size = 0;
  char *bytes = file_read(from, &size);
  char tail[64];
  if (!bytes) { fail_msg("could not read '%s'", from); return 0; }
  if (pack->count) { web_add_str(&pack->entries, ","); }
  web_add_str(&pack->entries, "[");
  web_add_json(&pack->entries, path);
  snprintf(tail, sizeof tail, ",%zu,%zu]", pack->bytes.len, size);
  web_add_str(&pack->entries, tail);
  web_add(&pack->bytes, bytes, size);
  pack->count++;
  free(bytes);
  return 1;
}

/* Files and folders are put in the data under the path they were given, as the program reads them from the folder it runs in. Names that
** begin with a dot are left out. */
static int web_pack_path(const char *from, const char *path, WebData *pack) {
  char **names;
  int n, i, ok = 1;
  if (!is_folder(from)) { return web_pack_file(from, path, pack); }
  n = file_names(from, NULL, &names);
  if (n < 0) { fail_msg("could not read '%s'", from); return 0; }
  for (i = 0; i < n && ok; i++) {
    char sub_from[CHERRY_PATHMAX], sub_path[CHERRY_PATHMAX];
    snprintf(sub_from, sizeof sub_from, "%s/%s", from, names[i]);
    snprintf(sub_path, sizeof sub_path, "%s/%s", path, names[i]);
    ok = web_pack_path(sub_from, sub_path, pack);
  }
  file_names_free(names, n);
  return ok;
}

static int web_pack(const char *given, WebData *pack) {
  char from[CHERRY_PATHMAX];
  const char *path = given;
  size_t n;
  while (path[0] == '.' && path[1] == '/') { path += 2; }
  snprintf(from, sizeof from, "%s", path);
  n = strlen(from);
  while (n > 1 && from[n - 1] == '/') { from[--n] = '\0'; }
  if (from[0] == '/' || strcmp(from, "..") == 0 || strncmp(from, "../", 3) == 0 || strstr(from, "/../")) {
    fail_msg("'%s' is outside of the folder the program runs in: build from the folder that has it", given);
    return 0;
  }
  if (access(from, R_OK) != 0) { fail_msg("could not find '%s' (--embed-data)", given); return 0; }
  return web_pack_path(from, from, pack);
}

/* The page, with the title and the start call in place of the marks of the template. */
static char* web_page(const char *title, const char *wasm_name, const char *data_name, size_t *size) {
  WebText page = {0}, config = {0};
  const char *html = (const char*) cherry_web_html;
  size_t n = cherry_web_html_len, i = 0;
  web_add_str(&config, "{\"wasm\":");
  web_add_json(&config, wasm_name);
  web_add_str(&config, ",\"title\":");
  web_add_json(&config, title);
  if (data_name) {
    web_add_str(&config, ",\"data\":");
    web_add_json(&config, data_name);
  }
  web_add_str(&config, "}");
  while (i < n) {
    if (n - i >= 9 && memcmp(html + i, "__TITLE__", 9) == 0) { web_add_html(&page, title); i += 9; }
    else if (n - i >= 10 && memcmp(html + i, "__CONFIG__", 10) == 0) { web_add_str(&page, config.buf); i += 10; }
    else { web_add(&page, html + i, 1); i++; }
  }
  free(config.buf);
  *size = page.len;
  return page.buf;
}

/* The data file: the size of the list (4 bytes, little endian), the list of [path, offset, size] as JSON, then the files. Offsets count from
** the first file. */
static void web_data_file(const WebData *pack, WebText *file) {
  size_t list = pack->entries.len + 2;
  unsigned char head[4];
  head[0] = (unsigned char) list;
  head[1] = (unsigned char) (list >> 8);
  head[2] = (unsigned char) (list >> 16);
  head[3] = (unsigned char) (list >> 24);
  web_add(file, (const char*) head, 4);
  web_add_str(file, "[");
  web_add_str(file, pack->entries.buf);
  web_add_str(file, "]");
  web_add(file, pack->bytes.buf, pack->bytes.len);
}

/* `name` titles the page and names the module and the data; `out` is the folder to write; `embeds` are the files and folders for the
** program to read at run time, which go in one data file. */
static int web_build(const char *name, const unsigned char *wasm, size_t size, const char *out, const char *const *embeds, int nembeds) {
  char path[CHERRY_PATHMAX], wasm_name[CHERRY_PATHMAX], data_name[CHERRY_PATHMAX], safe[CHERRY_PATHMAX];
  WebData pack = {0};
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
  snprintf(data_name, sizeof data_name, "%s.data", safe);

  for (i = 0; i < (size_t) nembeds && ok; i++) { ok = web_pack(embeds[i], &pack); }
  if (ok && !web_mkdir_p(out)) { fail_msg("could not make the folder '%s'", out); ok = 0; }

  if (ok) {
    snprintf(path, sizeof path, "%s/%s", out, wasm_name);
    ok = file_write(path, wasm, size);
    if (!ok) { fail_msg("could not write '%s'", path); }
  }
  if (ok && pack.count) {
    WebText file = {0};
    web_data_file(&pack, &file);
    snprintf(path, sizeof path, "%s/%s", out, data_name);
    ok = file_write(path, file.buf, file.len);
    if (!ok) { fail_msg("could not write '%s'", path); }
    free(file.buf);
  }
  if (ok) {
    snprintf(path, sizeof path, "%s/cherry.js", out);
    ok = file_write(path, cherry_web_js, cherry_web_js_len);
    if (!ok) { fail_msg("could not write '%s'", path); }
  }
  if (ok) {
    page = web_page(name, wasm_name, pack.count ? data_name : NULL, &page_size);
    snprintf(path, sizeof path, "%s/index.html", out);
    ok = file_write(path, page, page_size);
    if (!ok) { fail_msg("could not write '%s'", path); }
    free(page);
  }
  if (ok && pack.count) { printf("%d file(s), %.1f KB of data\n", pack.count, (double) pack.bytes.len / 1024.0); }
  free(pack.bytes.buf);
  free(pack.entries.buf);
  return ok;
}

static int web_start(const unsigned char *wasm, size_t size) {
  (void) wasm;
  (void) size;
  fprintf(stderr, "the web target is a page, not a program to run here: use `cherry build game.as --target=web -o dir`, "
    "and open dir with any static server (python3 -m http.server)\n");
  return 0;
}
