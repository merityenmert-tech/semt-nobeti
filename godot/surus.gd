# Araç sürme (ayrı gaz / fren / yön düğmeleri), dönen tekerlek ve direksiyon, metrobüs
class_name Surus
extends Node3D
var oyun
var arabalar: Array = []   # {"n":düğüm, "trafik":sözlük veya null, "tip":ad, "renk":Color}
var arac = null            # sürülen araç
var hiz := 0.0
var direksiyon := 0.0
var teker_aci := 0.0
var ic_gorunum := false
var model: Node3D          # sürülen aracın parçalı görünümü
var otobusler: Array = []

func kur() -> void:
	# binanın içine taşan park halindeki araçlar açığa alınır, yer yoksa kaldırılır
	for a in arabalar.duplicate():
		var f := Vector3(sin(a.n.rotation.y), 0, cos(a.n.rotation.y))
		if not a.trafik and _carpar(a.n.position, f, a.tip) > 0 and not _aciga_al(a.n, 2.0, a.tip):
			arabalar.erase(a)
			a.n.queue_free()
	_otobus_kur()

## yeni bir araç koyar; renk verilmezse türüne uygun seçilir
func yeni(tip: String, yer: Vector3, aci: float, renk = null) -> Dictionary:
	if renk == null:
		renk = Arac.SARI if tip == "taksi" else Arac.BOYA.pick_random()
	var n := Arac.tek(tip, renk)
	oyun.add_child(n)
	n.position = yer
	n.rotation.y = aci
	n.visibility_range_end = 170.0
	var a := {"n": n, "trafik": null, "tip": tip, "renk": renk}
	arabalar.append(a)
	return a

## inilen yerin yakınına motosiklet, ATV ve araba
func yakina(p: Vector3) -> void:
	for tip in ["motosiklet", "pikap", "atv"]:
		for t in 30:
			var q: Vector3 = oyun._bos_yer(p, 6, 22)
			var a := yeni(tip, q, randf() * TAU)
			if _aciga_al(a.n, 6.0, tip) and a.n.position.distance_to(p) < 40:
				break
			arabalar.erase(a)
			a.n.queue_free()

func yakin_araba():
	var en := 3.4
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
	var n: Node3D = a.n
	var on := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
	if not _acik(n.position, on, 8.0, a.tip):
		if not _aciga_al(n, 8.0, a.tip):
			_aciga_al(n, 2.0, a.tip)
	model = Arac.surulen(a.tip, a.renk)
	add_child(model)
	model.transform = n.transform
	n.visible = false
	hiz = 0.0
	direksiyon = 0.0
	oyun.yaw = n.rotation.y
	oyun.egim = -0.18
	oyun.egik = false
	oyun.durbun = false
	oyun.ates_basili = false
	oyun.bilgi("%s · GAZ, FREN ve ok düğmeleriyle sür" % Arac.TIP[a.tip].ad)

func _acik(p: Vector3, f: Vector3, onu: float, tip: String) -> bool:
	for i in int(onu * 5) + 1:
		if _carpar(p + f * (i * 0.2), f, tip) > 0:
			return false
	return true

## duvar dibine sıkışmış aracı en yakın, önü açık yere alır
func _aciga_al(n: Node3D, onu: float, tip: String) -> bool:
	for r in 40:
		for a in 16:
			var p := n.position + Vector3(sin(a * TAU / 16), 0, cos(a * TAU / 16)) * r * 0.5
			for don in [0.0, PI / 2, PI / 4, -PI / 4]:
				var y: float = n.rotation.y + don
				var f := Vector3(sin(y), 0, cos(y))
				if _acik(p, f, onu, tip):
					n.position = p
					n.rotation.y = y
					return true
	return false

func _in() -> void:
	var n: Node3D = arac.n
	var sag := Vector3(-cos(n.rotation.y), 0, sin(n.rotation.y))
	var yer: Vector3 = n.position
	for d in [sag * -1.7, sag * 1.7, sag * -2.6, sag * 2.6]:
		if not oyun.dolu(yer.x + d.x, yer.z + d.z, 0.3):
			oyun.poz = yer + d
			break
	n.visible = true
	model.queue_free()
	model = null
	arac = null
	ic_gorunum = false
	hiz = 0.0
	oyun.ben.in_araçtan()

## sürerken her kare. gir.x: yön, gir.y: eksi gaz, artı fren/geri
func sur(dt: float, gir: Vector2) -> void:
	var t: Dictionary = Arac.TIP[arac.tip]
	var gaz := -gir.y
	if gaz > 0.15:
		hiz = move_toward(hiz, t.hiz * gaz, (t.ivme if hiz >= 0 else 20.0) * dt * (1.0 - clampf(hiz / t.hiz, 0.0, 1.0) * 0.6))
	elif gaz < -0.15:
		hiz = move_toward(hiz, -7.0, (22.0 if hiz > 0 else 6.0) * dt)
	else:
		hiz = move_toward(hiz, 0.0, 3.5 * dt)
	direksiyon = move_toward(direksiyon, gir.x, dt * (3.0 if absf(gir.x) > 0.1 else 5.0))
	var n: Node3D = arac.n
	# hızlandıkça direksiyon yumuşar: yüksek hızda savrulmaz
	var tutus: float = clampf(hiz / 5.0, -1.0, 1.0) * t.don / (1.0 + maxf(0.0, absf(hiz) - 10.0) * 0.045)
	var y: float = n.rotation.y - direksiyon * tutus * dt
	var oldu := _ilerle(n, y, dt)
	if not oldu and absf(hiz) > 0.3:
		# duvara değince geri sekmez, duvar boyunca kayar
		for a in [0.12, -0.12, 0.3, -0.3, 0.55, -0.55]:
			if _ilerle(n, y + a, dt):
				oldu = true
				hiz *= 1.0 - absf(a) * dt * 4.0
				break
		if not oldu:
			if absf(hiz) > 12.0:
				oyun.yarala((absf(hiz) - 12.0) * 1.0)
			hiz = -hiz * 0.15
	# bakış arabanın arkasında kalır (parmakla bakılıyorsa karışmaz)
	if oyun.surukle <= -1.0:
		oyun.yaw = lerp_angle(oyun.yaw, n.rotation.y + (PI if hiz < -1.0 else 0.0) * 0.0, minf(1.0, dt * 4.0))
		oyun.egim = lerpf(oyun.egim, -0.18, minf(1.0, dt * 2.0))
	oyun.poz = n.position
	var f := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
	if absf(hiz) > 4.0:
		for d in oyun.dusmanlar:
			if d.can > 0 and d.n.position.distance_to(n.position + f * t.uz * 0.7 * signf(hiz)) < 1.7:
				d.can = 0
				oyun._olum(d, f * signf(hiz) * 2.0, 1.0)
				oyun.bilgi("Rakip etkisiz")
	_parcalar(dt, t)

func _ilerle(n: Node3D, y: float, dt: float) -> bool:
	var f := Vector3(sin(y), 0, cos(y))
	var yeni_yer := n.position + f * hiz * dt
	# yalnız daha çok saplanacaksa durur: duvar dibine park etmiş araç da çıkabilsin
	var simdi := _carpar(n.position, Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)), arac.tip)
	if _carpar(yeni_yer, f, arac.tip) > simdi:
		return false
	n.position = yeni_yer
	oyun.yaw += y - n.rotation.y
	n.rotation.y = y
	return true

func _parcalar(dt: float, t: Dictionary) -> void:
	var n: Node3D = arac.n
	model.transform = n.transform
	if arac.tip == "motosiklet":
		# virajda yatar
		model.rotation.z = direksiyon * clampf(absf(hiz) / 18.0, 0.0, 1.0) * 0.42
	teker_aci = fmod(teker_aci + hiz * dt / 0.34, TAU)
	for p in model.get_children():
		var ilk: Transform3D = p.get_meta("ilk")
		var ad := str(p.name)
		if ad.begins_with("teker"):
			var yon := -direksiyon * 0.5 if ad.begins_with("tekerO") else 0.0
			p.transform = Transform3D(Basis(Vector3.UP, yon) * Basis(Vector3.RIGHT, teker_aci), ilk.origin)
		elif ad == "direksiyon":
			if arac.tip in ["motosiklet", "atv"]:
				p.transform = Transform3D(Basis(Vector3.UP, -direksiyon * 0.42), ilk.origin)
			else:
				p.transform = ilk * Transform3D(Basis(Vector3.BACK, direksiyon * 2.4), Vector3.ZERO)

## sürücünün koltuğa oturuşu (kamera içten bakarken gizlenir)
func surucu() -> void:
	var t: Dictionary = Arac.TIP[arac.tip]
	var d: Node3D = model.get_node("direksiyon")
	var motor: bool = arac.tip in ["motosiklet", "atv"]
	oyun.ben.otur(model.transform * t.koltuk, arac.n.rotation.y, t.ayak, d.get_meta("ilk").origin - t.koltuk, direksiyon * (0.42 if motor else 2.4), motor)
	oyun.ben.visible = not ic_gorunum

func _carpar(p: Vector3, f: Vector3, tip := "sedan") -> int:
	var t: Dictionary = Arac.TIP[tip]
	var adet := 0
	var sag := Vector3(-f.z, 0, f.x)
	var uz: float = t.uz - 0.2
	var gen: float = t.gen - 0.08
	for u in [-uz, 0.0, uz]:
		for v in [-gen, gen]:
			var q: Vector3 = p + f * u + sag * v
			var k: int = oyun._k(q.x, q.z)
			if k < 0 or oyun.solid[k]:
				adet += 1
	return adet

func kamera(dt: float) -> void:
	var kam: Camera3D = oyun.kam
	var n: Node3D = arac.n
	var t: Dictionary = Arac.TIP[arac.tip]
	var f: Vector3 = oyun._bakis()
	if ic_gorunum:
		var ileri := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
		kam.position = model.transform * (t.koltuk + Vector3(0, 0.76, 0)) + ileri * (-0.04 if arac.tip != "motosiklet" else 0.25)
		kam.look_at(kam.position + f)
		kam.fov = lerpf(kam.fov, 75.0, minf(1.0, dt * 8))
		return
	var bas := n.position + Vector3(0, 1.6, 0)
	var hedef: Vector3 = bas - f * t.kam + Vector3(0, 0.7, 0)
	for i in range(1, 15):
		var p := bas.lerp(hedef, i / 14.0)
		if p.y < 4.0 and oyun.dolu(p.x, p.z, 0.15):
			hedef = bas.lerp(hedef, maxf(i - 1, 3) / 14.0) + Vector3(0, (14 - i) * 0.12, 0)
			break
	kam.position = hedef
	kam.look_at(bas + f * 6.0)
	kam.fov = lerpf(kam.fov, 62.0 + absf(hiz) * 0.45, minf(1.0, dt * 8))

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
