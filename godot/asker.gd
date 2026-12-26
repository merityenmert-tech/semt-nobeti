# Rocketbox askeri: gerçek iskelet animasyonu + silah tutan kollar (iki kemikli IK)
class_name Asker
extends Node3D

class Kollar extends SkeletonModifier3D:
	var asker: Asker
	func _process_modification() -> void:
		asker.kollari_kur(get_skeleton())

static var kutuphane: AnimationLibrary
static var hiz_dogal := {"walk": 1.4, "run": 4.0}
var model: Node3D
var iskelet: Skeleton3D
var oynatici: AnimationPlayer
var silah: MeshInstance3D
var tur := "rifle"
var durum := ""
var nisan := 0.0  # silahın yukarı/aşağı açısı
var sars := 0.0   # vurulunca gövdenin geriye savrulması
var kollar: Kollar
var sim: PhysicalBoneSimulator3D
# kemik, ucundaki kemik, yarıçap, kütle, eklem, serbestlik (derece)
const GOVDE := [["Bip01 Pelvis","Bip01 Spine1",0.13,12.0,"kok",0],["Bip01 Spine1","Bip01 Neck",0.14,18.0,"koni",22],
	["Bip01 Head","",0.1,5.0,"koni",35],["Bip01 R UpperArm","Bip01 R Forearm",0.055,2.5,"koni",80],["Bip01 L UpperArm","Bip01 L Forearm",0.055,2.5,"koni",80],
	["Bip01 R Forearm","Bip01 R Hand",0.045,1.8,"koni",65],["Bip01 L Forearm","Bip01 L Hand",0.045,1.8,"koni",65],
	["Bip01 R Thigh","Bip01 R Calf",0.085,8.0,"koni",55],["Bip01 L Thigh","Bip01 L Calf",0.085,8.0,"koni",55],
	["Bip01 R Calf","Bip01 R Foot",0.065,4.5,"koni",60],["Bip01 L Calf","Bip01 L Foot",0.065,4.5,"koni",60]]

static func animasyonlar(kemikler: Skeleton3D) -> AnimationLibrary:
	if kutuphane:
		return kutuphane
	kutuphane = AnimationLibrary.new()
	for ad in ["idle", "walk", "run", "crouch"]:
		var s: Node = load("res://anim/%s.fbx" % ad).instantiate()
		var p: AnimationPlayer = s.find_child("AnimationPlayer", true, false)
		var a: Animation = p.get_animation(p.get_animation_list()[0]).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			var yol := str(a.track_get_path(t))
			var kemik := yol.get_slice(":", 1)
			if kemikler.find_bone(kemik) < 0 or a.track_get_type(t) == Animation.TYPE_SCALE_3D or (a.track_get_type(t) == Animation.TYPE_POSITION_3D and kemik != "Bip01"):
				a.remove_track(t)
			elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				var n := a.track_get_key_count(t)
				var ilk: Vector3 = a.track_get_key_value(t, 0)
				var son: Vector3 = a.track_get_key_value(t, n - 1)
				if ad in ["walk", "run"]:
					hiz_dogal[ad] = Vector2(son.x - ilk.x, son.z - ilk.z).length() / a.length
				for i in n:
					var v: Vector3 = a.track_get_key_value(t, i)
					a.track_set_key_value(t, i, Vector3(0, v.y, 0))
		a.loop_mode = Animation.LOOP_LINEAR
		kutuphane.add_animation(ad, a)
		s.free()
	return kutuphane

func kur(no: int, silah_turu: String, silah_mesh: Mesh, rakip := false) -> void:
	tur = silah_turu
	model = load("res://karakter/av%d/model.fbx" % no).instantiate()
	add_child(model)
	iskelet = model.find_child("Skeleton3D", true, false)
	var eski: Node = model.find_child("AnimationPlayer", true, false)
	if eski:
		eski.free()
	var mi: MeshInstance3D = iskelet.find_children("*", "MeshInstance3D", true, false)[0]
	for i in mi.mesh.get_surface_count():
		var ad := mi.mesh.surface_get_material(i).resource_name
		var m := StandardMaterial3D.new()
		var parca := ""
		for p in ["body", "head", "helmet", "equipment"]:
			if p in ad:
				parca = p
		var yol := "res://karakter/av%d/%s" % [no, parca]
		if parca != "" and ResourceLoader.exists(yol + ".jpg"):
			m.albedo_texture = load(yol + ".jpg")
			if ResourceLoader.exists(yol + "_n.jpg"):
				m.normal_enabled = true
				m.normal_texture = load(yol + "_n.jpg")
			m.roughness = 0.7 if parca == "head" else 0.85
		else:
			m.albedo_color = Color(0.08, 0.085, 0.09)
			m.metallic = 0.7
			m.roughness = 0.4
		# rakipler koyu, kızıl tonlu kıyafetle ayırt edilir
		if rakip and parca != "head":
			m.albedo_color *= Color(0.62, 0.42, 0.4)
		mi.set_surface_override_material(i, m)
	_techizat("%s%d" % ["rakip" if rakip else "av", no])
	oynatici = AnimationPlayer.new()
	model.add_child(oynatici)
	oynatici.add_animation_library("", animasyonlar(iskelet))
	kollar = Kollar.new()
	kollar.asker = self
	iskelet.add_child(kollar)
	silah = MeshInstance3D.new()
	silah.mesh = silah_mesh
	add_child(silah)
	oyna("idle", 0.0)

## Blender'da modellenen teçhizat: parça adı hangi kemiğe takılacağını söyler
const KEMIK := {"kafa": "Bip01 Head", "gogus": "Bip01 Spine2", "dizL": "Bip01 L Calf", "dizR": "Bip01 R Calf"}

func _techizat(ad: String) -> void:
	var yol := "res://techizat/%s.glb" % ad
	if not ResourceLoader.exists(yol):
		return
	var s: Node = load(yol).instantiate()
	for p in s.find_children("*", "MeshInstance3D", true, false):
		var kemik: String = KEMIK[str(p.name)]
		var t := BoneAttachment3D.new()
		t.bone_name = kemik
		iskelet.add_child(t)
		p.get_parent().remove_child(p)
		p.owner = null
		t.add_child(p)
		# parça modelin bağlanma uzayında çizildi: kemiğin yerine göre kaydırılır
		p.transform = iskelet.get_bone_global_rest(iskelet.find_bone(kemik)).affine_inverse()
		p.visibility_range_end = 120.0
	s.free()

func silah_degistir(t: String, m: Mesh) -> void:
	tur = t
	silah.mesh = m

func oyna(ad: String, hiz: float) -> void:
	if ad != durum:
		durum = ad
		oynatici.play(ad, 0.2)
	oynatici.speed_scale = clampf(hiz / hiz_dogal[ad], 0.5, 1.8) if ad in hiz_dogal else 1.0

func kemik_yeri(s: Skeleton3D, ad: String) -> Vector3:
	return s.get_bone_global_pose(s.find_bone(ad)).origin

func _cevir(s: Skeleton3D, kemik: int, uc: int, hedef: Vector3) -> void:
	var g := s.get_bone_global_pose(kemik)
	var a := (s.get_bone_global_pose(uc).origin - g.origin).normalized()
	var b := (hedef - g.origin).normalized()
	if a.dot(b) < 0.9999:
		g.basis = Basis(Quaternion(a, b)) * g.basis
		s.set_bone_global_pose(kemik, g)

func _kol(s: Skeleton3D, yan: String, hedef: Vector3, dirsek: Vector3) -> void:
	var ust := s.find_bone("Bip01 %s UpperArm" % yan)
	var on := s.find_bone("Bip01 %s Forearm" % yan)
	var el := s.find_bone("Bip01 %s Hand" % yan)
	var o := s.get_bone_global_pose(ust).origin
	var a := o.distance_to(s.get_bone_global_pose(on).origin)
	var b := s.get_bone_global_pose(on).origin.distance_to(s.get_bone_global_pose(el).origin)
	var yon := hedef - o
	var d := clampf(yon.length(), 0.05, a + b - 0.005)
	yon = yon.normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var yana := (dirsek - yon * dirsek.dot(yon)).normalized()
	_cevir(s, ust, on, o + yon * x + yana * sqrt(maxf(a * a - x * x, 0.0)))
	_cevir(s, on, el, o + yon * d)

func kollari_kur(s: Skeleton3D) -> void:
	if sars > 0.0:
		var sp := s.find_bone("Bip01 Spine1")
		var g := s.get_bone_global_pose(sp)
		g.basis = Basis(Vector3.RIGHT, -0.35 * sars) * g.basis
		s.set_bone_global_pose(sp, g)
	var gogus := kemik_yeri(s, "Bip01 Spine2")
	var don := Basis(Vector3.RIGHT, -nisan)
	var kisa := tur == "pistol"
	var kabza := gogus + don * (Vector3(-0.05, 0.08, 0.40) if kisa else Vector3(-0.12, -0.02, 0.20))
	var on_el := kabza + don * (Vector3(0.05, -0.02, 0.0) if kisa else Vector3(0.07, 0.04, 0.28))
	_kol(s, "R", kabza + don * Vector3(-0.03, -0.02, -0.06), Vector3(-0.6, -1.0, -0.2))
	_kol(s, "L", on_el + don * Vector3(0.03, -0.03, -0.05), Vector3(0.8, -0.8, 0.0))
	for yan in ["R", "L"]:
		for p in range(1, 5):
			for u in ["", "1"]:
				var k := s.find_bone("Bip01 %s Finger%d%s" % [yan, p, u])
				if k >= 0:
					s.set_bone_pose_rotation(k, s.get_bone_rest(k).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, 0.85))
	silah.transform = Transform3D(don, kabza + don * Vector3(0, 0.03, 0.04))

## gerçek fizikle yığılma: iskelet eklemli cisimlere dönüşür, silah elden düşer
func oldur(yon: Vector3, vurulan_y: float) -> void:
	oynatici.active = false
	kollar.active = false
	sim = PhysicalBoneSimulator3D.new()
	iskelet.add_child(sim)
	var cisim := {}
	for g in GOVDE:
		var k := iskelet.find_bone(g[0])
		var boy := 0.2
		if g[1] != "":
			boy = (iskelet.get_bone_global_rest(iskelet.find_bone(g[1])).origin - iskelet.get_bone_global_rest(k).origin).length()
		var p := PhysicalBone3D.new()
		p.bone_name = g[0]
		p.mass = g[3]
		p.collision_layer = 2
		p.collision_mask = 1
		p.friction = 0.9
		p.linear_damp = 0.15
		p.angular_damp = 2.5
		var sek := CollisionShape3D.new()
		var kap := CapsuleShape3D.new()
		kap.radius = g[2]
		kap.height = maxf(boy, g[2] * 2.0)
		sek.shape = kap
		p.add_child(sek)
		sim.add_child(p)
		var ofs := Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(boy / 2.0, 0, 0))
		p.body_offset = ofs
		p.joint_offset = ofs.affine_inverse()
		if g[4] == "koni":
			p.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			p.set("joint_constraints/swing_span", float(g[5]))
			p.set("joint_constraints/twist_span", 20.0)
		cisim[g[0]] = p
	sim.physical_bones_start_simulation()
	# mermi, vurduğu yeri iter
	var hedef: String = "Bip01 Head" if vurulan_y > 1.5 else ("Bip01 Spine1" if vurulan_y > 0.95 else ["Bip01 R Thigh", "Bip01 L Thigh"].pick_random())
	cisim[hedef].apply_central_impulse(yon * cisim[hedef].mass * randf_range(2.6, 4.0))
	cisim["Bip01 Pelvis"].apply_central_impulse(yon * 14.0 + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	# silah ayrı bir cisim olarak düşer
	var r := RigidBody3D.new()
	r.collision_layer = 2
	r.collision_mask = 1
	r.mass = 3.0
	var sk := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(0.08, 0.16, 0.7)
	sk.shape = kutu
	sk.position.z = 0.25
	r.add_child(sk)
	get_parent().add_child(r)
	r.global_transform = silah.global_transform
	silah.reparent(r)
	r.linear_velocity = yon * 1.5 + Vector3(0, 1.2, 0)
	r.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
