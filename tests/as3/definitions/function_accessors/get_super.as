/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/FunctionAccessors/GetSuper.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class A
  {
    var _v:Number = 0;

    function get v():Number
    {
      return _v;
    }

    function set v(value:Number)
    {
      _v = value;
    }
  }
  class B extends A
  {
    override function get v():Number
    {

      return super.v + 1;
    }
  }

  public class Main {
    public function Main() {
      var b:B = new B();
      try{
        var res = "not run";
        b.v;
        res = "no exception";
      } catch (e) {
        res = "exception";
      } finally {
        Assert.eq("Getter calling super", "no exception", res);
      }
      try{
        var res = "not run";
        b.v = 1;
        res = "no exception";
        Assert.eq("Setting value whose getter calls super", 2, b.v);
      } catch (e) {
        res = "exception";
      } finally {
        Assert.eq("Infinite recursion getter calling super", "no exception", res);
      }
    }
  }
}
