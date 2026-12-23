# Cube of Knowledge (Bilgi Küpü)

Melon Playground / Melon Sandbox **Lua Chip** modu (oyun sürümü 36.0+).

Küple etkileşime girersin, küp 1 metre yükselir, döne döne solup yok olur. O anda sahnedeki
bütün NPC'ler düşünmeye başlar: öğrenir, hatırlar, konuşur, alet yapar, şehir ve ülke kurar, savaşır, barışır.

> **Durum:** Mod, oyunun kendisinde değil, onu taklit eden bir test sahnesinde denendi.
> Ayrıntı için aşağıdaki "Neyi bilmiyoruz" bölümüne bak.

## Kurulum

1. Sahneye bir **Lua Chip** koy, `CubeOfKnowledge.min.lua` dosyasının tamamını içine yapıştır.
2. Çipin `entity.cube` girişine küp olacak objeyi bağla. Bağlamazsan çip kendi küpünü yapar.
3. `entity.block` girişine **bir tuğla veya kutu** bağla. Binalar bunun kopyalarıyla yapılır (önemli, aşağıya bak).
4. Çipi etkinleştir ya da küpü tutup oynat. Hepsi bu.

### İsteğe bağlı bağlantılar (normal chip, buton, kol, herhangi bir obje)

| Giriş | Ne işe yarar |
|---|---|
| `array_entity.items` | Oyundan istediğin eşyalar: silah, balta, çekiç, tahta... NPC'ler bunları örnek alıp çoğaltır ve kullanır |
| `array_entity.npcs` | Akıllanmasını istediğin NPC'ler (oyun sahne taramasına izin vermezse gerekli) |
| `num.start` | Butonla küpü başlat |
| `num.speed` | Hızı doğrudan ayarla (0-40), örneğin normal chip'ten bir sayı |
| `num.faster` / `num.slower` | Hız butonları |
| `string.say` | Halka seslen: "barış", "savaş", "şehir kurun", "icat yapın", "yemek bulun"... Sana güvenen dinler, güvenmeyen reddeder |
| `string.load` | Eski bir hafıza kaydını yükle |

| Çıkış | İçerik |
|---|---|
| `string.chat`, `string.event`, `string.status` | Son konuşma, son olay, durum satırı (yazı gösteren bir objeye bağla) |
| `num.population`, `num.iq`, `num.nations`, `num.wars`, `num.speed_now` | Sayılar |
| `string.save` | Bütün zihinlerin kaydı |
| `string.debug` | Teşhis raporu |

## Hız çubuğu

Uyanıştan sonra ekranın üstünde belirir. Beyaz düğmeyi parmağınla sürükle: 0 (dur), 0.5, 1, 2, 3, 5, 10, 20, 40.
Çipi tekrar etkinleştirmek de hızı bir kademe artırır. x3'e kadar NPC'ler fizikle yürür, üstünde hızlı sarma gibi kayarlar.

## NPC'ler ne yapabiliyor

- **Baştan akıllılar:** Küp yok olduğu an düzgün konuşur, plan yapar ve işe koyulurlar. Başlangıç beyinleri önceden evrimle
  eğitildi (`tools/train.py`); el yazısı kurallardan değil, binlerce denenmiş yaşamdan gelir.
- **Zekâ yalnızca artar:** Hiç kimsenin zekâsı düşmez. Yeni doğan ve sonradan gelen, halkın seviyesinden başlar; ölenin bildikleri
  yakınlarına kalır. (Zekâ, oyun içi bir puandır: deneyim, beceri ve bilinen buluşlardan hesaplanır, 110 civarında başlar.)
- **Öğrenme:** Her NPC'nin kendi küçük ağı var (16 girdi, 18 eylem). Yaptığının sonucuna göre kararları değişir,
  uyurken son yaşadıklarını tekrar oynatır, sohbette ustasından öğrenir. Çocuklar anne babasının zihnini karışık miras alır.
- **Hafıza:** Kim vurdu, kim yardım etti, kaynak nerede, hangi karışım işe yaramadı, sen onu ne zaman havaya kaldırdın.
  Önemsiz anılar zamanla silinir. Oyunun kayıt özelliği çalışıyorsa sahne yeniden açılınca hatırlarlar.
- **Buluş:** 18 buluş var (ateş, balta, tuğla, metal, tarım, top, motor...). Tarifler söylenmez, deneyerek bulurlar.
- **Kendi aletleri:** Aletin biçimini değiştirip dener, iyi çıkanı saklar ve ona isim verirler ("Zanmi çekici").
- **Şehir ve ülke:** Kulübe, ev, tarla, atölye, sur, kule, meclis, kale, fabrika, Küp Anıtı. Meclis kurulunca ülke olurlar.
- **Siyaset:** Lider, takas, gerginlik, savaş, seferberlik, esir, teslim, fetih, barış, isyan, göç, terk edilmiş şehirlere dönüş. Liderler savaşın sonucundan ders çıkarır.
- **Sohbet:** İlk cümleden itibaren düzgün konuşurlar, konuştukça daha çok şey anlatır ve daha iyi öğretirler.
  Söyledikleri gerçek anılarından ve bilgilerinden gelir.
  Cümleler hazır kalıplardan kurulur; bu bir dil modeli değildir.
- **Sen:** Eşya bırakırsan "gökten hediye" sayar, savurursan sana güvenleri düşer.

x1 hızda ilk kulübeler 1-3, ilk ülke 2-5, ilk savaş çoğunlukla 5-10, Makine Çağı 13-21 dakikada gelir.

## Gerçekten baştan akıllılar mı?

`test/milestones.lua` aynı 40 dünyayı farklı başlangıç zihinleriyle yaşatır (test sahnesinden, eğitimde görülmemiş dünyalar):

| Başlangıç zihni | 3. dk bina | 6. dk bina | 6. dk icat | 10. dk nüfus | 6. dk buluş |
|---|---|---|---|---|---|
| **Evrimle eğitilmiş (mod)** | **6.8** | **11.5** | **10.4** | **15.3** | 8.6 |
| El yazısı içgüdü (ilk sürüm) | 1.0 | 5.2 | 0.7 | 12.3 | 12.1 |
| Boş zihin | 3.3 | 8.4 | 2.5 | 13.4 | 12.0 |

Yeni zihin önce yurt kurup alet geliştirir, bu yüzden buluşları biraz daha sonra tamamlar.

Öğrenme bunun üstüne ekler. Aynı beyinle, öğrenme açık ve kapalı:

| | 20. dk buluş | 35. dk buluş | 35. dk zekâ | 35. dk nüfus |
|---|---|---|---|---|
| **Öğrenme açık (mod)** | **17.4** | **18.0** (hepsi) | **183** | 11.4 |
| Öğrenme kapalı | 13.2 | 14.3 | 167 | **17.7** |

Öğrenen toplumun nüfusu uzun oyunda daha düşüktür: daha iyi silah yaptıkları için savaşları daha serttir.
Savaşsız, kalabalık bir dünya istersen `CFG.WARS = false` yap.

## Neyi bilmiyoruz

Lua Chip'in tam fonksiyon listesine erişilemedi. Şunların var olduğu açık kaynaklardan görüldü: `Entity(id)`, `getPosition`,
`setPosition`, `setVelocity`, `setColor`, `freeze`, `setCollisionEnabled`, `getRoot`, `getChildren`, `spawn.create`,
`spawn.clone`, `OnSpawned`. Diğerleri (silme, döndürme, ölçek, can, kamera, sahne tarama, kayıt) tahmini adlarla aranır.
Bulunamayan özellik atlanır, mod çalışmaya devam eder:

- **Blok adı:** `"brick"` gibi adlar tahmindir. `entity.block` bağlarsan bu sorun kalkar.
- **Sahne tarama yoksa:** Sadece `array_entity.npcs` ile bağladıkların ve çipin doğurdukları akıllanır.
- **Kayıt yoksa:** Hafıza sahne kapanınca silinir. `string.save` çıkışını saklayıp `string.load` ile geri verebilirsin.
- **Kamera yoksa:** Hız çubuğu ekranı takip etmez, küpün 7 metre üstünde durur.

Uyanıştan 15 saniye sonra konsola `[köprü] VAR: ... | YOK: ...` satırı yazılır. Bir şey çalışmazsa bu satır ve çipin
içindeki örnek API betiği, eksik adları düzeltmek için yeterlidir (`src/10_core.lua`, `ENT_NAMES` ve `MOD_NAMES`).

## Ayarlar

Betiğin başındaki `CFG` tablosu: nüfus (`MIN_NPCS`, `MAX_NPCS`), blok sınırı (`MAX_BLOCKS`), alan (`WORLD_R`), savaş (`WARS`),
yerdeki malzemeleri kullanma (`SALVAGE`). Telefon kasarsa önce `MAX_BLOCKS` ve `MAX_NPCS` değerlerini düşür.
`SALVAGE` açıkken NPC'ler senin bıraktığın odun, taş ve metal parçalarını toplayıp tüketir.

## Geliştirme

```sh
python3 tools/build.py        # src/*.lua -> CubeOfKnowledge.lua ve .min.lua
luajit test/run.lua           # testler (Lua 5.1 ve 5.4 ile de geçer)
luajit test/milestones.lua    # başlangıç beynini somut başarıyla ölçer
luajit test/learning.lua 40   # öğrenme açık/kapalı karşılaştırması
python3 tools/train.py        # başlangıç beynini yeniden eğitir
```

`onizleme.png` test sahnesinin çizimidir, oyundan ekran görüntüsü değildir.
