package {
  public class Main {
    private static var _instance:Main;
    public static function get instance():Main { if (_instance == null) { _instance = new Main(); } return _instance; }
    public var name:String = "m";
    public function Main() {}
  }
}
