/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Import/Importnamespace.as

package Importnamespace  {

  public namespace N1

}

package {
  import cherry.test.Assert;
  import Importnamespace.N1;
  import cherry.test.Assert;

  class A{
    public namespace N2
    N1 var x:Number = 4;
    N2 var x:Number = 6;

    public function a1():*{
      return N1::x
    }
    public function a2():*{
      return N2::x
    }
  }

  var x:Number;

  public class Main {
    public function Main() {
      x = 3;
      Assert.eq("Local variable", 3, x);
      var obj:A = new A();
      Assert.eq("Public namespace imported", 4, obj.a1());
      Assert.eq("Local namespace", 6, obj.a2());
    }
  }
}
