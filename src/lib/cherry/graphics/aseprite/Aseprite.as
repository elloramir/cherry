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

package cherry.graphics.aseprite {
  import cherry.fs.FS;
  import cherry.graphics.Texture;

  /**
   * Reader and renderer for Aseprite files (.ase / .aseprite). Layers, cels (raw, linked, compressed and
   * tilemap), tags, slices, tilesets and palettes are parsed; frames are composited to RGBA with the blend
   * modes of the layers.
   *
   * <pre>
   * var ase:Aseprite = Aseprite.load("hero.aseprite");
   * var idle:AseTag = ase.tag("idle");
   * var pixels:ByteArray = ase.renderFrame(idle.from);
   * </pre>
   */
  public class Aseprite {
    /** Size of the sprite in pixels. */
    public var width:int;
    public var height:int;
    /** 32 (RGBA), 16 (grayscale) or 8 (indexed). */
    public var colorDepth:int;
    public var frames:Array = [];
    public var layers:Array = [];
    public var tags:Array = [];
    public var slices:Array = [];
    public var tilesets:Array = [];
    /** The palette as RGBA bytes, four per entry. */
    public var palette:ByteArray = new ByteArray();
    /** For indexed sprites: the palette entry that is transparent. */
    public var transparentIndex:int;
    /** Size of a pixel (width over height) for sprites with non square pixels. */
    public var pixelWidth:int = 1;
    public var pixelHeight:int = 1;
    /** Whether the layers' own opacity counts (a flag of the file header). */
    public var layerOpacityValid:Boolean;
    /** Default delay of a frame, in milliseconds (deprecated header field). */
    public var speed:int;

    /** Reads and parses a file. */
    public static function load(path:String):Aseprite {
      return parse(FS.readBytes(path));
    }

    /** Parses the contents of a file; the byte array may be at any position and is left at the end of the data. */
    public static function parse(bytes:ByteArray):Aseprite {
      var ase:Aseprite = new Aseprite();
      ase.read(bytes);
      return ase;
    }

    private function bad(why:String):void {
      throw new IOError("not a valid Aseprite file: " + why);
    }

    private function str(b:ByteArray):String {
      return b.readUTFBytes(b.readUnsignedShort());
    }

    private function read(b:ByteArray):void {
      b.endian = Endian.LITTLE_ENDIAN;
      var start:int = b.position;
      if (b.bytesAvailable < 128) { bad("too short"); }
      var fileSize:uint = b.readUnsignedInt();
      if (b.readUnsignedShort() != 0xA5E0) { bad("wrong magic number"); }
      var count:int = b.readUnsignedShort();
      width = b.readUnsignedShort();
      height = b.readUnsignedShort();
      colorDepth = b.readUnsignedShort();
      if (colorDepth != 32 && colorDepth != 16 && colorDepth != 8) { bad("color depth " + colorDepth); }
      layerOpacityValid = (b.readUnsignedInt() & 1) != 0;
      speed = b.readUnsignedShort();
      b.position += 8;
      transparentIndex = b.readUnsignedByte();
      b.position += 3;
      var colors:int = b.readUnsignedShort();
      pixelWidth = b.readUnsignedByte();
      pixelHeight = b.readUnsignedByte();
      if (pixelWidth == 0) { pixelWidth = 1; }
      if (pixelHeight == 0) { pixelHeight = 1; }
      b.position = start + 128;
      if (colors == 0) { colors = 256; }
      palette.length = colors * 4;
      for (var f:int = 0; f < count; f++) { readFrame(b); }
    }

    private function readFrame(b:ByteArray):void {
      var frameStart:int = b.position;
      var frameSize:uint = b.readUnsignedInt();
      if (b.readUnsignedShort() != 0xF1FA) { bad("frame " + frames.length + " has the wrong magic number"); }
      var oldCount:int = b.readUnsignedShort();
      var frame:AseFrame = new AseFrame(b.readUnsignedShort());
      b.position += 2;
      var newCount:uint = b.readUnsignedInt();
      var chunks:int = newCount != 0 ? newCount : oldCount;
      frames.push(frame);
      var owner:* = null;
      var tagUser:int = 0;
      for (var c:int = 0; c < chunks; c++) {
        var chunkStart:int = b.position;
        var size:uint = b.readUnsignedInt();
        var type:int = b.readUnsignedShort();
        var end:int = chunkStart + size;
        if (size < 6 || end > b.length) { bad("chunk out of range"); }
        switch (type) {
          case 0x0004: readOldPalette(b, false); break;
          case 0x0011: readOldPalette(b, true); break;
          case 0x2004: owner = readLayer(b); break;
          case 0x2005: owner = readCel(b, frame, end); break;
          case 0x2018: readTags(b); tagUser = 0; owner = null; break;
          case 0x2019: readPalette(b); break;
          case 0x2020: tagUser = readUserData(b, owner, tagUser, end); break;
          case 0x2022: owner = readSlice(b); break;
          case 0x2023: owner = readTileset(b, end); break;
          default: break;
        }
        b.position = end;
      }
      b.position = frameStart + frameSize;
    }

    private var nTagsLast:int;
    private var tagBase:int;

    private function readOldPalette(b:ByteArray, sixBit:Boolean):void {
      var packets:int = b.readUnsignedShort();
      var index:int = 0;
      for (var p:int = 0; p < packets; p++) {
        index += b.readUnsignedByte();
        var n:int = b.readUnsignedByte();
        if (n == 0) { n = 256; }
        for (var i:int = 0; i < n; i++) {
          var r:int = b.readUnsignedByte();
          var g:int = b.readUnsignedByte();
          var bl:int = b.readUnsignedByte();
          if (sixBit) { r = r * 255 / 63; g = g * 255 / 63; bl = bl * 255 / 63; }
          setColor(index + i, r, g, bl, 255);
        }
        index += n;
      }
    }

    private function setColor(index:int, r:int, g:int, bl:int, a:int):void {
      if (index * 4 + 4 > palette.length) { palette.length = index * 4 + 4; }
      palette[index * 4] = r;
      palette[index * 4 + 1] = g;
      palette[index * 4 + 2] = bl;
      palette[index * 4 + 3] = a;
    }

    private function readPalette(b:ByteArray):void {
      var size:uint = b.readUnsignedInt();
      var first:uint = b.readUnsignedInt();
      var last:uint = b.readUnsignedInt();
      b.position += 8;
      if (size * 4 > palette.length) { palette.length = size * 4; }
      for (var i:int = first; i <= last; i++) {
        var flags:int = b.readUnsignedShort();
        var r:int = b.readUnsignedByte();
        var g:int = b.readUnsignedByte();
        var bl:int = b.readUnsignedByte();
        var a:int = b.readUnsignedByte();
        if ((flags & 1) != 0) { str(b); }
        setColor(i, r, g, bl, a);
      }
    }

    private function readLayer(b:ByteArray):AseLayer {
      var layer:AseLayer = new AseLayer();
      layer.flags = b.readUnsignedShort();
      layer.type = b.readUnsignedShort();
      layer.level = b.readUnsignedShort();
      b.position += 4;
      layer.blend = b.readUnsignedShort();
      layer.opacity = b.readUnsignedByte();
      b.position += 3;
      layer.name = str(b);
      if (layer.type == AseLayer.TILEMAP) { layer.tileset = b.readUnsignedInt(); }
      layers.push(layer);
      return layer;
    }

    private function bytesPerPixel():int {
      return colorDepth == 32 ? 4 : (colorDepth == 16 ? 2 : 1);
    }

    private function readCel(b:ByteArray, frame:AseFrame, end:int):AseCel {
      var cel:AseCel = new AseCel();
      cel.layer = b.readUnsignedShort();
      cel.x = b.readShort();
      cel.y = b.readShort();
      cel.opacity = b.readUnsignedByte();
      cel.type = b.readUnsignedShort();
      cel.zIndex = b.readShort();
      b.position += 5;
      if (cel.layer >= layers.length) { bad("cel of an unknown layer"); }
      if (cel.type == AseCel.LINKED) {
        cel.linkedFrame = b.readUnsignedShort();
      } else if (cel.type == AseCel.RAW) {
        cel.width = b.readUnsignedShort();
        cel.height = b.readUnsignedShort();
        cel.data = new ByteArray();
        if (cel.width * cel.height > 0) { b.readBytes(cel.data, 0, cel.width * cel.height * bytesPerPixel()); }
      } else if (cel.type == AseCel.COMPRESSED) {
        cel.width = b.readUnsignedShort();
        cel.height = b.readUnsignedShort();
        cel.data = inflateRest(b, end);
        if (cel.data.length < cel.width * cel.height * bytesPerPixel()) { bad("cel image is too short"); }
      } else if (cel.type == AseCel.TILEMAP) {
        cel.width = b.readUnsignedShort();
        cel.height = b.readUnsignedShort();
        b.position += 2;
        cel.tileMask = b.readUnsignedInt();
        cel.flipXMask = b.readUnsignedInt();
        cel.flipYMask = b.readUnsignedInt();
        cel.flipDiagonalMask = b.readUnsignedInt();
        b.position += 10;
        cel.data = inflateRest(b, end);
        if (cel.data.length < cel.width * cel.height * 4) { bad("tilemap is too short"); }
      } else {
        bad("cel type " + cel.type);
      }
      frame.cels.push(cel);
      return cel;
    }

    private function inflateRest(b:ByteArray, end:int):ByteArray {
      var packed:ByteArray = new ByteArray();
      if (end > b.position) {
        b.readBytes(packed, 0, end - b.position);
        packed.uncompress();
      }
      packed.position = 0;
      return packed;
    }

    private function readTags(b:ByteArray):void {
      var n:int = b.readUnsignedShort();
      b.position += 8;
      nTagsLast = n;
      tagBase = tags.length;
      for (var i:int = 0; i < n; i++) {
        var tag:AseTag = new AseTag();
        tag.from = b.readUnsignedShort();
        tag.to = b.readUnsignedShort();
        tag.direction = b.readUnsignedByte();
        tag.repeat = b.readUnsignedShort();
        b.position += 6;
        var r:int = b.readUnsignedByte();
        var g:int = b.readUnsignedByte();
        var bl:int = b.readUnsignedByte();
        tag.color = (r << 16) | (g << 8) | bl;
        b.position += 1;
        tag.name = str(b);
        tags.push(tag);
      }
    }

    private function readSlice(b:ByteArray):AseSlice {
      var slice:AseSlice = new AseSlice();
      var n:uint = b.readUnsignedInt();
      var flags:uint = b.readUnsignedInt();
      b.position += 4;
      slice.name = str(b);
      for (var i:int = 0; i < n; i++) {
        var key:AseSliceKey = new AseSliceKey();
        key.frame = b.readUnsignedInt();
        key.x = b.readInt();
        key.y = b.readInt();
        key.width = b.readUnsignedInt();
        key.height = b.readUnsignedInt();
        if ((flags & 1) != 0) {
          key.center = [b.readInt(), b.readInt(), b.readUnsignedInt(), b.readUnsignedInt()];
        }
        if ((flags & 2) != 0) {
          key.pivot = [b.readInt(), b.readInt()];
        }
        slice.keys.push(key);
      }
      slices.push(slice);
      return slice;
    }

    private function readTileset(b:ByteArray, end:int):AseTileset {
      var ts:AseTileset = new AseTileset();
      ts.id = b.readUnsignedInt();
      var flags:uint = b.readUnsignedInt();
      ts.tileCount = b.readUnsignedInt();
      ts.tileWidth = b.readUnsignedShort();
      ts.tileHeight = b.readUnsignedShort();
      ts.baseIndex = b.readShort();
      b.position += 14;
      ts.name = str(b);
      ts.emptyFirst = (flags & 4) != 0;
      if ((flags & 1) != 0) { b.position += 8; }
      if ((flags & 2) != 0) {
        var n:uint = b.readUnsignedInt();
        var packed:ByteArray = new ByteArray();
        if (n > 0) {
          b.readBytes(packed, 0, n);
          packed.uncompress();
        }
        packed.position = 0;
        ts.data = packed;
      }
      tilesets.push(ts);
      return ts;
    }

    private function readUserData(b:ByteArray, owner:*, tagUser:int, end:int):int {
      var flags:uint = b.readUnsignedInt();
      var text:String = "";
      var color:uint = 0;
      if ((flags & 1) != 0) { text = str(b); }
      if ((flags & 2) != 0) {
        var r:int = b.readUnsignedByte();
        var g:int = b.readUnsignedByte();
        var bl:int = b.readUnsignedByte();
        var a:int = b.readUnsignedByte();
        color = (a << 24) | (r << 16) | (g << 8) | bl;
      }
      if (owner == null) {
        if (tagUser < nTagsLast && tagBase + tagUser < tags.length) {
          AseTag(tags[tagBase + tagUser]).userData = text;
        }
        return tagUser + 1;
      }
      owner.userData = text;
      owner.userColor = color;
      return tagUser;
    }

    /** The tag called `name`, or null. */
    public function tag(name:String):AseTag {
      for (var i:int = 0; i < tags.length; i++) {
        if (AseTag(tags[i]).name == name) { return tags[i]; }
      }
      return null;
    }

    /** The layer called `name`, or null. */
    public function layer(name:String):AseLayer {
      for (var i:int = 0; i < layers.length; i++) {
        if (AseLayer(layers[i]).name == name) { return layers[i]; }
      }
      return null;
    }

    /** The index of the layer called `name`, or -1. */
    public function layerIndex(name:String):int {
      for (var i:int = 0; i < layers.length; i++) {
        if (AseLayer(layers[i]).name == name) { return i; }
      }
      return -1;
    }

    /** The slice called `name`, or null. */
    public function slice(name:String):AseSlice {
      for (var i:int = 0; i < slices.length; i++) {
        if (AseSlice(slices[i]).name == name) { return slices[i]; }
      }
      return null;
    }

    /** The tileset with this id, or null. */
    public function tileset(id:int):AseTileset {
      for (var i:int = 0; i < tilesets.length; i++) {
        if (AseTileset(tilesets[i]).id == id) { return tilesets[i]; }
      }
      return null;
    }

    /** Whether the layer and all the groups above it are visible. */
    public function layerVisible(index:int):Boolean {
      var l:AseLayer = layers[index];
      if (!l.visible) { return false; }
      var level:int = l.level;
      for (var i:int = index - 1; i >= 0 && level > 0; i--) {
        var p:AseLayer = layers[i];
        if (p.level < level) {
          if (!p.visible) { return false; }
          level = p.level;
        }
      }
      return true;
    }

    private function layerOpacity(index:int):Number {
      if (!layerOpacityValid) { return 1; }
      var l:AseLayer = layers[index];
      var o:Number = l.opacity / 255;
      var level:int = l.level;
      for (var i:int = index - 1; i >= 0 && level > 0; i--) {
        var p:AseLayer = layers[i];
        if (p.level < level) {
          o = o * p.opacity / 255;
          level = p.level;
        }
      }
      return o;
    }

    /** The frame numbers a tag plays through once, following its direction (ping-pong goes there and back). */
    public function sequence(t:AseTag):Array {
      var out:Array = [];
      var i:int;
      if (t.direction == AseTag.REVERSE || t.direction == AseTag.PING_PONG_REVERSE) {
        for (i = t.to; i >= t.from; i--) { out.push(i); }
        if (t.direction == AseTag.PING_PONG_REVERSE) { for (i = t.from + 1; i < t.to; i++) { out.push(i); } }
      } else {
        for (i = t.from; i <= t.to; i++) { out.push(i); }
        if (t.direction == AseTag.PING_PONG) { for (i = t.to - 1; i > t.from; i--) { out.push(i); } }
      }
      return out;
    }

    /** Total duration of the frames from `from` to `to`, in milliseconds. */
    public function duration(from:int = 0, to:int = -1):int {
      var last:int = to < 0 ? frames.length - 1 : to;
      var sum:int = 0;
      for (var i:int = from; i <= last; i++) { sum += AseFrame(frames[i]).duration; }
      return sum;
    }

    private function resolve(cel:AseCel):AseCel {
      var guard:int = 0;
      while (cel != null && cel.type == AseCel.LINKED && guard < 64) {
        var target:AseFrame = frames[cel.linkedFrame];
        cel = target == null ? null : target.celOf(cel.layer);
        guard += 1;
      }
      return cel;
    }

    private function paletteColor(index:int, layer:AseLayer, dst:int):void {
      if (index * 4 + 4 > palette.length || (index == transparentIndex && !layer.background)) {
        mem_store_i32(dst, 0);
        return;
      }
      mem_copy(dst, palette.pointer + index * 4, 4);
    }

    /** The cel's pixels as RGBA (width x height x 4 bytes); tilemaps are expanded to pixels. */
    public function celPixels(cel:AseCel):ByteArray {
      var src:AseCel = resolve(cel);
      if (src == null) { return null; }
      if (src.rgba != null) { return src.rgba; }
      var layer:AseLayer = layers[src.layer];
      var out:ByteArray = new ByteArray();
      if (src.type == AseCel.TILEMAP) {
        out = tilemapPixels(src, layer);
        src.rgba = out;
        return out;
      }
      var n:int = src.width * src.height;
      out.length = n * 4;
      imageToRgba(src.data, n, layer, out.pointer, 0);
      src.rgba = out;
      return out;
    }

    private function imageToRgba(data:ByteArray, n:int, layer:AseLayer, dst:int, from:int):void {
      var s:int = data.pointer + from * bytesPerPixel();
      var i:int;
      if (colorDepth == 32) {
        mem_copy(dst, s, n * 4);
      } else if (colorDepth == 16) {
        for (i = 0; i < n; i++) {
          var v:int = mem_load_u8(s + i * 2);
          mem_store_u8(dst + i * 4, v);
          mem_store_u8(dst + i * 4 + 1, v);
          mem_store_u8(dst + i * 4 + 2, v);
          mem_store_u8(dst + i * 4 + 3, mem_load_u8(s + i * 2 + 1));
        }
      } else {
        for (i = 0; i < n; i++) { paletteColor(mem_load_u8(s + i), layer, dst + i * 4); }
      }
    }

    private function tilesetPixels(ts:AseTileset):ByteArray {
      if (ts.rgba != null) { return ts.rgba; }
      var n:int = ts.tileCount * ts.tileWidth * ts.tileHeight;
      var out:ByteArray = new ByteArray();
      out.length = n * 4;
      if (ts.data != null) {
        var l:AseLayer = new AseLayer();
        imageToRgba(ts.data, n, l, out.pointer, 0);
      }
      ts.rgba = out;
      return out;
    }

    private function tilemapPixels(cel:AseCel, layer:AseLayer):ByteArray {
      var ts:AseTileset = tileset(layer.tileset);
      var out:ByteArray = new ByteArray();
      if (ts == null) { return out; }
      var tw:int = ts.tileWidth;
      var th:int = ts.tileHeight;
      var w:int = cel.width * tw;
      var h:int = cel.height * th;
      out.length = w * h * 4;
      var tiles:int = tilesetPixels(ts).pointer;
      var map:int = cel.data.pointer;
      for (var ty:int = 0; ty < cel.height; ty++) {
        for (var tx:int = 0; tx < cel.width; tx++) {
          var entry:uint = mem_load_i32(map + (ty * cel.width + tx) * 4);
          var id:int = entry & cel.tileMask;
          if (id <= 0 || id >= ts.tileCount) { continue; }
          var fx:Boolean = (entry & cel.flipXMask) != 0;
          var fy:Boolean = (entry & cel.flipYMask) != 0;
          var fd:Boolean = (entry & cel.flipDiagonalMask) != 0;
          for (var y:int = 0; y < th; y++) {
            for (var x:int = 0; x < tw; x++) {
              var sx:int = fx ? tw - 1 - x : x;
              var sy:int = fy ? th - 1 - y : y;
              if (fd) { var t:int = sx; sx = sy; sy = t; }
              if (sx >= tw || sy >= th) { continue; }
              mem_copy(out.pointer + ((ty * th + y) * w + tx * tw + x) * 4, tiles + ((id * th + sy) * tw + sx) * 4, 4);
            }
          }
        }
      }
      return out;
    }

    /** Width of the pixel image of a cel (tilemap cels are measured in tiles). */
    public function celWidth(cel:AseCel):int {
      var src:AseCel = resolve(cel);
      if (src == null) { return 0; }
      if (src.type != AseCel.TILEMAP) { return src.width; }
      var ts:AseTileset = tileset(AseLayer(layers[src.layer]).tileset);
      return ts == null ? 0 : src.width * ts.tileWidth;
    }

    public function celHeight(cel:AseCel):int {
      var src:AseCel = resolve(cel);
      if (src == null) { return 0; }
      if (src.type != AseCel.TILEMAP) { return src.height; }
      var ts:AseTileset = tileset(AseLayer(layers[src.layer]).tileset);
      return ts == null ? 0 : src.height * ts.tileHeight;
    }

    /**
     * The frame composited to RGBA (straight alpha, width x height x 4 bytes). Hidden layers are skipped
     * unless `includeHidden`; `only` (optional) is called with each layer and decides whether it is drawn.
     */
    public function renderFrame(index:int, includeHidden:Boolean = false, only:Function = null):ByteArray {
      if (index < 0 || index >= frames.length) { throw new RangeError("frame " + index + " does not exist"); }
      var out:ByteArray = new ByteArray();
      out.length = width * height * 4;
      var frame:AseFrame = frames[index];
      var order:Array = [];
      var i:int;
      for (i = 0; i < frame.cels.length; i++) { order.push(frame.cels[i]); }
      order.sort(function(a:AseCel, b:AseCel):Number {
        var ka:int = a.layer + a.zIndex;
        var kb:int = b.layer + b.zIndex;
        return ka != kb ? ka - kb : a.zIndex - b.zIndex;
      });
      for (i = 0; i < order.length; i++) {
        var cel:AseCel = order[i];
        var layer:AseLayer = layers[cel.layer];
        if (layer.isGroup) { continue; }
        if (!includeHidden && !layerVisible(cel.layer)) { continue; }
        if (only != null && !only(layer)) { continue; }
        var src:AseCel = resolve(cel);
        if (src == null) { continue; }
        var pixels:ByteArray = celPixels(src);
        var op:Number = (cel.opacity / 255) * layerOpacity(cel.layer);
        draw(out, pixels, celWidth(src), celHeight(src), cel.x, cel.y, layer.blend, op);
      }
      return out;
    }

    private function draw(dst:ByteArray, img:ByteArray, w:int, h:int, ox:int, oy:int, mode:int, opacity:Number):void {
      var d:int = dst.pointer;
      var s:int = img.pointer;
      for (var y:int = 0; y < h; y++) {
        var dy:int = oy + y;
        if (dy < 0 || dy >= height) { continue; }
        for (var x:int = 0; x < w; x++) {
          var dx:int = ox + x;
          if (dx < 0 || dx >= width) { continue; }
          var p:int = s + (y * w + x) * 4;
          var a:int = mem_load_u8(p + 3);
          if (a == 0) { continue; }
          AseBlend.over(d + (dy * width + dx) * 4, mem_load_u8(p), mem_load_u8(p + 1), mem_load_u8(p + 2), a * opacity, mode);
        }
      }
    }

    /** The frame as a texture. */
    public function texture(index:int, includeHidden:Boolean = false):Texture {
      var pixels:ByteArray = renderFrame(index, includeHidden);
      return new Texture(pixels.pointer, width, height);
    }

    /** All the frames laid out on one image, `columns` frames per row (about square by default). */
    public function sheet(columns:int = 0, padding:int = 0):AseSheet {
      var n:int = frames.length;
      var cols:int = columns > 0 ? columns : Math.ceil(Math.sqrt(n));
      var rows:int = Math.ceil(n / cols);
      var cw:int = width + padding;
      var ch:int = height + padding;
      var sheet:AseSheet = new AseSheet(cols * cw + padding, rows * ch + padding);
      for (var i:int = 0; i < n; i++) {
        var x:int = padding + (i % cols) * cw;
        var y:int = padding + int(i / cols) * ch;
        sheet.put(renderFrame(i), width, height, x, y);
        sheet.rects.push([x, y, width, height]);
      }
      return sheet;
    }
  }
}
