# Araba sürme ve metrobüs
class_name Surus
extends Node3D
var oyun
var arabalar: Array = []   # {"n":düğüm, "trafik":sözlük veya null}
var arac = null            # sürülen araba
var hiz := 0.0
var direksiyon := 0.0
var ic_gorunum := false
var kokpit: Node3D
var simit: Node3D
var otobusler: Array = []

func kur() -> void:
	# binanın içine taşan park halindeki arabalar açığa alınır, yer yoksa kaldırılır
	for a in arabalar.duplicate():
		var f := Vector3(sin(a.n.rotation.y), 0, cos(a.n.rotation.y))
		if not a.trafik and _carpar(a.n.position, f) > 0 and not _aciga_al(a.n, 2.0):
			arabalar.erase(a)
			a.n.queue_free()
	_kokpit_kur()
	_otobus_kur()

func yakin_araba():
	var en := 3.2
	var sec = null
	for a in arabalar:
		var u: float = a.n.position.distance_to(oyun.poz)
		if u < en:
			en = u
			sec = a
	return sec

func bin_in() -> void:
	if arac:
		_in()
		return
	var a = yakin_araba()
	if a == null:
		return
	if a.trafik:
		oyun.araclar.erase(a.trafik)
		a.trafik = null
	arac = a
	arac.n.visibility_range_end = 0
	var on := Vector3(sin(arac.n.rotation.y), 0, cos(arac.n.rotation.y))
	if not _acik(arac.n.position, on, 8.0):
		if not _aciga_al(arac.n, 8.0):
			_aciga_al(arac.n, 2.0)
	hiz = 0.0
	oyun.yaw = arac.n.rotation.y
	oyun.egik = false
	oyun.durbun = false
	oyun.ates_basili = false
	oyun.bilgi("Sol parmak: gaz, fren ve direksiyon")

func _acik(p: Vector3, f: Vector3, onu: float) -> bool:
	for i in int(onu * 5) + 1:
		if _carpar(p + f * (i * 0.2), f) > 0:
			return false
	return true

## duvar dibine sıkışmış arabayı en yakın, önü açık yere alır
func _aciga_al(n: Node3D, onu: float) -> bool:
	for r in 40:
		for a in 16:
			var p := n.position + Vector3(sin(a * TAU / 16), 0, cos(a * TAU / 16)) * r * 0.5
			for don in [0.0, PI / 2, PI / 4, -PI / 4]:
				var y: float = n.rotation.y + don
				var f := Vector3(sin(y), 0, cos(y))
				if _acik(p, f, onu):
					n.position = p
					n.rotation.y = y
					return true
	return false

func _in() -> void:
	var sag := Vector3(-cos(arac.n.rotation.y), 0, sin(arac.n.rotation.y))
	var yer: Vector3 = arac.n.position
	for d in [sag * -1.7, sag * 1.7, sag * -2.6, sag * 2.6]:
		if not oyun.dolu(yer.x + d.x, yer.z + d.z, 0.3):
			oyun.poz = yer + d
			break
	arac.n.visible = true
	arac = null
	ic_gorunum = false
	kokpit.visible = false
	hiz = 0.0

## sürerken her kare
func sur(dt: float, gir: Vector2) -> void:
	var gaz := -gir.y
	if gaz > 0.15:
		hiz = move_toward(hiz, 22.0 * gaz, (7.0 if hiz >= 0 else 18.0) * dt)
	elif gaz < -0.15:
		hiz = move_toward(hiz, -6.0, (18.0 if hiz > 0 else 5.0) * dt)
	else:
		hiz = move_toward(hiz, 0.0, 4.0 * dt)
	direksiyon = move_toward(direksiyon, gir.x, dt * 4.0)
	var n: Node3D = arac.n
	var y: float = n.rotation.y - direksiyon * clampf(hiz / 6.0, -1.0, 1.0) * 1.7 * dt
	var f := Vector3(sin(y), 0, cos(y))
	var yeni := n.position + f * hiz * dt
	# yalnız daha çok saplanacaksa durur: duvar dibine park etmiş araba da çıkabilsin
	var simdi := _carpar(n.position, Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)))
	if _carpar(yeni, f) > simdi:
		if absf(hiz) > 9.0:
			oyun.yarala((absf(hiz) - 9.0) * 1.2)
		hiz = -hiz * 0.25
	else:
		n.position = yeni
		var donus := y - n.rotation.y
		n.rotation.y = y
		oyun.yaw += donus
	# bakış yavaşça arabanın arkasına döner
	if oyun.surukle <= -1.2:
		oyun.yaw = lerp_angle(oyun.yaw, n.rotation.y, minf(1.0, dt * 3.0))
		oyun.egim = lerpf(oyun.egim, -0.18, minf(1.0, dt * 2.0))
	oyun.poz = n.position
	if absf(hiz) > 4.0:
		for d in oyun.dusmanlar:
			if d.can > 0 and d.n.position.distance_to(n.position + f * 1.2 * signf(hiz)) < 1.7:
				d.can = 0
				oyun._olum(d, f * signf(hiz) * 2.0, 1.0)
				oyun.bilgi("Rakip etkisiz")
	simit.rotation.z = direksiyon * 1.9

func _carpar(p: Vector3, f: Vector3) -> int:
	var adet := 0
	var sag := Vector3(-f.z, 0, f.x)
	for u in [-1.9, 0.0, 1.9]:
		for v in [-0.75, 0.75]:
			var q: Vector3 = p + f * u + sag * v
			var k: int = oyun._k(q.x, q.z)
			if k < 0 or oyun.solid[k]:
				adet += 1
	return adet

func kamera(dt: float) -> void:
	var kam: Camera3D = oyun.kam
	var n: Node3D = arac.n
	n.visible = not ic_gorunum
	kokpit.visible = ic_gorunum
	var f: Vector3 = oyun._bakis()
	if ic_gorunum:
		kokpit.transform = n.transform
		kam.position = n.transform * Vector3(0.38, 1.32, -0.15)
		kam.look_at(kam.position + f)
		kam.fov = lerpf(kam.fov, 72.0, minf(1.0, dt * 8))
		return
	var bas := n.position + Vector3(0, 1.7, 0)
	var hedef := bas - f * 7.0 + Vector3(0, 0.8, 0)
	for i in range(1, 15):
		var p := bas.lerp(hedef, i / 14.0)
		if p.y < 3.0 and oyun.dolu(p.x, p.z, 0.15):
			hedef = bas.lerp(hedef, maxf(i - 1, 3) / 14.0) + Vector3(0, (14 - i) * 0.12, 0)
			break
	kam.position = hedef
	kam.look_at(bas + f * 6.0)
	kam.fov = lerpf(kam.fov, 62.0 + absf(hiz) * 0.5, minf(1.0, dt * 8))

func _parca(ust: Node3D, mesh: Mesh, yer: Vector3, renk: Color, don := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = 0.6
	mi.material_override = m
	mi.position = yer
	mi.rotation = don
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi

func _kutu(ust: Node3D, b: Vector3, yer: Vector3, renk: Color, don := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = b
	return _parca(ust, m, yer, renk, don)

func _kokpit_kur() -> void:
	kokpit = Node3D.new()
	add_child(kokpit)
	var koyu := Color(0.06, 0.065, 0.075)
	var deri := Color(0.12, 0.12, 0.13)
	_kutu(kokpit, Vector3(1.7, 0.22, 0.45), Vector3(0, 0.9, 0.85), deri)
	_kutu(kokpit, Vector3(1.6, 0.04, 1.0), Vector3(0, 0.82, 1.45), Color(0.25, 0.27, 0.3))
	_kutu(kokpit, Vector3(0.34, 0.12, 0.05), Vector3(0.38, 1.03, 0.66), koyu, Vector3(-0.3, 0, 0))
	_kutu(kokpit, Vector3(0.3, 0.19, 0.03), Vector3(-0.06, 0.95, 0.62), Color(0.1, 0.35, 0.55), Vector3(-0.2, 0, 0))
	for x in [-0.82, 0.82]:
		_kutu(kokpit, Vector3(0.08, 0.9, 0.08), Vector3(x, 1.37, 0.6), koyu, Vector3(-0.75, 0, 0))
		_kutu(kokpit, Vector3(0.1, 0.5, 1.9), Vector3(x * 1.05, 0.68, -0.15), deri)
	_kutu(kokpit, Vector3(1.66, 0.07, 1.2), Vector3(0, 1.68, -0.3), Color(0.16, 0.16, 0.17))
	_kutu(kokpit, Vector3(0.24, 0.09, 0.03), Vector3(0, 1.58, 0.35), koyu)
	simit = Node3D.new()
	simit.position = Vector3(0.38, 0.93, 0.5)
	kokpit.add_child(simit)
	var t := TorusMesh.new()
	t.inner_radius = 0.16
	t.outer_radius = 0.2
	_parca(simit, t, Vector3.ZERO, koyu, Vector3(PI / 2, 0, 0))
	_kutu(simit, Vector3(0.33, 0.04, 0.03), Vector3.ZERO, koyu)
	_kutu(simit, Vector3(0.04, 0.17, 0.03), Vector3(0, -0.08, 0), koyu)
	kokpit.visible = false

func _otobus_kur() -> void:
	for yol in oyun.H.get("otobus", []):
		var uz := 0.0
		for i in yol.size() - 1:
			uz += Vector2(yol[i][0], yol[i][1]).distance_to(Vector2(yol[i + 1][0], yol[i + 1][1]))
		if uz < 70.0 or otobusler.size() >= 3:
			continue
		var n := Node3D.new()
		add_child(n)
		# körüklü metrobüs
		for z in [4.6, -4.6]:
			_kutu(n, Vector3(2.55, 1.15, 8.6), Vector3(0, 0.95, z), Color(0.62, 0.66, 0.68))
			_kutu(n, Vector3(2.5, 1.0, 8.5), Vector3(0, 2.02, z), Color(0.07, 0.11, 0.16))
			for i in 5:
				_kutu(n, Vector3(2.56, 1.0, 0.09), Vector3(0, 2.02, z - 4.0 + i * 2.0), Color(0.62, 0.66, 0.68))
			_kutu(n, Vector3(2.55, 0.42, 8.6), Vector3(0, 2.73, z), Color(0.8, 0.82, 0.83))
			_kutu(n, Vector3(2.57, 0.22, 8.61), Vector3(0, 1.4, z), Color(0.1, 0.45, 0.25))
			for x in [-1.18, 1.18]:
				for dz in [-2.8, 2.8]:
					var c := CylinderMesh.new()
					c.top_radius = 0.5
					c.bottom_radius = 0.5
					c.height = 0.32
					_parca(n, c, Vector3(x, 0.5, z + dz), Color(0.04, 0.04, 0.045), Vector3(0, 0, PI / 2))
		_kutu(n, Vector3(2.3, 2.3, 0.7), Vector3(0, 1.75, 0), Color(0.14, 0.14, 0.15))
		otobusler.append({"n": n, "yol": yol, "uz": uz, "d": randf() * uz})

func _process(dt: float) -> void:
	for o in otobusler:
		o.d = fmod(o.d + 9.0 * dt, o.uz)
		var k: float = o.d
		var yol: Array = o.yol
		for i in yol.size() - 1:
			var a := Vector2(yol[i][0], yol[i][1])
			var b := Vector2(yol[i + 1][0], yol[i + 1][1])
			var l := a.distance_to(b)
			if k <= l and l > 0.01:
				var p := a.lerp(b, k / l)
				o.n.position = Vector3(p.x, 0, p.y)
				o.n.rotation.y = lerp_angle(o.n.rotation.y, atan2(b.x - a.x, b.y - a.y), minf(1.0, dt * 4.0))
				break
			k -= l
