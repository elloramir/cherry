/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpDefIntIntname.as

package DefClassImpDefIntIntname{

  class DefaultClass implements DefaultInt, DefaultInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor{

    var c:DefaultClass = new DefaultClass();
    public function accdeffunc():*{return c.DefaultInt::deffunc();}
    public function accdeffunc_s():*{return c.DefaultInt_S::deffunc();}

  }

}

package DefClassImpDefIntIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package DefClassImpDefIntIntname{

  interface DefaultInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpDefIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements the first default interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Default class implements the second default interface with an interface name method", "PASSED", obj.accdeffunc_s());
    }
  }
}
