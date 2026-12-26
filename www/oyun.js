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
/* su: kıyı çizgisi duvar sayılır; iki yanındaki bölgeler çoğunluk oyuyla kara ya da deniz olur */
if(HARITA.kiyi.length){const sinir=new Uint8Array(GW*GH),gez=new Uint8Array(GW*GH);
 for(const l of HARITA.kiyi)for(let i=0;i<l.length-1;i++){const a=l[i],b=l[i+1],n=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1])*3)||1;for(let t=0;t<=n;t++){const k=gi(a[0]+(b[0]-a[0])*t/n,a[1]+(b[1]-a[1])*t/n);if(k>=0)sinir[k]=1}}
 const kx=k=>-HW+(k%GW+.5)*CS,kz=k=>-HH+((k/GW|0)+.5)*CS;
 for(let k0=0;k0<GW*GH;k0++){if(sinir[k0]||gez[k0])continue;const R=[k0];gez[k0]=1;for(let h=0;h<R.length;h++){const k=R[h],i=k%GW;for(const v of[i?k-1:-1,i<GW-1?k+1:-1,k-GW,k+GW])if(v>=0&&v<GW*GH&&!gez[v]&&!sinir[v]){gez[v]=1;R.push(v)}}
  const n=Math.min(R.length,81);let w=0;for(let j=0;j<n;j++){const k=R[(j+.5)*R.length/n|0];if(isWater(kx(k),kz(k)))w++}if(w*2>n)for(const k of R)water[k]=1}
 for(let k=0;k<GW*GH;k++)if(sinir[k])water[k]=isWater(kx(k),kz(k))?1:0}
/* harita dışı (ufuk): kaba deniz/kara ızgarası */
const UN=128,UY=1400,uzakSu=new Uint8Array(UN*UN);
if(HARITA.kiyi.length)for(let j=0;j<UN;j++)for(let i=0;i<UN;i++)uzakSu[j*UN+i]=isWater(((i+.5)/UN*2-1)*UY,((j+.5)/UN*2-1)*UY)?255:0;
const suMu=(x,z)=>{const k=gi(x,z);if(k>=0)return !!water[k];const i=Math.floor((x/UY+1)/2*UN),j=Math.floor((z/UY+1)/2*UN);return i>=0&&j>=0&&i<UN&&j<UN&&uzakSu[j*UN+i]>0};
/* yollar (iskele ve rıhtım) suyun üstünde yürünebilir */
for(const y of HARITA.yol)for(let i=0;i<y.p.length-1;i++){const a=y.p[i],b=y.p[i+1],n=Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1]));for(let s=0;s<=n;s++)for(const o of[[0,0],[2,0],[-2,0],[0,2],[0,-2]]){const k=gi(a[0]+(b[0]-a[0])*s/n+o[0],a[1]+(b[1]-a[1])*s/n+o[1]);if(k>=0)water[k]=0}}
for(let k=0;k<solid.length;k++)solid[k]=water[k];
const roads=HARITA.yol.filter(y=>/primary|secondary|tertiary|residential|unclassified|pedestrian|living/.test(y.t));
const segD=(x,z,a,b)=>{const dx=b[0]-a[0],dz=b[1]-a[1],t=clamp(((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz||1),0,1);return Math.hypot(x-a[0]-dx*t,z-a[1]-dz*t)};
const onRoad=p=>{for(const[x,z]of p)for(const y of roads)for(let i=0;i<y.p.length-1;i++)if(segD(x,z,y.p[i],y.p[i+1])<3.6)return true;return false};
const blds=[];HARITA.bina.forEach((b,n)=>{const cx=b.p.reduce((a,v)=>a+v[0],0)/b.p.length,cz=b.p.reduce((a,v)=>a+v[1],0)/b.p.length;
 let area=0;b.p.forEach((a,i)=>{const c=b.p[(i+1)%b.p.length];area+=a[0]*c[1]-c[0]*a[1]});if(b.p.filter(v=>water[gi(v[0],v[1])]).length*3>b.p.length||water[gi(cx,cz)])return;if(window.GODOT){if(Math.abs(area)/2>=25)blds.push({p:b.p,n,h:Math.min(b.k||2+((n*7919)%3),12)*3.1+.6});return}if(Math.abs(area)/2<70||ANIT.some(a=>a.local&&Math.hypot(cx-a.x,cz-a.z)<a.r+12))return;
 for(const k of[.76,.62]){const p=b.p.map(v=>[cx+(v[0]-cx)*k,cz+(v[1]-cz)*k]);if(!onRoad(p)){blds.push({p,n,h:Math.min(b.k||2+((n*7919)%3),6)*3.1+.6});return}}});
/* açık haritada binaları eksik ilçeler: boş cadde kenarlarına apartman dizilir */
if(blds.length<(window.GODOT?150:320)){const mrk=blds.map(b=>[b.p.reduce((a,v)=>a+v[0],0)/b.p.length,b.p.reduce((a,v)=>a+v[1],0)/b.p.length]);let n=0;
 for(const y of roads){if(y.t=='pedestrian')continue;for(let i=0;i<y.p.length-1;i++){const a=y.p[i],b=y.p[i+1],l=Math.hypot(b[0]-a[0],b[1]-a[1]);if(l<12)continue;const ux=(b[0]-a[0])/l,uz=(b[1]-a[1])/l;
  for(let d=7;d<l-5&&blds.length<520;d+=15)for(const yan of[-1,1]){n++;const o=13*yan,cx=a[0]+ux*d-uz*o,cz=a[1]+uz*d+ux*o,w=4.5+(n*37%10)/8,e=3.5+(n*53%10)/10;
   const P_=(i_,j_)=>[cx+ux*w*i_-uz*e*j_,cz+uz*w*i_+ux*e*j_],p=[P_(-1,-1),P_(1,-1),P_(1,1),P_(-1,1)],hepsi=[...p,[cx,cz],P_(0,-1),P_(0,1),P_(-1,0),P_(1,0)];
   if(hepsi.some(([x,z])=>Math.abs(x)>HARITA.w/2-4||Math.abs(z)>HARITA.h/2-4||water[gi(x,z)]||HARITA.park.some(q=>inPoly(x,z,q)))||mrk.some(m_=>Math.hypot(cx-m_[0],cz-m_[1])<13)||ANIT.some(t=>t.local&&Math.hypot(cx-t.x,cz-t.z)<t.r+14)||onRoad(hepsi))continue;
   mrk.push([cx,cz]);blds.push({p,n,h:(3+n*7919%4)*3.1+.6})}}}
 /* yolu da olmayan boş araziye site blokları */
 for(let cx=-HARITA.w/2+20;cx<HARITA.w/2-20;cx+=30)for(let cz=-HARITA.h/2+20;cz<HARITA.h/2-20&&blds.length<420;cz+=30){n++;const w=5+n*37%4,e=4+n*53%3,x0=cx+n*29%7-3,z0=cz+n*31%7-3,p=[[x0-w,z0-e],[x0+w,z0-e],[x0+w,z0+e],[x0-w,z0+e]],hepsi=[...p,[x0,z0],[x0,z0-e],[x0,z0+e],[x0-w,z0],[x0+w,z0]];
  if(hepsi.some(([x,z])=>water[gi(x,z)]||HARITA.park.some(q=>inPoly(x,z,q)))||mrk.some(q=>Math.hypot(x0-q[0],z0-q[1])<22)||ANIT.some(t=>t.local&&Math.hypot(x0-t.x,z0-t.z)<t.r+16)||onRoad(hepsi))continue;
  mrk.push([x0,z0]);blds.push({p,n,h:(4+n*7919%5)*3.1+.6})}}
for(const b of blds){const xs=b.p.map(a=>a[0]),zs=b.p.map(a=>a[1]);for(let x=Math.min(...xs);x<=Math.max(...xs)+1;x+=.5)for(let z=Math.min(...zs);z<=Math.max(...zs)+.5;z+=.5)if(inPoly(x,z,b.p)){const k=gi(x,z);if(k>=0){solid[k]=1;tall[k]=b.h}}}
/* simge yapıların içine girilmez */
for(const a of ANIT)if(a.local){const sq=a.r>30,h=sq?34:a.r*.9;for(let x=-h;x<=h;x+=.6)for(let z=-h;z<=h;z+=.6)if(sq||Math.hypot(x,z)<h){const k=gi(a.x+x,a.z+z);if(k>=0){solid[k]=1;tall[k]=28}}}
const blocked=(x,z,r=.4)=>{for(const[dx,dz]of[[0,0],[r,0],[-r,0],[0,r],[0,-r]]){const k=gi(x+dx,z+dz);if(k<0||solid[k])return true}return false};
const sees=(ax,az,bx,bz)=>{const n=Math.ceil(Math.hypot(bx-ax,bz-az));for(let i=1;i<n;i++){const k=gi(ax+(bx-ax)*i/n,az+(bz-az)*i/n);if(k>=0&&tall[k]>1.5)return false}return true};
/* en büyük yürünebilir bölge */
const comp=new Int32Array(GW*GH);let main=0;{let id=0,best=0;for(let s=0;s<solid.length;s++){if(solid[s]||comp[s])continue;const st=[s];comp[s]=++id;let n=0;while(st.length){const k=st.pop();n++;for(const v of[k-1,k+1,k-GW,k+GW])if(v>=0&&v<solid.length&&!solid[v]&&!comp[v]){comp[v]=id;st.push(v)}}if(n>best){best=n;main=id}}}
const walk=(x,z)=>{const k=gi(x,z);return k>=0&&comp[k]==main&&!blocked(x,z,.5)};
function spot(cx=0,cz=0,r0=0,r1=280){for(let t=0;t<3000;t++){const a=rnd(0,6.283),r=rnd(r0,r1),x=cx+Math.cos(a)*r,z=cz+Math.sin(a)*r;if(walk(x,z))return{x,z}}return spot(0,0,0,300)}
/* en açık yön */
function openYaw(x,z){let best=0,bd=-1;for(let a=0;a<6.28;a+=.26){let d=0;while(d<40&&!blocked(x+Math.sin(a)*d,z+Math.cos(a)*d,.8))d++;let b=0;while(b<6&&!blocked(x-Math.sin(a)*b,z-Math.cos(a)*b,.8))b++;const v=Math.min(d,20)+b*5;if(v>bd){bd=v;best=a}}return best}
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
 for(const y of HARITA.yol){path(y.p);t.strokeStyle=y.t=='busway'?'#553a36':/pedestrian|footway|steps|path/.test(y.t)?'#a2887a':'#454548';t.lineWidth=wd(y)*sx;t.stroke()}
 t.setLineDash([8,10]);t.strokeStyle='#d8d2b8';t.lineWidth=1.5;for(const y of HARITA.yol)if(/primary|secondary|tertiary/.test(y.t)){path(y.p);t.stroke()}t.setLineDash([]);
}

/* ---------- çizim ---------- */
function prog(v,f,at=['aP','aN','aC','aM']){const P=gl.createProgram();for(const[t,s]of[[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){const o=gl.createShader(t);gl.shaderSource(o,'#version 300 es\nprecision highp float;\n'+s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(o));gl.attachShader(P,o)}
 at.forEach((a,i)=>gl.bindAttribLocation(P,i,a));gl.linkProgram(P);const U={};return{P,u:k=>k in U?U[k]:(U[k]=gl.getUniformLocation(P,k))}}
const S=prog(`in vec3 aP,aN,aC;in float aM;uniform mat4 VP,M;uniform vec4 T;uniform vec2 W;uniform float Q,tilt,sc;out vec3 P,N,K,O;out float Mt;
void main(){vec3 v=aP;float mt=aM;
 if(mt>=16.&&mt<20.){mt-=16.;float s=v.x>0.?0.:3.14159;
  float k=max(0.,cos(W.x+s))*1.1*W.y;if(v.y<.5){float ry=v.y-.5;v.z+=ry*sin(k);v.y=.5+ry*cos(k);}
  float g=sin(W.x+s)*.62*W.y*smoothstep(.99,.84,aP.y);vec2 r=vec2(v.y-.95,v.z);v.y=.95+r.x*cos(g)+r.y*sin(g);v.z=r.y*cos(g)-r.x*sin(g);}
 v.y-=.93*(1.-cos(.62*abs(sin(W.x))*W.y));
 vec3 nn=aN;float aw=Q*smoothstep(.97,1.12,aP.y);{vec2 r=vec2(v.y-1.25,v.z);v.y=1.25+r.x*cos(aw)+r.y*sin(aw);v.z=r.y*cos(aw)-r.x*sin(aw);}
 if(tilt!=0.){vec2 r=vec2(v.y-1.,v.z);v.y=1.+r.x*cos(tilt)-r.y*sin(tilt);v.z=r.y*cos(tilt)+r.x*sin(tilt);vec2 m2=vec2(nn.y,nn.z);nn.y=m2.x*cos(tilt)-m2.y*sin(tilt);nn.z=m2.y*cos(tilt)+m2.x*sin(tilt);}
 v*=sc;float c=cos(T.w),s=sin(T.w);mat3 R=mat3(c,0.,-s,0.,1.,0.,s,0.,c);
 O=aP;P=(M*vec4(R*v+T.xyz,1.)).xyz;N=mat3(M)*(R*nn);K=aC;Mt=mt;gl_Position=VP*vec4(P,1.);}`,
`in vec3 P,N,K,O;in float Mt;uniform vec3 eye;uniform sampler2D ground;uniform mediump sampler2DArray doku;uniform vec2 half_;uniform float time,flash,fogK;uniform sampler2D uzak;uniform sampler2D signs;out vec4 o;
vec3 dk(float L,vec2 uv){return texture(doku,vec3(uv,L)).rgb;}
float oran(float L,vec2 uv){return dot(dk(L,uv),vec3(.33))/max(dot(textureLod(doku,vec3(.5,.5,L),9.).rgb,vec3(.33)),.05);}
float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5);}
float nse(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
void main(){int m=int(Mt+.5);vec3 n=normalize(N),v=normalize(eye-P);vec3 c=K;float sp=.04,pw=8.,al=1.;
 if(m==24){o=vec4(0.,0.,0.,.38);return;}
 if(m==26){o=vec4(1.,.62,.15,.7);return;}
 if(m==25){o=vec4(.55,.3,.9,.22);return;}
 if(m<8&&dot(n,v)<-.2)n=-n;
 if(m==23){c=texture(signs,K.xy).rgb;sp=.15;pw=20.;}
 if(m==0)c*=.85+.22*nse(O*38.)+.1*(nse(O*260.)-.5);
 if(m==1){c*=.93+.14*nse(O*90.);sp=.1;pw=18.;}
 if(m==2)c*=.85+.3*nse(O*150.);
 if(m==3){sp=.5;pw=40.;}
 if(m==4)c*=.55+.9*nse(O*vec3(420.,90.,420.));
 if(m==6){float a=nse(O*17.),b=nse(O*29.+5.);if(a>.57)c*=.55;else if(b>.62)c=mix(c,vec3(.48,.43,.3),.75);}
 if(m==7)c*=.62+.7*nse(O*vec3(30.,260.,30.));
 if(m==20){vec2 t=normalize(vec2(-n.z,n.x));float a=dot(P.xz,t),fy=fract(P.y/3.1),fx=fract(a/2.4);
  vec2 duv=vec2(a,-P.y)/2.4;
  if(K.r>K.b*1.55&&K.r<.8)c=mix(dk(3.,duv),c,.25)*1.15;else c*=pow(oran(2.,duv*.8),1.5);
  c*=.9+.14*nse(P*.45);if(P.y<.5)c*=.75;
  if(P.y<3.){if(fy>.78)c=mix(vec3(.7,.16,.12),vec3(.12,.35,.5),step(.5,h(vec3(floor(a/4.8),1.,2.))));else if(fract(a/4.8)>.08&&P.y>.15){c=vec3(.13,.18,.2)+.18*nse(vec3(a*1.3,P.y*2.,0.));sp=.4;pw=30.;}}
  else{if(fx>.24&&fx<.76&&fy>.28&&fy<.8){float lit=h(vec3(floor(a/2.4),floor(P.y/3.1),3.));c=mix(vec3(.1,.15,.2),vec3(.4,.5,.62),fy*.6+.2*lit);c=mix(c,vec3(.72,.82,.95),pow(1.-abs(dot(n,v)),2.)*.6+.12*nse(vec3(a*.35,P.y*.35,0.)));sp=.9;pw=80.;if(abs(fx-.5)<.015||abs(fy-.62)<.012)c=vec3(.85);}
   else if(fy>.22&&fy<.28&&fx>.2&&fx<.8)c*=1.3;}}
 if(m==21){if(K.r>K.b*1.4)c=mix(dk(4.,P.xz/2.6),c,.3)*1.15;else c*=oran(5.,P.xz/3.);c*=.92+.16*nse(P*.6);}
 if(m==22){vec2 uv=(P.xz+half_)/(2.*half_);bool in_=uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.;
  if(in_)c=texture(ground,uv).rgb;else c=texture(uzak,P.xz/2800.+.5).r>.5?vec3(.106,.416,.55):mix(vec3(.45,.44,.41),vec3(.3,.4,.24),step(.58,nse(P*.03)))*(.85+.3*nse(P*.2));
  bool su=c.b>c.r*1.6,cim=c.g>c.r*1.15&&!su;
  if(su){float dist=length(eye-P),det=1./(1.+dist*.012);vec2 g=vec2(0.);
   vec4 W1=vec4(.8,.6,.42,1.1),W2=vec4(-.5,.86,.93,1.7),W3=vec4(.97,-.22,1.9,2.6),W4=vec4(-.2,-.98,3.7,3.9);
   g+=W1.xy*cos(dot(P.xz,W1.xy)*W1.z+time*W1.w)*.07;g+=W2.xy*cos(dot(P.xz,W2.xy)*W2.z+time*W2.w+1.7)*.06;g+=(W3.xy*cos(dot(P.xz,W3.xy)*W3.z+time*W3.w)*.05+W4.xy*cos(dot(P.xz,W4.xy)*W4.z+time*W4.w)*.035)*det;
   g+=(vec2(nse(vec3(P.xz*1.4+time*.7,time*.3)),nse(vec3(P.zx*1.4-time*.6,time*.4)))-.5)*.3*det;
   vec3 wn=normalize(vec3(-g.x,1.,-g.y)),r=reflect(-v,wn),sun=normalize(vec3(-.45,.75,.48));
   vec3 gok=mix(vec3(.68,.76,.84),vec3(.27,.49,.79),pow(clamp(r.y,0.,1.),.55));
   float F=.03+.97*pow(1.-clamp(dot(wn,v),0.,1.),5.);
   float kiyi=0.;if(in_)for(int i=0;i<8;i++){float a=float(i)*.785;for(float d=2.5;d<8.;d+=2.5){vec3 q=texture(ground,uv+vec2(cos(a),sin(a))*d/(2.*half_)).rgb;if(!(q.b>q.r*1.6)){kiyi=max(kiyi,1.-(d-2.5)/7.5);}}}
   vec3 su3=mix(vec3(.015,.105,.16),vec3(.05,.25,.26),kiyi*.8)*(.85+.5*max(wn.x*-.45+wn.z*.48,0.)*3.+.2*nse(vec3(P.xz*.035,time*.05)));
   vec3 l=mix(su3,gok,clamp(F+.06,0.,1.))+vec3(1.,.9,.7)*(pow(max(dot(r,sun),0.),220.)*1.6+pow(max(dot(r,sun),0.),25.)*.12);
   float kop=smoothstep(.82,1.,kiyi)*smoothstep(.5,.8,nse(vec3(P.xz*1.3+vec2(sin(time*.8),cos(time*.6)),time*.5)));l=mix(l,vec3(.9,.94,.95),kop*.6);
   float fog=clamp((dist-60.)/420.,0.,.85)*fogK;l=mix(l,vec3(.68,.76,.84),fog)+flash*vec3(.6,.25,.2);o=vec4(l,1.);return;}
  float sat=abs(c.r-c.b);if(c.r<.36&&sat<.04)c*=pow(oran(0.,P.xz/3.2),1.4)*1.05;else if(cim)c*=.7+.6*nse(P*4.)+.15*(nse(P*.5)-.5);else if(c.r<.85)c=mix(c,dk(1.,P.xz/2.6)*1.1,.72);c*=.94+.12*nse(P*.35);}
 vec3 key=normalize(vec3(-.45,.75,.48));float d=max(dot(n,key),0.),amb=.5+.5*n.y;
 vec3 l=pow(c,vec3(2.2))*(vec3(1.8,1.6,1.35)*d+mix(vec3(.3,.26,.22),vec3(.5,.58,.72),amb));
 l+=sp*pow(max(dot(n,normalize(key+v)),0.),pw)*vec3(1.,.95,.85);l=l/(1.+l*.25);l=pow(l,vec3(1./2.2));
 float fog=clamp((length(eye-P)-60.)/260.,0.,.85)*fogK;l=mix(l,vec3(.68,.76,.84),fog);l+=flash*vec3(.6,.25,.2);o=vec4(l,al);}`);
const Asker=makeAsker(),IDENT=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],ILCE=HARITA.ad||'Kadıköy';
let V_=[];
function mkbuf(d,dyn){const vao=gl.createVertexArray();gl.bindVertexArray(vao);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,d,dyn?gl.DYNAMIC_DRAW:gl.STATIC_DRAW);
 [[0,3,0],[1,3,12],[2,3,24],[3,1,36]].forEach(([l,s,o])=>{gl.enableVertexAttribArray(l);gl.vertexAttribPointer(l,s,gl.FLOAT,false,40,o)});gl.bindVertexArray(null);return{vao,b,n:d.length/10}}
const vert=(a,p,n,c,m)=>a.push(p[0],p[1],p[2],n[0],n[1],n[2],c[0],c[1],c[2],m);
function earcut(p){let area=0;for(let i=0;i<p.length;i++){const a=p[i],b=p[(i+1)%p.length];area+=a[0]*b[1]-b[0]*a[1]}const idx=p.map((_,i)=>i);if(area<0)idx.reverse();const out=[];
 const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);let guard=500;
 while(idx.length>3&&guard--){let done=false;for(let i=0;i<idx.length;i++){const a=p[idx[(i+idx.length-1)%idx.length]],b=p[idx[i]],c=p[idx[(i+1)%idx.length]];if(cross(a,b,c)<=0)continue;
   if(idx.some(k=>{const q=p[k];return q!==a&&q!==b&&q!==c&&cross(a,b,q)>=0&&cross(b,c,q)>=0&&cross(c,a,q)>=0}))continue;out.push([a,b,c]);idx.splice(i,1);done=true;break}if(!done)break}
 if(idx.length==3)out.push(idx.map(k=>p[k]));return out}
const parcalar=new Map(),parca=(x,z)=>{const k=Math.floor(x/60)+","+Math.floor(z/60);let c=parcalar.get(k);if(!c)parcalar.set(k,c={P:Parca(),x:(Math.floor(x/60)+.5)*60,z:(Math.floor(z/60)+.5)*60});return c.P};
function world(){const a=[],walls=['#e2d3b5','#c98a6a','#d9b36c','#a9bcc4','#e8e2d8','#b7786a','#8fa89a','#d8c3a5','#c2c0bc'].map(col),roofs=['#a4503a','#93462f','#b0604a','#6f6a66'].map(col);
 const q4=(p0,p1,p2,p3,n,c,m)=>{for(const p of[p0,p1,p2,p0,p2,p3])vert(a,p,n,c,m)};
 q4([-900,0,-900],[900,0,-900],[900,0,900],[-900,0,900],[0,1,0],[1,1,1],22);
 for(const b of blds){const c=walls[(b.n*31)%walls.length],r=roofs[(b.n*17)%roofs.length];
  for(let i=0;i<b.p.length;i++){const s=b.p[i],e=b.p[(i+1)%b.p.length];let nx=e[1]-s[1],nz_=s[0]-e[0];const l=Math.hypot(nx,nz_)||1;nx/=l;nz_/=l;if(inPoly((s[0]+e[0])/2+nx*.2,(s[1]+e[1])/2+nz_*.2,b.p)){nx=-nx;nz_=-nz_}
   const y0=window.GODOT?3.1:0;q4([s[0],y0,s[1]],[e[0],y0,e[1]],[e[0],b.h,e[1]],[s[0],b.h,s[1]],[nx,0,nz_],c,20)}
  for(const t of earcut(b.p))for(const p of t)vert(a,[p[0],b.h,p[1]],[0,1,0],r,21)}
 /* ağaçlar (parklar) ve sokak lambaları */
 const push=(x,z)=>{for(let i=0;i<V.length;i+=10){a.push(V[i]+x,V[i+1],V[i+2]+z);for(let k=3;k<10;k++)a.push(V[i+k])}};
 N=7;SM=1;V=[];tube([[0,0,0,.18],[0,2.6,0,.12]],'#5a4030',5);for(const s of[[0,3.6,0,1.5],[.8,3,0,1],[-.6,3.1,.6,1],[0,4.4,-.3,1]])ball(s[0],s[1],s[2],s[3],s[3]*.85,s[3],'#3f7a38',5);const tree=V;
 for(const p of HARITA.park){const xs=p.map(v=>v[0]),zs=p.map(v=>v[1]);for(let i=0,n=0;i<300&&n<14;i++){const x=rnd(Math.min(...xs),Math.max(...xs)),z=rnd(Math.min(...zs),Math.max(...zs));if(inPoly(x,z,p)&&walk(x,z)){V=tree;push(x,z);const k=gi(x,z);solid[k]=1;n++}}}
 V=[];tube([[0,0,0,.07],[0,4,0,.05]],'#2c3033',3);ball(0,4.1,0,.2,.25,.2,'#ffe9a8',5);const lamp=V;let d=0;
 for(const y of HARITA.yol)if(/pedestrian|residential|secondary/.test(y.t))for(let i=0;i<y.p.length-1;i++){d+=Math.hypot(y.p[i+1][0]-y.p[i][0],y.p[i+1][1]-y.p[i][1]);if(d>38){d=0;const x=y.p[i][0]+2.6,z=y.p[i][1];if(walk(x,z)){V=lamp;push(x,z)}}}
 /* Boğa heykeli */
 const bn=HARITA.nokta.find(n=>/bo[ğg]a/i.test(n[0]));if(bn){V=[];const C='#4a3a28';box(0,.5,0,1,.5,1.6,'#9a948a',5);tube([[0,1.7,-1,.4],[0,1.75,-.3,.55],[0,1.95,.4,.68],[0,1.8,.9,.4],[0,1.5,1.3,.3],[0,1.35,1.55,.2]],C,3);for(const s of[-1,1]){tube([[s*.35,1.6,.6,.2],[s*.4,1,.7,.14]],C,3);tube([[s*.3,1.6,-.8,.22],[s*.35,1,-1,.13]],C,3);tube([[s*.15,1.6,1.35,.07],[s*.5,1.75,1.45,.05],[s*.6,2.05,1.6,.02]],'#c9b06a',3)}tube([[0,1.8,-1.1,.07],[0,1.3,-1.5,.04]],C,3);push(bn[1],bn[2]);for(let x=-1;x<=1;x++)for(let z=-1;z<=1;z++){const k=gi(bn[1]+x,bn[2]+z);if(k>=0)solid[k]=1}}
 cepheler(parca,blds);
 for(const t of ANIT)if(t.local){const P=Parca();YAPI[t.tip](P,t.x,t.z);for(let i=0;i<P.a.length;i++)a.push(P.a[i])}
 return mkbuf(new Float32Array(a))}
const disc=(r,m,y)=>{const a=[];for(let i=0;i<24;i++){const t=i/24*6.2832,u=(i+1)/24*6.2832;for(const p of[[0,y,0],[Math.cos(u)*r,y,Math.sin(u)*r],[Math.cos(t)*r,y,Math.sin(t)*r]])vert(a,p,[0,1,0],[0,0,0],m)}return mkbuf(new Float32Array(a))};
function kit(c1,c2,cross){N=8;SM=1;V=[];box(0,.3,0,.32,.2,.22,c1,5);if(cross){box(0,.3,.22,.05,.13,.01,c2,5);box(0,.3,.22,.13,.05,.01,c2,5);box(0,.51,0,.05,.01,.13,c2,5);box(0,.51,0,.13,.01,.05,c2,5)}else for(let i=-1;i<2;i++)tube([[i*.12,.5,0,.035],[i*.12,.7,0,.02]],c2,3);return mkbuf(new Float32Array(V))}
function mesh3(f){N=10;SM=1;LEG=0;V=[];f();return mkbuf(new Float32Array(V))}
const flag=(x,y,z,side)=>{const h=.34,w=.52;box(x,y,z,.012,h,w,'#e30a17',5);const c=(dz,dy,r,col,o)=>ball(x+side*o,y+dy,z+dz,.006,r,r,col,5);c(-.12*side,0,.17,'#ffffff',.012);c(-.065*side,0,.135,'#e30a17',.016);c(.11*side,0,.06,'#ffffff',.018)};
/* T625 Gökbey benzeri genel maksat helikopteri */
const HELI=mesh3(()=>{const G1='#566052',G2='#3d453b',GLS='#203848';
 tube([[0,1.5,3.6,.3],[0,1.5,3,.85],[0,1.6,1.8,1.25],[0,1.65,0,1.3],[0,1.7,-1.4,1.1],[0,1.9,-2.6,.55],[0,2.05,-5,.3],[0,2.15,-6.6,.18]],G1,5);
 tube([[0,1.85,3.05,.35],[0,2.0,2.5,.85],[0,2.05,1.7,.9]],GLS,3);tube([[0,2.85,.9,.3],[0,2.95,-.2,.6],[0,2.8,-1.6,.35]],G2,5);
 tube([[0,2.1,-6.2,.22],[0,3.5,-6.9,.1]],G1,5);box(0,2.15,-5.6,1.2,.05,.3,G2,5);
 for(const x of[-1.27,1.27]){box(x,1.5,-.2,.03,.62,.85,'#1b2126',3);flag(x*.62,2,-3.6,Math.sign(x))}
 for(const[x,z]of[[-1.1,-.9],[1.1,-.9],[0,2.4]]){tube([[x*.6,.9,z,.09],[x,.25,z,.07]],G2,5);tube([[x-.14,.22,z,.24],[x+.14,.22,z,.24]],'#141414',2)}
 tube([[0,2.9,0,.14],[0,3.4,0,.09]],'#222222',3)});
const ROTOR=mesh3(()=>{for(let i=0;i<5;i++){const a=i*1.2566;prism([0,3.4,0],[Math.sin(a)*6,3.4,Math.cos(a)*6],[0,1,0],.18,.02,.13,.012,'#24272a',3)}});
const JET=mesh3(()=>{const C1='#6d7681';tube([[0,0,7,.05],[0,0,5,.55],[0,0,2,.95],[0,0,-3,1],[0,0,-5.5,.7]],C1,5);tube([[0,.6,4,.2],[0,.95,3,.45],[0,.7,1.6,.2]],'#c9a24a',3);
 for(const s of[-1,1]){prism([s*.7,0,1],[s*4.6,0,-3],[0,1,0],1.6,.09,.5,.04,C1,5);prism([s*.6,0,-3.6],[s*2.6,0,-5.8],[0,1,0],.8,.07,.3,.04,C1,5);prism([s*.6,.3,-3.5],[s*1.5,2.3,-5.3],[1,0,0],.8,.06,.35,.04,C1,5);ball(s*.42,0,-5.7,.32,.32,.2,'#ff9a3a',5)}flag(1.02,.1,-1.5,1)});
const CHUTE=mesh3(()=>{for(let i=0;i<10;i++){const a=i*.6283,pt=(r,y)=>[Math.sin(a)*r,y,Math.cos(a)*r],nxt=(r,y)=>[Math.sin(a+.6283)*r,y,Math.cos(a+.6283)*r],c=col(i%2?'#e30a17':'#f2f2ee');
 for(const[r0,y0,r1,y1]of[[2.4,4.2,1.8,4.9],[1.8,4.9,.9,5.35],[.9,5.35,.05,5.5]])for(const v of[pt(r0,y0),nxt(r0,y0),nxt(r1,y1),pt(r0,y0),nxt(r1,y1),pt(r1,y1)])V.push(...v,...nz([v[0]*.6,1.4,v[2]*.6]),...c,5);
 tube([[...pt(2.4,4.2),.012],[0,1.5,0,.012]],'#222222',2)}});
const CRATE=mesh3(()=>{box(0,.45,0,.6,.45,.6,'#b3261e',5);for(const x of[-.4,.4])box(x,.45,0,.06,.47,.62,'#d9c27a',5);box(0,.92,0,.62,.04,.62,'#2f5d8a',5)});
const NADE=mesh3(()=>{ball(0,0,0,.09,.11,.09,'#3c4a2a',3);tube([[0,.1,0,.03],[.07,.14,0,.015]],'#9aa0a6',3)});
const BOOM=mesh3(()=>ball(0,0,0,1,1,1,'#ffaa33',26));
const gunItem={};const gunBuf=k=>gunItem[k]||(gunItem[k]=mesh3(()=>weapon(k,[0,0,-.15],[0,0,1])));
const WORLD=world(),DETAY=[...parcalar.values()].map(c=>({x:c.x,z:c.z,b:mkbuf(new Float32Array(c.P.a))})),
 UZAK=ANIT.filter(a=>!a.local).map(a=>{const P=Parca();YAPI[a.tip](P,0,0);return{a,b:mkbuf(new Float32Array(P.a))}}),HAYAT=makeHayat(),UFUK=mkbuf(new Float32Array(makeUfuk())),GOK=makeGok(),SHADOW=disc(.45,24,.02),CAN=kit('#f2f2ee','#1f9d55',true),CEPHANE=kit('#59613f','#d2a84b',false);
const tex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGB,gl.RGB,gl.UNSIGNED_BYTE,tex2d);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
{const t=gl.createTexture();gl.activeTexture(gl.TEXTURE2);gl.bindTexture(gl.TEXTURE_2D,t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGB,gl.RGB,gl.UNSIGNED_BYTE,tabelaDokusu());gl.generateMipmap(gl.TEXTURE_2D);gl.activeTexture(gl.TEXTURE0)}
{const t=gl.createTexture();gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_2D_ARRAY,t);gl.texStorage3D(gl.TEXTURE_2D_ARRAY,10,gl.RGBA8,512,512,6);
 gl.texParameteri(gl.TEXTURE_2D_ARRAY,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);const an=gl.getExtension('EXT_texture_filter_anisotropic');if(an)gl.texParameterf(gl.TEXTURE_2D_ARRAY,an.TEXTURE_MAX_ANISOTROPY_EXT,4);gl.activeTexture(gl.TEXTURE0);
 ['asfalt','kaldirim','siva','tugla','kiremit','beton'].forEach((k,i)=>{const im=new Image();im.onload=()=>{gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_2D_ARRAY,t);gl.texSubImage3D(gl.TEXTURE_2D_ARRAY,0,0,0,i,512,512,1,gl.RGBA,gl.UNSIGNED_BYTE,im);gl.generateMipmap(gl.TEXTURE_2D_ARRAY);gl.activeTexture(gl.TEXTURE0)};im.src=DOKU[k]})}
{const t=gl.createTexture();gl.activeTexture(gl.TEXTURE4);gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_ALIGNMENT,1);gl.texImage2D(gl.TEXTURE_2D,0,gl.R8,UN,UN,0,gl.RED,gl.UNSIGNED_BYTE,uzakSu);gl.pixelStorei(gl.UNPACK_ALIGNMENT,4);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);gl.activeTexture(gl.TEXTURE0)}
const zoneBuf=(()=>{const a=[];for(let i=0;i<64;i++){const t=i/64*6.2832,u=(i+1)/64*6.2832,A=[Math.cos(t),0,Math.sin(t)],B=[Math.cos(u),0,Math.sin(u)];for(const p of[A,B,[B[0],1,B[2]],A,[B[0],1,B[2]],[A[0],1,A[2]]])vert(a,p,[0,1,0],[0,0,0],25)}return new Float32Array(a)})();
const zoneGL=mkbuf(zoneBuf,true),fxGL=mkbuf(new Float32Array(10*6*80),true);

/* ---------- oyun ---------- */
const GUNS={rifle:{ad:'Piyade tüfeği',dmg:24,cd:.13,mag:30,range:90,re:1.6},sniper:{ad:'Keskin nişancı',dmg:110,cd:1.1,mag:5,range:220,re:2.4},lmg:{ad:'Ağır makineli',dmg:21,cd:.1,mag:100,range:80,re:3.5},pistol:{ad:'Tabanca',dmg:26,cd:.28,mag:15,range:50,re:1},pompa:{ad:'Pompalı',dmg:95,cd:.8,mag:6,range:32,re:2.6},av:{ad:'Çifte',dmg:110,cd:.55,mag:2,range:35,re:1.5}};
const HEROES=[['KAAN',0,'rifle','Timin lideri'],['ELİF',6,'sniper','Keskin nişancı'],['BARAN',2,'lmg','Ağır silahçı, zırhlı'],['ZEYNEP',7,'pistol','Sağlıkçı'],['ARDA',1,'rifle','Hızlı koşar'],['CEMAL',3,'pompa','Yakın dövüş'],['DENİZ',4,'av','İzci'],['YİĞİT',5,'sniper','Uzak mesafe']];
const me={hi:0};let G=null,state='menu',ac=null,noise=null,zoom=false,meAv=null,meAct={u:0,aim:0,cr:0};
function sound(v,d,f){if(!ac)return;const s=ac.createBufferSource(),g=ac.createGain(),lp=ac.createBiquadFilter();s.buffer=noise;lp.type='lowpass';lp.frequency.value=f;g.gain.setValueAtTime(v,ac.currentTime);g.gain.exponentialRampToValueAtTime(.001,ac.currentTime+d);s.connect(lp).connect(g).connect(ac.destination);s.start();s.stop(ac.currentTime+d)}
const SESBUF={},SESAD={pistol:'pistol',rifle:'rifle',lmg:'rifle',sniper:'sniper',pompa:'shotgun',av:'shotgun'};
function atis(kind,vol,frek,hiz=1){const b=SESBUF[SESAD[kind]];if(!ac||!b){sound(vol*.5,.15,frek);return}const s=ac.createBufferSource(),g=ac.createGain(),lp=ac.createBiquadFilter();s.buffer=b;s.playbackRate.value=hiz*(.95+Math.random()*.1);lp.type='lowpass';lp.frequency.value=frek;g.gain.value=vol;s.connect(lp).connect(g).connect(ac.destination);s.start()}
function sesYukle(){if(!ac)return;for(const k in SESLER){const bin=atob(SESLER[k].split(',')[1]),a=new Uint8Array(bin.length);for(let i=0;i<bin.length;i++)a[i]=bin.charCodeAt(i);ac.decodeAudioData(a.buffer,b=>SESBUF[k]=b,()=>{})}}
function audio(){try{if(!ac){ac=new(window.AudioContext||window.webkitAudioContext)();noise=ac.createBuffer(1,ac.sampleRate,ac.sampleRate);const d=noise.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;sesYukle()}ac.resume()}catch(e){ac=null}}
function choose(i){me.hi=i;meAv=Asker.load(HEROES[i][1]);[...$('list').children].forEach((b,k)=>b.classList.toggle('sel',k==i))}
const feed=t=>{G.feed.push({t,l:4});if(G.feed.length>4)G.feed.shift()};
function equip(k){const p=G.p;G.gun=GUNS[k];G.kind=k;p.ammo=G.gun.mag;p.res=G.gun.mag*(k=='pistol'?6:4);p.re=0}
function start(){const best=HEROES[me.hi][2],nm=HEROES[me.hi][0];meAct={u:0,aim:0,aimT:0,cr:0,move:0,sp:0};
 const a=rnd(0,6.28),dir={x:Math.sin(a),z:Math.cos(a)};
 G={p:{x:-dir.x*230,z:-dir.z*230,y:110,yaw:a,pitch:-.45,hp:100,arm:nm=='BARAN'?75:0,ph:0,amp:0,speed:nm=='ARDA'?6:5.2,crouch:false,heal:nm=='ZEYNEP'?70:40,med:1,nade:2,ammo:0,res:0,cd:0,re:0},best,gun:null,foes:[],items:[],fx:[],nades:[],booms:[],feed:[],dead:[],lock:null,drag:0,auto:true,t:0,clock:0,flowT:0,hit:0,mark:0,kills:0,zone:null,air:'heli',dir,crate:null,drop:0};
 equip('pistol');zoom=false;
 const z=spot(0,0,0,90);G.zone={x:z.x,z:z.z,r:380};
 for(let i=0;i<16;i++){const boss=i==15,f=spot(0,0,20,230);G.foes.push({x:f.x,z:f.z,y:rnd(55,130),yaw:rnd(0,6.28),hp:boss?380:75,boss,av:Asker.load((HEROES[me.hi][1]+1+i%7)%8),act:{u:rnd(0,1),aim:0,cr:0},cd:rnd(1,2),alert:0,see:false,seeT:rnd(0,.3),ph:rnd(0,6),amp:0,turn:0})}
 const kinds=['rifle','rifle','rifle','lmg','sniper','pompa','av',best,best];
 for(let i=0;i<34;i++){const f=spot(0,0,0,240);G.items.push({x:f.x,z:f.z,k:kinds[i%kinds.length],gun:true})}
 for(let i=0;i<44;i++){const f=spot(0,0,0,250);G.items.push({x:f.x,z:f.z,k:['can','mermi','zirh','bomba'][i%4]})}
 state='play';$('auto').classList.add('on');$('crouch').classList.remove('on');$('menu').classList.remove('on');$('end').classList.remove('on');release();buttons()}
function buttons(){const air=state=='play'&&G.air,ground=state=='play'&&!G.air;for(const b of document.querySelectorAll('.b'))b.style.display=ground?'block':'none';$('auto').style.display=ground?'block':'none';$('jump').style.display=air&&G.air!='chute'?'block':'none';if(air)$('jump').textContent=G.air=='heli'?'ATLA':'PARAŞÜT'}
function jump(){const p=G.p;if(G.air=='heli'){G.air='fall';p.pitch=-.6}else if(G.air=='fall'){G.air='chute';sound(.3,.5,500)}buttons()}
function move(o,dx,dz){let ok=false;if(!blocked(o.x+dx,o.z,.35)){o.x+=dx;ok=true}if(!blocked(o.x,o.z+dz,.35)){o.z+=dz;ok=true}return ok}
const angd=(a,b)=>Math.atan2(Math.sin(a-b),Math.cos(a-b));
function hurt(d){const p=G.p;const s=Math.min(p.arm,d*.6);p.arm-=s;p.hp-=d-s;G.hit=.3}
/* kamera: nişangah ekranın tam ortasıdır; mermi de bu ışının gösterdiği noktaya gider */
function camera(){const p=G.p,s=Math.sin(p.yaw),c=Math.cos(p.yaw),cp=Math.cos(p.pitch),d=[s*cp,Math.sin(p.pitch),c*cp],r=[-c,0,s];
 if(G.air){const back=G.air=='heli'?16:6.5,y=G.air=='heli'?112:p.y+1;return{eye:[p.x-d[0]*back,y-d[1]*back+1,p.z-d[2]*back],d,dist:back}}
 const off=zoom?.45:.62,max=zoom?1.5:3.1,piv=[p.x,1.92-.55*meAct.cr,p.z];
 const wall=(x,y,z)=>{for(const[dx,dz]of[[0,0],[.45,0],[-.45,0],[0,.45],[0,-.45]]){const k=gi(x+dx,z+dz);if(k>=0&&tall[k]>y)return true}return false};
 const at=f=>[piv[0]+r[0]*off*f-d[0]*max*f,piv[1]-d[1]*max*f,piv[2]+r[2]*off*f-d[2]*max*f];
 let f=0;while(f<1){const e=at(f+.05);if(wall(...e))break;f+=.05}const e=at(Math.min(1,Math.max(.06,f)));e[1]=Math.max(.35,e[1]);return{eye:e,d,dist:max*f}}
function aimRay(range){const{eye,d,dist}=camera(),from=Math.max(.5,dist*.8);let wall=range+dist;
 for(let t=from;t<range+dist;t+=.4){const x=eye[0]+d[0]*t,y=eye[1]+d[1]*t,z=eye[2]+d[2]*t,k=gi(x,z);if(y<0||(k>=0&&tall[k]>y&&tall[k]>1.5)){wall=t;break}}
 let best=null,bt=wall,head=false;
 for(const e of G.foes){if(e.y>0)continue;const ex=e.x-eye[0],ez=e.z-eye[2],h=Math.hypot(d[0],d[2])||1,t=(ex*d[0]+ez*d[2])/(h*h);if(t<from||t>bt+.6)continue;
  const miss=Math.abs(ex*d[2]-ez*d[0])/h,y=eye[1]+d[1]*t,help=.45+t*.008;if(miss<help&&y>-help*.5&&y<(e.boss?2.05:1.88)+help*.5){best=e;bt=t;head=miss<.2&&y>1.58&&y<1.98}}
 const t=best?bt:wall;return{e:best,head,p:[eye[0]+d[0]*t,eye[1]+d[1]*t,eye[2]+d[2]*t]}}
function shoot(){const p=G.p,g=G.gun;if(G.air||p.cd>0||p.re>0)return;if(p.ammo<=0){reload();return}p.cd=g.cd;p.ammo--;meAct.aimT=1.4;atis(G.kind,.7,16000,G.kind=='lmg'?.85:1);
 const h=aimRay(g.range),s=Math.sin(p.yaw),c=Math.cos(p.yaw),L_={pistol:.5,sniper:.98,lmg:.9,pompa:.88,av:.86,rifle:.8}[G.kind];
 const muz=[p.x-c*.12+s*L_,1.45-.5*meAct.cr+Math.sin(p.pitch)*(L_-.1),p.z+s*.12+c*L_];
 G.fx.push({a:muz,b:h.p,t:.07,c:[1,.85,.35]});G.fx.push({a:muz,b:[muz[0]+s*.28,muz[1],muz[2]+c*.28],t:.05,c:[1,.95,.6],w:.09});
 G.fx.push({a:[h.p[0],h.p[1]-.12,h.p[2]],b:[h.p[0],h.p[1]+.12,h.p[2]],t:.12,c:h.e?[1,.3,.2]:[.95,.9,.75],w:.06});
 if(h.e){const d=Math.hypot(h.e.x-p.x,h.e.z-p.z);h.e.hp-=g.dmg*(h.head?2:1)*(g.range<40?clamp(1.3-d/g.range,.35,1):1);h.e.alert=8;G.mark=.18;G.head=h.head?.6:G.head}
 p.pitch=clamp(p.pitch+(g.dmg>60?.02:.004),-.7,.5);
 for(const e of G.foes)if(Math.hypot(e.x-p.x,e.z-p.z)<55)e.alert=Math.max(e.alert,6)}
function reload(){const p=G.p;if(p.re>0||p.ammo>=G.gun.mag||p.res<=0)return;p.re=G.gun.re;sound(.15,.2,700)}
function heal(){const p=G.p;if(p.med>0&&p.hp<100){p.med--;p.hp=Math.min(100,p.hp+p.heal)}}
function grenade(){const p=G.p;if(G.air||p.nade<=0)return;p.nade--;const v=17,cp=Math.cos(p.pitch+.25);G.nades.push({x:p.x,y:1.7,z:p.z,vx:Math.sin(p.yaw)*cp*v,vy:Math.sin(p.pitch+.25)*v,vz:Math.cos(p.yaw)*cp*v,t:2.2})}
function scope(){zoom=!zoom}
function autoAim(dt){const p=G.p;G.lock=null;G.drag-=dt;if(!G.auto)return;const firing=fireDown||keys[' '],cone=firing||zoom?1.1:.45;
 let best=null,bs=1e9;for(const e of G.foes){if(e.y>0)continue;const dx=e.x-p.x,dz=e.z-p.z,d=Math.hypot(dx,dz);if(d>Math.min(G.gun.range,90))continue;const a=Math.abs(angd(Math.atan2(dx,dz),p.yaw));if(a>cone||!sees(p.x,p.z,e.x,e.z))continue;const sc=a*40+d;if(sc<bs){bs=sc;best=e}}
 if(!best)return;G.lock=best;if(G.drag>0&&!firing)return;const k=Math.min(1,dt*(firing?16:7));
 const E=camera().eye,ty=Math.atan2(best.x-E[0],best.z-E[2]),h=Math.hypot(best.x-E[0],best.z-E[2]),tp=Math.atan2((best.boss?1.35:1.25)-.3*best.act.cr-E[1],h);p.yaw+=angd(ty,p.yaw)*k;p.pitch+=(clamp(tp,-.7,.5)-p.pitch)*k}
function crouch(){if(state!='play'||G.air)return;G.p.crouch=!G.p.crouch;$('crouch').classList.toggle('on',G.p.crouch)}
function drop_(dt){const p=G.p;let jx=(keys.d?1:0)-(keys.a?1:0),jy=(keys.s?1:0)-(keys.w?1:0);if(L.id!==null){jx=L.dx;jy=L.dy}
 const s=Math.sin(p.yaw),c=Math.cos(p.yaw),mx=s*-jy-c*jx,mz=c*-jy+s*jx;
 if(G.air=='heli'){p.x+=G.dir.x*38*dt;p.z+=G.dir.z*38*dt;p.y=108;if(Math.hypot(p.x,p.z)>60&&p.x*G.dir.x+p.z*G.dir.z>0)jump();return}
 const fall=G.air=='fall',sp=fall?22:11;p.x=clamp(p.x+mx*sp*dt,-HW+8,HW-8);p.z=clamp(p.z+mz*sp*dt,-HH+8,HH-8);p.y-=(fall?24:9)*dt;
 if(fall&&p.y<55)jump();
 /* son metrelerde en yakın boş zemine süzül */
 if(p.y<22&&!walk(p.x,p.z)){if(!G.land){for(let r=1;r<90&&!G.land;r+=1.5)for(let a=0;a<6.28;a+=.3){const x=p.x+Math.sin(a)*r,z=p.z+Math.cos(a)*r;if(walk(x,z)){G.land={x,z};break}}}
  if(G.land){const k=Math.min(1,dt*9/Math.max(p.y,1)*2);p.x+=(G.land.x-p.x)*k;p.z+=(G.land.z-p.z)*k}}
 if(p.y<=0){if(!walk(p.x,p.z)){const l=G.land||spot(p.x,p.z,0,40);p.x=l.x;p.z=l.z}p.y=0;G.air=null;p.pitch=-.08;p.yaw=openYaw(p.x,p.z);feed('İndin! Silah ve zırh topla.');sound(.3,.25,300);buttons()}}
function update(dt){const p=G.p;G.clock+=dt;p.cd-=dt;G.hit=Math.max(0,G.hit-dt);G.mark-=dt;G.head-=dt;
 for(const f of G.feed)f.l-=dt;G.feed=G.feed.filter(f=>f.l>0);
 for(const f of G.fx)f.t-=dt;G.fx=G.fx.filter(f=>f.t>0).slice(-78);
 for(const e of G.foes)if(e.y>0)e.y=Math.max(0,e.y-9*dt);
 if(G.air){HAYAT.guncelle(dt,[G.p]);drop_(dt);return}
 G.t+=dt;HAYAT.guncelle(dt,[p,...G.foes]);
 if(p.re>0){p.re-=dt;if(p.re<=0){const n=Math.min(G.gun.mag-p.ammo,p.res);p.ammo+=n;p.res-=n}}
 let jx=(keys.d?1:0)-(keys.a?1:0),jy=(keys.s?1:0)-(keys.w?1:0);if(L.id!==null){jx=L.dx;jy=L.dy}
 if(keys.arrowleft)p.yaw+=2*dt;if(keys.arrowright)p.yaw-=2*dt;
 const l=Math.hypot(jx,jy),s=Math.sin(p.yaw),c=Math.cos(p.yaw);let moved=0,md=meAct.move;
 if(l>.12){const top=p.crouch?1.7:zoom?1.6:l<.75?1.8:p.speed,k=top*dt/Math.max(1,l),ox=p.x,oz=p.z;move(p,(s*-jy-c*jx)*k,(c*-jy+s*jx)*k);const mx=p.x-ox,mz=p.z-oz;moved=Math.hypot(mx,mz)/dt;if(moved>.2)md=angd(Math.atan2(mx,mz),p.yaw)}
 /* adımlar gerçek hıza bağlı: duvara dayanınca bacaklar durur */
 meAct.sp+=(moved-meAct.sp)*Math.min(1,dt*9);meAct.move=md;meAct.u+=dt*moved/Asker.stride(meAct.sp);meAct.cr+=((p.crouch?1:0)-meAct.cr)*Math.min(1,dt*7);
 meAct.aimT-=dt;meAct.aim+=((meAct.aimT>0||zoom||fireDown?1:0)-meAct.aim)*Math.min(1,dt*12);
 autoAim(dt);
 if(keys[' ']||fireDown)shoot();
 G.flowT-=dt;if(G.flowT<=0){G.flowT=.5;makeFlow(p.x,p.z)}
 const z=G.zone;z.r=Math.max(45,380-Math.max(0,G.t-30)*1.1);if(Math.hypot(p.x-z.x,p.z-z.z)>z.r){p.hp-=4*dt;G.hit=Math.max(G.hit,.08)}
 if(!G.crate&&G.t>40){const f=spot(p.x,p.z,25,70);G.crate={x:f.x,z:f.z,y:70};feed('Yardım paketi geliyor! Haritada sarı nokta.')}
 const cr_=G.crate;if(cr_&&!cr_.done){cr_.y=Math.max(0,cr_.y-6*dt);if(cr_.y==0&&Math.hypot(cr_.x-p.x,cr_.z-p.z)<1.8){cr_.done=true;equip(G.best=='pistol'?'lmg':G.best=='rifle'?'sniper':G.best);p.arm=100;p.med+=2;p.nade+=2;feed('Paket alındı: güçlü silah, tam zırh.');sound(.3,.3,4000)}}
 for(const n of G.nades){n.t-=dt;n.vy-=14*dt;const nx=n.x+n.vx*dt,nz_=n.z+n.vz*dt,k=gi(nx,nz_);if(k>=0&&tall[k]>n.y&&tall[k]>1.5){n.vx*=-.35;n.vz*=-.35}else{n.x=nx;n.z=nz_}n.y+=n.vy*dt;if(n.y<.1){n.y=.1;n.vy*=-.35;n.vx*=.6;n.vz*=.6}
  if(n.t<=0){G.booms.push({x:n.x,y:n.y,z:n.z,t:.35});sound(.8,.7,500);for(const e of G.foes){const d=Math.hypot(e.x-n.x,e.z-n.z);if(d<8&&e.y<=0){e.hp-=170*(1-d/9);e.alert=8}}const d=Math.hypot(p.x-n.x,p.z-n.z);if(d<6)hurt(60*(1-d/7))}}
 G.nades=G.nades.filter(n=>n.t>0);for(const b of G.booms)b.t-=dt;G.booms=G.booms.filter(b=>b.t>0);
 for(const e of G.foes){if(e.y>0)continue;const dx=p.x-e.x,dz=p.z-e.z,d=Math.hypot(dx,dz);e.cd-=dt;e.alert-=dt;e.seeT-=dt;
  if(e.seeT<=0){e.seeT=.25;const s0=e.see;e.see=d<55&&sees(e.x,e.z,p.x,p.z);if(e.see){if(!s0)e.cd=Math.max(e.cd,1.1);e.alert=7}}
  const out=Math.hypot(e.x-z.x,e.z-z.z)>z.r;if(out)e.hp-=2*dt;
  let go=0,yaw=e.yaw;
  if(e.alert>0||out||G.t>100){if(e.see&&d<16){yaw=Math.atan2(dx,dz)}else{const k=gi(e.x,e.z);let bv=k>=0&&flow[k]>=0?flow[k]:1e9,bx=0,bz=0;
      for(const[ox,oz]of[[1,0],[-1,0],[0,1],[0,-1],[1,1],[-1,1],[1,-1],[-1,-1]]){const v=gi(e.x+ox*CS,e.z+oz*CS);if(v>=0&&flow[v]>=0&&flow[v]<bv){bv=flow[v];bx=ox;bz=oz}}
      if(bx||bz){yaw=Math.atan2(bx,bz);go=3.6}else go=1.6}}
  else{go=1.3;e.turn-=dt;if(e.turn<=0){e.turn=rnd(2,6);yaw=rnd(0,6.28)}}
  if(e.stuck>0){e.stuck-=dt;yaw=e.sy;go=Math.max(go,2.5)}
  let moved=0;if(go){const ox=e.x,oz=e.z;move(e,Math.sin(yaw)*go*dt,Math.cos(yaw)*go*dt);moved=Math.hypot(e.x-ox,e.z-oz)/dt;if(moved<go*.4){e.stuck=rnd(.3,.8);e.sy=yaw+rnd(1,2.5)*(Math.random()<.5?-1:1)}}
  e.yaw=e.see?Math.atan2(dx,dz):yaw;{const A=e.act;A.sp=(A.sp||0)+(moved-(A.sp||0))*Math.min(1,dt*8);A.u+=dt*moved/Asker.stride(A.sp);A.move=moved>.2?angd(yaw,e.yaw):0;A.aim+=((e.see?1:0)-A.aim)*Math.min(1,dt*6);A.cr+=((e.see&&!go&&d>9?1:0)-A.cr)*Math.min(1,dt*4)}
  if(e.see&&e.cd<=0){e.cd=e.boss?.45:rnd(1,2);atis(e.boss?'lmg':'rifle',clamp(.5-d/130,.04,.45),clamp(9000-d*150,900,9000));const hit=Math.random()<clamp(.65-d/100,.1,.55)*(p.crouch?.6:1);
   G.fx.push({a:[e.x+Math.sin(e.yaw)*.8,1.35,e.z+Math.cos(e.yaw)*.8],b:[p.x+(hit?0:rnd(-2,2)),1.3-.45*meAct.cr,p.z+(hit?0:rnd(-2,2))],t:.08,c:[1,.4,.3]});if(hit)hurt(e.boss?10:6)}}
 for(const d of G.dead)d.t+=dt;G.dead=G.dead.filter(d=>d.t<20);
 G.foes=G.foes.filter(e=>{if(e.hp>0)return true;G.kills++;G.dead.push({e,t:0});feed(e.boss?'Gece Patronu etkisiz!':'Rakip etkisiz hale getirildi');sound(.2,.3,400);return false});
 G.items=G.items.filter(it=>{const d=Math.hypot(it.x-p.x,it.z-p.z);if(d>1.4)return true;
  if(it.gun){if(G.kind==it.k){p.res+=G.gun.mag;sound(.12,.1,5000);return false}if(G.kind=='pistol'){equip(it.k);feed(G.gun.ad+' alındı');return false}G.near=it;return true}
  if(it.k=='can'){if(p.med>=5)return true;p.med++}else if(it.k=='zirh'){if(p.arm>=100)return true;p.arm=Math.min(100,p.arm+50)}else if(it.k=='bomba'){if(p.nade>=5)return true;p.nade++}else p.res+=G.gun.mag*2;sound(.12,.1,5000);return false});
 if(G.near&&(Math.hypot(G.near.x-p.x,G.near.z-p.z)>1.4||!G.items.includes(G.near)))G.near=null;$('swap').style.display=G.near?'block':'none';
 if(p.hp<=0)finish(false);else if(!G.foes.length)finish(true)}
const done=()=>{try{return JSON.parse(localStorage.getItem('tamam')||'[]')}catch(e){return[]}};
function saveDone(){try{const d=done();if(!d.includes(ILCEKOD))d.push(ILCEKOD);localStorage.setItem('tamam',JSON.stringify(d))}catch(e){}}
function goDistrict(k){try{localStorage.setItem('ilce',k);localStorage.setItem('kahraman',me.hi)}catch(e){}location.reload()}
function swap(){const it=G.near;if(!it)return;const old=G.kind;equip(it.k);it.k=old;G.near=null}
function finish(w){state='end';buttons();$('swap').style.display='none';release();
 $('et').textContent=w?ILCE+' güvende!':'Görev başarısız';if(w)saveDone();$('next').style.display=w?'':'none';$('ed').textContent=(w?'Tüm rakipler etkisiz. ':'Etkisiz hale geldin. ')+G.kills+' rakip · '+Math.round(G.t)+' sn';$('end').classList.add('on')}

/* ---------- kamera ve kare ---------- */
let VW,VH;function resize(){const r=Math.min(devicePixelRatio||1,1.6);VW=innerWidth;VH=innerHeight;cv.width=VW*r;cv.height=VH*r;hud.width=VW*r;hud.height=VH*r;q.setTransform(r,0,0,r,0,0)}addEventListener('resize',resize);resize();
const persp=(f,a,n,F)=>{const t=1/Math.tan(f/2);return[t/a,0,0,0,0,t,0,0,0,0,(F+n)/(n-F),-1,0,0,2*F*n/(n-F),0]};
const look=(e,t)=>{const z=nz(sub(e,t)),x=nz(cr([0,1,0],z)),y=cr(z,x);return[x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,e),-dot(y,e),-dot(z,e),1]};
const mm=(a,b)=>{const r=[];for(let c=0;c<4;c++)for(let w=0;w<4;w++){let s=0;for(let k=0;k<4;k++)s+=a[k*4+w]*b[c*4+k];r.push(s)}return r};
function put(b,x,y,z,yaw,ph=0,amp=0,Q=0,tilt=0,sc=1){gl.uniform1f(S.u('Q'),Q);gl.uniform1f(S.u('tilt'),tilt);gl.uniform1f(S.u('sc'),sc);gl.uniform4f(S.u('T'),x,y,z,yaw);gl.uniform2f(S.u('W'),ph,amp);gl.bindVertexArray(b.vao);gl.drawArrays(gl.TRIANGLES,0,b.n)}
const FOE=[.62,.45,.45],BOSS=[.38,.34,.42],gunQ=[];
function soldier(av,act,x,y,z,yaw,VP,eye,o={}){const st={u:act.u||0,speed:act.sp||0,move:act.move||0,crouch:act.cr||0,aim:act.aim||0,pitch:o.pitch||0,t:o.t||0,mode:o.mode,weapon:o.weapon};
 const r=Asker.pose(av,st),M=Asker.matrix(x,y,z,yaw,o.tip||0);if(o.sc)for(const i of[0,1,2,4,5,6,8,9,10])M[i]*=o.sc;Asker.draw(av,r.mats,M,VP,eye,Math.hypot(x-eye[0],z-eye[2])>13,o.tint);
 if(r.gun)gunQ.push({k:o.weapon,M:mm(M,[...r.gun.r,0,...r.gun.u,0,...r.gun.d,0,...add(r.gun.o,mul(r.gun.d,.15)),1])})}
function guns(){gl.useProgram(S.P);for(const g of gunQ){gl.uniformMatrix4fv(S.u('M'),false,g.M);put(gunBuf(g.k),0,0,0,0)}gunQ.length=0;gl.uniformMatrix4fv(S.u('M'),false,IDENT)}
function frame(t){let eye,at,fov=1.05;
 if(state=='menu'){const a=Math.sin(t*.4)*.5;const s=menuSpot;eye=[s.x+Math.sin(a)*3.1,1.45,s.z+Math.cos(a)*3.1];at=[s.x+Math.cos(a)*1.3,1,s.z-Math.sin(a)*1.3];fov=.85}
 else{const c_=camera();eye=c_.eye;at=add(eye,c_.d);if(zoom&&!G.air)fov=G.kind=='sniper'?.3:.62}
 gl.viewport(0,0,cv.width,cv.height);gl.clearColor(.68,.76,.84,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.enable(gl.DEPTH_TEST);gl.disable(gl.BLEND);
 GOK(nz(sub(at,eye)),fov,VW/VH,t);
 const VP=mm(persp(fov,VW/VH,.15,900),look(eye,at));gl.useProgram(S.P);gl.uniformMatrix4fv(S.u('VP'),false,VP);gl.uniform3fv(S.u('eye'),eye);gl.uniform1i(S.u('ground'),0);gl.uniform1i(S.u('signs'),2);gl.uniform1i(S.u('doku'),3);gl.uniform1i(S.u('uzak'),4);gl.uniform1f(S.u('fogK'),1);gl.uniform2f(S.u('half_'),HW,HH);gl.uniform1f(S.u('time'),t);gl.uniform1f(S.u('flash'),0);gl.uniformMatrix4fv(S.u('M'),false,IDENT);gl.bindTexture(gl.TEXTURE_2D,tex);
 put(WORLD,0,0,0,0);
 {const f=nz([at[0]-eye[0],0,at[2]-eye[2]]),R=eye[1]>30?230:125;for(const d of DETAY){const dx=d.x-eye[0],dz=d.z-eye[2];if(Math.hypot(dx,dz)<R&&dx*f[0]+dz*f[2]>-55)put(d.b,0,0,0,0)}}
 /* uzaktaki simgeler gerçek yönlerinde görünür (uzaklık sıkıştırılmış) */
 gl.uniform1f(S.u('fogK'),.5);for(const{a,b}of UZAK){const dx=a.x-eye[0],dz=a.z-eye[2],d=Math.hypot(dx,dz)||1,m=Math.min(d,a.tip=='kopru'?800:620),sc=d>620?Math.min(1,m/d*(a.tip=='kopru'?1.3:2.2)):1;put(b,eye[0]+dx/d*m,0,eye[2]+dz/d*m,0,0,0,0,0,sc)}gl.uniform1f(S.u('fogK'),1);
 put(UFUK,0,0,0,0);HAYAT.ciz(t,eye[0],eye[2]);
 if(state=='menu'){soldier(meAv,{},menuSpot.x,0,menuSpot.z,0,VP,eye,{t,weapon:HEROES[me.hi][2]});guns()}
 else{const p=G.p,near=(o,d)=>Math.hypot(o.x-p.x,o.z-p.z)<d;
  if(G.air=='heli'){const y=Math.atan2(G.dir.x,G.dir.z);put(HELI,p.x,106,p.z,y);put(ROTOR,p.x,106,p.z,t*25)}
  else{if(!(zoom&&G.kind=='sniper')&&(G.air||camera().dist>1.1))soldier(meAv,G.air?{}:meAct,p.x,G.air?p.y:0,p.z,p.yaw,VP,eye,{t,pitch:p.pitch,mode:G.air,weapon:G.kind,tip:G.air=='fall'?-1.2:0});gl.useProgram(S.P);if(G.air=='chute')put(CHUTE,p.x,p.y,p.z,p.yaw)}
  /* atlayıştan sonra helikopter uzaklaşır, iki millî uçak üstten geçer */
  if(G.clock<22&&G.air!='heli'){const k=G.clock*38-230,y=Math.atan2(G.dir.x,G.dir.z);put(HELI,G.dir.x*k,106,G.dir.z*k,y);put(ROTOR,G.dir.x*k,106,G.dir.z*k,t*25)}
  {const c=(G.clock%45);if(c<9){const k=c*110-420,y=Math.atan2(G.dir.z,-G.dir.x);for(const o of[-14,14])put(JET,-G.dir.z*k+G.dir.x*o,135,G.dir.x*k+G.dir.z*o,y)}}
  for(const e of G.foes)if(near(e,170)){const h=Math.hypot(e.x-p.x,e.z-p.z);soldier(e.av,e.act,e.x,e.y,e.z,e.yaw,VP,eye,{t:t+e.ph,pitch:e.see?Math.atan2(G.p.crouch?-.45:0,h):0,mode:e.y>0?'chute':null,weapon:e.boss?'lmg':'rifle',tint:e.boss?BOSS:FOE,sc:e.boss?1.08:1});if(e.y>0){gl.useProgram(S.P);put(CHUTE,e.x,e.y,e.z,e.yaw)}}
  for(const d of G.dead){const e=d.e,k=Math.min(1,d.t/.65),f=k*k;soldier(e.av,{},e.x,f*.12,e.z,e.yaw,VP,eye,{tip:-1.55*f,tint:e.boss?BOSS:FOE,mode:'dead'})}
  guns();
  for(const it of G.items)if(near(it,80)){if(it.gun)put(gunBuf(it.k),it.x,.35+Math.sin(t*2)*.05,it.z,t,0,0,0,0,1.5);else if(it.k=='bomba')put(NADE,it.x,.3,it.z,t,0,0,0,0,2.2);else if(it.k=='zirh')put(CRATE,it.x,0,it.z,t,0,0,0,0,.4);else put(it.k=='can'?CAN:CEPHANE,it.x,0,it.z,t)}
  const k_=G.crate;if(k_&&!k_.done){put(CRATE,k_.x,k_.y,k_.z,0);if(k_.y>0)put(CHUTE,k_.x,k_.y,k_.z,0)}
  for(const n of G.nades)put(NADE,n.x,n.y,n.z,t*8);
  if(G.fx.length){const a=new Float32Array(G.fx.length*60);let o=0;for(const f of G.fx){const d=nz(sub(f.b,f.a)),sd=mul(nz(cr(d,nz(sub(eye,f.a)))),f.w||.018);const pts=[add(f.a,sd),sub(f.a,sd),sub(f.b,sd),add(f.a,sd),sub(f.b,sd),add(f.b,sd)];for(const v of pts){a.set([...v,0,1,0,f.c[0],f.c[1],f.c[2],5],o);o+=10}}
   gl.bindBuffer(gl.ARRAY_BUFFER,fxGL.b);gl.bufferSubData(gl.ARRAY_BUFFER,0,a);gl.uniform1f(S.u('flash'),.5);put({vao:fxGL.vao,n:G.fx.length*6},0,0,0,0);gl.uniform1f(S.u('flash'),0)}
  gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);
  if(!G.air)put(SHADOW,p.x,0,p.z,0);for(const e of G.foes)if(e.y<=0)put(SHADOW,e.x,0,e.z,0);for(const b of G.booms){gl.uniform1f(S.u('flash'),0);put(BOOM,b.x,b.y,b.z,0,0,0,0,0,(.36-b.t)*22)}
  const a=zoneBuf.slice(),Z=G.zone;for(let i=0;i<a.length;i+=10){a[i]=a[i]*Z.r+Z.x;a[i+1]*=40;a[i+2]=a[i+2]*Z.r+Z.z}gl.bindBuffer(gl.ARRAY_BUFFER,zoneGL.b);gl.bufferSubData(gl.ARRAY_BUFFER,0,a);put(zoneGL,0,0,0,0);gl.depthMask(true)}
 drawHud()}
function txt(s,x,y,size,c,al='left'){q.font='700 '+size+'px system-ui,sans-serif';q.textAlign=al;q.fillStyle='#000b';q.fillText(s,x+1,y+1);q.fillStyle=c||'#fff';q.fillText(s,x,y)}
function drawHud(){q.clearRect(0,0,VW,VH);if(state!='play')return;const p=G.p;
 if(G.hit>0){q.strokeStyle='rgba(230,40,30,'+Math.min(.8,G.hit*2.5)+')';q.lineWidth=26;q.strokeRect(0,0,VW,VH)}
 const bw=Math.min(240,VW*.3),bx=(VW-bw)/2;for(const[y,v,c]of[[VH-22,p.hp,'#4cd964'],[VH-34,p.arm,'#4aa8ff']]){q.fillStyle='#0009';q.fillRect(bx,y,bw,9);q.fillStyle=c;q.fillRect(bx,y,bw*clamp(v,0,100)/100,9)}
 txt(G.gun.ad+'  '+(p.re>0?'dolduruluyor…':p.ammo+' / '+p.res),VW/2,VH-44,14,'#fff','center');
 txt(ILCE.toLocaleUpperCase('tr'),14,24,16,'#ffc45c');txt('Kalan rakip: '+G.foes.length,14,44,15);txt('Sağlık paketi: '+p.med,14,63,13);
 const near=HARITA.nokta.find(n=>Math.hypot(n[1]-p.x,n[2]-p.z)<30);if(near)txt(near[0],VW/2,26,14,'#fff','center');
 for(const a of ANIT)if(a.local&&!G.air&&Math.hypot(a.x-p.x,a.z-p.z)<a.r+30)txt(a.ad,VW/2,44,15,'#ffc45c','center');
 const cx=VW/2,cy=VH/2;
 if(G.air){txt(G.air=='heli'?'T625 GÖKBEY · İstediğin yerde ATLA':G.air=='fall'?'Serbest düşüş · sol parmakla yönlen':'Paraşüt açık · sol parmakla yönlen',VW/2,54,15,'#ffc45c','center');txt('İrtifa '+Math.round(p.y)+' m',VW/2,74,14,'#fff','center')}
 G.feed.forEach((f,i)=>txt(f.t,14,104+i*19,13,'#ffe6b0'));if(G.head>0)txt('KAFADAN!',cx,cy-28,15,'#ff6a55','center');
 if(G.near)txt('Yerde: '+GUNS[G.near.k].ad,cx,cy+56,13,'#fff','center');
 if(zoom&&G.kind=='sniper'&&!G.air){const r=VH*.46;q.save();q.fillStyle='#000';q.beginPath();q.rect(0,0,VW,VH);q.arc(cx,cy,r,0,Math.PI*2,true);q.fill();q.strokeStyle='#000a';q.lineWidth=1;q.beginPath();q.moveTo(cx-r,cy);q.lineTo(cx+r,cy);q.moveTo(cx,cy-r);q.lineTo(cx,cy+r);q.stroke();q.restore()}
 txt('Bomba: '+p.nade,14,82,13);q.strokeStyle=G.mark>0||G.lock?'#ff5040':'#fffc';q.lineWidth=2;q.beginPath();for(const[a,b]of[[1,0],[-1,0],[0,1],[0,-1]]){q.moveTo(cx+a*5,cy+b*5);q.lineTo(cx+a*12,cy+b*12)}q.stroke();
 /* küçük harita */
 const R=Math.min(62,VH*.17),mx=VW-R-12,my=R+12,view=110,k=R/view,sx=TS/(HW*2),sz=TS/(HH*2);
 q.save();q.beginPath();q.arc(mx,my,R,0,7);q.clip();q.fillStyle='#1b6a8c';q.fillRect(mx-R,my-R,2*R,2*R);q.translate(mx,my);q.rotate(p.yaw-Math.PI);q.scale(k,k);
 q.drawImage(tex2d,(p.x-view*1.5+HW)*sx,(p.z-view*1.5+HH)*sz,view*3*sx,view*3*sz,-view*1.5,-view*1.5,view*3,view*3);
 q.strokeStyle='#c78bff';q.lineWidth=3/k;q.beginPath();q.arc(G.zone.x-p.x,G.zone.z-p.z,G.zone.r,0,7);q.stroke();
 for(const e of G.foes){const d=Math.hypot(e.x-p.x,e.z-p.z);if(e.alert>0||G.foes.length<=5){const m=Math.min(1,(view-8)/d);q.fillStyle=e.boss?'#ff2d75':'#ff4a3a';q.beginPath();q.arc((e.x-p.x)*m,(e.z-p.z)*m,3.5/k,0,7);q.fill()}}
 if(G.crate&&!G.crate.done){const dx=G.crate.x-p.x,dz=G.crate.z-p.z,m=Math.min(1,(view-8)/(Math.hypot(dx,dz)||1));q.fillStyle='#ffd21a';q.beginPath();q.arc(dx*m,dz*m,5/k,0,7);q.fill()}
 q.restore();q.strokeStyle='#fff8';q.lineWidth=2;q.beginPath();q.arc(mx,my,R,0,7);q.stroke();q.fillStyle='#4aa8ff';q.beginPath();q.moveTo(mx,my-7);q.lineTo(mx+5,my+6);q.lineTo(mx-5,my+6);q.fill();
 const jx=L.id!==null?L.x:100,jy=L.id!==null?L.y:VH-90;q.fillStyle='#ffffff20';q.beginPath();q.arc(jx,jy,56,0,7);q.fill();q.fillStyle='#ffffff80';q.beginPath();q.arc(jx+L.dx*40,jy+L.dy*40,24,0,7);q.fill()}

/* ---------- kontroller ---------- */
const L={id:null,x:0,y:0,dx:0,dy:0},R={id:null,x:0,y:0},keys={};let fireDown=false,fireId=null;
function aim(e,s){const p=G.p,k=zoom&&G.kind=='sniper'?.3:zoom?.6:1;if(Math.abs(e.clientX-s.x)+Math.abs(e.clientY-s.y)>2)G.drag=.5;p.yaw-=(e.clientX-s.x)*.0062*k;p.pitch=clamp(p.pitch-(e.clientY-s.y)*.004*k,G.air?-1.2:-.7,.5);s.x=e.clientX;s.y=e.clientY}
cv.addEventListener('pointerdown',e=>{if(state!='play')return;if(e.clientX<VW*.42&&L.id===null){Object.assign(L,{id:e.pointerId,x:e.clientX,y:e.clientY,dx:0,dy:0})}else if(R.id===null){Object.assign(R,{id:e.pointerId,x:e.clientX,y:e.clientY})}cv.setPointerCapture(e.pointerId)});
cv.addEventListener('pointermove',e=>{if(e.pointerId===L.id){let dx=(e.clientX-L.x)/48,dy=(e.clientY-L.y)/48;const l=Math.hypot(dx,dy);if(l>1){dx/=l;dy/=l}L.dx=dx;L.dy=dy}else if(e.pointerId===R.id)aim(e,R)});
const up=e=>{if(e.pointerId===L.id){L.id=null;L.dx=L.dy=0}if(e.pointerId===R.id)R.id=null};cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
const F={x:0,y:0};$('fire').addEventListener('pointerdown',e=>{fireDown=true;fireId=e.pointerId;F.x=e.clientX;F.y=e.clientY;$('fire').setPointerCapture(e.pointerId)});
$('fire').addEventListener('pointermove',e=>{if(e.pointerId===fireId&&state=='play')aim(e,F)});for(const n of['pointerup','pointercancel'])$('fire').addEventListener(n,()=>{fireDown=false;fireId=null});
$('crouch').addEventListener('pointerdown',()=>crouch());$('auto').addEventListener('pointerdown',()=>{G.auto=!G.auto;$('auto').classList.toggle('on',G.auto)});$('med').addEventListener('pointerdown',()=>heal());$('jump').addEventListener('pointerdown',()=>jump());$('nade').addEventListener('pointerdown',()=>grenade());$('scope').addEventListener('pointerdown',()=>scope());$('swap').addEventListener('pointerdown',()=>swap());$('rel').addEventListener('pointerdown',()=>reload());
addEventListener('keydown',e=>{const k=e.key.toLowerCase();keys[k]=true;if(k=='c')crouch()});addEventListener('keyup',e=>{keys[e.key.toLowerCase()]=false});
function release(){L.id=R.id=fireId=null;L.dx=L.dy=0;fireDown=false;for(const k in keys)keys[k]=false}
document.addEventListener('visibilitychange',release);

/* ---------- başlat ---------- */
const menuSpot=(()=>{for(let i=0;i<400;i++){const s=spot(0,0,0,120);let ok=true;for(let a=0;a<6.28;a+=.4)if(blocked(s.x+Math.sin(a)*3.6,s.z+Math.cos(a)*3.6,.4))ok=false;if(ok)return s}return spot(0,0,0,60)})();
HEROES.forEach((h,i)=>{const b=document.createElement('button');b.innerHTML='<b>'+h[0]+'</b><small>'+h[3]+' · '+GUNS[h[2]].ad+'</small>';b.onclick=()=>choose(i);$('list').appendChild(b)});
{const d=done(),sel=$('ilce');for(const[k,ad]of ILCELER){const o=document.createElement('option');o.value=k;o.textContent=ad+(d.includes(k)?'  ✓':'');sel.appendChild(o)}sel.value=ILCEKOD;sel.onchange=()=>goDistrict(sel.value);
 $('title').textContent='SEMT NÖBETİ · '+ILCE.toLocaleUpperCase('tr');$('prog').textContent='İstanbul: '+d.length+' / '+ILCELER.length+' ilçe güvende';document.title='Semt Nöbeti: '+ILCE;
 $('next').onclick=()=>{const i=ILCELER.findIndex(x=>x[0]==ILCEKOD),rest=[...ILCELER.slice(i+1),...ILCELER.slice(0,i)].find(x=>!done().includes(x[0]));if(rest)goDistrict(rest[0])}}
{let h=0;try{h=+localStorage.getItem('kahraman')||0}catch(e){}choose(HEROES[h]?h:0)}$('go').onclick=()=>{audio();start()};$('again').onclick=()=>{state='menu';buttons();$('end').classList.remove('on');$('menu').classList.add('on')};
let last=performance.now();function loop(now){const dt=Math.min(.05,(now-last)/1000);last=now;if(state=='play'&&!document.hidden)update(dt);frame(now/1000);requestAnimationFrame(loop)}requestAnimationFrame(loop);
