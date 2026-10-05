package cherry.collections {
  public class Array {
    public var length:int;
    private var data:int;
    private var cap:int;

    public function Array() {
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
        mem_store_ptr(nd + i * 8, mem_load_ptr(data + i * 8));
        i += 1;
      }
      data = nd;
      cap = nc;
    }

    public function push(value:*):void {
      if (length >= cap) { grow(); }
      mem_store_ptr(data + length * 8, gc_retain_ref(value));
      length += 1;
    }

    public function __get(index:int):* {
      return mem_load_ptr(data + index * 8);
    }

    public function __set(index:int, value:*):void {
      mem_store_ptr(data + index * 8, value);
    }

    public function pop():* {
      length -= 1;
      return mem_load_ptr(data + length * 8);
    }

    public function dispose():void {
      var i:int = 0;
      while (i < length) {
        var b:* = mem_load_ptr(data + i * 8);
        if (__release(b)) { ref_free(b); }
        i += 1;
      }
      mem_free(data);
      length = 0;
      data = 0;
      cap = 0;
    }
  }
}
