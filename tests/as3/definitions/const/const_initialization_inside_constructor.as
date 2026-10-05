/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/const/ConstInitializationInsideConstructor.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  class Person {
    const name:String;

    function Person(theName:String)
    {
      name = theName;
    }

    function getName():String
    {
      return name;
    }
  }

  public class Main {
    public function Main() {
      var bob:Person = new Person("bob");
      Assert.eq("Initialize instance const inside constructor", "bob", bob.getName());
    }
  }
}
