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

#define _POSIX_C_SOURCE 199309L

#include <ctype.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "wasm3/wasm3.c"

typedef struct desktop_Handle {
  uint32_t ptr;
  uint32_t size;
  int refs;
} desktop_Handle;

typedef struct desktop_State desktop_State;
struct desktop_State {
  IM3Environment env;
  IM3Runtime runtime;
  IM3Module module;
  uint8_t *mem;
  uint32_t mem_size;
  uint32_t heap;
  uint32_t free_head;
  desktop_Handle *handles;
  uint32_t handle_count;
  uint32_t handle_cap;
};

static desktop_State desktop_runtime;

#define rt desktop_runtime
#define BOX_MAGIC 0x424f5831u

static int box_is(uint32_t ptr) {
  return ptr && ptr <= rt.mem_size - 16 &&
    *(uint32_t*) (rt.mem + ptr) == BOX_MAGIC;
}

static int heap_grow(uint32_t end) {
  uint32_t pages = (uint32_t) (((uint64_t) end + 0xFFFFu) >> 16);
  if (pages <= rt.mem_size / 0x10000u) { return 1; }
  if (ResizeMemory(rt.runtime, pages) != m3Err_none) { return 0; }
  rt.mem = m3_GetMemory(rt.runtime, &rt.mem_size, 0);
  return rt.mem && end <= rt.mem_size;
}

/* Block layout: [size:u32][next:u32] then payload. Payload is 8-aligned. */
static uint8_t* heap_alloc(uint32_t size) {
  uint32_t need = ((size + 8) + 7) & ~7u;
  uint32_t prev = 0;
  uint32_t cur = rt.free_head;
  while (cur) {
    uint32_t bsize = *(uint32_t*) (rt.mem + cur);
    uint32_t next = *(uint32_t*) (rt.mem + cur + 4);
    if (bsize >= need) {
      if (prev) { *(uint32_t*) (rt.mem + prev + 4) = next; }
      else { rt.free_head = next; }
      return rt.mem + cur + 8;
    }
    prev = cur;
    cur = next;
  }
  {
    uint32_t ptr = (rt.heap + 7) & ~7u;
    uint64_t end = (uint64_t) ptr + need;
    if (end > UINT32_MAX || !heap_grow((uint32_t) end)) { return NULL; }
    *(uint32_t*) (rt.mem + ptr) = need;
    *(uint32_t*) (rt.mem + ptr + 4) = 0;
    rt.heap = ptr + need;
    return rt.mem + ptr + 8;
  }
}

static void heap_free(uint8_t *payload) {
  uint32_t ptr;
  if (!payload || payload <= rt.mem) { return; }
  ptr = (uint32_t) (payload - rt.mem) - 8;
  *(uint32_t*) (rt.mem + ptr + 4) = rt.free_head;
  rt.free_head = ptr;
}

static desktop_Handle* handle_find(uint32_t ptr) {
  uint32_t i;
  for (i = 0; i < rt.handle_count; i++) {
    if (rt.handles[i].ptr == ptr) { return &rt.handles[i]; }
  }
  return NULL;
}

static void handle_push(uint32_t ptr, uint32_t size) {
  if (rt.handle_count == rt.handle_cap) {
    rt.handle_cap = rt.handle_cap ? rt.handle_cap * 2 : 64;
    rt.handles = realloc(rt.handles, sizeof(desktop_Handle) * rt.handle_cap);
  }
  rt.handles[rt.handle_count].ptr = ptr;
  rt.handles[rt.handle_count].size = size;
  rt.handles[rt.handle_count].refs = 0;
  rt.handle_count++;
}

static const char* host_trace(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (ptr && ptr < rt.mem_size) { printf("%s\n", (char*) (rt.mem + ptr)); }
  m3ApiSuccess();
}

static const char* host_trace_num(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  printf("%g\n", value);
  m3ApiSuccess();
}

static const char* host_strlen(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  uint32_t len = 0;
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (ptr && ptr < rt.mem_size) { while (rt.mem[ptr + len]) { len++; } }
  m3ApiReturn(len);
}

static const char* host_now(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(((double) clock() * 1000.0 / (double) CLOCKS_PER_SEC));
}

static const char* host_malloc(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  uint8_t *p;
  m3ApiGetArg(uint32_t, size);
  (void) runtime; (void) _ctx; (void) _mem;
  p = heap_alloc(size);
  m3ApiReturn(p ? (uint32_t) (p - rt.mem) : 0);
}

static const char* host_free(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (ptr != 0.0) { heap_free(rt.mem + (uint32_t) ptr); }
  m3ApiSuccess();
}

static const char* host_gc_alloc(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  uint8_t *p;
  m3ApiGetArg(uint32_t, size);
  (void) runtime; (void) _ctx; (void) _mem;
  p = heap_alloc(size);
  if (!p) { m3ApiReturn(0); }
  handle_push((uint32_t) (p - rt.mem), size);
  m3ApiReturn((uint32_t) (p - rt.mem));
}

static const char* host_gc_retain(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  desktop_Handle *h;
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  h = handle_find(ptr);
  if (h) { h->refs++; }
  m3ApiReturn(ptr);
}

static const char* host_gc_retain_ref(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  desktop_Handle *h;
  (void) runtime; (void) _ctx; (void) _mem;
  h = handle_find(ptr);
  if (h && !box_is(ptr)) { h->refs++; }
  m3ApiReturn(ptr);
}

static const char* host_gc_release(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  desktop_Handle *h;
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  h = handle_find(ptr);
  if (h && --h->refs <= 0) {
    uint32_t i;
    for (i = 0; i < rt.handle_count; i++) { if (&rt.handles[i] == h) { break; } }
    rt.handles[i] = rt.handles[rt.handle_count - 1];
    rt.handle_count--;
    m3ApiReturn(1u);
  }
  m3ApiReturn(0u);
}

static const char* host_gc_free(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (ptr) { heap_free(rt.mem + ptr); }
  m3ApiSuccess();
}

static const char* host_gc_refs(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  desktop_Handle *h;
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  h = handle_find(ptr);
  m3ApiReturn(h ? (uint32_t) h->refs : 0);
}

static const char* host_abort(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, msg);
  (void) runtime; (void) _ctx; (void) _mem;
  fprintf(stderr, "abort: %s\n", msg && msg < rt.mem_size ? (char*) (rt.mem + msg) : "?");
  return "abort";
}

static const char* host_memcpy(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, dst);
  m3ApiGetArg(uint32_t, src);
  m3ApiGetArg(uint32_t, n);
  (void) runtime; (void) _ctx; (void) _mem;
  memcpy(rt.mem + dst, rt.mem + src, n);
  m3ApiReturn(dst);
}

static const char* host_memset(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  m3ApiGetArg(uint32_t, val);
  m3ApiGetArg(uint32_t, n);
  (void) runtime; (void) _ctx; (void) _mem;
  memset(rt.mem + ptr, (int) val, n);
  m3ApiReturn(ptr);
}

static const char* host_strcmp(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(int32_t);
  m3ApiGetArg(uint32_t, a);
  m3ApiGetArg(uint32_t, b);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((int32_t) strcmp((char*) (rt.mem + a), (char*) (rt.mem + b)));
}

static const char* host_str_equal(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, a);
  m3ApiGetArg(uint32_t, b);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(strcmp((char*) (rt.mem + a), (char*) (rt.mem + b)) == 0 ? 1u : 0u);
}

static const char* host_str_concat(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  uint8_t *p;
  uint32_t la;
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, a);
  m3ApiGetArg(uint32_t, b);
  (void) runtime; (void) _ctx; (void) _mem;
  la = (uint32_t) strlen((char*) (rt.mem + a));
  {
    uint32_t lb = (uint32_t) strlen((char*) (rt.mem + b));
    p = heap_alloc(la + lb + 1);
    if (!p) { m3ApiReturn(0); }
    memcpy(p, rt.mem + a, la);
    memcpy(p + la, rt.mem + b, lb + 1);
  }
  m3ApiReturn((uint32_t) (p - rt.mem));
}

static const char* host_str_of_num(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  uint8_t *p;
  char buf[32];
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  if (value == (double) (long) value) { sprintf(buf, "%ld", (long) value); }
  else { sprintf(buf, "%g", value); }
  p = heap_alloc((uint32_t) strlen(buf) + 1);
  if (!p) { m3ApiReturn(0); }
  strcpy((char*) p, buf);
  m3ApiReturn((uint32_t) (p - rt.mem));
}

static const char* host_mem_alloc(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  uint8_t *p;
  m3ApiReturnType(double);
  m3ApiGetArg(double, size);
  (void) runtime; (void) _ctx; (void) _mem;
  p = heap_alloc((uint32_t) size);
  m3ApiReturn(p ? (double) (uint32_t) (p - rt.mem) : 0.0);
}

static const char* host_mem_load_f64(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(*(double*) (rt.mem + (uint32_t) ptr));
}

static const char* host_mem_store_f64(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, ptr);
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  *(double*) (rt.mem + (uint32_t) ptr) = value;
  m3ApiSuccess();
}

static const char* host_mem_load_i32(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) *(uint32_t*) (rt.mem + (uint32_t) ptr));
}

static const char* host_mem_store_i32(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, ptr);
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  *(uint32_t*) (rt.mem + (uint32_t) ptr) = (uint32_t) value;
  m3ApiSuccess();
}

static const char* host_mem_load_ptr(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(*(uint32_t*) (rt.mem + (uint32_t) ptr));
}

static const char* host_mem_store_ptr(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, ptr);
  m3ApiGetArg(uint32_t, value);
  (void) runtime; (void) _ctx; (void) _mem;
  *(uint32_t*) (rt.mem + (uint32_t) ptr) = value;
  m3ApiSuccess();
}

static uint32_t box_alloc(uint32_t tag) {
  uint8_t *mem = heap_alloc(16);
  uint32_t ptr;
  if (!mem) { return 0; }
  ptr = (uint32_t) (mem - rt.mem);
  handle_push(ptr, 16);
  rt.handles[rt.handle_count - 1].refs = 0;
  *(uint32_t*) (rt.mem + ptr) = BOX_MAGIC;
  *(uint32_t*) (rt.mem + ptr + 4) = tag;
  return ptr;
}

static const char* host_box_f64(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    uint32_t p = box_alloc(0);
    *(double*) (rt.mem + p + 8) = value;
    m3ApiReturn(p);
  }
}

static const char* host_box_ref(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ref);
  m3ApiGetArg(uint32_t, tag);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    uint32_t p = box_alloc(tag);
    *(double*) (rt.mem + p + 8) = (double) ref;
    m3ApiReturn(p);
  }
}

static const char* host_unbox_f64(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { m3ApiReturn(0.0); }
  if (!box_is(ptr)) { m3ApiReturn(0.0); }
  {
    uint32_t tag = *(uint32_t*) (rt.mem + ptr + 4);
    if (tag == 0 || tag == 1) { m3ApiReturn(*(double*) (rt.mem + ptr + 8)); }
    m3ApiReturn(0.0);
  }
}

static const char* host_unbox_ref(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { m3ApiReturn(0); }
  if (!box_is(ptr)) { m3ApiReturn(ptr); }
  m3ApiReturn((uint32_t) *(double*) (rt.mem + ptr + 8));
}

static const char* host_unbox_tag(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { m3ApiReturn(4); }
  if (!box_is(ptr)) { m3ApiReturn(3); }
  m3ApiReturn(*(uint32_t*) (rt.mem + ptr + 4));
}

static const char* host_box_tag(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { m3ApiReturn(4.0); }
  if (!box_is(ptr)) { m3ApiReturn(3.0); }
  m3ApiReturn((double) *(uint32_t*) (rt.mem + ptr + 4));
}

#define MATH1(NAME, EXPR) \
  static const char* host_math_##NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, x); \
    (void) runtime; (void) _ctx; (void) _mem; \
    m3ApiReturn(EXPR); \
  }
#define MATH2(NAME, EXPR) \
  static const char* host_math_##NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, a); \
    m3ApiGetArg(double, b); \
    (void) runtime; (void) _ctx; (void) _mem; \
    m3ApiReturn(EXPR); \
  }

MATH1(abs, fabs(x))
MATH1(sqrt, sqrt(x))
MATH1(floor, floor(x))
MATH1(ceil, ceil(x))
MATH1(round, floor(x + 0.5))
MATH1(sin, sin(x))
MATH1(cos, cos(x))
MATH1(tan, tan(x))
MATH1(asin, asin(x))
MATH1(acos, acos(x))
MATH1(atan, atan(x))
MATH1(exp, exp(x))
MATH1(log, log(x))
MATH2(pow, pow(a, b))
MATH2(atan2, atan2(a, b))
MATH2(min, a < b ? a : b)
MATH2(max, a > b ? a : b)

static const char* host_math_random(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) rand() / ((double) RAND_MAX + 1.0));
}

static uint32_t new_string(const char *s, size_t n) {
  uint8_t *p = heap_alloc((uint32_t) n + 1);
  memcpy(p, s, n);
  p[n] = 0;
  return (uint32_t) (p - rt.mem);
}

static const char* host_str_charAt(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, idx);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    if (idx < 0 || (size_t) idx >= len) { m3ApiReturn(new_string("", 0)); }
    m3ApiReturn(new_string(cs + (int) idx, 1));
  }
}

static const char* host_str_charCodeAt(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, idx);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    if (idx < 0 || (size_t) idx >= len) { m3ApiReturn(-1.0); }
    m3ApiReturn((double) (unsigned char) cs[(int) idx]);
  }
}

static const char* host_str_indexOf(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(uint32_t, sub);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *p = strstr((char*) (rt.mem + s), (char*) (rt.mem + sub));
    m3ApiReturn(p ? (double) (p - (char*) (rt.mem + s)) : -1.0);
  }
}

static const char* host_str_substr(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, start);
  m3ApiGetArg(double, length);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    int st = (int) start;
    int ln = (int) length;
    if (st < 0) { m3ApiReturn(new_string("", 0)); }
    if (ln < 0 || (size_t) (st + ln) > len) { ln = (int) len - st; }
    if (ln < 0) { ln = 0; }
    m3ApiReturn(new_string(cs + st, (size_t) ln));
  }
}

static const char* host_str_substring(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, start);
  m3ApiGetArg(double, end);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    int a = (int) start;
    int b = (int) end;
    if (b < 0) { b = (int) len; }
    if (a < 0) { a = 0; }
    if (b > (int) len) { b = (int) len; }
    if (b < a) { int t = a; a = b; b = t; }
    m3ApiReturn(new_string(cs + a, (size_t) (b - a)));
  }
}

static const char* host_str_toUpperCase(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    uint8_t *p = heap_alloc((uint32_t) len + 1);
    size_t i;
    for (i = 0; i < len; i++) { p[i] = (uint8_t) toupper((unsigned char) cs[i]); }
    p[len] = 0;
    m3ApiReturn((uint32_t) (p - rt.mem));
  }
}

static const char* host_str_toLowerCase(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    uint8_t *p = heap_alloc((uint32_t) len + 1);
    size_t i;
    for (i = 0; i < len; i++) { p[i] = (uint8_t) tolower((unsigned char) cs[i]); }
    p[len] = 0;
    m3ApiReturn((uint32_t) (p - rt.mem));
  }
}

static const char* host_str_trim(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    const char *cs = (char*) (rt.mem + s);
    size_t len = strlen(cs);
    size_t a = 0, b = len;
    while (a < b && isspace((unsigned char) cs[a])) { a++; }
    while (b > a && isspace((unsigned char) cs[b - 1])) { b--; }
    m3ApiReturn(new_string(cs + a, b - a));
  }
}

static const char* host_parse_float(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(strtod((char*) (rt.mem + s), NULL));
}

static const char* host_parse_int(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, radix);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) strtol((char*) (rt.mem + s), NULL, (int) radix));
}

static const char* host_value_equal(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, a);
  m3ApiGetArg(uint32_t, b);
  (void) runtime; (void) _ctx; (void) _mem;
  if (a == b) { m3ApiReturn(1u); }
  if (!a || !b) { m3ApiReturn(0u); }
  {
    uint32_t ta = *(uint32_t*) (rt.mem + a + 4);
    uint32_t tb = *(uint32_t*) (rt.mem + b + 4);
    ta &= 0xFF; tb &= 0xFF;
    if (ta != tb) { m3ApiReturn(0u); }
    {
      double va = *(double*) (rt.mem + a + 8);
      double vb = *(double*) (rt.mem + b + 8);
      if (ta == 2) { m3ApiReturn(strcmp((char*) (rt.mem + (uint32_t) va), (char*) (rt.mem + (uint32_t) vb)) == 0 ? 1u : 0u); }
      if (ta == 3) { m3ApiReturn((uint32_t) va == (uint32_t) vb ? 1u : 0u); }
      m3ApiReturn(va == vb ? 1u : 0u);
    }
  }
}

static const char* host_str_of_box(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { m3ApiReturn(0); }
  {
    uint32_t tag = *(uint32_t*) (rt.mem + ptr + 4);
    double v = *(double*) (rt.mem + ptr + 8);
    if (tag == 2) { m3ApiReturn((uint32_t) v); }
    if (tag == 1) {
      uint8_t *p = heap_alloc(6);
      strcpy((char*) p, v != 0.0 ? "true" : "false");
      m3ApiReturn((uint32_t) (p - rt.mem));
    }
    if (tag == 4) {
      uint8_t *p = heap_alloc(5);
      strcpy((char*) p, "null");
      m3ApiReturn((uint32_t) (p - rt.mem));
    }
    if (tag == 0) {
      char buf[32];
      uint8_t *p;
      if (v == (double) (long) v) { sprintf(buf, "%ld", (long) v); }
      else { sprintf(buf, "%g", v); }
      p = heap_alloc((uint32_t) strlen(buf) + 1);
      strcpy((char*) p, buf);
      m3ApiReturn((uint32_t) (p - rt.mem));
    }
  }
  m3ApiReturn(0);
}

static const char* host_print_box(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { printf("null\n"); m3ApiSuccess(); }
  {
    uint32_t tag = *(uint32_t*) (rt.mem + ptr + 4);
    double v = *(double*) (rt.mem + ptr + 8);
    if (tag == 0) {
      if (v == (double) (long) v) { printf("%ld\n", (long) v); }
      else { printf("%g\n", v); }
    } else if (tag == 1) {
      printf("%s\n", v != 0.0 ? "true" : "false");
    } else if (tag == 2) {
      printf("%s\n", (char*) (rt.mem + (uint32_t) v));
    } else if (tag == 4) {
      printf("null\n");
    } else {
      printf("[object]\n");
    }
  }
  m3ApiSuccess();
}

static void desktop_core_link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "trace",      "v(i)",   host_trace },
    { "trace_num",  "v(F)",   host_trace_num },
    { "strlen",     "i(i)",   host_strlen },
    { "malloc",     "i(i)",   host_malloc },
    { "free",       "v(i)",   host_free },
    { "gc_alloc",   "i(i)",   host_gc_alloc },
    { "gc_retain",  "i(i)",   host_gc_retain },
    { "gc_retain_ref", "i(i)", host_gc_retain_ref },
    { "gc_release", "i(i)",   host_gc_release },
    { "gc_free",    "v(i)",   host_gc_free },
    { "gc_refs",    "i(i)",   host_gc_refs },
    { "now",        "F()",    host_now },
    { "abort",      "v(iiii)", host_abort },
    { "memcpy",     "i(iii)", host_memcpy },
    { "memset",     "i(iii)", host_memset },
    { "strcmp",     "i(ii)",  host_strcmp },
    { "str_equal",  "i(ii)",  host_str_equal },
    { "str_concat", "i(ii)",  host_str_concat },
    { "str_of_num", "i(F)",   host_str_of_num },
    { "str_of_box", "i(i)",   host_str_of_box },
    { "value_equal", "i(ii)", host_value_equal },
    { "parseFloat", "F(i)", host_parse_float },
    { "parseInt", "F(iF)", host_parse_int },
    { "str_charAt", "i(iF)", host_str_charAt },
    { "str_charCodeAt", "F(iF)", host_str_charCodeAt },
    { "str_indexOf", "F(ii)", host_str_indexOf },
    { "str_substr", "i(iFF)", host_str_substr },
    { "str_substring", "i(iFF)", host_str_substring },
    { "str_toUpperCase", "i(i)", host_str_toUpperCase },
    { "str_toLowerCase", "i(i)", host_str_toLowerCase },
    { "str_trim", "i(i)", host_str_trim },
    { "abs", "F(F)", host_math_abs },   { "sqrt", "F(F)", host_math_sqrt },
    { "floor", "F(F)", host_math_floor }, { "ceil", "F(F)", host_math_ceil },
    { "round", "F(F)", host_math_round }, { "sin", "F(F)", host_math_sin },
    { "cos", "F(F)", host_math_cos },   { "tan", "F(F)", host_math_tan },
    { "asin", "F(F)", host_math_asin }, { "acos", "F(F)", host_math_acos },
    { "atan", "F(F)", host_math_atan }, { "exp", "F(F)", host_math_exp },
    { "log", "F(F)", host_math_log },   { "pow", "F(FF)", host_math_pow },
    { "atan2", "F(FF)", host_math_atan2 }, { "min", "F(FF)", host_math_min },
    { "max", "F(FF)", host_math_max },  { "random", "F()", host_math_random },
    { "cherry_print", "v(i)", host_print_box },
    { "cherry_now", "F()",    host_now },
    { "mem_alloc",    "F(F)",   host_mem_alloc },
    { "mem_load_f64", "F(F)",   host_mem_load_f64 },
    { "mem_store_f64","v(FF)",  host_mem_store_f64 },
    { "mem_load_i32", "F(F)",   host_mem_load_i32 },
    { "mem_store_i32","v(FF)",  host_mem_store_i32 },
    { "mem_load_ptr", "i(F)",   host_mem_load_ptr },
    { "mem_store_ptr","v(Fi)",  host_mem_store_ptr },
    { "box_f64",   "i(F)",  host_box_f64 },
    { "box_ref",   "i(ii)", host_box_ref },
    { "unbox_f64", "F(i)",  host_unbox_f64 },
    { "unbox_ref", "i(i)",  host_unbox_ref },
    { "unbox_tag", "i(i)",  host_unbox_tag },
    { "box_tag",   "F(i)",  host_box_tag },
    { "__release", "i(i)",  host_gc_release },
    { "mem_free",  "v(F)",  host_free },
    { "ref_free",  "v(i)",  host_gc_free },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
}

#define SOKOL_NO_ENTRY
#undef any
#include "desktop_gpu.c"
#include "desktop_window.c"

static int fail(const char *where, M3Result result) {
  M3ErrorInfo info;
  m3_GetErrorInfo(desktop_runtime.runtime, &info);
  fprintf(stderr, "%s: %s", where, result);
  if (info.message) { fprintf(stderr, " (%s)", info.message); }
  fputc('\n', stderr);
  return EXIT_FAILURE;
}

static int desktop_start(uint8_t *wasm, uint32_t size) {
  IM3Function fn;
  M3Result result;

  desktop_runtime.env = m3_NewEnvironment();
  desktop_runtime.runtime = m3_NewRuntime(desktop_runtime.env, 256 * 1024, NULL);
  result = m3_ParseModule(desktop_runtime.env, &desktop_runtime.module, wasm, size);
  if (result) { return fail("parse", result); }
  result = m3_LoadModule(desktop_runtime.runtime, desktop_runtime.module);
  if (result) { return fail("load", result); }
  desktop_core_link(desktop_runtime.module);
  desktop_gpu_link(desktop_runtime.module);
  desktop_window_link(desktop_runtime.module);
  desktop_runtime.mem = m3_GetMemory(desktop_runtime.runtime,
    &desktop_runtime.mem_size, 0);
  desktop_runtime.heap = 0x10000;

  result = m3_FindFunction(&fn, desktop_runtime.runtime, "main");
  if (result) { return fail("main", result); }
  result = m3_CallV(fn);
  if (result) { return fail("run", result); }
  desktop_window_run();

  m3_FreeRuntime(desktop_runtime.runtime);
  m3_FreeEnvironment(desktop_runtime.env);
  free(desktop_runtime.handles);
  return EXIT_SUCCESS;
}
