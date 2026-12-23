---------------------------------------------------------------- the crystal of knowledge
-- A diamond with a question mark, circled by seven symbols: fire, gear, eye, book, heart, star, bolt.
local CR = {parts = {}}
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

---------------------------------------------------------------- the explosion
-- Looks like the shock wave of the nuclear bomb: a flash, a ring that races over the whole map, dust on
-- the ground and a mushroom cloud. It hurts nobody. Whoever it passes through wakes up.
local BL = {list = {}, r = 0}
local function piece(o)
  o.a, o.rot, o.t = o.a or 1, o.rot or 0, 0
  BL.list[#BL.list + 1] = o
  P.put(o)
  return o
end
function BL.start(x, y)
  BL.x, BL.y, BL.g, BL.t, BL.r, BL.on = x, y, W.groundAt(x), 0, 0, true
  BL.max = CFG.WORLD_R * 2 + 12
  for i = 0, 2 do piece({kind = "flash", x = x, y = y, w = 1, h = 1, rot = i * 30, z = 80 + i, c = i == 1 and {1, 0.95, 0.75} or {1, 1, 1}}) end
  local n = W.fancy == false and 16 or CFG.DETAIL >= 2 and 36 or 24
  for i = 0, n - 1 do piece({kind = "ring", x = x, y = y, w = 0.5, h = 0.5, an = i * 2 * math.pi / n, n = n, late = 0, z = 75, c = {0.92, 0.97, 1}}) end
  if CFG.DETAIL >= 2 then for i = 0, 23 do piece({kind = "ring", x = x, y = y, w = 0.4, h = 0.4, an = i * 2 * math.pi / 24, n = 24, late = 0.16, z = 74, c = {1, 0.72, 0.35}}) end end
  local turns = (CFG.DETAIL >= 2 and W.fancy ~= false) and 1 or 0      -- every puff is two squares, one of them turned: that looks round
  for q = 0, turns do
    for s = -1, 1, 2 do for i = 0, 4 do piece({kind = "dust", x = x, y = BL.g + 0.3, w = 0.5, h = 0.5, s = s, i = i, q = q, z = 72, c = {0.80, 0.74, 0.64}, a = 0}) end end
  end
  for q = 0, W.fancy == false and 0 or 1 do
    for i = 0, 5 do piece({kind = "stem", x = x, y = BL.g, w = 1, h = 1, i = i, q = q, rot = i * 23 + q * 45, z = 66, c = {1, 0.75, 0.35}, a = 0}) end
    for i = 0, 11 do piece({kind = "cap", x = x, y = BL.g, w = 1, h = 1, i = i, q = q, rot = i * 37 + q * 45, z = 67 + i % 3, c = {1, 0.70, 0.30}, a = 0}) end
    for s = -1, 1, 2 do piece({kind = "skirt", x = x, y = BL.g, w = 1, h = 1, i = s, q = q, rot = q * 45, z = 66, c = {0.8, 0.7, 0.6}, a = 0}) end
  end
end
local function cloudColor(k) return k < 0.3 and U.mix({1, 0.95, 0.6}, {1, 0.55, 0.2}, k / 0.3) or U.mix({1, 0.55, 0.2}, {0.42, 0.40, 0.42}, min(1, (k - 0.3) / 0.45)) end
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
function BL.tick(dt)
  if not BL.on then return end
  BL.t = BL.t + dt
  local t = BL.t
  BL.r = min(BL.max, CFG.WAVE * t * (0.7 + 0.3 * min(1, t)))
  BL.shake(dt)
  for i = #BL.list, 1, -1 do
    local p = BL.list[i]
    local k, x, y, w, h, rot, a, c = p.kind, p.x, p.y, p.w, p.h, p.rot, 0, p.c
    if k == "flash" then
      local q = t / 0.55
      a = max(0, 1 - q * q)
      w = 1 + 15 * sqrt(min(1, q))
      h = w
    elseif k == "ring" then
      local tt = max(0, t - p.late)
      local r = min(BL.max, CFG.WAVE * tt * (0.7 + 0.3 * min(1, tt)))
      x, y = BL.x + r * math.cos(p.an), BL.y + r * sin(p.an)
      rot = p.an * 57.29578 + 90
      w = 2 * math.pi * r / p.n * 1.12 + 0.1
      h = 0.45 + min(1.5, r * 0.06)
      a = r < BL.max and max(0, 0.9 - 0.7 * r / BL.max) * (p.late > 0 and 0.7 or 1) or 0
      if y < W.groundAt(x) - 1.5 then a = 0 end          -- the part below the ground
    elseif k == "dust" then
      local r = max(0, BL.r - 0.8 - p.i * 1.5)
      x = BL.x + p.s * r
      local q = 1 + r * 0.03
      w, h = (0.8 + 0.35 * p.i) * q, (0.7 + 0.25 * p.i) * q
      y = W.groundAt(x) + h * 0.45
      rot = t * 160 * -p.s + p.i * 40 + p.q * 45
      a = BL.r < BL.max and 0.55 * max(0, 1 - r / BL.max) or 0
    elseif k == "stem" then
      local q = min(1, t / 1.6)
      local top = 8.5 * sqrt(q)
      w = 2.5 - 0.22 * p.i + 0.2 * sin(t * 3 + p.i)
      h = w
      x = BL.x + 0.18 * sin(p.i * 2.1 + t * 1.5)
      y = BL.g + top * (p.i + 0.4) / 6
      rot = p.rot + t * (p.i % 2 == 0 and 25 or -25)
      a = 0.95 * (t < 4 and 1 or max(0, 1 - (t - 4) / 2.5))
      c = U.mul(cloudColor(t / 5), 0.88 + 0.05 * (p.i % 3))
    elseif k == "skirt" then
      local q = min(1, t / 1.4)
      x, w = BL.x + p.i * 2.6 * q, 1 + 1.6 * q
      h = w * 0.7
      y = BL.g + 0.5 * h
      rot = p.rot - p.i * t * 30
      a = 0.85 * (t < 3.5 and 1 or max(0, 1 - (t - 3.5) / 2))
      c = U.mix(cloudColor(t / 5), {0.62, 0.55, 0.47}, 0.6)
    else                                         -- the cap: an outer ring, an inner ring and a hot middle
      local q = min(1, t / 1.9)
      local up = 9.4 * sqrt(q)
      local outer = p.i < 8
      local ang = (outer and p.i * 0.785 or p.i * 1.571) + 0.2 * sin(t * 1.3 + p.i)
      local R = (outer and 4.1 or 1.7) * q
      x = BL.x + R * math.cos(ang)
      y = BL.g + 0.6 + up + R * 0.42 * sin(ang)
      w = 1 + (outer and 2.3 or 2.9) * q
      h = w
      rot = p.rot + t * (p.i % 2 == 0 and 14 or -14)
      a = 0.95 * (t < 4 and 1 or max(0, 1 - (t - 4) / 2.5))
      c = U.mul(cloudColor(max(0, t / 5 + (outer and 0.05 or -0.08))), 0.92 + 0.12 * max(0, sin(ang)))
    end
    if p.e then
      A.setPos(p.e, x, y) A.e(p.e, "rot", rot)
      P.size(p.e, w, h)
      A.color(p.e, c, a)
    end
    if a <= 0.01 and (k == "flash" or t > 1 and (k == "ring" or k == "dust") and BL.r >= BL.max) then P.drop(p) remove(BL.list, i) end
  end
  if t > 7 then
    for _, p in ipairs(BL.list) do P.drop(p) end
    BL.list, BL.on = {}, false
  end
end
