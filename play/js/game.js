'use strict';
/* Jüpiter 2011, gameplay: levels, player, weapons, Keis AI, pickups, scripting, loop. */
(() => {
const CS = J.CS, A = J.A, $ = J.$;
const G = J.G = { L: null, ens: [], fx: [], paused: true, mode: 'menu', tape: 0 };

/* ---------- shared lights ---------- */
J.hemi = new THREE.HemisphereLight(0x8090a0, 0x202020, .3); J.scene.add(J.hemi);
J.sun = new THREE.DirectionalLight(0xffffff, 0); J.sun.position.set(30, 60, 20); J.scene.add(J.sun); J.scene.add(J.sun.target);
J.scene.add(J.cam);
J.flash = new THREE.SpotLight(0xfff1d6, 0, 26, .46, .55, 1.4);
J.flash.position.set(.25, -.15, 0); J.cam.add(J.flash);
J.flashT = new THREE.Object3D(); J.flashT.position.set(.1, -.2, -5); J.cam.add(J.flashT); J.flash.target = J.flashT;
J.pool = [];
for (let i = 0; i < 6; i++) { const l = new THREE.PointLight(0xffffff, 0, 10, 1.6); J.scene.add(l); J.pool.push(l); }
J.mLight = new THREE.PointLight(0xffc070, 0, 9, 2); J.scene.add(J.mLight);       // muzzle flash
J.fLight = new THREE.PointLight(0xff4020, 0, 16, 1.4); J.scene.add(J.fLight);    // flare

/* ---------- level ---------- */
class Level {
  constructor(def, stage, flags) {
    this.def = def; this.stage = stage; this.flags = Object.assign({}, flags || {});
    this.root = new THREE.Group(); J.scene.add(this.root);
    this.timers = []; this.waits = []; this.trigs = []; this.ints = []; this.picks = []; this.doors = []; this.lights = []; this.lockers = []; this.upd = []; this.breaks = [];
    this.nav = null; this.flowCache = {}; this.dead = false; this.cine = false; this.power = true;
    J.cols = []; G.ens = []; G.fx = []; J.groundFn = () => 0;
  }
  /* ---- grid builder ---- */
  grid(rows, zones, o = {}) {
    const H = rows.length, W = Math.max(...rows.map(r => r.length)), ox = o.ox || 0, oz = o.oz || 0;
    Object.assign(this, { gw: W, gh: H, gox: ox, goz: oz, rows });
    const ch = (x, z) => (z < 0 || z >= H || x < 0 || x >= W) ? ' ' : (rows[z][x] || ' ');
    const isWall = (c) => c === '#' || c === 'W';
    const isDoor = (c) => c === 'D' || c === 'L';
    const isFloor = (c) => c !== ' ' && !isWall(c);
    // resolve zones for door/light cells from neighbours
    const zc = [];
    for (let z = 0; z < H; z++) { zc[z] = []; for (let x = 0; x < W; x++) zc[z][x] = ch(x, z); }
    for (let pass = 0; pass < 3; pass++) for (let z = 0; z < H; z++) for (let x = 0; x < W; x++) {
      const c = ch(x, z);
      if (isDoor(c) || c === '*' || (isFloor(c) && !zones[zc[z][x]])) {
        if (zones[zc[z][x]]) continue;
        for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const n = zc[z + b] && zc[z + b][x + a]; if (n && zones[n]) { zc[z][x] = n; break; } }
      }
    }
    const Z = (x, z) => zones[zc[z] && zc[z][x]] || zones['.'] || { floor: 'floor', wall: 'panel', ceil: 'panel', h: 3.2 };
    const gb = new J.GB();
    this.nav = new Uint8Array(W * H); this.ceilH = new Float32Array(W * H);
    this.cellWall = (x, z) => x < 0 || z < 0 || x >= W || z >= H || isWall(ch(x, z));
    const glass = J.M('glass', { basic: true, color: 0x101820, op: .35, dw: false }), winFrame = J.M('winFrame', { basic: true, color: 0x59616b }), SEG = o.seg || 2.5;
    for (let z = 0; z < H; z++) for (let x = 0; x < W; x++) {
      const c = ch(x, z); if (!isFloor(c)) continue;
      const zn = Z(x, z), h = zn.h || 3.2, x0 = ox + x * CS, x1 = x0 + CS, z0 = oz + z * CS, z1 = z0 + CS;
      this.nav[z * W + x] = 1; if (zn.ceil) this.ceilH[z * W + x] = isDoor(c) ? Math.min(2.7, h) : h;
      gb.quadS(zn.floor, [x0, 0, z1], [x1, 0, z1], [x1, 0, z0], [x0, 0, z0], [0, 1, 0], zn.ts || 2, SEG);
      if (zn.ceil) gb.quadS(zn.ceil, [x0, h, z0], [x1, h, z0], [x1, h, z1], [x0, h, z1], [0, -1, 0], 2, SEG);
      const sides = [[0, -1, [x0, z0], [x1, z0], [0, 0, 1]], [0, 1, [x1, z1], [x0, z1], [0, 0, -1]], [-1, 0, [x0, z1], [x0, z0], [1, 0, 0]], [1, 0, [x1, z0], [x1, z1], [-1, 0, 0]]];
      for (const [dx, dz, a, b, n] of sides) {
        const nc = ch(x + dx, z + dz);
        if (nc === '#' || (nc === ' ' && o.voidWall)) {
          gb.quadS(zn.wall, [a[0], 0, a[1]], [b[0], 0, b[1]], [b[0], h, b[1]], [a[0], h, a[1]], n, 2, SEG);
          if (zn.trim) { const o3 = .035; gb.quad(zn.trim + '@po', [a[0] + n[0] * o3, 0, a[1] + n[2] * o3], [b[0] + n[0] * o3, 0, b[1] + n[2] * o3], [b[0] + n[0] * o3, .25, b[1] + n[2] * o3], [a[0] + n[0] * o3, .25, a[1] + n[2] * o3], n, .5); }
        } else if (nc === 'W') {
          gb.quad(zn.wall, [a[0], 0, a[1]], [b[0], 0, b[1]], [b[0], .9, b[1]], [a[0], .9, a[1]], n);
          gb.quad(zn.wall, [a[0], 2.5, a[1]], [b[0], 2.5, b[1]], [b[0], h, b[1]], [a[0], h, a[1]], n);
          gb.quad(glass, [a[0], .9, a[1]], [b[0], .9, b[1]], [b[0], 2.5, b[1]], [a[0], 2.5, a[1]], n);
          // a frame you can see in the dark: sill and head strips plus a post at each pane edge, so the window reads as a window
          const fo = .03, Pt = (u, y) => [a[0] + (b[0] - a[0]) * u + n[0] * fo, y, a[1] + (b[1] - a[1]) * u + n[2] * fo];
          for (const [u0, u1, y0, y1] of [[0, 1, .9, .99], [0, 1, 2.4, 2.5], [0, .035, .9, 2.5], [.965, 1, .9, 2.5]]) gb.quad(winFrame, Pt(u0, y0), Pt(u1, y0), Pt(u1, y1), Pt(u0, y1), n);
        } else if (isFloor(nc) && zn.ceil) {
          const nz = Z(x + dx, z + dz), nh = nz.h || 3.2;
          if (nh < h) gb.quad(zn.wall, [a[0], nh, a[1]], [b[0], nh, b[1]], [b[0], h, b[1]], [a[0], h, a[1]], n);
        }
      }
      if (c === '*') { const lp = J.prop.lightPanel(this.root, zn.lc || 0xfff2d8); lp.position.set(x0 + CS / 2, h - .04, z0 + CS / 2); this.light(x0 + CS / 2, h - .4, z0 + CS / 2, zn.lc || 0xffe8c8, zn.li || 1.1, zn.ld || 11, { fixture: lp, flick: zn.flick }); }
      if (isDoor(c)) {
        const hz = isWall(ch(x - 1, z)) && isWall(ch(x + 1, z));
        this.makeDoor(x, z, hz, c === 'L', zn, h);
      }
    }
    // window cells: close the opening with a sill, a lintel and side jambs so you can't see through the wall into the void
    for (let z = 0; z < H; z++) for (let x = 0; x < W; x++) {
      if (ch(x, z) !== 'W') continue;
      let nb = null; for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (isFloor(ch(x + a, z + b))) { nb = [x + a, z + b]; break; }
      if (!nb) continue;
      const zn = Z(nb[0], nb[1]), x0 = ox + x * CS, x1 = x0 + CS, z0 = oz + z * CS, z1 = z0 + CS, y0 = .9, y1 = 2.5;
      gb.quad(zn.wall, [x0, y0, z1], [x1, y0, z1], [x1, y0, z0], [x0, y0, z0], [0, 1, 0]);
      gb.quad(zn.wall, [x0, y1, z0], [x1, y1, z0], [x1, y1, z1], [x0, y1, z1], [0, -1, 0]);
      for (const [dx, dz, a, b, n] of [[0, -1, [x0, z0], [x1, z0], [0, 0, 1]], [0, 1, [x1, z1], [x0, z1], [0, 0, -1]], [-1, 0, [x0, z1], [x0, z0], [1, 0, 0]], [1, 0, [x1, z0], [x1, z1], [-1, 0, 0]]]) {
        const nc = ch(x + dx, z + dz);
        if (nc === '#') gb.quad(zn.wall, [a[0], y0, a[1]], [b[0], y0, b[1]], [b[0], y1, b[1]], [a[0], y1, a[1]], n);
      }
    }
    // wall collision (row runs) and exterior faces
    for (let z = 0; z < H; z++) {
      let run = -1;
      for (let x = 0; x <= W; x++) {
        const w = x < W && isWall(ch(x, z));
        if (w && run < 0) run = x;
        if (!w && run >= 0) { J.addCol(ox + run * CS, oz + z * CS, ox + x * CS, oz + (z + 1) * CS); run = -1; }
      }
    }
    if (o.exterior) {
      const eh = o.extH || 4, em = o.extMat || 'corr';
      for (let z = 0; z < H; z++) for (let x = 0; x < W; x++) {
        const c = ch(x, z); if (c === ' ') continue;
        const x0 = ox + x * CS, x1 = x0 + CS, z0 = oz + z * CS, z1 = z0 + CS;
        gb.quad(o.roofMat || em, [x0, eh, z1], [x1, eh, z1], [x1, eh, z0], [x0, eh, z0], [0, 1, 0]);
        if (!isWall(c)) continue;
        if (ch(x, z - 1) === ' ') gb.quadS(em, [x1, 0, z0], [x0, 0, z0], [x0, eh, z0], [x1, eh, z0], [0, 0, -1], 3, 3);
        if (ch(x, z + 1) === ' ') gb.quadS(em, [x0, 0, z1], [x1, 0, z1], [x1, eh, z1], [x0, eh, z1], [0, 0, 1], 3, 3);
        if (ch(x - 1, z) === ' ') gb.quadS(em, [x0, 0, z0], [x0, 0, z1], [x0, eh, z1], [x0, eh, z0], [-1, 0, 0], 3, 3);
        if (ch(x + 1, z) === ' ') gb.quadS(em, [x1, 0, z1], [x1, 0, z0], [x1, eh, z0], [x1, eh, z1], [1, 0, 0], 3, 3);
      }
    }
    const meshes = gb.build(this.root);
    // organic caves: jitter every vertex with a position-hash (identical positions move identically: no cracks)
    if (o.rough) {
      const R = o.rough, hs = (x, y, z, k) => { const s = Math.sin(x * 12.9898 + y * 78.233 + z * 37.719 + k * 11.13) * 43758.5453; return s - Math.floor(s) - .5; };
      for (const m of meshes) {
        const p = m.geometry.attributes.position;
        for (let i = 0; i < p.count; i++) {
          const x = +p.getX(i).toFixed(3), y = +p.getY(i).toFixed(3), z = +p.getZ(i).toFixed(3);
          const onFloor = Math.abs(y) < .01, k = onFloor ? .35 : 1;
          p.setXYZ(i, x + hs(x, y, z, 1) * 2 * R * k, onFloor ? y : y + hs(x, y, z, 2) * 2 * R * 1.3, z + hs(x, y, z, 3) * 2 * R * k);
        }
        p.needsUpdate = true; m.geometry.computeVertexNormals(); m.geometry.computeBoundingSphere();
      }
    }
  }
  ceilAt(x, z) { if (!this.ceilH) return Infinity; const [cx, cz] = this.cellOf(x, z); if (cx < 0 || cz < 0 || cx >= this.gw || cz >= this.gh) return Infinity; return this.ceilH[cz * this.gw + cx] || Infinity; }
  at(cx, cz) { return [this.gox + (cx + .5) * CS, this.goz + (cz + .5) * CS]; }
  cellOf(x, z) { return [Math.floor((x - this.gox) / CS), Math.floor((z - this.goz) / CS)]; }
  // find map char positions
  find(chr) { const out = []; this.rows.forEach((r, z) => { for (let x = 0; x < r.length; x++) if (r[x] === chr) out.push([x, z]); }); return out; }
  makeDoor(cx, cz, hz, locked, zn, h) {
    const [x, z] = this.at(cx, cz), dh = Math.min(2.7, h);
    const g = J.prop.door(this.root, CS, dh, zn.door || 0x6f767b);
    g.position.set(x, 0, z); if (!hz) g.rotation.y = Math.PI / 2;
    // header above door
    if (h > dh + .01) { const hd = J.wbox(hz ? CS : .3, h - dh, hz ? .3 : CS, zn.wall, x, dh + (h - dh) / 2, z, this.root); hd.userData.hdr = 1; }
    const col = hz ? J.addCol(x - CS / 2, z - .2, x + CS / 2, z + .2, -1, dh) : J.addCol(x - .2, z - CS / 2, x + .2, z + CS / 2, -1, dh);
    const id = this.doors.length;
    const d = { id, cx, cz, x, z, g, col, open: 0, locked: locked && !this.flags['u' + id], hz };
    if (d.locked) this.nav[cz * this.gw + cx] = 0;
    this.doors.push(d);
    return d;
  }
  // floor-standing props without a collider get one (chairs, crystals, crates, landers...); never around the player's start
  autoCols() {
    const bb = new THREE.Box3(), picks = new Set((this.picks || []).map(p => p.mesh)), made = [];
    for (const o of this.root.children) {
      if (!o.visible || o.isPoints || o.isLight || picks.has(o) || o.userData.noCol || o.userData.hdr) continue;
      bb.setFromObject(o); if (bb.isEmpty()) continue;
      const sx = bb.max.x - bb.min.x, sy = bb.max.y - bb.min.y, sz = bb.max.z - bb.min.z;
      if (sy < .6 || bb.min.y > .8 || bb.min.y < -1.5 || sx < .28 || sz < .28 || sx > 9 || sz > 9) continue;
      if (J.cols.some(c => c.on !== false && c.x0 < bb.max.x - .1 && c.x1 > bb.min.x + .1 && c.z0 < bb.max.z - .1 && c.z1 > bb.min.z + .1)) continue;
      const pad = .04; made.push(J.addCol(bb.min.x + pad, bb.min.z + pad, bb.max.x - pad, bb.max.z - pad, -1, bb.max.y));
    }
    this.autoMade = made;
    // the first stage puts the player somewhere: free anything they stand in
    let t = 0; this.every((dt) => { if (t > 1.5) return; t += dt; for (const c of made) if (c.on !== false && P.x > c.x0 - .3 && P.x < c.x1 + .3 && P.z > c.z0 - .3 && P.z < c.z1 + .3) c.on = false; });
  }
  // after building: cells whose centre is covered by a prop are not walkable for the Keis
  finalizeNav() {
    if (!this.nav) return;
    for (let z = 0; z < this.gh; z++) for (let x = 0; x < this.gw; x++) {
      const i = z * this.gw + x; if (!this.nav[i] || this.doors.some(d => d.cx === x && d.cz === z)) continue;
      const [cx, cz] = this.at(x, z);
      for (const b of J.cols) { if (!b.on || b.noRay || b.brk || b.y1 < .6) continue; if (cx > b.x0 && cx < b.x1 && cz > b.z0 && cz < b.z1) { this.nav[i] = 0; break; } }
    }
    this.flowCache = {};
  }
  // random walkable spot at a distance from the player, optionally hidden from (or visible to) the camera
  spot(minD, maxD, visible) {
    if (!this.nav) return null;
    const c = J.cam.position;
    for (let k = 0; k < 80; k++) {
      const x = Math.random() * this.gw | 0, z = Math.random() * this.gh | 0; if (!this.nav[z * this.gw + x]) continue;
      const [px, pz] = this.at(x, z), d = Math.hypot(px - P.x, pz - P.z); if (d < minD || d > maxD) continue;
      const v = J.los(c.x, c.y, c.z, px, 1.4, pz); if (visible !== undefined && v !== visible) continue;
      return [px, pz];
    }
    return null;
  }
  unlock(id) { const d = this.doors[id]; if (!d) return; d.locked = false; this.flags['u' + id] = 1; this.nav[d.cz * this.gw + d.cx] = 1; this.flowCache = {}; }
  lockDoor(id) { const d = this.doors[id]; if (!d) return; d.locked = true; delete this.flags['u' + id]; this.nav[d.cz * this.gw + d.cx] = 0; this.flowCache = {}; }
  /* ---- world entities ---- */
  light(x, y, z, color = 0xffe8c8, i = 1, d = 10, o = {}) { const l = Object.assign({ x, y, z, color: new THREE.Color(color), i, d, on: true }, o); this.lights.push(l); return l; }
  place(obj, x, z, ry = 0, y = 0) { obj.position.set(x, y, z); obj.rotation.y = ry; if (!obj.parent) this.root.add(obj); return obj; }
  // distance from (x, z) along an axis to the nearest wall collider (tall boxes only), or null
  wallGap(x, z, dx, dz, far = 3) {
    let best = far;
    for (const b of J.cols) {
      if (!b.on || b.y1 < 20) continue;
      if (dx) { if (z <= b.z0 || z >= b.z1) continue; const d = dx > 0 ? b.x0 - x : x - b.x1; if (d > -.01 && d < best) best = d; }
      else { if (x <= b.x0 || x >= b.x1) continue; const d = dz > 0 ? b.z0 - z : z - b.z1; if (d > -.01 && d < best) best = d; }
    }
    return best < far ? best : null;
  }
  // a bed (long side along z, as the bunks stand) slides sideways onto the nearest solid wall, and with its head to the wall at one end;
  // a wall with an opening (a door) beside the bed does not count. Changes the [x, z] array in place so everything placed on it follows.
  bedFit(pt, hw = .46, hl = 1.02) {
    const [x, z] = pt, side = (sx) => { const ds = [-.8, 0, .8].map(o => this.wallGap(x, z + o, sx, 0)); return ds.every(d => d !== null) && Math.max(...ds) - Math.min(...ds) < .1 ? Math.max(...ds) : null; };
    const L = side(-1), R = side(1); let nx = x;
    const pick = (L !== null && (R === null || L <= R)) ? [L, -1] : R !== null ? [R, 1] : null;
    if (pick && pick[0] - hw > .02 && pick[0] - hw < 1.3) nx = x + pick[1] * (pick[0] - hw - .03);
    const end = (sz) => { const ds = [-.32, 0, .32].map(o => this.wallGap(nx + o, z, 0, sz)); return ds.every(d => d !== null) && Math.max(...ds) - Math.min(...ds) < .1 ? Math.max(...ds) : null; };
    const F = end(-1), B = end(1); let nz = z;
    const pz = (F !== null && (B === null || F <= B)) ? [F, -1] : B !== null ? [B, 1] : null;
    if (pz && pz[0] - hl > .02 && pz[0] - hl < .7) nz = z + pz[1] * (pz[0] - hl - .03);
    pt[0] = nx; pt[1] = nz; return pt;
  }
  solid(obj, x, z, w, d, h = 2, ry = 0) { // place + add rotated AABB collision
    this.place(obj, x, z, ry);
    const r = Math.abs(Math.sin(ry)) > .5; const hw = (r ? d : w) / 2, hd = (r ? w : d) / 2;
    const col = J.addCol(x - hw, z - hd, x + hw, z + hd, -1, h); obj.userData.col = col; obj.userData.wd = [w, d]; return col;
  }
  pickup(x, z, kind, amt = 1, o = {}) {
    const id = o.id || ('p' + this.picks.length);
    if (this.flags['k' + id]) return null;
    const mesh = kind === 'gold' ? J.prop.goldKey(this.root) : J.prop.pickupModel(kind, this.root);
    mesh.position.x = x; mesh.position.z = z; if (kind !== 'gold') mesh.position.y = (o.y || 0) + (J.groundFn(x, z) || 0);
    const p = Object.assign({ x, z, kind, amt, mesh, id, on: true, r: 1.3 }, o);
    this.picks.push(p); return p;
  }
  interact(x, y, z, label, fn, o = {}) { const it = Object.assign({ x, y, z, label, fn, r: 2, on: true, hold: 0, prog: 0 }, o); this.ints.push(it); return it; }
  locker(x, z, ry = 0) {
    const g = J.prop.locker(this.root); this.solid(g, x, z, .8, .6, 2.1, ry);
    const fx = Math.sin(ry), fz = Math.cos(ry);
    const lk = { x, z, ry, g, ox: x + fx * .9, oz: z + fz * .9 };
    this.lockers.push(lk);
    this.interact(x + fx * .3, 1.2, z + fz * .3, 'Dolaba saklan', () => G.hide(lk), { r: 1.8, cond: () => !G.P.hidden });
    return lk;
  }
  trig(x, z, r, fn, o = {}) { const t = Object.assign({ x, z, r, fn, on: true }, o); this.trigs.push(t); return t; }
  spawn(type, x, z, o = {}) { const e = new Enemy(type, x, z, o); G.ens.push(e); return e; }
  breakable(x, z, w, d, h, hp = 60, mat = 'ice') {
    const m = J.wbox(w, h, d, mat, x, h / 2, z, this.root);
    const col = J.addCol(x - w / 2, z - d / 2, x + w / 2, z + d / 2, -1, h);
    const b = { x, z, w, d, h, hp, m, col, on: true }; col.brk = b; this.breaks.push(b);
    if (this.nav) { const [cx, cz] = this.cellOf(x, z); b.nav = cz * this.gw + cx; this.nav[b.nav] = 0; }
    return b;
  }
  /* ---- scripting ---- */
  wait(s) { return new Promise(res => this.timers.push({ t: s, res })); }
  until(fn) { return new Promise(res => this.waits.push({ fn, res })); }
  // the line types out in the speaker's voice; skipping it (J.ui.skipLine) also ends this wait
  say(who, text, dur, ch) { const sub = J.ui.say(who, text, dur, ch); return new Promise(res => { const tm = { t: sub.t, res }; this.timers.push(tm); sub.timer = tm; }); }
  obj(t, goal) { J.ui.obj(t); if (goal !== undefined) this.goal(goal); }
  // objective marker: [x,z], [x,y,z], a function returning one of those, or null
  goal(v) { this.goalFn = typeof v === 'function' ? v : (v ? () => v : null); }
  every(fn) { this.upd.push(fn); }
  async camTo(px, py, pz, lx, ly, lz, dur = 2) {
    const c = J.cam, sp = c.position.clone(), sq = c.quaternion.clone();
    const tmp = new THREE.Object3D(); tmp.position.set(px, py, pz); tmp.lookAt(lx, ly, lz);
    let t = 0;
    while (t < 1) { t = G.ff ? 1 : Math.min(1, t + 1 / 60 / dur); const k = t * t * (3 - 2 * t); c.position.lerpVectors(sp, tmp.position, k); c.quaternion.copy(sq).slerp(tmp.quaternion, k); await this.wait(1 / 60); }
  }
  // BFS flow field (distance to target cell)
  flow(tx, tz) {
    const [cx, cz] = this.cellOf(tx, tz), W = this.gw, H = this.gh;
    if (cx < 0 || cz < 0 || cx >= W || cz >= H) return null;
    const key = cz * W + cx; if (this.flowCache[key]) return this.flowCache[key];
    const d = new Int16Array(W * H).fill(-1), q = new Int32Array(W * H); let qh = 0, qt = 0;
    d[key] = 0; q[qt++] = key;
    while (qh < qt) { const i = q[qh++], x = i % W, z = (i / W) | 0; for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = x + a, nz = z + b; if (nx < 0 || nz < 0 || nx >= W || nz >= H) continue; const j = nz * W + nx; if (d[j] >= 0 || !this.nav[j]) continue; d[j] = d[i] + 1; q[qt++] = j; } }
    const keys = Object.keys(this.flowCache); if (keys.length > 40) this.flowCache = {};
    return (this.flowCache[key] = d);
  }
  // walkable-cell test for a straight walk from (x0,z0) to (x1,z1), with a little shoulder room either side;
  // the cells the walk starts and ends in always count as walkable (people stand next to bunks and tables)
  clearLine(x0, z0, x1, z1, sh = .28) {
    if (!this.nav) return true;
    const W = this.gw, a = this.cellOf(x0, z0), b = this.cellOf(x1, z1), ka = a[1] * W + a[0], kb = b[1] * W + b[0];
    const dx = x1 - x0, dz = z1 - z0, d = Math.hypot(dx, dz), n = Math.max(1, Math.ceil(d / .2)), px = -dz / (d || 1) * sh, pz = dx / (d || 1) * sh;
    const ok = (x, z) => { const [cx, cz] = this.cellOf(x, z); if (cx < 0 || cz < 0 || cx >= W || cz >= this.gh) return false; const k = cz * W + cx; return k === ka || k === kb || this.nav[k]; };
    for (let i = 0; i <= n; i++) { const x = x0 + dx * i / n, z = z0 + dz * i / n; if (!ok(x, z) || !ok(x + px, z + pz) || !ok(x - px, z - pz)) return false; }
    return true;
  }
  // the walkable cell nearest to a point (the point's own cell when it is walkable)
  navCell(x, z) {
    const [cx, cz] = this.cellOf(x, z), W = this.gw, H = this.gh; let best = null, bd = 1e9;
    for (let r = 0; r <= 2 && !best; r++) for (let b = -r; b <= r; b++) for (let a = -r; a <= r; a++) {
      const nx = cx + a, nz = cz + b; if (nx < 0 || nz < 0 || nx >= W || nz >= H || !this.nav[nz * W + nx]) continue;
      const [px, pz] = this.at(nx, nz), d = Math.hypot(px - x, pz - z); if (d < bd) { bd = d; best = [nx, nz]; }
    }
    return best;
  }
  // a walking route for scripted characters: straight if nothing is in the way, otherwise along the flow field, string-pulled
  route(x0, z0, x1, z1) {
    if (!this.nav || this.clearLine(x0, z0, x1, z1)) return [[x1, z1]];
    const sc = this.navCell(x0, z0), tc = this.navCell(x1, z1), W = this.gw; if (!sc || !tc) return [[x1, z1]];
    const f = this.flow(...this.at(tc[0], tc[1])); if (!f || f[sc[1] * W + sc[0]] < 0) return [[x1, z1]];
    let [cx, cz] = sc; const cells = [this.at(cx, cz)];
    for (let guard = 0; guard < 400 && f[cz * W + cx] > 0; guard++) {
      let best = null, bd = f[cz * W + cx];
      for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = cx + a, nz = cz + b; if (nx < 0 || nz < 0 || nx >= W || nz >= this.gh) continue; const v = f[nz * W + nx]; if (v >= 0 && v < bd) { bd = v; best = [nx, nz]; } }
      if (!best) break; [cx, cz] = best; cells.push(this.at(cx, cz));
    }
    cells.push([x1, z1]);
    const out = []; let from = [x0, z0], i = 0;
    while (i < cells.length) { let j = cells.length - 1; while (j > i && !this.clearLine(from[0], from[1], cells[j][0], cells[j][1])) j--; out.push(cells[j]); from = cells[j]; i = j + 1; }
    return out;
  }
  destroy() {
    this.dead = true;
    J.scene.remove(this.root);
    this.root.traverse(o => { if (o.geometry) o.geometry.dispose(); });
    G.ens.forEach(e => e.m && J.scene.remove(e.m.root)); G.ens = [];
    G.fx.forEach(f => f.m && J.scene.remove(f.m)); G.fx = [];
  }
}
J.Level = Level;

/* ---------- player ---------- */
const P = G.P = {};
G.resetPlayer = (crew) => {
  Object.assign(P, { seat: null, eye: 1.62, roll: 0, frozen: false,
    crew, x: 0, y: 0, z: 0, yaw: 0, pitch: 0, vy: 0, onG: true, hp: 100, maxhp: 100, st: 100, bat: 100, o2: 100, useO2: false, fl: false,
    weapons: [], cur: null, clip: {}, ammo: { flare: 0, pistol: 0, shell: 0, cell: 0, rifle: 0 }, hidden: null, speed: 1, lowG: false, dead: false,
    bob: 0, stepD: 0, hurtT: 0, shake: 0, cool: 0, reload: 0, swing: 0, recoil: 0, noiseT: 0, lastNoise: 0, surf: 'metal', limp: 0, god: false, beam: 0
  });
};
// the skip button / Enter: in a scene, fast-forward to its end; otherwise finish or end the current line
G.skip = () => {
  const L = G.L; if (!L || G.paused) return;
  if (L.cine) { G.ff = true; for (const sb of J.ui.subs) { sb.shown = sb.text.length; sb.t = Math.min(sb.t, .05); if (sb.timer) sb.timer.t = 0; } J.ui.drawSubs(); return; }
  J.ui.skipLine();
};
// a tap or click while someone talks: only the line on screen types out fast and finishes; if it is already written, it ends
G.talkFast = () => {
  const L = G.L; if (!L || G.paused || G.ff) return false;
  const sb = J.ui.subs.filter(x => x.t > .15).pop(); if (!sb) return false;
  if (sb.shown < sb.text.length) sb.fast = true;
  else { sb.t = 0; if (sb.timer) sb.timer.t = 0; J.ui.drawSubs(); }
  return true;
};
G.canSkip = () => !!(G.L && !G.paused && G.mode === 'game' && (G.L.cine || J.ui.subs.some(sb => sb.t > .15)));
G.give = (w, clip) => {
  if (!P.weapons.includes(w)) P.weapons.push(w);
  const d = J.WPN[w]; if (d.mag && P.clip[w] === undefined) P.clip[w] = clip !== undefined ? clip : d.mag;
  G.equip(w);
};
G.equip = (w) => {
  if (P.cur && P.cur !== w) P.prev = P.cur; P.cur = w; P.reload = 0; P.swing = 0;
  for (const c of [...J.vmRoot.children]) if (c !== J.flVM) J.vmRoot.remove(c);
  if (!J.flVM) { J.flVM = J.makeFlashVM(); J.vmRoot.add(J.flVM); }
  const m = G.vm = J.makeVM(w || 'none', J.cosOf(P.crew));
  J.vmRoot.add(m.g); m.g.position.y = -.3;
  G.drawHud(true);
};
G.snapshot = () => JSON.parse(JSON.stringify({ seat: P.seat, eye: P.eye, lowG: P.lowG, pitch: P.pitch, hp: P.hp, maxhp: P.maxhp, bat: P.bat, o2: P.o2, weapons: P.weapons, cur: P.cur, clip: P.clip, ammo: P.ammo, x: P.x, y: P.y, z: P.z, yaw: P.yaw, limp: P.limp, fl: P.fl }));
G.restore = (s) => { Object.assign(P, JSON.parse(JSON.stringify(s))); if (!s.eye) P.eye = 1.62; P.hp = Math.max(P.hp, 60); P.dead = false; P.hidden = null; P.vy = 0; G.equip(P.cur); };
G.damage = (d, from) => {
  if (P.dead || P.god || G.L.cine) return;
  if (P.hidden) return;
  P.hp -= d; P.hurtT = .5; P.shake = Math.max(P.shake, .25); A.hurt();
  $('dmg').style.opacity = 1;
  if (P.hp <= 0) G.die();
};
G.heal = (n) => { P.hp = Math.min(P.maxhp, P.hp + n); };
G.noise = (x, z, r) => { if (P.invis) return; for (const e of G.ens) if (e.alive && e.hear) e.hear(x, z, r); };
G.hide = (lk) => {
  for (const e of G.ens) if (e.alive && e.state === 'chase' && !e.o.lightDespawn && Math.hypot(e.x - P.x, e.z - P.z) < 9 && J.los(e.x, e.y + 1.8, e.z, P.x, P.y + 1.4, P.z)) e.sawHide = lk;
  P.hidden = lk; P.hx = P.x; P.hz = P.z; P.x = lk.x + Math.sin(lk.ry) * .15; P.z = lk.z + Math.cos(lk.ry) * .15; P.yaw = lk.ry + Math.PI; P.pitch = 0;
  J.show('hidev', true); A.door(.2); J.vmRoot.visible = false;
  J.ui.toast('Saklanıyorsun. Çıkmak için E', 2.5);
};
G.unhide = () => {
  const lk = P.hidden; if (!lk) return; P.hidden = null; P.x = lk.ox; P.z = lk.oz; J.show('hidev', false); A.door(.2); J.vmRoot.visible = true;
};
G.die = async () => {
  if (P.dead) return; P.dead = true; A.stinger(.6); A.static(2, .4);
  J.post.uGl.value = 1;
  await J.ui.fade(1, 1.5);
  J.post.uGl.value = 0;
  await J.ui.card('KASET BOZULDU', 'Sinyal kaybı', 'Son kontrol noktasından devam ediliyor...', '', 2.2);
  G.restart();
};
G.restart = () => { if (!G.cp) return; J.startTape(G.tape, G.cp.stage, G.cp); };

/* ---------- weapons ---------- */
const tmpV = new THREE.Vector3(), fwd = new THREE.Vector3();
G.camFwd = () => { J.cam.getWorldDirection(fwd); return fwd; };
// where shots come from: the eye on a screen, the right hand in VR
G.aimO = () => (J.VR && J.VR.on && J.VR.aimO()) || J.cam.position;
G.aimD = () => (J.VR && J.VR.on && J.VR.aimD()) || G.camFwd();
// ray vs world boxes + enemies. returns {t, e, part, box}
G.ray = (o, d, max = 120, ignoreEnemies) => {
  let best = { t: max };
  for (const b of J.cols) {
    if (!b.on || b.noRay) continue;
    let t0 = 0, t1 = best.t, ok = true;
    for (const [oo, dd, mn, mx] of [[o.x, d.x, b.x0, b.x1], [o.y, d.y, b.y0, b.y1], [o.z, d.z, b.z0, b.z1]]) {
      if (Math.abs(dd) < 1e-9) { if (oo < mn || oo > mx) { ok = false; break; } continue; }
      let a = (mn - oo) / dd, c = (mx - oo) / dd; if (a > c) { const s = a; a = c; c = s; }
      if (a > t0) t0 = a; if (c < t1) t1 = c; if (t0 > t1) { ok = false; break; }
    }
    if (ok && t0 < best.t) best = { t: t0, box: b };
  }
  if (!ignoreEnemies) for (const e of G.ens) {
    if (!e.alive) continue;
    for (const [hy, r, part] of e.hitSpheres()) {
      tmpV.set(e.x - o.x, hy - o.y, e.z - o.z);
      const tc = tmpV.dot(d); if (tc < 0) continue;
      const d2 = tmpV.lengthSq() - tc * tc; if (d2 > r * r) continue;
      const t = tc - Math.sqrt(r * r - d2);
      if (t < best.t) best = { t, e, part };
    }
  }
  return best;
};
G.spark = (x, y, z, color = 0xffd080, n = 6, spd = 3) => {
  for (let i = 0; i < n; i++) {
    const m = J.box(.04, .04, .04, J.M('sp' + color, { basic: true, color }), x, y, z, J.scene);
    G.fx.push({ m, vx: J.rnd(-1, 1) * spd, vy: J.rnd(0, 1.5) * spd, vz: J.rnd(-1, 1) * spd, life: J.rnd(.2, .5), g: 9 });
  }
};
G.fire = () => {
  const w = P.cur, d = J.WPN[w];
  if (!w || P.cool > 0 || P.reload > 0 || P.hidden || G.L.cine) return;
  if (d.melee) {
    P.cool = d.rate; P.swing = .35; A.shot('swing');
    const o = G.aimO(), dir = G.aimD(), h = G.ray(o, dir, d.range);
    setTimeout(() => {
      if (h.e && h.e.alive) { h.e.hurt(d.dmg, h.part); A.hit(); G.spark(o.x + dir.x * h.t, o.y + dir.y * h.t, o.z + dir.z * h.t, 0xffffff, 5, 2); P.shake = .12; }
      else if (h.t < d.range) { A.tone(300, .1, 'square', .15); G.spark(o.x + dir.x * h.t, o.y + dir.y * h.t, o.z + dir.z * h.t, 0xffe0a0, 4, 2); }
    }, 120);
    G.noise(P.x, P.z, 6);
    return;
  }
  if (!d.inf && P.clip[w] <= 0) { A.shot('empty'); P.cool = .3; if (P.ammo[d.ammo] > 0) G.reload(); return; }
  if (!d.inf) P.clip[w]--; P.cool = d.rate;
  A.shot(d.snd);
  if (!d.beam) { P.recoil = w === 'shotgun' ? .14 : .06; P.pitch += w === 'shotgun' ? .035 : .012; if (G.vm.flash) { G.vm.flash.visible = true; G.vm.flash.scale.setScalar(w === 'shotgun' ? 2 : 1); } J.mLight.intensity = 2.4; J.mLight.position.copy(J.cam.position); }
  G.noise(P.x, P.z, d.beam ? 8 : 28);
  const o = G.aimO(), base = G.aimD().clone();
  if (d.proj) { G.flare(o, base); return; }
  const n = d.pel || 1;
  for (let i = 0; i < n; i++) {
    const dir = base.clone();
    if (d.spread) { dir.x += J.rnd(-1, 1) * d.spread; dir.y += J.rnd(-1, 1) * d.spread; dir.z += J.rnd(-1, 1) * d.spread; dir.normalize(); }
    const h = G.ray(o, dir, d.range || 120);
    const hx = o.x + dir.x * h.t, hy = o.y + dir.y * h.t, hz = o.z + dir.z * h.t;
    if (h.e) { h.e.hurt(d.dmg * (h.part === 'head' ? 1.6 : 1), h.part); G.spark(hx, hy, hz, 0xd8c8a0, 3, 2.5); if (i === 0) A.hit(); }
    else if (h.t < (d.range || 120)) {
      G.spark(hx, hy, hz, d.beam ? 0x80d8ff : 0xffd080, d.beam ? 2 : 3, 2);
      if (h.box && h.box.brk && d.beam) { const b = h.box.brk; b.hp -= d.dmg; b.m.scale.setScalar(.85 + .15 * Math.max(0, b.hp / 60)); if (b.hp <= 0) G.breakIt(b); }
    }
    if (d.beam) { P.beam = .09; P.beamTo = [hx, hy, hz]; }
  }
};
G.breakIt = (b) => {
  if (!b.on) return; b.on = false; b.col.on = false; G.L.root.remove(b.m); A.nz(.6, .4, 2500, .5); A.tone(1800, .4, 'triangle', .1, 0, 600);
  for (let i = 0; i < 10; i++) G.spark(b.x + J.rnd(-.5, .5), J.rnd(.3, b.h), b.z + J.rnd(-.5, .5), 0xcfefff, 1, 3);
  if (b.nav !== undefined) { G.L.nav[b.nav] = 1; G.L.flowCache = {}; }
  if (b.onBreak) b.onBreak();
};
G.reload = () => {
  const w = P.cur, d = J.WPN[w]; if (!d || !d.mag || d.inf || P.reload > 0) return;
  if (P.clip[w] >= d.mag || P.ammo[d.ammo] <= 0) return;
  P.reload = d.rl || 1.2; A.shot('reload');
  if (P.crew === 'case' && Math.random() < .6) J.ui.say('Case O.', J.pick(['Şarjör değiştiriyorum!', 'Şarjör! Şarjör değiştiriyorum!', 'Bekle, şarjör değiştiriyorum!']), 1.8);
};
G.finishReload = () => { const w = P.cur, d = J.WPN[w]; const need = d.mag - P.clip[w], take = Math.min(need, P.ammo[d.ammo]); P.clip[w] += take; P.ammo[d.ammo] -= take; };
G.flare = (o, dir) => {
  if (G.flareObj) { J.scene.remove(G.flareObj.m); }
  const m = J.sph(.06, 5, 4, J.M('flarem', { basic: true, color: 0xff6040 }), o.x + dir.x * .6, o.y + dir.y * .6 - .1, o.z + dir.z * .6, J.scene);
  G.flareObj = { m, vx: dir.x * 22, vy: dir.y * 22 + 2, vz: dir.z * 22, life: 22, x: m.position.x, y: m.position.y, z: m.position.z, hitE: false };
};
function tickFlare(dt) {
  const f = G.flareObj; if (!f) { J.fLight.intensity = 0; return; }
  f.life -= dt;
  if (f.life <= 0) { J.scene.remove(f.m); G.flareObj = null; J.fLight.intensity = 0; return; }
  f.vy -= (P.lowG ? 2.5 : 9.8) * dt;
  const nx = f.x + f.vx * dt, ny = f.y + f.vy * dt, nz = f.z + f.vz * dt;
  const sp = Math.hypot(f.vx, f.vy, f.vz);
  if (sp > .1) {
    tmpV.set(f.vx / sp, f.vy / sp, f.vz / sp);
    const h = G.ray({ x: f.x, y: f.y, z: f.z }, tmpV, sp * dt + .05);
    if (h.e && !f.hitE) { h.e.hurt(J.WPN.flare.dmg, 'body'); h.e.burn = 4; f.hitE = true; f.vx *= -.2; f.vz *= -.2; }
    else if (h.t < sp * dt + .05) { if (h.box) { const b = h.box; if (f.x < b.x0 || f.x > b.x1) f.vx *= -.4; else if (f.z < b.z0 || f.z > b.z1) f.vz *= -.4; else f.vy *= -.3; } }
    else { f.x = nx; f.y = ny; f.z = nz; }
  }
  const g = J.groundFn(f.x, f.z);
  if (f.y < g + .05) { f.y = g + .05; f.vy *= -.25; f.vx *= .6; f.vz *= .6; }
  f.m.position.set(f.x, f.y, f.z);
  J.fLight.position.set(f.x, f.y + .3, f.z);
  J.fLight.intensity = (1.6 + Math.sin(J.T * 40) * .3 + Math.random() * .3) * Math.min(1, f.life / 3);
  if (Math.random() < .5) G.fx.push({ m: J.box(.05, .05, .05, J.M('smk', { basic: true, color: 0xff9a60 }), f.x, f.y, f.z, J.scene), vx: J.rnd(-.3, .3), vy: 1, vz: J.rnd(-.3, .3), life: .5, g: -1 });
}

/* ---------- enemies ---------- */
class Enemy {
  constructor(type, x, z, o = {}) {
    this.type = type; this.d = J.KEIS[type]; this.o = o;
    this.m = J.makeKeis(type, o.variant || 0); J.scene.add(this.m.root);
    this.x = x; this.z = z; this.y = J.groundFn(x, z); this.yaw = o.yaw || 0; this.hp = (o.hp || this.d.hp); this.maxhp = this.hp;
    this.state = o.state || 'wander'; this.alive = true; this.atk = 0; this.cd = 0; this.spd = 0; this.stun = 0; this.burn = 0; this.flee = 0;
    this.tx = x; this.tz = z; this.lost = 0; this.lastX = this.state === 'chase' ? P.x : x; this.lastZ = this.state === 'chase' ? P.z : z;
    this.jT = J.rnd(1, 4); this.seeT = 0; this.stalker = !!o.stalker; this.home = [x, z];
    this.scale = o.scale || (type === 'keis' ? .9 : 1); this.m.root.scale.setScalar(this.scale);
    this.patrol = o.patrol || null; this.pi = 0; this.wT = 0; this.sightR = o.sight || 20;
    this.vx = 0; this.vz = 0; this.progT = 0; this.progP = [x, z]; this.detour = null; this.wp = null; this.wpT = 0;
    this.orbA = Math.random() * 6.28; this.orbDir = Math.random() < .5 ? 1 : -1; this.phase = 'orbit'; this.phaseT = 0;
    this.lit = 0; this.life = o.life || 4; this.chargeCd = 2; this.searchN = 0;
    this.ttl = o.ttl !== undefined ? o.ttl : (type === 'kucuk' && G.tape !== 6 ? J.rnd(18, 26) : 0);
    this.m.root.position.set(x, this.y, z);
  }
  hitSpheres() {
    const s = this.scale, y = this.y;
    if (this.type === 'keis') return [[y + 2.4 * s, .45 * s, 'head'], [y + 1.75 * s, .28 * s, 'body'], [y + 1.2 * s, .3 * s, 'body'], [y + .5 * s, .25 * s, 'body']];
    if (this.type === 'kucuk') return [[y + this.m.body.position.y * s, .38 * s, 'head']];
    if (this.type === 'kilit') return [[y + 1.4 * s, .85 * s, 'head'], [y + .6 * s, .6 * s, 'body']];
    if (this.type === 'ana') return [[y + 8.4 * s, 2.3 * s, 'head']];
    return [[y + 1, .5, 'body']];
  }
  hurt(n, part) {
    if (!this.alive) return;
    if (this.o.invuln) { this.stun = Math.max(this.stun, .4); return; }
    if (this.type === 'ana') n *= (this.open > 0 ? 2 : .6);
    this.hp -= n; this.flinch = .15;
    if (['wander', 'search', 'idle'].includes(this.state)) { this.state = 'chase'; this.lastX = P.x; this.lastZ = P.z; }
    if (this.state === 'peek') this.vanish();
    if (this.type === 'kucuk') { this.phase = 'orbit'; this.phaseT = 0; this.cd = Math.max(this.cd, .8); }
    if (this.hp <= 0) {
      if (this.stalker || this.o.lightFlee) { this.hp = this.maxhp; this.stun = this.o.lightDespawn ? 1.2 : 4; this.state = 'stun'; A.shriek(.5, 0); if (this.o.onStun) this.o.onStun(this); if (this.o.lightDespawn) this.afterStun = 'vanish'; return; }
      this.die();
    } else if (Math.random() < .3) A.growl(.25, 0);
  }
  shatter() {
    const m = this.m; this.gone = true;
    m.root.updateMatrixWorld(true);
    const c = new THREE.Vector3(this.x, this.y + 1.1 * this.scale, this.z), meshes = [];
    m.root.traverse(o => { if (o.isMesh) meshes.push(o); });
    const big = this.type !== 'kucuk', pos = new THREE.Vector3(), q = new THREE.Quaternion(), sc = new THREE.Vector3();
    for (const o of meshes) {
      o.matrixWorld.decompose(pos, q, sc);
      const mat = Array.isArray(o.material) ? o.material[0] : o.material, d = new THREE.Mesh(o.geometry, mat.clone());
      d.position.copy(pos); d.quaternion.copy(q); d.scale.copy(sc); J.scene.add(d);
      const dir = pos.clone().sub(c); dir.y = Math.max(.2, dir.y + .6); dir.normalize();
      const v = (big ? 2.2 : 1.6) + Math.random() * 2.2;
      G.fx.push({ m: d, vx: dir.x * v + J.rnd(-.6, .6), vy: dir.y * v + J.rnd(.6, 2.2), vz: dir.z * v + J.rnd(-.6, .6), life: J.rnd(2.6, 3.6), g: 9.5, bounce: .35, r: .04, ax: J.rnd(-9, 9), az: J.rnd(-9, 9), fade: 1.1, clink: true });
    }
    // dust and rust flakes
    const flake = J.M('kflake', { basic: true, color: 0xcfc6ae });
    for (let i = 0; i < (big ? 26 : 12); i++) G.fx.push({ m: J.box(.04, .04, .04, flake, c.x + J.rnd(-.3, .3), c.y + J.rnd(-.6, .6), c.z + J.rnd(-.3, .3), J.scene), vx: J.rnd(-3, 3), vy: J.rnd(0, 4), vz: J.rnd(-3, 3), life: J.rnd(.5, 1.2), g: 6, ax: 12, az: 8 });
    J.scene.remove(m.root);
    A.thud(big ? .6 : .35); A.jingle(.5); A.tone(140, .5, 'sawtooth', .08, 0, 40, .005);
    if (this.deathL) { const l = this.deathL; let t = 0; const fade = () => { t += .05; l.i = Math.max(0, 2.6 * (1 - t * 2.5)); if (l.i > 0) setTimeout(fade, 50); }; fade(); }
    if (!P.dead) P.shake = Math.max(P.shake || 0, big ? .35 : .15);
  }
  die() {
    this.alive = false; this.deadT = 0; A.shriek(.35, 0);
    if (G.L && G.L.light) this.deathL = G.L.light(this.x, this.y + 1.4, this.z, 0xffe0a8, 0, 8, { always: true });
    if (this.o.onDie) this.o.onDie(this);
    if (this.o.drop !== false && Math.random() < (this.type === 'kucuk' ? .25 : .7) && G.L) {
      const ws = P.weapons.filter(w => J.WPN[w].ammo); const w = J.pick(ws.length ? ws : ['pistol']);
      const k = Math.random() < .25 ? 'med' : 'ammo';
      const p = G.L.pickup(this.x, this.z, k, k === 'med' ? 25 : 0, { ammo: J.WPN[w].ammo });
      if (p) p.mesh.position.y = J.groundFn(this.x, this.z);
    }
  }
  // leave and disappear (used by peeking keys and light-shy stalkers)
  vanish() {
    if (this.state === 'retreat' && this.vanishing) return;
    this.state = 'retreat'; this.vanishing = true; this.vT = 0;
    const a = Math.atan2(this.x - P.x, this.z - P.z);
    const t = this.randCell(this.x + Math.sin(a) * 10, this.z + Math.cos(a) * 10, 6);
    this.home = t;
  }
  hear(x, z, r) {
    if (['script', 'stun', 'peek', 'retreat', 'stalk'].includes(this.state) || this.o.deaf) return;
    const d = Math.hypot(x - this.x, z - this.z);
    if (d < r) { if (this.state !== 'chase') { this.state = 'search'; this.tx = x; this.tz = z; this.lost = 7; this.searchN = 2; } else { this.lastX = x; this.lastZ = z; } }
  }
  canSee() {
    if (P.hidden || P.dead || P.invis) return false;
    const dx = P.x - this.x, dz = P.z - this.z, d = Math.hypot(dx, dz);
    const range = this.sightR + (P.fl ? 6 : 0);
    if (d > range) return false;
    if (d > 3.5 && this.lit < .2) { const a = Math.atan2(dx, dz); if (Math.abs(J.angDiff(this.yaw, a)) > 1.2) return false; }
    return J.los(this.x, this.y + 1.8 * this.scale, this.z, P.x, P.y + 1.4, P.z);
  }
  /* ---- navigation ---- */
  randCell(x, z, r) {
    const L = G.L;
    for (let i = 0; i < 30; i++) {
      const a = Math.random() * 6.283, d = Math.random() * r, px = x + Math.sin(a) * d, pz = z + Math.cos(a) * d;
      if (!L.nav) { if (J.los(this.x, this.y + .6, this.z, px, this.y + .6, pz)) return [px, pz]; continue; }
      const [cx, cz] = L.cellOf(px, pz);
      if (cx >= 0 && cz >= 0 && cx < L.gw && cz < L.gh && L.nav[cz * L.gw + cx]) return L.at(cx, cz);
    }
    return [this.x, this.z];
  }
  clear(tx, tz) {
    const y = this.y + .6, dx = tx - this.x, dz = tz - this.z, d = Math.hypot(dx, dz); if (d < .05) return true;
    const r = this.d.rad * this.scale * .85, px = -dz / d * r, pz = dx / d * r;
    return J.los(this.x, y, this.z, tx, y, tz) && J.los(this.x + px, y, this.z + pz, tx + px, y, tz + pz) && J.los(this.x - px, y, this.z - pz, tx - px, y, tz - pz);
  }
  openSteer(tx, tz) {
    const dx = tx - this.x, dz = tz - this.z, d = Math.hypot(dx, dz); if (d < .1) return [tx, tz];
    const base = Math.atan2(dx, dz), y = this.y + .7, look = Math.min(d, 2.2);
    for (const off of [0, .55, -.55, 1.1, -1.1, 1.7, -1.7, 2.4, -2.4]) {
      const a = base + off * this.orbDir, ex = Math.sin(a), ez = Math.cos(a);
      if (J.rayCol(this.x, y, this.z, ex, 0, ez, look + .5) > look) return off === 0 ? [tx, tz] : [this.x + ex * 2.2, this.z + ez * 2.2];
    }
    return [tx, tz];
  }
  waypoint(tx, tz) {
    const L = G.L;
    if (!L.nav) return this.openSteer(tx, tz);
    const dist = Math.hypot(tx - this.x, tz - this.z);
    if (dist < 16 && this.clear(tx, tz)) return [tx, tz];
    const fl = L.flow(tx, tz); if (!fl) return this.openSteer(tx, tz);
    const W = L.gw, H = L.gh, [cx, cz] = L.cellOf(this.x, this.z);
    const val = (x, z) => (x < 0 || z < 0 || x >= W || z >= H) ? -1 : fl[z * W + x];
    let cur = val(cx, cz), px = cx, pz = cz, best = null;
    if (cur === 0) return [tx, tz];
    for (let s = 0; s < 5; s++) {
      let nb = null, nv = 1e9;
      for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]) {
        const v = val(px + a, pz + b); if (v < 0) continue;
        if (a && b && (val(px + a, pz) < 0 || val(px, pz + b) < 0)) continue;   // no corner cutting
        const vv = v + (a && b ? .45 : 0); if (vv < nv) { nv = vv; nb = [px + a, pz + b]; }
      }
      if (!nb || (cur >= 0 && nv >= cur)) break;
      cur = Math.floor(nv); px = nb[0]; pz = nb[1];
      const c = L.at(px, pz);
      if (s === 0 || this.clear(c[0], c[1])) best = c; else break;
      if (val(px, pz) === 0) { if (this.clear(tx, tz)) best = [tx, tz]; break; }
    }
    return best || this.openSteer(tx, tz);
  }
  moveTo(tx, tz, speed, dt) {
    const dTarget = Math.hypot(tx - this.x, tz - this.z);
    if (dTarget < .08) { this.spd = 0; this.vx *= .5; this.vz *= .5; return dTarget; }
    this.wpT -= dt;
    if (this.detour && J.T > this.detour[2]) this.detour = null;
    if (this.detour) this.wp = this.detour;
    else if (this.wpT <= 0 || !this.wp) { this.wp = this.waypoint(tx, tz); this.wpT = .18; }
    const gx = this.wp[0], gz = this.wp[1], dx = gx - this.x, dz = gz - this.z, d = Math.max(.001, Math.hypot(dx, dz));
    const sp = Math.min(speed, (this.wp === this.detour ? speed : Math.max(.6, dTarget * 3)));
    const acc = Math.min(1, dt * (this.d.fly ? 5 : 7));
    this.vx = J.lerp(this.vx, dx / d * sp, acc); this.vz = J.lerp(this.vz, dz / d * sp, acc);
    const nx = this.x + this.vx * dt, nz = this.z + this.vz * dt;
    const c = J.collide(nx, nz, this.d.rad * this.scale, this.y, 2);
    this.x = c.x; this.z = c.z;
    const v = Math.hypot(this.vx, this.vz); this.spd = v;
    if (v > .2) this.yaw += J.angDiff(this.yaw, Math.atan2(this.vx, this.vz)) * Math.min(1, dt * 9);
    // stuck detection → short random detour
    this.progT += dt;
    if (this.progT > .8) {
      const moved = Math.hypot(this.x - this.progP[0], this.z - this.progP[1]);
      if (moved < speed * .8 * .25 && dTarget > 1.2) { const r = this.randCell(this.x, this.z, 3.5); this.detour = [r[0], r[1], J.T + .9]; this.orbDir *= -1; this.wpT = 0; }
      this.progT = 0; this.progP = [this.x, this.z];
    }
    return Math.hypot(tx - this.x, tz - this.z);
  }
  litBy() { // is the player's flashlight on me?
    if (!P.fl || P.bat <= 0 || P.hidden) return false;
    const c = J.cam.position, hy = this.y + (this.type === 'kucuk' ? .8 : 2) * this.scale, dx = this.x - c.x, dy = hy - c.y, dz = this.z - c.z, d = Math.hypot(dx, dy, dz);
    if (d > 17) return false;
    const f = G.camFwd(); if ((dx * f.x + dy * f.y + dz * f.z) / d < .91) return false;
    return J.los(c.x, c.y, c.z, this.x, hy, this.z);
  }
  watched() {
    const c = J.cam.position, hy = this.y + 1.9 * this.scale, dx = this.x - c.x, dy = hy - c.y, dz = this.z - c.z, d = Math.hypot(dx, dy, dz);
    if (d > 24 || P.hidden) return false; const f = G.camFwd(); if ((dx * f.x + dy * f.y + dz * f.z) / d < .8) return false;
    return J.los(c.x, c.y, c.z, this.x, hy, this.z);
  }
  attackStart() { this.atk = this.type === 'kilit' ? .55 : this.type === 'kucuk' ? .25 : .4; }
  update(dt) {
    const m = this.m;
    if (!this.alive) {
      this.deadT += dt;
      if (this.gone) return;
      // 1) it seizes: shudders, swells, the light flares  2) it comes apart: every piece flies, bounces and fades
      const t = this.deadT, k = Math.min(1, t / .45), s = this.scale * (1 + Math.sin(t * 40) * .03 * k + k * .08);
      m.root.scale.setScalar(s);
      m.root.rotation.z = Math.sin(t * 55) * .09 * k; m.root.rotation.x = Math.sin(t * 43) * .06 * k;
      m.root.position.set(this.x + (Math.random() - .5) * .05 * k, this.y + k * .12, this.z + (Math.random() - .5) * .05 * k);
      if (this.deathL) this.deathL.i = 2.6 * k;
      if (t >= .45) this.shatter();
      return;
    }
    if (this.type === 'ana') return this.updBoss(dt);
    if (this.ttl > 0 && !['peek', 'retreat', 'script'].includes(this.state)) { this.ttl -= dt; if (this.ttl <= 0) this.vanish(); }
    const dxp = P.x - this.x, dzp = P.z - this.z, dp = Math.hypot(dxp, dzp), toP = Math.atan2(dxp, dzp);
    // metallic footsteps
    if (this.spd > .3) { this.stepD = (this.stepD || 0) + this.spd * dt; if (this.stepD > (this.type === 'kilit' ? 1.6 : this.type === 'kucuk' ? .9 : 1.15)) { this.stepD = 0; const [v, p] = A.at(this.x, this.z, 20); if (v > .01) A.enemyStep(this.type, Math.min(1, Math.sqrt(v) * 1.6), p); } }
    // it saw you get into a locker: walk over, rattle it, pull you out
    if (this.sawHide) {
      if (P.hidden !== this.sawHide || this.stun > 0) { this.sawHide = null; this.pullT = 0; }
      else {
        const lk = this.sawHide, r = this.moveTo(lk.ox, lk.oz, this.d.run * .8, dt);
        if (r < 1.3) { this.spd = 0; this.yaw += J.angDiff(this.yaw, Math.atan2(lk.x - this.x, lk.z - this.z)) * Math.min(1, dt * 8); this.pullT = (this.pullT || 0) + dt; if (Math.random() < dt * 5) { A.door(.25); A.jingle(.3); }
          if (this.pullT > 1.7) { this.sawHide = null; this.pullT = 0; G.unhide(); A.shriek(.6); A.stinger(.5); G.damage(18, this); this.state = 'chase'; this.lastX = P.x; this.lastZ = P.z; this.cd = 1.2; } }
        this.y = J.groundFn(this.x, this.z); this.m.root.position.set(this.x, this.y, this.z); this.m.root.rotation.y = this.yaw; J.animKeis(this.m, dt, this.spd, this.pullT > 0 ? 'attack' : ''); return;
      }
    }
    // keys that leave you alone for long get closer again (out of sight)
    if ((this.state === 'wander' || this.state === 'search') && !this.patrol && G.L.spot) {
      this.farT = dp > 30 ? (this.farT || 0) + dt : 0;
      if (this.farT > 14) { const s = G.L.spot(13, 22, false); if (s) { this.x = s[0]; this.z = s[1]; this.wp = null; this.detour = null; } this.farT = 0; }
    }
    this.cd -= dt; this.chargeCd -= dt; this.frozenT = Math.max(0, (this.frozenT || 0) - dt); this.flinch = Math.max(0, (this.flinch || 0) - dt);
    if (this.burn > 0) { this.burn -= dt; this.hp -= dt * 8; if (Math.random() < .3) G.spark(this.x, this.y + 1.5, this.z, 0xff7030, 1, 1); if (this.hp <= 0) this.die(); }
    // jingle: the keys are heard before they are seen
    this.jT -= dt;
    if (this.jT <= 0) { const [v, p] = A.at(this.x, this.z, 22); A.jingle(Math.sqrt(v) * (this.state === 'chase' ? 1.1 : .75), p); this.jT = this.state === 'chase' ? J.rnd(.5, 1.1) : J.rnd(1.8, 4); }
    // between the chases a Keis is not silent: a low throat rattle and, now and then, a whispered "keys"
    this.vT = (this.vT === undefined ? J.rnd(2, 5) : this.vT) - dt;
    if (this.vT <= 0 && this.state !== 'script' && this.state !== 'chase') {
      const [v, p] = A.at(this.x, this.z, 20); this.vT = J.rnd(4, 8);
      if (v > .003) { const k = Math.sqrt(v), low = this.type === 'kilit' || this.type === 'ana'; A.growl((low ? .55 : .35) * k, p); if (Math.random() < .45) { const hid = !J.los(J.cam.position.x, J.cam.position.y, J.cam.position.z, this.x, this.y + 1.5, this.z); A.kies({ vol: .22 * k, pan: p, seg: 'B', rate: this.type === 'kucuk' ? 1.35 : low ? .75 : 1, muffled: hid, filter: hid ? 'metal' : 'none' }); } }
    }
    // flashlight
    const lit = this.state !== 'script' && this.litBy();
    this.lit = lit ? this.lit + dt : Math.max(0, this.lit - dt * .6);
    this.cover = Math.max(0, (this.cover || 0) - dt); this.lightCd = Math.max(0, (this.lightCd || 0) - dt);
    if (this.o.lightFlee && this.lit > .55 && !['retreat', 'script', 'stun'].includes(this.state)) {
      A.shriek(.45, A.at(this.x, this.z)[1]); this.lit = 0;
      if (this.o.lightDespawn) { this.stun = .6; this.state = 'stun'; this.afterStun = 'vanish'; this.cover = .9; if (this.o.onLight) this.o.onLight(this); }
      else { this.flee = 4; this.cover = 4; }
      if (J.hap) J.hap('flinch', this);
    }
    // the big ones cannot stand the light in their face: hands over it, and away, for a moment. Then the light only makes them flinch for a while.
    else if (this.type === 'keis' && !this.o.lightFlee && this.lit > .5 && this.lightCd <= 0 && !['retreat', 'script', 'stun', 'peek'].includes(this.state)) {
      A.shriek(.5, A.at(this.x, this.z)[1]); this.lit = 0; this.atk = 0;
      this.flee = 2.8; this.cover = 2.8; this.lightCd = ({ easy: 5, normal: 7, hard: 10 })[J.set.diff] || 7;
      if (J.hap) J.hap('flinch', this);
    }
    if (this.state === 'peek' && (this.lit > .25 || dp < 6)) this.vanish();
    // flare repels
    const f = G.flareObj;
    if (f && this.state !== 'script' && this.type !== 'kilit' && Math.hypot(f.x - this.x, f.z - this.z) < 7.5) { if (this.flee <= 0) A.shriek(.2, A.at(this.x, this.z)[1]); this.flee = 2.5; }
    let mode = '';
    const st = this.state;
    if (st === 'script') { mode = this.scriptMode || 'still'; if (this.goal) { const r = this.moveTo(this.goal[0], this.goal[1], this.goal[2] || this.d.walk, dt); if (r < .3) { this.goal = null; this.spd = 0; } } else this.spd = 0; }
    else if (this.stun > 0) {
      this.stun -= dt; this.spd = 0; mode = 'stun';
      if (this.stun <= 0) {
        if (this.afterStun === 'vanish') { this.afterStun = null; this.vanish(); }
        else { this.state = this.stalker && this.o.retreat ? 'retreat' : 'search'; this.tx = P.x; this.tz = P.z; this.lost = 4; this.searchN = 1; }
      }
    }
    else if (this.flee > 0) { this.flee -= dt; const nf = f && Math.hypot(f.x - this.x, f.z - this.z) < 9, a = Math.atan2(this.x - (nf ? f.x : P.x), this.z - (nf ? f.z : P.z)); this.moveTo(this.x + Math.sin(a) * 5, this.z + Math.cos(a) * 5, this.d.run * .9, dt); if (this.flee <= 0 && this.state === 'chase') this.state = 'search'; }
    else if (st === 'lurk') {
      mode = 'still'; this.spd = 0; this.lurkT = (this.lurkT || 0) + dt;
      this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 1.5);
      if ((dp < 4.5 && !P.invis) || (this.lurkT > 1 && dp < 13 && this.canSee()) || this.lit > .3 || this.flinch > 0) {
        this.state = 'chase'; this.lastX = P.x; this.lastZ = P.z; this.seeT = 1; this.lurkT = 0;
        A.stinger(.45); A.shriek(.5, A.at(this.x, this.z)[1]); A.kiesChant(.6, A.at(this.x, this.z)[1], 3, 1);
      } else if (this.lurkT > 28) { this.state = 'wander'; this.lurkT = 0; }
    }
    else if (this.o.lightFlee && (st === 'stalk' || st === 'chase') && this.watched()) {
      // looked at (but not lit): it freezes and stares, twitching. Look away and it comes faster.
      mode = 'still'; this.spd = 0; this.frozenT = 2.5; this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 3);
      if (Math.random() < dt * .6) A.jingle(.15, A.at(this.x, this.z)[1]);
    }
    else if (st === 'peek') {
      this.life -= dt; this.spd = 0; this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 4);
      if (this.life <= 0) this.vanish();
    }
    else if (st === 'retreat') {
      const r = this.moveTo(this.home[0], this.home[1], this.d.run * (this.vanishing ? 1 : .8), dt);
      if (this.vanishing) {
        this.vT += dt;
        const seen = dp < 22 && J.los(J.cam.position.x, J.cam.position.y, J.cam.position.z, this.x, this.y + 1.2, this.z);
        if (this.vT > 6 || (r < 1 && !seen) || (this.vT > 1.5 && !seen && dp > 9)) { J.scene.remove(m.root); this.alive = false; this.gone = true; if (this.o.onGone) this.o.onGone(this); return; }
      } else if (r < 1) this.state = 'wander';
    }
    else if (st === 'stalk') {
      // walks towards the player without a full chase: one strike, then it leaves
      if (P.hidden) { this.lost += dt; if (this.lost > 2.5) { this.vanish(); } }
      else this.lost = 0;
      const sees = this.canSee();
      if (this.atk > 0) {
        this.atk -= dt; mode = 'attack'; this.spd = 0; this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 10);
        if (this.atk <= 0) { this.cd = this.d.cd; if (dp < this.d.reach * this.scale + .45 && !P.hidden && !P.invis) G.damage(this.d.dmg * (this.o.dmgMul || 1), this); A.growl(.4, 0); if (this.o.oneHit) this.vanish(); }
      } else if (dp < this.d.reach * this.scale && sees && this.cd <= 0) this.attackStart();
      else if (!P.hidden) this.moveTo(P.x, P.z, this.d.walk * (this.o.stalkMul || 1.3) * (this.frozenT > 0 ? 1.6 : 1), dt);
      else this.spd = 0;
    }
    else {
      const sees = this.canSee() || (this.lit > .35 && !this.o.lightFlee);
      if (sees) {
        this.seeT += dt;
        if (st !== 'chase' && this.seeT > (dp < 6 ? 0 : .45)) { this.state = 'chase'; A.shriek(.3, A.at(this.x, this.z)[1]); if (this.type === 'keis' && G.onChase) G.onChase(this); }
        this.lastX = P.x; this.lastZ = P.z; this.lost = 0;
      } else this.seeT = 0;
      if (this.state === 'chase') this.updChase(dt, sees, dp, toP, (mm) => { mode = mm; });
      else if (this.state === 'search') {
        const r = this.moveTo(this.tx, this.tz, this.d.walk * 1.7, dt);
        this.lost -= dt * (r < 1.6 ? 1 : .3);
        if (r < .9) {
          this.spd = 0; this.wT -= dt; this.yaw += dt * 1.8 * this.orbDir; mode = 'still';
          if (this.wT <= 0) { this.wT = J.rnd(1, 2); if (this.searchN-- > 0) { const c = this.randCell(this.tx, this.tz, 7); this.tx = c[0]; this.tz = c[1]; } }
        }
        if (this.lost <= 0) this.state = 'wander';
      } else { // wander / patrol / hunt
        if (this.patrol) {
          const t = this.patrol[this.pi]; const r = this.moveTo(t[0], t[1], this.d.walk, dt);
          if (r < .9) { this.wT += dt; this.spd = 0; if (this.wT > 2) { this.wT = 0; this.pi = (this.pi + 1) % this.patrol.length; } }
        } else if (this.o.hunt) this.moveTo(P.x, P.z, this.d.walk * 1.5, dt);
        else {
          this.wT -= dt;
          if (this.type === 'keis' && !this.o.lightFlee && !this.patrol && (this.huntT = (this.huntT || J.rnd(14, 22)) - dt) <= 0) { this.huntT = J.rnd(16, 26) * (J.set.diff === 'easy' ? 1.5 : J.set.diff === 'hard' ? .7 : 1); const c = this.randCell(P.x, P.z, 5); this.state = 'search'; this.tx = c[0]; this.tz = c[1]; this.lost = 9; this.searchN = 3; A.enemyStep('keis', .5, A.at(this.x, this.z)[1]); return; }
          if (this.wT <= 0) { this.wT = J.rnd(5, 9); this.toLurk = false; const s = this.type === 'keis' && Math.random() < .35 && G.L.spot ? G.L.spot(7, 14, false) : null; const c = s || this.randCell(this.home[0], this.home[1], 12); this.tx = c[0]; this.tz = c[1]; if (s) { this.toLurk = true; this.wT = 20; } }
          const r = this.moveTo(this.tx, this.tz, this.d.walk * (this.toLurk ? 1.4 : 1), dt); if (r < .7) { this.spd = 0; if (this.toLurk) { this.toLurk = false; this.state = 'lurk'; this.lurkT = 0; } }
        }
      }
    }
    // separation
    for (const o of G.ens) if (o !== this && o.alive && o.type !== 'ana') { const dx = this.x - o.x, dz = this.z - o.z, d = Math.hypot(dx, dz), r = (this.d.rad + o.d.rad) * .9; if (d < r && d > .01) { this.x += dx / d * (r - d) * .5; this.z += dz / d * (r - d) * .5; } }
    this.y = J.groundFn(this.x, this.z);
    m.root.position.set(this.x, this.y, this.z); m.root.rotation.y = this.yaw;
    if (this.type !== 'kucuk' && m.head && dp < 14 && this.state !== 'script') m.head.rotation.y = J.clamp(J.angDiff(this.yaw, toP), -1, 1) * .8;
    if (this.lit > .1 && this.o.lightFlee) mode = 'stun';
    if (this.type === 'keis' && this.state !== 'script' && (this.cover > 0 || (this.lit > .15 && this.o.lightFlee))) mode = 'cover';
    J.animKeis(m, dt, this.spd, mode);
  }
  updChase(dt, sees, dp, toP, setMode) {
    if (sees && this.type === 'keis') { this.lvx = P.vx || 0; this.lvz = P.vz || 0; }
    if (!sees) { const nearLast = Math.hypot(this.lastX - this.x, this.lastZ - this.z) < 1.6; this.lost += P.hidden ? dt : dt * (nearLast ? 2 : .25); if (this.lost > (P.hidden ? 1.5 : 6)) { this.state = 'search'; const k = this.type === 'keis' ? 1.6 : 0; const c = this.randCell(this.lastX + (this.lvx || 0) * k, this.lastZ + (this.lvz || 0) * k, 2); this.tx = c[0]; this.tz = c[1]; this.lost = this.type === 'keis' ? 11 : 8; this.searchN = this.type === 'keis' ? 5 : 3; return; } }
    const lead = sees ? Math.min(.7, dp / 8) : 0;
    const tx = sees ? P.x + (P.vx || 0) * lead : this.lastX, tz = sees ? P.z + (P.vz || 0) * lead : this.lastZ;
    const reach = this.d.reach * this.scale;
    // attack wind-up (with a small lunge)
    if (this.atk > 0) {
      this.atk -= dt; setMode('attack'); this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 10);
      if (dp > .9) this.moveTo(P.x, P.z, this.type === 'kucuk' ? this.d.run * 1.4 : 1.6, dt); else this.spd = 0;
      if (this.atk <= 0) {
        this.cd = this.d.cd;
        if (dp < reach + .45 && !P.hidden && !P.invis) { G.damage(this.d.dmg * (this.o.dmgMul || 1), this); if (this.type === 'kucuk') { this.phase = 'orbit'; this.phaseT = 0; } }
        A.growl(.3, 0);
      }
      return;
    }
    // padlock brute: charge
    if (this.type === 'kilit') {
      if (this.charge) {
        this.charge.t -= dt; setMode('attack');
        const ox = this.x, oz = this.z, sp = this.d.run * 2.6;
        const c = J.collide(this.x + this.charge.dx * sp * dt, this.z + this.charge.dz * sp * dt, this.d.rad, this.y, 2);
        this.x = c.x; this.z = c.z; this.spd = sp;
        if (dp < reach + .3) { G.damage(this.d.dmg * 1.2, this); P.vx = (P.vx || 0) + this.charge.dx * 7; P.vz = (P.vz || 0) + this.charge.dz * 7; P.shake = .5; this.charge = null; this.cd = this.d.cd; return; }
        if (c.hit && Math.hypot(this.x - ox, this.z - oz) < sp * dt * .4) { A.thud(.6); P.shake = .3; this.stun = 1.8; this.charge = null; return; }
        if (this.charge.t <= 0) this.charge = null;
        return;
      }
      if (sees && dp > 4 && dp < 13 && this.chargeCd <= 0 && this.clear(P.x, P.z)) {
        this.chargeCd = 6; A.growl(.6, 0); this.charge = { t: 1.5, dx: (P.x - this.x) / dp, dz: (P.z - this.z) / dp }; this.yaw = toP; return;
      }
    }
    // small keys: orbit, then dive
    if (this.type === 'kucuk' && sees) {
      this.phaseT += dt;
      if (this.phase === 'orbit') {
        this.orbA += dt * 1.3 * this.orbDir;
        const r = 3.4 + Math.sin(this.phaseT * 2) * .6;
        this.moveTo(P.x + Math.sin(this.orbA) * r, P.z + Math.cos(this.orbA) * r, this.d.run * .75, dt);
        this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 6);
        if (this.cd <= 0 && this.phaseT > 1.2 && Math.random() < dt * 1.5) { this.phase = 'dive'; this.phaseT = 0; A.kies(.25, A.at(this.x, this.z)[1], 1.7); }
      } else {
        this.moveTo(P.x, P.z, this.d.run * 1.3, dt);
        if (dp < reach) this.attackStart();
        if (this.phaseT > 1.6) { this.phase = 'orbit'; this.phaseT = 0; }
      }
      return;
    }
    if (dp < reach && sees && this.cd <= 0) { this.attackStart(); return; }
    const smart = this.type === 'keis' && !this.o.lightFlee, seen = smart && this.watched();
    const sp = this.d.run * (this.o.spdMul || 1) * (this.flinch > 0 ? .3 : 1) * (smart ? (seen ? .82 : 1.32) : 1);
    if (dp > .9 * this.scale || !sees) this.moveTo(tx, tz, sp, dt); else { this.spd = 0; this.yaw += J.angDiff(this.yaw, toP) * Math.min(1, dt * 8); }
    if (!sees && Math.hypot(tx - this.x, tz - this.z) < .8) { this.state = 'search'; this.tx = tx; this.tz = tz; this.lost = 7; this.searchN = 3; }
  }
  updBoss(dt) {
    const m = this.m; this.t = (this.t || 0) + dt;
    this.cd -= dt; this.open = Math.max(0, (this.open || 0) - dt);
    const dp = Math.hypot(P.x - this.x, P.z - this.z), D = ({ easy: .7, normal: 1, hard: 1.3 })[J.set.diff] || 1;
    m.root.rotation.y = Math.atan2(P.x - this.x, P.z - this.z) * .3;
    const ring = (r0, r1, col, op = .6) => { const g = new THREE.Mesh(new THREE.RingGeometry(r0, r1, 24), J.M('bossfx' + col, { basic: true, color: col, op, dw: false })); g.rotation.x = -Math.PI / 2; J.scene.add(g); return g; };
    const finish = () => { this.cd = (this.hp < this.maxhp * .4 ? 1.8 : 2.6) / D; this.open = 1.6; if (this.atkFx) for (const f of this.atkFx) J.scene.remove(f); this.atkFx = null; this.atkK = null; };
    if (this.atkK) {
      const k = this.atkK; k.t -= dt;
      for (const f of this.atkFx) if (f.material.opacity !== undefined) f.material.opacity = .35 + Math.sin(J.T * 30) * .25;
      if (k.type === 'slam' && k.t <= 0) { A.boom(.6); P.shake = .6; G.spark(k.x, this.y + .2, k.z, 0xcfefff, 14, 5); if (Math.hypot(P.x - k.x, P.z - k.z) < 3.2) G.damage(this.d.dmg * .8, this); finish(); }
      else if (k.type === 'wave' && k.t <= 0) {      // an expanding shock ring: jump over it
        k.r = (k.r || 1) + dt * 9; const f = this.atkFx[0]; J.scene.remove(f); this.atkFx[0] = ring(k.r - .5, k.r, 0xff5020, .7); this.atkFx[0].position.set(this.x, .08, this.z);
        const d = Math.hypot(P.x - this.x, P.z - this.z); if (!k.hit && Math.abs(d - k.r) < .6 && P.onG) { k.hit = true; G.damage(this.d.dmg * .5, this); P.shake = .4; }
        if (k.r > 26) finish();
      }
      else if (k.type === 'rain' && k.t <= 0) {      // keys fall on the marked spots
        A.nz(.4, .3, 2600, 1); for (const s of k.spots) { G.spark(s[0], 3, s[1], 0xd8c070, 6, 3); if (Math.hypot(P.x - s[0], P.z - s[1]) < 1.1) { G.damage(this.d.dmg * .45, this); break; } } A.jingle(.6); finish();
      }
      else if (k.type === 'line' && k.t <= 0) {      // a thrust along the marked line: step sideways
        const ux = Math.sin(k.a), uz = Math.cos(k.a), px = P.x - this.x, pz = P.z - this.z, along = px * ux + pz * uz, side = Math.abs(px * uz - pz * ux);
        A.growl(.7, 0); A.boom(.4); if (along > 0 && along < 24 && side < 1.2) G.damage(this.d.dmg * .7, this); finish();
      }
    } else if (this.cd <= 0 && dp < 34 && !P.dead && this.y > -1) {
      const pool = ['slam', 'wave', 'rain', 'line'], type = pool[(this.atkI = ((this.atkI || 0) + 1 + (Math.random() < .3 ? 1 : 0)) % 4)];
      const tele = (type === 'slam' ? 1.2 : type === 'wave' ? .9 : type === 'rain' ? 1.3 : 1.0) / Math.sqrt(D);
      this.atkK = { type, t: tele }; this.atkFx = [];
      if (type === 'slam') { const g = ring(2.6, 3.2, 0xff2010); g.position.set(P.x, J.groundFn(P.x, P.z) + .06, P.z); this.atkK.x = P.x; this.atkK.z = P.z; this.atkFx.push(g); }
      else if (type === 'wave') { const g = ring(.5, 1, 0xff5020); g.position.set(this.x, .08, this.z); this.atkFx.push(g); J.ui.toast('ZIPLA! (Boşluk)', 1.4); }
      else if (type === 'rain') { this.atkK.spots = []; for (let i = 0; i < 4 + Math.round(D * 2); i++) { const s = i === 0 ? [P.x, P.z] : [P.x + J.rnd(-5, 5), P.z + J.rnd(-5, 5)]; this.atkK.spots.push(s); const g = ring(.2, 1.1, 0xffc040); g.position.set(s[0], .07, s[1]); this.atkFx.push(g); } }
      else { const a = Math.atan2(P.x - this.x, P.z - this.z); this.atkK.a = a; const g = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 24), J.M('bossline', { basic: true, color: 0xff2010, op: .5, dw: false })); g.rotation.set(-Math.PI / 2, 0, -a); g.position.set(this.x + Math.sin(a) * 12, .07, this.z + Math.cos(a) * 12); this.atkFx.push(g); }
      A.growl(.6, 0);
    }
    if (this.o.spawner) this.o.spawner(this, dt);
    J.animKeis(m, dt, 0, this.atkK && this.atkK.t < .4 ? 'attack' : '');
    m.root.position.y = this.y + Math.sin(this.t * .7) * .2;
    if (m.head) m.head.scale.setScalar(this.open > 0 ? 1.08 + Math.sin(J.T * 20) * .04 : 1);
  }
}
J.Enemy = Enemy;

/* ---------- pickups ---------- */
function collect(p) {
  p.on = false; G.L.root.remove(p.mesh); G.L.flags['k' + p.id] = 1; A.pickup();
  const am = { pistol: 12, shell: 6, rifle: 30, cell: 40, flare: 2 };
  if (p.kind === 'med') { G.heal(p.amt || 35); J.ui.toast('+ Sağlık'); }
  else if (p.kind === 'bat') { P.bat = 100; J.ui.toast('Pil değiştirildi'); }
  else if (p.kind === 'o2') { P.o2 = 100; J.ui.toast('Oksijen dolduruldu'); }
  else if (p.kind === 'ammo') { const a = p.ammo || 'pistol'; P.ammo[a] += p.amt || am[a]; J.ui.toast('+ Cephane (' + ({ pistol: 'tabanca', shell: 'fişek', rifle: 'darbe', cell: 'plazma', flare: 'işaret fişeği' })[a] + ')'); }
  else if (p.kind === 'weapon') { G.give(p.w); if (p.ammoAmt) P.ammo[J.WPN[p.w].ammo] += p.ammoAmt; J.ui.toast(J.WPN[p.w].name + ' alındı · ' + (J.WORDER.indexOf(p.w) + 1)); }
  else if (p.kind === 'gold') { J.save.gold[G.tape] = 1; J.saveNow(); A.jingle(.6); A.tone(1320, .6, 'sine', .15); J.ui.toast('Altın anahtar bulundu (' + Object.keys(J.save.gold).length + '/' + (J.GOLD_TOTAL || 8) + ')', 4); G.drawHud(true); }
  if (p.onTake) p.onTake(p);
}

/* ---------- main update ---------- */
G.update = (dt) => {
  const L = G.L; if (!L || L.dead) return;
  // scripting timers
  // skipping a scene runs its script fast until the scene hands control back to the player
  if (G.ff && !L.cine) { G.ff = false; J.ui.subs = []; J.ui.drawSubs(); }
  // a tap during a conversation runs it at the same speed until nobody has spoken for half a second
  const sdt = G.ff ? dt * 40 : dt;
  for (let i = L.timers.length - 1; i >= 0; i--) { const t = L.timers[i]; t.t -= sdt; if (t.t <= 0) { L.timers.splice(i, 1); t.res(); } }
  for (let i = L.waits.length - 1; i >= 0; i--) { const w = L.waits[i]; let ok = false; try { ok = w.fn(); } catch (e) { ok = false; } if (ok) { L.waits.splice(i, 1); w.res(); } }
  for (const f of L.upd) f(dt);
  if (!L.cine && !P.dead && !G.camMode && !(+$('card').style.opacity > .6)) updPlayer(dt);
  if (G.camMode) G.camMode.tick(dt);
  // doors
  for (const d of L.doors) {
    let want = 0;
    if (!d.locked && !d.forceClosed) { if (Math.hypot(P.x - d.x, P.z - d.z) < 3) want = 1; else for (const e of G.ens) if (e.alive && e.state !== 'script' && Math.hypot(e.x - d.x, e.z - d.z) < 2.6) { want = 1; break; } }
    if (!want && !d.locked && !d.forceClosed && L.npcs) for (const n of L.npcs) if (n.goal && n.m.root.visible && Math.hypot(n.x - d.x, n.z - d.z) < 2.4) { want = 1; break; }   // crew walking through
    if (d.forceOpen) want = 1;
    const o = d.open; d.open = d.target !== undefined ? J.clamp(d.open + J.clamp(d.target - d.open, -dt, dt), 0, 1) : J.clamp(d.open + (want ? 2.2 : -2.2) * dt, 0, 1);
    if ((o === 0 && d.open > 0) || (o === 1 && d.open < 1)) { const [v, p] = A.at(d.x, d.z, 18); A.door(.25 * v, p); }
    d.g.userData.l.position.x = -d.open * CS * .48; d.g.userData.r.position.x = d.open * CS * .48;
    d.col.on = d.open < .7;
    d.g.userData.light.material = J.M('dl' + (d.locked ? 'r' : 'g'), { basic: true, color: d.locked ? 0xff3020 : 0x40ff60 });
  }
  // triggers
  for (const t of L.trigs) if (t.on && Math.hypot(P.x - t.x, P.z - t.z) < t.r && !P.dead) { t.on = !!t.repeat; t.fn(t); }
  // pickups
  for (const p of L.picks) {
    if (!p.on) continue;
    p.mesh.rotation.y += dt * 1.5;
    if (p.kind === 'gold') p.mesh.position.y = J.groundFn(p.x, p.z) + .9 + Math.sin(J.T * 2) * .08;
    if (!P.hidden && Math.hypot(P.x - p.x, P.z - p.z) < p.r && Math.abs((p.mesh.position.y) - P.y) < 2.5) collect(p);
  }
  // enemies
  for (const e of G.ens) e.update(P.freezeEn ? 0 : dt);   // freezeEn: the test copy holds them still
  if (G.ens.some(e => e.gone)) G.ens = G.ens.filter(e => !e.gone);
  tickFlare(dt);
  // fx
  for (let i = G.fx.length - 1; i >= 0; i--) {
    const f = G.fx[i]; f.life -= dt;
    if (f.life <= 0) { J.scene.remove(f.m); G.fx.splice(i, 1); continue; }
    f.vy -= f.g * dt; f.m.position.x += f.vx * dt; f.m.position.y += f.vy * dt; f.m.position.z += f.vz * dt;
    if (f.spin) f.m.rotation.y += dt * f.spin;
    if (f.ax) { f.m.rotation.x += f.ax * dt; f.m.rotation.z += (f.az || 0) * dt; }
    if (f.bounce) {
      const gy = J.groundFn(f.m.position.x, f.m.position.z) + (f.r || .05);
      if (f.m.position.y < gy) { f.m.position.y = gy; if (Math.abs(f.vy) > .6) { f.vy = -f.vy * f.bounce; if (f.clink && Math.random() < .35) A.tone(1800 + Math.random() * 900, .05, 'triangle', .025); } else f.vy = 0; f.vx *= .55; f.vz *= .55; f.ax = (f.ax || 0) * .5; f.az = (f.az || 0) * .5; }
    }
    if (f.fade && f.life < f.fade && f.m.material) { f.m.material.transparent = true; f.m.material.opacity = Math.max(0, f.life / f.fade); }
  }
  // light pool: nearest level lights to the camera
  const c = J.cam.position;
  const ls = L.lights.filter(l => l.on && (l.always || L.power)).map(l => [l, (l.x - c.x) ** 2 + (l.y - c.y) ** 2 + (l.z - c.z) ** 2]).sort((a, b) => a[1] - b[1]);
  for (let i = 0; i < J.pool.length; i++) {
    const pl = J.pool[i], e = ls[i];
    if (!e) { pl.intensity = 0; continue; }
    const l = e[0]; pl.position.set(l.x, l.y, l.z); pl.color.copy(l.color); pl.distance = l.d;
    let k = l.i;
    if (l.flick) { const n = Math.sin(J.T * 23 + l.x) * Math.sin(J.T * 7.1 + l.z); k *= n > .6 ? .15 : 1; }
    if (L.flickAll) k *= Math.random() < .3 ? .1 : 1;
    pl.intensity = k * (L.dim || 1);
    if (l.fixture) l.fixture.visible = k > .3;
  }
  J.mLight.intensity = Math.max(0, J.mLight.intensity - dt * 18);
  if (G.vm && G.vm.flash && J.mLight.intensity < 1.2) G.vm.flash.visible = false;
  // beam
  if (P.beam > 0) {
    P.beam -= dt;
    if (!G.beamM) { G.beamM = J.box(.03, .03, 1, J.M('beam', { basic: true, color: 0x8fe0ff }), 0, 0, 0, J.scene); }
    const s = J.cam.localToWorld(tmpV.set(.18, -.16, -.5)).clone(), e = new THREE.Vector3(...P.beamTo);
    G.beamM.visible = true; G.beamM.position.lerpVectors(s, e, .5); G.beamM.lookAt(e); G.beamM.scale.z = s.distanceTo(e);
  } else if (G.beamM) G.beamM.visible = false;
  // post effects
  const pu = J.post;
  pu.uRed.value = Math.max(P.hurtT * 1.6, P.hp < 35 ? (35 - P.hp) / 60 * (.6 + .4 * Math.sin(J.T * 4)) : 0);
  P.hurtT = Math.max(0, P.hurtT - dt);
  const dm = $('dmg'); dm.style.opacity = Math.max(0, (+dm.style.opacity || 0) - dt * 2);
  // chase intensity → glitch + heartbeat
  let near = 99; for (const e of G.ens) if (e.alive && e.state === 'chase') near = Math.min(near, Math.hypot(e.x - P.x, e.z - P.z));
  G.near = near;
  const want = L.glitch || 0;
  pu.uGl.value = J.lerp(pu.uGl.value, Math.max(want, near < 10 ? (10 - near) / 22 : 0), dt * 4);
  G.hbT = (G.hbT || 0) - dt; if (near < 14 && G.hbT <= 0) { A.heart(.18 + (14 - near) / 40); G.hbT = .45 + near / 20; }
  A.tickAmb(dt);
  J.ui.tick(dt);
  G.drawHud();
  drawMark(L);
  fear(dt);
};
/* ---------- fear: "kies kies kies" whispers, red screen edges, glitching KIES words ---------- */
function fear(dt) {
  let d = 99, src = null;
  for (const e of G.ens) {
    if (!e.alive || e.state === 'script' || (e.state === 'retreat' && e.vanishing) || (e.type === 'ana' && e.y < -1)) continue;
    const dd = Math.hypot(e.x - P.x, e.z - P.z) * (e.state === 'peek' ? 1.5 : 1);
    if (dd < d) { d = dd; src = e; }
  }
  if (G.L.cine) d = 99;
  G.fearD = d;
  G.redK = J.lerp(G.redK || 0, J.clamp((15 - d) / 12, 0, 1), Math.min(1, dt * 3));
  $('kred').style.opacity = (G.redK * (.78 + .22 * Math.sin(J.T * (4 + G.redK * 6)))).toFixed(3);
  G.kiesT = (G.kiesT || 1) - dt;
  if (src && d < 19 && G.kiesT <= 0) {
    const [v, p] = A.at(src.x, src.z, 24);
    const muff = !J.los(J.cam.position.x, J.cam.position.y, J.cam.position.z, src.x, src.y + 1.5, src.z);
    A.kiesChant(.14 + v * .6, p, d < 7 ? 3 : 2, src.type === 'kucuk' ? 1.45 : src.type === 'kilit' ? .7 : src.type === 'ana' ? .5 : 1, muff);
    G.kiesT = J.lerp(1.1, 4.5, J.clamp(d / 19, 0, 1)) + Math.random() * .7;
  }
  if (d < 12 && Math.random() < dt * (12 - d) / 12 * 6) kiesWord(1 - d / 12);
}
function kiesWord(k) {
  const box = $('ktxt'); if (box.childElementCount > 16) return;
  const b = document.createElement('b');
  b.textContent = J.pick(['KIES', 'KIES', 'KIES', 'K I E S', 'KİES', 'KIESKIES', 'kies', 'KIES KIES KIES', 'KİİİES', 'K1ES']);
  b.style.fontSize = (26 + Math.random() * 100 * k + 14) + 'px';
  b.style.left = (Math.random() * 88) + 'vw'; b.style.top = (Math.random() * 86) + 'vh';
  b.style.transform = `rotate(${J.rnd(-28, 28).toFixed(1)}deg) skewX(${J.rnd(-35, 35).toFixed(1)}deg) scale(${J.rnd(.6, 2.3).toFixed(2)},${J.rnd(.5, 1.5).toFixed(2)})`;
  b.style.opacity = (.3 + k * .65).toFixed(2); b.style.letterSpacing = J.rnd(-4, 34).toFixed(0) + 'px';
  if (Math.random() < .3) b.style.color = '#f2ece0';
  if (Math.random() < .25) b.style.filter = 'blur(1.6px)';
  box.appendChild(b); setTimeout(() => b.remove(), 140 + Math.random() * 700);
}
G.clearFear = () => { $('ktxt').innerHTML = ''; $('kred').style.opacity = 0; G.redK = 0; };
const mv = new THREE.Vector3();
const tagV = new THREE.Vector3();
function drawTags(L) {
  if (J.tagSkin) J.tagSkin(J.padKey ? J.padKey('a') : 'E');
  const box = $('tags'); if (!box) return; box.innerHTML = '';
  if (!J.set.marker || L.cine || G.camMode || P.hidden || !L.ints) return;
  const fr = J.frame || { w: innerWidth, h: innerHeight }; let n = 0;
  for (const it of L.ints) {
    if (n > 5 || !it.on || (it.cond && !it.cond())) continue;
    const d = Math.hypot(it.x - J.cam.position.x, it.y - J.cam.position.y, it.z - J.cam.position.z); if (d > Math.max(it.r * 1.8, 3.5)) continue;
    tagV.set(it.x, it.y, it.z).project(J.cam); if (tagV.z > 1 || Math.abs(tagV.x) > 1 || Math.abs(tagV.y) > 1) continue;
    const b = document.createElement('i'); b.style.left = ((tagV.x * .5 + .5) * fr.w) + 'px'; b.style.top = ((-tagV.y * .5 + .5) * fr.h) + 'px'; box.appendChild(b); n++;
  }
}
function drawMark(L) {
  const el = $('mark');
  let g = J.set.marker && L.goalFn && !L.cine && !G.camMode && !P.hidden ? L.goalFn() : null;
  if (!g && J.set.marker && !L.cine && !G.camMode && !P.hidden && L.ints) { let bd = 1e9; for (const it of L.ints) { if (!it.on || it.noMark || (it.cond && !it.cond())) continue; const d = Math.hypot(it.x - P.x, it.z - P.z); if (d < bd) { bd = d; g = [it.x, it.y, it.z]; } } }
  drawTags(L);
  if (!g) { el.classList.add('hide'); return; }
  if (g.length === 2) g = [g[0], J.groundFn(g[0], g[1]) + 1.2, g[1]];
  const d = Math.hypot(g[0] - P.x, g[2] - P.z);
  if (d < 2.2) { el.classList.add('hide'); return; }
  el.classList.remove('hide');
  mv.set(g[0], g[1], g[2]).project(J.cam);
  const W = J.frame ? J.frame.w : innerWidth, H = J.frame ? J.frame.h : innerHeight;
  let x = mv.x, y = mv.y, edge = false;
  if (mv.z > 1) { x = -x; y = -y; edge = true; }
  if (Math.abs(x) > .92 || Math.abs(y) > .85) edge = true;
  if (mv.z > 1) { x = x < 0 ? -.9 : .9; y = 0; } else if (edge) { const k = Math.max(Math.abs(x) / .9, Math.abs(y) / .7, 1e-3); x /= k; y /= k; }
  el.classList.toggle('edge', edge);
  el.style.transform = `translate(${(x * .5 + .5) * W}px,${(-y * .5 + .5) * H}px) translate(-50%,-50%)`;
  el.lastElementChild.textContent = Math.round(d) + ' m';
}

function updPlayer(dt) {
  const L = G.L, k = J.keys, sens = .0022 * (+J.set.sens || 1), rtL = false;
  P.yaw -= J.mouse.dx * sens; P.pitch -= J.mouse.dy * sens; P.pitch = J.clamp(P.pitch, -1.45, 1.45);
  if (P.seat) { const s = P.seat; P.yaw = s.yaw + J.clamp(J.angDiff(s.yaw, P.yaw), -s.range, s.range); P.pitch = J.clamp(P.pitch, -(s.down || 1.1), s.up || .9); }
  if (J.pressed.KeyF) { P.fl = !P.fl; A.torch(P.fl); }
  // interactions
  let best = null, bd = 99; const fw = G.camFwd();
  for (const it of L.ints) {
    if (!it.on || (it.cond && !it.cond())) continue;
    const dx = it.x - J.cam.position.x, dy = it.y - J.cam.position.y, dz = it.z - J.cam.position.z, d = Math.hypot(dx, dy, dz);
    if (d > it.r) continue;
    const dot = (dx * fw.x + dy * fw.y + dz * fw.z) / Math.max(.01, d);
    if (dot < (d < 1 ? .2 : .72)) continue;
    if (d < bd) { bd = d; best = it; }
  }
  const pk = J.padKey ? J.padKey('a') : 'E', EK = pk !== 'E' ? '[' + pk + '] ' : (J.WPN && J.WPN[P.cur] ? '[E] ' : '[E / tık] ');
  if (P.hidden) { $('prompt').textContent = EK + 'Dolaptan çık'; if (J.pressed.KeyE) G.unhide(); }
  else if (best) {
    { const t = (best.locked ? '' : EK) + (typeof best.label === 'function' ? best.label() : best.label); if ($('prompt').textContent !== t && $('prompt')._src !== t) { $('prompt')._src = t; $('prompt').textContent = t; } }
    if (best.hold) {
      J.show('hold', true);
      const clk = !J.WPN[P.cur];
      if (J.set.holdToggle && (J.pressed.KeyE || (clk && J.mouse.click))) best.tog = !best.tog;
      if (J.set.holdToggle ? best.tog : (k.KeyE || (clk && J.mouse.down))) { best.prog += dt / best.hold; if (Math.random() < dt * 6) A.tone(400 + best.prog * 600, .04, 'square', .05); if (best.prog >= 1) { best.prog = 0; if (best.once !== false) best.on = false; best.fn(best); } }
      else best.prog = Math.max(0, best.prog - dt);
      $('hold').firstElementChild.style.width = (best.prog * 100) + '%';
    } else { J.show('hold', false); if (J.pressed.KeyE || (J.mouse.click && !J.WPN[P.cur])) { J.mouse.click = false; if (best.once) best.on = false; best.fn(best); } }
  } else { $('prompt').textContent = ''; $('prompt')._src = ''; J.show('hold', false); }
  if (P.hidden) { P.fl = false; placeCam(dt, 0); return; }
  if (P.seat || P.frozen) { P.vx = P.vz = 0; placeCam(dt, 0); return; }
  // weapons
  const ws = P.weapons;
  for (let i = 0; i < ws.length; i++) if ((J.pressed['Digit' + (i + 1)] || J.pressed['Numpad' + (i + 1)]) && P.cur !== ws[i]) G.equip(ws[i]);
  if (J.pressed.KeyQ && P.prev && ws.includes(P.prev)) G.equip(P.prev);
  if (J.mouse.wheel && ws.length > 1) { const i = ws.indexOf(P.cur); G.equip(ws[(i + (J.mouse.wheel > 0 ? 1 : ws.length - 1)) % ws.length]); }
  if (J.pressed.KeyR) G.reload();
  P.cool -= dt;
  if (P.reload > 0) { P.reload -= dt; if (P.reload <= 0) G.finishReload(); }
  const wd = J.WPN[P.cur];
  if (wd && (J.mouse.click || (wd.auto && J.mouse.down))) G.fire();
  // movement
  let mx = 0, mz = 0;
  if (k.KeyW || k.ArrowUp) mz -= 1; if (k.KeyS || k.ArrowDown) mz += 1; if (k.KeyA || k.ArrowLeft) mx -= 1; if (k.KeyD || k.ArrowRight) mx += 1;
  if (J.tmove && (J.tmove.x || J.tmove.y)) { mx = J.tmove.x; mz = J.tmove.y; }   // touch stick: analog, slow when pushed a little
  const ml = Math.hypot(mx, mz); if (ml > 1) { mx /= ml; mz /= ml; }
  const run = (k.ShiftLeft || k.ShiftRight) && ml > 0 && P.st > 1 && !P.limp;
  if (run) P.st = Math.max(0, P.st - dt * 7.5); else P.st = Math.min(100, P.st + dt * (ml ? 14 : 22));
  if (P.st <= 1) P.tired = 2; if (P.tired > 0) P.tired -= dt;
  P.brT = (P.brT || 0) - dt; if ((P.useO2 || !rtL) && P.st < 35 && P.brT <= 0) { A.breath(.05 + (35 - P.st) / 300, P.st < 15); P.brT = P.st < 15 ? .8 : 1.3; }
  let sp = (run && !(P.tired > 0) ? (rtL ? 4.6 : 5.7) : (rtL ? 2.7 : 3.1)) * (P.eye && P.eye < 1 ? .45 : 1) * P.speed * (P.limp ? .78 : 1) * (P.lowG ? .85 : 1);
  if (P.reload > 0) sp *= .85;
  const s = Math.sin(P.yaw), c = Math.cos(P.yaw);
  const vx = (mx * c + mz * s) * sp, vz = (-mx * s + mz * c) * sp;
  const acc = P.onG ? 12 : (P.lowG ? 1.5 : 3);
  P.vx = J.lerp(P.vx || 0, vx, Math.min(1, dt * acc)); P.vz = J.lerp(P.vz || 0, vz, Math.min(1, dt * acc));
  let nx = P.x + P.vx * dt, nz = P.z + P.vz * dt;
  if (!P.noclip) { const cc = J.collide(nx, nz, .33, P.y, 1.75); nx = cc.x; nz = cc.z; }
  if (L.bounds && !P.noclip) { nx = J.clamp(nx, L.bounds[0], L.bounds[2]); nz = J.clamp(nz, L.bounds[1], L.bounds[3]); }
  if (L.nav && L.navClamp && !P.noclip) { const [cx, cz] = L.cellOf(nx, nz); if (cx < 0 || cz < 0 || cx >= L.gw || cz >= L.gh) { nx = P.x; nz = P.z; } }
  const moved = Math.hypot(nx - P.x, nz - P.z);
  P.x = nx; P.z = nz;
  // vertical
  const g = J.groundAt(P.x, P.z, P.y);
  if (J.pressed.Space && P.onG && P.st > 6 && !L.noJump) { P.vy = P.lowG ? 4.2 : 4.6; P.onG = false; P.st = Math.max(0, P.st - 7); if (P.useO2) P.o2 = Math.max(0, P.o2 - 1.5); }
  if (P.fly) { P.vy = 0; P.y += ((k.Space ? 1 : 0) - (k.KeyC || k.ControlLeft ? 1 : 0)) * 5 * dt; if (!P.noclip) P.y = Math.max(P.y, g); }   // test copy: flying
  else P.vy -= (P.lowG ? 2.6 : 14) * dt, P.y += P.vy * dt;
  if (P.fly) P.onG = P.y <= g + .01;
  else if (P.y <= g) { if (!P.onG && P.vy < -6) { A.thud(.25); P.shake = .12; } P.y = g; P.vy = 0; P.onG = true; }
  else if (P.y - g > .3) P.onG = false;
  if (P.onG && g > P.y - .6 && g < P.y) P.y = g;
  const ceil = L.ceilAt(P.x, P.z) - .12; if (!P.noclip && P.y + (P.eye ? P.eye + .18 : 1.8) > ceil) { P.y = Math.max(g, ceil - 1.8); if (P.vy > 0) P.vy = -.5; }
  // noise & footsteps
  if (P.onG && moved > 0) {
    P.stepD += moved; const sl = run ? 2.1 : 1.6;
    if (P.stepD > sl) { P.stepD = 0; A.step(L.surf ? L.surf(P.x, P.z) : 'metal', run ? .4 : .26); if (run) G.noise(P.x, P.z, 11); else G.noise(P.x, P.z, 3.5); }
  }
  // flashlight battery
  if (P.fl) { P.bat = Math.max(0, P.bat - dt * (L.batDrain || .55)); }
  // oxygen
  if (P.useO2) { P.o2 = Math.max(0, P.o2 - dt * (L.o2Drain || .8) * (run ? 2.2 : 1)); if (P.o2 <= 0) { P.o2t = (P.o2t || 0) + dt; if (P.o2t > 1) { P.o2t = 0; G.damage(8); } } }
  placeCam(dt, moved / Math.max(dt, 1e-4));
}
function placeCam(dt, speed) {
  P.bob += dt * speed * 2.1;
  const bobY = speed > .5 && P.onG ? Math.sin(P.bob) * .045 : 0, bobX = speed > .5 && P.onG ? Math.cos(P.bob * .5) * .03 : 0;
  P.shake = Math.max(0, P.shake - dt);
  const sh = P.shake * .25;
  J.cam.position.set(P.x + bobX * Math.cos(P.yaw), P.y + (P.eye || 1.62) + bobY + J.rnd(-sh, sh), P.z - bobX * Math.sin(P.yaw));
  P.recoil = Math.max(0, P.recoil - dt * .8);
  J.cam.rotation.set(P.pitch + J.rnd(-sh, sh) * .3, P.yaw + J.rnd(-sh, sh) * .3, (P.roll || 0) + (P.limp ? Math.sin(P.bob * .5) * .02 : 0));
  // flashlight
  const on = P.fl && P.bat > 0;
  J.flash.intensity = on ? (P.bat < 15 ? (Math.random() < .2 ? .2 : 1.2) : 1.5) : 0;
  // view model sway
  if (G.vm) {
    const g = G.vm.g, b = G.vm.base || [0, 0, 0], tgtY = (P.reload > 0 ? -.3 : 0) + b[1];
    g.position.y = J.lerp(g.position.y, tgtY + bobY * .5, Math.min(1, dt * 10));
    g.position.x = b[0] + bobX * .4; g.position.z = b[2] + P.recoil * .6;
    g.rotation.x = P.recoil * 1.5 + (P.reload > 0 ? .5 : 0);
    if (G.vm.swing) { P.swing = Math.max(0, P.swing - dt); const s = P.swing > 0 ? Math.sin((1 - P.swing / .35) * Math.PI) : 0; G.vm.swing.rotation.x = .2 - s * 1.4; G.vm.swing.position.x = .24 - s * .15; }
    if (G.vm.glow) G.vm.glow.scale.setScalar(P.beam > 0 ? 1.5 + Math.random() : .8);
    if (G.vm.fl) G.vm.fl.visible = true;
  }
  // the torch sits at the right edge whatever the screen shape, only with empty hands
  if (J.flVM) {
    const f = J.flVM, d = .62, hh = d * Math.tan(J.vmCam.fov * Math.PI / 360), hw = hh * J.vmCam.aspect;
    f.visible = !(G.L && G.L.cine) && !(J.WPN && J.WPN[P.cur]);
    f.position.set(hw - .15 + bobX * .3, -hh * .02 + bobY * .4, -d);
    f.rotation.set(.12, .55, 0); f.scale.setScalar(1.3);
  }
}

/* ---------- HUD ---------- */
let hudT = 0;
G.drawHud = (force) => {
  hudT -= 1; if (!force && hudT > 0) return; hudT = 6;
  const L = G.L, rt = false;
  J.show('bars', !rt); J.show('wpn', !rt);
  if (!rt) {
    $('bhp').style.width = Math.max(0, P.hp / P.maxhp * 100) + '%';
    $('bst').style.width = P.st + '%';
    $('bbat').style.width = P.bat + '%';
    J.show('o2w', !!P.useO2); $('bo2').style.width = P.o2 + '%';
    const d = J.WPN[P.cur];
    $('wn').textContent = d ? d.name : (P.fl ? 'El feneri' : '');
    $('wl').textContent = P.weapons.length > 1 ? P.weapons.map((w, i) => (w === P.cur ? '[' : '') + (i + 1) + ' ' + J.WPN[w].name + (w === P.cur ? ']' : '')).join('  ') : '';
    $('wa').textContent = d && d.inf ? '∞' : d && d.mag ? (P.reload > 0 ? '...' : P.clip[P.cur]) + ' / ' + P.ammo[d.ammo] : '';
  }
  $('gk').textContent = !rt && J.save.gold[G.tape] ? '◆ altın anahtar bulundu' : '';
  if (L && L.def) {
    const s = Math.floor(J.T - (G.t0 || 0)), base = L.clock || L.def.clock || [3, 12];
    const sec = (base[2] || 0) + s, mm = base[1] + Math.floor(sec / 60), hh = (base[0] + Math.floor(mm / 60)) % 24;
    $('tc').textContent = (L.date || L.def.date || '') + '  ' + String(hh).padStart(2, '0') + ':' + String(mm % 60).padStart(2, '0') + ':' + String(sec % 60).padStart(2, '0');
  }
};
/* ---------- special UIs: choice, terminal, camera feeds ---------- */
G.choose = (title, opts) => new Promise(res => {
  J.unlock(); G.paused = true; $('chT').textContent = title; const b = $('chB'); b.innerHTML = '';
  opts.forEach((o, i) => { const bt = document.createElement('button'); bt.textContent = o; bt.onclick = () => { J.show('choice', false); G.paused = false; J.wantLock = true; J.lock(); res(i); }; b.appendChild(bt); });
  J.show('choice', true);
});
// a reply in the middle of a conversation: the line stays on screen, the answers sit under it (1/2/3, click or tap)
G.talk = (title, opts) => (G._talkQ = (G._talkQ || Promise.resolve()).then(() => G.talk1(title, opts)));
G.talk1 = (title, opts) => new Promise(res => {
  G.quietUnlock = performance.now() + 600;
  J.unlock(); G.paused = true; J.ui.prompt('', ''); J.show('hold', false); const ch = $('choice'); ch.classList.add('talk'); $('chT').textContent = title || ''; const b = $('chB'); b.innerHTML = '';
  const done = (i) => { removeEventListener('keydown', kd, true); J.show('choice', false); ch.classList.remove('talk'); G.paused = false; G.quietUnlock = performance.now() + 600; J.wantLock = true; J.lock(); A.tone(1100, .03, 'square', .05); res(i); };
  opts.forEach((o, i) => { const bt = document.createElement('button'); const k = document.createElement('kbd'); k.textContent = i + 1; const t = document.createElement('span'); t.textContent = J.trEN ? J.trEN(o) : o; bt.append(k, t); bt.onclick = () => done(i); b.appendChild(bt); });
  const kd = (e) => { const m = /^(?:Digit|Numpad)([1-9])$/.exec(e.code); if (m && +m[1] <= opts.length) { e.preventDefault(); e.stopPropagation(); done(+m[1] - 1); } };
  addEventListener('keydown', kd, true);
  J.show('choice', true);
});
/* ---------- settling props after a level is built ----------
   Hand-placed coordinates drift from the walls and tables they were meant for. Once the level exists, consoles back onto
   the nearest wall (if one is close) and face into the room, recorders drop onto whatever is under them, and pictures sit
   flat on the wall behind them. */
J.settleProps = (L) => {
  L.root.updateMatrixWorld(true);
  const targets = [], statics = [];
  const walk = (o) => { if (o.userData.rtScreen && !o.userData.settle && o.userData.rtScreen[0] * o.userData.rtScreen[1] > .12) o.userData.settle = 'screen'; if (o.userData.settle) { targets.push(o); return; } if (o.userData.noCol) return; if (o.isMesh && o.visible && !(o.material && o.material.transparent && o.material.opacity < .5)) statics.push(o); for (const ch of o.children) walk(ch); };
  for (const ch of L.root.children) walk(ch);
  L._settle = { statics }; L.settled = true;
  J.settleNpcs(L);
  // litter that ended up under or inside a piece of furniture is taken away
  if (L._litter) for (const o of L._litter) { const p = o.position; for (const b of J.cols) { if (!b.on || b.y1 > 20) continue; if (p.x > b.x0 - .1 && p.x < b.x1 + .1 && p.z > b.z0 - .1 && p.z < b.z1 + .1) { o.visible = false; break; } } }
  L._doorMoves = J.clearDoors(L);
  if (!targets.length) return;
  const rc = new THREE.Raycaster(), o = new THREE.Vector3(), d = new THREE.Vector3();
  const withCons = statics.slice(); for (const t of targets) if (t.userData.settle === 'console') t.traverse(m => { if (m.isMesh) withCons.push(m); });
  const big = statics.filter(m => { if (!m.geometry) return false; if (!m.geometry.boundingSphere) m.geometry.computeBoundingSphere(); const sc = m.getWorldScale(new THREE.Vector3()); return m.geometry.boundingSphere.radius * Math.max(sc.x, sc.y, sc.z) > 1.6; });   // walls, not chairs
  let list = statics;
  const cast = (ox, oy, oz, dx, dy, dz, far) => { o.set(ox, oy, oz); d.set(dx, dy, dz).normalize(); rc.set(o, d); rc.far = far; const h = rc.intersectObjects(list, false); return h.length ? h[0] : null; };
  for (const t of targets) {
    const k = t.userData.settle, p = t.position;
    list = k === 'screen' ? withCons : k === 'console' ? big : statics;
    if (k === 'hang') { J.settleHang(L, t); continue; }
    if (k === 'console') {
      // only fix what is wrong: a console facing a wall turns round, one with a wall behind it backs onto it, one cutting into a side wall steps out
      const [w, dd] = t.userData.wd || [1.4, .6], half = dd / 2;
      const f = () => [Math.sin(t.rotation.y), Math.cos(t.rotation.y)];
      const dist = (dx, dz, far) => { let best = null; for (const y of [.45, 1.3]) { const h = cast(p.x, y, p.z, dx, 0, dz, far); if (h && (!best || h.distance < best)) best = h.distance; } return best; };
      let [fx, fz] = f();
      const dF = dist(fx, fz, 1.6), dB = dist(-fx, -fz, 1.6);
      if (dF !== null && dF < 1.1 && (dB === null || dF < dB)) { t.rotation.y += Math.PI; [fx, fz] = f(); }
      const back = dist(-fx, -fz, 1.6);
      if (back !== null) { const m = back - (half + .04); p.x -= fx * m; p.z -= fz * m; }
      for (const sgn of [1, -1]) { const sx = fz * sgn, sz = -fx * sgn, d = dist(sx, sz, w / 2 + .3); if (d !== null && d < w / 2 + .03) { const m = w / 2 + .04 - d; p.x -= sx * m; p.z -= sz * m; } }
      const c = t.userData.col; if (c) { const r = Math.abs(fx) > .5, hw = r ? half : w / 2, hd = r ? w / 2 : half; c.x0 = p.x - hw; c.x1 = p.x + hw; c.z0 = p.z - hd; c.z1 = p.z + hd; }
    } else if (k === 'screen') {
      // a wall screen with something standing in front of its lower half moves up until it clears it
      const [sw, sh] = t.userData.rtScreen, q = new THREE.Quaternion(); t.getWorldQuaternion(q); const n = new THREE.Vector3(0, 0, 1).applyQuaternion(q);
      if (Math.abs(n.y) < .3) { let top = null; for (const u of [-.35, 0, .35]) { const sxv = n.z * u * sw, szv = -n.x * u * sw, hy = p.y - sh / 2 + .04; const h = cast(p.x + sxv + n.x * .02, hy, p.z + szv + n.z * .02, n.x, 0, n.z, .7); if (h) { const d = cast(h.point.x + n.x * .03, 2.6, h.point.z + n.z * .03, 0, -1, 0, 2.6); if (d) top = Math.max(top || 0, d.point.y); } } if (top !== null && top < p.y + sh / 2 && top > p.y - sh / 2) p.y = top + sh / 2 + .06; }
    } else if (k === 'down') {
      const yo = t.userData.yOff || .004, u = t.userData.under, y0 = p.y, x0 = p.x, z0 = p.z;
      const h = cast(p.x, p.y + .6, p.z, 0, -1, 0, 3);
      if (h && p.y - h.point.y > .15) {
        // it was meant to lie on a table: look for one close by, and if there is none, put a small table against the nearest wall
        let got = null;
        for (let r = .35; r <= 2.3 && !got; r += .35) for (let i = 0; i < 12 && !got; i++) {
          const a = i / 12 * Math.PI * 2, qx = p.x + Math.sin(a) * r, qz = p.z + Math.cos(a) * r;
          const s0 = cast(qx, 1.4, qz, 0, -1, 0, 1); if (!s0 || s0.point.y < .55 || s0.point.y > 1.15 || (s0.face && s0.face.normal.y < .8)) continue;
          const ok = [[.13, 0], [-.13, 0], [0, .13], [0, -.13]].every(([ex, ez]) => { const s1 = cast(qx + ex, 1.4, qz + ez, 0, -1, 0, 1); return s1 && Math.abs(s1.point.y - s0.point.y) < .02; });
          if (ok) got = s0.point;
        }
        if (got) { p.x = got.x; p.z = got.z; p.y = got.y + yo; }
        else {
          list = big; let best = null;
          for (const [dx, dz] of [[0, -1], [0, 1], [-1, 0], [1, 0]]) { const w = cast(p.x, .5, p.z, dx, 0, dz, 3.5); if (w && (!best || w.distance < best.w.distance)) best = { w, dx, dz }; }
          if (best) { p.x = best.w.point.x - best.dx * .3; p.z = best.w.point.z - best.dz * .3; }
          L.solid(J.prop.table(L.root, .8, .5), p.x, p.z, best && best.dx ? .5 : .8, best && best.dx ? .8 : .5, .8, best && best.dx ? Math.PI / 2 : 0);
          p.y = .79 + yo;
        }
      } else if (h) p.y = h.point.y + yo;
      if (u) u.position.set(u.position.x + p.x - x0, p.y - yo + (u.geometry.parameters ? u.geometry.parameters.height / 2 : 0), u.position.z + p.z - z0);
      if (t.userData.ix) { t.userData.ix.x += p.x - x0; t.userData.ix.y += p.y - y0; t.userData.ix.z += p.z - z0; }
    } else if (k === 'sign') {
      // a sign or label hanging in the air moves back onto whatever is behind it (wall, crate, door)
      const q = new THREE.Quaternion(); t.getWorldQuaternion(q); const n = new THREE.Vector3(0, 0, 1).applyQuaternion(q);
      if (Math.abs(n.y) < .3) { const hb = cast(p.x + n.x * .05, p.y, p.z + n.z * .05, -n.x, 0, -n.z, .65); if (hb && hb.distance > .08) { p.x = hb.point.x + n.x * .015; p.z = hb.point.z + n.z * .015; } }
    } else if (k === 'wall') {
      const ry = t.rotation.y, nx = Math.sin(ry), nz = Math.cos(ry);
      const h = cast(p.x + nx * .5, p.y, p.z + nz * .5, -nx, 0, -nz, 1.6); if (h) { p.x = h.point.x + nx * .012; p.z = h.point.z + nz * .012; if (t.userData.ix) { t.userData.ix.x = p.x; t.userData.ix.z = p.z; } }
    }
  }
};
// a doorway stays walkable: a prop with a collider standing in the passage in front of or behind a door slides sideways out of it
// every one-cell gap through a wall (a door or an open doorway), with the strip of floor in front of it on each side
J.doorways = (L) => {
  if (!L.cellWall || !L.gw) return [];
  const out = [], W = L.gw, H = L.gh, w = L.cellWall;
  for (let z = 0; z < H; z++) for (let x = 0; x < W; x++) {
    if (w(x, z)) continue;
    for (const [hz, ax, az] of [[true, 1, 0], [false, 0, 1]]) {   // hz: walls left and right (along x), you pass along z
      if (!(w(x - ax, z - az) && w(x + ax, z + az))) continue;
      const px = az, pz = ax;   // the passage direction
      if (w(x - px, z - pz) || w(x + px, z + pz)) continue;
      const roomA = !(w(x - px - ax, z - pz - az) && w(x - px + ax, z - pz + az)), roomB = !(w(x + px - ax, z + pz - az) && w(x + px + ax, z + pz + az));
      if (!roomA && !roomB) continue;    // the middle of a corridor, not a doorway
      const [cx, cz] = L.at(x, z); out.push({ x: cx, z: cz, hz });
    }
  }
  return out;
};
J.clearDoors = (L) => {
  const dw = J.doorways(L); if (!dw.length) return [];
  const moved = [], inWall = (c) => { for (const [x, z] of [[c.x0 + .02, c.z0 + .02], [c.x1 - .02, c.z0 + .02], [c.x0 + .02, c.z1 - .02], [c.x1 - .02, c.z1 - .02]]) { const [gx, gz] = L.cellOf(x, z); if (L.cellWall(gx, gz)) return true; } return false; };
  for (const o of L.root.children) {
    const c = o.userData.col; if (!c || o.userData.keepDoor || c.y1 > 20) continue;
    for (const d of dw) {
      // the walking lane through the gap: 1.3 m wide, from 1.2 m in front of the gap's cell to 1.2 m behind it
      const ax = d.hz ? 'x' : 'z', bx = d.hz ? 'z' : 'x', ox = d[ax], oz = d[bx], R = J.CS / 2 + 1.2;
      if (c[ax + '1'] <= ox - .65 || c[ax + '0'] >= ox + .65 || c[bx + '1'] <= oz - R || c[bx + '0'] >= oz + R) continue;
      const left = c[ax + '1'] - (ox - .65), right = (ox + .65) - c[ax + '0'];
      let done = false;
      for (const m of left < right ? [-(left + .02), right + .02] : [right + .02, -(left + .02)]) {
        const t = { x0: c.x0, x1: c.x1, z0: c.z0, z1: c.z1 }; t[ax + '0'] += m; t[ax + '1'] += m;
        if (inWall(t)) continue;
        o.position[ax] += m; c[ax + '0'] += m; c[ax + '1'] += m; if (o.userData.ix) o.userData.ix[ax] += m;
        moved.push([o, ax, +m.toFixed(2), +d.x.toFixed(1), +d.z.toFixed(1)]); done = true; break;
      }
      if (done) break;
    }
  }
  return moved;
};
// people standing where a person could stand: not inside a table or console, not on top of each other,
// and not lined up like a police line-up. Talk points that belonged to a moved person move with them.
J.settleNpcs = (L) => {
  const ns = (L.npcs || []).filter(n => !n.keep && !n.lie && n.mode !== 'sit' && !n.goal && n.m && n.m.root.visible !== false);
  if (!ns.length) return;
  const own = new Set(ns.map(n => n.col)), start = ns.map(n => [n.x, n.z]);
  const inProp = (x, z) => { for (const b of J.cols) { if (!b.on || b.y1 > 20 || b.noRay || own.has(b) || b.y1 < .35) continue; if (x > b.x0 - .3 && x < b.x1 + .3 && z > b.z0 - .3 && z < b.z1 + .3) return b; } return null; };
  const wallAt = (x, z) => { for (const b of J.cols) { if (b.on && b.y1 > 20 && x > b.x0 - .3 && x < b.x1 + .3 && z > b.z0 - .3 && z < b.z1 + .3) return true; } return false; };
  // three or more on one line at even spacing: every other one steps forward or back a little and turns
  const line = (ax) => { const by = {}; for (const n of ns) { const k = Math.round(n[ax === 'x' ? 'z' : 'x'] * 10); (by[k] = by[k] || []).push(n); }
    for (const g of Object.values(by)) if (g.length >= 3) { g.sort((a, b) => a[ax] - b[ax]); g.forEach((n, i) => { const d = (i % 2 ? .45 : -.2) * (i % 3 === 2 ? -1 : 1); if (ax === 'x') n.z += d; else n.x += d; n.yaw += (i % 2 ? .35 : -.25); }); } };
  line('x'); line('z');
  for (let it = 0; it < 6; it++) {
    for (let i = 0; i < ns.length; i++) for (let j = i + 1; j < ns.length; j++) {
      const a = ns[i], b = ns[j], dx = b.x - a.x, dz = b.z - a.z, d = Math.hypot(dx, dz) || .01;
      if (d < .75) { const push = (.78 - d) / 2, ux = dx / d || 1, uz = dz / d; a.x -= ux * push; a.z -= uz * push; b.x += ux * push; b.z += uz * push; }
    }
    for (const n of ns) { const b = inProp(n.x, n.z); if (!b) continue;
      const opts = [[b.x0 - .32 - n.x, 0], [b.x1 + .32 - n.x, 0], [0, b.z0 - .32 - n.z], [0, b.z1 + .32 - n.z]].sort((p, q) => Math.hypot(...p) - Math.hypot(...q));
      for (const [mx, mz] of opts) if (!wallAt(n.x + mx, n.z + mz)) { n.x += mx; n.z += mz; break; } }
  }
  ns.forEach((n, i) => {
    const [x0, z0] = start[i], dx = n.x - x0, dz = n.z - z0; if (Math.hypot(dx, dz) < .01) return;
    if (wallAt(n.x, n.z)) { n.x = x0; n.z = z0; return; }
    n.m.root.position.x = n.x; n.m.root.position.z = n.z;
    for (const it of (L.ints || [])) if (Math.hypot(it.x - x0, it.z - z0) < .6) { it.x += dx; it.z += dz; }
  });
};
// keys on strings: each string runs up to the real ceiling above its key; where there is no ceiling (open sky) the key lies on the ground instead
J.settleHang = (L, g) => {
  const st = L._settle; if (!st || !g.userData.hang) return;
  g.updateMatrixWorld(true);
  const rc = new THREE.Raycaster(), o = new THREE.Vector3(), dn = new THREE.Vector3(0, -1, 0), upv = new THREE.Vector3(0, 1, 0), oy = g.getWorldPosition(new THREE.Vector3()).y;
  const hit = (x, y, z, dir, far) => { o.set(x, y, z); rc.set(o, dir); rc.far = far; const h = rc.intersectObjects(st.statics, false); return h.length ? h[0] : null; };
  for (const h of g.userData.hang) {
    const w = h.k.getWorldPosition(new THREE.Vector3()), ring = w.y + .11;
    const up = hit(w.x, Math.min(ring, w.y + .02), w.z, upv, 12);
    if (up) {
      const ceil = up.point.y - .015 - oy; let ky = h.k.position.y;
      if (ky + .11 > ceil - .04) ky = ceil - .15;
      const len = Math.max(.02, ceil - (ky + .1));
      h.k.position.y = ky; h.s.scale.y = len / h.len; h.s.position.y = ky + .1 + len / 2;
    } else {
      const f = hit(w.x, w.y, w.z, dn, 12), fy = (f ? f.point.y : J.groundAt(w.x, w.z, 50)) - oy;
      h.s.visible = false; h.k.position.y = fy + .012; h.k.rotation.set(Math.PI / 2, 0, h.k.rotation.y);
    }
  }
};
/* ---------- the crew and you: how close you are to each of them ----------
   Every answer is stored under its own key, so replaying a conversation replaces the old answer instead of adding to it. */
J.bond = {
  crew: ['joe', 'mateo', 'darren', 'forrest', 'parappa'],
  dat: { forrest: 'Forrest\'e', joe: 'Joe\'ya', mateo: 'Mateo\'ya', darren: 'Darren\'a', parappa: 'Pip\'e', case: 'Case\'e' },
  set(key, id, d) { J.save.flags['bd_' + key] = [id, d]; J.saveNow(); },
  of(id) { let s = 0; for (const k in J.save.flags) if (k.startsWith('bd_')) { const v = J.save.flags[k]; if (v && v[0] === id) s += v[1]; } return s; },
  know(k) { J.save.flags['kn_' + k] = 1; J.saveNow(); }, knows(k) { return !!J.save.flags['kn_' + k]; },
  hear(id) { J.save.flags['deep_' + id] = 1; J.saveNow(); }, heard(id) { return !!J.save.flags['deep_' + id]; },
  mark(k, v = 1) { J.save.flags['bm_' + k] = v; J.saveNow(); }, is(k) { return J.save.flags['bm_' + k]; },
  // the one you are closest to among ids, if at least min
  top(ids, min = 2) { let best = null, bv = min - 1; for (const id of ids) { const v = J.bond.of(id) + (J.bond.knows(id + '_item') ? .5 : 0); if (v > bv) { bv = v; best = id; } } return best; },
  close() { return J.bond.crew.filter(id => J.bond.heard(id) || J.bond.of(id) >= 3); }
};
// a conversation: lines ([who, en, tr, dur]), answers ({pick, opts}), branches ({when, then, else}), actions ({run})
// a close look at a small thing (a photo, a postcard, a label): it fills the screen, drawn again at full resolution, and you can zoom in and move over it
J.inspect = (draw, pw, ph, title) => {
  const box = $('insp'), cv = $('inspC'), view = $('inspV'), k = Math.max(4, Math.ceil(1400 / Math.max(pw, ph)));
  cv.width = pw * k; cv.height = ph * k;
  const x = cv.getContext('2d'); x.setTransform(k, 0, 0, k, 0, 0); x.imageSmoothingEnabled = true; draw(x, pw, ph); x.setTransform(1, 0, 0, 1, 0, 0);
  const fit = () => { const s = Math.min(innerWidth * .8 / pw, innerHeight * .56 / ph); cv.style.width = Math.round(pw * s) + 'px'; cv.style.height = Math.round(ph * s) + 'px'; };
  fit(); addEventListener('resize', fit);
  const pad = J.PAD && J.PAD.active, tc = document.body.classList.contains('tc');
  $('inspT').textContent = title || '';
  $('inspH').textContent = tc ? J.tx('Two fingers: zoom · drag: look around · ✕ close', 'İki parmak: yakınlaştır · sürükle: gez · ✕ kapat')
    : pad ? J.tx('Left stick: zoom · right stick: look around · ' + J.padKey('a') + ' / ' + J.padKey('b') + ': close', 'Sol çubuk: yakınlaştır · sağ çubuk: gez · ' + J.padKey('a') + ' / ' + J.padKey('b') + ': kapat')
    : J.tx('Wheel or W/S: zoom · mouse: look around · click: zoom in · E: close', 'Tekerlek ya da W/S: yakınlaştır · fare: gez · tık: yakınlaştır · E: kapat');
  let z = 1, px = 0, py = 0, used = false, open = true, done, autoT = -1;
  const apply = () => { z = J.clamp(z, 1, 5); const lim = (1 - 1 / z) / 2; px = J.clamp(px, -lim, lim); py = J.clamp(py, -lim, lim); cv.style.transform = `scale(${z}) translate(${-px * 100}%, ${-py * 100}%)`; };
  apply();
  const pts = new Map(); let pinch = 0;
  const pd = (e) => { if (e.target.closest && e.target.closest('#inspB')) return; pts.set(e.pointerId, [e.clientX, e.clientY]); if (pts.size === 2) { const [a, b] = [...pts.values()]; pinch = Math.hypot(a[0] - b[0], a[1] - b[1]); } };
  const pm = (e) => {
    const q = pts.get(e.pointerId); if (!q) return;
    if (pts.size === 1) { const w = cv.getBoundingClientRect().width || 1; px -= (e.clientX - q[0]) / w; py -= (e.clientY - q[1]) / (cv.getBoundingClientRect().height || 1); used = true; }
    pts.set(e.pointerId, [e.clientX, e.clientY]);
    if (pts.size === 2) { const [a, b] = [...pts.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (pinch) { z *= d / pinch; used = true; } pinch = d; }
    apply();
  };
  const pu = (e) => { pts.delete(e.pointerId); if (pts.size < 2) pinch = 0; };
  const bt = (e) => { const b = e.target.closest('button'); if (!b) return; e.stopPropagation(); const v = +b.dataset.z; if (!v) close(); else { z *= v > 0 ? 1.5 : 1 / 1.5; used = true; apply(); } };
  box.addEventListener('pointerdown', pd); box.addEventListener('pointermove', pm); box.addEventListener('pointerup', pu); box.addEventListener('pointercancel', pu); $('inspB').addEventListener('click', bt);
  const prevMode = G.camMode;
  const close = () => {
    if (!open) return; open = false; G.camMode = prevMode || null; J.show('insp', false); document.body.classList.remove('insp'); J.vmRoot.visible = true; $('hud').classList.remove('hide');
    removeEventListener('resize', fit); box.removeEventListener('pointerdown', pd); box.removeEventListener('pointermove', pm); box.removeEventListener('pointerup', pu); box.removeEventListener('pointercancel', pu); $('inspB').removeEventListener('click', bt);
    A.tone(620, .03, 'square', .05); J.inspect.cur = null; done && done();
  };
  J.show('insp', true); document.body.classList.add('insp'); J.vmRoot.visible = false; $('hud').classList.add('hide'); A.tone(880, .03, 'square', .05);
  let fresh = 2;   // the key press that opened it must not close it
  G.camMode = {
    tick(dt) {
      if (fresh > 0) { fresh--; return; }
      const k = J.keys, m = J.mouse;
      let dz = 0; if (k.KeyW || k.ArrowUp || k.Equal || k.NumpadAdd) dz += 1; if (k.KeyS || k.ArrowDown || k.Minus || k.NumpadSubtract) dz -= 1;
      if (J.tmove && Math.abs(J.tmove.y) > .15) dz = -J.tmove.y;
      if (dz) { z *= Math.exp(dz * dt * 1.8); used = true; }
      if (m.wheel) { z *= Math.pow(1.25, -m.wheel); used = true; }
      if (m.click && !pts.size) { z = z < 1.8 ? 2.6 : 1; used = true; }
      if (J.pressed.KeyZ) { z = z < 1.8 ? 2.6 : 1; used = true; }
      if ((m.dx || m.dy) && !pts.size) { const r = cv.getBoundingClientRect(); px += m.dx / (r.width || 1); py += m.dy / (r.height || 1); if (z > 1.02) used = true; }
      apply();
      if (autoT >= 0 && !used) { autoT -= dt; if (autoT < 0) close(); }
      if (J.pressed.KeyE || J.pressed.Escape || J.pressed.KeyQ || J.pressed.Space || J.pressed.Enter) close();
    }
  };
  const ctl = { close, get open() { return open; }, done: new Promise(r => { done = r; }), autoClose(s) { autoT = s; } };
  J.inspect.cur = ctl;
  return ctl;
};
J.convo = async (L, nodes, ctx = {}) => {
  const name = (w) => { const id = w === 'me' ? 'case' : w === 'them' ? ctx.them : w; return J.CREW[id] ? J.CREW[id].name : id; };
  for (const n of nodes || []) {
    if (L.dead) return;
    if (Array.isArray(n)) { ctx.last = [name(n[0]), J.tx(n[1], n[2])]; await L.say(ctx.last[0], ctx.last[1], n[3], ctx.ch); continue; }
    if (n.wait) { await L.wait(n.wait); continue; }
    if (n.mood !== undefined) { const np = (L.npcs || []).find(q => q.id === (n.who || ctx.them)); if (np) np.m.mood = n.mood || null; continue; }
    if (n.toast) { J.ui.toast(J.tx(...n.toast), n.dur || 4); continue; }
    if (n.run) { await n.run(); continue; }
    if (n.when) { await J.convo(L, n.when() ? n.then : n.else, ctx); continue; }
    if (n.opts) {
      const opts = n.opts.filter(o => !o.if || o.if());
      const who = ctx.them && J.CREW[ctx.them] ? J.CREW[ctx.them].short : '';
      const title = n.pick ? J.tx(...n.pick) : who ? J.tx('Answer ' + who, (J.bond.dat[ctx.them] || who) + ' cevap ver') : J.tx('Your answer', 'Cevabın');
      // the line being answered stays on screen while you choose
      let held = null; if (ctx.last) { held = J.ui.say(ctx.last[0], ctx.last[1], 999); held.shown = held.text.length; J.ui.drawSubs(); }
      if (J.inspect.cur) J.inspect.cur.close();
      const i = await G.talk(title, opts.map(o => J.tx(...o.t)));
      if (held) { held.t = 0; J.ui.subs = J.ui.subs.filter(x => x !== held); J.ui.drawSubs(); }
      const o = opts[i];
      if (o.bond !== undefined && n.key) J.bond.set(n.key, o.who || ctx.them, o.bond);
      if (o.mark) J.bond.mark(o.mark);
      await J.convo(L, o.then, ctx);
    }
  }
};
G.terminal = (head, code, foot, onKey) => new Promise(res => {
  J.show('term', true); $('tmH').textContent = head; $('tmF').textContent = foot || ''; let typed = '';
  $('tmI').textContent = '_';
  G.termKey = (e) => {
    if (e.key === 'Backspace') typed = typed.slice(0, -1);
    else if (e.key.length === 1 && /[a-z0-9]/i.test(e.key)) { typed += e.key.toUpperCase(); A.tone(900 + Math.random() * 300, .03, 'square', .08); if (onKey) onKey(typed); }
    $('tmI').textContent = typed + '_';
    if (typed === code) { G.termKey = null; A.beep(1600, .15); setTimeout(() => { J.show('term', false); res(); }, 500); }
    else if (typed.length >= code.length) { A.tone(200, .2, 'square', .15); typed = ''; setTimeout(() => $('tmI').textContent = 'HATALI KOD_', 50); }
  };
});
// manual docking: keep the docking port inside the ring until the bar is full
G.dockGame = (o) => new Promise(res => {
  J.show('dock', true); J.vmRoot.visible = false; $('hud').classList.add('hide');
  const from = new THREE.Vector3(...o.from), at = new THREE.Vector3(...o.at), fwd = at.clone().sub(from).normalize();
  const lat = new THREE.Vector3().crossVectors(fwd, new THREE.Vector3(0, 1, 0)).normalize(), up = new THREE.Vector3().crossVectors(lat, fwd).normalize();
  let ox = .6, oy = -.4, vx = 0, vy = 0, prog = 0, t = 0;
  const ring = $('dock').querySelector('.ring'), bar = $('dock').querySelector('b'), txt = $('dock').querySelector('.t');
  G.camMode = {
    tick(dt) {
      t += dt;
      const dr = ({ easy: .35, normal: .55, hard: 1 })[J.set.diff] || .55; vx += ((Math.random() - .5) * 1.4 + Math.sin(t * .7) * .3) * dt * dr; vy += ((Math.random() - .5) * 1.4 + Math.cos(t * .5) * .25) * dt * dr;
      const k = J.keys, a = 1.3 * dt;
      if (k.KeyA || k.ArrowLeft) vx -= a; if (k.KeyD || k.ArrowRight) vx += a; if (k.KeyW || k.ArrowUp) vy += a; if (k.KeyS || k.ArrowDown) vy -= a;
      vx *= .96; vy *= .96; ox = J.clamp(ox + vx * dt, -1, 1); oy = J.clamp(oy + vy * dt, -1, 1);
      if (Math.abs(ox) === 1) vx *= -.3; if (Math.abs(oy) === 1) vy *= -.3;
      const inside = Math.hypot(ox, oy) < (J.set.diff === 'hard' ? .22 : .34);
      prog = inside ? Math.min(1, prog + dt / (o.time * (J.set.diff === 'hard' ? 1 : .6))) : prog;
      if (G.autoDock) prog = 1;
      const shift = lat.clone().multiplyScalar(ox * 5).add(up.clone().multiplyScalar(oy * 3.5));
      const pos = from.clone().lerp(at, prog * .75).add(shift);
      J.cam.position.copy(pos); J.cam.lookAt(pos.clone().add(fwd));
      const pr = at.clone().project(J.cam);
      ring.style.transform = `translate(${(pr.x * .5 + .5) * innerWidth}px,${(-pr.y * .5 + .5) * innerHeight}px) translate(-50%,-50%)`;
      ring.classList.toggle('ok', inside);
      bar.style.width = (prog * 100) + '%';
      txt.textContent = (inside ? 'HİZALI · ' : 'HİZALA · ') + Math.round(prog * 100) + '% · A/D/W/S ile halkayı ortadaki artıya getir';
      if (inside && Math.random() < dt * 3) A.beep(1300, .04);
      if (prog >= 1) { G.camMode = null; J.show('dock', false); J.vmRoot.visible = true; $('hud').classList.remove('hide'); res(); }
    }
  };
});
G.camFeeds = (cams, title) => new Promise(res => {
  let i = 0; const save = { p: J.cam.position.clone(), q: J.cam.quaternion.clone() };
  J.show('camv', true); J.vmRoot.visible = false; $('hud').classList.add('hide');
  const show = () => { const c = cams[i]; J.cam.position.set(...c.pos); J.cam.lookAt(...c.look); $('cvT').textContent = 'KAMERA ' + (i + 1) + ' / ' + cams.length + ' · ' + c.name; A.static(.25, .15); J.post.uGl.value = .5; if (c.onShow) c.onShow(); };
  show();
  G.camMode = {
    tick(dt) {
      if (J.pressed.KeyD || J.pressed.ArrowRight) { i = (i + 1) % cams.length; show(); }
      if (J.pressed.KeyA || J.pressed.ArrowLeft) { i = (i + cams.length - 1) % cams.length; show(); }
      const c = cams[i]; if (c.tick) c.tick(dt);
      J.post.uGl.value = Math.max(J.post.uGl.value, .12);
      if (J.pressed.KeyE || J.pressed.Enter || J.pressed.Escape || J.pressed.KeyQ) {
        const sel = J.pressed.Escape || J.pressed.KeyQ ? -1 : i;
        if (sel >= 0 && cams[sel].reject) { cams[sel].reject(); return; }
        G.camMode = null; J.show('camv', false); J.vmRoot.visible = true; $('hud').classList.remove('hide');
        res(sel);
      }
    }
  };
});
})();
