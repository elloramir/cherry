/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetStaticExtended.as

package GetSetStaticExtended {

  internal class GetSetStaticInternal {

    private static var _nt = "no type";
    private static var _x:Array = [1,2,3];
    private static var _y:int = -10;
    private static var _b:Boolean = true;
    private static var _u:uint = 1;
    private static var _s:String = "myString";

    private var _n:Number = 555;

    public static function get n():Number {
      return _n;
    }

    public static function set n(num:*):void {
      _n = num;
    }

    public static function get x():Array {
      return _x;
    }
    public static function set x( a:Array ) {
      _x=a;
    }
    public static function get y():int {
      return _y;
    }
    public static function set y( i:int ) {
      _y=i;
    }
    public static function get boolean():Boolean { return _b; }
    public static function set boolean(b:Boolean) { _b=b; }
    public static function get u():uint{ return _u; }
    public static function set u(ui:uint) { _u=ui; }
    public static function get string():String{ return _s; }
    public static function set string(s:String) { _s=s; }
    public static function get noType():String{ return _s; }
    public static function set noType(nt:*) { _nt=nt; }

  }
  public class GetSetStatic extends GetSetStaticInternal {

  }

}

package {
  import cherry.test.Assert;
  import GetSetStaticExtended.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var res:*;
      try {
        Assert.eq("Static getter var:int", undefined, GetSetStatic.y);
        res  = "no exception";
      } catch(e1) {
        res = "exception";
      }
      Assert.eq("Static getter var:int", "no exception", res);
      try {
        Assert.eq("Static setter var:int", 23334, (GetSetStatic.y = 23334, GetSetStatic.y));
        res  = "no exception";
      } catch(e2) {
        res = "exception";
      }
      Assert.eq("Static setter var:int", "no exception", res);
      try {

        GetSetStatic.x.toString();
        res  = "no exception";
      } catch(e3) {
        res = "exception";
      }
      Assert.eq("Static getter var:Array", "exception", res);
      try {
        Assert.eq("Static setter var:Array", "4,5,6", (GetSetStatic.x = new Array(4,5,6), GetSetStatic.x.toString()));
        res  = "no exception";
      } catch(e4) {
        res = "exception";
      }
      Assert.eq("Static setter var:Array", "no exception", res);
      try {
        Assert.eq("Static getter var:Boolean", undefined, GetSetStatic.boolean);
        res  = "no exception";
      } catch(e5) {
        res = "exception";
      }
      Assert.eq("Static getter var:Boolean", "no exception", res);
      try {
        Assert.eq("Static setter var:Boolean", false, (GetSetStatic.boolean = false, GetSetStatic.boolean));
        res  = "no exception";
      } catch(e6) {
        res = "exception";
      }
      Assert.eq("Static setter var:Boolean", "no exception", res);
      try {
        Assert.eq("Static getter var:uint", undefined, GetSetStatic.u);
        res  = "no exception";
      } catch(e7) {
        res = "exception";
      }
      Assert.eq("Static getter var:uint", "no exception", res);
      try {
        Assert.eq("Static setter var:uint", 42, (GetSetStatic.u = 42, GetSetStatic.u));
        res  = "no exception";
      } catch(e8) {
        res = "exception";
      }
      Assert.eq("Static setter var:uint", "no exception", res);
      try {
        Assert.eq("Static getter var:String", undefined, GetSetStatic.string);
        res  = "no exception";
      } catch(e9) {
        res = "exception";
      }
      Assert.eq("Static getter var:String", "no exception", res);
      try {
        Assert.eq("Static setter var:String", "new string", (GetSetStatic.string = "new string", GetSetStatic.string));
        res  = "no exception";
      } catch(e10) {
        res = "exception";
      }
      Assert.eq("Static setter var:String", "no exception", res);
    }
  }
}
