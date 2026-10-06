const now = () => performance.now();
const report = (name, t0, check) => console.log(`${name}\t${Math.round(now() - t0)}\t${Math.floor(check)}`);

class P { constructor() { this.x = 0; this.y = 0; } step(d) { this.x += d; } }
class V {
  constructor(x, y, z) { this.x = x; this.y = y; this.z = z; }
  add(o) { return new V(this.x + o.x, this.y + o.y, this.z + o.z); }
}
class Particle {
  constructor(a, b) { this.x = a; this.y = b; this.vx = 1; this.vy = 0.5; this.life = 100; }
  update(dt) { this.x += this.vx * dt; this.y += this.vy * dt; this.life--; if (this.life <= 0) this.life = 100; }
}

const N = 3000000;
let t, s;

t = now(); s = 0; for (let i = 0; i < N; i++) { s += i * 2 + 1; } report("int loop", t, s);
t = now(); s = 0; for (let i = 0; i < N; i++) { s += Math.sqrt(i) * 0.5; } report("sqrt", t, s);
const p = new P();
t = now(); for (let i = 0; i < N; i++) { p.step(1); } report("method call", t, p.x);
t = now(); for (let i = 0; i < N; i++) { p.x = p.x + 1; p.y = p.x; } report("field rw", t, p.y);

const a = new Array(1000);
for (let i = 0; i < 1000; i++) a[i] = i;
t = now(); s = 0; for (let i = 0; i < N; i++) { s += a[i % 1000]; } report("array read", t, s);
t = now(); for (let i = 0; i < N; i++) { a[i % 1000] = i; } report("array write", t, a[5]);

let acc = new V(0, 0, 0); const one = new V(1, 1, 1);
t = now(); for (let i = 0; i < 1000000; i++) { acc = acc.add(one); } report("alloc object", t, acc.x);

const fn = (x) => x + 1;
t = now(); s = 0; for (let i = 0; i < N; i++) { s = fn(s); } report("closure call", t, s);

let str = "";
t = now(); for (let i = 0; i < 20000; i++) { str += "a"; } report("string concat", t, str.length);

const ps = [];
for (let i = 0; i < 2000; i++) ps.push(new Particle(i, i * 0.5));
t = now();
for (let f = 0; f < 100; f++) for (let i = 0; i < 2000; i++) ps[i].update(0.016);
s = 0; for (let i = 0; i < 2000; i++) s += ps[i].x;
report("particles", t, s * 1000);

const n = 5000;
const src = new Array(n * 3), dst = new Array(n * 3).fill(0), m = new Array(16);
for (let i = 0; i < n * 3; i++) src[i] = i * 0.01;
for (let i = 0; i < 16; i++) m[i] = (i + 1) * 0.125;
t = now();
for (let f = 0; f < 100; f++) {
  for (let i = 0; i < n; i++) {
    const x = src[i * 3], y = src[i * 3 + 1], z = src[i * 3 + 2];
    dst[i * 3] = m[0] * x + m[4] * y + m[8] * z + m[12];
    dst[i * 3 + 1] = m[1] * x + m[5] * y + m[9] * z + m[13];
    dst[i * 3 + 2] = m[2] * x + m[6] * y + m[10] * z + m[14];
  }
}
s = 0; for (let i = 0; i < n * 3; i++) s += dst[i];
report("transform", t, s);

const cs = [];
for (let i = 0; i < 300; i++) cs.push(new Particle(i, i * 0.5));
let hit = 0;
t = now();
for (let f = 0; f < 20; f++)
  for (let i = 0; i < 300; i++)
    for (let j = i + 1; j < 300; j++) {
      const dx = cs[i].x - cs[j].x, dy = cs[i].y - cs[j].y;
      if (dx * dx + dy * dy < 4) hit++;
    }
report("collision", t, hit);
