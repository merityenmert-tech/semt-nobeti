# T625 Gökbey benzeri genel maksat helikopteri: kesitlerden örülmüş gövde
class_name Heli
extends Node3D
var ana: Node3D
var kuyruk: Node3D

static func _mt(renk: Color, metal := 0.35, puruz := 0.45, saydam := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.metallic = metal
	m.roughness = puruz
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if saydam:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## kesit: [z, merkez_y, yarı_en, yarı_boy]; bolge(açı, z) -> malzeme no
func _govde(kesit: Array, mats: Array, bolge: Callable, us := 2.6) -> void:
	var st := []
	for m in mats:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append(s)
	var n := 28
	# kesitler arası yumuşak geçiş
	var ince: Array = []
	for i in kesit.size() - 1:
		for t in 4:
			var p: Array = kesit[maxi(i - 1, 0)]
			var a: Array = kesit[i]
			var b: Array = kesit[i + 1]
			var c: Array = kesit[mini(i + 2, kesit.size() - 1)]
			var r := []
			for k in 4:
				r.append(cubic_interpolate(a[k], b[k], p[k], c[k], t / 4.0))
			ince.append(r)
	ince.append(kesit[-1])
	var nokta := func(k: Array, j: int) -> Vector3:
		var a := j * TAU / n
		var x := cos(a)
		var y := sin(a)
		return Vector3(signf(x) * pow(absf(x), 2.0 / us) * k[2], k[1] + signf(y) * pow(absf(y), 2.0 / us) * k[3], k[0])
	var normal := func(i: int, j: int) -> Vector3:
		var u: Vector3 = nokta.call(ince[mini(i + 1, ince.size() - 1)], j) - nokta.call(ince[maxi(i - 1, 0)], j)
		var v: Vector3 = nokta.call(ince[i], j + 1) - nokta.call(ince[i], j - 1)
		var nr := v.cross(u).normalized()
		var dis: Vector3 = nokta.call(ince[i], j) - Vector3(0, ince[i][1], ince[i][0])
		return nr if nr.dot(dis) >= 0 else -nr
	for i in ince.size() - 1:
		for j in n:
			var no: int = bolge.call((j + 0.5) * TAU / n, (ince[i][0] + ince[i + 1][0]) / 2.0)
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			for x in [0, 1, 2, 0, 2, 3]:
				st[no].set_normal(normal.call(q[x][0], q[x][1]))
				st[no].add_vertex(nokta.call(ince[q[x][0]], q[x][1]))
	for i in mats.size():
		var mesh: ArrayMesh = st[i].commit()
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mats[i]
		add_child(mi)

func _parca(mesh: PrimitiveMesh, yer: Vector3, mat: Material, ust: Node3D = null, don := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = yer
	mi.rotation = don
	(ust if ust else self).add_child(mi)
	return mi

func _kutu(b: Vector3, yer: Vector3, mat: Material, ust: Node3D = null, don := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = b
	return _parca(m, yer, mat, ust, don)

func _sil(r: float, r2: float, boy: float, yer: Vector3, mat: Material, ust: Node3D = null, don := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r2
	m.height = boy
	m.radial_segments = 14
	return _parca(m, yer, mat, ust, don)

func _bayrak(x: float, y: float, z: float) -> void:
	var yon := signf(x)
	_kutu(Vector3(0.02, 0.42, 0.63), Vector3(x, y, z), _mt(Color(0.89, 0.04, 0.09), 0.0, 0.6))
	var daire := func(dz: float, r: float, renk: Color, o: float):
		_sil(r, r, 0.012, Vector3(x + yon * o, y, z + dz * yon), _mt(renk, 0.0, 0.6), null, Vector3(0, 0, PI / 2))
	daire.call(0.12, 0.11, Color.WHITE, 0.012)
	daire.call(0.085, 0.088, Color(0.89, 0.04, 0.09), 0.017)
	daire.call(-0.07, 0.042, Color.WHITE, 0.022)

func _ready() -> void:
	var boya := _mt(Color(0.25, 0.29, 0.21), 0.45, 0.4)
	var koyu := _mt(Color(0.13, 0.15, 0.12), 0.4, 0.55)
	var cam := _mt(Color(0.06, 0.11, 0.16), 0.9, 0.06)
	var siyah := _mt(Color(0.035, 0.035, 0.04), 0.3, 0.5)
	var celik := _mt(Color(0.35, 0.37, 0.4), 0.85, 0.3)
	# gövde: burun, kokpit camları, kabin, kuyruğa daralma
	_govde([[4.4, 1.25, 0.06, 0.06], [4.15, 1.3, 0.48, 0.34], [3.6, 1.42, 0.86, 0.62], [2.8, 1.62, 1.08, 0.92], [1.6, 1.74, 1.18, 1.05], [-0.4, 1.74, 1.18, 1.05], [-1.7, 1.82, 1.0, 0.9], [-2.7, 2.02, 0.52, 0.48], [-3.6, 2.14, 0.34, 0.32]], [boya, cam, koyu],
		func(a: float, z: float) -> int:
			var y := sin(a)
			var x := absf(cos(a))
			if z > 2.35 and z < 3.95 and y > -0.02 and x > 0.07:
				return 1
			if ((z > 0.75 and z < 1.6) or (z > -0.95 and z < -0.1)) and y > 0.02 and y < 0.72 and x > 0.7:
				return 1
			return 2 if y < -0.55 else 0)
	# kuyruk konisi
	_govde([[-3.5, 2.14, 0.34, 0.33], [-5.2, 2.22, 0.24, 0.24], [-6.8, 2.34, 0.16, 0.18], [-7.3, 2.4, 0.07, 0.09]], [boya], func(_a: float, _z: float) -> int: return 0, 2.0)
	# motor kaportası, hava girişleri, egzozlar
	_govde([[1.5, 2.62, 0.2, 0.12], [0.9, 2.86, 0.66, 0.36], [-0.6, 2.9, 0.72, 0.4], [-1.8, 2.74, 0.5, 0.3], [-2.6, 2.46, 0.16, 0.12]], [koyu], func(_a: float, _z: float) -> int: return 0, 3.0)
	for x in [-0.48, 0.48]:
		_sil(0.19, 0.19, 0.3, Vector3(x, 2.92, 0.95), siyah, null, Vector3(PI / 2, 0, 0))
		_sil(0.16, 0.2, 0.55, Vector3(x * 1.1, 2.86, -1.9), celik, null, Vector3(-PI / 2 - 0.12, 0, 0))
	# kapı çizgileri, ray, basamak, anten, ışıklar
	for x in [-1.18, 1.18]:
		for z in [1.72, 0.66, -0.02, -1.06]:
			_kutu(Vector3(0.012, 1.45, 0.025), Vector3(x, 1.68, z), siyah)
		_kutu(Vector3(0.04, 0.05, 2.9), Vector3(x, 2.5, 0.3), celik)
		_kutu(Vector3(0.3, 0.05, 2.2), Vector3(x * 0.98, 0.72, 0.3), koyu)
		_bayrak(x * 0.262, 2.2, -5.1)
	_sil(0.015, 0.008, 0.5, Vector3(0, 2.75, -4.4), siyah)
	var isik := _mt(Color(1, 0.1, 0.05))
	isik.emission_enabled = true
	isik.emission = Color(1, 0.1, 0.05)
	isik.emission_energy_multiplier = 3.0
	_parca(SphereMesh.new(), Vector3(0, 0.68, -0.6), isik).scale = Vector3(0.12, 0.08, 0.12)
	# dikey ve yatay kuyruk yüzeyleri
	_kutu(Vector3(0.12, 1.75, 0.75), Vector3(0, 3.15, -7.25), boya, null, Vector3(-0.42, 0, 0))
	_kutu(Vector3(0.1, 0.6, 0.45), Vector3(0, 2.0, -7.0), boya, null, Vector3(0.4, 0, 0))
	_kutu(Vector3(2.6, 0.07, 0.55), Vector3(0, 2.28, -5.9), boya)
	for x in [-1.3, 1.3]:
		_kutu(Vector3(0.07, 0.65, 0.6), Vector3(x, 2.34, -5.92), koyu)
	# iniş takımı
	for t in [[-1.12, -0.9, 0.34], [1.12, -0.9, 0.34], [0.0, 3.0, 0.26]]:
		var x: float = t[0]
		var z: float = t[1]
		_sil(0.07, 0.07, 0.75, Vector3(x * 0.92, 0.62, z), celik, null, Vector3(0, 0, -x * 0.25))
		for yan in ([-0.13, 0.13] if x == 0.0 else [0.0]):
			_sil(t[2] * 0.72, t[2] * 0.72, 0.2, Vector3(x + yan, t[2] * 0.72, z), siyah, null, Vector3(0, 0, PI / 2))
			_sil(0.09, 0.09, 0.22, Vector3(x + yan, t[2] * 0.72, z), celik, null, Vector3(0, 0, PI / 2))
	# ana rotor: 5 pala ve dönüş izi
	_sil(0.16, 0.12, 0.55, Vector3(0, 3.45, 0), celik)
	ana = Node3D.new()
	ana.position = Vector3(0, 3.72, 0)
	add_child(ana)
	_sil(0.34, 0.2, 0.16, Vector3.ZERO, siyah, ana)
	for i in 5:
		var k := Node3D.new()
		k.rotation.y = i * TAU / 5.0
		ana.add_child(k)
		_kutu(Vector3(0.09, 0.07, 0.8), Vector3(0, 0, 0.55), celik, k)
		_kutu(Vector3(0.34, 0.035, 5.3), Vector3(0, 0, 3.55), siyah, k, Vector3(0, 0, 0.09))
		_kutu(Vector3(0.35, 0.037, 0.28), Vector3(0, 0, 6.06), _mt(Color(0.85, 0.7, 0.1)), k, Vector3(0, 0, 0.09))
	var iz := _mt(Color(0.1, 0.1, 0.11, 0.13), 0.0, 1.0, true)
	_sil(6.2, 6.2, 0.005, Vector3(0, 3.72, 0), iz)
	kuyruk = Node3D.new()
	kuyruk.position = Vector3(0.22, 3.2, -7.3)
	add_child(kuyruk)
	for i in 4:
		var k := Node3D.new()
		k.rotation.x = i * PI / 2
		kuyruk.add_child(k)
		_kutu(Vector3(0.03, 0.14, 1.0), Vector3(0, 0, 0.55), siyah, k)
	_sil(1.08, 1.08, 0.005, kuyruk.position, iz, null, Vector3(0, 0, PI / 2))

func _process(dt: float) -> void:
	ana.rotate_y(dt * 23.0)
	kuyruk.rotate_x(dt * 61.0)
