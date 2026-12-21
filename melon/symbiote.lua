-- ======================== BLACK SYMBIOTE ========================
-- Melon Playground Lua Chip. Paste ALL of this at the END of the
-- chip's code (below the example), then press the save button.
-- In the chip's SETTINGS raise the instruction limit (e.g. 20000).
--
-- A black liquid lives in a glass jar as one wobbling black mass.
-- When the jar breaks it drops to the ground and crawls like a slug
-- (stretch, pull) to the nearest person and slips inside; their eyes
-- start to glow white. On its own it decides to transform: black
-- spreads from the chest, black mass bursts out and covers the limbs,
-- the body grows 1.5x in pulses, big white eyes appear (they never
-- change). It chases people, shoots webs, stretches a tendril arm to
-- pull them in and eats heads. Fire: the host shakes and the symbiote
-- is pushed out; burning outside it melts. Loud noise: the host covers
-- its ears, then the symbiote is pushed out. Outside it lies still and
-- shivers. Rarely it changes body.
-- ===================================================================

-- ---------- SETTINGS ----------
local C = {
  JAR = "glass_jar",       -- the jar it lives in
  PIECE = "plastic_plate", -- resizable plate (0.4 wide), tinted black
  PIECES = 12,             -- pieces that make up the one black mass
  SEGS = 14,               -- tendril / web pieces (last 2 are the eyes)
  LEN = 0.55,              -- length of the mass on the ground
  TALL = 0.22,             -- height of the mass
  CORE = 0.25,             -- size of the hidden physical core (scale)
  CRAWL_SPEED = 1.6,       -- crawling speed (units per second)
  BOND = 0.45,             -- distance to slip into a body
  SEEK = 40,               -- how far it looks for a host
  AGGRO = 14,              -- sees prey this far
  MORPH = 5,               -- seconds of transformation animation
  MONSTER = 25,            -- seconds before calming down
  GROW = 1.5,              -- size when transformed
  CHASE = 25,
  EAT = 1.6,
  GRAB = 9,                -- tendril arm reach
  WEB = 12,
  WEB_HOLD = 3,
  COOLDOWN = 2.5,
  FIRE = 4,                -- fire closer than this hurts it
  FIRE_OUT = 3,            -- seconds near fire before it leaves the body
  MELT = 3,                -- seconds to melt when burning outside
  NOISE = 8,
  NOISE_OUT = 6,           -- seconds of noise before it leaves the body
  STUN = 6,                -- seconds lying still after being pushed out
  SWITCH = 0.02,           -- chance every 10 s to change body (rare)
  SCAN_STEP = 10,          -- objects checked per tick
  EYE_W = 0.32, EYE_H = 0.5,   -- big monster eyes (scale of a plate)
  GLOW = 0.1,              -- small glowing eyes while hiding inside
}

-- body parts of Melon people (names without spaces, lower case)
-- p = the middle of the body (one per person), h = head, l = other limb
local LIVING = { middlebody = "p", head = "h", upperbody = "l", lowerbody = "l",
  legf = "l", lowerlegf = "l", footf = "l", legb = "l", lowerlegb = "l", footb = "l",
  armf = "l", handf = "l", armb = "l", handb = "l" }
local PERSON = { "melon", "pumpkin", "corn", "apple", "tomato", "robot",
                 "cactus", "coral", "dragon", "human", "living", "person" }
local NOTPERSON = { "neon", "seed", "slice", "jar", "plate", "juice", "flag",
                    "tree", "cooler", "light", "watermelon" }
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "firework",
                "minigun", "synthesizer", "guitar", "piano" }

-- the game's own entity functions, called directly by id. Anything the
-- game does not have is replaced by a safe fallback and named in the console.
local NEED = { "isValid", "getPosition", "setPosition", "getName", "getChildren",
  "getHealth", "getMass", "addForce", "setVelocity", "getVelocity", "getColor",
  "setColor", "getScale", "setScale", "setAngle", "freeze", "freezeRotation",
  "setCollisionEnabled", "setGravityScale", "setDraggable", "setVisible",
  "isOnFire", "delete", "getFullBounds" }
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

local S = {
  state = "spawning", t0 = 0, now = 0, dt = 0, last = 0, tick = 0,
  jar = 0, jx = 0, jy = 0, core = 0, pieces = {}, segs = {}, pending = {}, mine = {},
  gx = 0, gy = 0, dir = 1, melt = 1,
  host = 0, parts = {}, known = {}, prep = 1, ready = false, head = 0, hands = {},
  top = 0, topY = nil, maxD = 0.01, cur = 1, collect = 0,
  people = {}, heads = {}, fires = {}, noises = {}, cache = {}, eaten = {},
  ids = nil, n = 0, i = 1, np = {}, nr = {}, nh = {}, nf = {}, nn = {},
  prey = 0, grab = nil, webs = {}, lastAttack = -99, lastSwitch = 0,
  fireT = 0, noiseT = 0, avoid = 0, diag = 10, passes = 0, eyeKey = nil, glowT = 0,
  lastErr = -99, lastBeat = 0,
}

-- ---------- helpers ----------
local sin, cos, abs, random, floor, sqrt = math.sin, math.cos, math.abs, math.random, math.floor, math.sqrt
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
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
local function alive(id)
  if S.eaten[id] or not ok(id) then return false end
  local hp = R.getHealth(id)
  return type(hp) ~= "number" or hp > 0
end
local function setState(s)
  if s ~= S.state then print("[symbiote] " .. S.state .. " -> " .. s) end
  S.state = s
  S.t0 = S.now
end
local function inState() return S.now - S.t0 end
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
local function bodyIds(id)          -- all parts under an object (two levels deep)
  local out = {}
  local a = childIds(id)
  for i = 1, #a do
    out[#out + 1] = a[i]
    local b = childIds(a[i])
    for j = 1, #b do out[#out + 1] = b[j] end
  end
  return out
end
-- a plate of scale s is 0.4 * s wide
local function place(id, x, y, w, h, angle)
  R.setPosition(id, x, y)
  R.setScale(id, w / 0.4, h / 0.4)
  R.setAngle(id, angle)
end

-- ---------- world scanner ----------
-- p = person (middle of body), r = person as one object, h = head,
-- l = limb, n = noisy thing, x = other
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
  if S.diag > 0 then camx, camy = camera.getPosition() camx, camy = camx or 0, camy or 0 end
  local hx, hy
  if S.collect > 0 and ok(S.host) then hx, hy = pos(S.host) end
  for _ = 1, C.SCAN_STEP do
    if S.i > S.n then
      S.people = (#S.np > 0) and S.np or S.nr
      S.heads, S.fires, S.noises = S.nh, S.nf, S.nn
      S.ids = nil
      S.passes = S.passes + 1
      if S.collect > 0 then S.collect = S.collect - 1 end
      if S.passes == 1 then print("[symbiote] people found: " .. #S.people) S.diag = 0 end
      return
    end
    local id = S.ids[S.i]
    if type(id) == "table" then id = id._id end
    S.i = S.i + 1
    if ok(id) then
      local k = kindOf(id)
      if k ~= "x" or S.diag > 0 or hx ~= nil then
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
        -- the limbs of the host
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

-- ---------- spawning ----------
local function request(alias, x, y, kind)
  local id = spawn.create(alias, x, y)
  if id ~= nil then S.pending[id] = kind end
end

local function spawnBody(x, y)
  request(C.PIECE, x, y, "core")
  for _ = 1, C.PIECES do request(C.PIECE, x, y, "piece") end
  for _ = 1, C.SEGS do request(C.PIECE, x, y - 50, "seg") end
end

-- pieces are puppets: no gravity, no collision, can't be grabbed
local function puppet(id)
  R.freeze(id, true)
  R.setCollisionEnabled(id, false)
  R.setGravityScale(id, 0)
  R.setDraggable(id, false)
  R.setColor(id, 0.02, 0.02, 0.03, 1)
end

-- the hidden core: frozen inside the jar / a body, physical on the ground
local function coreFree(on)
  local c = S.core
  if c == 0 then return end
  R.freeze(c, not on)
  R.setCollisionEnabled(c, on)
  R.setGravityScale(c, on and 1 or 0)
end

local function onSpawned(rid, list)
  local kind = S.pending[rid]
  S.pending[rid] = nil
  if list == nil or list[1] == nil then return end
  local id = list[1]
  if type(id) == "table" then id = id._id end
  for i = 1, #list do local v = list[i] if type(v) == "table" then v = v._id end S.mine[v] = true end
  if kind == "jar" then
    S.jar = id
    S.jx, S.jy = pos(id)
    spawnBody(S.jx, S.jy)
    print("[symbiote] jar ok=" .. tostring(ok(id)) .. " health=" .. tostring(R.getHealth(id)))
  elseif kind == "core" then
    S.core = id
    puppet(id)
    R.freezeRotation(id, true)
    R.setScale(id, C.CORE, C.CORE)
  elseif kind == "piece" then
    puppet(id)
    R.setScale(id, 0.2, 0.2)
    S.pieces[#S.pieces + 1] = id
    if #S.pieces == 1 then
      local r, g, b = R.getColor(id)
      print("[symbiote] colour check: " .. tostring(r) .. " " .. tostring(g) .. " " .. tostring(b))
    end
  elseif kind == "seg" then
    puppet(id)
    R.setVisible(id, false)
    S.segs[#S.segs + 1] = id
  end
end

-- ---------- the one black mass ----------
local function bodyShow(on)
  for i = 1, #S.pieces do R.setVisible(S.pieces[i], on) end
  if S.core ~= 0 then R.setVisible(S.core, on) end
end

-- builds a dome of overlapping pieces standing on (gx, gy):
-- len = length, tall = height, push = stretch toward dir (slug crawl),
-- jitter = trembling
local function drawMass(gx, gy, len, tall, push, jitter)
  local n = #S.pieces
  if n < 2 then return end
  local now = S.now
  local front = S.dir
  for i = 1, n do
    local u = (i - 1) / (n - 1)               -- 0 = back, 1 = front
    local v = u * 2 - 1
    local hump = sqrt(math.max(0, 1 - v * v))  -- dome profile
    -- ripples run over the surface
    local h = tall * (0.35 + 0.65 * hump) * (1 + sin(now * 3 + u * 7) * 0.12)
    -- the front reaches forward while the back follows (stretch / pull)
    local x = gx + v * len * 0.5 * (1 + push * 0.35) * front + push * u * 0.12 * front
    local y = gy + h * 0.5
    if jitter > 0 then x = x + (random() - 0.5) * jitter y = y + (random() - 0.5) * jitter * 0.5 end
    local w = len / (n - 1) * 2.2 + h * 0.4
    place(S.pieces[i], x, y, w, h, sin(now * 2 + i) * 6 + v * 10 * front)
  end
end

-- ---------- lines made of joined pieces (tendrils and webs) ----------
local function line(ax, ay, bx, by, thick, wiggle)
  local n = C.SEGS - 2
  local px, py = ax, ay
  local len = dist(ax, ay, bx, by)
  local nx, ny = 0, 0
  if len > 0.001 then nx, ny = -(by - ay) / len, (bx - ax) / len end
  for i = 1, n do
    local t = i / n
    local w = sin(t * 3.1416) * sin(S.now * 10 + i * 0.8) * wiggle
    local x, y = ax + (bx - ax) * t + nx * w, ay + (by - ay) * t + ny * w
    local seg = dist(px, py, x, y)
    -- each piece spans from the previous point to this one, so the line is joined
    local th = thick * (1.2 - t * 0.6)
    place(S.segs[i], (px + x) * 0.5, (py + y) * 0.5, seg * 1.3 + th * 0.5, th, atan2(y - py, x - px) * 57.3)
    px, py = x, y
  end
end
local function showLine(r, g, b)
  for i = 1, C.SEGS - 2 do
    R.setColor(S.segs[i], r, g, b, 1)
    R.setVisible(S.segs[i], true)
  end
end
local function hideLines()
  for i = 1, C.SEGS - 2 do R.setVisible(S.segs[i], false) end
end

-- ---------- white eyes ----------
-- big = 0: small glowing eyes (hiding inside), big = 1: monster eyes
local function eyes(show, big)
  local e1, e2 = S.segs[C.SEGS], S.segs[C.SEGS - 1]
  if e1 == nil or e2 == nil then return end
  if not show or not ok(S.head) then
    if S.eyeKey ~= nil then R.setVisible(e1, false) R.setVisible(e2, false) S.eyeKey = nil end
    return
  end
  local x, y = pos(S.head)
  local gap = 0.05 + (0.1 * C.GROW - 0.05) * big
  R.setPosition(e1, x - gap, y + 0.03)
  R.setPosition(e2, x + gap, y + 0.03)
  local key = floor(big * 20)
  local pulse = big < 0.5 and S.now - S.glowT > 0.1
  if key ~= S.eyeKey or pulse then
    S.eyeKey, S.glowT = key, S.now
    local glow = 1
    if big < 0.5 then glow = 0.6 + sin(S.now * 4) * 0.4 end   -- glowing pulse
    R.setColor(e1, 1, 1, 1, glow) R.setColor(e2, 1, 1, 1, glow)
    R.setScale(e1, lerp(C.GLOW, C.EYE_W, big), lerp(C.GLOW, C.EYE_H, big))
    R.setScale(e2, lerp(C.GLOW, C.EYE_W, big), lerp(C.GLOW, C.EYE_H, big))
    R.setAngle(e1, -25 * big) R.setAngle(e2, 25 * big)
    R.setVisible(e1, true) R.setVisible(e2, true)
  end
end

-- ---------- host ----------
local function bond(p)
  S.host, S.parts, S.known, S.prep, S.ready = p, {}, {}, 1, false
  S.head, S.top, S.topY, S.hands, S.cur = 0, 0, nil, {}, 1
  addPart(p)
  local list = bodyIds(p)
  for i = 1, #list do addPart(list[i]) end
  S.collect = 2                     -- gather the other limbs over the next scans
  bodyShow(false)
  coreFree(false)
  S.lastSwitch = S.now
  print("[symbiote] entered a body (" .. tostring(R.getName(p)) .. ")")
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
      local k = kindOf(id)
      local name = lname(id)
      if k == "h" or string.find(name, "head", 1, true) then S.head = id end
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

-- the look at progress k (0 = person, 1 = monster)
local function look(k)
  local g = clamp((k - 0.3) / 0.7, 0, 1)
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d then
      -- black spreads from the chest outward
      local c = clamp((k - 0.1) * 1.8 - (p.d / S.maxD) * 0.6, 0, 1)
      R.setColor(p.id, p.r + (0.03 - p.r) * c, p.g + (0.03 - p.g) * c, p.b + (0.05 - p.b) * c, p.a)
      -- grows in heaving pulses, bulkier than tall
      local s = 1 + (C.GROW - 1) * g + sin(S.now * 18 + p.d * 6) * 0.32 * g * (1 - g)
      R.setScale(p.id, p.sx * s * (1 + 0.1 * g), p.sy * s)
    end
  end
end

-- black mass bursts out of the chest, swirls, then covers the limbs
local function goo(k)
  local n, np = #S.parts, #S.pieces
  if n == 0 or np == 0 then return end
  local hx, hy = pos(S.host)
  local swirl = clamp(1 - k * 2.2, 0, 1)
  local size = 0.08 + 0.14 * k
  for i = 1, np do
    local p = S.parts[(i - 1) % n + 1]
    local x, y = pos(p.id)
    local a = S.now * 5 + i * 0.52
    local r = swirl * 0.9
    local bx = x + (hx - x) * swirl + cos(a) * r
    local by = y + (hy - y) * swirl + sin(a) * r
    place(S.pieces[i], bx, by, size * 1.2, size * (1 + sin(S.now * 6 + i) * 0.15), a * 20)
    R.setVisible(S.pieces[i], true)
  end
end

local function restore()
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then R.setColor(p.id, p.r, p.g, p.b, p.a) R.setScale(p.id, p.sx, p.sy) end
  end
end

-- leaves the body: drops to the ground next to it
local function unbond(stunned)
  if S.host ~= 0 then
    restore()
    local x, y = pos(S.host)
    if S.core ~= 0 then R.setPosition(S.core, x + 0.3 * S.dir, y) end
    coreFree(true)
    S.avoid = S.host
    bodyShow(true)
  end
  eyes(false, 0)
  hideLines()
  S.host, S.parts, S.known, S.ready, S.head, S.top, S.topY, S.hands = 0, {}, {}, false, 0, 0, nil, {}
  S.prey, S.grab, S.fireT, S.noiseT = 0, nil, 0, 0
  setState(stunned and "stunned" or "free")
end

local function coverEars()
  if not ok(S.head) then return end
  local hx, hy = pos(S.head)
  for i = 1, #S.hands do
    local h = S.hands[i]
    if ok(h) then
      local x, y = pos(h)
      local m = massOf(h, 0.5)
      R.addForce(h, (hx - x) * 30 * m, (hy - y) * 30 * m)
    end
  end
end

-- ---------- attacks ----------
local function eat(t)
  S.eaten[t] = true
  local tx, ty = pos(t)
  local head, bd = 0, 0.9
  for i = 1, #S.heads do
    local h = S.heads[i]
    local d = dist(tx, ty, h[2], h[3])
    if d < bd and ok(h[1]) then head, bd = h[1], d end
  end
  if head == 0 then
    local list = bodyIds(t)
    for i = 1, #list do if string.find(lname(list[i]), "head", 1, true) then head = list[i] end end
  end
  if head ~= 0 then R.delete(head) else R.delete(t) end
  print("[symbiote] ate someone")
end

local function web(t)
  local hx, hy = pos(S.head)
  local tx, ty = pos(t)
  S.webs[t] = S.now + C.WEB_HOLD
  R.freeze(t, true)
  showLine(0.95, 0.95, 0.95)
  line(hx, hy, tx, ty, 0.03, 0.03)
  print("[symbiote] web!")
end

local function updateWebs()
  for id, untill in pairs(S.webs) do
    if S.now >= untill or not ok(id) then
      if ok(id) then R.freeze(id, false) end
      S.webs[id] = nil
    end
  end
end

local function hunt()
  local hx, hy = pos(S.host)
  if not alive(S.prey) then S.prey = nearest(hx, hy, C.AGGRO * 1.5, S.host) end
  local ax, ay = pos(S.head)
  if S.grab ~= nil then           -- tendril arm pulling someone in
    local t = S.grab.t
    if not alive(t) then S.grab = nil hideLines() return end
    local tx, ty = pos(t)
    local reach = clamp((S.now - S.grab.start) / 0.4, 0, 1)    -- the arm shoots out
    line(ax, ay, lerp(ax, tx, reach), lerp(ay, ty, reach), 0.09, 0.12)
    if reach >= 1 then
      local m = massOf(t, 5)
      R.addForce(t, (ax - tx) * 6 * m, (ay - ty) * 6 * m)
    end
    if dist(ax, ay, tx, ty) < C.EAT then
      eat(t) S.grab, S.prey, S.lastAttack = nil, 0, S.now hideLines()
    elseif S.now - S.grab.start > 3.5 then
      S.grab = nil hideLines()
    end
    return
  end
  if S.prey == 0 then return end
  local px, py = pos(S.prey)
  local d = dist(hx, hy, px, py)
  local slow = (S.fireT > 0) and 0.3 or 1
  R.addForce(S.host, clamp(px - hx, -1, 1) * C.CHASE * massOf(S.host, 10) * slow, 0)
  if d < C.EAT then eat(S.prey) S.prey, S.lastAttack = 0, S.now return end
  local since = S.now - S.lastAttack
  if since < C.COOLDOWN then
    if since > 0.5 and since < 0.6 then hideLines() end   -- the web line fades
    return
  end
  local roll = random()
  if d < C.GRAB and roll < 0.6 then
    S.grab, S.lastAttack = { t = S.prey, start = S.now }, S.now
    showLine(0.02, 0.02, 0.03)
    print("[symbiote] tendril grab!")
  elseif d < C.WEB and roll < 0.9 then
    web(S.prey) S.lastAttack = S.now
  end
end

-- ---------- THE MIND ----------
local function ground()        -- where the mass stands: on top of its core
  local x, y = pos(S.core)
  return x, y - 0.2 * C.CORE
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
    print("[symbiote] the jar broke!")
    R.setPosition(S.core, S.jx, S.jy)
    coreFree(true)
    setState("free")
    return
  end
  -- a small black pool at the bottom of the jar, with a feeler poking up
  R.setPosition(S.core, S.jx, S.jy)
  drawMass(S.jx, S.jy - 0.13, 0.16, 0.07 + abs(sin(S.now * 1.3)) * 0.05, sin(S.now * 2) * 0.5, 0)
end

local function burning()
  if near(S.fires, S.gx, S.gy, 0.9) then return true end
  return S.core ~= 0 and yes(R.isOnFire(S.core))
end

local function tickFree()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  local skip = (inState() < 8) and S.avoid or 0
  local p = nearest(S.gx, S.gy, C.SEEK, skip)
  if p == 0 and skip ~= 0 then p = nearest(S.gx, S.gy, C.SEEK, 0) end
  local push = 0
  if p ~= 0 then
    local tx, ty = pos(p)
    S.dir = (tx >= S.gx) and 1 or -1
    if abs(tx - S.gx) < C.BOND and abs(ty - S.gy) < 1.5 then
      bond(p)
      setState("bonded")
      return
    end
    -- slug crawl: stretch forward, then pull the back in
    local phase = sin(S.now * 5)
    push = math.max(0, phase)
    local vx, vy = R.getVelocity(S.core)
    R.setVelocity(S.core, S.dir * C.CRAWL_SPEED * (0.3 + math.max(0, -phase) * 1.4), vy or 0)
  end
  drawMass(S.gx, S.gy, C.LEN, C.TALL, push, 0)
end

local function tickStunned()
  S.gx, S.gy = ground()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  drawMass(S.gx, S.gy, C.LEN * 1.2, C.TALL * 0.55, 0, 0.025)   -- flat and trembling
  if inState() > C.STUN then setState("free") end
end

local function tickMelting()
  S.gx, S.gy = ground()
  S.melt = math.max(0.02, S.melt - S.dt / C.MELT)
  drawMass(S.gx, S.gy, C.LEN * (2 - S.melt), C.TALL * S.melt, 0, 0.04 * S.melt)
  if inState() > C.MELT then
    for i = 1, #S.pieces do R.delete(S.pieces[i]) end
    for i = 1, #S.segs do R.delete(S.segs[i]) end
    R.delete(S.core)
    print("[symbiote] melted away")
    setState("dead")
  end
end

local function tickHost()
  if not alive(S.host) then print("[symbiote] host died") unbond(false) return end
  local hx, hy = pos(S.host)
  R.setPosition(S.core, hx, hy)              -- the core rides along, hidden
  local ready = prepare()
  -- fire: shakes and slows down, then the symbiote is pushed out
  if near(S.fires, hx, hy, C.FIRE) then
    S.fireT = S.fireT + S.dt
    shake(S.parts[random(1, #S.parts)].id, 10)
    if S.fireT > C.FIRE_OUT then unbond(true) return end
  elseif S.fireT > 0 then
    S.fireT = math.max(0, S.fireT - S.dt * 0.5)
  end
  -- loud noise: covers its ears, then the symbiote is pushed out
  if near(S.noises, hx, hy, C.NOISE) then
    S.noiseT = S.noiseT + S.dt
    coverEars()
    if S.noiseT > C.NOISE_OUT then unbond(true) return end
  elseif S.noiseT > 0 then
    S.noiseT = math.max(0, S.noiseT - S.dt * 0.5)
  end

  local st = S.state
  if st == "bonded" then
    if not ready then return end
    eyes(true, 0)                -- the eyes glow white
    if S.tick % 3 ~= 0 then return end
    local p = nearest(hx, hy, C.AGGRO, S.host)
    if yes(inNum("transform", 0)) or (p ~= 0 and inState() > 3 and random() < 0.03) then
      S.prey = p
      setState("transforming")
    elseif S.now - S.lastSwitch > 10 then
      S.lastSwitch = S.now
      if p ~= 0 and random() < C.SWITCH then print("[symbiote] wants a new body...") unbond(false) end
    end
  elseif st == "transforming" or st == "calming" then
    local k = clamp(inState() / C.MORPH, 0, 1)
    if st == "calming" then k = 1 - k end
    look(k)
    goo(k)
    eyes(true, clamp((k - 0.6) / 0.4, 0, 1))
    if st == "transforming" and random() < 0.35 then
      shake(S.parts[random(1, #S.parts)].id, 18)    -- the body jerks while it changes
    end
    if st == "transforming" and inState() >= C.MORPH then setState("monster") end
    if st == "calming" and inState() >= C.MORPH then
      restore()
      bodyShow(false)
      setState("bonded")
    end
  elseif st == "monster" then
    if inState() < 0.5 then look(1) end
    goo(1)
    eyes(true, 1)
    hunt()
    if inState() > C.MONSTER and not yes(inNum("transform", 0)) then
      S.grab = nil hideLines()
      setState("calming")
    end
  end
end

-- ---------- chip events (these replace the example's ones) ----------
function OnInit()
  math.randomseed(floor((env.systemTime() or 0) % 100000))
  S.now = env.time()
  S.last = S.now
  local cx, cy = camera.getPosition()
  request(C.JAR, cx or 0, (cy or 0) + 1, "jar")
  setState("spawning")
  print("[symbiote] a jar with something black inside...")
  print("[symbiote] direct API: " .. tostring(RAW ~= nil) ..
        "  missing: " .. ((#MISSING > 0) and table.concat(MISSING, ",") or "none"))
end

function OnSpawned(requestId, entities)
  local fine, err = pcall(onSpawned, requestId, entities)
  if not fine then print("[symbiote] ERROR in spawn: " .. tostring(err)) end
end
function OnActivated() end
function SYM_STATE() return S.state end

local function tick()
  S.now = env.time()
  S.dt = clamp(S.now - S.last, 0, 0.2)
  S.last = S.now
  S.tick = S.tick + 1
  if S.state == "dead" then return end
  scanStep()
  if S.tick % 3 == 0 then updateWebs() end
  local st = S.state
  if st == "spawning" then
    if S.core ~= 0 and #S.pieces >= C.PIECES and #S.segs >= C.SEGS then setState("jar") end
  elseif st == "jar" then tickJar()
  elseif st == "free" then tickFree()
  elseif st == "stunned" then tickStunned()
  elseif st == "melting" then tickMelting()
  elseif st == "bonded" or st == "transforming" or st == "monster" or st == "calming" then tickHost()
  end
end

local function heartbeat()
  local cx, cy = 0, 0
  if ok(S.core) then cx, cy = pos(S.core) end
  print(string.format("[symbiote] state=%s people=%d pieces=%d core=%.1f,%.1f",
    S.state, #S.people, #S.pieces, cx, cy))
end

function OnTick()
  local fine, err = pcall(tick)
  if not fine and S.now - S.lastErr > 2 then
    S.lastErr = S.now
    print("[symbiote] ERROR: " .. tostring(err))
  end
  if S.now - S.lastBeat > 4 then
    S.lastBeat = S.now
    pcall(heartbeat)
  end
end

local function cleanup()
  restore()
  for id in pairs(S.webs) do if ok(id) then R.freeze(id, false) end end
  S.webs = {}
end
function OnDeactivated() cleanup() end
function OnDestroy() cleanup() end
-- ======================== END OF SYMBIOTE ========================
