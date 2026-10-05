/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpDefIntIntname.as

package PublicClassImpDefIntIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package PublicClassImpDefIntIntname{

  interface DefaultInt_S{

    function deffunc():String;

  }
}

package PublicClassImpDefIntIntname{

  public class PublicClass implements DefaultInt, DefaultInt_S{

    public function deffunc():String{
      return"PASSED"
    }

    public function accdeffunc():*{return DefaultInt::deffunc();}
    public function accdeffunc_s():*{return DefaultInt_S::deffunc();}

  }

}

package {
  import cherry.test.Assert;
  import PublicClassImpDefIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var c:PublicClass = new PublicClass();
      Assert.eq("Public class implements the first default interface with an interface name method", "PASSED", c.accdeffunc());
      Assert.eq("Public class implements the second default interface with an interface name method", "PASSED", c.accdeffunc_s());
    }
  }
}
