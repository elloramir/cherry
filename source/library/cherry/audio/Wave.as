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
  import cherry.fs.FS;

  /**
   * Sound in memory: `frames` sample frames of `channels` samples each (1 mono, 2 stereo, left first), played `rate` frames a second,
   * as 32-bit floats from -1 to 1 (`data`). Nothing here plays; make a `Sound` from it to hear it.
   *
   * <pre>
   * var wave:Wave = Wave.load("shot.wav");
   * var shot:Sound = new Sound(wave.data.pointer, wave.frames, wave.channels, wave.rate);
   * </pre>
   */
  public class Wave {
    /** Sample frames: one sample for each channel. */
    public var frames:int;
    /** 1 (mono) or 2 (stereo). */
    public var channels:int;
    /** Frames a second. */
    public var rate:int;
    /** 4 bytes per sample, the channels of a frame side by side, frame after frame. */
    public var data:ByteArray;

    /** Silence of `frames` frames. */
    public function Wave(frames:int, channels:int = 1, rate:int = 44100) {
      if (frames < 1) { throw new RangeError("invalid wave length " + frames); }
      if (channels != 1 && channels != 2) { throw new RangeError("a wave has 1 or 2 channels, not " + channels); }
      if (rate < 1000 || rate > 384000) { throw new RangeError("invalid sample rate " + rate); }
      this.frames = frames;
      this.channels = channels;
      this.rate = rate;
      data = new ByteArray();
      data.length = frames * channels * 4;
    }

    /** Reads a WAV file, see `Wav.decode`. */
    public static function load(path:String):Wave {
      return Wav.decode(FS.readBytes(path));
    }

    /** Writes it to `path` as a 16-bit WAV file. */
    public function save(path:String):void {
      FS.writeBytes(path, Wav.encode(this));
    }

    /** Seconds it lasts. */
    public function get duration():Number { return frames / rate; }

    /** The sample of `channel` in `frame`. */
    public function sample(frame:int, channel:int = 0):Number {
      if (frame < 0 || frame >= frames || channel < 0 || channel >= channels) { return 0; }
      return __memLoadF32(data.pointer + (frame * channels + channel) * 4);
    }

    /** Sets the sample of `channel` in `frame`, clamped to -1..1. */
    public function setSample(frame:int, channel:int, value:Number):void {
      if (frame < 0 || frame >= frames || channel < 0 || channel >= channels) { return; }
      __memStoreF32(data.pointer + (frame * channels + channel) * 4, value < -1 ? -1 : (value > 1 ? 1 : value));
    }
  }
}
