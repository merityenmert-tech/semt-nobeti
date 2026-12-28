# Blender'da modellenen araçlar (tools/araclar.py): tek ağlı park/trafik görünümü, dönen tekerlekli sürüş görünümü
class_name Arac

# hız m/s, ivme, dönüş, yarı uzunluk, yarı genişlik, kalça yeri, ayakların kalçaya göre yeri, kamera uzaklığı
const TIP := {
	"sedan": {"ad":"Sedan","hiz":31.0,"ivme":8.0,"don":1.8,"uz":2.1,"gen":0.78,"koltuk":Vector3(0.4,0.54,-0.27),"ayak":Vector3(0.12,-0.34,0.56),"kam":6.6},
	"hatch": {"ad":"Hatchback","hiz":29.0,"ivme":9.0,"don":2.0,"uz":1.9,"gen":0.76,"koltuk":Vector3(0.39,0.54,-0.32),"ayak":Vector3(0.12,-0.34,0.56),"kam":6.2},
	"taksi": {"ad":"Taksi","hiz":30.0,"ivme":8.0,"don":1.85,"uz":2.1,"gen":0.78,"koltuk":Vector3(0.4,0.54,-0.27),"ayak":Vector3(0.12,-0.34,0.56),"kam":6.6},
	"pikap": {"ad":"Pikap","hiz":27.0,"ivme":7.0,"don":1.6,"uz":2.45,"gen":0.85,"koltuk":Vector3(0.44,0.8,0.03),"ayak":Vector3(0.12,-0.4,0.55),"kam":7.6},
	"minibus": {"ad":"Minibüs","hiz":23.0,"ivme":5.5,"don":1.45,"uz":2.6,"gen":0.9,"koltuk":Vector3(0.48,0.9,0.73),"ayak":Vector3(0.12,-0.46,0.5),"kam":8.4},
	"motosiklet": {"ad":"Motosiklet","hiz":38.0,"ivme":13.0,"don":2.2,"uz":0.95,"gen":0.3,"koltuk":Vector3(0,0.9,-0.33),"ayak":Vector3(0.19,-0.48,0.3),"kam":4.8},
	"atv": {"ad":"ATV","hiz":24.0,"ivme":10.0,"don":2.1,"uz":1.05,"gen":0.62,"koltuk":Vector3(0,0.95,-0.24),"ayak":Vector3(0.33,-0.45,0.42),"kam":5.2},
}
const SIRA := ["sedan","hatch","sedan","taksi","pikap","hatch","motosiklet","taksi","minibus","atv","sedan","motosiklet"]
const BOYA := [Color(0.86,0.87,0.88), Color(0.08,0.09,0.11), Color(0.6,0.05,0.07), Color(0.1,0.22,0.45), Color(0.45,0.47,0.5), Color(0.13,0.3,0.22), Color(0.92,0.92,0.9)]
const SARI := Color(0.98, 0.72, 0.02)

static var onbellek := {}
static var malzeme := {}

static func mat(ad: String) -> StandardMaterial3D:
	if malzeme.has(ad):
		return malzeme[ad]
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ad.begins_with("#"):
		m.albedo_color = Color(ad)
		m.metallic = 0.65
		m.roughness = 0.2
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.05
	else:
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		if ad == "cam":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
			m.metallic = 0.4
		elif ad == "parlak":
			m.metallic = 0.85
			m.roughness = 0.3
		elif ad == "isik":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			m.roughness = 0.75
	malzeme[ad] = m
	return m

static func _grup(ad: String) -> String:
	if ad in ["boya", "cam"]:
		return ad
	if ad in ["far", "stop", "tabela", "ekran"]:
		return "isik"
	return "parlak" if ad == "jant" else "mat"

## yüzeyleri malzeme grubuna göre biriktirir
static func _ekle(hedef: Dictionary, mesh: Mesh, t: Transform3D) -> void:
	for s in mesh.get_surface_count():
		var m: BaseMaterial3D = mesh.surface_get_material(s)
		var g := _grup(m.resource_name)
		var renk := m.albedo_color
		if g == "cam":
			renk.a = 0.3
		if not hedef.has(g):
			hedef[g] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
		var h: Array = hedef[g]
		var a := mesh.surface_get_arrays(s)
		var ilk: int = h[0].size()
		var nb := t.basis
		for i in a[Mesh.ARRAY_VERTEX].size():
			h[0].append(t * a[Mesh.ARRAY_VERTEX][i])
			h[1].append((nb * a[Mesh.ARRAY_NORMAL][i]).normalized())
			h[2].append(renk)
		for i in a[Mesh.ARRAY_INDEX]:
			h[3].append(ilk + i)

static func _ag(g: Dictionary) -> Array:
	var am := ArrayMesh.new()
	var adlar := []
	for ad in g:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = g[ad][0]
		a[Mesh.ARRAY_NORMAL] = g[ad][1]
		a[Mesh.ARRAY_COLOR] = g[ad][2]
		a[Mesh.ARRAY_INDEX] = g[ad][3]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if ad != "boya":
			am.surface_set_material(am.get_surface_count() - 1, mat(ad))
		adlar.append(ad)
	return [am, adlar]

static func yukle(tip: String) -> Dictionary:
	if onbellek.has(tip):
		return onbellek[tip]
	var s: Node3D = load("res://arac/%s.glb" % tip).instantiate()
	var tum := {}
	var parca := {}
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = mi.transform
		var p: Node = mi.get_parent()
		while p != s:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		_ekle(tum, mi.mesh, t)
		var yerel := {}
		_ekle(yerel, mi.mesh, Transform3D())
		parca[str(mi.name)] = [_ag(yerel), t]
	s.free()
	onbellek[tip] = {"tek": _ag(tum), "parca": parca}
	return onbellek[tip]

static func _dugum(ag: Array, renk: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ag[0]
	var i: int = ag[1].find("boya")
	if i >= 0:
		mi.set_surface_override_material(i, mat("#" + renk.to_html(false)))
	return mi

## park halindeki ve trafikteki araç: tek düğüm
static func tek(tip: String, renk: Color) -> MeshInstance3D:
	return _dugum(yukle(tip).tek, renk)

## sürülen araç: gövde, tekerlekler ve direksiyon ayrı
static func surulen(tip: String, renk: Color) -> Node3D:
	var n := Node3D.new()
	var v := yukle(tip)
	for ad in v.parca:
		var mi := _dugum(v.parca[ad][0], renk)
		mi.transform = v.parca[ad][1]
		mi.name = ad
		mi.set_meta("ilk", mi.transform)
		n.add_child(mi)
	return n
