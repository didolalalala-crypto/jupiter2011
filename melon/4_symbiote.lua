-- =============================================================
--  BLACK SYMBIOTE  -  Melon Playground Lua Chip
-- =============================================================
--  A living black liquid kept in a glass jar.
--
--  JAR      It squirms around inside the jar.
--  FREE     When the jar breaks it crawls like a liquid to the
--           nearest person.
--  BONDED   It slips inside them (hidden). It has its own mind:
--           when it sees prey it decides to TRANSFORM.
--  MONSTER  Black spreads over the body part by part, the body
--           grows, white eyes appear. It chases people, shoots
--           webs, stretches tendril arms to grab them, pulls them
--           in and eats their heads. Calms down after a while.
--  FIRE     Near fire the host slows and shakes, then the
--           symbiote is pushed out. A free symbiote that catches
--           fire burns and melts away.
--  NOISE    Loud things nearby: the host covers its ears; after
--           too long the symbiote is pushed out.
--  STUNNED  After being pushed out it lies still and shivers,
--           then goes looking for a host again.
--  Rarely, it leaves its host for a different person.
--
--  Optional inputs:  inputs.num.transform (1 = force transform)
--                    inputs.num.release   (1 = open the jar)
--                    inputs.num.debug     (1 = print nearby names)
--  Outputs:          outputs.string.state, outputs.num.hostId
--
--  The chip can't draw new pictures, so the symbiote is made of
--  small objects tinted black. If you made your own blob sprite
--  in the Mod Editor, put its name in BLOB_MOD below.
-- =============================================================

-- ======================= SETTINGS ===========================
local JAR_ALIAS      = "glass_jar"
local BLOB_ALIAS     = "tennis_ball"   -- small round object used as a drop
local BLOB_MOD       = ""              -- your Mod Editor item name (optional)
local BLOB_COUNT     = 7               -- drops in the liquid body
local BLOB_SCALE     = 0.35
local SEG_COUNT      = 12              -- tendril / web pieces
local SEG_SCALE      = 0.25

local CRAWL_FORCE    = 6               -- how strongly it crawls
local BOND_RANGE     = 0.8             -- distance to enter a body
local SEEK_RANGE     = 40              -- how far it looks for a host
local AGGRO_RANGE    = 14              -- sees prey within this distance
local TRANSFORM_TIME = 3               -- seconds of transformation animation
local MONSTER_TIME   = 25              -- seconds before calming down
local GROW           = 1.3             -- body size when transformed (1 = none)
local CHASE_FORCE    = 25
local EAT_RANGE      = 2.0
local GRAB_RANGE     = 9               -- tendril arm reach
local WEB_RANGE      = 12
local WEB_HOLD       = 3               -- seconds a web holds someone
local ATTACK_COOLDOWN = 2.5

local FIRE_RANGE     = 4               -- fire closer than this hurts it
local FIRE_EXPEL     = 3               -- seconds near fire before it leaves the body
local MELT_TIME      = 3               -- seconds to melt when burning outside
local NOISE_RANGE    = 8
local NOISE_EXPEL    = 6               -- seconds of noise before it leaves the body
local STUN_TIME      = 6               -- seconds lying still after being pushed out
local SWITCH_CHANCE  = 0.02            -- chance per 10 s to switch host (rare)

-- names (lower case pieces) used to recognise things; turn on the
-- "debug" input to print real names if something isn't recognised
local PERSON_NAMES = { "human", "living", "melon", "pumpkin", "corn", "apple",
                       "tomato", "robot", "cactus", "coral", "dragon", "person" }
local NOT_PERSON   = { "neon", "seed", "slice", "jar", "ball" }
local NOISE_NAMES  = { "radio", "drum", "horn", "siren", "speaker", "alarm",
                       "firework", "minigun", "machine" }
local HEAD_NAMES   = { "head" }
local HAND_NAMES   = { "hand", "arm" }

-- ========================= HELPERS ==========================
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function valid(e) return e ~= nil and yes(e:isValid()) end
local function pos(e)
    local x, y = e:getPosition()
    return x or 0, y or 0
end
local function dist(ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    return math.sqrt(dx * dx + dy * dy)
end
local function lerp(a, b, t) return a + (b - a) * t end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function has(name, list)
    name = string.lower(name or "")
    for i = 1, #list do
        if string.find(name, list[i], 1, true) then return true end
    end
    return false
end
local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end
local function children(e)
    local out = {}
    local list = e:getChildren()
    if type(list) ~= "table" then return out end
    for i = 1, safeLen(list) do
        local c = list[i]
        if type(c) == "number" then c = Entity(c) end
        if c ~= nil then
            out[#out + 1] = c
            local sub = c:getChildren()          -- one level deeper
            if type(sub) == "table" then
                for j = 1, safeLen(sub) do
                    local s = sub[j]
                    if type(s) == "number" then s = Entity(s) end
                    if s ~= nil then out[#out + 1] = s end
                end
            end
        end
    end
    return out
end
local function rootOf(e)
    local r = e:getRoot()
    if type(r) == "number" and r ~= 0 then return Entity(r) end
    if type(r) == "table" then return r end
    return e
end
local function idOf(e) return e and e._id or 0 end

-- ========================== STATE ===========================
local state      = "spawning"   -- spawning, jar, free, bonded, transforming,
                                -- monster, calming, stunned, melting, dead
local stateStart = 0
local now        = 0
local jar        = nil
local blobs      = {}           -- liquid drops (Entity)
local segs       = {}           -- tendril / web pieces (Entity)
local pending    = {}           -- spawn request id -> kind
local host       = nil          -- root Entity of the host
local hostParts  = {}           -- { e=Entity, r,g,b,a, sx,sy, d }
local hostHead   = nil
local hostHands  = {}
local people     = {}           -- roots of people seen at the last scan
local lastScan   = -99
local lastAttack = -99
local lastSwitch = 0
local fireTime   = 0
local noiseTime  = 0
local prey       = nil
local grabbing   = nil          -- { target, start }
local webbed     = {}           -- id -> { e, untill }
local avoidHost  = 0            -- id of the host it just left
local meltScale  = 1
local dt         = 0
local lastNow    = 0
local dangerAt   = -99
local dFire, dNoise = false, false
local lastDebug  = -99

local function setState(s)
    if s ~= state then print("[symbiote] " .. state .. " -> " .. s) end
    state = s
    stateStart = now
end
local function inState() return now - stateStart end

-- ===================== SPAWNING THE BODY ====================
local function request(alias, x, y, kind)
    local id = spawn.create(alias, x, y)
    if id ~= nil then pending[id] = kind end
end

local function spawnBody(x, y)
    for i = 1, BLOB_COUNT do
        local bx = x + (math.random() - 0.5) * 0.1
        local by = y + (math.random() - 0.5) * 0.1
        if BLOB_MOD ~= "" then
            local id = spawn.createMod(BLOB_MOD, bx, by)
            if id ~= nil then pending[id] = "blob" end
        else
            request(BLOB_ALIAS, bx, by, "blob")
        end
    end
    for i = 1, SEG_COUNT do request(BLOB_ALIAS, x, y - 50, "seg") end
end

local function hideSeg(s)
    s:setVisible(false)
    s:setCollisionEnabled(false)
    s:freeze(true)
end

function OnSpawned(requestId, entities)
    local kind = pending[requestId]
    pending[requestId] = nil
    if entities == nil or entities[1] == nil then return end
    local e = entities[1]
    if kind == "jar" then
        jar = e
        local x, y = pos(e)
        spawnBody(x, y)
    elseif kind == "blob" then
        e:setScale(BLOB_SCALE, BLOB_SCALE)
        e:setColor(0.02, 0.02, 0.03, 1)
        e:setCollisionEnabled(false)   -- floats inside the jar until it breaks
        e:setGravityScale(0)
        blobs[#blobs + 1] = e
    elseif kind == "seg" then
        e:setScale(SEG_SCALE, SEG_SCALE)
        e:setColor(0.02, 0.02, 0.03, 1)
        e:setGravityScale(0)
        hideSeg(e)
        segs[#segs + 1] = e
    end
end

-- ======================= LIQUID BODY ========================
local function core()
    for i = 1, #blobs do if valid(blobs[i]) then return blobs[i] end end
    return nil
end

local function bodyCenter()
    local sx, sy, n = 0, 0, 0
    for i = 1, #blobs do
        if valid(blobs[i]) then
            local x, y = pos(blobs[i])
            sx = sx + x; sy = sy + y; n = n + 1
        end
    end
    if n == 0 then return nil end
    return sx / n, sy / n
end

-- drops pull together (surface tension) and wobble: looks like liquid
local function liquid(tx, ty, force, wobble)
    local cx, cy = bodyCenter()
    if cx == nil then return end
    for i = 1, #blobs do
        local b = blobs[i]
        if valid(b) then
            local x, y = pos(b)
            local m = b:getMass(); if type(m) ~= "number" or m <= 0 then m = 0.1 end
            local fx = (cx - x) * 8 + (math.random() - 0.5) * wobble
            local fy = (cy - y) * 8 + (math.random() - 0.5) * wobble
            if tx ~= nil then
                local d = dist(x, y, tx, ty)
                if d > 0.01 then
                    fx = fx + (tx - x) / d * force
                    fy = fy + (ty - y) / d * force * 0.6
                end
            end
            b:addForce(fx * m, fy * m)
        end
    end
end

local function bodyVisible(on)
    for i = 1, #blobs do
        local b = blobs[i]
        if valid(b) then
            b:setVisible(on)
            b:setCollisionEnabled(on)
            b:freeze(not on)
        end
    end
end

local function bodyTo(x, y)
    for i = 1, #blobs do
        if valid(blobs[i]) then
            blobs[i]:setPosition(x + (math.random() - 0.5) * 0.3, y + (math.random() - 0.5) * 0.3)
            blobs[i]:setVelocity(0, 0)
        end
    end
end

-- ========================= PEOPLE ===========================
local function isPerson(e)
    local name = e:getName()
    if not has(name, PERSON_NAMES) or has(name, NOT_PERSON) then return false end
    local kids = e:getChildren()
    return type(kids) == "table" and safeLen(kids) >= 3
end

local function alive(p)
    if not valid(p) then return false end
    local hp = p:getHealth()
    return type(hp) ~= "number" or hp > 0
end

local function scan()
    if now - lastScan < 0.5 then return end
    lastScan = now
    people = {}
    local seen = {}
    local ids = entity.all()
    if type(ids) ~= "table" then return end
    for i = 1, safeLen(ids) do
        local e = rootOf(Entity(ids[i]))
        local id = idOf(e)
        if not seen[id] then
            seen[id] = true
            if isPerson(e) and alive(e) then people[#people + 1] = e end
        end
    end
end

local function nearestPerson(x, y, range, skipId)
    local best, bd = nil, range
    for i = 1, #people do
        local p = people[i]
        if idOf(p) ~= skipId and alive(p) then
            local px, py = pos(p)
            local d = dist(x, y, px, py)
            if d < bd then best, bd = p, d end
        end
    end
    return best, bd
end

-- ===================== FIRE AND NOISE =======================
-- returns: fire nearby?, noise nearby?
local function danger(x, y)
    if now - dangerAt < 0.25 then return dFire, dNoise end
    dangerAt = now
    local fire, noise = false, false
    local ids = entity.all()
    if type(ids) ~= "table" then return false, false end
    for i = 1, safeLen(ids) do
        local e = Entity(ids[i])
        local ex, ey = pos(e)
        local d = dist(x, y, ex, ey)
        if d < FIRE_RANGE and (yes(e:isOnFire()) or (e:getTemperature() or 0) > 150) then
            fire = true
        end
        if d < NOISE_RANGE and has(e:getName(), NOISE_NAMES) then noise = true end
        if fire and noise then break end
    end
    dFire, dNoise = fire, noise
    return fire, noise
end

local function burning()
    for i = 1, #blobs do
        local b = blobs[i]
        if valid(b) and (yes(b:isOnFire()) or (b:getTemperature() or 0) > 150) then return true end
    end
    return false
end

-- ======================= TENDRILS ===========================
-- draws a wiggly black (or white, for web) line of pieces from A to B
local function drawLine(first, count, ax, ay, bx, by, wiggle, r, g, b)
    local len = dist(ax, ay, bx, by)
    local nx, ny = 0, 0
    if len > 0.001 then nx, ny = -(by - ay) / len, (bx - ax) / len end
    for i = 0, count - 1 do
        local s = segs[first + i]
        if valid(s) then
            local t = (i + 1) / count
            local w = math.sin(t * math.pi) * math.sin(now * 12 + i) * wiggle
            s:setColor(r, g, b, 1)
            s:setVisible(true)
            s:setPosition(lerp(ax, bx, t) + nx * w, lerp(ay, by, t) + ny * w)
        end
    end
end

local function hideLines()
    for i = 1, #segs do if valid(segs[i]) then segs[i]:setVisible(false) end end
end

-- ===================== HOST AND TINTING =====================
local function bond(p)
    host = p
    hostParts, hostHands, hostHead = {}, {}, nil
    local hx, hy = pos(p)
    local all = children(p)
    all[#all + 1] = p
    local topY = -1e9
    for i = 1, #all do
        local e = all[i]
        local r, g, b, a = e:getColor()
        local sx, sy = e:getScale()
        local x, y = pos(e)
        hostParts[#hostParts + 1] = { e = e, r = r or 1, g = g or 1, b = b or 1, a = a or 1,
                                      sx = sx or 1, sy = sy or 1, d = dist(hx, hy, x, y) }
        local name = e:getName()
        if has(name, HEAD_NAMES) then hostHead = e end
        if has(name, HAND_NAMES) then hostHands[#hostHands + 1] = e end
        if hostHead == nil and y > topY then topY = y end
    end
    if hostHead == nil then        -- no part called "head": use the highest part
        for i = 1, #hostParts do
            local _, y = pos(hostParts[i].e)
            if y >= topY then hostHead = hostParts[i].e end
        end
    end
    table.sort(hostParts, function(a, b) return a.d < b.d end)
    bodyVisible(false)
    lastSwitch = now
    print("[symbiote] entered a host")
end

-- k: 0 = normal look, 1 = fully black and grown
local function tint(k)
    local maxD = 0.01
    for i = 1, #hostParts do if hostParts[i].d > maxD then maxD = hostParts[i].d end end
    for i = 1, #hostParts do
        local p = hostParts[i]
        if valid(p.e) then
            -- black spreads outward from the chest
            local local_k = clamp(k * 1.6 - (p.d / maxD) * 0.6, 0, 1)
            p.e:setColor(lerp(p.r, 0.03, local_k), lerp(p.g, 0.03, local_k),
                         lerp(p.b, 0.05, local_k), p.a)
            local s = lerp(1, GROW, k)
            if GROW ~= 1 then p.e:setScale(p.sx * s, p.sy * s) end
        end
    end
end

local function eyes(on)
    -- the last two pieces become white eyes on the head
    local e1, e2 = segs[SEG_COUNT], segs[SEG_COUNT - 1]
    if not (valid(e1) and valid(e2)) then return end
    if not on or not valid(hostHead) then
        e1:setVisible(false); e2:setVisible(false); return
    end
    local x, y = pos(hostHead)
    local blink = (math.floor(now * 3) % 17 == 0) and 0.2 or 1
    e1:setColor(1, 1, 1, blink); e2:setColor(1, 1, 1, blink)
    e1:setVisible(true); e2:setVisible(true)
    e1:setPosition(x - 0.1, y + 0.05)
    e2:setPosition(x + 0.1, y + 0.05)
end

local function unbond(stunned)
    if host ~= nil then
        tint(0)
        local x, y = pos(host)
        avoidHost = idOf(host)
        bodyVisible(true)
        bodyTo(x, y + 0.3)
        for i = 1, #blobs do
            if valid(blobs[i]) then blobs[i]:addForce((math.random() - 0.5) * 4, 3) end
        end
    end
    eyes(false)
    hideLines()
    host, hostParts, hostHead, hostHands = nil, {}, nil, {}
    prey, grabbing = nil, nil
    fireTime, noiseTime = 0, 0
    setState(stunned and "stunned" or "free")
end

local function shake(e, amount)
    if valid(e) then
        local m = e:getMass(); if type(m) ~= "number" or m <= 0 then m = 1 end
        e:addForce((math.random() - 0.5) * amount * m, (math.random() - 0.5) * amount * m)
    end
end

local function coverEars()
    if not valid(hostHead) then return end
    local hx, hy = pos(hostHead)
    for i = 1, #hostHands do
        local h = hostHands[i]
        if valid(h) then
            local x, y = pos(h)
            local m = h:getMass(); if type(m) ~= "number" or m <= 0 then m = 0.5 end
            h:addForce((hx - x) * 30 * m, (hy - y) * 30 * m)
        end
    end
end

-- ========================== ATTACKS =========================
local function eat(target)
    local parts = children(target)
    local head = nil
    for i = 1, #parts do if has(parts[i]:getName(), HEAD_NAMES) then head = parts[i] end end
    if head ~= nil then head:delete() else target:delete() end
    print("[symbiote] ate someone")
end

local function shootWeb(target)
    local hx, hy = pos(valid(hostHead) and hostHead or host)
    webbed[idOf(target)] = { e = target, untill = now + WEB_HOLD }
    target:freeze(true)
    local tx, ty = pos(target)
    drawLine(1, SEG_COUNT - 2, hx, hy, tx, ty, 0.05, 0.95, 0.95, 0.95)
    print("[symbiote] web!")
end

local function updateWebs()
    for id, w in pairs(webbed) do
        if now >= w.untill or not valid(w.e) then
            if valid(w.e) then w.e:freeze(false) end
            webbed[id] = nil
        end
    end
end

local function monsterBrain()
    local hx, hy = pos(host)
    scan()
    if prey == nil or not alive(prey) or idOf(prey) == idOf(host) then
        prey = nearestPerson(hx, hy, AGGRO_RANGE * 1.5, idOf(host))
    end

    -- tendril arm pulling someone in
    if grabbing ~= nil then
        local t = grabbing.target
        if not alive(t) then grabbing = nil; hideLines(); return end
        local tx, ty = pos(t)
        local ax, ay = pos(valid(hostHead) and hostHead or host)
        drawLine(1, SEG_COUNT - 2, ax, ay, tx, ty, 0.25, 0.02, 0.02, 0.03)
        local m = t:getMass(); if type(m) ~= "number" or m <= 0 then m = 5 end
        t:addForce((ax - tx) * 6 * m, (ay - ty) * 6 * m)
        if dist(ax, ay, tx, ty) < EAT_RANGE then
            eat(t); grabbing = nil; prey = nil; hideLines(); lastAttack = now
        elseif now - grabbing.start > 3 then
            grabbing = nil; hideLines()
        end
        return
    end

    if prey == nil then return end
    local px, py = pos(prey)
    local d = dist(hx, hy, px, py)

    -- chase
    local m = host:getMass(); if type(m) ~= "number" or m <= 0 then m = 10 end
    local slow = (fireTime > 0) and 0.3 or 1
    host:addForce(clamp(px - hx, -1, 1) * CHASE_FORCE * m * slow, 0)

    if d < EAT_RANGE then
        eat(prey); prey = nil; lastAttack = now
        return
    end
    if now - lastAttack < ATTACK_COOLDOWN then
        if now - lastAttack > 0.4 then hideLines() end
        return
    end
    -- think: pick an attack
    local roll = math.random()
    if d < GRAB_RANGE and roll < 0.6 then
        grabbing = { target = prey, start = now }
        lastAttack = now
        print("[symbiote] tendril grab!")
    elseif d < WEB_RANGE and roll < 0.9 then
        shootWeb(prey)
        lastAttack = now
    end
end

-- ========================== THE MIND ========================
function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    now = env.time()
    lastNow = now
    local cx, cy = camera.getPosition()
    request(JAR_ALIAS, (cx or 0), (cy or 0) + 1, "jar")
    setState("spawning")
    print("[symbiote] a jar with something black inside...")
end

local function debugNames()
    lastDebug = now
    local cx, cy = camera.getPosition()
    local ids = entity.all()
    for i = 1, safeLen(ids) do
        local e = Entity(ids[i])
        local x, y = pos(e)
        if dist(cx or 0, cy or 0, x, y) < 10 then
            print(tostring(e:getName()) .. "  person=" .. tostring(isPerson(e)))
        end
    end
end

local function tickJar()
    local jx, jy = 0, 0
    local broken = not valid(jar)
    if not broken then
        jx, jy = pos(jar)
        local hp = jar:getHealth()
        if type(hp) == "number" and hp <= 0 then broken = true end
    end
    if yes(inNum("release", 0)) then broken = true end
    if broken then
        print("[symbiote] the jar broke!")
        for i = 1, #blobs do
            if valid(blobs[i]) then
                blobs[i]:setCollisionEnabled(true)
                blobs[i]:setGravityScale(1)
            end
        end
        setState("free")
    else
        -- squirm inside the jar: drops slide around each other
        for i = 1, #blobs do
            local b = blobs[i]
            if valid(b) then
                local a = now * 1.7 + i * 0.9
                b:setPosition(jx + math.sin(a) * 0.045 + math.sin(now * 5 + i) * 0.01,
                              jy - 0.06 + math.abs(math.cos(a * 1.3)) * 0.07)
                b:setVelocity(0, 0)
            end
        end
    end
end

local function tickFree()
    if burning() then setState("melting") return end
    scan()
    local cx, cy = bodyCenter()
    if cx == nil then setState("dead") return end
    -- right after leaving a host it prefers someone else
    local skip = (inState() < 8) and avoidHost or 0
    local p, d = nearestPerson(cx, cy, SEEK_RANGE, skip)
    if p == nil and skip ~= 0 then p, d = nearestPerson(cx, cy, SEEK_RANGE, 0) end
    if p ~= nil then
        local px, py = pos(p)
        liquid(px, py, CRAWL_FORCE, 4)
        if d < BOND_RANGE + 0.5 then
            bond(p)
            setState("bonded")
        end
    else
        liquid(nil, nil, 0, 4)
    end
end

local function tickStunned()
    -- lies still, only shivers
    if burning() then setState("melting") return end
    for i = 1, #blobs do shake(blobs[i], 3) end
    liquid(nil, nil, 0, 1)
    if inState() > STUN_TIME then setState("free") end
end

local function tickMelting()
    meltScale = meltScale - dt / MELT_TIME
    for i = 1, #blobs do
        local b = blobs[i]
        if valid(b) then
            b:setScale(BLOB_SCALE * math.max(meltScale, 0.05), BLOB_SCALE * math.max(meltScale, 0.02))
            shake(b, 6)
        end
    end
    if inState() > MELT_TIME then
        for i = 1, #blobs do if valid(blobs[i]) then blobs[i]:delete() end end
        for i = 1, #segs do if valid(segs[i]) then segs[i]:delete() end end
        print("[symbiote] melted away")
        setState("dead")
    end
end

local function tickHost()
    if not alive(host) then
        print("[symbiote] host died")
        unbond(false)
        return
    end
    local hx, hy = pos(host)
    local fire, noise = danger(hx, hy)

    -- fire: slow down, shake, then get pushed out
    if fire then
        fireTime = fireTime + dt
        for i = 1, #hostParts do shake(hostParts[i].e, 8) end
        if fireTime > FIRE_EXPEL then unbond(true) return end
    else
        fireTime = math.max(0, fireTime - dt * 0.5)
    end
    -- noise: cover ears, then get pushed out
    if noise then
        noiseTime = noiseTime + dt
        coverEars()
        if noiseTime > NOISE_EXPEL then unbond(true) return end
    else
        noiseTime = math.max(0, noiseTime - dt * 0.5)
    end

    if state == "bonded" then
        scan()
        local p = nearestPerson(hx, hy, AGGRO_RANGE, idOf(host))
        local want = yes(inNum("transform", 0))
        -- it decides by itself: prey in sight -> sometimes transform
        if want or (p ~= nil and math.random() < 0.01 and inState() > 3) then
            prey = p
            setState("transforming")
        elseif now - lastSwitch > 10 then
            lastSwitch = now
            if math.random() < SWITCH_CHANCE and p ~= nil then
                print("[symbiote] looking for a new body...")
                unbond(false)
                return
            end
        end

    elseif state == "transforming" then
        local k = clamp(inState() / TRANSFORM_TIME, 0, 1)
        tint(k)
        -- body jerks while it changes
        if math.random() < 0.3 then shake(hostParts[math.random(1, #hostParts)].e, 15) end
        eyes(k > 0.6)
        if k >= 1 then setState("monster") end

    elseif state == "monster" then
        eyes(true)
        monsterBrain()
        if inState() > MONSTER_TIME and not yes(inNum("transform", 0)) then
            grabbing = nil; hideLines()
            setState("calming")
        end

    elseif state == "calming" then
        local k = 1 - clamp(inState() / TRANSFORM_TIME, 0, 1)
        tint(k)
        eyes(k > 0.6)
        if k <= 0 then setState("bonded") end
    end
end

function OnTick()
    now = env.time()
    dt = clamp(now - lastNow, 0, 0.2)
    lastNow = now
    updateWebs()
    -- debug: list what is around the camera so names can be fixed
    if yes(inNum("debug", 0)) and now - lastDebug > 5 then
        lastDebug = now
        debugNames()
    end

    if state == "spawning" then
        if #blobs >= BLOB_COUNT then setState("jar") end
    elseif state == "jar" then tickJar()
    elseif state == "free" then tickFree()
    elseif state == "stunned" then tickStunned()
    elseif state == "melting" then tickMelting()
    elseif state == "bonded" or state == "transforming"
        or state == "monster" or state == "calming" then tickHost()
    end

    outputs.string.state = state
    outputs.num.hostId = idOf(host)
end

-- leave everything tidy when the chip is turned off or removed
local function cleanup()
    if host ~= nil then tint(0) end
    for id, w in pairs(webbed) do if valid(w.e) then w.e:freeze(false) end end
    webbed = {}
end
function OnDeactivated() cleanup() end
function OnDestroy() cleanup() end
