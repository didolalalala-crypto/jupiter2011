---------------------------------------------------------------- how tools look
-- A tool is drawn from parts along its handle: u runs from the grip to the head, v points to the
-- cutting side. The invented "gene" sets the shape: 1 length, 2 weight of the head, 3 sharpness, 4 curve.
-- Colors come from the wood, stone, metal and fiber that were really used.
local TL = {}
local function toolkit(t)
  local g, m = t.g or {0.5, 0.5, 0.5, 0.5}, t.m or {}
  local head = K.color(m.hk or "stone", m.hv)
  local h = {parts = {}, len = g[1], fat = g[2], edge = g[3], curve = g[4],
    wood = K.color("wood", m.wood), fiber = K.color("fiber", m.fiber), head = head,
    dark = U.mul(head, 0.72), shine = U.mix(head, {1, 1, 1}, 0.3 + 0.45 * g[3])}
  function h.put(u, v, len, wid, c, o)
    local p = {u = u, v = v, w = len, h = wid, c = c, r = 0, z = 11}
    if o then for a, b in pairs(o) do p[a] = b end end
    if not (p.deco and CFG.DETAIL < p.deco) then h.parts[#h.parts + 1] = p end
    return p
  end
  return h
end
function TL.axe(h)
  local L, H = 0.75 + 0.4 * h.len, 0.26 + 0.26 * h.fat
  h.put(L / 2, 0, L, 0.09, h.wood) h.put(0.1, 0, 0.2, 0.11, h.fiber, {deco = 2, z = 12})
  h.put(L - 0.14, 0, 0.26, 0.14, h.dark, {z = 12})
  h.put(L - 0.14, 0.06 + H / 2, 0.24 + 0.1 * h.fat, H, h.head)
  h.put(L - 0.14, 0.06 + H, 0.34 + 0.16 * h.fat, 0.05 + 0.05 * h.edge, h.shine, {z = 12})
  if h.curve > 0.62 then                        -- double-bladed
    h.put(L - 0.14, -0.06 - H * 0.35, 0.22, H * 0.7, h.head) h.put(L - 0.14, -0.06 - H * 0.7, 0.3, 0.06, h.shine, {z = 12, deco = 2})
  end
end
function TL.pickaxe(h)
  local L, R = 0.8 + 0.35 * h.len, 0.3 + 0.2 * h.fat
  local a = 12 + 26 * h.curve
  h.put(L / 2, 0, L, 0.09, h.wood) h.put(0.1, 0, 0.2, 0.11, h.fiber, {deco = 2, z = 12})
  local ca, sa = math.cos(a / 57.3), sin(a / 57.3)
  for s = -1, 1, 2 do
    h.put(L - 0.05 - sa * R / 2, s * ca * R / 2, 0.12, R + 0.05, h.head, {r = s * a, z = 12})
    h.put(L - 0.05 - sa * R, s * ca * R, 0.07, 0.12 + 0.1 * h.edge, h.shine, {r = s * a, z = 13})
  end
  h.put(L - 0.04, 0, 0.17, 0.16, h.dark, {z = 13, deco = 2})
end
function TL.hammer(h)
  local L, H = 0.7 + 0.35 * h.len, 0.36 + 0.34 * h.fat
  h.put(L / 2, 0, L, 0.1, h.wood) h.put(0.1, 0, 0.2, 0.12, h.fiber, {deco = 2, z = 12})
  h.put(L - 0.02, 0, 0.22 + 0.14 * h.fat, H, h.head, {z = 12})
  h.put(L - 0.02, H / 2, 0.27 + 0.14 * h.fat, 0.08, h.shine, {z = 13})
  if h.curve > 0.55 then h.put(L - 0.02, -H / 2 - 0.05, 0.12, 0.16, h.dark, {z = 12}) else h.put(L - 0.02, -H / 2, 0.27 + 0.14 * h.fat, 0.08, h.shine, {z = 13}) end
  h.put(L - 0.02, 0, 0.24 + 0.14 * h.fat, 0.08, h.fiber, {z = 13, deco = 2})
end
function TL.sword(h)
  local B, w = 0.7 + 0.55 * h.len, 0.1 + 0.1 * h.fat
  h.put(0.1, 0, 0.22, 0.09, h.fiber) h.put(-0.03, 0, 0.1, 0.13, h.dark, {deco = 2})
  h.put(0.24, 0, 0.07, 0.3 + 0.22 * h.curve, U.mix(h.head, {0.95, 0.75, 0.25}, 0.45), {z = 13})
  h.put(0.27 + B / 2, 0, B, w, h.head, {z = 12})
  h.put(0.27 + B / 2, w / 2 - 0.015, B, 0.03 + 0.03 * h.edge, h.shine, {z = 13})
  h.put(0.27 + B, 0, w * 0.74, w * 0.74, h.shine, {r = 45, z = 11})
end
function TL.spear(h)
  local L = 1.4 + 0.6 * h.len
  h.put(L / 2 - 0.35, 0, L, 0.07, h.wood)
  h.put(L - 0.4, 0, 0.12, 0.12, h.fiber, {z = 12})
  h.put(L - 0.2, 0, 0.3 + 0.12 * h.edge, 0.12 + 0.1 * h.fat, h.head, {z = 12})
  h.put(L - 0.02 + 0.08 * h.edge, 0, 0.1 + 0.07 * h.fat, 0.1 + 0.07 * h.fat, h.shine, {r = 45, z = 12})
  h.put(L - 0.46, -0.1, 0.06, 0.2, {1, 1, 1}, {nation = true, deco = 1, z = 11})
  if h.curve > 0.6 then for s = -1, 1, 2 do h.put(L - 0.3, s * 0.12, 0.2, 0.06, h.dark, {r = s * 35, z = 12, deco = 2}) end end
end
function TL.bow(h)
  local R, a = 0.45 + 0.25 * h.len, 18 + 22 * h.curve
  local ca, sa = math.cos(a / 57.3), sin(a / 57.3)
  local t = 0.07 + 0.05 * h.fat
  h.put(0.2, 0, t + 0.03, 0.26, h.fiber, {z = 12})
  for s = -1, 1, 2 do
    h.put(0.2 - sa * R / 2, s * (0.1 + ca * R / 2), t, R, h.wood, {r = s * a})
    h.put(0.2 - sa * R, s * (0.1 + ca * R), t + 0.03, 0.09, h.head, {r = s * a, z = 12, deco = 2})
  end
  h.put(0.2 - sa * R, 0, 0.025, 2 * (0.1 + ca * R), {0.94, 0.92, 0.86}, {z = 10})
  h.put(0.22, 0, 0.75, 0.035, h.wood, {z = 13, deco = 1}) h.put(0.62, 0, 0.09, 0.09, h.head, {r = 45, z = 13, deco = 1})
end
function TL.cannon(h)
  local L, w = 0.7 + 0.45 * h.len, 0.22 + 0.16 * h.fat
  h.put(L / 2, 0, L, w, h.head)
  h.put(L, 0, 0.14, w + 0.1, h.dark, {z = 12}) h.put(L * 0.35, 0, 0.08, w + 0.06, U.mix(h.head, {0.95, 0.75, 0.25}, 0.5), {z = 12, deco = 2})
  h.put(L + 0.05, 0, 0.06, w * 0.6, {0.08, 0.08, 0.1}, {z = 13})
  h.put(-0.05, 0, 0.16, w * 0.7, h.dark) h.put(0.1, -w / 2 - 0.09, 0.12, 0.2, h.wood, {z = 10})
  h.put(0.12, w / 2 + 0.05, 0.05, 0.12, h.fiber, {deco = 2})
end
function TL.engine(h)                           -- a powered hammer with a turning gear
  local L, w = 0.65 + 0.3 * h.len, 0.3 + 0.16 * h.fat
  h.put(L / 2, 0, L, 0.13, h.dark) h.put(L * 0.45, 0.04, 0.36, w, h.head, {z = 12})
  for q = 0, 1 do h.put(L * 0.45, 0.04, w * 0.62, w * 0.62, U.mul(h.dark, 0.85 + 0.2 * q), {spin = 1, r = q * 45, z = 13, deco = q == 0 and 1 or 2}) end
  h.put(L + 0.03, 0, 0.2, 0.34 + 0.2 * h.fat, h.head, {z = 12}) h.put(L + 0.13, 0, 0.06, 0.38 + 0.2 * h.fat, h.shine, {z = 13})
  h.put(L * 0.25, w / 2 + 0.1, 0.08, 0.2, {0.3, 0.3, 0.32}, {z = 11, deco = 2})
end
-- how the tool is held: resting angle, swing in degrees, thrust along the handle
TL.POSE = {axe = {62, -115}, pickaxe = {65, -120}, hammer = {60, -115}, sword = {55, -110}, spear = {78, -70, 0.45},
  bow = {0, 0, -0.12}, cannon = {8, 10, -0.28}, engine = {40, -60}}

function TL.make(n, t)                          -- builds the parts for the tool n is holding
  local f = TL[t.kind]
  if not f then return end
  local h = toolkit(t)
  f(h)
  local list = {}
  for _, p in ipairs(h.parts) do
    if p.nation then p.c = n.home and W.colorOf(n.home) or {0.8, 0.2, 0.2} end
    p.x, p.y, p.rot = n.x, n.y, p.r
    P.put(p)
    list[#list + 1] = p
  end
  return list
end
function TL.move(n, dt)                         -- keeps it in the hand and swings it
  local list = n.toolParts
  if not list then return end
  local pose = TL.POSE[n.holding.kind] or TL.POSE.axe
  n.swing = max(0, (n.swing or 0) - dt * 4)
  n.spin = (n.spin or 0) + dt * 200
  local fighting = n.holding.kind == "spear" and n.act == "fight"
  local a = (fighting and 12 or pose[1]) + (fighting and 0 or pose[2] * n.swing)
  local push = (pose[3] or 0) * n.swing
  local key = floor(n.x * 100) * 1000 + floor(n.y * 100) + a * 7 + n.dir * 0.5
  local still = key == n.toolKey
  n.toolKey = key
  local ca, sa = math.cos(a / 57.29578), sin(a / 57.29578)
  if not W.turn then ca, sa, a = 0.5, 0.87, 0 end
  local d = n.dir
  local hx, hy = n.x + d * 0.3, n.y + 0.08
  for _, p in ipairs(list) do
    if p.e and (not still or p.spin or not p.set) then
      local u, v = p.u + push, -p.v                       -- v > 0 is the front edge
      p.x = hx + d * (u * ca - v * sa)
      p.y = hy + u * sa + v * ca
      p.rot = d * (a + (p.spin and n.spin or -p.r))
      A.setPos(p.e, p.x, p.y)
      A.e(p.e, "rot", p.rot)
      p.set = true
    end
  end
end
function TL.drop(n)
  if n.toolParts then for _, p in ipairs(n.toolParts) do P.drop(p) end n.toolParts = nil end
end

---- what a tool is made of, from the varieties that were spent
function TL.materials(n, used)
  local o = n.home or n
  local m = {wood = used.wood or K.local_(o, "wood"), fiber = used.fiber or K.local_(o, "fiber")}
  if used.metal then m.hk, m.hv = "metal", used.metal
  elseif used.stone then m.hk, m.hv = "stone", used.stone
  else m.hk, m.hv = "wood", m.wood end
  return m
end
function TL.quality(m) return 0.6 * K.q(m.hk, m.hv) + 0.4 * K.q("wood", m.wood) end
function TL.title(kind, m) return (kind == "bow" and m.wood or m.hv) .. " " .. TOOL[kind] end
function TL.recipe(m, kind)                     -- "iron and oak"
  if kind == "bow" or m.hk == "wood" then return m.wood .. " and " .. m.fiber end
  if kind == "cannon" or kind == "engine" then return m.hv end
  return m.hv .. " and " .. m.wood
end

---------------------------------------------------------------- how nature looks
local NL = {}
local function sprout(seed)
  local k = {parts = {}, r = U.dice(seed)}
  function k.put(x, y, w, h, c, o)               -- x is the middle, y the bottom
    local p = {dx = x, dy = y + h / 2, w = w, h = h, c = U.mul(c, k.r(0.93, 1.07)), z = -2}
    if o then for a, b in pairs(o) do p[a] = b end end
    if not (p.deco and CFG.DETAIL < p.deco) then k.parts[#k.parts + 1] = p end
  end
  function k.blob(x, y, r, c, o)                 -- a round shape made of turned squares; y is the middle
    local n = CFG.DETAIL >= 2 and 3 or 2
    for i = 0, n - 1 do
      k.put(x, y - r * 0.82, r * 1.64, r * 1.64, U.mul(c, 1 + 0.05 * (i - 1)), o)
      k.parts[#k.parts].rot = i * 90 / n + 8
    end
  end
  function k.beam(x1, y1, x2, y2, t, c, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    k.put((x1 + x2) / 2, (y1 + y2) / 2 - t / 2, len, t, c, o)
    local p = k.parts[#k.parts]
    if p then p.rot = U.deg(x2 - x1, y2 - y1) end
  end
  return k
end
function NL.wood(k, d)
  local b, l, r = d.bark, d.leaf, k.r
  local live = {live = true, z = -1}
  if d.tree == "cone" then                       -- a fir: branches that hang down on both sides
    k.put(0, 0, 0.24, 3.1, b)
    for i = 0, 4 do
      local y, w, c = 0.95 + i * 0.5, 1.15 - i * 0.2, U.mul(l, 0.86 + i * 0.08)
      k.beam(0.05, y + 0.42, -w, y - 0.1, 0.34, c, live) k.beam(-0.05, y + 0.42, w, y - 0.1, 0.34, U.mul(c, 0.92), live)
    end
    k.put(0, 3.0, 0.24, 0.24, U.mul(l, 1.3), {live = true, rot = 45, z = -1})
  elseif d.tree == "tall" then
    k.beam(0, 0, 0.08, 2.6, 0.2, b)
    for i = 0, 2 do k.put(0.04 * (i % 2 == 0 and 1 or -1), 0.4 + i * 0.6, 0.14, 0.07, {0.2, 0.18, 0.17}, {deco = 2, z = -1}) end
    k.blob(-0.2, 2.35, 0.55, U.mul(l, 0.92), live) k.blob(0.25, 2.7, 0.5, l, live) k.blob(0.02, 3.2, 0.42, U.mul(l, 1.12), live)
  elseif d.tree == "blossom" then
    k.beam(0.05, 0, -0.1, 1.1, 0.26, b) k.beam(-0.1, 1.0, -0.65, 1.75, 0.15, b) k.beam(-0.08, 1.0, 0.6, 1.8, 0.15, b)
    k.blob(-0.75, 1.95, 0.55, U.mul(l, 0.95), live) k.blob(0.7, 2.0, 0.55, l, live) k.blob(0, 2.45, 0.68, U.mul(l, 1.05), live)
    for i = 0, 2 do k.put(-0.8 + i * 0.75, 0, 0.13, 0.05, l, {deco = 2}) end
  elseif d.tree == "twisted" then
    k.beam(0.1, 0, -0.15, 0.9, 0.3, b) k.beam(-0.15, 0.85, 0.2, 1.7, 0.22, b) k.beam(0.15, 1.6, -0.6, 2.3, 0.14, b) k.beam(0.15, 1.6, 0.75, 2.1, 0.13, b)
    k.blob(-0.75, 2.4, 0.42, l, live) k.blob(0.85, 2.2, 0.4, U.mul(l, 0.9), live) k.blob(0.1, 2.65, 0.48, U.mul(l, 1.1), live)
  else
    k.beam(0, 0, 0.03, 1.6, 0.32, b) k.beam(0.05, 0.9, 0.6, 1.5, 0.13, b) k.beam(0, 1.0, -0.55, 1.6, 0.13, b, {deco = 2})
    k.blob(-0.7, 1.85, 0.58, U.mul(l, 0.88), live) k.blob(0.72, 1.8, 0.55, U.mul(l, 0.94), live) k.blob(0, 2.3, 0.8, l, live)
    k.put(-0.25, 2.55, 0.3, 0.3, U.mul(l, 1.2), {live = true, rot = 30, deco = 2, z = 0}) k.put(0.3, 2.1, 0.24, 0.24, U.mul(l, 1.15), {live = true, rot = 50, deco = 2, z = 0})
  end
end
function NL.stone(k, d)
  k.blob(-0.35, 0.22, 0.5, U.mul(d.c, 0.86), {z = -2}) k.blob(0.45, 0.14, 0.38, d.c, {live = true, z = -1})
  k.put(0.02, 0.45, 0.6, 0.42, U.mul(d.c, 1.08), {rot = 14, live = true, z = -1}) k.put(-0.9, -0.03, 0.35, 0.26, U.mul(d.c, 0.95), {deco = 2, rot = 20})
  k.put(-0.42, 0.6, 0.44, 0.08, {0.4, 0.55, 0.28}, {deco = 2, rot = 7, z = 0})
end
function NL.ore(k, d)
  local rock = {0.36, 0.33, 0.35}
  k.put(-0.25, -0.05, 1.1, 0.75, rock, {rot = -6}) k.put(0.5, -0.05, 0.7, 0.55, U.mul(rock, 1.15), {rot = 10}) k.put(-0.1, 0.58, 0.6, 0.42, U.mul(rock, 0.9), {rot = 12})
  for i, q in ipairs({{-0.55, 0.3}, {-0.05, 0.2}, {0.2, 0.55}, {0.55, 0.2}, {-0.2, 0.72}}) do
    k.put(q[1], q[2], 0.2 + 0.05 * (i % 2), 0.2 + 0.05 * (i % 2), U.mul(d.c, 1 + 0.08 * (i % 3)), {rot = 45, live = true, z = 0, deco = i > 3 and 2 or nil})
  end
end
function NL.fiber(k, d)
  for i = -3, 3 do
    local h = 1.15 - abs(i) * 0.12 + k.r(-0.08, 0.08)
    if abs(i) < 3 or CFG.DETAIL >= 2 then
      k.beam(i * 0.09, 0, i * 0.24, h, 0.09, U.mul(d.c, 0.9 + 0.05 * (i % 3)), {live = true})
      k.put(i * 0.25, h - 0.04, 0.13, 0.2, d.tip, {live = true, z = 0, deco = i % 2 == 0 and 1 or 2})
    end
  end
end
function NL.food(k, d)
  if d.form == "tree" then
    k.put(0, 0, 0.24, 1.1, {0.4, 0.28, 0.18}) k.blob(-0.3, 1.3, 0.55, U.mul(d.leaf, 0.93)) k.blob(0.3, 1.45, 0.55, d.leaf)
    for i, q in ipairs({{-0.45, 1.1}, {0.05, 1.3}, {0.45, 1.05}, {-0.2, 1.65}, {0.3, 1.7}}) do k.put(q[1], q[2], 0.17, 0.17, d.c, {live = true, z = 0, deco = i > 3 and 2 or nil}) end
  elseif d.form == "ground" then
    k.put(0, 0, 1.9, 0.12, d.leaf)
    for i = -1, 1 do
      k.put(i * 0.6, 0.1, 0.46, 0.38, d.c, {live = true, z = 0}) k.put(i * 0.6, 0.1, 0.12, 0.38, U.mul(d.c, 0.8), {live = true, z = 1, deco = 2})
      k.put(i * 0.6 + 0.04, 0.47, 0.08, 0.13, d.leaf, {z = 1, deco = 2})
    end
  elseif d.form == "shroom" then
    for i, q in ipairs({{-0.5, 0.45, 0.6}, {0.05, 0.7, 0.8}, {0.6, 0.4, 0.5}}) do
      k.put(q[1], 0, 0.16, q[2], d.leaf) k.put(q[1], q[2] - 0.02, q[3], 0.22, d.c, {live = true, z = 0}) k.put(q[1], q[2] + 0.19, q[3] * 0.6, 0.12, U.mul(d.c, 1.1), {live = true, z = 0})
      k.put(q[1] - 0.1, q[2] + 0.06, 0.09, 0.09, {0.97, 0.94, 0.88}, {live = true, z = 1, deco = 2})
    end
  else
    k.blob(-0.3, 0.32, 0.45, d.leaf) k.blob(0.4, 0.25, 0.38, U.mul(d.leaf, 0.9)) k.blob(0.05, 0.55, 0.4, U.mul(d.leaf, 1.1))
    for i, q in ipairs({{-0.5, 0.2}, {-0.1, 0.35}, {0.35, 0.15}, {0.1, 0.65}, {0.6, 0.25}, {-0.35, 0.5}}) do k.put(q[1], q[2], 0.15, 0.15, d.c, {rot = 45, live = true, z = 0, deco = i > 4 and 2 or nil}) end
  end
end
function NL.parts(kind, v, seed)
  local d = K[kind][v] or K[kind][DEFAULT[kind]]
  if not W.fancy then                           -- plain blocks
    local l = {{dx = 0, dy = W.bs / 2, w = W.bs, h = W.bs, c = kind == "wood" and d.bark or d.c, live = kind ~= "wood"}}
    if kind == "wood" then l[2] = {dx = 0, dy = W.bs * 1.5, w = W.bs, h = W.bs, c = d.leaf, live = true} end
    return l
  end
  local k = sprout(seed)
  if kind == "wood" and IT.has("tree") then      -- the game has trees of its own
    return {{dx = 0, dy = 1.5, w = 2, h = 3, base = 0, natural = 4.2, item = "tree", c = U.mix(d.leaf, {1, 1, 1}, 0.35), live = true, z = -2}}
  end
  NL[kind](k, d)
  for _, p in ipairs(k.parts) do
    if kind == "wood" then p.item = p.live and "leaf" or "wood" elseif kind == "stone" or kind == "ore" and not p.live then p.item = IT.has("stone") and "stone" or nil      -- rocks are never made of bricks
    elseif kind == "food" and not p.live and d.form ~= "shroom" then p.item = "leaf" end
  end
  return k.parts
end

---------------------------------------------------------------- small effects
local FX = {list = {}, max = 16}
function FX.add(x, y, w, h, c, vx, vy, life, o)
  if not W.fancy or CFG.DETAIL < 2 or W.speed > 5 or #FX.list >= FX.max or P.used() > P.cap() - 20 then return end
  local p = {x = x, y = y, w = w, h = h, c = c, a = 1, rot = 0, vx = vx, vy = vy, life = life, t = 0, g = 0, grow = 0, turn = 0, z = 20}
  if o then for a, b in pairs(o) do p[a] = b end end
  p.a0 = p.a
  P.put(p)
  FX.list[#FX.list + 1] = p
end
function FX.chips(x, y, c, dir)                 -- splinters and sparks while working
  for _ = 1, 2 do FX.add(x, y, 0.09, 0.09, U.mul(c, 0.85 + rnd() * 0.4), (rnd() - 0.5) * 3 - dir, 2 + rnd() * 2, 0.6, {g = 9, turn = 400}) end
end
function FX.smoke(x, y) FX.add(x, y, 0.22, 0.22, {0.8, 0.8, 0.82}, 0.15 + rnd() * 0.2, 0.55 + rnd() * 0.2, 3.2, {a = 0.55, grow = 0.14, turn = 25, z = -3}) end
function FX.shot(x1, y1, x2, y2, kind, c)       -- arrows and cannonballs
  local t = max(0.12, abs(x2 - x1) / 16)
  if kind == "cannon" then
    FX.add(x1, y1, 0.2, 0.2, {0.15, 0.15, 0.17}, (x2 - x1) / t, (y2 - y1) / t + 2 * t, t, {g = 4})
    FX.add(x1, y1, 0.42, 0.42, {1, 0.78, 0.3}, 0, 0, 0.12, {turn = 300})
  else FX.add(x1, y1, 0.55, 0.05, c, (x2 - x1) / t, (y2 - y1) / t + 2 * t, t, {g = 4, aim = true}) end
end
function FX.tick(dt)
  for i = #FX.list, 1, -1 do
    local p = FX.list[i]
    p.t = p.t + dt
    if p.t >= p.life then P.drop(p) remove(FX.list, i)
    elseif p.e then
      p.vy = p.vy - p.g * dt
      p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
      p.rot = p.aim and U.deg(p.vx, p.vy) or p.rot + p.turn * dt
      A.setPos(p.e, p.x, p.y) A.e(p.e, "rot", p.rot)
      if p.grow > 0 then p.w, p.h = p.w + p.grow * dt, p.h + p.grow * dt P.size(p.e, p.w, p.h) end
      A.color(p.e, p.c, p.a0 * (1 - (p.t / p.life) ^ 2))
    end
  end
end
function TL.drill(h)
  local L, w = 0.55 + 0.3 * h.len, 0.26 + 0.14 * h.fat
  h.put(L / 2, 0, L, w, h.head) h.put(0.1, -w / 2 - 0.12, 0.14, 0.26, h.wood, {z = 10}) h.put(L * 0.4, 0, 0.1, w + 0.06, h.dark, {z = 12, deco = 2})
  for i = 0, 3 do h.put(L + 0.08 + i * 0.12, 0, 0.13, w * (0.85 - i * 0.2), i % 2 == 0 and h.shine or h.dark, {z = 12}) end
end
function TL.laser(h)
  local L, w = 0.8 + 0.35 * h.len, 0.13 + 0.09 * h.fat
  h.put(L / 2, 0, L, w, h.head) h.put(0.12, -0.14, 0.12, 0.24, h.dark, {z = 10}) h.put(L * 0.45, 0, L * 0.4, w * 0.4, {0.35, 0.95, 1}, {z = 13})
  h.put(L + 0.04, 0, 0.1, w + 0.08, h.dark, {z = 12}) h.put(L + 0.1, 0, 0.07, w * 0.6, {1, 0.35, 0.4}, {z = 13}) h.put(L * 0.5, w / 2 + 0.07, 0.28, 0.08, h.dark, {z = 12, deco = 2})
end
TL.POSE.drill, TL.POSE.laser = {-8, 14, 0.12}, {6, 4, -0.08}
