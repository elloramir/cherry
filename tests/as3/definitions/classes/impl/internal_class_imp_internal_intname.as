/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/InternalClassImpInternalIntname.as

package InternalClassImpInternalIntname{

  internal class InternalClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class InternalClassAccesor extends InternalClass{

    var c:InternalClass = new InternalClass();
    var i:InternalInt = c;
    public function accdeffunc():*{return i.deffunc();}

  }

}

package InternalClassImpInternalIntname{

  internal interface InternalInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import InternalClassImpInternalIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new InternalClassAccesor();
      Assert.eq("Internal class implements an internal interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
