shader_type spatial;
render_mode diffuse_burley, cull_disabled;
global uniform float islak;
global uniform float kar;
uniform sampler2D zemin:filter_linear_mipmap,repeat_disable;
uniform sampler2D asfalt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D kaldirim:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asfalt_n:hint_normal,repeat_enable;
uniform sampler2D kaldirim_n:hint_normal,repeat_enable;
uniform sampler2D kiyi:filter_linear,repeat_disable;
uniform vec2 yarim;
uniform float kumsal=0.;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
float nse(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=(wp.xz+yarim)/(2.*yarim);bool ic=uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.;
	vec3 c=ic?texture(zemin,uv).rgb:vec3(.42,.41,.38)*(.85+.3*nse(wp.xz*.2));
	if(c.b>c.r*1.5)c=vec3(.62,.6,.56);
	float sat=abs(c.r-c.b),ro=.9,me=0.;bool cim=c.g>c.r*1.15,yol=c.r<.36&&sat<.05;vec3 t2=vec3(0.,0.,1.),a;
	float deniz=0.;
	if(kumsal>.5&&ic&&!yol){for(int i=0;i<8;i++){float g=float(i)*.785;vec2 d=vec2(cos(g),sin(g))/(2.*yarim);deniz=max(deniz,max(texture(kiyi,uv+d*7.).r,texture(kiyi,uv+d*15.).r*.7));}}
	if(yol){vec3 t=texture(asfalt,wp.xz/3.2).rgb;a=t*.6+c*.05;
		// ince asfalt çatlakları
		float cz=abs(nse(wp.xz*2.1+nse(wp.xz*7.)*.5)-.5);a*=1.-.3*smoothstep(.012,.003,cz)*smoothstep(.6,.74,nse(wp.xz*.17+3.));
		t2=texture(asfalt_n,wp.xz/3.2).rgb*2.-1.;ro=.75;}
	else if(deniz>.25+.2*nse(wp.xz*.3)){a=vec3(.42,.31,.17)*(.82+.3*nse(wp.xz*9.))*(.9+.2*nse(wp.xz*.6));ro=.95;a*=1.-.45*smoothstep(.8,1.,deniz);}
	else if(cim){
		// yeşil alan ve aralarındaki toprak; yağışta çamur
		float toprak=smoothstep(.42,.62,nse(wp.xz*.22)*.7+nse(wp.xz*.9)*.3);
		vec3 ot=vec3(.05,.11,.02)*(.6+.9*nse(wp.xz*5.)),tp=vec3(.17,.1,.05)*(.7+.6*nse(wp.xz*3.))+vec3(.03)*step(.82,nse(wp.xz*11.));
		a=mix(ot,tp,toprak);
		float camur=toprak*islak;a=mix(a,vec3(.06,.036,.018),camur*.85);ro=mix(ro,.18+.5*nse(wp.xz*2.2),camur);
		t2=vec3((nse(wp.xz*6.)-.5)*.7,(nse(wp.zx*6.)-.5)*.7,1.);
	}else if(c.r<.85){a=texture(kaldirim,wp.xz/2.6).rgb*.5*mix(vec3(1.),c*1.6,.3);t2=texture(kaldirim_n,wp.xz/2.6).rgb*2.-1.;}
	else a=c*c*.6;
	a*=.9+.2*nse(wp.xz*.35);
	// ıslaklık ve su birikintileri
	float su=islak*smoothstep(.7,.76,nse(wp.xz*.45+7.))*(cim?.4:1.);
	a*=1.-islak*.28-su*.2;ro=mix(ro,.42,islak*(cim?0.:1.));ro=mix(ro,.04,su);me=mix(me,.2,su);
	if(su>.3)t2=mix(t2,vec3((nse(wp.xz*9.+TIME*3.)-.5)*.08,(nse(wp.zx*9.-TIME*3.)-.5)*.08,1.),su);
	// kar: yollarda ezilmiş, sulu; diğer yerlerde kalın örtü
	float ortu=kar*(yol?.35+.4*smoothstep(.45,.75,nse(wp.xz*.8)):.8+.2*nse(wp.xz*1.4));
	a=mix(a,yol?vec3(.3,.31,.34):vec3(.74,.77,.82)*(.93+.1*nse(wp.xz*7.)),ortu);ro=mix(ro,.65,ortu);
	vec3 n=normalize(vec3(t2.x*.8,1.,-t2.y*.8));
	ALBEDO=a;ROUGHNESS=ro;METALLIC=me;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
