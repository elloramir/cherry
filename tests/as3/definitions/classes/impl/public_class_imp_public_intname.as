/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpPublicIntname.as

package PublicClassImpPublicIntname{

  public class PublicClass implements PublicInt{

    public function deffunc():String{
      return"PASSED";
    }
    public function accdeffunc():*{return PublicInt::deffunc();}

  }
}

package PublicClassImpPublicIntname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpPublicIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicClass();
      Assert.eq("Public class implements a public interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
