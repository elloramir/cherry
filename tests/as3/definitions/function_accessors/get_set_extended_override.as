/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetExtendedOverride.as

package GetSetExtendedOverride {

  internal class GetSetPrivateInternal {

    private var _nt:* = "no type";
    private var _x:Array = [1,2,3];
    private var _y:int = -10;
    private var _b:Boolean = true;
    private var _u:uint = 1;
    private var _s:String = "myString";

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
    public function get noType():String{ return _s; }
    public function set noType(nt:*) { _nt=nt; }

    private var _sfs1:Number = 99;
    private var _sfs2:int = 0;
    public function get sfs1():Number{ return _sfs1; }
    public function get sfs2():int{ return _sfs2; }
    public function set sfs1(n:Number){
      _sfs1 = n;
    }
    public function set sfs2(i:int){
      this.sfs1 = i;
      _sfs2 = i;
    }

    private var _sfg1:String = "FAILED";
    private var _sfg2:uint = 0;
    public function get sfg1():String{ return _sfg1; }
    public function get sfg2():uint{
      sfg1 = "PASSED";
      return _sfg2;
    }
    public function set sfg1(s:String){ _sfg1 = s; }
    public function set sfg2(ui:uint){ _sfg2 = ui; }

    private var _gfs1:String = "FAILED";
    private var _gfs2:String = "PASSED";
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

    private var _gfg1:String = "PASSED";
    private var _gfg2:String = "FAILED";
    public function get gfg1():String{
      return _gfg1;
    }
    public function get gfg2():String{
      return gfg1;
    }

    private var _nosetter:* = "FAILED";
    public function get noSetter():*{ return _nosetter; }

    private var _nogetter:* = "FAILED";
    public function set noGetter(s:*){ _nogetter = s; }

  }

  public class GetSetPrivate extends GetSetPrivateInternal{
    override public function get x():Array{
      return new Array(7,8,9);
    }
    override public function set y(i:int){

      super.y=-99;
    }

    public function get childX():*{
      return super.x;
    }

    public function get childY():int{
      super.y = 1976;
      return super.y;
    }

    private var _z:* = "FAILED";
    public function set childZ(p:String){
      _z = string;
    }
    public function get childZ():*{ return _z; }

    private var _w:* = "FAILED";
    public function set childW(p:String){
      _w = string = p;
    }
    public function get childW():* { return _w; }
  }

}

package {
  import cherry.test.Assert;
  import GetSetExtendedOverride.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var OBJ:* = new GetSetPrivate();
      Assert.eq("Get private var:int", -10, OBJ.y);
      Assert.eq("Set private var:int", -99, (OBJ.y = 23334, OBJ.y));
      Assert.eq("Get private var:Array", "7,8,9", OBJ.x.toString());
      Assert.eq("Set private var:Array", "7,8,9", (OBJ.x = new Array(4,5,6), OBJ.x.toString()));
      Assert.eq("Get private var:Boolean", true, OBJ.boolean);
      Assert.eq("Set private var:Boolean", false, (OBJ.boolean = false, OBJ.boolean));
      Assert.eq("Get private var:uint", 1, OBJ.u);
      Assert.eq("Set private var:uint", 42, (OBJ.u = 42, OBJ.u));
      Assert.eq("Get private var:String", "myString", OBJ.string);
      Assert.eq("Set private var:String", "new string", (OBJ.string = "new string", OBJ.string));
      try{
        var res:* = "not run";
        OBJ._x = 4;
        res = "no exception";
      } catch (e1) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:Array", "exception", res);
      }
      try{
        var res:* = "not run";
        OBJ._y = 4;
        res = "no exception";
      } catch (e2) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:int", "exception", res);
      }
      try{
        var res:* = "not run";
        OBJ._b = 4;
        res = "no exception";
      } catch (e3) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:Boolean", "exception", res);
      }
      try{
        var res:* = "not run";
        OBJ._u = 4;
        res = "no exception";
      } catch (e4) {
        res = "exception";
      } finally {
        Assert.eq("Access private var:uint", "exception", res);
      }
      try{
        var res:* = "not run";
        OBJ._s = 4;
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
        var res:* = "not run";
        OBJ.noSetter = "test";
        res = "no exception";
      } catch (e6) {
        res = "exception";
      } finally {
        Assert.eq("call undefined setter", "exception", res);
      }
      try{
        var res:* = "not run";
        OBJ.noGetter;
        res = "no exception";
      } catch (e7) {
        res = "exception";
      } finally {
        Assert.eq("call undefined getter", "exception", res);
      }
      Assert.eq("Call a parent getter from a child getter with super", "4,5,6", OBJ.childX.toString());
      Assert.eq("Call a parent setter from a child getter with super", 1976, OBJ.childY);
      OBJ.childZ = "FAILED";
      Assert.eq("Call a parent getter from a child setter", "new string", OBJ.childZ);
      OBJ.childW = "PASSED";
      Assert.eq("Call a parent getter from a child getter", "PASSED", OBJ.childW);
    }
  }
}
