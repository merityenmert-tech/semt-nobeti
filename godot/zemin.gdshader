shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D zemin:filter_linear_mipmap,repeat_disable;
uniform sampler2D asfalt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D kaldirim:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asfalt_n:hint_normal,repeat_enable;
uniform sampler2D kaldirim_n:hint_normal,repeat_enable;
uniform sampler2D su_harita:filter_linear,repeat_disable;
uniform vec2 yarim;
uniform float uzak_yari=1400.;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
float nse(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 uv=(wp.xz+yarim)/(2.*yarim);bool ic=uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.;
	vec3 c=ic?texture(zemin,uv).rgb:(texture(su_harita,wp.xz/(2.*uzak_yari)+.5).r>.5?vec3(.106,.416,.55):vec3(.16,.155,.14)*(.85+.3*nse(wp.xz*.2)));
	vec3 n=vec3(0.,1.,0.);float ro=.9,me=0.;
	if(c.b>c.r*1.6){
		float det=1./(1.+length(CAMERA_POSITION_WORLD-wp)*.015);vec2 g=vec2(0.);
		g+=vec2(.8,.6)*cos(dot(wp.xz,vec2(.8,.6))*.42+TIME*1.1)*.07+vec2(-.5,.86)*cos(dot(wp.xz,vec2(-.5,.86))*.93+TIME*1.7)*.06;
		g+=(vec2(.97,-.22)*cos(dot(wp.xz,vec2(.97,-.22))*1.9+TIME*2.6)*.06+(vec2(nse(wp.xz*1.4+TIME*.7),nse(wp.zx*1.4-TIME*.6))-.5)*.35)*det;
		n=normalize(vec3(-g.x,1.,-g.y));c=vec3(.012,.075,.11);ro=.07;me=.25;
	}else{
		float sat=abs(c.r-c.b);bool cim=c.g>c.r*1.15;vec3 t2=vec3(0.,0.,1.);
		if(c.r<.36&&sat<.05){vec3 a=texture(asfalt,wp.xz/3.2).rgb;c=a*.6+c*.05;t2=texture(asfalt_n,wp.xz/3.2).rgb*2.-1.;ro=.75;}
		else if(cim){c=vec3(.05,.11,.02)*(.6+.9*nse(wp.xz*4.))+vec3(.02)*nse(wp.xz*.5);}
		else if(c.r<.85){c=texture(kaldirim,wp.xz/2.6).rgb*.55*mix(vec3(1.),c*1.6,.3);t2=texture(kaldirim_n,wp.xz/2.6).rgb*2.-1.;}
		else c*=c*.6;
		c*=.9+.2*nse(wp.xz*.35);n=normalize(vec3(t2.x*.8,1.,-t2.y*.8));
	}
	ALBEDO=c;ROUGHNESS=ro;METALLIC=me;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
