# Araç sürme (joystickle), dönen tekerlek ve direksiyon, metrobüs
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
var duman: CPUParticles3D

## lastik dumanı: sert frende ve hızlı dönüşte arka tekerlerden
func _duman_kur() -> void:
	duman = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	g.gradient = gr
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = g
	q.material = m
	duman.mesh = q
	duman.amount = 36
	duman.lifetime = 0.8
	duman.local_coords = false
	duman.emitting = false
	duman.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	duman.emission_box_extents = Vector3(0.7, 0.05, 0.2)
	duman.direction = Vector3.UP
	duman.spread = 35.0
	duman.gravity = Vector3(0, 0.4, 0)
	duman.initial_velocity_min = 0.4
	duman.initial_velocity_max = 1.2
	duman.scale_amount_min = 0.7
	duman.scale_amount_max = 1.8
	duman.color = Color(0.78, 0.78, 0.8)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	duman.color_ramp = ramp
	add_child(duman)

func kur() -> void:
	_duman_kur()
	# binanın içine taşan park halindeki araçlar açığa alınır, yer yoksa kaldırılır
	for a in arabalar.duplicate():
		var f := Vector3(sin(a.n.rotation.y), 0, cos(a.n.rotation.y))
		if not a.trafik and _carpar(a.n.position, f, a.tip) > 0 and not _aciga_al(a.n, 2.0, a.tip):
			arabalar.erase(a)
			a.n.queue_free()
	_otobus_kur()
	_yollari_ac()

## trafik şeridinin ya da metrobüs hattının üstüne park edilmiş araçlar kaldırılır
func _yollari_ac() -> void:
	var seritler := []
	for k in oyun.kenar:
		var a: Vector2 = k[0]
		var b: Vector2 = k[1]
		var n := (b - a).normalized()
		var sag := Vector2(-n.y, n.x) * 1.6
		seritler.append([a + sag, b + sag, 1.9])
		seritler.append([a - sag, b - sag, 1.9])
	for yol in oyun.H.get("otobus", []):
		for i in yol.size() - 1:
			seritler.append([Vector2(yol[i][0], yol[i][1]), Vector2(yol[i + 1][0], yol[i + 1][1]), 2.6])
	for a in arabalar.duplicate():
		if a.trafik:
			continue
		var p := Vector2(a.n.position.x, a.n.position.z)
		for s in seritler:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) < s[2]:
				arabalar.erase(a)
				a.n.queue_free()
				break

## verilen noktanın bir aracın içine ne kadar girdiği (0: dışında)
func engel(p: Vector3, r: float, haric = null) -> float:
	if p.y > 1.4:
		return 0.0
	var en := 0.0
	for a in arabalar:
		var n: Node3D = a.n
		var dx := p.x - n.position.x
		var dz := p.z - n.position.z
		if absf(dx) > 4.0 or absf(dz) > 4.0 or is_same(a, arac) or (haric and is_same(a, haric)):
			continue
		var t: Dictionary = Arac.TIP[a.tip]
		en = maxf(en, _ic(dx, dz, n.rotation.y, t.uz + r, t.gen + r))
	for o in otobusler:
		var dx: float = p.x - o.n.position.x
		var dz: float = p.z - o.n.position.z
		if absf(dx) < 11.0 and absf(dz) < 11.0:
			en = maxf(en, _ic(dx, dz, o.n.rotation.y, 8.9 + r, 1.3 + r))
	return en

func _ic(dx: float, dz: float, aci: float, uz: float, gen: float) -> float:
	var s := sin(aci)
	var c := cos(aci)
	return maxf(0.0, minf(uz - absf(dx * s + dz * c), gen - absf(dx * c - dz * s)))

## sürülen aracın gövde noktalarından kaçı başka bir aracın içinde
func _arac_carpar(p: Vector3, f: Vector3) -> int:
	var t: Dictionary = Arac.TIP[arac.tip]
	var sag := Vector3(-f.z, 0, f.x)
	var adet := 0
	for u in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for v in [-1.0, 1.0]:
			if engel(p + f * (u * t.uz) + sag * (v * t.gen), 0.05) > 0.0:
				adet += 1
	return adet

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
			if _aciga_al(a.n, 6.0, tip) and a.n.position.distance_to(p) < 40 and engel(a.n.position, 2.0, a) == 0.0:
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
	oyun.bilgi("%s · joystick: ileri gaz, geri fren, yanlara direksiyon" % Arac.TIP[a.tip].ad)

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
	duman.emitting = false
	var n: Node3D = arac.n
	var sag := Vector3(-cos(n.rotation.y), 0, sin(n.rotation.y))
	var yer: Vector3 = n.position
	for d in [sag * -1.7, sag * 1.7, sag * -2.6, sag * 2.6]:
		if not oyun.dolu(yer.x + d.x, yer.z + d.z, 0.3):
			oyun.poz = yer + d
			break
	n.visible = true
	arac.birakildi = true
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
	duman.position = n.position - f * (t.uz * 0.7) + Vector3(0, 0.25, 0)
	duman.rotation.y = n.rotation.y
	duman.emitting = (gaz < -0.5 and hiz > 8.0) or (absf(direksiyon) > 0.75 and absf(hiz) > 14.0)

func _ilerle(n: Node3D, y: float, dt: float) -> bool:
	var f := Vector3(sin(y), 0, cos(y))
	var yeni_yer := n.position + f * hiz * dt
	# yalnız daha çok saplanacaksa durur: duvar dibine park etmiş araç da çıkabilsin
	var simdi := _carpar(n.position, Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)), arac.tip)
	if _carpar(yeni_yer, f, arac.tip) > simdi:
		return false
	var fs := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y))
	if _arac_carpar(yeni_yer, f) > _arac_carpar(n.position, fs):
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
	var parca := _otobus_mesh()
	for yol in oyun.H.get("otobus", []):
		var uz := 0.0
		for i in yol.size() - 1:
			uz += Vector2(yol[i][0], yol[i][1]).distance_to(Vector2(yol[i + 1][0], yol[i + 1][1]))
		if uz < 70.0 or otobusler.size() >= 3:
			continue
		var n := MeshInstance3D.new()
		n.mesh = parca
		add_child(n)
		var o := {"n": n, "yol": yol, "uz": uz, "d": randf() * uz, "yon": 1.0, "v": 9.0, "dur": 0.0, "tikali": 0.0}
		otobusler.append(o)
		_otobus_yerlestir(o, 1.0)

## körüklü metrobüs: tek ağ, iki ucu aynı (yön değiştirince dönmesi gerekmez)
func _otobus_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var govde := Color(0.62, 0.66, 0.68)
	var kutu := func(b: Vector3, yer: Vector3, renk: Color) -> void:
		var m := BoxMesh.new()
		m.size = b
		_birlestir(st, m, Transform3D(Basis(), yer), renk)
	var teker := CylinderMesh.new()
	teker.top_radius = 0.5
	teker.bottom_radius = 0.5
	teker.height = 0.32
	teker.radial_segments = 14
	teker.rings = 0
	for z in [4.6, -4.6]:
		kutu.call(Vector3(2.55, 1.15, 8.6), Vector3(0, 0.95, z), govde)
		kutu.call(Vector3(2.5, 1.0, 8.5), Vector3(0, 2.02, z), Color(0.07, 0.11, 0.16))
		for i in 5:
			kutu.call(Vector3(2.56, 1.0, 0.09), Vector3(0, 2.02, z - 4.0 + i * 2.0), govde)
		kutu.call(Vector3(2.55, 0.42, 8.6), Vector3(0, 2.73, z), Color(0.8, 0.82, 0.83))
		kutu.call(Vector3(2.57, 0.22, 8.61), Vector3(0, 1.4, z), Color(0.1, 0.45, 0.25))
		for x in [-1.18, 1.18]:
			for dz in [-2.8, 2.8]:
				_birlestir(st, teker, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x, 0.5, z + dz)), Color(0.04, 0.04, 0.045))
	kutu.call(Vector3(2.3, 2.3, 0.7), Vector3(0, 1.75, 0), Color(0.14, 0.14, 0.15))
	# iki uçta ön cam, farlar, tampon, hat tabelası ve aynalar
	for yon in [1.0, -1.0]:
		var z: float = yon * 8.92
		kutu.call(Vector3(2.3, 1.25, 0.05), Vector3(0, 1.95, z), Color(0.09, 0.15, 0.22))
		kutu.call(Vector3(0.05, 1.25, 0.06), Vector3(0, 1.95, z), Color(0.02, 0.02, 0.02))
		kutu.call(Vector3(1.5, 0.3, 0.06), Vector3(0, 2.75, z), Color(0.95, 0.55, 0.05))
		kutu.call(Vector3(2.6, 0.3, 0.2), Vector3(0, 0.5, z), Color(0.12, 0.12, 0.13))
		for x in [-0.95, 0.95]:
			kutu.call(Vector3(0.34, 0.18, 0.05), Vector3(x, 0.9, z), Color(1.0, 0.97, 0.82))
			kutu.call(Vector3(0.12, 0.36, 0.14), Vector3(x * 1.48, 2.0, z - yon * 0.15), Color(0.06, 0.06, 0.07))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.55
	var am := st.commit()
	am.surface_set_material(0, mat)
	return am

func _birlestir(st: SurfaceTool, m: PrimitiveMesh, t: Transform3D, renk: Color) -> void:
	var a := m.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_color(renk)
		st.set_normal(t.basis * a[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(t * a[Mesh.ARRAY_VERTEX][i])

func _otobus_yerlestir(o: Dictionary, k: float) -> void:
	var kalan_yol: float = o.d
	var yol: Array = o.yol
	for i in yol.size() - 1:
		var a := Vector2(yol[i][0], yol[i][1])
		var b := Vector2(yol[i + 1][0], yol[i + 1][1])
		var l := a.distance_to(b)
		if l > 0.01 and (kalan_yol <= l or i == yol.size() - 2):
			var p := a.lerp(b, clampf(kalan_yol / l, 0.0, 1.0))
			o.n.position = Vector3(p.x, 0, p.y)
			o.n.rotation.y = lerp_angle(o.n.rotation.y, atan2(b.x - a.x, b.y - a.y), k)
			return
		kalan_yol -= l

## önünde oyuncu ya da araç varsa durur
func _otobus_onu_kapali(o: Dictionary) -> int:
	var f: Vector3 = o.n.transform.basis.z * o.yon
	var yerler := []
	if oyun.ben and oyun.durum == "yer":
		yerler.append([oyun.poz, 2])
	for a in arabalar:
		if not is_same(a, arac):
			yerler.append([a.n.position, 1])
	for y in yerler:
		var g: Vector3 = y[0] - o.n.position
		var i := g.dot(f)
		if i > 6.0 and i < 17.0 and y[0].y < 2.0 and absf(g.x * f.z - g.z * f.x) < 2.0:
			return y[1]
	return 0

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	for o in otobusler:
		var onde := _otobus_onu_kapali(o)
		o.dur = maxf(0.0, o.dur - dt)
		o.v = move_toward(o.v, 0.0 if onde > 0 or o.dur > 0.0 else 9.0, dt * (16.0 if onde > 0 else 4.0))
		# araç yolu kapatıp beklerse geri döner; oyuncuyu bekler
		o.tikali = o.tikali + dt if onde == 1 else 0.0
		if o.tikali > 6.0:
			o.yon = -o.yon
			o.tikali = 0.0
		# hattın ucunda başa ışınlanmaz: durakta bekleyip geri gider
		o.d += o.v * o.yon * dt
		if o.d >= o.uz or o.d <= 0.0:
			o.d = clampf(o.d, 0.0, o.uz)
			o.yon = -o.yon
			o.dur = 3.0
		_otobus_yerlestir(o, minf(1.0, dt * 4.0))
