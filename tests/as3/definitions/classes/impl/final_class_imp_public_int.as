/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpPublicInt.as

package FinalClassImpPublicInt{

  final class FinalClass implements PublicInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {
    private var obj:FinalClass = new FinalClass();

    public function accdeffunc():String{return obj.deffunc();}

  }
}

package FinalClassImpPublicInt{

  public interface PublicInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpPublicInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements a public interface with a public method", "PASSED", obj.accdeffunc());
    }
  }
}
