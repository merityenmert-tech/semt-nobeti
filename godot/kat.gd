# Çok katlı binalar: oyuncu girince (ya da çatısına inince) o binanın katları,
# merdivenleri ve ganimeti kurulur. Yükseklik ızgarası çatı, düşüş ve görüş hesabında kullanılır.
class_name Kat
extends Node3D
const T := 3.1
var oyun
var poligon: Array[PackedVector2Array] = []
var boy := PackedFloat32Array()     # her binanın çatı yüksekliği
var hangi := PackedInt32Array()     # ızgara karesi -> bina (-1 boş)
var kurulu := {}                    # bina -> {"a":Vector2, "b":Vector2}
var yol: Array = []                 # merdiven tırmanışı: kalan noktalar

func kur() -> void:
	hangi.resize(oyun.gw * oyun.gh)
	hangi.fill(-1)
	for b in oyun.H.bina:
		var p := PackedVector2Array()
		for i in range(2, b.size(), 2):
			p.append(Vector2(b[i], b[i + 1]))
		if p.size() < 3:
			continue
		var no := poligon.size()
		poligon.append(p)
		boy.append(float(b[0]))
		var mn := p[0]
		var mx := p[0]
		for q in p:
			mn = mn.min(q)
			mx = mx.max(q)
		var x: float = floorf(mn.x + oyun.yarim.x) - oyun.yarim.x + 0.5
		while x < mx.x:
			var z: float = floorf(mn.y + oyun.yarim.y) - oyun.yarim.y + 0.5
			while z < mx.y:
				var k: int = oyun._k(x, z)
				if k >= 0 and Geometry2D.is_point_in_polygon(Vector2(x, z), p):
					hangi[k] = no
				z += 1.0
			x += 1.0

func bina(x: float, z: float) -> int:
	var k: int = oyun._k(x, z)
	return hangi[k] if k >= 0 else -1

## o noktada çatı yüksekliği (bina yoksa 0)
func yukseklik(x: float, z: float) -> float:
	var b := bina(x, z)
	return boy[b] if b >= 0 else 0.0

func kat_sayisi(b: int) -> int:
	return maxi(1, int(round((boy[b] - 0.6) / T)))

func kat_yuksekligi(b: int, k: int) -> float:
	return boy[b] if k >= kat_sayisi(b) else k * T

## bulunulan kat (çatı = kat sayısı)
func kat(b: int, y: float) -> int:
	if y >= boy[b] - 0.4:
		return kat_sayisi(b)
	return clampi(int(round(y / T)), 0, kat_sayisi(b) - 1)

func icinde(b: int, x: float, z: float, pay := 0.3) -> bool:
	for o in [Vector2.ZERO, Vector2(pay, 0), Vector2(-pay, 0), Vector2(0, pay), Vector2(0, -pay)]:
		if not Geometry2D.is_point_in_polygon(Vector2(x, z) + o, poligon[b]):
			return false
	return true

## mermi ya da bakış bu noktada binaya takılır mı
func engel(p: Vector3, haric := -1) -> bool:
	var k: int = oyun._k(p.x, p.z)
	if k < 0:
		return false
	var b := hangi[k]
	if b >= 0 and b == haric:
		return false
	if p.y < 3.0:
		return oyun.solid[k] == 1 and oyun.su[k] == 0
	return b >= 0 and p.y < boy[b] - 0.15

func _merdiven_yeri(b: int) -> Array:
	var p := poligon[b]
	var mn := p[0]
	var mx := p[0]
	for q in p:
		mn = mn.min(q)
		mx = mx.max(q)
	for uz in [2.6, 1.8, 1.0, 0.5]:
		var rast := RandomNumberGenerator.new()
		rast.seed = b * 7919 + 1
		for t in 300:
			var a := Vector2(rast.randf_range(mn.x, mx.x), rast.randf_range(mn.y, mx.y))
			var c: Vector2 = a + Vector2.from_angle(rast.randi_range(0, 3) * PI / 2) * uz
			if icinde(b, a.x, a.y, 0.6) and icinde(b, c.x, c.y, 0.6) and not oyun.dolu(a.x, a.y, 0.3) and not oyun.dolu(c.x, c.y, 0.3):
				return [a, c]
	var o := Vector2.ZERO
	for q in p:
		o += q / p.size()
	return [o, o + Vector2(0.4, 0)]

static func _mt(renk: Color, isik := 0.0) -> StandardMaterial3D:
	return Bina._mat(renk, isik)

## binanın iç katlarını bir kez kurar
func ac(b: int) -> void:
	if kurulu.has(b):
		return
	var m := _merdiven_yeri(b)
	kurulu[b] = {"a": m[0], "b": m[1]}
	var p := poligon[b]
	var n := kat_sayisi(b)
	var st := []
	for i in 4:  # duvar, zemin, ahşap, pencere
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append(s)
	var tri := Geometry2D.triangulate_polygon(p)
	for k in range(0, n + 1):
		var y := kat_yuksekligi(b, k)
		if k > 0 and k < n:
			for t in range(0, tri.size(), 3):
				for kt in [[0.02, Vector3.UP, 1], [-0.04, Vector3.DOWN, 0]]:
					for j in 3:
						var w: Vector2 = p[tri[t + j]]
						st[kt[2]].set_normal(kt[1])
						st[kt[2]].set_color(Color.WHITE)
						st[kt[2]].set_uv(Vector2.ZERO)
						st[kt[2]].add_vertex(Vector3(w.x, y + kt[0], w.y))
			var ust := kat_yuksekligi(b, k + 1) - y - (0.05 if k == n - 1 else 0.0)
			for i in p.size():
				var s := p[i]
				var e := p[(i + 1) % p.size()]
				var l := s.distance_to(e)
				if l < 0.3:
					continue
				var yn := (e - s) / l
				var ic := yn.orthogonal()
				if not Geometry2D.is_point_in_polygon((s + e) / 2.0 + ic * 0.3, p):
					ic = -ic
				var nv := Vector3(ic.x, 0, ic.y)
				var s0 := s + ic * 0.14
				var e0 := e + ic * 0.14
				var v0 := Vector3(s0.x, y, s0.y)
				var v1 := Vector3(e0.x, y, e0.y)
				var h := Vector3(0, ust, 0)
				Bina._dort(st[0], v0, v1, v1 + h, v0 + h, nv)
				# pencereler
				var adet := int(l / 2.4)
				for j in adet:
					var q: Vector2 = s0 + yn * ((j + 0.5) * l / adet) + ic * 0.012
					var u := Vector3(yn.x, 0, yn.y) * 0.6
					var c := Vector3(q.x, y + 1.0, q.y)
					Bina._dort(st[3], c - u, c + u, c + u + Vector3(0, 1.2, 0), c - u + Vector3(0, 1.2, 0), nv)
					Bina._kutu(st[2], c + Vector3(0, 0.6, 0) + nv * 0.012, Vector3(0.05, 1.2, 0.05))
		# merdiven: k. kattan k+1'e basamaklar
		if k < n:
			var bas: Vector2 = m[0] if k % 2 == 0 else m[1]
			var son: Vector2 = m[1] if k % 2 == 0 else m[0]
			var fark := kat_yuksekligi(b, k + 1) - y
			for i in 12:
				var w := bas.lerp(son, (i + 0.5) / 12.0)
				var h := fark * (i + 1) / 12.0
				# basamak ve alnı: altı açık, üstten alta kesintisiz
				var alin := fark / 12.0
				Bina._kutu(st[0], Vector3(w.x, y + h - alin / 2.0 - 0.02, w.y), Vector3(0.5, alin, 0.5))
				Bina._kutu(st[2], Vector3(w.x, y + h - 0.025, w.y), Vector3(0.56, 0.05, 0.56))
	var mats := [_mt(Color(0.76, 0.72, 0.64), 0.14), _mt(Color(0.42, 0.31, 0.2), 0.06), _mt(Color(0.34, 0.21, 0.11), 0.08), _mt(Color(0.66, 0.8, 0.95), 0.9)]
	for i in 4:
		var mesh: ArrayMesh = st[i].commit()
		if mesh and mesh.get_surface_count() > 0:
			mesh.surface_set_material(0, mats[i])
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 120.0
			add_child(mi)
	# katlarda ve çatıda silah, teçhizat
	var rast := RandomNumberGenerator.new()
	rast.seed = b * 31 + 5
	var turler := ["rifle", "sniper", "can", "mermi", "kask", "yelek", "canta", "pompa", "bomba", "lmg", "haydar", "kiyafet"]
	var orta := Vector2.ZERO
	for q in p:
		orta += q / p.size()
	for k in range(1, n + 1):
		for j in (2 if k < n else 1):
			for t in 40:
				var w := orta + Vector2(rast.randf_range(-6, 6), rast.randf_range(-6, 6))
				if icinde(b, w.x, w.y, 0.5):
					oyun.esya.birak(oyun.esya.seviyeli(turler[rast.randi() % turler.size()]), Vector3(w.x, kat_yuksekligi(b, k), w.y))
					break

## merdivene yakın mı; yakınsa gidilebilecek yönler
func merdiven(b: int, poz: Vector3) -> Array:
	if b < 0 or not kurulu.has(b) or not yol.is_empty():
		return []
	var m: Dictionary = kurulu[b]
	var w := Vector2(poz.x, poz.z)
	if Geometry2D.get_closest_point_to_segment(w, m.a, m.b).distance_to(w) > 2.2:
		return []
	var k := kat(b, poz.y)
	var r := []
	if k < kat_sayisi(b):
		r.append(1)
	if k > 0:
		r.append(-1)
	return r

func tirman(b: int, yon: int, poz: Vector3) -> void:
	if not yon in merdiven(b, poz):
		return
	var m: Dictionary = kurulu[b]
	var k := kat(b, poz.y)
	var alt := k if yon > 0 else k - 1
	var bas: Vector2 = m.a if alt % 2 == 0 else m.b
	var son: Vector2 = m.b if alt % 2 == 0 else m.a
	var y0 := kat_yuksekligi(b, alt)
	var y1 := kat_yuksekligi(b, alt + 1)
	var alt_n := Vector3(bas.x, y0, bas.y)
	var ust_n := Vector3(son.x, y1, son.y)
	yol = [alt_n, ust_n] if yon > 0 else [ust_n, alt_n]

## tırmanırken her kare: yeni konum ve bakılacak yön
func ilerle(poz: Vector3, dt: float) -> Vector3:
	var h: Vector3 = yol[0]
	var yeni := poz.move_toward(h, 3.2 * dt)
	if yeni.distance_to(h) < 0.02:
		yol.pop_front()
	return yeni
