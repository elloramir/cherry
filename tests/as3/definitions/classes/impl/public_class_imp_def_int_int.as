/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpDefIntInt.as

package PublicClassImpDefIntInt{

  interface DefaultInt{

    function deffunc():String;

  }
}

package PublicClassImpDefIntInt{

  interface DefaultInt_S{

    function deffunc():String;

  }
}

package PublicClassImpDefIntInt{

  public class PublicClass implements DefaultInt, DefaultInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpDefIntInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicClass();
      Assert.eq("Public class implements two default interfaces with a public method", "PASSED", obj.deffunc());
    }
  }
}
