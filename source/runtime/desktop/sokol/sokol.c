/*
** Single translation unit for the vendored sokol libraries.
** Programs speak OpenGL ES 3 and write their shaders in GLSL ES 3.00, once, for every target. On Linux that is what the driver runs
** (EGL); Windows and macOS have no OpenGL ES, so there the window gets a desktop OpenGL core context (3.3 on Windows through WGL,
** 4.1 on macOS through NSOpenGL) and desktop_opengl.c makes up the difference: the version line of a shader, the vertex array that
** core contexts need bound, the few functions that are named otherwise.
*/

#if defined(_WIN32) || defined(__APPLE__)
  #define SOKOL_GLCORE
#else
  #define SOKOL_GLES3
#endif

/* On macOS the implementation is Objective-C (AppKit), whose headers bring names the compiler uses for its own things (Method, check):
** build.sh compiles this file alone, as Objective-C, with CHERRY_SOKOL_IMPL, and the program sees only the declarations. */
#if !defined(__APPLE__) || defined(CHERRY_SOKOL_IMPL)
  #define SOKOL_IMPL
#endif

#include "sokol_log.h"
#include "sokol_app.h"
#include "sokol_audio.h"

/* The types and constants of OpenGL that the natives use: sokol_app brings the headers on Linux (GLES3) and macOS (gl3.h); on Windows
** it loads WGL by hand, so they come from the GL headers of MinGW. */
#if defined(_WIN32)
  #include <GL/gl.h>
  #include <GL/glext.h>
  #include <GL/wglext.h>
#endif
#if defined(__APPLE__) && !defined(CHERRY_SOKOL_IMPL)
  #define GL_SILENCE_DEPRECATION
  #include <OpenGL/gl3.h>
  #include <OpenGL/OpenGL.h>
  #include <dlfcn.h>
#endif
