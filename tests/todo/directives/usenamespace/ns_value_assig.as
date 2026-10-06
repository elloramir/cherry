/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/NSValueAssig.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;
  var N1:*;

  class A{
    namespace N1="www.ecma-international.org"

    namespace N3="flowershop.com";

    var a=0;
    N3 var flower1:String = "Gerbera Daisy";
    namespace N4 = "flowershop.com";
    N4 var flower2:String = "Rose";

    function a1():*{
      if(a!=1) { return N1.toString()}
      else {return null}
    }
    function a2():*{
      return N3::flower1
    }
    function a3():*{
      return N4::flower2
    }

  }

  public class Main {
    public function Main() {
      var obj:A = new A();
      Assert.eq("Namespacevalue", "www.ecma-international.org", obj.a1());
      Assert.eq("Getting variable", "Gerbera Daisy", obj.a2());
      Assert.eq("Getting variable", "Rose", obj.a3());
    }
  }
}
