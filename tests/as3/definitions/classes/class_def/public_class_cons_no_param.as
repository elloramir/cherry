/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/publicClassConsNoParam.as

package publicClassConsNoParamPackage{
  public class publicClassConsNoParam{
    private var x:Number=10;
    private var y:Number=20;
    public function publicClassConsNoParam(){
    }

    public function Add():Number{
      var z:Number=x+y;
      return z;
    }
  }
}

package {
  import cherry.test.Assert;
  import publicClassConsNoParamPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var NoParamCons:publicClassConsNoParam = new publicClassConsNoParam();
      Assert.eq("calling public  Instance method",30,NoParamCons.Add());
    }
  }
}
