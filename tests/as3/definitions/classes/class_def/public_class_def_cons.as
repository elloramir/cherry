/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ClassDef/publicClassDefCons.as

package publicClassConstructors{
  public class publicClassDefCons{
    private var x:Number=10;
    private var y:Number=20;
    private var s:Boolean=true;
    private var mydatatype:String="I am a string";

    final public function Add():Number{
      var z:Number=x+y;
      return z;
    }
    private function changeval():Boolean{
      return (!s);
    }
    public function currentdate():Date{
      var today = new Date(0);
      return today;
    }

    internal function myobject():Object{
      return mydatatype;
    }

    public function wrapintmyobject():Object{
      return myobject();
    }

    public function wrapprivchangeval():Boolean{
      return changeval();
    }

    public static function main():void{
      var DefCons:publicClassDefCons = new publicClassDefCons();

    }
  }
}

package {
  import cherry.test.Assert;
  import publicClassConstructors.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var currentDate = new Date(0);
      var DefCons:publicClassDefCons = new publicClassDefCons();
      Assert.eq("calling public final Instance method",30,DefCons.Add());
      Assert.eq("Calling private Instance method",false,DefCons.wrapprivchangeval());
      Assert.eq("Calling public Instance method",currentDate.toString(),(DefCons.currentdate()).toString());
      Assert.eq("Calling internal Instance method","I am a string",DefCons.wrapintmyobject());
    }
  }
}
