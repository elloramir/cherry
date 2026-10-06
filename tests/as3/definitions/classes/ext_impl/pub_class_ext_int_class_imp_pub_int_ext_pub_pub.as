/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/PubClassExtIntClassImpPubIntExtPubPub.as

package PubClassExtIntClassImpPubIntExtPubPub{
  public interface PublicInt{
    function MyString():String;
  }
  public interface PublicInt2{
    function MyString():String;
    function MyNegInteger():int;
  }
  public interface PublicInt3 extends PublicInt,PublicInt2{
    function MyUnsignedInteger():uint;
    function MyNegativeInteger():int;
  }
  internal class PublicSuperClass{
    public function MySuperBoolean():Boolean{return true;}
    internal function MySuperNumber():Number{return 10;}
    public static function MySuperStaticDate():Date {return new Date(0);}

  }

  public class PublicSubClass extends PublicSuperClass implements PublicInt3{
    var s = new PublicSuperClass();

    public function MyString():String{
      return "Good Morning!";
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

}

package {
  import cherry.test.Assert;
  import PubClassExtIntClassImpPubIntExtPubPub.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicSubClass();
      var PubInt:PublicInt=obj;
      var PubInt2:PublicInt2=obj;
      var PubInt3:PublicInt3=obj;
      var dateObj:Date = new Date(0);
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the subclass through the subclass","Good Morning!", PubInt.MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100, PubInt2.MyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100, PubInt3.MyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",100, PubInt3.MyUnsignedInteger());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the subclass through the subclass","Good Morning!", obj.MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",100, obj.MyUnsignedInteger());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the subclass through the subclass","Good Morning!", obj.PublicInt2::MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100000, PubInt3.MyNegativeInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the subclass through the subclass",-100000, obj.PublicInt3::MyNegativeInteger());
      Assert.eq("Calling a public method in superclass extended  by the subclass through the subclass",true, obj.RetMySuperBoolean());
      Assert.eq("Calling an internal  method in superclass extended  by the subclass through the subclass",10, obj.RetMySuperNumber());
      Assert.eq("Calling a public static method in superclass extended bythe subclass through the subclass",dateObj.toString(), obj.RetMySuperStaticDate()+"");
    }
  }
}
