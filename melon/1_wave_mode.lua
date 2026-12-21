-- =============================================================
--  WAVE MODE (Survival)  -  Melon Playground Lua Chip
-- =============================================================
--  Each wave drops living creatures and weapons from the sky
--  around the camera. When every creature is dead (or time runs
--  out) the next, bigger wave comes.
--
--  Outputs (optional, wire them to a display/lamp):
--    outputs.num.wave     -> current wave number
--    outputs.num.alive    -> creatures still alive in this wave
--    outputs.num.timer    -> seconds left in this phase
--    outputs.string.status
--
--  Inputs (optional):
--    inputs.num.difficulty -> 1 normal, 2 twice as many ...
-- =============================================================

-- ---------- SETTINGS ----------
local AREA          = 25     -- how far left/right of the camera to spread
local HEIGHT        = 18     -- how high above the camera things drop from
local FIRST_COUNT   = 2      -- creatures in wave 1
local PER_WAVE      = 1      -- extra creatures each wave
local WAVE_TIME     = 60     -- max seconds per wave
local BREAK_TIME    = 5      -- seconds between waves

local CREATURES = { "living_melon", "living_pumpkin", "living_corn",
                    "living_apple", "living_tomato", "living_robot" }
local WEAPONS   = { "knife", "sword", "bat", "pistol", "revolver",
                    "auto_rifle", "fragmentation_grenade", "sticky_bomb" }

-- ---------- STATE ----------
local wave       = 0
local phase      = "break"    -- "break" or "fight"
local phaseStart = 0
local pending    = {}         -- spawn request id -> "creature"/"item"
local creatures  = {}         -- Entity objects of this wave's creatures

local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end

local function pick(list)
    return list[math.random(1, #list)]
end

local function drop(alias, kind)
    local cx, cy = camera.getPosition()
    cx = cx or 0; cy = cy or 0
    local x = cx + (math.random() * 2 - 1) * AREA
    local id = spawn.create(alias, x, cy + HEIGHT)
    if id ~= nil then pending[id] = kind end
end

local function countAlive()
    local n = 0
    for i = 1, #creatures do
        local e = creatures[i]
        local valid = e and e:isValid()
        if valid == true or valid == 1 then
            local hp = e:getHealth()
            if type(hp) ~= "number" or hp > 0 then n = n + 1 end
        end
    end
    return n
end

local function startWave()
    wave = wave + 1
    creatures = {}
    local difficulty = math.max(1, inNum("difficulty", 1))
    local count = math.floor((FIRST_COUNT + (wave - 1) * PER_WAVE) * difficulty)
    for i = 1, count do drop(pick(CREATURES), "creature") end
    for i = 1, math.max(1, math.floor(count / 2)) do drop(pick(WEAPONS), "item") end
    phase = "fight"
    phaseStart = env.time()
    print("WAVE " .. wave .. "  (" .. count .. " creatures)")
end

-- ---------- EVENTS ----------
function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    phaseStart = env.time()
    print("Wave mode ready. First wave in " .. BREAK_TIME .. " s.")
end

function OnSpawned(requestId, entities)
    local kind = pending[requestId]
    pending[requestId] = nil
    if kind == "creature" and entities ~= nil and entities[1] ~= nil then
        creatures[#creatures + 1] = entities[1]
    end
end

function OnTick()
    local now = env.time()
    local elapsed = now - phaseStart
    local alive = 0
    local status

    if phase == "break" then
        if elapsed >= BREAK_TIME then startWave() end
        status = "Get ready!"
        outputs.num.timer = math.max(0, math.ceil(BREAK_TIME - elapsed))
    else
        alive = countAlive()
        -- creatures are still falling during the first 3 s: don't end yet
        if (alive == 0 and elapsed > 3) or elapsed >= WAVE_TIME then
            print("Wave " .. wave .. " cleared!")
            phase = "break"
            phaseStart = now
        end
        status = "Wave " .. wave
        outputs.num.timer = math.max(0, math.ceil(WAVE_TIME - elapsed))
    end

    outputs.num.wave = wave
    outputs.num.alive = alive
    outputs.string.status = status
end
