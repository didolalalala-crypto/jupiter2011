---------------------------------------------------------------- architecture
-- A design is a list of parts in building order, measured from the lower left corner of the plot.
-- A part says what it is made of (mats, best first); its color comes from the variety used.
local D = {}
local ROLE = {
  base = {mats = {"stone", "wood"}, tone = 0.78}, stone = {mats = {"stone"}}, wallS = {mats = {"brick", "stone"}}, plank = {mats = {"wood"}},
  beam = {mats = {"wood"}, tone = 0.62}, door = {mats = {"wood"}, tone = 0.45, tint = 0.12},
  roof1 = {mats = {"fiber", "wood"}, tint = 0.1}, roof2 = {mats = {"wood"}, tone = 0.72, tint = 0.38}, roof3 = {mats = {"brick", "wood"}, tone = 0.95, tint = 0.42},
  roof4 = {mats = {"metal", "wood"}, tone = 0.88, tint = 0.3}, metal = {mats = {"metal"}, tone = 0.92}, glass = {mats = {"stone"}, fix = {0.62, 0.84, 0.94}},
  crop = {mats = {"fiber"}}, flag = {mats = {"fiber", "wood"}, tint = 1}, cloth = {mats = {"fiber", "wood"}, tint = 0.85}, gem = {mats = {"ore", "stone"}, fix = {0.62, 0.25, 0.95}},
  soil = {mats = {"fiber", "wood"}, fix = {0.36, 0.25, 0.16}}, goods = {mats = {"food", "wood"}}, coin = {mats = {"ore", "stone"}}, fire = {mats = {"wood"}, fix = {1, 0.62, 0.18}},
}
local SOFT = {cloth = true, flag = true, gem = true, fire = true, crop = true, soil = true, goods = true, coin = true}
function D.item(part, kind)                     -- which real material a part is cut from
  if part.role == "glass" then return "glass" end
  if not SOFT[part.role] and not part.fix and (kind == "wood" or kind == "brick" or kind == "stone" or kind == "metal") then return kind end
end
local PAY = {cost = true}                       -- a part that costs one piece of material; what follows belongs to it
local function builder(L)
  local k = {parts = {}, smoke = {}, r = U.dice(L.seed)}
  function k.put(x, y, w, h, role, o)
    local p = {x = x + w / 2, y = y + h / 2, w = w, h = h, role = role}
    for a, b in pairs(o or {}) do p[a] = b end
    k.parts[#k.parts + 1] = p
    return p
  end
  function k.beam(x1, y1, x2, y2, t, role, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    k.put((x1 + x2 - len) / 2, (y1 + y2 - t) / 2, len, t, role, o).rot = U.deg(x2 - x1, y2 - y1)
  end
  function k.window(x, y, w, h)                  -- five window styles
    k.put(x, y, w, h, "glass", {glow = true, z = 1})
    if L.win == 1 then k.put(x + w / 2 - 0.03, y, 0.06, h, "beam", {z = 2}) k.put(x, y + h / 2 - 0.03, w, 0.06, "beam", {z = 2})
    elseif L.win == 2 then k.put(x + w * 0.2, y + h, w * 0.6, w * 0.25, "glass", {glow = true, z = 1})
    elseif L.win == 3 then k.put(x - 0.13, y, 0.13, h, "cloth", {z = 2}) k.put(x + w, y, 0.13, h, "cloth", {z = 2})
    elseif L.win == 4 then k.put(x - 0.06, y - 0.08, w + 0.12, 0.14, "goods", {z = 2})
    else k.put(x - 0.06, y - 0.08, w + 0.12, 0.08, "beam", {z = 2}) end
  end
  function k.floor(x, y, w, h, role, door)       -- one story: two courses, windows, maybe a door
    for i = 0, 1 do k.put(x, y + h * i / 2, w, h / 2, role, {tone = 0.93 + 0.1 * i + k.r(-0.03, 0.03), wall = true, cost = true}) end
    local n = max(1, floor(w / 1.15))
    local g = w / n
    for i = 0, n - 1 do
      if i == door then k.put(x + g * (i + 0.5) - 0.34, y, 0.68, h * 0.8, "door", {z = 2}) else k.window(x + g * (i + 0.5) - 0.23, y + h * 0.36, 0.46, h * 0.38) end
    end
    if role == "plank" and L.wood ~= "pine" then for i = 0, 1 do k.put(x + i * (w - 0.12), y, 0.12, h, "beam", {z = 1}) end end
  end
  function k.flag(x, y, h) k.put(x, y, 0.07, h, "beam", {z = -1}) k.put(x + 0.07, y + h - 0.45, 0.75, 0.42, "flag", {anim = "wave"}) end
  function k.roof(x0, x1, y, style)
    local role, m, h = "roof" .. L.tier, (x0 + x1) / 2, (x1 - x0) / 2
    if style == "flat" then
      k.put(x0 - 0.12, y, 2 * h + 0.24, 0.22, role, PAY)
      local n = max(2, floor(h * 1.6))
      for i = 0, n do k.put(x0 - 0.12 + i * (2 * h - 0.06) / n, y + 0.22, 0.3, 0.24, "wallS") end
      return y + 0.4
    end
    local rise = h * (({steep = 1.3, gothic = 1.7, hip = 0.5, pagoda = 0.5, dome = 0.95})[style] or 0.75)
    for i = 0, 3 do
      local w = style == "dome" and h * sqrt(1 - (i / 4) ^ 2) + 0.12 or h * (1 - (i + 0.4) / 4)
      k.put(m - w, y + rise * i / 4, w * 2, rise / 4 + 0.02, style == "dome" and role or L.gable, {tone = 0.88 + 0.06 * i, cost = i == 0 and true or nil})
    end
    if style ~= "dome" then
      for s = -1, 1, 2 do k.beam(m + s * (h + 0.3), y - 0.2, m, y + rise + 0.08, 0.22, role, {z = 2, tone = 1 - 0.05 * s, cost = s < 0 and true or nil}) end
      if style == "pagoda" then
        for s = -1, 1, 2 do k.beam(m + s * (h + 0.65), y + 0.05, m + s * (h + 0.2), y - 0.16, 0.13, role, {z = 2}) end
        k.put(m - h * 0.4, y + rise * 0.7, h * 0.8, 0.5, "plank")
        for s = -1, 1, 2 do k.beam(m + s * h * 0.75, y + rise * 0.7 + 0.42, m, y + rise + 0.6, 0.18, role, {z = 2}) end
        rise = rise + 0.5
      end
    end
    if style == "gothic" or style == "dome" then k.put(m - 0.04, y + rise, 0.08, 0.55, "coin") end
    return y + rise
  end
  function k.house(x, w, f, role, style)         -- foundation, stories, roof
    k.put(x - 0.12, 0, w + 0.24, 0.2, "base", PAY)
    local h = 1.25
    for i = 0, f - 1 do k.floor(x, 0.2 + i * h, w, h, i == 0 and role or L.up, i == 0 and floor(w / 2.3) or nil) end
    return k.roof(x, x + w, 0.2 + f * h, style or L.roof), 0.2 + f * h
  end
  return k
end
local SPEC = {hut = {2.4, 1}, house = {3.5}, workshop = {3.5, 1}, school = {4.6, 2}, library = {4, 2}, hospital = {4.6, 3, "flat"}, townhall = {5.2, 2}, factory = {5.2, 1, "flat"}, tower = {1.8, 3, "flat"}}
local MAKE = {}
function MAKE.farm(k)
  k.put(0, 0, 4.4, 0.14, "soil", PAY)
  for i = 0, 8 do k.put(0.25 + i * 0.46, 0.14, 0.2, 0.55, "crop", {anim = "crop", phase = i * 0.1, cost = i % 4 == 0 or nil}) end
  for i = 0, 3 do k.put(i * 1.44, 0, 0.09, 0.5, "beam", {z = 2}) end
  k.put(0, 0.32, 4.4, 0.07, "beam", {z = 2})
  return 4.4
end
function MAKE.wall(k, L)
  for i = 0, 2 do
    if L.tier < 2 then k.put(i * 0.42, 0, 0.38, 1.9 + k.r(0, 0.25), "plank", PAY) else k.put(0, i * 0.7, 1.3, 0.7, "wallS", {tone = 0.94 + 0.05 * i, cost = true}) end
  end
  if L.tier > 1 then for i = 0, 1 do k.put(i * 0.9, 2.1, 0.4, 0.35, "wallS") end end
  return 1.3
end
function MAKE.castle(k, L)
  for i = 0, 4 do k.put(1.6, i * 0.55, 4, 0.55, "wallS", {tone = 0.92 + 0.04 * (i % 2), cost = true}) end
  for i = 0, 4 do k.put(1.7 + i * 0.86, 2.75, 0.4, 0.35, "wallS") end
  k.put(3, 0, 1.2, 1.7, "door", {z = 2})
  for i = 0, 2 do k.put(3.15 + i * 0.4, 0, 0.08, 1.7, "metal", {z = 3}) end
  local t = L.up
  L.up = "wallS"
  local y = k.house(0, 1.8, 3, "wallS")
  k.house(5.4, 1.8, 3, "wallS")
  L.up = t
  k.flag(0.86, y - 0.2, 1.1) k.flag(6.26, y - 0.2, 1.1)
  return 7.2
end
function MAKE.skyscraper(k, L)
  local w, n, y, x = 3.6, L.floors, 0.3, 0
  local role = ({"wallS", "metal", "stone"})[L.seed % 3 + 1]
  k.put(-0.15, 0, w + 0.3, 0.3, "stone", PAY)
  for i = 0, n - 1 do
    if i > 3 and (i == floor(n * 0.55) or i == floor(n * 0.8)) then x, w = x + 0.4, w - 0.8 k.put(x - 0.2, y, w + 0.4, 0.12, role, {z = 2}) end
    k.put(x, y, w, 0.42, "glass", {glow = true, tone = 1, cost = true, z = 1})
    k.put(x - 0.05, y + 0.4, w + 0.1, 0.2, role, {tone = 0.95 + 0.08 * (i % 2)})
    if i % 2 == 0 then for q = 0, 2 do k.put(x + q * (w - 0.14) / 2, y, 0.14, 0.42, role, {z = 2}) end end
    y = y + 0.6
  end
  k.put(1.3, 0.3, 1, 0.5, "door", {z = 3})
  if L.seed % 2 == 0 then y = k.roof(x, x + w, y, L.roof) else k.put(x + w * 0.2, y, w * 0.6, 0.5, role) y = y + 0.5 end
  k.put(1.76, y - 0.1, 0.09, 1.5, "metal") k.put(1.7, y + 1.4, 0.2, 0.2, "fire", {anim = "blink"})
  return 3.6
end
function MAKE.windmill(k, L)
  for i = 0, 4 do k.put(0.5 + i * 0.12, i * 0.8, 2 - i * 0.24, 0.8, i < 2 and "wallS" or "plank", {tone = 0.92 + 0.05 * (i % 2), cost = true}) end
  k.put(1.2, 0, 0.6, 1.1, "door", {z = 2}) k.window(1.3, 2, 0.4, 0.5)
  k.roof(0.9, 2.1, 4, "steep")
  for i = 0, 3 do k.put(1.4, 3.6, 0.32, 1.9, "cloth", {anim = "blade", phase = i * 90, rad = 1.05, px = 1.5, py = 4.1, z = 5}) end
  return 3
end
function MAKE.market(k)
  for i = 0, 1 do k.put(i * 3.3, 0, 0.12, 2, "beam", PAY) end
  k.put(0.1, 0, 3.2, 0.75, "plank", PAY)
  for i = 0, 5 do k.put(-0.15 + i * 0.6, 1.9, 0.6, 0.45, "cloth", {tint = i % 2 == 0 and 0.95 or 0.1, z = 2}) end
  for i = 0, 4 do k.put(0.3 + i * 0.6, 0.75, 0.34, 0.26 + 0.1 * (i % 2), i % 2 == 0 and "goods" or "coin") end
  return 3.45
end
function MAKE.well(k)
  k.put(0, 0, 1.5, 0.7, "stone", PAY) k.put(0.15, 0.6, 1.2, 0.12, "glass", {z = 1})
  for i = 0, 1 do k.put(0.05 + i * 1.3, 0.7, 0.1, 1.1, "beam") end
  k.roof(0, 1.5, 1.8, "gable") k.put(0.62, 0.9, 0.26, 0.28, "plank", {z = 1})
  return 1.5
end
function MAKE.campfire(k)
  for s = -1, 1, 2 do k.beam(0.75 - s * 0.5, 0.05, 0.75 + s * 0.4, 0.3, 0.16, "beam", PAY) end
  for i = 0, 2 do k.put(0.42 + i * 0.2, 0.15, 0.26, 0.6 + 0.25 * (i % 2), "fire", {anim = "flame", phase = i, z = 2 + i}) end
  for i = 0, 1 do k.put(-0.4 + i * 1.7, 0, 0.6, 0.25, "plank") end
  k.smoke[1] = {0.75, 1}
  return 1.6
end
function MAKE.monument(k)
  for i = 0, 2 do k.put(i * 0.25, i * 0.4, 1.9 - i * 0.5, 0.4, "stone", {tone = 0.88 + 0.08 * i, cost = true}) end
  k.put(0.55, 1.6, 0.8, 0.8, "gem", {anim = "bob", turn = 40, z = 2})
  return 1.9
end
function MAKE.arch(k)
  for i = 0, 1 do for j = 0, 2 do k.put(i * 2.9, j * 0.8, 0.9, 0.8, "stone", {tone = 0.93 + 0.05 * j, cost = true}) end end
  for i = 0, 6 do local a, b = math.pi * i / 7, math.pi * (i + 1) / 7 k.beam(1.9 + 1.25 * math.cos(a), 2.3 + 1.1 * sin(a), 1.9 + 1.25 * math.cos(b), 2.3 + 1.1 * sin(b), 0.4, "stone") end
  k.put(-0.1, 3.5, 4, 0.5, "stone", PAY) k.put(1.6, 3.55, 0.6, 0.4, "gem", {z = 2}) k.flag(0.3, 4, 1) k.flag(3.3, 4, 1)
  return 3.8
end
function MAKE.landmark(k, L)                    -- a great temple in the style of the land
  for i = 0, 2 do k.put(i * 0.3, i * 0.25, 7 - i * 0.6, 0.25, "stone", {tone = 0.85 + 0.07 * i, cost = true}) end
  for i = 0, 5 do k.put(0.8 + i * 1.02, 0.75, 0.34, 2.2, "stone", {tone = 1.06, cost = i % 2 == 0 or nil}) end
  k.put(1.1, 0.75, 4.8, 2.2, "wallS", {tone = 0.6, z = -1}) k.put(3, 0.75, 1, 1.6, "door", {z = 1})
  k.put(0.6, 2.95, 5.8, 0.35, "stone", PAY)
  local y = k.roof(0.6, 6.4, 3.3, L.roof == "flat" and "dome" or L.roof)
  k.put(3.3, y + 0.5, 0.4, 0.4, "gem", {anim = "bob", turn = 60})
  return 7
end
function D.parts(bp, L)                         -- groups of parts, width, number of parts, chimneys
  local k = builder(L)
  local w
  if MAKE[bp] then w = MAKE[bp](k, L)
  else
    local q = SPEC[bp]
    w = q[1]
    local top, y = k.house(0, w, q[2] or L.floors, L.low, q[3])
    if bp == "house" or bp == "workshop" or bp == "factory" then
      for i = 0, bp == "factory" and 1 or 0 do
        k.put(w * 0.72 - i * 1.6, y + 0.1, 0.4, bp == "factory" and 2.2 or 1, "wallS", {z = -1})
        k.smoke[i + 1] = {w * 0.72 + 0.2 - i * 1.6, y + (bp == "factory" and 2.4 or 1.2)}
      end
    elseif bp == "townhall" or bp == "tower" then k.flag(w / 2, top - 0.1, 1.4)
    elseif bp == "hospital" then for i = 0, 1 do k.put(w / 2 - 0.4 + i * 0.27, y - 0.95 - i * 0.27 + 0.27, 0.8 - i * 0.54, 0.26 + i * 0.54, "cloth", {fix = {0.9, 0.15, 0.15}, z = 4}) end
    elseif bp == "school" then k.put(w / 2 - 0.2, top, 0.4, 0.4, "coin")
    elseif bp == "library" then for i = 0, 3 do k.put(w / 2 - 0.4 + i * 0.2, y - 0.1, 0.16, 0.5 + 0.1 * (i % 2), "cloth", {tint = 0.3 * i, z = 3}) end end
    if bp == "townhall" then k.put(w / 2 - 0.3, y - 0.35, 0.6, 0.6, "coin", {z = 4}) end
  end
  local groups = {}
  for i, p in ipairs(k.parts) do
    if p.cost or i == 1 then p.cost = true groups[#groups + 1] = {p} else local g = groups[#groups] g[#g + 1] = p end
  end
  return groups, w, #k.parts, k.smoke
end
function D.tier(s) return s.know.steel and 4 or s.know.metal and s.know.brick and 3 or s.know.brick and 2 or 1 end
function D.look(s, bp)                          -- the style follows the land, the knowledge and a bit of chance
  local wood, stone, t = K.local_(s, "wood"), K.local_(s, "stone"), D.tier(s)
  s.win = s.win or rnd(5)
  return {tier = t, seed = rnd(100000), wood = wood, win = rnd() < 0.75 and s.win or rnd(5), floors = bp == "skyscraper" and 3 + floor(S.limit(s) / 2) or min(4, t),
    roof = rnd() < 0.2 and U.pick({"gable", "steep", "hip", "flat"}) or K.stone[stone] and K.stone[stone].roof or K.wood[wood] and K.wood[wood].roof or "gable",
    low = t > 1 and "wallS" or "plank", up = (t > 2 and wood ~= "cherry" and wood ~= "pine") and "wallS" or "plank", gable = t > 2 and "wallS" or "plank",
    paint = t > 1 and rnd() < 0.35 and U.pick({{0.95, 0.9, 0.8}, {0.85, 0.55, 0.45}, {0.6, 0.72, 0.8}}) or nil}
end
