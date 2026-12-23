---------------------------------------------------------------- how tools look
-- Parts along the handle: u from grip to head, v to the cutting side, length, width, color, turn.
-- The invented "gene" sets the shape (1 length, 2 weight of the head, 3 sharpness, 4 curve); the colors are
-- those of the wood, stone, metal and fiber that were really used.
local TL = {}
local SHAPE = {
  axe = {{0.5, 0, 1, 0.09, "w"}, {0.86, 0.2, 0.3, 0.34, "h"}, {0.86, 0.38, 0.42, 0.07, "s"}},
  pickaxe = {{0.5, 0, 1, 0.09, "w"}, {0.9, 0.22, 0.12, 0.46, "h", 25}, {0.9, -0.22, 0.12, 0.46, "h", -25}},
  hammer = {{0.5, 0, 0.95, 0.1, "w"}, {0.9, 0, 0.3, 0.5, "h"}, {0.9, 0.25, 0.36, 0.08, "s"}},
  sword = {{0.08, 0, 0.22, 0.09, "f"}, {0.2, 0, 0.07, 0.34, "d"}, {0.65, 0, 0.9, 0.14, "h"}, {0.65, 0.06, 0.9, 0.04, "s"}, {1.1, 0, 0.11, 0.11, "s", 45}},
  spear = {{0.5, 0, 1.7, 0.07, "w"}, {1.2, 0, 0.1, 0.13, "f"}, {1.35, 0, 0.3, 0.15, "h"}, {1.5, 0, 0.12, 0.12, "s", 45}},
  bow = {{0.2, 0.26, 0.08, 0.5, "w", -22}, {0.2, -0.26, 0.08, 0.5, "w", 22}, {0.1, 0, 0.025, 0.95, "f"}, {0.35, 0, 0.75, 0.035, "w"}, {0.74, 0, 0.09, 0.09, "h", 45}},
  cannon = {{0.45, 0, 0.95, 0.3, "h"}, {0.92, 0, 0.14, 0.4, "d"}, {0, 0, 0.16, 0.2, "d"}, {0.1, -0.24, 0.12, 0.2, "w"}},
  engine = {{0.45, 0, 0.9, 0.13, "d"}, {0.4, 0.04, 0.36, 0.36, "h"}, {0.95, 0, 0.2, 0.46, "h"}, {1.06, 0, 0.06, 0.5, "s"}},
}
local POSE = {axe = {62, -115}, pickaxe = {65, -120}, hammer = {60, -115}, sword = {55, -110}, spear = {78, -70, 0.45}, bow = {0, 0, -0.12}, cannon = {8, 10, -0.28}, engine = {40, -60}}
function TL.make(n, t)                          -- draws the tool n is holding
  local g, m, list = t.g or {0.5, 0.5, 0.5, 0.5}, t.m or {}, {}
  local h = K.color(m.hk or "stone", m.hv)
  local tone = {w = K.color("wood", m.wood), f = K.color("fiber", m.fiber), h = h, d = U.mul(h, 0.7), s = U.mix(h, {1, 1, 1}, 0.3 + 0.45 * g[3])}
  for i, q in ipairs(SHAPE[t.kind] or {}) do
    local head = q[5] == "h" or q[5] == "s"
    local p = {u = q[1] * (0.8 + 0.4 * g[1]), v = q[2] * (0.75 + 0.5 * g[2]), w = q[3] * (head and 0.8 + 0.4 * g[2] or 0.8 + 0.4 * g[1]), h = q[4] * (head and 0.7 + 0.6 * g[2] or 1),
      r = (q[6] or 0) * (q[6] == 45 and 1 or 0.6 + 0.8 * g[4]), c = tone[q[5]], z = 10 + i, x = n.x, y = n.y}
    P.put(p)
    list[i] = p
  end
  return list
end
function TL.move(n, dt)                         -- keeps it in the hand and swings it
  local pose = POSE[n.holding.kind] or POSE.axe
  n.swing = max(0, (n.swing or 0) - dt * 4)
  local a, d = pose[1] + pose[2] * n.swing, n.dir
  local ca, sa = math.cos(a / 57.29578), sin(a / 57.29578)
  local hx, hy, push = n.x + d * 0.3, n.y + 0.08, (pose[3] or 0) * n.swing
  local key = floor(n.x * 100) * 1000 + floor(n.y * 100) + a * 7 + d * 0.5
  for _, p in ipairs(n.toolParts) do
    if p.e and (key ~= n.toolKey or not p.set) then
      local u, v = p.u + push, -p.v
      A.setPos(p.e, hx + d * (u * ca - v * sa), hy + u * sa + v * ca)
      A.e(p.e, "rot", d * (a - p.r))
      p.set = true
    end
  end
  n.toolKey = key
end
function TL.drop(n)
  for _, p in ipairs(n.toolParts or {}) do P.drop(p) end
  n.toolParts = nil
end
function TL.materials(n, used)                  -- what a tool is made of, from the varieties that were spent
  local o = n.home or n
  local m = {wood = used.wood or K.local_(o, "wood"), fiber = used.fiber or K.local_(o, "fiber")}
  if used.metal then m.hk, m.hv = "metal", used.metal
  elseif used.stone then m.hk, m.hv = "stone", used.stone
  else m.hk, m.hv = "wood", m.wood end
  return m
end

---------------------------------------------------------------- how nature looks
local NL = {}
function NL.parts(kind, v, seed)
  local d, r, l = K[kind][v], U.dice(seed), {}
  local function put(x, y, w, h, c, o)           -- x is the middle, y the bottom
    local p = {dx = x, dy = y + h / 2, w = w, h = h, c = U.mul(c, r(0.93, 1.07)), z = -2}
    for a, b in pairs(o or {}) do p[a] = b end
    l[#l + 1] = p
    return p
  end
  local function blob(x, y, q, c, live, item) for i = 0, 1 do put(x, y - q * 0.82, q * 1.64, q * 1.64, U.mul(c, 0.96 + 0.08 * i), {rot = i * 45 + 8, live = live, item = item, z = -1}) end end
  local function beam(x1, y1, x2, y2, t, c, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    put((x1 + x2) / 2, (y1 + y2 - t) / 2, len, t, c, o).rot = U.deg(x2 - x1, y2 - y1)
  end
  if kind == "wood" and IT.has("tree") then return {{dx = 0, dy = 1.5, w = 2, h = 3, natural = 4.2, item = "tree", c = U.mix(d.leaf, {1, 1, 1}, 0.35), live = true, z = -2}} end
  if kind == "wood" then
    local k, bark = r(0.85, 1.15), {item = "wood"}
    if d.tree == "cone" then                     -- branches that hang down on both sides
      put(0, 0, 0.24, 3.1, d.bark, bark)
      for i = 0, 4 do for s = -1, 1, 2 do beam(0, (1.37 + i * 0.5) * k, s * (1.15 - i * 0.2), (0.85 + i * 0.5) * k, 0.34, U.mul(d.leaf, 0.86 + i * 0.08 - s * 0.03), {live = true, item = "leaf", z = -1}) end end
    elseif d.tree == "tall" then
      beam(0, 0, 0.1, 2.6, 0.2, d.bark, bark)
      blob(-0.25, 2.3 * k, 0.55, d.leaf, true, "leaf") blob(0.3, 2.7 * k, 0.5, U.mul(d.leaf, 1.08), true, "leaf") blob(0, 3.2 * k, 0.4, U.mul(d.leaf, 1.15), true, "leaf")
    else
      beam(0, 0, 0.03, 1.6, 0.32, d.bark, bark) beam(0.05, 0.9, 0.6, 1.5, 0.13, d.bark, bark)
      blob(-0.7, 1.85 * k, 0.58, U.mul(d.leaf, 0.9), true, "leaf") blob(0.72, 1.8 * k, 0.55, d.leaf, true, "leaf") blob(0, 2.3 * k, 0.8, U.mul(d.leaf, 1.08), true, "leaf")
    end
  elseif kind == "stone" or kind == "ore" then
    local c, item = kind == "ore" and {0.36, 0.33, 0.35} or d.c, IT.has("stone") and "stone" or nil
    blob(-0.35, 0.22, 0.5, U.mul(c, 0.86), nil, item) blob(0.45, 0.14, 0.4, c, kind == "stone", item) put(0.02, 0.42, 0.6, 0.42, U.mul(c, 1.08), {rot = 14, live = kind == "stone", item = item, z = -1})
    if kind == "ore" then for i = 0, 4 do put(-0.55 + i * 0.27, 0.15 + (i % 3) * 0.22, 0.2, 0.2, d.c, {rot = 45, live = true, z = 0}) end end
  elseif kind == "fiber" then
    for i = -2, 2 do beam(i * 0.1, 0, i * 0.28, 1.15 - abs(i) * 0.12, 0.1, d.c, {live = true}) put(i * 0.29, 1.08 - abs(i) * 0.12, 0.14, 0.2, U.mul(d.c, 1.25), {live = true, z = 0}) end
  else
    local up = d.tree and 1.1 or 0
    if up > 0 then put(0, 0, 0.24, 1.2, {0.4, 0.28, 0.18}, {item = "wood"}) end
    if not d.big then blob(-0.3, up + 0.35, 0.48, d.leaf, nil, "leaf") blob(0.35, up + 0.4, 0.45, U.mul(d.leaf, 1.1), nil, "leaf") else put(0, 0, 1.9, 0.12, d.leaf) end
    for i = 0, d.big and 2 or 4 do
      if d.big then put(i * 0.6 - 0.6, 0.1, 0.46, 0.4, d.c, {live = true, z = 0}) else put(-0.5 + i * 0.26, up + 0.12 + (i * 7 % 4) * 0.15, 0.17, 0.17, d.c, {rot = 45, live = true, z = 0}) end
    end
  end
  return l
end

---------------------------------------------------------------- small effects
local FX = {list = {}}
function FX.add(x, y, w, h, c, vx, vy, life, o)
  if W.speed > 5 or #FX.list >= 12 or P.used() > P.cap() - 20 then return end
  local p = {x = x, y = y, w = w, h = h, c = c, a = 1, rot = 0, vx = vx, vy = vy, life = life, t = 0, g = 0, turn = 0, z = 20}
  for a, b in pairs(o or {}) do p[a] = b end
  P.put(p)
  FX.list[#FX.list + 1] = p
end
function FX.chips(x, y, c, dir) for _ = 1, 2 do FX.add(x, y, 0.09, 0.09, c, (rnd() - 0.5) * 3 - dir, 2 + rnd() * 2, 0.6, {g = 9, turn = 400}) end end      -- while working
function FX.shot(x1, y1, x2, y2, kind, c)       -- arrows and cannonballs
  local t, big = max(0.12, abs(x2 - x1) / 16), kind == "cannon"
  FX.add(x1, y1, big and 0.2 or 0.55, big and 0.2 or 0.05, c, (x2 - x1) / t, (y2 - y1) / t + 2 * t, t, {g = 4, aim = true})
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
      A.color(p.e, p.c, p.a * (1 - (p.t / p.life) ^ 2))
    end
  end
end
