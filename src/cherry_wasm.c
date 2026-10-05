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

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define WASM_I32 0x7F
#define WASM_I64 0x7E
#define WASM_F32 0x7D
#define WASM_F64 0x7C

#define WASM_FUNC 0x00
#define WASM_MEM  0x02

typedef struct WasmBuf {
  unsigned char *p;
  size_t len;
  size_t cap;
} WasmBuf;

static void wasm_buf_grow(WasmBuf *b, size_t extra) {
  size_t cap;
  if (b->len + extra <= b->cap) { return; }
  cap = b->cap ? b->cap : 64;
  while (cap < b->len + extra) { cap *= 2; }
  b->p = realloc(b->p, cap);
  b->cap = cap;
}

static void wasm_buf_u8(WasmBuf *b, unsigned char v) {
  wasm_buf_grow(b, 1);
  b->p[b->len++] = v;
}

static void wasm_buf_bytes(WasmBuf *b, const void *data, size_t n) {
  wasm_buf_grow(b, n);
  memcpy(b->p + b->len, data, n);
  b->len += n;
}

static void wasm_buf_leb(WasmBuf *b, uint32_t v) {
  do {
    unsigned char byte = v & 0x7F;
    v >>= 7;
    if (v) { byte |= 0x80; }
    wasm_buf_u8(b, byte);
  } while (v);
}

static void wasm_buf_sleb(WasmBuf *b, int32_t v) {
  int more = 1;
  while (more) {
    unsigned char byte = v & 0x7F;
    v >>= 7;
    if ((v == 0 && !(byte & 0x40)) || (v == -1 && (byte & 0x40))) { more = 0; }
    else { byte |= 0x80; }
    wasm_buf_u8(b, byte);
  }
}

static void wasm_buf_f64(WasmBuf *b, double v) {
  union { double d; unsigned char c[8]; } u;
  u.d = v;
  wasm_buf_bytes(b, u.c, 8);
}

static void wasm_buf_name(WasmBuf *b, const char *name, size_t len) {
  wasm_buf_leb(b, (uint32_t) len);
  wasm_buf_bytes(b, name, len);
}

static void wasm_buf_free(WasmBuf *b) {
  free(b->p);
  b->p = NULL;
  b->len = 0;
  b->cap = 0;
}

typedef struct WasmType {
  unsigned char params[16];
  int nparams;
  unsigned char result;
  int has_result;
} WasmType;

typedef struct WasmImport {
  const char *mod;
  const char *name;
  int type_idx;
} WasmImport;

typedef struct WasmFunc {
  int type_idx;
  const char *export_name;
  const char *dbg_name;
  unsigned char locals[2048];
  int nlocals;
  WasmBuf code;
} WasmFunc;

typedef struct WasmData {
  int offset;
  const char *bytes;
  size_t len;
} WasmData;

typedef struct Wasm {
  WasmType *types;
  int ntypes;
  int ctypes;
  WasmImport *imports;
  int nimports;
  int cimports;
  WasmFunc *funcs;
  int nfuncs;
  int cfuncs;
  WasmData *datas;
  int ndatas;
  int cdatas;
  int memory_min;
  int memory_max;
  int table_min;
  int *elems;
  int nelems;
  int celems;
  unsigned char *globals;
  int nglobals;
  int cglobals;
} Wasm;

static void wasm_init(Wasm *w) {
  memset(w, 0, sizeof(*w));
}

static int wasm_add_type(Wasm *w, const unsigned char *params, int nparams,
    unsigned char result, int has_result) {
  WasmType *t;
  if (w->ntypes == w->ctypes) {
    w->ctypes = w->ctypes ? w->ctypes * 2 : 8;
    w->types = realloc(w->types, sizeof(WasmType) * (size_t) w->ctypes);
  }
  t = &w->types[w->ntypes];
  memset(t, 0, sizeof(*t));
  if (nparams > 16) { nparams = 16; }
  if (nparams) { memcpy(t->params, params, (size_t) nparams); }
  t->nparams = nparams;
  t->result = result;
  t->has_result = has_result;
  return w->ntypes++;
}

static int wasm_add_import(Wasm *w, const char *mod, const char *name, int type_idx) {
  WasmImport *im;
  if (w->nimports == w->cimports) {
    w->cimports = w->cimports ? w->cimports * 2 : 8;
    w->imports = realloc(w->imports, sizeof(WasmImport) * (size_t) w->cimports);
  }
  im = &w->imports[w->nimports];
  im->mod = mod;
  im->name = name;
  im->type_idx = type_idx;
  return w->nimports++;
}

static int wasm_add_func(Wasm *w, int type_idx, const char *export_name) {
  WasmFunc *f;
  if (w->nfuncs == w->cfuncs) {
    w->cfuncs = w->cfuncs ? w->cfuncs * 2 : 8;
    w->funcs = realloc(w->funcs, sizeof(WasmFunc) * (size_t) w->cfuncs);
  }
  f = &w->funcs[w->nfuncs];
  memset(f, 0, sizeof(*f));
  f->type_idx = type_idx;
  f->export_name = export_name;
  return w->nfuncs++;
}

static int wasm_add_local(WasmFunc *f, unsigned char type) {
  f->locals[f->nlocals++] = type;
  return f->nlocals - 1;
}

static int wasm_add_global(Wasm *w, unsigned char valtype) {
  if (w->nglobals == w->cglobals) {
    w->cglobals = w->cglobals ? w->cglobals * 2 : 8;
    w->globals = realloc(w->globals, (size_t) w->cglobals);
  }
  w->globals[w->nglobals] = valtype;
  return w->nglobals++;
}

static int wasm_add_elem(Wasm *w, int func_index) {
  if (w->nelems == w->celems) {
    w->celems = w->celems ? w->celems * 2 : 16;
    w->elems = realloc(w->elems, sizeof(int) * (size_t) w->celems);
  }
  w->elems[w->nelems] = func_index;
  return w->nelems++;
}

static int wasm_add_data(Wasm *w, int offset, const char *bytes, size_t len) {
  WasmData *d;
  if (w->ndatas == w->cdatas) {
    w->cdatas = w->cdatas ? w->cdatas * 2 : 8;
    w->datas = realloc(w->datas, sizeof(WasmData) * (size_t) w->cdatas);
  }
  d = &w->datas[w->ndatas];
  d->offset = offset;
  d->bytes = bytes;
  d->len = len;
  return w->ndatas++;
}

static void wasm_section(WasmBuf *out, int id, WasmBuf *payload) {
  wasm_buf_u8(out, (unsigned char) id);
  wasm_buf_leb(out, (uint32_t) payload->len);
  wasm_buf_bytes(out, payload->p, payload->len);
}

static void wasm_emit_types(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i, j;
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, (uint32_t) w->ntypes);
  for (i = 0; i < w->ntypes; i++) {
    WasmType *t = &w->types[i];
    wasm_buf_u8(&s, 0x60);
    wasm_buf_leb(&s, (uint32_t) t->nparams);
    for (j = 0; j < t->nparams; j++) { wasm_buf_u8(&s, t->params[j]); }
    wasm_buf_leb(&s, t->has_result ? 1u : 0u);
    if (t->has_result) { wasm_buf_u8(&s, t->result); }
  }
  wasm_section(out, 1, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_imports(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  if (!w->nimports) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, (uint32_t) w->nimports);
  for (i = 0; i < w->nimports; i++) {
    WasmImport *im = &w->imports[i];
    wasm_buf_name(&s, im->mod, strlen(im->mod));
    wasm_buf_name(&s, im->name, strlen(im->name));
    wasm_buf_u8(&s, WASM_FUNC);
    wasm_buf_leb(&s, (uint32_t) im->type_idx);
  }
  wasm_section(out, 2, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_functions(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  if (!w->nfuncs) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, (uint32_t) w->nfuncs);
  for (i = 0; i < w->nfuncs; i++) {
    wasm_buf_leb(&s, (uint32_t) w->funcs[i].type_idx);
  }
  wasm_section(out, 3, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_table(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  if (w->nelems == 0) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, 1);
  wasm_buf_u8(&s, 0x70);
  wasm_buf_u8(&s, 0x00);
  wasm_buf_leb(&s, (uint32_t) w->nelems);
  wasm_section(out, 4, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_elems(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  if (w->nelems == 0) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, 1);
  wasm_buf_leb(&s, 0);
  wasm_buf_u8(&s, 0x41);
  wasm_buf_sleb(&s, 0);
  wasm_buf_u8(&s, 0x0B);
  wasm_buf_leb(&s, (uint32_t) w->nelems);
  for (i = 0; i < w->nelems; i++) {
    wasm_buf_leb(&s, (uint32_t) w->elems[i]);
  }
  wasm_section(out, 9, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_memory(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  if (w->memory_min <= 0) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, 1);
  wasm_buf_u8(&s, w->memory_max > 0 ? 0x01 : 0x00);
  wasm_buf_leb(&s, (uint32_t) w->memory_min);
  if (w->memory_max > 0) { wasm_buf_leb(&s, (uint32_t) w->memory_max); }
  wasm_section(out, 5, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_globals(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  if (w->nglobals == 0) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, (uint32_t) w->nglobals);
  for (i = 0; i < w->nglobals; i++) {
    wasm_buf_u8(&s, w->globals[i]);
    wasm_buf_u8(&s, 0x01);
    if (w->globals[i] == WASM_F64) {
      wasm_buf_u8(&s, 0x44);
      wasm_buf_f64(&s, 0.0);
    } else {
      wasm_buf_u8(&s, 0x41);
      wasm_buf_sleb(&s, 0);
    }
    wasm_buf_u8(&s, 0x0B);
  }
  wasm_section(out, 6, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_exports(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  int count = w->memory_min > 0 ? 1 : 0;
  memset(&s, 0, sizeof(s));
  for (i = 0; i < w->nfuncs; i++) { if (w->funcs[i].export_name) { count++; } }
  wasm_buf_leb(&s, (uint32_t) count);
  for (i = 0; i < w->nfuncs; i++) {
    WasmFunc *f = &w->funcs[i];
    if (!f->export_name) { continue; }
    wasm_buf_name(&s, f->export_name, strlen(f->export_name));
    wasm_buf_u8(&s, WASM_FUNC);
    wasm_buf_leb(&s, (uint32_t) (w->nimports + i));
  }
  if (w->memory_min > 0) {
    wasm_buf_name(&s, "memory", 6);
    wasm_buf_u8(&s, WASM_MEM);
    wasm_buf_leb(&s, 0);
  }
  wasm_section(out, 7, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_code(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  if (!w->nfuncs) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, (uint32_t) w->nfuncs);
  for (i = 0; i < w->nfuncs; i++) {
    WasmFunc *f = &w->funcs[i];
    WasmBuf body;
    int j;
    memset(&body, 0, sizeof(body));
    wasm_buf_leb(&body, (uint32_t) f->nlocals);
    for (j = 0; j < f->nlocals; j++) {
      wasm_buf_leb(&body, 1u);
      wasm_buf_u8(&body, f->locals[j]);
    }
    wasm_buf_bytes(&body, f->code.p, f->code.len);
    wasm_buf_u8(&body, 0x0B);
    wasm_buf_leb(&s, (uint32_t) body.len);
    wasm_buf_bytes(&s, body.p, body.len);
    wasm_buf_free(&body);
  }
  wasm_section(out, 10, &s);
  wasm_buf_free(&s);
}

static void wasm_emit_datas(Wasm *w, WasmBuf *out) {
  WasmBuf s;
  int i;
  if (!w->ndatas) { return; }
  memset(&s, 0, sizeof(s));
  wasm_buf_leb(&s, (uint32_t) w->ndatas);
  for (i = 0; i < w->ndatas; i++) {
    WasmData *d = &w->datas[i];
    wasm_buf_leb(&s, 0);
    wasm_buf_u8(&s, 0x41);
    wasm_buf_sleb(&s, d->offset);
    wasm_buf_u8(&s, 0x0B);
    wasm_buf_leb(&s, (uint32_t) d->len);
    wasm_buf_bytes(&s, d->bytes, d->len);
  }
  wasm_section(out, 11, &s);
  wasm_buf_free(&s);
}

/* Custom "name" section: function names, for debuggers and stack traces. */
static void wasm_emit_names(Wasm *w, WasmBuf *out) {
  WasmBuf sub, sec;
  int i;
  char fallback[32];
  memset(&sub, 0, sizeof(sub));
  memset(&sec, 0, sizeof(sec));
  wasm_buf_leb(&sub, (uint32_t) (w->nimports + w->nfuncs));
  for (i = 0; i < w->nimports; i++) {
    wasm_buf_leb(&sub, (uint32_t) i);
    wasm_buf_name(&sub, w->imports[i].name, strlen(w->imports[i].name));
  }
  for (i = 0; i < w->nfuncs; i++) {
    const char *nm = w->funcs[i].dbg_name;
    if (!nm) { snprintf(fallback, sizeof fallback, "f%d", w->nimports + i); nm = fallback; }
    wasm_buf_leb(&sub, (uint32_t) (w->nimports + i));
    wasm_buf_name(&sub, nm, strlen(nm));
  }
  wasm_buf_name(&sec, "name", 4);
  wasm_buf_u8(&sec, 1);
  wasm_buf_leb(&sec, (uint32_t) sub.len);
  wasm_buf_bytes(&sec, sub.p, sub.len);
  wasm_section(out, 0, &sec);
  wasm_buf_free(&sub);
  wasm_buf_free(&sec);
}

static unsigned char* wasm_finish(Wasm *w, size_t *out_size) {
  WasmBuf out;
  int i;
  memset(&out, 0, sizeof(out));
  wasm_buf_bytes(&out, "\0asm", 4);
  wasm_buf_bytes(&out, "\x01\x00\x00\x00", 4);
  wasm_emit_types(w, &out);
  wasm_emit_imports(w, &out);
  wasm_emit_functions(w, &out);
  wasm_emit_table(w, &out);
  wasm_emit_memory(w, &out);
  wasm_emit_globals(w, &out);
  wasm_emit_exports(w, &out);
  wasm_emit_elems(w, &out);
  wasm_emit_code(w, &out);
  wasm_emit_datas(w, &out);
  wasm_emit_names(w, &out);

  for (i = 0; i < w->nfuncs; i++) { wasm_buf_free(&w->funcs[i].code); }
  free(w->types);
  free(w->imports);
  free(w->funcs);
  free(w->datas);
  free(w->elems);
  free(w->globals);
  *out_size = out.len;
  return out.p;
}
