#ifndef CHERRY_TARGET_H
#define CHERRY_TARGET_H

#include <stddef.h>

typedef struct Cherry_TargetCallback {
  const char *method;
} Cherry_TargetCallback;

typedef struct Cherry_Target {
  const char *base_class;
  const char *dispatcher_export;
  const Cherry_TargetCallback *callbacks;
  size_t callback_count;
} Cherry_Target;

#endif
