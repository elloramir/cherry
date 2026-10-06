/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Import/Importtwonamespace.as

package Importtwonamespace {

  public namespace N1

}

package Packagnamespace {

  public namespace N2

}

package {
  import cherry.test.Assert;
  import Importtwonamespace.N1;
  import Packagnamespace.N2;
  import cherry.test.Assert;

  class PublicClass{
    N1 var x:Number = 4;
    N2 var x:Number = 6;
  }

  var obj:*;

  public class Main {
    public function Main() {
      obj = new PublicClass();
      Assert.eq("Namespace imported from package 1", 4, obj.N1::x);
      Assert.eq("Namespace imported from package 2", 6, obj.N2::x);
    }
  }
}
