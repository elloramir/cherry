/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Function/RestGlobal.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  function myRest( ... rest ):int{
    return rest.length;
  }
  function foo():*{}
  function myRest2( a:Array, ... cust):Boolean {
    if( cust.length > 0 ){
      for( var i:int = 0; i < cust.length; i++ ){
        Assert.eq( "myRest2( a:Array, ... cust)", resArray[i], cust[i] );
      }
      return true;
    } else {
      return false;
    }
  }

  var resArray:Array;
  var anon_myRest:*;

  public class Main {
    public function Main() {
      Assert.expectEq ("myRest( ... rest) called with zero Args", 0, myRest() );
      Assert.expectEq ("myRest( ... rest) called with one Arg", 1, myRest(1) );
      Assert.expectEq ("myRest( ... rest) called with multiple Args", 4, myRest(1,2,3,4) );
      Assert.expectEq ("myRest( ... rest) called with multiple different Args", 4, myRest(1,"2",false,Number.NaN) );
      anon_myRest = function ( ... rest):int {
        return rest.length;
      }
      Assert.expectEq ("anon_myRest( ... rest) called with zero Args", 0, anon_myRest() );
      Assert.expectEq ("anon_myRest( ... rest) called with one Arg", 1, anon_myRest(1) );
      Assert.expectEq ("anon_myRest( ... rest) called with multiple Args", 4, anon_myRest(1,2,3,4) );
      Assert.expectEq ("anon_myRest( ... rest) called with multiple different Args", 4, anon_myRest(1,"2",false,Number.NaN) );
      resArray = [foo, new Array().toString(),-1,2,"3",true,undefined,null,Number.NaN];
      if( !myRest2( new Array(),foo, new Array().toString(),-1,2,"3",true,undefined,null,Number.NaN )){
        Assert.eq("ERROR", 0, 1);
      }
    }
  }
}
