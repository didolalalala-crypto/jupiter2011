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
  MAX_NPCS   = 22,    -- highest population births can reach
  MAX_BLOCKS = 1500,  -- total parts for buildings, tools, resources and the bar
  DETAIL     = 2,     -- looks: 0 plain blocks, 1 simple, 2 detailed, 3 very detailed
  GAME_TOOLS = false, -- true: use the game's own tool objects when their names are found
  WORLD_R    = 42,    -- livable area on each side of the center (meters)
  RISE       = 1.0,   -- how many meters the cube rises
  RISE_TIME  = 2.2,   -- rise time (seconds)
  FADE_TIME  = 4.5,   -- fade time (seconds)
  BLOCK      = 0,     -- block size (meters); 0 = measure it, or 1 if it can't
  WALK       = 2.2,   -- walking speed (m/s)
  TPS        = 20,    -- ticks per second if no clock can be read
  BAR_UP     = 7,     -- height of the bar above ground if the camera can't be read
  SALVAGE    = true,  -- may they collect and use materials lying around
  NIGHT      = true,  -- windows and lamps light up at night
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
function U.mix(a, b, k) return {U.lerp(a[1], b[1], k), U.lerp(a[2], b[2], k), U.lerp(a[3], b[3], k)} end
function U.mul(c, k) return {min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k)} end
function U.shade(c, k) return {U.lerp(c[1], 1, k), U.lerp(c[2], 1, k), U.lerp(c[3], 1, k)} end
local atan2 = math.atan2 or math.atan
function U.deg(dx, dy) return atan2(dy, dx) * 57.29578 end
function U.dice(seed)                           -- repeatable dice: the same seed always gives the same house
  local s = (floor(seed) * 7919 + 104729) % 2147483647
  return function(a, b)
    s = (s * 48271) % 2147483647
    local r = s / 2147483647
    if a then return a + (b - a) * r end
    return r
  end
end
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
  order   = {"setSortingOrder", "setOrderInLayer", "setRenderOrder", "setOrder", "setZIndex"},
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
  local rq = {kind = kind, x = x, y = y, cb = cb, arg = arg, n = 0}
  if kind == "human" then insert(A.q, 1, rq) else A.q[#A.q + 1] = rq end        -- people before walls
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
  local budget, i, looked = 6, 1, 0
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
  local now = try(function() return os.time() end)
  if type(now) == "number" and now ~= A.tick0 then       -- real ticks per second, to notice a slow phone
    if A.tick0 and now - A.tick0 == 1 then
      local k = A.ticks - A.tickN
      A.rate = A.rate and U.lerp(A.rate, k, 0.15) or k
      A.peak = max(A.peak or 0, A.rate)
    end
    A.tick0, A.tickN = now, A.ticks
  end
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
  t = 0, speed = 1, awake = false, cx = 0, gy = nil, bs = 1, bh = 1,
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

---- block pool: every visible part (wall, roof, blade, leaf...) is a resized, turned and
---- colored copy of one block. Parts that are no longer needed are reused.
local P = {free = {}, n = 0, rubble = {}, fails = 0}
function P.cap() return min(CFG.MAX_BLOCKS, P.limit or 1e9) end
function P.size(e, w, h)
  if W.fancy == false then return end
  A.e(e, "scale", (w or W.bs) / W.bs, (h or W.bh) / W.bh)
end
function P.set(e, x, y, c, a, w, h, rot, z)
  P.size(e, w, h)
  A.e(e, "collide", false)
  A.setPos(e, x, y)
  A.setVel(e, 0, 0)
  A.e(e, "rot", rot or 0)
  A.e(e, "freeze", true)
  if z then A.e(e, "order", z) end
  A.color(e, c, a)
end
local function measure(e)                       -- how big is one block, and can it be resized?
  P.sized = true
  local w, h = xy(A.e(e, "size"))
  if CFG.BLOCK > 0 then W.bs, W.bh = CFG.BLOCK, CFG.BLOCK
  elseif w and w > 0.1 and w < 6 then W.bs, W.bh = w, (h and h > 0.1 and h < 6) and h or w end
  A.e(e, "scale", 1, 1) A.e(e, "rot", 0)
  W.fancy = CFG.DETAIL > 0 and A.has("scale") and true or false
  W.turn = A.has("rot") and true or false
end
function P.take(x, y, c, cb, arg)
  while #P.free > 0 do
    local e = remove(P.free)
    if A.valid(e) then P.set(e, x, y, c) cb(e, arg) return true end
    P.n = P.n - 1
  end
  if P.n >= P.cap() or A.dead("block") then return false end
  P.n = P.n + 1
  A.spawn("block", x, y, function(l)
    local e = l and l[1]
    if not e then
      P.n = P.n - 1
      P.fails = P.fails + 1
      if P.sized and P.fails >= 4 then P.limit = max(60, P.n) end    -- the game refuses more objects
      cb(nil, arg)
      return
    end
    P.fails = 0
    if not P.sized then measure(e) end
    P.set(e, x, y, c) cb(e, arg)
  end)
  return true
end
function P.give(e)
  if not A.valid(e) then P.n = P.n - 1 return end
  P.set(e, 0, (W.gy or 0) - 60, {0, 0, 0}, 0)
  P.free[#P.free + 1] = e
end
-- a slot describes one part: x, y, w, h, rot, z, c, a. It gets its block as soon as one is ready.
function P.fit(sl) P.set(sl.e, sl.x, sl.y, sl.c, sl.a, sl.w, sl.h, sl.rot, sl.z) end
function P.put(sl)
  return P.take(sl.x, sl.y, sl.c, function(e, a)
    if a.gone then if e then P.give(e) end return end
    a.e = e
    if e then
      if a.paint then a.c = a.paint(a) end       -- colors may have changed while the block was spawning
      P.fit(a)
    end
  end, sl)
end
function P.drop(sl)
  sl.gone = true
  if sl.e then P.give(sl.e) sl.e = nil end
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
  -- slow phone: stop adding parts when the game drops far below its usual speed
  if A.peak and A.peak > 10 and A.rate < A.peak * 0.55 and P.n > 260 and not P.slow then
    P.slow, P.limit = true, P.n
    A.log("[bridge] the game is getting slow, no more parts will be added (" .. P.n .. ")")
  end
end
