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

package {
  /** One pending setTimeout / setInterval (internal). */
  internal class TimerEntry {
    public var id:uint;
    public var fn:Function;
    public var due:Number;
    public var interval:Number;
    public var repeat:Boolean;
    public var args:Array;
    public var cancelled:Boolean;
  }

  public var __timerList:Array = [];
  public var __timerNext:uint = 1;

  private function addTimer(fn:Function, delay:Number, args:Array, repeat:Boolean):uint {
    var t:TimerEntry = new TimerEntry();
    t.id = __timerNext;
    __timerNext += 1;
    t.fn = fn;
    t.interval = delay < 0 ? 0 : delay;
    t.due = getTimer() + t.interval;
    t.repeat = repeat;
    t.args = args;
    __timerList.push(t);
    return t.id;
  }

  /** Calls `closure(args)` once after `delay` milliseconds; returns an id for clearTimeout(). */
  public function setTimeout(closure:Function, delay:Number, ...args):uint {
    return addTimer(closure, delay, args, false);
  }

  /** Calls `closure(args)` every `delay` milliseconds until clearInterval(); returns the id. */
  public function setInterval(closure:Function, delay:Number, ...args):uint {
    return addTimer(closure, delay, args, true);
  }

  private function cancelTimer(id:uint):void {
    var i:int = 0;
    while (i < __timerList.length) {
      var t:TimerEntry = __timerList[i];
      if (t.id == id) { t.cancelled = true; }
      i += 1;
    }
  }

  /** Cancels a setTimeout(). */
  public function clearTimeout(id:uint):void { cancelTimer(id); }

  /** Cancels a setInterval(). */
  public function clearInterval(id:uint):void { cancelTimer(id); }

  /**
   * Runs the timers that are due. Returns the milliseconds until the next one, or -1 when
   * none is left. The runtime calls this between frames, and after main() when there is no window.
   */
  public function __runTimers():Number {
    var now:Number = getTimer();
    var keep:Array = [];
    var next:Number = -1;
    var i:int = 0;
    var snapshot:Array = __timerList.slice();
    while (i < snapshot.length) {
      var t:TimerEntry = snapshot[i];
      i += 1;
      if (t.cancelled) { continue; }
      if (t.due <= now) {
        try { t.fn.apply(null, t.args); } catch (e:*) { __reportUncaught(e); }
        if (t.repeat && !t.cancelled) { t.due = now + (t.interval < 1 ? 1 : t.interval); }
        else { t.cancelled = true; }
      }
    }
    i = 0;
    while (i < __timerList.length) {
      var u:TimerEntry = __timerList[i];
      i += 1;
      if (u.cancelled) { continue; }
      keep.push(u);
      var wait:Number = u.due - now;
      if (wait < 0) { wait = 0; }
      if (next < 0 || wait < next) { next = wait; }
    }
    __timerList = keep;
    return next;
  }
}
