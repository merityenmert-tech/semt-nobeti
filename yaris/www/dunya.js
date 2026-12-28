// Gerçek güzergâh ve bina yerlerinden şehir kurar. Parça parça, ihtiyaç oldukça.
'use strict';
const Dunya = (() => {
  const T = THREE, V = VERI, ADIM = 8, PARCA = 40; // 40 örnek = 320 m
  // yol düzeni (rotanın sağı artı): dört gidiş şeridi, metrobüs yolu, dört karşı şerit
  const SERIT = [-5.4, -1.8, 1.8, 5.4], KARSI = [-29.1, -25.5, -21.9, -18.3], MB = [-9.8, -13.2];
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
  // 4 pencere genişliği x 4 kat
  function cepheDokusu(tip, gece) {
    return tuval(256, 256, (x) => {
      x.fillStyle = gece ? '#2a2c33' : '#e9e6df'; x.fillRect(0, 0, 256, 256); gurultu(x, 256, 256, 2500, .08);
      for (let k = 0; k < 4; k++) {
        if (tip === 2) { // cam kaplama
          x.fillStyle = '#7c95ab'; x.fillRect(0, k * 64, 256, 64);
          for (let i = 0; i < 8; i++) { const r = Math.random(); x.fillStyle = gece && r > .6 ? '#ffd98a' : `rgb(${60 + r * 60},${90 + r * 70},${120 + r * 80})`; x.fillRect(i * 32 + 2, k * 64 + 3, 28, 52); }
          x.fillStyle = '#c3ccd4'; x.fillRect(0, k * 64 + 58, 256, 6); continue;
        }
        if (tip === 1) { x.fillStyle = gece ? '#20222a' : '#c9c4bb'; x.fillRect(0, k * 64 + 52, 256, 12); }
        for (let i = 0; i < 4; i++) {
          const gx = i * 64 + (tip === 1 ? 8 : 15), gw = tip === 1 ? 48 : 34, gy = k * 64 + 12, gh = tip === 1 ? 40 : 36, r = Math.random();
          x.fillStyle = gece ? '#181a20' : '#fbfaf7'; x.fillRect(gx - 3, gy - 3, gw + 6, gh + 6);
          const g = x.createLinearGradient(0, gy, 0, gy + gh); g.addColorStop(0, '#8fa9c4'); g.addColorStop(1, '#27374a');
          x.fillStyle = gece ? (r > .55 ? (r > .8 ? '#ffe3a0' : '#e8b866') : '#10141d') : g; x.fillRect(gx, gy, gw, gh);
          if (!gece && r < .3) { x.fillStyle = r < .15 ? '#d9cbb4' : '#b8453a'; x.fillRect(gx, gy, gw * .4, gh); }
          x.fillStyle = gece ? '#15171c' : '#f2f0ea'; x.fillRect(gx + gw / 2 - 1, gy, 2, gh);
          x.fillStyle = '#0004'; x.fillRect(gx - 3, gy + gh + 3, gw + 6, 3);
          if (tip === 0 && r > .88) { x.fillStyle = '#d5d7da'; x.fillRect(gx + gw - 8, gy + gh + 4, 20, 10); }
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
    constructor() { this.p = []; this.u = []; this.c = []; }
    ucgen(a, b, c, ua, ub, uc, r) { this.p.push(...a, ...b, ...c); this.u.push(...ua, ...ub, ...uc); this.c.push(...r, ...r, ...r); }
    dort(a, b, c, d, u0, v0, u1, v1, r) { this.ucgen(a, b, c, [u0, v0], [u1, v0], [u1, v1], r); this.ucgen(a, c, d, [u0, v0], [u1, v1], [u0, v1], r); }
    mesh(mat) {
      if (!this.p.length) return null;
      const g = new T.BufferGeometry();
      g.setAttribute('position', new T.Float32BufferAttribute(this.p, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(this.u, 2)); g.setAttribute('color', new T.Float32BufferAttribute(this.c, 3));
      g.computeVertexNormals(); g.computeBoundingSphere();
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
  let M, sahne;
  function kur(s, vakit, env) {
    sahne = s;
    const gece = vakit === 'gece';
    const lam = (o) => new T.MeshLambertMaterial(Object.assign({ vertexColors: true, side: T.DoubleSide }, o));
    const cephe = [0, 1, 2].map(t => { const map = cepheDokusu(t, false), m = lam({ map }); if (gece) { m.emissiveMap = cepheDokusu(t, true); m.emissive = new T.Color('#999'); } return m; });
    const dukkan = lam({ map: dukkanDokusu(false) }); if (gece) { dukkan.emissiveMap = dukkanDokusu(true); dukkan.emissive = new T.Color('#888'); }
    M = {
      cephe, dukkan, duz: lam({}), yol: new T.MeshStandardMaterial({ map: yolDokusu(), roughness: .72, metalness: .08, envMap: env, envMapIntensity: .35, side: T.DoubleSide }),
      lamba: new T.MeshBasicMaterial({ color: gece || vakit === 'aksam' ? '#ffe2a8' : '#dfe4ea' }),
      su: new T.MeshStandardMaterial({ color: '#2d6f93', roughness: .16, metalness: .65, envMap: env, envMapIntensity: 1.1 }),
    };
    // dalga kabartması: tekrarlı gürültüden normal haritası, her karede kaydırılır
    const dalga = tuval(128, 128, (x) => {
      const im = x.createImageData(128, 128), h = (i, j) => { const u = i * Math.PI / 64, v = j * Math.PI / 64; return Math.sin(3 * u + 2 * v) + .6 * Math.sin(5 * v - 4 * u + 1) + .35 * Math.sin(11 * u + 7 * v + 2); };
      for (let j = 0; j < 128; j++) for (let i = 0; i < 128; i++) { const k = (j * 128 + i) * 4; im.data[k] = 128 + (h(i - 1, j) - h(i + 1, j)) * 120; im.data[k + 1] = 128 + (h(i, j - 1) - h(i, j + 1)) * 120; im.data[k + 2] = 255; im.data[k + 3] = 255; }
      x.putImageData(im, 0, 0);
    }, false);
    dalga.repeat.set(3200, 3200); M.su.normalMap = dalga; M.su.normalScale.set(.3, .3);
    Sinema.islakYol(M.yol);
    if (vakit === 'gece') { M.lamba.color.multiplyScalar(5); dukkan.emissive.multiplyScalar(2.2); for (const m of cephe) m.emissive.multiplyScalar(1.5); }
    const su = new T.Mesh(new T.PlaneGeometry(90000, 90000).rotateX(-Math.PI / 2), M.su); su.position.y = .2; sahne.add(su);
    ufuk();
    if (bogaz) kopru(bogaz);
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
    const a = new Ag(), kir = renkDizi('#c9ced6'), kablo = renkDizi('#e8ebf0');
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
        if (h > 3) cubuk(p3(s, yan, 0), p, .09, kablo);
        once = p;
      }
    }
    sahne.add(a.mesh(M.duz));
  }

  function binaKur(no, A) {
    const b = V.bina[no], n = (b.length - 2) / 2, cami = b[1] === 1, P = [];
    for (let i = 2; i < b.length; i += 2) P.push([b[i], b[i + 1]]);
    let cx = 0, cz = 0, alan = 0, taban = 1e9;
    for (let i = 0; i < n; i++) { const [x, z] = P[i], [u, v] = P[(i + 1) % n]; cx += x / n; cz += z / n; alan += x * v - u * z; taban = Math.min(taban, zemin(x, z)); }
    alan = Math.abs(alan) / 2;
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
    }
    const tepe = y0 + g + h;
    if (!cami && kat <= 5 && alan < 420 && n <= 8 && rast(no * 7) > .25) {
      const c = KIREMIT[no % 4], yuk = tepe + Math.min(3, Math.sqrt(alan) * .18);
      for (let i = 0; i < n; i++) { const [x, z] = P[i], [v, w] = P[(i + 1) % n]; A.duz.ucgen([x, tepe, z], [v, tepe, w], [cx, yuk, cz], [0, 0], [1, 0], [.5, 1], c); }
    } else {
      const c = cami ? renkDizi('#8b98a3') : DAM[no % 4];
      for (const t of T.ShapeUtils.triangulateShape(P.map(p => new T.Vector2(p[0], p[1])), [])) A.duz.ucgen(...t.map(i => [P[i][0], tepe, P[i][1]]), [0, 0], [1, 0], [0, 1], c);
      if (!cami && alan > 90) kutu(A.duz, cx, tepe, cz, 3, 2.2, 3, r * 3, renk);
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

  function parcaKur(no) {
    const A = { cephe: [new Ag(), new Ag(), new Ag()], dukkan: new Ag(), duz: new Ag(), yol: new Ag(), lamba: new Ag() };
    const i0 = no * PARCA, i1 = Math.min(N - 1, i0 + PARCA);
    const p3 = (i, yan, y) => { const q = yer(i * ADIM, yan); return [q.x, y === undefined ? q.y : y, q.z]; };
    const ek = (i, yan, dy) => { const q = yer(i * ADIM, yan); return [q.x, q.y + dy, q.z]; };
    const beton = renkDizi('#c6c2b8'), koyu = renkDizi('#6d6a66'), celik = renkDizi('#9aa3ad'), cim = renkDizi('#5f7d3c'), toprak = renkDizi('#8d8676');
    for (let i = i0; i < i1; i++) {
      const v = i * ADIM / 24, w = (i + 1) * ADIM / 24;
      A.yol.dort(p3(i, KENAR_SOL), p3(i, KENAR_SAG), p3(i + 1, KENAR_SAG), p3(i + 1, KENAR_SOL), 0, v, 1, w, BEYAZ);
      // bariyerler: orta refüj, metrobüs ve kenarlar
      for (const [yan, yk, kal, r] of [[-7.55, .85, .25, beton], [-15.8, 1.1, .25, beton], [9.4, 1.0, .2, beton], [-32, 1.0, .2, beton]]) {
        for (const d of [-kal, kal]) A.duz.dort(ek(i, yan + d, 0), ek(i + 1, yan + d, 0), ek(i + 1, yan + d * .5, yk), ek(i, yan + d * .5, yk), 0, 0, 1, 1, r);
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
      if (!su && i % 2 === 0) for (const yan of [11.6, -34.5]) { const q = yer(i * ADIM, yan); if (rast(i + yan) > .35) agac(A.duz, q.x, q.y - .3, q.z, i + yan, .7); }
    }
    // üst geçit ve yön tabelası
    if (no % 6 === 3) tabelaKur(no, A);
    // arazi karoları (her karo yalnız bir parçada)
    const gorulen = new Set();
    for (let i = i0; i < i1; i += 2) for (let yan = -330; yan <= 310; yan += 32) {
      const q = yer(i * ADIM, yan), a = Math.floor(q.x / G), b = Math.floor(q.z / G), k = a + ',' + b;
      if (gorulen.has(k)) continue; gorulen.add(k);
      const sahip = yakin((a + .5) * G, (b + .5) * G, 6);
      if (sahip < 0 || Math.min(sayi - 1, sahip / PARCA | 0) !== no) continue;
      const n = (x, z) => [x * G, kose(x, z), z * G], c = ((a * 7 + b * 13) % 5 + 5) % 5 === 0 ? cim : (a + b) % 2 ? toprak : renkDizi('#979083');
      if (Math.max(kose(a, b), kose(a + 1, b), kose(a, b + 1), kose(a + 1, b + 1)) < 0) continue;
      A.duz.ucgen(n(a, b), n(a, b + 1), n(a + 1, b), [0, 0], [0, 1], [1, 0], c); A.duz.ucgen(n(a + 1, b), n(a, b + 1), n(a + 1, b + 1), [1, 0], [0, 1], [1, 1], c);
    }
    const ic = icerik[no];
    for (const b of ic.bina) binaKur(b, A);
    for (let i = 0; i < ic.agac.length; i += 2) {
      const x = ic.agac[i], z = ic.agac[i + 1], y = zemin(x, z);
      A.duz.dort([x - 7, y + .25, z - 7], [x + 7, y + .25, z - 7], [x + 7, y + .25, z + 7], [x - 7, y + .25, z + 7], 0, 0, 1, 1, cim);
      agac(A.duz, x, y, z, i, 1);
    }
    const g = new T.Group();
    for (const [a, m] of [[A.cephe[0], M.cephe[0]], [A.cephe[1], M.cephe[1]], [A.cephe[2], M.cephe[2]], [A.dukkan, M.dukkan], [A.duz, M.duz], [A.yol, M.yol], [A.lamba, M.lamba]]) { const me = a.mesh(m); if (me) g.add(me); }
    if (A.tabela) g.add(A.tabela);
    return g;
  }
  // yuvarlak taçlı ağaç: üç halka
  function agac(a, x, y, z, k, o) {
    const h = (2.2 + rast(k) * 2.5) * o, w = (1.5 + rast(k + 5) * 1.3) * o, yap = renkDizi(['#3f6b2c', '#55772f', '#2f5a33', '#6a7f33'][Math.abs(k | 0) % 4]);
    if (o === 1) kutu(a, x, y, z, .35, h * .7, .35, 0, renkDizi('#6b4a32'));
    const taban = y + h * .45, halka = [[0, .05], [.45, .9], [1.15, 1], [1.8, .65], [2.25, .05]];
    for (let j = 0; j < halka.length - 1; j++) for (let i = 0; i < 7; i++) {
      const p = (i, [dy, r]) => { const aci = i * .8976 + k, g = 1 + (rast(k + i % 7 * 3 + dy) - .5) * .35; return [x + Math.cos(aci) * w * r * g, taban + dy * w, z + Math.sin(aci) * w * r * g]; };
      a.dort(p(i, halka[j]), p(i + 1, halka[j]), p(i + 1, halka[j + 1]), p(i, halka[j + 1]), 0, 0, 1, 1, yap);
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
    x.fillStyle = '#fff'; x.font = 'bold 50px sans-serif'; x.textAlign = 'center'; x.fillText('↑ ' + ileri, 250, 82); x.fillText('Kadıköy ' + ((N * ADIM - s) / 1000 | 0) + ' km', 570, 82);
    x.fillRect(440, 24, 3, 80);
    const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace;
    const m = new T.Mesh(new T.PlaneGeometry(13, 2.2), new T.MeshBasicMaterial({ map: t }));
    const p = yer(s - .4, .9); m.position.set(p.x, p.y + 7.7, p.z); m.rotation.y = aci + Math.PI;
    A.tabela = m;
  }

  function semt(s) {
    const q = yer(s); let en = 1e12, ad = '';
    for (const [n, x, z, buyuk] of V.yer) { const d = ((x - q.x) ** 2 + (z - q.z) ** 2) * (buyuk ? .6 : 1); if (d < en) { en = d; ad = n; } }
    return ad;
  }

  // görünen parçalar: her karede en çok bir yenisi kurulur
  const acik = new Map();
  function guncelle(s, hepsi) {
    const t = M && M.su.normalMap; if (t) { const z = performance.now() / 1000; t.offset.set(z * .11 % 1, z * .07 % 1); }
    const o = Math.min(sayi - 1, Math.max(0, s / ADIM / PARCA | 0));
    for (const [no, g] of acik) if (no < o - 2 || no > o + 5) { sahne.remove(g); g.traverse(m => m.geometry && m.geometry.dispose()); acik.delete(no); }
    for (const no of [o, o + 1, o + 2, o - 1, o + 3, o + 4, o + 5]) if (no >= 0 && no < sayi && !acik.has(no)) {
      const g = parcaKur(no); acik.set(no, g); sahne.add(g); if (!hepsi) break;
    }
  }
  return { kur, acikYol: () => { const l = []; for (const g of acik.values()) for (const m of g.children) if (m.material === M.yol) l.push(m); return l; }, guncelle, yer, semt, suMu, N, ADIM, uzunluk: (N - 1) * ADIM, gol, X, Z, Y, acikliklar, SERIT, KARSI, MB, SAG, SOL };
})();
