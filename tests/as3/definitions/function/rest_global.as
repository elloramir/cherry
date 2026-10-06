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
;
;
;
;
      anon_myRest = function ( ... rest):int {
        return rest.length;
      }
;
;
;
;
      resArray = [foo, new Array().toString(),-1,2,"3",true,undefined,null,Number.NaN];
      if( !myRest2( new Array(),foo, new Array().toString(),-1,2,"3",true,undefined,null,Number.NaN )){
        Assert.eq("ERROR", 0, 1);
      }
    }
  }
}
