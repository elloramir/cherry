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

#include <ctype.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>
#include <stdlib.h>
#include <string.h>

typedef struct desktop_State desktop_State;
struct desktop_State {
  IM3Environment env;
  IM3Runtime runtime;
  IM3Module module;
  uint8_t *mem;
  uint32_t mem_size;
};

static desktop_State desktop_runtime;

/* Milliseconds on a clock that only goes forward. */
static double perf_now(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (double) ts.tv_sec * 1000.0 + (double) ts.tv_nsec / 1000000.0;
}

#define rt desktop_runtime

/* A native is a function the wasm module imports from "env": NATIVE(name) opens it, ENTER() refreshes the view of the linear memory,
** and a table of Native entries (name, signature, function), one per line, links a group of them. */
#define NATIVE(name) static const char* name(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem)
#define ENTER() do { rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0); (void) _ctx; (void) _mem; } while (0)

typedef struct {
  const char *name;
  const char *sig;
  M3RawCall fn;
} Native;

static void native_link(IM3Module mod, const Native *table, size_t count) {
  size_t i;
  for (i = 0; i < count; i++) { m3_LinkRawFunction(mod, "env", table[i].name, table[i].sig, table[i].fn); }
}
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

NATIVE(host_trace) {
  m3ApiGetArg(uint32_t, ptr);
  ENTER();
  if (ptr && ptr < rt.mem_size) { printf("%s\n", (char*) (rt.mem + ptr)); }
  else { printf("null\n"); }
  m3ApiSuccess();
}

NATIVE(host_eprint) {
  m3ApiGetArg(uint32_t, ptr);
  ENTER();
  if (ptr && box_is(ptr)) {
    uint32_t tag = *(uint32_t*) (rt.mem + ptr + 4) & 0xFF;
    double v = *(double*) (rt.mem + ptr + 8);
    if (tag == 2 && (uint32_t) v) { fprintf(stderr, "%s\n", (char*) (rt.mem + (uint32_t) v)); }
  }
  m3ApiSuccess();
}

NATIVE(host_trace_num) {
  m3ApiGetArg(double, value);
  ENTER();
  { char nb[40]; format_number(nb, sizeof nb, value); printf("%s\n", nb); }
  m3ApiSuccess();
}

#define MATH1(NAME, EXPR) \
  static const char* host_math_##NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, x); \
    ENTER(); \
    m3ApiReturn(EXPR); \
  }
#define MATH2(NAME, EXPR) \
  static const char* host_math_##NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, a); \
    m3ApiGetArg(double, b); \
    ENTER(); \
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

NATIVE(host_math_random) {
  m3ApiReturnType(double);
  ENTER();
  m3ApiReturn((double) rand() / ((double) RAND_MAX + 1.0));
}

NATIVE(host_getTimer) {
  m3ApiReturnType(double);
  static struct timespec start;
  struct timespec now;
  ENTER();
  if (start.tv_sec == 0 && start.tv_nsec == 0) { clock_gettime(CLOCK_MONOTONIC, &start); }
  clock_gettime(CLOCK_MONOTONIC, &now);
  m3ApiReturn((double) (now.tv_sec - start.tv_sec) * 1000.0 +
    (double) (now.tv_nsec - start.tv_nsec) / 1000000.0);
}

/* Formats a number into the buffer at `buf` (mode 0: default, 1: toFixed, 2: toPrecision, 3: toExponential);
** returns the length. The buffer has room for 512 bytes. */
NATIVE(host_num_format) {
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

NATIVE(host_date_now) {
  m3ApiReturnType(double);
  struct timespec ts;
  ENTER();
  clock_gettime(CLOCK_REALTIME, &ts);
  m3ApiReturn((double) ts.tv_sec * 1000.0 + (double) (ts.tv_nsec / 1000000));
}

/* Minutes the local time zone is ahead of UTC at the given instant. */
NATIVE(host_date_tzEast) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, ms);
  time_t t = (time_t) (ms / 1000.0);
  struct tm local, utc;
  ENTER();
  if (!localtime_r(&t, &local) || !gmtime_r(&t, &utc)) { m3ApiReturn(0.0); }
  utc.tm_isdst = local.tm_isdst;
  m3ApiReturn(difftime(t, mktime(&utc)) / 60.0);
}

NATIVE(host_parse_float) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  const char *p;
  char *end;
  double v;
  ENTER();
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
NATIVE(host_to_number) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  const char *p;
  char *end;
  double v;
  ENTER();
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
NATIVE(host_parse_int) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, s);
  m3ApiGetArg(double, radixd);
  const char *p;
  int radix = (int) radixd;
  int neg = 0, digits = 0;
  double v = 0;
  ENTER();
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

NATIVE(host_print_box) {
  m3ApiGetArg(uint32_t, ptr);
  ENTER();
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

static const Native core_natives[] = {
  { "trace",         "v(i)",    host_trace },
  { "trace_num",     "v(F)",    host_trace_num },
  { "parseFloat",    "F(i)",    host_parse_float },
  { "__toNumber",    "F(i)",    host_to_number },
  { "parseInt",      "F(iF)",   host_parse_int },
  { "date_now",      "F()",     host_date_now },
  { "date_tzEast",   "F(F)",    host_date_tzEast },
  { "sin",           "F(F)",    host_math_sin },
  { "cos",           "F(F)",    host_math_cos },
  { "tan",           "F(F)",    host_math_tan },
  { "asin",          "F(F)",    host_math_asin },
  { "acos",          "F(F)",    host_math_acos },
  { "atan",          "F(F)",    host_math_atan },
  { "exp",           "F(F)",    host_math_exp },
  { "log",           "F(F)",    host_math_log },
  { "pow",           "F(FF)",   host_math_pow },
  { "atan2",         "F(FF)",   host_math_atan2 },
  { "random",        "F()",     host_math_random },
  { "cherry_print",  "v(i)",    host_print_box },
  { "cherry_eprint", "v(i)",    host_eprint },
  { "getTimer",      "F()",     host_getTimer },
  { "num_format",    "F(FFFF)", host_num_format },
};

static void desktop_core_link(IM3Module mod) {
  native_link(mod, core_natives, sizeof core_natives / sizeof *core_natives);
}
