---------------------------------------------------------------- names
local T = {}
function T.a(s) return (s:find("^[aeiouAEIOU]") and "an " or "a ") .. s end
local NAMES = {"Adam","Alice","Amber","Archie","Ash","Aurora","Blake","Brooke","Caleb","Charlie","Chloe","Clara","Daisy","Dylan",
  "Edith","Eleanor","Elliot","Emma","Ethan","Finn","Flora","Frank","George","Grace","Hannah","Harry","Hazel","Henry","Iris","Isaac",
  "Ivy","Jack","Jasper","Jude","Leo","Lily","Logan","Lucy","Mason","Max","Milo","Nora","Oliver","Olive","Oscar","Owen","Penny",
  "Quinn","Riley","River","Robin","Rose","Rowan","Ruby","Sam","Scarlett","Theo","Violet","Willow","Zoe"}
local PLACE = {"Oak","River","Stone","Ash","Raven","Silver","Iron","Wolf","Winter","Amber","High","Green","Black","Bright","Storm","Elm","Fox","Maple"}
local PLACE2 = {"ford","ton","bury","haven","wick","dale","bridge","field","port","brook","cliff","gate"}
local LAND = {"Alb","Nor","Val","Mer","Cal","Bram","Est","Dun","Kess","Thal","Wes","Ard","Lor","Cor"}
local LAND2 = {"oria","land","mark","ovia","avia","enia","gard","mere"}
local TOOL1 = {"Storm","Night","Sun","Bone","Star","Frost","Thunder","Quick","Grim","Wild","Moon","Ember","Iron","Dawn"}
local TOOL2 = {"biter","fang","breaker","song","maker","strike","edge","heart","hand","wing","claw","spark"}
function T.person(used)
  for _ = 1, 60 do local n = U.pick(NAMES) if not used[n] then used[n] = true return n end end
  for i = 2, 99 do                              -- everyone is taken: "Ruby II", "Leo III" ...
    local n = U.pick(NAMES) .. " " .. (({[2]="II",[3]="III",[4]="IV",[5]="V",[6]="VI",[7]="VII",[8]="VIII",[9]="IX"})[i] or tostring(i))
    if not used[n] then used[n] = true return n end
  end
  return "Nameless"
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
function T.word() return U.pick(TOOL1) .. U.pick(TOOL2) end

local KIND = {wood="wood", stone="stone", ore="ore", fiber="fiber", food="food", brick="bricks", metal="metal"}
local TOOL = {axe="axe", hammer="hammer", spear="spear", bow="bow", pickaxe="pickaxe", sword="sword", cannon="cannon", engine="engine"}
local TECH = {fire="fire", blade="sharp stone", axe="the axe", hammer="the hammer", rope="rope", spear="the spear", bow="the bow",
  brick="bricks", metal="metal casting", pickaxe="the pickaxe", sword="the sword", seed="farming", gear="gears", forge="the workshop",
  arch="arches", cannon="the cannon", engine="the engine", flag="banners"}
local PARTNAME = {fire="fire", blade="sharp stone", rope="rope", gear="gears", brick="bricks", metal="metal"}
local BUILD = {hut="hut", house="house", farm="farm", workshop="workshop", tower="tower", wall="wall",
  townhall="town hall", castle="castle", factory="factory", monument="Cube Monument",
  campfire="campfire", well="well", market="market", windmill="windmill", school="school", statue="statue"}
local ERAS = {"First Age","Stone Age","Fire Age","Metal Age","Age of Kingdoms","Machine Age"}

---- conversation templates
local L = {
  hello = {"Hi {o}, I'm {n}.", "Hello {o}! My mind is so clear today.", "Hey {o}, good to see you.", "{o}, come and talk with me."},
  hello2 = {"Hi {o}!", "Hello {o}, nice to meet you.", "I was looking for you, {o}.", "Welcome, {o}."},
  site = {"I found {k} on the {d}, about {m} meters away.", "If you need {k}, look to the {d}, {m} meters.", "Keep in mind: there is {k} on the {d}."},
  site2 = {"I'll remember that.", "Thanks, I'll check it out.", "I didn't know that place!", "Got it, I won't forget."},
  tech = {"Let me teach you something: {t}.", "I tried it and it worked: {a} plus {b} gives you {t}.", "I figured out {t}, watch me."},
  tech2 = {"Incredible, I can do it too!", "So that's how it's done.", "We should tell everyone.", "I see, let me try it as well."},
  skill = {"One thing I noticed about {w}: it works when you don't rush.", "Come, I'll show you how {w} is done.", "I made many mistakes, but I learned {w}."},
  skill2 = {"That opened my eyes.", "I'll do it that way too.", "I learn so much from you."},
  grudge = {"{e} hit me, and I haven't forgotten.", "Don't trust {e}.", "{e} had better stay away from me."},
  grudge2 = {"I'll keep that in mind.", "Maybe there was a reason?", "I haven't heard good things about {e} either."},
  friend = {"{e} is a good person, they helped me.", "I like working with {e}."},
  friend2 = {"I like them too.", "I'd like to meet them.", "If you trust them, so do I."},
  hungry = {"I'm so hungry, we need to find food.", "Let's get some food before anything else."},
  hungry2 = {"I'm hungry too.", "We should build a farm.", "Hold on a little, we'll find some."},
  war = {"We are at war with {c}, be careful.", "This war is hard, but {s} will not fall.", "I wish we could talk to {c}."},
  war2 = {"I'm with you.", "This war should end.", "My weapon is ready.", "I haven't forgotten the ones we lost."},
  peace = {"The peace with {c} is holding, that's good.", "Trading with {c} helps us."},
  peace2 = {"I hope it stays that way.", "Peace pays better.", "Let's keep the walls strong anyway."},
  plan = {"We're building a {b} for {s}, give us a hand.", "Our next job is the {b}.", "Once the {b} is done, {s} will grow."},
  plan2 = {"I'll bring materials.", "Let's start right away.", "I'll carry, you place."},
  invent = {"I call my new tool the {i}. I designed it myself!", "The {i} works much better than the old one."},
  proud = {"Have you seen the {i}? I designed it.", "The {i} was my idea.", "Everyone is talking about the {i}. I made it!"},
  proud2 = {"I want one too.", "How did you come up with that?", "You should show it to everyone."},
  tower = {"From the top of the {i} you can see the whole world.", "The {i} touches the clouds.", "I helped build the {i}, floor by floor."},
  tower2 = {"I'm a little afraid of heights.", "Ours should be even taller.", "What a view that must be."},
  ride = {"I go everywhere with my {i} now.", "My {i} is so much faster than walking.", "Want to see my {i}?"},
  ride2 = {"Take me with you!", "Looks fast.", "I'm still walking everywhere."},
  invent2 = {"Make one for me too.", "How did you come up with that?", "Are you a genius?"},
  cube = {"When the cube rose, I suddenly started to think. You too?", "What was there before the cube, do you remember?", "The cube is gone, but it left something in our minds."},
  cube2 = {"First it was dark, then there was light.", "I don't remember, as if I never was.", "Maybe it will come back.", "I think it is testing us."},
  hand = {"An invisible hand lifted me, I swear.", "Someone is up there, watching us.", "Sometimes something pulls me and I can't see it."},
  hand2 = {"It happened to me too!", "Could it be the Creator?", "Don't be afraid, maybe it's only playing."},
  past = {"I'll never forget day {x}: {y}.", "I still think about it: {y}."},
  past2 = {"How could I forget.", "It feels like yesterday.", "A lot changed that day."},
  era = {"We live in the {z} now, that was quick.", "Our children will be smarter than us."},
  era2 = {"We're only getting started.", "I wonder what tomorrow brings."},
  sad = {"{e} is gone. I miss them.", "I couldn't do anything for {e}."},
  sad2 = {"We won't forget them.", "I'm sorry for your loss.", "Let's carve their name somewhere."},
  bump = {"It almost worked, I'll try again.", "I nearly had it!", "My hands aren't skilled enough yet."},
  wake = {"I think, therefore I am.", "Everything just became clear.", "First food, then shelter. That's the plan.", "The cube gave us minds, let's not waste them.",
    "If we work together, we can build a city here.", "Let's look around: where are the stone, wood and food?", "I know how to use these hands. Let's begin.", "So this is the world. There is so much to understand."},
  recall = {"I remember... I have lived before.", "I know this place!", "My memories are back."},
  fight = {"This is for {s}!", "Stand back!", "Leave us alone!"},
  hurt = {"Who did that?", "Ouch! I won't forget this."},
  gift = {"Something fell from the sky! Is it for us?", "The Creator sent us a gift.", "Look, we can use this!"},
  yes = {"The Creator has spoken, let's listen.", "I heard you: {q}.", "As you wish."},
  no = {"I don't trust you, voice in the sky.", "No. I make my own decisions.", "I haven't forgotten the day you threw me around."},
}
local WORK = {gather="gathering", build="building", fight="fighting", craft="crafting"}
