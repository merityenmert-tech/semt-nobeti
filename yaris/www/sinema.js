// Sinema görüntüsü: ıslak zemin yansıması, yağmur, sisli gece ışıkları,
// 180° obtüratör bulanıklığı, 85 mm alan derinliği, ışıma ve renk düzeltme.
'use strict';
const Sinema = (() => {
  const T = THREE, D = Dunya;
  let R, sahne, kamera, araba, sinema = true, islak = false, gece = false, yansimaAcik = true;
  const U = { yansima: { value: null }, yansimaMat: { value: new T.Matrix4() }, islak: { value: 0 }, zaman: { value: 0 } };
  const GURULTU = `
    float h21(vec2 p){p=fract(p*vec2(123.34,345.45));p+=dot(p,p+34.345);return fract(p.x*p.y);}
    float gur(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+1.),f.x),f.y);}`;

  // ---- ıslak asfalt ----
  function islakYol(mat) {
    mat.bumpMap = mat.map; mat.bumpScale = 1.2;
    mat.onBeforeCompile = s => {
      Object.assign(s.uniforms, U);
      s.vertexShader = 'uniform mat4 yansimaMat;varying vec3 vDunya;varying vec4 vYans;\n' + s.vertexShader.replace('#include <project_vertex>',
        '#include <project_vertex>\nvDunya=(modelMatrix*vec4(transformed,1.)).xyz;vYans=yansimaMat*vec4(vDunya,1.);');
      s.fragmentShader = 'uniform sampler2D yansima;uniform float islak,zaman;varying vec3 vDunya;varying vec4 vYans;\n' + GURULTU + '\n' + s.fragmentShader
        .replace('#include <roughnessmap_fragment>', `#include <roughnessmap_fragment>
          // düzensiz su birikintileri
          float su=islak*smoothstep(.52,.6,gur(vDunya.xz*.11)*.65+gur(vDunya.xz*.47)*.35);
          diffuseColor.rgb*=1.-islak*.3-su*.3;
          roughnessFactor=mix(mix(roughnessFactor,.36,islak),.06,su);`)
        .replace('#include <opaque_fragment>', `#include <opaque_fragment>
          if(islak>0.){
            vec3 bak=normalize(cameraPosition-vDunya);
            float fr=.06+.94*pow(1.-clamp(bak.y,0.,1.),4.);
            vec2 kir=vec2(gur(vDunya.xz*7.+zaman*3.)-.5,gur(vDunya.zx*7.-zaman*3.)-.5);
            vec2 uv=vYans.xy/vYans.w+kir*mix(.035,.006,su);
            vec3 y=texture2D(yansima,uv,mix(3.5,0.,su)).rgb;
            gl_FragColor.rgb=mix(gl_FragColor.rgb,y,clamp(fr*mix(.45,1.,su)+su*.12,0.,.74));
          }`);
    };
  }

  // ---- düzlem yansıması ----
  let yRT, yKam;
  const duzlem = new T.Plane(), nrm = new T.Vector3(), nok = new T.Vector3(), v1 = new T.Vector3(), v2 = new T.Vector3(), q4 = new T.Vector4(), c4 = new T.Vector4(), ileri = new T.Vector3();
  const aynala = (p, cikti) => cikti.copy(p).addScaledVector(nrm, -2 * (v2.copy(p).sub(nok).dot(nrm)));
  function yansimaCiz(s, gizle) {
    const a = D.yer(s - 2), ax = a.x, ay = a.y, az = a.z, b = D.yer(s + 14);
    nok.set(ax, ay + .03, az);
    v1.set(b.x - ax, b.y - ay, b.z - az).normalize(); nrm.set(0, 1, 0).addScaledVector(v1, -v1.y).normalize();
    kamera.updateMatrixWorld();
    kamera.getWorldDirection(ileri);
    const hedef = v1.copy(kamera.position).addScaledVector(ileri, 20);
    aynala(kamera.position, yKam.position);
    const h2 = aynala(hedef, new T.Vector3());
    yKam.up.set(0, 1, 0).applyQuaternion(kamera.quaternion).reflect(nrm);
    yKam.lookAt(h2); yKam.updateMatrixWorld();
    yKam.projectionMatrix.copy(kamera.projectionMatrix);
    U.yansimaMat.value.set(.5, 0, 0, .5, 0, .5, 0, .5, 0, 0, .5, .5, 0, 0, 0, 1).multiply(yKam.projectionMatrix).multiply(yKam.matrixWorldInverse);
    // eğik kesme: düzlemin altında kalanlar yansımaya girmez
    duzlem.setFromNormalAndCoplanarPoint(nrm, v1.copy(nok).addScaledVector(nrm, .15)).applyMatrix4(yKam.matrixWorldInverse);
    c4.set(duzlem.normal.x, duzlem.normal.y, duzlem.normal.z, duzlem.constant);
    const p = yKam.projectionMatrix.elements;
    q4.set((Math.sign(c4.x) + p[8]) / p[0], (Math.sign(c4.y) + p[9]) / p[5], -1, (1 + p[10]) / p[14]);
    c4.multiplyScalar(2 / c4.dot(q4));
    p[2] = c4.x; p[6] = c4.y; p[10] = c4.z + 1; p[14] = c4.w;
    for (const o of gizle) o.visible = false;
    R.setRenderTarget(yRT); R.clear(); R.render(sahne, yKam);
    for (const o of gizle) o.visible = true;
  }

  // ---- yağmur ----
  let yagmur;
  function yagmurKur() {
    const n = 1400, p = new Float32Array(n * 6), u = new Float32Array(n * 2);
    for (let i = 0; i < n; i++) {
      const x = Math.random(), y = Math.random(), z = Math.random();
      for (let k = 0; k < 2; k++) { p.set([x, y, z], i * 6 + k * 3); u[i * 2 + k] = k; }
    }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(p, 3)); g.setAttribute('uc', new T.BufferAttribute(u, 1));
    yagmur = new T.LineSegments(g, new T.ShaderMaterial({
      transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { zaman: U.zaman, hiz: { value: new T.Vector3() }, renk: { value: new T.Color(gece ? '#5d6f96' : '#8a93a0') } },
      vertexShader: `attribute float uc;uniform float zaman;uniform vec3 hiz;varying float a;
        void main(){vec3 kutu=vec3(36.,16.,36.),dus=vec3(1.2,-17.,0.);
          vec3 p=mod(position*kutu+dus*zaman-cameraPosition+kutu*.5,kutu)-kutu*.5+cameraPosition;
          p+=(dus-hiz)*uc*.022;a=(1.-uc*.8)*smoothstep(18.,4.,distance(p,cameraPosition));
          gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`,
      fragmentShader: 'uniform vec3 renk;varying float a;void main(){gl_FragColor=vec4(renk,a*.55);}',
    }));
    yagmur.frustumCulled = false; yagmur.renderOrder = 6; sahne.add(yagmur);
  }

  // ---- ışık hüzmeleri ve haleler ----
  let haleDokusu;
  function hale(renk, boy, guc) {
    if (!haleDokusu) {
      const c = document.createElement('canvas'); c.width = c.height = 64;
      const x = c.getContext('2d'), g = x.createRadialGradient(32, 32, 0, 32, 32, 32);
      g.addColorStop(0, '#ffffffff'); g.addColorStop(.12, '#ffffffaa'); g.addColorStop(.4, '#ffffff22'); g.addColorStop(1, '#ffffff00');
      x.fillStyle = g; x.fillRect(0, 0, 64, 64); haleDokusu = new T.CanvasTexture(c);
    }
    const s = new T.Sprite(new T.SpriteMaterial({ map: haleDokusu, color: new T.Color(renk).multiplyScalar(guc), transparent: true, blending: T.AdditiveBlending, depthWrite: false, fog: false }));
    s.scale.setScalar(boy); return s;
  }
  // sisin içinde görünen koni: kenarlara ve uca doğru söner
  function huzme(r0, r1, boy, renk, guc) {
    const g = new T.CylinderGeometry(r0, r1, boy, 20, 6, true).translate(0, -boy / 2, 0);
    return new T.Mesh(g, new T.ShaderMaterial({
      transparent: true, depthWrite: false, side: T.DoubleSide, blending: T.AdditiveBlending,
      uniforms: { renk: { value: new T.Color(renk) }, boy: { value: boy }, guc: { value: guc } },
      vertexShader: 'varying float u;varying vec3 n,b;void main(){u=-position.y;vec4 m=modelViewMatrix*vec4(position,1.);b=-m.xyz;n=normalMatrix*normal;gl_Position=projectionMatrix*m;}',
      fragmentShader: `uniform vec3 renk;uniform float boy,guc;varying float u;varying vec3 n,b;
        void main(){float k=pow(abs(dot(normalize(n),normalize(b))),2.);float s=pow(max(0.,1.-u/boy),1.6)*smoothstep(0.,.6,u);
        float y=smoothstep(.5,5.,length(b));gl_FragColor=vec4(renk,k*s*y*guc);}`,
    }));
  }
  const lambalar = [];
  function lambaKur() {
    for (let i = 0; i < 18; i++) {
      const g = new T.Group(), k = huzme(.25, 3.6, 9.8, '#ffc27a', .2), h = hale('#ffd8a0', 2.6, 3.2);
      g.add(k, h); sahne.add(g); lambalar.push(g);
    }
  }
  function lambaYerlestir(s) {
    const ilk = Math.ceil((s - 40) / 40);
    lambalar.forEach((g, n) => {
      const sira = ilk + (n >> 1), yan = n & 1 ? -30.4 : 7.7, ls = sira * 40;
      g.visible = ls > 0 && ls < D.uzunluk;
      if (g.visible) { const q = D.yer(ls, yan); g.position.set(q.x, q.y + 9.6, q.z); }
    });
  }
  // aracın farlarına ve stoplarına ışık halesi, öndeyse yola bakan hüzme
  function aracIsiklari(m, oyuncu) {
    const L = m.userData.uz / 2, W = m.userData.gen * .34;
    for (const x of [-W, W]) {
      const on = hale('#dfe8ff', oyuncu ? .45 : .8, 1.6), arka = hale('#ff2418', oyuncu ? .4 : .8, oyuncu ? 1 : 1.8);
      on.position.set(x, .72, L + .1); arka.position.set(x, .82, -L - .1); m.add(on, arka);
      (m.userData.haleler || (m.userData.haleler = [])).push(on, arka);
      if (oyuncu) { const k = huzme(.1, 1.5, 14, '#cfdcff', .16); k.position.set(x, .68, L); k.rotation.x = -Math.PI / 2 + .045; m.add(k); (m.userData.huzme || (m.userData.huzme = [])).push(k); }
    }
  }

  // ---- son işlem ----
  const tamEkran = new T.PlaneGeometry(2, 2), dKam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1), dSahne = new T.Scene();
  const dortgen = new T.Mesh(tamEkran); dortgen.frustumCulled = false; dSahne.add(dortgen);
  const VS = 'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}';
  const gecis = (uniforms, fs) => new T.ShaderMaterial({ uniforms, vertexShader: VS, fragmentShader: 'varying vec2 vUv;\n' + fs, depthTest: false, depthWrite: false, toneMapped: false });
  function pas(mat, hedef) { dortgen.material = mat; R.setRenderTarget(hedef); R.render(dSahne, dKam); }
  let sahneRT, isik1, isik2, dofRT, mEsik, mBulanik, mDof, mSon;
  const oncekiVP = new T.Matrix4(), simdiVP = new T.Matrix4(); let oncekiVar = false;
  function rtKur(w, h, ek) { return new T.WebGLRenderTarget(w, h, Object.assign({ type: T.HalfFloatType, depthBuffer: false }, ek)); }
  function boyut() {
    if (!R) return;
    const b = R.getDrawingBufferSize(new T.Vector2()), w = Math.max(2, b.x), h = Math.max(2, b.y);
    for (const t of [sahneRT, isik1, isik2, dofRT, yRT]) t && t.dispose();
    yRT = rtKur(w * .4 | 0, h * .4 | 0, { depthBuffer: true, generateMipmaps: true, minFilter: T.LinearMipmapLinearFilter });
    U.yansima.value = yRT.texture;
    sahneRT = rtKur(w, h, { depthBuffer: true, samples: 4, depthTexture: new T.DepthTexture(w, h, T.UnsignedIntType) });
    isik1 = rtKur(w >> 2, h >> 2); isik2 = rtKur(w >> 2, h >> 2); dofRT = rtKur(w >> 1, h >> 1);
    oncekiVar = false;
  }
  function malzemeler() {
    mEsik = gecis({ d: { value: null }, esik: { value: 1 } }, 'uniform sampler2D d;uniform float esik;void main(){vec3 c=texture2D(d,vUv).rgb;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(min(c*max(0.,l-esik)/(l+1e-4),vec3(6.)),1.);}');
    mBulanik = gecis({ d: { value: null }, yon: { value: new T.Vector2() } }, `uniform sampler2D d;uniform vec2 yon;void main(){vec3 c=texture2D(d,vUv).rgb*.227;
      c+=(texture2D(d,vUv+yon*1.385).rgb+texture2D(d,vUv-yon*1.385).rgb)*.316;c+=(texture2D(d,vUv+yon*3.23).rgb+texture2D(d,vUv-yon*3.23).rgb)*.07;gl_FragColor=vec4(c,1.);}`);
    // alan derinliği: bulanıklık çapı uzaklıktan; parlak noktalar yuvarlak bokeh olur
    mDof = gecis({ d: { value: null }, z: { value: null }, yakin: { value: .5 }, uzak: { value: 6000 }, netlik: { value: 15 }, oran: { value: 2 } }, `
      uniform sampler2D d,z;uniform float yakin,uzak,netlik,oran;
      float uzaklik(vec2 u){float n=texture2D(z,u).x*2.-1.;return 2.*yakin*uzak/(uzak+yakin-n*(uzak-yakin));}
      float cap(float m){return clamp(abs(1./netlik-1./m)*netlik*1.25,0.,1.)*.022;}
      void main(){float m=uzaklik(vUv),r=cap(m);vec3 top=texture2D(d,vUv).rgb;float ag=1.;
        for(int i=1;i<48;i++){float a=float(i)*2.39996,u=sqrt(float(i)/48.)*.022;vec2 p=vUv+vec2(cos(a)/oran,sin(a))*u;
          float mm=uzaklik(p),rr=cap(mm);if(mm>m)rr=min(rr,r);float w=smoothstep(u-.003,u+.001,rr);
          vec3 c=texture2D(d,p).rgb;w*=1.+dot(c,c)*.8;top+=c*w;ag+=w;}
        gl_FragColor=vec4(top/ag,clamp(r/.005,0.,1.));}`);
    mSon = gecis({
      d: { value: null }, z: { value: null }, isik: { value: null }, dof: { value: null }, dofVar: { value: 0 }, ters: { value: new T.Matrix4() }, onceki: { value: new T.Matrix4() },
      arabaTers: { value: new T.Matrix4() }, yari: { value: new T.Vector3(1.2, 1, 2.45) }, komsu: { value: [0, 1, 2, 3, 4].map(() => new T.Vector4(1e9, 0, 1e9, 1)) }, obturator: { value: 0 }, zaman: U.zaman, poz: { value: 1.05 },
    }, `
      uniform sampler2D d,z,isik,dof;uniform mat4 ters,onceki,arabaTers;uniform vec3 yari;uniform vec4 komsu[5];uniform float obturator,zaman,poz,dofVar;
      vec3 dunya(vec2 u){vec4 p=ters*vec4(u*2.-1.,texture2D(z,u).x*2.-1.,1.);return p.xyz/p.w;}
      // arabanın kendisi (tekerlekler dahil) net kalır
      float arabada(vec3 w){vec3 p=(arabaTers*vec4(w,1.)).xyz;return step(abs(p.x),yari.x)*step(.06,p.y)*step(p.y,1.6)*step(abs(p.z),yari.z);}
      vec3 aces(vec3 x){x*=poz/.6;x=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777)*x;
        x=(x*(x+.0245786)-.000090537)/(x*(.983729*x+.4329510)+.238081);
        return clamp(mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*x,0.,1.);}
      float rast(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
      void main(){
        vec3 c=texture2D(d,vUv).rgb,w=dunya(vUv);
        if(obturator>0.&&arabada(w)<.5){
          vec4 e=onceki*vec4(w,1.);vec2 v=(vUv-(e.xy/e.w*.5+.5))*obturator;
          float l=length(v);if(l>.06)v*=.06/l;
          for(int i=0;i<5;i++){vec3 f=w-komsu[i].xyz;if(dot(f.xz,f.xz)<komsu[i].w&&abs(f.y)<2.2){v*=.2;l*=.2;break;}}
          if(l>.0012){float ag=1.,r=rast(vUv+fract(zaman));
            for(int i=0;i<9;i++){vec2 p=vUv+v*((float(i)+r)/9.-.5);float k=1.-arabada(dunya(p));c+=texture2D(d,p).rgb*k;ag+=k;}
            c/=ag;}
        }
        if(dofVar>.5){vec4 b=texture2D(dof,vUv);c=mix(c,b.rgb,b.a);}
        c+=texture2D(isik,vUv).rgb*.55;
        c=pow(aces(c),vec3(1./2.2));
        // yumuşak S eğrisi
        c=mix(c,c*c*(3.-2.*c),.42);
        // gölgeler mavi-yeşil, parlaklar sıcak
        float l=dot(c,vec3(.299,.587,.114));
        c+=vec3(-.028,.012,.04)*(1.-smoothstep(0.,.55,l))+vec3(.045,.012,-.035)*smoothstep(.45,1.,l);
        c*=1.-.34*smoothstep(.35,.95,length((vUv-.5)*vec2(1.15,1.)));
        c+=(rast(vUv*913.+fract(zaman*7.))-.5)*.035;
        gl_FragColor=vec4(c,1.);}`);
  }

  function kur(o) {
    R = o.renderer; sahne = o.sahne; kamera = o.kamera; islak = o.islak; gece = o.gece; sinema = o.sinema; araba = o.araba;
    yKam = new T.PerspectiveCamera(); U.islak.value = islak ? 1 : 0;
    malzemeler(); boyut();
    if (islak) yagmurKur();
    if (gece) {
      lambaKur(); aracIsiklari(araba, true);
      // oyuncunun arabası karanlıkta kaybolmasın diye arkadan yumuşak dolgu ışığı
      const d = new T.PointLight('#d5d9e4', 8, 11, 1.6); d.position.set(1.5, 3.2, -3.6); araba.add(d);
    }
  }

  // bir kare: yansıma → sahne → ışıma → alan derinliği → renk
  const hizV = new T.Vector3(), sonKonum = new T.Vector3();
  function ciz(dt, o) {
    U.zaman.value += dt;
    if (gece) lambaYerlestir(o.s);
    if (yagmur) { hizV.copy(kamera.position).sub(sonKonum).divideScalar(Math.max(dt, .001)); if (hizV.length() > 120) hizV.set(0, 0, 0); sonKonum.copy(kamera.position); yagmur.material.uniforms.hiz.value.copy(hizV); }
    if (islak) {
      U.islak.value = 1;
      if (yansimaAcik) yansimaCiz(o.s, o.gizle.concat(yagmur ? [yagmur] : []));
      else U.islak.value = 0;
    }
    kamera.updateMatrixWorld();
    if (!sinema) { R.setRenderTarget(null); R.render(sahne, kamera); return; }
    R.setRenderTarget(sahneRT); R.render(sahne, kamera);
    simdiVP.multiplyMatrices(kamera.projectionMatrix, kamera.matrixWorldInverse);
    mEsik.uniforms.d.value = sahneRT.texture; mEsik.uniforms.esik.value = gece ? .85 : 1.5; pas(mEsik, isik1);
    for (const k of [1, 2.2]) {
      mBulanik.uniforms.d.value = isik1.texture; mBulanik.uniforms.yon.value.set(k / isik1.width, 0); pas(mBulanik, isik2);
      mBulanik.uniforms.d.value = isik2.texture; mBulanik.uniforms.yon.value.set(0, k / isik1.height); pas(mBulanik, isik1);
    }
    const u = mSon.uniforms;
    u.dofVar.value = o.netlik ? 1 : 0;
    if (o.netlik) {
      const m = mDof.uniforms; m.d.value = sahneRT.texture; m.z.value = sahneRT.depthTexture; m.netlik.value = o.netlik; m.oran.value = kamera.aspect; m.yakin.value = kamera.near; m.uzak.value = kamera.far;
      pas(mDof, dofRT);
    }
    araba.updateMatrixWorld();
    u.d.value = sahneRT.texture; u.z.value = sahneRT.depthTexture; u.isik.value = isik1.texture; u.dof.value = dofRT.texture;
    u.ters.value.copy(simdiVP).invert(); u.onceki.value.copy(oncekiVar ? oncekiVP : simdiVP); u.arabaTers.value.copy(araba.matrixWorld).invert();
    u.komsu.value.forEach((k, i) => { const c = o.komsu[i]; if (c) k.set(c.m.position.x, c.m.position.y + 1, c.m.position.z, Math.pow(Math.max(2, c.uz * .55), 2)); else k.set(1e9, 0, 1e9, 1); });
    // 180° obtüratör (24 karelik filmde 1/48 sn poz); sinema kamerasında yalnız akış
    u.obturator.value = o.hareket ? Math.min(1.4, (1 / 48) / Math.max(dt, .008)) : 0;
    pas(mSon, null);
    oncekiVP.copy(simdiVP); oncekiVar = true;
  }
  return {
    kur, ciz, boyut, islakYol, aracIsiklari, hale,
    sifirla: () => { oncekiVar = false; },
    hafiflet: () => { if (yansimaAcik) { yansimaAcik = false; return true; } if (sinema) { sinema = false; return true; } return false; },
  };
})();
