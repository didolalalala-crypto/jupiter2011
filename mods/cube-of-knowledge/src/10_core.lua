--[[ ===================================================================
  CUBE OF KNOWLEDGE  -  Melon Playground / Melon Sandbox  Lua Chip modu
  Küple etkileşime gir: 1 metre yükselir, yavaşça yok olur ve sahnedeki
  bütün NPC'ler öğrenen, hatırlayan, konuşan zihinlere kavuşur.

  GİRİŞLER                          ÇIKIŞLAR
   entity.cube        küp (ops.)     string.chat    son konuşma
   entity.block       örnek blok     string.event   son olay
   array_entity.items oyundan herhangi eşyalar: silah, alet, malzeme...
                      (NPC'ler bunları örnek alıp çoğaltır ve kullanır)
   array_entity.npcs  NPC'ler (ops.) string.status  durum satırı
   num.start          >0: başlat     string.save    zihin kaydı
   num.speed          >0: hız        num.speed_now / population / iq
   num.faster         buton: hızlan  num.nations / wars
   num.slower         buton: yavaşla
   string.say         halka seslen (normal chip'ten metin bağla)
   string.load        kayıt yükle    string.debug   teşhis raporu
=================================================================== ]]

local CFG = {
  MIN_NPCS   = 8,     -- sahnede bundan az NPC varsa çip tamamlar (0 = kapalı)
  MAX_NPCS   = 18,    -- doğumlarla ulaşılabilecek en yüksek nüfus
  MAX_BLOCKS = 220,   -- bina + kaynak + çubuk için toplam blok
  WORLD_R    = 42,    -- merkezden iki yana yaşanabilir alan (metre)
  RISE       = 1.0,   -- küp kaç metre yükselir
  RISE_TIME  = 2.2,   -- yükselme süresi (sn)
  FADE_TIME  = 4.5,   -- yok olma süresi (sn)
  BLOCK      = 0,     -- blok boyu (metre); 0 = kendisi ölçer, ölçemezse 1
  WALK       = 2.2,   -- yürüme hızı (m/sn)
  TPS        = 20,    -- saat okunamazsa varsayılan saniyedeki tick
  BAR_UP     = 7,     -- kamera okunamazsa çubuğun yerden yüksekliği
  SALVAGE    = true,  -- yerdeki malzemeleri toplayıp kullanabilsinler mi
  WARS       = true,  -- savaş çıkabilsin mi
  AUTOSAVE   = 20,    -- kaç gerçek saniyede bir hafıza kaydı
  SPEEDS     = {0, 0.5, 1, 2, 3, 5, 10, 20, 40},
}

---------------------------------------------------------------- yardımcılar
local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt
local sin, rnd, huge = math.sin, math.random, math.huge
local insert, remove, concat = table.insert, table.remove, table.concat
local U = {}

function U.clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
function U.pick(t) return t[rnd(#t)] end
function U.sign(v) return v < 0 and -1 or 1 end
function U.gauss() return (rnd() + rnd() + rnd() + rnd() - 2) end
function U.pair(a, b) if a > b then a, b = b, a end return a .. "+" .. b end
function U.count(t) local c = 0 for _ in pairs(t) do c = c + 1 end return c end
function U.keys(t) local k = {} for a in pairs(t) do k[#k + 1] = a end table.sort(k) return k end
function U.lerp(a, b, k) return a + (b - a) * k end
function U.fill(s, v) return (s:gsub("{(%w+)}", function(k) return tostring(v[k] or "?") end)) end

---------------------------------------------------------------- oyun köprüsü
-- Lua Chip'in bazı fonksiyon adları sürüme göre değişebiliyor. Köprü her iş
-- için olası adları sırayla dener, çalışanı hatırlar, hiçbiri yoksa nil döner.
local A = {
  ent = {}, mod = {}, q = {}, wait = {}, early = {}, alias = {}, mine = {},
  ticks = 0, now = 0, step = 1 / CFG.TPS, tpl = {},
}

local ENT_NAMES = {
  valid   = {"isValid"},
  pos     = {"getPosition", "getPos"},
  setpos  = {"setPosition", "setPos"},
  vel     = {"getVelocity", "getLinearVelocity"},
  setvel  = {"setVelocity", "setLinearVelocity"},
  force   = {"addForce", "applyForce"},
  color   = {"setColor"},
  freeze  = {"freeze", "setFrozen", "setFreeze"},
  frot    = {"freezeRotation", "setFreezeRotation"},
  collide = {"setCollisionEnabled", "setCollision"},
  rot     = {"setRotation", "setAngle"},
  scale   = {"setScale", "setLocalScale"},
  name    = {"getName"},
  id      = {"getId", "getID", "getEntityId", "getInstanceId"},
  root    = {"getRoot"},
  kids    = {"getChildren"},
  size    = {"getSize", "getBoundsSize"},
  bounds  = {"getBounds"},
  hp      = {"getHealth", "getHp"},
  sethp   = {"setHealth", "setHp"},
  kill    = {"kill", "die"},
  alive   = {"isAlive", "isLiving"},
  destroy = {"destroy", "remove", "delete", "despawn"},
  active  = {"isActivated", "isActive", "getActivated"},
}
local MOD_NAMES = {
  create = {"spawn", {"create"}},
  clone  = {"spawn", {"clone"}},
  gone   = {"spawn", {"destroy", "remove", "delete", "despawn"}},
  dt     = {"env", {"getDeltaTime", "deltaTime", "getTickDelta", "getFixedDeltaTime"}},
  campos = {"camera", {"getPosition", "getPos", "getCenter"}},
  camsize= {"camera", {"getOrthographicSize", "getSize", "getZoom"}},
  all    = {"world", {"getEntities", "getAllEntities", "findEntities", "getAll", "findAll"}},
  near   = {"world", {"getEntitiesInRadius", "findEntitiesInRadius", "overlapCircle", "queryCircle", "findInRadius", "getNearbyEntities"}},
  chippos= {"chip", {"getPosition", "getPos"}},
  chipent= {"chip", {"getEntity", "getSelf", "getEntityId", "getId"}},
  setvar = {"variables", {"setString", "set", "save", "setGlobal"}},
  getvar = {"variables", {"getString", "get", "load", "getGlobal"}},
}
local function try(f, ...)
  local ok, a, b, c, d = pcall(f, ...)
  if ok then return a, b, c, d end
end
local GLOBALS = {
  spawn  = try(function() return spawn end),   env   = try(function() return env end),
  camera = try(function() return camera end),  world = try(function() return world end),
  chip   = try(function() return chip end),    variables = try(function() return variables end),
}
local function field(o, k) return o[k] end
local function method(o, k, ...) return o[k](o, ...) end
local function plain(o, k, ...) return o[k](...) end
local function callable(f)
  local t = type(f)
  return t == "function" or t == "userdata" or t == "table" or t == "cdata"
end

-- adları sırayla dener; hiç başarmamış bir ad hata verirse sonrakine geçer
local function attempt(store, key, names, obj, how, ...)
  local st = store[key]
  if not st then st = {i = 1, ok = false}; store[key] = st end
  while names[st.i] do
    local nm = names[st.i]
    local got, f = pcall(field, obj, nm)
    if got and callable(f) then
      local ok, a, b, c, d = pcall(how, obj, nm, ...)
      if ok then st.ok = true return true, a, b, c, d end
      if st.ok then return false end
    elseif st.ok then return false end
    st.i = st.i + 1
  end
  return false
end
function A.e(e, key, ...)
  if e == nil then return nil end
  local ok, a, b, c, d = attempt(A.ent, key, ENT_NAMES[key], e, method, ...)
  if ok then return a, b, c, d end
end
function A.m(key, ...)
  local d = MOD_NAMES[key]
  local g = GLOBALS[d[1]]
  if g == nil then return nil end
  local ok, a, b, c = attempt(A.mod, key, d[2], g, plain, ...)
  if ok then return a, b, c end
end
function A.has(key) local s = A.ent[key] return s and s.ok end

local function xy(a, b)
  if type(a) == "number" then return a, b or 0 end
  if a ~= nil then
    local x, y = try(field, a, "x"), try(field, a, "y")
    if type(x) == "number" then return x, y or 0 end
    x, y = try(field, a, 1), try(field, a, 2)
    if type(x) == "number" then return x, y or 0 end
  end
end

-- sayı/metin kimlikten Entity nesnesi üretir
function A.wrap(v)
  if v == nil then return nil end
  local t = type(v)
  if t == "number" or t == "string" then
    if v == 0 or v == "" then return nil end
    v = try(function() return Entity(v) end)
  end
  if v ~= nil and A.valid(v) then return v end
end
function A.valid(e)
  if e == nil then return false end
  local v = A.e(e, "valid")
  if v ~= nil then return v and true or false end
  return (A.pos(e)) ~= nil
end
function A.pos(e) return xy(A.e(e, "pos")) end
function A.setPos(e, x, y) A.e(e, "setpos", x, y) end
function A.setVel(e, x, y) A.e(e, "setvel", x, y) end
function A.vel(e) return xy(A.e(e, "vel")) end
function A.color(e, c, a) A.e(e, "color", c[1], c[2], c[3], a or c[4] or 1) end
function A.key(e)
  local id = A.e(e, "id")
  if id ~= nil then return tostring(id) end
  return tostring(e)
end
function A.name(e) local s = A.e(e, "name") return type(s) == "string" and s:lower() or "" end
function A.destroy(e)
  if not A.valid(e) then return end
  A.e(e, "destroy")
  if A.valid(e) then A.m("gone", e) end
  if A.valid(e) then            -- silinemiyorsa gözden kaldır
    A.e(e, "collide", false) A.e(e, "freeze", true)
    A.color(e, {0, 0, 0}, 0) A.setPos(e, 0, -900)
  end
end
function A.list(t)
  local out = {}
  if type(t) == "table" then
    for i = 1, #t do local e = A.wrap(t[i]) if e then out[#out + 1] = e end end
  end
  return out
end
function A.log(s) pcall(function() print(s) end) end

---- doğurma (spawn): cevap OnSpawned ile gelir, yanlış adlar elenir
local ALIAS = {
  human = {"human", "Human", "melon", "Melon"},
  block = {"brick", "Brick", "wooden_box", "wood_box", "box", "Box", "crate", "metal_box", "wood", "stone", "concrete"},
  axe = {"axe", "Axe"}, hammer = {"hammer", "Hammer"}, sword = {"sword", "Sword", "katana"},
  spear = {"spear", "Spear"}, pickaxe = {"pickaxe", "Pickaxe"}, bow = {"bow", "Bow", "crossbow"},
  cannon = {"cannon", "Cannon"},
}
function A.spawn(kind, x, y, cb, arg)
  A.q[#A.q + 1] = {kind = kind, x = x, y = y, cb = cb, arg = arg, n = 0}
end
local function finish(rq, list) rq.cb(list, rq.arg) end
local function failed(rq)
  local st = A.alias[rq.kind]
  st.busy = false
  if st.ok then return finish(rq, nil) end
  if rq.ai == 0 then st.mode = max(st.mode or 1, (rq.mode or 1) + 1)
  elseif st.i == rq.ai then st.i = st.i + 1 end
  insert(A.q, 1, rq)
end
local function succeeded(rq, list)
  local st = A.alias[rq.kind]
  st.ok, st.busy = true, false
  for _, e in ipairs(list) do A.mine[A.key(e)] = true end
  finish(rq, list)
end
local function issue(rq)
  local st = A.alias[rq.kind]
  if not st then st = {i = 1}; A.alias[rq.kind] = st end
  if st.busy then return false end           -- ad henüz kanıtlanmadı, sırada bekle
  local rid
  local names = ALIAS[rq.kind]
  local tpl = A.tpl[rq.kind]
  if tpl and not st.noTemplate and A.valid(tpl.e) then   -- oyuncunun bağladığı eşyayı kopyala
    st.mode = st.mode or 1
    if st.mode > 2 then st.noTemplate = true return issue(rq) end
    rid = A.m("clone", st.mode == 1 and tpl.id or tpl.e, rq.x, rq.y)
    if rid == nil or rid == false then st.mode = st.mode + 1 return issue(rq) end
    rq.ai, rq.mode = 0, st.mode
  else
    local nm = names[st.i]
    if not nm then st.dead = true finish(rq, nil) return true end
    rq.ai = st.i
    rid = A.m("create", nm, rq.x, rq.y)
  end
  if rid == nil or rid == false then failed(rq) return true end
  if type(rid) ~= "number" and type(rid) ~= "string" then
    local e = A.wrap(rid)                      -- bazı sürümler nesneyi hemen verir
    if e then succeeded(rq, {e}) return true end
  end
  if not st.ok then st.busy = true end
  rq.t = A.now
  if A.early[rid] ~= nil then
    local l = A.early[rid]; A.early[rid] = nil
    if l and #l > 0 then succeeded(rq, l) else failed(rq) end
  else A.wait[rid] = rq end
  return true
end
function A.dead(kind) local s = A.alias[kind] return s and s.dead end
function A.pump()
  local budget, i, looked = 4, 1, 0
  while budget > 0 and A.q[i] and looked < 30 do
    looked = looked + 1
    local rq = remove(A.q, i)
    if issue(rq) then budget = budget - 1 else insert(A.q, i, rq) i = i + 1 end
  end
  for id, rq in pairs(A.wait) do
    if A.now - rq.t > 4 then A.wait[id] = nil failed(rq) break end
  end
end
function A.onSpawned(id, ents)
  local l = A.list(ents)
  local rq = A.wait[id]
  if rq then
    A.wait[id] = nil
    if #l > 0 then succeeded(rq, l) else failed(rq) end
  else
    A.early[id] = l
  end
end

---- bağlanan eşyayı adından tanır (oyundaki herhangi bir obje olabilir)
local WORDS = {
  {"axe", {"axe", "hatchet", "balta"}, "pickaxe"}, {"pickaxe", {"pickaxe", "pick"}},
  {"hammer", {"hammer", "wrench", "crowbar", "mallet"}},
  {"sword", {"sword", "knife", "katana", "machete", "blade", "dagger", "saber"}},
  {"spear", {"spear", "pike", "lance", "halberd", "trident"}},
  {"bow", {"bow", "gun", "pistol", "rifle", "shotgun", "revolver", "smg", "ak", "m4", "m16", "uzi", "sniper"}},
  {"cannon", {"cannon", "bazooka", "rpg", "launcher", "mortar", "minigun"}},
  {"wood", {"wood", "plank", "log", "crate", "chair", "table"}},
  {"stone", {"stone", "brick", "concrete", "rock", "tile"}},
  {"ore", {"metal", "iron", "steel", "ore", "gold", "copper", "rail"}},
  {"food", {"apple", "food", "bread", "burger", "pumpkin", "banana", "meat"}},
}
local MATERIAL = {wood = true, stone = true, ore = true, food = true}
local LIVING = {"human", "melon", "npc", "zombie", "person", "skeleton", "soldier", "man", "mutant"}
local function word(s, w)      -- kısa adlar yalnızca tam kelime olarak sayılır
  if #w > 3 then return s:find(w, 1, true) ~= nil end
  return (" " .. s:gsub("[^%a%d]", " ") .. " "):find(" " .. w .. " ", 1, true) ~= nil
end
function A.classify(s)
  for _, d in ipairs(WORDS) do
    if not (d[3] and s:find(d[3], 1, true)) then
      for _, w in ipairs(d[2]) do if word(s, w) then return d[1] end end
    end
  end
end
function A.isLiving(e, s)
  if A.classify(s) then return false end
  for _, w in ipairs(LIVING) do if word(s, w) then return true end end
  return A.e(e, "alive") == true
end

---- zaman: önce oyunun kendi değeri, yoksa saatle ölçüm, o da yoksa TPS
function A.clock()
  A.ticks = A.ticks + 1
  local d = A.m("dt")
  if type(d) == "number" and d > 0.001 and d < 0.5 then A.step = d
  elseif not A.calibrated then
    local s = try(function() return os.time() end)
    if type(s) == "number" then
      if not A.sec then A.sec = s
      elseif s ~= A.sec then
        A.sec = s
        if not A.t0 then A.t0, A.k0 = s, A.ticks
        elseif s - A.t0 >= 3 then
          A.step = U.clamp((s - A.t0) / (A.ticks - A.k0), 0.005, 0.2)
          A.calibrated = true
        end
      end
    end
  end
  A.now = A.now + A.step
  return A.step
end

---- teşhis: hangi oyun fonksiyonları bulundu, hangileri yok
function A.report()
  local yes, no = {}, {}
  local function look(store, names, mod)
    for k, st in pairs(store) do
      local list = mod and names[k][2] or names[k]
      if st.ok then yes[#yes + 1] = (mod and names[k][1] .. "." or "") .. list[st.i] else no[#no + 1] = k end
    end
  end
  look(A.ent, ENT_NAMES) look(A.mod, MOD_NAMES, true)
  for k, st in pairs(A.alias) do
    if st.ok then yes[#yes + 1] = "spawn:" .. k .. "=" .. (ALIAS[k][st.i] or "?") else no[#no + 1] = "spawn:" .. k end
  end
  table.sort(yes) table.sort(no)
  return "VAR: " .. concat(yes, " ") .. " | YOK: " .. concat(no, " ")
end

---- sahne taraması (oyun izin veriyorsa)
function A.scan(x, y, r)
  local t = A.m("all")
  if type(t) ~= "table" then t = A.m("near", x, y, r) end
  return A.list(t)
end

---------------------------------------------------------------- dünya
local W = {
  t = 0, speed = 1, awake = false, cx = 0, gy = nil, bs = 1,
  npcs = {}, nodes = {}, towns = {}, nations = {}, rel = {}, ground = {},
  chron = {}, uid = 0, creator = 0, warsEver = 0, chat = "", event = "", seen = {},
}
function W.id() W.uid = W.uid + 1 return W.uid end
function W.groundAt(x)
  local b = floor(x / 3)
  for d = 0, 12 do
    local g = W.ground[b - d] or W.ground[b + d]
    if g then return g end
  end
  return W.gy or 0
end

---- blok havuzu: yıkılan bloklar yeniden kullanılır
local P = {free = {}, n = 0, rubble = {}}
function P.set(e, x, y, c, a)
  if P.scaled[e] then A.e(e, "scale", 1, 1) P.scaled[e] = nil end
  A.e(e, "collide", false)
  A.setPos(e, x, y)
  A.setVel(e, 0, 0)
  A.e(e, "rot", 0)
  A.e(e, "freeze", true)
  A.color(e, c, a)
end
function P.take(x, y, c, cb, arg)
  while #P.free > 0 do
    local e = remove(P.free)
    if A.valid(e) then P.set(e, x, y, c) cb(e, arg) return true end
    P.n = P.n - 1
  end
  if P.n >= CFG.MAX_BLOCKS or A.dead("block") then return false end
  P.n = P.n + 1
  A.spawn("block", x, y, function(l)
    local e = l and l[1]
    if not e then P.n = P.n - 1 cb(nil, arg) return end
    if not P.sized then
      P.sized = true
      local w = xy(A.e(e, "size"))
      if CFG.BLOCK > 0 then W.bs = CFG.BLOCK
      elseif w and w > 0.1 and w < 4 then W.bs = w end
    end
    P.set(e, x, y, c) cb(e, arg)
  end)
  return true
end
function P.give(e)
  if not A.valid(e) then P.n = P.n - 1 return end
  P.set(e, 0, (W.gy or 0) - 60, {0, 0, 0}, 0)
  P.free[#P.free + 1] = e
end
function P.crumble(e, dir)
  if not A.valid(e) then P.n = P.n - 1 return end
  A.e(e, "freeze", false) A.e(e, "collide", true)
  A.setVel(e, dir * (1 + rnd() * 3), 2 + rnd() * 3)
  P.rubble[#P.rubble + 1] = {e = e, t = A.now + 5 + rnd() * 3}
end
function P.sweep()
  for i = #P.rubble, 1, -1 do
    if A.now > P.rubble[i].t then P.give(P.rubble[i].e) remove(P.rubble, i) end
  end
end
