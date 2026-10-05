/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/MethodClosures/GetMCFromSuperClass.as

package MCPackage {
  public class BaseClass {
    public function echo( s:String ) : String {
      return s;
    }
  }
}

package MCPackage {
  public class GetMCFromSuperClass extends BaseClass {}
}

package {
  import cherry.test.Assert;
  import MCPackage.*;
  import cherry.test.Assert;

  public class Main {
    public function Main() {
      var obj:GetMCFromSuperClass = new GetMCFromSuperClass();
      Assert.eq( "*** Make sure that we can access the method ***", 1, 1 );
      Assert.eq( "obj.echo('bonjour')", "bonjour", obj.echo("bonjour") );
      var mc : Function = obj.echo;
      Assert.eq( "*** Get the method closure and compare to original ***", 1, 1 );
      Assert.eq( "obj.echo('foobar') == mc('foobar')", obj.echo("foobar"), mc("foobar") );
    }
  }
}
