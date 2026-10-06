/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetExtended.as

package GetSetExtended{

  internal class GetSetPrivateInternal {

    private var _nt = "no type";
    private var _x:Array = [1,2,3];
    private var _y:int = -10;
    private var _b:Boolean = true;
    private var _u:uint = 1;
    private var _s:String = "myString";
    private var _n:Number = 555;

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
    public function set boolean(b:Boolean):void { _b=b; }
    public function get u():uint{ return _u; }
    public function set u(u:uint):void { _u=u; }
    public function get n():Number{ return _n; }
    public function set n(num:Number):void { _n=num; }
    public function get string():String{ return _s; }
    public function set string(s:String):void { _s=s; }
    public function get noType():String{ return _s; }
    public function set noType(nt:*):void { _nt=nt; }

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

    private var _nosetter = "FAILED";
    public function get noSetter():*{ return _nosetter; }

    private var _nogetter = "FAILED";
    public function set noGetter(s:*){ _nogetter = s; }

  }
  public class GetSetPrivate extends GetSetPrivateInternal{

  }

}

package {
  import cherry.test.Assert;
  import GetSetExtended.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var OBJ = new GetSetPrivate();
      Assert.eq("Get private var:int", -10, OBJ.y);
      Assert.eq("Set private var:int", 23334, (OBJ.y = 23334, OBJ.y));
      Assert.eq("Get private var:Number", 555, OBJ.n);
      Assert.eq("Set private var:Number", 23334, (OBJ.n = 23334, OBJ.n));
      Assert.eq("Get private var:Array", "1,2,3", OBJ.x.toString());
      Assert.eq("Set private var:Array", "4,5,6", (OBJ.x = new Array(4,5,6), OBJ.x.toString()));
      Assert.eq("Get private var:Boolean", true, OBJ.boolean);
      Assert.eq("Set private var:Boolean", false, (OBJ.boolean = false, OBJ.boolean));
      Assert.eq("Get private var:uint", 1, OBJ.u);
      Assert.eq("Set private var:uint", 42, (OBJ.u = 42, OBJ.u));
      Assert.eq("Get private var:String", "myString", OBJ.string);
      Assert.eq("Set private var:String", "new string", (OBJ.string = "new string", OBJ.string));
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
