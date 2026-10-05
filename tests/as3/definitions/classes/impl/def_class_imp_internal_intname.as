/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DefClassImpInternalIntname.as

package DefClassImpInternalIntname{

  class DefaultClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DefaultClassAccesor{

    var c:DefaultClass = new DefaultClass();
    var i:InternalInt = c;
    public function accdeffunc():*{return i.deffunc();}

  }

}

package DefClassImpInternalIntname{

  internal interface InternalInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpInternalIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:DefaultClassAccesor = new DefaultClassAccesor();
      Assert.eq("Default class implements an internal interface with a public method", "PASSED", obj.accdeffunc());
    }
  }
}
