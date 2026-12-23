-- Puts the parts from chips/ together the way the game would and plays with them.
-- run: luajit test/chips.lua   (from inside this folder, after tools/chips.py)
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local fails = 0
local function check(ok, what) if not ok then fails = fails + 1 end print((ok and "  pass  " or "  FAIL  ") .. what) end
local function run(path, env)
  local f
  if setfenv then f = assert(loadfile(path)) setfenv(f, env) else f = assert(loadfile(path, "t", env)) end
  f()
end
local n = 0
while true do local f = io.open("chips/part" .. (n + 1) .. ".lua") if not f then break end f:close() n = n + 1 end
local text = {}
for i = 1, n do
  local env = {outputs = {string = {}}}
  run("chips/part" .. i .. ".lua", env)
  env.OnTick()
  text[i] = env.outputs.string.part
end
local function game(opt)
  opt.profile = opt.profile or "full"
  local m = Mock.new(opt)
  local e = m.env
  if not opt.noload then e.loadstring = loadstring or load end
  e.setmetatable, e.getmetatable = setmetatable, getmetatable
  if not opt.nocoroutine then e.coroutine = coroutine end
  local slow, tick = 0, m.tick
  function m.tick() local t = os.clock() tick() slow = math.max(slow, os.clock() - t) m.slow = slow end
  function m.run(s) for _ = 1, math.floor(s / m.dt) do m.tick() end end
  m.load(opt.file or "chips/main.lua")
  return m
end
local function status(m) return m.env.outputs.string.status or "" end
local function read(p) local f = assert(io.open(p)) local s = f:read("*a") f:close() return s end
local function joined(order, glue)               -- pieces pasted one after the other, as on the phone
  local s = {}
  for _, i in ipairs(order) do s[#s + 1] = read("one_chip/piece" .. i .. ".txt") end
  local p = os.tmpname()
  local f = assert(io.open(p, "w")) f:write(table.concat(s, glue)) f:close()
  return p
end
for _, g in ipairs({{"pasted directly", ""}, {"with an extra line between the pieces", "\n\n"}, {"with a space between the pieces", " "}}) do
  local m = game({file = joined({1, 2, 3, 4}, g[2]), seed = 5})
  m.env.inputs.entity.block = m.make("box", 3, 0.5)
  m.run(10)
  check(status(m):find("interact", 1, true), "ONE chip, " .. g[1] .. ": " .. status(m) .. (" (slowest tick %.0f ms)"):format(m.slow * 1000))
  m.env.OnActivated()
  m.run(12)
  m.env.inputs.num.speed = 20
  m.run(40)
  check(#m.errs == 0 and status(m):find("Towns [1-9]"), status(m) .. tostring(m.errs[1] or ""))
end
check(#read("CubeOfKnowledge_CHIP.txt") < 100000 and read("CubeOfKnowledge_CHIP.txt") == read("one_chip/all.lua"), "the file to paste is shorter than the chip's limit of 100000 characters")
check( read("one_chip/all.lua"):gsub("%s", "") == read(joined({1, 2, 3, 4}, "")):gsub("%s", ""), "one_chip/all.lua is the same and fits into one paste: " .. #read("one_chip/all.lua") .. " characters")
for _, when in ipairs({1.5, 10}) do              -- the player's own NPCs, activated while it still unpacks or later
  local m = game({file = "CubeOfKnowledge_CHIP.txt", seed = 5})
  local mine, x0, far = {}, {}, {}
  for i, k in ipairs({"melon", "corn", "space_robot", "human", "melon", "melon", "corn"}) do mine[i] = m.make(k, -16 + i * 4, 0.95) end
  m.run(when) m.env.OnActivated()
  local t = 0
  while (m.env.outputs.num.population or 0) < 7 and t < 30 do m.tick() t = t + m.dt end
  check(m.env.outputs.num.population == 7, ("one paste, activated after %.1f s: all 7 of the player's NPCs awake %.1f s later"):format(when, t))
  for _, id in ipairs(mine) do x0[id], far[id] = m.ents[id].x, 0 end
  for _ = 1, 20 * 45 do m.tick() for _, id in ipairs(mine) do if m.ents[id] then far[id] = math.max(far[id], math.abs(m.ents[id].x - x0[id])) end end end
  local c = 0
  for _, id in ipairs(mine) do if far[id] > 2 then c = c + 1 end end
  check(c == 7 and #m.errs == 0, "one paste: " .. c .. " of 7 walk around " .. tostring(m.errs[1] or ""))
end
do
  local x = game({file = "CubeOfKnowledge_CHIP.txt", seed = 5, noload = true})
  x.run(10)
  check(status(x):find("no load function", 1, true), "one paste, chip can't load code: " .. status(x))
end
for _, o in ipairs({{1, 3, 2, 4}, {1, 2, 4}, {1, 2, 3, 3, 4}}) do
  local m = game({file = joined(o, ""), seed = 5})
  m.run(12)
  check(status(m):find("wrong order", 1, true), "ONE chip, pieces " .. table.concat(o, ",") .. ": " .. status(m))
end
for _, c in ipairs({{"all functions", {}}, {"no coroutines", {nocoroutine = true}}, {"only confirmed functions", {profile = "min"}}}) do
  local opt = c[2]
  opt.seed = 5
  local m = game(opt)
  m.env.inputs.entity.block = m.make("box", 3, 0.5)
  m.run(1)
  check(status(m):find("waiting for part 1", 1, true), c[1] .. ": says which part is missing")
  for i = 1, n do m.env.inputs.string["p" .. i] = text[i] end
  m.run(8)
  check(status(m):find("interact", 1, true), "unpacked and ready: " .. status(m) .. (" (slowest tick %.0f ms)"):format(m.slow * 1000))
  m.env.OnActivated()
  m.run(12)
  check((m.env.outputs.num.population or 0) >= 6, "the cube works, people awake: " .. tostring(m.env.outputs.num.population))
  m.env.inputs.num.speed = 20
  m.run(60)
  check(#m.errs == 0, "no errors " .. tostring(m.errs[1] or ""))
  check(status(m):find("Towns [1-9]"), status(m))
end
local m = game({noload = true, seed = 6})
for i = 1, n do m.env.inputs.string["p" .. i] = text[i] end
m.run(8)
check(status(m):find("no load function", 1, true), "explains when the chip can't load code: " .. status(m))
m = game({seed = 6})
for i = 1, n do m.env.inputs.string["p" .. i] = text[i] end
m.env.inputs.string.p2 = text[1]
m.run(3)
check(status(m):find("p2 is wired to part 1", 1, true), "notices swapped wires: " .. status(m))
m = game({seed = 6})
for i = 1, n do m.env.inputs.string["p" .. i] = text[i] end
m.env.inputs.string.p3 = text[3]:sub(1, 4000)
m.run(8)
check(status(m):find("ERROR", 1, true), "notices a part that was cut off: " .. status(m):sub(1, 90))
-- the test chip
m = Mock.new({profile = "full"})
m.env.loadstring, m.env.getmetatable = loadstring or load, getmetatable
m.env.inputs.entity.block = m.make("box", 0, 0.5)
m.load("chips/test.lua")
m.run(2)
check((m.env.outputs.string.info or ""):find("load: YES", 1, true), "the test chip reports")
print(m.env.outputs.string.info)
print(fails == 0 and "\nALL PASSED" or "\n" .. fails .. " FAILED")
os.exit(fails == 0 and 0 or 1)
