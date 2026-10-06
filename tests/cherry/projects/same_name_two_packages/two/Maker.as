package two {
  import two.Item;

  public class Maker {
    public function test():int {
      var item:Item = new Item();
      return item.test();
    }
  }
}
