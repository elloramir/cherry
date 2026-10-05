/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/bug127174.as

package bug127174{

  interface I1BaseInterface
  {
    function method1():void;
  }
}

package bug127174{
  public interface I2TestInterface extends I1BaseInterface
  {
    function method2():void;
  }
}

package bug127174{
  public class IFaceCorceErrorTest {

    public function causeCoerceError(intf:I1BaseInterface):Boolean
    {
      return true;
    }
  }
}

package bug127174{
  public class IFaceCorceErrorZ implements I2TestInterface
  {
    public function IFaceCorceErrorZ()
    {
      super();
    }

    public function method1():void {
    }

    public function method2():void {
    }
  }
}

package {
  import cherry.test.Assert;
  import bug127174.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var t:IFaceCorceErrorTest = new IFaceCorceErrorTest();
      var k:I2TestInterface = new IFaceCorceErrorZ();
      Assert.eq("regress for bug 127714", true, t.causeCoerceError(k));
    }
  }
}
