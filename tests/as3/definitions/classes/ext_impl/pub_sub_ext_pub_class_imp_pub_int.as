/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/PubSubExtPubClassImpPubInt.as

package PublicClassImpPublicInt{

  use namespace ns;

  public class PublicClass implements PublicInt{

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
}

package PublicClassImpPublicInt{

  namespace ns;

  public interface PublicInt{

    function deffunc():String;

  }
}

package PublicClassImpPublicInt{
  use namespace ns;

  public class PublicsubClass extends PublicClass{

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
  import PublicClassImpPublicInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicsubClass();
      Assert.eq("Public class extends Public class implements a public interface with a public method", false, obj.pubFunc());
      Assert.eq("Public class extends Public class implements a public interface with a namespace method", 4, obj.getnsFunc());
    }
  }
}
