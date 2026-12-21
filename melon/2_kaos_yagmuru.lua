-- =============================================================
--  KAOS YAĞMURU  -  Melon Playground Lua Chip
-- =============================================================
--  Gökten sürekli rastgele eşya, silah ve bomba yağar.
--  Ara sıra "AĞIR ÇEKİM" anı gelir: oyun birkaç saniye yavaşlar.
--  Çip kapatılınca (ya da silinince) zaman normale döner.
--
--  Girişler (bağlamak zorunlu değil):
--    inputs.num.hiz   -> saniyede kaç eşya düşsün (varsayılan 1.5)
--  Çıkışlar:
--    outputs.num.dusen     -> toplam düşen eşya
--    outputs.string.durum
-- =============================================================

-- ---------- AYARLAR ----------
local ALAN           = 30    -- kameranın sağına/soluna yayılma
local YUKSEKLIK      = 20    -- kameranın ne kadar üstünden
local VARSAYILAN_HIZ = 1.5   -- saniyede eşya
local AGIR_CEKIM_ARA = 25    -- kaç saniyede bir ağır çekim
local AGIR_CEKIM_SURE = 4    -- ağır çekim kaç saniye
local AGIR_CEKIM_HIZ = 0.3   -- zaman hızı (1 = normal)

local ESYALAR = {
    "crate", "barrel", "barrel_1", "tea_box", "waste_barrel",
    "knife", "sword", "hammer", "chainsaw", "pistol", "machine_gun",
    "fragmentation_grenade", "sticky_bomb", "push_grenade",
    "freezing_grenade", "smoke_grenade", "landmine",
    "living_melon", "living_pumpkin",
}

-- ---------- DURUM ----------
local birikim   = 0
local sonZaman  = 0
local dusen     = 0
local sonAgir   = 0      -- son ağır çekimin bittiği oyun zamanı
local agirBas   = 0      -- ağır çekimin başladığı gerçek saat
local agirda    = false

local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end

local function normalZaman()
    if agirda then env.setTimeScale(1) end
    agirda = false
end

function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    sonZaman = env.time()
    sonAgir  = sonZaman
    print("Kaos yağmuru başladı!")
end

function OnTick()
    local simdi = env.time()
    local dt = simdi - sonZaman
    sonZaman = simdi
    if dt < 0 or dt > 1 then dt = 0 end

    -- eşya yağdır
    birikim = birikim + dt * math.max(0, inNum("hiz", VARSAYILAN_HIZ))
    local cx, cy = camera.getPosition()
    cx = cx or 0; cy = cy or 0
    local sinir = 5   -- bir tick'te en fazla 5 eşya
    while birikim >= 1 and sinir > 0 do
        birikim = birikim - 1
        sinir = sinir - 1
        local alias = ESYALAR[math.random(1, #ESYALAR)]
        local x = cx + (math.random() * 2 - 1) * ALAN
        spawn.createWithAngle(alias, x, cy + YUKSEKLIK, math.random(0, 359))
        dusen = dusen + 1
    end

    -- ağır çekim anı (env.time zaman hızından etkilenir, o yüzden
    -- süreyi gerçek saatle, env.systemTime ile ölçüyoruz)
    local gercek = env.systemTime() or simdi
    if not agirda and simdi - sonAgir >= AGIR_CEKIM_ARA then
        agirda = true
        agirBas = gercek
        env.setTimeScale(AGIR_CEKIM_HIZ)
        print("AĞIR ÇEKİM!")
    elseif agirda and gercek - agirBas >= AGIR_CEKIM_SURE then
        normalZaman()
        sonAgir = simdi
    end

    outputs.num.dusen = dusen
    outputs.string.durum = agirda and "AĞIR ÇEKİM" or "Kaos"
end

function OnDeactivated() normalZaman() end
function OnDestroy() normalZaman() end
