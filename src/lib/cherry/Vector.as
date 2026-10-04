package cherry {
  public class Vector {
    public var length:int;
    private var data:int;
    private var cap:int;

    public function Vector() {
      length = 0;
      data = 0;
      cap = 0;
    }

    private function grow():void {
      var nc:int = cap * 2;
      if (nc == 0) { nc = 4; }
      var nd:int = mem_alloc(nc * 8);
      var i:int = 0;
      while (i < length) {
        mem_store_f64(nd + i * 8, mem_load_f64(data + i * 8));
        i += 1;
      }
      data = nd;
      cap = nc;
    }

    public function push(value:Number):void {
      if (length >= cap) { grow(); }
      mem_store_f64(data + length * 8, value);
      length += 1;
    }

    public function __get(index:int):Number {
      return mem_load_f64(data + index * 8);
    }

    public function __set(index:int, value:Number):void {
      mem_store_f64(data + index * 8, value);
    }

    public function pop():Number {
      length -= 1;
      return mem_load_f64(data + length * 8);
    }

    public function dispose():void {
      mem_free(data);
      length = 0;
      data = 0;
      cap = 0;
    }
  }
}
