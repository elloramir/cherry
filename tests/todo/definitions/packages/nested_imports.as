/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Packages/NestedImports.as

package NestedImports {

  public namespace Kitty;

  public interface IClickable {
    function whoAmI():String;
  }
  public class A {
    public function whoAmI():String {
      return "A";
    }

  }

}

package pA {
  import NestedImports.*;

}

package pB {
  import pA.*;
}

package {
  import cherry.test.Assert;
  import pB.*;
  import cherry.test.Assert;

  var result:*;

  public class Main {
    public function Main() {
      try {
        var a = new A();
        result = "no exception";
      } catch (e1) {
        result = "exception";
      }
      Assert.eq("Nested import", "exception", result);
    }
  }
}
