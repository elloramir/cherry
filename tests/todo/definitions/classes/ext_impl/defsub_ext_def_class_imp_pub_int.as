/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/DefsubExtDefClassImpPubInt.as

package DefClassImpPublicInt{
  use namespace ns;

  class DefaultClass implements PublicInt{

    public function deffunc():String{
      return"PASSED";
    }

    public function deffunc3():int{
      var b:int;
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

}

package DefClassImpPublicInt{
  use namespace ns;

  class DefaultsubClass extends DefaultClass{

    override public function pubFunc():Boolean{

      return !true;
    }

    ns override function nsFunc(a:* ="test"):int{
      return a.length;
    }

  }

  public class DefaultsubClassAccessor extends DefaultsubClass{

    var DefSubClass = new DefaultsubClass();
    var DefSupClass = new DefaultClass();
    var i:PublicInt = DefSupClass;
    public function accdeffunc():*{return DefSubClass.deffunc();}

    public function accdeffunc2():*{return i.deffunc2();}
    public function accdeffunc3():*{return DefSupClass.PublicInt::deffunc3();}
    public function accsupdeffunc():*{return DefSupClass.deffunc();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package DefClassImpPublicInt{

  namespace ns;

  public interface PublicInt{

    function deffunc():String;
    function deffunc3():int;

  }
}

package {
  import cherry.test.Assert;
  import DefClassImpPublicInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new DefaultsubClassAccessor();
      Assert.eq("Default class implements an public interface with a default method", "PASSED", obj.accdeffunc());
      Assert.eq("Default class implements an public interface with a default method", 20, obj.accdeffunc3());
      Assert.eq("Default sub class extends Default class that implements a public interface with a default method", "PASSED", obj.accsupdeffunc());
      Assert.eq("Default sub class extends Default class that implements a public interface with a public method", false, obj.pubFunc());
      Assert.eq("Default sub class extends Default class that implements an public interface with a namespace method", 4, obj.accnsFunc());
    }
  }
}
