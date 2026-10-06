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

#define _POSIX_C_SOURCE 200809L

#include <ctype.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
#include <stdlib.h>
#include <string.h>

#include "wasm3/wasm3.c"

typedef struct desktop_State desktop_State;
struct desktop_State {
  IM3Environment env;
  IM3Runtime runtime;
  IM3Module module;
  uint8_t *mem;
  uint32_t mem_size;
};

static desktop_State desktop_runtime;

#define rt desktop_runtime
#define BOX_MAGIC 0x424f5831u

static int box_is(uint32_t ptr) {
  return ptr && ptr <= rt.mem_size - 16 &&
    *(uint32_t*) (rt.mem + ptr) == BOX_MAGIC;
}

/* Number -> string the way ActionScript prints it: shortest text that reads
** back to the same double, "NaN" / "Infinity", exponent form from 1e21. */
static void format_number(char *buf, size_t size, double v) {
  int prec;
  if (v != v) { snprintf(buf, size, "NaN"); return; }
  if (v > 1.7976931348623157e308) { snprintf(buf, size, "Infinity"); return; }
  if (v < -1.7976931348623157e308) { snprintf(buf, size, "-Infinity"); return; }
  if (v == 0) { snprintf(buf, size, "0"); return; }
  if (v == floor(v) && fabs(v) < 1e15) { snprintf(buf, size, "%lld", (long long) v); return; }
  for (prec = 15; prec <= 17; prec++) {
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
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  if (ptr && ptr < rt.mem_size) { printf("%s\n", (char*) (rt.mem + ptr)); }
  else { printf("null\n"); }
  m3ApiSuccess();
}

static const char* host_eprint(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  if (ptr && box_is(ptr)) {
    uint32_t tag = *(uint32_t*) (rt.mem + ptr + 4) & 0xFF;
    double v = *(double*) (rt.mem + ptr + 8);
    if (tag == 2 && (uint32_t) v) { fprintf(stderr, "%s\n", (char*) (rt.mem + (uint32_t) v)); }
  }
  m3ApiSuccess();
}

static const char* host_trace_num(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, value);
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  { char nb[40]; format_number(nb, sizeof nb, value); printf("%s\n", nb); }
  m3ApiSuccess();
}

#define MATH1(NAME, EXPR) \
  static const char* host_math_##NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, x); \
    rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem; \
    m3ApiReturn(EXPR); \
  }
#define MATH2(NAME, EXPR) \
  static const char* host_math_##NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, a); \
    m3ApiGetArg(double, b); \
    rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem; \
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
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  m3ApiReturn((double) rand() / ((double) RAND_MAX + 1.0));
}

static const char* host_getTimer(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  static struct timespec start;
  struct timespec now;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  if (start.tv_sec == 0 && start.tv_nsec == 0) { clock_gettime(CLOCK_MONOTONIC, &start); }
  clock_gettime(CLOCK_MONOTONIC, &now);
  m3ApiReturn((double) (now.tv_sec - start.tv_sec) * 1000.0 +
    (double) (now.tv_nsec - start.tv_nsec) / 1000000.0);
}

/* Formats a number into the buffer at `buf` (mode 0: default, 1: toFixed, 2: toPrecision, 3: toExponential);
** returns the length. The buffer has room for 512 bytes. */
static const char* host_num_format(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, mode);
  m3ApiGetArg(double, v);
  m3ApiGetArg(double, digits);
  m3ApiGetArg(double, buf);
  char tmp[400];
  int d = (int) digits;
  int m = (int) mode;
  (void) _ctx;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0);
  if (m == 0) { format_number(tmp, sizeof tmp, v); }
  else if (v != v) { snprintf(tmp, sizeof tmp, "NaN"); }
  else if (m == 1) {
    if (d < 0) { d = 0; }
    if (d > 20) { d = 20; }
    if (v > 1e21 || v < -1e21) { format_number(tmp, sizeof tmp, v); }
    else { snprintf(tmp, sizeof tmp, "%.*f", d, v); }
  } else if (m == 2) {
    if (d < 1) { d = 1; }
    if (d > 21) { d = 21; }
    snprintf(tmp, sizeof tmp, "%.*g", d, v);
  } else {
    if (d < 0) { d = 0; }
    if (d > 20) { d = 20; }
    snprintf(tmp, sizeof tmp, "%.*e", d, v);
  }
  memcpy(rt.mem + (uint32_t) buf, tmp, strlen(tmp) + 1);
  m3ApiReturn((double) strlen(tmp));
}

static const char* host_date_now(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  struct timespec ts;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  clock_gettime(CLOCK_REALTIME, &ts);
  m3ApiReturn((double) ts.tv_sec * 1000.0 + (double) (ts.tv_nsec / 1000000));
}

/* Minutes the local time zone is ahead of UTC at the given instant. */
static const char* host_date_tzEast(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, ms);
  time_t t = (time_t) (ms / 1000.0);
  struct tm local, utc;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  if (!localtime_r(&t, &local) || !gmtime_r(&t, &utc)) { m3ApiReturn(0.0); }
  utc.tm_isdst = local.tm_isdst;
  m3ApiReturn(difftime(t, mktime(&utc)) / 60.0);
}

static const char* host_parse_float(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  const char *p;
  char *end;
  double v;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  p = (char*) (rt.mem + s);
  while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') { p++; }
  if (strncmp(p, "Infinity", 8) == 0) { m3ApiReturn(1.0 / 0.0); }
  if (strncmp(p, "-Infinity", 9) == 0) { m3ApiReturn(-1.0 / 0.0); }
  if (!((*p >= '0' && *p <= '9') || *p == '.' || *p == '-' || *p == '+')) { m3ApiReturn(0.0 / 0.0); }
  v = strtod(p, &end);
  if (end == p) { m3ApiReturn(0.0 / 0.0); }
  m3ApiReturn(v);
}

/* Number(s): the whole string must be a number (surrounding white space allowed); empty is 0, "0x..." is hex, anything else NaN. */
static const char* host_to_number(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  const char *p;
  char *end;
  double v;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  p = (char*) (rt.mem + s);
  while (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r') { p++; }
  if (!*p) { m3ApiReturn(0.0); }
  if (strncmp(p, "Infinity", 8) == 0) { m3ApiReturn(1.0 / 0.0); }
  if (strncmp(p, "+Infinity", 9) == 0) { m3ApiReturn(1.0 / 0.0); }
  if (strncmp(p, "-Infinity", 9) == 0) { m3ApiReturn(-1.0 / 0.0); }
  if (p[0] == '0' && (p[1] == 'x' || p[1] == 'X')) {
    v = (double) strtoull(p + 2, &end, 16);
    if (end == p + 2) { m3ApiReturn(0.0 / 0.0); }
  } else {
    if (!((*p >= '0' && *p <= '9') || *p == '.' || *p == '-' || *p == '+')) { m3ApiReturn(0.0 / 0.0); }
    v = strtod(p, &end);
    if (end == p) { m3ApiReturn(0.0 / 0.0); }
  }
  while (*end == ' ' || *end == '\t' || *end == '\n' || *end == '\r') { end++; }
  m3ApiReturn(*end ? 0.0 / 0.0 : v);
}

/* parseInt(s, radix): radix 0 (the default) means 10, or 16 after a 0x prefix; NaN without digits. */
static const char* host_parse_int(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, radixd);
  const char *p;
  int radix = (int) radixd;
  int neg = 0, digits = 0;
  double v = 0;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
  p = (char*) (rt.mem + s);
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

static const char* host_print_box(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, ptr);
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem;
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
    { "parseFloat", "F(i)", host_parse_float },
    { "__toNumber", "F(i)", host_to_number },
    { "parseInt", "F(iF)", host_parse_int },
    { "date_now", "F()", host_date_now },
    { "date_tzEast", "F(F)", host_date_tzEast },
    { "sin", "F(F)", host_math_sin },
    { "cos", "F(F)", host_math_cos },   { "tan", "F(F)", host_math_tan },
    { "asin", "F(F)", host_math_asin }, { "acos", "F(F)", host_math_acos },
    { "atan", "F(F)", host_math_atan }, { "exp", "F(F)", host_math_exp },
    { "log", "F(F)", host_math_log },   { "pow", "F(FF)", host_math_pow },
    { "atan2", "F(FF)", host_math_atan2 }, { "random", "F()", host_math_random },
    { "cherry_print", "v(i)", host_print_box },
    { "cherry_eprint", "v(i)", host_eprint },
    { "getTimer", "F()", host_getTimer },
    { "num_format", "F(FFFF)", host_num_format },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
}

#define SOKOL_NO_ENTRY
#undef any
#include "desktop_fs.c"
#include "desktop_gpu.c"
#include "desktop_window.c"

static int fail(const char *where, M3Result result) {
  M3ErrorInfo info;
  m3_GetErrorInfo(desktop_runtime.runtime, &info);
  fprintf(stderr, "%s: %s", where, result);
  if (info.message) { fprintf(stderr, " (%s)", info.message); }
  fputc('\n', stderr);
#if d_m3RecordBacktraces
  {
    IM3BacktraceInfo bt = m3_GetBacktrace(desktop_runtime.runtime);
    IM3BacktraceFrame fr = bt ? bt->frames : NULL;
    for (; fr; fr = fr->next) {
      fprintf(stderr, "  at %s +%u\n", fr->function && m3_GetFunctionName(fr->function) ? m3_GetFunctionName(fr->function) : "?", fr->moduleOffset);
    }
  }
#endif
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
  if (W[0].used) { return; }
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
  desktop_fs_link(desktop_runtime.module);
  desktop_gpu_link(desktop_runtime.module);
  desktop_window_link(desktop_runtime.module);
  desktop_runtime.mem = m3_GetMemory(desktop_runtime.runtime,
    &desktop_runtime.mem_size, 0);

  result = m3_FindFunction(&fn, desktop_runtime.runtime, "main");
  if (result) { return fail("main", result); }
  result = m3_CallV(fn);
  if (result) { return fail("run", result); }
  desktop_window_run();
  desktop_run_timers_until_done();

  m3_FreeRuntime(desktop_runtime.runtime);
  m3_FreeEnvironment(desktop_runtime.env);
  return EXIT_SUCCESS;
}
