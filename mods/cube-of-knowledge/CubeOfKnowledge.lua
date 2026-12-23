--[[ ===================================================================
  CUBE OF KNOWLEDGE  -  Lua Chip mod for Melon Playground / Melon Sandbox
  Interact with the cube: it rises 1 meter, slowly fades away, and every
  NPC in the scene gets a mind that learns, remembers and talks.

  INPUTS                            OUTPUTS
   entity.cube        the cube (opt) string.chat    last thing said
   entity.block       sample block   string.event   last event
   array_entity.items any items from the game: weapons, tools, materials...
                      (NPCs copy them and use them)
   array_entity.npcs  the NPCs (opt) string.status  status line
   num.start          >0: start      string.save    saved minds
   num.speed          >0: speed      num.speed_now / population / iq
   num.faster         button: faster num.nations / wars
   num.slower         button: slower
   string.say         speak to the people (wire a text from a normal chip)
   string.load        load a save    string.debug   diagnostic report
=================================================================== ]]

local CFG = {
  MIN_NPCS   = 8,     -- the chip spawns NPCs up to this number (0 = off)
  MAX_NPCS   = 18,    -- highest population births can reach
  MAX_BLOCKS = 220,   -- total blocks for buildings, resources and the bar
  WORLD_R    = 42,    -- livable area on each side of the center (meters)
  RISE       = 1.0,   -- how many meters the cube rises
  RISE_TIME  = 2.2,   -- rise time (seconds)
  FADE_TIME  = 4.5,   -- fade time (seconds)
  BLOCK      = 0,     -- block size (meters); 0 = measure it, or 1 if it can't
  WALK       = 2.2,   -- walking speed (m/s)
  TPS        = 20,    -- ticks per second if no clock can be read
  BAR_UP     = 7,     -- height of the bar above ground if the camera can't be read
  SALVAGE    = true,  -- may they collect and use materials lying around
  WARS       = true,  -- can wars happen
  AUTOSAVE   = 20,    -- seconds between automatic memory saves
  SPEEDS     = {0, 0.5, 1, 2, 3, 5, 10, 20, 40},
}

---------------------------------------------------------------- helpers
local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt
local sin, rnd, huge = math.sin, math.random, math.huge
local insert, remove, concat = table.insert, table.remove, table.concat
local U = {}

function U.clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
function U.pick(t) return t[rnd(#t)] end
function U.sign(v) return v < 0 and -1 or 1 end
function U.gauss() return (rnd() + rnd() + rnd() + rnd() - 2) end
function U.pair(a, b) if a > b then a, b = b, a end return a .. "+" .. b end
function U.count(t) local c = 0 for _ in pairs(t) do c = c + 1 end return c end
function U.keys(t) local k = {} for a in pairs(t) do k[#k + 1] = a end table.sort(k) return k end
function U.lerp(a, b, k) return a + (b - a) * k end
function U.fill(s, v) return (s:gsub("{(%w+)}", function(k) return tostring(v[k] or "?") end)) end

---------------------------------------------------------------- game bridge
-- Some Lua Chip function names may differ between versions. For every job the bridge
-- tries the possible names in order, remembers the one that works, or returns nil.
local A = {
  ent = {}, mod = {}, q = {}, wait = {}, early = {}, alias = {}, mine = {},
  ticks = 0, now = 0, step = 1 / CFG.TPS, tpl = {},
}

local ENT_NAMES = {
  valid   = {"isValid"},
  pos     = {"getPosition", "getPos"},
  setpos  = {"setPosition", "setPos"},
  vel     = {"getVelocity", "getLinearVelocity"},
  setvel  = {"setVelocity", "setLinearVelocity"},
  force   = {"addForce", "applyForce"},
  color   = {"setColor"},
  freeze  = {"freeze", "setFrozen", "setFreeze"},
  frot    = {"freezeRotation", "setFreezeRotation"},
  collide = {"setCollisionEnabled", "setCollision"},
  rot     = {"setRotation", "setAngle"},
  scale   = {"setScale", "setLocalScale"},
  name    = {"getName"},
  id      = {"getId", "getID", "getEntityId", "getInstanceId"},
  root    = {"getRoot"},
  kids    = {"getChildren"},
  size    = {"getSize", "getBoundsSize"},
  bounds  = {"getBounds"},
  hp      = {"getHealth", "getHp"},
  sethp   = {"setHealth", "setHp"},
  kill    = {"kill", "die"},
  alive   = {"isAlive", "isLiving"},
  destroy = {"destroy", "remove", "delete", "despawn"},
  active  = {"isActivated", "isActive", "getActivated"},
}
local MOD_NAMES = {
  create = {"spawn", {"create"}},
  clone  = {"spawn", {"clone"}},
  gone   = {"spawn", {"destroy", "remove", "delete", "despawn"}},
  dt     = {"env", {"getDeltaTime", "deltaTime", "getTickDelta", "getFixedDeltaTime"}},
  campos = {"camera", {"getPosition", "getPos", "getCenter"}},
  camsize= {"camera", {"getOrthographicSize", "getSize", "getZoom"}},
  all    = {"world", {"getEntities", "getAllEntities", "findEntities", "getAll", "findAll"}},
  near   = {"world", {"getEntitiesInRadius", "findEntitiesInRadius", "overlapCircle", "queryCircle", "findInRadius", "getNearbyEntities"}},
  chippos= {"chip", {"getPosition", "getPos"}},
  chipent= {"chip", {"getEntity", "getSelf", "getEntityId", "getId"}},
  setvar = {"variables", {"setString", "set", "save", "setGlobal"}},
  getvar = {"variables", {"getString", "get", "load", "getGlobal"}},
}
local function try(f, ...)
  local ok, a, b, c, d = pcall(f, ...)
  if ok then return a, b, c, d end
end
local GLOBALS = {
  spawn  = try(function() return spawn end),   env   = try(function() return env end),
  camera = try(function() return camera end),  world = try(function() return world end),
  chip   = try(function() return chip end),    variables = try(function() return variables end),
}
local function field(o, k) return o[k] end
local function method(o, k, ...) return o[k](o, ...) end
local function plain(o, k, ...) return o[k](...) end
local function callable(f)
  local t = type(f)
  return t == "function" or t == "userdata" or t == "table" or t == "cdata"
end

-- tries the names in order; moves on when a name that never worked fails
local function attempt(store, key, names, obj, how, ...)
  local st = store[key]
  if not st then st = {i = 1, ok = false}; store[key] = st end
  while names[st.i] do
    local nm = names[st.i]
    local got, f = pcall(field, obj, nm)
    if got and callable(f) then
      local ok, a, b, c, d = pcall(how, obj, nm, ...)
      if ok then st.ok = true return true, a, b, c, d end
      if st.ok then return false end
    elseif st.ok then return false end
    st.i = st.i + 1
  end
  return false
end
function A.e(e, key, ...)
  if e == nil then return nil end
  local ok, a, b, c, d = attempt(A.ent, key, ENT_NAMES[key], e, method, ...)
  if ok then return a, b, c, d end
end
function A.m(key, ...)
  local d = MOD_NAMES[key]
  local g = GLOBALS[d[1]]
  if g == nil then return nil end
  local ok, a, b, c = attempt(A.mod, key, d[2], g, plain, ...)
  if ok then return a, b, c end
end
function A.has(key) local s = A.ent[key] return s and s.ok end

local function xy(a, b)
  if type(a) == "number" then return a, b or 0 end
  if a ~= nil then
    local x, y = try(field, a, "x"), try(field, a, "y")
    if type(x) == "number" then return x, y or 0 end
    x, y = try(field, a, 1), try(field, a, 2)
    if type(x) == "number" then return x, y or 0 end
  end
end

-- makes an Entity object from a number or text id
function A.wrap(v)
  if v == nil then return nil end
  local t = type(v)
  if t == "number" or t == "string" then
    if v == 0 or v == "" then return nil end
    v = try(function() return Entity(v) end)
  end
  if v ~= nil and A.valid(v) then return v end
end
function A.valid(e)
  if e == nil then return false end
  local v = A.e(e, "valid")
  if v ~= nil then return v and true or false end
  return (A.pos(e)) ~= nil
end
function A.pos(e) return xy(A.e(e, "pos")) end
function A.setPos(e, x, y) A.e(e, "setpos", x, y) end
function A.setVel(e, x, y) A.e(e, "setvel", x, y) end
function A.vel(e) return xy(A.e(e, "vel")) end
function A.color(e, c, a) A.e(e, "color", c[1], c[2], c[3], a or c[4] or 1) end
function A.key(e)
  local id = A.e(e, "id")
  if id ~= nil then return tostring(id) end
  return tostring(e)
end
function A.name(e) local s = A.e(e, "name") return type(s) == "string" and s:lower() or "" end
function A.destroy(e)
  if not A.valid(e) then return end
  A.e(e, "destroy")
  if A.valid(e) then A.m("gone", e) end
  if A.valid(e) then            -- can't be deleted: hide it
    A.e(e, "collide", false) A.e(e, "freeze", true)
    A.color(e, {0, 0, 0}, 0) A.setPos(e, 0, -900)
  end
end
function A.list(t)
  local out = {}
  if type(t) == "table" then
    for i = 1, #t do local e = A.wrap(t[i]) if e then out[#out + 1] = e end end
  end
  return out
end
function A.log(s) pcall(function() print(s) end) end

---- spawning: the answer arrives in OnSpawned, wrong names are dropped
local ALIAS = {
  human = {"human", "Human", "melon", "Melon"},
  block = {"brick", "Brick", "wooden_box", "wood_box", "box", "Box", "crate", "metal_box", "wood", "stone", "concrete"},
  axe = {"axe", "Axe"}, hammer = {"hammer", "Hammer"}, sword = {"sword", "Sword", "katana"},
  spear = {"spear", "Spear"}, pickaxe = {"pickaxe", "Pickaxe"}, bow = {"bow", "Bow", "crossbow"},
  cannon = {"cannon", "Cannon"},
}
function A.spawn(kind, x, y, cb, arg)
  A.q[#A.q + 1] = {kind = kind, x = x, y = y, cb = cb, arg = arg, n = 0}
end
local function finish(rq, list) rq.cb(list, rq.arg) end
local function failed(rq)
  local st = A.alias[rq.kind]
  st.busy = false
  if st.ok then return finish(rq, nil) end
  if rq.ai == 0 then st.mode = max(st.mode or 1, (rq.mode or 1) + 1)
  elseif st.i == rq.ai then st.i = st.i + 1 end
  insert(A.q, 1, rq)
end
local function succeeded(rq, list)
  local st = A.alias[rq.kind]
  st.ok, st.busy = true, false
  for _, e in ipairs(list) do A.mine[A.key(e)] = true end
  finish(rq, list)
end
local function issue(rq)
  local st = A.alias[rq.kind]
  if not st then st = {i = 1}; A.alias[rq.kind] = st end
  if st.busy then return false end           -- name not proven yet, wait in line
  local rid
  local names = ALIAS[rq.kind]
  local tpl = A.tpl[rq.kind]
  if tpl and not st.noTemplate and A.valid(tpl.e) then   -- copy the item the player wired
    st.mode = st.mode or 1
    if st.mode > 2 then st.noTemplate = true return issue(rq) end
    rid = A.m("clone", st.mode == 1 and tpl.id or tpl.e, rq.x, rq.y)
    if rid == nil or rid == false then st.mode = st.mode + 1 return issue(rq) end
    rq.ai, rq.mode = 0, st.mode
  else
    local nm = names[st.i]
    if not nm then st.dead = true finish(rq, nil) return true end
    rq.ai = st.i
    rid = A.m("create", nm, rq.x, rq.y)
  end
  if rid == nil or rid == false then failed(rq) return true end
  if type(rid) ~= "number" and type(rid) ~= "string" then
    local e = A.wrap(rid)                      -- some versions return the object at once
    if e then succeeded(rq, {e}) return true end
  end
  if not st.ok then st.busy = true end
  rq.t = A.now
  if A.early[rid] ~= nil then
    local l = A.early[rid]; A.early[rid] = nil
    if l and #l > 0 then succeeded(rq, l) else failed(rq) end
  else A.wait[rid] = rq end
  return true
end
function A.dead(kind) local s = A.alias[kind] return s and s.dead end
function A.pump()
  local budget, i, looked = 4, 1, 0
  while budget > 0 and A.q[i] and looked < 30 do
    looked = looked + 1
    local rq = remove(A.q, i)
    if issue(rq) then budget = budget - 1 else insert(A.q, i, rq) i = i + 1 end
  end
  for id, rq in pairs(A.wait) do
    if A.now - rq.t > 4 then A.wait[id] = nil failed(rq) break end
  end
end
function A.onSpawned(id, ents)
  local l = A.list(ents)
  local rq = A.wait[id]
  if rq then
    A.wait[id] = nil
    if #l > 0 then succeeded(rq, l) else failed(rq) end
  else
    A.early[id] = l
  end
end

---- recognizes a wired item by its name (it can be any object in the game)
local WORDS = {
  {"axe", {"axe", "hatchet"}, "pickaxe"}, {"pickaxe", {"pickaxe", "pick"}},
  {"hammer", {"hammer", "wrench", "crowbar", "mallet"}},
  {"sword", {"sword", "knife", "katana", "machete", "blade", "dagger", "saber"}},
  {"spear", {"spear", "pike", "lance", "halberd", "trident"}},
  {"bow", {"bow", "gun", "pistol", "rifle", "shotgun", "revolver", "smg", "ak", "m4", "m16", "uzi", "sniper"}},
  {"cannon", {"cannon", "bazooka", "rpg", "launcher", "mortar", "minigun"}},
  {"wood", {"wood", "plank", "log", "crate", "chair", "table"}},
  {"stone", {"stone", "brick", "concrete", "rock", "tile"}},
  {"ore", {"metal", "iron", "steel", "ore", "gold", "copper", "rail"}},
  {"food", {"apple", "food", "bread", "burger", "pumpkin", "banana", "meat"}},
}
local MATERIAL = {wood = true, stone = true, ore = true, food = true}
local LIVING = {"human", "melon", "npc", "zombie", "person", "skeleton", "soldier", "man", "mutant"}
local function word(s, w)      -- short names only count as whole words
  if #w > 3 then return s:find(w, 1, true) ~= nil end
  return (" " .. s:gsub("[^%a%d]", " ") .. " "):find(" " .. w .. " ", 1, true) ~= nil
end
function A.classify(s)
  for _, d in ipairs(WORDS) do
    if not (d[3] and s:find(d[3], 1, true)) then
      for _, w in ipairs(d[2]) do if word(s, w) then return d[1] end end
    end
  end
end
function A.isLiving(e, s)
  if A.classify(s) then return false end
  for _, w in ipairs(LIVING) do if word(s, w) then return true end end
  return A.e(e, "alive") == true
end

---- time: the game's own value, else measured with the clock, else TPS
function A.clock()
  A.ticks = A.ticks + 1
  local d = A.m("dt")
  if type(d) == "number" and d > 0.001 and d < 0.5 then A.step = d
  elseif not A.calibrated then
    local s = try(function() return os.time() end)
    if type(s) == "number" then
      if not A.sec then A.sec = s
      elseif s ~= A.sec then
        A.sec = s
        if not A.t0 then A.t0, A.k0 = s, A.ticks
        elseif s - A.t0 >= 3 then
          A.step = U.clamp((s - A.t0) / (A.ticks - A.k0), 0.005, 0.2)
          A.calibrated = true
        end
      end
    end
  end
  A.now = A.now + A.step
  return A.step
end

---- diagnostics: which game functions were found and which are missing
function A.report()
  local yes, no = {}, {}
  local function look(store, names, mod)
    for k, st in pairs(store) do
      local list = mod and names[k][2] or names[k]
      if st.ok then yes[#yes + 1] = (mod and names[k][1] .. "." or "") .. list[st.i] else no[#no + 1] = k end
    end
  end
  look(A.ent, ENT_NAMES) look(A.mod, MOD_NAMES, true)
  for k, st in pairs(A.alias) do
    if st.ok then yes[#yes + 1] = "spawn:" .. k .. "=" .. (ALIAS[k][st.i] or "?") else no[#no + 1] = "spawn:" .. k end
  end
  table.sort(yes) table.sort(no)
  return "FOUND: " .. concat(yes, " ") .. " | MISSING: " .. concat(no, " ")
end

---- scene scan (if the game allows it)
function A.scan(x, y, r)
  local t = A.m("all")
  if type(t) ~= "table" then t = A.m("near", x, y, r) end
  return A.list(t)
end

---------------------------------------------------------------- world
local W = {
  t = 0, speed = 1, awake = false, cx = 0, gy = nil, bs = 1,
  npcs = {}, nodes = {}, towns = {}, nations = {}, rel = {}, ground = {},
  chron = {}, uid = 0, creator = 0, warsEver = 0, chat = "", event = "", seen = {},
}
function W.id() W.uid = W.uid + 1 return W.uid end
function W.groundAt(x)
  local b = floor(x / 3)
  for d = 0, 12 do
    local g = W.ground[b - d] or W.ground[b + d]
    if g then return g end
  end
  return W.gy or 0
end

---- block pool: destroyed blocks are reused
local P = {free = {}, n = 0, rubble = {}}
function P.set(e, x, y, c, a)
  if P.scaled[e] then A.e(e, "scale", 1, 1) P.scaled[e] = nil end
  A.e(e, "collide", false)
  A.setPos(e, x, y)
  A.setVel(e, 0, 0)
  A.e(e, "rot", 0)
  A.e(e, "freeze", true)
  A.color(e, c, a)
end
function P.take(x, y, c, cb, arg)
  while #P.free > 0 do
    local e = remove(P.free)
    if A.valid(e) then P.set(e, x, y, c) cb(e, arg) return true end
    P.n = P.n - 1
  end
  if P.n >= CFG.MAX_BLOCKS or A.dead("block") then return false end
  P.n = P.n + 1
  A.spawn("block", x, y, function(l)
    local e = l and l[1]
    if not e then P.n = P.n - 1 cb(nil, arg) return end
    if not P.sized then
      P.sized = true
      local w = xy(A.e(e, "size"))
      if CFG.BLOCK > 0 then W.bs = CFG.BLOCK
      elseif w and w > 0.1 and w < 4 then W.bs = w end
    end
    P.set(e, x, y, c) cb(e, arg)
  end)
  return true
end
function P.give(e)
  if not A.valid(e) then P.n = P.n - 1 return end
  P.set(e, 0, (W.gy or 0) - 60, {0, 0, 0}, 0)
  P.free[#P.free + 1] = e
end
function P.crumble(e, dir)
  if not A.valid(e) then P.n = P.n - 1 return end
  A.e(e, "freeze", false) A.e(e, "collide", true)
  A.setVel(e, dir * (1 + rnd() * 3), 2 + rnd() * 3)
  P.rubble[#P.rubble + 1] = {e = e, t = A.now + 5 + rnd() * 3}
end
function P.sweep()
  for i = #P.rubble, 1, -1 do
    if A.now > P.rubble[i].t then P.give(P.rubble[i].e) remove(P.rubble, i) end
  end
end
---------------------------------------------------------------- names
local T = {}
function T.a(s) return (s:find("^[aeiouAEIOU]") and "an " or "a ") .. s end
local NAMES = {"Adam","Alice","Amber","Archie","Ash","Aurora","Blake","Brooke","Caleb","Charlie","Chloe","Clara","Daisy","Dylan",
  "Edith","Eleanor","Elliot","Emma","Ethan","Finn","Flora","Frank","George","Grace","Hannah","Harry","Hazel","Henry","Iris","Isaac",
  "Ivy","Jack","Jasper","Jude","Leo","Lily","Logan","Lucy","Mason","Max","Milo","Nora","Oliver","Olive","Oscar","Owen","Penny",
  "Quinn","Riley","River","Robin","Rose","Rowan","Ruby","Sam","Scarlett","Theo","Violet","Willow","Zoe"}
local PLACE = {"Oak","River","Stone","Ash","Raven","Silver","Iron","Wolf","Winter","Amber","High","Green","Black","Bright","Storm","Elm","Fox","Maple"}
local PLACE2 = {"ford","ton","bury","haven","wick","dale","bridge","field","port","brook","cliff","gate"}
local LAND = {"Alb","Nor","Val","Mer","Cal","Bram","Est","Dun","Kess","Thal","Wes","Ard","Lor","Cor"}
local LAND2 = {"oria","land","mark","ovia","avia","enia","gard","mere"}
local TOOL1 = {"Storm","Night","Sun","Bone","Star","Frost","Thunder","Quick","Grim","Wild","Moon","Ember","Iron","Dawn"}
local TOOL2 = {"biter","fang","breaker","song","maker","strike","edge","heart","hand","wing","claw","spark"}
function T.person(used)
  for _ = 1, 60 do local n = U.pick(NAMES) if not used[n] then used[n] = true return n end end
  for i = 2, 99 do                              -- everyone is taken: "Ruby II", "Leo III" ...
    local n = U.pick(NAMES) .. " " .. (({[2]="II",[3]="III",[4]="IV",[5]="V",[6]="VI",[7]="VII",[8]="VIII",[9]="IX"})[i] or tostring(i))
    if not used[n] then used[n] = true return n end
  end
  return "Nameless"
end
local function fresh(list, a, b)                -- a name no other town or country has
  local n
  for _ = 1, 30 do
    n = U.pick(a) .. U.pick(b)
    local taken = false
    for _, o in ipairs(list) do if o.name == n then taken = true end end
    if not taken then break end
  end
  return n
end
function T.town() return fresh(W.towns, PLACE, PLACE2) end
function T.land() return fresh(W.nations, LAND, LAND2) end
function T.word() return U.pick(TOOL1) .. U.pick(TOOL2) end

local KIND = {wood="wood", stone="stone", ore="ore", fiber="fiber", food="food", brick="bricks", metal="metal"}
local TOOL = {axe="axe", hammer="hammer", spear="spear", bow="bow", pickaxe="pickaxe", sword="sword", cannon="cannon", engine="engine"}
local TECH = {fire="fire", blade="sharp stone", axe="the axe", hammer="the hammer", rope="rope", spear="the spear", bow="the bow",
  brick="bricks", metal="metal casting", pickaxe="the pickaxe", sword="the sword", seed="farming", gear="gears", forge="the workshop",
  arch="arches", cannon="the cannon", engine="the engine", flag="banners"}
local PARTNAME = {fire="fire", blade="sharp stone", rope="rope", gear="gears", brick="bricks", metal="metal"}
local BUILD = {hut="hut", house="house", farm="farm", workshop="workshop", tower="tower", wall="wall",
  townhall="town hall", castle="castle", factory="factory", monument="Cube Monument"}
local ERAS = {"First Age","Stone Age","Fire Age","Metal Age","Age of Kingdoms","Machine Age"}

---- conversation templates
local L = {
  hello = {"Hi {o}, I'm {n}.", "Hello {o}! My mind is so clear today.", "Hey {o}, good to see you.", "{o}, come and talk with me."},
  hello2 = {"Hi {o}!", "Hello {o}, nice to meet you.", "I was looking for you, {o}.", "Welcome, {o}."},
  site = {"I found {k} on the {d}, about {m} meters away.", "If you need {k}, look to the {d}, {m} meters.", "Keep in mind: there is {k} on the {d}."},
  site2 = {"I'll remember that.", "Thanks, I'll check it out.", "I didn't know that place!", "Got it, I won't forget."},
  tech = {"Let me teach you something: {t}.", "I tried it and it worked: {a} plus {b} gives you {t}.", "I figured out {t}, watch me."},
  tech2 = {"Incredible, I can do it too!", "So that's how it's done.", "We should tell everyone.", "I see, let me try it as well."},
  skill = {"One thing I noticed about {w}: it works when you don't rush.", "Come, I'll show you how {w} is done.", "I made many mistakes, but I learned {w}."},
  skill2 = {"That opened my eyes.", "I'll do it that way too.", "I learn so much from you."},
  grudge = {"{e} hit me, and I haven't forgotten.", "Don't trust {e}.", "{e} had better stay away from me."},
  grudge2 = {"I'll keep that in mind.", "Maybe there was a reason?", "I haven't heard good things about {e} either."},
  friend = {"{e} is a good person, they helped me.", "I like working with {e}."},
  friend2 = {"I like them too.", "I'd like to meet them.", "If you trust them, so do I."},
  hungry = {"I'm so hungry, we need to find food.", "Let's get some food before anything else."},
  hungry2 = {"I'm hungry too.", "We should build a farm.", "Hold on a little, we'll find some."},
  war = {"We are at war with {c}, be careful.", "This war is hard, but {s} will not fall.", "I wish we could talk to {c}."},
  war2 = {"I'm with you.", "This war should end.", "My weapon is ready.", "I haven't forgotten the ones we lost."},
  peace = {"The peace with {c} is holding, that's good.", "Trading with {c} helps us."},
  peace2 = {"I hope it stays that way.", "Peace pays better.", "Let's keep the walls strong anyway."},
  plan = {"We're building a {b} for {s}, give us a hand.", "Our next job is the {b}.", "Once the {b} is done, {s} will grow."},
  plan2 = {"I'll bring materials.", "Let's start right away.", "I'll carry, you place."},
  invent = {"I call my new tool the {i}. I designed it myself!", "The {i} works much better than the old one."},
  invent2 = {"Make one for me too.", "How did you come up with that?", "Are you a genius?"},
  cube = {"When the cube rose, I suddenly started to think. You too?", "What was there before the cube, do you remember?", "The cube is gone, but it left something in our minds."},
  cube2 = {"First it was dark, then there was light.", "I don't remember, as if I never was.", "Maybe it will come back.", "I think it is testing us."},
  hand = {"An invisible hand lifted me, I swear.", "Someone is up there, watching us.", "Sometimes something pulls me and I can't see it."},
  hand2 = {"It happened to me too!", "Could it be the Creator?", "Don't be afraid, maybe it's only playing."},
  past = {"I'll never forget day {x}: {y}.", "I still think about it: {y}."},
  past2 = {"How could I forget.", "It feels like yesterday.", "A lot changed that day."},
  era = {"We live in the {z} now, that was quick.", "Our children will be smarter than us."},
  era2 = {"We're only getting started.", "I wonder what tomorrow brings."},
  sad = {"{e} is gone. I miss them.", "I couldn't do anything for {e}."},
  sad2 = {"We won't forget them.", "I'm sorry for your loss.", "Let's carve their name somewhere."},
  bump = {"It almost worked, I'll try again.", "I nearly had it!", "My hands aren't skilled enough yet."},
  wake = {"I think, therefore I am.", "Everything just became clear.", "First food, then shelter. That's the plan.", "The cube gave us minds, let's not waste them.",
    "If we work together, we can build a city here.", "Let's look around: where are the stone, wood and food?", "I know how to use these hands. Let's begin.", "So this is the world. There is so much to understand."},
  recall = {"I remember... I have lived before.", "I know this place!", "My memories are back."},
  fight = {"This is for {s}!", "Stand back!", "Leave us alone!"},
  hurt = {"Who did that?", "Ouch! I won't forget this."},
  gift = {"Something fell from the sky! Is it for us?", "The Creator sent us a gift.", "Look, we can use this!"},
  yes = {"The Creator has spoken, let's listen.", "I heard you: {q}.", "As you wish."},
  no = {"I don't trust you, voice in the sky.", "No. I make my own decisions.", "I haven't forgotten the day you threw me around."},
}
local WORK = {gather="gathering", build="building", fight="fighting", craft="crafting"}
-- made by tools/train.py: 6 + 22 generations, about 26880 minds. Do not edit by hand.
local BRAIN = {
  eat = {-0.43, 2.89, -0.00, -0.05, 0.61, -0.05, 0.08, 0.32, -0.13, 0.01, -0.19, -0.19, 0.08, -0.52, -0.29, 0.17},
  rest = {-0.11, 0.02, 2.08, -0.78, 0.38, -0.04, 0.40, 0.03, 0.29, -0.40, 0.08, -0.32, -0.08, 0.02, 0.53, -0.19},
  wood = {0.04, -0.14, -0.06, -0.13, -0.22, 0.11, 1.67, -0.23, -0.02, -0.17, -0.07, 0.15, 0.24, 0.09, -0.28, -0.32},
  stone = {0.24, -0.29, 0.16, -0.11, 0.09, -0.14, -0.19, 1.26, -0.11, 0.12, -0.05, 0.19, -0.38, 0.42, 0.11, -0.05},
  ore = {0.17, -0.07, -0.26, 0.16, 0.00, 0.02, -0.20, -0.18, 0.06, 0.73, 0.39, -0.15, -0.13, 0.10, -0.29, -0.05},
  fiber = {0.13, 0.06, -0.70, 0.60, 0.32, -0.29, -0.11, 0.55, -0.26, 0.24, 1.20, -0.17, -0.31, 0.24, -0.14, -0.33},
  food = {-0.09, 1.26, 0.16, 0.13, -0.04, 0.22, -0.57, -0.26, 1.68, 0.00, -0.10, 0.44, -0.17, 0.10, 0.17, 0.15},
  explore = {-0.60, 0.04, 0.12, -0.08, -0.03, -0.25, -0.14, -0.46, -0.02, -0.59, -0.43, 0.79, -0.06, 0.48, -0.19, 0.09},
  experiment = {-0.01, 0.11, -0.04, 0.02, 0.24, 0.36, 0.15, -0.13, -0.34, -0.12, -0.23, -0.10, 0.40, 0.43, 1.30, 0.00},
  craft = {-0.10, 0.08, -0.15, 0.20, 0.17, -0.02, 0.16, 0.16, 0.44, -0.76, 0.09, 0.15, -0.33, 0.15, -0.05, -0.30},
  invent = {0.30, -0.23, 0.80, 0.11, 0.12, -0.06, 0.04, 0.60, 0.40, 0.32, 0.78, -0.07, 0.89, 0.15, 0.15, 0.08},
  build = {0.68, 0.11, 0.15, -0.09, 0.02, -0.47, 0.36, 0.24, 0.65, 0.37, 0.40, 0.61, 0.02, -0.33, 0.21, 1.36},
  chat = {0.09, 0.17, 0.35, 0.27, 0.02, 0.67, -0.04, -0.13, -0.47, -0.15, -0.10, -0.33, 0.35, -0.25, -0.06, 0.13},
  fight = {-0.94, -0.08, -0.08, 0.76, -1.80, -0.19, 0.17, -0.09, 0.29, -0.34, -0.52, 0.17, -0.28, 0.80, 0.27, 0.12},
  flee = {-0.56, 0.15, -0.25, 1.43, 1.17, 0.41, -0.02, 0.36, -0.10, 0.19, 0.31, -0.19, 0.31, 0.18, 0.27, 0.12},
  guard = {-0.16, 0.34, 0.33, 0.18, -0.08, 0.23, 0.00, 0.06, -0.23, -0.33, -0.43, 0.19, -0.39, 0.81, 0.26, 0.34},
  move = {-0.28, 0.13, -0.20, -0.16, 0.33, 0.00, -0.18, 0.54, 0.13, 0.27, 0.11, 0.19, 0.03, 0.06, 0.10, 0.13},
  idle = {-1.03, 0.09, 0.07, -0.27, 0.17, -0.14, -0.17, -0.59, -0.31, -0.37, 0.04, -0.23, 0.00, -0.19, 0.03, -0.37},
}
---------------------------------------------------------------- mind
-- Every NPC has its own small learning network: weights for 16 inputs x 18 actions.
-- When an action ends its reward is computed and the weights are updated (SARSA).
-- They replay recent experiences while sleeping and learn from each other by talking.
local M = {}
local FEATS = {"bias","hunger","tired","threat","hurt","lonely","lwood","lstone","lfood","lore","lfiber",
  "tool","home","war","curious","project"}
local NF = #FEATS
local ACTS = {"eat","rest","wood","stone","ore","fiber","food","explore","experiment","craft","invent",
  "build","chat","fight","flee","guard","move","idle"}
-- hand-written instinct: where the training of BRAIN starts (tools/train.py)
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
M.brain = BRAIN                      -- the mind the cube gives: weights evolved beforehand with tools/train.py
M.sigma = 0.06                       -- small differences between people
M.START = 8                          -- experience that comes with it; it only grows from here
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
-- action done: hold the reward minus the price of the time spent (what else could it have earned?)
function M.reward(n, r)
  local tau = max(1, n.job and n.job.t or 1)
  n.total = (n.total or 0) + r
  n.rr, n.rt = n.rr * 0.97 + r * 0.03, n.rt * 0.97 + tau * 0.03
  n.pend = {n.phi, n.act, U.clamp(r - n.rr / n.rt * tau, -2.5, 3)}
  n.cnt[n.act] = n.cnt[n.act] + 1
end
-- learn the held experience once the next action is chosen (SARSA: only actions that are really possible count)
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
function M.dream(n)                  -- replay during sleep
  if not M.learn or #n.xp == 0 then return end
  local x = U.pick(n.xp)
  M.update(n, x[1], x[2], x[3] + M.GAMMA * M.q(n, x[5], x[4]), 0.5)
end
function M.imitate(n, o, trust)      -- learning from an expert
  local best, gap
  for _, a in ipairs(ACTS) do
    local g = o.cnt[a] - n.cnt[a] * 1.3
    if g > 2 and (not gap or g > gap) then best, gap = a, g end
  end
  if not best then return end
  local k = (0.1 + 0.3 * trust) * (0.7 + 0.6 * o.skill.speech)   -- good speakers teach well
  for i = 1, NF do n.w[best][i] = U.lerp(n.w[best][i], o.w[best][i], k) end
  return best
end

---- memories: the least important ones fade with time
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
function M.feel(n, id, d)            -- trust / grudge toward people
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
-- intelligence only grows: newcomers start at the community's level, the dead leave their knowledge behind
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
  local list, sum = {}, 0                       -- knows as many discoveries as the average, most common first
  for t, v in pairs(kn) do list[#list + 1] = {t, v} sum = sum + v end
  table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  for i = 1, #list do if U.count(n.know) * c < sum then n.know[list[i][1]] = true end end
  for t in pairs(town and town.know or {}) do n.know[t] = true end
end
function M.inherit(d)                -- from the dead to those who remain
  for _, o in ipairs(W.npcs) do
    if o ~= d and not o.dead and ((d.home and o.home == d.home) or (o.bond[d.id] or 0) > 0.3) then
      for k, v in pairs(d.skill) do o.skill[k] = max(o.skill[k], U.lerp(o.skill[k], v, 0.6)) end
      for k, v in pairs(d.cnt) do o.cnt[k] = max(o.cnt[k], floor(U.lerp(o.cnt[k], v, 0.6))) end
      for t in pairs(d.know) do o.know[t] = true end
    end
  end
end

---- senses: reduces the world to 16 numbers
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

---- knowledge: nobody is told the recipes, they are found by trying
local RAW = {"wood", "stone", "ore", "fiber", "food"}
local PART = {"fire", "blade", "rope", "gear", "brick", "metal"}
local RECIPES = {
  ["wood+wood"]="fire", ["stone+stone"]="blade", ["blade+wood"]="axe", ["stone+wood"]="hammer",
  ["fiber+fiber"]="rope", ["blade+rope"]="spear", ["rope+wood"]="bow", ["fire+stone"]="brick",
  ["fire+ore"]="metal", ["metal+wood"]="pickaxe", ["blade+metal"]="sword", ["fiber+food"]="seed",
  ["metal+metal"]="gear", ["brick+fire"]="forge", ["brick+brick"]="arch", ["fire+gear"]="cannon",
  ["gear+metal"]="engine", ["fiber+rope"]="flag",
}
-- hard discoveries need skill: required crafting level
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
function M.can(n, x)                 -- has the material / knows this part
  if KIND[x] and x ~= "brick" and x ~= "metal" then return M.stock(n, x) >= 1 end
  return n.know[x]
end
function M.untried(n)                -- pick a mix nobody tried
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
  M.remember(n, "tech", (from and ("I learned " .. TECH[t] .. " from " .. from) or ("I discovered " .. TECH[t])), 2)
  return true
end

---- tool design: a "gene" with four traits; the best shape is hidden and approached by trial and error
local IDEAL = {gather = {0.62, 0.35, 0.8, 0.5}, build = {0.4, 0.75, 0.2, 0.7}, fight = {0.8, 0.45, 0.95, 0.3}}
function M.power(base, use, g)
  local d = 0
  for i = 1, 4 do d = d + (g[i] - IDEAL[use][i]) ^ 2 end
  return base * (0.9 + 0.9 * max(0, 1 - d * 1.6))
end
---------------------------------------------------------------- event log
function W.tell(s, big)
  W.event = s
  A.log("* " .. s)
  if big then
    W.chron[#W.chron + 1] = {d = W.day(), s = s}
    if #W.chron > 30 then remove(W.chron, 1) end
  end
end
function W.day() return floor(W.t / 120) + 1 end
function W.say(n, key, v, force)
  v = v or {}
  v.n = n.name
  v.s = v.s or (n.home and n.home.name) or "our home"
  local s = U.fill(U.pick(L[key]), v)
  M.practice(n, "speech", 0.02)
  if force or A.now - (W.lastSay or -9) > 0.7 then
    W.lastSay = A.now
    W.chat = n.name .. ": " .. s
    A.log("[" .. n.name .. "] " .. s)
  end
end

---------------------------------------------------------------- body
local B = {}
function B.attach(n, e)
  local root = A.wrap(A.e(e, "root")) or e
  n.root, n.parts = root, {root}
  local keys = {[A.key(root)] = true}
  for _, x in ipairs({e}) do local k = A.key(x) if not keys[k] then keys[k] = true n.parts[#n.parts + 1] = x end end
  for _, c in ipairs(A.list(A.e(root, "kids"))) do
    local k = A.key(c)
    if not keys[k] then keys[k] = true n.parts[#n.parts + 1] = c end
  end
  for k in pairs(keys) do W.seen[k] = true end
  local x, y = A.pos(root)
  n.x, n.y, n.bx = x or 0, y or 0, x or 0
  local low = n.y
  for _, p in ipairs(n.parts) do local _, py = A.pos(p) if py and py < low then low = py end end
  n.foot = max(0.4, n.y - low + 0.25)
  n.nh = A.e(root, "hp")
  if type(n.nh) ~= "number" or n.nh <= 0 then n.nh = nil end
  n.nhLast = n.nh
end
function B.tint(n, c, a) for _, p in ipairs(n.parts) do A.color(p, c, a) end end
function B.shift(n, dx, dy)
  for _, p in ipairs(n.parts) do
    local x, y = A.pos(p)
    if x then A.setPos(p, x + dx, y + dy) A.setVel(p, 0, 0) end
  end
end
function B.push(n, vx, vy)
  for _, p in ipairs(n.parts) do
    if vy == nil then
      local _, cy = A.vel(p)
      A.setVel(p, vx, cy or n.vy or 0)
    else A.setVel(p, vx, vy) end
  end
end
-- once per tick: read the body and notice outside effects (the player's hand, damage)
function B.read(n)
  if not A.valid(n.root) then return false end
  local x, y = A.pos(n.root)
  if not x then return false end
  if n.moved then n.moved = nil n.y = y n.still = -1
  elseif abs(x - n.bx) > 1.3 or y - n.y > 1.6 then
    n.lift = (n.lift or 0) + 1
    if A.now - (n.handT or -99) > 12 then
      n.handT = A.now
      W.creator = U.clamp(W.creator - 0.02, -1, 1)
      M.remember(n, "hand", "an invisible hand threw me", 2.5)
      n.god = U.clamp(n.god - 0.08 + n.tr.kind * 0.06, -1, 1)
      W.say(n, "hand")
    end
  end
  n.vy = U.clamp((y - n.y) / A.step, -12, 6)      -- if velocity can't be read, get the fall from positions
  n.x, n.y, n.bx = x, y, x
  if n.nh then
    local h = A.e(n.root, "hp")
    if type(h) == "number" then
      local drop = (n.nhLast - h) / n.nh * 100
      n.nhLast = h
      if drop > 3 then
        n.hp = n.hp - drop
        local by = n.hitT and W.t - n.hitT < 1.5
        if not by then
          n.god = U.clamp(n.god - drop / 80, -1, 1)
          M.remember(n, "hurt", "I felt a pain that came from the sky", 2)
          W.say(n, "hurt")
        end
      end
      if h <= 0 then n.hp = 0 end
    end
  end
  if A.has("alive") and A.e(n.root, "alive") == false then n.hp = 0 end
  local b = floor(x / 3)
  local g = y - n.foot
  local old = W.ground[b]
  n.still = abs(g - (n.lastG or 1e9)) < 0.03 and (n.still or 0) + 1 or 0     -- don't measure in the air
  if n.still >= 5 then W.ground[b] = old and U.lerp(old, g, g < old and 0.5 or 0.05) or g end
  n.lastG = g
  if not W.gy then W.gy = g end
  if y < W.groundAt(x) - 25 then B.shift(n, W.cx - x, W.groundAt(W.cx) + n.foot + 1 - y) n.moved = true end
  return true
end
-- walk to the goal: physics at low speeds, sliding when fast-forwarding
function B.drive(n, dt)
  local S = W.speed
  if n.goal and n.hp > 0 then
    local dx = n.goal - n.x
    n.dir = U.sign(dx)
    if S <= 3 and abs(n.x - n.bx) < 1e-6 then
      local v = CFG.WALK * (1 - 0.35 * (1 - n.energy)) * S * U.sign(dx) * min(1, abs(dx) * 2)
      n.gait = (n.gait or 0) + dt * 9 * S
      B.push(n, v, sin(n.gait) > 0.93 and 1.3 or nil)
      -- stuck: jump, and learn where the obstacle is
      local b = floor(n.x / 2)
      if abs(n.x - (n.sx or 1e9)) < 0.03 * S then n.stuck = (n.stuck or 0) + dt else n.stuck = 0 end
      n.sx = n.x
      if n.stuck > 0.6 or ((n.jump[b] or 0) > 0 and A.now - (n.jt or 0) > 1.2) then
        if n.stuck > 0.6 then n.jump[b] = min(5, (n.jump[b] or 0) + 1) end
        B.push(n, v * 1.2, 5.5)
        n.jt = A.now
        n.stuck = n.stuck > 0.6 and n.stuck - 1.1 or 0
        n.tries = (n.tries or 0) + 1
        if n.tries > 6 then B.shift(n, U.sign(dx) * 1.2, 0.8) n.moved = true n.tries = 0 end
      end
    end
  end
  if abs(n.x - n.bx) > 1e-6 then             -- fast-forward: move the body to where the mind is
    local dy = W.groundAt(n.x) - W.groundAt(n.bx)
    B.shift(n, n.x - n.bx, dy)
    n.y, n.bx, n.moved = n.y + dy, n.x, true
  end
  -- the tool in hand
  local t = n.toolEnt
  if t then
    if A.valid(t) then
      n.swing = max(0, (n.swing or 0) - dt * 4)
      A.setPos(t, n.x + n.dir * (0.5 + 0.3 * n.swing), n.y + 0.15 + 0.35 * n.swing)
      A.e(t, "rot", n.dir * (25 - 80 * n.swing))
    else n.toolEnt = nil end
  end
end
function B.walk(n, x, tol)                    -- true on arrival
  tol = tol or 0.7
  x = U.clamp(x, W.cx - CFG.WORLD_R, W.cx + CFG.WORLD_R)
  local dx = x - n.x
  if abs(dx) <= tol then n.goal = nil return true end
  n.goal = x
  if W.speed > 3 then
    n.dir = U.sign(dx)
    n.x = n.x + U.sign(dx) * min(abs(dx), CFG.WALK * (1 - 0.35 * (1 - n.energy)) * W.sub)
  end
  return false
end
-- show the tool in hand
function B.hold(n, tool)
  if n.holding == tool then return end
  n.holding = tool
  local kind, mine = tool.kind, tool.ent
  if n.toolEnt and n.toolEnt ~= mine then
    if n.toolOwn then A.destroy(n.toolEnt) else P.give(n.toolEnt) end
    n.toolEnt = nil
  end
  if mine then n.toolEnt, n.toolOwn = mine, true return end
  local function got(e, own)
    if not e then return end
    if n.dead or n.holding ~= tool then if own then A.destroy(e) else P.give(e) end return end
    A.e(e, "collide", false) A.e(e, "freeze", true)
    if n.home then A.color(e, U.shade(W.colorOf(n.home), 0.25)) end
    n.toolEnt, n.toolOwn = e, own
  end
  local function block() P.take(n.x, n.y, {0.6, 0.6, 0.65}, function(e) if e then A.e(e, "scale", 0.25, 0.9) P.scaled[e] = true end got(e, false) end) end
  if A.dead(kind) or not ALIAS[kind] then return block() end
  A.spawn(kind, n.x, n.y + 0.4, function(l) if l and l[1] then got(l[1], true) else block() end end)
end
function U.shade(c, k) return {U.lerp(c[1], 1, k), U.lerp(c[2], 1, k), U.lerp(c[3], 1, k)} end

---------------------------------------------------------------- resources
local NODE = {
  wood  = {c = {0.36, 0.23, 0.12}, top = {0.18, 0.5, 0.2}, max = 14, grow = 0.10},
  stone = {c = {0.5, 0.5, 0.53}, max = 16, grow = 0.07},
  ore   = {c = {0.75, 0.45, 0.2}, max = 12, grow = 0.05},
  fiber = {c = {0.55, 0.75, 0.3}, max = 10, grow = 0.10},
  food  = {c = {0.8, 0.2, 0.25}, max = 14, grow = 0.13},
}
function W.addNode(kind, x)
  local d = NODE[kind]
  local nd = {id = W.id(), kind = kind, x = x, amt = d.max, max = d.max, ents = {}}
  W.nodes[#W.nodes + 1] = nd
  local g = W.groundAt(x)
  P.take(x, g + W.bs / 2, d.c, function(e) if e then nd.ents[#nd.ents + 1] = {e, d.c, 0.5} end end)
  if d.top then P.take(x, g + W.bs * 1.5, d.top, function(e) if e then nd.ents[#nd.ents + 1] = {e, d.top, 1.5} end end) end
  return nd
end
function W.seedNodes()
  local kinds = {"wood","food","stone","fiber","ore","wood","stone","food","ore","fiber","wood","food"}
  local n = #kinds
  for i, k in ipairs(kinds) do
    local side = i % 2 == 0 and 1 or -1
    local d = 5 + floor((i - 1) / 2) * (CFG.WORLD_R - 9) / (n / 2 - 1)
    W.addNode(k, W.cx + side * d + U.gauss())
  end
end
function W.growNodes(dt)
  for i = #W.nodes, 1, -1 do
    local nd = W.nodes[i]
    if nd.loose then
      if nd.amt <= 0 or not A.valid(nd.ent) then remove(W.nodes, i)
      else nd.x = (A.pos(nd.ent)) or nd.x end
    else
      nd.amt = min(nd.max, nd.amt + NODE[nd.kind].grow * dt)
      local lvl = floor(nd.amt / nd.max * 4)
      if lvl ~= nd.lvl then
        nd.lvl = lvl
        for _, p in ipairs(nd.ents) do A.color(p[1], p[2], 0.25 + 0.75 * nd.amt / nd.max) end
      end
    end
  end
end
function W.node(id) for _, nd in ipairs(W.nodes) do if nd.id == id then return nd end end end

---------------------------------------------------------------- towns
local S = {}
-- rows from top to bottom: w wood r roof d door s stone/brick g window m metal f crop F flag k cube
local PLAN = {
  hut      = {rows = {" r ", "www", "wdw"}, house = 4},
  house    = {rows = {" rr ", "rrrr", "sgsg", "sdss"}, house = 6, need = "brick"},
  farm     = {rows = {"ffff"}, need = "seed", food = 0.16},
  workshop = {rows = {"rrr", "sgs", "sds"}, need = "forge"},
  wall     = {rows = {"s", "s", "s"}, need = "hammer", def = 0.12},
  tower    = {rows = {"sFs", "sgs", " s ", " s "}, need = "brick", def = 0.25},
  townhall = {rows = {"  F  ", " rrr ", "rgsgr", "ssdss"}, need = "hammer"},
  castle   = {rows = {"s F s", "sssss", "sgsgs", "ssdss"}, need = "arch", def = 0.45, house = 5},
  factory  = {rows = {"m  m", "mmmm", "mgdm"}, need = "engine"},
  monument = {rows = {"k", "s", "s"}},
}
local MATS = {w={"wood"}, r={"wood"}, d={"wood"}, s={"brick","stone"}, g={"stone"}, m={"metal"},
  f={"fiber"}, F={"fiber","wood"}, k={"ore","stone"}}
local PAINT = {w={0.55,0.36,0.2}, d={0.25,0.15,0.08}, s={0.62,0.6,0.58}, g={0.6,0.85,0.95}, m={0.45,0.5,0.58},
  f={0.75,0.75,0.25}, k={0.62,0.25,0.95}}
local COLORS = {{0.85,0.22,0.2},{0.2,0.45,0.9},{0.95,0.7,0.15},{0.25,0.7,0.35},{0.65,0.3,0.8},{0.95,0.5,0.2},{0.2,0.75,0.75}}

function W.colorOf(s) return s.nat and s.nat.col or s.col end
function S.paint(s, ch)
  if ch == "F" then return W.colorOf(s) end
  if ch == "r" then local c = W.colorOf(s) return {c[1] * 0.7, c[2] * 0.7, c[3] * 0.7} end
  return PAINT[ch]
end
function S.found(n, x, nat)
  local s = {id = W.id(), name = T.town(), x = x, l = x - 1.5, r = x + 1.5, pop = 0, know = {}, tried = {}, blds = {}, ruins = {},
    stock = {wood = 0, stone = 0, ore = 0, fiber = 0, food = 3, brick = 0, metal = 0}, design = {}, born = W.t,
    col = COLORS[W.uid % #COLORS + 1], nat = nat, level = 1}
  W.towns[#W.towns + 1] = s
  S.join(n, s)
  W.tell(n.name .. " founded " .. s.name .. ".", true)
  M.remember(n, "found", "I founded " .. s.name, 5)
  return s
end
function S.join(n, s)
  if n.home and n.home ~= s then n.home.pop = n.home.pop - 1 end
  if n.home ~= s then s.pop = s.pop + 1 end
  n.home = s
  B.tint(n, U.shade(W.colorOf(s), 0.55))
end
function S.near(x, r)
  local best, bd
  for _, s in ipairs(W.towns) do local d = abs(s.x - x) if d < (r or 1e9) and (not bd or d < bd) then best, bd = s, d end end
  return best, bd
end
function S.has(s, bp) local c = 0 for _, b in ipairs(s.blds) do if b.bp == bp then c = c + 1 end end return c end
function S.sum(s, f) local v = 0 for _, b in ipairs(s.blds) do v = v + (PLAN[b.bp][f] or 0) end return v end
function S.plot(s, w)                          -- find an empty plot
  for i, r in ipairs(s.ruins) do if r.w >= w then remove(s.ruins, i) return r.x end end
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R or b > W.cx + CFG.WORLD_R then return false end
    for _, o in ipairs(W.towns) do if o ~= s and a < o.r + 1 and b > o.l - 1 then return false end end
    return true
  end
  local gap = 0.8
  local L1, R1 = s.l - gap - w, s.r + gap
  local left = (s.x - s.l) <= (s.r - s.x)
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then s.l = L1 return L1 end
    if not left and free(R1, R1 + w) then s.r = R1 + w return R1 end
    left = not left
  end
end
function S.plan(s)                             -- decide the next project
  if s.project then return end
  local war = s.nat and W.atWar(s.nat)
  local want = {}
  local function add(bp, v) if (not PLAN[bp].need or s.know[PLAN[bp].need]) then want[#want + 1] = {bp, v + rnd() * 0.3} end end
  local beds, food = S.sum(s, "house"), s.stock.food / (2 + s.pop * 2)
  add("hut", (s.pop + 1 - beds) * 0.5 - S.has(s, "house") * 0.2)
  add("house", (s.pop + 2 - beds) * 0.45 + 0.35)
  add("farm", 1.1 - food - S.has(s, "farm") * 0.3)
  if S.has(s, "workshop") == 0 then add("workshop", 0.9) end
  if S.has(s, "monument") == 0 and #s.blds >= 2 then add("monument", 0.55) end
  if S.has(s, "townhall") == 0 and #s.blds >= 3 then add("townhall", 1.3) end
  if S.has(s, "castle") == 0 and s.nat then add("castle", 0.7 + (war and 0.4 or 0)) end
  if S.has(s, "factory") == 0 then add("factory", 0.8) end
  add("tower", (war and 0.9 or 0.3) - S.has(s, "tower") * 0.35)
  add("wall", (war and 0.7 or 0.1) - S.has(s, "wall") * 0.25)
  table.sort(want, function(a, b) return a[2] > b[2] end)
  for i = 1, #want do
    if want[i][2] <= 0.15 then break end
    local bp = want[i][1]
    local rows = PLAN[bp].rows
    local todo = {}
    for r = #rows, 1, -1 do
      for c = 1, #rows[r] do
        local ch = rows[r]:sub(c, c)
        if ch ~= " " then todo[#todo + 1] = {c - 0.5, #rows - r + 0.5, ch} end
      end
    end
    local spare = (bp ~= "townhall" and S.has(s, "townhall") == 0) and 17 or 0   -- keep room for the town hall
    local mine = 0                                -- every town has a share, so the first one can't take it all
    for _, b in ipairs(s.blds) do mine = mine + #b.blocks end
    if P.n - #P.free + #todo + spare <= CFG.MAX_BLOCKS and mine + #todo <= (CFG.MAX_BLOCKS - 30) / max(3, #W.towns) + 6 then
      local x = S.plot(s, #rows[1] * W.bs)
      if x then
        s.project = {bp = bp, x = x, w = #rows[1] * W.bs, todo = todo, i = 1, blocks = {}}
        S.ready(s)
        return
      end
    end
  end
  S.renew(s)
end
function S.renew(s)                            -- no room left: take down an old hut and get its materials back
  if W.t - (s.renewed or s.born) < 120 or #s.blds < 4 then return end
  local huts = S.has(s, "hut")
  for i, b in ipairs(s.blds) do
    if b.bp == "hut" and s.know.brick and (huts > 1 or S.has(s, "house") > 0) then
      s.renewed = W.t
      for _, sl in ipairs(b.blocks) do sl.gone = true if sl.e then P.give(sl.e) end end
      s.stock.wood = s.stock.wood + 3
      remove(s.blds, i)
      s.ruins[#s.ruins + 1] = {x = b.x, w = b.w}
      W.tell("An old " .. BUILD[b.bp] .. " in " .. s.name .. " was taken down to make room for a new building.")
      return
    end
  end
end
function S.ready(s)                            -- is there material for the next block
  local p = s.project
  if not p then s.ready = false return end
  local d = p.todo[p.i]
  s.ready, p.mat = false, nil
  if not d then return end
  for _, m in ipairs(MATS[d[3]]) do if s.stock[m] >= 1 then s.ready = m return m end end
  p.mat = MATS[d[3]][#MATS[d[3]]]
  if p.mat == "metal" then p.mat = "ore" end
end
function S.lay(s, n)                           -- place one block
  local p = s.project
  local m = p and S.ready(s)
  if not m then return false end
  local d = p.todo[p.i]
  s.stock[m] = s.stock[m] - 1
  p.i = p.i + 1
  p.g = p.g or W.groundAt(p.x + p.w / 2)
  local g = p.g
  local c = S.paint(s, d[3])
  if d[3] == "s" and m == "brick" then c = {0.7, 0.33, 0.24} end
  local slot = {x = p.x + d[1] * W.bs, y = g + d[2] * W.bs, ch = d[3], c = c}
  p.blocks[#p.blocks + 1] = slot
  P.take(slot.x, slot.y, c, function(e, a)
    if a.gone then if e then P.give(e) end
    else
      a.e = e
      if e then
        A.setPos(e, a.x, a.y)
        if a.ch == "F" or a.ch == "r" then A.color(e, S.paint(s, a.ch)) end   -- the country may have changed while the block was spawning
      end
    end
  end, slot)
  if p.i > #p.todo then
    s.blds[#s.blds + 1] = {bp = p.bp, x = p.x, w = p.w, blocks = p.blocks, g = p.g}
    s.project, s.ready = nil, false
    W.tell("New building in " .. s.name .. ": " .. BUILD[p.bp] .. " (builder: " .. n.name .. ").")
    if p.bp == "townhall" then W.nationFrom(s) end
    S.level(s)
    return true, p.bp
  end
  S.ready(s)
  return true
end
function S.level(s)
  local v = #s.blds
  local lv = v >= 10 and 4 or v >= 6 and 3 or v >= 3 and 2 or 1
  if lv > s.level then
    W.tell(s.name .. " is now a " .. ({"camp", "village", "town", "city"})[lv] .. "!", true)
  end
  s.level = lv
end
function S.raze(s, dir)                        -- an enemy breaks a block
  local b = s.blds[#s.blds]
  if not b then return false end
  local i = #b.blocks
  local sl = remove(b.blocks, i)
  if sl then sl.gone = true if sl.e then P.crumble(sl.e, dir) end end
  if #b.blocks == 0 then
    remove(s.blds)
    s.ruins[#s.ruins + 1] = {x = b.x, w = b.w}
    W.tell("A building was destroyed in " .. s.name .. ": " .. BUILD[b.bp] .. ".")
    S.level(s)
  end
  return true
end
function S.recolor(s)
  local function dye(b)
    for _, sl in ipairs(b.blocks) do
      if sl.e and (sl.ch == "F" or sl.ch == "r") then A.color(sl.e, S.paint(s, sl.ch)) end
    end
  end
  for _, b in ipairs(s.blds) do dye(b) end
  if s.project then dye(s.project) end
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then B.tint(n, U.shade(W.colorOf(s), 0.55)) end end
end
function S.tick(s, dt)
  s.stock.food = min(60, s.stock.food + S.sum(s, "food") * dt)
  if S.has(s, "factory") > 0 and s.stock.ore >= 1 then
    s.fac = (s.fac or 0) + dt
    if s.fac > 12 then s.fac = 0 s.stock.ore = s.stock.ore - 1 s.stock.metal = s.stock.metal + 2 end
  end
  s.clock = (s.clock or 0) + dt
  if s.clock < 4 then return end
  s.clock = 0
  S.plan(s) S.ready(s)
  local ps, all = {}, 0
  for _, n in ipairs(W.npcs) do
    if not n.dead then all = all + 1 if n.home == s then ps[#ps + 1] = n end end
  end
  s.pop = #ps
  if not s.nat and #ps >= 3 and #s.blds >= 4 and W.t - s.born > 240 then W.nationFrom(s) end
  -- someone left alone moves to the next town
  if #ps == 1 and W.t - s.born > 150 and not ps[1].trek then
    local best, bd
    for _, o in ipairs(W.towns) do
      local d = abs(o.x - s.x)
      if o ~= s and o.pop >= 1 and o.pop < 8 and not (s.nat and o.nat and s.nat ~= o.nat and W.relOf(s.nat, o.nat).st == "war") and (not bd or d < bd) then best, bd = o, d end
    end
    if best then
      S.join(ps[1], best)
      W.tell(ps[1].name .. " was left alone and moved to " .. best.name .. ".")
      return
    end
  end
  -- birth
  if #ps >= 2 and all + (W.births or 0) < CFG.MAX_NPCS and s.stock.food >= 6 and S.sum(s, "house") > #ps
     and W.t - (s.birth or s.born) > 110 then
    s.birth = W.t
    s.stock.food = s.stock.food - 5
    local a, b = U.pick(ps), U.pick(ps)
    W.births = (W.births or 0) + 1
    A.spawn("human", s.x, W.groundAt(s.x) + 1.6, function(l)
      W.births = W.births - 1
      if not l then return end
      local c = W.awaken(l[1], a, b)
      if c then S.join(c, s) W.tell("A child was born in " .. s.name .. ": " .. c.name .. " (family of " .. a.name .. ").") end
    end)
  end
  -- a crowded town resettles an abandoned one
  if #ps >= 5 and W.t - (s.resettle or s.born) > 60 then
    local best, bd
    for _, o in ipairs(W.towns) do
      local d = abs(o.x - s.x)
      if o ~= s and o.pop <= 0 and W.t - (o.claim or -999) > 120 and (not bd or d < bd) then best, bd = o, d end
    end
    if best then
      s.resettle, best.claim = W.t, W.t
      table.sort(ps, function(a, b) return a.tr.lead > b.tr.lead end)
      local g = {ps[1], ps[2], #ps >= 7 and ps[3] or nil}
      if s.nat and s.nat.leader == ps[1] then g[1] = ps[4] end
      for _, n in ipairs(g) do n.trek = {x = best.x} end
      W.tell(g[1].name .. " and friends are going to resettle abandoned " .. best.name .. ".")
      return
    end
  end
  -- migration: someone ambitious leaves to found a new town
  if #ps >= 5 and W.t - (s.colony or s.born) > 150 and #W.towns < 5 then
    s.colony = W.t
    table.sort(ps, function(a, b) return a.tr.lead + a.tr.curious > b.tr.lead + b.tr.curious end)
    local x = W.freeLand(s.x)
    if x then
      local n, f = ps[1], ps[#ps]
      local loyal = s.nat and s.nat.leader and (n.bond[s.nat.leader.id] or 0) + rnd() > 0.7
      n.trek = {x = x, nat = loyal and s.nat or nil}
      f.trek = {x = x, follow = n}
      W.tell(n.name .. " and " .. f.name .. " left " .. s.name .. " to look for a new home.", true)
    end
  end
end
function W.freeLand(from)
  local best, bs
  for i = -4, 4 do
    local x = W.cx + i / 4 * (CFG.WORLD_R - 7)
    local _, d = S.near(x)
    d = d or 99
    if d > 17 then local v = -abs(x - from) + rnd() * 6 if not bs or v > bs then best, bs = x, v end end
  end
  return best
end

---------------------------------------------------------------- countries and diplomacy
function W.nationFrom(s)
  if s.nat then return end
  local lead
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead and (not lead or W.clout(n) > W.clout(lead)) then lead = n end end
  local used, col = {}, nil
  for _, o in ipairs(W.nations) do used[o.col] = true end
  for _, c in ipairs(COLORS) do if not used[c] then col = c break end end
  s.nat = {id = W.id(), name = T.land(), col = col or U.pick(COLORS), leader = lead, pol = {war = 0, trade = 0.15}, born = W.t, tired = 0}
  W.nations[#W.nations + 1] = s.nat
  W.tell("The country of " .. s.nat.name .. " was founded! Capital: " .. s.name .. ", leader: " .. (lead and lead.name or "none") .. ".", true)
  S.recolor(s)
end
function W.clout(n)
  local v = n.tr.lead - (n.age < 150 and 9 or 0)       -- children only lead if nobody else is left
  for _, k in pairs(n.skill) do v = v + k * 0.4 end
  return v
end
function W.relOf(a, b)
  local k = U.pair(tostring(a.id), tostring(b.id))
  local r = W.rel[k]
  if not r then r = {op = 0.1, st = "peace", since = W.t, cool = W.t + 60, a = a, b = b, k = {}}; W.rel[k] = r end
  return r
end
function W.hostile(n, o)
  local a, b = n.home and n.home.nat, o.home and o.home.nat
  if a and b and a ~= b then return W.relOf(a, b).st == "war" end
  if n.home and n.home == o.home then return false end
  return (n.bond[o.id] or 0) < -0.7 and n.tr.kind < 0.4
end
function W.atWar(nat)
  for _, r in pairs(W.rel) do if r.st == "war" and (r.a == nat or r.b == nat) then return r, r.a == nat and r.b or r.a end end
end
local function census(nat)
  local pop, bl, arms = 0, 0, 0
  for _, s in ipairs(W.towns) do if s.nat == nat then bl = bl + #s.blds end end
  for _, n in ipairs(W.npcs) do
    if not n.dead and n.home and n.home.nat == nat then pop = pop + 1 arms = arms + (n.tools.fight and n.tools.fight.p or 1) end
  end
  return pop, bl, arms
end
local function lead(nat) return nat.leader and nat.leader.name or "the council" end
function W.declare(r, a, b, why)
  r.pa, r.pb = census(r.a), census(r.b)
  r.st, r.since, r.k, r.raz = "war", W.t, {[a.id] = 0, [b.id] = 0}, {[a.id] = 0, [b.id] = 0}
  W.warsEver = W.warsEver + 1
  W.tell("WAR! " .. a.name .. " declared war on " .. b.name .. " (" .. why .. ").", true)
  for _, n in ipairs(W.npcs) do
    local h = n.home and n.home.nat
    if h == a or h == b then M.remember(n, "war", a.name .. " went to war with " .. b.name, 4) end
  end
end
function W.draft(nat, pop)                      -- draft: the bravest and best armed are called to the front
  local l = {}
  for _, n in ipairs(W.npcs) do
    if not n.dead and n.home and n.home.nat == nat and n.hp > 60 and n.hunger < 0.8 and n.age > 40 then
      l[#l + 1] = {n, n.tr.brave + (n.tools.fight and n.tools.fight.p * 0.3 or 0)}
    end
  end
  table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1].id < b[1].id end)
  for i = 1, math.ceil(pop * 0.4) do if l[i] then l[i][1].order = {a = "fight", t = W.t + 14, k = 1.6} end end
end
function W.endWar(r, winner, how)
  local loser = winner and (winner == r.a and r.b or r.a)
  r.st, r.since, r.cool = "peace", W.t, W.t + 300
  r.op = U.clamp(r.op + 0.25, -0.6, 1)
  -- leaders learn from how the war ended
  for _, p in ipairs({r.a, r.b}) do
    local lost = r.k[p == r.a and r.b.id or r.a.id] or 0
    local out = (p == winner and 0.5 or p == loser and -0.7 or -0.2) - 0.12 * lost
    p.pol.war = U.lerp(p.pol.war, out, 0.5)
    p.tired = 1
  end
  if winner then
    local ws, taken
    for _, s in ipairs(W.towns) do if s.nat == winner then ws = s break end end
    for _, s in ipairs(W.towns) do
      if s.nat == loser then
        s.conq = true
        if ws then for k, v in pairs(s.stock) do local q = floor(v * 0.4) s.stock[k] = v - q ws.stock[k] = ws.stock[k] + q end end
        if how == "conquest" then s.nat = winner S.recolor(s) taken = s end
      end
    end
    if taken then
      W.tell(winner.name .. " conquered " .. taken.name .. ". " .. loser.name .. " is history.", true)
      for i, x in ipairs(W.nations) do if x == loser then remove(W.nations, i) break end end
      for k, q in pairs(W.rel) do if q.a == loser or q.b == loser then W.rel[k] = nil end end
    else W.tell("The war is over: " .. winner.name .. " won, " .. loser.name .. " paid reparations.", true) end
  else W.tell(r.a.name .. " and " .. r.b.name .. " signed a peace treaty.", true) end
end
function W.diplomacy()
  for i = #W.nations, 1, -1 do
    local a = W.nations[i]
    if not a.leader or a.leader.dead or (a.leader.home and a.leader.home.nat ~= a) then
      local best
      for _, n in ipairs(W.npcs) do if not n.dead and n.home and n.home.nat == a and (not best or W.clout(n) > W.clout(best)) then best = n end end
      a.leader = best
      if best then W.tell("The new leader of " .. a.name .. " is " .. best.name .. ".", true) end
    end
    a.tired = max(0, a.tired - 0.03)
  end
  W.revolt()
  for i = 1, #W.nations do
    for j = i + 1, #W.nations do
      local a, b = W.nations[i], W.nations[j]
      if not a or not b then return end
      local r = W.relOf(a, b)
      local pa, _, sa = census(a)
      local pb, _, sb = census(b)
      if r.st ~= "war" and (pa == 0 or pb == 0) then     -- a country without people falls apart
        local x = pa == 0 and a or b
        for _, s in ipairs(W.towns) do if s.nat == x then s.nat = nil S.recolor(s) end end
        remove(W.nations, pa == 0 and i or j)
        for k, q in pairs(W.rel) do if q.a == x or q.b == x then W.rel[k] = nil end end
        W.tell("The country of " .. x.name .. " fell apart.", true)
        return
      end
      if r.st == "war" then
        local d = W.t - r.since
        local ga = (r.k[a.id] or 0) * 2 + (r.raz[a.id] or 0) * 0.25
        local gb = (r.k[b.id] or 0) * 2 + (r.raz[b.id] or 0) * 0.25
        if d < 130 then W.draft(a, pa) W.draft(b, pb) end
        if pa == 0 or pb == 0 then W.endWar(r, pa > 0 and a or pb > 0 and b or nil, "conquest") return
        elseif pa <= (r.a == a and r.pa or r.pb) * 0.55 or pb <= (r.a == a and r.pb or r.pa) * 0.55 then     -- heavy losses: surrender
          local w, l = a, b
          if pa < pb then w, l = b, a end
          W.tell(l.name .. " surrendered.", true)
          W.endWar(r, w, "conquest") return
        elseif d > 90 and abs(ga - gb) >= 4 then W.endWar(r, ga > gb and a or b, "win")
        elseif d > 240 then W.endWar(r) end
      else
        local mood = 0
        for _, n in ipairs(W.npcs) do
          if not n.dead and n.home and (n.home.nat == a or n.home.nat == b) then mood = mood + (n.tr.kind - n.tr.brave) end
        end
        mood = mood / max(1, pa + pb)
        local near = 99                          -- close borders and scarcity create tension
        for _, s in ipairs(W.towns) do for _, q in ipairs(W.towns) do
          if s.nat == a and q.nat == b then near = min(near, max(q.l - s.r, s.l - q.r)) end
        end end
        r.op = U.clamp(r.op * 0.985 + mood * 0.05 + (rnd() - 0.52) * 0.14 - U.clamp((14 - near) / 14, 0, 1) * 0.03, -1, 0.8)
        if rnd() < 0.055 then
          r.op = max(-1, r.op - 0.35)
          W.tell("Tension between " .. a.name .. " and " .. b.name .. ": " .. U.pick({"border stones were moved", "a storehouse was robbed",
            "two hunters got into a fight", "both want the same ore field", "the leaders insulted each other"}) .. ".")
        end
        local x, y, sx, sy = a, b, sa, sb
        if rnd() < 0.5 then x, y, sx, sy = b, a, sb, sa end
        local ld = x.leader
        local war = x.pol.war + (ld and ld.tr.brave - ld.tr.kind * 0.7 or 0) * 0.5 - r.op * 0.9 + U.clamp((sx - sy) / (sx + sy + 1), -0.5, 0.5) * 0.6 - x.tired * 0.8
        local trade = x.pol.trade + 0.25 + r.op * 0.6
        if CFG.WARS and W.t > r.cool and war > trade and pa >= 2 and pb >= 2 and not W.atWar(a) and not W.atWar(b) then
          W.declare(r, x, y, r.op < -0.3 and "an old grudge" or sx > sy and "hunger for conquest" or "a border dispute")
        elseif trade > 0.3 and rnd() < 0.5 then
          W.trade(r, a, b)
        end
      end
    end
  end
end
function W.revolt()                              -- distant or conquered towns want independence
  for _, s in ipairs(W.towns) do
    local old = s.nat
    if old and s.pop >= 3 and old.leader and old.leader.home ~= s and W.t - (s.reb or s.born) > 240 and rnd() < (s.conq and 0.09 or 0.035) then
      s.reb, s.conq, s.nat = W.t, nil, nil
      W.nationFrom(s)
      local r = W.relOf(old, s.nat)
      r.op, r.cool = -0.5, W.t + 40
      W.tell("REVOLT! " .. s.name .. " broke away from " .. old.name .. ".", true)
      for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then M.remember(n, "revolt", "we won our independence from " .. old.name, 4) end end
      return
    end
  end
end
function W.trade(r, a, b)
  local s, q
  for _, t in ipairs(W.towns) do if t.nat == a then s = s or t elseif t.nat == b then q = q or t end end
  if not s or not q then return end
  local k1, k2
  for _, k in ipairs({"wood", "stone", "food", "ore", "fiber"}) do
    if s.stock[k] - q.stock[k] > 3 then k1 = k elseif q.stock[k] - s.stock[k] > 3 then k2 = k end
  end
  if not (k1 and k2) then return end
  s.stock[k1], q.stock[k1] = s.stock[k1] - 2, q.stock[k1] + 2
  q.stock[k2], s.stock[k2] = q.stock[k2] - 2, s.stock[k2] + 2
  r.op = U.clamp(r.op + 0.035, -1, 0.8)
  a.pol.trade, b.pol.trade = min(0.6, a.pol.trade + 0.02), min(0.6, b.pol.trade + 0.02)
  if rnd() < 0.3 then W.tell(a.name .. " and " .. b.name .. " traded " .. KIND[k1] .. " for " .. KIND[k2] .. ".") end
  if rnd() < 0.15 then for t in pairs(s.know) do if not q.know[t] then q.know[t] = true break end end end
end
---------------------------------------------------------------- damage and death
local F = {}
function F.die(n, by)
  if n.dead then return end
  n.dead, n.goal, n.hp = true, nil, 0
  n.deadT = A.now
  M.inherit(n)
  B.tint(n, {0.35, 0.35, 0.38})
  if A.has("hp") then A.e(n.root, "sethp", 0) end
  A.e(n.root, "kill")
  if n.toolEnt then if n.toolOwn then A.destroy(n.toolEnt) else P.give(n.toolEnt) end n.toolEnt = nil end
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
  if m.nh then A.e(m.root, "sethp", m.nh * 0.45) m.nhLast = m.nh * 0.45 end
  S.join(m, n.home)
  m.trek = {x = n.home.x}
end
function F.hit(n, m, dmg)
  m.hp = m.hp - dmg
  m.hitT, m.enemyId = W.t, n.id
  M.feel(m, n.id, -0.25)
  if A.has("hp") and m.nh then
    local h = A.e(m.root, "hp")
    if type(h) == "number" then
      local v = max(m.nh * 0.05, h - m.nh * dmg / 100)
      A.e(m.root, "sethp", v)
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
    if war and rnd() < 0.55 then F.capture(n, m) else F.die(m, n) end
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
        two("site", {d = dirName(n, nd.x), k = KIND[nd.kind], m = floor(abs(nd.x - n.x) + 0.5)}) end)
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
  if n.brag then add(1.8, function() local i = n.brag n.brag = nil two("invent", {i = i}) end) end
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
local function room(n) return 5 - ((n.inv.wood or 0) + (n.inv.stone or 0) + (n.inv.ore or 0) + (n.inv.fiber or 0) + (n.inv.food or 0)) end
function X.store(n)
  local s = n.home
  if not s then return end
  for k, v in pairs(n.inv) do
    local keep = k == "food" and 1 or 0
    if v > keep then s.stock[k] = min(60, s.stock[k] + v - keep) n.inv[k] = keep end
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
      j.w = (j.w or 0) + dt * (0.5 + n.skill.gather) * (tl and tl.p or 1) / 1.6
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
    while n.hunger > 0.15 and M.stock(n, "food") >= 1 do M.spend(n, "food", 1) n.hunger = max(0, n.hunger - 0.4) end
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
    j.w = (j.w or 0) + dt * (1 + n.skill.craft)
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
    j.r, j.gain = bestTool(n)
    if j.r then return end
    local s = n.home
    if s and n.know.metal and s.stock.ore >= 2 and s.stock.metal < 6 then j.mk = {"ore", "metal"}
    elseif s and n.know.brick and s.stock.stone >= 4 and s.stock.brick < 8 then j.mk = {"stone", "brick"}
    else return false end
  end,
  tick = function(n, j, dt)
    if n.home and not B.walk(n, n.home.x - 1.5, 2) then return end
    local shop = n.home and S.has(n.home, "workshop") > 0 and 1.8 or 1
    j.w = (j.w or 0) + dt * (0.7 + n.skill.craft) * shop
    n.swing = max(n.swing or 0, (j.w % 0.7) > 0.5 and 1 or 0)
    if j.w < 3.5 then return end
    M.practice(n, "craft", 0.05)
    if j.mk then
      local s = n.home
      if s.stock[j.mk[1]] < 2 then return -0.1 end
      s.stock[j.mk[1]] = s.stock[j.mk[1]] - 2
      s.stock[j.mk[2]] = s.stock[j.mk[2]] + 2
      return 0.5
    end
    local r = j.r
    if not M.afford(n, r.g.c) then return -0.1 end
    for k, q in pairs(r.g.c) do M.spend(n, k, q) end
    n.tools[r.g.use] = {kind = r.t, p = r.p * (0.9 + 0.2 * n.skill.craft), name = r.d and r.d.name or TOOL[r.t], far = r.g.far}
    B.hold(n, n.tools[r.g.use])
    n.made = (n.made or 0) + 1
    return 0.5 + j.gain * 0.8
  end,
}
X.invent = {                                    -- design its own tool: try, measure, keep it if it's better
  start = function(n, j)
    local s = n.home
    if not s or n.skill.craft < 0.08 then return false end
    local c = {}
    for t, g in pairs(GEAR) do if n.know[t] and M.afford(n, g.c) then c[#c + 1] = t end end
    if #c == 0 then return false end
    j.item = U.pick(c)
  end,
  tick = function(n, j, dt)
    local s = n.home
    if not B.walk(n, s.x - 1.5, 2) then return end
    j.w = (j.w or 0) + dt * (0.6 + n.skill.craft)
    n.swing = max(n.swing or 0, (j.w % 0.6) > 0.4 and 1 or 0)
    if j.w < 4 then return end
    local g = GEAR[j.item]
    if not M.afford(n, g.c) then return -0.1 end
    for k, q in pairs(g.c) do M.spend(n, k, q) end
    local d = s.design[g.use]
    local gene = {}
    for i = 1, 4 do gene[i] = U.clamp((d and d.gene[i] or 0.5) + U.gauss() * 0.3, 0, 1) end
    local p = M.power(g.p, g.use, gene)
    M.practice(n, "craft", 0.05)
    local old = d and M.power(GEAR[d.base].p, g.use, d.gene) or g.p * 0.95
    if p > old + 0.03 then
      local nm = T.word() .. " " .. TOOL[j.item]
      s.design[g.use] = {gene = gene, base = j.item, p = p, name = nm, by = n.name}
      n.tools[g.use] = {kind = j.item, p = p, name = nm, far = g.far}
      B.hold(n, n.tools[g.use])
      n.brag = nm
      W.inventions = (W.inventions or 0) + 1
      W.tell("INVENTION: " .. n.name .. " designed a new tool: the " .. nm .. " (power " .. ("%.1f"):format(p) .. ").", (W.inventions % 4) == 1)
      M.remember(n, "invent", "I invented the " .. nm, 4)
      return 1.4
    end
    return -0.12
  end,
}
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
    j.w = (j.w or 0) + dt * (0.5 + n.skill.build) * (tl and tl.p or 1) / 1.5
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
      if m.home and abs(m.x - m.home.x) < 12 then def = min(0.6, S.sum(m.home, "def")) end
      local dmg = 2.6 * (tl and tl.p or 1) * (0.5 + n.skill.fight) * (0.6 + 0.8 * rnd()) * (1 - def)
      M.practice(n, "fight", 0.03)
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
  n.lonely = min(1, n.lonely + dt * 0.006)
  if n.hunger >= 1 then n.hp = n.hp - dt * 0.2
  elseif n.hp < 100 and not (n.hitT and W.t - n.hitT < 4) then n.hp = min(100, n.hp + dt * 0.5) end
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
---------------------------------------------------------------- inputs (the game reads these lines and opens the sockets)
local IN = {
  cube   = function() return inputs.entity.cube end,
  block  = function() return inputs.entity.block end,
  npcs   = function() return inputs.array_entity.npcs end,
  items  = function() return inputs.array_entity.items end,
  start  = function() return inputs.num.start end,
  speed  = function() return inputs.num.speed end,
  faster = function() return inputs.num.faster end,
  slower = function() return inputs.num.slower end,
  say    = function() return inputs.string.say end,
  load   = function() return inputs.string.load end,
}
local function num(k) local v = try(IN[k]) return type(v) == "number" and v or 0 end
local function str(k) local v = try(IN[k]) return type(v) == "string" and v or "" end

---------------------------------------------------------------- saving memory
local Z = {}
function Z.ser(v)
  local t = type(v)
  if t == "number" then
    if v == floor(v) and abs(v) < 1e9 then return ("n%d;"):format(v) end
    return "n" .. ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", "") .. ";"
  elseif t == "boolean" then return v and "y" or "z"
  elseif t == "string" then return "s" .. #v .. ":" .. v
  elseif t == "table" then
    local o = {"t"}
    for k, x in pairs(v) do
      local s = Z.ser(x)
      if s then o[#o + 1] = Z.ser(k) .. s end
    end
    o[#o + 1] = "e"
    return concat(o)
  end
end
function Z.de(s, i)
  local c = s:sub(i, i)
  if c == "n" then local j = s:find(";", i, true) return tonumber(s:sub(i + 1, j - 1)), j + 1
  elseif c == "y" then return true, i + 1 elseif c == "z" then return false, i + 1
  elseif c == "s" then
    local j = s:find(":", i, true)
    local n = tonumber(s:sub(i + 1, j - 1))
    return s:sub(j + 1, j + n), j + n + 1
  elseif c == "t" then
    local t = {}
    i = i + 1
    while s:sub(i, i) ~= "e" do
      if i > #s then error("save is cut short") end
      local k, v
      k, i = Z.de(s, i)
      v, i = Z.de(s, i)
      t[k] = v
    end
    return t, i + 1
  end
  error("save is damaged")
end
local KEEP = {"id","name","tr","w","cnt","skill","know","tried","mem","bond","met","hunger","energy","god","age","x","total","blocks","made","child","iq"}
function Z.pack()
  local d = {v = 1, t = W.t, uid = W.uid, tech = W.tech, chron = W.chron, creator = W.creator, wars = W.warsEver, npcs = {}, towns = {}, nats = {}}
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      local o = {home = n.home and n.home.id, tools = {}}
      for _, k in ipairs(KEEP) do o[k] = n[k] end
      if n.home then                              -- shared knowledge is stored with the town, so the save stays short
        for k in pairs(n.tried) do n.home.tried[k] = true end
        o.tried = {}
      end
      for u, t in pairs(n.tools) do o.tools[u] = {kind = t.kind, p = t.p, name = t.name, far = t.far} end
      d.npcs[#d.npcs + 1] = o
    end
  end
  for _, s in ipairs(W.towns) do
    local o = {id = s.id, name = s.name, x = s.x, l = s.l, r = s.r, stock = s.stock, know = s.know, tried = s.tried, design = s.design,
      col = s.col, nat = s.nat and s.nat.id, born = s.born, level = s.level, blds = {}, ruins = s.ruins}
    for _, b in ipairs(s.blds) do o.blds[#o.blds + 1] = {bp = b.bp, x = b.x, w = b.w} end
    d.towns[#d.towns + 1] = o
  end
  for _, c in ipairs(W.nations) do
    d.nats[#d.nats + 1] = {id = c.id, name = c.name, col = c.col, pol = c.pol, born = c.born, tired = c.tired, leader = c.leader and c.leader.id}
  end
  d.rel = {}
  for k, r in pairs(W.rel) do d.rel[k] = {op = r.op, st = r.st, since = r.since, cool = r.cool, a = r.a.id, b = r.b.id, pa = r.pa, pb = r.pb, k = r.k, raz = r.raz} end
  return "COK2" .. Z.ser(d)
end
function Z.save()
  if not W.awake then return end
  local ok, s = pcall(Z.pack)
  if ok then W.save = s A.m("setvar", "cube_of_knowledge", s) end
end
function Z.read(s)
  if type(s) ~= "string" or s:sub(1, 4) ~= "COK2" then return end
  local ok, d = pcall(Z.de, s, 5)
  if ok and type(d) == "table" and d.v == 1 then return d end
end
function Z.world(d)                              -- bring back countries and towns
  W.t, W.uid, W.tech, W.chron, W.creator, W.warsEver = d.t, d.uid, d.tech, d.chron, d.creator, d.wars
  local nat, town = {}, {}
  for _, c in ipairs(d.nats) do nat[c.id] = c W.nations[#W.nations + 1] = c end
  for _, s in ipairs(d.towns) do
    town[s.id] = s
    s.nat, s.pop = nat[s.nat], 0
    W.towns[#W.towns + 1] = s
    local old = s.blds
    s.blds = {}
    for _, b in ipairs(old) do
      local rows = PLAN[b.bp].rows
      local nb = {bp = b.bp, x = b.x, w = b.w, blocks = {}, g = W.groundAt(b.x + b.w / 2)}
      s.blds[#s.blds + 1] = nb
      local g = nb.g
      for r = #rows, 1, -1 do for c = 1, #rows[r] do
        local ch = rows[r]:sub(c, c)
        if ch ~= " " then
          local col = S.paint(s, ch)
          local sl = {x = b.x + (c - 0.5) * W.bs, y = g + (#rows - r + 0.5) * W.bs, ch = ch, c = col}
          nb.blocks[#nb.blocks + 1] = sl
          P.take(sl.x, sl.y, col, function(e, a) if a.gone then if e then P.give(e) end else a.e = e if e then A.setPos(e, a.x, a.y) end end end, sl)
        end
      end end
    end
  end
  for k, r in pairs(d.rel) do
    r.a, r.b = nat[r.a], nat[r.b]
    if r.a and r.b then W.rel[k] = r end
  end
  W.savedNpcs, W.savedTowns, W.savedNats = d.npcs, town, nat
end

---------------------------------------------------------------- awakening
W.tech, W.arms, W.sleep = {}, {}, {}
function W.era()
  local t = W.tech
  if t.engine then return 6 elseif t.metal and #W.nations > 0 and U.count(t) >= 12 then return 5 elseif t.metal then return 4
  elseif t.fire then return 3 elseif next(t) then return 2 end
  return 1
end
function W.checkEra()
  local e = W.era()
  if e > (W.lastEra or 1) then W.lastEra = e W.tell("The " .. ERAS[e] .. " has begun!", true) end
end
function W.awaken(e, pa, pb)
  if not A.valid(e) then return end
  local n = {}
  B.attach(n, e)
  n.own = A.mine[A.key(e)] or A.mine[A.key(n.root)]
  local old
  if W.savedNpcs and #W.savedNpcs > 0 then old = remove(W.savedNpcs, 1) end
  n.id = W.id()
  n.tr = M.traits(pa, pb)
  n.w, n.cnt = M.new(pa, pb)
  n.skill = {}
  for k, v in pairs(M.SKILL) do n.skill[k] = v end
  n.know, n.tried, n.mem, n.bond, n.met = {}, {}, {}, {}, {}
  n.sites, n.seen, n.inv, n.tools, n.jump, n.xp = {}, {}, {}, {}, {}, {}
  n.hunger, n.energy, n.lonely, n.hp = 0.2 + rnd() * 0.2, 0.8 + rnd() * 0.2, 0.3 + rnd() * 0.3, 100
  n.god, n.age, n.dir = 0.2, pa and 0 or 200, 1
  n.rr, n.rt = 0.5, 12
  if old then
    for _, k in ipairs(KEEP) do if k ~= "x" and old[k] ~= nil then n[k] = old[k] end end
    n.tools = old.tools or {}
    local h = old.home and W.savedTowns[old.home]
    if h then n.home = h h.pop = h.pop + 1 end
    for _, c in ipairs(W.nations) do if c.leader == n.id then c.leader = n end end
  else
    n.name = T.person(W.names)
    if pa then
      M.remember(n, "born", "I was born", 3)
      for _, p in ipairs({pa, pb}) do n.bond[p.id], p.bond[n.id] = 0.8, 0.8 n.met[p.id], p.met[n.id] = true, true end
      n.child = true
      for _, p in ipairs({pa, pb}) do for t in pairs(p.know) do n.know[t] = true end end
    else M.remember(n, "cube", "the cube rose and I began to think", 6) end
  end
  M.community(n, pa and pa.home or W.towns[1])
  W.names[n.name] = true
  W.npcs[#W.npcs + 1] = n
  n.flash = 1.6
  if n.home then S.join(n, n.home) end
  return n
end
W.names = {}

function W.closeTo(e)                            -- is this body already known
  local x, y = A.pos(e)
  if not x then return true end
  for _, n in ipairs(W.npcs) do if abs(n.x - x) < 1.6 and abs(n.y - y) < 2.6 then return true end end
end
function W.discover()                            -- find the NPCs, materials and weapons in the scene
  local list = A.scan(W.cx, W.gy or 0, CFG.WORLD_R + 15)
  for _, e in ipairs(A.list(try(IN.npcs))) do insert(list, 1, e) A.mine["w" .. A.key(e)] = true end
  local ids = A.has("id")
  for _, e in ipairs(list) do
    local k = A.key(e)
    if not W.seen[k] then
      local wired = A.mine["w" .. k]
      local root = A.wrap(A.e(e, "root")) or e
      if W.seen[A.key(root)] then W.seen[k] = true
      elseif A.mine[k] and not wired then W.seen[k] = ids and true or nil
      else
        local nm = A.name(root)
        if wired or A.isLiving(root, nm) then
          if ids or not W.closeTo(root) then
            if #W.npcs < CFG.MAX_NPCS + 12 then W.awaken(root) end
          end
          W.seen[k] = true
        elseif ids then
          W.seen[k] = true
          local x = A.pos(e)
          local c = A.classify(nm)
          if x and c and CFG.SALVAGE and not A.tplKey[k] and abs(x - W.cx) < CFG.WORLD_R then
            if MATERIAL[c] then
              W.nodes[#W.nodes + 1] = {id = W.id(), kind = c, x = x, amt = 4, max = 4, ents = {}, loose = true, ent = e}
              W.gift(x)
            elseif GEAR[c] then
              W.arms[#W.arms + 1] = {e = e, kind = c, use = GEAR[c].use, p = GEAR[c].p * (0.9 + rnd() * 0.5), name = nm}
              W.gift(x)
            end
          end
        end
      end
    end
  end
end
function W.gift(x)                               -- the player dropped something: a gift from the sky
  if not W.awake or W.t < 20 or A.now - (W.giftT or -99) < 6 then return end
  W.giftT = A.now
  for _, n in ipairs(W.npcs) do
    if not n.dead and abs(n.x - x) < 14 then
      n.god = min(1, n.god + 0.15)
      M.remember(n, "gift", "a gift fell from the sky", 3)
      W.say(n, "gift")
      return
    end
  end
end

---------------------------------------------------------------- the cube
local Q = {st = "sleep", t = 0, sparks = {}}
local function hue(t) return {0.62 + 0.3 * sin(t), 0.35 + 0.3 * sin(t + 2.1), 0.85 + 0.15 * sin(t + 4.2)} end
function Q.set(e, own)
  Q.e, Q.own = e, own
  Q.x, Q.y = A.pos(e)
end
function Q.go()
  if Q.st ~= "ready" then return end
  Q.st, Q.t = "rise", 0
  if Q.e and A.valid(Q.e) then Q.x, Q.y = A.pos(Q.e) A.e(Q.e, "collide", false) A.e(Q.e, "freeze", true) end
  W.tell("The Cube of Knowledge awakens...")
  for i = 1, 6 do P.take(Q.x, Q.y, {1, 0.9, 0.5}, function(e) if e then A.e(e, "scale", 0.2, 0.2) P.scaled[e] = true Q.sparks[#Q.sparks + 1] = {e = e, a = i * 1.047} end end) end
end
function Q.spark(r, a, dt)
  for _, s in ipairs(Q.sparks) do
    s.a = s.a + dt * 4
    A.setPos(s.e, Q.x + r * math.cos(s.a), Q.y + Q.up + r * 0.6 * sin(s.a))
    A.color(s.e, {1, 0.85, 0.4 + 0.4 * sin(s.a)}, a)
  end
end
function Q.tick(dt)
  if Q.st == "done" or Q.st == "sleep" then return end
  Q.t = Q.t + dt
  local e = Q.e
  if Q.st == "ready" then
    if e and Q.own and A.valid(e) then           -- the chip's own cube: hovers and starts when touched
      local x = A.pos(e)
      if Q.lx and x and abs(x - Q.lx) > 0.1 then return Q.go() end
      A.setPos(e, Q.x, Q.y + 0.08 * sin(Q.t * 2)) A.setVel(e, 0, 0)
      A.color(e, hue(Q.t * 1.5))
      Q.lx = Q.x
    elseif e and A.e(e, "active") == true then
      if Q.wasOff then return Q.go() end
    elseif e then Q.wasOff = true end
    if num("start") > 0 then Q.go() end
  elseif Q.st == "rise" then
    local k = min(1, Q.t / CFG.RISE_TIME)
    Q.up = CFG.RISE * k * k * (3 - 2 * k)
    if e and A.valid(e) then A.setPos(e, Q.x, Q.y + Q.up) A.e(e, "rot", Q.t * 40) A.color(e, hue(Q.t * 5), 1) end
    Q.spark(1.6 - 0.7 * k, 1, dt)
    if k >= 1 then Q.st, Q.t = "fade", 0 end
  elseif Q.st == "fade" then
    local k = min(1, Q.t / CFG.FADE_TIME)
    Q.up = CFG.RISE
    if e and A.valid(e) then
      A.setPos(e, Q.x, Q.y + Q.up + 0.03 * sin(Q.t * 6))
      A.e(e, "rot", 88 + Q.t * (40 + 160 * k)) A.color(e, hue(Q.t * 6), 1 - k)
    end
    Q.spark(0.9 + 0.2 * sin(Q.t * 3), 1 - k * 0.6, dt)
    if k >= 1 then
      Q.st = "done"
      if e then A.destroy(e) end
      for _, s in ipairs(Q.sparks) do P.give(s.e) end
      Q.sparks = {}
      W.wake()
    end
  end
end
Q.up = 0
P.scaled = {}

---------------------------------------------------------------- speed bar
local H = {lv = 3, seg = {}, kx = nil}
function H.build()
  H.on = true
  for i = 1, #CFG.SPEEDS do
    P.take(W.cx, (W.gy or 0) + CFG.BAR_UP, {0.2, 0.2, 0.22}, function(e)
      if not e then return end
      A.e(e, "scale", 0.6, 0.35) P.scaled[e] = true
      H.seg[i] = e H.dirty = true
    end)
  end
  P.take(W.cx, (W.gy or 0) + CFG.BAR_UP, {1, 1, 1}, function(e)
    if not e then return end
    A.e(e, "scale", 0.45, 0.8) P.scaled[e] = true
    A.e(e, "freeze", false)                      -- so a finger can drag it
    H.knob = e
  end)
end
function H.setLevel(i) i = U.clamp(i, 1, #CFG.SPEEDS) H.lv = i W.speed = CFG.SPEEDS[i] H.dirty = true end
function H.place()
  local x, y = xy(A.m("campos"))
  if x then
    local h = A.m("camsize")
    if type(h) ~= "number" or h < 2 or h > 60 then h = CFG.BAR_UP + 1 end
    return x, y + h - 1.2
  end
  return W.cx, (W.gy or 0) + CFG.BAR_UP
end
function H.tick(dt)
  -- inputs from normal chips, buttons and levers
  local v = num("speed")
  if v ~= (H.v or 0) then
    H.v = v
    if v > 0 then
      local b = 1
      for i, s in ipairs(CFG.SPEEDS) do if abs(s - v) < abs(CFG.SPEEDS[b] - v) then b = i end end
      H.setLevel(b)
      W.speed = U.clamp(v, 0, CFG.SPEEDS[#CFG.SPEEDS])
    end
  end
  local f, s = num("faster") > 0, num("slower") > 0
  if f and not H.f then H.setLevel(H.lv + 1) end
  if s and not H.s then H.setLevel(H.lv - 1) end
  H.f, H.s = f, s
  if not H.on then return end
  local cx, cy = H.place()
  local n = #CFG.SPEEDS
  local gap = A.has("scale") and W.bs * 0.68 or W.bs * 1.05
  local x0 = cx - (n - 1) / 2 * gap
  if H.dirty or cx ~= H.cx or cy ~= H.cy then
    for i = 1, n do
      local e = H.seg[i]
      if e and A.valid(e) then
        A.setPos(e, x0 + (i - 1) * gap, cy)
        if H.dirty then
          local k = (i - 1) / (n - 1)
          A.color(e, i <= H.lv and {0.2 + 0.8 * k, 0.85 - 0.6 * k, 0.25} or {0.2, 0.2, 0.22}, i <= H.lv and 1 or 0.6)
        end
      end
    end
    H.dirty = false
  end
  local e = H.knob
  if e and A.valid(e) then
    local x = A.pos(e)
    if H.kx and x and abs(x - H.kx) > 0.1 then   -- the player is dragging the knob
      H.drag = A.now
      H.off = U.clamp(x - x0, 0, (n - 1) * gap)
      local i = floor(H.off / gap + 0.5) + 1
      if i ~= H.lv then H.setLevel(i) end
    end
    if not H.drag or A.now - H.drag > 0.4 then H.off = (H.lv - 1) * gap H.drag = nil end
    H.kx = x0 + H.off
    A.setPos(e, H.kx, cy) A.setVel(e, 0, 0)
  end
  H.cx, H.cy = cx, cy
end

---------------------------------------------------------------- the player's voice
local ORDERS = {
  {{"peace"}, "peace"}, {{"war", "attack", "fight", "conquer"}, "war"},
  {{"build", "house", "city", "town", "country", "castle"}, "build"}, {{"food", "eat", "farm", "hungry"}, "food"},
  {{"invent", "tool", "weapon", "design"}, "invent"}, {{"learn", "discover", "research", "try"}, "experiment"},
  {{"explore", "search", "travel"}, "explore"}, {{"talk", "chat", "speak"}, "chat"}, {{"rest", "sleep"}, "rest"},
}
local STOP = {stop = true, ["end"] = true, no = true, never = true, dont = true, against = true}
function W.order(s)                              -- "build a city" -> build, "stop the war" -> peace
  local a, stop
  for w in s:lower():gsub("'", ""):gmatch("%a+") do
    if STOP[w] then stop = true end
    for _, o in ipairs(ORDERS) do for _, k in ipairs(o[1]) do
      if not a and (w == k or w == k .. "s" or (#k > 3 and w:sub(1, #k) == k)) then a = o[2] end
    end end
  end
  if a == "war" and stop then a = "peace" end
  return a
end
function W.hear(s)
  W.tell("The Creator: \"" .. s .. "\"")
  local a = W.order(s)
  local yes, no = 0, 0
  local y1, n1
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      if n.god + rnd() * 0.6 > 0.15 then
        yes = yes + 1 y1 = y1 or n
        if a and X[a] then n.order = {a = a, t = W.t + 120} end
        M.remember(n, "voice", "the voice in the sky said \"" .. s .. "\"", 2)
      else no = no + 1 n1 = n1 or n end
    end
  end
  if y1 then W.say(y1, "yes", {q = s}, true) elseif n1 then W.say(n1, "no", {q = s}, true) end
  if yes > no then
    if a == "peace" then for _, r in pairs(W.rel) do r.op = min(1, r.op + 0.4) if r.st == "war" then W.endWar(r) break end end end
    if a == "war" and CFG.WARS then
      for _, r in pairs(W.rel) do r.op = r.op - 0.6 if r.st ~= "war" then W.declare(r, r.a, r.b, "an order from the sky") break end end
    end
  end
end

---------------------------------------------------------------- main flow
local errs = 0
local function guard(f, ...)
  local ok, e = pcall(f, ...)
  if not ok then errs = errs + 1 W.err = tostring(e) if errs <= 5 then A.log("[cube error] " .. W.err) end end
  return ok
end
function W.wake()
  W.awake, W.wokeT = true, A.now
  local d = Z.read(str("load")) or Z.read(A.m("getvar", "cube_of_knowledge"))
  local lows = {}
  for _, e in ipairs(W.sleep) do local t = {} if A.valid(e) then B.attach(t, e) lows[#lows + 1] = t.y - t.foot end end
  table.sort(lows)
  if #lows > 0 then W.gy = lows[floor(#lows / 2) + 1] end
  if d then local ok, err = pcall(Z.world, d) if not ok then A.log("could not read the save: " .. tostring(err)) end end
  for _, e in ipairs(W.sleep) do W.awaken(e) end
  W.sleep = {}
  W.discover()
  for _, n in ipairs(W.npcs) do for _, m in ipairs(n.mem) do if m.k == "born" then n.god = n.god end end end
  W.seedNodes()
  H.build()
  H.setLevel(3)
  W.tell(d and "The minds have returned. Everyone remembers the past." or "The cube is gone... and everyone began to think.", true)
  for i, n in ipairs(W.npcs) do
    if W.speed <= 3 then B.push(n, 0, 3) end
    n.reply = {k = d and "recall" or "wake", v = {}, t = A.now + 0.5 + i * 0.9}
  end
end
function W.setup()
  if W.ready then return end
  W.ready = true
  A.tplKey = {}
  local b = try(IN.block)
  local be = A.wrap(b)
  if be then A.tpl.block = {id = b, e = be} A.tplKey[A.key(be)] = true end
  local raw = try(IN.items)
  if type(raw) == "table" then
    for i = 1, #raw do
      local e = A.wrap(raw[i])
      if e then
        local k = A.classify(A.name(e))
        A.tplKey[A.key(e)] = true
        if k and MATERIAL[k] or not k then if not A.tpl.block then A.tpl.block = {id = raw[i], e = e} end
        elseif not A.tpl[k] then A.tpl[k] = {id = raw[i], e = e} end
      end
    end
  end
  local cube = A.wrap(try(IN.cube))
  local x, y
  if cube then x, y = A.pos(cube)
  else
    x, y = xy(A.m("chippos"))
    if not x then local c = A.wrap(A.m("chipent")) if c then x, y = A.pos(c) end end
    if not x then x, y = xy(A.m("campos")) end
  end
  W.cx, W.gy = x or 0, (y or 1) - 0.5
  if cube then
    A.tplKey[A.key(cube)] = true
    A.mine[A.key(cube)] = true
    Q.set(cube, false) Q.st = "ready"
  else
    P.take(W.cx, W.gy + 1.8, {0.7, 0.3, 1}, function(e)
      if e then A.e(e, "freeze", false) Q.set(e, true) Q.x, Q.y = W.cx, W.gy + 1.8 end
      Q.x, Q.y, Q.st = W.cx, W.gy + 1.8, "ready"
    end)
  end
  -- spawn NPCs if there aren't enough in the scene
  local have = 0
  for _, e in ipairs(A.list(try(IN.npcs))) do have = have + 1 end
  for _, e in ipairs(A.scan(W.cx, W.gy, CFG.WORLD_R + 15)) do
    local r = A.wrap(A.e(e, "root")) or e
    if A.key(r) == A.key(e) and A.isLiving(e, A.name(e)) then have = have + 1 end
  end
  for i = 1, CFG.MIN_NPCS - have do
    local side = i % 2 == 0 and 1 or -1
    A.spawn("human", W.cx + side * (6 + (i % 4) * 2.2 + (i > 4 and 6 or 0)), W.gy + 1.8, function(l) if l then W.sleep[#W.sleep + 1] = l[1] end end)
  end
end
function W.settle(dt)                            -- new wanderers arrive when few people are left
  local alive = 0
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then alive = alive + 1
    elseif A.now - n.deadT > 25 then
      if n.own or not A.valid(n.root) then if A.valid(n.root) then A.destroy(n.root) end remove(W.npcs, i) end
    end
  end
  W.alive = alive
  W.wander = (W.wander or 0) + dt
  if CFG.MIN_NPCS > 0 and alive + (W.births or 0) < CFG.MIN_NPCS and W.wander > (alive < 4 and 40 or 100) then
    W.wander = 0
    W.births = (W.births or 0) + 1
    A.spawn("human", W.cx + (rnd() - 0.5) * 30, W.groundAt(W.cx) + 1.8, function(l)
      W.births = W.births - 1
      local n = l and W.awaken(l[1])
      if n then W.tell("A wanderer arrived from far away: " .. n.name .. ".") end
    end)
  end
end
function W.step(dt)                              -- one step of the simulation
  W.t = W.t + dt
  W.sub = dt
  for _, n in ipairs(W.npcs) do
    if not n.dead and not guard(X.step, n, dt) then n.job, n.goal = nil, nil end   -- one NPC's error must not affect the others
  end
  W.growNodes(dt)
  for i = #W.towns, 1, -1 do S.tick(W.towns[i], dt) end
  W.dipT = (W.dipT or 0) + dt
  if W.dipT > 12 then W.dipT = 0 W.diplomacy() end
  W.settle(dt)
end
function W.tick(dt)
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then
      if not B.read(n) then
        n.vanish = (n.vanish or 0) + 1
        if n.vanish > 2 then
          n.dead, n.deadT = true, A.now - 99
          if n.home then n.home.pop = n.home.pop - 1 end
          W.tell(n.name .. " suddenly vanished.")
          for _, o in ipairs(W.npcs) do if not o.dead and abs(o.x - n.x) < 12 then M.remember(o, "loss", n.name .. " vanished before my eyes", 4, n.name) o.god = o.god - 0.1 end end
        end
      end
      if n.flash then
        n.flash = n.flash - dt
        if n.flash <= 0 then n.flash = nil B.tint(n, n.home and U.shade(W.colorOf(n.home), 0.55) or {1, 1, 1})
        else B.tint(n, {1, 0.95, 0.6 + 0.4 * sin(A.now * 20)}) end
      end
      if n.reply and A.now > n.reply.t then local r = n.reply n.reply = nil W.say(n, r.k, r.v, true) end
    end
  end
  if W.speed > 0 then
    local total = dt * W.speed
    local k = max(1, math.ceil(total / 0.5))
    for _ = 1, k do W.step(total / k) end
  end
  for _, n in ipairs(W.npcs) do if not n.dead then B.drive(n, dt) end end
  P.sweep()
  if A.now - (W.scanT or -9) > 3 then W.scanT = A.now W.discover() W.fixNodes() W.fixTowns() end
  if A.now - (W.saveT or A.now) > CFG.AUTOSAVE then W.saveT = A.now Z.save() end
  W.saveT = W.saveT or A.now
  if not W.debug and W.wokeT and A.now - W.wokeT > 15 then
    W.debug = A.report() .. (W.err and " | ERROR: " .. W.err or "")
    A.log("[bridge] " .. W.debug)
  end
  local say = str("say")
  if say ~= (W.lastHeard or "") then W.lastHeard = say if #say > 0 then W.hear(say) end end
end
function W.fixNodes()                            -- put resources on the ground as the terrain is learned
  for _, nd in ipairs(W.nodes) do
    local g = W.ground[floor(nd.x / 3)]
    if g and not nd.loose and abs(g - (nd.gy or W.gy or 0)) > 0.25 then
      nd.gy = g
      for _, p in ipairs(nd.ents) do A.setPos(p[1], nd.x, g + W.bs * p[3]) end
    end
  end
end
function W.fixTowns()                            -- buildings too
  local function fit(b)
    local g = b.g and W.ground[floor((b.x + b.w / 2) / 3)]
    if not g or abs(g - b.g) < 0.2 then return end
    for _, sl in ipairs(b.blocks) do
      sl.y = sl.y + g - b.g
      if sl.e and A.valid(sl.e) then A.setPos(sl.e, sl.x, sl.y) end
    end
    b.g = g
  end
  for _, s in ipairs(W.towns) do
    for _, b in ipairs(s.blds) do fit(b) end
    if s.project then fit(s.project) end
  end
end
function W.status()
  local iq, c = 0, 0
  for _, n in ipairs(W.npcs) do if not n.dead then iq = iq + M.iq(n) c = c + 1 end end
  iq = c > 0 and floor(iq / c) or 0
  return c, iq
end
local function emit()
  outputs.string.chat = W.chat
  outputs.string.event = W.event
  outputs.string.save = W.save or ""
  outputs.string.debug = W.debug or ""
  local c, iq, wars = 0, 0, 0
  if W.awake then
    if A.now - (W.statT or -9) > 0.5 then W.statT = A.now W.s1, W.s2 = W.status() end
    c, iq = W.s1, W.s2
    for _, r in pairs(W.rel) do if r.st == "war" then wars = wars + 1 end end
    outputs.string.status = "x" .. W.speed .. " | Day " .. W.day() .. " | " .. ERAS[W.era()] .. " | Population " .. c ..
      " | IQ " .. iq .. " | Towns " .. #W.towns .. " | Countries " .. #W.nations .. (wars > 0 and " | WAR" or "")
  else outputs.string.status = "The Cube of Knowledge is waiting: interact with it" end
  outputs.num.speed_now = W.speed
  outputs.num.population = c
  outputs.num.iq = iq
  outputs.num.nations = #W.nations
  outputs.num.wars = wars
end

---------------------------------------------------------------- functions the game calls
function OnInit()
  pcall(function() math.randomseed(os.time()) end)
  guard(W.setup)
end
function OnTick()
  local dt = A.clock()
  if not W.ready then guard(W.setup) end
  guard(A.pump)
  guard(Q.tick, dt)
  if W.awake then guard(H.tick, dt) guard(W.tick, dt) end
  guard(emit)
end
function OnActivated()
  if A.ticks < 10 then return end                -- ignore the first signal while the chip starts
  if W.awake then H.setLevel(H.lv % #CFG.SPEEDS + 1) else Q.go() end
end
function OnDeactivated() guard(Z.save) end
function OnSpawned(requestId, entities) guard(A.onSpawned, requestId, entities) end
function OnDestroy() guard(Z.save) end
try(function() CUBE_TEST(W, M, CFG, P) end)       -- only for the test scene; does nothing in the game
