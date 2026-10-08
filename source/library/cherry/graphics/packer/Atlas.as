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

package cherry.graphics.packer {
  import cherry.math.Rect;
  import cherry.graphics.Texture;
  import cherry.graphics.image.Image;
  import cherry.collections.Dictionary;

  /** One image waiting to be packed into an `Atlas` (internal to it). */
  internal class AtlasEntry {
    public var name:String;
    public var image:Image;
    public var frame:Rect;
    public var item:PackerItem;
  }

  /**
   * Collects images by name, packs them into one texture and hands back, for each, the part of the texture it is in (`source`) and
   * its `frame`. The empty margin of every image is cut off before packing and kept in the frame, so `Batcher.imageEx` still draws
   * an image where the whole one would.
   *
   * <pre>
   * var atlas:Atlas = new Atlas();
   * atlas.add("hero/0", heroFrame0);
   * atlas.add("tiles/3x1", tiles, new Rect(24, 8, 8, 8));
   * atlas.pack();
   * batcher.imageEx(atlas.texture, atlas.source("hero/0"), atlas.frame("hero/0"), x, y);
   * </pre>
   */
  public class Atlas {
    /** Empty pixels kept around every image in the texture, so that sampling never reaches a neighbour. */
    public var padding:int = 1;
    /** Cut the transparent margin off the images. */
    public var trim:Boolean = true;

    private var entries:Array = [];
    private var sources:Dictionary = new Dictionary();
    private var frames:Dictionary = new Dictionary();
    private var packed:Texture;

    /** Adds an image, or the part `region` of it, under a name. Throws an Error for a name used before or after `pack`. */
    public function add(name:String, image:Image, region:Rect = null):void {
      if (packed != null) { throw new Error("the atlas is packed already"); }
      for (var i:int = 0; i < entries.length; i++) {
        if (AtlasEntry(entries[i]).name == name) { throw new Error("the atlas has \"" + name + "\" already"); }
      }
      var e:AtlasEntry = new AtlasEntry();
      e.name = name;
      if (region == null) {
        e.image = image;
      } else {
        e.image = new Image(int(region.width), int(region.height));
        e.image.blit(image, int(region.x), int(region.y), int(region.width), int(region.height), 0, 0);
      }
      entries.push(e);
    }

    /** Packs the images into a texture (nearest sampling unless `smooth`). Throws an Error when they do not fit. */
    public function pack(smooth:Boolean = false):void {
      if (packed != null) { throw new Error("the atlas is packed already"); }
      var packer:Packer = new Packer();
      packer.padding = padding;
      var i:int;
      for (i = 0; i < entries.length; i++) {
        var e:AtlasEntry = entries[i];
        var bounds:Rect = trim ? e.image.opaqueBounds() : new Rect(0, 0, e.image.width, e.image.height);
        e.frame = bounds == null ? new Rect(0, 0, 0, 0) : new Rect(bounds.x, bounds.y, bounds.width, bounds.height);
        if (bounds != null) { e.item = packer.add(int(bounds.width), int(bounds.height), e); }
      }
      if (packer.items.length == 0) { throw new Error("the atlas has nothing to pack"); }
      if (!packer.pack()) { throw new Error("the images do not fit one texture"); }
      var page:Image = new Image(packer.width, packer.height);
      for (i = 0; i < entries.length; i++) {
        var a:AtlasEntry = entries[i];
        if (a.item != null) { page.blit(a.image, int(a.frame.x), int(a.frame.y), a.item.width, a.item.height, a.item.x, a.item.y); }
      }
      packed = new Texture(page.data.pointer, page.width, page.height, smooth);
      page.dispose();
      for (i = 0; i < entries.length; i++) {
        var b:AtlasEntry = entries[i];
        var source:Rect = b.item == null ? new Rect(0, 0, 0, 0) : new Rect(b.item.x, b.item.y, b.item.width, b.item.height);
        var frame:Rect = new Rect(-b.frame.x, -b.frame.y, b.image.width, b.image.height);
        sources.set(b.name, source);
        frames.set(b.name, frame);
        b.item = null;
        b.image = null;
      }
      entries.length = 0;
    }

    /** The texture that holds the images; null before `pack`. */
    public function get texture():Texture { return packed; }

    /** True when there is an image with this name. */
    public function has(name:String):Boolean { return sources.has(name); }

    /** The part of the texture an image is in, or null when there is none with this name. */
    public function source(name:String):Rect { return sources.get(name); }

    /** The untrimmed bounds of an image (see `Batcher.imageEx`), or null when there is none with this name. */
    public function frame(name:String):Rect { return frames.get(name); }

    /** Frees the texture. */
    public function dispose():void {
      if (packed != null) { packed.dispose(); }
      packed = null;
      sources = new Dictionary();
      frames = new Dictionary();
    }
  }
}
