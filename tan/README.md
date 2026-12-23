# Tan

Sabah rutini ve gün içi mola koçu. Kurulum gerektirmeyen, telefona eklenebilen bir web uygulaması (PWA); derleme adımı yok.

Yerelde: depo kökünde `python3 -m http.server`, sonra `http://localhost:8000/tan/`.

| Dosya | İçinde ne var |
|---|---|
| `js/data.js` | Olumlamalar, dualar, hareketler, yüz masajı yolları, nefesler, duş ve sabah adımlarının süreleri |
| `js/phrases.js` | Beş dilde günlük dil dersleri |
| `js/coaches.js` | Dört koçun karakteri, sesi, cümleleri ve yapay zekâ talimatı |
| `js/figure.js` | Koçların çizimi ve eklemli hareketleri (`MOVES`) |
| `js/sky.js` | Gökyüzü, güneş ve her günün kendi şafağı |
| `js/steps.js`, `js/player.js` | Sabah adımları ve molalar; adım oynatıcı |
| `js/face.js`, `mp/` | Kamera, yüz haritası (MediaPipe, cihaz üzerinde) |
| `js/brain.js` | Yapay zekâ koçu (claude.ai'de) ve çevrimdışı cevaplar |
| `js/onboard.js`, `js/screens.js` | Kurulum ve taramalar; Bugün, Yarın, Şafaklar, Koçum, Ayarlar |

Yeni bir dosya eklenirse `sw.js` içindeki listeye de yazılmalı ve `V` sürümü artırılmalı.
