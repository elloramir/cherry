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
  /**
   * A point in time with millisecond precision (UTC milliseconds since 1970-01-01).
   * `new Date()` is now; `new Date(ms)`, `new Date("2024-03-05T10:00:00Z")` and
   * `new Date(year, month, day, hours, minutes, seconds, ms)` build other dates.
   */
  public class Date {
    private static const DAYS:Array = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    private static const MONTHS:Array = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

    private var t:Number;

    public function Date(...args) {
      if (args.length == 0) { t = date_now(); }
      else if (args.length == 1) {
        var a:* = args[0];
        if (a is String) { t = Date.parse(a); } else { t = a; }
      } else {
        var y:Number = args[0];
        var mo:Number = args[1];
        var d:Number = args.length > 2 ? args[2] : 1;
        var h:Number = args.length > 3 ? args[3] : 0;
        var mi:Number = args.length > 4 ? args[4] : 0;
        var s:Number = args.length > 5 ? args[5] : 0;
        var ms:Number = args.length > 6 ? args[6] : 0;
        t = fromLocal(make(y, mo, d, h, mi, s, ms));
      }
    }

    private static function daysFromCivil(year:Number, month:Number, day:Number):Number {
      var y:Number = month <= 2 ? year - 1 : year;
      var era:Number = Math.floor(y / 400);
      var yoe:Number = y - era * 400;
      var mp:Number = (month + 9) % 12;
      var doy:Number = Math.floor((153 * mp + 2) / 5) + day - 1;
      var doe:Number = yoe * 365 + Math.floor(yoe / 4) - Math.floor(yoe / 100) + doy;
      return era * 146097 + doe - 719468;
    }

    /** Milliseconds for the given fields, treated as a UTC wall clock. Month and other fields may overflow. */
    private static function make(year:Number, month:Number, day:Number, h:Number, mi:Number, s:Number, ms:Number):Number {
      var y:Number = year + Math.floor(month / 12);
      var m:Number = month - Math.floor(month / 12) * 12;
      var days:Number = daysFromCivil(y, m + 1, 1) + (day - 1);
      return days * 86400000 + h * 3600000 + mi * 60000 + s * 1000 + ms;
    }

    /** [year, month 0-11, day 1-31] of a day count since the epoch. */
    private static function civil(days:Number):Array {
      var z:Number = days + 719468;
      var era:Number = Math.floor(z / 146097);
      var doe:Number = z - era * 146097;
      var yoe:Number = Math.floor((doe - Math.floor(doe / 1460) + Math.floor(doe / 36524) - Math.floor(doe / 146096)) / 365);
      var y:Number = yoe + era * 400;
      var doy:Number = doe - (365 * yoe + Math.floor(yoe / 4) - Math.floor(yoe / 100));
      var mp:Number = Math.floor((5 * doy + 2) / 153);
      var d:Number = doy - Math.floor((153 * mp + 2) / 5) + 1;
      var m:Number = mp < 10 ? mp + 3 : mp - 9;
      return [m <= 2 ? y + 1 : y, m - 1, d];
    }

    private static function fromLocal(wall:Number):Number {
      var guess:Number = wall - date_tzEast(wall) * 60000;
      return wall - date_tzEast(guess) * 60000;
    }

    private function wall(local:Boolean):Number {
      return local ? t + date_tzEast(t) * 60000 : t;
    }

    private function part(local:Boolean, which:int):Number {
      var w:Number = wall(local);
      var days:Number = Math.floor(w / 86400000);
      var rest:Number = w - days * 86400000;
      if (which == 0 || which == 1 || which == 2) { var c:Array = civil(days); return c[which]; }
      if (which == 3) { return (days + 4) % 7 < 0 ? (days + 4) % 7 + 7 : (days + 4) % 7; }
      if (which == 4) { return Math.floor(rest / 3600000); }
      if (which == 5) { return Math.floor(rest / 60000) % 60; }
      if (which == 6) { return Math.floor(rest / 1000) % 60; }
      return rest % 1000;
    }

    private function setParts(local:Boolean, which:int, value:Number):void {
      var y:Number = part(local, 0);
      var mo:Number = part(local, 1);
      var d:Number = part(local, 2);
      var h:Number = part(local, 4);
      var mi:Number = part(local, 5);
      var s:Number = part(local, 6);
      var ms:Number = part(local, 7);
      if (which == 0) { y = value; }
      else if (which == 1) { mo = value; }
      else if (which == 2) { d = value; }
      else if (which == 4) { h = value; }
      else if (which == 5) { mi = value; }
      else if (which == 6) { s = value; }
      else { ms = value; }
      var w:Number = make(y, mo, d, h, mi, s, ms);
      t = local ? fromLocal(w) : w;
    }

    /** Milliseconds since 1970-01-01 00:00 UTC. */
    public function getTime():Number { return t; }
    /** Sets the time value (milliseconds since the epoch). */
    public function setTime(v:Number):Number { t = v; return t; }
    /** Same as getTime(). */
    public function valueOf():Number { return t; }
    /** Milliseconds since the epoch. */
    public function get time():Number { return t; }
    public function set time(v:Number):void { t = v; }

    /** The year, in local time. */
    public function getFullYear():Number { return part(true, 0); }
    /** The month (0-11), in local time. */
    public function getMonth():Number { return part(true, 1); }
    /** The day of the month (1-31), in local time. */
    public function getDate():Number { return part(true, 2); }
    /** The day of the week (0 is Sunday), in local time. */
    public function getDay():Number { return part(true, 3); }
    /** The hour (0-23), in local time. */
    public function getHours():Number { return part(true, 4); }
    /** The minute (0-59), in local time. */
    public function getMinutes():Number { return part(true, 5); }
    /** The second (0-59), in local time. */
    public function getSeconds():Number { return part(true, 6); }
    /** The millisecond (0-999), in local time. */
    public function getMilliseconds():Number { return part(true, 7); }
    /** The year, in UTC. */
    public function getUTCFullYear():Number { return part(false, 0); }
    /** The month (0-11), in UTC. */
    public function getUTCMonth():Number { return part(false, 1); }
    /** The day of the month (1-31), in UTC. */
    public function getUTCDate():Number { return part(false, 2); }
    /** The day of the week (0 is Sunday), in UTC. */
    public function getUTCDay():Number { return part(false, 3); }
    /** The hour (0-23), in UTC. */
    public function getUTCHours():Number { return part(false, 4); }
    /** The minute (0-59), in UTC. */
    public function getUTCMinutes():Number { return part(false, 5); }
    /** The second (0-59), in UTC. */
    public function getUTCSeconds():Number { return part(false, 6); }
    /** The millisecond (0-999), in UTC. */
    public function getUTCMilliseconds():Number { return part(false, 7); }
    /** Minutes the local time is behind UTC (positive west of Greenwich). */
    public function getTimezoneOffset():Number { return -date_tzEast(t); }
    /** Minutes the local time is behind UTC. */
    public function get timezoneOffset():Number { return getTimezoneOffset(); }

    /** Sets the year in local time and returns the new time value. */
    public function setFullYear(v:Number):Number { setParts(true, 0, v); return t; }
    /** Sets the month (0-11) in local time and returns the new time value. */
    public function setMonth(v:Number):Number { setParts(true, 1, v); return t; }
    /** Sets the day of the month (1-31) in local time and returns the new time value. */
    public function setDate(v:Number):Number { setParts(true, 2, v); return t; }
    /** Sets the hour (0-23) in local time and returns the new time value. */
    public function setHours(v:Number):Number { setParts(true, 4, v); return t; }
    /** Sets the minute (0-59) in local time and returns the new time value. */
    public function setMinutes(v:Number):Number { setParts(true, 5, v); return t; }
    /** Sets the second (0-59) in local time and returns the new time value. */
    public function setSeconds(v:Number):Number { setParts(true, 6, v); return t; }
    /** Sets the millisecond (0-999) in local time and returns the new time value. */
    public function setMilliseconds(v:Number):Number { setParts(true, 7, v); return t; }
    /** Sets the year in UTC and returns the new time value. */
    public function setUTCFullYear(v:Number):Number { setParts(false, 0, v); return t; }
    /** Sets the month (0-11) in UTC and returns the new time value. */
    public function setUTCMonth(v:Number):Number { setParts(false, 1, v); return t; }
    /** Sets the day of the month (1-31) in UTC and returns the new time value. */
    public function setUTCDate(v:Number):Number { setParts(false, 2, v); return t; }
    /** Sets the hour (0-23) in UTC and returns the new time value. */
    public function setUTCHours(v:Number):Number { setParts(false, 4, v); return t; }
    /** Sets the minute (0-59) in UTC and returns the new time value. */
    public function setUTCMinutes(v:Number):Number { setParts(false, 5, v); return t; }
    /** Sets the second (0-59) in UTC and returns the new time value. */
    public function setUTCSeconds(v:Number):Number { setParts(false, 6, v); return t; }
    /** Sets the millisecond (0-999) in UTC and returns the new time value. */
    public function setUTCMilliseconds(v:Number):Number { setParts(false, 7, v); return t; }

    /** The year, in local time. */
    public function get fullYear():Number { return part(true, 0); }
    public function set fullYear(v:Number):void { setParts(true, 0, v); }
    /** The month (0-11), in local time. */
    public function get month():Number { return part(true, 1); }
    public function set month(v:Number):void { setParts(true, 1, v); }
    /** The day of the month (1-31), in local time. */
    public function get date():Number { return part(true, 2); }
    public function set date(v:Number):void { setParts(true, 2, v); }
    /** The day of the week (0 is Sunday), in local time. */
    public function get day():Number { return part(true, 3); }
    /** The hour (0-23), in local time. */
    public function get hours():Number { return part(true, 4); }
    public function set hours(v:Number):void { setParts(true, 4, v); }
    /** The minute (0-59), in local time. */
    public function get minutes():Number { return part(true, 5); }
    public function set minutes(v:Number):void { setParts(true, 5, v); }
    /** The second (0-59), in local time. */
    public function get seconds():Number { return part(true, 6); }
    public function set seconds(v:Number):void { setParts(true, 6, v); }
    /** The millisecond (0-999), in local time. */
    public function get milliseconds():Number { return part(true, 7); }
    public function set milliseconds(v:Number):void { setParts(true, 7, v); }

    private static function pad(n:Number, width:int):String {
      var s:String = String(Math.floor(n));
      while (s.length < width) { s = "0" + s; }
      return s;
    }

    /** "Fri Oct 4 2024 12:30:00 GMT-0300" */
    public function toString():String {
      var off:Number = date_tzEast(t);
      var sign:String = off < 0 ? "-" : "+";
      var a:Number = Math.abs(off);
      return toDateString() + " " + toTimeString() + " GMT" + sign + pad(Math.floor(a / 60), 2) + pad(a % 60, 2);
    }

    /** "Fri Oct 4 2024" */
    public function toDateString():String {
      return String(DAYS[getDay()]) + " " + String(MONTHS[getMonth()]) + " " + getDate() + " " + getFullYear();
    }

    /** "12:30:00" */
    public function toTimeString():String {
      return pad(getHours(), 2) + ":" + pad(getMinutes(), 2) + ":" + pad(getSeconds(), 2);
    }

    /** "Fri, 04 Oct 2024 15:30:00 GMT" */
    public function toUTCString():String {
      return String(DAYS[getUTCDay()]) + ", " + pad(getUTCDate(), 2) + " " + String(MONTHS[getUTCMonth()]) + " " +
        getUTCFullYear() + " " + pad(getUTCHours(), 2) + ":" + pad(getUTCMinutes(), 2) + ":" + pad(getUTCSeconds(), 2) + " GMT";
    }

    /** "2024-10-04T15:30:00.000Z" */
    public function toISOString():String {
      return pad(getUTCFullYear(), 4) + "-" + pad(getUTCMonth() + 1, 2) + "-" + pad(getUTCDate(), 2) + "T" +
        pad(getUTCHours(), 2) + ":" + pad(getUTCMinutes(), 2) + ":" + pad(getUTCSeconds(), 2) + "." +
        pad(getUTCMilliseconds(), 3) + "Z";
    }

    /** Current time in milliseconds. */
    public static function now():Number { return date_now(); }

    /** Milliseconds for UTC fields (month is 0-11). */
    public static function UTC(year:Number, month:Number, date:Number = 1, hours:Number = 0, minutes:Number = 0, seconds:Number = 0, ms:Number = 0):Number {
      return make(year, month, date, hours, minutes, seconds, ms);
    }

    /** Parses "YYYY-MM-DD", "YYYY-MM-DDTHH:MM:SS(.mmm)(Z)"; NaN on failure. */
    public static function parse(s:String):Number {
      if (s.length < 10) { return NaN; }
      var y:Number = parseInt(s.substr(0, 4));
      var mo:Number = parseInt(s.substr(5, 2));
      var d:Number = parseInt(s.substr(8, 2));
      if (isNaN(y) || isNaN(mo) || isNaN(d)) { return NaN; }
      var h:Number = 0;
      var mi:Number = 0;
      var sec:Number = 0;
      var ms:Number = 0;
      if (s.length >= 16) {
        h = parseInt(s.substr(11, 2));
        mi = parseInt(s.substr(14, 2));
      }
      if (s.length >= 19) { sec = parseInt(s.substr(17, 2)); }
      if (s.length >= 23 && s.charAt(19) == ".") { ms = parseInt(s.substr(20, 3)); }
      var w:Number = make(y, mo - 1, d, h, mi, sec, ms);
      if (s.indexOf("Z") >= 0) { return w; }
      return fromLocal(w);
    }
  }
}
