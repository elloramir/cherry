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

package com.example.game {
  import cherry.collections.Dictionary;

  public interface IUpdatable { function update(dt:Number):void; }

  public class Entity implements IUpdatable {
    public static const GRAVITY:Number = 9.8;
    private static var nextId:int = 1;
    public var id:int;
    public var x:Number = 0;
    public var y:Number = 0;
    protected var vy:Number = 0;
    private var tags:Vector.<String> = new Vector.<String>();
    public function Entity(x:Number = 0, y:Number = 0) {
      this.id = nextId++;
      this.x = x; this.y = y;
    }
    public function addTag(t:String):Entity { tags.push(t); return this; }
    public function hasTag(t:String):Boolean { return tags.indexOf(t) >= 0; }
    public function update(dt:Number):void { vy += GRAVITY * dt; y += vy * dt; }
    public function toString():String { return "Entity#" + id + "(" + x.toFixed(1) + "," + y.toFixed(1) + ")"; }
  }

  public class Player extends Entity {
    public var score:int = 0;
    private var onScore:Function;
    public function Player() { super(10, 20); addTag("player").addTag("alive"); }
    public function set scoreListener(f:Function):void { onScore = f; }
    public function addScore(n:int):void {
      score += n;
      if (onScore != null) { onScore(score); }
    }
    override public function update(dt:Number):void { super.update(dt); if (y > 100) { y = 100; vy = 0; } }
  }

  public class World {
    private var entities:Array = [];
    private var byTag:Dictionary = new Dictionary();
    public function add(e:Entity):void {
      entities.push(e);
      for each (var t:String in ["player", "alive", "enemy"]) {
        if (e.hasTag(t)) {
          if (!byTag.has(t)) { byTag.set(t, []); }
          (byTag.get(t) as Array).push(e);
        }
      }
    }
    public function step(dt:Number):void { for each (var e:IUpdatable in entities) { e.update(dt); } }
    public function count(tag:String):int { return byTag.has(tag) ? (byTag.get(tag) as Array).length : 0; }
    public function get size():int { return entities.length; }
  }
}
package {
  import com.example.game.*;
  public class Main {
    public function Main() {
      var w:World = new World();
      var p:Player = new Player();
      var log:Array = [];
      p.scoreListener = function(s:int):void { log.push("score " + s); };
      w.add(p); w.add(new Entity(1, 2).addTag("enemy"));
      for (var i:int = 0; i < 30; i++) { w.step(0.1); }
      p.addScore(5); p.addScore(7);
      trace(w.size + " " + w.count("player") + " " + w.count("enemy") + " " + w.count("none"));
      trace(p); trace(log.join("; "));
      trace(JSON.stringify({id: p.id, pos: [p.x, p.y], tags: ["a"]}));
    }
  }
}
