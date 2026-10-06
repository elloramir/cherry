/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSetPropertyMixup.as

package GetSetPropertyMixup {

  public class GetSetPropertyMixup {

    var _foo = "foo";
    var _poo = "poo";
    var _loo = "loo";
    var _boo = "boo";

    public function get foo():String {
      return _loo;
    }
    public function set foo( s:String ) {
      _foo=s;
    }

    public function get fooForReal():String {
      return _foo;
    }
    public function set fooForReal( s:String ) {
      _foo=s;
    }
    public function get poo():String {
      return _poo;
    }
    public function set poo( s:String ) {
      _boo = s;
    }
    public function set loo(s:String) {
      _loo = s;
    }
    public function get loo():String {
      return _loo;
    }
    public function set boo(s:String) {
      _boo = s;
    }
    public function get boo():String {
      return _boo;
    }

  }

}

package {
  import cherry.test.Assert;
  import GetSetPropertyMixup.*;
  import cherry.test.Assert;

  var w:*;

  public class Main {
    public function Main() {
      w = new GetSetPropertyMixup();
      Assert.eq("Get foo which gets _loo", "loo", w.foo);
      w.foo = "foo new";
      Assert.eq("Set foo which sets foo, check _foo for real" , "foo new", w.fooForReal);
      Assert.eq("Set foo which sets foo, check _loo" , "loo", w.loo);
      Assert.eq("Get poo", "poo", w.poo);
      w.poo = "poo new";
      Assert.eq("Set poo which sets _boo, check _boo", "poo new", w.boo);
      Assert.eq("Set poo which sets _boo, check _poo", "poo", w.poo);
    }
  }
}
