/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/FinalClassImpPublicIntInt.as

package FinalClassImpPublicIntInt{

  final class FinalClass implements PublicInt, PublicInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class ClassGet {
    private var obj:FinalClass = new FinalClass();

    public function accdeffunc():String{return obj.deffunc();}

  }
}

package FinalClassImpPublicIntInt{

  public interface PublicInt{

    function deffunc():String;

  }
}

package FinalClassImpPublicIntInt{

  public interface PublicInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import FinalClassImpPublicIntInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new ClassGet();
      Assert.eq("Final class implements two public interfaces with a public method", "PASSED", obj.accdeffunc());
    }
  }
}
