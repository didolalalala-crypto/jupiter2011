---------------------------------------------------------------- event log
function W.tell(s) W.event = s A.log("* " .. s) end
function W.day() return floor(W.t / 120) + 1 end
function W.era() local t = W.tech return t.engine and 6 or #W.nations > 0 and 5 or t.metal and 4 or t.fire and 3 or t.blade and 2 or 1 end
function W.say(n, key, v, force)
  v = v or {}
  v.n = n.name
  v.s = v.s or (n.home and n.home.name) or "our home"
  local s = U.fill(U.pick(L[key]), v)
  M.practice(n, "speech", 0.02)
  if force or A.now - (W.lastSay or -9) > 0.7 then
    W.lastSay = A.now
    W.chat = n.name .. ": " .. s
    A.log("[" .. n.name .. "] " .. s)
  end
end

---------------------------------------------------------------- body
local B = {}
local VH                                        -- vehicles
local LEG = U.split("leg|foot|feet|thigh|shin|calf|knee")
function B.attach(n, e)
  local b = A.body(e)
  if not b then b = {top = e, key = A.key(e), core = e, parts = {e}, keys = {[A.key(e)] = true}, name = A.name(e)} end
  n.body, n.root, n.parts = b, b.core, b.parts
  for k in pairs(b.keys) do W.seen[k] = true end
  local x, y = A.pos(n.root)
  n.x, n.y, n.bx = x or 0, y or 0, x or 0
  local low = n.y
  n.legs = {}
  for _, p in ipairs(n.parts) do
    local px, py = A.pos(p)
    if py and py < low and p ~= b.top and abs(px - n.x) < 3 then low = py end
    local nm = A.name(p)
    for _, w in ipairs(LEG) do if p ~= b.top and #n.legs < 4 and nm:find(w, 1, true) then n.legs[#n.legs + 1] = p break end end
  end
  n.foot = max(0.4, n.y - low + 0.25)
  n.hpOf = n.root
  n.nh = A.e(n.root, "hp")
  if type(n.nh) ~= "number" then n.hpOf = b.top n.nh = A.e(b.top, "hp") end
  if type(n.nh) ~= "number" or n.nh <= 0 then n.nh = nil end
  n.nhLast = n.nh
  n.aliveOf = nil
  for _, p in ipairs({b.top, n.root}) do if A.e(p, "alive") == true then n.aliveOf = p end end
  -- how this kind of body stands
  B.pose = B.pose or {}
  for _, p in ipairs(n.parts) do if A.name(p):find("head", 1, true) and not n.head then n.head = p end end
  local _, hy = A.pos(n.head)
  if hy and hy > n.y + 0.3 then
    n.pose = {}
    for i, p in ipairs(n.parts) do local px, py = A.pos(p) if px then n.pose[i] = {px - n.x, py - n.y} end end
    B.pose[b.name .. #n.parts] = n.pose
  else n.pose = B.pose[b.name .. #n.parts] end
end
function B.standUp(n, dt)                        -- somebody who lies on the ground gets up again
  if not (n.head and n.pose) then return end
  local _, hy = A.pos(n.head)
  if hy and hy < n.y + 0.12 then n.lying = (n.lying or 0) + dt else n.lying = nil end
  if (n.lying or 0) < 1.5 then return end
  n.lying = -2
  local gy = W.groundAt(n.x) + n.foot
  for i, p in ipairs(n.parts) do
    local o = n.pose[i]
    if o then A.e(p, "rot", 0) A.setPos(p, n.x + o[1], gy + 0.1 + o[2]) A.setVel(p, 0, 0) end
  end
  n.moved = true
end
function B.destroy(n)
  A.destroy(n.body.top)
  for _, p in ipairs(n.parts) do if A.valid(p) then A.destroy(p) end end
end
function B.copy(n)                               -- what to clone to get another body of this kind
  local b = n and n.body
  return b and {id = A.id(b.top) or b.top, e = b.top} or nil
end
function B.tint(n, c, a) for _, p in ipairs(n.parts) do A.color(p, c, a) end end
function B.shift(n, dx, dy)                      -- read everything first: moving the top also moves what hangs on it
  local at = {}
  for i, p in ipairs(n.parts) do local x, y = A.pos(p) if x then at[i] = {x + dx, y + dy} end end
  for i, p in ipairs(n.parts) do if at[i] then A.setPos(p, at[i][1], at[i][2]) A.setVel(p, 0, 0) end end
end
-- Walking: every game version moves bodies a little differently. Each person starts with the first way
-- and changes it when they notice that they don't get anywhere.
B.WAYS = {"velocity", "force", "steps", "pulling the body"}
function B.push(n, vx, vy)
  local way = n.way or W.way or 1
  if way == 1 then
    for _, p in ipairs(n.parts) do
      if vy == nil then
        local _, cy = A.vel(p)
        A.setVel(p, vx, cy or n.vy or 0)
      else A.setVel(p, vx, vy) end
    end
  elseif way == 2 then
    local f = n.force or W.force or 40
    for _, p in ipairs(n.parts) do
      local cx, cy = A.vel(p)
      A.e(p, "force", cx and U.clamp((vx - cx) * f, -f * 6, f * 6) or vx * f, vy and (vy - (cy or 0)) * f or 0)
    end
  else
    local dx, dy = vx * A.step, vy and vy > 0 and 0.06 or 0
    if way == 3 then B.shift(n, dx, dy)
    else local x, y = A.pos(n.body.top) if x then A.setPos(n.body.top, x + dx, y + dy) end end
    n.moved = true
  end
end
function B.learnWalk(n, v, dt)                   -- did that really move me?
  if n.wayDir ~= U.sign(v) then n.wayDir, n.wayX, n.wayWant = U.sign(v), n.x, 0 end
  n.wayWant = n.wayWant + abs(v) * dt
  if n.wayWant < (n.wayOk and 6 or 1.6) then return end
  local got = (n.x - n.wayX) * n.wayDir
  local way = n.way or W.way or 1
  if got > n.wayWant * 0.25 then
    if not W.wayKnown then A.log("[bridge] people walk by " .. B.WAYS[way] .. (way == 2 and " " .. (n.force or W.force or 40) or "")) end
    n.wayOk, n.wayBad, W.wayKnown, W.way, W.force = true, 0, true, way, n.force or W.force
  else
    n.wayBad = (n.wayBad or 0) + 1
    if not n.wayOk or n.wayBad >= 3 then
      n.wayOk = nil
      local f = n.force or W.force or 40
      if way == 2 and f < 3000 then n.way, n.force = 2, f * 4
      else n.way, n.force = way % 4 + 1, nil end
      W.wayTries = (W.wayTries or 0) + 1
      if W.wayTries <= 12 then A.log("[bridge] " .. n.name .. " did not get anywhere by " .. B.WAYS[way] .. ", now trying " .. B.WAYS[n.way]) end
      n.wayBad = 0
    end
  end
  n.wayX, n.wayWant = n.x, 0
end
function B.swing(n, on)                          -- moving legs
  if n.legs and #n.legs > 1 and (n.way or W.way or 1) == 1 then
    for i, p in ipairs(n.legs) do A.e(p, "spin", on and (i % 2 == 0 and 1 or -1) * 95 * math.cos(n.gait or 0) or 0) end
  end
end
-- once per tick: read the body and notice outside effects (the player's hand, damage)
function B.read(n)
  if not A.valid(n.root) then return false end
  local x, y = A.pos(n.root)
  if not x then return false end
  if n.moved then n.moved = nil n.y = y n.still = -1
  elseif abs(x - n.bx) > 1.3 or y - n.y > 1.6 then
    n.lift = (n.lift or 0) + 1
    if A.now - (n.handT or -99) > 12 then
      n.handT = A.now
      M.remember(n, "hand", "an invisible hand threw me", 2.5)
      n.god = U.clamp(n.god - 0.08 + n.tr.kind * 0.06, -1, 1)
      W.say(n, "hand")
    end
  end
  n.vy = U.clamp((y - n.y) / A.step, -12, 6)      -- if velocity can't be read, get the fall from positions
  n.x, n.y, n.bx = x, y, x
  if n.nh then
    local h = A.e(n.hpOf, "hp")
    if type(h) == "number" then
      local drop = (n.nhLast - h) / n.nh * 100
      n.nhLast = h
      if drop > 3 then
        n.hp = n.hp - drop
        local by = n.hitT and W.t - n.hitT < 1.5
        if not by then
          n.god = U.clamp(n.god - drop / 80, -1, 1)
          M.remember(n, "hurt", "I felt a pain that came from the sky", 2)
          W.say(n, "hurt")
        end
      end
      if h <= 0 then n.hp = 0 end
    end
  end
  if n.aliveOf and A.e(n.aliveOf, "alive") == false then n.hp = 0 end
  local b = floor(x / 3)
  local g = y - n.foot
  local old = W.ground[b]
  n.still = abs(g - (n.lastG or 1e9)) < 0.03 and (n.still or 0) + 1 or 0     -- don't measure in the air
  if n.still >= 5 then W.ground[b] = old and U.lerp(old, g, g < old and 0.5 or 0.05) or g end
  n.lastG = g
  if not W.gy then W.gy = g end
  if y < W.groundAt(x) - 25 then B.shift(n, W.cx - x, W.groundAt(W.cx) + n.foot + 1 - y) n.moved = true end
  return true
end
-- walk to the goal: physics at low speeds, sliding when fast-forwarding
function B.drive(n, dt)
  local S = W.speed
  if n.swung and not n.goal then n.swung = nil B.swing(n, false) end
  if not n.drive then B.standUp(n, dt) end
  if n.goal and n.hp > 0 then
    local dx = n.goal - n.x
    n.dir = U.sign(dx)
    if S <= 3 and abs(n.x - n.bx) < 1e-6 then
      local v = CFG.WALK * (1 - 0.35 * (1 - n.energy)) * S * U.sign(dx) * min(1, abs(dx) * 2) * VH.speed(n)
      v = U.clamp(v, -14, 14)
      n.gait = (n.gait or 0) + dt * 9 * S
      B.push(n, v, not n.drive and (n.way or W.way or 1) == 1 and sin(n.gait) > 0.93 and 1.3 or nil)
      if not n.drive then B.swing(n, true) n.swung = true end
      B.learnWalk(n, v, dt)
      -- stuck: jump, and learn where the obstacle is
      local b = floor(n.x / 2)
      if abs(n.x - (n.sx or 1e9)) < 0.03 * S then n.stuck = (n.stuck or 0) + dt else n.stuck = 0 end
      n.sx = n.x
      if n.stuck > 0.6 or ((n.jump[b] or 0) > 0 and A.now - (n.jt or 0) > 1.2) then
        if n.stuck > 0.6 then n.jump[b] = min(5, (n.jump[b] or 0) + 1) end
        B.push(n, v * 1.2, 5.5)
        n.jt = A.now
        n.stuck = n.stuck > 0.6 and n.stuck - 1.1 or 0
        n.tries = (n.tries or 0) + 1
        if n.tries > 6 then B.shift(n, U.sign(dx) * 1.2, 0.8) n.moved = true n.tries = 0 end
      end
    end
  end
  if abs(n.x - n.bx) > 1e-6 then             -- fast-forward: move the body to where the mind is
    local dy = W.groundAt(n.x) - W.groundAt(n.bx)
    B.shift(n, n.x - n.bx, dy)
    n.y, n.bx, n.moved = n.y + dy, n.x, true
  end
  -- the tool in hand
  if n.ride then VH.move(n, dt) end
  if n.toolParts then TL.move(n, dt) end
  local t = n.toolEnt
  if t then
    if A.valid(t) then
      n.swing = max(0, (n.swing or 0) - dt * 4)
      A.setPos(t, n.x + n.dir * (0.5 + 0.3 * n.swing), n.y + 0.15 + 0.35 * n.swing)
      A.e(t, "rot", n.dir * (25 - 80 * n.swing))
    else n.toolEnt = nil end
  end
end
function B.walk(n, x, tol)                    -- true on arrival
  tol = tol or 0.7
  x = U.clamp(x, W.cx - CFG.WORLD_R, W.cx + CFG.WORLD_R)
  local dx = x - n.x
  if abs(dx) <= tol then
    n.goal = nil
    n.drive = nil
    return true
  end
  n.goal = x
  local r = n.ride
  if r and not n.drive and abs(dx) > 6 and abs(r.x - n.x) < 7 then     -- far away: take the vehicle
    n.drive = true

  end
  if W.speed > 3 then
    n.dir = U.sign(dx)
    n.x = n.x + U.sign(dx) * min(abs(dx), CFG.WALK * (1 - 0.35 * (1 - n.energy)) * W.sub * VH.speed(n))
  end
  return false
end
function B.release(n)                            -- put the tool away
  if n.toolEnt then if n.toolOwn then A.destroy(n.toolEnt) else P.give(n.toolEnt) end n.toolEnt = nil end
  TL.drop(n)
  n.holding = nil
end
-- show the tool in hand
function B.hold(n, tool)
  if n.holding == tool then return end
  B.release(n)
  n.holding = tool
  local kind = tool.kind
  if tool.own or not A.state(kind).ok then n.toolParts, n.toolKey = TL.make(n, tool), nil return end
  local m = tool.m
  local tone = m and U.shade(K.color(m.hk, m.hv), 0.2) or {0.7, 0.7, 0.75}
  local function got(e, own)
    if not e then return end
    if n.dead or n.holding ~= tool then if own then A.destroy(e) else P.give(e) end return end
    A.e(e, "collide", false) A.e(e, "freeze", true)
    A.color(e, own and U.shade(tone, 0.5) or tone)
    if own then                      -- a handy size
      A.e(e, "scale", 1, 1)
      local w, h = A.size(e)
      if w and max(w, h) > 0.05 then local f = U.clamp(1.15 / max(w, h), 0.2, 2) A.e(e, "scale", f, f) end
    end
    n.toolEnt, n.toolOwn = e, own
  end
  local function block()
    P.take(n.x, n.y, tone, function(e) if e then P.size(e, 0.25, 0.9) end got(e, false) end)
  end
  if A.dead(kind) or not ALIAS[kind] then return block() end
  A.spawn(kind, n.x, n.y + 0.4, function(l) if l and l[1] then got(l[1], true) else block() end end)
end

---------------------------------------------------------------- resources
local NODE = {
  wood = {max = 14, grow = 0.10}, stone = {max = 16, grow = 0.07}, ore = {max = 12, grow = 0.05},
  fiber = {max = 10, grow = 0.10}, food = {max = 14, grow = 0.13},
}
function W.addNode(kind, x)
  local d, land = NODE[kind], K.land(x)
  local v = land[kind]
  if rnd() < 0.12 then v = U.pick(U.keys(K[kind])) end      -- now and then something rare grows here
  local nd = {id = W.id(), kind = kind, var = v, x = x, amt = d.max, max = d.max, ents = {}}
  W.nodes[#W.nodes + 1] = nd
  local g = W.groundAt(x)
  local function grow()
    for _, sl in ipairs(NL.parts(kind, v, rnd(100000))) do
      sl.x, sl.y, sl.a = x + sl.dx, g + sl.dy, 1
      if sl.natural then sl.base, sl.instead = g, grow end
      nd.ents[#nd.ents + 1] = sl
      P.put(sl)
    end
  end
  grow()
  return nd
end
function W.seedNodes()
  local kinds = {"wood","food","stone","fiber","ore","wood","stone","food","ore","fiber","wood","food"}
  local n = #kinds
  for i, k in ipairs(kinds) do
    local side = i % 2 == 0 and 1 or -1
    local d = 5 + floor((i - 1) / 2) * (CFG.WORLD_R - 9) / (n / 2 - 1)
    W.addNode(k, W.cx + side * d + U.gauss())
  end
end
function W.growNodes(dt)
  for i = #W.nodes, 1, -1 do
    local nd = W.nodes[i]
    do
      nd.amt = min(nd.max, nd.amt + NODE[nd.kind].grow * dt)
      local lvl = floor(nd.amt / nd.max * 4)
      if lvl ~= nd.lvl then
        nd.lvl = lvl
        local f = nd.amt / nd.max
        for _, sl in ipairs(nd.ents) do
          if sl.live then                       -- leaves, nuggets and fruit get fewer
            sl.a = 0.3 + 0.7 * f
            if sl.e then P.color(sl.e, sl.c, sl.a) P.size(sl.e, sl.w * (0.65 + 0.35 * f), sl.h * (0.65 + 0.35 * f)) end
          end
        end
      end
    end
  end
end
function W.node(id) for _, nd in ipairs(W.nodes) do if nd.id == id then return nd end end end

---------------------------------------------------------------- vehicles
VH = {KIND = {cart = {need = "wheel", c = {wood = 3}, v = 1.7, load = 4}, car = {need = "car", c = {metal = 3, wood = 1}, v = 3.2, load = 6}}}
function VH.near(n) return n.ride and abs(n.ride.x - n.x) < 6 and VH.KIND[n.ride.kind] or nil end
function VH.speed(n) return n.drive and VH.KIND[n.ride.kind].v or 1 end
function VH.best(n)                             -- something faster to build
  for _, k in ipairs({"car", "cart"}) do
    local d = VH.KIND[k]
    if n.know[d.need] and (not n.ride or d.v > VH.KIND[n.ride.kind].v) and M.afford(n, d.c) then return k end
  end
end
function VH.drop(n)
  for _, p in ipairs(n.ride and n.ride.parts or {}) do P.drop(p) end
  if n.ride then n.ride.parts = nil end
end
function VH.build(n, k)
  VH.drop(n)
  local v
  for m, q in pairs(VH.KIND[k].c) do v = M.spend(n, m, q) end
  n.ride = {kind = k, x = n.x, name = T.word() .. " " .. k, c = K.color(k == "car" and "metal" or "wood", v), len = 1.7 + rnd() * 0.9, top = 0.5 + rnd() * 0.4}
end
function VH.move(n, dt)
  local r, col = n.ride, n.home and W.colorOf(n.home) or {0.8, 0.3, 0.2}
  if not r.parts then
    local L, car = r.len, r.kind == "car"
    r.parts = {{u = 0, v = 0.62, w = L, h = car and 0.45 or 0.3, c = car and U.mix(r.c, col, 0.6) or r.c, z = 12, item = not car and "wood" or nil},
      {u = -0.1 * L, v = 0.8 + r.top / 2, w = L * 0.5, h = car and r.top or 0.1, c = car and {0.62, 0.84, 0.94} or col, z = car and 7 or 12}}
    for s = -1, 1, 2 do r.parts[#r.parts + 1] = {u = s * L * 0.32, v = 0.33, w = 0.66, h = 0.66, c = {0.9, 0.9, 0.9}, z = 13, item = "wheel", roll = true} end
    for _, p in ipairs(r.parts) do p.x, p.y = r.x, W.groundAt(r.x) + p.v P.put(p) end
    r.last = nil
  end
  if n.drive then r.x, r.d = n.x, n.dir end
  if r.x == r.last then return end
  r.spin = (r.spin or 0) - (r.x - (r.last or r.x)) * 170
  r.last = r.x
  local g, all = W.groundAt(r.x), true
  for _, p in ipairs(r.parts) do
    if p.e then A.setPos(p.e, r.x + (r.d or 1) * p.u, g + p.v) if p.roll then A.e(p.e, "rot", r.spin) end else all = false end
  end
  if not all then r.last = nil end
end

---------------------------------------------------------------- towns
-- need: the knowledge it takes, v: how much a town wants its first one, at: from how many buildings on, nat: only in a country
local PLAN = {
  hut = {house = 4}, house = {house = 6, need = "brick"}, farm = {need = "seed", food = 0.16}, windmill = {need = "gear", food = 0.24},
  workshop = {need = "forge", v = 0.9}, wall = {need = "hammer", def = 0.12}, tower = {need = "brick", def = 0.25},
  townhall = {need = "hammer", v = 1.3, at = 3}, castle = {need = "arch", def = 0.45, house = 5, v = 0.8, nat = true},
  factory = {need = "engine", v = 0.8}, monument = {v = 0.55, at = 2}, campfire = {need = "fire", v = 0.45, at = 2}, well = {v = 0.4, at = 3},
  market = {v = 0.6, nat = true}, school = {need = "arch", v = 0.75}, arch = {need = "arch", v = 0.4, nat = true},
  landmark = {need = "arch", v = 0.8, nat = true}, library = {need = "writing", v = 0.7}, hospital = {need = "medicine", v = 0.7}, skyscraper = {need = "skyscraper", house = 4},
}
local COLORS = {{0.85, 0.22, 0.2}, {0.2, 0.45, 0.9}, {0.95, 0.7, 0.15}, {0.25, 0.7, 0.35}, {0.65, 0.3, 0.8}, {0.95, 0.5, 0.2}, {0.2, 0.75, 0.75}}
function W.colorOf(s) return s.nat and s.nat.col or s.col end
function S.paint(s, sl)                         -- the color of a part: its material, shaded, with a touch of the country's color
  local role = ROLE[sl.role]
  if W.night and s.pop > 0 and sl.glow and sl.lit then return {1, 0.85, 0.42} end
  local c = sl.fix or role.fix
  if not c then c = U.mul(sl.role == "crop" and K.color("food", K.local_(s, "food")) or K.color(sl.k, sl.v), (role.tone or 1) * (sl.tone or 1)) end
  if sl.dye then c = U.mix(c, sl.dye, 0.55) end
  local tint = sl.tint or role.tint
  return tint and U.mix(c, W.colorOf(s), tint) or c
end
function S.slot(s, b, part, kind, v)            -- puts a part of the design at its place in the world
  local sl = {}
  for a, q in pairs(part) do sl[a] = q end
  sl.x, sl.y, sl.k, sl.v, sl.lit = b.x + part.x, b.g + part.y, kind, v, (part.x * 7.31 + part.y * 4.37) % 1 < 0.62
  if part.wall then sl.dye = b.look.paint end
  if part.px then sl.px, sl.py = b.x + part.px, b.g + part.py end
  sl.item = D.item(part, kind)
  sl.paint = function(a) return S.paint(s, a) end
  sl.c = S.paint(s, sl)
  return sl
end
function S.found(n, x, nat)
  local s = {id = W.id(), name = T.town(), x = x, l = x - 1.5, r = x + 1.5, pop = 0, know = {}, tried = {}, blds = {}, ruins = {},
    stock = {wood = 0, stone = 0, ore = 0, fiber = 0, food = 3, brick = 0, metal = 0}, mix = {}, design = {}, born = W.t,
    col = COLORS[W.uid % #COLORS + 1], nat = nat, level = 1}
  W.towns[#W.towns + 1] = s
  S.join(n, s)
  W.tell(n.name .. " founded " .. s.name .. " in " .. K.land(x).name .. ".")
  M.remember(n, "found", "I founded " .. s.name, 5)
  return s
end
function S.join(n, s)
  if n.home and n.home ~= s then n.home.pop = n.home.pop - 1 end
  if n.home ~= s then s.pop = s.pop + 1 end
  n.home = s
  B.tint(n, U.shade(W.colorOf(s), 0.55))
end
function S.near(x, r)
  local best, bd
  for _, s in ipairs(W.towns) do local d = abs(s.x - x) if d < (r or 1e9) and (not bd or d < bd) then best, bd = s, d end end
  return best, bd
end
function S.has(s, bp) local c = 0 for _, b in ipairs(s.blds) do if b.bp == bp then c = c + 1 end end return c end
function S.sum(s, f)
  local v = 0
  for _, b in ipairs(s.blds) do
    v = v + (PLAN[b.bp][f] or 0)
    if f == "house" and (b.bp == "house" or b.bp == "skyscraper") then v = v + b.look.floors - 2 end        -- every floor has beds
  end
  return v
end
function S.ruin(s, b)                          -- free land; neighboring plots grow together
  local x, w = b.x, b.w
  for i = #s.ruins, 1, -1 do
    local r = s.ruins[i]
    if x <= r.x + r.w + 1 and r.x <= x + w + 1 then w = max(x + w, r.x + r.w) x = min(x, r.x) w = w - x remove(s.ruins, i) end
  end
  s.ruins[#s.ruins + 1] = {x = x, w = w}
end
function S.plot(s, w)                          -- find an empty plot
  local br, bi
  for i, r in ipairs(s.ruins) do if r.w >= w - 0.01 and (not br or r.w < br.w) then br, bi = r, i end end
  if br then
    remove(s.ruins, bi)
    if br.w > w + 1.2 then s.ruins[#s.ruins + 1] = {x = br.x + w + 0.5, w = br.w - w - 0.5} end
    return br.x
  end
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R or b > W.cx + CFG.WORLD_R then return false end
    for _, o in ipairs(W.towns) do if o ~= s and a < o.r + 1 and b > o.l - 1 then return false end end
    return true
  end
  local L1, R1, left = s.l - 0.6 - w, s.r + 0.6, s.x - s.l <= s.r - s.x
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then s.l = L1 return L1 end
    if not left and free(R1, R1 + w) then s.r = R1 + w return R1 end
    left = not left
  end
end
function S.limit(s) return 6 + (s.know.engine and 4 or 0) + (s.know.car and 4 or 0) + min(6, #s.blds) end      -- how high can they build?
function S.dated(s)                            -- the building that would gain most from a renovation
  local t, best, bg = D.tier(s), nil, 0
  for _, b in ipairs(s.blds) do
    if (SPEC[b.bp] or b.bp == "castle" or b.bp == "skyscraper") and W.t - (b.born or 0) > 90 then
      local g = t - b.look.tier
      if b.bp == "house" and b.look.floors < t then g = g + 0.8 elseif b.bp == "skyscraper" then g = S.limit(s) - b.look.floors >= 3 and 3 or 0 end
      if g > bg then best, bg = b, g end
    end
  end
  return best, bg
end
function S.plan(s)                             -- decide the next project
  if s.project then return end
  local war = s.nat and W.atWar(s.nat)
  local want, n = {}, {}
  for _, b in ipairs(s.blds) do n[b.bp] = (n[b.bp] or 0) + 1 end
  local beds, food = S.sum(s, "house"), s.stock.food / (2 + s.pop * 2)
  local V = {hut = (s.pop + 1 - beds) * 0.5 - (n.house or 0) * 0.2, house = (s.pop + 2 - beds) * 0.45 + 0.35, farm = 1.1 - food - (n.farm or 0) * 0.3,
    windmill = 1 - food * 0.6 - (n.windmill or 0) * 0.6, tower = (war and 0.9 or 0.3) - (n.tower or 0) * 0.35, wall = (war and 0.7 or 0.1) - (n.wall or 0) * 0.25,
    skyscraper = (n.skyscraper or 0) < 1 + floor(#s.blds / 6) and 1.7 - (n.skyscraper or 0) * 0.5 or 0}
  for bp, d in pairs(PLAN) do
    local v = V[bp] or not n[bp] and d.v or 0
    if v > 0 and (not d.need or s.know[d.need]) and #s.blds >= (d.at or 0) and (s.nat or not d.nat) then want[#want + 1] = {bp, v + rnd() * 0.3} end
  end
  local old, gain = S.dated(s)
  if old then want[#want + 1] = {old.bp, 0.4 + 0.2 * gain, old} end
  table.sort(want, function(a, b) return a[2] > b[2] end)
  local mine = 0
  for _, b in ipairs(s.blds) do mine = mine + #b.blocks end
  local share = max(P.cap() * 0.75 / max(3, #W.towns), mine + (P.cap() - P.used() - 20) * 0.7)       -- every town gets its share of the parts
  for i = 1, #want do
    if want[i][2] <= 0.15 then break end
    local bp, b = want[i][1], want[i][3]
    local look = D.look(s, bp)
    if b then look.seed, look.floors = b.look.seed, bp == "skyscraper" and min(S.limit(s), b.look.floors + 4) or min(look.tier, b.look.floors + 1) end
    local todo, w, count, smoke = D.parts(bp, look)
    local more = count - (b and #b.blocks or 0) + (bp ~= "townhall" and not n.townhall and 30 or 0)      -- keep room for the town hall
    if P.used() + more <= P.cap() and mine + more <= share then
      local x = b and b.x or S.plot(s, w)
      if x then
        s.project = {name = b and b.name, bp = bp, x = x, w = w, todo = todo, i = 1, blocks = {}, look = look, smoke = smoke, old = b, used = {}, pref = {}}
        if b then W.tell(s.name .. " is renovating its " .. called(BUILD, bp) .. ".") end
        return S.ready(s)
      end
    end
  end
  if not want[1] or want[1][2] < 0.6 or W.t - (s.renewed or s.born) < 150 or #s.blds < 4 or not s.know.brick then return end
  for i, b in ipairs(s.blds) do                 -- no room left: something small makes way for something bigger
    if b.bp == "hut" or b.bp == "wall" or b.bp == "campfire" or b.bp == "well" or b.bp == "farm" and s.stock.food > 40 then
      s.renewed = W.t
      for _, sl in ipairs(b.blocks) do P.drop(sl) end
      remove(s.blds, i)
      S.ruin(s, b)
      return W.tell("An old " .. b.bp .. " in " .. s.name .. " was taken down to make room for a new building.")
    end
  end
end
function S.ready(s)                            -- is there material for the next part
  local p = s.project
  s.ready = false
  if not p then return end
  p.mat = nil
  local g = p.todo[p.i]
  if not g then return end
  local mats, u = ROLE[g[1].role].mats, p.used[g[1].role]
  if u and s.stock[u] >= 1 then s.ready = u return u end      -- stay with one material as long as it lasts
  for _, m in ipairs(mats) do if s.stock[m] >= 1 then s.ready = m return m end end
  p.mat = mats[#mats] == "metal" and "ore" or mats[#mats]
end
function S.lay(s, n)                           -- place one part and its trimmings
  local p = s.project
  local m = p and S.ready(s)
  if not m then return false end
  local g = p.todo[p.i]
  p.i = p.i + 1
  p.g = p.g or p.old and p.old.g or W.groundAt(p.x + p.w / 2)
  s.stock[m] = s.stock[m] - 1
  local v = K.use(s, m, 1, p.pref[m])
  p.pref[m] = p.pref[m] or v
  p.used[g[1].role] = m
  for i, part in ipairs(g) do
    local kind, var = m, v
    if i > 1 then
      kind = p.used[part.role]
      local mats = ROLE[part.role].mats
      for _, q in ipairs(mats) do if not kind and (s.stock[q] >= 1 or p.pref[q]) then kind = q end end
      kind = kind or mats[#mats]
      var = p.pref[kind] or K.local_(s, kind)
    end
    local sl = S.slot(s, p, part, kind, var)
    p.blocks[#p.blocks + 1] = sl
    local o = p.old and p.old.blocks[1] and remove(p.old.blocks, 1)          -- renovation: reshape an old part
    if o and o.e and not o.natural and P.kind(sl.item) == (P.kindOf[o.e] or "plain") then sl.e, o.e, o.gone = o.e, nil, true P.fit(sl)
    else if o then P.drop(o) end P.put(sl) end
    if i == 1 then FX.chips(sl.x, sl.y, sl.c, 0) end
  end
  if p.i > #p.todo then
    local b = p.old or {bp = p.bp, x = p.x, w = p.w, name = p.name}
    if p.old then for _, o in ipairs(b.blocks) do P.drop(o) end else s.blds[#s.blds + 1] = b end
    b.blocks, b.g, b.look, b.smoke, b.born, b.live = p.blocks, p.g, p.look, p.smoke, W.t, nil
    S.props(s, b)
    s.project, s.ready = nil, false
    if p.bp == "skyscraper" then
      b.name = b.name or T.tower()
      W.tell((p.old and "The tower grew! " or "SKYSCRAPER! ") .. s.name .. ": the " .. b.name .. " has " .. p.look.floors .. " floors (architect: " .. n.name .. ").")
      W.tallest = b.name
    elseif p.old then W.tell("The " .. called(BUILD, p.bp) .. " in " .. s.name .. " shines again.")
    else
      local a = {}
      for _, k in ipairs({"brick", "stone", "metal", "wood", "fiber"}) do if p.pref[k] and #a < 2 then a[#a + 1] = K.name(k, p.pref[k]) end end
      W.tell("New building in " .. s.name .. ": " .. called(BUILD, p.bp) .. " of " .. concat(a, " and ") .. " (builder: " .. n.name .. ").")
    end
    if p.bp == "townhall" then W.nationFrom(s) end
    S.level(s)
    return true, p.bp
  end
  S.ready(s)
  return true
end
local PROPS = {hut = {"barrel", "chair"}, house = {"flower", "chair", "barrel"}, workshop = {"anvil", "barrel"}, market = {"box", "barrel", "table"}, townhall = {"flower", "lamp"},
  school = {"table", "chair"}, library = {"chair", "lamp"}, hospital = {"bed"}, factory = {"barrel", "box"}, castle = {"barrel"}, campfire = {"chair", "box"}, skyscraper = {"lamp"}}
function S.props(s, b)                          -- real objects from the game stand around the buildings
  local d, c = U.dice(b.look.seed + 7), 0
  for _, k in ipairs(PROPS[b.bp] or {}) do
    if IT.has(k) and c < 2 and d() < 0.75 and P.used() < P.cap() - 30 then
      c = c + 1
      local sl = {x = b.x + b.w * (c == 1 and d(0.02, 0.2) or d(0.8, 0.98)), y = b.g, base = b.g, natural = k == "lamp" and 2.6 or 1.2, item = k, role = "prop", c = {1, 1, 1}, z = 6, a = 1}
      b.blocks[#b.blocks + 1] = sl
      P.put(sl)
    end
  end
end
function S.level(s)
  local v = #s.blds
  local lv = v >= 10 and 4 or v >= 6 and 3 or v >= 3 and 2 or 1
  if lv > s.level then W.tell(s.name .. " is now a " .. ({"camp", "village", "town", "city"})[lv] .. "!") end
  s.level = lv
end
function S.raze(s, dir)                        -- an enemy breaks a part, its trimmings fall with it
  local b = s.blds[#s.blds]
  if not b then return false end
  local p = s.project
  if p and p.old == b then                     -- an interrupted renovation: keep both halves
    for _, sl in ipairs(b.blocks) do p.blocks[#p.blocks + 1] = sl end
    b.blocks, s.project, s.ready = p.blocks, nil, false
  end
  local c = 0
  for i = #b.blocks, 1, -1 do
    local sl = remove(b.blocks)
    sl.gone = true
    if sl.e then if c < 3 then P.crumble(sl.e, dir) else P.give(sl.e) end c = c + 1 end
    if sl.cost then break end
  end
  b.smoke, b.live = nil, nil
  if #b.blocks == 0 then
    remove(s.blds)
    S.ruin(s, b)
    W.tell("A building was destroyed in " .. s.name .. ": " .. called(BUILD, b.bp) .. ".")
    S.level(s)
  end
  return true
end
function S.dye(s, only)                        -- repaint: new country, or only the lights
  local function dye(l)
    for _, sl in ipairs(l) do
      if sl.paint and (sl.glow or not only and (sl.tint or ROLE[sl.role].tint)) then sl.c = S.paint(s, sl) if sl.e then P.color(sl.e, sl.c, sl.a) end end
    end
  end
  for _, b in ipairs(s.blds) do dye(b.blocks) end
  if s.project then dye(s.project.blocks) end
end
function S.recolor(s)
  S.dye(s)
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then VH.drop(n) B.tint(n, U.shade(W.colorOf(s), 0.55)) end end
end
local ANIM = {}                                 -- things that move
function ANIM.flame(e, sl, t, s)
  local ph, f = sl.phase, s.pop > 0 and 0.75 + 0.35 * sin(t * 9 + sl.phase * 2.1) or 0.15
  P.size(e, sl.w * (0.85 + 0.2 * sin(t * 7 + ph)), sl.h * f)
  A.setPos(e, sl.x, sl.y - sl.h * (1 - f) / 2)
  A.color(e, {1, 0.45 + 0.35 * abs(sin(t * 6 + ph)), 0.12}, 0.92)
end
function ANIM.bob(e, sl, t) A.setPos(e, sl.x, sl.y + 0.12 * sin(t * 1.6)) A.e(e, "rot", t * sl.turn % 360) end
function ANIM.wave(e, sl, t) A.e(e, "rot", 5 * sin(t * 2.4 + sl.x)) end
function ANIM.blink(e, sl, t) A.color(e, t % 1.5 < 0.75 and {1, 0.3, 0.2} or {0.4, 0.15, 0.1}) end
function ANIM.blade(e, sl, t)
  local a = (sl.phase + t * 38) % 360
  A.setPos(e, sl.px + math.cos(a / 57.29578) * sl.rad, sl.py + sin(a / 57.29578) * sl.rad)
  A.e(e, "rot", a - 90)
end
function ANIM.crop(e, sl)
  if W.frame % 21 > 0 then return end
  local g = 0.25 + 0.75 * ((W.t / 90 + sl.phase) % 1)
  P.size(e, sl.w, sl.h * g)
  A.setPos(e, sl.x, sl.y - sl.h * (1 - g) / 2)
  A.color(e, U.mix({0.36, 0.58, 0.24}, sl.c, max(0, g * 1.6 - 0.6)))
end
function S.anim(dt)
  local night = CFG.NIGHT and W.speed <= 10 and W.t % 120 > 72
  if night ~= (W.night or false) then W.night = night for _, s in ipairs(W.towns) do S.dye(s, true) end end
  W.frame = (W.frame or 0) + 1
  if W.frame % 2 == 0 then return end
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do 
    if not b.live then b.live = {} for _, sl in ipairs(b.blocks) do if sl.anim then b.live[#b.live + 1] = sl end end end
    for _, sl in ipairs(b.live) do if sl.e then ANIM[sl.anim](sl.e, sl, A.now, s) end end
  end end
  W.puff = (W.puff or 0) + dt
  local s = W.puff > 0.25 and #W.towns > 0 and U.pick(W.towns)
  if s then
    W.puff = 0
    local b = #s.blds > 0 and U.pick(s.blds)
    local q = b and b.smoke and b.smoke[1]
    if q then FX.add(b.x + q[1], b.g + q[2], 0.3, 0.3, {0.8, 0.8, 0.82}, 0.2, 0.7, 3, {a = 0.5, turn = 25, z = -3}) end
  end
end
function S.tick(s, dt)
  s.stock.food = min(60, s.stock.food + S.sum(s, "food") * (S.has(s, "well") > 0 and 1.25 or 1) * dt)
  if S.has(s, "factory") > 0 and s.stock.ore >= 1 then
    s.fac = (s.fac or 0) + dt
    if s.fac > 12 then s.fac = 0 s.stock.ore = s.stock.ore - 1 s.stock.metal = s.stock.metal + 2 K.add(s, "metal", K.use(s, "ore", 1), 2) end
  end
  s.clock = (s.clock or 0) + dt
  if s.clock < 4 then return end
  s.clock = 0
  S.plan(s) S.ready(s)
  local ps, all = {}, 0
  for _, n in ipairs(W.npcs) do if not n.dead then all = all + 1 if n.home == s then ps[#ps + 1] = n end end end
  s.pop = #ps
  if S.has(s, "school") > 0 then                -- everyone learns what the town knows
    for _, n in ipairs(ps) do for t in pairs(s.know) do if not n.know[t] then M.learnTech(n, t, "school") break end end end
  end
  if not s.nat and #ps >= 2 and #s.blds >= 4 and W.t - s.born > 200 then W.nationFrom(s) end
  if #ps == 1 and W.t - s.born > 150 and not ps[1].trek then      -- someone left alone moves to the next town
    local best, bd
    for _, o in ipairs(W.towns) do
      local d = abs(o.x - s.x)
      if o ~= s and o.pop >= 1 and o.pop < 8 and not (s.nat and o.nat and s.nat ~= o.nat and W.relOf(s.nat, o.nat).st == "war") and (not bd or d < bd) then best, bd = o, d end
    end
    if best then S.join(ps[1], best) return W.tell(ps[1].name .. " was left alone and moved to " .. best.name .. ".") end
  end
  if #ps >= 2 and all + (W.births or 0) < CFG.MAX_NPCS and s.stock.food >= 6 and S.sum(s, "house") > #ps and W.t - (s.birth or s.born) > 110 then
    s.birth, s.stock.food, W.births = W.t, s.stock.food - 5, (W.births or 0) + 1
    local a, b = U.pick(ps), U.pick(ps)
    A.spawn("human", s.x, W.groundAt(s.x) + 1.6, function(l)
      W.births = W.births - 1
      local c = l and W.awaken(A.adopt(l).top, a, b)
      if c then S.join(c, s) W.tell("A child was born in " .. s.name .. ": " .. c.name .. " (family of " .. a.name .. ").") end
    end, nil, B.copy(a))
  end
  if #ps < 5 then return end                    -- a crowded town: someone ambitious leaves
  table.sort(ps, function(a, b) return a.tr.lead + a.tr.curious > b.tr.lead + b.tr.curious end)
  local n, f = ps[1], ps[#ps]
  if W.t - (s.colony or s.born) > 150 and #W.towns < 5 then
    s.colony = W.t
    local x = W.freeLand(s.x)
    if not x then return end
    n.trek, f.trek = {x = x, nat = rnd() < 0.3 and s.nat or nil}, {x = x, follow = n}
    W.tell(n.name .. " and " .. f.name .. " left " .. s.name .. " to look for a new home.")
  end
end
function W.freeLand(from)
  local best, bs
  for i = -4, 4 do
    local x = W.cx + i / 4 * (CFG.WORLD_R - 7)
    local _, d = S.near(x)
    d = d or 99
    if d > 17 then local v = -abs(x - from) + rnd() * 6 if not bs or v > bs then best, bs = x, v end end
  end
  return best
end

---------------------------------------------------------------- countries and diplomacy
function W.people(nat)                           -- population, buildings and weapons of a country
  local l, bl, arms = {}, 0, 0
  for _, s in ipairs(W.towns) do if s.nat == nat then bl = bl + #s.blds end end
  for _, n in ipairs(W.npcs) do if not n.dead and n.home and n.home.nat == nat then l[#l + 1] = n arms = arms + (n.tools.fight and n.tools.fight.p or 1) end end
  return l, arms + bl * 0.1
end
function W.elect(nat)                            -- the strongest personality leads
  local best, bv
  for _, n in ipairs(W.people(nat)) do
    local v = n.tr.lead - (n.age < 150 and 9 or 0)       -- children only lead if nobody else is left
    for _, k in pairs(n.skill) do v = v + k * 0.4 end
    if not bv or v > bv then best, bv = n, v end
  end
  nat.leader = best
  return best and best.name or "nobody"
end
function W.nationFrom(s)
  if s.nat then return end
  local used, col = {}, nil
  for _, o in ipairs(W.nations) do used[o.col] = true end
  for _, c in ipairs(COLORS) do if not used[c] then col = col or c end end
  s.nat = {id = W.id(), name = T.land(), col = col or U.pick(COLORS), war = 0, tired = 0}
  W.nations[#W.nations + 1] = s.nat
  W.tell("The country of " .. s.nat.name .. " was founded! Capital: " .. s.name .. ", leader: " .. W.elect(s.nat) .. ".")
  S.recolor(s)
end
function W.relOf(a, b)
  local k = U.pair(tostring(a.id), tostring(b.id))
  local r = W.rel[k] or {op = 0.1, st = "peace", since = W.t, cool = W.t + 60, a = a, b = b, k = {}, raz = {}}
  W.rel[k] = r
  return r
end
function W.hostile(n, o)
  local a, b = n.home and n.home.nat, o.home and o.home.nat
  if a and b and a ~= b then return W.relOf(a, b).st == "war" end
  return not (n.home and n.home == o.home) and (n.bond[o.id] or 0) < -0.7 and n.tr.kind < 0.4
end
function W.atWar(nat)
  for _, r in pairs(W.rel) do if r.st == "war" and (r.a == nat or r.b == nat) then return r, r.a == nat and r.b or r.a end end
end
function W.dissolve(x)                           -- a country disappears
  for i, c in ipairs(W.nations) do if c == x then remove(W.nations, i) break end end
  for k, q in pairs(W.rel) do if q.a == x or q.b == x then W.rel[k] = nil end end
end
function W.declare(r, a, b, why)
  r.pa, r.pb = #W.people(r.a), #W.people(r.b)
  r.st, r.since, r.k, r.raz = "war", W.t, {}, {}
  W.tell("WAR! " .. a.name .. " declared war on " .. b.name .. " (" .. why .. ").")
  for _, c in ipairs({a, b}) do for _, n in ipairs(W.people(c)) do M.remember(n, "war", a.name .. " went to war with " .. b.name, 4) end end
end
function W.endWar(r, w, conquest)
  local loser = w and (w == r.a and r.b or r.a)
  r.st, r.since, r.cool, r.op = "peace", W.t, W.t + 420, min(1, r.op + 0.25)
  for _, p in ipairs({r.a, r.b}) do              -- leaders learn from how the war ended
    p.war, p.tired = U.lerp(p.war, (p == w and 0.5 or p == loser and -0.7 or -0.2) - 0.12 * (r.k[p == r.a and r.b.id or r.a.id] or 0), 0.5), 1
  end
  if not w then return W.tell(r.a.name .. " and " .. r.b.name .. " signed a peace treaty.") end
  local home
  for _, s in ipairs(W.towns) do if s.nat == w then home = home or s end end
  for _, s in ipairs(W.towns) do
    if s.nat == loser then
      for k, v in pairs(s.stock) do local q = floor(v * 0.4) s.stock[k] = v - q if home then home.stock[k] = home.stock[k] + q K.move(s, home, k, q) end end
      if conquest then s.nat = w S.recolor(s) end
    end
  end
  if conquest then W.dissolve(loser) end
  W.tell(conquest and w.name .. " conquered " .. loser.name .. "." or "The war is over: " .. w.name .. " won, " .. loser.name .. " paid reparations.")
end
function W.diplomacy()
  for _, a in ipairs(W.nations) do
    local l = a.leader
    if not l or l.dead or l.home.nat ~= a then W.tell("The new leader of " .. a.name .. " is " .. W.elect(a) .. ".") end
    a.tired = max(0, a.tired - 0.03)
  end
  for _, s in ipairs(W.towns) do                -- distant towns want independence
    local old = s.nat
    if old and s.pop >= 3 and old.leader and old.leader.home ~= s and W.t - (s.reb or s.born) > 240 and rnd() < 0.05 then
      s.reb, s.nat = W.t, nil
      W.nationFrom(s)
      W.relOf(old, s.nat).op = -0.5
      return W.tell("REVOLT! " .. s.name .. " broke away from " .. old.name .. ".")
    end
  end
  for i = 1, #W.nations do for j = i + 1, #W.nations do
    local a, b = W.nations[i], W.nations[j]
    local r = W.relOf(a, b)
    local la, sa = W.people(a)
    local lb, sb = W.people(b)
    local pa, pb = #la, #lb
    if r.st ~= "war" and pa * pb == 0 then       -- a country without people falls apart
      local x = pa == 0 and a or b
      for _, s in ipairs(W.towns) do if s.nat == x then s.nat = nil S.recolor(s) end end
      W.dissolve(x)
      return W.tell("The country of " .. x.name .. " fell apart.")
    elseif r.st == "war" then
      local d = W.t - r.since
      local ga, gb = (r.k[a.id] or 0) * 2 + (r.raz[a.id] or 0) * 0.25, (r.k[b.id] or 0) * 2 + (r.raz[b.id] or 0) * 0.25
      if d < 130 then                            -- the bravest are called to the front
        for _, l in ipairs({la, lb}) do
          table.sort(l, function(p, q) return p.tr.brave > q.tr.brave end)
          for q = 1, math.ceil(#l * 0.4) do local n = l[q] if n.hp > 60 and n.hunger < 0.8 and n.age > 40 then n.order = {a = "fight", t = W.t + 14, k = 1.6} end end
        end
      end
      if pa * pb == 0 or pa <= (r.a == a and r.pa or r.pb) * 0.55 or pb <= (r.a == a and r.pb or r.pa) * 0.55 then return W.endWar(r, pa >= pb and a or b, true)
      elseif d > 90 and abs(ga - gb) >= 4 then W.endWar(r, ga > gb and a or b)
      elseif d > 240 then W.endWar(r) end
    else
      local mood = 0
      for _, l in ipairs({la, lb}) do for _, n in ipairs(l) do mood = mood + (n.tr.kind - n.tr.brave) / (pa + pb) end end
      r.op = U.clamp(r.op * 0.985 + mood * 0.05 + (rnd() - 0.56) * 0.14, -1, 0.8)
      if rnd() < 0.055 then
        r.op = max(-1, r.op - 0.35)
        W.tell("Tension between " .. a.name .. " and " .. b.name .. ": " .. U.pick({"border stones were moved", "a storehouse was robbed", "both want the same ore field", "the leaders insulted each other"}) .. ".")
      end
      local x, y, k = a, b, (sa - sb) / (sa + sb + 1)
      if rnd() < 0.5 then x, y, k = b, a, -k end
      local ld = x.leader
      local war = x.war + (ld and ld.tr.brave - ld.tr.kind * 0.7 or 0) * 0.5 - r.op * 0.9 + k * 0.6 - x.tired * 0.8
      if CFG.WARS and W.t > r.cool and war > 0.4 + r.op * 0.6 and pa > 1 and pb > 1 and not W.atWar(a) and not W.atWar(b) then
        W.declare(r, x, y, r.op < -0.3 and "an old grudge" or k > 0 and "hunger for conquest" or "a border dispute")
      end
    end
  end end
end
