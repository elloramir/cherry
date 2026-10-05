/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpPublicIntInt.as

package DefClassImpPublicIntInt{

  class DefaultClass implements PublicInt, PublicInt_S{

    public function deffunc():String{
      return"PASSED";
    }
  }

  public class DefaultClassAccesor extends DefaultClass{

  }

}

package DefClassImpPublicIntInt{
  public interface PublicInt{

    function deffunc():String;

  }
}

package DefClassImpPublicIntInt{
  public interface PublicInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpPublicIntInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implement two public interface with a public method", "PASSED",obj.deffunc());
    }
  }
}
