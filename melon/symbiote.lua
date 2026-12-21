-- ======================== BLACK SYMBIOTE ========================
-- Melon Playground Lua Chip. Paste ALL of this at the END of the
-- chip's code (below the example), then press the save button.
--
-- A black liquid lives in a glass jar. When the jar breaks it crawls
-- to the nearest person and slips inside. On its own it decides to
-- transform: black spreads from the chest, drops burst out and stick
-- to the body, the body grows 1.5x in pulses, big white eyes appear
-- (they never change). It chases people, shoots webs, stretches a
-- tendril arm to pull them in and eats their heads.
-- Fire: the host shakes and the symbiote is pushed out; burning
-- outside it melts. Loud noise: the host covers its ears, then the
-- symbiote is pushed out. Outside it lies still and shivers.
-- Rarely it changes body.
-- ===================================================================

-- ---------- SETTINGS ----------

local C = {
  JAR = "glass_jar",      -- the jar it lives in
  BLOB = "tennis_ball",   -- small object used as a liquid drop
  BLOB_MOD = "",          -- or the name of your own Mod Editor blob item
  BLOBS = 8,              -- drops in the liquid body
  BLOB_SIZE = 0.35,
  SEGS = 10,              -- tendril / web pieces (last 2 are the eyes)
  SEG_SIZE = 0.25,
  EYE_SIZE = 0.9,         -- big white eyes (they never change)
  CRAWL = 6,              -- crawling strength
  BOND = 1.2,             -- distance to enter a body
  SEEK = 40,              -- how far it looks for a host
  AGGRO = 14,             -- sees prey this far
  MORPH = 5,              -- seconds of transformation animation
  MONSTER = 25,           -- seconds before calming down
  GROW = 1.5,             -- size when transformed
  CHASE = 25,
  EAT = 2.0,
  GRAB = 9,               -- tendril arm reach
  WEB = 12,
  WEB_HOLD = 3,
  COOLDOWN = 2.5,
  FIRE = 4,               -- fire closer than this hurts it
  FIRE_OUT = 3,           -- seconds near fire before it leaves the body
  MELT = 3,               -- seconds to melt when burning outside
  NOISE = 8,
  NOISE_OUT = 6,          -- seconds of noise before it leaves the body
  STUN = 6,               -- seconds lying still after being pushed out
  SWITCH = 0.02,          -- chance every 10 s to change body (rare)
  SCAN_STEP = 8,          -- objects checked per tick (keeps the chip fast)
}
local PERSON = { "human", "living", "melon", "pumpkin", "corn", "apple",
                 "tomato", "robot", "cactus", "coral", "dragon", "person" }
local NOTPERSON = { "neon", "seed", "slice", "jar", "ball", "plate" }
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "firework", "minigun" }
local HEADS = { "head" }
local HANDS = { "hand", "arm" }

local S = {
  state = "spawning", t0 = 0, now = 0, dt = 0, last = 0,
  jar = nil, blobs = {}, segs = {}, pending = {},
  host = nil, parts = {}, prep = 1, head = nil, hands = {}, k = 0, cur = 1,
  people = {}, fires = {}, noises = {}, cache = {},
  ids = nil, n = 0, i = 1, np = {}, nf = {}, nn = {},
  prey = nil, grab = nil, webs = {}, lastAttack = -99, lastSwitch = 0,
  fireT = 0, noiseT = 0, avoid = 0, melt = 1, lastDebug = -99,
}

-- ---------- helpers ----------
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function valid(e) return e ~= nil and yes(e:isValid()) end
local function pos(e) local x, y = e:getPosition() return x or 0, y or 0 end
local function dist(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return math.sqrt(dx * dx + dy * dy) end
local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function has(name, list)
  for i = 1, #list do if string.find(name, list[i], 1, true) then return true end end
  return false
end
local function inNum(key, d)
  local t = inputs and inputs.num
  local v = t and t[key]
  if type(v) == "number" then return v end
  return d
end
local function idOf(e) return e and e._id or 0 end
local function massOf(e, d) local m = e:getMass() if type(m) ~= "number" or m <= 0 then return d end return m end
local function shake(e, a)
  if valid(e) then local m = massOf(e, 1) e:addForce((math.random() - 0.5) * a * m, (math.random() - 0.5) * a * m) end
end
local function alive(p)
  if not valid(p) then return false end
  local hp = p:getHealth()
  return type(hp) ~= "number" or hp > 0
end
local function setState(s)
  if s ~= S.state then print("[symbiote] " .. S.state .. " -> " .. s) end
  S.state = s
  S.t0 = S.now
end
local function inState() return S.now - S.t0 end

-- all parts of a body (two levels deep)
local function kids(e)
  local out = {}
  local list = e:getChildren()
  if type(list) ~= "table" then return out end
  for i = 1, #list do
    local c = list[i]
    if type(c) == "number" then c = Entity(c) end
    if c ~= nil then
      out[#out + 1] = c
      local sub = c:getChildren()
      if type(sub) == "table" then
        for j = 1, #sub do
          local s = sub[j]
          if type(s) == "number" then s = Entity(s) end
          if s ~= nil then out[#out + 1] = s end
        end
      end
    end
  end
  return out
end

-- ---------- world scanner: a few objects per tick ----------
-- "p" = person, "n" = noisy thing, "x" = other (remembered per object)
local function kindOf(e)
  local id = e._id
  local k = S.cache[id]
  if k then return k end
  local name = string.lower(e:getName() or "")
  k = "x"
  if has(name, NOISY) then
    k = "n"
  elseif has(name, PERSON) and not has(name, NOTPERSON) then
    local c = e:getChildren()
    if type(c) == "table" and #c >= 3 then k = "p" end
  end
  S.cache[id] = k
  return k
end

local function scanStep()
  if S.ids == nil then
    local ids = entity.all()
    if type(ids) ~= "table" then ids = {} end
    S.ids, S.n, S.i = ids, #ids, 1
    S.np, S.nf, S.nn = {}, {}, {}
  end
  for _ = 1, C.SCAN_STEP do
    if S.i > S.n then
      S.people, S.fires, S.noises = S.np, S.nf, S.nn
      S.ids = nil
      return
    end
    local e = Entity(S.ids[S.i])
    S.i = S.i + 1
    if valid(e) then
      local k = kindOf(e)
      if k == "p" then
        if alive(e) then S.np[#S.np + 1] = e end
      elseif k == "n" then
        local x, y = pos(e) S.nn[#S.nn + 1] = { x, y }
      end
      if yes(e:isOnFire()) then local x, y = pos(e) S.nf[#S.nf + 1] = { x, y } end
    end
  end
end

local function nearest(x, y, range, skip)
  local best, bd = nil, range
  for i = 1, #S.people do
    local p = S.people[i]
    if idOf(p) ~= skip and alive(p) then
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

-- ---------- BODY, HOST, TRANSFORMATION, ATTACKS ----------

-- ---------- spawning ----------
local function request(alias, x, y, kind)
  local id = spawn.create(alias, x, y)
  if id ~= nil then S.pending[id] = kind end
end

local function spawnBody(x, y)
  for i = 1, C.BLOBS do
    local bx, by = x + (math.random() - 0.5) * 0.1, y + (math.random() - 0.5) * 0.1
    if C.BLOB_MOD ~= "" then
      local id = spawn.createMod(C.BLOB_MOD, bx, by)
      if id ~= nil then S.pending[id] = "blob" end
    else
      request(C.BLOB, bx, by, "blob")
    end
  end
  for i = 1, C.SEGS do request(C.BLOB, x, y - 50, "seg") end
end

local function onSpawned(rid, list)
  local kind = S.pending[rid]
  S.pending[rid] = nil
  if list == nil or list[1] == nil then return end
  local e = list[1]
  if kind == "jar" then
    S.jar = e
    local x, y = pos(e)
    spawnBody(x, y)
  elseif kind == "blob" then
    e:setScale(C.BLOB_SIZE, C.BLOB_SIZE)
    e:setColor(0.02, 0.02, 0.03, 1)
    e:setCollisionEnabled(false)
    e:setGravityScale(0)
    S.blobs[#S.blobs + 1] = e
  elseif kind == "seg" then
    e:setScale(C.SEG_SIZE, C.SEG_SIZE)
    e:setColor(0.02, 0.02, 0.03, 1)
    e:setGravityScale(0)
    e:setVisible(false)
    e:setCollisionEnabled(false)
    e:freeze(true)
    S.segs[#S.segs + 1] = e
  end
end

-- ---------- liquid body ----------
local function center()
  local sx, sy, n = 0, 0, 0
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then local x, y = pos(b) sx, sy, n = sx + x, sy + y, n + 1 end
  end
  if n == 0 then return nil end
  return sx / n, sy / n
end

-- drops pull together and wobble, so it moves like a liquid
local function liquid(tx, ty, force, wobble)
  local cx, cy = center()
  if cx == nil then return end
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      local x, y = pos(b)
      local m = massOf(b, 0.1)
      local fx = (cx - x) * 8 + (math.random() - 0.5) * wobble
      local fy = (cy - y) * 8 + (math.random() - 0.5) * wobble
      if tx ~= nil then
        local d = dist(x, y, tx, ty)
        if d > 0.01 then fx, fy = fx + (tx - x) / d * force, fy + (ty - y) / d * force * 0.6 end
      end
      b:addForce(fx * m, fy * m)
    end
  end
end

local function bodyMode(free)   -- free = falls and collides; else floats as a puppet
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      b:freeze(not free)
      b:setCollisionEnabled(free)
      b:setGravityScale(free and 1 or 0)
    end
  end
end
local function bodyShow(on)
  for i = 1, #S.blobs do if valid(S.blobs[i]) then S.blobs[i]:setVisible(on) end end
end

-- ---------- lines (tendrils and webs) ----------
local function line(ax, ay, bx, by, wiggle, r, g, b)
  local n = C.SEGS - 2
  local len = dist(ax, ay, bx, by)
  local nx, ny = 0, 0
  if len > 0.001 then nx, ny = -(by - ay) / len, (bx - ax) / len end
  for i = 1, n do
    local s = S.segs[i]
    if valid(s) then
      local t = i / n
      local w = math.sin(t * math.pi) * math.sin(S.now * 12 + i) * wiggle
      s:setColor(r, g, b, 1)
      s:setVisible(true)
      s:setPosition(lerp(ax, bx, t) + nx * w, lerp(ay, by, t) + ny * w)
    end
  end
end
local function hideLines()
  for i = 1, C.SEGS - 2 do if valid(S.segs[i]) then S.segs[i]:setVisible(false) end end
end

-- ---------- big white eyes ----------
local function eyes(size)
  local e1, e2 = S.segs[C.SEGS], S.segs[C.SEGS - 1]
  if not (valid(e1) and valid(e2)) then return end
  if size <= 0.01 or not valid(S.head) then e1:setVisible(false) e2:setVisible(false) return end
  local x, y = pos(S.head)
  local s = C.EYE_SIZE * size
  local gap = 0.13 * C.GROW
  e1:setColor(1, 1, 1, 1) e2:setColor(1, 1, 1, 1)
  e1:setScale(s * 0.8, s) e2:setScale(s * 0.8, s)
  e1:setAngle(-25) e2:setAngle(25)
  e1:setPosition(x - gap, y + 0.05) e2:setPosition(x + gap, y + 0.05)
  e1:setVisible(true) e2:setVisible(true)
end

-- ---------- host ----------
local function bond(p)
  S.host, S.parts, S.prep, S.head, S.hands, S.k, S.cur = p, {}, 1, nil, {}, 0, 1
  S.top, S.topY = nil, nil
  local list = kids(p)
  list[#list + 1] = p
  for i = 1, #list do S.parts[i] = { e = list[i] } end
  bodyMode(false)
  bodyShow(false)
  S.lastSwitch = S.now
  print("[symbiote] entered a body")
end

-- learns the body a few parts per tick (colour, size, head, hands)
local function prepare()
  local hx, hy = pos(S.host)
  for _ = 1, 3 do
    local p = S.parts[S.prep]
    if p == nil then break end
    S.prep = S.prep + 1
    if valid(p.e) then
      local r, g, b, a = p.e:getColor()
      local sx, sy = p.e:getScale()
      local x, y = pos(p.e)
      p.r, p.g, p.b, p.a = r or 1, g or 1, b or 1, a or 1
      p.sx, p.sy = sx or 1, sy or 1
      p.d = dist(hx, hy, x, y)
      p.y = y
      local name = string.lower(p.e:getName() or "")
      if has(name, HEADS) then S.head = p.e end
      if has(name, HANDS) then S.hands[#S.hands + 1] = p.e end
      if S.topY == nil or y > S.topY then S.top, S.topY = p.e, y end
    end
  end
  if S.prep > #S.parts then
    if S.head == nil then S.head = S.top end   -- no part called "head": use the highest one
    return true
  end
  return false
end

-- the look at progress k (0 = human, 1 = monster). Updates 4 parts per tick.
local function look(k)
  local maxD = 0.01
  for i = 1, #S.parts do local d = S.parts[i].d if d and d > maxD then maxD = d end end
  for _ = 1, 4 do
    local p = S.parts[S.cur]
    S.cur = S.cur % #S.parts + 1
    if p and p.d and valid(p.e) then
      -- black spreads from the chest outward
      local c = clamp((k - 0.1) * 1.8 - (p.d / maxD) * 0.6, 0, 1)
      p.e:setColor(lerp(p.r, 0.03, c), lerp(p.g, 0.03, c), lerp(p.b, 0.05, c), p.a)
      -- grows in heaving pulses, bulkier than tall
      local g = clamp((k - 0.3) / 0.7, 0, 1)
      local pulse = math.sin(S.now * 18 + p.d * 6) * 0.08 * g * (1 - g) * 4
      local s = lerp(1, C.GROW, g) + pulse
      p.e:setScale(p.sx * s * lerp(1, 1.1, g), p.sy * s)
    end
  end
end

-- drops stick to the body as bumps and spikes: the shape changes
local function goo(k)
  local n = #S.parts
  if n == 0 then return end
  local hx, hy = pos(S.host)
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      if k <= 0 then b:setVisible(false)
      else
        local p = S.parts[(i * 3) % n + 1]
        local x, y = hx, hy
        if p and valid(p.e) then x, y = pos(p.e) end
        -- first the drops burst out and swirl around, then they settle on the body
        local swirl = clamp(1 - k * 2.5, 0, 1)
        local a = S.now * 6 + i
        local r = swirl * 1.2 + 0.12
        b:setVisible(true)
        b:setScale(C.BLOB_SIZE * lerp(0.6, 1.2, k), C.BLOB_SIZE * lerp(0.6, 1.5, k))
        b:setPosition(lerp(x, hx, swirl) + math.cos(a) * r, lerp(y, hy, swirl) + math.sin(a) * r)
      end
    end
  end
end

local function unbond(stunned)
  if S.host ~= nil then
    for i = 1, #S.parts do
      local p = S.parts[i]
      if p.d and valid(p.e) then p.e:setColor(p.r, p.g, p.b, p.a) p.e:setScale(p.sx, p.sy) end
    end
    local x, y = pos(S.host)
    S.avoid = idOf(S.host)
    bodyShow(true)
    for i = 1, #S.blobs do
      local b = S.blobs[i]
      if valid(b) then
        b:setScale(C.BLOB_SIZE, C.BLOB_SIZE)
        b:setPosition(x + (math.random() - 0.5) * 0.4, y + 0.3)
      end
    end
    bodyMode(true)
  end
  eyes(0)
  hideLines()
  S.host, S.parts, S.head, S.top, S.topY, S.hands = nil, {}, nil, nil, nil, {}
  S.prey, S.grab, S.fireT, S.noiseT, S.k = nil, nil, 0, 0, 0
  setState(stunned and "stunned" or "free")
end

local function coverEars()
  if not valid(S.head) then return end
  local hx, hy = pos(S.head)
  for i = 1, #S.hands do
    local h = S.hands[i]
    if valid(h) then
      local x, y = pos(h)
      local m = massOf(h, 0.5)
      h:addForce((hx - x) * 30 * m, (hy - y) * 30 * m)
    end
  end
end

-- ---------- attacks ----------
local function eat(t)
  local list = kids(t)
  local head = nil
  for i = 1, #list do
    if has(string.lower(list[i]:getName() or ""), HEADS) then head = list[i] end
  end
  if head ~= nil then head:delete() else t:delete() end
  print("[symbiote] ate someone")
end

local function web(t)
  local hx, hy = pos(valid(S.head) and S.head or S.host)
  local tx, ty = pos(t)
  S.webs[idOf(t)] = { e = t, untill = S.now + C.WEB_HOLD }
  t:freeze(true)
  line(hx, hy, tx, ty, 0.05, 0.95, 0.95, 0.95)
  print("[symbiote] web!")
end

local function updateWebs()
  for id, w in pairs(S.webs) do
    if S.now >= w.untill or not valid(w.e) then
      if valid(w.e) then w.e:freeze(false) end
      S.webs[id] = nil
    end
  end
end

local function hunt()
  local hx, hy = pos(S.host)
  if S.prey == nil or not alive(S.prey) then S.prey = nearest(hx, hy, C.AGGRO * 1.5, idOf(S.host)) end
  local ax, ay = pos(valid(S.head) and S.head or S.host)
  -- tendril arm pulling someone in
  if S.grab ~= nil then
    local t = S.grab.t
    if not alive(t) then S.grab = nil hideLines() return end
    local tx, ty = pos(t)
    line(ax, ay, tx, ty, 0.25, 0.02, 0.02, 0.03)
    local m = massOf(t, 5)
    t:addForce((ax - tx) * 6 * m, (ay - ty) * 6 * m)
    if dist(ax, ay, tx, ty) < C.EAT then
      eat(t) S.grab, S.prey, S.lastAttack = nil, nil, S.now hideLines()
    elseif S.now - S.grab.start > 3 then
      S.grab = nil hideLines()
    end
    return
  end
  if S.prey == nil then return end
  local px, py = pos(S.prey)
  local d = dist(hx, hy, px, py)
  local slow = (S.fireT > 0) and 0.3 or 1
  S.host:addForce(clamp(px - hx, -1, 1) * C.CHASE * massOf(S.host, 10) * slow, 0)
  if d < C.EAT then eat(S.prey) S.prey, S.lastAttack = nil, S.now return end
  if S.now - S.lastAttack < C.COOLDOWN then
    if S.now - S.lastAttack > 0.4 then hideLines() end
    return
  end
  local roll = math.random()
  if d < C.GRAB and roll < 0.6 then
    S.grab, S.lastAttack = { t = S.prey, start = S.now }, S.now
    print("[symbiote] tendril grab!")
  elseif d < C.WEB and roll < 0.9 then
    web(S.prey) S.lastAttack = S.now
  end
end

-- ---------- THE MIND ----------

local function tickJar()
  local jx, jy = 0, 0
  local broken = not valid(S.jar)
  if not broken then
    jx, jy = pos(S.jar)
    local hp = S.jar:getHealth()
    if type(hp) == "number" and hp <= 0 then broken = true end
  end
  if yes(inNum("release", 0)) then broken = true end
  if broken then
    print("[symbiote] the jar broke!")
    bodyMode(true)
    setState("free")
    return
  end
  -- squirms inside the jar
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      local a = S.now * 1.7 + i * 0.9
      b:setPosition(jx + math.sin(a) * 0.045 + math.sin(S.now * 5 + i) * 0.01,
                    jy - 0.06 + math.abs(math.cos(a * 1.3)) * 0.07)
      b:setVelocity(0, 0)
    end
  end
end

local function burning()
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) and yes(b:isOnFire()) then return true end
  end
  local cx, cy = center()
  return cx ~= nil and near(S.fires, cx, cy, 0.6)
end

local function tickFree()
  if burning() then setState("melting") return end
  local cx, cy = center()
  if cx == nil then setState("dead") return end
  local skip = (inState() < 8) and S.avoid or 0
  local p, d = nearest(cx, cy, C.SEEK, skip)
  if p == nil and skip ~= 0 then p, d = nearest(cx, cy, C.SEEK, 0) end
  if p ~= nil then
    local px, py = pos(p)
    liquid(px, py, C.CRAWL, 4)
    if d < C.BOND then bond(p) setState("bonded") end
  else
    liquid(nil, nil, 0, 4)
  end
end

local function tickStunned()
  if burning() then setState("melting") return end
  for i = 1, #S.blobs do shake(S.blobs[i], 3) end
  liquid(nil, nil, 0, 1)
  if inState() > C.STUN then setState("free") end
end

local function tickMelting()
  S.melt = S.melt - S.dt / C.MELT
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      b:setScale(C.BLOB_SIZE * math.max(S.melt, 0.05) * 1.3, C.BLOB_SIZE * math.max(S.melt, 0.02))
      shake(b, 6)
    end
  end
  if inState() > C.MELT then
    for i = 1, #S.blobs do if valid(S.blobs[i]) then S.blobs[i]:delete() end end
    for i = 1, #S.segs do if valid(S.segs[i]) then S.segs[i]:delete() end end
    print("[symbiote] melted away")
    setState("dead")
  end
end

local function tickHost()
  if not alive(S.host) then print("[symbiote] host died") unbond(false) return end
  local hx, hy = pos(S.host)
  -- fire: slows down, shakes, then the symbiote is pushed out
  if near(S.fires, hx, hy, C.FIRE) then
    S.fireT = S.fireT + S.dt
    if #S.parts > 0 then
      for _ = 1, 3 do shake(S.parts[math.random(1, #S.parts)].e, 10) end
    end
    if S.fireT > C.FIRE_OUT then unbond(true) return end
  else
    S.fireT = math.max(0, S.fireT - S.dt * 0.5)
  end
  -- loud noise: covers ears, then the symbiote is pushed out
  if near(S.noises, hx, hy, C.NOISE) then
    S.noiseT = S.noiseT + S.dt
    coverEars()
    if S.noiseT > C.NOISE_OUT then unbond(true) return end
  else
    S.noiseT = math.max(0, S.noiseT - S.dt * 0.5)
  end

  local st = S.state
  if st == "bonded" then
    if not prepare() then return end
    local p = nearest(hx, hy, C.AGGRO, idOf(S.host))
    if yes(inNum("transform", 0)) or (p ~= nil and inState() > 3 and math.random() < 0.01) then
      S.prey = p
      setState("transforming")
    elseif S.now - S.lastSwitch > 10 then
      S.lastSwitch = S.now
      if p ~= nil and math.random() < C.SWITCH then print("[symbiote] wants a new body...") unbond(false) end
    end
  elseif st == "transforming" or st == "calming" then
    local k = clamp(inState() / C.MORPH, 0, 1)
    if st == "calming" then k = 1 - k end
    S.k = k
    look(k)
    goo(k)
    eyes(clamp((k - 0.6) / 0.4, 0, 1))
    -- the body jerks while it changes
    if st == "transforming" and #S.parts > 0 and math.random() < 0.35 then
      shake(S.parts[math.random(1, #S.parts)].e, 18)
    end
    if st == "transforming" and inState() >= C.MORPH then setState("monster") end
    if st == "calming" and inState() >= C.MORPH then goo(0) eyes(0) setState("bonded") end
  elseif st == "monster" then
    goo(1)
    eyes(1)
    hunt()
    if inState() > C.MONSTER and not yes(inNum("transform", 0)) then
      S.grab = nil hideLines()
      setState("calming")
    end
  end
end

local function debugNames()
  local cx, cy = camera.getPosition()
  local ids = entity.all()
  local shown = 0
  for i = 1, #ids do
    local e = Entity(ids[i])
    local x, y = pos(e)
    if dist(cx or 0, cy or 0, x, y) < 6 and shown < 15 then
      shown = shown + 1
      print(tostring(e:getName()) .. "  type=" .. kindOf(e))
    end
  end
end

-- ---------- chip events (these replace the example's ones) ----------
function OnInit()
  math.randomseed(math.floor((env.systemTime() or 0) % 100000))
  S.now = env.time()
  S.last = S.now
  local cx, cy = camera.getPosition()
  request(C.JAR, cx or 0, (cy or 0) + 1, "jar")
  setState("spawning")
  print("[symbiote] a jar with something black inside...")
end

function OnSpawned(requestId, entities) onSpawned(requestId, entities) end
function OnActivated() end

function OnTick()
  S.now = env.time()
  S.dt = clamp(S.now - S.last, 0, 0.2)
  S.last = S.now
  scanStep()
  updateWebs()
  if yes(inNum("debug", 0)) and S.now - S.lastDebug > 5 then S.lastDebug = S.now debugNames() end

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
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and valid(p.e) then p.e:setColor(p.r, p.g, p.b, p.a) p.e:setScale(p.sx, p.sy) end
  end
  for _, w in pairs(S.webs) do if valid(w.e) then w.e:freeze(false) end end
  S.webs = {}
end
function OnDeactivated() cleanup() end
function OnDestroy() cleanup() end
-- ======================== END OF SYMBIOTE ========================
