#ifndef DESKTOP_TARGET_H
#define DESKTOP_TARGET_H

#include "../../cherry_target.h"

enum desktop_Callback {
  DESKTOP_CALLBACK_INIT,
  DESKTOP_CALLBACK_FRAME,
  DESKTOP_CALLBACK_EVENT,
  DESKTOP_CALLBACK_CLOSE,
  DESKTOP_CALLBACK_COUNT
};

extern const Cherry_Target desktop_target;

#endif
