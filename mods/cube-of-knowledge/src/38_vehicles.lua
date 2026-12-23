---------------------------------------------------------------- vehicles
-- v speed, load extra cargo, alt flying height, armor and force in war, like which character likes it
local VH = {}
VH.KIND = {
  cart    = {c = {wood = 4}, v = 1.5, load = 5, like = "work", name = "cart"},
  bike    = {c = {metal = 2}, v = 1.8, load = 1, like = "kind", name = "bicycle"},
  car     = {c = {metal = 4}, v = 2.4, load = 5, like = "work", name = "car"},
  tank    = {c = {metal = 6}, v = 1.4, load = 2, armor = 0.55, force = 1.7, like = "brave", name = "tank"},
  balloon = {c = {fiber = 4, wood = 1}, v = 1.6, load = 2, alt = 7, like = "curious", name = "balloon"},
  plane   = {c = {metal = 3, fiber = 2, wood = 1}, v = 3.2, load = 2, alt = 9, force = 1.3, like = "curious", name = "airplane"},
}
VH.IDEAL = {0.62, 0.38, 0.82, 0.55}              -- hidden best shape: length, bulk, sleekness, flair
VH.MAX = 9
function VH.fit(g)
  local d = 0
  for i = 1, 4 do d = d + (g[i] - VH.IDEAL[i]) ^ 2 end
  return 0.82 + 0.4 * max(0, 1 - d * 1.5)
end
function VH.count() local c = 0 for _, n in ipairs(W.npcs) do if n.ride and not n.dead then c = c + 1 end end return c end
function VH.value(n, k, fit)
  local d = VH.KIND[k]
  local war = n.home and n.home.nat and W.atWar(n.home.nat)
  return d.v * fit + d.load * 0.09 + (d.force and (war and 1.6 or 0.2) * d.force or 0) + n.tr[d.like] * 1.2
end
function VH.best(n)                              -- a vehicle worth building, or nil
  if not n.home or not W.fancy or n.child and n.age < 200 then return end
  if not n.ride and VH.count() >= VH.MAX then return end
  local b, bv = nil, n.ride and VH.value(n, n.ride.kind, VH.fit(n.ride.g)) + 0.6 or 0.5
  for k, d in pairs(VH.KIND) do
    if n.know[k] and M.afford(n, d.c) and (not n.ride or n.ride.kind ~= k) then
      local ds = n.home.design["v_" .. k]
      local v = VH.value(n, k, ds and VH.fit(ds.gene) or 0.95)
      if v > bv then b, bv = k, v end
    end
  end
  return b, bv
end
function VH.build(n, k, gene, name)
  local d, used = VH.KIND[k], {}
  for m, q in pairs(d.c) do used[m] = M.spend(n, m, q) end
  VH.drop(n)
  local ds = n.home.design["v_" .. k]
  local g = gene or ds and ds.gene
  if not g then g = {} for i = 1, 4 do g[i] = 0.3 + rnd() * 0.4 end end
  local h = n.home
  n.ride = {kind = k, g = g, x = n.x, name = name or ds and ds.name or (used.metal or used.wood or used.fiber) .. " " .. d.name,
    m = {wood = used.wood or K.local_(h, "wood"), metal = used.metal or K.local_(h, "metal"), fiber = used.fiber or K.local_(h, "fiber")}}
  return n.ride
end
function VH.speed(n) return n.drive and n.ride and VH.KIND[n.ride.kind].v * VH.fit(n.ride.g) or 1 end
function VH.near(n) return n.ride and (n.drive or abs(n.ride.x - n.x) < 4) and VH.KIND[n.ride.kind] or nil end
function VH.drop(n, wreck)
  local r = n.ride
  if r and r.parts then
    for i, p in ipairs(r.parts) do
      if wreck and p.e and i <= 5 then p.gone = true P.crumble(p.e, n.dir or 1) p.e = nil else P.drop(p) end
    end
    r.parts = nil
  end
  n.ride, n.drive = nil, nil
end

---- drawing: x forward from the middle, y up from the ground
local DR = {}
local function kit(n, r)
  local h = {parts = {}, g = r.g, wood = K.color("wood", r.m.wood), metal = K.color("metal", r.m.metal), cloth = K.color("fiber", r.m.fiber),
    nation = n.home and W.colorOf(n.home) or {0.8, 0.3, 0.2}}
  h.body = U.mix(h.metal, h.nation, 0.55)
  h.dark = {0.17, 0.17, 0.2}
  function h.put(x, y, w, ht, c, o)
    local p = {u = x, v = y + ht / 2, w = w, h = ht, c = c, r = 0, z = 12}
    if o then for a, b in pairs(o) do p[a] = b end end
    if not (p.deco and CFG.DETAIL < p.deco) then h.parts[#h.parts + 1] = p end
    return p
  end
  function h.beam(x1, y1, x2, y2, t, c, o)
    local len = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    local p = h.put((x1 + x2) / 2, (y1 + y2) / 2 - t / 2, len, t, c, o)
    p.r = U.deg(x2 - x1, y2 - y1)
    return p
  end
  function h.wheel(x, r0, c, spokes)
    if IT.has("wheel") then h.put(x, 0, r0 * 2, r0 * 2, {1, 1, 1}, {roll = r0, z = 13, item = "wheel"}).v = r0 return end
    for q = 0, 1 do h.put(x, 0, r0 * 1.72, r0 * 1.72, c or h.dark, {r = q * 45, roll = r0, z = 13, deco = q == 0 and 0 or 1}).v = r0 end
    h.put(x, 0, r0 * 0.7, r0 * 0.7, spokes or h.metal, {roll = r0, z = 14, deco = 1}).v = r0
  end
  return h
end
function DR.cart(h)
  local L = 1.4 + 0.6 * h.g[1]
  h.put(0, 0.42, L, 0.14, U.mul(h.wood, 0.8)) h.put(0, 0.56, L, 0.3 + 0.2 * h.g[2], h.wood)
  h.put(-L / 2 + 0.05, 0.5, 0.1, 0.62, U.mul(h.wood, 0.7), {deco = 1}) h.put(L / 2 - 0.05, 0.5, 0.1, 0.62, U.mul(h.wood, 0.7), {deco = 1})
  h.beam(L / 2, 0.55, L / 2 + 0.75, 0.72, 0.07, U.mul(h.wood, 0.7), {deco = 1})
  h.put(-0.3, 0.9, 0.4, 0.32, h.cloth, {z = 11, deco = 2}) h.put(0.2, 0.9, 0.34, 0.26, h.nation, {z = 11, deco = 2})
  if h.g[4] > 0.6 then h.put(0, 1.45, L * 0.9, 0.16, h.nation, {z = 14, deco = 2}) end       -- a roof of cloth
  h.wheel(-L * 0.3, 0.3 + 0.1 * h.g[3], U.mul(h.wood, 0.6), U.mul(h.wood, 1.2)) h.wheel(L * 0.3, 0.3 + 0.1 * h.g[3], U.mul(h.wood, 0.6), U.mul(h.wood, 1.2))
end
function DR.bike(h)
  local r0, d = 0.3 + 0.08 * h.g[2], 0.5 + 0.2 * h.g[1]
  h.wheel(-d, r0) h.wheel(d, r0)
  h.beam(-d, r0, -0.1, 0.75, 0.07, h.body) h.beam(-0.1, 0.75, d * 0.75, 0.8, 0.07, h.body) h.beam(d, r0, d * 0.7, 0.98, 0.07, h.body)
  h.beam(-0.15, 0.3, d * 0.75, 0.75, 0.06, h.body, {deco = 2}) h.put(-0.15, 0.78, 0.3, 0.09, h.dark, {deco = 1}) h.put(d * 0.68, 0.97, 0.22, 0.07, h.dark, {deco = 1})
end
function DR.car(h)
  local L, H = 1.9 + 0.7 * h.g[1], 0.38 + 0.2 * h.g[2]
  local sleek = h.g[3]
  h.put(0, 0.24, L, H, h.body) h.put(0, 0.24, L + 0.1, 0.12, U.mul(h.metal, 0.7), {deco = 1, z = 13})
  h.put(0, 0.24 + H * 0.55, L, 0.07, U.mix(h.body, {1, 1, 1}, 0.6), {deco = 2, z = 13})
  if sleek < 0.7 then                            -- closed cabin, otherwise an open sports car
    local w = L * (0.56 - 0.12 * sleek)
    h.put(-0.12, 0.24 + H, w, 0.44, {0.62, 0.84, 0.94}, {z = 11, a = 0.75}) h.put(-0.12, 0.66 + H, w + 0.08, 0.1, U.mul(h.body, 0.85), {z = 13})
    h.put(-0.12, 0.24 + H, 0.08, 0.44, h.body, {z = 13, deco = 2}) h.beam(-0.12 + w / 2, 0.68 + H, w / 2 + 0.12, 0.24 + H, 0.09, U.mul(h.body, 0.9), {z = 13})
  else h.beam(0.3, 0.24 + H, 0.12, 0.62 + H, 0.06, {0.7, 0.88, 0.95}, {z = 13}) end
  h.put(L / 2 - 0.05, 0.3 + H * 0.3, 0.12, 0.15, {1, 0.92, 0.55}, {z = 14}) h.put(-L / 2 + 0.04, 0.3 + H * 0.3, 0.09, 0.14, {0.9, 0.15, 0.12}, {z = 14, deco = 2})
  if h.g[4] > 0.6 then h.put(-L / 2 + 0.1, 0.34 + H, 0.42, 0.07, h.dark, {deco = 2}) h.put(-L / 2 + 0.16, 0.24 + H, 0.07, 0.12, h.dark, {deco = 2}) end
  h.wheel(-L * 0.3, 0.27 + 0.05 * h.g[2]) h.wheel(L * 0.31, 0.27 + 0.05 * h.g[2])
end
function DR.tank(h)
  local L = 2.1 + 0.6 * h.g[1]
  local c = U.mul(U.mix(h.metal, h.nation, 0.35), 0.75)
  h.put(0, 0, L, 0.42, h.dark) h.put(0, 0.42, L * 0.94, 0.4 + 0.12 * h.g[2], c) h.beam(L * 0.47, 0.46, L * 0.36, 0.86, 0.1, U.mul(c, 0.85), {deco = 2})
  h.put(-0.1, 0.84 + 0.1 * h.g[2], L * 0.46, 0.36, U.mul(c, 1.12)) h.beam(0.25, 1.05 + 0.1 * h.g[2], 1.35 + 0.5 * h.g[3], 1.18 + 0.1 * h.g[2], 0.14, U.mul(c, 0.7))
  for i = -1, 1 do h.put(i * L * 0.3, 0.05, 0.32, 0.32, h.metal, {roll = 0.2, z = 13, deco = i == 0 and 2 or 1}) end
  h.put(-L * 0.3, 1.0, 0.05, 0.75, h.metal, {deco = 2, z = 11}) h.put(-L * 0.3 - 0.2, 1.5, 0.38, 0.24, h.nation, {deco = 1, z = 11})
end
function DR.balloon(h)
  local R = 1.15 + 0.35 * h.g[2]
  local cy = 2.6 + R
  h.put(0, 0, 0.85, 0.6, U.mul(h.wood, 0.9)) h.put(0, 0.56, 0.95, 0.09, U.mul(h.wood, 0.65), {z = 13, deco = 1})
  h.beam(-0.38, 0.6, -R * 0.5, cy - R * 0.75, 0.04, h.dark, {z = 7}) h.beam(0.38, 0.6, R * 0.5, cy - R * 0.75, 0.04, h.dark, {z = 7})
  h.put(0, 1.75, 0.2, 0.34, {1, 0.6, 0.15}, {burn = true, z = 8})
  for i = 0, 4 do                                -- a round envelope in stripes
    local y = -0.8 + i * 0.4
    local w = sqrt(max(0.05, 1 - y * y * 0.92)) * 2 * R * (y < -0.5 and 0.8 or 1)
    h.put(0, cy + (y - 0.2) * R, w, 0.4 * R, i % 2 == 0 and h.nation or U.mix(h.cloth, {1, 1, 1}, 0.25), {z = 8})
  end
  if h.g[4] > 0.5 then h.put(0, cy - 0.28, 0.56, 0.56, {0.62, 0.25, 0.95}, {r = 45, z = 9, deco = 1}) end
end
function DR.plane(h)
  local L = 2.3 + 0.8 * h.g[1]
  local H = 0.36 + 0.18 * h.g[2]
  h.put(0, 0.35, L * 0.8, H, h.body) h.beam(-L * 0.36, 0.42 + H * 0.4, -L * 0.62, 0.62 + H * 0.5, H * 0.55, h.body, {z = 11})
  h.put(L * 0.43, 0.38, 0.24, H * 0.8, h.metal, {z = 13}) h.beam(-L * 0.52, 0.5 + H * 0.5, -L * 0.64, 1.15 + H * 0.4, 0.2, h.nation, {deco = 0})
  h.put(0.05, 0.42, 0.95 + 0.5 * h.g[3], 0.12, U.mix(h.cloth, h.nation, 0.5), {r = 4, z = 14})
  if h.g[4] > 0.5 then                           -- a second wing
    h.put(0.12, 1.25 + H, 1.05 + 0.5 * h.g[3], 0.12, U.mix(h.cloth, h.nation, 0.5), {r = 4, z = 14})
    h.put(-0.2, 0.5, 0.05, 0.85 + H, h.wood, {z = 13, deco = 2}) h.put(0.42, 0.5, 0.05, 0.85 + H, h.wood, {z = 13, deco = 2})
  end
  h.put(0.3, 0.35 + H, 0.34, 0.24, {0.65, 0.87, 0.95}, {z = 11, a = 0.8, deco = 1})
  h.put(L * 0.43 + 0.16, 0.38 + H * 0.4 - 0.5, 0.07, 1.0, U.mul(h.wood, 0.8), {prop = true, z = 14})
  h.wheel(0.35, 0.17) h.put(-L * 0.4, 0.18, 0.06, 0.2, h.dark, {deco = 2})
end
function VH.make(n)
  local r = n.ride
  local h = kit(n, r)
  DR[r.kind](h)
  r.parts = h.parts
  for _, p in ipairs(r.parts) do p.x, p.y, p.rot = r.x, W.groundAt(r.x) + p.v, p.r P.put(p) end
  r.key = nil
end
function VH.move(n, dt)
  local r = n.ride
  if not r then return end
  if not W.fancy then return end
  if not r.parts then VH.make(n) end
  if n.drive then r.x = n.x end
  local y = n.drive and (n.y - n.foot + 0.02) or W.groundAt(r.x)
  local d = n.drive and n.dir or r.d or 1
  if n.drive then r.d = d end
  local moved = r.x - (r.lx or r.x)
  r.lx = r.x
  r.roll = (r.roll or 0) - moved * 57.3
  local flying = n.fly
  local fresh = false
  for _, p in ipairs(r.parts) do if p.e and not p.set then fresh = true end end
  local key = floor(r.x * 50) * 100003 + floor(y * 50) + d
  if key == r.key and not flying and not fresh then return end
  r.key = key
  local tilt = flying and r.kind == "plane" and U.clamp((n.climb or 0) * 4, -18, 18) or 0
  local ct, st = math.cos(tilt / 57.3), sin(tilt / 57.3)
  r.t = (r.t or 0) + dt
  for _, p in ipairs(r.parts) do
    if p.e then
      local u, v = p.u * ct - p.v * st, p.u * st + p.v * ct
      A.setPos(p.e, r.x + d * u, y + v)
      if p.roll then A.e(p.e, "rot", r.roll / p.roll + p.r) else A.e(p.e, "rot", d * (p.r + tilt)) end
      if p.prop then P.size(p.e, p.w, p.h * (flying and abs(sin(r.t * 31)) or 1)) end
      if p.burn then P.size(p.e, p.w, p.h * (flying and 0.8 + 0.4 * sin(r.t * 17) or 0.2)) end
      p.set = true
    end
  end
  if n.drive and (r.kind == "car" or r.kind == "tank") and rnd() < 0.08 then FX.add(r.x - d * 1.1, y + 0.3, 0.15, 0.15, {0.7, 0.7, 0.7}, -d * 0.6, 0.4, 1, {a = 0.5, grow = 0.2, z = -3}) end
end

---- robots carry material for their town
local RB = {list = {}}
function RB.of(s) local c = 0 for _, r in ipairs(RB.list) do if r.s == s then c = c + 1 end end return c end
function RB.build(s)
  local m = K.local_(s, "metal")
  s.stock.metal = s.stock.metal - 3
  K.use(s, "metal", 3, m)
  local r = {s = s, x = s.x, d = 1, load = 0, name = "R" .. rnd(2, 99), g = {rnd(), rnd(), rnd()}, m = m}
  RB.list[#RB.list + 1] = r
  W.tell(s.name .. " built a robot: " .. r.name .. ".", true)
end
function RB.make(r)
  local c, n = K.color("metal", r.m), W.colorOf(r.s)
  local w, h = 0.44 + 0.2 * r.g[1], 0.5 + 0.2 * r.g[2]
  r.parts = {}
  local function put(u, v, pw, ph, col, o)
    local p = {u = u, v = v, w = pw, h = ph, c = col, x = r.x, y = W.groundAt(r.x) + v, z = 9}
    if o then for a, b in pairs(o) do p[a] = b end end
    if p.deco and CFG.DETAIL < p.deco then return end
    r.parts[#r.parts + 1] = p
    P.put(p)
  end
  put(-w * 0.28, 0.2, 0.15, 0.4, U.mul(c, 0.6), {leg = 1}) put(w * 0.28, 0.2, 0.15, 0.4, U.mul(c, 0.6), {leg = -1})
  put(0, 0.4 + h / 2, w, h, c) put(0, 0.45 + h / 2, w * 0.5, h * 0.35, n, {z = 10, deco = 2})
  put(0, 0.62 + h, 0.36, 0.32, U.mul(c, 1.15)) put(0.07, 0.65 + h, 0.2, 0.08, r.g[3] < 0.5 and {0.3, 0.95, 1} or {1, 0.4, 0.3}, {z = 10})
  put(0, 0.88 + h, 0.05, 0.2, U.mul(c, 0.6), {deco = 1}) put(0, 1.0 + h, 0.1, 0.1, {1, 0.3, 0.25}, {deco = 1, z = 10})
  put(0.05, 0.5 + h * 0.4, 0.42, 0.36, {0.6, 0.42, 0.25}, {z = 11, box = true})
end
function RB.step(dt)                             -- the work, in simulated time
  for i = #RB.list, 1, -1 do
    local r = RB.list[i]
    local s = r.s
    if s.pop <= 0 or not W.fancy then
      r.idle = (r.idle or 0) + dt
      if r.idle > 200 then for _, p in ipairs(r.parts or {}) do P.drop(p) end remove(RB.list, i) end
    else
      r.idle = 0
      local goal
      if r.load == 0 then
        local nd = r.nd and W.node(r.nd)
        if not nd or nd.amt < 1 or nd.loose then
          local best, bv
          for _, q in ipairs(W.nodes) do
            if not q.loose and q.amt >= 4 then
              local v = -abs(q.x - s.x) * 0.15 - (s.stock[q.kind] or 0)
              if not bv or v > bv then best, bv = q, v end
            end
          end
          nd, r.nd = best, best and best.id
        end
        if nd then
          goal = nd.x
          if abs(r.x - nd.x) < 0.5 then
            r.w = (r.w or 0) + dt
            if r.w > 4 then
              r.w = 0
              r.load = min(4, floor(nd.amt))
              nd.amt = nd.amt - r.load
              r.kind, r.var = nd.kind, nd.var
            end
          end
        end
      else
        goal = s.x + 1
        if abs(r.x - goal) < 0.6 then
          s.stock[r.kind] = min(60, s.stock[r.kind] + r.load)
          K.add(s, r.kind, r.var, r.load)
          r.load, r.nd = 0, nil
          S.ready(s)
        end
      end
      if goal and abs(goal - r.x) > 0.05 then
        r.d = U.sign(goal - r.x)
        r.x = r.x + r.d * min(abs(goal - r.x), 1.9 * dt)
      end
    end
  end
end
function RB.draw()
  for _, r in ipairs(RB.list) do
    if W.fancy then
      if not r.parts then RB.make(r) end
      local y = W.groundAt(r.x)
      local walk = abs(r.x - (r.lx or r.x)) > 0.001
      r.lx = r.x
      for _, p in ipairs(r.parts) do
        if p.e then
          local up = p.leg and walk and 0.08 * max(0, sin(A.now * 12) * p.leg) or 0
          A.setPos(p.e, r.x + r.d * p.u, y + p.v + up)
          if p.box then
            local on = r.load > 0
            if on ~= p.on then p.on = on A.color(p.e, on and K.color(r.kind, r.var) or p.c, on and 1 or 0) end
          end
        end
      end
    end
  end
end
