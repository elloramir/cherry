package {
  import cherry.fs.FS;
  import cherry.fs.File;
  import cherry.fs.FileMode;
  import cherry.fs.FileStream;
  import cherry.fs.Path;

  public class Main {
    private function check(name:String, got:*, want:*):void {
      if (got != want) { throw new Error(name + ": got " + got + ", want " + want); }
    }

    private function paths():void {
      check("join", Path.join("a", "b/", "../c", "d.txt"), "a/c/d.txt");
      check("join root", Path.join("/", "x"), "/x");
      check("join empty", Path.join(), ".");
      check("normalize", Path.normalize("/a/./b//c/../d/"), "/a/b/d");
      check("normalize up", Path.normalize("../../a/.."), "../..");
      check("dirname", Path.dirname("a/b/c.txt"), "a/b");
      check("dirname bare", Path.dirname("c.txt"), ".");
      check("dirname root", Path.dirname("/a"), "/");
      check("basename", Path.basename("a/b/c.txt"), "c.txt");
      check("basename suffix", Path.basename("a/b/c.txt", ".txt"), "c");
      check("extension", Path.extension("a/b/c.tar.gz"), "gz");
      check("extension none", Path.extension("a/b/Makefile"), "");
      check("extension dotfile", Path.extension("a/.bashrc"), "");
      check("stem", Path.stem("a/b/c.tar.gz"), "c.tar");
      check("withExtension", Path.withExtension("a/b/c.txt", "md"), "a/b/c.md");
      check("withExtension bare", Path.withExtension("c.txt", "md"), "c.md");
      check("relative", Path.relative("/a/b", "/a/c/d"), "../c/d");
      check("relative same", Path.relative("/a", "/a"), ".");
      check("absolute", Path.isAbsolute("/a"), true);
      check("relative path", Path.isAbsolute("a/b"), false);
      check("split", Path.split("/a//b/").join(","), "a,b");
    }

    public function Main() {
      paths();

      var root:String = FS.tempPath("cherry-fs-test");
      check("missing", FS.exists(root), false);
      FS.mkdir(Path.join(root, "a/b/c"));
      check("mkdir parents", FS.isDirectory(Path.join(root, "a/b/c")), true);
      FS.mkdir(Path.join(root, "a/b/c"));

      var f:String = Path.join(root, "a/hello.txt");
      FS.writeText(f, "héllo\nworld\r\nlast");
      check("size", FS.size(f), 18);
      check("isFile", FS.isFile(f), true);
      check("readText", FS.readText(f), "héllo\nworld\r\nlast");
      check("readLines", FS.readLines(f).join("|"), "héllo|world|last");
      FS.appendText(f, "!");
      check("append", FS.readText(f), "héllo\nworld\r\nlast!");

      var bin:ByteArray = new ByteArray();
      for (var i:int = 0; i < 1000; i++) { bin.writeByte(i * 7); }
      var g:String = Path.join(root, "a/b/data.bin");
      FS.writeBytes(g, bin);
      var back:ByteArray = FS.readBytes(g);
      check("bin length", back.length, 1000);
      check("bin content", back[999], (999 * 7) & 255);
      check("bin start", back.position, 0);

      FS.copy(g, Path.join(root, "copy.bin"));
      check("copy", FS.size(Path.join(root, "copy.bin")), 1000);
      try { FS.copy(g, Path.join(root, "copy.bin"), false); trace("overwrote"); } catch (e:IOError) { check("copy refuse", e.errorID, 17); }
      FS.rename(Path.join(root, "copy.bin"), Path.join(root, "moved.bin"));
      check("rename", FS.exists(Path.join(root, "copy.bin")) || !FS.exists(Path.join(root, "moved.bin")), false);

      check("list", FS.list(root).join(","), "a,moved.bin");
      var all:Array = FS.find(root, function(p:String, dir:Boolean):Boolean { return !dir; });
      check("find files", all.length, 3);
      var onlyTxt:Array = FS.find(root, function(p:String, dir:Boolean):Boolean { return Path.extension(p) == "txt"; });
      check("find filter", onlyTxt.length, 1);
      check("find shallow", FS.find(root, null, false).length, 2);

      var file:File = new File(root).resolvePath("a/hello.txt");
      check("file name", file.name, "hello.txt");
      check("file ext", file.extension, "txt");
      check("file parent", file.parent.name, "a");
      check("file exists", file.exists, true);
      check("file size", file.size, 19);
      check("file date", file.modificationDate != null, true);
      check("listing", new File(root).getDirectoryListing().length, 2);
      check("missing date", new File(root).resolvePath("nope").modificationDate, null);

      var s:FileStream = new FileStream();
      var sp:String = Path.join(root, "stream.bin");
      s.open(sp, FileMode.WRITE);
      s.endian = "littleEndian";
      s.writeInt(0x01020304);
      s.writeUTF("fs");
      s.writeDouble(2.5);
      s.writeBytes(bin, 0, 4);
      s.close();
      check("stream size", FS.size(sp), 4 + 2 + 2 + 8 + 4);
      s.open(sp, FileMode.READ);
      s.endian = "littleEndian";
      check("stream int", s.readInt(), 0x01020304);
      check("stream utf", s.readUTF(), "fs");
      check("stream double", s.readDouble(), 2.5);
      check("stream available", s.bytesAvailable, 4);
      s.position = 0;
      check("stream seek", s.readUnsignedByte(), 4);
      s.position = s.length;
      try { s.readByte(); trace("no eof"); } catch (e:EOFError) { check("stream eof", e.errorID, 2030); }
      s.close();
      s.open(sp, FileMode.APPEND);
      s.writeUTFBytes("end");
      s.close();
      check("stream append", FS.size(sp), 23);
      s.open(sp, FileMode.UPDATE);
      s.position = 0;
      s.endian = "littleEndian";
      s.writeInt(7);
      s.close();
      s.open(sp, FileMode.READ);
      s.endian = "littleEndian";
      check("stream update", s.readInt(), 7);
      s.close();

      try { FS.readText(Path.join(root, "missing.txt")); trace("read a missing file"); } catch (e:IOError) { check("missing error", e.message.indexOf("No such file") >= 0, true); }
      try { FS.remove(Path.join(root, "a")); trace("removed a full directory"); } catch (e:IOError) { check("remove full", e.errorID > 0, true); }
      try { s.readByte(); trace("read a closed stream"); } catch (e:IOError) { check("closed", e.errorID, 2029); }

      var before:String = FS.cwd();
      FS.chdir(root);
      check("chdir", FS.absolute(".") == FS.absolute(root), true);
      FS.chdir(before);
      check("home", FS.home().length > 0, true);
      check("temp", FS.isDirectory(FS.temp()), true);
      check("exe dir", FS.isDirectory(FS.executableDir()), true);

      FS.removeAll(root);
      check("removeAll", FS.exists(root), false);
      trace("fs ok");
    }
  }
}
