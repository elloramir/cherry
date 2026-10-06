/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpInternalIntIntname.as

package PublicClassImpInternalIntIntname{

  internal interface InternalInt{

    function deffunc():String;
  }
}

package PublicClassImpInternalIntIntname{

  internal interface InternalInt_S{

    function deffunc():String;
  }
}

package PublicClassImpInternalIntIntname{

  public class PublicClass implements InternalInt, InternalInt_S{

    public function deffunc():String{
      return"PASSED";
    }

    public function accdeffunc():*{return InternalInt::deffunc();}
    public function accdeffunc_s():*{return InternalInt_S::deffunc();}

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpInternalIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var c:PublicClass = new PublicClass();
      Assert.eq("Public class implements the first default interface with an interface name method", "PASSED", c.accdeffunc());
      Assert.eq("Public class implements the second default interface with an interface name method", "PASSED", c.accdeffunc_s());
    }
  }
}
