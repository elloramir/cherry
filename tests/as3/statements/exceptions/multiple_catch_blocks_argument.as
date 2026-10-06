/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/Exceptions/MultipleCatchBlocksArgument.as

package MultipleCatchBlocksArgument
{
  public class ArgumentErrors
  {
    var a:Number;

    public function MyArgumentError(a:*):Number
    {

      return 6;

    }

  }
}

package {
  import cherry.test.Assert;
  import MultipleCatchBlocksArgument.*;
  import cherry.test.Assert;

  var thisError:*;

  public class Main {
    public function Main() {
      var z = new ArgumentErrors();
      thisError = "no error";
      try{
        z.MyArgumentError();
      }catch(e:ReferenceError){
        thisError=e.toString();
      }catch(e1:TypeError){
        thisError=e1.toString();
      }catch(e2:ArgumentError){
        thisError=(e2.toString()).substr(0,26);
      }catch(e3:URIError){
        thisError=e3.toString()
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
        Assert.eq( "Testing catch block with Argument Error", "ArgumentError: Error #1063",thisError);
      }
    }
  }
}
