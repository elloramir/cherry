/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpPublicIntInt.as

package PublicClassImpPublicIntInt{

  public class PublicClass implements PublicInt, PublicInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }
}

package PublicClassImpPublicIntInt{

  public interface PublicInt{

    function deffunc():String;

  }
}

package PublicClassImpPublicIntInt{

  public interface PublicInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpPublicIntInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicClass();
      Assert.eq("Public class implements two public interfaces with a public method", "PASSED", obj.deffunc());
    }
  }
}
