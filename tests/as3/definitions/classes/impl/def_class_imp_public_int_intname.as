/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpPublicIntIntname.as

package DefClassImpPublicIntIntname{

  class DefaultClass implements PublicInt,PublicInt_S{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor{
    var c:DefaultClass = new DefaultClass();
    public function accdeffunc():*{return c.PublicInt::deffunc();}
    public function accdeffunc_s():*{return c.PublicInt_S::deffunc();}

  }

}

package DefClassImpPublicIntIntname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package DefClassImpPublicIntIntname{

  public interface PublicInt_S{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpPublicIntIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements the first public interface with an interface name method", "PASSED", obj.accdeffunc());
      Assert.eq("Default class implements the second public interface with an interface name method", "PASSED", obj.accdeffunc_s());
    }
  }
}
