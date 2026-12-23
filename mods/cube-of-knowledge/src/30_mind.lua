---------------------------------------------------------------- zihin
-- Her NPC'nin kendi küçük öğrenen ağı var: 16 girdi x 18 eylem ağırlığı.
-- Eylem bitince ödül hesaplanır, ağırlıklar güncellenir (Q-öğrenme).
-- Uyurken son deneyimlerini tekrar oynatır, sohbette birbirinden öğrenir.
local M = {}
local FEATS = {"bias","hunger","tired","threat","hurt","lonely","lwood","lstone","lfood","lore","lfiber",
  "tool","home","war","curious","project"}
local NF = #FEATS
local ACTS = {"eat","rest","wood","stone","ore","fiber","food","explore","experiment","craft","invent",
  "build","chat","fight","flee","guard","move","idle"}
-- elle yazılmış içgüdü: BEYİN eğitiminin çıkış noktası (tools/train.lua)
local INSTINCT = {
  eat = {bias = -0.6, hunger = 2.6}, rest = {bias = -0.5, tired = 2.0, hurt = 0.8, threat = -1},
  wood = {bias = 0.1, lwood = 0.9}, stone = {bias = 0.05, lstone = 0.9}, ore = {bias = -0.1, lore = 0.8},
  fiber = {bias = -0.05, lfiber = 0.7}, food = {bias = 0.1, lfood = 0.9, hunger = 0.7},
  explore = {bias = 0.15, curious = 0.1}, experiment = {bias = 0.1, curious = 0.7},
  craft = {bias = 0.35, tool = -0.4}, invent = {bias = 0.1}, build = {bias = 0.2, project = 0.9, home = -0.2},
  chat = {bias = 0.05, lonely = 1.1}, fight = {bias = -0.7, war = 1.3, threat = 0.6, hurt = -1.6, tool = 0.4},
  flee = {bias = -0.8, threat = 1.0, hurt = 1.4}, guard = {bias = -0.5, war = 0.6}, move = {bias = -0.3},
  idle = {bias = -0.6},
}
M.LR, M.GAMMA = 0.08, 0.85
M.learn = true
M.brain = BRAIN                      -- küpün verdiği akıl: tools/train.sh ile önceden evrimleşmiş ağırlıklar
M.sigma = 0.06                       -- kişiden kişiye küçük farklar
M.START = 8                          -- bu akılla gelen hazır deneyim; buradan yalnızca artar
M.SKILL = {gather = 0.3, build = 0.3, fight = 0.25, craft = 0.2, speech = 0.5}

function M.new(parentA, parentB)
  local w, cnt = {}, {}
  for _, a in ipairs(ACTS) do
    w[a], cnt[a] = {}, M.START
    for i, f in ipairs(FEATS) do
      local v = M.brain and M.brain[a][i] or INSTINCT[a][f] or 0
      if parentA then v = U.lerp(parentA.w[a][i], (parentB or parentA).w[a][i], rnd()) end
      w[a][i] = v + U.gauss() * M.sigma
    end
  end
  return w, cnt
end
local function trait(a, b) return U.clamp((a and (a + (b or a)) / 2 or 0.5) + U.gauss() * 0.22, 0.05, 0.95) end
function M.traits(p, q)
  p, q = p and p.tr or {}, q and q.tr or (p and p.tr) or {}
  return {brave = trait(p.brave, q.brave), curious = trait(p.curious, q.curious), kind = trait(p.kind, q.kind),
    work = trait(p.work, q.work), lead = trait(p.lead, q.lead)}
end

function M.q(n, a, phi)
  local s, w = 0, n.w[a]
  for i = 1, NF do s = s + w[i] * phi[i] end
  return s
end
function M.update(n, phi, a, target, k)
  local d = U.clamp(target - M.q(n, a, phi), -2.5, 2.5)
  local nn = 0
  for i = 1, NF do nn = nn + phi[i] * phi[i] end
  local g, w = M.LR * (k or 1) * d / nn, n.w[a]
  for i = 1, NF do w[i] = w[i] + g * phi[i] end
  return abs(d)
end
-- eylem bitti: ödülü, harcanan zamanın bedelini düşerek beklet (aynı sürede başka ne kazanırdı?)
function M.reward(n, r)
  local tau = max(1, n.job and n.job.t or 1)
  n.total = (n.total or 0) + r
  n.rr, n.rt = n.rr * 0.97 + r * 0.03, n.rt * 0.97 + tau * 0.03
  n.pend = {n.phi, n.act, U.clamp(r - n.rr / n.rt * tau, -2.5, 3)}
  n.cnt[n.act] = n.cnt[n.act] + 1
end
-- sıradaki eylem seçilince bekleyen deneyimi öğren (SARSA: yalnızca gerçekten yapılabilen eylem sayılır)
function M.absorb(n)
  local p = n.pend
  if not p then return end
  n.pend = nil
  if not M.learn then return end
  p[4], p[5] = n.phi, n.act
  M.update(n, p[1], p[2], p[3] + M.GAMMA * M.q(n, p[5], p[4]))
  n.xp[#n.xp + 1] = p
  if #n.xp > 30 then remove(n.xp, 1) end
end
function M.dream(n)                  -- uykuda tekrar
  if not M.learn or #n.xp == 0 then return end
  local x = U.pick(n.xp)
  M.update(n, x[1], x[2], x[3] + M.GAMMA * M.q(n, x[5], x[4]), 0.5)
end
function M.imitate(n, o, trust)      -- ustadan öğrenme
  local best, gap
  for _, a in ipairs(ACTS) do
    local g = o.cnt[a] - n.cnt[a] * 1.3
    if g > 2 and (not gap or g > gap) then best, gap = a, g end
  end
  if not best then return end
  local k = (0.1 + 0.3 * trust) * (0.7 + 0.6 * o.skill.speech)   -- iyi anlatan iyi öğretir
  for i = 1, NF do n.w[best][i] = U.lerp(n.w[best][i], o.w[best][i], k) end
  return best
end

---- anılar: önemi düşük olan zamanla silinir
function M.remember(n, kind, text, weight, who)
  local mem = n.mem
  mem[#mem + 1] = {k = kind, s = text, w = weight, t = W.t, who = who}
  if #mem > 22 then
    local li, lv
    for i, m in ipairs(mem) do
      local v = m.w / (1 + (W.t - m.t) / 400)
      if not lv or v < lv then li, lv = i, v end
    end
    remove(mem, li)
  end
end
function M.feel(n, id, d)            -- kişilere güven / kin
  n.bond[id] = U.clamp((n.bond[id] or 0) + d, -1, 1)
end
function M.practice(n, sk, d) n.skill[sk] = min(1, n.skill[sk] + d * (1 - n.skill[sk])) end
function M.iq(n)
  local c = 0
  for _, a in ipairs(ACTS) do c = c + min(1, n.cnt[a] / 12) end
  local s = 0
  for _, v in pairs(n.skill) do s = s + v end
  n.iq = max(n.iq or 0, floor(80 + 35 * c / #ACTS + 6 * s + 2.5 * U.count(n.know)))
  return n.iq
end
-- zekâ yalnızca artar: yeni gelen halkın seviyesinden başlar, ölenin bildikleri halka kalır
function M.community(n, town)
  local c = 0
  local sk, cn, kn = {}, {}, {}
  for _, o in ipairs(W.npcs) do
    if o ~= n and not o.dead then
      c = c + 1
      for k, v in pairs(o.skill) do sk[k] = (sk[k] or 0) + v end
      for k, v in pairs(o.cnt) do cn[k] = (cn[k] or 0) + v end
      for t in pairs(o.know) do kn[t] = (kn[t] or 0) + 1 end
    end
  end
  if c == 0 then return end
  for k, v in pairs(sk) do n.skill[k] = max(n.skill[k], v / c) end
  for k, v in pairs(cn) do n.cnt[k] = max(n.cnt[k], math.ceil(v / c)) end
  local list, sum = {}, 0                       -- en yaygın bilgilerden başlayarak ortalama kadar buluş bilir
  for t, v in pairs(kn) do list[#list + 1] = {t, v} sum = sum + v end
  table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  for i = 1, #list do if U.count(n.know) * c < sum then n.know[list[i][1]] = true end end
  for t in pairs(town and town.know or {}) do n.know[t] = true end
end
function M.inherit(d)                -- ölen kişiden geride kalanlara
  for _, o in ipairs(W.npcs) do
    if o ~= d and not o.dead and ((d.home and o.home == d.home) or (o.bond[d.id] or 0) > 0.3) then
      for k, v in pairs(d.skill) do o.skill[k] = max(o.skill[k], U.lerp(o.skill[k], v, 0.6)) end
      for k, v in pairs(d.cnt) do o.cnt[k] = max(o.cnt[k], floor(U.lerp(o.cnt[k], v, 0.6))) end
      for t in pairs(d.know) do o.know[t] = true end
    end
  end
end

---- algı: dünyayı 16 sayıya indirger
local function lack(have, want) return U.clamp(1 - have / want, 0, 1) end
function M.stock(n, k) return (n.inv[k] or 0) + (n.home and n.home.stock[k] or 0) end
function M.sense(n)
  local s = n.home
  local pop = s and s.pop or 1
  local e, d = M.enemy(n, 14)
  local cur = M.untried(n) and 1 or 0
  local war = s and s.nat and W.atWar(s.nat) and 1 or 0
  local need = s and s.project and s.project.mat
  local function l(k, want) return max(lack(M.stock(n, k), want), need == k and 0.9 or 0) end
  return {1, n.hunger, 1 - n.energy, e and U.clamp(1.2 - d / 14, 0, 1) or 0, 1 - n.hp / 100, n.lonely,
    l("wood", 7), l("stone", 7), l("food", 3 + 1.5 * pop), l("ore", n.know.fire and 5 or 1.5), l("fiber", 4),
    n.tools.fight and 1 or 0, s and 1 or 0, war, cur * n.tr.curious * 1.5,
    s and s.project and s.ready and 1 or 0}
end
function M.enemy(n, r)
  local best, bd
  for _, o in ipairs(W.npcs) do
    if o ~= n and not o.dead then
      local d = abs(o.x - n.x)
      if d < r and (not bd or d < bd) and W.hostile(n, o) then best, bd = o, d end
    end
  end
  return best, bd
end

---- bilgi: tarifler kimseye söylenmez, deneyerek bulunur
local RAW = {"wood", "stone", "ore", "fiber", "food"}
local PART = {"fire", "blade", "rope", "gear", "brick", "metal"}
local RECIPES = {
  ["wood+wood"]="fire", ["stone+stone"]="blade", ["blade+wood"]="axe", ["stone+wood"]="hammer",
  ["fiber+fiber"]="rope", ["blade+rope"]="spear", ["rope+wood"]="bow", ["fire+stone"]="brick",
  ["fire+ore"]="metal", ["metal+wood"]="pickaxe", ["blade+metal"]="sword", ["fiber+food"]="seed",
  ["metal+metal"]="gear", ["brick+fire"]="forge", ["brick+brick"]="arch", ["fire+gear"]="cannon",
  ["gear+metal"]="engine", ["fiber+rope"]="flag",
}
-- zor buluşlar ustalık ister: gereken zanaat becerisi
local HARDNESS = {brick = 0.12, metal = 0.18, seed = 0.08, forge = 0.25, pickaxe = 0.28, sword = 0.32, arch = 0.35,
  gear = 0.42, flag = 0.2, cannon = 0.6, engine = 0.66}
local HOW = {}
for k, v in pairs(RECIPES) do local a, b = k:match("(%w+)%+(%w+)") HOW[v] = {a, b} end
local GEAR = {
  axe = {use="gather", p=1.7, c={wood=1, stone=1}},     pickaxe = {use="gather", p=2.4, c={metal=1, wood=1}},
  hammer = {use="build", p=1.8, c={wood=1, stone=1}},   engine = {use="build", p=3.0, c={metal=3}},
  spear = {use="fight", p=1.5, c={stone=1, wood=1, fiber=1}}, bow = {use="fight", p=1.8, c={wood=1, fiber=2}, far=7},
  sword = {use="fight", p=2.5, c={metal=1, stone=1}},   cannon = {use="fight", p=3.6, c={metal=3}, far=9},
}
function M.can(n, x)                 -- malzeme elinde mi / bu parçayı biliyor mu
  if KIND[x] and x ~= "brick" and x ~= "metal" then return M.stock(n, x) >= 1 end
  return n.know[x]
end
function M.untried(n)                -- denenmemiş bir karışım seç
  local c = {}
  local function pool(t) for _, x in ipairs(t) do if M.can(n, x) then c[#c + 1] = x end end end
  pool(RAW) pool(PART)
  if #c == 0 then return nil end
  local off = rnd(#c)
  for i = 1, #c do
    for j = 1, #c do
      local a, b = c[(i + off) % #c + 1], c[j]
      local k = U.pair(a, b)
      if not n.tried[k] and not (n.home and n.home.tried[k]) and not (RECIPES[k] and n.know[RECIPES[k]]) then return a, b, k end
    end
  end
end
function M.spend(n, k, q)
  local i = n.inv[k] or 0
  local u = min(i, q)
  n.inv[k] = i - u
  if q > u and n.home then n.home.stock[k] = n.home.stock[k] - (q - u) end
end
function M.afford(n, c) for k, q in pairs(c) do if M.stock(n, k) < q then return false end end return true end
function M.learnTech(n, t, from)
  if n.know[t] then return false end
  n.know[t] = true
  M.remember(n, "tech", (from and (T.from(from) .. " " .. TECH[t] .. " öğrendim") or (TECH[t] .. " buldum")), 2)
  return true
end

---- alet tasarımı: dört özellikli "gen"; en iyi biçim gizli, dene-yanıl ile yaklaşılır
local IDEAL = {gather = {0.62, 0.35, 0.8, 0.5}, build = {0.4, 0.75, 0.2, 0.7}, fight = {0.8, 0.45, 0.95, 0.3}}
function M.power(base, use, g)
  local d = 0
  for i = 1, 4 do d = d + (g[i] - IDEAL[use][i]) ^ 2 end
  return base * (0.9 + 0.9 * max(0, 1 - d * 1.6))
end
