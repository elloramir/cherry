package cherry.collections {
  public class Vector<T> {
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
        __cell_store(nd + i * 8, __cell_load(data + i * 8));
        i += 1;
      }
      mem_free(data);
      data = nd;
      cap = nc;
    }

    public function push(value:T):void {
      if (length >= cap) { grow(); }
      __cell_store(data + length * 8, value);
      length += 1;
    }

    public function __get(index:int):T {
      return __cell_load(data + index * 8);
    }

    public function __set(index:int, value:T):void {
      __cell_store(data + index * 8, value);
    }

    public function pop():T {
      length -= 1;
      return __cell_load(data + length * 8);
    }

    public function dispose():void {
      mem_free(data);
      length = 0;
      data = 0;
      cap = 0;
    }
  }
}
