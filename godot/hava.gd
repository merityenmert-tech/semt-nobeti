# Hava durumu: gök, güneş, sis, yağış, rüzgâr, sesler, deniz dalgası
class_name Hava
extends Node3D
const AD := {"acik":"Açık","bulutlu":"Bulutlu","yagmur":"Yağmurlu","kar":"Karlı","firtina":"Fırtınalı"}
#             güneş, ortam, sis,   gök üst,              ufuk,                 ıslak, kar, dalga, rüzgâr
const DEGER := {
	"acik":    [1.15, 1.1, 0.0012, Color(0.2,0.42,0.78), Color(0.78,0.76,0.73), 0.0, 0.0, 0.8, 0.2],
	"bulutlu": [0.6, 1.1, 0.003,  Color(0.45,0.5,0.57),  Color(0.66,0.68,0.71), 0.0, 0.0, 1.2, 0.5],
	"yagmur":  [0.35, 1.1, 0.007,  Color(0.27,0.31,0.37), Color(0.47,0.5,0.54),  1.0, 0.0, 1.5, 0.6],
	"kar":     [0.4, 0.9,  0.010,  Color(0.55,0.58,0.63), Color(0.74,0.76,0.8),  0.15, 1.0, 1.1, 0.4],
	"firtina": [0.3, 1.2, 0.008,  Color(0.22,0.26,0.32), Color(0.46,0.49,0.53),  1.0, 0.0, 2.7, 1.0],
}
var tur := "acik"
var ruzgar := Vector3.ZERO
var yagis: GPUParticles3D
var ortam: Environment
var t_simsek := 6.0

func kur(t: String, e: Environment, gok: ShaderMaterial, gunes: DirectionalLight3D, deniz: Dictionary) -> void:
	tur = t
	ortam = e
	var d: Array = DEGER[t]
	gunes.light_energy = d[0]
	gunes.shadow_enabled = d[0] > 0.4
	e.ambient_light_energy = d[1]
	e.fog_density = d[2]
	e.fog_light_color = d[4]
	var acik := t == "acik"
	gok.set_shader_parameter("ust", d[3])
	gok.set_shader_parameter("ufuk", Color(0.84, 0.8, 0.74) if acik else d[4])
	gok.set_shader_parameter("bulut", {"acik": 0.42, "bulutlu": 0.78, "yagmur": 0.95, "kar": 0.9, "firtina": 1.0}[t])
	if t != "acik":
		gunes.light_color = Color(0.82, 0.86, 0.95)
	RenderingServer.global_shader_parameter_set("islak", d[5])
	RenderingServer.global_shader_parameter_set("kar", d[6])
	var sm: ShaderMaterial = deniz.su
	var dalga: float = d[7] * deniz.dalga
	sm.set_shader_parameter("dalga", dalga)
	sm.set_shader_parameter("kopuk", clampf(dalga - 1.4, 0.0, 1.0))
	var renk := Color(0.05, 0.22, 0.3)
	if t != "acik":
		renk = Color(0.1, 0.17, 0.19) if t != "firtina" else Color(0.11, 0.16, 0.15)
	sm.set_shader_parameter("renk", renk)
	ruzgar = Vector3(1, 0, 0.4).normalized() * d[8] * 7.0
	if t == "yagmur" or t == "firtina":
		_yagis(2600 if t == "firtina" else 1700, Vector2(0.012, 0.55), 24.0, Color(0.75, 0.8, 0.9, 0.42), 0.9, true)
		_ses(false, -12.0 if t == "yagmur" else -8.0)
	elif t == "kar":
		_yagis(1600, Vector2(0.045, 0.045), 1.6, Color(1, 1, 1, 0.9), 9.0, false)
	if d[8] > 0.35:
		_ses(true, lerpf(-22.0, -6.0, d[8]))

func _yagis(n: int, boy: Vector2, hiz: float, renk: Color, omur: float, cizgi: bool) -> void:
	yagis = GPUParticles3D.new()
	yagis.amount = n
	yagis.lifetime = omur
	yagis.preprocess = omur
	yagis.local_coords = false
	yagis.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 1 if cizgi else 5, 18)
	p.direction = (Vector3(0, -hiz, 0) + ruzgar * (1.0 if cizgi else 0.3)).normalized()
	p.spread = 2.0 if cizgi else 25.0
	p.initial_velocity_min = hiz * 0.85
	p.initial_velocity_max = hiz * 1.15
	p.gravity = Vector3.ZERO if cizgi else Vector3(ruzgar.x * 0.15, -0.2, ruzgar.z * 0.15)
	yagis.process_material = p
	var q := QuadMesh.new()
	q.size = boy
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = renk
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if cizgi else BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	yagis.draw_pass_1 = q
	yagis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(yagis)

func _ses(ruzgar_mi: bool, db: float) -> void:
	var hz := 16000
	var n := hz * 4
	var d := PackedByteArray()
	d.resize(n * 2)
	var y := 0.0
	for i in n:
		var w := randf_range(-1.0, 1.0)
		if ruzgar_mi:
			y += (w - y) * 0.035
			d.encode_s16(i * 2, int(clampf(y * (2.2 + 1.2 * sin(i * TAU / n * 2.0)), -1, 1) * 24000))
		else:
			y += (w - y) * 0.55
			d.encode_s16(i * 2, int(y * 16000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = hz
	s.data = d
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = n
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play()

func izle(kamera: Camera3D, dt: float) -> void:
	if yagis:
		yagis.global_position = kamera.global_position + Vector3(0, 9 if tur != "kar" else 4, 0) - ruzgar * 0.35
	if tur == "firtina":
		t_simsek -= dt
		ortam.ambient_light_energy = 1.2 + (2.6 if t_simsek < 0.12 and t_simsek > 0.0 and fmod(t_simsek, 0.06) > 0.02 else 0.0)
		if t_simsek < 0:
			t_simsek = randf_range(5, 14)
