---------------------------------------------------------------- architecture
-- A design is a list of parts in building order. x and y are measured from the lower left corner of
-- the plot. A part says what it is made of (mats, best first); its color comes from the variety used.
local D, ST = {}, {}
local ROLE = {
  base    = {mats = {"stone", "wood"}, tone = 0.78},
  stone   = {mats = {"stone"}, tone = 1.0},
  wallS   = {mats = {"brick", "stone"}, tone = 1.0},
  plank   = {mats = {"wood"}, tone = 1.0},
  beam    = {mats = {"wood"}, tone = 0.62},
  door    = {mats = {"wood"}, tone = 0.45, tint = 0.12},
  thatch  = {mats = {"fiber", "wood"}, tone = 1.0, tint = 0.10},
  shingle = {mats = {"wood"}, tone = 0.72, tint = 0.38},
  tile    = {mats = {"brick", "wood"}, tone = 0.95, tint = 0.42},
  sheet   = {mats = {"metal", "wood"}, tone = 0.88, tint = 0.30},
  roof    = {mats = {"wood"}, tone = 0.8, tint = 0.75},
  metal   = {mats = {"metal"}, tone = 0.92},
  glass   = {mats = {"stone"}, fix = {0.62, 0.84, 0.94}},
  crop    = {mats = {"fiber"}, tone = 1.0},
  flag    = {mats = {"fiber", "wood"}, tint = 1},
  cloth   = {mats = {"fiber", "wood"}, tint = 0.85},
  gem     = {mats = {"ore", "stone"}, fix = {0.62, 0.25, 0.95}},
  soil    = {mats = {"fiber", "wood"}, fix = {0.36, 0.25, 0.16}},
  goods   = {mats = {"food", "wood"}},
  coin    = {mats = {"ore", "stone"}},
  fire    = {mats = {"wood"}, fix = {1.0, 0.62, 0.18}},
}
D.ROLE = ROLE
local GLASSY = {glass = true, pane = true}
local SOFT = {white = true, cloth = true, flag = true, gem = true, water = true, fire = true, crop = true, soil = true, lampred = true, goods = true, coin = true}
function D.item(part, kind)                     -- which real material a part is cut from
  if GLASSY[part.role] then return "glass" end
  if part.role == "garden" then return "leaf" end
  if SOFT[part.role] or part.fix then return "plain" end
  return (kind == "wood" or kind == "brick" or kind == "stone" or kind == "metal") and kind or "plain"
end

local function builder(seed, look)
  local k = {parts = {}, r = U.dice(seed), look = look, detail = look.detail or CFG.DETAIL}
  -- lower left corner, size, role
  function k.put(x, y, w, h, role, o)
    local p = {x = x + w / 2, y = y + h / 2, w = w, h = h, role = role}
    if o then for a, b in pairs(o) do p[a] = b end end
    if p.deco and k.detail < p.deco then return p end
    k.parts[#k.parts + 1] = p
    return p
  end
  -- a straight piece between two points
  function k.beam(x1, y1, x2, y2, t, role, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local p = k.put((x1 + x2) / 2 - len / 2, (y1 + y2) / 2 - t / 2, len, t, role, o)
    p.rot = U.deg(x2 - x1, y2 - y1)
    return p
  end
  -- a wall made of courses with gaps for doors and windows
  function k.wall(x0, y0, w, h, opens, role, course, o)
    local ys = {0, h}
    for _, q in ipairs(opens) do ys[#ys + 1] = q.y ys[#ys + 1] = min(h, q.y + q.h) end
    table.sort(ys)
    table.sort(opens, function(a, b) return a.x < b.x end)
    local odd = 0
    for i = 1, #ys - 1 do
      local a, b = ys[i], ys[i + 1]
      if b - a > 0.02 then
        local n = max(1, floor((b - a) / course + 0.5))
        for c = 0, n - 1 do
          local y1, ch = a + (b - a) * c / n, (b - a) / n
          local cur = 0
          odd = odd + 1
          local si = 0
          local function seg(x1, x2)
            if x2 - x1 < 0.04 then return end
            si = si + 1
            local p = {tone = D.pattern(look, odd, si) + k.r(-0.03, 0.03), wall = true}
            if o then for q, v in pairs(o) do p[q] = v end end
            k.put(x0 + x1, y0 + y1, x2 - x1, ch, role, p)
          end
          for _, q in ipairs(opens) do
            if q.y <= y1 + 0.01 and q.y + q.h >= y1 + ch - 0.01 then seg(cur, q.x) cur = q.x + q.w end
          end
          seg(cur, w)
        end
      end
    end
    if look.facade == "pilaster" and w > 2 then
      k.put(x0 - 0.04, y0, 0.2, h, "stone", {deco = 2, z = 2, tone = 1.08}) k.put(x0 + w - 0.16, y0, 0.2, h, "stone", {deco = 2, z = 2, tone = 1.08})
    end
    for _, q in ipairs(opens) do
      if q.kind == "door" then k.door(x0 + q.x, y0 + q.y, q.w, q.h)
      elseif q.kind == "window" then k.window(x0 + q.x, y0 + q.y, q.w, q.h) end
    end
  end
  function k.door(x, y, w, h)
    k.put(x, y, w, h, "door", {z = 2})
    k.put(x + w * 0.74, y + h * 0.46, 0.09, 0.09, "coin", {deco = 2, z = 3})
    k.put(x - 0.07, y + h, w + 0.14, 0.1, "beam", {deco = 3, z = 3})
  end
  function k.window(x, y, w, h)
    k.put(x, y, w, h, "glass", {glow = true, z = 1})
    k.put(x + w / 2 - 0.03, y, 0.06, h, "beam", {deco = 2, z = 2})
    if k.look.flowers then k.put(x - 0.04, y - 0.07, w + 0.08, 0.14, "goods", {deco = 2, z = 3, tone = 1.05})
    else k.put(x - 0.06, y - 0.09, w + 0.12, 0.09, "beam", {deco = 3, z = 3}) end
  end
  -- the triangle under a roof
  function k.gable(xm, y, half, rise, role, steps)
    for i = 0, steps - 1 do
      local hw = half * (1 - (i + 0.56) / steps)
      if hw > 0.06 then k.put(xm - hw, y + rise * i / steps, hw * 2, rise / steps, role, {tone = (i % 2 == 0 and 0.9 or 1.0)}) end
    end
  end
  function k.roof(x0, x1, y, style, rise, role)
    local over, t = 0.3, 0.22
    local xm, half = (x0 + x1) / 2, (x1 - x0) / 2
    local wall = k.look.gable
    if not W.turn and style ~= "flat" then            -- parts can't be turned: use steps
      local n = 4
      for i = 0, n - 1 do
        local hw = (half + over) * (1 - i / n)
        k.put(xm - hw, y + rise * i / n, hw * 2, rise / n, role, {tone = 1 - 0.05 * (i % 2)})
      end
      return y + rise
    end
    if style == "flat" then
      k.put(x0 - 0.12, y, x1 - x0 + 0.24, 0.24, role)
      local n = max(3, floor((x1 - x0) / 0.8))
      for i = 0, n - 1 do k.put(x0 - 0.12 + i * (x1 - x0 + 0.24 - 0.34) / (n - 1), y + 0.24, 0.34, 0.24, wall, {deco = i % 2 == 0 and 1 or 2}) end
      return y + 0.48
    elseif style == "dome" then
      local a, n = half + 0.1, 6
      k.put(x0 - 0.15, y, x1 - x0 + 0.3, 0.16, "stone", {deco = 1})
      for i = 0, 2 do
        local h0 = i / 3
        local hw = a * sqrt(max(0, 1 - ((i + 0.55) / 3) ^ 2)) - 0.1
        if hw > 0.1 then k.put(xm - hw, y + 0.16 + rise * h0, hw * 2, rise / 3, role, {tone = 0.86 + 0.06 * i}) end
      end
      for i = 0, n - 1 do
        local p, q = math.pi * i / n, math.pi * (i + 1) / n
        k.beam(xm + a * math.cos(p), y + 0.16 + rise * sin(p), xm + a * math.cos(q), y + 0.16 + rise * sin(q), 0.18, role, {tone = i < n / 2 and 1.02 or 0.94, z = 2})
      end
      k.put(xm - 0.06, y + rise + 0.2, 0.12, 0.4, "coin", {deco = 1})
      return y + rise + 0.2
    elseif style == "pagoda" then
      local lo = rise * 0.5
      k.put(x0 + half * 0.3, y, half * 1.4, lo, wall, {tone = 0.92})
      k.beam(x0 - over - 0.1, y + 0.05, x0 + half * 0.5, y + lo + 0.05, 0.2, role, {z = 2})
      k.beam(x1 - half * 0.5, y + lo + 0.05, x1 + over + 0.1, y + 0.05, 0.2, role, {z = 2, tone = 0.92})
      k.put(x0 + half * 0.42, y + lo - 0.02, half * 1.16, 0.18, role, {z = 2})
      k.beam(x0 - over - 0.42, y + 0.2, x0 - over + 0.02, y + 0.04, 0.13, role, {deco = 1, z = 2, tone = 1.1})
      k.beam(x1 + over - 0.02, y + 0.04, x1 + over + 0.42, y + 0.2, 0.13, role, {deco = 1, z = 2, tone = 1.1})
      local y2, h2 = y + lo + 0.16, half * 0.5
      k.put(xm - h2, y2, h2 * 2, 0.45, wall, {tone = 1.02})
      k.put(xm - 0.18, y2 + 0.1, 0.36, 0.26, "glass", {glow = true, deco = 2, z = 2})
      local y3 = y2 + 0.45
      k.beam(xm - h2 - 0.4, y3, xm, y3 + rise * 0.5, 0.2, role, {z = 2})
      k.beam(xm, y3 + rise * 0.5, xm + h2 + 0.4, y3, 0.2, role, {z = 2, tone = 0.92})
      k.gable(xm, y3, h2, rise * 0.42, wall, 2)
      return y3 + rise * 0.55
    elseif style == "hip" then
      local a = half * 0.45
      k.put(x0 + 0.05, y, x1 - x0 - 0.1, rise * 0.33, role, {tone = 0.9})
      k.put(x0 + half * 0.32, y + rise * 0.33, (half - half * 0.32) * 2, rise * 0.33, role, {tone = 1.0})
      k.beam(x0 - over, y, x0 + half - a, y + rise * 0.76, t, role, {z = 2})
      k.beam(x1 - half + a, y + rise * 0.76, x1 + over, y, t, role, {z = 2, tone = 0.92})
      k.put(xm - a - 0.05, y + rise * 0.66, a * 2 + 0.1, 0.2, role, {z = 2, tone = 1.08})
      return y + rise * 0.86
    elseif style == "barn" then
      local a, b = half * 0.62, rise * 0.62
      k.put(x0 + 0.12, y, x1 - x0 - 0.24, b * 0.5, wall, {tone = 0.94})
      k.put(xm - a - 0.08, y + b * 0.5, a * 2 + 0.16, b * 0.5, wall, {tone = 1.02})
      k.gable(xm, y + b, a, rise - b, wall, 1)
      k.beam(x0 - 0.2, y - 0.06, xm - a, y + b, t, role, {z = 2})
      k.beam(xm + a, y + b, x1 + 0.2, y - 0.06, t, role, {z = 2, tone = 0.92})
      k.beam(xm - a - 0.06, y + b - 0.02, xm, y + rise, t, role, {z = 3, tone = 1.06})
      k.beam(xm, y + rise, xm + a + 0.06, y + b - 0.02, t, role, {z = 3, tone = 0.97})
      k.put(xm - 0.2, y + b * 0.55, 0.4, 0.36, "glass", {glow = true, deco = 2, z = 2})
      return y + rise
    elseif style == "shed" then
      k.put(x0, y, x1 - x0, rise * 0.4, wall, {tone = 0.95})
      k.beam(x0 - over, y + rise * 0.28, x1 + over, y + rise * 0.72, t, role, {z = 2})
      return y + rise * 0.8
    end
    -- gable, steep, gothic
    local steps = k.detail == 1 and 2 or rise > 1.5 and x1 - x0 > 2.5 and 4 or 3
    k.gable(xm, y, half + 0.05, rise, wall, steps)
    k.beam(x0 - over, y - over * rise / (half + over) * 0.6, xm, y + rise, t, role, {z = 2})
    k.beam(xm, y + rise, x1 + over, y - over * rise / (half + over) * 0.6, t, role, {z = 2, tone = 0.92})
    k.put(xm - 0.14, y + rise - 0.03, 0.28, 0.2, role, {deco = 1, z = 3, tone = 1.12})
    if style == "gothic" then k.put(xm - 0.05, y + rise + 0.15, 0.1, 0.5, "metal", {deco = 1, tone = 0.8}) end
    return y + rise
  end
  function k.chimney(x, y, h)
    k.put(x, y, 0.42, h, "wallS", {deco = 1, z = -1, tone = 0.85})
    k.put(x - 0.06, y + h, 0.54, 0.14, "stone", {deco = 1, z = -1, tone = 0.8})
    k.smoke = k.smoke or {}
    k.smoke[#k.smoke + 1] = {x + 0.21, y + h + 0.2}
  end
  function k.lamp(x, y)
    k.put(x, y, 0.08, 1.5, "beam", {deco = 2})
    k.put(x - 0.09, y + 1.5, 0.26, 0.3, "glass", {deco = 2, lamp = true, z = 2})
    k.put(x - 0.13, y + 1.8, 0.34, 0.08, "metal", {deco = 2, tone = 0.6})
  end
  function k.flagpole(x, y, h)
    k.put(x, y, 0.08, h, "beam", {tone = 0.8})
    k.put(x + 0.08, y + h - 0.55, 0.85, 0.5, "flag", {anim = "wave", z = 2})
  end
  function k.crenels(x0, x1, y, role)
    local n = max(2, floor((x1 - x0) / 0.62))
    for i = 0, n - 1 do k.put(x0 + i * (x1 - x0 - 0.34) / (n - 1), y, 0.34, 0.32, role, {tone = 1.05, deco = i % 2 == 0 and 1 or 2}) end
  end
  return k
end

-- walls and roof covering for the town's technology: 1 thatch, 2 stone, 3 brick and tile, 4 metal
local function skin(k, wide)
  local L = k.look
  local wall = ({plank = "plank", log = "plank", panel = "plank", frame = "plank"})[L.wall] or "wallS"
  if L.tier >= 3 or (L.tier == 2 and wide) then wall = "wallS" end
  L.gable = L.tier >= 3 and "wallS" or "plank"
  L.cover = ({"thatch", "shingle", "tile", "sheet"})[min(4, L.tier)]
  return wall, (L.wall == "log" and 0.42 or 0.62) * (k.detail >= 3 and 0.6 or k.detail == 1 and 2.2 or 1)
end

---- the buildings
local COST = {hut = 7, house = 14, farm = 4, workshop = 9, wall = 3, tower = 8, townhall = 14, castle = 16, factory = 12, monument = 3,
  campfire = 2, well = 4, market = 6, windmill = 10, school = 10, statue = 4}
local WIDTH = {hut = 3, house = 4, farm = 4.4, workshop = 3.4, wall = 1.2, tower = 2.4, townhall = 5.4, castle = 6, factory = 5, monument = 1.8,
  campfire = 1.6, well = 1.6, market = 3.4, windmill = 2.6, school = 4.4, statue = 1.4}

function D.hut(k, L, w)
  local wall, ch = skin(k)
  local a, b, h = 0.25, w - 0.25, 1.55 + k.r(0, 0.25)
  local dx = k.r() < 0.5 and 0.35 or b - a - 1.1
  local wx = dx < 1 and b - a - 0.9 or 0.35
  k.wall(a, 0, b - a, h, {{x = dx, y = 0, w = 0.75, h = 1.3, kind = "door"}, {x = wx, y = 0.7, w = 0.55, h = 0.5, kind = "window"}}, wall, ch)
  if L.wall == "log" or L.wall == "frame" then
    k.put(a - 0.1, 0, 0.14, h, "beam", {deco = 2, z = 2}) k.put(b - 0.04, 0, 0.14, h, "beam", {deco = 2, z = 2})
  end
  if L.tier >= 2 then k.chimney(b - 0.75, h, 1.1) end
  k.roof(a, b, h, L.roof == "dome" and "gable" or L.roof, L.roof == "gothic" and 1.6 or L.roof == "steep" and 1.35 or 1.0, L.cover)
  if k.r() < 0.6 then for i = 0, 2 do k.put(w - 0.18 - (i % 2) * 0.24, floor(i / 2) * 0.2, 0.22, 0.2, "beam", {deco = 2, tone = 1.2 + i * 0.1, z = 4}) end end
end
function D.house(k, L, w)
  local wall, ch = skin(k, true)
  local a, b = 0.2, w - 0.2
  local W0 = b - a
  k.put(a - 0.08, 0, W0 + 0.16, 0.2, "base")
  local dx = ({0.35, W0 / 2 - 0.4, W0 - 1.2})[1 + floor(k.r() * 2.99)]
  local op = {{x = dx, y = 0, w = 0.8, h = 1.35, kind = "door"}}
  for _, x in ipairs({0.35, W0 / 2 - 0.3, W0 - 0.95}) do
    if abs(x - dx) > 0.9 then op[#op + 1] = {x = x, y = 0.6, w = 0.6, h = 0.6, kind = "window"} end
  end
  k.wall(a, 0.2, W0, 1.6, op, L.tier >= 2 and "wallS" or wall, ch)
  local y = 1.8
  for f = 2, L.floors do
    k.put(a - 0.08, y, W0 + 0.16, 0.13, "beam", {z = 2})
    y = y + 0.13
    local n = k.r() < 0.5 and 2 or 3
    local o2 = {}
    for i = 1, n do o2[i] = {x = W0 * i / (n + 1) - 0.27, y = 0.35, w = 0.54, h = 0.6, kind = "window"} end
    k.wall(a, y, W0, 1.25, o2, L.wall == "frame" and L.tier < 4 and "plank" or wall, ch, {tone2 = true})
    if L.wall == "frame" and L.tier < 4 then
      k.put(a, y, 0.12, 1.25, "beam", {deco = 2, z = 2}) k.put(b - 0.12, y, 0.12, 1.25, "beam", {deco = 2, z = 2})
      k.beam(a + 0.12, y + 0.05, a + 0.5, y + 1.2, 0.09, "beam", {deco = 3, z = 2}) k.beam(b - 0.5, y + 1.2, b - 0.12, y + 0.05, 0.09, "beam", {deco = 3, z = 2})
    end
    if L.roof == "pagoda" and f < L.floors + 1 then
      k.beam(a - 0.4, y + 0.12, a + 0.05, y - 0.02, 0.12, L.cover, {deco = 2, z = 3}) k.beam(b - 0.05, y - 0.02, b + 0.4, y + 0.12, 0.12, L.cover, {deco = 2, z = 3})
    end
    if L.balcony and (f % 2 == 0 or L.floors > 3) then k.balcony(k.r() < 0.5 and a + 0.3 or b - 1.4, y - 0.02, 1.1) end
    y = y + 1.25
  end
  if L.arcade and L.tier >= 2 then k.arcade(a, 0.2, W0, 1.6, 3) end
  k.chimney(k.r() < 0.5 and a + 0.35 or b - 0.8, y, 1.45)
  local rise = ({gothic = 2.1, steep = 1.8, gable = 1.35, barn = 1.5, hip = 1.25, pagoda = 1.2, dome = 1.3})[L.roof] or 1.2
  k.roof(a, b, y, L.roof, rise, L.cover)
  if L.dormer and (L.roof == "gable" or L.roof == "steep" or L.roof == "gothic") then k.dormer(a + W0 * 0.3, y + rise * 0.2) k.dormer(a + W0 * 0.7, y + rise * 0.2) end
  if L.tier >= 5 then k.antenna(b - 0.4, y + rise * 0.6, 0.8) end
  k.lamp(w + 0.12, 0)
end
function D.farm(k, L, w)
  k.put(0, 0, w, 0.16, "soil")
  for i = 0, 4 do k.put(i * (w - 0.1) / 4, 0.16, 0.1, 0.55, "beam", {deco = i % 4 == 0 and 1 or 2, z = -1}) end
  k.put(0, 0.42, w, 0.07, "beam", {deco = 1, z = -1})
  local n = k.detail >= 2 and 8 or 5
  for i = 0, n - 1 do
    local x = 0.3 + i * (w - 0.6) / (n - 1)
    k.put(x - 0.09, 0.16, 0.18, 0.7 + k.r(-0.1, 0.1), "crop", {anim = "crop", phase = k.r(0, 0.12), z = 2})
  end
  if k.r() < 0.55 then                          -- scarecrow
    local x = w * k.r(0.35, 0.65)
    k.put(x - 0.05, 0.16, 0.1, 1.5, "beam", {deco = 2}) k.put(x - 0.5, 1.15, 1.0, 0.1, "beam", {deco = 2})
    k.put(x - 0.22, 0.8, 0.44, 0.6, "cloth", {deco = 2, z = 3}) k.put(x - 0.16, 1.45, 0.32, 0.32, "thatch", {deco = 2, z = 3})
    k.put(x - 0.3, 1.77, 0.6, 0.08, "beam", {deco = 2, z = 3}) k.put(x - 0.16, 1.85, 0.32, 0.2, "beam", {deco = 2, z = 3})
  end
end
function D.workshop(k, L, w)
  local wall, ch = skin(k, true)
  k.put(0.1, 0, w - 0.2, 0.18, "base")
  k.wall(0.2, 0.18, w - 0.4, 1.9, {{x = 0.25, y = 0, w = 0.75, h = 1.35, kind = "door"}, {x = 1.35, y = 0.35, w = 1.2, h = 0.95, kind = "forge"}}, "wallS", ch)
  k.put(1.55, 0.53, 1.2, 0.95, "fire", {fix = {0.16, 0.1, 0.09}, z = 0})
  for i = 0, 2 do k.put(1.68 + i * 0.32, 0.55, 0.28, 0.5 + 0.12 * (i % 2), "fire", {anim = "flame", phase = i, z = 2, deco = i == 1 and 0 or 1}) end
  k.put(2.95, 0, 0.5, 0.35, "beam", {deco = 2, z = 3}) k.put(2.82, 0.35, 0.72, 0.18, "metal", {deco = 2, z = 3, tone = 0.7})
  k.chimney(w - 0.95, 2.08, 1.5)
  k.roof(0.2, w - 0.2, 2.08, L.roof == "flat" and "flat" or "shed", 1.1, L.cover)
  k.put(0.25, 1.62, 0.85, 0.42, "plank", {deco = 2, z = 3, tone = 0.8})
  k.put(0.4, 1.8, 0.5, 0.08, "metal", {deco = 2, z = 4}) k.put(0.76, 1.7, 0.16, 0.27, "metal", {deco = 2, z = 4})
end
function D.wall(k, L, w)
  if L.tier == 1 then
    for i = 0, 3 do
      local h = 2.2 + k.r(-0.15, 0.25)
      k.put(0.02 + i * 0.29, 0, 0.27, h, "plank", {tone = 0.8 + 0.12 * (i % 2)})
      k.put(0.06 + i * 0.29, h - 0.09, 0.19, 0.19, "plank", {rot = 45, deco = 1, tone = 0.85 + 0.12 * (i % 2), z = -1})
    end
    k.put(-0.05, 0.6, w + 0.1, 0.13, "beam", {deco = 1, z = 2}) k.put(-0.05, 1.6, w + 0.1, 0.13, "beam", {deco = 1, z = 2})
  else
    k.wall(0, 0, w, 2.3, {}, "wallS", 0.46)
    k.put(-0.08, 2.3, w + 0.16, 0.16, "stone", {deco = 1, tone = 0.85})
    k.crenels(-0.08, w + 0.08, 2.46, "wallS")
    k.put(w / 2 - 0.05, 1.3, 0.1, 0.35, "beam", {deco = 2, z = 2}) k.put(w / 2 - 0.1, 1.65, 0.2, 0.26, "fire", {anim = "flame", deco = 2, z = 3, phase = 1})
  end
end
function D.tower(k, L, w)
  local a, b = 0.35, w - 0.35
  k.put(a - 0.12, 0, b - a + 0.24, 0.3, "base")
  k.wall(a, 0.3, b - a, 3.3, {{x = (b - a) / 2 - 0.35, y = 0, w = 0.7, h = 1.25, kind = "door"}, {x = (b - a) / 2 - 0.13, y = 1.7, w = 0.26, h = 0.6, kind = "window"}}, "wallS", k.detail == 1 and 2 or 0.85)
  k.put(a - 0.3, 3.6, b - a + 0.6, 0.2, "beam", {z = 2})
  k.wall(a - 0.25, 3.8, b - a + 0.5, 0.85, {{x = (b - a + 0.5) / 2 - 0.55, y = 0.2, w = 0.35, h = 0.45, kind = "window"}, {x = (b - a + 0.5) / 2 + 0.2, y = 0.2, w = 0.35, h = 0.45, kind = "window"}}, "wallS", 0.45)
  if L.roof == "flat" or L.roof == "hip" then
    k.crenels(a - 0.3, b + 0.3, 4.65, "wallS") k.flagpole(w / 2, 4.65, 1.7)
  else
    k.flagpole(w / 2 - 0.04, 4.65 + (L.roof == "dome" and 1 or 1.7), 1.1)
    k.roof(a - 0.25, b + 0.25, 4.65, L.roof == "dome" and "dome" or "steep", L.roof == "dome" and 1 or 1.75, L.cover)
  end
end
function D.townhall(k, L, w)
  local _, ch = skin(k, true)
  k.put(0, 0, w, 0.18, "base") k.put(0.2, 0.18, w - 0.4, 0.18, "base", {tone = 0.9})
  local a, b = 0.5, w - 0.5
  local W0 = b - a
  k.wall(a, 0.36, W0, 2.1, {{x = W0 / 2 - 0.55, y = 0, w = 1.1, h = 1.6, kind = "door"}, {x = 0.55, y = 0.6, w = 0.55, h = 0.9, kind = "window"}, {x = W0 - 1.1, y = 0.6, w = 0.55, h = 0.9, kind = "window"}}, "wallS", ch * 1.2)
  for _, x in ipairs({0.3, 1.5, w - 1.78, w - 0.58}) do
    k.put(x, 0.36, 0.28, 2.1, "stone", {z = 3, tone = 1.1, deco = 1}) k.put(x - 0.07, 2.32, 0.42, 0.14, "stone", {z = 4, deco = 2, tone = 0.95})
  end
  k.put(0.15, 2.46, w - 0.3, 0.28, "stone", {z = 2, tone = 0.95})
  for _, x in ipairs({0.95, w - 1.35}) do k.put(x, 1.15, 0.4, 1.15, "cloth", {deco = 2, z = 5, anim = "wave"}) end
  k.flagpole(w / 2 - 0.04, 2.74 + 1.2, 1.7)
  k.roof(0.3, w - 0.3, 2.74, (L.roof == "dome" or L.roof == "pagoda") and L.roof or "gable", 1.3, L.cover)
  k.put(w / 2 - 0.27, 3.0, 0.54, 0.54, L.tier >= 3 and "metal" or "coin", {rot = 45, deco = 1, z = 4, tone = 1.1})
  if L.tier >= 3 then k.put(w / 2 - 0.03, 3.25, 0.06, 0.24, "beam", {deco = 2, z = 5, tone = 0.3}) k.put(w / 2, 3.24, 0.18, 0.06, "beam", {deco = 2, z = 5, tone = 0.3}) end
end
function D.castle(k, L, w)
  local tw = 1.5
  k.put(0, 0, w, 0.22, "base")
  local cw = w - 2 * tw
  k.wall(tw, 0.22, cw, 2.5, {{x = cw / 2 - 0.6, y = 0, w = 1.2, h = 1.6, kind = "gate"}, {x = 0.3, y = 1.75, w = 0.3, h = 0.45, kind = "window"}, {x = cw - 0.6, y = 1.75, w = 0.3, h = 0.45, kind = "window"}}, "wallS", k.detail == 1 and 2 or 0.9)
  k.put(tw + cw / 2 - 0.6, 0.22, 1.2, 1.6, "door", {z = 0, tone = 0.4})
  for i = 0, 2 do k.put(tw + cw / 2 - 0.42 + i * 0.38, 0.22, 0.08, 1.6, "metal", {deco = 2, z = 2, tone = 0.6}) end
  k.crenels(tw, tw + cw, 2.72, "wallS")
  k.put(tw + cw / 2 - 0.3, 1.95, 0.6, 0.7, "cloth", {deco = 1, z = 3})
  for i = 0, 1 do
    local x = i * (w - tw)
    k.wall(x, 0.22, tw, 4.0, {{x = tw / 2 - 0.16, y = 1.2, w = 0.32, h = 0.6, kind = "window"}, {x = tw / 2 - 0.2, y = 2.8, w = 0.4, h = 0.6, kind = "window"}}, "wallS", k.detail == 1 and 2 or 1.0)
    k.put(x - 0.14, 4.22, tw + 0.28, 0.2, "stone", {z = 2, tone = 0.88})
    if L.roof == "flat" then k.crenels(x - 0.14, x + tw + 0.14, 4.42, "wallS") k.flagpole(x + tw / 2, 4.42, 1.4)
    else
      k.flagpole(x + tw / 2 - 0.04, 4.42 + (L.roof == "dome" and 0.9 or 1.7), 1.0)
      k.roof(x + 0.05, x + tw - 0.05, 4.42, L.roof == "dome" and "dome" or "steep", L.roof == "dome" and 0.9 or 1.75, L.cover)
    end
  end
end
function D.factory(k, L, w)
  k.put(0, 0, w, 0.2, "base")
  k.wall(0.1, 0.2, w - 0.2, 2.2, {{x = 0.3, y = 0, w = 1.0, h = 1.5, kind = "door"}, {x = 1.7, y = 0.9, w = 0.8, h = 0.8, kind = "window"}, {x = 2.8, y = 0.9, w = 0.8, h = 0.8, kind = "window"}, {x = 3.9, y = 0.9, w = 0.6, h = 0.8, kind = "window"}}, "metal", 0.75)
  for i = 0, 1 do
    k.put(w - 1.2 + i * 0.62, 2.4, 0.42, 2.0 + i * 0.5, "wallS", {z = -1, tone = 0.8}) k.put(w - 1.25 + i * 0.62, 4.2 + i * 0.5, 0.52, 0.16, "metal", {deco = 1, z = 0, tone = 0.6})
    k.smoke = k.smoke or {} k.smoke[#k.smoke + 1] = {w - 0.99 + i * 0.62, 4.6 + i * 0.5}
  end
  for i = 0, 2 do                               -- sawtooth roof
    local x = 0.1 + i * 1.2
    k.put(x + 0.06, 2.4, 1.1, 0.35, "metal", {tone = 0.8}) k.beam(x, 2.42, x + 1.12, 3.1, 0.16, "sheet", {z = 2})
    k.put(x + 1.04, 2.42, 0.13, 0.7, "glass", {glow = true, deco = 1, z = 2})
  end
  for i = 0, 1 do                               -- turning gears
    local x, y, r = 0.95 + i * 0.62, 1.95 - i * 0.1, 0.36 - i * 0.08
    for q = 0, 1 do k.put(x - r, y - r, r * 2, r * 2, "metal", {anim = "spin", phase = q * 45 + i * 22, turn = i == 0 and 40 or -52, deco = q == 0 and 1 or 2, z = 4, tone = 0.72 - 0.1 * i}) end
    k.put(x - 0.08, y - 0.08, 0.16, 0.16, "metal", {deco = 2, z = 5, tone = 1.2})
  end
end
function D.monument(k, L, w)
  k.put(0, 0, w, 0.22, "base") k.put(0.25, 0.22, w - 0.5, 0.22, "stone", {tone = 0.92})
  k.put(w / 2 - 0.28, 0.44, 0.56, 1.0, "stone", {tone = 1.05, deco = 1}) k.put(w / 2 - 0.4, 1.44, 0.8, 0.13, "stone", {deco = 1, tone = 0.9})
  k.put(w / 2 - 0.62, 1.88, 1.24, 1.24, "gem", {anim = "bob", glowy = true, deco = 1, alpha = 0.22, z = 2, turn = -14})
  k.put(w / 2 - 0.4, 2.1, 0.8, 0.8, "gem", {anim = "bob", z = 3, turn = 22})
end
function D.campfire(k, L, w)
  for i = 0, 3 do k.put(0.2 + i * 0.34, 0, 0.26, 0.2, "base", {deco = i % 3 == 0 and 0 or 1, z = 3, tone = 0.8 + 0.1 * (i % 2)}) end
  k.beam(0.35, 0.1, 1.2, 0.32, 0.14, "beam", {z = 1, deco = 1}) k.beam(0.4, 0.32, 1.25, 0.1, 0.14, "beam", {z = 1, tone = 0.75})
  for i = 0, 2 do k.put(0.5 + i * 0.2, 0.25, 0.24, 0.55 + 0.25 * (i % 2), "fire", {anim = "flame", phase = i * 2, z = 2, deco = 1}) end
  k.put(-0.35, 0, 0.45, 0.3, "beam", {deco = 2, tone = 1.1}) k.put(w - 0.1, 0, 0.45, 0.3, "beam", {deco = 2, tone = 1.1})
  k.smoke = {{0.8, 1.2}}
end
function D.well(k, L, w)
  k.wall(0.2, 0, w - 0.4, 0.75, {}, "stone", 0.25) k.put(0.12, 0.75, w - 0.24, 0.12, "stone", {tone = 0.85})
  k.put(0.25, 0.87, 0.12, 1.2, "beam") k.put(w - 0.37, 0.87, 0.12, 1.2, "beam", {deco = 1})
  k.put(0.25, 1.75, w - 0.5, 0.1, "beam", {deco = 1, tone = 1.2}) k.put(w / 2 - 0.02, 1.2, 0.04, 0.55, "thatch", {deco = 2}) k.put(w / 2 - 0.13, 0.98, 0.26, 0.24, "beam", {deco = 2, z = 2})
  k.roof(0.25, w - 0.25, 2.07, "gable", 0.6, L.cover)
end
function D.market(k, L, w)
  k.put(0.15, 0, 0.12, 2.0, "beam") k.put(w - 0.27, 0, 0.12, 2.0, "beam")
  k.put(0.3, 0, w - 0.6, 0.8, "plank") k.put(0.2, 0.8, w - 0.4, 0.1, "beam", {z = 2})
  local n = 6
  for i = 0, n - 1 do                           -- striped awning
    local x = i * w / n
    k.put(x, 2.0, w / n, 0.42, "cloth", {tint = i % 2 == 0 and 0.9 or 0.0, tone = 1.1, deco = 0, z = 3})
    k.put(x + 0.04, 1.86, w / n - 0.08, 0.16, "cloth", {tint = i % 2 == 0 and 0.75 or 0.0, tone = 0.95, deco = 2, z = 3})
  end
  k.put(-0.05, 2.42, w + 0.1, 0.12, "beam", {deco = 1})
  for i = 0, 4 do k.put(0.42 + i * 0.52, 0.9, 0.34, 0.24 + 0.1 * (i % 2), i % 2 == 0 and "goods" or "coin", {deco = i % 2 == 0 and 1 or 2, z = 2}) end
end
function D.windmill(k, L, w)
  local m = w / 2
  k.put(m - 1.05, 0, 2.1, 0.25, "base")
  for i = 0, 4 do
    local hw = 0.95 - i * 0.1
    if i == 0 then k.wall(m - hw, 0.25, hw * 2, 1.2, {{x = hw - 0.35, y = 0, w = 0.7, h = 1.2, kind = "door"}}, "wallS", 0.6)
    else k.put(m - hw, 0.65 + i * 0.8, hw * 2, 0.8, "wallS", {tone = i % 2 == 0 and 0.94 or 1.04}) end
  end
  k.put(m - 0.17, 2.4, 0.34, 0.45, "glass", {glow = true, deco = 1, z = 2})
  local y = 4.65
  k.roof(m - 0.62, m + 0.62, y, L.roof == "dome" and "dome" or "gable", 0.8, L.cover)
  for i = 0, 3 do
    k.put(m - 0.05, y - 0.35, 0.1, 1.9, "beam", {anim = "blade", px = m, py = y - 0.25, rad = 0.95, phase = i * 90, z = 5, deco = 0})
    k.put(m - 0.2, y - 0.35, 0.42, 1.35, "cloth", {anim = "blade", px = m, py = y - 0.25, rad = 1.2, side = 0.24, phase = i * 90, z = 4, tint = 0.35, deco = 1})
  end
  k.put(m - 0.14, y - 0.39, 0.28, 0.28, "metal", {z = 6, deco = 1, tone = 0.7})
end
function D.school(k, L, w)
  local _, ch = skin(k, true)
  k.put(0, 0, w, 0.2, "base")
  local a, W0 = 0.35, w - 0.7
  k.wall(a, 0.2, W0, 1.9, {{x = W0 / 2 - 0.45, y = 0, w = 0.9, h = 1.45, kind = "door"}, {x = 0.35, y = 0.55, w = 0.55, h = 0.8, kind = "window"}, {x = W0 - 0.9, y = 0.55, w = 0.55, h = 0.8, kind = "window"}}, "wallS", ch)
  k.put(a - 0.15, 2.1, W0 + 0.3, 0.2, "stone", {z = 2, tone = 0.92})
  k.roof(a + 0.2, w - a - 0.2, 2.3, "dome", 1.35, L.cover)
  k.put(w / 2 - 0.28, 1.72, 0.56, 0.32, "gem", {rot = 0, z = 4, deco = 1})
  k.put(w / 2 - 0.25, 4.25, 0.5, 0.5, "gem", {anim = "bob", turn = 30, z = 3})
end
function D.statue(k, L, w)
  k.put(0, 0, w, 0.25, "base") k.put(0.2, 0.25, w - 0.4, 0.6, "stone")
  local m, o = w / 2, {tone = 1.0}
  k.put(m - 0.2, 0.85, 0.16, 0.6, "metal", o) k.put(m + 0.04, 0.85, 0.16, 0.6, "metal", {deco = 1})
  k.put(m - 0.24, 1.45, 0.48, 0.65, "metal", {tone = 0.95}) k.put(m - 0.17, 2.12, 0.34, 0.34, "metal", {tone = 1.08, deco = 1})
  k.beam(m + 0.2, 2.0, m + 0.62, 2.45, 0.13, "metal", {deco = 1}) k.put(m + 0.58, 2.2, 0.07, 1.1, "metal", {deco = 1, tone = 0.8}) k.put(m + 0.46, 3.1, 0.32, 0.32, "gem", {deco = 1, rot = 45, z = 2})
end

-- the look of one building: style from the town's materials, the rest from its own dice
function D.look(s, bp)
  local wood, stone = K.wood[K.local_(s, "wood")] or K.wood.oak, K.stone[K.local_(s, "stone")] or K.stone.granite
  local t = D.tier(s)
  local roof = t >= 2 and stone.roof and (stone.roof ~= "dome" or bp ~= "hut") and stone.roof or wood.roof
  if stone.roof == "dome" and (bp == "house" or bp == "hut") then roof = wood.roof end
  local y = ST.of(s)
  if y.roof and (y.roof ~= "dome" or bp ~= "hut" and bp ~= "house") then roof = y.roof end
  local L = {seed = rnd(100000), detail = CFG.DETAIL, tier = t, roof = roof, wall = wood.wall, floors = bp == "skyscraper" and 6 or 2, flowers = rnd() < 0.45,
    wood = K.local_(s, "wood"), sv = y.v, win = y.win, facade = y.facade, balcony = y.balcony, arcade = y.arcade, dormer = y.dormer, crown = y.crown, paint = y.paint}
  if bp == "machine" and s.plan_ then L.use, L.seed = s.plan_.use, s.plan_.seed end
  return L
end
function D.tier(s) return s.know.skyscraper and s.know.power and 5 or s.know.engine and 4 or (s.know.brick and s.know.arch) and 3 or s.know.brick and 2 or 1 end
function D.parts(bp, look)                      -- returns the groups to build: each has one paid part and its trimmings
  local w = WIDTH[bp]
  local L = {}
  for a, b in pairs(look) do L[a] = b end
  local k = builder(look.seed, L)
  D.extend(k)
  skin(k)
  D[bp](k, L, w)
  local n, cost = #k.parts, COST[bp] + (bp == "house" and (L.floors - 2) * 4 or bp == "skyscraper" and L.floors or 0)
  cost = min(cost, n)
  local groups = {}
  for i, p in ipairs(k.parts) do
    if i == 1 or floor(i * cost / n) > floor((i - 1) * cost / n) and #groups < cost then groups[#groups + 1] = {} p.cost = true end
    local g = groups[#groups]
    g[#g + 1] = p
  end
  -- ornaments never hold up a building: only factories and statues really need metal
  if bp ~= "factory" and bp ~= "statue" and bp ~= "skyscraper" then
    for _, g in ipairs(groups) do
      local r = g[1].role
      if r == "metal" or r == "coin" or r == "goods" or r == "gem" and bp ~= "monument" then g.pay = "plank" end
    end
  end
  return groups, w, n, k.smoke
end
