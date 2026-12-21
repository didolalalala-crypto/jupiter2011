# Lua Chip kodunu kaydet, sonra aynı çipi aç

Kod büyük ihtimalle oyun bozuk olduğu için değil, iki şeyden biri yüzünden siliniyor. Ya editörde **kaydet adımı atlanıyor**, ya da açılan çip **kodu hiç almamış başka (yeni) bir çip**. Lua Chip'in kodu ortak bir "script kütüphanesinde" durmuyor. Kod **her çipin kendi içinde**, `lua_chip_source` adlı bir alanda saklanıyor. Menüden yeni koyulan her çip de **"Getting Started" adlı hazır örnek kodla** başlıyor ([MelonLuaSandbox](https://github.com/xunxiing/MelonLuaSandbox); [melon-lua](https://pypi.org/project/melon-lua/)). Her açtığında gördüğün "ilk hal" büyük ihtimalle bu örnek kod. Yani o çip senin yapıştırdığın kodu hiç kaydetmemiş. Topluluk videolarında adımlar hep aynı sırada: **"kodu yapıştır → kaydet"**. Bu da editörün kendi kendine kaydetmediğini gösteriyor ([TikTok özetleri](https://www.tiktok.com/discover/melon-sandbox-lua)). Bir şeyi dürüstçe söylemem gerek: Kaydet düğmesinin tam adı ve simgesi, geri tuşu veya X'in yapılanları silip silmediği resmi bir kaynakta yazmıyor. Aşağıda **[DOĞRULANMADI]** diye işaretlediğim her şey tahmin ya da topluluk bilgisi. Sorunun bir nedeni daha olabilir: Oyunun kodu çalıştırması için içinde **`function OnTick()` olması şart**. 3 satırlık bir kodda bu yoksa kod hiç çalışmaz. Böyle bir kodun da kaydedilmeme ihtimali var **[DOĞRULANMADI]**.

## Telefonda adım adım kontrol listesi

Aşağıdaki sırayı dene. Hangi adımda düzeldiğini not al.

1. **Oyunu güncelle.** Lua Chip 36.0 sürümüyle geldi. Play Store veya App Store'daki en yeni sürümü kur ([fandom 36.0](https://melonsandbox.fandom.com/wiki/36.0)).
2. **Kodun yedeğini telefonun not uygulamasında tut.** Oyunun içinde kaybolursa tekrar yapıştırabilirsin.
3. **Haritaya bir Lua Chip koy** (Mekanizmalar / Mechanisms bölümünde). Sonra **o koyduğun çipin** editörünü aç. Editör nasıl açılıyor, kaynaklarda yazmıyor. Muhtemelen çipe basılı tutunca açılan menüden "düzenle" gibi bir seçenekle açılıyor **[DOĞRULANMADI]**.
4. **Editördeki örnek kodun hepsini sil.** Evet, çipin içindeki o yazıları silmen gerekiyor. Sonra kendi kodunu yapıştır.
5. **Kodda `function OnTick()` ... `end` olduğundan emin ol.** Yoksa en azından şunu dene:
   ```lua
   function OnTick()
     print("calisiyor")
   end
   ```
6. **Editörden çıkmadan önce kaydet / onayla düğmesine bas.** Geri tuşuyla ya da X ile direkt çıkma. Düğmenin tam adı veya simgesi (tik, disket, "Save" yazısı) bilinmiyor **[DOĞRULANMADI]**. Bir anlatımda "çarpı simgesine bas, sonra kaydet" deniyor. O çarpının ne işe yaradığı da belli değil ([TikTok özeti](https://www.tiktok.com/discover/how-to-code-chips-in-melon-sandbox)).
7. **Editörü kapat ve aynı çipi tekrar aç.** Kod duruyorsa çipte kayıtlı demektir.
8. **Haritayı / düzeneği kaydet.** Oyunu kapatıp açtıktan sonra yeni çip koyma. **Kaydettiğin haritayı yükle.**
9. **Hâlâ eski koda dönüyorsa** 5. adımdaki küçük kodla tekrar dene. O da dönüyorsa sorun yapıştırdığın kodda değil, kaydetme adımında ya da oyunun kendisinde.

## Kod her çipin içinde saklanıyor, ortak bir depoda değil

Topluluğun oyun dosyasından (APK) çıkardığı veriler aynı şeyi gösteriyor. Bir harita veya düzenek kaydı (`.melsave`) içinde her Lua Chip **kendi kodunu `lua_chip_source` alanında** tutuyor. Hemen yanında girişler (`lua_chip_inputs`), çıkışlar (`lua_chip_outputs`), hız (`lua_chip_tps`), öncelik ve komut sınırı (`lua_chip_instruction_cost`) da kayıtlı ([MelonLuaSandbox](https://github.com/xunxiing/MelonLuaSandbox)). Gerçek bir cihazdan alınmış çip şablonundaki varsayılan kod şöyle başlıyor: **"-- Lua Chip: Getting Started (runnable demo of all API modules)"**. Bu kod renk değiştiren bir örnek ("Color cycler") ([melon-lua](https://pypi.org/project/melon-lua/)). Bu yüzden ekranda bu yazıyı görüyorsan, açtığın çipe senin kodun hiç yazılmamış demektir.

Bundan pratik bir sonuç çıkıyor. **Menüden yeni koyduğun her çip örnek kodla başlar.** Kaydedilmemiş bir haritayı yeniden açarsan, ya da haritayı yeniden yüklersen/sıfırlarsan, oyun en son *kaydedilen* hali geri getirir. API belgelerine göre `world.load()` "son kaydı yeniden yükler", `world.reset()` da "başlangıç durumuna döndürür" ([persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)). Bir karışıklık kaynağı daha var. Kodun içindeki yerel değişkenler **diske kaydedilmiyor**. Oyunu yeniden açınca sayaçların sıfırlanması normal. Bu kodun silindiği anlamına gelmez ([persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)).

## Kodun sıfırlanmasının olası nedenleri

İnternette bu sorunla ilgili **resmi bir hata kaydı, yama notu ya da oyuncu şikâyeti bulamadım**. Reddit, Steam, itch.io ve genel aramalarda da bir şey çıkmadı. App Store'daki değişiklik notlarında 36.x için yalnızca "Chip - Lua scripting" ve genel hata düzeltmeleri geçiyor ([App Store](https://apps.apple.com/us/app/melon-sandbox/id1610874732), yalnızca arama özetinden). Bu yüzden aşağıdaki nedenler, verilerden çıkardığım tahminler. Olasılığa göre sıraladım.

| Olası neden | Ne kadar olası | Ne yapmalı |
|---|---|---|
| Editörde kaydet/onay düğmesine basmadan geri tuşu veya X ile çıkmak | Yüksek **[DOĞRULANMADI]** | Çıkmadan önce kaydet düğmesini bul ve bas |
| Kodlu çip yerine menüden yeni bir çip koyup onu açmak | Yüksek | Düzenlediğin çipi aç ya da kaydettiğin haritayı yükle |
| Haritayı kaydetmeden oyundan çıkmak veya yeniden yüklemek | Orta-yüksek | Çipi düzenledikten sonra haritayı kaydet |
| Kodda `function OnTick()` olmaması ya da hata içermesi | Orta (kod çalışmaz, geri dönüp dönmediği **[DOĞRULANMADI]**) | 5. adımdaki küçük kodla dene |
| Dışarıdan alınmış `.melsave` dosyasında aynı `instanceId` iki kez geçiyor | Düşük (yalnızca dosya içe aktarırken) | Topluluk geliştiricisine göre oyun böyle durumda **sessizce örnek koda döndürüyor** ([persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)) |

Kodun derlenmemesi konusunu biraz daha açayım. Resmi API metni şunu söylüyor: Fonksiyonların dışındaki kod **"ilk derlemede bir kez"** çalışıyor. `OnTick()` ise **"her tick'te çağrılan, ZORUNLU fonksiyon"** ([api reference.txt](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/api%20reference.txt)). Topluluk SDK'sının cihaz notlarına göre üç durum sorun çıkarıyor. Birincisi, oyun yalnızca gerçek bir `function OnTick()` tanımını çağırıyor. `OnTick = ...` diye atama yaparsan hiç çalışmıyor. İkincisi, `shared`'e en üst seviyede erişmek çipi çökertiyor. Üçüncüsü, çıkışlarda `outputs.num["dist"]` gibi köşeli parantezli yazım cihazda çalışmıyor. Bunun yerine **`outputs.num.dist`** yazmak gerekiyor ([melon-lua](https://pypi.org/project/melon-lua/); [persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)). Oyunda bir kayıt (log) ekranı da var. `print` beyaz, `warn` sarı, `error_log` kırmızı yazıyor. Ama bu ekranın arayüzde nerede olduğu bilinmiyor **[DOĞRULANMADI]**. Kırmızı satır görürsen kodda hata var demektir.

## Girişler ve çıkışlar kodun içinde değil, çipin üzerinde tanımlı

Kayıt dosyasında girişler ve çıkışlar **koddan ayrı** tutuluyor. Her biri `{Name, Type, LuaValue, CanBeChanged}` biçiminde bir liste ([melon-lua](https://pypi.org/project/melon-lua/)). Varsayılan çipte bir giriş ve iki çıkış var: **`target`** adında bir varlık (Entity) girişi, **`status`** (yazı) ve **`tick`** (sayı) çıkışları. Bunlara ek olarak sistemin kendi girişi ve çıkışları da var: `activation` ve `entity`. Kodun yaptığı tek şey bunları okumak ve yazmak. Okumak için `inputs.num.x` veya `inputs.entity.target`, yazmak için `outputs.string.status` gibi ifadeler kullanılıyor. Kod yeni giriş/çıkış oluşturmuyor. Bunlar büyük ihtimalle çipin kendi arayüzünden ekleniyor **[DOĞRULANMADI]**. Bir fandom özetinde bunun tersi söyleniyor, girişlerin "doğrudan kodda tanımlandığı" yazıyor. Ama bu bilgi de doğrulanmadı ([Lua Chip fandom](https://melonsandbox.fandom.com/wiki/Lua_Chip)).

Bunun pratikte bir önemi var. Yapıştırdığın kod çipte olmayan bir girişe bakıyorsa (örneğin `inputs.entity.player`), hata vermez. **0 veya boş değer okur.** Bu durumda kod çalışmıyor gibi görünür, sen de kodun silindiğini sanabilirsin. `inputs.entity.target == 0` olması o girişe kablo bağlanmadığı anlamına geliyor. Çıkışlara da **her tick'te** yeniden değer yazmak gerekiyor, yoksa 0'a veya boş değere düşüyorlar ([persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)).

## Sürüm, hız ve komut sınırları

| Konu | Bilinen değer | Kaynak |
|---|---|---|
| Gereken sürüm | **36.0 ve üstü** (çip kaydında `"AppVersion":"36.0"` yazıyor) | [melon-lua](https://pypi.org/project/melon-lua/); [PR #178](https://github.com/rehan-remade/universal-modder/pull/178) |
| Android paket adı | Oyunun adı değişse de paket hâlâ `com.studio27.MelonPlayground`, yani ayrı bir uygulama değil | [PR #178](https://github.com/rehan-remade/universal-modder/pull/178) |
| Saniyedeki tick (TPS) | Varsayılan **30** | [melon-lua](https://pypi.org/project/melon-lua/) |
| Tick başına komut sınırı | Cihaz şablonunda varsayılan **1000** | [API.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/API.md) |
| Sınır aşılırsa | `INSTRUCTION LIMIT IN __CHUNK_xx.ONTICK` hatası | [persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md) |
| En uzun kod boyu | **Bilinmiyor**, belgelenmiş bir karakter veya satır sınırı yok | — |
| Lua motoru | Lua-CSharp (5.2 tabanlı). `io`, `load`, `loadstring`, `debug`, `package` gibi kütüphaneler kapalı | [melon-lua](https://pypi.org/project/melon-lua/) |

3 satırlık bir kod bu sınırlara takılmaz. Yani senin sorununun nedeni sınırlar değil. Ama büyük, döngü dolu kodlar (örneğin yapay zekâya yazdırılmış uzun Venom scriptleri) 1000 komutluk tick sınırını aşıp hata verebilir. Arayüzde TPS ve komut sınırının ayarlanabildiği, ayarlanabiliyorsa hangi aralıkta olduğu doğrulanmadı **[DOĞRULANMADI]**. Lua Chip'in ücretsiz mi yoksa premium mu olduğuna dair de bir bilgi bulamadım. Premium olmayan kullanıcıların kodunun silinip silinmediği de bilinmiyor ([PR #178](https://github.com/rehan-remade/universal-modder/pull/178)).

## Sonuç

En önemli nokta şu: Melon Sandbox'ta kod "çipe" değil, **o belirli çip nesnesine ve kaydedilen haritaya** bağlı. Kodun kalıcı olması için iki ayrı kayıt gerekiyor. Önce editörde kaydet, sonra haritayı kaydet. Örnek kodun geri gelmesi, bu iki adımdan birinin eksik kaldığının en güçlü işareti. 5. adımdaki `OnTick`'li küçük kodla yapacağın test, sorunun kaydetme adımında mı yoksa kodda mı olduğunu birkaç saniyede ayırır. Bu raporun en büyük boşluğu, editördeki kaydet düğmesinin tam yerini gösteren görsel bir kaynağa ulaşılamamış olması. "How to Write in the Lua Chip in Melon Sandbox" adlı YouTube videosu gibi ekran kaydı içeren bir rehber ([YouTube](https://www.youtube.com/watch?v=FjCiIx9caTw)) bu soruyu en hızlı yanıtlayacak kaynak olur.
