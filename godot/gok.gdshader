// bulutlu gökyüzü ve güneş
shader_type sky;
uniform vec3 ust:source_color; uniform vec3 ufuk:source_color; uniform float bulut=0.45;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float t=0.,a=.5;for(int i=0;i<5;i++){t+=a*n(p);p=p*2.03+7.1;a*=.5;}return t;}
void sky(){
	float y=EYEDIR.y;
	vec3 c=mix(ufuk,ust,pow(clamp(y,0.,1.),.55));
	float s=LIGHT0_ENABLED?max(dot(EYEDIR,LIGHT0_DIRECTION),0.):0.;
	float acik=1.-smoothstep(.55,.95,bulut);
	c+=LIGHT0_COLOR*(pow(s,8.)*.18+pow(s,900.)*6.)*acik;
	if(y>0.){
		vec2 p=EYEDIR.xz/(y+.12)*1.3;
		float d=fbm(p),k=smoothstep(1.-bulut-.08,1.-bulut+.28,d);
		float golge=fbm(p+.18);
		vec3 bc=mix(vec3(1.,.97,.93),ufuk*.75,clamp((golge-.35)*1.8,0.,1.))*mix(.55,1.,acik)+LIGHT0_COLOR*pow(s,4.)*.3*acik;
		c=mix(c,bc,k*smoothstep(0.,.16,y));
	}else c=mix(ufuk*.92,vec3(.25,.23,.21),clamp(-y*4.,0.,1.));
	COLOR=c;
}
