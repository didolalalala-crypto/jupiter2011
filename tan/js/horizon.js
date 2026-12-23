'use strict';
// Your horizon: every finished morning adds one thing to the land under the sky, on every screen, and nothing ever takes it away.
// A thing is a list of [paint, path], standing on (0,0). Paints: d dark leaf, l light leaf, w wall, r roof, g glow (lit in the dark), k dark wood, c cloth.
const THINGS = {
  home: [['w', 'M-11 0V-13H11V0Z'], ['r', 'M-14-12L0-23L14-12Z'], ['k', 'M-3 0V-8H2V0Z'], ['g', 'M4-10H9V-5H4ZM-9-10H-5V-5H-9Z'], ['k', 'M6-19H9V-24H6Z']],
  pine: [['k', 'M-1.500 0V-7H1.500V0Z'], ['d', 'M-9-5L0-19L9-5ZM-7.500-13L0-26L7.500-13ZM-5.500-21L0-32L5.500-21Z']],
  tree: [['k', 'M-1.500 0V-12H1.500V0Z'], ['l', 'M0-29C7-29 11-24 10-18C10-12 5-10 0-10C-5-10-10-12-10-18C-11-24-7-29 0-29Z']],
  flowers: [['d', 'M-13 0C-13-6-7-8-4-6C-2-10 5-9 6-5C10-7 14-4 14 0Z'], ['r', 'M-8-7a2.200 2.200 0 1 0 .1 0M7-7a2.200 2.200 0 1 0 .1 0'], ['g', 'M0-9a2.200 2.200 0 1 0 .1 0']],
  cottage: [['w', 'M-9 0V-11H9V0Z'], ['r', 'M-12-10L-6-19H6L12-10Z'], ['g', 'M-5-8H-1V-4H-5ZM2-8H6V0H2Z']],
  poplar: [['k', 'M-1.200 0V-6H1.200V0Z'], ['l', 'M0-36C5-30 6-18 4-6H-4C-6-18-5-30 0-36Z']],
  windmill: [['w', 'M-7 0L-4.500-28H4.500L7 0Z'], ['r', 'M-6-27Q0-37 6-27Z'], ['g', 'M-2-20H2V-15H-2Z'], ['k', 'M-2 0V-7H2V0Z'], ['c', 'M0-30L16-41L18-37L2-28ZM0-30L-11-46L-15-44L-2-29ZM0-30L-16-19L-18-23L-2-32ZM0-30L11-14L15-16L2-31Z']],
  lighthouse: [['w', 'M-6 0L-4-36H4L6 0Z'], ['r', 'M-5.400-10L-4.900-18H4.900L5.400-10ZM-4.500-27L-4-36H4L4.500-27Z'], ['g', 'M-3.500-44H3.500V-37H-3.500Z'], ['r', 'M-5.500-44L0-50L5.500-44Z'], ['beam', 'M4-43L74-60V-26L4-38Z']],
  balloon: [['r', 'M0-104C14-104 20-92 17-82C14-73 6-67 4-63H-4C-6-67-14-73-17-82C-20-92-14-104 0-104Z'], ['c', 'M0-104C6-104 8-92 7-82C6-73 3-67 2-63H-2C-3-67-6-73-7-82C-8-92-6-104 0-104Z'], ['k', 'M-3.500-58H3.500V-52H-3.500Z']],
  observatory: [['w', 'M-14 0V-12H14V0Z'], ['c', 'M-13-12A13 13 0 0 1 13-12Z'], ['k', 'M1-23L9-32L12-29L5-20Z'], ['g', 'M-9-8H-5V-4H-9ZM5-8H9V-4H5Z']],
  oak: [['k', 'M-3.500 0C-2-8-3-14-5-20H5C3-14 2-8 3.500 0Z'], ['d', 'M0-52C12-54 18-46 18-40C26-38 27-24 17-20C10-14-10-14-17-20C-27-24-26-38-18-40C-18-46-12-54 0-52Z'], ['l', 'M-3-48C6-51 13-46 12-40C6-36-8-36-13-39C-13-44-9-47-3-48Z']]
};
const THING_NAMES = { home: _t('your little house'), pine: _t('a pine tree'), tree: _t('a round tree'), flowers: _t('wildflowers'), cottage: _t('a cottage'), poplar: _t('a poplar'), windmill: _t('a windmill'), lighthouse: _t('a lighthouse'), balloon: _t('a hot-air balloon'), observatory: _t('an observatory'), oak: _t('an old oak') };
const BIG = { 7: 'windmill', 14: 'lighthouse', 21: 'balloon', 30: 'observatory', 66: 'oak' }, SMALL = ['pine', 'flowers', 'tree', 'cottage', 'poplar'];
const mornings = () => Object.values(S.days).filter(dayDone).length;
const thingOf = n => n < 1 ? 'home' : BIG[n] || SMALL[(n - 1) % SMALL.length];                       // what morning number n brought
const placeOf = n => n < 1 ? .2 : ((n * .618034 + .2) % 1 - .5) * .94 + .5;                          // where it stands, 0 to 1; always the same spot
const mixc = (a, b, k) => a.map((v, i) => Math.round(lerp(v, b[i], k)));
// colours for one light: things take the hue of their hill, windows glow when it is dark
function thingPaint(hill, dark) { const K = [7, 34, 45]; return { d: mixc(hill, K, .34), l: mixc(hill, [255, 236, 150], .2 - dark * .12), w: mixc([255, 250, 240], hill, .1 + dark * .62), r: mixc([232, 101, 74], K, dark * .5), g: mixc([120, 170, 190], [255, 208, 96], dark > .12 ? 1 : 0), k: mixc(hill, K, .6), c: mixc([255, 255, 255], hill, .12 + dark * .5), beam: [255, 226, 140] }; }
const thingSVG = (k, hill = [95, 184, 160], dark = 0) => { const p = thingPaint(hill, dark), t = k === 'balloon'; return `<svg viewBox="${t ? '-30 -110 60 64' : ['lighthouse', 'oak', 'windmill'].includes(k) ? '-28 -54 56 58' : '-19 -36 38 38'}" aria-hidden="true">${THINGS[k].filter(x => x[0] !== 'beam').map(([c, d]) => `<path fill="${rgb(p[c])}" d="${d}"/>`).join('')}</svg>`; };
// the whole horizon as one wide picture, for the collection
function horizonSVG(n) {
  const L = lightAt(1), hy = x => 118 - Math.sin(x / 58 + 1) * 7 - Math.sin(x / 31) * 3, p = thingPaint(L[5], 0); let land = 'M0 170', far = 'M0 170'; for (let x = 0; x <= 360; x += 6) { land += `L${x} ${hy(x).toFixed(1)}`; far += `L${x} ${(96 - Math.sin(x / 47 + 2.500) * 12).toFixed(1)}`; }
  const it = [...Array(Math.min(n, 70) + 1)].map((_, i) => i ? n - Math.min(n, 70) + i : 0).map(i => { const x = placeOf(i) * 340 + 10; return [x, `<g transform="translate(${x.toFixed(1)} ${(hy(x) + 2).toFixed(1)}) scale(${thingOf(i) === 'balloon' ? .8 : 1.050})">${THINGS[thingOf(i)].filter(q => q[0] !== 'beam').map(([c, d]) => `<path fill="${rgb(p[c])}" d="${d}"/>`).join('')}</g>`]; }).map(x => x[1]).join('');
  return `<svg viewBox="0 0 360 170" preserveAspectRatio="xMidYMax slice" role="img" aria-label="${_t('Your horizon')}"><circle cx="286" cy="44" r="21" fill="${rgb(L[3])}"/><path fill="${rgb(L[4])}" d="${far}V170Z"/>${it}<path fill="${rgb(L[5])}" d="${land}V170Z"/></svg>`;
}
