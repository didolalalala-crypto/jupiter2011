---------------------------------------------------------------- materials
-- Every resource comes in several varieties. They differ in color, quality and style, and each
-- region of the world has its own, so towns and tools look like the land they come from.
local K, S = {}, {}                             -- materials, and the towns that use them
K.wood = {
  oak    = {c = {0.60, 0.41, 0.22}, bark = {0.36, 0.25, 0.15}, leaf = {0.28, 0.52, 0.20}, tree = "round", roof = "gable", wall = "frame", q = 1.05},
  pine   = {c = {0.74, 0.55, 0.33}, bark = {0.40, 0.26, 0.17}, leaf = {0.13, 0.38, 0.26}, tree = "cone", roof = "steep", wall = "log", q = 0.98},
  birch  = {c = {0.86, 0.79, 0.64}, bark = {0.90, 0.88, 0.83}, leaf = {0.60, 0.72, 0.28}, tree = "tall", roof = "hip", wall = "plank", q = 0.97},
  cherry = {c = {0.60, 0.27, 0.20}, bark = {0.33, 0.19, 0.17}, leaf = {0.96, 0.66, 0.76}, tree = "blossom", roof = "pagoda", wall = "panel", q = 1.00},
  ebony  = {c = {0.30, 0.21, 0.19}, bark = {0.18, 0.14, 0.14}, leaf = {0.30, 0.42, 0.33}, tree = "twisted", roof = "gothic", wall = "plank", q = 1.10},
  maple  = {c = {0.70, 0.45, 0.26}, bark = {0.42, 0.33, 0.27}, leaf = {0.86, 0.42, 0.14}, tree = "round", roof = "barn", wall = "plank", q = 1.02},
}
K.stone = {
  granite   = {c = {0.60, 0.57, 0.57}, b = {0.66, 0.31, 0.24}, q = 1.02},
  sandstone = {c = {0.84, 0.71, 0.48}, b = {0.80, 0.55, 0.32}, q = 0.95, roof = "flat"},
  slate     = {c = {0.40, 0.46, 0.54}, b = {0.42, 0.33, 0.36}, q = 1.04},
  marble    = {c = {0.90, 0.89, 0.87}, b = {0.86, 0.74, 0.68}, q = 0.98, roof = "dome"},
  basalt    = {c = {0.29, 0.29, 0.33}, b = {0.38, 0.22, 0.22}, q = 1.08},
  limestone = {c = {0.80, 0.78, 0.68}, b = {0.75, 0.48, 0.36}, q = 0.96},
}
K.ore = {
  copper = {c = {0.80, 0.45, 0.24}, m = {0.86, 0.52, 0.30}, q = 0.94},
  iron   = {c = {0.56, 0.38, 0.32}, m = {0.62, 0.66, 0.71}, q = 1.04},
  gold   = {c = {0.93, 0.74, 0.22}, m = {0.97, 0.80, 0.30}, q = 0.90},
  silver = {c = {0.78, 0.81, 0.87}, m = {0.87, 0.90, 0.95}, q = 0.98},
  cobalt = {c = {0.25, 0.40, 0.76}, m = {0.40, 0.54, 0.84}, q = 1.10},
  tin    = {c = {0.66, 0.69, 0.62}, m = {0.75, 0.77, 0.71}, q = 0.96},
}
K.fiber = {
  straw    = {c = {0.86, 0.72, 0.34}, tip = {0.95, 0.85, 0.50}},
  reed     = {c = {0.62, 0.62, 0.34}, tip = {0.46, 0.30, 0.18}},
  flax     = {c = {0.84, 0.80, 0.68}, tip = {0.45, 0.55, 0.92}},
  moss     = {c = {0.42, 0.56, 0.28}, tip = {0.58, 0.72, 0.36}},
  lavender = {c = {0.58, 0.52, 0.62}, tip = {0.68, 0.45, 0.88}},
}
K.food = {
  berries   = {c = {0.80, 0.16, 0.26}, leaf = {0.24, 0.46, 0.22}, form = "bush", crop = {0.36, 0.60, 0.24}},
  apples    = {c = {0.88, 0.22, 0.18}, leaf = {0.34, 0.58, 0.24}, form = "tree", crop = {0.52, 0.66, 0.26}},
  pumpkins  = {c = {0.94, 0.52, 0.14}, leaf = {0.28, 0.48, 0.20}, form = "ground", crop = {0.90, 0.50, 0.15}},
  melons    = {c = {0.36, 0.66, 0.26}, leaf = {0.26, 0.50, 0.22}, form = "ground", crop = {0.40, 0.70, 0.30}},
  mushrooms = {c = {0.80, 0.34, 0.26}, leaf = {0.92, 0.88, 0.78}, form = "shroom", crop = {0.76, 0.58, 0.44}},
  wheat     = {c = {0.90, 0.76, 0.36}, leaf = {0.70, 0.66, 0.30}, form = "bush", crop = {0.92, 0.78, 0.36}},
}
K.brick, K.metal = K.stone, K.ore               -- bricks take after the stone, metal after the ore
local DEFAULT = {wood = "oak", stone = "granite", ore = "iron", fiber = "straw", food = "berries", brick = "granite", metal = "iron"}

local BIOMES = {
  {name = "the Oakwood",         wood = "oak",    stone = "granite",   ore = "iron",   fiber = "moss",     food = "berries"},
  {name = "the Golden Coast",    wood = "maple",  stone = "sandstone", ore = "gold",   fiber = "reed",     food = "melons"},
  {name = "the Pine North",      wood = "pine",   stone = "slate",     ore = "silver", fiber = "straw",    food = "mushrooms"},
  {name = "the Blossom Valley",  wood = "cherry", stone = "marble",    ore = "copper", fiber = "flax",     food = "apples"},
  {name = "the Dark Hollow",     wood = "ebony",  stone = "basalt",    ore = "cobalt", fiber = "lavender", food = "pumpkins"},
  {name = "the White Plains",    wood = "birch",  stone = "limestone", ore = "tin",    fiber = "straw",    food = "wheat"},
}
function K.seedLands()                          -- four different lands from left to right
  local pool = {}
  for i = 1, #BIOMES do pool[i] = i end
  W.lands = {}
  for i = 1, 4 do W.lands[i] = remove(pool, rnd(#pool)) end
end
function K.land(x)
  if not W.lands then K.seedLands() end
  local i = floor((x - W.cx + CFG.WORLD_R) / (CFG.WORLD_R * 2) * 4) + 1
  return BIOMES[W.lands[U.clamp(i, 1, 4)]]
end
function K.color(kind, v)
  local d = K[kind] and (K[kind][v] or K[kind][DEFAULT[kind]])
  if not d then return {0.6, 0.6, 0.6} end
  return kind == "brick" and d.b or kind == "metal" and d.m or d.c
end
function K.q(kind, v) local d = K[kind] and K[kind][v] return d and d.q or 1 end
local SUFFIX = {wood = " wood", ore = " ore", brick = " bricks"}
function K.name(kind, v)
  if not v or not (K[kind] and K[kind][v]) then return KIND[kind] end
  return v .. (SUFFIX[kind] or "")
end

---- which varieties someone (a town or a person) has: owner.mix[kind][variety] = amount
function K.add(o, kind, v, q)
  if not v then return end
  o.mix = o.mix or {}
  local m = o.mix[kind]
  if not m then m = {}; o.mix[kind] = m end
  m[v] = min(60, (m[v] or 0) + q)
end
function K.main(o, kind)                        -- the variety there is most of
  local m = o and o.mix and o.mix[kind]
  local b, bq
  if m then for v, q in pairs(m) do if q > 0 and (not bq or q > bq or (q == bq and v < b)) then b, bq = v, q end end end
  return b
end
function K.local_(o, kind)                      -- main variety, or what grows in the area
  local b = K.main(o, kind)
  if b then return b end
  local base = kind == "brick" and "stone" or kind == "metal" and "ore" or kind
  return K.main(o, base) or K.land(o and o.x or W.cx)[base] or DEFAULT[kind]
end
function K.use(o, kind, q, prefer)              -- takes q units, prefers one variety so buildings stay in style
  local m = o.mix and o.mix[kind]
  local v = prefer and m and (m[prefer] or 0) >= 1 and prefer or K.local_(o, kind)
  if m and m[v] then m[v] = m[v] - q if m[v] <= 0 then m[v] = nil end end
  return v
end
function K.move(a, b, kind, q)                  -- trade, loot, storing
  if q <= 0 then return end
  local v = K.use(a, kind, q)
  K.add(b, kind, v, q)
end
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
