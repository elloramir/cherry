/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetImpl.as

package GetSetImpl {

  interface IGetSet {
    function get x():Array
    function set x(a:Array)
    function get y():int
    function set y(i:int)
    function get boolean():Boolean
    function set boolean(b:Boolean)
    function get u():uint
    function set u(ui:uint)
    function get string():String
    function set string(s:String)
    function get noType()
    function set noType(nt:*)
  }

  public class GetSetImpl implements IGetSet {

    var _nt = "no type";
    var _x:Array = [1,2,3];
    var _y:int = -10;
    var _b:Boolean = true;
    var _u:uint = 1;
    var _s:String = "myString";

    public function get x():Array {
      return _x;
    }
    public function set x( a:Array ) {
      _x=a;
    }
    public function get y():int {
      return _y;
    }
    public function set y( i:int ) {
      _y=i;
    }
    public function get boolean():Boolean { return _b; }
    public function set boolean(b:Boolean) { _b=b; }
    public function get u():uint{ return _u; }
    public function set u(ui:uint) { _u=ui; }
    public function get string():String{ return _s; }
    public function set string(s:String) { _s=s; }
    public function get noType():*{ return _nt; }
    public function set noType(nt:*) { _nt=nt; }

    var _sfs1:Number = 99;
    var _sfs2:int = 0;
    public function get sfs1():Number{ return _sfs1; }
    public function get sfs2():int{ return _sfs2; }
    public function set sfs1(n:Number){
      _sfs1 = n;
    }
    public function set sfs2(i:int){
      this.sfs1 = i;
      _sfs2 = i;
    }

    var _sfg1:String = "FAILED";
    var _sfg2:uint = 0;
    public function get sfg1():String{ return _sfg1; }
    public function get sfg2():uint{
      sfg1 = "PASSED";
      return _sfg2;
    }
    public function set sfg1(s:String){ _sfg1 = s; }
    public function set sfg2(ui:uint){ _sfg2 = ui; }

    var _gfs1:String = "FAILED";
    var _gfs2:String = "PASSED";
    public function get gfs1():String{
      return _gfs1;
    }
    public function get gfs2():String{
      return _gfs2;
    }
    public function set gfs1(s:String){
      _gfs1=gfs2;
    }
    public function set gfs2(s:String){
      _gfs2=s;
    }

    var _gfg1:String = "PASSED";
    var _gfg2:String = "FAILED";
    public function get gfg1():String{
      return _gfg1;
    }
    public function get gfg2():String{
      return gfg1;
    }

    var _nosetter = "FAILED";
    public function get noSetter():*{ return _nosetter; }

    var _nogetter = "FAILED";
    public function set noGetter(s:*){ _nogetter = s; }

  }

}

package {
  import cherry.test.Assert;
  import GetSetImpl.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var OBJ = new GetSetImpl();
      Assert.eq("Get private var:int", -10, OBJ.y);
      Assert.eq("Set private var:int", 23334, (OBJ.y = 23334, OBJ.y));
      Assert.eq("Get private var:Array", "1,2,3", OBJ.x.toString());
      Assert.eq("Set private var:Array", "4,5,6", (OBJ.x = new Array(4,5,6), OBJ.x.toString()));
      Assert.eq("Get private var:Boolean", true, OBJ.boolean);
      Assert.eq("Set private var:Boolean", false, (OBJ.boolean = false, OBJ.boolean));
      Assert.eq("Get private var:uint", 1, OBJ.u);
      Assert.eq("Set private var:uint", 42, (OBJ.u = 42, OBJ.u));
      Assert.eq("Get private var:String", "myString", OBJ.string);
      Assert.eq("Set private var:String", "new string", (OBJ.string = "new string", OBJ.string));
      Assert.eq("Get private untyped var", "no type", OBJ.noType);
      Assert.eq("Set private untyped var", "new value", (OBJ.noType = "new value", OBJ.noType));
      try{
        var res = "not run";
        OBJ._x.toString();
        res = "no exception";
      } catch (e1) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:Array", "exception", res);
      }
      try{
        var res = "not run";
        OBJ._y.toString();
        res = "no exception";
      } catch (e2) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:int", "exception", res);
      }
      try{
        var res = "not run";
        OBJ._b.toString();
        res = "no exception";
      } catch (e3) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:Boolean", "exception", res);
      }
      try{
        var res = "not run";
        OBJ._u.toString();
        res = "no exception";
      } catch (e4) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:uint", "exception", res);
      }
      try{
        var res = "not run";
        OBJ._s.toString();
        res = "no exception";
      } catch (e5) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:String", "exception", res);
      }
      OBJ.sfs2 = 55;
      Assert.eq("Call setter from setter", 55, OBJ.sfs1);
      Assert.eq("Call setter from setter", 55, OBJ.sfs2);
      Assert.eq("Call setter from getter", 0, OBJ.sfg2);
      Assert.eq("Call setter from getter", "PASSED", OBJ.sfg1);
      OBJ.gfs1 = "FAILED";
      Assert.eq("Call getter from setter", "PASSED", OBJ.gfs1);
      Assert.eq("Call getter from setter", "PASSED", OBJ.gfs2);
      Assert.eq("Call getter from getter", "PASSED", OBJ.gfg1);
      Assert.eq("Call getter from getter", "PASSED", OBJ.gfg2);
      try{
        var res = "not run";
        OBJ.noSetter = "FAILED";
        res = "no exception";
      } catch (e6) {
        res = "exception";
      } finally {
        Assert.eq("call undefined setter", "exception", res);
      }
      try{
        var res = "not run";
        var got = OBJ.noGetter;
        res = "no exception";
      } catch (e7) {
        res = "exception";
      } finally {
        Assert.eq("call undefined getter", "exception", res);
      }
    }
  }
}
