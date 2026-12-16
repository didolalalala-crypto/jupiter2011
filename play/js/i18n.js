'use strict';
/* English for the parts that were written only in Turkish. A Turkish → English table (i18n_en.js) is applied
   where text reaches the screen: page text and canvas text (labels, monitors, overlays). Scenes written with
   J.tx(en, tr) already switch on their own; their English never matches a Turkish key, so it passes through. */
(() => {
  const NUM = /\d+(?:[.,:]\d+)*/g;
  const keyOf = (s) => { const nums = []; const k = s.replace(NUM, (m) => { nums.push(m); return '{' + (nums.length - 1) + '}'; }); return [k, nums]; };
  J.i18nKey = keyOf;
  const fill = (e, nums) => e.replace(/\{(\d+)\}/g, (_, i) => nums[+i] !== undefined ? nums[+i] : '');
  const lookup = (s) => {
    const EN = J.EN || {};
    if (EN[s] !== undefined) return EN[s];
    const t = s.trim();
    if (!t) return s;
    if (t !== s) { const v = lookup(t); return v === t ? s : s.replace(t, v); }
    const [k, nums] = keyOf(t);
    if (EN[k] !== undefined) return fill(EN[k], nums);
    if (/^K[İI]+ES!*$/.test(t)) return t.replace(/İ/g, 'I');   // the KIES chant drawn on screen
    const qe = /^"(.+)" kaydı burada bitiyor\.$/.exec(t); if (qe) return '"' + lookup(qe[1]) + '" ends here.';
    // "[E / tık] label", "▸ objective" and similar prefixes
    const e1 = /^\[([^\]\/]{1,8})\] (.+)$/.exec(t); if (e1) { const k2 = '[E / tık] ' + e1[2], v2 = lookup(k2); if (v2 !== k2) return v2.replace(/^\[E \/ click\]\s*/, '[' + e1[1] + '] '); }
    const br = /^(\[[^\]]+\])\s*(.+)$/.exec(t); if (br) { const x = lookup(br[1]), y = lookup(br[2]); if (x !== br[1] || y !== br[2]) return x + ' ' + y; }
    const pf = /^([▸◇◆•+]\s*)(.+)$/.exec(t); if (pf) { const y = lookup(pf[2]); if (y !== pf[2]) return pf[1] + y; }
    // "Speaker: " labels and "Title: text" pairs
    const m = /^(.+?):\s*$/.exec(t); if (m) { const v = lookup(m[1]); if (v !== m[1]) return v + ':'; }
    const p = /^([^:]{2,40}): (.+)$/.exec(t);
    if (p) { const a = lookup(p[1]), b = lookup(p[2]); if (a !== p[1] || b !== p[2]) return a + ': ' + b; }
    // "A · B" composites
    if (t.includes(' · ')) { const parts = t.split(' · '), out = parts.map(lookup); if (out.some((v, i) => v !== parts[i])) return out.join(' · '); }
    // dates written on signs and monitors: "22 MART 2011", "9 Mayıs"
    const mo = t.replace(MON_RE, (all, d, m) => { const e = MON[m.toLocaleLowerCase('tr')]; return e ? d + (m === m.toLocaleUpperCase('tr') && m.length > 1 ? e.toUpperCase() : e) : all; });
    if (mo !== t) return s.replace(t, mo);
    return s;
  };
  const MON = { ocak: ' January', şubat: ' February', mart: ' March', nisan: ' April', mayıs: ' May', haziran: ' June', temmuz: ' July', ağustos: ' August', eylül: ' September', ekim: ' October', kasım: ' November', aralık: ' December' };
  const MON_RE = /(\d{1,2})\s+(Ocak|Şubat|Mart|Nisan|Mayıs|Haziran|Temmuz|Ağustos|Eylül|Ekim|Kasım|Aralık|OCAK|ŞUBAT|MART|NİSAN|MAYIS|HAZİRAN|TEMMUZ|AĞUSTOS|EYLÜL|EKİM|KASIM|ARALIK)(?![A-Za-zÇĞİÖŞÜçğıöşü])/g;
  const cache = new Map();
  J.trEN = (s) => {
    if (s === undefined || s === null || J.set.lang !== 'en') return s;
    s = String(s); if (!/[A-Za-zÇĞİÖŞÜçğıöşü]/.test(s)) return s;
    let v = cache.get(s);
    if (v === undefined) { v = lookup(s); if (cache.size > 8000) cache.clear(); cache.set(s, v); }
    return v;
  };
  J.i18nReset = () => cache.clear();

  // ---- page text: every text node that appears or changes ----
  const ORIG = new WeakMap(), MINE = new WeakMap();
  const SKIP = { SCRIPT: 1, STYLE: 1, TEXTAREA: 1 };
  const fixNode = (n) => {
    const p = n.parentNode; if (!p || SKIP[p.nodeName]) return;
    const v = n.nodeValue; if (!v || !v.trim()) return;
    if (MINE.get(n) === v) return;               // our own write coming back
    const e = J.trEN(v);
    ORIG.set(n, v);
    if (e !== v) { MINE.set(n, e); n.nodeValue = e; } else MINE.delete(n);
  };
  const walk = (root, fn) => { const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT); let n; while ((n = w.nextNode())) fn(n); };
  J.i18nApply = () => {
    if (!document.body) return;
    if (J.set.lang === 'en') walk(document.body, fixNode);
    else walk(document.body, (n) => { if (MINE.has(n) && MINE.get(n) === n.nodeValue && ORIG.has(n)) { n.nodeValue = ORIG.get(n); MINE.delete(n); } });
    document.documentElement.lang = J.set.lang === 'en' ? 'en' : 'tr';
  };
  const start = () => {
    new MutationObserver((ms) => {
      if (J.set.lang !== 'en') return;
      for (const m of ms) {
        if (m.type === 'characterData') fixNode(m.target);
        else for (const a of m.addedNodes) { if (a.nodeType === 3) fixNode(a); else if (a.nodeType === 1) walk(a, fixNode); }
      }
    }).observe(document.body, { subtree: true, childList: true, characterData: true });
    J.i18nApply();
  };
  if (document.body) start(); else addEventListener('DOMContentLoaded', start);

  // ---- canvas text: labels, monitors, terminals, overlays ----
  const C = CanvasRenderingContext2D.prototype, fT = C.fillText, sT = C.strokeText, mT = C.measureText;
  C.fillText = function (t, ...a) { return fT.call(this, J.trEN(t), ...a); };
  C.strokeText = function (t, ...a) { return sT.call(this, J.trEN(t), ...a); };
  C.measureText = function (t) { return mT.call(this, J.trEN(t)); };
})();
