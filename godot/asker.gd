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
var kim := 0
var rakip_mi := false
var govde_mat: ShaderMaterial
var kafa_mat: ShaderMaterial
var mi: MeshInstance3D
var ten_temel := Color(0.62, 0.45, 0.36)
var ten_carpan := Color.WHITE
var giysi := {}
var kusanili := [0, 0, 0]
static var tenler := {}
var savur := 0.0  # Haydar savurma (1 → 0)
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
	kim = no
	rakip_mi = rakip
	mi = iskelet.find_children("*", "MeshInstance3D", true, false)[0]
	mi.mesh = Gorunum.ag(no, mi, iskelet)
	for i in mi.mesh.get_surface_count():
		var ad := mi.mesh.surface_get_material(i).resource_name
		var parca := ""
		for p in ["body", "head", "helmet", "equipment"]:
			if p in ad:
				parca = p
		var yol := "res://karakter/av%d/%s" % [no, parca]
		if (parca == "body" or parca == "head") and ResourceLoader.exists(yol + ".jpg"):
			var n: Texture2D = load(yol + "_n.jpg") if ResourceLoader.exists(yol + "_n.jpg") else null
			var sm: ShaderMaterial
			if parca == "body":
				sm = Gorunum.govde(load(yol + ".jpg"), n)
				if rakip:
					sm.set_shader_parameter("ton", Vector3(0.62, 0.42, 0.4))
				govde_mat = sm
			else:
				sm = Gorunum.kafa(load(yol + ".jpg"), n, no >= 6)
				kafa_mat = sm
				ten_temel = _ten_rengi(no, load(yol + ".jpg"))
			mi.set_surface_override_material(i, sm)
			continue
		var m := StandardMaterial3D.new()
		if parca != "" and ResourceLoader.exists(yol + ".jpg"):
			m.albedo_texture = load(yol + ".jpg")
			if ResourceLoader.exists(yol + "_n.jpg"):
				m.normal_enabled = true
				m.normal_texture = load(yol + "_n.jpg")
			m.roughness = 0.85
		else:
			m.albedo_color = Color(0.08, 0.085, 0.09)
			m.metallic = 0.7
			m.roughness = 0.4
		if rakip:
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
	_tak("res://techizat/%s.glb" % ad, "kendi")

func _tak(yol: String, grup: String) -> void:
	if not ResourceLoader.exists(yol):
		return
	var s: Node = load(yol).instantiate()
	for p in s.find_children("*", "MeshInstance3D", true, false):
		var parca := str(p.name)
		var kemik: String = KEMIK[parca]
		var t := BoneAttachment3D.new()
		t.bone_name = kemik
		t.set_meta("grup", grup)
		t.set_meta("parca", parca)
		iskelet.add_child(t)
		p.get_parent().remove_child(p)
		p.owner = null
		t.add_child(p)
		# parça modelin bağlanma uzayında çizildi: kemiğin yerine göre kaydırılır
		p.transform = iskelet.get_bone_global_rest(iskelet.find_bone(kemik)).affine_inverse()
		p.visibility_range_end = 120.0
	s.free()

## ganimet teçhizatı: kask, yelek, çanta seviyesi (0 = yok)
func kusan(kask: int, yelek: int, canta: int) -> void:
	kusanili = [kask, yelek, canta]
	_sil("ganimet")
	if kask > 0:
		_tak("res://ekipman/kask%d_%d.glb" % [kask, kim], "ganimet")
	if yelek > 0:
		_tak("res://ekipman/yelek%d_%d.glb" % [yelek, kim], "ganimet")
	if canta > 0:
		_tak("res://ekipman/canta%d_%d.glb" % [canta, kim], "ganimet")
	_gorunurluk()

func _sil(grup: String) -> void:
	for c in iskelet.get_children():
		if c is BoneAttachment3D and c.get_meta("grup", "") == grup:
			iskelet.remove_child(c)
			c.queue_free()

## sivil giyinince asker teçhizatı çıkar; şapka, kask, yelek üst üste binmez
func _gorunurluk() -> void:
	var kombin: bool = giysi.get("kombin", "yok") != "yok"
	var sivil: bool = kombin or giysi.get("ust", "uniforma_ust") != "uniforma_ust"
	var sapka: bool = giysi.get("sapka", "yok") != "yok"
	var alt_sivil: bool = kombin or giysi.get("alt", "uniforma_alt") != "uniforma_alt"
	var kemik := func(ad: String) -> Vector3: return iskelet.get_bone_global_rest(iskelet.find_bone(ad)).origin
	var yeni := Gorunum.sade(kim, sivil, alt_sivil, kemik.call("Bip01 L Calf"), kemik.call("Bip01 L Foot"), kemik.call("Bip01 Pelvis").y + 0.07, sapka or kusanili[0] > 0)
	if mi.mesh != yeni:
		var eskiler := []
		for i in mi.mesh.get_surface_count():
			eskiler.append(mi.get_surface_override_material(i))
		mi.mesh = yeni
		for i in eskiler.size():
			mi.set_surface_override_material(i, eskiler[i])
	_govde_gizle()
	var kask: bool = kusanili[0] > 0
	for c in iskelet.get_children():
		if not c is BoneAttachment3D:
			continue
		var grup: String = c.get_meta("grup", "")
		var p: String = c.get_meta("parca", "")
		if grup == "kendi":
			c.visible = not (sivil or (alt_sivil and p.begins_with("diz")) or (p == "kafa" and (kask or sapka)) or (p == "gogus" and (kusanili[1] > 0 or kusanili[2] > 0)))
		elif grup == "sapka":
			c.visible = not kask
	for i in mi.mesh.get_surface_count():
		var ad := mi.mesh.surface_get_material(i).resource_name
		if "body" in ad or "head" in ad:
			continue
		var gizle: bool = sivil or (("helmet" in ad or "equipment" in ad) and sapka) or ("helmet" in ad and kask) or ("equipment" in ad and kusanili[1] > 0)
		var m := mi.get_surface_override_material(i) as StandardMaterial3D
		if m:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if gizle else BaseMaterial3D.TRANSPARENCY_DISABLED
			m.alpha_scissor_threshold = 0.5
			m.albedo_color.a = 0.0 if gizle else 1.0

static func _ten_rengi(no: int, doku: Texture2D) -> Color:
	if not tenler.has(no):
		var im := doku.get_image()
		if im.is_compressed():
			im.decompress()
		# yanaklardan örnek: en sık görülen açık ton
		var ornek := []
		for u in [0.44, 0.47, 0.53, 0.56]:
			for w in [0.2, 0.24, 0.36, 0.4]:
				ornek.append(im.get_pixel(int(u * im.get_width()), int(w * im.get_height())))
		ornek.sort_custom(func(a, b): return a.get_luminance() < b.get_luminance())
		var t := Color(0, 0, 0)
		for c in ornek.slice(6, 12):
			t += c
		tenler[no] = Color(t.r / 6.0, t.g / 6.0, t.b / 6.0)
	return tenler[no]

## üst, alt, ayakkabı, eldiven, şapka, gözlük, atkı (verilmeyen: üniforma)
func kiyafetle(secim: Dictionary) -> void:
	giysi = Profil.BOS.duplicate()
	for k in giysi:
		giysi[k] = secim.get(k, giysi[k])
	var ten := Color(ten_temel.r * ten_carpan.r, ten_temel.g * ten_carpan.g, ten_temel.b * ten_carpan.b)
	if govde_mat:
		var bel := iskelet.get_bone_global_rest(iskelet.find_bone("Bip01 Pelvis")).origin.y + 0.07
		Gorunum.giydir(govde_mat, giysi, bel)
		govde_mat.set_shader_parameter("ten_renk", ten)
	_sil("sapka")
	_sil("aksesuar")
	_sil("ayakkabi")
	_kombin(ten)
	if giysi.sapka != "yok":
		_tak("res://giyim/%s_%d.glb" % [giysi.sapka, kim], "sapka")
	for k in ["gozluk", "atki"]:
		if giysi[k] != "yok":
			_tak("res://giyim/%s_%d.glb" % [giysi[k], kim], "aksesuar")
	if giysi.ayakkabi != "bot":
		for yan in ["L", "R"]:
			_ayakkabi_tak(yan, "res://giyim/%s.glb" % giysi.ayakkabi, ten)
	_gorunurluk()

var sivil_govde: MeshInstance3D
static var gorunmez: StandardMaterial3D

## hazır kombin: kahramanın başı kalır, gövde fotoğraf dokulu sivil giysiyle değişir
func _kombin(ten: Color) -> void:
	if sivil_govde:
		sivil_govde.queue_free()
		sivil_govde = null
	if kafa_mat:
		var boyun := iskelet.get_bone_global_rest(iskelet.find_bone("Bip01 Neck")).origin.y
		kafa_mat.set_shader_parameter("yaka", Color(ten.r, ten.g, ten.b, 1.0 if giysi.kombin != "yok" and kim >= 6 else 0.0))
		kafa_mat.set_shader_parameter("yaka_boy", boyun + 0.03)
	if giysi.kombin == "yok":
		return
	var veri: Dictionary = Profil.URUN[giysi.kombin][5]
	var sa := Gorunum.sivil_ag(veri.f if kim >= 6 else veri.m, giysi.ayakkabi != "bot")
	sivil_govde = MeshInstance3D.new()
	sivil_govde.mesh = sa[0]
	sivil_govde.skin = sa[1]
	for i in sivil_govde.mesh.get_surface_count():
		var k: ShaderMaterial = sivil_govde.mesh.surface_get_material(i).duplicate()
		k.set_shader_parameter("hedef", ten)
		sivil_govde.set_surface_override_material(i, k)
	iskelet.add_child(sivil_govde)
	sivil_govde.skeleton = NodePath("..")

## kombin giyiliyken askerin boyalı gövdesi çizilmez
func _govde_gizle() -> void:
	if not govde_mat:
		return
	if not gorunmez:
		gorunmez = StandardMaterial3D.new()
		gorunmez.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		gorunmez.albedo_color.a = 0.0
	for i in mi.mesh.get_surface_count():
		if "body" in mi.mesh.surface_get_material(i).resource_name:
			mi.set_surface_override_material(i, gorunmez if giysi.get("kombin", "yok") != "yok" else govde_mat)

func _ayakkabi_tak(yan: String, yol: String, ten: Color) -> void:
	var ayak := iskelet.find_bone("Bip01 %s Foot" % yan)
	var o := iskelet.get_bone_global_rest(ayak).origin
	var u := iskelet.get_bone_global_rest(iskelet.find_bone("Bip01 %s Toe0" % yan)).origin - o
	var olcek := clampf(Vector2(u.x, u.z).length() / 0.138, 0.88, 1.06)
	var s: Node = load(yol).instantiate()
	for p in s.find_children("*", "MeshInstance3D", true, false):
		var t := BoneAttachment3D.new()
		t.bone_name = "Bip01 %s Foot" % yan
		t.set_meta("grup", "ayakkabi")
		iskelet.add_child(t)
		p.get_parent().remove_child(p)
		p.owner = null
		t.add_child(p)
		var yer_ := Transform3D(Basis(Vector3.UP, atan2(u.x, u.z) * 0.8) * Basis.from_scale(Vector3.ONE * olcek), Vector3(o.x, 0, o.z))
		p.transform = iskelet.get_bone_global_rest(ayak).affine_inverse() * yer_
		p.visibility_range_end = 90.0
		for i in p.mesh.get_surface_count():
			var m: Material = p.mesh.surface_get_material(i)
			if m.resource_name == "ten":
				var k: StandardMaterial3D = m.duplicate()
				k.albedo_color = ten
				p.set_surface_override_material(i, k)
	s.free()

## oyuncunun kayıtlı görünümü
func giyin(v: Dictionary) -> void:
	var ten: Color = Profil.TEN[v.ten][1]
	ten_carpan = ten
	if kafa_mat:
		kafa_mat.set_shader_parameter("ten", Vector3(ten.r, ten.g, ten.b))
		for k in [["sac", Profil.SAC[v.sac][1]], ["goz", Profil.GOZ[v.goz][1]]]:
			kafa_mat.set_shader_parameter(k[0], k[1] if k[1] != null else Color(0, 0, 0, 0))
	kiyafetle(v)
	var y: float = Profil.OLCU.yapi[v.yapi][1]
	scale = Vector3(y, Profil.OLCU.boy[v.boy][1], y)
	var yz: float = Profil.OLCU.yuz[v.yuz][1]
	_kemik_olcek("Bip01 Head", Vector3.ONE * (1.0 + (yz - 1.0) * 0.5))
	for yan in ["L", "R"]:
		_kemik_olcek("Bip01 %s Hand" % yan, Vector3.ONE * Profil.OLCU.el[v.el][1])
		_kemik_olcek("Bip01 %s Foot" % yan, Vector3.ONE * Profil.OLCU.ayak[v.ayak][1])

func _kemik_olcek(ad: String, o: Vector3) -> void:
	var k := iskelet.find_bone(ad)
	if k >= 0:
		iskelet.set_bone_pose_scale(k, o)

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

var oturus = null  # araçta: ayak, direksiyon yeri (kalçaya göre), dönüş, motor mu

## kalça verilen dünya noktasına gelecek şekilde oturur
func otur(kalca: Vector3, aci: float, ayak: Vector3, simit: Vector3, don: float, motor: bool) -> void:
	oturus = [ayak, simit, don, motor]
	oyna("idle", 0.0)
	silah.visible = false
	rotation = Vector3(0, aci, 0)
	var yerel := iskelet.get_bone_global_pose(iskelet.find_bone("Bip01 Pelvis")).origin
	position = kalca - Basis(Vector3.UP, aci) * (yerel * scale)

func in_araçtan() -> void:
	oturus = null
	silah.visible = true

func _bacak(s: Skeleton3D, yan: String, hedef: Vector3, diz: Vector3) -> void:
	var ust := s.find_bone("Bip01 %s Thigh" % yan)
	var on := s.find_bone("Bip01 %s Calf" % yan)
	var el := s.find_bone("Bip01 %s Foot" % yan)
	var o := s.get_bone_global_pose(ust).origin
	var a := o.distance_to(s.get_bone_global_pose(on).origin)
	var b := s.get_bone_global_pose(on).origin.distance_to(s.get_bone_global_pose(el).origin)
	var yon := hedef - o
	var d := clampf(yon.length(), 0.05, a + b - 0.005)
	yon = yon.normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var yana := (diz - yon * diz.dot(yon)).normalized()
	_cevir(s, ust, on, o + yon * x + yana * sqrt(maxf(a * a - x * x, 0.0)))
	_cevir(s, on, el, o + yon * d)

func _otur_pozu(s: Skeleton3D) -> void:
	var p := kemik_yeri(s, "Bip01 Pelvis")
	var motor: bool = oturus[3]
	if motor:
		var sp := s.find_bone("Bip01 Spine1")
		var g := s.get_bone_global_pose(sp)
		g.basis = Basis(Vector3.RIGHT, 0.38) * g.basis
		s.set_bone_global_pose(sp, g)
	var ayak: Vector3 = oturus[0]
	_bacak(s, "L", p + ayak, Vector3(0.25 if motor else 0.05, 1.0, 0.6))
	_bacak(s, "R", p + Vector3(-ayak.x, ayak.y, ayak.z), Vector3(-0.25 if motor else -0.05, 1.0, 0.6))
	var simit: Vector3 = p + oturus[1]
	var don: float = oturus[2]
	for yan in [["L", 1.0], ["R", -1.0]]:
		var el: Vector3
		if motor:
			el = simit + Basis(Vector3.UP, -don) * Vector3(yan[1] * 0.31, 0, -0.02)
		else:
			el = simit + Basis(Vector3.BACK, clampf(don, -1.3, 1.3)) * Vector3(yan[1] * 0.17, 0.02, -0.03)
		_kol(s, yan[0], el, Vector3(yan[1] * 0.7, -1.0, -0.2))

func kollari_kur(s: Skeleton3D) -> void:
	if oturus:
		_otur_pozu(s)
		return
	if sars > 0.0:
		var sp := s.find_bone("Bip01 Spine1")
		var g := s.get_bone_global_pose(sp)
		g.basis = Basis(Vector3.RIGHT, -0.35 * sars) * g.basis
		s.set_bone_global_pose(sp, g)
	var gogus := kemik_yeri(s, "Bip01 Spine2")
	var don := Basis(Vector3.RIGHT, -nisan)
	if tur == "haydar":
		# sağ elde sopa: beklerken omuza kalkık, vururken öne iner
		var a := sin(clampf(1.0 - savur, 0.0, 1.0) * PI) if savur > 0.0 else 0.0
		var el := gogus + Vector3(-0.3, -0.36, 0.1).lerp(Vector3(-0.16, -0.02, 0.38), a)
		_kol(s, "R", el, Vector3(-0.7, -1.0, -0.2))
		_parmaklar(s, ["R"])
		# beklerken yanda aşağı sarkar; vururken yukarıdan öne iner
		var aci := 1.25
		if savur > 0.0:
			aci = lerpf(-1.3, 0.5, clampf((1.0 - savur) * 1.6, 0.0, 1.0))
		silah.transform = Transform3D(Basis(Vector3.RIGHT, aci), el + Vector3(0, 0.0, 0.04))
		return
	var kisa := tur == "pistol"
	var kabza := gogus + don * (Vector3(-0.05, 0.08, 0.40) if kisa else Vector3(-0.12, -0.02, 0.20))
	var on_el := kabza + don * (Vector3(0.05, -0.02, 0.0) if kisa else Vector3(0.07, 0.04, 0.28))
	_kol(s, "R", kabza + don * Vector3(-0.03, -0.02, -0.06), Vector3(-0.6, -1.0, -0.2))
	_kol(s, "L", on_el + don * Vector3(0.03, -0.03, -0.05), Vector3(0.8, -0.8, 0.0))
	_parmaklar(s, ["R", "L"])
	silah.transform = Transform3D(don, kabza + don * Vector3(0, 0.03, 0.04))

func _parmaklar(s: Skeleton3D, yanlar: Array) -> void:
	for yan in yanlar:
		for p in range(1, 5):
			for u in ["", "1"]:
				var k := s.find_bone("Bip01 %s Finger%d%s" % [yan, p, u])
				if k >= 0:
					s.set_bone_pose_rotation(k, s.get_bone_rest(k).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, 0.85))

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
