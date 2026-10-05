/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DynamicClassImpInternalIntname.as

package DynamicClassImpInternalIntname{

  dynamic class DynamicClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DynamicClassAccessor{

    var acc:DynamicClass;
    var i:InternalInt;

    public function DynamicClassAccessor(){
      acc = new DynamicClass();
      i=acc;
    }

    public function accdeffunc():String{return i.deffunc();}
  }
}

package DynamicClassImpInternalIntname{

  internal interface InternalInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DynamicClassImpInternalIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new DynamicClassAccessor();
      Assert.eq("Dynamic class implements an internal interface with a public method", "PASSED", obj.accdeffunc());
    }
  }
}
