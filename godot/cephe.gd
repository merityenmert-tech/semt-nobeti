# Cephelere üç boyutlu ayrıntı: pencere denizliği ve sövesi, kat silmesi, klima,
# asılı çamaşır. Pencere yerleri dunya.gdshader'daki boyalı pencerelerle aynıdır.
class_name Cephe

static func kur(oyun: Node3D, kat: Kat) -> Array[ShaderMaterial]:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://ic_duvar.gdshader")
	mat.set_shader_parameter("renk", Color.WHITE)
	mat.set_shader_parameter("isik", 0.0)
	var kutu := BoxMesh.new()
	kutu.material = mat
	var hucreler := {}  # hücre -> [[dönüşüm, renk], ...]
	for b in kat.poligon.size():
		var p := kat.poligon[b]
		var rast := RandomNumberGenerator.new()
		rast.seed = b * 7 + 3
		var tas := Color(0.82, 0.78, 0.7).lerp(Color(0.62, 0.58, 0.52), rast.randf())
		var panjur: Color = [Color(0.2, 0.34, 0.28), Color(0.4, 0.22, 0.14), Color(0.24, 0.32, 0.44), Color(0.85, 0.83, 0.78)][rast.randi() % 4]
		var panjurlu := rast.randf() < 0.3
		var h := kat.boy[b]
		var katlar := int(round((h - 0.6) / 3.1))
		var hucre := Vector2i(floori(p[0].x / 60.0), floori(p[0].y / 60.0))
		if not hucreler.has(hucre):
			hucreler[hucre] = []
		var liste: Array = hucreler[hucre]
		for i in p.size():
			var s := p[i]
			var e := p[(i + 1) % p.size()]
			var l := s.distance_to(e)
			if l < 2.5 or kat._ortak(b, i):
				continue
			var y := (e - s) / l
			var ic := kat._ic_yon(b, i)
			var n := Vector3(-ic.x, 0, -ic.y)
			# gölgelendiricideki duvar ekseniyle aynı yön
			var t := Vector2(-n.z, n.x).normalized()
			var taban := Basis(Vector3(y.x, 0, y.y), Vector3.UP, Vector3(y.x, 0, y.y).cross(Vector3.UP))
			var ekle := func(boyunca: float, yuk: float, cik: float, olcu: Vector3, renk: Color):
				var w := s + y * boyunca
				liste.append([Transform3D(taban * Basis.from_scale(olcu), Vector3(w.x, yuk, w.y) + n * cik), renk])
			for k in range(1, katlar + 1):
				ekle.call(l / 2.0, k * 3.1 + 0.02, 0.05, Vector3(l, 0.1, 0.12), tas)
			var a0 := s.dot(t)
			var yon := 1.0 if y.dot(t) > 0 else -1.0
			var a1 := a0 + l * yon
			var j := floori(minf(a0, a1) / 2.4)
			while (j + 0.5) * 2.4 < maxf(a0, a1):
				var u := ((j + 0.5) * 2.4 - a0) * yon
				j += 1
				if u < 0.75 or u > l - 0.75:
					continue
				for k in range(1, katlar):
					var z := k * 3.1
					ekle.call(u, z + 0.82, 0.1, Vector3(1.44, 0.11, 0.22), tas)   # denizlik
					ekle.call(u, z + 2.55, 0.06, Vector3(1.4, 0.16, 0.14), tas)   # lento
					for x in [-0.66, 0.66]:
						ekle.call(u + x, z + 1.67, 0.04, Vector3(0.09, 1.62, 0.09), Color(0.9, 0.89, 0.85))
					if panjurlu:
						for x in [-0.95, 0.95]:
							ekle.call(u + x, z + 1.67, 0.05, Vector3(0.46, 1.56, 0.07), panjur)
					var r := rast.randf()
					if r < 0.1:
						ekle.call(u + 0.2, z + 0.42, 0.2, Vector3(0.82, 0.5, 0.32), Color(0.86, 0.87, 0.86))
						ekle.call(u + 0.05, z + 0.42, 0.37, Vector3(0.36, 0.36, 0.03), Color(0.25, 0.27, 0.29))
					elif r < 0.17:
						ekle.call(u, z + 0.72, 0.42, Vector3(1.5, 0.025, 0.025), Color(0.3, 0.3, 0.3))
						var x := -0.6
						while x < 0.55:
							var g := rast.randf_range(0.22, 0.4)
							var boyu := rast.randf_range(0.35, 0.75)
							ekle.call(u + x + g / 2.0, z + 0.71 - boyu / 2.0, 0.42, Vector3(g, boyu, 0.02), Color.from_hsv(rast.randf(), rast.randf_range(0.05, 0.7), rast.randf_range(0.5, 0.95)))
							x += g + 0.05
	for c in hucreler:
		var liste: Array = hucreler[c]
		if liste.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kutu
		mm.instance_count = liste.size()
		# görünürlük uzaklığı hücre merkezinden ölçülsün
		var merkez := Vector3((c.x + 0.5) * 60.0, 0, (c.y + 0.5) * 60.0)
		for i in liste.size():
			var t: Transform3D = liste[i][0]
			t.origin -= merkez
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, liste[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = merkez
		mi.visibility_range_end = 120.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		oyun.add_child(mi)
	return [mat]
