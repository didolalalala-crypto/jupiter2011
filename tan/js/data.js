'use strict';
// Everything the coaches teach, in one place. Times are seconds.

const NEEDS = { enerji: _t('Energy'), sakinlik: _t('Calm'), ozguven: _t('Confidence'), duzen: _t('Order'), sevgi: _t('Self-kindness'), odak: _t('Focus') };
// believable before beautiful: grand claims can backfire on a low day, so these stay close to what is true. The last of each speaks to the person by name.
const AFFIRM = {
  enerji: [_t('I got up. That was the hard part, and I did it.'), _t('I don\'t need to feel ready. I only need to begin.'), _t('One small thing done now will carry the next one.'), _t('My energy goes where I put it, and today I choose.'), _t('I have started well on worse mornings than this.'), _t('You\'ve got more in you than this hour shows{ad}.')],
  sakinlik: [_t('I can be busy without being in a hurry.'), _t('This breath is the only one I have to take right now.'), _t('Not everything on my mind is mine to solve today.'), _t('I can put it down for an hour. It will still be there.'), _t('Slow is a speed too, and it gets me there.'), _t('You\'ve been through storms before{ad}. This is weather.')],
  ozguven: [_t('I\'ve figured out everything so far, one way or another.'), _t('I can be nervous and good at this at the same time.'), _t('My voice belongs in the room.'), _t('I don\'t have to be the best here. I have to be here.'), _t('If I get it wrong, I\'ll get it right next.'), _t('You\'ve earned your place{ad}. Walk in like it.')],
  duzen: [_t('First the one thing that matters. Then the rest.'), _t('I keep small promises, and they add up.'), _t('Done today beats perfect someday.'), _t('I decide once, and then I stop deciding.'), _t('A clear table, a clear head. I start with the table.'), _t('You know what comes first{ad}. Go there.')],
  sevgi: [_t('I\'m allowed to like the person in this mirror.'), _t('I\'d be kind to a friend on a day like this. I can be that friend.'), _t('This body got me here. It deserves thanks, not orders.'), _t('Rest is not a reward. It\'s part of the work.'), _t('I can be a work in progress and still be proud.'), _t('You\'re doing better than you give yourself credit for{ad}.')],
  odak: [_t('One thing. Then the next thing.'), _t('My attention is mine to spend.'), _t('The phone can wait. It\'s very good at waiting.'), _t('If I wander off, I can walk back.'), _t('I finish one sentence before I open another.'), _t('You only need the next ten minutes{ad}.')]
};
const DUA = [
  [_t('My Lord, make it easy and do not make it hard.'), _t('My Lord, let it end in good.')],
  [_t('God, make this day a good one for me and the people I love.')], [_t('God, give me patience, health and kind words today.')],
  [_t('God, clear my path, bless my work and widen my heart.')], [_t('God, help me hurt no one today, and forgive when I am hurt.')], [_t('Thank you for every blessing I have been given.')]
];
const THANKS = [_t('I am thankful that I woke up today.'), _t('I thank my body for carrying me.'), _t('I am thankful for the people beside me.'), _t('I make room for the good things coming my way today.'), _t('I know the worth of what I have.')];
const THANK_CHIPS = [_t('My health'), _t('My family'), _t('A warm home'), _t('This quiet'), _t('A friend'), _t('A laugh from yesterday'), _t('A new day')];
const CHEER = [_t('Do it badly for two minutes. Nobody has to see it, and it usually gets better.'), _t('You don\'t need a better plan. You need the first line.'), _t('Pick the task you\'ve been walking around. Give it ten minutes, then you\'re free.'), _t('You\'re not behind. You\'re in the middle, and the middle always looks messy.'), _t('Say no to one thing this afternoon. Notice how light that feels.'), _t('Tired isn\'t weak. It\'s information. What do you need: water, food, or air?'), _t('Someone thinks well of you right now and hasn\'t said so. Be the one who says it to them.'), _t('The you of last year would be impressed. Take a second to enjoy that.'), _t('What would this look like if it were easy? Do that version.'), _t('Close one tab. Any tab. There, that\'s momentum.'), _t('Good enough, on time, beats perfect, next week.'), _t('The next hour doesn\'t know about the last one. Start clean.'), _t('Unclench your jaw, drop your shoulders. You can be serious without being tense.'), _t('Ask for help with one thing today. It isn\'t a debt, it\'s a bridge.'), _t('Courage is mostly just going first. Go first at something small.'), _t('Nobody remembers the inbox you emptied. Do the thing you\'ll remember.')];
const HIDDEN = { sakin: [_t('I am safe.'), _t('I can slow down.'), _t('My body is letting go.'), _t('All is well.'), _t('I am enough.'), _t('My breath is deep.'), _t('I am light today.'), _t('I am at peace.')], enerji: [_t('I am strong.'), _t('Today is my day.'), _t('I start and I finish.'), _t('My energy is rising.'), _t('I trust myself.'), _t('I am ready.'), _t('I am brave.'), _t('I can do it.')] };

// movement: [figure move, name, seconds, cue]
const LYMPH = [
  ['kopru', _t('Collarbone pump'), 35, _t('Cross your hands and rest them just below your collarbones. Press lightly, release, repeat.')],
  ['kol', _t('Arm pump'), 40, _t('Reach your arms up, then bend your elbows and pull down. Let your armpits open and close.')],
  ['omuz', _t('Shoulder circles'), 30, _t('Roll your shoulders up, back and down. Keep your neck long.')],
  ['capraz', _t('Elbow to knee'), 45, _t('Opposite elbow, opposite knee. Draw your belly in gently.')],
  ['parmak', _t('Tiptoes'), 35, _t('Rise slowly onto your toes, pause, come down. Let your calves work like a pump.')],
  ['salla', _t('Arm swings'), 35, _t('Arms loose like ropes. Your body turns and the arms follow.')],
  ['sicra', _t('Light bounce'), 35, _t('Heels barely leave the floor. Not a jump, just a shake.')],
  ['yana', _t('Side stretch'), 40, _t('Reach one hand over your head and open the whole side of your body.')],
  ['karin', _t('Belly breath'), 30, _t('Hands on your belly. Breathe in through your nose and let it rise. Breathe out slowly.')]
];
const DESK = [
  ['boyun', _t('Neck stretch'), 60, _t('Bring your ear toward your shoulder. Let your hand be a weight; don\'t pull.')],
  ['kurek', _t('Shoulder blade squeeze'), 60, _t('Open your arms like a cactus and bring your shoulder blades together.')],
  ['donus', _t('Seated twist'), 60, _t('Keep your hips still, turn your body and look behind you. Go deeper as you breathe out.')],
  ['bilek', _t('Wrist circles'), 60, _t('Let go of the keyboard. Circle your wrists slowly, and change direction halfway.')],
  ['kalk', _t('Sit to stand'), 60, _t('Lower to the edge of your chair, touch, stand up. Weight in your heels.')],
  ['uzan', _t('Reach for the ceiling'), 60, _t('Rise onto your toes, reach for the ceiling, then let everything go.')],
  ['parmak', _t('Calf pump'), 60, _t('Hold the desk if you like. Rise, pause, lower slowly.')],
  ['omuz', _t('Shoulder circles'), 60, _t('Big circles backwards. Make space between your ears and shoulders.')]
];
const EYES = ['goz', _t('Eye break'), 60, _t('Look at least six meters (20 feet) away. Then right, then left, then close your eyes.')];

// breathing: phases are [what, seconds, size of the sun 0..1]
const BREATH = {
  kutu: { name: _t('Box breathing'), why: _t('For when you feel scattered. Four equal sides, one focus.'), ph: [[_t('Breathe in'), 4, 1], [_t('Hold##breath'), 4, 1], [_t('Breathe out'), 4, 0], [_t('Hold##breath'), 4, 0]] },
  uzun: { name: _t('Long exhale'), why: _t('For when you are tense. A long breath out slows your heartbeat.'), ph: [[_t('Breathe in'), 4, 1], [_t('Breathe out'), 6, 0]] },
  ic: { name: _t('Double sigh'), why: _t('For quick relief: two short breaths in, one long breath out.'), ph: [[_t('Breathe in'), 2, .72], [_t('A bit more'), 1, 1], [_t('Long out'), 6, 0]] },
  esit: { name: _t('Even breath'), why: _t('To gather yourself. In and out for the same length.'), ph: [[_t('Breathe in'), 5, 1], [_t('Breathe out'), 5, 0]] },
  dys: { name: '4-7-8', why: _t('For the evening. If you feel dizzy, shorten the hold.'), ph: [[_t('Breathe in'), 4, 1], [_t('Hold##breath'), 7, 1], [_t('Breathe out'), 8, 0]] }
};

// face paths: point names come from the face map. s: strokes drawn on one side and mirrored; dots: places to press
const GUASHA = [
  { t: _t('Neck'), s: [['kulak', 'boyunY', 'kopru']], d: _t('From under your ear down to the collarbone. Opening this path comes first.') },
  { t: _t('Jawline'), s: [['cene', 'ceneY', 'cenek', 'kulak']], d: _t('From the middle of your chin to your ear. End with a tiny wiggle.') },
  { t: _t('Corner of the mouth'), s: [['agiz', 'yanakA', 'kulak']], d: _t('From the corner of your lips toward the ear, slightly upward.') },
  { t: _t('Cheekbone'), s: [['burun', 'elma', 'sakak']], d: _t('From the side of your nose, under the cheekbone, out to the temple.') },
  { t: _t('Under the eye'), s: [['gozIc', 'gozAlt', 'sakak']], d: _t('Light as a feather. From the inner corner to the temple.') },
  { t: _t('Brow'), s: [['kasIc', 'kas', 'sakak']], d: _t('Along the top of your brow to the temple. Let your forehead soften.') },
  { t: _t('Forehead'), s: [['alinA', 'alin'], ['kas', 'alinY']], d: _t('From between your brows up to the hairline.') },
  { t: _t('Neck, to finish'), s: [['kulak', 'boyunY', 'kopru']], d: _t('Sweep everything down. Last three passes.') }
];
const YOGA = [
  { t: _t('Cheek lift'), x: [{ open: .75, w: 7, smile: 0 }, { open: .4, w: 14, smile: 1.7, brow: .4 }], d: _t('Make an O with your mouth, then smile with only your cheeks. Hold, release.') },
  { t: _t('Look far away'), x: [{ wide: 0, smile: .4 }, { wide: 1.3, brow: 1.4, smile: .3 }], d: _t('Open your eyes wide without wrinkling your forehead. Five seconds, then relax.') },
  { t: _t('Kiss the ceiling'), x: [{ up: .4, open: 0, w: 11, smile: .3 }, { up: 1.5, open: .16, w: 4.500, smile: -.3 }], d: _t('Tilt your head back and push your lips toward the ceiling. Let your neck grow long.') },
  { t: _t('Balloon'), x: [{ open: 0, w: 8, smile: 0, roll: -7 }, { open: 0, w: 8, smile: 0, roll: 7 }], d: _t('Fill your cheeks with air and move it from side to side.') },
  { t: _t('Lion'), x: [{ close: 1, open: 0, w: 7, smile: 0 }, { open: 1.1, w: 13, wide: 1.4, smile: .3 }], d: _t('Scrunch up your face, then open your mouth and eyes as wide as you can. Breathe out loud.') },
  { t: _t('Let go'), x: [{ close: 1, smile: .5 }, { close: 1, smile: .9 }], d: _t('Close your eyes. Let your jaw get heavy and your tongue settle.') }
];
const CARE = [
  { t: _t('Cleanse your face'), s: [['burun', 'elma'], ['cene', 'ceneY'], ['alinA', 'kas']], d: _t('Lukewarm water, small circles, fingertips. Thirty seconds is enough.') },
  { t: _t('Serum or toner'), dots: ['alin', 'elma', 'cene', 'burun'], d: _t('If you use one, now is the time. Don\'t rub, press it in with your palms.') },
  { t: _t('Cream'), s: [['burun', 'elma', 'sakak'], ['cene', 'ceneY', 'cenek'], ['alinA', 'alin']], d: _t('Dot it on five spots, then spread from the center outward and up.') },
  { t: _t('Sunscreen'), dots: ['alin', 'elma', 'burun', 'cene', 'boyunY'], d: _t('The last step. Two finger lengths, ears and neck included.') }
];
const BODYCARE = [['kremKol', _t('Arms'), _t('From wrist to shoulder in long strokes. Elbows too.')], ['kremBacak', _t('Legs'), _t('From ankle to knee, then upward from the knee.')], ['kremKarin', _t('Belly'), _t('With your palm, wide circles, clockwise.')]];

const SHOWER = {
  kisa: [[_t('Get wet'), .2, _t('Step under warm water and drop your shoulders.')], [_t('Wash'), .5, _t('Quick and in order: hair, arms, body, legs.')], [_t('Rinse'), .3, _t('Let the water run down your neck. Finish with ten cool seconds if you like.')]],
  uzun: [[_t('Get wet'), .1, _t('Just water. Let your shoulders drop and your breath grow long.')], [_t('Hair'), .2, _t('Shampoo at the roots, massaging with your fingertips.')], [_t('Condition'), .15, _t('Put conditioner on the ends and leave it in.')], [_t('Body'), .25, _t('From your feet up, toward the heart.')], [_t('Enjoy'), .2, _t('Do nothing. Listen to the music.')], [_t('Cool finish'), .1, _t('Turn the water cooler if you like. If you have a heart condition, keep it warm.')]]
};

// the morning: seconds for short, normal and long
const STEPS = {
  ayna: { t: _t('Mirror'), d: [50, 80, 130], ic: 'mirror' }, dis: { t: _t('Teeth and tongue'), d: [140, 140, 150], ic: 'brush' }, su: { t: _t('First glass'), d: [25, 25, 25], ic: 'drop' }, takviye: { t: _t('Supplements##step'), d: [20, 20, 20], ic: 'pill' },
  lenf: { t: _t('Wake-up moves'), d: [150, 220, 300], ic: 'walk' }, sukur: { t: _t('Gratitude'), d: [40, 60, 100], ic: 'heart' }, dus: { t: _t('Shower'), d: [180, 300, 720], ic: 'shower' }, krem: { t: _t('Cream'), d: [60, 150, 210], ic: 'sun' },
  yuz: { t: _t('Face massage'), d: [120, 120, 240], ic: 'face' }, giyin: { t: _t('Getting dressed'), d: [180, 300, 420], ic: 'hanger' }, canta: { t: _t('Bag and water'), d: [45, 60, 60], ic: 'bag' }, araba: { t: _t('The way to work'), d: [420, 600, 900], ic: 'road', road: true }, is: { t: _t('Arrival water'), d: [20, 20, 20], ic: 'drop', road: true }
};
const MODES = { kisa: { t: _t('Short'), i: 0, s: _t('Quick shower, small but complete.') }, normal: { t: _t('Normal'), i: 1, s: _t('Enough time for every step.') }, uzun: { t: _t('Long'), i: 2, s: _t('A long shower and full care.') } };

// clothes: slot, drawing, colour, name, weather (s sıcak, l ılık, k soğuk)
const CLOTHES = {
  ust: [['gomlek', '#f7f8f5', _t('White shirt'), 'sl'], ['tisort', '#ff6b47', _t('Coral T-shirt'), 's'], ['kazak', '#2f9a94', _t('Teal sweater'), 'k'], ['gomlek', '#7db8e8', _t('Blue shirt'), 'sl'], ['kazak', '#e8b35a', _t('Mustard sweater'), 'lk'], ['tisort', '#1d2f3b', _t('Navy T-shirt'), 'sl']],
  dis: [['yok', '#888', _t('Nothing on top'), 's'], ['ceket', '#22384a', _t('Navy blazer'), 'lk'], ['ceket', '#d8a25e', _t('Camel coat'), 'k'], ['ceket', '#e0457b', _t('Pink blazer'), 'l']],
  alt: [['pantolon', '#3f6ea5', _t('Jeans'), 'lk'], ['pantolon', '#22303a', _t('Black trousers'), 'slk'], ['etek', '#c9583c', _t('Terracotta midi skirt'), 'sl'], ['pantolon', '#e6ddcb', _t('Cream trousers'), 'sl'], ['etek', '#2a4a45', _t('Dark green skirt'), 'lk']],
  ayak: [['spor', '#ffffff', _t('White sneakers'), 'sl'], ['topuklu', '#1d1a20', _t('Black heels'), 'sl'], ['bot', '#8a5436', _t('Tan boots'), 'lk'], ['spor', '#ffcf3f', _t('Yellow sneakers'), 'sl']],
  aks: [['kolye', '#ffc71f', _t('Fine necklace'), 'slk'], ['kupe', '#ffc71f', _t('Hoop earrings'), 'slk'], ['fular', '#ff6b47', _t('Coral scarf'), 'lk'], ['saat', '#22384a', _t('Wristwatch'), 'slk'], ['canta', '#8a5436', _t('Tan bag'), 'slk']]
};
const SLOTS = { ust: _t('Top'), dis: _t('Layer'), alt: _t('Bottom'), ayak: _t('Shoes'), aks: _t('Accessory') };
const KINDS = { ust: { gomlek: _t('Shirt'), tisort: _t('T-shirt'), kazak: _t('Sweater') }, dis: { ceket: _t('Jacket') }, alt: { pantolon: _t('Trousers'), etek: _t('Skirt') }, ayak: { spor: _t('Sneakers'), topuklu: _t('Heels'), bot: _t('Boots') }, aks: { kolye: _t('Necklace'), kupe: _t('Earrings'), fular: _t('Scarf'), saat: _t('Watch'), canta: _t('Bag') } };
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
