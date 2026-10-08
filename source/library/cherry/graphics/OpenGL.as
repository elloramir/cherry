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
  /**
   * OpenGL ES 3, as the program gets it: the constants, and every function the runtime loads as a static method with the name it
   * has in C without the `gl` (`OpenGL.clear(OpenGL.COLOR_BUFFER_BIT)`). Nothing else: no state, no helpers. A pointer argument is an
   * address in linear memory, as `ByteArray.pointer` or `mem_alloc` give it, and a function that takes an array of names takes one
   * name. `Texture`, `FrameBuffer` and `Shader` make and keep what takes many calls, and `Batcher` draws on top of them. It needs the
   * window: from its init event on.
   *
   * <pre>
   * OpenGL.clearColor(0.1, 0.1, 0.2, 1);
   * OpenGL.clear(OpenGL.COLOR_BUFFER_BIT);
   * </pre>
   */
  public class OpenGL {
    public static const DEPTH_BUFFER_BIT:int = 0x00000100;
    public static const COLOR_BUFFER_BIT:int = 0x00004000;
    public static const TRIANGLES:int = 0x0004;
    public static const LINES:int = 0x0001;
    public static const BLEND:int = 0x0BE2;
    public static const CULL_FACE:int = 0x0B44;
    public static const DEPTH_TEST:int = 0x0B71;
    public static const SCISSOR_TEST:int = 0x0C11;
    public static const LESS:int = 0x0201;
    public static const LEQUAL:int = 0x0203;
    public static const ZERO:int = 0;
    public static const ONE:int = 1;
    public static const SRC_COLOR:int = 0x0300;
    public static const ONE_MINUS_SRC_COLOR:int = 0x0301;
    public static const SRC_ALPHA:int = 0x0302;
    public static const ONE_MINUS_SRC_ALPHA:int = 0x0303;
    public static const DST_COLOR:int = 0x0306;
    public static const FUNC_ADD:int = 0x8006;
    public static const FUNC_REVERSE_SUBTRACT:int = 0x800B;
    public static const BYTE:int = 0x1400;
    public static const UNSIGNED_BYTE:int = 0x1401;
    public static const UNSIGNED_INT:int = 0x1405;
    public static const FLOAT:int = 0x1406;
    public static const RED:int = 0x1903;
    public static const RGB:int = 0x1907;
    public static const RGBA:int = 0x1908;
    public static const RGBA8:int = 0x8058;
    public static const TEXTURE_2D:int = 0x0DE1;
    public static const TEXTURE0:int = 0x84C0;
    public static const TEXTURE_MAG_FILTER:int = 0x2800;
    public static const TEXTURE_MIN_FILTER:int = 0x2801;
    public static const TEXTURE_WRAP_S:int = 0x2802;
    public static const TEXTURE_WRAP_T:int = 0x2803;
    public static const NEAREST:int = 0x2600;
    public static const LINEAR:int = 0x2601;
    public static const CLAMP_TO_EDGE:int = 0x812F;
    public static const REPEAT:int = 0x2901;
    public static const UNPACK_ALIGNMENT:int = 0x0CF5;
    public static const ARRAY_BUFFER:int = 0x8892;
    public static const ELEMENT_ARRAY_BUFFER:int = 0x8893;
    public static const STATIC_DRAW:int = 0x88E4;
    public static const DYNAMIC_DRAW:int = 0x88E8;
    public static const STREAM_DRAW:int = 0x88E0;
    public static const FRAMEBUFFER:int = 0x8D40;
    public static const RENDERBUFFER:int = 0x8D41;
    public static const COLOR_ATTACHMENT0:int = 0x8CE0;
    public static const DEPTH_ATTACHMENT:int = 0x8D00;
    public static const DEPTH_COMPONENT16:int = 0x81A5;
    public static const FRAMEBUFFER_COMPLETE:int = 0x8CD5;
    public static const VERTEX_SHADER:int = 0x8B31;
    public static const FRAGMENT_SHADER:int = 0x8B30;
    public static const COMPILE_STATUS:int = 0x8B81;
    public static const LINK_STATUS:int = 0x8B82;
    public static const INT:int = 0x1404;
    public static const FLOAT_VEC2:int = 0x8B50;
    public static const FLOAT_VEC3:int = 0x8B51;
    public static const FLOAT_VEC4:int = 0x8B52;
    public static const FLOAT_MAT4:int = 0x8B5C;
    public static const BOOL:int = 0x8B56;
    public static const SAMPLER_2D:int = 0x8B5E;
    public static const ACTIVE_UNIFORMS:int = 0x8B86;
    public static const ACTIVE_ATTRIBUTES:int = 0x8B89;
    public static const VENDOR:int = 0x1F00;
    public static const RENDERER:int = 0x1F01;
    public static const VERSION:int = 0x1F02;
    public static const SHADING_LANGUAGE_VERSION:int = 0x8B8C;
    public static const MAX_TEXTURE_SIZE:int = 0x0D33;
    public static const VIEWPORT:int = 0x0BA2;
    public static const FRAMEBUFFER_BINDING:int = 0x8CA6;
    public static const NO_ERROR:int = 0;

    public static native function enable(cap:int):void;
    public static native function disable(cap:int):void;
    public static native function clearDepthf(depth:Number):void;
    public static native function clear(mask:int):void;
    public static native function depthFunc(func:int):void;
    public static native function depthMask(flag:int):void;
    public static native function bindVertexArray(array:int):void;
    public static native function enableVertexAttribArray(index:int):void;
    public static native function activeTexture(texture:int):void;
    public static native function useProgram(program:int):void;
    public static native function compileShader(shader:int):void;
    public static native function deleteShader(shader:int):void;
    public static native function deleteProgram(program:int):void;
    public static native function linkProgram(program:int):void;
    public static native function blendEquationSeparate(rgb:int, alpha:int):void;
    public static native function bindBuffer(target:int, buffer:int):void;
    public static native function bindTexture(target:int, texture:int):void;
    public static native function pixelStorei(pname:int, param:int):void;
    public static native function bindFramebuffer(target:int, framebuffer:int):void;
    public static native function bindRenderbuffer(target:int, renderbuffer:int):void;
    public static native function uniform1i(location:int, v0:int):void;
    public static native function uniform1f(location:int, v0:Number):void;
    public static native function attachShader(program:int, shader:int):void;
    public static native function drawArrays(mode:int, first:int, count:int):void;
    public static native function texParameteri(target:int, pname:int, param:int):void;
    public static native function uniform2f(location:int, v0:Number, v1:Number):void;
    public static native function blendFuncSeparate(srcRgb:int, dstRgb:int, srcAlpha:int, dstAlpha:int):void;
    public static native function viewport(x:int, y:int, w:int, h:int):void;
    public static native function scissor(x:int, y:int, w:int, h:int):void;
    public static native function clearColor(r:Number, g:Number, b:Number, a:Number):void;
    public static native function colorMask(r:int, g:int, b:int, a:int):void;
    public static native function uniform3f(location:int, v0:Number, v1:Number, v2:Number):void;
    public static native function renderbufferStorage(target:int, format:int, w:int, h:int):void;
    public static native function framebufferRenderbuffer(target:int, attachment:int, rbTarget:int, renderbuffer:int):void;
    public static native function framebufferTexture2D(target:int, attachment:int, texTarget:int, texture:int, level:int):void;
    public static native function uniform4f(location:int, v0:Number, v1:Number, v2:Number, v3:Number):void;
    public static native function getError():int;
    public static native function createProgram():int;
    public static native function checkFramebufferStatus(target:int):int;
    public static native function createShader(type:int):int;
    public static native function genBuffer():int;
    public static native function deleteBuffer(name:int):void;
    public static native function genVertexArray():int;
    public static native function deleteVertexArray(name:int):void;
    public static native function genTexture():int;
    public static native function deleteTexture(name:int):void;
    public static native function genFramebuffer():int;
    public static native function deleteFramebuffer(name:int):void;
    public static native function genRenderbuffer():int;
    public static native function deleteRenderbuffer(name:int):void;
    public static native function drawElements(mode:int, count:int, type:int, offset:int):void;
    public static native function vertexAttribPointer(index:int, size:int, type:int, normalized:int, stride:int, offset:int):void;
    public static native function bufferData(target:int, size:int, data:int, usage:int):void;
    public static native function bufferSubData(target:int, offset:int, size:int, data:int):void;
    public static native function texImage2D(target:int, level:int, internalFormat:int, w:int, h:int, border:int, format:int, type:int, pixels:int):void;
    public static native function texSubImage2D(target:int, level:int, x:int, y:int, w:int, h:int, format:int, type:int, pixels:int):void;
    public static native function readPixels(x:int, y:int, w:int, h:int, format:int, type:int, pixels:int):void;
    public static native function shaderSource(shader:int, source:String):void;
    public static native function getShaderiv(shader:int, pname:int):int;
    public static native function getProgramiv(program:int, pname:int):int;
    public static native function getShaderInfoLog(shader:int, buffer:int, size:int):int;
    public static native function getProgramInfoLog(program:int, buffer:int, size:int):int;
    public static native function bindAttribLocation(program:int, index:int, name:String):void;
    public static native function getUniformLocation(program:int, name:String):int;
    public static native function getAttribLocation(program:int, name:String):int;
    /** Writes the name of the active uniform `index` to `buffer` (`size` bytes) and its size and type, two 32-bit integers, to `info`; returns the length of the name. */
    public static native function getActiveUniform(program:int, index:int, buffer:int, size:int, info:int):int;
    /** The same for the active attribute `index`. */
    public static native function getActiveAttrib(program:int, index:int, buffer:int, size:int, info:int):int;
    public static native function uniform4fv(location:int, count:int, values:int):void;
    public static native function uniformMatrix4fv(location:int, count:int, transpose:int, values:int):void;
    public static native function getInteger(pname:int):int;
    public static native function getString(name:int, buffer:int, size:int):int;
  }
}
