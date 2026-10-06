/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Statements/Exceptions/MultipleCatchBlocksWithRange1.as

package {
  import cherry.test.Assert;
  import cherry.test.Assert;

  var thisError:*;

  public class Main {
    public function Main() {
      thisError = "no error";
      try {
        throw new RangeError();
      } catch(e:ReferenceError){
        thisError="This is Reference Error";
      }catch(e1:ArgumentError){
        thisError="This is Argument Error";
      }catch(e2:URIError){
        thisError="This is URI Error";
      }catch(e3:EvalError){
        thisError="This is Eval Error";
      }catch(e4:RangeError){
        thisError="This is Range Error";
      }catch(e4:TypeError){
        thisError="This is Type Error";
      }catch(e5:SecurityError){
        thisError="This is security Error";
      }catch(e6:DefinitionError){
        thisError="This is Definition Error";
      }catch(e7:UninitializedError){
        thisError="This is Uninitialized Error";
      }catch(e8:SyntaxError){
        thisError="This is Syntax Error";
      }catch(e9:VerifyError){
        thisError="This is Verify Error";
      }catch(e10:Error){
        thisError = e10.toString();
      }finally{
        Assert.eq( "Testing try block with throw statement", "Error: This is Range Error"        ,Error(thisError)+"" );
      }
    }
  }
}
