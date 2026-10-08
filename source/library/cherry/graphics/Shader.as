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
  import cherry.collections.Dictionary;
  import cherry.math.Matrix4;

  /**
   * A program of the graphics card, built from the GLSL ES 3.00 source of its two stages. It is asked once what it has, and keeps the
   * places of the uniforms and the attributes it really uses. `setFloat` and the others send a value to the card at once, which means
   * making the program the one in use (the card takes uniforms only for that one) and leaving it so: what draws with another program uses
   * it again. A uniform the program does not have (or the compiler took out) is skipped. What is not a float, an integer, a vector of
   * floats or a `mat4` is set with `OpenGL` once the program is in use. Needs the window: from its init event on.
   *
   * <pre>
   * var shader:Shader = new Shader(vertexSource, fragmentSource);
   * shader.setFloat("time", 2.5);
   * shader.setVec4("tint", 1, 0.5, 0.5, 1);
   * </pre>
   */
  public class Shader {
    /** The name of the program in OpenGL. */
    public var program:int;
    /** The names of the uniforms the program has (an array is one, named as OpenGL names it: `values[0]`). */
    public var uniformNames:Array = [];
    /** The names of the attributes the program has. */
    public var attributeNames:Array = [];

    private var uniforms:Dictionary = new Dictionary();
    private var attributes:Dictionary = new Dictionary();
    private static var scratch:int;

    /** Compiles and links the two stages. Throws an Error with the log of the driver when they do not build. */
    public function Shader(vertex:String, fragment:String) {
      var vs:int = compile(OpenGL.VERTEX_SHADER, vertex);
      var fs:int;
      try {
        fs = compile(OpenGL.FRAGMENT_SHADER, fragment);
      } catch (e:Error) {
        OpenGL.deleteShader(vs);
        throw e;
      }
      program = OpenGL.createProgram();
      OpenGL.attachShader(program, vs);
      OpenGL.attachShader(program, fs);
      OpenGL.linkProgram(program);
      OpenGL.deleteShader(vs);
      OpenGL.deleteShader(fs);
      if (OpenGL.getProgramiv(program, OpenGL.LINK_STATUS) == 0) {
        var log:String = infoLog(program, false);
        OpenGL.deleteProgram(program);
        throw new Error("the program does not link: " + log);
      }
      collect();
    }

    /** Where the uniform called `name` is in the program, or -1 when it has none. */
    public function uniformLocation(name:String):int {
      var place:* = uniforms.get(name);
      return place == null ? -1 : int(place);
    }

    /** Where the attribute called `name` is, or -1 when the program has none. */
    public function attributeLocation(name:String):int {
      var place:* = attributes.get(name);
      return place == null ? -1 : int(place);
    }

    /** Sets a float uniform. */
    public function setFloat(name:String, x:Number):void {
      var where:int = place(name);
      if (where >= 0) { OpenGL.uniform1f(where, x); }
    }
    /** Sets an integer uniform, or the unit of a sampler. */
    public function setInt(name:String, x:int):void {
      var where:int = place(name);
      if (where >= 0) { OpenGL.uniform1i(where, x); }
    }
    /** Sets a vec2 uniform. */
    public function setVec2(name:String, x:Number, y:Number):void {
      var where:int = place(name);
      if (where >= 0) { OpenGL.uniform2f(where, x, y); }
    }
    /** Sets a vec3 uniform. */
    public function setVec3(name:String, x:Number, y:Number, z:Number):void {
      var where:int = place(name);
      if (where >= 0) { OpenGL.uniform3f(where, x, y, z); }
    }
    /** Sets a vec4 uniform. */
    public function setVec4(name:String, x:Number, y:Number, z:Number, w:Number):void {
      var where:int = place(name);
      if (where >= 0) { OpenGL.uniform4f(where, x, y, z, w); }
    }
    /** Sets a mat4 uniform to the values of a matrix. */
    public function setMatrix(name:String, matrix:Matrix4):void {
      var where:int = place(name);
      if (where < 0) { return; }
      if (scratch == 0) { scratch = mem_alloc(64); }
      var from:Vector.<Number> = matrix.m;
      for (var k:int = 0; k < 16; k++) { mem_store_f32(scratch + k * 4, from[k]); }
      OpenGL.uniformMatrix4fv(where, 1, 0, scratch);
    }

    /** Frees the program. */
    public function dispose():void {
      OpenGL.deleteProgram(program);
      program = 0;
    }

    // makes the program the one in use, and tells where the uniform is, or -1
    private function place(name:String):int {
      var where:int = uniformLocation(name);
      if (where >= 0) { OpenGL.useProgram(program); }
      return where;
    }

    // asks the program for the uniforms and the attributes it has
    private function collect():void {
      var buffer:int = mem_alloc(128);
      var info:int = mem_alloc(8);
      var count:int = OpenGL.getProgramiv(program, OpenGL.ACTIVE_UNIFORMS);
      var i:int;
      var name:String;
      for (i = 0; i < count; i++) {
        name = strCopy(buffer, OpenGL.getActiveUniform(program, i, buffer, 128, info));
        uniformNames.push(name);
        uniforms.set(name, OpenGL.getUniformLocation(program, name));
      }
      count = OpenGL.getProgramiv(program, OpenGL.ACTIVE_ATTRIBUTES);
      for (i = 0; i < count; i++) {
        name = strCopy(buffer, OpenGL.getActiveAttrib(program, i, buffer, 128, info));
        attributeNames.push(name);
        attributes.set(name, OpenGL.getAttribLocation(program, name));
      }
      mem_free(buffer);
      mem_free(info);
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
  }
}
