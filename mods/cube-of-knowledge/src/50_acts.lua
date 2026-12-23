---------------------------------------------------------------- damage and death
local F = {}
function F.die(n, by)
  if n.dead then return end
  n.dead, n.goal, n.hp = true, nil, 0
  n.deadT = A.now
  M.inherit(n)
  B.tint(n, {0.35, 0.35, 0.38})
  if A.has("hp") then A.e(n.hpOf, "sethp", 0) end
  A.e(n.hpOf, "kill")
  B.release(n)
  VH.drop(n, true)
  n.fly = nil
  local why = by and (" (killed by " .. by.name .. ")") or ""
  W.tell(n.name .. " died" .. why .. ".")
  if n.home then n.home.pop = n.home.pop - 1 end
  for _, o in ipairs(W.npcs) do
    if not o.dead and o ~= n then
      local b = o.bond[n.id] or 0
      if b > 0.3 or (o.home and o.home == n.home) then
        M.remember(o, "loss", "we lost " .. n.name, 3 + b * 2, n.name)
        if by then M.feel(o, by.id, -0.5) end
      end
    end
  end
end
function F.capture(n, m)                        -- the defeated are sometimes captured and settle into a new home
  W.tell(m.name .. " was captured and taken to " .. n.home.name .. ".")
  M.remember(m, "captive", "I was taken captive to " .. n.home.name, 4, n.name)
  m.hp, m.order, m.trek, m.job, m.goal = 45, nil, nil, nil, nil
  if m.nh then A.e(m.hpOf, "sethp", m.nh * 0.45) m.nhLast = m.nh * 0.45 end
  S.join(m, n.home)
  m.trek = {x = n.home.x}
end
function F.hit(n, m, dmg)
  local v, o = VH.near(n), VH.near(m)
  if v and v.force then dmg = dmg * v.force end
  if o and o.armor then dmg = dmg * (1 - o.armor) end
  m.hp = m.hp - dmg
  m.hitT, m.enemyId = W.t, n.id
  M.feel(m, n.id, -0.25)
  if A.has("hp") and m.nh then
    local h = A.e(m.hpOf, "hp")
    if type(h) == "number" then
      local v = max(m.nh * 0.05, h - m.nh * dmg / 100)
      A.e(m.hpOf, "sethp", v)
      m.nhLast = v
    end
  end
  if W.speed <= 3 then B.push(m, U.sign(m.x - n.x) * 2.2, 1.8) end
  if not m.grT or W.t - m.grT > 30 then m.grT = W.t M.remember(m, "grudge", n.name .. " attacked me", 3.5, n.name) end
  if m.hp <= 0 then
    local a, b = n.home and n.home.nat, m.home and m.home.nat
    local r = a and b and a ~= b and W.relOf(a, b)
    local war = r and r.st == "war"
    if war then r.k[a.id] = (r.k[a.id] or 0) + 1 end
    if war and rnd() < 0.65 then F.capture(n, m) else F.die(m, n) end
    return true
  end
end

---------------------------------------------------------------- conversation
local C = {}
local function dirName(n, x) return x < n.x and "left" or "right" end
function C.exchange(n, o)
  local tr = (n.bond[o.id] or 0)
  local trust = U.clamp(0.4 + (o.bond[n.id] or 0) * 0.6, 0.05, 1)
  local got = 0
  local opts = {}
  local function add(w, f) opts[#opts + 1] = {w * (0.5 + rnd()), f} end
  local function two(k, v) W.say(n, k, v, true) W.lastSay = A.now o.reply = {k = k .. "2", v = {o = n.name, e = v and v.e}, t = A.now + 0.8, to = n.name} end
  if not n.met[o.id] then add(2.2, function() n.met[o.id], o.met[n.id] = true, true two("hello", {o = o.name}) end) end
  -- tells about a resource it knows
  for id, v in pairs(n.sites) do
    local nd = W.node(id)
    if nd and not o.sites[id] then
      add(1.4, function() o.sites[id] = v * trust got = got + 0.4
        two("site", {d = dirName(n, nd.x), k = K.name(nd.kind, nd.var), m = floor(abs(nd.x - n.x) + 0.5)}) end)
      break
    end
  end
  -- teaches a discovery
  for t in pairs(n.know) do
    if not o.know[t] and rnd() < 0.7 then
      add(1.9, function() M.learnTech(o, t, n.name) got = got + 0.8
        local h = HOW[t] two("tech", {t = TECH[t], a = PARTNAME[h[1]] or KIND[h[1]], b = PARTNAME[h[2]] or KIND[h[2]]}) end)
      break
    end
  end
  for k in pairs(n.tried) do o.tried[k] = true end
  for sk, v in pairs(n.skill) do
    if v > o.skill[sk] + 0.12 and sk ~= "speech" then
      add(1.2, function() M.practice(o, sk, 0.12 * trust) got = got + 0.4 two("skill", {w = WORK[sk]}) end) break
    end
  end
  local war, foe = n.home and n.home.nat and W.atWar(n.home.nat)
  if war then foe = war.a == n.home.nat and war.b or war.a add(1.5, function() two("war", {c = foe.name}) end)
  elseif n.home and n.home.nat and #W.nations > 1 then
    local c = W.nations[1] == n.home.nat and W.nations[2] or W.nations[1]
    add(0.7, function() two("peace", {c = c.name}) end)
  end
  for id, b in pairs(n.bond) do
    local e = W.byId(id)
    if e and e ~= o and abs(b) > 0.45 then
      add(0.9, function() M.feel(o, id, b * 0.2 * trust) two(b < 0 and "grudge" or "friend", {e = e.name}) end) break
    end
  end
  if n.hunger > 0.6 then add(1.3, function() two("hungry") end) end
  if n.home and n.home.project then add(1.0, function() two("plan", {b = BUILD[n.home.project.bp]}) end) end
  if n.brag then add(1.8, function() local i, k = n.brag, n.bragKey n.brag, n.bragKey = nil, nil two(k or "invent", {i = i}) end) end
  if n.ride and rnd() < 0.4 then add(0.8, function() two("ride", {i = n.ride.name}) end) end
  if W.tallest and rnd() < 0.3 then add(0.8, function() two("tower", {i = W.tallest.name}) end) end
  if not n.child then add(0.6, function() two("cube") end) end
  add(0.3, function() two("era", {z = ERAS[W.era()]}) end)
  if n.handT and W.t > 0 and n.god < 0.2 then add(0.7, function() two("hand") end) end
  if #n.mem > 0 then
    local m = U.pick(n.mem)
    if m.k == "born" or m.k == "voice" then add(0, function() two("era", {z = ERAS[W.era()]}) end)
    elseif m.k == "loss" and m.who then add(1.1, function() two("sad", {e = m.who}) end)
    else add(0.8, function() two("past", {x = floor(m.t / 120) + 1, y = m.s}) end) end
  end
  table.sort(opts, function(a, b) return a[1] > b[1] end)
  opts[1][2]()
  if n.skill.speech > 0.7 and opts[2] and opts[2][1] > 0.6 then opts[2][2]() end   -- the more they talk, the more they have to say
  M.imitate(o, n, trust) M.imitate(n, o, U.clamp(0.4 + tr * 0.6, 0.05, 1))
  local warm = 0.05 + 0.08 * (n.tr.kind + o.tr.kind) / 2
  M.feel(n, o.id, warm) M.feel(o, n.id, warm + got * 0.08)
  n.lonely, o.lonely = max(0, n.lonely - 0.5), max(0, o.lonely - 0.4)
  M.practice(o, "speech", 0.02)
  return got
end
function W.byId(id) for _, n in ipairs(W.npcs) do if n.id == id and not n.dead then return n end end end

---------------------------------------------------------------- actions
-- start: is it possible?  tick: nil while running, the reward when done
local X = {}
local function room(n) local v = VH.near(n) return 5 + (v and v.load or 0) - ((n.inv.wood or 0) + (n.inv.stone or 0) + (n.inv.ore or 0) + (n.inv.fiber or 0) + (n.inv.food or 0)) end
function X.store(n)
  local s = n.home
  if not s then return end
  for k, v in pairs(n.inv) do
    local keep = k == "food" and 1 or 0
    if v > keep then s.stock[k] = min(60, s.stock[k] + v - keep) n.inv[k] = keep K.move(n, s, k, v - keep) end
  end
  for t in pairs(n.know) do s.know[t] = true end
  for t in pairs(s.know) do if not n.know[t] and rnd() < 0.35 then M.learnTech(n, t, s.name) break end end
  for k in pairs(n.tried) do s.tried[k] = true end
  for id, v in pairs(s.sites or {}) do if not n.sites[id] then n.sites[id] = v * 0.8 end end
  s.sites = s.sites or {}
  for id, v in pairs(n.sites) do s.sites[id] = max(s.sites[id] or 0, v) end
  S.ready(s)
end
local function gather(kind)
  return {
    start = function(n, j)
      if room(n) <= 0 and not n.home then return false end
      local best, bv
      for id, v in pairs(n.sites) do
        local nd = W.node(id)
        if not nd then n.sites[id] = nil
        elseif nd.kind == kind then
          local q = v - abs(nd.x - n.x) * 0.09          -- expected yield minus distance
          if not bv or q > bv then best, bv = nd, q end
        end
      end
      if not best then
        if kind == "food" and n.hunger > 0.4 then j.look = true j.dir = rnd() < 0.5 and -1 or 1 return end  -- hungry: go searching
        return false
      end
      j.nd, j.need = best, M.sense(n)
      j.val = 0.12 + 0.3 * j.need[kind == "wood" and 7 or kind == "stone" and 8 or kind == "food" and 9 or kind == "ore" and 10 or 11]
      j.got = 0
      if room(n) <= 0 then j.back = true end
    end,
    tick = function(n, j, dt)
      if j.look then
        for id in pairs(n.sites) do local nd = W.node(id) if nd and nd.kind == kind then return 0.6 end end
        if B.walk(n, W.cx + j.dir * CFG.WORLD_R, 2) then j.dir = -j.dir end
        return
      end
      if j.back then
        if not n.home or B.walk(n, n.home.x + (n.id % 5 - 2) * 0.6, 1) then X.store(n) return j.got * j.val - 0.05 end
        return
      end
      local nd = j.nd
      if not B.walk(n, nd.x + (n.id % 3 - 1) * 0.5, 0.6) then return end
      local tl = n.tools.gather
      if tl then B.hold(n, tl) end
      j.w = (j.w or 0) + dt * (0.5 + n.skill.gather) * (tl and tl.p or 1) / 1.6 * GD.boost(n.home, "gather")
      n.swing = max(n.swing or 0, (j.w % 1) > 0.7 and 1 or 0)
      while j.w >= 1 do
        j.w = j.w - 1
        local q = min(1, floor(nd.amt))
        if q <= 0 or room(n) <= 0 then
          n.sites[nd.id] = U.lerp(n.sites[nd.id] or 2, j.got, 0.5)   -- learn how good this place is
          if nd.loose and nd.amt <= 0 then A.destroy(nd.ent) end
          if j.got == 0 then return -0.35 end
          M.practice(n, "gather", 0.05)
          j.back = true
          return
        end
        nd.amt = nd.amt - q
        n.inv[kind] = (n.inv[kind] or 0) + q
        K.add(n, kind, nd.var or K.land(nd.x)[kind], q)
        FX.chips(n.x + n.dir * 0.8, n.y + 0.2, K.color(kind, nd.var), n.dir)
        j.got = j.got + q
      end
    end,
  }
end
for _, k in ipairs(RAW) do X[k] = gather(k) end

X.eat = {
  start = function(n, j) if n.hunger < 0.25 or M.stock(n, "food") < 1 then return false end j.home = (n.inv.food or 0) < 1 end,
  tick = function(n, j, dt)
    if j.home and not B.walk(n, n.home.x, 1.2) then return end
    j.w = (j.w or 0) + dt
    if j.w < 1.2 then return end
    if M.stock(n, "food") < 1 then return -0.3 end
    local h = n.hunger
    while n.hunger > 0.15 and M.stock(n, "food") >= 1 do M.spend(n, "food", 1) n.hunger = max(0, n.hunger - (n.know.cooking and 0.6 or 0.4)) end
    return (h - n.hunger) * 2
  end,
}
X.rest = {
  start = function(n) if n.energy > 0.75 and n.hp > 80 then return false end end,
  tick = function(n, j, dt)
    if n.home and not B.walk(n, n.home.x + (n.id % 7 - 3) * 0.9, 1) then return end
    j.e0 = j.e0 or n.energy
    j.w = (j.w or 0) + dt
    local bed = n.home and S.sum(n.home, "house") > 0
    n.energy = min(1, n.energy + dt * (bed and 0.09 or 0.055))
    j.d = (j.d or 0) + dt
    if j.d > 0.8 then j.d = 0 M.dream(n) end
    if n.energy >= 1 or j.w > 18 or (n.hitT and W.t - n.hitT < 1) then return (n.energy - j.e0) * 1.6 end
  end,
}
X.explore = {
  start = function(n, j)
    local b, bv
    for _ = 1, 5 do
      local x = U.clamp(n.x + (rnd() - 0.5) * 50, W.cx - CFG.WORLD_R, W.cx + CFG.WORLD_R)
      local v = -(n.seen[floor(x / 5)] or 0) + rnd()
      if not bv or v > bv then b, bv = x, v end
    end
    j.x, j.k0, j.n0 = b, U.count(n.sites), n.fresh or 0
  end,
  tick = function(n, j)
    if not B.walk(n, j.x, 1.5) then return end
    return (U.count(n.sites) - j.k0) * 0.9 + ((n.fresh or 0) - j.n0) * 0.12 * (0.5 + n.tr.curious) - 0.12
  end,
}
X.experiment = {
  start = function(n, j)
    j.a, j.b, j.k = M.untried(n)
    if not j.a then return false end
  end,
  tick = function(n, j, dt)
    if n.home and not B.walk(n, n.home.x + 1.5, 2) then return end
    j.w = (j.w or 0) + dt * (1 + n.skill.craft) * GD.boost(n.home, "learn") * (n.home and S.has(n.home, "observatory") > 0 and 1.3 or 1)
    n.swing = max(n.swing or 0, (j.w % 0.8) > 0.6 and 1 or 0)
    if j.w < 7 then return end
    for _, x in ipairs({j.a, j.b}) do if KIND[x] and x ~= "brick" and x ~= "metal" and M.stock(n, x) >= 1 then M.spend(n, x, 1) end end
    M.practice(n, "craft", 0.025)
    local t = RECIPES[j.k]
    local h = t and HARDNESS[t]
    if h and (n.skill.craft < h or rnd() < 0.4) then       -- on the right track, but not skilled enough
      if rnd() < 0.4 then W.say(n, "bump") end
      return n.skill.craft < h and -0.05 or 0.1
    end
    n.tried[j.k] = true
    if n.home then n.home.tried[j.k] = true end
    if t and M.learnTech(n, t) then
      local first = not W.tech[t]
      W.tech[t] = W.tech[t] or n.name
      if n.home then n.home.know[t] = true end
      local A1, B1 = PARTNAME[j.a] or KIND[j.a], PARTNAME[j.b] or KIND[j.b]
      if first then W.tell("DISCOVERY: " .. n.name .. " combined " .. A1 .. " and " .. B1 .. " and discovered " .. TECH[t] .. "!", true) end
      W.checkEra()
      return 2.2
    end
    return -0.08
  end,
}
local function bestTool(n)                      -- the most valuable tool it can make
  local r, gain
  for t, g in pairs(GEAR) do
    if n.know[t] and M.afford(n, g.c) then
      local d = n.home and n.home.design[g.use]
      local p = d and d.base == t and d.p or g.p
      local v = p - (n.tools[g.use] and n.tools[g.use].p or 1)
      if v > 0.15 and (not gain or v > gain) then r, gain = {t = t, g = g, p = p, d = d and d.base == t and d}, v end
    end
  end
  return r, gain
end
X.craft = {
  start = function(n, j)
    local h = n.home
    if h and n.know.metal and h.stock.ore >= 4 and h.stock.metal < 3 and rnd() < 0.6 then j.mk = {"ore", "metal"} return end   -- the furnace first
    j.r, j.gain = bestTool(n)
    if j.r then return end
    j.v = VH.best(n)                            -- all tools are fine: build something to drive or fly
    if j.v then return end
    local s = n.home
    if s and n.know.metal and s.stock.ore >= 2 and s.stock.metal < 6 then j.mk = {"ore", "metal"}
    elseif s and n.know.brick and s.stock.stone >= 4 and s.stock.brick < 8 then j.mk = {"stone", "brick"}
    else return false end
  end,
  tick = function(n, j, dt)
    if n.home and not B.walk(n, n.home.x - 1.5, 2) then return end
    local shop = n.home and S.has(n.home, "workshop") > 0 and 1.8 or 1
    if n.home and S.has(n.home, "powerplant") > 0 then shop = shop * 1.4 end
    j.w = (j.w or 0) + dt * (0.7 + n.skill.craft) * shop
    n.swing = max(n.swing or 0, (j.w % 0.7) > 0.5 and 1 or 0)
    if j.w < 3.5 then return end
    M.practice(n, "craft", 0.05)
    if j.v then
      if not M.afford(n, VH.KIND[j.v].c) then return -0.1 end
      local r = VH.build(n, j.v)
      local first = not (W.firsts and W.firsts[j.v])
      W.firsts = W.firsts or {}
      W.firsts[j.v] = true
      W.tell(n.name .. (first and " built the first " .. VH.KIND[j.v].name .. " in the world!" or " built " .. T.a(r.name) .. "."), first)
      return 1.1
    end
    if j.mk then
      local s = n.home
      if s.stock[j.mk[1]] < 2 then return -0.1 end
      local q = min(6, floor(s.stock[j.mk[1]] / 2) * 2)        -- bigger loads with a steel furnace
      if not n.know.steel then q = min(q, 4) end
      s.stock[j.mk[1]] = s.stock[j.mk[1]] - q
      s.stock[j.mk[2]] = min(60, s.stock[j.mk[2]] + q)
      K.add(s, j.mk[2], K.use(s, j.mk[1], q), q)
      return 0.5
    end
    local r = j.r
    if not M.afford(n, r.g.c) then return -0.1 end
    local used = {}
    for k, q in pairs(r.g.c) do used[k] = M.spend(n, k, q) end
    local m = TL.materials(n, used)
    local g = r.d and r.d.gene
    if not g then g = {} for i = 1, 4 do g[i] = 0.3 + rnd() * 0.4 end end        -- everyone's tool is a little different
    n.tools[r.g.use] = {kind = r.t, p = r.p * (0.9 + 0.2 * n.skill.craft) * TL.quality(m), name = r.d and r.d.name or TL.title(r.t, m), far = r.g.far, g = g, m = m, own = r.d and true or nil}
    B.hold(n, n.tools[r.g.use])
    n.made = (n.made or 0) + 1
    return 0.5 + j.gain * 0.8
  end,
}
X.invent = {                                    -- design its own tool: try, measure, keep it if it's better
  start = function(n, j)
    local s = n.home
    if not s or n.skill.craft < 0.08 then return false end
    local ideas = {}
    local c, v = {}, {}
    for t, g in pairs(GEAR) do if n.know[t] and M.afford(n, g.c) then c[#c + 1] = t end end
    if #c > 0 then ideas[#ideas + 1] = {"tool", 1} end
    if W.fancy then
      for t, d in pairs(VH.KIND) do if n.know[t] and M.afford(n, d.c) and (n.ride or VH.count() < VH.MAX) then v[#v + 1] = t end end
      if #v > 0 then ideas[#ideas + 1] = {"vehicle", 0.8} end
      if #s.blds >= 4 and W.t - (s.styleT or s.born) > 240 and M.stock(n, "stone") >= 1 then ideas[#ideas + 1] = {"style", 0.7} end
      if n.know.gear and s.stock.wood + s.stock.stone + s.stock.metal * 2 >= 3 and W.t - (s.gadT or 0) > 60 and not s.plan_ then ideas[#ideas + 1] = {"machine", 1} end
    end
    if #ideas == 0 then return false end
    local sum = 0
    for _, i in ipairs(ideas) do sum = sum + i[2] end
    local roll = rnd() * sum
    for _, i in ipairs(ideas) do roll = roll - i[2] if roll <= 0 then j.what = i[1] break end end
    j.what = j.what or ideas[1][1]
    j.item = j.what == "vehicle" and U.pick(v) or #c > 0 and U.pick(c) or nil
  end,
  tick = function(n, j, dt)
    local s = n.home
    if not B.walk(n, s.x - 1.5, 2) then return end
    j.w = (j.w or 0) + dt * (0.6 + n.skill.craft)
    n.swing = max(n.swing or 0, (j.w % 0.6) > 0.4 and 1 or 0)
    if j.w < 4 then return end
    if j.what ~= "tool" then return X.idea(n, s, j) end
    local g = GEAR[j.item]
    if not M.afford(n, g.c) then return -0.1 end
    local used = {}
    for k, q in pairs(g.c) do used[k] = M.spend(n, k, q) end
    local d = s.design[g.use]
    local gene = {}
    for i = 1, 4 do gene[i] = U.clamp((d and d.gene[i] or 0.5) + U.gauss() * 0.3, 0, 1) end
    local p = M.power(g.p, g.use, gene)
    M.practice(n, "craft", 0.05)
    local old = d and M.power(GEAR[d.base].p, g.use, d.gene) or g.p * 0.95
    if p > old + 0.03 then
      local nm = T.word() .. " " .. TOOL[j.item]
      s.design[g.use] = {gene = gene, base = j.item, p = p, name = nm, by = n.name}
      local m = TL.materials(n, used)
      n.tools[g.use] = {kind = j.item, p = p * TL.quality(m), name = nm, far = g.far, g = gene, m = m, own = true}
      B.hold(n, n.tools[g.use])
      n.brag = nm
      W.inventions = (W.inventions or 0) + 1
      W.tell("INVENTION: " .. n.name .. " designed a new tool: the " .. nm .. ", made of " .. TL.recipe(m, j.item) .. " (power " .. ("%.1f"):format(p) .. ").", (W.inventions % 4) == 1)
      M.remember(n, "invent", "I invented the " .. nm, 4)
      return 1.4
    end
    return -0.12
  end,
}
function X.credit(n, name, text, big)            -- everyone hears about a good invention
  n.brag, n.bragKey = name, "proud"
  W.inventions = (W.inventions or 0) + 1
  W.tell("INVENTION: " .. text, big)
  M.remember(n, "invent", "I invented the " .. name, 4)
  M.practice(n, "craft", 0.05)
  return 1.4
end
function X.idea(n, s, j)                         -- inventions other than tools
  if j.what == "vehicle" then
    local d, k = VH.KIND[j.item], "v_" .. j.item
    if not M.afford(n, d.c) then return -0.1 end
    local o, g = s.design[k], {}
    for i = 1, 4 do g[i] = U.clamp((o and o.gene[i] or 0.5) + U.gauss() * 0.32, 0, 1) end
    local p = VH.fit(g)
    if p < (o and o.p or 0.95) + 0.01 then
      for m, q in pairs(d.c) do M.spend(n, m, math.ceil(q / 2)) end
      M.practice(n, "craft", 0.05)
      return -0.1                                -- the prototype was no good
    end
    local nm = T.word() .. " " .. d.name
    s.design[k] = {gene = g, p = p, name = nm, by = n.name}
    local r = VH.build(n, j.item, g, nm)
    return X.credit(n, nm, n.name .. " designed a new vehicle: the " .. nm .. ", made of " .. (d.c.metal and r.m.metal or r.m.wood) .. " and " .. (d.c.fiber and r.m.fiber or r.m.wood) .. ".", not (W.firsts and W.firsts[j.item]))
  elseif j.what == "style" then
    s.styleT = W.t
    M.spend(n, "stone", 1)
    local st, new = ST.invent(s)
    if not st then return -0.05 end
    return X.credit(n, st.name .. " style", n.name .. " designed a new building style for " .. s.name .. ": the " .. st.name .. " style with " .. concat(new, ", ", 1, min(3, #new)) .. ".", true)
  end
  -- a machine with a purpose; a better one replaces the old
  s.gadT = W.t
  local fs = {}
  for f in pairs(GD.WHAT) do fs[#fs + 1] = f end
  table.sort(fs)
  local f = U.pick(fs)
  local power, lv = GD.power(n)
  s.gadgets = s.gadgets or {}
  local old = s.gadgets[f]
  local k = s.stock.metal >= 1 and "metal" or s.stock.wood >= 2 and "wood" or s.stock.stone >= 2 and "stone"
  if not k or old and old.lv >= 6 then return -0.05 end
  local q = k == "metal" and 1 or 2
  s.stock[k] = s.stock[k] - q
  K.use(s, k, q)
  if rnd() > 0.45 + 0.5 * n.skill.craft then return -0.08 end
  if old then
    old.lv, old.mark = old.lv + 1, (old.mark or 1) + 1
    return X.credit(n, old.name .. " Mark " .. old.mark, n.name .. " improved the " .. old.name .. ": Mark " .. old.mark .. " makes " .. GD.HELP[f] .. " in " .. s.name .. " even better.")
  end
  local nm, what = T.word(), U.pick(GD.WHAT[f])
  s.gadgets[f] = {lv = 1 + floor(lv / 2), name = nm}
  s.plan_ = {use = f, seed = rnd(100000)}
  return X.credit(n, nm, n.name .. " invented the " .. nm .. ", " .. T.a(power) .. " " .. what .. " that helps with " .. GD.HELP[f] .. " in " .. s.name .. ".", true)
end
X.build = {
  start = function(n, j)
    local s = n.home
    if not s then
      local o, d = S.near(n.x, 20)
      if o and o.pop < 9 and not (o.nat and n.exile == o.nat.id) then j.go = o return end
      local x = n.x
      if d and d < 20 then x = W.freeLand(n.x) end
      if o and not x then j.go = o return end
      j.found = x or n.x
      return
    end
    if not s.project or not S.ready(s) then return false end
  end,
  tick = function(n, j, dt)
    if j.go then if not B.walk(n, j.go.x, 2) then return end S.join(n, j.go) return 1 end
    if j.found then
      if not B.walk(n, j.found, 1) then return end
      local o = S.near(n.x, 14)
      if o then S.join(n, o) else S.found(n, n.x) end
      return 1.5
    end
    local s = n.home
    local p = s.project
    if not p then return j.r or 0.1 end
    if not B.walk(n, p.x + p.w / 2, p.w / 2 + 0.6) then return end
    local tl = n.tools.build
    if tl then B.hold(n, tl) end
    j.w = (j.w or 0) + dt * (0.5 + n.skill.build) * (tl and tl.p or 1) / 1.5 * GD.boost(s, "build")
    n.swing = max(n.swing or 0, (j.w % 1) > 0.6 and 1 or 0)
    if j.w < 1 then return end
    j.w = 0
    local ok, done = S.lay(s, n)
    if not ok then return j.r or -0.15 end
    j.r = (j.r or 0) + 0.3
    M.practice(n, "build", 0.03)
    n.blocks = (n.blocks or 0) + 1
    if done then M.remember(n, "build", "we built " .. T.a(BUILD[done]) .. " in " .. s.name, 2.5) return j.r + 1 end
    if j.r > 1.4 then return j.r end
  end,
}
X.chat = {
  start = function(n, j)
    local b, bv
    for _, o in ipairs(W.npcs) do
      if o ~= n and not o.dead and not W.hostile(n, o) then
        local d = abs(o.x - n.x)
        if d < 16 then local v = (n.bond[o.id] or 0) * 2 - d * 0.15 + rnd() * 2 if not bv or v > bv then b, bv = o, v end end
      end
    end
    if not b or n.lonely < 0.12 then return false end
    j.o = b
  end,
  tick = function(n, j, dt)
    if j.o.dead then return -0.05 end
    if not B.walk(n, j.o.x, 1.6) then j.w2 = (j.w2 or 0) + dt if j.w2 > 14 then return -0.1 end return end
    j.w = (j.w or 0) + dt
    if j.w < 1.5 then return end
    local l = n.lonely
    local got = C.exchange(n, j.o)
    return (l - n.lonely) * 1.1 + got * 0.7
  end,
}
local function foeTown(n)
  local a = n.home and n.home.nat
  local r, foe
  if a then r, foe = W.atWar(a) end
  if not foe then return end
  local b, bd
  for _, s in ipairs(W.towns) do if s.nat == foe and #s.blds > 0 then local d = abs(s.x - n.x) if not bd or d < bd then b, bd = s, d end end end
  return b, r, a
end
X.fight = {
  start = function(n, j)
    if n.hp < 45 or n.age < 40 then return false end
    j.m = M.enemy(n, 14)
    if not j.m then j.s, j.r, j.a = foeTown(n) if not j.s then return false end end
    if rnd() < 0.3 then W.say(n, "fight") end
  end,
  tick = function(n, j, dt)
    j.sum = j.sum or 0
    j.h0 = j.h0 or n.hp
    local function out() return j.sum - (j.h0 - n.hp) * 0.012 * (1.4 - n.tr.brave) end
    if n.hp < 30 or n.job.t > 45 then return out() end
    local tl = n.tools.fight
    if tl then B.hold(n, tl) end
    local reach = tl and tl.far or 1.4
    local m = j.m
    if not m or m.dead then m = M.enemy(n, 14) j.m = m end
    j.w = (j.w or 0) + dt
    if m then
      if not B.walk(n, m.x, reach) then return end
      n.dir = U.sign(m.x - n.x)
      if j.w < 1 then return end
      j.w = 0 n.swing = 1
      local def = 0
      if m.home and abs(m.x - m.home.x) < 12 then def = min(0.65, S.sum(m.home, "def") * GD.boost(m.home, "defend")) end
      local dmg = 2.6 * (tl and tl.p or 1) * (0.5 + n.skill.fight) * (0.6 + 0.8 * rnd()) * (1 - def)
      M.practice(n, "fight", 0.03)
      if reach > 2 then FX.shot(n.x + n.dir * 0.7, n.y + 0.15, m.x, m.y + 0.2, tl.kind, tl.m and K.color("wood", tl.m.wood) or {0.6, 0.45, 0.3}) end
      j.sum = j.sum + dmg * 0.04
      if F.hit(n, m, dmg) then
        j.sum = j.sum + 0.8
        M.remember(n, "kill", "I fought " .. m.name .. " and won", 3)
        return out()
      end
      return
    end
    local s = j.s
    if not s or s.nat == j.a or #s.blds == 0 or j.r.st ~= "war" then return out() end
    local b = s.blds[#s.blds]
    if not B.walk(n, b.x + b.w / 2, max(1.2, reach * 0.6)) then return end
    if j.w < 1.6 / (tl and tl.p or 1) + 0.6 then return end
    j.w = 0 n.swing = 1
    local bomber = n.ride and n.ride.kind == "plane" and abs(n.ride.x - n.x) < 6
    if bomber then FX.add(b.x + b.w / 2, b.g + 9, 0.2, 0.4, {0.2, 0.2, 0.22}, 0, -9, 0.9, {g = 6}) S.raze(s, n.dir) end
    if S.raze(s, n.dir) then j.sum = j.sum + 0.12 j.r.raz[j.a.id] = (j.r.raz[j.a.id] or 0) + 1 end
  end,
}
X.flee = {
  start = function(n, j)
    local e = M.enemy(n, 12)
    if not e then return false end
    j.h, j.x = n.hp, n.home and abs(n.home.x - n.x) > 3 and n.home.x or n.x + U.sign(n.x - e.x) * 14
  end,
  tick = function(n, j)
    if not B.walk(n, j.x, 1.5) and n.job.t < 12 then return end
    return (M.enemy(n, 10) and -0.1 or 0.5) - (j.h - n.hp) * 0.02
  end,
}
X.guard = {
  start = function(n, j) if not n.home or not n.home.nat then return false end j.x = rnd() < 0.5 and n.home.l or n.home.r end,
  tick = function(n, j, dt)
    if not B.walk(n, j.x, 1.2) then return end
    if n.tools.fight then B.hold(n, n.tools.fight) end
    j.w = (j.w or 0) + dt
    if M.enemy(n, 12) then return 0.5 end
    if j.w > 6 then return W.atWar(n.home.nat) and 0.12 or -0.15 end
  end,
}
X.move = {                                      -- moving to a new home
  start = function(n) if not n.trek then return false end end,
  tick = function(n)
    local k = n.trek
    if not k then return 0 end
    local x = k.x
    if not B.walk(n, x, 1.5) then return end
    if k.follow and not k.follow.dead then
      if k.follow.trek then return end
      if k.follow.home then S.join(n, k.follow.home) end
    else
      local o = S.near(n.x, 14)
      if o then S.join(n, o) else
        local know, tried = n.home and n.home.know, n.home and n.home.tried
        local s = S.found(n, n.x, k.nat)
        for t in pairs(know or {}) do s.know[t] = true end
        for t in pairs(tried or {}) do s.tried[t] = true end
        if k.nat then W.tell(s.name .. " is the newest town of " .. k.nat.name .. ".", true) end
      end
    end
    n.trek = nil
    return 2
  end,
}
X.idle = {start = function() end, tick = function(n, j, dt) n.goal = nil j.w = (j.w or 0) + dt if j.w > 1.5 then return -0.1 end end}

---- decisions
function X.choose(n)
  n.phi = M.sense(n)
  local list = {}
  local tot = 0
  for _, a in ipairs(ACTS) do tot = tot + n.cnt[a] end
  for _, a in ipairs(ACTS) do
    local q = M.q(n, a, n.phi)
    -- curious about what it rarely tried; more decisive with experience
    q = q + (0.25 + 0.35 * n.tr.curious) * sqrt(math.log(tot + 2) / (n.cnt[a] + 4)) + U.gauss() * 0.12
    if a == "move" and n.trek then q = q + 3 end
    if n.order and n.order.a == a and W.t < n.order.t then q = q + (n.order.k or 0.9) end
    list[#list + 1] = {a, q}
  end
  table.sort(list, function(a, b) return a[2] > b[2] end)
  n.goal = nil
  for _, c in ipairs(list) do
    local j = {t = 0}
    n.act = c[1]
    if X[c[1]].start(n, j) ~= false then n.job = j M.absorb(n) return end
  end
end
function X.step(n, dt)
  n.age = n.age + dt
  n.hunger = min(1, n.hunger + dt * 0.0055)
  n.energy = max(0, n.energy - dt * 0.004)
  n.lonely = min(1, n.lonely + dt * 0.006 / GD.boost(n.home, "joy") * (n.know.music and 0.8 or 1))
  if n.hunger >= 1 then n.hp = n.hp - dt * 0.2
  elseif n.hp < 100 and not (n.hitT and W.t - n.hitT < 4) then n.hp = min(100, n.hp + dt * 0.5 * (n.know.medicine and 1.7 or 1) * GD.boost(n.home, "heal") * (n.home and S.has(n.home, "hospital") > 0 and 1.6 or 1)) end
  if n.hp <= 0 then return F.die(n) end
  -- look around and remember
  n.eye = (n.eye or 0) + dt
  if n.eye > 0.8 then
    n.eye = 0
    local b = floor(n.x / 5)
    if not n.seen[b] then n.fresh = (n.fresh or 0) + 1 end
    n.seen[b] = (n.seen[b] or 0) + 0.1
    for _, nd in ipairs(W.nodes) do if abs(nd.x - n.x) < 9 and not n.sites[nd.id] then n.sites[nd.id] = 4 end end
    if W.arms then X.pickup(n) end
    -- chats with whoever is near while working
    if n.lonely > 0.22 and n.act ~= "chat" and n.act ~= "fight" and n.act ~= "flee" and W.t - (n.talkT or -99) > 14 then
      for _, o in ipairs(W.npcs) do
        if o ~= n and not o.dead and abs(o.x - n.x) < 3 and W.t - (o.talkT or -99) > 7 and not W.hostile(n, o) then
          n.talkT, o.talkT = W.t, W.t
          C.exchange(n, o)
          break
        end
      end
    end
    local e = M.enemy(n, 6)                  -- drops its work when it senses danger
    if e and n.job and n.act ~= "fight" and n.act ~= "flee" and n.act ~= "move" then M.reward(n, 0) X.choose(n) end
  end
  if not n.job then X.choose(n) return end
  local j = n.job
  j.t = j.t + dt
  local r = X[n.act].tick(n, j, dt)
  if not r and j.t > 75 then
    r = -0.4
    if j.nd then n.sites[j.nd.id] = 0 end       -- unreachable place
  end
  if r and not n.dead then M.reward(n, r) n.job, n.goal = nil, nil end
end
function X.pickup(n)                            -- discovers a weapon or tool on the ground
  for i, w in ipairs(W.arms) do
    if not A.valid(w.e) then remove(W.arms, i) return end
    local x = A.pos(w.e)
    if x and abs(x - n.x) < 2 and (not n.tools[w.use] or n.tools[w.use].p < w.p) then
      remove(W.arms, i)
      n.tools[w.use] = {kind = w.kind, p = w.p, name = w.name, ent = w.e, far = GEAR[w.kind].far}
      A.mine[A.key(w.e)] = true
      A.e(w.e, "collide", false) A.e(w.e, "freeze", true)
      B.hold(n, n.tools[w.use])
      M.learnTech(n, w.kind)
      W.tech[w.kind] = W.tech[w.kind] or n.name
      W.tell(n.name .. " found " .. T.a(TOOL[w.kind]) .. " on the ground and is learning to use it.")
      return
    end
  end
end
