package cherry {
  native function cherry_print(value:*):void;
  native function cherry_now():Number;

  native function mem_alloc(size:int):int;
  native function mem_load_f64(ptr:int):Number;
  native function mem_store_f64(ptr:int, value:Number):void;
  native function mem_load_i32(ptr:int):int;
  native function mem_store_i32(ptr:int, value:int):void;
  native function mem_load_ptr(ptr:int):*;
  native function mem_store_ptr(ptr:int, value:*):void;
  native function str_equal(a:String, b:String):Boolean;
  native function box_tag(v:*):Number;
  native function value_equal(a:*, b:*):Boolean;
  native function gc_retain_ref(v:*):*;

  native function str_charAt(s:String, i:int):String;
  native function str_charCodeAt(s:String, i:int):int;
  native function str_indexOf(s:String, sub:String):int;
  native function str_substr(s:String, start:int, length:int):String;
  native function str_substring(s:String, start:int, end:int):String;
  native function str_toUpperCase(s:String):String;
  native function str_toLowerCase(s:String):String;
  native function str_trim(s:String):String;
  native function __release(v:Object):Boolean;
  native function ref_free(v:Object):void;
  native function mem_free(ptr:int):void;
}
