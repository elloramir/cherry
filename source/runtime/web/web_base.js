  /* The memory of the module, the numbers of the language, and the natives of the language itself: math, time and trace. */

  let memory = null;
  let u8 = null, dv = null;
  const decoder = new TextDecoder("utf-8");
  const encoder = new TextEncoder();

  /* The views are made again when the memory grows, which replaces its buffer. */
  function view() {
    if (u8 === null || u8.buffer !== memory.buffer) {
      u8 = new Uint8Array(memory.buffer);
      dv = new DataView(memory.buffer);
    }
    return u8;
  }

  function cstr(ptr) {
    const m = view();
    ptr >>>= 0;
    let end = m.indexOf(0, ptr);
    if (end < 0) { end = m.length; }
    return decoder.decode(m.subarray(ptr, end));
  }

  /* Copies a text to dst (room for cap bytes, NUL included) and returns its length. With no room, returns the length only. */
  function copyText(text, dst, cap) {
    const bytes = encoder.encode(text || "");
    dst >>>= 0;
    if (cap < 1 || !dst) { return bytes.length; }
    const m = view();
    if (dst >= m.length) { return 0; }
    if (dst + cap > m.length) { cap = m.length - dst; }
    const n = Math.min(bytes.length, cap - 1);
    m.set(bytes.subarray(0, n), dst);
    m[dst + n] = 0;
    return n;
  }

  /* A view of the memory as floats, for the OpenGL calls that take an array. */
  function f32(ptr, n) {
    view();
    if ((ptr & 3) === 0) { return new Float32Array(memory.buffer, ptr, n); }
    return new Float32Array(u8.slice(ptr, ptr + n * 4).buffer);
  }

  function isSpace(c) { return c === " " || c === "\t" || c === "\n" || c === "\r"; }

  const NUMBER_PREFIX = /^[+-]?(?:\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)/;

  /* The number a string starts with, as strtod reads it: [value, length], or null. */
  function strtod(s) {
    const inf = /^([+-]?)Infinity/.exec(s);
    if (inf) { return [inf[1] === "-" ? -Infinity : Infinity, inf[0].length]; }
    const m = NUMBER_PREFIX.exec(s);
    return m ? [Number(m[0]), m[0].length] : null;
  }

  function trimStart(s) { let i = 0; while (i < s.length && isSpace(s[i])) { i++; } return s.slice(i); }

  function parseFloatText(text) {
    const s = trimStart(text);
    if (s.startsWith("Infinity")) { return Infinity; }
    if (s.startsWith("-Infinity")) { return -Infinity; }
    if (!/^[0-9.+-]/.test(s)) { return NaN; }
    const r = strtod(s);
    return r ? r[0] : NaN;
  }

  function toNumberText(text) {
    const s = trimStart(text);
    if (!s) { return 0; }
    if (s.startsWith("Infinity") || s.startsWith("+Infinity")) { return Infinity; }
    if (s.startsWith("-Infinity")) { return -Infinity; }
    let v, rest;
    if (s[0] === "0" && (s[1] === "x" || s[1] === "X")) {
      const m = /^[0-9a-fA-F]*/.exec(s.slice(2))[0];
      if (!m) { return NaN; }
      v = parseInt(m, 16);
      rest = s.slice(2 + m.length);
    } else {
      if (!/^[0-9.+-]/.test(s)) { return NaN; }
      const r = strtod(s);
      if (!r) { return NaN; }
      v = r[0];
      rest = s.slice(r[1]);
    }
    return trimStart(rest) ? NaN : v;
  }

  function parseIntText(text, radix) {
    let s = trimStart(text), neg = false, digits = 0, v = 0, i = 0;
    radix = radix | 0;
    if (s[i] === "-") { neg = true; i++; } else if (s[i] === "+") { i++; }
    if ((radix === 0 || radix === 16) && s[i] === "0" && (s[i + 1] === "x" || s[i + 1] === "X")) { i += 2; radix = 16; }
    if (radix === 0) { radix = 10; }
    if (radix < 2 || radix > 36) { return NaN; }
    for (;; i++) {
      const c = s.charCodeAt(i);
      let d;
      if (c >= 48 && c <= 57) { d = c - 48; }
      else if (c >= 97 && c <= 122) { d = c - 97 + 10; }
      else if (c >= 65 && c <= 90) { d = c - 65 + 10; }
      else { break; }
      if (d >= radix) { break; }
      v = v * radix + d;
      digits++;
    }
    if (!digits) { return NaN; }
    return neg ? -v : v;
  }

  /* %e as C prints it, with an exponent of at least two digits. */
  function formatE(v, digits) {
    return v.toExponential(digits).replace(/e([+-])(\d)$/, "e$10$2");
  }

  /* %.{p}g as C prints it: the shorter of %f and %e, without trailing zeros. */
  function formatG(v, p) {
    if (v === 0) { return "0"; }
    const x = parseInt(v.toExponential(p - 1).split("e")[1], 10);
    if (x < -4 || x >= p) {
      return formatE(v, p - 1).replace(/(\.\d*?)0+e/, "$1e").replace(/\.e/, "e");
    }
    const s = v.toFixed(Math.max(0, p - 1 - x));
    return s.indexOf(".") >= 0 ? s.replace(/\.?0+$/, "") : s;
  }

  /* A number as ActionScript prints it: the shortest text that reads back as the same number. */
  function numberText(v) {
    if (v !== v) { return "NaN"; }
    if (v === 0) { return "0"; }
    return String(v);
  }

  function formatNumber(mode, v, digits) {
    if (mode === 0) { return numberText(v); }
    if (v !== v) { return "NaN"; }
    if (v === Infinity || v === -Infinity) { return String(v); }
    digits = digits | 0;
    if (mode === 1) {
      digits = Math.max(0, Math.min(20, digits));
      return v > 1e21 || v < -1e21 ? numberText(v) : v.toFixed(digits);
    }
    if (mode === 2) { return formatG(v, Math.max(1, Math.min(21, digits))); }
    return formatE(v, Math.max(0, Math.min(20, digits)));
  }

  const coreNatives = {
    parseFloat: (s) => parseFloatText(cstr(s)),
    __toNumber: (s) => toNumberText(cstr(s)),
    parseInt: (s, radix) => parseIntText(cstr(s), radix),
    date_now: () => Date.now(),
    date_tzEast: (ms) => -new Date(ms).getTimezoneOffset(),
    sin: Math.sin, cos: Math.cos, tan: Math.tan, asin: Math.asin, acos: Math.acos, atan: Math.atan,
    exp: Math.exp, log: Math.log, pow: Math.pow, atan2: Math.atan2,
    random: Math.random,
    getTimer: () => perfNow() - timerStart,
    number_format: (mode, v, digits, buf) => {
      const bytes = encoder.encode(formatNumber(mode | 0, v, digits));
      const m = view();
      m.set(bytes, buf);
      m[buf + bytes.length] = 0;
      return bytes.length;
    },
    /* A value as the module boxes it: magic, tag, then the number or the address of its text. */
    trace_print(ptr) {
      if (!ptr) { console.log("null"); return; }
      view();
      const tag = dv.getUint32(ptr + 4, true);
      const v = dv.getFloat64(ptr + 8, true);
      if (tag === 0) { console.log(numberText(v)); }
      else if (tag === 1) { console.log(v !== 0 ? "true" : "false"); }
      else if (tag === 2) { console.log(v === 0 ? "null" : cstr(v)); }
      else if (tag === 4) { console.log("null"); }
      else { console.log("[object]"); }
    },
    trace_error(ptr) {
      if (!ptr) { return; }
      view();
      if (dv.getUint32(ptr, true) !== 0x424f5831) { return; }
      const tag = dv.getUint32(ptr + 4, true) & 0xff;
      const v = dv.getFloat64(ptr + 8, true);
      if (tag === 2 && v) { lastError = cstr(v); console.error(lastError); }
    },
  };

  let timerStart = 0;
