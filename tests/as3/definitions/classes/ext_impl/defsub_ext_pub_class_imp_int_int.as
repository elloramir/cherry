/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/DefsubExtPubClassImpIntInt.as

package  PubClassImpInternalInt{
  use namespace ns;

}

package PubClassImpInternalInt{

  namespace ns;

}

package PubClassImpInternalInt{
  use namespace ns;
  internal interface InternalInt{

    function deffunc():String;
    function deffunc3():int;

  }

  public class PublicClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }

    public function deffunc3():int{
      b=20;
      return b;
    }

    public function pubFunc():Boolean{
      return true;
    }

    ns function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }
  class DefaultsubClass extends PublicClass{

    override public function deffunc():String{
      return "really"+"PASSED";
    }

    override public function pubFunc():Boolean{

      return !true;
    }

    ns override function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

  public class DefaultsubClassAccessor extends DefaultsubClass{

    var DefSubClass = new DefaultsubClass();
    var DefSupClass = new PublicClass();
    var i:InternalInt = DefSupClass;
    public function accdeffunc():*{return DefSubClass.deffunc();}

    public function accdeffunc3():*{return DefSupClass.InternalInt::deffunc3();}
    public function accsupdeffunc():*{return DefSupClass.deffunc();}
    public function accpubfunc():*{return pubFunc();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package {
  import cherry.test.Assert;
  import PubClassImpInternalInt.*;
  import cherry.test.Assert;
  var b:*;

  public class Main {
    public function Main() {
      var obj = new DefaultsubClassAccessor();
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", "reallyPASSED", obj.accdeffunc());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", 20, obj.accdeffunc3());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method calling super method", "PASSED", obj.accsupdeffunc());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a public method", false, obj.pubFunc());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", 4, obj.accnsFunc());
    }
  }
}
