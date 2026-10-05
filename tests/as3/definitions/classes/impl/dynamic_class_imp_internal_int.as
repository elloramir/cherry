/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DynamicClassImpInternalInt.as

package DynamicClassImpInternalInt{

  dynamic class DynamicClass implements InternalInt{

    public function deffunc():String
    {
      return"PASSED";
    }

  }

  public class DynamicClassAccessor
  {
    var acc:DynamicClass;

    public function DynamicClassAccessor()
    {
      acc = new DynamicClass();
    }

    public function accdeffunc():String{
      return acc.deffunc()
    }
  }
}

package DynamicClassImpInternalInt{

  internal interface InternalInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DynamicClassImpInternalInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new DynamicClassAccessor();
      Assert.eq("Dynamic class implements an internal interface with a public method", "PASSED", obj.accdeffunc());
    }
  }
}
