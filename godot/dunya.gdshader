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
		if(wp.y<3.){
			if(fy>.78){c=mix(vec3(.6,.1,.08),vec3(.08,.28,.42),step(.5,h(vec3(floor(a/4.8),1.,2.))));}
			else if(fract(a/4.8)>.08&&wp.y>.15&&wp.y<2.35){
				// vitrin: ışıklı raflar, ürünler, doğramalar
				vec2 g=vec2(floor(a/.34),floor(wp.y/.5));float u=h(vec3(g,7.)),dk=h(vec3(floor(a/4.8),5.,9.));
				c=mix(vec3(.2,.17,.13),vec3(.13,.19,.22),step(.5,dk));
				if(wp.y<1.9&&fract(wp.y/.5)>.12&&fract(wp.y/.5)<.72&&u>.35&&fract(a/.34)>.18)c=mix(c,.25+.55*vec3(h(vec3(g,1.)),h(vec3(g,2.)),h(vec3(g,3.))),.55);
				if(fract(wp.y/.5)<.1)c=vec3(.42,.34,.24);
				ro=.12;me=.25;nm=vec3(.5,.5,1.);if(abs(fract(a/1.55)-.5)>.475||wp.y>2.27)c=vec3(.6);}
		}else{
			if(fx>.24&&fx<.76&&fy>.28&&fy<.8){
				c=vec3(.08,.11,.15)+.1*h(vec3(floor(a/2.4),floor(wp.y/3.1),3.));ro=.06;me=.75;nm=vec3(.5,.5,1.);
				if(abs(fx-.5)<.018||abs(fy-.62)<.014||fx<.265||fx>.735||fy>.77){c=vec3(.8);ro=.5;me=0.;}
			}else if(fy>.21&&fy<.28&&fx>.2&&fx<.8){c=vec3(.62,.6,.56);}
		}
	}else if(m==21){
		if(K.r>K.b*1.4)c=mix(texture(kiremit,wp.xz/2.6).rgb,K,.25);else c=K*clamp(lum(texture(beton,wp.xz/3.).rgb)/.4,.6,1.3);
	}else if(m==23){c=texture(tabela,K.xy).rgb;ro=.4;}
	else if(m==3){ro=.22;me=.55;}
	else if(m==5){c=K*(.92+.16*h(floor(wp*9.)));}
	ALBEDO=(m==23)?c:pow(c,vec3(1.6))*1.15;
	if(m==20||m==21)ALBEDO=c*c*1.1+c*.05;
	ROUGHNESS=ro;METALLIC=me;SPECULAR=sp;
	// yağmurda koyulaşıp parlar, karda yatay yüzeyler beyazlar
	ALBEDO*=1.-islak*.22;ROUGHNESS=mix(ROUGHNESS,ROUGHNESS*.45,islak);
	float ortu=kar*smoothstep(.55,.85,n.y)*smoothstep(.2,.45,h(floor(wp*1.6))*.35+kar*.5);
	ALBEDO=mix(ALBEDO,vec3(.78,.8,.84),ortu);ROUGHNESS=mix(ROUGHNESS,.7,ortu);METALLIC*=1.-ortu;
	vec3 B=vec3(0.,1.,0.);
	if(m==20&&abs(n.y)<.5){vec3 t2=nm*2.-1.;n=normalize(n+T*t2.x*.7+B*t2.y*.7);}
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
