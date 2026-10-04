package cherry.collections {
  public class List<T> {
    private var items:Vector.<T>;

    public function List() {
      items = new Vector.<T>();
    }

    public function add(value:T):void {
      items.push(value);
    }

    public function size():int {
      return items.length;
    }

    public function get(index:int):T {
      return items[index];
    }

    public function set(index:int, value:T):void {
      items[index] = value;
    }

    public function clear():void {
      while (items.length > 0) { items.pop(); }
    }

    public function removeAt(index:int):void {
      var j:int = index;
      while (j < items.length - 1) {
        items[j] = items[j + 1];
        j += 1;
      }
      items.pop();
    }

    public function indexOf(value:T):int {
      var i:int = 0;
      while (i < items.length) {
        if (items[i] == value) { return i; }
        i += 1;
      }
      return -1;
    }

    public function dispose():void {
      __release(items);
    }
  }
}
