/*
** Copyright (c) 2026 Elloramir
**
** Desktop runtime host: loads a cherry .wasm and drives it with sokol
** (sokol_app window, sokol_gl immediate mode, sokol_gfx GLES backend).
**
** Convention: the module exports `init` (called once) and `frame` (called
** every frame). Both are optional.
*/

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sokol/sokol.c"
#include "wasm3.c"

static struct {
  IM3Environment env;
  IM3Runtime runtime;
  IM3Function init_fn;
  IM3Function frame_fn;
  IM3Module mod;
  const char *path;
  uint8_t *wasm;
  uint32_t wasm_size;
  double clear[4];
  int do_clear;
  uint64_t last_time;
  int keys[512];
  int mouse[8];
  float mx, my;
  int quit;
} H = { .clear = { 0.1, 0.1, 0.12, 1.0 } };

static void event_cb(const sapp_event *e) {
  switch (e->type) {
    case SAPP_EVENTTYPE_KEY_DOWN: H.keys[e->key_code & 511] = 1; break;
    case SAPP_EVENTTYPE_KEY_UP: H.keys[e->key_code & 511] = 0; break;
    case SAPP_EVENTTYPE_MOUSE_DOWN: H.mouse[e->mouse_button & 7] = 1; break;
    case SAPP_EVENTTYPE_MOUSE_UP: H.mouse[e->mouse_button & 7] = 0; break;
    case SAPP_EVENTTYPE_MOUSE_MOVE: H.mx = e->mouse_x; H.my = e->mouse_y; break;
    case SAPP_EVENTTYPE_QUIT_REQUESTED: H.quit = 1; break;
    default: break;
  }
}

static void load_module(void) {
  M3Result r;
  IM3Module mod;
#ifdef CHERRY_EMBED
  {
#include "cherry_embed.h"
    H.wasm = (uint8_t*) cherry_wasm;
    H.wasm_size = (uint32_t) cherry_wasm_size;
  }
#else
  {
    FILE *f = fopen(H.path, "rb");
    if (!f) { fprintf(stderr, "could not open '%s'\n", H.path); exit(1); }
    fseek(f, 0, SEEK_END);
    H.wasm_size = (uint32_t) ftell(f);
    fseek(f, 0, SEEK_SET);
    H.wasm = malloc(H.wasm_size);
    if (fread(H.wasm, 1, H.wasm_size, f) != H.wasm_size) { fprintf(stderr, "read error\n"); exit(1); }
    fclose(f);
  }
#endif
  H.env = m3_NewEnvironment();
  H.runtime = m3_NewRuntime(H.env, 256 * 1024, NULL);
  r = m3_ParseModule(H.env, &mod, H.wasm, H.wasm_size);
  if (r) { fprintf(stderr, "parse: %s\n", r); exit(1); }
  r = m3_LoadModule(H.runtime, mod);
  if (r) { fprintf(stderr, "load: %s\n", r); exit(1); }
  H.mod = mod;
}

static void call_export(IM3Function fn) {
  if (fn) { m3_CallV(fn); }
}

static const char* gpu_clear_color(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b); m3ApiGetArg(double, a);
  (void) runtime; (void) _ctx; (void) _mem;
  H.clear[0] = r; H.clear[1] = g; H.clear[2] = b; H.clear[3] = a;
  m3ApiSuccess();
}

static const char* gpu_clear(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  H.do_clear = 1;
  m3ApiSuccess();
}

static const char* gpu_draw(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_draw();
  m3ApiSuccess();
}

static const char* gpu_begin(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, mode);
  (void) runtime; (void) _ctx; (void) _mem;
  switch ((int) mode) {
    case 0: sgl_begin_points(); break;
    case 1: sgl_begin_lines(); break;
    case 2: sgl_begin_triangles(); break;
    default: sgl_begin_quads(); break;
  }
  m3ApiSuccess();
}

static const char* gpu_end(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_end();
  m3ApiSuccess();
}

static const char* gpu_vertex2f(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_v2f((float) x, (float) y);
  m3ApiSuccess();
}

static const char* gpu_vertex3f(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_v3f((float) x, (float) y, (float) z);
  m3ApiSuccess();
}

static const char* gpu_color4f(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b); m3ApiGetArg(double, a);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_c4f((float) r, (float) g, (float) b, (float) a);
  m3ApiSuccess();
}

static const char* gpu_color4ub(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b); m3ApiGetArg(double, a);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_c4b((uint8_t) (unsigned) r, (uint8_t) (unsigned) g, (uint8_t) (unsigned) b, (uint8_t) (unsigned) a);
  m3ApiSuccess();
}

static const char* gpu_texcoord2f(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_t2f((float) x, (float) y);
  m3ApiSuccess();
}



static const char* gpu_frustum(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, l); m3ApiGetArg(double, r); m3ApiGetArg(double, b);
  m3ApiGetArg(double, t); m3ApiGetArg(double, n); m3ApiGetArg(double, f);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_frustum((float) l, (float) r, (float) b, (float) t, (float) n, (float) f);
  m3ApiSuccess();
}

static const char* gpu_scissor(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, w); m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_scissor_rect((int) x, (int) y, (int) w, (int) h, true);
  m3ApiSuccess();
}

static const char* gpu_matrix_mode(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, mode);
  (void) runtime; (void) _ctx; (void) _mem;
  if ((int) mode == 1) { sgl_matrix_mode_projection(); }
  else if ((int) mode == 2) { sgl_matrix_mode_texture(); }
  else { sgl_matrix_mode_modelview(); }
  m3ApiSuccess();
}

static const char* gpu_perspective(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, f); m3ApiGetArg(double, a); m3ApiGetArg(double, n); m3ApiGetArg(double, fa);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_perspective((float) f, (float) a, (float) n, (float) fa);
  m3ApiSuccess();
}

static const char* gpu_color3f(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_c3f((float) r, (float) g, (float) b);
  m3ApiSuccess();
}

static const char* gpu_normal3f(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem;
  (void) x; (void) y; (void) z;
  m3ApiSuccess();
}

static const char* gpu_noop(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  m3ApiSuccess();
}

static const char* gpu_disable_texture(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_disable_texture();
  m3ApiSuccess();
}

static const char* gpu_matrix_mode_projection(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_matrix_mode_projection();
  m3ApiSuccess();
}

static const char* gpu_matrix_mode_modelview(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_matrix_mode_modelview();
  m3ApiSuccess();
}

static const char* gpu_load_identity(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_load_identity();
  m3ApiSuccess();
}

static const char* gpu_push_matrix(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_push_matrix();
  m3ApiSuccess();
}

static const char* gpu_pop_matrix(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_pop_matrix();
  m3ApiSuccess();
}

static const char* gpu_translatef(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_translate((float) x, (float) y, (float) z);
  m3ApiSuccess();
}

static const char* gpu_rotatef(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, angle); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_rotate((float) angle, (float) x, (float) y, (float) z);
  m3ApiSuccess();
}

static const char* gpu_scalef(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_scale((float) x, (float) y, (float) z);
  m3ApiSuccess();
}

static const char* gpu_ortho(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, l); m3ApiGetArg(double, r); m3ApiGetArg(double, b);
  m3ApiGetArg(double, t); m3ApiGetArg(double, n); m3ApiGetArg(double, f);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_ortho((float) l, (float) r, (float) b, (float) t, (float) n, (float) f);
  m3ApiSuccess();
}

static const char* gpu_viewport(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, w); m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  sgl_viewport((int) x, (int) y, (int) w, (int) h, 1);
  m3ApiSuccess();
}


typedef struct { sg_image img; sg_view view; sg_sampler smp; } Tex;
static Tex g_tex[64];
static int g_ntex;

static uint8_t* MEM(void) { uint32_t sz = 0; return m3_GetMemory(H.runtime, &sz, 0); }

static const char* gpu_load_texture(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, off); m3ApiGetArg(double, w); m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  if (g_ntex >= 64) { m3ApiReturn(0.0); }
  {
    sg_image_desc idesc; sg_view_desc vdesc; sg_sampler_desc sdesc;
    int i = g_ntex;
    memset(&idesc, 0, sizeof(idesc));
    memset(&vdesc, 0, sizeof(vdesc));
    memset(&sdesc, 0, sizeof(sdesc));
    idesc.width = (int) w;
    idesc.height = (int) h;
    idesc.pixel_format = SG_PIXELFORMAT_RGBA8;
    idesc.data.mip_levels[0].ptr = MEM() + (uint32_t) off;
    idesc.data.mip_levels[0].size = (size_t) ((int) w * (int) h * 4);
    g_tex[i].img = sg_make_image(&idesc);
    vdesc.texture.image = g_tex[i].img;
    g_tex[i].view = sg_make_view(&vdesc);
    g_tex[i].smp = sg_make_sampler(&sdesc);
    g_ntex++;
    m3ApiReturn((double) (i + 1));
  }
}

static const char* gpu_update_texture(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, id); m3ApiGetArg(double, off); m3ApiGetArg(double, w); m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem;
  if ((int) id >= 1 && (int) id <= g_ntex) {
    sg_image_data data;
    memset(&data, 0, sizeof(data));
    data.mip_levels[0].ptr = MEM() + (uint32_t) off;
    data.mip_levels[0].size = (size_t) ((int) w * (int) h * 4);
    (void) data;
  }
  m3ApiSuccess();
}

static const char* gpu_unload_texture(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, id);
  (void) runtime; (void) _ctx; (void) _mem;
  if ((int) id >= 1 && (int) id <= g_ntex) {
    sg_destroy_sampler(g_tex[(int) id - 1].smp);
    sg_destroy_view(g_tex[(int) id - 1].view);
    sg_destroy_image(g_tex[(int) id - 1].img);
  }
  m3ApiSuccess();
}

static const char* gpu_set_texture(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiGetArg(double, id);
  (void) runtime; (void) _ctx; (void) _mem;
  if ((int) id <= 0) { sgl_disable_texture(); }
  else { sgl_texture(g_tex[(int) id - 1].view, g_tex[(int) id - 1].smp); sgl_enable_texture(); }
  m3ApiSuccess();
}

static const char* gpu_enable_depth(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  m3ApiSuccess();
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

static const char* sys_win_width(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) sapp_width());
}

static const char* sys_win_height(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(double);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn((double) sapp_height());
}

static const char* sys_win_should_close(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  m3ApiReturnType(uint32_t);
  (void) runtime; (void) _ctx; (void) _mem;
  m3ApiReturn(H.quit ? 1u : 0u);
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

static void link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "begin", "v(F)", gpu_begin }, { "end", "v()", gpu_end },
    { "vertex2f", "v(FF)", gpu_vertex2f }, { "vertex3f", "v(FFF)", gpu_vertex3f },
    { "color4f", "v(FFFF)", gpu_color4f }, { "color4ub", "v(FFFF)", gpu_color4ub },
    { "texCoord2f", "v(FF)", gpu_texcoord2f },
    { "loadIdentity", "v()", gpu_load_identity },
    { "pushMatrix", "v()", gpu_push_matrix }, { "popMatrix", "v()", gpu_pop_matrix },
    { "translatef", "v(FFF)", gpu_translatef }, { "rotatef", "v(FFFF)", gpu_rotatef },
    { "scalef", "v(FFF)", gpu_scalef }, { "ortho", "v(FFFFFF)", gpu_ortho },
    { "viewport", "v(FFFF)", gpu_viewport },
    { "setTexture", "v(F)", gpu_set_texture },
    { "loadTexture", "F(FFF)", gpu_load_texture },
    { "updateTexture", "v(FFFF)", gpu_update_texture },
    { "unloadTexture", "v(F)", gpu_unload_texture },
    { "enableDepthTest", "v()", gpu_enable_depth },
    { "disableDepthTest", "v()", gpu_enable_depth },
    { "matrixMode", "v(F)", gpu_matrix_mode },
    { "perspective", "v(FFFF)", gpu_perspective },
    { "frustum", "v(FFFFFF)", gpu_frustum },
    { "scissor", "v(FFFF)", gpu_scissor },
    { "color3f", "v(FFF)", gpu_color3f },
    { "normal3f", "v(FFF)", gpu_normal3f },
    { "disableTexture", "v()", gpu_disable_texture },
    { "setBlendMode", "v(F)", gpu_noop },
    { "clearColor", "v(FFFF)", gpu_clear_color }, { "clear", "v()", gpu_clear },
    { "draw", "v()", gpu_draw },
    { "now", "F()", sys_now }, { "delta", "F()", sys_delta },
    { "width", "F()", sys_win_width }, { "height", "F()", sys_win_height },
    { "shouldClose", "i()", sys_win_should_close },
    { "isKeyDown", "i(F)", sys_key_down },
    { "x", "F()", sys_mouse_x }, { "y", "F()", sys_mouse_y },
    { "isButtonDown", "i(F)", sys_mouse_button },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
}

static void frame(void) {
  sg_pass pass = { .action = { .colors[0] = { .load_action = SG_LOADACTION_CLEAR } },
                   .swapchain = sglue_swapchain() };
  if (H.do_clear) {
    pass.action.colors[0].clear_value.r = (float) H.clear[0];
    pass.action.colors[0].clear_value.g = (float) H.clear[1];
    pass.action.colors[0].clear_value.b = (float) H.clear[2];
    pass.action.colors[0].clear_value.a = (float) H.clear[3];
  }
  sg_begin_pass(&pass);
  sgl_defaults();
  sgl_matrix_mode_projection(); sgl_load_identity();
  sgl_ortho(0.0f, (float) sapp_width(), (float) sapp_height(), 0.0f, -1.0f, 1.0f);
  sgl_matrix_mode_modelview(); sgl_load_identity();
  call_export(H.frame_fn);
  sgl_draw();
  sg_end_pass();
  sg_commit();
  H.do_clear = 0;
}

static void init(void) {
  sg_desc desc = {0};
  desc.environment = sglue_environment();
  desc.logger.func = slog_func;
  sg_setup(&desc);
  sgl_setup(&(sgl_desc_t){0});
  stm_setup();
  H.last_time = stm_now();
  load_module();
  link(H.mod);
  m3_FindFunction(&H.init_fn, H.runtime, "init");
  m3_FindFunction(&H.frame_fn, H.runtime, "frame");
  call_export(H.init_fn);
}

static void cleanup(void) {
  sgl_shutdown();
  sg_shutdown();
  if (H.wasm) { free(H.wasm); }
  m3_FreeRuntime(H.runtime);
  m3_FreeEnvironment(H.env);
}

sapp_desc sokol_main(int argc, char **argv) {
  sapp_desc d = {0};
  H.path = argc > 1 ? argv[1] : "game.wasm";
  d.init_cb = init;
  d.frame_cb = frame;
  d.event_cb = event_cb;
  d.cleanup_cb = cleanup;
  d.width = 960;
  d.height = 540;
  d.window_title = "cherry";
  d.logger.func = slog_func;
  return d;
}
