/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpDefIntname.as

package PublicClassImpDefIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package PublicClassImpDefIntname{

  public class PublicClass implements DefaultInt{

    public function deffunc():String{
      return"PASSED"
    }

    public function accdeffunc():*{return DefaultInt::deffunc();}

  }

}

package {
  import cherry.test.Assert;
  import PublicClassImpDefIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var c:PublicClass = new PublicClass();
      Assert.eq("Public class implements a default interface with an interface name method", "PASSED", c.accdeffunc());
    }
  }
}
