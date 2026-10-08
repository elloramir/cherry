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

package cherry.graphics {
  import cherry.math.Matrix4;

  /**
   * A program of the graphics card: the GLSL ES 3.00 source of its two stages, built the first time it is used (so one can be made
   * before the window exists). When it is built it is asked what it has, once, and keeps the answer: the uniforms and the
   * attributes the program really uses, with their names, types, sizes and places. The values of the uniforms are the shader's too:
   * `setFloat` and the others keep a value, and `use` sends the ones that changed to the card. A shader is used by whatever draws,
   * and knows nothing of it. Setting a uniform needs the program built, so from the window's init event on; a uniform the program
   * does not have (or the compiler took out) is skipped. What is not a float, an integer, a vector of floats or a `mat4` is set with
   * `OpenGL` after `use`.
   *
   * <pre>
   * var shader:Shader = new Shader(vertexSource, fragmentSource);
   * shader.setFloat("time", 2.5);
   * shader.setVec4("tint", 1, 0.5, 0.5, 1);
   * shader.use();
   * </pre>
   */
  public class Shader {
    private var vertex:String;
    private var fragment:String;
    private var built:int;
    private var uniformNames:Vector.<String> = new Vector.<String>();
    private var uniformPlaces:Vector.<int> = new Vector.<int>();
    private var uniformTypes:Vector.<int> = new Vector.<int>();
    private var uniformSizes:Vector.<int> = new Vector.<int>();
    private var attributeNames:Vector.<String> = new Vector.<String>();
    private var attributePlaces:Vector.<int> = new Vector.<int>();
    private var attributeTypes:Vector.<int> = new Vector.<int>();
    // sixteen numbers for each uniform, and whether the card has what they are now
    private var uniformValues:Vector.<Number> = new Vector.<Number>();
    private var uniformSent:Vector.<Boolean> = new Vector.<Boolean>();
    private static var scratch:int;

    /** Keeps the source of the two stages; they are compiled when the shader is first used. */
    public function Shader(vertex:String, fragment:String) {
      this.vertex = vertex;
      this.fragment = fragment;
    }

    /** The name of the program in OpenGL. It is built now if it was not: throws an Error with the log of the driver when it does not build. */
    public function get program():int {
      ready();
      return built;
    }

    /** Makes it the program in use, and sends the uniforms whose value changed since they were sent. */
    public function use():void {
      OpenGL.useProgram(program);
      for (var i:int = 0; i < uniformNames.length; i++) {
        if (!uniformSent[i]) { send(i); }
      }
    }

    /** Sets a float uniform. */
    public function setFloat(name:String, x:Number):void { put(name, x, 0, 0, 0); }
    /** Sets an integer uniform, or the unit of a sampler. */
    public function setInt(name:String, x:int):void { put(name, x, 0, 0, 0); }
    /** Sets a vec2 uniform. */
    public function setVec2(name:String, x:Number, y:Number):void { put(name, x, y, 0, 0); }
    /** Sets a vec3 uniform. */
    public function setVec3(name:String, x:Number, y:Number, z:Number):void { put(name, x, y, z, 0); }
    /** Sets a vec4 uniform. */
    public function setVec4(name:String, x:Number, y:Number, z:Number, w:Number):void { put(name, x, y, z, w); }

    /** Sets a mat4 uniform to the values of a matrix. */
    public function setMatrix(name:String, matrix:Matrix4):void {
      var i:int = uniformIndex(name);
      if (i < 0) { return; }
      var from:Vector.<Number> = matrix.m;
      var at:int = i * 16;
      for (var k:int = 0; k < 16; k++) { uniformValues[at + k] = from[k]; }
      uniformSent[i] = false;
    }

    /** How many uniforms the program has (an array is one, named as OpenGL names it: `values[0]`). */
    public function get uniformCount():int {
      ready();
      return uniformNames.length;
    }
    /** The name of the uniform `index`. */
    public function uniformName(index:int):String {
      ready();
      return uniformNames[index];
    }
    /** The type of the uniform `index`, as OpenGL numbers it (`GL_FLOAT_VEC4`...). */
    public function uniformType(index:int):int {
      ready();
      return uniformTypes[index];
    }
    /** The size of the uniform `index`: its number of elements when it is an array, else 1. */
    public function uniformSize(index:int):int {
      ready();
      return uniformSizes[index];
    }

    /** Where the uniform called `name` is in the program, or -1 when it has none (or the compiler took it out). */
    public function uniformLocation(name:String):int {
      ready();
      for (var i:int = 0; i < uniformNames.length; i++) {
        if (uniformNames[i] == name) { return uniformPlaces[i]; }
      }
      return -1;
    }

    /** How many attributes the program has. */
    public function get attributeCount():int {
      ready();
      return attributeNames.length;
    }
    /** The name of the attribute `index`. */
    public function attributeName(index:int):String {
      ready();
      return attributeNames[index];
    }
    /** The type of the attribute `index`, as OpenGL numbers it. */
    public function attributeType(index:int):int {
      ready();
      return attributeTypes[index];
    }

    /** Where the attribute called `name` is, or -1 when the program has none. */
    public function attributeLocation(name:String):int {
      ready();
      for (var i:int = 0; i < attributeNames.length; i++) {
        if (attributeNames[i] == name) { return attributePlaces[i]; }
      }
      return -1;
    }

    /** The number `component` (from 0) of the value the uniform `index` was last set to. */
    public function uniformNumber(index:int, component:int = 0):Number { return uniformValues[index * 16 + component]; }

    /** Frees the program; using the shader builds it again. */
    public function dispose():void {
      if (built != 0) { OpenGL.deleteProgram(built); }
      built = 0;
      uniformNames.length = 0;
      uniformPlaces.length = 0;
      uniformTypes.length = 0;
      uniformSizes.length = 0;
      attributeNames.length = 0;
      attributePlaces.length = 0;
      attributeTypes.length = 0;
      for (var i:int = 0; i < uniformSent.length; i++) { uniformSent[i] = false; }
    }

    private function ready():void {
      if (built != 0) { return; }
      built = build();
      inspect();
      uniformValues.length = uniformNames.length * 16;
      uniformSent.length = uniformNames.length;
      for (var i:int = 0; i < uniformSent.length; i++) { uniformSent[i] = false; }
    }

    // compiles the two stages and links them; throws an Error with the log of the driver when it does not work
    private function build():int {
      var vs:int = compile(OpenGL.VERTEX_SHADER, vertex);
      var fs:int;
      try {
        fs = compile(OpenGL.FRAGMENT_SHADER, fragment);
      } catch (e:Error) {
        OpenGL.deleteShader(vs);
        throw e;
      }
      var name:int = OpenGL.createProgram();
      OpenGL.attachShader(name, vs);
      OpenGL.attachShader(name, fs);
      OpenGL.linkProgram(name);
      OpenGL.deleteShader(vs);
      OpenGL.deleteShader(fs);
      if (OpenGL.getProgramiv(name, OpenGL.LINK_STATUS) == 0) {
        var log:String = infoLog(name, false);
        OpenGL.deleteProgram(name);
        throw new Error("the program does not link: " + log);
      }
      return name;
    }

    private function compile(type:int, source:String):int {
      var stage:int = OpenGL.createShader(type);
      OpenGL.shaderSource(stage, source);
      OpenGL.compileShader(stage);
      if (OpenGL.getShaderiv(stage, OpenGL.COMPILE_STATUS) == 0) {
        var log:String = infoLog(stage, true);
        OpenGL.deleteShader(stage);
        throw new Error("the " + (type == OpenGL.VERTEX_SHADER ? "vertex" : "fragment") + " shader does not compile: " + log);
      }
      return stage;
    }

    private function infoLog(name:int, stage:Boolean):String {
      var buffer:int = mem_alloc(1024);
      var length:int = stage ? OpenGL.getShaderInfoLog(name, buffer, 1024) : OpenGL.getProgramInfoLog(name, buffer, 1024);
      var log:String = length > 0 ? strCopy(buffer, length) : "";
      mem_free(buffer);
      return log;
    }

    private function uniformIndex(name:String):int {
      ready();
      for (var i:int = 0; i < uniformNames.length; i++) {
        if (uniformNames[i] == name) { return i; }
      }
      return -1;
    }

    private function put(name:String, x:Number, y:Number, z:Number, w:Number):void {
      var i:int = uniformIndex(name);
      if (i < 0) { return; }
      var at:int = i * 16;
      uniformValues[at] = x;
      uniformValues[at + 1] = y;
      uniformValues[at + 2] = z;
      uniformValues[at + 3] = w;
      uniformSent[i] = false;
    }

    // sends the uniform `index` to the card, by its type
    private function send(index:int):void {
      var at:int = index * 16;
      var where:int = uniformPlaces[index];
      var type:int = uniformTypes[index];
      uniformSent[index] = true;
      if (where < 0) { return; }
      if (type == OpenGL.FLOAT) { OpenGL.uniform1f(where, uniformValues[at]); }
      else if (type == OpenGL.FLOAT_VEC2) { OpenGL.uniform2f(where, uniformValues[at], uniformValues[at + 1]); }
      else if (type == OpenGL.FLOAT_VEC3) { OpenGL.uniform3f(where, uniformValues[at], uniformValues[at + 1], uniformValues[at + 2]); }
      else if (type == OpenGL.FLOAT_VEC4) { OpenGL.uniform4f(where, uniformValues[at], uniformValues[at + 1], uniformValues[at + 2], uniformValues[at + 3]); }
      else if (type == OpenGL.FLOAT_MAT4) {
        if (scratch == 0) { scratch = mem_alloc(64); }
        for (var k:int = 0; k < 16; k++) { mem_store_f32(scratch + k * 4, uniformValues[at + k]); }
        OpenGL.uniformMatrix4fv(where, 1, 0, scratch);
      } else if (type == OpenGL.INT || type == OpenGL.BOOL || type == OpenGL.SAMPLER_2D) { OpenGL.uniform1i(where, int(uniformValues[at])); }
    }

    // asks the program for its uniforms and attributes
    private function inspect():void {
      var buffer:int = mem_alloc(128);
      var info:int = mem_alloc(8);
      var count:int = OpenGL.getProgramiv(built, OpenGL.ACTIVE_UNIFORMS);
      var i:int;
      var name:String;
      for (i = 0; i < count; i++) {
        name = strCopy(buffer, OpenGL.getActiveUniform(built, i, buffer, 128, info));
        uniformNames.push(name);
        uniformSizes.push(mem_load_i32(info));
        uniformTypes.push(mem_load_i32(info + 4));
        uniformPlaces.push(OpenGL.getUniformLocation(built, name));
      }
      count = OpenGL.getProgramiv(built, OpenGL.ACTIVE_ATTRIBUTES);
      for (i = 0; i < count; i++) {
        name = strCopy(buffer, OpenGL.getActiveAttrib(built, i, buffer, 128, info));
        attributeNames.push(name);
        attributeTypes.push(mem_load_i32(info + 4));
        attributePlaces.push(OpenGL.getAttribLocation(built, name));
      }
      mem_free(buffer);
      mem_free(info);
    }
  }
}
