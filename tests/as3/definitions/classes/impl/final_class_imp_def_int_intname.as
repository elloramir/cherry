/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpDefIntIntname.as

package FinalClassImpDefIntIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package FinalClassImpDefIntIntname{

  interface DefaultInt_S{

    function deffunc():String;

  }
}

package FinalClassImpDefIntIntname{

  final class FinalClass implements DefaultInt, DefaultInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {

    private var obj:FinalClass = new FinalClass();
    var i:DefaultInt = obj;
    var i_s:DefaultInt_S = obj;
    public function accdeffunc():*{return i.deffunc();}
    public function accdeffunc_s():*{return i_s.deffunc();}

  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpDefIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements the first default interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Final class implements the second default interface with an interface name method", "PASSED", obj.accdeffunc_s());
    }
  }
}
