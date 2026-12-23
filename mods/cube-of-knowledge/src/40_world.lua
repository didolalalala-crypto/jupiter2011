---------------------------------------------------------------- event log
function W.tell(s, big)
  W.event = s
  A.log("* " .. s)
  if big then
    W.chron[#W.chron + 1] = {d = W.day(), s = s}
    if #W.chron > 30 then remove(W.chron, 1) end
  end
end
function W.day() return floor(W.t / 120) + 1 end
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
local LEG = {"leg", "foot", "feet", "thigh", "shin", "calf", "knee"}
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
    local dx, dy = vx * A.step, n.fly and (vy or 0) * A.step or vy and vy > 0 and 0.06 or 0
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
      W.creator = U.clamp(W.creator - 0.02, -1, 1)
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
  if n.fly then n.still = -1 end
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
function B.weight(n, g) for _, p in ipairs(n.parts) do A.e(p, "weight", g) end end
function B.fly(n, dt)                            -- balloons and airplanes: climb, cruise, come down near the goal
  local d = VH.KIND[n.ride.kind]
  local dist = n.goal and abs(n.goal - n.x) or 0
  n.t0 = (n.t0 or 0) + dt
  local want = n.drive and n.goal and min(d.alt, dist * 0.8, 1 + n.t0 * 2.5 * max(1, W.speed)) or 0
  local gy = W.groundAt(n.x) + n.foot
  if W.speed <= 3 then
    local cur = n.y - gy
    local vy = U.clamp((want - cur) * 3, -6, 5)
    local v = n.goal and CFG.WALK * W.speed * VH.speed(n) * U.sign(n.goal - n.x) * min(1, dist) or 0
    n.climb = vy
    if n.goal then n.dir = U.sign(n.goal - n.x) end
    B.push(n, U.clamp(v, -15, 15), vy)
    n.alt = cur
    if want <= 0.05 and cur < 0.3 then n.fly, n.t0, n.climb = nil, nil, nil B.weight(n, 1) end
  else
    local a = (n.alt or 0) + U.clamp(want - (n.alt or 0), -1.2, 1.2)
    if want <= 0.05 and a < 0.3 then a = 0 n.fly, n.t0 = nil, nil B.weight(n, 1) end
    n.lift_ = a - (n.alt or 0)
    n.alt, n.climb = a, n.lift_ * 4
  end
end
function B.drive(n, dt)
  local S = W.speed
  if n.drive and not n.goal and not n.fly then n.idleT = (n.idleT or 0) + dt if n.idleT > 0.6 then n.drive, n.idleT = nil, nil end else n.idleT = nil end
  if n.swung and not n.goal then n.swung = nil B.swing(n, false) end
  if not n.fly and not n.drive then B.standUp(n, dt) end
  if n.fly and n.ride then B.fly(n, dt)
  elseif n.goal and n.hp > 0 then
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
  if abs(n.x - n.bx) > 1e-6 or n.lift_ and abs(n.lift_) > 1e-4 then             -- fast-forward: move the body to where the mind is
    local dy = W.groundAt(n.x) - W.groundAt(n.bx) + (n.lift_ or 0)
    n.lift_ = nil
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
    if n.drive and not n.fly then n.drive = nil end
    return true
  end
  n.goal = x
  local r = n.ride
  if r and not n.drive and abs(dx) > 6 and abs(r.x - n.x) < 7 then     -- far away: take the vehicle
    n.drive, r.x = true, n.x
    if VH.KIND[r.kind].alt and abs(dx) > 9 and W.fancy then n.fly, n.t0, n.alt = true, 0, 0 B.weight(n, 0) end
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
  if n.holding and n.holding.ent then n.toolEnt = nil end      -- an item from the scene is only put aside
  B.release(n)
  n.holding = tool
  local kind = tool.kind
  if tool.ent then n.toolEnt, n.toolOwn = tool.ent, true return end
  if W.fancy and not A.tpl[kind] and not (CFG.GAME_TOOLS and IT[kind] and not tool.own) then n.toolParts, n.toolKey = TL.make(n, tool), nil return end
  local m = tool.m
  local tone = m and U.shade(K.color(m.hk, m.hv), 0.2) or {0.7, 0.7, 0.75}
  local function got(e, own)
    if not e then return end
    if n.dead or n.holding ~= tool then if own then A.destroy(e) else P.give(e) end return end
    A.e(e, "collide", false) A.e(e, "freeze", true)
    A.color(e, own and U.shade(tone, 0.5) or tone)
    if own and W.fancy then                      -- a handy size
      A.e(e, "scale", 1, 1)
      local w, h = A.size(e)
      if w and max(w, h) > 0.05 then local f = U.clamp(1.15 / max(w, h), 0.2, 2) A.e(e, "scale", f, f) end
    end
    n.toolEnt, n.toolOwn = e, own
  end
  local function block()
    if not A.has("scale") then return end          -- a full-size block in the hand looks silly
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
    if nd.loose then
      if nd.amt <= 0 or not A.valid(nd.ent) then remove(W.nodes, i)
      else nd.x = (A.pos(nd.ent)) or nd.x end
    else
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

---------------------------------------------------------------- towns
-- what each building does. The looks are in the architecture part; "rows" is only used when the game
-- can't resize blocks: w wood r roof d door s stone/brick g window m metal f crop F flag k cube
local PLAN = {
  hut      = {rows = {" r ", "www", "wdw"}, house = 4},
  house    = {rows = {" rr ", "rrrr", "sgsg", "sdss"}, house = 6, need = "brick"},
  farm     = {rows = {"ffff"}, need = "seed", food = 0.16},
  workshop = {rows = {"rrr", "sgs", "sds"}, need = "forge"},
  wall     = {rows = {"s", "s", "s"}, need = "hammer", def = 0.12},
  tower    = {rows = {"sFs", "sgs", " s ", " s "}, need = "brick", def = 0.25},
  townhall = {rows = {"  F  ", " rrr ", "rgsgr", "ssdss"}, need = "hammer"},
  castle   = {rows = {"s F s", "sssss", "sgsgs", "ssdss"}, need = "arch", def = 0.45, house = 5},
  factory  = {rows = {"m  m", "mmmm", "mgdm"}, need = "engine"},
  monument = {rows = {"k", "s", "s"}},
  campfire = {need = "fire"}, well = {}, market = {}, statue = {need = "metal"},
  windmill = {need = "gear", food = 0.24}, school = {need = "arch"},
  skyscraper = {need = "skyscraper", house = 4}, arch = {need = "arch"}, aqueduct = {need = "aqueduct", food = 0.12}, landmark = {need = "arch"},
  library = {need = "printing"}, hospital = {need = "medicine"}, greenhouse = {need = "greenhouse", food = 0.22}, powerplant = {need = "power"},
  observatory = {need = "lens"}, launchpad = {need = "rocket"}, machine = {},
}
local LETTER = {w = "plank", r = "roof", d = "door", s = "wallS", g = "glass", m = "metal", f = "crop", F = "flag", k = "gem"}
local COLORS = {{0.85,0.22,0.2},{0.2,0.45,0.9},{0.95,0.7,0.15},{0.25,0.7,0.35},{0.65,0.3,0.8},{0.95,0.5,0.2},{0.2,0.75,0.75}}
local UPGRADE = {skyscraper = true, school = true, library = true, hut = true, house = true, workshop = true, wall = true, tower = true, townhall = true, castle = true}

function W.colorOf(s) return s.nat and s.nat.col or s.col end
-- the color of a part: its material, shaded, with a touch of the country's color
function S.paint(s, sl)
  local role = D.ROLE[sl.role]
  if W.night and s.pop > 0 and (sl.lamp or (sl.glow and sl.lit)) then return {1, 0.85, 0.42} end
  local c = sl.fix or role.fix
  if not c then
    if sl.role == "crop" then c = (K.food[sl.food] or K.food.wheat).crop else c = K.color(sl.k, sl.v) end
    c = U.mul(c, (role.tone or 1) * (sl.tone or 1))
  elseif sl.lamp then c = {0.75, 0.72, 0.55} end
  if sl.dye then c = U.mix(c, sl.dye, 0.55) end                      -- painted walls
  local tint = sl.tint or role.tint
  if tint and tint > 0 then c = U.mix(c, W.colorOf(s), tint) end
  if sl.back and sl.role ~= "flag" then c = U.mix(c, {0.70, 0.78, 0.86}, 0.13 * sl.back) end         -- the back row looks a little farther away
  return c
end
function S.blueprint(bp, look)                  -- groups of parts, width, number of parts, chimneys
  if W.fancy then return D.parts(bp, look) end
  local rows, groups = PLAN[bp].rows, {}
  for r = #rows, 1, -1 do
    for c = 1, #rows[r] do
      local ch = rows[r]:sub(c, c)
      if ch ~= " " then
        groups[#groups + 1] = {{x = (c - 0.5) * W.bs, y = (#rows - r + 0.5) * W.bh, w = W.bs, h = W.bh, role = LETTER[ch], cost = true}}
      end
    end
  end
  return groups, #rows[1] * W.bs, #groups
end
function S.slot(s, b, part, kind, v)            -- puts a part of the design at its place in the world
  local sl = {x = b.x + part.x, y = b.g + part.y, k = kind, v = v, food = K.local_(s, "food"), lit = (part.x * 7.31 + part.y * 4.37 + part.x * part.y * 1.7) % 1 < 0.62}
  for _, f in ipairs({"w", "h", "rot", "z", "role", "tone", "tint", "fix", "glow", "lamp", "anim", "phase", "rad", "side", "turn", "cost", "wall"}) do sl[f] = part[f] end
  sl.a = part.alpha
  if part.y1 then sl.y0, sl.y1 = sl.y, b.g + part.y1 end
  if part.wall and b.look and b.look.paint then sl.dye = b.look.paint end
  if b.back then sl.back, sl.z = b.back, (sl.z or 0) - 40 * b.back end
  if part.px then sl.px, sl.py = b.x + part.px, b.g + part.py end
  sl.item = D.item(part, kind)
  sl.paint = function(a) return S.paint(s, a) end
  sl.c = S.paint(s, sl)
  return sl
end
function S.wire(b)                              -- remembers which parts move
  b.live = {}
  for _, sl in ipairs(b.blocks) do if sl.anim then b.live[#b.live + 1] = sl end end
end
function S.found(n, x, nat)
  local s = {id = W.id(), name = T.town(), x = x, l = x - 1.5, r = x + 1.5, pop = 0, know = {}, tried = {}, blds = {}, ruins = {},
    stock = {wood = 0, stone = 0, ore = 0, fiber = 0, food = 3, brick = 0, metal = 0}, mix = {}, design = {}, born = W.t,
    col = COLORS[W.uid % #COLORS + 1], nat = nat, level = 1}
  W.towns[#W.towns + 1] = s
  S.join(n, s)
  W.tell(n.name .. " founded " .. s.name .. " in " .. K.land(x).name .. ".", true)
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
    if f == "house" and b.look then                             -- every floor has beds
      if b.bp == "house" then v = v + (b.look.floors - 2) * 2 elseif b.bp == "skyscraper" then v = v + b.look.floors end
    end
  end
  return v
end
function S.ruin(s, b)                          -- free land; neighboring plots grow together
  local x, w = b.x, b.w
  for i = #s.ruins, 1, -1 do
    local r = s.ruins[i]
    if (r.back or false) == (b.back or false) and x <= r.x + r.w + 1.0 and r.x <= x + w + 1.0 then
      local x2 = max(x + w, r.x + r.w)
      x = min(x, r.x)
      w = x2 - x
      remove(s.ruins, i)
    end
  end
  s.ruins[#s.ruins + 1] = {x = x, w = w, back = b.back}
end
function S.backRow(bp) return W.fancy and A.has("order") and (bp == "skyscraper" and 2 or D.BACK[bp] and 1) or nil end    -- needs layers to look right
function S.plot(s, w, back)                    -- find an empty plot
  local br, bi
  for i, r in ipairs(s.ruins) do if (r.back or nil) == back and r.w >= w - 0.01 and (not br or r.w < br.w) then br, bi = r, i end end
  if br then
    remove(s.ruins, bi)
    if br.w > w + 1.2 then s.ruins[#s.ruins + 1] = {x = br.x + w + 0.5, w = br.w - w - 0.5, back = back} end
    return br.x
  end
  if back then return S.backPlot(s, w, back) end
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R or b > W.cx + CFG.WORLD_R then return false end
    for _, o in ipairs(W.towns) do if o ~= s and a < o.r + 1 and b > o.l - 1 then return false end end
    return true
  end
  local gap = W.fancy and 0.6 or 0.8
  local L1, R1 = s.l - gap - w, s.r + gap
  local left = (s.x - s.l) <= (s.r - s.x)
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then s.l = L1 return L1 end
    if not left and free(R1, R1 + w) then s.r = R1 + w return R1 end
    left = not left
  end
end
function S.backPlot(s, w, row)                 -- row 1: behind the houses, row 2: the skyline
  s.ext = s.ext or {}
  local e = s.ext[row] or {s.x, s.x}
  s.ext[row] = e
  local function free(a, b)
    if a < W.cx - CFG.WORLD_R - 3 or b > W.cx + CFG.WORLD_R + 3 then return false end
    for _, o in ipairs(W.towns) do
      local q = o.ext and o.ext[row] or {o.x - 2, o.x + 2}
      if o ~= s and a < q[2] + 1 and b > q[1] - 1 then return false end
    end
    return true
  end
  local L1, R1 = e[1] - 0.7 - w, e[2] + 0.7
  local left = (s.x - e[1]) <= (e[2] - s.x)
  for _ = 1, 2 do
    if left and free(L1, L1 + w) then e[1] = L1 return L1 end
    if not left and free(R1, R1 + w) then e[2] = R1 + w return R1 end
    left = not left
  end
end
function S.parts(s) local c = 0 for _, b in ipairs(s.blds) do c = c + #b.blocks end return c end
function S.dated(s)                            -- the building that would gain most from a renovation
  local t, best, bg = D.tier(s), nil, 0
  for _, b in ipairs(s.blds) do
    if b.look and UPGRADE[b.bp] and W.t - (b.born or 0) > 90 then
      local g = t - b.look.tier
      if b.bp == "house" and t >= 3 and b.look.floors < min(5, t) then g = g + 0.8 end
      if b.bp == "skyscraper" then g = b.look.floors < S.limit(s) and 3.4 or 0 end
      if s.style and (b.look.sv or 1) < s.style.v then g = g + 0.35 end      -- the new style is in fashion
      if g > bg then best, bg = b, g end
    end
  end
  return best, bg
end
function S.limit(s)                            -- how high can they build?
  return 8 + (s.know.elevator and 5 or 0) + (s.know.light and 3 or 0) + (s.know.computer and 4 or 0) + (s.know.robot and 4 or 0)
end
function S.plan(s)                             -- decide the next project
  if s.project then return end
  local war = s.nat and W.atWar(s.nat)
  local want = {}
  local function add(bp, v)
    local d = PLAN[bp]
    if (d.rows or W.fancy) and (not d.need or s.know[d.need]) then want[#want + 1] = {bp, v + rnd() * 0.3} end
  end
  local beds, food = S.sum(s, "house"), s.stock.food / (2 + s.pop * 2)
  add("hut", (s.pop + 1 - beds) * 0.5 - S.has(s, "house") * 0.2)
  add("house", (s.pop + 2 - beds) * 0.45 + 0.35)
  add("farm", 1.1 - food - S.has(s, "farm") * 0.3)
  add("windmill", 1.0 - food * 0.6 - S.has(s, "windmill") * 0.6)
  if S.has(s, "workshop") == 0 then add("workshop", 0.9) end
  if S.has(s, "campfire") == 0 and #s.blds >= 2 then add("campfire", 0.45) end
  if S.has(s, "well") == 0 and #s.blds >= 3 then add("well", 0.4) end
  if S.has(s, "monument") == 0 and #s.blds >= 2 then add("monument", 0.55) end
  if S.has(s, "townhall") == 0 and #s.blds >= 3 then add("townhall", 1.3) end
  if S.has(s, "market") == 0 and s.nat then add("market", 0.6) end
  if S.has(s, "school") == 0 then add("school", 0.75) end
  if S.has(s, "statue") == 0 and s.nat then add("statue", 0.4) end
  if S.has(s, "castle") == 0 and s.nat then add("castle", 0.7 + (war and 0.4 or 0)) end
  if S.has(s, "factory") == 0 then add("factory", 0.8) end
  add("tower", (war and 0.9 or 0.3) - S.has(s, "tower") * 0.35)
  add("wall", (war and 0.7 or 0.1) - S.has(s, "wall") * 0.25)
  if s.nat then
    if S.has(s, "landmark") == 0 then add("landmark", 0.8) end
    if S.has(s, "arch") == 0 then add("arch", 0.4) end
    if S.has(s, "launchpad") == 0 then add("launchpad", 1.2) end
  end
  if S.has(s, "skyscraper") < 1 + floor(#s.blds / 6) then add("skyscraper", 1.7 - S.has(s, "skyscraper") * 0.5) end
  if S.has(s, "aqueduct") == 0 then add("aqueduct", 0.55) end
  if S.has(s, "library") == 0 then add("library", 0.7) end
  if S.has(s, "hospital") == 0 then add("hospital", 0.7) end
  if S.has(s, "powerplant") == 0 then add("powerplant", 1.0) end
  if S.has(s, "observatory") == 0 then add("observatory", 0.6) end
  add("greenhouse", 0.75 - food * 0.4 - S.has(s, "greenhouse") * 0.5)
  if s.plan_ and S.has(s, "machine") < 3 then add("machine", 1.1) end
  local old, gain = S.dated(s)
  if old then want[#want + 1] = {old.bp, 0.4 + 0.2 * gain, old} end
  table.sort(want, function(a, b) return a[2] > b[2] end)
  local share = (P.cap() - (W.fancy and min(330, P.cap() * 0.3) or 30)) / max(3, #W.towns) + 6     -- every town gets its share
  local mine = S.parts(s)
  share = max(share, mine + (P.cap() - (P.used()) - 200) * 0.4)            -- unused parts are for everyone
  for i = 1, #want do
    if want[i][2] <= 0.15 then break end
    local bp, b = want[i][1], want[i][3]
    local look = W.fancy and D.look(s, bp) or nil
    if look and bp == "skyscraper" and not b then look.floors = max(6, floor(S.limit(s) * 0.8)) end
    if b then
      look.seed, look.floors = b.look.seed, b.look.floors
      if bp == "house" and look.tier >= 3 then look.floors = min(5, look.tier, look.floors + 1) end
      if bp == "skyscraper" then look.floors = min(S.limit(s), look.floors + 4) end
    end
    if look and mine > share * 0.5 then look.detail = min(look.detail, mine > share * 0.75 and 1 or 2) end   -- a full town builds simpler
    local todo, w, count, smoke = S.blueprint(bp, look)
    local spare = (bp ~= "townhall" and S.has(s, "townhall") == 0) and (W.fancy and 25 or 17) or 0   -- keep room for the town hall
    local more = count - (b and #b.blocks or 0)
    if look and look.detail > 1 and mine + more + spare > share then
      look.detail = 1
      todo, w, count, smoke = S.blueprint(bp, look)
      more = count - (b and #b.blocks or 0)
    end
    if P.used() + more + spare <= P.cap() and mine + more + spare <= share then
      local back = b and b.back or S.backRow(bp)
      local x = b and b.x or S.plot(s, w, back)
      if not x and want[i][2] > 0.5 and not back then s.cramped = w end
      if x then
        s.project = {back = back, name = b and b.name or nil, bp = bp, x = x, w = w, todo = todo, i = 1, blocks = {}, look = look, smoke = smoke, old = b, used = {}, pref = {}}
        if b then W.tell(s.name .. " is renovating its " .. BUILD[bp] .. ".") end
        S.ready(s)
        return
      end
    end
  end
  S.renew(s)
end
function S.renew(s)                            -- no room left: take down an old hut and get its materials back
  if W.t - (s.renewed or s.born) < 120 or #s.blds < 4 then return end
  local huts, homes = S.has(s, "hut"), S.has(s, "house") + S.has(s, "skyscraper")
  local tight = s.cramped and #s.blds >= 7
  for i, b in ipairs(s.blds) do
    if b.bp == "hut" and s.know.brick and (huts > 1 or homes > 0) or tight and (b.bp == "campfire" or b.bp == "wall" and not (s.nat and W.atWar(s.nat))
       or b.bp == "well" and S.has(s, "aqueduct") > 0 or b.bp == "farm" and s.stock.food > 40) then
      s.cramped = nil
      s.renewed = W.t
      for _, sl in ipairs(b.blocks) do P.drop(sl) end
      s.stock.wood = s.stock.wood + 3
      K.add(s, "wood", K.local_(s, "wood"), 3)
      remove(s.blds, i)
      S.ruin(s, b)
      W.tell("An old " .. BUILD[b.bp] .. " in " .. s.name .. " was taken down to make room for a new building.")
      return
    end
  end
end
function S.ready(s)                            -- is there material for the next part
  local p = s.project
  if not p then s.ready = false return end
  local g = p.todo[p.i]
  s.ready, p.mat = false, nil
  if not g then return end
  local role = g.pay or g[1].role
  local mats, u = D.ROLE[role].mats, p.used[role]
  if u and s.stock[u] >= 1 then s.ready = u return u end      -- stay with one material as long as it lasts
  for _, m in ipairs(mats) do if s.stock[m] >= 1 then s.ready = m return m end end
  p.mat = mats[#mats]
  if p.mat == "metal" then p.mat = "ore" end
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
  p.used[g.pay or g[1].role] = m
  for i, part in ipairs(g) do
    local kind, var = m, v
    if i > 1 or g.pay then
      kind = p.used[part.role]
      if not kind then
        local mats = D.ROLE[part.role].mats
        for _, q in ipairs(mats) do if not kind and (s.stock[q] >= 1 or p.pref[q]) then kind = q end end
        kind = kind or mats[#mats]
      end
      var = p.pref[kind] or K.local_(s, kind)
    end
    local sl = S.slot(s, p, part, kind, var)
    p.blocks[#p.blocks + 1] = sl
    local o = p.old and remove(p.old.blocks, 1)          -- renovation: reshape an old part
    if o and o.e and not o.natural and P.kind(sl.item) == (P.kindOf[o.e] or "plain") then
      sl.e, o.e, o.gone = o.e, nil, true
      P.fit(sl)
    else
      if o then P.drop(o) end
      P.put(sl)
    end
    if i == 1 and n then FX.chips(sl.x, sl.y, sl.c, 0) end
  end
  if p.i > #p.todo then
    local b = p.old or {bp = p.bp, x = p.x, w = p.w, back = p.back}
    if p.old then for _, o in ipairs(b.blocks) do P.drop(o) end else s.blds[#s.blds + 1] = b end
    b.blocks, b.g, b.look, b.smoke, b.born = p.blocks, p.g, p.look, p.smoke, W.t
    S.props(s, b)
    S.wire(b)
    s.project, s.ready = nil, false
    if p.bp == "machine" then s.plan_ = nil end
    if p.bp == "landmark" then b.name = D.LMNAME[p.look.wood] or "landmark" end
    if p.bp == "skyscraper" then
      b.name = b.name or T.tower()
      M.remember(n, "tower", "we built the " .. b.name .. " in " .. s.name, 4)
      if not p.old then W.tell("SKYSCRAPER! " .. s.name .. " opened the " .. b.name .. " with " .. p.look.floors .. " floors (architect: " .. n.name .. ").", true)
      else W.tell("The " .. b.name .. " in " .. s.name .. " grew to " .. p.look.floors .. " floors.") end
      if p.look.floors > (W.tallest and W.tallest.f or 0) then
        if W.tallest and W.tallest.name ~= b.name then W.tell("The " .. b.name .. " in " .. s.name .. " is now the tallest building in the world: " .. p.look.floors .. " floors!", true) end
        W.tallest = {f = p.look.floors, name = b.name, town = s.name}
      end
    elseif p.old then W.tell("The " .. BUILD[p.bp] .. " in " .. s.name .. " shines again" .. (p.look and p.look.floors > 2 and p.bp == "house" and (", now with " .. p.look.floors .. " floors") or "") .. ".")
    elseif p.bp == "landmark" then W.tell(s.name .. " finished its landmark: the " .. b.name .. "!", true)
    else W.tell("New building in " .. s.name .. ": " .. S.describe(p) .. " (builder: " .. n.name .. ").") end
    if p.bp == "townhall" then W.nationFrom(s) end
    S.level(s)
    return true, p.bp
  end
  S.ready(s)
  return true
end
local PROPS = {hut = {"barrel", "box", "chair"}, house = {"flower", "chair", "barrel"}, workshop = {"anvil", "barrel"}, market = {"box", "barrel", "table"},
  townhall = {"flower", "lamp"}, farm = {"barrel"}, school = {"table", "chair"}, library = {"chair", "lamp"}, hospital = {"bed"}, factory = {"barrel", "box"},
  castle = {"barrel"}, well = {"barrel"}, campfire = {"chair", "box"}, skyscraper = {"lamp", "flower"}, windmill = {"barrel"}}
function S.props(s, b)                          -- real objects from the game stand around the buildings
  local l = PROPS[b.bp]
  if not (l and CFG.PROPS and W.fancy) or P.used() > P.cap() - 30 then return end
  local d = U.dice((b.look and b.look.seed or 1) + 7)
  local c = 0
  for i, k in ipairs(l) do
    if IT.has(k) and c < 2 and d() < 0.75 then
      c = c + 1
      local x = b.x + (c == 1 and b.w * d(0.02, 0.2) or b.w * d(0.8, 0.98))
      local sl = {x = x, y = b.g, base = b.g, natural = k == "lamp" and 2.6 or 1.2, item = k, role = "prop", c = {1, 1, 1}, k = "prop", v = k, z = (b.back and -40 * b.back or 0) + 6, a = 1}
      b.blocks[#b.blocks + 1] = sl
      P.put(sl)
    end
  end
end
function S.describe(p)                         -- "house of granite bricks and oak wood"
  local a, seen = {}, {}
  for _, k in ipairs({"brick", "stone", "metal", "wood", "fiber"}) do
    if p.pref[k] and #a < 2 then a[#a + 1] = K.name(k, p.pref[k]) end
  end
  return BUILD[p.bp] .. (#a > 0 and " of " .. concat(a, " and ") or "")
end
function S.stop(s)                             -- a renovation is interrupted: keep both halves
  local p = s.project
  if not (p and p.old) then return end
  for _, sl in ipairs(p.old.blocks) do p.blocks[#p.blocks + 1] = sl end
  p.old.blocks = p.blocks
  S.wire(p.old)
  s.project, s.ready = nil, false
end
function S.level(s)
  local v = #s.blds
  local lv = v >= 10 and 4 or v >= 6 and 3 or v >= 3 and 2 or 1
  if lv > s.level then
    W.tell(s.name .. " is now a " .. ({"camp", "village", "town", "city"})[lv] .. "!", true)
  end
  s.level = lv
end
function S.raze(s, dir)                        -- an enemy breaks a part, its trimmings fall with it
  local b = s.blds[#s.blds]
  if not b then return false end
  if s.project and s.project.old == b then S.stop(s) end
  local c = 0
  for i = #b.blocks, 1, -1 do
    local sl = remove(b.blocks)
    sl.gone = true
    if sl.e then
      if c < 3 then P.crumble(sl.e, dir) else P.give(sl.e) end
      c = c + 1
    end
    if sl.cost then break end
  end
  S.wire(b)
  b.smoke = nil
  if #b.blocks == 0 then
    remove(s.blds)
    S.ruin(s, b)
    W.tell("A building was destroyed in " .. s.name .. ": " .. BUILD[b.bp] .. ".")
    S.level(s)
  end
  return true
end
function S.dye(s, only)                        -- repaint: new country, or only the lights
  local function dye(l)
    for _, sl in ipairs(l) do
      if sl.paint and ((only and (sl.glow or sl.lamp)) or (not only and (sl.tint or D.ROLE[sl.role].tint))) then
        sl.c = S.paint(s, sl)
        if sl.e then P.color(sl.e, sl.c, sl.a) end
      end
    end
  end
  for _, b in ipairs(s.blds) do dye(b.blocks) end
  if s.project then dye(s.project.blocks) end
end
function S.recolor(s)
  S.dye(s)
  for _, n in ipairs(W.npcs) do if n.home == s and n.ride and n.ride.parts then for _, p in ipairs(n.ride.parts) do P.drop(p) end n.ride.parts = nil end end
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then B.tint(n, U.shade(W.colorOf(s), 0.55)) end end
end
---- things that move: flames, mills, gears, flags, crops, smoke, lights at night
function S.anim(dt)
  if not W.fancy then return end
  local night = CFG.NIGHT and W.speed <= 10 and W.t % 120 > 72
  if night ~= (W.night or false) then
    W.night = night
    for _, s in ipairs(W.towns) do S.dye(s, true) end
  end
  W.frame = (W.frame or 0) + 1
  if W.frame % 2 == 0 then return end
  dt = dt * 2
  local t = A.now
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do
    if b.fly then
      b.fly = b.fly + dt * U.clamp(W.speed, 0.5, 3)
      if b.fly < 7 and W.frame % 3 == 0 then
        FX.add(b.x + 1.75 + (rnd() - 0.5) * 0.6, b.g + 0.6 + 1.1 * b.fly * b.fly, 0.45, 0.45, rnd() < 0.5 and {1, 0.7, 0.25} or {0.85, 0.85, 0.87}, (rnd() - 0.5) * 2, -1.5, 1.4, {a = 0.8, grow = 0.9, turn = 90, z = 15})
      end
      if b.fly > 24 then b.fly, b.landed = nil, 2 end
    elseif b.landed then b.landed = b.landed > 0 and b.landed - 1 or nil end
    for _, sl in ipairs(b.live or {}) do
      local e = sl.e
      if e then
        local k, ph = sl.anim, sl.phase or 0
        if k == "flame" then
          local f = s.pop > 0 and 0.75 + 0.35 * sin(t * 9 + ph * 2.1) or 0.15
          P.size(e, sl.w * (0.85 + 0.2 * sin(t * 7 + ph)), sl.h * f)
          A.setPos(e, sl.x, sl.y - sl.h * (1 - f) / 2)
          A.color(e, {1, 0.45 + 0.35 * abs(sin(t * 6 + ph)), 0.12}, 0.92)
        elseif k == "spin" then A.e(e, "rot", (ph + t * (s.pop > 0 and sl.turn or 0)) % 360)
        elseif k == "bob" then A.setPos(e, sl.x, sl.y + 0.12 * sin(t * 1.6)) A.e(e, "rot", (t * sl.turn) % 360)
        elseif k == "wave" then A.e(e, "rot", 5 * sin(t * 2.4 + sl.x))
        elseif k == "blade" then
          local a = (ph + t * 38) % 360
          local r = a / 57.29578
          local ca, sa, o = math.cos(r), sin(r), sl.side or 0
          A.setPos(e, sl.px + ca * sl.rad - sa * o, sl.py + sa * sl.rad + ca * o)
          A.e(e, "rot", a - 90)
        elseif k == "wave2" then A.setPos(e, sl.x + 0.06 * sin(t * 2), sl.y + 0.02 * sin(t * 3.1))
        elseif k == "blink" then
          local on = (t * 1.3 + sl.x) % 1 < 0.5
          if on ~= sl.on then sl.on = on A.color(e, on and (W.night and {1, 0.45, 0.3} or sl.c) or U.mul(sl.c, 0.45), sl.a) end
        elseif k == "lift" then A.setPos(e, sl.x, sl.y0 + (sl.y1 - sl.y0) * (0.5 - 0.5 * math.cos(t * 0.5 + sl.x)))
        elseif k == "rocket" then
          local f = b.fly
          if f then
            local up = min(80, 1.1 * f * f)
            A.setPos(e, sl.x, sl.y + up)
            if up >= 70 and not sl.hid then sl.hid = true A.color(e, sl.c, 0) end
          elseif sl.hid or b.landed then sl.hid = nil A.setPos(e, sl.x, sl.y) A.color(e, sl.c, sl.a) end
        elseif k == "crop" and W.frame % 21 == 0 then
          local g = 0.25 + 0.75 * ((W.t / 90 + ph) % 1)
          P.size(e, sl.w * (0.7 + 0.5 * g), sl.h * g)
          A.setPos(e, sl.x, sl.y - sl.h * (1 - g) / 2)
          A.color(e, U.mix({0.36, 0.58, 0.24}, sl.c, max(0, g * 1.6 - 0.6)))
        end
      end
    end
  end end
  W.puff = (W.puff or 0) + dt
  if W.puff > 0.45 and #W.towns > 0 then
    W.puff = 0
    local s = U.pick(W.towns)
    local b = #s.blds > 0 and U.pick(s.blds)
    if b and b.smoke and #b.smoke > 0 and s.pop > 0 then local q = U.pick(b.smoke) FX.smoke(b.x + q[1], b.g + q[2]) end
  end
end
function S.modern(s, ps)                       -- radio, robots and rockets
  if s.know.radio and s.nat and rnd() < 0.25 then
    for _, o in ipairs(W.towns) do
      if o ~= s and o.nat == s.nat then for t in pairs(s.know) do if not o.know[t] then o.know[t] = true break end end end
    end
  end
  if s.know.robot and W.fancy and s.stock.metal >= 3 and RB.of(s) < 2 and #RB.list < 6 and #ps >= 2 then RB.build(s) end
  for _, b in ipairs(s.blds) do
    if b.bp == "launchpad" and #ps > 0 and W.t - (b.lt or b.born) > (b.lt and 260 or 40) and not b.fly then
      b.lt, b.fly = W.t, 0
      local n = U.pick(ps)
      W.launches = (W.launches or 0) + 1
      W.tell("LIFTOFF! A rocket with " .. n.name .. " on board leaves " .. s.name .. ".", W.launches <= 2)
      M.remember(n, "space", "I flew into space", 6)
      if W.launches == 1 then
        W.tell(n.name .. " from space: \"I can see all our towns at once. From up here there are no borders.\"", true)
        for _, r in pairs(W.rel) do r.op = min(0.8, r.op + 0.25) end
      end
    end
  end
end
function S.tick(s, dt)
  s.stock.food = min(60, s.stock.food + S.sum(s, "food") * (S.has(s, "well") > 0 and 1.25 or 1) * GD.boost(s, "food") * dt)
  if S.has(s, "factory") > 0 and s.stock.ore >= 1 then
    s.fac = (s.fac or 0) + dt
    if s.fac > 12 then s.fac = 0 s.stock.ore = s.stock.ore - 1 s.stock.metal = s.stock.metal + 2 K.add(s, "metal", K.use(s, "ore", 1), 2) end
  end
  s.clock = (s.clock or 0) + dt
  if s.clock < 4 then return end
  s.clock = 0
  S.plan(s) S.ready(s)
  local ps, all = {}, 0
  for _, n in ipairs(W.npcs) do
    if not n.dead then all = all + 1 if n.home == s then ps[#ps + 1] = n end end
  end
  s.pop = #ps
  S.modern(s, ps)
  if S.has(s, "school") > 0 then                -- everyone learns what the town knows
    for _, n in ipairs(ps) do
      for t in pairs(s.know) do if not n.know[t] then M.learnTech(n, t, "school") break end end
    end
  end
  if not s.nat and #ps >= 3 and #s.blds >= 4 and W.t - s.born > 240 then W.nationFrom(s) end
  -- someone left alone moves to the next town
  if #ps == 1 and W.t - s.born > 150 and not ps[1].trek then
    local best, bd
    for _, o in ipairs(W.towns) do
      local d = abs(o.x - s.x)
      if o ~= s and o.pop >= 1 and o.pop < 8 and not (s.nat and o.nat and s.nat ~= o.nat and W.relOf(s.nat, o.nat).st == "war") and (not bd or d < bd) then best, bd = o, d end
    end
    if best then
      S.join(ps[1], best)
      W.tell(ps[1].name .. " was left alone and moved to " .. best.name .. ".")
      return
    end
  end
  -- birth
  if #ps >= 2 and all + (W.births or 0) < CFG.MAX_NPCS and s.stock.food >= 6 and S.sum(s, "house") > #ps
     and W.t - (s.birth or s.born) > 110 then
    s.birth = W.t
    s.stock.food = s.stock.food - 5
    local a, b = U.pick(ps), U.pick(ps)
    W.births = (W.births or 0) + 1
    A.spawn("human", s.x, W.groundAt(s.x) + 1.6, function(l)
      W.births = W.births - 1
      if not l then return end
      local c = W.awaken(A.adopt(l).top, a, b)
      if c then S.join(c, s) W.tell("A child was born in " .. s.name .. ": " .. c.name .. " (family of " .. a.name .. ").") end
    end, nil, B.copy(a))
  end
  -- a crowded town resettles an abandoned one
  if #ps >= 5 and W.t - (s.resettle or s.born) > 60 then
    local best, bd
    for _, o in ipairs(W.towns) do
      local d = abs(o.x - s.x)
      if o ~= s and o.pop <= 0 and W.t - (o.claim or -999) > 120 and (not bd or d < bd) then best, bd = o, d end
    end
    if best then
      s.resettle, best.claim = W.t, W.t
      table.sort(ps, function(a, b) return a.tr.lead > b.tr.lead end)
      local g = {ps[1], ps[2], #ps >= 7 and ps[3] or nil}
      if s.nat and s.nat.leader == ps[1] then g[1] = ps[4] end
      for _, n in ipairs(g) do n.trek = {x = best.x} end
      W.tell(g[1].name .. " and friends are going to resettle abandoned " .. best.name .. ".")
      return
    end
  end
  -- migration: someone ambitious leaves to found a new town
  if #ps >= 5 and W.t - (s.colony or s.born) > 150 and #W.towns < 5 then
    s.colony = W.t
    table.sort(ps, function(a, b) return a.tr.lead + a.tr.curious > b.tr.lead + b.tr.curious end)
    local x = W.freeLand(s.x)
    if x then
      local n, f = ps[1], ps[#ps]
      local loyal = s.nat and s.nat.leader and (n.bond[s.nat.leader.id] or 0) + rnd() > 0.7
      n.trek = {x = x, nat = loyal and s.nat or nil}
      f.trek = {x = x, follow = n}
      W.tell(n.name .. " and " .. f.name .. " left " .. s.name .. " to look for a new home.", true)
    end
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
function W.nationFrom(s)
  if s.nat then return end
  local lead
  for _, n in ipairs(W.npcs) do if n.home == s and not n.dead and (not lead or W.clout(n) > W.clout(lead)) then lead = n end end
  local used, col = {}, nil
  for _, o in ipairs(W.nations) do used[o.col] = true end
  for _, c in ipairs(COLORS) do if not used[c] then col = c break end end
  s.nat = {id = W.id(), name = T.land(), col = col or U.pick(COLORS), leader = lead, pol = {war = 0, trade = 0.15}, born = W.t, tired = 0}
  W.nations[#W.nations + 1] = s.nat
  W.tell("The country of " .. s.nat.name .. " was founded! Capital: " .. s.name .. ", leader: " .. (lead and lead.name or "none") .. ".", true)
  S.recolor(s)
end
function W.clout(n)
  local v = n.tr.lead - (n.age < 150 and 9 or 0)       -- children only lead if nobody else is left
  for _, k in pairs(n.skill) do v = v + k * 0.4 end
  return v
end
function W.relOf(a, b)
  local k = U.pair(tostring(a.id), tostring(b.id))
  local r = W.rel[k]
  if not r then r = {op = 0.1, st = "peace", since = W.t, cool = W.t + 60, a = a, b = b, k = {}}; W.rel[k] = r end
  return r
end
function W.hostile(n, o)
  local a, b = n.home and n.home.nat, o.home and o.home.nat
  if a and b and a ~= b then return W.relOf(a, b).st == "war" end
  if n.home and n.home == o.home then return false end
  return (n.bond[o.id] or 0) < -0.7 and n.tr.kind < 0.4
end
function W.atWar(nat)
  for _, r in pairs(W.rel) do if r.st == "war" and (r.a == nat or r.b == nat) then return r, r.a == nat and r.b or r.a end end
end
local function census(nat)
  local pop, bl, arms = 0, 0, 0
  for _, s in ipairs(W.towns) do if s.nat == nat then bl = bl + #s.blds end end
  for _, n in ipairs(W.npcs) do
    if not n.dead and n.home and n.home.nat == nat then pop = pop + 1 arms = arms + (n.tools.fight and n.tools.fight.p or 1) end
  end
  return pop, bl, arms
end
local function lead(nat) return nat.leader and nat.leader.name or "the council" end
function W.declare(r, a, b, why)
  r.pa, r.pb = census(r.a), census(r.b)
  r.st, r.since, r.k, r.raz = "war", W.t, {[a.id] = 0, [b.id] = 0}, {[a.id] = 0, [b.id] = 0}
  W.warsEver = W.warsEver + 1
  W.tell("WAR! " .. a.name .. " declared war on " .. b.name .. " (" .. why .. ").", true)
  for _, n in ipairs(W.npcs) do
    local h = n.home and n.home.nat
    if h == a or h == b then M.remember(n, "war", a.name .. " went to war with " .. b.name, 4) end
  end
end
function W.draft(nat, pop)                      -- draft: the bravest and best armed are called to the front
  local l = {}
  for _, n in ipairs(W.npcs) do
    if not n.dead and n.home and n.home.nat == nat and n.hp > 60 and n.hunger < 0.8 and n.age > 40 then
      l[#l + 1] = {n, n.tr.brave + (n.tools.fight and n.tools.fight.p * 0.3 or 0)}
    end
  end
  table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1].id < b[1].id end)
  for i = 1, math.ceil(pop * 0.4) do if l[i] then l[i][1].order = {a = "fight", t = W.t + 14, k = 1.6} end end
end
function W.endWar(r, winner, how)
  local loser = winner and (winner == r.a and r.b or r.a)
  r.st, r.since, r.cool = "peace", W.t, W.t + 420
  r.op = U.clamp(r.op + 0.25, -0.6, 1)
  -- leaders learn from how the war ended
  for _, p in ipairs({r.a, r.b}) do
    local lost = r.k[p == r.a and r.b.id or r.a.id] or 0
    local out = (p == winner and 0.5 or p == loser and -0.7 or -0.2) - 0.12 * lost
    p.pol.war = U.lerp(p.pol.war, out, 0.5)
    p.tired = 1
  end
  if winner then
    local ws, taken
    for _, s in ipairs(W.towns) do if s.nat == winner then ws = s break end end
    for _, s in ipairs(W.towns) do
      if s.nat == loser then
        s.conq = true
        if ws then for k, v in pairs(s.stock) do local q = floor(v * 0.4) s.stock[k] = v - q ws.stock[k] = ws.stock[k] + q K.move(s, ws, k, q) end end
        if how == "conquest" then s.nat = winner S.recolor(s) taken = s end
      end
    end
    if taken then
      W.tell(winner.name .. " conquered " .. taken.name .. ". " .. loser.name .. " is history.", true)
      for i, x in ipairs(W.nations) do if x == loser then remove(W.nations, i) break end end
      for k, q in pairs(W.rel) do if q.a == loser or q.b == loser then W.rel[k] = nil end end
    else W.tell("The war is over: " .. winner.name .. " won, " .. loser.name .. " paid reparations.", true) end
  else W.tell(r.a.name .. " and " .. r.b.name .. " signed a peace treaty.", true) end
end
function W.diplomacy()
  for i = #W.nations, 1, -1 do
    local a = W.nations[i]
    if not a.leader or a.leader.dead or (a.leader.home and a.leader.home.nat ~= a) then
      local best
      for _, n in ipairs(W.npcs) do if not n.dead and n.home and n.home.nat == a and (not best or W.clout(n) > W.clout(best)) then best = n end end
      a.leader = best
      if best then W.tell("The new leader of " .. a.name .. " is " .. best.name .. ".", true) end
    end
    a.tired = max(0, a.tired - 0.03)
  end
  W.revolt()
  for i = 1, #W.nations do
    for j = i + 1, #W.nations do
      local a, b = W.nations[i], W.nations[j]
      if not a or not b then return end
      local r = W.relOf(a, b)
      local pa, _, sa = census(a)
      local pb, _, sb = census(b)
      if r.st ~= "war" and (pa == 0 or pb == 0) then     -- a country without people falls apart
        local x = pa == 0 and a or b
        for _, s in ipairs(W.towns) do if s.nat == x then s.nat = nil S.recolor(s) end end
        remove(W.nations, pa == 0 and i or j)
        for k, q in pairs(W.rel) do if q.a == x or q.b == x then W.rel[k] = nil end end
        W.tell("The country of " .. x.name .. " fell apart.", true)
        return
      end
      if r.st == "war" then
        local d = W.t - r.since
        local ga = (r.k[a.id] or 0) * 2 + (r.raz[a.id] or 0) * 0.25
        local gb = (r.k[b.id] or 0) * 2 + (r.raz[b.id] or 0) * 0.25
        if d < 130 then W.draft(a, pa) W.draft(b, pb) end
        if pa == 0 or pb == 0 then W.endWar(r, pa > 0 and a or pb > 0 and b or nil, "conquest") return
        elseif pa <= (r.a == a and r.pa or r.pb) * 0.55 or pb <= (r.a == a and r.pb or r.pa) * 0.55 then     -- heavy losses: surrender
          local w, l = a, b
          if pa < pb then w, l = b, a end
          W.tell(l.name .. " surrendered.", true)
          W.endWar(r, w, "conquest") return
        elseif d > 90 and abs(ga - gb) >= 4 then W.endWar(r, ga > gb and a or b, "win")
        elseif d > 240 then W.endWar(r) end
      else
        local mood = 0
        for _, n in ipairs(W.npcs) do
          if not n.dead and n.home and (n.home.nat == a or n.home.nat == b) then mood = mood + (n.tr.kind - n.tr.brave) end
        end
        mood = mood / max(1, pa + pb)
        local near = 99                          -- close borders and scarcity create tension
        for _, s in ipairs(W.towns) do for _, q in ipairs(W.towns) do
          if s.nat == a and q.nat == b then near = min(near, max(q.l - s.r, s.l - q.r)) end
        end end
        r.op = U.clamp(r.op * 0.985 + mood * 0.05 + (rnd() - 0.52) * 0.14 - U.clamp((14 - near) / 14, 0, 1) * 0.03, -1, 0.8)
        if rnd() < 0.055 then
          r.op = max(-1, r.op - 0.35)
          W.tell("Tension between " .. a.name .. " and " .. b.name .. ": " .. U.pick({"border stones were moved", "a storehouse was robbed",
            "two hunters got into a fight", "both want the same ore field", "the leaders insulted each other"}) .. ".")
        end
        local x, y, sx, sy = a, b, sa, sb
        if rnd() < 0.5 then x, y, sx, sy = b, a, sb, sa end
        local ld = x.leader
        local war = x.pol.war + (ld and ld.tr.brave - ld.tr.kind * 0.7 or 0) * 0.5 - r.op * 0.9 + U.clamp((sx - sy) / (sx + sy + 1), -0.5, 0.5) * 0.6 - x.tired * 0.8
        local trade = x.pol.trade + 0.25 + r.op * 0.6
        if CFG.WARS and W.t > r.cool and war > trade and pa >= 2 and pb >= 2 and not W.atWar(a) and not W.atWar(b) then
          W.declare(r, x, y, r.op < -0.3 and "an old grudge" or sx > sy and "hunger for conquest" or "a border dispute")
        elseif trade > 0.3 and rnd() < 0.5 then
          W.trade(r, a, b)
        end
      end
    end
  end
end
function W.revolt()                              -- distant or conquered towns want independence
  for _, s in ipairs(W.towns) do
    local old = s.nat
    if old and s.pop >= 3 and old.leader and old.leader.home ~= s and W.t - (s.reb or s.born) > 240 and rnd() < (s.conq and 0.09 or 0.035) then
      s.reb, s.conq, s.nat = W.t, nil, nil
      W.nationFrom(s)
      local r = W.relOf(old, s.nat)
      r.op, r.cool = -0.5, W.t + 40
      W.tell("REVOLT! " .. s.name .. " broke away from " .. old.name .. ".", true)
      for _, n in ipairs(W.npcs) do if n.home == s and not n.dead then M.remember(n, "revolt", "we won our independence from " .. old.name, 4) end end
      return
    end
  end
end
function W.trade(r, a, b)
  local s, q
  for _, t in ipairs(W.towns) do if t.nat == a then s = s or t elseif t.nat == b then q = q or t end end
  if not s or not q then return end
  local k1, k2
  for _, k in ipairs({"wood", "stone", "food", "ore", "fiber"}) do
    if s.stock[k] - q.stock[k] > 3 then k1 = k elseif q.stock[k] - s.stock[k] > 3 then k2 = k end
  end
  if not (k1 and k2) then return end
  local z = S.has(s, "market") + S.has(q, "market") > 0 and 3 or 2
  local n1, n2 = K.name(k1, K.local_(s, k1)), K.name(k2, K.local_(q, k2))
  s.stock[k1], q.stock[k1] = s.stock[k1] - z, q.stock[k1] + z
  q.stock[k2], s.stock[k2] = q.stock[k2] - z, s.stock[k2] + z
  K.move(s, q, k1, z) K.move(q, s, k2, z)
  r.op = U.clamp(r.op + 0.035, -1, 0.8)
  a.pol.trade, b.pol.trade = min(0.6, a.pol.trade + 0.02), min(0.6, b.pol.trade + 0.02)
  if rnd() < 0.3 then W.tell(a.name .. " and " .. b.name .. " traded " .. n1 .. " for " .. n2 .. ".") end
  if rnd() < 0.15 then for t in pairs(s.know) do if not q.know[t] then q.know[t] = true break end end end
end
