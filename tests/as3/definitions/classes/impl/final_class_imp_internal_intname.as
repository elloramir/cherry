/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpInternalIntname.as

package FinalClassImpInternalIntname{

  final class FinalClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {
    private var obj:FinalClass = new FinalClass();
    var i:InternalInt = obj;
    public function accdeffunc():String{return i.deffunc();}

  }
}

package FinalClassImpInternalIntname{

  internal interface InternalInt{

    function deffunc():String;
  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpInternalIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements an internal interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
