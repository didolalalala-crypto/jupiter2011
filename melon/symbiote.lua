-- =====================================================================
--  BLACK SYMBIOTE  v14  -  paste this whole text at the END of the Lua
--  Chip's example code and press the save (disk) button.
--
--  Every tick stays under the chip's instruction limit (1000 by default),
--  and no piece of the symbiote ever collides with anything: it cannot
--  push people, get stuck or be grabbed.
--
--  SMOOTHER ANIMATION: raise the instruction limit in the chip's SETTINGS
--  and write the same number after LIMIT below. Never write a number
--  higher than the one in SETTINGS.
--
--  What happens:
--   JAR      a small, eyeless black liquid with eight arms, in a glass jar
--   FREE     break the jar: it crawls to the nearest person
--   ENTER    two arms reach into the body and leave a module (syringe)
--            there, then the liquid flows in. The host's eyes glow white
--   MONSTER  when hungry it covers the host layer by layer and grows 1.5x:
--            hunts, leaps, webs, pulls with tendrils, bites heads off
--   FIRE     arms tremble, it slows down and slowly melts; a host shakes
--            and the symbiote leaves the body
--   NOISE    the host covers its ears; after a while it leaves the body
--   OUTSIDE  after leaving it lies still and shivers, then hunts again
--
--  If it finds nobody: draw a wire from a person to the chip's "target"
--  input. That person becomes the first host.
-- =====================================================================
local function BLACK_SYMBIOTE()

local LIMIT = 1000          -- the instruction limit set in the chip's SETTINGS

local GROW      = 1.5       -- the monster is this many times taller than the host
local CRAWL     = 1.5       -- speed of the liquid (units per second)
local WALK      = 1.7       -- speed of the monster
local HUNGER    = 0.05      -- hunger per second inside a body (1 = starving)
local MONSTER_T = 40        -- longest time as the monster, seconds
local MELT_T    = 9         -- seconds to melt when it burns
local NOISE_R   = 3         -- a noisy object this close hurts
local SWITCH    = 0.05      -- chance every 15 s to move to another body

-- ============================ GAME CALLS =============================
local RAW = __entity_raw
-- without the direct calls everything goes through Entity(id): about five
-- times the instructions, so the chip needs a limit of 5000
local SLOW = (RAW == nil) and 5 or 1
local function api(k)
  local f = RAW and RAW[k]
  if f then return f end
  local known = {}
  return function(id, a, b, c, d)
    local m = known[id]
    if m == nil then
      local e = Entity(id)
      m = e and e[k]
      if m == nil then return end
      known[id] = m
    end
    return m(nil, a, b, c, d)
  end
end
local SP, SA, SS, GP = api("setPosition"), api("setAngle"), api("setScale"), api("getPosition")
local VIS, COL, FRZ = api("setVisible"), api("setColor"), api("freeze")
local HIT, GRAV, DRAG = api("setCollisionEnabled"), api("setGravityScale"), api("setDraggable")
local SV, FORCE, MASS = api("setVelocity"), api("addForce"), api("getMass")
local VALID, HP, NAME = api("isValid"), api("getHealth"), api("getName")
local KIDS, ROOT, BOUNDS = api("getChildren"), api("getRoot"), api("getFullBounds")
local FIRE, TEMP, DEL = api("isOnFire"), api("getTemperature"), api("delete")

local sin, cos, abs, sqrt, rnd, floor = math.sin, math.cos, math.abs, math.sqrt, math.random, math.floor
local atan2 = math.atan2 or math.atan
local pi = math.pi
local DEG = 180 / pi

local function isok(id)
  if id == nil or id == 0 then return false end
  local v = VALID(id)
  return v == 1 or v == true
end
local function idOf(e) if type(e) == "table" then return e._id end return e end
local function unit(v) if v < 0 then return 0 elseif v > 1 then return 1 end return v end
local function smooth(v) if v < 0 then return 0 elseif v > 1 then return 1 end return v * v * (3 - 2 * v) end
local function log(s) print("[symbiote] " .. s) end

-- ============================ STATE ==================================
local BUDGET = LIMIT * 0.84 / SLOW     -- what one tick may use (the rest is reserve)
local now, dt, tick, left = 0, 0, 0, 0
local st, stT = "boot", 0                       -- state, seconds in it
local px, py, dir = 0, 0, 1                     -- where it is (py = ground), facing
local message = "starting"

local PIECES = 57
local made = 0
local cls = {}                                  -- what an object is: 0 ignore, 1 thing, 2 noisy
local mine, wait = {}, {}                       -- our own objects, open spawn requests
local asked, failed = 0, 0
local jar, jx, jy, jw, jh = 0, 0, 0, 0.22, 0.3
local module = 0

local people, byRoot, todo = {}, {}, {}         -- known people; not yet examined
local target, best, bestS, ei = nil, nil, 99, 0 -- who it wants
local host, avoid, avoidT = nil, nil, 0
local heat, loud, burnT, earT = 0, 0, 0, 0
local hunger, meals = 0.35, 0

local function go(s)
  if s == st then return end
  log(st .. " -> " .. s)
  st, stT = s, 0
end

-- ============================ WORK QUEUE =============================
-- anything that touches many objects is cut into small operations; each
-- one costs at most OP instructions
local OP = 175
local later, runQueue
do
local Qf, Qa, Qb, Qc, Qd, Qe, qh, qt = {}, {}, {}, {}, {}, {}, 1, 0
function later(f, a, b, c, d, e)
  qt = qt + 1
  Qf[qt], Qa[qt], Qb[qt], Qc[qt], Qd[qt], Qe[qt] = f, a, b, c, d, e
end
function runQueue()
  while qh <= qt and left > OP do
    left = left - OP
    local i = qh
    qh = i + 1
    Qf[i](Qa[i], Qb[i], Qc[i], Qd[i], Qe[i])
  end
  if qh > qt then qh, qt = 1, 0 end
end
end

-- list: the pieces of a form, i..j of them
local function show(list, i, j, v)
  local k = i + 15
  if k < j then later(show, list, k + 1, j, v) else k = j end
  for n = i, k do VIS(list[n], v) end
end
local function paint(list, i, j, c)
  local k = i + 9
  if k < j then later(paint, list, k + 1, j, c) else k = j end
  local r, g, b = c[1], c[2], c[3]
  for n = i, k do COL(list[n], r, g, b, 1) end
end
local BLACK, SHEEN = { 0.02, 0.02, 0.03 }, { 0.06, 0.06, 0.08 }
local WHITE, CLAW, FLESH, TONGUE = { 1, 1, 1 }, { 0.62, 0.62, 0.68 }, { 0.22, 0.02, 0.04 }, { 0.75, 0.1, 0.16 }

-- ============================ DRAWING ================================
-- The pose is worked out in memory, relative to where it stands (QX, QY).
-- Then the whole body is put in place at once, so it never comes apart
-- while it moves, however few instructions the chip allows.
local MID, JID = {}, {}                         -- pieces of the monster, of the liquid
local ID = JID                                  -- the form it has now
local QX, QY = {}, {}
local BALL = 7.8125                             -- a ball is 0.128 wide at scale 1
local bx, by, bd = 0, 0, 1                      -- where it was put last, facing
local shakeM = 0

-- a bar between two points (a bar is 0.4 long at scale 1)
local function bar(n, x1, y1, x2, y2, w)
  local id, dx, dy = ID[n], x2 - x1, y2 - y1
  QX[n], QY[n] = (x1 + x2) * 0.5, (y1 + y2) * 0.5
  SS(id, (sqrt(dx * dx + dy * dy) + w * 0.5) * 2.5, w * 2.5)
  SA(id, atan2(dy, dx) * DEG)
end
-- the same for a bar whose size stays as it is
local function bone(n, x1, y1, x2, y2)
  QX[n], QY[n] = (x1 + x2) * 0.5, (y1 + y2) * 0.5
  SA(ID[n], atan2(y2 - y1, x2 - x1) * DEG)
end
local function put(i, j, x, y)                  -- puts pieces i..j in place
  local sp, id, qx, qy = SP, ID, QX, QY
  for n = i, j do sp(id[n], x + qx[n], y + qy[n]) end
end

-- a frame is a list of small jobs; as many run per tick as fit
local turning = false
local draw, setJobs
local half = false                              -- only the upper body is in place yet
do
local JF, JA, JC, jn, ji = {}, {}, {}, 0, 1
local onTurn = nil
function draw()
  local n = 0
  while n < jn do
    local c = JC[ji]
    if c > left then return end
    left = left - c
    if ji == 1 then
      turning = bd ~= dir
      if turning then
        bd = dir
        if onTurn then onTurn() end
      end
    end
    JF[ji](JA[ji])
    ji = ji + 1
    if ji > jn then ji = 1 end
    n = n + 1
  end
end
function setJobs(f, a, c, turnf)
  JF, JA, JC, jn, ji, onTurn = f, a, c, #f, 1, turnf
end
end

-- ============================ PEOPLE =================================
local peopleJob, eyeJob, scanJob, senseJob, searching
local findAll = (RAW and RAW.findAll) or (entity and entity.findAll)
do
-- The game's own codes for living characters: the same in every language
local LIVING = { "living_melon", "living_pumpkin", "living_corn", "living_apple",
  "living_tomato", "living_cactus", "living_dragon_fruit", "living_robot", "living_coral" }
local li, rounds, codes = 0, 0, false

local function addPerson(root, src)
  local P = { root = root, kids = {}, set = {}, src = { src }, si = 1, ki = 1,
    att = 0, anger = 0, x = 0, y = 0, gy = 0, fh = 0.04, H = 1.35, ready = false }
  byRoot[root] = P
  todo[#todo + 1] = P
  return P
end

-- learns what one body part is
local function examine(P, id)
  if id == nil or P.set[id] then return end
  P.set[id], cls[id] = true, 0
  P.kids[#P.kids + 1] = id
  local _, y = GP(id)
  if P.low == nil or y < P.low then P.low, P.lowId = y, id end
  if P.high == nil or y > P.high then P.high, P.highId = y, id end
  local s = string.lower(NAME(id) or "")
  local find = string.find
  if find(s, "head", 1, true) then P.head = P.head or id
  elseif find(s, "middle", 1, true) then P.torso = id
  elseif find(s, "upperb", 1, true) then P.chest = id
  elseif find(s, "foot", 1, true) then P.foot = P.foot or id
  elseif find(s, "hand", 1, true) then
    if P.h1 then P.h2 = id else P.h1 = id end
  end
  local more = KIDS(id)
  if type(more) == "table" and more[1] ~= nil then P.src[#P.src + 1] = more end
end

local function finish(P)
  local k = P.kids
  P.torso = P.torso or P.chest or k[3] or k[1] or P.root
  P.head = P.head or P.highId or P.root
  P.foot = P.foot or (#k > 5 and P.lowId) or nil
  local x, y = GP(P.torso)
  P.x, P.y = x, y
  local _, hy = GP(P.head)
  if P.foot then
    local _, fy = GP(P.foot)
    local _, b1 = BOUNDS(P.foot)
    if type(b1) == "number" and fy - b1 > 0 and fy - b1 < 0.3 then P.fh = fy - b1 end
    P.gy = fy - P.fh
  else
    P.foot, P.fh = P.torso, 0.75
    local _, b1 = BOUNDS(P.root)
    if type(b1) == "number" and y - b1 > 0.2 and y - b1 < 1.5 then P.fh = y - b1 end
    P.gy = y - P.fh
  end
  local h = hy - P.gy + 0.12
  if h > 0.7 and h < 2.5 then P.H = h end
  local hp = HP(P.head)
  P.hp0 = type(hp) == "number" and hp or 0
  P.ready, P.src, P.set = true, nil, nil
  people[#people + 1] = P
  log("person " .. #people .. ": " .. tostring(NAME(P.root)) .. ", " .. #k .. " parts")
end

-- one small step: examine a new person, or ask for one kind of people
function peopleJob()
  local P = todo[#todo]
  if P then
    if not isok(P.root) then todo[#todo] = nil byRoot[P.root] = nil return end
    if P.src[1] == nil then P.src[1] = KIDS(P.root) or {} end
    for _ = 1, 2 do
      local list = P.src[P.si]
      if list == nil then
        todo[#todo] = nil
        finish(P)
        return
      end
      local id = idOf(list[P.ki])
      if id == nil then
        P.si, P.ki = P.si + 1, 1
      else
        P.ki = P.ki + 1
        local take = true
        if P.loose then                           -- separate limbs: only those close by
          local x, y = GP(P.root)
          local x2, y2 = GP(id)
          take = abs(x - x2) < 0.6 and abs(y - y2) < 1.1
        end
        if take then examine(P, id) end
      end
    end
    return
  end
  li = li + 1
  if li > #LIVING then
    li, rounds = 1, rounds + 1
    -- a person wired to the chip's "target" input always counts
    local e = inputs and inputs.entity
    local w = e and e.target
    if type(w) == "number" and w ~= 0 and isok(w) then
      local r = ROOT(w)
      if r == nil or r == 0 then r = w end
      if not byRoot[r] and not mine[r] then addPerson(r).wired = true end
    end
  end
  if findAll == nil then rounds = rounds + 1 return end
  local ids = findAll(LIVING[li])
  if type(ids) ~= "table" then return end
  for i = 1, 14 do
    local r = idOf(ids[i])
    if r == nil then return end
    codes = true
    if byRoot[r] == nil then addPerson(r) end
  end
end

-- still finding out who is there?
function searching() return rounds == 0 or todo[1] ~= nil end

-- looks at one person per call: where they are, whether they are seen,
-- how much attention and anger they draw. After a round the most
-- interesting one becomes the target
function eyeJob()
  ei = ei + 1
  local P = people[ei]
  if P == nil then
    ei = 0
    target, best, bestS = best, nil, 99
    return
  end
  if not isok(P.torso) then
    byRoot[P.root] = nil
    people[ei] = people[#people]
    people[#people] = nil
    if target == P then target = nil end
    P.gone = true
    return
  end
  local x, y = GP(P.torso)
  local _, fy = GP(P.foot)
  P.x, P.y, P.gy = x, y, fy - P.fh
  if P.hp0 > 0 and not P.dead then
    local hp = HP(P.head)
    if type(hp) == "number" and hp <= 0 then P.dead = true end
  end
  if P.dead or P == host or P.held or (P == avoid and now < avoidT) then return end
  local dx = x - px
  local d = abs(dx) + abs(y - py - 0.8) * 0.4
  -- it sees what is in front of it; behind its back it only hears close ones
  if d < 2.5 or (dx * dir > 0 and d < 16) then P.att = unit(P.att + 0.3)
  else P.att = unit(P.att - 0.08) end
  if d > 18 and not P.wired then return end
  local s = d - P.att * 3 - P.anger * 3
  if P.wired then s = s - 20 end
  if P == target then s = s - 1 end
  if s < bestS then best, bestS = P, s end
end

-- ============================ SURROUNDINGS ===========================
-- walks through all objects a few at a time: burning things, noisy
-- things, and people the codes above did not find
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "guitar",
                "piano", "xylophone", "flute", "synthes" }
local all, ai = nil, 1
local byName = {}
local fires, noises, nf, nn = {}, {}, {}, {}
local count, loose, mids = {}, {}, {}

local function classify(id)                       -- the kind, and what finding out cost
  local r = ROOT(id)
  if byRoot[id] or (r and byRoot[r]) then return 0, 25 end
  local name = NAME(id) or ""
  local k = byName[name]
  if k then return k, 35 end
  local s = string.lower(name)
  for i = 1, #NOISY do
    if string.find(s, NOISY[i], 1, true) then byName[name] = 2 return 2, 160 end
  end
  byName[name] = 1
  return 1, 160
end

local function snapshot()
  all = entity.all()
  if type(all) ~= "table" then all = {} end
  ai = 1
end

-- only when the codes find nobody: looks for bodies by their parts. Ten or
-- more parts under one root are a body, whatever they are called
local done, hunts = {}, false
local function huntJob()
  if all == nil then snapshot() return end
  for _ = 1, 5 do
    local id = idOf(all[ai])
    if id == nil then
      all = nil
      local m = mids[#mids]
      if m then                                   -- bodies made of separate limbs
        mids[#mids] = nil
        local P = addPerson(m, loose)
        P.loose, P.torso = true, m
      end
      return
    end
    ai = ai + 1
    if not done[id] and not mine[id] then
      done[id] = true
      local r = ROOT(id)
      if r and r ~= id and r ~= 0 then
        local c = (count[r] or 0) + 1
        count[r] = c
        if c == 10 and not byRoot[r] and not mine[r] then
          log("found a body by its parts: " .. tostring(NAME(r)))
          addPerson(r)
          return
        end
      else
        local s = string.lower(NAME(id) or "")
        if s == "middlebody" then mids[#mids + 1] = id
        else loose[#loose + 1] = id end
      end
    end
  end
end

function scanJob()
  if hunts or (rounds > 0 and not codes and #people == 0) then huntJob() if all == nil then hunts = false end return end
  if all == nil then snapshot() return end
  local room = 190
  while room > 0 do
    local id = idOf(all[ai])
    if id == nil then
      all, fires, noises, nf, nn = nil, nf, nn, {}, {}
      hunts = not codes and not hunts               -- take turns with the body search
      return
    end
    local c = cls[id]
    if c == nil then
      if room < 150 then return end               -- a new object needs some room
      local cost
      c, cost = classify(id)
      cls[id] = c
      room = room - cost
    end
    ai = ai + 1
    room = room - 24
    if c == 1 then
      local f = FIRE(id)
      if (f == 1 or f == true) and #nf < 12 then nf[#nf + 1] = id end
    elseif c == 2 and #nn < 6 then
      nn[#nn + 1] = id
    end
  end
end

-- how hot and how loud it is where the symbiote is
local fi = 0
function senseJob()
  fi = 1 - fi
  if fi == 0 then
    local h = 0
    for i = 1, #fires do
      local x, y = GP(fires[i])
      if x then
        local d = abs(x - px) + abs(y - py - 0.2) * 0.5
        d = 1 - (d - 0.5) / 2.5
        if d > h then h = d end
      end
    end
    if host and st ~= "enter" then
      local f = FIRE(host.torso)
      if f == 1 or f == true then h = 1 end
      local t = TEMP(host.torso)
      if type(t) == "number" and t > 80 and h < 0.7 then h = 0.7 end
    end
    heat = unit(h)
  else
    local l = 0
    for i = 1, #noises do
      local x, y = GP(noises[i])
      if x and abs(x - px) + abs(y - py) * 0.5 < NOISE_R then l = 1 end
    end
    loud = l
  end
end
end

-- ============================ THE LIQUID =============================
-- a small body and eight arms that carry most of its mass; no eyes.
-- Pieces: 1-4 the body, then three bars and a joint for every arm
local js, melt = 0.5, 1                 -- size (0.5 in the jar, 1 outside), what fire left of it
local pose = "idle"                     -- idle, crawl, jar, flat
local tipX, tipY, reach, grab = 0, 0, 0, 0      -- arms 1..grab stretch to this point
local armData, wearJelly, hideJelly
do
local ACX, ASY, AL, AS
function armData()
  ACX = { 0.96, 0.82, 0.50, 0.17, -0.20, -0.55, -0.85, -0.97 }   -- which way each arm points
  ASY = { 0.20, 0.57, 0.86, 0.98, 0.97, 0.83, 0.52, 0.18 }
  AL  = { 0.36, 0.30, 0.34, 0.26, 0.31, 0.27, 0.33, 0.38 }       -- length
  AS  = { 2.3, 1.7, 2.6, 1.9, 2.2, 1.5, 2.5, 1.8 }               -- rhythm
end

local function body()
  local r = js * melt
  local w = sin(now * 3.1) * 0.12
  if r < 0.05 then r = 0.05 end
  local a, b = r * (1 + w), r * (1 - w)
  local id, k = ID, BALL * r
  QX[1], QY[1] = 0, 0.055 * b
  SS(id[1], 0.22 * BALL * a, 0.13 * BALL * b)
  QX[2], QY[2] = -0.08 * a, 0.035 * r
  SS(id[2], 0.15 * k, 0.085 * k)
  QX[3], QY[3] = 0.08 * a, 0.035 * r
  SS(id[3], 0.15 * k, 0.085 * k)
  QX[4], QY[4] = sin(now * 1.7) * 0.03 * r, 0.1 * b
  SS(id[4], 0.12 * k, 0.1 * k)
end

local function jArm(i)
  local r = js * melt
  local w = sin(now * AS[i] + i * 2.1)
  local c, s = ACX[i] * bd, ASY[i]
  local ax, ay = c * 0.08 * r, (0.03 + s * 0.06) * r
  local len = AL[i] * r
  local ex, ey, cx, cy
  if i <= grab then
    -- stretching into a body
    local f = reach
    ex, ey = ax + (tipX - px - ax) * f, ay + (tipY - py + (i % 3 - 1) * 0.07 - ay) * f
    cx, cy = (ax + ex) * 0.5 + w * 0.05, (ay + ey) * 0.5 + (0.08 + i % 2 * 0.1) * r + w * 0.05
  elseif pose == "crawl" and i < 4 then
    -- the front arms swing ahead, slap down and pull
    local p = (now * 2.2 + i * 0.37) % 1
    local out = (p < 0.5) and p * 2 or 2 - p * 2
    local d = bd * len
    ex, ey = ax + d * (0.6 + 0.9 * out), 0.012
    if p < 0.5 then ey = ey + out * (1 - out) * 0.6 * r end
    cx, cy = ax + d * 0.55, ay + len * (0.4 + 0.3 * out)
  elseif pose == "flat" then
    -- lying on the ground
    ex, ey = ax + c * len * 1.2, 0.012 + abs(w) * 0.02
    cx, cy = ax + c * len * 0.6, 0.04 * r
  else
    -- writhing
    ex, ey = ax + (c + w * 0.35) * len, ay + (s - w * w * 0.35) * len
    cx, cy = ax + (c * 0.5 - w * 0.35) * len, ay + s * len * 0.7
  end
  if heat > 0.05 or pose == "flat" then           -- trembling
    local q = heat * 0.09 + 0.012
    ex, ey = ex + (rnd() - 0.5) * q, ey + (rnd() - 0.5) * q - heat * 0.03
    cx = cx + (rnd() - 0.5) * q
  elseif pose == "jar" then                       -- the glass holds it
    local m = jw * 0.4
    if ex > m then ex = m elseif ex < -m then ex = -m end
    if cx > m then cx = m elseif cx < -m then cx = -m end
  end
  -- two points along the curve
  local ux, uy = ax * 0.444 + cx * 0.444 + ex * 0.112, ay * 0.444 + cy * 0.444 + ey * 0.112
  local vx, vy = ax * 0.112 + cx * 0.444 + ex * 0.444, ay * 0.112 + cy * 0.444 + ey * 0.444
  local k = i * 4
  local w1 = 0.085 * r
  bar(k + 1, ax, ay, ux, uy, w1)
  bar(k + 2, ux, uy, vx, vy, 0.06 * r)
  bar(k + 3, vx, vy, ex, ey, 0.032 * r)
  QX[k + 4], QY[k + 4] = ux, uy
  SS(ID[k + 4], w1 * BALL, w1 * BALL)
end

local function place(last)
  if turning and not last then return end
  bx, by = px, py
  put(1, 36, px, py)
end

function wearJelly()
  ID = JID
  for n = 1, 36 do QX[n], QY[n] = 0, 0 end
  later(paint, MID, 1, 8, BLACK)
  later(paint, MID, 26, 28, BLACK)                -- claws become arms
  later(paint, MID, 33, 35, BLACK)
  later(show, JID, 1, 36, true)
  local J, K = jArm, 236
  setJobs({ body, J, J, J, J, place, body, J, J, J, J, place }, { 0, 1, 5, 3, 7, false, 0, 2, 6, 4, 8, true },
          { 82, K, K, K, K, 330, 82, K, K, K, K, 330 })
end
function hideJelly()
  later(show, JID, 1, 36, false)
end
end

-- ============================ HELD BODIES ============================
-- a body the symbiote holds (its host while it is the monster, or a
-- victim): frozen, and moved as a whole, a few parts per tick
local function newHold(P) return { P = P, id = {}, ox = {}, oy = {}, n = 0, i = 1, x = P.x, y = P.y } end
local function take(H, k)                 -- queue operation: takes 4 parts
  local P = H.P
  if H.off then return end
  local kids = P.kids
  local list = (#kids > 0) and kids or { P.torso }
  local tx, ty = H.tx, H.ty
  if tx == nil then
    tx, ty = GP(P.torso)
    H.tx, H.ty = tx, ty
  end
  for i = k, k + 3 do
    local id = list[i]
    if id == nil then H.full = true return end
    local x, y = GP(id)
    FRZ(id, true)
    HIT(id, false)
    local n = H.n + 1
    H.id[n], H.ox[n], H.oy[n], H.n = id, x - tx, y - ty, n
  end
  later(take, H, k + 4)
end
local function hold(P)
  local H = newHold(P)
  later(take, H, 1)
  return H
end
local function carry(H, x, y, m)          -- moves up to m parts
  local n = H.n
  if n == 0 then return end
  local ids, ox, oy, i = H.id, H.ox, H.oy, H.i
  if m > n then m = n end
  for _ = 1, m do
    if i > n then i = 1 end
    SP(ids[i], x + ox[i], y + oy[i])
    i = i + 1
  end
  H.i = i
end
local function free(H, k, vx, vy)         -- queue operation: lets 8 parts go
  H.off = true
  for i = k, k + 7 do
    local id = H.id[i]
    if id == nil then
      if vx and isok(H.P.torso) then SV(H.P.torso, vx, vy or 0) end
      return
    end
    FRZ(id, false)
    HIT(id, true)
  end
  later(free, H, k + 8, vx, vy)
end
local function hideParts(H, k, v)         -- queue operation
  for i = k, k + 9 do
    local id = H.id[i]
    if id == nil then return end
    VIS(id, v)
  end
  later(hideParts, H, k + 10, v)
end

-- ============================ THE MONSTER ============================
-- All numbers are parts of its height; x forward, y up. Pieces:
--  1-8 trunk   9 crest  10 head  11-12 eyes  13-16 upper teeth  17 mouth
--  18 jaw  19-21 lower teeth  22-28 back arm  29-35 front arm
--  36-39 back leg  40-43 front leg  44-55 four tendrils  56-57 tongue
-- (an arm: two bones, elbow, hand, three claws; a leg: two bones, knee, foot)
local M = 1.35                            -- its height now
local mt = 0                              -- how far it has grown (seconds of the transformation)
local MORPH = 6.2
local headX, headY, open = 0, 0, 0        -- head offset and how far the mouth is open
local gait, moving = 0, 0                 -- walking phase
local hand = {}                           -- where each hand should be, nil = swinging
local tend = {}                           -- tendril targets: { x, y, reach }
local rigData, layers, wearMonster, wearEyes, hideMonster, fullGrown, airborne, grownJobs
do
local RX, RY, RW, RH, T0
function rigData()
  --      pelvis belly chest  back   pecs   shB    shF    neck | crest head  | eyes  .     | upper teeth                | mouth  jaw  | lower teeth
  RX = { 0,     0.01, 0.03, -0.05, 0.08, -0.13,  0.14,  0.06,  0.06, 0.10,  0.161, 0.049, 0.092, 0.124, 0.156, 0.188,  0.140, 0.125, 0.108, 0.140, 0.172 }
  RY = { 0.43,  0.53, 0.68,  0.67, 0.71,  0.755, 0.745, 0.80,  0.905, 0.89, 0.922, 0.922, 0.857, 0.851, 0.852, 0.858,  0.832, 0.80,  0.803, 0.800, 0.804 }
  RW = { 0.18,  0.20, 0.33,  0.27, 0.22,  0.21,  0.22,  0.16,  0.19, 0.21,  0.1, 0.1,     0, 0, 0, 0,                  0.135, 0.165, 0, 0, 0 }
  RH = { 0.15,  0.18, 0.26,  0.29, 0.17,  0.20,  0.20,  0.15,  0.16, 0.19,  0.052, 0.052, 0, 0, 0, 0,                  0.085, 0.09,  0, 0, 0 }
  T0 = { 1.1,   0.8,  1.3,   1.6,  1.8,   2.0,   2.2,   2.7,   3.1,  3.0,   0, 0,         0, 0, 0, 0,                  4.6,   4.1 }
end
local function grown(t0) return smooth((mt - t0) / 0.8) end

-- the stiff parts: where they are, and their size while it grows
local function balls(i, all_)             -- i .. i+3
  local d, m = bd * M, M
  for n = i, i + 3 do
    QX[n], QY[n] = RX[n] * d, RY[n] * m
    if n < 11 then
      local g = grown(T0[n]) * m * BALL
      SS(ID[n], RW[n] * g + 0.01, RH[n] * g + 0.01)
    end
  end
end
local function jaws()                     -- mouth, jaw and the teeth
  local d, m = bd * M, M
  local g = grown(4.8) * 0.075 * m + 0.001
  for n = 13, 21 do
    QX[n], QY[n] = RX[n] * d, RY[n] * m
    if n < 17 or n > 18 then SS(ID[n], g, g) end
  end
  g = grown(4.1) * m * BALL
  SS(ID[18], 0.165 * g + 0.01, 0.09 * g + 0.01)
end

-- the big white eyes. They are the host's glowing eyes grown big, and the
-- only thing that never changes while everything else does
local function eyes()
  local e = grown(3.4)
  local x = px + (0.105 + headX) * bd * M
  local y = py + (0.922 + headY) * M
  local gap = 0.056 * M
  if e < 1 and host then
    local hx, hy = GP(host.head)
    x, y = hx + (x - hx) * e, hy + 0.02 + (y - hy - 0.02) * e
    gap = 0.038 + (gap - 0.038) * e
  end
  local w = (0.05 + (0.1 * M - 0.05) * e) * BALL
  local h = (0.045 + (0.052 * M - 0.045) * e) * BALL
  local a, b = MID[11], MID[12]
  SP(a, x + gap, y)
  SS(a, w, h)
  SA(a, 24 * e)
  SP(b, x - gap, y)
  SS(b, w, h)
  SA(b, -24 * e)
end

-- two bones from a to c; returns the joint and the reached end
local function bend(ax, ay, cx, cy, l1, l2, side)
  local dx, dy = cx - ax, cy - ay
  local q = dx * dx + dy * dy
  local m = (l1 + l2) * 0.99
  if q > m * m then
    local k = m / sqrt(q)
    dx, dy = dx * k, dy * k
    q = m * m
  end
  local r = sqrt(q) + 0.0001
  local a = (l1 * l1 - l2 * l2 + q) / (2 * r)
  local h = l1 * l1 - a * a
  h = (h > 0) and sqrt(h) * side or 0
  return ax + (dx * a - dy * h) / r, ay + (dy * a + dx * h) / r, ax + dx, ay + dy
end

local function arm(f)                     -- f: 1 = front arm, 0 = back arm
  if mt < 2.4 then return end
  local m, d = M, bd
  local s = f * 2 - 1
  local ax, ay = (0.005 + s * 0.135) * d * m, 0.75 * m
  local h = hand[f]
  local cx, cy
  if h then cx, cy = h[1] - px, h[2] - py
  else
    local w = sin(gait + f * pi) * moving
    cx = (0.05 + s * 0.13 + w * 0.12) * d * m
    cy = (0.40 + sin(now * 1.9 + f) * 0.012 + abs(w) * 0.03) * m
  end
  local ex, ey, hx, hy = bend(ax, ay, cx, cy, 0.2 * m, 0.21 * m, -d)
  local k = 22 + f * 7
  bone(k, ax, ay, ex, ey)
  bone(k + 1, ex, ey, hx, hy)
  QX[k + 2], QY[k + 2] = ex, ey
  QX[k + 3], QY[k + 3] = hx, hy
  -- three claws, along the lower arm
  local dx, dy = (hx - ex) * 0.29, (hy - ey) * 0.29
  local a = atan2(dy, dx) * DEG
  local sx, sy = -dy * 0.42, dx * 0.42
  QX[k + 4], QY[k + 4] = hx + dx + sx, hy + dy + sy
  QX[k + 5], QY[k + 5] = hx + dx * 1.15, hy + dy * 1.15
  QX[k + 6], QY[k + 6] = hx + dx - sx, hy + dy - sy
  SA(ID[k + 4], a + 12)
  SA(ID[k + 5], a)
  SA(ID[k + 6], a - 12)
end
local function armSize(f)
  local g = grown(2.4)
  local m, k = M, 22 + f * 7
  local id = ID
  SS(id[k], 0.62 * m * g, 0.24 * m * g + 0.001)
  SS(id[k + 1], 0.62 * m * g, 0.2 * m * g + 0.001)
  SS(id[k + 2], 0.7 * m * g, 0.7 * m * g)
  SS(id[k + 3], 0.8 * m * g, 0.7 * m * g)
  g = grown(3)
  local a, b = 0.15 * m * g, 0.052 * m * g
  SS(id[k + 4], a, b)
  SS(id[k + 5], a * 1.15, b)
  SS(id[k + 6], a, b)
end

local function leg(f)
  if mt < 2.9 then return end
  local m, d = M, bd
  local s = f * 2 - 1
  local p = gait + f * pi
  local ax, ay = s * 0.055 * d * m, 0.42 * m
  local cx = (s * 0.085 + sin(p) * 0.15 * moving) * d * m
  local up = cos(p) * 0.09 * moving
  if up < 0 then up = 0 end
  local kx, ky, fx, fy = bend(ax, ay, cx, (0.035 + up) * m, 0.21 * m, 0.2 * m, d)
  local k = 36 + f * 4
  bone(k, ax, ay, kx, ky)
  bone(k + 1, kx, ky, fx, fy)
  QX[k + 2], QY[k + 2] = kx, ky
  QX[k + 3], QY[k + 3] = fx + 0.025 * d * m, fy
end
local function legSize(f)
  local g = grown(2.9) * M
  local k = 36 + f * 4
  local id = ID
  SS(id[k], 0.66 * g, 0.29 * g + 0.001)
  SS(id[k + 1], 0.61 * g, 0.215 * g + 0.001)
  SS(id[k + 2], 0.78 * g, 0.78 * g)
  SS(id[k + 3], 1.17 * g, 0.47 * g)
end

-- four tendrils on the back. They come first in the transformation: they
-- burst out of the host and wrap around it
local function strand(i)
  local m, d = M, bd
  local t = tend[i]
  local v = sin(now * 1.6 + i * 1.9)
  local w = 0.045 * m
  local ax, ay = -(0.08 + i * 0.012) * d * m, (0.60 + i * 0.045) * m
  local cx, cy, ex, ey
  if t then
    local f = t[3]
    ex, ey = ax + (t[1] - px - ax) * f, ay + (t[2] - py - ay) * f
    cx, cy = (ax + ex) * 0.5, (ay + ey) * 0.5 + (0.22 - 0.1 * f) * m
  elseif mt < 3 then                      -- winding around the host
    local a = now * 3 + i * 1.57
    local g = unit(mt / 0.8)
    ax = 0
    ex, ey = cos(a) * 0.2 * m * g, (0.5 + sin(a * 0.7) * 0.4) * m
    cx, cy = -cos(a) * 0.24 * m * g, (ay + ey) * 0.5
    w = w * g
  else
    ex = ax - (0.17 + v * 0.05 + open * 0.05) * d * m
    ey = ay + (0.1 * i - 0.12 + v * 0.07 + open * 0.08) * m
    cx, cy = ax - (0.14 - v * 0.05) * d * m, ay + (0.12 - v * 0.05) * m
  end
  local ux, uy = ax * 0.444 + cx * 0.444 + ex * 0.112, ay * 0.444 + cy * 0.444 + ey * 0.112
  local vx, vy = ax * 0.112 + cx * 0.444 + ex * 0.444, ay * 0.112 + cy * 0.444 + ey * 0.444
  local k = 41 + i * 3
  bar(k, ax, ay, ux, uy, w)
  bar(k + 1, ux, uy, vx, vy, w * 0.8)
  bar(k + 2, vx, vy, ex, ey, w * 0.45)
end
local function tongue()
  local m, d = M, bd * M
  local g = open
  local ax, ay = 0.15 * d, 0.822 * m
  local ux, uy = ax + 0.11 * g * d, ay + (sin(now * 5 + 1.5) * 0.03 - 0.01 * g) * m
  bar(56, ax, ay, ux, uy, 0.032 * m)
  bar(57, ux, uy, ax + (0.05 + 0.19 * g) * d, ay + (sin(now * 5) * 0.05 - 0.09 * g) * m, 0.022 * m)
end
local ti, out = 0, false
local function nextStrand()
  ti = ti % 5 + 1
  if ti == 5 then                         -- the tongue: only while the mouth is open
    if open > 0.05 and mt > 5 then
      if not out then out = true later(show, MID, 56, 57, true) end
      tongue()
      return
    end
    if out then out = false later(show, MID, 56, 57, false) end
    ti = 1
  end
  strand(ti)
end

-- puts the body in place: first the trunk and the head, then the rest
local ox = 0
local function place1(last)
  if turning and not last then return end
  local m = M
  half = true
  bx, by, ox = px, py, 0
  if shakeM > 0 then bx = bx + (rnd() - 0.5) * shakeM end
  local x, y = bx + headX * bd * m, by + headY * m
  local o = open * 0.06 * m
  put(1, 8, bx, by + sin(now * 2.2) * 0.006 * m)
  put(9, 10, x, y)
  if mt > 50 then put(11, 12, x, y) end
  put(13, 16, x, y)
  put(17, 17, x, y - o * 0.5)
  put(18, 21, x, y - o)
  local g = grown(4.6) * m * BALL
  SS(ID[17], 0.135 * g + 0.01, (0.05 + open * 0.07) * g + 0.01)
end
local function place2(last)
  half = false
  if turning and not last then return end
  put(22, 55, bx, by)
  if out then put(56, 57, bx + headX * bd * M, by + (headY - open * 0.03) * M) end
end

-- the layers of the transformation, in order: when each one starts, and
-- which pieces it is made of
local layer = 0
local LAYERS = { { 0, 44, 55 }, { 0.7, 1, 8 }, { 2.4, 22, 25 }, { 2.4, 29, 32 }, { 2.9, 36, 43 },
  { 3, 26, 28 }, { 3, 33, 35 }, { 2.9, 9, 10 }, { 4.1, 17, 18 }, { 4.7, 13, 16 }, { 4.7, 19, 21 } }
function layers()
  local n = LAYERS[layer + 1]
  if n and mt >= n[1] then
    layer = layer + 1
    later(show, MID, n[2], n[3], true)
    return
  end
  n = LAYERS[layer]
  if n and mt < n[1] then
    layer = layer - 1
    later(show, MID, n[2], n[3], false)
  end
end

function wearMonster()
  ID = MID
  for n = 1, 57 do QX[n], QY[n] = 0, 0.5 end
  later(paint, MID, 1, 8, SHEEN)
  later(paint, MID, 26, 28, CLAW)
  later(paint, MID, 33, 35, CLAW)
  layer, out = 0, false
  fullGrown(false)
end
local function placeAll()
  place1(true)
  place2(true)
end
-- while it grows every size changes; full grown, only the pose does
local function flip()
  later(balls, 1) later(balls, 5) later(balls, 9) later(jaws)
end
function grownJobs()
  setJobs({ arm, leg, nextStrand, place1, place2, arm, leg, nextStrand, nextStrand, place1, place2 },
          { 1, 1, 0, false, false, 0, 0, 0, 0, true, true },
          { 222, 172, 255, 350, 355, 222, 172, 255, 255, 350, 355 }, flip)
end
function fullGrown(yes)
  if yes then
    flip()
    later(armSize, 0) later(armSize, 1) later(legSize, 0) later(legSize, 1)
    grownJobs()
  else
    setJobs({ balls, balls, balls, jaws, arm, armSize, leg, legSize, nextStrand, nextStrand,
              arm, armSize, leg, legSize, nextStrand, nextStrand, place1, place2, eyes },
            { 1, 5, 9, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, true, true, 0 },
            { 215, 215, 215, 240, 222, 110, 172, 65, 255, 255, 222, 110, 172, 65, 255, 255, 350, 355, 112 })
  end
end

-- in the air it is so fast that all of it has to move in the same tick
function airborne(yes)
  half = false
  if yes then
    setJobs({ arm, leg, placeAll, arm, leg, placeAll }, { 1, 1, 0, 0, 0, 0 },
            { 222, 172, 672, 222, 172, 672 }, flip)
  else grownJobs() end
end
-- only the glowing eyes on the host
function wearEyes()
  later(show, MID, 11, 12, true)
  setJobs({ eyes }, { 0 }, { 112 })
end
function hideMonster()
  later(show, MID, 1, 10, false)
  later(show, MID, 13, 57, false)
end
end

-- ============================ MIND ===================================
local MIND = {}
local H, V = nil, nil                    -- held bodies: the host, the victim
local act, actT, cool = nil, 0, 0        -- what the monster is doing
local sx, sy, tx0, ty0 = 0, 0, 0, 0
local fallV, floorY, chaseT = 0, 0, 0
local webbed, webT, nextThink = nil, 0, 0

local function turn(d) if d ~= 0 then dir = (d > 0) and 1 or -1 end end
-- walks py towards the ground its target stands on; falls when high above
local function ground(y)
  local e = y - py
  if e < -0.02 then
    fallV = fallV + 9 * dt
    local s = fallV * dt
    if s > -e then s = -e fallV = 0 end
    py = py - s
  else
    fallV = 0
    local s = 2.2 * dt
    if e > s then e = s end
    py = py + e
  end
end

-- ---------------------------- the jar --------------------------------
function MIND.jar()
  left = left - 90
  if not isok(jar) then
    message = "the jar broke"
    log("the jar broke!")
    px, py = jx, jy - jh * 0.45
    floorY = py
    js, pose, fallV = 1, "crawl", 0
    ei, best, bestS = 0, nil, 99
    go("free")
    return
  end
  jx, jy = GP(jar)
  px, py = jx, jy - jh * 0.42
  js, pose = 0.5, "jar"
  -- restless: it slams against the glass now and then
  if now > nextThink then
    nextThink = now + 2 + rnd() * 3
    local m = MASS(jar)
    if type(m) ~= "number" then m = 1 end
    FORCE(jar, (rnd() - 0.5) * 60 * m, 0)
  end
  message = "in the jar: break it"
end

-- ---------------------------- outside --------------------------------
local function melting()                 -- true when it is gone
  if heat > 0 then
    melt = melt - dt / ((heat > 0.85) and MELT_T or MELT_T * 3) * heat
    if melt < 0.12 then go("dead") return true end
  elseif melt < 1 then
    melt = melt + dt / 12
    if melt > 1 then melt = 1 end
  end
end

local function getIn()                   -- the module goes in, the liquid follows
  log("its arms are inside " .. tostring(NAME(host.root)) .. " - module placed")
  if module ~= 0 then
    SP(module, tipX, tipY)
    SA(module, dir * 90)
    SS(module, 1, 1)
    VIS(module, true)
  end
  sx, sy = px, py
  grab, reach = 8, 1
  go("enter")
end

function MIND.free()
  left = left - 150
  if melting() then return end
  local P = target
  pose = "crawl"
  if P == nil or P.gone or P.dead then
    -- nobody: it crawls about and feels around
    grab, chaseT = 0, 0
    message = (#people == 0) and "looking for people (wire one to 'target')" or "looking around"
    if now > nextThink then
      nextThink = now + 2 + rnd() * 2
      dir = -dir
    end
    if stT > 1.5 then px = px + dir * CRAWL * 0.35 * dt end
    ground(floorY)
    return
  end
  local x, y = GP(P.torso)
  local dx = x - px
  local d = abs(dx)
  floorY = P.gy
  if grab == 0 then
    ground(floorY)
    if heat < 0.5 then turn(dx) end
    message = "crawling to " .. tostring(NAME(P.root))
    -- crawls in pulls, slower near fire; hurries if they keep walking away
    chaseT = chaseT + dt
    local v = CRAWL * (0.65 + 0.35 * sin(now * 7)) * (1 - heat * 0.7)
    if chaseT > 5 then v = v * 2 end
    local step = v * dt
    if d < 0.55 then
      grab, reach, tipX, tipY = 2, 0, x, y
      stT = 0
      log("reaches for " .. tostring(NAME(P.root)))
    else
      if step > d - 0.5 then step = d - 0.5 end
      px = px + ((dx > 0) and step or -step)
    end
  else
    -- two arms stretch out and slip into the body
    tipX, tipY = x, y
    reach = smooth(stT / 0.7)
    if d > 1.6 then grab = 0 return end
    if stT > 0.8 then
      left = left - 60
      host = P
      getIn()
    end
  end
end

function MIND.enter()
  left = left - 150
  local P = host
  if not isok(P.torso) then
    grab, host, js = 0, nil, 1
    if module ~= 0 then VIS(module, false) end
    go("free")
    return
  end
  local x, y = GP(P.torso)
  tipX, tipY = x, y
  local t = smooth(stT / 1.5)
  -- the liquid flows up its own arms
  px = sx + (x - sx) * t
  py = sy + (y - 0.05 - sy) * t + sin(t * pi) * 0.12
  js = 1 - t * 0.85
  if module ~= 0 then
    SP(module, x - dir * 0.1, y)
    if t > 0.5 then local s = (1 - t) * 2 + 0.01 SS(module, s, s) end
  end
  if stT > 1.6 then
    if module ~= 0 then VIS(module, false) SP(module, x, y - 60) end
    grab = 0
    P.gy = P.gy or y - 0.75
    H, V, act = nil, nil, nil
    burnT, earT, mt = 0, 0, 0
    left = left - 190
    later(paint, { P.torso, P.chest or P.torso }, 1, 2, SHEEN)
    hideJelly()
    wearEyes()
    nextThink = now + 15
    log("it is inside. The eyes light up")
    go("bonded")
  end
end

-- ---------------------------- in a body ------------------------------
local function hurt()                    -- true when it has to get out
  if heat > 0.3 then burnT = burnT + dt * heat else burnT = burnT - dt * 0.5 end
  if burnT < 0 then burnT = 0 end
  if loud > 0 then earT = earT + dt else earT = earT - dt end
  if earT < 0 then earT = 0 end
  return burnT > 3 or earT > 6
end

function MIND.bonded()
  left = left - 190
  local P = host
  if not isok(P.torso) then go("leave") return end
  local x, y = GP(P.torso)
  if x > px + 0.01 then dir = 1 elseif x < px - 0.01 then dir = -1 end
  px, py = x, P.gy
  if tick % 8 == 0 then
    local _, fy = GP(P.foot)
    P.gy = fy - P.fh
  end
  hunger = hunger + HUNGER * dt
  if hurt() then
    log((burnT > 3) and "the fire drives it out" or "the noise drives it out")
    go("leave")
    return
  end
  if heat > 0.3 then
    -- the host shakes and barely moves
    message = "fire!"
    SV(P.torso, (rnd() - 0.5) * 1.6, 0)
    return
  end
  if loud > 0 then
    -- hands over the ears
    message = "the noise hurts"
    local h = (tick % 2 == 0) and P.h1 or P.h2
    if h then
      local ax, ay = GP(h)
      local bx2, by2 = GP(P.head)
      local ux, uy = (bx2 - ax) * 6, (by2 - ay) * 6
      if ux > 3 then ux = 3 elseif ux < -3 then ux = -3 end
      if uy > 3 then uy = 3 end
      SV(h, ux, uy)
    end
    return
  end
  message = "inside " .. tostring(NAME(P.root))
  local T = target
  if stT > 3 and (hunger > 1 or T and not T.dead and hunger > 0.45 and abs(T.x - px) < 9) then
    log("hungry - it takes over the body")
    left = left - 560
    H = hold(P)
    mt = 0
    M = P.H
    wearMonster()
    go("morph")
    return
  end
  if now > nextThink then
    nextThink = now + 15
    if T and rnd() < SWITCH and abs(T.x - px) < 3 then
      log("it wants another body")
      go("leave")
      return
    end
    hunger = hunger + 0.1
  end
end

-- ---------------------------- transformation -------------------------
function MIND.morph()
  left = left - 285
  local t = stT
  mt = t
  local e = smooth((t - 1) / 4)
  layers()
  M = host.H * (1.02 + (GROW - 1.02) * e)
  shakeM = 0.03 * (1 - e) + 0.006
  px, py = host.x, host.gy
  local a = 0.12 + 0.3 * e
  -- arms spread, head thrown back, then the roar
  hand[1] = { px + a * M, py + (0.45 + 0.35 * e) * M }
  hand[0] = { px - a * M, py + (0.45 + 0.35 * e) * M }
  open = (t > 4.6) and smooth((t - 4.6) / 0.5) or 0
  headY = (t > 4.6) and 0.02 or 0
  carry(H, px + (rnd() - 0.5) * 0.03, py + (H.ty or py) - (H.ty and host.gy or py), 4)
  if t > 4 and not H.hid then H.hid = true later(hideParts, H, 1, false) end
  message = "transforming"
  if t > MORPH then
    mt = 99
    left = left - 230
    fullGrown(true)
    shakeM, act, cool = 0, "roar", now + 1
    actT = 0
    webbed = nil
    log("ROAAAR")
    go("monster")
  end
end

-- ---------------------------- the monster ----------------------------
local ACT = {}
local function start(a) act, actT = a, 0 end
local function stopAct(wait_)
  act = nil
  hand[0], hand[1] = nil, nil
  tend[1], tend[2], tend[3], tend[4] = nil, nil, nil, nil
  open, headX, headY = 0, 0, 0
  cool = now + (wait_ or 0.6)
end
local function dropVictim(vx, vy)
  if V then later(free, V, 1, vx, vy) V = nil end
end

function ACT.roar()
  open = smooth(actT / 0.3)
  headY, headX = 0.02 * open, -0.01
  hand[1] = { px + 0.42 * M, py + 0.8 * M }
  hand[0] = { px - 0.42 * M, py + 0.78 * M }
  shakeM = 0.012
  if actT > 1.3 then shakeM = 0 stopAct(0.3) end
end

-- both hands on the victim, up into the air, and the head comes off
function ACT.seize()
  local P = V and V.P or target
  if P == nil or P.gone then dropVictim() stopAct() return end
  local t = actT
  if t < 0.35 then
    local x, y = GP(P.torso)
    if abs(x - px) > 0.75 * M then stopAct(0.2) return end
    hand[1], hand[0] = { x, y }, { x, y - 0.08 }
    return
  end
  if V == nil then
    V = hold(P)
    P.held = true
    tx0, ty0 = GP(P.torso)
    log("seizes " .. tostring(NAME(P.root)))
  end
  -- lifted until the head is right in front of the mouth
  local f = smooth((t - 0.4) / 0.8)
  local up = P.H * 0.36                      -- from the torso to the head
  local ax = px + dir * 0.3 * M
  local ay = py + 0.86 * M - up
  if ay < py + 0.3 then ay = py + 0.3 end
  local x, y = tx0 + (ax - tx0) * f, ty0 + (ay - ty0) * f
  if t < 1.7 then x = x + sin(now * 40) * 0.012 end     -- it struggles
  carry(V, x, y, 6)
  hand[1], hand[0] = { x, y + 0.05 }, { x, y - 0.1 }
  open = smooth((t - 0.9) / 0.4)
  if t > 1.5 then headX = 0.1 * smooth((t - 1.5) / 0.12) end
  if t > 1.62 and not V.bit then
    V.bit = true
    left = left - 160
    if P.head and P.head ~= P.root and P.head ~= P.torso then
      for i = 1, V.n do
        if V.id[i] == P.head then
          V.id[i], V.ox[i], V.oy[i] = V.id[V.n], V.ox[V.n], V.oy[V.n]
          V.id[V.n] = nil
          V.n = V.n - 1
          break
        end
      end
      DEL(P.head)
    end
    P.dead = true
    meals = meals + 1
    hunger = hunger - 0.4
    if hunger < 0 then hunger = 0 end
    log("CHOMP! meals: " .. meals)
  end
  if t > 1.62 then
    open = abs(sin((t - 1.62) * 9)) * 0.4      -- chewing
    if t > 1.8 then headX = 0 end
  end
  if t > 2.6 then
    if target == P then target = nil end
    dropVictim(dir * 2.5, 1.5)
    stopAct(0.8)
  end
end

-- tendrils shoot out, wrap around the victim and drag it in
function ACT.pull()
  local P = V and V.P or target
  if P == nil or P.gone then dropVictim() stopAct() return end
  local t = actT
  if t < 0.4 or V == nil then
    local x, y = GP(P.torso)
    local f = smooth(t / 0.35)
    tend[1], tend[2], tend[3] = { x, y, f }, { x, y + 0.12, f }, { x, y - 0.12, f }
    if t >= 0.38 then
      left = left - 60
      V = hold(P)
      P.held = true
      tx0, ty0 = x, y
      log("tendrils catch " .. tostring(NAME(P.root)))
    end
    return
  end
  local f = smooth((t - 0.45) / 0.8)
  local x = tx0 + (px + dir * 0.35 * M - tx0) * f
  local y = ty0 + (py + 0.5 * M - ty0) * f + sin(f * pi) * 0.25
  carry(V, x, y, 6)
  tend[1], tend[2], tend[3] = { x, y, 1 }, { x, y + 0.12, 1 }, { x, y - 0.12, 1 }
  if t > 1.3 then
    tend[1], tend[2], tend[3] = nil, nil, nil
    tx0, ty0 = x, y
    start("seize")
    actT = 0.4
  end
end

-- a strand of web pins the victim down for a while
function ACT.web()
  local P = target
  if P == nil or P.gone then stopAct() return end
  local x, y = GP(P.torso)
  local f = smooth(actT / 0.25)
  hand[1] = { px + dir * 0.4 * M, py + 0.72 * M }
  tend[1], tend[2] = { x, y, f }, { x, y - 0.25, f }
  if actT > 0.28 and webbed == nil then
    webbed, webT = P, now + 4
    FRZ(P.torso, true)
    log("web! " .. tostring(NAME(P.root)) .. " is stuck")
  end
  if actT > 0.8 then stopAct(0.1) end
end

-- a slash with the claws throws the victim away
function ACT.swipe()
  local P = target
  local t = actT
  local a = -0.9 + 2.6 * smooth((t - 0.2) / 0.2)
  hand[1] = { px + dir * cos(a) * 0.42 * M, py + (0.68 - sin(a) * 0.3) * M }
  if t > 0.3 and not hand.hit then
    hand.hit = true
    if P and not P.gone and abs(P.x - px) < 0.8 * M then
      SV(P.torso, dir * 7, 4)
      P.anger = 1
      log("slash!")
    end
  end
  if t > 0.65 then hand.hit = nil stopAct(0.7) end
end

function ACT.leap()
  local P = target
  local t = actT / 0.7
  if P == nil or t >= 1 then
    if P then py = P.gy end
    airborne(false)
    stopAct(0)
    return
  end
  px = sx + (P.x - dir * 0.35 * M - sx) * t
  py = sy + (P.gy - sy) * t + sin(t * pi) * 0.9
  hand[1] = { px + dir * 0.35 * M, py + 0.85 * M }
  hand[0] = { px + dir * 0.2 * M, py + 0.9 * M }
  open = 0.8
end

function MIND.monster()
  left = left - 210
  hunger = hunger + HUNGER * 0.5 * dt
  if webbed and now > webT then
    if isok(webbed.torso) and not webbed.held then FRZ(webbed.torso, false) end
    webbed = nil
  end
  if act then
    actT = actT + dt
    moving = moving * 0.8
    if act == "leap" then left = left + 60 end    -- the lightest one
    message = act
    ACT[act]()
    return
  end
  if hurt() or stT > MONSTER_T or (hunger < 0.15 and stT > 6) then
    log("it draws back into the body")
    fullGrown(false)
    go("calm")
    return
  end
  local T = target
  if T == nil or T.dead or T.gone then
    moving = moving * 0.9
    message = "nobody left to hunt"
    if stT > 10 then hunger = 0.2 fullGrown(false) go("calm") end
    return
  end
  local x = GP(T.torso)
  local dx = x - px
  local d = abs(dx)
  turn(dx)
  ground(T.gy)
  message = "hunting " .. tostring(NAME(T.root))
  if now > cool then
    if d < 0.6 * M then
      start((webbed == T or rnd() < 0.8) and "seize" or "swipe")
      return
    elseif d > 1.6 and d < 6 then
      cool = now + 1.2
      local r = rnd()
      if r < 0.3 then start("pull") return
      elseif r < 0.5 and webbed == nil then start("web") return
      elseif r < 0.7 and d > 2.2 then sx, sy = px, py start("leap") airborne(true) return
      elseif r < 0.75 then start("roar") return end
    end
  end
  -- stalks closer: heavy steps, slow and shaking near fire
  local v = WALK * (0.75 + 0.5 * T.att) * (1 - heat * 0.6)
  if d > 0.5 * M then
    px = px + dir * v * dt
    moving = moving + (1 - moving) * 0.2
    gait = gait + v * dt * 5 / M
  else
    moving = moving * 0.8
  end
  shakeM = heat * 0.05
end

-- ---------------------------- changing back --------------------------
function MIND.calm()
  left = left - 240
  local t = stT / 3
  if act or V then dropVictim() stopAct() end
  if webbed then
    if isok(webbed.torso) then FRZ(webbed.torso, false) end
    webbed = nil
  end
  moving = 0
  mt = MORPH * (1 - t)
  layers()
  M = host.H * (1 + (GROW - 1) * smooth(1 - t))
  -- the body goes back to where it stands
  carry(H, px, host.gy2 or py + (host.H * 0.62), 5)
  if t > 0.25 and H.hid then H.hid = nil later(hideParts, H, 1, true) end
  message = "changing back"
  if t >= 1 then
    mt, M = 0, host.H
    later(free, H, 1, 0, 0)
    H = nil
    left = left - 150
    hideMonster()
    wearEyes()
    host.gy = py
    go("bonded")
  end
end

-- ---------------------------- getting out ----------------------------
function MIND.leave()
  left = left - 110
  if grab ~= 8 then
    -- first moment: the liquid pours out of the chest
    grab, reach = 0, 0
    left = left - 620
    sx, sy = px, py + 0.7
    js, pose = 0.2, "idle"
    wearJelly()
    grab = 8
    tipX, tipY = px, py + 0.7
  end
  local t = smooth(stT / 1.2)
  px = sx - dir * 0.7 * t
  py = sy + ((host and host.gy or sy - 0.7) - sy) * t + sin(t * pi) * 0.1
  js = 0.2 + 0.8 * t
  reach = 1 - t
  message = "leaving the body"
  if stT > 1.3 then
    grab = 0
    floorY = host and host.gy or py
    py = floorY
    avoid, avoidT = host, now + 14
    host, target = nil, nil
    burnT, earT = 0, 0
    pose = "flat"
    go("stunned")
  end
end

function MIND.stunned()                   -- lies still, only shivers
  left = left - 60
  message = "lying still, shivering"
  if melting() then return end
  if stT > 6 and heat < 0.3 then chaseT = 0 go("free") end
end

local gone = nil
function MIND.dead()
  left = left - 60
  if gone == nil then
    gone = true
    log("it melted away")
    message = "it melted away"
    setJobs({}, {}, {})
    hideJelly()
  end
end

-- ============================ START ==================================
local ORDER
function MIND.boot()
  left = left - 200
  message = "waking up"
  if BUDGET < 560 and LIMIT < 5000 and SLOW > 1 then
    message = "set the instruction limit AND the number after LIMIT to 5000"
    return
  end
  if tick == 1 then rigData() return end
  if tick == 2 then armData() return end
  if tick == 3 then
    -- back to front: tendrils, back arm, legs, trunk, head, front arm,
    -- claws, tongue, teeth, eyes (over 100: a ball)
    ORDER = { 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 22, 23, 124, 125, 36, 37, 40, 41,
      138, 139, 142, 143, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 118, 117,
      29, 30, 131, 132, 26, 27, 28, 33, 34, 35, 56, 57, 13, 14, 15, 16, 19, 20, 21, 111, 112 }
    return
  end
  -- asks for its pieces, three per tick; the last ones are drawn on top
  if asked < PIECES and jar ~= 0 then
    for _ = 1, 3 do
      if asked >= PIECES then break end
      asked = asked + 1
      local n = ORDER[asked]
      local kind = "bar"
      if n > 100 then kind, n = "ball", n - 100 end
      local r = spawn.create((kind == "bar") and "plastic_plate" or "tennis_ball", jx, jy - 40)
      if r ~= nil then wait[r] = { kind, n } end
    end
  end
  if made >= PIECES then
    left = left - 420
    log("ready: " .. made .. " pieces")
    -- the liquid is made of the same pieces: four balls for the body,
    -- three bars and a ball for every arm
    local bars = { 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 22, 23, 26, 29, 30, 27, 36, 37, 28, 40, 41, 33 }
    local joints = { 5, 6, 7, 8, 24, 31, 38, 42 }
    for i = 1, 4 do JID[i] = MID[i] end
    for i = 1, 8 do
      local k, q = i * 4, i * 3
      JID[k + 1], JID[k + 2], JID[k + 3], JID[k + 4] = MID[bars[q - 2]], MID[bars[q - 1]], MID[bars[q]], MID[joints[i]]
    end
    go("ready")
  elseif stT > 10 then
    stT = 0
    log("still waiting for pieces: " .. made .. " of " .. PIECES .. ", " .. failed .. " failed")
  end
end
function MIND.ready()
  left = left - 420
  wearJelly()
  if isok(jar) then go("jar")
  else js, pose = 1, "crawl" px, py = jx, jy floorY = jy go("free") end
end

local firstLog = {}
local function spawned(rid, list, reason)
  local w = wait[rid]
  if w == nil then return end
  wait[rid] = nil
  local kind, n = w[1], w[2]
  local id = list and idOf(list[1])
  if id == nil then
    failed = failed + 1
    if not firstLog[kind] then
      firstLog[kind] = true
      log("could not make: " .. kind .. " " .. tostring(reason or ""))
    end
    if kind == "jar" then jar = -0.5
    elseif kind == "ball" then              -- no balls: use a plate instead
      local r = spawn.create("plastic_plate", jx, jy - 40)
      if r ~= nil then wait[r] = { "ball2", n } end
    end
    return
  end
  mine[id], cls[id] = true, 0
  if kind == "jar" then
    jar = id
    local a, b, c, d = BOUNDS(id)
    if type(d) == "number" and c - a > 0.05 and c - a < 1 then jw, jh = c - a, d - b end
    local r = spawn.create("syringe_healing", jx, jy - 40)
    if r ~= nil then wait[r] = { "module", 1 } end
    return
  end
  FRZ(id, true)
  HIT(id, false)
  GRAV(id, 0)
  DRAG(id, false)
  VIS(id, false)
  if kind == "module" then module = id return end
  local c = BLACK
  if n == 11 or n == 12 or (n > 12 and n < 17) or (n > 18 and n < 22) then c = WHITE
  elseif n == 17 then c = FLESH
  elseif n > 55 then c = TONGUE end
  COL(id, c[1], c[2], c[3], 1)
  if n > 12 and n < 22 and n ~= 17 and n ~= 18 then SA(id, 45)     -- teeth
  elseif n == 11 then SA(id, 24) elseif n == 12 then SA(id, -24) end
  MID[n] = id
  made = made + 1
end

-- ============================ EVERY TICK =============================
local beat, oops, oopsT = 0, nil, -9
local function step()
  local t = env.time()
  dt = t - now
  if dt > 0.12 then dt = 0.12 elseif dt < 0 then dt = 0 end
  now = t
  tick = tick + 1
  left = BUDGET - 55
  if oops then                            -- something failed in the last tick
    local e = tostring(oops)
    oops = nil
    if string.find(string.lower(e), "limit", 1, true) or string.find(string.lower(e), "time", 1, true) then
      BUDGET = BUDGET * 0.85
      if BUDGET < 740 / SLOW then BUDGET = 740 / SLOW end
    end
    if now - oopsT > 3 then oopsT = now log("ERROR " .. e) end
    return
  end
  -- every other tick it also uses one of its senses
  local m = tick % 12
  if st == "monster" then m = (tick % 4 == 1) and floor(tick / 2) % 12 + 1 or 0 end
  if tick > 3 and m % 2 == 1 and not half and act ~= "leap" then
    if m == 9 and searching() then left = left - 275 peopleJob()
    elseif m % 4 == 1 and #people > 0 then left = left - 137 eyeJob()
    elseif m == 3 or m == 1 or m == 9 then left = left - 270 peopleJob()
    elseif m == 7 then left = left - 110 senseJob()
    else left = left - 275 scanJob() end
  end
  MIND[st]()
  stT = stT + dt
  if not half then runQueue() end
  draw()
  if left > 280 and tick > 3 and not half then left = left - 275 if searching() and tick % 2 == 0 then peopleJob() else scanJob() end end   -- time to spare
  if now > beat then
    beat = now + 5
    local T = target
    log(st .. ": " .. message .. " | people " .. #people .. " | at " .. floor(px * 10) / 10 ..
        "," .. floor(py * 10) / 10 .. (T and (" | target at " .. floor(T.x * 10) / 10) or ""))
    local o = outputs and outputs.string
    if o then o.status = message end
  end
end

-- ===================== CHIP EVENTS (replace the example's) ===========
function OnInit()
  now = env.time()
  jx, jy = 0, 0
  if camera and camera.getPosition then
    local x, y = camera.getPosition()
    if type(x) == "number" then jx, jy = x, y end
  end
  px, py = jx, jy
  local r = spawn.create("glass_jar", jx, jy)
  if r ~= nil then wait[r] = { "jar", 1 } else jar = -0.5 end
  log("v14 started, limit " .. LIMIT .. ", direct calls: " .. tostring(RAW ~= nil) ..
      ", people search: " .. tostring(findAll ~= nil))
end
function OnSpawned(rid, list, reason)
  local fine, e = pcall(spawned, rid, list, reason)
  if not fine then log("ERROR in OnSpawned: " .. tostring(e)) end
end
function OnTick()
  local fine, e = pcall(step)
  if not fine then oops = e end
end
function OnActivated() end
function OnDeactivated() end
function OnDestroy()                      -- takes its pieces with it
  for i = 1, PIECES do if MID[i] then DEL(MID[i]) end end
  if module ~= 0 then DEL(module) end
end

end
BLACK_SYMBIOTE()
-- ======================== END OF SYMBIOTE ========================
