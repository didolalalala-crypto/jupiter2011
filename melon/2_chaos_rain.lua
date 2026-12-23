-- =============================================================
--  CHAOS RAIN  -  Melon Playground Lua Chip
-- =============================================================
--  Random items, weapons and bombs keep falling from the sky.
--  Every so often a SLOW MOTION moment slows the game down for
--  a few seconds. Time goes back to normal when the chip is
--  turned off or deleted.
--
--  Inputs (optional):
--    inputs.num.rate  -> items per second (default 1.5)
--  Outputs:
--    outputs.num.dropped   -> total items dropped
--    outputs.string.status
-- =============================================================

-- ---------- SETTINGS ----------
local AREA          = 30    -- how far left/right of the camera
local HEIGHT        = 20    -- how high above the camera
local DEFAULT_RATE  = 1.5   -- items per second
local SLOWMO_EVERY  = 25    -- seconds between slow motion moments
local SLOWMO_LENGTH = 4     -- real seconds a slow motion lasts
local SLOWMO_SPEED  = 0.3   -- time scale during slow motion (1 = normal)

local ITEMS = {
    "crate", "barrel", "barrel_1", "tea_box", "waste_barrel",
    "knife", "sword", "hammer", "chainsaw", "pistol", "machine_gun",
    "fragmentation_grenade", "sticky_bomb", "push_grenade",
    "freezing_grenade", "smoke_grenade", "landmine",
    "living_melon", "living_pumpkin",
}

-- ---------- STATE ----------
local carry      = 0
local lastTime   = 0
local dropped    = 0
local lastSlowmo = 0      -- game time when the last slow motion ended
local slowStart  = 0      -- real clock time when slow motion started
local inSlowmo   = false

local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end

local function normalTime()
    if inSlowmo then env.setTimeScale(1) end
    inSlowmo = false
end

function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    lastTime   = env.time()
    lastSlowmo = lastTime
    print("Chaos rain started!")
end

function OnTick()
    local now = env.time()
    local dt = now - lastTime
    lastTime = now
    if dt < 0 or dt > 1 then dt = 0 end

    -- rain items
    carry = carry + dt * math.max(0, inNum("rate", DEFAULT_RATE))
    local cx, cy = camera.getPosition()
    cx = cx or 0; cy = cy or 0
    local limit = 5   -- at most 5 items per tick
    while carry >= 1 and limit > 0 do
        carry = carry - 1
        limit = limit - 1
        local alias = ITEMS[math.random(1, #ITEMS)]
        local x = cx + (math.random() * 2 - 1) * AREA
        spawn.createWithAngle(alias, x, cy + HEIGHT, math.random(0, 359))
        dropped = dropped + 1
    end

    -- slow motion (env.time is slowed by the time scale, so its length
    -- is measured with the real clock, env.systemTime)
    local real = env.systemTime() or now
    if not inSlowmo and now - lastSlowmo >= SLOWMO_EVERY then
        inSlowmo = true
        slowStart = real
        env.setTimeScale(SLOWMO_SPEED)
        print("SLOW MOTION!")
    elseif inSlowmo and real - slowStart >= SLOWMO_LENGTH then
        normalTime()
        lastSlowmo = now
    end

    outputs.num.dropped = dropped
    outputs.string.status = inSlowmo and "SLOW MOTION" or "Chaos"
end

function OnDeactivated() normalTime() end
function OnDestroy() normalTime() end
