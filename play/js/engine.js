'use strict';
/* Jüpiter 2011, engine: renderer + PS1 post, textures, materials, geometry builder,
   collision, input, audio, UI helpers. Everything hangs off window.J. */
const J = window.J = {};
J.CS = 2.5;           // grid cell size (m)
J.T = 0;              // game time
J.D2R = Math.PI / 180;
J.clamp = (v, a, b) => v < a ? a : v > b ? b : v;
J.lerp = (a, b, t) => a + (b - a) * t;
J.rnd = (a = 0, b = 1) => a + Math.random() * (b - a);
J.pick = a => a[(Math.random() * a.length) | 0];
J.seed = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
J.angDiff = (a, b) => { let d = (b - a) % (Math.PI * 2); if (d > Math.PI) d -= Math.PI * 2; if (d < -Math.PI) d += Math.PI * 2; return d; };

/* ---------- save ---------- */
J.store = {
  get(k, d) { try { const v = localStorage.getItem(k); return v ? JSON.parse(v) : d; } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) { } }
};
J.save = Object.assign({ unlocked: 1, gold: {}, done: {}, cos: {}, endings: {}, last: 1, reach: {}, flags: {}, cp: null, seenHelp: {} }, J.store.get('j2011', {}));
if (typeof J.save.done !== 'object' || !J.save.done) J.save.done = {};
J.saveNow = () => J.store.set('j2011', J.save);
J.set = Object.assign({ res: 270, sens: 1, vol: 0.8, fov: 74, jit: 1, dit: 1, bri: 1, cctv: 1, lang: 'tr', diff: 'normal', subs: 1, scope: 1, calm: 0, holdToggle: 0, marker: 1, textSpd: 1.2 }, J.store.get('j2011-set', {}));
J.saveSet = () => J.store.set('j2011-set', J.set);
// bilingual text: the script's English, or Turkish
J.tx = (en, tr) => J.set.lang === 'en' ? en : (tr === undefined ? en : tr);

/* ---------- renderer ---------- */
const canvas = document.getElementById('c');
const R = J.R = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
R.setPixelRatio(1);
R.autoClear = false;
J.scene = new THREE.Scene();
J.cam = new THREE.PerspectiveCamera(J.set.fov, 16 / 9, 0.05, 900);
J.cam.rotation.order = 'YXZ';
J.vmScene = new THREE.Scene();           // first-person view-model
J.vmCam = new THREE.PerspectiveCamera(60, 16 / 9, 0.01, 10);
J.vmScene.add(new THREE.AmbientLight(0xffffff, 0.35));
J.vmLight = new THREE.DirectionalLight(0xffffff, 0.75); J.vmLight.position.set(0.3, 1, 0.6); J.vmScene.add(J.vmLight);
J.vmRoot = new THREE.Group(); J.vmScene.add(J.vmRoot);

J.snapU = { value: new THREE.Vector2(160, 120) };
J.rt = new THREE.WebGLRenderTarget(16, 16, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: true });
const postU = {
  tD: { value: J.rt.texture }, uRes: { value: new THREE.Vector2(16, 16) }, uT: { value: 0 }, uRed: { value: 0 }, uGl: { value: 0 },
  uFade: { value: 0 }, uDith: { value: 1 }, uQ: { value: 28 }, uNoise: { value: 0.045 }, uVig: { value: 1.2 }, uBri: { value: 1 }, uTint: { value: new THREE.Vector3(1, 1, 1) }, uCctv: { value: 1 }, uMove: { value: 0 }, uRoll: { value: 0 }
};
J.post = postU;
const postM = new THREE.ShaderMaterial({
  uniforms: postU, depthTest: false, depthWrite: false,
  vertexShader: 'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}',
  fragmentShader: `
uniform sampler2D tD;uniform vec2 uRes;uniform float uT,uRed,uGl,uFade,uDith,uQ,uNoise,uVig,uBri,uCctv,uMove,uRoll;uniform vec3 uTint;varying vec2 vUv;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float b2(vec2 a){a=floor(a);return fract(dot(a,vec2(.5,a.y*.75)));}
float b4(vec2 a){return b2(.5*a)*.25+b2(a);}
void main(){
 // CCTV lens: barrel distortion, black outside the picture
 vec2 cc=vUv-.5; float r2=dot(cc,cc);
 vec2 uv=mix(vUv,.5+cc*(1.+.38*r2)/(1.+.38*.18),uCctv);
 uv.y=fract(uv.y+uRoll);
 if(uv.x<0.||uv.x>1.||uv.y<0.||uv.y>1.){gl_FragColor=vec4(0.,0.,0.,1.);return;}
 float row=floor(uv.y*uRes.y);
 float band=step(.93-uGl*.6,h(vec2(floor(row/5.),floor(uT*14.))));
 uv.x+=uGl*band*(h(vec2(row,floor(uT*30.)))-.5)*.12;
 uv.x+=sin(uv.y*40.+uT*3.)*.0007;
 // slow rolling bar of the security camera
 float roll=fract(uT*.06); float rb=(1.-smoothstep(0.,.05,abs(uv.y-roll)))*uMove;
 uv.x+=rb*.004*uCctv;
 vec2 ip=floor(uv*uRes);vec2 px=(ip+.5)/uRes;
 vec3 c=texture2D(tD,px).rgb;
 if(uGl>.01){c.r=texture2D(tD,px+vec2(uGl*3./uRes.x,0.)).r;c.b=texture2D(tD,px-vec2(uGl*3./uRes.x,0.)).b;}
 c*=uBri*uTint;
 // CCTV grade: washed colours, green-grey cast, crushed blacks, hot highlights
 float l=dot(c,vec3(.299,.587,.114));
 c=mix(c,vec3(l)*vec3(.9,1.03,.95),uCctv*.62);
 c=mix(c,smoothstep(.035,.9,c),uCctv*.55);
 c+=rb*.05*uCctv;
 c+=(b4(ip)-.5)*uDith/uQ*1.6;
 c=floor(c*uQ+.5)/uQ;
 c+=(h(ip+fract(uT*7.)*131.*uMove)-.5)*(uNoise*(.35+uMove)+.02*uCctv*uMove);
 c*=.94+.06*sin(ip.y*3.14159);
 c*=1.-.07*uCctv*step(1.,mod(ip.y+floor(uT*30.),2.));
 vec2 q=vUv-.5;c*=1.-dot(q,q)*(uVig+.9*uCctv);
 c=mix(c,vec3(.55,0.,0.),uRed*.55*(.35+length(q)*1.3));
 c*=1.-uFade;
 gl_FragColor=vec4(c,1.);
}`
});
const postScene = new THREE.Scene();
postScene.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), postM));
const postCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);

J.resize = () => {
  // a 4:3 picture rendered at 320x240 (or 640x480) and scaled with nearest-neighbour, centred with black bars
  const W = innerWidth, H = innerHeight, wide = J.wide !== false, dw = wide ? W : Math.floor(Math.min(W, H * 4 / 3)), dh = wide ? H : Math.floor(dw * 3 / 4);
  R.setSize(dw, dh, false);
  canvas.style.width = dw + 'px'; canvas.style.height = dh + 'px';
  canvas.style.left = ((W - dw) / 2 | 0) + 'px'; canvas.style.top = ((H - dh) / 2 | 0) + 'px';
  J.frame = { x: (W - dw) / 2 | 0, y: (H - dh) / 2 | 0, w: dw, h: dh };
  const fr = document.getElementById('frame'); if (fr) Object.assign(fr.style, { left: J.frame.x + 'px', top: J.frame.y + 'px', width: dw + 'px', height: dh + 'px' });
  const rh = Math.round(+J.set.res || 270), rw = Math.round(rh * dw / dh);
  J.rt.setSize(rw, rh);
  postU.uRes.value.set(rw, rh);
  J.snapU.value.set(J.set.jit ? rw / 2 : 0, J.set.jit ? rh / 2 : 0);
  postU.uDith.value = J.set.dit ? 1 : 0;
  postU.uBri.value = +J.set.bri || 1; postU.uCctv.value = J.set.calm || J.set.cctv === 0 ? 0 : (wide ? 1 : .35);
  J.cam.aspect = J.vmCam.aspect = dw / dh;
  J.cam.fov = +J.set.fov || 70; J.cam.updateProjectionMatrix(); J.vmCam.updateProjectionMatrix();
};addEventListener('resize', J.resize);

J.render = () => {
  postU.uT.value = J.T;
  R.setRenderTarget(J.rt);
  R.setClearColor(J.scene.fog ? J.scene.fog.color : 0x000000, 1);
  R.clear();
  R.render(J.scene, J.cam);
  if (J.vmRoot.visible && J.vmRoot.children.length) {
    R.clearDepth();
    J.vmCam.position.set(0, 0, 0); J.vmCam.rotation.set(0, 0, 0);
    R.render(J.vmScene, J.vmCam);
  }
  R.setRenderTarget(null);
  R.clear();
  R.render(postScene, postCam);
};

/* ---------- textures ---------- */
J._tex = {};
function mkCanvas(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
J.canvasTex = (c, rep = true) => {
  const t = new THREE.CanvasTexture(c);
  t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter; t.generateMipmaps = false;
  if (rep) { t.wrapS = t.wrapT = THREE.RepeatWrapping; if (c.width === c.height) { t.minFilter = THREE.NearestMipmapLinearFilter; t.generateMipmaps = true; } }
  return t;
};
// worn industrial surfaces, not static noise: soft wear patches posterised into a few tones, then grime that runs down
// from the top, darker stains, scuffs and the odd scratch catching the light (seeded, so every tile is the same each run)
function noiseFill(x, rnd, w, h, base, v, a = 1) {
  const gw = Math.max(2, Math.round(w / 16)), gh = Math.max(2, Math.round(h / 16)), grid = [];
  for (let i = 0; i < gw * gh; i++) grid.push(rnd() - .5);
  const at = (i, j) => grid[((j % gh) + gh) % gh * gw + ((i % gw) + gw) % gw], sm = (t) => t * t * (3 - 2 * t), step = Math.max(1, v * .22);
  const lum = (base[0] + base[1] + base[2]) / 3, dk = lum > 60 ? 1 : .5;    // dark surfaces get lighter grime
  for (let py = 0; py < h; py++) for (let px = 0; px < w; px++) {
    const fx = px / w * gw, fy = py / h * gh, i = Math.floor(fx), j = Math.floor(fy), tx = sm(fx - i), ty = sm(fy - j);
    const val = (at(i, j) * (1 - tx) + at(i + 1, j) * tx) * (1 - ty) + (at(i, j + 1) * (1 - tx) + at(i + 1, j + 1) * tx) * ty;
    let n = Math.round(val * v * .9 / step) * step - (py / h) * v * .25 * dk;  // a little darker towards the bottom
    const sp = rnd(); if (sp < .035) n -= v * .35; else if (sp > .975) n += v * .25;
    x.fillStyle = `rgba(${base[0] + n | 0},${base[1] + n | 0},${base[2] + n | 0},${a})`;
    x.fillRect(px, py, 1, 1);
  }
  // grime runs down from the top edge (tiles stack, so streaks continue into the tile below)
  const g = (al) => `rgba(${base[0] * .55 | 0},${base[1] * .5 | 0},${base[2] * .45 | 0},${al})`;
  for (let i = 0; i < Math.round(w / 9); i++) { const sx = rnd() * w | 0, len = 6 + rnd() * h * .7; x.fillStyle = g(.18 + rnd() * .15); x.fillRect(sx, 0, 1, len); if (rnd() < .4) x.fillRect(sx + 1, 0, 1, len * .5); }
  // stains and scuffs
  for (let i = 0; i < 3; i++) { const cx = rnd() * w, cy = rnd() * h, r = 3 + rnd() * 6; for (let k = 0; k < r * 5; k++) { x.fillStyle = g(.12); x.fillRect(cx + (rnd() - .5) * r * 2 | 0, cy + (rnd() - .5) * r | 0, 2, 1); } }
  for (let i = 0; i < 2; i++) { const sx = rnd() * w, sy = rnd() * h, l = 4 + rnd() * 10; x.fillStyle = `rgba(255,255,255,${.06 + rnd() * .06})`; for (let k = 0; k < l; k++) x.fillRect(sx + k | 0, sy + k * .3 | 0, 1, 1); }
}
const P = {
  panel(x, r) { noiseFill(x, r, 64, 64, [118, 120, 122], 18); x.fillStyle = '#4a4c50'; x.fillRect(0, 0, 64, 1); x.fillRect(0, 0, 1, 64); x.fillRect(0, 31, 64, 1); x.fillStyle = '#9a9c9f'; x.fillRect(0, 1, 64, 1); x.fillRect(1, 0, 1, 64); x.fillRect(0, 32, 64, 1); x.fillStyle = '#3c3e42'; for (const [a, b] of [[4, 4], [59, 4], [4, 27], [59, 27], [4, 36], [59, 36], [4, 59], [59, 59]]) x.fillRect(a, b, 2, 2); x.fillStyle = 'rgba(40,30,20,.25)'; for (let i = 0; i < 6; i++) x.fillRect(r() * 64, 40 + r() * 24, 1 + r() * 3, 8 + r() * 16); },
  wall(x, r) { noiseFill(x, r, 64, 64, [176, 174, 165], 12); x.fillStyle = '#8d8a80'; for (let i = 0; i < 64; i += 16) { x.fillRect(i, 0, 1, 64); } x.fillRect(0, 0, 64, 2); x.fillStyle = '#d6d3c8'; for (let i = 1; i < 64; i += 16) x.fillRect(i, 0, 1, 64); x.fillStyle = '#5e5b52'; x.fillRect(0, 54, 64, 10); x.fillStyle = '#7b786f'; x.fillRect(0, 54, 64, 1); x.fillStyle = 'rgba(60,50,30,.2)'; for (let i = 0; i < 5; i++) x.fillRect(r() * 64, r() * 50, 2, 6 + r() * 10); },
  floor(x, r) { noiseFill(x, r, 64, 64, [70, 72, 74], 14); x.fillStyle = '#3a3b3d'; for (let i = 0; i < 64; i += 8) for (let j = 0; j < 64; j += 8) { x.fillRect(i + ((j / 8) % 2) * 4, j, 3, 1); x.fillRect(i + 2 + ((j / 8) % 2) * 4, j + 4, 3, 1); } x.fillStyle = '#26272a'; x.fillRect(0, 0, 64, 2); x.fillRect(0, 0, 2, 64); },
  grate(x, r) { x.fillStyle = '#1b1c1e'; x.fillRect(0, 0, 64, 64); x.fillStyle = '#5c5e61'; for (let i = 0; i < 64; i += 6) { x.fillRect(i, 0, 2, 64); x.fillRect(0, i, 64, 1); } x.fillStyle = '#7a7c80'; for (let i = 0; i < 64; i += 6) x.fillRect(i, 0, 1, 64); },
  hazard(x) { for (let i = -64; i < 128; i += 16) { x.fillStyle = '#d4a41e'; x.beginPath(); x.moveTo(i, 0); x.lineTo(i + 8, 0); x.lineTo(i + 8 + 64, 64); x.lineTo(i + 64, 64); x.fill(); x.fillStyle = '#18160f'; x.beginPath(); x.moveTo(i + 8, 0); x.lineTo(i + 16, 0); x.lineTo(i + 80, 64); x.lineTo(i + 72, 64); x.fill(); } },
  concrete(x, r) { noiseFill(x, r, 64, 64, [128, 126, 120], 26); x.strokeStyle = 'rgba(40,40,40,.5)'; x.beginPath(); let a = r() * 64, b = 0; x.moveTo(a, b); for (let i = 0; i < 8; i++) { a += (r() - .5) * 14; b += 8; x.lineTo(a, b); } x.stroke(); x.fillStyle = '#6e6c66'; x.fillRect(0, 0, 64, 1); x.fillRect(0, 0, 1, 64); },
  asphalt(x, r) { noiseFill(x, r, 64, 64, [52, 52, 54], 22); x.fillStyle = 'rgba(200,190,120,.5)'; },
  grass(x, r) { noiseFill(x, r, 64, 64, [46, 62, 34], 26); x.fillStyle = 'rgba(90,110,50,.6)'; for (let i = 0; i < 90; i++) x.fillRect(r() * 64, r() * 64, 1, 2 + r() * 3); },
  ice(x, r) { noiseFill(x, r, 64, 64, [150, 190, 214], 20); x.strokeStyle = 'rgba(240,250,255,.55)'; for (let k = 0; k < 4; k++) { x.beginPath(); let a = r() * 64, b = r() * 64; x.moveTo(a, b); for (let i = 0; i < 6; i++) { a += (r() - .5) * 20; b += (r() - .5) * 20; x.lineTo(a, b); } x.stroke(); } x.strokeStyle = 'rgba(40,80,120,.35)'; x.beginPath(); x.moveTo(r() * 64, 0); x.lineTo(r() * 64, 64); x.stroke(); },
  snow(x, r) { noiseFill(x, r, 64, 64, [196, 206, 214], 18); x.fillStyle = 'rgba(120,80,60,.25)'; for (let i = 0; i < 14; i++) x.fillRect(r() * 64, r() * 64, 3 + r() * 6, 1); x.strokeStyle = 'rgba(120,70,50,.35)'; x.beginPath(); x.moveTo(0, r() * 64); x.lineTo(64, r() * 64); x.stroke(); },
  rock(x, r) { noiseFill(x, r, 64, 64, [92, 86, 80], 30); x.fillStyle = 'rgba(30,25,22,.4)'; for (let i = 0; i < 20; i++) x.fillRect(r() * 64, r() * 64, 2 + r() * 8, 1 + r() * 2); },
  crate(x, r) { noiseFill(x, r, 64, 64, [92, 104, 70], 16); x.fillStyle = '#3d4530'; x.fillRect(0, 0, 64, 4); x.fillRect(0, 60, 64, 4); x.fillRect(0, 0, 4, 64); x.fillRect(60, 0, 4, 64); x.fillRect(4, 30, 56, 4); x.fillStyle = '#d8d2b0'; x.font = 'bold 12px monospace'; x.fillText('O-9', 20, 22); x.fillText('NASA', 16, 52); },
  hull(x, r) { noiseFill(x, r, 64, 64, [206, 206, 200], 10); x.fillStyle = '#8a8a86'; x.fillRect(0, 0, 64, 1); x.fillRect(0, 0, 1, 64); x.fillRect(32, 0, 1, 64); x.fillStyle = '#aaa'; for (let i = 3; i < 64; i += 8) { x.fillRect(3, i, 1, 1); x.fillRect(35, i, 1, 1); } x.fillStyle = 'rgba(60,50,40,.15)'; for (let i = 0; i < 6; i++) x.fillRect(r() * 64, r() * 64, 6, 2); },
  corr(x, r) { for (let i = 0; i < 64; i++) { const v = 95 + Math.sin(i / 64 * Math.PI * 8) * 30; x.fillStyle = `rgb(${v},${v + 2},${v + 4})`; x.fillRect(i, 0, 1, 64); } x.fillStyle = 'rgba(80,50,30,.3)'; for (let i = 0; i < 10; i++) x.fillRect(r() * 64, r() * 64, 2, 4 + r() * 18); },
  tile(x, r) { noiseFill(x, r, 64, 64, [202, 205, 200], 8); x.fillStyle = '#8f938f'; for (let i = 0; i < 64; i += 16) { x.fillRect(i, 0, 1, 64); x.fillRect(0, i, 64, 1); } },
  carpet(x, r) { noiseFill(x, r, 64, 64, [70, 50, 48], 18); },
  pad(x, r) { noiseFill(x, r, 64, 64, [190, 186, 176], 8); x.fillStyle = '#a19d92'; for (let i = 0; i < 64; i += 32) for (let j = 0; j < 64; j += 32) { x.fillRect(i + 2, j + 2, 28, 1); x.fillRect(i + 2, j + 2, 1, 28); } x.fillStyle = '#e0ddd2'; for (let i = 0; i < 64; i += 32) for (let j = 0; j < 64; j += 32) { x.fillRect(i + 2, j + 30, 28, 1); x.fillRect(i + 30, j + 2, 1, 28); } x.fillStyle = '#5a5850'; x.fillRect(15, 15, 2, 2); x.fillRect(47, 15, 2, 2); x.fillRect(15, 47, 2, 2); x.fillRect(47, 47, 2, 2); },
  screen(x, r) { x.fillStyle = '#04140a'; x.fillRect(0, 0, 64, 64); x.fillStyle = '#3cff7a'; for (let j = 4; j < 60; j += 6) { const w = 8 + r() * 46; x.fillRect(4, j, w, 2); } },
  screenR(x, r) { x.fillStyle = '#1a0404'; x.fillRect(0, 0, 64, 64); x.fillStyle = '#ff4030'; for (let j = 4; j < 60; j += 6) x.fillRect(4, j, 8 + r() * 46, 2); },
  leaf(x, r) { noiseFill(x, r, 64, 64, [40, 96, 40], 50); },
  wood(x, r) { noiseFill(x, r, 64, 64, [110, 80, 52], 18); x.fillStyle = '#5a3e26'; for (let i = 0; i < 64; i += 16) x.fillRect(0, i, 64, 1); },
  fence(x) { x.clearRect(0, 0, 64, 64); x.strokeStyle = '#9aa0a3'; x.lineWidth = 1; for (let i = -64; i < 128; i += 8) { x.beginPath(); x.moveTo(i, 0); x.lineTo(i + 64, 64); x.stroke(); x.beginPath(); x.moveTo(i + 64, 0); x.lineTo(i, 64); x.stroke(); } },
  keywall(x, r) { noiseFill(x, r, 64, 64, [60, 40, 36], 20); x.fillStyle = 'rgba(200,170,90,.5)'; for (let i = 0; i < 12; i++) { const a = r() * 60, b = r() * 60; x.fillRect(a, b, 6, 2); x.fillRect(a, b - 2, 2, 6); x.fillRect(a + 6, b - 1, 1, 4); } },
  rust(x, r) { noiseFill(x, r, 64, 64, [110, 64, 40], 30); x.fillStyle = 'rgba(60,40,30,.5)'; for (let i = 0; i < 20; i++) x.fillRect(r() * 64, r() * 64, 2 + r() * 5, 2 + r() * 5); },
  dark(x, r) { noiseFill(x, r, 64, 64, [34, 35, 38], 10); },
  white(x, r) { noiseFill(x, r, 64, 64, [228, 228, 224], 8); },
  window(x) { x.fillStyle = '#0a0d12'; x.fillRect(0, 0, 64, 64); },
  blood(x, r) { x.clearRect(0, 0, 64, 64); x.fillStyle = 'rgba(80,0,0,.85)'; for (let i = 0; i < 40; i++) { const a = 32 + (r() - .5) * 40, b = 32 + (r() - .5) * 40; x.fillRect(a, b, 2 + r() * 6, 2 + r() * 6); } },
  door(x, r) { noiseFill(x, r, 64, 64, [74, 96, 118], 10); x.fillStyle = '#2c3a48'; x.fillRect(0, 0, 64, 3); x.fillRect(0, 61, 64, 3); x.fillRect(0, 0, 3, 64); x.fillRect(61, 0, 3, 64); x.fillStyle = '#5c7894'; x.fillRect(6, 22, 52, 3); x.fillRect(6, 40, 52, 3); x.fillStyle = '#0c1218'; x.fillRect(22, 6, 20, 11); x.fillStyle = '#9ab8d0'; x.fillRect(23, 7, 6, 2); x.fillStyle = '#c8d4dc'; for (const [a, b] of [[6, 6], [56, 6], [6, 56], [56, 56], [6, 31], [56, 31]]) x.fillRect(a, b, 2, 2); x.fillStyle = 'rgba(20,20,20,.35)'; for (let i = 0; i < 5; i++) x.fillRect(r() * 64, 46 + r() * 16, 1 + r() * 3, 4 + r() * 8); },
  lander(x, r) { noiseFill(x, r, 64, 64, [214, 212, 204], 9); x.fillStyle = '#9a9890'; x.fillRect(0, 0, 64, 1); x.fillRect(0, 31, 64, 1); x.fillRect(0, 0, 1, 64); x.fillRect(31, 0, 1, 64); x.fillStyle = '#d0602a'; x.fillRect(0, 44, 64, 8); x.fillStyle = '#1a1a1a'; x.fillRect(0, 52, 64, 2); x.fillStyle = 'rgba(60,50,40,.18)'; for (let i = 0; i < 6; i++) x.fillRect(r() * 64, r() * 40, 5, 2); },
  // station outer skin: quilted off-white beta cloth, stitched seams, a few grey fastener patches and grime
  skin(x, r) { noiseFill(x, r, 64, 64, [214, 212, 204], 7); x.fillStyle = '#9c9a92'; for (const i of [0, 32]) { x.fillRect(0, i, 64, 1); x.fillRect(i, 0, 1, 64); } x.fillStyle = '#ecebe4'; for (const i of [1, 33]) { x.fillRect(0, i, 64, 1); x.fillRect(i, 0, 1, 64); } x.fillStyle = '#b4b2aa'; for (let i = 3; i < 64; i += 4) for (const j of [4, 28, 36, 60]) { x.fillRect(i, j, 1, 1); x.fillRect(j, i, 1, 1); } x.fillStyle = '#8a8c90'; x.fillRect(12, 12, 6, 3); x.fillRect(44, 46, 6, 3); x.fillStyle = 'rgba(70,60,50,.12)'; for (let i = 0; i < 8; i++) x.fillRect(r() * 64, r() * 64, 3 + r() * 8, 1 + r() * 2); },
  // EVA walkway plate: dark anti-slip tread, seam and four bolt heads
  deck(x, r) { noiseFill(x, r, 64, 64, [86, 89, 92], 10); x.fillStyle = '#6c6f73'; for (let j = 0; j < 64; j += 8) for (let i = 0; i < 64; i += 8) { const o = (j / 8) % 2 * 4; x.fillRect(i + o, j + 2, 3, 1); x.fillRect(i + o + 1, j + 3, 1, 1); } x.fillStyle = '#3a3c40'; x.fillRect(0, 0, 64, 2); x.fillRect(0, 0, 2, 64); x.fillStyle = '#a8aaae'; for (const [a, b] of [[5, 5], [57, 5], [5, 57], [57, 57]]) x.fillRect(a, b, 2, 2); x.fillStyle = 'rgba(20,20,20,.25)'; for (let i = 0; i < 5; i++) x.fillRect(r() * 64, r() * 64, 2 + r() * 5, 1); },
  // gold insulation blanket, creased
  mli(x, r) { noiseFill(x, r, 64, 64, [190, 146, 66], 22); for (let i = 0; i < 26; i++) { x.fillStyle = r() < .5 ? 'rgba(255,230,150,.45)' : 'rgba(90,60,20,.4)'; x.fillRect(r() * 64, r() * 64, 1 + r() * 10, 1); } x.fillStyle = '#7a5a26'; for (let i = 0; i < 64; i += 4) { x.fillRect(i, 31, 2, 1); x.fillRect(31, i, 1, 2); } },
  // radiator panel: white, with the coolant tubes running down it
  radiator(x, r) { noiseFill(x, r, 64, 64, [236, 236, 232], 5); x.fillStyle = '#b8bab8'; for (let i = 3; i < 64; i += 8) x.fillRect(i, 0, 2, 64); x.fillStyle = '#fafaf8'; for (let i = 5; i < 64; i += 8) x.fillRect(i, 0, 1, 64); },
  // solar array: dark blue cells in a silver grid
  solar(x, r) { x.fillStyle = '#8e9ab8'; x.fillRect(0, 0, 64, 64); for (let j = 0; j < 64; j += 16) for (let i = 0; i < 64; i += 16) { const v = (r() - .5) * 14; x.fillStyle = `rgb(${26 + v | 0},${40 + v | 0},${92 + v | 0})`; x.fillRect(i + 1, j + 1, 15, 15); x.fillStyle = 'rgba(160,180,230,.35)'; x.fillRect(i + 1, j + 8, 15, 1); } },
  // lab interior: pale grey-blue panels on seat-track rails
  labwall(x, r) { noiseFill(x, r, 64, 64, [200, 205, 208], 6); x.fillStyle = '#6c7278'; for (const i of [0, 32]) x.fillRect(i, 0, 4, 64); x.fillStyle = '#2e3236'; for (const i of [0, 32]) for (let j = 2; j < 64; j += 6) x.fillRect(i + 1, j, 2, 2); x.fillStyle = '#e8ecee'; x.fillRect(4, 0, 1, 64); x.fillRect(36, 0, 1, 64); x.fillStyle = '#9aa0a6'; x.fillRect(4, 63, 60, 1); x.fillStyle = 'rgba(40,40,40,.4)'; x.fillRect(14, 20, 6, 4); x.fillRect(46, 40, 6, 4); },
  labfloor(x, r) { noiseFill(x, r, 64, 64, [104, 116, 128], 8); x.fillStyle = '#4c5864'; for (const i of [0, 32]) { x.fillRect(0, i, 64, 1); x.fillRect(i, 0, 1, 64); } x.fillStyle = '#7c8894'; for (const i of [1, 33]) { x.fillRect(0, i, 64, 1); x.fillRect(i, 0, 1, 64); } },
  scratch(x, r) { x.clearRect(0, 0, 64, 64); x.strokeStyle = 'rgba(20,10,8,.8)'; x.lineWidth = 2; for (let k = 0; k < 4; k++) { x.beginPath(); x.moveTo(10 + k * 12, 4); x.lineTo(14 + k * 12 + r() * 4, 60); x.stroke(); } }
};
J.tex = (k) => {
  if (J._tex[k]) return J._tex[k];
  const c = mkCanvas(64, 64), x = c.getContext('2d');
  (P[k] || P.panel)(x, J.seed(k.length * 977 + k.charCodeAt(0) * 31));
  return (J._tex[k] = J.canvasTex(c));
};
// planets: large, smooth-filtered textures (a pixel-filtered 256 px map turns into flat blocks when a planet fills the window)
J.smoothTex = (c) => {
  const t = new THREE.CanvasTexture(c);
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true;
  t.wrapS = THREE.RepeatWrapping; t.wrapT = THREE.ClampToEdgeWrapping; t.anisotropy = 4;
  return t;
};
J.jupTex = () => {
  if (J._tex.jup) return J._tex.jup;
  const c = mkCanvas(256, 128), x = c.getContext('2d'), r = J.seed(2011);
  const bands = [[226, 208, 176], [196, 150, 106], [232, 220, 196], [170, 112, 74], [214, 186, 150], [150, 96, 66], [228, 214, 188], [188, 140, 98], [222, 200, 170], [160, 110, 80], [214, 196, 170]];
  for (let y = 0; y < 128; y++) {
    const t = y / 128 * (bands.length - 1), i = Math.floor(t), f = t - i, a = bands[i], b = bands[Math.min(i + 1, bands.length - 1)];
    for (let xx = 0; xx < 256; xx += 2) {
      const w = Math.sin(xx * .05 + y * .3) * 6 + (r() - .5) * 14;
      x.fillStyle = `rgb(${a[0] + (b[0] - a[0]) * f + w | 0},${a[1] + (b[1] - a[1]) * f + w | 0},${a[2] + (b[2] - a[2]) * f + w | 0})`;
      x.fillRect(xx, y, 2, 1);
    }
  }
  x.fillStyle = '#b4583a'; x.beginPath(); x.ellipse(170, 84, 16, 7, 0, 0, Math.PI * 2); x.fill();
  x.fillStyle = '#d98d68'; x.beginPath(); x.ellipse(170, 84, 10, 4, 0, 0, Math.PI * 2); x.fill();
  const t = J.canvasTex(c); t.wrapT = THREE.ClampToEdgeWrapping; return (J._tex.jup = t);
};J.europaTex = () => {
  if (J._tex.eur) return J._tex.eur;
  const W = 1024, H = 512, c = mkCanvas(W, H), x = c.getContext('2d'), r = J.seed(77);
  x.fillStyle = '#e2dbcc'; x.fillRect(0, 0, W, H);
  // mottled chaos terrain: soft tan and grey-blue patches
  for (let i = 0; i < 420; i++) { const xx = r() * W, y = r() * H, s = 8 + r() * 60, g = x.createRadialGradient(xx, y, 1, xx, y, s); const tan = r() < .6; g.addColorStop(0, tan ? 'rgba(176,132,96,.35)' : 'rgba(170,186,198,.35)'); g.addColorStop(1, 'rgba(0,0,0,0)'); x.fillStyle = g; x.fillRect(xx - s, y - s, s * 2, s * 2); }
  // lineae: long reddish-brown double ridges, crossing each other
  for (let k = 0; k < 46; k++) {
    let a = r() * W, b2 = r() * H, ang = r() * Math.PI; const len = 12 + (r() * 30 | 0), wdt = .8 + r() * 2.4, colr = `rgba(${130 + r() * 30 | 0},${70 + r() * 20 | 0},${44 + r() * 15 | 0},${.45 + r() * .35})`;
    const pts = [[a, b2]]; for (let i = 0; i < len; i++) { ang += (r() - .5) * .25; a += Math.cos(ang) * 14; b2 += Math.sin(ang) * 6; pts.push([a, b2]); }
    for (const off of [0, wdt * 2.2]) { x.strokeStyle = colr; x.lineWidth = wdt; x.beginPath(); pts.forEach(([px, py], i) => i ? x.lineTo(px, py + off) : x.moveTo(px, py + off)); x.stroke(); }
  }
  // fine cracks
  x.strokeStyle = 'rgba(120,90,70,.35)'; x.lineWidth = .7;
  for (let k = 0; k < 160; k++) { let a = r() * W, b2 = r() * H; x.beginPath(); x.moveTo(a, b2); for (let i = 0; i < 4; i++) { a += (r() - .5) * 40; b2 += (r() - .5) * 14; x.lineTo(a, b2); } x.stroke(); }
  // a few bright young craters
  for (let i = 0; i < 9; i++) { const xx = r() * W, y = r() * H, s = 3 + r() * 6; x.fillStyle = 'rgba(250,250,248,.8)'; x.beginPath(); x.arc(xx, y, s, 0, 7); x.fill(); x.strokeStyle = 'rgba(200,200,205,.6)'; for (let k = 0; k < 8; k++) { const an = k / 8 * 6.28; x.beginPath(); x.moveTo(xx, y); x.lineTo(xx + Math.cos(an) * s * 4, y + Math.sin(an) * s * 2); x.stroke(); } }
  return (J._tex.eur = J.smoothTex(c));
};// text label texture (name patches, signs)
J.textTex = (txt, w = 128, h = 32, bg = '#1a1a1a', fg = '#e9e4d8', font = 'bold 18px monospace') => {
  const c = mkCanvas(w, h), x = c.getContext('2d');
  x.fillStyle = bg; x.fillRect(0, 0, w, h); x.fillStyle = fg; x.font = font; x.textAlign = 'center'; x.textBaseline = 'middle';
  x.fillText(txt, w / 2, h / 2 + 1);
  return J.canvasTex(c, false);
};

/* ---------- materials ---------- */
J.ps1 = (m) => {
  m.onBeforeCompile = (s) => {
    s.uniforms.uSnap = J.snapU;
    s.vertexShader = 'uniform vec2 uSnap;\n' + s.vertexShader.replace('#include <project_vertex>',
      '#include <project_vertex>\nif(uSnap.x>0.&&gl_Position.w>0.01){vec4 sp=gl_Position;sp.xy=floor(sp.xy/sp.w*uSnap+.5)/uSnap*sp.w;gl_Position=sp;}');
  };
  m.customProgramCacheKey = () => 'ps1' + (m.flatShading ? 'f' : '') + (m.map ? 'm' : '') + (m.transparent ? 't' : '');
  return m;
};
J._mat = {};
// opts: {tex, color, emissive, ei, flat, side, op, basic, rep:[u,v], fog}
J.M = (key, o = {}) => {
  const k = key + JSON.stringify(o);
  if (J._mat[k]) return J._mat[k];
  const p = { color: o.color !== undefined ? o.color : 0xffffff };
  if (o.tex) p.map = typeof o.tex === 'string' ? J.tex(o.tex) : o.tex;
  if (o.side) p.side = o.side;
  if (o.op !== undefined) { p.transparent = true; p.opacity = o.op; p.depthWrite = o.dw !== undefined ? o.dw : o.op > .9; }
  if (o.alphaTest) { p.alphaTest = o.alphaTest; p.transparent = false; }
  if (o.fog === false) p.fog = false;
  let m;
  if (o.basic) m = new THREE.MeshBasicMaterial(p);
  else {
    p.flatShading = o.flat !== undefined ? o.flat : true;
    p.specular = new THREE.Color(o.spec || 0x0a0a0a); p.shininess = o.shin || 6;
    if (o.emissive !== undefined) { p.emissive = new THREE.Color(o.emissive); p.emissiveIntensity = o.ei || 1; }
    if (o.emissiveMap) p.emissiveMap = p.map;
    m = new THREE.MeshPhongMaterial(p);
  }
  if (o.po) { m.polygonOffset = true; m.polygonOffsetFactor = -2; m.polygonOffsetUnits = -6; }
  J.ps1(m);
  return (J._mat[k] = m);
};
// world-space material sets used by the grid builder
J.worldMat = (name) => {
  if (name.endsWith('@po')) { const base = name.slice(0, -3); J.worldMat(base); return J.M('w_' + name, Object.assign({ flat: false, po: true }, J._wdef[base] || { tex: base })); }
  const def = J._wdef[name] || { tex: name };
  return J.M('w_' + name, Object.assign({ flat: false }, def));
};
J._wdef = {
    panel: { tex: 'panel' }, wall: { tex: 'wall' }, pad: { tex: 'pad' }, floor: { tex: 'floor' }, grate: { tex: 'grate' }, concrete: { tex: 'concrete' },
    asphalt: { tex: 'asphalt' }, ice: { tex: 'ice', color: 0xd8f0ff, spec: 0x336688, shin: 30 }, snow: { tex: 'snow' }, rock: { tex: 'rock' }, hull: { tex: 'hull' },
    corr: { tex: 'corr' }, tile: { tex: 'tile' }, carpet: { tex: 'carpet' }, hazard: { tex: 'hazard' }, dark: { tex: 'dark' }, rust: { tex: 'rust' },
    keywall: { tex: 'keywall' }, wood: { tex: 'wood' }, white: { tex: 'white' }, icedark: { tex: 'ice', color: 0x6f93b0 }
};

/* ---------- geometry builder (merged per material, world-space UVs) ---------- */
J.GB = class {
  constructor() { this.g = {}; this.mats = {}; }
  // m: a world-material name, or a THREE material object (kept by id: object keys would all become '[object Object]')
  arr(m) { if (typeof m !== 'string') { if (!m.__gbk) m.__gbk = '__m' + (J._gbid = (J._gbid || 0) + 1); this.mats[m.__gbk] = m; m = m.__gbk; } return this.g[m] || (this.g[m] = { p: [], n: [], u: [] }); }
  // quad with corners a,b,c,d (counter-clockwise seen from the normal side)
  quad(m, a, b, c, d, nrm, ts = 2) {
    const A = this.arr(m);
    const uvOf = (p) => {
      const ax = Math.abs(nrm[0]), ay = Math.abs(nrm[1]);
      if (ay > .5) return [p[0] / ts, p[2] / ts];
      if (ax > .5) return [p[2] / ts, p[1] / ts];
      return [p[0] / ts, p[1] / ts];
    };
    for (const p of [a, b, c, a, c, d]) { A.p.push(p[0], p[1], p[2]); A.n.push(nrm[0], nrm[1], nrm[2]); const t = uvOf(p); A.u.push(t[0], t[1]); }
  }
  // subdivided quad for nicer lighting on big faces
  quadS(m, a, b, c, d, nrm, ts = 2, seg = 2.5) {
    const L = (p, q, t) => [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t];
    const lu = Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]), lv = Math.hypot(d[0] - a[0], d[1] - a[1], d[2] - a[2]);
    const nu = Math.max(1, Math.round(lu / seg)), nv = Math.max(1, Math.round(lv / seg));
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) {
      const p = (u, v) => L(L(a, b, u), L(d, c, u), v);
      this.quad(m, p(i / nu, j / nv), p((i + 1) / nu, j / nv), p((i + 1) / nu, (j + 1) / nv), p(i / nu, (j + 1) / nv), nrm, ts);
    }
  }
  box(m, x0, y0, z0, x1, y1, z1, ts = 2, skip = '') {
    if (!skip.includes('t')) this.quad(m, [x0, y1, z1], [x1, y1, z1], [x1, y1, z0], [x0, y1, z0], [0, 1, 0], ts);
    if (!skip.includes('b')) this.quad(m, [x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1], [0, -1, 0], ts);
    if (!skip.includes('n')) this.quad(m, [x1, y0, z0], [x0, y0, z0], [x0, y1, z0], [x1, y1, z0], [0, 0, -1], ts);
    if (!skip.includes('s')) this.quad(m, [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1], [0, 0, 1], ts);
    if (!skip.includes('w')) this.quad(m, [x0, y0, z0], [x0, y0, z1], [x0, y1, z1], [x0, y1, z0], [-1, 0, 0], ts);
    if (!skip.includes('e')) this.quad(m, [x1, y0, z1], [x1, y0, z0], [x1, y1, z0], [x1, y1, z1], [1, 0, 0], ts);
  }
  build(parent, matFn = J.worldMat) {
    const out = [];
    for (const m in this.g) {
      const A = this.g[m]; if (!A.p.length) continue;
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(A.p, 3));
      g.setAttribute('normal', new THREE.Float32BufferAttribute(A.n, 3));
      g.setAttribute('uv', new THREE.Float32BufferAttribute(A.u, 2));
      g.computeBoundingSphere();
      const mesh = new THREE.Mesh(g, this.mats[m] || matFn(m));
      parent.add(mesh); out.push(mesh);
    }
    this.g = {}; this.mats = {};
    return out;
  }
};

/* ---------- simple mesh helpers ---------- */
J.box = (w, h, d, mat, x = 0, y = 0, z = 0, parent) => {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);
  m.position.set(x, y, z); if (parent) parent.add(m); return m;
};
J.cyl = (rt, rb, h, seg, mat, x = 0, y = 0, z = 0, parent) => {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, seg), mat);
  m.position.set(x, y, z); if (parent) parent.add(m); return m;
};
J.sph = (r, ws, hs, mat, x = 0, y = 0, z = 0, parent) => {
  const m = new THREE.Mesh(new THREE.SphereGeometry(r, ws, hs), mat);
  m.position.set(x, y, z); if (parent) parent.add(m); return m;
};
// a box whose world-material texture keeps real-world scale on every face (no stretched textures)
J.wbox = (w, h, d, mat, x = 0, y = 0, z = 0, parent, ts = 2) => {
  const gb = new J.GB(); gb.box(mat, -w / 2, -h / 2, -d / 2, w / 2, h / 2, d / 2, ts);
  const tmp = new THREE.Group(), m = gb.build(tmp)[0]; tmp.remove(m);
  m.position.set(x, y, z); if (parent) parent.add(m); return m;
};
J.col = (c, o = {}) => J.M('c' + c, Object.assign({ color: c }, o));

/* ---------- collision (AABBs) ---------- */
J.cols = [];
J.addCol = (x0, z0, x1, z1, y0 = -5, y1 = 50, tag) => { const b = { x0: Math.min(x0, x1), x1: Math.max(x0, x1), z0: Math.min(z0, z1), z1: Math.max(z0, z1), y0, y1, tag, on: true }; J.cols.push(b); return b; };
J.groundFn = () => 0;
J.groundAt = (x, z, y = 99) => {
  let g = J.groundFn(x, z);
  for (const b of J.cols) if (b.on && x > b.x0 && x < b.x1 && z > b.z0 && z < b.z1 && b.y1 <= y + 0.55 && b.y1 > g) g = b.y1;
  return g;
};
// push circle (x,z,r) at height [y,y+h] out of boxes; returns {x,z,hit}
J.collide = (x, z, r, y, h) => {
  let hit = false;
  for (let it = 0; it < 2; it++) for (const b of J.cols) {
    if (!b.on || b.y1 <= y + 0.5 || b.y0 >= y + h) continue;
    const cx = J.clamp(x, b.x0, b.x1), cz = J.clamp(z, b.z0, b.z1);
    const dx = x - cx, dz = z - cz, d2 = dx * dx + dz * dz;
    if (d2 >= r * r) continue;
    hit = true;
    if (d2 > 1e-6) { const d = Math.sqrt(d2), p = (r - d) / d; x += dx * p; z += dz * p; }
    else { // centre inside box: push along smallest axis
      const l = x - b.x0, rr = b.x1 - x, t = z - b.z0, bb = b.z1 - z, m = Math.min(l, rr, t, bb);
      if (m === l) x = b.x0 - r; else if (m === rr) x = b.x1 + r; else if (m === t) z = b.z0 - r; else z = b.z1 + r;
    }
  }
  return { x, z, hit };
};
// ray vs boxes; returns distance or Infinity
J.rayCol = (ox, oy, oz, dx, dy, dz, max = 200) => {
  let best = max;
  for (const b of J.cols) {
    if (!b.on || b.noRay) continue;
    let t0 = 0, t1 = best;
    const ax = [[ox, dx, b.x0, b.x1], [oy, dy, b.y0, b.y1], [oz, dz, b.z0, b.z1]];
    let ok = true;
    for (const [o, d, mn, mx] of ax) {
      if (Math.abs(d) < 1e-9) { if (o < mn || o > mx) { ok = false; break; } continue; }
      let a = (mn - o) / d, c = (mx - o) / d; if (a > c) { const s = a; a = c; c = s; }
      if (a > t0) t0 = a; if (c < t1) t1 = c; if (t0 > t1) { ok = false; break; }
    }
    if (ok && t0 < best) best = t0;
  }
  return best;
};
J.los = (ax, ay, az, bx, by, bz) => {
  const dx = bx - ax, dy = by - ay, dz = bz - az, d = Math.hypot(dx, dy, dz);
  if (d < 0.01) return true;
  return J.rayCol(ax, ay, az, dx / d, dy / d, dz / d, d) >= d - 0.05;
};

/* ---------- input ---------- */
J.keys = {}; J.pressed = {}; J.mouse = { dx: 0, dy: 0, down: false, click: false, wheel: 0, drag: false };
J.locked = false;
addEventListener('keydown', (e) => {
  if (e.repeat) { if (['Space', 'Tab'].includes(e.code)) e.preventDefault(); return; }
  J.keys[e.code] = true; J.pressed[e.code] = true;
  if (['Space', 'Tab', 'ArrowUp', 'ArrowDown'].includes(e.code)) e.preventDefault();
  if (J.onKey) J.onKey(e);
});
addEventListener('keyup', (e) => { J.keys[e.code] = false; });
addEventListener('blur', () => { J.keys = {}; J.mouse.down = false; });
canvas.addEventListener('mousedown', (e) => {
  if (J.wantLock && !J.locked) { J.lock(); }
  if (e.button === 0) { J.mouse.down = true; J.mouse.click = true; }
  if (e.button === 2) J.mouse.rdown = true;
  J.mouse.lx = e.clientX; J.mouse.ly = e.clientY;
});
addEventListener('mouseup', (e) => { if (e.button === 0) J.mouse.down = false; if (e.button === 2) J.mouse.rdown = false; });
addEventListener('contextmenu', (e) => e.preventDefault());
addEventListener('mousemove', (e) => {
  // browsers sometimes report a huge spike in movementX/Y (pointer lock on Windows, cursor re-entering):
  // ignore those so the camera never snaps to a new angle
  const spike = (v) => Math.abs(v) > 160 ? 0 : v;
  if (J.locked) { J.mouse.dx += spike(e.movementX); J.mouse.dy += spike(e.movementY); }
  else if (J.wantLock && (J.mouse.down || J.mouse.rdown || J.lockFailed)) {
    // fallback when pointer lock is refused: drag (or plain move) to look
    const mx = e.movementX || (e.clientX - (J.mouse.lx || e.clientX)), my = e.movementY || (e.clientY - (J.mouse.ly || e.clientY));
    J.mouse.dx += spike(mx); J.mouse.dy += spike(my);
  }
  J.mouse.lx = e.clientX; J.mouse.ly = e.clientY;
});
addEventListener('wheel', (e) => { J.mouse.wheel += Math.sign(e.deltaY); }, { passive: true });
J.lock = () => {
  try {
    const p = canvas.requestPointerLock && canvas.requestPointerLock();
    if (p && p.catch) p.catch(() => { J.lockFailed = true; });
  } catch (e) { J.lockFailed = true; }
};
document.addEventListener('pointerlockchange', () => {
  J.locked = document.pointerLockElement === canvas;
  if (!J.locked && J.onUnlock) J.onUnlock();
});
document.addEventListener('pointerlockerror', () => { J.lockFailed = true; });
J.unlock = () => { try { if (document.pointerLockElement) document.exitPointerLock(); } catch (e) { } };
J.endFrameInput = () => { J.pressed = {}; J.mouse.dx = J.mouse.dy = 0; J.mouse.click = false; J.mouse.wheel = 0; };

/* ---------- audio ---------- */
const A = J.A = { ctx: null, on: false };
A.init = () => {
  if (A.ctx) { if (A.ctx.state === 'suspended') A.ctx.resume(); return; }
  try {
    const C = A.ctx = new (window.AudioContext || window.webkitAudioContext)();
    A.master = C.createGain(); A.master.gain.value = J.set.vol;
    const comp = C.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 6;
    A.master.connect(comp); comp.connect(C.destination);
    const len = C.sampleRate * 2, buf = C.createBuffer(1, len, C.sampleRate), d = buf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    A.noise = buf;
    // brown noise
    const bb = C.createBuffer(1, len, C.sampleRate), bd = bb.getChannelData(0); let l = 0;
    for (let i = 0; i < len; i++) { l = (l + 0.02 * (Math.random() * 2 - 1)) / 1.02; bd[i] = l * 3.5; }
    A.brown = bb;
    A.on = true;
    setTimeout(() => J.loadKies && J.loadKies(), 0);
  } catch (e) { A.on = false; }
};
A.vol = (v) => { if (A.master) A.master.gain.value = v; };
A.out = (vol = 1, pan = 0) => {
  const C = A.ctx, g = C.createGain(); g.gain.value = vol;
  if (C.createStereoPanner) { const p = C.createStereoPanner(); p.pan.value = J.clamp(pan, -1, 1); g.connect(p); p.connect(A.master); }
  else g.connect(A.master);
  return g;
};
A.tone = (f, dur, type = 'sine', vol = .2, pan = 0, f2, at = 0.005, delay = 0) => {
  if (!A.on || !(vol > .0002)) return; const C = A.ctx, t = C.currentTime + delay, o = C.createOscillator(), g = C.createGain();
  o.type = type; o.frequency.setValueAtTime(f, t); if (f2) o.frequency.exponentialRampToValueAtTime(Math.max(1, f2), t + dur);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol, t + at); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g); g.connect(A.out(1, pan)); o.start(t); o.stop(t + dur + .05);
};
A.nz = (dur, vol = .3, freq = 1200, q = 1, pan = 0, type = 'bandpass', delay = 0, buf) => {
  if (!A.on || !(vol > .0002)) return; const C = A.ctx, t = C.currentTime + delay, s = C.createBufferSource(), f = C.createBiquadFilter(), g = C.createGain();
  s.buffer = buf || A.noise; s.loop = true; f.type = type; f.frequency.value = freq; f.Q.value = q;
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  s.connect(f); f.connect(g); g.connect(A.out(1, pan)); s.start(t, Math.random()); s.stop(t + dur + .05);
};
// positional helper: returns [vol, pan] relative to camera
A.at = (x, z, range = 25) => {
  const c = J.cam.position, dx = x - c.x, dz = z - c.z, d = Math.hypot(dx, dz);
  const v = J.clamp(1 - d / range, 0, 1); const yaw = J.cam.rotation.y;
  const rx = dx * Math.cos(yaw) - dz * Math.sin(yaw);
  return [v * v, J.clamp(rx / Math.max(1, d), -1, 1) * 0.8];
};
A.step = (surf = 'metal', vol = .14) => {
  if (surf === 'snow') A.nz(.18, vol * 1.3, 900, .6, 0, 'lowpass');
  else if (surf === 'grass') A.nz(.12, vol, 2200, .8);
  else { A.nz(.06, vol, surf === 'concrete' ? 700 : 1400, 2); A.tone(surf === 'metal' ? 140 + Math.random() * 30 : 90, .08, 'triangle', vol * .5); }
};
A.jingle = (vol = .25, pan = 0) => { // keys: high metallic clinks
  if (!A.on || vol < 0.005) return;
  const n = 3 + (Math.random() * 4 | 0);
  for (let i = 0; i < n; i++) {
    const f = 2400 + Math.random() * 3200, d = i * (0.04 + Math.random() * .07);
    A.tone(f, .25, 'sine', vol * .35, pan, f * 1.01, .002, d); A.tone(f * 1.51, .12, 'square', vol * .05, pan, null, .002, d);
  }
};
A.shot = (k) => {
  if (k === 'pistol') { A.nz(.22, .6, 900, .7, 0, 'lowpass'); A.tone(160, .12, 'square', .25, 0, 50); }
  else if (k === 'shotgun') { A.nz(.45, .9, 600, .5, 0, 'lowpass'); A.tone(90, .25, 'sawtooth', .35, 0, 30); }
  else if (k === 'rifle') { A.nz(.12, .45, 1400, .8, 0, 'lowpass'); A.tone(220, .07, 'square', .18, 0, 80); }
  else if (k === 'flare') { A.nz(.5, .4, 500, .5, 0, 'lowpass'); A.nz(1.4, .12, 3000, .5, 0, 'highpass', .1); }
  else if (k === 'cutter') { A.tone(880 + Math.random() * 60, .09, 'sawtooth', .07, 0, 600); A.nz(.08, .08, 4000, 2); }
  else if (k === 'swing') A.nz(.18, .18, 700, 1.5);
  else if (k === 'empty') A.tone(1400, .04, 'square', .1);
  else if (k === 'reload') { A.tone(500, .05, 'square', .12); A.tone(320, .06, 'square', .12, 0, null, .005, .25); A.tone(700, .05, 'square', .12, 0, null, .005, .5); }
};
A.hit = (pan = 0) => { A.tone(1800 + Math.random() * 800, .15, 'triangle', .2, pan, 900); A.nz(.08, .25, 2500, 3, pan); };
A.thud = (vol = .4) => { A.tone(70, .3, 'sine', vol, 0, 35); A.nz(.15, vol * .5, 300, 1, 0, 'lowpass'); };
A.hurt = () => { A.tone(120, .35, 'sawtooth', .3, 0, 60); A.nz(.3, .4, 500, .7, 0, 'lowpass'); };
A.pickup = () => { A.tone(660, .08, 'square', .12); A.tone(990, .12, 'square', .12, 0, null, .005, .07); };
A.door = (vol = .35, pan = 0) => { A.nz(.7, vol, 380, 1.2, pan, 'lowpass'); A.tone(55, .6, 'sawtooth', vol * .25, pan, 40); };
A.beep = (f = 1200, vol = .12) => A.tone(f, .07, 'square', vol);
A.radio = () => { A.nz(.18, .14, 2200, 1.5); A.tone(1400, .05, 'square', .08); };
A.static = (dur = 1, vol = .35) => A.nz(dur, vol, 3000, .4, 0, 'highpass');
A.stinger = (vol = .55) => { // horror stab: detuned cluster
  for (const f of [110, 116.5, 155, 233, 247]) A.tone(f, 2.2, 'sawtooth', vol * .12, (Math.random() - .5) * .6, f * .97, .01);
  A.nz(1.5, vol * .5, 5000, .3, 0, 'highpass');
};
A.shriek = (vol = .4, pan = 0) => {
  for (let i = 0; i < 3; i++) { const f = 700 + Math.random() * 500; A.tone(f, .9, 'sawtooth', vol * .1, pan, f * 1.8, .02, i * .03); }
  A.nz(.8, vol * .4, 3500, 4, pan);
};
A.growl = (vol = .3, pan = 0) => { A.tone(60 + Math.random() * 20, .8, 'sawtooth', vol * .25, pan, 40, .05); A.nz(.7, vol * .4, 250, 2, pan); };
A.heart = (vol = .3) => { A.tone(55, .12, 'sine', vol); A.tone(50, .14, 'sine', vol * .8, 0, null, .005, .22); };
A.boom = (vol = .8) => { A.nz(2.5, vol, 200, .5, 0, 'lowpass', 0, A.brown); A.tone(40, 2, 'sine', vol * .5, 0, 25); };
A.chant = (vol = .3) => { // distant, warped "keis... keis..." chorus
  if (!A.on) return; const C = A.ctx;
  for (let k = 0; k < 4; k++) {
    const t = C.currentTime + k * .55;
    for (const f of [180, 182.5, 240, 269]) {
      const o = C.createOscillator(), g = C.createGain(), bp = C.createBiquadFilter();
      o.type = 'sawtooth'; o.frequency.setValueAtTime(f * (k % 2 ? 1.06 : 1), t); o.frequency.linearRampToValueAtTime(f * .92, t + .45);
      bp.type = 'bandpass'; bp.frequency.setValueAtTime(2600, t); bp.frequency.linearRampToValueAtTime(700, t + .4); bp.Q.value = 6;
      g.gain.setValueAtTime(.0001, t); g.gain.exponentialRampToValueAtTime(vol * .2, t + .06); g.gain.exponentialRampToValueAtTime(.0001, t + .5);
      o.connect(bp); bp.connect(g); g.connect(A.out(1, (Math.random() - .5))); o.start(t); o.stop(t + .55);
    }
  }
};
// a synthesised whispered/voiced "kies": k-click, "ii" vowel through formant filters, "s" hiss
A.kies = (vol = .4, pan = 0, pitch = 1, delay = 0, voiced = .85) => {
  if (!A.on || vol < .004) return;
  const C = A.ctx, t = C.currentTime + delay, out = A.out(1, pan);
  const nz = (start, stop, type, f, q, peak, a, d) => {
    const s = C.createBufferSource(); s.buffer = A.noise; const fl = C.createBiquadFilter(); fl.type = type; fl.frequency.value = f; fl.Q.value = q;
    const g = C.createGain(); g.gain.setValueAtTime(0, start); g.gain.linearRampToValueAtTime(peak, start + a); g.gain.exponentialRampToValueAtTime(.0005, start + a + d);
    s.connect(fl); fl.connect(g); g.connect(out); s.start(start, Math.random()); s.stop(stop);
  };
  nz(t, t + .07, 'bandpass', 1700 * pitch, 1.4, vol * 1.3, .004, .04);                  // k
  const v0 = t + .035, dur = .2 + Math.random() * .08;
  const mix = C.createGain(), env = C.createGain();
  const o = C.createOscillator(); o.type = 'sawtooth'; o.frequency.setValueAtTime(140 * pitch, v0); o.frequency.linearRampToValueAtTime(115 * pitch, v0 + dur);
  const og = C.createGain(); og.gain.value = voiced; o.connect(og); og.connect(mix);
  const ns = C.createBufferSource(); ns.buffer = A.noise; const ng = C.createGain(); ng.gain.value = 1; ns.connect(ng); ng.connect(mix);
  for (const [f, q, g] of [[310, 7, 1.2], [2250, 11, .9], [3050, 13, .5]]) { const bp = C.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = f; bp.Q.value = q; const gg = C.createGain(); gg.gain.value = g; mix.connect(bp); bp.connect(gg); gg.connect(env); }
  env.gain.setValueAtTime(0, v0); env.gain.linearRampToValueAtTime(vol * 1.6, v0 + .03); env.gain.setValueAtTime(vol * 1.6, v0 + dur - .05); env.gain.exponentialRampToValueAtTime(.0005, v0 + dur + .04);
  env.connect(out); o.start(v0); o.stop(v0 + dur + .06); ns.start(v0, Math.random()); ns.stop(v0 + dur + .06);
  nz(v0 + dur - .03, v0 + dur + .4, 'highpass', 4800, .7, vol * .75, .05, .28);       // s
};
// The meme chant is a spoken "Keys! Keys! Keys! (O Algo!)" with a metallic key rattle underneath.
// Use the browser's English text-to-speech voice for it; fall back to the synthesised voice.
A.voice = null;
A.ttsOK = () => {
  try {
    if (!('speechSynthesis' in window)) return false;
    if (!A.voice) { const vs = speechSynthesis.getVoices(); A.voice = vs.find(v => /en-US/i.test(v.lang) && /male|david|guy|mark|daniel/i.test(v.name)) || vs.find(v => /en-US/i.test(v.lang)) || vs.find(v => /^en/i.test(v.lang)) || null; }
    return !!A.voice;
  } catch (e) { return false; }
};
try { speechSynthesis.addEventListener('voiceschanged', () => { A.voice = null; A.ttsOK(); }); } catch (e) { }
// no text-to-speech voice any more: the Kies is the recording, or (if there is none) a key rattle with a breathy whisper
A.keysTTS = (vol = .6, n = 3, algo = false, deep = false, high = false) => {
  return false;
  try {
    if (speechSynthesis.speaking || speechSynthesis.pending) return true;   // still chanting: count as handled
    const u = new SpeechSynthesisUtterance(Array(n).fill('Keys!').join(' '));
    u.voice = A.voice; u.lang = A.voice.lang; u.volume = J.clamp(vol * (+J.set.vol || 0), 0, 1);
    u.pitch = high ? J.rnd(1.5, 2) : deep ? J.rnd(0, .25) : J.rnd(.35, .8); u.rate = J.rnd(1.05, 1.3);
    speechSynthesis.speak(u); return true;
  } catch (e) { return false; }
};
A.hush = () => { try { if (window.speechSynthesis) speechSynthesis.cancel(); } catch (e) { } };
A.kiesChant = (vol = .4, pan = 0, n = 3, pitch = 1) => {
  if (A.keysTTS(Math.min(1, vol * 1.6), n, Math.random() < .22, pitch < .8, pitch > 1.3)) { A.jingle(Math.min(.7, vol), pan); return; }
  for (let i = 0; i < n; i++) { const d = i * (.38 + Math.random() * .1); A.kies(vol * (1 - i * .08), pan + (Math.random() - .5) * .3, pitch * (.85 + Math.random() * .3), d); if (Math.random() < .5) A.kies(vol * .5, -pan, pitch * .55, d + .03, .7); }
};
// ambient bed
A.amb = null;
A.setAmb = (kind) => {
  if (!A.on) return; const C = A.ctx;
  if (A.amb) { const o = A.amb; o.g.gain.setTargetAtTime(0, C.currentTime, .6); setTimeout(() => o.nodes.forEach(n => { try { n.stop(); } catch (e) { } }), 3000); A.amb = null; }
  if (!kind) return;
  const g = C.createGain(); g.gain.value = 0; g.connect(A.master); g.gain.setTargetAtTime(1, C.currentTime, 1.5);
  const nodes = [];
  const cfg = {
    night: [[52, .03], [78, .015], 'grass', 600, .06], ship: [[48, .06], [72.5, .03], 'hum', 300, .08], station: [[41, .06], [61.7, .035], 'hum', 220, .1],
    europa: [[36, .05], [54, .02], 'wind', 500, .16], cave: [[33, .06], [49.5, .04], 'drip', 400, .09], armory: [[45, .06], [67, .03], 'hum', 260, .09], menu: [[44, .05], [65.9, .03], 'hum', 240, .06], space: [[30, .04], [45, .03], 'wind', 300, .05]
  }[kind] || [[45, .04], [67, .02], 'hum', 300, .06];
  for (const [f, v] of [cfg[0], cfg[1]]) {
    const o = C.createOscillator(), og = C.createGain(); o.type = 'sine'; o.frequency.value = f; og.gain.value = v;
    const lfo = C.createOscillator(), lg = C.createGain(); lfo.frequency.value = .07 + Math.random() * .1; lg.gain.value = v * .5; lfo.connect(lg); lg.connect(og.gain);
    o.connect(og); og.connect(g); o.start(); lfo.start(); nodes.push(o, lfo);
  }
  const s = C.createBufferSource(); s.buffer = A.brown; s.loop = true; const f = C.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = cfg[3];
  const ng = C.createGain(); ng.gain.value = cfg[4]; s.connect(f); f.connect(ng); ng.connect(g); s.start(); nodes.push(s);
  A.amb = { g, nodes, kind: cfg[2] };
};
A.tickAmb = (dt) => {
  if (!A.on || !A.amb) return;
  A._ambT = (A._ambT || 3) - dt;
  if (A._ambT > 0) return;
  A._ambT = 3 + Math.random() * 7;
  const k = A.amb.kind, pan = (Math.random() - .5) * 1.6;
  if (k === 'hum') { if (Math.random() < .5) A.tone(90 + Math.random() * 60, 1.4, 'triangle', .035, pan, 70, .3); else A.nz(1.2, .05, 900, 6, pan); }
  else if (k === 'drip') { A.tone(1800 + Math.random() * 900, .15, 'sine', .08, pan, 900); }
  else if (k === 'wind') A.nz(3, .06, 400 + Math.random() * 400, 3, pan);
  else if (k === 'grass') { A.tone(4200 + Math.random() * 600, .05, 'sine', .02, pan, null, .002); A.tone(4200, .05, 'sine', .02, pan, null, .002, .12); }
  if (Math.random() < .12) A.jingle(.04, pan);
};

/* ---------- sound v2: reverb space, the Keys voice, richer effects ---------- */
// shared room: a little saturation then a long dark reverb
A.space = () => {
  if (A._space) return A._space;
  const C = A.ctx, inG = C.createGain();
  const conv = C.createConvolver(), len = C.sampleRate * 2.6 | 0, ir = C.createBuffer(2, len, C.sampleRate);
  for (let ch = 0; ch < 2; ch++) { const d = ir.getChannelData(ch); let lp = 0; for (let i = 0; i < len; i++) { lp = lp * .6 + (Math.random() * 2 - 1) * .4; d[i] = lp * Math.pow(1 - i / len, 3.5); } }
  conv.buffer = ir;
  const wet = C.createGain(); wet.gain.value = .5; const dry = C.createGain(); dry.gain.value = .85;
  inG.connect(dry); inG.connect(conv); conv.connect(wet); dry.connect(A.master); wet.connect(A.master);
  return (A._space = inG);
};
A.drive = (amount = 3) => {
  const C = A.ctx, ws = C.createWaveShaper(), n = 1024, cur = new Float32Array(n);
  for (let i = 0; i < n; i++) { const x = i / (n - 1) * 2 - 1; cur[i] = Math.tanh(x * amount) / Math.tanh(amount); }
  ws.curve = cur; ws.oversample = '2x'; return ws;
};
// positional output: pan + (optionally) muffled through walls, into the reverb space
A.outAt = (vol, pan, muffled, wetOnly) => {
  const C = A.ctx, g = C.createGain(); g.gain.value = vol;
  const lp = C.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = muffled ? 750 : 12000;
  g.connect(lp);
  let last = lp;
  if (C.createStereoPanner) { const p = C.createStereoPanner(); p.pan.value = J.clamp(pan, -1, 1); lp.connect(p); last = p; }
  last.connect(A.space());
  return g;
};
const noiseSrc = (t, dur) => { const s = A.ctx.createBufferSource(); s.buffer = A.noise; s.loop = true; s.start(t, Math.random() * 1.5); s.stop(t + dur); return s; };
const envGain = (pts) => { const g = A.ctx.createGain(); g.gain.value = 0; for (const [tt, v, lin] of pts) { if (lin === 's') g.gain.setValueAtTime(v, tt); else g.gain.linearRampToValueAtTime(v, tt); } return g; };
// one spoken "keys" (/kiːz/): k-burst, an "ee" vowel through formant filters (F2 glides up out of the k), then a voiced z
A.keyWord = (out, t, f0, vol, style = 'voice') => {
  const C = A.ctx, whisper = style === 'whisper';
  const o = C.createOscillator(); o.type = 'sawtooth';
  o.frequency.setValueAtTime(f0 * 1.14, t + .03); o.frequency.linearRampToValueAtTime(f0, t + .13); o.frequency.linearRampToValueAtTime(f0 * .84, t + .42);
  const vib = C.createOscillator(); vib.frequency.value = 5 + Math.random() * 2.5; const vg = C.createGain(); vg.gain.value = f0 * .03; vib.connect(vg); vg.connect(o.frequency);
  const src = C.createGain();
  const vo = C.createGain(); vo.gain.value = whisper ? 0 : 1; o.connect(vo); vo.connect(src);
  const br = noiseSrc(t, .6), bg = C.createGain(); bg.gain.value = whisper ? 1.5 : .22; br.connect(bg); bg.connect(src);
  const vowel = envGain([[t + .03, 0, 's'], [t + .075, vol * 2], [t + .26, vol * 2], [t + .33, vol * .55], [t + .44, 0]]);
  [[280, 4.5, 1], [2250, 16, 1.6], [2950, 18, 1.1], [3600, 12, .6]].forEach(([f, q, g], i) => {
    const bp = C.createBiquadFilter(); bp.type = 'bandpass'; bp.Q.value = q;
    if (i === 1) { bp.frequency.setValueAtTime(1700, t + .03); bp.frequency.linearRampToValueAtTime(f, t + .1); } else bp.frequency.value = f;
    const gg = C.createGain(); gg.gain.value = g; src.connect(bp); bp.connect(gg); gg.connect(vowel);
  });
  vowel.connect(out);
  // k: a short velar burst
  const kb = noiseSrc(t, .08), kf = C.createBiquadFilter(); kf.type = 'bandpass'; kf.frequency.value = 2400 + Math.random() * 500; kf.Q.value = 1.3;
  const kg = envGain([[t, 0, 's'], [t + .004, vol * 2.4], [t + .03, vol * .5], [t + .06, 0]]); kb.connect(kf); kf.connect(kg); kg.connect(out);
  // z: hiss + low buzz underneath
  const zn = noiseSrc(t + .25, .3), zf = C.createBiquadFilter(); zf.type = 'highpass'; zf.frequency.value = 4300;
  const zg = envGain([[t + .27, 0, 's'], [t + .31, vol * 1.25], [t + .43, vol * 1.1], [t + .53, 0]]); zn.connect(zf); zf.connect(zg); zg.connect(out);
  if (!whisper) { const zl = C.createBiquadFilter(); zl.type = 'lowpass'; zl.frequency.value = 380; const zv = envGain([[t + .28, 0, 's'], [t + .32, vol * .9], [t + .5, 0]]); o.connect(zl); zl.connect(zv); zv.connect(out); }
  o.start(t); o.stop(t + .6); vib.start(t); vib.stop(t + .6);
};
// "Keys! Keys! Keys!", a choir of the same voice (normal, an octave down, a whisper), distorted, in a big room.
// Kept under its own name: it is the Keis' voice whenever the recording (audio/kies_audio.js) is not in the build.
A.kiesVoice = (vol = .4, pan = 0, n = 3, pitch = 1, muffled = false) => {
  if (!A.on || vol < .004) return;
  // the player's own Kies recording (Ayarlar → Kies sesi), if one was loaded
  if (A.userKiesRaw && !A.userKies && !A._dec) { A._dec = true; A.ctx.decodeAudioData(A.userKiesRaw.slice(0)).then(b => { A.userKies = b; }).catch(() => { A.userKiesRaw = null; }).finally(() => { A._dec = false; }); }
  if (A.userKies) {
    const C = A.ctx, now = C.currentTime, rate = J.clamp(pitch, .6, 1.6) * J.rnd(.94, 1.06);
    if (now < (A._ukUntil || 0) - A.userKies.duration * .35) return;
    const s = C.createBufferSource(); s.buffer = A.userKies; s.playbackRate.value = rate;
    s.connect(A.outAt(Math.min(1.3, vol * 2), pan, muffled)); s.start();
    A._ukUntil = now + A.userKies.duration / rate;
    A.jingle(Math.min(.5, vol * .6), pan);
    return;
  }
  const C = A.ctx, t0 = C.currentTime + .03;
  const style = J.pick(['shout', 'shout', 'choir', 'choir', 'whisper', 'radio']);
  const g = A.outAt(1, pan, muffled);
  const dr = A.drive(style === 'radio' ? 6 : style === 'shout' ? 3.5 : 2); dr.connect(g);
  let head = dr;
  if (style === 'radio') { const bp = C.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1500; bp.Q.value = .8; bp.connect(dr); head = bp; A.nz(.15, vol * .4, 2500, 1, pan); }
  const f0 = 108 * pitch * J.rnd(.92, 1.08);
  let t = t0;
  for (let i = 0; i < n; i++) {
    const last = i === n - 1, v = vol * (last ? 1.15 : 1);
    if (style !== 'whisper') A.keyWord(head, t, f0 * (last ? .9 : 1), v, 'voice');
    if (style === 'choir' || style === 'shout') A.keyWord(head, t + .012, f0 * .5, v * .75, 'voice');
    if (style === 'choir') A.keyWord(head, t + .025, f0 * 1.007, v * .45, 'voice');
    A.keyWord(head, t - .01, f0, v * (style === 'whisper' ? 1.3 : .5), 'whisper');
    t += .5 - i * .035 + Math.random() * .04;
  }
  A.jingle(Math.min(.6, vol * .7), pan);
};
// footsteps with variation per surface
A.step = (surf = 'metal', vol = .14) => {
  if (!A.on) return; const r = .85 + Math.random() * .3;
  if (surf === 'snow') { A.nz(.2, vol * 1.3, 700 * r, .6, 0, 'lowpass'); A.nz(.08, vol * .5, 3000 * r, 2, 0, 'bandpass', .03); }
  else if (surf === 'ice') { A.nz(.05, vol * .9, 3500 * r, 3); A.tone(1800 * r, .05, 'triangle', vol * .25); if (Math.random() < .08) A.iceCrack(vol * 1.5); }
  else if (surf === 'grass') { A.nz(.12, vol, 2200 * r, .8); A.nz(.08, vol * .4, 900, 1, 0, 'bandpass', .02); }
  else if (surf === 'concrete') { A.nz(.07, vol * 1.1, 600 * r, 1.4); A.tone(80 * r, .07, 'sine', vol * .6); }
  else { A.nz(.05, vol, 1400 * r, 2); A.tone((140 + Math.random() * 40) * r, .09, 'triangle', vol * .55); if (Math.random() < .25) A.tone(620 * r, .12, 'sine', vol * .12, 0, 540); }
};
A.iceCrack = (vol = .3, pan = 0) => { A.nz(.06, vol, 5000, 1, pan, 'highpass'); A.nz(.5, vol * .5, 300, 3, pan, 'bandpass', .03); A.tone(90, .6, 'sine', vol * .4, pan, 50, .01, .02); };
A.enemyStep = (type, v, pan) => {
  if (type === 'kilit') { A.tone(55, .25, 'sine', .5 * v, pan, 38); A.nz(.12, .4 * v, 400, 1, pan, 'lowpass'); A.tone(1300, .15, 'square', .06 * v, pan, 900, .002, .05); }
  else if (type === 'kucuk') A.tone(3200 + Math.random() * 1600, .08, 'sine', .14 * v, pan, null, .002);
  else { const f = 2300 + Math.random() * 900; A.tone(f, .09, 'square', .1 * v, pan, f * .8, .001); A.tone(f * 1.33, .06, 'sine', .12 * v, pan, null, .001, .02); A.nz(.06, .4 * v, 500, 1.5, pan); A.tone(90 + Math.random() * 30, .1, 'sine', .25 * v, pan, 60); }
};
A.breath = (vol = .1, fast = false) => { A.nz(fast ? .35 : .6, vol, 900, .8, 0, 'bandpass'); A.nz(fast ? .3 : .5, vol * .8, 600, .8, 0, 'bandpass', fast ? .4 : .75); };
// a much larger pool of ambient events per place, all in the reverb room
A.tickAmb = (dt) => {
  if (!A.on || !A.amb) return;
  A._ambT = (A._ambT || 3) - dt;
  if (A._ambT > 0) return;
  A._ambT = 2.5 + Math.random() * 6;
  const k = A.amb.kind, pan = (Math.random() - .5) * 1.6, C = A.ctx, t = C.currentTime;
  const roomTone = (f, f2, dur, vol, type = 'sawtooth', lp = 500) => { const o = C.createOscillator(); o.type = type; o.frequency.setValueAtTime(f, t); o.frequency.linearRampToValueAtTime(f2, t + dur); const fl = C.createBiquadFilter(); fl.type = 'lowpass'; fl.frequency.value = lp; const g = envGain([[t, 0, 's'], [t + dur * .3, vol], [t + dur, 0]]); o.connect(fl); fl.connect(g); g.connect(A.outAt(1, pan, false)); o.start(t); o.stop(t + dur + .05); };
  const pick = (arr) => arr[Math.random() * arr.length | 0];
  const ev = {
    creak: () => roomTone(70 + Math.random() * 40, 50 + Math.random() * 60, 1.6, .05),
    groan: () => roomTone(45, 32, 2.8, .07, 'sawtooth', 220),
    bang: () => { A.tone(60, .6, 'sine', .12, pan, 35); A.nz(.4, .1, 300, 1, pan, 'lowpass'); },
    knocks: () => { for (let i = 0; i < 3; i++) A.tone(110, .12, 'sine', .07, pan, 80, .002, i * .32); },
    vent: () => A.nz(2.4, .05, 260, 1.5, pan, 'lowpass', 0, A.brown),
    buzz: () => { A.tone(120, .5, 'square', .012, pan); A.tone(240, .5, 'square', .008, pan); },
    radio: () => { A.nz(.4, .04, 2500, 2, pan); A.tone(1200, .05, 'square', .02, pan, null, .002, .35); },
    farsteps: () => { for (let i = 0; i < 4; i++) setTimeout(() => A.enemyStep('keis', .35, pan), i * 520); },
    farkeys: () => A.kiesChant(.07, pan, 2, J.rnd(.7, 1.2), true),
    drip: () => { A.tone(1600 + Math.random() * 1200, .12, 'sine', .07, pan, 800); A.tone(900, .25, 'sine', .02, pan, 500, .01, .05); },
    crack: () => A.iceCrack(.22, pan),
    gust: () => A.nz(3.5, .09, 300 + Math.random() * 500, 2.5, pan),
    whistle: () => A.tone(700 + Math.random() * 500, 2.5, 'sine', .015, pan, 500 + Math.random() * 300, .8),
    cricket: () => { for (let i = 0; i < 3; i++) A.tone(4300 + Math.random() * 300, .04, 'sine', .02, pan, null, .002, i * .11); },
    hum: () => roomTone(58, 58, 3, .03, 'triangle', 300),
    clank: () => { A.tone(420, .4, 'triangle', .04, pan, 380); A.tone(667, .3, 'triangle', .025, pan, 600, .002, .02); },
    owl: () => { A.tone(380, .35, 'sine', .03, pan, 340, .05); A.tone(380, .5, 'sine', .03, pan, 320, .05, .45); }
  };
  const pools = {
    hum: (J.G && J.G.L && J.G.L.def && J.G.L.def.quiet) ? ['creak', 'creak', 'groan', 'vent', 'vent', 'buzz', 'radio', 'clank', 'hum', 'hum'] : ['creak', 'creak', 'groan', 'bang', 'knocks', 'vent', 'buzz', 'radio', 'farsteps', 'farkeys', 'clank', 'hum'],
    drip: ['drip', 'drip', 'drip', 'crack', 'crack', 'groan', 'farkeys', 'whistle'],
    wind: ['gust', 'gust', 'crack', 'groan', 'whistle', 'farkeys'],
    grass: ['cricket', 'cricket', 'cricket', 'owl', 'clank', 'hum', 'farkeys']
  };
  ev[pick(pools[k] || pools.hum)]();
};

/* ---------- Room Tone sound ---------- */
// the Kies signature: the player's recording (audio/kies_audio.js), decoded once, played through metal, glass, vents or a radio
J.KIES_SEG = { A: [.05, 1.8], B: [2.2, 2.4], FULL: [0, 4.76] };
J.loadKies = () => {
  if (A.kiesBuf || A._kiesLoading || !A.ctx) return;
  let bin = null;
  if (window.KIES_B64) { const s = atob(window.KIES_B64); bin = new Uint8Array(s.length); for (let i = 0; i < s.length; i++) bin[i] = s.charCodeAt(i); bin = bin.buffer; }
  else if (A.userKiesRaw) bin = A.userKiesRaw.slice(0);
  if (!bin) return;
  A._kiesLoading = true;
  A.ctx.decodeAudioData(bin).then(b => { A.kiesBuf = b; }).catch(() => { }).finally(() => { A._kiesLoading = false; });
};
A.chain = (kind, out) => {
  const C = A.ctx, nodes = [];
  const bq = (type, f, q) => { const n = C.createBiquadFilter(); n.type = type; n.frequency.value = f; if (q) n.Q.value = q; nodes.push(n); return n; };
  let head, tail;
  if (kind === 'metal' || kind === 'vent') {
    const bp = bq('bandpass', kind === 'vent' ? 800 : 1150, 1.2), dl = C.createDelay(.1), fb = C.createGain(), lp = bq('lowpass', kind === 'vent' ? 1200 : 3400);
    dl.delayTime.value = kind === 'vent' ? .011 : .0068; fb.gain.value = .55;
    bp.connect(lp); bp.connect(dl); dl.connect(fb); fb.connect(dl); dl.connect(lp);
    head = bp; tail = lp;
    if (kind === 'vent') { const ec = C.createDelay(.3), eg = C.createGain(); ec.delayTime.value = .09; eg.gain.value = .35; lp.connect(ec); ec.connect(eg); eg.connect(out); }
  } else if (kind === 'glass') { const hp = bq('highpass', 260), lp = bq('lowpass', 1500); hp.connect(lp); head = hp; tail = lp; }
  else if (kind === 'radio') { const hp = bq('highpass', 420), lp = bq('lowpass', 2700), dr = A.drive(3); hp.connect(lp); lp.connect(dr); head = hp; tail = dr; }
  else { const g = C.createGain(); head = tail = g; }
  tail.connect(out);
  return head;
};
// o: { seg:'A'|'B'|'FULL', vol, pan, x, z, range, filter, rate, muffled, dry }
A.kies = (o = {}, pan2, pitch2, delay2) => {
  if (typeof o === 'number') o = { vol: o, pan: pan2, rate: J.clamp(pitch2 || 1, .6, 1.6), delay: delay2, seg: Math.random() < .5 ? 'A' : 'B' };
  if (!A.on) return null;
  J.loadKies();
  const C = A.ctx;
  let vol = o.vol === undefined ? .6 : o.vol, pan = o.pan || 0;
  if (o.x !== undefined) { const r = A.at(o.x, o.z, o.range || 22); vol *= Math.max(.04, r[0]); pan = r[1]; }
  if (!A.kiesBuf) {   // the recording is still decoding: stay quiet; with no recording at all, a synthesised fallback
    if (!window.KIES_B64) A.kiesVoice(vol * .8, pan, o.seg === 'B' ? 2 : 3, o.rate || 1, o.muffled); return null;
  }
  const seg = J.KIES_SEG[o.seg || 'A'];
  const out = o.dry ? A.out(vol, pan) : A.outAt(vol, pan, o.muffled);
  const head = A.chain(o.filter || 'none', out);
  const s = C.createBufferSource(); s.buffer = A.kiesBuf; s.playbackRate.value = o.rate || 1;
  s.connect(head); s.start(C.currentTime + (o.delay || 0), seg[0], seg[1]);
  if (o.filter === 'radio') A.nz(seg[1] / (o.rate || 1), vol * .12, 3000, .5, pan, 'highpass');
  J.ui.scope(pan, o.label);
  return s;
};
A.kiesChantSynth = (vol = .4, pan = 0, n = 3, pitch = 1, muffled = false) => A.kiesVoice(vol, pan, n, pitch, muffled);
A.kiesChant = (vol, pan, n, pitch, muffled) => A.kies({ vol, pan, seg: n > 2 ? 'A' : 'B', rate: J.clamp(pitch || 1, .7, 1.4), muffled, filter: muffled ? 'metal' : 'none' });
// the score: two unequal notes rubbed out of the bent stool's hinge
A.hinge = (vol = .25, reverse = false, pan = 0, delay = 0) => {
  if (!A.on) return; const C = A.ctx, t0 = C.currentTime + delay;
  const notes = reverse ? [[560, 500], [780, 700]] : [[780, 700], [560, 500]];
  notes.forEach(([f0, f1], i) => {
    const t = t0 + i * .42, o = C.createOscillator(), bp = C.createBiquadFilter(), g = C.createGain(), lfo = C.createOscillator(), lg = C.createGain();
    o.type = 'sawtooth'; o.frequency.setValueAtTime(f0, t); o.frequency.linearRampToValueAtTime(f1, t + .32);
    lfo.frequency.value = 23 + i * 6; lg.gain.value = f0 * .025; lfo.connect(lg); lg.connect(o.frequency);
    bp.type = 'bandpass'; bp.frequency.value = f0 * 1.6; bp.Q.value = 3;
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol * .5, t + .05); g.gain.linearRampToValueAtTime(vol * .35, t + .25); g.gain.linearRampToValueAtTime(0, t + .36);
    o.connect(bp); bp.connect(g); g.connect(A.outAt(1, pan, false)); o.start(t); o.stop(t + .4); lfo.start(t); lfo.stop(t + .4);
  });
};
A.playBuf = (buf, o = {}) => {
  if (!A.on || !buf) return null; const C = A.ctx, s = C.createBufferSource(); s.buffer = buf;
  const g = o.dry ? A.out(o.vol === undefined ? .9 : o.vol, o.pan || 0) : A.outAt(o.vol === undefined ? .9 : o.vol, o.pan || 0, o.muffled);
  s.connect(o.filter ? A.chain(o.filter, g) : g); s.start(C.currentTime + (o.delay || 0)); if (o.onend) s.onended = o.onend; return s;
};
// small sounds of the ship
A.spoon = (vol = .25, pan = 0, far) => { const f = 2500 + Math.random() * 200; A.tone(f, far ? .15 : .28, 'sine', vol * (far ? .35 : 1), pan, f * .99, .002); A.tone(f * 1.52, .14, 'sine', vol * .4 * (far ? .3 : 1), pan, null, .002); };
A.clip = (vol = .3, pan = 0) => { A.nz(.03, vol, 3200, 2, pan); A.tone(1400, .05, 'square', vol * .2, pan); };
A.switchK = (vol = .25) => { A.nz(.02, vol, 2000, 2); A.tone(300, .04, 'square', vol * .3); };
A.pencilSnap = () => { A.nz(.04, .4, 4200, 3); A.tone(1800, .05, 'triangle', .12, 0, 600); };
A.sneeze = (vol = .4) => { A.nz(.35, vol * .5, 1500, 1, 0, 'bandpass'); A.nz(.18, vol, 2600, 1.4, 0, 'bandpass', .38); };
A.laugh = (vol = .25) => { for (let p = 0; p < 5; p++) for (let i = 0; i < 4; i++) { const f = 160 + p * 40 + Math.random() * 30; A.tone(f, .1, 'sawtooth', vol * .08, (p - 2) * .3, f * .9, .01, p * .07 + i * .16); A.nz(.08, vol * .05, 900 + p * 200, 2, (p - 2) * .3, 'bandpass', p * .07 + i * .16); } };
A.plug = (vol = .35) => { A.tone(900, .04, 'square', vol * .3); A.nz(.05, vol, 1800, 2, 0, 'bandpass', .02); A.tone(140, .08, 'sine', vol * .5, 0, null, .002, .03); };
A.knuckle = (vol = .3, pan = 0, n = 2) => { for (let i = 0; i < n; i++) { A.tone(180, .1, 'sine', vol, pan, 120, .002, i * .22); A.nz(.05, vol * .5, 900, 2, pan, 'bandpass', i * .22); } };
A.burst = (vol = .5, pan = 0) => { for (let i = 0; i < 4; i++) { A.nz(.07, vol, 1200, .7, pan, 'lowpass', i * .11); A.tone(120, .06, 'square', vol * .4, pan, 60, .002, i * .11); } };
A.gloveSlide = (vol = .2) => A.nz(2.4, vol, 900, 4, 0, 'bandpass');
A.blind = (vol = .15) => { A.nz(.06, vol, 1400, 2); A.nz(.05, vol * .7, 1100, 2, 0, 'bandpass', .18); };
A.carrier = (dur = 3, vol = .12) => A.nz(dur, vol, 2600, .6, 0, 'bandpass');
A.loopOn = (kind, vol = .1) => {   // returns a stop function
  if (!A.on) return () => { }; const C = A.ctx, g = C.createGain(); g.gain.value = 0; g.gain.setTargetAtTime(vol, C.currentTime, .3); g.connect(A.master);
  const nodes = [];
  if (kind === 'bass' || kind === 'motor' || kind === 'hum') {
    const f = kind === 'bass' ? 32 : kind === 'motor' ? 58 : 50;
    for (const m of [1, 2.02]) { const o = C.createOscillator(); o.type = kind === 'motor' ? 'sawtooth' : 'sine'; o.frequency.value = f * m; const og = C.createGain(); og.gain.value = m === 1 ? 1 : .3; const lp = C.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = kind === 'motor' ? 300 : 120; o.connect(lp); lp.connect(og); og.connect(g); o.start(); nodes.push(o); }
  } else {
    const s = C.createBufferSource(); s.buffer = A.noise; s.loop = true; const f = C.createBiquadFilter();
    f.type = kind === 'fan' ? 'bandpass' : 'highpass'; f.frequency.value = kind === 'fan' ? 420 : 2800; f.Q.value = .8; s.connect(f); f.connect(g); s.start(); nodes.push(s);
    if (kind === 'fan') { const o = C.createOscillator(); o.frequency.value = 118; const og = C.createGain(); og.gain.value = .25; o.connect(og); og.connect(g); o.start(); nodes.push(o); }
  }
  return () => { g.gain.setTargetAtTime(0, C.currentTime, .2); setTimeout(() => nodes.forEach(n => { try { n.stop(); } catch (e) { } }), 900); };
};
// the eight-second breakfast take, two microphone positions. Rendered once, deterministically: the same take every time.
J.TAKE_CAPTIONS = {
  TABLE: ['0.0 sandalye yerleşiyor', '1.2 / 1.6 kaşık iki kez vuruyor', '2.5 alçak motor', '4.0 tutulan sessiz bir nefes', '5.3 menteşe, ikinci gıcırtı daha pes', '6.4 altı yumuşak kıyafet hışırtısı'],
  WINDOW: ['0.4 Forrest\'ın kolundaki fermuar, yakın', 'pencere fanı, yakın', 'uzakta kaşık vuruşları', '4.0 Joe\'nun bastırdığı nefes, menteşeden net', 'sesler uzakta']
};
J.TAKE_CAPTIONS_EN = {
  TABLE: ['0.0 chair settling', '1.2 / 1.6 spoon taps', '2.5 low motor', '4.0 a quiet held inhale', '5.3 hinge, second squeak lower', '6.4 six soft clothing movements'],
  WINDOW: ['0.4 Forrest\'s sleeve zip, close', 'window fan, close', 'spoon taps, distant', '4.0 Joe\'s suppressed inhale, clearer than the hinge', 'voices far away']
};
J.renderTakes = async () => {
  if (J.takes) return J.takes;
  const sr = 44100, len = 8 * sr, out = {};
  for (const mic of ['TABLE', 'WINDOW']) {
    let C; try { C = new OfflineAudioContext(2, len, sr); } catch (e) { return null; }
    const rnd = J.seed(808), nb = C.createBuffer(1, sr * 2, sr), nd = nb.getChannelData(0); for (let i = 0; i < nd.length; i++) nd[i] = rnd() * 2 - 1;
    const near = mic === 'TABLE', master = C.createGain(); master.gain.value = .9; master.connect(C.destination);
    const noise = (t, dur, vol, type, f, q, pan = 0) => { const s = C.createBufferSource(); s.buffer = nb; s.loop = true; const fl = C.createBiquadFilter(); fl.type = type; fl.frequency.value = f; fl.Q.value = q || 1; const g = C.createGain(); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + Math.min(.05, dur / 3)); g.gain.linearRampToValueAtTime(0, t + dur); const p = C.createStereoPanner(); p.pan.value = pan; s.connect(fl); fl.connect(g); g.connect(p); p.connect(master); s.start(t, (t * 7.3) % 1.5); s.stop(t + dur + .02); };
    const tone = (t, dur, vol, type, f0, f1, pan = 0) => { const o = C.createOscillator(); o.type = type; o.frequency.setValueAtTime(f0, t); if (f1) o.frequency.linearRampToValueAtTime(f1, t + dur); const g = C.createGain(); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + .005); g.gain.exponentialRampToValueAtTime(.0005, t + dur); const p = C.createStereoPanner(); p.pan.value = pan; o.connect(g); g.connect(p); p.connect(master); o.start(t); o.stop(t + dur + .02); };
    noise(0, 8, near ? .025 : .02, 'lowpass', 300, .7);                                   // room tone
    if (!near) { noise(0, 8, .09, 'bandpass', 420, .9, .5); tone(0, 8, .03, 'sine', 118, 118, .5); }   // window fan, close
    noise(0, .45, near ? .16 : .05, 'lowpass', 280, 1, -.2); tone(0, .4, near ? .12 : .04, 'triangle', 120, 88, -.2);   // chair settling
    if (!near) { for (let i = 0; i < 9; i++) noise(.4 + i * .035, .03, .12, 'highpass', 3500, 1, .3); }             // sleeve zip
    for (const ts of [1.2, 1.6]) { tone(ts, near ? .3 : .15, near ? .22 : .06, 'sine', 2600, 2580); tone(ts, .14, near ? .08 : .02, 'sine', 3950); }   // spoon on the rim
    const m = C.createOscillator(), mg = C.createGain(), ml = C.createBiquadFilter(); m.type = 'sawtooth'; m.frequency.value = 58; ml.type = 'lowpass'; ml.frequency.value = 260; mg.gain.setValueAtTime(0, 2.5); mg.gain.linearRampToValueAtTime(near ? .05 : .025, 2.7); mg.gain.setValueAtTime(near ? .05 : .025, 7.2); mg.gain.linearRampToValueAtTime(0, 7.4); m.connect(ml); ml.connect(mg); mg.connect(master); m.start(2.5); m.stop(7.5);   // low motor
    noise(4.0, 1.1, near ? .05 : .09, 'bandpass', 1500, 1.2, -.1);                          // held inhale (clearer at the window)
    for (const [ts, f0, f1] of [[5.3, 780, 700], [5.72, 560, 500]]) { const o = C.createOscillator(), b = C.createBiquadFilter(), g = C.createGain(); o.type = 'sawtooth'; o.frequency.setValueAtTime(f0, ts); o.frequency.linearRampToValueAtTime(f1, ts + .3); b.type = 'bandpass'; b.frequency.value = f0 * 1.6; b.Q.value = 3; g.gain.setValueAtTime(0, ts); g.gain.linearRampToValueAtTime(near ? .2 : .07, ts + .05); g.gain.linearRampToValueAtTime(0, ts + .34); o.connect(b); b.connect(g); g.connect(master); o.start(ts); o.stop(ts + .36); }   // the stool's hinge
    for (let i = 0; i < 6; i++) noise(6.4 + i * .23, .18, near ? .06 : .02, 'lowpass', 1100, .8, (i - 2.5) * .22);   // six soft clothing movements
    if (!near) noise(2.0, 4.5, .012, 'bandpass', 700, 3, -.4);                            // voices, far away
    out[mic] = await C.startRendering();
  }
  return (J.takes = out);
};

/* ---------- UI helpers ---------- */
const $ = J.$ = (id) => document.getElementById(id);
J.ui = {};
J.ui.subs = [];
J.CH = { COMMON: ['COMMON', 'ORTAK'], NEAR: ['NEAR', 'YAKIN'], CABIN: ['CABIN', 'KABİN'], GROUND: ['GROUND', 'YER'], PRIVATE: ['PRIVATE', 'ÖZEL'], TAPE: ['TAPE', 'KASET'], SUIT: ['SUIT', 'KIYAFET'], PA: ['PA', 'HOPARLÖR'], ROOM: ['', ''] };
J.readTime = (text) => (String(text).length * .078 + 1.4) * (+J.set.textSpd || 1);
/* ---------- voices: every speaker blips in their own voice while the line types out ---------- */
// f: base pitch (Hz), w: waveform, cps: letters per second, v: pitch wobble, vol: loudness, low: a second voice an octave down (weight)
J.VOICES = {
  case: { f: 165, w: 'sawtooth', cps: 30, v: .06, vol: .14, low: .3 },
  forrest: { f: 112, w: 'triangle', cps: 24, v: .04, vol: .11, low: .35 },
  darren: { f: 178, w: 'square', cps: 32, v: .08, vol: .06 },
  joe: { f: 124, w: 'sawtooth', cps: 27, v: .05, vol: .05, low: .25 },
  mateo: { f: 205, w: 'triangle', cps: 37, v: .1, vol: .1 },
  parappa: { f: 262, w: 'sine', cps: 35, v: .12, vol: .13 },
  nick: { f: 190, w: 'triangle', cps: 31, v: .07, vol: .1 },
  mum: { f: 300, w: 'sine', cps: 26, v: .05, vol: .12 },
  radio: { f: 230, w: 'square', cps: 34, v: .03, vol: .045 },          // control rooms, loudspeakers, soldiers
  machine: { f: 520, w: 'square', cps: 44, v: 0, vol: .035 },          // simulator, recorders
  strange: { f: 70, w: 'sawtooth', cps: 18, v: .3, vol: .06, low: .5 }, // ??? and the like
  narrator: { f: 95, w: 'triangle', cps: 38, v: .02, vol: .035 }
};
J.voiceOf = (who) => {
  const n = String(who || '').toLocaleLowerCase('tr').replace(/[^a-zçğıöşü?]+/g, ' ').trim();
  if (!n) return J.VOICES.narrator;
  if (/^\?+$/.test(n.replace(/ /g, ''))) return J.VOICES.strange;
  for (const k of ['case', 'forrest', 'darren', 'joe', 'mateo', 'parappa', 'nick']) if (n.startsWith(k)) return J.VOICES[k];
  if (n.startsWith('pip')) return J.VOICES.parappa;
  if (/^(mum|anne)/.test(n)) return J.VOICES.mum;
  if (/simülatör|kayıt|kamera|bilgisayar|computer|system|sistem/.test(n)) return J.VOICES.machine;
  if (/kontrol|control|ctl|hoparlör|houston|doktor|soldier|asker|chief|şef|pa\b|capcom/.test(n)) return J.VOICES.radio;
  let h = 0; for (const c of n) h = (h * 31 + c.charCodeAt(0)) % 997;   // anyone else: a steady voice from their name
  return { f: 140 + h % 120, w: ['square', 'triangle'][h % 2], cps: 28 + h % 9, v: .06, vol: .08 };
};
// how a line is said, read from the line itself: shouting, asking, trailing off, stammering, whispering
J.moodOf = (text) => {
  const t = String(text), letters = t.replace(/[^A-Za-zÇĞİÖŞÜçğıöşü]/g, ''), caps = letters.replace(/[^A-ZÇĞİÖŞÜ]/g, '').length;
  const m = { spd: 1, pitch: 1, vol: 1, end: 1, pause: 1 };
  const bang = (t.match(/!/g) || []).length;
  if (bang || (letters.length > 6 && caps / letters.length > .6)) { m.spd = 1.3 + Math.min(bang, 3) * .05; m.pitch = 1.07; m.vol = 1.45; m.pause = .7; m.mood = 'shout'; }
  if (/(\.\.\.|…)/.test(t)) { m.spd *= .72; m.pitch *= .93; m.vol *= .75; m.pause *= 1.8; m.mood = m.mood || 'trail'; }
  if (/\b(\w+)[,\s-]+\1\b/i.test(t) || /\b\w-\w/.test(t)) { m.spd *= 1.12; m.shake = .1; m.mood = m.mood || 'scared'; }
  if (/\?\s*$/.test(t)) m.end = 1.18;
  if (/^\(.*\)$/.test(t.trim())) { m.vol *= .5; m.spd *= .85; m.mood = 'whisper'; }
  return m;
};
J.ui.blip = (vo, md, ch, last) => {
  const A = J.A; if (!A || !A.on || G_ff()) return;
  const code = ch.toLocaleLowerCase('tr').charCodeAt(0);
  let f = vo.f * md.pitch * (1 + ((code * 37) % 11 - 5) / 50 * (vo.v * 8 + (md.shake || 0) * 6));
  if (last) f *= md.end;
  const vol = vo.vol * md.vol * (+J.set.blip === 0 ? 0 : 1); if (!vol) return;
  A.tone(f, .045, vo.w, vol, 0, last && md.end > 1 ? f * md.end : null, .003);
  if (vo.low) A.tone(f / 2, .05, 'sine', vol * vo.low * 1.6, 0, null, .003);
};
const G_ff = () => !!(J.G && J.G.ff);
/* ---------- the interact prompt and its markers, drawn in pixels ----------
   The look of the yellow key cap (a yellow key, the action beside it, a thin yellow frame) and the yellow ring over
   things you can use, but drawn at half size and shown twice as big with hard pixels, so they sit in the 270p picture.
   #prompt keeps the text for the game; the letters on the key and in the ring are hand-set pixels. */
const PX5 = { E: ['#####', '#....', '#....', '####.', '#....', '#....', '#####'], A: ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'], B: ['####.', '#...#', '#...#', '####.', '#...#', '#...#', '####.'], X: ['#...#', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '#...#'], Y: ['#...#', '#...#', '.#.#.', '..#..', '..#..', '..#..', '..#..'] };
const PX3 = { E: ['###', '#..', '##.', '#..', '###'], A: ['.#.', '#.#', '###', '#.#', '#.#'], B: ['##.', '#.#', '##.', '#.#', '##.'], X: ['#.#', '#.#', '.#.', '#.#', '#.#'], Y: ['#.#', '#.#', '.#.', '.#.', '.#.'] };
const bits = (x, bm, ox, oy) => bm.forEach((row, r) => { for (let i = 0; i < row.length; i++) if (row[i] === '#') x.fillRect(ox + i, oy + r, 1, 1); });
const RING = ['...#####...', '..#.....#..', '.#.......#.', '#.........#', '#.........#', '#.........#', '#.........#', '#.........#', '.#.......#.', '..#.....#..', '...#####...'];
const tagCache = {};
J.tagSkin = (key) => {
  key = key || 'E'; const box = document.getElementById('tags'); if (!box || box._key === key) return; box._key = key;
  let url = tagCache[key];
  if (!url) {
    const c = document.createElement('canvas'); c.width = c.height = 11; const x = c.getContext('2d');
    x.fillStyle = 'rgba(0,0,0,.62)'; RING.forEach((row, r) => { const a = row.indexOf('#'), b = row.lastIndexOf('#'); if (b - a > 1) x.fillRect(a + 1, r, b - a - 1, 1); });
    x.fillStyle = '#f2c94c'; bits(x, RING, 0, 0);
    const bm = PX3[key.toUpperCase()];
    if (bm) bits(x, bm, 4, 3); else { x.font = '8px VT323, monospace'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(key, 5.5, 6); }
    url = tagCache[key] = c.toDataURL();
  }
  box.style.setProperty('--tag', `url(${url})`);
};
(() => {
  const src = document.getElementById('prompt'), cv = document.getElementById('promptPx'); if (!src || !cv) return;
  const draw = () => {
    const kb = src.querySelector('kbd'), sp = src.querySelector('span');
    const label = sp ? sp.textContent : src.textContent, key = kb && !document.body.classList.contains('tc') ? kb.textContent : '';
    if (!label) { cv.classList.add('off'); return; }
    const k = document.body.classList.contains('tv') && innerWidth >= 1600 ? 3 : 2, fs = 11, x = cv.getContext('2d');
    x.font = fs + 'px VT323, monospace'; const tw = Math.ceil(x.measureText(label).width);
    const capW = key ? 13 : 0, gap = key ? 5 : 0, padL = key ? 3 : 7, h = 17, w = padL + capW + gap + tw + 7;
    cv.width = w; cv.height = h;
    x.fillStyle = 'rgba(0,0,0,.66)'; if (key) x.fillRect(1, 1, w - 2, h - 2); else x.fillRect(0, 0, w, h);
    if (key) x.fillStyle = 'rgba(242,201,76,.4)', x.fillRect(1, 0, w - 2, 1), x.fillRect(1, h - 1, w - 2, 1), x.fillRect(0, 1, 1, h - 2), x.fillRect(w - 1, 1, 1, h - 2);
    if (key) {
      const cx = padL, cy = 2;
      x.fillStyle = '#8a6d14'; x.fillRect(cx + 1, cy + 12, 11, 1);
      x.fillStyle = '#f2c94c'; x.fillRect(cx + 1, cy, 11, 12); x.fillRect(cx, cy + 1, 13, 10);
      x.fillStyle = '#141004'; const bm = PX5[key.toUpperCase()];
      if (bm) bits(x, bm, cx + 4, cy + 2);
      else { x.font = '11px VT323, monospace'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(key, cx + 6.5, cy + 6.5); x.textAlign = 'left'; }
    }
    x.font = fs + 'px VT323, monospace'; x.textBaseline = 'middle'; x.textAlign = 'left';
    const tx0 = padL + capW + gap;
    x.fillStyle = '#000'; x.fillText(label, tx0, h / 2 + 1.5);
    x.fillStyle = '#f4eedb'; x.fillText(label, tx0, h / 2 + .5);
    cv.style.width = w * k + 'px'; cv.style.height = h * k + 'px'; cv.classList.remove('off');
  };
  new MutationObserver(draw).observe(src, { childList: true, characterData: true, subtree: true });
  J.promptRedraw = draw;
  addEventListener('resize', draw); if (document.fonts) document.fonts.ready.then(draw);
})();
// the interact prompt: a yellow key cap and the action, written only when it changes
J.ui.prompt = (key, label) => {
  const el = document.getElementById('prompt'); if (!el) return;
  label = label ? String(label) : ''; if (label && J.trEN) label = J.trEN(label);
  const sig = key + '|' + label; if (el._sig === sig && (label ? el.firstChild : !el.firstChild)) return; el._sig = sig;
  el.textContent = '';
  if (!label) return;
  if (key) { const k = document.createElement('kbd'); k.textContent = key; el.appendChild(k); }
  const t = document.createElement('span'); t.textContent = label; el.appendChild(t);
};
J.ui.say = (who, text, dur, ch) => {
  // translate the whole line before it is typed: translating the half-typed text on screen showed Turkish first, then English
  text = J.trEN ? J.trEN(String(text)) : String(text);
  const vo = J.voiceOf(who); if (who && J.trEN) who = J.trEN(String(who));
  const md = J.moodOf(text), cps = vo.cps * md.spd / Math.max(.5, +J.set.textSpd || 1);
  // time to type the line out (punctuation holds the voice a moment), then time to read it
  let type = 0; for (const c of text) type += /[.!?…]/.test(c) ? .22 * md.pause : /[,;:—]/.test(c) ? .12 * md.pause : 1 / cps;
  const read = Math.max(1.1, text.length * .028) * (+J.set.textSpd || 1);
  dur = Math.max(dur || 0, type + read);
  const s = { who, text, t: dur, ch, shown: 0, acc: 0, cps, md, vo, n: 0 };
  if (G_ff()) { s.shown = text.length; s.t = .05; }
  J.ui.subs.push(s);
  if (J.ui.subs.length > 3) J.ui.subs.shift();
  J.ui.drawSubs();
  if (who && J.A.on && ch && ch !== 'ROOM' && ch !== 'NEAR' && !G_ff()) J.A.radio();
  return s;
};
// one step of typing for every line still being written
J.ui.typeTick = (dt) => {
  let ch = false;
  for (const s of J.ui.subs) {
    if (s.shown >= s.text.length) continue;
    s.acc += s.fast ? Math.max(dt * 80, .6) : dt;
    while (s.shown < s.text.length) {
      const c = s.text[s.shown], need = /[.!?…]/.test(c) ? .22 * s.md.pause : /[,;:—]/.test(c) ? .12 * s.md.pause : 1 / s.cps;
      if (s.acc < need) break;
      s.acc -= need; s.shown++; ch = true;
      if (!s.fast && /[A-Za-z0-9ÇĞİÖŞÜçğıöşü]/.test(c) && (s.n++ % (s.md.mood === 'shout' ? 1 : 2) === 0)) J.ui.blip(s.vo, s.md, c, s.shown >= s.text.replace(/[^A-Za-z0-9ÇĞİÖŞÜçğıöşü]+$/, '').length);
    }
    // a tapped line that has finished typing stays only long enough to read
    if (s.fast && s.shown >= s.text.length) { const r = Math.max(.6, s.text.length * .012); s.t = Math.min(s.t, r); if (s.timer) s.timer.t = Math.min(s.timer.t, r); }
  }
  if (ch) J.ui.drawSubs();
};
// skip: finish typing the newest line; if it is already written, end it (and anything waiting on it)
J.ui.skipLine = () => {
  const s = J.ui.subs[J.ui.subs.length - 1]; if (!s) return false;
  if (s.shown < s.text.length) { s.shown = s.text.length; const r = Math.max(.9, s.text.length * .02); s.t = Math.min(s.t, r); if (s.timer) s.timer.t = Math.min(s.timer.t, r); }
  else { s.t = 0; if (s.timer) s.timer.t = 0; }
  J.ui.drawSubs(); return true;
};
J.ui.drawSubs = () => {
  const box = $('sub'); if (!J.set.subs) { box.innerHTML = ''; return; }
  box.innerHTML = '';
  for (const s of J.ui.subs) {
    const d = document.createElement('div');
    if (s.ch && J.CH[s.ch] && J.CH[s.ch][0]) { const c = document.createElement('em'); c.textContent = '[' + J.tx(...J.CH[s.ch]) + '] '; d.appendChild(c); }
    if (s.who) { const sp = document.createElement('span'); sp.textContent = s.who + ': '; d.appendChild(sp); }
    const shown = s.shown === undefined ? s.text : s.text.slice(0, s.shown);
    d.appendChild(document.createTextNode(shown));
    if (s.shown !== undefined && s.shown < s.text.length) { const rest = document.createElement('i'); rest.className = 'subRest'; rest.textContent = s.text.slice(s.shown); d.appendChild(rest); }
    box.appendChild(d);
  }
};
// the sound scope: a needle that points where the last important sound came from, with a caption
J.ui.scope = (pan, label) => {
  if (!J.set.scope) return; const el = $('scope'); if (!el) return;
  el.classList.remove('hide'); el.querySelector('i').style.left = (50 + J.clamp(pan || 0, -1, 1) * 46) + '%';
  el.querySelector('span').textContent = label || ''; clearTimeout(J.ui._scT); J.ui._scT = setTimeout(() => el.classList.add('hide'), 3500);
};J.ui.tick = (dt) => {
  J.ui.typeTick(dt);
  let ch = false;
  for (const s of J.ui.subs) { s.t -= dt; if (s.t <= 0) ch = true; }
  if (ch) { J.ui.subs = J.ui.subs.filter(s => s.t > 0); J.ui.drawSubs(); }
  // toasts: up to two lines on screen, each stays long enough to read; extras wait their turn
  const TQ = J.ui.tq; let tch = false;
  for (const q of TQ.on) { q.t -= dt; if (q.t <= 0) tch = true; }
  if (tch) TQ.on = TQ.on.filter(q => q.t > 0);
  while (TQ.on.length < 2 && TQ.wait.length) { TQ.on.push(TQ.wait.shift()); tch = true; }
  if (tch) J.ui.drawToast();
};
J.ui.obj = (t) => { $('obj').textContent = t || ''; if (t && J.A.on) J.A.beep(880, .08); };
J.ui.tq = { on: [], wait: [] };
J.ui.drawToast = () => { const el = $('toast'); el.textContent = ''; J.ui.tq.on.forEach((q, i) => { if (i) el.appendChild(document.createElement('br')); el.appendChild(document.createTextNode(q.s)); }); };
J.ui.toast = (t, d = 3) => {
  const TQ = J.ui.tq;
  if (!t) { TQ.on = []; TQ.wait = []; J.ui.drawToast(); return; }
  if (TQ.on.some(q => q.s === t) || TQ.wait.some(q => q.s === t)) return;    // the same line again: keep the one already showing
  const q = { s: t, t: Math.max(d, J.readTime(t) * .85) };
  if (TQ.on.length < 2) TQ.on.push(q); else if (TQ.wait.length < 3) TQ.wait.push(q); else { TQ.wait.shift(); TQ.wait.push(q); }
  J.ui.drawToast();
};
J.ui.fade = (to, dur = 1) => new Promise(res => {
  const el = $('fade'), from = +el.style.opacity || 0, t0 = performance.now();
  const step = () => { const k = Math.min(1, (performance.now() - t0) / (dur * 1000)); el.style.opacity = from + (to - from) * k; if (k < 1) setTimeout(step, 16); else res(); };
  if (dur <= 0) { el.style.opacity = to; res(); } else step();
});
J.ui.card = async (k, t, s, d, hold = 3.2) => {
  $('ck').textContent = k; $('ct').textContent = t; $('cs').textContent = s; $('cd').textContent = d || '';
  const c = $('card'); c.style.transition = 'opacity .8s'; c.style.opacity = 1;
  if (J.A.on) { J.A.static(.6, .2); }
  await J.sleepReal(hold * 1000);
  c.style.transition = 'opacity 1.4s'; c.style.opacity = 0;
};
J.sleepReal = (ms) => new Promise(r => setTimeout(r, ms));
J.show = (id, on = true) => $(id).classList.toggle('hide', !on);
