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

/* The mixer: sokol_audio asks for stereo frames on a thread of its own, and every voice that plays adds to them. The sounds are
** float samples copied out of the linear memory; a voice reads one of them at its own speed. The thread and the natives share the
** state under one lock. The device is opened by the first native that needs it; without one the natives still work, and nothing is
** heard. */

#include <pthread.h>

#define AUDIO_VOICES 64
#define AUDIO_RAMP 0.004

typedef struct {
  float *data;
  int frames, channels;
  double rate;
} AudioClip;

typedef struct {
  int clip, loop, paused;
  uint32_t gen, serial;
  double pos, step;
  float vol, pan, gl, gr;
} AudioVoice;

static struct {
  int started, available, paused;
  int rate;
  float volume;
  AudioClip *clips;
  int clip_count, clip_cap;
  AudioVoice voices[AUDIO_VOICES];
  uint32_t serial;
  pthread_mutex_t lock;
} A = { .lock = PTHREAD_MUTEX_INITIALIZER, .volume = 1 };

static void voice_gains(const AudioVoice *v, float *l, float *r) {
  *l = v->vol * (v->pan > 0 ? 1 - v->pan : 1);
  *r = v->vol * (v->pan < 0 ? 1 + v->pan : 1);
}

static void mix_voice(AudioVoice *v, float *out, int count) {
  const AudioClip *c = &A.clips[v->clip - 1];
  float tl, tr, gl = v->gl, gr = v->gr, dl, dr;
  int i, ramp = (int) (AUDIO_RAMP * A.rate);
  voice_gains(v, &tl, &tr);
  if (ramp < 1) { ramp = 1; }
  dl = (tl - gl) / ramp;
  dr = (tr - gr) / ramp;
  for (i = 0; i < count; i++) {
    int at = (int) v->pos, next = at + 1;
    float t = (float) (v->pos - at), l, r;
    if (next >= c->frames) { next = v->loop ? 0 : at; }
    if (c->channels == 1) {
      l = r = c->data[at] + (c->data[next] - c->data[at]) * t;
    } else {
      l = c->data[at * 2] + (c->data[next * 2] - c->data[at * 2]) * t;
      r = c->data[at * 2 + 1] + (c->data[next * 2 + 1] - c->data[at * 2 + 1]) * t;
    }
    if (i < ramp) { gl += dl; gr += dr; } else { gl = tl; gr = tr; }
    out[i * 2] += l * gl;
    out[i * 2 + 1] += r * gr;
    v->pos += v->step;
    if (v->pos >= c->frames) {
      if (!v->loop) { v->clip = 0; break; }
      v->pos = fmod(v->pos, (double) c->frames);
    }
  }
  v->gl = gl;
  v->gr = gr;
}

static void audio_stream(float *buffer, int frames, int channels) {
  int i, n = frames * channels;
  memset(buffer, 0, sizeof(float) * (size_t) n);
  if (channels != 2) { return; }
  pthread_mutex_lock(&A.lock);
  if (!A.paused) {
    for (i = 0; i < AUDIO_VOICES; i++) {
      if (A.voices[i].clip && !A.voices[i].paused) { mix_voice(&A.voices[i], buffer, frames); }
    }
    for (i = 0; i < n; i++) {
      float s = buffer[i] * A.volume;
      buffer[i] = s < -1 ? -1 : s > 1 ? 1 : s;
    }
  }
  pthread_mutex_unlock(&A.lock);
}

/* Opens the device once. CHERRY_AUDIO=0 keeps it closed: a program plays silently, as on a machine with no sound. */
static void audio_start(void) {
  saudio_desc d = {0};
  if (A.started) { return; }
  A.started = 1;
  A.rate = 44100;
  if (getenv("CHERRY_AUDIO") && getenv("CHERRY_AUDIO")[0] == '0') { return; }
  d.sample_rate = 44100;
  d.num_channels = 2;
  d.buffer_frames = 1024;
  d.stream_cb = audio_stream;
  d.logger.func = slog_func;
  saudio_setup(&d);
  A.available = saudio_isvalid();
  if (A.available) { A.rate = saudio_sample_rate(); }
}

/* The voice a number names, or NULL once it ended or was taken by another sound. */
static AudioVoice* find_voice(double id) {
  uint32_t n = (uint32_t) id, slot;
  if (id < 1) { return NULL; }
  slot = (n - 1) % AUDIO_VOICES;
  if (!A.voices[slot].clip || A.voices[slot].gen != (n - 1) / AUDIO_VOICES) { return NULL; }
  return &A.voices[slot];
}

/* When every voice is busy a new sound takes the one that has played longest, of those that do not loop, or none (-1). */
static int oldest_voice(void) {
  int i, slot = -1;
  uint32_t age = 0;
  for (i = 0; i < AUDIO_VOICES; i++) {
    if (!A.voices[i].loop && A.serial - A.voices[i].serial >= age) { age = A.serial - A.voices[i].serial; slot = i; }
  }
  return slot;
}

static double clamp_pitch(double p) { return p < 0.01 ? 0.01 : p > 16 ? 16 : p; }

NATIVE(sound_load) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, samples);
  m3ApiGetArg(double, frames);
  m3ApiGetArg(double, channels);
  m3ApiGetArg(double, rate);
  size_t bytes;
  float *data;
  int i;
  ENTER();
  if (frames < 1 || (channels != 1 && channels != 2) || rate < 1) { m3ApiReturn(0.0); }
  bytes = (size_t) frames * (size_t) channels * sizeof(float);
  if (samples < 0 || (uint64_t) samples + bytes > rt.mem_size) { m3ApiTrap("a pointer is outside the memory"); }
  audio_start();
  data = malloc(bytes);
  if (!data) { m3ApiReturn(0.0); }
  memcpy(data, rt.mem + (uint32_t) samples, bytes);
  pthread_mutex_lock(&A.lock);
  for (i = 0; i < A.clip_count && A.clips[i].data; i++) {}
  if (i == A.clip_count) {
    if (A.clip_count == A.clip_cap) {
      int cap = A.clip_cap ? A.clip_cap * 2 : 16;
      AudioClip *grown = realloc(A.clips, sizeof(AudioClip) * (size_t) cap);
      if (!grown) { pthread_mutex_unlock(&A.lock); free(data); m3ApiReturn(0.0); }
      A.clips = grown;
      A.clip_cap = cap;
    }
    A.clip_count++;
  }
  A.clips[i].data = data;
  A.clips[i].frames = (int) frames;
  A.clips[i].channels = (int) channels;
  A.clips[i].rate = rate;
  pthread_mutex_unlock(&A.lock);
  m3ApiReturn((double) (i + 1));
}

NATIVE(sound_free) {
  m3ApiGetArg(double, id);
  int i, c = (int) id;
  float *data = NULL;
  ENTER();
  pthread_mutex_lock(&A.lock);
  if (c >= 1 && c <= A.clip_count && A.clips[c - 1].data) {
    for (i = 0; i < AUDIO_VOICES; i++) { if (A.voices[i].clip == c) { A.voices[i].clip = 0; } }
    data = A.clips[c - 1].data;
    A.clips[c - 1].data = NULL;
  }
  pthread_mutex_unlock(&A.lock);
  free(data);
  m3ApiSuccess();
}

NATIVE(sound_play) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, id);
  m3ApiGetArg(double, volume);
  m3ApiGetArg(double, pan);
  m3ApiGetArg(double, pitch);
  m3ApiGetArg(uint32_t, loop);
  int i, c = (int) id, slot = -1;
  AudioVoice *v;
  double result;
  ENTER();
  pthread_mutex_lock(&A.lock);
  if (c < 1 || c > A.clip_count || !A.clips[c - 1].data) { pthread_mutex_unlock(&A.lock); m3ApiReturn(0.0); }
  for (i = 0; i < AUDIO_VOICES && slot < 0; i++) { if (!A.voices[i].clip) { slot = i; } }
  if (slot < 0) { slot = oldest_voice(); }
  if (slot < 0) { pthread_mutex_unlock(&A.lock); m3ApiReturn(0.0); }
  v = &A.voices[slot];
  v->gen = (v->gen + 1) % (1u << 24);
  v->serial = ++A.serial;
  v->clip = c;
  v->loop = loop ? 1 : 0;
  v->paused = 0;
  v->pos = 0;
  v->vol = volume < 0 ? 0 : (float) volume;
  v->pan = pan < -1 ? -1 : pan > 1 ? 1 : (float) pan;
  v->step = clamp_pitch(pitch) * A.clips[c - 1].rate / A.rate;
  voice_gains(v, &v->gl, &v->gr);
  result = (double) v->gen * AUDIO_VOICES + slot + 1;
  pthread_mutex_unlock(&A.lock);
  m3ApiReturn(result);
}

NATIVE(voice_isPlaying) {
  m3ApiReturnType(uint32_t);
  m3ApiGetArg(double, id);
  uint32_t on;
  ENTER();
  pthread_mutex_lock(&A.lock);
  on = find_voice(id) ? 1u : 0u;
  pthread_mutex_unlock(&A.lock);
  m3ApiReturn(on);
}

NATIVE(voice_position) {
  m3ApiReturnType(double);
  m3ApiGetArg(double, id);
  AudioVoice *v;
  double at = 0;
  ENTER();
  pthread_mutex_lock(&A.lock);
  if ((v = find_voice(id))) { at = v->pos / A.clips[v->clip - 1].rate; }
  pthread_mutex_unlock(&A.lock);
  m3ApiReturn(at);
}

/* The setters of a voice: a number that names it, a value, and nothing when it no longer plays. */
#define VOICE_SET(NAME, TYPE, STMT) \
  NATIVE(NAME) { \
    m3ApiGetArg(double, id); \
    m3ApiGetArg(TYPE, value); \
    AudioVoice *v; \
    ENTER(); \
    pthread_mutex_lock(&A.lock); \
    if ((v = find_voice(id))) { STMT; } \
    pthread_mutex_unlock(&A.lock); \
    m3ApiSuccess(); \
  }

VOICE_SET(voice_setVolume, double,   v->vol = value < 0 ? 0 : (float) value)
VOICE_SET(voice_setPan,    double,   v->pan = value < -1 ? -1 : value > 1 ? 1 : (float) value)
VOICE_SET(voice_setPitch,  double,   v->step = clamp_pitch(value) * A.clips[v->clip - 1].rate / A.rate)
VOICE_SET(voice_setPaused, uint32_t, v->paused = value ? 1 : 0)

NATIVE(voice_stop) {
  m3ApiGetArg(double, id);
  AudioVoice *v;
  ENTER();
  pthread_mutex_lock(&A.lock);
  if ((v = find_voice(id))) { v->clip = 0; }
  pthread_mutex_unlock(&A.lock);
  m3ApiSuccess();
}

NATIVE(audio_isAvailable) {
  m3ApiReturnType(uint32_t);
  ENTER();
  audio_start();
  m3ApiReturn(A.available ? 1u : 0u);
}

NATIVE(audio_rate) {
  m3ApiReturnType(double);
  ENTER();
  audio_start();
  m3ApiReturn((double) A.rate);
}

NATIVE(audio_setVolume) {
  m3ApiGetArg(double, volume);
  ENTER();
  pthread_mutex_lock(&A.lock);
  A.volume = volume < 0 ? 0 : (float) volume;
  pthread_mutex_unlock(&A.lock);
  m3ApiSuccess();
}

NATIVE(audio_setPaused) {
  m3ApiGetArg(uint32_t, on);
  ENTER();
  pthread_mutex_lock(&A.lock);
  A.paused = on ? 1 : 0;
  pthread_mutex_unlock(&A.lock);
  m3ApiSuccess();
}

NATIVE(audio_voiceCount) {
  m3ApiReturnType(double);
  int i, n = 0;
  ENTER();
  pthread_mutex_lock(&A.lock);
  for (i = 0; i < AUDIO_VOICES; i++) { if (A.voices[i].clip) { n++; } }
  pthread_mutex_unlock(&A.lock);
  m3ApiReturn((double) n);
}

NATIVE(audio_stopAll) {
  int i;
  ENTER();
  pthread_mutex_lock(&A.lock);
  for (i = 0; i < AUDIO_VOICES; i++) { A.voices[i].clip = 0; }
  pthread_mutex_unlock(&A.lock);
  m3ApiSuccess();
}

static const Native audio_natives[] = {
  { "sound_load",        "F(FFFF)",  sound_load        },
  { "sound_free",        "v(F)",     sound_free        },
  { "sound_play",        "F(FFFFi)", sound_play        },
  { "voice_isPlaying",   "i(F)",     voice_isPlaying   },
  { "voice_position",    "F(F)",     voice_position    },
  { "voice_setVolume",   "v(FF)",    voice_setVolume   },
  { "voice_setPan",      "v(FF)",    voice_setPan      },
  { "voice_setPitch",    "v(FF)",    voice_setPitch    },
  { "voice_setPaused",   "v(Fi)",    voice_setPaused   },
  { "voice_stop",        "v(F)",     voice_stop        },
  { "audio_isAvailable", "i()",      audio_isAvailable },
  { "audio_rate",        "F()",      audio_rate        },
  { "audio_setVolume",   "v(F)",     audio_setVolume   },
  { "audio_setPaused",   "v(i)",     audio_setPaused   },
  { "audio_voiceCount",  "F()",      audio_voiceCount  },
  { "audio_stopAll",     "v()",      audio_stopAll     },
};

static void desktop_audio_link(IM3Module mod) {
  native_link(mod, audio_natives, sizeof audio_natives / sizeof *audio_natives);
}
