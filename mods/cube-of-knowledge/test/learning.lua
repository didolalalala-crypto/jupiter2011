-- Baştan akıllılar mı, zamanla daha da artıyor mu? Eğitimde hiç görülmemiş dünyalarda ölçer.
-- çalıştır: luajit test/learning.lua [tohum sayısı] [1-5: yalnızca o grup]
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local N = tonumber(arg[1]) or 12
local function world(seed, cfg)
  local m = Mock.new{profile = "full", seed = seed}
  local W, M, CFG
  m.env.CUBE_TEST = function(a, b, c) W, M, CFG = a, b, c end
  m.load("CubeOfKnowledge.lua")
  CFG.WARS, M.learn = false, cfg.learn
  if cfg.brain ~= "evrim" then M.brain = nil end
  m.run(3) m.env.OnActivated() m.run(9)
  if cfg.brain == "boş" then for _, n in ipairs(W.npcs) do for _, w in pairs(n.w) do for i = 1, #w do w[i] = 0 end end end end
  m.env.inputs.num.speed = 20
  local out, last = {}, {}
  for k = 1, 5 do
    m.run(15)
    local s, c = 0, 0
    for _, n in ipairs(W.npcs) do
      if not n.dead and not n.child then s = s + (n.total or 0) - (last[n.id] or 0) c = c + 1 last[n.id] = n.total or 0 end
    end
    out[k] = c > 0 and s / c / 5 or 0          -- kişi başı, simülasyon dakikası başı ödül
  end
  return out
end
local GROUPS = {
  {name = "evrim beyni + öğrenme (mod)", brain = "evrim", learn = true},
  {name = "evrim beyni, öğrenme yok", brain = "evrim", learn = false},
  {name = "eski içgüdü + öğrenme", brain = "içgüdü", learn = true},
  {name = "boş zihin + öğrenme", brain = "boş", learn = true},
  {name = "boş zihin, öğrenme yok", brain = "boş", learn = false},
}
for ci, cfg in ipairs(GROUPS) do if not arg[2] or tonumber(arg[2]) == ci then
  local sum, tot, sq = {0, 0, 0, 0, 0}, 0, 0
  for s = 1, N do
    local r, t = world(s, cfg), 0
    for i = 1, 5 do sum[i] = sum[i] + r[i] / N t = t + r[i] / 5 end
    tot, sq = tot + t, sq + t * t
  end
  local avg = tot / N
  local se = math.sqrt(math.max(0, sq / N - avg * avg) / math.max(1, N - 1))
  print(("%-28s ödül/dk:  0-5dk %.2f | 5-10dk %.2f | 10-15dk %.2f | 15-20dk %.2f | 20-25dk %.2f | ortalama %.2f ± %.2f"):format(cfg.name, sum[1], sum[2], sum[3], sum[4], sum[5], avg, se))
end end
