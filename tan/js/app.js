'use strict';
let route = '';
// swap the whole screen; every screen is one <main>
function screen(el) { const a = $('#app'); a.replaceChildren(el); el.classList.add('in'); const t = el.querySelector('h1'); if (t && document.activeElement === document.body) { t.tabIndex = -1; } }
function page(t, alt, r) { shade(t); Sky.extra = []; Sky.now.hor = .3; Sky.go({ t, alt, x: .5, r: r || .16, hor: .3 }, 800); }
const noBan = () => document.querySelectorAll('.ban').forEach(b => b.remove());
function go(name, arg) { Voice.hush(); noBan(); casts.length = 0; Music.stop(); if (!S.ready) return onboard(S.onb || 0); route = name; VIEW[name](arg); }

// reminders while the app is open: a chime, a banner and, if allowed, a phone notification
const Remind = {
  seen: {}, tick() {
    if (!S.ready) return; const k = dayKey(), m = nowMin(); if (this.day && this.day !== k && route && $('.home')) go(route); this.day = k;
    for (const e of events()) { const id = k + e.key; if (e.done || this.seen[id] || m < e.m || m > e.m + 3) continue; this.seen[id] = 1; if (e.kind === 'aksam' && route === 'aksam') continue; if (!$('.play')) { Snd.fx('chime'); buzz([60, 80, 60]); this.banner(e); } if (document.hidden && 'Notification' in window && Notification.permission === 'granted' && navigator.serviceWorker) navigator.serviceWorker.ready.then(r => r.showNotification(e.name, { body: `${COACH[S.coach].name}: ${this.line(e)}`, icon: 'icons/icon-192.png', tag: e.key })).catch(() => { }); }
  },
  // by the hour and the day, so the same words do not come twice in a row
  line: (e, day) => { const C = COACH[S.coach]; return e.kind === 'aksam' ? rota(C.eve, S.coach + 'eve', day) : e.sub && !e.key.startsWith('b') ? e.sub : C.brk[(dayNo(day) * 3 + Math.floor(e.m / 60)) % C.brk.length]; },
  banner(e) { noBan(); const b = h('div', { class: 'ban', role: 'alert' }, h('div', { class: 'av', style: { '--c': COACH[S.coach].color } }, new FlatBust(S.coach).svg), h('div', {}, h('b', {}, e.name), h('small', {}, this.line(e))), h('button', { type: 'button', class: 'mini', onclick: () => { b.remove(); doEvent(e); } }, ['ogun', 'program', 'takviye'].includes(e.kind) ? _t('OK') : e.kind === 'aksam' ? _t('Prepare') : _t('Start')), iconBtn('x', _t('Later'), () => { Bond.learn({ push: -.02 }); b.remove(); })); $('#layer').append(b); setTimeout(() => b.remove(), 45000); }
};

Store.load(); Sky.init(); Native.init(); Voice.init(); Brain.init(); Live.init();
document.fonts && document.fonts.load('700 20px Gabarito').catch(() => { });
go('bugun'); Backup.hello(); setInterval(() => Remind.tick(), 15000); Remind.tick();
Store.connect().then(r => { if (r === 'newer' && !$('.play')) go(route || 'bugun'); });
document.addEventListener('visibilitychange', async () => { if (!document.hidden) await Native.taken(); if (!document.hidden && S.ready && route === 'bugun' && $('.home') && !$('.sheet')) go('bugun'); });
if ('serviceWorker' in navigator && !window.claude && !Native.on && location.protocol.startsWith('http')) addEventListener('load', () => navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' }).catch(() => { }));
