/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetStatic.as

package GetSetStaticPackage {

  public class GetSetStatic {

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

    private static var _sfs1:Number = 99;
    private static var _sfs2:int = 0;
    public static function get sfs1():Number{ return _sfs1; }
    public static function get sfs2():int{ return _sfs2; }
    public static function set sfs1(n:Number){
      _sfs1 = n;
    }
    public static function set sfs2(i:int){
      sfs1 = i;
      _sfs2 = i;
    }

    private static var _sfg1:String = "FAILED";
    private static var _sfg2:uint = 0;
    public static function get sfg1():String{ return _sfg1; }
    public static function get sfg2():uint{
      sfg1 = "PASSED";
      return _sfg2;
    }
    public static function set sfg1(s:String){ _sfg1 = s; }
    public static function set sfg2(ui:uint){ _sfg2 = ui; }

    private static var _gfs1:String = "FAILED";
    private static var _gfs2:String = "PASSED";
    public static function get gfs1():String{
      return _gfs1;
    }
    public static function get gfs2():String{
      return _gfs2;
    }
    public static function set gfs1(s:String){
      _gfs1=gfs2;
    }
    public static function set gfs2(s:String){
      _gfs2=s;
    }

    private static var _gfg1:String = "PASSED";
    private static var _gfg2:String = "FAILED";
    public static function get gfg1():String{
      return _gfg1;
    }
    public static function get gfg2():String{
      return gfg1;
    }

    private static var _nosetter = "FAILED";
    public static function get noSetter():*{ return _nosetter; }

    private static var _nogetter = "FAILED";
    public static function set noGetter(s:*){ _nogetter = s; }

  }

}

package GetSetStaticSameName {

  public class GetSetStaticSameName {

    private static var _nt = "no type";
    private static var _x:Array = [1,2,3];
    private static var _y:int = -10;
    private static var _b:Boolean = true;
    private static var _u:uint = 1;
    private static var _s:String = "myString";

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

    private static var _sfs1:Number = 99;
    private static var _sfs2:int = 0;
    public static function get sfs1():Number{ return _sfs1; }
    public static function get sfs2():int{ return _sfs2; }
    public static function set sfs1(n:Number){
      _sfs1 = n;
    }
    public static function set sfs2(i:int){
      sfs1 = i;
      _sfs2 = i;
    }

    private static var _sfg1:String = "FAILED";
    private static var _sfg2:uint = 0;
    public static function get sfg1():String{ return _sfg1; }
    public static function get sfg2():uint{
      sfg1 = "PASSED";
      return _sfg2;
    }
    public static function set sfg1(s:String){ _sfg1 = s; }
    public static function set sfg2(ui:uint){ _sfg2 = ui; }

    private static var _gfs1:String = "FAILED";
    private static var _gfs2:String = "PASSED";
    public static function get gfs1():String{
      return _gfs1;
    }
    public static function get gfs2():String{
      return _gfs2;
    }
    public static function set gfs1(s:String){
      _gfs1=gfs2;
    }
    public static function set gfs2(s:String){
      _gfs2=s;
    }

    private static var _gfg1:String = "PASSED";
    private static var _gfg2:String = "FAILED";
    public static function get gfg1():String{
      return _gfg1;
    }
    public static function get gfg2():String{
      return gfg1;
    }

    private static var _nosetter = "FAILED";
    public static function get noSetter():*{ return _nosetter; }

    private static var _nogetter = "FAILED";
    public static function set noGetter(s:*){ _nogetter = s; }

  }

}

package {
  import cherry.test.Assert;
  import GetSetStaticPackage.*;
  import GetSetStaticSameName.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      Assert.eq("Static getter var:int", -10, GetSetStatic.y);
      Assert.eq("Static setter var:int", 23334, (GetSetStatic.y = 23334, GetSetStatic.y));
      Assert.eq("Static getter var:Array", "1,2,3", GetSetStatic.x.toString());
      Assert.eq("Static setter var:Array", "4,5,6", (GetSetStatic.x = new Array(4,5,6), GetSetStatic.x.toString()));
      Assert.eq("Static getter var:Boolean", true, GetSetStatic.boolean);
      Assert.eq("Static setter var:Boolean", false, (GetSetStatic.boolean = false, GetSetStatic.boolean));
      Assert.eq("Static getter var:uint", 1, GetSetStatic.u);
      Assert.eq("Static setter var:uint", 42, (GetSetStatic.u = 42, GetSetStatic.u));
      Assert.eq("Static getter var:String", "myString", GetSetStatic.string);
      Assert.eq("Static setter var:String", "new string", (GetSetStatic.string = "new string", GetSetStatic.string));
      try{
        var res = "not run";
        Assert.eq("Access private var:Array", 4, GetSetStatic._x = 4);
        res = "no exception";
      } catch (e1) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:Array", "no exception", res);
      }
      try{
        var res = "not run";
        Assert.eq("Access private var:int", 4, GetSetStatic._y = 4);
        res = "no exception";
      } catch (e2) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:int", "no exception", res);
      }
      try{
        var res = "not run";
        Assert.eq("Access private var:Boolean", 4, GetSetStatic._b = 4);
        res = "no exception";
      } catch (e3) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:Boolean", "no exception", res);
      }
      try{
        var res = "not run";
        Assert.eq("Access private var:uint", 4, GetSetStatic._u = 4);
        res = "no exception";
      } catch (e4) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:uint", "no exception", res);
      }
      try{
        var res = "not run";
        Assert.eq("Access private var:String", 4, GetSetStatic._s = 4);
        res = "no exception";
      } catch (e5) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:String", "no exception", res);
      }
      GetSetStatic.sfs2 = 55;
      Assert.eq("Call setter from setter", 55, GetSetStatic.sfs1);
      Assert.eq("Call setter from setter", 55, GetSetStatic.sfs2);
      Assert.eq("Call setter from getter", 0, GetSetStatic.sfg2);
      Assert.eq("Call setter from getter", "PASSED", GetSetStatic.sfg1);
      GetSetStatic.gfs1 = "FAILED";
      Assert.eq("Call getter from setter", "PASSED", GetSetStatic.gfs1);
      Assert.eq("Call getter from setter", "PASSED", GetSetStatic.gfs2);
      Assert.eq("Call getter from getter", "PASSED", GetSetStatic.gfg1);
      Assert.eq("Call getter from getter", "PASSED", GetSetStatic.gfg2);
      try{
        var res = "not run";
        trace(GetSetStaticSameName.y);
        res = "no exception";
      } catch (e6) {
        res = "exception";
      } finally {
        Assert.eq("Access getter in class in package of same name", "exception", res);
      }
      try{
        var res = "not run";
        var someVar = GetSetStatic.n;
        res = "no exception";
      } catch (e7) {
        res = "exception";
      } finally {
        Assert.eq("Get non-static var:Number", "exception", res);
      }
      try{
        var res = "not run";
        GetSetStatic.n = 5.55;
        res = GetSetStatic.n;
      } catch (e8) {
        res = "exception";
      } finally {
        Assert.eq("Set non-static var:Number", 5.55, res);
      }
    }
  }
}
