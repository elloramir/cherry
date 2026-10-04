package cherry {
  public function trace(value:*):void {
    cherry_print(value);
  }

  public function print(value:*):void {
    cherry_print(value);
  }

  public function getTimer():Number {
    return cherry_now();
  }
}
