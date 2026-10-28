/*
** Single translation unit for the vendored sokol libraries.
** The graphics backend is always OpenGL ES 3 (EGL on the desktop), so a shader is written once, in GLSL ES 3.00, for every target.
*/

#define SOKOL_GLES3

#define SOKOL_IMPL

#include "sokol_log.h"
#include "sokol_app.h"
#include "sokol_audio.h"
