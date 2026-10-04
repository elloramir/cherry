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

/* Desktop runtime host: loads a cherry .wasm and drives it with sokol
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

static struct {
  IM3Function init_fn;
  IM3Function frame_fn;
  IM3Function event_fn;
  IM3Function close_fn;
  uint32_t object;
  char title[256];
  int width;
  int height;
  double clear[4];
  int do_clear;
  uint64_t last_time;
  int keys[512];
  int mouse[8];
  float mx, my;
} H = { .clear = { 0.1, 0.1, 0.12, 1.0 }, .title = "cherry", .width = 960, .height = 540 };

#define rt desktop_runtime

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

static uint8_t* MEM(void) { uint32_t sz = 0; return m3_GetMemory(rt.runtime, &sz, 0); }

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

static sgl_pipeline g_depth_pip;
static int g_depth_ready;

static const char* gpu_enable_depth(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  if (!g_depth_ready) {
    sg_pipeline_desc desc = {0};
    desc.depth.write_enabled = true;
    desc.depth.compare = SG_COMPAREFUNC_LESS_EQUAL;
    g_depth_pip = sgl_make_pipeline(&desc);
    g_depth_ready = 1;
  }
  sgl_load_pipeline(g_depth_pip);
  m3ApiSuccess();
}

static const char* gpu_disable_depth(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem) {
  (void) runtime; (void) _ctx; (void) _sp; (void) _mem;
  sgl_load_default_pipeline();
  m3ApiSuccess();
}

static void desktop_gpu_link(IM3Module mod) {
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
    { "disableDepthTest", "v()", gpu_disable_depth },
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
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
}
