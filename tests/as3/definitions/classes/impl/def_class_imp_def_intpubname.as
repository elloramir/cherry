/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpDefIntpubname.as

package DefClassImpDefIntpubname{

  class DefaultClass implements DefaultInt{
    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor{
    var c:DefaultClass = new DefaultClass();
    public function accdeffunc():*{return c.deffunc();}

  }

}

package DefClassImpDefIntpubname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpDefIntpubname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements a default interface with a public interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
