'use strict';
/* İstanbul: kodla modellenen simge yapılar, cephe ayrıntıları, tabelalar, araçlar, vapur, martılar. Hepsi özgün çizimdir. */
const ANIT=(()=>{const L=[['Galata Kulesi',41.02564,28.97416,12,'galata'],['Ayasofya',41.00858,28.98017,52,'ayasofya'],['Sultanahmet Camii',41.00540,28.97682,52,'sultanahmet'],['Süleymaniye Camii',41.01615,28.96396,50,'suleymaniye'],['Kız Kulesi',41.02110,29.00411,18,'kizkulesi'],['15 Temmuz Şehitler Köprüsü',41.0456,29.0340,0,'kopru'],['Çamlıca Kulesi',41.0303,29.0700,14,'camlica']];
 const lat=HARITA.lat||40.99,lon=HARITA.lon||29.025;
 return L.map(([ad,a,o,r,tip])=>{const x=(o-lon)*111320*Math.cos(lat*Math.PI/180),z=-(a-lat)*110540;return{ad,x,z,r,tip,local:r>0&&Math.abs(x)<HARITA.w/2&&Math.abs(z)<HARITA.h/2}})})();

/* ---------- basit, az köşeli parçalar ---------- */
function Parca(){const a=[],P={a};
 const tri=P.tri=(p,q,r,n,c,m=5)=>{for(const v of[p,q,r])a.push(v[0],v[1],v[2],n[0],n[1],n[2],c[0],c[1],c[2],m)};
 const quad=P.quad=(p,q,r,s,n,c,m=5)=>{tri(p,q,r,n,c,m);tri(p,r,s,n,c,m)};
 /* yerel eksenli kutu: merkez, sağ yön, yarım ölçüler */
 P.box=(x,y,z,w,h,d,hex,yaw=0,m=5)=>{const c=col(hex),ux=Math.cos(yaw),uz=-Math.sin(yaw),fx=Math.sin(yaw),fz=Math.cos(yaw),v=(i,j,k)=>[x+ux*w*i+fx*d*k,y+h*j,z+uz*w*i+fz*d*k];
  quad(v(-1,-1,1),v(1,-1,1),v(1,1,1),v(-1,1,1),[fx,0,fz],c,m);quad(v(1,-1,-1),v(-1,-1,-1),v(-1,1,-1),v(1,1,-1),[-fx,0,-fz],c,m);
  quad(v(1,-1,1),v(1,-1,-1),v(1,1,-1),v(1,1,1),[ux,0,uz],c,m);quad(v(-1,-1,-1),v(-1,-1,1),v(-1,1,1),v(-1,1,-1),[-ux,0,-uz],c,m);
  quad(v(-1,1,1),v(1,1,1),v(1,1,-1),v(-1,1,-1),[0,1,0],c,m);quad(v(-1,-1,-1),v(1,-1,-1),v(1,-1,1),v(-1,-1,1),[0,-1,0],c,m)};
 /* dönel gövde: [yarıçap,yükseklik] profili */
 P.lathe=(x,z,pro,hex,n=20,m=5)=>{const c=col(hex);for(let j=0;j<pro.length-1;j++){const[r0,y0]=pro[j],[r1,y1]=pro[j+1],l=Math.hypot(r1-r0,y1-y0)||1,ny=(r0-r1)/l,nr=(y1-y0)/l;
  for(let i=0;i<n;i++){const t=i/n*6.2832,u=(i+1)/n*6.2832,g=(t+u)/2,N_=[Math.cos(g)*nr,ny,Math.sin(g)*nr],p=(r,a_,y)=>[x+Math.cos(a_)*r,y,z+Math.sin(a_)*r];quad(p(r0,t,y0),p(r0,u,y0),p(r1,u,y1),p(r1,t,y1),N_,c,m)}}};
 P.dome=(x,y,z,r,hex,h=.85,n=20)=>{const pro=[];for(let i=0;i<=8;i++){const t=i/8*1.5708;pro.push([r*Math.cos(t),y+r*h*Math.sin(t)])}P.lathe(x,z,pro,hex,n);P.lathe(x,z,[[.35,y+r*h],[.12,y+r*h+r*.18],[.3,y+r*h+r*.24],[0,y+r*h+r*.32]],'#c9a23c',8)};
 return P}

function minare(P,x,z,h,r){const T='#d9d4c6';P.lathe(x,z,[[r*1.5,0],[r*1.4,h*.12],[r,h*.16],[r*.85,h*.55],[r*1.9,h*.57],[r*1.9,h*.595],[r*.8,h*.6],[r*.72,h*.8],[r*1.7,h*.815],[r*1.7,h*.84],[r*.65,h*.845],[r*.6,h*.88]],T,12);
 P.lathe(x,z,[[r*.8,h*.88],[0,h]],'#5d6870',12)}
function cami(P,x,z,o){const{w,d,h,R,taban,kubbe,minareler,mh}=o;P.box(x,h/2,z,w,h/2,d,taban);
 for(let i=-3;i<=3;i++){for(const s of[-1,1]){P.box(x+i*w/3.6,h*.5,z+s*d,w*.07,h*.2,.15,'#2b3640');P.dome(x+i*w/3.6,h*.7,z+s*d,w*.07,taban,.7,8)}}
 P.box(x,h+R*.3,z,R*1.15,R*.3,R*1.15,taban);P.lathe(x,z,[[R*1.04,h+R*.6],[R*1.04,h+R*.95],[R,h+R]],taban,24);
 for(let i=0;i<20;i++){const a=i/20*6.2832;P.box(x+Math.cos(a)*R*1.05,h+R*.78,z+Math.sin(a)*R*1.05,.5,R*.13,.2,'#2b3640',1.5708-a)}
 P.dome(x,h+R,z,R,kubbe,.8,28);
 for(const[dx,dz]of[[1,0],[-1,0],[0,1],[0,-1]]){P.dome(x+dx*R*1.15,h+R*.15,z+dz*R*1.15,R*.62,kubbe,.75,18)}
 for(const[dx,dz]of[[1,1],[-1,1],[1,-1],[-1,-1]]){P.dome(x+dx*w*.72,h,z+dz*d*.72,w*.17,kubbe,.8,14)}
 for(const[dx,dz]of minareler)minare(P,x+dx*w,z+dz*d,mh,1.5)}
const YAPI={
 galata(P,x,z){const T='#b8a78c',D='#8f7f66';P.lathe(x,z,[[8.6,0],[8.4,4],[8.2,44],[9.4,45],[9.4,46.4]],T,28);
  for(const[y,n,h]of[[7,8,1.1],[17,10,1.3],[26,10,1.3],[35,12,1.5],[41,16,1.4]])for(let i=0;i<n;i++){const a=i/n*6.2832+y;P.box(x+Math.cos(a)*8.3,y,z+Math.sin(a)*8.3,.65,h,.25,'#2a2521',1.5708-a);P.box(x+Math.cos(a)*8.4,y+h+.3,z+Math.sin(a)*8.4,.95,.25,.25,D,1.5708-a)}
  for(let i=0;i<32;i++){const a=i/32*6.2832;P.box(x+Math.cos(a)*9.3,47,z+Math.sin(a)*9.3,.08,.65,.08,'#33302c')}
  P.lathe(x,z,[[9.4,47.6],[9.4,47.8]],'#33302c',28);P.lathe(x,z,[[7,46.4],[7,51.5],[7.6,52]],T,28);for(let i=0;i<14;i++){const a=i/14*6.2832;P.box(x+Math.cos(a)*7,49,z+Math.sin(a)*7,.8,1.6,.2,'#2a2521',1.5708-a)}
  P.lathe(x,z,[[8,52],[4,58],[.5,62],[0,62.6]],'#4f5a63',28);P.lathe(x,z,[[.2,62],[.1,66.5],[0,67]],'#c9a23c',6)},
 ayasofya(P,x,z){cami(P,x,z,{w:30,d:34,h:22,R:15.5,taban:'#c08068',kubbe:'#8d9298',mh:58,minareler:[[1.2,1.15],[-1.2,1.15],[1.2,-1.15],[-1.2,-1.15]]});for(const s of[-1,1])P.box(x+s*31,13,z,3,13,9,'#b0705c')},
 sultanahmet(P,x,z){cami(P,x,z,{w:30,d:30,h:19,R:12,taban:'#cfc9bb',kubbe:'#7f8a93',mh:62,minareler:[[1.2,1.2],[-1.2,1.2],[1.2,-1.2],[-1.2,-1.2],[1.2,2],[-1.2,2]]})},
 suleymaniye(P,x,z){cami(P,x,z,{w:30,d:32,h:21,R:13.5,taban:'#c9c0ac',kubbe:'#7c858d',mh:68,minareler:[[1.2,1.2],[-1.2,1.2],[1.2,-1.2],[-1.2,-1.2]]})},
 kizkulesi(P,x,z){P.lathe(x,z,[[17,-.5],[16,1.2],[14,1.4],[0,1.45]],'#8b8578',18);P.box(x+4,4,z,8,2.8,5,'#e8e2d4');P.box(x+4,7.1,z,8.4,.35,5.4,'#8a4636');for(let i=-3;i<=3;i++)for(const s of[-1,1])P.box(x+4+i*2.1,3.8,z+s*5,.5,1,.1,'#2b3640');
  P.box(x-6,7,z,3.6,5.8,3.6,'#eee8da');P.lathe(x-6,z,[[4.4,12.8],[4.4,13.4],[3,13.4],[3,18],[3.4,18.3]],'#eee8da',8);for(let i=0;i<8;i++){const a=i/8*6.2832+.39;P.box(x-6+Math.cos(a)*2.9,15.7,z+Math.sin(a)*2.9,.55,1.2,.15,'#2b3640',1.5708-a)}
  P.dome(x-6,18.3,z,3.2,'#9c3b2e',1.25,8);P.box(x-6,26,z,.08,3,.08,'#444444');P.box(x-4.9,28,z,1.1,.7,.04,'#e30a17')},
 kopru(P,x,z){const K='#b9bec4',yaw=-.42,fx=Math.sin(yaw+1.5708),fz=Math.cos(yaw+1.5708),at=s=>[x+fx*s,z+fz*s];
  for(const s of[-537,537]){const[a,b]=at(s);for(const o of[-14,14])P.box(a-fz*o,82,b+fx*o,3.5,82,3.5,K);for(const y of[64,115,160])P.box(a,y,b,3,3,15,K,yaw+1.5708)}
  {const[a,b]=at(0);P.box(a,64,b,17,1.5,780,'#4b4f55',yaw+1.5708)}
  for(let s=-750;s<750;s+=25){const h=Math.abs(s)<537?72+93*(s/537)**2:165-(Math.abs(s)-537)*.48;for(const o of[-15,15]){const[a,b]=at(s);P.box(a-fz*o,h,b+fx*o,.9,.9,13,K,yaw+1.5708);if(h>68)P.box(a-fz*o,(h+64)/2,b+fx*o,.25,(h-64)/2,.25,K)}}},
 camlica(P,x,z){const T='#d6d9dc';P.lathe(x,z,[[14,0],[9,40],[6,150],[5,200],[14,215],[17,235],[9,252],[4.5,260],[4,285],[9,292],[8,305],[2,312],[1.2,369],[0,369]],T,16);for(const y of[220,228,236,296])P.lathe(x,z,[[17.2,y],[17.2,y+2]],'#33506a',16)}};

/* ---------- şehir ayrıntıları ---------- */
const TABELA=['BAKKAL','ECZANE','BERBER','LOKANTA','FIRIN','KIRAATHANE','KASAP','MANAV','PASTANE','KIRTASİYE','TERZİ','BÜFE','ÇİÇEKÇİ','KUAFÖR','DÖNERCİ','SİMİTÇİ'];
function tabelaDokusu(){const c=document.createElement('canvas');c.width=1024;c.height=512;const t=c.getContext('2d'),bg=['#b3261e','#14505c','#1d3f73','#2f5d34','#6b2f63','#8a5a10','#222831','#a5432a'];
 TABELA.forEach((s,i)=>{const x=(i%2)*512,y=(i>>1)*64;t.fillStyle=bg[i%bg.length];t.fillRect(x,y,512,64);t.strokeStyle='#f4e9c8';t.lineWidth=4;t.strokeRect(x+5,y+5,502,54);t.fillStyle='#fff';t.font='800 40px system-ui,sans-serif';t.textAlign='center';t.textBaseline='middle';t.fillText(s,x+256,y+34)});return c}
function cepheler(parca,blds){const awn=['#b3261e','#1d5c7a','#2f6b3a','#c07b1e','#7a2c4a'];
 for(const b of blds){const P=parca(b.p[0][0],b.p[0][1]);for(let i=0;i<b.p.length;i++){const s=b.p[i],e=b.p[(i+1)%b.p.length],dx=e[0]-s[0],dz=e[1]-s[1],L=Math.hypot(dx,dz);if(L<4)continue;
  let nx=dz/L,nz_=-dx/L;if(inPoly((s[0]+e[0])/2+nx*.2,(s[1]+e[1])/2+nz_*.2,b.p)){nx=-nx;nz_=-nz_}
  const yaw=Math.atan2(nx,nz_),at=(f,o)=>[s[0]+dx*f+nx*o,s[1]+dz*f+nz_*o],r=(b.n*31+i*7)%97,fl=Math.floor((b.h-.6)/3.1);
  /* dükkân tabelası ve tentesi */
  if(L>5){const w=Math.min(1.9,L*.3),[x,z]=at(.5,.09),k=(b.n+i*5)%TABELA.length,ux=Math.cos(yaw)*w,uz=-Math.sin(yaw)*w,u0=(k%2)*.5,v0=(k>>1)/8,q=[[x-ux,2.45,z-uz,u0,v0+.125],[x+ux,2.45,z+uz,u0+.5,v0+.125],[x+ux,2.95,z+uz,u0+.5,v0],[x-ux,2.95,z-uz,u0,v0]];
   for(const j of[0,1,2,0,2,3]){const v=q[j];P.a.push(v[0],v[1],v[2],nx,0,nz_,v[3],v[4],0,23)}
   if(r%3==0){const c=col(awn[r%awn.length]),p0=at(.5-w/L,.05),p1=at(.5+w/L,.05),p2=at(.5+w/L,1.05),p3=at(.5-w/L,1.05),n_=[nx*.4,.9,nz_*.4];P.quad([p0[0],2.42,p0[1]],[p1[0],2.42,p1[1]],[p2[0],2.05,p2[1]],[p3[0],2.05,p3[1]],n_,c)}}
  /* cumba: eski İstanbul evleri gibi çıkma */
  if(r%5==1&&L>6&&fl>=2){const[x,z]=at(.5,.38),h=(fl-1)*3.1/2;P.box(x,3.1+h,z,1.5,h,.4,['#e9ddc0','#c4785a','#8aa0a8','#d9a55c'][r%4],yaw);for(let f=1;f<fl;f++){const[a,c_]=at(.5,.8);for(const o of[-.65,.65]){P.box(a+Math.cos(yaw)*o,f*3.1+1.65,c_-Math.sin(yaw)*o,.45,.75,.02,'#24333f',yaw);P.box(a+Math.cos(yaw)*o,f*3.1+.85,c_-Math.sin(yaw)*o,.55,.07,.07,'#f1ece0',yaw)}}P.box(x,3.05,z,1.62,.1,.5,'#6a5648',yaw)}
  /* balkonlar */
  else if(r%3==1&&L>5)for(let f=1;f<fl;f++){const[x,z]=at(.5,.48),y=f*3.1+.78;P.box(x,y,z,1.35,.06,.48,'#bdb6aa',yaw);const[a,c_]=at(.5,.94);P.box(a,y+.95,c_,1.35,.035,.035,'#30343a',yaw);for(let k=-2;k<=2;k++)P.box(a+Math.cos(yaw)*k*.65,y+.5,c_-Math.sin(yaw)*k*.33,.018,.45,.018,'#30343a',yaw);
    if((r+f)%4==0){const[g,h_]=at(.62,.7);P.box(g,y+.3,h_,.16,.22,.16,'#3f7a38',yaw)}}
  /* klima, yağmur borusu */
  if(r%4==0&&fl>=2){const[x,z]=at(.15,.18);P.box(x,3.1*(1+r%(fl-1||1))+.6,z,.4,.28,.18,'#d5d8d8',yaw)}
  if(r%2==0){const[x,z]=at(.04,.09);P.box(x,b.h/2,z,.06,b.h/2,.06,'#5d6166',yaw)}
  /* saçak */
  {const[x,z]=at(.5,.14);P.box(x,b.h+.06,z,L/2,.14,.2,'#d8d1c2',yaw)}}}
 /* çatı: baca, çanak, su deposu */
 for(const b of blds){const cx=b.p.reduce((a,v)=>a+v[0],0)/b.p.length,cz=b.p.reduce((a,v)=>a+v[1],0)/b.p.length;if(!inPoly(cx,cz,b.p))continue;const r=b.n%11,P=parca(b.p[0][0],b.p[0][1]);
  P.box(cx+1,b.h+.7,cz+.6,.32,.7,.32,'#9a5a44');P.box(cx+1,b.h+1.45,cz+.6,.4,.07,.4,'#4b4440');
  if(r<5){P.lathe(cx-1.2,cz,[[.04,b.h],[.04,b.h+.8]],'#777777',6);P.lathe(cx-1.2,cz,[[0,b.h+.8],[.55,b.h+1],[.6,b.h+1.08]],'#e4e6e8',10)}
  if(r==7)P.lathe(cx,cz-1.3,[[.75,b.h+.3],[.75,b.h+1.6],[0,b.h+1.85]],'#2f6ea8',12)}}
/* araçlar: ileri yön +z */
/* kesitlerden yumuşak yüzey: R[istasyon][nokta]=[x,y,z] */
function yuzey(P,R,renk,m=3){const n=R.length,k=R[0].length,nr=R.map((r,i)=>r.map((p,j)=>{const a=R[Math.min(i+1,n-1)][j],b=R[Math.max(i-1,0)][j],d=r[Math.min(j+1,k-1)],e=r[Math.max(j-1,0)];let v=nz(cr(sub(a,b),sub(d,e)));const out=[p[0],p[1]-.8,0];if(dot(v,out)<0)v=mul(v,-1);return v}));
 for(let i=0;i<n-1;i++)for(let j=0;j<k-1;j++){const c=col(typeof renk=='function'?renk(i,j):renk);for(const[a,b]of[[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]){const p=R[a][b],v=nr[a][b];P.a.push(p[0],p[1],p[2],v[0],v[1],v[2],c[0],c[1],c[2],m)}}}
function arac(renk,taksi){const P=Parca(),CAM='#1c2b38';
 /* gövde: z, yarı genişlik, alt, bel */
 const govde=[[-2.18,.5,.55,.7],[-2.12,.72,.42,.86],[-1.9,.84,.34,.95],[-1.2,.88,.32,.96],[-.3,.88,.32,.94],[.7,.88,.32,.93],[1.2,.87,.32,.87],[1.75,.84,.34,.8],[2.08,.74,.4,.72],[2.18,.5,.5,.64]];
 const kesit=([z,w,y0,y1])=>{const h=[[w*.8,y0-.02],[w*.97,y0+.08],[w,y0+.24],[w*.99,y1-.14],[w*.93,y1-.02],[w*.6,y1+.03],[0,y1+.045]];return[...h.map(([x,y])=>[x,y,z]),...h.slice(0,-1).reverse().map(([x,y])=>[-x,y,z])]};
 yuzey(P,govde.map(kesit),renk);
 for(const i of[0,govde.length-1]){const R=kesit(govde[i]),z=govde[i][0];for(let j=0;j<R.length-1;j++)P.tri([0,.62,z],R[j],R[j+1],[0,0,Math.sign(z)],col(renk),3)}
 /* cam ve tavan: z, bel yarı genişliği, tavan yarı genişliği, tavan yüksekliği */
 const kabin=[[-1.55,.8,.74,.96],[-1.15,.82,.66,1.3],[-.75,.82,.64,1.45],[-.2,.82,.65,1.48],[.25,.82,.64,1.43],[.95,.8,.72,.94]];
 const ust=([z,wb,wt,y])=>{const h=[[wb,.93],[wt+.04,y-.1],[wt-.08,y-.015],[0,y+.02]];return[...h.map(([x,v])=>[x,v,z]),...h.slice(0,-1).reverse().map(([x,v])=>[-x,v,z])]};
 yuzey(P,kabin.map(ust),(i,j)=>j>=1&&j<=4&&i>=1&&i<=3?renk:(j>=2&&j<=3?CAM:CAM));
 for(const x of[-1,1]){P.box(x*.74,1.18,-.22,.03,.25,.045,renk);P.box(x*.93,1.02,.78,.08,.07,.12,renk);P.box(x*.885,.62,-.25,.006,.006,1.15,'#111418');P.box(x*.89,.8,-.55,.012,.022,.1,'#c9ced4')}
 for(const x of[-.79,.79])for(const z of[-1.34,1.34]){const s=Math.sign(x),lastik=col('#141518'),jant=col('#b9c0c7'),ic=col('#4a5057'),N_=20;
  const p=(a,o,r)=>[x+s*o,.36+Math.sin(a)*r,z+Math.cos(a)*r];
  for(let i=0;i<N_;i++){const a=i/N_*6.2832,b=(i+1)/N_*6.2832,nn=[0,Math.sin((a+b)/2),Math.cos((a+b)/2)];
   P.quad(p(a,-.11,.36),p(b,-.11,.36),p(b,.1,.36),p(a,.1,.36),nn,lastik);P.quad(p(a,.1,.36),p(b,.1,.36),p(b,.13,.27),p(a,.13,.27),[s,nn[1]*.5,nn[2]*.5],lastik);
   P.quad(p(a,.135,.27),p(b,.135,.27),p(b,.135,.22),p(a,.135,.22),[s,0,0],jant,3);P.tri(p(0,.11,0),p(a,.11,.22),p(b,.11,.22),[s,0,0],i%4<2?ic:jant,3);
   /* çamurluk ağzı */
   if(i<N_/2)P.quad(p(a,.115,.37),p(b,.115,.37),p(b,.115,.44),p(a,.115,.44),[s,0,0],col('#1b1e23'))}}
 for(const x of[-.52,.52]){P.box(x,.66,2.15,.17,.07,.03,'#fff6cf');P.box(x,.74,-2.17,.17,.075,.03,'#b3170f')}
 P.box(0,.62,2.17,.28,.08,.02,'#15171a');P.box(0,.43,2.1,.72,.09,.08,'#24272c');P.box(0,.45,-2.11,.72,.1,.08,'#24272c');P.box(0,.62,-2.2,.26,.065,.01,'#f2f2f2');P.box(0,.48,2.2,.26,.065,.01,'#f2f2f2');
 if(taksi){P.box(0,1.57,-.25,.28,.09,.13,'#ffd21a');P.box(0,1.57,-.11,.2,.045,.008,'#111111');for(const x of[-.892,.892])for(let i=0;i<9;i++)P.box(x,.74,-.9+i*.16,.005,.04,.04,i%2?'#111111':'#f4f4f4')}
 return P.a}
function vapur(){const P=Parca(),BEYAZ='#eef0ee',CAM='#22384a';
 const kesit=([z,w])=>{const h=[[w*.72,-.3],[w*.93,.35],[w,.85],[w,2.1],[w*1.04,2.3]];return[...h.map(([x,y])=>[x,y,z]),[0,2.3,z],...h.slice().reverse().map(([x,y])=>[-x,y,z])]};
 const g=[[-21,.15],[-19.5,2],[-16,3.8],[-10,4.7],[0,4.9],[10,4.7],[16,3.8],[19.5,2],[21,.15]];
 yuzey(P,g.map(kesit),(i,j)=>j<1?'#7a241e':j<2||j>8?(j<2?'#14171c':'#14171c'):BEYAZ,3);
 const kat=(y,hy,w,uz,cam)=>{P.box(0,y,0,w,hy,uz,BEYAZ);for(const s of[-1,1]){for(let z=-uz+.8;z<uz-.3;z+=1.25)P.box(s*(w+.02),y+.12,z,.02,hy*.55,.46,CAM);for(let x=-w+.7;x<w-.3;x+=1.2)P.box(x,y+.12,s*(uz+.02),.44,hy*.55,.02,CAM)}P.box(0,y+hy+.08,0,w+.45,.08,uz+.5,cam||'#d9dcda')};
 kat(3.35,.95,3.9,14);kat(5.3,.85,3,10.5);
 for(const y of[4.5,6.35])for(const s of[-1,1]){const w=y<5?4.3:3.4,uz=y<5?14.4:10.9;for(let z=-uz;z<=uz;z+=1.2)P.box(s*w,y+.4,z,.035,.42,.035,'#f7f7f5');P.box(s*w,y+.82,0,.045,.04,uz,'#8a5a32')}
 for(const s of[-1,1]){P.box(0,7.05,s*8,1.7,.65,1.4,BEYAZ);P.box(0,7.2,s*8,1.73,.32,1.43,CAM);P.box(0,7.8,s*8,1.95,.09,1.65,'#d9dcda')}
 P.lathe(0,-1.5,[[1.25,6.3],[1.05,9.6],[0,9.6]],'#f2a51e',18);P.lathe(0,-1.5,[[1.13,8.7],[1.08,9.68],[0,9.68]],'#15161a',18);P.lathe(0,2.6,[[.8,6.3],[.68,8.8],[0,8.8]],'#f2a51e',14);P.lathe(0,2.6,[[.73,8.2],[.7,8.86],[0,8.86]],'#15161a',14);
 for(const s of[-1,1]){for(const z of[-5,4]){P.box(s*3.65,6.75,z,.55,.33,1.6,'#e8641e');P.box(s*3.65,7.14,z,.5,.06,1.4,BEYAZ)}for(let z=-12;z<=12;z+=6)P.lathe(s*4.93,z,[[.001,1.2],[.32,1.3],[.32,1.75],[.001,1.85]],'#d92d20',8)}
 P.box(0,9.6,8,.07,1.7,.07,'#555a60');P.box(0,9.6,-8,.07,1.7,.07,'#555a60');P.box(.7,10.9,-8,.66,.42,.025,'#e30a17');P.box(.55,10.9,-7.97,.17,.17,.01,'#ffffff');P.box(.63,10.9,-7.96,.13,.13,.01,'#e30a17');
 return P.a}
/* köpüklü dümen suyu: arkaya doğru yayılıp seyrekleşir */
function iz(){const P=Parca();let r=7;const R=()=>(r=(r*16807)%2147483647)/2147483647;
 for(let i=0;i<520;i++){const u=Math.pow(R(),1.4),z=-19-u*42,yan=1.5+u*9,x=(R()<.6?(R()<.5?-1:1)*(yan*(.8+R()*.3)):(R()-.5)*yan),k=(1-u)*.5+.1,c=R()<.6?'#dfe9ec':'#a9c4cc';
  P.tri([x-k,.06,z],[x+k*R(),.06,z+k*2],[x+k,.06,z-k],[0,1,0],col(c))}return P.a}
function marti(){const P=Parca(),c=col('#f4f4f2'),d=col('#4a4f55');P.tri([0,0,.35],[-.1,0,-.3],[.1,0,-.3],[0,1,0],c);for(const s of[-1,1]){P.tri([0,0,.15],[s*.75,.18,-.05],[0,0,-.12],[0,1,0],c);P.tri([s*.75,.18,-.05],[s*1.15,.1,-.28],[s*.5,.1,-.1],[0,1,0],d)}return P.a}

/* ---------- canlı şehir: park etmiş ve giden araçlar, vapur, martılar ---------- */
function makeHayat(){
 const meshes=[['#f2b705',true],['#e9e9e6',false],['#a5231f',false],['#23395d',false],['#3b3f44',false]].map(([c,t])=>mkbuf(new Float32Array(arac(c,t))));
 const VAPUR=mkbuf(new Float32Array(vapur())),MARTI=mkbuf(new Float32Array(marti()));
 const genis={primary:14,secondary:12,tertiary:10,residential:7,unclassified:7,pedestrian:8,living_street:7};
 const bos=(x,z,r)=>{for(let dx=-r;dx<=r;dx++)for(let dz=-r;dz<=r;dz++){const k=gi(x+dx,z+dz);if(k<0||solid[k])return false}return true};
 const park=[];let n=0;
 for(const y of roads){if(y.t=='pedestrian'||HARITA.ad=='Adalar')continue;let d=20;for(let i=0;i<y.p.length-1&&park.length<60;i++){const a=y.p[i],b=y.p[i+1],l=Math.hypot(b[0]-a[0],b[1]-a[1]);d+=l;if(d<34||l<8)continue;d=0;
  const ux=(b[0]-a[0])/l,uz=(b[1]-a[1])/l,o=((genis[y.t]||7)/2-.6)*(n%2?1:-1),x=(a[0]+b[0])/2-uz*o,z=(a[1]+b[1])/2+ux*o;n++;
  if(!bos(x,z,3))continue;park.push({x,z,yaw:Math.atan2(ux,uz),m:meshes[n%5]});
  for(let s=-1.8;s<=1.8;s+=.6)for(const w of[-.6,0,.6]){const k=gi(x+ux*s-uz*w,z+uz*s+ux*w);if(k>=0){solid[k]=1;tall[k]=1.45}}}}
 /* akan trafik: yol ağında sağ şeritten gider, kavşakta döner, öndeki araca ve insana yol verir */
 const dugum=new Map(),kenar=[];const D=p=>{const k=p[0]+','+p[1];let d=dugum.get(k);if(!d){d={x:p[0],z:p[1],k:[]};dugum.set(k,d)}return d};
 let boy=0;for(const y of roads){if(y.t=='pedestrian')continue;for(let i=0;i<y.p.length-1;i++){const a=D(y.p[i]),b=D(y.p[i+1]),l=Math.hypot(b.x-a.x,b.z-a.z);if(l<.5||suMu((a.x+b.x)/2,(a.z+b.z)/2)&&y.t=='living_street')continue;a.k.push(b);b.k.push(a);boy+=l;if(Math.abs(a.x)<HW+40&&Math.abs(a.z)<HH+40)kenar.push([a,b,l])}}
 const ada=HARITA.ad=='Adalar',adet=!kenar.length?0:ada?4:Math.max(10,Math.min(46,boy/90|0));
 const koy=(c,cx,cz,r0,r1)=>{for(let t=0;t<60;t++){const e=kenar[Math.random()*kenar.length|0],ters=Math.random()<.5,a=e[ters?1:0],b=e[ters?0:1],s=Math.random()*e[2],x=a.x+(b.x-a.x)*s/e[2],z=a.z+(b.z-a.z)*s/e[2],r=Math.hypot(x-cx,z-cz);
   if(t<59&&(r<r0||r>r1||giden.some(o=>o!=c&&Math.hypot(o.x-x,o.z-z)<12)))continue;c.a=a;c.b=b;c.s=s;c.yaw=Math.atan2(b.x-a.x,b.z-a.z);c.x=x-Math.cos(c.yaw)*1.6;c.z=z+Math.sin(c.yaw)*1.6;return}};
 const giden=[];for(let i=0;i<adet;i++){const c={m:meshes[i%5],hiz:rnd(6,10),v:6,x:1e9,z:1e9};giden.push(c);koy(c,0,0,15,230)}
 /* vapurlar: açık suda gidip gelen uzun hatlar */
 const acik=(x,z)=>[[0,0],[24,0],[-24,0],[0,24],[0,-24],[17,17],[-17,-17],[17,-17],[-17,17]].every(([a,b])=>suMu(x+a,z+b));
 const hat=[];if(HARITA.kiyi.length){const ad=[];for(let t=0;t<900;t++){const x=rnd(-HW*1.3,HW*1.3),z=rnd(-HH*1.3,HH*1.3),a=rnd(0,6.283);if(!acik(x,z))continue;const fx=Math.sin(a),fz=Math.cos(a);let l=0;while(l<320&&acik(x+fx*(l+12),z+fz*(l+12)))l+=12;if(l>=36)ad.push({x,z,fx,fz,l,pu:Math.min(l,240)-Math.hypot(x+fx*l/2,z+fz*l/2)*.6})}
  ad.sort((a,b)=>b.pu-a.pu);for(const h of ad){const mx=h.x+h.fx*h.l/2,mz=h.z+h.fz*h.l/2;if(hat.every(o=>Math.hypot(o.x+o.fx*o.l/2-mx,o.z+o.fz*o.l/2-mz)>130))hat.push(h);if(hat.length==3)break}}
 const IZ=mkbuf(new Float32Array(iz()));
 const kus=Array.from({length:18},(_,i)=>{const h=hat.length&&i%3?hat[i%hat.length]:null,s=h?{x:h.x+h.fx*h.l/2,z:h.z+h.fz*h.l/2}:{x:rnd(-150,150),z:rnd(-150,150)};return{x:s.x,z:s.z,r:rnd(8,30),h:rnd(16,34),w:rnd(.2,.5)*(i%2?1:-1),f:rnd(0,6)}});
 return{park,giden,hat,
 guncelle(dt,engel){const ben=engel[0];for(const c of giden){const fx=Math.sin(c.yaw),fz=Math.cos(c.yaw);let hedef=c.hiz;
   for(const o of engel){if(o.y>3)continue;const dx=o.x-c.x,dz=o.z-c.z,i=dx*fx+dz*fz;if(i>0&&i<9&&Math.abs(dx*fz-dz*fx)<2)hedef=Math.min(hedef,Math.max(0,(i-4)*2))}
   for(const o of giden){if(o==c)continue;const dx=o.x-c.x,dz=o.z-c.z,i=dx*fx+dz*fz;if(i>0&&i<11&&Math.abs(dx*fz-dz*fx)<1.8&&Math.cos(o.yaw-c.yaw)>.5)hedef=Math.min(hedef,Math.max(0,(i-6)*1.6))}
   c.v+=(hedef-c.v)*Math.min(1,dt*3.5);c.s+=c.v*dt;
   let l=Math.hypot(c.b.x-c.a.x,c.b.z-c.a.z);while(c.s>l){c.s-=l;const se=c.b.k.filter(n=>n!=c.a),n=se.length?se[Math.random()*se.length|0]:c.a;c.a=c.b;c.b=n;l=Math.hypot(n.x-c.a.x,n.z-c.a.z)||1}
   const ux=(c.b.x-c.a.x)/l,uz=(c.b.z-c.a.z)/l,tx=c.a.x+ux*c.s-uz*1.6,tz=c.a.z+uz*c.s+ux*1.6,k=Math.min(1,dt*7);c.x+=(tx-c.x)*k;c.z+=(tz-c.z)*k;
   let da=Math.atan2(ux,uz)-c.yaw;da=Math.atan2(Math.sin(da),Math.cos(da));c.yaw+=da*Math.min(1,dt*6);
   if(!ada&&Math.hypot(c.x-ben.x,c.z-ben.z)>230)koy(c,ben.x,ben.z,90,200)}},
 ciz(t,cx,cz){const yakin=(o,d)=>Math.hypot(o.x-cx,o.z-cz)<d;
  for(const c of park)if(yakin(c,150))put(c.m,c.x,0,c.z,c.yaw);
  for(const c of giden)if(yakin(c,220))put(c.m,c.x,0,c.z,c.yaw);
  hat.forEach((h,i)=>{const tur=((t*5+i*90)%(2*h.l)),ileri=tur<h.l,d=ileri?tur:2*h.l-tur,x=h.x+h.fx*d,z=h.z+h.fz*d,yaw=Math.atan2(h.fx,h.fz)+(ileri?0:Math.PI),y=Math.sin(t*1.1+i*2)*.1;
   put(VAPUR,x,y,z,yaw);put(IZ,x,Math.sin(t*3+i)*.015,z,yaw)});
  for(const k of kus){const a=t*k.w+k.f;put(MARTI,k.x+Math.cos(a)*k.r,k.h+Math.sin(t*.7+k.f)*2,k.z+Math.sin(a)*k.r,Math.atan2(-Math.sin(a)*Math.sign(k.w),Math.cos(a)*Math.sign(k.w)),0,0,0,0,1.2+.15*Math.sin(t*7+k.f))}}}}

/* ---------- ufuk: harita dışındaki karada devam eden şehir silueti ---------- */
function makeUfuk(){const P=Parca(),renk=['#d9c7a3','#c9b9a8','#e2d6bd','#b98a72','#cfd3d0','#d8b45f','#a9b8bd'];let r=11;const R=()=>(r=(r*16807)%2147483647)/2147483647;
 for(let x=-640;x<640;x+=26)for(let z=-640;z<640;z+=26){if(Math.abs(x)<HW+14&&Math.abs(z)<HH+14)continue;const px=x+R()*10,pz=z+R()*10,w=4+R()*5,d=4+R()*5,h=3+R()*R()*9;
  if(R()<.22||[[0,0],[14,0],[-14,0],[0,14],[0,-14]].some(([a,b])=>suMu(px+a,pz+b)))continue;
  P.box(px,h,pz,w,h,d,renk[R()*renk.length|0],0,20);P.box(px,h*2+.35,pz,w+.3,.35,d+.3,R()<.65?'#b5563a':'#8d8f91',0,21)}
 return P.a}

/* ---------- gökyüzü ---------- */
function makeGok(){const P=prog(`out vec2 s;void main(){vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);s=p;gl_Position=vec4(p,0.,1.);}`,
`in vec2 s;uniform vec3 F,R,U;uniform vec2 k;uniform float time;out vec4 o;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void main(){vec3 d=normalize(F+R*s.x*k.x+U*s.y*k.y);float y=max(d.y,0.);vec3 c=mix(vec3(.68,.76,.84),vec3(.27,.49,.79),pow(y,.55));
 if(d.y>.01){vec2 p=d.xz/(d.y+.12)*1.6+time*.008;float v=0.,a=.55;for(int i=0;i<5;i++){v+=a*n(p);p*=2.13;a*=.5;}c=mix(c,vec3(.97,.97,.98)-.12*smoothstep(.65,.9,v),smoothstep(.48,.75,v)*smoothstep(.01,.18,d.y));}
 vec3 sun=normalize(vec3(-.45,.75,.48));c+=vec3(1.,.85,.6)*(pow(max(dot(d,sun),0.),400.)+.15*pow(max(dot(d,sun),0.),12.));o=vec4(c,1.);}`,[]);
 return(F,fov,asp,t)=>{const r=nz(cr(F,[0,1,0])),u=cr(r,F),th=Math.tan(fov/2);gl.useProgram(P.P);gl.uniform3fv(P.u('F'),F);gl.uniform3fv(P.u('R'),r);gl.uniform3fv(P.u('U'),u);gl.uniform2f(P.u('k'),th*asp,th);gl.uniform1f(P.u('time'),t);gl.bindVertexArray(null);gl.disable(gl.DEPTH_TEST);gl.drawArrays(gl.TRIANGLES,0,3);gl.enable(gl.DEPTH_TEST)}}
