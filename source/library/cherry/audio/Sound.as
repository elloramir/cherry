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
   * Samples handed to the mixer, ready to be played any number of times at once. It does not need the window. Where there is no audio
   * device it is still made, and plays nothing. Like every object it is freed once nothing refers to it, and that stops its voices:
   * keep it in a field, not in a local of the function that plays it.
   *
   * <pre>
   * var shot:Sound = Sound.load("shot.wav");
   * shot.play(0.8, -0.3, 1.1);
   * </pre>
   */
  public class Sound {
    /** The number of the sound in the mixer, 0 once disposed. */
    public var id:int;
    /** Sample frames. */
    public var frames:int;
    /** 1 (mono) or 2 (stereo). */
    public var channels:int;
    /** Frames a second. */
    public var rate:int;

    /**
     * Copies `frames` frames of 32-bit float samples (`samples` is a pointer into linear memory, `frames * channels * 4` bytes, the
     * channels of a frame side by side) to the mixer, which plays them `rate` frames a second.
     */
    public function Sound(samples:int, frames:int, channels:int = 1, rate:int = 44100) {
      if (frames < 1) { throw new RangeError("invalid sound length " + frames); }
      if (channels != 1 && channels != 2) { throw new RangeError("a sound has 1 or 2 channels, not " + channels); }
      if (rate < 1000 || rate > 384000) { throw new RangeError("invalid sample rate " + rate); }
      this.frames = frames;
      this.channels = channels;
      this.rate = rate;
      id = sound_load(samples, frames, channels, rate);
      if (id == 0) { throw new Error("could not load a sound of " + frames + " frames"); }
    }

    /** Reads a WAV file into a new Sound; the samples in memory are freed once the mixer has them. */
    public static function load(path:String):Sound {
      var wave:Wave = Wave.load(path);
      var sound:Sound = new Sound(wave.data.pointer, wave.frames, wave.channels, wave.rate);
      wave.data.dispose();
      return sound;
    }

    /** A sound made of a Wave. */
    public static function fromWave(wave:Wave):Sound {
      return new Sound(wave.data.pointer, wave.frames, wave.channels, wave.rate);
    }

    /** Seconds it lasts at its own pitch. */
    public function get duration():Number { return frames / rate; }

    /**
     * Plays it from the start and returns the voice that plays it. `volume` from 0, `pan` from -1 (left) to 1 (right), `pitch` the
     * speed (2 is an octave up), `loop` plays it again and again until the voice stops. When every voice is busy the oldest one that
     * does not loop is taken; when they all loop the voice returned plays nothing.
     */
    public function play(volume:Number = 1, pan:Number = 0, pitch:Number = 1, loop:Boolean = false):Voice {
      if (id == 0) { throw new Error("the sound was disposed"); }
      return new Voice(sound_play(id, volume, pan, pitch, loop), volume, pan, pitch);
    }

    /** Stops the voices that play it and frees it. */
    public function dispose():void {
      if (id != 0) { sound_free(id); }
      id = 0;
    }

    private static native function sound_load(samples:int, frames:int, channels:int, rate:int):int;
    private static native function sound_play(id:int, volume:Number, pan:Number, pitch:Number, loop:Boolean):int;
    private static native function sound_free(id:int):void;
  }
}
