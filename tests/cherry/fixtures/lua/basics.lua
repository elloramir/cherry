print(1 + 2, 7 / 2, 7 // 2, -7 // 2, 7 % 3, -7 % 3, 2 ^ 10, 10 - 3 * 2)
print("a" .. "b" .. 1 .. 2, #"hello", "10" + 5, 3 == 3.0, "a" < "b")
print(1 < 2, 1 >= 2, not nil, nil == false, 0 and "zero is true")
print(5 & 3, 5 | 3, 5 ~ 3, ~0, 1 << 4, 256 >> 4)
print(0.1 + 0.2, 1e15, 1e100, 100 / 3, 2^53, -0.0, 1/0, -1/0)
print(type(nil), type(true), type(1), type("x"), type({}), type(print))
print(tostring(nil), tostring(12), tonumber("0x10"), tonumber("  5  "), tonumber("z", 36), tonumber("abc"), tonumber("1e2"))

local function fib(n) if n < 2 then return n end return fib(n - 1) + fib(n - 2) end
print(fib(20))

local function counter()
  local n = 0
  return function() n = n + 1 return n end
end
local c1, c2 = counter(), counter()
print(c1(), c1(), c1(), c2())

local fns = {}
for i = 1, 3 do fns[i] = function() return i end end
print(fns[1](), fns[2](), fns[3]())

local function va(...)
  local a, b = ...
  return select('#', ...), a, b, ...
end
print(va(1, 2, 3))
print((va(1, 2, 3)))
print(select(-1, 'a', 'b', 'c'), select(2, 'a', 'b', 'c'))

local t = {10, 20, 30, x = 1, y = 2, [100] = 'h'}
print(#t, t[1], t.x, t[100], t.z)
t[#t + 1] = 40
print(#t, table.concat(t, ","))
table.insert(t, 1, 5)
table.insert(t, 99)
print(table.concat(t, ","), table.remove(t), table.remove(t, 1), table.concat(t, ","))
print(table.unpack({1, 2, 3}))
local keys = {}
for k, v in pairs({a = 1, b = 2, c = 3}) do keys[#keys + 1] = k .. "=" .. v end
table.sort(keys)
print(table.concat(keys, " "))
for i, v in ipairs({"x", "y", nil, "z"}) do io = (io or "") .. i .. v end
print(io)
local s = {5, 2, 8, 1, 9, 3}
table.sort(s, function(a, b) return a > b end)
print(table.concat(s, " "))

local i = 0
while true do i = i + 1 if i > 5 then break end end
repeat local z = i i = i - 1 until z < 3
print(i)
for j = 10, 1, -3 do io = io .. j .. ";" end
print(io)

local Animal = {}
Animal.__index = Animal
function Animal.new(name) return setmetatable({name = name}, Animal) end
function Animal:speak() return self.name .. " makes a sound" end
local Dog = setmetatable({}, {__index = Animal})
Dog.__index = Dog
function Dog.new(name) local d = Animal.new(name) return setmetatable(d, Dog) end
function Dog:speak() return self.name .. " barks" end
print(Animal.new("cat"):speak(), Dog.new("rex"):speak())

local V = {}
V.__index = V
V.__add = function(a, b) return setmetatable({x = a.x + b.x}, V) end
V.__eq = function(a, b) return a.x == b.x end
V.__lt = function(a, b) return a.x < b.x end
V.__le = function(a, b) return a.x <= b.x end
V.__tostring = function(a) return "V(" .. a.x .. ")" end
V.__len = function(a) return a.x end
V.__call = function(self, y) return self.x + y end
V.__concat = function(a, b) return tostring(a) .. "|" .. tostring(b) end
V.__unm = function(a) return setmetatable({x = -a.x}, V) end
local v1, v2 = setmetatable({x = 1}, V), setmetatable({x = 2}, V)
print(tostring(v1 + v2), v1 == v2, v1 < v2, v1 <= v2, #v2, v1(10), v1 .. v2, tostring(-v1))

local proxy = setmetatable({}, {__index = function(t, k) return k .. "!" end, __newindex = function(t, k, v) rawset(t, k, v * 2) end})
proxy.a = 21
print(proxy.a, proxy.b)

print(pcall(function() error("boom") end))
print(type(select(2, pcall(function() error({code = 7}) end))))
print(select(2, pcall(function() error({code = 7}) end)).code)
print(pcall(function() error("lvl0", 0) end))
print(pcall(function() local x = nil; return x.y end))
print(pcall(function() return undefinedfn() end))
print(pcall(function() return 1 + {} end))
print(pcall(function() return "a" < 1 end))
print(pcall(function() return #5 end))
print(pcall(error))
print(xpcall(function() error("E") end, function(m) return "handled: " .. m end))
print(select('#', pcall(function() return 1, 2, 3 end)))
local ok, e = pcall(function() assert(false, "assert msg") end)
print(ok, e)
print(pcall(function() assert(nil) end))
print(pcall(function() local function r() return r() + 1 end return r() end))

print(load("return 1 + 1")())
print(load("syntax error here"))
local env = load("x = 5; return x")
print(env(), x)
print(rawequal(t, t), rawlen({1, 2}), rawget(t, 1), next({}), next({7}))
print(getmetatable("abc").__index == string, ("x"):rep(3), ("%d items"):format(3))
print(math.floor(3.7), math.ceil(3.2), math.max(1, 5, 3), math.min(4, 2), math.abs(-3), math.sqrt(16), math.huge, math.pi)
print(math.fmod(7, 3), math.modf(3.5), math.tointeger(3.0), math.type(1), math.type(1.5), math.type("x"))
