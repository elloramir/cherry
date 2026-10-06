/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/usenamespace/OverrideBaseNsMethod.as

package P{
  import cherry.test.Assert;
  public namespace n1 = "foo";
  public class Parent {
    n1  function meth ():String {
      return "parent meth";
    }
  }
  public class Child extends Parent {
    override n1  function meth ():String {
      return "child meth";
    }

  }

  public var c:Child = new Child();



}

package {
  import cherry.test.Assert;
  import P.*;

  public class Main {
    public function Main() {
      use namespace n1;
      Assert.eq( "Access child's method overriding parent's method which are in namespace n1" , "child meth", c.meth());
    }
  }
}
