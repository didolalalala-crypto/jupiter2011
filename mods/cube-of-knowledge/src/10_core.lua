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
