---------------------------------------------------------------- styles, towers and the modern city
for k, v in pairs({skyscraper = "skyscraper", arch = "triumphal arch", aqueduct = "aqueduct", landmark = "landmark", library = "library",
  hospital = "hospital", greenhouse = "greenhouse", powerplant = "power plant", observatory = "observatory", launchpad = "rocket pad",
  machine = "machine"}) do BUILD[k] = v end
for k, v in pairs({skyscraper = 4.4, arch = 3.6, aqueduct = 5.6, landmark = 6, library = 3.8, hospital = 4, greenhouse = 3.6, powerplant = 4.6,
  observatory = 3.2, launchpad = 3.4, machine = 1.7}) do WIDTH[k] = v end
for k, v in pairs({skyscraper = 12, arch = 8, aqueduct = 9, landmark = 16, library = 9, hospital = 9, greenhouse = 5, powerplant = 10,
  observatory = 7, launchpad = 14, machine = 4}) do COST[k] = v end
D.BACK = {skyscraper = true, landmark = true, aqueduct = true, powerplant = true, observatory = true, factory = true, windmill = true, castle = true, launchpad = true}
ROLE.concrete = {mats = {"stone", "brick"}, tone = 1.05}
ROLE.steel    = {mats = {"metal", "stone"}, tone = 0.85}
ROLE.pane     = {mats = {"stone"}, fix = {0.48, 0.70, 0.86}, tint = 0.08}
ROLE.garden   = {mats = {"fiber", "wood"}, fix = {0.32, 0.56, 0.26}}
ROLE.water    = {mats = {"stone"}, fix = {0.36, 0.66, 0.92}}
ROLE.white    = {mats = {"stone"}, fix = {0.93, 0.93, 0.92}}
ROLE.lampred  = {mats = {"stone"}, fix = {0.95, 0.2, 0.18}}

---- a town's building style: starts with the land, changes when an architect has an idea
ST.BASE = {
  oak    = {win = "cross", facade = "plain", dormer = true, crown = "deco"},
  maple  = {win = "arched", facade = "bands", arcade = true, crown = "terrace"},
  pine   = {win = "shutter", facade = "plain", dormer = true, crown = "slant"},
  cherry = {win = "lattice", facade = "plain", balcony = true, crown = "pagoda"},
  ebony  = {win = "arched", facade = "pilaster", crown = "gothic"},
  birch  = {win = "shutter", facade = "checker", balcony = true, crown = "dome"},
}
ST.WIN = {"cross", "arched", "shutter", "lattice", "round", "ribbon"}
ST.FACADE = {"plain", "bands", "checker", "pilaster"}
ST.CROWN = {"deco", "terrace", "slant", "pagoda", "gothic", "dome", "pyramid", "garden"}
ST.ROOF = {"gable", "steep", "hip", "pagoda", "gothic", "barn", "flat", "dome"}
ST.PAINT = {{0.93, 0.90, 0.82}, {0.88, 0.62, 0.45}, {0.62, 0.75, 0.85}, {0.92, 0.80, 0.52}, {0.70, 0.80, 0.62}, {0.88, 0.66, 0.68}, {0.72, 0.64, 0.80}, {0.95, 0.95, 0.95}}
ST.WORDS = {cross = "cross windows", arched = "arched windows", shutter = "windows with shutters", lattice = "lattice windows", round = "diamond windows", ribbon = "ribbon windows",
  bands = "striped walls", checker = "checkered walls", pilaster = "tall pillars", plain = "clean walls"}
function ST.of(s)
  if not s.style then
    local b = ST.BASE[K.local_(s, "wood")] or ST.BASE.oak
    s.style = {v = 1, score = 0}
    for k, v in pairs(b) do s.style[k] = v end
  end
  return s.style
end
function ST.invent(s)                            -- a new style: some things change, the taste of the town decides
  local o, n = ST.of(s), {}
  for k, v in pairs(o) do n[k] = v end
  local new = {}
  local function try_(p, f) if rnd() < p then f() end end
  try_(0.6, function() n.win = U.pick(ST.WIN) new[#new + 1] = ST.WORDS[n.win] end)
  try_(0.5, function() n.facade = U.pick(ST.FACADE) new[#new + 1] = ST.WORDS[n.facade] end)
  try_(0.45, function() n.roof = U.pick(ST.ROOF) new[#new + 1] = n.roof .. " roofs" end)
  try_(0.5, function() n.crown = U.pick(ST.CROWN) end)
  try_(0.35, function() n.balcony = not n.balcony if n.balcony then new[#new + 1] = "balconies" end end)
  if s.know.arch then try_(0.4, function() n.arcade = not n.arcade if n.arcade then new[#new + 1] = "arcades" end end) end
  try_(0.3, function() n.dormer = not n.dormer end)
  if s.know.paint then try_(0.6, function() n.paint = U.pick(ST.PAINT) new[#new + 1] = "painted walls" end) end
  n.score = rnd() + 0.12 * #new
  if #new == 0 or n.score < o.score * 0.8 then return end
  n.v, n.name = o.v + 1, T.word()
  s.style = n
  return n, new
end

---- more abilities for the builder
function D.extend(k)
  local L = k.look
  local win = L.win or "cross"
  function k.arc(xm, y, r, t, role, n, o)        -- a round arch from wedge-shaped stones
    n = k.detail == 1 and 4 or n or 6
    for i = 0, n - 1 do
      local p, q = math.pi * i / n, math.pi * (i + 1) / n
      local b = k.beam(xm + r * math.cos(p), y + r * sin(p), xm + r * math.cos(q), y + r * sin(q), t, role, o)
      b.tone = i % 2 == 0 and 1.04 or 0.92
      b.w = b.w * 1.12
    end
  end
  function k.window(x, y, w, h)
    if win == "round" and h < 1 then
      k.put(x, y, w, h, "base", {z = 1, tone = 1.1})
      local q = min(w, h) * 0.66
      k.put(x + w / 2 - q / 2, y + h / 2 - q / 2, q, q, "glass", {rot = 45, glow = true, z = 2})
    elseif win == "shutter" then
      k.put(x + w * 0.2, y, w * 0.6, h, "glass", {glow = true, z = 1})
      k.put(x, y, w * 0.2, h, "door", {tone = 0.9, tint = 0.55, z = 2}) k.put(x + w * 0.8, y, w * 0.2, h, "door", {tone = 0.9, tint = 0.55, z = 2})
    else
      k.put(x, y, w, h, "glass", {glow = true, z = 1})
      if win == "cross" or win == "lattice" then k.put(x + w / 2 - 0.03, y, 0.06, h, "beam", {deco = 2, z = 2}) end
      if win == "lattice" then k.put(x, y + h * 0.5 - 0.03, w, 0.06, "beam", {deco = 2, z = 2}) end
      if win == "arched" then
        k.put(x + w * 0.16, y + h, w * 0.68, w * 0.24, "glass", {glow = true, z = 1, deco = 1})
        k.beam(x - 0.03, y + h, x + w * 0.3, y + h + w * 0.32, 0.09, "stone", {deco = 2, z = 2, tone = 1.1})
        k.beam(x + w * 0.7, y + h + w * 0.32, x + w + 0.03, y + h, 0.09, "stone", {deco = 2, z = 2, tone = 1.1})
      end
    end
    if L.flowers then k.put(x - 0.04, y - 0.07, w + 0.08, 0.14, "goods", {deco = 2, z = 3, tone = 1.05}) end
  end
  function k.balcony(x, y, w)
    k.put(x, y, w, 0.1, "beam", {deco = 1, z = 5}) k.put(x, y + 0.42, w, 0.07, "beam", {deco = 2, z = 5})
    for i = 0, 2 do k.put(x + 0.02 + i * (w - 0.1) / 2, y + 0.1, 0.06, 0.32, "beam", {deco = 2, z = 5}) end
  end
  function k.arcade(x, y, w, h, n)               -- columns with arches in front of the ground floor
    local step = w / n
    for i = 0, n do k.put(x + i * step - 0.09, y, 0.18, h - step * 0.42, "stone", {z = 5, tone = 1.08, deco = 1}) end
    for i = 0, n - 1 do k.arc(x + (i + 0.5) * step, y + h - step * 0.45, step * 0.42, 0.13, "stone", 4, {z = 5, deco = 2}) end
    k.put(x - 0.12, y + h, w + 0.24, 0.12, "stone", {z = 5, deco = 1})
  end
  function k.dormer(x, y)
    k.put(x - 0.3, y, 0.6, 0.55, L.gable or "plank", {z = 4, deco = 2}) k.put(x - 0.16, y + 0.1, 0.32, 0.34, "glass", {glow = true, z = 5, deco = 2})
    k.beam(x - 0.42, y + 0.5, x, y + 0.82, 0.12, L.cover, {z = 5, deco = 2}) k.beam(x, y + 0.82, x + 0.42, y + 0.5, 0.12, L.cover, {z = 5, deco = 2, tone = 0.9})
  end
  function k.antenna(x, y, h)
    k.put(x - 0.04, y, 0.08, h, "steel", {deco = 1}) k.put(x - 0.07, y + h, 0.14, 0.14, "lampred", {anim = "blink", deco = 1, z = 3})
  end
  function k.tree(x, y, s)
    k.put(x - 0.05 * s, y, 0.1 * s, 0.4 * s, "beam", {deco = 2, z = 3}) k.put(x - 0.3 * s, y + 0.35 * s, 0.6 * s, 0.5 * s, "garden", {deco = 1, z = 3, tone = 1})
  end
end
-- colors of a wall piece: the pattern of the style
function D.pattern(L, course, i)
  local f = L.facade
  if f == "bands" then return course % 2 == 0 and 0.80 or 1.07 end
  if f == "checker" then return (course + i) % 2 == 0 and 0.86 or 1.08 end
  return course % 2 == 0 and 0.94 or 1.03
end

---- skyscrapers: a lobby, floors with setbacks, and a crown in the style of the land
function D.skyscraper(k, L, w)
  local wall = ({pine = "steel", birch = "concrete", cherry = "plank", oak = "wallS", maple = "concrete", ebony = "stone"})[L.wood] or "concrete"
  local glassy = wall == "steel"
  local n = L.floors
  local crown = L.crown or "deco"
  local tiers = n >= 12 and 3 or n >= 8 and 2 or 1
  if crown == "terrace" then tiers = max(2, min(5, floor(n / 3))) elseif crown == "slant" then tiers = 1 end
  k.put(0, 0, w, 0.18, "base")
  local a, W0 = 0.2, w - 0.4
  local doorX = W0 / 2 - 0.55
  k.wall(a, 0.18, W0, 1.7, {{x = doorX, y = 0, w = 1.1, h = 1.35, kind = "gate"}, {x = 0.3, y = 0.3, w = 0.8, h = 1.0, kind = "shop"}, {x = W0 - 1.1, y = 0.3, w = 0.8, h = 1.0, kind = "shop"}}, wall, 1.7)
  k.put(a + doorX, 0.18, 1.1, 1.35, "glass", {glow = true, z = 1}) k.put(a + 0.3, 0.48, 0.8, 1.0, "glass", {glow = true, z = 1}) k.put(a + W0 - 1.1, 0.48, 0.8, 1.0, "glass", {glow = true, z = 1})
  k.put(a + doorX - 0.25, 1.6, 1.6, 0.14, "cloth", {z = 4, deco = 1})
  local y, f = 1.88, 0
  local per, panes = n / tiers, k.detail >= 3 and 3 or k.detail == 2 and 2 or 1
  local top, fw = y, W0
  for t = 1, tiers do
    fw = W0 * (1 - (t - 1) * (crown == "terrace" and 0.17 or 0.2))
    local x0 = w / 2 - fw / 2
    local count = floor(per * t + 0.5) - floor(per * (t - 1) + 0.5)
    local y0 = y
    for i = 1, count do
      f = f + 1
      local band = glassy and 0.16 or 0.36
      k.put(x0, y, fw, band, wall, {tone = L.facade == "bands" and (f % 2 == 0 and 0.82 or 1.05) or 0.96 + 0.05 * (f % 2), wall = true})
      for q = 0, panes - 1 do k.put(x0 + 0.05 + q * (fw - 0.1) / panes, y + band, (fw - 0.1) / panes - (panes > 1 and 0.05 or 0), 0.98 - band, "pane", {glow = true, tone = 1}) end
      if crown == "pagoda" and i % 3 == 0 then
        k.beam(x0 - 0.4, y + 1.12, x0 + 0.1, y + 0.96, 0.12, "tile", {z = 3, deco = 1}) k.beam(x0 + fw - 0.1, y + 0.96, x0 + fw + 0.4, y + 1.12, 0.12, "tile", {z = 3, deco = 1})
        k.put(x0 - 0.05, y + 0.92, fw + 0.1, 0.1, "tile", {z = 3, deco = 1})
      end
      y = y + 0.98
    end
    local np = glassy and 0 or L.facade == "pilaster" and 5 or crown == "gothic" and 4 or 3
    for q = 0, np - 1 do k.put(x0 + q * (fw - 0.14) / (np - 1), y0, 0.14, y - y0, wall, {z = 2, tone = 1.1, deco = 1}) end
    k.put(x0 - 0.08, y, fw + 0.16, 0.16, glassy and "steel" or "stone", {z = 3, tone = 0.9})
    y = y + 0.16
    if (crown == "terrace" or crown == "garden") and t < tiers then k.tree(x0 + 0.2, y, 0.8) k.tree(x0 + fw - 0.2, y, 0.8) end
    top = y
  end
  local m = w / 2
  if n >= 8 then k.put(w - a - 0.02, 1.9, 0.26, 0.5, "glass", {anim = "lift", y1 = top - 0.7, glow = true, deco = 2, z = 4}) end
  local h2 = fw / 2
  if crown == "gothic" then
    k.beam(m - h2 * 0.8, top, m, top + 2.4, 0.2, "sheet", {z = 3}) k.beam(m, top + 2.4, m + h2 * 0.8, top, 0.2, "sheet", {z = 3, tone = 0.9}) k.gable(m, top, h2 * 0.75, 2.2, wall, 3)
    for _, x in ipairs({m - h2, m + h2 - 0.2}) do k.put(x, top, 0.2, 0.9, wall, {deco = 1}) k.put(x + 0.03, top + 0.85, 0.14, 0.14, "metal", {rot = 45, deco = 1}) end
    k.antenna(m, top + 2.4, 0.9)
  elseif crown == "pagoda" then
    k.put(m - h2 * 0.55, top, h2 * 1.1, 0.6, "plank") k.roof(m - h2 * 0.75, m + h2 * 0.75, top + 0.6, "pagoda", 1.5, "tile") k.antenna(m, top + 2.2, 0.7)
  elseif crown == "dome" then k.roof(m - h2 * 0.8, m + h2 * 0.8, top, "dome", 1.3, "sheet") k.antenna(m, top + 1.7, 0.6)
  elseif crown == "slant" then
    k.beam(m - h2, top + 0.05, m + h2, top + 1.5, 0.2, "steel", {z = 3})
    for i = 0, 2 do local x = m - h2 + 0.3 + i * fw / 3 k.put(x, top, fw / 3 - 0.05, 0.35 + i * 0.42, "pane", {glow = true}) end
    k.antenna(m + h2 - 0.15, top + 1.5, 1.2)
  elseif crown == "terrace" or crown == "garden" then
    k.put(m - h2 * 0.6, top, h2 * 1.2, 0.8, "stone") k.put(m - h2 * 0.7, top + 0.8, h2 * 1.4, 0.13, "coin", {deco = 1}) k.tree(m - h2 * 0.8, top, 0.9) k.tree(m + h2 * 0.8, top, 0.9) k.flagpole(m, top + 0.93, 1.3)
  elseif crown == "pyramid" then
    for i = 0, 2 do k.put(m - h2 * (0.85 - i * 0.27), top + i * 0.5, h2 * 2 * (0.85 - i * 0.27), 0.5, i % 2 == 0 and "coin" or "pane", {glow = i == 1 or nil}) end
    k.antenna(m, top + 1.5, 0.8)
  else                                           -- deco: steps and a needle
    for i = 0, 2 do k.put(m - h2 * (0.7 - i * 0.2), top + i * 0.42, h2 * 2 * (0.7 - i * 0.2), 0.42, i % 2 == 0 and wall or "metal", {tone = 1.05}) end
    k.put(m - 0.12, top + 1.26, 0.24, 0.8, "metal", {deco = 1}) k.antenna(m, top + 2.0, 1.1)
  end
end

---- arches and water
function D.arch(k, L, w)
  k.put(0, 0, w, 0.18, "base")
  local r = 0.8
  for _, x in ipairs({0.2, w - 1.1}) do
    k.wall(x, 0.18, 0.9, 1.75, {}, "stone", 0.6) k.put(x - 0.07, 1.6, 1.04, 0.13, "stone", {deco = 1, z = 2, tone = 0.88})
    k.put(x + 0.25, 0.5, 0.4, 0.9, "cloth", {deco = 1, z = 2})
  end
  k.put(0.2, 1.93, 0.62, 0.95, "stone", {tone = 0.98}) k.put(w - 0.82, 1.93, 0.62, 0.95, "stone", {tone = 0.98})
  k.arc(w / 2, 1.88, r + 0.12, 0.26, "stone", 7, {z = 2})
  k.put(0.1, 2.88, w - 0.2, 0.17, "stone", {z = 3, tone = 0.88}) k.put(0.25, 3.05, w - 0.5, 0.6, "stone", {tone = 1.05}) k.put(0.1, 3.65, w - 0.2, 0.13, "stone", {tone = 0.88})
  for i = 0, 3 do k.put(0.55 + i * 0.68, 3.2, 0.34, 0.28, "coin", {deco = 2, z = 2}) end
  k.put(w / 2 - 0.45, 3.78, 0.9, 0.3, "metal", {deco = 1}) k.put(w / 2 - 0.3, 4.08, 0.24, 0.5, "metal", {deco = 1}) k.put(w / 2 + 0.05, 4.08, 0.3, 0.36, "metal", {deco = 2}) k.flagpole(w / 2 - 0.04, 4.08, 1.1)
end
function D.aqueduct(k, L, w)
  local n = 3
  local s = w / n
  for i = 0, n do k.put(max(0, min(w - 0.4, i * s - 0.2)), 0, 0.4, 2.6, "stone", {tone = i % 2 == 0 and 0.94 or 1.03}) end
  for i = 0, n - 1 do k.arc((i + 0.5) * s, 2.35, s / 2 - 0.12, 0.24, "stone", 6, {z = 2}) end
  k.put(-0.1, 3.18, w + 0.2, 0.3, "stone", {tone = 0.9, z = 3}) k.put(0, 3.48, w, 0.14, "water", {anim = "wave2"}) k.put(-0.1, 3.48, 0.14, 0.24, "stone", {deco = 1, z = 3}) k.put(w - 0.04, 3.48, 0.14, 0.24, "stone", {deco = 1, z = 3})
end

---- one great landmark for every land
local LM = {}
D.LMNAME = {oak = "Great Tree Hall", maple = "Golden Ziggurat", pine = "Long Hall", cherry = "Blossom Temple", ebony = "Cathedral", birch = "White Rotunda"}
function LM.oak(k, L, w)
  local m = w / 2
  k.beam(m - 1.6, 0, m - 0.7, 0.9, 0.4, "beam", {tone = 1.1}) k.beam(m + 0.7, 0.9, m + 1.6, 0, 0.4, "beam", {tone = 1.1})
  for i = 0, 3 do k.put(m - 0.95 + i * 0.06, i * 1.05, 1.9 - i * 0.12, 1.05, "beam", {tone = 1.05 + 0.1 * (i % 2)}) end
  k.put(m - 0.35, 0, 0.7, 1.3, "door", {z = 2}) k.arc(m, 1.28, 0.36, 0.1, "plank", 4, {z = 3, deco = 1}) k.window(m - 0.7, 2.0, 0.42, 0.5) k.window(m + 0.25, 2.7, 0.42, 0.5)
  k.beam(m - 0.6, 3.6, m - 2.2, 4.6, 0.3, "beam", {tone = 1.05}) k.beam(m + 0.6, 3.6, m + 2.2, 4.6, 0.3, "beam", {tone = 1.05})
  k.put(m - 2.9, 4.5, 1.7, 0.12, "plank") k.put(m - 2.7, 4.62, 1.2, 0.9, "plank", {tone = 1.1}) k.window(m - 2.3, 4.85, 0.4, 0.4) k.beam(m - 2.95, 5.5, m - 2.1, 6.0, 0.16, "thatch", {z = 5}) k.beam(m - 2.1, 6.0, m - 1.25, 5.5, 0.16, "thatch", {z = 5})
  for i, q in ipairs({{-1.2, 4.3, 3.6, 0.9}, {-0.4, 5.1, 3.2, 0.9}, {-1.0, 5.9, 2.8, 0.8}, {-0.3, 6.6, 1.7, 0.6}, {1.3, 4.7, 1.6, 0.8}}) do k.put(m + q[1], q[2], q[3], q[4], "garden", {tone = 0.86 + 0.08 * i, z = 3}) end
  for i = 0, 2 do k.put(m - 0.9 + i * 1.1, 4.0 - 0.2 * (i % 2), 0.2, 0.26, "glass", {lamp = true, deco = 2, z = 5}) end
end
function LM.maple(k, L, w)
  for i = 0, 4 do
    local hw = w / 2 - i * 0.58
    k.put(w / 2 - hw, i * 0.95, hw * 2, 0.95, "stone", {tone = i % 2 == 0 and 0.94 or 1.05}) k.put(w / 2 - hw - 0.05, i * 0.95 + 0.83, hw * 2 + 0.1, 0.12, "coin", {deco = 2, z = 2, tone = 0.9})
    if i < 3 then k.tree(w / 2 - hw + 0.28, (i + 1) * 0.95, 0.75) k.tree(w / 2 + hw - 0.28, (i + 1) * 0.95, 0.75) end
  end
  for i = 0, 5 do k.put(w / 2 - 0.45 + i * 0.03, i * 0.63, 0.9 - i * 0.06, 0.63, "base", {z = 3, tone = 1.1 + 0.08 * (i % 2)}) end
  k.put(w / 2 - 0.5, 4.75, 1.0, 0.9, "wallS") k.put(w / 2 - 0.2, 4.75, 0.4, 0.65, "door", {z = 2}) k.put(w / 2 - 0.65, 5.65, 1.3, 0.16, "coin", {z = 2}) k.put(w / 2 - 0.3, 5.9, 0.6, 0.6, "coin", {anim = "bob", turn = 16, z = 3})
end
function LM.pine(k, L, w)
  k.put(0, 0, w, 0.2, "base") k.wall(0.4, 0.2, w - 0.8, 1.2, {{x = (w - 0.8) / 2 - 0.5, y = 0, w = 1.0, h = 1.2, kind = "door"}}, "plank", 0.4)
  for i = 0, 5 do local x = 0.65 + i * 0.85 if abs(x - w / 2) > 0.7 then k.put(x - 0.17, 0.65, 0.34, 0.34, i % 2 == 0 and "cloth" or "metal", {rot = 45, deco = 1, z = 3}) end end
  local top = 4.6
  k.gable(w / 2, 1.4, w / 2 - 0.2, top - 1.4, "plank", 5) k.beam(-0.35, 1.0, w / 2 + 0.12, top + 0.1, 0.3, "shingle", {z = 4}) k.beam(w / 2 - 0.12, top + 0.1, w + 0.35, 1.0, 0.3, "shingle", {z = 4, tone = 0.68})
  k.beam(w / 2, top - 0.1, w / 2 - 0.6, top + 0.75, 0.16, "beam", {z = 5, tone = 1.2}) k.beam(w / 2, top - 0.1, w / 2 + 0.6, top + 0.75, 0.16, "beam", {z = 5, tone = 1.2})
  k.put(w / 2 - 0.35, 2.3, 0.7, 0.7, "glass", {rot = 45, glow = true, z = 3}) k.put(w / 2 - 0.12, 2.53, 0.24, 0.24, "coin", {rot = 45, z = 4, deco = 1})
  k.smoke = {{w / 2, top + 0.4}}
  for i = -1, 1, 2 do k.put(w / 2 + i * 0.95 - 0.05, 0.2, 0.1, 1.5, "beam", {z = 5, deco = 1}) k.put(w / 2 + i * 0.95 - 0.1, 1.7, 0.2, 0.3, "fire", {anim = "flame", phase = i, z = 5, deco = 1}) end
end
function LM.cherry(k, L, w)
  k.put(0.6, 0, w - 1.2, 0.35, "base") k.put(0.9, 0.35, w - 1.8, 0.2, "stone")
  local y, hw = 0.55, 1.45
  for i = 0, 4 do
    local h = i == 0 and 1.15 or 0.62
    k.put(w / 2 - hw, y, hw * 2, h, "plank", {tone = 1.0 + 0.05 * (i % 2)})
    if i == 0 then k.put(w / 2 - 0.35, y, 0.7, 1.0, "door", {z = 2}) else k.put(w / 2 - 0.2, y + 0.14, 0.4, 0.34, "glass", {glow = true, z = 2}) end
    y = y + h
    k.put(w / 2 - hw - 0.3, y, hw * 2 + 0.6, 0.15, "tile", {z = 3}) k.beam(w / 2 - hw - 0.62, y + 0.24, w / 2 - hw - 0.2, y + 0.06, 0.13, "tile", {z = 3}) k.beam(w / 2 + hw + 0.2, y + 0.06, w / 2 + hw + 0.62, y + 0.24, 0.13, "tile", {z = 3})
    y = y + 0.15
    hw = hw - 0.22
  end
  k.put(w / 2 - 0.07, y, 0.14, 1.1, "coin", {z = 2}) for i = 0, 2 do k.put(w / 2 - 0.2, y + 0.2 + i * 0.27, 0.4, 0.09, "coin", {deco = 1, z = 3}) end
  for _, x in ipairs({0.0, 0.95}) do k.put(x, 0, 0.14, 2.0, "door", {tint = 0, tone = 1.1, fix = {0.80, 0.22, 0.16}, z = 4}) end          -- the gate
  k.put(-0.25, 2.0, 1.6, 0.16, "door", {fix = {0.80, 0.22, 0.16}, tint = 0, z = 4}) k.put(-0.05, 1.6, 1.2, 0.11, "door", {fix = {0.80, 0.22, 0.16}, tint = 0, z = 4, deco = 1})
  k.put(w - 0.65, 0, 0.12, 0.9, "beam", {z = 3, deco = 1}) k.put(w - 1.2, 0.85, 1.25, 0.6, "goods", {fix = {0.96, 0.68, 0.78}, z = 3, deco = 1})
end
function LM.ebony(k, L, w)
  k.put(0, 0, w, 0.22, "base")
  k.wall(1.3, 0.22, w - 2.6, 3.0, {{x = (w - 2.6) / 2 - 0.5, y = 0, w = 1.0, h = 1.5, kind = "door"}}, "stone", 1.0)
  k.arc(w / 2, 1.72, 0.55, 0.16, "stone", 5, {z = 3}) k.put(w / 2 - 0.42, 2.25, 0.84, 0.84, "glass", {glow = true, z = 2, rot = 45, fix = {0.75, 0.45, 0.85}}) k.put(w / 2 - 0.42, 2.25, 0.84, 0.84, "glass", {glow = true, z = 2, fix = {0.5, 0.55, 0.9}, deco = 1})
  k.gable(w / 2, 3.22, (w - 2.6) / 2, 1.6, "stone", 3) k.beam(1.1, 3.1, w / 2, 4.9, 0.2, "sheet", {z = 4}) k.beam(w / 2, 4.9, w - 1.1, 3.1, 0.2, "sheet", {z = 4, tone = 0.8})
  for i = 0, 1 do
    local x = i * (w - 1.3)
    k.wall(x, 0.22, 1.3, 4.6, {{x = 0.5, y = 1.0, w = 0.3, h = 1.1, kind = "window"}, {x = 0.5, y = 2.9, w = 0.3, h = 1.1, kind = "window"}}, "stone", 1.3)
    k.put(x - 0.08, 4.82, 1.46, 0.16, "stone", {z = 3, tone = 0.85})
    k.gable(x + 0.65, 4.98, 0.6, 2.5, "stone", 4) k.beam(x - 0.02, 4.95, x + 0.65, 7.6, 0.17, "sheet", {z = 4}) k.beam(x + 0.65, 7.6, x + 1.32, 4.95, 0.17, "sheet", {z = 4, tone = 0.8}) k.put(x + 0.61, 7.55, 0.08, 0.5, "metal", {deco = 1}) k.put(x + 0.5, 7.75, 0.3, 0.07, "metal", {deco = 1})
  end
end
function LM.birch(k, L, w)
  for i = 0, 2 do k.put(i * 0.25, i * 0.17, w - i * 0.5, 0.17, "base", {tone = 1.05 + 0.08 * i}) end
  k.put(1.0, 0.51, w - 2.0, 2.3, "wallS", {tone = 0.8}) k.put(w / 2 - 0.45, 0.51, 0.9, 1.7, "door", {z = 2})
  for i = 0, 6 do local x = 0.75 + i * (w - 1.7) / 6 k.put(x, 0.51, 0.24, 2.2, "stone", {z = 3, tone = 1.12}) k.put(x - 0.06, 2.62, 0.36, 0.13, "stone", {z = 4, deco = 2}) end
  k.put(0.5, 2.75, w - 1.0, 0.3, "stone", {z = 4}) k.put(1.0, 3.05, w - 2.0, 0.6, "stone", {tone = 0.94})
  for i = 0, 4 do k.put(1.3 + i * 0.75, 3.15, 0.36, 0.4, "glass", {glow = true, deco = 2, z = 2}) end
  k.roof(1.15, w - 1.15, 3.65, "dome", 1.8, "tile") k.put(w / 2 - 0.2, 5.75, 0.4, 0.4, "coin", {anim = "bob", turn = 20, z = 3})
end
function D.landmark(k, L, w) (LM[L.wood] or LM.oak)(k, L, w) end

---- the modern town
function D.library(k, L, w)
  k.put(0, 0, w, 0.2, "base") k.put(0.15, 0.2, w - 0.3, 0.14, "base", {tone = 0.95})
  local a, W0 = 0.35, w - 0.7
  k.wall(a, 0.34, W0, 2.0, {{x = W0 / 2 - 0.4, y = 0, w = 0.8, h = 1.4, kind = "door"}, {x = 0.3, y = 0.5, w = 0.5, h = 0.9, kind = "window"}, {x = W0 - 0.8, y = 0.5, w = 0.5, h = 0.9, kind = "window"}}, "wallS", 0.65)
  for _, x in ipairs({0.25, 1.15, w - 1.37, w - 0.47}) do k.put(x, 0.34, 0.22, 2.0, "stone", {z = 3, tone = 1.1, deco = 1}) end
  k.put(0.1, 2.34, w - 0.2, 0.2, "stone", {z = 4, tone = 0.92})
  local cs = {{0.8, 0.25, 0.2}, {0.2, 0.45, 0.8}, {0.95, 0.75, 0.25}, {0.3, 0.6, 0.35}, {0.6, 0.35, 0.7}, {0.9, 0.55, 0.3}, {0.3, 0.65, 0.7}}
  for i = 0, 6 do k.put(0.62 + i * 0.37, 2.54, 0.33, 0.75 + 0.18 * ((i * 5) % 3), "cloth", {fix = cs[i + 1], tint = 0, deco = i % 2 == 0 and 0 or 1}) end       -- giant books
  k.put(0.5, 2.54, 0.1, 1.2, "beam", {deco = 1}) k.put(w - 0.6, 2.54, 0.1, 1.2, "beam", {deco = 1})
end
function D.hospital(k, L, w)
  k.put(0, 0, w, 0.18, "base")
  local a, W0 = 0.2, w - 0.4
  for f = 0, 1 do
    local op = {{x = 0.3, y = 0.55, w = 0.6, h = 0.7, kind = "window"}, {x = W0 - 0.9, y = 0.55, w = 0.6, h = 0.7, kind = "window"}}
    if f == 0 then op[3] = {x = W0 / 2 - 0.5, y = 0, w = 1.0, h = 1.35, kind = "door"} end
    k.wall(a, 0.18 + f * 1.62, W0, 1.5, op, "white", 0.8) k.put(a - 0.05, 1.68 + f * 1.62, W0 + 0.1, 0.12, "stone", {z = 2})
  end
  k.put(w / 2 - 0.12, 2.0, 0.24, 0.8, "lampred", {z = 4}) k.put(w / 2 - 0.4, 2.28, 0.8, 0.24, "lampred", {z = 4})
  k.put(a, 3.42, W0, 0.3, "white", {tone = 0.9}) k.antenna(w - 0.7, 3.72, 0.7) k.put(0.5, 3.72, 0.8, 0.3, "steel", {deco = 2})
end
function D.greenhouse(k, L, w)
  k.put(0, 0, w, 0.25, "base") k.put(0.15, 0.25, w - 0.3, 1.1, "glass", {alpha = 0.5, glow = true, z = 5})
  local m, r = w / 2, w / 2 - 0.15
  for i = 0, 2 do local hw = r * sqrt(max(0, 1 - ((i + 0.5) / 3) ^ 2)) k.put(m - hw, 1.35 + i * 0.4, hw * 2, 0.4, "glass", {alpha = 0.5, glow = true, z = 5}) end
  k.arc(m, 1.35, r, 0.1, "beam", 8, {z = 6}) for i = 0, 3 do k.put(0.12 + i * (w - 0.34) / 3, 0.25, 0.1, 1.1, "beam", {z = 6, deco = 1}) end
  for i = 0, 4 do k.put(0.4 + i * 0.62, 0.25, 0.4, 0.9 + 0.3 * (i % 2), "crop", {anim = "crop", phase = i * 0.17, z = 3}) end
end
function D.powerplant(k, L, w)
  k.put(0, 0, w, 0.2, "base")
  for i, hw in ipairs({0.95, 0.8, 0.7, 0.68, 0.76}) do k.put(1.05 - hw, 0.2 + (i - 1) * 0.8, hw * 2, 0.8, "concrete", {tone = i % 2 == 0 and 0.95 or 1.03}) end
  k.put(0.3, 4.2, 1.5, 0.12, "lampred", {z = 2, deco = 1, fix = {0.85, 0.35, 0.3}})
  k.smoke = {{1.05, 4.5}, {0.8, 4.6}, {1.3, 4.6}}
  k.wall(2.2, 0.2, 2.3, 1.8, {{x = 0.25, y = 0, w = 0.7, h = 1.3, kind = "door"}, {x = 1.2, y = 0.7, w = 0.85, h = 0.6, kind = "window"}}, "metal", 0.9)
  k.put(2.1, 2.0, 2.5, 0.16, "steel", {z = 2})
  for i = 0, 1 do local x = 2.7 + i * 1.1 k.put(x, 2.16, 0.14, 1.3, "steel") for q = 0, 2 do k.put(x - 0.16, 2.4 + q * 0.3, 0.46, 0.1, "coin", {deco = 2, z = 2}) end k.put(x - 0.07, 3.42, 0.28, 0.28, "gem", {fix = {0.55, 0.85, 1.0}, anim = "blink", rot = 45, z = 3}) end
end
function D.observatory(k, L, w)
  k.put(0, 0, w, 0.2, "base") k.wall(0.35, 0.2, w - 0.7, 1.9, {{x = (w - 0.7) / 2 - 0.35, y = 0, w = 0.7, h = 1.3, kind = "door"}}, "wallS", 0.65) k.put(0.22, 2.1, w - 0.44, 0.16, "stone", {z = 2})
  k.roof(0.4, w - 0.4, 2.26, "dome", 1.35, "sheet") k.put(w / 2 + 0.15, 2.6, 0.3, 1.0, "door", {z = 4, tone = 0.3, rot = -28}) k.beam(w / 2 + 0.1, 2.9, w / 2 + 1.25, 4.1, 0.26, "metal", {z = 5}) k.beam(w / 2 + 1.15, 4.0, w / 2 + 1.33, 4.18, 0.36, "coin", {z = 6, deco = 1})
end
function D.launchpad(k, L, w)
  k.put(0, 0, w, 0.3, "concrete") k.put(0.7, 0.3, 1.6, 0.16, "steel")
  k.put(0.25, 0.3, 0.14, 5.4, "steel") k.put(0.65, 0.3, 0.1, 5.4, "steel", {deco = 1}) for i = 0, 5 do k.beam(0.3, 0.6 + i * 0.85, 0.7, 1.3 + i * 0.85, 0.07, "steel", {deco = 2}) end
  k.put(0.35, 4.3, 0.85, 0.12, "steel", {z = 2}) k.antenna(0.32, 5.7, 0.5)
  local m, r = 1.75, {anim = "rocket", z = 4}
  local function part(x, y, pw, ph, role, o) local p = {anim = "rocket", z = 4} for a, b in pairs(o or {}) do p[a] = b end k.put(x, y, pw, ph, role, p) end
  part(m - 0.42, 0.95, 0.84, 1.2, "white") part(m - 0.42, 2.15, 0.84, 0.4, "flag") part(m - 0.42, 2.55, 0.84, 1.3, "white", {tone = 0.96}) part(m - 0.32, 3.85, 0.64, 0.45, "white") part(m - 0.2, 4.3, 0.4, 0.4, "flag") part(m - 0.05, 4.7, 0.1, 0.35, "steel")
  part(m - 0.15, 3.1, 0.3, 0.3, "glass", {glow = true, z = 5, rot = 45}) part(m - 0.85, 0.55, 0.35, 1.0, "flag", {rot = -16}) part(m + 0.5, 0.55, 0.35, 1.0, "flag", {rot = 16}) part(m - 0.26, 0.68, 0.52, 0.28, "steel", {tone = 0.6})
end

---- machines nobody has seen before: the shape follows the inventor's dice, the top shows what it is for
D.USE = {gather = {0.55, 0.42, 0.25}, build = {0.9, 0.6, 0.2}, food = {0.45, 0.75, 0.3}, learn = {0.62, 0.25, 0.95}, heal = {0.95, 0.35, 0.4}, defend = {0.35, 0.5, 0.8}, joy = {1, 0.8, 0.3}}
function D.machine(k, L, w)
  local r, c = k.r, {fix = D.USE[L.use] or D.USE.learn}
  local m = w / 2
  k.put(0.1, 0, w - 0.2, 0.16, "base")
  local bw, bh = r(0.8, 1.25), r(0.75, 1.3)
  local body = ({"metal", "plank", "wallS"})[1 + floor(r() * 2.99)]
  for i = 0, 1 do k.put(m - bw / 2 + 0.05 + i * (bw - 0.25), 0.16, 0.15, 0.2, "beam", {deco = 1}) end
  k.put(m - bw / 2, 0.36, bw, bh, body) k.put(m - bw / 2 - 0.05, 0.36 + bh * 0.45, bw + 0.1, 0.1, "coin", {z = 2, deco = 2})
  local gears = 1 + floor(r() * 1.99)
  for g = 1, gears do
    local R, gx, gy = r(0.18, 0.32), m + r(-0.3, 0.3) * bw, 0.36 + r(0.25, 0.7) * bh
    for q = 0, 1 do k.put(gx - R, gy - R, R * 2, R * 2, "metal", {anim = "spin", phase = q * 45, turn = g % 2 == 0 and -55 or 45, z = 3, tone = 0.7 + 0.15 * g, deco = q}) end
  end
  local dial = r(0.2, 0.3)
  k.put(m + bw * 0.22, 0.42 + bh * 0.1, dial, dial, "white", {z = 3, deco = 1}) k.put(m + bw * 0.22 + dial / 2 - 0.02, 0.44 + bh * 0.1, 0.04, dial * 0.8, "lampred", {z = 4, deco = 2, anim = "spin", turn = 90})
  local top, y = floor(r() * 4.99), 0.36 + bh
  if top == 0 then for i = 0, 1 do k.put(m - bw * 0.35 + i * bw * 0.5, y, 0.17, r(0.4, 0.9), "metal", {tone = 0.7}) end k.smoke = {{m - bw * 0.25, y + 0.9}}
  elseif top == 1 then k.put(m - 0.3, y, 0.6, 0.45, "glass", {glow = true, alpha = 0.8}) k.put(m - 0.13, y + 0.1, 0.26, 0.26, "gem", {anim = "bob", turn = 60, z = 3, fix = c.fix})
  elseif top == 2 then k.put(m - 0.04, y, 0.08, 0.7, "metal") k.beam(m - 0.4, y + 0.85, m + 0.4, y + 0.6, 0.12, "coin", {z = 2}) k.put(m - 0.09, y + 0.62, 0.18, 0.18, "gem", {z = 3, fix = c.fix, anim = "blink"})
  elseif top == 3 then k.beam(m - 0.1, y, m + 0.65, y + 0.7, 0.12, "metal") k.put(m + 0.5, y + 0.55, 0.36, 0.36, "coin", {rot = 45})
  else for i = 0, 2 do k.put(m - bw * 0.4 + i * bw * 0.3, y, 0.2, 0.3 + 0.2 * i, "glass", {fix = U.mix(c.fix, {1, 1, 1}, 0.2 * i), glow = true}) end end
  k.put(m - bw * 0.36, 0.36 + bh * 0.62, 0.3, 0.3, "gem", {fix = c.fix, z = 3, rot = 45}) k.put(m - bw / 2 - 0.22, 0.5, 0.12, bh * r(0.5, 0.9), "metal", {tone = 0.8, deco = 1})
end

---- inventions with a purpose
local GD = {}
GD.WHAT = {
  gather = {"ore finder", "wood splitter", "harvesting arm"}, build = {"brick layer", "folding crane", "wall press"},
  food = {"seed planter", "bread oven", "water pump"}, learn = {"thinking machine", "star map", "teaching globe"},
  heal = {"healing lamp", "tonic mixer", "warm bath"}, defend = {"alarm horn", "shield engine", "watching eye"},
  joy = {"music box", "dancing fountain", "light organ"},
}
GD.POWER = {{"computer", "computer-controlled"}, {"power", "electric"}, {"engine", "steam-powered"}, {"gear", "clockwork"}, {"fire", "fire-driven"}}
GD.HELP = {gather = "gathering", build = "building", food = "farming", learn = "learning", heal = "healing", defend = "defense", joy = "friendship"}
function GD.power(n) for i, p in ipairs(GD.POWER) do if n.know[p[1]] then return p[2], #GD.POWER + 1 - i end end return "hand-made", 0 end
function GD.boost(s, f)                          -- how much a town's machines help
  local g = s and s.gadgets and s.gadgets[f]
  return g and 1 + 0.1 * min(6, g.lv) or 1
end
