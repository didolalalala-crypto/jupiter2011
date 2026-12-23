---------------------------------------------------------------- inputs (the game reads these lines and opens the sockets)
local IN = {
  cube   = function() return inputs.entity.cube end,
  block  = function() return inputs.entity.block end,
  npcs   = function() return inputs.array_entity.npcs end,
  items  = function() return inputs.array_entity.items end,
  start  = function() return inputs.num.start end,
  speed  = function() return inputs.num.speed end,
  faster = function() return inputs.num.faster end,
  slower = function() return inputs.num.slower end,
  say    = function() return inputs.string.say end,
  load   = function() return inputs.string.load end,
}
local function num(k) local v = try(IN[k]) return type(v) == "number" and v or 0 end
local function str(k) local v = try(IN[k]) return type(v) == "string" and v or "" end

---------------------------------------------------------------- saving memory
local Z = {}
function Z.ser(v)
  local t = type(v)
  if t == "number" then
    if v == floor(v) and abs(v) < 1e9 then return ("n%d;"):format(v) end
    return "n" .. ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", "") .. ";"
  elseif t == "boolean" then return v and "y" or "z"
  elseif t == "string" then return "s" .. #v .. ":" .. v
  elseif t == "table" then
    local o = {"t"}
    for k, x in pairs(v) do
      local s = Z.ser(x)
      if s then o[#o + 1] = Z.ser(k) .. s end
    end
    o[#o + 1] = "e"
    return concat(o)
  end
end
function Z.de(s, i)
  local c = s:sub(i, i)
  if c == "n" then local j = s:find(";", i, true) return tonumber(s:sub(i + 1, j - 1)), j + 1
  elseif c == "y" then return true, i + 1 elseif c == "z" then return false, i + 1
  elseif c == "s" then
    local j = s:find(":", i, true)
    local n = tonumber(s:sub(i + 1, j - 1))
    return s:sub(j + 1, j + n), j + n + 1
  elseif c == "t" then
    local t = {}
    i = i + 1
    while s:sub(i, i) ~= "e" do
      if i > #s then error("save is cut short") end
      local k, v
      k, i = Z.de(s, i)
      v, i = Z.de(s, i)
      t[k] = v
    end
    return t, i + 1
  end
  error("save is damaged")
end
local KEEP = {"id","name","tr","w","cnt","skill","know","tried","mem","bond","met","hunger","energy","god","age","x","total","blocks","made","child","iq"}
function Z.pack()
  local d = {v = 1, t = W.t, uid = W.uid, tech = W.tech, chron = W.chron, creator = W.creator, wars = W.warsEver, lands = W.lands, tallest = W.tallest, launches = W.launches, firsts = W.firsts, npcs = {}, towns = {}, nats = {}}
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      local o = {home = n.home and n.home.id, tools = {}}
      for _, k in ipairs(KEEP) do o[k] = n[k] end
      if n.ride then o.ride = {kind = n.ride.kind, g = n.ride.g, m = n.ride.m, name = n.ride.name, x = n.ride.x} end
      if n.home then                              -- shared knowledge is stored with the town, so the save stays short
        for k in pairs(n.tried) do n.home.tried[k] = true end
        o.tried = {}
      end
      for u, t in pairs(n.tools) do o.tools[u] = {kind = t.kind, p = t.p, name = t.name, far = t.far, g = t.g, m = t.m} end
      d.npcs[#d.npcs + 1] = o
    end
  end
  for _, s in ipairs(W.towns) do
    local o = {id = s.id, name = s.name, x = s.x, l = s.l, r = s.r, stock = s.stock, mix = s.mix, know = s.know, tried = s.tried, design = s.design,
      col = s.col, nat = s.nat and s.nat.id, born = s.born, renewed = s.renewed, style = s.style, gadgets = s.gadgets, plan_ = s.plan_, ext = s.ext, level = s.level, blds = {}, ruins = s.ruins}
    for _, b in ipairs(s.blds) do 
      local m = {}
      for _, sl in ipairs(b.blocks) do if sl.role ~= "prop" then m[#m + 1] = sl.k .. "." .. (sl.v or "") end end
      if s.project and s.project.old == b then m = {} end      -- in the middle of a renovation: comes back whole
      o.blds[#o.blds + 1] = {bp = b.bp, x = b.x, w = b.w, look = b.look, born = b.born, back = b.back, name = b.name, m = concat(m, ",")}
    end
    d.towns[#d.towns + 1] = o
  end
  for _, c in ipairs(W.nations) do
    d.nats[#d.nats + 1] = {id = c.id, name = c.name, col = c.col, pol = c.pol, born = c.born, tired = c.tired, leader = c.leader and c.leader.id}
  end
  d.rel = {}
  for k, r in pairs(W.rel) do d.rel[k] = {op = r.op, st = r.st, since = r.since, cool = r.cool, a = r.a.id, b = r.b.id, pa = r.pa, pb = r.pb, k = r.k, raz = r.raz} end
  return "COK2" .. Z.ser(d)
end
function Z.save()
  if not W.awake then return end
  local ok, s = pcall(Z.pack)
  if ok then W.save = s A.m("setvar", "cube_of_knowledge", s) end
end
function Z.read(s)
  if type(s) ~= "string" or s:sub(1, 4) ~= "COK2" then return end
  local ok, d = pcall(Z.de, s, 5)
  if ok and type(d) == "table" and d.v == 1 then return d end
end
function Z.world(d)                              -- bring back countries and towns
  W.t, W.uid, W.tech, W.chron, W.creator, W.warsEver, W.lands = d.t, d.uid, d.tech, d.chron, d.creator, d.wars, d.lands
  local nat, town = {}, {}
  for _, c in ipairs(d.nats) do nat[c.id] = c W.nations[#W.nations + 1] = c end
  for _, s in ipairs(d.towns) do
    town[s.id] = s
    s.nat, s.pop = nat[s.nat], 0
    W.towns[#W.towns + 1] = s
    local old = s.blds
    s.blds = {}
    s.mix = s.mix or {}
    for _, b in ipairs(old) do
      if W.fancy and not b.look then b.look = D.look(s, b.bp) end
      if W.fancy or PLAN[b.bp].rows then
        local nb = {bp = b.bp, x = b.x, w = b.w, look = b.look, born = b.born, back = b.back, name = b.name, blocks = {}, g = W.groundAt(b.x + b.w / 2)}
        s.blds[#s.blds + 1] = nb
        local mats = {}
        for q in (b.m or ""):gmatch("[^,]+") do mats[#mats + 1] = q end
        local groups, _, count, smoke = S.blueprint(b.bp, b.look)
        nb.smoke = smoke
        for _, g in ipairs(groups) do for _, part in ipairs(g) do
          local i = #nb.blocks + 1
          if i <= #mats or #mats == 0 then        -- a damaged building comes back damaged
            local kind, v = (mats[i] or ""):match("^(%a+)%.(%a*)$")
            if not kind then kind = D.ROLE[part.role].mats[#D.ROLE[part.role].mats] end
            if not v or v == "" then v = K.local_(s, kind) end
            local sl = S.slot(s, nb, part, kind, v)
            nb.blocks[i] = sl
            P.put(sl)
          end
        end end
        S.props(s, nb)
        S.wire(nb)
      end
    end
  end
  for k, r in pairs(d.rel) do
    r.a, r.b = nat[r.a], nat[r.b]
    if r.a and r.b then W.rel[k] = r end
  end
  W.tallest, W.launches, W.firsts = d.tallest, d.launches, d.firsts
  W.savedNpcs, W.savedTowns, W.savedNats = d.npcs, town, nat
end

---------------------------------------------------------------- awakening
W.tech, W.arms, W.sleep = {}, {}, {}
function W.checkEra()
  local e = W.era()
  if e > (W.lastEra or 1) then W.lastEra = e W.tell("The " .. ERAS[e] .. " has begun!", true) end
end
function W.awaken(e, pa, pb)
  if not A.valid(e) then return end
  local n = {}
  B.attach(n, e)
  n.own = A.mine[n.body.key] or A.mine[A.key(e)] or A.mine[A.key(n.root)]
  local old
  if W.savedNpcs and #W.savedNpcs > 0 then old = remove(W.savedNpcs, 1) end
  n.id = W.id()
  n.tr = M.traits(pa, pb)
  n.w, n.cnt = M.new(pa, pb)
  n.skill = {}
  for k, v in pairs(M.SKILL) do n.skill[k] = v end
  n.know, n.tried, n.mem, n.bond, n.met = {}, {}, {}, {}, {}
  n.sites, n.seen, n.inv, n.tools, n.jump, n.xp = {}, {}, {}, {}, {}, {}
  n.hunger, n.energy, n.lonely, n.hp = 0.2 + rnd() * 0.2, 0.8 + rnd() * 0.2, 0.3 + rnd() * 0.3, 100
  n.god, n.age, n.dir = 0.2, pa and 0 or 200, 1
  n.rr, n.rt = 0.5, 12
  if old then
    for _, k in ipairs(KEEP) do if k ~= "x" and old[k] ~= nil then n[k] = old[k] end end
    n.tools = old.tools or {}
    n.ride = old.ride
    local h = old.home and W.savedTowns[old.home]
    if h then n.home = h h.pop = h.pop + 1 end
    for _, c in ipairs(W.nations) do if c.leader == n.id then c.leader = n end end
  else
    n.name = T.person(W.names)
    if pa then
      M.remember(n, "born", "I was born", 3)
      for _, p in ipairs({pa, pb}) do n.bond[p.id], p.bond[n.id] = 0.8, 0.8 n.met[p.id], p.met[n.id] = true, true end
      n.child = true
      for _, p in ipairs({pa, pb}) do for t in pairs(p.know) do n.know[t] = true end end
    else M.remember(n, "cube", "a wave of light went through me and I began to think", 6) end
  end
  M.community(n, pa and pa.home or W.towns[1])
  W.names[n.name] = true
  W.npcs[#W.npcs + 1] = n
  n.flash = 1.6
  if n.home then S.join(n, n.home) end
  return n
end
W.names = {}

function W.closeTo(e)                            -- is this body already known
  local x, y = A.pos(e)
  if not x then return true end
  for _, n in ipairs(W.npcs) do if abs(n.x - x) < 1.6 and abs(n.y - y) < 2.6 then return true end end
  for _, b in ipairs(W.sleep) do local bx, by = A.pos(b.core) if bx and abs(bx - x) < 1.6 and abs(by - y) < 2.6 then return true end end
end
function W.notice(b)                             -- a body: it sleeps until the wave of knowledge reaches it
  if W.seen[b.key] then return end
  for k in pairs(b.keys) do W.seen[k] = true end
  W.seen[b.key] = true
  if #W.npcs + #W.sleep < max(70, CFG.MAX_NPCS) then W.sleep[#W.sleep + 1] = b end
end
function W.discover()                            -- find the NPCs, materials and weapons in the scene
  local wired = A.list(try(IN.npcs))
  for _, e in ipairs(wired) do if not W.seen[A.key(e)] then W.notice(A.adopt({e})) end end
  local list = A.scan()
  for _, e in ipairs(list) do
    local k = A.key(e)
    if not W.seen[k] and A.mine[k] then W.seen[k] = true end
    if not W.seen[k] and not A.tplKey[k] then
      local b, key = A.body(e)
      local id = A.id(e)
      if b then
        if A.mine[key] then W.seen[key] = true
        elseif id ~= nil and not A.anon or not W.closeTo(b.core) then W.notice(b)
        else for q in pairs(b.keys) do W.seen[q] = true end end
      elseif A.bodies[key] == false then         -- surely not alive
        W.seen[k] = true
        local nm = A.name(e)
        local x = A.pos(e)
        local c = A.classify(nm)
        if id ~= nil and not A.anon and x and c and CFG.SALVAGE and key == k and abs(x - W.cx) < CFG.WORLD_R then
          if MATERIAL[c] then
            W.nodes[#W.nodes + 1] = {id = W.id(), kind = c, x = x, amt = 4, max = 4, ents = {}, loose = true, ent = e}
            W.gift(x)
          elseif GEAR[c] then
            W.arms[#W.arms + 1] = {e = e, kind = c, use = GEAR[c].use, p = GEAR[c].p * (0.9 + rnd() * 0.5), name = nm}
            W.gift(x)
          end
        end
      end
    end
  end
  if #W.npcs + #W.sleep == 0 and #list > 3 then for _, b in ipairs(A.gather(list)) do W.notice(b) end end
end
function W.model()                               -- somebody whose body can be copied
  local b = W.sleep[1] or W.npcs[1] and W.npcs[1].body
  return b and {id = A.id(b.top) or b.top, e = b.top} or nil
end
function W.newcomer(x, y, cb)                    -- one more body
  A.spawn("human", x, y, function(l) cb(l and l[1] and A.adopt(l) or nil) end, nil, W.model())
end
function W.rouse()                               -- the wave has passed through someone: they begin to think
  for i = #W.sleep, 1, -1 do
    local b = W.sleep[i]
    if not A.valid(b.core) then remove(W.sleep, i)
    else
      local x, y = A.pos(b.core)
      local d = x and BL.on and sqrt((x - BL.x) ^ 2 + (y - BL.y) ^ 2) or 0
      if x and (not BL.on or d <= BL.r or BL.r >= BL.max) then
        remove(W.sleep, i)
        local hp = A.e(b.core, "hp")
        if not (type(hp) == "number" and hp <= 0) then
          local n = W.awaken(b.top)
          if n then
            W.woke = (W.woke or 0) + 1
            if W.woke <= 40 then n.reply = {k = W.restored and "recall" or "wake", v = {}, t = A.now + 0.5 + (W.woke % 8) * 0.8} end
          end
        end
      end
    end
  end
end
function W.gift(x)                               -- the player dropped something: a gift from the sky
  if not W.awake or W.t < 20 or A.now - (W.giftT or -99) < 6 then return end
  W.giftT = A.now
  for _, n in ipairs(W.npcs) do
    if not n.dead and abs(n.x - x) < 14 then
      n.god = min(1, n.god + 0.15)
      M.remember(n, "gift", "a gift fell from the sky", 3)
      W.say(n, "gift")
      return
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
function Q.rise()
  Q.st, Q.t = "rise", 0
  if Q.e and A.valid(Q.e) then A.e(Q.e, "collide", false) A.e(Q.e, "freeze", true) A.color(Q.e, {0, 0, 0}, 0) end
  W.fill()
  W.tell("The Crystal of Knowledge awakens...")
end
function Q.make()                                -- the crystal and the invisible core that can be touched
  if Q.asked or not IT.plain then return end
  Q.asked = true
  P.take(Q.x, Q.y, {0.7, 0.4, 1}, function(e)
    A.log("[cube] 2/4 " .. (e and "crystal made of " .. tostring(ALIAS.block[A.alias.block.i] or "the wired object") or "no object can be spawned, the crystal stays invisible"))
    if Q.st ~= "ready" then if e then P.give(e) end return end
    if e and not Q.e then
      P.size(e, 1.3, 1.9)
      A.e(e, "freeze", false) A.e(e, "collide", true) A.color(e, {0.7, 0.4, 1}, 0.02)
      Q.e, Q.own = e, true
    elseif e then P.give(e) end
    if e then CR.build(Q.x, Q.y) else Q.none = true end
  end)
end
function Q.shown()                               -- are nearly all parts of the crystal there?
  local c = 0
  for _, p in ipairs(CR.parts) do if p.e then c = c + 1 end end
  return #CR.parts > 0 and c >= #CR.parts * 0.95
end
function Q.tick(dt)
  if Q.st == "done" or Q.st == "sleep" then return end
  Q.t = Q.t + dt
  local e = Q.e
  if Q.st == "ready" then
    Q.make()
    if Q.t > 2 then W.fill() end
    if e and A.valid(e) then                     -- touching or moving the core starts everything
      local x, y = A.pos(e)
      if Q.own then
        if Q.lx and x and abs(x - Q.lx) > 0.1 then Q.go() end
        A.setPos(e, Q.x, Q.y) A.setVel(e, 0, 0)
        Q.lx = Q.x
      else
        if x then Q.x, Q.y = x, y end            -- the player's own object: the crystal follows it
        if A.e(e, "active") == true then if Q.wasOff then Q.go() end else Q.wasOff = true end
      end
    end
    if num("start") > 0 then Q.go() end
    CR.x, CR.y = Q.x, Q.y + 0.12 * sin(Q.t * 1.8)
    CR.draw(dt, 0.9)
    -- wait for the crystal, but never for long: the minds matter more than the picture
    if Q.want and (Q.shown() or Q.none or A.now - Q.want > 5) then Q.rise() end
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
    if k >= 1 then
      Q.st = "done"
      CR.clear()
      if e then if Q.own then P.give(e) else A.destroy(e) end end
      W.level()
      BL.start(Q.x, Q.y + Q.up)
      W.wake()
    end
  end
end

---------------------------------------------------------------- speed bar
local H = {lv = 3, seg = {}, kx = nil}
function H.build()
  H.on = true
  for i = 1, #CFG.SPEEDS do
    P.take(W.cx, (W.gy or 0) + CFG.BAR_UP, {0.2, 0.2, 0.22}, function(e)
      if not e then return end
      P.size(e, 0.6, 0.35) A.e(e, "order", 40)
      H.seg[i] = e H.dirty = true
    end)
  end
  P.take(W.cx, (W.gy or 0) + CFG.BAR_UP, {1, 1, 1}, function(e)
    if not e then return end
    P.size(e, 0.45, 0.8) A.e(e, "order", 41)
    A.e(e, "freeze", false)                      -- so a finger can drag it
    H.knob = e
  end)
end
function H.setLevel(i) i = U.clamp(i, 1, #CFG.SPEEDS) H.lv = i W.speed = CFG.SPEEDS[i] H.dirty = true end
function H.place()
  local x, y = xy(A.m("campos"))
  if x then
    local h = A.m("camsize")
    if type(h) ~= "number" or h < 2 or h > 60 then h = CFG.BAR_UP + 1 end
    return x, y + h - 1.2
  end
  return W.cx, (W.gy or 0) + CFG.BAR_UP
end
function H.tick(dt)
  -- inputs from normal chips, buttons and levers
  local v = num("speed")
  if v ~= (H.v or 0) then
    H.v = v
    if v > 0 then
      local b = 1
      for i, s in ipairs(CFG.SPEEDS) do if abs(s - v) < abs(CFG.SPEEDS[b] - v) then b = i end end
      H.setLevel(b)
      W.speed = U.clamp(v, 0, CFG.SPEEDS[#CFG.SPEEDS])
    end
  end
  local f, s = num("faster") > 0, num("slower") > 0
  if f and not H.f then H.setLevel(H.lv + 1) end
  if s and not H.s then H.setLevel(H.lv - 1) end
  H.f, H.s = f, s
  if not H.on then return end
  local cx, cy = H.place()
  local n = #CFG.SPEEDS
  local gap = W.fancy and 0.68 or W.bs * 1.05
  local x0 = cx - (n - 1) / 2 * gap
  if H.dirty or cx ~= H.cx or cy ~= H.cy then
    for i = 1, n do
      local e = H.seg[i]
      if e and A.valid(e) then
        A.setPos(e, x0 + (i - 1) * gap, cy)
        if H.dirty then
          local k = (i - 1) / (n - 1)
          A.color(e, i <= H.lv and {0.2 + 0.8 * k, 0.85 - 0.6 * k, 0.25} or {0.2, 0.2, 0.22}, i <= H.lv and 1 or 0.6)
        end
      end
    end
    H.dirty = false
  end
  local e = H.knob
  if e and A.valid(e) then
    local x = A.pos(e)
    if H.kx and x and abs(x - H.kx) > 0.1 then   -- the player is dragging the knob
      H.drag = A.now
      H.off = U.clamp(x - x0, 0, (n - 1) * gap)
      local i = floor(H.off / gap + 0.5) + 1
      if i ~= H.lv then H.setLevel(i) end
    end
    if not H.drag or A.now - H.drag > 0.4 then H.off = (H.lv - 1) * gap H.drag = nil end
    H.kx = x0 + H.off
    A.setPos(e, H.kx, cy) A.setVel(e, 0, 0)
  end
  H.cx, H.cy = cx, cy
end

---------------------------------------------------------------- the player's voice
local ORDERS = {
  {{"peace"}, "peace"}, {{"war", "attack", "fight", "conquer"}, "war"},
  {{"build", "house", "city", "town", "country", "castle"}, "build"}, {{"food", "eat", "farm", "hungry"}, "food"},
  {{"invent", "tool", "weapon", "design", "machine", "car", "plane", "tower", "skyscraper"}, "invent"}, {{"learn", "discover", "research", "try"}, "experiment"},
  {{"explore", "search", "travel"}, "explore"}, {{"talk", "chat", "speak"}, "chat"}, {{"rest", "sleep"}, "rest"},
}
local STOP = {stop = true, ["end"] = true, no = true, never = true, dont = true, against = true}
function W.order(s)                              -- "build a city" -> build, "stop the war" -> peace
  local a, stop
  for w in s:lower():gsub("'", ""):gmatch("%a+") do
    if STOP[w] then stop = true end
    for _, o in ipairs(ORDERS) do for _, k in ipairs(o[1]) do
      if not a and (w == k or w == k .. "s" or (#k > 3 and w:sub(1, #k) == k)) then a = o[2] end
    end end
  end
  if a == "war" and stop then a = "peace" end
  return a
end
function W.hear(s)
  W.tell("The Creator: \"" .. s .. "\"")
  local a = W.order(s)
  local yes, no = 0, 0
  local y1, n1
  for _, n in ipairs(W.npcs) do
    if not n.dead then
      if n.god + rnd() * 0.6 > 0.15 then
        yes = yes + 1 y1 = y1 or n
        if a and X[a] then n.order = {a = a, t = W.t + 120} end
        M.remember(n, "voice", "the voice in the sky said \"" .. s .. "\"", 2)
      else no = no + 1 n1 = n1 or n end
    end
  end
  if y1 then W.say(y1, "yes", {q = s}, true) elseif n1 then W.say(n1, "no", {q = s}, true) end
  if yes > no then
    if a == "peace" then for _, r in pairs(W.rel) do r.op = min(1, r.op + 0.4) if r.st == "war" then W.endWar(r) break end end end
    if a == "war" and CFG.WARS then
      for _, r in pairs(W.rel) do r.op = r.op - 0.6 if r.st ~= "war" then W.declare(r, r.a, r.b, "an order from the sky") break end end
    end
  end
end

---------------------------------------------------------------- main flow
local errs = 0
local function guard(f, ...)
  local ok, e = pcall(f, ...)
  if not ok then errs = errs + 1 W.err = tostring(e) if errs <= 5 then A.log("[cube error] " .. W.err) end end
  return ok
end
function W.level()                              -- the ground is where most of the sleepers stand
  local lows = {}
  for _, b in ipairs(W.sleep) do if A.valid(b.core) then local t = {} B.attach(t, b.top) lows[#lows + 1] = t.y - t.foot end end
  table.sort(lows)
  if #lows > 0 then W.gy = lows[floor(#lows / 2) + 1] end
end
function W.fill()                                -- too few NPCs in the scene? then some more of the same kind arrive
  if W.filled then return end
  W.filled = true
  if not IT.ok then IT.step, IT.done = nil, nil IT.load() end      -- the list may not have been ready when the chip started
  W.discover()
  for i = 1, CFG.MIN_NPCS - #W.sleep do
    local side = i % 2 == 0 and 1 or -1
    W.newcomer(W.cx + side * (6 + (i % 4) * 2.2 + (i > 4 and 6 or 0)), W.gy + 1.8, function(b) if b then W.notice(b) end end)
  end
end
function W.wake()
  W.awake, W.wokeT = true, A.now
  A.log("[cube] 4/4 the wave is running, NPCs found: " .. #W.sleep .. " (" .. (A.how or "?") .. ")")
  local d = Z.read(str("load")) or Z.read(A.m("getvar", "cube_of_knowledge"))
  if d then local ok, err = pcall(Z.world, d) if not ok then A.log("could not read the save: " .. tostring(err)) end end
  W.restored = d and true or nil
  W.discover()
  for i = #W.sleep + 1, W.savedNpcs and #W.savedNpcs or 0 do          -- everyone from the save gets a body
    W.births = (W.births or 0) + 1
    local x = W.savedNpcs[i].x or W.cx
    W.newcomer(x, W.groundAt(x) + 1.6, function(b)
      W.births = W.births - 1
      if b then W.notice(b) end
    end)
  end
  W.seedNodes()
  H.build()
  H.setLevel(3)
  W.tell(d and "The minds have returned. Everyone remembers the past." or "The crystal burst into light! A wave of knowledge races across the world, and everyone it touches begins to think.", true)
end
function W.setup()
  if W.ready then return end
  W.ready = true
  for k, v in pairs(try(function() return CUBE_CFG end) or {}) do if CFG[k] ~= nil then CFG[k] = v end end      -- settings from the main chip
  A.tplKey = {}
  IT.load()
  local b = try(IN.block)
  local be = A.wrap(b)
  if be then A.tpl.block = {id = b, e = be} A.tplKey[A.key(be)] = true end
  local raw = try(IN.items)
  if type(raw) == "table" then
    for i = 1, #raw do
      local e = A.wrap(raw[i])
      if e then
        local k = A.classify(A.name(e))
        A.tplKey[A.key(e)] = true
        if k and MATERIAL[k] or not k then if not A.tpl.block then A.tpl.block = {id = raw[i], e = e} end
        elseif not A.tpl[k] then A.tpl[k] = {id = raw[i], e = e} end
      end
    end
  end
  local cube = A.wrap(try(IN.cube))
  local x, y
  if cube then x, y = A.pos(cube)
  else
    x, y = xy(A.m("chippos"))
    if not x then local c = A.wrap(A.m("chipent")) if c then x, y = A.pos(c) end end
    if not x then x, y = xy(A.m("campos")) end
  end
  W.cx, W.gy = x or 0, (y or 1) - 0.5
  if cube then
    A.tplKey[A.key(cube)] = true
    A.mine[A.key(cube)] = true
    A.seed(try(IN.cube))
    y = y + 1.4                                   -- the crystal floats above the ground, the object is hidden inside it
    A.setPos(cube, x, y) A.e(cube, "freeze", true)
    Q.e, Q.own, Q.x, Q.y = cube, false, x, y
    A.color(cube, {1, 1, 1}, 0)
  else Q.x, Q.y = W.cx, W.gy + 2.4 end
  Q.st, Q.t = "ready", 0
  A.log("[cube] 1/4 the code is running, " .. #IT.names .. " objects known. Activate the chip or move the crystal")
end
function W.settle(dt)                            -- new wanderers arrive when few people are left
  local alive = 0
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then alive = alive + 1
    elseif A.now - n.deadT > 25 then
      if n.own or not A.valid(n.root) then if A.valid(n.root) then B.destroy(n) end remove(W.npcs, i) end
    end
  end
  W.alive = alive
  W.wander = (W.wander or 0) + dt
  if CFG.MIN_NPCS > 0 and alive + (W.births or 0) < CFG.MIN_NPCS and W.wander > (alive < 4 and 40 or 100) then
    W.wander = 0
    W.births = (W.births or 0) + 1
    W.newcomer(W.cx + (rnd() - 0.5) * 30, W.groundAt(W.cx) + 1.8, function(b)
      W.births = W.births - 1
      if b then for q in pairs(b.keys) do W.seen[q] = true end end
      local n = b and W.awaken(b.top)
      if n then W.tell("A wanderer arrived from far away: " .. n.name .. ".") end
    end)
  end
end
function W.step(dt)                              -- one step of the simulation
  W.t = W.t + dt
  W.sub = dt
  for _, n in ipairs(W.npcs) do
    if not n.dead and not guard(X.step, n, dt) then n.job, n.goal = nil, nil end   -- one NPC's error must not affect the others
  end
  W.growNodes(dt)
  RB.step(dt)
  for i = #W.towns, 1, -1 do S.tick(W.towns[i], dt) end
  W.dipT = (W.dipT or 0) + dt
  if W.dipT > 12 then W.dipT = 0 W.diplomacy() end
  W.settle(dt)
end
function W.tick(dt)
  W.rouse()
  for i = #W.npcs, 1, -1 do
    local n = W.npcs[i]
    if not n.dead then
      if not B.read(n) then
        n.vanish = (n.vanish or 0) + 1
        if n.vanish > 2 then
          n.dead, n.deadT = true, A.now - 99
          if n.home then n.home.pop = n.home.pop - 1 end
          W.tell(n.name .. " suddenly vanished.")
          for _, o in ipairs(W.npcs) do if not o.dead and abs(o.x - n.x) < 12 then M.remember(o, "loss", n.name .. " vanished before my eyes", 4, n.name) o.god = o.god - 0.1 end end
        end
      end
      if n.flash then
        n.flash = n.flash - dt
        if n.flash <= 0 then n.flash = nil B.tint(n, n.home and U.shade(W.colorOf(n.home), 0.55) or {1, 1, 1})
        else B.tint(n, {1, 0.95, 0.6 + 0.4 * sin(A.now * 20)}) end
      end
      if n.reply and A.now > n.reply.t then local r = n.reply n.reply = nil W.say(n, r.k, r.v, true) end
    end
  end
  if W.speed > 0 then
    local total = dt * W.speed
    local k = max(1, math.ceil(total / 0.5))
    for _ = 1, k do W.step(total / k) end
  end
  for _, n in ipairs(W.npcs) do if not n.dead then B.drive(n, dt) end end
  FX.tick(dt)
  S.anim(dt)
  RB.draw()
  P.sweep()
  if A.now - (W.scanT or -9) > 3 then W.scanT = A.now W.discover() W.fixNodes() W.fixTowns() end
  if A.now - (W.saveT or A.now) > CFG.AUTOSAVE then W.saveT = A.now Z.save() end
  W.saveT = W.saveT or A.now
  if not W.debug and W.wokeT and A.now - W.wokeT > 15 then
    local kinds = {}
    for k in pairs(A.kinds or {}) do kinds[#kinds + 1] = k end
    table.sort(kinds)
    W.debug = "NPCs: " .. #W.npcs .. " (" .. concat(kinds, ", ") .. "), found by " .. (A.how or "?") .. ", walking by " ..
      (W.wayKnown and B.WAYS[W.way] or "?") .. " | OBJECTS: " .. IT.report() .. " | " .. A.report() .. (W.err and " | ERROR: " .. W.err or "")
    A.log("[bridge] " .. W.debug)
  end
  local say = str("say")
  if say ~= (W.lastHeard or "") then W.lastHeard = say if #say > 0 then W.hear(say) end end
end
function W.fixNodes()                            -- put resources on the ground as the terrain is learned
  for _, nd in ipairs(W.nodes) do
    local g = W.ground[floor(nd.x / 3)]
    if g and not nd.loose and abs(g - (nd.gy or W.gy or 0)) > 0.25 then
      nd.gy = g
      for _, sl in ipairs(nd.ents) do sl.y = g + sl.dy if sl.e then A.setPos(sl.e, sl.x, sl.y) end end
    end
  end
end
function W.fixTowns()                            -- buildings too
  local function fit(b)
    local g = b.g and W.ground[floor((b.x + b.w / 2) / 3)]
    if not g or abs(g - b.g) < 0.2 then return end
    for _, sl in ipairs(b.blocks) do
      sl.y = sl.y + g - b.g
      if sl.py then sl.py = sl.py + g - b.g end
      if sl.e and A.valid(sl.e) then A.setPos(sl.e, sl.x, sl.y) end
    end
    b.g = g
  end
  for _, s in ipairs(W.towns) do
    for _, b in ipairs(s.blds) do fit(b) end
    if s.project then fit(s.project) end
  end
end
function W.status()
  local iq, c = 0, 0
  for _, n in ipairs(W.npcs) do if not n.dead then iq = iq + M.iq(n) c = c + 1 end end
  iq = c > 0 and floor(iq / c) or 0
  return c, iq
end
local function emit()
  outputs.string.chat = W.chat
  outputs.string.event = W.event
  outputs.string.save = W.save or ""
  outputs.string.debug = W.debug or ""
  local c, iq, wars = 0, 0, 0
  if W.awake then
    if A.now - (W.statT or -9) > 0.5 then W.statT = A.now W.s1, W.s2 = W.status() end
    c, iq = W.s1, W.s2
    for _, r in pairs(W.rel) do if r.st == "war" then wars = wars + 1 end end
    outputs.string.status = "x" .. W.speed .. " | Day " .. W.day() .. " | " .. ERAS[W.era()] .. " | Population " .. c ..
      " | IQ " .. iq .. " | Towns " .. #W.towns .. " | Countries " .. #W.nations .. (wars > 0 and " | WAR" or "")
  else outputs.string.status = "The Crystal of Knowledge is waiting: interact with it" end
  outputs.num.speed_now = W.speed
  outputs.num.population = c
  outputs.num.iq = iq
  outputs.num.nations = #W.nations
  outputs.num.wars = wars
end

---------------------------------------------------------------- functions the game calls
function OnInit()
  pcall(function() math.randomseed(os.time()) end)
  guard(W.setup)
end
function OnTick()
  local dt = A.clock()
  if not W.ready then guard(W.setup) end
  guard(IT.work)
  guard(A.pump)
  guard(A.look, W.awake and 25 or 80)
  guard(Q.tick, dt)
  guard(BL.tick, dt)
  if W.awake then guard(H.tick, dt) guard(W.tick, dt) end
  guard(emit)
end
function OnActivated()
  if A.ticks < 10 then return end                -- ignore the first signal while the chip starts
  if W.awake then H.setLevel(H.lv % #CFG.SPEEDS + 1) else Q.go() end
end
function OnDeactivated() guard(Z.save) end
function OnSpawned(requestId, entities) guard(A.onSpawned, requestId, entities) end
function OnDestroy() guard(Z.save) end
try(function() CUBE_TEST(W, M, CFG, P, {D = D, TL = TL, NL = NL, K = K, S = S, FX = FX, A = A, VH = VH, ST = ST, RB = RB, GD = GD, B = B, X = X, Q = Q, CR = CR, BL = BL, IT = IT}) end)       -- only for the test scene; does nothing in the game
