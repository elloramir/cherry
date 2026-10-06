/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpInternalIntIntname.as

package DefClassImpInternalIntIntname{

  class DefaultClass implements InternalInt, InternalInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor{

    var c:DefaultClass = new DefaultClass();
    public function accdeffunc():*{return c.InternalInt::deffunc();}
    public function accdeffunc_s():*{return c.InternalInt_S::deffunc();}

  }

}

package DefClassImpInternalIntIntname{

  internal interface InternalInt{

    function deffunc():String;

  }
}

package DefClassImpInternalIntIntname{

  internal interface InternalInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpInternalIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements the first internal interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Default class implements the second internal interface with an interface name method", "PASSED", obj.accdeffunc_s());
    }
  }
}
