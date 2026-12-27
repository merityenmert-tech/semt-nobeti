# Karakter görünümü: kıyafet, ayakkabı, eldiven, ten, saç ve göz rengi, vücut ölçüleri
class_name Gorunum

static var aglar := {}

const GOVDE_GOLGE := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma:hint_normal;
uniform vec4 ust:source_color; uniform vec4 alt:source_color; uniform vec4 ayak:source_color; uniform vec4 el:source_color;
uniform vec3 ton;
void fragment(){
	vec3 t=texture(doku,UV).rgb;
	float l=dot(t,vec3(.33));
	int b=int(COLOR.r*4.+.5);
	vec4 r = b==1 ? alt : (b==2 ? ayak : (b==3 ? el : ust));
	// alfa: rengin ne kadar uygulandığı; kumaşın kırışığı parlaklıktan korunur
	vec3 boyali=r.rgb*clamp(.55+sqrt(l)*.95,.4,1.5);
	ALBEDO=mix(t,boyali,r.a)*ton;
	NORMAL_MAP=texture(kabartma,UV).rgb;
	ROUGHNESS=.82;
}
"""
const KAFA_GOLGE := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma:hint_normal;
uniform vec3 ten; uniform vec4 sac:source_color; uniform vec4 goz:source_color; uniform float uzun;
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
	ALBEDO=c;
	NORMAL_MAP=texture(kabartma,UV).rgb;
	ROUGHNESS=.68;
}
"""
static var _govde: Shader
static var _kafa: Shader

static func _bolge(kemik: String) -> int:
	if "Foot" in kemik or "Toe" in kemik:
		return 2
	if "Hand" in kemik or "Finger" in kemik:
		return 3
	if "Thigh" in kemik or "Calf" in kemik or "Pelvis" in kemik:
		return 1
	return 0

## her köşeye en baskın kemiğine göre bölge numarası yazılır (üst, bacak, ayak, el)
static func ag(no: int, mi: MeshInstance3D, iskelet: Skeleton3D) -> ArrayMesh:
	if aglar.has(no):
		return aglar[no]
	var eski: ArrayMesh = mi.mesh
	var adlar := []
	for i in mi.skin.get_bind_count():
		var ad := str(mi.skin.get_bind_name(i))
		if ad == "":
			ad = iskelet.get_bone_name(mi.skin.get_bind_bone(i))
		adlar.append(ad)
	var yeni := ArrayMesh.new()
	for s in eski.get_surface_count():
		var a := eski.surface_get_arrays(s)
		var kemik: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var agirlik: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		var w := kemik.size() / n
		var renk := PackedColorArray()
		renk.resize(n)
		for i in n:
			var en := 0
			for j in range(1, w):
				if agirlik[i * w + j] > agirlik[i * w + en]:
					en = j
			renk[i] = Color(_bolge(adlar[kemik[i * w + en]]) / 4.0, 0, 0)
		a[Mesh.ARRAY_COLOR] = renk
		yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if w == 8 else 0)
		yeni.surface_set_material(s, eski.surface_get_material(s))
	aglar[no] = yeni
	return yeni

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

## kıyafet, ayakkabı, eldiven → [üst, alt, ayak, el] renkleri
static func renkler(kiyafet: String, ayakkabi: String, eldiven: String) -> Array:
	var yok := Color(0, 0, 0, 0)
	var r := [yok, yok, yok, yok]
	match kiyafet:
		"sporcu":
			r = [Color(0.75, 0.05, 0.08, 0.96), Color(0.07, 0.08, 0.13, 0.96), yok, yok]
		"sivil":
			r = [Color(0.3, 0.24, 0.17, 0.94), Color(0.1, 0.2, 0.36, 0.95), yok, yok]
		"gece":
			r = [Color(0.045, 0.048, 0.055, 0.95), Color(0.04, 0.042, 0.05, 0.95), yok, yok]
	if ayakkabi == "spor":
		r[2] = Color(0.9, 0.91, 0.93, 0.95)
	else:
		r[2] = Color(0.09, 0.065, 0.045, 0.85)
	if eldiven == "var":
		r[3] = Color(0.05, 0.05, 0.055, 0.95)
	return r
