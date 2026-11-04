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
  CALLBACK_CLOSE,
  CALLBACK_RESIZE,
  CALLBACK_FOCUS,
  CALLBACK_CLOSE_REQUEST,
  CALLBACK_DROP
};

#define CHAR_QUEUE 64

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
  int focused, minimized, vsync, cancel_close;
  int target_fps;
  float mdx, mdy;
  uint32_t chars[CHAR_QUEUE];
  int chars_head, chars_count;
  double started, fps, fps_since, fps_frames;
  double frame_start, delta, frame_end, last_cb_ms, last_idle_ms, last_events, frames;
} Win;

static Win W;
static IM3Function dispatch_function;

/* From desktop_opengl.c, which comes after this file because its natives look at the window. */
static const char* load_gl(void);
static void init_gl_state(void);

/* The natives that need the window to be open say so, in the program's terms. */
#define REQUIRE_WINDOW() do { if (!W.used) { m3ApiTrap("the window is not open yet"); } } while (0)

/* What asks sokol_app for something needs its window, which exists from the init event on. */
#define REQUIRE_READY() do { if (!W.ready) { m3ApiTrap("the window is not ready: use it from the init event on"); } } while (0)

/* Calls the callback of the program. The program says it ended with an exception (which it printed) by returning 1; the window
** closes then, and the program ends with a failure. */
static void call_callback(int callback) {
  M3Result result;
  uint32_t status = 0;
  if (!dispatch_function || !W.used || W.failed) { return; }
  result = m3_CallV(dispatch_function, (uint32_t) callback);
  if (!result) { result = m3_GetResultsV(dispatch_function, &status); }
  if (result || status) {
    char msg[512];
    if (result) { fprintf(stderr, "window callback: %s\n", result); }
    snprintf(msg, sizeof msg, "%s", result ? result : "the program ended with an error");
    platform_alert(msg);
    W.failed = 1;
    sapp_request_quit();
  }
}

/* sokol key codes (GLFW layout) -> AS3 Keyboard codes. */
static int map_key(int k) {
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

static void handle_event(const sapp_event *e) {
  switch (e->type) {
    case SAPP_EVENTTYPE_KEY_DOWN:
      W.keys[map_key(e->key_code) & 511] = 1;
      if (!e->key_repeat) { W.keys_pressed[map_key(e->key_code) & 511] = 1; }
      break;
    case SAPP_EVENTTYPE_KEY_UP:
      W.keys[map_key(e->key_code) & 511] = 0;
      W.keys_released[map_key(e->key_code) & 511] = 1;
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
      W.mdx += e->mouse_dx;
      W.mdy += e->mouse_dy;
      break;
    case SAPP_EVENTTYPE_CHAR:
      if (e->char_code >= 32 && e->char_code != 127 && W.chars_count < CHAR_QUEUE) {
        W.chars[(W.chars_head + W.chars_count++) % CHAR_QUEUE] = e->char_code;
      }
      break;
    case SAPP_EVENTTYPE_MOUSE_SCROLL:
      W.wx += e->scroll_x;
      W.wy += e->scroll_y;
      break;
    default:
      break;
  }
  W.events++;
  call_callback(CALLBACK_EVENT);
  switch (e->type) {
    case SAPP_EVENTTYPE_RESIZED:
      call_callback(CALLBACK_RESIZE);
      break;
    case SAPP_EVENTTYPE_FOCUSED:
    case SAPP_EVENTTYPE_UNFOCUSED:
    case SAPP_EVENTTYPE_ICONIFIED:
    case SAPP_EVENTTYPE_RESTORED:
      W.focused = e->type == SAPP_EVENTTYPE_FOCUSED ? 1 : e->type == SAPP_EVENTTYPE_UNFOCUSED ? 0 : W.focused;
      W.minimized = e->type == SAPP_EVENTTYPE_ICONIFIED ? 1 : e->type == SAPP_EVENTTYPE_RESTORED ? 0 : W.minimized;
      call_callback(CALLBACK_FOCUS);
      break;
    case SAPP_EVENTTYPE_QUIT_REQUESTED:
      W.cancel_close = 0;
      call_callback(CALLBACK_CLOSE_REQUEST);
      if (W.cancel_close && !W.failed) { sapp_cancel_quit(); }
      break;
    case SAPP_EVENTTYPE_FILES_DROPPED:
      call_callback(CALLBACK_DROP);
      break;
    default:
      break;
  }
}

/* With a target of frames a second, what is left of the time of a frame is slept: the sleep stops a little short and the rest is waited
** for, because the sleep of the system can run long. */
static void pace_frame(double start) {
  double period, left;
  if (W.target_fps <= 0) { return; }
  period = 1000.0 / W.target_fps;
  for (;;) {
    left = period - (perf_now() - start);
    if (left <= 0) { break; }
    if (left > 1.5) { platform_sleep_ms(left - 1.0); }
  }
}

static void run_frame(void) {
  double start = perf_now();
  if (!W.ready || W.failed) { return; }
  W.delta = W.frame_start > 0 ? (start - W.frame_start) / 1000.0 : 0.0;
  W.frame_start = start;
  call_callback(CALLBACK_FRAME);
  W.wx = 0;
  W.wy = 0;
  W.mdx = 0;
  W.mdy = 0;
  memset(W.keys_pressed, 0, sizeof W.keys_pressed);
  memset(W.keys_released, 0, sizeof W.keys_released);
  memset(W.mouse_pressed, 0, sizeof W.mouse_pressed);
  memset(W.mouse_released, 0, sizeof W.mouse_released);
  W.last_cb_ms = perf_now() - start;
  W.last_idle_ms = W.frame_end > 0 ? start - W.frame_end : 0;
  W.last_events = W.events;
  W.events = 0;
  W.frames++;
  W.fps_frames++;
  if (start - W.fps_since >= 500.0) {
    W.fps = W.fps_frames * 1000.0 / (start - W.fps_since);
    W.fps_since = start;
    W.fps_frames = 0;
  }
  pace_frame(start);
  W.frame_end = perf_now();
}

/* Whether a frame waits for the display: each system sets it its own way, on the context that is current. */
static void apply_vsync(void) {
#if defined(SOKOL_GLES3)
  eglSwapInterval((EGLDisplay) sapp_egl_get_display(), W.vsync);
#elif defined(_WIN32)
  typedef BOOL (WINAPI *SwapIntervalFn)(int);
  SwapIntervalFn fn = (SwapIntervalFn) (void*) wglGetProcAddress("wglSwapIntervalEXT");
  if (fn) { fn(W.vsync); }
#elif defined(__APPLE__)
  GLint v = W.vsync;
  CGLContextObj ctx = CGLGetCurrentContext();
  if (ctx) { CGLSetParameter(ctx, kCGLCPSwapInterval, &v); }
#endif
}

static void init_window(void) {
  const char *missing = load_gl();
  if (missing) {
    char msg[256];
    snprintf(msg, sizeof msg, "the graphics driver does not have %s (OpenGL 3.3 is needed)", missing);
    fprintf(stderr, "%s\n", msg);
    platform_alert(msg);
    W.failed = 1;
    sapp_request_quit();
    return;
  }
  W.ready = 1;
  init_gl_state();
  apply_vsync();
  W.started = perf_now();
  W.fps_since = W.started;
  W.focused = 1;
  call_callback(CALLBACK_INIT);
}

static void cleanup_window(void) {
  call_callback(CALLBACK_CLOSE);
}

NATIVE(window_open) {
  m3ApiGetArg(uint32_t, title);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  ENTER();
  memset(&W, 0, sizeof W);
  W.used = 1;
  W.vsync = 1;
  W.width = w > 0 ? (int) w : 960;
  W.height = h > 0 ? (int) h : 540;
  snprintf(W.title, sizeof W.title, "cherry");
  if (title && title < rt.mem_size) { snprintf(W.title, sizeof W.title, "%.*s", (int) (rt.mem_size - title), (char*) (rt.mem + title)); }
  m3ApiSuccess();
}

NATIVE(window_ready) {
  m3ApiReturnType(uint32_t);
  ENTER();
  m3ApiReturn(W.ready ? 1u : 0u);
}

NATIVE(window_close) {
  ENTER();
  REQUIRE_WINDOW();
  sapp_request_quit();
  m3ApiSuccess();
}

NATIVE(window_width) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(sapp_isvalid() ? (double) sapp_width() : (double) W.width);
}

NATIVE(window_height) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(sapp_isvalid() ? (double) sapp_height() : (double) W.height);
}

NATIVE(window_deltaTime) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.delta > 0.0 ? W.delta : 1.0 / 60.0);
}

/* What the last frame cost: 0 the callback in ms (the program and the drawing), 1 the ms before it began (the swap, the wait for the display and the events), 2 events handled, 3 frames so far. */
NATIVE(window_stat) {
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

/* Windows and the system around them. A text is copied to `buf` (room for `cap` bytes, NUL included) and its length returned; with no
** room (`cap` 0) the length alone is returned, to know how much room to make. */
static double copy_text(const char *text, uint32_t buf, double cap) {
  size_t n = text ? strlen(text) : 0;
  if (cap < 1 || !buf) { return (double) n; }
  if (buf >= rt.mem_size) { return 0.0; }
  if ((uint64_t) buf + (uint64_t) cap > rt.mem_size) { cap = (double) (rt.mem_size - buf); }
  if (n > (size_t) cap - 1) { n = (size_t) cap - 1; }
  memcpy(rt.mem + buf, text, n);
  rt.mem[buf + n] = 0;
  return (double) n;
}

NATIVE(window_setTitle) {
  m3ApiGetArg(uint32_t, text);
  ENTER();
  REQUIRE_READY();
  if (text && text < rt.mem_size && memchr(rt.mem + text, 0, rt.mem_size - text)) { sapp_set_window_title((const char*) (rt.mem + text)); }
  m3ApiSuccess();
}

NATIVE(window_isFullscreen) {
  m3ApiReturnType(uint32_t);
  ENTER();
  REQUIRE_READY();
  m3ApiReturn(sapp_is_fullscreen() ? 1u : 0u);
}

NATIVE(window_toggleFullscreen) {
  ENTER();
  REQUIRE_READY();
  sapp_toggle_fullscreen();
  m3ApiSuccess();
}

NATIVE(window_isFocused) {
  m3ApiReturnType(uint32_t);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.focused ? 1u : 0u);
}

NATIVE(window_isMinimized) {
  m3ApiReturnType(uint32_t);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.minimized ? 1u : 0u);
}

NATIVE(window_dpiScale) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_READY();
  m3ApiReturn((double) sapp_dpi_scale());
}

NATIVE(window_time) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.ready ? (perf_now() - W.started) / 1000.0 : 0.0);
}

NATIVE(window_fps) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.fps);
}

NATIVE(window_getClipboard) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, buf);
  m3ApiGetArg(double, cap);
  ENTER();
  REQUIRE_READY();
  m3ApiReturn(copy_text(sapp_get_clipboard_string(), (uint32_t) buf, cap));
}

NATIVE(window_setClipboard) {
  m3ApiGetArg(uint32_t, text);
  ENTER();
  REQUIRE_READY();
  if (text && text < rt.mem_size && memchr(rt.mem + text, 0, rt.mem_size - text)) { sapp_set_clipboard_string((const char*) (rt.mem + text)); }
  m3ApiSuccess();
}

/* The display shows a frame when it is ready for it (on), or as soon as the program is done with it (off). */
NATIVE(window_setVsync) {
  m3ApiGetArg(uint32_t, on);
  ENTER();
  REQUIRE_WINDOW();
  W.vsync = on ? 1 : 0;
  if (W.ready) { apply_vsync(); }
  m3ApiSuccess();
}

NATIVE(window_isVsync) {
  m3ApiReturnType(uint32_t);
  ENTER();
  REQUIRE_WINDOW();
  m3ApiReturn(W.vsync ? 1u : 0u);
}

NATIVE(window_setTargetFps) {
  m3ApiGetArg(double, fps);
  ENTER();
  REQUIRE_WINDOW();
  W.target_fps = fps > 0 ? (int) fps : 0;
  m3ApiSuccess();
}

NATIVE(window_cancelClose) {
  ENTER();
  REQUIRE_WINDOW();
  W.cancel_close = 1;
  m3ApiSuccess();
}

NATIVE(window_droppedCount) {
  m3ApiReturnType(double);
  ENTER();
  REQUIRE_READY();
  m3ApiReturn((double) sapp_get_num_dropped_files());
}

NATIVE(window_droppedPath) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, index);
  m3ApiGetArg(double, buf);
  m3ApiGetArg(double, cap);
  ENTER();
  REQUIRE_READY();
  if (index < 0 || (int) index >= sapp_get_num_dropped_files()) { m3ApiReturn(0.0); }
  m3ApiReturn(copy_text(sapp_get_dropped_file_path((int) index), (uint32_t) buf, cap));
}

NATIVE(mouse_show) {
  m3ApiGetArg(uint32_t, on);
  ENTER();
  REQUIRE_READY();
  sapp_show_mouse(on ? true : false);
  m3ApiSuccess();
}

NATIVE(mouse_isHidden) {
  m3ApiReturnType(uint32_t);
  ENTER();
  REQUIRE_READY();
  m3ApiReturn(sapp_mouse_shown() ? 0u : 1u);
}

NATIVE(mouse_lock) {
  m3ApiGetArg(uint32_t, on);
  ENTER();
  REQUIRE_READY();
  sapp_lock_mouse(on ? true : false);
  m3ApiSuccess();
}

NATIVE(mouse_isLocked) {
  m3ApiReturnType(uint32_t);
  ENTER();
  REQUIRE_READY();
  m3ApiReturn(sapp_mouse_locked() ? 1u : 0u);
}

NATIVE(mouse_setCursor) {
  m3ApiGetArg(double, shape);
  ENTER();
  REQUIRE_READY();
  if (shape >= 0 && shape <= SAPP_MOUSECURSOR_NOT_ALLOWED) { sapp_set_mouse_cursor((sapp_mouse_cursor) (int) shape); }
  m3ApiSuccess();
}

/* The next character typed, as a code point, or 0 when there is none. */
NATIVE(keyboard_nextChar) {
  m3ApiReturnType(double);
  uint32_t c = 0;
  ENTER();
  if (W.chars_count > 0) {
    c = W.chars[W.chars_head];
    W.chars_head = (W.chars_head + 1) % CHAR_QUEUE;
    W.chars_count--;
  }
  m3ApiReturn((double) c);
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

INPUT_FLAG(keyboard_isDown,       keys,           511)
INPUT_FLAG(keyboard_isPressed,    keys_pressed,   511)
INPUT_FLAG(keyboard_isReleased,   keys_released,  511)
INPUT_FLAG(mouse_isDown,     mouse,          7)
INPUT_FLAG(mouse_isPressed,  mouse_pressed,  7)
INPUT_FLAG(mouse_isReleased, mouse_released, 7)
INPUT_VALUE(mouse_x,       mx)
INPUT_VALUE(mouse_y,       my)
INPUT_VALUE(mouse_wheelX,       wx)
INPUT_VALUE(mouse_wheelY,       wy)
INPUT_VALUE(mouse_deltaX,      mdx)
INPUT_VALUE(mouse_deltaY,      mdy)

static const Native window_natives[] = {
  { "window_open",             "v(iFF)", window_open             },
  { "window_ready",            "i()",    window_ready            },
  { "window_close",            "v()",    window_close            },
  { "window_width",            "F()",    window_width            },
  { "window_height",           "F()",    window_height           },
  { "window_deltaTime",        "F()",    window_deltaTime        },
  { "window_stat",             "F(F)",   window_stat             },
  { "keyboard_isDown",         "i(F)",   keyboard_isDown         },
  { "keyboard_isPressed",      "i(F)",   keyboard_isPressed      },
  { "keyboard_isReleased",     "i(F)",   keyboard_isReleased     },
  { "mouse_x",                 "F()",    mouse_x                 },
  { "mouse_y",                 "F()",    mouse_y                 },
  { "mouse_isDown",            "i(F)",   mouse_isDown            },
  { "mouse_isPressed",         "i(F)",   mouse_isPressed         },
  { "mouse_isReleased",        "i(F)",   mouse_isReleased        },
  { "mouse_wheelX",            "F()",    mouse_wheelX            },
  { "mouse_wheelY",            "F()",    mouse_wheelY            },
  { "mouse_deltaX",            "F()",    mouse_deltaX            },
  { "mouse_deltaY",            "F()",    mouse_deltaY            },
  { "keyboard_nextChar",       "F()",    keyboard_nextChar       },

  { "window_setTitle",         "v(i)",   window_setTitle         },
  { "window_isFullscreen",     "i()",    window_isFullscreen     },
  { "window_toggleFullscreen", "v()",    window_toggleFullscreen },
  { "window_isFocused",        "i()",    window_isFocused        },
  { "window_isMinimized",      "i()",    window_isMinimized      },
  { "window_dpiScale",         "F()",    window_dpiScale         },
  { "window_time",             "F()",    window_time             },
  { "window_fps",              "F()",    window_fps              },
  { "window_getClipboard",     "F(FF)",  window_getClipboard     },
  { "window_setClipboard",     "v(i)",   window_setClipboard     },
  { "window_setVsync",         "v(i)",   window_setVsync         },
  { "window_isVsync",          "i()",    window_isVsync          },
  { "window_setTargetFps",     "v(F)",   window_setTargetFps     },
  { "window_cancelClose",      "v()",    window_cancelClose      },
  { "window_droppedCount",     "F()",    window_droppedCount     },
  { "window_droppedPath",      "F(FFF)", window_droppedPath      },

  { "mouse_show",              "v(i)",   mouse_show              },
  { "mouse_isHidden",          "i()",    mouse_isHidden          },
  { "mouse_lock",              "v(i)",   mouse_lock              },
  { "mouse_isLocked",          "i()",    mouse_isLocked          },
  { "mouse_setCursor",         "v(F)",   mouse_setCursor         },
};

static void desktop_window_link(IM3Module mod) {
  native_link(mod, window_natives, sizeof window_natives / sizeof *window_natives);
  m3_FindFunction(&dispatch_function, rt.runtime, "__cherry_dispatch_callback");
}

static void desktop_window_run(void) {
  sapp_desc d = {0};
  if (!W.used) { return; }
  d.init_cb = init_window;
  d.frame_cb = run_frame;
  d.event_cb = handle_event;
  d.cleanup_cb = cleanup_window;
  d.width = W.width;
  d.height = W.height;
  d.window_title = W.title;
  d.logger.func = slog_func;
  /* CHERRY_VSYNC=0 shows frames as soon as they are drawn instead of with the display, to see how fast a program really is */
  if (getenv("CHERRY_VSYNC") && getenv("CHERRY_VSYNC")[0] == '0') { d.disable_vsync = true; W.vsync = 0; }
#if defined(SOKOL_GLCORE) && !defined(__APPLE__)
  /* 3.3 core is what the shaders are translated to, and what the oldest drivers still in use give (macOS gives 4.1 for any) */
  d.gl.major_version = 3;
  d.gl.minor_version = 3;
#endif
  d.enable_clipboard = true;
  d.clipboard_size = 1 << 16;
  d.enable_dragndrop = true;
  d.max_dropped_files = 16;
  d.max_dropped_file_path_length = 4096;
  sapp_run(&d);
}
