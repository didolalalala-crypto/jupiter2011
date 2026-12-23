-- Pastes the pieces into one chip, as on the phone, and plays.
-- run: luajit test/pieces.lua [pieces/piece | long_pieces/long | two_pieces/part]   (from inside this folder)
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local fails = 0
local function check(ok, what) if not ok then fails = fails + 1 end print((ok and "  pass  " or "  FAIL  ") .. what) end
local function read(p) local f = assert(io.open(p)) local s = f:read("*a") f:close() return s end
local NAME = arg[1] or "pieces/piece"
local t = {}
for i = 1, 9 do
  local f = io.open(NAME .. i .. ".txt")
  if not f then break end
  f:close()
  t[i] = read(NAME .. i .. ".txt")
  check(#t[i] < 131072, "piece " .. i .. " fits into one paste: " .. #t[i] .. " characters")
end
local _, lines = table.concat(t):gsub("\n", "")
print("  " .. NAME .. ": together " .. lines .. " lines")
for _, g in ipairs({{"pasted directly", function(s) return s end, ""}, {"line breaks lost at the ends", function(s) return (s:gsub("%s+$", "")) end, ""}, {"extra empty lines", function(s) return s end, "\n\n"}}) do
  local s = {}
  for i = 1, #t do s[i] = g[2](t[i]) end
  local p = os.tmpname()
  local f = assert(io.open(p, "w")) f:write(table.concat(s, g[3])) f:close()
  local m = Mock.new({profile = g[1] == "extra empty lines" and "min" or "full", seed = 5})
  m.env.inputs.entity.block = m.make("box", 3, 0.5)
  m.load(p)
  m.run(3)
  m.env.OnActivated()
  m.run(12)
  check((m.env.outputs.num.population or 0) >= 6, g[1] .. ": people awake " .. tostring(m.env.outputs.num.population))
  m.env.inputs.num.speed = 20
  m.run(70)
  check(#m.errs == 0, "no errors " .. tostring(m.errs[1] or ""))
  check((m.env.outputs.string.status or ""):find("Towns [1-9]"), m.env.outputs.string.status)
end
if NAME ~= "pieces/piece" then                    -- no piece is cut inside a function
  for i = 1, #t do local ok, e = (loadstring or load)(t[i]) check(ok, "piece " .. i .. " is not cut inside a function " .. tostring(e or "")) end
end
if NAME:find("two") then                         -- a missing part, or two different chips
  local function alone(i)
    local m = Mock.new({profile = "full", seed = 5})
    local ok, e = pcall(function() m.load(NAME .. i .. ".txt") m.run(2) end)
    return tostring(e or m.log[1] and m.log[1][2])
  end
  check(alone(1):find("PART 2 IS MISSING", 1, true), "part 1 alone says: " .. alone(1))
  check(alone(2):find("PART 1 IS MISSING", 1, true), "part 2 alone says: " .. alone(2))
end
print(fails == 0 and "ALL PASSED" or fails .. " FAILED")
os.exit(fails == 0 and 0 or 1)
