-- Plays with the very file that is pasted into the chip. Its inner names are shortened, so only what a player can see is checked.
-- run: luajit test/chip.lua [seed]   (from inside this folder, after tools/chip.py)
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local FILE = "CubeOfKnowledge_CHIP.txt"
local fails = 0
local function check(ok, what) if not ok then fails = fails + 1 end print((ok and "  pass  " or "  FAIL  ") .. what) end
local f = io.open(FILE) local src = f:read("*a") f:close()
local _, lines = src:gsub("\n", "")
local longest, text = 0, 0
for l in src:gmatch("[^\n]+") do longest = math.max(longest, #l) end
for t in src:gmatch('"([^"\n]*)"') do text = math.max(text, #t) end
check(#src + lines <= 98000 and src:sub(-6) == "--END\n", #src .. " characters in " .. lines .. " lines: fits into a chip")
check(not src:find("[\128-\255]") and not src:find("[[", 1, true) and longest < 700 and text < 600, "plain text, nothing packed (longest line " .. longest .. ", longest text " .. text .. ")")
local WORDS = {}                                 -- every word the readable script knows
f = io.open("CubeOfKnowledge.lua") for w in f:read("*a"):gmatch("%a+") do WORDS[w:lower()] = true end f:close()
local seeds = arg[1] and {tonumber(arg[1])} or {1, 2, 3}
for _, seed in ipairs(seeds) do
  math.randomseed(seed)
  local m = Mock.new({profile = "full", seed = seed, hills = seed % 2 == 0, real = seed ~= 2, silent = seed == 3, batch = seed == 3})
  local mine = {}
  for i, k in ipairs({"melon", "corn", "space_robot", "human", "melon", "melon", "corn"}) do mine[i] = m.make(k, -16 + i * 4, 0.95) end
  m.load(FILE)
  m.run(5) m.env.OnActivated() m.run(9)
  check(m.env.outputs.num.population == 7, "seed " .. seed .. ": the player's 7 NPCs are awake: " .. m.env.outputs.num.population)
  m.env.inputs.num.speed = 20
  local worst, sum, n = 0, 0, 0
  for _ = 1, 20 * 150 do local t = os.clock() m.tick() t = os.clock() - t worst = math.max(worst, t) sum, n = sum + t, n + 1 end
  check(#m.errs == 0, "50 minutes without errors " .. tostring(m.errs[1] or ""))
  local c, odd = {}, nil
  for _, l in ipairs(m.log) do
    for k, p in pairs({discoveries = "DISCOVERY", inventions = "INVENTION", wars = "WAR!", buildings = "New building", countries = "The country of", children = "A child", vehicles = " built the ", towers = "SKYSCRAPER"}) do
      if l[2]:find(p, 1, true) then c[k] = (c[k] or 0) + 1 end
    end
    if l[2]:sub(1, 1) == "[" then c.talk = (c.talk or 0) + 1 end
    if not l[2]:find("[bridge]", 1, true) then for w in l[2]:gsub("'%a+", ""):gmatch("%a+") do if not WORDS[w:lower()] and w:sub(1, 1) == w:sub(1, 1):lower() then odd = w .. " in: " .. l[2] end end end
  end
  local o = {}
  for k, v in pairs(c) do o[#o + 1] = v .. " " .. k end
  table.sort(o)
  print("   " .. table.concat(o, ", ") .. " | " .. m.env.outputs.string.status .. (" | %.1f ms per tick, slowest %.0f"):format(sum / n * 1000, worst * 1000))
  check((c.buildings or 0) >= 8 and (c.discoveries or 0) >= 10 and (c.inventions or 0) >= 1 and (c.countries or 0) >= 1 and (c.talk or 0) > 100, "a living world")
  check(not odd, "everything they say is made of known words " .. tostring(odd or ""))
end
print(fails == 0 and "ALL PASSED" or fails .. " FAILED")
os.exit(fails == 0 and 0 or 1)
