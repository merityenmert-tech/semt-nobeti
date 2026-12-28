// Gerçek güzergâh ve bina yerlerinden şehir kurar. Parça parça, ihtiyaç oldukça.
'use strict';
const Dunya = (() => {
  const T = THREE, V = VERI, ADIM = 8, PARCA = 40; // 40 örnek = 320 m
  // yol düzeni (rotanın sağı artı): dört gidiş şeridi, metrobüs yolu, dört karşı şerit
  const SERIT = [-5.4, -1.8, 1.8, 5.4], KARSI = [-29.1, -25.5, -21.9, -18.3], MB = [-9.4, -13.9];
  const SAG = 8.6, SOL = -7.0, KENAR_SAG = 10.2, KENAR_SOL = -33;
  const rast = i => { const v = Math.sin(i * 127.1) * 43758.5453; return v - Math.floor(v); };

  // ---- güzergâh ----
  function yumusat(a, r, kez) {
    for (let k = 0; k < kez; k++) {
      const b = a.slice();
      for (let i = 0; i < a.length; i++) { let t = 0, n = 0; for (let j = Math.max(0, i - r); j <= Math.min(a.length - 1, i + r); j++) { t += b[j]; n++; } a[i] = t / n; }
    }
    return a;
  }
  const N = V.yol.length;
  const X = yumusat(V.yol.map(p => p[0]), 4, 3), Z = yumusat(V.yol.map(p => p[1]), 4, 3);
  const suSet = new Set();
  for (let i = 0; i < V.su.length; i += 2) suSet.add(V.su[i] + ',' + V.su[i + 1]);
  const suMu = (x, z) => suSet.has(Math.floor(x / V.C) + ',' + Math.floor(z / V.C));
  const ustSu = X.map((x, i) => suMu(x, Z[i]));
  // su üstü açıklıkları (köprüler)
  const acikliklar = [];
  for (let i = 0; i < N; i++) if (ustSu[i]) {
    const s = acikliklar[acikliklar.length - 1];
    if (s && i - s.son < 12) s.son = i; else acikliklar.push({ bas: i, son: i });
  }
  const lon = i => 28.89 + X[i] / (111320 * Math.cos(41.02 * Math.PI / 180)), lat = i => 41.02 - Z[i] / 110940;
  for (const a of acikliklar) {
    const o = (a.bas + a.son) >> 1, L = (a.son - a.bas) * ADIM;
    a.ad = lon(o) > 29.0 && lat(o) > 41.03 && L > 500 ? 'İstanbul Boğazı' : lon(o) < 28.8 ? 'Küçükçekmece Gölü' : lon(o) > 28.93 && lon(o) < 28.97 && L > 150 ? 'Haliç' : '';
  }
  // göl kıyısından geçilen yer (etiket için)
  let gol = -1;
  for (let i = 0; i < N && gol < 0; i++) if (lon(i) < 28.8) for (const d of [-150, -90, 90, 150]) if (suMu(X[i], Z[i] + d)) { gol = i; break; }
  // yükseklik
  const Y = new Array(N);
  for (let k = 0; k < V.yuk.length - 1; k++) {
    const [a, ha] = V.yuk[k], [b, hb] = V.yuk[k + 1];
    for (let i = a; i <= b; i++) Y[i] = ha + (hb - ha) * (i - a) / Math.max(1, b - a);
  }
  for (let i = 0; i < N; i++) Y[i] = Math.max(4, Y[i] === undefined ? 40 : Y[i]);
  for (const a of acikliklar) {
    const h = a.ad === 'İstanbul Boğazı' ? 62 : a.ad === 'Haliç' ? 24 : 12;
    const pay = a.ad === 'İstanbul Boğazı' ? 45 : 15;
    for (let i = Math.max(0, a.bas - pay); i <= Math.min(N - 1, a.son + pay); i++) {
      const d = i < a.bas ? (a.bas - i) / pay : i > a.son ? (i - a.son) / pay : 0;
      Y[i] = Y[i] + (h - Y[i]) * (1 - d);
    }
  }
  yumusat(Y, 12, 3);
  const bogaz = acikliklar.find(a => a.ad === 'İstanbul Boğazı');

  // s (metre) konumundaki nokta, ileri ve sağ yön
  function yer(s, yan = 0, cikti = {}) {
    const f = Math.max(0, Math.min(N - 1.001, s / ADIM)), i = f | 0, k = f - i;
    const tx = X[i + 1] - X[i], tz = Z[i + 1] - Z[i], l = Math.hypot(tx, tz) || 1;
    // yön komşu parçalar arasında yumuşar
    const j = Math.min(N - 2, k < .5 ? Math.max(0, i - 1) : i + 1), ux = X[j + 1] - X[j], uz = Z[j + 1] - Z[j], m = Math.hypot(ux, uz) || 1, w = Math.abs(k - .5);
    let ax = tx / l * (1 - w) + ux / m * w, az = tz / l * (1 - w) + uz / m * w; const n = Math.hypot(ax, az) || 1; ax /= n; az /= n;
    cikti.x = X[i] + tx * k - az * yan; cikti.z = Z[i] + tz * k + ax * yan; cikti.y = Y[i] + (Y[i + 1] - Y[i]) * k;
    cikti.tx = ax; cikti.tz = az; cikti.egim = (Y[i + 1] - Y[i]) / ADIM;
    return cikti;
  }

  // ---- yakın örnek araması ----
  const izgara = new Map();
  for (let i = 0; i < N; i++) { const k = Math.floor(X[i] / 100) + ',' + Math.floor(Z[i] / 100); (izgara.get(k) || izgara.set(k, []).get(k)).push(i); }
  function yakin(x, z, r = 3) {
    const a = Math.floor(x / 100), b = Math.floor(z / 100); let en = 1e18, no = -1;
    for (let i = -r; i <= r; i++) for (let j = -r; j <= r; j++) for (const q of izgara.get((a + i) + ',' + (b + j)) || []) {
      const d = (X[q] - x) ** 2 + (Z[q] - z) ** 2; if (d < en) { en = d; no = q; }
    }
    return no;
  }
  // noktanın yola göre yanal uzaklığı (dönen yolun her kolu için)
  function yolda(x, z, pay) {
    const a = Math.floor(x / 100), b = Math.floor(z / 100);
    for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) for (const q of izgara.get((a + i) + ',' + (b + j)) || []) {
      const s = Math.min(q, N - 2), tx = X[s + 1] - X[s], tz = Z[s + 1] - Z[s], l = Math.hypot(tx, tz) || 1, dx = x - X[q], dz = z - Z[q];
      const boy = (dx * tx + dz * tz) / l, yan = (-dx * tz + dz * tx) / l;
      if (Math.abs(boy) < 14 && yan > KENAR_SOL - pay && yan < KENAR_SAG + pay) return true;
    }
    return false;
  }

  // ---- arazi ----
  const G = 40, yukOnbellek = new Map();
  function kose(i, j) {
    const k = i + ',' + j; let v = yukOnbellek.get(k);
    if (v === undefined) {
      const x = i * G, z = j * G, q = yakin(x, z, 6);
      let h = q < 0 ? 30 : Y[q];
      if (suMu(x, z) || suMu(x - 12, z - 12) && suMu(x + 12, z + 12)) v = -3;
      else {
        // yolun altında kalan köşeler yolu delmesin
        if (q >= 0) for (let s = Math.max(0, q - 6); s <= Math.min(N - 1, q + 6); s++) if ((X[s] - x) ** 2 + (Z[s] - z) ** 2 < 70 * 70) h = Math.min(h, Y[s]);
        v = Math.max(2, h - .6);
      }
      yukOnbellek.set(k, v);
    }
    return v;
  }
  function zemin(x, z) {
    const i = Math.floor(x / G), j = Math.floor(z / G), u = x / G - i, v = z / G - j;
    return u + v < 1 ? kose(i, j) + (kose(i + 1, j) - kose(i, j)) * u + (kose(i, j + 1) - kose(i, j)) * v
      : kose(i + 1, j + 1) + (kose(i, j + 1) - kose(i + 1, j + 1)) * (1 - u) + (kose(i + 1, j) - kose(i + 1, j + 1)) * (1 - v);
  }

  // ---- dokular ----
  function tuval(w, h, ciz, renkli = true) {
    const c = document.createElement('canvas'); c.width = w; c.height = h; ciz(c.getContext('2d'), w, h);
    const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4; if (renkli) t.colorSpace = T.SRGBColorSpace;
    return t;
  }
  function gurultu(x, w, h, n, a) { for (let i = 0; i < n; i++) { const g = Math.random() * 255 | 0; x.fillStyle = `rgba(${g},${g},${g},${a})`; x.fillRect(Math.random() * w, Math.random() * h, 2, 2); } }
  // 4 pencere genişliği x 4 kat: doğrama, perde, denizlik, klima, yağmur izi
  function cepheDokusu(tip, gece) {
    let t = 7 + tip * 131; const R = () => (t = (t * 16807) % 2147483647) / 2147483647; // gündüz ve gece aynı düzen
    return tuval(512, 512, (x) => {
      x.fillStyle = gece ? '#2a2c33' : '#e9e6df'; x.fillRect(0, 0, 512, 512); gurultu(x, 512, 512, 9000, .07);
      for (let k = 0; k < 4; k++) {
        const y = k * 128;
        if (tip === 2) { // cam kaplama
          for (let i = 0; i < 8; i++) {
            const r = R(), g = x.createLinearGradient(i * 64, y, i * 64 + 40, y + 120);
            g.addColorStop(0, `rgb(${150 + r * 50},${185 + r * 40},${215 + r * 30})`); g.addColorStop(.5, `rgb(${70 + r * 40},${105 + r * 40},${140 + r * 40})`); g.addColorStop(1, `rgb(${40 + r * 40},${66 + r * 40},${96 + r * 40})`);
            x.fillStyle = gece ? (r > .62 ? '#ffd98a' : '#101a28') : g; x.fillRect(i * 64 + 2, y + 4, 60, 108);
            x.fillStyle = gece ? '#0006' : '#ffffff40'; x.fillRect(i * 64 + 2, y + 4, 2, 108);
          }
          x.fillStyle = gece ? '#2c333d' : '#c3ccd4'; x.fillRect(0, y + 114, 512, 14); continue;
        }
        // kat silmesi ve gölgesi
        x.fillStyle = gece ? '#353842' : '#fbf9f3'; x.fillRect(0, y + 118, 512, 6); x.fillStyle = '#00000030'; x.fillRect(0, y + 124, 512, 4);
        if (tip === 1) { x.fillStyle = gece ? '#1d1f26' : '#bdb6aa'; x.fillRect(0, y + 100, 512, 18); }
        for (let i = 0; i < 4; i++) {
          const gw = tip === 1 ? 98 : 66, gh = tip === 1 ? 82 : 76, gx = i * 128 + (128 - gw) / 2, gy = y + 20, r = R(), r2 = R(), r3 = R();
          x.fillStyle = '#00000055'; x.fillRect(gx - 7, gy - 8, gw + 14, gh + 14); // nişin gölgesi
          x.fillStyle = gece ? '#20222a' : (r3 < .3 ? '#6b4b36' : '#fbfaf7'); x.fillRect(gx - 4, gy - 4, gw + 8, gh + 8);
          const g = x.createLinearGradient(gx, gy, gx + gw * .5, gy + gh); g.addColorStop(0, '#a9c2da'); g.addColorStop(.45, '#536c88'); g.addColorStop(1, '#1d2a3a');
          x.fillStyle = gece ? (r > .55 ? (r > .8 ? '#ffe3a0' : r > .68 ? '#e8b866' : '#b8d4f0') : '#10141d') : g; x.fillRect(gx, gy, gw, gh);
          if (r2 < .45) { // perde
            x.fillStyle = gece && r > .55 ? '#c98e4e' : ['#ded3bf', '#b8453a', '#e8e4da', '#8b9bb0', '#c7b08a'][r2 * 97 % 5 | 0];
            const pw = gw * (.22 + r3 * .25); x.fillRect(gx, gy, pw, gh); if (r3 > .5) x.fillRect(gx + gw - pw * .7, gy, pw * .7, gh);
            x.fillStyle = '#00000022'; for (let q = 3; q < pw; q += 7) x.fillRect(gx + q, gy, 2, gh);
          } else if (r2 > .82) { x.fillStyle = gece ? '#22252c' : '#d8d5cd'; x.fillRect(gx, gy, gw, gh * (.25 + r3 * .4)); for (let q = 4; q < gh * (.25 + r3 * .4); q += 6) { x.fillStyle = '#00000025'; x.fillRect(gx, gy + q, gw, 1); } }
          x.fillStyle = '#00000050'; x.fillRect(gx, gy, gw, 6); x.fillRect(gx, gy, 4, gh); // iç gölge
          x.fillStyle = gece ? '#15171c' : (r3 < .3 ? '#6b4b36' : '#f2f0ea'); x.fillRect(gx + gw / 2 - 2, gy, 4, gh); x.fillRect(gx, gy + gh * .3, gw, 3);
          x.fillStyle = gece ? '#3a3d46' : '#fdfcf8'; x.fillRect(gx - 8, gy + gh + 4, gw + 16, 6); x.fillStyle = '#00000045'; x.fillRect(gx - 6, gy + gh + 10, gw + 12, 4);
          const iz = x.createLinearGradient(0, gy + gh + 14, 0, gy + gh + 40); iz.addColorStop(0, '#4a3b2a30'); iz.addColorStop(1, '#4a3b2a00'); x.fillStyle = iz; x.fillRect(gx + r3 * gw * .6, gy + gh + 14, 10 + r * 18, 26);
          if (tip === 0 && r2 > .7 && r3 > .55) { const kx = gx + gw - 6, ky = gy + gh + 12; x.fillStyle = gece ? '#4a4e57' : '#dfe1e3'; x.fillRect(kx, ky - 6, 30, 20); x.fillStyle = '#00000060'; x.beginPath(); x.arc(kx + 11, ky + 4, 7, 0, 7); x.fill(); }
        }
      }
    });
  }
  function dukkanDokusu(gece) {
    const ad = ['MARKET', 'ECZANE', 'BERBER', 'LOKANTA', 'FIRIN', 'MOBİLYA', 'OTO YEDEK', 'BÖREKÇİ'], renk = ['#b5241f', '#1d5fa8', '#1f7a45', '#d98a12', '#5b2a86', '#222831', '#0f7c84', '#8a1c4a'];
    return tuval(1024, 64, (x) => {
      for (let i = 0; i < 8; i++) {
        const gx = i * 128; x.fillStyle = gece ? '#1c1e24' : '#b9b2a6'; x.fillRect(gx, 0, 128, 64);
        x.fillStyle = renk[i]; x.fillRect(gx + 4, 2, 120, 17); x.fillStyle = '#fff'; x.font = 'bold 13px sans-serif'; x.textAlign = 'center'; x.fillText(ad[i], gx + 64, 15);
        x.fillStyle = gece ? '#f4cd83' : '#2c3f52'; x.fillRect(gx + 8, 23, 112, 41);
        x.fillStyle = '#0006'; for (let k = 0; k < 4; k++) x.fillRect(gx + 8 + k * 37, 23, 3, 41);
        x.fillStyle = '#ffffff30'; x.fillRect(gx + 14, 26, 22, 36);
      }
    });
  }
  // enine kesit: u = yanal konum, v = boy (24 m)
  function yolDokusu() {
    const W = 2048, H = 512, gen = KENAR_SAG - KENAR_SOL, px = yan => (yan - KENAR_SOL) / gen * W;
    return tuval(W, H, (x) => {
      const serit = (a, b, c) => { x.fillStyle = c; x.fillRect(px(a), 0, px(b) - px(a), H); };
      serit(KENAR_SOL, KENAR_SAG, '#8d877e');
      serit(-31.4, -16.2, '#47484d'); serit(-15.4, -7.8, '#57504c'); serit(-7.4, 8.9, '#47484d');
      gurultu(x, W, H, 26000, .13);
      for (const s of [...SERIT, ...KARSI]) { x.fillStyle = '#0000001c'; for (const d of [-.8, .8]) x.fillRect(px(s + d) - 14, 0, 28, H); }
      const cizgi = (yan, renk, kesik) => { x.fillStyle = renk; if (kesik) for (let y = 0; y < H; y += 256) x.fillRect(px(yan) - 4, y, 8, 110); else x.fillRect(px(yan) - 4, 0, 8, H); };
      for (const y of [-3.6, 0, 3.6, -27.3, -23.7, -20.1]) cizgi(y, '#e9e9e4', true);
      for (const y of [-7.0, 7.3, -30.9, -16.7]) cizgi(y, '#e9e9e4');
      cizgi(-11.5, '#e8b51e'); cizgi(8.6, '#e9e9e4');
      // asfalt çatlakları ve yamalar
      for (let k = 0; k < 90; k++) {
        let cx = px(-31 + Math.random() * 39), cy = Math.random() * H;
        x.strokeStyle = Math.random() < .75 ? '#14151988' : '#ffffff22'; x.lineWidth = 1 + Math.random() * 2; x.beginPath(); x.moveTo(cx, cy);
        for (let i = 0; i < 9; i++) { cx += (Math.random() - .5) * 26; cy += (Math.random() - .2) * 14; x.lineTo(cx, cy); }
        x.stroke();
      }
      for (let k = 0; k < 7; k++) { x.fillStyle = '#1c1d2240'; x.fillRect(px(-30 + Math.random() * 36), Math.random() * (H - 60), 40 + Math.random() * 90, 20 + Math.random() * 40); }
    });
  }

  // ---- geometri biriktirici ----
  class Ag {
    constructor() { this.p = []; this.u = []; this.c = []; this.n = []; }
    ucgen(a, b, c, ua, ub, uc, r) { this.p.push(...a, ...b, ...c); this.u.push(...ua, ...ub, ...uc); this.c.push(...r, ...r, ...r); }
    dort(a, b, c, d, u0, v0, u1, v1, r) { this.ucgen(a, b, c, [u0, v0], [u1, v0], [u1, v1], r); this.ucgen(a, c, d, [u0, v0], [u1, v1], [u0, v1], r); }
    mesh(mat) {
      if (!this.p.length) return null;
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.Float32BufferAttribute(this.p, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(this.u, 2)); g.setAttribute('color', new T.Float32BufferAttribute(this.c, 3));
      if (this.n.length) g.setAttribute('normal', new T.Float32BufferAttribute(this.n, 3)); else g.computeVertexNormals();
      g.computeBoundingSphere();
      return new T.Mesh(g, mat);
    }
  }
  const renkDizi = h => { const c = new T.Color(h); return [c.r, c.g, c.b]; };
  const SIVA = ['#f2e6d0', '#e9c9a0', '#e8b4a0', '#c9d6e2', '#f4f1ea', '#d9c27a', '#c6d3b4', '#d99a7a', '#bfc3c9', '#f0d9c0', '#a8b8cc', '#e6e2d8'].map(renkDizi);
  const KIREMIT = ['#b4533a', '#a8462f', '#c2674a', '#93463a'].map(renkDizi), DAM = ['#9a9892', '#7d7a74', '#b6b2a9', '#6a6c70'].map(renkDizi);
  const BEYAZ = [1, 1, 1];

  // ---- parçalara dağıtım ----
  const sayi = Math.ceil((N - 1) / PARCA);
  const icerik = Array.from({ length: sayi }, () => ({ bina: [], agac: [], yesil: [] }));
  V.bina.forEach((b, no) => {
    let x = 0, z = 0; const n = (b.length - 2) / 2;
    for (let i = 2; i < b.length; i += 2) { x += b[i]; z += b[i + 1]; }
    const q = yakin(x / n, z / n);
    if (q < 0) return;
    for (let i = 2; i < b.length; i += 2) if (yolda(b[i], b[i + 1], 1.5) || yolda((b[i] + x / n) / 2, (b[i + 1] + z / n) / 2, 1.5)) return;
    if (yolda(x / n, z / n, 2) || suMu(x / n, z / n)) return;
    icerik[Math.min(sayi - 1, q / PARCA | 0)].bina.push(no);
  });
  V.yesil.forEach((p, no) => {
    let a = 1e9, b = -1e9, c = 1e9, d = -1e9;
    for (let i = 0; i < p.length; i += 2) { a = Math.min(a, p[i]); b = Math.max(b, p[i]); c = Math.min(c, p[i + 1]); d = Math.max(d, p[i + 1]); }
    const icinde = (x, z) => { let s = false; for (let i = 0, j = p.length - 2; i < p.length; j = i, i += 2) if ((p[i + 1] > z) !== (p[j + 1] > z) && x < p[i] + (p[j] - p[i]) * (z - p[i + 1]) / (p[j + 1] - p[i + 1])) s = !s; return s; };
    const adim = Math.max(11, Math.sqrt((b - a) * (d - c) / 500));
    for (let x = a; x < b; x += adim) for (let z = c; z < d; z += adim) {
      const xx = x + rast(x + z * 3 + no) * adim * .8, zz = z + rast(x * 7 + z + no) * adim * .8;
      if (!icinde(xx, zz) || yolda(xx, zz, 3) || suMu(xx, zz)) continue;
      const q = yakin(xx, zz, 2); if (q >= 0) icerik[Math.min(sayi - 1, q / PARCA | 0)].agac.push(xx, zz);
    }
  });

  // ---- kurulum ----
  let M, sahne, geceMi = false;
  function kur(s, vakit, env) {
    sahne = s;
    const gece = vakit === 'gece'; geceMi = gece;
    const lam = (o) => new T.MeshLambertMaterial(Object.assign({ vertexColors: true, side: T.DoubleSide }, o));
    const cephe = [0, 1, 2].map(t => { const map = cepheDokusu(t, false), m = lam({ map }); if (gece) { m.emissiveMap = cepheDokusu(t, true); m.emissive = new T.Color('#999'); } return m; });
    const dukkan = lam({ map: dukkanDokusu(false) }); if (gece) { dukkan.emissiveMap = dukkanDokusu(true); dukkan.emissive = new T.Color('#888'); }
    M = {
      cephe, dukkan, duz: lam({}), yaprak: lam({ map: yaprakDokusu(), alphaTest: .45, side: T.FrontSide }), yol: new T.MeshStandardMaterial({ map: yolDokusu(), roughness: .72, metalness: .08, envMap: env, envMapIntensity: .35, side: T.DoubleSide }),
      lamba: new T.MeshBasicMaterial({ color: gece || vakit === 'aksam' ? '#ffe2a8' : '#dfe4ea' }),
      su: new T.MeshStandardMaterial({ color: '#2d6f93', roughness: .16, metalness: .65, envMap: env, envMapIntensity: 1.1 }),
    };
    // dalga kabartması: düzensiz gürültüden normal haritası
    const dalga = tuval(256, 256, (x) => {
      const im = x.createImageData(256, 256);
      const kat = (i, j, n) => { const u = i * n / 256, v = j * n / 256, a = Math.floor(u), b = Math.floor(v), f = u - a, g = v - b, s = f * f * (3 - 2 * f), t = g * g * (3 - 2 * g), r = (p, q) => rast(((p % n + n) % n) * 57 + ((q % n + n) % n) * 131 + n);
        return (r(a, b) * (1 - s) + r(a + 1, b) * s) * (1 - t) + (r(a, b + 1) * (1 - s) + r(a + 1, b + 1) * s) * t; };
      const h = (i, j) => kat(i, j, 7) + .5 * kat(i + j * .5, j, 19) + .25 * kat(i, j, 47);
      for (let j = 0; j < 256; j++) for (let i = 0; i < 256; i++) { const k = (j * 256 + i) * 4; im.data[k] = 128 + (h(i - 1, j) - h(i + 1, j)) * 520; im.data[k + 1] = 128 + (h(i, j - 1) - h(i, j + 1)) * 520; im.data[k + 2] = 255; im.data[k + 3] = 255; }
      x.putImageData(im, 0, 0);
    }, false);
    dalga.repeat.set(1100, 1100); M.su.normalMap = dalga; M.su.normalScale.set(.22, .22); M.su.roughness = .26;
    Sinema.islakYol(M.yol);
    if (vakit === 'gece') { M.lamba.color.multiplyScalar(5); dukkan.emissive.multiplyScalar(2.2); for (const m of cephe) m.emissive.multiplyScalar(1.5); }
    const su = new T.Mesh(new T.PlaneGeometry(90000, 90000).rotateX(-Math.PI / 2), M.su); su.position.y = .2; sahne.add(su);
    ufuk(); kara();
    if (bogaz) kopru(bogaz);
  }
  // güzergâhın iki yanında 1,8 km'ye kadar kara; su verisi olan hücreler boş kalır
  function kara() {
    const B = 120, hucre = new Map();
    for (let i = 0; i < N; i += 6) {
      const a = Math.floor(X[i] / B), b = Math.floor(Z[i] / B);
      for (let p = -15; p <= 15; p++) for (let q = -15; q <= 15; q++) {
        const k = (a + p) + ',' + (b + q), u = Math.hypot((a + p + .5) * B - X[i], (b + q + .5) * B - Z[i]), v = hucre.get(k);
        if (u < 1800 && (!v || u < v[0])) hucre.set(k, [u, Y[i], a + p, b + q]);
      }
    }
    const g = new Ag(), renkler = ['#8f897c', '#7b7f66', '#9a9388', '#6f7a55', '#a09a90'].map(renkDizi);
    const h = (i, j) => { const v = hucre.get(i + ',' + j); if (!v) return 1; const t = v[0] < 360 ? -9 : -2 + Math.min(30, (v[0] - 360) * .03) * (.3 + rast(i * 13 + j * 7)); return Math.max(1, v[1] + t); };
    const kare = (i, j) => hucre.has(i + ',' + j) && ![[.25, .25], [.75, .25], [.25, .75], [.75, .75], [.5, .5]].some(([u, v]) => suMu((i + u) * B, (j + v) * B));
    for (const [, , i, j] of hucre.values()) {
      if (!kare(i, j)) continue;
      const n = (p, q) => [p * B, h(p, q), q * B], r = renkler[(rast(i * 31 + j) * 5) | 0];
      g.ucgen(n(i, j), n(i, j + 1), n(i + 1, j), [0, 0], [0, 1], [1, 0], r); g.ucgen(n(i + 1, j), n(i, j + 1), n(i + 1, j + 1), [1, 0], [0, 1], [1, 1], r);
      // uzak mahalle blokları
      if (hucre.get(i + ',' + j)[0] > 420) for (let k = 0; k < 3; k++) {
        const x = (i + rast(i * 7 + j * 3 + k)) * B, z = (j + rast(i + j * 11 + k * 5)) * B;
        if (rast(x + z) > .35) kutu(g, x, h(i, j) - 3, z, 14 + rast(x) * 22, 12 + rast(z) * 18, 12 + rast(x * 3) * 16, rast(z * 5) * 3, SIVA[(k + i * 3 + j) % SIVA.length & 15] || BEYAZ);
      }
    }
    const m = g.mesh(M.duz); if (m) sahne.add(m);
  }
  // uzak silüet: güzergâhın iki yanında tepeler üstünde seyrek kuleler
  function ufuk() {
    const a = new Ag();
    for (let i = 0; i < N; i += 14) for (const yan of [-1, 1]) {
      const q = yer(i * ADIM, yan * (520 + rast(i + yan) * 500));
      if (suMu(q.x, q.z)) continue;
      const k = yakin(q.x, q.z, 4); if (k >= 0 && (X[k] - q.x) ** 2 + (Z[k] - q.z) ** 2 < 420 * 420) continue;
      const h = 12 + rast(i * 3 + yan) ** 3 * 90, w = 16 + rast(i * 5) * 26;
      kutu(a, q.x, Y[i] - 25, q.z, w, h + 25, w, rast(i) * 3, renkDizi(['#b9bcc4', '#c9bfb4', '#aab2bf', '#c4c4c0'][i % 4]));
    }
    const m = a.mesh(M.duz); if (m) sahne.add(m);
  }
  function kutu(a, x, y, z, w, h, l, aci, r) {
    const c = Math.cos(aci), s = Math.sin(aci), p = (dx, dy, dz) => [x + dx * c + dz * s, y + dy, z - dx * s + dz * c];
    const k = [[-w / 2, -l / 2], [w / 2, -l / 2], [w / 2, l / 2], [-w / 2, l / 2]];
    for (let i = 0; i < 4; i++) { const [ax, az] = k[i], [bx, bz] = k[(i + 1) % 4]; a.dort(p(ax, 0, az), p(bx, 0, bz), p(bx, h, bz), p(ax, h, az), 0, 0, 1, 1, r); }
    a.dort(p(k[0][0], h, k[0][1]), p(k[1][0], h, k[1][1]), p(k[2][0], h, k[2][1]), p(k[3][0], h, k[3][1]), 0, 0, 1, 1, r);
  }
  function kopru(b) {
    const a = new Ag(), isik = new Ag(), kir = renkDizi('#c9ced6'), kablo = renkDizi('#e8ebf0');
    const s0 = (b.bas + 4) * ADIM, s1 = (b.son - 4) * ADIM, orta = (s0 + s1) / 2;
    const p3 = (s, yan, dy) => { const q = yer(s, yan); return [q.x, q.y + dy, q.z]; };
    const cubuk = (u, v, k, r) => { a.dort([u[0] - k, u[1], u[2]], [u[0] + k, u[1], u[2]], [v[0] + k, v[1], v[2]], [v[0] - k, v[1], v[2]], 0, 0, 1, 1, r); a.dort([u[0], u[1], u[2] - k], [u[0], u[1], u[2] + k], [v[0], v[1], v[2] + k], [v[0], v[1], v[2] - k], 0, 0, 1, 1, r); };
    for (const s of [s0, s1]) {
      for (const yan of [13.5, -36]) { const q = yer(s, yan); kutu(a, q.x, -3, q.z, 6, q.y + 108, 6, Math.atan2(q.tx, q.tz), kir); }
      for (const h of [50, 104]) { const q = yer(s, -11.25); kutu(a, q.x, q.y + h, q.z, 54, 4, 4, Math.atan2(q.tx, q.tz), kir); }
    }
    for (const yan of [12.5, -35]) {
      let once = null;
      for (let s = s0 - 260; s <= s1 + 260; s += 20) {
        const h = s < s0 ? 105 * (1 - (s0 - s) / 260) : s > s1 ? 105 * (1 - (s - s1) / 260) : 7 + 98 * ((s - orta) / ((s1 - s0) / 2)) ** 2;
        const p = p3(s, yan, Math.max(1, h));
        if (once) cubuk(once, p, .35, kablo);
        if (geceMi) kutu(isik, p[0], p[1] - .2, p[2], .9, .9, .9, 0, [.5, .65, 1]);
        if (h > 3) cubuk(p3(s, yan, 0), p, .09, kablo);
        once = p;
      }
    }
    const govde = a.mesh(geceMi ? M.duz.clone() : M.duz); if (geceMi) govde.material.emissive = new T.Color('#1c2c6a');
    sahne.add(govde);
    if (geceMi) sahne.add(isik.mesh(new T.MeshBasicMaterial({ vertexColors: true, fog: false })));
  }

  function binaKur(no, A) {
    const b = V.bina[no], n = (b.length - 2) / 2, cami = b[1] === 1, P = [];
    for (let i = 2; i < b.length; i += 2) P.push([b[i], b[i + 1]]);
    let cx = 0, cz = 0, alan = 0, taban = 1e9;
    for (let i = 0; i < n; i++) { const [x, z] = P[i], [u, v] = P[(i + 1) % n]; cx += x / n; cz += z / n; alan += x * v - u * z; taban = Math.min(taban, zemin(x, z)); }
    const donus = Math.sign(alan) || 1; alan = Math.abs(alan) / 2;
    const r = rast(no + 1), q = yakin(cx, cz), ust = q < 0 ? 0 : Math.max(0, Y[q] - taban - 1);
    let kat = b[0] || (alan < 60 ? 2 + (r * 2 | 0) : 3 + (r * r * 6 | 0));
    // Mecidiyeköy–Zincirlikuyu–Levent kuleleri
    const kule = !b[0] && alan > 650 && cx > 7400 && cx < 10200 && cz < -4200 && cz > -6800 && r > .45;
    if (kule) kat = 18 + (rast(no * 3) * 24 | 0);
    if (cami) kat = 3;
    const h = kat * 3, y0 = taban, renk = cami ? renkDizi('#d8d2c2') : SIVA[no % SIVA.length];
    const cam = kat > 11, mat = cam ? 2 : (no % 5 === 0 ? 1 : 0), dukkanli = !cami && !cam && kat > 2 && q >= 0 && (X[q] - cx) ** 2 + (Z[q] - cz) ** 2 < 90 * 90;
    const g = dukkanli ? Math.max(3.3, ust + 3.3) : 0;
    let u = rast(no) * 4 | 0;
    for (let i = 0; i < n; i++) {
      const [x, z] = P[i], [v, w] = P[(i + 1) % n], l = Math.hypot(v - x, w - z), k = Math.max(1, Math.round(l / 3.1));
      if (dukkanli) A.dukkan.dort([x, y0 + ust, z], [v, y0 + ust, w], [v, y0 + g, w], [x, y0 + g, z], u / 8, 0, (u + Math.max(1, Math.round(l / 4.5))) / 8, 1, BEYAZ);
      // yol kotunun altında kalan kısım düz duvar
      if (dukkanli && ust > 0) A.duz.dort([x, y0 - 1, z], [v, y0 - 1, w], [v, y0 + ust, w], [x, y0 + ust, z], 0, 0, 1, 1, renk);
      A.cephe[mat].dort([x, y0 + (dukkanli ? g : -1), z], [v, y0 + (dukkanli ? g : -1), w], [v, y0 + g + h, w], [x, y0 + g + h, z], u / 4, 0, (u + k) / 4, kat / 4, cam ? BEYAZ : renk);
      u += k;
      // yola yakın yüzler: balkon, tente, çatı kornişi
      if (l < .2) continue;
      const tx = (v - x) / l, tz = (w - z) / l, nx = tz * donus, nz = -tx * donus, P2 = [x, z, tx, tz, nx, nz];
      if (dukkanli) {
        const dx = X[q] - (x + v) / 2, dz = Z[q] - (z + w) / 2;
        if (dx * nx + dz * nz > .35 * Math.hypot(dx, dz)) cepheDetay(A, P2, l, no, i, kat, y0, g, renk);
      }
      if (!cami && !cam) cikma(A.duz, P2, 0, l, 0, .28, y0 + g + h - .22, y0 + g + h + .12, renk.map(c => Math.min(1, c * 1.12)));
    }
    const tepe = y0 + g + h;
    if (!cami && kat <= 5 && alan < 420 && n <= 8 && rast(no * 7) > .25) {
      const c = KIREMIT[no % 4], yuk = tepe + Math.min(3, Math.sqrt(alan) * .18);
      for (let i = 0; i < n; i++) { const [x, z] = P[i], [v, w] = P[(i + 1) % n]; A.duz.ucgen([x, tepe, z], [v, tepe, w], [cx, yuk, cz], [0, 0], [1, 0], [.5, 1], c); }
    } else {
      const c = cami ? renkDizi('#8b98a3') : DAM[no % 4];
      for (const t of T.ShapeUtils.triangulateShape(P.map(p => new T.Vector2(p[0], p[1])), [])) A.duz.ucgen(...t.map(i => [P[i][0], tepe, P[i][1]]), [0, 0], [1, 0], [0, 1], c);
      if (!cami && alan > 90) {
        kutu(A.duz, cx, tepe, cz, 3, 2.2, 3, r * 3, renk);
        // güneş enerjili su ısıtıcıları, depo ve çanak
        for (let k = 0; k < 3; k++) {
          const a = rast(no + k * 5) * 6.283, hx = cx + Math.cos(a) * Math.sqrt(alan) * .28, hz = cz + Math.sin(a) * Math.sqrt(alan) * .28;
          if (k < 2) { kutu(A.duz, hx, tepe + .9, hz, 1.6, .55, .55, r * 3, [.78, .79, .8]); A.duz.dort([hx - .8, tepe + .15, hz + .9], [hx + .8, tepe + .15, hz + .9], [hx + .8, tepe + .9, hz + .25], [hx - .8, tepe + .9, hz + .25], 0, 0, 1, 1, [.03, .05, .1]); }
          else { kutu(A.duz, hx, tepe, hz, .08, 1.1, .08, 0, DAM[1]); kutu(A.duz, hx, tepe + .9, hz, .8, .8, .08, a, [.82, .83, .85]); }
        }
      }
      if (kule) kutu(A.duz, cx, tepe + 2, cz, .4, 14, .4, 0, DAM[1]);
    }
    if (cami) {
      const yc = Math.min(11, Math.sqrt(alan) * .38), kub = renkDizi('#7f929d'), M2 = 10;
      for (let k = 0; k < 4; k++) for (let i = 0; i < M2; i++) {
        const p = (a, e) => [cx + Math.cos(a) * Math.cos(e) * yc, tepe + Math.sin(e) * yc, cz + Math.sin(a) * Math.cos(e) * yc];
        A.duz.dort(p(i / M2 * 6.283, k / 4 * 1.57), p((i + 1) / M2 * 6.283, k / 4 * 1.57), p((i + 1) / M2 * 6.283, (k + 1) / 4 * 1.57), p(i / M2 * 6.283, (k + 1) / 4 * 1.57), 0, 0, 1, 1, kub);
      }
      for (const i of [0, n >> 1]) {
        const x = P[i][0], z = P[i][1];
        kutu(A.duz, x, y0, z, 1.9, 30, 1.9, .78, renk); kutu(A.duz, x, y0 + 21, z, 3, .7, 3, .78, renk);
        for (let k = 0; k < 4; k++) { const d = .95, c = [[-d, -d], [d, -d], [d, d], [-d, d]]; A.duz.ucgen([x + c[k][0], y0 + 30, z + c[k][1]], [x + c[(k + 1) % 4][0], y0 + 30, z + c[(k + 1) % 4][1]], [x, y0 + 37, z], [0, 0], [1, 0], [0, 1], kub); }
      }
    }
  }

  function* parcaKur(no) {
    const A = { cephe: [new Ag(), new Ag(), new Ag()], dukkan: new Ag(), duz: new Ag(), yol: new Ag(), lamba: new Ag(), yaprak: new Ag(), ekstra: [] };
    const i0 = no * PARCA, i1 = Math.min(N - 1, i0 + PARCA);
    const p3 = (i, yan, y) => { const q = yer(i * ADIM, yan); return [q.x, y === undefined ? q.y : y, q.z]; };
    const ek = (i, yan, dy) => { const q = yer(i * ADIM, yan); return [q.x, q.y + dy, q.z]; };
    const beton = renkDizi('#c6c2b8'), koyu = renkDizi('#6d6a66'), celik = renkDizi('#9aa3ad'), cim = renkDizi('#5f7d3c'), toprak = renkDizi('#8d8676'), beton2 = renkDizi('#989389');
    for (let i = i0; i < i1; i++) {
      if (i % 8 === 7) yield;
      const v = i * ADIM / 24, w = (i + 1) * ADIM / 24;
      A.yol.dort(p3(i, KENAR_SOL), p3(i, KENAR_SAG), p3(i + 1, KENAR_SAG), p3(i + 1, KENAR_SOL), 0, v, 1, w, BEYAZ);
      // bariyerler: orta refüj, metrobüs ve kenarlar
      for (const [yan, yk, kal, r] of [[-7.55, .85, .25, beton], [-15.8, 1.1, .25, beton], [9.4, 1.0, .2, beton], [-32, 1.0, .2, beton]]) {
        for (const d of [-1, 1]) {
          const pr = [[kal * 1.5, 0], [kal * 1.35, .18], [kal * .62, .42], [kal * .5, yk]];
          for (let k = 0; k < 3; k++) A.duz.dort(ek(i, yan + d * pr[k][0], pr[k][1]), ek(i + 1, yan + d * pr[k][0], pr[k][1]), ek(i + 1, yan + d * pr[k + 1][0], pr[k + 1][1]), ek(i, yan + d * pr[k + 1][0], pr[k + 1][1]), 0, 0, 1, 1, k ? r : koyu);
        }
        const q = yer(i * ADIM + 1, yan + (yan < 0 && yan > -20 ? .12 : 0));
        if (i % 2 === 0) kutu(A.duz, q.x, q.y + yk, q.z, .07, .07, .04, Math.atan2(q.tx, q.tz), [1, .42, .03]);
        A.duz.dort(ek(i, yan - kal / 2, yk), ek(i, yan + kal / 2, yk), ek(i + 1, yan + kal / 2, yk), ek(i + 1, yan - kal / 2, yk), 0, 0, 1, 1, r);
      }
      // köprüde ayaklar, karada istinat duvarı
      const su = ustSu[i];
      for (const yan of [KENAR_SAG, KENAR_SOL]) {
        if (su) A.duz.dort(ek(i, yan, -2.6), ek(i + 1, yan, -2.6), ek(i + 1, yan, 0), ek(i, yan, 0), 0, 0, 1, 1, celik);
        else {
          const a = ek(i, yan, 0), b = ek(i + 1, yan, 0);
          A.duz.dort([a[0], Math.min(a[1], zemin(a[0], a[2])) - 1.5, a[2]], [b[0], Math.min(b[1], zemin(b[0], b[2])) - 1.5, b[2]], b, a, 0, 0, 1, 1, i % 2 ? koyu : toprak);
        }
      }
      if (su && i % 8 === 0 && !(bogaz && i > bogaz.bas && i < bogaz.son)) for (const yan of [4, -28]) { const q = yer(i * ADIM, yan); kutu(A.duz, q.x, -3, q.z, 3, q.y + 1, 3, Math.atan2(q.tx, q.tz), koyu); }
      // aydınlatma direkleri
      if (i % 5 === 0) for (const [yan, ic] of [[9.9, -1], [-32.6, 1]]) {
        const q = yer(i * ADIM, yan), aci = Math.atan2(q.tx, q.tz), k = yer(i * ADIM, yan + ic * 2.2);
        kutu(A.duz, q.x, q.y, q.z, .22, 10, .22, aci, celik); kutu(A.duz, (q.x + k.x) / 2, q.y + 9.9, (q.z + k.z) / 2, 2.4, .14, .14, aci, celik); kutu(A.lamba, k.x, k.y + 9.72, k.z, .7, .22, .4, aci, BEYAZ);
      }
      // yol kenarı çalı ve ağaçlar
      if (!su && i % 2 === 0) for (const yan of [11.6, -34.5]) { const q = yer(i * ADIM, yan); if (rast(i + yan) > .35) agac(A, q.x, q.y - .3, q.z, i + yan, .7); }
    }
    // metrobüs durakları (yaklaşık 1,2 km'de bir) ve yön tabelaları
    for (let s = DURAK_ILK; s < N * ADIM - 200; s += DURAK_ARA) if (s >= i0 * ADIM && s < i1 * ADIM && !ustSu[s / ADIM | 0]) durakKur(s, A);
    if (no % 6 === 3 && !durakYakin((no * PARCA + 20) * ADIM)) tabelaKur(no, A);
    yield;
    // arazi karoları (her karo yalnız bir parçada)
    const gorulen = new Set();
    for (let i = i0; i < i1; i += 2) for (let yan = -330; yan <= 310; yan += 32) {
      const q = yer(i * ADIM, yan), a = Math.floor(q.x / G), b = Math.floor(q.z / G), k = a + ',' + b;
      if (gorulen.has(k)) continue; gorulen.add(k);
      const sahip = yakin((a + .5) * G, (b + .5) * G, 6);
      if (sahip < 0 || Math.min(sayi - 1, sahip / PARCA | 0) !== no) continue;
      const n = (x, z) => [x * G, kose(x, z), z * G];
      const tonu = (x, z) => { const t = Math.sin(x * .9 + Math.sin(z * .7) * 2) + Math.sin(z * 1.3 - x * .4), r = rast(x * 17 + z * 5) * .08 - .04, c = t > .9 ? cim : t < -.6 ? toprak : beton2; return [c[0] + r, c[1] + r, c[2] + r]; };
      if (Math.max(kose(a, b), kose(a + 1, b), kose(a, b + 1), kose(a + 1, b + 1)) < 0) continue;
      for (const uc of [[[a, b], [a, b + 1], [a + 1, b]], [[a + 1, b], [a, b + 1], [a + 1, b + 1]]]) { A.duz.ucgen(...uc.map(([x, z]) => n(x, z)), [0, 0], [0, 1], [1, 0], BEYAZ); A.duz.c.length -= 9; for (const [x, z] of uc) A.duz.c.push(...tonu(x, z)); }
    }
    const ic = icerik[no];
    yield;
    let say = 0; for (const b of ic.bina) { binaKur(b, A); if (++say % 5 === 0) yield; }
    for (let i = 0; i < ic.agac.length; i += 2) {
      const x = ic.agac[i], z = ic.agac[i + 1], y = zemin(x, z);
      A.duz.dort([x - 7, y + .25, z - 7], [x + 7, y + .25, z - 7], [x + 7, y + .25, z + 7], [x - 7, y + .25, z + 7], 0, 0, 1, 1, cim);
      agac(A, x, y, z, i, 1);
      if (i % 60 === 58) yield;
    }
    const g = new T.Group();
    for (const [a, m] of [[A.cephe[0], M.cephe[0]], [A.cephe[1], M.cephe[1]], [A.cephe[2], M.cephe[2]], [A.dukkan, M.dukkan], [A.duz, M.duz], [A.yol, M.yol], [A.lamba, M.lamba]]) { const me = a.mesh(m); if (me) g.add(me); }
    { const me = A.yaprak.mesh(M.yaprak); if (me) g.add(me); }
    for (const me of A.ekstra) g.add(me);
    return g;
  }
  // yaprak kümesi dokusu (saydam zemin)
  function yaprakDokusu() {
    const t = tuval(256, 256, (x) => {
      for (let i = 0; i < 620; i++) {
        const a = Math.random() * 7, r = Math.sqrt(Math.random()) * 112, cx = 128 + Math.cos(a) * r, cy = 128 + Math.sin(a) * r;
        const ac = 150 + Math.random() * 105 - (cy - 128) * .35;
        x.save(); x.translate(cx, cy); x.rotate(Math.random() * 7);
        x.fillStyle = `rgb(${ac * .93 | 0},${Math.min(255, ac * 1.04) | 0},${ac * .8 | 0})`; x.beginPath(); x.ellipse(0, 0, 11 + Math.random() * 5, 5 + Math.random() * 3, 0, 0, 7); x.fill();
        x.strokeStyle = '#00000030'; x.lineWidth = 1; x.beginPath(); x.moveTo(-10, 0); x.lineTo(10, 0); x.stroke(); x.restore();
      }
    });
    t.wrapS = t.wrapT = T.ClampToEdgeWrapping; return t;
  }
  // çınar, ıhlamur ya da servi: gövde, dallar ve yaprak kartları
  function agac(A, x, y, z, k, o) {
    const r = j => rast(k * 3.7 + j * 1.31), servi = r(1) > .84;
    const h = (2.6 + r(2) * 2.6) * o, w = servi ? (.75 + r(3) * .35) * o : (1.7 + r(3) * 1.3) * o;
    const gov = renkDizi('#5a4332'), yap = renkDizi(servi ? '#38592f' : ['#6d9440', '#809c44', '#57853f', '#8f9a3c'][Math.abs(k | 0) % 4]);
    kutu(A.duz, x, y, z, .16 + o * .16, h * .75, .16 + o * .16, r(4) * 3, gov);
    const my = y + h * .72 + (servi ? w * 1.3 : w * .35), dik = servi ? 3.1 : .82, adet = servi ? 13 : o < 1 ? 11 : 17;
    for (let i = 0; i < adet; i++) {
      const aci = i * 2.39996 + k, yuk = 1 - 2 * (i + .5) / adet, cap = Math.sqrt(1 - yuk * yuk), uzak = .42 + r(10 + i) * .3;
      const cx = x + Math.cos(aci) * cap * w * uzak, cy = my + yuk * w * dik * uzak * 1.25, cz = z + Math.sin(aci) * cap * w * uzak;
      const boy = w * (.58 + r(30 + i) * .25), da = aci + r(50 + i) * 1.6, eg = (r(70 + i) - .5) * 1.4;
      const ux = Math.cos(da) * boy, uz = Math.sin(da) * boy, vx = -Math.sin(da) * Math.sin(eg) * boy, vy = Math.cos(eg) * boy * (servi ? 1.5 : 1), vz = Math.cos(da) * Math.sin(eg) * boy;
      const p = [[cx - ux - vx, cy - vy, cz - uz - vz], [cx + ux - vx, cy - vy, cz + uz - vz], [cx + ux + vx, cy + vy, cz + uz + vz], [cx - ux + vx, cy + vy, cz - uz + vz]];
      const n = p.map(q => { const a = q[0] - x, b = (q[1] - my) / dik + w * .25, c = q[2] - z, l = Math.hypot(a, b, c) || 1; return [a / l, b / l, c / l]; });
      const ton = .72 + .5 * (yuk * .5 + .5), renk = [yap[0] * ton, yap[1] * ton, yap[2] * ton];
      for (const [s0, s1, s2] of [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]]) {
        const uv = [[0, 0], [1, 0], [1, 1], [0, 1]];
        A.yaprak.ucgen(p[s0], p[s1], p[s2], uv[s0], uv[s1], uv[s2], renk); A.yaprak.n.push(...n[s0], ...n[s1], ...n[s2]);
      }
    }
  }
  // cepheye yapışık kutu: t boyunca a0..a1, dışarı d0..d1, yükseklik y0..y1
  function cikma(a, P, a0, a1, d0, d1, y0, y1, r) {
    const [ox, oz, tx, tz, nx, nz] = P, p = (u, d, y) => [ox + tx * u + nx * d, y, oz + tz * u + nz * d];
    a.dort(p(a0, d1, y0), p(a1, d1, y0), p(a1, d1, y1), p(a0, d1, y1), 0, 0, 1, 1, r);
    a.dort(p(a0, d0, y0), p(a0, d1, y0), p(a0, d1, y1), p(a0, d0, y1), 0, 0, 1, 1, r);
    a.dort(p(a1, d1, y0), p(a1, d0, y0), p(a1, d0, y1), p(a1, d1, y1), 0, 0, 1, 1, r);
    a.dort(p(a0, d0, y1), p(a0, d1, y1), p(a1, d1, y1), p(a1, d0, y1), 0, 0, 1, 1, r);
    a.dort(p(a0, d0, y0), p(a1, d0, y0), p(a1, d1, y0), p(a0, d1, y0), 0, 0, 1, 1, r);
  }
  const TENTE = ['#b5241f', '#1d5fa8', '#1f7a45', '#d98a12', '#e8e4da', '#6a2c4a'].map(renkDizi), CAMASIR = ['#f2f2f2', '#c62f3a', '#2b62b0', '#e8c33a', '#3a3f4a', '#d98ab0'].map(renkDizi);
  // yola bakan cephede balkon, korkuluk, çamaşır ve dükkân tentesi
  function cepheDetay(A, P, l, no, i, kat, y0, g, renk) {
    const acik = renk.map(v => Math.min(1, v * 1.18)), koyu = renk.map(v => v * .55), demir = [.05, .055, .065];
    if (g) for (let u = .5, k = 0; u + 2.4 < l; u += 4.5, k++) {
      if (rast(no + k * 7 + i) < .35) continue;
      const c = TENTE[(no + k) % 6], [ox, oz, tx, tz, nx, nz] = P, p = (a, d, y) => [ox + tx * a + nx * d, y, oz + tz * a + nz * d], b = Math.min(l - .4, u + 3.2);
      A.duz.dort(p(u, .02, y0 + g - .55), p(b, .02, y0 + g - .55), p(b, 1.25, y0 + g - 1.05), p(u, 1.25, y0 + g - 1.05), 0, 0, 1, 1, c);
      A.duz.dort(p(u, 1.25, y0 + g - 1.28), p(b, 1.25, y0 + g - 1.28), p(b, 1.25, y0 + g - 1.05), p(u, 1.25, y0 + g - 1.05), 0, 0, 1, 1, c);
    }
    if (l < 4.2) return;
    const adet = Math.max(1, Math.floor(l / 6.5)), gen = Math.min(3.6, l - 1.2), dolu = no % 3 === 0;
    for (let m = 0; m < adet; m++) {
      const mid = l * (m + .5) / adet, a0 = mid - gen / 2, a1 = mid + gen / 2;
      for (let f = 1; f < kat; f++) {
        const y = y0 + g + f * 3;
        cikma(A.duz, P, a0, a1, 0, 1.05, y - .14, y + .02, acik);
        if (dolu) { cikma(A.duz, P, a0, a1, .97, 1.05, y + .02, y + .95, f % 2 ? acik : koyu); for (const e of [a0, a1 - .08]) cikma(A.duz, P, e, e + .08, 0, .97, y + .02, y + .95, acik); }
        else {
          cikma(A.duz, P, a0, a1, .98, 1.04, y + .92, y + .99, demir);
          for (let e = a0; e < a1; e += .3) cikma(A.duz, P, e, e + .035, .99, 1.025, y, y + .93, demir);
          for (const e of [a0, a1 - .05]) cikma(A.duz, P, e, e + .05, 0, 1.0, y + .92, y + .99, demir);
        }
        const q = rast(no * 3 + f * 11 + m);
        if (q > .78) for (let s = 0; s < 3; s++) { const e = a0 + .25 + s * gen / 3.2; cikma(A.duz, P, e, e + .45 + q * .3, 1.06, 1.07, y + .2 + s % 2 * .15, y + .95, CAMASIR[(no + f + s) % 6]); }
        else if (q < .12) cikma(A.duz, P, a0 + .2, a0 + 1, .1, .5, y + .02, y + .6, [.75, .76, .78]);
      }
    }
  }
  function tabelaKur(no, A) {
    const i = no * PARCA + 20; if (i >= N - 30) return;
    const s = i * ADIM, q = yer(s), aci = Math.atan2(q.tx, q.tz), celik = renkDizi('#8e969f');
    for (const yan of [9.8, -8]) { const p = yer(s, yan); kutu(A.duz, p.x, p.y, p.z, .35, 6.6, .35, aci, celik); }
    const o = yer(s, .9); kutu(A.duz, o.x, o.y + 6.4, o.z, 18.2, .35, .35, aci, celik);
    const c = document.createElement('canvas'); c.width = 768; c.height = 128; const x = c.getContext('2d');
    x.fillStyle = '#0b4f9c'; x.fillRect(0, 0, 768, 128); x.strokeStyle = '#fff'; x.lineWidth = 6; x.strokeRect(8, 8, 752, 112);
    const ileri = semt(Math.min((N - 1) * ADIM, s + 2500)) || 'Kadıköy';
    x.fillStyle = '#fff'; x.font = 'bold 50px sans-serif'; x.textAlign = 'center'; x.fillText('↑ ' + ileri, 228, 82, 390); x.fillText('Kadıköy ' + ((N * ADIM - s) / 1000 | 0) + ' km', 600, 82, 290);
    x.fillRect(440, 24, 3, 80);
    const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace;
    const m = new T.Mesh(new T.PlaneGeometry(13, 2.2), new T.MeshBasicMaterial({ map: t }));
    const p = yer(s - .4, .9); m.position.set(p.x, p.y + 7.7, p.z); m.rotation.y = aci + Math.PI;
    A.ekstra.push(m);
  }
  const DURAK_ILK = 620, DURAK_ARA = 1180;
  const durakYakin = s => Math.abs(((s - DURAK_ILK) % DURAK_ARA + DURAK_ARA * 1.5) % DURAK_ARA - DURAK_ARA / 2) < 110;
  function yaziLevha(yazi, en, boy, zemin) {
    const c = document.createElement('canvas'); c.width = 512; c.height = Math.round(512 * boy / en); const x = c.getContext('2d');
    x.fillStyle = zemin; x.fillRect(0, 0, c.width, c.height); x.fillStyle = '#fff'; x.textAlign = 'center'; x.textBaseline = 'middle';
    let p = c.height * .6; x.font = `bold ${p}px sans-serif`; while (x.measureText(yazi).width > 470 && p > 10) x.font = `bold ${--p}px sans-serif`;
    x.fillText(yazi, 256, c.height / 2 + 2);
    const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace;
    return new T.Mesh(new T.PlaneGeometry(en, boy), new T.MeshBasicMaterial({ map: t }));
  }
  // orta peron, sundurma, korkuluk ve bütün yolu aşan yaya üst geçidi
  function durakKur(s, A) {
    const celik = renkDizi('#8d97a3'), beton = renkDizi('#bdb9b0'), sari = renkDizi('#e3b21a'), sac = renkDizi('#c7ced6'), kirmizi = renkDizi('#b3232b'), cam = renkDizi('#5d7688');
    const ORTA = -11.65, p = (u, yan, dy) => { const q = yer(u, yan); return [q.x, q.y + dy, q.z]; };
    // boyuna şerit yüzey (u0..u1, iki yanal nokta)
    const serit = (u0, u1, ya, ha, yb, hb, r) => { for (let u = u0; u < u1 - .01; u += 4) { const v = Math.min(u1, u + 4); A.duz.dort(p(u, ya, ha), p(v, ya, ha), p(v, yb, hb), p(u, yb, hb), 0, 0, 1, 1, r); } };
    const dik = (u, yan, y0, h, en, r) => { const q = yer(u, yan); kutu(A.duz, q.x, q.y + y0, q.z, en, h, en, Math.atan2(q.tx, q.tz), r); };
    const u0 = s - 36, u1 = s + 36;
    serit(u0, u1, ORTA - .9, .36, ORTA + .9, .36, beton);
    for (const k of [-.9, .9]) { serit(u0, u1, ORTA + k, 0, ORTA + k, .36, beton); serit(u0, u1, ORTA + k, .362, ORTA + k * .72, .362, sari); }
    for (let u = u0 + 3; u <= u1 - 3; u += 6) { dik(u, ORTA, .36, 3.35, .14, celik); if (((u - u0) / 6 | 0) % 2) { dik(u + 1.6, ORTA, .36, .42, .1, celik); dik(u + 2.8, ORTA, .36, .42, .1, celik); dik(u + 2.2, ORTA, .78, .07, .42, celik); dik(u + 3.0, ORTA, .36, 1.7, .06, cam); } }
    serit(u0 + 1, u1 - 1, ORTA - 1.5, 3.62, ORTA, 3.9, sac); serit(u0 + 1, u1 - 1, ORTA, 3.9, ORTA + 1.5, 3.62, sac);
    for (const k of [-1.5, 1.5]) serit(u0 + 1, u1 - 1, ORTA + k, 3.45, ORTA + k, 3.62, kirmizi);
    const ad = (semt(s) || 'DURAK').toLocaleUpperCase('tr');
    for (const u of [s - 24, s, s + 24]) { const m = yaziLevha(ad, 3.6, .55, '#0b4f9c'), q = yer(u - .1, ORTA); m.position.set(q.x, q.y + 3.05, q.z); m.rotation.y = Math.atan2(q.tx, q.tz) + Math.PI; A.ekstra.push(m); }
    // peronda bekleyen yolcular
    for (let k = 0; k < 26; k++) {
      const u = u0 + 4 + rast(s + k * 3) * 64, yan = ORTA + (rast(k * 7 + s) - .5) * .9, boy = .92 + rast(k) * .14;
      const ust = renkDizi(['#2b3a55', '#7a1f25', '#d9d6cf', '#1d1f24', '#3f6b4a', '#b8863b'][k % 6]), alt = renkDizi(['#20242c', '#3b4a68', '#4a4038'][k % 3]);
      for (const e of [-.09, .09]) dik(u, yan + e, .36, .8 * boy, .12, alt);
      dik(u, yan, .36 + .8 * boy, .62 * boy, .34, ust); dik(u, yan, .36 + 1.45 * boy, .24, .2, renkDizi(k % 4 ? '#c99a78' : '#2a1c14'));
    }
    // üst geçit: güverte, korkuluk, camlı yan, kemerli çatı
    const gu = s + 40, sol = -35.5, sag = 12.6, H = 5.7;
    const q = yer(gu, (sol + sag) / 2), aci = Math.atan2(q.tx, q.tz);
    kutu(A.duz, q.x, q.y + H, q.z, sag - sol, .45, 3.0, aci, beton);
    for (const k of [-1.45, 1.45]) {
      const w = yer(gu + k, (sol + sag) / 2);
      kutu(A.duz, w.x, w.y + H + .45, w.z, sag - sol, .55, .08, aci, kirmizi);
      kutu(A.duz, w.x, w.y + H + 2.55, w.z, sag - sol, .12, .1, aci, celik);
      for (let yan = sol + .3; yan < sag; yan += 2.4) { const n = yer(gu + k, yan); kutu(A.duz, n.x, n.y + H + 1.0, n.z, .08, 1.6, .08, aci, celik); }
    }
    kutu(A.duz, q.x, q.y + H + 2.67, q.z, sag - sol, .09, 3.3, aci, sac);
    for (const yan of [sol + .6, -15.8, ORTA, -7.55, sag - .6]) if (yan !== ORTA) dik(gu, yan, 0, H, .42, celik);
    // merdivenler: iki kaldırıma ve perona
    const merdiven = (yan, gen, bas, son, taban) => {
      const n = 18;
      for (let k = 0; k < n; k++) { const u = bas + (son - bas) * (k + .5) / n, h = H - (H - taban) * (k + 1) / n, w = yer(u, yan); kutu(A.duz, w.x, w.y + h, w.z, gen, .16, Math.abs(son - bas) / n + .05, Math.atan2(w.tx, w.tz), beton); }
      for (const d of [-gen / 2, gen / 2]) { A.duz.dort(p(bas, yan + d, H + .95), p(son, yan + d, taban + .95), p(son, yan + d, taban + 1.05), p(bas, yan + d, H + 1.05), 0, 0, 1, 1, celik); A.duz.dort(p(bas, yan + d, H - .2), p(son, yan + d, taban - .2), p(son, yan + d, taban + .1), p(bas, yan + d, H + .1), 0, 0, 1, 1, kirmizi); }
    };
    merdiven(ORTA, 1.4, gu - 1.5, s + 26, .36); merdiven(11.6, 1.8, gu + 1.5, gu + 13, 0); merdiven(-34.5, 1.8, gu + 1.5, gu + 13, 0);
    const lev = yaziLevha(ad + '  METROBÜS', 8, .9, '#b3232b'), w = yer(gu - 1.56, 0); lev.position.set(w.x, w.y + H + .45, w.z); lev.rotation.y = aci + Math.PI; A.ekstra.push(lev);
  }

  function semt(s) {
    const q = yer(s); let en = 1e12, ad = '';
    for (const [n, x, z, buyuk] of V.yer) { const d = ((x - q.x) ** 2 + (z - q.z) ** 2) * (buyuk ? .6 : 1); if (d < en) { en = d; ad = n; } }
    return ad;
  }

  // görünen parçalar: aynı anda bir parça kurulur, her karede en çok birkaç milisaniye
  const acik = new Map(); let yapim = null;
  const bosalt = g => g.traverse(m => { if (m.geometry) m.geometry.dispose(); if (m.material && m.material.map && !Object.values(M).includes(m.material) && !M.cephe.includes(m.material)) { m.material.map.dispose(); m.material.dispose(); } });
  function guncelle(s, hepsi) {
    const t = M && M.su.normalMap; if (t) { const z = performance.now() / 1000; t.offset.set(z * .05 % 1, z * .031 % 1); }
    const o = Math.min(sayi - 1, Math.max(0, s / ADIM / PARCA | 0));
    for (const [no, g] of acik) if (no < o - 2 || no > o + 5) { sahne.remove(g); bosalt(g); acik.delete(no); }
    if (!yapim) for (const no of [o, o + 1, o + 2, o - 1, o + 3, o + 4, o + 5]) if (no >= 0 && no < sayi && !acik.has(no)) { yapim = { no, is: parcaKur(no) }; break; }
    if (!yapim) return;
    // oyuncunun bulunduğu parça eksikse beklemeden bitirilir
    const acil = hepsi || yapim.no === o, bas = performance.now();
    for (;;) {
      const a = yapim.is.next();
      if (a.done) { acik.set(yapim.no, a.value); sahne.add(a.value); yapim = null; return; }
      if (!acil && performance.now() - bas > 4) return;
    }
  }
  return { kur, DURAK_ILK, DURAK_ARA, acikYol: () => { const l = []; for (const g of acik.values()) for (const m of g.children) if (m.material === M.yol) l.push(m); return l; }, guncelle, yer, semt, suMu, N, ADIM, uzunluk: (N - 1) * ADIM, gol, X, Z, Y, acikliklar, SERIT, KARSI, MB, SAG, SOL };
})();
