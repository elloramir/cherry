/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpInternalIntpubname.as

package PublicClassImpInternalIntpubname{

  internal interface InternalInt{

    function deffunc():String;
  }
}

package PublicClassImpInternalIntpubname{

  public class PublicClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpInternalIntpubname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicClass();
      Assert.eq("Public class implements an internal interface with a public method", "PASSED", obj.deffunc());
    }
  }
}
