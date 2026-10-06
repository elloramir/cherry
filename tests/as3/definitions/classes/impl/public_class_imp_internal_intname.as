/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpInternalIntname.as

package PublicClassImpInternalIntname{

  internal interface InternalInt{

    function deffunc():String;
  }
}

package PublicClassImpInternalIntname{

  public class PublicClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

    public function accdeffunc():*{return InternalInt::deffunc();}

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpInternalIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var c:PublicClass = new PublicClass();
      Assert.eq("Public class implements a default interface with an interface name method", "PASSED", c.accdeffunc());
    }
  }
}
