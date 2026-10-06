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

/* GPU natives: sokol_gl immediate mode, textures, shaders and a cache of render pipelines.
** Every native takes the GPU object as its first argument; there is a single context, so it is ignored. */

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sokol/sokol.c"

enum { BLEND_NONE, BLEND_ALPHA, BLEND_ADD, BLEND_MULTIPLY, BLEND_COUNT };

typedef struct {
  sg_image img; sg_view view; sg_sampler smp; int used;
  int target;
  sg_image depth; sg_view color_att, depth_att; sgl_context ctx;
  int dirty, clear_pending; float clear[4];
} Tex;
typedef struct { sg_shader shd; int used; } Shd;
typedef struct { uint32_t ctx; int blend, depth, shader; sgl_pipeline pip; } Pip;
typedef struct { int blend, depth, shader; } State;

static struct {
  Tex *tex; int ntex;
  Shd *shd; int nshd;
  Pip *pip; int npip;
  int blend, depth, shader;
  int pass_open, main_load, main_dirty;
  int target;
  State saved;
} G;

static uint8_t* gpu_mem(uint32_t off, uint32_t size) {
  uint32_t total = 0;
  uint8_t *base = m3_GetMemory(rt.runtime, &total, 0);
  if ((uint64_t) off + size > total) { return NULL; }
  return base + off;
}

static void main_begin(int load, float r, float g, float b, float a) {
  sg_pass pass;
  memset(&pass, 0, sizeof pass);
  pass.swapchain = sglue_swapchain();
  pass.action.colors[0].load_action = load ? SG_LOADACTION_LOAD : SG_LOADACTION_CLEAR;
  pass.action.colors[0].clear_value.r = r;
  pass.action.colors[0].clear_value.g = g;
  pass.action.colors[0].clear_value.b = b;
  pass.action.colors[0].clear_value.a = a;
  if (load) { pass.action.depth.load_action = SG_LOADACTION_LOAD; }
  sg_begin_pass(&pass);
  G.pass_open = 1;
}

/* Draws what was recorded for the screen and closes its pass; a later pass keeps the pixels. */
static void main_flush(void) {
  if (!G.pass_open && !G.main_dirty) { return; }
  if (!G.pass_open) { main_begin(G.main_load, 0.0f, 0.0f, 0.0f, 1.0f); }
  sgl_context_draw(sgl_default_context());
  sg_end_pass();
  G.pass_open = 0;
  G.main_load = 1;
  G.main_dirty = 0;
}

static void mark_dirty(void) {
  if (G.target) { G.tex[G.target - 1].dirty = 1; } else { G.main_dirty = 1; }
}

/* Draws what was recorded for the target into its image. */
static void target_flush(Tex *t) {
  sg_pass pass;
  if (!t->dirty && !t->clear_pending) { return; }
  main_flush();
  memset(&pass, 0, sizeof pass);
  pass.attachments.colors[0] = t->color_att;
  pass.attachments.depth_stencil = t->depth_att;
  pass.action.colors[0].load_action = t->clear_pending ? SG_LOADACTION_CLEAR : SG_LOADACTION_LOAD;
  pass.action.colors[0].clear_value.r = t->clear[0];
  pass.action.colors[0].clear_value.g = t->clear[1];
  pass.action.colors[0].clear_value.b = t->clear[2];
  pass.action.colors[0].clear_value.a = t->clear[3];
  sg_begin_pass(&pass);
  sgl_context_draw(t->ctx);
  sg_end_pass();
  t->dirty = 0;
  t->clear_pending = 0;
}

static sgl_pipeline gpu_pipeline(void) {
  sg_pipeline_desc desc;
  sg_blend_state *bs;
  int i;
  uint32_t cid = sgl_get_context().id;
  for (i = 0; i < G.npip; i++) {
    if (G.pip[i].ctx == cid && G.pip[i].blend == G.blend && G.pip[i].depth == G.depth && G.pip[i].shader == G.shader) {
      return G.pip[i].pip;
    }
  }
  memset(&desc, 0, sizeof desc);
  if (G.shader > 0) { desc.shader = G.shd[G.shader - 1].shd; }
  desc.depth.write_enabled = G.depth != 0;
  desc.depth.compare = G.depth ? SG_COMPAREFUNC_LESS_EQUAL : SG_COMPAREFUNC_ALWAYS;
  bs = &desc.colors[0].blend;
  bs->enabled = G.blend != BLEND_NONE;
  bs->src_factor_alpha = SG_BLENDFACTOR_ONE;
  bs->dst_factor_alpha = SG_BLENDFACTOR_ONE_MINUS_SRC_ALPHA;
  switch (G.blend) {
    case BLEND_ADD: bs->src_factor_rgb = SG_BLENDFACTOR_SRC_ALPHA; bs->dst_factor_rgb = SG_BLENDFACTOR_ONE; break;
    case BLEND_MULTIPLY: bs->src_factor_rgb = SG_BLENDFACTOR_DST_COLOR; bs->dst_factor_rgb = SG_BLENDFACTOR_ONE_MINUS_SRC_ALPHA; break;
    default: bs->src_factor_rgb = SG_BLENDFACTOR_SRC_ALPHA; bs->dst_factor_rgb = SG_BLENDFACTOR_ONE_MINUS_SRC_ALPHA; break;
  }
  G.pip = realloc(G.pip, sizeof(Pip) * (size_t) (G.npip + 1));
  G.pip[G.npip].ctx = cid;
  G.pip[G.npip].blend = G.blend;
  G.pip[G.npip].depth = G.depth;
  G.pip[G.npip].shader = G.shader;
  G.pip[G.npip].pip = sgl_make_pipeline(&desc);
  return G.pip[G.npip++].pip;
}


static void gpu_apply(void);

static void state_reset(void) {
  G.blend = BLEND_ALPHA;
  G.depth = 0;
  G.shader = 0;
}

/* Selects where the following primitives go: a target (handle from 1) or the screen (0). */
static void gpu_switch(int target) {
  if (G.target == target) { return; }
  if (G.target) { target_flush(&G.tex[G.target - 1]); }
  else { G.saved = (State) { G.blend, G.depth, G.shader }; }
  G.target = target;
  if (target) {
    sgl_set_context(G.tex[target - 1].ctx);
    sgl_defaults();
    state_reset();
  } else {
    sgl_set_context(sgl_default_context());
    G.blend = G.saved.blend;
    G.depth = G.saved.depth;
    G.shader = G.saved.shader;
  }
  gpu_apply();
}

/* Called by the window at the start and the end of every frame. */
static void gpu_frame_begin(void) {
  G.pass_open = 0;
  G.main_load = 0;
  G.main_dirty = 0;
  G.target = 0;
  sgl_set_context(sgl_default_context());
  state_reset();
  sgl_defaults();
  gpu_apply();
}

static void gpu_frame_end(void) {
  gpu_switch(0);
  if (!G.pass_open) { main_begin(G.main_load, 0.0f, 0.0f, 0.0f, 1.0f); }
  sgl_context_draw(sgl_default_context());
  sg_end_pass();
  G.pass_open = 0;
  sg_commit();
}

static void gpu_apply(void) { sgl_load_pipeline(gpu_pipeline()); }

static int window_live(double h);

#define GPU_CHECK(h) if (!window_live(h)) { m3ApiTrap("invalid window handle"); }
#define GPU_NATIVE(NAME) static const char* NAME(IM3Runtime runtime, IM3ImportContext _ctx, uint64_t *_sp, void *_mem)
#define GPU_ARGS m3ApiGetArg(double, self); (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self)

GPU_NATIVE(gpu_clear) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b); m3ApiGetArg(double, a);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (G.target) {
    Tex *t = &G.tex[G.target - 1];
    target_flush(t);
    t->clear_pending = 1;
    t->clear[0] = (float) r; t->clear[1] = (float) g; t->clear[2] = (float) b; t->clear[3] = (float) a;
  } else {
    if (G.main_dirty || G.pass_open) { main_flush(); }
    main_begin(0, (float) r, (float) g, (float) b, (float) a);
  }
  m3ApiSuccess();
}

GPU_NATIVE(gpu_begin) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, mode);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  mark_dirty();
  switch ((int) mode) {
    case 0: sgl_begin_points(); break;
    case 1: sgl_begin_lines(); break;
    case 2: sgl_begin_triangles(); break;
    default: sgl_begin_quads(); break;
  }
  m3ApiSuccess();
}

GPU_NATIVE(gpu_end) { GPU_ARGS; sgl_end(); m3ApiSuccess(); }

GPU_NATIVE(gpu_vertex2f) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_v2f((float) x, (float) y);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_vertex3f) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_v3f((float) x, (float) y, (float) z);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_color3f) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_c3f((float) r, (float) g, (float) b);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_color4f) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b); m3ApiGetArg(double, a);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_c4f((float) r, (float) g, (float) b, (float) a);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_color4ub) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, r); m3ApiGetArg(double, g); m3ApiGetArg(double, b); m3ApiGetArg(double, a);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_c4b((uint8_t) (unsigned) r, (uint8_t) (unsigned) g, (uint8_t) (unsigned) b, (uint8_t) (unsigned) a);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_texcoord2f) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_t2f((float) x, (float) y);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_matrix_mode) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, mode);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if ((int) mode == 1) { sgl_matrix_mode_projection(); }
  else if ((int) mode == 2) { sgl_matrix_mode_texture(); }
  else { sgl_matrix_mode_modelview(); }
  m3ApiSuccess();
}

GPU_NATIVE(gpu_load_identity) { GPU_ARGS; sgl_load_identity(); m3ApiSuccess(); }
GPU_NATIVE(gpu_push_matrix) { GPU_ARGS; sgl_push_matrix(); m3ApiSuccess(); }
GPU_NATIVE(gpu_pop_matrix) { GPU_ARGS; sgl_pop_matrix(); m3ApiSuccess(); }

GPU_NATIVE(gpu_translatef) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_translate((float) x, (float) y, (float) z);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_rotatef) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, angle); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_rotate((float) (angle * 0.017453292519943295), (float) x, (float) y, (float) z);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_scalef) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, z);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_scale((float) x, (float) y, (float) z);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_ortho) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, l); m3ApiGetArg(double, r); m3ApiGetArg(double, b);
  m3ApiGetArg(double, t); m3ApiGetArg(double, n); m3ApiGetArg(double, f);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_ortho((float) l, (float) r, (float) b, (float) t, (float) n, (float) f);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_perspective) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, f); m3ApiGetArg(double, a); m3ApiGetArg(double, n); m3ApiGetArg(double, fa);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_perspective((float) f, (float) a, (float) n, (float) fa);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_frustum) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, l); m3ApiGetArg(double, r); m3ApiGetArg(double, b);
  m3ApiGetArg(double, t); m3ApiGetArg(double, n); m3ApiGetArg(double, f);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_frustum((float) l, (float) r, (float) b, (float) t, (float) n, (float) f);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_viewport) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, w); m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_viewport((int) x, (int) y, (int) w, (int) h, true);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_scissor) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, x); m3ApiGetArg(double, y); m3ApiGetArg(double, w); m3ApiGetArg(double, h);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  sgl_scissor_rect((int) x, (int) y, (int) w, (int) h, true);
  m3ApiSuccess();
}

/* Textures and shaders are handles starting at 1; 0 means none (or, from a create call, a failure). */

static int tex_slot(void) {
  int i;
  for (i = 0; i < G.ntex && G.tex[i].used; i++) {}
  if (i == G.ntex) {
    G.tex = realloc(G.tex, sizeof(Tex) * (size_t) (G.ntex + 1));
    G.ntex++;
  }
  memset(&G.tex[i], 0, sizeof(Tex));
  return i;
}

static sg_sampler make_sampler(int smooth) {
  sg_sampler_desc sdesc;
  memset(&sdesc, 0, sizeof sdesc);
  sdesc.min_filter = sdesc.mag_filter = smooth ? SG_FILTER_LINEAR : SG_FILTER_NEAREST;
  sdesc.wrap_u = sdesc.wrap_v = SG_WRAP_CLAMP_TO_EDGE;
  return sg_make_sampler(&sdesc);
}

GPU_NATIVE(gpu_create_texture) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, self); m3ApiGetArg(double, off); m3ApiGetArg(double, w); m3ApiGetArg(double, h); m3ApiGetArg(uint32_t, smooth);
  sg_image_desc idesc; sg_view_desc vdesc;
  uint32_t size = (uint32_t) w * (uint32_t) h * 4;
  uint8_t *pixels = gpu_mem((uint32_t) off, size);
  int i;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (!pixels || w < 1 || h < 1) { m3ApiReturn(0.0); }
  i = tex_slot();
  memset(&idesc, 0, sizeof idesc);
  memset(&vdesc, 0, sizeof vdesc);
  idesc.width = (int) w;
  idesc.height = (int) h;
  idesc.pixel_format = SG_PIXELFORMAT_RGBA8;
  idesc.data.mip_levels[0].ptr = pixels;
  idesc.data.mip_levels[0].size = size;
  G.tex[i].img = sg_make_image(&idesc);
  vdesc.texture.image = G.tex[i].img;
  G.tex[i].view = sg_make_view(&vdesc);
  G.tex[i].smp = make_sampler((int) smooth);
  G.tex[i].used = 1;
  m3ApiReturn((double) (i + 1));
}

GPU_NATIVE(gpu_destroy_texture) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, id);
  int i = (int) id - 1;
  int p;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (i >= 0 && i < G.ntex && G.tex[i].used) {
    Tex *t = &G.tex[i];
    if (t->target) {
      uint32_t cid = t->ctx.id;
      if (G.target == i + 1) { gpu_switch(0); }
      sgl_destroy_context(t->ctx);
      for (p = 0; p < G.npip; p++) {
        if (G.pip[p].ctx == cid) {
          sgl_destroy_pipeline(G.pip[p].pip);
          G.pip[p] = G.pip[--G.npip];
          p--;
        }
      }
      sg_destroy_view(t->color_att);
      sg_destroy_view(t->depth_att);
      sg_destroy_image(t->depth);
    }
    sg_destroy_sampler(t->smp);
    sg_destroy_view(t->view);
    sg_destroy_image(t->img);
    t->used = 0;
  }
  m3ApiSuccess();
}

/* An empty image that can be drawn into (see gpu_set_target) and sampled like any texture. */
GPU_NATIVE(gpu_create_target) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, self); m3ApiGetArg(double, w); m3ApiGetArg(double, h); m3ApiGetArg(uint32_t, smooth);
  sg_image_desc idesc;
  sg_view_desc vdesc;
  sgl_context_desc_t cdesc;
  sgl_context prev = sgl_get_context();
  Tex *t;
  int i;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (w < 1 || h < 1) { m3ApiReturn(0.0); }
  i = tex_slot();
  t = &G.tex[i];
  memset(&idesc, 0, sizeof idesc);
  idesc.usage.color_attachment = true;
  idesc.width = (int) w;
  idesc.height = (int) h;
  idesc.pixel_format = SG_PIXELFORMAT_RGBA8;
  idesc.sample_count = 1;
  t->img = sg_make_image(&idesc);
  idesc.usage.color_attachment = false;
  idesc.usage.depth_stencil_attachment = true;
  idesc.pixel_format = SG_PIXELFORMAT_DEPTH;
  t->depth = sg_make_image(&idesc);
  memset(&vdesc, 0, sizeof vdesc);
  vdesc.texture.image = t->img;
  t->view = sg_make_view(&vdesc);
  memset(&vdesc, 0, sizeof vdesc);
  vdesc.color_attachment.image = t->img;
  t->color_att = sg_make_view(&vdesc);
  memset(&vdesc, 0, sizeof vdesc);
  vdesc.depth_stencil_attachment.image = t->depth;
  t->depth_att = sg_make_view(&vdesc);
  t->smp = make_sampler((int) smooth);
  memset(&cdesc, 0, sizeof cdesc);
  cdesc.color_format = SG_PIXELFORMAT_RGBA8;
  cdesc.depth_format = SG_PIXELFORMAT_DEPTH;
  cdesc.sample_count = 1;
  t->ctx = sgl_make_context(&cdesc);
  sgl_set_context(prev);
  t->used = 1;
  t->target = 1;
  t->clear_pending = 1;
  target_flush(t);
  m3ApiReturn((double) (i + 1));
}

GPU_NATIVE(gpu_flipped) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, self);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  m3ApiReturn(sg_query_features().origin_top_left ? 0u : 1u);
}

GPU_NATIVE(gpu_set_target) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, id);
  int i = (int) id - 1;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  gpu_switch(i >= 0 && i < G.ntex && G.tex[i].used && G.tex[i].target ? i + 1 : 0);
  m3ApiSuccess();
}

GPU_NATIVE(gpu_bind_texture) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, id);
  int i = (int) id - 1;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (i >= 0 && i < G.ntex && G.tex[i].used) {
    sgl_texture(G.tex[i].view, G.tex[i].smp);
    sgl_enable_texture();
  } else {
    sgl_disable_texture();
  }
  m3ApiSuccess();
}

/* A shader is the user's `vec4 effect(vec4 color, sampler2D tex, vec2 uv)` wrapped in the vertex and
** fragment stages sokol_gl expects (same attributes, one uniform block, one texture). */
#if defined(SOKOL_GLCORE)
#define SHD_VERSION "#version 410\n"
#define SHD_FS_HEAD "uniform sampler2D tex_smp;\nlayout(location = 0) out vec4 frag_color;\nin vec4 uv;\nin vec4 color;\n"
#define SHD_VS_HEAD "uniform vec4 vs_params[8];\nlayout(location = 0) in vec4 position;\nlayout(location = 1) in vec2 texcoord0;\n" \
  "layout(location = 2) in vec4 color0;\nlayout(location = 3) in float psize;\nout vec4 uv;\nout vec4 color;\n"
#else
#define SHD_VERSION "#version 300 es\nprecision mediump float;\nprecision highp int;\n"
#define SHD_FS_HEAD "uniform highp sampler2D tex_smp;\nlayout(location = 0) out highp vec4 frag_color;\nin highp vec4 uv;\nin highp vec4 color;\n"
#define SHD_VS_HEAD "uniform vec4 vs_params[8];\nlayout(location = 0) in vec4 position;\nlayout(location = 1) in vec2 texcoord0;\n" \
  "layout(location = 2) in vec4 color0;\nlayout(location = 3) in float psize;\nout vec4 uv;\nout vec4 color;\n"
#endif

static const char shd_vs_body[] =
  "void main() {\n"
  "  gl_Position = mat4(vs_params[0], vs_params[1], vs_params[2], vs_params[3]) * position;\n"
  "  gl_PointSize = psize;\n"
  "  uv = mat4(vs_params[4], vs_params[5], vs_params[6], vs_params[7]) * vec4(texcoord0, 0.0, 1.0);\n"
  "  color = color0;\n"
  "}\n";

GPU_NATIVE(gpu_create_shader) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, self); m3ApiGetArg(uint32_t, src);
  sg_shader_desc d;
  sg_shader shd;
  char vs[1024];
  char *fs;
  size_t n;
  int i;
  const char *effect = (const char*) gpu_mem(src, 1);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (!effect) { m3ApiReturn(0.0); }
  n = strlen(effect) + 512;
  fs = malloc(n);
  snprintf(fs, n, "%s%s%s\nvoid main() { frag_color = effect(color, tex_smp, uv.xy); }\n", SHD_VERSION, SHD_FS_HEAD, effect);
  memset(&d, 0, sizeof d);
  d.attrs[0].glsl_name = "position";
  d.attrs[1].glsl_name = "texcoord0";
  d.attrs[2].glsl_name = "color0";
  d.attrs[3].glsl_name = "psize";
  for (i = 0; i < 4; i++) { d.attrs[i].base_type = SG_SHADERATTRBASETYPE_FLOAT; }
  d.uniform_blocks[0].stage = SG_SHADERSTAGE_VERTEX;
  d.uniform_blocks[0].size = 128;
  d.uniform_blocks[0].glsl_uniforms[0].glsl_name = "vs_params";
  d.uniform_blocks[0].glsl_uniforms[0].type = SG_UNIFORMTYPE_FLOAT4;
  d.uniform_blocks[0].glsl_uniforms[0].array_count = 8;
  d.views[0].texture.stage = SG_SHADERSTAGE_FRAGMENT;
  d.views[0].texture.image_type = SG_IMAGETYPE_2D;
  d.views[0].texture.sample_type = SG_IMAGESAMPLETYPE_FLOAT;
  d.samplers[0].stage = SG_SHADERSTAGE_FRAGMENT;
  d.samplers[0].sampler_type = SG_SAMPLERTYPE_FILTERING;
  d.texture_sampler_pairs[0].stage = SG_SHADERSTAGE_FRAGMENT;
  d.texture_sampler_pairs[0].view_slot = 0;
  d.texture_sampler_pairs[0].sampler_slot = 0;
  d.texture_sampler_pairs[0].glsl_name = "tex_smp";
  snprintf(vs, sizeof vs, "%s%s%s", SHD_VERSION, SHD_VS_HEAD, shd_vs_body);
  d.vertex_func.source = vs;
  d.fragment_func.source = fs;
  shd = sg_make_shader(&d);
  free(fs);
  if (sg_query_shader_state(shd) != SG_RESOURCESTATE_VALID) {
    sg_destroy_shader(shd);
    m3ApiReturn(0.0);
  }
  for (i = 0; i < G.nshd && G.shd[i].used; i++) {}
  if (i == G.nshd) {
    G.shd = realloc(G.shd, sizeof(Shd) * (size_t) (G.nshd + 1));
    G.nshd++;
  }
  G.shd[i].shd = shd;
  G.shd[i].used = 1;
  m3ApiReturn((double) (i + 1));
}

GPU_NATIVE(gpu_destroy_shader) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, id);
  int i = (int) id - 1;
  int p;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  if (i >= 0 && i < G.nshd && G.shd[i].used) {
    for (p = 0; p < G.npip; p++) {
      if (G.pip[p].shader == i + 1) {
        sgl_destroy_pipeline(G.pip[p].pip);
        G.pip[p] = G.pip[--G.npip];
        p--;
      }
    }
    if (G.shader == i + 1) { G.shader = 0; gpu_apply(); }
    sg_destroy_shader(G.shd[i].shd);
    G.shd[i].used = 0;
  }
  m3ApiSuccess();
}

GPU_NATIVE(gpu_use_shader) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, id);
  int i = (int) id - 1;
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  G.shader = i >= 0 && i < G.nshd && G.shd[i].used ? i + 1 : 0;
  gpu_apply();
  m3ApiSuccess();
}

GPU_NATIVE(gpu_set_depth) {
  m3ApiGetArg(double, self); m3ApiGetArg(uint32_t, on);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  G.depth = on != 0;
  gpu_apply();
  m3ApiSuccess();
}

GPU_NATIVE(gpu_set_blend) {
  m3ApiGetArg(double, self); m3ApiGetArg(double, mode);
  (void) runtime; (void) _ctx; (void) _mem; GPU_CHECK(self);
  G.blend = (int) mode >= 0 && (int) mode < BLEND_COUNT ? (int) mode : BLEND_ALPHA;
  gpu_apply();
  m3ApiSuccess();
}

static void desktop_gpu_link(IM3Module mod) {
  const struct { const char *name; const char *sig; M3RawCall fn; } links[] = {
    { "gpu_clear", "v(FFFFF)", gpu_clear },
    { "gpu_begin", "v(FF)", gpu_begin }, { "gpu_end", "v(F)", gpu_end },
    { "gpu_vertex2f", "v(FFF)", gpu_vertex2f }, { "gpu_vertex3f", "v(FFFF)", gpu_vertex3f },
    { "gpu_color3f", "v(FFFF)", gpu_color3f }, { "gpu_color4f", "v(FFFFF)", gpu_color4f },
    { "gpu_color4ub", "v(FFFFF)", gpu_color4ub }, { "gpu_texCoord2f", "v(FFF)", gpu_texcoord2f },
    { "gpu_matrixMode", "v(FF)", gpu_matrix_mode }, { "gpu_loadIdentity", "v(F)", gpu_load_identity },
    { "gpu_pushMatrix", "v(F)", gpu_push_matrix }, { "gpu_popMatrix", "v(F)", gpu_pop_matrix },
    { "gpu_translatef", "v(FFFF)", gpu_translatef }, { "gpu_rotatef", "v(FFFFF)", gpu_rotatef },
    { "gpu_scalef", "v(FFFF)", gpu_scalef }, { "gpu_ortho", "v(FFFFFFF)", gpu_ortho },
    { "gpu_perspective", "v(FFFFF)", gpu_perspective }, { "gpu_frustum", "v(FFFFFFF)", gpu_frustum },
    { "gpu_viewport", "v(FFFFF)", gpu_viewport }, { "gpu_scissor", "v(FFFFF)", gpu_scissor },
    { "gpu_createTexture", "F(FFFFi)", gpu_create_texture }, { "gpu_destroyTexture", "v(FF)", gpu_destroy_texture },
    { "gpu_bindTexture", "v(FF)", gpu_bind_texture },
    { "gpu_createTarget", "F(FFFi)", gpu_create_target }, { "gpu_setTarget", "v(FF)", gpu_set_target },
    { "gpu_flipped", "i(F)", gpu_flipped },
    { "gpu_createShader", "F(Fi)", gpu_create_shader }, { "gpu_destroyShader", "v(FF)", gpu_destroy_shader },
    { "gpu_useShader", "v(FF)", gpu_use_shader },
    { "gpu_setDepth", "v(Fi)", gpu_set_depth }, { "gpu_setBlend", "v(FF)", gpu_set_blend },
  };
  size_t i;
  for (i = 0; i < sizeof(links) / sizeof(*links); i++) {
    m3_LinkRawFunction(mod, "env", links[i].name, links[i].sig, links[i].fn);
  }
}
