local clock = os.clock
local floor, sqrt = math.floor, math.sqrt
local function report(name, t0, check)
  print(string.format("%s\t%d\t%d", name, math.floor((clock() - t0) * 1000 + 0.5), floor(check)))
end

local P = {}; P.__index = P
function P.new() return setmetatable({x = 0, y = 0}, P) end
function P:step(d) self.x = self.x + d end

local V = {}; V.__index = V
function V.new(x, y, z) return setmetatable({x = x, y = y, z = z}, V) end
function V:add(o) return V.new(self.x + o.x, self.y + o.y, self.z + o.z) end

local Particle = {}; Particle.__index = Particle
function Particle.new(a, b) return setmetatable({x = a, y = b, vx = 1, vy = 0.5, life = 100}, Particle) end
function Particle:update(dt)
  self.x = self.x + self.vx * dt; self.y = self.y + self.vy * dt
  self.life = self.life - 1
  if self.life <= 0 then self.life = 100 end
end

local N = 3000000
local t, s

t = clock(); s = 0; for i = 0, N - 1 do s = s + (i * 2 + 1) end report("int loop", t, s)
t = clock(); s = 0; for i = 0, N - 1 do s = s + sqrt(i) * 0.5 end report("sqrt", t, s)
local p = P.new()
t = clock(); for i = 0, N - 1 do p:step(1) end report("method call", t, p.x)
t = clock(); for i = 0, N - 1 do p.x = p.x + 1; p.y = p.x end report("field rw", t, p.y)

local a = {}
for i = 0, 999 do a[i] = i end
t = clock(); s = 0; for i = 0, N - 1 do s = s + a[i % 1000] end report("array read", t, s)
t = clock(); for i = 0, N - 1 do a[i % 1000] = i end report("array write", t, a[5])

local acc, one = V.new(0, 0, 0), V.new(1, 1, 1)
t = clock(); for i = 0, 999999 do acc = acc:add(one) end report("alloc object", t, acc.x)

local fn = function(x) return x + 1 end
t = clock(); s = 0; for i = 0, N - 1 do s = fn(s) end report("closure call", t, s)

local str = ""
t = clock(); for i = 0, 19999 do str = str .. "a" end report("string concat", t, #str)

local ps = {}
for i = 0, 1999 do ps[i] = Particle.new(i, i * 0.5) end
t = clock()
for f = 0, 99 do for i = 0, 1999 do ps[i]:update(0.016) end end
s = 0; for i = 0, 1999 do s = s + ps[i].x end
report("particles", t, s * 1000)

local n = 5000
local src, dst, m = {}, {}, {}
for i = 0, n * 3 - 1 do src[i] = i * 0.01; dst[i] = 0 end
for i = 0, 15 do m[i] = (i + 1) * 0.125 end
t = clock()
for f = 0, 99 do
  for i = 0, n - 1 do
    local x, y, z = src[i * 3], src[i * 3 + 1], src[i * 3 + 2]
    dst[i * 3] = m[0] * x + m[4] * y + m[8] * z + m[12]
    dst[i * 3 + 1] = m[1] * x + m[5] * y + m[9] * z + m[13]
    dst[i * 3 + 2] = m[2] * x + m[6] * y + m[10] * z + m[14]
  end
end
s = 0; for i = 0, n * 3 - 1 do s = s + dst[i] end
report("transform", t, s)

local cs = {}
for i = 0, 299 do cs[i] = Particle.new(i, i * 0.5) end
local hit = 0
t = clock()
for f = 0, 19 do
  for i = 0, 299 do
    for j = i + 1, 299 do
      local dx, dy = cs[i].x - cs[j].x, cs[i].y - cs[j].y
      if dx * dx + dy * dy < 4 then hit = hit + 1 end
    end
  end
end
report("collision", t, hit)
