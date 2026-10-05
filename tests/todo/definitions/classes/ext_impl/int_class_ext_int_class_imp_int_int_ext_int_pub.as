/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/IntClassExtIntClassImpIntIntExtIntPub.as

package IntClassExtIntClassImpIntIntExtIntPub{
  internal interface PublicInt{
    function MyString():String;
  }
  public interface PublicInt2{
    function MyString():String;
    function MyNegInteger():int;
  }
  internal interface PublicInt3 extends PublicInt,PublicInt2{
    function MyUnsignedInteger():uint;
    function MyNegativeInteger():int;
  }
  internal class InternalSuperClass{
    public function MySuperBoolean():Boolean{return true;}
    internal function MySuperNumber():Number{return 10;}
    public static function MySuperStaticDate():Date {return new Date(0);}

  }

  internal class InternalSubClass extends InternalSuperClass implements PublicInt3{

    public function MyString():String{
      return "Hi!";
    }

    public function MyNegInteger():int{
      var a:int = -100;
      return a;
    }
    public function MyUnsignedInteger():uint{
      var postint:uint =100;
      return postint;
    }
    public function MyNegativeInteger():int{
      var negint:int = -100000;
      return negint;
    }
    public function RetMySuperNumber():Number{return MySuperNumber();}
    public function RetMySuperBoolean():Boolean{return MySuperBoolean();}
    public function RetMySuperStaticDate():Date{return MySuperStaticDate();}

  }

  public class InternalInterfaceAccessor{
    var k = new InternalSubClass();

    var PubInt3:PublicInt3 = k;
    var PubInttwo:PublicInt2=k;
    public function RetMyNegInteger():int{
      return PubInt3.MyNegInteger();
    }
    public function RetMyNegInteger2():int{
      return PubInttwo.MyNegInteger();
    }
    public function RetMyUnsignedInteger():uint{
      return PubInt3.MyUnsignedInteger();
    }
    public function RetMyNegativeInteger():int{
      return k.PublicInt3::MyNegativeInteger()}
  }
  public class InternalSubClassAccessor extends InternalSubClass{}
}

package {
  import cherry.test.Assert;
  import IntClassExtIntClassImpIntIntExtIntPub.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new InternalSubClassAccessor();
      var obj2 = new InternalInterfaceAccessor();
      var PubInt=obj;
      var PubInt2:PublicInt2=obj;
      var dateObj:Date = new Date(0);
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the subclass through the subclass","Hi!", PubInt.MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100, obj2.RetMyNegInteger2());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100, obj2.RetMyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",100, obj2.RetMyUnsignedInteger());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the subclass through the subclass","Hi!", obj.MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",100, obj.MyUnsignedInteger());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the subclass through the subclass","Hi!", obj.PublicInt2::MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100000, obj.MyNegativeInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100000, obj2.RetMyNegativeInteger());
      Assert.eq("Calling a public method in superclass extended  by the subclass through the subclass",true, obj.RetMySuperBoolean());
      Assert.eq("Calling an internal  method in superclass extended  by the subclass through the subclass",10, obj.RetMySuperNumber());
      Assert.eq("Calling a public static method in superclass extended bythe subclass through the subclass",dateObj.toString(), obj.RetMySuperStaticDate()+"");
    }
  }
}
