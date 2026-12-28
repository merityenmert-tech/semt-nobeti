// Araçlar kodla modellenir: gövde, boyuna eğrilerden üretilen kesitlerle örülür (loft);
// çamurluk boşlukları, camlar, direkler, farlar, ızgara ve jantlar ayrı parçalardır.
'use strict';
const Araclar = (() => {
  const T = THREE;
  const kis = (v, a, b) => v < a ? a : v > b ? b : v;

  // ---- parça biriktirici (köşe renkli + ışıma) ----
  class Yigin {
    constructor() { this.p = []; this.n = []; this.c = []; this.i = []; }
    ekle(g0, renk, isik = 0) {
      const g = g0.index ? g0.toNonIndexed() : g0, p = g.attributes.position, n = g.attributes.normal, c = new T.Color(renk);
      for (let k = 0; k < p.count; k++) { this.p.push(p.getX(k), p.getY(k), p.getZ(k)); this.n.push(n.getX(k), n.getY(k), n.getZ(k)); this.c.push(c.r, c.g, c.b); this.i.push(isik); }
      return this;
    }
    geo() {
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.Float32BufferAttribute(this.p, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(this.n, 3));
      g.setAttribute('color', new T.Float32BufferAttribute(this.c, 3)); g.setAttribute('isik', new T.Float32BufferAttribute(this.i, 1));
      g.computeBoundingSphere(); return g;
    }
  }
  const kutu = (w, h, l, x, y, z) => new T.BoxGeometry(w, h, l).translate(x, y, z);
  // köşeleri yuvarlatılmış kutu
  function yumru(w, h, l, r, x, y, z) {
    const g = new T.BoxGeometry(w, h, l, 4, 4, 4), p = g.attributes.position, v = new T.Vector3(), ic = new T.Vector3();
    r = Math.min(r, w / 2 - .001, h / 2 - .001, l / 2 - .001);
    const n = g.attributes.normal;
    for (let i = 0; i < p.count; i++) {
      v.fromBufferAttribute(p, i);
      ic.set(kis(v.x, -w / 2 + r, w / 2 - r), kis(v.y, -h / 2 + r, h / 2 - r), kis(v.z, -l / 2 + r, l / 2 - r));
      v.sub(ic).normalize(); n.setXYZ(i, v.x, v.y, v.z); v.multiplyScalar(r).add(ic); p.setXYZ(i, v.x, v.y, v.z);
    }
    return g.translate(x, y, z);
  }

  // taşmayan (monoton) kübik ara değer
  function egri(nok) {
    const n = nok.length, d = [], m = [];
    for (let i = 0; i < n - 1; i++) d[i] = (nok[i + 1][1] - nok[i][1]) / (nok[i + 1][0] - nok[i][0] || 1e-6);
    m[0] = d[0]; m[n - 1] = d[n - 2];
    for (let i = 1; i < n - 1; i++) m[i] = d[i - 1] * d[i] <= 0 ? 0 : 2 / (1 / d[i - 1] + 1 / d[i]);
    return z => {
      if (z <= nok[0][0]) return nok[0][1];
      if (z >= nok[n - 1][0]) return nok[n - 1][1];
      let i = 0; while (z > nok[i + 1][0]) i++;
      const h = nok[i + 1][0] - nok[i][0], t = (z - nok[i][0]) / h, t2 = t * t, t3 = t2 * t;
      return (2 * t3 - 3 * t2 + 1) * nok[i][1] + (t3 - 2 * t2 + t) * h * m[i] + (-2 * t3 + 3 * t2) * nok[i + 1][1] + (t3 - t2) * h * m[i + 1];
    };
  }

  // ---- gövde örgüsü ----
  // o: {w, alt, omuz, ust, tavanW: eğriler (z), tekerZ, r, cam: (z, kesitNo) => bool, adim}
  function govde(o, boya, cam, diger) {
    const zler = [], a = o.w, z0 = o.z0, z1 = o.z1;
    for (let z = z0; z < z1 - 1e-4; z += o.adim) zler.push(z);
    zler.push(z1);
    for (const tz of o.tekerZ) for (let k = -6; k <= 6; k++) zler.push(tz + Math.sin(k / 6 * Math.PI / 2) * (o.r + .065));
    for (const z of o.kesit || []) zler.push(z);
    zler.sort((p, q) => p - q);
    const Z = zler.filter((z, i) => z >= z0 && z <= z1 && (!i || z - zler[i - 1] > .012));
    const kesit = z => {
      const w = a(z), ys = o.omuz(z), yt = o.ust(z), taban = o.alt(z);
      let yb = taban, kemer = false;
      for (const tz of o.tekerZ) { const R = o.r + .065, u = z - tz; if (Math.abs(u) < R) { const y = o.r + Math.sqrt(R * R - u * u); if (y > yb) { yb = y; kemer = true; } } }
      yb = Math.min(yb, ys - .07);
      const c = kis((yt - ys - .03) / .2, 0, 1), tw = Math.min(o.tavanW(z), w * .93);
      const orta = yb + (ys - yb) * .48;
      // yarım kesit: alt ortadan üst ortaya 11 nokta
      const n = [
        [0, kemer ? Math.min(yb + .02, ys - .1) : taban], [w * .62, kemer ? yb : taban], [w * .955, yb + .015], [w, orta], [w * .985, ys - .085], [w * .91, ys - .004],
      ];
      const govdeUst = [[w * .8, ys + (yt - ys) * .28], [w * .66, ys + (yt - ys) * .52], [w * .5, ys + (yt - ys) * .72], [w * .3, ys + (yt - ys) * .92]];
      const kabin = [[w * .86, ys + .012], [(w * .86 + tw) / 2 + .012, (ys + yt) / 2], [tw, yt - .075], [tw * .72, yt - .016]];
      for (let k = 0; k < 4; k++) n.push([govdeUst[k][0] + (kabin[k][0] - govdeUst[k][0]) * c, govdeUst[k][1] + (kabin[k][1] - govdeUst[k][1]) * c]);
      n.push([0, yt]);
      return { n, c, kemer };
    };
    const K = Z.map(kesit), M = 11, halka = 2 * M - 2;
    // tam halka: sağ yarı (0..10) + sol yarı (9..1)
    const sira = [...Array(M).keys(), ...[...Array(M - 2).keys()].map(i => M - 2 - i)];
    const P = [];
    Z.forEach((z, i) => sira.forEach((j, h) => P.push((h < M ? 1 : -1) * K[i].n[j][0], K[i].n[j][1], z)));
    const uclar = [], nor = new Float32Array(P.length);
    const va = new T.Vector3(), vb = new T.Vector3(), vc = new T.Vector3();
    for (let i = 0; i < Z.length - 1; i++) for (let h = 0; h < halka; h++) {
      const h2 = (h + 1) % halka, a0 = i * halka + h, a1 = i * halka + h2, b0 = a0 + halka, b1 = a1 + halka;
      const seg = Math.min(sira[h], sira[h2]), z = (Z[i] + Z[i + 1]) / 2, c = (K[i].c + K[i + 1].c) / 2;
      let tur = 'boya';
      if (c > .5 && o.cam(z, seg)) tur = 'cam';
      else if (seg < 2 || (seg === 2 && (K[i].kemer || K[i + 1].kemer) && false)) tur = 'koyu';
      uclar.push([a0, a1, b1, b0, tur]);
      va.fromArray(P, a1 * 3).sub(vc.fromArray(P, a0 * 3)); vb.fromArray(P, b0 * 3).sub(vc);
      const vd = new T.Vector3().fromArray(P, b1 * 3).sub(vc.fromArray(P, a1 * 3)), ve = new T.Vector3().fromArray(P, b0 * 3).sub(vc.fromArray(P, a0 * 3));
      const fn = va.fromArray(P, b1 * 3).sub(vc.fromArray(P, a0 * 3)).cross(vb.fromArray(P, b0 * 3).sub(vc.fromArray(P, a1 * 3)));
      void vd; void ve;
      for (const k of [a0, a1, b1, b0]) { nor[k * 3] += fn.x; nor[k * 3 + 1] += fn.y; nor[k * 3 + 2] += fn.z; }
    }
    // dışa bakış kontrolü: tavanın normali yukarı olmalı
    let yukari = 0; for (let i = 0; i < Z.length; i++) yukari += nor[(i * halka + M - 1) * 3 + 1];
    const yon = yukari < 0 ? -1 : 1;
    for (let k = 0; k < nor.length; k += 3) { const l = Math.hypot(nor[k], nor[k + 1], nor[k + 2]) || 1; nor[k] *= yon / l; nor[k + 1] *= yon / l; nor[k + 2] *= yon / l; }
    const koyuRenk = new T.Color('#0c0d10');
    const yaz = (hedef, idx, renk) => {
      for (const k of idx) { hedef.p.push(P[k * 3], P[k * 3 + 1], P[k * 3 + 2]); hedef.n.push(nor[k * 3], nor[k * 3 + 1], nor[k * 3 + 2]); hedef.c.push(renk.r, renk.g, renk.b); hedef.i.push(0); }
    };
    const beyaz = new T.Color('#ffffff');
    for (const [a0, a1, b1, b0, tur] of uclar) {
      const hedef = tur === 'boya' ? boya : tur === 'cam' ? cam : diger, renk = tur === 'koyu' ? koyuRenk : beyaz;
      const idx = yon > 0 ? [a0, a1, b1, a0, b1, b0] : [a0, b1, a1, a0, b0, b1];
      yaz(hedef, idx, renk);
    }
    // ön ve arka kapak (hafif bombeli)
    for (const [i, s] of [[0, -1], [Z.length - 1, 1]]) {
      const bas = i * halka, merkez = new T.Vector3(0, 0, 0);
      for (let h = 0; h < halka; h++) merkez.add(va.fromArray(P, (bas + h) * 3));
      merkez.divideScalar(halka); merkez.z += s * (o.bombe || .06);
      for (let h = 0; h < halka; h++) {
        const p0 = va.fromArray(P, (bas + h) * 3).clone(), p1 = vb.fromArray(P, (bas + (h + 1) % halka) * 3).clone();
        const i0 = p0.clone().lerp(merkez, .14), i1 = p1.clone().lerp(merkez, .14);
        i0.z = p0.z + (merkez.z - p0.z) * .72; i1.z = p1.z + (merkez.z - p1.z) * .72;
        const ucgen = (A, B, C) => {
          const n = vc.copy(B).sub(A).cross(new T.Vector3().copy(C).sub(A)).normalize(); let q = [A, B, C];
          if (n.z * s < 0) { n.negate(); q = [A, C, B]; }
          for (const v of q) { boya.p.push(v.x, v.y, v.z); const yn = new T.Vector3((v.x - merkez.x) * .28, (v.y - merkez.y) * .35, s).normalize(); boya.n.push(yn.x, yn.y, yn.z); boya.c.push(1, 1, 1); boya.i.push(0); }
        };
        ucgen(p0, p1, i1); ucgen(p0, i1, i0); ucgen(i0, i1, merkez);
      }
    }
    return { kesit, bombe: o.bombe || .06 };
  }

  // kesit noktaları boyunca ince şerit (kapı çizgisi, cam fitili)
  function cizgi(y, ger, z, j0, j1, renk = '#05060a', gen = .012) {
    const k = ger.kesit(z).n;
    for (const s of [-1, 1]) for (let j = j0; j < j1; j++) {
      const p = [s * (k[j][0] + .004), k[j][1], z], q = [s * (k[j + 1][0] + .004), k[j + 1][1], z];
      const n = [s, .1, 0];
      const d = [p, q, [q[0], q[1], z + gen], p, [q[0], q[1], z + gen], [p[0], p[1], z + gen]];
      if (s < 0) { [d[1], d[2]] = [d[2], d[1]]; [d[4], d[5]] = [d[5], d[4]]; }
      const c = new T.Color(renk);
      for (const v of d) { y.p.push(...v); y.n.push(...n); y.c.push(c.r, c.g, c.b); y.i.push(0); }
    }
  }
  // gövde yüzeyi üstünde boyuna şerit (etek, cam altı çıtası, far çizgisi)
  function boyuna(y, ger, za, zb, j, dy0, dy1, renk, isik = 0, disa = .006) {
    const n = 16, c = new T.Color(renk);
    for (const s of [-1, 1]) for (let i = 0; i < n; i++) {
      const z = za + (zb - za) * i / n, w = za + (zb - za) * (i + 1) / n, a = ger.kesit(z).n[j], b = ger.kesit(w).n[j];
      const p = [s * (a[0] + disa), a[1] + dy0, z], q = [s * (b[0] + disa), b[1] + dy0, w], r = [s * (b[0] + disa), b[1] + dy1, w], t = [s * (a[0] + disa), a[1] + dy1, z];
      const d = s > 0 ? [p, r, q, p, t, r] : [p, q, r, p, r, t];
      for (const v of d) { y.p.push(...v); y.n.push(s, .15, 0); y.c.push(c.r, c.g, c.b); y.i.push(isik); }
    }
  }

  // ---- tekerlek ----
  function tekerGeo(r, gen, kol, ince) {
    const lastik = new Yigin(), jant = new Yigin(), seg = ince ? 32 : 12;
    const prof = [[r * .64, -gen / 2], [r * .86, -gen / 2 - .012], [r * .965, -gen / 2 + .03], [r, -gen / 4], [r, gen / 4], [r * .965, gen / 2 - .03], [r * .86, gen / 2 + .012], [r * .64, gen / 2]].map(p => new T.Vector2(p[0], p[1]));
    lastik.ekle(new T.LatheGeometry(prof, seg).rotateZ(Math.PI / 2), '#0b0c0e');
    for (const s of [-1, 1]) {
      const x = s * (gen / 2 - .012);
      if (!ince) { // uzaktaki trafik: sade jant
        jant.ekle(new T.RingGeometry(r * .56, r * .66, 10).rotateY(s * Math.PI / 2).translate(x + s * .016, 0, 0), '#cfd4db');
        for (let k = 0; k < kol; k++) jant.ekle(new T.PlaneGeometry(r * .14, r * .56).translate(0, r * .3, 0).rotateY(s * Math.PI / 2).rotateX(k / kol * Math.PI * 2).translate(x + s * .014, 0, 0), '#b9c0c9');
        lastik.ekle(new T.CircleGeometry(r * .65, 10).rotateY(s * Math.PI / 2).translate(x - s * .004, 0, 0), '#17181b');
        continue;
      }
      jant.ekle(new T.TorusGeometry(r * .65, r * .045, ince ? 8 : 5, seg).rotateY(Math.PI / 2).translate(x + s * .012, 0, 0), '#cfd4db');
      jant.ekle(new T.CylinderGeometry(r * .15, r * .17, .045, 14).rotateZ(Math.PI / 2).translate(x + s * .006, 0, 0), '#d7dce3');
      for (let k = 0; k < kol; k++) {
        const aci = k / kol * Math.PI * 2;
        for (const d of ince ? [-.1, .1] : [0]) {
          const g = kutu(.028, r * .52, r * (ince ? .065 : .13), 0, r * .38, 0).rotateX(d).translate(0, 0, 0).rotateX(aci).translate(x, 0, 0);
          jant.ekle(g, '#b9c0c9');
        }
      }
      // arkadaki fren diski
      lastik.ekle(new T.CylinderGeometry(r * .5, r * .5, .02, seg).rotateZ(Math.PI / 2).translate(x - s * .07, 0, 0), '#4b4f56');
      lastik.ekle(new T.CircleGeometry(r * .63, seg).rotateY(s * Math.PI / 2).translate(x - s * .09, 0, 0), '#050506');
    }
    return { lastik: lastik.geo(), jant: jant.geo() };
  }

  // ---- binek araçlar ----
  function binek(o) {
    const boya = new Yigin(), cam = new Yigin(), diger = new Yigin(), a = o.uz / 2, W = o.gen / 2;
    const gov = govde({
      z0: -a, z1: a, adim: o.ince ? .075 : .24, tekerZ: o.teker, r: o.r, kesit: o.kesitler, bombe: o.bombe,
      w: egri(o.w.map(([z, v]) => [z, v * W])), alt: egri(o.alt), omuz: egri(o.omuz), ust: egri(o.ust), tavanW: egri(o.tavanW.map(([z, v]) => [z, v * W])),
      cam: o.cam,
    }, boya, cam, diger);
    for (const z of o.teker) for (const s of [-1, 1]) diger.ekle(new T.CircleGeometry(o.r + .08, 20).rotateY(s * Math.PI / 2).translate(s * (W - .34), o.r + .01, z), '#040405');
    return { boya, cam, diger, gov, a, W };
  }
  function farlar(y, gov, a, W, o) {
    const on = gov.kesit(a).n, ar = gov.kesit(-a).n, zo = a + gov.bombe + .006, zf = a + gov.bombe * .72, za = -a - gov.bombe - .006;
    const oh = on[4][1] - .02, ah = ar[4][1] - .03;
    for (const s of [-1, 1]) {
      y.ekle(yumru(W * .5, o.farYuk || .075, .08, .03, s * W * .57, oh, zf - .03), '#eef4ff', 1.5);
      y.ekle(yumru(W * .54, .03, .09, .012, s * W * .57, oh - .062, zf - .035), '#14161a');
      if (!o.serit) y.ekle(yumru(W * .44, .11, .07, .03, s * W * .6, ah, za + .025), '#ff1420', 1.1);
    }
    if (o.serit) { y.ekle(yumru(W * 1.62, .055, .06, .02, 0, ah + .01, za + .022), '#ff1420', 1.3); for (const s of [-1, 1]) y.ekle(yumru(W * .42, .095, .065, .03, s * W * .6, ah + .005, za + .024), '#ff2a30', 1.0); }
    return { oh, ah, zo, za };
  }
  function ayna(boya, diger, z, y, x) {
    for (const s of [-1, 1]) {
      boya.ekle(yumru(.2, .12, .13, .055, s * (x + .13), y + .02, z), '#ffffff');
      diger.ekle(yumru(.17, .09, .02, .008, s * (x + .13), y + .02, z - .068), '#8d9aa8');
      diger.ekle(kutu(.13, .035, .06, s * (x + .03), y - .025, z), '#0b0c0e');
    }
  }

  function otomobil(o) {
    const c = binek(o), { boya, cam, diger, gov, a, W } = c, f = farlar(diger, gov, a, W, o);
    ayna(boya, diger, o.aynaZ, gov.kesit(o.aynaZ).n[6][1] + .05, gov.kesit(o.aynaZ).n[6][0]);
    for (const z of o.kapi) cizgi(diger, gov, z, 2, 6);
    boyuna(diger, gov, o.teker[0] + o.r + .1, o.teker[1] - o.r - .1, 2, -.02, .08, '#0c0d10');
    boyuna(diger, gov, o.camZ[0], o.camZ[1], 6, -.012, .014, '#0a0b0e');
    for (const z of o.kapi.slice(0, 2)) for (const s of [-1, 1]) { const k = gov.kesit(z + .2).n[4]; diger.ekle(yumru(.025, .03, .13, .01, s * (k[0] + .006), k[1] - .04, z + .2), '#c9ced6'); }
    // ön ızgara, alt hava girişi, arka tampon ve plaka
    diger.ekle(yumru(W * .7, .13, .05, .025, 0, f.oh - .02, f.zo - .012), '#07080a');
    for (let k = 0; k < 4; k++) diger.ekle(kutu(W * .66, .008, .012, 0, f.oh - .065 + k * .03, f.zo + .016), '#aab2bd');
    diger.ekle(yumru(W * 1.25, .13, .09, .045, 0, .38, a + .0), '#090a0c');
    diger.ekle(yumru(W * 1.75, .17, .1, .05, 0, .36, -a - .0), '#0e0f12');
    diger.ekle(kutu(.52, .12, .012, 0, f.ah - .2, f.za - .012), '#e9edf2');
    diger.ekle(kutu(.06, .12, .014, -.23, f.ah - .2, f.za - .013), '#1b4fa8');
    diger.ekle(new T.CylinderGeometry(.052, .052, .12, 12, 1, true).rotateX(Math.PI / 2).translate(-W * .55, .34, -a - .03), '#c9ced6');
    if (o.taksi) {
      const tv = gov.kesit(o.tavanZ).n[10][1];
      diger.ekle(yumru(.52, .15, .24, .05, 0, tv + .08, o.tavanZ), '#ffd21f', .9);
      boyuna(diger, gov, -a + .3, a - .3, 3, .06, .15, '#181a20');
    }
    return { boya, cam, diger, uz: o.uz, gen: o.gen, r: o.r, tg: .24, teker: o.teker.flatMap(z => [-1, 1].map(s => [s * (W - .14), o.r, z])) };
  }

  const sedanO = () => ({
    uz: 4.6, gen: 1.82, r: .34, teker: [-1.42, 1.4], aynaZ: .78, kapi: [.86, -.12, -1.02], camZ: [-1.25, .85], tavanZ: -.3,
    w: [[-2.3, .84], [-2.05, .95], [-1.4, 1], [0, .985], [1.4, 1], [2.0, .93], [2.3, .76]],
    alt: [[-2.3, .42], [-1.9, .27], [1.9, .26], [2.3, .38]],
    omuz: [[-2.3, .88], [-1.6, .98], [-.4, .95], [.9, .93], [1.8, .87], [2.3, .8]],
    ust: [[-2.3, .9], [-1.75, 1.04], [-1.45, 1.08], [-.85, 1.42], [-.3, 1.47], [.25, 1.42], [1.02, .99], [1.7, .95], [2.3, .86]],
    tavanW: [[-1.5, .62], [-.8, .7], [.3, .68], [1, .72]],
    cam: (z, seg) => (seg === 6 || seg === 7) ? (z > -1.32 && z < .92 && Math.abs(z + .12) > .05) : (seg >= 8 && ((z > .27 && z < 1.0) || (z < -.8 && z > -1.45))),
    kesitler: [-1.45, -1.32, -.8, -.17, -.07, .27, .92, 1.0],
  });
  const hatchO = () => Object.assign(sedanO(), {
    uz: 4.1, gen: 1.78, r: .33, teker: [-1.28, 1.26], aynaZ: .66, kapi: [.74, -.22, -1.1], camZ: [-1.6, .72], tavanZ: -.5,
    w: [[-2.05, .86], [-1.8, .97], [-1.2, 1], [1.2, 1], [1.8, .92], [2.05, .76]],
    alt: [[-2.05, .4], [-1.75, .27], [1.7, .26], [2.05, .38]],
    omuz: [[-2.05, .96], [-1.4, 1.02], [.8, .94], [1.6, .86], [2.05, .78]],
    ust: [[-2.05, 1.02], [-1.9, 1.2], [-1.45, 1.5], [-.5, 1.55], [.12, 1.48], [.9, .99], [1.5, .95], [2.05, .84]],
    tavanW: [[-2, .66], [-1.4, .72], [.2, .7], [.9, .72]],
    cam: (z, seg) => (seg === 6 || seg === 7) ? (z > -1.55 && z < .8 && Math.abs(z + .22) > .05) : (seg >= 8 && ((z > .14 && z < .88) || (z < -1.5 && z > -1.98))),
    kesitler: [-1.98, -1.55, -1.5, -.27, -.17, .14, .8, .88],
  });
  const suvO = () => Object.assign(sedanO(), {
    uz: 4.65, gen: 1.95, r: .4, teker: [-1.45, 1.42], aynaZ: .8, kapi: [.88, -.14, -1.1], camZ: [-1.95, .88], tavanZ: -.45,
    w: [[-2.32, .9], [-2.0, .98], [-1.2, 1], [1.2, 1], [1.95, .95], [2.32, .8]],
    alt: [[-2.32, .52], [-2, .34], [1.9, .33], [2.32, .46]],
    omuz: [[-2.32, 1.1], [-1.4, 1.17], [.9, 1.11], [1.8, 1.05], [2.32, .96]],
    ust: [[-2.32, 1.18], [-2.18, 1.45], [-1.8, 1.79], [-.5, 1.85], [.3, 1.76], [1.08, 1.18], [1.7, 1.14], [2.32, 1.03]],
    tavanW: [[-2.3, .74], [-1.7, .8], [.3, .77], [1, .8]],
    cam: (z, seg) => (seg === 6 || seg === 7) ? (z > -1.85 && z < .96 && Math.abs(z + .14) > .055 && Math.abs(z + 1.18) > .06) : (seg >= 8 && ((z > .34 && z < 1.06) || (z < -1.9 && z > -2.27))),
    kesitler: [-2.27, -1.9, -1.85, -1.24, -1.12, -.2, -.08, .34, .96, 1.06],
  });
  // oyuncunun arabası: alçak, geniş arka çamurluklu süper spor
  function spor() {
    const o = {
      uz: 4.5, gen: 2.0, r: .355, teker: [-1.42, 1.43], ince: true, bombe: .09,
      w: [[-2.25, .9], [-1.95, .985], [-1.4, 1.0], [-.75, .935], [0, .9], [.8, .925], [1.45, .97], [1.95, .86], [2.25, .66]],
      alt: [[-2.25, .46], [-1.95, .24], [1.95, .2], [2.25, .26]],
      omuz: [[-2.25, .8], [-1.9, .89], [-1.35, .92], [-.7, .83], [0, .76], [.8, .76], [1.15, .82], [1.45, .84], [1.75, .74], [2.25, .46]],
      ust: [[-2.25, .84], [-1.85, .93], [-1.55, .95], [-1.0, 1.07], [-.45, 1.21], [0, 1.22], [.38, 1.13], [1.05, .82], [1.45, .77], [1.8, .68], [2.25, .5]],
      tavanW: [[-1.7, .4], [-.8, .52], [0, .56], [.5, .6], [1.1, .68]],
      cam: (z, seg) => (seg === 6 || seg === 7) ? (z > -.92 && z < .82) : (seg >= 8 && ((z > .06 && z < 1.02) || (z < -.42 && z > -1.38))),
      kesitler: [-1.38, -.92, -.42, .06, .82, 1.02], serit: true, farYuk: .05,
    };
    const c = binek(o), { boya, cam, diger, gov, a, W } = c, f = farlar(diger, gov, a, W, o);
    ayna(boya, diger, .7, gov.kesit(.7).n[6][1] + .09, gov.kesit(.7).n[6][0]);
    cizgi(diger, gov, .66, 2, 6); cizgi(diger, gov, -.56, 2, 6);
    for (const z of o.teker) for (const s of [-1, 1]) diger.ekle(new T.TorusGeometry(o.r + .075, .022, 6, 28, Math.PI).rotateY(Math.PI / 2).translate(s * (gov.kesit(z).n[3][0] - .004), o.r, z), '#0c0d10');
    boyuna(diger, gov, -1.0, 1.0, 2, -.03, .09, '#08090b', 0, .012);
    boyuna(diger, gov, -.95, .84, 6, -.012, .012, '#0a0b0e');
    for (const s of [-1, 1]) for (let i = 0; i < 9; i++) {
      const z = 1.72 + i * .045, n = gov.kesit(z).n, x = n[6][0] * .5 + n[5][0] * .5, y = n[6][1] * .5 + n[5][1] * .5;
      diger.ekle(yumru(.2 - i * .008, .03, .062, .012, s * (x - .04), y + .008, z), '#08090c');
      diger.ekle(yumru(.14 - i * .008, .024, .05, .01, s * (x - .035), y + .022, z), '#eaf3ff', 1.6);
    }
    // arka çamurluk önünde hava girişi
    for (const s of [-1, 1]) {
      const k = gov.kesit(-.86).n;
      diger.ekle(yumru(.05, .2, .4, .024, s * (k[3][0] - .004), k[3][1] + .05, -.86), '#050607');
      diger.ekle(kutu(.022, .012, .4, s * (k[3][0] + .022), k[3][1] + .06, -.86), '#2b2f36');
    }
    // arka: karanlık panel, plaka, çift egzoz, difüzör kanatçıkları
    diger.ekle(yumru(W * 1.66, .2, .06, .026, 0, .6, f.za + .03), '#0a0b0e');
    for (let k = 0; k < 3; k++) diger.ekle(kutu(W * .5, .012, .012, 0, .545 + k * .05, f.za - .004), '#2a2e35');
    diger.ekle(kutu(.5, .115, .012, 0, .6, f.za - .012), '#e9edf2'); diger.ekle(kutu(.055, .115, .014, -.222, .6, f.za - .013), '#1b4fa8');
    for (let k = 0; k < 7; k++) diger.ekle(kutu(.012, .045, .006, -.14 + k * .057 + (k > 2 ? .02 : 0), .6, f.za - .02), '#15171c');
    diger.ekle(yumru(W * 1.84, .17, .34, .07, 0, .335, -a + .1), '#0b0c0f');
    for (const x of [-.34, -.12, .12, .34]) diger.ekle(kutu(.022, .15, .3, x, .29, -a - .01), '#1c2027');
    const krom = new Yigin();
    for (const s of [-1, 1]) {
      krom.ekle(new T.TorusGeometry(.078, .018, 8, 20).translate(s * W * .58, .38, -a - .1), '#e4e8ee');
      krom.ekle(new T.CylinderGeometry(.075, .075, .14, 20, 1, true).rotateX(Math.PI / 2).translate(s * W * .58, .38, -a - .04), '#8d939c');
      diger.ekle(new T.CircleGeometry(.062, 20).rotateY(Math.PI).translate(s * W * .58, .38, -a - .085), '#030303');
    }
    // ön: geniş hava girişi, ızgara çubukları, splitter
    diger.ekle(yumru(W * 1.0, .13, .08, .05, 0, .33, f.zo - .05), '#050607');
    for (let k = 0; k < 3; k++) krom.ekle(kutu(W * .9, .011, .012, 0, .295 + k * .035, f.zo - .008), '#dfe4ea');
    for (const s of [-1, 1]) diger.ekle(yumru(.3, .13, .1, .04, s * W * .7, .33, f.zo - .14), '#07080a');
    diger.ekle(yumru(W * 1.66, .045, .3, .02, 0, .215, a - .12), '#0b0c0f');
    // arka kanat: aerodinamik kesit, iki ayak, yan plakalar
    const kz = -1.98, ky = 1.125;
    diger.ekle(new T.CylinderGeometry(1, 1, W * 1.68, 24).rotateZ(Math.PI / 2).scale(1, .026, .15).rotateX(.06).translate(0, ky, kz), '#0d0f13');
    for (const s of [-1, 1]) {
      diger.ekle(yumru(.03, .24, .11, .012, s * W * .5, ky - .12, kz + .02), '#0d0f13');
      diger.ekle(yumru(.03, .11, .34, .012, s * W * .845, ky + .015, kz), '#0d0f13');
    }
    // motor kapağı ızgaraları
    for (let k = 0; k < 5; k++) { const z = -1.32 - k * .1; diger.ekle(yumru(W * .62, .012, .045, .005, 0, gov.kesit(z).n[10][1] + .004, z), '#07080a'); }
    // üçüncü stop
    diger.ekle(kutu(.24, .022, .02, 0, gov.kesit(-1.45).n[10][1] + .012, -1.45), '#ff1420', 1);
    return { boya, cam, diger, krom, uz: o.uz, gen: o.gen, r: o.r, tg: .3, kol: 5, teker: o.teker.flatMap(z => [-1, 1].map(s => [s * (W - .17), o.r, z])), ozel: true };
  }

  // ---- ticari araçlar: köşeleri yuvarlak uzun gövde ----
  function uzun(o, hedef, kayma = 0) {
    const y = hedef || { boya: new Yigin(), cam: new Yigin(), diger: new Yigin() };
    const b = { boya: new Yigin(), cam: new Yigin(), diger: new Yigin() };
    const a = o.uz / 2, W = o.gen / 2, H = o.tavan, bel = o.bel;
    const gov = govde({
      z0: -a, z1: a, adim: .42, tekerZ: o.teker, r: o.r, bombe: .07,
      w: egri([[-a, W * .95], [-a + .25, W], [a - .45, W], [a, W * .9]]),
      alt: egri([[-a, .44], [-a + .3, .32], [a - .3, .32], [a, .46]]),
      omuz: egri([[-a, bel], [a - .9, bel], [a, bel - (o.burun || .06)]]),
      ust: egri([[-a, H - .28], [-a + .08, H - .06], [-a + .4, H], [a - o.on, H], [a - o.on * .6, H - (o.on > 1 ? .22 : .06)], [a - .08, o.burun ? H * .56 : H - .3], [a, o.burun ? H * .5 : H - .55]]),
      tavanW: egri([[-a, W * .9], [-a + .3, W * .93], [a - .4, W * .93], [a, W * .84]]),
      cam: (z, seg) => (seg === 6 || seg === 7) ? (z > -a + .45 && z < a - .16 && ((z + a) % o.dikme) > .09) : (seg >= 8 && o.burun && z > a - o.on * .72 && z < a - .12),
    }, b.boya, b.cam, b.diger);
    const d = b.diger, f = farlar(d, gov, a, W, { farYuk: .13 });
    // ön cam ve arka cam
    const on = gov.kesit(a - .001).n, onUst = on[8][1];
    b.cam.ekle(yumru(o.gen * .86, Math.max(.3, onUst - bel - .08), .05, .02, 0, (onUst + bel) / 2 + .03, a + .045), '#ffffff');
    if (!o.kapali) b.cam.ekle(yumru(o.gen * .7, (H - bel) * .5, .05, .02, 0, bel + (H - bel) * .42, -a - .052), '#ffffff');
    if (o.tabela) d.ekle(kutu(o.gen * .55, .18, .03, 0, H - .22, a + .03), '#ffb020', 1.2);
    if (o.serit) boyuna(d, gov, -a + .2, a - .3, 3, .1, .3, o.serit, 0, .008);
    boyuna(d, gov, -a + .1, a - .15, 6, -.02, .025, '#0a0b0e');
    for (const z of o.kapilar || []) { const k = gov.kesit(z).n; for (const s of [-1]) { d.ekle(kutu(.02, bel - .45 + (H - bel) * .55, 1.05, s * (k[3][0] + .006), (bel + (H - bel) * .55 + .45) / 2, z), '#11161d'); d.ekle(kutu(.025, bel - .5 + (H - bel) * .5, .03, s * (k[3][0] + .014), (bel + (H - bel) * .5 + .5) / 2, z), '#9aa1ab'); } }
    for (const s of [-1, 1]) {
      d.ekle(yumru(.09, .34, .16, .035, s * (W + .14), H - .95, a - .05), '#101216');
      d.ekle(kutu(.18, .04, .04, s * (W + .06), H - .77, a - .08), '#101216');
      for (const z of o.teker) d.ekle(new T.TorusGeometry(o.r + .08, .03, 6, 16, Math.PI).rotateY(Math.PI / 2).translate(s * (W + .004), o.r, z), '#15171b');
    }
    d.ekle(yumru(o.gen * .98, .2, .14, .06, 0, .46, a + .0), '#1a1d22');
    d.ekle(yumru(o.gen * .96, .2, .14, .06, 0, .46, -a - .0), '#1a1d22');
    d.ekle(kutu(.52, .12, .012, 0, .62, f.za - .03), '#e9edf2');
    // tavan klima kutuları
    if (o.klima) for (const z of o.klima) d.ekle(yumru(o.gen * .66, .2, 1.7, .08, 0, H + .08, z), '#c6cbd2');
    for (const k of ['boya', 'cam', 'diger']) {
      for (let i = 2; i < b[k].p.length; i += 3) b[k].p[i] += kayma;
      for (const ad of ['p', 'n', 'c', 'i']) { const hd = y[k][ad], kay = b[k][ad]; for (let i = 0; i < kay.length; i++) hd.push(kay[i]); }
    }
    return Object.assign(y, { uz: o.uz, gen: o.gen, r: o.r, tg: .28, kol: 8, teker: o.teker.flatMap(z => [-1, 1].map(s => [s * (W - .16), o.r, z + kayma])) });
  }
  const minibus = () => uzun({ uz: 5.9, gen: 2.08, tavan: 2.55, bel: 1.32, r: .37, teker: [-1.75, 1.95], on: 1.55, burun: .2, dikme: 1.25, serit: '#1c4f9c', kapilar: [.45] });
  const otobus = () => uzun({ uz: 12, gen: 2.55, tavan: 3.15, bel: 1.32, r: .5, teker: [-3.6, 3.9], on: .5, dikme: 1.5, serit: '#20242c', kapilar: [4.9, .2], klima: [-2, 2.2], tabela: true });
  // körüklü metrobüs: iki gövde ve aradaki körük, toplam yaklaşık 19 m
  function metrobus() {
    const y = uzun({ uz: 10.4, gen: 2.55, tavan: 3.15, bel: 1.18, r: .5, teker: [-2.2, 3.1], on: .5, dikme: 1.7, serit: '#c4161c', kapilar: [4.0, .4], klima: [0], tabela: true, kapali: true }, null, 4.4);
    const on = y.teker;
    const arka = uzun({ uz: 8.2, gen: 2.55, tavan: 3.15, bel: 1.18, r: .5, teker: [-2.4, 1.2], on: .2, dikme: 1.7, serit: '#c4161c', kapilar: [-.6], klima: [0] }, y, -5.5);
    for (let k = 0; k < 7; k++) y.diger.ekle(yumru(2.42 - (k % 2) * .14, 2.62 - (k % 2) * .12, .15, .05, 0, 1.76, -1.3 + k * .13 - .0), k % 2 ? '#15171b' : '#2b2f36');
    return Object.assign(y, { uz: 19.2, gen: 2.55, teker: on.concat(arka.teker) });
  }
  function kamyon() {
    const boya = new Yigin(), cam = new Yigin(), d = new Yigin();
    boya.ekle(yumru(2.4, 2.1, 2.0, .28, 0, 1.95, 3.0), '#ffffff');
    boya.ekle(yumru(2.3, .55, .35, .12, 0, 1.0, 4.0), '#ffffff');
    cam.ekle(yumru(2.18, .85, .06, .02, 0, 2.42, 4.005), '#ffffff');
    for (const s of [-1, 1]) {
      cam.ekle(yumru(.04, .72, 1.05, .015, s * 1.205, 2.4, 3.3), '#ffffff');
      d.ekle(yumru(.1, .5, .18, .04, s * 1.38, 2.25, 3.9), '#101216');
      d.ekle(yumru(.42, .16, .06, .03, s * .8, 1.05, 4.17), '#eef4ff', 1.4);
      d.ekle(yumru(.34, .16, .06, .03, s * .9, .95, -3.86), '#ff1420', 1);
      d.ekle(kutu(.04, .14, 5.5, s * 1.28, 1.2, -1.15), '#c9ced6');
    }
    d.ekle(yumru(2.5, 2.62, 5.6, .05, 0, 2.52, -1.1), '#d9dde3');
    for (let z = -3.6; z <= 1.5; z += .55) for (const s of [-1, 1]) d.ekle(kutu(.02, 2.5, .05, s * 1.262, 2.52, z), '#b9bec6');
    for (const x of [-.6, .6]) d.ekle(kutu(.05, 2.45, .02, x, 2.52, -3.915), '#8b929c');
    d.ekle(kutu(.02, 2.55, .02, 0, 2.52, -3.915), '#6d737c');
    d.ekle(kutu(2.0, .3, 7.6, 0, 1.0, .1), '#1d2026');
    d.ekle(kutu(2.45, .1, .1, 0, .62, -3.85), '#d0d4da');
    d.ekle(kutu(.52, .12, .012, 0, .9, -3.92), '#e9edf2');
    d.ekle(kutu(2.3, .1, .05, 0, 1.45, 4.19), '#23262c');
    for (let k = 0; k < 4; k++) d.ekle(kutu(1.3, .045, .03, 0, 1.28 - k * .1, 4.18), '#aab2bd');
    return { boya, cam, diger: d, uz: 8.4, gen: 2.5, r: .52, tg: .32, kol: 8, teker: [3.0, -1.9, -3.05].flatMap(z => [-1, 1].map(s => [s * 1.08, .52, z])) };
  }
  const TUR = {
    sedan: () => otomobil(sedanO()), hatch: () => otomobil(hatchO()), suv: () => otomobil(suvO()), taksi: () => otomobil(Object.assign(sedanO(), { taksi: true })),
    spor, minibus, otobus, metrobus, kamyon,
  };
  const BOYA = { sedan: ['#e8eaee', '#15171c', '#8a9099', '#8e1014', '#1c3566', '#c7cbd1'], hatch: ['#e8eaee', '#b3181c', '#2a5a9c', '#444a52', '#eceff3'], suv: ['#15171c', '#e8eaee', '#3c4650', '#6b1216', '#e8eaee'],
    taksi: ['#ffc400'], minibus: ['#eef1f4', '#2a6fc0'], otobus: ['#d8232a', '#e7ebef', '#1f8a57', '#6a2c91'], metrobus: ['#e4e7eb', '#c9cdd3', '#2a7a5a'], kamyon: ['#c32b22', '#1f5fae', '#e8eaee'] };

  const GURULTU = `float h31(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
    float g3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+1.),f.x),f.y),f.z);}
`;
  // malzemeye aracın kendi koordinatında aşınma ekler
  function asindir(mat, renkKodu, puruzKodu, ek) {
    mat.customProgramCacheKey = () => renkKodu;
    mat.onBeforeCompile = s => {
      s.vertexShader = 'varying vec3 vYerel;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvYerel=position;');
      s.fragmentShader = 'varying vec3 vYerel;\n' + GURULTU + s.fragmentShader.replace('#include <color_fragment>', '#include <color_fragment>\n' + renkKodu)
        .replace('#include <metalnessmap_fragment>', '#include <metalnessmap_fragment>\n' + puruzKodu);
      if (ek) s.fragmentShader = s.fragmentShader.replace('#include <lights_physical_fragment>', '#include <lights_physical_fragment>\n' + ek);
    };
    return mat;
  }
  // köşe renkli, "isik" özniteliği kadar kendi rengiyle parlayan malzeme
  function isikli(mat, kat) {
    mat.customProgramCacheKey = () => 'isikli' + kat.toFixed(2);
    mat.onBeforeCompile = s => {
      s.uniforms.isikKat = { value: kat };
      s.vertexShader = 'attribute float isik;varying float vIsik;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvIsik=isik;');
      s.fragmentShader = 'uniform float isikKat;varying float vIsik;\n' + s.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance+=diffuseColor.rgb*vIsik*isikKat;');
    };
    return mat;
  }

  const onbellek = {}, boyaMat = {}, tekerOnbellek = {};
  let digerMat, camMat, lastikMat, jantMat, gece = false, golge;
  function hazirla(env, geceMi) {
    if (digerMat) return;
    gece = geceMi;
    digerMat = isikli(new T.MeshStandardMaterial({ vertexColors: true, roughness: .34, metalness: .3, envMap: env, envMapIntensity: .8, side: T.DoubleSide }), gece ? 2.4 : .55);
    camMat = new T.MeshStandardMaterial({ color: '#0b121a', roughness: .03, metalness: .92, envMap: env, envMapIntensity: 1.25, side: T.DoubleSide });
    lastikMat = new T.MeshStandardMaterial({ vertexColors: true, roughness: .86, metalness: .05, side: T.DoubleSide });
    jantMat = new T.MeshStandardMaterial({ vertexColors: true, roughness: .22, metalness: .95, envMap: env, envMapIntensity: 1.3 });
    golge = golgeMat();
  }
  const teker = (r, gen, kol, ince) => tekerOnbellek[[r, gen, kol, ince]] || (tekerOnbellek[[r, gen, kol, ince]] = tekerGeo(r, gen, kol, ince));

  function yap(tur, env, renk, geceMi) {
    hazirla(env, geceMi);
    let g = onbellek[tur];
    if (!g) {
      const h = TUR[tur]();
      g = onbellek[tur] = Object.assign({}, h, { boya: h.boya.geo(), cam: h.cam.geo(), diger: h.diger.geo(), krom: h.krom && h.krom.geo() });
    }
    renk || (renk = BOYA[tur][Math.random() * BOYA[tur].length | 0]);
    const o = new T.Group();
    let boya = boyaMat[renk] || (boyaMat[renk] = new T.MeshStandardMaterial({ color: renk, roughness: .25, metalness: .5, envMap: env, envMapIntensity: 1.05, side: T.DoubleSide }));
    if (g.ozel) boya = asindir(new T.MeshPhysicalMaterial({ color: renk, roughness: .34, metalness: .7, clearcoat: 1, clearcoatRoughness: .03, envMap: env, envMapIntensity: 1.35, side: T.DoubleSide }),
      `// alt kısımda sıçramış çamur, gövdede ince çizikler
       float camur=smoothstep(.5,.78,g3(vYerel*11.)*.55+g3(vYerel*37.)*.45-(vYerel.y-.34)*2.6-.08)*.85;
       float cizik=step(.82,g3(vec3(vYerel.x*3.,vYerel.y*190.,vYerel.z*4.)))*step(.66,g3(vYerel*3.+9.));
       diffuseColor.rgb=mix(diffuseColor.rgb+cizik*.07,vec3(.062,.043,.026)*(.7+g3(vYerel*46.)),camur);`,
      'roughnessFactor=mix(roughnessFactor+cizik*.25,.92,camur);metalnessFactor=mix(metalnessFactor,0.,camur);',
      'material.clearcoat*=1.-camur;');
    o.add(new T.Mesh(g.boya, boya), new T.Mesh(g.cam, camMat), new T.Mesh(g.diger, digerMat));
    const golgeAg = new T.Mesh(new T.PlaneGeometry(g.gen + .55, g.uz + .6).rotateX(-Math.PI / 2), golge);
    golgeAg.position.y = .025; golgeAg.renderOrder = 2; o.add(golgeAg);
    o.userData = { uz: g.uz, gen: g.gen, r: g.r, teker: [], tekerYer: g.teker, tg: g.tg, kol: g.kol || 5 };
    if (g.ozel) {
      const krom = asindir(new T.MeshStandardMaterial({ vertexColors: true, roughness: .08, metalness: 1, envMap: env, envMapIntensity: 1.5, side: T.DoubleSide }),
        'float pas=smoothstep(.68,.8,g3(vYerel*19.)*.65+g3(vYerel*61.)*.35);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.18,.065,.02)*(.6+g3(vYerel*90.)),pas);',
        'roughnessFactor=mix(roughnessFactor,.85,pas);metalnessFactor=mix(metalnessFactor,.25,pas);');
      o.add(new T.Mesh(g.krom, krom));
      const tg = teker(g.r, g.tg, g.kol, true);
      const bulanik = new T.MeshStandardMaterial({ color: '#8b929c', metalness: .9, roughness: .3, envMap: env, transparent: true, opacity: 0, depthWrite: false });
      for (const [x, y, z] of g.teker) {
        const yon = new T.Group(), don = new T.Group();
        don.add(new T.Mesh(tg.lastik, lastikMat), new T.Mesh(tg.jant, jantMat));
        const disk = new T.Mesh(new T.RingGeometry(g.r * .16, g.r * .62, 32).rotateY(Math.sign(x) * Math.PI / 2), bulanik); disk.position.x = Math.sign(x) * (g.tg / 2 + .012);
        // fren kaliperi dönmez
        const kaliper = new T.Mesh(new Yigin().ekle(yumru(.05, g.r * .2, g.r * .42, .02, Math.sign(x) * (g.tg / 2 - .055), g.r * .36, -g.r * .1), '#c4151c').geo(), digerMat);
        yon.add(don, disk, kaliper); yon.position.set(x, y, z); o.add(yon);
        o.userData.teker.push({ yon, don, on: z > 0, mat: bulanik });
      }
      o.userData.tekerYer = null;
    }
    return o;
  }

  // trafik tekerlekleri: araç türü ne olursa olsun iki çizim çağrısıyla, dönerek
  let trafikTeker;
  const M4 = new T.Matrix4(), Q = new T.Quaternion(), S = new T.Vector3(), V = new T.Vector3(), EX = new T.Vector3(1, 0, 0);
  function tekerlerKur(sahne) {
    if (trafikTeker) return;
    const tg = teker(.34, .24, 6, false);
    trafikTeker = [new T.InstancedMesh(tg.lastik, lastikMat, 340), new T.InstancedMesh(tg.jant, jantMat, 340)];
    for (const m of trafikTeker) { m.frustumCulled = false; m.count = 0; sahne.add(m); }
  }
  function tekerlerGuncelle(araclar, dt, merkez) {
    let n = 0;
    for (const c of araclar) {
      const m = c.m, u = m.userData;
      if (!m.visible || !u.tekerYer || c.s - merkez < -40 || c.s - merkez > 220) continue;
      m.updateMatrixWorld();
      c.donus = (c.donus || 0) + c.v * dt / u.r;
      for (const [x, y, z] of u.tekerYer) {
        if (n >= 340) break;
        Q.setFromAxisAngle(EX, c.donus); S.set(u.tg / .24, u.r / .34, u.r / .34); V.set(x, y, z);
        M4.compose(V, Q, S).premultiply(m.matrixWorld);
        for (const t of trafikTeker) t.setMatrixAt(n, M4);
        n++;
      }
    }
    for (const t of trafikTeker) { t.count = n; t.instanceMatrix.needsUpdate = true; }
  }
  function golgeMat() {
    const c = document.createElement('canvas'); c.width = c.height = 128;
    const x = c.getContext('2d'); x.filter = 'blur(9px)'; x.fillStyle = '#000'; x.beginPath(); x.roundRect(22, 16, 84, 96, 18); x.fill();
    x.filter = 'blur(3px)'; x.globalAlpha = .7; for (const [a, b] of [[24, 22], [86, 22], [24, 86], [86, 86]]) x.fillRect(a, b, 18, 20);
    return new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true, opacity: .72, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 });
  }
  return { yap, tekerlerKur, tekerlerGuncelle };
})();
