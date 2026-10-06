/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Interfaces/ImplTwoInterfacesSameMethod.as

package ImplTwoInterfacesSameMethod{

  public interface A{
    function sameName():*;
  }

}

package ImplTwoInterfacesSameMethod{

  public interface B{
    function sameName():*;
  }

}

package ImplTwoInterfacesSameMethod{
  public class C implements A, B{

    public function sameName():*{ return "{A,B} function sameName"; }
  }
}

package {
  import cherry.test.Assert;
  import ImplTwoInterfacesSameMethod.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var OBJ = new C();
      Assert.eq( "Interface name does not disambiguate method definitions",
        "{A,B} function sameName",
        OBJ.A::sameName() );
      Assert.eq( "Interface name does not disambiguate method definitions",
        "{A,B} function sameName",
        OBJ.B::sameName() );
    }
  }
}
