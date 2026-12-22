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

- **Öğrenme:** Her NPC'nin kendi küçük ağı var (16 girdi, 18 eylem). Yaptığının sonucuna göre kararları değişir,
  uyurken son yaşadıklarını tekrar oynatır, sohbette ustasından öğrenir. Çocuklar anne babasının zihnini karışık miras alır.
- **Hafıza:** Kim vurdu, kim yardım etti, kaynak nerede, hangi karışım işe yaramadı, sen onu ne zaman havaya kaldırdın.
  Önemsiz anılar zamanla silinir. Oyunun kayıt özelliği çalışıyorsa sahne yeniden açılınca hatırlarlar.
- **Buluş:** 18 buluş var (ateş, balta, tuğla, metal, tarım, top, motor...). Tarifler söylenmez, deneyerek bulurlar.
- **Kendi aletleri:** Aletin biçimini değiştirip dener, iyi çıkanı saklar ve ona isim verirler ("Zanmi çekici").
- **Şehir ve ülke:** Kulübe, ev, tarla, atölye, sur, kule, meclis, kale, fabrika, Küp Anıtı. Meclis kurulunca ülke olurlar.
- **Siyaset:** Lider, takas, gerginlik, savaş, teslim, fetih, barış, isyan, göç. Liderler savaşın sonucundan ders çıkarır.
- **Sohbet:** Başta kesik kesik konuşurlar, konuştukça düzelir. Söyledikleri gerçek anılarından ve bilgilerinden gelir.
  Cümleler hazır kalıplardan kurulur; bu bir dil modeli değildir.
- **Sen:** Eşya bırakırsan "gökten hediye" sayar, savurursan sana güvenleri düşer.

x1 hızda ilk ülke yaklaşık 5-10, ilk savaş 10-15, Makine Çağı 10-20 dakikada gelir.

## Öğrenme gerçekten işe yarıyor mu?

`test/learning.lua` aynı dünyada öğrenmesi açık ve kapalı toplulukları karşılaştırır
(kişi başı dakikalık ödül, savaşsız, 25 dakika; sayılar test sahnesinden):

| Topluluk (40 tohum) | İlk 5 dk | Son 5 dk | Ortalama |
|---|---|---|---|
| İçgüdü + öğrenme (mod böyle çalışır) | 4.84 | 2.69 | **3.83 ± 0.02** |
| İçgüdü, öğrenme kapalı | 4.39 | 1.77 | 3.17 ± 0.03 |
| Boş zihin + öğrenme | 4.10 | 2.33 | **3.48 ± 0.03** |
| Boş zihin, öğrenme kapalı | 3.67 | 1.84 | 2.47 ± 0.02 |

Ödülün zamanla düşmesi beklenir: buluşlar tükenir, inşa alanı dolar. Önemli olan, öğrenenlerin her dönemde önde olması.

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
luajit test/learning.lua 40   # öğrenme karşılaştırması
```

`onizleme.png` test sahnesinin çizimidir, oyundan ekran görüntüsü değildir.
