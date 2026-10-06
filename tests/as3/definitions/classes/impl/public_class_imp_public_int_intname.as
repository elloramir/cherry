/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/PublicClassImpPublicIntIntname.as

package PublicClassImpPublicIntIntname{

  public class PublicClass implements PublicInt, PublicInt_S{

    public function deffunc():String{
      return"PASSED";
    }

    public function accdeffunc():*{return PublicInt::deffunc();}
    public function accdeffunc_s():*{return PublicInt_S::deffunc();}

  }
}

package PublicClassImpPublicIntIntname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package PublicClassImpPublicIntIntname{

  public interface PublicInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import PublicClassImpPublicIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicClass();
      Assert.eq("Public class implements the first public interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Public class implements the second public interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
