/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Override/SuperDifferentMethod.as

package SuperDifferentMethod {
  public class BaseClass {
    public function echo() : String {
      return "echo() from BaseClass";
    }

    public function foo() : String {
      return "foo() from BaseClass";
    }
  }
}

package SuperDifferentMethod {
  public class SuperDifferentMethod extends BaseClass {
    override public function echo() : String {
      return super.foo();
    }

    public function callFoo() : String {
      return foo();
    }

  }
}

package {
  import cherry.test.Assert;
  import SuperDifferentMethod.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new SuperDifferentMethod();
      Assert.eq( "obj.echo()", "foo() from BaseClass", obj.echo() );
      Assert.eq( "obj.callFoo()", "foo() from BaseClass", obj.callFoo() );
    }
  }
}
