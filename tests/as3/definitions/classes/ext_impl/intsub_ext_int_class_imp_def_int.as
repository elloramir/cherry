/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/IntsubExtIntClassImpDefInt.as

package InternalClassImpDefInt{

  namespace ns;

  interface DefaultInt{

    function deffunc():String;

  }
}

package InternalClassImpDefInt{
  use namespace ns;

  internal class InternalClass implements DefaultInt{

    public function deffunc():String{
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

    public function accdeffunc():*{return deffunc();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package InternalClassImpDefInt{
  use namespace ns;

  class InternalsubClass extends InternalClass{

    override public function pubFunc():Boolean{

      return !true;
    }

    ns override function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

  public class InternalsubClassAccessor extends InternalsubClass{

    var IntSubClass = new InternalsubClass();
    var IntSupClass = new InternalClass();

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package {
  import cherry.test.Assert;
  import InternalClassImpDefInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new InternalClassAccesor();
      Assert.eq("Internal class implements a default interface with a public method", true, obj.pubFunc());
      Assert.eq("Internal class implements a default interface with a namespace method", 4, obj.accnsFunc());
    }
  }
}
