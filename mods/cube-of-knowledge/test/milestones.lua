-- Compares starting brains by what they achieve: discoveries, buildings, population, starvation.
-- run: luajit test/milestones.lua [brain file|instinct|blank] [first seed] [last seed] [nolearn]
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local which, a, b = arg[1] or "src/25_brain.lua", tonumber(arg[2] or 1), tonumber(arg[3] or 20)
local brain
if which:find("%.lua$") then local f = io.open(which) local s = f:read("*a") f:close() brain = assert(loadstring(s .. "\nreturn BRAIN"))() end
local at = {3, 6, 10, 20, 35}
local R = {}
for i = 1, #at do R[i] = {tech = 0, blds = 0, pop = 0, starve = 0, nat = 0, iq = 0, inv = 0} end
for seed = a, b do
  local m = Mock.new{profile = "full", seed = seed}
  local W, M
  m.env.CUBE_TEST = function(x, y) W, M = x, y end
  m.load("CubeOfKnowledge.lua")
  M.brain = brain
  if arg[4] == "nolearn" then M.learn = false end
  m.run(3) m.env.OnActivated() m.run(7.5)
  if which == "blank" then for _, n in ipairs(W.npcs) do for _, w in pairs(n.w) do for i = 1, #w do w[i] = 0 end end end end
  m.env.inputs.num.speed = 10
  for i, t in ipairs(at) do
    while W.t < t * 60 do m.tick() end
    local r, k = R[i], b - a + 1
    local bl, tc, st, iq, c = 0, 0, 0, 0, 0
    for _, s in ipairs(W.towns) do bl = bl + #s.blds end
    for _ in pairs(W.tech) do tc = tc + 1 end
    for _, l in ipairs(m.log) do if l[2]:find(" died.", 1, true) then st = st + 1 end end
    for _, n in ipairs(W.npcs) do if not n.dead then c = c + 1 iq = iq + M.iq(n) end end
    r.tech, r.blds, r.pop, r.starve = r.tech + tc / k, r.blds + bl / k, r.pop + c / k, r.starve + st / k
    r.inv = r.inv + (W.inventions or 0) / k
    r.nat, r.iq = r.nat + #W.nations / k, r.iq + iq / math.max(1, c) / k
  end
end
for i, t in ipairs(at) do local r = R[i]
  print(("%-24s min %2d: discoveries %4.1f | buildings %4.1f | inventions %4.1f | population %4.1f | starved %.2f | countries %.1f | IQ %3.0f"):format(which:match("[^/]*$") .. (arg[4] and " " .. arg[4] or ""), t, r.tech, r.blds, r.inv, r.pop, r.starve, r.nat, r.iq))
end
