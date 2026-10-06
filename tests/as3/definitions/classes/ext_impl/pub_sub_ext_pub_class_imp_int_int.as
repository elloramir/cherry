/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/PubSubExtPubClassImpIntInt.as

package PublicClassImpInternalInt{

  namespace ns;

  internal interface InternalInt{

    function deffunc():String;

  }
}

package PublicClassImpInternalInt{

  use namespace ns;

  public class PublicClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

    public function getdeffunc():String{return deffunc();}

    public function pubFunc():Boolean{
      return true;
    }

    ns function nsFunc(a:* ="test"):int{
      return a.length;
    }

    public function getnsFunc(a:* ="test"):int{return ns::nsFunc(a);}

  }
  public class PublicClassAccessor extends PublicClass{}
}

package PublicClassImpInternalInt{
  use namespace ns;

  public class PublicsubClass extends PublicClassAccessor{

    override public function pubFunc():Boolean{
      return !true;
    }

    override ns function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

}

package {
  import cherry.test.Assert;
  import PublicClassImpInternalInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicsubClass();
      Assert.eq("Public class extends Public class implements an internal interface with a public method", false, obj.pubFunc());
      Assert.eq("Public class extends Public class implements an internal interface with a namespace method", 4, obj.getnsFunc());
    }
  }
}
