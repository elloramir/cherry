/*
** Single translation unit for the vendored sokol libraries.
** Targets OpenGL ES where the platform supports it (see SOKOL_* defines).
*/

/* Desktop uses desktop GL via GLX; other targets select SOKOL_GLES3. */
#ifndef SOKOL_GLCORE
#ifndef SOKOL_GLES3
#define SOKOL_GLCORE
#endif
#endif

#define SOKOL_IMPL

#include "sokol_log.h"
#include "sokol_app.h"
#include "sokol_gfx.h"
#include "sokol_glue.h"
#include "sokol_gl.h"
#include "sokol_time.h"
