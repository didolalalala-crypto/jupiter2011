'use strict';
// Runs a list of steps full screen: stage on the sky, words and buttons on the ground, one clock for everything.
class Player {
  constructor(list, opt = {}) { this.list = list; this.opt = opt; this.i = opt.i || 0; this.mode = opt.mode || 'normal'; this.alive = true; Player.now = this; this.run(); }
  run() {
    noBan(); const o = this.opt; this.guest = o.brk ? null : guestOf();
    this.dots = h('div', { class: 'pdots', role: 'progressbar', 'aria-label': _t('Morning progress'), 'aria-valuemin': 0, 'aria-valuemax': this.list.length }, this.list.map(() => h('i')));
    this.clock = h('button', { class: 'chip', type: 'button', 'aria-label': _t('See the steps'), onclick: () => this.listSheet() });
    this.vb = iconBtn('voice', _t('Coach voice'), () => { S.settings.voice = !S.settings.voice; Store.save(); if (!S.settings.voice) { Voice.hush(); Bond.learn({ brief: .05 }); } this.voiceIcon(); });
    this.stage = h('div', { class: 'stage' }); this.av = h('div', { class: 'av' }); this.cap = h('p', { class: 'cap', 'aria-live': 'polite' }); this.h1 = h('h1'); this.big = h('span', { class: 'big' }); this.cue = h('p', { class: 'cue' }); this.body = h('div', { class: 'pbody' });
    this.pb = iconBtn('pause', _t('Pause'), () => this.pause()); this.sb = iconBtn('next', o.brk ? _t('Finish') : _t('Skip this step'), () => o.brk ? this.close() : this.finish(true));
    this.mb = h('button', { class: 'go', type: 'button', onclick: () => this.mainFn && this.mainFn() }, h('i'), h('span'));
    this.el = h('main', { class: 'play' + (o.brk ? ' brk' : '') }, h('header', { class: 'ptop' }, iconBtn('x', _t('Close'), () => this.close()), o.brk ? h('span', { class: 'sp' }) : this.dots, o.brk ? null : this.clock, this.vb), this.stage, h('section', { class: 'ground' }, h('div', { class: 'say' }, this.av, this.cap), h('div', { class: 'ttl' }, this.h1, this.big), this.cue, this.body, h('div', { class: 'ctl' }, this.pb, this.mb, this.sb)));
    screen(this.el); this.voiceIcon(); this.gr = this.el.querySelector('.ground'); this.ro = new ResizeObserver(() => this.fit()); this.ro.observe(this.gr);
    this.last = performance.now(); const loop = t => { if (!this.alive) return; const dt = Math.min(100, t - this.last); this.last = t; this.tick(dt); this.raf = requestAnimationFrame(loop); }; this.raf = requestAnimationFrame(loop);
    this.lock(); this.vis = () => { if (!document.hidden) this.lock(); }; document.addEventListener('visibilitychange', this.vis);
    this.open(this.i);
  }
  async lock() { Native.awake(true); try { this.wl = await navigator.wakeLock.request('screen'); } catch { } }
  voiceIcon() { this.vb.replaceChildren(icon(S.settings.voice ? 'voice' : 'mute')); this.vb.setAttribute('aria-pressed', S.settings.voice); }
  fit() { const y = this.gr.getBoundingClientRect().top / innerHeight; if (Math.abs(y - Sky.now.hor) > .002) { Sky.now.hor = y; if (Sky.target) Sky.target.hor = y; Sky.draw(); } }
  light() { const n = this.list.length, k = this.i / n; return this.opt.brk ? { t: clockLight(), alt: this.list[0].id === 'mola_nefes' ? -.7 : .34, x: .5, r: .3 } : { t: lerp(.1, 1, k), alt: lerp(-.3, .62, k), x: .5, r: .3 }; }
  left() { if (this.opt.brk) return; const rest = this.list.slice(this.i).filter(s => !STEPS[s.id].road).reduce((a, s) => a + s.secs, 0), go = this.opt.leave ? this.opt.leave - nowMin() : 0; this.clock.replaceChildren(icon('list', 18), h('span', {}, this.opt.leave && go > 0 && go < 300 ? _t('Leave in {0} min', Math.floor(go)) : _t('{0} min left', Math.max(1, Math.round(rest / 60))))); this.clock.classList.toggle('late', !!this.opt.leave && go > 0 && rest / 60 > go + 1); }
  open(i) {
    this.end && this.end(); this.end = null; this.i = i; const st = this.list[i]; if (!st) return this.allDone();
    if (!this.opt.brk) { S.run = { date: dayKey(), mode: this.mode, ids: this.list.map(s => s.id), i }; Store.save(); }
    this.id = st.id; this.secs = st.secs; this.paused = false; this.seqd = null; this.stepT = 0; this.between = false; this.stage.replaceChildren(); this.stage.className = 'stage s-' + st.id; this.body.replaceChildren(); this.cue.textContent = ''; this.big.textContent = ''; this.el.classList.remove('rise', 'nofig');
    const visit = this.guest && this.guest.step === st.id && this.guest.coach !== S.coach; this.coach = visit ? this.guest.coach : S.coach; this.bust = new Bust(this.coach); this.av.replaceChildren(this.bust.svg); this.av.style.display = ''; this.av.style.setProperty('--c', COACH[this.coach].color);
    [...this.dots.children].forEach((d, k) => d.className = k < i ? 'on' : k === i ? 'now' : ''); this.dots.setAttribute('aria-valuenow', i); this.left(); this.pbIcon();
    const l = this.light(); shade(l.t); Sky.go(l, 900); this.title(STEPS[st.id] ? STEPS[st.id].t : ''); this.main(_t('Did it!'), () => this.finish());
    const line = visit ? COACH[this.coach].guest + ' ' + say(this.coach, COACH[this.coach].step[st.id], st.id) : COACH[this.coach].step ? say(this.coach, COACH[this.coach].step[st.id] || '', st.id) : '';
    const r = RUN[st.id](this, line) || {}; this.ticker = r.tick; this.end = () => { r.end && r.end(); this.ticker = null; }; this.el.classList.toggle('still', !this.seqd && st.id !== 'araba');
    if (visit) toast(_t('Guest coach: {0}', COACH[this.coach].name));
  }
  title(t) { this.h1.textContent = t; }
  speak(t, o = {}) { this.cap.textContent = o.cap || t; return Voice.speak(t, { coach: this.coach, ...o }); }
  // one item of a sequence: the coach's opening words first, then what to do
  async tell(x) { const q = this.seqd, i = q.i, same = () => this.alive && this.seqd === q && q.i === i; if (x.lead && Bond.of(this.coach).brief < .4) { await this.speak(x.lead); if (!same()) return; } if (x.cue && await this.speak((x.title ? x.title + '. ' : '') + x.cue, { cap: x.cue }) && same()) Bond.learn({ brief: -.003 }); }
  main(label, fn) { this.mb.lastChild.textContent = label; this.mainFn = fn; this.fill(0); this.mb.style.display = label ? '' : 'none'; }
  fill(k) { this.mb.firstChild.style.transform = `scaleX(${clamp(k)})`; }
  // items: { secs, title, cue, say, enter(), tick(k, ms) } played one after another
  seq(items, o = {}) { const tot = items.reduce((a, x) => a + x.secs, 0), k = o.fit === false ? 1 : this.secs / tot; this.seqd = { items: items.map(x => ({ ...x, secs: x.secs * k })), i: -1, t: 0, ...o }; this.nextItem(); }
  nextItem() {
    const q = this.seqd; q.i++; q.t = 0; const x = q.items[q.i]; if (!x) return this.finish(); const last = q.i === q.items.length - 1;
    if (x.title) this.title(x.title); this.cue.textContent = ''; if (q.i || q.fx) { Snd.fx('chime'); buzz(30); }
    this.main(last ? _t('Did it!') : _t('Next'), () => { Snd.fx('tick'); if (Voice.speaking) Bond.learn({ brief: .02 }); this.nextItem(); }); x.enter && x.enter(); if (x.cue || x.lead) this.tell(x);
  }
  tick(dt) {
    const talking = Voice.speaking; this.bust.tick(dt, talking); if (this.between) return this.betweenTick(dt);
    if (this.paused) return; this.stepT += dt; const q = this.seqd;
    if (q && q.items[q.i]) { const x = q.items[q.i], ms = x.secs * 1000; q.t += dt; x.tick && x.tick(clamp(q.t / ms), q.t, dt); const rest = q.items.slice(q.i + (q.each ? q.items.length : 1)).reduce((a, y) => a + y.secs, 0) + x.secs - q.t / 1000, s = mmss(rest); if (this.big.textContent !== s) this.big.textContent = s; this.fill(q.t / ms); if (q.t >= ms) { if (q.hold) { q.hold(); this.seqd = null; } else this.nextItem(); } }
    this.ticker && this.ticker(dt, talking); if ((this.lt = (this.lt || 0) + dt) > 5000) { this.lt = 0; this.left(); }
  }
  pbIcon() { this.pb.replaceChildren(icon(this.paused ? 'play' : 'pause')); this.pb.setAttribute('aria-label', this.paused ? _t('Resume') : _t('Pause')); this.el.classList.toggle('paused', this.paused); }
  pause(v = !this.paused) { this.paused = v; this.pbIcon(); if (v) Voice.hush(); this.onpause && this.onpause(v); }
  async wait(ms) { let t = 0; const id = this.id; while (t < ms && this.alive && this.id === id && !this.between) { await sleep(80); if (!this.paused) t += 80; } return this.alive && this.id === id && !this.between; }
  finish(skipped) {
    if (this.between || !this.alive) return; const st = this.list[this.i]; this.end && this.end(); this.end = null; this.seqd = null; Voice.hush(); this.onpause = null;
    if (this.opt.brk) { this.close(true); return; }
    Bond.learn(skipped ? { push: -.045 } : { warm: .008, push: this.mode === 'uzun' ? .012 : .005 }); const d = today(); if (skipped) d.skipped = (d.skipped || 0) + 1; else d.steps[st.id] = Math.round(this.stepT / 1000) || 1; Store.save();
    this.between = true; this.bt = 0; this.i++; const next = this.list[this.i]; if (!next) return this.allDone();
    this.stage.replaceChildren(); this.stage.className = 'stage'; this.body.replaceChildren(); this.big.textContent = ''; this.cue.textContent = ''; this.el.classList.add('rise'); this.el.classList.remove('still'); const word = Bond.line(this.coach, skipped ? 'skip' : 'praise'); this.av.style.display = 'none'; this.stage.append(h('p', { class: 'shout' }, word), h('div', { class: 'bigb' }, this.bust.svg));
    if (!skipped) { Snd.fx('step'); buzz([20, 40, 20]); } const l = this.light(); Sky.go(l, 1500); shade(l.t); [...this.dots.children].forEach((x, k) => x.className = k < this.i ? 'on' : k === this.i ? 'now' : '');
    this.title(STEPS[next.id].t); this.cue.textContent = next.secs < 60 ? _t('{0} of {1} done. This one takes about {2} seconds.', this.i, this.list.length, next.secs) : _t('{0} of {1} done. This one takes about {2} {2|minute|minutes}.', this.i, this.list.length, Math.round(next.secs / 60)); this.main(_t('I\'m ready'), () => this.open(this.i)); this.speak(word); this.cap.textContent = '';
  }
  betweenTick(dt) { if (!S.settings.hands || this.paused) return; this.bt += dt; const wait = 3800 - 1000 * clamp(Bond.of(this.coach).brief); this.fill(this.bt / wait); if (this.bt >= wait) this.open(this.i); }
  listSheet() {
    const was = this.paused; if (!this.between) this.pause(true); let close; const jump = k => { close(); if (k === this.i && !this.between) { this.pause(false); return; } this.between = true; this.end && this.end(); this.end = null; Voice.hush(); this.open(k); };
    close = sheet(_t('This morning\'s steps'), h('div', { class: 'rows' }, this.list.map((s, k) => h('button', { type: 'button', class: 'row' + (k === this.i ? ' now' : ''), onclick: () => jump(k) }, icon(STEPS[s.id].ic), h('span', {}, h('b', {}, STEPS[s.id].t), h('small', {}, s.secs < 60 ? _t('{0} sec', s.secs) : _t('{0} min', Math.round(s.secs / 60)))), today().steps[s.id] ? icon('check') : null))), { onclose: () => { if (this.alive && !this.between) this.pause(was); } });
  }
  stop() { if (!this.alive) return; this.alive = false; this.end && this.end(); cancelAnimationFrame(this.raf); this.ro.disconnect(); document.removeEventListener('visibilitychange', this.vis); Voice.hush(); Music.stop(); Cam.stop(); Ear.close(); Native.awake(false); try { this.wl && this.wl.release(); } catch { } }
  close(ok) { this.stop(); this.opt.onclose && this.opt.onclose(ok); go('bugun'); }
  allDone() { this.stop(); S.run = null; const d = today(); if (!Object.keys(d.steps).length) { Store.save(); go('bugun'); return toast(_t('No sunrise today, and that\'s fine. The horizon keeps its place for you.')); } d.done = true; d.doneAt = hhmm(nowMin()); d.guest = this.guest && this.guest.coach; Store.save(); finale(this.coach); }
}
// break of one minute or two in the middle of the day
function startBreak(kind, opt = {}) { Snd.wake(); new Player([{ id: 'mola_' + kind, secs: opt.secs || 60 }], { brk: true, arg: opt.arg, onclose: ok => { Bond.learn(ok ? { push: .02, warm: .01 } : { push: -.015 }); if (ok) { const d = today(); d.breaks++; if (opt.key) d.log[opt.key] = 1; Store.save(); toast(pick([_t('Another break, another bird.'), _t('A bird just landed in your sunrise.'), _t('Nice, keep going.')])); } } }); }
