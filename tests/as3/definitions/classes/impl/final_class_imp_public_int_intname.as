/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpPublicIntIntname.as

package FinalClassImpPublicIntIntname{

  final class FinalClass implements PublicInt, PublicInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {
    private var obj:FinalClass = new FinalClass();
    var i:PublicInt = obj;
    var i_s:PublicInt_S = obj;

    public function accdeffunc():String{return i.deffunc();}
    public function accdeffunc_s():String{return i_s.deffunc();}

  }
}

package FinalClassImpPublicIntIntname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package FinalClassImpPublicIntIntname{

  public interface PublicInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpPublicIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements the first public interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Final class implements the second public interface with an interface name method", "PASSED", obj.accdeffunc_s());
    }
  }
}
