/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DynamicClassImpDefIntname.as

package DynamicClassImpDefIntname{

  interface DefaultInt{

    function deffunc():String;

  }
}

package DynamicClassImpDefIntname{

  class DynamicClass implements DefaultInt{
    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DynamicClassAccessor{
    var acc:DynamicClass= new DynamicClass();
    var i:DefaultInt=acc;

    public function accdeffunc():String{return i.deffunc();}

  }
}

package {
  import cherry.test.Assert;
  import DynamicClassImpDefIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new DynamicClassAccessor();
      Assert.eq("Dynamic class implements a default interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
