/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/Exceptions/MultipleCatchBlocksURI.as

package MultipleCatchBlocksURI
{
  public class URIErrors
  {
    var a:Number;

    public function MyArgumentError(a:*):Number
    {
      var k:String = decodeURI("!@#$%^&*()<>?");
      return 6;

    }

  }

}

package {
  import cherry.test.Assert;
  import MultipleCatchBlocksURI.*;
  import cherry.test.Assert;

  var thisError:*;

  public class Main {
    public function Main() {
      var z = new URIErrors();
      thisError = "no error";
      try{
        z.MyArgumentError(6);
      }catch(e:ReferenceError){
        thisError=e.toString();
      }catch(e1:TypeError){
        thisError=e1.toString();
      }catch(e2:ArgumentError){
        thisError=e2.toString();
      }catch(e3:URIError){
        thisError=(e3.toString()).substr(0,21);
      }catch(e4:UninitializedError){
        thisError=e4.toString();
      }catch(e5:EvalError){
        thisError=e5.toString();
      }catch(e6:RangeError){
        thisError=e6.toString();
      }catch(e7:DefinitionError){
        thisError="This is Definition Error";
      }catch(e8:SyntaxError){
        thisError="This is Syntax Error";
      }catch(e9:VerifyError){
        thisError="This is Verify Error";
      }catch(e10:Error){
        thisError=e7.toString();
      }finally{
        Assert.eq( "Testing catch block with URI Error", "URIError: Error #1052",thisError);
      }
    }
  }
}
