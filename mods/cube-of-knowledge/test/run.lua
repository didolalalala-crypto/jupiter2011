-- run: luajit test/run.lua [script file] [section numbers, e.g. 2,5]   (from inside this folder)
-- sh test/all.sh runs every section on three Lua versions at the same time
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local FILE = arg[1] or "CubeOfKnowledge.lua"
local ONLY = arg[2]
local fails = 0
local function part(n, title)
  if ONLY and not ("," .. ONLY .. ","):find("," .. n .. ",", 1, true) then return false end
  print(title)
  return true
end
local function check(ok, what) if not ok then fails = fails + 1 end print((ok and "  pass  " or "  FAIL  ") .. what) end
local function has(m, pat) for _, l in ipairs(m.log) do if l[2]:find(pat, 1, true) then return l[1], l[2] end end end
local function noErr(m) check(#m.errs == 0, "no script errors" .. (m.errs[1] and (": " .. m.errs[1]) or "")) end

if part(1, "1) The crystal, the explosion and the wave") then
  math.randomseed(1)
  local m = Mock.new({profile = "full"})
  local cube = m.make("gold_cube", 0, 0.5)
  for i, k in ipairs({"melon", "corn", "space_robot", "human", "melon", "human"}) do m.make(k, -26 + i * 8, 0.95) end
  m.make("circuit_chip", 2, 0.5)
  local o
  m.env.CUBE_TEST = function(W, _, _, _, X) o = X o.W = W end
  m.env.inputs.entity.cube = cube
  m.load(FILE)
  m.run(3)
  check(m.env.outputs.num.population == 0, "nobody is awake before the interaction")
  local glyphs, crystal, ask, missing = {}, 0, 0, 0
  for _, p in ipairs(o.CR.parts) do
    if not p.e then missing = missing + 1 end
    if p.glyph then glyphs[p.glyph] = true elseif p.z == 63 then ask = ask + 1 else crystal = crystal + 1 end
  end
  check(#glyphs == 7 and crystal > 12 and ask >= 6 and missing == 0, "a crystal with a question mark and 7 symbols")
  local wide, tall = 0, 0
  for _, p in ipairs(o.CR.parts) do if p.z == 60 then wide = math.max(wide, math.abs(p.u) + p.w / 2) tall = math.max(tall, math.abs(p.v) + p.h / 2) end end
  check(tall > wide * 1.3, "it is shaped like a diamond")
  local y0, top, t0 = o.CR.y, 0, m.time
  local at = {}
  for id, e in pairs(m.ents) do if e.human then at[id] = {x = e.x, y = e.y, hp = e.hp} end end
  local hurt, thrown = 0, 0
  m.env.OnActivated()
  local boom, order, awake, wrong, reach = nil, {}, {}, 0, 0
  for i = 1, 20 * 12 do
    m.tick()
    if not boom then top = math.max(top, o.CR.y) end
    if o.BL.on and not boom then boom = m.time end
    if o.BL.on then for id, p in pairs(at) do
      local e = m.ents[id]
      if not e or e.hp < p.hp then hurt = hurt + 1 elseif e.y > p.y + 0.6 then thrown = thrown + 1 end
    end end
    for _, n in ipairs(o.W.npcs) do
      if not awake[n] then
        awake[n] = true
        local d = math.sqrt((n.x - o.BL.x) ^ 2 + (n.y - o.BL.y) ^ 2)
        if o.BL.r < d - 1 or o.BL.r > d + 3 then wrong = wrong + 1 end
      end
    end
  end
  check(top - y0 > 2 and boom, ("it rose %.1f meters"):format(top - y0))
  check(boom and boom - t0 < 3.5, ("the explosion comes after %.1f seconds"):format((boom or 99) - t0))
  check(m.ents[cube] == nil, "the cube is gone")
  check(m.shaken and math.abs(m.camx) < 0.01 and math.abs(m.camy - 5) < 0.01, "the camera trembled and is back in its place")
  check(m.env.outputs.num.population == 6, "every NPC woke up, whatever its kind: " .. tostring(m.env.outputs.num.population))
  check(wrong == 0, "each of them at the moment the wave passed through them")
  check(hurt == 0 and thrown == 0, "nobody was hurt or thrown by the light and the wave")
  check(#o.BL.list == 0 and not o.BL.on, "the light is gone afterwards")
  m.run(10)
  -- speed bar: drag the knob to the right with a finger
  local knob
  for _, e in pairs(m.ents) do if e.sx == 0.45 then knob = e end end
  check(knob ~= nil and knob.y > 10, "the speed bar is at the top of the camera")
  local s0 = m.env.outputs.num.speed_now
  for _ = 1, 12 do knob.x = knob.x + 0.15 m.tick() end
  check(m.env.outputs.num.speed_now > s0, "dragging the knob raised the speed: x" .. s0 .. " -> x" .. m.env.outputs.num.speed_now)
  m.env.inputs.num.speed = 10 m.tick()
  check(m.env.outputs.num.speed_now == 10, "the num.speed input (normal chip) sets the speed")
  m.env.inputs.num.faster = 1 m.tick() m.tick()
  check(m.env.outputs.num.speed_now == 20, "the num.faster button goes one step up")
  noErr(m)
end

local function long(opt, seed, sec, speed, prep)
  opt.seed = seed
  math.randomseed(seed)
  local m = Mock.new(opt)
  if prep then prep(m) end
  m.load(FILE)
  m.run(3) m.env.OnActivated() m.run(9)
  m.env.inputs.num.speed = speed
  m.run(sec)
  return m
end

if part(2, "2) Civilization (5 different seeds, 25 simulated minutes)") then
local agg = {tech = 0, wars = 0, nations = 0, inv = 0, towns = 0}
for seed = 1, 5 do
  local W
  local m = long({profile = "full", hills = seed % 2 == 0}, seed, 75, 20, function(m) m.env.CUBE_TEST = function(w) W = w end end)
  local o = m.env.outputs
  local b, i, w, n, r = 0, 0, 0, 0, 0
  for _, l in ipairs(m.log) do
    if l[2]:find("DISCOVERY", 1, true) then b = b + 1 end
    if l[2]:find("INVENTION", 1, true) then i = i + 1 end
    if l[2]:find("WAR!", 1, true) then w = w + 1 end
    if l[2]:find("The country of", 1, true) then n = n + 1 end
    if l[2]:sub(1, 1) == "[" then r = r + 1 end
  end
  print(("   seed %d: discoveries %d, inventions %d, wars %d, countries %d, lines spoken %d | %s"):format(seed, b, i, w, n, r, o.string.status))
  check(r >= 150, "they talk a lot: " .. r)
  agg.tech, agg.inv, agg.wars, agg.nations = agg.tech + b, agg.inv + i, agg.wars + w, agg.nations + n
  local wrong = 0
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do for _, sl in ipairs(b.blocks) do
    if sl.role == "flag" and sl.e and math.abs(m.ents[sl.e.__id].c[1] - W.colorOf(s)[1]) > 0.01 then wrong = wrong + 1 end
  end end end
  check(wrong == 0, "flags have the country's color")
  noErr(m)
  check(m.count() < 1450, "object count stays limited: " .. m.count())
end
check(agg.tech >= 25, "discoveries happen: " .. agg.tech)
check(agg.inv >= 5, "they design their own tools: " .. agg.inv)
check(agg.nations >= 6, "countries are founded: " .. agg.nations)
check(agg.wars >= 3, "wars break out: " .. agg.wars)
end

if part(3, "3) Minimal API (only confirmed functions + one wired block)") then
  local W
  local m = long({profile = "min", hills = true}, 7, 60, 10, function(m) m.env.CUBE_TEST = function(w) W = w end m.env.inputs.entity.block = m.make("SomeBox", 3, 0.5) end)
  noErr(m)
  check(m.env.outputs.num.population >= 6, "population: " .. m.env.outputs.num.population)
  local gap, c = 0, 0
  for _, t in ipairs(W.towns) do for _, b in ipairs(t.blds) do
    gap = math.max(gap, math.abs(b.blocks[1].y - 0.5 - m.ground(b.x + b.w / 2))) c = c + 1
  end end
  check(c > 0 and gap < 0.9, ("buildings sit on hilly ground (largest gap %.2f m)"):format(gap))
  check(has(m, "New building"), "they could build")
end

if part(4, "4) No crash when no block can be spawned") then
  local m = long({profile = "min"}, 8, 60, 10)
  noErr(m)
  check(m.env.outputs.num.population >= 6 and m.env.outputs.num.iq > 70, "the minds still work")
end

if part(5, "5) Memory: save, reopen the scene, they remember") then
  local vars = {}
  local m = long({profile = "full", vars = vars}, 3, 60, 20)
  m.env.OnDestroy()
  local save = vars.cube_of_knowledge
  check(type(save) == "string" and #save > 1000, "save size " .. #(save or ""))
  local m2 = long({profile = "full", vars = vars}, 99, 1, 1)
  noErr(m2)
  check(has(m2, "Everyone remembers the past"), "the old minds came back")
  check(m2.env.outputs.num.iq >= m.env.outputs.num.iq - 12, "IQ was kept: " .. m.env.outputs.num.iq .. " -> " .. m2.env.outputs.num.iq)
  local m3 = long({profile = "full", vars = {cube_of_knowledge = "COK2tn1;"}}, 5, 5, 1)
  noErr(m3)
  check(m3.env.outputs.num.population >= 6, "a damaged save does not break the game")
end

if part(6, "6) The player's items, voice and hand") then
  math.randomseed(11)
  local m = Mock.new({profile = "full"})
  local W
  m.env.CUBE_TEST = function(w) W = w end
  local ids = {m.make("ak47", -3, 0.5), m.make("wooden_plank", 3, 0.5)}
  m.env.inputs.array_entity.items = ids
  m.load(FILE) m.run(3) m.env.OnActivated() m.run(40)
  local x = 0
  for _, e in pairs(m.ents) do if e.human then x = e.x break end end
  m.make("steel_sword", x, 0.5) m.make("wood_log", x + 1, 0.5)
  m.run(60)
  check(has(m, "is learning to use it"), "they found the weapon left on the ground")
  for s, a in pairs({["Build a city!"] = "build", ["stop the war"] = "peace", ["Attack them"] = "war", ["peace"] = "peace", ["it is warm here"] = "none",
    ["find food"] = "food", ["Don't fight"] = "peace", ["invent new tools"] = "invent", ["go to sleep"] = "rest"}) do
    check((W.order(s) or "none") == a, "order \"" .. s .. "\" means " .. a)
  end
  m.env.inputs.string.say = "Build a city" m.run(2)
  check(has(m, "The Creator: "), "they hear the player")
  local h
  for _, e in pairs(m.ents) do if e.human then h = e end end
  for _, e in pairs(m.ents) do if e == h or e.root == h.id then e.x, e.y = e.x + 6, e.y + 4 end end
  m.run(1)
  local felt
  for _, n in ipairs(W.npcs) do for _, x in ipairs(n.mem) do if x.k == "hand" then felt = n.name end end end
  check(felt, "the lifted NPC remembers it: " .. tostring(felt))
  check(has(m, "| FOUND:"), "the diagnostic report was written")
  noErr(m)
end
if part(7, "7) Smart from the start, and IQ only goes up") then
  local low, down, worst, newLow, broken = 999, 0, 0, 0, 0
  for seed = 21, 23 do
    local m = Mock.new({profile = "full", seed = seed})
    local W, M
    m.env.CUBE_TEST = function(a, b) W, M = a, b end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(9)
    for _, n in ipairs(W.npcs) do low = math.min(low, M.iq(n)) end
    m.run(40)
    for _, l in ipairs(m.log) do if l[2]:sub(1, 1) == "[" and l[2]:find("%.%.%. ") and not l[2]:find("I remember", 1, true) then broken = broken + 1 end end
    m.env.inputs.num.speed = 20
    local iq, avg = {}, 0
    for _ = 1, 20 * 60 do
      m.tick()
      local s, c = 0, 0
      for _, n in ipairs(W.npcs) do if not n.dead then
        local q = M.iq(n)
        if iq[n] and q < iq[n] then down = down + 1 end
        if not iq[n] and avg > 0 then newLow = math.max(newLow, avg - q) end
        iq[n] = q s = s + q c = c + 1
      end end
      if c > 0 then worst = math.max(worst, avg - s / c) avg = math.max(avg, s / c) end
    end
    noErr(m)
  end
  check(low >= 110, "lowest IQ right after the cube is gone: " .. low)
  check(broken == 0, "clear speech from the first sentence")
  check(down == 0, "nobody's IQ ever dropped")
  check(newLow <= 5, ("newcomers start at the community's level (largest gap %.1f)"):format(newLow))
  check(worst <= 6, ("the average holds too (largest dip after deaths %.1f)"):format(worst))
end
if part(8, "8) Everything in the game is in English") then
  local bad, seen, lines = nil, {}, 0
  local function look(s)
    lines = lines + 1
    local low = " " .. s:lower():gsub("[^%w]", " ") .. " "
    for _, w in ipairs({"ve", "ile", "bir", "bu", "yeni", "icin", "kurdu", "oldu", "sehir", "ulke", "savas", "gun", "odun", "kule", "ev"}) do
      if low:find(" " .. w .. " ", 1, true) then bad = s end
    end
    if s:find("[\128-\255]") or s:find("{%w+}") or s:find("nil", 1, true) or s:find("?", 1, true) and s:find("{", 1, true) then bad = s end
  end
  for seed = 31, 34 do
    local W
    local m = Mock.new({profile = "full", seed = seed})
    m.env.CUBE_TEST = function(w) W = w end
    m.load(FILE) m.run(3) look(m.env.outputs.string.status) m.env.OnActivated() m.run(20)
    m.env.inputs.string.say = "stop the war" m.env.inputs.num.speed = 20 m.run(80)
    for _, l in ipairs(m.log) do look(l[2]) end
    for _, k in ipairs({"chat", "event", "status", "debug"}) do look(m.env.outputs.string[k]) end
    for _, n in ipairs(W.npcs) do
      look(n.name)
      for _, x in ipairs(n.mem) do look(x.s) end
      for _, t in pairs(n.tools) do look(t.name) end
    end
    local names = {}
    for _, t in ipairs(W.towns) do look(t.name) check(not names[t.name], "town name is unique: " .. t.name) names[t.name] = true end
    for _, t in ipairs(W.nations) do look(t.name) end
  end
  local f = io.open(FILE) local src = f:read("*a") f:close()
  check(not src:find("[\128-\255]"), "the script has no non-English letters")
  check(not bad, lines .. " lines checked" .. (bad and (", bad one: " .. bad) or ""))
end
if part(9, "9) Looks: buildings and tools follow the materials") then
  local function world(opt, minutes, prep)
    opt.profile = opt.profile or "full"
    local m = Mock.new(opt)
    local o = {}
    m.env.CUBE_TEST = function(W, M, CFG, P, X) o.W, o.M, o.CFG, o.P, o.X = W, M, CFG, P, X if prep then prep(o) end end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(9)
    m.env.inputs.num.speed = 20
    while o.W.t < minutes * 60 do m.tick() end
    return m, o
  end
  local vars = {}
  local m, o = world({seed = 41, vars = vars}, 25)
  noErr(m)
  local kinds, renovated, tools, styles, named = {}, 0, 0, {}, 0
  for _, s in ipairs(o.W.towns) do for _, b in ipairs(s.blds) do
    styles[b.look.roof .. b.look.tier] = true
    for _, sl in ipairs(b.blocks) do if sl.v then kinds[sl.k .. " " .. sl.v] = true end end
  end end
  for _, l in ipairs(m.log) do if l[2]:find("is renovating", 1, true) then renovated = renovated + 1 end end
  for _, n in ipairs(o.W.npcs) do for _, t in pairs(n.tools) do tools = tools + 1 if t.m and t.m.wood and t.g then named = named + 1 end end end
  local k = 0 for _ in pairs(kinds) do k = k + 1 end
  local st = 0 for _ in pairs(styles) do st = st + 1 end
  check(k >= 6, "buildings use many kinds of material: " .. k)
  check(st >= 3, "different roofs and building ages: " .. st)
  check(renovated >= 1, "old buildings are renovated: " .. renovated)
  check(tools > 0 and named == tools, "every tool knows what it is made of: " .. named .. "/" .. tools)
  check(o.P.n <= o.P.cap(), "parts stay under the limit: " .. o.P.n)
  local whole = {}
  for _, s in ipairs(o.W.towns) do for _, b in ipairs(s.blds) do whole[b] = not (s.project and s.project.old == b) end end
  local used, dup = {}, 0
  for _, s in ipairs(o.W.towns) do for _, b in ipairs(s.blds) do for _, sl in ipairs(b.blocks) do
    if sl.e then if used[sl.e.__id] then dup = dup + 1 end used[sl.e.__id] = true end
  end end end
  for _, l in pairs(o.P.free) do for _, e in ipairs(l) do if used[e.__id] then dup = dup + 1 end end end
  check(dup == 0, "no block is used twice")
  m.env.OnDestroy()
  local m2, o2 = world({seed = 42, vars = vars}, 0)
  local same, all = 0, 0
  for i, s in ipairs(o.W.towns) do for j, b in ipairs(s.blds) do
    local b2 = o2.W.towns[i].blds[j]
    if whole[b] then for q, sl in ipairs(b.blocks) do
      all = all + 1
      local x = b2 and b2.blocks[q]
      if x and x.k == sl.k and x.v == sl.v and x.role == sl.role and math.abs(x.x - sl.x) < 0.02 then same = same + 1 end
    end end
  end end
  check(all > 50 and same == all, "a saved town comes back looking the same: " .. same .. "/" .. all)
  noErr(m2)
  for d = 0, 3 do noErr((world({seed = 50 + d}, 14, function(x) x.CFG.DETAIL = d end))) end
  for _, w in ipairs({{"setRotation"}, {"setScale"}, {"setSortingOrder"}, {"setRotation", "setSortingOrder", "getVelocity", "getId"}}) do
    local mm, oo = world({seed = 60, without = w}, 12)
    noErr(mm)
    local c = 0 for _, s in ipairs(oo.W.towns) do c = c + #s.blds end
    check(c >= 4, "towns grow without " .. table.concat(w, ", ") .. ": " .. c .. " buildings")
  end
  -- no design may wait for something its builders can't have yet
  local stuck, designs = nil, 0
  local need = {factory = "metal", statue = "metal", skyscraper = "metal"}
  for _, roof in ipairs({"gable", "steep", "hip", "pagoda", "gothic", "barn", "flat", "dome"}) do
    for tier = 1, 4 do for _, bp in ipairs({"hut", "house", "farm", "workshop", "wall", "tower", "townhall", "castle", "factory", "monument",
      "campfire", "well", "market", "windmill", "school", "statue", "skyscraper", "arch", "aqueduct", "landmark", "library", "hospital", "greenhouse",
      "powerplant", "observatory", "launchpad", "machine"}) do for d = 1, 3 do
      designs = designs + 1
      local woods = {"oak", "maple", "pine", "cherry", "ebony", "birch"}
      local x = o.X.ST
      local groups = o.X.D.parts(bp, {seed = designs, detail = d, tier = tier, roof = roof, wall = "log", floors = bp == "skyscraper" and 6 + designs % 17 or 2, flowers = true,
        wood = woods[designs % 6 + 1], win = x.WIN[designs % #x.WIN + 1], facade = x.FACADE[designs % #x.FACADE + 1], crown = x.CROWN[designs % #x.CROWN + 1],
        balcony = d == 2, arcade = d == 3, dormer = true, use = "learn"})
      for _, g in ipairs(groups) do
        local ok = false
        for _, k in ipairs(o.X.D.ROLE[g.pay or g[1].role].mats) do if k == "wood" or k == "stone" or k == "fiber" or k == need[bp] then ok = true end end
        if not ok then stuck = bp .. " " .. roof .. " tier " .. tier end
      end
    end end end
  end
  check(not stuck, designs .. " designs can all be finished" .. (stuck and (", stuck: " .. stuck) or ""))
  local mm, oo = world({seed = 61}, 14, function(x) x.CFG.MAX_BLOCKS = 200 end)
  noErr(mm)
  check(oo.P.n <= 200, "a small part limit is respected: " .. oo.P.n)
end
if part(10, "10) The modern age: towers, vehicles, machines, rockets") then
  local function start(opt, prep)
    local m = Mock.new(opt)
    local o = {}
    m.env.CUBE_TEST = function(W, M, CFG, P, X) o.W, o.M, o.CFG, o.P, o.X = W, M, CFG, P, X if prep then prep(o) end end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(9)
    return m, o
  end
  local vars = {}
  local m, o = start({profile = "full", seed = 7, vars = vars})
  local W, X = o.W, o.X
  m.env.inputs.num.speed = 20
  local function anyTower() for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do if b.bp == "skyscraper" then return true end end end end
  while W.t < 42 * 60 or W.t < 75 * 60 and not anyTower() do m.tick() end
  noErr(m)
  local tech, towers, floors, rides, styles, gadgets = 0, 0, 0, 0, 0, 0
  for _ in pairs(W.tech) do tech = tech + 1 end
  for _, s in ipairs(W.towns) do
    for _, b in ipairs(s.blds) do if b.bp == "skyscraper" then towers = towers + 1 floors = math.max(floors, b.look.floors) end end
    if s.style and s.style.v > 1 then styles = styles + 1 end
    for _ in pairs(s.gadgets or {}) do gadgets = gadgets + 1 end
  end
  for _, n in ipairs(W.npcs) do if n.ride and not n.dead then rides = rides + 1 end end
  check(tech >= 34, "ideas discovered: " .. tech .. " of 48")
  check(towers >= 1 and floors >= 6, "skyscrapers: " .. towers .. ", the tallest has " .. floors .. " floors")
  check(rides >= 2, "people with vehicles: " .. rides)
  check(styles >= 1, "towns with their own invented style: " .. styles)
  check(gadgets >= 2, "machines invented: " .. gadgets)
  -- save and load
  m.env.OnDestroy()
  local m2, o2 = start({profile = "full", seed = 70, vars = vars})
  noErr(m2)
  local ok, names = true, 0
  for i, s in ipairs(W.towns) do for j, b in ipairs(s.blds) do
    local b2 = o2.W.towns[i].blds[j]
    if b.name then names = names + 1 end
    if not b2 or b2.bp ~= b.bp or b2.name ~= b.name or (b2.look.floors or 0) ~= (b.look.floors or 0) or (b2.back or false) ~= (b.back or false) then ok = false end
  end end
  check(ok, "towers and landmarks come back after loading (" .. names .. " with names)")
  m2.run(4)
  local r2 = 0
  for _, n in ipairs(o2.W.npcs) do if n.ride then r2 = r2 + 1 end end
  check(r2 >= rides, "vehicles come back too: " .. r2)
  -- driving and flying at normal speed
  for _, kind in ipairs({"car", "plane", "balloon", "tank", "bike", "cart"}) do
    local m3, o3 = start({profile = "full", seed = 71, hills = true}, function(x) x.CFG.WARS = false end)
    local n = o3.W.npcs[1]
    m3.run(4)
    o3.X.S.found(n, n.x)
    for _, k in ipairs({"wood", "metal", "fiber"}) do n.home.stock[k] = 20 end
    o3.X.VH.build(n, kind)
    n.ride.x = n.x
    local x0, goal, high, t = n.x, n.x > 0 and n.x - 24 or n.x + 24, 0, 0
    o3.X.X.test = {tick = function(q) if o3.X.B.walk(q, goal, 0.7) then q.done = true return 0 end end, start = function() end}
    n.act, n.job, n.phi = "test", {t = 0}, n.phi or o3.M.sense(n)
    n.w.test, n.cnt.test = {}, 0
    for i = 1, 16 do n.w.test[i] = 0 end
    while not n.done and t < 20 * 30 do
      if n.act ~= "test" then n.act, n.job = "test", {t = 0} end
      m3.tick() t = t + 1
      high = math.max(high, n.y - n.foot - m3.ground(n.x))
    end
    for _ = 1, 60 do n.goal, n.job, n.act = nil, {t = -99}, "idle" m3.tick() end
    local walk = 24 / 2.2
    local d = o3.X.VH.KIND[kind]
    check(n.done and t / 20 < walk * 0.95, ("%s: 24 m in %.1f s (walking takes %.1f s)"):format(kind, t / 20, walk))
    if d.alt then check(high > 3 and n.y - n.foot - m3.ground(n.x) < 0.6, ("%s flew %.1f m high and landed"):format(kind, high)) else check(high < 1.6, kind .. " stays on the ground") end
    noErr(m3)
  end
  -- the late game also works where blocks can't be resized
  local m4, o4 = start({profile = "min", seed = 72}, function() end)
  m4.env.inputs.num.speed = 20
  while o4.W.t < 40 * 60 do m4.tick() end
  noErr(m4)
end
if part(11, "11) Every NPC moves, whatever the game allows") then
  for _, c in ipairs({
    {"velocity"}, {"force"}, {"force", heavy = 25}, {"position"}, {"top", counted = true},
    {"velocity", counted = true}, {"velocity", counted = true, firstId = 48200}, {"velocity", nolist = true}, {"position", without = {"getSize", "setScale"}},
  }) do
    local opt = {profile = "full", walk = c[1], heavy = c.heavy, counted = c.counted, firstId = c.firstId, nolist = c.nolist, without = c.without}
    math.randomseed(5)
    local m = Mock.new(opt)
    local W
    m.env.CUBE_TEST = function(w) W = w end
    local mine = {}
    for i, k in ipairs({"melon", "corn", "space_robot", "human", "melon", "melon", "corn"}) do mine[#mine + 1] = m.make(k, -16 + i * 4, 0.95) end
    m.load(FILE) m.run(4)
    local x0, far = {}, {}
    m.env.OnActivated()
    m.run(8)
    for _, id in ipairs(mine) do x0[id], far[id] = m.ents[id].x, 0 end
    for _ = 1, 20 * 60 do m.tick() for _, id in ipairs(mine) do if m.ents[id] then far[id] = math.max(far[id], math.abs(m.ents[id].x - x0[id])) end end end
    local moved = 0
    for _, id in ipairs(mine) do if far[id] > 2.5 then moved = moved + 1 end end
    local label = c[1] .. (c.heavy and " (heavy)" or "") .. (c.counted and ", no list of objects" or "") .. (c.firstId and ", large ids" or "") .. (c.nolist and ", no item list" or "") .. (c.without and ", no sizes" or "")
    check(moved == #mine, "bodies moved by " .. label .. ": " .. moved .. " of " .. #mine .. " walked around")
    noErr(m)
  end
end
if part(12, "12) Real objects instead of crates") then
  local m = Mock.new({profile = "full", seed = 91})
  local o
  m.env.CUBE_TEST = function(W, _, _, P, X) o = X o.W, o.P = W, P end
  m.load(FILE) m.run(3) m.env.OnActivated() m.run(9)
  m.env.inputs.num.speed = 20
  while o.W.t < 20 * 60 do m.tick() end
  local c, crates = {}, 0
  for _, e in pairs(m.ents) do if not e.root and not e.human then c[e.name] = (c[e.name] or 0) + 1 end end
  local l = {}
  for k, v in pairs(c) do l[#l + 1] = k .. " " .. v end
  table.sort(l)
  print("   " .. table.concat(l, ", "))
  check((c.plank_wood or 0) > 20 and (c.brick or 0) + (c.plate_metal or 0) + (c.glass_panel or 0) > 10, "planks, bricks, metal and glass are used")
  check((c.crate_wood or 0) <= 6, "almost no crates: " .. (c.crate_wood or 0))
  noErr(m)
end
if part(13, "13) It always starts, and soon") then
  for _, c in ipairs({
    {"everything known", {}},
    {"unknown names are never answered", {silent = true, nolist = true, only = {"crate_wood", "human"}}},
    {"the list has names that can't be spawned", {silent = true, only = {"crate_wood", "human"}}},
    {"no object can be spawned at all", {silent = true, only = {}}},
    {"no object can be spawned, no list, no scale", {silent = true, nolist = true, only = {}, without = {"setScale", "getSize"}}},
    {"a wired crate is the only object", {silent = true, only = {}, wired = true}},
  }) do
    for _, early in ipairs({0.6, 5}) do
      local opt = {profile = "full", seed = 5}
      for k, v in pairs(c[2]) do opt[k] = v end
      math.randomseed(5)
      local m = Mock.new(opt)
      local W
      m.env.CUBE_TEST = function(w) W = w end
      for i, k in ipairs({"melon", "corn", "human", "melon"}) do m.make(k, -14 + i * 6, 0.95) end
      if c[2].wired then m.env.inputs.entity.block = m.make("crate_wood", 9, 0.6) end
      m.load(FILE)
      m.run(early)
      m.env.OnActivated()
      local t = 0
      while #W.npcs < 4 and t < 60 do m.tick() t = t + m.dt end
      check(#W.npcs >= 4 and t < 11, ("%s, activated after %.1f s: everybody awake %.1f s later"):format(c[1], early, t))
      check(has(m, "[cube] 1/4") and has(m, "[cube] 3/4") and has(m, "[cube] 4/4"), "the console shows every stage")
      noErr(m)
    end
  end
end
print(fails == 0 and "\nALL PASSED" or ("\n" .. fails .. " TESTS FAILED"))
os.exit(fails == 0 and 0 or 1)
