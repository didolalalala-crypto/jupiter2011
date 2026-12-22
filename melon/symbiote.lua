-- =====================================================================
--                         BLACK SYMBIOTE  v13
--              Melon Playground  /  Melon Sandbox  Lua Chip
-- =====================================================================
--  HOW TO USE
--   1. Paste ALL of this at the END of the chip's code (below the
--      example) and press the save button.
--   2. In the chip's SETTINGS raise the instruction limit as high as it goes.
--   3. Put a few people near the camera and activate the chip.
--   4. It finds people by itself. Tapping a person is only a way to
--      point it at someone (double-tap teaches it an unknown name).
--      If it presses against something for about a second, it takes
--      it for a body, learns its name and gets in.
--
--  WHAT IT DOES
--   JAR       A small, eyeless black jelly with eight writhing tendril
--             arms lives in a glass jar. It presses against the glass,
--             feels around and slams the jar so it rattles.
--   FREE      When the jar breaks it splashes out. It looks around; when
--             it sees someone it reaches out with its tendrils, drags
--             itself along the ground towards them and leaps on them.
--   ENTERING  It stops next to them, reaches into their body and shoots
--             in its module (a real syringe the game sticks into them);
--             the jelly flows in through its arms. Their eyes glow.
--   BONDED    Hidden inside, it watches. Everyone it sees builds up its
--             attention (aggro); hunger, and anyone who hurts its host,
--             make it angry. When aggro is high enough it transforms.
--   TRANSFORM Convulsions, the skin darkens from the chest out, black
--             bursts out and swirls, then builds a huge new body over
--             the host: thick legs, a broad chest, muscular arms with
--             claws, a big head with slanted white eyes, a wide jaw full
--             of teeth, a long tongue and tendrils from the back.
--             It ends with a roar.
--   MONSTER   Walks on two legs and hunts what it sees: chases, leaps,
--             slashes with its claws (cutting limbs off), shoots webs,
--             pulls people in with a tendril, lifts them to its mouth
--             and bites their head off, throws them, bursts spikes when
--             surrounded, roars. While stalking from afar it fades.
--             If it loses sight of its prey it searches where it last
--             saw them.
--   WEAKNESS  Fire, loud noise and electricity force it out. Near fire
--             its arms tremble, it slows down and slowly melts; burning
--             it melts away - if the fire goes in time it pulls itself
--             back together. Outside it lies flat and shivers.
--
--  The console reports what it is doing. If it misbehaves, send a
--  screenshot of the console.
-- =====================================================================

-- Everything below lives inside one function, so its names never clash with
-- (or add up with) the example code above it in the chip.
local function BLACK_SYMBIOTE()

-- ============================ SETTINGS ===============================
local C = {
  -- how much work the chip does per tick:
  --   1 = light (works with the chip's default limit of 1000 instructions)
  --   2 = medium (limit 3000 or more)   3 = smooth (limit 15000 or more)
  QUALITY = 1,                  -- 1 is safest; drops by itself if the chip complains

  -- objects the chip spawns
  JAR = "glass_jar",
  PIECE = "plastic_plate",      -- resizable plate (0.4 wide) tinted black
  PIECE_BACKUP = "tennis_ball", -- used if the plate can't be spawned
  PIECE_BASE = 0.4,             -- width of the piece object at scale 1
  BACKUP_BASE = 0.128,
  SPAWN_PER_TICK = 12,          -- pieces requested per tick at start

  -- the jelly (soft body)
  JELLY = 8,                    -- particles around the edge
  JELLY_FILL = 3,               -- big pieces filling the middle
  JELLY_W = 0.34,               -- width on the ground (small: the mass is in its arms)
  JELLY_H = 0.15,               -- height
  JARMS = 8,                    -- tendril arms of the jelly
  JARM_PTS = 4,
  CORE = 0.25,                  -- scale of the hidden physical core
  SENSOR_W = 0.8,               -- the core is also the touch sensor: its size
  SENSOR_H = 0.45,              --   (scale of a plate) while it is outside
  CRAWL_SPEED = 1.9,
  POUNCE = 1.3,                 -- leaps onto a person from this distance

  -- finding and entering a host
  SEEK = 45,
  REACH = 1.9,                  -- stops this close and reaches out with its arms
  -- the module: a real game item (a syringe) it shoots into the person. The
  -- game sticks it into the body and tells us which body part it hit.
  MODULE = "syringe_healing",
  MODULE_SPEED = 7,
  MODULE_WAIT = 1.2,            -- if it doesn't stick by then, it gets in anyway
  ARM_TIME = 0.5,               -- seconds for an arm to reach the body
  INJECT = 1.3,                 -- seconds for the jelly to flow in through the arms
  ENTER_TIME = 1.3,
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

  -- the monster body (all sizes are multiplied by GROW)
  BACK = 4,                     -- tendrils from the back (also the jelly's arms)
  BACK_PTS = 4,
  ARM_PTS = 9,                  -- the grabbing tendril
  TONGUE_PTS = 5,
  TEETH = 10,
  VEINS = 6,
  SPIKES = 6,
  WEB_PTS = 6,
  NET = 6,
  WALK = 2.8,                   -- walking speed
  RUN = 4.2,                    -- running speed when angry
  LEAP = 8,

  -- senses
  VIEW = 14,                    -- how far it sees
  NEAR_SENSE = 2.5,             -- feels anyone this close, even behind it
  AGGRO_CHASE = 0.3,            -- attention needed to go after someone
  AGGRO_CHANGE = 0.55,          -- attention (with hunger) to transform
  FORGET = 0.12,                -- attention lost per second out of sight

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
  MELT = 9,                     -- seconds to melt away while burning
  MELT_NEAR = 25,               -- seconds to melt away just from being near fire
  FIRE_NEAR = 3,                -- fire this close makes it tremble and melt slowly
  REGROW = 6,
  NOISE = 8,
  NOISE_OUT = 6,
  VOLT = 0.5,                   -- voltage that hurts it
  VOLT_OUT = 1.5,
  STUN = 6,
  SWITCH = 0.02,                -- chance every 10 s to change body

  -- eyes (world units)
  GLOW = 0.035,

  -- chip speed
  SCAN_STEP = 4,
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
                    "tree", "cooler", "light", "watermelon", "ball", "staff", "costume", "chip" }
-- things a tap must never turn into a target (the chip itself, machines)
local NOTAP = { "chip", "lua", "button", "lever", "wire", "jar", "plate", "screen", "timer",
                "trigger", "sensor", "radar", "controller", "generator", "battery", "relay" }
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
  "isOnFire", "delete", "getFullBounds", "getVoltage", "getAngle" }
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
  jelly = {}, fill = {}, rigP = {}, backP = {}, armP = {}, tongueP = {},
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
  rig = nil, backs = nil, arm = nil, tongue = nil, floor = 0, mouth = 0,
  -- senses
  aware = {}, learned = {}, tapLast = -99, lastSeen = nil, look = 0,
  anchor = {}, rootOf = {}, module = 0, modHit = nil, shot = nil,
  jarmP = {}, nearX = {}, nnx = {}, lastTouched = nil, lastTouchT = -99, contactId = nil, contactT = 0,
  -- world knowledge
  people = {}, heads = {}, fires = {}, noises = {}, cache = {}, eaten = {},
  ids = nil, n = 0, i = 1, np = {}, nr = {}, nl = {}, nh = {}, nf = {}, nn = {},
  names = {}, passes = 0, diag = 10,
  eyeKey = nil,
}

local function log(msg) print("[symbiote] " .. msg) end
-- The drawing work is split into small jobs; each tick runs only a few of
-- them in turn (light: 1, medium: 3, smooth: all) and moves a limited
-- number of pieces, so no tick goes over the chip's instruction limit.
local JOBS_PER_TICK = ({ 1, 3, 99 })[C.QUALITY] or 1
local FLUSH = ({ 7, 30, 250 })[C.QUALITY] or 7
local OPS_PER_TICK = ({ 10, 30, 300 })[C.QUALITY] or 10
-- if the chip stops a tick for doing too much, use a lighter quality
local function lowerQuality(why)
  if C.QUALITY <= 1 then return end
  C.QUALITY = C.QUALITY - 1
  JOBS_PER_TICK = ({ 1, 3, 99 })[C.QUALITY]
  FLUSH = ({ 7, 30, 250 })[C.QUALITY]
  OPS_PER_TICK = ({ 10, 30, 300 })[C.QUALITY]
  print("[symbiote] too much work per tick (" .. tostring(why) .. ") - quality lowered to " .. C.QUALITY)
end
local function runJobs(jobs)
  local n = #jobs
  if S.jobs ~= jobs then S.jobs, S.job = jobs, 0 end
  for _ = 1, min(JOBS_PER_TICK, n) do
    S.job = S.job % n + 1
    jobs[S.job]()
  end
end
-- called by the game when the symbiote's core touches something (set later)
local onTouch = function(other) end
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
    if S.learned[s] then
      k = "r"
    elseif LIVING[s] then
      k = LIVING[s]
    elseif has(name, NOISY) then
      k = "n"
    elseif has(name, ELECTRIC) then
      k = "e"
    elseif has(name, PERSON) and not has(name, NOTPERSON) then
      -- a whole person, or (q) maybe one: used if nothing better is found
      local kids = childIds(id)
      if #kids >= 3 or height(id) >= 0.8 then
        k = "r"
        -- the person object itself may stay where it was spawned while its
        -- body walks away: follow the middle of the body instead
        local best = 0
        for i = 1, #kids do
          local s2 = short(lname(kids[i]))
          if s2 == "middlebody" then best = kids[i] break end
          if s2 == "upperbody" or (best == 0 and LIVING[s2]) then best = kids[i] end
        end
        if best ~= 0 then S.anchor[id] = best S.rootOf[best] = id end
      else
        k = "q"
      end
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
    S.np, S.nr, S.nl, S.nh, S.nf, S.nn, S.nnx = {}, {}, {}, {}, {}, {}, {}
  end
  local jx, jy
  if S.state == "free" and ok(S.core) then jx, jy = pos(S.core) end
  local hx, hy
  if S.collect > 0 and ok(S.host) then hx, hy = pos(S.host) end
  for _ = 1, C.SCAN_STEP do
    if S.i > S.n then
      if #S.np > 0 then S.people = S.np
      elseif #S.nr > 0 then S.people = S.nr
      elseif #S.nl > 0 then S.people = S.nl
      else
        -- no bodies found, but heads were: hunt the heads
        local hs = {}
        for i = 1, #S.nh do hs[#hs + 1] = S.nh[i][1] end
        S.people = hs
      end
      S.heads, S.fires, S.noises, S.nearX = S.nh, S.nf, S.nn, S.nnx
      S.ids = nil
      S.passes = S.passes + 1
      if S.collect > 0 then S.collect = S.collect - 1 end
      if S.passes == 1 then
        log("objects: " .. S.n .. "  people found: " .. #S.people ..
            (#S.np > 0 and " (by body parts)" or (#S.nr > 0 and " (as whole objects)" or
            (#S.nl > 0 and " (by name only)" or " - TAP A PERSON to show it"))))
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
          local a = S.anchor[id]
          if a and ok(a) then
            if alive(a) then S.nr[#S.nr + 1] = a end
          elseif alive(id) then
            S.nr[#S.nr + 1] = id
          end
        elseif k == "q" then
          if alive(id) then S.nl[#S.nl + 1] = id end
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
      -- just after getting in: small unknown things right at the host are its limbs
      if hx ~= nil and k == "x" and not S.mine[id] and not S.known[id] then
        local x, y = pos(id)
        if dist(x, y, hx, hy) < 0.9 then
          local x1, y1, x2, y2 = R.getFullBounds(id)
          local small = type(x1) == "number" and type(x2) == "number" and (x2 - x1) < 0.6 and (y2 - y1) < 0.8
          local nm = lname(id)
          if small and not has(nm, NOTPERSON) and not has(nm, NOTAP) then addPart(id) end
        end
      end
      if jx ~= nil and k == "x" and not S.mine[id] then
        local x, y = pos(id)
        if abs(x - jx) < 1.5 and abs(y - jy) < 1.5 then S.nnx[#S.nnx + 1] = id end
      end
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
local RIG_N = 37                     -- pieces of the monster body (see c_rig)
local GROUPS = {
  { "jelly", C.JELLY }, { "fill", C.JELLY_FILL }, { "rigP", RIG_N },
  { "backP", C.BACK * (C.BACK_PTS - 1) }, { "armP", C.ARM_PTS - 1 },
  { "jarmP", C.JARMS * (C.JARM_PTS - 1) },
  { "tongueP", C.TONGUE_PTS - 1 }, { "webP", C.WEB_PTS - 1 }, { "netP", C.NET },
  { "eyeP", 2 }, { "teethP", C.TEETH }, { "veinP", C.VEINS }, { "spikeP", C.SPIKES },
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
  -- outside it is a wide, flat touch sensor under the jelly; inside the jar
  -- or a body it is small
  if on then
    R.setScale(c, C.SENSOR_W, C.SENSOR_H)
    S.coreH = C.SENSOR_H * S.base
  else
    R.setScale(c, C.CORE, C.CORE)
    S.coreH = C.CORE * S.base
  end
end

-- hands the pieces out to their jobs, one group per call; true when done
local function assign()
  local g = S.assignG or 1
  if g == 1 then S.assignI = 1 end
  local name, count = GROUPS[g][1], GROUPS[g][2]
  local list = {}
  local i = S.assignI
  for _ = 1, count do
    if S.pool[i] then list[#list + 1] = S.pool[i] end
    i = i + 1
  end
  S[name] = list
  S.assignI = i
  S.assignG = g + 1
  return S.assignG > #GROUPS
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
    request(C.MODULE, S.jx, S.jy - 30, "module")
    S.toRequest = totalPieces()
  elseif req.kind == "core" then
    S.core = id
    puppet(id)
    R.freezeRotation(id, true)
    R.setScale(id, C.CORE, C.CORE)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    R.setVisible(id, false)
    -- the game tells us whatever the core touches: that is how it finds
    -- people even if it does not know what they are called
    local e = Entity(id)
    local fine = pcall(function()
      e:subscribeCollisionEnter(function(other) onTouch(other) end)
      e:subscribeTriggerEnter(function(other) onTouch(other) end)
    end)
    log("touch sensor: " .. (fine and "on" or "not available"))
  elseif req.kind == "module" then
    S.module = id
    puppet(id)
    R.setVisible(id, false)
    pcall(function()
      Entity(id):subscribeCollisionEnter(function(other)
        local o = other
        if type(o) == "table" then o = o._id end
        if type(o) == "number" and not S.mine[o] and S.shot then S.modHit = o end
      end)
    end)
    log("module ready: " .. req.alias)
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
  local most = ({ 4, 8, C.SPAWN_PER_TICK })[C.QUALITY] or 4
  while S.toRequest > 0 and n < most do
    request(C.PIECE, S.jx, S.jy - 30, "piece")
    S.toRequest = S.toRequest - 1
    n = n + 1
  end
end
-- ============================ DRAWING ===============================
-- Pieces are not moved straight away: place() only remembers where a piece
-- should go, and flush() moves a limited number of pieces each tick. This
-- keeps every tick light enough for the chip's instruction limit.
local TQ = {}                 -- id -> { x, y, w, h, angle, queued }
local QUEUE, QH, QT = {}, 1, 0
local function place(id, x, y, w, h, angle)
  if id == nil then return end
  local t = TQ[id]
  if t == nil then t = {} TQ[id] = t end
  t[1], t[2], t[3], t[4], t[5] = x, y, w, h, angle
  if not t[6] then
    t[6] = true
    QT = QT + 1
    QUEUE[QT] = id
  end
end
local function flush(n)
  local base = S.base
  for _ = 1, n do
    if QH > QT then QH, QT = 1, 0 return end
    local id = QUEUE[QH]
    QUEUE[QH] = nil
    QH = QH + 1
    local t = TQ[id]
    t[6] = false
    R.setPosition(id, t[1], t[2])
    R.setScale(id, max(t[3], 0.004) / base, max(t[4], 0.004) / base)
    R.setAngle(id, t[5])
  end
end
-- moves a piece right now (for the few that must not lag)
local function placeNow(id, x, y, w, h, angle)
  if id == nil then return end
  R.setPosition(id, x, y)
  R.setScale(id, max(w, 0.004) / S.base, max(h, 0.004) / S.base)
  R.setAngle(id, angle)
end
-- Showing, hiding, colouring and deleting many pieces is queued too: one
-- queue entry covers a whole list, and a few pieces are done each tick.
local OPS, OH, OT = {}, 1, 0
local function later(list, op, from, to, r, g, b, a)
  if list == nil then return end
  OT = OT + 1
  OPS[OT] = { list, op, from or 1, to or #list, r, g, b, a }
end
local function flushOps(n)
  while n > 0 and OH <= OT do
    local q = OPS[OH]
    local list, op, i, to = q[1], q[2], q[3], q[4]
    while n > 0 and i <= to do
      local id = list[i]
      if id then
        if op == "v" then R.setVisible(id, q[5])
        elseif op == "c" then R.setColor(id, q[5], q[6], q[7], q[8])
        elseif op == "d" then R.delete(id) end
      end
      i = i + 1
      n = n - 1
    end
    q[3] = i
    if i > to then OPS[OH] = nil OH = OH + 1 end
  end
  if OH > OT then OH, OT = 1, 0 end
end
local function show(list, on, from, to)
  if list == nil then return end
  local a, b = from or 1, to or #list
  if b - a < 3 then
    for i = a, b do if list[i] then R.setVisible(list[i], on) end end
  else
    later(list, "v", a, b, on)
  end
end
local function paint(list, r, g, b, a)
  later(list, "c", 1, #list, r, g, b, a or 1)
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
    if wiggle and wiggle > 0 and C.QUALITY > 1 then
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
local RESTX, RESTY = {}, {}
local function jellyRest(i, n, w, h)
  -- dome outline: the bottom row lies flat, the top makes an arch
  if RESTX[i] == nil then
    local half = floor(n / 2)
    if i <= half then
      RESTX[i], RESTY[i] = ((i - 1) / (half - 1) - 0.5), 0
    else
      local a = pi * ((i - half) / (n - half + 1))
      RESTX[i], RESTY[i] = cos(a) * 0.5, sin(a)
    end
  end
  return RESTX[i] * w, RESTY[i] * h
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
local function jellyStep(cx, cy, w, h, reach, walls, stiff, tremble, from, to)
  local P = S.jellyPts
  if P == nil then jellyInit(cx, cy) P = S.jellyPts end
  local n = P.n
  from, to = from or 1, min(to or n, n)
  -- it may run only every few ticks: use the time since the last run
  local key = (from == 1) and "t" or "t2"
  local dt = clamp(S.now - (P[key] or (S.now - S.dt)), 0.001, 0.12)
  P[key] = S.now
  local g = 9.8 * dt * dt
  local now = S.now
  for i = from, to do
    local vx, vy = (P.x[i] - P.px[i]) * 0.85, (P.y[i] - P.py[i]) * 0.85
    P.px[i], P.py[i] = P.x[i], P.y[i]
    P.x[i], P.y[i] = P.x[i] + vx, P.y[i] + vy - g
  end
  local front = S.dir
  local half = floor(n / 2)
  for _ = 1, 1 do
    for i = from, to do
      local ox, oy = jellyRest(i, n, w, h)
      -- ripples running over the top
      if i > half then
        oy = oy * (1 + sin(now * 2.3 + i * 1.7) * 0.12)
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
local function jellyDraw(alphaMelt, part)
  local P = S.jellyPts
  if P == nil then return end
  part = part or 0          -- 0 = everything, 1 = the outline, 2 = the middle
  local n = P.n
  local sx, sy, top = 0, 0, -1e9
  for i = 1, n do sx, sy = sx + P.x[i], sy + P.y[i] if P.y[i] > top then top = P.y[i] end end
  local cx, cy = sx / n, sy / n
  local list = S.jelly
  for i = 1, (part == 2) and 0 or #list do
    local j = (i % n) + 1
    local x0, y0, x1, y1 = P.x[i], P.y[i], P.x[j], P.y[j]
    -- each edge piece spans to its neighbour, so the outline is closed
    local len = dist(x0, y0, x1, y1)
    local th = max(0.05, (top - cy) * 0.9) * alphaMelt
    place(list[i], (x0 + x1) * 0.5 * 0.7 + cx * 0.3, (y0 + y1) * 0.5 * 0.7 + cy * 0.3,
          len * 1.25 + th * 0.4, th, atan2(y1 - y0, x1 - x0) * DEG)
  end
  local fill = S.fill
  if part == 1 then return cx, cy, top end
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
-- ============================ SENSES ================================
-- Everyone it notices gets an "attention" value (aggro) from 0 to 1.
-- Seeing someone raises it (faster when they are close), losing sight of
-- them lowers it. Hurting its host sets it to 1. The one with the most
-- attention is the target; if it can't see them any more it searches
-- where it last saw them.

local function awareOf(id)
  local A = S.aware[id]
  if A == nil then A = { a = 0, x = 0, y = 0, t = -99, seen = false } S.aware[id] = A end
  return A
end

-- can it see p from (x, y) looking towards dir?
local function canSee(x, y, dir, px, py)
  local d = dist(x, y, px, py)
  if d > C.VIEW then return false, d end
  if d < C.NEAR_SENSE then return true, d end           -- feels anyone very close
  local ahead = (px - x) * dir
  return ahead > -0.25 * d and abs(py - y) < 4, d       -- a wide cone in front
end

-- updates attention for everyone; returns the best target and its distance
local function perceive(x, y, dir, dt, skip, sense)
  local best, bestScore, bestD = 0, 0, 1e9
  sense = sense or 1
  for i = 1, #S.people do
    local p = S.people[i]
    if p ~= skip and alive(p) then
      local px, py = pos(p)
      local vis, d = canSee(x, y, dir, px, py)
      local A = awareOf(p)
      if vis then
        local gain = (1.3 - d / C.VIEW) * 0.9 * sense
        -- people that move fast get noticed faster
        local vx, vy = vel(p)
        if abs(vx) + abs(vy) > 2 then gain = gain * 1.6 end
        if not A.seen and A.a > 0.3 then log("spotted " .. tostring(R.getName(p)) .. " again") end
        A.a = min(1, A.a + gain * dt)
        A.x, A.y, A.t, A.seen = px, py, S.now, true
      else
        A.seen = false
        A.a = max(0, A.a - C.FORGET * dt)
      end
      local score = A.a + (S.grudge[p] and 1 or 0) - d * 0.01
      if A.a > 0.02 and score > bestScore then best, bestScore, bestD = p, score, d end
    end
  end
  -- forget the dead and the eaten
  for id, A in pairs(S.aware) do
    if not alive(id) then S.aware[id] = nil end
  end
  return best, bestD
end

local function attention(id)
  local A = S.aware[id]
  return A and A.a or 0
end

-- ---- tapping a person makes them the target (and teaches their name)
local function tapped()
  if input == nil or input.pointerDown == nil or input.pointerRaycast == nil then return 0 end
  if not yes(input.pointerDown()) then return 0 end
  if S.now - S.tapLast < 0.3 then return 0 end
  S.tapLast = S.now
  local hit = input.pointerRaycast()
  if type(hit) == "table" then hit = hit._id end
  if type(hit) ~= "number" or hit == 0 or S.mine[hit] or not ok(hit) then return 0 end
  local name = lname(hit)
  if has(name, NOTAP) then return 0 end            -- e.g. tapping the chip to edit it
  local k = kindOf(hit)
  local target = S.anchor[hit] or hit
  if k ~= "p" and k ~= "r" and k ~= "l" and k ~= "h" and k ~= "q" then
    -- not known as a person: only a double tap on it teaches that it is one
    if S.tapHit ~= hit or S.now - (S.tapHitT or -9) > 0.7 then
      S.tapHit, S.tapHitT = hit, S.now
      return 0
    end
  end
  if k == "l" or k == "h" then
    -- a limb: find the middle of that body
    local hx, hy = pos(hit)
    local best, bd = 0, 1.2
    for i = 1, #S.people do
      local px, py = pos(S.people[i])
      local d = dist(hx, hy, px, py)
      if d < bd then best, bd = S.people[i], d end
    end
    if best ~= 0 then target = best end
  elseif k ~= "p" and k ~= "r" then
    -- something it did not know was a person: learn that name
    local s = short(lname(hit))
    if s ~= "" then
      S.learned[s] = true
      for id, kk in pairs(S.cache) do if kk == "x" or kk == "q" then S.cache[id] = nil end end
      S.cache[hit] = "r"
      log("learned that '" .. s .. "' is a person")
    end
  end
  -- make sure it is in the list right away
  local found = false
  for i = 1, #S.people do if S.people[i] == target then found = true end end
  if not found then S.people[#S.people + 1] = target end
  local A = awareOf(target)
  A.a, A.t, A.seen = 1, S.now, true
  A.x, A.y = pos(target)
  S.grudge[target] = S.now
  S.prey = target
  log("target chosen by tap: " .. tostring(R.getName(target)))
  return target
end

-- looks around only four times a second (keeps the ticks light)
local function senseEvery(x, y, dir, skip, mul)
  local dt = S.now - (S.lastSense or 0)
  if dt >= 0.25 then
    S.lastSense = S.now
    S.seeT, S.seeD = perceive(x, y, dir, min(dt, 0.5), skip, mul)
  end
  if S.seeT and S.seeT ~= 0 and not alive(S.seeT) then S.seeT = 0 end
  return S.seeT or 0, S.seeD or 1e9
end
-- ============================ HOST ==================================
local function bond(p)
  S.host, S.parts, S.known, S.prep, S.ready = p, {}, {}, 1, false
  S.head, S.top, S.topY, S.hands, S.limbs, S.upper, S.lower = 0, 0, nil, {}, {}, 0, 0
  addPart(p)
  local list = bodyIds(S.rootOf[p] or p)
  for i = 1, #list do addPart(list[i]) end
  S.collect = 2                     -- gather the other limbs over the next scans
  S.hp0 = healthOf(p)
  S.hpLast = S.hp0
  S.lastSwitch = S.now
  S.rig, S.arm, S.tongue, S.hidden = nil, nil, nil, false
  S.aware[p] = nil
  -- the core stops being solid at once, so it does not shove the person
  coreFree(false)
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
    -- carry the body by its middle, whatever part the module went into
    local mid = 0
    for i = 1, #S.parts do
      local s = short(lname(S.parts[i].id))
      if s == "middlebody" then mid = S.parts[i].id break end
      if (s == "upperbody" or s == "lowerbody") and mid == 0 then mid = S.parts[i].id end
    end
    if mid ~= 0 and mid ~= S.host then S.host = mid end
    S.ready = true
    log("knows its body: " .. #S.parts .. " parts")
  end
  return S.ready
end

local function restore()
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then
      R.setColor(p.id, p.r, p.g, p.b, p.a)
      R.setScale(p.id, p.sx, p.sy)
      R.setVisible(p.id, true)
    end
  end
  S.hidden = false
end

-- the host's own body: darkens from the chest outward, then fades away
-- as the monster body grows over it
local function hostLook(dark, fade)
  local key = floor(dark * 40) * 100 + floor(fade * 40)
  if key == S.skinKey then return end
  S.skinKey = key
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then
      local c = clamp(dark * 1.7 - (p.d / S.maxD) * 0.7, 0, 1)
      R.setColor(p.id, p.r + (0.03 - p.r) * c, p.g + (0.03 - p.g) * c, p.b + (0.05 - p.b) * c,
                 p.a * (1 - fade))
    end
  end
  local hide = fade >= 0.99
  if hide ~= S.hidden then
    S.hidden = hide
    for i = 1, #S.parts do if ok(S.parts[i].id) then R.setVisible(S.parts[i].id, not hide) end end
  end
end

-- black veins crawl from the chest along the limbs
local function drawVeins(k)
  local grow = band(k, 0.05, 0.3)
  local fade = band(k, 0.45, 0.6)
  if grow <= 0 or fade >= 1 or #S.limbs == 0 then show(S.veinP, false) return end
  local hx, hy = pos(S.host)
  for i = 1, #S.veinP do
    local v = S.veinP[i]
    local limb = S.limbs[(i * 3 - 1) % #S.limbs + 1]
    local lx, ly = pos(limb)
    local t = clamp(grow * 1.4 - (i % 3) * 0.15, 0, 1)
    R.setVisible(v, t > 0)
    bar(v, hx, hy, lerp(hx, lx, t) + sin(S.now * 9 + i) * 0.01, lerp(hy, ly, t), 0.02 * (1 - fade) + 0.004)
  end
end

-- which way it faces (towards its prey if it has one)
local function facing()
  if S.prey ~= 0 and ok(S.prey) and ok(S.host) then
    local px = pos(S.prey)
    local hx = pos(S.host)
    if abs(px - hx) > 0.15 then S.dir = (px >= hx) and 1 or -1 end
  end
  return S.dir
end

-- ============================ IK ====================================
-- two-bone limb from (ax, ay) reaching for (tx, ty); bend = +1/-1 picks
-- which way the joint points. Returns joint and end positions.
local acos = math.acos
local function ik(ax, ay, tx, ty, l1, l2, bend)
  local dx, dy = tx - ax, ty - ay
  local d = sqrt(dx * dx + dy * dy)
  local reach = l1 + l2 - 0.001
  if d > reach then
    tx, ty = ax + dx / d * reach, ay + dy / d * reach
    d = reach
  end
  d = max(d, 0.001)
  local a = atan2(ty - ay, tx - ax)
  local c = clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
  local ang = a + acos(c) * bend
  local jx, jy = ax + cos(ang) * l1, ay + sin(ang) * l1
  return jx, jy, tx, ty
end

-- ============================ THE MONSTER BODY ======================
-- 37 pieces in rigP, by name
local RIG = { pelvis = 1, abdomen = 2, chest = 3, trapF = 4, trapB = 5, neck = 6,
  cranium = 7, skullBack = 8, snout = 9, upperJaw = 10, lowerJaw = 11, chin = 12,
  thighF = 13, shinF = 14, footF = 15, calfF = 16, thighB = 17, shinB = 18, footB = 19, calfB = 20,
  uarmF = 21, farmF = 22, handF = 23, bicepF = 24, uarmB = 25, farmB = 26, handB = 27, bicepB = 28,
  clawF1 = 29, clawF2 = 30, clawF3 = 31, clawB1 = 32, clawB2 = 33, clawB3 = 34,
  faceMid = 35, faceTop = 36, faceLow = 37 }

local function newRig()
  return { walk = 0, lean = 0, nod = 0, x = {}, y = {}, w = {}, h = {}, a = {},
           handF = nil, handB = nil, mouthX = 0, mouthY = 0, headX = 0, headY = 0,
           chestX = 0, chestY = 0, shoulderX = 0, shoulderY = 0 }
end

-- stores one piece of the pose (drawn later, so it can fly into place)
local function put(G, i, x, y, w, h, a)
  G.x[i], G.y[i], G.w[i], G.h[i], G.a[i] = x, y, w, h, a
end
local function putBar(G, i, ax, ay, bx, by, thick)
  local len = dist(ax, ay, bx, by)
  put(G, i, (ax + bx) * 0.5, (ay + by) * 0.5, len + thick * 0.5, thick, atan2(by - ay, bx - ax) * DEG)
end

-- works out the whole pose. hx, hy = hips; vx = speed; s = size
local function rigPose(G, hx, hy, vx, s, floorY)
  local d = S.dir
  local dt = clamp(S.now - (G.lastT or S.now), 0, 0.2)
  G.lastT = S.now
  local moving = clamp(abs(vx) / C.WALK, 0, 1.5)
  -- walking: the legs swing with the speed
  G.walk = G.walk + abs(vx) * dt / (0.55 * s) * pi
  local ph = G.walk
  -- leaning into the run, breathing, a slow head bob
  G.lean = lerp(G.lean, clamp(vx * d * 0.07, -0.15, 0.4) + (S.crouch or 0), min(1, dt * 4))
  local breathe = 1 + sin(S.now * 2.2) * 0.03
  local bob = abs(sin(ph)) * 0.04 * s * moving
  hy = hy + bob
  local la = G.lean
  local ux, uy = sin(la) * d, cos(la)              -- up the spine
  -- torso
  local cx, cy = hx + ux * 0.42 * s, hy + uy * 0.42 * s
  G.chestX, G.chestY = cx, cy
  local ang = -la * DEG * d
  put(G, RIG.pelvis, hx + ux * 0.02 * s, hy + uy * 0.02 * s, 0.26 * s, 0.2 * s, ang)
  put(G, RIG.abdomen, hx + ux * 0.2 * s, hy + uy * 0.2 * s, 0.27 * s, 0.22 * s, ang)
  put(G, RIG.chest, cx, cy, 0.46 * s * breathe, 0.32 * s * breathe, ang + d * 4)
  put(G, RIG.trapF, cx + ux * 0.13 * s + d * 0.1 * s, cy + uy * 0.13 * s, 0.2 * s, 0.13 * s, ang - 22 * d)
  put(G, RIG.trapB, cx + ux * 0.13 * s - d * 0.12 * s, cy + uy * 0.13 * s, 0.2 * s, 0.13 * s, ang + 22 * d)
  -- neck and head (the head juts forward like a predator's)
  local nx, ny = cx + ux * 0.16 * s, cy + uy * 0.16 * s
  G.nod = lerp(G.nod, (S.mouth or 0) * 0.25, min(1, dt * 6))
  local hcx = nx + d * 0.1 * s + ux * 0.05 * s
  local hcy = ny + uy * 0.12 * s - G.nod * 0.05 * s
  G.headX, G.headY = hcx, hcy
  putBar(G, RIG.neck, cx + ux * 0.08 * s, cy + uy * 0.08 * s, hcx - d * 0.05 * s, hcy - 0.06 * s, 0.15 * s)
  local tilt = (-la * 0.5 + G.nod) * DEG * d
  -- the head is built around the eyes, leaving them uncovered
  put(G, RIG.cranium, hcx - d * 0.01 * s, hcy + 0.13 * s, 0.3 * s, 0.09 * s, tilt)
  put(G, RIG.skullBack, hcx - d * 0.125 * s, hcy + 0.03 * s, 0.15 * s, 0.24 * s, tilt)
  put(G, RIG.snout, hcx + d * 0.15 * s, hcy + 0.02 * s, 0.07 * s, 0.13 * s, tilt)
  put(G, RIG.upperJaw, hcx + d * 0.03 * s, hcy - 0.075 * s, 0.33 * s, 0.065 * s, tilt)
  -- thin fillers between and around the eyes, so the face is solid black
  -- without covering the eyes themselves
  put(G, RIG.faceMid, hcx + d * 0.022 * s, hcy + 0.035 * s, 0.05 * s, 0.13 * s, tilt)
  put(G, RIG.faceTop, hcx + d * 0.03 * s, hcy + 0.105 * s, 0.26 * s, 0.04 * s, tilt)
  put(G, RIG.faceLow, hcx + d * 0.03 * s, hcy - 0.04 * s, 0.26 * s, 0.035 * s, tilt)
  -- the lower jaw swings open from its hinge at the back
  local open = clamp(S.mouth or 0, 0, 1.4)
  local hingeX, hingeY = hcx - d * 0.11 * s, hcy - 0.1 * s
  local ja = -open * 0.75                         -- the jaw drops as it opens
  local jdx, jdy = cos(ja) * d, sin(ja)
  local jx, jy = hingeX + jdx * 0.16 * s, hingeY + jdy * 0.16 * s
  put(G, RIG.lowerJaw, jx, jy, 0.32 * s, 0.06 * s, atan2(jdy, jdx) * DEG)
  put(G, RIG.chin, hingeX + jdx * 0.27 * s, hingeY + jdy * 0.27 * s - 0.03 * s, 0.08 * s, 0.06 * s, atan2(jdy, jdx) * DEG)
  G.jawX, G.jawY, G.jawDX, G.jawDY, G.hingeX, G.hingeY = jx, jy, jdx, jdy, hingeX, hingeY
  G.mouthX, G.mouthY = hcx + d * 0.1 * s, hcy - 0.1 * s - open * 0.06 * s
  -- legs: two-bone IK to feet that swing back and forth on the floor
  local legL = 0.37 * s
  for side = 0, 1 do
    local p2 = ph + side * pi
    local swing = sin(p2) * 0.3 * s * min(1, moving)
    local lift = max(0, cos(p2)) * 0.14 * s * min(1, moving)
    local hipX = hx + d * (side == 0 and 0.05 or -0.05) * s
    local fx, fy = hipX + d * swing, floorY + lift
    local kx, ky, ex, ey = ik(hipX, hy, fx, fy, legL, legL, d)
    local T, Sn, F, Cf = RIG.thighF, RIG.shinF, RIG.footF, RIG.calfF
    if side == 1 then T, Sn, F, Cf = RIG.thighB, RIG.shinB, RIG.footB, RIG.calfB end
    putBar(G, T, hipX, hy, kx, ky, 0.17 * s)
    putBar(G, Sn, kx, ky, ex, ey, 0.12 * s)
    put(G, Cf, lerp(kx, ex, 0.3) - d * 0.03 * s, lerp(ky, ey, 0.3), 0.1 * s, 0.17 * s, atan2(ey - ky, ex - kx) * DEG + 90)
    putBar(G, F, ex - d * 0.03 * s, ey - 0.02 * s, ex + d * 0.15 * s, ey - 0.02 * s, 0.06 * s)
  end
  G.d, G.moving, G.ph, G.cx_, G.cy_, G.ux, G.uy, G.s = d, moving, ph, cx, cy, ux, uy, s
end

-- the arms are worked out on their own tick (keeps each tick light)
local function rigPoseArms(G)
  if G.s == nil then return end
  local d, moving, ph, cx, cy, ux, uy, s = G.d, G.moving, G.ph, G.cx_, G.cy_, G.ux, G.uy, G.s
  -- arms: hang and swing, or reach for whatever the attacks point them at
  local shX, shY = cx + ux * 0.1 * s, cy + uy * 0.1 * s
  G.shoulderX, G.shoulderY = shX + d * 0.08 * s, shY
  local armL = 0.3 * s
  for side = 0, 1 do
    local sx = shX + d * (side == 0 and 0.1 or -0.1) * s
    local tgt = (side == 0) and G.handF or G.handB
    local tx, ty
    if tgt then
      tx, ty = tgt[1], tgt[2]
    else
      local sw = sin(ph + side * pi + pi) * 0.14 * s * min(1, moving)
      tx = sx + d * (0.12 * s + sw)
      ty = shY - 0.52 * s + abs(sw) * 0.3
    end
    local ex_, ey_, hx2, hy2 = ik(sx, shY, tx, ty, armL, armL, -d)
    local U, Fa, H, B = RIG.uarmF, RIG.farmF, RIG.handF, RIG.bicepF
    local c1, c2, c3 = RIG.clawF1, RIG.clawF2, RIG.clawF3
    if side == 1 then
      U, Fa, H, B = RIG.uarmB, RIG.farmB, RIG.handB, RIG.bicepB
      c1, c2, c3 = RIG.clawB1, RIG.clawB2, RIG.clawB3
    end
    putBar(G, U, sx, shY, ex_, ey_, 0.15 * s)
    put(G, B, lerp(sx, ex_, 0.5) + d * 0.03 * s, lerp(shY, ey_, 0.5), 0.17 * s, 0.13 * s, atan2(ey_ - shY, ex_ - sx) * DEG)
    putBar(G, Fa, ex_, ey_, hx2, hy2, 0.12 * s)
    put(G, H, hx2, hy2, 0.11 * s, 0.11 * s, atan2(hy2 - ey_, hx2 - ex_) * DEG)
    -- three claws fan out from the hand
    local ha = atan2(hy2 - ey_, hx2 - ex_)
    for c = 0, 2 do
      local ca = ha + (c - 1) * 0.35
      local id = (c == 0) and c1 or ((c == 1) and c2 or c3)
      putBar(G, id, hx2, hy2, hx2 + cos(ca) * 0.13 * s, hy2 + sin(ca) * 0.13 * s, 0.025 * s)
    end
    if side == 0 then G.handFX, G.handFY = hx2, hy2 else G.handBX, G.handBY = hx2, hy2 end
  end
end

-- draws the pose. settle 0..1: the pieces fly out of the chest (0) and
-- land in place (1); alpha fades it while stalking
local function rigDraw(G, settle, from, to)
  local list = S.rigP
  local hx, hy = pos(S.host)
  for i = from, min(to, #list) do
    local id = list[i]
    local x, y, w, h, a = G.x[i], G.y[i], G.w[i], G.h[i], G.a[i]
    if x ~= nil then
      if settle < 1 then
        -- bursting out: the pieces swirl around the chest, then land
        local sa = S.now * 5 + i * 0.8
        local ring = (1 - settle) * (0.25 + 0.6 * sin(settle * pi))
        x = lerp(hx, x, settle) + cos(sa) * ring
        y = lerp(hy, y, settle) + sin(sa) * ring
        w, h = w * (0.4 + 0.6 * settle), h * (0.4 + 0.6 * settle)
        a = a + (1 - settle) * sa * DEG
      end
      place(id, x, y, w, h, a)
    end
  end
end

-- fading (stealth) in steps of a quarter, so it rarely has to recolour
local function rigAlpha(alpha)
  local key = floor(alpha * 4 + 0.5)
  if key == S.rigAlpha then return end
  S.rigAlpha = key
  local v = max(0.12, key / 4)
  paint(S.rigP, BLACK[1], BLACK[2], BLACK[3], v)
  paint(S.backP, BLACK[1], BLACK[2], BLACK[3], v)
  paint(S.armP, BLACK[1], BLACK[2], BLACK[3], v)
end

-- the face: white slanted eyes in the gap the head leaves for them, teeth
-- along both jaws, and the tongue
local function drawFace(G, s, big, alpha)
  if G.s == nil then return end
  local d = S.dir
  local hx, hy = G.headX, G.headY
  local ew, eh = 0.08 * s * big, 0.125 * s * big
  local e1, e2 = S.eyeP[1], S.eyeP[2]
  if e1 and e2 then
    -- the far eye sits further back and is narrower (3/4 view)
    place(e1, hx + d * 0.085 * s, hy + 0.035 * s, ew, eh, -28 * d)
    place(e2, hx - d * 0.035 * s, hy + 0.03 * s, ew * 0.8, eh * 0.95, -18 * d)
    local key = floor(max(alpha, 0.4) * 10)
    if key ~= S.eyeKey then
      if S.eyeKey == nil then R.setVisible(e1, true) R.setVisible(e2, true) end
      S.eyeKey = key
      R.setColor(e1, 1, 1, 1, key / 10) R.setColor(e2, 1, 1, 1, key / 10)
    end
  end
  -- teeth: a row hanging from the upper jaw, a row standing on the lower
  local n = #S.teethP
  local half = floor(n / 2)
  local open = clamp(S.mouth or 0, 0, 1.4)
  for i = 1, n do
    local id = S.teethP[i]
    local t
    if i <= half then
      t = (i - 0.5) / half
      local x = lerp(hx - d * 0.1 * s, hx + d * 0.17 * s, t)
      place(id, x, hy - 0.112 * s, 0.032 * s * big, 0.05 * s * big, 45)
    else
      t = (i - half - 0.5) / (n - half)
      local x = G.hingeX + G.jawDX * (0.06 + 0.24 * t) * s
      local y = G.hingeY + G.jawDY * (0.06 + 0.24 * t) * s + 0.035 * s
      place(id, x, y, 0.03 * s * big, 0.045 * s * big, 45)
    end
  end
  -- tongue
  if open > 0.4 and big > 0.5 then
    if S.tongue == nil then
      S.tongue = newRope(C.TONGUE_PTS, 0.06, G.mouthX, G.mouthY)
      paint(S.tongueP, 0.4, 0.05, 0.1, 1)
      show(S.tongueP, true)
    end
    local out = open - 0.4
    S.tongue.seg = (0.05 + 0.06 * out) * s / C.GROW
    ropeStep(S.tongue, G.mouthX, G.mouthY, G.mouthX + d * (0.2 + 0.25 * out) * s,
             G.mouthY - 0.2 * out * s + sin(S.now * 8) * 0.04, 0.2, 9.8, 0, nil, 0.88)
    ropeDraw(S.tongue, S.tongueP, 0.05 * s, 0.025 * s)
  elseif S.tongue ~= nil then
    S.tongue = nil
    show(S.tongueP, false)
  end
end

-- tendrils from the back: they wave, curl and whip
local function drawBack(G, s, grow, from, to)
  if G.s == nil then return end
  local d = S.dir
  local per = C.BACK_PTS - 1
  local ax, ay = G.chestX - d * 0.16 * s, G.chestY + 0.08 * s
  for i = from or 1, min(to or C.BACK, C.BACK) do
    local list = {}
    for j = 1, per do list[j] = S.backP[(i - 1) * per + j] end
    local base = (d == 1) and (110 + i * 20) or (70 - i * 20)
    local ang = (base + wob(S.now * 1.4, i * 3) * 28) / DEG
    local len = (0.5 + 0.12 * i) * s * grow
    local tx, ty = ax + cos(ang) * len, ay + sin(ang) * len
    local lag = (base + wob(S.now * 1.4 - 0.7, i * 3) * 28) / DEG
    local cx, cy = ax + cos(lag) * len * 0.55, ay + sin(lag) * len * 0.55 + 0.05
    curve(list, ax, ay, cx, cy, tx, ty, 0.06 * s * grow + 0.006, 0.012, 0.035, i * 2)
  end
end

-- ============================ THE JELLY'S ARMS ======================
-- Eight thin tendril arms grow out of the small body and carry most of
-- its mass. mode: "idle" (writhe and feel around), "crawl" (the front ones
-- reach ahead, slap down and pull), "reach" (stretch to tx, ty by
-- S.reachF), "jar" (press against the glass and the lid)
local function drawJellyArms(cx, cy, top, mode, tx, ty, scale, from, to)
  local per = C.JARM_PTS - 1
  local n = C.JARMS
  local d = S.dir
  local hgt = max(0.04, top - cy)
  local now = S.now
  for i = from or 1, min(to or n, n) do
    local list = {}
    for j = 1, per do list[j] = S.jarmP[(i - 1) * per + j] end
    local side = ((i - 0.5) / n - 0.5) * 2            -- -1 (back) .. 1 (front), before facing
    local ax = cx + side * d * C.JELLY_W * 0.42 * scale
    local ay = cy + hgt * (0.35 + 0.55 * (1 - abs(side)))
    local len = (0.24 + 0.18 * ((i * 5) % 3) / 2) * scale
    local front = side > 0
    local ex, ey
    -- only the two front arms go for the target, and only from close by
    local reacher = (i == n or i == n - 1)
    if mode == "reach" and tx ~= nil and reacher and (S.reachF or dist(ax, ay, tx, ty) < 1.2) then
      local f = S.reachF or (0.6 + 0.3 * sin(now * 3 + i))
      ex, ey = lerp(ax, tx, f), lerp(ay, ty, f) + (i - n + 0.5) * 0.06 * (1 - f)
    elseif mode == "reach" and tx ~= nil and front then
      -- the other front arms stretch that way, but stay short
      local a = atan2(ty - ay, tx - ax) + wob(now * 2, i) * 0.5
      ex, ey = ax + cos(a) * len * 1.3, ay + sin(a) * len * 1.3 + 0.05
    elseif mode == "crawl" and front then
      local ph = (now * 2.4 + i * 0.37) % 1
      local out = (ph < 0.5) and (ph * 2) or (1 - (ph - 0.5) * 2)
      ex = ax + d * len * (0.5 + 1.0 * out)
      ey = cy + 0.01 + max(0, sin(ph * 2 * pi)) * 0.12 * scale
    elseif mode == "jar" then
      local wall = (i % 2 == 1) and S.jw * 0.42 or -S.jw * 0.42
      ex = S.jx + wall * (0.6 + 0.4 * abs(sin(now + i)))
      ey = cy + hgt * (0.8 + 1.2 * abs(sin(now * 1.3 + i)))
    else
      -- writhing: each arm waves on its own rhythm
      local ang = 90 - side * d * 70 + wob(now * 1.3, i * 2.7) * 45
      ex = ax + cos(ang / DEG) * len
      ey = ay + abs(sin(ang / DEG)) * len * 0.9
    end
    local shake_ = S.armShake or 0
    if shake_ > 0 then
      ex = ex + (random() - 0.5) * 0.14 * shake_ * scale
      ey = ey + (random() - 0.5) * 0.1 * shake_ * scale - 0.06 * shake_ * scale
    end
    -- the middle of the arm curls to one side and back
    local mx = (ax + ex) * 0.5 + sin(now * 3 + i * 1.9) * 0.08 * scale
    local my = max(ay, ey) + (0.06 + 0.05 * sin(now * 2.2 + i)) * scale * (1 - shake_ * 0.7)
    curve(list, ax, ay, mx, my, ex, ey, 0.075 * scale, 0.012, 0.03, i * 1.7)
  end
end

-- ============================ MOVEMENT ==============================
-- carries the hips at hipY above the floor and walks them towards tx
local function drive(tx, speed, hipH)
  local hx, hy = pos(S.host)
  local want = S.floor + hipH
  local vx = clamp((tx - hx) * 2.5, -speed, speed)
  local vy = clamp((want - hy) * 7, -6, 6)
  R.setVelocity(S.host, vx, vy)
  -- hold the rest of the (hidden) body together
  if ok(S.upper) then
    local ux, uy = pos(S.upper)
    R.setVelocity(S.upper, vx + (hx - ux) * 5, (want + 0.2 - uy) * 7)
  end
  if ok(S.head) and S.head ~= S.host then
    local qx, qy = pos(S.head)
    R.setVelocity(S.head, vx + (hx - qx) * 5, (want + 0.4 - qy) * 7)
  end
  S.lastVX = vx
end

-- the floor: the hidden core is let loose under the monster and lands on
-- whatever is below, so the monster always knows where the ground is
local function trackFloor(hx)
  if not ok(S.core) then return end
  local cx, cy = pos(S.core)
  local vx, vy = vel(S.core)
  if abs(cx - hx) > 3 then
    R.setPosition(S.core, hx, S.floor + 0.3)
    R.setVelocity(S.core, 0, 0)
  else
    R.setVelocity(S.core, (hx - cx) * 8, vy)
  end
  local ground = cy - 0.5 * (S.coreH or C.CORE * S.base)
  S.floor = lerp(S.floor, ground, min(1, S.dt * 6))
end

local function hideMonster()
  show(S.rigP, false) show(S.veinP, false) show(S.teethP, false) show(S.backP, false)
  show(S.armP, false) show(S.webP, false) show(S.netP, false)
  show(S.tongueP, false) show(S.spikeP, false)
  S.rig, S.arm, S.tongue, S.rigAlpha = nil, nil, nil, nil
  eyesOff()
end

-- the whole look at progress k (0 = person, 1 = monster)
-- the monster is drawn by these jobs, a few per tick (see runJobs)
local MONSTER_JOBS = {
  function() local m = S.mk drawVeins(m.k) hostLook(band(m.k, 0.12, 0.5), smooth(band(m.k, 0.5, 0.8))) end,
  function() local m = S.mk rigPose(S.rig, m.hx, m.hy, S.lastVX or 0, m.s, S.floor) end,
  function() local m = S.mk rigDraw(S.rig, m.settle, 1, 12) end,
  function() local m = S.mk rigDraw(S.rig, m.settle, 13, 20) rigDraw(S.rig, m.settle, 35, 37) end,
  function() local m = S.mk rigPoseArms(S.rig) rigDraw(S.rig, m.settle, 21, 27) end,
  function() local m = S.mk rigDraw(S.rig, m.settle, 28, 34) end,
  function()
    local m = S.mk
    local face = smooth(band(m.k, 0.72, 0.92))
    if face > 0 then drawFace(S.rig, m.s, face, S.alpha) else eyesOff() end
  end,
  function()
    local m = S.mk
    local back = smooth(band(m.k, 0.65, 0.95))
    if back > 0 then drawBack(S.rig, m.s, back, 1, 2) end
  end,
  function()
    local m = S.mk
    local back = smooth(band(m.k, 0.65, 0.95))
    if back > 0 then drawBack(S.rig, m.s, back, 3, 4) end
    rigAlpha(S.alpha)
  end,
}

local function drawMonster(k)
  local hx, hy = pos(S.host)
  local settle = smooth(band(k, 0.35, 0.8))
  local grow = band(k, 0.35, 1)
  if grow <= 0 then
    if S.rig ~= nil then hideMonster() end
    if S.tick % 3 == 0 then
      drawVeins(k)
      hostLook(band(k, 0.12, 0.5), smooth(band(k, 0.5, 0.8)))
    end
    -- glowing white eyes on the host while it is still a person
    if ok(S.head) then
      local x, y = pos(S.head)
      eyesAt(x + S.dir * 0.075, y + 0.02, C.GLOW, C.GLOW * 1.3, 0.03, 0,
             0.55 + sin(S.now * 4) * 0.45)
    end
    return
  end
  if S.rig == nil then
    S.rig = newRig()
    show(S.rigP, true)
    show(S.teethP, true)
    paint(S.teethP, 0.96, 0.96, 0.92, 1)
    S.eyeKey = nil
    show(S.backP, true)
  end
  local s = C.GROW * (0.75 + 0.25 * smooth(band(k, 0.5, 0.95)))
  -- growing in heaving pulses
  s = s * (1 + sin(S.now * 14) * 0.04 * settle * (1 - settle) * 4)
  S.mk = { k = k, s = s, settle = settle, hx = hx, hy = hy }
  runJobs(MONSTER_JOBS)
end
-- ============================ ATTACKS ===============================
-- Each attack is an "act" that runs over several ticks: S.act = { kind, ... }
-- Attacks move the monster's hands (rig.handF / rig.handB), open its mouth
-- (S.mouth) and use the tendril, web and spike pieces.

local function mouthPoint()
  local G = S.rig
  if G then return G.mouthX, G.mouthY end
  local x, y = pos(S.head)
  return x + S.dir * 0.12, y - 0.06
end
local function shoulder()
  local G = S.rig
  if G then return G.shoulderX, G.shoulderY end
  return pos(S.host)
end
local function handsFree()
  if S.rig then S.rig.handF, S.rig.handB = nil, nil end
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
  S.aware[t] = nil
  log("CHOMP! meals: " .. S.fed)
end

-- ---- grab: a tendril shoots from the shoulder, catches the victim and
-- drags it in; both hands seize it, lift it to the mouth, then bite or throw
local function startGrab(t, finish, close)
  if S.webs[t] then S.webs[t] = nil R.freeze(t, false) end
  show(S.webP, false) show(S.netP, false)
  paint(S.armP, BLACK[1], BLACK[2], BLACK[3], S.alpha)
  S.act = { kind = "grab", t = t, start = S.now, pt = S.now, finish = finish,
            phase = close and "lift" or "reach" }
  if not close then show(S.armP, true) end
  log((close and "seizes " or "tendril grab ") .. "(" .. finish .. ")")
end

local function stepGrab(a)
  local t = a.t
  local G = S.rig
  if not alive(t) then show(S.armP, false) handsFree() return true end
  local sx, sy = shoulder()
  local tx, ty = pos(t)
  local mx, my = mouthPoint()
  local age = S.now - a.pt
  local d = S.dir
  if a.phase == "reach" or a.phase == "pull" then
    local tipX, tipY = tx, ty
    if a.phase == "reach" then
      local f = smooth(clamp(age / 0.3, 0, 1))
      tipX, tipY = lerp(sx, tx, f), lerp(sy, ty, f) + sin(f * pi) * 0.4
      if f >= 1 then a.phase, a.pt = "pull", S.now end
      S.mouth = 0.5
    else
      -- reel the victim in
      R.setVelocity(t, clamp((sx + d * 0.6 - tx) * 5, -10, 10), clamp((sy - ty) * 5, -8, 8) + 1)
      if dist(tx, ty, sx, sy) < 1.0 or age > 2.5 then
        a.phase, a.pt = "lift", S.now
        show(S.armP, false)
      end
      S.mouth = 0.7
    end
    if a.phase ~= "lift" then
      local sag = (a.phase == "reach") and 0.35 or 0.08
      curve(S.armP, sx, sy, (sx + tipX) * 0.5, (sy + tipY) * 0.5 + sag, tipX, tipY,
            0.075 * C.GROW, 0.03 * C.GROW, (a.phase == "reach") and 0.06 or 0.02, 0)
      if G then G.handF = { tipX, tipY } end
    end
  elseif a.phase == "lift" then
    -- both hands seize the victim and lift it up in front of the face
    local gx, gy = mx + d * 0.35, my + 0.1
    R.setVelocity(t, clamp((gx - tx) * 7, -10, 10), clamp((gy - ty) * 7, -10, 10) + 1.2)
    if G then G.handF, G.handB = { tx + d * 0.05, ty - 0.05 }, { tx - d * 0.05, ty + 0.05 } end
    S.mouth = 0.9
    if dist(tx, ty, gx, gy) < 0.3 or age > 1.5 then a.phase, a.pt = a.finish, S.now end
  elseif a.phase == "bite" then
    -- the jaws open wide, the tongue lashes out, then CHOMP
    R.setVelocity(t, (mx + d * 0.15 - tx) * 8, (my + 0.12 - ty) * 8 + 1)
    if G then G.handF, G.handB = { tx + d * 0.05, ty - 0.08 }, { tx - d * 0.05, ty - 0.02 } end
    S.mouth = (age < 0.45) and 1.35 or 0.05
    if age > 0.5 then
      bite(t)
      for i = 1, 3 do shake(S.host, 8) end
      handsFree()
      return true
    end
  elseif a.phase == "throw" then
    -- swing back, then hurl it away
    if age < 0.3 then
      R.setVelocity(t, -d * 3, 4)
      if G then G.handF = { sx - d * 0.3, sy + 0.4 } end
    else
      R.setVelocity(t, d * C.THROW, C.THROW * 0.55)
      log("throws someone away")
      handsFree()
      return true
    end
    S.mouth = 0.6
  end
  if S.now - a.start > 6 then show(S.armP, false) handsFree() return true end
  return false
end

-- ---- claw slash: the arm rears back and rakes down; cuts off a limb
local function startSlash(t)
  S.act = { kind = "slash", t = t, start = S.now, cut = false }
  log("claw slash!")
end

local function stepSlash(a)
  local G = S.rig
  local age = S.now - a.start
  local sx, sy = shoulder()
  local d = S.dir
  local f = clamp(age / 0.5, 0, 1)
  -- wind up behind and above, then rake down through the victim
  local ang = (f < 0.35) and lerp(60, 150, f / 0.35) or lerp(150, -60, smooth((f - 0.35) / 0.65))
  local r = 0.6 * C.GROW
  local ax, ay = sx + d * cos(ang / DEG) * r, sy + sin(ang / DEG) * r
  if G then G.handF = { ax, ay } end
  S.mouth = 0.6
  if not a.cut and f > 0.6 and alive(a.t) then
    a.cut = true
    local tx, ty = pos(a.t)
    if dist(sx, sy, tx, ty) < C.SLASH + 0.5 then
      local limbs = limbsOf(a.t)
      local pick = {}
      for i = 1, #limbs do if has(short(lname(limbs[i])), CUTTABLE) then pick[#pick + 1] = limbs[i] end end
      if #pick > 0 then
        R.delete(pick[random(1, #pick)])
        log("cut off a limb")
      end
      R.setVelocity(a.t, d * 6, 3)
    end
  end
  if f >= 1 then handsFree() return true end
  return false
end

-- ---- web: a white strand shoots from the mouth; a net pins the victim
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
  local mx, my = shoulder()
  local age = S.now - a.start
  local n = #S.webP
  local G = S.rig
  if age < 0.3 then
    -- the hand points, the strand flies
    if G then G.handF = { mx + S.dir * 0.5, my } end
    local f = age / 0.3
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
    handsFree()
  end
  if a.hit then
    for i = 1, #S.netP do
      local ang = i * (180 / #S.netP) + 10
      place(S.netP[i], tx + sin(i * 2.1) * 0.05, ty + cos(i * 1.7) * 0.07, 0.4, 0.014, ang)
    end
  end
  -- the web act ends once it has hit (the net stays while the victim is pinned)
  if a.hit and age > 0.6 then return true end
  return false
end

local function updateWebs()
  for id, untill in pairs(S.webs) do
    if S.now >= untill or not ok(id) then
      if ok(id) then R.freeze(id, false) end
      S.webs[id] = nil
    end
  end
  if next(S.webs) == nil then show(S.netP, false) end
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
  local G = S.rig
  local hx, hy = pos(S.host)
  if G then hx, hy = G.chestX, G.chestY - 0.2 end
  local out = (age < 0.12) and (age / 0.12) or ((age < 0.45) and 1 or max(0, 1 - (age - 0.45) / 0.3))
  local n = #S.spikeP
  for i = 1, n do
    local ang = (i / n) * 360 + 15
    local len = C.SPIKE_RANGE * 0.55 * out
    bar(S.spikeP[i], hx, hy, hx + cos(ang / DEG) * len, hy + sin(ang / DEG) * len, 0.07 * (1 - out * 0.4))
  end
  S.mouth = 0.8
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

-- ---- roar: arms spread, jaws wide, tongue out; people nearby stumble back
local function startRoar()
  S.act = { kind = "roar", start = S.now, pushed = false }
  S.lastRoar = S.now
  log("ROAAAR!")
end

local function stepRoar(a)
  local age = S.now - a.start
  local G = S.rig
  S.mouth = (age < 1.2) and 1.4 or 0.2
  if G then
    local sx, sy = shoulder()
    G.handF = { sx + S.dir * 0.45 * C.GROW, sy + 0.25 }
    G.handB = { sx - S.dir * 0.35 * C.GROW, sy + 0.3 }
  end
  S.crouch = 0.15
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
  end
  if age > 1.4 then handsFree() S.crouch = 0 return true end
  return false
end

local function stepAct()
  local a = S.act
  if a == nil then
    S.mouth = lerp(S.mouth or 0, 0.12 + abs(sin(S.now * 1.7)) * 0.12, min(1, S.dt * 5))
    return
  end
  local done
  if a.kind == "grab" then done = stepGrab(a)
  elseif a.kind == "web" then done = stepWeb(a)
  elseif a.kind == "slash" then done = stepSlash(a)
  elseif a.kind == "spikes" then done = stepSpikes(a)
  elseif a.kind == "roar" then done = stepRoar(a)
  else done = true end
  if done then S.act = nil end
end
-- ============================ THE MIND ==============================
local function ground()            -- the floor under the core
  local x, y = pos(S.core)
  return x, y - 0.5 * (S.coreH or C.CORE * S.base)
end

-- the jelly is drawn by these jobs, a few per tick (see runJobs). The
-- states fill in S.jv (shape), S.je (eyes) and S.ja (arms) first.
local JELLY_JOBS = {
  function()
    local v = S.jv
    jellyStep(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], 1, 5)
  end,
  function()
    local v = S.jv
    jellyStep(v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], 6, 99)
  end,
  function() S.jmx, S.jmy, S.jtop = jellyDraw(S.jv[9] or 1, 1) end,
  function()
    if S.jmx == nil then return end
    jellyDraw(S.jv[9] or 1, 2)
    local e = S.je
    if e then
      eyesAt(S.jmx + S.dir * e[1], S.jtop + e[2], e[3], e[4], e[5], e[6] * S.dir, e[7])
    else
      eyesOff()
    end
  end,
  function()
    local a = S.ja
    if S.jmx and a then drawJellyArms(S.jmx, a[1], S.jtop, a[2], a[3], a[4], a[5], 1, 2) end
  end,
  function()
    local a = S.ja
    if S.jmx and a then drawJellyArms(S.jmx, a[1], S.jtop, a[2], a[3], a[4], a[5], 3, 4) end
  end,
  function()
    local a = S.ja
    if S.jmx and a then drawJellyArms(S.jmx, a[1], S.jtop, a[2], a[3], a[4], a[5], 5, 6) end
  end,
  function()
    local a = S.ja
    if S.jmx and a then drawJellyArms(S.jmx, a[1], S.jtop, a[2], a[3], a[4], a[5], 7, 8) end
  end,
}

local function allJelly()
  local list = {}
  for i = 1, #S.jelly do list[#list + 1] = S.jelly[i] end
  for i = 1, #S.fill do list[#list + 1] = S.fill[i] end
  return list
end

-- ---------------------------- spawning ------------------------------
local function tickSpawning()
  requestSome()
  local need = totalPieces()
  local waited = S.now - S.started
  if S.assigning or (S.core ~= 0 and #S.pool >= need) or (waited > 6 and #S.pool >= 40) then
    if S.core == 0 then
      S.core = table.remove(S.pool)
      R.setScale(S.core, C.CORE, C.CORE)
      R.setVisible(S.core, false)
    end
    S.assigning = true
    if not assign() then return end           -- one group per tick
    S.assigning = false
    jellyShow(true)
    show(S.jarmP, true)
    paint(S.jarmP, BLACK[1], BLACK[2], BLACK[3], 1)
    S.jellyPts = nil
    log("ready with " .. #S.pool .. " pieces")
    setState("jar")
  elseif waited > 12 and S.jar == 0 then
    log("the jar did not appear: check the JAR name in SETTINGS")
    S.started = S.now
  end
end

-- ---------------------------- the jar -------------------------------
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
    local P = S.jellyPts
    if P then for i = 1, P.n do P.px[i] = P.x[i] - (random() - 0.5) * 0.08 P.py[i] = P.y[i] - random() * 0.06 end end
    setState("free")
    return
  end
  R.setPosition(S.core, S.jx, S.jy)
  local bottom = S.jy - S.jh * 0.45
  local w = S.jw * 0.7
  -- it watches people through the glass, and throws itself at it
  local target = senseEvery(S.jx, S.jy, S.dir, 0, 0.5)
  if target ~= 0 then
    local tx = pos(target)
    S.dir = (tx >= S.jx) and 1 or -1
  elseif S.tick % 120 == 0 then
    S.dir = -S.dir
  end
  if S.slam <= 0 and random() < ((target ~= 0) and 0.02 or 0.006) then
    S.slam, S.slamDir = 1, (target ~= 0) and S.dir or ((random() < 0.5) and -1 or 1)
    if ok(S.jar) then
      local m = massOf(S.jar, 1)
      R.addForce(S.jar, S.slamDir * 4 * m, 2 * m)
    end
  end
  S.slam = max(0, S.slam - S.dt * 2.5)
  local cx = S.jx + S.slam * S.slamDir * w * 0.25
  local reach = max(0, sin(S.now * 1.1)) * 0.6
  local walls = { S.jx - S.jw * 0.42, S.jx + S.jw * 0.42, S.jy + S.jh * 0.3 }
  S.jv = { cx, bottom, w * (1 + S.slam * 0.3), S.jh * 0.28 * (1 - S.slam * 0.3), reach, walls, 0.3, 0, 1 }
  -- the eyes peek over the top of the jelly
  S.je = nil                 -- the symbiote itself has no eyes
  S.ja = { bottom, "jar", nil, nil, 0.35 }
  runJobs(JELLY_JOBS)
end

-- ---------------------------- outside -------------------------------
-- something touched the jelly. If it is (part of) a person, it gets in
-- right away - no need to know their name or to climb all the way up.
local touchedNames = {}
onTouch = function(other)
  local id = other
  if type(id) == "table" then id = id._id end
  if type(id) ~= "number" or id <= 0 or S.mine[id] or not ok(id) then return end
  S.lastTouched, S.lastTouchT = id, S.now
  local k = kindOf(id)
  local s = short(lname(id))
  if not touchedNames[s] and #S.people == 0 then
    touchedNames[s] = true
    log("touched: " .. tostring(R.getName(id)) .. " (" .. k .. ")")
  end
  if k == "x" or k == "n" or k == "e" or k == "q" then return end
  -- while getting in, every limb it touches becomes part of its body
  if (S.state == "entering" or S.state == "bonded") and ok(S.host) then
    local hx, hy = pos(S.host)
    local x, y = pos(id)
    if dist(x, y, hx, hy) < 1.5 then
      addPart(id)
      if k == "p" and short(lname(S.host)) ~= "middlebody" then S.host = id end
    end
    return
  end
  if S.state ~= "free" then return end
  -- a limb or head: use the middle of that body if we know it
  local target = S.anchor[id] or id
  if k == "l" or k == "h" then
    local x, y = pos(id)
    for i = 1, #S.people do
      local px, py = pos(S.people[i])
      if dist(x, y, px, py) < 1.2 then target = S.people[i] break end
    end
  end
  if not alive(target) or target == S.avoid and inState() < 3 then return end
  -- only a note here: changing the physics inside a collision event can
  -- lock the game up, so the next tick does the getting in
  S.touchWant = target
end

local function burning()
  if near(S.fires, S.gx, S.gy + 0.1, 0.9) then return true end
  return ok(S.core) and yes(R.isOnFire(S.core))
end

local function tickFree()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  if S.touchWant then
    local t = S.touchWant
    S.touchWant = nil
    if alive(t) then
      log("touched a person: " .. tostring(R.getName(t)) .. " - going in")
      S.injX, S.injY = S.jmx or S.gx, S.gy
      bond(t)
      setState("entering")
      return
    end
  end
  -- pressing against something it doesn't know for over a second: it
  -- takes it for a body, learns its name, reaches into it and gets in
  local cand = 0
  if S.lastTouched and S.now - S.lastTouchT < 0.6 and ok(S.lastTouched) then cand = S.lastTouched end
  if cand == 0 then
    local best = 0.75
    for i = 1, #S.nearX do
      local id = S.nearX[i]
      if ok(id) then
        local x, y = pos(id)
        local dd = abs(x - S.gx) + abs(y - S.gy - 0.3) * 0.5
        if dd < best then cand, best = id, dd end
      end
    end
  end
  if cand ~= 0 and S.mine[cand] then cand = 0 end
  if cand ~= 0 then
    local nm = lname(cand)
    local x1, y1, x2, y2 = R.getFullBounds(cand)
    local wide = type(x1) == "number" and type(x2) == "number" and (x2 - x1) > 2.5
    if wide or has(nm, NOTPERSON) or has(nm, NOTAP) or has(nm, { "glass", "shard", "ground", "floor", "wall" }) then
      cand = 0
    end
  end
  if cand ~= 0 then
    if S.contactId == cand then S.contactT = S.contactT + S.dt else S.contactId, S.contactT = cand, 0 end
  else
    S.contactId, S.contactT = nil, 0
  end
  if S.contactT > 0.8 then
    local t = S.anchor[cand] or cand
    local s = short(lname(cand))
    if s ~= "" and kindOf(cand) == "x" then
      S.learned[s] = true
      for id, kk in pairs(S.cache) do if kk == "x" or kk == "q" then S.cache[id] = nil end end
      log("pressing against '" .. s .. "' - takes it for a body (learned the name)")
    end
    S.contactId, S.contactT = nil, 0
    S.injX, S.injY = S.jmx or S.gx, S.gy
    bond(t)
    setState("entering")
    return
  end
  local tap = tapped()
  -- looks around for a body
  local skip = (inState() < 8) and S.avoid or 0
  local target, td = senseEvery(S.gx, S.gy + 0.2, S.dir, skip, 1.2)
  if tap ~= 0 then target = tap end
  local vx, vy = vel(S.core)
  local push, mode, ax, ay = 0, "idle", nil, nil
  local fx, fy, fd = nearestOf(S.fires, S.gx, S.gy)
  local goX = nil
  -- fire nearby: its arms tremble, it slows down and slowly melts;
  -- away from fire it pulls itself back together
  local heat = (fd < C.FIRE_NEAR) and (1 - fd / C.FIRE_NEAR) or 0
  S.armShake = heat
  if heat > 0 then
    S.melt = max(0.25, S.melt - S.dt / C.MELT_NEAR * (0.5 + heat))
  elseif S.melt < 1 then
    S.melt = min(1, S.melt + S.dt / C.REGROW)
  end
  if fd < C.FIRE_NEAR then
    -- it backs away from the fire, slowly
    S.dir = (S.gx >= fx) and 1 or -1
    goX = S.gx + S.dir * 2
  elseif target ~= 0 and attention(target) >= C.AGGRO_CHASE then
    local tx, ty = pos(target)
    S.dir = (tx >= S.gx) and 1 or -1
    local dx = abs(tx - S.gx)
    goX = tx
    if S.chaseId ~= target then S.chaseId, S.chaseT = target, 0 end
    S.chaseT = S.chaseT + S.dt
    if S.chaseT > 8 and dx < 5 then
      -- something keeps it from getting there (it is pushing, or stuck):
      -- after 8 seconds it leaps in anyway
      S.chaseT = 0
      log("can't reach " .. tostring(R.getName(target)) .. " - leaps in")
      S.injX, S.injY = S.jmx or S.gx, S.gy
      bond(target)
      setState("entering")
      return
    end
    -- close: it stretches its arms into the body (and keeps following if
    -- they walk). No need to touch with the jelly itself.
    local reachZone = S.reachT and S.reachT > 0 and (C.REACH + 1.0) or C.REACH
    if dx < reachZone and abs(ty - S.gy) < 2.2 then
      if dx < C.REACH * 0.6 then goX = nil end         -- close enough: stay put
      mode, ax, ay = "reach", tx, ty
      S.reachT = (S.reachT or 0) + S.dt
      S.reachF = smooth(clamp(S.reachT / C.ARM_TIME, 0, 1))
      if S.reachF >= 1 and S.shot == nil then
        -- the arm is at the body: it shoots the module (a real syringe) in
        S.shot = { t = S.now, target = target }
        S.modHit = nil
        if ok(S.module) then
          local sx, sy = S.jmx or S.gx, S.gy + 0.3
          local ang = atan2(ty - sy, tx - sx)
          R.setPosition(S.module, tx - cos(ang) * 0.6, ty - sin(ang) * 0.6)
          R.setAngle(S.module, ang * DEG - 90)
          R.setVisible(S.module, true)
          R.freeze(S.module, false)
          R.setCollisionEnabled(S.module, true)
          R.setGravityScale(S.module, 0.2)
          R.setVelocity(S.module, cos(ang) * C.MODULE_SPEED, sin(ang) * C.MODULE_SPEED)
        end
      end
      if S.shot then
        local hit = S.modHit
        local waited = S.now - S.shot.t
        if hit or waited > C.MODULE_WAIT then
          local into = S.shot.target
          if hit and ok(hit) and kindOf(hit) ~= "x" then into = S.anchor[hit] or hit end
          if hit then log("the module went into " .. tostring(R.getName(hit))) end
          S.shot, S.reachT, S.reachF = nil, 0, nil
          if ok(S.module) then R.setVisible(S.module, false) end   -- stays in, hidden
          log("its arm is in " .. tostring(R.getName(into)) .. " - flowing in")
          S.injX, S.injY = S.jmx or S.gx, S.gy
          bond(into)
          setState("entering")
          return
        end
      end
    else
      S.reachT, S.reachF = 0, nil
      if dx < 2.5 then mode, ax, ay = "reach", tx, ty end
    end

    if goX ~= nil and dx < C.POUNCE + 1 and dx > C.REACH and abs(vy) < 0.5 and S.now - S.lastLeap > 1.5 then
      S.lastLeap = S.now
      R.setVelocity(S.core, S.dir * 3.5, 4.5)
      log("pounces!")
      goX = nil
    end
  elseif target ~= 0 and S.aware[target] and S.aware[target].a > 0.05 then
    -- noticed something but not sure: creeps towards where it was seen
    goX = S.aware[target].x
  else
    -- nobody in sight: it explores, crawling one way and then the other,
    -- until it sees someone or bumps into them (the touch sensor)
    S.look = S.look + S.dt
    S.explore = S.explore or 5
    if S.look > S.explore then
      S.look = 0
      S.dir = -S.dir
      S.explore = S.explore + 3              -- goes a little further each time
      if S.explore > 20 then S.explore = 5 end
    end
    goX = S.gx + S.dir * 2
  end
  if goX ~= nil then
    local phase = sin(S.now * 5)
    push = max(0, phase)
    if mode == "idle" then mode = "crawl" end
    local want = sign(goX - S.gx) * C.CRAWL_SPEED * (0.35 + max(0, -phase) * 1.3) * (1 - heat * 0.6)
    if abs(goX - S.gx) < 0.2 then want = 0 end
    R.setVelocity(S.core, want, vy)
    -- stuck against something: hop over it
    if abs(want) > 0.2 and abs(vx) < 0.1 and S.contactId == nil then
      S.stuck = (S.stuck or 0) + S.dt
      if S.stuck > 0.8 then S.stuck = 0 R.setVelocity(S.core, S.dir * 2.5, 5) end
    else
      S.stuck = 0
    end
  else
    R.setVelocity(S.core, 0, vy)
  end
  local m = S.melt
  S.jv = { S.gx, S.gy, C.JELLY_W * (1 + push * 0.3) * (1 + (1 - m) * 0.6), C.JELLY_H * (1 - push * 0.25) * m,
           (mode == "reach") and 0.6 or 0.2, nil, 0.3, 0.03 * heat, 1 }
  S.je = nil                 -- the symbiote itself has no eyes
  S.ja = { S.gy, mode, ax, ay, 0.5 + 0.5 * m }
  runJobs(JELLY_JOBS)
end

-- getting in: both arms stay in the body while the jelly flows along them
-- into the chest; then the arms thin out and vanish. After that the
-- symbiote is an invisible "module" carried inside the body.
local function tickEntering()
  if not alive(S.host) then
    S.host = 0 S.jellyPts = nil coreFree(true) S.reachF = nil setState("free") return
  end
  local k = clamp(inState() / C.ENTER_TIME, 0, 1)
  if k >= 1 then
    jellyShow(false)
    show(S.jarmP, false)
    S.hunger = max(S.hunger, 0.35)
    S.reachF = nil
    setState("bonded")
    return
  end
  prepare()
  local hx, hy = pos(S.host)
  local sx, sy = S.injX or S.gx, (S.injY or S.gy) + 0.1
  -- the jelly pieces travel along the arm's path into the chest, one after another
  local list = allJelly()
  local n = #list
  local every = (C.QUALITY >= 3) and 2 or 3
  for i = 1, n do
    if (i + S.tick) % every == 0 then
      local t = smooth(clamp(k * 1.5 - (i / n) * 0.5, 0, 1))
      local x = lerp(sx + ((i / n) - 0.5) * C.JELLY_W * (1 - t), hx, t)
      local y = lerp(sy, hy, t) + sin(t * pi) * 0.35
      local s = C.JELLY_H * (1 - t * 0.8)
      place(list[i], x, y, s * 1.1, s, S.now * 50 + i * 30)
      R.setVisible(list[i], t < 0.97)
    end
  end
  -- the two arms stay in the body and get thinner as the jelly passes through
  -- two arms are drawn each tick, taking turns
  S.reachF = 1
  local a0 = (S.tick % 4) * 2 + 1
  drawJellyArms(sx, S.gy, S.gy + C.JELLY_H * (1 - k), "reach", hx, hy, max(0.2, 1 - k), a0, a0 + 1)
  eyesOff()
  if random() < 0.15 then shake(S.parts[random(1, #S.parts)].id, 6) end
end

-- black oozes out of the chest and drops beside the body
local function tickLeaving()
  local k = clamp(inState() / C.LEAVE_TIME, 0, 1)
  local hx, hy = S.gx, S.gy + 0.8
  if ok(S.host) then hx, hy = pos(S.host) end
  local tx, ty = hx + S.dir * 0.55, hy - S.footOff
  local list = allJelly()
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
    show(S.jarmP, true)
    paint(S.jarmP, BLACK[1], BLACK[2], BLACK[3], 1)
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
  S.webs, S.act, S.mouth, S.crouch = {}, nil, 0, 0
  S.avoid = S.host
  S.fireT, S.noiseT, S.voltT, S.roared, S.alpha = 0, 0, 0, false, 1
  S.skinKey = nil
  S.leaveTo = stunned and "stunned" or "free"
  setState("leaving")
end

local function tickStunned()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  S.jv = { S.gx, S.gy, C.JELLY_W * 1.3, C.JELLY_H * 0.45, 0, nil, 0.3, 0.02, 1 }
  S.je = nil
  S.ja = { S.gy, "idle", nil, nil, 0.4 }
  runJobs(JELLY_JOBS)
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
    if S.melt >= 1 then log("pulled itself back together") S.armShake = 0 setState("free") return end
  end
  S.armShake = fire and 1 or 0.5
  S.jv = { S.gx, S.gy, C.JELLY_W * (2.2 - S.melt * 1.2), C.JELLY_H * S.melt, 0, nil, 0.3, 0.05 * S.melt, max(0.15, S.melt) }
  S.je = nil
  S.ja = { S.gy, "idle", nil, nil, 0.2 + 0.6 * S.melt }
  runJobs(JELLY_JOBS)
  if S.melt <= 0.03 then
    later(S.pool, "d")
    R.delete(S.core)
    log("melted away for good")
    setState("dead")
  end
end

-- ---------------------------- inside --------------------------------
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
    if S.rig then
      -- the monster clutches its head
      local G = S.rig
      G.handF, G.handB = { G.headX + S.dir * 0.12, G.headY }, { G.headX - S.dir * 0.12, G.headY }
    elseif ok(S.head) then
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
    for _ = 1, 3 do shake(S.parts[random(1, #S.parts)].id, 25) end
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
      awareOf(who).a = 1
      log("someone hurt its host - it will remember")
    end
    S.anger = min(1, S.anger + 0.4)
  end
  S.hpLast = hp
end

local function tickBonded(hx, hy)
  if not prepare() then return end
  -- glowing white eyes at the front of the host's face
  if ok(S.head) then
    local x, y = pos(S.head)
    eyesAt(x + S.dir * 0.075, y + 0.02, C.GLOW, C.GLOW * 1.3, 0.03, 0, 0.55 + sin(S.now * 4) * 0.45)
  end
  S.hunger = min(1, S.hunger + C.HUNGER_RATE * S.dt)
  S.anger = max(0, S.anger - S.dt * 0.02)
  local tap = tapped()
  -- it watches from inside
  local eyeX, eyeY = hx, hy + 0.4
  if ok(S.head) then eyeX, eyeY = pos(S.head) end
  local target = senseEvery(eyeX, eyeY, S.dir, S.host, 1)
  if tap ~= 0 then target = tap end
  if target ~= 0 then
    local tx = pos(target)
    S.dir = sign(tx - hx)
  elseif S.tick % 90 == 0 then
    S.dir = -S.dir                               -- looks around
  end
  -- it steers its host: towards prey when hungry, away from danger
  if FEATURE.steer then
    local m = massOf(S.host, 5)
    local fx, fy, fd = nearestOf(S.fires, hx, hy)
    if fd < C.FIRE * 1.5 then
      R.addForce(S.host, sign(hx - fx) * C.STALK_PUSH * m, 0)
    elseif target ~= 0 and S.hunger > 0.3 and attention(target) > C.AGGRO_CHASE then
      local px = pos(target)
      if abs(px - hx) > 1.2 then R.addForce(S.host, sign(px - hx) * C.STALK_PUSH * m * S.hunger, 0) end
    end
  end
  if S.tick % 3 ~= 0 then return end
  -- its own decision to transform
  local att = (target ~= 0) and attention(target) or 0
  local want = yes(inNum("transform", 0)) or tap ~= 0
  if not want and target ~= 0 and inState() > 3 and S.fear < 0.3 then
    local grudge = S.grudge[target] ~= nil
    want = grudge or S.anger > 0.5 or (att >= C.AGGRO_CHANGE and S.hunger > 0.3 and random() < 0.15)
  end
  if want then
    S.prey = target
    S.roared = false
    S.floor = hy - S.footOff
    S.mouth = 0
    log(string.format("decides to transform (attention %.2f hunger %.2f anger %.2f)", att, S.hunger, S.anger))
    setState("transforming")
    return
  end
  if healthOf(S.host) < S.hp0 * 0.3 then leave(false, "its host is dying") return end
  if S.now - S.lastSwitch > 10 then
    S.lastSwitch = S.now
    if target ~= 0 and random() < C.SWITCH then leave(false, "it wants a new body") end
  end
end

local function hipHeight(k)
  -- from the host's own hip height up to the monster's
  return lerp(S.footOff, 0.68 * C.GROW, k)
end

local function tickTransforming(hx, hy)
  local k = clamp(inState() / C.MORPH, 0, 1)
  S.k = k
  if k < 0.05 and ok(S.core) then
    -- the core drops to the floor to feel the ground
    R.setPosition(S.core, hx, hy - S.footOff + 0.1)
    coreFree(true)
  end
  trackFloor(hx)
  if random() < 0.25 + k * 0.35 then shake(S.parts[random(1, #S.parts)].id, 10 + k * 14) end
  if k > 0.5 then drive(hx, 0.4, hipHeight(band(k, 0.5, 0.9))) end
  S.mouth = (k > 0.9) and band(k, 0.9, 1) * 1.4 or 0
  if k > 0.9 and not S.roared then
    S.roared = true
    log("ROAAAR!")
    for i = 1, 4 do shake(S.host, 20) end
  end
  drawMonster(k)
  if k >= 1 then
    S.noPrey, S.calmFor, S.alpha = 0, 0, 1
    S.nextThink = 0
    setState("monster")
  end
end

-- the monster's mind: what it sees, who it hunts, how it attacks
local function think(hx, hy, dt)
  local eyeX, eyeY = hx, hy + 0.8
  if S.rig then eyeX, eyeY = S.rig.headX, S.rig.headY end
  local target = perceive(eyeX, eyeY, S.dir, dt, S.host, 1.3)
  local tap = tapped()
  if tap ~= 0 then target = tap end
  if target ~= 0 and target ~= S.prey and attention(target) > 0.5 and FEATURE.roar
     and S.act == nil and S.now - S.lastRoar > 6 then
    S.prey = target
    startRoar()                       -- roars at new prey it spots
    return
  end
  S.prey = target
  if S.prey == 0 then S.alphaTarget = 1 return end
  local A = S.aware[S.prey]
  local px, py = pos(S.prey)
  local d = dist(hx, hy, px, py)
  local hungry = S.hunger > 0.25
  local angry = S.anger > 0.4 or S.grudge[S.prey] ~= nil
  -- stalking: it fades nearly invisible while it creeps up from afar
  S.alphaTarget = (FEATURE.stealth and d > 5 and not angry and A and A.seen) and C.STEALTH or 1
  if S.act ~= nil or S.now - S.lastAttack < C.COOLDOWN then return end
  if S.calmFor > 3 then return end
  if not (A and A.seen) then return end          -- it only attacks what it can see
  local crowd = countNear(hx, hy, C.SPIKE_RANGE, S.host)
  local roll = random()
  local pick
  if FEATURE.spikes and crowd >= 2 and roll < 0.45 then pick = "spikes"
  elseif FEATURE.grab and d < 1.3 and (hungry or roll < 0.4) then pick = hungry and "seize" or "throw"
  elseif FEATURE.slash and d < C.SLASH and roll < 0.75 then pick = "slash"
  elseif FEATURE.grab and d < C.GRAB and roll < 0.5 then pick = "grab"
  elseif FEATURE.web and d > 3 and d < C.WEB and S.webs[S.prey] == nil and roll < 0.45 then pick = "web"
  elseif FEATURE.leap and d > 2 and d < 6 and S.now - S.lastLeap > 3 and roll < 0.4 then pick = "leap"
  end
  if pick == nil then return end
  S.lastAttack = S.now
  S.alphaTarget = 1                   -- it shows itself when it strikes
  if pick == "spikes" then startSpikes()
  elseif pick == "seize" then startGrab(S.prey, "bite", true)
  elseif pick == "throw" then startGrab(S.prey, "throw", true)
  elseif pick == "grab" then startGrab(S.prey, hungry and "bite" or "throw", false)
  elseif pick == "slash" then startSlash(S.prey)
  elseif pick == "web" then startWeb(S.prey)
  elseif pick == "leap" then
    S.lastLeap = S.now
    S.airUntil = S.now + 0.8
    R.setVelocity(S.host, sign(px - hx) * C.LEAP * 0.7, C.LEAP)
    log("leaps!")
  end
end

local function tickMonster(hx, hy)
  if S.now >= (S.nextThink or 0) then
    local dt = 0.25
    S.nextThink = S.now + dt
    think(hx, hy, dt)
  end
  trackFloor(hx)
  local hip = hipHeight(1)
  -- where to go: the prey, or where it was last seen, or look around
  local A = (S.prey ~= 0) and S.aware[S.prey] or nil
  local busy = S.act ~= nil and (S.act.kind == "roar" or (S.act.kind == "grab" and S.act.phase ~= "reach"))
  if S.now > (S.airUntil or 0) then
    if A and not busy then
      local tx = A.seen and pos(S.prey) or A.x
      S.dir = (abs(tx - hx) > 0.2) and sign(tx - hx) or S.dir
      local speed = (S.anger > 0.4 or S.hunger > 0.5) and C.RUN or C.WALK
      if S.fireT > 0 then speed = speed * 0.35 end
      local stop = A.seen and 0.75 or 0.1
      drive(tx - S.dir * stop, speed, hip)
      if not A.seen and abs(tx - hx) < 0.4 then
        -- it reached the last place it saw them: look around
        A.a = A.a * 0.5
        S.dir = -S.dir
      end
    else
      if not busy and S.tick % 75 == 0 then S.dir = -S.dir end
      drive(hx, 0.6, hip)
    end
  end
  S.alpha = lerp(S.alpha, S.alphaTarget or 1, min(1, S.dt * 2))
  stepAct()
  drawMonster(1)
  if S.prey == 0 then S.noPrey = S.noPrey + S.dt else S.noPrey = 0 end
  if S.hunger < 0.1 and S.anger < 0.2 then S.calmFor = S.calmFor + S.dt else S.calmFor = 0 end
  S.hunger = min(1, S.hunger + C.HUNGER_RATE * 0.5 * S.dt)
  S.anger = max(0, S.anger - S.dt * 0.03)
  local calm = S.calmFor > 5 or S.noPrey > 8 or inState() > C.MONSTER_MAX
  if calm and S.act == nil and not yes(inNum("transform", 0)) then
    show(S.armP, false) show(S.webP, false) show(S.netP, false) show(S.spikeP, false)
    handsFree()
    S.alpha = 1
    setState("calming")
  end
end

local function tickCalming(hx, hy)
  local k = 1 - clamp(inState() / C.CALM, 0, 1)
  trackFloor(hx)
  if k > 0.5 then drive(hx, 0.4, hipHeight(band(k, 0.5, 0.9))) end
  S.mouth = 0
  drawMonster(k)
  if k <= 0 then
    restore()
    hideMonster()
    coreFree(false)
    setState("bonded")
  end
end

local function tickHost()
  if not alive(S.host) then leave(false, "its host died") return end
  local hx, hy = pos(S.host)
  if S.state == "bonded" then R.setPosition(S.core, hx, hy) end   -- the core rides along, hidden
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
local heartbeat
local function tick()
  if S.pendingErr then
    local err = S.pendingErr
    S.pendingErr = nil
    S.errors = S.errors + 1
    local msg = string.lower(tostring(err))
    if string.find(msg, "instruction", 1, true) or string.find(msg, "limit", 1, true)
       or string.find(msg, "timeout", 1, true) or string.find(msg, "time out", 1, true)
       or string.find(msg, "too long", 1, true) then
      lowerQuality(err)
    elseif S.now - S.lastErr > 2 then
      S.lastErr = S.now
      log("ERROR: " .. tostring(err))
    end
    return
  end
  S.now = readTime()
  S.dt = clamp(S.now - S.last, 0, 0.2)
  S.last = S.now
  S.tick = S.tick + 1
  if S.state == "dead" then return end
  scanStep()
  if S.tick % 3 == 0 then updateWebs() end
  local st = S.state
  -- watchdog: if getting in or out ever takes far too long, finish it
  if st == "entering" and inState() > C.ENTER_TIME + 2 then
    jellyShow(false) show(S.jarmP, false) setState("bonded") return
  elseif st == "leaving" and inState() > C.LEAVE_TIME + 2 then
    if ok(S.core) then coreFree(true) end
    S.host, S.parts, S.known, S.ready, S.act = 0, {}, {}, false, nil
    S.jellyPts = nil
    setState(S.leaveTo or "free") return
  end
  if st == "spawning" then tickSpawning()
  elseif st == "jar" then tickJar()
  elseif st == "free" then tickFree()
  elseif st == "entering" then tickEntering()
  elseif st == "leaving" then tickLeaving()
  elseif st == "stunned" then tickStunned()
  elseif st == "melting" then tickMelting()
  else tickHost()
  end
  flush(FLUSH)
  flushOps(OPS_PER_TICK)
  if S.now - S.lastBeat > C.HEARTBEAT then
    S.lastBeat = S.now
    heartbeat()
  end
end

heartbeat = function()
  local cx, cy = 0, 0
  if ok(S.core) then cx, cy = pos(S.core) end
  local tgt = "nobody"
  if S.prey ~= 0 and ok(S.prey) then tgt = tostring(R.getName(S.prey)) .. string.format(" %.2f", attention(S.prey)) end
  log(string.format("state=%s people=%d hunger=%.2f anger=%.2f target=%s at %.1f,%.1f",
    S.state, #S.people, S.hunger, S.anger, tgt, cx, cy))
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
  log("a jar with something black inside... (tap a person to point at them)")
  log("direct API: " .. tostring(RAW ~= nil) ..
      "  missing: " .. ((#MISSING > 0) and table.concat(MISSING, ",") or "none") ..
      "  touch: " .. tostring(input ~= nil and input.pointerRaycast ~= nil))
end

function OnSpawned(requestId, entities, reason)
  local fine, err = pcall(onSpawned, requestId, entities, reason)
  if not fine then log("ERROR in spawn: " .. tostring(err)) end
end

function OnActivated() end
function SYM_STATE() return S.state end

-- OnTick itself does almost nothing: if a tick fails, the error is only
-- remembered and dealt with at the start of the next tick (fresh budget)
function OnTick()
  local fine, err = pcall(tick)
  if not fine then S.pendingErr = err end
end

local function cleanup()
  restore()
  for id in pairs(S.webs) do if ok(id) then R.freeze(id, false) end end
  S.webs = {}
end
function OnDeactivated() pcall(cleanup) end
function OnDestroy() pcall(cleanup) end
-- ======================== END OF SYMBIOTE ========================

end
BLACK_SYMBIOTE()
