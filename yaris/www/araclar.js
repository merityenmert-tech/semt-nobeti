// Bütün araçlar kodla çizilir: yan profil kalınlaştırılır, camlar, tekerlekler ve farlar eklenir.
'use strict';
const Araclar = (() => {
  const T = THREE;
  // parçaları tek ağda toplar (köşe renkli)
  function birlestir(parcalar) {
    const P = [], N = [], C = [];
    for (const [g0, renk] of parcalar) {
      const g = g0.index ? g0.toNonIndexed() : g0;
      const p = g.attributes.position, n = g.attributes.normal, c = new T.Color(renk);
      for (let i = 0; i < p.count; i++) {
        P.push(p.getX(i), p.getY(i), p.getZ(i)); N.push(n.getX(i), n.getY(i), n.getZ(i)); C.push(c.r, c.g, c.b);
      }
    }
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(P, 3));
    g.setAttribute('normal', new T.Float32BufferAttribute(N, 3));
    g.setAttribute('color', new T.Float32BufferAttribute(C, 3));
    return g;
  }
  const kutu = (w, h, l, x, y, z) => new T.BoxGeometry(w, h, l).translate(x, y, z);
  // profil: [z, y] noktaları (z ileri); en: genişlik; pah: kenar yuvarlatma
  function profil(nokta, en, pah) {
    const s = new T.Shape();
    nokta.forEach(([z, y], i) => i ? s.lineTo(z, y) : s.moveTo(z, y));
    const g = new T.ExtrudeGeometry(s, { depth: en - pah * 2, bevelEnabled: true, bevelSize: pah, bevelThickness: pah, bevelOffset: -pah, bevelSegments: 2 });
    g.translate(0, 0, -(en - pah * 2) / 2);
    g.rotateY(-Math.PI / 2);
    return g;
  }
  function tekerler(liste, x, r, z) {
    for (const tz of z) for (const tx of [-x, x]) {
      liste.push([new T.CylinderGeometry(r, r, .26, 16).rotateZ(Math.PI / 2).translate(tx, r, tz), '#15161a']);
      liste.push([new T.CylinderGeometry(r * .62, r * .62, .02, 12).rotateZ(Math.PI / 2).translate(tx + Math.sign(tx) * .14, r, tz), '#c3c8d0']);
      for (let k = 0; k < 5; k++) liste.push([kutu(.03, r * .9, .06, 0, 0, 0).rotateX(k * Math.PI / 5).translate(tx + Math.sign(tx) * .155, r, tz), '#4a4f58']);
    }
  }
  const camRengi = '#14212e';
  function otomobil(o) {
    const L = o.uz, W = o.gen, h = o.bel, H = o.tavan, a = L / 2;
    const govde = [], diger = [];
    govde.push([profil([[-a, .42], [-a, h - .06], [-a + .25, h + .02], [o.c0, h + .02], [o.c3, h], [a - .5, h - .1], [a, h - .3], [a, .4], [a - .25, .26], [-a + .25, .26]], W, .14), '#ffffff']);
    // kabin camı ve tavan
    diger.push([profil([[o.c0, h - .02], [o.c1, H - .05], [o.c2, H - .05], [o.c3, h - .04]], W - .2, .08), camRengi]);
    govde.push([profil([[o.c1 - .06, H - .09], [o.c1 + .08, H], [o.c2 - .1, H], [o.c2 + .04, H - .09]], W - .22, .05), '#ffffff']);
    for (const x of [-(W / 2 - .12), W / 2 - .12]) govde.push([kutu(.05, H - h - .05, .09, x, (H + h) / 2 - .03, (o.c1 + o.c2) / 2), '#ffffff']);
    tekerler(diger, W / 2 - .08, o.r, [o.t0, o.t1]);
    for (const x of [-W * .32, W * .32]) {
      diger.push([kutu(W * .24, .11, .06, x, h - .22, a), '#fff6d0']);
      diger.push([kutu(W * .26, .13, .06, x, h - .2, -a), '#e0121c']);
      diger.push([kutu(.09, .1, .2, x < 0 ? -W / 2 - .02 : W / 2 + .02, h + .1, o.c3 - .25), '#1a1d22']);
    }
    diger.push([kutu(W * .55, .18, .05, 0, .48, a + .005), '#101216']);
    diger.push([kutu(W * .9, .18, .07, 0, .34, -a + .02), '#1b1d22']);
    diger.push([kutu(.5, .12, .02, 0, .55, -a - .035), '#e9edf2']);
    if (o.kanat) { diger.push([kutu(W * .86, .05, .3, 0, h + .22, -a + .2), '#10141c']); for (const x of [-.55, .55]) diger.push([kutu(.06, .2, .1, x, h + .1, -a + .22), '#10141c']); }
    if (o.taksi) { diger.push([kutu(.5, .16, .25, 0, H + .08, (o.c1 + o.c2) / 2), '#ffd21f']); diger.push([kutu(W + .02, .12, L * .5, 0, .72, 0), '#20222a']); }
    return { govde: birlestir(govde), diger: birlestir(diger), uz: L, gen: W };
  }
  function uzun(o) {
    const L = o.uz, W = o.gen, H = o.tavan, a = L / 2;
    const govde = [[profil([[-a, .5], [-a, H - .15], [-a + .2, H], [a - .35, H], [a, H - .7], [a, .5], [a - .2, .38], [-a + .2, .38]], W, .16), '#ffffff']];
    const diger = [];
    diger.push([kutu(W + .02, o.cam, L - 1.3, 0, H - .35 - o.cam / 2, -.25), camRengi]);
    for (let z = -a + 1.6; z < a - 1.2; z += 1.45) govde.push([kutu(W + .05, o.cam, .08, 0, H - .35 - o.cam / 2, z), '#ffffff']);
    diger.push([kutu(W - .25, o.cam + .15, .05, 0, H - .9, a - .02), camRengi]);
    diger.push([kutu(W - .5, o.cam - .1, .05, 0, H - .65, -a - .015), camRengi]);
    if (o.serit) diger.push([kutu(W + .04, .22, L - .5, 0, 1.15, 0), o.serit]);
    diger.push([kutu(W - .3, .16, L * .7, 0, H + .08, 0), '#5a6068']);
    tekerler(diger, W / 2 - .1, o.r, o.teker);
    for (const x of [-W * .34, W * .34]) { diger.push([kutu(.38, .16, .06, x, .85, a), '#fff6d0']); diger.push([kutu(.3, .3, .06, x, 1, -a), '#e0121c']); }
    diger.push([kutu(W, .25, .2, 0, .5, -a), '#22242a']);
    return { govde: birlestir(govde), diger: birlestir(diger), uz: L, gen: W };
  }
  function metrobus() {
    const a = uzun({ uz: 9, gen: 2.55, tavan: 3.15, cam: 1.15, r: .5, teker: [-2.8, 2.8], serit: '#1d1f26' });
    const govde = [], diger = [];
    for (const z of [4.65, -4.65]) {
      govde.push([a.govde.clone().translate(0, 0, z), '#ffffff']);
      diger.push(a.diger.clone().translate(0, 0, z));
    }
    const koruk = birlestir([[kutu(2.35, 2.5, .5, 0, 1.75, 0), '#202228']]);
    const bir = gs => { const P = [], N = [], C = []; for (const g of gs) { P.push(...g.attributes.position.array); N.push(...g.attributes.normal.array); C.push(...g.attributes.color.array); }
      const r = new T.BufferGeometry(); r.setAttribute('position', new T.Float32BufferAttribute(P, 3)); r.setAttribute('normal', new T.Float32BufferAttribute(N, 3)); r.setAttribute('color', new T.Float32BufferAttribute(C, 3)); return r; };
    return { govde: birlestir(govde), diger: bir([...diger, koruk]), uz: 18.3, gen: 2.55 };
  }
  function kamyon() {
    const govde = [[kutu(2.4, 1.9, 2.1, 0, 1.75, 2.9), '#ffffff'], [kutu(2.3, .5, .3, 0, .9, 4.0), '#ffffff']];
    const diger = [[kutu(2.5, 2.6, 5.4, 0, 2.25, -1.1), '#d8dce2'], [kutu(2.2, .3, 7.6, 0, .85, 0), '#23252b'], [kutu(2.2, .8, .06, 0, 2.15, 3.96), camRengi], [kutu(2.42, .7, 1.0, 0, 2.2, 3.2), camRengi]];
    tekerler(diger, 1.1, .52, [3.0, -1.9, -3.1]);
    for (const x of [-.85, .85]) { diger.push([kutu(.35, .16, .06, x, 1.05, 4.17), '#fff6d0']); diger.push([kutu(.3, .18, .06, x, .9, -3.82), '#e0121c']); }
    return { govde: birlestir(govde), diger: birlestir(diger), uz: 8.2, gen: 2.5 };
  }
  // oyuncunun spor arabası: alçak, kavisli gövde
  function spor() {
    const W = 1.98, govde = [], diger = [];
    // tekerlek oyuklu yan profil
    const alt = []; for (const tz of [1.45, -1.4]) for (let i = 0; i <= 8; i++) { const a = i * Math.PI / 8; alt.push([tz + Math.cos(a) * .45, .34 + Math.sin(a) * .42]); }
    govde.push([profil([[-2.22, .5], [-2.2, .86], [-1.85, .98], [-1.2, .96], [-.6, .9], [.7, .84], [1.5, .74], [2.05, .6], [2.25, .42], [2.2, .28], [1.9, .26], ...alt, [-1.95, .3], [-2.18, .34]], W, .18), '#ffffff']);
    diger.push([profil([[-1.55, .92], [-.9, 1.2], [-.3, 1.3], [.2, 1.27], [1.05, .82]], W - .42, .14), camRengi]);
    govde.push([profil([[-1.0, 1.18], [-.45, 1.31], [.15, 1.29], [.38, 1.2], [-.35, 1.24]], W - .55, .08), '#ffffff']);
    for (const x of [-.86, .86]) { govde.push([kutu(.34, .2, 1.1, x, .82, -1.45), '#ffffff']); diger.push([kutu(.1, .09, .24, x * 1.17, .98, .72), '#15171c']); diger.push([kutu(.06, .1, 1.5, x * 1.15, .3, 0), '#12141a']); }
    // ön ızgara: krom çerçeve ve çubuklar
    const krom = [];
    diger.push([kutu(.78, .2, .03, 0, .5, 2.235), '#07080a']);
    for (const y of [.43, .48, .53, .58]) krom.push([kutu(.74, .014, .02, 0, y, 2.256), '#dfe4ea']);
    for (const x of [-.4, .4]) krom.push([kutu(.025, .22, .025, x, .505, 2.254), '#dfe4ea']);
    diger.push([kutu(1.78, .065, .05, 0, .82, -2.215), '#ff1f2e']);
    for (const x of [-.68, .68]) { diger.push([kutu(.42, .13, .05, x, .8, -2.22), '#ff1f2e']); diger.push([kutu(.42, .07, .3, x, .62, 2.06), '#fff6d0']); krom.push([new T.CylinderGeometry(.09, .09, .14, 14).rotateX(Math.PI / 2).translate(x * .72, .38, -2.2), '#c9ced6']); }
    diger.push([kutu(1.7, .2, .12, 0, .37, -2.13), '#101216']);
    for (const x of [-.45, 0, .45]) diger.push([kutu(.05, .2, .2, x, .34, -2.14), '#2a2e36']);
    diger.push([kutu(.5, .13, .02, 0, .62, -2.235), '#eef1f5']);
    diger.push([kutu(1.7, .045, .26, 0, 1.08, -2.02), '#10141c']);
    for (const x of [-.6, .6]) diger.push([kutu(.06, .14, .1, x, 1.0, -2.0), '#10141c']);
    // tekerlekler ayrı: döner, öndekiler direksiyonla kırılır
    const lastik = [[new T.CylinderGeometry(.36, .36, .27, 24).rotateZ(Math.PI / 2), '#101115']], jant = [];
    for (const s of [-1, 1]) {
      jant.push([new T.TorusGeometry(.23, .022, 8, 24).rotateY(Math.PI / 2).translate(s * .14, 0, 0), '#d5dae1']);
      jant.push([new T.CylinderGeometry(.06, .06, .03, 12).rotateZ(Math.PI / 2).translate(s * .15, 0, 0), '#d5dae1']);
      for (let k = 0; k < 5; k++) jant.push([kutu(.025, .22, .045, 0, .11, 0).rotateX(k * Math.PI * .4).translate(s * .145, 0, 0), '#aeb4bd']);
    }
    const teker = { lastik: birlestir(lastik), jant: birlestir(jant), yerler: [[-.9, .36, -1.4], [.9, .36, -1.4], [-.9, .36, 1.45], [.9, .36, 1.45]] };
    return { govde: birlestir(govde), diger: birlestir(diger), krom: birlestir(krom), teker, uz: 4.5, gen: 1.98 };
  }
  const TUR = {
    sedan: () => otomobil({ uz: 4.5, gen: 1.8, bel: .95, tavan: 1.46, c0: -1.45, c1: -.9, c2: .45, c3: 1.15, r: .33, t0: -1.4, t1: 1.45 }),
    hatch: () => otomobil({ uz: 4.0, gen: 1.75, bel: .96, tavan: 1.52, c0: -1.95, c1: -1.65, c2: .3, c3: 1.0, r: .32, t0: -1.3, t1: 1.3 }),
    suv: () => otomobil({ uz: 4.6, gen: 1.92, bel: 1.12, tavan: 1.8, c0: -2.2, c1: -1.95, c2: .35, c3: 1.05, r: .39, t0: -1.45, t1: 1.5 }),
    taksi: () => otomobil({ uz: 4.45, gen: 1.8, bel: .95, tavan: 1.47, c0: -1.45, c1: -.9, c2: .45, c3: 1.15, r: .33, t0: -1.4, t1: 1.45, taksi: true }),
    spor,
    minibus: () => uzun({ uz: 5.6, gen: 2.05, tavan: 2.5, cam: .8, r: .36, teker: [-1.7, 1.9], serit: '#1c4f9c' }),
    otobus: () => uzun({ uz: 11.5, gen: 2.55, tavan: 3.1, cam: 1.1, r: .5, teker: [-3.6, 3.9], serit: '#c4161c' }),
    metrobus, kamyon,
  };
  const BOYA = { sedan: ['#e8eaee', '#15171c', '#8a9099', '#8e1014', '#1c3566', '#c7cbd1'], hatch: ['#e8eaee', '#b3181c', '#2a5a9c', '#444a52', '#eceff3'], suv: ['#15171c', '#e8eaee', '#3c4650', '#6b1216'],
    taksi: ['#ffc400'], minibus: ['#eef1f4', '#2a6fc0'], otobus: ['#d8232a', '#e7ebef', '#1f8a57', '#6a2c91'], metrobus: ['#e4e7eb', '#c8242c', '#2a7a5a'], kamyon: ['#c32b22', '#1f5fae', '#e8eaee'] };
  const GURULTU = `float h31(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
    float g3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+1.),f.x),f.y),f.z);}`;
  // malzemeye aracın kendi koordinatında aşınma ekler
  function asindir(mat, renkKodu, puruzKodu, ek) {
    mat.customProgramCacheKey = () => renkKodu;
    mat.onBeforeCompile = s => {
      s.vertexShader = 'varying vec3 vYerel;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvYerel=position;');
      s.fragmentShader = 'varying vec3 vYerel;\n' + GURULTU + '\n' + s.fragmentShader.replace('#include <color_fragment>', '#include <color_fragment>\n' + renkKodu)
        .replace('#include <metalnessmap_fragment>', '#include <metalnessmap_fragment>\n' + puruzKodu);
      if (ek) s.fragmentShader = s.fragmentShader.replace('#include <lights_physical_fragment>', '#include <lights_physical_fragment>\n' + ek);
    };
    return mat;
  }
  const onbellek = {};
  let digerMat, boyaMat = {};
  function yap(tur, env, renk) {
    const g = onbellek[tur] || (onbellek[tur] = TUR[tur]());
    digerMat || (digerMat = new T.MeshStandardMaterial({ vertexColors: true, roughness: .32, metalness: .35, envMap: env, envMapIntensity: .8 }));
    renk || (renk = BOYA[tur][Math.random() * BOYA[tur].length | 0]);
    const m = boyaMat[renk] || (boyaMat[renk] = new T.MeshStandardMaterial({ color: renk, roughness: .24, metalness: .55, envMap: env, envMapIntensity: 1 }));
    // oyuncunun arabasında vernikli metalik boya (üstte ayrı parlak kat)
    const boya = tur === 'spor' ? asindir(new T.MeshPhysicalMaterial({ color: renk, roughness: .36, metalness: .72, clearcoat: 1, clearcoatRoughness: .04, envMap: env, envMapIntensity: 1.25 }),
      `// alt kısımda sıçramış çamur, gövdede ince çizikler
       float camur=smoothstep(.34,.62,g3(vYerel*7.)*.6+g3(vYerel*23.)*.4-(vYerel.y-.45)*1.7-.12);
       float cizik=step(.8,g3(vec3(vYerel.x*3.,vYerel.y*160.,vYerel.z*4.)))*step(.62,g3(vYerel*3.+9.));
       diffuseColor.rgb=mix(diffuseColor.rgb+cizik*.12,vec3(.07,.048,.028)*(.7+g3(vYerel*40.)),camur);`,
      'roughnessFactor=mix(roughnessFactor+cizik*.3,.92,camur);metalnessFactor=mix(metalnessFactor,0.,camur);',
      'material.clearcoat*=1.-camur;') : m;
    const o = new T.Group();
    o.add(new T.Mesh(g.govde, boya), new T.Mesh(g.diger, digerMat));
    const golge = new T.Mesh(new T.PlaneGeometry(g.gen + .7, g.uz + .8).rotateX(-Math.PI / 2), yap.golge || (yap.golge = golgeMat()));
    golge.position.y = .03; golge.renderOrder = 2; o.add(golge);
    o.userData = { uz: g.uz, gen: g.gen, teker: [] };
    if (g.krom) {
      const krom = asindir(new T.MeshStandardMaterial({ vertexColors: true, roughness: .1, metalness: 1, envMap: env, envMapIntensity: 1.4 }),
        'float pas=smoothstep(.62,.74,g3(vYerel*19.)*.65+g3(vYerel*61.)*.35);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.2,.07,.02)*(.6+g3(vYerel*90.)),pas);',
        'roughnessFactor=mix(roughnessFactor,.85,pas);metalnessFactor=mix(metalnessFactor,.25,pas);');
      o.add(new T.Mesh(g.krom, krom));
      const bulanik = new T.MeshStandardMaterial({ color: '#8b929c', metalness: .9, roughness: .3, envMap: env, transparent: true, opacity: 0, depthWrite: false });
      for (const [x, y, z] of g.teker.yerler) {
        const yon = new T.Group(), don = new T.Group();
        don.add(new T.Mesh(g.teker.lastik, digerMat), new T.Mesh(g.teker.jant, krom));
        const disk = new T.Mesh(new T.CircleGeometry(.235, 24).rotateY(Math.sign(x) * Math.PI / 2), bulanik); disk.position.x = Math.sign(x) * .165;
        yon.add(don, disk); yon.position.set(x, y, z); o.add(yon);
        o.userData.teker.push({ yon, don, on: z > 0, mat: bulanik });
      }
    }
    return o;
  }
  function golgeMat() {
    const c = document.createElement('canvas'); c.width = c.height = 64;
    const x = c.getContext('2d'); x.filter = 'blur(7px)'; x.fillStyle = '#000'; x.fillRect(11, 9, 42, 46);
    return new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true, opacity: .62, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 });
  }
  return { yap, birlestir };
})();
