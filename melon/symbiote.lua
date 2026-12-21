-- =====================================================================
--                        BLACK SYMBIOTE  v5
--               Melon Playground  /  Melon Sandbox  Lua Chip
-- =====================================================================
--  HOW TO USE
--   1. Paste ALL of this at the END of the chip's code (below the
--      example) and press the save button.
--   2. In the chip's SETTINGS raise the instruction limit (20000+).
--   3. Put a few people near the camera and activate the chip.
--
--  WHAT IT DOES
--   JAR        A black mass with two white eyes lives in a glass jar.
--              It sloshes around, reaches up, slams against the glass
--              and rattles the jar.
--   FREE       When the jar breaks it drops to the ground and crawls
--              like a slug (stretch, pull) towards the nearest person.
--   ENTERING   It climbs up the leg, squeezes into the chest and
--              disappears. The person's eyes start to glow white.
--   BONDED     It hides inside and gets hungry over time. It thinks
--              for itself: when hungry and it sees prey, it transforms.
--   TRANSFORM  Layer by layer: black veins crawl out of the chest,
--              the skin darkens from the chest outward, black mass
--              erupts and swirls, then settles on every limb as muscle,
--              the body grows 1.5x in heaving pulses, the face forms
--              (big white eyes that never change, white fangs) and
--              tendrils sprout from the back. It ends with a roar.
--   MONSTER    Chases people, leaps, shoots webs that pin them down,
--              stretches a tendril arm, lifts its victim up to its
--              mouth and bites the head off. When fed, it calms down.
--   FIRE       The host slows and shakes, then the symbiote is forced
--              out. Burning outside, it melts away for good.
--   NOISE      Loud things nearby: the host covers its ears; after a
--              while the symbiote is forced out.
--   STUNNED    Outside it lies flat and shivers, then hunts for a new
--              body. Rarely it changes body on its own, and it leaves
--              a host that is badly hurt.
--
--  The console tells you what it is doing every few seconds and names
--  anything that goes wrong. If it misbehaves, send a screenshot of it.
-- =====================================================================

-- ============================ SETTINGS ===============================
local C = {
  -- objects
  JAR = "glass_jar",
  PIECE = "plastic_plate",      -- resizable plate (0.4 wide), tinted black
  PIECE_BACKUP = "tennis_ball", -- used if the plate can't be spawned
  PIECE_BASE = 0.4,             -- size of the piece object at scale 1
  -- how many pieces each part uses
  MASS = 18,                    -- the black mass (also covers the limbs)
  TENDRIL = 12,                 -- tendril arm
  WEBN = 8,                     -- web strand and net
  TEETH = 6,
  VEINS = 8,
  -- the mass
  LEN = 0.6,                    -- length on the ground
  TALL = 0.24,                  -- height
  CORE = 0.25,                  -- scale of the hidden physical core
  CRAWL_SPEED = 1.8,            -- units per second
  -- finding a host
  SEEK = 40,
  BOND = 0.45,                  -- distance at which it starts climbing in
  ENTER_TIME = 1.8,
  LEAVE_TIME = 1.0,
  -- hunger and mood
  HUNGER_RATE = 0.025,          -- per second while hiding
  HUNGER_EAT = 0.45,            -- hunger removed by one meal
  AGGRO = 14,                   -- sees prey this far
  -- transformation
  MORPH = 6,                    -- seconds, layer by layer
  CALM = 3,                     -- seconds to turn back
  GROW = 1.5,
  MONSTER_MAX = 30,             -- longest time as a monster
  -- attacks
  CHASE = 28,
  LEAP = 9,                     -- leap strength
  EAT = 1.0,                    -- bite distance from the mouth
  GRAB = 9,                     -- tendril reach
  WEB = 12,
  WEB_HOLD = 3,
  COOLDOWN = 2.2,
  -- weaknesses
  FIRE = 4,
  FIRE_OUT = 3,
  MELT = 3,
  NOISE = 8,
  NOISE_OUT = 6,
  STUN = 6,
  SWITCH = 0.02,                -- chance every 10 s to change body
  -- eyes
  EYE_W = 0.11, EYE_H = 0.17,   -- big monster eyes (world units)
  GLOW = 0.04,                  -- small glowing eyes in a hidden host
  -- speed of the chip's work
  SCAN_STEP = 10,               -- objects checked per tick
  HEARTBEAT = 4,                -- seconds between status lines
}

-- Melon people are made of 14 parts with these names (lower case, no spaces)
-- p = middle of the body (one per person), h = head, l = other limb
local LIVING = { middlebody = "p", head = "h", upperbody = "l", lowerbody = "l",
  legf = "l", lowerlegf = "l", footf = "l", legb = "l", lowerlegb = "l", footb = "l",
  armf = "l", handf = "l", armb = "l", handb = "l" }
local PERSON = { "melon", "pumpkin", "corn", "apple", "tomato", "robot",
                 "cactus", "coral", "dragon", "human", "living", "person" }
local NOTPERSON = { "neon", "seed", "slice", "jar", "plate", "juice", "flag",
                    "tree", "cooler", "light", "watermelon", "ball" }
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "firework",
                "minigun", "synthesizer", "guitar", "piano" }

-- ============================ ENGINE ================================
-- The game's entity functions, called directly by id. Anything missing is
-- replaced by a safe fallback and named in the console.
local NEED = { "isValid", "getPosition", "setPosition", "getName", "getChildren",
  "getHealth", "getMass", "addForce", "setVelocity", "getVelocity", "getColor",
  "setColor", "getScale", "setScale", "setAngle", "getAngle", "freeze",
  "freezeRotation", "setCollisionEnabled", "setGravityScale", "setDraggable",
  "setVisible", "isOnFire", "delete", "getFullBounds" }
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
local max, min = math.max, math.min
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local DEG = 57.2958

local function ok(id)
  if id == nil or id == 0 then return false end
  local v = R.isValid(id)
  return v == true or v == 1
end
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function pos(id) local x, y = R.getPosition(id) return x or 0, y or 0 end
local function dist(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return sqrt(dx * dx + dy * dy) end
local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function band(k, a, b) return clamp((k - a) / (b - a), 0, 1) end   -- 0..1 inside [a,b]
local function smooth(t) return t * t * (3 - 2 * t) end
local function has(name, list)
  for i = 1, #list do if string.find(name, list[i], 1, true) then return true end end
  return false
end
local function lname(id) return string.lower(R.getName(id) or "") end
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

-- ============================ STATE =================================
local S = {
  state = "spawning", t0 = 0, now = 0, dt = 0, last = 0, tick = 0,
  started = 0, lastErr = -99, lastBeat = 0,
  -- objects
  jar = 0, jx = 0, jy = 0, jw = 0.22, jh = 0.3, core = 0, pending = {}, mine = {},
  pool = {}, mass = {}, ten = {}, webp = {}, eye = {}, teeth = {}, veins = {},
  pieceAlias = nil, failed = 0,
  -- the free mass
  gx = 0, gy = 0, dir = 1, melt = 1, slam = 0, slamDir = 1, wander = 0,
  -- host
  host = 0, parts = {}, known = {}, prep = 1, ready = false, collect = 0,
  head = 0, hands = {}, limbs = {}, top = 0, topY = nil, maxD = 0.01,
  hp0 = 100, k = 0,
  -- mind
  hunger = 0.3, fear = 0, prey = 0, act = nil, lastAttack = -99, lastSwitch = 0,
  lastLeap = -99, roared = false, fed = 0, noPrey = 0,
  fireT = 0, noiseT = 0, avoid = 0, webs = {},
  -- world knowledge
  people = {}, heads = {}, fires = {}, noises = {}, cache = {}, eaten = {},
  ids = nil, n = 0, i = 1, np = {}, nr = {}, nh = {}, nf = {}, nn = {},
  passes = 0, diag = 10,
  eyeKey = nil, base = 0.4,
}

local function setState(s)
  if s ~= S.state then print("[symbiote] " .. S.state .. " -> " .. s) end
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

-- ============================ SCANNER ===============================
-- p = person (middle of body), r = person as one object, h = head,
-- l = limb, n = noisy thing, x = anything else
local function kindOf(id)
  local k = S.cache[id]
  if k then return k end
  k = "x"
  if not S.mine[id] then
    local name = lname(id)
    local short = string.gsub(string.gsub(name, "clone", ""), "[^a-z]", "")
    if LIVING[short] then
      k = LIVING[short]
    elseif has(name, NOISY) then
      k = "n"
    elseif has(name, PERSON) and not has(name, NOTPERSON) and #childIds(id) >= 3 then
      k = "r"
    end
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

local function scanStep()
  if S.ids == nil then
    local ids = entity.all()
    if type(ids) ~= "table" then ids = {} end
    S.ids, S.n, S.i = ids, #ids, 1
    S.np, S.nr, S.nh, S.nf, S.nn = {}, {}, {}, {}, {}
  end
  local camx, camy = 0, 0
  if S.diag > 0 and camera and camera.getPosition then
    camx, camy = camera.getPosition()
    camx, camy = camx or 0, camy or 0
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
        print("[symbiote] people found: " .. #S.people ..
              (#S.np > 0 and " (by body parts)" or (#S.nr > 0 and " (as whole objects)" or "")))
        S.diag = 0
      end
      return
    end
    local id = S.ids[S.i]
    if type(id) == "table" then id = id._id end
    S.i = S.i + 1
    if ok(id) then
      local k = kindOf(id)
      if k ~= "x" or S.diag > 0 then
        local x, y = pos(id)
        if k == "p" then
          if alive(id) then S.np[#S.np + 1] = id end
        elseif k == "r" then
          if alive(id) then S.nr[#S.nr + 1] = id end
        elseif k == "h" then
          S.nh[#S.nh + 1] = { id, x, y }
        elseif k == "n" then
          S.nn[#S.nn + 1] = { x, y }
        end
        if hx ~= nil and (k == "p" or k == "h" or k == "l") and dist(x, y, hx, hy) < 1.0 then addPart(id) end
        if S.diag > 0 and dist(x, y, camx, camy) < 6 then
          S.diag = S.diag - 1
          print("  near: " .. tostring(R.getName(id)) .. " kids=" .. #childIds(id) .. " type=" .. k)
        end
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
local function near(list, x, y, r)
  for i = 1, #list do if dist(x, y, list[i][1], list[i][2]) < r then return true end end
  return false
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

-- ============================ SPAWNING ==============================
local ROLES = { "mass", "ten", "webp", "eye", "teeth", "veins" }
local function roleCount(r)
  if r == "mass" then return C.MASS elseif r == "ten" then return C.TENDRIL
  elseif r == "webp" then return C.WEBN elseif r == "eye" then return 2
  elseif r == "teeth" then return C.TEETH else return C.VEINS end
end
local function totalPieces()
  local n = 0
  for _, r in ipairs(ROLES) do n = n + roleCount(r) end
  return n
end

local function request(alias, x, y, kind)
  local id = spawn.create(alias, x, y)
  if id ~= nil then S.pending[id] = { kind = kind, alias = alias, x = x, y = y } end
end

local function spawnPieces(alias, x, y, count)
  for _ = 1, count do request(alias, x, y - 30, "piece") end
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

-- hands out spawned pieces to their jobs
local function assign()
  local i = 1
  for _, role in ipairs(ROLES) do
    local list = {}
    for _ = 1, roleCount(role) do
      if S.pool[i] then list[#list + 1] = S.pool[i] end
      i = i + 1
    end
    S[role] = list
  end
end

local function onSpawned(rid, list, reason)
  local req = S.pending[rid]
  S.pending[rid] = nil
  if req == nil then return end
  if list == nil or list[1] == nil then
    print("[symbiote] could not spawn '" .. req.alias .. "' " .. tostring(reason or ""))
    if req.kind == "piece" or req.kind == "core" then
      S.failed = S.failed + 1
      if req.alias ~= C.PIECE_BACKUP then
        request(C.PIECE_BACKUP, req.x, req.y, req.kind)  -- try the backup object
      end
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
    if type(x1) == "number" and type(x2) == "number" and x2 > x1 then
      S.jw, S.jh = x2 - x1, y2 - y1
    end
    print(string.format("[symbiote] jar ok=%s size=%.2fx%.2f", tostring(ok(id)), S.jw, S.jh))
    request(C.PIECE, S.jx, S.jy, "core")
    spawnPieces(C.PIECE, S.jx, S.jy, totalPieces())
  elseif req.kind == "core" then
    S.core = id
    puppet(id)
    R.freezeRotation(id, true)
    R.setScale(id, C.CORE, C.CORE)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    R.setVisible(id, false)          -- the core is never seen, the mass covers it
  elseif req.kind == "piece" then
    puppet(id)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    R.setVisible(id, false)
    S.pool[#S.pool + 1] = id
    S.pieceAlias = req.alias
    S.base = (req.alias == C.PIECE) and C.PIECE_BASE or 0.128   -- a tennis ball is 0.128 wide
    if #S.pool == 1 then
      local r, g, b = R.getColor(id)
      print("[symbiote] pieces: '" .. req.alias .. "' colour " .. tostring(r) .. "," .. tostring(g) .. "," .. tostring(b))
    end
  end
end

-- ============================ DRAWING ===============================
-- puts a piece at x,y with a size in world units and an angle in degrees
local function place(id, x, y, w, h, angle)
  R.setPosition(id, x, y)
  R.setScale(id, max(w, 0.005) / S.base, max(h, 0.005) / S.base)
  R.setAngle(id, angle)
end
local function show(list, on, from, to)
  for i = from or 1, to or #list do if list[i] then R.setVisible(list[i], on) end end
end
local function paint(list, r, g, b, a)
  for i = 1, #list do R.setColor(list[i], r, g, b, a or 1) end
end

-- a joined strand from A to B made of the pieces in list (tendrils, webs, veins)
local function strand(list, ax, ay, bx, by, thick, wiggle, taper, count)
  local n = count or #list
  if n == 0 then return end
  local len = dist(ax, ay, bx, by)
  local nx, ny = 0, 0
  if len > 0.001 then nx, ny = -(by - ay) / len, (bx - ax) / len end
  local px, py = ax, ay
  for i = 1, n do
    local t = i / n
    local w = sin(t * 3.1416) * sin(S.now * 10 + i * 0.8) * wiggle
    local x, y = ax + (bx - ax) * t + nx * w, ay + (by - ay) * t + ny * w
    local seg = dist(px, py, x, y)
    local th = thick * (1 - t * (taper or 0.5))
    place(list[i], (px + x) * 0.5, (py + y) * 0.5, seg * 1.35 + th * 0.4, th, atan2(y - py, x - px) * DEG)
    px, py = x, y
  end
end

-- the black mass as a dome of overlapping pieces standing on (gx, gy)
--   len, tall = size; push = stretch forward (slug crawl); jitter = shiver;
--   reach = a pseudopod rising from the front (0..1)
local function drawMass(gx, gy, len, tall, push, jitter, reach)
  local list = S.mass
  local n = #list
  if n < 3 then return end
  local now, front = S.now, S.dir
  local base = floor(n * 0.6)
  for i = 1, n do
    local x, y, w, h, a
    if i <= base then
      -- the body: a row of tall pieces following a dome profile
      local u = (i - 1) / (base - 1)
      local v = u * 2 - 1
      local hump = sqrt(max(0, 1 - v * v))
      h = tall * (0.3 + 0.7 * hump) * (1 + sin(now * 3 + u * 7) * 0.12)
      x = gx + v * len * 0.5 * (1 + push * 0.35) * front + push * u * 0.12 * front
      y = gy + h * 0.5
      w = len / (base - 1) * 2.3 + h * 0.3
      a = sin(now * 2 + i) * 5 + v * 8 * front
    else
      -- the top: bumps that roll over the back, and a pseudopod at the front
      local j = i - base
      local m = n - base
      local u = (j - 0.5) / m
      local v = u * 2 - 1
      local hump = sqrt(max(0, 1 - v * v))
      local roll = (now * 0.4 + u) % 1
      x = gx + (roll * 2 - 1) * len * 0.4 * front
      y = gy + tall * (0.75 + 0.25 * hump)
      w = tall * 0.55
      h = tall * 0.45 * (0.6 + 0.4 * sin(now * 5 + j))
      a = now * 30 + j * 40
      if j == m and reach > 0 then
        -- the pseudopod: a finger of black that reaches up and forward
        local r = reach * tall * 2.5
        x = gx + len * 0.35 * front + sin(now * 4) * 0.03
        y = gy + tall * 0.6 + r * 0.5
        w = tall * 0.35
        h = r + tall * 0.3
        a = sin(now * 3) * 15
      end
    end
    if jitter > 0 then x = x + (random() - 0.5) * jitter y = y + (random() - 0.5) * jitter * 0.5 end
    place(list[i], x, y, w, h, a)
  end
end

-- small white eyes on the free mass, or on a host's head (glow) or the
-- monster's face (big = 1). They never change once they are big.
local function eyesAt(x, y, w, h, gap, tilt, alpha)
  local e1, e2 = S.eye[1], S.eye[2]
  if not (e1 and e2) then return end
  place(e1, x - gap, y, w, h, -tilt)
  place(e2, x + gap, y, w, h, tilt)
  local key = floor(alpha * 10)
  if key ~= S.eyeKey then
    S.eyeKey = key
    R.setColor(e1, 1, 1, 1, alpha) R.setColor(e2, 1, 1, 1, alpha)
  end
end
local function eyesOff()
  if S.eyeKey ~= nil then show(S.eye, false) S.eyeKey = nil end
end
local function eyesOn()
  if S.eyeKey == nil then show(S.eye, true) S.eyeKey = -1 end
end

-- ============================ THE JAR ===============================
local function ground()            -- where the mass stands: on top of its core
  local x, y = pos(S.core)
  return x, y - 0.5 * C.CORE * S.base
end

local function drawJar()
  local w = S.jw * 0.8
  local bottom = S.jy - S.jh * 0.45
  local now = S.now
  -- every few seconds it slams against the glass
  if S.slam <= 0 and random() < 0.008 then
    S.slam, S.slamDir = 1, (random() < 0.5) and -1 or 1
    if ok(S.jar) then R.addForce(S.jar, S.slamDir * 3 * massOf(S.jar, 1), 1.5 * massOf(S.jar, 1)) end
  end
  S.slam = max(0, S.slam - S.dt * 2.5)
  local lean = S.slam * S.slamDir * w * 0.3
  S.dir = (sin(now * 0.7) > 0) and 1 or -1
  local reach = max(0, sin(now * 1.3)) * 0.8
  drawMass(S.jx + lean, bottom, w, S.jh * 0.28, S.slam, 0, reach)
  -- its little white eyes peek out of the mass
  eyesOn()
  eyesAt(S.jx + lean + S.dir * w * 0.15, bottom + S.jh * 0.18, 0.025, 0.035, 0.022, 10,
         0.7 + sin(now * 3) * 0.3)
end

-- ============================ HOST ==================================
local function bond(p)
  S.host, S.parts, S.known, S.prep, S.ready = p, {}, {}, 1, false
  S.head, S.top, S.topY, S.hands, S.limbs = 0, 0, nil, {}, {}
  addPart(p)
  local list = bodyIds(p)
  for i = 1, #list do addPart(list[i]) end
  S.collect = 2                     -- gather the other limbs over the next scans
  S.hp0 = healthOf(p)
  S.lastSwitch = S.now
  print("[symbiote] climbing into " .. tostring(R.getName(p)))
end

-- learns the body a few parts per tick (colour, size, head, hands)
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
      local name = lname(id)
      if kindOf(id) == "h" or string.find(name, "head", 1, true) then S.head = id
      elseif id ~= S.host then S.limbs[#S.limbs + 1] = id end
      if string.find(name, "hand", 1, true) then S.hands[#S.hands + 1] = id end
      if S.topY == nil or y > S.topY then S.top, S.topY = id, y end
    end
  end
  if S.prep > #S.parts and S.collect == 0 then
    S.maxD = 0.01
    for i = 1, #S.parts do local d = S.parts[i].d if d and d > S.maxD then S.maxD = d end end
    if S.head == 0 then S.head = S.top end
    if S.head == 0 then S.head = S.host end
    S.ready = true
    print("[symbiote] knows its body: " .. #S.parts .. " parts")
  end
  return S.ready
end

local function restore()
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then R.setColor(p.id, p.r, p.g, p.b, p.a) R.setScale(p.id, p.sx, p.sy) end
  end
end

-- which way the host faces (towards its prey if it has one)
local function facing()
  if S.prey ~= 0 and ok(S.prey) and ok(S.host) then
    local px = pos(S.prey)
    local hx = pos(S.host)
    return (px >= hx) and 1 or -1
  end
  return S.dir
end

-- ----- transformation layers (k goes 0 -> 1) -----

-- layer 1: black veins crawl from the chest along the limbs
local function drawVeins(k)
  local grow = band(k, 0.0, 0.25)
  local fade = band(k, 0.45, 0.6)
  if grow <= 0 or fade >= 1 or #S.limbs == 0 then show(S.veins, false) return end
  local hx, hy = pos(S.host)
  for i = 1, #S.veins do
    local v = S.veins[i]
    local limb = S.limbs[(i - 1) % #S.limbs + 1]
    local lx, ly = pos(limb)
    local t = clamp(grow * 1.3 - (i % 3) * 0.1, 0, 1)
    local ex, ey = lerp(hx, lx, t), lerp(hy, ly, t)
    local seg = dist(hx, hy, ex, ey)
    R.setVisible(v, true)
    place(v, (hx + ex) * 0.5 + sin(S.now * 9 + i) * 0.01, (hy + ey) * 0.5, seg, 0.018 * (1 - fade),
          atan2(ey - hy, ex - hx) * DEG)
  end
end

-- layer 2 and 4: the skin darkens from the chest outward, then the body grows
local function drawSkin(k)
  local dark = band(k, 0.15, 0.55)
  local g = smooth(band(k, 0.45, 0.9))
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d then
      local c = clamp(dark * 1.7 - (p.d / S.maxD) * 0.7, 0, 1)
      R.setColor(p.id, p.r + (0.03 - p.r) * c, p.g + (0.03 - p.g) * c, p.b + (0.05 - p.b) * c, p.a)
      -- heaving pulses while growing
      local s = 1 + (C.GROW - 1) * g + sin(S.now * 16 + p.d * 7) * 0.3 * g * (1 - g)
      R.setScale(p.id, p.sx * s * (1 + 0.12 * g), p.sy * s)
    end
  end
end

-- layer 3: black mass erupts from the chest, swirls, then covers the limbs as
-- muscle; in the last layer some of it becomes tendrils on the back
local function drawMuscle(k)
  local list = S.mass
  local n = #list
  local np = #S.parts
  if n == 0 or np == 0 then return end
  local burst = band(k, 0.3, 0.45)
  local settle = smooth(band(k, 0.45, 0.75))
  local sprout = band(k, 0.75, 1)
  local hx, hy = pos(S.host)
  local face = facing()
  local backN = 4
  for i = 1, n do
    local id = list[i]
    if burst <= 0 then
      R.setVisible(id, false)
    else
      R.setVisible(id, true)
      if i > n - backN and sprout > 0 then
        -- back tendrils: wave behind the body
        local j = i - (n - backN)
        local len = 0.25 + 0.35 * sprout
        local base = (face == 1) and (115 + j * 18) or (65 - j * 18)   -- up and backwards
        local ang = (base + sin(S.now * 3 + j) * 15) / DEG
        local ax = hx - face * 0.08
        local ay = hy + 0.15
        local ex = ax + cos(ang) * len
        local ey = ay + sin(ang) * len
        place(id, (ax + ex) * 0.5, (ay + ey) * 0.5, len, 0.05 * (1 - j * 0.1), atan2(ey - ay, ex - ax) * DEG)
      else
        local p = S.parts[(i - 1) % np + 1]
        local x, y = pos(p.id)
        -- erupting: fly out in a ring and spin
        local a = S.now * 6 + i * 0.7
        local ring = (1 - settle) * (0.25 + burst * 0.6)
        local bx = lerp(hx, x, settle) + cos(a) * ring
        local by = lerp(hy, y, settle) + sin(a) * ring
        local size = 0.07 + 0.11 * settle * (C.GROW - 0.5) + sin(S.now * 7 + i) * 0.01
        place(id, bx, by, size * 1.15, size * 1.3, a * DEG * (1 - settle) + i * 23)
      end
    end
  end
end

-- layer 5: the face. Glowing eyes become the big white eyes; fangs appear
local function drawFace(k, mouth)
  if not ok(S.head) then return end
  local x, y = pos(S.head)
  local face = facing()
  local big = smooth(band(k, 0.7, 0.92))
  eyesOn()
  local glow = (big < 0.05) and (0.55 + sin(S.now * 4) * 0.45) or 1
  eyesAt(x + face * 0.02, y + 0.03, lerp(C.GLOW, C.EYE_W, big), lerp(C.GLOW, C.EYE_H, big),
         lerp(0.045, 0.085 * C.GROW, big), 25 * big, glow)
  -- fangs: two rows that open wide
  local fang = band(k, 0.82, 1)
  if fang <= 0 then show(S.teeth, false) return end
  local n = #S.teeth
  local half = floor(n / 2)
  local open = (mouth or 0) * 0.14
  for i = 1, n do
    local id = S.teeth[i]
    local upper = i <= half
    local j = upper and i or (i - half)
    local m = upper and half or (n - half)
    local tx = x + face * 0.03 + ((j - 0.5) / m - 0.5) * 0.16 * C.GROW
    local ty = y - 0.07 * C.GROW + (upper and 0 or -0.03 - open)
    R.setVisible(id, true)
    place(id, tx, ty, 0.028 * fang, 0.05 * fang, 45)
  end
end

-- the whole look at progress k (0 = person, 1 = monster)
local function drawMonster(k, mouth)
  drawVeins(k)
  drawSkin(k)
  drawMuscle(k)
  drawFace(k, mouth)
end

local function hideMonster()
  show(S.mass, false) show(S.veins, false) show(S.teeth, false)
  show(S.ten, false) show(S.webp, false)
  eyesOff()
end

-- ============================ ATTACKS ===============================
local function mouthPoint()
  local x, y = pos(S.head)
  return x + facing() * 0.12 * C.GROW, y - 0.05
end

local function bite(t)
  S.eaten[t] = true
  local tx, ty = pos(t)
  local head = headNear(tx, ty, 1.0)
  if head == 0 then
    local list = bodyIds(t)
    for i = 1, #list do if string.find(lname(list[i]), "head", 1, true) then head = list[i] end end
  end
  if head ~= 0 then R.delete(head) else R.delete(t) end
  S.hunger = max(0, S.hunger - C.HUNGER_EAT)
  S.fed = S.fed + 1
  print("[symbiote] CHOMP! (meals: " .. S.fed .. ")")
end

-- the web: a white strand, then a net that pins the target down
local function shootWeb(t)
  S.act = { kind = "web", t = t, start = S.now }
  S.webs[t] = S.now + C.WEB_HOLD
  R.freeze(t, true)
  paint(S.webp, 0.95, 0.95, 0.95, 1)
  show(S.webp, true)
  print("[symbiote] web!")
end

local function drawWeb(a)
  local t = a.t
  local tx, ty = pos(t)
  local hx, hy = pos(S.head)
  local age = S.now - a.start
  local strandN = floor(#S.webp / 2)
  if age < 0.5 then
    local reach = clamp(age / 0.2, 0, 1)
    strand(S.webp, hx, hy, lerp(hx, tx, reach), lerp(hy, ty, reach), 0.025, 0.02, 0.3, strandN)
  else
    show(S.webp, false, 1, strandN)
  end
  -- the net stays on the target while it is pinned
  for i = strandN + 1, #S.webp do
    local j = i - strandN
    local ang = j * 47 + 20
    R.setVisible(S.webp[i], S.webs[t] ~= nil)
    place(S.webp[i], tx + sin(j * 2.1) * 0.08, ty + cos(j * 1.7) * 0.1, 0.32, 0.015, ang)
  end
  if S.webs[t] == nil then show(S.webp, false) return true end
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

-- grab: the tendril shoots out, catches, lifts the victim to the mouth, bite
local function startGrab(t)
  if S.webs[t] then S.webs[t] = nil R.freeze(t, false) end   -- cut it out of the web
  show(S.webp, false)
  S.act = { kind = "grab", t = t, start = S.now, phase = "reach", pt = S.now }
  paint(S.ten, 0.02, 0.02, 0.03, 1)
  show(S.ten, true)
  print("[symbiote] tendril grab!")
end

local function stepGrab(a)
  local t = a.t
  if not alive(t) then show(S.ten, false) return true end
  local mx, my = mouthPoint()
  local sx, sy = pos(S.head)
  local tx, ty = pos(t)
  local age = S.now - a.pt
  if a.phase == "reach" then
    local r = smooth(clamp(age / 0.35, 0, 1))
    strand(S.ten, sx, sy, lerp(sx, tx, r), lerp(sy, ty, r), 0.07, 0.1, 0.6)
    if r >= 1 then a.phase, a.pt = "pull", S.now end
  elseif a.phase == "pull" then
    -- lift the victim up and drag it to the mouth
    local liftX, liftY = mx + facing() * 0.25, my + 0.35
    R.setVelocity(t, (liftX - tx) * 7, (liftY - ty) * 7 + 2)
    strand(S.ten, sx, sy, tx, ty, 0.07, 0.04, 0.6)
    if dist(tx, ty, liftX, liftY) < 0.4 or age > 2.5 then a.phase, a.pt = "bite", S.now end
  elseif a.phase == "bite" then
    -- hold it at the mouth, open wide, bite
    R.setVelocity(t, (mx - tx) * 8, (my + 0.15 - ty) * 8 + 1)
    strand(S.ten, sx, sy, tx, ty, 0.07, 0.02, 0.6)
    if age > 0.45 then
      bite(t)
      show(S.ten, false)
      for i = 1, 3 do shake(S.parts[random(1, #S.parts)].id, 10) end
      return true
    end
  end
  if S.now - a.start > 4.5 then show(S.ten, false) return true end
  return false
end

local function mouthOpen()
  local a = S.act
  if a and a.kind == "grab" then
    if a.phase == "bite" then return 1 end
    if a.phase == "pull" then return 0.6 end
    return 0.2
  end
  if not S.roared and S.state == "transforming" then return 0 end
  return 0.1 + abs(sin(S.now * 2)) * 0.1
end

-- ============================ THE MIND ==============================
local function tickJar()
  local broken = not ok(S.jar)
  if not broken then
    S.jx, S.jy = pos(S.jar)
    local hp = R.getHealth(S.jar)
    if type(hp) == "number" and hp <= 0 then broken = true end
  end
  if yes(inNum("release", 0)) then broken = true end
  if broken then
    print("[symbiote] the jar broke!")
    R.setPosition(S.core, S.jx, S.jy)
    coreFree(true)
    S.melt = 1
    setState("free")
    return
  end
  R.setPosition(S.core, S.jx, S.jy)
  drawJar()
end

local function burning()
  if near(S.fires, S.gx, S.gy, 0.9) then return true end
  return ok(S.core) and yes(R.isOnFire(S.core))
end

local function tickFree()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  local skip = (inState() < 8) and S.avoid or 0
  local p = nearest(S.gx, S.gy, C.SEEK, skip)
  if p == 0 and skip ~= 0 then p = nearest(S.gx, S.gy, C.SEEK, 0) end
  local push, reach = 0, 0
  local vx, vy = R.getVelocity(S.core)
  vy = vy or 0
  if p ~= 0 then
    local tx, ty = pos(p)
    S.dir = (tx >= S.gx) and 1 or -1
    if abs(tx - S.gx) < C.BOND and abs(ty - S.gy) < 1.6 then
      bond(p)
      setState("entering")
      return
    end
    -- slug crawl: stretch forward, then pull the back in
    local phase = sin(S.now * 5)
    push = max(0, phase)
    reach = (abs(tx - S.gx) < 2) and 0.7 or 0.2      -- reaches for its target when close
    R.setVelocity(S.core, S.dir * C.CRAWL_SPEED * (0.3 + max(0, -phase) * 1.4), vy)
  else
    -- nobody around: it wanders back and forth, feeling around
    S.wander = S.wander + S.dt
    if S.wander > 3 then S.wander = 0 S.dir = -S.dir end
    R.setVelocity(S.core, S.dir * 0.4, vy)
    reach = max(0, sin(S.now * 1.5)) * 0.6
  end
  drawMass(S.gx, S.gy, C.LEN, C.TALL, push, 0, reach)
  eyesOn()
  eyesAt(S.gx + S.dir * C.LEN * 0.25, S.gy + C.TALL * 0.7, 0.03, 0.045, 0.03, 12 * S.dir,
         0.75 + sin(S.now * 3) * 0.25)
end

local function tickEntering()
  if not alive(S.host) then S.host = 0 setState("free") return end
  prepare()
  local k = clamp(inState() / C.ENTER_TIME, 0, 1)
  local hx, hy = pos(S.host)
  local fx, fy = S.gx, S.gy
  -- the mass climbs up the leg and squeezes into the chest
  local n = #S.mass
  for i = 1, n do
    local t = smooth(clamp(k * 1.5 - (i / n) * 0.5, 0, 1))
    local x = lerp(fx + ((i / n) - 0.5) * C.LEN * (1 - t), hx, t) + sin(S.now * 8 + i) * 0.03 * (1 - t)
    local y = lerp(fy + 0.05, hy, t)
    local s = C.TALL * (1 - t * 0.85)
    place(S.mass[i], x, y, s, s * 1.2, S.now * 60 + i * 30)
    R.setVisible(S.mass[i], t < 0.98)
  end
  R.setPosition(S.core, hx, hy)
  eyesOff()
  if random() < 0.3 then shake(S.host, 6) end
  if k >= 1 then
    show(S.mass, false)
    coreFree(false)
    R.setVisible(S.core, false)
    setState("bonded")
  end
end

-- leaving the body: black oozes out of the chest and drops beside it
local function tickLeaving()
  local k = clamp(inState() / C.LEAVE_TIME, 0, 1)
  local hx, hy = 0, 0
  if ok(S.host) then hx, hy = pos(S.host) else hx, hy = S.gx, S.gy end
  local tx, ty = hx + S.dir * 0.5, hy - 0.6
  for i = 1, #S.mass do
    local t = smooth(clamp(k * 1.4 - (i / #S.mass) * 0.4, 0, 1))
    local x = lerp(hx, tx + ((i / #S.mass) - 0.5) * C.LEN, t)
    local y = lerp(hy, ty, t) + sin(t * 3.1416) * 0.25
    local s = C.TALL * (0.3 + 0.7 * t)
    R.setVisible(S.mass[i], true)
    place(S.mass[i], x, y, s, s, S.now * 90 + i * 40)
  end
  if k >= 1 then
    R.setPosition(S.core, tx, hy)
    coreFree(true)
    S.host, S.parts, S.known, S.ready, S.head, S.top, S.topY = 0, {}, {}, false, 0, 0, nil
    S.hands, S.limbs, S.prey, S.act = {}, {}, 0, nil
    setState(S.leaveTo or "free")
  end
end

-- the symbiote is forced out (fire, noise, host died) or leaves on its own
local function leave(stunned, why)
  print("[symbiote] leaves the body: " .. why)
  restore()
  hideMonster()
  if S.act and S.act.kind == "web" then S.webs = {} end
  S.act = nil
  S.avoid = S.host
  S.fireT, S.noiseT, S.roared = 0, 0, false
  S.leaveTo = stunned and "stunned" or "free"
  setState("leaving")
end

local function tickStunned()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  drawMass(S.gx, S.gy, C.LEN * 1.25, C.TALL * 0.5, 0, 0.03, 0)   -- flat and trembling
  eyesOff()
  if inState() > C.STUN then setState("free") end
end

local function tickMelting()
  S.gx, S.gy = ground()
  S.melt = max(0.02, S.melt - S.dt / C.MELT)
  drawMass(S.gx, S.gy, C.LEN * (2.2 - S.melt * 1.2), C.TALL * S.melt, 0, 0.05 * S.melt, 0)
  eyesOff()
  if inState() > C.MELT then
    for i = 1, #S.pool do R.delete(S.pool[i]) end
    R.delete(S.core)
    print("[symbiote] melted away")
    setState("dead")
  end
end

-- fire and noise, felt while inside a body. Returns true if it was forced out
local function weaknesses(hx, hy)
  if near(S.fires, hx, hy, C.FIRE) then
    S.fireT = S.fireT + S.dt
    S.fear = 1
    shake(S.parts[random(1, #S.parts)].id, 10)
    if S.fireT > C.FIRE_OUT then leave(true, "fire") return true end
  elseif S.fireT > 0 then
    S.fireT = max(0, S.fireT - S.dt * 0.5)
  end
  if near(S.noises, hx, hy, C.NOISE) then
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
  S.fear = max(0, S.fear - S.dt * 0.3)
  return false
end

local function tickBonded(hx, hy)
  if not prepare() then return end
  -- glowing white eyes
  if ok(S.head) then
    local x, y = pos(S.head)
    eyesOn()
    eyesAt(x + S.dir * 0.02, y + 0.03, C.GLOW, C.GLOW * 1.3, 0.045, 0, 0.5 + sin(S.now * 4) * 0.45)
  end
  S.hunger = min(1, S.hunger + C.HUNGER_RATE * S.dt)
  if S.tick % 3 ~= 0 then return end
  local p = nearest(hx, hy, C.AGGRO, S.host)
  -- its own decision: hungry and prey in sight -> transform
  local want = yes(inNum("transform", 0))
  if not want and p ~= 0 and inState() > 3 and S.fear < 0.3 then
    want = random() < S.hunger * 0.06
  end
  if want then
    S.prey = p
    S.roared = false
    setState("transforming")
    return
  end
  -- leaves a badly hurt host, and rarely changes body on its own
  if healthOf(S.host) < S.hp0 * 0.3 then leave(false, "host is dying") return end
  if S.now - S.lastSwitch > 10 then
    S.lastSwitch = S.now
    if p ~= 0 and random() < C.SWITCH then leave(false, "wants a new body") end
  end
end

local function tickTransforming()
  local k = clamp(inState() / C.MORPH, 0, 1)
  S.k = k
  -- the body jerks and trembles while it changes
  if random() < 0.25 + k * 0.3 then shake(S.parts[random(1, #S.parts)].id, 12 + k * 10) end
  local mouth = 0
  if k > 0.9 then
    mouth = band(k, 0.9, 1)
    if not S.roared then
      S.roared = true
      print("[symbiote] ROAAAR!")
      for i = 1, 4 do shake(S.parts[random(1, #S.parts)].id, 25) end
    end
  end
  drawMonster(k, mouth)
  if k >= 1 then
    S.noPrey = 0
    setState("monster")
  end
end

local function tickMonster(hx, hy)
  drawMonster(1, mouthOpen())
  -- an attack in progress
  local a = S.act
  if a ~= nil then
    local done
    if a.kind == "grab" then done = stepGrab(a) else done = drawWeb(a) end
    if done then S.act = nil end
    if a.kind == "grab" then return end
  end
  if not alive(S.prey) then S.prey = nearest(hx, hy, C.AGGRO * 1.5, S.host) end
  -- fed, or nobody left: calm down
  if S.prey == 0 then S.noPrey = S.noPrey + S.dt else S.noPrey = 0 end
  local calm = (S.hunger < 0.1 and inState() > 6) or S.noPrey > 6 or inState() > C.MONSTER_MAX
  if calm and not yes(inNum("transform", 0)) then
    S.act = nil
    show(S.ten, false) show(S.webp, false)
    setState("calming")
    return
  end
  if S.prey == 0 then return end
  local px, py = pos(S.prey)
  local d = dist(hx, hy, px, py)
  local face = (px >= hx) and 1 or -1
  S.dir = face
  local slow = (S.fireT > 0) and 0.3 or 1
  -- chase, and leap when close
  R.addForce(S.host, face * C.CHASE * massOf(S.host, 10) * slow, 0)
  if d < 4 and d > 1.5 and S.now - S.lastLeap > 3 and random() < 0.03 then
    S.lastLeap = S.now
    local vx, vy = R.getVelocity(S.host)
    R.setVelocity(S.host, face * C.LEAP * 0.6, C.LEAP)
    print("[symbiote] leaps!")
  end
  if S.act ~= nil and S.act.kind == "grab" then return end
  local mx, my = mouthPoint()
  if dist(mx, my, px, py) < C.EAT then
    startGrab(S.prey)
    S.act.phase = "bite"
    return
  end
  if S.now - S.lastAttack < C.COOLDOWN then return end
  local roll = random()
  if d < C.GRAB and roll < 0.55 then
    S.lastAttack = S.now
    startGrab(S.prey)
  elseif d < C.WEB and roll < 0.85 and S.webs[S.prey] == nil then
    S.lastAttack = S.now
    shootWeb(S.prey)
  end
end

local function tickCalming()
  local k = 1 - clamp(inState() / C.CALM, 0, 1)
  drawMonster(k, 0)
  if k <= 0 then
    restore()
    hideMonster()
    setState("bonded")
  end
end

local function tickHost()
  if not alive(S.host) then leave(false, "host died") return end
  local hx, hy = pos(S.host)
  R.setPosition(S.core, hx, hy)          -- the core rides along, hidden
  prepare()
  if weaknesses(hx, hy) then return end
  local st = S.state
  if st == "bonded" then tickBonded(hx, hy)
  elseif st == "transforming" then tickTransforming()
  elseif st == "monster" then tickMonster(hx, hy)
  elseif st == "calming" then tickCalming()
  end
end

-- waits for the objects; goes on with what it has after a few seconds
local function tickSpawning()
  local need = totalPieces()
  local waited = S.now - S.started
  if (S.core ~= 0 and #S.pool >= need) or (waited > 5 and #S.pool >= 8) then
    if S.core == 0 then
      S.core = table.remove(S.pool)
      R.setScale(S.core, C.CORE, C.CORE)
      R.setVisible(S.core, false)
    end
    assign()
    show(S.mass, true)
    print("[symbiote] ready with " .. #S.pool .. " pieces")
    setState("jar")
  elseif waited > 12 and S.jar == 0 then
    print("[symbiote] the jar did not appear: check the JAR name in SETTINGS")
    S.started = S.now
  end
end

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
  print(string.format("[symbiote] state=%s people=%d pieces=%d hunger=%.2f core=%.1f,%.1f",
    S.state, #S.people, #S.pool, S.hunger, cx, cy))
end

-- ===================== CHIP EVENTS (replace the example's) ===========
function OnInit()
  math.randomseed(floor(((env and env.systemTime and env.systemTime()) or 0) % 100000))
  S.now = readTime()
  S.last, S.started = S.now, S.now
  local cx, cy = 0, 0
  if camera and camera.getPosition then cx, cy = camera.getPosition() end
  request(C.JAR, cx or 0, (cy or 0) + 1, "jar")
  setState("spawning")
  print("[symbiote] a jar with something black inside...")
  print("[symbiote] direct API: " .. tostring(RAW ~= nil) ..
        "  missing: " .. ((#MISSING > 0) and table.concat(MISSING, ",") or "none"))
end

function OnSpawned(requestId, entities, reason)
  local fine, err = pcall(onSpawned, requestId, entities, reason)
  if not fine then print("[symbiote] ERROR in spawn: " .. tostring(err)) end
end

function OnActivated() end
function SYM_STATE() return S.state end

function OnTick()
  local fine, err = pcall(tick)
  if not fine and S.now - S.lastErr > 2 then
    S.lastErr = S.now
    print("[symbiote] ERROR: " .. tostring(err))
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
