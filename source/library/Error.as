/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

package {
  /**
   * Base class of every runtime error. Throw an instance and catch it by type:
   * `try { ... } catch (e:RangeError) { trace(e.message); }`
   */
  public class Error {
    /** Human readable description of the problem. */
    public var message:String;
    /** Name of the error class, used by toString(). */
    public var name:String;
    /** Optional numeric error code. */
    public var errorID:int;

    public function Error(message:String = "", id:int = 0) {
      this.message = message;
      this.name = "Error";
      this.errorID = id;
    }

    /** Stack trace text (not recorded yet: always null). */
    public function getStackTrace():String { return null; }

    /** "name: message", or only the name when there is no message. */
    public function toString():String {
      if (message == "") { return name; }
      return name + ": " + message;
    }
  }

  /** A definition (a class or a function) could not be found or is invalid. */
  public class DefinitionError extends Error {
    public function DefinitionError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "DefinitionError";
    }
  }

  /** A variable was used before it was given a value. */
  public class UninitializedError extends Error {
    public function UninitializedError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "UninitializedError";
    }
  }

  /** An argument had an invalid value. */
  public class ArgumentError extends Error {
    public function ArgumentError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "ArgumentError";
    }
  }

  /** An index or value is outside the accepted range. */
  public class RangeError extends Error {
    public function RangeError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "RangeError";
    }
  }

  /** A value is not of the expected type, or a null reference was used. */
  public class TypeError extends Error {
    public function TypeError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "TypeError";
    }
  }

  /** An operation is not supported by this object. */
  public class UnsupportedError extends Error {
    public function UnsupportedError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "UnsupportedError";
    }
  }

  /** Misuse of eval(). */
  public class EvalError extends Error {
    public function EvalError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "EvalError";
    }
  }

  /** A reference to an undefined property or variable. */
  public class ReferenceError extends Error {
    public function ReferenceError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "ReferenceError";
    }
  }

  /** A security violation. */
  public class SecurityError extends Error {
    public function SecurityError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "SecurityError";
    }
  }

  /** Text that cannot be parsed. */
  public class SyntaxError extends Error {
    public function SyntaxError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "SyntaxError";
    }
  }

  /** A malformed URI. */
  public class URIError extends Error {
    public function URIError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "URIError";
    }
  }

  /** Invalid bytecode. */
  public class VerifyError extends Error {
    public function VerifyError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "VerifyError";
    }
  }

  /** An input or output operation failed. */
  public class IOError extends Error {
    public function IOError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "IOError";
    }
  }

  /** A read went past the end of the data. */
  public class EOFError extends IOError {
    public function EOFError(message:String = "", id:int = 0) {
      super(message, id);
      this.name = "EOFError";
    }
  }
}
