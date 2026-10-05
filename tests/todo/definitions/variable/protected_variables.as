/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Variable/ProtectedVariables.as

package Package1
{
  public class Class1
  {
    protected var classItem1 = "Class1 protected var classItem1 set at creation time";
    protected const classItem2 = "Class1 protected const classItem2 set at creation time";
    protected static var classItem3 = "Class1 protected static var classItem3 set at creation time";
    protected static const classItem4 = "Class protected static const classItem4 set at creation time";

    public function setClassItem1(msg:*):*
    {
      classItem1 = msg;
    }

    public function getClassItem1():*
    {
      return classItem1;
    }

    public function getClassItem2():*
    {
      return classItem2;
    }

    public static function setClassItem3(msg:*):*
    {
      classItem3 = msg;
    }

    public static function getClassItem3():*
    {
      return classItem3;
    }

    public static function getClassItem4():*
    {
      return classItem4;
    }
  }

  public class Class2 extends Class1
  {
    public function getInheritedClassItem1():*
    {
      return classItem1;
    }

    public function getInheritedClassItem2():*
    {
      return classItem2;
    }

    public function getInheritedClassItem3():*
    {
      return classItem3;
    }

    public function getInheritedClassItem4():*
    {
      return classItem4;
    }
  }
}

package {
  import cherry.test.Assert;
  import Package1.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var c1 = new Class1();
      c1.setClassItem1("Modified Class1 classItem1");
      Assert.eq( "Class1 protected variable classItem1", "Modified Class1 classItem1", c1.getClassItem1());
      Assert.eq( "Class1 protected const variable classItem2", "Class1 protected const classItem2 set at creation time", c1.getClassItem2());
      Class1.setClassItem3("Modified Class1 classItem3");
      Assert.eq( "Class1 protected static variable classItem3", "Modified Class1 classItem3", Class1.getClassItem3());
      Assert.eq( "Class1 protected static const variable classItem4", "Class protected static const classItem4 set at creation time", Class1.getClassItem4());
      var c2 = new Class2();
      Assert.eq( "Class2 protected variable classItem1", "Class1 protected var classItem1 set at creation time", c2.getInheritedClassItem1());
      Assert.eq( "Class2 protected const variable classItem2", "Class1 protected const classItem2 set at creation time", c2.getInheritedClassItem2());
      Assert.eq( "Class2 protected static variable classItem3", "Modified Class1 classItem3", c2.getInheritedClassItem3());
      Assert.eq( "Class2 protected static const variable classItem4", "Class protected static const classItem4 set at creation time", c2.getInheritedClassItem4());
    }
  }
}
