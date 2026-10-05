package {
  public class Main {
    public function Main() {
      var re:RegExp = /(\d+)-(\d+)/g; var m:Array = re.exec("10-20"); trace(m[1], m[2], re.global, re.lastIndex);
      var j:Object = JSON.parse('{"a":[1,2,{"b":null}],"c":"d"}'); trace(JSON.stringify(j), j.a[2].b);
      var d:Date = new Date(2020, 1, 29, 12, 30); trace(d.getFullYear(), d.getMonth(), d.getDate(), d.getHours(), d.getDay(), d.toString().length > 0);
    }
  }
}
