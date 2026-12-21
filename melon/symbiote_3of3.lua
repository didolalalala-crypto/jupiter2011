-- ==================== BLACK SYMBIOTE  PART 3 / 3 ====================
-- The mind: what it does in each state. This part starts the mod.
-- =====================================================================

local function tickJar()
  local jx, jy = 0, 0
  local broken = not valid(S.jar)
  if not broken then
    jx, jy = pos(S.jar)
    local hp = S.jar:getHealth()
    if type(hp) == "number" and hp <= 0 then broken = true end
  end
  if yes(inNum("release", 0)) then broken = true end
  if broken then
    print("[symbiote] the jar broke!")
    bodyMode(true)
    setState("free")
    return
  end
  -- squirms inside the jar
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      local a = S.now * 1.7 + i * 0.9
      b:setPosition(jx + math.sin(a) * 0.045 + math.sin(S.now * 5 + i) * 0.01,
                    jy - 0.06 + math.abs(math.cos(a * 1.3)) * 0.07)
      b:setVelocity(0, 0)
    end
  end
end

local function burning()
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) and yes(b:isOnFire()) then return true end
  end
  local cx, cy = center()
  return cx ~= nil and near(S.fires, cx, cy, 0.6)
end

local function tickFree()
  if burning() then setState("melting") return end
  local cx, cy = center()
  if cx == nil then setState("dead") return end
  local skip = (inState() < 8) and S.avoid or 0
  local p, d = nearest(cx, cy, C.SEEK, skip)
  if p == nil and skip ~= 0 then p, d = nearest(cx, cy, C.SEEK, 0) end
  if p ~= nil then
    local px, py = pos(p)
    liquid(px, py, C.CRAWL, 4)
    if d < C.BOND then bond(p) setState("bonded") end
  else
    liquid(nil, nil, 0, 4)
  end
end

local function tickStunned()
  if burning() then setState("melting") return end
  for i = 1, #S.blobs do shake(S.blobs[i], 3) end
  liquid(nil, nil, 0, 1)
  if inState() > C.STUN then setState("free") end
end

local function tickMelting()
  S.melt = S.melt - S.dt / C.MELT
  for i = 1, #S.blobs do
    local b = S.blobs[i]
    if valid(b) then
      b:setScale(C.BLOB_SIZE * math.max(S.melt, 0.05) * 1.3, C.BLOB_SIZE * math.max(S.melt, 0.02))
      shake(b, 6)
    end
  end
  if inState() > C.MELT then
    for i = 1, #S.blobs do if valid(S.blobs[i]) then S.blobs[i]:delete() end end
    for i = 1, #S.segs do if valid(S.segs[i]) then S.segs[i]:delete() end end
    print("[symbiote] melted away")
    setState("dead")
  end
end

local function tickHost()
  if not alive(S.host) then print("[symbiote] host died") unbond(false) return end
  local hx, hy = pos(S.host)
  -- fire: slows down, shakes, then the symbiote is pushed out
  if near(S.fires, hx, hy, C.FIRE) then
    S.fireT = S.fireT + S.dt
    if #S.parts > 0 then
      for _ = 1, 3 do shake(S.parts[math.random(1, #S.parts)].e, 10) end
    end
    if S.fireT > C.FIRE_OUT then unbond(true) return end
  else
    S.fireT = math.max(0, S.fireT - S.dt * 0.5)
  end
  -- loud noise: covers ears, then the symbiote is pushed out
  if near(S.noises, hx, hy, C.NOISE) then
    S.noiseT = S.noiseT + S.dt
    coverEars()
    if S.noiseT > C.NOISE_OUT then unbond(true) return end
  else
    S.noiseT = math.max(0, S.noiseT - S.dt * 0.5)
  end

  local st = S.state
  if st == "bonded" then
    if not prepare() then return end
    local p = nearest(hx, hy, C.AGGRO, idOf(S.host))
    if yes(inNum("transform", 0)) or (p ~= nil and inState() > 3 and math.random() < 0.01) then
      S.prey = p
      setState("transforming")
    elseif S.now - S.lastSwitch > 10 then
      S.lastSwitch = S.now
      if p ~= nil and math.random() < C.SWITCH then print("[symbiote] wants a new body...") unbond(false) end
    end
  elseif st == "transforming" or st == "calming" then
    local k = clamp(inState() / C.MORPH, 0, 1)
    if st == "calming" then k = 1 - k end
    S.k = k
    look(k)
    goo(k)
    eyes(clamp((k - 0.6) / 0.4, 0, 1))
    -- the body jerks while it changes
    if st == "transforming" and #S.parts > 0 and math.random() < 0.35 then
      shake(S.parts[math.random(1, #S.parts)].e, 18)
    end
    if st == "transforming" and inState() >= C.MORPH then setState("monster") end
    if st == "calming" and inState() >= C.MORPH then goo(0) eyes(0) setState("bonded") end
  elseif st == "monster" then
    goo(1)
    eyes(1)
    hunt()
    if inState() > C.MONSTER and not yes(inNum("transform", 0)) then
      S.grab = nil hideLines()
      setState("calming")
    end
  end
end

local function debugNames()
  local cx, cy = camera.getPosition()
  local ids = entity.all()
  local shown = 0
  for i = 1, #ids do
    local e = Entity(ids[i])
    local x, y = pos(e)
    if dist(cx or 0, cy or 0, x, y) < 6 and shown < 15 then
      shown = shown + 1
      print(tostring(e:getName()) .. "  type=" .. kindOf(e))
    end
  end
end

-- ---------- chip events (these replace the example's ones) ----------
function OnInit()
  math.randomseed(math.floor((env.systemTime() or 0) % 100000))
  S.now = env.time()
  S.last = S.now
  local cx, cy = camera.getPosition()
  request(C.JAR, cx or 0, (cy or 0) + 1, "jar")
  setState("spawning")
  print("[symbiote] a jar with something black inside...")
end

function OnSpawned(requestId, entities) onSpawned(requestId, entities) end
function OnActivated() end

function OnTick()
  S.now = env.time()
  S.dt = clamp(S.now - S.last, 0, 0.2)
  S.last = S.now
  scanStep()
  updateWebs()
  if yes(inNum("debug", 0)) and S.now - S.lastDebug > 5 then S.lastDebug = S.now debugNames() end

  local st = S.state
  if st == "spawning" then
    if #S.blobs >= C.BLOBS and #S.segs >= C.SEGS then setState("jar") end
  elseif st == "jar" then tickJar()
  elseif st == "free" then tickFree()
  elseif st == "stunned" then tickStunned()
  elseif st == "melting" then tickMelting()
  elseif st == "bonded" or st == "transforming" or st == "monster" or st == "calming" then tickHost()
  end
end

local function cleanup()
  for i = 1, #S.parts do
    local p = S.parts[i]
    if p.d and valid(p.e) then p.e:setColor(p.r, p.g, p.b, p.a) p.e:setScale(p.sx, p.sy) end
  end
  for _, w in pairs(S.webs) do if valid(w.e) then w.e:freeze(false) end end
  S.webs = {}
end
function OnDeactivated() cleanup() end
function OnDestroy() cleanup() end
-- ==================== END OF PART 3 ====================
