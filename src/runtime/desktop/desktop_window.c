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

enum {
  DESKTOP_CALLBACK_INIT,
  DESKTOP_CALLBACK_FRAME,
  DESKTOP_CALLBACK_EVENT,
  DESKTOP_CALLBACK_CLOSE
};

/* Windows are handles, indexes into W. sokol_app runs one window, so MAX_WINDOWS is 1 and opening another fails; the natives take
** the handle all the same, which is what a backend with more windows would use. */

#define MAX_WINDOWS 1

typedef struct {
  int used;
  uint32_t object;
  char title[256];
  int width;
  int height;
  int ready;
  int keys[512];
  int mouse[8];
  float mx, my;
  float wx, wy;
} Wnd;

static Wnd W[MAX_WINDOWS];
static IM3Function window_callback;

static Wnd* window_of(double h) {
  int i = (int) h;
  return i >= 0 && i < MAX_WINDOWS && W[i].used ? &W[i] : NULL;
}

static int window_live(double h) {
  return window_of(h) != NULL;
}

#define WINDOW_ARG(h, w) Wnd *w = window_of(h); if (!w) { m3ApiTrap("invalid window handle"); }

static void window_call(uint32_t callback) {
  M3Result result;
  if (!window_callback || !W[0].used) { return; }
  result = m3_CallV(window_callback, W[0].object, callback);
  if (result) {
    fprintf(stderr, "window callback: %s\n", result);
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
    case SAPP_EVENTTYPE_KEY_DOWN: W[0].keys[window_key(e->key_code) & 511] = 1; break;
    case SAPP_EVENTTYPE_KEY_UP: W[0].keys[window_key(e->key_code) & 511] = 0; break;
    case SAPP_EVENTTYPE_MOUSE_DOWN: W[0].mouse[e->mouse_button & 7] = 1; break;
    case SAPP_EVENTTYPE_MOUSE_UP: W[0].mouse[e->mouse_button & 7] = 0; break;
    case SAPP_EVENTTYPE_MOUSE_MOVE: W[0].mx = e->mouse_x; W[0].my = e->mouse_y; break;
    case SAPP_EVENTTYPE_MOUSE_SCROLL: W[0].wx += e->scroll_x; W[0].wy += e->scroll_y; break;
    default: break;
  }
  window_call(DESKTOP_CALLBACK_EVENT);
}

static double desktop_run_timers(void);

static void window_frame(void) {
  desktop_run_timers();
  gpu_frame_begin();
  window_call(DESKTOP_CALLBACK_FRAME);
  W[0].wx = 0;
  W[0].wy = 0;
  gpu_frame_end();
}

static void window_init(void) {
  sg_desc desc = {0};
  desc.environment = sglue_environment();
  desc.logger.func = slog_func;
  sg_setup(&desc);
  sgl_setup(&(sgl_desc_t){0});
  W[0].ready = 1;
  window_call(DESKTOP_CALLBACK_INIT);
}

static void window_cleanup(void) {
  window_call(DESKTOP_CALLBACK_CLOSE);
  sgl_shutdown();
  sg_shutdown();
}

static const char* win_open(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, self);
  m3ApiGetArg(uint32_t, title);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  int i;
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0);
  (void) _ctx; (void) _mem;
  for (i = 0; i < MAX_WINDOWS && W[i].used; i++) {}
  if (i == MAX_WINDOWS) { m3ApiReturn(-1.0); }
  memset(&W[i], 0, sizeof W[i]);
  W[i].used = 1;
  W[i].object = self;
  W[i].width = w > 0 ? (int) w : 960;
  W[i].height = h > 0 ? (int) h : 540;
  snprintf(W[i].title, sizeof W[i].title, "cherry");
  if (title && title < rt.mem_size) { snprintf(W[i].title, sizeof W[i].title, "%s", (char*) (rt.mem + title)); }
  m3ApiReturn((double) i);
}

static const char* win_close(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) (void) w; }
  sapp_request_quit();
  m3ApiSuccess();
}

static const char* win_width(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn(sapp_isvalid() ? (double) sapp_width() : (double) w->width); }
}

static const char* win_height(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn(sapp_isvalid() ? (double) sapp_height() : (double) w->height); }
}

static const char* win_ready(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn(w->ready ? 1u : 0u); }
}

static const char* win_delta_time(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  double dt = sapp_isvalid() ? sapp_frame_duration() : 0.0;
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) (void) w; }
  m3ApiReturn(dt > 0.0 ? dt : 1.0 / 60.0);
}

static const char* key_down(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, code);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn(w->keys[(int) code & 511] ? 1u : 0u); }
}

static const char* mouse_x(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn((double) w->mx); }
}

static const char* mouse_y(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn((double) w->my); }
}

static const char* mouse_wheel_x(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn((double) w->wx); }
}

static const char* mouse_wheel_y(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn((double) w->wy); }
}

static const char* mouse_button(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, b);
  (void) runtime; (void) _ctx; (void) _mem;
  { WINDOW_ARG(h, w) m3ApiReturn(w->mouse[(int) b & 7] ? 1u : 0u); }
}

static void desktop_window_link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "window_open", "F(iiFF)", win_open }, { "window_ready", "i(F)", win_ready }, { "window_close", "v(F)", win_close },
    { "window_width", "F(F)", win_width }, { "window_height", "F(F)", win_height },
    { "window_delta", "F(F)", win_delta_time },
    { "key_down", "i(FF)", key_down },
    { "mouse_x", "F(F)", mouse_x }, { "mouse_y", "F(F)", mouse_y },
    { "mouse_down", "i(FF)", mouse_button },
    { "wheel_x", "F(F)", mouse_wheel_x }, { "wheel_y", "F(F)", mouse_wheel_y },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
  m3_FindFunction(&window_callback, rt.runtime, "__cherry_dispatch_callback");
}

static void desktop_window_run(void) {
  sapp_desc d = {0};
  if (!W[0].used) { return; }
  d.init_cb = window_init;
  d.frame_cb = window_frame;
  d.event_cb = window_event;
  d.cleanup_cb = window_cleanup;
  d.width = W[0].width;
  d.height = W[0].height;
  d.window_title = W[0].title;
  d.logger.func = slog_func;
  sapp_run(&d);
}
