/*
** Copyright (c) 2026 Elloramir
**
** Permission is hereby granted, free of charge, to any person obtaining a copy
** of this software and associated documentation files (the "Software"), to
** deal in the Software without restriction, including without limitation the
** rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
** sell copies of the Software, and to permit persons to whom the Software is
** furnished to do so, subject to the following conditions:
**
** The above copyright notice and this permission notice shall be included in
** all copies or substantial portions of the Software.
**
** THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
** IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
** FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
** AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
** LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
** FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
** IN THE SOFTWARE.
*/

package {
  import cherry.graphics.font.Font;
  import cherry.graphics.Color;
  import cherry.graphics.Batcher;
  import cherry.graphics.FrameBuffer;
  import cherry.system.Window;
  import cherry.system.Keyboard;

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
    public var ship:Ship;
    public var bullets:Array;
    public var rocks:Array;
    public var score:int;
    public var cooldown:Number;
    private var gfx:Batcher;

    public function Game() {}

    public function setup():void {
      ship = new Ship();
      bullets = new Array();
      rocks = new Array();
      score = 0;
      cooldown = 0;
      spawnRocks(6);
    }

    public function spawnRocks(count:int):void {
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

    public function wrap(e:Ship):void {
      if (e.x < 0) { e.x += Window.width(); }
      if (e.x > Window.width()) { e.x -= Window.width(); }
      if (e.y < 0) { e.y += Window.height(); }
      if (e.y > Window.height()) { e.y -= Window.height(); }
    }

    public function dist(ax:Number, ay:Number, bx:Number, by:Number):Number {
      var dx:Number = ax - bx;
      var dy:Number = ay - by;
      return Math.sqrt(dx * dx + dy * dy);
    }

    public function fire():void {
      var speed:Number = 400;
      var bx:Number = ship.x + Math.cos(ship.angle) * 14;
      var by:Number = ship.y + Math.sin(ship.angle) * 14;
      bullets.push(new Bullet(bx, by, ship.vx + Math.cos(ship.angle) * speed,
        ship.vy + Math.sin(ship.angle) * speed));
    }

    public function update(dt:Number):void {
      var turn:Number = 3.4;
      if (Keyboard.isDown(Keyboard.LEFT)) { ship.angle -= turn * dt; }
      if (Keyboard.isDown(Keyboard.RIGHT)) { ship.angle += turn * dt; }
      if (Keyboard.isDown(Keyboard.UP)) {
        ship.vx += Math.cos(ship.angle) * 260 * dt;
        ship.vy += Math.sin(ship.angle) * 260 * dt;
      }
      ship.vx *= 0.99;
      ship.vy *= 0.99;
      ship.x += ship.vx * dt;
      ship.y += ship.vy * dt;
      wrap(ship);

      cooldown -= dt;
      if (Keyboard.isDown(Keyboard.SPACE) && cooldown <= 0) {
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

    public function render():void {
      gfx.clear();

      gfx.setColor(new Color(0.8, 0.8, 0.9, 1));
      var i:int = 0;
      while (i < rocks.length) {
        var r:Rock = rocks[i];
        gfx.circle(r.x, r.y, r.radius, 10);
        i += 1;
      }

      gfx.setColor(new Color(1, 1, 0.3, 1));
      i = 0;
      while (i < bullets.length) {
        var b:Bullet = bullets[i];
        gfx.rect(b.x - 2, b.y - 2, 4, 4);
        i += 1;
      }

      gfx.setColor(new Color(0.3, 1, 0.5, 1));
      gfx.push();
      gfx.translate(ship.x, ship.y);
      gfx.rotate(ship.angle);
      gfx.triangle(16, 0, -10, -10, -10, 10);
      gfx.pop();

      gfx.setColor(new Color(1, 1, 1, 0.9));
      gfx.print(Font.standard(), "score " + score, 14, 10);
      FrameBuffer.clear(new Color(0.02, 0.02, 0.05, 1));
      gfx.render();
    }

    public function tick():void {
      var dt:Number = Window.deltaTime();
      if (dt > 0.05) { dt = 0.05; }
      update(dt);
      render();
    }
    public function onInit():void {
      gfx = new Batcher();
      setup();
    }

    public function onFrame():void {
      tick();
    }
  }

  public class Main {
    public function Main() {
      var game:Game = new Game();
      Window.open("asteroids", 960, 540);
      Window.setInitEvent(game.onInit);
      Window.setFrameEvent(game.onFrame);
    }
  }
}
