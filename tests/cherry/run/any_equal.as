package {
  public class Main {
    private function yes(name:String, v:Boolean):void { if (!v) { throw new Error(name + " should be true"); } }
    private function no(name:String, v:Boolean):void { if (v) { throw new Error(name + " should be false"); } }

    public function Main() {
      var s1:* = "wide";
      var s2:* = "small";
      var s3:* = "wi" + "de";
      var n1:* = 5;
      var n2:* = 5;
      var n3:* = 6;
      var five:* = "5";
      var t:* = true;
      var nul:* = null;
      var o1:* = new Object();
      var o2:* = new Object();
      no("different strings", s1 == s2);
      yes("equal strings", s1 == s3);
      yes("equal numbers", n1 == n2);
      no("different numbers", n1 == n3);
      yes("string and number", "5" == n1);
      yes("number and string", n1 == "5");
      yes("any string and any number", n1 == five);
      no("string and other number", n3 == "5");
      yes("bool and number", t == 1);
      yes("null equals null", nul == null);
      no("null and string", nul == s1);
      no("string and null", s1 == nul);
      yes("same object", o1 == o1);
      no("different objects", o1 == o2);
      no("object and string", o1 == s1);
      yes("strict equal strings", s1 === s3);
      no("strict string and number", five === n1);
      yes("strict numbers", n1 === n2);
      no("not equal", s1 != s3);
      yes("not equal strings", s1 != s2);
      yes("untyped arithmetic on text", five * 2 == 10);
      trace("any equality ok");
    }
  }
}
