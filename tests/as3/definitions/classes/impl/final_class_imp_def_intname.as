/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpDefIntname.as

package FinalClassImpDefIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package FinalClassImpDefIntname{

  final class FinalClass implements DefaultInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {

    private var obj:FinalClass = new FinalClass();
    var i:DefaultInt = obj;
    public function accdeffunc():*{return i.deffunc();}

  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpDefIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements a default interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
