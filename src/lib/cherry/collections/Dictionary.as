package cherry.collections {
  public class Dictionary {
    private var keys:Array;
    private var values:Array;
    public var count:int;

    public function Dictionary() {
      keys = new Array();
      values = new Array();
      count = 0;
    }

    private function indexOfKey(key:*):int {
      var i:int = 0;
      while (i < keys.length) {
        if (value_equal(keys[i], key)) { return i; }
        i += 1;
      }
      return -1;
    }

    public function set(key:*, value:*):void {
      var i:int = indexOfKey(key);
      if (i < 0) {
        keys.push(key);
        values.push(value);
        count += 1;
      } else {
        values[i] = value;
      }
    }

    public function get(key:*):* {
      var i:int = indexOfKey(key);
      if (i < 0) { return null; }
      return values[i];
    }

    public function has(key:*):Boolean {
      return indexOfKey(key) >= 0;
    }

    public function remove(key:*):void {
      var i:int = indexOfKey(key);
      if (i < 0) { return; }
      keys[i] = keys[keys.length - 1];
      values[i] = values[values.length - 1];
      keys.pop();
      values.pop();
      count -= 1;
    }

    public function __get(key:*):* {
      return get(key);
    }

    public function __set(key:*, value:*):void {
      set(key, value);
    }

    public function keyAt(i:int):* {
      return keys[i];
    }

    public function valueAt(i:int):* {
      return values[i];
    }

    public function dispose():void {
      __release(keys);
      __release(values);
    }
  }
}
