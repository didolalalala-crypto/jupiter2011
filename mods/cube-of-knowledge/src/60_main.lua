---------------------------------------------------------------- inputs (the game reads these lines and opens the sockets)
local function num(f) local v = try(f) return type(v) == "number" and v or 0 end

---------------------------------------------------------------- awakening
W.tech, W.sleep, W.names = {}, {}, {}
local H
function W.awaken(e, pa, pb)
  if not A.valid(e) then return end
  local n = {id = W.id(), tr = M.traits(pa, pb), skill = {}, know = {}, tried = {}, mem = {}, bond = {}, met = {}, sites = {}, seen = {}, inv = {}, tools = {}, jump = {}, xp = {},
    hunger = 0.2 + rnd() * 0.2, energy = 0.8 + rnd() * 0.2, lonely = 0.3 + rnd() * 0.3, hp = 100, god = 0.2, age = pa and 0 or 200, dir = 1, rr = 0.5, rt = 12, flash = 1.6, name = T.person(W.names)}
  B.attach(n, e)
  n.own = A.mine[n.body.key]
  n.w, n.cnt = M.new(pa, pb)
  for k, v in pairs(M.SKILL) do n.skill[k] = v end
  if pa then
    n.child = true
    M.remember(n, "born", "I was born", 3)
    for _, p in ipairs({pa, pb}) do
      n.bond[p.id], p.bond[n.id], n.met[p.id], p.met[n.id] = 0.8, 0.8, true, true
      for t in pairs(p.know) do n.know[t] = true end
    end
  else M.remember(n, "cube", "a wave of light went through me and I began to think", 6) end
  M.community(n, pa and pa.home or W.towns[1])
  W.npcs[#W.npcs + 1] = n
  return n
end
function W.notice(b)                             -- a body: it sleeps until the wave of knowledge reaches it
  if W.seen[b.key] then return end
  for k in pairs(b.keys) do W.seen[k] = true end
  W.seen[b.key] = true
  if #W.npcs + #W.sleep < 60 then W.sleep[#W.sleep + 1] = b end
end
function W.discover()                            -- find the NPCs in the scene, whatever their kind
  for _, e in ipairs(A.list(try(function() return inputs.array_entity.npcs end))) do if not W.seen[A.key(e)] then W.notice(A.adopt({e})) end end
  for _, e in ipairs(A.scan()) do
    local k = A.key(e)
    if A.mine[k] then W.seen[k] = true end
    if not W.seen[k] then
      local b, key = A.body(e)
      if b then
        local x, y = A.pos(b.core)
        local known = A.mine[key] or not x
        if A.anon or A.id(e) == nil then for _, n in ipairs(W.npcs) do if x and abs(n.x - x) < 1.6 and abs(n.y - y) < 2.6 then known = true end end end
        if known then for q in pairs(b.keys) do W.seen[q] = true end else W.notice(b) end
      elseif A.bodies[key] == false then W.seen[k] = true end      -- surely not alive
    end
  end
end
function W.newcomer(x, y, cb)                    -- one more body, copied from somebody
  local b = W.sleep[1] or W.npcs[1] and W.npcs[1].body
  A.spawn("human", x, y, function(l) cb(l and l[1] and A.adopt(l) or nil) end, nil, b and {id = A.id(b.top) or b.top, e = b.top})
end
function W.rouse()                               -- the wave has passed through someone: they begin to think
  for i = #W.sleep, 1, -1 do
    local b = W.sleep[i]
    local x, y = A.pos(b.core)
    if not x then remove(W.sleep, i)
    elseif not BL.on or BL.r >= BL.max or sqrt((x - BL.x) ^ 2 + (y - BL.y) ^ 2) <= BL.r then
      remove(W.sleep, i)
      local n = A.e(b.core, "hp") ~= 0 and W.awaken(b.top)
      if n then
        W.woke = (W.woke or 0) + 1
        n.reply = {k = "wake", t = A.now + 0.5 + W.woke % 8 * 0.8}
      end
    end
  end
end

---------------------------------------------------------------- the crystal rises, bursts, and the wave starts
local Q = {st = "sleep", t = 0, up = 0}
function Q.go()                                  -- somebody touched it: remembered even if the crystal isn't there yet
  if Q.st ~= "ready" or Q.want then return end
  Q.want = A.now
  A.log("[cube] 3/4 started")
end
function Q.make()                                -- the crystal and the invisible core that can be touched
  if Q.asked or not (P.nat.nice or Q.t > 3 and P.nat.plain or A.state("block").dead and A.state("mat_nice").dead) then return end      -- a nice material, or after a while a crate
  Q.asked = true
  Q.none = not P.take(Q.x, Q.y, {0.7, 0.4, 1}, function(e)
    A.log("[cube] 2/4 " .. (e and "crystal made of " .. P.kindOf[e] or "no object can be spawned, the crystal stays invisible"))
    if not e then Q.none = true return end
    if Q.st ~= "ready" then return P.give(e) end
    P.size(e, 1.3, 1.9)
    A.e(e, "freeze", false) A.e(e, "collide", true) A.color(e, {0.7, 0.4, 1}, 0.02)
    Q.e = e
    CR.build(Q.x, Q.y)
  end)
end
function Q.tick(dt)
  Q.t = Q.t + dt
  local e = Q.e
  if Q.st == "ready" then
    Q.make()
    if Q.t > 2.5 then W.fill() end
    if e and A.valid(e) then                     -- touching or moving the core starts everything
      local x = A.pos(e)
      if Q.lx and x and abs(x - Q.lx) > 0.1 then Q.go() end
      A.setPos(e, Q.x, Q.y) A.setVel(e, 0, 0)
      Q.lx = Q.x
    end
    if num(function() return inputs.num.start end) > 0 or Q.t > 25 or Q.none and Q.t > 6 then Q.go() end      -- if nobody touches it, it starts by itself
    CR.x, CR.y = Q.x, Q.y + 0.12 * sin(Q.t * 1.8)
    CR.draw(dt, 0.9)
    local c = 0
    for _, p in ipairs(CR.parts) do if p.e then c = c + 1 end end
    -- wait for the crystal, but never for long: the minds matter more than the picture
    if Q.want and (c > 0 and c >= #CR.parts * 0.95 or Q.none or A.now - Q.want > 5) then
      Q.st, Q.t = "rise", 0
      if e then A.e(e, "collide", false) A.e(e, "freeze", true) A.color(e, {0, 0, 0}, 0) end
      W.fill()
      W.tell("The Crystal of Knowledge awakens...")
    end
  elseif Q.st == "rise" then                     -- up it goes, the symbols circle faster and faster
    local k = min(1, Q.t / CFG.RISE_TIME)
    Q.up = CFG.RISE * k * k * (3 - 2 * k)
    CR.x, CR.y, CR.open = Q.x, Q.y + Q.up, 1 + 0.15 * k
    CR.draw(dt, 1.2 + 9 * k * k)
    if k >= 1 then Q.st, Q.t = "snap", 0 end
  elseif Q.st == "snap" then                     -- suddenly they shoot into the crystal
    local k = min(1, Q.t / 0.35)
    CR.open, CR.size = 1.15 * (1 - k * k), 1 - 0.15 * k + 0.45 * k * k * k
    CR.draw(dt, 12)
    if k < 1 then return end
    Q.st = "done"
    for _, p in ipairs(CR.parts) do P.drop(p) end
    CR.parts = {}
    if e then P.give(e) end
    local lows = {}                              -- the ground is where most of the sleepers stand
    for _, b in ipairs(W.sleep) do if A.valid(b.core) then local t = {} B.attach(t, b.top) lows[#lows + 1] = t.y - t.foot end end
    table.sort(lows)
    W.gy = lows[floor(#lows / 2) + 1] or W.gy
    BL.start(Q.x, Q.y + Q.up)
    W.awake, W.wokeT = true, A.now
    A.log("[cube] 4/4 the wave is running, NPCs found: " .. #W.sleep .. " (" .. (A.how or "?") .. ")")
    W.discover()
    W.seedNodes()
    H.build()
    H.set(3)
    W.tell("The crystal burst into light! A wave of knowledge races across the world, and everyone it touches begins to think.")
  end
end

---------------------------------------------------------------- speed bar
H = {lv = 3, seg = {}}
local SPEEDS = {0, 0.5, 1, 2, 3, 5, 10, 20, 40}
function H.build()
  for i = 1, #SPEEDS + 1 do
    P.take(W.cx, W.gy + 7, {1, 1, 1}, function(e)
      if not e then return end
      local knob = i > #SPEEDS
      P.size(e, knob and 0.45 or 0.6, knob and 0.8 or 0.35) A.e(e, "order", knob and 41 or 40)
      if knob then A.e(e, "freeze", false) H.knob = e else H.seg[i] = e end      -- so a finger can drag it
      H.dirty = true
    end)
  end
end
function H.set(i) H.lv = U.clamp(i, 1, #SPEEDS) W.speed = SPEEDS[H.lv] H.dirty = true end
function H.tick()
  local v = num(function() return inputs.num.speed end)        -- a number from a normal chip
  if v ~= (H.v or 0) then
    H.v = v
    for i, s in ipairs(SPEEDS) do if v > 0 and s <= v then H.set(i) end end
  end
  local cx, cy = xy(A.m("campos"))
  local h = A.m("camsize")
  if cx then cy = cy + (type(h) == "number" and h > 2 and h < 60 and h or 8) - 1.2 else cx, cy = W.cx, W.gy + 7 end
  local n, x0 = #SPEEDS, cx - (#SPEEDS - 1) * 0.34
  if H.dirty or cx ~= H.cx or cy ~= H.cy then
    for i, e in pairs(H.seg) do
      local k = i / n
      A.setPos(e, x0 + (i - 1) * 0.68, cy)
      if H.dirty then A.color(e, i <= H.lv and {0.2 + 0.8 * k, 0.9 - 0.6 * k, 0.25} or {0.2, 0.2, 0.22}, i <= H.lv and 1 or 0.6) end
    end
    H.dirty, H.cx, H.cy = false, cx, cy
  end
  local e = H.knob
  if not e or not A.valid(e) then return end
  local x = A.pos(e)
  if H.kx and x and abs(x - H.kx) > 0.1 then     -- the player is dragging the knob
    H.drag = A.now
    H.off = U.clamp(x - x0, 0, (n - 1) * 0.68)
    local i = floor(H.off / 0.68 + 0.5) + 1
    if i ~= H.lv then H.set(i) end
  end
  if not H.drag or A.now - H.drag > 0.4 then H.off, H.drag = (H.lv - 1) * 0.68, nil end
  H.kx = x0 + H.off
  A.setPos(e, H.kx, cy) A.setVel(e, 0, 0)
end

---------------------------------------------------------------- main flow
local errs = 0
local function red(s)                            -- the first error: its line number appears in red in the sky
  for i = 1, #s do for r = 1, 5 do
    local d = tonumber(s:sub(i, i)) * 5 + r
    local v = tonumber(("75557262277174771717557117471774757711117575775717"):sub(d, d))
    for b = 0, 2 do if floor(v / 2 ^ b) % 2 == 1 then P.put({x = W.cx + i * 1.3 - b * 0.3, y = W.gy + 9 - r * 0.3, w = 0.3, h = 0.3, c = {1, 0.1, 0.1}, a = 1, z = 90}) end end
  end end
end
local function guard(f, ...)
  local ok, e = pcall(f, ...)
  if not ok then
    errs = errs + 1
    W.err = tostring(e)
    if errs <= 5 then A.log("[cube error] " .. W.err) end
    if errs == 1 then try(red, W.err:match(":%(?(%d+)") or "0") end
  end
  return ok
end
function W.fill()                                -- too few NPCs in the scene? then some more of the same kind arrive
  if W.filled then return end
  W.filled = true
  W.discover()
  for i = 1, CFG.MIN_NPCS - #W.sleep do W.newcomer(W.cx + (i % 2 * 2 - 1) * (5 + i * 2), W.gy + 1.8, function(b) if b then A.mine[b.key] = true W.notice(b) end end) end
end
function W.setup()
  if W.ready then return end
  W.ready = true
  IT.load()
  local x, y = xy(A.m("chippos"))
  if not x then local c = A.wrap(A.m("chipent")) if c then x, y = A.pos(c) end end
  if not x then x, y = xy(A.m("campos")) end
  W.cx, W.gy = x or 0, (y or 1) - 0.5
  Q.x, Q.y, Q.st = W.cx, W.gy + 2.4, "ready"
  W.discover()                                   -- starts the search for NPCs
  A.log("[cube] 1/4 the code is running, " .. #IT.names .. " objects known. Activate the chip or move the crystal")
end
function W.step(dt)                              -- one step of the simulation
  W.t, W.sub = W.t + dt, dt
  local alive = 0
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then
      alive = alive + 1
      if not guard(X.step, n, dt) then n.job, n.goal = nil, nil end      -- one NPC's error must not affect the others
    elseif A.now - n.deadT > 25 and (n.own or not A.valid(n.root)) then
      if A.valid(n.root) then B.destroy(n) end
      remove(W.npcs, i)
    end
  end
  W.growNodes(dt)
  for _, s in ipairs(W.towns) do S.tick(s, dt) end
  W.dipT = (W.dipT or 0) + dt
  if W.dipT > 12 then W.dipT = 0 W.diplomacy() end
  W.wander = (W.wander or 0) + dt
  if alive + (W.births or 0) < CFG.MIN_NPCS and W.wander > (alive < 4 and 40 or 100) then      -- new wanderers arrive when few people are left
    W.wander, W.births = 0, (W.births or 0) + 1
    W.newcomer(W.cx + (rnd() - 0.5) * 30, W.groundAt(W.cx) + 1.8, function(b)
      W.births = W.births - 1
      local n = b and W.awaken(b.top)
      if n then W.tell("A wanderer arrived from far away: " .. n.name .. ".") end
    end)
  end
end
function W.tick(dt)
  W.rouse()
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      if not B.read(n) then
        n.vanish = (n.vanish or 0) + 1
        if n.vanish > 2 then
          n.dead, n.deadT = true, A.now - 99
          W.tell(n.name .. " suddenly vanished.")
        end
      end
      if n.flash then
        n.flash = n.flash - dt
        B.tint(n, n.flash > 0 and {1, 0.95, 0.6 + 0.4 * sin(A.now * 20)} or n.home and U.shade(W.colorOf(n.home), 0.55) or {1, 1, 1})
        if n.flash <= 0 then n.flash = nil end
      end
      if n.reply and A.now > n.reply.t then local r = n.reply n.reply = nil W.say(n, r.k, r.v, true) end
    end
  end
  local total = dt * W.speed
  for _ = 1, math.ceil(total / 0.5) do W.step(total / math.ceil(total / 0.5)) end
  for _, n in ipairs(W.npcs) do if not n.dead then B.drive(n, dt) end end
  FX.tick(dt)
  S.anim(dt)
  P.sweep()
  if A.now - (W.scanT or -9) > 3 then W.scanT = A.now W.discover() W.settle() end
  if not W.debug and A.now - W.wokeT > 15 then
    W.debug = "NPCs: " .. #W.npcs .. " (" .. concat(U.keys(A.kinds or {}), ", ") .. "), found by " .. (A.how or "?") .. ", walking by " .. (B.WAYS[W.wayKnown and W.way] or "?") ..
      " | OBJECTS: " .. IT.report() .. " | MISSING: " .. A.report() .. (W.err and " | ERROR: " .. W.err or "")
    A.log("[bridge] " .. W.debug)
  end
end
function W.settle()                              -- put resources and buildings on the ground as the terrain is learned
  local function fit(o, x, list)
    local g = W.ground[floor(x / 3)]
    if not g or o.loose or abs(g - (o.g or W.gy)) < 0.2 then return end
    local up = g - (o.g or W.gy)
    o.g = g
    for _, sl in ipairs(list) do
      sl.y = sl.y + up
      if sl.py then sl.py = sl.py + up end
      if sl.e then A.setPos(sl.e, sl.x, sl.y) end
    end
  end
  for _, nd in ipairs(W.nodes) do fit(nd, nd.x, nd.ents) end
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do fit(b, b.x + b.w / 2, b.blocks) end end
end
local function emit()
  outputs.string.chat = W.chat
  outputs.string.event = W.event
  if A.ticks % 10 > 0 then return end
  outputs.string.debug = W.debug or ""
  local c, iq = 0, 0
  for _, n in ipairs(W.npcs) do if not n.dead then c, iq = c + 1, iq + M.iq(n) end end
  iq = floor(iq / max(1, c))
  outputs.string.status = W.awake and "x" .. W.speed .. " | Day " .. W.day() .. " | " .. ERAS[W.era()] .. " | Population " .. c .. " | IQ " .. iq .. " | Towns " .. #W.towns .. " | Countries " .. #W.nations
    or "The Crystal of Knowledge is waiting: interact with it"
  outputs.num.speed_now = W.speed
  outputs.num.population = c
  outputs.num.iq = iq
end

---------------------------------------------------------------- functions the game calls
function OnInit()
  pcall(function() math.randomseed(os.time()) end)
  guard(W.setup)
end
function OnTick()
  local dt = A.clock()
  guard(W.setup)
  guard(IT.work)
  guard(A.pump)
  guard(A.look, W.awake and 8 or 80)
  guard(Q.tick, dt)
  guard(BL.tick, dt)
  if W.awake then guard(H.tick) guard(W.tick, dt) end
  guard(emit)
end
function OnActivated()
  if A.ticks < 10 then return end                -- ignore the first signal while the chip starts
  if W.awake then H.set(H.lv % #SPEEDS + 1) else Q.go() end
end
function OnSpawned(requestId, entities) guard(A.onSpawned, requestId, entities) end
try(function() CUBE_TEST(W, M, CFG, P, {D = D, TL = TL, NL = NL, K = K, S = S, FX = FX, A = A, VH = VH, B = B, X = X, Q = Q, CR = CR, BL = BL, IT = IT, ROLE = ROLE}) end)       -- only for the test scene; does nothing in the game
