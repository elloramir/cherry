package game.model {
  public class Player { public var hp:int = 10; public function Player() {} }
}
package game {
  import game.model.Player;
  public class World { public var p:Player = new Player(); }
}
package {
  import game.World;
  import game.model.Player;
  import cherry.math.Vec2;
  public class Main { public function Main() { var w:World = new World(); var p:Player = w.p; var v:Vec2 = new Vec2(1, 2); trace(p.hp, v.x); } }
}
