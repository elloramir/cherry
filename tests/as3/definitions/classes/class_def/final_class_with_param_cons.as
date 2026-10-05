/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/finalClassWithParamCons.as

package testfinalClassWithParamCons{

  public final class finalClassWithParamCons{
    private var x:Number = 0;
    private var y:Number = 0;

    public function finalClassWithParamCons(a:Number,b:Number){
      x=a;
      y=b;

    }

    public function Add():Number{
      var z = x+y;
      return z;
    }
  }
}

package {
  import cherry.test.Assert;
  import testfinalClassWithParamCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var finalWithParamCons = new finalClassWithParamCons(20,40);
      Assert.eq("calling public Instance method",60,finalWithParamCons.Add());
    }
  }
}
