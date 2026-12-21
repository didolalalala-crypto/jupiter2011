-- ==================== BLACK SYMBIOTE  PART 1 / 3 ====================
-- Paste parts 1, 2 and 3 in order at the END of the chip's code.
-- Settings, helpers and the world scanner.
-- =====================================================================

local C = {
  JAR = "glass_jar",      -- the jar it lives in
  BLOB = "tennis_ball",   -- small object used as a liquid drop
  BLOB_MOD = "",          -- or the name of your own Mod Editor blob item
  BLOBS = 8,              -- drops in the liquid body
  BLOB_SIZE = 0.35,
  SEGS = 10,              -- tendril / web pieces (last 2 are the eyes)
  SEG_SIZE = 0.25,
  EYE_SIZE = 0.9,         -- big white eyes (they never change)
  CRAWL = 6,              -- crawling strength
  BOND = 1.2,             -- distance to enter a body
  SEEK = 40,              -- how far it looks for a host
  AGGRO = 14,             -- sees prey this far
  MORPH = 5,              -- seconds of transformation animation
  MONSTER = 25,           -- seconds before calming down
  GROW = 1.5,             -- size when transformed
  CHASE = 25,
  EAT = 2.0,
  GRAB = 9,               -- tendril arm reach
  WEB = 12,
  WEB_HOLD = 3,
  COOLDOWN = 2.5,
  FIRE = 4,               -- fire closer than this hurts it
  FIRE_OUT = 3,           -- seconds near fire before it leaves the body
  MELT = 3,               -- seconds to melt when burning outside
  NOISE = 8,
  NOISE_OUT = 6,          -- seconds of noise before it leaves the body
  STUN = 6,               -- seconds lying still after being pushed out
  SWITCH = 0.02,          -- chance every 10 s to change body (rare)
  SCAN_STEP = 8,          -- objects checked per tick (keeps the chip fast)
}
local PERSON = { "human", "living", "melon", "pumpkin", "corn", "apple",
                 "tomato", "robot", "cactus", "coral", "dragon", "person" }
local NOTPERSON = { "neon", "seed", "slice", "jar", "ball", "plate" }
local NOISY = { "radio", "drum", "horn", "siren", "speaker", "alarm", "firework", "minigun" }
local HEADS = { "head" }
local HANDS = { "hand", "arm" }

local S = {
  state = "spawning", t0 = 0, now = 0, dt = 0, last = 0,
  jar = nil, blobs = {}, segs = {}, pending = {},
  host = nil, parts = {}, prep = 1, head = nil, hands = {}, k = 0, cur = 1,
  people = {}, fires = {}, noises = {}, cache = {},
  ids = nil, n = 0, i = 1, np = {}, nf = {}, nn = {},
  prey = nil, grab = nil, webs = {}, lastAttack = -99, lastSwitch = 0,
  fireT = 0, noiseT = 0, avoid = 0, melt = 1, lastDebug = -99,
}

-- ---------- helpers ----------
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function valid(e) return e ~= nil and yes(e:isValid()) end
local function pos(e) local x, y = e:getPosition() return x or 0, y or 0 end
local function dist(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return math.sqrt(dx * dx + dy * dy) end
local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function has(name, list)
  for i = 1, #list do if string.find(name, list[i], 1, true) then return true end end
  return false
end
local function inNum(key, d)
  local t = inputs and inputs.num
  local v = t and t[key]
  if type(v) == "number" then return v end
  return d
end
local function idOf(e) return e and e._id or 0 end
local function massOf(e, d) local m = e:getMass() if type(m) ~= "number" or m <= 0 then return d end return m end
local function shake(e, a)
  if valid(e) then local m = massOf(e, 1) e:addForce((math.random() - 0.5) * a * m, (math.random() - 0.5) * a * m) end
end
local function alive(p)
  if not valid(p) then return false end
  local hp = p:getHealth()
  return type(hp) ~= "number" or hp > 0
end
local function setState(s)
  if s ~= S.state then print("[symbiote] " .. S.state .. " -> " .. s) end
  S.state = s
  S.t0 = S.now
end
local function inState() return S.now - S.t0 end

-- all parts of a body (two levels deep)
local function kids(e)
  local out = {}
  local list = e:getChildren()
  if type(list) ~= "table" then return out end
  for i = 1, #list do
    local c = list[i]
    if type(c) == "number" then c = Entity(c) end
    if c ~= nil then
      out[#out + 1] = c
      local sub = c:getChildren()
      if type(sub) == "table" then
        for j = 1, #sub do
          local s = sub[j]
          if type(s) == "number" then s = Entity(s) end
          if s ~= nil then out[#out + 1] = s end
        end
      end
    end
  end
  return out
end

-- ---------- world scanner: a few objects per tick ----------
-- "p" = person, "n" = noisy thing, "x" = other (remembered per object)
local function kindOf(e)
  local id = e._id
  local k = S.cache[id]
  if k then return k end
  local name = string.lower(e:getName() or "")
  k = "x"
  if has(name, NOISY) then
    k = "n"
  elseif has(name, PERSON) and not has(name, NOTPERSON) then
    local c = e:getChildren()
    if type(c) == "table" and #c >= 3 then k = "p" end
  end
  S.cache[id] = k
  return k
end

local function scanStep()
  if S.ids == nil then
    local ids = entity.all()
    if type(ids) ~= "table" then ids = {} end
    S.ids, S.n, S.i = ids, #ids, 1
    S.np, S.nf, S.nn = {}, {}, {}
  end
  for _ = 1, C.SCAN_STEP do
    if S.i > S.n then
      S.people, S.fires, S.noises = S.np, S.nf, S.nn
      S.ids = nil
      return
    end
    local e = Entity(S.ids[S.i])
    S.i = S.i + 1
    if valid(e) then
      local k = kindOf(e)
      if k == "p" then
        if alive(e) then S.np[#S.np + 1] = e end
      elseif k == "n" then
        local x, y = pos(e) S.nn[#S.nn + 1] = { x, y }
      end
      if yes(e:isOnFire()) then local x, y = pos(e) S.nf[#S.nf + 1] = { x, y } end
    end
  end
end

local function nearest(x, y, range, skip)
  local best, bd = nil, range
  for i = 1, #S.people do
    local p = S.people[i]
    if idOf(p) ~= skip and alive(p) then
      local px, py = pos(p)
      local d = dist(x, y, px, py)
      if d < bd then best, bd = p, d end
    end
  end
  return best, bd
end

local function near(list, x, y, r)
  for i = 1, #list do if dist(x, y, list[i][1], list[i][2]) < r then return true end end
  return false
end
-- ==================== END OF PART 1 ====================
