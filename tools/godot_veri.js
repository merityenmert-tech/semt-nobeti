// Web sürümünün harita/geometri kodundan Godot verisi üretir: node tools/godot_veri.js kadikoy
const pw=require(require('child_process').execSync('npm root -g').toString().trim()+'/playwright'),fs=require('fs'),path=require('path');
const kok=path.resolve(__dirname,'..'),out=kok+'/godot/veri/',kodlar=process.argv.slice(2);if(!kodlar.length)kodlar.push('kadikoy','adalar','uskudar','besiktas','sariyer','beykoz','eyupsultan','kartal','pendik','tuzla','silivri','buyukcekmece','sile');
(async()=>{const b=await pw.chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});for(const kod of kodlar){const p=await b.newPage();
await p.addInitScript(k=>{window.GODOT=true;window.requestAnimationFrame=()=>0;localStorage.setItem('ilce',k)},kod);await p.goto('file://'+kok+'/www/index.html',{timeout:0});await p.waitForTimeout(2000);
const r=await p.evaluate(()=>{const b64=u8=>{let s='';for(let i=0;i<u8.length;i+=32768)s+=String.fromCharCode.apply(null,u8.subarray(i,i+32768));return btoa(s)};
 const f=a=>b64(new Uint8Array(new Float32Array(a).buffer));const meshes={};
 const detay=[...parcalar.values()].flatMap(c=>c.P.a);parcalar.clear();
 const yakala=d=>({d});mkbuf=yakala;
 meshes.dunya=f(world().d);meshes.detay=f(detay);
 [['#f2b705',true],['#e9e9e6',false],['#a5231f',false],['#23395d',false],['#3b3f44',false]].forEach(([c,t],i)=>meshes['arac'+i]=f(arac(c,t)));
 meshes.vapur=f(vapur());meshes.iz=f(iz());meshes.ufuk=f(makeUfuk());
 const P=Parca();for(const a of ANIT)if(!a.local){const d=Math.hypot(a.x,a.z),k=Math.min(1,620/d),Q=Parca();YAPI[a.tip](Q,0,0);for(let i=0;i<Q.a.length;i+=10){P.a.push(Q.a[i]*k+a.x*k,Q.a[i+1]*k,Q.a[i+2]*k+a.z*k,...Q.a.slice(i+3,i+10))}}meshes.uzak=f(P.a);
 for(const k of Object.keys(GUNS))meshes['silah_'+k]=f((V=[],N=10,SM=1,LEG=0,weapon(k,[0,0,-.15],[0,0,1]),V));
 const yol=roads.filter(y=>y.t!='pedestrian').map(y=>y.p);
 const park=HAYAT.park.map(c=>[c.x,c.z,c.yaw,0]);
 /* binaların içi Godot'da kurulur: katılık ızgarasından çıkar, ayak izlerini ver */
 for(const b of blds){const xs=b.p.map(a=>a[0]),zs=b.p.map(a=>a[1]);for(let x=Math.min(...xs);x<=Math.max(...xs)+1;x+=.5)for(let z=Math.min(...zs);z<=Math.max(...zs)+.5;z+=.5)if(inPoly(x,z,b.p)){const k=gi(x,z);if(k>=0)solid[k]=water[k]}}
 const bina=blds.map(b=>[+b.h.toFixed(1),(b.n*31)%9,...b.p.flat().map(v=>+v.toFixed(2))]),otobus=HARITA.yol.filter(y=>y.t=='busway').map(y=>y.p);
 return{meshes,veri:{bina,otobus,ad:ILCE,hw:HW,hh:HH,gw:GW,gh:GH,w:HARITA.w,h:HARITA.h,yol,park,hat:HAYAT.hat.map(h=>[h.x,h.z,h.fx,h.fz,h.l])},
  solid:b64(solid),su:b64(water),zemin:tex2d.toDataURL('image/jpeg',.92),tabela:tabelaDokusu().toDataURL('image/png')}});
/* köşe başına 13 bayt: konum i16x3 (ölçek 2 veya 5 cm), normal i8x3, renk+malzeme u8x4; gzip */
const zlib=require('zlib'),ortak=/^(arac|silah|vapur|iz)/,d=out+kod+'/';fs.mkdirSync(d,{recursive:true});
for(const[k,v]of Object.entries(r.meshes)){const s=Buffer.from(v,'base64'),n=s.length/40,o=Buffer.alloc(n*13),olcek=/^(ufuk|uzak)/.test(k)?20:50;
 for(let i=0;i<n;i++){const g=j=>s.readFloatLE(i*40+j*4),q=i*13,c=(x,a,b)=>Math.max(a,Math.min(b,Math.round(x)));for(let j=0;j<3;j++){o.writeInt16LE(c(g(j)*olcek,-32768,32767),q+j*2);o.writeInt8(c(g(3+j)*127,-127,127),q+6+j);o.writeUInt8(c(g(6+j)*255,0,255),q+9+j)}o.writeUInt8(Math.round(g(9)),q+12)}
 fs.writeFileSync((ortak.test(k)?out:d)+k+'.bin',zlib.gzipSync(o,{level:9}))}
fs.writeFileSync(d+'harita.json',JSON.stringify(r.veri));fs.writeFileSync(d+'solid.bin',zlib.gzipSync(Buffer.from(r.solid,'base64')));fs.writeFileSync(d+'su.bin',zlib.gzipSync(Buffer.from(r.su,'base64')));
fs.writeFileSync(d+'zemin.dat',Buffer.from(r.zemin.split(',')[1],'base64'));fs.writeFileSync(out+'../tex/tabela.png',Buffer.from(r.tabela.split(',')[1],'base64'));
const oku=(f,v)=>JSON.parse(fs.readFileSync(f,'utf8').replace('const '+v+'=','').replace(/;\s*$/,''));
for(const[f,v,pre]of[['www/doku.js','DOKU',''],['www/ses.js','SESLER','ses_']])for(const[k,u]of Object.entries(oku(kok+'/'+f,v)))fs.writeFileSync(out+'../tex/'+pre+k+(v=='DOKU'?'.jpg':'.mp3'),Buffer.from(u.split(',')[1],'base64'));
console.log(kod,'tamam');await p.close()}await b.close()})();
