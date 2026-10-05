/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpDefIntname.as

package DefClassImpDefIntname{

  class DefaultClass implements DefaultInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor{

    var c:DefaultClass = new DefaultClass();
    var i:DefaultInt = c;
    public function accdeffunc():*{return i.deffunc();}

  }

}

package DefClassImpDefIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpDefIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements a default interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
