-- Evolves the starting brain (evolution strategy). Slightly different minds live in the same world;
-- what sets apart those who earn more than their neighbors counts as the "good direction".
-- luajit tools/train.lua <first seed> <last seed> <brain file> > part
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local SIG = 0.45
local brain = {}
for l in io.lines(arg[3]) do
  local a, r = l:match("^(%a+) (.*)")
  brain[a] = {}
  for v in r:gmatch("%S+") do brain[a][#brain[a] + 1] = tonumber(v) end
end
local grad, n, fit = {}, 0, 0
for a, w in pairs(brain) do grad[a] = {} for i = 1, #w do grad[a][i] = 0 end end
for seed = tonumber(arg[1]), tonumber(arg[2]) do
  local m = Mock.new{profile = "full", seed = seed, hills = seed % 2 == 0}
  local W, M
  m.env.CUBE_TEST = function(a, b) W, M = a, b end
  m.load("CubeOfKnowledge.lua")
  M.brain, M.sigma, M.learn = brain, SIG, false
  m.run(3) m.env.OnActivated() m.run(7.5)
  local pop = {}
  for _, c in ipairs(W.npcs) do
    local e = {}
    for a, w in pairs(c.w) do e[a] = {} for i = 1, #w do e[a][i] = w[i] - brain[a][i] end end
    pop[#pop + 1] = {c = c, e = e}
  end
  m.env.inputs.num.speed = 20
  m.run(seed % 3 == 0 and 45 or 24)               -- 8 or 15 simulated minutes
  local mean, var = 0, 0
  for _, p in ipairs(pop) do p.f = (p.c.total or 0) / (W.t / 60) mean = mean + p.f / #pop end
  for _, p in ipairs(pop) do var = var + (p.f - mean) ^ 2 / #pop end
  local sd = math.sqrt(var) + 1e-6
  for _, p in ipairs(pop) do
    local z = (p.f - mean) / sd
    for a, g in pairs(grad) do for i = 1, #g do g[i] = g[i] + z * p.e[a][i] end end
    n = n + 1
  end
  fit = fit + mean
end
print("n " .. n .. " " .. fit / (tonumber(arg[2]) - tonumber(arg[1]) + 1))
for a, g in pairs(grad) do
  local o = {}
  for i = 1, #g do o[i] = ("%.6f"):format(g[i]) end
  print(a .. " " .. table.concat(o, " "))
end
