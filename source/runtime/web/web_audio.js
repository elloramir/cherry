  /* The mixer is the browser's: a sound is an AudioBuffer, a voice a source node through its gain and pan to the master gain. The
  ** numbers of the voices are the desktop's (the slot and how many times it was taken), so a program sees the same thing. The context
  ** is made by the first native that needs it, and the browser lets it play from the first key or click on. */

  const AUDIO_VOICES = 64;

  const mixer = {
    ctx: null, master: null, started: false, paused: false, volume: 1,
    sounds: [null], voices: [], serial: 0,
  };

  for (let i = 0; i < AUDIO_VOICES; i++) { mixer.voices.push({ sound: 0, gen: 0, serial: 0, node: null, gain: null, panner: null }); }

  function audioStart() {
    if (mixer.started) { return; }
    mixer.started = true;
    const Context = window.AudioContext || window.webkitAudioContext;
    if (!Context) { return; }
    try { mixer.ctx = new Context(); } catch (e) { return; }
    mixer.master = mixer.ctx.createGain();
    mixer.master.connect(mixer.ctx.destination);
    const wake = () => { if (!mixer.paused && mixer.ctx.state === "suspended") { mixer.ctx.resume(); } };
    for (const name of ["pointerdown", "keydown", "touchstart"]) { window.addEventListener(name, wake, true); }
  }

  function findVoice(id) {
    if (id < 1) { return null; }
    const slot = (id - 1) % AUDIO_VOICES, v = mixer.voices[slot];
    return v.sound && v.gen === Math.floor((id - 1) / AUDIO_VOICES) ? v : null;
  }

  /* Seconds into the sound, from where the source last started and how fast it went since. */
  function voicePosition(v) {
    if (!mixer.ctx || v.paused) { return v.offset; }
    const s = mixer.sounds[v.sound], length = s.frames / s.rate;
    let at = v.offset + (mixer.ctx.currentTime - v.startedAt) * v.pitch;
    if (v.loop) { at %= length; }
    return Math.min(at, length);
  }

  function voiceSilence(v) {
    if (v.node) { v.node.onended = null; try { v.node.stop(); } catch (e) { /* not started */ } v.node.disconnect(); }
    v.node = null;
  }

  function voiceEnd(v) {
    voiceSilence(v);
    if (v.gain) { v.gain.disconnect(); v.panner.disconnect(); }
    v.gain = v.panner = null;
    v.sound = 0;
  }

  /* Starts a source for the voice at its offset; the gain and the pan stay. */
  function voiceSource(v) {
    const s = mixer.sounds[v.sound];
    if (!mixer.ctx || !s.buffer) { return; }
    const node = mixer.ctx.createBufferSource();
    node.buffer = s.buffer;
    node.loop = v.loop;
    node.playbackRate.value = v.pitch;
    node.connect(v.gain);
    node.onended = () => { if (v.node === node) { voiceEnd(v); } };
    node.start(0, Math.min(v.offset, s.buffer.duration));
    v.node = node;
    v.startedAt = mixer.ctx.currentTime;
  }

  function oldestVoice() {
    let slot = -1, age = -1;
    mixer.voices.forEach((v, i) => { if (!v.loop && mixer.serial - v.serial > age) { age = mixer.serial - v.serial; slot = i; } });
    return slot;
  }

  const clampPitch = (p) => Math.max(0.01, Math.min(16, p));
  const clampPan = (p) => Math.max(-1, Math.min(1, p));

  const audioNatives = {
    sound_load(samples, frames, channels, rate) {
      if (frames < 1 || (channels !== 1 && channels !== 2) || rate < 1) { return 0; }
      audioStart();
      const data = f32(samples >>> 0, frames * channels);
      let buffer = null;
      if (mixer.ctx) {
        buffer = mixer.ctx.createBuffer(channels, frames, rate);
        for (let c = 0; c < channels; c++) {
          const out = buffer.getChannelData(c);
          for (let i = 0; i < frames; i++) { out[i] = data[i * channels + c]; }
        }
      }
      let id = mixer.sounds.indexOf(null, 1);
      if (id < 0) { id = mixer.sounds.length; mixer.sounds.push(null); }
      mixer.sounds[id] = { buffer, frames, rate };
      return id;
    },
    sound_free(id) {
      if (!mixer.sounds[id] || id < 1) { return; }
      for (const v of mixer.voices) { if (v.sound === id) { voiceEnd(v); } }
      mixer.sounds[id] = null;
    },
    sound_play(id, volume, pan, pitch, loop) {
      if (id < 1 || !mixer.sounds[id]) { return 0; }
      let slot = mixer.voices.findIndex((v) => !v.sound);
      if (slot < 0) { slot = oldestVoice(); }
      if (slot < 0) { return 0; }
      const v = mixer.voices[slot];
      if (v.sound) { voiceEnd(v); }
      v.gen = (v.gen + 1) % 16777216;
      v.serial = ++mixer.serial;
      v.sound = id;
      v.loop = !!loop;
      v.paused = false;
      v.offset = 0;
      v.pitch = clampPitch(pitch);
      if (mixer.ctx) {
        v.gain = mixer.ctx.createGain();
        v.gain.gain.value = Math.max(0, volume);
        v.panner = mixer.ctx.createStereoPanner();
        v.panner.pan.value = clampPan(pan);
        v.gain.connect(v.panner);
        v.panner.connect(mixer.master);
        voiceSource(v);
      }
      return v.gen * AUDIO_VOICES + slot + 1;
    },
    voice_isPlaying: (id) => (findVoice(id) ? 1 : 0),
    voice_position(id) { const v = findVoice(id); return v ? voicePosition(v) : 0; },
    voice_setVolume(id, volume) {
      const v = findVoice(id);
      if (v && v.gain) { v.gain.gain.setTargetAtTime(Math.max(0, volume), mixer.ctx.currentTime, 0.0015); }
    },
    voice_setPan(id, pan) {
      const v = findVoice(id);
      if (v && v.panner) { v.panner.pan.setTargetAtTime(clampPan(pan), mixer.ctx.currentTime, 0.0015); }
    },
    voice_setPitch(id, pitch) {
      const v = findVoice(id);
      if (!v) { return; }
      v.offset = voicePosition(v);
      v.pitch = clampPitch(pitch);
      if (v.node) { v.startedAt = mixer.ctx.currentTime; v.node.playbackRate.value = v.pitch; }
    },
    voice_setPaused(id, on) {
      const v = findVoice(id);
      if (!v || v.paused === !!on) { return; }
      if (on) { v.offset = voicePosition(v); v.paused = true; voiceSilence(v); } else { v.paused = false; voiceSource(v); }
    },
    voice_stop(id) { const v = findVoice(id); if (v) { voiceEnd(v); } },
    audio_isAvailable() { audioStart(); return mixer.ctx ? 1 : 0; },
    audio_rate() { audioStart(); return mixer.ctx ? mixer.ctx.sampleRate : 44100; },
    audio_setVolume(volume) {
      mixer.volume = Math.max(0, volume);
      if (mixer.master) { mixer.master.gain.setTargetAtTime(mixer.volume, mixer.ctx.currentTime, 0.0015); }
    },
    audio_setPaused(on) {
      mixer.paused = !!on;
      if (!mixer.ctx) { return; }
      if (mixer.paused) { mixer.ctx.suspend(); } else { mixer.ctx.resume(); }
    },
    audio_voiceCount: () => mixer.voices.filter((v) => v.sound).length,
    audio_stopAll() { for (const v of mixer.voices) { if (v.sound) { voiceEnd(v); } } },
  };
