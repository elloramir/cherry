/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Variable/ConstVariables.as

package Package1
{
  public namespace ns1;

  public const packageItem1 = "const packageItem1 set at creation time";

  public const packageItem2 = "const packageItem2 set at creation time", packageItem3, packageItem4 = "const packageItem4 set at creation time";;

  public const packageItem5:int = 5;

  public class Class1
  {
    public const classItem1 = "const Class1 classItem1 set at creation time";
    public const classItem2 = "const Class1 classItem2 set at creation time", classItem3, classItem4 = "const Class1 classItem4 set at creation time";
    public const classItem5:int = 6;
    public static const classItem6 = "static const Class1 classItem6 set at creation time";
    ns1 const classItem7:String = "ns1 const Class1 classItem7 set at creation time";
    ns1 static const classItem8:String = "ns1 static const Class1 classItem8 set at creation time";
  }

  public class Class2
  {
    public const classItem1:*;
    public const classItem2, classItem3, classItem4;
    public const classItem5:int = 6;
    public static const classItem6 = init();
    ns1 const classItem7:String;
    ns1 static const classItem8:String = init2();

    public function Class2()
    {
      classItem1 = "const Class2 classItem1 set in constructor";
      classItem2 = "const Class2 classItem2 set in constructor";
      classItem4 = "const Class2 classItem4 set in constructor";
      classItem5 = 7;
      ns1::classItem7 = "ns1 const Class2 classItem7 set in constructor";
    }

    public static function init():*
    {
      return "static const Class2 classItem6 set in function";
    }

    public static function init2():*
    {
      return "ns1 static const Class2 classItem8 set in function";
    }
  }
}

package {
  import cherry.test.Assert;
  import Package1.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      use namespace ns1;
      const item1:String = "const item1 set at creation time";
      Assert.eq( "const variable item1", "const item1 set at creation time", item1);
      Assert.eq( "package const variable packageItem1", "const packageItem1 set at creation time", packageItem1);
      Assert.eq( "package const variable packageItem2", "const packageItem2 set at creation time", packageItem2);
      Assert.eq( "package const variable packageItem3", undefined, packageItem3);
      Assert.eq( "package const variable packageItem4", "const packageItem4 set at creation time", packageItem4);
      Assert.eq( "package const variable packageItem5", 5, packageItem5);
      var c1 = new Class1();
      Assert.eq( "Class1 const variable classItem1", "const Class1 classItem1 set at creation time", c1.classItem1);
      Assert.eq( "Class1 const variable classItem2", "const Class1 classItem2 set at creation time", c1.classItem2);
      Assert.eq( "Class1 const variable classItem3", undefined, c1.classItem3);
      Assert.eq( "Class1 const variable classItem4", "const Class1 classItem4 set at creation time", c1.classItem4);
      Assert.eq( "Class1 const variable classItem5", 6, c1.classItem5);
      Assert.eq( "Class1 const variable classItem6", "static const Class1 classItem6 set at creation time", Class1.classItem6);
      Assert.eq( "Class1 const variable classItem7", "ns1 const Class1 classItem7 set at creation time", c1.classItem7);
      Assert.eq( "Class1 const variable classItem8", "ns1 static const Class1 classItem8 set at creation time", Class1.classItem8);
      var c2 = new Class2();
      Assert.eq( "Class2 const variable classItem1", "const Class2 classItem1 set in constructor", c2.classItem1);
      Assert.eq( "Class2 const variable classItem2", "const Class2 classItem2 set in constructor", c2.classItem2);
      Assert.eq( "Class2 const variable classItem3", undefined, c2.classItem3);
      Assert.eq( "Class2 const variable classItem4", "const Class2 classItem4 set in constructor", c2.classItem4);
      Assert.eq( "Class2 const variable classItem5", 7, c2.classItem5);
      Assert.eq( "Class2 const variable classItem6", "static const Class2 classItem6 set in function", Class2.classItem6);
      Assert.eq( "Class2 const variable classItem7", "ns1 const Class2 classItem7 set in constructor", c2.classItem7);
      Assert.eq( "Class2 const variable classItem8", "ns1 static const Class2 classItem8 set in function", Class2.classItem8);
    }
  }
}
