---------------------------------------------------------------- the game's own objects
-- The game can list everything it can spawn. From that list the mod picks planks, bricks, metal, glass,
-- wheels, tools, barrels ... by their names, so it never has to guess an exact name.
local IT = {names = {}, low = {}}
local PICK = {                                   -- wanted words, best first / words that rule an object out
  plain  = {{"plastic plate", "plastic block", "block plastic", "snow block", "block snow", "snow", "plastic", "white block", "concrete block", "block concrete", "concrete", "paper", "foam", "block", "cube"}, {"ball", "gun", "bottle", "crate", "melon", "bag", "chip"}},
  wood   = {{"wood plank", "wooden plank", "plank wood", "plank", "wood board", "wooden board", "board", "wood block", "block wood", "wood wall", "wood beam", "log", "wood"}, {"crate", "chair", "table", "stick", "door", "sword", "gun", "box", "barrel", "bow", "skate", "chip", "circuit", "key"}},
  brick  = {{"brick wall", "wall brick", "bricks", "brick"}, {"gun"}},
  stone  = {{"stone block", "block stone", "stone wall", "stone", "rock", "granite", "concrete wall", "concrete"}, {"grind", "sword", "axe", "gem"}},
  metal  = {{"metal plate", "plate metal", "metal sheet", "metal block", "block metal", "metal wall", "steel plate", "steel", "iron plate", "metal beam", "iron", "metal"}, {"rod", "pipe", "crate", "detector", "ball", "bat", "door", "barrel", "chair", "maiden"}},
  glass  = {{"glass panel", "panel glass", "glass pane", "glass plate", "glass block", "block glass", "glass wall", "window", "glass"}, {"bottle", "cup", "wine", "jar", "sun", "hour", "magnif", "eye"}},
  leaf   = {{"leaves", "leaf", "bush", "hedge", "grass", "moss"}, {"cutter", "blower"}},
  wheel  = {{"wheel", "tire", "tyre"}, {"chair", "steer", "barrow", "saw"}},
  tree   = {{"tree", "palm", "fir", "oak"}, {"house"}},
  barrel = {{"wood barrel", "wooden barrel", "barrel"}, {"gun", "explos", "red", "oil", "nuclear", "toxic"}},
  chair  = {{"chair", "stool", "bench"}, {"electric", "wheel"}},
  table  = {{"table", "desk"}, {"tennis", "turn"}},
  lamp   = {{"street lamp", "lamp", "lantern", "torch"}, {"weld", "blow"}},
  flower = {{"flower", "pot", "cactus pot"}, {"cook", "tea"}},
  box    = {{"teabox", "cardboard", "box", "chest", "suitcase", "basket", "bucket"}, {"music", "crate", "trash", "ammo", "fuse", "glove"}},
  anvil  = {{"anvil", "weight"}, {}},
  bed    = {{"bed", "sofa", "couch"}, {}},
  axe = {{"axe", "hatchet"}, {"pick", "battle"}}, pickaxe = {{"pickaxe", "pick"}, {"guitar"}}, hammer = {{"hammer", "sledge", "mallet"}, {"war", "jack"}},
  sword = {{"sword", "katana", "machete", "saber", "knife"}, {"laser"}}, spear = {{"spear", "pike", "lance", "halberd", "trident"}, {}},
  bow = {{"crossbow", "bow", "pistol", "rifle", "musket"}, {"rain", "tie", "elbow"}}, cannon = {{"cannon", "bazooka", "rocket launcher", "minigun", "launcher"}, {"ball"}},
  drill = {{"drill"}, {}}, laser = {{"laser gun", "laser rifle", "plasma", "laser"}, {"pointer", "sensor", "wall"}},
}
local NATURAL = {tree = 1, barrel = 1, chair = 1, table = 1, lamp = 1, flower = 1, box = 1, anvil = 1, bed = 1}
local TOOLKIND = {axe = 1, pickaxe = 1, hammer = 1, sword = 1, spear = 1, bow = 1, cannon = 1, drill = 1, laser = 1}
local GUESS = {                                  -- if the game gives no list: names in the style of "crate_wood"
  wood = {"plank_wood", "wood_plank", "plank", "board_wood", "wooden_plank"}, brick = {"brick", "brick_wall", "wall_brick"},
  stone = {"stone", "block_stone", "stone_block"}, metal = {"plate_metal", "metal_plate", "block_metal"}, glass = {"glass", "glass_panel", "panel_glass"},
  wheel = {"wheel"}, barrel = {"barrel", "barrel_wood"}, chair = {"chair"}, table = {"table"},
}
local function norm(s) return " " .. (s:lower():gsub("[^%a%d]+", " ")) .. " " end
local ORDER = {"plain", "wood", "brick", "stone", "metal", "glass", "leaf", "wheel", "tree", "barrel", "chair", "table", "lamp", "flower", "box", "anvil", "bed",
  "axe", "pickaxe", "hammer", "sword", "spear", "bow", "cannon", "drill", "laser"}
function IT.load()                               -- ask for the list; it is read bit by bit, so the game doesn't stutter
  if IT.step then return end
  IT.names, IT.low, IT.step = {}, {}, 0
  local seen = {}
  local function add(v)
    if type(v) == "table" then
      for _, f in ipairs({"id", "name", "key", "internalName", 1}) do local q = try(field, v, f) if type(q) == "string" then v = q break end end
    end
    if type(v) == "string" and #v > 1 and #v < 60 and not seen[v] and #IT.names < 4000 then seen[v] = true IT.names[#IT.names + 1] = v end
  end
  local t = A.m("items")
  if type(t) ~= "table" and type(t) ~= "string" then t = A.m("itemstr") end
  if type(t) == "table" then for k, v in pairs(t) do if type(k) == "string" and type(v) ~= "string" then add(k) else add(v) end end
  elseif type(t) == "string" then for v in t:gmatch("[^,;|\n]+") do add((v:gsub("^%s+", ""):gsub("%s+$", ""))) end end
  table.sort(IT.names, function(a, b) if #a ~= #b then return #a < #b end return a < b end)
  IT.ok = #IT.names > 0
end
function IT.work()                               -- a little on every tick
  if not IT.step or IT.done then return end
  if #IT.low < #IT.names then
    for i = #IT.low + 1, min(#IT.names, #IT.low + 400) do IT.low[i] = norm(IT.names[i]) end
    return
  end
  IT.step = IT.step + 1
  local k = ORDER[IT.step]
  if not k then
    if IT.ok and not A.alias.human then
      local l = IT.match({"human", "melon", "pumpkin", "corn", "apple", "cactus", "robot"}, {"gun", "slice", "seed", "chip", "helmet", "armor", "arm", "head", "leg", "juice", "pie", "hat"})
      for i = #l, 1, -1 do insert(ALIAS.human, 1, l[i]) end
    end
    IT.done = true
    return
  end
  local d = PICK[k]
  local l = IT.match(d[1], d[2])
  if #l == 0 and not IT.ok then l = GUESS[k] or {} end
  if TOOLKIND[k] then
    if #l > 0 then IT[k] = true ALIAS[k] = l elseif IT.ok then ALIAS[k] = nil end
  elseif k == "plain" then
    if #l > 0 and A.tpl.block then A.tplBlock, A.tpl.block = A.tpl.block, nil end        -- better than a wired crate
    if not A.alias.block then for i = min(#l, 3), 1, -1 do insert(ALIAS.block, 1, l[i]) end end
    IT.plain = true
  elseif #l > 0 and not A.alias["mat_" .. k] then ALIAS["mat_" .. k] = l end
end
function IT.match(want, bad)                     -- up to five names: exact words first, then parts of words
  local out, used = {}, {}
  local function clean(n) for _, b in ipairs(bad) do if n:find(b, 1, true) then return false end end return true end
  for pass = 1, 2 do
    for _, w in ipairs(want) do
      for i, n in ipairs(IT.low) do
        if #out < 5 and not used[i] and (pass == 1 and n:find(" " .. w .. " ", 1, true) or pass == 2 and #w > 3 and n:find(w, 1, true)) and clean(n) then
          used[i] = true
          out[#out + 1] = IT.names[i]
        end
      end
    end
  end
  return out
end
function IT.has(k) return ALIAS["mat_" .. k] ~= nil and not P.bad[k] end
function IT.report()
  local o = {}
  for k in pairs(PICK) do
    local l = TOOLKIND[k] and ALIAS[k] or ALIAS["mat_" .. k]
    if k == "plain" then l = ALIAS.block end
    local st = A.alias[(TOOLKIND[k] and "" or "mat_") .. (k == "plain" and "" or k)] or k == "plain" and A.alias.block
    if l and not P.bad[k] then o[#o + 1] = k .. "=" .. tostring(l[st and st.i or 1] or "-") end
  end
  table.sort(o)
  return #IT.names .. " items, " .. concat(o, " ")
end

---------------------------------------------------------------- who is alive?
-- An NPC is a body made of limbs. That is how every kind is recognized: melons, humans, corn, robots,
-- and NPCs from mods, whatever their name is.
local LIMB = {"head", "neck", "torso", "body", "chest", "stomach", "hip", "pelvis", "arm", "hand", "leg", "foot", "feet", "thigh", "shin", "calf", "knee", "elbow", "forearm", "spine", "shoulder"}
local CORE = {"torso", "chest", "body", "stomach", "spine", "pelvis", "hip"}
local NAMES_ALIVE = {"human", "melon", "pumpkin", "corn", "apple", "avocado", "cactus", "banana", "robot", "android", "zombie", "skeleton", "soldier", "npc", "person", "golem", "mutant", "living", "dummy", "plant"}
local function anyWord(n, list) for _, w in ipairs(list) do if n:find(w, 1, true) then return true end end return false end
local NOLIMB = {"chip", "armor", "armour", "ship", "whip", "alarm", "farm", "charm", "hand gun", "handgun", "handle", "handcuff", "football", "warhead", "headlight", "chestnut", "treasure chest", "body armor"}
local function limbName(e)                       -- "chip" is not a hip and "armor" is not an arm
  local n = A.name(e)
  for _, b in ipairs(NOLIMB) do if n:find(b, 1, true) then n = n:gsub(b, " ") end end
  return n
end
A.bodies, A.nobody = {}, {}
local function family(e, out, seen, depth)       -- all parts below an object
  for _, c in ipairs(A.list(A.e(e, "kids"))) do
    local k = A.key(c)
    if not seen[k] and #out < 45 then
      seen[k] = true
      out[#out + 1] = c
      if depth < 3 then family(c, out, seen, depth + 1) end
    end
  end
end
function A.body(e)                               -- the whole body an object belongs to, or nil if it is not alive
  local top = A.wrap(A.e(e, "root")) or e
  local key = A.key(top)
  local b = A.bodies[key]
  if b ~= nil then return b or nil, key end
  local parts, seen = {top}, {[key] = true}
  if not seen[A.key(e)] then seen[A.key(e)] = true parts[2] = e end
  family(top, parts, seen, 1)
  local limbs, core, coreY = 0, nil, nil
  for _, p in ipairs(parts) do
    local n = limbName(p)
    if p ~= top and anyWord(n, LIMB) then limbs = limbs + 1 end
    if p ~= top and not core and anyWord(n, CORE) then core = p end
  end
  local hp = A.e(top, "hp")
  if type(hp) ~= "number" and core then hp = A.e(core, "hp") end
  local alive = limbs >= 2 or #parts >= 6 and type(hp) == "number" and hp > 0 or #parts >= 4 and anyWord(A.name(top), NAMES_ALIVE)
  if not alive then                              -- look again later: the limbs may still be on their way
    A.nobody[key] = (A.nobody[key] or 0) + 1
    if A.nobody[key] >= 3 then A.bodies[key] = false end
    return nil, key
  end
  if not core then                               -- no telling names: the part in the middle
    local sx, sy, c = 0, 0, 0
    for _, p in ipairs(parts) do if p ~= top or #parts == 1 then local x, y = A.pos(p) if x then sx, sy, c = sx + x, sy + y, c + 1 end end end
    local bd
    for _, p in ipairs(parts) do
      local x, y = A.pos(p)
      if x and c > 0 and (p ~= top or #parts == 1) then
        local d = abs(x - sx / c) + abs(y - sy / c)
        if not bd or d < bd then core, bd = p, d end
      end
    end
  end
  b = {top = top, key = key, core = core or top, parts = parts, keys = seen, name = A.name(top)}
  A.bodies[key] = b
  A.kinds = A.kinds or {}
  A.kinds[b.name ~= "" and b.name or "npc"] = true
  return b, key
end
function A.isLiving(e) return A.body(e) ~= nil end

function A.adopt(l)                              -- a body from a list of its parts, when the game shows no hierarchy
  local b, key = A.body(l[1])
  if b then return b end
  b = {top = l[1], key = key, core = l[1], parts = l, keys = {}, name = A.name(l[1])}
  for _, p in ipairs(l) do
    b.keys[A.key(p)] = true
    if b.core == l[1] and anyWord(limbName(p), CORE) then b.core = p end
  end
  for k in pairs(b.keys) do A.bodies[k] = b end
  return b
end
function A.gather(list)                          -- loose limbs that belong together
  local out, used = {}, {}
  for _, c in ipairs(list) do
    if not used[c] and not A.mine[A.key(c)] and anyWord(limbName(c), CORE) then
      local x, y = A.pos(c)
      local l = {c}
      for _, p in ipairs(list) do
        if p ~= c and not used[p] and x and #l < 30 and anyWord(limbName(p), LIMB) then
          local px, py = A.pos(p)
          if px and abs(px - x) < 0.9 and abs(py - y) < 1.8 then l[#l + 1] = p end
        end
      end
      if #l >= 4 then
        for _, p in ipairs(l) do used[p] = true end
        out[#out + 1] = A.adopt(l)
      end
    end
  end
  return out
end

---- everything in the scene
-- The game may give a list, or only a number. Then the ids are tried out, a few on every tick: first
-- around 1, then around every id that was seen anywhere.
A.hunt = {seeds = {}, i = 1, found = {}, n = 0}
local FIND = {"Human", "Melon", "Pumpkin", "Corn", "Apple", "Cactus", "Robot", "Zombie", "Avocado", "Banana", "human", "melon", "pumpkin", "corn", "robot"}
function A.seed(id)
  if type(id) ~= "number" or id ~= floor(id) then return end
  for _, s in ipairs(A.hunt.seeds) do if abs(id - s.id) <= s.span then return end end
  if #A.hunt.seeds < 12 then insert(A.hunt.seeds, {id = id, k = 0, span = 150}) end
end
function A.look(n)
  local h = A.hunt
  if not h.on or #h.seeds == 0 then return end
  for _ = 1, n do
    local s = h.seeds[h.i] or h.seeds[1]
    local off = s.k % 2 == 0 and s.k / 2 or -(s.k + 1) / 2
    local id = s.id + off
    s.k = s.k + 1
    if abs(off) > s.span then s.k = 0 h.i = h.i % #h.seeds + 1
    elseif id ~= 0 and (id > 0 or s.id < 0) and not h.found[id] then
      local e = A.wrap(id)
      if e then
        h.found[id], h.n = e, h.n + 1
        if abs(off) + 100 > s.span and s.span < 3000 then s.span = abs(off) + 100 end
      end
    end
  end
end
function A.scan()
  for _, k in ipairs({"all", "all2"}) do
    local t = A.m(k)
    if type(t) == "table" and U.any(t) then A.hunt.on = false A.how = "list" return A.list(t) end
  end
  local h = A.hunt
  if not h.on then h.on = true A.seed(1) end
  for _, nm in ipairs(FIND) do                   -- the first object with this name
    local id = A.m("find", nm)
    if type(id) == "table" and id[1] then id = id[1] end
    local e = A.wrap(id)
    if e then
      local k = type(id) == "number" and id or A.key(e)
      if not h.found[k] then h.found[k], h.n = e, h.n + 1 end
      A.seed(id)
    end
  end
  A.how = "search"
  local out = {}
  for id, e in pairs(h.found) do if A.valid(e) then out[#out + 1] = e else h.found[id] = nil h.n = h.n - 1 end end
  return out
end
