-- Stage 2 of the evolution: societies compete, not minds (discoveries + buildings + population + inventions - starvation).
-- Every seed is lived twice in the same world: brain + change and brain - change.
-- luajit tools/train_team.lua <first seed> <last seed> <brain file> > part
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local SIG = 0.3
local brain = {}
for l in io.lines(arg[3]) do
  local a, r = l:match("^(%a+) (.*)")
  brain[a] = {}
  for v in r:gmatch("%S+") do brain[a][#brain[a] + 1] = tonumber(v) end
end
local function gauss() return math.sqrt(-2 * math.log(1 - math.random())) * math.cos(2 * math.pi * math.random()) end
local function live(seed, eps, sign)
  local b = {}
  for a, w in pairs(brain) do b[a] = {} for i = 1, #w do b[a][i] = w[i] + sign * eps[a][i] * SIG end end
  local m = Mock.new{profile = "full", seed = seed, hills = seed % 2 == 0}
  local W, M
  m.env.CUBE_TEST = function(x, y) W, M = x, y end
  m.load("CubeOfKnowledge.lua")
  M.brain = b
  m.run(3) m.env.OnActivated() m.run(7.5)
  m.env.inputs.num.speed = 20
  local f = 0
  for _, t in ipairs({2.5, 5, 9, 16}) do
    while W.t < t * 60 do m.tick() end
    local bl, tc, st, c = 0, 0, 0, 0
    for _, s in ipairs(W.towns) do bl = bl + #s.blds end
    for _ in pairs(W.tech) do tc = tc + 1 end
    for _, l in ipairs(m.log) do if l[2]:find(" died.", 1, true) then st = st + 1 end end
    for _, n in ipairs(W.npcs) do if not n.dead then c = c + 1 end end
    f = f + tc / 18 + bl / 14 + c / 14 + math.min(1, (W.inventions or 0) / (t * 0.8)) - st * 0.3
  end
  return f
end
local names = {}
for a in pairs(brain) do names[#names + 1] = a end
table.sort(names)
local pairs_, fit = {}, 0
for seed = tonumber(arg[1]), tonumber(arg[2]) do
  math.randomseed(seed)
  local eps = {}
  for _, a in ipairs(names) do eps[a] = {} for i = 1, 16 do eps[a][i] = gauss() end end
  local p, q = live(seed, eps, 1), live(seed, eps, -1)
  pairs_[#pairs_ + 1] = {eps, p - q}
  fit = fit + (p + q) / 2
end
print("n " .. #pairs_ .. " " .. fit / #pairs_)
for _, a in ipairs(names) do
  local o = {}
  for i = 1, 16 do local g = 0 for _, p in ipairs(pairs_) do g = g + p[2] * p[1][a][i] end o[i] = ("%.6f"):format(g) end
  print(a .. " " .. table.concat(o, " "))
end
