  /* OpenGL ES 3 is WebGL 2. Objects are named by numbers, as the driver names them. */

  let gl = null;
  const objects = { buffer: [null], texture: [null], vertexArray: [null], framebuffer: [null], renderbuffer: [null], shader: [null], program: [null] };
  const names = new WeakMap();
  const locations = [];

  const GL_CREATE = {
    buffer: "createBuffer", texture: "createTexture", vertexArray: "createVertexArray", framebuffer: "createFramebuffer",
    renderbuffer: "createRenderbuffer",
  };
  const GL_DELETE = {
    buffer: "deleteBuffer", texture: "deleteTexture", vertexArray: "deleteVertexArray", framebuffer: "deleteFramebuffer",
    renderbuffer: "deleteRenderbuffer", shader: "deleteShader", program: "deleteProgram",
  };

  function nameOf(type, object) {
    if (!object) { return 0; }
    const list = objects[type];
    list.push(object);
    names.set(object, list.length - 1);
    return list.length - 1;
  }

  function glObject(type, id) { return objects[type][id | 0] || null; }

  /* The typed array with the data of a call, from ptr to the end of the memory. The driver reads what it needs. */
  function pixelView(type, ptr) {
    view();
    switch (type) {
      case 0x1406: /* FLOAT */
        if ((ptr & 3) === 0) { return new Float32Array(memory.buffer, ptr, (u8.length - ptr) >> 2); }
        break;
      case 0x1403: case 0x8033: case 0x8034: case 0x8363: case 0x140B: /* UNSIGNED_SHORT, 4_4_4_4, 5_5_5_1, 5_6_5, HALF_FLOAT */
        if ((ptr & 1) === 0) { return new Uint16Array(memory.buffer, ptr, (u8.length - ptr) >> 1); }
        break;
      case 0x1405: case 0x8368: case 0x84FA: case 0x8C3E: case 0x8C3B: /* UNSIGNED_INT and the packed ones */
        if ((ptr & 3) === 0) { return new Uint32Array(memory.buffer, ptr, (u8.length - ptr) >> 2); }
        break;
      default:
        break;
    }
    return new Uint8Array(memory.buffer, ptr, u8.length - ptr);
  }

  function activeInfo(program, index, buf, cap, info, query) {
    if (cap < 1) { return 0; }
    const a = gl[query](glObject("program", program), index);
    if (!a) { return 0; }
    const n = copyText(a.name, buf, cap);
    view();
    dv.setInt32(info, a.size, true);
    dv.setInt32(info + 4, a.type, true);
    return n;
  }

  function parameter(value) {
    if (typeof value === "number") { return value; }
    if (typeof value === "boolean") { return value ? 1 : 0; }
    if (value && value.length !== undefined) { return value[0] || 0; }
    if (value && names.has(value)) { return names.get(value); }
    return 0;
  }

  function buildGL() {
    const n = {};

    /* Calls that only pass their numbers on. */
    const direct = {
      gl_enable: "enable", gl_disable: "disable", gl_blendEquationSeparate: "blendEquationSeparate",
      gl_blendFuncSeparate: "blendFuncSeparate", gl_viewport: "viewport", gl_scissor: "scissor", gl_clearColor: "clearColor",
      gl_clearDepthf: "clearDepth", gl_clear: "clear", gl_depthFunc: "depthFunc", gl_drawArrays: "drawArrays",
      gl_drawElements: "drawElements", gl_enableVertexAttribArray: "enableVertexAttribArray", gl_activeTexture: "activeTexture",
      gl_texParameteri: "texParameteri", gl_pixelStorei: "pixelStorei", gl_renderbufferStorage: "renderbufferStorage",
      gl_uniform1i: "uniform1i", gl_uniform1f: "uniform1f", gl_uniform2f: "uniform2f", gl_uniform3f: "uniform3f",
      gl_uniform4f: "uniform4f",
    };
    for (const [name, method] of Object.entries(direct)) {
      const isUniform = method.startsWith("uniform");
      n[name] = isUniform
        ? (loc, ...rest) => gl[method](locations[loc | 0] || null, ...rest)
        : (...args) => gl[method](...args);
    }
    n.gl_depthMask = (f) => gl.depthMask(!!f);
    n.gl_colorMask = (r, g, b, a) => gl.colorMask(!!r, !!g, !!b, !!a);
    n.gl_compileShader = (s) => gl.compileShader(glObject("shader", s));
    n.gl_linkProgram = (p) => gl.linkProgram(glObject("program", p));

    /* Objects: one name instead of an array of names. */
    const kinds = [
      ["Buffer", "buffer", "bindBuffer"], ["Texture", "texture", "bindTexture"], ["VertexArray", "vertexArray", "bindVertexArray"],
      ["Framebuffer", "framebuffer", "bindFramebuffer"], ["Renderbuffer", "renderbuffer", "bindRenderbuffer"],
    ];
    for (const [Single, type, bind] of kinds) {
      n["gl_gen" + Single] = () => nameOf(type, gl[GL_CREATE[type]]());
      n["gl_delete" + Single] = (id) => {
        const object = glObject(type, id);
        if (object) { gl[GL_DELETE[type]](object); objects[type][id | 0] = null; }
      };
      n["gl_" + bind] = type === "vertexArray"
        ? (id) => gl.bindVertexArray(glObject(type, id))
        : (target, id) => gl[bind](target, glObject(type, id));
    }

    n.gl_bufferData = (target, size, data, usage) => {
      if (size < 0) { throw new Error("a negative size"); }
      if (data === 0) { gl.bufferData(target, size, usage); } else { gl.bufferData(target, view(), usage, data, size); }
    };
    n.gl_bufferSubData = (target, offset, size, data) => {
      if (size < 0 || offset < 0) { throw new Error("a negative size"); }
      gl.bufferSubData(target, offset, view(), data, size);
    };
    n.gl_vertexAttribPointer = (index, size, type, normalized, stride, offset) => gl.vertexAttribPointer(index, size, type, !!normalized, stride, offset);

    n.gl_texImage2D = (target, level, internal, w, h, border, format, type, pixels) => {
      if (w < 0 || h < 0) { throw new Error("a negative size"); }
      gl.texImage2D(target, level, internal, w, h, border, format, type, pixels === 0 ? null : pixelView(type, pixels));
    };
    n.gl_texSubImage2D = (target, level, x, y, w, h, format, type, pixels) => {
      if (w < 0 || h < 0) { throw new Error("a negative size"); }
      gl.texSubImage2D(target, level, x, y, w, h, format, type, pixelView(type, pixels));
    };
    n.gl_readPixels = (x, y, w, h, format, type, pixels) => {
      if (w < 0 || h < 0) { throw new Error("a negative size"); }
      gl.readPixels(x, y, w, h, format, type, pixelView(type, pixels));
    };

    n.gl_framebufferTexture2D = (target, attachment, textarget, texture, level) => gl.framebufferTexture2D(target, attachment, textarget, glObject("texture", texture), level);
    n.gl_framebufferRenderbuffer = (target, attachment, rbtarget, rb) => gl.framebufferRenderbuffer(target, attachment, rbtarget, glObject("renderbuffer", rb));
    n.gl_checkFramebufferStatus = (target) => gl.checkFramebufferStatus(target);

    n.gl_createShader = (type) => nameOf("shader", gl.createShader(type));
    n.gl_shaderSource = (shader, source) => gl.shaderSource(glObject("shader", shader), cstr(source));
    n.gl_getShaderiv = (shader, pname) => parameter(gl.getShaderParameter(glObject("shader", shader), pname));
    n.gl_getShaderInfoLog = (shader, buf, cap) => (cap < 1 ? 0 : copyText(gl.getShaderInfoLog(glObject("shader", shader)), buf, cap));
    n.gl_deleteShader = (id) => { const o = glObject("shader", id); if (o) { gl.deleteShader(o); objects.shader[id | 0] = null; } };
    n.gl_createProgram = () => nameOf("program", gl.createProgram());
    n.gl_attachShader = (program, shader) => gl.attachShader(glObject("program", program), glObject("shader", shader));
    n.gl_bindAttribLocation = (program, index, name) => gl.bindAttribLocation(glObject("program", program), index, cstr(name));
    n.gl_getProgramiv = (program, pname) => parameter(gl.getProgramParameter(glObject("program", program), pname));
    n.gl_getProgramInfoLog = (program, buf, cap) => (cap < 1 ? 0 : copyText(gl.getProgramInfoLog(glObject("program", program)), buf, cap));
    n.gl_deleteProgram = (id) => { const o = glObject("program", id); if (o) { gl.deleteProgram(o); objects.program[id | 0] = null; } };
    n.gl_useProgram = (program) => gl.useProgram(glObject("program", program));

    n.gl_getUniformLocation = (program, name) => {
      const loc = gl.getUniformLocation(glObject("program", program), cstr(name));
      if (!loc) { return -1; }
      locations.push(loc);
      return locations.length - 1;
    };
    n.gl_getAttribLocation = (program, name) => gl.getAttribLocation(glObject("program", program), cstr(name));
    n.gl_getActiveUniform = (program, index, buf, cap, info) => activeInfo(program, index, buf, cap, info, "getActiveUniform");
    n.gl_getActiveAttrib = (program, index, buf, cap, info) => activeInfo(program, index, buf, cap, info, "getActiveAttrib");
    n.gl_uniform4fv = (loc, count, value) => {
      if (count < 0) { throw new Error("a negative count"); }
      gl.uniform4fv(locations[loc | 0] || null, f32(value, count * 4));
    };
    n.gl_uniformMatrix4fv = (loc, count, transpose, value) => {
      if (count < 0) { throw new Error("a negative count"); }
      let m = f32(value, count * 16);
      if (transpose) {
        const t = new Float32Array(count * 16);
        for (let k = 0; k < count; k++) {
          for (let r = 0; r < 4; r++) { for (let c = 0; c < 4; c++) { t[k * 16 + c * 4 + r] = m[k * 16 + r * 4 + c]; } }
        }
        m = t;
      }
      gl.uniformMatrix4fv(locations[loc | 0] || null, false, m);
    };

    n.gl_getError = () => gl.getError();
    n.gl_getInteger = (pname) => parameter(gl.getParameter(pname));
    n.gl_getString = (name, buf, cap) => {
      const text = gl.getParameter(name);
      return typeof text === "string" && cap >= 1 ? copyText(text, buf, cap) : 0;
    };
    return n;
  }
