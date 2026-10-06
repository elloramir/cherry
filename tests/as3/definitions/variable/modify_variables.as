/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Variable/ModifyVariables.as

package Package1
{
  public namespace ns1;

  public var packageItem1 = "packageItem1 set at creation time";

  public var packageItem2 = "packageItem2 set at creation time", packageItem3, packageItem4 = "const packageItem4 set at creation time";;

  public var packageItem5:int = 5;

  public class Class1
  {
    public var classItem1 = "Class1 classItem1 set at creation time";
    public var classItem2 = "Class1 classItem2 set at creation time", classItem3, classItem4 = "const Class1 classItem4 set at creation time";
    public var classItem5:int = 6;
    public static var classItem6 = "static Class1 classItem6 set at creation time";
    ns1 var classItem7 = "ns1 Class1 classItem7 set at creation time";
    ns1 static var classItem8 = "ns1 Class1 classItem8 set at creation time"
  }

  public class Class2
  {
    public var classItem1:*;
    public var classItem2, classItem3, classItem4;
    public var classItem5:int = 6;
    public static var classItem6 = init();;
    ns1 var classItem7:*;
    ns1 static var classItem8 = init2();

    public function Class2()
    {
      classItem1 = "Class2 classItem1 set in constructor";
      classItem2 = "Class2 classItem2 set in constructor";
      classItem4 = "Class2 classItem4 set in constructor";
      classItem5 = 7;
      classItem7 = "ns1 Class2 classItem7 set in constructor";
    }

    public static function init():*
    {
      return "static Class2 classItem6 set in static function";
    }

    public static function init2():*
    {
      return "ns1 static Class2 classItem8 set in static function";
    }
  }
}

package {
  import cherry.test.Assert;
  import Package1.*;
  import cherry.test.Assert;
  var classItem7:*;

  var packageItem1:*;
  var packageItem2:*;
  var packageItem3:*;
  var packageItem4:*;
  var packageItem5:*;

  public class Main {
    public function Main() {
      use namespace ns1;
      var item1:String = "item1 set at creation time";
      var item2 = "item2 set at creation time", item3, item4 = "item4 set at creation time";
      var item5:int = 4;
      item1 = "item1 modified";
      item2 = "item2 modified";
      item3 = "item3 modified";
      item4 = "item4 modified";
      item5 = 3;
      Assert.eq( "Modify global variable item1", "item1 modified", item1);
      Assert.eq( "Modify global variable item2", "item2 modified", item2);
      Assert.eq( "Modify global variable item3", "item3 modified", item3);
      Assert.eq( "Modify global variable item4", "item4 modified", item4);
      Assert.eq( "Modify global variable item5", 3, item5);
      packageItem1 = "packageItem1 modified";
      packageItem2 = "packageItem2 modified";
      packageItem3 = "packageItem3 modified";
      packageItem4 = "packageItem4 modified";
      packageItem5 = 2;
      Assert.eq( "Modify package variable packageItem1", "packageItem1 modified", packageItem1);
      Assert.eq( "Modify package variable packageItem2", "packageItem2 modified", packageItem2);
      Assert.eq( "Modify package variable packageItem3", "packageItem3 modified", packageItem3);
      Assert.eq( "Modify package variable packageItem4", "packageItem4 modified", packageItem4);
      Assert.eq( "Modify package variable packageItem5", 2, packageItem5);
      var c1 = new Class1();
      c1.classItem1 = "Class1 classItem1 modified";
      c1.classItem2 = "Class1 classItem2 modified";
      c1.classItem3 = "Class1 classItem3 modified";
      c1.classItem4 = "Class1 classItem4 modified";
      c1.classItem5 = 1;
      Class1.classItem6 = "Class1 static classItem6 modified";
      c1.classItem7 = "ns1 Class1 classItem7 modified";
      Assert.eq( "Modify Class1 variable classItem1", "Class1 classItem1 modified", c1.classItem1);
      Assert.eq( "Modify Class1 variable classItem2", "Class1 classItem2 modified", c1.classItem2);
      Assert.eq( "Modify Class1 variable classItem3", "Class1 classItem3 modified", c1.classItem3);
      Assert.eq( "Modify Class1 variable classItem4", "Class1 classItem4 modified", c1.classItem4);
      Assert.eq( "Modify Class1 variable classItem5", 1, c1.classItem5);
      Assert.eq( "Modify Class1 variable classItem6", "Class1 static classItem6 modified", Class1.classItem6);
      Assert.eq( "Modify Class1 variable classItem7", "ns1 Class1 classItem7 modified", c1.classItem7);
      var c2 = new Class2();
      c2.classItem1 = "Class2 classItem1 modified";
      c2.classItem2 = "Class2 classItem2 modified";
      c2.classItem3 = "Class2 classItem3 modified";
      c2.classItem4 = "Class2 classItem4 modified";
      c2.classItem5 = -1;
      Class2.classItem6 = "Class2 static classItem6 modified";
      c2.classItem7 = "ns1 Class2 classItem7 modified";
      Class2.classItem8 = "ns1 Class2 static classItem8 modified";
      Assert.eq( "Modify Class2 variable classItem1", "Class2 classItem1 modified", c2.classItem1);
      Assert.eq( "Modify Class2 variable classItem2", "Class2 classItem2 modified", c2.classItem2);
      Assert.eq( "Modify Class2 variable classItem3", "Class2 classItem3 modified", c2.classItem3);
      Assert.eq( "Modify Class2 variable classItem4", "Class2 classItem4 modified", c2.classItem4);
      Assert.eq( "Modify Class2 variable classItem5", -1, c2.classItem5);
      Assert.eq( "Modify Class2 variable classItem6", "Class2 static classItem6 modified", Class2.classItem6);
      Assert.eq( "Modify Class2 variable classItem7", "ns1 Class2 classItem7 modified", c2.classItem7);
      Assert.eq( "Modify Class2 variable classItem8", "ns1 Class2 static classItem8 modified", Class2.classItem8);
    }
  }
}
