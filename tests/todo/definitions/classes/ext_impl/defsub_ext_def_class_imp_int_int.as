/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/DefsubExtDefClassImpIntInt.as

package DefClassImpInternalInt{
  use namespace ns;

  class DefaultClass implements InternalInt{

    public function deffunc():String{
      return"PASSED";
    }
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

  public class DefaultClassAccessor{

    var B = new DefaultClass();
    var i:InternalInt=B;
    public function accdeffunc():*{return deffunc();}

    public function accdeffunc2():Number{return i.deffunc2();}
    public function accdeffunc3():int{return B.InternalInt::deffunc3();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package DefClassImpInternalInt{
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

    var k = new DefaultClassAccessor();
    public function accdeffunc():*{return DefSubClass.deffunc();}

    public function retaccdeffunc2():*{return k.accdeffunc2();}
    public function retaccdeffunc3():*{return k.accdeffunc3();}
    public function accsupdeffunc():*{return DefSupClass.deffunc();}
    public function accpubfunc():*{return pubFunc();}

    public function accnsFunc(a:* ="test"):*{return ns::nsFunc(a);}

  }

}

package DefClassImpInternalInt{

  namespace ns;

  internal interface InternalInt{

    function deffunc():String;

    function deffunc2():Number;
    function deffunc3():int;

  }

}

package {
  import cherry.test.Assert;
  import DefClassImpInternalInt.*;
  import cherry.test.Assert;
  var deffunc:*;
  var nsFunc:*;

  public class Main {
    public function Main() {
      var obj = new DefaultsubClassAccessor();
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", "PASSED", obj.accdeffunc());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", 10, obj.retaccdeffunc2());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", 20, obj.retaccdeffunc3());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method calling super method", "PASSED", obj.accsupdeffunc());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a public method", false, obj.pubFunc());
      Assert.eq("Default sub class extends a default class that implements an internal interface with a default method", 4, obj.accnsFunc());
    }
  }
}
