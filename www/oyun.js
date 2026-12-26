'use strict';
const $=id=>document.getElementById(id),cv=$('c'),hud=$('h'),q=hud.getContext('2d');
const gl=cv.getContext('webgl2',{antialias:true,powerPreference:'high-performance'});
const rnd=(a,b)=>a+Math.random()*(b-a),clamp=(v,a,b)=>v<a?a:v>b?b:v;

/* ---------- harita ızgarası ---------- */
const HW=HARITA.w/2+20,HH=HARITA.h/2+20,CS=1,GW=Math.ceil(HW*2/CS),GH=Math.ceil(HH*2/CS);
const gi=(x,z)=>{const i=Math.floor((x+HW)/CS),j=Math.floor((z+HH)/CS);return i<0||j<0||i>=GW||j>=GH?-1:j*GW+i};
const inPoly=(x,z,p)=>{let c=false;for(let i=0,j=p.length-1;i<p.length;j=i++){const a=p[i],b=p[j];if((a[1]>z)!=(b[1]>z)&&x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0])c=!c}return c};
function isWater(x,z){let best=1e18,wet=false;for(const line of HARITA.kiyi)for(let i=0;i<line.length-1;i++){const a=line[i],b=line[i+1],dx=b[0]-a[0],dz=b[1]-a[1],t=clamp(((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz||1),0,1),ex=x-a[0]-dx*t,ez=z-a[1]-dz*t,d=ex*ex+ez*ez;
 if(d<best-.01){best=d;wet=(-dz*ex+dx*ez)>0}}return wet}
const solid=new Uint8Array(GW*GH),tall=new Float32Array(GW*GH),water=new Uint8Array(GW*GH);
/* su: seyrek örnekle */
for(let j=0;j<GH;j++)for(let i=0;i<GW;i++){const k=j*GW+i;if(i%3&&j>0){water[k]=water[k-1];continue}water[k]=isWater(-HW+(i+.5)*CS,-HH+(j+.5)*CS)?1:0}
/* yollar (iskele ve rıhtım) suyun üstünde yürünebilir */
for(const y of HARITA.yol)for(let i=0;i<y.p.length-1;i++){const a=y.p[i],b=y.p[i+1],n=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1]));for(let s=0;s<=n;s++)for(const o of[[0,0],[2,0],[-2,0],[0,2],[0,-2]]){const k=gi(a[0]+(b[0]-a[0])*s/n+o[0],a[1]+(b[1]-a[1])*s/n+o[1]);if(k>=0)water[k]=0}}
for(let k=0;k<solid.length;k++)solid[k]=water[k];
const blds=HARITA.bina.map((b,n)=>{const h=(b.k||3+((n*7919)%4))*3.1+.6;return{p:b.p,h,n}});
for(const b of blds){const xs=b.p.map(a=>a[0]),zs=b.p.map(a=>a[1]);for(let x=Math.min(...xs);x<=Math.max(...xs)+1;x+=.5)for(let z=Math.min(...zs);z<=Math.max(...zs)+.5;z+=.5)if(inPoly(x,z,b.p)){const k=gi(x,z);if(k>=0){solid[k]=1;tall[k]=b.h}}}
const blocked=(x,z,r=.4)=>{for(const[dx,dz]of[[0,0],[r,0],[-r,0],[0,r],[0,-r]]){const k=gi(x+dx,z+dz);if(k<0||solid[k])return true}return false};
const sees=(ax,az,bx,bz)=>{const n=Math.ceil(Math.hypot(bx-ax,bz-az));for(let i=1;i<n;i++){const k=gi(ax+(bx-ax)*i/n,az+(bz-az)*i/n);if(k>=0&&tall[k]>1.5)return false}return true};
/* en büyük yürünebilir bölge */
const comp=new Int32Array(GW*GH);let main=0;{let id=0,best=0;for(let s=0;s<solid.length;s++){if(solid[s]||comp[s])continue;const st=[s];comp[s]=++id;let n=0;while(st.length){const k=st.pop();n++;for(const v of[k-1,k+1,k-GW,k+GW])if(v>=0&&v<solid.length&&!solid[v]&&!comp[v]){comp[v]=id;st.push(v)}}if(n>best){best=n;main=id}}}
const walk=(x,z)=>{const k=gi(x,z);return k>=0&&comp[k]==main&&!blocked(x,z,.5)};
function spot(cx=0,cz=0,r0=0,r1=280){for(let t=0;t<3000;t++){const a=rnd(0,6.283),r=rnd(r0,r1),x=cx+Math.cos(a)*r,z=cz+Math.sin(a)*r;if(walk(x,z))return{x,z}}return spot(0,0,0,300)}
/* en açık yön */
function openYaw(x,z){let best=0,bd=-1;for(let a=0;a<6.28;a+=.26){let d=0;while(d<40&&!blocked(x+Math.sin(a)*d,z+Math.cos(a)*d,.8))d++;if(d>bd){bd=d;best=a}}return best}
/* oyuncuya giden yön alanı */
const flow=new Int16Array(GW*GH);
function makeFlow(px,pz){flow.fill(-1);const s=gi(px,pz);if(s<0)return;const Q=[s];flow[s]=0;for(let h=0;h<Q.length;h++){const k=Q[h];if(flow[k]>260)continue;for(const v of[k-1,k+1,k-GW,k+GW])if(v>=0&&v<solid.length&&!solid[v]&&flow[v]<0){flow[v]=flow[k]+1;Q.push(v)}}}

/* ---------- zemin dokusu ---------- */
const TS=2048,tex2d=document.createElement('canvas');tex2d.width=tex2d.height=TS;
{const t=tex2d.getContext('2d'),sx=TS/(HW*2),sz=TS/(HH*2),X=x=>(x+HW)*sx,Z=z=>(z+HH)*sz;
 const path=p=>{t.beginPath();p.forEach((a,i)=>i?t.lineTo(X(a[0]),Z(a[1])):t.moveTo(X(a[0]),Z(a[1])))};
 t.fillStyle='#8d877d';t.fillRect(0,0,TS,TS);
 for(let i=0;i<9000;i++){t.fillStyle=Math.random()<.5?'#ffffff10':'#00000012';t.fillRect(Math.random()*TS,Math.random()*TS,5,5)}
 t.fillStyle='#1b6a8c';for(let j=0;j<GH;j++)for(let i=0;i<GW;i++)if(water[j*GW+i])t.fillRect(i*CS*sx,j*CS*sz,CS*sx+1,CS*sz+1);
 t.fillStyle='#4f7a3c';for(const p of HARITA.park){path(p);t.fill()}
 t.lineCap=t.lineJoin='round';
 const wd=y=>({primary:14,secondary:12,tertiary:10,residential:7,unclassified:7,service:4.5,pedestrian:8,living_street:7})[y.t]||3;
 for(const y of HARITA.yol){path(y.p);t.strokeStyle='#bdb6a8';t.lineWidth=(wd(y)+2.4)*sx;t.stroke()}
 for(const y of HARITA.yol){path(y.p);t.strokeStyle=/pedestrian|footway|steps|path/.test(y.t)?'#a2887a':'#454548';t.lineWidth=wd(y)*sx;t.stroke()}
 t.setLineDash([8,10]);t.strokeStyle='#d8d2b8';t.lineWidth=1.5;for(const y of HARITA.yol)if(/primary|secondary|tertiary/.test(y.t)){path(y.p);t.stroke()}t.setLineDash([]);
 t.fillStyle='#fff';t.font='600 13px sans-serif';t.textAlign='center';const seen={};
 for(const y of HARITA.yol){if(!y.ad||seen[y.ad]||y.p.length<2)continue;seen[y.ad]=1;const i=y.p.length>>1,a=y.p[i-1],b=y.p[i];let g=Math.atan2((b[1]-a[1])*sz,(b[0]-a[0])*sx);if(g>1.57)g-=3.1416;if(g<-1.57)g+=3.1416;t.save();t.translate((X(a[0])+X(b[0]))/2,(Z(a[1])+Z(b[1]))/2);t.rotate(g);t.fillText(y.ad,0,4);t.restore()}}

/* ---------- çizim ---------- */
function prog(v,f){const P=gl.createProgram();for(const[t,s]of[[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){const o=gl.createShader(t);gl.shaderSource(o,'#version 300 es\nprecision highp float;\n'+s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(o));gl.attachShader(P,o)}
 ['aP','aN','aC','aM'].forEach((a,i)=>gl.bindAttribLocation(P,i,a));gl.linkProgram(P);const U={};return{P,u:k=>k in U?U[k]:(U[k]=gl.getUniformLocation(P,k))}}
const S=prog(`in vec3 aP,aN,aC;in float aM;uniform mat4 VP;uniform vec4 T;uniform vec2 W;out vec3 P,N,K,O;out float Mt;
void main(){vec3 v=aP;float mt=aM;
 if(mt>=16.&&mt<20.){mt-=16.;float s=v.x>0.?0.:3.14159;
  float k=max(0.,cos(W.x+s))*1.1*W.y;if(v.y<.5){float ry=v.y-.5;v.z+=ry*sin(k);v.y=.5+ry*cos(k);}
  float g=sin(W.x+s)*.6*W.y*smoothstep(.99,.84,aP.y);vec2 r=vec2(v.y-.95,v.z);v.y=.95+r.x*cos(g)+r.y*sin(g);v.z=r.y*cos(g)-r.x*sin(g);}
 v.y+=abs(sin(W.x))*.035*W.y;float c=cos(T.w),s=sin(T.w);mat3 R=mat3(c,0.,-s,0.,1.,0.,s,0.,c);
 O=aP;P=R*v+T.xyz;N=R*aN;K=aC;Mt=mt;gl_Position=VP*vec4(P,1.);}`,
`in vec3 P,N,K,O;in float Mt;uniform vec3 eye;uniform sampler2D ground;uniform vec2 half_;uniform float time,flash;out vec4 o;
float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5);}
float nse(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
void main(){int m=int(Mt+.5);vec3 n=normalize(N),v=normalize(eye-P);vec3 c=K;float sp=.04,pw=8.,al=1.;
 if(m==24){o=vec4(0.,0.,0.,.38);return;}
 if(m==25){o=vec4(.55,.3,.9,.22);return;}
 if(m<8&&dot(n,v)<-.2)n=-n;
 if(m==0)c*=.85+.22*nse(O*38.)+.1*(nse(O*260.)-.5);
 if(m==1){c*=.93+.14*nse(O*90.);sp=.1;pw=18.;}
 if(m==2)c*=.85+.3*nse(O*150.);
 if(m==3){sp=.5;pw=40.;}
 if(m==4)c*=.55+.9*nse(O*vec3(420.,90.,420.));
 if(m==6){float a=nse(O*17.),b=nse(O*29.+5.);if(a>.57)c*=.55;else if(b>.62)c=mix(c,vec3(.48,.43,.3),.75);}
 if(m==7)c*=.62+.7*nse(O*vec3(30.,260.,30.));
 if(m==20){vec2 t=normalize(vec2(-n.z,n.x));float a=dot(P.xz,t),fy=fract(P.y/3.1),fx=fract(a/2.4);
  c*=.88+.2*nse(P*1.7)+.08*nse(P*9.);
  if(P.y<3.){if(fy>.78)c=mix(vec3(.7,.16,.12),vec3(.12,.35,.5),step(.5,h(vec3(floor(a/4.8),1.,2.))));else if(fract(a/4.8)>.08&&P.y>.15){c=vec3(.13,.18,.2)+.18*nse(vec3(a*1.3,P.y*2.,0.));sp=.4;pw=30.;}}
  else{if(fx>.24&&fx<.76&&fy>.28&&fy<.8){float lit=h(vec3(floor(a/2.4),floor(P.y/3.1),3.));c=mix(vec3(.14,.2,.27),vec3(.45,.55,.66),fy*.6+.2*lit);sp=.5;pw=40.;if(abs(fx-.5)<.015||abs(fy-.62)<.012)c=vec3(.85);}
   else if(fy>.22&&fy<.28&&fx>.2&&fx<.8)c*=1.3;}}
 if(m==21){c*=.8+.35*nse(P*2.5);c*=.88+.12*step(.3,fract(P.x*2.+P.z));}
 if(m==22){vec2 uv=(P.xz+half_)/(2.*half_);bool in_=uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.;c=in_?texture(ground,uv).rgb:vec3(.106,.416,.55);c*=.93+.14*nse(P*3.);
  if(c.b>c.r*1.6){float w=nse(vec3(P.x*.5+time*.5,P.z*.5-time*.3,time*.2))+.5*nse(vec3(P.x*1.7-time,P.z*1.7,0.));c*=.8+.3*w;n=normalize(vec3((w-.75)*.35,1.,(nse(P*.9+time)-.5)*.3));sp=.6;pw=60.;}}
 vec3 key=normalize(vec3(-.45,.75,.48));float d=max(dot(n,key),0.),amb=.5+.5*n.y;
 vec3 l=pow(c,vec3(2.2))*(vec3(1.8,1.6,1.35)*d+mix(vec3(.3,.26,.22),vec3(.5,.58,.72),amb));
 l+=sp*pow(max(dot(n,normalize(key+v)),0.),pw)*vec3(1.,.95,.85);l=l/(1.+l*.25);l=pow(l,vec3(1./2.2));
 float fog=clamp((length(eye-P)-60.)/260.,0.,.85);l=mix(l,vec3(.68,.76,.84),fog);l+=flash*vec3(.6,.25,.2);o=vec4(l,al);}`);
let V_=[];
function mkbuf(d,dyn){const vao=gl.createVertexArray();gl.bindVertexArray(vao);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,d,dyn?gl.DYNAMIC_DRAW:gl.STATIC_DRAW);
 [[0,3,0],[1,3,12],[2,3,24],[3,1,36]].forEach(([l,s,o])=>{gl.enableVertexAttribArray(l);gl.vertexAttribPointer(l,s,gl.FLOAT,false,40,o)});gl.bindVertexArray(null);return{vao,b,n:d.length/10}}
const vert=(a,p,n,c,m)=>a.push(p[0],p[1],p[2],n[0],n[1],n[2],c[0],c[1],c[2],m);
function earcut(p){let area=0;for(let i=0;i<p.length;i++){const a=p[i],b=p[(i+1)%p.length];area+=a[0]*b[1]-b[0]*a[1]}const idx=p.map((_,i)=>i);if(area<0)idx.reverse();const out=[];
 const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);let guard=500;
 while(idx.length>3&&guard--){let done=false;for(let i=0;i<idx.length;i++){const a=p[idx[(i+idx.length-1)%idx.length]],b=p[idx[i]],c=p[idx[(i+1)%idx.length]];if(cross(a,b,c)<=0)continue;
   if(idx.some(k=>{const q=p[k];return q!==a&&q!==b&&q!==c&&cross(a,b,q)>=0&&cross(b,c,q)>=0&&cross(c,a,q)>=0}))continue;out.push([a,b,c]);idx.splice(i,1);done=true;break}if(!done)break}
 if(idx.length==3)out.push(idx.map(k=>p[k]));return out}
function world(){const a=[],walls=['#e2d3b5','#c98a6a','#d9b36c','#a9bcc4','#e8e2d8','#b7786a','#8fa89a','#d8c3a5','#c2c0bc'].map(col),roofs=['#a4503a','#93462f','#b0604a','#6f6a66'].map(col);
 const q4=(p0,p1,p2,p3,n,c,m)=>{for(const p of[p0,p1,p2,p0,p2,p3])vert(a,p,n,c,m)};
 q4([-900,0,-900],[900,0,-900],[900,0,900],[-900,0,900],[0,1,0],[1,1,1],22);
 for(const b of blds){const c=walls[(b.n*31)%walls.length],r=roofs[(b.n*17)%roofs.length];
  for(let i=0;i<b.p.length;i++){const s=b.p[i],e=b.p[(i+1)%b.p.length];let nx=e[1]-s[1],nz_=s[0]-e[0];const l=Math.hypot(nx,nz_)||1;nx/=l;nz_/=l;if(inPoly((s[0]+e[0])/2+nx*.2,(s[1]+e[1])/2+nz_*.2,b.p)){nx=-nx;nz_=-nz_}
   q4([s[0],0,s[1]],[e[0],0,e[1]],[e[0],b.h,e[1]],[s[0],b.h,s[1]],[nx,0,nz_],c,20)}
  for(const t of earcut(b.p))for(const p of t)vert(a,[p[0],b.h,p[1]],[0,1,0],r,21)}
 /* ağaçlar (parklar) ve sokak lambaları */
 const push=(x,z)=>{for(let i=0;i<V.length;i+=10){a.push(V[i]+x,V[i+1],V[i+2]+z);for(let k=3;k<10;k++)a.push(V[i+k])}};
 N=7;SM=1;V=[];tube([[0,0,0,.18],[0,2.6,0,.12]],'#5a4030',5);for(const s of[[0,3.6,0,1.5],[.8,3,0,1],[-.6,3.1,.6,1],[0,4.4,-.3,1]])ball(s[0],s[1],s[2],s[3],s[3]*.85,s[3],'#3f7a38',5);const tree=V;
 for(const p of HARITA.park){const xs=p.map(v=>v[0]),zs=p.map(v=>v[1]);for(let i=0,n=0;i<300&&n<14;i++){const x=rnd(Math.min(...xs),Math.max(...xs)),z=rnd(Math.min(...zs),Math.max(...zs));if(inPoly(x,z,p)&&walk(x,z)){V=tree;push(x,z);const k=gi(x,z);solid[k]=1;n++}}}
 V=[];tube([[0,0,0,.07],[0,4,0,.05]],'#2c3033',3);ball(0,4.1,0,.2,.25,.2,'#ffe9a8',5);const lamp=V;let d=0;
 for(const y of HARITA.yol)if(/pedestrian|residential|secondary/.test(y.t))for(let i=0;i<y.p.length-1;i++){d+=Math.hypot(y.p[i+1][0]-y.p[i][0],y.p[i+1][1]-y.p[i][1]);if(d>38){d=0;const x=y.p[i][0]+2.6,z=y.p[i][1];if(walk(x,z)){V=lamp;push(x,z)}}}
 /* Boğa heykeli */
 const bn=HARITA.nokta.find(n=>/bo[ğg]a/i.test(n[0]));if(bn){V=[];const C='#4a3a28';box(0,.5,0,1,.5,1.6,'#9a948a',5);tube([[0,1.7,-1,.4],[0,1.75,-.3,.55],[0,1.95,.4,.68],[0,1.8,.9,.4],[0,1.5,1.3,.3],[0,1.35,1.55,.2]],C,3);for(const s of[-1,1]){tube([[s*.35,1.6,.6,.2],[s*.4,1,.7,.14]],C,3);tube([[s*.3,1.6,-.8,.22],[s*.35,1,-1,.13]],C,3);tube([[s*.15,1.6,1.35,.07],[s*.5,1.75,1.45,.05],[s*.6,2.05,1.6,.02]],'#c9b06a',3)}tube([[0,1.8,-1.1,.07],[0,1.3,-1.5,.04]],C,3);push(bn[1],bn[2]);for(let x=-1;x<=1;x++)for(let z=-1;z<=1;z++){const k=gi(bn[1]+x,bn[2]+z);if(k>=0)solid[k]=1}}
 return mkbuf(new Float32Array(a))}
function model(def,n){N=n;SM=2;LEG=0;const d=new Float32Array(person({...base,...def,pose:'aim'}));return mkbuf(d)}
const disc=(r,m,y)=>{const a=[];for(let i=0;i<24;i++){const t=i/24*6.2832,u=(i+1)/24*6.2832;for(const p of[[0,y,0],[Math.cos(u)*r,y,Math.sin(u)*r],[Math.cos(t)*r,y,Math.sin(t)*r]])vert(a,p,[0,1,0],[0,0,0],m)}return mkbuf(new Float32Array(a))};
function kit(c1,c2,cross){N=8;SM=1;V=[];box(0,.3,0,.32,.2,.22,c1,5);if(cross){box(0,.3,.22,.05,.13,.01,c2,5);box(0,.3,.22,.13,.05,.01,c2,5);box(0,.51,0,.05,.01,.13,c2,5);box(0,.51,0,.13,.01,.05,c2,5)}else for(let i=-1;i<2;i++)tube([[i*.12,.5,0,.035],[i*.12,.7,0,.02]],c2,3);return mkbuf(new Float32Array(V))}
const WORLD=world(),SHADOW=disc(.45,24,.02),CAN=kit('#f2f2ee','#1f9d55',true),CEPHANE=kit('#59613f','#d2a84b',false);
const tex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGB,gl.RGB,gl.UNSIGNED_BYTE,tex2d);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
const zoneBuf=(()=>{const a=[];for(let i=0;i<64;i++){const t=i/64*6.2832,u=(i+1)/64*6.2832,A=[Math.cos(t),0,Math.sin(t)],B=[Math.cos(u),0,Math.sin(u)];for(const p of[A,B,[B[0],1,B[2]],A,[B[0],1,B[2]],[A[0],1,A[2]]])vert(a,p,[0,1,0],[0,0,0],25)}return new Float32Array(a)})();
const zoneGL=mkbuf(zoneBuf,true),fxGL=mkbuf(new Float32Array(10*6*80),true);

/* ---------- oyun ---------- */
const GUNS={rifle:{ad:'Piyade tüfeği',dmg:24,cd:.13,mag:30,range:90,re:1.6},sniper:{ad:'Keskin nişancı',dmg:110,cd:1.1,mag:5,range:220,re:2.4},lmg:{ad:'Ağır makineli',dmg:21,cd:.1,mag:100,range:80,re:3.5},pistol:{ad:'Tabanca',dmg:26,cd:.28,mag:15,range:50,re:1},pompa:{ad:'Pompalı',dmg:95,cd:.8,mag:6,range:32,re:2.6},av:{ad:'Çifte',dmg:110,cd:.55,mag:2,range:35,re:1.5}};
const HEROES=C.slice(0,7);
const foeDefs=[{...C[2][2],h:1,w:1,fat:1,jk:'#3a3b3e',pant:'#242529',vest:'#4a1f1f',camoV:0,cap:'#1f2023',goggle:0,full:0,mask:'#2a2b30',acc:'#c23b32',pouch:'#2a2a2c',gun:'rifle',knee:'#4a1f1f'},
 {jk:'#5a3a35',pant:'#2b2d33',vest:'#3b2a2a',hat:'bere',cap:'#7a1f1f',beard:1,acc:'#c23b32',gun:'av'},{jk:'#2b2b30',pant:'#3a3a3f',vest:'none',hat:'kapson',cap:'#4a2020',mask:'#1c1c1f',acc:'#c23b32',gun:'pompa'}];
const me={hi:0};let G=null,state='menu',meMesh=null,foeMesh=null,bossMesh=null,ac=null,noise=null;
function sound(v,d,f){if(!ac)return;const s=ac.createBufferSource(),g=ac.createGain(),lp=ac.createBiquadFilter();s.buffer=noise;lp.type='lowpass';lp.frequency.value=f;g.gain.setValueAtTime(v,ac.currentTime);g.gain.exponentialRampToValueAtTime(.001,ac.currentTime+d);s.connect(lp).connect(g).connect(ac.destination);s.start();s.stop(ac.currentTime+d)}
function audio(){try{if(!ac){ac=new(window.AudioContext||window.webkitAudioContext)();noise=ac.createBuffer(1,ac.sampleRate,ac.sampleRate);const d=noise.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1}ac.resume()}catch(e){ac=null}}
function choose(i){me.hi=i;meMesh=model(HEROES[i][2],14);[...$('list').children].forEach((b,k)=>b.classList.toggle('sel',k==i))}
function start(){const def=HEROES[me.hi][2],gun=GUNS[def.gun||'rifle'],nm=HEROES[me.hi][0];
 foeMesh=foeMesh||foeDefs.map(d=>model(d,7));bossMesh=bossMesh||model(C[7][2],9);
 const s=spot(0,0,0,70);
 G={p:{x:s.x,z:s.z,yaw:openYaw(s.x,s.z),pitch:0,hp:100,arm:nm=='BARAN'?100:50,ph:0,amp:0,speed:nm=='ARDA'?7:5.6,heal:nm=='ZEYNEP'?70:40,med:2,ammo:gun.mag,res:gun.mag*5,cd:0,re:0},gun,foes:[],items:[],fx:[],t:0,flowT:0,hit:0,mark:0,kills:0,zone:null};
 const z=spot(0,0,0,90);G.zone={x:z.x,z:z.z,r:380};
 for(let i=0;i<14;i++){const boss=i==13,f=spot(s.x,s.z,i<3?35:70,i<3?70:230);G.foes.push({x:f.x,z:f.z,yaw:rnd(0,6.28),hp:boss?350:65,boss,mesh:boss?bossMesh:foeMesh[i%3],cd:rnd(1,2),alert:0,see:false,seeT:rnd(0,.3),ph:rnd(0,6),amp:0,turn:0})}
 for(let i=0;i<30;i++){const f=spot(0,0,0,250);G.items.push({x:f.x,z:f.z,k:i%2?'can':'mermi'})}
 state='play';$('menu').classList.remove('on');$('end').classList.remove('on');for(const b of document.querySelectorAll('.b'))b.style.display='block';release()}
function move(o,dx,dz){let ok=false;if(!blocked(o.x+dx,o.z,.35)){o.x+=dx;ok=true}if(!blocked(o.x,o.z+dz,.35)){o.z+=dz;ok=true}return ok}
const angd=(a,b)=>Math.atan2(Math.sin(a-b),Math.cos(a-b));
function hurt(d){const p=G.p;const s=Math.min(p.arm,d*.6);p.arm-=s;p.hp-=d-s;G.hit=.3}
function shoot(){const p=G.p,g=G.gun;if(p.cd>0||p.re>0)return;if(p.ammo<=0){reload();return}p.cd=g.cd;p.ammo--;sound(.35,.16,g.dmg>60?900:2600);
 let best=null,bs=1e9;for(const e of G.foes){const d=Math.hypot(e.x-p.x,e.z-p.z);if(d>g.range)continue;const a=Math.abs(angd(Math.atan2(e.x-p.x,e.z-p.z),p.yaw)),lim=d<12?.5:.22;if(a<lim&&a*40+d<bs&&sees(p.x,p.z,e.x,e.z)){bs=a*40+d;best=e}}
 let tx=p.x+Math.sin(p.yaw)*g.range*.6,tz=p.z+Math.cos(p.yaw)*g.range*.6;
 if(best){p.yaw=Math.atan2(best.x-p.x,best.z-p.z);const d=Math.hypot(best.x-p.x,best.z-p.z);tx=best.x;tz=best.z;
  if(Math.random()<clamp(1.15-d/g.range*.6,.4,.97)){best.hp-=g.dmg*(g.range<40?clamp(1.3-d/g.range,.35,1):1);best.alert=8;G.mark=.15}else{tx+=rnd(-1.5,1.5);tz+=rnd(-1.5,1.5)}}
 G.fx.push({a:[p.x+Math.sin(p.yaw)*.8-Math.cos(p.yaw)*.15,1.33,p.z+Math.cos(p.yaw)*.8+Math.sin(p.yaw)*.15],b:[tx,best?1.25:1.33,tz],t:.08,c:[1,.85,.35]});
 for(const e of G.foes)if(Math.hypot(e.x-p.x,e.z-p.z)<55)e.alert=Math.max(e.alert,6)}
function reload(){const p=G.p;if(p.re>0||p.ammo>=G.gun.mag||p.res<=0)return;p.re=G.gun.re;sound(.15,.2,700)}
function heal(){const p=G.p;if(p.med>0&&p.hp<100){p.med--;p.hp=Math.min(100,p.hp+p.heal)}}
function update(dt){const p=G.p;G.t+=dt;p.cd-=dt;G.hit=Math.max(0,G.hit-dt);G.mark-=dt;
 if(p.re>0){p.re-=dt;if(p.re<=0){const n=Math.min(G.gun.mag-p.ammo,p.res);p.ammo+=n;p.res-=n}}
 let jx=(keys.d?1:0)-(keys.a?1:0),jy=(keys.s?1:0)-(keys.w?1:0);if(L.id!==null){jx=L.dx;jy=L.dy}
 if(keys.arrowleft)p.yaw+=2*dt;if(keys.arrowright)p.yaw-=2*dt;
 const l=Math.hypot(jx,jy),s=Math.sin(p.yaw),c=Math.cos(p.yaw);if(l>.12){const k=p.speed*dt/Math.max(1,l);move(p,(s*-jy-c*jx)*k,(c*-jy+s*jx)*k)}
 p.amp+=((l>.12?Math.min(1,l):0)-p.amp)*Math.min(1,dt*10);p.ph+=dt*10*p.amp;
 if(keys[' ']||fireDown)shoot();
 G.flowT-=dt;if(G.flowT<=0){G.flowT=.5;makeFlow(p.x,p.z)}
 const z=G.zone;z.r=Math.max(45,380-Math.max(0,G.t-25)*1.15);if(Math.hypot(p.x-z.x,p.z-z.z)>z.r){p.hp-=4*dt;G.hit=Math.max(G.hit,.08)}
 for(const e of G.foes){const dx=p.x-e.x,dz=p.z-e.z,d=Math.hypot(dx,dz);e.cd-=dt;e.alert-=dt;e.seeT-=dt;
  if(e.seeT<=0){e.seeT=.25;const s0=e.see;e.see=d<60&&sees(e.x,e.z,p.x,p.z);if(e.see){if(!s0)e.cd=Math.max(e.cd,.8);e.alert=7}}
  const out=Math.hypot(e.x-z.x,e.z-z.z)>z.r;if(out)e.hp-=2*dt;
  let go=0,yaw=e.yaw;
  if(e.alert>0||out||G.t>90){if(e.see&&d<16){yaw=Math.atan2(dx,dz)}else{const k=gi(e.x,e.z);let bv=k>=0&&flow[k]>=0?flow[k]:1e9,bx=0,bz=0;
      for(const[ox,oz]of[[1,0],[-1,0],[0,1],[0,-1],[1,1],[-1,1],[1,-1],[-1,-1]]){const v=gi(e.x+ox*CS,e.z+oz*CS);if(v>=0&&flow[v]>=0&&flow[v]<bv){bv=flow[v];bx=ox;bz=oz}}
      if(bx||bz){yaw=Math.atan2(bx,bz);go=3.6}else{go=1.6}}}
  else{go=1.3;e.turn-=dt;if(e.turn<=0){e.turn=rnd(2,6);yaw=rnd(0,6.28)}}
  if(e.turn>0&&e.stuck>0){e.stuck-=dt;yaw=e.sy;go=Math.max(go,2.5)}
  if(go){const ox=e.x,oz=e.z;move(e,Math.sin(yaw)*go*dt,Math.cos(yaw)*go*dt);if(Math.hypot(e.x-ox,e.z-oz)<go*dt*.4){e.stuck=rnd(.3,.8);e.sy=yaw+rnd(1,2.5)*(Math.random()<.5?-1:1)}}
  e.yaw=e.see?Math.atan2(dx,dz):yaw;e.amp+=((go?1:0)-e.amp)*Math.min(1,dt*8);e.ph+=dt*go*2.6;
  if(e.see&&e.cd<=0){e.cd=e.boss?.45:rnd(.9,1.8);sound(clamp(.3-d/260,.03,.3),.14,1500);const hit=Math.random()<clamp(.7-d/100,.12,.6);
   G.fx.push({a:[e.x+Math.sin(e.yaw)*.8,1.35,e.z+Math.cos(e.yaw)*.8],b:[p.x+(hit?0:rnd(-2,2)),1.3,p.z+(hit?0:rnd(-2,2))],t:.08,c:[1,.4,.3]});if(hit)hurt(e.boss?10:6)}}
 const n=G.foes.length;G.foes=G.foes.filter(e=>e.hp>0);if(G.foes.length<n){G.kills+=n-G.foes.length;sound(.2,.3,400)}
 for(const f of G.fx)f.t-=dt;G.fx=G.fx.filter(f=>f.t>0).slice(-78);
 G.items=G.items.filter(it=>{if(Math.hypot(it.x-p.x,it.z-p.z)>1.3)return true;if(it.k=='can'){if(p.med>=5)return true;p.med++}else p.res+=G.gun.mag*2;sound(.12,.1,5000);return false});
 if(p.hp<=0)finish(false);else if(!G.foes.length)finish(true)}
function finish(w){state='end';for(const b of document.querySelectorAll('.b'))b.style.display='none';release();
 $('et').textContent=w?'Kadıköy güvende!':'Görev başarısız';$('ed').textContent=(w?'Tüm rakipler etkisiz. ':'Etkisiz hale geldin. ')+G.kills+' rakip · '+Math.round(G.t)+' sn';$('end').classList.add('on')}

/* ---------- kamera ve kare ---------- */
let VW,VH;function resize(){const r=Math.min(devicePixelRatio||1,1.6);VW=innerWidth;VH=innerHeight;cv.width=VW*r;cv.height=VH*r;hud.width=VW*r;hud.height=VH*r;q.setTransform(r,0,0,r,0,0)}addEventListener('resize',resize);resize();
const persp=(f,a,n,F)=>{const t=1/Math.tan(f/2);return[t/a,0,0,0,0,t,0,0,0,0,(F+n)/(n-F),-1,0,0,2*F*n/(n-F),0]};
const look=(e,t)=>{const z=nz(sub(e,t)),x=nz(cr([0,1,0],z)),y=cr(z,x);return[x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,e),-dot(y,e),-dot(z,e),1]};
const mm=(a,b)=>{const r=[];for(let c=0;c<4;c++)for(let w=0;w<4;w++){let s=0;for(let k=0;k<4;k++)s+=a[k*4+w]*b[c*4+k];r.push(s)}return r};
function put(b,x,y,z,yaw,ph=0,amp=0){gl.uniform4f(S.u('T'),x,y,z,yaw);gl.uniform2f(S.u('W'),ph,amp);gl.bindVertexArray(b.vao);gl.drawArrays(gl.TRIANGLES,0,b.n)}
function frame(t){let eye,at,fov=1.05;
 if(state=='menu'){const a=Math.sin(t*.4)*.5;const s=menuSpot;eye=[s.x+Math.sin(a)*3.1,1.45,s.z+Math.cos(a)*3.1];const rx=-Math.cos(a)*-1,rz=-Math.sin(a);at=[s.x+Math.cos(a)*.95,1.05,s.z-Math.sin(a)*.95];fov=.85}
 else{const p=G.p,s=Math.sin(p.yaw),c=Math.cos(p.yaw),rx=-c,rz=s;const wall=(x,z)=>{for(const[dx,dz]of[[0,0],[.7,0],[-.7,0],[0,.7],[0,-.7],[.5,.5],[-.5,-.5],[.5,-.5],[-.5,.5]]){const k=gi(x+dx,z+dz);if(k>=0&&tall[k]>2)return true}return false};
  let f=0;while(f<1){const g=f+.05;if(wall(p.x+(-s*4+rx*.7)*g,p.z+(-c*4+rz*.7)*g))break;f=g}f=Math.max(.08,f);
  eye=[p.x+(-s*4+rx*.7)*f,2.7+(1-f)*1.4+p.pitch*-2,p.z+(-c*4+rz*.7)*f];at=[p.x+s*7+rx*.6,1.15+p.pitch*6,p.z+c*7+rz*.6]}
 gl.viewport(0,0,cv.width,cv.height);gl.clearColor(.68,.76,.84,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.enable(gl.DEPTH_TEST);gl.disable(gl.BLEND);
 const VP=mm(persp(fov,VW/VH,.15,900),look(eye,at));gl.useProgram(S.P);gl.uniformMatrix4fv(S.u('VP'),false,VP);gl.uniform3fv(S.u('eye'),eye);gl.uniform1i(S.u('ground'),0);gl.uniform2f(S.u('half_'),HW,HH);gl.uniform1f(S.u('time'),t);gl.uniform1f(S.u('flash'),0);gl.bindTexture(gl.TEXTURE_2D,tex);
 put(WORLD,0,0,0,0);
 if(state=='menu'){put(meMesh,menuSpot.x,0,menuSpot.z,0)}
 else{const p=G.p;put(meMesh,p.x,0,p.z,p.yaw,p.ph,p.amp);
  for(const e of G.foes)if(Math.hypot(e.x-p.x,e.z-p.z)<140)put(e.mesh,e.x,0,e.z,e.yaw,e.ph,e.amp);
  for(const it of G.items)if(Math.hypot(it.x-p.x,it.z-p.z)<70)put(it.k=='can'?CAN:CEPHANE,it.x,0,it.z,t);
  if(G.fx.length){const a=new Float32Array(G.fx.length*60);let o=0;for(const f of G.fx){const d=nz(sub(f.b,f.a)),sd=mul(nz(cr(d,[0,1,0])),.025);const pts=[add(f.a,sd),sub(f.a,sd),sub(f.b,sd),add(f.a,sd),sub(f.b,sd),add(f.b,sd)];for(const v of pts){a.set([...v,0,1,0,f.c[0],f.c[1],f.c[2],5],o);o+=10}}
   gl.bindBuffer(gl.ARRAY_BUFFER,fxGL.b);gl.bufferSubData(gl.ARRAY_BUFFER,0,a);gl.uniform1f(S.u('flash'),.5);put({vao:fxGL.vao,n:G.fx.length*6},0,0,0,0);gl.uniform1f(S.u('flash'),0)}
  gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);
  put(SHADOW,p.x,0,p.z,0);for(const e of G.foes)put(SHADOW,e.x,0,e.z,0);
  const a=zoneBuf.slice(),Z=G.zone;for(let i=0;i<a.length;i+=10){a[i]=a[i]*Z.r+Z.x;a[i+1]*=40;a[i+2]=a[i+2]*Z.r+Z.z}gl.bindBuffer(gl.ARRAY_BUFFER,zoneGL.b);gl.bufferSubData(gl.ARRAY_BUFFER,0,a);put(zoneGL,0,0,0,0);gl.depthMask(true)}
 drawHud()}
function txt(s,x,y,size,c,al='left'){q.font='700 '+size+'px system-ui,sans-serif';q.textAlign=al;q.fillStyle='#000b';q.fillText(s,x+1,y+1);q.fillStyle=c||'#fff';q.fillText(s,x,y)}
function drawHud(){q.clearRect(0,0,VW,VH);if(state!='play')return;const p=G.p;
 if(G.hit>0){q.strokeStyle='rgba(230,40,30,'+Math.min(.8,G.hit*2.5)+')';q.lineWidth=26;q.strokeRect(0,0,VW,VH)}
 const bw=Math.min(240,VW*.3),bx=(VW-bw)/2;for(const[y,v,c]of[[VH-22,p.hp,'#4cd964'],[VH-34,p.arm,'#4aa8ff']]){q.fillStyle='#0009';q.fillRect(bx,y,bw,9);q.fillStyle=c;q.fillRect(bx,y,bw*clamp(v,0,100)/100,9)}
 txt(G.gun.ad+'  '+(p.re>0?'dolduruluyor…':p.ammo+' / '+p.res),VW/2,VH-44,14,'#fff','center');
 txt('KADIKÖY',14,24,16,'#ffc45c');txt('Kalan rakip: '+G.foes.length,14,44,15);txt('Sağlık paketi: '+p.med,14,63,13);
 const near=HARITA.nokta.find(n=>Math.hypot(n[1]-p.x,n[2]-p.z)<30);if(near)txt(near[0],VW/2,26,14,'#fff','center');
 const cx=VW/2,cy=VH/2-14;q.strokeStyle=G.mark>0?'#ff5040':'#fffc';q.lineWidth=2;q.beginPath();for(const[a,b]of[[1,0],[-1,0],[0,1],[0,-1]]){q.moveTo(cx+a*5,cy+b*5);q.lineTo(cx+a*12,cy+b*12)}q.stroke();
 /* küçük harita */
 const R=Math.min(62,VH*.17),mx=VW-R-12,my=R+12,view=110,k=R/view,sx=TS/(HW*2),sz=TS/(HH*2);
 q.save();q.beginPath();q.arc(mx,my,R,0,7);q.clip();q.fillStyle='#1b6a8c';q.fillRect(mx-R,my-R,2*R,2*R);q.translate(mx,my);q.rotate(p.yaw-Math.PI);q.scale(k,k);
 q.drawImage(tex2d,(p.x-view*1.5+HW)*sx,(p.z-view*1.5+HH)*sz,view*3*sx,view*3*sz,-view*1.5,-view*1.5,view*3,view*3);
 q.strokeStyle='#c78bff';q.lineWidth=3/k;q.beginPath();q.arc(G.zone.x-p.x,G.zone.z-p.z,G.zone.r,0,7);q.stroke();
 for(const e of G.foes){const d=Math.hypot(e.x-p.x,e.z-p.z);if(e.alert>0||G.foes.length<=5){const m=Math.min(1,(view-8)/d);q.fillStyle=e.boss?'#ff2d75':'#ff4a3a';q.beginPath();q.arc((e.x-p.x)*m,(e.z-p.z)*m,3.5/k,0,7);q.fill()}}
 q.restore();q.strokeStyle='#fff8';q.lineWidth=2;q.beginPath();q.arc(mx,my,R,0,7);q.stroke();q.fillStyle='#4aa8ff';q.beginPath();q.moveTo(mx,my-7);q.lineTo(mx+5,my+6);q.lineTo(mx-5,my+6);q.fill();
 const jx=L.id!==null?L.x:100,jy=L.id!==null?L.y:VH-90;q.fillStyle='#ffffff20';q.beginPath();q.arc(jx,jy,56,0,7);q.fill();q.fillStyle='#ffffff80';q.beginPath();q.arc(jx+L.dx*40,jy+L.dy*40,24,0,7);q.fill()}

/* ---------- kontroller ---------- */
const L={id:null,x:0,y:0,dx:0,dy:0},R={id:null,x:0,y:0},keys={};let fireDown=false,fireId=null;
function aim(e,s){const p=G.p;p.yaw-=(e.clientX-s.x)*.0062;p.pitch=clamp(p.pitch-(e.clientY-s.y)*.002,-.3,.3);s.x=e.clientX;s.y=e.clientY}
cv.addEventListener('pointerdown',e=>{if(state!='play')return;if(e.clientX<VW*.42&&L.id===null){Object.assign(L,{id:e.pointerId,x:e.clientX,y:e.clientY,dx:0,dy:0})}else if(R.id===null){Object.assign(R,{id:e.pointerId,x:e.clientX,y:e.clientY})}cv.setPointerCapture(e.pointerId)});
cv.addEventListener('pointermove',e=>{if(e.pointerId===L.id){let dx=(e.clientX-L.x)/48,dy=(e.clientY-L.y)/48;const l=Math.hypot(dx,dy);if(l>1){dx/=l;dy/=l}L.dx=dx;L.dy=dy}else if(e.pointerId===R.id)aim(e,R)});
const up=e=>{if(e.pointerId===L.id){L.id=null;L.dx=L.dy=0}if(e.pointerId===R.id)R.id=null};cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
const F={x:0,y:0};$('fire').addEventListener('pointerdown',e=>{fireDown=true;fireId=e.pointerId;F.x=e.clientX;F.y=e.clientY;$('fire').setPointerCapture(e.pointerId)});
$('fire').addEventListener('pointermove',e=>{if(e.pointerId===fireId&&state=='play')aim(e,F)});for(const n of['pointerup','pointercancel'])$('fire').addEventListener(n,()=>{fireDown=false;fireId=null});
$('med').addEventListener('pointerdown',()=>heal());$('rel').addEventListener('pointerdown',()=>reload());
addEventListener('keydown',e=>{keys[e.key.toLowerCase()]=true});addEventListener('keyup',e=>{keys[e.key.toLowerCase()]=false});
function release(){L.id=R.id=fireId=null;L.dx=L.dy=0;fireDown=false;for(const k in keys)keys[k]=false}
document.addEventListener('visibilitychange',release);

/* ---------- başlat ---------- */
const menuSpot=(()=>{for(let i=0;i<400;i++){const s=spot(0,0,0,120);let ok=true;for(let a=0;a<6.28;a+=.4)if(blocked(s.x+Math.sin(a)*3.6,s.z+Math.cos(a)*3.6,.4))ok=false;if(ok)return s}return spot(0,0,0,60)})();
HEROES.forEach((h,i)=>{const b=document.createElement('button');b.innerHTML='<b>'+h[0]+'</b><small>'+GUNS[h[2].gun||'rifle'].ad+'</small>';b.onclick=()=>choose(i);$('list').appendChild(b)});
choose(0);$('go').onclick=()=>{audio();start()};$('again').onclick=()=>{state='menu';$('end').classList.remove('on');$('menu').classList.add('on')};
let last=performance.now();function loop(now){const dt=Math.min(.05,(now-last)/1000);last=now;if(state=='play'&&!document.hidden)update(dt);frame(now/1000);requestAnimationFrame(loop)}requestAnimationFrame(loop);
