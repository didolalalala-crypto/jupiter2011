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
  local rich = CFG.DETAIL >= 2 and W.fancy ~= false
  local light = {{1, 1, 1}, {1, 0.96, 0.80}, {0.93, 0.88, 1}}
  for i = 0, 3 do piece({kind = "flash", rot = i * 22.5, z = 80, c = {1, 1, 1}}) end          -- four turned squares make a disc
  if W.fancy ~= false then
    for i = 0, 2 do for q = 0, 3 do piece({kind = "glow", i = i, rot = q * 22.5 + i * 7, z = 72 - i, c = light[i + 1]}) end end
    local n = rich and 16 or 10
    for i = 0, n - 1 do piece({kind = "ray", an = i * 2 * math.pi / n + 0.1, long = i % 2 == 0 and 1 or 0.62, z = 69, c = light[i % 3 + 1]}) end
  end
  for i = 0, rich and 27 or 13 do                 -- the seven symbols fly out again as sparks
    piece({kind = "spark", an = i * 2.39996, v = 6 + 9 * ((i * 0.618) % 1), rot = 45, z = 78, c = U.mix(GLYPH[i % 7 + 1][2], {1, 1, 1}, 0.25)})
  end
  local n = W.fancy == false and 16 or rich and 36 or 24
  for i = 0, n - 1 do piece({kind = "ring", an = i * 2 * math.pi / n, n = n, late = 0, z = 75, c = {0.95, 0.98, 1}}) end
  if rich then for i = 0, 23 do piece({kind = "ring", an = i * 2 * math.pi / 24, n = 24, late = 0.16, z = 74, c = {0.80, 0.70, 1}}) end end
  for s = -1, 1, 2 do for i = 0, 2 do piece({kind = "ground", s = s, i = i, z = 73, c = {1, 0.98, 0.88}}) end end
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
    elseif k == "ring" then
      local r = radius(max(0, t - p.late))
      x, y = x + r * math.cos(p.an), y + r * sin(p.an)
      rot = p.an * 57.29578 + 90
      w, h = 2 * math.pi * r / p.n * 1.12 + 0.1, 0.45 + min(1.5, r * 0.06)
      a, done = max(0, 0.9 - 0.7 * r / BL.max) * (p.late > 0 and 0.6 or 1), r >= BL.max
      if y < W.groundAt(x) - 1.5 then a = 0 end          -- the part below the ground
    else                                         -- light that runs along the ground with the wave
      local r = max(0, BL.r - 0.6 - p.i * 1.6)
      x = x + p.s * r
      w, h = 2.4 + p.i * 0.8, 0.5 - p.i * 0.1
      y, a, done = W.groundAt(x) + h / 2, 0.6 * max(0, 1 - r / BL.max) * (1 - p.i * 0.25), BL.r >= BL.max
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
