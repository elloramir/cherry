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

/* OpenGL ES 3 for the desktop runtime, in three parts: the functions of the driver, loaded by name once the window made its
** context; the natives that give them to the wasm module, one for one, as `OpenGL.xxx` (imported as `gl_xxx`); and the table that
** links them. The natives need the context, which exists from the init event of the window on. */


/* The driver: the functions used are an X macro, as the loader of sokol_gfx has it: one place says what is loaded, and the loader
** and the struct are made from it. A function is called as `gl.Name(...)`, which cannot clash with the system header that sokol_app
** brings in for the types and the constants. */

#define GL_FUNCTIONS(X) \
  /* state */ \
  X(void,          Enable,                  (GLenum cap)) \
  X(void,          Disable,                 (GLenum cap)) \
  X(void,          BlendEquationSeparate,   (GLenum rgb, GLenum alpha)) \
  X(void,          BlendFuncSeparate,       (GLenum src_rgb, GLenum dst_rgb, GLenum src_alpha, GLenum dst_alpha)) \
  X(void,          Viewport,                (GLint x, GLint y, GLsizei w, GLsizei h)) \
  X(void,          Scissor,                 (GLint x, GLint y, GLsizei w, GLsizei h)) \
  X(void,          ClearColor,              (GLfloat r, GLfloat g, GLfloat b, GLfloat a)) \
  X(void,          ClearDepthf,             (GLfloat depth)) \
  X(void,          Clear,                   (GLbitfield mask)) \
  X(void,          DepthFunc,               (GLenum func)) \
  X(void,          DepthMask,               (GLboolean flag)) \
  X(void,          ColorMask,               (GLboolean r, GLboolean g, GLboolean b, GLboolean a)) \
  X(void,          DrawArrays,              (GLenum mode, GLint first, GLsizei count)) \
  X(void,          DrawElements,            (GLenum mode, GLsizei count, GLenum type, const void *offset)) \
  /* buffers */ \
  X(void,          GenBuffers,              (GLsizei n, GLuint *buffers)) \
  X(void,          DeleteBuffers,           (GLsizei n, const GLuint *buffers)) \
  X(void,          BindBuffer,              (GLenum target, GLuint buffer)) \
  X(void,          BufferData,              (GLenum target, GLsizeiptr size, const void *data, GLenum usage)) \
  X(void,          BufferSubData,           (GLenum target, GLintptr offset, GLsizeiptr size, const void *data)) \
  X(void,          GenVertexArrays,         (GLsizei n, GLuint *arrays)) \
  X(void,          DeleteVertexArrays,      (GLsizei n, const GLuint *arrays)) \
  X(void,          BindVertexArray,         (GLuint array)) \
  X(void,          EnableVertexAttribArray, (GLuint index)) \
  X(void,          VertexAttribPointer,     (GLuint index, GLint size, GLenum type, GLboolean normalized, GLsizei stride, const void *offset)) \
  /* textures */ \
  X(void,          GenTextures,             (GLsizei n, GLuint *textures)) \
  X(void,          DeleteTextures,          (GLsizei n, const GLuint *textures)) \
  X(void,          BindTexture,             (GLenum target, GLuint texture)) \
  X(void,          ActiveTexture,           (GLenum texture)) \
  X(void,          TexImage2D,              (GLenum target, GLint level, GLint internal, GLsizei w, GLsizei h, GLint border, GLenum format, GLenum type, const void *pixels)) \
  X(void,          TexSubImage2D,           (GLenum target, GLint level, GLint x, GLint y, GLsizei w, GLsizei h, GLenum format, GLenum type, const void *pixels)) \
  X(void,          TexParameteri,           (GLenum target, GLenum pname, GLint param)) \
  X(void,          PixelStorei,             (GLenum pname, GLint param)) \
  X(void,          ReadPixels,              (GLint x, GLint y, GLsizei w, GLsizei h, GLenum format, GLenum type, void *pixels)) \
  /* frame buffers */ \
  X(void,          GenFramebuffers,         (GLsizei n, GLuint *framebuffers)) \
  X(void,          DeleteFramebuffers,      (GLsizei n, const GLuint *framebuffers)) \
  X(void,          BindFramebuffer,         (GLenum target, GLuint framebuffer)) \
  X(void,          FramebufferTexture2D,    (GLenum target, GLenum attachment, GLenum textarget, GLuint texture, GLint level)) \
  X(GLenum,        CheckFramebufferStatus,  (GLenum target)) \
  X(void,          GenRenderbuffers,        (GLsizei n, GLuint *renderbuffers)) \
  X(void,          DeleteRenderbuffers,     (GLsizei n, const GLuint *renderbuffers)) \
  X(void,          BindRenderbuffer,        (GLenum target, GLuint renderbuffer)) \
  X(void,          RenderbufferStorage,     (GLenum target, GLenum internal, GLsizei w, GLsizei h)) \
  X(void,          FramebufferRenderbuffer, (GLenum target, GLenum attachment, GLenum rbtarget, GLuint renderbuffer)) \
  /* shaders */ \
  X(GLuint,        CreateShader,            (GLenum type)) \
  X(void,          ShaderSource,            (GLuint shader, GLsizei count, const GLchar *const *string, const GLint *length)) \
  X(void,          CompileShader,           (GLuint shader)) \
  X(void,          GetShaderiv,             (GLuint shader, GLenum pname, GLint *params)) \
  X(void,          GetShaderInfoLog,        (GLuint shader, GLsizei cap, GLsizei *length, GLchar *log)) \
  X(void,          DeleteShader,            (GLuint shader)) \
  X(GLuint,        CreateProgram,           (void)) \
  X(void,          AttachShader,            (GLuint program, GLuint shader)) \
  X(void,          BindAttribLocation,      (GLuint program, GLuint index, const GLchar *name)) \
  X(void,          LinkProgram,             (GLuint program)) \
  X(void,          GetProgramiv,            (GLuint program, GLenum pname, GLint *params)) \
  X(void,          GetProgramInfoLog,       (GLuint program, GLsizei cap, GLsizei *length, GLchar *log)) \
  X(void,          DeleteProgram,           (GLuint program)) \
  X(void,          UseProgram,              (GLuint program)) \
  /* uniforms and attributes */ \
  X(GLint,         GetUniformLocation,      (GLuint program, const GLchar *name)) \
  X(GLint,         GetAttribLocation,       (GLuint program, const GLchar *name)) \
  X(void,          GetActiveUniform,        (GLuint program, GLuint index, GLsizei cap, GLsizei *length, GLint *size, GLenum *type, GLchar *name)) \
  X(void,          GetActiveAttrib,         (GLuint program, GLuint index, GLsizei cap, GLsizei *length, GLint *size, GLenum *type, GLchar *name)) \
  X(void,          Uniform1i,               (GLint location, GLint v0)) \
  X(void,          Uniform1f,               (GLint location, GLfloat v0)) \
  X(void,          Uniform2f,               (GLint location, GLfloat v0, GLfloat v1)) \
  X(void,          Uniform3f,               (GLint location, GLfloat v0, GLfloat v1, GLfloat v2)) \
  X(void,          Uniform4f,               (GLint location, GLfloat v0, GLfloat v1, GLfloat v2, GLfloat v3)) \
  X(void,          Uniform4fv,              (GLint location, GLsizei count, const GLfloat *value)) \
  X(void,          UniformMatrix4fv,        (GLint location, GLsizei count, GLboolean transpose, const GLfloat *value)) \
  /* queries */ \
  X(GLenum,        GetError,                (void)) \
  X(void,          GetVertexAttribiv,       (GLuint index, GLenum pname, GLint *params)) \
  X(void,          GetIntegerv,             (GLenum pname, GLint *params)) \
  X(const GLubyte*, GetString,              (GLenum name))


static struct {
#define X(ret, name, args) ret (*name) args;
  GL_FUNCTIONS(X)
#undef X
} gl;

/* Core profiles of desktop OpenGL dropped the formats of one and two channels that ES 3 keeps for compatibility; the sizes below still
** know them, so the names are given where the headers lack them. */
#ifndef GL_LUMINANCE
  #define GL_LUMINANCE 0x1909
#endif
#ifndef GL_LUMINANCE_ALPHA
  #define GL_LUMINANCE_ALPHA 0x190A
#endif
#ifndef GL_ALPHA
  #define GL_ALPHA 0x1906
#endif
#ifndef GL_PROGRAM_POINT_SIZE
  #define GL_PROGRAM_POINT_SIZE 0x8642
#endif

/* Where a function comes from depends on the system: EGL on Linux and Android, WGL on Windows (which only knows what came after
** OpenGL 1.1: the rest is exported by opengl32.dll), the OpenGL framework on macOS. The context must be current. */
static void* gl_proc(const char *name) {
#if defined(_WIN32)
  void *p = (void*) wglGetProcAddress(name);
  static HMODULE lib;
  /* WGL answers 1, 2, 3 or -1 for some names it does not have */
  if (p == NULL || p == (void*) 1 || p == (void*) 2 || p == (void*) 3 || p == (void*) -1) {
    if (!lib) { lib = LoadLibraryA("opengl32.dll"); }
    p = lib ? (void*) GetProcAddress(lib, name) : NULL;
  }
  return p;
#elif defined(__APPLE__)
  return dlsym(RTLD_DEFAULT, name);
#else
  return (void*) eglGetProcAddress(name);
#endif
}

/* glClearDepthf is OpenGL 4.1 on the desktop; older core contexts have the double version, which does the same. */
static void (*gl_clear_depth_d)(double depth);
static void clear_depth_from_double(GLfloat depth) { gl_clear_depth_d((double) depth); }

/* Loads every function of the list; returns the name of the first one that is missing, or NULL when all are there. */
static const char* load_gl(void) {
#define X(ret, name, args) \
  gl.name = (ret (*) args) gl_proc("gl" #name); \
  if (!gl.name && strcmp(#name, "ClearDepthf") == 0) { \
    gl_clear_depth_d = (void (*)(double)) gl_proc("glClearDepth"); \
    if (gl_clear_depth_d) { gl.ClearDepthf = (void (*)(GLfloat)) clear_depth_from_double; } \
  } \
  if (!gl.name) { return "gl" #name; }
  GL_FUNCTIONS(X)
#undef X
  return NULL;
}

/* A core context draws nothing without a vertex array bound, where ES 3 has a default one (0); the runtime makes that default itself
** and binds it whenever the program asks for 0. Points take their size from the shader, as on ES. */
static GLuint gl_default_vao;

static void init_gl_state(void) {
#if defined(SOKOL_GLCORE)
  gl.GenVertexArrays(1, &gl_default_vao);
  gl.BindVertexArray(gl_default_vao);
  gl.Enable(GL_PROGRAM_POINT_SIZE);
  while (gl.GetError() != GL_NO_ERROR) { }
#endif
}

/* GLSL ES 3.00 to GLSL 3.30 core: the version line changes and the rest is the same language (the precision statements of ES are
** allowed and ignored). A shader with another version is given as it is. The text returned is the source, or a copy to free. */
static const char* desktop_shader(const char *src, char **copy) {
  *copy = NULL;
#if defined(SOKOL_GLCORE)
  {
    const char *p = src, *line_end;
    size_t head, rest;
    while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') { p++; }
    if (strncmp(p, "#version", 8) != 0) { return src; }
    line_end = strchr(p, '\n');
    if (!line_end) { line_end = p + strlen(p); }
    if (!strstr(p, "es") || strstr(p, "es") > line_end) { return src; }
    head = (size_t) (p - src);
    rest = strlen(line_end);
    *copy = malloc(head + 17 + rest + 1);
    if (!*copy) { return src; }
    memcpy(*copy, src, head);
    memcpy(*copy + head, "#version 330 core", 17);
    memcpy(*copy + head + 17, line_end, rest + 1);
    return *copy;
  }
#else
  return src;
#endif
}


/* What the natives share: every argument is a number; a pointer is an address in the linear memory of the module, and a string a
** NUL-terminated one. What takes an array of names (`glGenBuffers`) takes one name here (`genBuffer`), which is what a program wants. */

#define GL_BEGIN() do { ENTER(); if (!W.ready) { m3ApiTrap("the graphics are not ready: use them from the init event on"); } } while (0)

/* An address of the linear memory that holds `size` bytes, or a trap. */
#define GL_MEM(ptr, size, out) \
  do { \
    if ((uint64_t) (uint32_t) (ptr) + (uint64_t) (size) > rt.mem_size) { m3ApiTrap("a pointer is outside the memory"); } \
    (out) = (void*) (rt.mem + (uint32_t) (ptr)); \
  } while (0)

/* A NUL-terminated string of the linear memory: the NUL must be inside it, or a trap. */
#define GL_STR(ptr, out) \
  do { \
    uint32_t at_ = (uint32_t) (ptr); \
    if (at_ >= rt.mem_size || !memchr(rt.mem + at_, 0, rt.mem_size - at_)) { m3ApiTrap("a string is outside the memory"); } \
    (out) = (const char*) (rt.mem + at_); \
  } while (0)

/* How the pixels of an image are laid out in memory, as `pixelStorei` set it: the alignment of a row and, when it is not 0, the
** length of a row in pixels. They are kept here to know how many bytes a call reads or writes. */
static struct { GLint unpack_align, unpack_row, pack_align, pack_row; } gl_store = { 4, 0, 4, 0 };

/* The bytes an image of w x h pixels takes in memory, or 0 when the format or the type is not one this knows. */
static uint64_t image_bytes(uint64_t w, uint64_t h, GLenum format, GLenum type, int pack) {
  uint64_t components, size, row, align = (uint64_t) (pack ? gl_store.pack_align : gl_store.unpack_align);
  uint64_t length = (uint64_t) (pack ? gl_store.pack_row : gl_store.unpack_row);
  switch (format) {
    case GL_RGBA: case GL_RGBA_INTEGER: components = 4; break;
    case GL_RGB: case GL_RGB_INTEGER: components = 3; break;
    case GL_RG: case GL_RG_INTEGER: case GL_LUMINANCE_ALPHA: components = 2; break;
    case GL_RED: case GL_RED_INTEGER: case GL_ALPHA: case GL_LUMINANCE: case GL_DEPTH_COMPONENT: components = 1; break;
    case GL_DEPTH_STENCIL: components = 1; break;
    default: return 0;
  }
  switch (type) {
    case GL_UNSIGNED_BYTE: case GL_BYTE: size = components; break;
    case GL_UNSIGNED_SHORT: case GL_SHORT: case GL_HALF_FLOAT: size = components * 2; break;
    case GL_UNSIGNED_INT: case GL_INT: case GL_FLOAT: size = components * 4; break;
    case GL_UNSIGNED_SHORT_5_6_5: case GL_UNSIGNED_SHORT_4_4_4_4: case GL_UNSIGNED_SHORT_5_5_5_1: size = 2; break;
    case GL_UNSIGNED_INT_2_10_10_10_REV: case GL_UNSIGNED_INT_10F_11F_11F_REV: case GL_UNSIGNED_INT_5_9_9_9_REV:
    case GL_UNSIGNED_INT_24_8: size = 4; break;
    case GL_FLOAT_32_UNSIGNED_INT_24_8_REV: size = 8; break;
    default: return 0;
  }
  if (!align) { align = 1; }
  row = ((length ? length : w) * size + align - 1) / align * align;
  return h ? row * (h - 1) + w * size : 0;
}

/* A draw reads what the arrays enabled point at: with no buffer behind one, that is an address of the host. */
#define GL_CHECK_ARRAYS() \
  do { \
    GLint on_, from_, at_; \
    for (at_ = 0; at_ < 16; at_++) { \
      gl.GetVertexAttribiv((GLuint) at_, GL_VERTEX_ATTRIB_ARRAY_ENABLED, &on_); \
      gl.GetVertexAttribiv((GLuint) at_, GL_VERTEX_ATTRIB_ARRAY_BUFFER_BINDING, &from_); \
      if (on_ && !from_) { m3ApiTrap("an array that is enabled has no buffer"); } \
    } \
  } while (0)

#define GL_FN_V(NAME, ARGS, CALL) \
  NATIVE(gl_##NAME) { \
    ARGS \
    GL_BEGIN(); \
    gl.NAME CALL; \
    m3ApiSuccess(); \
  }

#define GL_FN_R(NAME, RET, ARGS, CALL) \
  NATIVE(gl_##NAME) { \
    m3ApiReturnType(double); \
    ARGS \
    GL_BEGIN(); \
    m3ApiReturn((double) gl.NAME CALL); \
  }

#define A(i) m3ApiGetArg(double, a##i);
/* One name instead of an array of names. */
#define GL_FN_GEN(SINGLE, PLURAL) \
  NATIVE(gl_Gen##SINGLE) { \
    m3ApiReturnType(double); \
    GLuint id = 0; \
    GL_BEGIN(); \
    gl.Gen##PLURAL(1, &id); \
    m3ApiReturn((double) id); \
  } \
  NATIVE(gl_Delete##SINGLE) { \
    m3ApiGetArg(double, id); \
    GLuint name = (GLuint) id; \
    GL_BEGIN(); \
    gl.Delete##PLURAL(1, &name); \
    m3ApiSuccess(); \
  }

/* The name of the active uniform (or attribute) number `index` is written to `buf` (room for `cap` bytes), and its size and its type,
** two 32-bit integers, to `info`; returns the length of the name. */
#define GL_FN_ACTIVE(NAME) \
  NATIVE(gl_##NAME) { \
    m3ApiReturnType(double); \
    m3ApiGetArg(double, program); \
    m3ApiGetArg(double, index); \
    m3ApiGetArg(double, buf); \
    m3ApiGetArg(double, cap); \
    m3ApiGetArg(double, info); \
    GLsizei n = 0; \
    GLint size = 0; \
    GLenum type = 0; \
    uint8_t *name = NULL; \
    uint8_t *out = NULL; \
    GL_BEGIN(); \
    if (cap < 1) { m3ApiReturn(0.0); } \
    GL_MEM(buf, cap, name); \
    GL_MEM(info, 8, out); \
    gl.NAME((GLuint) program, (GLuint) index, (GLsizei) cap, &n, &size, &type, (GLchar*) name); \
    memcpy(out, &size, 4); \
    memcpy(out + 4, &type, 4); \
    m3ApiReturn((double) n); \
  }


/* State: drawing state, clearing and the draw calls. */

GL_FN_V(Enable, A(0), ((GLenum) a0))
GL_FN_V(Disable, A(0), ((GLenum) a0))
GL_FN_V(BlendEquationSeparate, A(0) A(1), ((GLenum) a0, (GLenum) a1))
GL_FN_V(BlendFuncSeparate, A(0) A(1) A(2) A(3), ((GLenum) a0, (GLenum) a1, (GLenum) a2, (GLenum) a3))
GL_FN_V(Viewport, A(0) A(1) A(2) A(3), ((GLint) a0, (GLint) a1, (GLsizei) a2, (GLsizei) a3))
GL_FN_V(Scissor, A(0) A(1) A(2) A(3), ((GLint) a0, (GLint) a1, (GLsizei) a2, (GLsizei) a3))
GL_FN_V(ClearColor, A(0) A(1) A(2) A(3), ((GLfloat) a0, (GLfloat) a1, (GLfloat) a2, (GLfloat) a3))
GL_FN_V(ClearDepthf, A(0), ((GLfloat) a0))
GL_FN_V(Clear, A(0), ((GLbitfield) a0))
GL_FN_V(DepthFunc, A(0), ((GLenum) a0))
GL_FN_V(DepthMask, A(0), ((GLboolean) a0))
GL_FN_V(ColorMask, A(0) A(1) A(2) A(3), ((GLboolean) a0, (GLboolean) a1, (GLboolean) a2, (GLboolean) a3))
NATIVE(gl_DrawArrays) {
  m3ApiGetArg(double, mode);
  m3ApiGetArg(double, first);
  m3ApiGetArg(double, count);
  GL_BEGIN();
  GL_CHECK_ARRAYS();
  gl.DrawArrays((GLenum) mode, (GLint) first, (GLsizei) count);
  m3ApiSuccess();
}

NATIVE(gl_DrawElements) {
  m3ApiGetArg(double, mode);
  m3ApiGetArg(double, count);
  m3ApiGetArg(double, type);
  m3ApiGetArg(double, offset);
  GLint indices = 0;
  GL_BEGIN();
  gl.GetIntegerv(GL_ELEMENT_ARRAY_BUFFER_BINDING, &indices);
  if (!indices) { m3ApiTrap("drawElements needs an element buffer"); }
  GL_CHECK_ARRAYS();
  gl.DrawElements((GLenum) mode, (GLsizei) count, (GLenum) type, (const void*) (uintptr_t) offset);
  m3ApiSuccess();
}



/* Buffers: vertex buffers, index buffers and vertex arrays. */

GL_FN_GEN(Buffer, Buffers)
GL_FN_V(BindBuffer, A(0) A(1), ((GLenum) a0, (GLuint) a1))

/* A data address of 0 allocates the store without filling it. */
NATIVE(gl_BufferData) {
  m3ApiGetArg(double, target);
  m3ApiGetArg(double, size);
  m3ApiGetArg(double, data);
  m3ApiGetArg(double, usage);
  const void *p = NULL;
  GL_BEGIN();
  if (size < 0) { m3ApiTrap("a negative size"); }
  if (data != 0) { GL_MEM(data, size, p); }
  gl.BufferData((GLenum) target, (GLsizeiptr) size, p, (GLenum) usage);
  m3ApiSuccess();
}

NATIVE(gl_BufferSubData) {
  m3ApiGetArg(double, target);
  m3ApiGetArg(double, offset);
  m3ApiGetArg(double, size);
  m3ApiGetArg(double, data);
  const void *p = NULL;
  GL_BEGIN();
  if (size < 0 || offset < 0) { m3ApiTrap("a negative size"); }
  GL_MEM(data, size, p);
  gl.BufferSubData((GLenum) target, (GLintptr) offset, (GLsizeiptr) size, p);
  m3ApiSuccess();
}

GL_FN_GEN(VertexArray, VertexArrays)
GL_FN_V(BindVertexArray, A(0), ((GLuint) a0 ? (GLuint) a0 : gl_default_vao))
GL_FN_V(EnableVertexAttribArray, A(0), ((GLuint) a0))

NATIVE(gl_VertexAttribPointer) {
  m3ApiGetArg(double, index);
  m3ApiGetArg(double, size);
  m3ApiGetArg(double, type);
  m3ApiGetArg(double, normalized);
  m3ApiGetArg(double, stride);
  m3ApiGetArg(double, offset);
  GLint buffer = 0;
  GL_BEGIN();
  gl.GetIntegerv(GL_ARRAY_BUFFER_BINDING, &buffer);
  if (!buffer) { m3ApiTrap("vertexAttribPointer needs an array buffer"); }
  gl.VertexAttribPointer((GLuint) index, (GLint) size, (GLenum) type, (GLboolean) normalized, (GLsizei) stride, (const void*) (uintptr_t) offset);
  m3ApiSuccess();
}



/* Textures: textures and their pixels. */

GL_FN_GEN(Texture, Textures)
GL_FN_V(BindTexture, A(0) A(1), ((GLenum) a0, (GLuint) a1))
GL_FN_V(ActiveTexture, A(0), ((GLenum) a0))

NATIVE(gl_TexImage2D) {
  m3ApiGetArg(double, target);
  m3ApiGetArg(double, level);
  m3ApiGetArg(double, internal);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, border);
  m3ApiGetArg(double, format);
  m3ApiGetArg(double, type);
  m3ApiGetArg(double, pixels);
  const void *p = NULL;
  GL_BEGIN();
  if (w < 0 || h < 0) { m3ApiTrap("a negative size"); }
  if (pixels != 0) {
    uint64_t bytes = image_bytes((uint64_t) w, (uint64_t) h, (GLenum) format, (GLenum) type, 0);
    if (!bytes && w > 0 && h > 0) { m3ApiTrap("the format or the type of the pixels is not known"); }
    GL_MEM(pixels, bytes, p);
  }
  gl.TexImage2D((GLenum) target, (GLint) level, (GLint) internal, (GLsizei) w, (GLsizei) h, (GLint) border, (GLenum) format, (GLenum) type, p);
  m3ApiSuccess();
}

NATIVE(gl_TexSubImage2D) {
  m3ApiGetArg(double, target);
  m3ApiGetArg(double, level);
  m3ApiGetArg(double, x);
  m3ApiGetArg(double, y);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, format);
  m3ApiGetArg(double, type);
  m3ApiGetArg(double, pixels);
  const void *p = NULL;
  GL_BEGIN();
  if (w < 0 || h < 0) { m3ApiTrap("a negative size"); }
  {
    uint64_t bytes = image_bytes((uint64_t) w, (uint64_t) h, (GLenum) format, (GLenum) type, 0);
    if (!bytes && w > 0 && h > 0) { m3ApiTrap("the format or the type of the pixels is not known"); }
    GL_MEM(pixels, bytes, p);
  }
  gl.TexSubImage2D((GLenum) target, (GLint) level, (GLint) x, (GLint) y, (GLsizei) w, (GLsizei) h, (GLenum) format, (GLenum) type, p);
  m3ApiSuccess();
}

GL_FN_V(TexParameteri, A(0) A(1) A(2), ((GLenum) a0, (GLenum) a1, (GLint) a2))
NATIVE(gl_PixelStorei) {
  m3ApiGetArg(double, pname);
  m3ApiGetArg(double, param);
  GL_BEGIN();
  switch ((GLenum) pname) {
    case GL_UNPACK_ALIGNMENT: gl_store.unpack_align = (GLint) param; break;
    case GL_UNPACK_ROW_LENGTH: gl_store.unpack_row = (GLint) param; break;
    case GL_PACK_ALIGNMENT: gl_store.pack_align = (GLint) param; break;
    case GL_PACK_ROW_LENGTH: gl_store.pack_row = (GLint) param; break;
    default: break;
  }
  gl.PixelStorei((GLenum) pname, (GLint) param);
  m3ApiSuccess();
}

NATIVE(gl_ReadPixels) {
  m3ApiGetArg(double, x);
  m3ApiGetArg(double, y);
  m3ApiGetArg(double, w);
  m3ApiGetArg(double, h);
  m3ApiGetArg(double, format);
  m3ApiGetArg(double, type);
  m3ApiGetArg(double, pixels);
  uint8_t *p = NULL;
  GL_BEGIN();
  if (w < 0 || h < 0) { m3ApiTrap("a negative size"); }
  {
    uint64_t bytes = image_bytes((uint64_t) w, (uint64_t) h, (GLenum) format, (GLenum) type, 1);
    if (!bytes && w > 0 && h > 0) { m3ApiTrap("the format or the type of the pixels is not known"); }
    GL_MEM(pixels, bytes, p);
  }
  gl.ReadPixels((GLint) x, (GLint) y, (GLsizei) w, (GLsizei) h, (GLenum) format, (GLenum) type, p);
  m3ApiSuccess();
}



/* Frame buffers: frame buffers and render buffers. */

GL_FN_GEN(Framebuffer, Framebuffers)
GL_FN_V(BindFramebuffer, A(0) A(1), ((GLenum) a0, (GLuint) a1))
GL_FN_V(FramebufferTexture2D, A(0) A(1) A(2) A(3) A(4), ((GLenum) a0, (GLenum) a1, (GLenum) a2, (GLuint) a3, (GLint) a4))
GL_FN_R(CheckFramebufferStatus, GLenum, A(0), ((GLenum) a0))
GL_FN_GEN(Renderbuffer, Renderbuffers)
GL_FN_V(BindRenderbuffer, A(0) A(1), ((GLenum) a0, (GLuint) a1))
GL_FN_V(RenderbufferStorage, A(0) A(1) A(2) A(3), ((GLenum) a0, (GLenum) a1, (GLsizei) a2, (GLsizei) a3))
GL_FN_V(FramebufferRenderbuffer, A(0) A(1) A(2) A(3), ((GLenum) a0, (GLenum) a1, (GLenum) a2, (GLuint) a3))


/* Shaders: stages and programs. */

GL_FN_R(CreateShader, GLuint, A(0), ((GLenum) a0))

NATIVE(gl_ShaderSource) {
  m3ApiGetArg(double, shader);
  m3ApiGetArg(uint32_t, source);
  const GLchar *text;
  GL_BEGIN();
  GL_STR(source, text);
  {
    char *copy;
    const GLchar *given = desktop_shader(text, &copy);
    gl.ShaderSource((GLuint) shader, 1, &given, NULL);
    free(copy);
  }
  m3ApiSuccess();
}

GL_FN_V(CompileShader, A(0), ((GLuint) a0))

NATIVE(gl_GetShaderiv) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, shader);
  m3ApiGetArg(double, pname);
  GLint v = 0;
  GL_BEGIN();
  gl.GetShaderiv((GLuint) shader, (GLenum) pname, &v);
  m3ApiReturn((double) v);
}

/* The log is written to `buf` (room for `cap` bytes, NUL included); returns its length. */
NATIVE(gl_GetShaderInfoLog) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, shader);
  m3ApiGetArg(double, buf);
  m3ApiGetArg(double, cap);
  GLsizei n = 0;
  uint8_t *p = NULL;
  GL_BEGIN();
  if (cap < 1) { m3ApiReturn(0.0); }
  GL_MEM(buf, cap, p);
  gl.GetShaderInfoLog((GLuint) shader, (GLsizei) cap, &n, (GLchar*) p);
  m3ApiReturn((double) n);
}

GL_FN_V(DeleteShader, A(0), ((GLuint) a0))
GL_FN_R(CreateProgram, GLuint, , ())
GL_FN_V(AttachShader, A(0) A(1), ((GLuint) a0, (GLuint) a1))

NATIVE(gl_BindAttribLocation) {
  m3ApiGetArg(double, program);
  m3ApiGetArg(double, index);
  m3ApiGetArg(uint32_t, name);
  const char *text;
  GL_BEGIN();
  GL_STR(name, text);
  gl.BindAttribLocation((GLuint) program, (GLuint) index, text);
  m3ApiSuccess();
}

GL_FN_V(LinkProgram, A(0), ((GLuint) a0))

NATIVE(gl_GetProgramiv) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, program);
  m3ApiGetArg(double, pname);
  GLint v = 0;
  GL_BEGIN();
  gl.GetProgramiv((GLuint) program, (GLenum) pname, &v);
  m3ApiReturn((double) v);
}

NATIVE(gl_GetProgramInfoLog) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, program);
  m3ApiGetArg(double, buf);
  m3ApiGetArg(double, cap);
  GLsizei n = 0;
  uint8_t *p = NULL;
  GL_BEGIN();
  if (cap < 1) { m3ApiReturn(0.0); }
  GL_MEM(buf, cap, p);
  gl.GetProgramInfoLog((GLuint) program, (GLsizei) cap, &n, (GLchar*) p);
  m3ApiReturn((double) n);
}

GL_FN_V(DeleteProgram, A(0), ((GLuint) a0))
GL_FN_V(UseProgram, A(0), ((GLuint) a0))


/* Uniforms and attributes: where they are and what they hold. */

NATIVE(gl_GetUniformLocation) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, program);
  m3ApiGetArg(uint32_t, name);
  const char *text;
  GL_BEGIN();
  GL_STR(name, text);
  m3ApiReturn((double) gl.GetUniformLocation((GLuint) program, text));
}

NATIVE(gl_GetAttribLocation) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, program);
  m3ApiGetArg(uint32_t, name);
  const char *text;
  GL_BEGIN();
  GL_STR(name, text);
  m3ApiReturn((double) gl.GetAttribLocation((GLuint) program, text));
}

GL_FN_ACTIVE(GetActiveUniform)
GL_FN_ACTIVE(GetActiveAttrib)
GL_FN_V(Uniform1i, A(0) A(1), ((GLint) a0, (GLint) a1))
GL_FN_V(Uniform1f, A(0) A(1), ((GLint) a0, (GLfloat) a1))
GL_FN_V(Uniform2f, A(0) A(1) A(2), ((GLint) a0, (GLfloat) a1, (GLfloat) a2))
GL_FN_V(Uniform3f, A(0) A(1) A(2) A(3), ((GLint) a0, (GLfloat) a1, (GLfloat) a2, (GLfloat) a3))
GL_FN_V(Uniform4f, A(0) A(1) A(2) A(3) A(4), ((GLint) a0, (GLfloat) a1, (GLfloat) a2, (GLfloat) a3, (GLfloat) a4))

NATIVE(gl_Uniform4fv) {
  m3ApiGetArg(double, location);
  m3ApiGetArg(double, count);
  m3ApiGetArg(double, value);
  const GLfloat *p = NULL;
  GL_BEGIN();
  if (count < 0) { m3ApiTrap("a negative count"); }
  GL_MEM(value, (uint64_t) count * 16, p);
  gl.Uniform4fv((GLint) location, (GLsizei) count, p);
  m3ApiSuccess();
}

NATIVE(gl_UniformMatrix4fv) {
  m3ApiGetArg(double, location);
  m3ApiGetArg(double, count);
  m3ApiGetArg(double, transpose);
  m3ApiGetArg(double, value);
  const GLfloat *p = NULL;
  GL_BEGIN();
  if (count < 0) { m3ApiTrap("a negative count"); }
  GL_MEM(value, (uint64_t) count * 64, p);
  gl.UniformMatrix4fv((GLint) location, (GLsizei) count, (GLboolean) transpose, p);
  m3ApiSuccess();
}



/* Queries: errors and what the driver says. */

GL_FN_R(GetError, GLenum, , ())

NATIVE(gl_GetInteger) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, pname);
  GLint v[256] = { 0 };
  GL_BEGIN();
  gl.GetIntegerv((GLenum) pname, v);
  m3ApiReturn((double) v[0]);
}

/* A text of the driver (vendor, renderer, version, shading language) is written to `buf`; returns its length. */
NATIVE(gl_GetString) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, name);
  m3ApiGetArg(double, buf);
  m3ApiGetArg(double, cap);
  const char *text;
  uint8_t *p = NULL;
  size_t n;
  GL_BEGIN();
  text = (const char*) gl.GetString((GLenum) name);
  if (!text || cap < 1) { m3ApiReturn(0.0); }
  GL_MEM(buf, cap, p);
  n = strlen(text);
  if (n > (size_t) cap - 1) { n = (size_t) cap - 1; }
  memcpy(p, text, n);
  p[n] = 0;
  m3ApiReturn((double) n);
}



/* The table. */

static const Native opengl_natives[] = {
  { "gl_enable",                  "v(F)",         gl_Enable                  },
  { "gl_disable",                 "v(F)",         gl_Disable                 },
  { "gl_blendEquationSeparate",   "v(FF)",        gl_BlendEquationSeparate   },
  { "gl_blendFuncSeparate",       "v(FFFF)",      gl_BlendFuncSeparate       },
  { "gl_viewport",                "v(FFFF)",      gl_Viewport                },
  { "gl_scissor",                 "v(FFFF)",      gl_Scissor                 },
  { "gl_clearColor",              "v(FFFF)",      gl_ClearColor              },
  { "gl_clearDepthf",             "v(F)",         gl_ClearDepthf             },
  { "gl_clear",                   "v(F)",         gl_Clear                   },
  { "gl_depthFunc",               "v(F)",         gl_DepthFunc               },
  { "gl_depthMask",               "v(F)",         gl_DepthMask               },
  { "gl_colorMask",               "v(FFFF)",      gl_ColorMask               },
  { "gl_drawArrays",              "v(FFF)",       gl_DrawArrays              },
  { "gl_drawElements",            "v(FFFF)",      gl_DrawElements            },

  { "gl_genBuffer",               "F()",          gl_GenBuffer               },
  { "gl_deleteBuffer",            "v(F)",         gl_DeleteBuffer            },
  { "gl_bindBuffer",              "v(FF)",        gl_BindBuffer              },
  { "gl_bufferData",              "v(FFFF)",      gl_BufferData              },
  { "gl_bufferSubData",           "v(FFFF)",      gl_BufferSubData           },
  { "gl_genVertexArray",          "F()",          gl_GenVertexArray          },
  { "gl_deleteVertexArray",       "v(F)",         gl_DeleteVertexArray       },
  { "gl_bindVertexArray",         "v(F)",         gl_BindVertexArray         },
  { "gl_enableVertexAttribArray", "v(F)",         gl_EnableVertexAttribArray },
  { "gl_vertexAttribPointer",     "v(FFFFFF)",    gl_VertexAttribPointer     },

  { "gl_genTexture",              "F()",          gl_GenTexture              },
  { "gl_deleteTexture",           "v(F)",         gl_DeleteTexture           },
  { "gl_bindTexture",             "v(FF)",        gl_BindTexture             },
  { "gl_activeTexture",           "v(F)",         gl_ActiveTexture           },
  { "gl_texImage2D",              "v(FFFFFFFFF)", gl_TexImage2D              },
  { "gl_texSubImage2D",           "v(FFFFFFFFF)", gl_TexSubImage2D           },
  { "gl_texParameteri",           "v(FFF)",       gl_TexParameteri           },
  { "gl_pixelStorei",             "v(FF)",        gl_PixelStorei             },
  { "gl_readPixels",              "v(FFFFFFF)",   gl_ReadPixels              },

  { "gl_genFramebuffer",          "F()",          gl_GenFramebuffer          },
  { "gl_deleteFramebuffer",       "v(F)",         gl_DeleteFramebuffer       },
  { "gl_bindFramebuffer",         "v(FF)",        gl_BindFramebuffer         },
  { "gl_framebufferTexture2D",    "v(FFFFF)",     gl_FramebufferTexture2D    },
  { "gl_checkFramebufferStatus",  "F(F)",         gl_CheckFramebufferStatus  },
  { "gl_genRenderbuffer",         "F()",          gl_GenRenderbuffer         },
  { "gl_deleteRenderbuffer",      "v(F)",         gl_DeleteRenderbuffer      },
  { "gl_bindRenderbuffer",        "v(FF)",        gl_BindRenderbuffer        },
  { "gl_renderbufferStorage",     "v(FFFF)",      gl_RenderbufferStorage     },
  { "gl_framebufferRenderbuffer", "v(FFFF)",      gl_FramebufferRenderbuffer },

  { "gl_createShader",            "F(F)",         gl_CreateShader            },
  { "gl_shaderSource",            "v(Fi)",        gl_ShaderSource            },
  { "gl_compileShader",           "v(F)",         gl_CompileShader           },
  { "gl_getShaderiv",             "F(FF)",        gl_GetShaderiv             },
  { "gl_getShaderInfoLog",        "F(FFF)",       gl_GetShaderInfoLog        },
  { "gl_deleteShader",            "v(F)",         gl_DeleteShader            },
  { "gl_createProgram",           "F()",          gl_CreateProgram           },
  { "gl_attachShader",            "v(FF)",        gl_AttachShader            },
  { "gl_bindAttribLocation",      "v(FFi)",       gl_BindAttribLocation      },
  { "gl_linkProgram",             "v(F)",         gl_LinkProgram             },
  { "gl_getProgramiv",            "F(FF)",        gl_GetProgramiv            },
  { "gl_getProgramInfoLog",       "F(FFF)",       gl_GetProgramInfoLog       },
  { "gl_deleteProgram",           "v(F)",         gl_DeleteProgram           },
  { "gl_useProgram",              "v(F)",         gl_UseProgram              },

  { "gl_getUniformLocation",      "F(Fi)",        gl_GetUniformLocation      },
  { "gl_getAttribLocation",       "F(Fi)",        gl_GetAttribLocation       },
  { "gl_getActiveUniform",        "F(FFFFF)",     gl_GetActiveUniform        },
  { "gl_getActiveAttrib",         "F(FFFFF)",     gl_GetActiveAttrib         },
  { "gl_uniform1i",               "v(FF)",        gl_Uniform1i               },
  { "gl_uniform1f",               "v(FF)",        gl_Uniform1f               },
  { "gl_uniform2f",               "v(FFF)",       gl_Uniform2f               },
  { "gl_uniform3f",               "v(FFFF)",      gl_Uniform3f               },
  { "gl_uniform4f",               "v(FFFFF)",     gl_Uniform4f               },
  { "gl_uniform4fv",              "v(FFF)",       gl_Uniform4fv              },
  { "gl_uniformMatrix4fv",        "v(FFFF)",      gl_UniformMatrix4fv        },

  { "gl_getError",                "F()",          gl_GetError                },
  { "gl_getInteger",              "F(F)",         gl_GetInteger              },
  { "gl_getString",               "F(FFF)",       gl_GetString               },
};

static void desktop_opengl_link(IM3Module mod) {
  native_link(mod, opengl_natives, sizeof opengl_natives / sizeof *opengl_natives);
}
