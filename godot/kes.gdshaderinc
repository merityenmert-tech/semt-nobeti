// oyuncunun bulunduğu binanın cephesi ve merdiven boşluğu çizilmez
uniform int kes_n=0;
uniform vec4 kes_kenar[48];
uniform vec4 kes_kutu; uniform vec4 kes_delik; uniform vec2 kes_yari; uniform vec2 kes_serit; uniform float kes_ust;
bool kesik(vec3 p){
	if(kes_n==0||p.x<kes_kutu.x||p.z<kes_kutu.y||p.x>kes_kutu.z||p.z>kes_kutu.w||p.y<.06)return false;
	vec2 d=p.xz-kes_delik.xy;
	float s=dot(d,kes_delik.zw),t=dot(d,vec2(-kes_delik.w,kes_delik.z));
	if(abs(s)<kes_yari.x&&abs(t)<kes_yari.y){
		if(abs(p.y-kes_ust)<.15)return t>kes_serit.x&&t<kes_serit.y;
		if(p.y>.5&&p.y<kes_ust-.2)return true;
	}
	if(p.y>kes_ust-.12)return false;
	for(int i=0;i<kes_n;i++){
		vec2 a=kes_kenar[i].xy,b=kes_kenar[i].zw,ab=b-a;
		float h=clamp(dot(p.xz-a,ab)/dot(ab,ab),0.,1.);
		if(distance(p.xz,a+ab*h)<.5)return true;
	}
	return false;
}
