package cherry {
  public class Object {
    private var keys:Array;
    private var values:Array;

    public function Object() {
      keys = new Array();
      values = new Array();
    }

    public function __setKey(key:String, value:*):void {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) { values[i] = value; return; }
        i += 1;
      }
      keys.push(key);
      values.push(value);
    }

    public function __getKey(key:String):* {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) { return values[i]; }
        i += 1;
      }
      return null;
    }

    public function hasKey(key:String):Boolean {
      var i:int = 0;
      while (i < keys.length) {
        if (str_equal(keys[i], key)) { return true; }
        i += 1;
      }
      return false;
    }

    public function dispose():void {
      if (__release(keys)) { keys.dispose(); ref_free(keys); }
      if (__release(values)) { values.dispose(); ref_free(values); }
    }
  }
}
