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

/* There is one window: sokol_app runs a single one, and the program sets it up (open, the events) before the runtime starts it. */

enum {
  CALLBACK_INIT,
  CALLBACK_FRAME,
  CALLBACK_EVENT,
  CALLBACK_CLOSE
};

typedef struct {
  int used;
  char title[256];
  int width;
  int height;
  int ready;
  int keys[512], keys_pressed[512], keys_released[512];
  int mouse[8], mouse_pressed[8], mouse_released[8];
  float mx, my;
  float wx, wy;
  int events;
  int failed;
  double frame_start, delta, frame_end, last_cb_ms, last_idle_ms, last_events, frames;
} Win;

static Win W;
static IM3Function window_callback;

/* From desktop_opengl.c, which comes after this file because its natives look at the window. */
static const char* gl_load(void);

/* The natives that need the window to be open say so, in the program's terms. */
#define REQUIRE_WINDOW() do { if (!W.used) { m3ApiTrap("the window is not open yet"); } } while (0)

/* Calls the callback of the program. The program says it ended with an exception (which it printed) by returning 1; the window
** closes then, and the program ends with a failure. */
static void window_call(int callback) {
  M3Result result;
  uint32_t status = 0;
  if (!window_callback || !W.used || W.failed) { return; }
  result = m3_CallV(window_callback, (uint32_t) callback);
  if (!result) { result = m3_GetResultsV(window_callback, &status); }
  if (result || status) {
    if (result) { fprintf(stderr, "window callback: %s\n", result); }
    W.failed = 1;
    sapp_request_quit();
  }
}

/* sokol key codes (GLFW layout) -> AS3 Keyboard codes. */
static int window_key(int k) {
  if (k >= 32 && k <= 96) { return k; }
  if (k >= 290 && k <= 301) { return 112 + (k - 290); }
  if (k >= 320 && k <= 329) { return 96 + (k - 320); }
  switch (k) {
    case 256: return 27;  case 257: return 13;  case 258: return 9;
    case 259: return 8;   case 260: return 45;  case 261: return 46;
    case 262: return 39;  case 263: return 37;  case 264: return 40;
    case 265: return 38;  case 266: return 33;  case 267: return 34;
    case 268: return 36;  case 269: return 35;  case 280: return 20;
    case 281: return 145; case 282: return 144; case 284: return 19;
    case 330: return 110; case 331: return 111; case 332: return 106;
    case 333: return 109; case 334: return 107; case 335: return 13;
    case 340: case 344: return 16;
    case 341: case 345: return 17;
    case 342: case 346: return 18;
    case 343: return 91;  case 347: return 92;
    default: return 0;
  }
}

static void window_event(const sapp_event *e) {
  switch (e->type) {
    case SAPP_EVENTTYPE_KEY_DOWN:
      W.keys[window_key(e->key_code) & 511] = 1;
      if (!e->key_repeat) { W.keys_pressed[window_key(e->key_code) & 511] = 1; }
      break;
    case SAPP_EVENTTYPE_KEY_UP:
      W.keys[window_key(e->key_code) & 511] = 0;
      W.keys_released[window_key(e->key_code) & 511] = 1;
      break;
    case SAPP_EVENTTYPE_MOUSE_DOWN:
      W.mouse[e->mouse_button & 7] = 1;
      W.mouse_pressed[e->mouse_button & 7] = 1;
      break;
    case SAPP_EVENTTYPE_MOUSE_UP:
      W.mouse[e->mouse_button & 7] = 0;
      W.mouse_released[e->mouse_button & 7] = 1;
      break;
    case SAPP_EVENTTYPE_MOUSE_MOVE:
      W.mx = e->mouse_x;
      W.my = e->mouse_y;
      break;
    case SAPP_EVENTTYPE_MOUSE_SCROLL:
      W.wx += e->scroll_x;
      W.wy += e->scroll_y;
      break;
    default:
      break;
  }
  W.events++;
  window_call(CALLBACK_EVENT);
}

static void window_frame(void) {
  double start = perf_now();
  if (!W.ready || W.failed) { return; }
  W.delta = W.frame_start > 0 ? (start - W.frame_start) / 1000.0 : 0.0;
  W.frame_start = start;
  window_call(CALLBACK_FRAME);
  W.wx = 0;
  W.wy = 0;
  memset(W.keys_pressed, 0, sizeof W.keys_pressed);
  memset(W.keys_released, 0, sizeof W.keys_released);
  memset(W.mouse_pressed, 0, sizeof W.mouse_pressed);
  memset(W.mouse_released, 0, sizeof W.mouse_released);
  W.last_cb_ms = perf_now() - start;
  W.last_idle_ms = W.frame_end > 0 ? start - W.frame_end : 0;
  W.last_events = W.events;
  W.events = 0;
  W.frames++;
  W.frame_end = perf_now();
}

static void window_init(void) {
  const char *missing = gl_load();
  if (missing) {
    fprintf(stderr, "the graphics driver does not have %s\n", missing);
    W.failed = 1;
    sapp_request_quit();
    return;
  }
  W.ready = 1;
  window_call(CALLBACK_INIT);
}

static void window_cleanup(void) {
  window_call(CALLBACK_CLOSE);
}

NATIVE(win_open) {
  m3ApiGetArg(uint32_t, title);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  ENTER();
  memset(&W, 0, sizeof W);
  W.used = 1;
  W.width = w > 0 ? (int) w : 960;
  W.height = h > 0 ? (int) h : 540;
  snprintf(W.title, sizeof W.title, "cherry");
  if (title && title < rt.mem_size) { snprintf(W.title, sizeof W.title, "%.*s", (int) (rt.mem_size - title), (char*) (rt.mem + title)); }
  m3ApiSuccess();
}

NATIVE(win_ready) {
  m3ApiReturnType(uint32_t);
  ENTER();
  m3ApiReturn(W.ready ? 1u : 0u);
}

NATIVE(win_close) {
  ENTER();
  REQUIRE_WINDOW();
  sapp_request_quit();
  m3ApiSuccess();
}

NATIVE(win_width) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(sapp_isvalid() ? (double) sapp_width() : (double) W.width);
}

NATIVE(win_height) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(sapp_isvalid() ? (double) sapp_height() : (double) W.height);
}

NATIVE(win_delta_time) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.delta > 0.0 ? W.delta : 1.0 / 60.0);
}

/* What the last frame cost: 0 the callback in ms (the program and the drawing), 1 the ms before it began (the swap, the wait for the display and the events), 2 events handled, 3 frames so far. */
NATIVE(win_stat) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, which);
  ENTER();
  switch ((int) which) {
    case 0: m3ApiReturn(W.last_cb_ms);
    case 1: m3ApiReturn(W.last_idle_ms);
    case 2: m3ApiReturn(W.last_events);
    default: m3ApiReturn(W.frames);
  }
}

/* Input natives: a key code or a button number in, a flag or a coordinate out. */
#define INPUT_FLAG(NAME, ARRAY, MASK) \
  NATIVE(NAME) { \
    m3ApiReturnType(uint32_t); \
    m3ApiGetArg(double, index); \
    ENTER(); \
    m3ApiReturn(W.ARRAY[(int) index & (MASK)] ? 1u : 0u); \
  }

#define INPUT_VALUE(NAME, FIELD) \
  NATIVE(NAME) { \
    m3ApiReturnType(double); \
    ENTER(); \
    m3ApiReturn((double) W.FIELD); \
  }

INPUT_FLAG(key_down,       keys,           511)
INPUT_FLAG(key_pressed,    keys_pressed,   511)
INPUT_FLAG(key_released,   keys_released,  511)
INPUT_FLAG(mouse_down,     mouse,          7)
INPUT_FLAG(mouse_pressed,  mouse_pressed,  7)
INPUT_FLAG(mouse_released, mouse_released, 7)
INPUT_VALUE(mouse_x,       mx)
INPUT_VALUE(mouse_y,       my)
INPUT_VALUE(wheel_x,       wx)
INPUT_VALUE(wheel_y,       wy)

static const Native window_natives[] = {
  { "window_open",    "v(iFF)", win_open       },
  { "window_ready",   "i()",    win_ready      },
  { "window_close",   "v()",    win_close      },
  { "window_width",   "F()",    win_width      },
  { "window_height",  "F()",    win_height     },
  { "window_delta",   "F()",    win_delta_time },
  { "window_stat",    "F(F)",   win_stat       },
  { "key_down",       "i(F)",   key_down       },
  { "key_pressed",    "i(F)",   key_pressed    },
  { "key_released",   "i(F)",   key_released   },
  { "mouse_x",        "F()",    mouse_x        },
  { "mouse_y",        "F()",    mouse_y        },
  { "mouse_down",     "i(F)",   mouse_down     },
  { "mouse_pressed",  "i(F)",   mouse_pressed  },
  { "mouse_released", "i(F)",   mouse_released },
  { "wheel_x",        "F()",    wheel_x        },
  { "wheel_y",        "F()",    wheel_y        },
};

static void desktop_window_link(IM3Module mod) {
  native_link(mod, window_natives, sizeof window_natives / sizeof *window_natives);
  m3_FindFunction(&window_callback, rt.runtime, "__cherry_dispatch_callback");
}

static void desktop_window_run(void) {
  sapp_desc d = {0};
  if (!W.used) { return; }
  d.init_cb = window_init;
  d.frame_cb = window_frame;
  d.event_cb = window_event;
  d.cleanup_cb = window_cleanup;
  d.width = W.width;
  d.height = W.height;
  d.window_title = W.title;
  d.logger.func = slog_func;
  /* CHERRY_VSYNC=0 shows frames as soon as they are drawn instead of with the display, to see how fast a program really is */
  if (getenv("CHERRY_VSYNC") && getenv("CHERRY_VSYNC")[0] == '0') { d.disable_vsync = true; }
  sapp_run(&d);
}
