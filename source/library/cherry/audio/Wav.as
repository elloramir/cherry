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

package cherry.audio {

  /**
   * WAV (RIFF WAVE) decoder and encoder: PCM of 8, 16, 24 or 32 bits and 32-bit float, mono or stereo. More channels are mixed down
   * to stereo.
   */
  public class Wav {
    /** Decodes a WAV file into a Wave. Throws an Error that says what is wrong. */
    public static function decode(src:ByteArray):Wave {
      var at:int = src.pointer;
      var n:int = src.length;
      if (n < 12 || !tag(at, "RIFF") || !tag(at + 8, "WAVE")) { throw new Error("not a WAV file"); }

      var format:int = 0, channels:int = 0, rate:int = 0, bits:int = 0;
      var body:int = -1, size:int = 0;
      var pos:int = 12;
      while (pos + 8 <= n) {
        var len:int = u32(at + pos + 4);
        if (len < 0 || pos + 8 + len > n) { len = n - pos - 8; }
        if (tag(at + pos, "fmt ") && len >= 16) {
          format = u16(at + pos + 8);
          channels = u16(at + pos + 10);
          rate = u32(at + pos + 12);
          bits = u16(at + pos + 22);
          /* WAVE_FORMAT_EXTENSIBLE keeps the real format in the first two bytes of its GUID */
          if (format == 0xFFFE && len >= 26) { format = u16(at + pos + 32); }
        } else if (tag(at + pos, "data")) {
          body = pos + 8;
          size = len;
        }
        pos += 8 + len + (len & 1);
      }

      if (channels < 1) { throw new Error("WAV has no fmt chunk"); }
      if (body < 0) { throw new Error("WAV has no data chunk"); }
      if (format == 1) {
        if (bits != 8 && bits != 16 && bits != 24 && bits != 32) { throw new Error("WAV PCM of " + bits + " bits is not supported"); }
      } else if (format == 3) {
        if (bits != 32) { throw new Error("WAV float of " + bits + " bits is not supported"); }
      } else {
        throw new Error("WAV format " + format + " is not supported (only PCM and float)");
      }

      var step:int = bits / 8;
      var frames:int = size / (step * channels);
      if (frames < 1) { throw new Error("WAV has no samples"); }
      var out:int = channels == 1 ? 1 : 2;
      var wave:Wave = new Wave(frames, out, rate);
      var dst:int = wave.data.pointer;
      var p:int = at + body;
      for (var f:int = 0; f < frames; f++) {
        if (channels <= 2) {
          for (var c:int = 0; c < channels; c++) {
            __memStoreF32(dst, read(p, format, bits));
            dst += 4;
            p += step;
          }
        } else {
          /* even channels to the left, odd ones to the right */
          var l:Number = 0, r:Number = 0;
          for (c = 0; c < channels; c++) {
            if ((c & 1) == 0) { l += read(p, format, bits); } else { r += read(p, format, bits); }
            p += step;
          }
          __memStoreF32(dst, l / ((channels + 1) >> 1));
          __memStoreF32(dst + 4, r / (channels >> 1));
          dst += 8;
        }
      }
      return wave;
    }

    /** Encodes a Wave as a 16-bit PCM WAV file. */
    public static function encode(wave:Wave):ByteArray {
      var samples:int = wave.frames * wave.channels;
      var out:ByteArray = new ByteArray();
      out.length = 44 + samples * 2;
      var at:int = out.pointer;
      put(at, "RIFF");
      put32(at + 4, 36 + samples * 2);
      put(at + 8, "WAVE");
      put(at + 12, "fmt ");
      put32(at + 16, 16);
      put16(at + 20, 1);
      put16(at + 22, wave.channels);
      put32(at + 24, wave.rate);
      put32(at + 28, wave.rate * wave.channels * 2);
      put16(at + 32, wave.channels * 2);
      put16(at + 34, 16);
      put(at + 36, "data");
      put32(at + 40, samples * 2);
      var src:int = wave.data.pointer;
      for (var i:int = 0; i < samples; i++) {
        var v:Number = __memLoadF32(src + i * 4);
        var s:int = int((v < -1 ? -1 : (v > 1 ? 1 : v)) * 32767);
        put16(at + 44 + i * 2, s & 0xFFFF);
      }
      return out;
    }

    private static function read(p:int, format:int, bits:int):Number {
      if (format == 3) { return __memLoadF32(p); }
      if (bits == 8) { return (__memLoadU8(p) - 128) / 128; }
      if (bits == 16) { return ((u16(p) << 16) >> 16) / 32768; }
      if (bits == 24) { return (((__memLoadU8(p) | (__memLoadU8(p + 1) << 8) | (__memLoadU8(p + 2) << 16)) << 8) >> 8) / 8388608; }
      return u32(p) / 2147483648;
    }

    private static function tag(p:int, name:String):Boolean {
      for (var i:int = 0; i < 4; i++) {
        if (__memLoadU8(p + i) != name.charCodeAt(i)) { return false; }
      }
      return true;
    }

    private static function put(p:int, name:String):void {
      for (var i:int = 0; i < 4; i++) { __memStoreU8(p + i, name.charCodeAt(i)); }
    }

    private static function u16(p:int):int {
      return __memLoadU8(p) | (__memLoadU8(p + 1) << 8);
    }

    private static function u32(p:int):int {
      return __memLoadU8(p) | (__memLoadU8(p + 1) << 8) | (__memLoadU8(p + 2) << 16) | (__memLoadU8(p + 3) << 24);
    }

    private static function put16(p:int, v:int):void {
      __memStoreU8(p, v & 255);
      __memStoreU8(p + 1, (v >> 8) & 255);
    }

    private static function put32(p:int, v:int):void {
      put16(p, v & 0xFFFF);
      put16(p + 2, (v >> 16) & 0xFFFF);
    }
  }
}
