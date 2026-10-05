#include "desktop_target.h"

static const Cherry_TargetCallback desktop_callbacks[DESKTOP_CALLBACK_COUNT] = {
  [DESKTOP_CALLBACK_INIT] = { "onInit" },
  [DESKTOP_CALLBACK_FRAME] = { "onFrame" },
  [DESKTOP_CALLBACK_EVENT] = { "onEvent" },
  [DESKTOP_CALLBACK_CLOSE] = { "onClose" }
};

const Cherry_Target desktop_target = {
  .base_class = "Window",
  .dispatcher_export = "__cherry_dispatch_callback",
  .callbacks = desktop_callbacks,
  .callback_count = sizeof(desktop_callbacks) / sizeof(*desktop_callbacks)
};
