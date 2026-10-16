  /* The window is the canvas: the page around it, input, the frame loop and the window natives. */

  const CALLBACK = { INIT: 0, FRAME: 1, EVENT: 2, CLOSE: 3, RESIZE: 4, FOCUS: 5, CLOSE_REQUEST: 6, DROP: 7 };

  const ui = {
    canvas: null, status: null, bar: null, fill: null, message: null,
    init() {
      this.canvas = document.getElementById("cherry-canvas");
      this.status = document.getElementById("cherry-status");
      this.bar = document.getElementById("cherry-bar");
      this.fill = document.getElementById("cherry-fill");
      this.message = document.getElementById("cherry-message");
    },
    loading(text, fraction) {
      if (this.status) { this.status.hidden = false; this.status.firstElementChild.textContent = text; }
      if (this.bar) { this.bar.hidden = fraction === undefined; }
      if (this.fill && fraction !== undefined) { this.fill.style.width = Math.round(Math.max(0, Math.min(1, fraction)) * 100) + "%"; }
    },
    ready() { if (this.status) { this.status.hidden = true; } },
    /* A message over the canvas, when the program ended or failed. */
    say(text, failed) {
      if (!this.message) { return; }
      this.message.textContent = text;
      this.message.hidden = false;
      this.message.className = failed ? "failed" : "";
    },
  };

  const win = {
    used: false, ready: false, failed: false, stopped: false,
    title: "cherry", width: 960, height: 540,
    keys: new Uint8Array(512), keysPressed: new Uint8Array(512), keysReleased: new Uint8Array(512),
    mouse: new Uint8Array(8), mousePressed: new Uint8Array(8), mouseReleased: new Uint8Array(8),
    mx: 0, my: 0, wx: 0, wy: 0, mdx: 0, mdy: 0,
    chars: [], events: 0,
    focused: true, minimized: false, vsync: true, targetFps: 0, cancelClose: false,
    hidden: false, cursor: 0, locked: false, wantLock: null, wantFullscreen: false,
    started: 0, fps: 0, fpsSince: 0, fpsFrames: 0,
    frameStart: 0, delta: 0, frameEnd: 0, lastCb: 0, lastIdle: 0, lastEvents: 0, frames: 0,
    clipboard: "", dropped: [],
    quitRequested: false, depth: 0, raf: 0, dpr: 1,
  };

  let instance = null, dispatch = null;

  /* Calls a callback of the program. It returns 1 when it ended with an exception, which it already printed. */
  function callback(which) {
    if (!dispatch || !win.used || win.failed || win.stopped) { return; }
    let status = 0;
    win.depth++;
    try { status = dispatch(which); } catch (e) { win.depth--; fail(e); return; }
    win.depth--;
    if (status) { fail(null); return; }
    if (win.depth === 0) { processQuit(); }
  }

  let lastError = "";

  function fail(error) {
    win.failed = true;
    cancelAnimationFrame(win.raf);
    const text = lastError || (error && error.message) || "uncaught exception";
    console.error("cherry: the program stopped:", error || text);
    ui.say(text, true);
  }

  function processQuit() {
    if (!win.quitRequested) { return; }
    win.quitRequested = false;
    win.cancelClose = false;
    win.events++;
    callback(CALLBACK.EVENT);
    callback(CALLBACK.CLOSE_REQUEST);
    if (win.cancelClose || win.failed) { return; }
    shutdown("closed");
  }

  function shutdown(why) {
    if (win.stopped) { return; }
    callback(CALLBACK.CLOSE);
    win.stopped = true;
    cancelAnimationFrame(win.raf);
    fs.flush();
    if (document.fullscreenElement) { document.exitFullscreen().catch(() => {}); }
    ui.say(why === "closed" ? "The program closed. Reload the page to run it again." : why, false);
  }

  /* Key codes as Keyboard has them, in the layout of the desktop runtime. */
  const KEYS = {
    Escape: 27, Enter: 13, Tab: 9, Backspace: 8, Insert: 45, Delete: 46, ArrowRight: 39, ArrowLeft: 37, ArrowDown: 40, ArrowUp: 38,
    PageUp: 33, PageDown: 34, Home: 36, End: 35, CapsLock: 20, ScrollLock: 145, NumLock: 144, Pause: 19,
    NumpadDecimal: 110, NumpadDivide: 111, NumpadMultiply: 106, NumpadSubtract: 109, NumpadAdd: 107, NumpadEnter: 13,
    ShiftLeft: 16, ShiftRight: 16, ControlLeft: 17, ControlRight: 17, AltLeft: 18, AltRight: 18, MetaLeft: 91, MetaRight: 92,
    Space: 32, Quote: 39, Comma: 44, Minus: 45, Period: 46, Slash: 47, Semicolon: 59, Equal: 61,
    BracketLeft: 91, Backslash: 92, BracketRight: 93, Backquote: 96,
  };
  for (let i = 0; i < 26; i++) { KEYS["Key" + String.fromCharCode(65 + i)] = 65 + i; }
  for (let i = 0; i < 10; i++) { KEYS["Digit" + i] = 48 + i; KEYS["Numpad" + i] = 96 + i; }
  for (let i = 1; i <= 12; i++) { KEYS["F" + i] = 111 + i; }

  const CURSORS = ["default", "default", "text", "crosshair", "pointer", "ew-resize", "ns-resize", "nwse-resize", "nesw-resize", "move", "not-allowed"];

  function perfNow() { return performance.now(); }

  function canvasSize() {
    const rect = ui.canvas.getBoundingClientRect();
    win.dpr = window.devicePixelRatio || 1;
    return [Math.max(1, Math.round(rect.width * win.dpr)), Math.max(1, Math.round(rect.height * win.dpr))];
  }

  /* The canvas has as many pixels as the page shows it with. */
  function fitCanvas() {
    const [w, h] = canvasSize();
    if (w === ui.canvas.width && h === ui.canvas.height) { return false; }
    ui.canvas.width = w;
    ui.canvas.height = h;
    return true;
  }

  function toCanvas(e) {
    const rect = ui.canvas.getBoundingClientRect();
    win.mx = (e.clientX - rect.left) * ui.canvas.width / Math.max(1, rect.width);
    win.my = (e.clientY - rect.top) * ui.canvas.height / Math.max(1, rect.height);
  }

  /* Tells the program that an event was handled. */
  function event() {
    win.events++;
    callback(CALLBACK.EVENT);
  }

  /* What the browser only allows in a gesture (fullscreen, pointer lock) is done at the next one. */
  function gesture() {
    if (win.wantFullscreen) {
      win.wantFullscreen = false;
      if (document.fullscreenElement) { document.exitFullscreen().catch(() => {}); }
      else if (ui.canvas.requestFullscreen) { ui.canvas.requestFullscreen().catch(() => {}); }
    }
    if (win.wantLock !== null) {
      const want = win.wantLock;
      win.wantLock = null;
      if (want && document.pointerLockElement !== ui.canvas) { ui.canvas.requestPointerLock(); }
      else if (!want && document.pointerLockElement) { document.exitPointerLock(); }
    }
  }

  function addInput() {
    const canvas = ui.canvas;
    const MOUSE_BUTTON = [0, 2, 1];

    window.addEventListener("keydown", (e) => {
      if (!win.ready) { return; }
      const code = KEYS[e.code];
      if (code !== undefined) {
        win.keys[code & 511] = 1;
        if (!e.repeat) { win.keysPressed[code & 511] = 1; }
      }
      if (e.key && !e.ctrlKey && !e.metaKey) {
        const chars = Array.from(e.key);
        if (chars.length === 1) {
          const c = chars[0].codePointAt(0);
          if (c >= 32 && c !== 127 && win.chars.length < 64) { win.chars.push(c); }
        }
      }
      if ((e.ctrlKey || e.metaKey) && e.code === "KeyV" && navigator.clipboard && navigator.clipboard.readText) {
        navigator.clipboard.readText().then((t) => { win.clipboard = t; }, () => {});
      }
      gesture();
      event();
      const browser = e.ctrlKey || e.metaKey || e.code === "F5" || e.code === "F11" || e.code === "F12";
      if (!browser && (code !== undefined || e.key === "Tab")) { e.preventDefault(); }
    });

    window.addEventListener("keyup", (e) => {
      if (!win.ready) { return; }
      const code = KEYS[e.code];
      if (code !== undefined) {
        win.keys[code & 511] = 0;
        win.keysReleased[code & 511] = 1;
      }
      gesture();
      event();
    });

    window.addEventListener("paste", (e) => {
      if (e.clipboardData) { win.clipboard = e.clipboardData.getData("text") || win.clipboard; }
    });

    canvas.addEventListener("pointerdown", (e) => {
      if (!win.ready) { return; }
      const b = e.pointerType === "mouse" ? (MOUSE_BUTTON[e.button] !== undefined ? MOUSE_BUTTON[e.button] : 0) : 0;
      try { canvas.setPointerCapture(e.pointerId); } catch (err) { /* not capturable */ }
      toCanvas(e);
      win.mouse[b] = 1;
      win.mousePressed[b] = 1;
      canvas.focus();
      gesture();
      event();
      e.preventDefault();
    });

    const release = (e) => {
      if (!win.ready) { return; }
      const b = e.pointerType === "mouse" ? (MOUSE_BUTTON[e.button] !== undefined ? MOUSE_BUTTON[e.button] : 0) : 0;
      toCanvas(e);
      win.mouse[b] = 0;
      win.mouseReleased[b] = 1;
      gesture();
      event();
    };
    canvas.addEventListener("pointerup", release);
    canvas.addEventListener("pointercancel", release);

    canvas.addEventListener("pointermove", (e) => {
      if (!win.ready) { return; }
      const before = [win.mx, win.my];
      toCanvas(e);
      if (win.locked || e.pointerType === "mouse") {
        win.mdx += (e.movementX || 0) * win.dpr;
        win.mdy += (e.movementY || 0) * win.dpr;
      } else {
        win.mdx += win.mx - before[0];
        win.mdy += win.my - before[1];
      }
      event();
    });

    canvas.addEventListener("wheel", (e) => {
      if (!win.ready) { return; }
      const k = e.deltaMode === 1 ? 1 / 3 : e.deltaMode === 2 ? 1 : 1 / 100;
      win.wx -= e.deltaX * k;
      win.wy -= e.deltaY * k;
      event();
      e.preventDefault();
    }, { passive: false });

    canvas.addEventListener("contextmenu", (e) => e.preventDefault());

    document.addEventListener("pointerlockchange", () => { win.locked = document.pointerLockElement === canvas; });

    window.addEventListener("focus", () => { win.focused = true; focusChanged(); });
    window.addEventListener("blur", () => {
      win.focused = false;
      /* What is held when the window loses the keyboard is released. */
      for (let i = 0; i < 512; i++) { if (win.keys[i]) { win.keys[i] = 0; win.keysReleased[i] = 1; } }
      for (let i = 0; i < 8; i++) { if (win.mouse[i]) { win.mouse[i] = 0; win.mouseReleased[i] = 1; } }
      focusChanged();
    });
    document.addEventListener("visibilitychange", () => {
      win.minimized = document.hidden;
      win.frameStart = 0;
      focusChanged();
      if (document.hidden) { fs.flush(); }
    });

    window.addEventListener("beforeunload", (e) => {
      if (!win.ready || win.stopped || win.failed) { return; }
      win.cancelClose = false;
      win.events++;
      callback(CALLBACK.EVENT);
      callback(CALLBACK.CLOSE_REQUEST);
      if (win.cancelClose) { e.preventDefault(); e.returnValue = ""; }
    });
    window.addEventListener("pagehide", () => { if (win.ready && !win.stopped) { shutdown("closed"); } fs.flush(); });

    window.addEventListener("dragover", (e) => { e.preventDefault(); });
    window.addEventListener("drop", (e) => {
      e.preventDefault();
      if (!win.ready || !e.dataTransfer || !e.dataTransfer.files.length) { return; }
      const files = Array.from(e.dataTransfer.files).slice(0, 16);
      Promise.all(files.map((f) => f.arrayBuffer().then((buffer) => [f.name, new Uint8Array(buffer)]))).then((list) => {
        fs.mkdirp("/dropped");
        win.dropped = list.map(([name, bytes]) => {
          const path = "/dropped/" + name.replace(/[\/\\]/g, "_");
          fs.put(path, bytes);
          return path;
        });
        win.events++;
        callback(CALLBACK.EVENT);
        callback(CALLBACK.DROP);
      });
    });
  }

  function focusChanged() {
    if (!win.ready) { return; }
    win.events++;
    callback(CALLBACK.EVENT);
    callback(CALLBACK.FOCUS);
  }

  function resized() {
    if (!fitCanvas()) { return; }
    win.events++;
    callback(CALLBACK.EVENT);
    callback(CALLBACK.RESIZE);
  }

  function runFrame() {
    win.raf = requestAnimationFrame(runFrame);
    if (!win.ready || win.failed || win.stopped) { return; }
    const start = perfNow();
    if (win.targetFps > 0 && win.frameEnd > 0 && start - win.frameStart < 1000 / win.targetFps - 1) { return; }
    resized();
    if (win.failed || win.stopped) { return; }
    win.delta = win.frameStart > 0 ? (start - win.frameStart) / 1000 : 0;
    win.frameStart = start;
    callback(CALLBACK.FRAME);
    win.wx = 0; win.wy = 0; win.mdx = 0; win.mdy = 0;
    win.keysPressed.fill(0);
    win.keysReleased.fill(0);
    win.mousePressed.fill(0);
    win.mouseReleased.fill(0);
    win.lastCb = perfNow() - start;
    win.lastIdle = win.frameEnd > 0 ? start - win.frameEnd : 0;
    win.lastEvents = win.events;
    win.events = 0;
    win.frames++;
    win.fpsFrames++;
    if (start - win.fpsSince >= 500) {
      win.fps = win.fpsFrames * 1000 / (start - win.fpsSince);
      win.fpsSince = start;
      win.fpsFrames = 0;
    }
    win.frameEnd = perfNow();
  }

  /* Runs once main returned with the window open. */
  function startWindow() {
    const canvas = ui.canvas;
    canvas.hidden = false;
    fitCanvas();
    addInput();
    window.addEventListener("resize", () => { if (win.ready && !win.stopped) { resized(); } });
    document.title = win.title;
    win.ready = true;
    win.started = perfNow();
    win.fpsSince = win.started;
    win.focused = document.hasFocus();
    canvas.focus();
    ui.ready();
    callback(CALLBACK.INIT);
    if (!win.failed && !win.stopped) { win.raf = requestAnimationFrame(runFrame); }
  }

  function requireReady() {
    if (!win.ready) { throw new Error("the window is not ready: use it from the init event on"); }
  }

  function requireWindow() {
    if (!win.used) { throw new Error("the window is not open yet"); }
  }

  const windowNatives = {
    window_open(title, w, h) {
      win.used = true;
      win.width = w > 0 ? Math.floor(w) : 960;
      win.height = h > 0 ? Math.floor(h) : 540;
      win.title = title ? cstr(title) : "cherry";
    },
    window_ready: () => (win.ready ? 1 : 0),
    window_close() { requireWindow(); win.quitRequested = true; if (win.depth === 0) { processQuit(); } },
    window_width() { requireWindow(); return win.ready ? ui.canvas.width : win.width; },
    window_height() { requireWindow(); return win.ready ? ui.canvas.height : win.height; },
    window_deltaTime() { requireWindow(); return win.delta > 0 ? win.delta : 1 / 60; },
    window_stat(which) {
      switch (which | 0) {
        case 0: return win.lastCb;
        case 1: return win.lastIdle;
        case 2: return win.lastEvents;
        default: return win.frames;
      }
    },
    window_setTitle(text) { requireReady(); if (text) { win.title = cstr(text); document.title = win.title; } },
    window_isFullscreen() { requireReady(); return document.fullscreenElement ? 1 : 0; },
    window_toggleFullscreen() { requireReady(); win.wantFullscreen = true; },
    window_isFocused() { requireWindow(); return win.focused ? 1 : 0; },
    window_isMinimized() { requireWindow(); return win.minimized ? 1 : 0; },
    window_dpiScale() { requireReady(); return win.dpr; },
    window_time() { requireWindow(); return win.ready ? (perfNow() - win.started) / 1000 : 0; },
    window_fps() { requireWindow(); return win.fps; },
    window_getClipboard(buf, cap) { requireReady(); return copyText(win.clipboard, buf, cap); },
    window_setClipboard(text) {
      requireReady();
      if (!text) { return; }
      win.clipboard = cstr(text);
      if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText(win.clipboard).catch(() => {}); }
    },
    window_setVsync(on) { requireWindow(); win.vsync = !!on; },
    window_isVsync() { requireWindow(); return win.vsync ? 1 : 0; },
    window_setTargetFps(fps) { requireWindow(); win.targetFps = fps > 0 ? Math.floor(fps) : 0; },
    window_cancelClose() { requireWindow(); win.cancelClose = true; },
    window_droppedCount() { requireReady(); return win.dropped.length; },
    window_droppedPath(index, buf, cap) {
      requireReady();
      if (index < 0 || index >= win.dropped.length) { return 0; }
      return copyText(win.dropped[index | 0], buf, cap);
    },

    keyboard_isDown: (k) => win.keys[k & 511],
    keyboard_isPressed: (k) => win.keysPressed[k & 511],
    keyboard_isReleased: (k) => win.keysReleased[k & 511],
    keyboard_nextChar: () => (win.chars.length ? win.chars.shift() : 0),

    mouse_x: () => win.mx,
    mouse_y: () => win.my,
    mouse_isDown: (b) => win.mouse[b & 7],
    mouse_isPressed: (b) => win.mousePressed[b & 7],
    mouse_isReleased: (b) => win.mouseReleased[b & 7],
    mouse_wheelX: () => win.wx,
    mouse_wheelY: () => win.wy,
    mouse_deltaX: () => win.mdx,
    mouse_deltaY: () => win.mdy,
    mouse_show(on) { requireReady(); win.hidden = !on; ui.canvas.style.cursor = on ? CURSORS[win.cursor] : "none"; },
    mouse_isHidden() { requireReady(); return win.hidden ? 1 : 0; },
    mouse_lock(on) { requireReady(); win.wantLock = !!on; },
    mouse_isLocked() { requireReady(); return win.locked ? 1 : 0; },
    mouse_setCursor(shape) {
      requireReady();
      if (shape >= 0 && shape < CURSORS.length) {
        win.cursor = shape | 0;
        if (!win.hidden) { ui.canvas.style.cursor = CURSORS[win.cursor]; }
      }
    },
  };
