-- =====================================================================
--                         BLACK SYMBIOTE  v6
--              Melon Playground  /  Melon Sandbox  Lua Chip
-- =====================================================================
--  HOW TO USE
--   1. Paste ALL of this at the END of the chip's code (below the
--      example) and press the save button.
--   2. In the chip's SETTINGS raise the instruction limit to 50000.
--   3. Put a few people near the camera and activate the chip.
--
--  WHAT IT DOES
--   JAR       A wobbling black jelly with white eyes lives in a glass
--             jar. It sloshes, presses against the glass, reaches up
--             and slams the jar so it rattles.
--   FREE      When the jar breaks the jelly splashes down and crawls
--             (stretch, pull) to the nearest person, then leaps on them.
--   ENTERING  It climbs up the leg and squeezes into the chest. The
--             person's eyes glow white.
--   BONDED    It hides inside, gets hungry, and steers its host towards
--             prey. If someone hurts its host it remembers them.
--   TRANSFORM Layer by layer: convulsions, black veins, the skin
--             darkens from the chest outward, black jelly bursts out,
--             settles on the limbs as muscle, the body grows 1.5x in
--             heaving pulses, tentacle legs and back tendrils sprout,
--             the face forms (big white eyes, fangs) and it roars.
--   MONSTER   Walks on tentacle legs like a spider and really hunts:
--             it fades almost invisible while stalking, leaps, shoots
--             webs that pin people, grabs with a tendril arm, lifts
--             them to its mouth and bites their head off, throws people
--             away, turns its arm into a blade that cuts off limbs, and
--             bursts spikes out of its body when surrounded.
--   WEAKNESS  Fire, loud noise and electricity force it out of the
--             body. Burning outside, it melts - if the fire goes away
--             in time, it pulls itself back together. Outside it lies
--             flat and shivers for a while.
--
--  The console reports what it is doing; if something goes wrong it
--  names it. If it misbehaves, send a screenshot of the console.
-- =====================================================================

-- ============================ SETTINGS ===============================
local C = {
  -- objects the chip spawns
  JAR = "glass_jar",
  PIECE = "plastic_plate",      -- resizable plate (0.4 wide) tinted black
  PIECE_BACKUP = "tennis_ball", -- used if the plate can't be spawned
  PIECE_BASE = 0.4,             -- width of the piece object at scale 1
  BACKUP_BASE = 0.128,
  SPAWN_PER_TICK = 12,          -- pieces requested per tick at start

  -- the jelly (soft body)
  JELLY = 12,                   -- particles around the edge
  JELLY_FILL = 4,               -- big pieces filling the middle
  JELLY_W = 0.62,               -- width on the ground
  JELLY_H = 0.26,               -- height
  CORE = 0.25,                  -- scale of the hidden physical core
  CRAWL_SPEED = 1.9,
  POUNCE = 1.3,                 -- leaps onto a person from this distance

  -- finding and entering a host
  SEEK = 45,
  BOND = 0.4,
  ENTER_TIME = 1.8,
  LEAVE_TIME = 1.1,

  -- the mind
  HUNGER_RATE = 0.02,           -- per second
  HUNGER_EAT = 0.45,
  AGGRO = 14,
  STALK_PUSH = 6,               -- how hard it steers a hidden host to prey
  GRUDGE_TIME = 60,             -- seconds it remembers who hurt its host

  -- transformation
  MORPH = 7,
  CALM = 3.5,
  GROW = 1.5,
  MONSTER_MAX = 40,

  -- monster body
  LEGS = 4,                     -- tentacle legs
  LEG_PTS = 5,
  BACK = 3,                     -- back tendrils
  BACK_PTS = 5,
  ARM_PTS = 10,                 -- the grabbing tendril
  TONGUE_PTS = 5,
  MUSCLE = 14,
  TEETH = 8,
  VEINS = 6,
  SPIKES = 6,
  WEB_PTS = 6,
  NET = 6,
  HEIGHT = 1.15,                -- how high the body is carried on its legs
  STRIDE = 0.55,
  SPEED = 3.2,                  -- walking speed
  LEAP = 8,

  -- attacks
  EAT = 0.9,
  GRAB = 8,
  WEB = 11,
  WEB_HOLD = 3,
  SLASH = 1.4,
  SPIKE_RANGE = 2.6,
  THROW = 14,
  COOLDOWN = 1.6,
  STEALTH = 0.15,               -- how visible it is while stalking

  -- weaknesses
  FIRE = 4,
  FIRE_OUT = 3,
  MELT = 4,
  REGROW = 5,
  NOISE = 8,
  NOISE_OUT = 6,
  VOLT = 0.5,                   -- voltage that hurts it
  VOLT_OUT = 1.5,
  STUN = 6,
  SWITCH = 0.02,                -- chance every 10 s to change body

  -- eyes (world units)
  EYE_W = 0.11, EYE_H = 0.17,
  GLOW = 0.04,

  -- chip speed
  SCAN_STEP = 12,
  HEARTBEAT = 5,
}

-- abilities can be switched off here
local FEATURE = { stealth = true, web = true, grab = true, slash = true,
  spikes = true, throw = true, leap = true, roar = true, regrow = true,
  electric = true, steer = true }

-- Melon people are 14 parts with these names (lower case, no spaces)
-- p = middle of the body (one per person), h = head, l = other limb
local LIVING = { middlebody = "p", head = "h", upperbody = "l", lowerbody = "l",
  legf = "l", lowerlegf = "l", footf = "l", legb = "l", lowerlegb = "l", footb = "l",
  armf = "l", handf = "l", armb = "l", handb = "l" }
local CUTTABLE = { "armf", "armb", "handf", "handb", "legf", "legb", "lowerlegf", "lowerlegb" }
local PERSON = { "melon", "pumpkin", "corn", "apple", "tomato", "robot",
                 "cactus", "coral", "dragon", "human", "living", "person" }
local NOTPERSON = { "neon", "seed", "slice", "jar", "plate", "juice", "flag",
                    "tree", "cooler", "light", "watermelon", "ball", "staff", "costume" }
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "firework",
                "minigun", "synthesizer", "guitar", "piano", "xylophone", "flutes" }
local ELECTRIC = { "tesla", "stun", "electric", "generator" }

-- ============================ ENGINE ================================
-- The game's entity functions, called directly by id. Anything missing is
-- replaced by a safe fallback and named in the console.
local NEED = { "isValid", "getPosition", "setPosition", "getName", "getChildren",
  "getHealth", "getMass", "addForce", "setVelocity", "getVelocity", "getColor",
  "setColor", "getScale", "setScale", "setAngle", "freeze", "freezeRotation",
  "setCollisionEnabled", "setGravityScale", "setDraggable", "setVisible",
  "isOnFire", "delete", "getFullBounds", "getVoltage" }
local RAW = __entity_raw
local R, MISSING = {}, {}
for _, k in ipairs(NEED) do
  local f = RAW and RAW[k]
  if f ~= nil then
    R[k] = f
  else
    MISSING[#MISSING + 1] = k
    R[k] = function(id, ...)
      local e = Entity(id)
      local m = e and e[k]
      if m then return m(e, ...) end
    end
  end
end

local sin, cos, abs, random, floor, sqrt = math.sin, math.cos, math.abs, math.random, math.floor, math.sqrt
local max, min, pi = math.max, math.min, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local DEG = 180 / pi

local function ok(id)
  if id == nil or id == 0 then return false end
  local v = R.isValid(id)
  return v == true or v == 1
end
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function pos(id) local x, y = R.getPosition(id) return x or 0, y or 0 end
local function vel(id) local x, y = R.getVelocity(id) return x or 0, y or 0 end
local function dist(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return sqrt(dx * dx + dy * dy) end
local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function band(k, a, b) return clamp((k - a) / (b - a), 0, 1) end
local function smooth(t) return t * t * (3 - 2 * t) end
local function sign(v) if v < 0 then return -1 end return 1 end
local function has(name, list)
  for i = 1, #list do if string.find(name, list[i], 1, true) then return true end end
  return false
end
local function lname(id) return string.lower(R.getName(id) or "") end
local function short(name) return (string.gsub(string.gsub(name, "clone", ""), "[^a-z]", "")) end
local function inNum(key, d)
  local t = inputs and inputs.num
  local v = t and t[key]
  if type(v) == "number" then return v end
  return d
end
local function massOf(id, d) local m = R.getMass(id) if type(m) ~= "number" or m <= 0 then return d end return m end
local function shake(id, a)
  if ok(id) then local m = massOf(id, 1) R.addForce(id, (random() - 0.5) * a * m, (random() - 0.5) * a * m) end
end
local function healthOf(id) local h = R.getHealth(id) if type(h) == "number" then return h end return 100 end
-- smooth organic wobble: sum of sines, -1..1
local function wob(t, seed) return (sin(t * 1.7 + seed) * 0.6 + sin(t * 3.1 + seed * 2.3) * 0.4) end

-- ============================ STATE =================================
local S = {
  state = "spawning", t0 = 0, now = 0, dt = 0, last = 0, tick = 0,
  started = 0, lastErr = -99, lastBeat = 0, errors = 0,
  -- objects
  jar = 0, jx = 0, jy = 0, jw = 0.22, jh = 0.3, core = 0, pending = {}, mine = {},
  pool = {}, requested = 0, toRequest = 0, base = 0.4, failed = 0,
  -- piece groups (filled by assign)
  jelly = {}, fill = {}, muscle = {}, legP = {}, backP = {}, armP = {}, tongueP = {},
  webP = {}, netP = {}, eyeP = {}, teethP = {}, veinP = {}, spikeP = {},
  -- the jelly
  gx = 0, gy = 0, dir = 1, melt = 1, slam = 0, slamDir = 1, wander = 0,
  jellyPts = nil, jellyScale = 1,
  -- host
  host = 0, parts = {}, known = {}, prep = 1, ready = false, collect = 0,
  head = 0, hands = {}, limbs = {}, upper = 0, lower = 0, top = 0, topY = nil,
  maxD = 0.01, footOff = 0.8, hp0 = 100, hpLast = 100, k = 0,
  -- the mind
  hunger = 0.35, anger = 0, fear = 0, prey = 0, act = nil, nextThink = 0,
  lastAttack = -99, lastSwitch = 0, lastLeap = -99, lastRoar = -99, roared = false,
  fed = 0, noPrey = 0, calmFor = 0, grudge = {}, alpha = 1, alphaKey = 10,
  fireT = 0, noiseT = 0, voltT = 0, avoid = 0, webs = {}, leaveTo = "free",
  -- monster body
  legs = nil, backs = nil, arm = nil, tongue = nil, floor = 0,
  -- world knowledge
  people = {}, heads = {}, fires = {}, noises = {}, cache = {}, eaten = {},
  ids = nil, n = 0, i = 1, np = {}, nr = {}, nh = {}, nf = {}, nn = {},
  names = {}, passes = 0, diag = 10,
  eyeKey = nil,
}

local function log(msg) print("[symbiote] " .. msg) end
local function setState(s)
  if s ~= S.state then log(S.state .. " -> " .. s) end
  S.state = s
  S.t0 = S.now
end
local function inState() return S.now - S.t0 end
local function readTime()
  local t = env and env.time and env.time()
  if type(t) == "number" then return t end
  return S.now + 1 / 30
end

-- ============================ BODIES ================================
local function childIds(id)
  local c = R.getChildren(id)
  if type(c) ~= "table" then return {} end
  local out = {}
  for i = 1, #c do
    local v = c[i]
    if type(v) == "table" then v = v._id end
    if type(v) == "number" then out[#out + 1] = v end
  end
  return out
end
local function bodyIds(id)
  local out = {}
  local a = childIds(id)
  for i = 1, #a do
    out[#out + 1] = a[i]
    local b = childIds(a[i])
    for j = 1, #b do out[#out + 1] = b[j] end
  end
  return out
end
local function alive(id)
  if S.eaten[id] or not ok(id) then return false end
  local hp = R.getHealth(id)
  return type(hp) ~= "number" or hp > 0
end
local function height(id)
  local x1, y1, x2, y2 = R.getFullBounds(id)
  if type(y1) == "number" and type(y2) == "number" then return y2 - y1 end
  return 0
end

-- ============================ SCANNER ===============================
-- p = person (middle of body), r = person as one object, h = head,
-- l = limb, n = noisy thing, e = electric thing, x = anything else
local function kindOf(id)
  local k = S.cache[id]
  if k then return k end
  k = "x"
  if not S.mine[id] then
    local name = lname(id)
    local s = short(name)
    if LIVING[s] then
      k = LIVING[s]
    elseif has(name, NOISY) then
      k = "n"
    elseif has(name, ELECTRIC) then
      k = "e"
    elseif has(name, PERSON) and not has(name, NOTPERSON)
       and (#childIds(id) >= 3 or height(id) >= 0.8) then
      k = "r"
    end
    -- remember which names exist, for the start-up report
    if S.passes == 0 and S.names[s] == nil then S.names[s] = k end
  end
  S.cache[id] = k
  return k
end

local function addPart(id)
  if S.known[id] or S.mine[id] then return end
  S.known[id] = true
  S.parts[#S.parts + 1] = { id = id }
  S.ready = false
end

local function reportNames()
  local list = {}
  for name, k in pairs(S.names) do
    if #list < 25 then list[#list + 1] = name .. "(" .. k .. ")" end
  end
  log("names seen: " .. table.concat(list, " "))
end

local function scanStep()
  if S.ids == nil then
    local ids = entity.all()
    if type(ids) ~= "table" then ids = {} end
    S.ids, S.n, S.i = ids, #ids, 1
    S.np, S.nr, S.nh, S.nf, S.nn = {}, {}, {}, {}, {}
  end
  local hx, hy
  if S.collect > 0 and ok(S.host) then hx, hy = pos(S.host) end
  for _ = 1, C.SCAN_STEP do
    if S.i > S.n then
      S.people = (#S.np > 0) and S.np or S.nr
      S.heads, S.fires, S.noises = S.nh, S.nf, S.nn
      S.ids = nil
      S.passes = S.passes + 1
      if S.collect > 0 then S.collect = S.collect - 1 end
      if S.passes == 1 then
        log("objects: " .. S.n .. "  people found: " .. #S.people ..
            (#S.np > 0 and " (by body parts)" or (#S.nr > 0 and " (as whole objects)" or "")))
        if #S.people == 0 then reportNames() end
      elseif #S.people == 0 and S.now - (S.lastNames or 0) > 15 then
        S.lastNames = S.now
        reportNames()
      end
      return
    end
    local id = S.ids[S.i]
    if type(id) == "table" then id = id._id end
    S.i = S.i + 1
    if ok(id) then
      local k = kindOf(id)
      if k ~= "x" then
        local x, y = pos(id)
        if k == "p" then
          if alive(id) then S.np[#S.np + 1] = id end
        elseif k == "r" then
          if alive(id) then S.nr[#S.nr + 1] = id end
        elseif k == "h" then
          S.nh[#S.nh + 1] = { id, x, y }
        elseif k == "n" then
          S.nn[#S.nn + 1] = { x, y }
        elseif k == "e" then
          S.nn[#S.nn + 1] = { x, y, true }
        end
        if hx ~= nil and (k == "p" or k == "h" or k == "l") and dist(x, y, hx, hy) < 1.0 then addPart(id) end
      end
      if yes(R.isOnFire(id)) then local x, y = pos(id) S.nf[#S.nf + 1] = { x, y } end
    end
  end
end

-- nearest person, measured mostly along the ground
local function nearest(x, y, range, skip)
  local best, bd = 0, range
  for i = 1, #S.people do
    local p = S.people[i]
    if p ~= skip and alive(p) then
      local px, py = pos(p)
      local d = abs(px - x) + abs(py - y) * 0.3
      if d < bd then best, bd = p, d end
    end
  end
  return best, bd
end
local function countNear(x, y, r, skip)
  local n = 0
  for i = 1, #S.people do
    local p = S.people[i]
    if p ~= skip and alive(p) then
      local px, py = pos(p)
      if dist(x, y, px, py) < r then n = n + 1 end
    end
  end
  return n
end
local function near(list, x, y, r)
  for i = 1, #list do if dist(x, y, list[i][1], list[i][2]) < r then return true end end
  return false
end
local function nearestOf(list, x, y)
  local bx, by, bd = nil, nil, 1e9
  for i = 1, #list do
    local d = dist(x, y, list[i][1], list[i][2])
    if d < bd then bx, by, bd = list[i][1], list[i][2], d end
  end
  return bx, by, bd
end
local function headNear(x, y, r)
  local best, bd = 0, r
  for i = 1, #S.heads do
    local h = S.heads[i]
    local d = dist(x, y, h[2], h[3])
    if d < bd and ok(h[1]) and not S.mine[h[1]] then best, bd = h[1], d end
  end
  return best
end
-- the parts of another person near their middle (for cutting limbs)
local function limbsOf(p)
  local px, py = pos(p)
  local out = {}
  local list = bodyIds(p)
  for i = 1, #list do out[#out + 1] = list[i] end
  if #out == 0 then
    -- separate limbs: look through the cache of known objects near them
    local ids = entity.all()
    if type(ids) == "table" then
      for i = 1, #ids do
        local id = ids[i]
        if type(id) == "table" then id = id._id end
        local k = S.cache[id]
        if k == "l" or k == "h" then
          local x, y = pos(id)
          if dist(x, y, px, py) < 1.0 then out[#out + 1] = id end
        end
      end
    end
  end
  return out
end

-- ============================ SPAWNING ==============================
-- every visible piece of the symbiote comes from one pool of objects
local GROUPS = {
  { "jelly", C.JELLY }, { "fill", C.JELLY_FILL }, { "muscle", C.MUSCLE },
  { "legP", C.LEGS * (C.LEG_PTS - 1) }, { "backP", C.BACK * (C.BACK_PTS - 1) },
  { "armP", C.ARM_PTS - 1 }, { "tongueP", C.TONGUE_PTS - 1 },
  { "webP", C.WEB_PTS - 1 }, { "netP", C.NET }, { "eyeP", 2 },
  { "teethP", C.TEETH }, { "veinP", C.VEINS }, { "spikeP", C.SPIKES },
}
local function totalPieces()
  local n = 0
  for i = 1, #GROUPS do n = n + GROUPS[i][2] end
  return n
end

local function request(alias, x, y, kind)
  local id = spawn.create(alias, x, y)
  if id ~= nil then S.pending[id] = { kind = kind, alias = alias, x = x, y = y } end
end

-- pieces are puppets: no gravity, no collision, can't be grabbed
local function puppet(id)
  R.freeze(id, true)
  R.setCollisionEnabled(id, false)
  R.setGravityScale(id, 0)
  R.setDraggable(id, false)
end

-- the hidden core: frozen in the jar / a body, physical on the ground
local function coreFree(on)
  local c = S.core
  if not ok(c) then return end
  R.freeze(c, not on)
  R.setCollisionEnabled(c, on)
  R.setGravityScale(c, on and 1 or 0)
end

local function assign()
  local i = 1
  for g = 1, #GROUPS do
    local name, count = GROUPS[g][1], GROUPS[g][2]
    local list = {}
    for _ = 1, count do
      if S.pool[i] then list[#list + 1] = S.pool[i] end
      i = i + 1
    end
    S[name] = list
  end
end

local function onSpawned(rid, list, reason)
  local req = S.pending[rid]
  S.pending[rid] = nil
  if req == nil then return end
  if list == nil or list[1] == nil then
    S.failed = S.failed + 1
    if S.failed <= 3 then log("could not spawn '" .. req.alias .. "' " .. tostring(reason or "")) end
    if (req.kind == "piece" or req.kind == "core") and req.alias ~= C.PIECE_BACKUP then
      request(C.PIECE_BACKUP, req.x, req.y, req.kind)
    end
    return
  end
  local id = list[1]
  if type(id) == "table" then id = id._id end
  for i = 1, #list do local v = list[i] if type(v) == "table" then v = v._id end S.mine[v] = true end
  if req.kind == "jar" then
    S.jar = id
    S.jx, S.jy = pos(id)
    local x1, y1, x2, y2 = R.getFullBounds(id)
    if type(x1) == "number" and type(x2) == "number" and x2 > x1 and x2 - x1 < 2 then
      S.jw, S.jh = x2 - x1, y2 - y1
    end
    log(string.format("jar ok=%s size=%.2fx%.2f", tostring(ok(id)), S.jw, S.jh))
    request(C.PIECE, S.jx, S.jy, "core")
    S.toRequest = totalPieces()
  elseif req.kind == "core" then
    S.core = id
    puppet(id)
    R.freezeRotation(id, true)
    R.setScale(id, C.CORE, C.CORE)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    R.setVisible(id, false)
  elseif req.kind == "piece" then
    puppet(id)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    R.setVisible(id, false)
    S.pool[#S.pool + 1] = id
    S.base = (req.alias == C.PIECE) and C.PIECE_BASE or C.BACKUP_BASE
    if #S.pool == 1 then
      local r, g, b = R.getColor(id)
      log("pieces: '" .. req.alias .. "' colour " .. tostring(r) .. "," .. tostring(g) .. "," .. tostring(b))
    end
  end
end

-- asks for the pieces a few at a time (keeps each tick light)
local function requestSome()
  local n = 0
  while S.toRequest > 0 and n < C.SPAWN_PER_TICK do
    request(C.PIECE, S.jx, S.jy - 30, "piece")
    S.toRequest = S.toRequest - 1
    n = n + 1
  end
end
-- ============================ DRAWING ===============================
-- puts a piece at x,y with a size in world units and an angle in degrees
local function place(id, x, y, w, h, angle)
  if id == nil then return end
  R.setPosition(id, x, y)
  R.setScale(id, max(w, 0.004) / S.base, max(h, 0.004) / S.base)
  R.setAngle(id, angle)
end
local function show(list, on, from, to)
  for i = from or 1, to or #list do if list[i] then R.setVisible(list[i], on) end end
end
local function paint(list, r, g, b, a)
  for i = 1, #list do if list[i] then R.setColor(list[i], r, g, b, a or 1) end end
end
local BLACK = { 0.02, 0.02, 0.03 }

-- a straight bar between two points (a joined segment)
local function bar(id, ax, ay, bx, by, thick)
  local len = dist(ax, ay, bx, by)
  place(id, (ax + bx) * 0.5, (ay + by) * 0.5, len + thick * 0.6, thick, atan2(by - ay, bx - ax) * DEG)
end

-- ============================ ROPES =================================
-- A rope is a chain of points with verlet physics: it hangs, swings and
-- whips. Point 1 is held by an anchor; the last point can be pulled to a
-- target. Tendrils, legs, the tongue and webs are all ropes.
local function newRope(n, seg, x, y)
  local r = { n = n, seg = seg, x = {}, y = {}, px = {}, py = {} }
  for i = 1, n do
    r.x[i], r.y[i] = x, y - (i - 1) * seg
    r.px[i], r.py[i] = r.x[i], r.y[i]
  end
  return r
end

local function ropeMoveAll(r, x, y)
  for i = 1, r.n do r.x[i], r.y[i], r.px[i], r.py[i] = x, y, x, y end
end

-- one physics step. ax,ay = anchor; tx,ty = target for the tip (or nil);
-- pull = 0..1 how strongly the tip goes to the target (1 = pinned);
-- grav = gravity; lift = upward muscle force (keeps tendrils raised);
-- floor = ground height the points can't go below (or nil)
local function ropeStep(r, ax, ay, tx, ty, pull, grav, lift, floor, damp)
  local n, x, y, px, py = r.n, r.x, r.y, r.px, r.py
  local dt = min(S.dt, 0.05)
  local g = (grav - lift) * dt * dt
  damp = damp or 0.96
  for i = 2, n do
    local vx, vy = (x[i] - px[i]) * damp, (y[i] - py[i]) * damp
    px[i], py[i] = x[i], y[i]
    x[i], y[i] = x[i] + vx, y[i] + vy - g
  end
  x[1], y[1] = ax, ay
  for _ = 1, 3 do
    if tx ~= nil and pull > 0 then
      x[n] = x[n] + (tx - x[n]) * pull
      y[n] = y[n] + (ty - y[n]) * pull
    end
    for i = 1, n - 1 do
      local dx, dy = x[i + 1] - x[i], y[i + 1] - y[i]
      local d = sqrt(dx * dx + dy * dy)
      if d > 0.0001 then
        local diff = (d - r.seg) / d
        if i == 1 then
          x[2], y[2] = x[2] - dx * diff, y[2] - dy * diff
        else
          x[i], y[i] = x[i] + dx * diff * 0.5, y[i] + dy * diff * 0.5
          x[i + 1], y[i + 1] = x[i + 1] - dx * diff * 0.5, y[i + 1] - dy * diff * 0.5
        end
      end
    end
    x[1], y[1] = ax, ay
    if floor ~= nil then
      for i = 2, n do if y[i] < floor then y[i] = floor end end
    end
  end
end

-- draws a rope with the pieces in list: thick at the root, thin at the tip
local function ropeDraw(r, list, thick0, thick1)
  for i = 1, r.n - 1 do
    local t = (i - 1) / max(1, r.n - 2)
    bar(list[i], r.x[i], r.y[i], r.x[i + 1], r.y[i + 1], lerp(thick0, thick1, t))
  end
end

-- ============================ CURVES ================================
-- A curved limb from A to B through a control point (cx, cy), drawn as
-- joined pieces: thick at the root, thin at the tip, with an optional
-- travelling wiggle. Much cheaper than a rope, used for legs and tendrils.
local function curve(list, ax, ay, cx, cy, bx, by, thick0, thick1, wiggle, phase)
  local n = #list
  if n == 0 then return end
  local len = dist(ax, ay, bx, by)
  local nx, ny = 0, 0
  if len > 0.001 then nx, ny = -(by - ay) / len, (bx - ax) / len end
  local px, py = ax, ay
  for i = 1, n do
    local t = i / n
    local u = 1 - t
    local x = u * u * ax + 2 * u * t * cx + t * t * bx
    local y = u * u * ay + 2 * u * t * cy + t * t * by
    if wiggle and wiggle > 0 then
      local w = sin(t * pi) * sin(S.now * 8 + i * 0.9 + (phase or 0)) * wiggle
      x, y = x + nx * w, y + ny * w
    end
    bar(list[i], px, py, x, y, thick0 + (thick1 - thick0) * t)
    px, py = x, y
  end
end

-- ============================ THE JELLY ==============================
-- The free symbiote is a soft body: particles on a dome, held to their
-- place by springs and to each other by links, pushed by gravity and the
-- ground. Every particle is drawn with a piece, and big pieces fill the
-- middle, so it looks like one wobbling black mass.
local function jellyRest(i, n, w, h)
  -- dome outline: the bottom row lies flat, the top makes an arch
  local half = floor(n / 2)
  if i <= half then
    local u = (i - 1) / (half - 1)
    return (u - 0.5) * w, 0
  end
  local j = i - half
  local m = n - half
  local a = pi * (j / (m + 1))
  return cos(a) * w * 0.5, sin(a) * h
end

local function jellyInit(cx, cy)
  local n = C.JELLY
  local P = { x = {}, y = {}, px = {}, py = {}, n = n }
  for i = 1, n do
    local ox, oy = jellyRest(i, n, C.JELLY_W, C.JELLY_H)
    P.x[i], P.y[i] = cx + ox, cy + oy
    P.px[i], P.py[i] = P.x[i], P.y[i]
  end
  S.jellyPts = P
end

-- one step. cx, cy = centre on the ground; w, h = target size;
-- reach = a pseudopod pulled up and forward; walls = jar walls (or nil);
-- stiff = how firmly it keeps its shape; tremble = shiver
local function jellyStep(cx, cy, w, h, reach, walls, stiff, tremble)
  local P = S.jellyPts
  if P == nil then jellyInit(cx, cy) P = S.jellyPts end
  local n = P.n
  local dt = min(S.dt, 0.05)
  local g = 9.8 * dt * dt
  local now = S.now
  for i = 1, n do
    local vx, vy = (P.x[i] - P.px[i]) * 0.9, (P.y[i] - P.py[i]) * 0.9
    P.px[i], P.py[i] = P.x[i], P.y[i]
    P.x[i], P.y[i] = P.x[i] + vx, P.y[i] + vy - g
  end
  local front = S.dir
  local half = floor(n / 2)
  for _ = 1, 2 do
    for i = 1, n do
      local ox, oy = jellyRest(i, n, w, h)
      -- ripples running over the top
      if i > half then
        oy = oy * (1 + wob(now * 2 + i * 0.7, i) * 0.12)
        ox = ox * (1 + wob(now * 1.3 + i, i * 2) * 0.05)
      end
      -- the pseudopod: the top-front particle reaches up and forward
      if reach > 0 and i == n - 1 then
        ox = ox + front * w * 0.25 * reach
        oy = oy + h * 1.8 * reach * (0.8 + 0.2 * sin(now * 4))
      end
      local tx, ty = cx + ox * front, cy + oy
      P.x[i] = P.x[i] + (tx - P.x[i]) * stiff
      P.y[i] = P.y[i] + (ty - P.y[i]) * stiff
      if tremble > 0 then
        P.x[i] = P.x[i] + (random() - 0.5) * tremble
        P.y[i] = P.y[i] + (random() - 0.5) * tremble * 0.5
      end
      -- ground and walls
      if P.y[i] < cy then P.y[i] = cy end
      if walls then
        if P.x[i] < walls[1] then P.x[i] = walls[1] end
        if P.x[i] > walls[2] then P.x[i] = walls[2] end
        if P.y[i] > walls[3] then P.y[i] = walls[3] end
      end
    end
  end
end

-- draws the jelly: particles as blobs, the middle filled with big pieces
local function jellyDraw(alphaMelt)
  local P = S.jellyPts
  if P == nil then return end
  local n = P.n
  local sx, sy, top = 0, 0, -1e9
  for i = 1, n do sx, sy = sx + P.x[i], sy + P.y[i] if P.y[i] > top then top = P.y[i] end end
  local cx, cy = sx / n, sy / n
  local list = S.jelly
  for i = 1, #list do
    local j = (i % n) + 1
    local x0, y0, x1, y1 = P.x[i], P.y[i], P.x[j], P.y[j]
    -- each edge piece spans to its neighbour, so the outline is closed
    local len = dist(x0, y0, x1, y1)
    local th = max(0.05, (top - cy) * 0.9) * alphaMelt
    place(list[i], (x0 + x1) * 0.5 * 0.7 + cx * 0.3, (y0 + y1) * 0.5 * 0.7 + cy * 0.3,
          len * 1.25 + th * 0.4, th, atan2(y1 - y0, x1 - x0) * DEG)
  end
  local fill = S.fill
  local bottom = 1e9
  for i = 1, n do if P.y[i] < bottom then bottom = P.y[i] end end
  local hgt = max(0.02, top - bottom)
  local wid = 0
  for i = 1, n do wid = max(wid, abs(P.x[i] - cx)) end
  for i = 1, #fill do
    local t = (i - 0.5) / #fill - 0.5
    place(fill[i], cx + t * wid * 1.1, bottom + hgt * 0.42, wid * 0.75, hgt * 0.85 * alphaMelt,
          wob(S.now + i, i) * 6)
  end
  return cx, cy, top
end

local function jellyShow(on)
  show(S.jelly, on)
  show(S.fill, on)
end

-- ============================ FACE ===================================
-- the two eyes. big = 0..1 (small glowing eyes -> big monster eyes)
local function eyesAt(x, y, w, h, gap, tilt, alpha)
  local e1, e2 = S.eyeP[1], S.eyeP[2]
  if not (e1 and e2) then return end
  place(e1, x - gap, y, w, h, -tilt)
  place(e2, x + gap, y, w, h, tilt)
  local key = floor(alpha * 10)
  if key ~= S.eyeKey then
    if S.eyeKey == nil then R.setVisible(e1, true) R.setVisible(e2, true) end
    S.eyeKey = key
    R.setColor(e1, 1, 1, 1, alpha) R.setColor(e2, 1, 1, 1, alpha)
  end
end
local function eyesOff()
  if S.eyeKey ~= nil then show(S.eyeP, false) S.eyeKey = nil end
end
-- ============================ HOST ==================================
local function bond(p)
  S.host, S.parts, S.known, S.prep, S.ready = p, {}, {}, 1, false
  S.head, S.top, S.topY, S.hands, S.limbs, S.upper, S.lower = 0, 0, nil, {}, {}, 0, 0
  addPart(p)
  local list = bodyIds(p)
  for i = 1, #list do addPart(list[i]) end
  S.collect = 2                     -- gather the other limbs over the next scans
  S.hp0 = healthOf(p)
  S.hpLast = S.hp0
  S.lastSwitch = S.now
  S.legs, S.backs, S.arm, S.tongue = nil, nil, nil, nil
  log("climbing into " .. tostring(R.getName(p)))
end

-- learns the body a few parts per tick (colour, size, head, hands, feet)
local function prepare()
  if S.ready then return true end
  local hx, hy = pos(S.host)
  for _ = 1, 4 do
    local p = S.parts[S.prep]
    if p == nil then break end
    S.prep = S.prep + 1
    local id = p.id
    if ok(id) then
      local r, g, b, a = R.getColor(id)
      local sx, sy = R.getScale(id)
      local x, y = pos(id)
      p.r, p.g, p.b, p.a = r or 1, g or 1, b or 1, a or 1
      p.sx, p.sy = sx or 1, sy or 1
      p.d = dist(hx, hy, x, y)
      p.y0 = y - hy
      local s = short(lname(id))
      p.name = s
      if s == "head" or kindOf(id) == "h" then S.head = id
      elseif id ~= S.host then S.limbs[#S.limbs + 1] = id end
      if s == "upperbody" then S.upper = id end
      if s == "lowerbody" then S.lower = id end
      if string.find(s, "hand", 1, true) then S.hands[#S.hands + 1] = id end
      if S.topY == nil or y > S.topY then S.top, S.topY = id, y end
    end
  end
  if S.prep > #S.parts and S.collect == 0 then
    S.maxD = 0.01
    local low = 0
    for i = 1, #S.parts do
      local p = S.parts[i]
      if p.d and p.d > S.maxD then S.maxD = p.d end
      if p.y0 and p.y0 < low then low = p.y0 end
    end
    S.footOff = max(0.3, -low)
    if S.head == 0 then S.head = S.top end
    if S.head == 0 then S.head = S.host end
    S.ready = true
    log("knows its body: " .. #S.parts .. " parts")
  end
  return S.ready
end

local function restore()
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then R.setColor(p.id, p.r, p.g, p.b, p.a) R.setScale(p.id, p.sx, p.sy) end
  end
end

-- which way it faces (towards its prey if it has one)
local function facing()
  if S.prey ~= 0 and ok(S.prey) and ok(S.host) then
    local px = pos(S.prey)
    local hx = pos(S.host)
    S.dir = (px >= hx) and 1 or -1
  end
  return S.dir
end

-- ======================= TRANSFORMATION LAYERS ======================
-- layer: black veins crawl from the chest along the limbs
local function drawVeins(k)
  local grow = band(k, 0.05, 0.3)
  local fade = band(k, 0.5, 0.65)
  if grow <= 0 or fade >= 1 or #S.limbs == 0 then show(S.veinP, false) return end
  local hx, hy = pos(S.host)
  for i = 1, #S.veinP do
    local v = S.veinP[i]
    local limb = S.limbs[(i * 3 - 1) % #S.limbs + 1]
    local lx, ly = pos(limb)
    local t = clamp(grow * 1.4 - (i % 3) * 0.15, 0, 1)
    local ex = lerp(hx, lx, t) + sin(S.now * 9 + i) * 0.01
    local ey = lerp(hy, ly, t)
    R.setVisible(v, t > 0)
    bar(v, hx, hy, ex, ey, 0.02 * (1 - fade) + 0.004)
  end
end

-- layer: skin darkens from the chest outward, then the body grows in
-- heaving pulses; alpha fades the whole body while stalking
local function drawSkin(k, alpha)
  -- once fully changed the skin only needs updating when the alpha changes
  local key = floor(k * 100) * 100 + floor(alpha * 20)
  if k >= 1 and key == S.skinKey then return end
  S.skinKey = key
  local dark = band(k, 0.15, 0.55)
  local g = smooth(band(k, 0.5, 0.9))
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then
      local c = clamp(dark * 1.7 - (p.d / S.maxD) * 0.7, 0, 1)
      R.setColor(p.id, p.r + (0.03 - p.r) * c, p.g + (0.03 - p.g) * c, p.b + (0.05 - p.b) * c, p.a * alpha)
      local s = 1 + (C.GROW - 1) * g + sin(S.now * 16 + p.d * 7) * 0.3 * g * (1 - g)
      R.setScale(p.id, p.sx * s * (1 + 0.12 * g), p.sy * s)
    end
  end
end

-- layer: black jelly bursts out of the chest, swirls, then settles on the
-- limbs as thick muscle that breathes
local function drawMuscle(k)
  local list = S.muscle
  local np = #S.parts
  if #list == 0 or np == 0 then return end
  local burst = band(k, 0.3, 0.45)
  local settle = smooth(band(k, 0.45, 0.8))
  local hx, hy = pos(S.host)
  for i = 1, #list do
    local id = list[i]
    if burst <= 0 then
      R.setVisible(id, false)
    else
      R.setVisible(id, true)
      local p = S.parts[(i - 1) % np + 1]
      local x, y = pos(p.id)
      local a = S.now * 6 + i * 0.9
      local ring = (1 - settle) * (0.2 + burst * 0.7)
      local bx = lerp(hx, x, settle) + cos(a) * ring
      local by = lerp(hy, y, settle) + sin(a) * ring
      local breathe = 1 + sin(S.now * 3 + i) * 0.08
      local size = (0.06 + 0.1 * settle * C.GROW) * breathe
      place(id, bx, by, size * 1.2, size * 1.35, a * DEG * (1 - settle) + i * 31)
    end
  end
end

-- the tongue: a short rope that hangs out of the mouth
local function drawTongue(x, y, out)
  if out <= 0.05 then show(S.tongueP, false) return end
  if S.tongue == nil then
    S.tongue = newRope(C.TONGUE_PTS, 0.05, x, y)
    paint(S.tongueP, 0.35, 0.04, 0.09, 1)
  end
  local r = S.tongue
  r.seg = 0.035 + 0.04 * out
  ropeStep(r, x, y, x + S.dir * (0.12 + 0.1 * out), y - 0.14 * out + sin(S.now * 7) * 0.03,
           0.25, 9.8, 0, nil, 0.9)
  show(S.tongueP, true)
  ropeDraw(r, S.tongueP, 0.045, 0.02)
end

-- layer: the face. Glowing eyes become the big white eyes; fangs grow
local function drawFace(k, mouth, alpha)
  if not ok(S.head) then return end
  local x, y = pos(S.head)
  local face = facing()
  local big = smooth(band(k, 0.72, 0.9))
  local glow = (big < 0.05) and (0.55 + sin(S.now * 4) * 0.45) or 1
  eyesAt(x + face * 0.02 * C.GROW, y + 0.03 * C.GROW, lerp(C.GLOW, C.EYE_W, big), lerp(C.GLOW, C.EYE_H, big),
         lerp(0.045, 0.085 * C.GROW, big), 25 * big * face, max(glow * alpha, 0.35))
  local fang = band(k, 0.8, 0.95)
  if fang <= 0 then show(S.teethP, false) drawTongue(x, y, 0) return end
  local n = #S.teethP
  local half = floor(n / 2)
  local open = (mouth or 0) * 0.16 * C.GROW
  local mx, my = x + face * 0.04 * C.GROW, y - 0.07 * C.GROW
  for i = 1, n do
    local id = S.teethP[i]
    local upper = i <= half
    local j = upper and i or (i - half)
    local m = upper and half or (n - half)
    local tx = mx + ((j - 0.5) / m - 0.5) * 0.17 * C.GROW
    local ty = my + (upper and 0 or (-0.035 - open))
    R.setVisible(id, true)
    place(id, tx, ty, 0.026 * fang * C.GROW, 0.05 * fang * C.GROW, 45)
  end
  drawTongue(mx, my - open * 0.5, (mouth or 0) - 0.4)
end

-- ======================= MONSTER BODY ===============================
-- where its legs and tendrils grow from
local function anchors()
  local hx, hy = pos(S.host)
  local ux, uy = hx, hy + 0.2 * C.GROW
  local lx, ly = hx, hy - 0.15 * C.GROW
  if ok(S.upper) then ux, uy = pos(S.upper) end
  if ok(S.lower) then lx, ly = pos(S.lower) end
  return hx, hy, ux, uy, lx, ly
end

local function legsInit()
  local hx, hy = anchors()
  S.legs = {}
  local per = C.LEG_PTS - 1
  for i = 1, C.LEGS do
    local side = (i % 2 == 1) and -1 or 1
    local rank = floor((i - 1) / 2)
    local seg = {}
    for j = 1, per do seg[j] = S.legP[(i - 1) * per + j] end
    S.legs[i] = { home = side * (0.35 + rank * 0.35) * C.GROW, side = side, pieces = seg,
                  fx = hx + side * 0.4, fy = S.floor, lifting = false, t = 0, sx = hx, upper = (rank == 0) }
  end
  S.backs = {}
  local perB = C.BACK_PTS - 1
  for i = 1, C.BACK do
    local seg = {}
    for j = 1, perB do seg[j] = S.backP[(i - 1) * perB + j] end
    S.backs[i] = { pieces = seg }
  end
end

-- tentacle legs: each foot stays planted until the body has moved too far,
-- then steps forward in an arc. Only two legs step at the same time.
local function drawLegs(grow, alpha)
  if S.legs == nil then legsInit() end
  local hx, hy, ux, uy, lx, ly = anchors()
  local stepping = 0
  for i = 1, #S.legs do if S.legs[i].lifting then stepping = stepping + 1 end end
  for i = 1, #S.legs do
    local L = S.legs[i]
    local ax, ay = lx, ly
    if L.upper then ax, ay = ux, uy end
    local home = hx + L.home * grow
    if L.lifting then
      L.t = L.t + S.dt / 0.2
      local t = min(1, L.t)
      L.fx = lerp(L.sx, L.tx, smooth(t))
      L.fy = S.floor + sin(t * pi) * 0.28
      if t >= 1 then L.lifting = false L.fy = S.floor end
    elseif abs(L.fx - home) > C.STRIDE * grow and stepping < 2 then
      L.lifting, L.t, L.sx = true, 0, L.fx
      L.tx = home + S.dir * C.STRIDE * 0.5 * grow
      stepping = stepping + 1
    else
      L.fy = S.floor
    end
    -- the leg sprouts: its tip slides from the body down to the foot;
    -- the knee arches up and outwards like a spider's
    local fx, fy = lerp(ax, L.fx, grow), lerp(ay, L.fy, grow)
    local kx = lerp(ax, fx, 0.45) + L.side * 0.18 * C.GROW * grow
    local ky = max(ay, fy) + 0.3 * C.GROW * grow
    curve(L.pieces, ax, ay, kx, ky, fx, fy, 0.08 * C.GROW, 0.03 * C.GROW, 0.015, i)
  end
end

-- back tendrils: grow from the shoulders, wave and whip about
local function drawBack(grow)
  if S.backs == nil then legsInit() end
  local hx, hy, ux, uy = anchors()
  local face = S.dir
  for i = 1, #S.backs do
    local B = S.backs[i]
    local ax, ay = ux - face * 0.06 * C.GROW, uy + 0.05 * C.GROW
    local base = (face == 1) and (115 + i * 22) or (65 - i * 22)
    local ang = (base + wob(S.now * 1.5, i * 3) * 25) / DEG
    local len = (0.45 + 0.15 * i) * C.GROW * grow
    local tx, ty = ax + cos(ang) * len, ay + sin(ang) * len
    -- the middle lags behind the tip, so it curls as it waves
    local lag = (base + wob(S.now * 1.5 - 0.6, i * 3) * 25) / DEG
    local cx, cy = ax + cos(lag) * len * 0.55, ay + sin(lag) * len * 0.55 + 0.05
    curve(B.pieces, ax, ay, cx, cy, tx, ty, 0.065 * C.GROW * grow + 0.005, 0.012, 0.03, i * 2)
  end
end

local function showBody(on)
  show(S.legP, on) show(S.backP, on)
end

-- carries the body on its legs and walks it towards x
local function drive(tx, speed, height)
  local hx, hy = pos(S.host)
  local want = S.floor + (height or C.HEIGHT)
  local vx = clamp((tx - hx) * 2.5, -speed, speed)
  local vy = clamp((want - hy) * 7, -6, 6)
  R.setVelocity(S.host, vx, vy)
  if ok(S.upper) then
    local ux, uy = pos(S.upper)
    R.setVelocity(S.upper, vx + (hx - ux) * 5, (want + 0.22 * C.GROW - uy) * 7)
  end
  if ok(S.head) and S.head ~= S.host then
    local qx, qy = pos(S.head)
    R.setVelocity(S.head, vx + (hx + S.dir * 0.05 - qx) * 5, (want + 0.45 * C.GROW - qy) * 7)
  end
end

-- the floor under it: from its own feet, or its prey's
local function updateFloor()
  if S.prey ~= 0 and ok(S.prey) then
    local _, py = pos(S.prey)
    local pf = py - S.footOff
    S.floor = lerp(S.floor, pf, 0.05)
  end
end

-- all monster pieces fade together while it stalks
local function setAlpha(a)
  local key = floor(a * 10 + 0.5)
  if key == S.alphaKey then return end
  S.alphaKey = key
  local v = key / 10
  for _, g in ipairs({ S.muscle, S.legP, S.backP, S.teethP, S.armP }) do
    for i = 1, #g do R.setColor(g[i], BLACK[1], BLACK[2], BLACK[3], v) end
  end
  for i = 1, #S.teethP do R.setColor(S.teethP[i], 0.95, 0.95, 0.92, v) end
end

-- the whole monster at progress k (0 = person, 1 = monster)
local function drawMonster(k, mouth)
  local alpha = S.alpha
  drawVeins(k)
  drawSkin(k, alpha)
  drawMuscle(k)
  local grow = smooth(band(k, 0.62, 0.92))
  if grow > 0 then
    if S.legs == nil then legsInit() showBody(true) end
    drawLegs(grow, alpha)
    drawBack(grow)
  elseif S.legs ~= nil then
    showBody(false)
    S.legs, S.backs = nil, nil
  end
  drawFace(k, mouth, alpha)
end

local function hideMonster()
  show(S.muscle, false) show(S.veinP, false) show(S.teethP, false)
  show(S.armP, false) show(S.webP, false) show(S.netP, false)
  show(S.tongueP, false) show(S.spikeP, false)
  showBody(false)
  S.legs, S.backs, S.arm, S.tongue = nil, nil, nil, nil
  eyesOff()
end
-- ============================ ATTACKS ===============================
-- Each attack is an "act" that runs for a few ticks: S.act = { kind, ... }

local function mouthPoint()
  local x, y = pos(S.head)
  return x + S.dir * 0.12 * C.GROW, y - 0.06 * C.GROW
end
local function shoulder()
  local hx, hy, ux, uy = anchors()
  return ux + S.dir * 0.08 * C.GROW, uy
end

local function bite(t)
  S.eaten[t] = true
  local tx, ty = pos(t)
  local head = headNear(tx, ty, 1.0)
  if head == 0 then
    local list = bodyIds(t)
    for i = 1, #list do if short(lname(list[i])) == "head" then head = list[i] end end
  end
  if head ~= 0 then R.delete(head) else R.delete(t) end
  S.hunger = max(0, S.hunger - C.HUNGER_EAT)
  S.anger = max(0, S.anger - 0.3)
  S.fed = S.fed + 1
  S.grudge[t] = nil
  log("CHOMP! meals: " .. S.fed)
end

-- ---- tendril grab: shoot out, catch, lift to the mouth, then bite or throw
local function startGrab(t, finish)
  if S.webs[t] then S.webs[t] = nil R.freeze(t, false) end
  show(S.webP, false) show(S.netP, false)
  paint(S.armP, BLACK[1], BLACK[2], BLACK[3], S.alpha)
  show(S.armP, true)
  S.act = { kind = "grab", t = t, start = S.now, phase = "reach", pt = S.now, finish = finish }
  log("tendril grab (" .. finish .. ")")
end

local function stepGrab(a)
  local t = a.t
  if not alive(t) then show(S.armP, false) return true end
  local sx, sy = shoulder()
  local tx, ty = pos(t)
  local age = S.now - a.pt
  local tipX, tipY
  if a.phase == "reach" then
    local f = smooth(clamp(age / 0.3, 0, 1))
    tipX, tipY = lerp(sx, tx, f), lerp(sy, ty, f) + sin(f * pi) * 0.4
    if f >= 1 then a.phase, a.pt = "pull", S.now end
  else
    tipX, tipY = tx, ty
    local mx, my = mouthPoint()
    if a.phase == "pull" then
      -- lift the victim up in front of the face
      local gx, gy = mx + S.dir * 0.3, my + 0.3
      R.setVelocity(t, clamp((gx - tx) * 6, -9, 9), clamp((gy - ty) * 6, -9, 9) + 1.5)
      if dist(tx, ty, gx, gy) < 0.35 or age > 2.2 then a.phase, a.pt = a.finish, S.now end
    elseif a.phase == "bite" then
      R.setVelocity(t, (mx - tx) * 8, (my + 0.12 - ty) * 8 + 1)
      if age > 0.5 then
        bite(t)
        show(S.armP, false)
        for i = 1, 3 do shake(S.parts[random(1, #S.parts)].id, 10) end
        return true
      end
    elseif a.phase == "throw" then
      -- wind up, then hurl
      if age < 0.25 then
        R.setVelocity(t, -S.dir * 3, 4)
      else
        R.setVelocity(t, S.dir * C.THROW, C.THROW * 0.55)
        show(S.armP, false)
        log("throws someone away")
        return true
      end
    end
  end
  -- the arm arcs while it shoots out, then pulls taut
  local sag = (a.phase == "reach") and 0.35 or 0.1
  local cx, cy = (sx + tipX) * 0.5, (sy + tipY) * 0.5 + sag
  curve(S.armP, sx, sy, cx, cy, tipX, tipY, 0.08 * C.GROW, 0.035 * C.GROW, (a.phase == "reach") and 0.06 or 0.02, 0)
  if S.now - a.start > 5 then show(S.armP, false) return true end
  return false
end

-- ---- web: a white strand flies out, then a net pins the target down
local function startWeb(t)
  S.act = { kind = "web", t = t, start = S.now }
  S.webs[t] = S.now + C.WEB_HOLD
  paint(S.webP, 0.95, 0.95, 0.95, 1)
  paint(S.netP, 0.92, 0.92, 0.92, 0.9)
  show(S.webP, true)
  log("web!")
end

local function stepWeb(a)
  local t = a.t
  if not ok(t) then show(S.webP, false) show(S.netP, false) return true end
  local tx, ty = pos(t)
  local mx, my = mouthPoint()
  local age = S.now - a.start
  local n = #S.webP
  if age < 0.25 then
    local f = age / 0.25
    local ex, ey = lerp(mx, tx, f), lerp(my, ty, f)
    for i = 1, n do
      local u0, u1 = (i - 1) / n, i / n
      bar(S.webP[i], lerp(mx, ex, u0), lerp(my, ey, u0), lerp(mx, ex, u1), lerp(my, ey, u1), 0.022)
    end
  elseif not a.hit then
    a.hit = true
    R.freeze(t, true)
    show(S.webP, false)
    show(S.netP, true)
  end
  if a.hit then
    for i = 1, #S.netP do
      local ang = i * (180 / #S.netP) + 10
      place(S.netP[i], tx + sin(i * 2.1) * 0.05, ty + cos(i * 1.7) * 0.07, 0.4, 0.014, ang)
    end
  end
  if S.webs[t] == nil then show(S.netP, false) show(S.webP, false) return true end
  return false
end

local function updateWebs()
  for id, untill in pairs(S.webs) do
    if S.now >= untill or not ok(id) then
      if ok(id) then R.freeze(id, false) end
      S.webs[id] = nil
    end
  end
end

-- ---- blade: the arm becomes a long blade and slashes; cuts off a limb
local function startSlash(t)
  paint(S.armP, BLACK[1], BLACK[2], BLACK[3], S.alpha)
  show(S.armP, true)
  S.act = { kind = "slash", t = t, start = S.now, cut = false }
  log("blade slash!")
end

local function stepSlash(a)
  local age = S.now - a.start
  local sx, sy = shoulder()
  local f = clamp(age / 0.45, 0, 1)
  -- swing from high behind to low in front
  local ang = lerp(130, -40, smooth(f))
  if S.dir < 0 then ang = 180 - ang end
  local len = 0.85 * C.GROW
  local n = #S.armP
  local ca, sa = cos(ang / DEG), sin(ang / DEG)
  for i = 1, n do
    local u0, u1 = (i - 1) / n, i / n
    local w = (i <= 2) and 0.06 or lerp(0.09, 0.01, (i - 2) / (n - 2))   -- wide blade, sharp tip
    bar(S.armP[i], sx + ca * len * u0, sy + sa * len * u0, sx + ca * len * u1, sy + sa * len * u1, w * C.GROW)
  end
  if not a.cut and f > 0.5 and alive(a.t) then
    a.cut = true
    local tx, ty = pos(a.t)
    if dist(sx, sy, tx, ty) < C.SLASH + 0.4 then
      local limbs = limbsOf(a.t)
      local pick = {}
      for i = 1, #limbs do if has(short(lname(limbs[i])), CUTTABLE) then pick[#pick + 1] = limbs[i] end end
      if #pick > 0 then
        R.delete(pick[random(1, #pick)])
        log("cut off a limb")
      end
      R.setVelocity(a.t, S.dir * 6, 3)
    end
  end
  if f >= 1 then show(S.armP, false) return true end
  return false
end

-- ---- spikes: burst out of the body all around, knock everyone back
local function startSpikes()
  paint(S.spikeP, BLACK[1], BLACK[2], BLACK[3], 1)
  show(S.spikeP, true)
  S.act = { kind = "spikes", start = S.now, pushed = false }
  log("spike burst!")
end

local function stepSpikes(a)
  local age = S.now - a.start
  local hx, hy = pos(S.host)
  local out = (age < 0.12) and (age / 0.12) or ((age < 0.45) and 1 or max(0, 1 - (age - 0.45) / 0.3))
  local n = #S.spikeP
  for i = 1, n do
    local ang = (i / n) * 360 + 15
    local len = C.SPIKE_RANGE * 0.55 * out
    local ca, sa = cos(ang / DEG), sin(ang / DEG)
    bar(S.spikeP[i], hx, hy, hx + ca * len, hy + sa * len, 0.07 * (1 - out * 0.4))
  end
  if not a.pushed and age > 0.1 then
    a.pushed = true
    for i = 1, #S.people do
      local p = S.people[i]
      if p ~= S.host and alive(p) then
        local px, py = pos(p)
        local d = dist(hx, hy, px, py)
        if d < C.SPIKE_RANGE then
          local f = (1 - d / C.SPIKE_RANGE) * 12
          R.setVelocity(p, (px - hx) / max(d, 0.1) * f, 3 + f * 0.4)
        end
      end
    end
  end
  if age > 0.8 then show(S.spikeP, false) return true end
  return false
end

-- ---- roar: mouth wide open, tongue out, people nearby stumble back
local function startRoar()
  S.act = { kind = "roar", start = S.now, pushed = false }
  S.lastRoar = S.now
  log("ROAAAR!")
end

local function stepRoar(a)
  local age = S.now - a.start
  if not a.pushed and age > 0.3 then
    a.pushed = true
    local hx, hy = pos(S.host)
    for i = 1, #S.people do
      local p = S.people[i]
      if p ~= S.host and alive(p) then
        local px, py = pos(p)
        local d = dist(hx, hy, px, py)
        if d < 3.5 then R.setVelocity(p, sign(px - hx) * (4 - d), 1.5) end
      end
    end
    for i = 1, 4 do shake(S.parts[random(1, #S.parts)].id, 20) end
  end
  return age > 1.3
end

local function stepAct()
  local a = S.act
  if a == nil then return end
  local done
  if a.kind == "grab" then done = stepGrab(a)
  elseif a.kind == "web" then done = stepWeb(a)
  elseif a.kind == "slash" then done = stepSlash(a)
  elseif a.kind == "spikes" then done = stepSpikes(a)
  elseif a.kind == "roar" then done = stepRoar(a)
  else done = true end
  if done then S.act = nil end
end

local function mouthOpen()
  local a = S.act
  if a then
    if a.kind == "roar" then return 1.3 end
    if a.kind == "grab" then
      if a.phase == "bite" then return 1.2 end
      if a.phase == "pull" then return 0.8 end
      return 0.4
    end
    if a.kind == "web" then return 0.6 end
  end
  return 0.15 + abs(sin(S.now * 2)) * 0.1
end
-- ============================ THE JAR ===============================
local function ground()            -- the floor under the core
  local x, y = pos(S.core)
  return x, y - 0.5 * C.CORE * S.base
end

local function tickSpawning()
  requestSome()
  local need = totalPieces()
  local waited = S.now - S.started
  if (S.core ~= 0 and #S.pool >= need) or (waited > 6 and #S.pool >= 20) then
    if S.core == 0 then
      S.core = table.remove(S.pool)
      R.setScale(S.core, C.CORE, C.CORE)
      R.setVisible(S.core, false)
    end
    assign()
    jellyShow(true)
    S.jellyPts = nil
    log("ready with " .. #S.pool .. " pieces")
    setState("jar")
  elseif waited > 12 and S.jar == 0 then
    log("the jar did not appear: check the JAR name in SETTINGS")
    S.started = S.now
  end
end

local function tickJar()
  local broken = not ok(S.jar)
  if not broken then
    S.jx, S.jy = pos(S.jar)
    local hp = R.getHealth(S.jar)
    if type(hp) == "number" and hp <= 0 then broken = true end
  end
  if yes(inNum("release", 0)) then broken = true end
  if broken then
    log("the jar broke!")
    R.setPosition(S.core, S.jx, S.jy)
    coreFree(true)
    S.melt = 1
    -- it splashes out
    local P = S.jellyPts
    if P then for i = 1, P.n do P.px[i] = P.x[i] - (random() - 0.5) * 0.08 P.py[i] = P.y[i] - random() * 0.06 end end
    setState("free")
    return
  end
  R.setPosition(S.core, S.jx, S.jy)
  local bottom = S.jy - S.jh * 0.45
  local w = S.jw * 0.78
  -- every few seconds it throws itself against the glass
  if S.slam <= 0 and random() < 0.007 then
    S.slam, S.slamDir = 1, (random() < 0.5) and -1 or 1
    if ok(S.jar) then
      local m = massOf(S.jar, 1)
      R.addForce(S.jar, S.slamDir * 4 * m, 2 * m)
    end
  end
  S.slam = max(0, S.slam - S.dt * 2.5)
  if S.tick % 90 == 0 then S.dir = -S.dir end
  local cx = S.jx + S.slam * S.slamDir * w * 0.25
  local reach = max(0, sin(S.now * 1.1)) * 0.7
  local walls = { S.jx - S.jw * 0.42, S.jx + S.jw * 0.42, S.jy + S.jh * 0.4 }
  jellyStep(cx, bottom, w * (1 + S.slam * 0.3), S.jh * 0.3 * (1 - S.slam * 0.3), reach, walls, 0.22, 0)
  local mx, my, top = jellyDraw(1)
  eyesAt(mx + S.dir * w * 0.12, bottom + (top - bottom) * 0.55, 0.024, 0.034, 0.02, 12 * S.dir,
         0.65 + sin(S.now * 3) * 0.35)
end

-- ============================ OUTSIDE ===============================
local function burning()
  if near(S.fires, S.gx, S.gy + 0.1, 0.9) then return true end
  return ok(S.core) and yes(R.isOnFire(S.core))
end

local function freeEyes(top, alpha)
  eyesAt(S.gx + S.dir * C.JELLY_W * 0.22, S.gy + (top - S.gy) * 0.6, 0.03, 0.045, 0.028, 12 * S.dir,
         alpha)
end

local function tickFree()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  local skip = (inState() < 8) and S.avoid or 0
  local p = nearest(S.gx, S.gy, C.SEEK, skip)
  if p == 0 and skip ~= 0 then p = nearest(S.gx, S.gy, C.SEEK, 0) end
  local vx, vy = vel(S.core)
  local push, reach = 0, 0
  -- it keeps away from fire
  local fx, fy, fd = nearestOf(S.fires, S.gx, S.gy)
  if fd < 3 then
    S.dir = (S.gx >= fx) and 1 or -1
    R.setVelocity(S.core, S.dir * C.CRAWL_SPEED * 1.3, vy)
  elseif p ~= 0 then
    local tx, ty = pos(p)
    S.dir = (tx >= S.gx) and 1 or -1
    local dx = abs(tx - S.gx)
    if dx < C.BOND and abs(ty - S.gy) < 1.8 then
      bond(p)
      setState("entering")
      return
    end
    local phase = sin(S.now * 5)
    push = max(0, phase)
    reach = (dx < 2.5) and 0.8 or 0.25
    if dx < C.POUNCE and abs(vy) < 0.5 and S.now - S.lastLeap > 1.5 then
      -- leaps on its victim
      S.lastLeap = S.now
      R.setVelocity(S.core, S.dir * 3.5, 4.5)
      log("pounces!")
    else
      R.setVelocity(S.core, S.dir * C.CRAWL_SPEED * (0.3 + max(0, -phase) * 1.4), vy)
    end
  else
    -- nobody around: it wanders, feeling around with a pseudopod
    S.wander = S.wander + S.dt
    if S.wander > 3.5 then S.wander = 0 S.dir = -S.dir end
    R.setVelocity(S.core, S.dir * 0.45, vy)
    reach = max(0, sin(S.now * 1.4)) * 0.7
  end
  jellyStep(S.gx, S.gy, C.JELLY_W * (1 + push * 0.3), C.JELLY_H * (1 - push * 0.25), reach, nil, 0.2, 0)
  local mx, my, top = jellyDraw(1)
  freeEyes(top, 0.75 + sin(S.now * 3) * 0.25)
end

local function tickEntering()
  if not alive(S.host) then S.host = 0 S.jellyPts = nil setState("free") return end
  prepare()
  local k = clamp(inState() / C.ENTER_TIME, 0, 1)
  local hx, hy = pos(S.host)
  local footX, footY = hx, hy - S.footOff
  -- the jelly flows to the feet, then streams up the leg into the chest
  local list = {}
  for i = 1, #S.jelly do list[#list + 1] = S.jelly[i] end
  for i = 1, #S.fill do list[#list + 1] = S.fill[i] end
  local n = #list
  for i = 1, n do
    local t = clamp(k * 1.6 - (i / n) * 0.6, 0, 1)
    local x, y, w, h
    if t < 0.35 then
      -- gathering at the feet
      local u = smooth(t / 0.35)
      x = lerp(S.gx + ((i / n) - 0.5) * C.JELLY_W, footX + ((i % 3) - 1) * 0.05, u)
      y = lerp(S.gy, footY, u) + 0.04
      w, h = lerp(0.14, 0.09, u), lerp(0.1, 0.09, u)
    else
      -- climbing: a thin black stream wrapping around the leg
      local u = smooth((t - 0.35) / 0.65)
      x = footX + sin(u * 9 + i) * 0.05 * (1 - u)
      y = lerp(footY, hy, u)
      w, h = 0.07 * (1 - u * 0.6), 0.12 * (1 - u * 0.5)
    end
    place(list[i], x, y, w, h, S.now * 40 + i * 30)
    R.setVisible(list[i], t > 0 and t < 0.98 or (t == 0))
  end
  R.setPosition(S.core, hx, hy)
  eyesOff()
  if random() < 0.35 then shake(S.parts[random(1, #S.parts)].id, 8) end
  if k >= 1 then
    jellyShow(false)
    coreFree(false)
    S.hunger = max(S.hunger, 0.35)
    setState("bonded")
  end
end

-- black oozes out of the chest and drops beside the body
local function tickLeaving()
  local k = clamp(inState() / C.LEAVE_TIME, 0, 1)
  local hx, hy = S.gx, S.gy + 0.8
  if ok(S.host) then hx, hy = pos(S.host) end
  local tx, ty = hx + S.dir * 0.55, hy - S.footOff
  local list = {}
  for i = 1, #S.jelly do list[#list + 1] = S.jelly[i] end
  for i = 1, #S.fill do list[#list + 1] = S.fill[i] end
  local n = #list
  for i = 1, n do
    local t = smooth(clamp(k * 1.4 - (i / n) * 0.4, 0, 1))
    local x = lerp(hx, tx + ((i / n) - 0.5) * C.JELLY_W, t)
    local y = lerp(hy, ty, t) + sin(t * pi) * 0.3
    local s = C.JELLY_H * (0.3 + 0.6 * t)
    R.setVisible(list[i], true)
    place(list[i], x, y, s, s, S.now * 90 + i * 40)
  end
  if k >= 1 then
    R.setPosition(S.core, tx, ty + 0.1)
    coreFree(true)
    S.gx, S.gy = tx, ty
    S.jellyPts = nil
    S.host, S.parts, S.known, S.ready, S.head, S.top, S.topY = 0, {}, {}, false, 0, 0, nil
    S.hands, S.limbs, S.prey, S.act, S.upper, S.lower = {}, {}, 0, nil, 0, 0
    setState(S.leaveTo)
  end
end

-- forced out (fire, noise, electricity, host died) or leaving on its own
local function leave(stunned, why)
  log("leaves the body: " .. why)
  restore()
  hideMonster()
  for id in pairs(S.webs) do if ok(id) then R.freeze(id, false) end end
  S.webs, S.act = {}, nil
  S.avoid = S.host
  S.fireT, S.noiseT, S.voltT, S.roared, S.alpha, S.alphaKey = 0, 0, 0, false, 1, 10
  S.leaveTo = stunned and "stunned" or "free"
  setState("leaving")
end

local function tickStunned()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  jellyStep(S.gx, S.gy, C.JELLY_W * 1.3, C.JELLY_H * 0.45, 0, nil, 0.3, 0.02)
  jellyDraw(1)
  eyesOff()
  if inState() > C.STUN then setState("free") end
end

-- burning: it melts; if the fire goes away in time it pulls itself together
local function tickMelting()
  S.gx, S.gy = ground()
  local fire = burning()
  if fire or not FEATURE.regrow then
    S.melt = max(0.02, S.melt - S.dt / C.MELT)
  else
    S.melt = min(1, S.melt + S.dt / C.REGROW)
    if S.melt >= 1 then log("pulled itself back together") setState("free") return end
  end
  jellyStep(S.gx, S.gy, C.JELLY_W * (2.2 - S.melt * 1.2), C.JELLY_H * S.melt, 0, nil, 0.25, 0.04 * S.melt)
  jellyDraw(max(0.15, S.melt))
  eyesOff()
  if S.melt <= 0.03 then
    for i = 1, #S.pool do R.delete(S.pool[i]) end
    R.delete(S.core)
    log("melted away for good")
    setState("dead")
  end
end

-- ============================ INSIDE ================================
-- fire, noise and electricity hurt it. Returns true if it was forced out
local function weaknesses(hx, hy)
  if near(S.fires, hx, hy, C.FIRE) then
    S.fireT = S.fireT + S.dt
    S.fear = 1
    shake(S.parts[random(1, #S.parts)].id, 10)
    if S.fireT > C.FIRE_OUT then leave(true, "fire") return true end
  elseif S.fireT > 0 then
    S.fireT = max(0, S.fireT - S.dt * 0.5)
  end
  local loud, zap = false, false
  for i = 1, #S.noises do
    local n = S.noises[i]
    if dist(hx, hy, n[1], n[2]) < (n[3] and 1.6 or C.NOISE) then
      if n[3] then zap = true else loud = true end
    end
  end
  if FEATURE.electric then
    local v = R.getVoltage(S.host)
    if type(v) == "number" and v > C.VOLT then zap = true end
  end
  if loud then
    S.noiseT = S.noiseT + S.dt
    S.fear = max(S.fear, 0.6)
    if ok(S.head) then
      local ex, ey = pos(S.head)
      for i = 1, #S.hands do
        local h = S.hands[i]
        if ok(h) then
          local x, y = pos(h)
          local m = massOf(h, 0.5)
          R.addForce(h, (ex - x) * 30 * m, (ey - y) * 30 * m)     -- covers its ears
        end
      end
    end
    if S.noiseT > C.NOISE_OUT then leave(true, "noise") return true end
  elseif S.noiseT > 0 then
    S.noiseT = max(0, S.noiseT - S.dt * 0.5)
  end
  if zap and FEATURE.electric then
    S.voltT = S.voltT + S.dt
    S.fear = 1
    for _ = 1, 3 do shake(S.parts[random(1, #S.parts)].id, 25) end   -- convulses
    if S.voltT > C.VOLT_OUT then leave(true, "electricity") return true end
  elseif S.voltT > 0 then
    S.voltT = max(0, S.voltT - S.dt)
  end
  S.fear = max(0, S.fear - S.dt * 0.3)
  return false
end

-- notices when its host gets hurt and remembers who was closest
local function noticePain()
  local hp = healthOf(S.host)
  if hp < S.hpLast - 2 then
    local hx, hy = pos(S.host)
    local who = nearest(hx, hy, 3, S.host)
    if who ~= 0 and S.grudge[who] == nil then
      S.grudge[who] = S.now
      log("someone hurt its host - it will remember")
    end
    S.anger = min(1, S.anger + 0.4)
  end
  S.hpLast = hp
end

local function grudgeTarget(hx, hy)
  for id, t in pairs(S.grudge) do
    if S.now - t > C.GRUDGE_TIME or not alive(id) then
      S.grudge[id] = nil
    else
      local px, py = pos(id)
      if dist(hx, hy, px, py) < C.AGGRO * 2 then return id end
    end
  end
  return 0
end

local function tickBonded(hx, hy)
  if not prepare() then return end
  -- glowing white eyes
  if ok(S.head) then
    local x, y = pos(S.head)
    eyesAt(x + S.dir * 0.02, y + 0.03, C.GLOW, C.GLOW * 1.3, 0.045, 0, 0.5 + sin(S.now * 4) * 0.45)
  end
  S.hunger = min(1, S.hunger + C.HUNGER_RATE * S.dt)
  S.anger = max(0, S.anger - S.dt * 0.02)
  local p = grudgeTarget(hx, hy)
  if p == 0 then p = nearest(hx, hy, C.AGGRO, S.host) end
  -- it steers its host: towards prey when hungry, away from danger
  if FEATURE.steer then
    local m = massOf(S.host, 5)
    local fx, fy, fd = nearestOf(S.fires, hx, hy)
    if fd < C.FIRE * 1.5 then
      R.addForce(S.host, sign(hx - fx) * C.STALK_PUSH * m, 0)
    elseif p ~= 0 and S.hunger > 0.3 then
      local px = pos(p)
      if abs(px - hx) > 1.2 then R.addForce(S.host, sign(px - hx) * C.STALK_PUSH * m * S.hunger, 0) end
      S.dir = sign(px - hx)
    end
  end
  if S.tick % 3 ~= 0 then return end
  -- its own decision: hungry or angry, prey in sight -> transform
  local want = yes(inNum("transform", 0))
  if not want and p ~= 0 and inState() > 3 and S.fear < 0.3 then
    want = random() < (S.hunger * 0.05 + S.anger * 0.1)
  end
  if want then
    S.prey = p
    S.roared = false
    S.floor = hy - S.footOff
    setState("transforming")
    return
  end
  if healthOf(S.host) < S.hp0 * 0.3 then leave(false, "its host is dying") return end
  if S.now - S.lastSwitch > 10 then
    S.lastSwitch = S.now
    if p ~= 0 and random() < C.SWITCH then leave(false, "it wants a new body") end
  end
end

local function tickTransforming(hx, hy)
  local k = clamp(inState() / C.MORPH, 0, 1)
  S.k = k
  -- convulsions, stronger as it goes
  if random() < 0.25 + k * 0.35 then shake(S.parts[random(1, #S.parts)].id, 10 + k * 14) end
  -- once the legs are out it holds the body up
  if k > 0.65 then drive(hx, 0.5, C.HEIGHT * band(k, 0.65, 0.95)) end
  local mouth = 0
  if k > 0.9 then
    mouth = band(k, 0.9, 1) * 1.3
    if not S.roared then
      S.roared = true
      log("ROAAAR!")
      for i = 1, 4 do shake(S.parts[random(1, #S.parts)].id, 25) end
    end
  end
  drawMonster(k, mouth)
  if k >= 1 then
    S.noPrey, S.calmFor, S.alpha = 0, 0, 1
    setState("monster")
  end
end

-- the monster's mind: picks a target, a way to move and an attack
local function think(hx, hy)
  local g = grudgeTarget(hx, hy)
  if g ~= 0 then S.prey = g
  elseif not alive(S.prey) then S.prey = nearest(hx, hy, C.AGGRO * 1.6, S.host) end
  if S.prey == 0 then return end
  local px, py = pos(S.prey)
  local d = dist(hx, hy, px, py)
  local hungry = S.hunger > 0.25
  local angry = S.anger > 0.4 or S.grudge[S.prey] ~= nil
  -- stalking: it fades nearly invisible while far away
  S.alphaTarget = (FEATURE.stealth and d > 5 and not angry) and C.STEALTH or 1
  if S.act ~= nil or S.now - S.lastAttack < C.COOLDOWN then return end
  if S.calmFor > 3 then return end          -- fed and calm: no new attacks
  local crowd = countNear(hx, hy, C.SPIKE_RANGE, S.host)
  local roll = random()
  local pick
  if FEATURE.spikes and crowd >= 2 and roll < 0.5 then pick = "spikes"
  elseif FEATURE.grab and d < C.EAT * 1.4 and hungry then pick = "bite"
  elseif FEATURE.slash and d < C.SLASH and (angry or not hungry) and roll < 0.7 then pick = "slash"
  elseif FEATURE.grab and d < C.GRAB and roll < 0.55 then
    pick = "grab"
    if not hungry and FEATURE.throw and S.now - (S.lastThrow or -99) > 8 and (angry or random() < 0.5) then
      pick = "throw" S.lastThrow = S.now
    elseif not hungry then pick = nil end
  elseif FEATURE.web and d > 3 and d < C.WEB and S.webs[S.prey] == nil and roll < 0.45 then pick = "web"
  elseif FEATURE.leap and d > 2 and d < 5.5 and S.now - S.lastLeap > 3 and roll < 0.35 then pick = "leap"
  elseif FEATURE.roar and S.now - S.lastRoar > 14 and roll < 0.12 then pick = "roar"
  end
  if pick == nil then return end
  S.lastAttack = S.now
  S.alphaTarget = 1                   -- it shows itself when it strikes
  if pick == "spikes" then startSpikes()
  elseif pick == "bite" then startGrab(S.prey, "bite") S.act.phase = "pull"
  elseif pick == "grab" then startGrab(S.prey, "bite")
  elseif pick == "throw" then startGrab(S.prey, "throw")
  elseif pick == "slash" then startSlash(S.prey)
  elseif pick == "web" then startWeb(S.prey)
  elseif pick == "roar" then startRoar()
  elseif pick == "leap" then
    S.lastLeap = S.now
    S.airUntil = S.now + 0.8
    R.setVelocity(S.host, sign(px - hx) * C.LEAP * 0.7, C.LEAP)
    log("leaps!")
  end
end

local function tickMonster(hx, hy)
  if S.now >= (S.nextThink or 0) then
    S.nextThink = S.now + 0.3
    think(hx, hy)
  end
  updateFloor()
  -- move: walk towards the prey on its tentacle legs
  local busy = S.act ~= nil and (S.act.kind == "grab" and S.act.phase ~= "reach" or S.act.kind == "roar")
  if S.now > (S.airUntil or 0) then
    if S.prey ~= 0 and alive(S.prey) and not busy then
      local px = pos(S.prey)
      local slow = (S.fireT > 0) and 0.35 or 1
      drive(px - sign(px - hx) * 0.7, C.SPEED * slow)
    else
      drive(hx, 0.5)
    end
  end
  -- fade in and out
  S.alpha = lerp(S.alpha, S.alphaTarget or 1, min(1, S.dt * 2))
  setAlpha(S.alpha)
  stepAct()
  drawMonster(1, mouthOpen())
  -- fed, or nobody to hunt: calm down
  if S.prey == 0 then S.noPrey = S.noPrey + S.dt else S.noPrey = 0 end
  if S.hunger < 0.1 and S.anger < 0.2 then S.calmFor = S.calmFor + S.dt else S.calmFor = 0 end
  S.hunger = min(1, S.hunger + C.HUNGER_RATE * 0.5 * S.dt)
  S.anger = max(0, S.anger - S.dt * 0.03)
  local calm = S.calmFor > 5 or S.noPrey > 7 or inState() > C.MONSTER_MAX
  if calm and S.act == nil and not yes(inNum("transform", 0)) then
    show(S.armP, false) show(S.webP, false) show(S.netP, false) show(S.spikeP, false)
    setAlpha(1)
    S.alpha = 1
    setState("calming")
  end
end

local function tickCalming(hx, hy)
  local k = 1 - clamp(inState() / C.CALM, 0, 1)
  if k > 0.65 then drive(hx, 0.5, C.HEIGHT * band(k, 0.65, 0.95)) end
  drawMonster(k, 0)
  if k <= 0 then
    restore()
    hideMonster()
    setState("bonded")
  end
end

local function tickHost()
  if not alive(S.host) then leave(false, "its host died") return end
  local hx, hy = pos(S.host)
  R.setPosition(S.core, hx, hy)          -- the core rides along, hidden
  prepare()
  noticePain()
  if weaknesses(hx, hy) then return end
  local st = S.state
  if st == "bonded" then tickBonded(hx, hy)
  elseif st == "transforming" then tickTransforming(hx, hy)
  elseif st == "monster" then tickMonster(hx, hy)
  elseif st == "calming" then tickCalming(hx, hy)
  end
end

-- ============================ MAIN LOOP ==============================
local function tick()
  S.now = readTime()
  S.dt = clamp(S.now - S.last, 0, 0.2)
  S.last = S.now
  S.tick = S.tick + 1
  if S.state == "dead" then return end
  scanStep()
  if S.tick % 3 == 0 then updateWebs() end
  local st = S.state
  if st == "spawning" then tickSpawning()
  elseif st == "jar" then tickJar()
  elseif st == "free" then tickFree()
  elseif st == "entering" then tickEntering()
  elseif st == "leaving" then tickLeaving()
  elseif st == "stunned" then tickStunned()
  elseif st == "melting" then tickMelting()
  else tickHost()
  end
end

local function heartbeat()
  local cx, cy = 0, 0
  if ok(S.core) then cx, cy = pos(S.core) end
  log(string.format("state=%s people=%d pieces=%d hunger=%.2f anger=%.2f at %.1f,%.1f",
    S.state, #S.people, #S.pool, S.hunger, S.anger, cx, cy))
end

-- ===================== CHIP EVENTS (replace the example's) ===========
function OnInit()
  math.randomseed(floor(((env and env.systemTime and env.systemTime()) or 0) % 100000))
  S.now = readTime()
  S.last, S.started = S.now, S.now
  local cx, cy = 0, 0
  if camera and camera.getPosition then cx, cy = camera.getPosition() end
  S.jx, S.jy = cx or 0, (cy or 0) + 1
  request(C.JAR, S.jx, S.jy, "jar")
  setState("spawning")
  log("a jar with something black inside...")
  log("direct API: " .. tostring(RAW ~= nil) ..
      "  missing: " .. ((#MISSING > 0) and table.concat(MISSING, ",") or "none"))
end

function OnSpawned(requestId, entities, reason)
  local fine, err = pcall(onSpawned, requestId, entities, reason)
  if not fine then log("ERROR in spawn: " .. tostring(err)) end
end

function OnActivated() end
function SYM_STATE() return S.state end

function OnTick()
  local fine, err = pcall(tick)
  if not fine then
    S.errors = S.errors + 1
    if S.now - S.lastErr > 2 then
      S.lastErr = S.now
      log("ERROR: " .. tostring(err))
    end
  end
  if S.now - S.lastBeat > C.HEARTBEAT then
    S.lastBeat = S.now
    pcall(heartbeat)
  end
end

local function cleanup()
  restore()
  for id in pairs(S.webs) do if ok(id) then R.freeze(id, false) end end
  S.webs = {}
end
function OnDeactivated() pcall(cleanup) end
function OnDestroy() pcall(cleanup) end
-- ======================== END OF SYMBIOTE ========================
