  /* Links what the module imports, loads it with its data and starts it. */

  function imports(module) {
    const table = Object.assign({}, coreNatives, fsNatives, windowNatives, audioNatives);
    let glTable = null;
    const env = {};
    for (const imp of WebAssembly.Module.imports(module)) {
      if (imp.module !== "env" || imp.kind !== "function") { continue; }
      let fn = table[imp.name];
      if (!fn && imp.name.startsWith("gl_")) {
        glTable = glTable || buildGL();
        fn = glTable[imp.name];
      }
      env[imp.name] = fn || (() => { throw new Error("'" + imp.name + "' is not available in the web runtime"); });
    }
    return env;
  }

  async function download(url, onProgress) {
    const response = await fetch(url);
    if (!response.ok) { throw new Error(url + ": " + response.status + " " + response.statusText); }
    const total = Number(response.headers.get("content-length")) || 0;
    if (!response.body || !response.body.getReader) { return new Uint8Array(await response.arrayBuffer()); }
    const reader = response.body.getReader();
    const chunks = [];
    let got = 0;
    for (;;) {
      const { done, value } = await reader.read();
      if (done) { break; }
      chunks.push(value);
      got += value.length;
      onProgress(got, total);
    }
    const bytes = new Uint8Array(got);
    let at = 0;
    for (const c of chunks) { bytes.set(c, at); at += c.length; }
    return bytes;
  }

  /* Puts the files of the data in the file system, where the program reads them from. The data starts with the size of the list of
  ** [path, offset, size], then the list as JSON, then the files. */
  async function loadData(url, onProgress) {
    const bytes = await download(url, onProgress);
    const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    const listSize = view.getUint32(0, true);
    const entries = JSON.parse(decoder.decode(bytes.subarray(4, 4 + listSize)));
    const files = 4 + listSize;
    for (const [path, offset, size] of entries) {
      fs.put(fs.resolve(path), bytes.subarray(files + offset, files + offset + size));
    }
  }

  /* One bar for the downloads that run together: it fills as they all do, and only moves when all of them know their size. */
  function loadingBar(count) {
    const got = new Array(count).fill(0);
    const total = new Array(count).fill(0);
    const sum = (a) => a.reduce((x, y) => x + y, 0);
    return (i) => (bytes, size) => {
      got[i] = bytes;
      total[i] = size;
      ui.loading("Loading", total.every(Boolean) ? Math.min(0.95, sum(got) / sum(total)) : undefined);
    };
  }

  async function start(config) {
    ui.init();
    if (!ui.canvas) { throw new Error("cherry: the page has no canvas#cherry-canvas"); }
    try {
      if (!window.WebAssembly) { throw new Error("this browser has no WebAssembly"); }
      fs.init();
      timerStart = perfNow();
      document.title = config.title || document.title;
      ui.loading("Loading", 0);
      const bar = loadingBar(config.data ? 2 : 1);
      const [bytes] = await Promise.all([
        download(config.wasm, bar(0)),
        config.data ? loadData(config.data, bar(1)) : null,
      ]);
      await fs.restore();
      ui.loading("Starting");
      const module = await WebAssembly.compile(bytes);
      instance = await WebAssembly.instantiate(module, { env: imports(module) });
      memory = instance.exports.memory;
      dispatch = instance.exports.__cherry_dispatch_callback;
      timerStart = perfNow();
      try {
        instance.exports.main();
      } catch (e) {
        ui.ready();
        fail(e);
        return;
      }
      if (!win.used) {
        ui.ready();
        ui.say("The program finished.", false);
        return;
      }
      gl = ui.canvas.getContext("webgl2", { alpha: false, antialias: false, depth: true, stencil: true, powerPreference: "high-performance" });
      if (!gl) { throw new Error("this browser has no WebGL 2"); }
      startWindow();
    } catch (e) {
      console.error(e);
      ui.loading("");
      ui.say(String(e && e.message || e), true);
    }
  }

  window.Cherry = { start, fs };
