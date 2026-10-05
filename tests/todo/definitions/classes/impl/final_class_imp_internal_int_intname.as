/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpInternalIntIntname.as

package FinalClassImpInternalIntIntname{

  final class FinalClass implements InternalInt, InternalInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {
    private var obj:FinalClass = new FinalClass();

    public function accdeffunc():String{return obj.InternalInt::deffunc();}
    public function accdeffunc_s():String{return obj.InternalInt_S::deffunc();}

  }
}

package FinalClassImpInternalIntIntname{

  internal interface InternalInt{

    function deffunc():String;
  }
}

package FinalClassImpInternalIntIntname{

  internal interface InternalInt_S{

    function deffunc():String;
  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpInternalIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements the first internal interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Final class implements the second internal interface with an interface name method", "PASSED", obj.accdeffunc_s());
    }
  }
}
