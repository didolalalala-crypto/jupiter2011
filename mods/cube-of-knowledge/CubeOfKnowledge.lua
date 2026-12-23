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
  MAX_NPCS   = 14,    -- highest population births can reach
  MAX_BLOCKS = 700,  -- total parts for buildings, tools, resources and the bar
  WORLD_R    = 42,    -- livable area on each side of the center (meters)
  RISE       = 2.4,   -- how many meters the crystal rises
  RISE_TIME  = 2.6,   -- seconds until the symbols shoot into it
  WAVE       = 20,    -- speed of the shock wave (meters per second)
  SHAKE      = true,  -- the camera trembles during the burst of light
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
function U.split(s) local l = {} for w in s:gmatch("[^|]+") do l[#l + 1] = w end return l end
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
  ticks = 0, now = 0, order = {"block", "human", "mat_nice"}, step = 1 / CFG.TPS
}

local ENT_NAMES = {
  valid = {"isValid"}, pos = {"getPosition"}, setpos = {"setPosition"}, vel = {"getVelocity", "getLinearVelocity"}, setvel = {"setVelocity"}, force = {"addForce"}, color = {"setColor"},
  freeze = {"freeze"}, collide = {"setCollisionEnabled"}, rot = {"setRotation", "setAngle"}, scale = {"setScale"}, name = {"getName"}, id = {"getId", "getID", "getEntityId"},
  root = {"getRoot"}, parent = {"getParent"}, kids = {"getChildren"}, size = {"getSize", "getBaseSize"}, bounds = {"getBounds", "getColliderBounds"}, spin = {"setAngularVelocity"}, hp = {"getHealth"}, sethp = {"setHealth"},
  kill = {"kill", "die"}, alive = {"isAlive"}, order = {"setSortingOrder", "setOrderInLayer", "setOrder", "setLayer"}, destroy = {"destroy", "remove", "delete", "despawn"},
}
local MOD_NAMES = {
  create = {"spawn", {"create"}}, clone = {"spawn", {"clone"}}, gone = {"spawn", {"destroy", "remove", "delete", "despawn"}}, items = {"spawn", {"getItems"}},
  dt = {"env", {"getDeltaTime", "deltaTime"}}, campos = {"camera", {"getPosition"}}, camset = {"camera", {"setPosition"}}, camsize = {"camera", {"getZoom"}},
  all = {"entity", {"all"}}, find = {"entity", {"find"}}, chippos = {"chip", {"getPosition"}}, chipent = {"chip", {"getEntity", "getSelf", "getEntityId", "getId"}},
}
local function try(f, ...)
  local ok, a, b, c, d = pcall(f, ...)
  if ok then return a, b, c, d end
  return nil                                     -- some Lua versions tell "nothing" from nil
end
local GLOBALS = {
  spawn  = try(function() return spawn end),   env   = try(function() return env end),
  camera = try(function() return camera end),  entity = try(function() return entity end),
  chip   = try(function() return chip end),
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
  return nil
end
function A.m(key, ...)
  local d = MOD_NAMES[key]
  local g = GLOBALS[d[1]]
  if g == nil then return nil end
  local ok, a, b, c = attempt(A.mod, key, d[2], g, plain, ...)
  if ok then return a, b, c end
  return nil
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
  if id ~= nil then return id or nil end
  id = A.e(e, "id")
  if id == nil then for _, f in ipairs({"id", "ID", "entityId", "_id"}) do
    local v = try(field, e, f)
    if type(v) == "number" or type(v) == "string" then id = v break end
  end end
  if id == nil then                              -- an object without relatives is its own root, and roots have numbers
    local r = A.e(e, "root")
    if type(r) == "number" and A.e(e, "parent") == nil and A.has("parent") then id = r end
  end
  A.idOf[e] = id or false
  if id ~= nil and A.byId[id] == nil then A.byId[id] = e end
  return id
end
function A.key(e) return A.id(e) or e end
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
  human = U.split("human|Human|melon|Melon|living_human|living_melon|pumpkin|corn"),
  block = U.split("crate_wood|crate|Crate|crate_metal|brick|barrel|box|wooden_box"), mat_nice = U.split("plastic_plate|snow_block|block_snow|plastic_block|block_plastic|block_concrete"),
  axe = {"axe", "Axe"}, hammer = {"hammer", "Hammer"}, sword = {"sword", "Sword", "katana"},
  spear = {"spear", "Spear"}, pickaxe = {"pickaxe", "Pickaxe"}, bow = {"bow", "Bow", "crossbow"},
  cannon = {"cannon", "Cannon"},
}
function A.spawn(kind, x, y, cb, arg, src)
  local rq = {kind = kind, x = x, y = y, cb = cb, arg = arg, n = 0, src = src}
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
  if rq.ai ~= 0 or st.cok then
    rq.n = rq.n + 1
    if rq.n < 3 then insert(A.q, 1, rq) else finish(rq, nil) end       -- once more, it may have been bad luck
    return
  end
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
local W, P                                      -- the world and the parts, see below
---- Nobody knows the exact names of the game's objects, so they are tried out: always one at a time, because a wrong
---- name can spoil everything else that is asked for at the same moment. What is needed most comes first.
function A.state(kind) local st = A.alias[kind] or {i = 1} A.alias[kind] = st return st end
local function judge(t, l)                       -- did the object appear, and is it any good?
  local st, e = A.state(t.kind), l[1]
  local ok = e and A.valid(e) and not st.ok and (t.kind == "human" or P.prove(t.kind, e))
  A.log("[cube] object " .. ALIAS[t.kind][t.i] .. (ok and ": ok" or e and ": no use" or ": no answer"))
  if ok then st.ok, st.i, st.dead = true, t.i, nil if t.kind == "human" then st.spare = l end return end
  if e then A.destroy(e) end
  if not st.ok and st.i == t.i then st.i = t.i + 1 end
end
function A.trials()
  local t = A.trial
  if t then
    if not t.l and A.now - t.t < 1.6 then return end
    A.trial = nil
    judge(t, t.l or {})
    return
  end
  for n = 1, 30 do for k = 1, n < 30 and 3 or #A.order do      -- take turns between the three that matter most, then the others
    local kind = A.order[k]
    local st, names, rq = A.state(kind), ALIAS[kind], nil
    if kind == "human" then for _, q in ipairs(A.q) do if q.kind == kind and not q.src then rq = q end end end
    if names and not st.ok and not st.dead and (st.i <= n or n == 30) and (rq or kind ~= "human") then
      local nm = names[st.i]
      if not nm then st.dead = true
      else
        t = {trial = true, kind = kind, i = st.i, t = A.now}
        A.trial = t
        local rid = A.m("create", nm, rq and rq.x or W.cx, rq and rq.y or W.gy + 14)        -- out of sight
        if type(rid) == "number" or type(rid) == "string" then t.l = A.early[rid] A.early[rid] = nil if not t.l then A.wait[rid] = t end
        else t.l = {A.wrap(rid)} end
        if t.l then mark(t.l) end
        return true
      end
    end
  end end
end
local function issue(rq)
  local st = A.state(rq.kind)
  if st.busy then return false end               -- copying is not proven yet, wait in line
  local rid
  local src = rq.src
  if src and not A.noClone and A.valid(src.e) then       -- copy a body that is already there
    st.mode = st.mode or 1
    if st.mode > 2 then A.noClone = true return issue(rq) end
    rid = A.m("clone", st.mode == 1 and src.id or src.e, rq.x, rq.y)
    if rid == nil or rid == false then st.mode = st.mode + 1 return issue(rq) end
    rq.ai, rq.mode = 0, st.mode
    if not st.cok then st.busy = true end
  else
    if st.dead then finish(rq, nil) return true end
    if not st.ok then return false end           -- not proven yet: wait in line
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
  if A.trials() then return end                  -- a name is being tried out: nothing else at this moment
  local budget, i, looked = 6, 1, 0
  while budget > 0 and A.q[i] and looked < 30 do
    looked = looked + 1
    local rq = remove(A.q, i)
    if issue(rq) then budget = budget - 1 else insert(A.q, i, rq) i = i + 1 end
  end
  for id, rq in pairs(A.wait) do
    if A.now - rq.t > (rq.trial and 20 or 4) then
      A.wait[id] = nil
      if not rq.trial then failed(rq) end
      break
    end
  end
end
function A.onSpawned(id, ents)
  local l = A.list(ents)
  local rq = A.wait[id]
  if rq then
    A.wait[id] = nil
    if rq.trial then
      mark(l)
      if A.trial == rq then rq.l = l else judge(rq, l) end       -- a slow answer still counts
    elseif #l > 0 then succeeded(rq, l) else failed(rq) end
  else
    A.early[id] = l
  end
end

---- time: the game's own value, else measured with the clock, else TPS
function A.clock()
  A.ticks = A.ticks + 1
  local now = try(function() return os.time() end)
  if type(now) == "number" and now ~= A.tick0 then       -- real ticks per second, also to notice a slow phone
    if A.tick0 and now - A.tick0 == 1 then
      local k = A.ticks - A.tickN
      A.rate = A.rate and U.lerp(A.rate, k, 0.15) or k
      A.peak = max(A.peak or 0, A.rate)
      A.step = U.clamp(1 / A.rate, 0.01, 0.2)
    end
    A.tick0, A.tickN = now, A.ticks
  end
  local d = A.m("dt")
  if type(d) == "number" and d > 0.001 and d < 0.5 then A.step = d end
  A.now = A.now + A.step
  return A.step
end

---- diagnostics: which game functions were found and which are missing
function A.report()
  local no = {}
  for _, q in ipairs({A.ent, A.mod}) do for k, st in pairs(q) do if not st.ok then no[#no + 1] = k end end end
  for k, st in pairs(A.alias) do if st.dead then no[#no + 1] = "spawn " .. k end end
  table.sort(no)
  return concat(no, " ")
end

---------------------------------------------------------------- world
W = {
  t = 0, speed = 1, awake = false, cx = 0, gy = nil,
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
P = {free = {}, nfree = 0, n = 0, rubble = {}, fails = 0, nat = {}, kindOf = {}}
function P.cap() return min(CFG.MAX_BLOCKS, P.limit or 1e9) end
function P.used() return P.n - P.nfree end
function P.size(e, w, h)
  local q = P.nat[P.kindOf[e] or "plain"] or {1, 1}
  A.e(e, "scale", (w or q[1]) / q[1], (h or q[2]) / q[2])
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
function P.prove(kind, e)                       -- a new kind of object: how big is it, can it be used for building?
  kind = kind == "block" and "plain" or kind:gsub("mat_", "")
  A.e(e, "scale", 1, 1) A.e(e, "rot", 0)
  local w, h = A.size(e)
  local good = w and min(w, h) > 0.04 and max(w, h) < 15
  if kind == "nice" and good then good = max(w, h) / min(w, h) < 3 end
  if not good and kind ~= "plain" then return false end
  P.nat[kind] = good and {w, h} or {1, 1}
  P.kindOf[e], P.n = kind, P.n + 1
  P.give(e)
  return true
end
function P.kind(k)                              -- the pool that is really available for this material
  if k == "stone" and not P.nat.stone then k = "brick" end      -- no stone in the game: gray bricks
  return k and P.nat[k] and k or P.nat.nice and "nice" or "plain"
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
    if e then
      P.fails = 0
      P.kindOf[e] = kind
      P.set(e, x, y, c)
    else
      P.n, P.fails = P.n - 1, P.fails + 1
      if P.fails >= 6 then P.limit = max(60, P.n) end      -- the game refuses more objects
    end
    cb(e, arg)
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
  if P.kindOf[e] == "nice" or P.kindOf[e] == "plain" then return c end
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
  plain = "plastic plate|plastic block|snow block|snow|plastic|concrete|paper|foam|block|cube/ball|gun|bottle|crate|melon|bag|chip",
  wood = "wood plank|plank wood|plank|board|wood block|wood wall|log|wood/crate|chair|table|stick|door|sword|gun|box|barrel|bow|chip|circuit",
  brick = "brick wall|bricks|brick/gun", stone = "stone block|stone|rock/grind|sword|axe",
  metal = "metal plate|plate metal|metal sheet|metal block|metal wall|steel|iron|metal/rod|pipe|crate|ball|bat|door|barrel|chair",
  glass = "glass panel|panel glass|glass pane|glass block|window|glass/bottle|cup|sun|hour",
  leaf = "leaves|leaf|bush|grass/", wheel = "wheel|tire/chair|steer|saw", tree = "tree|palm/", barrel = "barrel/gun|explos|red|oil",
  chair = "chair|stool|bench/electric|wheel", table = "table|desk/", lamp = "lamp|lantern/", flower = "flower/",
  axe = "axe|hatchet/pick", pickaxe = "pickaxe/", hammer = "hammer/jack", sword = "sword|katana|machete|knife/laser",
  spear = "spear|lance/", bow = "crossbow|bow|pistol|rifle/elbow", cannon = "cannon|bazooka|launcher/ball",
}
local TOOLKIND = {axe = 1, pickaxe = 1, hammer = 1, sword = 1, spear = 1, bow = 1, cannon = 1}
local GUESS = {wood = {"plank_wood", "wood_plank", "plank"}, brick = {"brick", "brick_wall"}, stone = {"stone", "stone_block"}, metal = {"plate_metal", "metal_plate"}, glass = {"glass_panel", "glass"},
  wheel = {"wheel"}, barrel = {"barrel"}, chair = {"chair"}, table = {"table"}}        -- if the game gives no list: names in the style of "crate_wood"
local function norm(s) return " " .. (s:lower():gsub("[^%a%d]+", " ")) .. " " end
local ORDER = U.split("plain|wood|brick|stone|metal|glass|leaf|wheel|tree|barrel|chair|table|lamp|flower|axe|pickaxe|hammer|sword|spear|bow|cannon")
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
    if IT.ok and not A.state("human").ok then
      local l = IT.match(U.split("human|melon|pumpkin|corn|apple|cactus|robot"), U.split("gun|slice|seed|chip|helmet|armor|arm|head|leg|juice|pie|hat"))
      for i = #l, 1, -1 do insert(ALIAS.human, 1, l[i]) end
    end
    IT.done = true
    for _, k in ipairs(ORDER) do if k ~= "plain" then A.order[#A.order + 1] = TOOLKIND[k] and k or "mat_" .. k end end
    return
  end
  local good, bad = PICK[k]:match("(.*)/(.*)")
  local l = IT.match(U.split(good), U.split(bad))
  if #l == 0 and not IT.ok then l = GUESS[k] or {} end
  if TOOLKIND[k] then
    if #l > 0 then ALIAS[k] = l elseif IT.ok then ALIAS[k] = nil end
  elseif k == "plain" then
    for i = min(#l, 4), 1, -1 do insert(ALIAS.mat_nice, 1, l[i]) end
    for _, n in ipairs(IT.match(U.split("crate|box|wall|plate|block"), {})) do ALIAS.block[#ALIAS.block + 1] = n end
  elseif #l > 0 then ALIAS["mat_" .. k] = l end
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
function IT.has(k) return P.nat[k] ~= nil end
function IT.report()
  local o = {}
  for k, st in pairs(A.alias) do if st.ok then o[#o + 1] = k .. "=" .. ALIAS[k][st.i] end end
  table.sort(o)
  return #IT.names .. " items, " .. concat(o, " ")
end

---------------------------------------------------------------- who is alive?
-- An NPC is a body made of limbs. That is how every kind is recognized: melons, humans, corn, robots,
-- and NPCs from mods, whatever their name is.
local LIMB = U.split("head|neck|torso|body|chest|stomach|hip|pelvis|arm|hand|leg|foot|thigh|shin|knee|spine")
local CORE = U.split("torso|chest|body|stomach|spine|pelvis|hip")
local NAMES_ALIVE = U.split("human|melon|pumpkin|corn|apple|avocado|cactus|banana|robot|android|zombie|skeleton|soldier|npc|person|golem|mutant|living|dummy|plant")
local function anyWord(n, list) for _, w in ipairs(list) do if n:find(w, 1, true) then return true end end return false end
local NOLIMB = U.split("chip|armor|armour|ship|whip|alarm|farm|charm|hand gun|handgun|handle|handcuff|football|warhead|headlight|chestnut|treasure chest|body armor")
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
  A.seed(key)
  A.kinds = A.kinds or {}
  A.kinds[b.name ~= "" and b.name or "npc"] = true
  return b, key
end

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
---- everything in the scene
-- The game may give a list, or only a number. Then the ids are tried out, a few on every tick: first
-- around 1, then around every id that was seen anywhere.
A.hunt = {seeds = {}, i = 1, found = {}, n = 0}
local FIND = U.split("Human|Melon|Pumpkin|Corn|Apple|Cactus|Robot|Zombie|human|melon")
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
  local t = A.m("all")
  if type(t) == "table" and U.any(t) then A.hunt.on = false A.how = "list" return A.list(t) end
  local h = A.hunt
  if not h.on then h.on = true A.seed(1) end
  for _, l in ipairs({FIND, ALIAS.human}) do for _, nm in ipairs(l) do                   -- the first object with this name
    local id = A.m("find", nm)
    if type(id) == "table" and id[1] then id = id[1] end
    local e = A.wrap(id)
    if e then
      local k = type(id) == "number" and id or A.key(e)
      if not h.found[k] then h.found[k], h.n = e, h.n + 1 end
      A.seed(id)
    end
  end end
  A.how = "search"
  local out = {}
  for id, e in pairs(h.found) do if A.valid(e) then out[#out + 1] = e else h.found[id] = nil h.n = h.n - 1 end end
  return out
end
---------------------------------------------------------------- names
local T = {}
function T.a(s) return (s:find("^[aeiouAEIOU]") and "an " or "a ") .. s end
local NAMES = U.split("Adam|Alice|Amber|Blake|Caleb|Chloe|Clara|Daisy|Dylan|Emma|Ethan|Finn|Flora|Grace|Hazel|Henry|Iris|Ivy|Jack|Leo|Lily|Lucy|Max|Milo|Nora|Oliver|Oscar|Owen|Quinn|River|Robin|Ruby|Sam|Theo|Willow|Zoe")
local PLACE = U.split("Oak|River|Stone|Raven|Silver|Iron|Wolf|Amber|High|Green|Storm|Fox")
local PLACE2 = U.split("ford|ton|bury|haven|wick|dale|bridge|field")
local LAND = U.split("Alb|Nor|Val|Mer|Cal|Bram|Est|Dun|Ard|Lor|Cor")
local LAND2 = U.split("oria|land|mark|ovia|avia|enia|gard|mere")
local TOOL1 = U.split("Storm|Night|Sun|Bone|Star|Frost|Thunder|Moon|Ember|Iron|Dawn")
local TOOL2 = U.split("biter|fang|breaker|song|maker|strike|edge|heart|hand|wing|claw|spark")
function T.person(used)
  for _ = 1, 60 do local n = U.pick(NAMES) if not used[n] then used[n] = true return n end end
  return U.pick(NAMES) .. " " .. rnd(2, 999)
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
function T.tower() return U.pick(PLACE) .. U.pick({" Tower", " Spire", " Heights", " Center"}) end
function T.word() return U.pick(TOOL1) .. U.pick(TOOL2) end

local KIND = {wood = "wood", stone = "stone", ore = "ore", fiber = "fiber", food = "food", brick = "bricks", metal = "metal"}
local TECH = {blade = "sharp stone", axe = "the axe", hammer = "the hammer", spear = "the spear", bow = "the bow", brick = "bricks", metal = "metal casting", pickaxe = "the pickaxe", sword = "the sword",
  seed = "farming", gear = "gears", forge = "the workshop", arch = "arches", cannon = "the cannon", engine = "the engine", flag = "banners", wheel = "the wheel", car = "the car", skyscraper = "the skyscraper"}
local function called(t, k) return t[k] or k end        -- the name of a thing; most are called what they are
local BUILD = {townhall = "town hall", monument = "Crystal Monument", arch = "triumphal arch", landmark = "great temple"}
local ERAS = {"First Age","Stone Age","Fire Age","Metal Age","Age of Kingdoms","Machine Age"}

---- conversation templates
local L = {
  hello = {"Hi {o}, I'm {n}.", "Hello {o}! My mind is so clear today."}, hello2 = {"Hi {o}!", "Nice to meet you, {o}."},
  site = {"I found {k} on the {d}, about {m} meters away.", "If you need {k}, look to the {d}, {m} meters."}, site2 = {"I'll remember that.", "I didn't know that place!"},
  tech = {"Let me teach you something: {t}.", "I tried it and it worked: {a} plus {b} gives you {t}."}, tech2 = {"So that's how it's done.", "We should tell everyone."},
  grudge = {"{e} hit me, and I haven't forgotten.", "Don't trust {e}."}, grudge2 = {"I'll keep that in mind.", "Maybe there was a reason?"},
  friend = {"{e} is a good person, they helped me.", "I like working with {e}."}, friend2 = {"I like them too.", "If you trust them, so do I."},
  hungry = {"I'm so hungry, we need to find food."}, hungry2 = {"I'm hungry too.", "We should build a farm."},
  war = {"We are at war with {c}, be careful.", "This war is hard, but {s} will not fall."}, war2 = {"I'm with you.", "This war should end.", "My weapon is ready."},
  peace = {"The peace with {c} is holding, that's good."}, peace2 = {"Peace pays better.", "Let's keep the walls strong anyway."},
  plan = {"We're building a {b} for {s}, give us a hand.", "Once the {b} is done, {s} will grow."}, plan2 = {"I'll bring materials.", "I'll carry, you place."},
  invent = {"I call my new tool the {i}. I designed it myself!", "The {i} works much better than the old one."}, invent2 = {"Make one for me too.", "Are you a genius?"},
  tower = {"The {i} touches the clouds.", "I helped build the {i}, floor by floor."}, tower2 = {"I'm a little afraid of heights.", "Ours should be even taller."},
  ride = {"I go everywhere with my {i} now.", "Want to see my {i}?"}, ride2 = {"Take me with you!", "I'm still walking everywhere."},
  cube = {"When the crystal burst, I suddenly started to think. You too?", "The crystal is gone, but it left something in our minds."}, cube2 = {"First it was dark, then there was light.", "I think it is testing us."},
  hand = {"An invisible hand lifted me, I swear.", "Someone is up there, watching us."}, hand2 = {"It happened to me too!", "Could it be the Creator?"},
  past = {"I'll never forget day {x}: {y}."}, past2 = {"How could I forget.", "A lot changed that day."},
  era = {"We live in the {z} now, that was quick.", "Our children will be smarter than us."}, era2 = {"We're only getting started."},
  sad = {"{e} is gone. I miss them."}, sad2 = {"We won't forget them.", "I'm sorry for your loss."},
  bump = {"It almost worked, I'll try again.", "My hands aren't skilled enough yet."},
  wake = {"I think, therefore I am.", "Everything just became clear.", "First food, then shelter. That's the plan.", "If we work together, we can build a city here.", "Where are the stone, wood and food?", "So this is the world."},
  fight = {"This is for {s}!", "Stand back!"}, hurt = {"Who did that?", "Ouch! I won't forget this."},
}
-- the mind the crystal gives: 18 actions x 16 weights, evolved over about 26880 minds. Two characters per weight:
-- the number in base 36, minus 300, divided by 100.
local BRAIN = {
  eat = "75gd8c87a1878k987z8d7t7t8k6w7j8t",
  rest = "818ee4669e889g8f95788k7g848e9t7t",
  wood = "8g7y867z7q8ncz7p8a7v858r908l7k7g",
  stone = "907j8s818l7y7tbu818o878v7a9i8n87",
  ore = "8t857m8s8c8e7s7u8iad9f7x7z8m7j87",
  fiber = "8p8i6ea0987j819v7m90bo7v7h907y7f",
  food = "83bu8s8p888y6r7md08c829k7v8m8t8r",
  explore = "6o8g8o84897n7y728a6p75aj869o7t8l",
  experiment = "8b8n888e909c8r7z7e807p829g9jby8c",
  craft = "828k7x8w8t8a8s8s9k688l8r7f8r877i",
  invent = "967pak8n8o868ga09g98ai85at8r8r8k",
  build = "a88n8r838e719c90a59d9ga18e7f8xc4",
  chat = "8l8t9b938ea7887z717x827f9b7n868p",
  fight = "5q8484ag3c7t8t83957e6w8t7kak938o",
  flee = "6s8r7ncbbl9h8a9c828v977t978u938o",
  guard = "7w9a998u848z8c8i7p7f758v79al929a",
  move = "7k8p7s7w998c7u9u8p938n8v8f8i8m8p",
  idle = "5h8l8j7l8t7y7v6p7h7b8g7p8c7t8f7b",
}
---------------------------------------------------------------- mind
-- Every NPC has its own small learning network: weights for 16 inputs x 18 actions.
-- When an action ends its reward is computed and the weights are updated (SARSA).
-- They replay recent experiences while sleeping and learn from each other by talking.
local M = {}
local NF = 16                                    -- bias hunger tired threat hurt lonely, lack of wood stone food ore fiber, weapon home war curious project
local ACTS = U.split("eat|rest|wood|stone|ore|fiber|food|explore|experiment|craft|invent|build|chat|fight|flee|guard|move|idle")
M.LR, M.GAMMA = 0.08, 0.85
M.sigma = 0.06                       -- small differences between people
M.START = 8                          -- experience that comes with it; it only grows from here
M.SKILL = {gather = 0.3, build = 0.3, fight = 0.25, craft = 0.2, speech = 0.5}

local function digit(s, i) return ("0123456789abcdefghijklmnopqrstuvwxyz"):find(s:sub(i, i), 1, true) - 1 end
function M.new(parentA, parentB)
  local w, cnt = {}, {}
  for _, a in ipairs(ACTS) do
    w[a], cnt[a] = {}, M.START
    for i = 1, NF do
      local v = (digit(BRAIN[a], i * 2 - 1) * 36 + digit(BRAIN[a], i * 2)) / 100 - 3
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
  p[4], p[5] = n.phi, n.act
  M.update(n, p[1], p[2], p[3] + M.GAMMA * M.q(n, p[5], p[4]))
  n.xp[#n.xp + 1] = p
  if #n.xp > 30 then remove(n.xp, 1) end
end
function M.dream(n)                  -- replay during sleep
  if #n.xp == 0 then return end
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
  local c, sk, cn = 0, {}, {}
  for _, o in ipairs(W.npcs) do
    if o ~= n and not o.dead then
      c = c + 1
      for k, v in pairs(o.skill) do sk[k] = (sk[k] or 0) + v end
      for k, v in pairs(o.cnt) do cn[k] = (cn[k] or 0) + v end
      if U.count(o.know) > U.count(n.know) and c % 2 == 1 then for t in pairs(o.know) do n.know[t] = true end end
    end
  end
  for k, v in pairs(sk) do n.skill[k] = max(n.skill[k], v / c) end
  for k, v in pairs(cn) do n.cnt[k] = max(n.cnt[k], math.ceil(v / c)) end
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
local RAW = U.split("wood|stone|ore|fiber|food")
local PART = U.split("fire|blade|rope|gear|brick|metal|steel|wheel|engine")
-- the number is the skill it takes: hard discoveries need practice
local RECIPES, HARDNESS, HOW = {}, {}, {}
for _, r in ipairs(U.split("wood+wood=fire|stone+stone=blade|blade+wood=axe|stone+wood=hammer|fiber+fiber=rope|blade+rope=spear|rope+wood=bow|fire+stone=brick12|fire+ore=metal18|metal+wood=pickaxe28|blade+metal=sword32|fiber+food=seed8|metal+metal=gear42|brick+fire=forge25|brick+brick=arch35|fire+gear=cannon60|gear+metal=engine66|fiber+rope=flag20|fire+metal=steel50|fiber+fire=medicine30|blade+fiber=writing30|gear+wood=wheel45|engine+wheel=car70|brick+steel=skyscraper60")) do
  local a, b, t, h = r:match("(%a+)%+(%a+)=(%a+)(%d*)")
  RECIPES[a .. "+" .. b], HOW[t], HARDNESS[t] = t, {a, b}, h ~= "" and h / 100 or nil
end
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
  M.remember(n, "tech", (from and ("I learned " .. called(TECH, t) .. " from " .. from) or ("I discovered " .. called(TECH, t))), 2)
  return true
end

---- tool design: a "gene" with four traits; the best shape is hidden and approached by trial and error
local IDEAL = {gather = {0.62, 0.35, 0.8, 0.5}, build = {0.4, 0.75, 0.2, 0.7}, fight = {0.8, 0.45, 0.95, 0.3}}
function M.power(base, use, g)
  local d = 0
  for i = 1, 4 do d = d + (g[i] - IDEAL[use][i]) ^ 2 end
  return base * (0.9 + 0.9 * max(0, 1 - d * 1.6))
end
---------------------------------------------------------------- materials
-- Every resource comes in varieties with their own colors, quality and style. Each region has its own,
-- so towns and tools look like the land they come from.
local function hex(s)                           -- "ff8000" -> {1, 0.5, 0}
  local n = tonumber(s, 16)
  return {floor(n / 65536) / 255, floor(n / 256) % 256 / 255, n % 256 / 255}
end
local K, S = {}, {}                             -- materials, and the towns that use them
K.wood = {
  oak = {c = hex"996938", bark = hex"5c4026", leaf = hex"478533", tree = "round", roof = "gable"},
  pine = {c = hex"bd8c54", bark = hex"66422b", leaf = hex"216142", tree = "cone", roof = "steep"},
  birch = {c = hex"dbc9a3", bark = hex"e6e0d4", leaf = hex"99b847", tree = "tall", roof = "hip"},
  cherry = {c = hex"994533", bark = hex"54302b", leaf = hex"f5a8c2", tree = "round", roof = "pagoda"},
  ebony = {c = hex"4c3630", bark = hex"2e2424", leaf = hex"4c6b54", tree = "tall", roof = "gothic"},
  maple = {c = hex"b27342", bark = hex"6b5445", leaf = hex"db6b24", tree = "round", roof = "flat"},
}
K.stone = {
  granite = {c = hex"999191", b = hex"a84f3d"},
  sandstone = {c = hex"d6b57a", b = hex"cc8c52"},
  slate = {c = hex"66758a", b = hex"6b545c"},
  marble = {c = hex"e6e3de", b = hex"dbbdad", roof = "dome"},
  basalt = {c = hex"4a4a54", b = hex"613838"},
  limestone = {c = hex"ccc7ad", b = hex"bf7a5c"},
}
K.ore = {
  copper = {c = hex"cc733d", m = hex"db854c"},
  iron = {c = hex"8f6152", m = hex"9ea8b5"},
  gold = {c = hex"edbd38", m = hex"f7cc4c"},
  silver = {c = hex"c7cfde", m = hex"dee6f2"},
  cobalt = {c = hex"4066c2", m = hex"668ad6"},
  tin = {c = hex"a8b09e", m = hex"bfc4b5"},
}
K.fiber = {straw = {c = hex"dbb857"}, reed = {c = hex"9e9e57"}, flax = {c = hex"d6ccad"}, moss = {c = hex"6b8f47"}, lavender = {c = hex"9473b8"}}
K.food = {
  berries = {c = hex"cc2942", leaf = hex"3d7538"}, apples = {c = hex"e0382e", leaf = hex"57943d", tree = true},
  pumpkins = {c = hex"f08524", leaf = hex"477a33", big = true}, melons = {c = hex"5ca842", leaf = hex"428038", big = true},
  mushrooms = {c = hex"cc5742", leaf = hex"ebe0c7", big = true}, wheat = {c = hex"e6c25c", leaf = hex"b2a84c"},
}
K.brick, K.metal = K.stone, K.ore               -- bricks take after the stone, metal after the ore
local BIOMES = {
  {name = "the Oakwood", wood = "oak", stone = "granite", ore = "iron", fiber = "moss", food = "berries"},
  {name = "the Golden Coast", wood = "maple", stone = "sandstone", ore = "gold", fiber = "reed", food = "melons"},
  {name = "the Pine North", wood = "pine", stone = "slate", ore = "silver", fiber = "straw", food = "mushrooms"},
  {name = "the Blossom Valley", wood = "cherry", stone = "marble", ore = "copper", fiber = "flax", food = "apples"},
  {name = "the Dark Hollow", wood = "ebony", stone = "basalt", ore = "cobalt", fiber = "lavender", food = "pumpkins"},
  {name = "the White Plains", wood = "birch", stone = "limestone", ore = "tin", fiber = "straw", food = "wheat"},
}
function K.land(x)                              -- four different lands from left to right
  if not W.lands then
    local pool = {1, 2, 3, 4, 5, 6}
    W.lands = {}
    for i = 1, 4 do W.lands[i] = remove(pool, rnd(#pool)) end
  end
  return BIOMES[W.lands[U.clamp(floor((x - W.cx + CFG.WORLD_R) / (CFG.WORLD_R * 2) * 4) + 1, 1, 4)]]
end
function K.color(kind, v)
  local d = K[kind] and K[kind][v]
  if not d then return {0.6, 0.6, 0.6} end
  return kind == "brick" and d.b or kind == "metal" and d.m or d.c
end
function K.name(kind, v) return v and v .. (({wood = " wood", ore = " ore", brick = " bricks"})[kind] or "") or KIND[kind] end
---- which varieties someone (a town or a person) has: owner.mix[kind][variety] = amount
function K.add(o, kind, v, q)
  if not v then return end
  o.mix = o.mix or {}
  local m = o.mix[kind] or {}
  o.mix[kind] = m
  m[v] = min(60, (m[v] or 0) + q)
end
function K.main(o, kind)                        -- the variety there is most of
  local b, bq
  for v, q in pairs(o and o.mix and o.mix[kind] or {}) do if q > 0 and (not bq or q > bq or q == bq and v < b) then b, bq = v, q end end
  return b
end
function K.local_(o, kind)                      -- main variety, or what grows in the area
  local base = kind == "brick" and "stone" or kind == "metal" and "ore" or kind
  return K.main(o, kind) or K.main(o, base) or K.land(o and o.x or W.cx)[base]
end
function K.use(o, kind, q, prefer)              -- takes q units, prefers one variety so buildings stay in style
  local m = o.mix and o.mix[kind]
  local v = prefer and m and (m[prefer] or 0) >= 1 and prefer or K.local_(o, kind)
  if m and m[v] then m[v] = m[v] - q if m[v] <= 0 then m[v] = nil end end
  return v
end
function K.move(a, b, kind, q) if q > 0 then K.add(b, kind, K.use(a, kind, q), q) end end      -- trade, loot, storing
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
-- A design is a list of parts in building order, measured from the lower left corner of the plot.
-- A part says what it is made of (mats, best first); its color comes from the variety used.
local D = {}
local ROLE = {
  base = {mats = {"stone", "wood"}, tone = 0.78}, stone = {mats = {"stone"}}, wallS = {mats = {"brick", "stone"}}, plank = {mats = {"wood"}},
  beam = {mats = {"wood"}, tone = 0.62}, door = {mats = {"wood"}, tone = 0.45, tint = 0.12},
  roof1 = {mats = {"fiber", "wood"}, tint = 0.1}, roof2 = {mats = {"wood"}, tone = 0.72, tint = 0.38}, roof3 = {mats = {"brick", "wood"}, tone = 0.95, tint = 0.42},
  roof4 = {mats = {"metal", "wood"}, tone = 0.88, tint = 0.3}, metal = {mats = {"metal"}, tone = 0.92}, glass = {mats = {"stone"}, fix = {0.62, 0.84, 0.94}},
  crop = {mats = {"fiber"}}, flag = {mats = {"fiber", "wood"}, tint = 1}, cloth = {mats = {"fiber", "wood"}, tint = 0.85}, gem = {mats = {"ore", "stone"}, fix = {0.62, 0.25, 0.95}},
  soil = {mats = {"fiber", "wood"}, fix = {0.36, 0.25, 0.16}}, goods = {mats = {"food", "wood"}}, coin = {mats = {"ore", "stone"}}, fire = {mats = {"wood"}, fix = {1, 0.62, 0.18}},
}
local SOFT = {cloth = true, flag = true, gem = true, fire = true, crop = true, soil = true, goods = true, coin = true}
function D.item(part, kind)                     -- which real material a part is cut from
  if part.role == "glass" then return "glass" end
  if not SOFT[part.role] and not part.fix and (kind == "wood" or kind == "brick" or kind == "stone" or kind == "metal") then return kind end
end
local PAY = {cost = true}                       -- a part that costs one piece of material; what follows belongs to it
local function builder(L)
  local k = {parts = {}, smoke = {}, r = U.dice(L.seed)}
  function k.put(x, y, w, h, role, o)
    local p = {x = x + w / 2, y = y + h / 2, w = w, h = h, role = role}
    for a, b in pairs(o or {}) do p[a] = b end
    k.parts[#k.parts + 1] = p
    return p
  end
  function k.beam(x1, y1, x2, y2, t, role, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    k.put((x1 + x2 - len) / 2, (y1 + y2 - t) / 2, len, t, role, o).rot = U.deg(x2 - x1, y2 - y1)
  end
  function k.window(x, y, w, h)                  -- five window styles
    k.put(x, y, w, h, "glass", {glow = true, z = 1})
    if L.win == 1 then k.put(x + w / 2 - 0.03, y, 0.06, h, "beam", {z = 2}) k.put(x, y + h / 2 - 0.03, w, 0.06, "beam", {z = 2})
    elseif L.win == 2 then k.put(x + w * 0.2, y + h, w * 0.6, w * 0.25, "glass", {glow = true, z = 1})
    elseif L.win == 3 then k.put(x - 0.13, y, 0.13, h, "cloth", {z = 2}) k.put(x + w, y, 0.13, h, "cloth", {z = 2})
    elseif L.win == 4 then k.put(x - 0.06, y - 0.08, w + 0.12, 0.14, "goods", {z = 2})
    else k.put(x - 0.06, y - 0.08, w + 0.12, 0.08, "beam", {z = 2}) end
  end
  function k.floor(x, y, w, h, role, door)       -- one story: two courses, windows, maybe a door
    for i = 0, 1 do k.put(x, y + h * i / 2, w, h / 2, role, {tone = 0.93 + 0.1 * i + k.r(-0.03, 0.03), wall = true, cost = true}) end
    local n = max(1, floor(w / 1.15))
    local g = w / n
    for i = 0, n - 1 do
      if i == door then k.put(x + g * (i + 0.5) - 0.34, y, 0.68, h * 0.8, "door", {z = 2}) else k.window(x + g * (i + 0.5) - 0.23, y + h * 0.36, 0.46, h * 0.38) end
    end
    if role == "plank" and L.wood ~= "pine" then for i = 0, 1 do k.put(x + i * (w - 0.12), y, 0.12, h, "beam", {z = 1}) end end
  end
  function k.flag(x, y, h) k.put(x, y, 0.07, h, "beam", {z = -1}) k.put(x + 0.07, y + h - 0.45, 0.75, 0.42, "flag", {anim = "wave"}) end
  function k.roof(x0, x1, y, style)
    local role, m, h = "roof" .. L.tier, (x0 + x1) / 2, (x1 - x0) / 2
    if style == "flat" then
      k.put(x0 - 0.12, y, 2 * h + 0.24, 0.22, role, PAY)
      local n = max(2, floor(h * 1.6))
      for i = 0, n do k.put(x0 - 0.12 + i * (2 * h - 0.06) / n, y + 0.22, 0.3, 0.24, "wallS") end
      return y + 0.4
    end
    local rise = h * (({steep = 1.3, gothic = 1.7, hip = 0.5, pagoda = 0.5, dome = 0.95})[style] or 0.75)
    for i = 0, 3 do
      local w = style == "dome" and h * sqrt(1 - (i / 4) ^ 2) + 0.12 or h * (1 - (i + 0.4) / 4)
      k.put(m - w, y + rise * i / 4, w * 2, rise / 4 + 0.02, style == "dome" and role or L.gable, {tone = 0.88 + 0.06 * i, cost = i == 0 and true or nil})
    end
    if style ~= "dome" then
      for s = -1, 1, 2 do k.beam(m + s * (h + 0.3), y - 0.2, m, y + rise + 0.08, 0.22, role, {z = 2, tone = 1 - 0.05 * s, cost = s < 0 and true or nil}) end
      if style == "pagoda" then
        for s = -1, 1, 2 do k.beam(m + s * (h + 0.65), y + 0.05, m + s * (h + 0.2), y - 0.16, 0.13, role, {z = 2}) end
        k.put(m - h * 0.4, y + rise * 0.7, h * 0.8, 0.5, "plank")
        for s = -1, 1, 2 do k.beam(m + s * h * 0.75, y + rise * 0.7 + 0.42, m, y + rise + 0.6, 0.18, role, {z = 2}) end
        rise = rise + 0.5
      end
    end
    if style == "gothic" or style == "dome" then k.put(m - 0.04, y + rise, 0.08, 0.55, "coin") end
    return y + rise
  end
  function k.house(x, w, f, role, style)         -- foundation, stories, roof
    k.put(x - 0.12, 0, w + 0.24, 0.2, "base", PAY)
    local h = 1.25
    for i = 0, f - 1 do k.floor(x, 0.2 + i * h, w, h, i == 0 and role or L.up, i == 0 and floor(w / 2.3) or nil) end
    return k.roof(x, x + w, 0.2 + f * h, style or L.roof), 0.2 + f * h
  end
  return k
end
local SPEC = {hut = {2.4, 1}, house = {3.5}, workshop = {3.5, 1}, school = {4.6, 2}, library = {4, 2}, hospital = {4.6, 3, "flat"}, townhall = {5.2, 2}, factory = {5.2, 1, "flat"}, tower = {1.8, 3, "flat"}}
local MAKE = {}
function MAKE.farm(k)
  k.put(0, 0, 4.4, 0.14, "soil", PAY)
  for i = 0, 8 do k.put(0.25 + i * 0.46, 0.14, 0.2, 0.55, "crop", {anim = "crop", phase = i * 0.1, cost = i % 4 == 0 or nil}) end
  for i = 0, 3 do k.put(i * 1.44, 0, 0.09, 0.5, "beam", {z = 2}) end
  k.put(0, 0.32, 4.4, 0.07, "beam", {z = 2})
  return 4.4
end
function MAKE.wall(k, L)
  for i = 0, 2 do
    if L.tier < 2 then k.put(i * 0.42, 0, 0.38, 1.9 + k.r(0, 0.25), "plank", PAY) else k.put(0, i * 0.7, 1.3, 0.7, "wallS", {tone = 0.94 + 0.05 * i, cost = true}) end
  end
  if L.tier > 1 then for i = 0, 1 do k.put(i * 0.9, 2.1, 0.4, 0.35, "wallS") end end
  return 1.3
end
function MAKE.castle(k, L)
  for i = 0, 4 do k.put(1.6, i * 0.55, 4, 0.55, "wallS", {tone = 0.92 + 0.04 * (i % 2), cost = true}) end
  for i = 0, 4 do k.put(1.7 + i * 0.86, 2.75, 0.4, 0.35, "wallS") end
  k.put(3, 0, 1.2, 1.7, "door", {z = 2})
  for i = 0, 2 do k.put(3.15 + i * 0.4, 0, 0.08, 1.7, "metal", {z = 3}) end
  local t = L.up
  L.up = "wallS"
  local y = k.house(0, 1.8, 3, "wallS")
  k.house(5.4, 1.8, 3, "wallS")
  L.up = t
  k.flag(0.86, y - 0.2, 1.1) k.flag(6.26, y - 0.2, 1.1)
  return 7.2
end
function MAKE.skyscraper(k, L)
  local w, n, y, x = 3.6, L.floors, 0.3, 0
  local role = ({"wallS", "metal", "stone"})[L.seed % 3 + 1]
  k.put(-0.15, 0, w + 0.3, 0.3, "stone", PAY)
  for i = 0, n - 1 do
    if i > 3 and (i == floor(n * 0.55) or i == floor(n * 0.8)) then x, w = x + 0.4, w - 0.8 k.put(x - 0.2, y, w + 0.4, 0.12, role, {z = 2}) end
    k.put(x, y, w, 0.42, "glass", {glow = true, tone = 1, cost = true, z = 1})
    k.put(x - 0.05, y + 0.4, w + 0.1, 0.2, role, {tone = 0.95 + 0.08 * (i % 2)})
    if i % 2 == 0 then for q = 0, 2 do k.put(x + q * (w - 0.14) / 2, y, 0.14, 0.42, role, {z = 2}) end end
    y = y + 0.6
  end
  k.put(1.3, 0.3, 1, 0.5, "door", {z = 3})
  if L.seed % 2 == 0 then y = k.roof(x, x + w, y, L.roof) else k.put(x + w * 0.2, y, w * 0.6, 0.5, role) y = y + 0.5 end
  k.put(1.76, y - 0.1, 0.09, 1.5, "metal") k.put(1.7, y + 1.4, 0.2, 0.2, "fire", {anim = "blink"})
  return 3.6
end
function MAKE.windmill(k, L)
  for i = 0, 4 do k.put(0.5 + i * 0.12, i * 0.8, 2 - i * 0.24, 0.8, i < 2 and "wallS" or "plank", {tone = 0.92 + 0.05 * (i % 2), cost = true}) end
  k.put(1.2, 0, 0.6, 1.1, "door", {z = 2}) k.window(1.3, 2, 0.4, 0.5)
  k.roof(0.9, 2.1, 4, "steep")
  for i = 0, 3 do k.put(1.4, 3.6, 0.32, 1.9, "cloth", {anim = "blade", phase = i * 90, rad = 1.05, px = 1.5, py = 4.1, z = 5}) end
  return 3
end
function MAKE.market(k)
  for i = 0, 1 do k.put(i * 3.3, 0, 0.12, 2, "beam", PAY) end
  k.put(0.1, 0, 3.2, 0.75, "plank", PAY)
  for i = 0, 5 do k.put(-0.15 + i * 0.6, 1.9, 0.6, 0.45, "cloth", {tint = i % 2 == 0 and 0.95 or 0.1, z = 2}) end
  for i = 0, 4 do k.put(0.3 + i * 0.6, 0.75, 0.34, 0.26 + 0.1 * (i % 2), i % 2 == 0 and "goods" or "coin") end
  return 3.45
end
function MAKE.well(k)
  k.put(0, 0, 1.5, 0.7, "stone", PAY) k.put(0.15, 0.6, 1.2, 0.12, "glass", {z = 1})
  for i = 0, 1 do k.put(0.05 + i * 1.3, 0.7, 0.1, 1.1, "beam") end
  k.roof(0, 1.5, 1.8, "gable") k.put(0.62, 0.9, 0.26, 0.28, "plank", {z = 1})
  return 1.5
end
function MAKE.campfire(k)
  for s = -1, 1, 2 do k.beam(0.75 - s * 0.5, 0.05, 0.75 + s * 0.4, 0.3, 0.16, "beam", PAY) end
  for i = 0, 2 do k.put(0.42 + i * 0.2, 0.15, 0.26, 0.6 + 0.25 * (i % 2), "fire", {anim = "flame", phase = i, z = 2 + i}) end
  for i = 0, 1 do k.put(-0.4 + i * 1.7, 0, 0.6, 0.25, "plank") end
  k.smoke[1] = {0.75, 1}
  return 1.6
end
function MAKE.monument(k)
  for i = 0, 2 do k.put(i * 0.25, i * 0.4, 1.9 - i * 0.5, 0.4, "stone", {tone = 0.88 + 0.08 * i, cost = true}) end
  k.put(0.55, 1.6, 0.8, 0.8, "gem", {anim = "bob", turn = 40, z = 2})
  return 1.9
end
function MAKE.arch(k)
  for i = 0, 1 do for j = 0, 2 do k.put(i * 2.9, j * 0.8, 0.9, 0.8, "stone", {tone = 0.93 + 0.05 * j, cost = true}) end end
  for i = 0, 6 do local a, b = math.pi * i / 7, math.pi * (i + 1) / 7 k.beam(1.9 + 1.25 * math.cos(a), 2.3 + 1.1 * sin(a), 1.9 + 1.25 * math.cos(b), 2.3 + 1.1 * sin(b), 0.4, "stone") end
  k.put(-0.1, 3.5, 4, 0.5, "stone", PAY) k.put(1.6, 3.55, 0.6, 0.4, "gem", {z = 2}) k.flag(0.3, 4, 1) k.flag(3.3, 4, 1)
  return 3.8
end
function MAKE.landmark(k, L)                    -- a great temple in the style of the land
  for i = 0, 2 do k.put(i * 0.3, i * 0.25, 7 - i * 0.6, 0.25, "stone", {tone = 0.85 + 0.07 * i, cost = true}) end
  for i = 0, 5 do k.put(0.8 + i * 1.02, 0.75, 0.34, 2.2, "stone", {tone = 1.06, cost = i % 2 == 0 or nil}) end
  k.put(1.1, 0.75, 4.8, 2.2, "wallS", {tone = 0.6, z = -1}) k.put(3, 0.75, 1, 1.6, "door", {z = 1})
  k.put(0.6, 2.95, 5.8, 0.35, "stone", PAY)
  local y = k.roof(0.6, 6.4, 3.3, L.roof == "flat" and "dome" or L.roof)
  k.put(3.3, y + 0.5, 0.4, 0.4, "gem", {anim = "bob", turn = 60})
  return 7
end
function D.parts(bp, L)                         -- groups of parts, width, number of parts, chimneys
  local k = builder(L)
  local w
  if MAKE[bp] then w = MAKE[bp](k, L)
  else
    local q = SPEC[bp]
    w = q[1]
    local top, y = k.house(0, w, q[2] or L.floors, L.low, q[3])
    if bp == "house" or bp == "workshop" or bp == "factory" then
      for i = 0, bp == "factory" and 1 or 0 do
        k.put(w * 0.72 - i * 1.6, y + 0.1, 0.4, bp == "factory" and 2.2 or 1, "wallS", {z = -1})
        k.smoke[i + 1] = {w * 0.72 + 0.2 - i * 1.6, y + (bp == "factory" and 2.4 or 1.2)}
      end
    elseif bp == "townhall" or bp == "tower" then k.flag(w / 2, top - 0.1, 1.4)
    elseif bp == "hospital" then for i = 0, 1 do k.put(w / 2 - 0.4 + i * 0.27, y - 0.95 - i * 0.27 + 0.27, 0.8 - i * 0.54, 0.26 + i * 0.54, "cloth", {fix = {0.9, 0.15, 0.15}, z = 4}) end
    elseif bp == "school" then k.put(w / 2 - 0.2, top, 0.4, 0.4, "coin")
    elseif bp == "library" then for i = 0, 3 do k.put(w / 2 - 0.4 + i * 0.2, y - 0.1, 0.16, 0.5 + 0.1 * (i % 2), "cloth", {tint = 0.3 * i, z = 3}) end end
    if bp == "townhall" then k.put(w / 2 - 0.3, y - 0.35, 0.6, 0.6, "coin", {z = 4}) end
  end
  local groups = {}
  for i, p in ipairs(k.parts) do
    if p.cost or i == 1 then p.cost = true groups[#groups + 1] = {p} else local g = groups[#groups] g[#g + 1] = p end
  end
  return groups, w, #k.parts, k.smoke
end
function D.tier(s) return s.know.steel and 4 or s.know.metal and s.know.brick and 3 or s.know.brick and 2 or 1 end
function D.look(s, bp)                          -- the style follows the land, the knowledge and a bit of chance
  local wood, stone, t = K.local_(s, "wood"), K.local_(s, "stone"), D.tier(s)
  s.win = s.win or rnd(5)
  return {tier = t, seed = rnd(100000), wood = wood, win = rnd() < 0.75 and s.win or rnd(5), floors = bp == "skyscraper" and 3 + floor(S.limit(s) / 2) or min(4, t),
    roof = rnd() < 0.2 and U.pick({"gable", "steep", "hip", "flat"}) or K.stone[stone] and K.stone[stone].roof or K.wood[wood] and K.wood[wood].roof or "gable",
    low = t > 1 and "wallS" or "plank", up = (t > 2 and wood ~= "cherry" and wood ~= "pine") and "wallS" or "plank", gable = t > 2 and "wallS" or "plank",
    paint = t > 1 and rnd() < 0.35 and U.pick({{0.95, 0.9, 0.8}, {0.85, 0.55, 0.45}, {0.6, 0.72, 0.8}}) or nil}
end
---------------------------------------------------------------- how tools look
-- Parts along the handle: u from grip to head, v to the cutting side, length, width, color, turn.
-- The invented "gene" sets the shape (1 length, 2 weight of the head, 3 sharpness, 4 curve); the colors are
-- those of the wood, stone, metal and fiber that were really used.
local TL = {}
local SHAPE = {
  axe = {{0.5, 0, 1, 0.09, "w"}, {0.86, 0.2, 0.3, 0.34, "h"}, {0.86, 0.38, 0.42, 0.07, "s"}},
  pickaxe = {{0.5, 0, 1, 0.09, "w"}, {0.9, 0.22, 0.12, 0.46, "h", 25}, {0.9, -0.22, 0.12, 0.46, "h", -25}},
  hammer = {{0.5, 0, 0.95, 0.1, "w"}, {0.9, 0, 0.3, 0.5, "h"}, {0.9, 0.25, 0.36, 0.08, "s"}},
  sword = {{0.08, 0, 0.22, 0.09, "f"}, {0.2, 0, 0.07, 0.34, "d"}, {0.65, 0, 0.9, 0.14, "h"}, {0.65, 0.06, 0.9, 0.04, "s"}, {1.1, 0, 0.11, 0.11, "s", 45}},
  spear = {{0.5, 0, 1.7, 0.07, "w"}, {1.2, 0, 0.1, 0.13, "f"}, {1.35, 0, 0.3, 0.15, "h"}, {1.5, 0, 0.12, 0.12, "s", 45}},
  bow = {{0.2, 0.26, 0.08, 0.5, "w", -22}, {0.2, -0.26, 0.08, 0.5, "w", 22}, {0.1, 0, 0.025, 0.95, "f"}, {0.35, 0, 0.75, 0.035, "w"}, {0.74, 0, 0.09, 0.09, "h", 45}},
  cannon = {{0.45, 0, 0.95, 0.3, "h"}, {0.92, 0, 0.14, 0.4, "d"}, {0, 0, 0.16, 0.2, "d"}, {0.1, -0.24, 0.12, 0.2, "w"}},
  engine = {{0.45, 0, 0.9, 0.13, "d"}, {0.4, 0.04, 0.36, 0.36, "h"}, {0.95, 0, 0.2, 0.46, "h"}, {1.06, 0, 0.06, 0.5, "s"}},
}
local POSE = {axe = {62, -115}, pickaxe = {65, -120}, hammer = {60, -115}, sword = {55, -110}, spear = {78, -70, 0.45}, bow = {0, 0, -0.12}, cannon = {8, 10, -0.28}, engine = {40, -60}}
function TL.make(n, t)                          -- draws the tool n is holding
  local g, m, list = t.g or {0.5, 0.5, 0.5, 0.5}, t.m or {}, {}
  local h = K.color(m.hk or "stone", m.hv)
  local tone = {w = K.color("wood", m.wood), f = K.color("fiber", m.fiber), h = h, d = U.mul(h, 0.7), s = U.mix(h, {1, 1, 1}, 0.3 + 0.45 * g[3])}
  for i, q in ipairs(SHAPE[t.kind] or {}) do
    local head = q[5] == "h" or q[5] == "s"
    local p = {u = q[1] * (0.8 + 0.4 * g[1]), v = q[2] * (0.75 + 0.5 * g[2]), w = q[3] * (head and 0.8 + 0.4 * g[2] or 0.8 + 0.4 * g[1]), h = q[4] * (head and 0.7 + 0.6 * g[2] or 1),
      r = (q[6] or 0) * (q[6] == 45 and 1 or 0.6 + 0.8 * g[4]), c = tone[q[5]], z = 10 + i, x = n.x, y = n.y}
    P.put(p)
    list[i] = p
  end
  return list
end
function TL.move(n, dt)                         -- keeps it in the hand and swings it
  local pose = POSE[n.holding.kind] or POSE.axe
  n.swing = max(0, (n.swing or 0) - dt * 4)
  local a, d = pose[1] + pose[2] * n.swing, n.dir
  local ca, sa = math.cos(a / 57.29578), sin(a / 57.29578)
  local hx, hy, push = n.x + d * 0.3, n.y + 0.08, (pose[3] or 0) * n.swing
  local key = floor(n.x * 100) * 1000 + floor(n.y * 100) + a * 7 + d * 0.5
  for _, p in ipairs(n.toolParts) do
    if p.e and (key ~= n.toolKey or not p.set) then
      local u, v = p.u + push, -p.v
      A.setPos(p.e, hx + d * (u * ca - v * sa), hy + u * sa + v * ca)
      A.e(p.e, "rot", d * (a - p.r))
      p.set = true
    end
  end
  n.toolKey = key
end
function TL.drop(n)
  for _, p in ipairs(n.toolParts or {}) do P.drop(p) end
  n.toolParts = nil
end
function TL.materials(n, used)                  -- what a tool is made of, from the varieties that were spent
  local o = n.home or n
  local m = {wood = used.wood or K.local_(o, "wood"), fiber = used.fiber or K.local_(o, "fiber")}
  if used.metal then m.hk, m.hv = "metal", used.metal
  elseif used.stone then m.hk, m.hv = "stone", used.stone
  else m.hk, m.hv = "wood", m.wood end
  return m
end

---------------------------------------------------------------- how nature looks
local NL = {}
function NL.parts(kind, v, seed)
  local d, r, l = K[kind][v], U.dice(seed), {}
  local function put(x, y, w, h, c, o)           -- x is the middle, y the bottom
    local p = {dx = x, dy = y + h / 2, w = w, h = h, c = U.mul(c, r(0.93, 1.07)), z = -2}
    for a, b in pairs(o or {}) do p[a] = b end
    l[#l + 1] = p
    return p
  end
  local function blob(x, y, q, c, live, item) for i = 0, 1 do put(x, y - q * 0.82, q * 1.64, q * 1.64, U.mul(c, 0.96 + 0.08 * i), {rot = i * 45 + 8, live = live, item = item, z = -1}) end end
  local function beam(x1, y1, x2, y2, t, c, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    put((x1 + x2) / 2, (y1 + y2 - t) / 2, len, t, c, o).rot = U.deg(x2 - x1, y2 - y1)
  end
  if kind == "wood" and IT.has("tree") then return {{dx = 0, dy = 1.5, w = 2, h = 3, natural = 4.2, item = "tree", c = U.mix(d.leaf, {1, 1, 1}, 0.35), live = true, z = -2}} end
  if kind == "wood" then
    local k, bark = r(0.85, 1.15), {item = "wood"}
    if d.tree == "cone" then                     -- branches that hang down on both sides
      put(0, 0, 0.24, 3.1, d.bark, bark)
      for i = 0, 4 do for s = -1, 1, 2 do beam(0, (1.37 + i * 0.5) * k, s * (1.15 - i * 0.2), (0.85 + i * 0.5) * k, 0.34, U.mul(d.leaf, 0.86 + i * 0.08 - s * 0.03), {live = true, item = "leaf", z = -1}) end end
    elseif d.tree == "tall" then
      beam(0, 0, 0.1, 2.6, 0.2, d.bark, bark)
      blob(-0.25, 2.3 * k, 0.55, d.leaf, true, "leaf") blob(0.3, 2.7 * k, 0.5, U.mul(d.leaf, 1.08), true, "leaf") blob(0, 3.2 * k, 0.4, U.mul(d.leaf, 1.15), true, "leaf")
    else
      beam(0, 0, 0.03, 1.6, 0.32, d.bark, bark) beam(0.05, 0.9, 0.6, 1.5, 0.13, d.bark, bark)
      blob(-0.7, 1.85 * k, 0.58, U.mul(d.leaf, 0.9), true, "leaf") blob(0.72, 1.8 * k, 0.55, d.leaf, true, "leaf") blob(0, 2.3 * k, 0.8, U.mul(d.leaf, 1.08), true, "leaf")
    end
  elseif kind == "stone" or kind == "ore" then
    local c, item = kind == "ore" and {0.36, 0.33, 0.35} or d.c, IT.has("stone") and "stone" or nil
    blob(-0.35, 0.22, 0.5, U.mul(c, 0.86), nil, item) blob(0.45, 0.14, 0.4, c, kind == "stone", item) put(0.02, 0.42, 0.6, 0.42, U.mul(c, 1.08), {rot = 14, live = kind == "stone", item = item, z = -1})
    if kind == "ore" then for i = 0, 4 do put(-0.55 + i * 0.27, 0.15 + (i % 3) * 0.22, 0.2, 0.2, d.c, {rot = 45, live = true, z = 0}) end end
  elseif kind == "fiber" then
    for i = -2, 2 do beam(i * 0.1, 0, i * 0.28, 1.15 - abs(i) * 0.12, 0.1, d.c, {live = true}) put(i * 0.29, 1.08 - abs(i) * 0.12, 0.14, 0.2, U.mul(d.c, 1.25), {live = true, z = 0}) end
  else
    local up = d.tree and 1.1 or 0
    if up > 0 then put(0, 0, 0.24, 1.2, {0.4, 0.28, 0.18}, {item = "wood"}) end
    if not d.big then blob(-0.3, up + 0.35, 0.48, d.leaf, nil, "leaf") blob(0.35, up + 0.4, 0.45, U.mul(d.leaf, 1.1), nil, "leaf") else put(0, 0, 1.9, 0.12, d.leaf) end
    for i = 0, d.big and 2 or 4 do
      if d.big then put(i * 0.6 - 0.6, 0.1, 0.46, 0.4, d.c, {live = true, z = 0}) else put(-0.5 + i * 0.26, up + 0.12 + (i * 7 % 4) * 0.15, 0.17, 0.17, d.c, {rot = 45, live = true, z = 0}) end
    end
  end
  return l
end

---------------------------------------------------------------- small effects
local FX = {list = {}}
function FX.add(x, y, w, h, c, vx, vy, life, o)
  if W.speed > 5 or #FX.list >= 12 or P.used() > P.cap() - 20 then return end
  local p = {x = x, y = y, w = w, h = h, c = c, a = 1, rot = 0, vx = vx, vy = vy, life = life, t = 0, g = 0, turn = 0, z = 20}
  for a, b in pairs(o or {}) do p[a] = b end
  P.put(p)
  FX.list[#FX.list + 1] = p
end
function FX.chips(x, y, c, dir) for _ = 1, 2 do FX.add(x, y, 0.09, 0.09, c, (rnd() - 0.5) * 3 - dir, 2 + rnd() * 2, 0.6, {g = 9, turn = 400}) end end      -- while working
function FX.shot(x1, y1, x2, y2, kind, c)       -- arrows and cannonballs
  local t, big = max(0.12, abs(x2 - x1) / 16), kind == "cannon"
  FX.add(x1, y1, big and 0.2 or 0.55, big and 0.2 or 0.05, c, (x2 - x1) / t, (y2 - y1) / t + 2 * t, t, {g = 4, aim = true})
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
      A.color(p.e, p.c, p.a * (1 - (p.t / p.life) ^ 2))
    end
  end
end
---------------------------------------------------------------- event log
function W.tell(s) W.event = s A.log("* " .. s) end
function W.day() return floor(W.t / 120) + 1 end
function W.era() local t = W.tech return t.engine and 6 or #W.nations > 0 and 5 or t.metal and 4 or t.fire and 3 or t.blade and 2 or 1 end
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
local VH                                        -- vehicles
local LEG = U.split("leg|foot|feet|thigh|shin|calf|knee")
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
    local dx, dy = vx * A.step, vy and vy > 0 and 0.06 or 0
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
  if n.swung and not n.goal then n.swung = nil B.swing(n, false) end
  if not n.drive then B.standUp(n, dt) end
  if n.goal and n.hp > 0 then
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
  if abs(n.x - n.bx) > 1e-6 then             -- fast-forward: move the body to where the mind is
    local dy = W.groundAt(n.x) - W.groundAt(n.bx)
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
    n.drive = nil
    return true
  end
  n.goal = x
  local r = n.ride
  if r and not n.drive and abs(dx) > 6 and abs(r.x - n.x) < 7 then     -- far away: take the vehicle
    n.drive = true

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
  B.release(n)
  n.holding = tool
  local kind = tool.kind
  if tool.own or not A.state(kind).ok then n.toolParts, n.toolKey = TL.make(n, tool), nil return end
  local m = tool.m
  local tone = m and U.shade(K.color(m.hk, m.hv), 0.2) or {0.7, 0.7, 0.75}
  local function got(e, own)
    if not e then return end
    if n.dead or n.holding ~= tool then if own then A.destroy(e) else P.give(e) end return end
    A.e(e, "collide", false) A.e(e, "freeze", true)
    A.color(e, own and U.shade(tone, 0.5) or tone)
    if own then                      -- a handy size
      A.e(e, "scale", 1, 1)
      local w, h = A.size(e)
      if w and max(w, h) > 0.05 then local f = U.clamp(1.15 / max(w, h), 0.2, 2) A.e(e, "scale", f, f) end
    end
    n.toolEnt, n.toolOwn = e, own
  end
  local function block()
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
    do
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

---------------------------------------------------------------- vehicles
VH = {KIND = {cart = {need = "wheel", c = {wood = 3}, v = 1.7, load = 4}, car = {need = "car", c = {metal = 3, wood = 1}, v = 3.2, load = 6}}}
function VH.near(n) return n.ride and abs(n.ride.x - n.x) < 6 and VH.KIND[n.ride.kind] or nil end
function VH.speed(n) return n.drive and VH.KIND[n.ride.kind].v or 1 end
function VH.best(n)                             -- something faster to build
  for _, k in ipairs({"car", "cart"}) do
    local d = VH.KIND[k]
    if n.know[d.need] and (not n.ride or d.v > VH.KIND[n.ride.kind].v) and M.afford(n, d.c) then return k end
  end
end
function VH.drop(n)
  for _, p in ipairs(n.ride and n.ride.parts or {}) do P.drop(p) end
  if n.ride then n.ride.parts = nil end
end
function VH.build(n, k)
  VH.drop(n)
  local v
  for m, q in pairs(VH.KIND[k].c) do v = M.spend(n, m, q) end
  n.ride = {kind = k, x = n.x, name = T.word() .. " " .. k, c = K.color(k == "car" and "metal" or "wood", v), len = 1.7 + rnd() * 0.9, top = 0.5 + rnd() * 0.4}
end
function VH.move(n, dt)
  local r, col = n.ride, n.home and W.colorOf(n.home) or {0.8, 0.3, 0.2}
  if not r.parts then
    local L, car = r.len, r.kind == "car"
    r.parts = {{u = 0, v = 0.62, w = L, h = car and 0.45 or 0.3, c = car and U.mix(r.c, col, 0.6) or r.c, z = 12, item = not car and "wood" or nil},
      {u = -0.1 * L, v = 0.8 + r.top / 2, w = L * 0.5, h = car and r.top or 0.1, c = car and {0.62, 0.84, 0.94} or col, z = car and 7 or 12}}
    for s = -1, 1, 2 do r.parts[#r.parts + 1] = {u = s * L * 0.32, v = 0.33, w = 0.66, h = 0.66, c = {0.9, 0.9, 0.9}, z = 13, item = "wheel", roll = true} end
    for _, p in ipairs(r.parts) do p.x, p.y = r.x, W.groundAt(r.x) + p.v P.put(p) end
    r.last = nil
  end
  if n.drive then r.x, r.d = n.x, n.dir end
  if r.x == r.last then return end
  r.spin = (r.spin or 0) - (r.x - (r.last or r.x)) * 170
  r.last = r.x
  local g, all = W.groundAt(r.x), true
  for _, p in ipairs(r.parts) do
    if p.e then A.setPos(p.e, r.x + (r.d or 1) * p.u, g + p.v) if p.roll then A.e(p.e, "rot", r.spin) end else all = false end
  end
  if not all then r.last = nil end
end

---------------------------------------------------------------- towns
-- need: the knowledge it takes, v: how much a town wants its first one, at: from how many buildings on, nat: only in a country
local PLAN = {
  hut = {house = 4}, house = {house = 6, need = "brick"}, farm = {need = "seed", food = 0.16}, windmill = {need = "gear", food = 0.24},
  workshop = {need = "forge", v = 0.9}, wall = {need = "hammer", def = 0.12}, tower = {need = "brick", def = 0.25},
  townhall = {need = "hammer", v = 1.3, at = 3}, castle = {need = "arch", def = 0.45, house = 5, v = 0.8, nat = true},
  factory = {need = "engine", v = 0.8}, monument = {v = 0.55, at = 2}, campfire = {need = "fire", v = 0.45, at = 2}, well = {v = 0.4, at = 3},
  market = {v = 0.6, nat = true}, school = {need = "arch", v = 0.75}, arch = {need = "arch", v = 0.4, nat = true},
  landmark = {need = "arch", v = 0.8, nat = true}, library = {need = "writing", v = 0.7}, hospital = {need = "medicine", v = 0.7}, skyscraper = {need = "skyscraper", house = 4},
}
local COLORS = {{0.85, 0.22, 0.2}, {0.2, 0.45, 0.9}, {0.95, 0.7, 0.15}, {0.25, 0.7, 0.35}, {0.65, 0.3, 0.8}, {0.95, 0.5, 0.2}, {0.2, 0.75, 0.75}}
function W.colorOf(s) return s.nat and s.nat.col or s.col end
function S.paint(s, sl)                         -- the color of a part: its material, shaded, with a touch of the country's color
  local role = ROLE[sl.role]
  if W.night and s.pop > 0 and sl.glow and sl.lit then return {1, 0.85, 0.42} end
  local c = sl.fix or role.fix
  if not c then c = U.mul(sl.role == "crop" and K.color("food", K.local_(s, "food")) or K.color(sl.k, sl.v), (role.tone or 1) * (sl.tone or 1)) end
  if sl.dye then c = U.mix(c, sl.dye, 0.55) end
  local tint = sl.tint or role.tint
  return tint and U.mix(c, W.colorOf(s), tint) or c
end
function S.slot(s, b, part, kind, v)            -- puts a part of the design at its place in the world
  local sl = {}
  for a, q in pairs(part) do sl[a] = q end
  sl.x, sl.y, sl.k, sl.v, sl.lit = b.x + part.x, b.g + part.y, kind, v, (part.x * 7.31 + part.y * 4.37) % 1 < 0.62
  if part.wall then sl.dye = b.look.paint end
  if part.px then sl.px, sl.py = b.x + part.px, b.g + part.py end
  sl.item = D.item(part, kind)
  sl.paint = function(a) return S.paint(s, a) end
  sl.c = S.paint(s, sl)
  return sl
end
function S.found(n, x, nat)
  local s = {id = W.id(), name = T.town(), x = x, l = x - 1.5, r = x + 1.5, pop = 0, know = {}, tried = {}, blds = {}, ruins = {},
    stock = {wood = 0, stone = 0, ore = 0, fiber = 0, food = 3, brick = 0, metal = 0}, mix = {}, design = {}, born = W.t,
    col = COLORS[W.uid % #COLORS + 1], nat = nat, level = 1}
  W.towns[#W.towns + 1] = s
  S.join(n, s)
  W.tell(n.name .. " founded " .. s.name .. " in " .. K.land(x).name .. ".")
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
    if f == "house" and (b.bp == "house" or b.bp == "skyscraper") then v = v + b.look.floors - 2 end        -- every floor has beds
  end
  return v
end
function S.ruin(s, b)                          -- free land; neighboring plots grow together
  local x, w = b.x, b.w
  for i = #s.ruins, 1, -1 do
    local r = s.ruins[i]
    if x <= r.x + r.w + 1 and r.x <= x + w + 1 then w = max(x + w, r.x + r.w) x = min(x, r.x) w = w - x remove(s.ruins, i) end
  end
  s.ruins[#s.ruins + 1] = {x = x, w = w}
end
function S.plot(s, w)                          -- find an empty plot
  local br, bi
  for i, r in ipairs(s.ruins) do if r.w >= w - 0.01 and (not br or r.w < br.w) then br, bi = r, i end end
  if br then
    remove(s.ruins, bi)
    if br.w > w + 1.2 then s.ruins[#s.ruins + 1] = {x = br.x + w + 0.5, w = br.w - w - 0.5} end
    return br.x
  end
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R or b > W.cx + CFG.WORLD_R then return false end
    for _, o in ipairs(W.towns) do if o ~= s and a < o.r + 1 and b > o.l - 1 then return false end end
    return true
  end
  local L1, R1, left = s.l - 0.6 - w, s.r + 0.6, s.x - s.l <= s.r - s.x
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then s.l = L1 return L1 end
    if not left and free(R1, R1 + w) then s.r = R1 + w return R1 end
    left = not left
  end
end
function S.limit(s) return 6 + (s.know.engine and 4 or 0) + (s.know.car and 4 or 0) + min(6, #s.blds) end      -- how high can they build?
function S.dated(s)                            -- the building that would gain most from a renovation
  local t, best, bg = D.tier(s), nil, 0
  for _, b in ipairs(s.blds) do
    if (SPEC[b.bp] or b.bp == "castle" or b.bp == "skyscraper") and W.t - (b.born or 0) > 90 then
      local g = t - b.look.tier
      if b.bp == "house" and b.look.floors < t then g = g + 0.8 elseif b.bp == "skyscraper" then g = S.limit(s) - b.look.floors >= 3 and 3 or 0 end
      if g > bg then best, bg = b, g end
    end
  end
  return best, bg
end
function S.plan(s)                             -- decide the next project
  if s.project then return end
  local war = s.nat and W.atWar(s.nat)
  local want, n = {}, {}
  for _, b in ipairs(s.blds) do n[b.bp] = (n[b.bp] or 0) + 1 end
  local beds, food = S.sum(s, "house"), s.stock.food / (2 + s.pop * 2)
  local V = {hut = (s.pop + 1 - beds) * 0.5 - (n.house or 0) * 0.2, house = (s.pop + 2 - beds) * 0.45 + 0.35, farm = 1.1 - food - (n.farm or 0) * 0.3,
    windmill = 1 - food * 0.6 - (n.windmill or 0) * 0.6, tower = (war and 0.9 or 0.3) - (n.tower or 0) * 0.35, wall = (war and 0.7 or 0.1) - (n.wall or 0) * 0.25,
    skyscraper = (n.skyscraper or 0) < 1 + floor(#s.blds / 6) and 1.7 - (n.skyscraper or 0) * 0.5 or 0}
  for bp, d in pairs(PLAN) do
    local v = V[bp] or not n[bp] and d.v or 0
    if v > 0 and (not d.need or s.know[d.need]) and #s.blds >= (d.at or 0) and (s.nat or not d.nat) then want[#want + 1] = {bp, v + rnd() * 0.3} end
  end
  local old, gain = S.dated(s)
  if old then want[#want + 1] = {old.bp, 0.4 + 0.2 * gain, old} end
  table.sort(want, function(a, b) return a[2] > b[2] end)
  local mine = 0
  for _, b in ipairs(s.blds) do mine = mine + #b.blocks end
  local share = max(P.cap() * 0.75 / max(3, #W.towns), mine + (P.cap() - P.used() - 20) * 0.7)       -- every town gets its share of the parts
  for i = 1, #want do
    if want[i][2] <= 0.15 then break end
    local bp, b = want[i][1], want[i][3]
    local look = D.look(s, bp)
    if b then look.seed, look.floors = b.look.seed, bp == "skyscraper" and min(S.limit(s), b.look.floors + 4) or min(look.tier, b.look.floors + 1) end
    local todo, w, count, smoke = D.parts(bp, look)
    local more = count - (b and #b.blocks or 0) + (bp ~= "townhall" and not n.townhall and 30 or 0)      -- keep room for the town hall
    if P.used() + more <= P.cap() and mine + more <= share then
      local x = b and b.x or S.plot(s, w)
      if x then
        s.project = {name = b and b.name, bp = bp, x = x, w = w, todo = todo, i = 1, blocks = {}, look = look, smoke = smoke, old = b, used = {}, pref = {}}
        if b then W.tell(s.name .. " is renovating its " .. called(BUILD, bp) .. ".") end
        return S.ready(s)
      end
    end
  end
  if not want[1] or want[1][2] < 0.6 or W.t - (s.renewed or s.born) < 150 or #s.blds < 4 or not s.know.brick then return end
  for i, b in ipairs(s.blds) do                 -- no room left: something small makes way for something bigger
    if b.bp == "hut" or b.bp == "wall" or b.bp == "campfire" or b.bp == "well" or b.bp == "farm" and s.stock.food > 40 then
      s.renewed = W.t
      for _, sl in ipairs(b.blocks) do P.drop(sl) end
      remove(s.blds, i)
      S.ruin(s, b)
      return W.tell("An old " .. b.bp .. " in " .. s.name .. " was taken down to make room for a new building.")
    end
  end
end
function S.ready(s)                            -- is there material for the next part
  local p = s.project
  s.ready = false
  if not p then return end
  p.mat = nil
  local g = p.todo[p.i]
  if not g then return end
  local mats, u = ROLE[g[1].role].mats, p.used[g[1].role]
  if u and s.stock[u] >= 1 then s.ready = u return u end      -- stay with one material as long as it lasts
  for _, m in ipairs(mats) do if s.stock[m] >= 1 then s.ready = m return m end end
  p.mat = mats[#mats] == "metal" and "ore" or mats[#mats]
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
  p.used[g[1].role] = m
  for i, part in ipairs(g) do
    local kind, var = m, v
    if i > 1 then
      kind = p.used[part.role]
      local mats = ROLE[part.role].mats
      for _, q in ipairs(mats) do if not kind and (s.stock[q] >= 1 or p.pref[q]) then kind = q end end
      kind = kind or mats[#mats]
      var = p.pref[kind] or K.local_(s, kind)
    end
    local sl = S.slot(s, p, part, kind, var)
    p.blocks[#p.blocks + 1] = sl
    local o = p.old and p.old.blocks[1] and remove(p.old.blocks, 1)          -- renovation: reshape an old part
    if o and o.e and not o.natural and P.kind(sl.item) == (P.kindOf[o.e] or "plain") then sl.e, o.e, o.gone = o.e, nil, true P.fit(sl)
    else if o then P.drop(o) end P.put(sl) end
    if i == 1 then FX.chips(sl.x, sl.y, sl.c, 0) end
  end
  if p.i > #p.todo then
    local b = p.old or {bp = p.bp, x = p.x, w = p.w, name = p.name}
    if p.old then for _, o in ipairs(b.blocks) do P.drop(o) end else s.blds[#s.blds + 1] = b end
    b.blocks, b.g, b.look, b.smoke, b.born, b.live = p.blocks, p.g, p.look, p.smoke, W.t, nil
    S.props(s, b)
    s.project, s.ready = nil, false
    if p.bp == "skyscraper" then
      b.name = b.name or T.tower()
      W.tell((p.old and "The tower grew! " or "SKYSCRAPER! ") .. s.name .. ": the " .. b.name .. " has " .. p.look.floors .. " floors (architect: " .. n.name .. ").")
      W.tallest = b.name
    elseif p.old then W.tell("The " .. called(BUILD, p.bp) .. " in " .. s.name .. " shines again.")
    else
      local a = {}
      for _, k in ipairs({"brick", "stone", "metal", "wood", "fiber"}) do if p.pref[k] and #a < 2 then a[#a + 1] = K.name(k, p.pref[k]) end end
      W.tell("New building in " .. s.name .. ": " .. called(BUILD, p.bp) .. " of " .. concat(a, " and ") .. " (builder: " .. n.name .. ").")
    end
    if p.bp == "townhall" then W.nationFrom(s) end
    S.level(s)
    return true, p.bp
  end
  S.ready(s)
  return true
end
local PROPS = {hut = {"barrel", "chair"}, house = {"flower", "chair", "barrel"}, workshop = {"anvil", "barrel"}, market = {"box", "barrel", "table"}, townhall = {"flower", "lamp"},
  school = {"table", "chair"}, library = {"chair", "lamp"}, hospital = {"bed"}, factory = {"barrel", "box"}, castle = {"barrel"}, campfire = {"chair", "box"}, skyscraper = {"lamp"}}
function S.props(s, b)                          -- real objects from the game stand around the buildings
  local d, c = U.dice(b.look.seed + 7), 0
  for _, k in ipairs(PROPS[b.bp] or {}) do
    if IT.has(k) and c < 2 and d() < 0.75 and P.used() < P.cap() - 30 then
      c = c + 1
      local sl = {x = b.x + b.w * (c == 1 and d(0.02, 0.2) or d(0.8, 0.98)), y = b.g, base = b.g, natural = k == "lamp" and 2.6 or 1.2, item = k, role = "prop", c = {1, 1, 1}, z = 6, a = 1}
      b.blocks[#b.blocks + 1] = sl
      P.put(sl)
    end
  end
end
function S.level(s)
  local v = #s.blds
  local lv = v >= 10 and 4 or v >= 6 and 3 or v >= 3 and 2 or 1
  if lv > s.level then W.tell(s.name .. " is now a " .. ({"camp", "village", "town", "city"})[lv] .. "!") end
  s.level = lv
end
function S.raze(s, dir)                        -- an enemy breaks a part, its trimmings fall with it
  local b = s.blds[#s.blds]
  if not b then return false end
  local p = s.project
  if p and p.old == b then                     -- an interrupted renovation: keep both halves
    for _, sl in ipairs(b.blocks) do p.blocks[#p.blocks + 1] = sl end
    b.blocks, s.project, s.ready = p.blocks, nil, false
  end
  local c = 0
  for i = #b.blocks, 1, -1 do
    local sl = remove(b.blocks)
    sl.gone = true
    if sl.e then if c < 3 then P.crumble(sl.e, dir) else P.give(sl.e) end c = c + 1 end
    if sl.cost then break end
  end
  b.smoke, b.live = nil, nil
  if #b.blocks == 0 then
    remove(s.blds)
    S.ruin(s, b)
    W.tell("A building was destroyed in " .. s.name .. ": " .. called(BUILD, b.bp) .. ".")
    S.level(s)
  end
  return true
end
function S.dye(s, only)                        -- repaint: new country, or only the lights
  local function dye(l)
    for _, sl in ipairs(l) do
      if sl.paint and (sl.glow or not only and (sl.tint or ROLE[sl.role].tint)) then sl.c = S.paint(s, sl) if sl.e then P.color(sl.e, sl.c, sl.a) end end
    end
  end
  for _, b in ipairs(s.blds) do dye(b.blocks) end
  if s.project then dye(s.project.blocks) end
end
function S.recolor(s)
  S.dye(s)
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then VH.drop(n) B.tint(n, U.shade(W.colorOf(s), 0.55)) end end
end
local ANIM = {}                                 -- things that move
function ANIM.flame(e, sl, t, s)
  local ph, f = sl.phase, s.pop > 0 and 0.75 + 0.35 * sin(t * 9 + sl.phase * 2.1) or 0.15
  P.size(e, sl.w * (0.85 + 0.2 * sin(t * 7 + ph)), sl.h * f)
  A.setPos(e, sl.x, sl.y - sl.h * (1 - f) / 2)
  A.color(e, {1, 0.45 + 0.35 * abs(sin(t * 6 + ph)), 0.12}, 0.92)
end
function ANIM.bob(e, sl, t) A.setPos(e, sl.x, sl.y + 0.12 * sin(t * 1.6)) A.e(e, "rot", t * sl.turn % 360) end
function ANIM.wave(e, sl, t) A.e(e, "rot", 5 * sin(t * 2.4 + sl.x)) end
function ANIM.blink(e, sl, t) A.color(e, t % 1.5 < 0.75 and {1, 0.3, 0.2} or {0.4, 0.15, 0.1}) end
function ANIM.blade(e, sl, t)
  local a = (sl.phase + t * 38) % 360
  A.setPos(e, sl.px + math.cos(a / 57.29578) * sl.rad, sl.py + sin(a / 57.29578) * sl.rad)
  A.e(e, "rot", a - 90)
end
function ANIM.crop(e, sl)
  if W.frame % 21 > 0 then return end
  local g = 0.25 + 0.75 * ((W.t / 90 + sl.phase) % 1)
  P.size(e, sl.w, sl.h * g)
  A.setPos(e, sl.x, sl.y - sl.h * (1 - g) / 2)
  A.color(e, U.mix({0.36, 0.58, 0.24}, sl.c, max(0, g * 1.6 - 0.6)))
end
function S.anim(dt)
  local night = CFG.NIGHT and W.speed <= 10 and W.t % 120 > 72
  if night ~= (W.night or false) then W.night = night for _, s in ipairs(W.towns) do S.dye(s, true) end end
  W.frame = (W.frame or 0) + 1
  if W.frame % 2 == 0 then return end
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do 
    if not b.live then b.live = {} for _, sl in ipairs(b.blocks) do if sl.anim then b.live[#b.live + 1] = sl end end end
    for _, sl in ipairs(b.live) do if sl.e then ANIM[sl.anim](sl.e, sl, A.now, s) end end
  end end
  W.puff = (W.puff or 0) + dt
  local s = W.puff > 0.25 and #W.towns > 0 and U.pick(W.towns)
  if s then
    W.puff = 0
    local b = #s.blds > 0 and U.pick(s.blds)
    local q = b and b.smoke and b.smoke[1]
    if q then FX.add(b.x + q[1], b.g + q[2], 0.3, 0.3, {0.8, 0.8, 0.82}, 0.2, 0.7, 3, {a = 0.5, turn = 25, z = -3}) end
  end
end
function S.tick(s, dt)
  s.stock.food = min(60, s.stock.food + S.sum(s, "food") * (S.has(s, "well") > 0 and 1.25 or 1) * dt)
  if S.has(s, "factory") > 0 and s.stock.ore >= 1 then
    s.fac = (s.fac or 0) + dt
    if s.fac > 12 then s.fac = 0 s.stock.ore = s.stock.ore - 1 s.stock.metal = s.stock.metal + 2 K.add(s, "metal", K.use(s, "ore", 1), 2) end
  end
  s.clock = (s.clock or 0) + dt
  if s.clock < 4 then return end
  s.clock = 0
  S.plan(s) S.ready(s)
  local ps, all = {}, 0
  for _, n in ipairs(W.npcs) do if not n.dead then all = all + 1 if n.home == s then ps[#ps + 1] = n end end end
  s.pop = #ps
  if S.has(s, "school") > 0 then                -- everyone learns what the town knows
    for _, n in ipairs(ps) do for t in pairs(s.know) do if not n.know[t] then M.learnTech(n, t, "school") break end end end
  end
  if not s.nat and #ps >= 2 and #s.blds >= 4 and W.t - s.born > 200 then W.nationFrom(s) end
  if #ps == 1 and W.t - s.born > 150 and not ps[1].trek then      -- someone left alone moves to the next town
    local best, bd
    for _, o in ipairs(W.towns) do
      local d = abs(o.x - s.x)
      if o ~= s and o.pop >= 1 and o.pop < 8 and not (s.nat and o.nat and s.nat ~= o.nat and W.relOf(s.nat, o.nat).st == "war") and (not bd or d < bd) then best, bd = o, d end
    end
    if best then S.join(ps[1], best) return W.tell(ps[1].name .. " was left alone and moved to " .. best.name .. ".") end
  end
  if #ps >= 2 and all + (W.births or 0) < CFG.MAX_NPCS and s.stock.food >= 6 and S.sum(s, "house") > #ps and W.t - (s.birth or s.born) > 110 then
    s.birth, s.stock.food, W.births = W.t, s.stock.food - 5, (W.births or 0) + 1
    local a, b = U.pick(ps), U.pick(ps)
    A.spawn("human", s.x, W.groundAt(s.x) + 1.6, function(l)
      W.births = W.births - 1
      local c = l and W.awaken(A.adopt(l).top, a, b)
      if c then S.join(c, s) W.tell("A child was born in " .. s.name .. ": " .. c.name .. " (family of " .. a.name .. ").") end
    end, nil, B.copy(a))
  end
  if #ps < 5 then return end                    -- a crowded town: someone ambitious leaves
  table.sort(ps, function(a, b) return a.tr.lead + a.tr.curious > b.tr.lead + b.tr.curious end)
  local n, f = ps[1], ps[#ps]
  if W.t - (s.colony or s.born) > 150 and #W.towns < 5 then
    s.colony = W.t
    local x = W.freeLand(s.x)
    if not x then return end
    n.trek, f.trek = {x = x, nat = rnd() < 0.3 and s.nat or nil}, {x = x, follow = n}
    W.tell(n.name .. " and " .. f.name .. " left " .. s.name .. " to look for a new home.")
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
function W.people(nat)                           -- population, buildings and weapons of a country
  local l, bl, arms = {}, 0, 0
  for _, s in ipairs(W.towns) do if s.nat == nat then bl = bl + #s.blds end end
  for _, n in ipairs(W.npcs) do if not n.dead and n.home and n.home.nat == nat then l[#l + 1] = n arms = arms + (n.tools.fight and n.tools.fight.p or 1) end end
  return l, arms + bl * 0.1
end
function W.elect(nat)                            -- the strongest personality leads
  local best, bv
  for _, n in ipairs(W.people(nat)) do
    local v = n.tr.lead - (n.age < 150 and 9 or 0)       -- children only lead if nobody else is left
    for _, k in pairs(n.skill) do v = v + k * 0.4 end
    if not bv or v > bv then best, bv = n, v end
  end
  nat.leader = best
  return best and best.name or "nobody"
end
function W.nationFrom(s)
  if s.nat then return end
  local used, col = {}, nil
  for _, o in ipairs(W.nations) do used[o.col] = true end
  for _, c in ipairs(COLORS) do if not used[c] then col = col or c end end
  s.nat = {id = W.id(), name = T.land(), col = col or U.pick(COLORS), war = 0, tired = 0}
  W.nations[#W.nations + 1] = s.nat
  W.tell("The country of " .. s.nat.name .. " was founded! Capital: " .. s.name .. ", leader: " .. W.elect(s.nat) .. ".")
  S.recolor(s)
end
function W.relOf(a, b)
  local k = U.pair(tostring(a.id), tostring(b.id))
  local r = W.rel[k] or {op = 0.1, st = "peace", since = W.t, cool = W.t + 60, a = a, b = b, k = {}, raz = {}}
  W.rel[k] = r
  return r
end
function W.hostile(n, o)
  local a, b = n.home and n.home.nat, o.home and o.home.nat
  if a and b and a ~= b then return W.relOf(a, b).st == "war" end
  return not (n.home and n.home == o.home) and (n.bond[o.id] or 0) < -0.7 and n.tr.kind < 0.4
end
function W.atWar(nat)
  for _, r in pairs(W.rel) do if r.st == "war" and (r.a == nat or r.b == nat) then return r, r.a == nat and r.b or r.a end end
end
function W.dissolve(x)                           -- a country disappears
  for i, c in ipairs(W.nations) do if c == x then remove(W.nations, i) break end end
  for k, q in pairs(W.rel) do if q.a == x or q.b == x then W.rel[k] = nil end end
end
function W.declare(r, a, b, why)
  r.pa, r.pb = #W.people(r.a), #W.people(r.b)
  r.st, r.since, r.k, r.raz = "war", W.t, {}, {}
  W.tell("WAR! " .. a.name .. " declared war on " .. b.name .. " (" .. why .. ").")
  for _, c in ipairs({a, b}) do for _, n in ipairs(W.people(c)) do M.remember(n, "war", a.name .. " went to war with " .. b.name, 4) end end
end
function W.endWar(r, w, conquest)
  local loser = w and (w == r.a and r.b or r.a)
  r.st, r.since, r.cool, r.op = "peace", W.t, W.t + 420, min(1, r.op + 0.25)
  for _, p in ipairs({r.a, r.b}) do              -- leaders learn from how the war ended
    p.war, p.tired = U.lerp(p.war, (p == w and 0.5 or p == loser and -0.7 or -0.2) - 0.12 * (r.k[p == r.a and r.b.id or r.a.id] or 0), 0.5), 1
  end
  if not w then return W.tell(r.a.name .. " and " .. r.b.name .. " signed a peace treaty.") end
  local home
  for _, s in ipairs(W.towns) do if s.nat == w then home = home or s end end
  for _, s in ipairs(W.towns) do
    if s.nat == loser then
      for k, v in pairs(s.stock) do local q = floor(v * 0.4) s.stock[k] = v - q if home then home.stock[k] = home.stock[k] + q K.move(s, home, k, q) end end
      if conquest then s.nat = w S.recolor(s) end
    end
  end
  if conquest then W.dissolve(loser) end
  W.tell(conquest and w.name .. " conquered " .. loser.name .. "." or "The war is over: " .. w.name .. " won, " .. loser.name .. " paid reparations.")
end
function W.diplomacy()
  for _, a in ipairs(W.nations) do
    local l = a.leader
    if not l or l.dead or l.home.nat ~= a then W.tell("The new leader of " .. a.name .. " is " .. W.elect(a) .. ".") end
    a.tired = max(0, a.tired - 0.03)
  end
  for _, s in ipairs(W.towns) do                -- distant towns want independence
    local old = s.nat
    if old and s.pop >= 3 and old.leader and old.leader.home ~= s and W.t - (s.reb or s.born) > 240 and rnd() < 0.05 then
      s.reb, s.nat = W.t, nil
      W.nationFrom(s)
      W.relOf(old, s.nat).op = -0.5
      return W.tell("REVOLT! " .. s.name .. " broke away from " .. old.name .. ".")
    end
  end
  for i = 1, #W.nations do for j = i + 1, #W.nations do
    local a, b = W.nations[i], W.nations[j]
    local r = W.relOf(a, b)
    local la, sa = W.people(a)
    local lb, sb = W.people(b)
    local pa, pb = #la, #lb
    if r.st ~= "war" and pa * pb == 0 then       -- a country without people falls apart
      local x = pa == 0 and a or b
      for _, s in ipairs(W.towns) do if s.nat == x then s.nat = nil S.recolor(s) end end
      W.dissolve(x)
      return W.tell("The country of " .. x.name .. " fell apart.")
    elseif r.st == "war" then
      local d = W.t - r.since
      local ga, gb = (r.k[a.id] or 0) * 2 + (r.raz[a.id] or 0) * 0.25, (r.k[b.id] or 0) * 2 + (r.raz[b.id] or 0) * 0.25
      if d < 130 then                            -- the bravest are called to the front
        for _, l in ipairs({la, lb}) do
          table.sort(l, function(p, q) return p.tr.brave > q.tr.brave end)
          for q = 1, math.ceil(#l * 0.4) do local n = l[q] if n.hp > 60 and n.hunger < 0.8 and n.age > 40 then n.order = {a = "fight", t = W.t + 14, k = 1.6} end end
        end
      end
      if pa * pb == 0 or pa <= (r.a == a and r.pa or r.pb) * 0.55 or pb <= (r.a == a and r.pb or r.pa) * 0.55 then return W.endWar(r, pa >= pb and a or b, true)
      elseif d > 90 and abs(ga - gb) >= 4 then W.endWar(r, ga > gb and a or b)
      elseif d > 240 then W.endWar(r) end
    else
      local mood = 0
      for _, l in ipairs({la, lb}) do for _, n in ipairs(l) do mood = mood + (n.tr.kind - n.tr.brave) / (pa + pb) end end
      r.op = U.clamp(r.op * 0.985 + mood * 0.05 + (rnd() - 0.56) * 0.14, -1, 0.8)
      if rnd() < 0.055 then
        r.op = max(-1, r.op - 0.35)
        W.tell("Tension between " .. a.name .. " and " .. b.name .. ": " .. U.pick({"border stones were moved", "a storehouse was robbed", "both want the same ore field", "the leaders insulted each other"}) .. ".")
      end
      local x, y, k = a, b, (sa - sb) / (sa + sb + 1)
      if rnd() < 0.5 then x, y, k = b, a, -k end
      local ld = x.leader
      local war = x.war + (ld and ld.tr.brave - ld.tr.kind * 0.7 or 0) * 0.5 - r.op * 0.9 + k * 0.6 - x.tired * 0.8
      if CFG.WARS and W.t > r.cool and war > 0.4 + r.op * 0.6 and pa > 1 and pb > 1 and not W.atWar(a) and not W.atWar(b) then
        W.declare(r, x, y, r.op < -0.3 and "an old grudge" or k > 0 and "hunger for conquest" or "a border dispute")
      end
    end
  end end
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
  VH.drop(n)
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
        local h = HOW[t] two("tech", {t = called(TECH, t), a = called(KIND, h[1]), b = called(KIND, h[2])}) end)
      break
    end
  end
  for k in pairs(n.tried) do o.tried[k] = true end
  local war, foe
  if n.home and n.home.nat then war, foe = W.atWar(n.home.nat) end
  if war then add(1.5, function() two("war", {c = foe.name}) end)
  elseif n.home and n.home.nat and #W.nations > 1 then
    add(0.7, function() two("peace", {c = W.nations[W.nations[1] == n.home.nat and 2 or 1].name}) end)
  end
  for id, b in pairs(n.bond) do
    local e = W.byId(id)
    if e and e ~= o and abs(b) > 0.45 then
      add(0.9, function() M.feel(o, id, b * 0.2 * trust) two(b < 0 and "grudge" or "friend", {e = e.name}) end) break
    end
  end
  if n.hunger > 0.6 then add(1.3, function() two("hungry") end) end
  if n.home and n.home.project then add(1.0, function() two("plan", {b = called(BUILD, n.home.project.bp)}) end) end
  if n.brag then add(1.8, function() local i = n.brag n.brag = nil two("invent", {i = i}) end) end
  if n.ride and rnd() < 0.4 then add(0.8, function() two("ride", {i = n.ride.name}) end) end
  if W.tallest and rnd() < 0.3 then add(0.8, function() two("tower", {i = W.tallest}) end) end
  if not n.child then add(0.6, function() two("cube") end) end
  add(0.3, function() two("era", {z = ERAS[W.era()]}) end)
  if n.handT and n.god < 0.2 then add(0.7, function() two("hand") end) end
  if #n.mem > 0 then
    local m = U.pick(n.mem)
    if m.k == "born" then add(0, function() two("era", {z = ERAS[W.era()]}) end)
    elseif m.k == "loss" and m.who then add(1.1, function() two("sad", {e = m.who}) end)
    else add(0.8, function() two("past", {x = floor(m.t / 120) + 1, y = m.s}) end) end
  end
  table.sort(opts, function(a, b) return a[1] > b[1] end)
  opts[1][2]()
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
      j.w = (j.w or 0) + dt * (0.5 + n.skill.gather) * (tl and tl.p or 1) / 1.6
      n.swing = max(n.swing or 0, (j.w % 1) > 0.7 and 1 or 0)
      while j.w >= 1 do
        j.w = j.w - 1
        local q = min(1, floor(nd.amt))
        if q <= 0 or room(n) <= 0 then
          n.sites[nd.id] = U.lerp(n.sites[nd.id] or 2, j.got, 0.5)   -- learn how good this place is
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
    j.w = (j.w or 0) + dt * (1 + n.skill.craft) * (n.home and S.has(n.home, "library") > 0 and 1.4 or 1)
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
      local A1, B1 = called(KIND, j.a), called(KIND, j.b)
      if first then W.tell("DISCOVERY: " .. n.name .. " combined " .. A1 .. " and " .. B1 .. " and discovered " .. called(TECH, t) .. "!") end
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
    j.w = (j.w or 0) + dt * (0.7 + n.skill.craft) * shop
    n.swing = max(n.swing or 0, (j.w % 0.7) > 0.5 and 1 or 0)
    if j.w < 3.5 then return end
    M.practice(n, "craft", 0.05)
    if j.v then
      if not M.afford(n, VH.KIND[j.v].c) then return -0.1 end
      VH.build(n, j.v)
      W.tell(n.name .. " built the " .. n.ride.name .. ".")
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
    n.tools[r.g.use] = {kind = r.t, p = r.p * (0.9 + 0.2 * n.skill.craft), name = r.d and r.d.name or m.hv .. " " .. r.t, far = r.g.far, g = g, m = m, own = r.d and true or nil}
    B.hold(n, n.tools[r.g.use])
    n.made = (n.made or 0) + 1
    return 0.5 + j.gain * 0.8
  end,
}
X.invent = {                                    -- design its own tool: try, measure, keep it if it's better
  start = function(n, j)
    local c = {}
    for t, g in pairs(GEAR) do if n.know[t] and M.afford(n, g.c) then c[#c + 1] = t end end
    if not n.home or n.skill.craft < 0.08 or #c == 0 then return false end
    j.item = U.pick(c)
  end,
  tick = function(n, j, dt)
    local s, g = n.home, GEAR[j.item]
    if not B.walk(n, s.x - 1.5, 2) then return end
    j.w = (j.w or 0) + dt * (0.6 + n.skill.craft)
    n.swing = max(n.swing or 0, (j.w % 0.6) > 0.4 and 1 or 0)
    if j.w < 4 then return end
    if not M.afford(n, g.c) then return -0.1 end
    local used, gene, d = {}, {}, s.design[g.use]
    for k, q in pairs(g.c) do used[k] = M.spend(n, k, q) end
    for i = 1, 4 do gene[i] = U.clamp((d and d.gene[i] or 0.5) + U.gauss() * 0.3, 0, 1) end
    local p = M.power(g.p, g.use, gene)
    M.practice(n, "craft", 0.05)
    if p <= (d and M.power(GEAR[d.base].p, g.use, d.gene) or g.p * 0.95) + 0.03 then return -0.12 end
    local nm, m = T.word() .. " " .. j.item, TL.materials(n, used)
    s.design[g.use] = {gene = gene, base = j.item, p = p, name = nm, by = n.name}
    n.tools[g.use] = {kind = j.item, p = p, name = nm, far = g.far, g = gene, m = m, own = true}
    B.hold(n, n.tools[g.use])
    n.brag = nm
    W.tell("INVENTION: " .. n.name .. " designed a new tool: the " .. nm .. ", made of " .. m.hv .. " and " .. m.wood .. " (power " .. ("%.1f"):format(p) .. ").")
    M.remember(n, "invent", "I invented the " .. nm, 4)
    return 1.4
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
    if done then M.remember(n, "build", "we built " .. T.a(called(BUILD, done)) .. " in " .. s.name, 2.5) return j.r + 1 end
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
      if m.home and abs(m.x - m.home.x) < 12 then def = min(0.65, S.sum(m.home, "def")) end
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
X.guard = {start = function() return false end}      -- the mind knows this one too, but nobody stands guard any more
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
        if k.nat then W.tell(s.name .. " is the newest town of " .. k.nat.name .. ".") end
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
  n.lonely = min(1, n.lonely + dt * 0.006 * (n.know.music and 0.8 or 1))
  if n.hunger >= 1 then n.hp = n.hp - dt * 0.2
  elseif n.hp < 100 and not (n.hitT and W.t - n.hitT < 4) then n.hp = min(100, n.hp + dt * 0.5 * (n.know.medicine and 1.7 or 1) * (n.home and S.has(n.home, "hospital") > 0 and 1.6 or 1)) end
  if n.hp <= 0 then return F.die(n) end
  -- look around and remember
  n.eye = (n.eye or 0) + dt
  if n.eye > 0.8 then
    n.eye = 0
    local b = floor(n.x / 5)
    if not n.seen[b] then n.fresh = (n.fresh or 0) + 1 end
    n.seen[b] = (n.seen[b] or 0) + 0.1
    for _, nd in ipairs(W.nodes) do if abs(nd.x - n.x) < 9 and not n.sites[nd.id] then n.sites[nd.id] = 4 end end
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
  local W0, H0, n = 0.8, 1.3, 8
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
  local light = {{1, 1, 1}, {1, 0.96, 0.80}, {0.93, 0.88, 1}}
  for i = 0, 3 do piece({kind = "flash", rot = i * 22.5, z = 80, c = {1, 1, 1}}) end          -- four turned squares make a disc
  for i = 0, 2 do for q = 0, 3 do piece({kind = "glow", i = i, rot = q * 22.5 + i * 7, z = 72 - i, c = light[i + 1]}) end end
  for i = 0, 11 do piece({kind = "ray", an = i * math.pi / 6 + 0.1, long = i % 2 == 0 and 1 or 0.62, z = 69, c = light[i % 3 + 1]}) end
  for i = 0, 20 do                 -- the seven symbols fly out again as sparks
    piece({kind = "spark", an = i * 2.39996, v = 6 + 9 * ((i * 0.618) % 1), rot = 45, z = 78, c = U.mix(GLYPH[i % 7 + 1][2], {1, 1, 1}, 0.25)})
  end
  for i = 0, 27 do piece({kind = "ring", an = i * math.pi / 14, n = 28, late = 0, z = 75, c = {0.95, 0.98, 1}}) end
  for i = 0, 23 do piece({kind = "ring", an = i * 2 * math.pi / 24, n = 24, late = 0.16, z = 74, c = {0.8, 0.7, 1}}) end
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
    else
      local r = radius(max(0, t - p.late))
      x, y = x + r * math.cos(p.an), y + r * sin(p.an)
      rot = p.an * 57.29578 + 90
      w, h = 2 * math.pi * r / p.n * 1.12 + 0.1, 0.45 + min(1.5, r * 0.06)
      a, done = max(0, 0.9 - 0.7 * r / BL.max) * (p.late > 0 and 0.6 or 1), r >= BL.max
      if y < W.groundAt(x) - 1.5 then a = 0 end          -- the part below the ground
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
local function num(f) local v = try(f) return type(v) == "number" and v or 0 end

---------------------------------------------------------------- awakening
W.tech, W.sleep, W.names = {}, {}, {}
local H
function W.awaken(e, pa, pb)
  if not A.valid(e) then return end
  local n = {id = W.id(), tr = M.traits(pa, pb), skill = {}, know = {}, tried = {}, mem = {}, bond = {}, met = {}, sites = {}, seen = {}, inv = {}, tools = {}, jump = {}, xp = {},
    hunger = 0.2 + rnd() * 0.2, energy = 0.8 + rnd() * 0.2, lonely = 0.3 + rnd() * 0.3, hp = 100, god = 0.2, age = pa and 0 or 200, dir = 1, rr = 0.5, rt = 12, flash = 1.6, name = T.person(W.names)}
  B.attach(n, e)
  n.own = A.mine[n.body.key]
  n.w, n.cnt = M.new(pa, pb)
  for k, v in pairs(M.SKILL) do n.skill[k] = v end
  if pa then
    n.child = true
    M.remember(n, "born", "I was born", 3)
    for _, p in ipairs({pa, pb}) do
      n.bond[p.id], p.bond[n.id], n.met[p.id], p.met[n.id] = 0.8, 0.8, true, true
      for t in pairs(p.know) do n.know[t] = true end
    end
  else M.remember(n, "cube", "a wave of light went through me and I began to think", 6) end
  M.community(n, pa and pa.home or W.towns[1])
  W.npcs[#W.npcs + 1] = n
  return n
end
function W.notice(b)                             -- a body: it sleeps until the wave of knowledge reaches it
  if W.seen[b.key] then return end
  for k in pairs(b.keys) do W.seen[k] = true end
  W.seen[b.key] = true
  if #W.npcs + #W.sleep < 60 then W.sleep[#W.sleep + 1] = b end
end
function W.discover()                            -- find the NPCs in the scene, whatever their kind
  for _, e in ipairs(A.list(try(function() return inputs.array_entity.npcs end))) do if not W.seen[A.key(e)] then W.notice(A.adopt({e})) end end
  for _, e in ipairs(A.scan()) do
    local k = A.key(e)
    if A.mine[k] then W.seen[k] = true end
    if not W.seen[k] then
      local b, key = A.body(e)
      if b then
        local x, y = A.pos(b.core)
        local known = A.mine[key] or not x
        if A.anon or A.id(e) == nil then for _, n in ipairs(W.npcs) do if x and abs(n.x - x) < 1.6 and abs(n.y - y) < 2.6 then known = true end end end
        if known then for q in pairs(b.keys) do W.seen[q] = true end else W.notice(b) end
      elseif A.bodies[key] == false then W.seen[k] = true end      -- surely not alive
    end
  end
end
function W.newcomer(x, y, cb)                    -- one more body, copied from somebody
  local b = W.sleep[1] or W.npcs[1] and W.npcs[1].body
  A.spawn("human", x, y, function(l) cb(l and l[1] and A.adopt(l) or nil) end, nil, b and {id = A.id(b.top) or b.top, e = b.top})
end
function W.rouse()                               -- the wave has passed through someone: they begin to think
  for i = #W.sleep, 1, -1 do
    local b = W.sleep[i]
    local x, y = A.pos(b.core)
    if not x then remove(W.sleep, i)
    elseif not BL.on or BL.r >= BL.max or sqrt((x - BL.x) ^ 2 + (y - BL.y) ^ 2) <= BL.r then
      remove(W.sleep, i)
      local n = A.e(b.core, "hp") ~= 0 and W.awaken(b.top)
      if n then
        W.woke = (W.woke or 0) + 1
        n.reply = {k = "wake", t = A.now + 0.5 + W.woke % 8 * 0.8}
      end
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
function Q.make()                                -- the crystal and the invisible core that can be touched
  if Q.asked or not (P.nat.nice or Q.t > 3 and P.nat.plain or A.state("block").dead and A.state("mat_nice").dead) then return end      -- a nice material, or after a while a crate
  Q.asked = true
  Q.none = not P.take(Q.x, Q.y, {0.7, 0.4, 1}, function(e)
    A.log("[cube] 2/4 " .. (e and "crystal made of " .. P.kindOf[e] or "no object can be spawned, the crystal stays invisible"))
    if not e then Q.none = true return end
    if Q.st ~= "ready" then return P.give(e) end
    P.size(e, 1.3, 1.9)
    A.e(e, "freeze", false) A.e(e, "collide", true) A.color(e, {0.7, 0.4, 1}, 0.02)
    Q.e = e
    CR.build(Q.x, Q.y)
  end)
end
function Q.tick(dt)
  Q.t = Q.t + dt
  local e = Q.e
  if Q.st == "ready" then
    Q.make()
    if Q.t > 2.5 then W.fill() end
    if e and A.valid(e) then                     -- touching or moving the core starts everything
      local x = A.pos(e)
      if Q.lx and x and abs(x - Q.lx) > 0.1 then Q.go() end
      A.setPos(e, Q.x, Q.y) A.setVel(e, 0, 0)
      Q.lx = Q.x
    end
    if num(function() return inputs.num.start end) > 0 or Q.t > 25 or Q.none and Q.t > 6 then Q.go() end      -- if nobody touches it, it starts by itself
    CR.x, CR.y = Q.x, Q.y + 0.12 * sin(Q.t * 1.8)
    CR.draw(dt, 0.9)
    local c = 0
    for _, p in ipairs(CR.parts) do if p.e then c = c + 1 end end
    -- wait for the crystal, but never for long: the minds matter more than the picture
    if Q.want and (c > 0 and c >= #CR.parts * 0.95 or Q.none or A.now - Q.want > 5) then
      Q.st, Q.t = "rise", 0
      if e then A.e(e, "collide", false) A.e(e, "freeze", true) A.color(e, {0, 0, 0}, 0) end
      W.fill()
      W.tell("The Crystal of Knowledge awakens...")
    end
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
    if k < 1 then return end
    Q.st = "done"
    for _, p in ipairs(CR.parts) do P.drop(p) end
    CR.parts = {}
    if e then P.give(e) end
    local lows = {}                              -- the ground is where most of the sleepers stand
    for _, b in ipairs(W.sleep) do if A.valid(b.core) then local t = {} B.attach(t, b.top) lows[#lows + 1] = t.y - t.foot end end
    table.sort(lows)
    W.gy = lows[floor(#lows / 2) + 1] or W.gy
    BL.start(Q.x, Q.y + Q.up)
    W.awake, W.wokeT = true, A.now
    A.log("[cube] 4/4 the wave is running, NPCs found: " .. #W.sleep .. " (" .. (A.how or "?") .. ")")
    W.discover()
    W.seedNodes()
    H.build()
    H.set(3)
    W.tell("The crystal burst into light! A wave of knowledge races across the world, and everyone it touches begins to think.")
  end
end

---------------------------------------------------------------- speed bar
H = {lv = 3, seg = {}}
local SPEEDS = {0, 0.5, 1, 2, 3, 5, 10, 20, 40}
function H.build()
  for i = 1, #SPEEDS + 1 do
    P.take(W.cx, W.gy + 7, {1, 1, 1}, function(e)
      if not e then return end
      local knob = i > #SPEEDS
      P.size(e, knob and 0.45 or 0.6, knob and 0.8 or 0.35) A.e(e, "order", knob and 41 or 40)
      if knob then A.e(e, "freeze", false) H.knob = e else H.seg[i] = e end      -- so a finger can drag it
      H.dirty = true
    end)
  end
end
function H.set(i) H.lv = U.clamp(i, 1, #SPEEDS) W.speed = SPEEDS[H.lv] H.dirty = true end
function H.tick()
  local v = num(function() return inputs.num.speed end)        -- a number from a normal chip
  if v ~= (H.v or 0) then
    H.v = v
    for i, s in ipairs(SPEEDS) do if v > 0 and s <= v then H.set(i) end end
  end
  local cx, cy = xy(A.m("campos"))
  local h = A.m("camsize")
  if cx then cy = cy + (type(h) == "number" and h > 2 and h < 60 and h or 8) - 1.2 else cx, cy = W.cx, W.gy + 7 end
  local n, x0 = #SPEEDS, cx - (#SPEEDS - 1) * 0.34
  if H.dirty or cx ~= H.cx or cy ~= H.cy then
    for i, e in pairs(H.seg) do
      local k = i / n
      A.setPos(e, x0 + (i - 1) * 0.68, cy)
      if H.dirty then A.color(e, i <= H.lv and {0.2 + 0.8 * k, 0.9 - 0.6 * k, 0.25} or {0.2, 0.2, 0.22}, i <= H.lv and 1 or 0.6) end
    end
    H.dirty, H.cx, H.cy = false, cx, cy
  end
  local e = H.knob
  if not e or not A.valid(e) then return end
  local x = A.pos(e)
  if H.kx and x and abs(x - H.kx) > 0.1 then     -- the player is dragging the knob
    H.drag = A.now
    H.off = U.clamp(x - x0, 0, (n - 1) * 0.68)
    local i = floor(H.off / 0.68 + 0.5) + 1
    if i ~= H.lv then H.set(i) end
  end
  if not H.drag or A.now - H.drag > 0.4 then H.off, H.drag = (H.lv - 1) * 0.68, nil end
  H.kx = x0 + H.off
  A.setPos(e, H.kx, cy) A.setVel(e, 0, 0)
end

---------------------------------------------------------------- main flow
local errs = 0
local function red(s)                            -- the first error: its line number appears in red in the sky
  for i = 1, #s do for r = 1, 5 do
    local d = tonumber(s:sub(i, i)) * 5 + r
    local v = tonumber(("75557262277174771717557117471774757711117575775717"):sub(d, d))
    for b = 0, 2 do if floor(v / 2 ^ b) % 2 == 1 then P.put({x = W.cx + i * 1.3 - b * 0.3, y = W.gy + 9 - r * 0.3, w = 0.3, h = 0.3, c = {1, 0.1, 0.1}, a = 1, z = 90}) end end
  end end
end
local function guard(f, ...)
  local ok, e = pcall(f, ...)
  if not ok then
    errs = errs + 1
    W.err = tostring(e)
    if errs <= 5 then A.log("[cube error] " .. W.err) end
    if errs == 1 then try(red, W.err:match(":%(?(%d+)") or "0") end
  end
  return ok
end
function W.fill()                                -- too few NPCs in the scene? then some more of the same kind arrive
  if W.filled then return end
  W.filled = true
  W.discover()
  for i = 1, CFG.MIN_NPCS - #W.sleep do W.newcomer(W.cx + (i % 2 * 2 - 1) * (5 + i * 2), W.gy + 1.8, function(b) if b then A.mine[b.key] = true W.notice(b) end end) end
end
function W.setup()
  if W.ready then return end
  W.ready = true
  IT.load()
  local x, y = xy(A.m("chippos"))
  if not x then local c = A.wrap(A.m("chipent")) if c then x, y = A.pos(c) end end
  if not x then x, y = xy(A.m("campos")) end
  W.cx, W.gy = x or 0, (y or 1) - 0.5
  Q.x, Q.y, Q.st = W.cx, W.gy + 2.4, "ready"
  W.discover()                                   -- starts the search for NPCs
  A.log("[cube] 1/4 the code is running, " .. #IT.names .. " objects known. Activate the chip or move the crystal")
end
function W.step(dt)                              -- one step of the simulation
  W.t, W.sub = W.t + dt, dt
  local alive = 0
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then
      alive = alive + 1
      if not guard(X.step, n, dt) then n.job, n.goal = nil, nil end      -- one NPC's error must not affect the others
    elseif A.now - n.deadT > 25 and (n.own or not A.valid(n.root)) then
      if A.valid(n.root) then B.destroy(n) end
      remove(W.npcs, i)
    end
  end
  W.growNodes(dt)
  for _, s in ipairs(W.towns) do S.tick(s, dt) end
  W.dipT = (W.dipT or 0) + dt
  if W.dipT > 12 then W.dipT = 0 W.diplomacy() end
  W.wander = (W.wander or 0) + dt
  if alive + (W.births or 0) < CFG.MIN_NPCS and W.wander > (alive < 4 and 40 or 100) then      -- new wanderers arrive when few people are left
    W.wander, W.births = 0, (W.births or 0) + 1
    W.newcomer(W.cx + (rnd() - 0.5) * 30, W.groundAt(W.cx) + 1.8, function(b)
      W.births = W.births - 1
      local n = b and W.awaken(b.top)
      if n then W.tell("A wanderer arrived from far away: " .. n.name .. ".") end
    end)
  end
end
function W.tick(dt)
  W.rouse()
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      if not B.read(n) then
        n.vanish = (n.vanish or 0) + 1
        if n.vanish > 2 then
          n.dead, n.deadT = true, A.now - 99
          W.tell(n.name .. " suddenly vanished.")
        end
      end
      if n.flash then
        n.flash = n.flash - dt
        B.tint(n, n.flash > 0 and {1, 0.95, 0.6 + 0.4 * sin(A.now * 20)} or n.home and U.shade(W.colorOf(n.home), 0.55) or {1, 1, 1})
        if n.flash <= 0 then n.flash = nil end
      end
      if n.reply and A.now > n.reply.t then local r = n.reply n.reply = nil W.say(n, r.k, r.v, true) end
    end
  end
  local total = dt * W.speed
  for _ = 1, math.ceil(total / 0.5) do W.step(total / math.ceil(total / 0.5)) end
  for _, n in ipairs(W.npcs) do if not n.dead then B.drive(n, dt) end end
  FX.tick(dt)
  S.anim(dt)
  P.sweep()
  if A.now - (W.scanT or -9) > 3 then W.scanT = A.now W.discover() W.settle() end
  if not W.debug and A.now - W.wokeT > 15 then
    W.debug = "NPCs: " .. #W.npcs .. " (" .. concat(U.keys(A.kinds or {}), ", ") .. "), found by " .. (A.how or "?") .. ", walking by " .. (B.WAYS[W.wayKnown and W.way] or "?") ..
      " | OBJECTS: " .. IT.report() .. " | MISSING: " .. A.report() .. (W.err and " | ERROR: " .. W.err or "")
    A.log("[bridge] " .. W.debug)
  end
end
function W.settle()                              -- put resources and buildings on the ground as the terrain is learned
  local function fit(o, x, list)
    local g = W.ground[floor(x / 3)]
    if not g or o.loose or abs(g - (o.g or W.gy)) < 0.2 then return end
    local up = g - (o.g or W.gy)
    o.g = g
    for _, sl in ipairs(list) do
      sl.y = sl.y + up
      if sl.py then sl.py = sl.py + up end
      if sl.e then A.setPos(sl.e, sl.x, sl.y) end
    end
  end
  for _, nd in ipairs(W.nodes) do fit(nd, nd.x, nd.ents) end
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do fit(b, b.x + b.w / 2, b.blocks) end end
end
local function emit()
  outputs.string.chat = W.chat
  outputs.string.event = W.event
  if A.ticks % 10 > 0 then return end
  outputs.string.debug = W.debug or ""
  local c, iq = 0, 0
  for _, n in ipairs(W.npcs) do if not n.dead then c, iq = c + 1, iq + M.iq(n) end end
  iq = floor(iq / max(1, c))
  outputs.string.status = W.awake and "x" .. W.speed .. " | Day " .. W.day() .. " | " .. ERAS[W.era()] .. " | Population " .. c .. " | IQ " .. iq .. " | Towns " .. #W.towns .. " | Countries " .. #W.nations
    or "The Crystal of Knowledge is waiting: interact with it"
  outputs.num.speed_now = W.speed
  outputs.num.population = c
  outputs.num.iq = iq
end

---------------------------------------------------------------- functions the game calls
function OnInit()
  pcall(function() math.randomseed(os.time()) end)
  guard(W.setup)
end
function OnTick()
  local dt = A.clock()
  guard(W.setup)
  guard(IT.work)
  guard(A.pump)
  guard(A.look, W.awake and 8 or 80)
  guard(Q.tick, dt)
  guard(BL.tick, dt)
  if W.awake then guard(H.tick) guard(W.tick, dt) end
  guard(emit)
end
function OnActivated()
  if A.ticks < 10 then return end                -- ignore the first signal while the chip starts
  if W.awake then H.set(H.lv % #SPEEDS + 1) else Q.go() end
end
function OnSpawned(requestId, entities) guard(A.onSpawned, requestId, entities) end
try(function() CUBE_TEST(W, M, CFG, P, {D = D, TL = TL, NL = NL, K = K, S = S, FX = FX, A = A, VH = VH, B = B, X = X, Q = Q, CR = CR, BL = BL, IT = IT, ROLE = ROLE}) end)       -- only for the test scene; does nothing in the game
