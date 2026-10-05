/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/MethodClosures/AddMCToDynamicClass.as

package MCPackage {
  public dynamic class DynamicClass {
    public var string:String = "ERROR if you see this";
  }
}

package MCPackage {
  public class SomeClass {
    public var string:String;

    public function getString() : String {
      return this.string;
    }
  }
}

package {
  import cherry.test.Assert;
  import MCPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:SomeClass = new SomeClass();
      obj.string = "this is my value";
      var mc : Function = obj.getString;
      Assert.eq( "obj.getString() == mc()", obj.getString(), mc() );
      var dyn:DynamicClass = new DynamicClass();
      dyn.foo = mc;
      Assert.eq( "*** add the method closure to a dynamic object ***", 1, 1 );
      Assert.eq( "dyn.foo()", obj.getString(), dyn.foo() );
    }
  }
}
