'use strict';
// English is the source language. Turkish lives in tr.js, keyed by the English text; the choice is read before anything else runs.
// _t('{0} {0|glass|glasses} left', 3): {0} is a value, {0|one|many} picks a word by it. Text after ## only tells apart two identical English words.
const UI = (() => { try { return JSON.parse(localStorage.getItem('tan-v1')).settings.ui === 'tr' ? 'tr' : 'en'; } catch { return 'en'; } })();
const LOC = UI === 'tr' ? 'tr-TR' : /^en/i.test(navigator.language || '') ? navigator.language : 'en-GB';
document.documentElement.lang = UI; if (/m/i.test(new Date(2000, 0, 1, 13).toLocaleTimeString(LOC, { hour: 'numeric', minute: '2-digit' }))) document.documentElement.dataset.ampm = '';
function _t(en, ...v) {
  const s = (UI === 'tr' && typeof TRD !== 'undefined' && TRD[en]) || en.split('##')[0];
  return v.length ? s.replace(/\{(\d)(?:\|([^|}]*)\|([^}]*))?\}/g, (_, i, one, many) => one == null ? v[i] : Number(v[i]) === 1 ? one : many) : s;
}
