// Sürüş, trafik, kamera, göstergeler ve ses.
'use strict';
(() => {
  const T = THREE, D = Dunya, $ = id => document.getElementById(id);
  const test = location.search.includes('test');
  const kis = (v, a, b) => v < a ? a : v > b ? b : v;
  const ayar = { bas: 0, trafik: 1, vakit: 'gece', gaz: 0, hava: 'yagmur', grafik: 'sinema', kamera: 'alcak' };
  try { Object.assign(ayar, JSON.parse(localStorage.getItem('e5ayar2') || '{}')); } catch (e) { /* kayıt yoksa varsayılan */ }
  for (const k of ['bas', 'trafik', 'vakit', 'gaz', 'hava', 'grafik']) for (const b of document.querySelectorAll('#s-' + k + ' button')) {
    b.classList.toggle('on', b.dataset.v === String(ayar[k]));
    b.onclick = () => { ayar[k] = isNaN(b.dataset.v) ? b.dataset.v : +b.dataset.v; for (const o of b.parentNode.children) o.classList.toggle('on', o === b); };
  }

  let renderer, sahne, kamera, gunes, env, oran = Math.min(window.devicePixelRatio || 1, 1.5);
  const VAKIT = {
    sabah: { ust: '#3d78c2', ufuk: '#cfe0ee', sis: '#c3d4e4', gunes: '#fff1d8', gk: 2.1, gok: '#bcd4f0', yer: '#776d60', ak: 1.5, yon: [.55, .55, .35] },
    aksam: { ust: '#4a6fa8', ufuk: '#ffd09a', sis: '#e8c3a0', gunes: '#ffb45e', gk: 2.6, gok: '#b9c4e0', yer: '#8a6a50', ak: 1.35, yon: [.85, .26, .2] },
    gece: { ust: '#050a18', ufuk: '#2a3350', sis: '#1a2036', gunes: '#a8bdf0', gk: 1.1, gok: '#7f92cc', yer: '#5a4a3a', ak: 2.1, yon: [.3, .7, .2] },
  };
  let gokKubbe, gunesYonu;
  function sahneKur() {
    const v = Object.assign({}, VAKIT[ayar.vakit]), yagisli = ayar.hava === 'yagmur';
    // yağmurda gök kapanır, güneş zayıflar; gecede ince soğuk mavi sis
    if (yagisli && ayar.vakit !== 'gece') Object.assign(v, { ust: '#59687c', ufuk: '#9aa6b4', sis: '#8b97a6', gunes: '#cfd8e6', gk: v.gk * .45 });
    if (ayar.vakit === 'gece') Object.assign(v, { sis: '#17264a', ufuk: '#25335c' });
    renderer = new T.WebGLRenderer({ canvas: $('c'), antialias: true, powerPreference: 'high-performance', preserveDrawingBuffer: test });
    renderer.setPixelRatio(oran); renderer.toneMapping = T.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
    sahne = new T.Scene(); sahne.fog = ayar.vakit === 'gece' ? new T.Fog(v.sis, 8, yagisli ? 430 : 560) : new T.Fog(v.sis, yagisli ? 60 : 140, yagisli ? 800 : 1250);
    kamera = new T.PerspectiveCamera(62, 2, .5, 6000);
    gunesYonu = new T.Vector3(...v.yon).normalize();
    gokKubbe = new T.Mesh(new T.SphereGeometry(4000, 32, 16), new T.ShaderMaterial({
      side: T.BackSide, depthWrite: false, fog: false, toneMapped: false,
      uniforms: { ust: { value: new T.Color(v.ust) }, ufuk: { value: new T.Color(v.ufuk) }, g: { value: gunesYonu }, gr: { value: new T.Color(v.gunes) } },
      vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
      fragmentShader: `uniform vec3 ust,ufuk,g,gr;varying vec3 d;
        float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
        float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
        void main(){vec3 u=normalize(d);float y=max(u.y,0.);vec3 c=mix(ufuk,ust,pow(y,.5));
        vec2 p=u.xz/(y+.12)*1.6;float b=n(p)*.55+n(p*2.3)*.3+n(p*5.1)*.15;c=mix(c,mix(ufuk,vec3(1.),.45),smoothstep(.55,.82,b)*smoothstep(.02,.25,y)*.7*ufuk.r);
        float s=max(dot(u,g),0.);c+=gr*(pow(s,900.)*1.6+pow(s,40.)*.35+pow(s,6.)*.12);gl_FragColor=vec4(c,1.);
        #include <colorspace_fragment>
        }`,
    }));
    sahne.add(gokKubbe);
    // yansımalar için gökten çevre haritası
    const pm = new T.PMREMGenerator(renderer), es = new T.Scene();
    es.add(new T.Mesh(gokKubbe.geometry, gokKubbe.material));
    const zem = new T.Mesh(new T.CircleGeometry(3000, 24).rotateX(-Math.PI / 2), new T.MeshBasicMaterial({ color: v.yer })); zem.position.y = -30; es.add(zem);
    env = pm.fromScene(es, 0, 1, 6000).texture;
    sahne.add(new T.HemisphereLight(v.gok, v.yer, v.ak));
    gunes = new T.DirectionalLight(v.gunes, v.gk); gunes.position.copy(gunesYonu).multiplyScalar(100); sahne.add(gunes);
    D.kur(sahne, ayar.vakit, env);
    window.addEventListener('resize', boyut); boyut();
  }
  function boyut() { renderer.setSize(innerWidth, innerHeight, false); kamera.aspect = innerWidth / innerHeight; kamera.updateProjectionMatrix(); Sinema.boyut(); }

  // ---- oyuncu ----
  const ben = { s: 120, yan: 1.8, v: 0, aci: 0, yon: 0, nitro: 50, vites: 1, hasar: 0 };
  let araba, puan = 0, sure = 0, seri = 0, seriT = 0, sarsinti = 0, bitti = false, calisiyor = false;
  const tus = { sol: false, sag: false, gaz: false, fren: false, nitro: false };
  // joystick: x yön, y ileri(-) / geri(+); yarım itişte yarım yön, yarım gaz
  const kol = { x: 0, y: 0 };
  const gazMiktari = () => ayar.gaz || tus.gaz ? 1 : kis(-kol.y / .55, 0, 1);
  const frenMi = () => tus.fren || (kol.y > .45 && kol.y > Math.abs(kol.x) * .6);

  // ---- trafik ----
  const araclar = [];
  const tipSec = () => { const r = Math.random(); return r < .27 ? 'sedan' : r < .46 ? 'hatch' : r < .6 ? 'suv' : r < .76 ? 'taksi' : r < .85 ? 'minibus' : r < .92 ? 'kamyon' : 'otobus'; };
  function aracEkle(grup, serit, s, tur) {
    const m = Araclar.yap(tur, env); sahne.add(m);
    const agir = tur === 'kamyon' || tur === 'otobus' || tur === 'metrobus';
    const c = { m, tur, grup, serit, s, yan: 0, hiz: grup === 'mb' ? 17 : agir ? 17 + Math.random() * 4 : 20 + Math.random() * 9 + serit * (grup === 'ayni' ? 1.5 : -1.5), v: 0, uz: m.userData.uz, gen: m.userData.gen, gecildi: false, bekle: 3 + Math.random() * 10 };
    c.v = c.hiz; c.yan = seritYeri(c); araclar.push(c); if (ayar.vakit === 'gece') Sinema.aracIsiklari(c.m, false); return c;
  }
  const seritYeri = c => c.grup === 'ayni' ? D.SERIT[c.serit] : c.grup === 'karsi' ? D.KARSI[c.serit] : D.MB[c.serit];
  const bosMu = (grup, serit, s, pay) => araclar.every(o => o.grup !== grup || o.serit !== serit || Math.abs(o.s - s) > pay + o.uz) && !(grup === 'ayni' && Math.abs(ben.s - s) < pay + 10 && Math.abs(ben.yan - D.SERIT[serit]) < 3);
  function trafikKur() {
    for (const c of araclar) sahne.remove(c.m);
    araclar.length = 0;
    const doldur = (grup, adet, serit, ileri, geri, tur) => {
      for (let i = 0, d = 0; i < adet && d < adet * 30; d++) {
        const l = Math.random() * serit | 0, s = ben.s + geri + Math.random() * (ileri - geri);
        if (s < 0 || s > D.uzunluk || !bosMu(grup, l, s, grup === 'mb' ? 40 : 14)) continue;
        aracEkle(grup, l, s, tur || tipSec()); i++;
      }
    };
    doldur('ayni', Math.round(40 * ayar.trafik), 4, 850, -100);
    doldur('karsi', Math.round(24 * ayar.trafik), 4, 800, -100);
    doldur('mb', 8, 2, 800, -100, 'metrobus');
  }
  function trafik(dt) {
    for (const c of araclar) {
      const yon = c.grup === 'karsi' || (c.grup === 'mb' && c.serit === 1) ? -1 : 1;
      // önündeki araca (ve oyuncuya) göre hız
      let hedef = c.hiz;
      for (const o of araclar) {
        if (o === c || o.grup !== c.grup || Math.abs(o.yan - c.yan) > 2.6) continue;
        const ara = (o.s - c.s) * yon - (o.uz + c.uz) / 2;
        if ((o.s - c.s) * yon > 0 && ara < 28) hedef = Math.min(hedef, ara < 5 ? o.v * .85 : o.v + (ara - 8) * .25);
      }
      if (c.grup === 'ayni' && Math.abs(ben.yan - c.yan) < 2.4) {
        const ara = ben.s - c.s - (ben.uz + c.uz) / 2;
        if (ben.s > c.s && ara < 30) hedef = Math.min(hedef, Math.max(0, ara < 6 ? ben.v * .8 : ben.v + (ara - 8) * .3));
      }
      c.v += (Math.max(0, hedef) - c.v) * Math.min(1, dt * (hedef < c.v ? 4 : 1.2));
      c.s += c.v * dt * yon;
      // ara sıra şerit değiştirir (boşsa)
      c.bekle -= dt;
      if (c.grup !== 'mb' && c.bekle < 0) {
        c.bekle = 5 + Math.random() * 12;
        const l = c.serit + (Math.random() < .5 ? -1 : 1);
        if (l >= 0 && l < 4 && bosMu(c.grup, l, c.s, 16)) c.serit = l;
      }
      c.yan += kis(seritYeri(c) - c.yan, -dt * 1.8, dt * 1.8);
      // yalnız görüş dışındayken uzağa taşınır: gözünün önünde hiçbir araç kaybolmaz
      const fark = c.s - ben.s;
      if (fark < -240 || fark > 950 || c.s < 0 || c.s > D.uzunluk) {
        if (fark > -150 && fark < 500 && c.s >= 0 && c.s <= D.uzunluk) continue;
        const geriden = c.grup !== 'karsi' && !(c.grup === 'mb' && c.serit === 1) && c.hiz > ben.v + 3 && Math.random() < .5;
        const s = ben.s + (geriden ? -170 - Math.random() * 60 : 560 + Math.random() * 330);
        if (s > 0 && s < D.uzunluk && bosMu(c.grup, c.serit, s, c.grup === 'mb' ? 40 : 18)) { c.s = s; c.gecildi = s < ben.s; c.v = c.hiz; }
      }
      yerlestir(c.m, c.s, c.yan, yon < 0, 0);
      c.m.visible = c.s > 0 && c.s < D.uzunluk && c.s - ben.s < 900 && c.s - ben.s > -240;
    }
  }
  const nokta = {};
  function yerlestir(m, s, yan, ters, sapma) {
    D.yer(s, yan, nokta);
    m.position.set(nokta.x, nokta.y + .02, nokta.z);
    m.rotation.order = 'YXZ';
    m.rotation.y = Math.atan2(nokta.tx, nokta.tz) + (ters ? Math.PI : 0) - sapma;
    m.rotation.x = -Math.atan(nokta.egim) * (ters ? -1 : 1);
  }

  // ---- çarpışma ve kıl payı ----
  function carpisma(once) {
    for (const c of araclar) {
      const ds = c.s - ben.s, dy = ben.yan - c.yan;
      const bu = (c.uz + ben.uz) / 2 - .1, en = (c.gen + ben.gen) / 2 - .08;
      if (Math.abs(ds) < bu && Math.abs(dy) < en) {
        const goreli = Math.abs(ben.v - (c.grup === 'karsi' ? -c.v : c.v));
        if (Math.abs(once.s - c.s) >= bu - .35 || en - Math.abs(dy) > .7) {
          // önden / arkadan: hız karşıdakine iner, araçlar ayrılır
          const onde = ds > 0;
          ben.s = c.s - (onde ? bu : -bu);
          if (onde) { ben.v = Math.max(0, c.grup === 'karsi' ? 0 : c.v * .85); c.v += goreli * .15; } else ben.v += 2;
        } else {
          // yandan sürtme
          ben.yan = c.yan + Math.sign(dy || 1) * en; ben.aci = Math.sign(dy || 1) * .05; ben.v *= .985;
        }
        if (goreli > 3) { sarsinti = Math.min(1, goreli / 20); ben.hasar += goreli; Ses.carp(sarsinti); seri = 0; }
      }
      const gecti = ds < 0;
      if (gecti !== c.gecildi) {
        c.gecildi = gecti;
        const bosluk = Math.abs(dy) - (c.gen + ben.gen) / 2;
        if (gecti && bosluk > 0 && bosluk < 1.6 && ben.v > 20 && Math.abs(ds) < 8) {
          seri = seriT > 0 ? seri + 1 : 1; seriT = 4;
          const p = 1000 * Math.min(seri, 8); puan += p; ben.nitro = Math.min(100, ben.nitro + 12);
          goster($('kil'), `<span>Kıl payı ${seri > 1 ? 'x' + seri + ' ' : ''}+${p.toLocaleString('tr')}</span>`, 1.4); Ses.vin();
        }
      }
    }
  }

  function surus(dt) {
    const once = { s: ben.s };
    const fren = frenMi(), gm = fren || bitti ? 0 : gazMiktari(), gaz = gm > .05, nitro = tus.nitro && ben.nitro > 0 && !bitti;
    const azami = nitro ? 86 : 70;
    if (gaz || nitro) ben.v += (nitro ? 17 : 10.5 * gm) * Math.max(.05, 1 - (ben.v / azami) ** 2) * dt;
    else ben.v -= (.9 + ben.v * .012) * dt;
    if (fren || bitti) ben.v -= (bitti ? 9 : 24) * dt;
    if (ben.v > azami) ben.v -= (ben.v - azami) * dt;
    ben.v = Math.max(0, ben.v);
    ben.nitro = kis(ben.nitro + (nitro ? -22 : 1.5) * dt, 0, 100);
    // yön: hız arttıkça yumuşar; bırakınca yola paralel döner
    const kx = Math.abs(kol.x) < .08 ? 0 : kis(kol.x / .75, -1, 1);
    const gir = (ayar.kamera === 'sinema' ? -1 : 1) * kis(kx * (.55 + .45 * Math.abs(kx)) + (tus.sag ? 1 : 0) - (tus.sol ? 1 : 0), -1, 1);
    ben.yon += kis(gir - ben.yon, -dt * (gir ? 4 : 7), dt * (gir ? 4 : 7));
    const hedefAci = ben.yon * .2 * (1 - kis((ben.v - 20) / 110, 0, .45));
    ben.aci += (hedefAci - ben.aci) * Math.min(1, dt * 6);
    ben.s += Math.cos(ben.aci) * ben.v * dt;
    ben.yan += Math.sin(ben.aci) * ben.v * dt * (ben.v > 8 ? 1 : 1.6);
    const sag = D.SAG - ben.gen / 2, sol = D.SOL + ben.gen / 2 - .3;
    if (ben.yan > sag || ben.yan < sol) {
      const hizli = Math.abs(Math.sin(ben.aci)) * ben.v;
      ben.yan = kis(ben.yan, sol, sag); ben.aci = 0; ben.yon = 0; ben.v *= 1 - .25 * dt;
      if (hizli > 3) { sarsinti = Math.min(.8, hizli / 14); ben.v *= .9; Ses.carp(sarsinti); seri = 0; }
    }
    ben.s = kis(ben.s, 0, D.uzunluk - 2);
    carpisma(once);
    const sinir = [0, 16, 28, 40, 52, 63, 200];
    while (ben.v > sinir[ben.vites]) ben.vites++;
    while (ben.vites > 1 && ben.v < sinir[ben.vites - 1] - 3) ben.vites--;
    puan += ben.v * dt * (ben.v > 40 ? 3 : 1);
    yerlestir(araba, ben.s, ben.yan, false, -ben.aci);
    araba.rotation.z = ben.yon * kis(ben.v / 60, 0, 1) * .025;
    if (!bitti && ben.s > D.uzunluk - 120) bitir();
  }

  // ---- efektler: lastik dumanı, nitro alevi, hız çizgileri ----
  const dumanlar = [];
  let alevler = [], dumanSira = 0, dumanT = 0;
  function efektKur() {
    const c = document.createElement('canvas'); c.width = c.height = 64;
    const x = c.getContext('2d'), g = x.createRadialGradient(32, 32, 2, 32, 32, 31); g.addColorStop(0, '#ffffffcc'); g.addColorStop(1, '#ffffff00'); x.fillStyle = g; x.fillRect(0, 0, 64, 64);
    const doku = new T.CanvasTexture(c);
    for (let i = 0; i < 28; i++) { const s = new T.Sprite(new T.SpriteMaterial({ map: doku, color: ayar.vakit === 'gece' ? '#59606e' : '#d8d8d8', transparent: true, depthWrite: false })); s.visible = false; s.userData.omur = 0; sahne.add(s); dumanlar.push(s); }
    const koni = (r, l, renk, op) => new T.Mesh(new T.ConeGeometry(r, l, 10, 1, true).rotateX(-Math.PI / 2).translate(0, 0, -l / 2), new T.MeshBasicMaterial({ color: renk, transparent: true, opacity: op, blending: T.AdditiveBlending, depthWrite: false }));
    for (const gx of [-.49, .49]) { const a = new T.Group(); a.add(koni(.15, 1.5, '#ff7a1f', .7), koni(.075, .8, '#cfe6ff', .95)); a.position.set(gx, .38, -2.24); a.visible = false; araba.add(a); alevler.push(a); }
  }
  function efekt(dt) {
    const nitro = tus.nitro && ben.nitro > 0 && !bitti;
    for (const a of alevler) { a.visible = nitro; a.scale.set(1, 1, .8 + Math.random() * .45); }
    const patinaj = (ayar.hava === 'yagmur' && ben.v > 16) || (frenMi() && ben.v > 14) || (Math.abs(ben.yon) > .75 && ben.v > 30);
    dumanT -= dt;
    if (patinaj && dumanT <= 0) {
      dumanT = .035;
      for (const yan of [-.9, .9]) {
        const s = dumanlar[dumanSira++ % dumanlar.length];
        const p = D.yer(ben.s - 1.6, ben.yan + yan);
        s.position.set(p.x, p.y + .25, p.z); s.userData.omur = 1; s.visible = true;
      }
    }
    for (const s of dumanlar) {
      if (!s.visible) continue;
      const u = s.userData.omur -= dt * 1.7;
      if (u <= 0) { s.visible = false; continue; }
      s.position.y += dt * .9; s.scale.setScalar(.6 + (1 - u) * 2.6); s.material.opacity = u * .5;
    }
  }
  const izc = $('iz');
  function hizCizgileri() {
    const g = kis((ben.v - 42) / 36, 0, 1) + (tus.nitro && ben.nitro > 0 ? .35 : 0);
    izc.style.opacity = ayar.grafik === 'sinema' ? 0 : Math.min(1, g);
    if (g <= 0 || ayar.grafik === 'sinema') return;
    const w = izc.width = 480, h = izc.height = 240, x = izc.getContext('2d');
    x.strokeStyle = '#fff'; x.lineCap = 'round';
    for (let i = 0; i < 26; i++) {
      const a = Math.random() * Math.PI * 2, r = .62 + Math.random() * .3, u = .08 + Math.random() * .16, c = Math.cos(a) * w * .62, s = Math.sin(a) * h * .62;
      x.globalAlpha = .1 + Math.random() * .25; x.lineWidth = 1 + Math.random();
      x.beginPath(); x.moveTo(w / 2 + c * r, h * .46 + s * r); x.lineTo(w / 2 + c * (r + u), h * .46 + s * (r + u)); x.stroke();
    }
  }

  // ---- kamera ----
  const hedef = new T.Vector3(), bak = new T.Vector3(), yumusakKam = { s: 0, yan: 0, ilk: true };
  // alçak takip, yüksek takip ve 85 mm sinema kamerası (önden çapraz, ızgara net)
  const KAMERA = ['alcak', 'takip', 'sinema'], KAMERA_AD = { alcak: 'ALÇAK', takip: 'TAKİP', sinema: '85 MM' };
  let netUzaklik = 0;
  const izgara = new T.Vector3();
  function kameraGuncelle(dt) {
    const k = yumusakKam;
    if (k.ilk) { k.yan = ben.yan; k.ilk = false; }
    k.yan += (ben.yan - k.yan) * Math.min(1, dt * 5);
    let fov;
    netUzaklik = 0;
    if (ayar.kamera === 'sinema') {
      const s = ben.s + 14.5, yan = kis(k.yan + (k.yan > 2 ? -5.6 : 5.6), -6.2, 8.2);
      const kapali = araclar.some(c => c.m.visible && Math.abs(c.s - s) < c.uz / 2 + 1.5 && Math.abs(c.yan - yan) < 2);
      const p = D.yer(s, yan);
      kamera.position.set(p.x, p.y + (kapali ? 4.2 : .95), p.z);
      const q = D.yer(ben.s + .6, ben.yan); bak.set(q.x, q.y + .62, q.z); kamera.lookAt(bak);
      const g = D.yer(ben.s + 2.3, ben.yan); izgara.set(g.x, g.y + .55, g.z); netUzaklik = kamera.position.distanceTo(izgara);
      fov = 16; // 85 mm (35 mm karede)
    } else {
      const alcak = ayar.kamera === 'alcak', geri = (alcak ? 6.3 : 7.4) + ben.v * .01;
      const p = D.yer(ben.s - geri, k.yan * .96);
      hedef.set(p.x, p.y + (alcak ? 1.55 : 2.75), p.z);
      kamera.position.copy(hedef);
      const q = D.yer(ben.s + 11, ben.yan * .7 + k.yan * .3);
      bak.set(q.x, q.y + (alcak ? .75 : 1.0), q.z); kamera.lookAt(bak);
      fov = 56 + ben.v * .18 + (tus.nitro && ben.nitro > 0 ? 7 : 0);
    }
    if (sarsinti > 0) { kamera.position.x += (Math.random() - .5) * sarsinti * .5; kamera.position.y += (Math.random() - .5) * sarsinti * .3; sarsinti -= dt * 2; }
    kamera.fov += (fov - kamera.fov) * (Math.abs(fov - kamera.fov) > 20 ? 1 : Math.min(1, dt * 4)); kamera.updateProjectionMatrix();
    gokKubbe.position.copy(kamera.position);
  }
  function cizim(dt) {
    for (const t of araba.userData.teker) {
      t.don.rotation.x += ben.v * dt / .36; if (t.on) t.yon.rotation.y = -ben.yon * .35 * (1 - kis(ben.v / 90, 0, .6));
      t.mat.opacity = kis((ben.v - 8) / 30, 0, .55);
    }
    const sin = ayar.kamera === 'sinema';
    // karşıdan bakınca far hüzmesi ekranı yıkamasın
    for (const h of araba.userData.huzme || []) h.material.uniforms.guc.value = sin ? .045 : .16;
    if (farYer) farYer.material.opacity = sin ? .14 : .4;
    Sinema.ciz(dt, { s: ben.s, netlik: netUzaklik, hareket: calisiyor && !sin, gizle: D.acikYol(), komsu: araclar.filter(c => c.m.visible).sort((a, b) => Math.abs(a.s - ben.s) - Math.abs(b.s - ben.s)).slice(0, 5) });
  }
  function kameraDegis() {
    ayar.kamera = KAMERA[(KAMERA.indexOf(ayar.kamera) + 1) % 3];
    $('kamera').textContent = KAMERA_AD[ayar.kamera]; $('oyun').classList.toggle('cekim', ayar.kamera === 'sinema');
    try { localStorage.setItem('e5ayar2', JSON.stringify(ayar)); } catch (e) { /* kayıt yok */ }
    Sinema.sifirla();
  }

  // ---- göstergeler ----
  const zaman = {};
  function goster(el, html, sn) { el.innerHTML = html; el.style.opacity = 1; clearTimeout(zaman[el.id]); zaman[el.id] = setTimeout(() => el.style.opacity = 0, sn * 1000); }
  const hc = $('harita').getContext('2d'), kc = $('kadran').getContext('2d'), pc = $('profil').getContext('2d');
  let semtAdi = '', hudT = 0, aciklikNo = -1, golGoruldu = false;
  function kadran() {
    const x = kc; x.clearRect(0, 0, 280, 280);
    x.save(); x.translate(140, 140);
    x.fillStyle = '#0b1220bb'; x.beginPath(); x.arc(0, 0, 132, 0, 7); x.fill();
    const a0 = Math.PI * .75, ac = Math.PI * 1.5, kmh = ben.v * 3.6;
    x.lineWidth = 12; x.strokeStyle = '#ffffff22'; x.beginPath(); x.arc(0, 0, 114, a0, a0 + ac); x.stroke();
    x.strokeStyle = kmh > 220 ? '#ff5a3c' : '#5fd0ff'; x.beginPath(); x.arc(0, 0, 114, a0, a0 + ac * Math.min(1, kmh / 310)); x.stroke();
    x.fillStyle = '#ffffffaa'; x.strokeStyle = '#ffffff66'; x.lineWidth = 3; x.font = '17px sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle';
    for (let k = 0; k <= 300; k += 50) { const a = a0 + ac * k / 310, c = Math.cos(a), s = Math.sin(a); x.beginPath(); x.moveTo(c * 98, s * 98); x.lineTo(c * 106, s * 106); x.stroke(); x.fillText(k, c * 80, s * 80); }
    x.fillStyle = '#fff'; x.font = 'bold 62px sans-serif'; x.fillText(Math.round(kmh), 0, 8);
    x.font = '18px sans-serif'; x.fillText('km/s', 0, 46); x.font = 'bold 34px sans-serif'; x.fillStyle = '#ffc43d'; x.fillText(ben.vites, 0, 90);
    x.restore();
    $('nitro').firstElementChild.style.background = `conic-gradient(#7fd4ffaa ${ben.nitro}%, #0000 0)`;
    $('nitro').firstElementChild.style.webkitMask = 'radial-gradient(circle,#0000 60%,#000 62%)';
  }
  function harita() {
    const x = hc; x.clearRect(0, 0, 300, 300);
    x.save(); x.beginPath(); x.arc(150, 150, 146, 0, 7); x.clip();
    x.fillStyle = '#1b2430dd'; x.fillRect(0, 0, 300, 300);
    const q = D.yer(ben.s);
    x.translate(150, 200); x.rotate(Math.atan2(q.tx, q.tz) - Math.PI); x.scale(.45, .45); x.translate(-q.x, -q.z);
    x.fillStyle = '#2a6a96';
    const C = VERI.C;
    for (let i = -11; i <= 11; i++) for (let j = -11; j <= 11; j++) { const a = q.x + i * C, b = q.z + j * C; if (D.suMu(a, b)) x.fillRect(Math.floor(a / C) * C, Math.floor(b / C) * C, C + 2, C + 2); }
    const i0 = Math.max(0, (ben.s / D.ADIM | 0) - 100), i1 = Math.min(D.N - 1, i0 + 240);
    x.strokeStyle = '#ff9d2e'; x.lineWidth = 22; x.lineJoin = 'round'; x.beginPath();
    for (let i = i0; i <= i1; i += 4) x.lineTo(D.X[i], D.Z[i]);
    x.stroke();
    x.fillStyle = '#fff';
    for (const c of araclar) if (c.m.visible && Math.abs(c.s - ben.s) < 350) x.fillRect(c.m.position.x - 6, c.m.position.z - 6, 12, 12);
    x.restore();
    x.fillStyle = '#5fd0ff'; x.strokeStyle = '#fff'; x.lineWidth = 3; x.beginPath(); x.moveTo(150, 184); x.lineTo(164, 214); x.lineTo(150, 206); x.lineTo(136, 214); x.closePath(); x.fill(); x.stroke();
    x.beginPath(); x.arc(150, 150, 146, 0, 7); x.strokeStyle = '#fff8'; x.stroke();
  }
  let profilAz = 0, profilCok = 100;
  for (let i = 0; i < D.N; i += 10) profilCok = Math.max(profilCok, D.Y[i]);
  function profil() {
    const x = pc; x.clearRect(0, 0, 400, 80);
    x.beginPath(); x.moveTo(0, 80);
    for (let k = 0; k <= 100; k++) { const i = (D.N - 1) * k / 100 | 0; x.lineTo(k * 4, 74 - (D.Y[i] - profilAz) / (profilCok - profilAz) * 62); }
    x.lineTo(400, 80); x.fillStyle = '#ffffff30'; x.fill(); x.strokeStyle = '#ff9d2e'; x.lineWidth = 3; x.stroke();
    const f = ben.s / D.uzunluk, h = D.yer(ben.s).y;
    x.fillStyle = '#fff'; x.beginPath(); x.arc(f * 400, 74 - (h - profilAz) / (profilCok - profilAz) * 62, 7, 0, 7); x.fill();
  }
  const sureYaz = t => (t / 60 | 0) + ':' + String(t % 60 | 0).padStart(2, '0');
  function hud(dt) {
    kadran();
    hudT -= dt;
    if (hudT > 0) return;
    hudT = .1;
    harita(); profil();
    $('puan').textContent = Math.round(puan).toLocaleString('tr');
    $('sure').textContent = sureYaz(sure);
    $('kalan').textContent = `Kadıköy’e ${((D.uzunluk - ben.s) / 1000).toFixed(1).replace('.', ',')} km · rakım ${Math.round(D.yer(ben.s).y)} m`;
    const ad = D.semt(ben.s);
    if (ad !== semtAdi) { semtAdi = ad; $('semt').textContent = ad; if (sure > 2) goster($('yer'), ad, 2.4); }
    const i = ben.s / D.ADIM + 25, k = D.acikliklar.findIndex(a => a.ad && i >= a.bas && i <= a.son);
    if (!golGoruldu && D.gol >= 0 && Math.abs(ben.s / D.ADIM - D.gol) < 15) { golGoruldu = true; goster($('yer'), 'Küçükçekmece Gölü', 3.5); }
    if (k >= 0 && k !== aciklikNo) { aciklikNo = k; goster($('yer'), D.acikliklar[k].ad, 3.5); }
  }

  // ---- ses ----
  const Ses = (() => {
    let ac, g, o1, o2, filtre, ruzgar, gurultu;
    function ac0() {
      if (ac) { ac.resume(); return; }
      ac = new (window.AudioContext || window.webkitAudioContext)();
      g = ac.createGain(); g.gain.value = 0; filtre = ac.createBiquadFilter(); filtre.type = 'lowpass'; filtre.connect(g); g.connect(ac.destination);
      o1 = ac.createOscillator(); o1.type = 'sawtooth'; o2 = ac.createOscillator(); o2.type = 'square';
      const g2 = ac.createGain(); g2.gain.value = .5; o1.connect(filtre); o2.connect(g2); g2.connect(filtre); o1.start(); o2.start();
      gurultu = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const d = gurultu.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      const k = ac.createBufferSource(); k.buffer = gurultu; k.loop = true; const bf = ac.createBiquadFilter(); bf.type = 'bandpass'; bf.frequency.value = 500; bf.Q.value = .5;
      ruzgar = ac.createGain(); ruzgar.gain.value = 0; k.connect(bf); bf.connect(ruzgar); ruzgar.connect(ac.destination); k.start();
    }
    function guncelle() {
      if (!ac) return;
      const sinir = [0, 16, 28, 40, 52, 63, 88], a = sinir[ben.vites - 1], devir = kis((ben.v - a) / (sinir[ben.vites] - a), 0, 1);
      const f = 42 + devir * 78 + ben.vites * 6, t = ac.currentTime;
      o1.frequency.setTargetAtTime(f, t, .04); o2.frequency.setTargetAtTime(f * .503, t, .04);
      filtre.frequency.setTargetAtTime(260 + devir * 700 + gazMiktari() * 350, t, .05);
      g.gain.setTargetAtTime(calisiyor ? (gazMiktari() > .05 || tus.nitro ? .11 : .06) : 0, t, .08);
      ruzgar.gain.setTargetAtTime(calisiyor ? (ben.v / 80) ** 2 * .22 : 0, t, .1);
    }
    function patlat(frek, sn, ses, tip) {
      if (!ac) return;
      const k = ac.createBufferSource(); k.buffer = gurultu; const f = ac.createBiquadFilter(); f.type = tip; f.frequency.value = frek;
      const v = ac.createGain(); v.gain.setValueAtTime(ses, ac.currentTime); v.gain.exponentialRampToValueAtTime(.001, ac.currentTime + sn);
      k.connect(f); f.connect(v); v.connect(ac.destination); k.start(0, Math.random() * .4, sn);
    }
    let son = 0;
    return { ac: ac0, guncelle, carp: s => { if (ac && ac.currentTime - son > .25) { son = ac.currentTime; patlat(700, .35, .25 + s * .5, 'lowpass'); } }, vin: () => patlat(1800, .3, .18, 'bandpass'), sus: () => ac && ac.suspend() };
  })();

  // ---- akış ----
  let onceki = 0, kareSayisi = 0, kareT = 0;
  function kare(t) {
    if (!test) requestAnimationFrame(kare);
    const dt = test ? 1 / 30 : Math.min(.05, (t - onceki) / 1000 || .016); onceki = t;
    if (calisiyor) { sure += bitti ? 0 : dt; seriT -= dt; surus(dt); trafik(dt); D.guncelle(ben.s); kameraGuncelle(dt); efekt(dt); hizCizgileri(); hud(dt); Ses.guncelle(); }
    cizim(dt);
    // kare hızı düşerse çözünürlüğü azaltır
    if (calisiyor && !test) { kareSayisi++; kareT += dt; if (kareT > 3) { if (kareSayisi / kareT < 34) { if (oran > .9) { oran = Math.max(.9, oran - .2); renderer.setPixelRatio(oran); boyut(); } else Sinema.hafiflet(); } kareSayisi = 0; kareT = 0; } }
  }
  let yerKurulu = 0;
  function konumla() {
    yerKurulu = ayar.bas;
    let s = Math.max(120, D.uzunluk * ayar.bas);
    if (ayar.bas > .7) { const b = D.acikliklar.find(a => a.ad === 'İstanbul Boğazı'); if (b) s = b.bas * D.ADIM - 900; }
    else if (ayar.bas > .5) { const h = D.acikliklar.find(a => a.ad === 'Haliç'); if (h) s = h.bas * D.ADIM - 800; }
    ben.s = s; ben.v = 0; puan = 0; sure = 0; yumusakKam.ilk = true;
    D.guncelle(s, true); for (let i = 0; i < 7; i++) D.guncelle(s);
    trafikKur(); yerlestir(araba, s, ben.yan, false, 0); trafik(0); kameraGuncelle(.1);
  }
  function basla() {
    if (yerKurulu !== ayar.bas) konumla();
    try { localStorage.setItem('e5ayar2', JSON.stringify(ayar)); } catch (e) { /* kayıt tutulamayabilir */ }
    Ses.ac();
    $('menu').classList.add('gizli'); $('oyun').classList.remove('gizli');
    document.querySelector('#kol .g').textContent = ayar.gaz ? 'OTO GAZ' : 'GAZ';
    calisiyor = true;
  }
  // gece farların yola vuran ışığı
  function farIsigi() {
    const c = document.createElement('canvas'); c.width = 128; c.height = 256; const x = c.getContext('2d');
    for (const gx of [44, 84]) { const g = x.createRadialGradient(gx, 180, 4, gx, 120, 130); g.addColorStop(0, '#fff2cc'); g.addColorStop(.45, '#8a7a50'); g.addColorStop(1, '#000'); x.globalCompositeOperation = 'lighter'; x.fillStyle = g; x.fillRect(0, 0, 128, 256); }
    const m = new T.Mesh(new T.PlaneGeometry(11, 28).rotateX(-Math.PI / 2), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), blending: T.AdditiveBlending, transparent: true, depthWrite: false, opacity: .4, fog: false }));
    m.position.set(0, .12, 16); m.rotation.y = Math.PI; m.renderOrder = 3;
    return m;
  }
  let farYer;
  function hazirla() {
    sahneKur();
    araba = Araclar.yap('spor', env, '#1456d6'); sahne.add(araba);
    if (ayar.vakit === 'gece') araba.add(farYer = farIsigi());

    ben.uz = araba.userData.uz; ben.gen = araba.userData.gen;
    efektKur();
    Sinema.kur({ renderer, sahne, kamera, araba, gece: ayar.vakit === 'gece', islak: ayar.hava === 'yagmur', sinema: ayar.grafik === 'sinema' });
    $('kamera').textContent = KAMERA_AD[ayar.kamera]; $('oyun').classList.toggle('cekim', ayar.kamera === 'sinema');
    $('kamera').onclick = kameraDegis;
    konumla();
  }
  function bitir() {
    bitti = true;
    const son = Math.round(puan), sonSure = sure;
    let en = 0;
    try { en = +localStorage.getItem('e5puan') || 0; localStorage.setItem('e5puan', Math.max(en, son)); } catch (e) { /* kayıt yok */ }
    setTimeout(() => {
      $('menu').classList.remove('gizli'); $('oyun').classList.add('gizli'); calisiyor = false; Ses.sus();
      $('aciklama').textContent = `Kadıköy’e vardın! Süre ${sureYaz(sonSure)} · Puan ${son.toLocaleString('tr')} · En iyi ${Math.max(en, son).toLocaleString('tr')}`;
      $('basla').textContent = 'TEKRAR'; $('basla').onclick = () => location.reload();
    }, 3000);
  }
  {
    const alan = $('kolalan'), el = $('kol'), top = el.lastElementChild;
    let id = null, mx = 0, my = 0;
    const oynat = e => {
      const r = el.offsetWidth * .34;
      let x = (e.clientX - mx) / r, y = (e.clientY - my) / r;
      const u = Math.hypot(x, y); if (u > 1) { x /= u; y /= u; }
      kol.x = x; kol.y = y; top.style.transform = `translate(${x * r}px,${y * r}px)`;
    };
    // parmağın değdiği yer merkez olur
    alan.addEventListener('pointerdown', e => {
      e.preventDefault(); if (id !== null) return;
      id = e.pointerId; alan.setPointerCapture(id);
      const w = el.offsetWidth / 2;
      mx = kis(e.clientX, w, innerWidth * .48); my = kis(e.clientY, innerHeight * .35, innerHeight - w);
      el.style.left = (mx - w) + 'px'; el.style.bottom = (innerHeight - my - w) + 'px'; oynat(e);
    });
    alan.addEventListener('pointermove', e => { if (e.pointerId === id) oynat(e); });
    for (const ad of ['pointerup', 'pointercancel', 'lostpointercapture']) alan.addEventListener(ad, e => {
      if (e.pointerId !== id) return;
      id = null; kol.x = kol.y = 0; top.style.transform = ''; el.style.left = el.style.bottom = '';
    });
  }
  for (const k of ['nitro']) {
    const el = $(k);
    el.addEventListener('pointerdown', e => { e.preventDefault(); el.setPointerCapture(e.pointerId); tus[k] = true; el.classList.add('on'); });
    for (const ad of ['pointerup', 'pointercancel', 'lostpointercapture']) el.addEventListener(ad, () => { tus[k] = false; el.classList.remove('on'); });
  }
  const KLAVYE = { ArrowLeft: 'sol', ArrowRight: 'sag', ArrowUp: 'gaz', ArrowDown: 'fren', ' ': 'nitro' };
  addEventListener('keydown', e => { if (KLAVYE[e.key]) tus[KLAVYE[e.key]] = true; });
  addEventListener('keyup', e => { if (KLAVYE[e.key]) tus[KLAVYE[e.key]] = false; });
  $('durdur').onclick = () => { calisiyor = false; Ses.sus(); $('menu').classList.remove('gizli'); $('basla').textContent = 'DEVAM'; };
  document.addEventListener('visibilitychange', () => { if (document.hidden && calisiyor) $('durdur').onclick(); });
  let vakitKurulu;
  $('basla').onclick = () => {
    // vakit değiştiyse sahne yeniden kurulmalı
    if (vakitKurulu !== ayar.vakit + ayar.hava + ayar.grafik) { try { localStorage.setItem('e5ayar2', JSON.stringify(ayar)); } catch (e) { /* kayıt yok */ } sessionStorage.setItem('e5basla', '1'); location.reload(); return; }
    basla();
  };
  hazirla(); vakitKurulu = ayar.vakit + ayar.hava + ayar.grafik;
  requestAnimationFrame(kare);
  if (sessionStorage.getItem('e5basla')) { sessionStorage.removeItem('e5basla'); basla(); }
  if (test) window.oyunTest = { kameraDegis, basla, ben, kol, tus, ayar, araclar, git: s => { ben.s = s; yumusakKam.ilk = true; D.guncelle(s, true); for (let i = 0; i < 8; i++) D.guncelle(s); trafikKur(); }, adim: n => { for (let i = 0; i < n; i++) { sure += 1 / 30; seriT -= 1 / 30; surus(1 / 30); trafik(1 / 30); D.guncelle(ben.s); kameraGuncelle(1 / 30); efekt(1 / 30); hizCizgileri(); hud(1 / 30); if (i >= n - 2) cizim(1 / 30); } if (!n) cizim(1 / 30); }, bilgi: () => ({ s: ben.s, v: ben.v, yan: ben.yan, puan, hasar: ben.hasar, ucgen: renderer.info.render.triangles, cizim: renderer.info.render.calls, uzunluk: D.uzunluk, acik: D.acikliklar.map(a => [a.ad, a.bas * 8, a.son * 8]) }) };
})();
