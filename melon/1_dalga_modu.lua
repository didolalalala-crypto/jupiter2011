-- =============================================================
--  DALGA MODU (Hayatta Kalma)  -  Melon Playground Lua Chip
-- =============================================================
--  Her dalgada kameranın etrafına yukarıdan canlılar ve silahlar
--  düşer. Canlıların hepsi ölünce (ya da süre dolunca) bir sonraki
--  dalga gelir; her dalga bir öncekinden kalabalıktır.
--
--  Çıkışlar (istersen ekrana/lambaya kabloyla bağla):
--    outputs.num.dalga   -> kaçıncı dalga
--    outputs.num.kalan   -> dalgada hayatta kalan canlı sayısı
--    outputs.num.sure    -> sonraki dalgaya kalan saniye
--    outputs.string.durum
--
--  Girişler (bağlamak zorunlu değil):
--    inputs.num.zorluk   -> 1 normal, 2 iki kat kalabalık ...
-- =============================================================

-- ---------- AYARLAR ----------
local ALAN          = 25     -- kameranın sağına/soluna ne kadar yayılsın
local YUKSEKLIK     = 18     -- kameranın ne kadar üstünden düşsün
local ILK_CANLI     = 2      -- 1. dalgadaki canlı sayısı
local ARTIS         = 1      -- her dalgada eklenecek canlı
local DALGA_SURESI  = 60     -- bir dalga en fazla kaç saniye sürsün
local MOLA          = 5      -- dalgalar arası bekleme (saniye)

local CANLILAR = { "living_melon", "living_pumpkin", "living_corn",
                   "living_apple", "living_tomato", "living_robot" }
local SILAHLAR = { "knife", "sword", "bat", "pistol", "revolver",
                   "auto_rifle", "fragmentation_grenade", "sticky_bomb" }

-- ---------- DURUM ----------
local dalga      = 0
local evre       = "mola"     -- "mola" ya da "savas"
local evreBasi   = 0
local bekleyen   = {}         -- spawn istek id'si -> "canli"/"esya"
local canlilar   = {}         -- dalgadaki canlıların Entity nesneleri

local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end

local function sec(liste)
    return liste[math.random(1, #liste)]
end

local function dusur(alias, tur)
    local cx, cy = camera.getPosition()
    cx = cx or 0; cy = cy or 0
    local x = cx + (math.random() * 2 - 1) * ALAN
    local id = spawn.create(alias, x, cy + YUKSEKLIK)
    if id ~= nil then bekleyen[id] = tur end
end

local function hayattaSay()
    local n = 0
    for i = 1, #canlilar do
        local e = canlilar[i]
        local v = e and e:isValid()
        if v == true or v == 1 then
            local hp = e:getHealth()
            if type(hp) ~= "number" or hp > 0 then n = n + 1 end
        end
    end
    return n
end

local function dalgaBaslat()
    dalga = dalga + 1
    canlilar = {}
    local zorluk = math.max(1, inNum("zorluk", 1))
    local sayi = math.floor((ILK_CANLI + (dalga - 1) * ARTIS) * zorluk)
    for i = 1, sayi do dusur(sec(CANLILAR), "canli") end
    for i = 1, math.max(1, math.floor(sayi / 2)) do dusur(sec(SILAHLAR), "esya") end
    evre = "savas"
    evreBasi = env.time()
    print("DALGA " .. dalga .. "  (" .. sayi .. " canlı)")
end

-- ---------- OLAYLAR ----------
function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    evreBasi = env.time()
    print("Dalga modu hazır. İlk dalga " .. MOLA .. " sn sonra.")
end

function OnSpawned(requestId, entities)
    local tur = bekleyen[requestId]
    bekleyen[requestId] = nil
    if tur == "canli" and entities ~= nil and entities[1] ~= nil then
        canlilar[#canlilar + 1] = entities[1]
    end
end

function OnTick()
    local simdi = env.time()
    local gecen = simdi - evreBasi
    local kalan = 0
    local durum

    if evre == "mola" then
        if gecen >= MOLA then dalgaBaslat() end
        durum = "Hazırlan!"
        outputs.num.sure = math.max(0, math.ceil(MOLA - gecen))
    else
        kalan = hayattaSay()
        -- canlılar daha yeni düşüyorsa (ilk 3 sn) dalgayı bitmiş sayma
        if (kalan == 0 and gecen > 3) or gecen >= DALGA_SURESI then
            print("Dalga " .. dalga .. " bitti!")
            evre = "mola"
            evreBasi = simdi
        end
        durum = "Dalga " .. dalga
        outputs.num.sure = math.max(0, math.ceil(DALGA_SURESI - gecen))
    end

    outputs.num.dalga = dalga
    outputs.num.kalan = kalan
    outputs.string.durum = durum
end
