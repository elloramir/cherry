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
   * A sound being played, returned by `Sound.play`. What is set on it changes the sound as it plays; once the sound ended or was
   * stopped, `isPlaying` is false and the rest does nothing.
   *
   * <pre>
   * var engine:Voice = engineSound.play(0.5, 0, 1, true);
   * engine.pitch = 1 + speed / 10;
   * engine.stop();
   * </pre>
   */
  public class Voice {
    /** The number of the voice in the mixer; 0 is a voice that plays nothing. */
    public var id:int;

    private var level:Number;
    private var side:Number;
    private var speed:Number;
    private var held:Boolean;

    /** Made by `Sound.play`. */
    public function Voice(id:int, volume:Number = 1, pan:Number = 0, pitch:Number = 1) {
      this.id = id;
      level = volume < 0 ? 0 : volume;
      side = pan < -1 ? -1 : (pan > 1 ? 1 : pan);
      speed = pitch < 0.01 ? 0.01 : (pitch > 16 ? 16 : pitch);
    }

    /** True until it ends or is stopped, paused or not. */
    public function get isPlaying():Boolean { return id != 0 && voice_isPlaying(id); }

    /** Seconds played from the start of the sound (it starts over each time a loop does). */
    public function get position():Number { return id != 0 ? voice_position(id) : 0; }

    /** Loudness from 0, 1 as recorded. Changes are smoothed over a few milliseconds. */
    public function get volume():Number { return level; }
    public function set volume(value:Number):void {
      level = value < 0 ? 0 : value;
      if (id != 0) { voice_setVolume(id, level); }
    }

    /** From -1 (left) to 1 (right). */
    public function get pan():Number { return side; }
    public function set pan(value:Number):void {
      side = value < -1 ? -1 : (value > 1 ? 1 : value);
      if (id != 0) { voice_setPan(id, side); }
    }

    /** Speed of playback: 1 as recorded, 2 an octave up and twice as fast. */
    public function get pitch():Number { return speed; }
    public function set pitch(value:Number):void {
      speed = value < 0.01 ? 0.01 : (value > 16 ? 16 : value);
      if (id != 0) { voice_setPitch(id, speed); }
    }

    /** A paused voice keeps its place and stays silent until it is not. */
    public function get paused():Boolean { return held; }
    public function set paused(value:Boolean):void {
      held = value;
      if (id != 0) { voice_setPaused(id, value); }
    }

    /** Stops it for good. */
    public function stop():void {
      if (id != 0) { voice_stop(id); }
      id = 0;
    }

    private static native function voice_isPlaying(id:int):Boolean;
    private static native function voice_position(id:int):Number;
    private static native function voice_setVolume(id:int, volume:Number):void;
    private static native function voice_setPan(id:int, pan:Number):void;
    private static native function voice_setPitch(id:int, pitch:Number):void;
    private static native function voice_setPaused(id:int, on:Boolean):void;
    private static native function voice_stop(id:int):void;
  }
}
