shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://kes.gdshaderinc"
uniform sampler2D siva:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tugla:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D kiremit:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D beton:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D siva_n:hint_normal,repeat_enable;
uniform sampler2D tugla_n:hint_normal,repeat_enable;
uniform sampler2D tabela:source_color,filter_linear_mipmap;
global uniform float islak;
global uniform float kar;
varying vec3 wp;
varying vec3 wn;
float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5);}
float lum(vec3 c){return dot(c,vec3(.33));}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);}
void fragment(){
	if(kesik(wp))discard;
	int m=int(UV.x+.5);
	vec3 n=normalize(wn),cam=CAMERA_POSITION_WORLD,v=normalize(cam-wp);
	if(dot(n,v)<0.)n=-n;
	vec3 K=COLOR.rgb,c=K;float ro=.85,me=0.,sp=.3;vec3 nm=vec3(.5,.5,1.);vec3 T=normalize(vec3(-n.z,0.,n.x)+vec3(1e-4,0.,0.));
	if(m==20){
		float a=dot(wp.xz,T.xz),fy=fract(wp.y/3.1),fx=fract(a/2.4);vec2 duv=vec2(a,-wp.y)/2.4;
		bool brick=K.r>K.b*1.55&&K.r<.8;
		if(brick){c=mix(texture(tugla,duv).rgb,K,.2)*1.15;nm=texture(tugla_n,duv).rgb;}
		else{c=K*clamp(lum(texture(siva,duv*.8).rgb)/.55,.7,1.2);nm=texture(siva_n,duv*.8).rgb;}
		if(wp.y<.5)c*=.7;
		// duvar lekeleri ve yağmur izleri
		c*=1.-.14*h(floor(vec3(a*1.3,wp.y*.25,1.)))*smoothstep(.2,1.,1.-fy);
		c*=mix(.78,1.,smoothstep(0.,1.6,wp.y));
		if(wp.y<3.){
			if(fy>.78){c=mix(vec3(.6,.1,.08),vec3(.08,.28,.42),step(.5,h(vec3(floor(a/4.8),1.,2.))));}
			else if(fract(a/4.8)>.08&&wp.y>.15&&wp.y<2.35){
				// dükkân cephesi: büyük camlı vitrin, camlı kapı ya da inik kepenk
				float dn=floor(a/4.8),dk=h(vec3(dn,5.,9.)),x=fract(a/4.8);
				if(dk<.22){c=mix(vec3(.45,.47,.48),vec3(.3,.36,.34),step(.11,dk))*(.8+.2*abs(sin(wp.y*26.)));ro=.55;me=.3;}
				else{
					// içerisi loş; camda gökyüzü ve karşı binaların yansıması
					c=vec3(.36,.32,.27)+vec3(.3,.22,.12)*smoothstep(1.5,2.35,wp.y)*step(.55,dk);
					if(wp.y<1.25&&wp.y>.55){vec2 g=vec2(floor(a/.5),floor(wp.y/.35));float u=h(vec3(g,7.));if(u>.5&&fract(a/.5)>.2&&fract(wp.y/.35)<.7)c=mix(vec3(.2,.15,.1),vec3(h(vec3(g,1.)),h(vec3(g,2.)),h(vec3(g,3.))),.35);}
					float yans=smoothstep(.55,.75,fract((a+wp.y*1.3)/3.7));
					c=mix(c,vec3(.52,.62,.74),.22+.28*smoothstep(.8,2.3,wp.y)+.14*yans);
					ro=.12;me=.08;nm=vec3(.5,.5,1.);
					if(abs(x-.3)<.008||abs(x-.62)<.008||abs(x-.82)<.008||wp.y>2.27||wp.y<.42){c=vec3(.42,.36,.3);ro=.6;me=.2;}
					if(x>.64&&x<.8&&abs(wp.y-1.1)<.03){c=vec3(.75);me=.8;ro=.2;}
				}
			}
		}else{
			if(fx>.24&&fx<.76&&fy>.28&&fy<.8){
				vec2 pn=vec2(floor(a/2.4),floor(wp.y/3.1));float r1=h(vec3(pn,3.)),r2=h(vec3(pn,11.));
				// camda gökyüzü yansıması, arkasında karanlık oda ya da perde
				c=mix(vec3(.05,.07,.1),vec3(.34,.45,.6),smoothstep(.3,.95,fy+.25*(fx-.5)+.1*r1));ro=.05;me=.8;nm=vec3(.5,.5,1.);
				if(r2>.45&&abs(fx-.5)>.26-.2*r1){c=mix(vec3(.75,.72,.66),vec3(.5,.22,.18),step(.82,r2))*(.8+.2*sin(a*38.));ro=.6;me=0.;}
				else if(r2<.18&&fy>.8-.35*r1){c=vec3(.8,.78,.72)*(.85+.15*step(.5,fract(wp.y*14.)));ro=.7;me=0.;}
				c*=1.-.55*smoothstep(.7,.8,fy);
				if(abs(fx-.5)<.018||abs(fy-.62)<.014||fx<.265||fx>.735||fy>.77){c=vec3(.82);ro=.5;me=0.;}
			}else if(fy>.21&&fy<.28&&fx>.2&&fx<.8){c=vec3(.62,.6,.56);}
		}
	}else if(m==21){
		if(K.r>K.b*1.4)c=mix(texture(kiremit,wp.xz/2.6).rgb,K,.25);else c=K*clamp(lum(texture(beton,wp.xz/3.).rgb)/.4,.6,1.3);
	}else if(m==23){c=texture(tabela,K.xy).rgb;ro=.4;}
	else if(m==3){ro=.22;me=.55;}
	else if(m==5){c=K*(.92+.16*h(floor(wp*9.)));}
	ALBEDO=(m==23)?c:pow(c,vec3(1.35))*1.12;
	if(m==20||m==21)ALBEDO=c*c*.65+c*.38;
	ROUGHNESS=ro;METALLIC=me;SPECULAR=sp;
	// yağmurda koyulaşıp parlar, karda yatay yüzeyler beyazlar
	ALBEDO*=1.-islak*.22;ROUGHNESS=mix(ROUGHNESS,ROUGHNESS*.45,islak);
	float ortu=kar*smoothstep(.55,.85,n.y)*smoothstep(.2,.45,h(floor(wp*1.6))*.35+kar*.5);
	ALBEDO=mix(ALBEDO,vec3(.78,.8,.84),ortu);ROUGHNESS=mix(ROUGHNESS,.7,ortu);METALLIC*=1.-ortu;
	if(m!=23)EMISSION=ALBEDO*.1*(1.-kar*.5);
	vec3 B=vec3(0.,1.,0.);
	if(m==20&&abs(n.y)<.5){vec3 t2=nm*2.-1.;n=normalize(n+T*t2.x*.7+B*t2.y*.7);}
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
