/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/PubSubExtIntClassImpDefaultInt.as

package InternalClassImpDefInt{

  namespace ns;

  interface DefaultInt{

    function deffunc():String;

  }
}

package InternalClassImpDefInt{
  use namespace ns;

  internal class InternalClass implements DefaultInt{

    public  function deffunc():String{
      return"PASSED";
    }

    public function pubFunc():Boolean{
      return true;
    }

    ns function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

  public class InternalClassAccesor extends InternalClass{

    public  function accdeffunc():*{return deffunc();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package InternalClassImpDefInt{

  use namespace ns;

  public class PublicsubClass extends InternalClass{

    override public function pubFunc():Boolean{
      return !true;
    }

    override ns function nsFunc(a:* ="test"):int{
      return ((a.length)+1)-1;
    }
    public function accnsFunc():int{
      return ns::nsFunc();
    }

  }

}

package {
  import cherry.test.Assert;
  import InternalClassImpDefInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicsubClass();
      Assert.eq("Public class extends Internal class implements a default interface with a public method", false, obj.pubFunc());
      Assert.eq("Public class extends Internal class implements a default interface with a namespace method", 4, obj.accnsFunc());
    }
  }
}
