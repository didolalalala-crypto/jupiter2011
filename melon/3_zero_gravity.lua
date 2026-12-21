-- =============================================================
--  ZERO GRAVITY (Space Mode)  -  Melon Playground Lua Chip
-- =============================================================
--  Changes the gravity of everything on the map:
--    1 = normal, 0 = space (things float), -1 = upside down
--  Things spawned later are affected too. In space, objects get
--  small random pushes so they drift around.
--  Gravity goes back to normal when the chip is turned off or deleted.
--
--  Inputs (optional):
--    inputs.num.gravity -> gravity multiplier (default GRAVITY)
--  Outputs:
--    outputs.num.affected -> number of objects affected
-- =============================================================

-- ---------- SETTINGS ----------
local GRAVITY  = 0      -- 0 space, -1 upside down, 0.3 moon-like
local DRIFT    = 0.5    -- strength of random pushes in space (0 = none)
local RESCAN   = 0.5    -- seconds between scans for new objects

-- ---------- STATE ----------
local lastScan = -999
local applied  = nil
local count    = 0

local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end

local function applyAll(g, push)
    local ids = entity.all()
    local n = 0
    if type(ids) ~= "table" then return 0 end
    for i = 1, safeLen(ids) do
        local e = Entity(ids[i])
        e:setGravityScale(g)
        if push and DRIFT > 0 and math.random() < 0.1 then
            local m = e:getMass()
            if type(m) ~= "number" or m <= 0 then m = 1 end
            e:addForce((math.random() * 2 - 1) * DRIFT * m,
                       (math.random() * 2 - 1) * DRIFT * m)
        end
        n = n + 1
    end
    return n
end

function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    print("Zero gravity on.")
end

function OnTick()
    local g = inNum("gravity", GRAVITY)
    local now = env.time()
    if g ~= applied or now - lastScan >= RESCAN then
        count = applyAll(g, g == 0)
        applied = g
        lastScan = now
    end
    outputs.num.affected = count
end

local function backToNormal()
    applyAll(1, false)
    applied = nil
end

function OnDeactivated() backToNormal() end
function OnDestroy() backToNormal() end
