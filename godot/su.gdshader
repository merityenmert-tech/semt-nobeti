shader_type spatial;
render_mode cull_disabled, shadows_disabled;
global uniform float kar;
uniform sampler2D kiyi:filter_linear,repeat_disable;
uniform vec2 yarim;
uniform float dalga=1.;
uniform vec3 renk:source_color=vec3(.06,.23,.29);
uniform float kopuk=0.;
varying vec3 wp;
varying float tepe;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
float nse(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
// yön.xy, dalga sayısı, genlik
void dalgalar(vec2 p,float t,out float y,out vec2 egim){
	vec4 D[5]={vec4(.8,.6,.28,.16),vec4(-.5,.87,.55,.08),vec4(.97,-.25,.95,.045),vec4(.2,.98,1.7,.022),vec4(-.9,-.43,3.1,.01)};
	y=0.;egim=vec2(0.);
	for(int i=0;i<5;i++){float k=D[i].z,f=dot(p,D[i].xy)*k+t*sqrt(9.8*k);y+=sin(f)*D[i].w;egim+=D[i].xy*cos(f)*D[i].w*k;}
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float y;vec2 e;dalgalar(wp.xz,TIME,y,e);
	tepe=y*dalga;VERTEX.y+=tepe;wp.y+=tepe;
}
void fragment(){
	float y;vec2 e;dalgalar(wp.xz,TIME,y,e);
	float uzak=length(CAMERA_POSITION_WORLD-wp),det=1./(1.+uzak*.02);
	e*=dalga*mix(.35,1.,det);
	e+=(vec2(nse(wp.xz*1.3+TIME*.8),nse(wp.zx*1.3-TIME*.7))-.5)*.45*(.4+dalga*.6)*det;
	e+=(vec2(nse(wp.xz*4.+TIME*1.9),nse(wp.zx*4.-TIME*1.6))-.5)*.22*det;
	vec3 n=normalize(vec3(-e.x,1.,-e.y));
	vec2 uv=(wp.xz+yarim)/(2.*yarim);
	float k=0.;
	if(uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.){
		for(int i=0;i<8;i++){float g=float(i)*.785;vec2 d=vec2(cos(g),sin(g))/(2.*yarim);float r=3.+dalga*1.5;k=max(k,1.-texture(kiyi,uv+d*r).r);}
	}
	// kıyıya vuran köpük ve fırtınada kırılan dalga tepeleri
	float kp=k*smoothstep(.48,.72,nse(wp.xz*1.6+vec2(sin(TIME*1.3),cos(TIME))*(.6+dalga*.4))*.7+nse(wp.xz*5.+TIME)*.3)*clamp(.45+dalga*.4,0.,1.);
	kp=max(kp,kopuk*smoothstep(.16,.3,tepe/max(dalga,.1))*smoothstep(.45,.7,nse(wp.xz*2.2-TIME)));
	vec3 c=mix(renk,renk*1.9+vec3(0.,.04,.03),k*.6)*(.85+.3*nse(wp.xz*.03+TIME*.02));
	ALBEDO=mix(c,vec3(.8,.84,.87),kp);
	ROUGHNESS=mix(.07+clamp(dalga-1.,0.,1.)*.1,.8,kp);METALLIC=mix(.3,0.,kp);SPECULAR=.6;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
