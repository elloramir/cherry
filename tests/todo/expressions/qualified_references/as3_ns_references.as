/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Expressions/QualifiedReferences/AS3NSReferences.as

package ns {
  public namespace N1="www.ecma-international.org"

  public namespace N3 = "flowershop.com";
  public namespace N4 = "flowershop.com";

  public class foo {
    var a = 0;
    N1 function A():*{
      if(a!=1) { return N1.toString()}
      else {return null}
    }

    N3 var flower1 = "Gerbera Daisy";
    N4 var flower2 = "Rose";
  }

}

package {
  import cherry.test.Assert;
  import ns.*;
  import cherry.test.Assert;
  var N1:*;

  public class Main {
    public function Main() {
      var f:foo = new foo();
      Assert.eq("f.N1::A()", "www.ecma-international.org", f.N1::A());
      Assert.eq("f.N3::flower1", "Gerbera Daisy", f.N3::flower1);
      Assert.eq("f.N4::flower2", "Rose", f.N4::flower2);
    }
  }
}
