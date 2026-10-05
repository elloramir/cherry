/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/MethodInNamespace.as

package MethodInNamespace {
  public namespace ns1;
  public namespace ns2;

  public class BaseClass {
    public var i:int;

    ns1 function getI() : int {
      return i;
    }

    ns2 function getI() : int {
      return i + 2;
    }
  }

}

package MethodInNamespace {

  public class MethodInNamespace extends BaseClass {

    override ns1 function getI() : int {
      return i + 5;
    }

  }

}

package {
  import cherry.test.Assert;
  import MethodInNamespace.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new MethodInNamespace();
      Assert.eq( "obj.i = 12, obj.i", 12, (obj.i = 12, obj.i) );
      Assert.eq( "obj.ns1::getI()", 17, obj.ns1::getI() );
      Assert.eq( "obj.ns2::getI()", 14, obj.ns2::getI() );
    }
  }
}
