/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/dynfinClassWithParamCons.as

package testdynfinalClassWithParamCons{

  dynamic public final class dynfinClassWithParamCons{
    private var x:Number = 0;
    private var y:Number = 0;
    public function dynfinClassWithParamCons(a:Number,b:Number){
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
  import testdynfinalClassWithParamCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var deffinWithParamCons:dynfinClassWithParamCons = new dynfinClassWithParamCons(20,40);
      Assert.eq("calling public Instance method",60,deffinWithParamCons.Add());
    }
  }
}
