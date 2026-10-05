/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/IntsubExtIntClassImpIntInt.as

package InternalClassImpInternalInt{

  namespace ns;

  internal interface InternalInt{

    function pubFunc():Boolean;

  }

  internal class InternalClass implements InternalInt{

    public function pubFunc():Boolean{
      return true;
    }

    ns function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

  class InternalsubClass extends InternalClass{

    ns override function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

  public class IntsubExtIntClassImpIntInt extends InternalsubClass{

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package {
  import cherry.test.Assert;
  import InternalClassImpInternalInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new IntsubExtIntClassImpIntInt();
      Assert.eq("Internal class extends Internal class that implements a internal interface with a public method", true, obj.pubFunc());
      Assert.eq("Internal class extends internal class that implements a internal interface with a namespace method", 4, obj.accnsFunc());
    }
  }
}
