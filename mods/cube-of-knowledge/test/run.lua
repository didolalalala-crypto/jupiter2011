-- çalıştır: luajit test/run.lua   (klasörün içinden)
package.path = "./test/?.lua;" .. package.path
local Mock = require("mock")
local FILE = arg[1] or "CubeOfKnowledge.lua"
local fails = 0
local function check(ok, what) if not ok then fails = fails + 1 end print((ok and "  geçti  " or "  KALDI  ") .. what) end
local function has(m, pat) for _, l in ipairs(m.log) do if l[2]:find(pat, 1, true) then return l[1], l[2] end end end
local function noErr(m) check(#m.errs == 0, "betik hatası yok" .. (m.errs[1] and (": " .. m.errs[1]) or "")) end

print("1) Tam API: küp animasyonu ve uyanış")
do
  math.randomseed(1)
  local m = Mock.new({profile = "full"})
  local cube = m.make("gold_cube", 0, 0.5)
  m.env.inputs.entity.cube = cube
  m.load(FILE)
  m.run(3)
  check(m.env.outputs.num.population == 0, "etkileşimden önce kimse uyanık değil")
  local y0 = m.ents[cube].y
  m.env.OnActivated()
  local top, lastA, mono = y0, 1, true
  local half
  for i = 1, 20 * 7 do
    m.tick()
    local e = m.ents[cube]
    if not e then break end
    top = math.max(top, e.y)
    if m.time > 3 + 2.3 then if e.c[4] > lastA + 1e-9 then mono = false end lastA = e.c[4] end
  end
  check(math.abs(top - y0 - 1) < 0.06, ("küp 1 metre yükseldi (%.2f)"):format(top - y0))
  check(mono and lastA < 0.05, "saydamlık yavaşça sıfıra indi")
  check(m.ents[cube] == nil, "küp yok oldu")
  check(m.env.outputs.num.population >= 8, "bütün NPC'ler uyandı: " .. tostring(m.env.outputs.num.population))
  m.run(10)
  -- hız çubuğu: düğmeyi parmakla sağa sürükle
  local knob
  for _, e in pairs(m.ents) do if e.sx == 0.45 then knob = e end end
  check(knob ~= nil and knob.y > 10, "hız çubuğu kameranın üstünde")
  local s0 = m.env.outputs.num.speed_now
  for _ = 1, 12 do knob.x = knob.x + 0.15 m.tick() end
  check(m.env.outputs.num.speed_now > s0, "düğme sürüklenince hız arttı: x" .. s0 .. " -> x" .. m.env.outputs.num.speed_now)
  m.env.inputs.num.speed = 10 m.tick()
  check(m.env.outputs.num.speed_now == 10, "num.speed girişi (normal chip) hızı ayarlıyor")
  m.env.inputs.num.faster = 1 m.tick() m.tick()
  check(m.env.outputs.num.speed_now == 20, "num.faster butonu bir kademe artırıyor")
  noErr(m)
end

local function long(opt, seed, sec, speed, prep)
  opt.seed = seed
  math.randomseed(seed)
  local m = Mock.new(opt)
  if prep then prep(m) end
  m.load(FILE)
  m.run(3) m.env.OnActivated() m.run(9)
  m.env.inputs.num.speed = speed
  m.run(sec)
  return m
end

print("2) Uygarlık (5 farklı tohum, 25 dk simülasyon)")
local agg = {tech = 0, wars = 0, nations = 0, inv = 0, towns = 0}
for seed = 1, 5 do
  local W
  local m = long({profile = "full", hills = seed % 2 == 0}, seed, 75, 20, function(m) m.env.CUBE_TEST = function(w) W = w end end)
  local o = m.env.outputs
  local b, i, w, n, r = 0, 0, 0, 0, 0
  for _, l in ipairs(m.log) do
    if l[2]:find("BULUŞ", 1, true) then b = b + 1 end
    if l[2]:find("İCAT", 1, true) then i = i + 1 end
    if l[2]:find("SAVAŞ!", 1, true) then w = w + 1 end
    if l[2]:find("ülkesi kuruldu", 1, true) then n = n + 1 end
    if l[2]:sub(1, 1) == "[" then r = r + 1 end
  end
  print(("   tohum %d: buluş %d, icat %d, savaş %d, ülke %d, konuşma %d | %s"):format(seed, b, i, w, n, r, o.string.status))
  check(r >= 150, "bol bol sohbet ediyorlar: " .. r)
  agg.tech, agg.inv, agg.wars, agg.nations = agg.tech + b, agg.inv + i, agg.wars + w, agg.nations + n
  local wrong = 0
  for _, s in ipairs(W.towns) do for _, b in ipairs(s.blds) do for _, sl in ipairs(b.blocks) do
    if sl.ch == "F" and sl.e and math.abs(m.ents[sl.e.__id].c[1] - W.colorOf(s)[1]) > 0.01 then wrong = wrong + 1 end
  end end end
  check(wrong == 0, "bayraklar ülkenin renginde")
  noErr(m)
  check(m.count() < 420, "nesne sayısı sınırda: " .. m.count())
end
check(agg.tech >= 25, "buluşlar yapılıyor: " .. agg.tech)
check(agg.inv >= 5, "kendi aletlerini tasarlıyorlar: " .. agg.inv)
check(agg.nations >= 6, "ülkeler kuruluyor: " .. agg.nations)
check(agg.wars >= 3, "savaşlar çıkıyor: " .. agg.wars)

print("3) En az API (yalnızca doğrulanmış fonksiyonlar + bağlanmış bir tuğla)")
do
  local W
  local m = long({profile = "min", hills = true}, 7, 60, 10, function(m) m.env.CUBE_TEST = function(w) W = w end m.env.inputs.entity.block = m.make("Kutu", 3, 0.5) end)
  noErr(m)
  check(m.env.outputs.num.population >= 8, "nüfus: " .. m.env.outputs.num.population)
  local gap, c = 0, 0
  for _, t in ipairs(W.towns) do for _, b in ipairs(t.blds) do
    gap = math.max(gap, math.abs(b.blocks[1].y - 0.5 - m.ground(b.x + b.w / 2))) c = c + 1
  end end
  check(c > 0 and gap < 0.9, ("binalar engebeli zemine oturuyor (en büyük fark %.2f m)"):format(gap))
  check(has(m, "yeni yapı"), "bina yapabildiler")
end

print("4) Hiç blok üretilemezse çökme olmamalı")
do
  local m = long({profile = "min"}, 8, 60, 10)
  noErr(m)
  check(m.env.outputs.num.population >= 8 and m.env.outputs.num.iq > 70, "zihinler yine de çalışıyor")
end

print("5) Hafıza: kaydet, sahneyi yeniden aç, hatırlasınlar")
do
  local vars = {}
  local m = long({profile = "full", vars = vars}, 3, 60, 20)
  m.env.OnDestroy()
  local save = vars.cube_of_knowledge
  check(type(save) == "string" and #save > 1000, "kayıt boyu " .. #(save or ""))
  local names = {}
  for _, l in ipairs(m.log) do local t = l[2]:match("^%* (%S+), .+ kurdu") if t then names[#names + 1] = l[2] end end
  local m2 = long({profile = "full", vars = vars}, 99, 1, 1)
  noErr(m2)
  check(has(m2, "Hepsi geçmişi hatırlıyor"), "eski zihinler geri geldi")
  check(m2.env.outputs.num.iq >= m.env.outputs.num.iq - 12, "zekâ korundu: " .. m.env.outputs.num.iq .. " -> " .. m2.env.outputs.num.iq)
  local m3 = long({profile = "full", vars = {cube_of_knowledge = "COK1tn1;"}}, 5, 5, 1)
  noErr(m3)
  check(m3.env.outputs.num.population >= 8, "bozuk kayıt oyunu bozmuyor")
end

print("6) Oyuncunun eşyaları, sesi ve eli")
do
  math.randomseed(11)
  local m = Mock.new({profile = "full"})
  local W
  m.env.CUBE_TEST = function(w) W = w end
  local ids = {m.make("ak47", -3, 0.5), m.make("wooden_plank", 3, 0.5)}
  m.env.inputs.array_entity.items = ids
  m.load(FILE) m.run(3) m.env.OnActivated() m.run(40)
  local x = 0
  for _, e in pairs(m.ents) do if e.human then x = e.x break end end
  m.make("steel_sword", x, 0.5) m.make("wood_log", x + 1, 0.5)
  m.run(60)
  check(has(m, "kullanmayı öğreniyor"), "yere bırakılan silahı buldular")
  m.env.inputs.string.say = "şehir kurun" m.run(2)
  check(has(m, "Yaratıcı: "), "oyuncunun sözünü duyuyorlar")
  local h
  for _, e in pairs(m.ents) do if e.human then h = e end end
  for _, e in pairs(m.ents) do if e == h or e.root == h.id then e.x, e.y = e.x + 6, e.y + 4 end end
  m.run(1)
  local felt
  for _, n in ipairs(W.npcs) do for _, x in ipairs(n.mem) do if x.k == "hand" then felt = n.name end end end
  check(felt, "havaya kaldırılan NPC bunu hatırlıyor: " .. tostring(felt))
  check(has(m, "[köprü] VAR:"), "teşhis raporu yazıldı")
  noErr(m)
end
print("7) Baştan akıllılar ve zekâ yalnızca artıyor")
do
  local low, down, worst, newLow, broken = 999, 0, 0, 0, 0
  for seed = 21, 23 do
    local m = Mock.new({profile = "full", seed = seed})
    local W, M
    m.env.CUBE_TEST = function(a, b) W, M = a, b end
    m.load(FILE) m.run(3) m.env.OnActivated() m.run(8)
    for _, n in ipairs(W.npcs) do low = math.min(low, M.iq(n)) end
    m.run(40)
    for _, l in ipairs(m.log) do if l[2]:sub(1, 1) == "[" and l[2]:find("%.%.%. ") and not l[2]:find("Hatırlıyorum", 1, true) then broken = broken + 1 end end
    m.env.inputs.num.speed = 20
    local iq, avg = {}, 0
    for _ = 1, 20 * 60 do
      m.tick()
      local s, c = 0, 0
      for _, n in ipairs(W.npcs) do if not n.dead then
        local q = M.iq(n)
        if iq[n] and q < iq[n] then down = down + 1 end
        if not iq[n] and avg > 0 then newLow = math.max(newLow, avg - q) end
        iq[n] = q s = s + q c = c + 1
      end end
      if c > 0 then worst = math.max(worst, avg - s / c) avg = math.max(avg, s / c) end
    end
    noErr(m)
  end
  check(low >= 110, "küp yok olur olmaz en düşük zekâ: " .. low)
  check(broken == 0, "ilk cümleden itibaren düzgün konuşuyorlar")
  check(down == 0, "hiç kimsenin zekâsı düşmedi")
  check(newLow <= 5, ("yeni gelenler halkın seviyesinden başlıyor (en büyük fark %.1f)"):format(newLow))
  check(worst <= 6, ("ortalama da gerilemiyor (ölümlerle en büyük oynama %.1f)"):format(worst))
end
print(fails == 0 and "\nHEPSİ GEÇTİ" or ("\n" .. fails .. " TEST KALDI"))
os.exit(fails == 0 and 0 or 1)
