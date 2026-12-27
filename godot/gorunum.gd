# Karakter görünümü: kıyafet, ayakkabı, eldiven, ten, saç ve göz rengi, vücut ölçüleri
class_name Gorunum

static var aglar := {}
static var sadeler := {}  # sivil giysi için düzlenmiş ağlar

const GOVDE_GOLGE := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma:hint_normal;
uniform vec3 ton; uniform vec3 ten_renk:source_color;
uniform vec4 ust_renk:source_color; uniform vec4 ust_renk2:source_color; uniform int ust_desen; uniform float kol; uniform float etek; uniform float ust_sis;
uniform vec4 alt_renk:source_color; uniform vec4 alt_renk2:source_color; uniform int alt_desen; uniform float paca; uniform float alt_sis;
uniform vec4 el_renk:source_color; uniform float sivil; uniform float ayaksiz; uniform float bel;
// COLOR: r = kol boyunca konum (omuz→bilek), b = ayak, a = el. UV2 = bağlanma duruşunda x ve yükseklik
void vertex(){
	if(COLOR.b<.5 && COLOR.a<.5){
		float sis=0.;
		if(COLOR.r>.005) sis = COLOR.r<=kol ? ust_sis*(1.-smoothstep(.85,1.,COLOR.r)*.7) : -.004*sivil;
		else if(UV2.y<etek) sis = UV2.y>paca ? alt_sis : (sivil>.5 ? -.012 : 0.);
		else if(UV2.y<1.49) sis = ust_sis;
		VERTEX+=NORMAL*sis;
	}
}
float g(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
vec3 kumas(vec3 r, vec3 r2, int d, vec2 p){
	if(d==1 && fract(p.y/.055)<.42) return r2;
	if(d==2){
		float a=step(.55,fract(p.x/.085)); float b=step(.55,fract(p.y/.085));
		r=mix(r,r2,(a+b)*.45);
		if(fract(p.x/.085+.27)<.05||fract(p.y/.085+.27)<.05) r=mix(r,vec3(.8,.75,.6),.45);
		return r;
	}
	if(d==3){
		vec2 h=floor(p/.075); vec2 f=fract(p/.075)-.5-(vec2(g(h),g(h+7.))-.5)*.4;
		float u=length(f); float yaprak=.22+.09*cos(atan(f.y,f.x)*5.);
		if(u<.07) return vec3(.85,.12,.08);
		if(u<yaprak) return r2;
		return r;
	}
	if(d==4) return r*(.62+.38*smoothstep(0.,.3,abs(fract(p.y/.085)-.5)*2.));
	if(d==6){
		float z=abs(fract(p.x/.05)-.5)*.05;
		if(abs(p.y-1.3-z)<.012||abs(p.y-1.22+z)<.012) return r2;
		return r*(.86+.14*step(.5,fract(p.x/.012+abs(fract(p.y/.02)-.5))));
	}
	if(d==12) return r*(.86+.28*g(floor(p*260.)));
	if(d==14) return r*(.8+.2*step(.5,fract(p.x/.014)));
	return r;
}
void fragment(){
	vec3 t=texture(doku,UV).rgb;
	float golge=clamp(.72+sqrt(dot(textureLod(doku,UV,6.).rgb,vec3(.33)))*.6,.9,1.1);
	vec2 p=UV2;
	float ax=abs(p.x);
	int tur=0; // 0 asıl doku, 1 ten, 2 kumaş
	vec3 c=t; float puruz=.82;
	if(COLOR.a>.5){
		if(el_renk.a>.5){ c=el_renk.rgb*golge; puruz=.6; tur=2; }
		else if(sivil>.5) tur=1;
	} else if(COLOR.b>.5 && p.y<.14){
		if(ayaksiz>.5) discard;
		c=mix(t,vec3(.02,.012,.008)*(.6+golge),.8);
	} else if(COLOR.r>.005){
		if(ust_renk.a>.5){
			if(COLOR.r>kol) tur=1;
			else {
				tur=2; c=kumas(ust_renk.rgb,ust_renk2.rgb,ust_desen,p)*golge;
				if((ust_desen==8) && COLOR.r>.04 && fract(COLOR.r*40.)<2. && abs(fract(UV.x*46.)-.5)<.09) c=ust_renk2.rgb;
				if(kol>.6 && COLOR.r>kol-.05) c*=.7;  // manşet
				if(kol<.6 && kol>.1 && COLOR.r>kol-.025) c*=.72;
			}
		}
	} else if(p.y>1.505 && ax<.085){
		if(sivil>.5) tur=1;
	} else if(p.y<etek){
		if(alt_renk.a>.5){
			if(p.y<paca) tur=1;
			else {
				tur=2; c=kumas(alt_renk.rgb,alt_renk2.rgb,alt_desen,p)*golge;
				if(alt_desen==13 && ax>.155) c=alt_renk2.rgb*golge;
				if(p.y>bel-.045) c*=.55;  // kemer
				else if(p.y>.8 && ax<.008) c*=.65;
				if(paca>.1 && p.y<paca+.018) c*=.72;
			}
		}
		if(ust_renk.a>.5 && etek<bel && p.y>etek){ tur=2; c=kumas(ust_renk.rgb,ust_renk2.rgb,ust_desen,p)*golge; if(p.y<etek+.02) c*=.7; if(ax<.006) c*=.55; }
	} else if(ust_renk.a>.5){
		tur=2; c=kumas(ust_renk.rgb,ust_renk2.rgb,ust_desen,p)*golge;
		if(p.y<etek+.03) c*=.72;
		if(ust_desen==9 && (p.y>1.44-.11*(1.-smoothstep(0.,.075,ax))*1. || (p.y>1.34 && ax>.135))) tur=1;
		if(p.y>1.478 && ust_desen!=9 && ust_desen!=7) c*=.68;  // yaka
		if(ust_desen==7){
			float v=(p.y-1.2)*.3;
			if(p.y>1.2 && ax<v){ c=ust_renk2.rgb*golge; if(ax<.018 && p.y<1.47) c=vec3(.3,.015,.02); }
			else if(p.y>1.19 && ax<v+.022) c*=1.45;
			else if(ax<.005) c*=.5;
			if(p.y<1.19 && ax>.012 && ax<.034 && fract(p.y/.085)<.2) c=vec3(.02);
		}
		if(ust_desen==5){
			puruz=.32;
			if(p.y>1.3 && ax<(p.y-1.3)*.55) c=ust_renk2.rgb*golge;
			if(ax<.005 && p.y<1.3) c=vec3(.5);
		}
		if((ust_desen==8||ust_desen==4) && ax<.006) c=ust_desen==8 ? ust_renk2.rgb : ust_renk2.rgb*.6;
		if(ust_desen==10){ if(ax<.014) c*=.82; if(ax<.006 && fract(p.y/.07)<.15) c=vec3(.05); if(p.y>1.45 && ax>.02) c*=.8; }
		if(ust_desen==11){ if(p.y<1.17 && p.y>1.07 && ax<.11) c*=.8; if(p.y>1.3 && abs(ax-.035)<.0045) c=vec3(.85); }
	}
	if(tur==1){
		c=ten_renk*(.93+.07*g(floor(p*180.)))*mix(1.,golge,.35);
		puruz=.6;
	}
	ALBEDO=c*ton;
	NORMAL_MAP=texture(kabartma,UV).rgb;
	NORMAL_MAP_DEPTH = tur==0 ? 1. : (tur==1 ? .08 : .15);
	ROUGHNESS=puruz;
}
"""
const KAFA_GOLGE := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma:hint_normal;
uniform vec3 ten; uniform vec4 sac:source_color; uniform vec4 goz:source_color; uniform float uzun;
uniform vec4 yaka:source_color; uniform float yaka_boy;
void fragment(){
	vec3 t=texture(doku,UV).rgb;
	float l=dot(t,vec3(.33));
	vec3 c=t;
	if(UV.y<.64){
		c*=ten;
		float yan=smoothstep(mix(.27,.22,uzun),mix(.32,.27,uzun),abs(UV.x-.5));
		float tepe=1.-smoothstep(.12,.17,UV.y);
		float m=max(yan*(1.-smoothstep(mix(.36,.6,uzun),mix(.42,.64,uzun),UV.y)),tepe)*sac.a;
		// kulaklar saç sayılmasın
		m*=1.-(1.-uzun)*(1.-smoothstep(.04,.08,distance(vec2(abs(UV.x-.5),UV.y),vec2(.27,.35))));
		c=mix(c,sac.rgb*(.45+l*3.2),m);
	}
	float d=distance(UV,vec2(.2625,.93));
	if(d<.019){
		float m=(1.-smoothstep(.015,.019,d))*smoothstep(.004,.007,d)*goz.a;
		c=mix(c,goz.rgb*(.5+l*2.2),m);
	}
	// sivil giyinince askerin siyah atlet yakası boyun rengine döner
	if(yaka.a>.5 && UV2.y<yaka_boy && l<.07) c=yaka.rgb;
	ALBEDO=c;
	NORMAL_MAP=texture(kabartma,UV).rgb;
	ROUGHNESS=.68;
}
"""
static var _govde: Shader
static var _kafa: Shader

## her köşeye kol boyunca konumu, el/ayak bilgisi ve bağlanma duruşundaki yeri yazılır
static func ag(no: int, mi: MeshInstance3D, iskelet: Skeleton3D) -> ArrayMesh:
	if aglar.has(no):
		return aglar[no]
	var eski: ArrayMesh = mi.mesh
	var adlar := []
	var donusum := []  # ağ uzayı → iskelet uzayı
	for i in mi.skin.get_bind_count():
		var ad := str(mi.skin.get_bind_name(i))
		if ad == "":
			ad = iskelet.get_bone_name(mi.skin.get_bind_bone(i))
		adlar.append(ad)
		donusum.append(iskelet.get_bone_global_rest(iskelet.find_bone(ad)) * mi.skin.get_bind_pose(i))
	var nokta := func(ad: String) -> Vector3: return iskelet.get_bone_global_rest(iskelet.find_bone(ad)).origin
	var kollar_ := {}
	for yan in ["L", "R"]:
		kollar_[yan] = [nokta.call("Bip01 %s UpperArm" % yan), nokta.call("Bip01 %s Forearm" % yan), nokta.call("Bip01 %s Hand" % yan)]
	var yeni := ArrayMesh.new()
	for s in eski.get_surface_count():
		var a := eski.surface_get_arrays(s)
		var kemik: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var agirlik: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var koseler: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := koseler.size()
		var w := kemik.size() / n
		var renk := PackedColorArray()
		renk.resize(n)
		var yer_ := PackedVector2Array()
		yer_.resize(n)
		for i in n:
			var en := 0
			for j in range(1, w):
				if agirlik[i * w + j] > agirlik[i * w + en]:
					en = j
			var b := kemik[i * w + en]
			var ad: String = adlar[b]
			var p: Vector3 = donusum[b] * koseler[i]
			yer_[i] = Vector2(p.x, p.y)
			var c := Color(0, 0, 0, 0)
			if "Hand" in ad or "Finger" in ad:
				c = Color(1, 0, 0, 1)
			elif "Foot" in ad or "Toe" in ad:
				c = Color(0, 0, 1, 0)
			elif "UpperArm" in ad or "Forearm" in ad or "UpArm" in ad or "ForeTwist" in ad:
				var k: Array = kollar_["L" if " L " in ad else "R"]
				var ust_: Vector3 = k[1] - k[0]
				var alt_: Vector3 = k[2] - k[1]
				var t := clampf((p - k[0]).dot(ust_) / ust_.length_squared(), 0.0, 1.0) * 0.5
				if t >= 0.49:
					t = 0.5 + clampf((p - k[1]).dot(alt_) / alt_.length_squared(), 0.0, 1.0) * 0.5
				c.r = maxf(t, 0.02)
			renk[i] = c
		a[Mesh.ARRAY_COLOR] = renk
		a[Mesh.ARRAY_TEX_UV2] = yer_
		yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if w == 8 else 0)
		yeni.surface_set_material(s, eski.surface_get_material(s))
	aglar[no] = yeni
	return yeni

## sivil giysi için ağ: asker cepleri ve botlara sokulan paça bol kıvrımı düzlenir
static func sade(no: int, ust_: bool, alt_: bool, diz: Vector3, bilek: Vector3, bel: float, sapka := false) -> ArrayMesh:
	if not ust_ and not alt_ and not sapka:
		return aglar[no]
	var anahtar := "%d%d%d%d" % [no, int(ust_), int(alt_), int(sapka)]
	if sadeler.has(anahtar):
		return sadeler[anahtar]
	var eski: ArrayMesh = aglar[no]
	var yeni := ArrayMesh.new()
	for s in eski.get_surface_count():
		var a := eski.surface_get_arrays(s)
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		if (ust_ or sapka) and "head" in eski.surface_get_material(s).resource_name:
			_baslik_sil(a)
		if "body" in eski.surface_get_material(s).resource_name:
			if ust_:
				_govde_duzle(a, bel)
			if alt_:
				_paca_duzle(a, diz, bilek)
		yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size() == n * 8 else 0)
		yeni.surface_set_material(s, eski.surface_get_material(s))
	sadeler[anahtar] = yeni
	return yeni

## sivil kıyafette alındaki askeri gözlük ve kep (kafadan ayrı, tepedeki parçalar) çıkar
static func _baslik_sil(a: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var sira: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var yer_: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ata := {}
	var kok := PackedInt32Array()
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 0.0005)
		if not ata.has(k):
			ata[k] = i
		kok.append(ata[k])
	var par := PackedInt32Array(range(v.size()))
	var bul := func(x: int) -> int:
		while par[x] != x:
			x = par[x]
		return x
	for t in range(0, sira.size(), 3):
		for e in [1, 2]:
			var p: int = bul.call(kok[sira[t]])
			var q: int = bul.call(kok[sira[t + e]])
			if p != q:
				par[p] = q
	var sayi := {}
	var tepe := {}
	var boy := 0.0
	for i in v.size():
		var r: int = bul.call(kok[i])
		sayi[r] = sayi.get(r, 0) + 1
		tepe[r] = maxf(tepe.get(r, 0.0), yer_[i].y)
		boy = maxf(boy, yer_[i].y)
	var ana: int = sayi.keys()[0]
	for r in sayi:
		if sayi[r] > sayi[ana]:
			ana = r
	var yeni := PackedInt32Array()
	for t in range(0, sira.size(), 3):
		var r: int = bul.call(kok[sira[t]])
		if r == ana or sayi[r] < 100 or tepe[r] < boy - 0.08:
			yeni.append_array(sira.slice(t, t + 3))
	a[Mesh.ARRAY_INDEX] = yeni

## gövde, yükseklik ve açıya göre yumuşatılmış tek bir yüzeye oturtulur (üst üste katmanlar aynı renktir)
static func _govde_duzle(a: Array, bel: float) -> void:
	const AC := 24
	const KAT := 14
	var k: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var renk: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var y0 := bel - 0.04
	var y1 := 1.46
	var secili := PackedInt32Array()
	var cy := 0.0
	for i in k.size():
		var c := renk[i]
		if c.r < 0.005 and c.b < 0.5 and c.a < 0.5 and k[i].z > y0 and k[i].z < y1 and absf(k[i].x) < 0.24:
			secili.append(i)
			cy += k[i].y
	if secili.is_empty():
		return
	cy /= secili.size()
	var g := []
	for h in KAT:
		var sira := PackedFloat32Array()
		sira.resize(AC)
		g.append(sira)
	for i in secili:
		var h := clampi(int((k[i].z - y0) / (y1 - y0) * KAT), 0, KAT - 1)
		var j := posmod(int(floor(atan2(k[i].x, -(k[i].y - cy)) / TAU * AC + 0.5)), AC)
		g[h][j] = maxf(g[h][j], Vector2(k[i].x, k[i].y - cy).length())
	# boş hücreler komşudan, sivri çıkıntılar ortancayla temizlenir
	for tur in 6:
		for h in KAT:
			for j in AC:
				if g[h][j] == 0.0:
					g[h][j] = maxf(maxf(g[h][(j + 1) % AC], g[h][(j + AC - 1) % AC]), maxf(g[mini(h + 1, KAT - 1)][j], g[maxi(h - 1, 0)][j]))
	for tur in 4:
		var yg := []
		for h in KAT:
			var sira := PackedFloat32Array()
			sira.resize(AC)
			for j in AC:
				var l := []
				for dh in [-1, 0, 1]:
					for dj in [-1, 0, 1]:
						l.append(g[clampi(h + dh, 0, KAT - 1)][posmod(j + dj, AC)])
				l.sort()
				var t := 0.0
				for x in range(2, 7):
					t += l[x]
				sira[j] = t / 5.0
			yg.append(sira)
		g = yg
	for i in secili:
		var v := k[i]
		var aci := atan2(v.x, -(v.y - cy))
		var fj := fposmod(aci / TAU * AC, AC)
		var fh := clampf((v.z - y0) / (y1 - y0) * KAT - 0.5, 0.0, KAT - 1.001)
		var h := int(fh)
		var j := int(fj) % AC
		var alt_ := lerpf(g[h][j], g[h][(j + 1) % AC], fj - int(fj))
		var ust_ := lerpf(g[mini(h + 1, KAT - 1)][j], g[mini(h + 1, KAT - 1)][(j + 1) % AC], fj - int(fj))
		var hedef := lerpf(alt_, ust_, fh - h)
		var w := 1.0 - smoothstep(1.37, 1.45, v.z)
		var r := Vector2(v.x, v.y - cy).length()
		var yr := lerpf(r, hedef, w * (1.0 if r > hedef * 0.55 else 0.0))
		var yon := Vector3(sin(aci), -cos(aci), 0)
		k[i] = Vector3(yon.x * yr, cy + yon.y * yr, v.z)
		nr[i] = nr[i].lerp(yon, w * 0.92).normalized()
	a[Mesh.ARRAY_VERTEX] = k
	a[Mesh.ARRAY_NORMAL] = nr

## baldır düz bir bacak biçimine getirilir (botun içine sokulu asker paçası gider)
static func _paca_duzle(a: Array, diz: Vector3, bilek: Vector3) -> void:
	var k: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var renk: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in k.size():
		var v := k[i]
		var c := renk[i]
		if c.r > 0.005 or c.a > 0.5 or v.z > 0.58 or v.z < 0.1 or (c.b > 0.5 and v.z < 0.14):
			continue
		var yan := signf(v.x)
		var t := clampf((diz.y - v.z) / (diz.y - bilek.y), 0.0, 1.0)
		var merkez := Vector2(yan * lerpf(absf(diz.x), absf(bilek.x), t), -lerpf(diz.z, bilek.z, t))
		var fark := Vector2(v.x, v.y) - merkez
		var hedef := 0.052 + 0.014 * sin(PI * clampf((v.z - 0.14) / 0.34, 0.0, 1.0))
		var w := 1.0 - smoothstep(0.46, 0.58, v.z)
		var yon := fark.normalized()
		var yr := lerpf(fark.length(), hedef, w)
		k[i] = Vector3(merkez.x + yon.x * yr, merkez.y + yon.y * yr, v.z)
		nr[i] = nr[i].lerp(Vector3(yon.x, yon.y, 0), w * 0.9).normalized()
	a[Mesh.ARRAY_VERTEX] = k
	a[Mesh.ARRAY_NORMAL] = nr

static func govde(doku: Texture2D, kabartma: Texture2D) -> ShaderMaterial:
	if not _govde:
		_govde = Shader.new()
		_govde.code = GOVDE_GOLGE
	var m := ShaderMaterial.new()
	m.shader = _govde
	m.set_shader_parameter("doku", doku)
	m.set_shader_parameter("kabartma", kabartma)
	m.set_shader_parameter("ton", Vector3.ONE)
	return m

static func kafa(doku: Texture2D, kabartma: Texture2D, uzun_sac: bool) -> ShaderMaterial:
	if not _kafa:
		_kafa = Shader.new()
		_kafa.code = KAFA_GOLGE
	var m := ShaderMaterial.new()
	m.shader = _kafa
	m.set_shader_parameter("doku", doku)
	m.set_shader_parameter("kabartma", kabartma)
	m.set_shader_parameter("ten", Vector3.ONE)
	m.set_shader_parameter("uzun", 1.0 if uzun_sac else 0.0)
	return m

## giyilen üst, alt, ayakkabı ve eldiveni gövde malzemesine işler
static func giydir(m: ShaderMaterial, v: Dictionary, bel: float) -> void:
	var u: Dictionary = Profil.URUN[v.ust][5]
	var a: Dictionary = Profil.URUN[v.alt][5]
	var p := func(ad: String, d: Variant) -> void: m.set_shader_parameter(ad, d)
	var yok := Color(0, 0, 0, 0)
	p.call("ust_renk", u.get("renk", yok))
	p.call("ust_renk2", u.get("renk2", yok))
	p.call("ust_desen", u.get("desen", 0))
	p.call("kol", u.get("kol", 1.0))
	p.call("ust_sis", u.get("sis", 0.0))
	p.call("alt_renk", a.get("renk", yok))
	p.call("alt_renk2", a.get("renk2", yok))
	p.call("alt_desen", a.get("desen", 0))
	p.call("paca", a.get("paca", 0.0))
	p.call("alt_sis", a.get("sis", 0.0))
	p.call("bel", bel)
	p.call("etek", bel + u.get("etek", 0.0))
	p.call("sivil", 1.0 if v.ust != "uniforma_ust" or v.alt != "uniforma_alt" else 0.0)
	p.call("ayaksiz", 1.0 if v.ayakkabi != "bot" else 0.0)
	p.call("el_renk", Profil.URUN[v.eldiven][5].renk if v.eldiven != "yok" else yok)

static var siviller := {}

const SIVIL_GOLGE := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma:hint_normal;
uniform vec4 kaynak:source_color; uniform vec4 hedef:source_color; uniform float esik=.11;
// COLOR: r = el (hep ten), g = kol/baldır/boyun (rengi tene benziyorsa ten)
void fragment(){
	vec3 t=texture(doku,UV).rgb;
	float m=max(step(.5,COLOR.r), step(.5,COLOR.g)*(1.-smoothstep(esik,esik*1.8,distance(sqrt(t),sqrt(kaynak.rgb)))));
	ALBEDO=mix(t,clamp(t*hedef.rgb/max(kaynak.rgb,vec3(.02)),0.,1.),m);
	NORMAL_MAP=texture(kabartma,UV).rgb;
	ROUGHNESS=.85;
}
"""
static var _sivil: Shader

## sivil modelin yalnız giyimli gövdesi: [ağ, bağlama]; ayaksiz: başka ayakkabı giyilince kendi ayakkabısı çıkar
static func sivil_ag(kimlik: String, ayaksiz: bool) -> Array:
	var anahtar := "%s%d" % [kimlik, int(ayaksiz)]
	if siviller.has(anahtar):
		return siviller[anahtar]
	var s: Node = load("res://sivil/%s/model.fbx" % kimlik).instantiate()
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var adlar := []
	for i in m.skin.get_bind_count():
		adlar.append(String(m.skin.get_bind_name(i)))
	var ag_ := ArrayMesh.new()
	var el_ten := Color(0.6, 0.45, 0.35)
	for i in m.mesh.get_surface_count():
		var parca: String = m.mesh.surface_get_material(i).resource_name
		var boyun_ := "head" in parca and ResourceLoader.exists("res://sivil/%s/head.jpg" % kimlik)
		if not ("body" in parca or boyun_):
			continue
		var d: Array = m.mesh.surface_get_arrays(i)
		var bicim: int = m.mesh.surface_get_format(i)
		var kemik: PackedInt32Array = d[Mesh.ARRAY_BONES]
		var agirlik: PackedFloat32Array = d[Mesh.ARRAY_WEIGHTS]
		var uv: PackedVector2Array = d[Mesh.ARRAY_TEX_UV]
		var sayi: int = (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var n := kemik.size() / sayi
		var at := PackedByteArray()
		at.resize(sayi)
		var renk := PackedColorArray()
		renk.resize(sayi)
		var doku: Texture2D = load("res://sivil/%s/%s.jpg" % [kimlik, "head" if boyun_ else "body"])
		var im := doku.get_image()
		if im.is_compressed():
			im.decompress()
		var ornek := []
		for v in sayi:
			var en := 0
			var ayak_top := 0.0
			for j in n:
				if agirlik[v * n + j] > agirlik[v * n + en]:
					en = j
				if "Foot" in adlar[kemik[v * n + j]] or "Toe" in adlar[kemik[v * n + j]]:
					ayak_top += agirlik[v * n + j]
			var ad: String = adlar[kemik[v * n + en]]
			at[v] = int(ayak_top > 0.6)
			var c := Color(0, 0, 0)
			if "Hand" in ad or "Finger" in ad:
				c.r = 1.0
				ornek.append(im.get_pixel(clampi(int(uv[v].x * im.get_width()), 0, im.get_width() - 1), clampi(int(uv[v].y * im.get_height()), 0, im.get_height() - 1)))
			elif "Forearm" in ad or "ForeTwist" in ad or "UpperArm" in ad or "UpArm" in ad or "Calf" in ad or "Neck" in ad or "Head" in ad:
				c.g = 1.0
			renk[v] = c
		if boyun_:
			# yalnız boyun altı kalır (ağ dikey ekseni z); tamamı ten
			var nokta: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
			var tum: PackedInt32Array = d[Mesh.ARRAY_INDEX]
			var alt_ := PackedInt32Array()
			for t in range(0, tum.size(), 3):
				if maxf(nokta[tum[t]].z, maxf(nokta[tum[t + 1]].z, nokta[tum[t + 2]].z)) < 1.515:
					alt_.append_array(tum.slice(t, t + 3))
			d[Mesh.ARRAY_INDEX] = alt_
			renk.fill(Color(0, 1, 0))
		d[Mesh.ARRAY_COLOR] = renk
		if ayaksiz:
			var sira: PackedInt32Array = d[Mesh.ARRAY_INDEX]
			var yeni := PackedInt32Array()
			for t in range(0, sira.size(), 3):
				if not (at[sira[t]] and at[sira[t + 1]] and at[sira[t + 2]]):
					yeni.append_array(sira.slice(t, t + 3))
			d[Mesh.ARRAY_INDEX] = yeni
		if d[Mesh.ARRAY_INDEX].is_empty():
			continue
		ag_.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, bicim & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		ornek.sort_custom(func(a, b): return a.get_luminance() < b.get_luminance())
		var ten := Color(0, 0, 0)
		var orta := ornek.slice(ornek.size() / 3, ornek.size() * 3 / 4)
		for c in orta:
			ten += c / float(orta.size())
		if ornek.is_empty():
			ten = el_ten  # boyun yüzeyi: aynı kişinin el rengi
		else:
			el_ten = ten
		if not _sivil:
			_sivil = Shader.new()
			_sivil.code = SIVIL_GOLGE
		var mat := ShaderMaterial.new()
		mat.shader = _sivil
		mat.set_shader_parameter("doku", doku)
		if boyun_:
			mat.set_shader_parameter("esik", 0.17)
		if not boyun_:
			mat.set_shader_parameter("kabartma", load("res://sivil/%s/body_n.jpg" % kimlik))
		mat.set_shader_parameter("kaynak", Color(ten.r, ten.g, ten.b))
		mat.set_shader_parameter("hedef", Color(ten.r, ten.g, ten.b))
		ag_.surface_set_material(ag_.get_surface_count() - 1, mat)
	siviller[anahtar] = [ag_, m.skin]
	s.free()
	return siviller[anahtar]
