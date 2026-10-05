/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/publicClassWithParamCons.as

package testpublicClassWithParamCons{

  public class publicClassWithParamCons{
    private var x:Number=0;
    private const y:Number;
    public function publicClassWithParamCons(a:Number,b:Number){
      x = a;
      this.y=b;
    }

    public function Add():Number{
      var z:Number = x+y;
      return z;

    }

  }

}

package {
  import cherry.test.Assert;
  import testpublicClassWithParamCons.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var a:Number=20;
      var b:Number=0.5;
      var publicWithParamCons:publicClassWithParamCons = new publicClassWithParamCons(a,b);
      Assert.eq("calling public Instance method",20.5,publicWithParamCons.Add());
    }
  }
}
