package {
  import cherry.test.Assert;

  public class Main {
    private var log:String = "";

    private function note(s:String):void { log += s + ","; }

    public function Main() {
      for (var i:int = 0; i < 3; i++) {
        try {
          if (i == 1) { continue; }
          note("body" + i);
        } finally {
          note("f" + i);
        }
      }
      Assert.eq("continue runs the finally", "body0,f0,f1,body2,f2,", log);

      log = "";
      while (true) {
        try { break; } finally { note("w"); }
      }
      Assert.eq("break runs the finally", "w,", log);

      log = "";
      outer: for (var a:int = 0; a < 2; a++) {
        for (var b:int = 0; b < 2; b++) {
          try {
            if (b == 1) { continue outer; }
            note("in" + a + b);
          } finally {
            note("fin" + a + b);
          }
        }
      }
      Assert.eq("a labeled continue runs the finally of the inner loop", "in00,fin00,fin01,in10,fin10,fin11,", log);

      log = "";
      switch (1) {
        case 1:
          try { note("case"); break; } finally { note("sw"); }
      }
      Assert.eq("break out of a switch", "case,sw,", log);

      log = "";
      lbl: {
        try { break lbl; } finally { note("block"); }
      }
      Assert.eq("break out of a labeled block", "block,", log);

      log = "";
      for (var j:int = 0; j < 2; j++) {
        try {
          try { if (j == 0) { continue; } note("body"); } finally { note("inner" + j); }
        } finally {
          note("outer" + j);
        }
      }
      Assert.eq("two finally blocks, the inner first", "inner0,outer0,body,inner1,outer1,", log);

      log = "";
      try {
        for (var k:int = 0; k < 2; k++) {
          try { break; } finally { note("loop"); }
        }
        note("after");
      } finally {
        note("outside");
      }
      Assert.eq("a finally outside the loop is not run by break", "loop,after,outside,", log);
    }
  }
}
