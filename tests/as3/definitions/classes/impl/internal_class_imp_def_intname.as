/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/InternalClassImpDefIntname.as

package InternalClassImpDefIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package InternalClassImpDefIntname{

  internal class InternalClass implements DefaultInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class InternalClassAccesor{
    var c:InternalClass = new InternalClass();
    var i:DefaultInt = c;
    public function accdeffunc():*{return i.deffunc();}

  }

}

package {
  import cherry.test.Assert;
  import InternalClassImpDefIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new InternalClassAccesor();
      Assert.eq("Internal class implements a default interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
