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
  for i, k in ipairs({"melon", "corn", "space_robot", "human", "melon", "human"}) do m.make(k, -26 + i * 8, 0.95) end
  m.make("circuit_chip", 2, 0.5)
  local o
  m.env.CUBE_TEST = function(W, _, _, _, X) o = X o.W = W end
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
  check(#o.CR.parts == 0, "the crystal is gone")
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
  m.env.inputs.num.speed = 10 m.run(0.6)
  check(m.env.outputs.num.speed_now == 10, "the num.speed input (normal chip) sets the speed")
  m.env.OnActivated() m.run(0.6)
  check(m.env.outputs.num.speed_now == 20, "activating the chip again goes one step up")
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

if part(3, "3) Only the confirmed functions") then
  local W
  local m = long({profile = "min", hills = true}, 7, 60, 10, function(m) m.env.CUBE_TEST = function(w) W = w end end)
  noErr(m)
  check(m.env.outputs.num.population >= 5, "population: " .. m.env.outputs.num.population)
end

if part(4, "4) No crash when no block can be spawned") then
  local m = long({profile = "min"}, 8, 60, 10)
  noErr(m)
  check(m.env.outputs.num.population >= 6 and m.env.outputs.num.iq > 70, "the minds still work")
end

if part(6, "6) The player's hand") then
  math.randomseed(11)
  local m = Mock.new({profile = "full"})
  local W
  m.env.CUBE_TEST = function(w) W = w end
  m.load(FILE) m.run(3) m.env.OnActivated() m.run(40)
  local h
  for _, e in pairs(m.ents) do if e.human then h = e end end
  for _, e in pairs(m.ents) do if e == h or e.root == h.id then e.x, e.y = e.x + 6, e.y + 4 end end
  m.run(1)
  local felt
  for _, n in ipairs(W.npcs) do for _, x in ipairs(n.mem) do if x.k == "hand" then felt = n.name end end end
  check(felt, "the lifted NPC remembers it: " .. tostring(felt))
  check(has(m, "[bridge] NPCs:"), "the diagnostic report was written")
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
    m.env.inputs.num.speed = 20 m.run(80)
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
  local function world(opt, minutes)
    opt.profile = "full"
    local m = Mock.new(opt)
    local o = {}
    m.env.CUBE_TEST = function(W, M, CFG, P, X) o.W, o.M, o.CFG, o.P, o.X = W, M, CFG, P, X end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(9)
    m.env.inputs.num.speed = 20
    while o.W.t < minutes * 60 do m.tick() end
    return m, o
  end
  local m, o = world({seed = 41}, 30)
  noErr(m)
  local kinds, renovated, tools, styles, named, all = {}, 0, 0, {}, 0, 0
  for _, s in ipairs(o.W.towns) do for _, b in ipairs(s.blds) do
    all = all + 1
    styles[b.look.roof .. b.look.tier] = true
    for _, sl in ipairs(b.blocks) do if sl.v then kinds[sl.k .. " " .. sl.v] = true end end
  end end
  for _, l in ipairs(m.log) do if l[2]:find("is renovating", 1, true) then renovated = renovated + 1 end end
  for _, n in ipairs(o.W.npcs) do for _, t in pairs(n.tools) do tools = tools + 1 if t.m and t.m.wood and t.g then named = named + 1 end end end
  local function count(t) local k = 0 for _ in pairs(t) do k = k + 1 end return k end
  check(all >= 10, "buildings: " .. all)
  check(count(kinds) >= 5, "they use many kinds of material: " .. count(kinds))
  check(count(styles) >= 3, "different roofs and building ages: " .. count(styles))
  check(renovated >= 1, "old buildings are renovated: " .. renovated)
  check(tools > 0 and named == tools, "every tool knows what it is made of: " .. named .. "/" .. tools)
  check(o.P.n <= o.P.cap(), "parts stay under the limit: " .. o.P.n)
  local used, dup = {}, 0
  local function use(e) if used[e.__id] then dup = dup + 1 end used[e.__id] = true end
  for _, s in ipairs(o.W.towns) do for _, b in ipairs(s.blds) do for _, sl in ipairs(b.blocks) do if sl.e then use(sl.e) end end end end
  for _, l in pairs(o.P.free) do for _, e in ipairs(l) do use(e) end end
  check(dup == 0, "no part is used twice")
  for _, w in ipairs({{"setRotation"}, {"setSortingOrder"}, {"setRotation", "setSortingOrder", "getVelocity", "getId"}, {"destroy"}}) do
    local mm, oo = world({seed = 60, without = w}, 12)
    noErr(mm)
    local c = 0 for _, s in ipairs(oo.W.towns) do c = c + #s.blds end
    check(c >= 4, "towns grow without " .. table.concat(w, ", ") .. ": " .. c .. " buildings")
  end
  -- no design may wait for something its builders can't have yet
  local stuck, designs = nil, 0
  local need = {factory = "metal", skyscraper = "metal"}
  for _, roof in ipairs({"gable", "steep", "hip", "pagoda", "gothic", "flat", "dome"}) do for tier = 1, 4 do
    for _, bp in ipairs({"hut", "house", "farm", "workshop", "wall", "tower", "townhall", "castle", "factory", "monument", "campfire", "well", "market", "windmill", "school", "skyscraper", "arch", "landmark", "library", "hospital"}) do
      designs = designs + 1
      local groups, w = o.X.D.parts(bp, {seed = designs, tier = tier, roof = roof, win = designs % 5 + 1, floors = bp == "skyscraper" and 6 + designs % 17 or 2, low = tier > 1 and "wallS" or "plank", up = "plank", gable = "plank", wood = "oak"})
      if type(w) ~= "number" or #groups < 1 then stuck = bp end
      for _, g in ipairs(groups) do
        local ok = false
        for _, k in ipairs(o.X.ROLE[g[1].role].mats) do if k == "wood" or k == "stone" or k == "fiber" or k == need[bp] then ok = true end end
        if not ok then stuck = bp .. " " .. roof .. " tier " .. tier .. " " .. g[1].role end
      end
    end
  end end
  check(not stuck, designs .. " designs can all be finished" .. (stuck and (", stuck: " .. stuck) or ""))
end
if part(10, "10) The modern age: towers and vehicles") then
  local best, tech, rides = 0, 0, 0
  for seed = 7, 10 do
    local W
    local m = Mock.new({profile = "full", seed = seed})
    m.env.CUBE_TEST = function(w) W = w end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(9)
    m.env.inputs.num.speed = 20
    while W.t < 60 * 60 do m.tick() end
    noErr(m)
    for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do if b.bp == "skyscraper" then best = math.max(best, b.look.floors) end end end
    local c = 0 for _ in pairs(W.tech) do c = c + 1 end tech = math.max(tech, c)
    for _, n in ipairs(W.npcs) do if n.ride and not n.dead then rides = rides + 1 end end
  end
  check(tech >= 18, "ideas discovered: " .. tech .. " of 24")
  check(best >= 6, "the tallest skyscraper has " .. best .. " floors")
  check(rides >= 2, "people with vehicles: " .. rides)
  for _, kind in ipairs({"cart", "car"}) do
    local m, o = Mock.new({profile = "full", seed = 71, hills = true}), nil
    m.env.CUBE_TEST = function(W, M, CFG, P, X) o = X o.W, o.M = W, M CFG.WARS = false end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(13)
    local n = o.W.npcs[1]
    o.S.found(n, n.x)
    for _, k in ipairs({"wood", "metal"}) do n.home.stock[k] = 20 end
    o.VH.build(n, kind)
    local goal, t = n.x > 0 and n.x - 24 or n.x + 24, 0
    o.X.test = {tick = function(q) if o.B.walk(q, goal, 0.7) then q.done = true return 0 end end, start = function() end}
    n.w.test, n.cnt.test = {}, 0
    for i = 1, 16 do n.w.test[i] = 0 end
    while not n.done and t < 600 do if n.act ~= "test" then n.act, n.job, n.phi = "test", {t = 0}, n.phi or o.M.sense(n) end m.tick() t = t + 1 end
    check(n.done and t / 20 < 24 / 2.2 * 0.95, ("%s: 24 m in %.1f s (walking takes %.1f s)"):format(kind, t / 20, 24 / 2.2))
    noErr(m)
  end
end
if part(11, "11) Every NPC moves, whatever the game allows") then
  for _, c in ipairs({
    {"velocity"}, {"force"}, {"force", heavy = 25}, {"position"}, {"top", counted = true},
    {"velocity", counted = true}, {"velocity", real = true}, {"force", real = true, firstId = 9000}, {"velocity", counted = true, firstId = 48200}, {"velocity", nolist = true}, {"position", without = {"getSize", "setScale"}},
  }) do
    local opt = {profile = "full", walk = c[1], heavy = c.heavy, counted = c.counted, firstId = c.firstId, nolist = c.nolist, without = c.without, real = c.real}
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
if part(14, "14) An error shows its line number in red") then
  math.randomseed(5)
  local m = Mock.new({profile = "full", real = true, seed = 5})
  local X
  m.env.CUBE_TEST = function(_, _, _, _, x) X = x end
  m.load(FILE) m.run(5)
  local old = X.BL.tick
  X.BL.tick = function() error("chunk_1:(4071,3-9): broken", 0) end
  m.run(2)
  local grid = {}
  for _, e in pairs(m.ents) do if e.c[1] == 1 and math.abs(e.c[2] - 0.1) < 1e-6 and e.c[4] == 1 then local r = math.floor(e.y / 0.3 + 0.5) grid[r] = grid[r] or {} grid[r][math.floor((e.x + 0.01) * 10 + 0.5)] = true end end
  local rows = {}
  for r in pairs(grid) do rows[#rows + 1] = r end
  table.sort(rows, function(a, b) return a > b end)
  for _, r in ipairs(rows) do local l = "   " for x = 6, 55 do if (x - 6) % 1 == 0 then l = l .. (grid[r][x] and "#" or "") .. (grid[r][x] and "" or " ") end end print(l) end
  check(#rows == 5, "a number with five rows is drawn")
  X.BL.tick = old
end
if part(13, "13) It always starts, and soon") then
  local few = {"crate_wood", "human", "melon"}
  for _, c in ipairs({
    {"everything known", {}},
    {"like the wiki says", {real = true}},
    {"like the wiki says, large ids", {real = true, firstId = 73410}},
    {"unknown names are never answered", {silent = true, nolist = true, only = few}},
    {"the list has names that can't be spawned", {silent = true, only = few}},
    {"a wrong name spoils the others", {real = true, silent = true, batch = true, nolist = true, only = few}},
    {"a wrong name spoils the others, with a list", {real = true, silent = true, batch = true}},
    {"only the names in the list are right", {real = true, silent = true, only = {"glass_panel", "plastic_plate", "melon", "corn"}}},
    {"no object can be spawned at all", {silent = true, only = {}}, true},
    {"no object can be spawned, no list, no scale", {silent = true, nolist = true, only = {}, without = {"setScale", "getSize"}}, true},
  }) do
    for _, npcs in ipairs({4, 0}) do for _, touch in ipairs({1, 6, 99}) do if npcs > 0 or not c[3] then
      local opt = {profile = "full", seed = 5}
      for k, v in pairs(c[2]) do opt[k] = v end
      math.randomseed(5)
      local m = Mock.new(opt)
      local W, X
      m.env.CUBE_TEST = function(w, _, _, _, x) W, X = w, x end
      for i = 1, npcs do m.make(i == 2 and "corn" or "melon", -14 + i * 6, 0.95) end
      m.load(FILE)
      m.run(math.min(touch, 40))
      local parts = 0
      for _, p in ipairs(X.CR.parts) do if p.e then parts = parts + 1 end end
      if touch == 6 then check(c[3] or parts >= 70, c[1] .. ": the crystal is there after 6 s, " .. parts .. " parts") end
      if touch < 99 then m.env.OnActivated() end
      local t, want = 0, npcs > 0 and npcs or 6
      while #W.npcs < want and t < 60 do m.tick() t = t + m.dt end
      check(#W.npcs >= want and t < 11, ("%s, %s: %d awake %.1f s later"):format(c[1], touch < 99 and "touched after " .. touch .. " s" or "never touched", #W.npcs, t))
      noErr(m)
    end end end
  end
end
print(fails == 0 and "\nALL PASSED" or ("\n" .. fails .. " TESTS FAILED"))
os.exit(fails == 0 and 0 or 1)
