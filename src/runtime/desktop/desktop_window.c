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

#include "desktop_target.h"

/* Window, input and time natives. */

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
    default: break;
  }
  window_call(DESKTOP_CALLBACK_EVENT);
}

static void window_frame(void) {
  uint64_t now = stm_now();
  if (H.fps > 0 && stm_ms(now - H.last_frame) < 1000.0 / H.fps) { return; }
  H.last_frame = now;
  sg_pass pass = { .action = { .colors[0] = { .load_action = SG_LOADACTION_CLEAR } },
                   .swapchain = sglue_swapchain() };
  pass.action.colors[0].clear_value.r = (float) H.clear[0];
  pass.action.colors[0].clear_value.g = (float) H.clear[1];
  pass.action.colors[0].clear_value.b = (float) H.clear[2];
  pass.action.colors[0].clear_value.a = (float) H.clear[3];
  sg_begin_pass(&pass);
  sgl_defaults();
  sgl_matrix_mode_projection(); sgl_load_identity();
  sgl_ortho(0.0f, (float) sapp_width(), (float) sapp_height(), 0.0f, -1.0f, 1.0f);
  sgl_matrix_mode_modelview(); sgl_load_identity();
  window_call(DESKTOP_CALLBACK_FRAME);
  sgl_draw();
  sg_end_pass();
  sg_commit();
}

static void window_init(void) {
  sg_desc desc = {0};
  desc.environment = sglue_environment();
  desc.logger.func = slog_func;
  sg_setup(&desc);
  sgl_setup(&(sgl_desc_t){0});
  stm_setup();
  H.last_time = stm_now();
  H.last_frame = H.last_time;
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
  m3ApiGetArg(uint32_t, vsync);
  m3ApiGetArg(double, fps);
  (void) runtime; (void) _ctx; (void) _mem;
  H.object = self;
  if (title && title < rt.mem_size) { snprintf(H.title, sizeof H.title, "%s", (char*) (rt.mem + title)); }
  if (w > 0) { H.width = (int) w; }
  if (h > 0) { H.height = (int) h; }
  H.vsync = vsync != 0;
  H.fps = fps > 0 ? fps : 0;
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

static const char* sys_now(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) stm_ms(stm_now()));
}

static const char* sys_delta(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) stm_ms(stm_laptime(&H.last_time)));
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

static const char* sys_mouse_button(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, b);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(H.mouse[(int) b & 7] ? 1u : 0u);
}

static void desktop_window_link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "open", "v(iiFFiF)", win_open }, { "close", "v(i)", win_close },
    { "width", "F(i)", win_width }, { "height", "F(i)", win_height },
    { "now", "F()", sys_now }, { "delta", "F()", sys_delta },
    { "isKeyDown", "i(F)", sys_key_down },
    { "x", "F()", sys_mouse_x }, { "y", "F()", sys_mouse_y },
    { "isButtonDown", "i(F)", sys_mouse_button },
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
  d.swap_interval = H.vsync ? 1 : 0;
  d.disable_vsync = H.vsync ? false : true;
  d.window_title = H.title;
  d.logger.func = slog_func;
  sapp_run(&d);
}
