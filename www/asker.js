'use strict';
/* Gerçek asker modelleri: iskeletli çizim, hareket kaydı karışımı, silah tutuşu.
   Modeller ve hareketler: Microsoft Rocketbox (MIT). */
function makeAsker(){
const bytes=s=>{const b=atob(s),a=new Uint8Array(b.length);for(let i=0;i<b.length;i++)a[i]=b.charCodeAt(i);return a.buffer};
const NB=BONES.length,bi=n=>BONES.indexOf(n);
const qm=(a,b)=>[a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1],a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0],a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3],a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]];
const qc=a=>[-a[0],-a[1],-a[2],a[3]];
const qn=a=>{const l=Math.hypot(...a)||1;return[a[0]/l,a[1]/l,a[2]/l,a[3]/l]};
const qr=(q,v)=>{const[x,y,z,w]=q,tx=2*(y*v[2]-z*v[1]),ty=2*(z*v[0]-x*v[2]),tz=2*(x*v[1]-y*v[0]);return[v[0]+w*tx+y*tz-z*ty,v[1]+w*ty+z*tx-x*tz,v[2]+w*tz+x*ty-y*tx]};
const qa=(ax,a)=>{const s=Math.sin(a/2);return[ax[0]*s,ax[1]*s,ax[2]*s,Math.cos(a/2)]};
const mix=(a,b,t)=>{const s=a[0]*b[0]+a[1]*b[1]+a[2]*b[2]+a[3]*b[3]<0?-1:1;return qn([a[0]+(b[0]*s-a[0])*t,a[1]+(b[1]*s-a[1])*t,a[2]+(b[2]*s-a[2])*t,a[3]+(b[3]*s-a[3])*t])};
const V=(a,b,s=1)=>[a[0]+b[0]*s,a[1]+b[1]*s,a[2]+b[2]*s],D=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],dt_=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],X=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],N_=a=>{const l=Math.hypot(...a)||1;return[a[0]/l,a[1]/l,a[2]/l]},L3=(a,b,t)=>V(a,D(b,a),t);
const fromTo=(a,b)=>{a=N_(a);b=N_(b);const c=X(a,b),d=dt_(a,b);return d<-.999?[0,1,0,0]:qn([c[0],c[1],c[2],1+d])};
const C={};for(const k in CLIPS){const c=CLIPS[k],q=new Int16Array(bytes(c.q));C[k]={n:c.n,T:c.T,speed:c.speed,p:c.p,q,stride:c.speed*c.T}}
function sample(c,u,i){const f=((u%1)+1)%1*(c.n-1),a=Math.floor(f),b=Math.min(c.n-1,a+1),t=f-a,q=c.q,ka=(a*NB+i)*4,kb=(b*NB+i)*4;return mix([q[ka]/32767,q[ka+1]/32767,q[ka+2]/32767,q[ka+3]/32767],[q[kb]/32767,q[kb+1]/32767,q[kb+2]/32767,q[kb+3]/32767],t)}
const samplePos=(c,u)=>{const f=((u%1)+1)%1*(c.n-1),a=Math.floor(f),b=Math.min(c.n-1,a+1);return L3(c.p[a],c.p[b],f-a)};
/* koşu döngüsünü yürüyüşle aynı adıma hizala */
const TH=[bi('L Thigh'),bi('R Thigh')];let runOff=0;{let best=1e9;for(let o=0;o<1;o+=.04){let e=0;for(let u=0;u<1;u+=.1)for(const i of TH){const a=sample(C.walk,u,i),b=sample(C.run,u+o,i);e+=1-Math.abs(a[0]*b[0]+a[1]*b[1]+a[2]*b[2]+a[3]*b[3])}if(e<best){best=e;runOff=o}}}
const LEGS=['L Thigh','L Calf','L Foot','R Thigh','R Calf','R Foot'].map(bi);
const mean={};for(const i of LEGS){let m=sample(C.walk,0,i);for(let k=1;k<12;k++)m=mix(m,sample(C.walk,k/12,i),1/(k+1));mean[i]=m}
const sub_=[];for(let i=0;i<NB;i++){sub_[i]=[i];for(let j=i+1;j<NB;j++)if(sub_[i].includes(PARENT[j]))sub_[i].push(j)}
const idleY=C.idle.p.reduce((a,p)=>a+p[1],0)/C.idle.n;

const P=prog(`in vec3 aP,aN;in vec2 aU;in vec4 aJ,aW;uniform mat4 VP,M;uniform vec4 B[${NB*3}];out vec3 P,N;out vec2 U;
void main(){vec4 r0=vec4(0.),r1=vec4(0.),r2=vec4(0.);for(int i=0;i<4;i++){int k=int(aJ[i])*3;float w=aW[i];r0+=B[k]*w;r1+=B[k+1]*w;r2+=B[k+2]*w;}
 vec4 v=vec4(aP,1.);vec3 p=vec3(dot(r0,v),dot(r1,v),dot(r2,v)),n=vec3(dot(r0.xyz,aN),dot(r1.xyz,aN),dot(r2.xyz,aN));
 vec4 w=M*vec4(p,1.);P=w.xyz;N=mat3(M)*n;U=aU;gl_Position=VP*w;}`,
`in vec3 P,N;in vec2 U;uniform sampler2D tex;uniform vec3 eye,tint;out vec4 o;
void main(){vec3 c=texture(tex,U).rgb;bool face=U.x>.5&&U.y<.5;if(!face)c*=tint;
 vec3 n=normalize(N),v=normalize(eye-P),key=normalize(vec3(-.45,.75,.48));float d=max(dot(n,key),0.),amb=.5+.5*n.y,rim=pow(1.-max(dot(n,v),0.),3.);
 vec3 l=pow(c,vec3(2.2))*(vec3(1.9,1.7,1.45)*d+mix(vec3(.4,.34,.28),vec3(.62,.7,.86),amb));
 l+=.05*pow(max(dot(n,normalize(key+v)),0.),22.)+rim*amb*vec3(.035,.045,.06);l=l/(1.+l*.25);l=pow(l,vec3(1./2.2));
 float fog=clamp((length(eye-P)-60.)/260.,0.,.85);o=vec4(mix(l,vec3(.68,.76,.84),fog),1.);}`,['aP','aN','aU','aJ','aW']);

const cache=[];
function load(k){if(cache[k])return cache[k];const a=AV[k],vao=gl.createVertexArray();gl.bindVertexArray(vao);
 const at=(loc,data,size,type,norm)=>{const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,data,gl.STATIC_DRAW);gl.enableVertexAttribArray(loc);gl.vertexAttribPointer(loc,size,type,norm,0,0)};
 at(0,bytes(a.p),3,gl.FLOAT,false);at(1,bytes(a.n),3,gl.BYTE,true);at(2,bytes(a.uv),2,gl.UNSIGNED_SHORT,true);at(3,bytes(a.j),4,gl.UNSIGNED_BYTE,false);at(4,bytes(a.w),4,gl.UNSIGNED_BYTE,true);
 gl.bindVertexArray(null);const ib=d=>{const b=gl.createBuffer(),x=new Uint16Array(bytes(d));gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,b);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,x,gl.STATIC_DRAW);return{b,n:x.length}};
 const tex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGB,1,1,0,gl.RGB,gl.UNSIGNED_BYTE,new Uint8Array([80,85,60]));
 const av={vao,tex,near:ib(a.i),far:ib(a.l),ib:a.ib,off:a.off,ready:false};const im=new Image();im.onload=()=>{gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGB,gl.RGB,gl.UNSIGNED_BYTE,im);gl.generateMipmap(gl.TEXTURE_2D);av.ready=true};im.src=a.tex;
 return cache[k]=av}

/* st: {u,speed,move,crouch,aim,pitch,t,mode,weapon} ; sonuç: kemik matrisleri + silahın yeri (model uzayı) */
function pose(av,st){
 const sp=st.speed||0,m=clamp(sp/1.2,0,1),wr=clamp((sp-1.8)/2.4,0,1),cr_=st.crouch||0,t=st.t||0,lq=new Array(NB),air=st.mode=='fall'||st.mode=='chute';
 let back=false,legs=0;if(m>.05){legs=st.move||0;if(Math.abs(legs)>1.85){back=true;legs-=Math.sign(legs)*Math.PI}legs=clamp(legs,-1.1,1.1)*(1-cr_*.3)}
 const u=back?-st.u:st.u,iu=t/C.idle.T,cu=t/C.crouch.T;
 for(let i=0;i<NB;i++){let q=sample(C.idle,iu,i);if(m>0){const w=sample(C.walk,u,i);q=mix(q,wr>0?mix(w,sample(C.run,u+runOff,i),wr):w,m)}
  if(cr_>0){let k=sample(C.crouch,cu,i);if(m>0&&LEGS.includes(i))k=mix(k,qm(k,qm(qc(mean[i]),sample(C.walk,u,i))),m*.8);q=mix(q,k,cr_)}lq[i]=q}
 let pp=samplePos(C.idle,iu);if(m>0)pp=L3(pp,L3(samplePos(C.walk,u),samplePos(C.run,u+runOff),wr),m);if(cr_>0){const c=samplePos(C.crouch,cu);c[1]+=m*(.04+.025*Math.cos(u*12.566));pp=L3(pp,c,cr_)}
 const scale=av.off[0][1]/idleY;pp=[pp[0]*scale,pp[1]*scale,pp[2]*scale];
 const aimW=st.aim||0,pitch=clamp(st.pitch||0,-.8,.6),extra={};
 const armed=st.mode!='dead'&&!air&&st.weapon;
 if(legs){extra[0]=qa([0,1,0],legs);extra[bi('Spine')]=qa([0,1,0],-legs)}
 if(armed){const s1=bi('Spine1'),s2=bi('Spine2');extra[s1]=qa([1,0,0],-pitch*.75*(.3+.7*aimW));extra[s2]=qa([0,1,0],-.28*aimW-.08);extra[bi('Head')]=qa([0,1,0],.22*aimW)}
 const gq=new Array(NB),gp=new Array(NB);
 for(let i=0;i<NB;i++){const p=PARENT[i];if(p<0){gq[i]=lq[i];gp[i]=pp}else{gq[i]=qm(gq[p],lq[i]);gp[i]=V(gp[p],qr(gq[p],av.off[i]))}if(extra[i])gq[i]=qm(extra[i],gq[i])}
 const turn=(i,r)=>{const o=gp[i];for(const j of sub_[i]){gq[j]=qm(r,gq[j]);if(j!=i)gp[j]=V(o,qr(r,D(gp[j],o)))}};
 const ik=(s,target,pole)=>{const U=bi(s+' UpperArm'),F=bi(s+' Forearm'),H=bi(s+' Hand'),a=Math.hypot(...D(gp[F],gp[U])),b=Math.hypot(...D(gp[H],gp[F])),S=gp[U];let d=D(target,S),l=Math.hypot(...d);const dir=N_(d);l=clamp(l,.08,(a+b)*.998);
  const cs=clamp((a*a+l*l-b*b)/(2*a*l),-1,1),sn=Math.sqrt(1-cs*cs),pe=N_(V(pole,dir,-dt_(pole,dir))),el=V(V(S,dir,a*cs),pe,a*sn);
  turn(U,fromTo(D(gp[F],S),D(el,S)));turn(F,fromTo(D(gp[H],gp[F]),D(V(S,dir,l),gp[F])))};
 const hand=(s,fingers,side,palm,curl,index)=>{const H=bi(s+' Hand'),f2=bi(s+' Finger2'),f1=bi(s+' Finger1'),f4=bi(s+' Finger4');
  turn(H,fromTo(D(gp[f2],gp[H]),fingers));const ax=N_(fingers),proj=v=>N_(V(v,ax,-dt_(v,ax))),cur=proj(D(gp[f1],gp[f4])),des=proj(side),ang=Math.atan2(dt_(X(cur,des),ax),dt_(cur,des));turn(H,qa(ax,ang));
  for(let f=1;f<5;f++){const a=bi(s+' Finger'+f),b=bi(s+' Finger'+f+'1'),k=f==1&&index?.35:1,axis=N_(X(D(gp[b],gp[a]),palm));turn(a,qa(axis,curl*k*.85));turn(b,qa(axis,curl*k*1.05))}
  const t0=bi(s+' Finger0'),t1=bi(s+' Finger01');turn(t0,fromTo(D(gp[t1],gp[t0]),V(V(fingers,side,.5),palm,.35)))};
 let gun=null;
 if(armed){const RU=gp[bi('R UpperArm')],LU=gp[bi('L UpperArm')],pist=st.weapon=='pistol';
  const aimD=[0,Math.sin(pitch),Math.cos(pitch)],lowD=N_(pist?[.05,-.8,.6]:[.55,-.5,.68]);
  const dir=N_(L3(lowD,aimD,aimW));
  const aimG=pist?V(V(L3(RU,LU,.45),aimD,.46),[0,-.03,0]):V(V(RU,[.1,-.075,0]),aimD,.24);
  const lowG=pist?V(RU,[.05,-.36,.24]):V(RU,[.1,-.27,.17]);
  const G=L3(lowG,aimG,aimW),up=N_(V([0,1,0],dir,-dir[1])),left=N_(X(up,dir));
  const R_=V(V(V(G,dir,-.065),up,-.035),left,-.035);
  ik('R',R_,[-.6,-1,-.2]);hand('R',N_(V(V(dir,left,.45),up,-.12)),up,left,pist?1.25:1.15,true);
  if(pist){ik('L',V(V(V(G,dir,-.07),up,-.075),left,.05),[.7,-1,-.1]);hand('L',N_(V(V(dir,left,-.8),up,.1)),up,N_(V([-left[0],-left[1],-left[2]],up,.3)),1.1)}
  else{const fz=st.weapon=='sniper'?.25:.27;ik('L',V(V(V(G,dir,fz-.05),up,-.055),left,.065),[.8,-.9,.1]);hand('L',N_(V(V([-left[0],-left[1],-left[2]],dir,.55),up,.15)),dir,up,.85)}
  gun={o:G,d:dir,u:up,r:X(up,dir)}}
 else if(air){const chute=st.mode=='chute';for(const[s,x]of[['L',1],['R',-1]]){const S=gp[bi(s+' UpperArm')];ik(s,V(S,chute?[x*.1,.38,.08]:[x*.42,.12,.22]),[x,-.4,-.5]);const th=bi(s+' Thigh'),ca=bi(s+' Calf');turn(th,qa([1,0,0],chute?-.25:.2));turn(ca,qa([1,0,0],chute?.5:.95));turn(th,qa([0,0,1],x*(chute?.05:.22)))}}
 const mats=new Float32Array(NB*12);
 for(let i=0;i<NB;i++){const[x,y,z,w]=gq[i],B=av.ib[i],R=[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)];
  for(let r=0;r<3;r++){const a=R[r*3],b=R[r*3+1],c=R[r*3+2],o=i*12+r*4;mats[o]=a*B[0]+b*B[4]+c*B[8];mats[o+1]=a*B[1]+b*B[5]+c*B[9];mats[o+2]=a*B[2]+b*B[6]+c*B[10];mats[o+3]=a*B[3]+b*B[7]+c*B[11]+gp[i][r]}}
 return{mats,gun}}
/* model matrisi: yön, konum, (düşme için) geriye yatma */
function matrix(x,y,z,yaw,tip=0){const c=Math.cos(yaw),s=Math.sin(yaw),a=Math.cos(tip),b=Math.sin(tip);return[c,0,-s,0, s*b,a,c*b,0, s*a,-b,c*a,0, x,y,z,1]}
function draw(av,mats,M,VP,eye,far,tint){gl.useProgram(P.P);gl.uniformMatrix4fv(P.u('VP'),false,VP);gl.uniformMatrix4fv(P.u('M'),false,M);gl.uniform4fv(P.u('B'),mats);gl.uniform3fv(P.u('eye'),eye);gl.uniform3fv(P.u('tint'),tint||[1,1,1]);
 gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,av.tex);gl.uniform1i(P.u('tex'),1);gl.activeTexture(gl.TEXTURE0);
 gl.bindVertexArray(av.vao);const e=far?av.far:av.near;gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,e.b);gl.drawElements(gl.TRIANGLES,e.n,gl.UNSIGNED_SHORT,0);gl.bindVertexArray(null)}
return{load,pose,matrix,draw,stride:(sp)=>{const w=clamp((sp-1.8)/2.4,0,1);return C.walk.stride+(C.run.stride-C.walk.stride)*w}}}
