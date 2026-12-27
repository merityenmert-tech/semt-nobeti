# Üç boyutlu vitrin: karakteri ya da tek bir eşyayı döndürerek gösterir
class_name Vitrin
extends SubViewport

var oyun
var kam: Camera3D
var sahne: Node3D  # döndürülen şey
var yaklas := 1.0  # küçük resimlerde kamera yaklaşır
var aci := 0.35
var bekle := 0.0   # parmakla çevirdikten sonra kendi kendine dönmez
var doner := true

func _init(boyut := Vector2i(512, 640)) -> void:
	size = boyut
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	kam = Camera3D.new()
	kam.fov = 32
	add_child(kam)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.74, 0.8)
	e.ambient_light_energy = 0.75
	we.environment = e
	add_child(we)
	for l in [[Vector3(-35, 35, 0), 1.1, Color(1, 0.96, 0.9)], [Vector3(-20, -140, 0), 0.8, Color(0.7, 0.8, 1)]]:
		var g := DirectionalLight3D.new()
		g.rotation_degrees = l[0]
		g.light_energy = l[1]
		g.light_color = l[2]
		add_child(g)

## odak: tam, ust, alt, ayak, kafa, sirt, sopa
func goster(kahraman: int, v: Dictionary, teci: Array, odak: String) -> void:
	if sahne:
		remove_child(sahne)
		sahne.queue_free()
	if odak == "sopa":
		sahne = Node3D.new()
		add_child(sahne)
		var m := MeshInstance3D.new()
		m.mesh = oyun.silah_mesh["haydar"]
		m.position = -m.mesh.get_aabb().get_center()
		var tut := Node3D.new()
		tut.rotation_degrees = Vector3(-70, 0, 0)
		tut.add_child(m)
		sahne.add_child(tut)
		_kamera(0.0, 1.8, 0.0)
		return
	var k: Array = oyun.KAHRAMAN[kahraman]
	var a := Asker.new()
	add_child(a)
	a.kur(k[1], k[2], oyun.silah_mesh[k[2]])
	a.giyin(v)
	a.kusan(teci[0], teci[1], teci[2])
	a.kollar.active = false
	a.silah.visible = false
	sahne = a
	var b: float = a.scale.y
	match odak:
		"ust": _kamera(1.23 * b, 1.75, 0.0)
		"boy": _kamera(1.08 * b, 2.6, 0.0)
		"alt": _kamera(0.6 * b, 2.2, 0.0)
		"ayak": _kamera(0.09, 0.92, 0.32)
		"kafa": _kamera(1.62 * b, 0.95, 0.04)
		"sirt":
			aci = PI + 0.5
			_kamera(1.22 * b, 2.0, 0.08)
		_: _kamera(0.92 * b, 3.5, 0.06)

func _kamera(y: float, uzak: float, yukari: float) -> void:
	var hedef := Vector3(0, y, 0)
	kam.position = hedef + Vector3(0, sin(yukari), cos(yukari)) * uzak * yaklas
	kam.look_at_from_position(kam.position, hedef, Vector3.UP)

func cevir(piksel: float) -> void:
	aci += piksel * 0.012
	bekle = 3.0

func _process(dt: float) -> void:
	bekle -= dt
	if doner and bekle <= 0.0:
		aci += dt * 0.55
	if sahne:
		sahne.rotation.y = aci
