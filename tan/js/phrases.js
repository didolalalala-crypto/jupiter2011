'use strict';
// daily language lesson: 7 themes of 7 short sentences. Order: Turkish, English, Spanish, Italian, French, German.
// The lesson goes from the app's language (BASE) to the one being learned.
const LANGS = { en: [_t('English'), 'en-GB', 1], es: [_t('Spanish'), 'es-ES', 2], it: [_t('Italian'), 'it-IT', 3], fr: [_t('French'), 'fr-FR', 4], de: [_t('German'), 'de-DE', 5], tr: [_t('Turkish'), 'tr-TR', 0] }, BASE = UI === 'tr' ? 0 : 1;
const learnable = () => Object.entries(LANGS).filter(([k]) => k !== UI).map(([k, v]) => [k, v[0]]);
const PHRASES = [
  [_t('Greetings'), [
    ['Günaydın, nasılsın?', 'Good morning, how are you?', 'Buenos días, ¿cómo estás?', 'Buongiorno, come stai?', 'Bonjour, comment vas-tu ?', 'Guten Morgen, wie geht es dir?'],
    ['İyiyim, teşekkürler.', 'I\'m fine, thank you.', 'Estoy bien, gracias.', 'Sto bene, grazie.', 'Je vais bien, merci.', 'Mir geht es gut, danke.'],
    ['Tanıştığıma memnun oldum.', 'Nice to meet you.', 'Mucho gusto.', 'Piacere di conoscerti.', 'Ravi de te rencontrer.', 'Freut mich, dich kennenzulernen.'],
    ['Nerelisin?', 'Where are you from?', '¿De dónde eres?', 'Di dove sei?', 'Tu viens d\'où ?', 'Woher kommst du?'],
    ['Burada tatildeyim.', 'I\'m here on vacation.', 'Estoy aquí de vacaciones.', 'Sono qui in vacanza.', 'Je suis ici en vacances.', 'Ich bin hier im Urlaub.'],
    ['Yarın görüşürüz.', 'See you tomorrow.', 'Hasta mañana.', 'A domani.', 'À demain.', 'Bis morgen.'],
    ['Güzel bir gün geçir.', 'Have a nice day.', 'Que tengas un buen día.', 'Buona giornata.', 'Bonne journée.', 'Einen schönen Tag noch.']]],
  [_t('Coffee'), [
    ['Bir kahve lütfen.', 'A coffee, please.', 'Un café, por favor.', 'Un caffè, per favore.', 'Un café, s\'il vous plaît.', 'Einen Kaffee, bitte.'],
    ['Şekersiz olsun.', 'Without sugar, please.', 'Sin azúcar, por favor.', 'Senza zucchero, per favore.', 'Sans sucre, s\'il vous plaît.', 'Ohne Zucker, bitte.'],
    ['Bir bardak su alabilir miyim?', 'Can I have a glass of water?', '¿Me da un vaso de agua?', 'Posso avere un bicchiere d\'acqua?', 'Je peux avoir un verre d\'eau ?', 'Kann ich ein Glas Wasser haben?'],
    ['Ne kadar?', 'How much is it?', '¿Cuánto cuesta?', 'Quanto costa?', 'C\'est combien ?', 'Wie viel kostet das?'],
    ['Kartla ödeyebilir miyim?', 'Can I pay by card?', '¿Puedo pagar con tarjeta?', 'Posso pagare con la carta?', 'Je peux payer par carte ?', 'Kann ich mit Karte zahlen?'],
    ['Çok lezzetli.', 'It\'s delicious.', 'Está delicioso.', 'È delizioso.', 'C\'est délicieux.', 'Es schmeckt sehr gut.'],
    ['Hesap lütfen.', 'The bill, please.', 'La cuenta, por favor.', 'Il conto, per favore.', 'L\'addition, s\'il vous plaît.', 'Die Rechnung, bitte.']]],
  [_t('Getting around'), [
    ['İstasyon nerede?', 'Where is the station?', '¿Dónde está la estación?', 'Dov\'è la stazione?', 'Où est la gare ?', 'Wo ist der Bahnhof?'],
    ['Sağa dön.', 'Turn right.', 'Gira a la derecha.', 'Gira a destra.', 'Tourne à droite.', 'Bieg rechts ab.'],
    ['Düz devam et.', 'Go straight ahead.', 'Sigue todo recto.', 'Vai sempre dritto.', 'Va tout droit.', 'Geh geradeaus.'],
    ['Geç kalıyorum.', 'I\'m running late.', 'Voy a llegar tarde.', 'Sono in ritardo.', 'Je suis en retard.', 'Ich bin spät dran.'],
    ['Yoldayım.', 'I\'m on my way.', 'Estoy en camino.', 'Sto arrivando.', 'Je suis en route.', 'Ich bin unterwegs.'],
    ['Bugün trafik var.', 'There is traffic today.', 'Hoy hay tráfico.', 'Oggi c\'è traffico.', 'Il y a des bouchons aujourd\'hui.', 'Heute ist viel Verkehr.'],
    ['Yardım eder misin?', 'Can you help me?', '¿Me puedes ayudar?', 'Mi puoi aiutare?', 'Tu peux m\'aider ?', 'Kannst du mir helfen?']]],
  [_t('At work'), [
    ['Bugün bir toplantım var.', 'I have a meeting today.', 'Hoy tengo una reunión.', 'Oggi ho una riunione.', 'J\'ai une réunion aujourd\'hui.', 'Ich habe heute eine Besprechung.'],
    ['Bir sorum var.', 'I have a question.', 'Tengo una pregunta.', 'Ho una domanda.', 'J\'ai une question.', 'Ich habe eine Frage.'],
    ['Tekrar eder misin?', 'Can you repeat that?', '¿Puedes repetirlo?', 'Puoi ripetere?', 'Tu peux répéter ?', 'Kannst du das wiederholen?'],
    ['Sana e-posta atarım.', 'I\'ll send you an email.', 'Te envío un correo.', 'Ti mando una mail.', 'Je t\'envoie un e-mail.', 'Ich schicke dir eine E-Mail.'],
    ['Bence iyi bir fikir.', 'I think it\'s a good idea.', 'Creo que es una buena idea.', 'Penso che sia una buona idea.', 'Je pense que c\'est une bonne idée.', 'Ich finde, das ist eine gute Idee.'],
    ['Neredeyse bitti.', 'It\'s almost done.', 'Ya casi está.', 'È quasi finito.', 'C\'est presque fini.', 'Es ist fast fertig.'],
    ['Biraz mola verelim.', 'Let\'s take a break.', 'Hagamos una pausa.', 'Facciamo una pausa.', 'Faisons une pause.', 'Machen wir eine Pause.']]],
  [_t('Feelings'), [
    ['Bugün mutluyum.', 'I\'m happy today.', 'Hoy estoy feliz.', 'Oggi sono felice.', 'Je suis content aujourd\'hui.', 'Ich bin heute glücklich.'],
    ['Biraz yorgunum.', 'I\'m a little tired.', 'Estoy un poco cansado.', 'Sono un po\' stanco.', 'Je suis un peu fatigué.', 'Ich bin ein bisschen müde.'],
    ['Merak etme.', 'Don\'t worry.', 'No te preocupes.', 'Non ti preoccupare.', 'Ne t\'inquiète pas.', 'Mach dir keine Sorgen.'],
    ['Seninle gurur duyuyorum.', 'I\'m proud of you.', 'Estoy orgulloso de ti.', 'Sono fiero di te.', 'Je suis fier de toi.', 'Ich bin stolz auf dich.'],
    ['Haklısın.', 'You\'re right.', 'Tienes razón.', 'Hai ragione.', 'Tu as raison.', 'Du hast recht.'],
    ['Özür dilerim.', 'I\'m sorry.', 'Lo siento.', 'Mi dispiace.', 'Je suis désolé.', 'Es tut mir leid.'],
    ['Her şey yoluna girecek.', 'Everything will be fine.', 'Todo irá bien.', 'Andrà tutto bene.', 'Tout ira bien.', 'Alles wird gut.']]],
  [_t('Making plans'), [
    ['Bu akşam ne yapıyorsun?', 'What are you doing tonight?', '¿Qué haces esta noche?', 'Che fai stasera?', 'Tu fais quoi ce soir ?', 'Was machst du heute Abend?'],
    ['Birlikte yemek yiyelim mi?', 'Shall we eat together?', '¿Comemos juntos?', 'Mangiamo insieme?', 'On mange ensemble ?', 'Wollen wir zusammen essen?'],
    ['Saat yedide buluşalım.', 'Let\'s meet at seven.', 'Quedamos a las siete.', 'Vediamoci alle sette.', 'On se retrouve à sept heures.', 'Treffen wir uns um sieben.'],
    ['Bu hafta sonu boşum.', 'I\'m free this weekend.', 'Estoy libre este fin de semana.', 'Sono libero questo fine settimana.', 'Je suis libre ce week-end.', 'Ich habe am Wochenende Zeit.'],
    ['Yürüyüşe çıkalım.', 'Let\'s go for a walk.', 'Vamos a dar un paseo.', 'Andiamo a fare una passeggiata.', 'Allons nous promener.', 'Gehen wir spazieren.'],
    ['Belki yarın.', 'Maybe tomorrow.', 'Quizás mañana.', 'Forse domani.', 'Peut-être demain.', 'Vielleicht morgen.'],
    ['Sabırsızlanıyorum.', 'I can\'t wait.', 'Tengo muchas ganas.', 'Non vedo l\'ora.', 'J\'ai hâte.', 'Ich freue mich darauf.']]],
  [_t('Morning'), [
    ['Erken kalktım.', 'I got up early.', 'Me levanté temprano.', 'Mi sono alzato presto.', 'Je me suis levé tôt.', 'Ich bin früh aufgestanden.'],
    ['Güneş doğuyor.', 'The sun is rising.', 'Está saliendo el sol.', 'Il sole sta sorgendo.', 'Le soleil se lève.', 'Die Sonne geht auf.'],
    ['Su içmem lazım.', 'I need to drink water.', 'Necesito beber agua.', 'Devo bere acqua.', 'Je dois boire de l\'eau.', 'Ich muss Wasser trinken.'],
    ['Her gün biraz öğreniyorum.', 'I learn a little every day.', 'Aprendo un poco cada día.', 'Imparo un po\' ogni giorno.', 'J\'apprends un peu chaque jour.', 'Ich lerne jeden Tag ein bisschen.'],
    ['Hava çok güzel.', 'The weather is lovely.', 'Hace muy buen tiempo.', 'Il tempo è bellissimo.', 'Il fait très beau.', 'Das Wetter ist sehr schön.'],
    ['Hazırım.', 'I\'m ready.', 'Ya estoy.', 'Sono pronto.', 'Je suis prêt.', 'Ich bin bereit.'],
    ['Hadi başlayalım.', 'Let\'s get started.', 'Vamos a empezar.', 'Cominciamo.', 'On commence.', 'Fangen wir an.']]]
];
