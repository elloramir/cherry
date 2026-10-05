/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpPublicIntname.as

package FinalClassImpPublicIntname{

  final class FinalClass implements PublicInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {
    private var obj:FinalClass = new FinalClass();
    var i:PublicInt = obj;

    public function accdeffunc():String{return i.deffunc();}

  }
}

package FinalClassImpPublicIntname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpPublicIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements a public interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
