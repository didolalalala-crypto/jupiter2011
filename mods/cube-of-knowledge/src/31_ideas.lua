---------------------------------------------------------------- the second tree of ideas
-- What they know becomes a part of the next idea: rope and stone make a wheel, a wheel and an
-- engine make a car. As before nobody is told the recipes; they are found by trying.
local MORE = {
  -- idea = {part, part, difficulty, name}
  wheel = {"rope", "stone", 0.15, "the wheel"},        cart = {"wheel", "wood", 0.18, "the cart"},
  paper = {"fiber", "stone", 0.15, "paper"},           glass = {"ore", "stone", 0.30, "glass"},
  cooking = {"fire", "food", 0.05, "cooking"},         paint = {"food", "stone", 0.08, "paint"},
  steel = {"fire", "metal", 0.45, "steel"},            concrete = {"brick", "stone", 0.40, "concrete"},
  music = {"fiber", "metal", 0.30, "music"},           clock = {"gear", "glass", 0.50, "clocks"},
  lens = {"glass", "glass", 0.45, "the telescope"},    printing = {"gear", "paper", 0.50, "printing"},
  medicine = {"food", "glass", 0.45, "medicine"},      greenhouse = {"glass", "wood", 0.40, "greenhouses"},
  aqueduct = {"arch", "stone", 0.42, "aqueducts"},     bike = {"metal", "wheel", 0.45, "the bicycle"},
  balloon = {"fire", "flag", 0.40, "the hot air balloon"}, car = {"engine", "wheel", 0.72, "the car"},
  drill = {"engine", "steel", 0.72, "the drill"},      skyscraper = {"concrete", "steel", 0.70, "skyscrapers"},
  power = {"engine", "ore", 0.74, "electricity"},      light = {"glass", "power", 0.76, "electric light"},
  elevator = {"power", "rope", 0.78, "the elevator"},  tank = {"cannon", "engine", 0.78, "the tank"},
  plane = {"engine", "flag", 0.80, "the airplane"},    radio = {"metal", "power", 0.80, "the radio"},
  computer = {"paper", "power", 0.84, "the computer"}, laser = {"lens", "power", 0.86, "the laser"},
  robot = {"computer", "engine", 0.88, "robots"},      rocket = {"computer", "steel", 0.92, "the rocket"},
}
for t, d in pairs(MORE) do
  RECIPES[U.pair(d[1], d[2])] = t
  HOW[t] = {d[1], d[2]}
  HARDNESS[t], TECH[t] = d[3], d[4]
end
local NEWPART = {"wheel", "glass", "paper", "steel", "concrete", "arch", "flag", "engine", "cannon", "power", "lens", "computer"}
local ISPART = {}
for _, x in ipairs(NEWPART) do PART[#PART + 1] = x end
for _, x in ipairs(PART) do ISPART[x] = true end
for k, v in pairs({wheel = "wheels", glass = "glass", paper = "paper", steel = "steel", concrete = "concrete", arch = "arches", flag = "cloth",
  engine = "engines", cannon = "cannons", power = "electricity", lens = "lenses", computer = "computers"}) do PARTNAME[k] = v end
GEAR.drill = {use = "gather", p = 3.4, c = {metal = 3}}
GEAR.laser = {use = "fight", p = 4.6, c = {metal = 3, ore = 1}, far = 10}
TOOL.drill, TOOL.laser = "drill", "laser"

local learnTech, untried, practice = M.learnTech, M.untried, M.practice
function M.learnTech(n, t, from)
  local ok = learnTech(n, t, from)
  if ok and ISPART[t] then n.lead = t end        -- a new part: what else can be made with it?
  return ok
end
function M.untried(n)                            -- follows the newest clue first, then tries anything
  local l = n.lead
  if l and M.can(n, l) and rnd() < 0.75 then
    local c = {}
    for _, t in ipairs({RAW, PART}) do for _, x in ipairs(t) do
      if M.can(n, x) then
        local k = U.pair(l, x)
        if not n.tried[k] and not (n.home and n.home.tried[k]) and not (RECIPES[k] and n.know[RECIPES[k]]) then c[#c + 1] = {l, x, k} end
      end
    end end
    if #c > 0 then local p = U.pick(c) return p[1], p[2], p[3] end
    n.lead = nil
  end
  return untried(n)
end
function M.practice(n, sk, d) return practice(n, sk, n.know.printing and d * 1.4 or d) end   -- books help
function M.iq(n)
  local c = 0
  for _, a in ipairs(ACTS) do c = c + min(1, n.cnt[a] / 12) end
  local s = 0
  for _, v in pairs(n.skill) do s = s + v end
  local k = U.count(n.know)
  n.iq = max(n.iq or 0, floor(80 + 35 * c / #ACTS + 6 * s + 2.5 * min(k, 18) + 1.3 * max(0, k - 18)))
  return n.iq
end
ERAS[7], ERAS[8] = "Electric Age", "Space Age"
function W.era()
  local t = W.tech
  if t.rocket then return 8 elseif t.power then return 7 elseif t.engine then return 6
  elseif t.metal and #W.nations > 0 and U.count(t) >= 12 then return 5 elseif t.metal then return 4
  elseif t.fire then return 3 elseif U.any(t) then return 2 end
  return 1
end

---- towers get a name of their own
local TOWER1 = {"Hawk", "Crown", "Sky", "Comet", "Lion", "Aurora", "Titan", "Lotus", "Phoenix", "Summit", "Harbor", "Zenith", "Raven", "Jade"}
local TOWER2 = {"Tower", "Heights", "Spire", "Plaza", "Building", "Center"}
function T.tower() return U.pick(TOWER1) .. " " .. U.pick(TOWER2) end
