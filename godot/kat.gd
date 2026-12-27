# Binanın içi: yürünerek çıkılan iki kollu geniş merdiven, çatıda merdiven girişi,
# her katta açık pencereler. Oyuncunun bulunduğu binanın cephesi gölgelendiricide
# kesilir, yerine pencereli duvarlar gelir; mermi duvarda durur, pencereden geçer.
class_name Kat
extends Node3D
const T := 3.1
const DENIZLIK := 0.95   # pencere alt ve üst kenarı (kat zemininden)
const LENTO := 2.35
# merdiven ölçüleri: kol boyu, sahanlık, toplam genişlik (büyükten küçüğe denenir)
const OLCULER := [[3.8, 1.1, 2.4], [3.2, 0.9, 2.1], [2.6, 0.8, 1.8], [2.0, 0.6, 1.5], [1.4, 0.45, 1.1]]
var oyun
var poligon: Array[PackedVector2Array] = []
var boy := PackedFloat32Array()     # her binanın çatı yüksekliği
var renk: Array[Color] = []
var kapi: Array = []                # [kenar, genişlik]
var yakin := {}                     # 8 m'lik kare -> yakınındaki binalar
var bina_karesi := PackedByteArray() # ızgarada yalnız bina yüzünden kapalı kareler
var hangi := PackedInt32Array()     # ızgara karesi -> bina (-1 boş)
var kurulu := {}                    # bina -> {"dugum", "m", "paylasik"}
var gosterilen := -1
var kesilecek: Array[ShaderMaterial] = []

func kur(kapilar: Array) -> void:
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
		renk.append(Color(Bina.DUVAR[int(b[1])]))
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
	# ızgara binaları kare kare kaba işaretler (ara sokaklar kapanır); yaya için
	# bu kareler yok sayılıp gerçek duvar çizgisine bakılır
	bina_karesi.resize(oyun.gw * oyun.gh)
	bina_karesi.fill(0)
	for i in poligon.size():
		var p := poligon[i]
		var mn := p[0]
		var mx := p[0]
		for q in p:
			mn = mn.min(q)
			mx = mx.max(q)
		var x := mn.x
		while x <= mx.x + 1.0:
			var z := mn.y
			while z <= mx.y + 0.5:
				if Geometry2D.is_point_in_polygon(Vector2(x, z), p):
					_isaretle(x, z)
				z += 0.5
			x += 0.5
		for j in p.size():
			var s := p[j]
			var e := p[(j + 1) % p.size()]
			var n := int(s.distance_to(e) / 0.2) + 1
			for t in n + 1:
				var w := s.lerp(e, float(t) / n)
				_isaretle(w.x, w.y)
		for cx in range(floori((mn.x - 0.5) / 8.0), floori((mx.x + 0.5) / 8.0) + 1):
			for cz in range(floori((mn.y - 0.5) / 8.0), floori((mx.y + 0.5) / 8.0) + 1):
				var h := Vector2i(cx, cz)
				if not yakin.has(h):
					yakin[h] = []
				yakin[h].append(i)
	for i in poligon.size():
		var kp: Array = kapilar[i] if i < kapilar.size() else [-1, 0.0]
		if kp[0] < 0:
			# kapısı olmayan binaya da çatıdan inen çıkabilsin
			var p := poligon[i]
			var en := 0.0
			for j in p.size():
				var l := p[j].distance_to(p[(j + 1) % p.size()])
				if l > en:
					en = l
					kp = [j, minf(1.8, l - 0.3)]
		kapi.append(kp)

func _isaretle(x: float, z: float) -> void:
	var k: int = oyun._k(x, z)
	if k >= 0:
		bina_karesi[k] = 1

## en yakın duvara uzaklık (binanın içindeyse eksi)
func aciklik(w: Vector2) -> float:
	var en := 99.0
	for b in yakin.get(Vector2i(floori(w.x / 8.0), floori(w.y / 8.0)), []):
		var d := _kenar_uzakligi(b, w)
		if Geometry2D.is_point_in_polygon(w, poligon[b]):
			d = -d
		en = minf(en, d)
	return en

## yaya buraya basabilir mi: ağaç, deniz gibi engeller ızgaradan, binalar gerçek duvardan
func takili(x: float, z: float, r: float) -> bool:
	for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var k: int = oyun._k(x + o.x, z + o.y)
		if k < 0 or (oyun.solid[k] and (not bina_karesi[k] or oyun.su[k])):
			return true
	return aciklik(Vector2(x, z)) < r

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

func catida(b: int, y: float) -> bool:
	return y >= boy[b] - 0.45

func _kenar_uzakligi(b: int, w: Vector2) -> float:
	var p := poligon[b]
	var en := INF
	for i in p.size():
		en = minf(en, Geometry2D.get_closest_point_to_segment(w, p[i], p[(i + 1) % p.size()]).distance_to(w))
	return en

func _ic_yon(b: int, i: int) -> Vector2:
	var p := poligon[b]
	var s := p[i]
	var e := p[(i + 1) % p.size()]
	var n := (e - s).normalized().orthogonal()
	if not Geometry2D.is_point_in_polygon((s + e) / 2.0 + n * 0.3, p):
		n = -n
	return n

## komşu binayla ortak duvar mı
func _ortak(b: int, i: int) -> bool:
	var p := poligon[b]
	var w := (p[i] + p[(i + 1) % p.size()]) / 2.0 - _ic_yon(b, i) * 0.7
	var o := bina(w.x, w.y)
	return o >= 0 and o != b

## kenardaki pencereler: [başlangıç, bitiş] (kenar boyunca metre)
func pencereler(l: float) -> Array:
	var r := []
	if l < 1.5:
		return r
	var adet := maxi(1, int(l / 2.3))
	var en := minf(1.35, l / adet - 0.45)
	for j in adet:
		var c := (j + 0.5) * l / adet
		r.append([c - en / 2.0, c + en / 2.0])
	return r

# ---------- merdiven ----------
func _merdiven_yeri(b: int) -> Dictionary:
	var p := poligon[b]
	var mn := p[0]
	var mx := p[0]
	var u := Vector2(1, 0)
	var uzun := 0.0
	for i in p.size():
		mn = mn.min(p[i])
		mx = mx.max(p[i])
		var d := p[(i + 1) % p.size()] - p[i]
		if d.length() > uzun:
			uzun = d.length()
			u = d.normalized()
	var ks: int = kapi[b][0]
	var kapi_yeri := (p[ks] + p[(ks + 1) % p.size()]) / 2.0 if ks >= 0 else (mn + mx) / 2.0
	for o in OLCULER:
		var en = null
		var puan := -INF
		for eksen in [u, u.orthogonal()]:
			var v: Vector2 = eksen.orthogonal()
			var yu: float = o[0] / 2.0 + o[1]
			var yv: float = o[2] / 2.0
			var x := mn.x
			while x <= mx.x:
				var z := mn.y
				while z <= mx.y:
					var c := Vector2(x, z)
					var sigar := true
					for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
						var q: Vector2 = c + eksen * s.x * yu + v * s.y * yv
						if not Geometry2D.is_point_in_polygon(q, p) or _kenar_uzakligi(b, q) < 0.18:
							sigar = false
							break
					if sigar and c.distance_to(kapi_yeri) > puan:
						puan = c.distance_to(kapi_yeri)
						en = {"c": c, "u": eksen, "v": v, "kol": o[0], "sahan": o[1], "gen": o[2]}
					z += 0.5
				x += 0.5
		if en:
			return en
	var orta := Vector2.ZERO
	for q in p:
		orta += q / p.size()
	return {"c": orta, "u": u, "v": u.orthogonal(), "kol": 1.4, "sahan": 0.45, "gen": 1.1}

## merdiven eksenindeki yer: x kol boyunca, y yanlamasına
func _yerel(m: Dictionary, w: Vector2) -> Vector2:
	var d: Vector2 = w - m.c
	return Vector2(d.dot(m.u), d.dot(m.v))

func _dunya(m: Dictionary, s: float, t: float) -> Vector2:
	return m.c + m.u * s + m.v * t

## bu noktada ayak basılabilecek yükseklikler
func zeminler(b: int, w: Vector2) -> Array:
	var n := kat_sayisi(b)
	var r := []
	if not kurulu.has(b):
		return [0.0]
	var m: Dictionary = kurulu[b].m
	var y := _yerel(m, w)
	if absf(y.x) >= m.kol / 2.0 or absf(y.y) >= m.gen / 2.0:
		for k in n + 1:
			r.append(kat_yuksekligi(b, k))
		return r
	var serit := 0 if y.y < 0 else 1
	var a: float = (y.x + m.kol / 2.0) / m.kol
	if serit == 1:
		a = 1.0 - a
	for k in range(serit, n, 2):
		r.append(lerpf(kat_yuksekligi(b, k), kat_yuksekligi(b, k + 1), a))
	if serit == 1:
		r.append(0.0)  # zemin katta üst kolun altından geçilir
	if serit == n % 2:
		r.append(boy[b])
	return r

func _kapida(b: int, w: Vector2) -> bool:
	var i: int = kapi[b][0]
	if i < 0:
		return false
	var p := poligon[b]
	var s := p[i]
	var e := p[(i + 1) % p.size()]
	var y := (e - s).normalized()
	var boyunca: float = (w - s).dot(y)
	var l := s.distance_to(e)
	return absf(boyunca - l / 2.0) < kapi[b][1] / 2.0 - 0.15 and absf((w - s).dot(y.orthogonal())) < 1.5

## sokaktan bu noktaya girilirken hangi binanın kapısından geçiliyor (-1: kapı yok)
func kapidan(w: Vector2) -> int:
	for x in [0.0, -1.4, 1.4]:
		for z in [0.0, -1.4, 1.4]:
			var b := bina(w.x + x, w.y + z)
			if b >= 0 and _kapida(b, w):
				return b
	return -1

## binanın içinde ya da çatısında bir adım. döndürür: [yeni konum, yeni bina (-1: dışarı çıktı)]
func yuru(b: int, poz: Vector3, d: Vector3) -> Array:
	for dene in [d, Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
		if dene.length() < 0.001:
			continue
		var w := Vector2(poz.x + dene.x, poz.z + dene.z)
		var icerde := Geometry2D.is_point_in_polygon(w, poligon[b])
		if catida(b, poz.y):
			if not icerde:
				# bitişik çatıya geçilir; kenarda korkuluk tutar
				var o := bina(w.x, w.y)
				if o >= 0 and o != b and absf(boy[o] - poz.y) < 1.0:
					ac(o)
					return [Vector3(w.x, boy[o], w.y), o]
				continue
		elif poz.y < 0.3 and _kapida(b, w):
			return [Vector3(w.x, 0, w.y), b if icerde else -1]
		elif not icerde or _kenar_uzakligi(b, w) < 0.22:
			continue
		var en := INF
		var sec := 0.0
		for z in zeminler(b, w):
			if absf(z - poz.y) < en:
				en = absf(z - poz.y)
				sec = z
		if en < 0.48:
			return [Vector3(w.x, sec, w.y), b]
	return [poz, b]

# ---------- görüş ve mermi ----------
## a-c doğrusu binanın duvarına ya da döşemesine takılıyor mu (pencere ve kapı geçirir)
func duvar_keser(b: int, a: Vector3, c: Vector3) -> bool:
	var p := poligon[b]
	var a2 := Vector2(a.x, a.z)
	var c2 := Vector2(c.x, c.z)
	var uz := a2.distance_to(c2)
	for i in p.size():
		var s := p[i]
		var e := p[(i + 1) % p.size()]
		var q = Geometry2D.segment_intersects_segment(a2, c2, s, e)
		if q == null or uz < 0.01:
			continue
		var y := lerpf(a.y, c.y, a2.distance_to(q) / uz)
		if y < 0.0 or y > boy[b]:
			continue
		var boyunca: float = s.distance_to(q)
		var l := s.distance_to(e)
		var k := clampi(int(y / T), 0, kat_sayisi(b) - 1)
		var h := y - k * T
		if k == 0 and i == kapi[b][0] and absf(boyunca - l / 2.0) < kapi[b][1] / 2.0 and y < 2.4:
			continue
		if h > DENIZLIK and h < LENTO and not _ortak(b, i) and pencereler(l).any(func(x): return boyunca > x[0] and boyunca < x[1]):
			continue
		return true
	# döşeme ve çatı (merdiven boşluğu hariç)
	for k in range(1, kat_sayisi(b) + 1):
		var y := kat_yuksekligi(b, k)
		if (a.y - y) * (c.y - y) >= 0.0:
			continue
		var w := a2.lerp(c2, (y - a.y) / (c.y - a.y))
		if not Geometry2D.is_point_in_polygon(w, p):
			continue
		if kurulu.has(b):
			var m: Dictionary = kurulu[b].m
			var yl := _yerel(m, w)
			if absf(yl.x) < m.kol / 2.0 and absf(yl.y) < m.gen / 2.0:
				continue
		return true
	return false

## mermi ya da bakış bu noktada bir binaya takılır mı (haric: duvarı ayrıca hesaplanan bina)
func engel(p: Vector3, haric := -1) -> bool:
	var k: int = oyun._k(p.x, p.z)
	if k < 0:
		return false
	var b := hangi[k]
	if haric >= 0 and (b == haric or _kenar_uzakligi(haric, Vector2(p.x, p.z)) < 1.2):
		return false
	if p.y < 3.0:
		return oyun.solid[k] == 1 and oyun.su[k] == 0
	return b >= 0 and p.y < boy[b] - 0.15

# ---------- kurulum ----------
static func _mt(r: Color, isik := 0.0, doku: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = r
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if isik > 0:
		m.emission_enabled = true
		m.emission = r
		m.emission_energy_multiplier = isik
	if doku:
		m.albedo_texture = doku
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.4
	return m

static func _ucgen(st: SurfaceTool, p: Array, n: Vector3) -> void:
	for v in p:
		st.set_normal(n)
		st.set_color(Color.WHITE)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(v)

func _duzlem(st: SurfaceTool, cok: PackedVector2Array, y: float, n: Vector3) -> void:
	var tri := Geometry2D.triangulate_polygon(cok)
	for t in range(0, tri.size(), 3):
		var q := []
		for j in 3:
			var w: Vector2 = cok[tri[t + j]]
			q.append(Vector3(w.x, y, w.y))
		_ucgen(st, q, n)

## poligondan merdiven boşluğu çıkarılır: boşluk ortasından ikiye bölünür ki delik kalmasın
func _delikli(b: int, m: Dictionary) -> Array:
	var bosluk := PackedVector2Array()
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		bosluk.append(_dunya(m, s.x * m.kol / 2.0, s.y * m.gen / 2.0))
	var r := []
	for yon in [-1.0, 1.0]:
		var yari := PackedVector2Array([_dunya(m, 0, -200), _dunya(m, 0, 200), _dunya(m, yon * 200, 200), _dunya(m, yon * 200, -200)])
		for parca in Geometry2D.intersect_polygons(poligon[b], yari):
			r.append_array(Geometry2D.clip_polygons(parca, bosluk))
	return r

func _duvar(st: Array, s: Vector2, y_: Vector2, a0: float, a1: float, alt: float, ust: float, ic: Vector2, ortak: bool) -> void:
	if a1 - a0 < 0.01 or ust - alt < 0.01:
		return
	var nv := Vector3(ic.x, 0, ic.y)
	for yuz in [[0.0, 0, -nv], [0.16, 1, nv]]:
		if ortak and yuz[1] == 0:
			continue
		var q0: Vector2 = s + y_ * a0 + ic * yuz[0]
		var q1: Vector2 = s + y_ * a1 + ic * yuz[0]
		Bina._dort(st[yuz[1]], Vector3(q0.x, alt, q0.y), Vector3(q1.x, alt, q1.y), Vector3(q1.x, ust, q1.y), Vector3(q0.x, ust, q0.y), yuz[2])

## binanın iç katlarını bir kez kurar
func ac(b: int) -> void:
	if kurulu.has(b):
		return
	var m := _merdiven_yeri(b)
	var dugum := Node3D.new()
	add_child(dugum)
	dugum.visible = false
	var paylasik := []
	kurulu[b] = {"m": m, "dugum": dugum, "paylasik": paylasik}
	var p := poligon[b]
	var n := kat_sayisi(b)
	var st := []
	for i in 5:  # dış duvar, iç duvar, zemin, ahşap, merdiven
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append(s)
	# pencereli duvarlar
	for i in p.size():
		var s := p[i]
		var e := p[(i + 1) % p.size()]
		var l := s.distance_to(e)
		if l < 0.05:
			continue
		var y_ := (e - s) / l
		var ic := _ic_yon(b, i)
		var ortak := _ortak(b, i)
		paylasik.append(ortak)
		var pen := [] if ortak else pencereler(l)
		for k in n:
			var alt := k * T
			var ust := kat_yuksekligi(b, k + 1)
			var bos := []  # [a0, a1, alt, üst] açıklıklar
			var kapi_mi: bool = k == 0 and i == kapi[b][0]
			var k0: float = (l - kapi[b][1]) / 2.0
			var k1: float = (l + kapi[b][1]) / 2.0
			if kapi_mi:
				bos.append([k0, k1, 0.0, 2.4])
			for x in pen:
				if not (kapi_mi and x[1] > k0 - 0.15 and x[0] < k1 + 0.15):
					bos.append([x[0], x[1], alt + DENIZLIK, alt + LENTO])
			bos.sort_custom(func(u, v): return u[0] < v[0])
			var son := 0.0
			for q in bos:
				_duvar(st, s, y_, son, q[0], alt, ust, ic, ortak)
				_duvar(st, s, y_, q[0], q[1], alt, q[2], ic, ortak)
				_duvar(st, s, y_, q[0], q[1], q[3], ust, ic, ortak)
				son = q[1]
				# söve, denizlik ve lento
				var nv := Vector3(ic.x, 0, ic.y)
				var w0: Vector2 = s + y_ * q[0]
				var w1: Vector2 = s + y_ * q[1]
				var d := nv * 0.2
				for w in [w0, w1]:
					var o := Vector3(w.x, 0, w.y) - nv * 0.02
					Bina._dort(st[3], o + Vector3(0, q[2], 0), o + d + Vector3(0, q[2], 0), o + d + Vector3(0, q[3], 0), o + Vector3(0, q[3], 0), Vector3(y_.x, 0, y_.y))
				for yk in [q[2], q[3]]:
					if yk < 0.01:
						continue
					var o0 := Vector3(w0.x, yk, w0.y) - nv * 0.05
					var o1 := Vector3(w1.x, yk, w1.y) - nv * 0.05
					Bina._dort(st[3], o0, o1, o1 + nv * 0.27, o0 + nv * 0.27, Vector3.UP)
			_duvar(st, s, y_, son, l, alt, ust, ic, ortak)
		# çatı korkuluğu
		if not ortak:
			_duvar(st, s, y_, 0.0, l, boy[b], boy[b] + 0.45, ic, false)
	# döşemeler (merdiven boşluklu)
	var delikli := _delikli(b, m)
	for k in range(1, n):
		for parca in delikli:
			_duzlem(st[2], parca, k * T + 0.02, Vector3.UP)
			_duzlem(st[1], parca, k * T - 0.05, Vector3.DOWN)
	for parca in delikli:
		_duzlem(st[1], parca, boy[b] - 0.07, Vector3.DOWN)
	# merdiven: her kol basamak basamak, kenarında küpeşte
	var kalin: float = m.gen / 2.0 - 0.08
	for k in n:
		var serit := k % 2
		var t: float = -m.gen / 4.0 if serit == 0 else m.gen / 4.0
		var y0: float = k * T
		var fark: float = kat_yuksekligi(b, k + 1) - y0
		var basamak := int(round(fark / 0.19))
		var derin: float = m.kol / basamak
		var yon: Vector2 = m.u if serit == 0 else -m.u
		var bas := _dunya(m, -m.kol / 2.0 if serit == 0 else m.kol / 2.0, t)
		var don := Basis(Vector3(yon.x, 0, yon.y), Vector3.UP, Vector3(yon.x, 0, yon.y).cross(Vector3.UP))
		for i in basamak:
			var w: Vector2 = bas + yon * (i + 0.5) * derin
			var h: float = fark * (i + 1) / basamak
			_kutu(st[4], Vector3(w.x, y0 + h - fark / basamak / 2.0, w.y), Vector3(derin + 0.03, fark / basamak + 0.02, kalin), don)
		for dis in [-1.0, 1.0]:
			var kenar: float = t + dis * kalin / 2.0
			var a := _dunya(m, -m.kol / 2.0 if serit == 0 else m.kol / 2.0, kenar)
			var c: Vector2 = a + yon * m.kol
			var pa := Vector3(a.x, y0 + 0.95, a.y)
			var pc := Vector3(c.x, y0 + fark + 0.95, c.y)
			_cubuk(st[3], pa, pc, 0.06)
			for i in 4:
				var f := i / 3.0
				var q := pa.lerp(pc, f)
				_cubuk(st[3], q - Vector3(0, 0.95, 0), q, 0.04)
	# çatıdaki merdiven girişi: üç yanı korkuluk, üstünde sarı kapak direği
	var son_serit := (n - 1) % 2
	var cy := boy[b]
	var t0: float = -m.gen / 2.0 if son_serit == 0 else 0.0
	var t1: float = 0.0 if son_serit == 0 else m.gen / 2.0
	var ust_uc: float = m.kol / 2.0 if son_serit == 0 else -m.kol / 2.0
	var alt_uc := -ust_uc
	for c in [[alt_uc, t0, alt_uc, t1], [alt_uc, t0, ust_uc, t0], [alt_uc, t1, ust_uc, t1]]:
		var a := _dunya(m, c[0], c[1])
		var d := _dunya(m, c[2], c[3])
		for h in [0.55, 1.0]:
			_cubuk(st[3], Vector3(a.x, cy + h, a.y), Vector3(d.x, cy + h, d.y), 0.07)
		for f in [0.0, 0.5, 1.0]:
			var q := a.lerp(d, f)
			_cubuk(st[3], Vector3(q.x, cy, q.y), Vector3(q.x, cy + 1.0, q.y), 0.07)
	var g := _dunya(m, alt_uc, (t0 + t1) / 2.0)
	var tabela := Label3D.new()
	tabela.text = "MERDİVEN ▼"
	tabela.font_size = 64
	tabela.pixel_size = 0.004
	tabela.modulate = Color(1.0, 0.82, 0.2)
	tabela.outline_size = 16
	tabela.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	tabela.position = Vector3(g.x, cy + 1.45, g.y)
	dugum.add_child(tabela)
	var mats := [_mt(renk[b], 0.0, oyun._doku("siva")), _mt(Color(0.8, 0.76, 0.68), 0.12), _mt(Color(0.45, 0.33, 0.22), 0.06), _mt(Color(0.3, 0.19, 0.1), 0.08), _mt(Color(0.68, 0.66, 0.62), 0.1, oyun._doku("beton"))]
	for i in 5:
		var mesh: ArrayMesh = st[i].commit()
		if mesh and mesh.get_surface_count() > 0:
			mesh.surface_set_material(0, mats[i])
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			dugum.add_child(mi)
	_ganimet(b)

static func _kutu(st: SurfaceTool, m: Vector3, b: Vector3, don: Basis) -> void:
	var h := b / 2.0
	for eksen in 3:
		for yon in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eksen] = yon
			var u := Vector3.ZERO
			u[(eksen + 1) % 3] = h[(eksen + 1) % 3]
			var v := Vector3.ZERO
			v[(eksen + 2) % 3] = h[(eksen + 2) % 3]
			var c := n * h[eksen]
			var q := []
			for k in [c - u - v, c + u - v, c + u + v, c - u + v]:
				q.append(m + don * k)
			Bina._dort(st, q[0], q[1], q[2], q[3], don * n)

static func _cubuk(st: SurfaceTool, a: Vector3, c: Vector3, k: float) -> void:
	var z := (c - a).normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.99 else Vector3.RIGHT).normalized()
	_kutu(st, (a + c) / 2.0, Vector3(k, k, a.distance_to(c)), Basis(x, z.cross(x), z))

## katlarda ve çatıda silah, teçhizat; en üst katta mutlaka keskin nişancı tüfeği
func _ganimet(b: int) -> void:
	var rast := RandomNumberGenerator.new()
	rast.seed = b * 31 + 5
	var turler := ["rifle", "can", "mermi", "kask", "yelek", "canta", "pompa", "bomba", "lmg", "haydar", "kiyafet"]
	var p := poligon[b]
	var n := kat_sayisi(b)
	var mn := p[0]
	var mx := p[0]
	for q in p:
		mn = mn.min(q)
		mx = mx.max(q)
	for k in range(1, n + 1):
		var liste := ["sniper"] if k == n - 1 or n == 1 else []
		liste.append(turler[rast.randi() % turler.size()])
		if k < n:
			liste.append(turler[rast.randi() % turler.size()])
		for t in liste:
			for i in 60:
				var w := Vector2(rast.randf_range(mn.x, mx.x), rast.randf_range(mn.y, mx.y))
				var yl := _yerel(kurulu[b].m, w)
				var m: Dictionary = kurulu[b].m
				if Geometry2D.is_point_in_polygon(w, p) and _kenar_uzakligi(b, w) > 0.5 and (absf(yl.x) > m.kol / 2.0 + 0.2 or absf(yl.y) > m.gen / 2.0 + 0.2):
					oyun.esya.birak(oyun.esya.seviyeli(t), Vector3(w.x, kat_yuksekligi(b, k), w.y))
					break

## yalnız bulunulan binanın cephesi kesilip pencereli duvarları gösterilir
func goster(b: int) -> void:
	if b == gosterilen:
		return
	if gosterilen >= 0:
		kurulu[gosterilen].dugum.visible = false
	gosterilen = b
	var kenar := PackedVector4Array()
	var kutu := Vector4(0, 0, 0, 0)
	var delik := Vector4(0, 0, 1, 0)
	var yari := Vector2.ZERO
	var serit := Vector2.ZERO
	var ust := 0.0
	if b >= 0:
		var p := poligon[b]
		kurulu[b].dugum.visible = true
		var mn := p[0]
		var mx := p[0]
		var j := 0
		for i in p.size():
			mn = mn.min(p[i])
			mx = mx.max(p[i])
			var s := p[i]
			var e := p[(i + 1) % p.size()]
			if s.distance_to(e) < 0.05:
				continue
			if not kurulu[b].paylasik[j] and kenar.size() < 48:
				kenar.append(Vector4(s.x, s.y, e.x, e.y))
			j += 1
		kutu = Vector4(mn.x - 1.0, mn.y - 1.0, mx.x + 1.0, mx.y + 1.0)
		var m: Dictionary = kurulu[b].m
		delik = Vector4(m.c.x, m.c.y, m.u.x, m.u.y)
		yari = Vector2(m.kol / 2.0, m.gen / 2.0)
		# çatıda yalnız son kolun şeridi açık kalır
		serit = Vector2(-m.gen / 2.0, 0.0) if (kat_sayisi(b) - 1) % 2 == 0 else Vector2(0.0, m.gen / 2.0)
		ust = boy[b]
	var n := kenar.size()
	kenar.resize(48)
	for mat in kesilecek:
		mat.set_shader_parameter("kes_n", n)
		mat.set_shader_parameter("kes_kenar", kenar)
		mat.set_shader_parameter("kes_kutu", kutu)
		mat.set_shader_parameter("kes_delik", delik)
		mat.set_shader_parameter("kes_yari", yari)
		mat.set_shader_parameter("kes_serit", serit)
		mat.set_shader_parameter("kes_ust", ust)
