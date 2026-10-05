/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Impl/DynamicClassImpPublicIntname.as

package DynamicClassImpPublicIntname{

  dynamic class DynamicClass implements PublicInt{

    public function deffunc():String{
      return"PASSED";
    }

  }

  public class DynamicClassAccessor{

    var acc:DynamicClass;
    var i:PublicInt;

    public function DynamicClassAccessor(){
      acc = new DynamicClass();
      i=acc;
    }

    public function accdeffunc():String{return i.deffunc();}

  }
}

package DynamicClassImpPublicIntname{

  public interface PublicInt{

    function deffunc():String;

  }
}

package {
  import cherry.test.Assert;
  import DynamicClassImpPublicIntname.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new DynamicClassAccessor();
      Assert.eq("Dynamic class implements a public interface with an interface name method", "PASSED", obj.accdeffunc());
    }
  }
}
