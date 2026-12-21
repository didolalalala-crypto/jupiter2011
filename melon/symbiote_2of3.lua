-- ==================== BLACK SYMBIOTE  PART 2 / 3 ====================
-- Liquid body, host, transformation animation and attacks.
-- =====================================================================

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
-- ==================== END OF PART 2 ====================
