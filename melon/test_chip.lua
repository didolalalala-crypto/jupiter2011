-- ===================== SYMBIOTE CHIP TEST =====================
-- Paste this at the END of a Lua Chip's code, save, put 1-2 people
-- near the camera, activate the chip and wait ~15 seconds.
-- Then send a screenshot of the CONSOLE (E, W and I all on).
-- It finds out: how values come back from the game, what people are
-- called, whether touch events work, and how much work a tick allows.
-- ==============================================================

local T = { t = 0, step = 0, work = 50, lastWork = 0, plate = nil, touched = 0, done = {} }

local function say(s) print("[TEST] " .. s) end
local function kind(v)
  if type(v) == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = tostring(k) if #keys >= 4 then break end end
    return "table{" .. table.concat(keys, ",") .. "}"
  end
  return type(v) .. "=" .. tostring(v)
end

function OnInit()
  say("start")
  say("__entity_raw: " .. type(__entity_raw) .. "  input: " .. type(input) .. "  spawn: " .. type(spawn))
  local cx, cy = camera.getPosition()
  say("camera.getPosition: " .. kind(cx) .. " " .. kind(cy))
  spawn.create("plastic_plate", (cx or 0) + 0.5, (cy or 0) + 1)
end

function OnSpawned(rid, list, reason)
  if list == nil or list[1] == nil then say("spawn FAILED: " .. tostring(reason)) return end
  local e = list[1]
  say("spawned: " .. kind(e) .. "  id=" .. tostring(e._id))
  T.plate = e
  local x, y = e:getPosition()
  say("getPosition: " .. kind(x) .. " " .. kind(y))
  local vx, vy = e:getVelocity()
  say("getVelocity: " .. kind(vx) .. " " .. kind(vy))
  local a, b, c, d = e:getFullBounds()
  say("getFullBounds: " .. kind(a) .. " " .. kind(b) .. " " .. kind(c) .. " " .. kind(d))
  local sx, sy = e:getScale()
  say("getScale: " .. kind(sx) .. " " .. kind(sy) .. "  health: " .. kind(e:getHealth()))
  e:setColor(0, 0, 0, 1)
  e:setScale(2, 0.5)
  local ok1, err1 = pcall(function()
    e:subscribeCollisionEnter(function(other)
      T.touched = T.touched + 1
      if T.touched <= 6 then
        local o = other
        say("TOUCH: " .. tostring(o and o:getName()) .. " id=" .. tostring(o and o._id))
      end
    end)
  end)
  say("collision events: " .. (ok1 and "OK" or ("NO " .. tostring(err1))))
end

function OnTick()
  T.t = T.t + 1
  -- 1) what is in the world, and what people are called
  if T.t == 20 then
    local ids = entity.all()
    say("entity.all: " .. kind(ids) .. " count=" .. tostring(ids and #ids))
    local cx, cy = camera.getPosition()
    local shown = 0
    for i = 1, #ids do
      local id = ids[i]
      if type(id) == "table" then id = id._id end
      local e = Entity(id)
      local x, y = e:getPosition()
      if type(x) == "number" and math.abs(x - cx) < 6 and math.abs(y - cy) < 6 and shown < 16 then
        shown = shown + 1
        local kids = e:getChildren()
        say(string.format("  %s kids=%s hp=%s", tostring(e:getName()), tostring(type(kids) == "table" and #kids or kids), tostring(e:getHealth())))
      end
    end
  end
  -- 2) push the plate sideways: does setVelocity move it?
  if T.plate and T.t == 40 then
    T.plate:setVelocity(3, 2)
    say("pushed the plate (it should fly to the right)")
  end
  -- 3) how much work fits in one tick: it does more every second;
  --    the last number printed before it stops (or errors) is the limit
  if T.t > 60 then
    local x = 0
    for i = 1, T.work do x = x + i * 0.5 end
    if T.t % 30 == 0 then
      say("work per tick OK: about " .. (T.work * 4) .. " instructions")
      T.work = T.work * 2
    end
  end
end
