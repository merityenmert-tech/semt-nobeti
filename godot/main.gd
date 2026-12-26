extends Node3D
const KAHRAMAN := [["KAAN",0,"rifle","Timin lideri"],["ELİF",6,"sniper","Keskin nişancı"],["BARAN",2,"lmg","Ağır silahçı"],["ZEYNEP",7,"pistol","Sağlıkçı"],["ARDA",1,"rifle","Hızlı koşar"],["CEMAL",3,"pompa","Yakın dövüş"],["DENİZ",4,"av","İzci"],["YİĞİT",5,"sniper","Uzak mesafe"]]
const SILAH := {"rifle":["Piyade tüfeği",24,0.13,30,90.0,1.6],"sniper":["Keskin nişancı",110,1.1,5,220.0,2.4],"lmg":["Ağır makineli",21,0.1,100,80.0,3.5],"pistol":["Tabanca",26,0.28,15,50.0,1.0],"pompa":["Pompalı",95,0.8,6,32.0,2.6],"av":["Çifte",110,0.55,2,35.0,1.5]}
const SES := {"rifle":"rifle","lmg":"rifle","sniper":"sniper","pistol":"pistol","pompa":"shotgun","av":"shotgun"}

var H: Dictionary
var solid: PackedByteArray
var su: PackedByteArray
var gw: int
var gh: int
var yarim: Vector2
var yol_ag: AStarGrid2D
var kam: Camera3D
var hud: Control
var durum := "menu"  # menu, heli, atla, parasut, yer, bitti
var kahraman := 0
var ben: Asker
var poz := Vector3.ZERO
var yaw := 0.0
var egim := -0.1
var can := 100.0
var mermi := 30
var yedek := 120
var bekle := 0.0
var doldur := 0.0
var egik := false
var durbun := false
var oto := true
var ates_basili := false
var hareket := Vector2.ZERO
var dusmanlar: Array = []
var araclar: Array = []
var vapurlar: Array = []
var silah_mesh := {}
var sesler := {}
var heli: Node3D
var rotor: Node3D
var parasut: Node3D
var zaman := 0.0
var vurus := 0.0
var hasar := 0.0
var mesaj := ""
var mesaj_t := 0.0
var mermi_mat: StandardMaterial3D
var sinama := ""
var sabit_kamera := false

# ---------- kurulum ----------
func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sinama="):
			sinama = a.get_slice("=", 1)
	H = JSON.parse_string(FileAccess.get_file_as_string("res://veri/harita.json"))
	gw = int(H.gw)
	gh = int(H.gh)
	yarim = Vector2(H.hw, H.hh)
	solid = FileAccess.get_file_as_bytes("res://veri/solid.bin")
	su = FileAccess.get_file_as_bytes("res://veri/su.bin")
	_isik()
	_sehir()
	_yollar()
	for k in SILAH:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = 0.65
		m.roughness = 0.38
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		silah_mesh[k] = Veri.tek("silah_" + k, m)
	for k in ["rifle", "sniper", "pistol", "shotgun"]:
		sesler[k] = load("res://tex/ses_%s.mp3" % k)
	mermi_mat = StandardMaterial3D.new()
	mermi_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mermi_mat.albedo_color = Color(1.0, 0.8, 0.35)
	kam = Camera3D.new()
	kam.fov = 62
	kam.far = 1400
	add_child(kam)
	_trafik_kur()
	var katman := CanvasLayer.new()
	add_child(katman)
	hud = load("res://hud.gd").new()
	hud.oyun = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	katman.add_child(hud)
	poz = _bos_yer(Vector3.ZERO, 0, 120)
	if sinama != "":
		_sinama()

func _isik() -> void:
	var gk := ProceduralSkyMaterial.new()
	gk.sky_top_color = Color(0.22, 0.42, 0.74)
	gk.sky_horizon_color = Color(0.66, 0.74, 0.83)
	gk.ground_horizon_color = Color(0.62, 0.66, 0.7)
	gk.ground_bottom_color = Color(0.22, 0.21, 0.2)
	var sky := Sky.new()
	sky.sky_material = gk
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.15
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.8
	e.tonemap_exposure = 0.95
	e.fog_enabled = true
	e.fog_light_color = Color(0.66, 0.74, 0.83)
	e.fog_density = 0.0016
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, -137, 0)
	g.light_color = Color(1.0, 0.93, 0.82)
	g.light_energy = 1.05
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 90
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	g.shadow_bias = 0.06
	add_child(g)

func _doku(ad: String) -> Texture2D:
	return load("res://tex/%s.jpg" % ad)

func _normal(ad: String, guc: float) -> ImageTexture:
	var im: Image = _doku(ad).get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_L8)
	im.bump_map_to_normal_map(guc)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _ekle(m: Mesh, golge := true, uzaklik := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if not golge:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if uzaklik > 0:
		mi.visibility_range_end = uzaklik
	add_child(mi)
	return mi

func _sehir() -> void:
	var d := ShaderMaterial.new()
	d.shader = load("res://dunya.gdshader")
	for k in ["siva", "tugla", "kiremit", "beton"]:
		d.set_shader_parameter(k, _doku(k))
	d.set_shader_parameter("siva_n", _normal("siva", 3.0))
	d.set_shader_parameter("tugla_n", _normal("tugla", 5.0))
	d.set_shader_parameter("tabela", load("res://tex/tabela.png"))
	for m in Veri.mesh("dunya", d, 60.0).values():
		_ekle(m)
	for m in Veri.mesh("detay", d, 60.0).values():
		_ekle(m, false, 150.0)
	for m in Veri.mesh("ufuk", d, 400.0).values():
		_ekle(m, false)
	for m in Veri.mesh("uzak", d, 600.0).values():
		_ekle(m, false)
	var z := ShaderMaterial.new()
	z.shader = load("res://zemin.gdshader")
	z.set_shader_parameter("zemin", load("res://tex/zemin.jpg"))
	for k in ["asfalt", "kaldirim"]:
		z.set_shader_parameter(k, _doku(k))
		z.set_shader_parameter(k + "_n", _normal(k, 4.0))
	# harita dışı deniz/kara
	var im := Image.create(128, 128, false, Image.FORMAT_L8)
	for j in 128:
		for i in 128:
			var x := ((i + 0.5) / 128.0 * 2.0 - 1.0) * 1400.0
			var y := ((j + 0.5) / 128.0 * 2.0 - 1.0) * 1400.0
			var k := _k(clampf(x, -yarim.x + 1, yarim.x - 1), clampf(y, -yarim.y + 1, yarim.y - 1))
			im.set_pixel(i, j, Color.WHITE if su[k] else Color.BLACK)
	z.set_shader_parameter("su_harita", ImageTexture.create_from_image(im))
	z.set_shader_parameter("yarim", yarim)
	var p := PlaneMesh.new()
	p.size = Vector2(2800, 2800)
	p.material = z
	_ekle(p, false)

# ---------- ızgara ----------
func _k(x: float, z: float) -> int:
	var i := int(floor(x + yarim.x))
	var j := int(floor(z + yarim.y))
	if i < 0 or j < 0 or i >= gw or j >= gh:
		return -1
	return j * gw + i

func dolu(x: float, z: float, r := 0.4) -> bool:
	for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var k := _k(x + o.x, z + o.y)
		if k < 0 or solid[k]:
			return true
	return false

func _gorur(a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(Vector2(b.x - a.x, b.z - a.z).length()))
	for i in range(1, n):
		var k := _k(lerpf(a.x, b.x, float(i) / n), lerpf(a.z, b.z, float(i) / n))
		if k >= 0 and solid[k] and not su[k]:
			return false
	return true

func _bos_yer(merkez: Vector3, r0: float, r1: float) -> Vector3:
	for t in 4000:
		var a := randf() * TAU
		var r := randf_range(r0, r1 + t * 0.05)
		var x := merkez.x + cos(a) * r
		var z := merkez.z + sin(a) * r
		if not dolu(x, z, 1.2) and yol_ag.get_point_path(_h(x, z), _h(0, 0), true).size() > 0 if yol_ag else not dolu(x, z, 1.2):
			return Vector3(x, 0, z)
	return Vector3.ZERO

func _h(x: float, z: float) -> Vector2i:
	return Vector2i(clampi(int(floor((x + yarim.x) / 2.0)), 0, gw / 2 - 1), clampi(int(floor((z + yarim.y) / 2.0)), 0, gh / 2 - 1))

func _yollar() -> void:
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, gw / 2, gh / 2)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for j in gh / 2:
		for i in gw / 2:
			var k := j * 2 * gw + i * 2
			if solid[k] + solid[k + 1] + solid[k + gw] + solid[k + gw + 1] > 1:
				a.set_point_solid(Vector2i(i, j))
	yol_ag = a

# ---------- trafik ve vapur ----------
var dugum := {}
var kenar: Array = []

func _trafik_kur() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = 0.45
	mat.roughness = 0.22
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var govde := []
	for i in 5:
		govde.append(Veri.tek("arac%d" % i, mat))
	var i := 0
	for p in H.park:
		var m := _ekle(govde[i % 5], true, 180.0)
		m.position = Vector3(p[0], 0, p[1])
		m.rotation.y = p[2]
		i += 1
	for yol in H.yol:
		for s in range(yol.size() - 1):
			var a := Vector2(yol[s][0], yol[s][1])
			var b := Vector2(yol[s + 1][0], yol[s + 1][1])
			if a.distance_to(b) < 0.5:
				continue
			for p in [a, b]:
				if not dugum.has(p):
					dugum[p] = []
			dugum[a].append(b)
			dugum[b].append(a)
			if absf(a.x) < yarim.x and absf(a.y) < yarim.y:
				kenar.append([a, b])
	for n in 36:
		var e: Array = kenar.pick_random()
		var m := _ekle(govde[n % 5], true, 220.0)
		var c := {"a": e[0], "b": e[1], "s": randf() * e[0].distance_to(e[1]), "hiz": randf_range(6, 10), "v": 6.0, "n": m, "yaw": 0.0}
		araclar.append(c)
		_arac_yerlestir(c, 1.0)
	var vm := Veri.tek("vapur", mat)
	var im := Veri.tek("iz", mat)
	for h in H.hat:
		var v := Node3D.new()
		add_child(v)
		for m in [vm, im]:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			v.add_child(mi)
		vapurlar.append([v, h])

func _arac_yerlestir(c: Dictionary, k: float) -> void:
	var d: Vector2 = (c.b - c.a).normalized()
	var p: Vector2 = c.a + d * c.s + Vector2(-d.y, d.x) * 1.6
	var m: Node3D = c.n
	m.position = m.position.lerp(Vector3(p.x, 0, p.y), k)
	c.yaw = lerp_angle(c.yaw, atan2(d.x, d.y), k)
	m.rotation.y = c.yaw

func _trafik(dt: float) -> void:
	for c in araclar:
		var m: Node3D = c.n
		var ileri := Vector3(sin(c.yaw), 0, cos(c.yaw))
		var hedef: float = c.hiz
		var onde := [poz]
		for o in araclar:
			if o != c and cos(o.yaw - c.yaw) > 0.5:
				onde.append(o.n.position)
		for o in onde:
			var f: Vector3 = o - m.position
			var i := f.dot(ileri)
			if i > 0 and i < 11 and absf(f.x * ileri.z - f.z * ileri.x) < 1.9 and f.y < 3:
				hedef = minf(hedef, maxf(0.0, (i - 6.0) * 1.6))
		c.v += (hedef - c.v) * minf(1.0, dt * 3.5)
		c.s += c.v * dt
		var l: float = c.a.distance_to(c.b)
		while c.s > l:
			c.s -= l
			var se: Array = dugum[c.b].filter(func(n): return n != c.a)
			var sonraki: Vector2 = se.pick_random() if se.size() > 0 else c.a
			c.a = c.b
			c.b = sonraki
			l = maxf(c.a.distance_to(c.b), 0.5)
		_arac_yerlestir(c, minf(1.0, dt * 7.0))
	for i in vapurlar.size():
		var h: Array = vapurlar[i][1]
		var tur := fmod(zaman * 5.0 + i * 90.0, 2.0 * h[4])
		var ileri_mi: bool = tur < h[4]
		var d: float = tur if ileri_mi else 2.0 * h[4] - tur
		var v: Node3D = vapurlar[i][0]
		v.position = Vector3(h[0] + h[2] * d, sin(zaman * 1.1 + i * 2) * 0.1, h[1] + h[3] * d)
		v.rotation.y = atan2(h[2], h[3]) + (0.0 if ileri_mi else PI)

# ---------- oyun akışı ----------
func basla() -> void:
	var k: Array = KAHRAMAN[kahraman]
	ben = Asker.new()
	add_child(ben)
	ben.kur(k[1], k[2], silah_mesh[k[2]])
	mermi = SILAH[k[2]][3]
	yedek = mermi * 5
	can = 100
	_heli_kur()
	durum = "heli"
	var h := _bos_yer(Vector3.ZERO, 0, 100)
	poz = Vector3(h.x - 90, 110, h.z - 90)
	yaw = PI / 4
	egim = -0.5
	for i in 14:
		var a := Asker.new()
		add_child(a)
		var t: String = ["rifle", "rifle", "rifle", "pistol", "pompa", "lmg"].pick_random()
		a.kur([1, 2, 4, 5][i % 4], t, silah_mesh[t])
		a.position = _bos_yer(h, 35, 170)
		dusmanlar.append({"n": a, "can": 100.0 if i < 13 else 300.0, "yol": PackedVector2Array(), "t": randf(), "ates": randf_range(0.5, 2.0), "t2": t})
	bilgi("Helikopterden istediğin yerde ATLA")

func bilgi(s: String) -> void:
	mesaj = s
	mesaj_t = 4.0

func _kutu(ust: Node3D, boyut: Vector3, yer: Vector3, renk: Color, mesh: PrimitiveMesh = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if mesh == null:
		var b := BoxMesh.new()
		b.size = boyut
		mesh = b
	var mt := StandardMaterial3D.new()
	mt.albedo_color = renk
	mt.metallic = 0.3
	mt.roughness = 0.5
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mt
	m.mesh = mesh
	m.position = yer
	ust.add_child(m)
	return m

func _heli_kur() -> void:
	heli = Node3D.new()
	add_child(heli)
	var yesil := Color(0.2, 0.24, 0.18)
	var g := CapsuleMesh.new()
	g.radius = 1.25
	g.height = 6.0
	_kutu(heli, Vector3.ZERO, Vector3(0, 1.7, 0), yesil, g).rotation.x = PI / 2
	_kutu(heli, Vector3(0.45, 0.5, 5.0), Vector3(0, 2.1, -4.8), yesil)
	_kutu(heli, Vector3(0.12, 1.7, 0.8), Vector3(0, 3.0, -7.0), yesil)
	_kutu(heli, Vector3(1.9, 0.8, 1.2), Vector3(0, 2.1, 2.2), Color(0.08, 0.14, 0.2))
	for x in [-1.1, 1.1]:
		_kutu(heli, Vector3(0.12, 0.12, 3.6), Vector3(x, 0.2, 0), Color(0.07, 0.07, 0.07))
	rotor = Node3D.new()
	rotor.position.y = 3.3
	heli.add_child(rotor)
	for i in 4:
		var kanat := Node3D.new()
		kanat.rotation.y = i * PI / 2
		rotor.add_child(kanat)
		_kutu(kanat, Vector3(0.3, 0.04, 6.0), Vector3(0, 0, 3.1), Color(0.1, 0.1, 0.1))

func atla() -> void:
	if durum == "heli":
		durum = "atla"
		poz.y -= 2
		bilgi("Serbest düşüş · PARAŞÜT düğmesine bas")
	elif durum == "atla":
		_parasut_ac()

func _parasut_ac() -> void:
	durum = "parasut"
	parasut = Node3D.new()
	add_child(parasut)
	for i in 10:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var halka := [[2.6, 4.0], [2.0, 4.8], [1.0, 5.3], [0.0, 5.45]]
		for j in 3:
			var p := []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = q[0] * TAU / 10.0
				p.append(Vector3(sin(a) * halka[q[1]][0], halka[q[1]][1], cos(a) * halka[q[1]][0]))
			for x in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[x])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.82, 0.04, 0.07) if i % 2 else Color(0.93, 0.93, 0.9)
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.roughness = 0.8
		mi.material_override = mt
		parasut.add_child(mi)
		var a := i * TAU / 10.0
		var uc := Vector3(sin(a) * 2.6, 4.0, cos(a) * 2.6)
		var ip := _kutu(parasut, Vector3(0.015, 0.015, uc.distance_to(Vector3(0, 1.5, 0))), (uc + Vector3(0, 1.5, 0)) / 2.0, Color(0.1, 0.1, 0.1))
		ip.look_at_from_position(ip.position, uc, Vector3.RIGHT)

# ---------- her kare ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	zaman += dt
	mesaj_t -= dt
	vurus -= dt
	hasar -= dt
	_trafik(dt)
	if durum == "menu":
		var a := zaman * 0.06
		kam.position = poz + Vector3(sin(a) * 30, 16, cos(a) * 30)
		kam.look_at(poz + Vector3(0, 4, 0))
		return
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var sag := Vector3(-f.z, 0, f.x)
	var gir := hareket
	gir.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	gir.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	gir = gir.limit_length(1.0)
	var dx := sag * gir.x - f * gir.y
	if rotor:
		rotor.rotate_y(dt * 17)
	if durum == "heli":
		poz += Vector3(1, 0, 1).normalized() * 11.0 * dt
		heli.position = poz
		heli.rotation.y = PI / 4
		ben.visible = false
		if poz.x > yarim.x * 0.6 or poz.z > yarim.y * 0.6:
			atla()
	else:
		ben.visible = true
		if heli:
			heli.position += Vector3(1, 0, 1).normalized() * 16.0 * dt
			if heli.position.distance_to(poz) > 400:
				heli.queue_free()
				heli = null
				rotor = null
	if durum == "atla" or durum == "parasut":
		var dusus := 6.0 if durum == "parasut" else 30.0
		poz += dx * (9.0 if durum == "parasut" else 16.0) * dt
		poz.y -= dusus * dt
		if durum == "atla" and poz.y < 45:
			_parasut_ac()
		if poz.y < 25 and dolu(poz.x, poz.z, 0.6):
			var h := _bos_yer(Vector3(poz.x, 0, poz.z), 0, 15)
			poz.x = move_toward(poz.x, h.x, dt * 10)
			poz.z = move_toward(poz.z, h.z, dt * 10)
		if poz.y <= 0:
			poz.y = 0
			if dolu(poz.x, poz.z, 0.5):
				poz = _bos_yer(poz, 0, 20)
			durum = "yer"
			if parasut:
				parasut.queue_free()
				parasut = null
			egim = -0.1
			bilgi("İndin. Bölgeyi temizle!")
		ben.oyna("idle", 0)
	elif durum == "yer":
		var hiz := 1.6 if (egik or durbun) else (4.6 if gir.length() > 0.75 else 1.8)
		var eski := poz
		if gir.length() > 0.12:
			var d := dx.normalized() * hiz * dt
			if not dolu(poz.x + d.x, poz.z):
				poz.x += d.x
			if not dolu(poz.x, poz.z + d.z):
				poz.z += d.z
		var gercek := eski.distance_to(poz) / maxf(dt, 0.001)
		if egik:
			ben.oyna("crouch", 0)
		elif gercek > 2.8:
			ben.oyna("run", gercek)
		elif gercek > 0.2:
			ben.oyna("walk", gercek)
		else:
			ben.oyna("idle", 0)
		_silah(dt)
		_dusman(dt)
	ben.position = poz
	ben.rotation.y = yaw
	ben.nisan = clampf(egim + 0.05, -0.6, 0.6)
	if parasut:
		parasut.position = poz
		parasut.rotation.y = yaw
	if not sabit_kamera:
		_kamera(dt)

func _bakis() -> Vector3:
	return Vector3(sin(yaw) * cos(egim), sin(egim), cos(yaw) * cos(egim))

func _kamera(dt: float) -> void:
	var f := _bakis()
	var sag := Vector3(-cos(yaw), 0, sin(yaw))
	var boy := 1.1 if egik else 1.6
	var bas := poz + Vector3(0, boy, 0)
	var uzak := 3.4
	var yana := 0.7
	if durum == "heli":
		uzak = 17.0
		yana = 0.0
		bas.y += 3
	elif durum != "yer":
		uzak = 9.0
		yana = 0.0
		bas.y += 2
	if durbun:
		uzak = 0.9
		yana = 0.5
	var hedef := bas + sag * yana - f * uzak
	if durum == "yer":
		# kamera duvarın içine girmesin
		for i in range(1, 13):
			var p := bas.lerp(hedef, i / 12.0)
			if p.y < 3.0 and dolu(p.x, p.z, 0.15):
				hedef = bas.lerp(hedef, (i - 1) / 12.0)
				break
		hedef.y = maxf(hedef.y, 0.3)
	kam.position = hedef
	kam.look_at(hedef + f)
	kam.fov = lerpf(kam.fov, 24.0 if durbun else 62.0, minf(1.0, dt * 10))

# ---------- silah ve düşman ----------
func _ses(ad: String, yer: Vector3, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = sesler[ad]
	p.unit_size = 12
	p.volume_db = db
	p.pitch_scale = randf_range(0.95, 1.05)
	add_child(p)
	p.position = yer
	p.finished.connect(p.queue_free)
	p.play()

func _iz(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 1:
		return
	var m := MeshInstance3D.new()
	var k := BoxMesh.new()
	k.size = Vector3(0.025, 0.025, minf(a.distance_to(b), 6.0))
	k.material = mermi_mat
	m.mesh = k
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.look_at_from_position(a.lerp(b, randf_range(0.25, 0.7)), b)
	var i := OmniLight3D.new()
	i.light_color = Color(1.0, 0.7, 0.3)
	i.omni_range = 6
	add_child(i)
	i.position = a
	get_tree().create_timer(0.05).timeout.connect(func():
		m.queue_free()
		i.queue_free())

func _hedefle(dt: float) -> void:
	var en := 0.22
	var hy := yaw
	var he := egim
	var menzil: float = SILAH[ben.tur][4]
	for d in dusmanlar:
		if d.can <= 0:
			continue
		var p: Vector3 = d.n.position + Vector3(0, 1.3, 0)
		var f := p - kam.position
		if f.length() > menzil or not _gorur(poz, d.n.position):
			continue
		var a := f.normalized().angle_to(_bakis())
		if a < en:
			en = a
			hy = atan2(f.x, f.z)
			he = atan2(f.y, Vector2(f.x, f.z).length())
	yaw = lerp_angle(yaw, hy, minf(1.0, dt * 7))
	egim = lerpf(egim, he, minf(1.0, dt * 7))

func _silah(dt: float) -> void:
	var s: Array = SILAH[ben.tur]
	bekle -= dt
	if doldur > 0:
		doldur -= dt
		if doldur <= 0:
			var n := mini(s[3] - mermi, yedek)
			mermi += n
			yedek -= n
		return
	if oto:
		_hedefle(dt)
	var basili := ates_basili or Input.is_key_pressed(KEY_SPACE)
	if not basili or bekle > 0:
		return
	if mermi <= 0:
		yeniden_doldur()
		return
	mermi -= 1
	bekle = s[2]
	var o := kam.position
	var f := _bakis()
	var son: Vector3 = o + f * s[4]
	var t := 3.0
	while t < s[4]:
		var p := o + f * t
		var k := _k(p.x, p.z)
		if p.y < 0 or (k >= 0 and solid[k] and not su[k] and p.y < 7.0):
			son = p
			break
		t += 0.5
	var vurulan = null
	var en := o.distance_to(son)
	var kafa := false
	for d in dusmanlar:
		if d.can <= 0:
			continue
		var y := Geometry3D.get_closest_points_between_segments(o, son, d.n.position + Vector3(0, 0.15, 0), d.n.position + Vector3(0, 1.72, 0))
		if y[0].distance_to(y[1]) < 0.38 and o.distance_to(y[0]) < en:
			en = o.distance_to(y[0])
			vurulan = d
			kafa = y[1].y > 1.5
	if vurulan:
		son = o + f * en
		vurulan.can -= s[1] * (2.2 if kafa else 1.0)
		vurus = 0.2
		if vurulan.can <= 0:
			_olum(vurulan)
			bilgi("Kafadan!" if kafa else "Rakip etkisiz")
	var namlu := ben.silah.global_transform * Vector3(0, 0, 0.75)
	_iz(namlu, son)
	_ses(SES[ben.tur], namlu, 0.0)

func yeniden_doldur() -> void:
	if ben and doldur <= 0 and yedek > 0 and mermi < SILAH[ben.tur][3]:
		doldur = SILAH[ben.tur][5]

func _olum(d: Dictionary) -> void:
	var a: Asker = d.n
	a.oynatici.pause()
	var tw := create_tween()
	tw.tween_property(a, "rotation:x", -PI / 2, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(a, "position:y", 0.18, 0.55)
	a.silah.visible = false
	if dusmanlar.all(func(x): return x.can <= 0):
		durum = "bitti"
		bilgi("GÖREV TAMAMLANDI")

func _dusman(dt: float) -> void:
	for d in dusmanlar:
		if d.can <= 0:
			continue
		var a: Asker = d.n
		var f := poz - a.position
		var u := f.length()
		var yakin := u < 110
		a.visible = u < 160
		a.iskelet.process_mode = Node.PROCESS_MODE_INHERIT if yakin else Node.PROCESS_MODE_DISABLED
		a.oynatici.active = yakin
		d.t -= dt
		var gorur := u < 55 and _gorur(a.position, poz)
		var yurur := false
		if gorur and u < 30:
			a.rotation.y = lerp_angle(a.rotation.y, atan2(f.x, f.z), minf(1.0, dt * 6))
			a.nisan = 0.0
			d.ates -= dt
			if d.ates <= 0:
				d.ates = randf_range(0.6, 1.6)
				_ses(SES[d.t2], a.position + Vector3(0, 1.4, 0), -3.0)
				var tutar := randf() < clampf(0.65 - u * 0.016 - (0.15 if egik else 0.0), 0.08, 0.6)
				_iz(a.position + Vector3(0, 1.3, 0) + f.normalized() * 0.6, poz + Vector3(0 if tutar else randf_range(-1.5, 1.5), 1.2, 0 if tutar else randf_range(-1.5, 1.5)))
				if tutar:
					can -= 7
					hasar = 0.35
					if can <= 0:
						durum = "bitti"
						bilgi("VURULDUN")
		elif u < 75:
			if d.t <= 0:
				d.t = randf_range(1.0, 2.0)
				d.yol = yol_ag.get_point_path(_h(a.position.x, a.position.z), _h(poz.x, poz.z), true)
				if d.yol.size() > 0:
					d.yol.remove_at(0)
			if d.yol.size() > 0:
				var hedef := Vector2(d.yol[0].x * 2 - yarim.x + 1, d.yol[0].y * 2 - yarim.y + 1)
				var y := Vector3(hedef.x, 0, hedef.y) - a.position
				if y.length() < 0.5:
					d.yol.remove_at(0)
				else:
					var adim := y.normalized() * 1.5 * dt
					a.position += adim
					a.rotation.y = lerp_angle(a.rotation.y, atan2(y.x, y.z), minf(1.0, dt * 8))
					yurur = true
		a.oyna("walk" if yurur else "idle", 1.5)

func kalan() -> int:
	return dusmanlar.filter(func(x): return x.can > 0).size()

# ---------- otomatik sınama (yalnız geliştirme) ----------
func _kare(ad: String, n := 30) -> void:
	# çizim yalnız kayıttan önce açık (--fixed-fps ile çalışır)
	RenderingServer.render_loop_enabled = false
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("kare ", ad)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [sinama, ad])

func _sinama() -> void:
	await _kare("menu", 5)
	basla()
	await _kare("heli", 8)
	atla()
	_parasut_ac()
	poz = _bos_yer(Vector3.ZERO, 0, 60) + Vector3(0, 30, 0)
	egim = -0.35
	await _kare("parasut", 4)
	poz.y = 0
	await _kare("yer", 20)
	var d: Dictionary = dusmanlar[0]
	d.can = 9999.0
	var y := yaw
	for a in 24:
		var p := poz + Vector3(sin(a * TAU / 24), 0, cos(a * TAU / 24)) * 7.0
		if not dolu(p.x, p.z, 1.0) and _gorur(poz, p):
			y = a * TAU / 24
			d.n.position = p
			break
	yaw = y
	oto = true
	ates_basili = true
	await _kare("catisma", 12)
	ates_basili = false
	oto = false
	yaw = y + 2.6
	egim = 0.0
	await _kare("yakin", 6)
	sabit_kamera = true
	ben.rotation.y = yaw
	var on := Vector3(sin(ben.rotation.y), 0, cos(ben.rotation.y))
	var yn := Vector3(on.z, 0, -on.x)
	kam.fov = 34
	kam.position = poz + on * 3.2 + yn * 1.8 + Vector3(0, 1.5, 0)
	kam.look_at(poz + Vector3(0, 1.0, 0))
	await _kare("portre", 6)
	kam.position = poz - yn * 3.4 + on * 0.4 + Vector3(0, 1.3, 0)
	kam.look_at(poz + Vector3(0, 1.0, 0))
	await _kare("yan", 3)
	egik = true
	await _kare("egik", 30)
	egik = false
	sabit_kamera = false
	kam.fov = 62
	var c: Dictionary = araclar[0]
	poz = _bos_yer(c.n.position, 6, 12)
	yaw = atan2(c.n.position.x - poz.x, c.n.position.z - poz.z)
	await _kare("yol", 3)
	for k in 6000:
		var p := _bos_yer(Vector3.ZERO, 0, 330)
		var bulundu := false
		for a in 12:
			var q := p + Vector3(sin(a * TAU / 12), 0, cos(a * TAU / 12)) * 12.0
			var i := _k(q.x, q.z)
			if i >= 0 and su[i]:
				poz = p
				yaw = a * TAU / 12
				bulundu = true
				break
		if bulundu:
			break
	await _kare("deniz", 6)
	print("sinama bitti, rakip=", kalan(), " can=", can)
	get_tree().quit()
