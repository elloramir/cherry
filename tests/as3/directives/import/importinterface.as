/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Directives/Import/Importinterface.as

package Importinterface  {

  public interface Publicinterface {
    function setPubArray(a:Array):*;
  }
}

package {
  import cherry.test.Assert;
  import Importinterface.Publicinterface;
  import mypackage.*;
  import cherry.test.Assert;

  class PublicClass implements Publicinterface{
    var array:Array;
    public var pubArray:Array;

    public function setPubArray( a:Array ):* { pubArray = a;}
  }

  public class Main {
    public function Main() {
      var arr = new Array(1, 2, 3);
      var obj = new PublicClass();
      Assert.eq( "Import only a public interface", arr, (obj.setPubArray(arr), obj.pubArray) );
    }
  }
}
