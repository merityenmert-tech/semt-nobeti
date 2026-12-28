# Kara ağı, kıyı (rıhtım / kayalık / kumsal) ve alçakta duran gerçek deniz yüzeyi
class_name Sahil
const DENIZ := -1.1
const TIP := {"arnavutkoy":"kumsal","avcilar":"kumsal","beylikduzu":"kumsal","maltepe":"kayalik","bakirkoy":"kayalik","zeytinburnu":"kayalik","kucukcekmece":"kayalik","sile":"kumsal","silivri":"kumsal","buyukcekmece":"kumsal","kartal":"kayalik","pendik":"kayalik","tuzla":"kayalik","adalar":"kayalik"}
const DALGA := {"arnavutkoy":1.5,"sile":1.5,"sariyer":0.8,"beykoz":0.8,"besiktas":0.8,"uskudar":0.85,"eyupsultan":0.3}
const H2 := 2.0

static func _ucgen(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	# ön yüz normale baksın (yoksa arka yüz sayılıp kararır)
	if (b - a).cross(c - a).dot(n) > 0.0:
		var g := b
		b = c
		c = g
	for p in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)

static func _dort(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_ucgen(st, a, b, c, n)
	_ucgen(st, a, c, d, n)

static func _mat(renk: Color, puruz: float, doku: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = puruz
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if doku:
		m.albedo_texture = doku
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.45, 0.45, 0.45)
	return m

static func _kaya() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 9
	s.rings = 5
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in a[Mesh.ARRAY_INDEX]:
		var p := v[i]
		var r := 0.72 + fposmod(sin(snappedf(p.x, 0.01) * 12.9 + snappedf(p.y, 0.01) * 78.2 + snappedf(p.z, 0.01) * 37.7) * 437.5, 1.0) * 0.55
		st.add_vertex(p * r * Vector3(1, 0.7, 1))
	st.generate_normals()
	return st.commit()

static func _egim(F: PackedFloat32Array, nx: int, ny: int, p: Vector3, yarim: Vector2) -> Vector3:
	var x := (p.x + yarim.x) / H2
	var y := (p.z + yarim.y) / H2
	var f := func(u: float, v: float) -> float:
		var i := clampi(int(u), 0, nx - 2)
		var j := clampi(int(v), 0, ny - 2)
		var s := clampf(u - i, 0, 1)
		var t := clampf(v - j, 0, 1)
		return lerpf(lerpf(F[j * nx + i], F[j * nx + i + 1], s), lerpf(F[(j + 1) * nx + i], F[(j + 1) * nx + i + 1], s), t)
	return Vector3(f.call(x + 1, y) - f.call(x - 1, y), 0, f.call(x, y + 1) - f.call(x, y - 1)).normalized()

static func _kum() -> Texture2D:
	var im := Image.create(256, 256, true, Image.FORMAT_RGB8)
	for j in 256:
		for i in 256:
			var v := randf_range(0.78, 1.0) - (0.25 if randf() > 0.985 else 0.0)
			im.set_pixel(i, j, Color(v, v, v))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

## oyun: ana sahne; su ve solid ızgaraları okunur, solid güncellenir
static func kur(oyun) -> Dictionary:
	var gw: int = oyun.gw
	var gh: int = oyun.gh
	var yarim: Vector2 = oyun.yarim
	var su: PackedByteArray = oyun.su
	var nx := int(ceil(yarim.x * 2.0 / H2)) + 1
	var ny := int(ceil(yarim.y * 2.0 / H2)) + 1
	# toplam alan tablosu ile yumuşatılmış su alanı
	var S := PackedInt32Array()
	S.resize((gw + 1) * (gh + 1))
	for j in gh:
		var sat := 0
		for i in gw:
			sat += su[j * gw + i]
			S[(j + 1) * (gw + 1) + i + 1] = S[j * (gw + 1) + i + 1] + sat
	var F := PackedFloat32Array()
	F.resize(nx * ny)
	for j in ny:
		for i in nx:
			var x0 := clampi(i * 2 - 3, 0, gw - 1)
			var x1 := clampi(i * 2 + 3, x0 + 1, gw)
			var y0 := clampi(j * 2 - 3, 0, gh - 1)
			var y1 := clampi(j * 2 + 3, y0 + 1, gh)
			var t := S[y1 * (gw + 1) + x1] - S[y0 * (gw + 1) + x1] - S[y1 * (gw + 1) + x0] + S[y0 * (gw + 1) + x0]
			F[j * nx + i] = float(t) / ((x1 - x0) * (y1 - y0))
	# bina altları her zaman kara
	for j in gh:
		for i in gw:
			var k := j * gw + i
			if oyun.solid[k] and not su[k]:
				var c := int(round(j / H2)) * nx + int(round(i / H2))
				if c < F.size():
					F[c] = minf(F[c], 0.3)
	for j in gh:
		for i in gw:
			if F[mini(int(round(j / H2)), ny - 1) * nx + mini(int(round(i / H2)), nx - 1)] > 0.5:
				oyun.solid[j * gw + i] = 1
				su[j * gw + i] = 1
	oyun.su = su

	var kara := SurfaceTool.new()
	kara.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parcalar: Array = []  # kıyı parçaları [a, b, denize doğru]
	var kose := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for j in ny - 1:
		var bas := -1
		for i in nx:
			var v := [1.0, 1.0, 1.0, 1.0]
			var tam := false
			if i < nx - 1:
				for q in 4:
					v[q] = F[(j + kose[q].y) * nx + i + kose[q].x]
				tam = v[0] <= 0.5 and v[1] <= 0.5 and v[2] <= 0.5 and v[3] <= 0.5
			if tam:
				if bas < 0:
					bas = i
				continue
			if bas >= 0:
				var a := Vector3(bas * H2 - yarim.x, 0, j * H2 - yarim.y)
				var b := Vector3(i * H2 - yarim.x, 0, j * H2 - yarim.y)
				_dort(kara, a, b, b + Vector3(0, 0, H2), a + Vector3(0, 0, H2), Vector3.UP)
				bas = -1
			if i >= nx - 1 or (v[0] > 0.5 and v[1] > 0.5 and v[2] > 0.5 and v[3] > 0.5):
				continue
			var cok: Array = []
			var gecis: Array = []
			for q in 4:
				var p0: Vector2i = kose[q]
				var p1: Vector2i = kose[(q + 1) % 4]
				var w0 := Vector3((i + p0.x) * H2 - yarim.x, 0, (j + p0.y) * H2 - yarim.y)
				var w1 := Vector3((i + p1.x) * H2 - yarim.x, 0, (j + p1.y) * H2 - yarim.y)
				var a0: float = v[q]
				var a1: float = v[(q + 1) % 4]
				if a0 <= 0.5:
					cok.append(w0)
				if (a0 <= 0.5) != (a1 <= 0.5):
					var p := w0.lerp(w1, (0.5 - a0) / (a1 - a0))
					cok.append(p)
					gecis.append([p, a0 <= 0.5])
			for q in range(1, cok.size() - 1):
				_ucgen(kara, cok[0], cok[q], cok[q + 1], Vector3.UP)
			var egim := Vector3(v[1] + v[2] - v[0] - v[3], 0, v[2] + v[3] - v[0] - v[1]).normalized()
			for q in gecis.size():
				if gecis[q][1]:
					parcalar.append([gecis[q][0], gecis[(q + 1) % gecis.size()][0], egim])
	# harita dışındaki kara (kaba)
	var z := -1400.0
	while z < 1400.0:
		var x := -1400.0
		while x < 1400.0:
			var x1 := x + 40.0
			var z1 := z + 40.0
			for r in [Rect2(x, z, 40, 40)]:
				var ic: Rect2 = Rect2(-yarim.x, -yarim.y, (nx - 1) * H2, (ny - 1) * H2)
				var cx := clampf(x + 20, -yarim.x + 2, yarim.x - 2)
				var cz := clampf(z + 20, -yarim.y + 2, yarim.y - 2)
				var k: int = oyun._k(cx, cz)
				if su[k]:
					continue
				var parts: Array = [r] if not r.intersects(ic) else [
					Rect2(x, z, 40, maxf(0, minf(z1, ic.position.y) - z)),
					Rect2(x, maxf(z, ic.end.y), 40, maxf(0, z1 - maxf(z, ic.end.y))),
					Rect2(x, maxf(z, ic.position.y), maxf(0, minf(x1, ic.position.x) - x), maxf(0, minf(z1, ic.end.y) - maxf(z, ic.position.y))),
					Rect2(maxf(x, ic.end.x), maxf(z, ic.position.y), maxf(0, x1 - maxf(x, ic.end.x)), maxf(0, minf(z1, ic.end.y) - maxf(z, ic.position.y)))]
				for p in parts:
					if p.size.x > 0 and p.size.y > 0:
						var a := Vector3(p.position.x, 0, p.position.y)
						_dort(kara, a, a + Vector3(p.size.x, 0, 0), a + Vector3(p.size.x, 0, p.size.y), a + Vector3(0, 0, p.size.y), Vector3.UP)
			x += 40.0
		z += 40.0

	# su alanı dokusu (köpük ve kum için)
	var im := Image.create(nx, ny, false, Image.FORMAT_L8)
	for j in ny:
		for i in nx:
			im.set_pixel(i, j, Color(F[j * nx + i], 0, 0))
	var kiyi := ImageTexture.create_from_image(im)
	var tip: String = TIP.get(oyun.ilce, "rihtim")

	var zm := ShaderMaterial.new()
	zm.shader = load("res://zemin.gdshader")
	var ham := Image.new()
	ham.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://veri/%s/zemin.dat" % oyun.ilce))
	ham.generate_mipmaps()
	zm.set_shader_parameter("zemin", ImageTexture.create_from_image(ham))
	for k in ["asfalt", "kaldirim"]:
		zm.set_shader_parameter(k, oyun._doku(k))
		zm.set_shader_parameter(k + "_n", oyun._normal(k, 4.0))
	zm.set_shader_parameter("kiyi", kiyi)
	zm.set_shader_parameter("yarim", yarim)
	zm.set_shader_parameter("kumsal", 1.0 if tip == "kumsal" else 0.0)
	kara.set_material(zm)
	oyun._ekle(kara.commit(), false)

	if parcalar.size() > 0:
		var duvar := SurfaceTool.new()
		duvar.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tas := SurfaceTool.new()
		tas.begin(Mesh.PRIMITIVE_TRIANGLES)
		var kayalar: Array[Transform3D] = []
		var babalar: Array[Transform3D] = []
		var yol := 0.0
		for p in parcalar:
			var a: Vector3 = p[0]
			var b: Vector3 = p[1]
			var n: Vector3 = p[2]
			var alt := Vector3(0, -3.2, 0)
			if tip == "kumsal":
				# denize doğru alçalan kum
				var na := _egim(F, nx, ny, a, yarim)
				var nb := _egim(F, nx, ny, b, yarim)
				_dort(duvar, a, b, b + nb * 7.0 + Vector3(0, -2.0, 0), a + na * 7.0 + Vector3(0, -2.0, 0), Vector3(n.x * 0.27, 0.96, n.z * 0.27))
				continue
			_dort(duvar, a, b, b + alt, a + alt, n)
			var i := n * -0.45
			var t := n * 0.12
			var y := Vector3(0, 0.12, 0)
			_dort(tas, a + i + y, b + i + y, b + t + y, a + t + y, Vector3.UP)
			_dort(tas, a + t + y, b + t + y, b + t - y * 2, a + t - y * 2, n)
			_dort(tas, a + i, b + i, b + i + y, a + i + y, -n)
			yol += a.distance_to(b)
			if tip == "kayalik":
				for q in 3:
					var yer := a.lerp(b, randf()) + n * randf_range(0.2, 3.2) + Vector3(0, DENIZ + randf_range(-0.45, 0.45), 0)
					var olc := randf_range(0.45, 1.05)
					kayalar.append(Transform3D(Basis.from_euler(Vector3(randf(), randf() * TAU, randf())).scaled(Vector3(olc, olc, olc)), yer))
			elif yol > 7.0:
				yol = 0.0
				babalar.append(Transform3D(Basis.IDENTITY, a - n * 0.22 + Vector3(0, 0.34, 0)))
		var kum := tip == "kumsal"
		duvar.set_material(_mat(Color(0.66, 0.52, 0.32) if kum else Color(0.42, 0.4, 0.36), 0.9, _kum() if kum else oyun._doku("tugla" if tip == "rihtim" else "beton")))
		oyun._ekle(duvar.commit())
		if not kum:
			tas.set_material(_mat(Color(0.72, 0.69, 0.62), 0.75, oyun._doku("beton")))
			oyun._ekle(tas.commit())
		var baba := CylinderMesh.new()
		baba.top_radius = 0.16
		baba.bottom_radius = 0.11
		baba.height = 0.46
		baba.radial_segments = 8
		baba.material = _mat(Color(0.07, 0.075, 0.085), 0.4)
		for takim in [[kayalar, _kaya()], [babalar, baba]]:
			if takim[0].is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = takim[1]
			if takim[1] != baba:
				mm.mesh.surface_set_material(0, _mat(Color(0.55, 0.52, 0.46), 0.9, oyun._doku("beton")))
			mm.instance_count = takim[0].size()
			for q in takim[0].size():
				mm.set_instance_transform(q, takim[0][q])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			oyun.add_child(mi)

	var sm := ShaderMaterial.new()
	sm.shader = load("res://su.gdshader")
	sm.set_shader_parameter("kiyi", kiyi)
	sm.set_shader_parameter("yarim", yarim)
	var deniz := PlaneMesh.new()
	deniz.size = Vector2(900, 900)
	deniz.subdivide_width = 130
	deniz.subdivide_depth = 130
	deniz.material = sm
	var d: MeshInstance3D = oyun._ekle(deniz, false)
	d.position.y = DENIZ
	# ufuktaki deniz (dalga ağı olmadan)
	for q in [[0, -925, 2800, 950], [0, 925, 2800, 950], [-925, 0, 950, 900], [925, 0, 950, 900]]:
		var p := PlaneMesh.new()
		p.size = Vector2(q[2], q[3])
		p.material = sm
		var m: MeshInstance3D = oyun._ekle(p, false)
		m.position = Vector3(q[0], DENIZ, q[1])
	return {"zemin": zm.get_shader_parameter("zemin"), "su": sm, "dalga": DALGA.get(oyun.ilce, 1.0), "var": parcalar.size() > 0}
