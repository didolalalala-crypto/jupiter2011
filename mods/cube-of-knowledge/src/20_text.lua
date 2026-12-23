---------------------------------------------------------------- names
local T = {}
function T.a(s) return (s:find("^[aeiouAEIOU]") and "an " or "a ") .. s end
local NAMES = U.split("Adam|Alice|Amber|Blake|Caleb|Chloe|Clara|Daisy|Dylan|Emma|Ethan|Finn|Flora|Grace|Hazel|Henry|Iris|Ivy|Jack|Leo|Lily|Lucy|Max|Milo|Nora|Oliver|Oscar|Owen|Quinn|River|Robin|Ruby|Sam|Theo|Willow|Zoe")
local PLACE = U.split("Oak|River|Stone|Raven|Silver|Iron|Wolf|Amber|High|Green|Storm|Fox")
local PLACE2 = U.split("ford|ton|bury|haven|wick|dale|bridge|field")
local LAND = U.split("Alb|Nor|Val|Mer|Cal|Bram|Est|Dun|Ard|Lor|Cor")
local LAND2 = U.split("oria|land|mark|ovia|avia|enia|gard|mere")
local TOOL1 = U.split("Storm|Night|Sun|Bone|Star|Frost|Thunder|Moon|Ember|Iron|Dawn")
local TOOL2 = U.split("biter|fang|breaker|song|maker|strike|edge|heart|hand|wing|claw|spark")
function T.person(used)
  for _ = 1, 60 do local n = U.pick(NAMES) if not used[n] then used[n] = true return n end end
  return U.pick(NAMES) .. " " .. rnd(2, 999)
end
local function fresh(list, a, b)                -- a name no other town or country has
  local n
  for _ = 1, 30 do
    n = U.pick(a) .. U.pick(b)
    local taken = false
    for _, o in ipairs(list) do if o.name == n then taken = true end end
    if not taken then break end
  end
  return n
end
function T.town() return fresh(W.towns, PLACE, PLACE2) end
function T.land() return fresh(W.nations, LAND, LAND2) end
function T.tower() return U.pick(PLACE) .. U.pick({" Tower", " Spire", " Heights", " Center"}) end
function T.word() return U.pick(TOOL1) .. U.pick(TOOL2) end

local KIND = {wood = "wood", stone = "stone", ore = "ore", fiber = "fiber", food = "food", brick = "bricks", metal = "metal"}
local TECH = {blade = "sharp stone", axe = "the axe", hammer = "the hammer", spear = "the spear", bow = "the bow", brick = "bricks", metal = "metal casting", pickaxe = "the pickaxe", sword = "the sword",
  seed = "farming", gear = "gears", forge = "the workshop", arch = "arches", cannon = "the cannon", engine = "the engine", flag = "banners", wheel = "the wheel", car = "the car", skyscraper = "the skyscraper"}
local function called(t, k) return t[k] or k end        -- the name of a thing; most are called what they are
local BUILD = {townhall = "town hall", monument = "Crystal Monument", arch = "triumphal arch", landmark = "great temple"}
local ERAS = {"First Age","Stone Age","Fire Age","Metal Age","Age of Kingdoms","Machine Age"}

---- conversation templates
local L = {
  hello = {"Hi {o}, I'm {n}.", "Hello {o}! My mind is so clear today."}, hello2 = {"Hi {o}!", "Nice to meet you, {o}."},
  site = {"I found {k} on the {d}, about {m} meters away.", "If you need {k}, look to the {d}, {m} meters."}, site2 = {"I'll remember that.", "I didn't know that place!"},
  tech = {"Let me teach you something: {t}.", "I tried it and it worked: {a} plus {b} gives you {t}."}, tech2 = {"So that's how it's done.", "We should tell everyone."},
  grudge = {"{e} hit me, and I haven't forgotten.", "Don't trust {e}."}, grudge2 = {"I'll keep that in mind.", "Maybe there was a reason?"},
  friend = {"{e} is a good person, they helped me.", "I like working with {e}."}, friend2 = {"I like them too.", "If you trust them, so do I."},
  hungry = {"I'm so hungry, we need to find food."}, hungry2 = {"I'm hungry too.", "We should build a farm."},
  war = {"We are at war with {c}, be careful.", "This war is hard, but {s} will not fall."}, war2 = {"I'm with you.", "This war should end.", "My weapon is ready."},
  peace = {"The peace with {c} is holding, that's good."}, peace2 = {"Peace pays better.", "Let's keep the walls strong anyway."},
  plan = {"We're building a {b} for {s}, give us a hand.", "Once the {b} is done, {s} will grow."}, plan2 = {"I'll bring materials.", "I'll carry, you place."},
  invent = {"I call my new tool the {i}. I designed it myself!", "The {i} works much better than the old one."}, invent2 = {"Make one for me too.", "Are you a genius?"},
  tower = {"The {i} touches the clouds.", "I helped build the {i}, floor by floor."}, tower2 = {"I'm a little afraid of heights.", "Ours should be even taller."},
  ride = {"I go everywhere with my {i} now.", "Want to see my {i}?"}, ride2 = {"Take me with you!", "I'm still walking everywhere."},
  cube = {"When the crystal burst, I suddenly started to think. You too?", "The crystal is gone, but it left something in our minds."}, cube2 = {"First it was dark, then there was light.", "I think it is testing us."},
  hand = {"An invisible hand lifted me, I swear.", "Someone is up there, watching us."}, hand2 = {"It happened to me too!", "Could it be the Creator?"},
  past = {"I'll never forget day {x}: {y}."}, past2 = {"How could I forget.", "A lot changed that day."},
  era = {"We live in the {z} now, that was quick.", "Our children will be smarter than us."}, era2 = {"We're only getting started."},
  sad = {"{e} is gone. I miss them."}, sad2 = {"We won't forget them.", "I'm sorry for your loss."},
  bump = {"It almost worked, I'll try again.", "My hands aren't skilled enough yet."},
  wake = {"I think, therefore I am.", "Everything just became clear.", "First food, then shelter. That's the plan.", "If we work together, we can build a city here.", "Where are the stone, wood and food?", "So this is the world."},
  fight = {"This is for {s}!", "Stand back!"}, hurt = {"Who did that?", "Ouch! I won't forget this."},
}
