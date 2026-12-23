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
  MIN_NPCS   = 6,     -- with fewer NPCs in the scene, copies of them are added (0 = off)
  MAX_NPCS   = 22,    -- highest population births can reach
  MAX_BLOCKS = 1500,  -- total parts for buildings, tools, resources and the bar
  DETAIL     = 2,     -- looks: 0 plain blocks, 1 simple, 2 detailed, 3 very detailed
  GAME_TOOLS = true,  -- use the game's own axes, hammers, swords ... (inventions are always drawn)
  PROPS      = true,  -- barrels, chairs, lamps and other real objects around the houses
  WORLD_R    = 42,    -- livable area on each side of the center (meters)
  RISE       = 2.4,   -- how many meters the crystal rises
  RISE_TIME  = 2.6,   -- seconds until the symbols shoot into it
  WAVE       = 20,    -- speed of the shock wave (meters per second)
  SHAKE      = true,  -- the camera trembles during the burst of light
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
function U.any(t) for _ in pairs(t) do return true end return false end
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
  size    = {"getSize", "getBaseSize"},
  bounds  = {"getBounds", "getFullBounds", "getColliderBounds"},
  spin    = {"setAngularVelocity"},
  weight  = {"setGravityScale"},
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
  camset = {"camera", {"setPosition"}},
  camsize= {"camera", {"getZoom", "getOrthographicSize", "getSize"}},
  all    = {"entity", {"all", "getAll"}},
  find   = {"entity", {"find"}},
  items  = {"spawn", {"getItems"}},
  itemstr= {"spawn", {"getItemsString", "getItemsAsString", "getItemsStr", "getItemString"}},
  all2   = {"world", {"getEntities", "getAllEntities", "findEntities", "getAll", "findAll"}},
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
  camera = try(function() return camera end),  world = try(function() return world end),  entity = try(function() return entity end),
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
      st.miss = (st.miss or 0) + 1               -- the function exists, but not every object can do it
      if st.miss < 8 or not names[st.i + 1] then return false end
      st.miss = 0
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
A.idOf = {}                                      -- object -> id, so everything is recognized again
A.byId = {}
function A.wrap(v)
  if v == nil then return nil end
  local t = type(v)
  if t == "number" or t == "string" then
    if v == 0 or v == "" then return nil end
    local e = A.byId[v]
    if e == nil then
      e = try(function() return Entity(v) end)
      if e == nil then return nil end
      A.byId[v], A.idOf[e] = e, v
    end
    if A.valid(e) then return e end
    A.byId[v], A.idOf[e] = nil, nil
    return nil
  end
  if A.valid(v) then return v end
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
function A.id(e)                                 -- the number of an object, if the game tells it
  local id = A.idOf[e]
  if id ~= nil then return id end
  id = A.e(e, "id")
  if id == nil then for _, f in ipairs({"id", "ID", "entityId", "_id"}) do
    local v = try(field, e, f)
    if type(v) == "number" or type(v) == "string" then id = v break end
  end end
  if id ~= nil then
    A.idOf[e] = id
    if A.byId[id] == nil then A.byId[id] = e end
  end
  return id
end
function A.key(e) local id = A.id(e) return id ~= nil and tostring(id) or tostring(e) end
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
    if #t == 0 then for k, v in pairs(t) do      -- some lists are written as id = object
      local e = type(v) ~= "boolean" and A.wrap(v) or A.wrap(k)
      if e then out[#out + 1] = e end
    end end
  end
  return out
end
function A.log(s) pcall(function() print(s) end) end

---- spawning: the answer arrives in OnSpawned, wrong names are dropped
local ALIAS = {
  human = {"human", "Human", "melon", "Melon", "living_human", "living_melon", "pumpkin", "corn"},
  block = {"plastic_plate", "snow_block", "block_snow", "brick", "crate_wood", "plastic_block", "block_plastic", "block_concrete", "crate_metal", "crate", "Crate", "box", "wooden_box", "Brick"},
  axe = {"axe", "Axe"}, hammer = {"hammer", "Hammer"}, sword = {"sword", "Sword", "katana"},
  spear = {"spear", "Spear"}, pickaxe = {"pickaxe", "Pickaxe"}, bow = {"bow", "Bow", "crossbow"},
  cannon = {"cannon", "Cannon"},
}
function A.spawn(kind, x, y, cb, arg, src)
  local rq = {kind = kind, x = x, y = y, cb = cb, arg = arg, n = 0, src = not A.noClone and src or nil}
  if kind == "human" then insert(A.q, 1, rq) else A.q[#A.q + 1] = rq end        -- people before walls
end
local function finish(rq, list) rq.cb(list, rq.arg) end
local function mark(list)
  for _, e in ipairs(list) do
    A.mine[A.key(e)] = true
    if A.id(e) == nil then A.anon = true end     -- own parts can't be told apart from the player's objects
  end
end
local function failed(rq)
  local st = A.alias[rq.kind]
  st.busy = false
  if rq.ai ~= 0 or st.cok then return finish(rq, nil) end
  st.mode = max(st.mode or 1, (rq.mode or 1) + 1)            -- copying didn't work this way, try the next one
  insert(A.q, 1, rq)
end
local function succeeded(rq, list)
  local st = A.alias[rq.kind]
  st.busy = false
  if rq.ai == 0 then st.cok = true else st.ok = true end
  mark(list)
  finish(rq, list)
end
---- Nobody knows the exact names of the game's objects. Several names are tried at the same time and the
---- best one that really appears wins. A name the game doesn't know may never be answered, so don't wait long.
local function probe(st, rq)
  local names = ALIAS[rq.kind] or {}
  local pr = {t = A.now, got = {}, left = 0, from = st.i}
  pr.to = min(#names, st.i + (rq.kind == "human" and st.i == 1 and 0 or 4))
  st.probe = pr
  local high = rq.kind == "human" and 0 or 13    -- out of sight
  for i = pr.from, pr.to do
    local rid = A.m("create", names[i], rq.x + (i - pr.from) * 1.5 * (high > 0 and 1 or 0), rq.y + high)
    if type(rid) == "number" or type(rid) == "string" then
      local l = A.early[rid]
      A.early[rid] = nil
      if l then if #l > 0 then mark(l) pr.got[i] = l end
      else pr.left = pr.left + 1 A.wait[rid] = {probe = pr, st = st, i = i, t = A.now} end
    elseif rid then
      local e = A.wrap(rid)                      -- some versions return the object at once
      if e then mark({e}) pr.got[i] = {e} end
    end
  end
end
local function fits(kind, e)                     -- a plain part should be small and more or less square
  if kind ~= "block" then return true end
  local w, h = A.size(e)
  return not w or max(w, h) < 6 and min(w, h) > 0.08 and max(w, h) / min(w, h) < 2.6
end
local function judge(kind, st)
  local pr = st.probe
  local any = U.any(pr.got)
  if pr.left > 0 and A.now - pr.t < (any and 0.5 or 1.5) then return end
  st.probe, pr.done = nil, true
  local best
  for pass = 1, 2 do
    for i = pr.from, pr.to do
      local l = pr.got[i]
      if l and not best and A.valid(l[1]) and (pass == 2 or fits(kind, l[1])) then best = i end
    end
  end
  for i, l in pairs(pr.got) do if i ~= best then A.destroy(l[1]) end end
  if best then st.i, st.ok, st.spare = best, true, pr.got[best]
  else
    st.i = pr.to + 1
    if st.i > #(ALIAS[kind] or {}) then
      if kind == "block" and A.tplBlock then A.tpl.block, A.tplBlock = A.tplBlock, nil else st.dead = true end     -- then the wired object after all
    end
  end
end
local function answer(rq, l)                     -- an object for a probe arrived
  local pr, st = rq.probe, rq.st
  pr.left = pr.left - 1
  if #l == 0 then return end
  mark(l)
  if not pr.done then pr.got[rq.i] = l
  elseif not st.ok then st.i, st.ok, st.dead, st.spare = rq.i, true, nil, l            -- slow, but it works
  else A.destroy(l[1]) end
end
local function issue(rq)
  local st = A.alias[rq.kind]
  if not st then st = {i = 1}; A.alias[rq.kind] = st end
  if st.busy then return false end               -- copying is not proven yet, wait in line
  local rid
  local tpl = rq.src or A.tpl[rq.kind]
  if tpl and not st.noTemplate and A.valid(tpl.e) then   -- copy the item the player wired, or an NPC
    st.mode = st.mode or 1
    if st.mode > 2 then
      if rq.src then rq.src, st.mode = nil, nil A.noClone = true else st.noTemplate = true end
      return issue(rq)
    end
    rid = A.m("clone", st.mode == 1 and tpl.id or tpl.e, rq.x, rq.y)
    if rid == nil or rid == false then st.mode = st.mode + 1 return issue(rq) end
    rq.ai, rq.mode = 0, st.mode
    if not st.cok then st.busy = true end
  else
    if st.dead then finish(rq, nil) return true end
    if not st.ok then
      if not st.probe then probe(st, rq) end
      return false
    end
    rq.ai = st.i
    local l = st.spare
    if l then
      st.spare = nil
      if A.valid(l[1]) then
        if rq.kind ~= "human" then A.setPos(l[1], rq.x, rq.y) A.setVel(l[1], 0, 0) end
        succeeded(rq, l)
        return true
      end
    end
    rid = A.m("create", ALIAS[rq.kind][st.i], rq.x, rq.y)
  end
  if rid == nil or rid == false then failed(rq) return true end
  if type(rid) ~= "number" and type(rid) ~= "string" then
    local e = A.wrap(rid)
    if e then succeeded(rq, {e}) return true end
  end
  rq.t = A.now
  if A.early[rid] ~= nil then
    local l = A.early[rid]; A.early[rid] = nil
    if l and #l > 0 then succeeded(rq, l) else failed(rq) end
  else A.wait[rid] = rq end
  return true
end
function A.dead(kind) local s = A.alias[kind] return s and s.dead end
function A.pump()
  for kind, st in pairs(A.alias) do if st.probe then judge(kind, st) end end
  local budget, i, looked = 6, 1, 0
  while budget > 0 and A.q[i] and looked < 30 do
    looked = looked + 1
    local rq = remove(A.q, i)
    if issue(rq) then budget = budget - 1 else insert(A.q, i, rq) i = i + 1 end
  end
  for id, rq in pairs(A.wait) do
    local st = rq.st or A.alias[rq.kind]
    if A.now - rq.t > (rq.probe and 20 or (st.ok or st.cok) and 4 or 1.5) then
      A.wait[id] = nil
      if not rq.probe then failed(rq) end
      break
    end
  end
end
function A.onSpawned(id, ents)
  local l = A.list(ents)
  local rq = A.wait[id]
  if rq then
    A.wait[id] = nil
    if rq.probe then answer(rq, l)
    elseif #l > 0 then succeeded(rq, l) else failed(rq) end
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

---- part pool: every visible part (wall, roof, blade, leaf...) is a resized, turned and tinted copy
---- of a real object: planks for wood, bricks, metal, glass, wheels ... and a plain block for the rest.
---- Parts that are no longer needed are reused.
local P = {free = {}, nfree = 0, n = 0, rubble = {}, fails = 0, nat = {}, kindOf = {}, bad = {}}
function P.cap() return min(CFG.MAX_BLOCKS, P.limit or 1e9) end
function P.used() return P.n - P.nfree end
function P.size(e, w, h)
  if W.fancy == false then return end
  local q = P.nat[P.kindOf[e] or "plain"]
  local nw, nh = q and q[1] or W.bs, q and q[2] or W.bh
  A.e(e, "scale", (w or nw) / nw, (h or nh) / nh)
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
function A.size(e)                              -- real width and height
  local w, h = xy(A.e(e, "size"))
  if w and w > 0.02 then return w, (h and h > 0.02) and h or w end
  local a, b, c, d = A.e(e, "bounds")
  if type(a) == "table" then
    local mn, mx = try(field, a, "min"), try(field, a, "max")
    if mn and mx then
      local x1, y1 = xy(mn)
      local x2, y2 = xy(mx)
      if x1 and x2 then return abs(x2 - x1), abs(y2 - y1) end
    end
    w, h = try(field, a, "width") or try(field, a, "w"), try(field, a, "height") or try(field, a, "h")
    if type(w) == "number" then return w, type(h) == "number" and h or w end
  elseif type(d) == "number" then
    local x, y = A.pos(e)
    if x and a <= x and c >= x and b <= y and d >= y then return c - a, d - b end      -- left, bottom, right, top
    return c, d                                                                       -- x, y, width, height
  end
end
local function measure(e, kind)                 -- how big is the object, and can it be resized?
  A.e(e, "scale", 1, 1) A.e(e, "rot", 0)
  local w, h = A.size(e)
  if w and w > 0.04 and w < 15 and h > 0.04 and h < 15 then P.nat[kind] = {w, h}
  elseif kind ~= "plain" then return false       -- without its size it can't be used for building
  end
  if kind == "plain" then
    P.sized = true
    if CFG.BLOCK > 0 then P.nat.plain = {CFG.BLOCK, CFG.BLOCK} end
    local q = P.nat.plain or {1, 1}
    P.nat.plain = q
    W.fancy = CFG.DETAIL > 0 and A.has("scale") and true or false
    W.turn = A.has("rot") and true or false
    if W.fancy then W.bs, W.bh = 1, 1 else W.bs, W.bh = q[1], q[2] end
  end
  return true
end
function P.kind(k)                              -- the pool that is really available for this material
  if k == "stone" and (P.bad.stone or not ALIAS.mat_stone) then k = "brick" end      -- no stone in the game: gray bricks
  if not k or k == "plain" or P.bad[k] or W.fancy == false or not ALIAS["mat_" .. k] then return "plain" end
  return k
end
local function reuse(kind)
  local l = P.free[kind]
  while l and #l > 0 do
    local e = remove(l)
    P.nfree = P.nfree - 1
    if A.valid(e) then return e end
    P.n = P.n - 1
  end
end
function P.take(x, y, c, cb, arg, want)
  local kind = P.kind(want)
  local e = reuse(kind)
  if not e and P.n >= P.cap() and P.nfree > 0 then
    for k in pairs(P.free) do e = e or reuse(k) end
    if e then                                    -- the limit is reached: swap an unused part for the material needed now
      A.destroy(e)
      if not A.valid(e) then P.kindOf[e] = nil P.n = P.n - 1 e = nil end
    end
  end
  if e then P.set(e, x, y, c) cb(e, arg) return true end
  if P.n >= P.cap() or kind == "plain" and A.dead("block") then return false end
  P.n = P.n + 1
  A.spawn(kind == "plain" and "block" or "mat_" .. kind, x, y, function(l)
    local e = l and l[1]
    if e and not P.nat[kind] and not measure(e, kind) then A.destroy(e) e = nil end
    if not e then
      P.n = P.n - 1
      if kind ~= "plain" and not P.nat[kind] then      -- this object doesn't work: build with the plain block instead
        P.bad[kind] = true
        if not P.take(x, y, c, cb, arg, "plain") then cb(nil, arg) end
        return
      end
      P.fails = P.fails + 1
      if P.sized and P.fails >= 4 then P.limit = max(60, P.n) end    -- the game refuses more objects
      cb(nil, arg)
      return
    end
    P.fails = 0
    P.kindOf[e] = kind
    P.set(e, x, y, c) cb(e, arg)
  end)
  return true
end
function P.give(e)
  if not A.valid(e) then P.n = P.n - 1 P.kindOf[e] = nil return end
  P.set(e, 0, (W.gy or 0) - 60, {0, 0, 0}, 0)
  local k = P.kindOf[e] or "plain"
  P.free[k] = P.free[k] or {}
  insert(P.free[k], e)
  P.nfree = P.nfree + 1
end
-- a slot describes one part: x, y, w, h, rot, z, c, a, item. It gets its object as soon as one is ready.
function P.tint(e, c)                           -- textured objects keep their own look and only get a shade
  if (P.kindOf[e] or "plain") == "plain" then return c end
  local l = max(c[1], c[2], c[3], 0.01)
  return {U.lerp(c[1] / l, 1, 0.45) * U.lerp(l, 1, 0.5), U.lerp(c[2] / l, 1, 0.45) * U.lerp(l, 1, 0.5), U.lerp(c[3] / l, 1, 0.45) * U.lerp(l, 1, 0.5)}
end
function P.color(e, c, a) A.color(e, P.tint(e, c), a) end
function P.fit(sl)
  if sl.natural then                             -- a real object in its own size, standing on the ground
    local q = P.nat[P.kindOf[sl.e] or "plain"] or {1, 1}
    local f = min(1, sl.natural / max(q[1], q[2]))
    sl.w, sl.h = q[1] * f, q[2] * f
    sl.y = sl.base + sl.h / 2
    if sl.dy then sl.dy = sl.h / 2 end
  end
  P.set(sl.e, sl.x, sl.y, P.tint(sl.e, sl.c), sl.a, sl.w, sl.h, sl.rot, sl.z)
end
function P.put(sl)
  return P.take(sl.x, sl.y, sl.c, function(e, a)
    if a.gone then if e then P.give(e) end return end
    if e and a.natural and (P.kindOf[e] or "plain") == "plain" then        -- no such object: draw it, or leave it out
      P.give(e)
      if a.instead then a.instead(a) end
      return
    end
    a.e = e
    if e then
      if a.paint then a.c = a.paint(a) end       -- colors may have changed while the part was spawning
      P.fit(a)
    end
  end, sl, sl.item)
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
---------------------------------------------------------------- the game's own objects
-- The game can list everything it can spawn. From that list the mod picks planks, bricks, metal, glass,
-- wheels, tools, barrels ... by their names, so it never has to guess an exact name.
local IT = {names = {}, low = {}}
local PICK = {                                   -- wanted words, best first / words that rule an object out
  plain  = {{"plastic plate", "plastic block", "block plastic", "snow block", "block snow", "snow", "plastic", "white block", "concrete block", "block concrete", "concrete", "paper", "foam", "block", "cube"}, {"ball", "gun", "bottle", "crate", "melon", "bag", "chip"}},
  wood   = {{"wood plank", "wooden plank", "plank wood", "plank", "wood board", "wooden board", "board", "wood block", "block wood", "wood wall", "wood beam", "log", "wood"}, {"crate", "chair", "table", "stick", "door", "sword", "gun", "box", "barrel", "bow", "skate", "chip", "circuit", "key"}},
  brick  = {{"brick wall", "wall brick", "bricks", "brick"}, {"gun"}},
  stone  = {{"stone block", "block stone", "stone wall", "stone", "rock", "granite", "concrete wall", "concrete"}, {"grind", "sword", "axe", "gem"}},
  metal  = {{"metal plate", "plate metal", "metal sheet", "metal block", "block metal", "metal wall", "steel plate", "steel", "iron plate", "metal beam", "iron", "metal"}, {"rod", "pipe", "crate", "detector", "ball", "bat", "door", "barrel", "chair", "maiden"}},
  glass  = {{"glass panel", "panel glass", "glass pane", "glass plate", "glass block", "block glass", "glass wall", "window", "glass"}, {"bottle", "cup", "wine", "jar", "sun", "hour", "magnif", "eye"}},
  leaf   = {{"leaves", "leaf", "bush", "hedge", "grass", "moss"}, {"cutter", "blower"}},
  wheel  = {{"wheel", "tire", "tyre"}, {"chair", "steer", "barrow", "saw"}},
  tree   = {{"tree", "palm", "fir", "oak"}, {"house"}},
  barrel = {{"wood barrel", "wooden barrel", "barrel"}, {"gun", "explos", "red", "oil", "nuclear", "toxic"}},
  chair  = {{"chair", "stool", "bench"}, {"electric", "wheel"}},
  table  = {{"table", "desk"}, {"tennis", "turn"}},
  lamp   = {{"street lamp", "lamp", "lantern", "torch"}, {"weld", "blow"}},
  flower = {{"flower", "pot", "cactus pot"}, {"cook", "tea"}},
  box    = {{"teabox", "cardboard", "box", "chest", "suitcase", "basket", "bucket"}, {"music", "crate", "trash", "ammo", "fuse", "glove"}},
  anvil  = {{"anvil", "weight"}, {}},
  bed    = {{"bed", "sofa", "couch"}, {}},
  axe = {{"axe", "hatchet"}, {"pick", "battle"}}, pickaxe = {{"pickaxe", "pick"}, {"guitar"}}, hammer = {{"hammer", "sledge", "mallet"}, {"war", "jack"}},
  sword = {{"sword", "katana", "machete", "saber", "knife"}, {"laser"}}, spear = {{"spear", "pike", "lance", "halberd", "trident"}, {}},
  bow = {{"crossbow", "bow", "pistol", "rifle", "musket"}, {"rain", "tie", "elbow"}}, cannon = {{"cannon", "bazooka", "rocket launcher", "minigun", "launcher"}, {"ball"}},
  drill = {{"drill"}, {}}, laser = {{"laser gun", "laser rifle", "plasma", "laser"}, {"pointer", "sensor", "wall"}},
}
local NATURAL = {tree = 1, barrel = 1, chair = 1, table = 1, lamp = 1, flower = 1, box = 1, anvil = 1, bed = 1}
local TOOLKIND = {axe = 1, pickaxe = 1, hammer = 1, sword = 1, spear = 1, bow = 1, cannon = 1, drill = 1, laser = 1}
local GUESS = {                                  -- if the game gives no list: names in the style of "crate_wood"
  wood = {"plank_wood", "wood_plank", "plank", "board_wood", "wooden_plank"}, brick = {"brick", "brick_wall", "wall_brick"},
  stone = {"stone", "block_stone", "stone_block"}, metal = {"plate_metal", "metal_plate", "block_metal"}, glass = {"glass", "glass_panel", "panel_glass"},
  wheel = {"wheel"}, barrel = {"barrel", "barrel_wood"}, chair = {"chair"}, table = {"table"},
}
local function norm(s) return " " .. (s:lower():gsub("[^%a%d]+", " ")) .. " " end
local ORDER = {"plain", "wood", "brick", "stone", "metal", "glass", "leaf", "wheel", "tree", "barrel", "chair", "table", "lamp", "flower", "box", "anvil", "bed",
  "axe", "pickaxe", "hammer", "sword", "spear", "bow", "cannon", "drill", "laser"}
function IT.load()                               -- ask for the list; it is read bit by bit, so the game doesn't stutter
  if IT.step then return end
  IT.names, IT.low, IT.step = {}, {}, 0
  local seen = {}
  local function add(v)
    if type(v) == "table" then
      for _, f in ipairs({"id", "name", "key", "internalName", 1}) do local q = try(field, v, f) if type(q) == "string" then v = q break end end
    end
    if type(v) == "string" and #v > 1 and #v < 60 and not seen[v] and #IT.names < 4000 then seen[v] = true IT.names[#IT.names + 1] = v end
  end
  local t = A.m("items")
  if type(t) ~= "table" and type(t) ~= "string" then t = A.m("itemstr") end
  if type(t) == "table" then for k, v in pairs(t) do if type(k) == "string" and type(v) ~= "string" then add(k) else add(v) end end
  elseif type(t) == "string" then for v in t:gmatch("[^,;|\n]+") do add((v:gsub("^%s+", ""):gsub("%s+$", ""))) end end
  table.sort(IT.names, function(a, b) if #a ~= #b then return #a < #b end return a < b end)
  IT.ok = #IT.names > 0
end
function IT.work()                               -- a little on every tick
  if not IT.step or IT.done then return end
  if #IT.low < #IT.names then
    for i = #IT.low + 1, min(#IT.names, #IT.low + 400) do IT.low[i] = norm(IT.names[i]) end
    return
  end
  IT.step = IT.step + 1
  local k = ORDER[IT.step]
  if not k then
    if IT.ok and not A.alias.human then
      local l = IT.match({"human", "melon", "pumpkin", "corn", "apple", "cactus", "robot"}, {"gun", "slice", "seed", "chip", "helmet", "armor", "arm", "head", "leg", "juice", "pie", "hat"})
      for i = #l, 1, -1 do insert(ALIAS.human, 1, l[i]) end
    end
    IT.done = true
    return
  end
  local d = PICK[k]
  local l = IT.match(d[1], d[2])
  if #l == 0 and not IT.ok then l = GUESS[k] or {} end
  if TOOLKIND[k] then
    if #l > 0 then IT[k] = true ALIAS[k] = l elseif IT.ok then ALIAS[k] = nil end
  elseif k == "plain" then
    if #l > 0 and A.tpl.block then A.tplBlock, A.tpl.block = A.tpl.block, nil end        -- better than a wired crate
    if not A.alias.block then for i = min(#l, 3), 1, -1 do insert(ALIAS.block, 1, l[i]) end end
    IT.plain = true
  elseif #l > 0 and not A.alias["mat_" .. k] then ALIAS["mat_" .. k] = l end
end
function IT.match(want, bad)                     -- up to five names: exact words first, then parts of words
  local out, used = {}, {}
  local function clean(n) for _, b in ipairs(bad) do if n:find(b, 1, true) then return false end end return true end
  for pass = 1, 2 do
    for _, w in ipairs(want) do
      for i, n in ipairs(IT.low) do
        if #out < 5 and not used[i] and (pass == 1 and n:find(" " .. w .. " ", 1, true) or pass == 2 and #w > 3 and n:find(w, 1, true)) and clean(n) then
          used[i] = true
          out[#out + 1] = IT.names[i]
        end
      end
    end
  end
  return out
end
function IT.has(k) return ALIAS["mat_" .. k] ~= nil and not P.bad[k] end
function IT.report()
  local o = {}
  for k in pairs(PICK) do
    local l = TOOLKIND[k] and ALIAS[k] or ALIAS["mat_" .. k]
    if k == "plain" then l = ALIAS.block end
    local st = A.alias[(TOOLKIND[k] and "" or "mat_") .. (k == "plain" and "" or k)] or k == "plain" and A.alias.block
    if l and not P.bad[k] then o[#o + 1] = k .. "=" .. tostring(l[st and st.i or 1] or "-") end
  end
  table.sort(o)
  return #IT.names .. " items, " .. concat(o, " ")
end

---------------------------------------------------------------- who is alive?
-- An NPC is a body made of limbs. That is how every kind is recognized: melons, humans, corn, robots,
-- and NPCs from mods, whatever their name is.
local LIMB = {"head", "neck", "torso", "body", "chest", "stomach", "hip", "pelvis", "arm", "hand", "leg", "foot", "feet", "thigh", "shin", "calf", "knee", "elbow", "forearm", "spine", "shoulder"}
local CORE = {"torso", "chest", "body", "stomach", "spine", "pelvis", "hip"}
local NAMES_ALIVE = {"human", "melon", "pumpkin", "corn", "apple", "avocado", "cactus", "banana", "robot", "android", "zombie", "skeleton", "soldier", "npc", "person", "golem", "mutant", "living", "dummy", "plant"}
local function anyWord(n, list) for _, w in ipairs(list) do if n:find(w, 1, true) then return true end end return false end
local NOLIMB = {"chip", "armor", "armour", "ship", "whip", "alarm", "farm", "charm", "hand gun", "handgun", "handle", "handcuff", "football", "warhead", "headlight", "chestnut", "treasure chest", "body armor"}
local function limbName(e)                       -- "chip" is not a hip and "armor" is not an arm
  local n = A.name(e)
  for _, b in ipairs(NOLIMB) do if n:find(b, 1, true) then n = n:gsub(b, " ") end end
  return n
end
A.bodies, A.nobody = {}, {}
local function family(e, out, seen, depth)       -- all parts below an object
  for _, c in ipairs(A.list(A.e(e, "kids"))) do
    local k = A.key(c)
    if not seen[k] and #out < 45 then
      seen[k] = true
      out[#out + 1] = c
      if depth < 3 then family(c, out, seen, depth + 1) end
    end
  end
end
function A.body(e)                               -- the whole body an object belongs to, or nil if it is not alive
  local top = A.wrap(A.e(e, "root")) or e
  local key = A.key(top)
  local b = A.bodies[key]
  if b ~= nil then return b or nil, key end
  local parts, seen = {top}, {[key] = true}
  if not seen[A.key(e)] then seen[A.key(e)] = true parts[2] = e end
  family(top, parts, seen, 1)
  local limbs, core, coreY = 0, nil, nil
  for _, p in ipairs(parts) do
    local n = limbName(p)
    if p ~= top and anyWord(n, LIMB) then limbs = limbs + 1 end
    if p ~= top and not core and anyWord(n, CORE) then core = p end
  end
  local hp = A.e(top, "hp")
  if type(hp) ~= "number" and core then hp = A.e(core, "hp") end
  local alive = limbs >= 2 or #parts >= 6 and type(hp) == "number" and hp > 0 or #parts >= 4 and anyWord(A.name(top), NAMES_ALIVE)
  if not alive then                              -- look again later: the limbs may still be on their way
    A.nobody[key] = (A.nobody[key] or 0) + 1
    if A.nobody[key] >= 3 then A.bodies[key] = false end
    return nil, key
  end
  if not core then                               -- no telling names: the part in the middle
    local sx, sy, c = 0, 0, 0
    for _, p in ipairs(parts) do if p ~= top or #parts == 1 then local x, y = A.pos(p) if x then sx, sy, c = sx + x, sy + y, c + 1 end end end
    local bd
    for _, p in ipairs(parts) do
      local x, y = A.pos(p)
      if x and c > 0 and (p ~= top or #parts == 1) then
        local d = abs(x - sx / c) + abs(y - sy / c)
        if not bd or d < bd then core, bd = p, d end
      end
    end
  end
  b = {top = top, key = key, core = core or top, parts = parts, keys = seen, name = A.name(top)}
  A.bodies[key] = b
  A.kinds = A.kinds or {}
  A.kinds[b.name ~= "" and b.name or "npc"] = true
  return b, key
end
function A.isLiving(e) return A.body(e) ~= nil end

function A.adopt(l)                              -- a body from a list of its parts, when the game shows no hierarchy
  local b, key = A.body(l[1])
  if b then return b end
  b = {top = l[1], key = key, core = l[1], parts = l, keys = {}, name = A.name(l[1])}
  for _, p in ipairs(l) do
    b.keys[A.key(p)] = true
    if b.core == l[1] and anyWord(limbName(p), CORE) then b.core = p end
  end
  for k in pairs(b.keys) do A.bodies[k] = b end
  return b
end
function A.gather(list)                          -- loose limbs that belong together
  local out, used = {}, {}
  for _, c in ipairs(list) do
    if not used[c] and not A.mine[A.key(c)] and anyWord(limbName(c), CORE) then
      local x, y = A.pos(c)
      local l = {c}
      for _, p in ipairs(list) do
        if p ~= c and not used[p] and x and #l < 30 and anyWord(limbName(p), LIMB) then
          local px, py = A.pos(p)
          if px and abs(px - x) < 0.9 and abs(py - y) < 1.8 then l[#l + 1] = p end
        end
      end
      if #l >= 4 then
        for _, p in ipairs(l) do used[p] = true end
        out[#out + 1] = A.adopt(l)
      end
    end
  end
  return out
end

---- everything in the scene
-- The game may give a list, or only a number. Then the ids are tried out, a few on every tick: first
-- around 1, then around every id that was seen anywhere.
A.hunt = {seeds = {}, i = 1, found = {}, n = 0}
local FIND = {"Human", "Melon", "Pumpkin", "Corn", "Apple", "Cactus", "Robot", "Zombie", "Avocado", "Banana", "human", "melon", "pumpkin", "corn", "robot"}
function A.seed(id)
  if type(id) ~= "number" or id ~= floor(id) then return end
  for _, s in ipairs(A.hunt.seeds) do if abs(id - s.id) <= s.span then return end end
  if #A.hunt.seeds < 12 then insert(A.hunt.seeds, {id = id, k = 0, span = 150}) end
end
function A.look(n)
  local h = A.hunt
  if not h.on or #h.seeds == 0 then return end
  for _ = 1, n do
    local s = h.seeds[h.i] or h.seeds[1]
    local off = s.k % 2 == 0 and s.k / 2 or -(s.k + 1) / 2
    local id = s.id + off
    s.k = s.k + 1
    if abs(off) > s.span then s.k = 0 h.i = h.i % #h.seeds + 1
    elseif id ~= 0 and (id > 0 or s.id < 0) and not h.found[id] then
      local e = A.wrap(id)
      if e then
        h.found[id], h.n = e, h.n + 1
        if abs(off) + 100 > s.span and s.span < 3000 then s.span = abs(off) + 100 end
      end
    end
  end
end
function A.scan()
  for _, k in ipairs({"all", "all2"}) do
    local t = A.m(k)
    if type(t) == "table" and U.any(t) then A.hunt.on = false A.how = "list" return A.list(t) end
  end
  local h = A.hunt
  if not h.on then h.on = true A.seed(1) end
  for _, nm in ipairs(FIND) do                   -- the first object with this name
    local id = A.m("find", nm)
    if type(id) == "table" and id[1] then id = id[1] end
    local e = A.wrap(id)
    if e then
      local k = type(id) == "number" and id or A.key(e)
      if not h.found[k] then h.found[k], h.n = e, h.n + 1 end
      A.seed(id)
    end
  end
  A.how = "search"
  local out = {}
  for id, e in pairs(h.found) do if A.valid(e) then out[#out + 1] = e else h.found[id] = nil h.n = h.n - 1 end end
  return out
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
  townhall="town hall", castle="castle", factory="factory", monument="Cube Monument",
  campfire="campfire", well="well", market="market", windmill="windmill", school="school", statue="statue"}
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
  proud = {"Have you seen the {i}? I designed it.", "The {i} was my idea.", "Everyone is talking about the {i}. I made it!"},
  proud2 = {"I want one too.", "How did you come up with that?", "You should show it to everyone."},
  tower = {"From the top of the {i} you can see the whole world.", "The {i} touches the clouds.", "I helped build the {i}, floor by floor."},
  tower2 = {"I'm a little afraid of heights.", "Ours should be even taller.", "What a view that must be."},
  ride = {"I go everywhere with my {i} now.", "My {i} is so much faster than walking.", "Want to see my {i}?"},
  ride2 = {"Take me with you!", "Looks fast.", "I'm still walking everywhere."},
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
---------------------------------------------------------------- the second tree of ideas
-- What they know becomes a part of the next idea: rope and stone make a wheel, a wheel and an
-- engine make a car. As before nobody is told the recipes; they are found by trying.
local MORE = {
  -- idea = {part, part, difficulty, name}
  wheel = {"rope", "stone", 0.15, "the wheel"},        cart = {"wheel", "wood", 0.18, "the cart"},
  paper = {"fiber", "stone", 0.15, "paper"},           glass = {"ore", "stone", 0.30, "glass"},
  cooking = {"fire", "food", 0.05, "cooking"},         paint = {"food", "stone", 0.08, "paint"},
  steel = {"fire", "metal", 0.45, "steel"},            concrete = {"brick", "stone", 0.40, "concrete"},
  music = {"fiber", "metal", 0.30, "music"},           clock = {"gear", "glass", 0.50, "clocks"},
  lens = {"glass", "glass", 0.45, "the telescope"},    printing = {"gear", "paper", 0.50, "printing"},
  medicine = {"food", "glass", 0.45, "medicine"},      greenhouse = {"glass", "wood", 0.40, "greenhouses"},
  aqueduct = {"arch", "stone", 0.42, "aqueducts"},     bike = {"metal", "wheel", 0.45, "the bicycle"},
  balloon = {"fire", "flag", 0.40, "the hot air balloon"}, car = {"engine", "wheel", 0.72, "the car"},
  drill = {"engine", "steel", 0.72, "the drill"},      skyscraper = {"concrete", "steel", 0.70, "skyscrapers"},
  power = {"engine", "ore", 0.74, "electricity"},      light = {"glass", "power", 0.76, "electric light"},
  elevator = {"power", "rope", 0.78, "the elevator"},  tank = {"cannon", "engine", 0.78, "the tank"},
  plane = {"engine", "flag", 0.80, "the airplane"},    radio = {"metal", "power", 0.80, "the radio"},
  computer = {"paper", "power", 0.84, "the computer"}, laser = {"lens", "power", 0.86, "the laser"},
  robot = {"computer", "engine", 0.88, "robots"},      rocket = {"computer", "steel", 0.92, "the rocket"},
}
for t, d in pairs(MORE) do
  RECIPES[U.pair(d[1], d[2])] = t
  HOW[t] = {d[1], d[2]}
  HARDNESS[t], TECH[t] = d[3], d[4]
end
local NEWPART = {"wheel", "glass", "paper", "steel", "concrete", "arch", "flag", "engine", "cannon", "power", "lens", "computer"}
local ISPART = {}
for _, x in ipairs(NEWPART) do PART[#PART + 1] = x end
for _, x in ipairs(PART) do ISPART[x] = true end
for k, v in pairs({wheel = "wheels", glass = "glass", paper = "paper", steel = "steel", concrete = "concrete", arch = "arches", flag = "cloth",
  engine = "engines", cannon = "cannons", power = "electricity", lens = "lenses", computer = "computers"}) do PARTNAME[k] = v end
GEAR.drill = {use = "gather", p = 3.4, c = {metal = 3}}
GEAR.laser = {use = "fight", p = 4.6, c = {metal = 3, ore = 1}, far = 10}
TOOL.drill, TOOL.laser = "drill", "laser"

local learnTech, untried, practice = M.learnTech, M.untried, M.practice
function M.learnTech(n, t, from)
  local ok = learnTech(n, t, from)
  if ok and ISPART[t] then n.lead = t end        -- a new part: what else can be made with it?
  return ok
end
function M.untried(n)                            -- follows the newest clue first, then tries anything
  local l = n.lead
  if l and M.can(n, l) and rnd() < 0.75 then
    local c = {}
    for _, t in ipairs({RAW, PART}) do for _, x in ipairs(t) do
      if M.can(n, x) then
        local k = U.pair(l, x)
        if not n.tried[k] and not (n.home and n.home.tried[k]) and not (RECIPES[k] and n.know[RECIPES[k]]) then c[#c + 1] = {l, x, k} end
      end
    end end
    if #c > 0 then local p = U.pick(c) return p[1], p[2], p[3] end
    n.lead = nil
  end
  return untried(n)
end
function M.practice(n, sk, d) return practice(n, sk, n.know.printing and d * 1.4 or d) end   -- books help
function M.iq(n)
  local c = 0
  for _, a in ipairs(ACTS) do c = c + min(1, n.cnt[a] / 12) end
  local s = 0
  for _, v in pairs(n.skill) do s = s + v end
  local k = U.count(n.know)
  n.iq = max(n.iq or 0, floor(80 + 35 * c / #ACTS + 6 * s + 2.5 * min(k, 18) + 1.3 * max(0, k - 18)))
  return n.iq
end
ERAS[7], ERAS[8] = "Electric Age", "Space Age"
function W.era()
  local t = W.tech
  if t.rocket then return 8 elseif t.power then return 7 elseif t.engine then return 6
  elseif t.metal and #W.nations > 0 and U.count(t) >= 12 then return 5 elseif t.metal then return 4
  elseif t.fire then return 3 elseif U.any(t) then return 2 end
  return 1
end

---- towers get a name of their own
local TOWER1 = {"Hawk", "Crown", "Sky", "Comet", "Lion", "Aurora", "Titan", "Lotus", "Phoenix", "Summit", "Harbor", "Zenith", "Raven", "Jade"}
local TOWER2 = {"Tower", "Heights", "Spire", "Plaza", "Building", "Center"}
function T.tower() return U.pick(TOWER1) .. " " .. U.pick(TOWER2) end
---------------------------------------------------------------- materials
-- Every resource comes in several varieties. They differ in color, quality and style, and each
-- region of the world has its own, so towns and tools look like the land they come from.
local K, S = {}, {}                             -- materials, and the towns that use them
K.wood = {
  oak    = {c = {0.60, 0.41, 0.22}, bark = {0.36, 0.25, 0.15}, leaf = {0.28, 0.52, 0.20}, tree = "round", roof = "gable", wall = "frame", q = 1.05},
  pine   = {c = {0.74, 0.55, 0.33}, bark = {0.40, 0.26, 0.17}, leaf = {0.13, 0.38, 0.26}, tree = "cone", roof = "steep", wall = "log", q = 0.98},
  birch  = {c = {0.86, 0.79, 0.64}, bark = {0.90, 0.88, 0.83}, leaf = {0.60, 0.72, 0.28}, tree = "tall", roof = "hip", wall = "plank", q = 0.97},
  cherry = {c = {0.60, 0.27, 0.20}, bark = {0.33, 0.19, 0.17}, leaf = {0.96, 0.66, 0.76}, tree = "blossom", roof = "pagoda", wall = "panel", q = 1.00},
  ebony  = {c = {0.30, 0.21, 0.19}, bark = {0.18, 0.14, 0.14}, leaf = {0.30, 0.42, 0.33}, tree = "twisted", roof = "gothic", wall = "plank", q = 1.10},
  maple  = {c = {0.70, 0.45, 0.26}, bark = {0.42, 0.33, 0.27}, leaf = {0.86, 0.42, 0.14}, tree = "round", roof = "barn", wall = "plank", q = 1.02},
}
K.stone = {
  granite   = {c = {0.60, 0.57, 0.57}, b = {0.66, 0.31, 0.24}, q = 1.02},
  sandstone = {c = {0.84, 0.71, 0.48}, b = {0.80, 0.55, 0.32}, q = 0.95, roof = "flat"},
  slate     = {c = {0.40, 0.46, 0.54}, b = {0.42, 0.33, 0.36}, q = 1.04},
  marble    = {c = {0.90, 0.89, 0.87}, b = {0.86, 0.74, 0.68}, q = 0.98, roof = "dome"},
  basalt    = {c = {0.29, 0.29, 0.33}, b = {0.38, 0.22, 0.22}, q = 1.08},
  limestone = {c = {0.80, 0.78, 0.68}, b = {0.75, 0.48, 0.36}, q = 0.96},
}
K.ore = {
  copper = {c = {0.80, 0.45, 0.24}, m = {0.86, 0.52, 0.30}, q = 0.94},
  iron   = {c = {0.56, 0.38, 0.32}, m = {0.62, 0.66, 0.71}, q = 1.04},
  gold   = {c = {0.93, 0.74, 0.22}, m = {0.97, 0.80, 0.30}, q = 0.90},
  silver = {c = {0.78, 0.81, 0.87}, m = {0.87, 0.90, 0.95}, q = 0.98},
  cobalt = {c = {0.25, 0.40, 0.76}, m = {0.40, 0.54, 0.84}, q = 1.10},
  tin    = {c = {0.66, 0.69, 0.62}, m = {0.75, 0.77, 0.71}, q = 0.96},
}
K.fiber = {
  straw    = {c = {0.86, 0.72, 0.34}, tip = {0.95, 0.85, 0.50}},
  reed     = {c = {0.62, 0.62, 0.34}, tip = {0.46, 0.30, 0.18}},
  flax     = {c = {0.84, 0.80, 0.68}, tip = {0.45, 0.55, 0.92}},
  moss     = {c = {0.42, 0.56, 0.28}, tip = {0.58, 0.72, 0.36}},
  lavender = {c = {0.58, 0.52, 0.62}, tip = {0.68, 0.45, 0.88}},
}
K.food = {
  berries   = {c = {0.80, 0.16, 0.26}, leaf = {0.24, 0.46, 0.22}, form = "bush", crop = {0.36, 0.60, 0.24}},
  apples    = {c = {0.88, 0.22, 0.18}, leaf = {0.34, 0.58, 0.24}, form = "tree", crop = {0.52, 0.66, 0.26}},
  pumpkins  = {c = {0.94, 0.52, 0.14}, leaf = {0.28, 0.48, 0.20}, form = "ground", crop = {0.90, 0.50, 0.15}},
  melons    = {c = {0.36, 0.66, 0.26}, leaf = {0.26, 0.50, 0.22}, form = "ground", crop = {0.40, 0.70, 0.30}},
  mushrooms = {c = {0.80, 0.34, 0.26}, leaf = {0.92, 0.88, 0.78}, form = "shroom", crop = {0.76, 0.58, 0.44}},
  wheat     = {c = {0.90, 0.76, 0.36}, leaf = {0.70, 0.66, 0.30}, form = "bush", crop = {0.92, 0.78, 0.36}},
}
K.brick, K.metal = K.stone, K.ore               -- bricks take after the stone, metal after the ore
local DEFAULT = {wood = "oak", stone = "granite", ore = "iron", fiber = "straw", food = "berries", brick = "granite", metal = "iron"}

local BIOMES = {
  {name = "the Oakwood",         wood = "oak",    stone = "granite",   ore = "iron",   fiber = "moss",     food = "berries"},
  {name = "the Golden Coast",    wood = "maple",  stone = "sandstone", ore = "gold",   fiber = "reed",     food = "melons"},
  {name = "the Pine North",      wood = "pine",   stone = "slate",     ore = "silver", fiber = "straw",    food = "mushrooms"},
  {name = "the Blossom Valley",  wood = "cherry", stone = "marble",    ore = "copper", fiber = "flax",     food = "apples"},
  {name = "the Dark Hollow",     wood = "ebony",  stone = "basalt",    ore = "cobalt", fiber = "lavender", food = "pumpkins"},
  {name = "the White Plains",    wood = "birch",  stone = "limestone", ore = "tin",    fiber = "straw",    food = "wheat"},
}
function K.seedLands()                          -- four different lands from left to right
  local pool = {}
  for i = 1, #BIOMES do pool[i] = i end
  W.lands = {}
  for i = 1, 4 do W.lands[i] = remove(pool, rnd(#pool)) end
end
function K.land(x)
  if not W.lands then K.seedLands() end
  local i = floor((x - W.cx + CFG.WORLD_R) / (CFG.WORLD_R * 2) * 4) + 1
  return BIOMES[W.lands[U.clamp(i, 1, 4)]]
end
function K.color(kind, v)
  local d = K[kind] and (K[kind][v] or K[kind][DEFAULT[kind]])
  if not d then return {0.6, 0.6, 0.6} end
  return kind == "brick" and d.b or kind == "metal" and d.m or d.c
end
function K.q(kind, v) local d = K[kind] and K[kind][v] return d and d.q or 1 end
local SUFFIX = {wood = " wood", ore = " ore", brick = " bricks"}
function K.name(kind, v)
  if not v or not (K[kind] and K[kind][v]) then return KIND[kind] end
  return v .. (SUFFIX[kind] or "")
end

---- which varieties someone (a town or a person) has: owner.mix[kind][variety] = amount
function K.add(o, kind, v, q)
  if not v then return end
  o.mix = o.mix or {}
  local m = o.mix[kind]
  if not m then m = {}; o.mix[kind] = m end
  m[v] = min(60, (m[v] or 0) + q)
end
function K.main(o, kind)                        -- the variety there is most of
  local m = o and o.mix and o.mix[kind]
  local b, bq
  if m then for v, q in pairs(m) do if q > 0 and (not bq or q > bq or (q == bq and v < b)) then b, bq = v, q end end end
  return b
end
function K.local_(o, kind)                      -- main variety, or what grows in the area
  local b = K.main(o, kind)
  if b then return b end
  local base = kind == "brick" and "stone" or kind == "metal" and "ore" or kind
  return K.main(o, base) or K.land(o and o.x or W.cx)[base] or DEFAULT[kind]
end
function K.use(o, kind, q, prefer)              -- takes q units, prefers one variety so buildings stay in style
  local m = o.mix and o.mix[kind]
  local v = prefer and m and (m[prefer] or 0) >= 1 and prefer or K.local_(o, kind)
  if m and m[v] then m[v] = m[v] - q if m[v] <= 0 then m[v] = nil end end
  return v
end
function K.move(a, b, kind, q)                  -- trade, loot, storing
  if q <= 0 then return end
  local v = K.use(a, kind, q)
  K.add(b, kind, v, q)
end
function M.spend(n, k, q)                        -- uses material from the pocket, then from the town; returns the variety
  local i = n.inv[k] or 0
  local u = min(i, q)
  local v
  n.inv[k] = i - u
  if u > 0 then v = K.use(n, k, u) end
  if q > u and n.home then
    n.home.stock[k] = n.home.stock[k] - (q - u)
    v = K.use(n.home, k, q - u) or v
  end
  return v
end
---------------------------------------------------------------- architecture
-- A design is a list of parts in building order. x and y are measured from the lower left corner of
-- the plot. A part says what it is made of (mats, best first); its color comes from the variety used.
local D, ST = {}, {}
local ROLE = {
  base    = {mats = {"stone", "wood"}, tone = 0.78},
  stone   = {mats = {"stone"}, tone = 1.0},
  wallS   = {mats = {"brick", "stone"}, tone = 1.0},
  plank   = {mats = {"wood"}, tone = 1.0},
  beam    = {mats = {"wood"}, tone = 0.62},
  door    = {mats = {"wood"}, tone = 0.45, tint = 0.12},
  thatch  = {mats = {"fiber", "wood"}, tone = 1.0, tint = 0.10},
  shingle = {mats = {"wood"}, tone = 0.72, tint = 0.38},
  tile    = {mats = {"brick", "wood"}, tone = 0.95, tint = 0.42},
  sheet   = {mats = {"metal", "wood"}, tone = 0.88, tint = 0.30},
  roof    = {mats = {"wood"}, tone = 0.8, tint = 0.75},
  metal   = {mats = {"metal"}, tone = 0.92},
  glass   = {mats = {"stone"}, fix = {0.62, 0.84, 0.94}},
  crop    = {mats = {"fiber"}, tone = 1.0},
  flag    = {mats = {"fiber", "wood"}, tint = 1},
  cloth   = {mats = {"fiber", "wood"}, tint = 0.85},
  gem     = {mats = {"ore", "stone"}, fix = {0.62, 0.25, 0.95}},
  soil    = {mats = {"fiber", "wood"}, fix = {0.36, 0.25, 0.16}},
  goods   = {mats = {"food", "wood"}},
  coin    = {mats = {"ore", "stone"}},
  fire    = {mats = {"wood"}, fix = {1.0, 0.62, 0.18}},
}
D.ROLE = ROLE
local GLASSY = {glass = true, pane = true}
local SOFT = {white = true, cloth = true, flag = true, gem = true, water = true, fire = true, crop = true, soil = true, lampred = true, goods = true, coin = true}
function D.item(part, kind)                     -- which real material a part is cut from
  if GLASSY[part.role] then return "glass" end
  if part.role == "garden" then return "leaf" end
  if SOFT[part.role] or part.fix then return "plain" end
  return (kind == "wood" or kind == "brick" or kind == "stone" or kind == "metal") and kind or "plain"
end

local function builder(seed, look)
  local k = {parts = {}, r = U.dice(seed), look = look, detail = look.detail or CFG.DETAIL}
  -- lower left corner, size, role
  function k.put(x, y, w, h, role, o)
    local p = {x = x + w / 2, y = y + h / 2, w = w, h = h, role = role}
    if o then for a, b in pairs(o) do p[a] = b end end
    if p.deco and k.detail < p.deco then return p end
    k.parts[#k.parts + 1] = p
    return p
  end
  -- a straight piece between two points
  function k.beam(x1, y1, x2, y2, t, role, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local p = k.put((x1 + x2) / 2 - len / 2, (y1 + y2) / 2 - t / 2, len, t, role, o)
    p.rot = U.deg(x2 - x1, y2 - y1)
    return p
  end
  -- a wall made of courses with gaps for doors and windows
  function k.wall(x0, y0, w, h, opens, role, course, o)
    local ys = {0, h}
    for _, q in ipairs(opens) do ys[#ys + 1] = q.y ys[#ys + 1] = min(h, q.y + q.h) end
    table.sort(ys)
    table.sort(opens, function(a, b) return a.x < b.x end)
    local odd = 0
    for i = 1, #ys - 1 do
      local a, b = ys[i], ys[i + 1]
      if b - a > 0.02 then
        local n = max(1, floor((b - a) / course + 0.5))
        for c = 0, n - 1 do
          local y1, ch = a + (b - a) * c / n, (b - a) / n
          local cur = 0
          odd = odd + 1
          local si = 0
          local function seg(x1, x2)
            if x2 - x1 < 0.04 then return end
            si = si + 1
            local p = {tone = D.pattern(look, odd, si) + k.r(-0.03, 0.03), wall = true}
            if o then for q, v in pairs(o) do p[q] = v end end
            k.put(x0 + x1, y0 + y1, x2 - x1, ch, role, p)
          end
          for _, q in ipairs(opens) do
            if q.y <= y1 + 0.01 and q.y + q.h >= y1 + ch - 0.01 then seg(cur, q.x) cur = q.x + q.w end
          end
          seg(cur, w)
        end
      end
    end
    if look.facade == "pilaster" and w > 2 then
      k.put(x0 - 0.04, y0, 0.2, h, "stone", {deco = 2, z = 2, tone = 1.08}) k.put(x0 + w - 0.16, y0, 0.2, h, "stone", {deco = 2, z = 2, tone = 1.08})
    end
    for _, q in ipairs(opens) do
      if q.kind == "door" then k.door(x0 + q.x, y0 + q.y, q.w, q.h)
      elseif q.kind == "window" then k.window(x0 + q.x, y0 + q.y, q.w, q.h) end
    end
  end
  function k.door(x, y, w, h)
    k.put(x, y, w, h, "door", {z = 2})
    k.put(x + w * 0.74, y + h * 0.46, 0.09, 0.09, "coin", {deco = 2, z = 3})
    k.put(x - 0.07, y + h, w + 0.14, 0.1, "beam", {deco = 3, z = 3})
  end
  function k.window(x, y, w, h)
    k.put(x, y, w, h, "glass", {glow = true, z = 1})
    k.put(x + w / 2 - 0.03, y, 0.06, h, "beam", {deco = 2, z = 2})
    if k.look.flowers then k.put(x - 0.04, y - 0.07, w + 0.08, 0.14, "goods", {deco = 2, z = 3, tone = 1.05})
    else k.put(x - 0.06, y - 0.09, w + 0.12, 0.09, "beam", {deco = 3, z = 3}) end
  end
  -- the triangle under a roof
  function k.gable(xm, y, half, rise, role, steps)
    for i = 0, steps - 1 do
      local hw = half * (1 - (i + 0.56) / steps)
      if hw > 0.06 then k.put(xm - hw, y + rise * i / steps, hw * 2, rise / steps, role, {tone = (i % 2 == 0 and 0.9 or 1.0)}) end
    end
  end
  function k.roof(x0, x1, y, style, rise, role)
    local over, t = 0.3, 0.22
    local xm, half = (x0 + x1) / 2, (x1 - x0) / 2
    local wall = k.look.gable
    if not W.turn and style ~= "flat" then            -- parts can't be turned: use steps
      local n = 4
      for i = 0, n - 1 do
        local hw = (half + over) * (1 - i / n)
        k.put(xm - hw, y + rise * i / n, hw * 2, rise / n, role, {tone = 1 - 0.05 * (i % 2)})
      end
      return y + rise
    end
    if style == "flat" then
      k.put(x0 - 0.12, y, x1 - x0 + 0.24, 0.24, role)
      local n = max(3, floor((x1 - x0) / 0.8))
      for i = 0, n - 1 do k.put(x0 - 0.12 + i * (x1 - x0 + 0.24 - 0.34) / (n - 1), y + 0.24, 0.34, 0.24, wall, {deco = i % 2 == 0 and 1 or 2}) end
      return y + 0.48
    elseif style == "dome" then
      local a, n = half + 0.1, 6
      k.put(x0 - 0.15, y, x1 - x0 + 0.3, 0.16, "stone", {deco = 1})
      for i = 0, 2 do
        local h0 = i / 3
        local hw = a * sqrt(max(0, 1 - ((i + 0.55) / 3) ^ 2)) - 0.1
        if hw > 0.1 then k.put(xm - hw, y + 0.16 + rise * h0, hw * 2, rise / 3, role, {tone = 0.86 + 0.06 * i}) end
      end
      for i = 0, n - 1 do
        local p, q = math.pi * i / n, math.pi * (i + 1) / n
        k.beam(xm + a * math.cos(p), y + 0.16 + rise * sin(p), xm + a * math.cos(q), y + 0.16 + rise * sin(q), 0.18, role, {tone = i < n / 2 and 1.02 or 0.94, z = 2})
      end
      k.put(xm - 0.06, y + rise + 0.2, 0.12, 0.4, "coin", {deco = 1})
      return y + rise + 0.2
    elseif style == "pagoda" then
      local lo = rise * 0.5
      k.put(x0 + half * 0.3, y, half * 1.4, lo, wall, {tone = 0.92})
      k.beam(x0 - over - 0.1, y + 0.05, x0 + half * 0.5, y + lo + 0.05, 0.2, role, {z = 2})
      k.beam(x1 - half * 0.5, y + lo + 0.05, x1 + over + 0.1, y + 0.05, 0.2, role, {z = 2, tone = 0.92})
      k.put(x0 + half * 0.42, y + lo - 0.02, half * 1.16, 0.18, role, {z = 2})
      k.beam(x0 - over - 0.42, y + 0.2, x0 - over + 0.02, y + 0.04, 0.13, role, {deco = 1, z = 2, tone = 1.1})
      k.beam(x1 + over - 0.02, y + 0.04, x1 + over + 0.42, y + 0.2, 0.13, role, {deco = 1, z = 2, tone = 1.1})
      local y2, h2 = y + lo + 0.16, half * 0.5
      k.put(xm - h2, y2, h2 * 2, 0.45, wall, {tone = 1.02})
      k.put(xm - 0.18, y2 + 0.1, 0.36, 0.26, "glass", {glow = true, deco = 2, z = 2})
      local y3 = y2 + 0.45
      k.beam(xm - h2 - 0.4, y3, xm, y3 + rise * 0.5, 0.2, role, {z = 2})
      k.beam(xm, y3 + rise * 0.5, xm + h2 + 0.4, y3, 0.2, role, {z = 2, tone = 0.92})
      k.gable(xm, y3, h2, rise * 0.42, wall, 2)
      return y3 + rise * 0.55
    elseif style == "hip" then
      local a = half * 0.45
      k.put(x0 + 0.05, y, x1 - x0 - 0.1, rise * 0.33, role, {tone = 0.9})
      k.put(x0 + half * 0.32, y + rise * 0.33, (half - half * 0.32) * 2, rise * 0.33, role, {tone = 1.0})
      k.beam(x0 - over, y, x0 + half - a, y + rise * 0.76, t, role, {z = 2})
      k.beam(x1 - half + a, y + rise * 0.76, x1 + over, y, t, role, {z = 2, tone = 0.92})
      k.put(xm - a - 0.05, y + rise * 0.66, a * 2 + 0.1, 0.2, role, {z = 2, tone = 1.08})
      return y + rise * 0.86
    elseif style == "barn" then
      local a, b = half * 0.62, rise * 0.62
      k.put(x0 + 0.12, y, x1 - x0 - 0.24, b * 0.5, wall, {tone = 0.94})
      k.put(xm - a - 0.08, y + b * 0.5, a * 2 + 0.16, b * 0.5, wall, {tone = 1.02})
      k.gable(xm, y + b, a, rise - b, wall, 1)
      k.beam(x0 - 0.2, y - 0.06, xm - a, y + b, t, role, {z = 2})
      k.beam(xm + a, y + b, x1 + 0.2, y - 0.06, t, role, {z = 2, tone = 0.92})
      k.beam(xm - a - 0.06, y + b - 0.02, xm, y + rise, t, role, {z = 3, tone = 1.06})
      k.beam(xm, y + rise, xm + a + 0.06, y + b - 0.02, t, role, {z = 3, tone = 0.97})
      k.put(xm - 0.2, y + b * 0.55, 0.4, 0.36, "glass", {glow = true, deco = 2, z = 2})
      return y + rise
    elseif style == "shed" then
      k.put(x0, y, x1 - x0, rise * 0.4, wall, {tone = 0.95})
      k.beam(x0 - over, y + rise * 0.28, x1 + over, y + rise * 0.72, t, role, {z = 2})
      return y + rise * 0.8
    end
    -- gable, steep, gothic
    local steps = k.detail == 1 and 2 or rise > 1.5 and x1 - x0 > 2.5 and 4 or 3
    k.gable(xm, y, half + 0.05, rise, wall, steps)
    k.beam(x0 - over, y - over * rise / (half + over) * 0.6, xm, y + rise, t, role, {z = 2})
    k.beam(xm, y + rise, x1 + over, y - over * rise / (half + over) * 0.6, t, role, {z = 2, tone = 0.92})
    k.put(xm - 0.14, y + rise - 0.03, 0.28, 0.2, role, {deco = 1, z = 3, tone = 1.12})
    if style == "gothic" then k.put(xm - 0.05, y + rise + 0.15, 0.1, 0.5, "metal", {deco = 1, tone = 0.8}) end
    return y + rise
  end
  function k.chimney(x, y, h)
    k.put(x, y, 0.42, h, "wallS", {deco = 1, z = -1, tone = 0.85})
    k.put(x - 0.06, y + h, 0.54, 0.14, "stone", {deco = 1, z = -1, tone = 0.8})
    k.smoke = k.smoke or {}
    k.smoke[#k.smoke + 1] = {x + 0.21, y + h + 0.2}
  end
  function k.lamp(x, y)
    k.put(x, y, 0.08, 1.5, "beam", {deco = 2})
    k.put(x - 0.09, y + 1.5, 0.26, 0.3, "glass", {deco = 2, lamp = true, z = 2})
    k.put(x - 0.13, y + 1.8, 0.34, 0.08, "metal", {deco = 2, tone = 0.6})
  end
  function k.flagpole(x, y, h)
    k.put(x, y, 0.08, h, "beam", {tone = 0.8})
    k.put(x + 0.08, y + h - 0.55, 0.85, 0.5, "flag", {anim = "wave", z = 2})
  end
  function k.crenels(x0, x1, y, role)
    local n = max(2, floor((x1 - x0) / 0.62))
    for i = 0, n - 1 do k.put(x0 + i * (x1 - x0 - 0.34) / (n - 1), y, 0.34, 0.32, role, {tone = 1.05, deco = i % 2 == 0 and 1 or 2}) end
  end
  return k
end

-- walls and roof covering for the town's technology: 1 thatch, 2 stone, 3 brick and tile, 4 metal
local function skin(k, wide)
  local L = k.look
  local wall = ({plank = "plank", log = "plank", panel = "plank", frame = "plank"})[L.wall] or "wallS"
  if L.tier >= 3 or (L.tier == 2 and wide) then wall = "wallS" end
  L.gable = L.tier >= 3 and "wallS" or "plank"
  L.cover = ({"thatch", "shingle", "tile", "sheet"})[min(4, L.tier)]
  return wall, (L.wall == "log" and 0.42 or 0.62) * (k.detail >= 3 and 0.6 or k.detail == 1 and 2.2 or 1)
end

---- the buildings
local COST = {hut = 7, house = 14, farm = 4, workshop = 9, wall = 3, tower = 8, townhall = 14, castle = 16, factory = 12, monument = 3,
  campfire = 2, well = 4, market = 6, windmill = 10, school = 10, statue = 4}
local WIDTH = {hut = 3, house = 4, farm = 4.4, workshop = 3.4, wall = 1.2, tower = 2.4, townhall = 5.4, castle = 6, factory = 5, monument = 1.8,
  campfire = 1.6, well = 1.6, market = 3.4, windmill = 2.6, school = 4.4, statue = 1.4}

function D.hut(k, L, w)
  local wall, ch = skin(k)
  local a, b, h = 0.25, w - 0.25, 1.55 + k.r(0, 0.25)
  local dx = k.r() < 0.5 and 0.35 or b - a - 1.1
  local wx = dx < 1 and b - a - 0.9 or 0.35
  k.wall(a, 0, b - a, h, {{x = dx, y = 0, w = 0.75, h = 1.3, kind = "door"}, {x = wx, y = 0.7, w = 0.55, h = 0.5, kind = "window"}}, wall, ch)
  if L.wall == "log" or L.wall == "frame" then
    k.put(a - 0.1, 0, 0.14, h, "beam", {deco = 2, z = 2}) k.put(b - 0.04, 0, 0.14, h, "beam", {deco = 2, z = 2})
  end
  if L.tier >= 2 then k.chimney(b - 0.75, h, 1.1) end
  k.roof(a, b, h, L.roof == "dome" and "gable" or L.roof, L.roof == "gothic" and 1.6 or L.roof == "steep" and 1.35 or 1.0, L.cover)
  if k.r() < 0.6 then for i = 0, 2 do k.put(w - 0.18 - (i % 2) * 0.24, floor(i / 2) * 0.2, 0.22, 0.2, "beam", {deco = 2, tone = 1.2 + i * 0.1, z = 4}) end end
end
function D.house(k, L, w)
  local wall, ch = skin(k, true)
  local a, b = 0.2, w - 0.2
  local W0 = b - a
  k.put(a - 0.08, 0, W0 + 0.16, 0.2, "base")
  local dx = ({0.35, W0 / 2 - 0.4, W0 - 1.2})[1 + floor(k.r() * 2.99)]
  local op = {{x = dx, y = 0, w = 0.8, h = 1.35, kind = "door"}}
  for _, x in ipairs({0.35, W0 / 2 - 0.3, W0 - 0.95}) do
    if abs(x - dx) > 0.9 then op[#op + 1] = {x = x, y = 0.6, w = 0.6, h = 0.6, kind = "window"} end
  end
  k.wall(a, 0.2, W0, 1.6, op, L.tier >= 2 and "wallS" or wall, ch)
  local y = 1.8
  for f = 2, L.floors do
    k.put(a - 0.08, y, W0 + 0.16, 0.13, "beam", {z = 2})
    y = y + 0.13
    local n = k.r() < 0.5 and 2 or 3
    local o2 = {}
    for i = 1, n do o2[i] = {x = W0 * i / (n + 1) - 0.27, y = 0.35, w = 0.54, h = 0.6, kind = "window"} end
    k.wall(a, y, W0, 1.25, o2, L.wall == "frame" and L.tier < 4 and "plank" or wall, ch, {tone2 = true})
    if L.wall == "frame" and L.tier < 4 then
      k.put(a, y, 0.12, 1.25, "beam", {deco = 2, z = 2}) k.put(b - 0.12, y, 0.12, 1.25, "beam", {deco = 2, z = 2})
      k.beam(a + 0.12, y + 0.05, a + 0.5, y + 1.2, 0.09, "beam", {deco = 3, z = 2}) k.beam(b - 0.5, y + 1.2, b - 0.12, y + 0.05, 0.09, "beam", {deco = 3, z = 2})
    end
    if L.roof == "pagoda" and f < L.floors + 1 then
      k.beam(a - 0.4, y + 0.12, a + 0.05, y - 0.02, 0.12, L.cover, {deco = 2, z = 3}) k.beam(b - 0.05, y - 0.02, b + 0.4, y + 0.12, 0.12, L.cover, {deco = 2, z = 3})
    end
    if L.balcony and (f % 2 == 0 or L.floors > 3) then k.balcony(k.r() < 0.5 and a + 0.3 or b - 1.4, y - 0.02, 1.1) end
    y = y + 1.25
  end
  if L.arcade and L.tier >= 2 then k.arcade(a, 0.2, W0, 1.6, 3) end
  k.chimney(k.r() < 0.5 and a + 0.35 or b - 0.8, y, 1.45)
  local rise = ({gothic = 2.1, steep = 1.8, gable = 1.35, barn = 1.5, hip = 1.25, pagoda = 1.2, dome = 1.3})[L.roof] or 1.2
  k.roof(a, b, y, L.roof, rise, L.cover)
  if L.dormer and (L.roof == "gable" or L.roof == "steep" or L.roof == "gothic") then k.dormer(a + W0 * 0.3, y + rise * 0.2) k.dormer(a + W0 * 0.7, y + rise * 0.2) end
  if L.tier >= 5 then k.antenna(b - 0.4, y + rise * 0.6, 0.8) end
  k.lamp(w + 0.12, 0)
end
function D.farm(k, L, w)
  k.put(0, 0, w, 0.16, "soil")
  for i = 0, 4 do k.put(i * (w - 0.1) / 4, 0.16, 0.1, 0.55, "beam", {deco = i % 4 == 0 and 1 or 2, z = -1}) end
  k.put(0, 0.42, w, 0.07, "beam", {deco = 1, z = -1})
  local n = k.detail >= 2 and 8 or 5
  for i = 0, n - 1 do
    local x = 0.3 + i * (w - 0.6) / (n - 1)
    k.put(x - 0.09, 0.16, 0.18, 0.7 + k.r(-0.1, 0.1), "crop", {anim = "crop", phase = k.r(0, 0.12), z = 2})
  end
  if k.r() < 0.55 then                          -- scarecrow
    local x = w * k.r(0.35, 0.65)
    k.put(x - 0.05, 0.16, 0.1, 1.5, "beam", {deco = 2}) k.put(x - 0.5, 1.15, 1.0, 0.1, "beam", {deco = 2})
    k.put(x - 0.22, 0.8, 0.44, 0.6, "cloth", {deco = 2, z = 3}) k.put(x - 0.16, 1.45, 0.32, 0.32, "thatch", {deco = 2, z = 3})
    k.put(x - 0.3, 1.77, 0.6, 0.08, "beam", {deco = 2, z = 3}) k.put(x - 0.16, 1.85, 0.32, 0.2, "beam", {deco = 2, z = 3})
  end
end
function D.workshop(k, L, w)
  local wall, ch = skin(k, true)
  k.put(0.1, 0, w - 0.2, 0.18, "base")
  k.wall(0.2, 0.18, w - 0.4, 1.9, {{x = 0.25, y = 0, w = 0.75, h = 1.35, kind = "door"}, {x = 1.35, y = 0.35, w = 1.2, h = 0.95, kind = "forge"}}, "wallS", ch)
  k.put(1.55, 0.53, 1.2, 0.95, "fire", {fix = {0.16, 0.1, 0.09}, z = 0})
  for i = 0, 2 do k.put(1.68 + i * 0.32, 0.55, 0.28, 0.5 + 0.12 * (i % 2), "fire", {anim = "flame", phase = i, z = 2, deco = i == 1 and 0 or 1}) end
  k.put(2.95, 0, 0.5, 0.35, "beam", {deco = 2, z = 3}) k.put(2.82, 0.35, 0.72, 0.18, "metal", {deco = 2, z = 3, tone = 0.7})
  k.chimney(w - 0.95, 2.08, 1.5)
  k.roof(0.2, w - 0.2, 2.08, L.roof == "flat" and "flat" or "shed", 1.1, L.cover)
  k.put(0.25, 1.62, 0.85, 0.42, "plank", {deco = 2, z = 3, tone = 0.8})
  k.put(0.4, 1.8, 0.5, 0.08, "metal", {deco = 2, z = 4}) k.put(0.76, 1.7, 0.16, 0.27, "metal", {deco = 2, z = 4})
end
function D.wall(k, L, w)
  if L.tier == 1 then
    for i = 0, 3 do
      local h = 2.2 + k.r(-0.15, 0.25)
      k.put(0.02 + i * 0.29, 0, 0.27, h, "plank", {tone = 0.8 + 0.12 * (i % 2)})
      k.put(0.06 + i * 0.29, h - 0.09, 0.19, 0.19, "plank", {rot = 45, deco = 1, tone = 0.85 + 0.12 * (i % 2), z = -1})
    end
    k.put(-0.05, 0.6, w + 0.1, 0.13, "beam", {deco = 1, z = 2}) k.put(-0.05, 1.6, w + 0.1, 0.13, "beam", {deco = 1, z = 2})
  else
    k.wall(0, 0, w, 2.3, {}, "wallS", 0.46)
    k.put(-0.08, 2.3, w + 0.16, 0.16, "stone", {deco = 1, tone = 0.85})
    k.crenels(-0.08, w + 0.08, 2.46, "wallS")
    k.put(w / 2 - 0.05, 1.3, 0.1, 0.35, "beam", {deco = 2, z = 2}) k.put(w / 2 - 0.1, 1.65, 0.2, 0.26, "fire", {anim = "flame", deco = 2, z = 3, phase = 1})
  end
end
function D.tower(k, L, w)
  local a, b = 0.35, w - 0.35
  k.put(a - 0.12, 0, b - a + 0.24, 0.3, "base")
  k.wall(a, 0.3, b - a, 3.3, {{x = (b - a) / 2 - 0.35, y = 0, w = 0.7, h = 1.25, kind = "door"}, {x = (b - a) / 2 - 0.13, y = 1.7, w = 0.26, h = 0.6, kind = "window"}}, "wallS", k.detail == 1 and 2 or 0.85)
  k.put(a - 0.3, 3.6, b - a + 0.6, 0.2, "beam", {z = 2})
  k.wall(a - 0.25, 3.8, b - a + 0.5, 0.85, {{x = (b - a + 0.5) / 2 - 0.55, y = 0.2, w = 0.35, h = 0.45, kind = "window"}, {x = (b - a + 0.5) / 2 + 0.2, y = 0.2, w = 0.35, h = 0.45, kind = "window"}}, "wallS", 0.45)
  if L.roof == "flat" or L.roof == "hip" then
    k.crenels(a - 0.3, b + 0.3, 4.65, "wallS") k.flagpole(w / 2, 4.65, 1.7)
  else
    k.flagpole(w / 2 - 0.04, 4.65 + (L.roof == "dome" and 1 or 1.7), 1.1)
    k.roof(a - 0.25, b + 0.25, 4.65, L.roof == "dome" and "dome" or "steep", L.roof == "dome" and 1 or 1.75, L.cover)
  end
end
function D.townhall(k, L, w)
  local _, ch = skin(k, true)
  k.put(0, 0, w, 0.18, "base") k.put(0.2, 0.18, w - 0.4, 0.18, "base", {tone = 0.9})
  local a, b = 0.5, w - 0.5
  local W0 = b - a
  k.wall(a, 0.36, W0, 2.1, {{x = W0 / 2 - 0.55, y = 0, w = 1.1, h = 1.6, kind = "door"}, {x = 0.55, y = 0.6, w = 0.55, h = 0.9, kind = "window"}, {x = W0 - 1.1, y = 0.6, w = 0.55, h = 0.9, kind = "window"}}, "wallS", ch * 1.2)
  for _, x in ipairs({0.3, 1.5, w - 1.78, w - 0.58}) do
    k.put(x, 0.36, 0.28, 2.1, "stone", {z = 3, tone = 1.1, deco = 1}) k.put(x - 0.07, 2.32, 0.42, 0.14, "stone", {z = 4, deco = 2, tone = 0.95})
  end
  k.put(0.15, 2.46, w - 0.3, 0.28, "stone", {z = 2, tone = 0.95})
  for _, x in ipairs({0.95, w - 1.35}) do k.put(x, 1.15, 0.4, 1.15, "cloth", {deco = 2, z = 5, anim = "wave"}) end
  k.flagpole(w / 2 - 0.04, 2.74 + 1.2, 1.7)
  k.roof(0.3, w - 0.3, 2.74, (L.roof == "dome" or L.roof == "pagoda") and L.roof or "gable", 1.3, L.cover)
  k.put(w / 2 - 0.27, 3.0, 0.54, 0.54, L.tier >= 3 and "metal" or "coin", {rot = 45, deco = 1, z = 4, tone = 1.1})
  if L.tier >= 3 then k.put(w / 2 - 0.03, 3.25, 0.06, 0.24, "beam", {deco = 2, z = 5, tone = 0.3}) k.put(w / 2, 3.24, 0.18, 0.06, "beam", {deco = 2, z = 5, tone = 0.3}) end
end
function D.castle(k, L, w)
  local tw = 1.5
  k.put(0, 0, w, 0.22, "base")
  local cw = w - 2 * tw
  k.wall(tw, 0.22, cw, 2.5, {{x = cw / 2 - 0.6, y = 0, w = 1.2, h = 1.6, kind = "gate"}, {x = 0.3, y = 1.75, w = 0.3, h = 0.45, kind = "window"}, {x = cw - 0.6, y = 1.75, w = 0.3, h = 0.45, kind = "window"}}, "wallS", k.detail == 1 and 2 or 0.9)
  k.put(tw + cw / 2 - 0.6, 0.22, 1.2, 1.6, "door", {z = 0, tone = 0.4})
  for i = 0, 2 do k.put(tw + cw / 2 - 0.42 + i * 0.38, 0.22, 0.08, 1.6, "metal", {deco = 2, z = 2, tone = 0.6}) end
  k.crenels(tw, tw + cw, 2.72, "wallS")
  k.put(tw + cw / 2 - 0.3, 1.95, 0.6, 0.7, "cloth", {deco = 1, z = 3})
  for i = 0, 1 do
    local x = i * (w - tw)
    k.wall(x, 0.22, tw, 4.0, {{x = tw / 2 - 0.16, y = 1.2, w = 0.32, h = 0.6, kind = "window"}, {x = tw / 2 - 0.2, y = 2.8, w = 0.4, h = 0.6, kind = "window"}}, "wallS", k.detail == 1 and 2 or 1.0)
    k.put(x - 0.14, 4.22, tw + 0.28, 0.2, "stone", {z = 2, tone = 0.88})
    if L.roof == "flat" then k.crenels(x - 0.14, x + tw + 0.14, 4.42, "wallS") k.flagpole(x + tw / 2, 4.42, 1.4)
    else
      k.flagpole(x + tw / 2 - 0.04, 4.42 + (L.roof == "dome" and 0.9 or 1.7), 1.0)
      k.roof(x + 0.05, x + tw - 0.05, 4.42, L.roof == "dome" and "dome" or "steep", L.roof == "dome" and 0.9 or 1.75, L.cover)
    end
  end
end
function D.factory(k, L, w)
  k.put(0, 0, w, 0.2, "base")
  k.wall(0.1, 0.2, w - 0.2, 2.2, {{x = 0.3, y = 0, w = 1.0, h = 1.5, kind = "door"}, {x = 1.7, y = 0.9, w = 0.8, h = 0.8, kind = "window"}, {x = 2.8, y = 0.9, w = 0.8, h = 0.8, kind = "window"}, {x = 3.9, y = 0.9, w = 0.6, h = 0.8, kind = "window"}}, "metal", 0.75)
  for i = 0, 1 do
    k.put(w - 1.2 + i * 0.62, 2.4, 0.42, 2.0 + i * 0.5, "wallS", {z = -1, tone = 0.8}) k.put(w - 1.25 + i * 0.62, 4.2 + i * 0.5, 0.52, 0.16, "metal", {deco = 1, z = 0, tone = 0.6})
    k.smoke = k.smoke or {} k.smoke[#k.smoke + 1] = {w - 0.99 + i * 0.62, 4.6 + i * 0.5}
  end
  for i = 0, 2 do                               -- sawtooth roof
    local x = 0.1 + i * 1.2
    k.put(x + 0.06, 2.4, 1.1, 0.35, "metal", {tone = 0.8}) k.beam(x, 2.42, x + 1.12, 3.1, 0.16, "sheet", {z = 2})
    k.put(x + 1.04, 2.42, 0.13, 0.7, "glass", {glow = true, deco = 1, z = 2})
  end
  for i = 0, 1 do                               -- turning gears
    local x, y, r = 0.95 + i * 0.62, 1.95 - i * 0.1, 0.36 - i * 0.08
    for q = 0, 1 do k.put(x - r, y - r, r * 2, r * 2, "metal", {anim = "spin", phase = q * 45 + i * 22, turn = i == 0 and 40 or -52, deco = q == 0 and 1 or 2, z = 4, tone = 0.72 - 0.1 * i}) end
    k.put(x - 0.08, y - 0.08, 0.16, 0.16, "metal", {deco = 2, z = 5, tone = 1.2})
  end
end
function D.monument(k, L, w)
  k.put(0, 0, w, 0.22, "base") k.put(0.25, 0.22, w - 0.5, 0.22, "stone", {tone = 0.92})
  k.put(w / 2 - 0.28, 0.44, 0.56, 1.0, "stone", {tone = 1.05, deco = 1}) k.put(w / 2 - 0.4, 1.44, 0.8, 0.13, "stone", {deco = 1, tone = 0.9})
  k.put(w / 2 - 0.62, 1.88, 1.24, 1.24, "gem", {anim = "bob", glowy = true, deco = 1, alpha = 0.22, z = 2, turn = -14})
  k.put(w / 2 - 0.4, 2.1, 0.8, 0.8, "gem", {anim = "bob", z = 3, turn = 22})
end
function D.campfire(k, L, w)
  for i = 0, 3 do k.put(0.2 + i * 0.34, 0, 0.26, 0.2, "base", {deco = i % 3 == 0 and 0 or 1, z = 3, tone = 0.8 + 0.1 * (i % 2)}) end
  k.beam(0.35, 0.1, 1.2, 0.32, 0.14, "beam", {z = 1, deco = 1}) k.beam(0.4, 0.32, 1.25, 0.1, 0.14, "beam", {z = 1, tone = 0.75})
  for i = 0, 2 do k.put(0.5 + i * 0.2, 0.25, 0.24, 0.55 + 0.25 * (i % 2), "fire", {anim = "flame", phase = i * 2, z = 2, deco = 1}) end
  k.put(-0.35, 0, 0.45, 0.3, "beam", {deco = 2, tone = 1.1}) k.put(w - 0.1, 0, 0.45, 0.3, "beam", {deco = 2, tone = 1.1})
  k.smoke = {{0.8, 1.2}}
end
function D.well(k, L, w)
  k.wall(0.2, 0, w - 0.4, 0.75, {}, "stone", 0.25) k.put(0.12, 0.75, w - 0.24, 0.12, "stone", {tone = 0.85})
  k.put(0.25, 0.87, 0.12, 1.2, "beam") k.put(w - 0.37, 0.87, 0.12, 1.2, "beam", {deco = 1})
  k.put(0.25, 1.75, w - 0.5, 0.1, "beam", {deco = 1, tone = 1.2}) k.put(w / 2 - 0.02, 1.2, 0.04, 0.55, "thatch", {deco = 2}) k.put(w / 2 - 0.13, 0.98, 0.26, 0.24, "beam", {deco = 2, z = 2})
  k.roof(0.25, w - 0.25, 2.07, "gable", 0.6, L.cover)
end
function D.market(k, L, w)
  k.put(0.15, 0, 0.12, 2.0, "beam") k.put(w - 0.27, 0, 0.12, 2.0, "beam")
  k.put(0.3, 0, w - 0.6, 0.8, "plank") k.put(0.2, 0.8, w - 0.4, 0.1, "beam", {z = 2})
  local n = 6
  for i = 0, n - 1 do                           -- striped awning
    local x = i * w / n
    k.put(x, 2.0, w / n, 0.42, "cloth", {tint = i % 2 == 0 and 0.9 or 0.0, tone = 1.1, deco = 0, z = 3})
    k.put(x + 0.04, 1.86, w / n - 0.08, 0.16, "cloth", {tint = i % 2 == 0 and 0.75 or 0.0, tone = 0.95, deco = 2, z = 3})
  end
  k.put(-0.05, 2.42, w + 0.1, 0.12, "beam", {deco = 1})
  for i = 0, 4 do k.put(0.42 + i * 0.52, 0.9, 0.34, 0.24 + 0.1 * (i % 2), i % 2 == 0 and "goods" or "coin", {deco = i % 2 == 0 and 1 or 2, z = 2}) end
end
function D.windmill(k, L, w)
  local m = w / 2
  k.put(m - 1.05, 0, 2.1, 0.25, "base")
  for i = 0, 4 do
    local hw = 0.95 - i * 0.1
    if i == 0 then k.wall(m - hw, 0.25, hw * 2, 1.2, {{x = hw - 0.35, y = 0, w = 0.7, h = 1.2, kind = "door"}}, "wallS", 0.6)
    else k.put(m - hw, 0.65 + i * 0.8, hw * 2, 0.8, "wallS", {tone = i % 2 == 0 and 0.94 or 1.04}) end
  end
  k.put(m - 0.17, 2.4, 0.34, 0.45, "glass", {glow = true, deco = 1, z = 2})
  local y = 4.65
  k.roof(m - 0.62, m + 0.62, y, L.roof == "dome" and "dome" or "gable", 0.8, L.cover)
  for i = 0, 3 do
    k.put(m - 0.05, y - 0.35, 0.1, 1.9, "beam", {anim = "blade", px = m, py = y - 0.25, rad = 0.95, phase = i * 90, z = 5, deco = 0})
    k.put(m - 0.2, y - 0.35, 0.42, 1.35, "cloth", {anim = "blade", px = m, py = y - 0.25, rad = 1.2, side = 0.24, phase = i * 90, z = 4, tint = 0.35, deco = 1})
  end
  k.put(m - 0.14, y - 0.39, 0.28, 0.28, "metal", {z = 6, deco = 1, tone = 0.7})
end
function D.school(k, L, w)
  local _, ch = skin(k, true)
  k.put(0, 0, w, 0.2, "base")
  local a, W0 = 0.35, w - 0.7
  k.wall(a, 0.2, W0, 1.9, {{x = W0 / 2 - 0.45, y = 0, w = 0.9, h = 1.45, kind = "door"}, {x = 0.35, y = 0.55, w = 0.55, h = 0.8, kind = "window"}, {x = W0 - 0.9, y = 0.55, w = 0.55, h = 0.8, kind = "window"}}, "wallS", ch)
  k.put(a - 0.15, 2.1, W0 + 0.3, 0.2, "stone", {z = 2, tone = 0.92})
  k.roof(a + 0.2, w - a - 0.2, 2.3, "dome", 1.35, L.cover)
  k.put(w / 2 - 0.28, 1.72, 0.56, 0.32, "gem", {rot = 0, z = 4, deco = 1})
  k.put(w / 2 - 0.25, 4.25, 0.5, 0.5, "gem", {anim = "bob", turn = 30, z = 3})
end
function D.statue(k, L, w)
  k.put(0, 0, w, 0.25, "base") k.put(0.2, 0.25, w - 0.4, 0.6, "stone")
  local m, o = w / 2, {tone = 1.0}
  k.put(m - 0.2, 0.85, 0.16, 0.6, "metal", o) k.put(m + 0.04, 0.85, 0.16, 0.6, "metal", {deco = 1})
  k.put(m - 0.24, 1.45, 0.48, 0.65, "metal", {tone = 0.95}) k.put(m - 0.17, 2.12, 0.34, 0.34, "metal", {tone = 1.08, deco = 1})
  k.beam(m + 0.2, 2.0, m + 0.62, 2.45, 0.13, "metal", {deco = 1}) k.put(m + 0.58, 2.2, 0.07, 1.1, "metal", {deco = 1, tone = 0.8}) k.put(m + 0.46, 3.1, 0.32, 0.32, "gem", {deco = 1, rot = 45, z = 2})
end

-- the look of one building: style from the town's materials, the rest from its own dice
function D.look(s, bp)
  local wood, stone = K.wood[K.local_(s, "wood")] or K.wood.oak, K.stone[K.local_(s, "stone")] or K.stone.granite
  local t = D.tier(s)
  local roof = t >= 2 and stone.roof and (stone.roof ~= "dome" or bp ~= "hut") and stone.roof or wood.roof
  if stone.roof == "dome" and (bp == "house" or bp == "hut") then roof = wood.roof end
  local y = ST.of(s)
  if y.roof and (y.roof ~= "dome" or bp ~= "hut" and bp ~= "house") then roof = y.roof end
  local L = {seed = rnd(100000), detail = CFG.DETAIL, tier = t, roof = roof, wall = wood.wall, floors = bp == "skyscraper" and 6 or 2, flowers = rnd() < 0.45,
    wood = K.local_(s, "wood"), sv = y.v, win = y.win, facade = y.facade, balcony = y.balcony, arcade = y.arcade, dormer = y.dormer, crown = y.crown, paint = y.paint}
  if bp == "machine" and s.plan_ then L.use, L.seed = s.plan_.use, s.plan_.seed end
  return L
end
function D.tier(s) return s.know.skyscraper and s.know.power and 5 or s.know.engine and 4 or (s.know.brick and s.know.arch) and 3 or s.know.brick and 2 or 1 end
function D.parts(bp, look)                      -- returns the groups to build: each has one paid part and its trimmings
  local w = WIDTH[bp]
  local L = {}
  for a, b in pairs(look) do L[a] = b end
  local k = builder(look.seed, L)
  D.extend(k)
  skin(k)
  D[bp](k, L, w)
  local n, cost = #k.parts, COST[bp] + (bp == "house" and (L.floors - 2) * 4 or bp == "skyscraper" and L.floors or 0)
  cost = min(cost, n)
  local groups = {}
  for i, p in ipairs(k.parts) do
    if i == 1 or floor(i * cost / n) > floor((i - 1) * cost / n) and #groups < cost then groups[#groups + 1] = {} p.cost = true end
    local g = groups[#groups]
    g[#g + 1] = p
  end
  -- ornaments never hold up a building: only factories and statues really need metal
  if bp ~= "factory" and bp ~= "statue" and bp ~= "skyscraper" then
    for _, g in ipairs(groups) do
      local r = g[1].role
      if r == "metal" or r == "coin" or r == "goods" or r == "gem" and bp ~= "monument" then g.pay = "plank" end
    end
  end
  return groups, w, n, k.smoke
end
---------------------------------------------------------------- how tools look
-- A tool is drawn from parts along its handle: u runs from the grip to the head, v points to the
-- cutting side. The invented "gene" sets the shape: 1 length, 2 weight of the head, 3 sharpness, 4 curve.
-- Colors come from the wood, stone, metal and fiber that were really used.
local TL = {}
local function toolkit(t)
  local g, m = t.g or {0.5, 0.5, 0.5, 0.5}, t.m or {}
  local head = K.color(m.hk or "stone", m.hv)
  local h = {parts = {}, len = g[1], fat = g[2], edge = g[3], curve = g[4],
    wood = K.color("wood", m.wood), fiber = K.color("fiber", m.fiber), head = head,
    dark = U.mul(head, 0.72), shine = U.mix(head, {1, 1, 1}, 0.3 + 0.45 * g[3])}
  function h.put(u, v, len, wid, c, o)
    local p = {u = u, v = v, w = len, h = wid, c = c, r = 0, z = 11}
    if o then for a, b in pairs(o) do p[a] = b end end
    if not (p.deco and CFG.DETAIL < p.deco) then h.parts[#h.parts + 1] = p end
    return p
  end
  return h
end
function TL.axe(h)
  local L, H = 0.75 + 0.4 * h.len, 0.26 + 0.26 * h.fat
  h.put(L / 2, 0, L, 0.09, h.wood) h.put(0.1, 0, 0.2, 0.11, h.fiber, {deco = 2, z = 12})
  h.put(L - 0.14, 0, 0.26, 0.14, h.dark, {z = 12})
  h.put(L - 0.14, 0.06 + H / 2, 0.24 + 0.1 * h.fat, H, h.head)
  h.put(L - 0.14, 0.06 + H, 0.34 + 0.16 * h.fat, 0.05 + 0.05 * h.edge, h.shine, {z = 12})
  if h.curve > 0.62 then                        -- double-bladed
    h.put(L - 0.14, -0.06 - H * 0.35, 0.22, H * 0.7, h.head) h.put(L - 0.14, -0.06 - H * 0.7, 0.3, 0.06, h.shine, {z = 12, deco = 2})
  end
end
function TL.pickaxe(h)
  local L, R = 0.8 + 0.35 * h.len, 0.3 + 0.2 * h.fat
  local a = 12 + 26 * h.curve
  h.put(L / 2, 0, L, 0.09, h.wood) h.put(0.1, 0, 0.2, 0.11, h.fiber, {deco = 2, z = 12})
  local ca, sa = math.cos(a / 57.3), sin(a / 57.3)
  for s = -1, 1, 2 do
    h.put(L - 0.05 - sa * R / 2, s * ca * R / 2, 0.12, R + 0.05, h.head, {r = s * a, z = 12})
    h.put(L - 0.05 - sa * R, s * ca * R, 0.07, 0.12 + 0.1 * h.edge, h.shine, {r = s * a, z = 13})
  end
  h.put(L - 0.04, 0, 0.17, 0.16, h.dark, {z = 13, deco = 2})
end
function TL.hammer(h)
  local L, H = 0.7 + 0.35 * h.len, 0.36 + 0.34 * h.fat
  h.put(L / 2, 0, L, 0.1, h.wood) h.put(0.1, 0, 0.2, 0.12, h.fiber, {deco = 2, z = 12})
  h.put(L - 0.02, 0, 0.22 + 0.14 * h.fat, H, h.head, {z = 12})
  h.put(L - 0.02, H / 2, 0.27 + 0.14 * h.fat, 0.08, h.shine, {z = 13})
  if h.curve > 0.55 then h.put(L - 0.02, -H / 2 - 0.05, 0.12, 0.16, h.dark, {z = 12}) else h.put(L - 0.02, -H / 2, 0.27 + 0.14 * h.fat, 0.08, h.shine, {z = 13}) end
  h.put(L - 0.02, 0, 0.24 + 0.14 * h.fat, 0.08, h.fiber, {z = 13, deco = 2})
end
function TL.sword(h)
  local B, w = 0.7 + 0.55 * h.len, 0.1 + 0.1 * h.fat
  h.put(0.1, 0, 0.22, 0.09, h.fiber) h.put(-0.03, 0, 0.1, 0.13, h.dark, {deco = 2})
  h.put(0.24, 0, 0.07, 0.3 + 0.22 * h.curve, U.mix(h.head, {0.95, 0.75, 0.25}, 0.45), {z = 13})
  h.put(0.27 + B / 2, 0, B, w, h.head, {z = 12})
  h.put(0.27 + B / 2, w / 2 - 0.015, B, 0.03 + 0.03 * h.edge, h.shine, {z = 13})
  h.put(0.27 + B, 0, w * 0.74, w * 0.74, h.shine, {r = 45, z = 11})
end
function TL.spear(h)
  local L = 1.4 + 0.6 * h.len
  h.put(L / 2 - 0.35, 0, L, 0.07, h.wood)
  h.put(L - 0.4, 0, 0.12, 0.12, h.fiber, {z = 12})
  h.put(L - 0.2, 0, 0.3 + 0.12 * h.edge, 0.12 + 0.1 * h.fat, h.head, {z = 12})
  h.put(L - 0.02 + 0.08 * h.edge, 0, 0.1 + 0.07 * h.fat, 0.1 + 0.07 * h.fat, h.shine, {r = 45, z = 12})
  h.put(L - 0.46, -0.1, 0.06, 0.2, {1, 1, 1}, {nation = true, deco = 1, z = 11})
  if h.curve > 0.6 then for s = -1, 1, 2 do h.put(L - 0.3, s * 0.12, 0.2, 0.06, h.dark, {r = s * 35, z = 12, deco = 2}) end end
end
function TL.bow(h)
  local R, a = 0.45 + 0.25 * h.len, 18 + 22 * h.curve
  local ca, sa = math.cos(a / 57.3), sin(a / 57.3)
  local t = 0.07 + 0.05 * h.fat
  h.put(0.2, 0, t + 0.03, 0.26, h.fiber, {z = 12})
  for s = -1, 1, 2 do
    h.put(0.2 - sa * R / 2, s * (0.1 + ca * R / 2), t, R, h.wood, {r = s * a})
    h.put(0.2 - sa * R, s * (0.1 + ca * R), t + 0.03, 0.09, h.head, {r = s * a, z = 12, deco = 2})
  end
  h.put(0.2 - sa * R, 0, 0.025, 2 * (0.1 + ca * R), {0.94, 0.92, 0.86}, {z = 10})
  h.put(0.22, 0, 0.75, 0.035, h.wood, {z = 13, deco = 1}) h.put(0.62, 0, 0.09, 0.09, h.head, {r = 45, z = 13, deco = 1})
end
function TL.cannon(h)
  local L, w = 0.7 + 0.45 * h.len, 0.22 + 0.16 * h.fat
  h.put(L / 2, 0, L, w, h.head)
  h.put(L, 0, 0.14, w + 0.1, h.dark, {z = 12}) h.put(L * 0.35, 0, 0.08, w + 0.06, U.mix(h.head, {0.95, 0.75, 0.25}, 0.5), {z = 12, deco = 2})
  h.put(L + 0.05, 0, 0.06, w * 0.6, {0.08, 0.08, 0.1}, {z = 13})
  h.put(-0.05, 0, 0.16, w * 0.7, h.dark) h.put(0.1, -w / 2 - 0.09, 0.12, 0.2, h.wood, {z = 10})
  h.put(0.12, w / 2 + 0.05, 0.05, 0.12, h.fiber, {deco = 2})
end
function TL.engine(h)                           -- a powered hammer with a turning gear
  local L, w = 0.65 + 0.3 * h.len, 0.3 + 0.16 * h.fat
  h.put(L / 2, 0, L, 0.13, h.dark) h.put(L * 0.45, 0.04, 0.36, w, h.head, {z = 12})
  for q = 0, 1 do h.put(L * 0.45, 0.04, w * 0.62, w * 0.62, U.mul(h.dark, 0.85 + 0.2 * q), {spin = 1, r = q * 45, z = 13, deco = q == 0 and 1 or 2}) end
  h.put(L + 0.03, 0, 0.2, 0.34 + 0.2 * h.fat, h.head, {z = 12}) h.put(L + 0.13, 0, 0.06, 0.38 + 0.2 * h.fat, h.shine, {z = 13})
  h.put(L * 0.25, w / 2 + 0.1, 0.08, 0.2, {0.3, 0.3, 0.32}, {z = 11, deco = 2})
end
-- how the tool is held: resting angle, swing in degrees, thrust along the handle
TL.POSE = {axe = {62, -115}, pickaxe = {65, -120}, hammer = {60, -115}, sword = {55, -110}, spear = {78, -70, 0.45},
  bow = {0, 0, -0.12}, cannon = {8, 10, -0.28}, engine = {40, -60}}

function TL.make(n, t)                          -- builds the parts for the tool n is holding
  local f = TL[t.kind]
  if not f then return end
  local h = toolkit(t)
  f(h)
  local list = {}
  for _, p in ipairs(h.parts) do
    if p.nation then p.c = n.home and W.colorOf(n.home) or {0.8, 0.2, 0.2} end
    p.x, p.y, p.rot = n.x, n.y, p.r
    P.put(p)
    list[#list + 1] = p
  end
  return list
end
function TL.move(n, dt)                         -- keeps it in the hand and swings it
  local list = n.toolParts
  if not list then return end
  local pose = TL.POSE[n.holding.kind] or TL.POSE.axe
  n.swing = max(0, (n.swing or 0) - dt * 4)
  n.spin = (n.spin or 0) + dt * 200
  local fighting = n.holding.kind == "spear" and n.act == "fight"
  local a = (fighting and 12 or pose[1]) + (fighting and 0 or pose[2] * n.swing)
  local push = (pose[3] or 0) * n.swing
  local key = floor(n.x * 100) * 1000 + floor(n.y * 100) + a * 7 + n.dir * 0.5
  local still = key == n.toolKey
  n.toolKey = key
  local ca, sa = math.cos(a / 57.29578), sin(a / 57.29578)
  if not W.turn then ca, sa, a = 0.5, 0.87, 0 end
  local d = n.dir
  local hx, hy = n.x + d * 0.3, n.y + 0.08
  for _, p in ipairs(list) do
    if p.e and (not still or p.spin or not p.set) then
      local u, v = p.u + push, -p.v                       -- v > 0 is the front edge
      p.x = hx + d * (u * ca - v * sa)
      p.y = hy + u * sa + v * ca
      p.rot = d * (a + (p.spin and n.spin or -p.r))
      A.setPos(p.e, p.x, p.y)
      A.e(p.e, "rot", p.rot)
      p.set = true
    end
  end
end
function TL.drop(n)
  if n.toolParts then for _, p in ipairs(n.toolParts) do P.drop(p) end n.toolParts = nil end
end

---- what a tool is made of, from the varieties that were spent
function TL.materials(n, used)
  local o = n.home or n
  local m = {wood = used.wood or K.local_(o, "wood"), fiber = used.fiber or K.local_(o, "fiber")}
  if used.metal then m.hk, m.hv = "metal", used.metal
  elseif used.stone then m.hk, m.hv = "stone", used.stone
  else m.hk, m.hv = "wood", m.wood end
  return m
end
function TL.quality(m) return 0.6 * K.q(m.hk, m.hv) + 0.4 * K.q("wood", m.wood) end
function TL.title(kind, m) return (kind == "bow" and m.wood or m.hv) .. " " .. TOOL[kind] end
function TL.recipe(m, kind)                     -- "iron and oak"
  if kind == "bow" or m.hk == "wood" then return m.wood .. " and " .. m.fiber end
  if kind == "cannon" or kind == "engine" then return m.hv end
  return m.hv .. " and " .. m.wood
end

---------------------------------------------------------------- how nature looks
local NL = {}
local function sprout(seed)
  local k = {parts = {}, r = U.dice(seed)}
  function k.put(x, y, w, h, c, o)               -- x is the middle, y the bottom
    local p = {dx = x, dy = y + h / 2, w = w, h = h, c = U.mul(c, k.r(0.93, 1.07)), z = -2}
    if o then for a, b in pairs(o) do p[a] = b end end
    if not (p.deco and CFG.DETAIL < p.deco) then k.parts[#k.parts + 1] = p end
  end
  function k.blob(x, y, r, c, o)                 -- a round shape made of turned squares; y is the middle
    local n = CFG.DETAIL >= 2 and 3 or 2
    for i = 0, n - 1 do
      k.put(x, y - r * 0.82, r * 1.64, r * 1.64, U.mul(c, 1 + 0.05 * (i - 1)), o)
      k.parts[#k.parts].rot = i * 90 / n + 8
    end
  end
  function k.beam(x1, y1, x2, y2, t, c, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    k.put((x1 + x2) / 2, (y1 + y2) / 2 - t / 2, len, t, c, o)
    local p = k.parts[#k.parts]
    if p then p.rot = U.deg(x2 - x1, y2 - y1) end
  end
  return k
end
function NL.wood(k, d)
  local b, l, r = d.bark, d.leaf, k.r
  local live = {live = true, z = -1}
  if d.tree == "cone" then                       -- a fir: branches that hang down on both sides
    k.put(0, 0, 0.24, 3.1, b)
    for i = 0, 4 do
      local y, w, c = 0.95 + i * 0.5, 1.15 - i * 0.2, U.mul(l, 0.86 + i * 0.08)
      k.beam(0.05, y + 0.42, -w, y - 0.1, 0.34, c, live) k.beam(-0.05, y + 0.42, w, y - 0.1, 0.34, U.mul(c, 0.92), live)
    end
    k.put(0, 3.0, 0.24, 0.24, U.mul(l, 1.3), {live = true, rot = 45, z = -1})
  elseif d.tree == "tall" then
    k.beam(0, 0, 0.08, 2.6, 0.2, b)
    for i = 0, 2 do k.put(0.04 * (i % 2 == 0 and 1 or -1), 0.4 + i * 0.6, 0.14, 0.07, {0.2, 0.18, 0.17}, {deco = 2, z = -1}) end
    k.blob(-0.2, 2.35, 0.55, U.mul(l, 0.92), live) k.blob(0.25, 2.7, 0.5, l, live) k.blob(0.02, 3.2, 0.42, U.mul(l, 1.12), live)
  elseif d.tree == "blossom" then
    k.beam(0.05, 0, -0.1, 1.1, 0.26, b) k.beam(-0.1, 1.0, -0.65, 1.75, 0.15, b) k.beam(-0.08, 1.0, 0.6, 1.8, 0.15, b)
    k.blob(-0.75, 1.95, 0.55, U.mul(l, 0.95), live) k.blob(0.7, 2.0, 0.55, l, live) k.blob(0, 2.45, 0.68, U.mul(l, 1.05), live)
    for i = 0, 2 do k.put(-0.8 + i * 0.75, 0, 0.13, 0.05, l, {deco = 2}) end
  elseif d.tree == "twisted" then
    k.beam(0.1, 0, -0.15, 0.9, 0.3, b) k.beam(-0.15, 0.85, 0.2, 1.7, 0.22, b) k.beam(0.15, 1.6, -0.6, 2.3, 0.14, b) k.beam(0.15, 1.6, 0.75, 2.1, 0.13, b)
    k.blob(-0.75, 2.4, 0.42, l, live) k.blob(0.85, 2.2, 0.4, U.mul(l, 0.9), live) k.blob(0.1, 2.65, 0.48, U.mul(l, 1.1), live)
  else
    k.beam(0, 0, 0.03, 1.6, 0.32, b) k.beam(0.05, 0.9, 0.6, 1.5, 0.13, b) k.beam(0, 1.0, -0.55, 1.6, 0.13, b, {deco = 2})
    k.blob(-0.7, 1.85, 0.58, U.mul(l, 0.88), live) k.blob(0.72, 1.8, 0.55, U.mul(l, 0.94), live) k.blob(0, 2.3, 0.8, l, live)
    k.put(-0.25, 2.55, 0.3, 0.3, U.mul(l, 1.2), {live = true, rot = 30, deco = 2, z = 0}) k.put(0.3, 2.1, 0.24, 0.24, U.mul(l, 1.15), {live = true, rot = 50, deco = 2, z = 0})
  end
end
function NL.stone(k, d)
  k.blob(-0.35, 0.22, 0.5, U.mul(d.c, 0.86), {z = -2}) k.blob(0.45, 0.14, 0.38, d.c, {live = true, z = -1})
  k.put(0.02, 0.45, 0.6, 0.42, U.mul(d.c, 1.08), {rot = 14, live = true, z = -1}) k.put(-0.9, -0.03, 0.35, 0.26, U.mul(d.c, 0.95), {deco = 2, rot = 20})
  k.put(-0.42, 0.6, 0.44, 0.08, {0.4, 0.55, 0.28}, {deco = 2, rot = 7, z = 0})
end
function NL.ore(k, d)
  local rock = {0.36, 0.33, 0.35}
  k.put(-0.25, -0.05, 1.1, 0.75, rock, {rot = -6}) k.put(0.5, -0.05, 0.7, 0.55, U.mul(rock, 1.15), {rot = 10}) k.put(-0.1, 0.58, 0.6, 0.42, U.mul(rock, 0.9), {rot = 12})
  for i, q in ipairs({{-0.55, 0.3}, {-0.05, 0.2}, {0.2, 0.55}, {0.55, 0.2}, {-0.2, 0.72}}) do
    k.put(q[1], q[2], 0.2 + 0.05 * (i % 2), 0.2 + 0.05 * (i % 2), U.mul(d.c, 1 + 0.08 * (i % 3)), {rot = 45, live = true, z = 0, deco = i > 3 and 2 or nil})
  end
end
function NL.fiber(k, d)
  for i = -3, 3 do
    local h = 1.15 - abs(i) * 0.12 + k.r(-0.08, 0.08)
    if abs(i) < 3 or CFG.DETAIL >= 2 then
      k.beam(i * 0.09, 0, i * 0.24, h, 0.09, U.mul(d.c, 0.9 + 0.05 * (i % 3)), {live = true})
      k.put(i * 0.25, h - 0.04, 0.13, 0.2, d.tip, {live = true, z = 0, deco = i % 2 == 0 and 1 or 2})
    end
  end
end
function NL.food(k, d)
  if d.form == "tree" then
    k.put(0, 0, 0.24, 1.1, {0.4, 0.28, 0.18}) k.blob(-0.3, 1.3, 0.55, U.mul(d.leaf, 0.93)) k.blob(0.3, 1.45, 0.55, d.leaf)
    for i, q in ipairs({{-0.45, 1.1}, {0.05, 1.3}, {0.45, 1.05}, {-0.2, 1.65}, {0.3, 1.7}}) do k.put(q[1], q[2], 0.17, 0.17, d.c, {live = true, z = 0, deco = i > 3 and 2 or nil}) end
  elseif d.form == "ground" then
    k.put(0, 0, 1.9, 0.12, d.leaf)
    for i = -1, 1 do
      k.put(i * 0.6, 0.1, 0.46, 0.38, d.c, {live = true, z = 0}) k.put(i * 0.6, 0.1, 0.12, 0.38, U.mul(d.c, 0.8), {live = true, z = 1, deco = 2})
      k.put(i * 0.6 + 0.04, 0.47, 0.08, 0.13, d.leaf, {z = 1, deco = 2})
    end
  elseif d.form == "shroom" then
    for i, q in ipairs({{-0.5, 0.45, 0.6}, {0.05, 0.7, 0.8}, {0.6, 0.4, 0.5}}) do
      k.put(q[1], 0, 0.16, q[2], d.leaf) k.put(q[1], q[2] - 0.02, q[3], 0.22, d.c, {live = true, z = 0}) k.put(q[1], q[2] + 0.19, q[3] * 0.6, 0.12, U.mul(d.c, 1.1), {live = true, z = 0})
      k.put(q[1] - 0.1, q[2] + 0.06, 0.09, 0.09, {0.97, 0.94, 0.88}, {live = true, z = 1, deco = 2})
    end
  else
    k.blob(-0.3, 0.32, 0.45, d.leaf) k.blob(0.4, 0.25, 0.38, U.mul(d.leaf, 0.9)) k.blob(0.05, 0.55, 0.4, U.mul(d.leaf, 1.1))
    for i, q in ipairs({{-0.5, 0.2}, {-0.1, 0.35}, {0.35, 0.15}, {0.1, 0.65}, {0.6, 0.25}, {-0.35, 0.5}}) do k.put(q[1], q[2], 0.15, 0.15, d.c, {rot = 45, live = true, z = 0, deco = i > 4 and 2 or nil}) end
  end
end
function NL.parts(kind, v, seed)
  local d = K[kind][v] or K[kind][DEFAULT[kind]]
  if not W.fancy then                           -- plain blocks
    local l = {{dx = 0, dy = W.bs / 2, w = W.bs, h = W.bs, c = kind == "wood" and d.bark or d.c, live = kind ~= "wood"}}
    if kind == "wood" then l[2] = {dx = 0, dy = W.bs * 1.5, w = W.bs, h = W.bs, c = d.leaf, live = true} end
    return l
  end
  local k = sprout(seed)
  if kind == "wood" and IT.has("tree") then      -- the game has trees of its own
    return {{dx = 0, dy = 1.5, w = 2, h = 3, base = 0, natural = 4.2, item = "tree", c = U.mix(d.leaf, {1, 1, 1}, 0.35), live = true, z = -2}}
  end
  NL[kind](k, d)
  for _, p in ipairs(k.parts) do
    if kind == "wood" then p.item = p.live and "leaf" or "wood" elseif kind == "stone" or kind == "ore" and not p.live then p.item = IT.has("stone") and "stone" or nil      -- rocks are never made of bricks
    elseif kind == "food" and not p.live and d.form ~= "shroom" then p.item = "leaf" end
  end
  return k.parts
end

---------------------------------------------------------------- small effects
local FX = {list = {}, max = 16}
function FX.add(x, y, w, h, c, vx, vy, life, o)
  if not W.fancy or CFG.DETAIL < 2 or W.speed > 5 or #FX.list >= FX.max or P.used() > P.cap() - 20 then return end
  local p = {x = x, y = y, w = w, h = h, c = c, a = 1, rot = 0, vx = vx, vy = vy, life = life, t = 0, g = 0, grow = 0, turn = 0, z = 20}
  if o then for a, b in pairs(o) do p[a] = b end end
  p.a0 = p.a
  P.put(p)
  FX.list[#FX.list + 1] = p
end
function FX.chips(x, y, c, dir)                 -- splinters and sparks while working
  for _ = 1, 2 do FX.add(x, y, 0.09, 0.09, U.mul(c, 0.85 + rnd() * 0.4), (rnd() - 0.5) * 3 - dir, 2 + rnd() * 2, 0.6, {g = 9, turn = 400}) end
end
function FX.smoke(x, y) FX.add(x, y, 0.22, 0.22, {0.8, 0.8, 0.82}, 0.15 + rnd() * 0.2, 0.55 + rnd() * 0.2, 3.2, {a = 0.55, grow = 0.14, turn = 25, z = -3}) end
function FX.shot(x1, y1, x2, y2, kind, c)       -- arrows and cannonballs
  local t = max(0.12, abs(x2 - x1) / 16)
  if kind == "cannon" then
    FX.add(x1, y1, 0.2, 0.2, {0.15, 0.15, 0.17}, (x2 - x1) / t, (y2 - y1) / t + 2 * t, t, {g = 4})
    FX.add(x1, y1, 0.42, 0.42, {1, 0.78, 0.3}, 0, 0, 0.12, {turn = 300})
  else FX.add(x1, y1, 0.55, 0.05, c, (x2 - x1) / t, (y2 - y1) / t + 2 * t, t, {g = 4, aim = true}) end
end
function FX.tick(dt)
  for i = #FX.list, 1, -1 do
    local p = FX.list[i]
    p.t = p.t + dt
    if p.t >= p.life then P.drop(p) remove(FX.list, i)
    elseif p.e then
      p.vy = p.vy - p.g * dt
      p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
      p.rot = p.aim and U.deg(p.vx, p.vy) or p.rot + p.turn * dt
      A.setPos(p.e, p.x, p.y) A.e(p.e, "rot", p.rot)
      if p.grow > 0 then p.w, p.h = p.w + p.grow * dt, p.h + p.grow * dt P.size(p.e, p.w, p.h) end
      A.color(p.e, p.c, p.a0 * (1 - (p.t / p.life) ^ 2))
    end
  end
end
function TL.drill(h)
  local L, w = 0.55 + 0.3 * h.len, 0.26 + 0.14 * h.fat
  h.put(L / 2, 0, L, w, h.head) h.put(0.1, -w / 2 - 0.12, 0.14, 0.26, h.wood, {z = 10}) h.put(L * 0.4, 0, 0.1, w + 0.06, h.dark, {z = 12, deco = 2})
  for i = 0, 3 do h.put(L + 0.08 + i * 0.12, 0, 0.13, w * (0.85 - i * 0.2), i % 2 == 0 and h.shine or h.dark, {z = 12}) end
end
function TL.laser(h)
  local L, w = 0.8 + 0.35 * h.len, 0.13 + 0.09 * h.fat
  h.put(L / 2, 0, L, w, h.head) h.put(0.12, -0.14, 0.12, 0.24, h.dark, {z = 10}) h.put(L * 0.45, 0, L * 0.4, w * 0.4, {0.35, 0.95, 1}, {z = 13})
  h.put(L + 0.04, 0, 0.1, w + 0.08, h.dark, {z = 12}) h.put(L + 0.1, 0, 0.07, w * 0.6, {1, 0.35, 0.4}, {z = 13}) h.put(L * 0.5, w / 2 + 0.07, 0.28, 0.08, h.dark, {z = 12, deco = 2})
end
TL.POSE.drill, TL.POSE.laser = {-8, 14, 0.12}, {6, 4, -0.08}
---------------------------------------------------------------- vehicles
-- v speed, load extra cargo, alt flying height, armor and force in war, like which character likes it
local VH = {}
VH.KIND = {
  cart    = {c = {wood = 4}, v = 1.5, load = 5, like = "work", name = "cart"},
  bike    = {c = {metal = 2}, v = 1.8, load = 1, like = "kind", name = "bicycle"},
  car     = {c = {metal = 4}, v = 2.4, load = 5, like = "work", name = "car"},
  tank    = {c = {metal = 6}, v = 1.4, load = 2, armor = 0.55, force = 1.7, like = "brave", name = "tank"},
  balloon = {c = {fiber = 4, wood = 1}, v = 1.6, load = 2, alt = 7, like = "curious", name = "balloon"},
  plane   = {c = {metal = 3, fiber = 2, wood = 1}, v = 3.2, load = 2, alt = 9, force = 1.3, like = "curious", name = "airplane"},
}
VH.IDEAL = {0.62, 0.38, 0.82, 0.55}              -- hidden best shape: length, bulk, sleekness, flair
VH.MAX = 9
function VH.fit(g)
  local d = 0
  for i = 1, 4 do d = d + (g[i] - VH.IDEAL[i]) ^ 2 end
  return 0.82 + 0.4 * max(0, 1 - d * 1.5)
end
function VH.count() local c = 0 for _, n in ipairs(W.npcs) do if n.ride and not n.dead then c = c + 1 end end return c end
function VH.value(n, k, fit)
  local d = VH.KIND[k]
  local war = n.home and n.home.nat and W.atWar(n.home.nat)
  return d.v * fit + d.load * 0.09 + (d.force and (war and 1.6 or 0.2) * d.force or 0) + n.tr[d.like] * 1.2
end
function VH.best(n)                              -- a vehicle worth building, or nil
  if not n.home or not W.fancy or n.child and n.age < 200 then return end
  if not n.ride and VH.count() >= VH.MAX then return end
  local b, bv = nil, n.ride and VH.value(n, n.ride.kind, VH.fit(n.ride.g)) + 0.6 or 0.5
  for k, d in pairs(VH.KIND) do
    if n.know[k] and M.afford(n, d.c) and (not n.ride or n.ride.kind ~= k) then
      local ds = n.home.design["v_" .. k]
      local v = VH.value(n, k, ds and VH.fit(ds.gene) or 0.95)
      if v > bv then b, bv = k, v end
    end
  end
  return b, bv
end
function VH.build(n, k, gene, name)
  local d, used = VH.KIND[k], {}
  for m, q in pairs(d.c) do used[m] = M.spend(n, m, q) end
  VH.drop(n)
  local ds = n.home.design["v_" .. k]
  local g = gene or ds and ds.gene
  if not g then g = {} for i = 1, 4 do g[i] = 0.3 + rnd() * 0.4 end end
  local h = n.home
  n.ride = {kind = k, g = g, x = n.x, name = name or ds and ds.name or (used.metal or used.wood or used.fiber) .. " " .. d.name,
    m = {wood = used.wood or K.local_(h, "wood"), metal = used.metal or K.local_(h, "metal"), fiber = used.fiber or K.local_(h, "fiber")}}
  return n.ride
end
function VH.speed(n) return n.drive and n.ride and VH.KIND[n.ride.kind].v * VH.fit(n.ride.g) or 1 end
function VH.near(n) return n.ride and (n.drive or abs(n.ride.x - n.x) < 4) and VH.KIND[n.ride.kind] or nil end
function VH.drop(n, wreck)
  local r = n.ride
  if r and r.parts then
    for i, p in ipairs(r.parts) do
      if wreck and p.e and i <= 5 then p.gone = true P.crumble(p.e, n.dir or 1) p.e = nil else P.drop(p) end
    end
    r.parts = nil
  end
  n.ride, n.drive = nil, nil
end

---- drawing: x forward from the middle, y up from the ground
local DR = {}
local function kit(n, r)
  local h = {parts = {}, g = r.g, wood = K.color("wood", r.m.wood), metal = K.color("metal", r.m.metal), cloth = K.color("fiber", r.m.fiber),
    nation = n.home and W.colorOf(n.home) or {0.8, 0.3, 0.2}}
  h.body = U.mix(h.metal, h.nation, 0.55)
  h.dark = {0.17, 0.17, 0.2}
  function h.put(x, y, w, ht, c, o)
    local p = {u = x, v = y + ht / 2, w = w, h = ht, c = c, r = 0, z = 12}
    if o then for a, b in pairs(o) do p[a] = b end end
    if not (p.deco and CFG.DETAIL < p.deco) then h.parts[#h.parts + 1] = p end
    return p
  end
  function h.beam(x1, y1, x2, y2, t, c, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local p = h.put((x1 + x2) / 2, (y1 + y2) / 2 - t / 2, len, t, c, o)
    p.r = U.deg(x2 - x1, y2 - y1)
    return p
  end
  function h.wheel(x, r0, c, spokes)
    if IT.has("wheel") then h.put(x, 0, r0 * 2, r0 * 2, {1, 1, 1}, {roll = r0, z = 13, item = "wheel"}).v = r0 return end
    for q = 0, 1 do h.put(x, 0, r0 * 1.72, r0 * 1.72, c or h.dark, {r = q * 45, roll = r0, z = 13, deco = q == 0 and 0 or 1}).v = r0 end
    h.put(x, 0, r0 * 0.7, r0 * 0.7, spokes or h.metal, {roll = r0, z = 14, deco = 1}).v = r0
  end
  return h
end
function DR.cart(h)
  local L = 1.4 + 0.6 * h.g[1]
  h.put(0, 0.42, L, 0.14, U.mul(h.wood, 0.8)) h.put(0, 0.56, L, 0.3 + 0.2 * h.g[2], h.wood)
  h.put(-L / 2 + 0.05, 0.5, 0.1, 0.62, U.mul(h.wood, 0.7), {deco = 1}) h.put(L / 2 - 0.05, 0.5, 0.1, 0.62, U.mul(h.wood, 0.7), {deco = 1})
  h.beam(L / 2, 0.55, L / 2 + 0.75, 0.72, 0.07, U.mul(h.wood, 0.7), {deco = 1})
  h.put(-0.3, 0.9, 0.4, 0.32, h.cloth, {z = 11, deco = 2}) h.put(0.2, 0.9, 0.34, 0.26, h.nation, {z = 11, deco = 2})
  if h.g[4] > 0.6 then h.put(0, 1.45, L * 0.9, 0.16, h.nation, {z = 14, deco = 2}) end       -- a roof of cloth
  h.wheel(-L * 0.3, 0.3 + 0.1 * h.g[3], U.mul(h.wood, 0.6), U.mul(h.wood, 1.2)) h.wheel(L * 0.3, 0.3 + 0.1 * h.g[3], U.mul(h.wood, 0.6), U.mul(h.wood, 1.2))
end
function DR.bike(h)
  local r0, d = 0.3 + 0.08 * h.g[2], 0.5 + 0.2 * h.g[1]
  h.wheel(-d, r0) h.wheel(d, r0)
  h.beam(-d, r0, -0.1, 0.75, 0.07, h.body) h.beam(-0.1, 0.75, d * 0.75, 0.8, 0.07, h.body) h.beam(d, r0, d * 0.7, 0.98, 0.07, h.body)
  h.beam(-0.15, 0.3, d * 0.75, 0.75, 0.06, h.body, {deco = 2}) h.put(-0.15, 0.78, 0.3, 0.09, h.dark, {deco = 1}) h.put(d * 0.68, 0.97, 0.22, 0.07, h.dark, {deco = 1})
end
function DR.car(h)
  local L, H = 1.9 + 0.7 * h.g[1], 0.38 + 0.2 * h.g[2]
  local sleek = h.g[3]
  h.put(0, 0.24, L, H, h.body) h.put(0, 0.24, L + 0.1, 0.12, U.mul(h.metal, 0.7), {deco = 1, z = 13})
  h.put(0, 0.24 + H * 0.55, L, 0.07, U.mix(h.body, {1, 1, 1}, 0.6), {deco = 2, z = 13})
  if sleek < 0.7 then                            -- closed cabin, otherwise an open sports car
    local w = L * (0.56 - 0.12 * sleek)
    h.put(-0.12, 0.24 + H, w, 0.44, {0.62, 0.84, 0.94}, {z = 11, a = 0.75}) h.put(-0.12, 0.66 + H, w + 0.08, 0.1, U.mul(h.body, 0.85), {z = 13})
    h.put(-0.12, 0.24 + H, 0.08, 0.44, h.body, {z = 13, deco = 2}) h.beam(-0.12 + w / 2, 0.68 + H, w / 2 + 0.12, 0.24 + H, 0.09, U.mul(h.body, 0.9), {z = 13})
  else h.beam(0.3, 0.24 + H, 0.12, 0.62 + H, 0.06, {0.7, 0.88, 0.95}, {z = 13}) end
  h.put(L / 2 - 0.05, 0.3 + H * 0.3, 0.12, 0.15, {1, 0.92, 0.55}, {z = 14}) h.put(-L / 2 + 0.04, 0.3 + H * 0.3, 0.09, 0.14, {0.9, 0.15, 0.12}, {z = 14, deco = 2})
  if h.g[4] > 0.6 then h.put(-L / 2 + 0.1, 0.34 + H, 0.42, 0.07, h.dark, {deco = 2}) h.put(-L / 2 + 0.16, 0.24 + H, 0.07, 0.12, h.dark, {deco = 2}) end
  h.wheel(-L * 0.3, 0.27 + 0.05 * h.g[2]) h.wheel(L * 0.31, 0.27 + 0.05 * h.g[2])
end
function DR.tank(h)
  local L = 2.1 + 0.6 * h.g[1]
  local c = U.mul(U.mix(h.metal, h.nation, 0.35), 0.75)
  h.put(0, 0, L, 0.42, h.dark) h.put(0, 0.42, L * 0.94, 0.4 + 0.12 * h.g[2], c) h.beam(L * 0.47, 0.46, L * 0.36, 0.86, 0.1, U.mul(c, 0.85), {deco = 2})
  h.put(-0.1, 0.84 + 0.1 * h.g[2], L * 0.46, 0.36, U.mul(c, 1.12)) h.beam(0.25, 1.05 + 0.1 * h.g[2], 1.35 + 0.5 * h.g[3], 1.18 + 0.1 * h.g[2], 0.14, U.mul(c, 0.7))
  for i = -1, 1 do h.put(i * L * 0.3, 0.05, 0.32, 0.32, h.metal, {roll = 0.2, z = 13, deco = i == 0 and 2 or 1}) end
  h.put(-L * 0.3, 1.0, 0.05, 0.75, h.metal, {deco = 2, z = 11}) h.put(-L * 0.3 - 0.2, 1.5, 0.38, 0.24, h.nation, {deco = 1, z = 11})
end
function DR.balloon(h)
  local R = 1.15 + 0.35 * h.g[2]
  local cy = 2.6 + R
  h.put(0, 0, 0.85, 0.6, U.mul(h.wood, 0.9)) h.put(0, 0.56, 0.95, 0.09, U.mul(h.wood, 0.65), {z = 13, deco = 1})
  h.beam(-0.38, 0.6, -R * 0.5, cy - R * 0.75, 0.04, h.dark, {z = 7}) h.beam(0.38, 0.6, R * 0.5, cy - R * 0.75, 0.04, h.dark, {z = 7})
  h.put(0, 1.75, 0.2, 0.34, {1, 0.6, 0.15}, {burn = true, z = 8})
  for i = 0, 4 do                                -- a round envelope in stripes
    local y = -0.8 + i * 0.4
    local w = sqrt(max(0.05, 1 - y * y * 0.92)) * 2 * R * (y < -0.5 and 0.8 or 1)
    h.put(0, cy + (y - 0.2) * R, w, 0.4 * R, i % 2 == 0 and h.nation or U.mix(h.cloth, {1, 1, 1}, 0.25), {z = 8})
  end
  if h.g[4] > 0.5 then h.put(0, cy - 0.28, 0.56, 0.56, {0.62, 0.25, 0.95}, {r = 45, z = 9, deco = 1}) end
end
function DR.plane(h)
  local L = 2.3 + 0.8 * h.g[1]
  local H = 0.36 + 0.18 * h.g[2]
  h.put(0, 0.35, L * 0.8, H, h.body) h.beam(-L * 0.36, 0.42 + H * 0.4, -L * 0.62, 0.62 + H * 0.5, H * 0.55, h.body, {z = 11})
  h.put(L * 0.43, 0.38, 0.24, H * 0.8, h.metal, {z = 13}) h.beam(-L * 0.52, 0.5 + H * 0.5, -L * 0.64, 1.15 + H * 0.4, 0.2, h.nation, {deco = 0})
  h.put(0.05, 0.42, 0.95 + 0.5 * h.g[3], 0.12, U.mix(h.cloth, h.nation, 0.5), {r = 4, z = 14})
  if h.g[4] > 0.5 then                           -- a second wing
    h.put(0.12, 1.25 + H, 1.05 + 0.5 * h.g[3], 0.12, U.mix(h.cloth, h.nation, 0.5), {r = 4, z = 14})
    h.put(-0.2, 0.5, 0.05, 0.85 + H, h.wood, {z = 13, deco = 2}) h.put(0.42, 0.5, 0.05, 0.85 + H, h.wood, {z = 13, deco = 2})
  end
  h.put(0.3, 0.35 + H, 0.34, 0.24, {0.65, 0.87, 0.95}, {z = 11, a = 0.8, deco = 1})
  h.put(L * 0.43 + 0.16, 0.38 + H * 0.4 - 0.5, 0.07, 1.0, U.mul(h.wood, 0.8), {prop = true, z = 14})
  h.wheel(0.35, 0.17) h.put(-L * 0.4, 0.18, 0.06, 0.2, h.dark, {deco = 2})
end
function VH.make(n)
  local r = n.ride
  local h = kit(n, r)
  DR[r.kind](h)
  r.parts = h.parts
  for _, p in ipairs(r.parts) do p.x, p.y, p.rot = r.x, W.groundAt(r.x) + p.v, p.r P.put(p) end
  r.key = nil
end
function VH.move(n, dt)
  local r = n.ride
  if not r then return end
  if not W.fancy then return end
  if not r.parts then VH.make(n) end
  if n.drive then r.x = n.x end
  local y = n.drive and (n.y - n.foot + 0.02) or W.groundAt(r.x)
  local d = n.drive and n.dir or r.d or 1
  if n.drive then r.d = d end
  local moved = r.x - (r.lx or r.x)
  r.lx = r.x
  r.roll = (r.roll or 0) - moved * 57.3
  local flying = n.fly
  local fresh = false
  for _, p in ipairs(r.parts) do if p.e and not p.set then fresh = true end end
  local key = floor(r.x * 50) * 100003 + floor(y * 50) + d
  if key == r.key and not flying and not fresh then return end
  r.key = key
  local tilt = flying and r.kind == "plane" and U.clamp((n.climb or 0) * 4, -18, 18) or 0
  local ct, st = math.cos(tilt / 57.3), sin(tilt / 57.3)
  r.t = (r.t or 0) + dt
  for _, p in ipairs(r.parts) do
    if p.e then
      local u, v = p.u * ct - p.v * st, p.u * st + p.v * ct
      A.setPos(p.e, r.x + d * u, y + v)
      if p.roll then A.e(p.e, "rot", r.roll / p.roll + p.r) else A.e(p.e, "rot", d * (p.r + tilt)) end
      if p.prop then P.size(p.e, p.w, p.h * (flying and abs(sin(r.t * 31)) or 1)) end
      if p.burn then P.size(p.e, p.w, p.h * (flying and 0.8 + 0.4 * sin(r.t * 17) or 0.2)) end
      p.set = true
    end
  end
  if n.drive and (r.kind == "car" or r.kind == "tank") and rnd() < 0.08 then FX.add(r.x - d * 1.1, y + 0.3, 0.15, 0.15, {0.7, 0.7, 0.7}, -d * 0.6, 0.4, 1, {a = 0.5, grow = 0.2, z = -3}) end
end

---- robots carry material for their town
local RB = {list = {}}
function RB.of(s) local c = 0 for _, r in ipairs(RB.list) do if r.s == s then c = c + 1 end end return c end
function RB.build(s)
  local m = K.local_(s, "metal")
  s.stock.metal = s.stock.metal - 3
  K.use(s, "metal", 3, m)
  local r = {s = s, x = s.x, d = 1, load = 0, name = "R" .. rnd(2, 99), g = {rnd(), rnd(), rnd()}, m = m}
  RB.list[#RB.list + 1] = r
  W.tell(s.name .. " built a robot: " .. r.name .. ".", true)
end
function RB.make(r)
  local c, n = K.color("metal", r.m), W.colorOf(r.s)
  local w, h = 0.44 + 0.2 * r.g[1], 0.5 + 0.2 * r.g[2]
  r.parts = {}
  local function put(u, v, pw, ph, col, o)
    local p = {u = u, v = v, w = pw, h = ph, c = col, x = r.x, y = W.groundAt(r.x) + v, z = 9}
    if o then for a, b in pairs(o) do p[a] = b end end
    if p.deco and CFG.DETAIL < p.deco then return end
    r.parts[#r.parts + 1] = p
    P.put(p)
  end
  put(-w * 0.28, 0.2, 0.15, 0.4, U.mul(c, 0.6), {leg = 1}) put(w * 0.28, 0.2, 0.15, 0.4, U.mul(c, 0.6), {leg = -1})
  put(0, 0.4 + h / 2, w, h, c) put(0, 0.45 + h / 2, w * 0.5, h * 0.35, n, {z = 10, deco = 2})
  put(0, 0.62 + h, 0.36, 0.32, U.mul(c, 1.15)) put(0.07, 0.65 + h, 0.2, 0.08, r.g[3] < 0.5 and {0.3, 0.95, 1} or {1, 0.4, 0.3}, {z = 10})
  put(0, 0.88 + h, 0.05, 0.2, U.mul(c, 0.6), {deco = 1}) put(0, 1.0 + h, 0.1, 0.1, {1, 0.3, 0.25}, {deco = 1, z = 10})
  put(0.05, 0.5 + h * 0.4, 0.42, 0.36, {0.6, 0.42, 0.25}, {z = 11, box = true})
end
function RB.step(dt)                             -- the work, in simulated time
  for i = #RB.list, 1, -1 do
    local r = RB.list[i]
    local s = r.s
    if s.pop <= 0 or not W.fancy then
      r.idle = (r.idle or 0) + dt
      if r.idle > 200 then for _, p in ipairs(r.parts or {}) do P.drop(p) end remove(RB.list, i) end
    else
      r.idle = 0
      local goal
      if r.load == 0 then
        local nd = r.nd and W.node(r.nd)
        if not nd or nd.amt < 1 or nd.loose then
          local best, bv
          for _, q in ipairs(W.nodes) do
            if not q.loose and q.amt >= 4 then
              local v = -abs(q.x - s.x) * 0.15 - (s.stock[q.kind] or 0)
              if not bv or v > bv then best, bv = q, v end
            end
          end
          nd, r.nd = best, best and best.id
        end
        if nd then
          goal = nd.x
          if abs(r.x - nd.x) < 0.5 then
            r.w = (r.w or 0) + dt
            if r.w > 4 then
              r.w = 0
              r.load = min(4, floor(nd.amt))
              nd.amt = nd.amt - r.load
              r.kind, r.var = nd.kind, nd.var
            end
          end
        end
      else
        goal = s.x + 1
        if abs(r.x - goal) < 0.6 then
          s.stock[r.kind] = min(60, s.stock[r.kind] + r.load)
          K.add(s, r.kind, r.var, r.load)
          r.load, r.nd = 0, nil
          S.ready(s)
        end
      end
      if goal and abs(goal - r.x) > 0.05 then
        r.d = U.sign(goal - r.x)
        r.x = r.x + r.d * min(abs(goal - r.x), 1.9 * dt)
      end
    end
  end
end
function RB.draw()
  for _, r in ipairs(RB.list) do
    if W.fancy then
      if not r.parts then RB.make(r) end
      local y = W.groundAt(r.x)
      local walk = abs(r.x - (r.lx or r.x)) > 0.001
      r.lx = r.x
      for _, p in ipairs(r.parts) do
        if p.e then
          local up = p.leg and walk and 0.08 * max(0, sin(A.now * 12) * p.leg) or 0
          A.setPos(p.e, r.x + r.d * p.u, y + p.v + up)
          if p.box then
            local on = r.load > 0
            if on ~= p.on then p.on = on A.color(p.e, on and K.color(r.kind, r.var) or p.c, on and 1 or 0) end
          end
        end
      end
    end
  end
end
---------------------------------------------------------------- styles, towers and the modern city
for k, v in pairs({skyscraper = "skyscraper", arch = "triumphal arch", aqueduct = "aqueduct", landmark = "landmark", library = "library",
  hospital = "hospital", greenhouse = "greenhouse", powerplant = "power plant", observatory = "observatory", launchpad = "rocket pad",
  machine = "machine"}) do BUILD[k] = v end
for k, v in pairs({skyscraper = 4.4, arch = 3.6, aqueduct = 5.6, landmark = 6, library = 3.8, hospital = 4, greenhouse = 3.6, powerplant = 4.6,
  observatory = 3.2, launchpad = 3.4, machine = 1.7}) do WIDTH[k] = v end
for k, v in pairs({skyscraper = 12, arch = 8, aqueduct = 9, landmark = 16, library = 9, hospital = 9, greenhouse = 5, powerplant = 10,
  observatory = 7, launchpad = 14, machine = 4}) do COST[k] = v end
D.BACK = {skyscraper = true, landmark = true, aqueduct = true, powerplant = true, observatory = true, factory = true, windmill = true, castle = true, launchpad = true}
ROLE.concrete = {mats = {"stone", "brick"}, tone = 1.05}
ROLE.steel    = {mats = {"metal", "stone"}, tone = 0.85}
ROLE.pane     = {mats = {"stone"}, fix = {0.48, 0.70, 0.86}, tint = 0.08}
ROLE.garden   = {mats = {"fiber", "wood"}, fix = {0.32, 0.56, 0.26}}
ROLE.water    = {mats = {"stone"}, fix = {0.36, 0.66, 0.92}}
ROLE.white    = {mats = {"stone"}, fix = {0.93, 0.93, 0.92}}
ROLE.lampred  = {mats = {"stone"}, fix = {0.95, 0.2, 0.18}}

---- a town's building style: starts with the land, changes when an architect has an idea
ST.BASE = {
  oak    = {win = "cross", facade = "plain", dormer = true, crown = "deco"},
  maple  = {win = "arched", facade = "bands", arcade = true, crown = "terrace"},
  pine   = {win = "shutter", facade = "plain", dormer = true, crown = "slant"},
  cherry = {win = "lattice", facade = "plain", balcony = true, crown = "pagoda"},
  ebony  = {win = "arched", facade = "pilaster", crown = "gothic"},
  birch  = {win = "shutter", facade = "checker", balcony = true, crown = "dome"},
}
ST.WIN = {"cross", "arched", "shutter", "lattice", "round", "ribbon"}
ST.FACADE = {"plain", "bands", "checker", "pilaster"}
ST.CROWN = {"deco", "terrace", "slant", "pagoda", "gothic", "dome", "pyramid", "garden"}
ST.ROOF = {"gable", "steep", "hip", "pagoda", "gothic", "barn", "flat", "dome"}
ST.PAINT = {{0.93, 0.90, 0.82}, {0.88, 0.62, 0.45}, {0.62, 0.75, 0.85}, {0.92, 0.80, 0.52}, {0.70, 0.80, 0.62}, {0.88, 0.66, 0.68}, {0.72, 0.64, 0.80}, {0.95, 0.95, 0.95}}
ST.WORDS = {cross = "cross windows", arched = "arched windows", shutter = "windows with shutters", lattice = "lattice windows", round = "diamond windows", ribbon = "ribbon windows",
  bands = "striped walls", checker = "checkered walls", pilaster = "tall pillars", plain = "clean walls"}
function ST.of(s)
  if not s.style then
    local b = ST.BASE[K.local_(s, "wood")] or ST.BASE.oak
    s.style = {v = 1, score = 0}
    for k, v in pairs(b) do s.style[k] = v end
  end
  return s.style
end
function ST.invent(s)                            -- a new style: some things change, the taste of the town decides
  local o, n = ST.of(s), {}
  for k, v in pairs(o) do n[k] = v end
  local new = {}
  local function try_(p, f) if rnd() < p then f() end end
  try_(0.6, function() n.win = U.pick(ST.WIN) new[#new + 1] = ST.WORDS[n.win] end)
  try_(0.5, function() n.facade = U.pick(ST.FACADE) new[#new + 1] = ST.WORDS[n.facade] end)
  try_(0.45, function() n.roof = U.pick(ST.ROOF) new[#new + 1] = n.roof .. " roofs" end)
  try_(0.5, function() n.crown = U.pick(ST.CROWN) end)
  try_(0.35, function() n.balcony = not n.balcony if n.balcony then new[#new + 1] = "balconies" end end)
  if s.know.arch then try_(0.4, function() n.arcade = not n.arcade if n.arcade then new[#new + 1] = "arcades" end end) end
  try_(0.3, function() n.dormer = not n.dormer end)
  if s.know.paint then try_(0.6, function() n.paint = U.pick(ST.PAINT) new[#new + 1] = "painted walls" end) end
  n.score = rnd() + 0.12 * #new
  if #new == 0 or n.score < o.score * 0.8 then return end
  n.v, n.name = o.v + 1, T.word()
  s.style = n
  return n, new
end

---- more abilities for the builder
function D.extend(k)
  local L = k.look
  local win = L.win or "cross"
  function k.arc(xm, y, r, t, role, n, o)        -- a round arch from wedge-shaped stones
    n = k.detail == 1 and 4 or n or 6
    for i = 0, n - 1 do
      local p, q = math.pi * i / n, math.pi * (i + 1) / n
      local b = k.beam(xm + r * math.cos(p), y + r * sin(p), xm + r * math.cos(q), y + r * sin(q), t, role, o)
      b.tone = i % 2 == 0 and 1.04 or 0.92
      b.w = b.w * 1.12
    end
  end
  function k.window(x, y, w, h)
    if win == "round" and h < 1 then
      k.put(x, y, w, h, "base", {z = 1, tone = 1.1})
      local q = min(w, h) * 0.66
      k.put(x + w / 2 - q / 2, y + h / 2 - q / 2, q, q, "glass", {rot = 45, glow = true, z = 2})
    elseif win == "shutter" then
      k.put(x + w * 0.2, y, w * 0.6, h, "glass", {glow = true, z = 1})
      k.put(x, y, w * 0.2, h, "door", {tone = 0.9, tint = 0.55, z = 2}) k.put(x + w * 0.8, y, w * 0.2, h, "door", {tone = 0.9, tint = 0.55, z = 2})
    else
      k.put(x, y, w, h, "glass", {glow = true, z = 1})
      if win == "cross" or win == "lattice" then k.put(x + w / 2 - 0.03, y, 0.06, h, "beam", {deco = 2, z = 2}) end
      if win == "lattice" then k.put(x, y + h * 0.5 - 0.03, w, 0.06, "beam", {deco = 2, z = 2}) end
      if win == "arched" then
        k.put(x + w * 0.16, y + h, w * 0.68, w * 0.24, "glass", {glow = true, z = 1, deco = 1})
        k.beam(x - 0.03, y + h, x + w * 0.3, y + h + w * 0.32, 0.09, "stone", {deco = 2, z = 2, tone = 1.1})
        k.beam(x + w * 0.7, y + h + w * 0.32, x + w + 0.03, y + h, 0.09, "stone", {deco = 2, z = 2, tone = 1.1})
      end
    end
    if L.flowers then k.put(x - 0.04, y - 0.07, w + 0.08, 0.14, "goods", {deco = 2, z = 3, tone = 1.05}) end
  end
  function k.balcony(x, y, w)
    k.put(x, y, w, 0.1, "beam", {deco = 1, z = 5}) k.put(x, y + 0.42, w, 0.07, "beam", {deco = 2, z = 5})
    for i = 0, 2 do k.put(x + 0.02 + i * (w - 0.1) / 2, y + 0.1, 0.06, 0.32, "beam", {deco = 2, z = 5}) end
  end
  function k.arcade(x, y, w, h, n)               -- columns with arches in front of the ground floor
    local step = w / n
    for i = 0, n do k.put(x + i * step - 0.09, y, 0.18, h - step * 0.42, "stone", {z = 5, tone = 1.08, deco = 1}) end
    for i = 0, n - 1 do k.arc(x + (i + 0.5) * step, y + h - step * 0.45, step * 0.42, 0.13, "stone", 4, {z = 5, deco = 2}) end
    k.put(x - 0.12, y + h, w + 0.24, 0.12, "stone", {z = 5, deco = 1})
  end
  function k.dormer(x, y)
    k.put(x - 0.3, y, 0.6, 0.55, L.gable or "plank", {z = 4, deco = 2}) k.put(x - 0.16, y + 0.1, 0.32, 0.34, "glass", {glow = true, z = 5, deco = 2})
    k.beam(x - 0.42, y + 0.5, x, y + 0.82, 0.12, L.cover, {z = 5, deco = 2}) k.beam(x, y + 0.82, x + 0.42, y + 0.5, 0.12, L.cover, {z = 5, deco = 2, tone = 0.9})
  end
  function k.antenna(x, y, h)
    k.put(x - 0.04, y, 0.08, h, "steel", {deco = 1}) k.put(x - 0.07, y + h, 0.14, 0.14, "lampred", {anim = "blink", deco = 1, z = 3})
  end
  function k.tree(x, y, s)
    k.put(x - 0.05 * s, y, 0.1 * s, 0.4 * s, "beam", {deco = 2, z = 3}) k.put(x - 0.3 * s, y + 0.35 * s, 0.6 * s, 0.5 * s, "garden", {deco = 1, z = 3, tone = 1})
  end
end
-- colors of a wall piece: the pattern of the style
function D.pattern(L, course, i)
  local f = L.facade
  if f == "bands" then return course % 2 == 0 and 0.80 or 1.07 end
  if f == "checker" then return (course + i) % 2 == 0 and 0.86 or 1.08 end
  return course % 2 == 0 and 0.94 or 1.03
end

---- skyscrapers: a lobby, floors with setbacks, and a crown in the style of the land
function D.skyscraper(k, L, w)
  local wall = ({pine = "steel", birch = "concrete", cherry = "plank", oak = "wallS", maple = "concrete", ebony = "stone"})[L.wood] or "concrete"
  local glassy = wall == "steel"
  local n = L.floors
  local crown = L.crown or "deco"
  local tiers = n >= 12 and 3 or n >= 8 and 2 or 1
  if crown == "terrace" then tiers = max(2, min(5, floor(n / 3))) elseif crown == "slant" then tiers = 1 end
  k.put(0, 0, w, 0.18, "base")
  local a, W0 = 0.2, w - 0.4
  local doorX = W0 / 2 - 0.55
  k.wall(a, 0.18, W0, 1.7, {{x = doorX, y = 0, w = 1.1, h = 1.35, kind = "gate"}, {x = 0.3, y = 0.3, w = 0.8, h = 1.0, kind = "shop"}, {x = W0 - 1.1, y = 0.3, w = 0.8, h = 1.0, kind = "shop"}}, wall, 1.7)
  k.put(a + doorX, 0.18, 1.1, 1.35, "glass", {glow = true, z = 1}) k.put(a + 0.3, 0.48, 0.8, 1.0, "glass", {glow = true, z = 1}) k.put(a + W0 - 1.1, 0.48, 0.8, 1.0, "glass", {glow = true, z = 1})
  k.put(a + doorX - 0.25, 1.6, 1.6, 0.14, "cloth", {z = 4, deco = 1})
  local y, f = 1.88, 0
  local per, panes = n / tiers, k.detail >= 3 and 3 or k.detail == 2 and 2 or 1
  local top, fw = y, W0
  for t = 1, tiers do
    fw = W0 * (1 - (t - 1) * (crown == "terrace" and 0.17 or 0.2))
    local x0 = w / 2 - fw / 2
    local count = floor(per * t + 0.5) - floor(per * (t - 1) + 0.5)
    local y0 = y
    for i = 1, count do
      f = f + 1
      local band = glassy and 0.16 or 0.36
      k.put(x0, y, fw, band, wall, {tone = L.facade == "bands" and (f % 2 == 0 and 0.82 or 1.05) or 0.96 + 0.05 * (f % 2), wall = true})
      for q = 0, panes - 1 do k.put(x0 + 0.05 + q * (fw - 0.1) / panes, y + band, (fw - 0.1) / panes - (panes > 1 and 0.05 or 0), 0.98 - band, "pane", {glow = true, tone = 1}) end
      if crown == "pagoda" and i % 3 == 0 then
        k.beam(x0 - 0.4, y + 1.12, x0 + 0.1, y + 0.96, 0.12, "tile", {z = 3, deco = 1}) k.beam(x0 + fw - 0.1, y + 0.96, x0 + fw + 0.4, y + 1.12, 0.12, "tile", {z = 3, deco = 1})
        k.put(x0 - 0.05, y + 0.92, fw + 0.1, 0.1, "tile", {z = 3, deco = 1})
      end
      y = y + 0.98
    end
    local np = glassy and 0 or L.facade == "pilaster" and 5 or crown == "gothic" and 4 or 3
    for q = 0, np - 1 do k.put(x0 + q * (fw - 0.14) / (np - 1), y0, 0.14, y - y0, wall, {z = 2, tone = 1.1, deco = 1}) end
    k.put(x0 - 0.08, y, fw + 0.16, 0.16, glassy and "steel" or "stone", {z = 3, tone = 0.9})
    y = y + 0.16
    if (crown == "terrace" or crown == "garden") and t < tiers then k.tree(x0 + 0.2, y, 0.8) k.tree(x0 + fw - 0.2, y, 0.8) end
    top = y
  end
  local m = w / 2
  if n >= 8 then k.put(w - a - 0.02, 1.9, 0.26, 0.5, "glass", {anim = "lift", y1 = top - 0.7, glow = true, deco = 2, z = 4}) end
  local h2 = fw / 2
  if crown == "gothic" then
    k.beam(m - h2 * 0.8, top, m, top + 2.4, 0.2, "sheet", {z = 3}) k.beam(m, top + 2.4, m + h2 * 0.8, top, 0.2, "sheet", {z = 3, tone = 0.9}) k.gable(m, top, h2 * 0.75, 2.2, wall, 3)
    for _, x in ipairs({m - h2, m + h2 - 0.2}) do k.put(x, top, 0.2, 0.9, wall, {deco = 1}) k.put(x + 0.03, top + 0.85, 0.14, 0.14, "metal", {rot = 45, deco = 1}) end
    k.antenna(m, top + 2.4, 0.9)
  elseif crown == "pagoda" then
    k.put(m - h2 * 0.55, top, h2 * 1.1, 0.6, "plank") k.roof(m - h2 * 0.75, m + h2 * 0.75, top + 0.6, "pagoda", 1.5, "tile") k.antenna(m, top + 2.2, 0.7)
  elseif crown == "dome" then k.roof(m - h2 * 0.8, m + h2 * 0.8, top, "dome", 1.3, "sheet") k.antenna(m, top + 1.7, 0.6)
  elseif crown == "slant" then
    k.beam(m - h2, top + 0.05, m + h2, top + 1.5, 0.2, "steel", {z = 3})
    for i = 0, 2 do local x = m - h2 + 0.3 + i * fw / 3 k.put(x, top, fw / 3 - 0.05, 0.35 + i * 0.42, "pane", {glow = true}) end
    k.antenna(m + h2 - 0.15, top + 1.5, 1.2)
  elseif crown == "terrace" or crown == "garden" then
    k.put(m - h2 * 0.6, top, h2 * 1.2, 0.8, "stone") k.put(m - h2 * 0.7, top + 0.8, h2 * 1.4, 0.13, "coin", {deco = 1}) k.tree(m - h2 * 0.8, top, 0.9) k.tree(m + h2 * 0.8, top, 0.9) k.flagpole(m, top + 0.93, 1.3)
  elseif crown == "pyramid" then
    for i = 0, 2 do k.put(m - h2 * (0.85 - i * 0.27), top + i * 0.5, h2 * 2 * (0.85 - i * 0.27), 0.5, i % 2 == 0 and "coin" or "pane", {glow = i == 1 or nil}) end
    k.antenna(m, top + 1.5, 0.8)
  else                                           -- deco: steps and a needle
    for i = 0, 2 do k.put(m - h2 * (0.7 - i * 0.2), top + i * 0.42, h2 * 2 * (0.7 - i * 0.2), 0.42, i % 2 == 0 and wall or "metal", {tone = 1.05}) end
    k.put(m - 0.12, top + 1.26, 0.24, 0.8, "metal", {deco = 1}) k.antenna(m, top + 2.0, 1.1)
  end
end

---- arches and water
function D.arch(k, L, w)
  k.put(0, 0, w, 0.18, "base")
  local r = 0.8
  for _, x in ipairs({0.2, w - 1.1}) do
    k.wall(x, 0.18, 0.9, 1.75, {}, "stone", 0.6) k.put(x - 0.07, 1.6, 1.04, 0.13, "stone", {deco = 1, z = 2, tone = 0.88})
    k.put(x + 0.25, 0.5, 0.4, 0.9, "cloth", {deco = 1, z = 2})
  end
  k.put(0.2, 1.93, 0.62, 0.95, "stone", {tone = 0.98}) k.put(w - 0.82, 1.93, 0.62, 0.95, "stone", {tone = 0.98})
  k.arc(w / 2, 1.88, r + 0.12, 0.26, "stone", 7, {z = 2})
  k.put(0.1, 2.88, w - 0.2, 0.17, "stone", {z = 3, tone = 0.88}) k.put(0.25, 3.05, w - 0.5, 0.6, "stone", {tone = 1.05}) k.put(0.1, 3.65, w - 0.2, 0.13, "stone", {tone = 0.88})
  for i = 0, 3 do k.put(0.55 + i * 0.68, 3.2, 0.34, 0.28, "coin", {deco = 2, z = 2}) end
  k.put(w / 2 - 0.45, 3.78, 0.9, 0.3, "metal", {deco = 1}) k.put(w / 2 - 0.3, 4.08, 0.24, 0.5, "metal", {deco = 1}) k.put(w / 2 + 0.05, 4.08, 0.3, 0.36, "metal", {deco = 2}) k.flagpole(w / 2 - 0.04, 4.08, 1.1)
end
function D.aqueduct(k, L, w)
  local n = 3
  local s = w / n
  for i = 0, n do k.put(max(0, min(w - 0.4, i * s - 0.2)), 0, 0.4, 2.6, "stone", {tone = i % 2 == 0 and 0.94 or 1.03}) end
  for i = 0, n - 1 do k.arc((i + 0.5) * s, 2.35, s / 2 - 0.12, 0.24, "stone", 6, {z = 2}) end
  k.put(-0.1, 3.18, w + 0.2, 0.3, "stone", {tone = 0.9, z = 3}) k.put(0, 3.48, w, 0.14, "water", {anim = "wave2"}) k.put(-0.1, 3.48, 0.14, 0.24, "stone", {deco = 1, z = 3}) k.put(w - 0.04, 3.48, 0.14, 0.24, "stone", {deco = 1, z = 3})
end

---- one great landmark for every land
local LM = {}
D.LMNAME = {oak = "Great Tree Hall", maple = "Golden Ziggurat", pine = "Long Hall", cherry = "Blossom Temple", ebony = "Cathedral", birch = "White Rotunda"}
function LM.oak(k, L, w)
  local m = w / 2
  k.beam(m - 1.6, 0, m - 0.7, 0.9, 0.4, "beam", {tone = 1.1}) k.beam(m + 0.7, 0.9, m + 1.6, 0, 0.4, "beam", {tone = 1.1})
  for i = 0, 3 do k.put(m - 0.95 + i * 0.06, i * 1.05, 1.9 - i * 0.12, 1.05, "beam", {tone = 1.05 + 0.1 * (i % 2)}) end
  k.put(m - 0.35, 0, 0.7, 1.3, "door", {z = 2}) k.arc(m, 1.28, 0.36, 0.1, "plank", 4, {z = 3, deco = 1}) k.window(m - 0.7, 2.0, 0.42, 0.5) k.window(m + 0.25, 2.7, 0.42, 0.5)
  k.beam(m - 0.6, 3.6, m - 2.2, 4.6, 0.3, "beam", {tone = 1.05}) k.beam(m + 0.6, 3.6, m + 2.2, 4.6, 0.3, "beam", {tone = 1.05})
  k.put(m - 2.9, 4.5, 1.7, 0.12, "plank") k.put(m - 2.7, 4.62, 1.2, 0.9, "plank", {tone = 1.1}) k.window(m - 2.3, 4.85, 0.4, 0.4) k.beam(m - 2.95, 5.5, m - 2.1, 6.0, 0.16, "thatch", {z = 5}) k.beam(m - 2.1, 6.0, m - 1.25, 5.5, 0.16, "thatch", {z = 5})
  for i, q in ipairs({{-1.2, 4.3, 3.6, 0.9}, {-0.4, 5.1, 3.2, 0.9}, {-1.0, 5.9, 2.8, 0.8}, {-0.3, 6.6, 1.7, 0.6}, {1.3, 4.7, 1.6, 0.8}}) do k.put(m + q[1], q[2], q[3], q[4], "garden", {tone = 0.86 + 0.08 * i, z = 3}) end
  for i = 0, 2 do k.put(m - 0.9 + i * 1.1, 4.0 - 0.2 * (i % 2), 0.2, 0.26, "glass", {lamp = true, deco = 2, z = 5}) end
end
function LM.maple(k, L, w)
  for i = 0, 4 do
    local hw = w / 2 - i * 0.58
    k.put(w / 2 - hw, i * 0.95, hw * 2, 0.95, "stone", {tone = i % 2 == 0 and 0.94 or 1.05}) k.put(w / 2 - hw - 0.05, i * 0.95 + 0.83, hw * 2 + 0.1, 0.12, "coin", {deco = 2, z = 2, tone = 0.9})
    if i < 3 then k.tree(w / 2 - hw + 0.28, (i + 1) * 0.95, 0.75) k.tree(w / 2 + hw - 0.28, (i + 1) * 0.95, 0.75) end
  end
  for i = 0, 5 do k.put(w / 2 - 0.45 + i * 0.03, i * 0.63, 0.9 - i * 0.06, 0.63, "base", {z = 3, tone = 1.1 + 0.08 * (i % 2)}) end
  k.put(w / 2 - 0.5, 4.75, 1.0, 0.9, "wallS") k.put(w / 2 - 0.2, 4.75, 0.4, 0.65, "door", {z = 2}) k.put(w / 2 - 0.65, 5.65, 1.3, 0.16, "coin", {z = 2}) k.put(w / 2 - 0.3, 5.9, 0.6, 0.6, "coin", {anim = "bob", turn = 16, z = 3})
end
function LM.pine(k, L, w)
  k.put(0, 0, w, 0.2, "base") k.wall(0.4, 0.2, w - 0.8, 1.2, {{x = (w - 0.8) / 2 - 0.5, y = 0, w = 1.0, h = 1.2, kind = "door"}}, "plank", 0.4)
  for i = 0, 5 do local x = 0.65 + i * 0.85 if abs(x - w / 2) > 0.7 then k.put(x - 0.17, 0.65, 0.34, 0.34, i % 2 == 0 and "cloth" or "metal", {rot = 45, deco = 1, z = 3}) end end
  local top = 4.6
  k.gable(w / 2, 1.4, w / 2 - 0.2, top - 1.4, "plank", 5) k.beam(-0.35, 1.0, w / 2 + 0.12, top + 0.1, 0.3, "shingle", {z = 4}) k.beam(w / 2 - 0.12, top + 0.1, w + 0.35, 1.0, 0.3, "shingle", {z = 4, tone = 0.68})
  k.beam(w / 2, top - 0.1, w / 2 - 0.6, top + 0.75, 0.16, "beam", {z = 5, tone = 1.2}) k.beam(w / 2, top - 0.1, w / 2 + 0.6, top + 0.75, 0.16, "beam", {z = 5, tone = 1.2})
  k.put(w / 2 - 0.35, 2.3, 0.7, 0.7, "glass", {rot = 45, glow = true, z = 3}) k.put(w / 2 - 0.12, 2.53, 0.24, 0.24, "coin", {rot = 45, z = 4, deco = 1})
  k.smoke = {{w / 2, top + 0.4}}
  for i = -1, 1, 2 do k.put(w / 2 + i * 0.95 - 0.05, 0.2, 0.1, 1.5, "beam", {z = 5, deco = 1}) k.put(w / 2 + i * 0.95 - 0.1, 1.7, 0.2, 0.3, "fire", {anim = "flame", phase = i, z = 5, deco = 1}) end
end
function LM.cherry(k, L, w)
  k.put(0.6, 0, w - 1.2, 0.35, "base") k.put(0.9, 0.35, w - 1.8, 0.2, "stone")
  local y, hw = 0.55, 1.45
  for i = 0, 4 do
    local h = i == 0 and 1.15 or 0.62
    k.put(w / 2 - hw, y, hw * 2, h, "plank", {tone = 1.0 + 0.05 * (i % 2)})
    if i == 0 then k.put(w / 2 - 0.35, y, 0.7, 1.0, "door", {z = 2}) else k.put(w / 2 - 0.2, y + 0.14, 0.4, 0.34, "glass", {glow = true, z = 2}) end
    y = y + h
    k.put(w / 2 - hw - 0.3, y, hw * 2 + 0.6, 0.15, "tile", {z = 3}) k.beam(w / 2 - hw - 0.62, y + 0.24, w / 2 - hw - 0.2, y + 0.06, 0.13, "tile", {z = 3}) k.beam(w / 2 + hw + 0.2, y + 0.06, w / 2 + hw + 0.62, y + 0.24, 0.13, "tile", {z = 3})
    y = y + 0.15
    hw = hw - 0.22
  end
  k.put(w / 2 - 0.07, y, 0.14, 1.1, "coin", {z = 2}) for i = 0, 2 do k.put(w / 2 - 0.2, y + 0.2 + i * 0.27, 0.4, 0.09, "coin", {deco = 1, z = 3}) end
  for _, x in ipairs({0.0, 0.95}) do k.put(x, 0, 0.14, 2.0, "door", {tint = 0, tone = 1.1, fix = {0.80, 0.22, 0.16}, z = 4}) end          -- the gate
  k.put(-0.25, 2.0, 1.6, 0.16, "door", {fix = {0.80, 0.22, 0.16}, tint = 0, z = 4}) k.put(-0.05, 1.6, 1.2, 0.11, "door", {fix = {0.80, 0.22, 0.16}, tint = 0, z = 4, deco = 1})
  k.put(w - 0.65, 0, 0.12, 0.9, "beam", {z = 3, deco = 1}) k.put(w - 1.2, 0.85, 1.25, 0.6, "goods", {fix = {0.96, 0.68, 0.78}, z = 3, deco = 1})
end
function LM.ebony(k, L, w)
  k.put(0, 0, w, 0.22, "base")
  k.wall(1.3, 0.22, w - 2.6, 3.0, {{x = (w - 2.6) / 2 - 0.5, y = 0, w = 1.0, h = 1.5, kind = "door"}}, "stone", 1.0)
  k.arc(w / 2, 1.72, 0.55, 0.16, "stone", 5, {z = 3}) k.put(w / 2 - 0.42, 2.25, 0.84, 0.84, "glass", {glow = true, z = 2, rot = 45, fix = {0.75, 0.45, 0.85}}) k.put(w / 2 - 0.42, 2.25, 0.84, 0.84, "glass", {glow = true, z = 2, fix = {0.5, 0.55, 0.9}, deco = 1})
  k.gable(w / 2, 3.22, (w - 2.6) / 2, 1.6, "stone", 3) k.beam(1.1, 3.1, w / 2, 4.9, 0.2, "sheet", {z = 4}) k.beam(w / 2, 4.9, w - 1.1, 3.1, 0.2, "sheet", {z = 4, tone = 0.8})
  for i = 0, 1 do
    local x = i * (w - 1.3)
    k.wall(x, 0.22, 1.3, 4.6, {{x = 0.5, y = 1.0, w = 0.3, h = 1.1, kind = "window"}, {x = 0.5, y = 2.9, w = 0.3, h = 1.1, kind = "window"}}, "stone", 1.3)
    k.put(x - 0.08, 4.82, 1.46, 0.16, "stone", {z = 3, tone = 0.85})
    k.gable(x + 0.65, 4.98, 0.6, 2.5, "stone", 4) k.beam(x - 0.02, 4.95, x + 0.65, 7.6, 0.17, "sheet", {z = 4}) k.beam(x + 0.65, 7.6, x + 1.32, 4.95, 0.17, "sheet", {z = 4, tone = 0.8}) k.put(x + 0.61, 7.55, 0.08, 0.5, "metal", {deco = 1}) k.put(x + 0.5, 7.75, 0.3, 0.07, "metal", {deco = 1})
  end
end
function LM.birch(k, L, w)
  for i = 0, 2 do k.put(i * 0.25, i * 0.17, w - i * 0.5, 0.17, "base", {tone = 1.05 + 0.08 * i}) end
  k.put(1.0, 0.51, w - 2.0, 2.3, "wallS", {tone = 0.8}) k.put(w / 2 - 0.45, 0.51, 0.9, 1.7, "door", {z = 2})
  for i = 0, 6 do local x = 0.75 + i * (w - 1.7) / 6 k.put(x, 0.51, 0.24, 2.2, "stone", {z = 3, tone = 1.12}) k.put(x - 0.06, 2.62, 0.36, 0.13, "stone", {z = 4, deco = 2}) end
  k.put(0.5, 2.75, w - 1.0, 0.3, "stone", {z = 4}) k.put(1.0, 3.05, w - 2.0, 0.6, "stone", {tone = 0.94})
  for i = 0, 4 do k.put(1.3 + i * 0.75, 3.15, 0.36, 0.4, "glass", {glow = true, deco = 2, z = 2}) end
  k.roof(1.15, w - 1.15, 3.65, "dome", 1.8, "tile") k.put(w / 2 - 0.2, 5.75, 0.4, 0.4, "coin", {anim = "bob", turn = 20, z = 3})
end
function D.landmark(k, L, w) (LM[L.wood] or LM.oak)(k, L, w) end

---- the modern town
function D.library(k, L, w)
  k.put(0, 0, w, 0.2, "base") k.put(0.15, 0.2, w - 0.3, 0.14, "base", {tone = 0.95})
  local a, W0 = 0.35, w - 0.7
  k.wall(a, 0.34, W0, 2.0, {{x = W0 / 2 - 0.4, y = 0, w = 0.8, h = 1.4, kind = "door"}, {x = 0.3, y = 0.5, w = 0.5, h = 0.9, kind = "window"}, {x = W0 - 0.8, y = 0.5, w = 0.5, h = 0.9, kind = "window"}}, "wallS", 0.65)
  for _, x in ipairs({0.25, 1.15, w - 1.37, w - 0.47}) do k.put(x, 0.34, 0.22, 2.0, "stone", {z = 3, tone = 1.1, deco = 1}) end
  k.put(0.1, 2.34, w - 0.2, 0.2, "stone", {z = 4, tone = 0.92})
  local cs = {{0.8, 0.25, 0.2}, {0.2, 0.45, 0.8}, {0.95, 0.75, 0.25}, {0.3, 0.6, 0.35}, {0.6, 0.35, 0.7}, {0.9, 0.55, 0.3}, {0.3, 0.65, 0.7}}
  for i = 0, 6 do k.put(0.62 + i * 0.37, 2.54, 0.33, 0.75 + 0.18 * ((i * 5) % 3), "cloth", {fix = cs[i + 1], tint = 0, deco = i % 2 == 0 and 0 or 1}) end       -- giant books
  k.put(0.5, 2.54, 0.1, 1.2, "beam", {deco = 1}) k.put(w - 0.6, 2.54, 0.1, 1.2, "beam", {deco = 1})
end
function D.hospital(k, L, w)
  k.put(0, 0, w, 0.18, "base")
  local a, W0 = 0.2, w - 0.4
  for f = 0, 1 do
    local op = {{x = 0.3, y = 0.55, w = 0.6, h = 0.7, kind = "window"}, {x = W0 - 0.9, y = 0.55, w = 0.6, h = 0.7, kind = "window"}}
    if f == 0 then op[3] = {x = W0 / 2 - 0.5, y = 0, w = 1.0, h = 1.35, kind = "door"} end
    k.wall(a, 0.18 + f * 1.62, W0, 1.5, op, "white", 0.8) k.put(a - 0.05, 1.68 + f * 1.62, W0 + 0.1, 0.12, "stone", {z = 2})
  end
  k.put(w / 2 - 0.12, 2.0, 0.24, 0.8, "lampred", {z = 4}) k.put(w / 2 - 0.4, 2.28, 0.8, 0.24, "lampred", {z = 4})
  k.put(a, 3.42, W0, 0.3, "white", {tone = 0.9}) k.antenna(w - 0.7, 3.72, 0.7) k.put(0.5, 3.72, 0.8, 0.3, "steel", {deco = 2})
end
function D.greenhouse(k, L, w)
  k.put(0, 0, w, 0.25, "base") k.put(0.15, 0.25, w - 0.3, 1.1, "glass", {alpha = 0.5, glow = true, z = 5})
  local m, r = w / 2, w / 2 - 0.15
  for i = 0, 2 do local hw = r * sqrt(max(0, 1 - ((i + 0.5) / 3) ^ 2)) k.put(m - hw, 1.35 + i * 0.4, hw * 2, 0.4, "glass", {alpha = 0.5, glow = true, z = 5}) end
  k.arc(m, 1.35, r, 0.1, "beam", 8, {z = 6}) for i = 0, 3 do k.put(0.12 + i * (w - 0.34) / 3, 0.25, 0.1, 1.1, "beam", {z = 6, deco = 1}) end
  for i = 0, 4 do k.put(0.4 + i * 0.62, 0.25, 0.4, 0.9 + 0.3 * (i % 2), "crop", {anim = "crop", phase = i * 0.17, z = 3}) end
end
function D.powerplant(k, L, w)
  k.put(0, 0, w, 0.2, "base")
  for i, hw in ipairs({0.95, 0.8, 0.7, 0.68, 0.76}) do k.put(1.05 - hw, 0.2 + (i - 1) * 0.8, hw * 2, 0.8, "concrete", {tone = i % 2 == 0 and 0.95 or 1.03}) end
  k.put(0.3, 4.2, 1.5, 0.12, "lampred", {z = 2, deco = 1, fix = {0.85, 0.35, 0.3}})
  k.smoke = {{1.05, 4.5}, {0.8, 4.6}, {1.3, 4.6}}
  k.wall(2.2, 0.2, 2.3, 1.8, {{x = 0.25, y = 0, w = 0.7, h = 1.3, kind = "door"}, {x = 1.2, y = 0.7, w = 0.85, h = 0.6, kind = "window"}}, "metal", 0.9)
  k.put(2.1, 2.0, 2.5, 0.16, "steel", {z = 2})
  for i = 0, 1 do local x = 2.7 + i * 1.1 k.put(x, 2.16, 0.14, 1.3, "steel") for q = 0, 2 do k.put(x - 0.16, 2.4 + q * 0.3, 0.46, 0.1, "coin", {deco = 2, z = 2}) end k.put(x - 0.07, 3.42, 0.28, 0.28, "gem", {fix = {0.55, 0.85, 1.0}, anim = "blink", rot = 45, z = 3}) end
end
function D.observatory(k, L, w)
  k.put(0, 0, w, 0.2, "base") k.wall(0.35, 0.2, w - 0.7, 1.9, {{x = (w - 0.7) / 2 - 0.35, y = 0, w = 0.7, h = 1.3, kind = "door"}}, "wallS", 0.65) k.put(0.22, 2.1, w - 0.44, 0.16, "stone", {z = 2})
  k.roof(0.4, w - 0.4, 2.26, "dome", 1.35, "sheet") k.put(w / 2 + 0.15, 2.6, 0.3, 1.0, "door", {z = 4, tone = 0.3, rot = -28}) k.beam(w / 2 + 0.1, 2.9, w / 2 + 1.25, 4.1, 0.26, "metal", {z = 5}) k.beam(w / 2 + 1.15, 4.0, w / 2 + 1.33, 4.18, 0.36, "coin", {z = 6, deco = 1})
end
function D.launchpad(k, L, w)
  k.put(0, 0, w, 0.3, "concrete") k.put(0.7, 0.3, 1.6, 0.16, "steel")
  k.put(0.25, 0.3, 0.14, 5.4, "steel") k.put(0.65, 0.3, 0.1, 5.4, "steel", {deco = 1}) for i = 0, 5 do k.beam(0.3, 0.6 + i * 0.85, 0.7, 1.3 + i * 0.85, 0.07, "steel", {deco = 2}) end
  k.put(0.35, 4.3, 0.85, 0.12, "steel", {z = 2}) k.antenna(0.32, 5.7, 0.5)
  local m, r = 1.75, {anim = "rocket", z = 4}
  local function part(x, y, pw, ph, role, o) local p = {anim = "rocket", z = 4} for a, b in pairs(o or {}) do p[a] = b end k.put(x, y, pw, ph, role, p) end
  part(m - 0.42, 0.95, 0.84, 1.2, "white") part(m - 0.42, 2.15, 0.84, 0.4, "flag") part(m - 0.42, 2.55, 0.84, 1.3, "white", {tone = 0.96}) part(m - 0.32, 3.85, 0.64, 0.45, "white") part(m - 0.2, 4.3, 0.4, 0.4, "flag") part(m - 0.05, 4.7, 0.1, 0.35, "steel")
  part(m - 0.15, 3.1, 0.3, 0.3, "glass", {glow = true, z = 5, rot = 45}) part(m - 0.85, 0.55, 0.35, 1.0, "flag", {rot = -16}) part(m + 0.5, 0.55, 0.35, 1.0, "flag", {rot = 16}) part(m - 0.26, 0.68, 0.52, 0.28, "steel", {tone = 0.6})
end

---- machines nobody has seen before: the shape follows the inventor's dice, the top shows what it is for
D.USE = {gather = {0.55, 0.42, 0.25}, build = {0.9, 0.6, 0.2}, food = {0.45, 0.75, 0.3}, learn = {0.62, 0.25, 0.95}, heal = {0.95, 0.35, 0.4}, defend = {0.35, 0.5, 0.8}, joy = {1, 0.8, 0.3}}
function D.machine(k, L, w)
  local r, c = k.r, {fix = D.USE[L.use] or D.USE.learn}
  local m = w / 2
  k.put(0.1, 0, w - 0.2, 0.16, "base")
  local bw, bh = r(0.8, 1.25), r(0.75, 1.3)
  local body = ({"metal", "plank", "wallS"})[1 + floor(r() * 2.99)]
  for i = 0, 1 do k.put(m - bw / 2 + 0.05 + i * (bw - 0.25), 0.16, 0.15, 0.2, "beam", {deco = 1}) end
  k.put(m - bw / 2, 0.36, bw, bh, body) k.put(m - bw / 2 - 0.05, 0.36 + bh * 0.45, bw + 0.1, 0.1, "coin", {z = 2, deco = 2})
  local gears = 1 + floor(r() * 1.99)
  for g = 1, gears do
    local R, gx, gy = r(0.18, 0.32), m + r(-0.3, 0.3) * bw, 0.36 + r(0.25, 0.7) * bh
    for q = 0, 1 do k.put(gx - R, gy - R, R * 2, R * 2, "metal", {anim = "spin", phase = q * 45, turn = g % 2 == 0 and -55 or 45, z = 3, tone = 0.7 + 0.15 * g, deco = q}) end
  end
  local dial = r(0.2, 0.3)
  k.put(m + bw * 0.22, 0.42 + bh * 0.1, dial, dial, "white", {z = 3, deco = 1}) k.put(m + bw * 0.22 + dial / 2 - 0.02, 0.44 + bh * 0.1, 0.04, dial * 0.8, "lampred", {z = 4, deco = 2, anim = "spin", turn = 90})
  local top, y = floor(r() * 4.99), 0.36 + bh
  if top == 0 then for i = 0, 1 do k.put(m - bw * 0.35 + i * bw * 0.5, y, 0.17, r(0.4, 0.9), "metal", {tone = 0.7}) end k.smoke = {{m - bw * 0.25, y + 0.9}}
  elseif top == 1 then k.put(m - 0.3, y, 0.6, 0.45, "glass", {glow = true, alpha = 0.8}) k.put(m - 0.13, y + 0.1, 0.26, 0.26, "gem", {anim = "bob", turn = 60, z = 3, fix = c.fix})
  elseif top == 2 then k.put(m - 0.04, y, 0.08, 0.7, "metal") k.beam(m - 0.4, y + 0.85, m + 0.4, y + 0.6, 0.12, "coin", {z = 2}) k.put(m - 0.09, y + 0.62, 0.18, 0.18, "gem", {z = 3, fix = c.fix, anim = "blink"})
  elseif top == 3 then k.beam(m - 0.1, y, m + 0.65, y + 0.7, 0.12, "metal") k.put(m + 0.5, y + 0.55, 0.36, 0.36, "coin", {rot = 45})
  else for i = 0, 2 do k.put(m - bw * 0.4 + i * bw * 0.3, y, 0.2, 0.3 + 0.2 * i, "glass", {fix = U.mix(c.fix, {1, 1, 1}, 0.2 * i), glow = true}) end end
  k.put(m - bw * 0.36, 0.36 + bh * 0.62, 0.3, 0.3, "gem", {fix = c.fix, z = 3, rot = 45}) k.put(m - bw / 2 - 0.22, 0.5, 0.12, bh * r(0.5, 0.9), "metal", {tone = 0.8, deco = 1})
end

---- inventions with a purpose
local GD = {}
GD.WHAT = {
  gather = {"ore finder", "wood splitter", "harvesting arm"}, build = {"brick layer", "folding crane", "wall press"},
  food = {"seed planter", "bread oven", "water pump"}, learn = {"thinking machine", "star map", "teaching globe"},
  heal = {"healing lamp", "tonic mixer", "warm bath"}, defend = {"alarm horn", "shield engine", "watching eye"},
  joy = {"music box", "dancing fountain", "light organ"},
}
GD.POWER = {{"computer", "computer-controlled"}, {"power", "electric"}, {"engine", "steam-powered"}, {"gear", "clockwork"}, {"fire", "fire-driven"}}
GD.HELP = {gather = "gathering", build = "building", food = "farming", learn = "learning", heal = "healing", defend = "defense", joy = "friendship"}
function GD.power(n) for i, p in ipairs(GD.POWER) do if n.know[p[1]] then return p[2], #GD.POWER + 1 - i end end return "hand-made", 0 end
function GD.boost(s, f)                          -- how much a town's machines help
  local g = s and s.gadgets and s.gadgets[f]
  return g and 1 + 0.1 * min(6, g.lv) or 1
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
local LEG = {"leg", "foot", "feet", "thigh", "shin", "calf", "knee"}
function B.attach(n, e)
  local b = A.body(e)
  if not b then b = {top = e, key = A.key(e), core = e, parts = {e}, keys = {[A.key(e)] = true}, name = A.name(e)} end
  n.body, n.root, n.parts = b, b.core, b.parts
  for k in pairs(b.keys) do W.seen[k] = true end
  local x, y = A.pos(n.root)
  n.x, n.y, n.bx = x or 0, y or 0, x or 0
  local low = n.y
  n.legs = {}
  for _, p in ipairs(n.parts) do
    local px, py = A.pos(p)
    if py and py < low and p ~= b.top and abs(px - n.x) < 3 then low = py end
    local nm = A.name(p)
    for _, w in ipairs(LEG) do if p ~= b.top and #n.legs < 4 and nm:find(w, 1, true) then n.legs[#n.legs + 1] = p break end end
  end
  n.foot = max(0.4, n.y - low + 0.25)
  n.hpOf = n.root
  n.nh = A.e(n.root, "hp")
  if type(n.nh) ~= "number" then n.hpOf = b.top n.nh = A.e(b.top, "hp") end
  if type(n.nh) ~= "number" or n.nh <= 0 then n.nh = nil end
  n.nhLast = n.nh
  n.aliveOf = nil
  for _, p in ipairs({b.top, n.root}) do if A.e(p, "alive") == true then n.aliveOf = p end end
  -- how this kind of body stands
  B.pose = B.pose or {}
  for _, p in ipairs(n.parts) do if A.name(p):find("head", 1, true) and not n.head then n.head = p end end
  local _, hy = A.pos(n.head)
  if hy and hy > n.y + 0.3 then
    n.pose = {}
    for i, p in ipairs(n.parts) do local px, py = A.pos(p) if px then n.pose[i] = {px - n.x, py - n.y} end end
    B.pose[b.name .. #n.parts] = n.pose
  else n.pose = B.pose[b.name .. #n.parts] end
end
function B.standUp(n, dt)                        -- somebody who lies on the ground gets up again
  if not (n.head and n.pose) then return end
  local _, hy = A.pos(n.head)
  if hy and hy < n.y + 0.12 then n.lying = (n.lying or 0) + dt else n.lying = nil end
  if (n.lying or 0) < 1.5 then return end
  n.lying = -2
  local gy = W.groundAt(n.x) + n.foot
  for i, p in ipairs(n.parts) do
    local o = n.pose[i]
    if o then A.e(p, "rot", 0) A.setPos(p, n.x + o[1], gy + 0.1 + o[2]) A.setVel(p, 0, 0) end
  end
  n.moved = true
end
function B.destroy(n)
  A.destroy(n.body.top)
  for _, p in ipairs(n.parts) do if A.valid(p) then A.destroy(p) end end
end
function B.copy(n)                               -- what to clone to get another body of this kind
  local b = n and n.body
  return b and {id = A.id(b.top) or b.top, e = b.top} or nil
end
function B.tint(n, c, a) for _, p in ipairs(n.parts) do A.color(p, c, a) end end
function B.shift(n, dx, dy)                      -- read everything first: moving the top also moves what hangs on it
  local at = {}
  for i, p in ipairs(n.parts) do local x, y = A.pos(p) if x then at[i] = {x + dx, y + dy} end end
  for i, p in ipairs(n.parts) do if at[i] then A.setPos(p, at[i][1], at[i][2]) A.setVel(p, 0, 0) end end
end
-- Walking: every game version moves bodies a little differently. Each person starts with the first way
-- and changes it when they notice that they don't get anywhere.
B.WAYS = {"velocity", "force", "steps", "pulling the body"}
function B.push(n, vx, vy)
  local way = n.way or W.way or 1
  if way == 1 then
    for _, p in ipairs(n.parts) do
      if vy == nil then
        local _, cy = A.vel(p)
        A.setVel(p, vx, cy or n.vy or 0)
      else A.setVel(p, vx, vy) end
    end
  elseif way == 2 then
    local f = n.force or W.force or 40
    for _, p in ipairs(n.parts) do
      local cx, cy = A.vel(p)
      A.e(p, "force", cx and U.clamp((vx - cx) * f, -f * 6, f * 6) or vx * f, vy and (vy - (cy or 0)) * f or 0)
    end
  else
    local dx, dy = vx * A.step, n.fly and (vy or 0) * A.step or vy and vy > 0 and 0.06 or 0
    if way == 3 then B.shift(n, dx, dy)
    else local x, y = A.pos(n.body.top) if x then A.setPos(n.body.top, x + dx, y + dy) end end
    n.moved = true
  end
end
function B.learnWalk(n, v, dt)                   -- did that really move me?
  if n.wayDir ~= U.sign(v) then n.wayDir, n.wayX, n.wayWant = U.sign(v), n.x, 0 end
  n.wayWant = n.wayWant + abs(v) * dt
  if n.wayWant < (n.wayOk and 6 or 1.6) then return end
  local got = (n.x - n.wayX) * n.wayDir
  local way = n.way or W.way or 1
  if got > n.wayWant * 0.25 then
    if not W.wayKnown then A.log("[bridge] people walk by " .. B.WAYS[way] .. (way == 2 and " " .. (n.force or W.force or 40) or "")) end
    n.wayOk, n.wayBad, W.wayKnown, W.way, W.force = true, 0, true, way, n.force or W.force
  else
    n.wayBad = (n.wayBad or 0) + 1
    if not n.wayOk or n.wayBad >= 3 then
      n.wayOk = nil
      local f = n.force or W.force or 40
      if way == 2 and f < 3000 then n.way, n.force = 2, f * 4
      else n.way, n.force = way % 4 + 1, nil end
      W.wayTries = (W.wayTries or 0) + 1
      if W.wayTries <= 12 then A.log("[bridge] " .. n.name .. " did not get anywhere by " .. B.WAYS[way] .. ", now trying " .. B.WAYS[n.way]) end
      n.wayBad = 0
    end
  end
  n.wayX, n.wayWant = n.x, 0
end
function B.swing(n, on)                          -- moving legs
  if n.legs and #n.legs > 1 and (n.way or W.way or 1) == 1 then
    for i, p in ipairs(n.legs) do A.e(p, "spin", on and (i % 2 == 0 and 1 or -1) * 95 * math.cos(n.gait or 0) or 0) end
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
    local h = A.e(n.hpOf, "hp")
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
  if n.aliveOf and A.e(n.aliveOf, "alive") == false then n.hp = 0 end
  if n.fly then n.still = -1 end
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
function B.weight(n, g) for _, p in ipairs(n.parts) do A.e(p, "weight", g) end end
function B.fly(n, dt)                            -- balloons and airplanes: climb, cruise, come down near the goal
  local d = VH.KIND[n.ride.kind]
  local dist = n.goal and abs(n.goal - n.x) or 0
  n.t0 = (n.t0 or 0) + dt
  local want = n.drive and n.goal and min(d.alt, dist * 0.8, 1 + n.t0 * 2.5 * max(1, W.speed)) or 0
  local gy = W.groundAt(n.x) + n.foot
  if W.speed <= 3 then
    local cur = n.y - gy
    local vy = U.clamp((want - cur) * 3, -6, 5)
    local v = n.goal and CFG.WALK * W.speed * VH.speed(n) * U.sign(n.goal - n.x) * min(1, dist) or 0
    n.climb = vy
    if n.goal then n.dir = U.sign(n.goal - n.x) end
    B.push(n, U.clamp(v, -15, 15), vy)
    n.alt = cur
    if want <= 0.05 and cur < 0.3 then n.fly, n.t0, n.climb = nil, nil, nil B.weight(n, 1) end
  else
    local a = (n.alt or 0) + U.clamp(want - (n.alt or 0), -1.2, 1.2)
    if want <= 0.05 and a < 0.3 then a = 0 n.fly, n.t0 = nil, nil B.weight(n, 1) end
    n.lift_ = a - (n.alt or 0)
    n.alt, n.climb = a, n.lift_ * 4
  end
end
function B.drive(n, dt)
  local S = W.speed
  if n.drive and not n.goal and not n.fly then n.idleT = (n.idleT or 0) + dt if n.idleT > 0.6 then n.drive, n.idleT = nil, nil end else n.idleT = nil end
  if n.swung and not n.goal then n.swung = nil B.swing(n, false) end
  if not n.fly and not n.drive then B.standUp(n, dt) end
  if n.fly and n.ride then B.fly(n, dt)
  elseif n.goal and n.hp > 0 then
    local dx = n.goal - n.x
    n.dir = U.sign(dx)
    if S <= 3 and abs(n.x - n.bx) < 1e-6 then
      local v = CFG.WALK * (1 - 0.35 * (1 - n.energy)) * S * U.sign(dx) * min(1, abs(dx) * 2) * VH.speed(n)
      v = U.clamp(v, -14, 14)
      n.gait = (n.gait or 0) + dt * 9 * S
      B.push(n, v, not n.drive and (n.way or W.way or 1) == 1 and sin(n.gait) > 0.93 and 1.3 or nil)
      if not n.drive then B.swing(n, true) n.swung = true end
      B.learnWalk(n, v, dt)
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
  if abs(n.x - n.bx) > 1e-6 or n.lift_ and abs(n.lift_) > 1e-4 then             -- fast-forward: move the body to where the mind is
    local dy = W.groundAt(n.x) - W.groundAt(n.bx) + (n.lift_ or 0)
    n.lift_ = nil
    B.shift(n, n.x - n.bx, dy)
    n.y, n.bx, n.moved = n.y + dy, n.x, true
  end
  -- the tool in hand
  if n.ride then VH.move(n, dt) end
  if n.toolParts then TL.move(n, dt) end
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
  if abs(dx) <= tol then
    n.goal = nil
    if n.drive and not n.fly then n.drive = nil end
    return true
  end
  n.goal = x
  local r = n.ride
  if r and not n.drive and abs(dx) > 6 and abs(r.x - n.x) < 7 then     -- far away: take the vehicle
    n.drive, r.x = true, n.x
    if VH.KIND[r.kind].alt and abs(dx) > 9 and W.fancy then n.fly, n.t0, n.alt = true, 0, 0 B.weight(n, 0) end
  end
  if W.speed > 3 then
    n.dir = U.sign(dx)
    n.x = n.x + U.sign(dx) * min(abs(dx), CFG.WALK * (1 - 0.35 * (1 - n.energy)) * W.sub * VH.speed(n))
  end
  return false
end
function B.release(n)                            -- put the tool away
  if n.toolEnt then if n.toolOwn then A.destroy(n.toolEnt) else P.give(n.toolEnt) end n.toolEnt = nil end
  TL.drop(n)
  n.holding = nil
end
-- show the tool in hand
function B.hold(n, tool)
  if n.holding == tool then return end
  if n.holding and n.holding.ent then n.toolEnt = nil end      -- an item from the scene is only put aside
  B.release(n)
  n.holding = tool
  local kind = tool.kind
  if tool.ent then n.toolEnt, n.toolOwn = tool.ent, true return end
  if W.fancy and not A.tpl[kind] and not (CFG.GAME_TOOLS and IT[kind] and not tool.own) then n.toolParts, n.toolKey = TL.make(n, tool), nil return end
  local m = tool.m
  local tone = m and U.shade(K.color(m.hk, m.hv), 0.2) or {0.7, 0.7, 0.75}
  local function got(e, own)
    if not e then return end
    if n.dead or n.holding ~= tool then if own then A.destroy(e) else P.give(e) end return end
    A.e(e, "collide", false) A.e(e, "freeze", true)
    A.color(e, own and U.shade(tone, 0.5) or tone)
    if own and W.fancy then                      -- a handy size
      A.e(e, "scale", 1, 1)
      local w, h = A.size(e)
      if w and max(w, h) > 0.05 then local f = U.clamp(1.15 / max(w, h), 0.2, 2) A.e(e, "scale", f, f) end
    end
    n.toolEnt, n.toolOwn = e, own
  end
  local function block()
    if not A.has("scale") then return end          -- a full-size block in the hand looks silly
    P.take(n.x, n.y, tone, function(e) if e then P.size(e, 0.25, 0.9) end got(e, false) end)
  end
  if A.dead(kind) or not ALIAS[kind] then return block() end
  A.spawn(kind, n.x, n.y + 0.4, function(l) if l and l[1] then got(l[1], true) else block() end end)
end

---------------------------------------------------------------- resources
local NODE = {
  wood = {max = 14, grow = 0.10}, stone = {max = 16, grow = 0.07}, ore = {max = 12, grow = 0.05},
  fiber = {max = 10, grow = 0.10}, food = {max = 14, grow = 0.13},
}
function W.addNode(kind, x)
  local d, land = NODE[kind], K.land(x)
  local v = land[kind]
  if rnd() < 0.12 then v = U.pick(U.keys(K[kind])) end      -- now and then something rare grows here
  local nd = {id = W.id(), kind = kind, var = v, x = x, amt = d.max, max = d.max, ents = {}}
  W.nodes[#W.nodes + 1] = nd
  local g = W.groundAt(x)
  local function grow()
    for _, sl in ipairs(NL.parts(kind, v, rnd(100000))) do
      sl.x, sl.y, sl.a = x + sl.dx, g + sl.dy, 1
      if sl.natural then sl.base, sl.instead = g, grow end
      nd.ents[#nd.ents + 1] = sl
      P.put(sl)
    end
  end
  grow()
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
        local f = nd.amt / nd.max
        for _, sl in ipairs(nd.ents) do
          if sl.live then                       -- leaves, nuggets and fruit get fewer
            sl.a = 0.3 + 0.7 * f
            if sl.e then P.color(sl.e, sl.c, sl.a) P.size(sl.e, sl.w * (0.65 + 0.35 * f), sl.h * (0.65 + 0.35 * f)) end
          end
        end
      end
    end
  end
end
function W.node(id) for _, nd in ipairs(W.nodes) do if nd.id == id then return nd end end end

---------------------------------------------------------------- towns
-- what each building does. The looks are in the architecture part; "rows" is only used when the game
-- can't resize blocks: w wood r roof d door s stone/brick g window m metal f crop F flag k cube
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
  campfire = {need = "fire"}, well = {}, market = {}, statue = {need = "metal"},
  windmill = {need = "gear", food = 0.24}, school = {need = "arch"},
  skyscraper = {need = "skyscraper", house = 4}, arch = {need = "arch"}, aqueduct = {need = "aqueduct", food = 0.12}, landmark = {need = "arch"},
  library = {need = "printing"}, hospital = {need = "medicine"}, greenhouse = {need = "greenhouse", food = 0.22}, powerplant = {need = "power"},
  observatory = {need = "lens"}, launchpad = {need = "rocket"}, machine = {},
}
local LETTER = {w = "plank", r = "roof", d = "door", s = "wallS", g = "glass", m = "metal", f = "crop", F = "flag", k = "gem"}
local COLORS = {{0.85,0.22,0.2},{0.2,0.45,0.9},{0.95,0.7,0.15},{0.25,0.7,0.35},{0.65,0.3,0.8},{0.95,0.5,0.2},{0.2,0.75,0.75}}
local UPGRADE = {skyscraper = true, school = true, library = true, hut = true, house = true, workshop = true, wall = true, tower = true, townhall = true, castle = true}

function W.colorOf(s) return s.nat and s.nat.col or s.col end
-- the color of a part: its material, shaded, with a touch of the country's color
function S.paint(s, sl)
  local role = D.ROLE[sl.role]
  if W.night and s.pop > 0 and (sl.lamp or (sl.glow and sl.lit)) then return {1, 0.85, 0.42} end
  local c = sl.fix or role.fix
  if not c then
    if sl.role == "crop" then c = (K.food[sl.food] or K.food.wheat).crop else c = K.color(sl.k, sl.v) end
    c = U.mul(c, (role.tone or 1) * (sl.tone or 1))
  elseif sl.lamp then c = {0.75, 0.72, 0.55} end
  if sl.dye then c = U.mix(c, sl.dye, 0.55) end                      -- painted walls
  local tint = sl.tint or role.tint
  if tint and tint > 0 then c = U.mix(c, W.colorOf(s), tint) end
  if sl.back and sl.role ~= "flag" then c = U.mix(c, {0.70, 0.78, 0.86}, 0.13 * sl.back) end         -- the back row looks a little farther away
  return c
end
function S.blueprint(bp, look)                  -- groups of parts, width, number of parts, chimneys
  if W.fancy then return D.parts(bp, look) end
  local rows, groups = PLAN[bp].rows, {}
  for r = #rows, 1, -1 do
    for c = 1, #rows[r] do
      local ch = rows[r]:sub(c, c)
      if ch ~= " " then
        groups[#groups + 1] = {{x = (c - 0.5) * W.bs, y = (#rows - r + 0.5) * W.bh, w = W.bs, h = W.bh, role = LETTER[ch], cost = true}}
      end
    end
  end
  return groups, #rows[1] * W.bs, #groups
end
function S.slot(s, b, part, kind, v)            -- puts a part of the design at its place in the world
  local sl = {x = b.x + part.x, y = b.g + part.y, k = kind, v = v, food = K.local_(s, "food"), lit = (part.x * 7.31 + part.y * 4.37 + part.x * part.y * 1.7) % 1 < 0.62}
  for _, f in ipairs({"w", "h", "rot", "z", "role", "tone", "tint", "fix", "glow", "lamp", "anim", "phase", "rad", "side", "turn", "cost", "wall"}) do sl[f] = part[f] end
  sl.a = part.alpha
  if part.y1 then sl.y0, sl.y1 = sl.y, b.g + part.y1 end
  if part.wall and b.look and b.look.paint then sl.dye = b.look.paint end
  if b.back then sl.back, sl.z = b.back, (sl.z or 0) - 40 * b.back end
  if part.px then sl.px, sl.py = b.x + part.px, b.g + part.py end
  sl.item = D.item(part, kind)
  sl.paint = function(a) return S.paint(s, a) end
  sl.c = S.paint(s, sl)
  return sl
end
function S.wire(b)                              -- remembers which parts move
  b.live = {}
  for _, sl in ipairs(b.blocks) do if sl.anim then b.live[#b.live + 1] = sl end end
end
function S.found(n, x, nat)
  local s = {id = W.id(), name = T.town(), x = x, l = x - 1.5, r = x + 1.5, pop = 0, know = {}, tried = {}, blds = {}, ruins = {},
    stock = {wood = 0, stone = 0, ore = 0, fiber = 0, food = 3, brick = 0, metal = 0}, mix = {}, design = {}, born = W.t,
    col = COLORS[W.uid % #COLORS + 1], nat = nat, level = 1}
  W.towns[#W.towns + 1] = s
  S.join(n, s)
  W.tell(n.name .. " founded " .. s.name .. " in " .. K.land(x).name .. ".", true)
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
function S.sum(s, f)
  local v = 0
  for _, b in ipairs(s.blds) do
    v = v + (PLAN[b.bp][f] or 0)
    if f == "house" and b.look then                             -- every floor has beds
      if b.bp == "house" then v = v + (b.look.floors - 2) * 2 elseif b.bp == "skyscraper" then v = v + b.look.floors end
    end
  end
  return v
end
function S.ruin(s, b)                          -- free land; neighboring plots grow together
  local x, w = b.x, b.w
  for i = #s.ruins, 1, -1 do
    local r = s.ruins[i]
    if (r.back or false) == (b.back or false) and x <= r.x + r.w + 1.0 and r.x <= x + w + 1.0 then
      local x2 = max(x + w, r.x + r.w)
      x = min(x, r.x)
      w = x2 - x
      remove(s.ruins, i)
    end
  end
  s.ruins[#s.ruins + 1] = {x = x, w = w, back = b.back}
end
function S.backRow(bp) return W.fancy and A.has("order") and (bp == "skyscraper" and 2 or D.BACK[bp] and 1) or nil end    -- needs layers to look right
function S.plot(s, w, back)                    -- find an empty plot
  local br, bi
  for i, r in ipairs(s.ruins) do if (r.back or nil) == back and r.w >= w - 0.01 and (not br or r.w < br.w) then br, bi = r, i end end
  if br then
    remove(s.ruins, bi)
    if br.w > w + 1.2 then s.ruins[#s.ruins + 1] = {x = br.x + w + 0.5, w = br.w - w - 0.5, back = back} end
    return br.x
  end
  if back then return S.backPlot(s, w, back) end
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R or b > W.cx + CFG.WORLD_R then return false end
    for _, o in ipairs(W.towns) do if o ~= s and a < o.r + 1 and b > o.l - 1 then return false end end
    return true
  end
  local gap = W.fancy and 0.6 or 0.8
  local L1, R1 = s.l - gap - w, s.r + gap
  local left = (s.x - s.l) <= (s.r - s.x)
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then s.l = L1 return L1 end
    if not left and free(R1, R1 + w) then s.r = R1 + w return R1 end
    left = not left
  end
end
function S.backPlot(s, w, row)                 -- row 1: behind the houses, row 2: the skyline
  s.ext = s.ext or {}
  local e = s.ext[row] or {s.x, s.x}
  s.ext[row] = e
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R - 3 or b > W.cx + CFG.WORLD_R + 3 then return false end
    for _, o in ipairs(W.towns) do
      local q = o.ext and o.ext[row] or {o.x - 2, o.x + 2}
      if o ~= s and a < q[2] + 1 and b > q[1] - 1 then return false end
    end
    return true
  end
  local L1, R1 = e[1] - 0.7 - w, e[2] + 0.7
  local left = (s.x - e[1]) <= (e[2] - s.x)
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then e[1] = L1 return L1 end
    if not left and free(R1, R1 + w) then e[2] = R1 + w return R1 end
    left = not left
  end
end
function S.parts(s) local c = 0 for _, b in ipairs(s.blds) do c = c + #b.blocks end return c end
function S.dated(s)                            -- the building that would gain most from a renovation
  local t, best, bg = D.tier(s), nil, 0
  for _, b in ipairs(s.blds) do
    if b.look and UPGRADE[b.bp] and W.t - (b.born or 0) > 90 then
      local g = t - b.look.tier
      if b.bp == "house" and t >= 3 and b.look.floors < min(5, t) then g = g + 0.8 end
      if b.bp == "skyscraper" then g = b.look.floors < S.limit(s) and 3.4 or 0 end
      if s.style and (b.look.sv or 1) < s.style.v then g = g + 0.35 end      -- the new style is in fashion
      if g > bg then best, bg = b, g end
    end
  end
  return best, bg
end
function S.limit(s)                            -- how high can they build?
  return 8 + (s.know.elevator and 5 or 0) + (s.know.light and 3 or 0) + (s.know.computer and 4 or 0) + (s.know.robot and 4 or 0)
end
function S.plan(s)                             -- decide the next project
  if s.project then return end
  local war = s.nat and W.atWar(s.nat)
  local want = {}
  local function add(bp, v)
    local d = PLAN[bp]
    if (d.rows or W.fancy) and (not d.need or s.know[d.need]) then want[#want + 1] = {bp, v + rnd() * 0.3} end
  end
  local beds, food = S.sum(s, "house"), s.stock.food / (2 + s.pop * 2)
  add("hut", (s.pop + 1 - beds) * 0.5 - S.has(s, "house") * 0.2)
  add("house", (s.pop + 2 - beds) * 0.45 + 0.35)
  add("farm", 1.1 - food - S.has(s, "farm") * 0.3)
  add("windmill", 1.0 - food * 0.6 - S.has(s, "windmill") * 0.6)
  if S.has(s, "workshop") == 0 then add("workshop", 0.9) end
  if S.has(s, "campfire") == 0 and #s.blds >= 2 then add("campfire", 0.45) end
  if S.has(s, "well") == 0 and #s.blds >= 3 then add("well", 0.4) end
  if S.has(s, "monument") == 0 and #s.blds >= 2 then add("monument", 0.55) end
  if S.has(s, "townhall") == 0 and #s.blds >= 3 then add("townhall", 1.3) end
  if S.has(s, "market") == 0 and s.nat then add("market", 0.6) end
  if S.has(s, "school") == 0 then add("school", 0.75) end
  if S.has(s, "statue") == 0 and s.nat then add("statue", 0.4) end
  if S.has(s, "castle") == 0 and s.nat then add("castle", 0.7 + (war and 0.4 or 0)) end
  if S.has(s, "factory") == 0 then add("factory", 0.8) end
  add("tower", (war and 0.9 or 0.3) - S.has(s, "tower") * 0.35)
  add("wall", (war and 0.7 or 0.1) - S.has(s, "wall") * 0.25)
  if s.nat then
    if S.has(s, "landmark") == 0 then add("landmark", 0.8) end
    if S.has(s, "arch") == 0 then add("arch", 0.4) end
    if S.has(s, "launchpad") == 0 then add("launchpad", 1.2) end
  end
  if S.has(s, "skyscraper") < 1 + floor(#s.blds / 6) then add("skyscraper", 1.7 - S.has(s, "skyscraper") * 0.5) end
  if S.has(s, "aqueduct") == 0 then add("aqueduct", 0.55) end
  if S.has(s, "library") == 0 then add("library", 0.7) end
  if S.has(s, "hospital") == 0 then add("hospital", 0.7) end
  if S.has(s, "powerplant") == 0 then add("powerplant", 1.0) end
  if S.has(s, "observatory") == 0 then add("observatory", 0.6) end
  add("greenhouse", 0.75 - food * 0.4 - S.has(s, "greenhouse") * 0.5)
  if s.plan_ and S.has(s, "machine") < 3 then add("machine", 1.1) end
  local old, gain = S.dated(s)
  if old then want[#want + 1] = {old.bp, 0.4 + 0.2 * gain, old} end
  table.sort(want, function(a, b) return a[2] > b[2] end)
  local share = (P.cap() - (W.fancy and min(330, P.cap() * 0.3) or 30)) / max(3, #W.towns) + 6     -- every town gets its share
  local mine = S.parts(s)
  share = max(share, mine + (P.cap() - (P.used()) - 200) * 0.4)            -- unused parts are for everyone
  for i = 1, #want do
    if want[i][2] <= 0.15 then break end
    local bp, b = want[i][1], want[i][3]
    local look = W.fancy and D.look(s, bp) or nil
    if look and bp == "skyscraper" and not b then look.floors = max(6, floor(S.limit(s) * 0.8)) end
    if b then
      look.seed, look.floors = b.look.seed, b.look.floors
      if bp == "house" and look.tier >= 3 then look.floors = min(5, look.tier, look.floors + 1) end
      if bp == "skyscraper" then look.floors = min(S.limit(s), look.floors + 4) end
    end
    if look and mine > share * 0.5 then look.detail = min(look.detail, mine > share * 0.75 and 1 or 2) end   -- a full town builds simpler
    local todo, w, count, smoke = S.blueprint(bp, look)
    local spare = (bp ~= "townhall" and S.has(s, "townhall") == 0) and (W.fancy and 25 or 17) or 0   -- keep room for the town hall
    local more = count - (b and #b.blocks or 0)
    if look and look.detail > 1 and mine + more + spare > share then
      look.detail = 1
      todo, w, count, smoke = S.blueprint(bp, look)
      more = count - (b and #b.blocks or 0)
    end
    if P.used() + more + spare <= P.cap() and mine + more + spare <= share then
      local back = b and b.back or S.backRow(bp)
      local x = b and b.x or S.plot(s, w, back)
      if not x and want[i][2] > 0.5 and not back then s.cramped = w end
      if x then
        s.project = {back = back, name = b and b.name or nil, bp = bp, x = x, w = w, todo = todo, i = 1, blocks = {}, look = look, smoke = smoke, old = b, used = {}, pref = {}}
        if b then W.tell(s.name .. " is renovating its " .. BUILD[bp] .. ".") end
        S.ready(s)
        return
      end
    end
  end
  S.renew(s)
end
function S.renew(s)                            -- no room left: take down an old hut and get its materials back
  if W.t - (s.renewed or s.born) < 120 or #s.blds < 4 then return end
  local huts, homes = S.has(s, "hut"), S.has(s, "house") + S.has(s, "skyscraper")
  local tight = s.cramped and #s.blds >= 7
  for i, b in ipairs(s.blds) do
    if b.bp == "hut" and s.know.brick and (huts > 1 or homes > 0) or tight and (b.bp == "campfire" or b.bp == "wall" and not (s.nat and W.atWar(s.nat))
       or b.bp == "well" and S.has(s, "aqueduct") > 0 or b.bp == "farm" and s.stock.food > 40) then
      s.cramped = nil
      s.renewed = W.t
      for _, sl in ipairs(b.blocks) do P.drop(sl) end
      s.stock.wood = s.stock.wood + 3
      K.add(s, "wood", K.local_(s, "wood"), 3)
      remove(s.blds, i)
      S.ruin(s, b)
      W.tell("An old " .. BUILD[b.bp] .. " in " .. s.name .. " was taken down to make room for a new building.")
      return
    end
  end
end
function S.ready(s)                            -- is there material for the next part
  local p = s.project
  if not p then s.ready = false return end
  local g = p.todo[p.i]
  s.ready, p.mat = false, nil
  if not g then return end
  local role = g.pay or g[1].role
  local mats, u = D.ROLE[role].mats, p.used[role]
  if u and s.stock[u] >= 1 then s.ready = u return u end      -- stay with one material as long as it lasts
  for _, m in ipairs(mats) do if s.stock[m] >= 1 then s.ready = m return m end end
  p.mat = mats[#mats]
  if p.mat == "metal" then p.mat = "ore" end
end
function S.lay(s, n)                           -- place one part and its trimmings
  local p = s.project
  local m = p and S.ready(s)
  if not m then return false end
  local g = p.todo[p.i]
  p.i = p.i + 1
  p.g = p.g or p.old and p.old.g or W.groundAt(p.x + p.w / 2)
  s.stock[m] = s.stock[m] - 1
  local v = K.use(s, m, 1, p.pref[m])
  p.pref[m] = p.pref[m] or v
  p.used[g.pay or g[1].role] = m
  for i, part in ipairs(g) do
    local kind, var = m, v
    if i > 1 or g.pay then
      kind = p.used[part.role]
      if not kind then
        local mats = D.ROLE[part.role].mats
        for _, q in ipairs(mats) do if not kind and (s.stock[q] >= 1 or p.pref[q]) then kind = q end end
        kind = kind or mats[#mats]
      end
      var = p.pref[kind] or K.local_(s, kind)
    end
    local sl = S.slot(s, p, part, kind, var)
    p.blocks[#p.blocks + 1] = sl
    local o = p.old and remove(p.old.blocks, 1)          -- renovation: reshape an old part
    if o and o.e and not o.natural and P.kind(sl.item) == (P.kindOf[o.e] or "plain") then
      sl.e, o.e, o.gone = o.e, nil, true
      P.fit(sl)
    else
      if o then P.drop(o) end
      P.put(sl)
    end
    if i == 1 and n then FX.chips(sl.x, sl.y, sl.c, 0) end
  end
  if p.i > #p.todo then
    local b = p.old or {bp = p.bp, x = p.x, w = p.w, back = p.back}
    if p.old then for _, o in ipairs(b.blocks) do P.drop(o) end else s.blds[#s.blds + 1] = b end
    b.blocks, b.g, b.look, b.smoke, b.born = p.blocks, p.g, p.look, p.smoke, W.t
    S.props(s, b)
    S.wire(b)
    s.project, s.ready = nil, false
    if p.bp == "machine" then s.plan_ = nil end
    if p.bp == "landmark" then b.name = D.LMNAME[p.look.wood] or "landmark" end
    if p.bp == "skyscraper" then
      b.name = b.name or T.tower()
      M.remember(n, "tower", "we built the " .. b.name .. " in " .. s.name, 4)
      if not p.old then W.tell("SKYSCRAPER! " .. s.name .. " opened the " .. b.name .. " with " .. p.look.floors .. " floors (architect: " .. n.name .. ").", true)
      else W.tell("The " .. b.name .. " in " .. s.name .. " grew to " .. p.look.floors .. " floors.") end
      if p.look.floors > (W.tallest and W.tallest.f or 0) then
        if W.tallest and W.tallest.name ~= b.name then W.tell("The " .. b.name .. " in " .. s.name .. " is now the tallest building in the world: " .. p.look.floors .. " floors!", true) end
        W.tallest = {f = p.look.floors, name = b.name, town = s.name}
      end
    elseif p.old then W.tell("The " .. BUILD[p.bp] .. " in " .. s.name .. " shines again" .. (p.look and p.look.floors > 2 and p.bp == "house" and (", now with " .. p.look.floors .. " floors") or "") .. ".")
    elseif p.bp == "landmark" then W.tell(s.name .. " finished its landmark: the " .. b.name .. "!", true)
    else W.tell("New building in " .. s.name .. ": " .. S.describe(p) .. " (builder: " .. n.name .. ").") end
    if p.bp == "townhall" then W.nationFrom(s) end
    S.level(s)
    return true, p.bp
  end
  S.ready(s)
  return true
end
local PROPS = {hut = {"barrel", "box", "chair"}, house = {"flower", "chair", "barrel"}, workshop = {"anvil", "barrel"}, market = {"box", "barrel", "table"},
  townhall = {"flower", "lamp"}, farm = {"barrel"}, school = {"table", "chair"}, library = {"chair", "lamp"}, hospital = {"bed"}, factory = {"barrel", "box"},
  castle = {"barrel"}, well = {"barrel"}, campfire = {"chair", "box"}, skyscraper = {"lamp", "flower"}, windmill = {"barrel"}}
function S.props(s, b)                          -- real objects from the game stand around the buildings
  local l = PROPS[b.bp]
  if not (l and CFG.PROPS and W.fancy) or P.used() > P.cap() - 30 then return end
  local d = U.dice((b.look and b.look.seed or 1) + 7)
  local c = 0
  for i, k in ipairs(l) do
    if IT.has(k) and c < 2 and d() < 0.75 then
      c = c + 1
      local x = b.x + (c == 1 and b.w * d(0.02, 0.2) or b.w * d(0.8, 0.98))
      local sl = {x = x, y = b.g, base = b.g, natural = k == "lamp" and 2.6 or 1.2, item = k, role = "prop", c = {1, 1, 1}, k = "prop", v = k, z = (b.back and -40 * b.back or 0) + 6, a = 1}
      b.blocks[#b.blocks + 1] = sl
      P.put(sl)
    end
  end
end
function S.describe(p)                         -- "house of granite bricks and oak wood"
  local a, seen = {}, {}
  for _, k in ipairs({"brick", "stone", "metal", "wood", "fiber"}) do
    if p.pref[k] and #a < 2 then a[#a + 1] = K.name(k, p.pref[k]) end
  end
  return BUILD[p.bp] .. (#a > 0 and " of " .. concat(a, " and ") or "")
end
function S.stop(s)                             -- a renovation is interrupted: keep both halves
  local p = s.project
  if not (p and p.old) then return end
  for _, sl in ipairs(p.old.blocks) do p.blocks[#p.blocks + 1] = sl end
  p.old.blocks = p.blocks
  S.wire(p.old)
  s.project, s.ready = nil, false
end
function S.level(s)
  local v = #s.blds
  local lv = v >= 10 and 4 or v >= 6 and 3 or v >= 3 and 2 or 1
  if lv > s.level then
    W.tell(s.name .. " is now a " .. ({"camp", "village", "town", "city"})[lv] .. "!", true)
  end
  s.level = lv
end
function S.raze(s, dir)                        -- an enemy breaks a part, its trimmings fall with it
  local b = s.blds[#s.blds]
  if not b then return false end
  if s.project and s.project.old == b then S.stop(s) end
  local c = 0
  for i = #b.blocks, 1, -1 do
    local sl = remove(b.blocks)
    sl.gone = true
    if sl.e then
      if c < 3 then P.crumble(sl.e, dir) else P.give(sl.e) end
      c = c + 1
    end
    if sl.cost then break end
  end
  S.wire(b)
  b.smoke = nil
  if #b.blocks == 0 then
    remove(s.blds)
    S.ruin(s, b)
    W.tell("A building was destroyed in " .. s.name .. ": " .. BUILD[b.bp] .. ".")
    S.level(s)
  end
  return true
end
function S.dye(s, only)                        -- repaint: new country, or only the lights
  local function dye(l)
    for _, sl in ipairs(l) do
      if sl.paint and ((only and (sl.glow or sl.lamp)) or (not only and (sl.tint or D.ROLE[sl.role].tint))) then
        sl.c = S.paint(s, sl)
        if sl.e then P.color(sl.e, sl.c, sl.a) end
      end
    end
  end
  for _, b in ipairs(s.blds) do dye(b.blocks) end
  if s.project then dye(s.project.blocks) end
end
function S.recolor(s)
  S.dye(s)
  for _, n in ipairs(W.npcs) do if n.home == s and n.ride and n.ride.parts then for _, p in ipairs(n.ride.parts) do P.drop(p) end n.ride.parts = nil end end
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then B.tint(n, U.shade(W.colorOf(s), 0.55)) end end
end
---- things that move: flames, mills, gears, flags, crops, smoke, lights at night
function S.anim(dt)
  if not W.fancy then return end
  local night = CFG.NIGHT and W.speed <= 10 and W.t % 120 > 72
  if night ~= (W.night or false) then
    W.night = night
    for _, s in ipairs(W.towns) do S.dye(s, true) end
  end
  W.frame = (W.frame or 0) + 1
  if W.frame % 2 == 0 then return end
  dt = dt * 2
  local t = A.now
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do
    if b.fly then
      b.fly = b.fly + dt * U.clamp(W.speed, 0.5, 3)
      if b.fly < 7 and W.frame % 3 == 0 then
        FX.add(b.x + 1.75 + (rnd() - 0.5) * 0.6, b.g + 0.6 + 1.1 * b.fly * b.fly, 0.45, 0.45, rnd() < 0.5 and {1, 0.7, 0.25} or {0.85, 0.85, 0.87}, (rnd() - 0.5) * 2, -1.5, 1.4, {a = 0.8, grow = 0.9, turn = 90, z = 15})
      end
      if b.fly > 24 then b.fly, b.landed = nil, 2 end
    elseif b.landed then b.landed = b.landed > 0 and b.landed - 1 or nil end
    for _, sl in ipairs(b.live or {}) do
      local e = sl.e
      if e then
        local k, ph = sl.anim, sl.phase or 0
        if k == "flame" then
          local f = s.pop > 0 and 0.75 + 0.35 * sin(t * 9 + ph * 2.1) or 0.15
          P.size(e, sl.w * (0.85 + 0.2 * sin(t * 7 + ph)), sl.h * f)
          A.setPos(e, sl.x, sl.y - sl.h * (1 - f) / 2)
          A.color(e, {1, 0.45 + 0.35 * abs(sin(t * 6 + ph)), 0.12}, 0.92)
        elseif k == "spin" then A.e(e, "rot", (ph + t * (s.pop > 0 and sl.turn or 0)) % 360)
        elseif k == "bob" then A.setPos(e, sl.x, sl.y + 0.12 * sin(t * 1.6)) A.e(e, "rot", (t * sl.turn) % 360)
        elseif k == "wave" then A.e(e, "rot", 5 * sin(t * 2.4 + sl.x))
        elseif k == "blade" then
          local a = (ph + t * 38) % 360
          local r = a / 57.29578
          local ca, sa, o = math.cos(r), sin(r), sl.side or 0
          A.setPos(e, sl.px + ca * sl.rad - sa * o, sl.py + sa * sl.rad + ca * o)
          A.e(e, "rot", a - 90)
        elseif k == "wave2" then A.setPos(e, sl.x + 0.06 * sin(t * 2), sl.y + 0.02 * sin(t * 3.1))
        elseif k == "blink" then
          local on = (t * 1.3 + sl.x) % 1 < 0.5
          if on ~= sl.on then sl.on = on A.color(e, on and (W.night and {1, 0.45, 0.3} or sl.c) or U.mul(sl.c, 0.45), sl.a) end
        elseif k == "lift" then A.setPos(e, sl.x, sl.y0 + (sl.y1 - sl.y0) * (0.5 - 0.5 * math.cos(t * 0.5 + sl.x)))
        elseif k == "rocket" then
          local f = b.fly
          if f then
            local up = min(80, 1.1 * f * f)
            A.setPos(e, sl.x, sl.y + up)
            if up >= 70 and not sl.hid then sl.hid = true A.color(e, sl.c, 0) end
          elseif sl.hid or b.landed then sl.hid = nil A.setPos(e, sl.x, sl.y) A.color(e, sl.c, sl.a) end
        elseif k == "crop" and W.frame % 21 == 0 then
          local g = 0.25 + 0.75 * ((W.t / 90 + ph) % 1)
          P.size(e, sl.w * (0.7 + 0.5 * g), sl.h * g)
          A.setPos(e, sl.x, sl.y - sl.h * (1 - g) / 2)
          A.color(e, U.mix({0.36, 0.58, 0.24}, sl.c, max(0, g * 1.6 - 0.6)))
        end
      end
    end
  end end
  W.puff = (W.puff or 0) + dt
  if W.puff > 0.45 and #W.towns > 0 then
    W.puff = 0
    local s = U.pick(W.towns)
    local b = #s.blds > 0 and U.pick(s.blds)
    if b and b.smoke and #b.smoke > 0 and s.pop > 0 then local q = U.pick(b.smoke) FX.smoke(b.x + q[1], b.g + q[2]) end
  end
end
function S.modern(s, ps)                       -- radio, robots and rockets
  if s.know.radio and s.nat and rnd() < 0.25 then
    for _, o in ipairs(W.towns) do
      if o ~= s and o.nat == s.nat then for t in pairs(s.know) do if not o.know[t] then o.know[t] = true break end end end
    end
  end
  if s.know.robot and W.fancy and s.stock.metal >= 3 and RB.of(s) < 2 and #RB.list < 6 and #ps >= 2 then RB.build(s) end
  for _, b in ipairs(s.blds) do
    if b.bp == "launchpad" and #ps > 0 and W.t - (b.lt or b.born) > (b.lt and 260 or 40) and not b.fly then
      b.lt, b.fly = W.t, 0
      local n = U.pick(ps)
      W.launches = (W.launches or 0) + 1
      W.tell("LIFTOFF! A rocket with " .. n.name .. " on board leaves " .. s.name .. ".", W.launches <= 2)
      M.remember(n, "space", "I flew into space", 6)
      if W.launches == 1 then
        W.tell(n.name .. " from space: \"I can see all our towns at once. From up here there are no borders.\"", true)
        for _, r in pairs(W.rel) do r.op = min(0.8, r.op + 0.25) end
      end
    end
  end
end
function S.tick(s, dt)
  s.stock.food = min(60, s.stock.food + S.sum(s, "food") * (S.has(s, "well") > 0 and 1.25 or 1) * GD.boost(s, "food") * dt)
  if S.has(s, "factory") > 0 and s.stock.ore >= 1 then
    s.fac = (s.fac or 0) + dt
    if s.fac > 12 then s.fac = 0 s.stock.ore = s.stock.ore - 1 s.stock.metal = s.stock.metal + 2 K.add(s, "metal", K.use(s, "ore", 1), 2) end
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
  S.modern(s, ps)
  if S.has(s, "school") > 0 then                -- everyone learns what the town knows
    for _, n in ipairs(ps) do
      for t in pairs(s.know) do if not n.know[t] then M.learnTech(n, t, "school") break end end
    end
  end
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
      local c = W.awaken(A.adopt(l).top, a, b)
      if c then S.join(c, s) W.tell("A child was born in " .. s.name .. ": " .. c.name .. " (family of " .. a.name .. ").") end
    end, nil, B.copy(a))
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
  r.st, r.since, r.cool = "peace", W.t, W.t + 420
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
        if ws then for k, v in pairs(s.stock) do local q = floor(v * 0.4) s.stock[k] = v - q ws.stock[k] = ws.stock[k] + q K.move(s, ws, k, q) end end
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
  local z = S.has(s, "market") + S.has(q, "market") > 0 and 3 or 2
  local n1, n2 = K.name(k1, K.local_(s, k1)), K.name(k2, K.local_(q, k2))
  s.stock[k1], q.stock[k1] = s.stock[k1] - z, q.stock[k1] + z
  q.stock[k2], s.stock[k2] = q.stock[k2] - z, s.stock[k2] + z
  K.move(s, q, k1, z) K.move(q, s, k2, z)
  r.op = U.clamp(r.op + 0.035, -1, 0.8)
  a.pol.trade, b.pol.trade = min(0.6, a.pol.trade + 0.02), min(0.6, b.pol.trade + 0.02)
  if rnd() < 0.3 then W.tell(a.name .. " and " .. b.name .. " traded " .. n1 .. " for " .. n2 .. ".") end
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
---------------------------------------------------------------- the crystal of knowledge
-- A diamond with a question mark, circled by seven symbols: fire, gear, eye, book, heart, star, bolt.
local CR = {parts = {}, x = 0, y = 0, spin = 0, open = 1, size = 1}
local GLYPH = {
  {{"..#..", ".##..", ".###.", "#####", ".###."}, {1.0, 0.45, 0.15}},
  {{".#.#.", "#####", ".#.#.", "#####", ".#.#."}, {0.75, 0.78, 0.85}},
  {{".....", ".###.", "#.#.#", ".###.", "....."}, {0.35, 0.95, 0.90}},
  {{"##.##", "#####", "##.##", "#####", "##.##"}, {0.45, 0.62, 1.0}},
  {{".#.#.", "#####", "#####", ".###.", "..#.."}, {1.0, 0.35, 0.50}},
  {{"..#..", "#####", ".###.", ".#.#.", "#...#"}, {1.0, 0.85, 0.25}},
  {{"..##.", ".##..", "####.", "..##.", ".##.."}, {0.75, 0.45, 1.0}},
}
local QUESTION = {".###.", "#...#", "....#", "..##.", "..#..", ".....", "..#.."}
local function runs(rows, cell, f)               -- a small picture made of strips
  for r, s in ipairs(rows) do
    local a = 1
    while a <= #s do
      if s:sub(a, a) == "#" then
        local b = a
        while s:sub(b + 1, b + 1) == "#" do b = b + 1 end
        f((a + b) / 2 * cell - (#s + 1) / 2 * cell, ((#rows + 1) / 2 - r) * cell, (b - a + 1) * cell, cell)
        a = b + 1
      else a = a + 1 end
    end
  end
end
function CR.build(x, y)
  CR.x, CR.y, CR.spin, CR.open, CR.size, CR.parts = x, y, 0, 1, 1, {}
  local function put(p) p.x, p.y, p.a, p.rot = x, y, p.a or 1, p.r CR.parts[#CR.parts + 1] = p P.put(p) end
  if W.fancy == false then                       -- blocks can't be resized here: a turned block and seven small stars
    put({u = 0, v = 0, w = 1, h = 1, r = 45, z = 60, c = {0.6, 0.35, 0.98}})
    for g, d in ipairs(GLYPH) do put({u = 0, v = 0, w = 1, h = 1, r = 45, z = 62, c = d[2], glyph = g}) end
    return
  end
  local W0, H0, n = 0.8, 1.3, CFG.DETAIL >= 2 and 10 or 7
  for i = 0, n - 1 do                            -- two facets: light on the left, deep on the right
    local v = -H0 + (i + 0.5) * 2 * H0 / n
    local hw = W0 * (1 - abs(v) / H0) + 0.02
    local k = (v + H0) / (2 * H0)
    put({u = -hw / 2, v = v, w = hw, h = 2 * H0 / n + 0.01, z = 60, c = {0.55 + 0.25 * k, 0.30 + 0.35 * k, 0.98}})
    put({u = hw / 2, v = v, w = hw, h = 2 * H0 / n + 0.01, z = 60, c = {0.36 + 0.2 * k, 0.12 + 0.25 * k, 0.78}})
  end
  local L = sqrt(W0 * W0 + H0 * H0)
  local a = U.deg(W0, H0)
  for s = -1, 1, 2 do for t = -1, 1, 2 do put({u = s * W0 / 2, v = t * H0 / 2, w = L + 0.06, h = 0.07, r = -s * t * a, z = 61, c = {0.93, 0.85, 1}}) end end
  put({u = -0.27, v = 0.42, w = 0.34, h = 0.06, r = a, z = 61, c = {1, 1, 1}, a = 0.8})
  runs(QUESTION, 0.15, function(u, v, w, h) put({u = u, v = v, w = w + 0.01, h = h + 0.01, z = 63, c = {1, 1, 1}}) end)
  for g, d in ipairs(GLYPH) do
    runs(d[1], 0.1, function(u, v, w, h) put({u = u, v = v, w = w + 0.01, h = h + 0.01, z = 62, c = d[2], glyph = g}) end)
  end
end
function CR.draw(dt, speed)                      -- open 1: symbols on their orbit, 0: inside the crystal
  CR.spin = CR.spin + dt * speed
  CR.t = (CR.t or 0) + dt
  local beat = speed > 1 and 1 + 0.03 * sin(CR.t * 5) or 1
  for _, p in ipairs(CR.parts) do
    if p.e then
      local k, x, y, z = CR.size * beat, CR.x, CR.y, p.z
      if p.glyph then
        local a = CR.spin + p.glyph * 0.897598      -- a seventh of a circle
        local deep = sin(a)
        local R = 2.1 * CR.open
        x, y = x + R * math.cos(a), y + 0.55 * CR.open * deep + 0.1 * sin(CR.t * 3 + p.glyph)
        k = (0.95 - 0.25 * deep) * (0.25 + 0.75 * CR.open)
        z = deep > 0 and 55 or 65
        if z ~= p.zNow then p.zNow = z A.e(p.e, "order", z) end
        if CR.open < 0.05 then k = 0.05 end
      end
      k = floor(k * 40 + 0.5) / 40               -- resize only when it is visible
      A.setPos(p.e, x + p.u * k, y + p.v * k)
      if k ~= p.k then p.k = k P.size(p.e, p.w * k, p.h * k) end
    end
  end
end
function CR.clear() for _, p in ipairs(CR.parts) do P.drop(p) end CR.parts = {} end

---------------------------------------------------------------- the burst of light
-- No smoke and no fire: a blinding light with rays and sparks in the colors of the seven symbols, then a ring of
-- light that races over the whole map like the shock wave of a nuclear bomb. It touches nobody's body,
-- it only wakes up the minds it passes through.
local BL = {list = {}, r = 0}
local function piece(o)
  o.x, o.y, o.w, o.h, o.a, o.rot = BL.x, BL.y, 0.3, 0.3, 1, o.rot or 0
  BL.list[#BL.list + 1] = o
  P.put(o)
end
function BL.start(x, y)
  BL.x, BL.y, BL.t, BL.r, BL.on = x, y, 0, 0, true
  BL.max = CFG.WORLD_R * 2 + 12
  local rich = CFG.DETAIL >= 2 and W.fancy ~= false
  local light = {{1, 1, 1}, {1, 0.96, 0.80}, {0.93, 0.88, 1}}
  for i = 0, 3 do piece({kind = "flash", rot = i * 22.5, z = 80, c = {1, 1, 1}}) end          -- four turned squares make a disc
  if W.fancy ~= false then
    for i = 0, 2 do for q = 0, 3 do piece({kind = "glow", i = i, rot = q * 22.5 + i * 7, z = 72 - i, c = light[i + 1]}) end end
    local n = rich and 16 or 10
    for i = 0, n - 1 do piece({kind = "ray", an = i * 2 * math.pi / n + 0.1, long = i % 2 == 0 and 1 or 0.62, z = 69, c = light[i % 3 + 1]}) end
  end
  for i = 0, rich and 27 or 13 do                 -- the seven symbols fly out again as sparks
    piece({kind = "spark", an = i * 2.39996, v = 6 + 9 * ((i * 0.618) % 1), rot = 45, z = 78, c = U.mix(GLYPH[i % 7 + 1][2], {1, 1, 1}, 0.25)})
  end
  local n = W.fancy == false and 16 or rich and 36 or 24
  for i = 0, n - 1 do piece({kind = "ring", an = i * 2 * math.pi / n, n = n, late = 0, z = 75, c = {0.95, 0.98, 1}}) end
  if rich then for i = 0, 23 do piece({kind = "ring", an = i * 2 * math.pi / 24, n = 24, late = 0.16, z = 74, c = {0.80, 0.70, 1}}) end end
  for s = -1, 1, 2 do for i = 0, 2 do piece({kind = "ground", s = s, i = i, z = 73, c = {1, 0.98, 0.88}}) end end
end
function BL.shake(dt)                            -- small steps that add up to nothing
  if not CFG.SHAKE then return end
  local want = BL.t < 1.1 and 0.35 * (1 - BL.t / 1.1) or 0
  local sx, sy = want * sin(BL.t * 71), want * sin(BL.t * 57 + 1)
  local ox, oy = BL.sx or 0, BL.sy or 0
  if sx ~= ox or sy ~= oy then
    local x, y = xy(A.m("campos"))
    if x then A.m("camset", x + sx - ox, y + sy - oy) end
    BL.sx, BL.sy = sx, sy
  end
end
local function radius(t) return min(BL.max, CFG.WAVE * t * (0.7 + 0.3 * min(1, t))) end
function BL.tick(dt)
  if not BL.on then return end
  BL.t = BL.t + dt
  local t = BL.t
  BL.r = radius(t)
  BL.shake(dt)
  for i = #BL.list, 1, -1 do
    local p = BL.list[i]
    local k, x, y, w, h, rot, a, done = p.kind, BL.x, BL.y, 1, 1, p.rot, 0, nil
    if k == "flash" then                         -- fills the screen for a moment
      local q = t / 0.8
      w = 2 + 24 * sqrt(min(1, q))
      h, a, done = w, max(0, 1 - q * q), q >= 1
    elseif k == "glow" then                      -- soft light that stays a little longer
      local q = t / 2.4
      w = (3.5 + p.i * 4) * (0.6 + 0.6 * sqrt(min(1, q)))
      h, rot, a, done = w, p.rot + t * (p.i % 2 == 0 and 18 or -18), (0.34 - 0.09 * p.i) * max(0, 1 - q), q >= 1
    elseif k == "ray" then
      local q = t / 1.7
      local an = p.an + t * 0.25
      local r1, r2 = 9 * q, 3 + 20 * p.long * sqrt(min(1, q * 1.4))
      w = max(0.2, r2 - r1)
      x, y = x + math.cos(an) * (r1 + r2) / 2, y + sin(an) * (r1 + r2) / 2
      h, rot, a, done = 0.42 * (1.1 - min(1, q)), an * 57.29578, 0.8 * max(0, 1 - q), q >= 1
    elseif k == "spark" then
      local q = t / 2.6
      local d = p.v * (1 - (1 - min(1, q)) ^ 2)
      x, y = x + math.cos(p.an) * d, max(W.groundAt(x) + 0.15, y + sin(p.an) * d - 1.6 * t * t * 0.5)
      w = 0.34 * (1 - 0.6 * min(1, q))
      h, rot, a, done = w, 45 + t * 200, max(0, 1 - q * q), q >= 1
    elseif k == "ring" then
      local r = radius(max(0, t - p.late))
      x, y = x + r * math.cos(p.an), y + r * sin(p.an)
      rot = p.an * 57.29578 + 90
      w, h = 2 * math.pi * r / p.n * 1.12 + 0.1, 0.45 + min(1.5, r * 0.06)
      a, done = max(0, 0.9 - 0.7 * r / BL.max) * (p.late > 0 and 0.6 or 1), r >= BL.max
      if y < W.groundAt(x) - 1.5 then a = 0 end          -- the part below the ground
    else                                         -- light that runs along the ground with the wave
      local r = max(0, BL.r - 0.6 - p.i * 1.6)
      x = x + p.s * r
      w, h = 2.4 + p.i * 0.8, 0.5 - p.i * 0.1
      y, a, done = W.groundAt(x) + h / 2, 0.6 * max(0, 1 - r / BL.max) * (1 - p.i * 0.25), BL.r >= BL.max
    end
    if done then P.drop(p) remove(BL.list, i)
    elseif p.e then
      A.setPos(p.e, x, y) A.e(p.e, "rot", rot)
      P.size(p.e, w, h)
      A.color(p.e, p.c, a)
    end
  end
  if #BL.list == 0 and BL.r >= BL.max then BL.on = false end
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
  local d = {v = 1, t = W.t, uid = W.uid, tech = W.tech, chron = W.chron, creator = W.creator, wars = W.warsEver, lands = W.lands, tallest = W.tallest, launches = W.launches, firsts = W.firsts, npcs = {}, towns = {}, nats = {}}
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      local o = {home = n.home and n.home.id, tools = {}}
      for _, k in ipairs(KEEP) do o[k] = n[k] end
      if n.ride then o.ride = {kind = n.ride.kind, g = n.ride.g, m = n.ride.m, name = n.ride.name, x = n.ride.x} end
      if n.home then                              -- shared knowledge is stored with the town, so the save stays short
        for k in pairs(n.tried) do n.home.tried[k] = true end
        o.tried = {}
      end
      for u, t in pairs(n.tools) do o.tools[u] = {kind = t.kind, p = t.p, name = t.name, far = t.far, g = t.g, m = t.m} end
      d.npcs[#d.npcs + 1] = o
    end
  end
  for _, s in ipairs(W.towns) do
    local o = {id = s.id, name = s.name, x = s.x, l = s.l, r = s.r, stock = s.stock, mix = s.mix, know = s.know, tried = s.tried, design = s.design,
      col = s.col, nat = s.nat and s.nat.id, born = s.born, renewed = s.renewed, style = s.style, gadgets = s.gadgets, plan_ = s.plan_, ext = s.ext, level = s.level, blds = {}, ruins = s.ruins}
    for _, b in ipairs(s.blds) do 
      local m = {}
      for _, sl in ipairs(b.blocks) do if sl.role ~= "prop" then m[#m + 1] = sl.k .. "." .. (sl.v or "") end end
      if s.project and s.project.old == b then m = {} end      -- in the middle of a renovation: comes back whole
      o.blds[#o.blds + 1] = {bp = b.bp, x = b.x, w = b.w, look = b.look, born = b.born, back = b.back, name = b.name, m = concat(m, ",")}
    end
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
  W.t, W.uid, W.tech, W.chron, W.creator, W.warsEver, W.lands = d.t, d.uid, d.tech, d.chron, d.creator, d.wars, d.lands
  local nat, town = {}, {}
  for _, c in ipairs(d.nats) do nat[c.id] = c W.nations[#W.nations + 1] = c end
  for _, s in ipairs(d.towns) do
    town[s.id] = s
    s.nat, s.pop = nat[s.nat], 0
    W.towns[#W.towns + 1] = s
    local old = s.blds
    s.blds = {}
    s.mix = s.mix or {}
    for _, b in ipairs(old) do
      if W.fancy and not b.look then b.look = D.look(s, b.bp) end
      if W.fancy or PLAN[b.bp].rows then
        local nb = {bp = b.bp, x = b.x, w = b.w, look = b.look, born = b.born, back = b.back, name = b.name, blocks = {}, g = W.groundAt(b.x + b.w / 2)}
        s.blds[#s.blds + 1] = nb
        local mats = {}
        for q in (b.m or ""):gmatch("[^,]+") do mats[#mats + 1] = q end
        local groups, _, count, smoke = S.blueprint(b.bp, b.look)
        nb.smoke = smoke
        for _, g in ipairs(groups) do for _, part in ipairs(g) do
          local i = #nb.blocks + 1
          if i <= #mats or #mats == 0 then        -- a damaged building comes back damaged
            local kind, v = (mats[i] or ""):match("^(%a+)%.(%a*)$")
            if not kind then kind = D.ROLE[part.role].mats[#D.ROLE[part.role].mats] end
            if not v or v == "" then v = K.local_(s, kind) end
            local sl = S.slot(s, nb, part, kind, v)
            nb.blocks[i] = sl
            P.put(sl)
          end
        end end
        S.props(s, nb)
        S.wire(nb)
      end
    end
  end
  for k, r in pairs(d.rel) do
    r.a, r.b = nat[r.a], nat[r.b]
    if r.a and r.b then W.rel[k] = r end
  end
  W.tallest, W.launches, W.firsts = d.tallest, d.launches, d.firsts
  W.savedNpcs, W.savedTowns, W.savedNats = d.npcs, town, nat
end

---------------------------------------------------------------- awakening
W.tech, W.arms, W.sleep = {}, {}, {}
function W.checkEra()
  local e = W.era()
  if e > (W.lastEra or 1) then W.lastEra = e W.tell("The " .. ERAS[e] .. " has begun!", true) end
end
function W.awaken(e, pa, pb)
  if not A.valid(e) then return end
  local n = {}
  B.attach(n, e)
  n.own = A.mine[n.body.key] or A.mine[A.key(e)] or A.mine[A.key(n.root)]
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
    n.ride = old.ride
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
    else M.remember(n, "cube", "a wave of light went through me and I began to think", 6) end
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
  for _, b in ipairs(W.sleep) do local bx, by = A.pos(b.core) if bx and abs(bx - x) < 1.6 and abs(by - y) < 2.6 then return true end end
end
function W.notice(b)                             -- a body: it sleeps until the wave of knowledge reaches it
  if W.seen[b.key] then return end
  for k in pairs(b.keys) do W.seen[k] = true end
  W.seen[b.key] = true
  if #W.npcs + #W.sleep < max(70, CFG.MAX_NPCS) then W.sleep[#W.sleep + 1] = b end
end
function W.discover()                            -- find the NPCs, materials and weapons in the scene
  local wired = A.list(try(IN.npcs))
  for _, e in ipairs(wired) do if not W.seen[A.key(e)] then W.notice(A.adopt({e})) end end
  local list = A.scan()
  for _, e in ipairs(list) do
    local k = A.key(e)
    if not W.seen[k] and A.mine[k] then W.seen[k] = true end
    if not W.seen[k] and not A.tplKey[k] then
      local b, key = A.body(e)
      local id = A.id(e)
      if b then
        if A.mine[key] then W.seen[key] = true
        elseif id ~= nil and not A.anon or not W.closeTo(b.core) then W.notice(b)
        else for q in pairs(b.keys) do W.seen[q] = true end end
      elseif A.bodies[key] == false then         -- surely not alive
        W.seen[k] = true
        local nm = A.name(e)
        local x = A.pos(e)
        local c = A.classify(nm)
        if id ~= nil and not A.anon and x and c and CFG.SALVAGE and key == k and abs(x - W.cx) < CFG.WORLD_R then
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
  if #W.npcs + #W.sleep == 0 and #list > 3 then for _, b in ipairs(A.gather(list)) do W.notice(b) end end
end
function W.model()                               -- somebody whose body can be copied
  local b = W.sleep[1] or W.npcs[1] and W.npcs[1].body
  return b and {id = A.id(b.top) or b.top, e = b.top} or nil
end
function W.newcomer(x, y, cb)                    -- one more body
  A.spawn("human", x, y, function(l) cb(l and l[1] and A.adopt(l) or nil) end, nil, W.model())
end
function W.rouse()                               -- the wave has passed through someone: they begin to think
  for i = #W.sleep, 1, -1 do
    local b = W.sleep[i]
    if not A.valid(b.core) then remove(W.sleep, i)
    else
      local x, y = A.pos(b.core)
      local d = x and BL.on and sqrt((x - BL.x) ^ 2 + (y - BL.y) ^ 2) or 0
      if x and (not BL.on or d <= BL.r or BL.r >= BL.max) then
        remove(W.sleep, i)
        local hp = A.e(b.core, "hp")
        if not (type(hp) == "number" and hp <= 0) then
          local n = W.awaken(b.top)
          if n then
            W.woke = (W.woke or 0) + 1
            if W.woke <= 40 then n.reply = {k = W.restored and "recall" or "wake", v = {}, t = A.now + 0.5 + (W.woke % 8) * 0.8} end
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

---------------------------------------------------------------- the crystal rises, bursts, and the wave starts
local Q = {st = "sleep", t = 0, up = 0}
function Q.go()                                  -- somebody touched it: remembered even if the crystal isn't there yet
  if Q.st ~= "ready" or Q.want then return end
  Q.want = A.now
  A.log("[cube] 3/4 started")
end
function Q.rise()
  Q.st, Q.t = "rise", 0
  if Q.e and A.valid(Q.e) then A.e(Q.e, "collide", false) A.e(Q.e, "freeze", true) A.color(Q.e, {0, 0, 0}, 0) end
  W.fill()
  W.tell("The Crystal of Knowledge awakens...")
end
function Q.make()                                -- the crystal and the invisible core that can be touched
  if Q.asked or not IT.plain then return end
  Q.asked = true
  P.take(Q.x, Q.y, {0.7, 0.4, 1}, function(e)
    A.log("[cube] 2/4 " .. (e and "crystal made of " .. tostring(ALIAS.block[A.alias.block.i] or "the wired object") or "no object can be spawned, the crystal stays invisible"))
    if Q.st ~= "ready" then if e then P.give(e) end return end
    if e and not Q.e then
      P.size(e, 1.3, 1.9)
      A.e(e, "freeze", false) A.e(e, "collide", true) A.color(e, {0.7, 0.4, 1}, 0.02)
      Q.e, Q.own = e, true
    elseif e then P.give(e) end
    if e then CR.build(Q.x, Q.y) else Q.none = true end
  end)
end
function Q.shown()                               -- are nearly all parts of the crystal there?
  local c = 0
  for _, p in ipairs(CR.parts) do if p.e then c = c + 1 end end
  return #CR.parts > 0 and c >= #CR.parts * 0.95
end
function Q.tick(dt)
  if Q.st == "done" or Q.st == "sleep" then return end
  Q.t = Q.t + dt
  local e = Q.e
  if Q.st == "ready" then
    Q.make()
    if Q.t > 2 then W.fill() end
    if e and A.valid(e) then                     -- touching or moving the core starts everything
      local x, y = A.pos(e)
      if Q.own then
        if Q.lx and x and abs(x - Q.lx) > 0.1 then Q.go() end
        A.setPos(e, Q.x, Q.y) A.setVel(e, 0, 0)
        Q.lx = Q.x
      else
        if x then Q.x, Q.y = x, y end            -- the player's own object: the crystal follows it
        if A.e(e, "active") == true then if Q.wasOff then Q.go() end else Q.wasOff = true end
      end
    end
    if num("start") > 0 then Q.go() end
    CR.x, CR.y = Q.x, Q.y + 0.12 * sin(Q.t * 1.8)
    CR.draw(dt, 0.9)
    -- wait for the crystal, but never for long: the minds matter more than the picture
    if Q.want and (Q.shown() or Q.none or A.now - Q.want > 5) then Q.rise() end
  elseif Q.st == "rise" then                     -- up it goes, the symbols circle faster and faster
    local k = min(1, Q.t / CFG.RISE_TIME)
    Q.up = CFG.RISE * k * k * (3 - 2 * k)
    CR.x, CR.y, CR.open = Q.x, Q.y + Q.up, 1 + 0.15 * k
    CR.draw(dt, 1.2 + 9 * k * k)
    if k >= 1 then Q.st, Q.t = "snap", 0 end
  elseif Q.st == "snap" then                     -- suddenly they shoot into the crystal
    local k = min(1, Q.t / 0.35)
    CR.open, CR.size = 1.15 * (1 - k * k), 1 - 0.15 * k + 0.45 * k * k * k
    CR.draw(dt, 12)
    if k >= 1 then
      Q.st = "done"
      CR.clear()
      if e then if Q.own then P.give(e) else A.destroy(e) end end
      W.level()
      BL.start(Q.x, Q.y + Q.up)
      W.wake()
    end
  end
end

---------------------------------------------------------------- speed bar
local H = {lv = 3, seg = {}, kx = nil}
function H.build()
  H.on = true
  for i = 1, #CFG.SPEEDS do
    P.take(W.cx, (W.gy or 0) + CFG.BAR_UP, {0.2, 0.2, 0.22}, function(e)
      if not e then return end
      P.size(e, 0.6, 0.35) A.e(e, "order", 40)
      H.seg[i] = e H.dirty = true
    end)
  end
  P.take(W.cx, (W.gy or 0) + CFG.BAR_UP, {1, 1, 1}, function(e)
    if not e then return end
    P.size(e, 0.45, 0.8) A.e(e, "order", 41)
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
  local gap = W.fancy and 0.68 or W.bs * 1.05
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
  {{"invent", "tool", "weapon", "design", "machine", "car", "plane", "tower", "skyscraper"}, "invent"}, {{"learn", "discover", "research", "try"}, "experiment"},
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
function W.level()                              -- the ground is where most of the sleepers stand
  local lows = {}
  for _, b in ipairs(W.sleep) do if A.valid(b.core) then local t = {} B.attach(t, b.top) lows[#lows + 1] = t.y - t.foot end end
  table.sort(lows)
  if #lows > 0 then W.gy = lows[floor(#lows / 2) + 1] end
end
function W.fill()                                -- too few NPCs in the scene? then some more of the same kind arrive
  if W.filled then return end
  W.filled = true
  if not IT.ok then IT.step, IT.done = nil, nil IT.load() end      -- the list may not have been ready when the chip started
  W.discover()
  for i = 1, CFG.MIN_NPCS - #W.sleep do
    local side = i % 2 == 0 and 1 or -1
    W.newcomer(W.cx + side * (6 + (i % 4) * 2.2 + (i > 4 and 6 or 0)), W.gy + 1.8, function(b) if b then W.notice(b) end end)
  end
end
function W.wake()
  W.awake, W.wokeT = true, A.now
  A.log("[cube] 4/4 the wave is running, NPCs found: " .. #W.sleep .. " (" .. (A.how or "?") .. ")")
  local d = Z.read(str("load")) or Z.read(A.m("getvar", "cube_of_knowledge"))
  if d then local ok, err = pcall(Z.world, d) if not ok then A.log("could not read the save: " .. tostring(err)) end end
  W.restored = d and true or nil
  W.discover()
  for i = #W.sleep + 1, W.savedNpcs and #W.savedNpcs or 0 do          -- everyone from the save gets a body
    W.births = (W.births or 0) + 1
    local x = W.savedNpcs[i].x or W.cx
    W.newcomer(x, W.groundAt(x) + 1.6, function(b)
      W.births = W.births - 1
      if b then W.notice(b) end
    end)
  end
  W.seedNodes()
  H.build()
  H.setLevel(3)
  W.tell(d and "The minds have returned. Everyone remembers the past." or "The crystal burst into light! A wave of knowledge races across the world, and everyone it touches begins to think.", true)
end
function W.setup()
  if W.ready then return end
  W.ready = true
  for k, v in pairs(try(function() return CUBE_CFG end) or {}) do if CFG[k] ~= nil then CFG[k] = v end end      -- settings from the main chip
  A.tplKey = {}
  IT.load()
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
    A.seed(try(IN.cube))
    y = y + 1.4                                   -- the crystal floats above the ground, the object is hidden inside it
    A.setPos(cube, x, y) A.e(cube, "freeze", true)
    Q.e, Q.own, Q.x, Q.y = cube, false, x, y
    A.color(cube, {1, 1, 1}, 0)
  else Q.x, Q.y = W.cx, W.gy + 2.4 end
  Q.st, Q.t = "ready", 0
  A.log("[cube] 1/4 the code is running, " .. #IT.names .. " objects known. Activate the chip or move the crystal")
end
function W.settle(dt)                            -- new wanderers arrive when few people are left
  local alive = 0
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then alive = alive + 1
    elseif A.now - n.deadT > 25 then
      if n.own or not A.valid(n.root) then if A.valid(n.root) then B.destroy(n) end remove(W.npcs, i) end
    end
  end
  W.alive = alive
  W.wander = (W.wander or 0) + dt
  if CFG.MIN_NPCS > 0 and alive + (W.births or 0) < CFG.MIN_NPCS and W.wander > (alive < 4 and 40 or 100) then
    W.wander = 0
    W.births = (W.births or 0) + 1
    W.newcomer(W.cx + (rnd() - 0.5) * 30, W.groundAt(W.cx) + 1.8, function(b)
      W.births = W.births - 1
      if b then for q in pairs(b.keys) do W.seen[q] = true end end
      local n = b and W.awaken(b.top)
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
  RB.step(dt)
  for i = #W.towns, 1, -1 do S.tick(W.towns[i], dt) end
  W.dipT = (W.dipT or 0) + dt
  if W.dipT > 12 then W.dipT = 0 W.diplomacy() end
  W.settle(dt)
end
function W.tick(dt)
  W.rouse()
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
  FX.tick(dt)
  S.anim(dt)
  RB.draw()
  P.sweep()
  if A.now - (W.scanT or -9) > 3 then W.scanT = A.now W.discover() W.fixNodes() W.fixTowns() end
  if A.now - (W.saveT or A.now) > CFG.AUTOSAVE then W.saveT = A.now Z.save() end
  W.saveT = W.saveT or A.now
  if not W.debug and W.wokeT and A.now - W.wokeT > 15 then
    local kinds = {}
    for k in pairs(A.kinds or {}) do kinds[#kinds + 1] = k end
    table.sort(kinds)
    W.debug = "NPCs: " .. #W.npcs .. " (" .. concat(kinds, ", ") .. "), found by " .. (A.how or "?") .. ", walking by " ..
      (W.wayKnown and B.WAYS[W.way] or "?") .. " | OBJECTS: " .. IT.report() .. " | " .. A.report() .. (W.err and " | ERROR: " .. W.err or "")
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
      for _, sl in ipairs(nd.ents) do sl.y = g + sl.dy if sl.e then A.setPos(sl.e, sl.x, sl.y) end end
    end
  end
end
function W.fixTowns()                            -- buildings too
  local function fit(b)
    local g = b.g and W.ground[floor((b.x + b.w / 2) / 3)]
    if not g or abs(g - b.g) < 0.2 then return end
    for _, sl in ipairs(b.blocks) do
      sl.y = sl.y + g - b.g
      if sl.py then sl.py = sl.py + g - b.g end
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
  else outputs.string.status = "The Crystal of Knowledge is waiting: interact with it" end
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
  guard(IT.work)
  guard(A.pump)
  guard(A.look, W.awake and 25 or 80)
  guard(Q.tick, dt)
  guard(BL.tick, dt)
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
try(function() CUBE_TEST(W, M, CFG, P, {D = D, TL = TL, NL = NL, K = K, S = S, FX = FX, A = A, VH = VH, ST = ST, RB = RB, GD = GD, B = B, X = X, Q = Q, CR = CR, BL = BL, IT = IT}) end)       -- only for the test scene; does nothing in the game
