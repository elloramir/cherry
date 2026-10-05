/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/DynamicClassHasOwnProperty.as

package DynamicClassHasOwnPropertyPackage {

  public dynamic class DynamicClassHasOwnProperty {

    public var bar:Number;
    public function testHasOwnProperty(p:String):* {
      bar = 10;
      return this.hasOwnProperty(p);
    }

  }

}

package {
  import cherry.test.Assert;
  import DynamicClassHasOwnPropertyPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var Obj:DynamicClassHasOwnProperty = new DynamicClassHasOwnProperty();
      Assert.eq( "Obj.hasOwnProperty(\"bar\")", true, Obj.hasOwnProperty("bar") );
    }
  }
}
