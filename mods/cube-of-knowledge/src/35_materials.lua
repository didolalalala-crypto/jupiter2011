---------------------------------------------------------------- materials
-- Every resource comes in varieties with their own colors, quality and style. Each region has its own,
-- so towns and tools look like the land they come from.
local function hex(s)                           -- "ff8000" -> {1, 0.5, 0}
  local n = tonumber(s, 16)
  return {floor(n / 65536) / 255, floor(n / 256) % 256 / 255, n % 256 / 255}
end
local K, S = {}, {}                             -- materials, and the towns that use them
K.wood = {
  oak = {c = hex"996938", bark = hex"5c4026", leaf = hex"478533", tree = "round", roof = "gable"},
  pine = {c = hex"bd8c54", bark = hex"66422b", leaf = hex"216142", tree = "cone", roof = "steep"},
  birch = {c = hex"dbc9a3", bark = hex"e6e0d4", leaf = hex"99b847", tree = "tall", roof = "hip"},
  cherry = {c = hex"994533", bark = hex"54302b", leaf = hex"f5a8c2", tree = "round", roof = "pagoda"},
  ebony = {c = hex"4c3630", bark = hex"2e2424", leaf = hex"4c6b54", tree = "tall", roof = "gothic"},
  maple = {c = hex"b27342", bark = hex"6b5445", leaf = hex"db6b24", tree = "round", roof = "flat"},
}
K.stone = {
  granite = {c = hex"999191", b = hex"a84f3d"},
  sandstone = {c = hex"d6b57a", b = hex"cc8c52"},
  slate = {c = hex"66758a", b = hex"6b545c"},
  marble = {c = hex"e6e3de", b = hex"dbbdad", roof = "dome"},
  basalt = {c = hex"4a4a54", b = hex"613838"},
  limestone = {c = hex"ccc7ad", b = hex"bf7a5c"},
}
K.ore = {
  copper = {c = hex"cc733d", m = hex"db854c"},
  iron = {c = hex"8f6152", m = hex"9ea8b5"},
  gold = {c = hex"edbd38", m = hex"f7cc4c"},
  silver = {c = hex"c7cfde", m = hex"dee6f2"},
  cobalt = {c = hex"4066c2", m = hex"668ad6"},
  tin = {c = hex"a8b09e", m = hex"bfc4b5"},
}
K.fiber = {straw = {c = hex"dbb857"}, reed = {c = hex"9e9e57"}, flax = {c = hex"d6ccad"}, moss = {c = hex"6b8f47"}, lavender = {c = hex"9473b8"}}
K.food = {
  berries = {c = hex"cc2942", leaf = hex"3d7538"}, apples = {c = hex"e0382e", leaf = hex"57943d", tree = true},
  pumpkins = {c = hex"f08524", leaf = hex"477a33", big = true}, melons = {c = hex"5ca842", leaf = hex"428038", big = true},
  mushrooms = {c = hex"cc5742", leaf = hex"ebe0c7", big = true}, wheat = {c = hex"e6c25c", leaf = hex"b2a84c"},
}
K.brick, K.metal = K.stone, K.ore               -- bricks take after the stone, metal after the ore
local BIOMES = {
  {name = "the Oakwood", wood = "oak", stone = "granite", ore = "iron", fiber = "moss", food = "berries"},
  {name = "the Golden Coast", wood = "maple", stone = "sandstone", ore = "gold", fiber = "reed", food = "melons"},
  {name = "the Pine North", wood = "pine", stone = "slate", ore = "silver", fiber = "straw", food = "mushrooms"},
  {name = "the Blossom Valley", wood = "cherry", stone = "marble", ore = "copper", fiber = "flax", food = "apples"},
  {name = "the Dark Hollow", wood = "ebony", stone = "basalt", ore = "cobalt", fiber = "lavender", food = "pumpkins"},
  {name = "the White Plains", wood = "birch", stone = "limestone", ore = "tin", fiber = "straw", food = "wheat"},
}
function K.land(x)                              -- four different lands from left to right
  if not W.lands then
    local pool = {1, 2, 3, 4, 5, 6}
    W.lands = {}
    for i = 1, 4 do W.lands[i] = remove(pool, rnd(#pool)) end
  end
  return BIOMES[W.lands[U.clamp(floor((x - W.cx + CFG.WORLD_R) / (CFG.WORLD_R * 2) * 4) + 1, 1, 4)]]
end
function K.color(kind, v)
  local d = K[kind] and K[kind][v]
  if not d then return {0.6, 0.6, 0.6} end
  return kind == "brick" and d.b or kind == "metal" and d.m or d.c
end
function K.name(kind, v) return v and v .. (({wood = " wood", ore = " ore", brick = " bricks"})[kind] or "") or KIND[kind] end
---- which varieties someone (a town or a person) has: owner.mix[kind][variety] = amount
function K.add(o, kind, v, q)
  if not v then return end
  o.mix = o.mix or {}
  local m = o.mix[kind] or {}
  o.mix[kind] = m
  m[v] = min(60, (m[v] or 0) + q)
end
function K.main(o, kind)                        -- the variety there is most of
  local b, bq
  for v, q in pairs(o and o.mix and o.mix[kind] or {}) do if q > 0 and (not bq or q > bq or q == bq and v < b) then b, bq = v, q end end
  return b
end
function K.local_(o, kind)                      -- main variety, or what grows in the area
  local base = kind == "brick" and "stone" or kind == "metal" and "ore" or kind
  return K.main(o, kind) or K.main(o, base) or K.land(o and o.x or W.cx)[base]
end
function K.use(o, kind, q, prefer)              -- takes q units, prefers one variety so buildings stay in style
  local m = o.mix and o.mix[kind]
  local v = prefer and m and (m[prefer] or 0) >= 1 and prefer or K.local_(o, kind)
  if m and m[v] then m[v] = m[v] - q if m[v] <= 0 then m[v] = nil end end
  return v
end
function K.move(a, b, kind, q) if q > 0 then K.add(b, kind, K.use(a, kind, q), q) end end      -- trade, loot, storing
function M.spend(n, k, q)                        -- uses material from the pocket, then from the town; returns the variety
  local i = n.inv[k] or 0
  local u = min(i, q)
  local v
  n.inv[k] = i - u
  if u > 0 then v = K.use(n, k, u) end
  if q > u and n.home then
    n.home.stock[k] = n.home.stock[k] - (q - u)
    v = K.use(n.home, k, q - u) or v
  end
  return v
end
