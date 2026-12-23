'use strict';
// Everything the coaches teach, in one place. Times are seconds.

const NEEDS = { enerji: 'Enerji', sakinlik: 'Sakinlik', ozguven: 'Özgüven', duzen: 'Düzen', sevgi: 'Kendime şefkat', odak: 'Odak' };
const AFFIRM = {
  enerji: ['Bugün bana yetecek kadar gücüm var.', 'Bedenim uyanıyor, ben de onunla uyanıyorum.', 'Küçük bir adım bile beni hareket ettirir.', 'Bugüne merakla başlıyorum.', 'Enerjimi bana iyi gelen şeylere veriyorum.', 'Kalktım, demek ki başlayabiliyorum.'],
  sakinlik: ['Acele etmeden de yetişebilirim.', 'Nefesim hep benimle, istediğim an ona dönebilirim.', 'Her şeyi bugün çözmek zorunda değilim.', 'Kontrol edemediğimi bırakıyorum.', 'Yavaş olmak geride kalmak değil.', 'İçimde sakin bir yer var, orayı biliyorum.'],
  ozguven: ['Kendi sözüme güveniyorum.', 'Yerim burada ve bunu hak ettim.', 'Hata yapabilirim, yine de devam ederim.', 'Sesimi duyurmaktan çekinmiyorum.', 'Bugüne kadar aştıklarım gücümün kanıtı.', 'Kendimi başkasıyla kıyaslamıyorum.'],
  duzen: ['Bugün en önemli tek işi önce yapıyorum.', 'Kendime verdiğim sözü tutuyorum.', 'Az ama düzenli olan bana yeter.', 'Karar vermek bana hafiflik veriyor.', 'Bitirdiğim her şey bana alan açıyor.', 'Bugünün planını ben yapıyorum.'],
  sevgi: ['Kendimle sevdiğim biriyle konuşur gibi konuşuyorum.', 'Bedenim beni her gün taşıyor, ona teşekkür ederim.', 'Olduğum halimle değerliyim.', 'Dinlenmeye de hakkım var.', 'Bugün kendime nazik davranıyorum.', 'Aynadaki kişiyi seviyorum.'],
  odak: ['Dikkatimi nereye vereceğimi ben seçiyorum.', 'Bir seferde tek bir şey yapıyorum.', 'Bildirimler bekleyebilir, ben beklemem.', 'Başladığım işin içinde kalabiliyorum.', 'Dağılırsam sakince geri dönerim.', 'Bugün derin bir nefes kadar net düşünüyorum.']
};
const DUA = [
  ['Rabbi yessir velâ tuassir, Rabbi temmim bi\'l-hayr.', 'Rabbim kolaylaştır, zorlaştırma; Rabbim hayırla tamamla.'],
  ['Allah\'ım, bu günü bana ve sevdiklerime hayırlı eyle.'], ['Allah\'ım, bana bugün sabır, sağlık ve güzel söz ver.'],
  ['Allah\'ım, yolumu açık, işimi bereketli, kalbimi geniş eyle.'], ['Allah\'ım, bugün kimseyi kırmamayı, kırılınca da affedebilmeyi nasip et.'], ['Verdiğin her nimet için şükürler olsun.']
];
const THANKS = ['Bugün uyandığım için şükrediyorum.', 'Beni taşıyan bedenime teşekkür ediyorum.', 'Yanımda olan insanlar için şükrediyorum.', 'Bugün karşıma çıkacak iyi şeylere yer açıyorum.', 'Elimdekinin kıymetini biliyorum.'];
const THANK_CHIPS = ['Sağlığım', 'Ailem', 'Sıcak bir ev', 'Bu sessizlik', 'Bir arkadaşım', 'Dünkü bir gülüş', 'Yeni bir gün'];
const CHEER = ['Bugün bir şeyi yüzde yüz değil, yüzde seksen yap. Bitmiş olur.', 'Şu an ertelediğin işin ilk iki dakikasını yap, gerisi kolaylaşır.', 'Sabah kalktın, rutinini yaptın. Bugün zaten kazandın.', 'Birine teşekkür mesajı at. İkinize de iyi gelir.', 'Yorgunsan yavaşla, durma.', 'Bugün kendine bir kere "aferin" de. Şimdi olabilir.', 'Her "evet" bir "hayır"dır. Neye hayır diyorsun?', 'Mükemmel gün yok, toparlanan gün var.', 'Bir saat sonraki sen, şimdiki sana teşekkür etsin.', 'Omuzlarını indir, çeneni gevşet. Bak, hemen değişti.'];
const HIDDEN = { sakin: ['Güvendeyim.', 'Yavaşlayabilirim.', 'Bedenim gevşiyor.', 'Her şey yolunda.', 'Kendime yeterim.', 'Nefesim derin.', 'Bugün hafifim.', 'Huzurluyum.'], enerji: ['Güçlüyüm.', 'Bugün benim günüm.', 'Başlıyorum ve bitiriyorum.', 'Enerjim yükseliyor.', 'Kendime güveniyorum.', 'Hazırım.', 'Cesurum.', 'Yapabilirim.'] };

// movement: [figure move, name, seconds, cue]
const LYMPH = [
  ['kopru', 'Köprücük pompası', 35, 'Ellerini çaprazla, köprücük kemiğinin altına koy. Küçük küçük bastır, bırak.'],
  ['kol', 'Kol pompası', 40, 'Kolları yukarı uzat, dirseği bükerek indir. Koltuk altın açılıp kapansın.'],
  ['omuz', 'Omuz daireleri', 30, 'Omuzları yukarı, geriye, aşağı çevir. Boynun uzun kalsın.'],
  ['capraz', 'Çapraz dirsek diz', 45, 'Karşı dirsek, karşı diz. Karnını hafifçe topla.'],
  ['parmak', 'Parmak ucu', 35, 'Yavaşça parmak ucuna çık, bir an dur, in. Baldırların pompa gibi çalışsın.'],
  ['salla', 'Kol savurma', 35, 'Kolların ip gibi gevşek. Gövden dönsün, kollar peşinden gelsin.'],
  ['sicra', 'Hafif sekme', 35, 'Topuklar yerden az kalksın yeter. Zıplama değil, titreşim.'],
  ['yana', 'Yana uzanma', 40, 'Bir elini başının üstünden uzat, yanın boydan boya açılsın.'],
  ['karin', 'Karın nefesi', 30, 'Eller karında. Burundan al, karnın şişsin. Yavaşça ver.']
];
const DESK = [
  ['boyun', 'Boyun esnetme', 60, 'Kulağını omzuna yaklaştır. Elin sadece ağırlık yapsın, çekme.'],
  ['kurek', 'Kürek sıkıştırma', 60, 'Kolları kaktüs gibi aç, kürek kemiklerini birbirine yaklaştır.'],
  ['donus', 'Oturarak dönüş', 60, 'Kalçan sabit, gövdeni çevir, arkana bak. Nefes verirken derinleş.'],
  ['bilek', 'Bilek daireleri', 60, 'Klavyeyi bırak. Bileklerini yavaşça çevir, yarısında yön değiştir.'],
  ['kalk', 'Otur kalk', 60, 'Sandalyenin ucuna in, dokun, kalk. Ağırlık topuklarda.'],
  ['uzan', 'Tavana uzan', 60, 'Parmak ucuna çık, tavana uzan, sonra her şeyi bırak.'],
  ['parmak', 'Baldır pompası', 60, 'Masaya tutunabilirsin. Çık, bir an dur, yavaş in.'],
  ['omuz', 'Omuz daireleri', 60, 'Geriye doğru büyük daireler. Kulakla omuz arası açılsın.']
];
const EYES = ['goz', 'Göz molası', 60, 'En az altı metre uzağa bak. Sonra sağa, sola; ardından gözlerini kapat.'];

// breathing: phases are [what, seconds, size of the sun 0..1]
const BREATH = {
  kutu: { name: 'Kutu nefesi', why: 'Dağınık hissettiğinde. Dört eşit kenar, tek odak.', ph: [['Al', 4, 1], ['Tut', 4, 1], ['Ver', 4, 0], ['Tut', 4, 0]] },
  uzun: { name: 'Uzun veriş', why: 'Gerginken. Uzun nefes vermek kalp atışını yavaşlatır.', ph: [['Al', 4, 1], ['Ver', 6, 0]] },
  ic: { name: 'Çifte iç çekiş', why: 'Hızlıca rahatlamak için: iki kısa al, bir uzun ver.', ph: [['Al', 2, .72], ['Biraz daha', 1, 1], ['Uzun ver', 6, 0]] },
  esit: { name: 'Eşit nefes', why: 'Toparlanmak için. Al ve ver aynı uzunlukta.', ph: [['Al', 5, 1], ['Ver', 5, 0]] },
  dys: { name: '4-7-8', why: 'Akşam için. Başın dönerse tutma süresini kısalt.', ph: [['Al', 4, 1], ['Tut', 7, 1], ['Ver', 8, 0]] }
};

// face paths: point names come from the face map. s: strokes drawn on one side and mirrored; dots: places to press
const GUASHA = [
  { t: 'Boyun', s: [['kulak', 'boyunY', 'kopru']], d: 'Kulağın altından köprücüğe, aşağı doğru. Yolu önce burası açar.' },
  { t: 'Çene hattı', s: [['cene', 'ceneY', 'cenek', 'kulak']], d: 'Çenenin ortasından kulağına. Sonunda minik bir titreşim.' },
  { t: 'Ağız kenarı', s: [['agiz', 'yanakA', 'kulak']], d: 'Dudağının köşesinden kulağa doğru, hafifçe yukarı.' },
  { t: 'Elmacık', s: [['burun', 'elma', 'sakak']], d: 'Burnunun yanından elmacığın altına, oradan şakağa.' },
  { t: 'Göz altı', s: [['gozIc', 'gozAlt', 'sakak']], d: 'Tüy kadar hafif. İç köşeden şakağa.' },
  { t: 'Kaş', s: [['kasIc', 'kas', 'sakak']], d: 'Kaşının üstünden şakağa. Alnın gevşesin.' },
  { t: 'Alın', s: [['alinA', 'alin'], ['kas', 'alinY']], d: 'Kaşların arasından saç çizgisine, yukarı doğru.' },
  { t: 'Boyun, kapanış', s: [['kulak', 'boyunY', 'kopru']], d: 'Topladığını aşağı indir. Son üç geçiş.' }
];
const YOGA = [
  { t: 'Yanak kaldırma', x: [{ open: .75, w: 7, smile: 0 }, { open: .4, w: 14, smile: 1.7, brow: .4 }], d: 'Ağzını O yap, sonra sadece yanaklarınla gülümse. Tut, bırak.' },
  { t: 'Uzağa bak', x: [{ wide: 0, smile: .4 }, { wide: 1.3, brow: 1.4, smile: .3 }], d: 'Alnını kırıştırmadan gözlerini aç. Beş saniye, sonra gevşet.' },
  { t: 'Tavanı öp', x: [{ up: .4, open: 0, w: 11, smile: .3 }, { up: 1.5, open: .16, w: 4.500, smile: -.3 }], d: 'Başını geriye al, dudaklarını tavana uzat. Boynun uzasın.' },
  { t: 'Balon', x: [{ open: 0, w: 8, smile: 0, roll: -7 }, { open: 0, w: 8, smile: 0, roll: 7 }], d: 'Yanaklarını havayla doldur, havayı sağa sola gezdir.' },
  { t: 'Aslan', x: [{ close: 1, open: 0, w: 7, smile: 0 }, { open: 1.1, w: 13, wide: 1.4, smile: .3 }], d: 'Yüzünü topla, sonra ağzını ve gözlerini kocaman aç. Sesli ver.' },
  { t: 'Bırak', x: [{ close: 1, smile: .5 }, { close: 1, smile: .9 }], d: 'Gözlerini kapat. Çenen ağırlaşsın, dilin yerine otursun.' }
];
const CARE = [
  { t: 'Yüzünü temizle', s: [['burun', 'elma'], ['cene', 'ceneY'], ['alinA', 'kas']], d: 'Ilık su, küçük daireler, parmak uçları. Otuz saniye yeter.' },
  { t: 'Serum ya da tonik', dots: ['alin', 'elma', 'cene', 'burun'], d: 'Kullanıyorsan şimdi. Ovalama, avcunla bastır.' },
  { t: 'Krem', s: [['burun', 'elma', 'sakak'], ['cene', 'ceneY', 'cenek'], ['alinA', 'alin']], d: 'Beş noktaya koy, içten dışa ve yukarı yay.' },
  { t: 'Güneş koruyucu', dots: ['alin', 'elma', 'burun', 'cene', 'boyunY'], d: 'En son adım. İki parmak boyu, kulak ve boyun dahil.' }
];
const BODYCARE = [['kremKol', 'Kollar', 'Bilekten omza doğru, uzun hareketlerle. Dirsekler dahil.'], ['kremBacak', 'Bacaklar', 'Ayak bileğinden dize, dizden yukarı.'], ['kremKarin', 'Karın', 'Avcunla, saat yönünde geniş daireler.']];

const SHOWER = {
  kisa: [['Islan', .2, 'Ilık suyun altına gir, omuzlarını indir.'], ['Yıkan', .5, 'Hızlı ve sıralı: saç, kollar, gövde, bacaklar.'], ['Durulan', .3, 'Suyu enseden bırak. Sonunda istersen on saniye serin.']],
  uzun: [['Islan', .1, 'Sadece su. Omuzların insin, nefesin uzasın.'], ['Saç', .2, 'Şampuanı saç dibine, parmak uçlarınla masaj yaparak.'], ['Bakım', .15, 'Kremini uçlara sür ve beklet.'], ['Beden', .25, 'Ayaklardan yukarı, kalbe doğru.'], ['Keyif', .2, 'Hiçbir şey yapma. Müziği dinle.'], ['Serin bitiş', .1, 'İstersen suyu serinlet. Kalp rahatsızlığın varsa ılıkta kal.']]
};

// the morning: seconds for short, normal and long
const STEPS = {
  ayna: { t: 'Ayna', d: [50, 80, 130], ic: 'mirror' }, dis: { t: 'Diş ve dil', d: [140, 140, 150], ic: 'brush' }, su: { t: 'İlk bardak', d: [25, 25, 25], ic: 'drop' }, takviye: { t: 'Takviye', d: [20, 20, 20], ic: 'pill' },
  lenf: { t: 'Uyanış hareketleri', d: [150, 220, 300], ic: 'walk' }, sukur: { t: 'Şükür', d: [40, 60, 100], ic: 'heart' }, dus: { t: 'Duş', d: [180, 300, 720], ic: 'shower' }, krem: { t: 'Krem', d: [60, 150, 210], ic: 'sun' },
  yuz: { t: 'Yüz masajı', d: [120, 120, 240], ic: 'face' }, giyin: { t: 'Giyinme', d: [180, 300, 420], ic: 'hanger' }, canta: { t: 'Çanta ve su', d: [45, 60, 60], ic: 'bag' }, araba: { t: 'Yol', d: [420, 600, 900], ic: 'road', road: true }, is: { t: 'Varış suyu', d: [20, 20, 20], ic: 'drop', road: true }
};
const MODES = { kisa: { t: 'Kısa', i: 0, s: 'Hızlı duş, az ama tam.' }, normal: { t: 'Normal', i: 1, s: 'Her adıma yetecek kadar.' }, uzun: { t: 'Uzun', i: 2, s: 'Uzun duş, geniş bakım.' } };

// clothes: slot, drawing, colour, name, weather (s sıcak, l ılık, k soğuk)
const CLOTHES = {
  ust: [['gomlek', '#f7f8f5', 'Beyaz gömlek', 'sl'], ['tisort', '#ff6b47', 'Mercan tişört', 's'], ['kazak', '#2f9a94', 'Petrol kazak', 'k'], ['gomlek', '#7db8e8', 'Mavi gömlek', 'sl'], ['kazak', '#e8b35a', 'Hardal kazak', 'lk'], ['tisort', '#1d2f3b', 'Lacivert tişört', 'sl']],
  dis: [['yok', '#888', 'Üstüne bir şey yok', 's'], ['ceket', '#22384a', 'Lacivert blazer', 'lk'], ['ceket', '#d8a25e', 'Camel mont', 'k'], ['ceket', '#e0457b', 'Pembe blazer', 'l']],
  alt: [['pantolon', '#3f6ea5', 'Kot pantolon', 'lk'], ['pantolon', '#22303a', 'Siyah kumaş pantolon', 'slk'], ['etek', '#c9583c', 'Kiremit midi etek', 'sl'], ['pantolon', '#e6ddcb', 'Krem pantolon', 'sl'], ['etek', '#2a4a45', 'Koyu yeşil etek', 'lk']],
  ayak: [['spor', '#ffffff', 'Beyaz spor ayakkabı', 'sl'], ['topuklu', '#1d1a20', 'Siyah topuklu', 'sl'], ['bot', '#8a5436', 'Taba bot', 'lk'], ['spor', '#ffcf3f', 'Sarı spor ayakkabı', 'sl']],
  aks: [['kolye', '#ffc71f', 'İnce kolye', 'slk'], ['kupe', '#ffc71f', 'Halka küpe', 'slk'], ['fular', '#ff6b47', 'Mercan fular', 'lk'], ['saat', '#22384a', 'Kol saati', 'slk'], ['canta', '#8a5436', 'Taba çanta', 'slk']]
};
const SLOTS = { ust: 'Üst', dis: 'Üstüne', alt: 'Alt', ayak: 'Ayakkabı', aks: 'Aksesuar' };
const KINDS = { ust: { gomlek: 'Gömlek', tisort: 'Tişört', kazak: 'Kazak' }, dis: { ceket: 'Ceket' }, alt: { pantolon: 'Pantolon', etek: 'Etek' }, ayak: { spor: 'Spor ayakkabı', topuklu: 'Topuklu', bot: 'Bot' }, aks: { kolye: 'Kolye', kupe: 'Küpe', fular: 'Fular', saat: 'Saat', canta: 'Çanta' } };
const MALE_SKIP = ['etek', 'topuklu', 'kupe', 'kolye'];
function garment(k, c) {
  const d = 'rgba(0,0,0,.16)', l = 'rgba(0,0,0,.28)';
  const G = {
    tisort: `<path fill="${c}" d="M34 18 14 30l8 20 10-5v57h36V45l10 5 8-20-20-12Q50 30 34 18Z"/><path fill="${d}" d="M56 26q7-2 10-8l20 12-8 20-10-5v57H56Z"/>`,
    gomlek: `<path fill="${c}" d="M36 16 18 26 8 84l12 3 10-42v59h40V45l10 42 12-3-10-58-18-10L50 28Z"/><path fill="${d}" d="M57 24l7-8 18 10 10 58-12 3-10-42v59H57Z"/><path fill="none" stroke="${l}" stroke-width="1.600" d="M50 28v76M36 16l5 16 9-4 9 4 5-16"/><g fill="${l}"><circle cx="53.500" cy="44" r="1.500"/><circle cx="53.500" cy="60" r="1.500"/><circle cx="53.500" cy="76" r="1.500"/></g>`,
    kazak: `<path fill="${c}" d="M35 18 17 28 7 88l13 4 10-44v54h40V48l10 44 13-4-10-60-18-10Q50 26 35 18Z"/><path fill="${d}" d="M57 23q5-2 8-5l18 10 10 60-13 4-10-44v54H57Z"/><path fill="none" stroke="${l}" stroke-width="3" d="M35 18Q50 29 65 18M30 99h40M8 86l12 4M92 86l-12 4"/>`,
    ceket: `<path fill="${c}" d="M36 14 17 25 6 92l14 3 9-44v60h42V51l9 44 14-3-11-67-19-11L50 46Z"/><path fill="${d}" d="M50 46 64 14l19 11 11 67-14 3-9-44v60H50Z"/><path fill="none" stroke="${l}" stroke-width="2" d="M36 14l-3 22 17 22 17-22-3-22M50 58v53"/><circle cx="54" cy="70" r="2" fill="${l}"/>`,
    pantolon: `<path fill="${c}" d="M30 8h40l8 104H57L50 44l-7 68H22Z"/><path fill="${d}" d="M54 8h16l8 104H57L50 44Z"/><path stroke="${l}" stroke-width="2" d="M29.500 17h41"/>`,
    etek: `<path fill="${c}" d="M35 10h30l18 86Q50 108 17 96Z"/><path fill="${d}" d="M52 10h13l18 86q-13 5-26 6Z"/><path fill="none" stroke="${l}" stroke-width="1.800" d="M34 18h32M42 20l-7 78M58 20l6 79"/>`,
    spor: `<path fill="${c}" d="M10 44q8 6 20-4l12-14 14 12q12 10 28 12 8 2 8 14H10Z"/><path fill="#fff" stroke="${d}" d="M8 63h86v7q0 4-6 4H14q-6 0-6-6Z"/><path stroke="${l}" stroke-width="2.200" stroke-linecap="round" d="m38 38 8 7M46 34l8 8"/>`,
    topuklu: `<path fill="${c}" d="M16 22q8 2 13 14 10 20 30 24 26 2 30 14H58Q34 70 24 48l-2 26h-5Z"/><path fill="${d}" d="M59 60q26 2 30 14H58Z"/>`,
    bot: `<path fill="${c}" d="M26 8h30v34q4 10 24 13 10 2 10 13H26Z"/><path fill="${d}" d="M44 8h12v34q4 10 24 13 10 2 10 13H44Z"/><path fill="#2a1f1a" d="M24 67h68v8H60l-3-3H44v3H24Z"/>`,
    kolye: `<path fill="none" stroke="${c}" stroke-width="3" d="M20 12q0 52 30 62 30-10 30-62"/><circle cx="50" cy="80" r="8" fill="${c}"/><circle cx="47.500" cy="77.500" r="2.400" fill="#fff" opacity=".7"/>`,
    kupe: `<g fill="none" stroke="${c}" stroke-width="5"><circle cx="30" cy="52" r="17"/><circle cx="70" cy="52" r="17"/></g><g fill="${c}"><circle cx="30" cy="31" r="4"/><circle cx="70" cy="31" r="4"/></g>`,
    fular: `<path fill="none" stroke="${c}" stroke-width="17" d="M50 50C10 44 22 14 50 14S90 44 50 50Z"/><path fill="${c}" d="M40 44 26 104l10-4 4 6 8-5L56 50ZM58 46l18 54-9-2-4 7-8-3-8-52Z"/><path fill="${d}" d="M58 46l18 54-9-2-4 7-8-3-8-52Z"/><rect x="38" y="40" width="24" height="17" rx="8" fill="${c}"/><rect x="38" y="40" width="24" height="17" rx="8" fill="${d}"/>`,
    saat: `<path fill="${c}" d="M38 6h24l3 28H35ZM35 78h30l-3 28H38Z"/><circle cx="50" cy="56" r="26" fill="#ffc71f"/><circle cx="50" cy="56" r="20" fill="#fff"/><path fill="none" stroke="#22384a" stroke-width="3" stroke-linecap="round" d="M50 44v12l8 5"/>`,
    canta: `<path fill="none" stroke="${c}" stroke-width="5" d="M32 46q0-32 18-32t18 32"/><path fill="${c}" d="M16 42h68l6 54q0 6-6 6H16q-6 0-6-6Z"/><path fill="${d}" d="M60 42h24l6 54q0 6-6 6H60Z"/><circle cx="50" cy="62" r="4" fill="#ffc71f"/>`,
    yok: `<path fill="none" stroke="currentColor" opacity=".45" stroke-width="4" stroke-linecap="round" d="M50 34q0-10 8-10t8 7q0 6-8 9-8 3-8 10L16 74q-4 6 4 6h60q8 0 4-6L50 50"/>`
  };
  return `<svg viewBox="0 0 100 118" aria-hidden="true">${G[k] || G.yok}</svg>`;
}
