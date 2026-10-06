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

/* Window, input and time natives. */

static struct {
  IM3Function callback_fn;
  uint32_t object;
  char title[256];
  int width;
  int height;
  int ready;
  int keys[512];
  int mouse[8];
  float mx, my;
  float wx, wy;
} H = { .title = "cherry", .width = 960, .height = 540 };

static void window_call(uint32_t callback) {
  M3Result result;
  if (!H.callback_fn || !H.object) { return; }
  result = m3_CallV(H.callback_fn, H.object, callback);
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
    case SAPP_EVENTTYPE_KEY_DOWN: H.keys[window_key(e->key_code) & 511] = 1; break;
    case SAPP_EVENTTYPE_KEY_UP: H.keys[window_key(e->key_code) & 511] = 0; break;
    case SAPP_EVENTTYPE_MOUSE_DOWN: H.mouse[e->mouse_button & 7] = 1; break;
    case SAPP_EVENTTYPE_MOUSE_UP: H.mouse[e->mouse_button & 7] = 0; break;
    case SAPP_EVENTTYPE_MOUSE_MOVE: H.mx = e->mouse_x; H.my = e->mouse_y; break;
    case SAPP_EVENTTYPE_MOUSE_SCROLL: H.wx += e->scroll_x; H.wy += e->scroll_y; break;
    default: break;
  }
  window_call(DESKTOP_CALLBACK_EVENT);
}

static double desktop_run_timers(void);

static void window_frame(void) {
  desktop_run_timers();
  gpu_frame_begin();
  window_call(DESKTOP_CALLBACK_FRAME);
  H.wx = 0;
  H.wy = 0;
  gpu_frame_end();
}

static void window_init(void) {
  sg_desc desc = {0};
  desc.environment = sglue_environment();
  desc.logger.func = slog_func;
  sg_setup(&desc);
  sgl_setup(&(sgl_desc_t){0});
  H.ready = 1;
  window_call(DESKTOP_CALLBACK_INIT);
}

static void window_cleanup(void) {
  window_call(DESKTOP_CALLBACK_CLOSE);
  sgl_shutdown();
  sg_shutdown();
}

static const char* win_open(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, self);
  m3ApiGetArg(uint32_t, title);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  rt.mem = m3_GetMemory(runtime, &rt.mem_size, 0);
  (void) _ctx; (void) _mem;
  H.object = self;
  if (title && title < rt.mem_size) { snprintf(H.title, sizeof H.title, "%s", (char*) (rt.mem + title)); }
  if (w > 0) { H.width = (int) w; }
  if (h > 0) { H.height = (int) h; }
  m3ApiSuccess();
}

static const char* win_close(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(uint32_t, self);
  (void) runtime; (void) _ctx; (void) _mem; (void) self;
  sapp_request_quit();
  m3ApiSuccess();
}

static const char* win_width(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, self);
  (void) runtime; (void) _ctx; (void) _mem; (void) self;
  m3ApiReturn(H.object && sapp_isvalid() ? (double) sapp_width() : (double) H.width);
}

static const char* win_height(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, self);
  (void) runtime; (void) _ctx; (void) _mem; (void) self;
  m3ApiReturn(H.object && sapp_isvalid() ? (double) sapp_height() : (double) H.height);
}

static const char* win_ready(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(uint32_t, self);
  (void) runtime; (void) _ctx; (void) _mem; (void) self;
  m3ApiReturn(H.ready ? 1u : 0u);
}

static const char* win_delta_time(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(uint32_t, self);
  double dt = sapp_isvalid() ? sapp_frame_duration() : 0.0;
  (void) runtime; (void) _ctx; (void) _mem; (void) self;
  m3ApiReturn(dt > 0.0 ? dt : 1.0 / 60.0);
}

static const char* sys_key_down(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, code);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(H.keys[(int) code & 511] ? 1u : 0u);
}

static const char* sys_mouse_x(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) H.mx);
}

static const char* sys_mouse_y(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) H.my);
}

static const char* sys_mouse_wheel_x(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) H.wx);
}

static const char* sys_mouse_wheel_y(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) H.wy);
}

static const char* sys_mouse_button(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, b);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(H.mouse[(int) b & 7] ? 1u : 0u);
}

static void desktop_window_link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "__open", "v(iiFF)", win_open }, { "__ready", "i(i)", win_ready }, { "close", "v(i)", win_close },
    { "width", "F(i)", win_width }, { "height", "F(i)", win_height },
    { "deltaTime", "F(i)", win_delta_time },
    { "isKeyDown", "i(F)", sys_key_down },
    { "x", "F()", sys_mouse_x }, { "y", "F()", sys_mouse_y },
    { "isButtonDown", "i(F)", sys_mouse_button },
    { "wheelX", "F()", sys_mouse_wheel_x }, { "wheelY", "F()", sys_mouse_wheel_y },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
  m3_FindFunction(&H.callback_fn, rt.runtime, "__cherry_dispatch_callback");
}

static void desktop_window_run(void) {
  sapp_desc d = {0};
  if (!H.object) { return; }
  d.init_cb = window_init;
  d.frame_cb = window_frame;
  d.event_cb = window_event;
  d.cleanup_cb = window_cleanup;
  d.width = H.width;
  d.height = H.height;
  d.window_title = H.title;
  d.logger.func = slog_func;
  sapp_run(&d);
}
