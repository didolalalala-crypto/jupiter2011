---------------------------------------------------------------- Türkçe ekler
local T = {}
local VOW = {a="a", ["ı"]="a", o="o", u="o", e="e", i="e", ["ö"]="ö", ["ü"]="ö",
             A="a", I="a", O="o", U="o", E="e", ["İ"]="e", ["Ö"]="ö", ["Ü"]="ö"}
local HARD = {["ç"]=1, f=1, h=1, k=1, p=1, s=1, ["ş"]=1, t=1}
local function tail(s)
  local v, last, lastV = "e", "", false
  for c in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    last = c
    if VOW[c] then v, lastV = VOW[c], true else lastV = false end
  end
  return v, last, lastV
end
local ACCV = {a = "ı", o = "u", e = "i", ["ö"] = "ü"}
function T.to(s)   local v, _, o = tail(s) return s .. "'" .. (o and "y" or "") .. ((v == "a" or v == "o") and "a" or "e") end
function T.at(s)   local v, l = tail(s) return s .. "'" .. (HARD[l] and "t" or "d") .. ((v == "a" or v == "o") and "a" or "e") end
function T.from(s) return T.at(s) .. "n" end
function T.of(s)   local v, _, o = tail(s) return s .. "'" .. (o and "n" or "") .. ACCV[v] .. "n" end
function T.acc(s)  local v, _, o = tail(s) return s .. "'" .. (o and "y" or "") .. ACCV[v] end

---- isimler
local NAMES = {"Deniz","Ada","Rüzgar","Güneş","Toprak","Umut","Yağmur","Evren","Derya","Ege","Işık","Kaya",
  "Yıldız","Çınar","Bulut","Doğa","Nehir","Poyraz","Ateş","Bilge","Ilgaz","Tuna","Defne","Bora","Lale","Aras",
  "Mira","Kuzey","Selin","Atlas","Ezgi","Barış","Duru","Alp","Sude","Eren","Naz","Mete","Elif","Kaan"}
local SY1 = {"Kar","Vel","Tor","Mel","Zan","Bel","Kor","Sel","Dor","Yal","Er","Al","Gün","Tan","Mor","Ur"}
local SY2 = {"ka","da","ve","mi","ra","lu","no","ta","ya","si","go","ne"}
local ENDS = {"kent","köy","hisar","burg","pınar","ova","tepe","dağ"}
local LANDS = {"istan","ya","onya","eli","land","arya"}
function T.person(used)
  for _ = 1, 40 do local n = U.pick(NAMES) if not used[n] then used[n] = true return n end end
  local n = U.pick(SY1) .. U.pick(SY2) .. U.pick(SY2)
  used[n] = true
  return n
end
function T.town() return U.pick(SY1) .. U.pick(SY2) .. U.pick(ENDS) end
function T.land() return U.pick(SY1) .. U.pick({"d","v","m","l","r","t"}) .. U.pick(LANDS) end
function T.word() return U.pick(SY1) .. U.pick(SY2) end

local KIND = {wood="odun", stone="taş", ore="maden", fiber="lif", food="yiyecek", brick="tuğla", metal="metal"}
local TOOL = {axe={"balta","baltası"}, hammer={"çekiç","çekici"}, spear={"mızrak","mızrağı"}, bow={"yay","yayı"},
  pickaxe={"kazma","kazması"}, sword={"kılıç","kılıcı"}, cannon={"top","topu"}, engine={"motor","motoru"}}
local TECH = {fire="ateş", blade="keskin taş", axe="balta", hammer="çekiç", rope="ip", spear="mızrak", bow="yay",
  brick="tuğla", metal="metal dökümü", pickaxe="kazma", sword="kılıç", seed="tarım", gear="dişli", forge="atölye",
  arch="kemer", cannon="top", engine="motor", flag="bayrak"}
local BUILD = {hut="kulübe", house="ev", farm="tarla", workshop="atölye", tower="kule", wall="sur",
  townhall="meclis", castle="kale", factory="fabrika", monument="Küp Anıtı"}
local ERAS = {"İlk Çağ","Taş Çağı","Ateş Çağı","Metal Çağı","Krallıklar Çağı","Makine Çağı"}

---- sohbet kalıpları
local L = {
  hello = {"Selam {o}, ben {n}.", "Merhaba {o}! Bugün kafam çok açık.", "Hey {o}, seni gördüğüme sevindim.", "{o}, gel biraz konuşalım."},
  hello2 = {"Selam {o}!", "Merhaba {o}, memnun oldum.", "Ben de seni arıyordum {o}.", "Hoş geldin {o}."},
  site = {"{d} tarafta {k} buldum, {m} metre kadar ileride.", "{k} lazımsa {d} tarafa bak, {m} metre.", "Aklında olsun: {d} tarafta {k} var."},
  site2 = {"Bunu aklıma yazdım.", "Sağ ol, oraya bakarım.", "Orayı bilmiyordum!", "Tamam, unutmam."},
  tech = {"Sana bir şey öğreteyim: {t}.", "Denedim ve oldu: {a} ile {b} birleşince {t} çıkıyor.", "{t} yapmayı çözdüm, izle."},
  tech2 = {"İnanılmaz, ben de yapabilirim!", "Demek öyle yapılıyormuş.", "Bunu herkese anlatmalıyız.", "Anladım, bir de ben deneyeyim."},
  skill = {"{w} işinde şunu fark ettim: acele etmeyince oluyor.", "Gel, {w} nasıl yapılır göstereyim.", "Çok hata yaptım ama {w} işini öğrendim."},
  skill2 = {"Gözüm açıldı.", "Ben de öyle yapayım.", "Senden çok şey öğreniyorum."},
  grudge = {"{e} bana vurdu, unutmadım.", "{e} denen kişiye güvenme.", "{e} yanıma gelmesin."},
  grudge2 = {"Bunu aklımda tutarım.", "Belki bir sebebi vardı?", "Ben de {e} için iyi şeyler duymadım."},
  friend = {"{e} iyi biri, bana yardım etti.", "{e} ile çalışmak güzel."},
  friend2 = {"Ben de severim.", "Tanışmak isterim.", "Güvendiğine ben de güvenirim."},
  hungry = {"Karnım çok aç, yiyecek bulmalıyız.", "Açlıktan düşünemiyorum."},
  hungry2 = {"Ben de acıktım.", "Tarla kurmalıyız.", "Biraz sabret, buluruz."},
  war = {"{c} ile savaştayız, dikkatli ol.", "Savaş zor ama {s} düşmeyecek.", "Keşke {c} ile konuşabilsek."},
  war2 = {"Yanındayım.", "Bu savaş bitsin artık.", "Silahım hazır.", "Kayıplarımızı unutmadım."},
  peace = {"{c} ile barış sürüyor, iyi oldu.", "{c} ile ticaret bize yarıyor."},
  peace2 = {"Umarım böyle kalır.", "Barış daha kârlı.", "Yine de surları sağlam tutalım."},
  plan = {"{s} için {b} yapıyoruz, yardım et.", "Sıradaki işimiz {b}.", "{b} bitince {s} büyüyecek."},
  plan2 = {"Malzeme getiririm.", "Hemen başlayalım.", "Ben taşırım, sen koy."},
  invent = {"Yeni aletimin adı {i}. Kendim tasarladım!", "{i} eskisinden çok daha iyi oldu."},
  invent2 = {"Bana da yapsana.", "Bunu nasıl düşündün?", "Dahi misin sen?"},
  cube = {"Küp yükselince birden düşünmeye başladım. Sen de mi?", "Küpten önce ne vardı, hatırlıyor musun?", "Küp gitti ama aklımızda bir şey bıraktı."},
  cube2 = {"Önce karanlıktı, sonra ışık.", "Hatırlamıyorum, sanki hiç yoktum.", "Belki geri gelir.", "Bence bizi sınıyor."},
  hand = {"Görünmez bir el beni kaldırdı, yemin ederim.", "Gökte biri var, bizi izliyor.", "Bazen biri beni çekiyor, göremiyorum."},
  hand2 = {"Bana da oldu!", "Yaratıcı olabilir mi?", "Korkma, belki oyun oynuyordur."},
  past = {"{x} günü hiç unutmuyorum: {y}.", "Hatırlıyor musun? {y}."},
  past2 = {"Nasıl unuturum.", "Sanki dün gibi.", "O gün çok şey değişti."},
  bump = {"Olmak üzereydi, bir daha deneyeceğim.", "Neredeyse çözüyordum!", "Elim henüz yatkın değil."},
  era = {"Artık {z} içindeyiz, ne çabuk oldu.", "Çocuklarımız bizden akıllı olacak."},
  era2 = {"Daha yeni başlıyoruz.", "Ben yarını merak ediyorum."},
  sad = {"{e} öldü. Onu özlüyorum.", "{e} için bir şey yapamadım."},
  sad2 = {"Onu unutmayacağız.", "Başın sağ olsun.", "Adını bir yere kazıyalım."},
  wake = {"Düşünüyorum, demek ki varım.", "Her şey bir anda netleşti.", "Önce yiyecek, sonra barınak. Plan bu.", "Küp bize akıl verdi, boşa harcamayalım.", "Birlikte çalışırsak burada bir şehir kurarız.", "Etrafı inceleyelim: su, taş, odun nerede?", "Bu elleri kullanmayı biliyorum. Hadi başlayalım.", "Demek dünya buymuş. Anlayacak çok şey var."},
  recall = {"Hatırlıyorum... daha önce de yaşadım.", "Bu yeri biliyorum!", "Anılarım geri geldi."},
  fight = {"Bu {s} için!", "Geri çekil!", "Bizi rahat bırakın!"},
  hurt = {"Kim yaptı bunu?", "Ah! Bunu unutmayacağım."},
  yes = {"Yaratıcı konuştu, dinleyelim.", "Duydum seni, {q}.", "Emredersin."},
  no = {"Sana güvenmiyorum, gökteki.", "Hayır. Kendi kararımı kendim veririm.", "Beni savurduğun günü unutmadım."},
}
local WORK = {gather="toplama", build="inşaat", fight="dövüş", craft="zanaat", speech="konuşma"}
