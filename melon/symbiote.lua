-- ======================== BLACK SYMBIOTE ========================
-- Melon Playground Lua Chip. Paste ALL of this at the END of the
-- chip's code (below the example), then press the save button.
--
-- A black liquid lives in a glass jar. When the jar breaks it crawls
-- to the nearest person and slips inside; their eyes start to glow
-- white. On its own it decides to transform: black spreads from the
-- chest, drops burst out and stick to the body, the body grows 1.5x in
-- pulses, big white eyes appear (they never change). It chases people,
-- shoots webs, stretches a tendril arm to pull them in and eats heads.
-- Fire: the host shakes and the symbiote is pushed out; burning
-- outside it melts. Loud noise: the host covers its ears, then the
-- symbiote is pushed out. Outside it lies still and shivers.
-- Rarely it changes body.
--
-- The liquid is moved by the chip itself (no physics), so nobody can
-- pick it up and it stays inside the jar. The code is written to stay
-- under the chip's per-tick instruction limit.
-- At start the console lists what is near the camera: if it does not
-- go to people, send a screenshot of that list.
-- ===================================================================

-- ---------- SETTINGS ----------
local C = {
  JAR = "glass_jar",       -- the jar it lives in
  BLOB = "plastic_plate",  -- resizable plate, tinted black = one drop of liquid
  BLOB_MOD = "",           -- or the name of your own Mod Editor blob item
  BLOBS = 9,               -- drops in the liquid body
  JAR_DROP = 0.13,         -- drop size inside the jar
  DROP = 0.28,             -- drop size outside
  SEGS = 10,               -- tendril / web pieces (last 2 are the eyes)
  SEG_SIZE = 0.2,
  EYE_W = 0.32,            -- big eye shape (they never change)
  EYE_H = 0.5,
  GLOW = 0.12,             -- small glowing eyes while hiding inside
  CRAWL_SPEED = 2.5,       -- how fast the liquid crawls (units per second)
  BOND = 0.5,              -- distance to slip into a body
  SEEK = 40,               -- how far it looks for a host
  AGGRO = 14,              -- sees prey this far
  MORPH = 5,               -- seconds of transformation animation
  MONSTER = 25,            -- seconds before calming down
  GROW = 1.5,              -- size when transformed
  CHASE = 25,
  EAT = 2.0,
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
  SCAN_STEP = 3,           -- objects checked per scan tick
  DRAW_STEP = 2,           -- drops moved per tick
}

-- names of people (lower case pieces). Melon people are called "Melon",
-- "Pumpkin", "Corn" ... in the game.
local PERSON = { "melon", "pumpkin", "corn", "apple", "tomato", "robot",
                 "cactus", "coral", "dragon", "human", "living", "person" }
local NOTPERSON = { "neon", "seed", "slice", "jar", "ball", "plate", "juice",
                    "flag", "tree", "cooler", "light", "watermelon" }
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "firework",
                "minigun", "synthesizer", "guitar", "piano" }
local LIMBS = { "head", "hand", "arm", "leg", "body", "foot", "torso" }

-- the game's own entity functions, called directly by id (much cheaper)
local R = __entity_raw
if R == nil then
  R = setmetatable({}, { __index = function(_, k)
    return function(id, ...) local e = Entity(id) return e[k](e, ...) end
  end })
end

local S = {
  state = "spawning", t0 = 0, now = 0, dt = 0, last = 0, tick = 0,
  jar = 0, jx = 0, jy = 0, blobs = {}, segs = {}, pending = {}, mine = {},
  cx = 0, cy = 0, melt = 1,
  host = 0, parts = {}, known = {}, prep = 1, ready = false, head = 0, hands = {},
  top = 0, topY = nil, maxD = 0.01, k = 0, cur = 1,
  people = {}, fires = {}, noises = {}, cache = {}, eaten = {},
  ids = nil, n = 0, i = 1, np = {}, nf = {}, nn = {}, collect = 0,
  prey = 0, grab = nil, webs = {}, lastAttack = -99, lastSwitch = 0,
  fireT = 0, noiseT = 0, avoid = 0, diag = 8, passes = 0,
  bi = 1, gi = 1, eyeKey = nil, glowT = 0, dirx = 0,
}

-- ---------- helpers ----------
local sin, cos, abs, random, floor = math.sin, math.cos, math.abs, math.random, math.floor
local function ok(id)
  if id == nil or id == 0 then return false end
  local v = R.isValid(id)
  return v == true or v == 1
end
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function pos(id) local x, y = R.getPosition(id) return x or 0, y or 0 end
local function dist(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return math.sqrt(dx * dx + dy * dy) end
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
local function height(id)
  local x1, y1, x2, y2 = R.getFullBounds(id)
  if type(y1) == "number" and type(y2) == "number" then return y2 - y1 end
  return 0
end
local function feet(id)          -- the lowest point of a body (to crawl along the ground)
  local x, y = pos(id)
  local x1, y1 = R.getFullBounds(id)
  if type(y1) == "number" and y1 < y then return x, y1 + 0.05 end
  return x, y
end
-- all parts of a body (two levels deep)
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

-- ---------- world scanner: a few objects every other tick ----------
-- "p" = person, "n" = noisy thing, "x" = other (remembered per object)
local function kindOf(id)
  local k = S.cache[id]
  if k then return k end
  k = "x"
  if not S.mine[id] then
    local name = lname(id)
    if has(name, NOISY) then
      k = "n"
    elseif has(name, PERSON) and not has(name, NOTPERSON) then
      if #childIds(id) >= 3 or height(id) >= 0.9 then k = "p" end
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
    S.np, S.nf, S.nn = {}, {}, {}
  end
  local camx, camy = 0, 0
  if S.diag > 0 then camx, camy = camera.getPosition() camx, camy = camx or 0, camy or 0 end
  local hx, hy
  if S.collect > 0 and ok(S.host) then hx, hy = pos(S.host) end
  for _ = 1, C.SCAN_STEP do
    if S.i > S.n then
      S.people, S.fires, S.noises = S.np, S.nf, S.nn
      S.ids = nil
      S.passes = S.passes + 1
      if S.collect > 0 then S.collect = S.collect - 1 end
      if S.passes == 1 then
        print("[symbiote] people found: " .. #S.people)
        S.diag = 0
      end
      return
    end
    local id = S.ids[S.i]
    if type(id) == "table" then id = id._id end
    S.i = S.i + 1
    if ok(id) then
      local k = kindOf(id)
      local x, y = pos(id)
      if k == "p" then
        if alive(id) then S.np[#S.np + 1] = id end
      elseif k == "n" then
        S.nn[#S.nn + 1] = { x, y }
      end
      if yes(R.isOnFire(id)) then S.nf[#S.nf + 1] = { x, y } end
      -- a body whose limbs are separate objects: collect the limbs near the host
      if hx ~= nil and not S.mine[id] and not S.known[id] and dist(x, y, hx, hy) < 1.3 then
        local name = lname(id)
        if has(name, PERSON) or has(name, LIMBS) then addPart(id) end
      end
      -- start-up list of what is near the camera
      if S.diag > 0 and dist(x, y, camx, camy) < 6 then
        S.diag = S.diag - 1
        print("  near: " .. tostring(R.getName(id)) .. " kids=" .. #childIds(id) ..
              " h=" .. string.format("%.2f", height(id)) .. " type=" .. k)
      end
    end
  end
end

local function nearest(x, y, range, skip)
  local best, bd = 0, range
  for i = 1, #S.people do
    local p = S.people[i]
    if p ~= skip and alive(p) then
      local px, py = pos(p)
      local d = dist(x, y, px, py)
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
  for _ = 1, C.BLOBS do
    if C.BLOB_MOD ~= "" then
      local id = spawn.createMod(C.BLOB_MOD, x, y)
      if id ~= nil then S.pending[id] = "blob" end
    else
      request(C.BLOB, x, y, "blob")
    end
  end
  for _ = 1, C.SEGS do request(C.BLOB, x, y - 50, "seg") end
end

-- drops and pieces are puppets: no gravity, no collision, can't be grabbed
local function puppet(id)
  R.freeze(id, true)
  R.setCollisionEnabled(id, false)
  R.setGravityScale(id, 0)
  R.setDraggable(id, false)
end

local function onSpawned(rid, list)
  local kind = S.pending[rid]
  S.pending[rid] = nil
  if list == nil or list[1] == nil then return end
  local ids = {}
  for i = 1, #list do
    local v = list[i]
    if type(v) == "table" then v = v._id end
    ids[i] = v
    S.mine[v] = true
  end
  local id = ids[1]
  if kind == "jar" then
    S.jar = id
    S.jx, S.jy = pos(id)
    spawnBody(S.jx, S.jy)
  elseif kind == "blob" then
    puppet(id)
    R.setScale(id, C.JAR_DROP, C.JAR_DROP)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    S.blobs[#S.blobs + 1] = id
    if #S.blobs == 1 then
      local r, g, b = R.getColor(id)
      local sx = R.getScale(id)
      print("[symbiote] drop check: colour " .. tostring(r) .. " " .. tostring(g) .. " " .. tostring(b) ..
            "  scale " .. tostring(sx))
    end
  elseif kind == "seg" then
    puppet(id)
    R.setScale(id, C.SEG_SIZE, C.SEG_SIZE)
    R.setColor(id, 0.02, 0.02, 0.03, 1)
    R.setVisible(id, false)
    S.segs[#S.segs + 1] = id
  end
end

-- ---------- the liquid body ----------
local function bodyShow(on)
  for i = 1, #S.blobs do R.setVisible(S.blobs[i], on) end
end

-- mode: "jar" (swirls inside the jar), "crawl" (flat puddle that ripples),
-- "shiver" (lies still and trembles). Moves a few drops per tick.
local function drawBody(mode)
  local n = #S.blobs
  if n < 2 then return end
  local now = S.now
  for _ = 1, C.DRAW_STEP do
    local i = S.bi
    S.bi = S.bi % n + 1
    local id = S.blobs[i]
    local a = now * 1.7 + i * 0.9
    local x, y, s
    if mode == "jar" then
      x = S.jx + sin(a) * 0.045 + sin(now * 5 + i) * 0.008
      y = S.jy - 0.07 + abs(cos(a * 1.3)) * 0.06
      s = C.JAR_DROP
    else
      local t = (i - 1) / (n - 1) - 0.5
      local at = abs(t)
      x = S.cx + t * (0.45 + sin(now * 3) * 0.05) + sin(now * 4 + i) * 0.04 + S.dirx * (0.5 - at) * 0.15
      y = S.cy + abs(sin(now * 5 + i * 1.3)) * 0.07 * (1 - at)
      s = C.DROP * S.melt
      if mode == "shiver" then
        x = x + (random() - 0.5) * 0.04
        y = y + (random() - 0.5) * 0.02
      end
    end
    R.setPosition(id, x, y)
    R.setAngle(id, sin(a) * 40 + i * 37)
    R.setScale(id, s * (1 + sin(a * 2) * 0.15), s * (0.8 + cos(a * 2) * 0.15))
  end
end

-- ---------- lines (tendrils and webs) ----------
local function line(ax, ay, bx, by, wiggle)
  local n = C.SEGS - 2
  local len = dist(ax, ay, bx, by)
  local nx, ny = 0, 0
  if len > 0.001 then nx, ny = -(by - ay) / len, (bx - ax) / len end
  for i = 1, n do
    local t = i / n
    local w = sin(t * 3.1416) * sin(S.now * 12 + i) * wiggle
    R.setPosition(S.segs[i], ax + (bx - ax) * t + nx * w, ay + (by - ay) * t + ny * w)
  end
end
local function showLine(r, g, b)
  for i = 1, C.SEGS - 2 do
    local id = S.segs[i]
    R.setColor(id, r, g, b, 1)
    R.setVisible(id, true)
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
  local gap = 0.07 + (0.11 * C.GROW - 0.07) * big
  R.setPosition(e1, x - gap, y + 0.04)
  R.setPosition(e2, x + gap, y + 0.04)
  -- shape and glow change rarely: only redo them when needed
  local key = floor(big * 20)
  local pulse = big < 0.5 and S.now - S.glowT > 0.15
  if key ~= S.eyeKey or pulse then
    S.eyeKey, S.glowT = key, S.now
    local w = lerp(C.GLOW, C.EYE_W, big)
    local h = lerp(C.GLOW, C.EYE_H, big)
    local glow = 1
    if big < 0.5 then glow = 0.65 + sin(S.now * 4) * 0.35 end   -- glowing pulse
    R.setColor(e1, 1, 1, 1, glow) R.setColor(e2, 1, 1, 1, glow)
    R.setScale(e1, w, h) R.setScale(e2, w, h)
    R.setAngle(e1, -25 * big) R.setAngle(e2, 25 * big)
    R.setVisible(e1, true) R.setVisible(e2, true)
  end
end

-- ---------- host ----------
local function bond(p)
  S.host, S.parts, S.known, S.prep, S.ready = p, {}, {}, 1, false
  S.head, S.top, S.topY, S.hands, S.k, S.cur = 0, 0, nil, {}, 0, 1
  addPart(p)
  local list = bodyIds(p)
  for i = 1, #list do addPart(list[i]) end
  S.collect = (#list < 3) and 2 or 0     -- limbs are separate objects: gather them nearby
  bodyShow(false)
  S.lastSwitch = S.now
  print("[symbiote] entered " .. tostring(R.getName(p)) .. " (" .. #S.parts .. " parts)")
end

-- learns the body a few parts per tick (colour, size, head, hands)
local function prepare()
  if S.ready then return true end
  local hx, hy = pos(S.host)
  for _ = 1, 2 do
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
      if string.find(name, "head", 1, true) then S.head = id end
      if string.find(name, "hand", 1, true) or string.find(name, "arm", 1, true) then S.hands[#S.hands + 1] = id end
      if S.topY == nil or y > S.topY then S.top, S.topY = id, y end
    end
  end
  if S.prep > #S.parts then
    S.maxD = 0.01
    for i = 1, #S.parts do local d = S.parts[i].d if d and d > S.maxD then S.maxD = d end end
    if S.head == 0 then S.head = S.top end   -- no part called "head": the highest one
    if S.head == 0 then S.head = S.host end
    S.ready = true
  end
  return S.ready
end

-- the look at progress k (0 = person, 1 = monster). Updates 3 parts per tick.
local function look(k)
  local n = #S.parts
  if n == 0 then return end
  local g = clamp((k - 0.3) / 0.7, 0, 1)
  for _ = 1, 3 do
    local p = S.parts[S.cur]
    S.cur = S.cur % n + 1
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

-- drops burst out, swirl, then stick to the body as bumps: the shape changes
local function goo(k)
  local n, nb = #S.parts, #S.blobs
  if nb == 0 or n == 0 then return end
  local hx, hy = pos(S.host)
  local swirl = clamp(1 - k * 2.5, 0, 1)
  for _ = 1, C.DRAW_STEP do
    local i = S.gi
    S.gi = S.gi % nb + 1
    local id = S.blobs[i]
    local p = S.parts[(i * 3) % n + 1]
    local x, y = pos(p.id)
    local a = S.now * 6 + i
    local r = swirl * 1.2 + 0.1
    R.setPosition(id, x + (hx - x) * swirl + cos(a) * r, y + (hy - y) * swirl + sin(a) * r)
    R.setAngle(id, a * 30)
    R.setScale(id, C.DROP * (0.5 + 0.4 * k), C.DROP * (0.5 + 0.7 * k))
  end
end

local function restore()
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and ok(p.id) then R.setColor(p.id, p.r, p.g, p.b, p.a) R.setScale(p.id, p.sx, p.sy) end
  end
end

local function unbond(stunned)
  if S.host ~= 0 then
    restore()
    S.cx, S.cy = feet(S.host)
    S.avoid = S.host
    bodyShow(true)
  end
  eyes(false, 0)
  hideLines()
  S.host, S.parts, S.known, S.ready, S.head, S.top, S.topY, S.hands = 0, {}, {}, false, 0, 0, nil, {}
  S.prey, S.grab, S.fireT, S.noiseT, S.k = 0, nil, 0, 0, 0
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
  local list = bodyIds(t)
  local head = 0
  for i = 1, #list do
    if string.find(lname(list[i]), "head", 1, true) then head = list[i] end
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
  line(hx, hy, tx, ty, 0.05)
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
    line(ax, ay, tx, ty, 0.25)
    local m = massOf(t, 5)
    R.addForce(t, (ax - tx) * 6 * m, (ay - ty) * 6 * m)
    if dist(ax, ay, tx, ty) < C.EAT then
      eat(t) S.grab, S.prey, S.lastAttack = nil, 0, S.now hideLines()
    elseif S.now - S.grab.start > 3 then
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
    if since > 0.4 and since < 0.5 then hideLines() end   -- the web line fades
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
    S.cx, S.cy = S.jx, S.jy - 0.1
    setState("free")
    return
  end
  drawBody("jar")
end

local function burning()
  if near(S.fires, S.cx, S.cy, 0.8) then return true end
  local b = S.blobs[1]
  return b ~= nil and yes(R.isOnFire(b))
end

local function tickFree()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  local skip = (inState() < 8) and S.avoid or 0
  local p = nearest(S.cx, S.cy, C.SEEK, skip)
  if p == 0 and skip ~= 0 then p = nearest(S.cx, S.cy, C.SEEK, 0) end
  S.dirx = 0
  if p ~= 0 then
    local tx, ty = feet(p)
    local d = dist(S.cx, S.cy, tx, ty)
    if d < C.BOND then
      bond(p)
      setState("bonded")
      return
    end
    -- surges forward in little waves, like something alive
    local step = math.min(d, C.CRAWL_SPEED * S.dt) * (0.6 + abs(sin(S.now * 6)) * 0.8)
    S.cx = S.cx + (tx - S.cx) / d * step
    S.cy = S.cy + (ty - S.cy) / d * step
    S.dirx = (tx > S.cx) and 1 or -1
  end
  drawBody("crawl")
end

local function tickStunned()
  if S.tick % 4 == 0 and burning() then setState("melting") return end
  drawBody("shiver")
  if inState() > C.STUN then setState("free") end
end

local function tickMelting()
  S.melt = math.max(0.05, S.melt - S.dt / C.MELT)
  drawBody("shiver")
  if inState() > C.MELT then
    for i = 1, #S.blobs do R.delete(S.blobs[i]) end
    for i = 1, #S.segs do R.delete(S.segs[i]) end
    print("[symbiote] melted away")
    setState("dead")
  end
end

local function tickHost()
  if not alive(S.host) then print("[symbiote] host died") unbond(false) return end
  local hx, hy = pos(S.host)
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
    S.k = k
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
    if inState() < 1 then look(1) end   -- settle the final look over a few ticks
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
end

function OnSpawned(requestId, entities) onSpawned(requestId, entities) end
function OnActivated() end
function SYM_STATE() return S.state end

function OnTick()
  S.now = env.time()
  S.dt = clamp(S.now - S.last, 0, 0.2)
  S.last = S.now
  S.tick = S.tick + 1
  -- the world is scanned on even ticks, the body is animated on every tick
  if S.tick % 2 == 0 then scanStep() updateWebs() end
  local st = S.state
  if st == "spawning" then
    if #S.blobs >= C.BLOBS and #S.segs >= C.SEGS then setState("jar") end
  elseif st == "jar" then tickJar()
  elseif st == "free" then tickFree()
  elseif st == "stunned" then tickStunned()
  elseif st == "melting" then tickMelting()
  elseif st == "bonded" or st == "transforming" or st == "monster" or st == "calming" then tickHost()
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
