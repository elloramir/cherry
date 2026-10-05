/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpPublicIntpubname.as

package DefClassImpPublicIntpubname{
  class DefaultClass implements PublicInt{

    public function deffunc():String{
      return"PASSED";
    }
  }

  public class DefaultClassAccesor{
    var c:DefaultClass = new DefaultClass();
    var i:PublicInt = c;
    public function accdeffunc():*{return i.deffunc();}

  }

}

package DefClassImpPublicIntpubname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpPublicIntpubname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements a public interface with a public name interface method", "PASSED",obj.accdeffunc());
    }
  }
}
