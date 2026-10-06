/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/DefsubExtIntClassImpIntInt.as

package IntClassImpInternalInt{
  namespace ns;

  internal interface InternalInt{

    function pubFunc():Boolean;
    function deffunc2():Number;
    function deffunc3():int;

  }

  internal class InternalClass implements InternalInt{

    public function deffunc2():Number{
      var a:Number;
      a=10;
      return a;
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

  class DefaultsubClass extends InternalClass{

    ns override function nsFunc(a:* ="pass"):int{
      return a.length;
    }

  }

  public class DefsubExtIntClassImpIntInt extends DefaultsubClass{

    var DefSubClass = new DefaultsubClass();
    var DefSupClass = new InternalClass();
    var i:InternalInt=DefSupClass;
    public function accdeffunc2():Number{return i.deffunc2();}
    public function accdeffunc3():int{return DefSupClass.InternalInt::deffunc3();}
    public function accpubfunc():*{return pubFunc();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package {
  import cherry.test.Assert;
  import IntClassImpInternalInt.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new DefsubExtIntClassImpIntInt();
      Assert.eq("Default sub class extends a internal class that implements an internal interface with a public method", true, obj.pubFunc());
      Assert.eq("Default sub class extends a internal class that implements an internal interface with a public method", 10, obj.accdeffunc2());
      Assert.eq("Default sub class extends a internal class that implements an internal interface with a public method", 20, obj.accdeffunc3());
      Assert.eq("Default sub class extends a internal class that implements an internal interface with a namespace method", 4, obj.accnsFunc());
    }
  }
}
