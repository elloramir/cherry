/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */
// Adapted from avmplus test/acceptance/as3/Definitions/Classes/Ext/ExtError.as

package ExtError{

  public class CustError extends Error{}

}

package ExtError{

  public dynamic class CustError2 extends Error{
    public function CustError2(message:* =""){
      this.message = message;
    }
  }

}

package ExtError{

  public class CustEvalError extends EvalError{}

}

package ExtError{

  public dynamic class CustEvalError2 extends EvalError{
    public function CustEvalError2(message:* =""){
      this.message = message;
    }
  }

}

package ExtError{

  public class CustRangeError extends RangeError{}

}

package ExtError{

  public dynamic class CustRangeError2 extends RangeError{
    public function CustRangeError2(message:* =""){
      this.message = message;
    }
  }

}

package ExtError{

  public class CustReferenceError extends ReferenceError{}

}

package ExtError{

  public dynamic class CustReferenceError2 extends ReferenceError{
    public function CustReferenceError2(message:* =""){
      this.message = message;
    }
  }

}

package ExtError{

  public class CustTypeError extends TypeError{}

}

package ExtError{

  public dynamic class CustTypeError2 extends TypeError{
    public function CustTypeError2(message:* =""){
      this.message = message;
    }
  }

}

package {
  import cherry.test.Assert;
  import ExtError.*;
  import cherry.test.Assert;
  var err:*;

  public class Main {
    public function Main() {
      var error = new CustError();
      var ee = new CustEvalError();
      var te = new CustTypeError();
      var re = new CustReferenceError();
      var ra = new CustRangeError();
      Assert.eq( "var error = new CustError()", "Error", error.toString() );
      Assert.eq( "var ee = new CustEvalError()", "EvalError", ee.toString() );
      Assert.eq( "var te = new CustTypeError()", "TypeError", te.toString() );
      Assert.eq( "var re = new CustReferenceError()", "ReferenceError", re.toString() );
      Assert.eq( "var ra = new CustRangeError()", "RangeError", ra.toString() );
      Assert.eq( "typeof new CustError()", "object", typeof new CustError() );
      Assert.eq( "typeof new CustEvalError()", "object", typeof new CustEvalError() );
      Assert.eq( "typeof new CustTypeError()", "object", typeof new CustTypeError() );
      Assert.eq( "typeof new CustReferenceError()", "object", typeof new CustReferenceError() );
      Assert.eq( "typeof new CustRangeError()", "object", typeof new CustRangeError() );
      error = new CustError2();
      ee = new CustEvalError2();
      te = new CustTypeError2();
      re = new CustReferenceError2();
      ra = new CustRangeError2();
      Assert.eq( "var error = new CustError2()", "Error", error.toString() );
      Assert.eq( "var ee = new CustEvalError2()", "EvalError", ee.toString() );
      Assert.eq( "var te = new CustTypeError2()", "TypeError", te.toString() );
      Assert.eq( "var re = new CustReferenceError2()", "ReferenceError", re.toString() );
      Assert.eq( "var ra = new CustRangeError2()", "RangeError", ra.toString() );
      error = new CustError2("test");
      ee = new CustEvalError2("eval error");
      te = new CustTypeError2("type error");
      re = new CustReferenceError2("reference error");
      ra = new CustRangeError2("range error");
      Assert.eq( "var error = new CustError2('test')", "Error: test", error.toString() );
      Assert.eq( "var ee = new CustEvalError2('eval error')", "EvalError: eval error", ee.toString() );
      Assert.eq( "var te = new CustTypeError2('type error')", "TypeError: type error", te.toString() );
      Assert.eq( "var re = new CustReferenceError2('reference error')", "ReferenceError: reference error", re.toString() );
      Assert.eq( "var ra = new CustRangeError2('range error')", "RangeError: range error", ra.toString() );
      Assert.eq( "typeof new CustError2()", "object", typeof new CustError2() );
      Assert.eq( "typeof new CustEvalError2()", "object", typeof new CustEvalError2() );
      Assert.eq( "typeof new CustTypeError2()", "object", typeof new CustTypeError2() );
      Assert.eq( "typeof new CustReferenceError2()", "object", typeof new CustReferenceError2() );
      Assert.eq( "typeof new CustRangeError2()", "object", typeof new CustRangeError2() );
      Assert.eq( "typeof new CustError2('test')", "object", typeof new CustError2('test') );
      Assert.eq( "typeof new CustEvalError2('test')", "object", typeof new CustEvalError2('test') );
      Assert.eq( "typeof new CustTypeError2('test')", "object", typeof new CustTypeError2('test') );
      Assert.eq( "typeof new CustReferenceError2('test')", "object", typeof new CustReferenceError2('test') );
      Assert.eq( "typeof new CustRangeError2('test')", "object", typeof new CustRangeError2('test') );
      Assert.eq( "(err = new CustError2(), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustError2]",
        (err = new CustError2(), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustEvalError2(), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustEvalError2]",
        (err = new CustEvalError2(), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustTypeError2(), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustTypeError2]",
        (err = new CustTypeError2(), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustReferenceError2(), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustReferenceError2]",
        (err = new CustReferenceError2(), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustRangeError2(), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustRangeError2]",
        (err = new CustRangeError2(), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustError2('test'), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustError2]",
        (err = new CustError2('test'), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustEvalError2('test'), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustEvalError2]",
        (err = new CustEvalError2('test'), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustTypeError2('test'), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustTypeError2]",
        (err = new CustTypeError2('test'), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustReferenceError2('test'), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustReferenceError2]",
        (err = new CustReferenceError2('test'), err.getClass = Object.prototype.toString, err.getClass() ) );
      Assert.eq( "(err = new CustRangeError2('test'), err.getClass = Object.prototype.toString, err.getClass() )",
        "[object CustRangeError2]",
        (err = new CustRangeError2('test'), err.getClass = Object.prototype.toString, err.getClass() ) );
    }
  }
}
