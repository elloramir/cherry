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

package cherry.gui {
  import cherry.math.Rect;

  /** A window or a panel of a `GUI`: where it is, how far it is scrolled and what it drew (internal state of the GUI). */
  public class Container {
    public var id:int;
    /** The whole container, with its title bar. */
    public var rect:Rect = new Rect();
    /** The area for controls. */
    public var body:Rect = new Rect();
    /** Size of what the controls take up, for the scroll bars. */
    public var contentWidth:Number;
    public var contentHeight:Number;
    public var scrollX:Number;
    public var scrollY:Number;
    public var zindex:int;
    public var open:Boolean;
    /** True for a window: it has its own commands and its own place in the stacking order. */
    public var root:Boolean;
    public var commands:Array = [];
    /** The title the window was last declared with. */
    public var title:String = "";
    /** The options the window was last declared with. */
    public var options:int;
    /** True while the window is in the dock; `rect` is then given by the dock. */
    public var docked:Boolean;
    /** Where the window was before it was docked, and where it goes back to. */
    public var floating:Rect;
  }
}
