# Binaların zemin katı: gerçek ayak izinde duvarlar, açık kapı, içeride zemin, tavan ve eşya
class_name Bina
const DUVAR := ["e2d3b5","c98a6a","d9b36c","a9bcc4","e8e2d8","b7786a","8fa89a","d8c3a5","c2c0bc"]
const T := 3.1

static func _dort(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, renk := Color.WHITE, mat := 0) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_color(renk)
		st.set_uv(Vector2(mat, 0))
		st.add_vertex(p)

static func _mat(renk: Color, isik := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if isik > 0:
		m.emission_enabled = true
		m.emission = renk
		m.emission_energy_multiplier = isik
	return m

## döndürür: iç kare ızgarası (1 = bina içi) ve iç noktalar
static func kur(oyun, dis: Material) -> Dictionary:
	var ic := PackedByteArray()
	ic.resize(oyun.gw * oyun.gh)
	var odalar: Array[Vector3] = []
	var kapilar: Array = []
	var kapi_no: Array = []  # bina sırasıyla [kapı kenarı, genişlik]
	var parcalar := {}  # hücre -> [dış, sıva, zemin, tavan, ahşap, lamba]
	# iç duvar ve tavan: merdiven boşluğu ve pencereler için kesilebilir
	var kesilen: Array[ShaderMaterial] = []
	for r in [[Color(0.78, 0.74, 0.66), 0.12], [Color(0.8, 0.79, 0.75), 0.1]]:
		var sm := ShaderMaterial.new()
		sm.shader = load("res://ic_duvar.gdshader")
		sm.set_shader_parameter("renk", r[0])
		sm.set_shader_parameter("isik", r[1])
		kesilen.append(sm)
	var mats := [dis, kesilen[0], _mat(Color(0.36, 0.27, 0.18)), kesilen[1], _mat(Color(0.3, 0.18, 0.09)), _mat(Color(1.0, 0.93, 0.75), 2.0)]
	var yarim: Vector2 = oyun.yarim
	for b in oyun.H.bina:
		var p := PackedVector2Array()
		for i in range(2, b.size(), 2):
			p.append(Vector2(b[i], b[i + 1]))
		if p.size() < 3:
			continue
		var orta := Vector2.ZERO
		for q in p:
			orta += q / p.size()
		var renk := Color(DUVAR[int(b[1])])
		# kapı: dışı boş olan en uzun kenar
		var kapi := -1
		var uzun := 2.6
		for i in p.size():
			var s := p[i]
			var e := p[(i + 1) % p.size()]
			if s.distance_to(e) <= uzun:
				continue
			var n := (e - s).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((s + e) / 2.0 + n * 0.4, p):
				n = -n
			var disari := (s + e) / 2.0 + n * 1.2
			var k: int = oyun._k(disari.x, disari.y)
			if k >= 0 and not oyun.solid[k]:
				kapi = i
				uzun = s.distance_to(e)
		var hucre := Vector2i(floori(orta.x / 60.0), floori(orta.y / 60.0))
		if not parcalar.has(hucre):
			var yeni := []
			for i in 6:
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				yeni.append(st)
			parcalar[hucre] = yeni
		kapi_no.append([kapi, minf(2.4, uzun - 0.5) if kapi >= 0 else 0.0])
		var st: Array = parcalar[hucre]
		var alt := Vector3.ZERO
		var ust := Vector3(0, T, 0)
		for i in p.size():
			var s := p[i]
			var e := p[(i + 1) % p.size()]
			var l := s.distance_to(e)
			if l < 0.05:
				continue
			var y := (e - s) / l
			var n2 := y.orthogonal()
			if Geometry2D.is_point_in_polygon((s + e) / 2.0 + n2 * 0.3, p):
				n2 = -n2
			var n := Vector3(n2.x, 0, n2.y)
			var parca := [[0.0, l]]
			var g := 0.0
			if i == kapi:
				g = minf(2.4, l - 0.5)
				parca = [[0.0, (l - g) / 2.0], [(l + g) / 2.0, l]]
			for a in parca:
				var q0: Vector2 = s + y * a[0]
				var q1: Vector2 = s + y * a[1]
				var v0 := Vector3(q0.x, 0, q0.y)
				var v1 := Vector3(q1.x, 0, q1.y)
				_dort(st[0], v0, v1, v1 + ust, v0 + ust, n, renk, 20)
				_dort(st[1], v0 - n * 0.16, v1 - n * 0.16, v1 - n * 0.16 + ust, v0 - n * 0.16 + ust, -n)
				# zemindeki duvar kareleri
				var adim := int(ceil((a[1] - a[0]) / 0.25))
				for j in adim + 1:
					var w: Vector2 = q0.lerp(q1, float(j) / maxi(adim, 1))
					var k: int = oyun._k(w.x, w.y)
					if k >= 0:
						oyun.solid[k] = 1
			if i == kapi:
				var q0 := s + y * ((l - g) / 2.0)
				var q1 := s + y * ((l + g) / 2.0)
				var v0 := Vector3(q0.x, 2.4, q0.y)
				var v1 := Vector3(q1.x, 2.4, q1.y)
				var h := Vector3(0, T - 2.4, 0)
				_dort(st[0], v0, v1, v1 + h, v0 + h, n, renk, 20)
				# kapı kasası
				for q in [q0, q1]:
					var u := Vector3(q.x, 0, q.y)
					_dort(st[4], u + n * 0.03, u - n * 0.19, u - n * 0.19 + Vector3(0, 2.4, 0), u + n * 0.03 + Vector3(0, 2.4, 0), Vector3(y.x, 0, y.y))
				kapilar.append([(q0 + q1) / 2.0, n2, p])
		# zemin ve tavan
		var tri := Geometry2D.triangulate_polygon(p)
		for t in range(0, tri.size(), 3):
			for q in [[2, 0.025, Vector3.UP], [3, T - 0.03, Vector3.DOWN]]:
				for j in 3:
					var w: Vector2 = p[tri[t + j]]
					st[q[0]].set_normal(q[2])
					st[q[0]].add_vertex(Vector3(w.x, q[1], w.y))
	# iç kareler
	for kp in kapilar:
		var p: PackedVector2Array = kp[2]
		var mn := p[0]
		var mx := p[0]
		for q in p:
			mn = mn.min(q)
			mx = mx.max(q)
		var bos: Array[Vector3] = []
		var x := floorf(mn.x + yarim.x) - yarim.x + 0.5
		while x < mx.x:
			var z := floorf(mn.y + yarim.y) - yarim.y + 0.5
			while z < mx.y:
				var k: int = oyun._k(x, z)
				if k >= 0 and Geometry2D.is_point_in_polygon(Vector2(x, z), p):
					ic[k] = 1
					if not oyun.solid[k]:
						bos.append(Vector3(x, 0, z))
				z += 1.0
			x += 1.0
		# kapı önü ve ardı açık kalsın (komşu duvar kareleri kapatmasın)
		var m: Vector2 = kp[0]
		var yan: Vector2 = kp[1].orthogonal()
		for d in [-1.4, -0.9, -0.4, 0.0, 0.4, 0.9, 1.4]:
			for s in [-0.5, 0.0, 0.5]:
				var w: Vector2 = m + kp[1] * d + yan * s
				var k: int = oyun._k(w.x, w.y)
				if k >= 0:
					oyun.solid[k] = 0
		if bos.size() < 4:
			continue
		var oda: Vector3 = bos.pick_random()
		odalar.append(oda)
		var hucre := Vector2i(floori(m.x / 60.0), floori(m.y / 60.0))
		if not parcalar.has(hucre):
			continue
		var st: Array = parcalar[hucre]
		# masa ve tavan lambası
		var masa: Vector3 = bos.pick_random()
		_kutu(st[4], masa + Vector3(0, 0.74, 0), Vector3(1.0, 0.07, 0.6))
		for dx in [-0.44, 0.44]:
			for dz in [-0.24, 0.24]:
				_kutu(st[4], masa + Vector3(dx, 0.36, dz), Vector3(0.06, 0.72, 0.06))
		_kutu(st[5], oda + Vector3(0, T - 0.08, 0), Vector3(0.45, 0.06, 0.45))
	for h in parcalar:
		for i in 6:
			var mesh: ArrayMesh = parcalar[h][i].commit()
			if mesh and mesh.get_surface_count() > 0:
				mesh.surface_set_material(0, mats[i])
				var mi: MeshInstance3D = oyun._ekle(mesh, i == 0, 0.0 if i == 0 else 90.0)
				mi.name = "bina%d_%d_%d" % [i, h.x, h.y]
	return {"ic": ic, "odalar": odalar, "kapi": kapi_no, "kesilen": kesilen}

static func _kutu(st: SurfaceTool, m: Vector3, b: Vector3) -> void:
	var h := b / 2.0
	for eksen in 3:
		for yon in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eksen] = yon
			var u := Vector3.ZERO
			u[(eksen + 1) % 3] = h[(eksen + 1) % 3]
			var v := Vector3.ZERO
			v[(eksen + 2) % 3] = h[(eksen + 2) % 3]
			var c := m + n * h[eksen]
			_dort(st, c - u - v, c + u - v, c + u + v, c - u + v, n)
