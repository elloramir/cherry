package {
  import cherry.gpu.GPU;
  import cherry.graphics.Draw;
  import cherry.graphics.Color;
  import cherry.system.Window;
  import cherry.system.Keyboard;
  import cherry.system.Time;

  public class Ship {
    public var x:Number;
    public var y:Number;
    public var vx:Number;
    public var vy:Number;
    public var angle:Number;
    public function Ship() {
      x = 400;
      y = 300;
      vx = 0;
      vy = 0;
      angle = -1.5707963;
    }
  }

  public class Bullet {
    public var x:Number;
    public var y:Number;
    public var vx:Number;
    public var vy:Number;
    public var life:Number;
    public function Bullet(x:Number, y:Number, vx:Number, vy:Number) {
      this.x = x;
      this.y = y;
      this.vx = vx;
      this.vy = vy;
      this.life = 1.2;
    }
  }

  public class Rock {
    public var x:Number;
    public var y:Number;
    public var vx:Number;
    public var vy:Number;
    public var radius:Number;
    public function Rock(x:Number, y:Number, vx:Number, vy:Number, radius:Number) {
      this.x = x;
      this.y = y;
      this.vx = vx;
      this.vy = vy;
      this.radius = radius;
    }
  }

  public class Game {
    public static var ship:Ship;
    public static var bullets:Array;
    public static var rocks:Array;
    public static var score:int;
    public static var cooldown:Number;

    public static function setup():void {
      ship = new Ship();
      bullets = new Array();
      rocks = new Array();
      score = 0;
      cooldown = 0;
      spawnRocks(6);
    }

    public static function spawnRocks(count:int):void {
      var i:int = 0;
      while (i < count) {
        var angle:Number = Math.random() * 6.2831853;
        var dist:Number = 200 + Math.random() * 200;
        var x:Number = Window.width() / 2 + Math.cos(angle) * dist;
        var y:Number = Window.height() / 2 + Math.sin(angle) * dist;
        var speed:Number = 20 + Math.random() * 60;
        var heading:Number = Math.random() * 6.2831853;
        rocks.push(new Rock(x, y, Math.cos(heading) * speed, Math.sin(heading) * speed, 24));
        i += 1;
      }
    }

    public static function wrap(e:Ship):void {
      if (e.x < 0) { e.x += Window.width(); }
      if (e.x > Window.width()) { e.x -= Window.width(); }
      if (e.y < 0) { e.y += Window.height(); }
      if (e.y > Window.height()) { e.y -= Window.height(); }
    }

    public static function dist(ax:Number, ay:Number, bx:Number, by:Number):Number {
      var dx:Number = ax - bx;
      var dy:Number = ay - by;
      return Math.sqrt(dx * dx + dy * dy);
    }

    public static function fire():void {
      var speed:Number = 400;
      var bx:Number = ship.x + Math.cos(ship.angle) * 14;
      var by:Number = ship.y + Math.sin(ship.angle) * 14;
      bullets.push(new Bullet(bx, by, ship.vx + Math.cos(ship.angle) * speed,
        ship.vy + Math.sin(ship.angle) * speed));
    }

    public static function update(dt:Number):void {
      var turn:Number = 3.4;
      if (Keyboard.isKeyDown(Keyboard.LEFT)) { ship.angle -= turn * dt; }
      if (Keyboard.isKeyDown(Keyboard.RIGHT)) { ship.angle += turn * dt; }
      if (Keyboard.isKeyDown(Keyboard.UP)) {
        ship.vx += Math.cos(ship.angle) * 260 * dt;
        ship.vy += Math.sin(ship.angle) * 260 * dt;
      }
      ship.vx *= 0.99;
      ship.vy *= 0.99;
      ship.x += ship.vx * dt;
      ship.y += ship.vy * dt;
      wrap(ship);

      cooldown -= dt;
      if (Keyboard.isKeyDown(Keyboard.SPACE) && cooldown <= 0) {
        fire();
        cooldown = 0.18;
      }

      var i:int = 0;
      while (i < bullets.length) {
        var b:Bullet = bullets[i];
        b.x += b.vx * dt;
        b.y += b.vy * dt;
        b.life -= dt;
        if (b.life <= 0 || b.x < 0 || b.x > Window.width() || b.y < 0 || b.y > Window.height()) {
          bullets[i] = bullets[bullets.length - 1];
          bullets.pop();
        } else {
          i += 1;
        }
      }

      i = 0;
      while (i < rocks.length) {
        var r:Rock = rocks[i];
        r.x += r.vx * dt;
        r.y += r.vy * dt;
        if (r.x < 0) { r.x += Window.width(); }
        if (r.x > Window.width()) { r.x -= Window.width(); }
        if (r.y < 0) { r.y += Window.height(); }
        if (r.y > Window.height()) { r.y -= Window.height(); }

        var hit:Boolean = false;
        var j:int = 0;
        while (j < bullets.length) {
          var bb:Bullet = bullets[j];
          if (dist(r.x, r.y, bb.x, bb.y) < r.radius) {
            bullets[j] = bullets[bullets.length - 1];
            bullets.pop();
            hit = true;
            break;
          }
          j += 1;
        }
        if (hit) {
          rocks[i] = rocks[rocks.length - 1];
          rocks.pop();
          score += 10;
        } else {
          if (dist(r.x, r.y, ship.x, ship.y) < r.radius + 10) {
            score = 0;
            ship = new Ship();
          }
          i += 1;
        }
      }

      if (rocks.length == 0) { spawnRocks(6); }
    }

    public static function render():void {
      GPU.clearColor(0.02, 0.02, 0.05, 1);
      GPU.clear();
      GPU.matrixMode(GPU.PROJECTION);
      GPU.loadIdentity();
      GPU.ortho(0, Window.width(), Window.height(), 0, -1, 1);
      GPU.matrixMode(GPU.MODELVIEW);
      GPU.loadIdentity();

      new Color(0.8, 0.8, 0.9, 1).apply();
      var i:int = 0;
      while (i < rocks.length) {
        var r:Rock = rocks[i];
        Draw.circle(r.x, r.y, r.radius, 10);
        i += 1;
      }

      new Color(1, 1, 0.3, 1).apply();
      i = 0;
      while (i < bullets.length) {
        var b:Bullet = bullets[i];
        Draw.rect(b.x - 2, b.y - 2, 4, 4);
        i += 1;
      }

      new Color(0.3, 1, 0.5, 1).apply();
      GPU.pushMatrix();
      GPU.translatef(ship.x, ship.y, 0);
      GPU.rotatef(ship.angle * 57.29578, 0, 0, 1);
      Draw.triangle(16, 0, -10, -10, -10, 10);
      GPU.popMatrix();

      GPU.draw();
    }

    public static function tick():void {
      var dt:Number = Time.delta() / 1000;
      if (dt > 0.05) { dt = 0.05; }
      update(dt);
      render();
    }
  }

  public function init():void {
    Game.setup();
  }

  public function frame():void {
    Game.tick();
  }
}
