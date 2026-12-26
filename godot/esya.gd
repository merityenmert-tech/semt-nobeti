# Yerdeki silahlar ve malzemeler, yardım paketi, bomba, daralan alan, savaş uçakları
class_name Esya
extends Node3D
const RENK := {"silah":Color(1.0,0.72,0.15),"can":Color(0.2,0.9,0.4),"mermi":Color(0.9,0.8,0.4),"zirh":Color(0.3,0.65,1.0),"bomba":Color(0.92,0.92,0.95)}
var oyun
var liste: Array = []
var yakin = null          # "AL" düğmesiyle alınabilecek silah
var kutu: Node3D
var kutu_alindi := false
var bombalar: Array = []
var merkez := Vector3.ZERO
var yari_cap := 260.0
var sure := 0.0
var halka: MeshInstance3D
var ucaklar: Node3D
var ucak_t := 6.0

static func _mt(renk: Color, isik := 0.0, metal := 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.metallic = metal
	m.roughness = 0.45
	if isik > 0:
		m.emission_enabled = true
		m.emission = renk
		m.emission_energy_multiplier = isik
	return m

func _mesh(ust: Node3D, mesh: Mesh, yer: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = yer
	ust.add_child(mi)
	return mi

func _kutu(ust: Node3D, b: Vector3, yer: Vector3, mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = b
	return _mesh(ust, m, yer, mat)

func birak(tur: String, yer: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = Vector3(yer.x, 0, yer.z)
	n.rotation.y = randf() * TAU
	var silah: bool = oyun.SILAH.has(tur)
	var renk: Color = RENK["silah" if silah else tur]
	if silah:
		var mi := MeshInstance3D.new()
		mi.mesh = oyun.silah_mesh[tur]
		mi.scale = Vector3.ONE * 1.35
		mi.rotation.z = PI / 2
		mi.position = Vector3(0, 0.12, -0.3)
		n.add_child(mi)
	elif tur == "can":
		_kutu(n, Vector3(0.42, 0.24, 0.32), Vector3(0, 0.13, 0), _mt(Color(0.93, 0.93, 0.9)))
		_kutu(n, Vector3(0.24, 0.012, 0.07), Vector3(0, 0.257, 0), _mt(Color(0.85, 0.05, 0.08)))
		_kutu(n, Vector3(0.07, 0.014, 0.24), Vector3(0, 0.258, 0), _mt(Color(0.85, 0.05, 0.08)))
	elif tur == "mermi":
		_kutu(n, Vector3(0.4, 0.22, 0.22), Vector3(0, 0.12, 0), _mt(Color(0.24, 0.29, 0.16), 0, 0.5))
		for i in 3:
			_kutu(n, Vector3(0.05, 0.11, 0.05), Vector3(-0.1 + i * 0.1, 0.29, 0), _mt(Color(0.85, 0.65, 0.25), 0, 0.9))
	elif tur == "zirh":
		_kutu(n, Vector3(0.44, 0.5, 0.14), Vector3(0, 0.09, 0), _mt(Color(0.16, 0.2, 0.14))).rotation.x = PI / 2
		for x in [-0.13, 0.0, 0.13]:
			_kutu(n, Vector3(0.11, 0.09, 0.14), Vector3(x, 0.19, 0.05), _mt(Color(0.11, 0.14, 0.1)))
	else:
		var s := SphereMesh.new()
		s.radius = 0.11
		s.height = 0.25
		_mesh(n, s, Vector3(0, 0.13, 0), _mt(Color(0.2, 0.27, 0.13), 0, 0.6))
	var t := TorusMesh.new()
	t.inner_radius = 0.56
	t.outer_radius = 0.64
	t.rings = 24
	t.ring_segments = 6
	var h := _mesh(n, t, Vector3(0, 0.02, 0), _mt(renk, 1.6))
	h.scale.y = 0.25
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liste.append({"n": n, "tur": tur})

func kur() -> void:
	var turler := ["rifle", "rifle", "rifle", "lmg", "sniper", "pompa", "av", "pistol"]
	for i in 34:
		birak(turler[i % turler.size()], oyun._bos_yer(Vector3.ZERO, 0, 190))
	for i in 48:
		birak(["can", "mermi", "zirh", "bomba"][i % 4], oyun._bos_yer(Vector3.ZERO, 0, 200))
	merkez = oyun._bos_yer(Vector3.ZERO, 0, 60)
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 96
	c.cap_top = false
	c.cap_bottom = false
	var m := _mt(Color(0.55, 0.3, 0.95, 0.2))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	halka = _mesh(self, c, merkez, m)
	halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ucak_kur()

## inilen yerin çevresine hemen görünecek silah ve malzeme
func inis(p: Vector3) -> void:
	for t in ["rifle", "sniper", "lmg", "pompa", "can", "zirh", "mermi", "bomba"]:
		birak(t, oyun._bos_yer(p, 4, 14))

func _ucak_kur() -> void:
	ucaklar = Node3D.new()
	add_child(ucaklar)
	var gri := _mt(Color(0.42, 0.46, 0.5), 0, 0.7)
	for x in [-13.0, 13.0]:
		var u := Node3D.new()
		u.position = Vector3(x, 0, -absf(x) * 0.6)
		ucaklar.add_child(u)
		var g := CylinderMesh.new()
		g.bottom_radius = 0.95
		g.top_radius = 0.65
		g.height = 9.0
		_mesh(u, g, Vector3.ZERO, gri).rotation.x = -PI / 2
		var b := CylinderMesh.new()
		b.bottom_radius = 0.95
		b.top_radius = 0.04
		b.height = 4.5
		_mesh(u, b, Vector3(0, 0, 6.7), gri).rotation.x = PI / 2
		for s in [-1.0, 1.0]:
			_kutu(u, Vector3(4.6, 0.12, 2.0), Vector3(s * 2.6, 0, -1.2), gri).rotation.y = s * 0.55
			_kutu(u, Vector3(2.2, 0.1, 1.1), Vector3(s * 1.6, 0, -4.4), gri).rotation.y = s * 0.45
			_kutu(u, Vector3(0.1, 2.0, 1.4), Vector3(s * 0.9, 1.2, -4.0), gri).rotation.z = -s * 0.35
		var alev := _mt(Color(1.0, 0.55, 0.15), 3.0)
		var sp := SphereMesh.new()
		_mesh(u, sp, Vector3(0, 0, -4.8), alev).scale = Vector3(1.0, 1.0, 1.8)
	ucaklar.visible = false

func _yardim() -> void:
	kutu = Node3D.new()
	add_child(kutu)
	var p: Vector3 = oyun._bos_yer(oyun.poz, 25, 60)
	kutu.position = Vector3(p.x, 70, p.z)
	_kutu(kutu, Vector3(1.2, 0.9, 1.2), Vector3(0, 0.45, 0), _mt(Color(0.65, 0.1, 0.08)))
	for x in [-0.4, 0.4]:
		_kutu(kutu, Vector3(0.12, 0.93, 1.23), Vector3(x, 0.45, 0), _mt(Color(0.85, 0.75, 0.45)))
	var s := SphereMesh.new()
	s.radius = 2.2
	s.height = 2.2
	s.is_hemisphere = true
	var pm := _mt(Color(0.85, 0.08, 0.1))
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var par := _mesh(kutu, s, Vector3(0, 4.2, 0), pm)
	par.name = "parasut"
	# uzaktan görülen işaret ışığı
	var d := CylinderMesh.new()
	d.top_radius = 0.25
	d.bottom_radius = 0.25
	d.height = 60.0
	var im := _mt(Color(1.0, 0.82, 0.1, 0.3), 1.5)
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh(kutu, d, Vector3(0, 30, 0), im).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	oyun.bilgi("Yardım paketi geliyor! Haritada sarı nokta.")

func bomba_at() -> void:
	if oyun.bomba <= 0:
		return
	oyun.bomba -= 1
	var s := SphereMesh.new()
	s.radius = 0.1
	s.height = 0.22
	var n := _mesh(self, s, oyun.poz + Vector3(0, 1.6, 0), _mt(Color(0.18, 0.24, 0.12), 0, 0.6))
	var f: Vector3 = oyun._bakis()
	bombalar.append({"n": n, "v": f * 17.0 + Vector3(0, 5.0, 0), "t": 2.2})

func _patla(p: Vector3) -> void:
	var s := SphereMesh.new()
	var m := _mt(Color(1.0, 0.6, 0.15, 0.85), 4.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var k := _mesh(self, s, p, m)
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.25)
	l.light_energy = 5.0
	l.omni_range = 18.0
	k.add_child(l)
	var tw := create_tween().set_parallel()
	tw.tween_property(k, "scale", Vector3.ONE * 9.0, 0.35)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.4)
	tw.tween_property(l, "light_energy", 0.0, 0.4)
	tw.chain().tween_callback(k.queue_free)
	oyun._ses("shotgun", p, 8.0)
	for d in oyun.dusmanlar:
		if d.can <= 0:
			continue
		var u: float = d.n.position.distance_to(p)
		if u < 8.0:
			d.can -= 170.0 * (1.0 - u / 9.0)
			if d.can <= 0:
				oyun._olum(d, (d.n.position - p).normalized(), 1.0)
	var u2: float = oyun.poz.distance_to(p)
	if u2 < 6.0:
		oyun.yarala(60.0 * (1.0 - u2 / 7.0))

func al(e: Dictionary) -> void:
	var eski: String = oyun.ben.tur
	var yer: Vector3 = e.n.position
	oyun.silah_al(e.tur)
	liste.erase(e)
	e.n.queue_free()
	if eski != "pistol":
		birak(eski, yer + Vector3(0.9, 0, 0.4))
	yakin = null

func guncelle(dt: float) -> void:
	sure += dt
	yari_cap = maxf(45.0, 300.0 - maxf(0.0, sure - 45.0) * 1.0)
	halka.scale = Vector3(yari_cap, 40, yari_cap)
	var poz: Vector3 = oyun.poz
	if Vector2(poz.x - merkez.x, poz.z - merkez.z).length() > yari_cap:
		oyun.can -= 3.0 * dt
		oyun.hasar = maxf(oyun.hasar, 0.08)
	yakin = null
	for e in liste.duplicate():
		var n: Node3D = e.n
		var u := Vector2(n.position.x - poz.x, n.position.z - poz.z).length()
		n.visible = u < 70
		if u > 1.5:
			continue
		if oyun.SILAH.has(e.tur):
			if e.tur == oyun.ben.tur:
				oyun.yedek += oyun.SILAH[e.tur][3]
				oyun.bilgi("Mermi alındı")
			elif oyun.ben.tur == "pistol":
				al(e)
				continue
			else:
				yakin = e
				continue
		elif e.tur == "can":
			if oyun.med >= 5:
				continue
			oyun.med += 1
			oyun.bilgi("Sağlık paketi alındı")
		elif e.tur == "zirh":
			if oyun.zirh >= 100:
				continue
			oyun.zirh = minf(100.0, oyun.zirh + 50.0)
			oyun.bilgi("Zırh alındı")
		elif e.tur == "bomba":
			if oyun.bomba >= 5:
				continue
			oyun.bomba += 1
			oyun.bilgi("El bombası alındı")
		else:
			oyun.yedek += oyun.SILAH[oyun.ben.tur][3] * 2
			oyun.bilgi("Mermi alındı")
		liste.erase(e)
		n.queue_free()
	if kutu == null and sure > 40.0:
		_yardim()
	if kutu and not kutu_alindi:
		kutu.position.y = maxf(0.0, kutu.position.y - 6.0 * dt)
		kutu.get_node("parasut").visible = kutu.position.y > 0.0
		if kutu.position.y <= 0.0 and Vector2(kutu.position.x - poz.x, kutu.position.z - poz.z).length() < 2.2:
			kutu_alindi = true
			kutu.visible = false
			oyun.silah_al("sniper" if oyun.ben.tur != "sniper" else "lmg")
			oyun.zirh = 100.0
			oyun.med += 2
			oyun.bomba += 2
			oyun.bilgi("Paket alındı: güçlü silah ve tam zırh")
	for b in bombalar.duplicate():
		b.t -= dt
		b.v.y -= 14.0 * dt
		var n: Node3D = b.n
		var p: Vector3 = n.position + b.v * dt
		var k: int = oyun._k(p.x, p.z)
		if k >= 0 and oyun.solid[k] and not oyun.su[k] and p.y < 7.0:
			b.v.x *= -0.35
			b.v.z *= -0.35
		else:
			n.position = p
		if n.position.y < 0.11:
			n.position.y = 0.11
			b.v = Vector3(b.v.x * 0.6, -b.v.y * 0.35, b.v.z * 0.6)
		if b.t <= 0:
			bombalar.erase(b)
			_patla(n.position)
			n.queue_free()

func _process(dt: float) -> void:
	# iki savaş uçağı aralıklarla alçaktan geçer
	ucak_t -= dt
	if ucak_t < 0 and not ucaklar.visible:
		ucaklar.visible = true
		var a := randf() * TAU
		ucaklar.rotation.y = a
		ucaklar.position = Vector3(-sin(a) * 450.0, 85, -cos(a) * 450.0) + Vector3(oyun.poz.x, 0, oyun.poz.z)
		oyun._ses("shotgun", oyun.poz + Vector3(0, 30, 0), -4.0)
	if ucaklar.visible:
		ucaklar.position += Vector3(sin(ucaklar.rotation.y), 0, cos(ucaklar.rotation.y)) * 120.0 * dt
		if ucak_t < -8.0:
			ucaklar.visible = false
			ucak_t = 30.0
