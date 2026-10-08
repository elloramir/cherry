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
  /*
   * The file system natives of the host, and the helpers shared by cherry.fs. Paths are plain strings with
   * "/" as separator. Every native returns -1 on failure; fs_errno() then gives the error number.
   */

  native function fs_errno():int;
  native function fs_strError(code:int, dst:int, cap:int):int;
  native function fs_kind(path:String):int;
  native function fs_size(path:String):Number;
  native function fs_mtime(path:String):Number;
  native function fs_read(path:String, dst:int, cap:int):int;
  native function fs_write(path:String, src:int, n:int, append:int):int;
  native function fs_mkdir(path:String):int;
  native function fs_remove(path:String):int;
  native function fs_rename(a:String, b:String):int;
  native function fs_touch(path:String, ms:Number):int;
  native function fs_list(path:String):int;
  native function fs_listRead(dst:int, cap:int):int;
  native function fs_getCwd(dst:int, cap:int):int;
  native function fs_chdir(path:String):int;
  native function fs_realPath(path:String, dst:int, cap:int):int;
  native function fs_dir(which:int, dst:int, cap:int):int;
  native function fs_open(path:String, mode:int):int;
  native function fs_handleRead(h:int, dst:int, n:int):int;
  native function fs_handleWrite(h:int, src:int, n:int):int;
  native function fs_handleSeek(h:int, pos:Number):int;
  native function fs_handleTell(h:int):Number;
  native function fs_handleSize(h:int):Number;
  native function fs_handleFlush(h:int):int;
  native function fs_handleClose(h:int):int;

  /** The IOError for the failure the host just reported, naming `path`. */
  internal function fsError(path:String):IOError {
    var code:int = fs_errno();
    var buf:int = memAlloc(256);
    var n:int = fs_strError(code, buf, 255);
    var msg:String = n > 0 ? strCopy(buf, n) : "error " + code;
    memFree(buf);
    return new IOError(path + ": " + msg, code);
  }

  /** Text produced by a native that fills a buffer of up to 4096 bytes; null when the native failed. */
  internal function fsString(n:int, buf:int):String {
    var s:String = n < 0 ? null : strCopy(buf, n);
    memFree(buf);
    return s;
  }
}
