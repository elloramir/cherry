/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpDefIntInt.as

package DefClassImpDefIntInt{

  class DefaultClass implements DefaultInt, DefaultInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor extends DefaultClass{

  }

}

package DefClassImpDefIntInt{

  interface DefaultInt{

    function deffunc():String;

  }
}

package DefClassImpDefIntInt{

  interface DefaultInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpDefIntInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements two default interfaces with a public method", "PASSED", obj.deffunc());
    }
  }
}
