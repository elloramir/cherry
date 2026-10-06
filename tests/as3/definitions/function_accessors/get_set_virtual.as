/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetVirtual.as

package GetSetVirtual {

  public class GetSetVirtual {

    var _nt = "no type";
    var _x:Array = [1,2,3];
    var _y:int = -10;
    var _b:Boolean = true;
    var _u:uint = 1;
    var _s:String = "myString";

    public virtual function get x():Array {
      return _x;
    }
    public virtual function set x( a:Array ) {
      _x=a;
    }
    public virtual function get y():int {
      return _y;
    }
    public virtual function set y( i:int ) {
      _y=i;
    }
    public virtual function get boolean():Boolean { return _b; }
    public virtual function set boolean(b:Boolean) { _b=b; }
    public virtual function get u():uint{ return _u; }
    public virtual function set u(ui:uint) { _u=ui; }
    public virtual function get string():String{ return _s; }
    public virtual function set string(s:String) { _s=s; }
    public virtual function get noType():String{ return _nt; }
    public virtual function set noType(nt:*) { _nt=nt; }

    var _sfs1:Number = 99;
    var _sfs2:int = 0;
    public virtual function get sfs1():Number{ return _sfs1; }
    public virtual function get sfs2():int{ return _sfs2; }
    public virtual function set sfs1(n:Number){
      _sfs1 = n;
    }
    public virtual function set sfs2(i:int){
      this.sfs1 = i;
      _sfs2 = i;
    }

    var _sfg1:String = "FAILED";
    var _sfg2:uint = 0;
    public virtual function get sfg1():String{ return _sfg1; }
    public virtual function get sfg2():uint{
      sfg1 = "PASSED";
      return _sfg2;
    }
    public virtual function set sfg1(s:String){ _sfg1 = s; }
    public virtual function set sfg2(ui:uint){ _sfg2 = ui; }

    var _gfs1:String = "FAILED";
    var _gfs2:String = "PASSED";
    public virtual function get gfs1():String{
      return _gfs1;
    }
    public virtual function get gfs2():String{
      return _gfs2;
    }
    public virtual function set gfs1(s:String){
      _gfs1=gfs2;
    }
    public virtual function set gfs2(s:String){
      _gfs2=s;
    }

    var _gfg1:String = "PASSED";
    var _gfg2:String = "FAILED";
    public virtual function get gfg1():String{
      return _gfg1;
    }
    public virtual function get gfg2():String{
      return gfg1;
    }

    var _nosetter = "FAILED";
    public virtual function get noSetter():*{ return _nosetter; }

    var _nogetter = "FAILED";
    public virtual function set noGetter(s:*){ _nogetter = s; }

  }

}

package {
  import cherry.test.Assert;
  import GetSetVirtual.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var OBJ = new GetSetVirtual();
      Assert.eq("Virtual getter:int", -10, OBJ.y);
      Assert.eq("Virtual setter:int", 23334, (OBJ.y = 23334, OBJ.y));
      Assert.eq("Virtual getter:Array", "1,2,3", OBJ.x.toString());
      Assert.eq("Virtual setter:Array", "4,5,6", (OBJ.x = new Array(4,5,6), OBJ.x.toString()));
      Assert.eq("Virtual getter:Boolean", true, OBJ.boolean);
      Assert.eq("Virtual setter:Boolean", false, (OBJ.boolean = false, OBJ.boolean));
      Assert.eq("Virtual getter:uint", 1, OBJ.u);
      Assert.eq("Virtual setter:uint", 42, (OBJ.u = 42, OBJ.u));
      Assert.eq("Virtual getter:String", "myString", OBJ.string);
      Assert.eq("Virtual setter:String", "new string", (OBJ.string = "new string", OBJ.string));
      Assert.eq("Virtual getter:untyped", "no type", OBJ.noType);
      Assert.eq("Virtual setter:untyped", "new value", (OBJ.noType = "new value", OBJ.noType));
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
