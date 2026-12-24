'use strict';
// Training with the coach: three sessions each (PROGRAM in data.js), on more days the more someone already moves, in rounds that fit their level.
const TRAIN_DAYS = [[2, 5], [1, 3, 5], [1, 2, 4, 5], [1, 2, 3, 5, 6]], LEVELS = [[25, 20, 2], [30, 18, 2], [35, 15, 3], [40, 12, 3]];
const trainDays = () => TRAIN_DAYS[P().act] || TRAIN_DAYS[1];
// which of the three sessions belongs to a date; null on a rest day
function sessionOf(date = new Date()) { const D = trainDays(), i = D.indexOf(date.getDay()); return i < 0 ? null : (Math.floor((dayNo(date) + 3) / 7) * D.length + i) % 3; }
function nextSession() { for (let i = 1; i < 8; i++) { const d = addDays(new Date(), i), n = sessionOf(d); if (n !== null) return [n, d]; } return [0, new Date()]; }
// warm-up, the rounds with a breather after every move, and one long stretch at the end
function workout(n, c = S.coach) {
  const [work, rest, rounds] = LEVELS[P().act] || LEVELS[1], M = PROGRAM[c].days[n][1], L = [{ k: PROGRAM[c].warm.find(k => !M.includes(k)) || 'omuz', secs: 40, warm: 1 }];
  for (let r = 0; r < rounds; r++) M.forEach((k, i) => { L.push({ rest: 1, secs: r || i ? rest : 10, next: k, last: r === rounds - 1 && !i && rounds > 1 }, { k, secs: work, round: r }); }); L.push({ k: 'yana', secs: 40, cool: 1 }); return L;
}
const workoutMin = (n, c) => Math.round(workout(n, c).reduce((a, x) => a + x.secs, 0) / 60);
const trainedThisWeek = () => { const d = new Date(), lead = (d.getDay() + 6) % 7; let n = 0; for (let i = 0; i <= lead; i++) if ((S.days[dayKey(addDays(d, -i))] || {}).train) n++; return n; };
const trainTime = date => P().train || (isWorkday(date) ? hhmm(Math.min(1260, mins(P().end) + 30)) : '10:30');
RUN.antrenman = p => {
  const n = p.opt.arg, L = workout(n, p.coach), f = new Figure(p.coach), bar3 = h('div', { class: 'sets', 'aria-hidden': 'true' }, L.filter(x => !x.rest).map(() => h('i'))), rounds = LEVELS[P().act][2]; let done = 0, cheered = -1; p.stage.append(f.svg); p.av.style.display = 'none'; p.body.append(bar3); Music.start('enerji');
  const step = () => [...bar3.children].forEach((x, i) => x.className = i < done ? 'on' : i === done ? 'now' : '');
  p.seq(L.map((x, i) => x.rest ? { secs: x.secs, title: _t('Rest'), enter() { step(); f.setMove(MOVES[x.next]); p.cue.textContent = _t('Next: {0}.', WORK[x.next][0]); p.speak((x.last ? _t('Last round.') + ' ' : '') + _t('Next: {0}.', WORK[x.next][0]), { cap: WORK[x.next][1] }); }, leave() { } }
    : { secs: x.secs, title: WORK[x.k][0], cue: x.round ? '' : WORK[x.k][1], enter() { done = L.slice(0, i).filter(y => !y.rest).length; step(); f.setMove(MOVES[x.k]); p.cue.textContent = x.warm ? _t('Warm-up') : x.cool ? _t('Cool-down') : _t('Round {0} of {1}', x.round + 1, rounds); if (x.round) p.cap.textContent = WORK[x.k][1]; },
      tick(k) { if (x.round && k > .5 && cheered !== i) { cheered = i; if (!Voice.speaking && i % 2) p.speak(Bond.line(p.coach, 'praise'), { cap: WORK[x.k][1] }); } } }), { fit: false, each: true });
  p.onpause = v => { f.paused = v; Music.duck(v); }; return { tick(dt, talk) { f.tick(dt, talk); }, end() { Music.stop(); } };
};
function startWorkout(n, key) {
  Snd.wake(); new Player([{ id: 'antrenman', secs: workoutMin(n) * 60 }], { brk: true, arg: n, onclose: ok => { Bond.learn(ok ? { push: .05, warm: .02 } : { push: -.015 }); if (!ok) return; const d = today(); d.train = n + 1; if (key) d.log[key] = 1; Store.save(); Snd.fx('done'); buzz([30, 50, 60]); const line = Bond.line(S.coach, 'praise'); toast(line + ' ' + _t('{0} is in. {1} of {2} this week.', PROGRAM[S.coach].days[n][0], trainedThisWeek(), trainDays().length), 5200); setTimeout(() => Voice.speak(line), 500); } });
}
// a look before the start: every move of the session, shown by the coach
function workoutSheet(n, key) {
  const c = S.coach, D = PROGRAM[c].days[n], [work, , rounds] = LEVELS[P().act], f = new Figure(c), nm = h('b'), how = h('small'), rows = h('div', { class: 'wmoves' }, D[1].map((k, i) => h('button', { type: 'button', onclick: () => { hold = 9000; show(i); } }, h('span', {}, WORK[k][0]), h('small', {}, _t('{0} × {1} sec', rounds, work))))); let at = -1, t = 0, hold = 3600, l = performance.now(), close;
  const show = i => { at = i; t = 0; f.setMove(MOVES[D[1][i]]); nm.textContent = WORK[D[1][i]][0]; how.textContent = WORK[D[1][i]][1]; [...rows.children].forEach((b, j) => b.setAttribute('aria-pressed', j === i)); }; show(0);
  close = sheet(D[0], h('div', {}, h('div', { class: 'wstage', style: { '--mat': LOOKS[c].mat } }, f.svg), h('p', { class: 'whow', 'aria-live': 'off' }, nm, how), rows, h('button', { type: 'button', class: 'go', onclick: () => { close(); startWorkout(n, key); } }, h('i'), h('span', {}, _t('Start, {0} min', workoutMin(n)))), h('p', { class: 'hint' }, _t('Skip anything that hurts. Easier versions are in the words above.'))));
  const loop = q => { if (!f.svg.isConnected) return; const dt = Math.min(60, q - l); l = q; t += dt; if (t > hold) { hold = 3600; show((at + 1) % D[1].length); } f.tick(dt, false); requestAnimationFrame(loop); }; requestAnimationFrame(loop);
}
// the coach's program on their own page: why, the week, and today's session
function programCard() {
  const c = S.coach, R = PROGRAM[c], now = new Date(), lead = (now.getDay() + 6) % 7, today_ = sessionOf(), did = (S.days[dayKey()] || {}).train, [nx, nd] = nextSession(), n = today_ ?? nx, f = new Figure(c); f.setMove(MOVES[R.days[n][1][0]]); let l = performance.now(); const loop = q => { if (!f.svg.isConnected) return; f.tick(Math.min(60, q - l), false); l = q; requestAnimationFrame(loop); }; requestAnimationFrame(loop);
  const week = h('div', { class: 'pweek' }, DAYS().map((x, i) => { const d = addDays(now, i - lead), s = sessionOf(d), ok = (S.days[dayKey(d)] || {}).train; return h('span', { class: (s === null ? 'off' : '') + (ok ? ' ok' : '') + (i === lead ? ' now' : '') }, h('small', {}, x), h('i', {}, ok ? icon('check', 16) : s === null ? '' : icon('dumb', 17))); }));
  return h('section', { class: 'prog' }, h('div', { class: 'hd' }, h('h2', {}, _t('{0}\'s program', COACH[c].name)), h('small', {}, _t('{0} of {1} this week', trainedThisWeek(), trainDays().length))), h('p', {}, h('b', {}, R.focus + '. '), R.fit), week,
    h('button', { type: 'button', class: 'ptoday', onclick: () => workoutSheet(n, today_ === null ? '' : 'antrenman') }, h('span', { class: 'pfig' }, f.svg), h('span', {}, h('small', {}, did ? _t('Done today') : today_ === null ? _t('Rest day. Next: {0}', nd.toLocaleDateString(LOC, { weekday: 'long' })) : _t('Today')), h('b', {}, R.days[n][0]), h('em', {}, _t('{0} min, {1} moves', workoutMin(n), R.days[n][1].length))), icon('play', 26)),
    h('div', { class: 'pother' }, R.days.map((d, i) => i === n ? null : h('button', { type: 'button', class: 'chip', onclick: () => workoutSheet(i, '') }, d[0]))));
}
