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
#include <time.h>
#include <stdlib.h>
#include <string.h>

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
  uint32_t free_small[33];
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

/* Block layout: [size:u32][next:u32] then payload. Payload is 8-aligned.
** Blocks up to 256 bytes live in exact-size free lists (index = size / 8),
** bigger ones in a single first-fit list. */
#define HEAP_SMALL_MAX 256

static uint8_t* heap_alloc(uint32_t size) {
  uint32_t need = ((size + 8) + 7) & ~7u;
  if (need <= HEAP_SMALL_MAX) {
    uint32_t head = rt.free_small[need / 8];
    if (head) {
      rt.free_small[need / 8] = *(uint32_t*) (rt.mem + head + 4);
      return rt.mem + head + 8;
    }
  } else {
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
  uint32_t ptr, bsize;
  if (!payload || payload <= rt.mem) { return; }
  ptr = (uint32_t) (payload - rt.mem) - 8;
  bsize = *(uint32_t*) (rt.mem + ptr);
  if (bsize <= HEAP_SMALL_MAX) {
    *(uint32_t*) (rt.mem + ptr + 4) = rt.free_small[bsize / 8];
    rt.free_small[bsize / 8] = ptr;
  } else {
    *(uint32_t*) (rt.mem + ptr + 4) = rt.free_head;
    rt.free_head = ptr;
  }
}

/* Open-addressing hash table keyed by payload pointer (ptr == 0 is empty).
** Capacity is a power of two and load stays under 1/2. */
static uint32_t handle_hash(uint32_t ptr, uint32_t mask) {
  return ((ptr >> 3) * 2654435761u) & mask;
}

static desktop_Handle* handle_find(uint32_t ptr) {
  uint32_t mask, i;
  if (!rt.handle_cap || !ptr) { return NULL; }
  mask = rt.handle_cap - 1;
  for (i = handle_hash(ptr, mask); rt.handles[i].ptr; i = (i + 1) & mask) {
    if (rt.handles[i].ptr == ptr) { return &rt.handles[i]; }
  }
  return NULL;
}

static void handle_insert(desktop_Handle h) {
  uint32_t mask = rt.handle_cap - 1;
  uint32_t i = handle_hash(h.ptr, mask);
  while (rt.handles[i].ptr) { i = (i + 1) & mask; }
  rt.handles[i] = h;
}

static void handle_grow(void) {
  desktop_Handle *old = rt.handles;
  uint32_t old_cap = rt.handle_cap, i;
  rt.handle_cap = old_cap ? old_cap * 2 : 256;
  rt.handles = calloc(rt.handle_cap, sizeof(desktop_Handle));
  for (i = 0; i < old_cap; i++) {
    if (old[i].ptr) { handle_insert(old[i]); }
  }
  free(old);
}

static void handle_push(uint32_t ptr, uint32_t size) {
  desktop_Handle h;
  if ((rt.handle_count + 1) * 2 > rt.handle_cap) { handle_grow(); }
  h.ptr = ptr;
  h.size = size;
  h.refs = 0;
  handle_insert(h);
  rt.handle_count++;
}

/* Removes an entry, shifting the following probe run back (no tombstones). */
static void handle_remove(desktop_Handle *h) {
  uint32_t mask = rt.handle_cap - 1;
  uint32_t i = (uint32_t) (h - rt.handles);
  uint32_t j = i;
  for (;;) {
    uint32_t k;
    j = (j + 1) & mask;
    if (!rt.handles[j].ptr) { break; }
    k = handle_hash(rt.handles[j].ptr, mask);
    if ((j > i && (k <= i || k > j)) || (j < i && (k <= i && k > j))) {
      rt.handles[i] = rt.handles[j];
      i = j;
    }
  }
  rt.handles[i].ptr = 0;
  rt.handle_count--;
}


/* Number -> string the way ActionScript prints it: shortest text that reads
** back to the same double, "NaN" / "Infinity", exponent form from 1e21. */
static void format_number(char *buf, size_t size, double v) {
  int prec;
  if (v != v) { snprintf(buf, size, "NaN"); return; }
  if (v > 1.7976931348623157e308) { snprintf(buf, size, "Infinity"); return; }
  if (v < -1.7976931348623157e308) { snprintf(buf, size, "-Infinity"); return; }
  if (v == 0) { snprintf(buf, size, "0"); return; }
  for (prec = 1; prec <= 17; prec++) {
    snprintf(buf, size, "%.*g", prec, v);
    if (strtod(buf, NULL) == v) { break; }
  }
  {
    /* 1e-07 -> 1e-7, as ActionScript prints it */
    char *e = strchr(buf, 'e');
    if (e && e[1] == '-' && e[2] == '0') { memmove(e + 2, e + 3, strlen(e + 3) + 1); }
  }
  if (strchr(buf, 'e') && fabs(v) < 1e21 && fabs(v) >= 1e-6) {
    snprintf(buf, size, "%.*f", fabs(v) >= 1 ? 0 : 20, v);
    if (fabs(v) < 1) {
      char *end = buf + strlen(buf);
      while (end > buf + 1 && end[-1] == '0') { *--end = '\0'; }
    }
  }
}

static const char* host_trace(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (ptr && ptr < rt.mem_size) { printf("%s\n", (char*) (rt.mem + ptr)); }
  else { printf("null\n"); }
  m3ApiSuccess();
}

static const char* host_eprint(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (ptr && box_is(ptr)) {
    uint32_t tag = *(uint32_t*) (rt.mem + ptr + 4) & 0xFF;
    double v = *(double*) (rt.mem + ptr + 8);
    if (tag == 2 && (uint32_t) v) { fprintf(stderr, "%s\n", (char*) (rt.mem + (uint32_t) v)); }
  }
  m3ApiSuccess();
}

static const char* host_trace_num(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  { char nb[40]; format_number(nb, sizeof nb, value); printf("%s\n", nb); }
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
  memset(p, 0, size);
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
  if (h) { h->refs++; }
  m3ApiReturn(ptr);
}

static const char* host_gc_release(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  desktop_Handle *h;
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  h = handle_find(ptr);
  if (h && --h->refs <= 0) {
    handle_remove(h);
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
  if (!a || !b) { m3ApiReturn(a == b ? 1u : 0u); }
  m3ApiReturn(strcmp((char*) (rt.mem + a), (char*) (rt.mem + b)) == 0 ? 1u : 0u);
}

static const char* host_str_concat(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  uint8_t *p;
  uint32_t la;
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, a);
  m3ApiGetArg(uint32_t, b);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    uint32_t lb;
    la = a ? (uint32_t) strlen((char*) (rt.mem + a)) : 4;
    lb = b ? (uint32_t) strlen((char*) (rt.mem + b)) : 4;
    p = heap_alloc(la + lb + 1);
    if (!p) { m3ApiReturn(0); }
    /* heap_alloc may have moved the memory: read the sources again */
    memcpy(p, a ? (char*) (rt.mem + a) : "null", la);
    memcpy(p + la, b ? (char*) (rt.mem + b) : "null", lb);
    p[la + lb] = 0;
  }
  m3ApiReturn((uint32_t) (p - rt.mem));
}

static const char* host_str_of_num(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  uint8_t *p;
  char buf[32];
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, value);
  (void) runtime; (void) _ctx; (void) _mem;
  format_number(buf, sizeof buf, value);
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

static const char* host_getTimer(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  static struct timespec start;
  struct timespec now;
  (void) runtime; (void) _ctx; (void) _mem;
  if (start.tv_sec == 0 && start.tv_nsec == 0) { clock_gettime(CLOCK_MONOTONIC, &start); }
  clock_gettime(CLOCK_MONOTONIC, &now);
  m3ApiReturn((double) (now.tv_sec - start.tv_sec) * 1000.0 +
    (double) (now.tv_nsec - start.tv_nsec) / 1000000.0);
}

static uint32_t new_string(const char *s, size_t n) {
  uint8_t *p = heap_alloc((uint32_t) n + 1);
  if (!p) { return 0; }
  memcpy(p, s, n);
  p[n] = 0;
  return (uint32_t) (p - rt.mem);
}

/* Copy of n bytes at `offset` in linear memory; the allocation may move the memory, so the source is re-read after it. */
static uint32_t new_string_at(uint32_t offset, size_t n) {
  uint8_t *p = heap_alloc((uint32_t) n + 1);
  if (!p) { return 0; }
  memmove(p, rt.mem + offset, n);
  p[n] = 0;
  return (uint32_t) (p - rt.mem);
}

static const char* host_str_length(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(s ? (double) strlen((char*) (rt.mem + s)) : 0.0);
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
    m3ApiReturn(new_string_at(s + (uint32_t) idx, 1));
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
    m3ApiReturn(new_string_at(s + (uint32_t) st, (size_t) ln));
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
    m3ApiReturn(new_string_at(s + (uint32_t) a, (size_t) (b - a)));
  }
}

static const char* host_str_toUpperCase(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, s);
  (void) runtime; (void) _ctx; (void) _mem;
  {
    size_t len = strlen((char*) (rt.mem + s));
    uint8_t *p = heap_alloc((uint32_t) len + 1);
    const char *cs;
    size_t i;
    if (!p) { m3ApiReturn(0); }
    cs = (char*) (rt.mem + s);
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
    size_t len = strlen((char*) (rt.mem + s));
    uint8_t *p = heap_alloc((uint32_t) len + 1);
    const char *cs;
    size_t i;
    if (!p) { m3ApiReturn(0); }
    cs = (char*) (rt.mem + s);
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
    m3ApiReturn(new_string_at(s + (uint32_t) a, (size_t) (b - a)));
  }
}

static const char* host_str_fromCode(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, code);
  char buf[4];
  int n = 0;
  unsigned cp = ((unsigned) (long) code) & 0xFFFF;
  (void) runtime; (void) _ctx; (void) _mem;
  if (cp < 0x80) { buf[n++] = (char) cp; }
  else if (cp < 0x800) { buf[n++] = (char) (0xC0 | (cp >> 6)); buf[n++] = (char) (0x80 | (cp & 0x3F)); }
  else { buf[n++] = (char) (0xE0 | (cp >> 12)); buf[n++] = (char) (0x80 | ((cp >> 6) & 0x3F)); buf[n++] = (char) (0x80 | (cp & 0x3F)); }
  m3ApiReturn(new_string(buf, (size_t) n));
}

static const char* host_str_fromByte(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, code);
  char b = (char) ((unsigned) (long) code & 0xFF);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(new_string(&b, 1));
}

static const char* host_num_toFixed(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, v);
  m3ApiGetArg(double, digits);
  char buf[400];
  int d = (int) digits;
  (void) runtime; (void) _ctx; (void) _mem;
  if (d < 0) { d = 0; }
  if (d > 20) { d = 20; }
  if (v != v) { m3ApiReturn(new_string("NaN", 3)); }
  if (v > 1e21 || v < -1e21) { format_number(buf, sizeof buf, v); m3ApiReturn(new_string(buf, strlen(buf))); }
  snprintf(buf, sizeof buf, "%.*f", d, v);
  m3ApiReturn(new_string(buf, strlen(buf)));
}

static const char* host_num_toPrecision(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, v);
  m3ApiGetArg(double, digits);
  char buf[400];
  int d = (int) digits;
  (void) runtime; (void) _ctx; (void) _mem;
  if (d < 1) { d = 1; }
  if (d > 21) { d = 21; }
  if (v != v) { m3ApiReturn(new_string("NaN", 3)); }
  snprintf(buf, sizeof buf, "%.*g", d, v);
  m3ApiReturn(new_string(buf, strlen(buf)));
}

static const char* host_num_toExponential(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, v);
  m3ApiGetArg(double, digits);
  char buf[400];
  int d = (int) digits;
  (void) runtime; (void) _ctx; (void) _mem;
  if (d < 0) { d = 0; }
  if (d > 20) { d = 20; }
  if (v != v) { m3ApiReturn(new_string("NaN", 3)); }
  snprintf(buf, sizeof buf, "%.*e", d, v);
  m3ApiReturn(new_string(buf, strlen(buf)));
}

static const char* host_date_now(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  struct timespec ts;
  (void) runtime; (void) _ctx; (void) _mem;
  clock_gettime(CLOCK_REALTIME, &ts);
  m3ApiReturn((double) ts.tv_sec * 1000.0 + (double) (ts.tv_nsec / 1000000));
}

/* Minutes the local time zone is ahead of UTC at the given instant. */
static const char* host_date_tzEast(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, ms);
  time_t t = (time_t) (ms / 1000.0);
  struct tm local, utc;
  (void) runtime; (void) _ctx; (void) _mem;
  if (!localtime_r(&t, &local) || !gmtime_r(&t, &utc)) { m3ApiReturn(0.0); }
  utc.tm_isdst = local.tm_isdst;
  m3ApiReturn(difftime(t, mktime(&utc)) / 60.0);
}

static const char* host_parse_float(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  const char *p = (char*) (rt.mem + s);
  char *end;
  double v;
  (void) runtime; (void) _ctx; (void) _mem;
  while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') { p++; }
  if (strncmp(p, "Infinity", 8) == 0) { m3ApiReturn(1.0 / 0.0); }
  if (strncmp(p, "-Infinity", 9) == 0) { m3ApiReturn(-1.0 / 0.0); }
  if (!((*p >= '0' && *p <= '9') || *p == '.' || *p == '-' || *p == '+')) { m3ApiReturn(0.0 / 0.0); }
  v = strtod(p, &end);
  if (end == p) { m3ApiReturn(0.0 / 0.0); }
  m3ApiReturn(v);
}

/* parseInt(s, radix): radix 0 (the default) means 10, or 16 after a 0x prefix; NaN without digits. */
static const char* host_parse_int(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, radixd);
  const char *p = (char*) (rt.mem + s);
  int radix = (int) radixd;
  int neg = 0, digits = 0;
  double v = 0;
  (void) runtime; (void) _ctx; (void) _mem;
  while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') { p++; }
  if (*p == '-') { neg = 1; p++; } else if (*p == '+') { p++; }
  if ((radix == 0 || radix == 16) && p[0] == '0' && (p[1] == 'x' || p[1] == 'X')) { p += 2; radix = 16; }
  if (radix == 0) { radix = 10; }
  if (radix < 2 || radix > 36) { m3ApiReturn(0.0 / 0.0); }
  for (;;) {
    int d;
    if (*p >= '0' && *p <= '9') { d = *p - '0'; }
    else if (*p >= 'a' && *p <= 'z') { d = *p - 'a' + 10; }
    else if (*p >= 'A' && *p <= 'Z') { d = *p - 'A' + 10; }
    else { break; }
    if (d >= radix) { break; }
    v = v * radix + d;
    digits++;
    p++;
  }
  if (!digits) { m3ApiReturn(0.0 / 0.0); }
  m3ApiReturn(neg ? -v : v);
}

/* A null reference, or a box holding null / an empty reference. */
static int value_is_null(uint32_t p) {
  uint32_t tag;
  double v;
  if (!p) { return 1; }
  if (!box_is(p)) { return 0; }
  tag = *(uint32_t*) (rt.mem + p + 4) & 0xFF;
  v = *(double*) (rt.mem + p + 8);
  return tag == 4 || ((tag == 2 || tag == 3) && (uint32_t) v == 0);
}

static const char* host_value_equal(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, a);
  m3ApiGetArg(uint32_t, b);
  (void) runtime; (void) _ctx; (void) _mem;
  if (a == b) { m3ApiReturn(1u); }
  if (!a || !b) { m3ApiReturn(value_is_null(a | b) ? 1u : 0u); }
  if (!box_is(a) || !box_is(b)) { m3ApiReturn(0u); }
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

/* Hash consistent with value_equal: numbers by value, strings by content,
** everything else by reference. */
static const char* host_value_hash(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, a);
  uint32_t h = 2166136261u;
  (void) runtime; (void) _ctx; (void) _mem;
  if (!a) { m3ApiReturn(0.0); }
  if (box_is(a)) {
    uint32_t tag = *(uint32_t*) (rt.mem + a + 4) & 0xFF;
    double v = *(double*) (rt.mem + a + 8);
    if (tag == 2) {
      const unsigned char *c = rt.mem + (uint32_t) v;
      while (*c) { h = (h ^ *c++) * 16777619u; }
    } else if (tag == 3) {
      h = ((uint32_t) v) * 2654435761u;
    } else {
      uint64_t bits;
      if (v == 0) { v = 0; }
      memcpy(&bits, &v, sizeof bits);
      h = (uint32_t) (bits ^ (bits >> 32)) * 2654435761u;
    }
  } else {
    h = a * 2654435761u;
  }
  m3ApiReturn((double) (h & 0x7FFFFFFFu));
}

static const char* host_value_truthy(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, a);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!a) { m3ApiReturn(0u); }
  if (!box_is(a)) { m3ApiReturn(1u); }
  {
    uint32_t tag = *(uint32_t*) (rt.mem + a + 4) & 0xFF;
    double v = *(double*) (rt.mem + a + 8);
    if (tag == 0) { m3ApiReturn((v != 0 && v == v) ? 1u : 0u); }
    if (tag == 1) { m3ApiReturn(v != 0 ? 1u : 0u); }
    if (tag == 2) { m3ApiReturn(((uint32_t) v && rt.mem[(uint32_t) v]) ? 1u : 0u); }
    if (tag == 4) { m3ApiReturn(0u); }
    m3ApiReturn((uint32_t) v ? 1u : 0u);
  }
}

static const char* host_str_of_box(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, ptr);
  (void) runtime; (void) _ctx; (void) _mem;
  if (!ptr) { m3ApiReturn(0); }
  if (!box_is(ptr)) {
    uint8_t *p = heap_alloc(16);
    if (!p) { m3ApiReturn(0); }
    strcpy((char*) p, "[object Object]");
    m3ApiReturn((uint32_t) (p - rt.mem));
  }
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
      format_number(buf, sizeof buf, v);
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
      { char nb[40]; format_number(nb, sizeof nb, v); printf("%s\n", nb); }
    } else if (tag == 1) {
      printf("%s\n", v != 0.0 ? "true" : "false");
    } else if (tag == 2) {
      if ((uint32_t) v == 0) { printf("null\n"); }
      else { printf("%s\n", (char*) (rt.mem + (uint32_t) v)); }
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
    { "abort",      "v(iiii)", host_abort },
    { "memcpy",     "i(iii)", host_memcpy },
    { "memset",     "i(iii)", host_memset },
    { "strcmp",     "i(ii)",  host_strcmp },
    { "str_equal",  "i(ii)",  host_str_equal },
    { "str_concat", "i(ii)",  host_str_concat },
    { "str_of_num", "i(F)",   host_str_of_num },
    { "str_of_box", "i(i)",   host_str_of_box },
    { "value_equal", "i(ii)", host_value_equal },
    { "value_hash", "F(i)", host_value_hash },
    { "value_truthy", "i(i)", host_value_truthy },
    { "parseFloat", "F(i)", host_parse_float },
    { "parseInt", "F(iF)", host_parse_int },
    { "str_length", "F(i)", host_str_length },
    { "str_charAt", "i(iF)", host_str_charAt },
    { "str_charCodeAt", "F(iF)", host_str_charCodeAt },
    { "str_find", "F(ii)", host_str_indexOf },
    { "str_substr", "i(iFF)", host_str_substr },
    { "str_substring", "i(iFF)", host_str_substring },
    { "str_toUpperCase", "i(i)", host_str_toUpperCase },
    { "str_toLowerCase", "i(i)", host_str_toLowerCase },
    { "str_trim", "i(i)", host_str_trim },
    { "str_fromCode", "i(F)", host_str_fromCode },
    { "str_fromByte", "i(F)", host_str_fromByte },
    { "date_now", "F()", host_date_now },
    { "date_tzEast", "F(F)", host_date_tzEast },
    { "num_toFixed", "i(FF)", host_num_toFixed },
    { "num_toPrecision", "i(FF)", host_num_toPrecision },
    { "num_toExponential", "i(FF)", host_num_toExponential },
    { "abs", "F(F)", host_math_abs },   { "sqrt", "F(F)", host_math_sqrt },
    { "floor", "F(F)", host_math_floor }, { "ceil", "F(F)", host_math_ceil },
    { "round", "F(F)", host_math_round }, { "sin", "F(F)", host_math_sin },
    { "cos", "F(F)", host_math_cos },   { "tan", "F(F)", host_math_tan },
    { "asin", "F(F)", host_math_asin }, { "acos", "F(F)", host_math_acos },
    { "atan", "F(F)", host_math_atan }, { "exp", "F(F)", host_math_exp },
    { "log", "F(F)", host_math_log },   { "pow", "F(FF)", host_math_pow },
    { "atan2", "F(FF)", host_math_atan2 }, { "__min2", "F(FF)", host_math_min },
    { "__max2", "F(FF)", host_math_max },  { "random", "F()", host_math_random },
    { "cherry_print", "v(i)", host_print_box },
    { "cherry_eprint", "v(i)", host_eprint },
    { "getTimer", "F()", host_getTimer },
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

/* Runs the program's setTimeout / setInterval timers; returns ms until the next one or -1. */
static double desktop_run_timers(void) {
  IM3Function fn;
  double wait = -1;
  if (m3_FindFunction(&fn, rt.runtime, "__cherry_timers")) { return -1; }
  if (m3_CallV(fn)) { return -1; }
  if (m3_GetResultsV(fn, &wait)) { return -1; }
  return wait;
}

/* Without a window the program lives as long as it has timers. */
static void desktop_run_timers_until_done(void) {
  if (H.object) { return; }
  for (;;) {
    double wait = desktop_run_timers();
    struct timespec ts;
    if (wait < 0) { return; }
    if (wait > 1000) { wait = 1000; }
    ts.tv_sec = (time_t) (wait / 1000);
    ts.tv_nsec = (long) ((wait - (double) ts.tv_sec * 1000) * 1000000);
    nanosleep(&ts, NULL);
  }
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
  desktop_run_timers_until_done();

  m3_FreeRuntime(desktop_runtime.runtime);
  m3_FreeEnvironment(desktop_runtime.env);
  free(desktop_runtime.handles);
  return EXIT_SUCCESS;
}
