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
   * The mixer as a whole: one stereo output that every `Voice` plays into. Nothing to construct, it is all static. It starts with
   * the first `Sound`.
   *
   * <pre>
   * Audio.volume = 0.7;
   * Audio.paused = true;   // the game is paused: every voice holds its place
   * </pre>
   */
  public class Audio {
    /** How many voices can play at once. */
    public static const VOICES:int = 64;

    private static var level:Number = 1;
    private static var held:Boolean = false;

    /** True when there is a device to play to (it is false, and everything plays silently, on a machine with no sound). */
    public static function get isAvailable():Boolean { return audio_isAvailable(); }

    /** Frames a second the device plays. */
    public static function get rate():int { return audio_rate(); }

    /** Loudness of everything, from 0; 1 leaves each voice as it is. */
    public static function get volume():Number { return level; }
    public static function set volume(value:Number):void {
      level = value < 0 ? 0 : value;
      audio_setVolume(level);
    }

    /** While paused nothing is heard and every voice holds its place. */
    public static function get paused():Boolean { return held; }
    public static function set paused(value:Boolean):void {
      held = value;
      audio_setPaused(value);
    }

    /** How many voices are playing now. */
    public static function get voiceCount():int { return audio_voiceCount(); }

    /** Stops every voice. */
    public static function stopAll():void { audio_stopAll(); }

    private static native function audio_isAvailable():Boolean;
    private static native function audio_rate():int;
    private static native function audio_setVolume(volume:Number):void;
    private static native function audio_setPaused(on:Boolean):void;
    private static native function audio_voiceCount():int;
    private static native function audio_stopAll():void;
  }
}
