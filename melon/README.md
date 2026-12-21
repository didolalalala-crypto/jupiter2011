# Melon Playground Lua Chip modları

Oyundaki **Lua Chip** eşyasına yapıştırılan üç oyun modu:

| Dosya | Mod | Ne yapar |
|---|---|---|
| `1_dalga_modu.lua` | Dalga Modu | Canlılar ve silahlar dalga dalga gökten düşer; hepsi ölünce daha kalabalık yeni dalga gelir. |
| `2_kaos_yagmuru.lua` | Kaos Yağmuru | Sürekli rastgele eşya/bomba yağar; arada birkaç saniyelik ağır çekim olur. |
| `3_uzay_modu.lua` | Uzay Modu | Haritadaki her şeyin yerçekimini kapatır (ya da ters çevirir), eşyalar süzülür. |

## Nasıl kurulur

1. Oyunda spawn menüsünden **Lua Chip**'i haritaya koy.
2. Çipin kod düzenleyicisini aç, içindekini sil.
3. İstediğin `.lua` dosyasının içeriğinin hepsini kopyalayıp yapıştır, kaydet.
4. Çipi etkinleştir (aktif et). Mod başlar.
5. Kapatmak için çipi devre dışı bırak ya da sil: zaman ve yerçekimi normale döner.

Her dosyanın en üstünde **AYARLAR** bölümü var: alan genişliği, düşme yüksekliği,
dalga süresi, eşya listesi gibi sayıları oradan değiştirebilirsin.
Eşya adları oyunun spawn takma adlarıdır (`living_melon`, `pistol`, `crate` …).

## Kablolu girişler / çıkışlar (isteğe bağlı)

Hiçbir şey bağlamadan çalışırlar. İstersen:

- Dalga Modu: `zorluk` girişi (sayı); `dalga`, `kalan`, `sure`, `durum` çıkışları.
- Kaos Yağmuru: `hiz` girişi (saniyede eşya); `dusen`, `durum` çıkışları.
- Uzay Modu: `yercekimi` girişi (1 normal, 0 uzay, -1 ters); `etkilenen` çıkışı.

Bir giriş kullanmak için çipin ayarlarında o adla bir **number** girişi tanımla.

## Not

Kodlar Lua Chip API'sine göre yazıldı (`spawn.create`, `entity.all`, `env.setTimeScale`,
`camera.getPosition`, `OnSpawned` …) ama oyunda denenmedi. Hata çıkarsa çipin konsolundaki
mesajı gönder, düzelteyim.
