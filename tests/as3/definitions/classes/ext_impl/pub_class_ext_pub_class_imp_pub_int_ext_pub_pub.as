/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/ExtImpl/PubClassExtPubClassImpPubIntExtPubPub.as

package PubClassExtPubClassImpPubIntExtPubPub{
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

  public class PublicSuperClass implements PublicInt3{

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

  }

  public class PublicSubClass extends PublicSuperClass{}
}

package {
  import cherry.test.Assert;
  import PubClassExtPubClassImpPubIntExtPubPub.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj = new PublicSuperClass();
      var obj2 = new PublicSubClass();
      var PubInt:PublicInt=obj;
      var PubInt5:PublicInt=obj2;
      var PubInt2:PublicInt2=obj;
      var PubInt6:PublicInt2=obj2;
      var PubInt3:PublicInt3=obj;
      var PubInt7:PublicInt3=obj2;
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the superclass through the superclass","Hi!", PubInt.MyString());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the superclass through the subclass","Hi!", PubInt5.MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the superclass",-100, PubInt2.MyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the subclass",-100, PubInt6.MyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the superclass",-100, PubInt3.MyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the subclass",-100, PubInt7.MyNegInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the superclass",100, PubInt3.MyUnsignedInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the subclass",100, PubInt7.MyUnsignedInteger());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the superclass through the superclass","Hi!", obj.MyString());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the superclass through the subclass","Hi!", obj2.MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the superclass",100, obj.MyUnsignedInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the subclass",100, obj2.MyUnsignedInteger());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the superclass through the superclass","Hi!", obj.PublicInt2::MyString());
      Assert.eq("Calling a method in public namespace in the public interface implemented  by the superclass through the subclass","Hi!", obj2.PublicInt2::MyString());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the superclass",-100000, PubInt3.MyNegativeInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the subclass",-100000, PubInt7.MyNegativeInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the superclass",-100000, obj.PublicInt3::MyNegativeInteger());
      Assert.eq("Calling a method in interface namespace in the public interface implemented  by the superclass through the subclass",-100000, obj2.PublicInt3::MyNegativeInteger());
    }
  }
}
