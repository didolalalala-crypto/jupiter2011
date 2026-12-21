-- =============================================================
--  UZAY MODU (Yerçekimsiz)  -  Melon Playground Lua Chip
-- =============================================================
--  Haritadaki her şeyin yerçekimini değiştirir:
--    1 = normal, 0 = uzay (süzülür), -1 = ters (tavana düşer)
--  Sonradan eklenen eşyalar da otomatik etkilenir.
--  Uzayda eşyalara hafif rastgele itme verilir, süzülsünler diye.
--  Çip kapatılınca / silinince her şey normal yerçekimine döner.
--
--  Girişler (bağlamak zorunlu değil):
--    inputs.num.yercekimi -> yerçekimi çarpanı (varsayılan YERCEKIMI)
--  Çıkışlar:
--    outputs.num.etkilenen -> etkilenen nesne sayısı
-- =============================================================

-- ---------- AYARLAR ----------
local YERCEKIMI   = 0      -- 0 uzay, -1 ters, 0.3 Ay gibi
local SURUKLENME  = 0.5    -- uzayda rastgele itme gücü (0 = yok)
local GUNCELLE    = 0.5    -- kaç saniyede bir yeni eşyaları tara

-- ---------- DURUM ----------
local sonTarama = -999
local uygulanan = nil
local sayi      = 0

local function inNum(key, default)
    local t = inputs and inputs.num
    local v = t and t[key]
    if type(v) == "number" then return v end
    return default
end

local function hepsine(g, it)
    local ids = entity.all()
    local n = 0
    if type(ids) ~= "table" then return 0 end
    for i = 1, safeLen(ids) do
        local e = Entity(ids[i])
        e:setGravityScale(g)
        if it and SURUKLENME > 0 and math.random() < 0.1 then
            local m = e:getMass()
            if type(m) ~= "number" or m <= 0 then m = 1 end
            e:addForce((math.random() * 2 - 1) * SURUKLENME * m,
                       (math.random() * 2 - 1) * SURUKLENME * m)
        end
        n = n + 1
    end
    return n
end

function OnInit()
    math.randomseed(math.floor((env.systemTime() or 0) % 100000))
    print("Uzay modu açık.")
end

function OnTick()
    local g = inNum("yercekimi", YERCEKIMI)
    local simdi = env.time()
    if g ~= uygulanan or simdi - sonTarama >= GUNCELLE then
        sayi = hepsine(g, g == 0)
        uygulanan = g
        sonTarama = simdi
    end
    outputs.num.etkilenen = sayi
end

local function normaleDon()
    hepsine(1, false)
    uygulanan = nil
end

function OnDeactivated() normaleDon() end
function OnDestroy() normaleDon() end
