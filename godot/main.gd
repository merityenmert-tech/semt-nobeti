extends Node3D
const KAHRAMAN := [["KAAN",0,"rifle","Timin lideri"],["ELİF",6,"sniper","Keskin nişancı"],["BARAN",2,"lmg","Ağır silahçı"],["ZEYNEP",7,"pistol","Sağlıkçı"],["ARDA",1,"rifle","Hızlı koşar"],["CEMAL",3,"pompa","Yakın dövüş"],["DENİZ",4,"av","İzci"],["YİĞİT",5,"sniper","Uzak mesafe"]]
const SILAH := {"rifle":["Piyade tüfeği",24,0.13,30,90.0,1.6],"sniper":["Keskin nişancı",110,1.1,5,220.0,2.4],"lmg":["Ağır makineli",21,0.1,100,80.0,3.5],"pistol":["Tabanca",26,0.28,15,50.0,1.0],"pompa":["Pompalı",95,0.8,6,32.0,2.6],"av":["Çifte",110,0.55,2,35.0,1.5],"haydar":["Haydar",60,0.7,0,2.4,0.0]}
const RAKIP_SAYISI := 32
const SES := {"rifle":"rifle","lmg":"rifle","sniper":"sniper","pistol":"pistol","pompa":"shotgun","av":"shotgun"}

const ILCE := [["kadikoy","Kadıköy"],["uskudar","Üsküdar"],["besiktas","Beşiktaş"],["sariyer","Sarıyer"],["beykoz","Beykoz"],["eyupsultan","Eyüpsultan"],["adalar","Adalar"],["kartal","Kartal"],["pendik","Pendik"],["tuzla","Tuzla"],["silivri","Silivri"],["buyukcekmece","B.Çekmece"],["sile","Şile"],["maltepe","Maltepe"],["bakirkoy","Bakırköy"],["zeytinburnu","Zeytinburnu"],["fatih","Fatih"],["beyoglu","Beyoğlu"],["avcilar","Avcılar"],["beylikduzu","Beylikdüzü"],["kucukcekmece","K.Çekmece"],["arnavutkoy","Arnavutköy"]]
static var ilce := "kadikoy"
static var secili_hava := "acik"
static var secili_kahraman := 0
static var secili_oto := true
var deniz: Dictionary
var hava: Hava
var ortam: Environment
var gok: ShaderMaterial
var gunes: DirectionalLight3D
var H: Dictionary
var solid: PackedByteArray
var su: PackedByteArray
var gw: int
var gh: int
var yarim: Vector2
var yol_ag: AStarGrid2D
var kam: Camera3D
var hud: Control
var durum := "menu"  # menu, heli, atla, parasut, yer, bitti
var kahraman := secili_kahraman
var ben: Asker
var poz := Vector3.ZERO
var yaw := 0.0
var egim := -0.1
var can := 100.0
var mermi := 30
var yedek := 120
var bekle := 0.0
var doldur := 0.0
var egik := false
var kosuyor := false
var adim_hizi := 0.0
var gozden := false  # kamera karakterin gözünde
var durbun := false
var oto := secili_oto
var ates_basili := false
var hareket := Vector2.ZERO
var dusmanlar: Array = []
var araclar: Array = []
var vapurlar: Array = []
var silah_mesh := {}
var sesler := {}
var adim_yolu := 0.0
var adim_yeri := Vector3.ZERO
var donguler := {}
var kendi_silah := {}  # silah sesi -> hep hazır duran oynatıcı
var calan := 0         # aynı anda çalan konumlu ses sayısı
var heli: Node3D
var esya: Esya
var surus: Surus
var ic := PackedByteArray()
var odalar: Array[Vector3] = []
var zirh := 0.0       # yeleğin kalan dayanıklılığı
var kask := 0
var yelek := 0
var canta := 0
var sopa := false      # Haydar var mı
var sopada := false    # elde Haydar mı
var asil_silah := "rifle"
var kat: Kat
var kapilar: Array = []
var kesilecek: Array[ShaderMaterial] = []
var zorluk := 1.0
var ses_t := 0.0       # oyuncunun son atışının duyulma süresi
var ses_yeri := Vector3.ZERO
var alan_disi := false
var kat_b := -1        # oyuncunun içinde ya da çatısında olduğu bina
var kazanc := [0, 0]   # bu görevde kazanılan para ve tecrübe
var ekran := ""        # menüde: "", "magaza", "karakter"
var med := 1
var bomba := 2
var yukselis := 0.0
var parasut: Node3D
var zaman := 0.0
var surukle := 0.0  # oyuncu bakışı çevirirken otomatik nişan karışmaz
var vurus := 0.0
var hasar := 0.0
var mesaj := ""
var mesaj_t := 0.0
var mermi_mat: StandardMaterial3D
var sinama := ""
var sabit_kamera := false

# ---------- kurulum ----------
func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sinama="):
			sinama = a.get_slice("=", 1)
		elif a.begins_with("--ilce="):
			ilce = a.get_slice("=", 1)
		elif a.begins_with("--hava="):
			secili_hava = a.get_slice("=", 1)
	H = JSON.parse_string(FileAccess.get_file_as_string("res://veri/%s/harita.json" % ilce))
	gw = int(H.gw)
	gh = int(H.gh)
	yarim = Vector2(H.hw, H.hh)
	solid = Veri.oku("res://veri/%s/solid.bin" % ilce)
	su = Veri.oku("res://veri/%s/su.bin" % ilce)
	_isik()
	_sehir()
	_yollar()
	_havayi_kur()
	for k in SILAH:
		if k == "haydar":
			continue
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = 0.65
		m.roughness = 0.38
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		silah_mesh[k] = Veri.tek("silah_" + k, m)
	for k in ["rifle", "sniper", "pistol", "shotgun", "adim0", "adim1", "adim2", "adim3", "adim4", "patlama", "sarjor", "al", "motor_rolanti", "motor_gaz", "pervane", "ruzgar"]:
		sesler[k] = load("res://ses/%s.wav" % k)
	for k in ["motor_rolanti", "motor_gaz", "pervane", "ruzgar"]:
		var w: AudioStreamWAV = sesler[k]
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	mermi_mat = StandardMaterial3D.new()
	mermi_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mermi_mat.albedo_color = Color(1.0, 0.8, 0.35)
	kam = Camera3D.new()
	kam.fov = 62
	kam.far = 1400
	kam.near = 0.08
	add_child(kam)
	silah_mesh["haydar"] = _haydar()
	kat = Kat.new()
	kat.oyun = self
	add_child(kat)
	kat.kesilecek = kesilecek
	kat.kur(kapilar)
	kesilecek.append_array(Cephe.kur(self, kat))
	surus = Surus.new()
	surus.oyun = self
	add_child(surus)
	_trafik_kur()
	surus.kur()
	var katman := CanvasLayer.new()
	add_child(katman)
	hud = load("res://hud.gd").new()
	hud.oyun = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	katman.add_child(hud)
	poz = _bos_yer(Vector3.ZERO, 0, 120)
	_cozunurluk()
	get_window().size_changed.connect(_cozunurluk)
	if sinama != "":
		_sinama()

# ---------- kasma önleme ----------
var kalite := 0      # 0: en iyi; kare hızı düştükçe artar
var fps_t := -4.0    # açılışta ölçme
var fps_kare := 0

## telefonun tam ekran çözünürlüğünde 3B çizmek pahalıdır: hedef yükseklik aşılırsa küçültülür
func _cozunurluk() -> void:
	var y := float(mini(get_window().size.x, get_window().size.y))
	var hedef: float = [720.0, 720.0, 640.0, 560.0][kalite]
	get_viewport().scaling_3d_scale = clampf(hedef / maxf(y, 1.0), 0.5, 1.0)

func _kalite_uygula() -> void:
	_cozunurluk()
	if kalite >= 1:
		ortam.glow_enabled = false
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		gunes.directional_shadow_max_distance = 55
	if kalite >= 2:
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		gunes.directional_shadow_max_distance = 40
	if kalite >= 3:
		gunes.shadow_enabled = false

## oyun sırasında 3 saniyede bir kare hızına bakar, düşükse bir basamak hafifletir
func _kare_izle() -> void:
	var sn := Time.get_ticks_msec() / 1000.0
	if durum != "yer" or sinama != "":
		fps_t = -4.0
		return
	if fps_t < 0.0:
		fps_t = sn
		fps_kare = 0
		return
	fps_kare += 1
	if sn - fps_t >= 3.0:
		if fps_kare / (sn - fps_t) < 42.0 and kalite < 3:
			kalite += 1
			_kalite_uygula()
		fps_t = sn
		fps_kare = 0

func _isik() -> void:
	var gk := ShaderMaterial.new()
	gk.shader = load("res://gok.gdshader")
	gok = gk
	gk.set_shader_parameter("ust", Color(0.2, 0.42, 0.78))
	gk.set_shader_parameter("ufuk", Color(0.84, 0.8, 0.74))
	var sky := Sky.new()
	sky.sky_material = gk
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	# gölgeler mosmor kalmasın: sıcak gri dolgu ışığı
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.62, 0.64)
	e.ambient_light_energy = 1.3
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 4.0
	e.tonemap_exposure = 0.82
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.3
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.02
	e.adjustment_saturation = 1.12
	ortam = e
	e.fog_enabled = true
	e.fog_light_color = Color(0.66, 0.74, 0.83)
	e.fog_density = 0.0016
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-34, -137, 0)
	g.light_color = Color(1.0, 0.86, 0.66)
	g.light_energy = 1.2
	g.shadow_enabled = true
	g.directional_shadow_max_distance = 90
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	g.shadow_bias = 0.06
	add_child(g)
	gunes = g

func _havayi_kur() -> void:
	var t := secili_hava
	if t == "rastgele":
		t = ["acik", "acik", "bulutlu", "yagmur", "kar", "firtina"].pick_random()
	hava = Hava.new()
	add_child(hava)
	hava.kur(t, ortam, gok, gunes, deniz)
	# cesetlerin üzerine düşeceği zemin
	var z := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = WorldBoundaryShape3D.new()
	z.add_child(s)
	add_child(z)

func _doku(ad: String) -> Texture2D:
	return load("res://tex/%s.jpg" % ad)

func _normal(ad: String, guc: float) -> ImageTexture:
	var im: Image = _doku(ad).get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_L8)
	im.bump_map_to_normal_map(guc)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _ekle(m: Mesh, golge := true, uzaklik := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if not golge:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if uzaklik > 0:
		mi.visibility_range_end = uzaklik
	add_child(mi)
	return mi

func _sehir() -> void:
	var d := ShaderMaterial.new()
	d.shader = load("res://dunya.gdshader")
	for k in ["siva", "tugla", "kiremit", "beton"]:
		d.set_shader_parameter(k, _doku(k))
	d.set_shader_parameter("siva_n", _normal("siva", 3.0))
	d.set_shader_parameter("tugla_n", _normal("tugla", 5.0))
	d.set_shader_parameter("tabela", load("res://tex/tabela.png"))
	for m in Veri.mesh(ilce + "/dunya", d, 60.0).values():
		_ekle(m)
	for m in Veri.mesh(ilce + "/detay", d, 60.0).values():
		_ekle(m, false, 150.0)
	for m in Veri.mesh(ilce + "/ufuk", d, 400.0).values():
		_ekle(m, false)
	for m in Veri.mesh(ilce + "/uzak", d, 600.0).values():
		_ekle(m, false)
	deniz = Sahil.kur(self)
	var b := Bina.kur(self, d)
	ic = b.ic
	odalar = b.odalar
	kapilar = b.kapi
	kesilecek = b.kesilen
	kesilecek.append(d)

# ---------- ızgara ----------
func _k(x: float, z: float) -> int:
	var i := int(floor(x + yarim.x))
	var j := int(floor(z + yarim.y))
	if i < 0 or j < 0 or i >= gw or j >= gh:
		return -1
	return j * gw + i

func dolu(x: float, z: float, r := 0.4) -> bool:
	for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var k := _k(x + o.x, z + o.y)
		if k < 0 or solid[k]:
			return true
	return false

func icerde(x: float, z: float) -> bool:
	var k := _k(x, z)
	return k >= 0 and ic.size() > k and ic[k] == 1

func _gorur(a: Vector3, b: Vector3) -> bool:
	var u := a + Vector3(0, 1.5, 0)
	var v := b + Vector3(0, 1.2, 0)
	# bulunulan binada duvar keser, pencere geçirir
	if kat_b >= 0 and kat.duvar_keser(kat_b, u, v):
		return false
	var n := int(ceil(u.distance_to(v)))
	for i in range(1, n):
		if kat.engel(u.lerp(v, float(i) / n), kat_b):
			return false
	return true

func _haydar() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profil := [[-0.14, 0.001], [-0.13, 0.03], [-0.1, 0.021], [0.1, 0.022], [0.45, 0.036], [0.68, 0.044], [0.72, 0.03], [0.73, 0.001]]
	for i in profil.size() - 1:
		for j in 10:
			var q := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = c[1] * TAU / 10.0
				q.append(Vector3(cos(a) * profil[c[0]][1], sin(a) * profil[c[0]][1], profil[c[0]][0]))
			for x in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(0.16, 0.1, 0.06) if i < 3 else Color(0.55, 0.36, 0.18))
				st.add_vertex(q[x])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var am := st.commit()
	am.surface_set_material(0, m)
	return am

# ---------- teçhizat ----------
const YELEK_DAYANIM := [0.0, 40.0, 70.0, 100.0]
const KORUMA := [0.0, 0.3, 0.42, 0.55]

func silah_turu() -> String:
	return asil_silah

func tasima_siniri() -> int:
	return 2 + canta * 2

func yedek_siniri() -> int:
	return maxi(SILAH[asil_silah][3], 1) * (5 + canta * 3)

## daha iyisiyse (ya da yelek yıprandıysa) takar
func kusan(tur: String, sev: int) -> bool:
	if tur == "kask":
		if sev <= kask:
			return false
		kask = sev
	elif tur == "canta":
		if sev <= canta:
			return false
		canta = sev
	else:
		if sev < yelek or (sev == yelek and zirh >= YELEK_DAYANIM[sev] * 0.9):
			return false
		yelek = sev
		zirh = YELEK_DAYANIM[sev]
	if ben:
		ben.kusan(kask, yelek, canta)
		bilgi("%s Sv.%d takıldı" % [{"kask": "Kask", "yelek": "Çelik yelek", "canta": "Çanta"}[tur], sev])
	return true

## bulunan kıyafet, ayakkabı ya da eldiven (kalıcı olur)
func kiyafet_al(ad: String) -> void:
	var v := Profil.yukle()
	var parcalar: Array = Profil.SET[ad].values() if Profil.SET.has(ad) else (["spor_beyaz"] if ad == "spor" else [ad])
	for p in parcalar:
		if not Profil.var_mi(p):
			v.alinan.append(p)
		Profil.giy(p)
	Profil.kaydet()
	ben.kiyafetle(v)
	bilgi(Esya.KIYAFET_AD[ad] + " giyildi")

func sopa_degistir() -> void:
	if not sopa or ben == null:
		return
	sopada = not sopada
	var t := "haydar" if sopada else asil_silah
	ben.silah_degistir(t, silah_mesh[t])
	doldur = 0.0
	durbun = false

func _bos_yer(merkez: Vector3, r0: float, r1: float) -> Vector3:
	for t in 4000:
		var a := randf() * TAU
		var r := randf_range(r0, r1 + t * 0.05)
		var x := merkez.x + cos(a) * r
		var z := merkez.z + sin(a) * r
		if not icerde(x, z) and not dolu(x, z, 1.2) and bagli(x, z):
			return Vector3(x, 0, z)
	return Vector3.ZERO

## yaya ağının parçaları (adalar gibi birden çok olabilir): her soruda yol aramak yerine bir kez boyanır
var bolge := PackedInt32Array()

func parca(x: float, z: float) -> int:
	if bolge.is_empty():
		return 1
	var h := _h(x, z)
	return bolge[h.y * (gw / 2) + h.x]

## küçük kapalı avlular ve duvar içleri sayılmaz
func bagli(x: float, z: float) -> bool:
	return parca(x, z) > 0

## hedefe en yakın, aynı parçadaki açık nokta
func _acik_nokta(p: Vector3, no: int) -> Vector3:
	for r in range(2, 60, 3):
		for k in 8:
			var q := p + Vector3(sin(k * TAU / 8), 0, cos(k * TAU / 8)) * r
			if parca(q.x, q.z) == no:
				return q
	return Vector3.INF

func _bolge_kur(a: AStarGrid2D) -> void:
	var w := gw / 2
	var h := gh / 2
	var kapali := PackedByteArray()
	kapali.resize(w * h)
	for j in h:
		for i in w:
			if a.is_point_solid(Vector2i(i, j)):
				kapali[j * w + i] = 1
	bolge.resize(w * h)
	bolge.fill(0)
	var no := 0
	for bas in w * h:
		if kapali[bas]:
			continue
		var yigin := PackedInt32Array([bas])
		kapali[bas] = 1
		var k := 0
		while k < yigin.size():
			var c := yigin[k]
			k += 1
			var x := c % w
			for n in [c - w, c + w, c - 1 if x > 0 else -1, c + 1 if x < w - 1 else -1]:
				if n >= 0 and n < w * h and not kapali[n]:
					kapali[n] = 1
					yigin.append(n)
		if yigin.size() >= 400:
			no += 1
			for c in yigin:
				bolge[c] = no

func _h(x: float, z: float) -> Vector2i:
	return Vector2i(clampi(int(floor((x + yarim.x) / 2.0)), 0, gw / 2 - 1), clampi(int(floor((z + yarim.y) / 2.0)), 0, gh / 2 - 1))

func _yollar() -> void:
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, gw / 2, gh / 2)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for j in gh / 2:
		for i in gw / 2:
			var k := j * 2 * gw + i * 2
			if solid[k] + solid[k + 1] + solid[k + gw] + solid[k + gw + 1] > 1:
				a.set_point_solid(Vector2i(i, j))
	yol_ag = a
	_bolge_kur(a)

# ---------- trafik ve vapur ----------
var dugum := {}
var kenar: Array = []

func _trafik_kur() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = 0.45
	mat.roughness = 0.22
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var i := 0
	for p in H.park:
		if su[maxi(_k(p[0], p[1]), 0)]:
			continue
		surus.yeni(Arac.SIRA[i % Arac.SIRA.size()], Vector3(p[0], 0, p[1]), p[2])
		i += 1
	for yol in H.yol:
		for s in range(yol.size() - 1):
			var a := Vector2(yol[s][0], yol[s][1])
			var b := Vector2(yol[s + 1][0], yol[s + 1][1])
			if a.distance_to(b) < 0.5:
				continue
			for p in [a, b]:
				if not dugum.has(p):
					dugum[p] = []
			dugum[a].append(b)
			dugum[b].append(a)
			if absf(a.x) < yarim.x and absf(a.y) < yarim.y and not su[maxi(_k(a.x, a.y), 0)]:
				kenar.append([a, b])
	for n in (0 if kenar.is_empty() else (4 if ilce == "adalar" else 36)):
		var e: Array = kenar.pick_random()
		var kayit := surus.yeni(["sedan", "hatch", "taksi", "sedan", "pikap", "minibus", "taksi", "motosiklet"][n % 8], Vector3.ZERO, 0.0)
		var m: Node3D = kayit.n
		var c := {"a": e[0], "b": e[1], "s": randf() * e[0].distance_to(e[1]), "hiz": randf_range(6, 10), "v": 6.0, "n": m, "yaw": 0.0}
		araclar.append(c)
		kayit.trafik = c
		_arac_yerlestir(c, 1.0)
	var vm := Veri.tek("vapur", mat)
	var im := Veri.tek("iz", mat)
	for h in H.hat:
		var v := Node3D.new()
		add_child(v)
		for m in [vm, im]:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			v.add_child(mi)
		vapurlar.append([v, h])

## önümdeki şeye göre izin verilen hız
func _onde_hiz(ben_p: Vector3, ileri: Vector3, o: Vector3, pay: float) -> float:
	var f := o - ben_p
	var i := f.dot(ileri)
	if i > 0 and i < pay + 6.0 and f.y < 3 and absf(f.x * ileri.z - f.z * ileri.x) < 1.9:
		return maxf(0.0, (i - pay) * 1.6)
	return 99.0

func _arac_yerlestir(c: Dictionary, k: float) -> void:
	var d: Vector2 = (c.b - c.a).normalized()
	var p: Vector2 = c.a + d * c.s + Vector2(-d.y, d.x) * 1.6
	var m: Node3D = c.n
	m.position = m.position.lerp(Vector3(p.x, 0, p.y), k)
	c.yaw = lerp_angle(c.yaw, atan2(d.x, d.y), k)
	m.rotation.y = c.yaw

func _trafik(dt: float) -> void:
	for c in araclar:
		var m: Node3D = c.n
		var ileri := Vector3(sin(c.yaw), 0, cos(c.yaw))
		var hedef: float = c.hiz
		var oyuncu := _onde_hiz(m.position, ileri, poz, 6.0)
		var diger := c.hiz as float
		for o in araclar:
			if o != c:
				diger = minf(diger, _onde_hiz(m.position, ileri, o.n.position, 6.0))
		# oyuncunun yol ortasında bıraktığı araçlar
		for o in surus.arabalar:
			if o.has("birakildi") and not is_same(o, surus.arac):
				diger = minf(diger, _onde_hiz(m.position, ileri, o.n.position, 6.0))
		for o in surus.otobusler:
			diger = minf(diger, _onde_hiz(m.position, ileri, o.n.position, 12.0))
		hedef = minf(hedef, minf(oyuncu, diger))
		# kavşakta iki araç birbirini sonsuza dek beklemesin; oyuncuyu ise bekler
		c.bekle = c.get("bekle", 0.0) + dt if c.v < 0.3 and diger < 0.3 else 0.0
		if c.bekle > c.get("sabir", 4.0):
			c.bekle = 0.0
			c.sabir = randf_range(3.0, 7.0)
			var t: Vector2 = c.a
			c.a = c.b
			c.b = t
			c.s = maxf(0.0, c.a.distance_to(c.b) - c.s)
		c.v += (hedef - c.v) * minf(1.0, dt * (6.0 if hedef < c.v else 2.5))
		c.s += c.v * dt
		var l: float = c.a.distance_to(c.b)
		while c.s > l:
			c.s -= l
			var se: Array = dugum[c.b].filter(func(n): return n != c.a)
			var sonraki: Vector2 = se.pick_random() if se.size() > 0 else c.a
			c.a = c.b
			c.b = sonraki
			l = maxf(c.a.distance_to(c.b), 0.5)
		_arac_yerlestir(c, minf(1.0, dt * 7.0))
	for i in vapurlar.size():
		var h: Array = vapurlar[i][1]
		var tur := fmod(zaman * 5.0 + i * 90.0, 2.0 * h[4])
		var ileri_mi: bool = tur < h[4]
		var d: float = tur if ileri_mi else 2.0 * h[4] - tur
		var v: Node3D = vapurlar[i][0]
		v.position = Vector3(h[0] + h[2] * d, Sahil.DENIZ + sin(zaman * 1.1 + i * 2) * 0.1 * deniz.dalga, h[1] + h[3] * d)
		v.rotation.y = atan2(h[2], h[3]) + (0.0 if ileri_mi else PI)

# ---------- oyun akışı ----------
func basla() -> void:
	var k: Array = KAHRAMAN[kahraman]
	secili_kahraman = kahraman
	zorluk = zorluk_katsayisi()
	ben = Asker.new()
	add_child(ben)
	ben.kur(k[1], k[2], silah_mesh[k[2]])
	asil_silah = k[2]
	mermi = SILAH[k[2]][3]
	can = 100
	var p := Profil.yukle()
	ben.giyin(p)
	kask = Profil.baslangic("kask")
	canta = Profil.baslangic("canta")
	yelek = maxi(Profil.baslangic("yelek"), 2 if k[0] == "BARAN" else 0)
	zirh = YELEK_DAYANIM[yelek]
	ben.kusan(kask, yelek, canta)
	sopa = Profil.var_mi("haydar")
	sopada = false
	kazanc = [0, 0]
	yedek = mermi * 4
	med = 1
	bomba = 2
	esya = Esya.new()
	esya.oyun = self
	add_child(esya)
	esya.kur()
	# bina içlerinde de malzeme bulunsun
	var od := odalar.duplicate()
	od.shuffle()
	for i in mini(70, od.size()):
		esya.birak(esya.seviyeli(["rifle", "can", "sniper", "yelek", "mermi", "kask", "canta", "bomba", "pompa", "haydar", "kiyafet"][i % 11]), od[i])
	_heli_kur()
	durum = "heli"
	var h := _bos_yer(Vector3.ZERO, 0, 100)
	_rota_kur()
	poz = _rota(0.0)
	heli.position = poz
	var ilk := _rota(2.0) - poz
	yaw = atan2(ilk.x, ilk.z)
	egim = -0.5
	for i in RAKIP_SAYISI:
		var a := Asker.new()
		add_child(a)
		var t: String = ["rifle", "rifle", "rifle", "pistol", "pompa", "lmg"].pick_random()
		a.kur([1, 2, 4, 5][i % 4], t, silah_mesh[t], true)
		a.position = _bos_yer(h, 30, 190)
		var komutan := i == RAKIP_SAYISI - 1
		# zorlaştıkça rakiplerin teçhizatı iyileşir
		var sv := [0, 0, 0, 1, 1, 1, 2, 2, 3] if zorluk < 1.15 else ([0, 1, 1, 2, 2, 2, 3, 3] if zorluk < 1.5 else [1, 2, 2, 3, 3, 3])
		var d := {"n": a, "can": (300.0 if komutan else 100.0) * (0.8 + 0.2 * zorluk), "yol": PackedVector2Array(), "t": randf(), "ates": randf_range(0.8, 2.0), "t2": t,
			"hedef": null, "gez": a.position, "merak": null, "mod": "", "evre": "", "siper": Vector3.ZERO, "tehdit": null, "sure": 0.0, "toplam": 0.0, "mermi": 0, "egik": false, "tam_can": 0.0,
			"kask": 3 if komutan else sv.pick_random(), "yelek": 3 if komutan else sv.pick_random(), "canta": 3 if komutan else sv.pick_random(),
			"kiyafet": ["", "", "", "", "", "sporcu", "sivil", "gece"].pick_random()}
		d.tam_can = d.can
		a.kusan(d.kask, d.yelek, d.canta)
		if d.kiyafet != "":
			a.kiyafetle(Profil.SET[d.kiyafet])
		dusmanlar.append(d)
	bilgi("Helikopterden istediğin yerde ATLA")

func bilgi(s: String) -> void:
	mesaj = s
	mesaj_t = 4.0

func _kutu(ust: Node3D, boyut: Vector3, yer: Vector3, renk: Color, mesh: PrimitiveMesh = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if mesh == null:
		var b := BoxMesh.new()
		b.size = boyut
		mesh = b
	var mt := StandardMaterial3D.new()
	mt.albedo_color = renk
	mt.metallic = 0.3
	mt.roughness = 0.5
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mt
	m.mesh = mesh
	m.position = yer
	ust.add_child(m)
	return m

func _heli_kur() -> void:
	heli = Heli.new()
	heli.scale = Vector3.ONE * 1.4
	add_child(heli)
	# yerden de duyulan pervane
	heli_sesi = AudioStreamPlayer3D.new()
	heli_sesi.stream = sesler.pervane
	heli_sesi.unit_size = 30
	heli_sesi.max_distance = 420
	heli_sesi.attenuation_filter_cutoff_hz = 20500.0
	heli_sesi.volume_db = -80.0
	heli_sesi.autoplay = true
	heli.add_child(heli_sesi)

var rota_t := 0.0
var rota_sure := 24.0
var rota_yon := 0.0
var rota_a := Vector3.ZERO
var rota_b := Vector3.ZERO

## ilçenin bir ucundan öbür ucuna kavisli uçuş
func _rota_kur() -> void:
	var a := randf() * TAU
	var yon := Vector3(cos(a), 0, sin(a))
	var r := minf(yarim.x, yarim.y) * 0.62
	rota_a = -yon * r
	rota_b = yon * r
	rota_sure = rota_a.distance_to(rota_b) / 26.0
	rota_t = 0.0
	rota_yon = atan2(yon.x, yon.z)

func _rota(t: float) -> Vector3:
	var k := t / rota_sure
	var yan := Vector3(-(rota_b.z - rota_a.z), 0, rota_b.x - rota_a.x).normalized()
	if k <= 1.0:
		return rota_a.lerp(rota_b, k) + yan * sin(k * PI) * 70.0 + Vector3(0, 110.0 + sin(t * 0.9) * 1.5, 0)
	# indirdikten sonra ilçe üstünde geniş turlar atar
	var r := rota_b.length()
	var aci := atan2(rota_b.z, rota_b.x) + (t - rota_sure) * 24.0 / maxf(r, 60.0)
	var gecis := clampf((t - rota_sure) / 6.0, 0.0, 1.0)
	var tur := Vector3(cos(aci) * r, 85.0, sin(aci) * r)
	var duz := rota_b + (rota_b - rota_a).normalized() * (t - rota_sure) * 20.0 + Vector3(0, 108, 0)
	return duz.lerp(tur, gecis)

func _heli_uc(dt: float) -> void:
	rota_t += dt
	var p := _rota(rota_t)
	var v := _rota(rota_t + 0.4) - p
	var onceki := heli.rotation.y
	heli.position = p
	heli.rotation.y = atan2(v.x, v.z)
	# burun hafif aşağıda, dönüşte gövde içeri yatar
	heli.rotation.x = 0.09
	heli.rotation.z = lerpf(heli.rotation.z, clampf(-angle_difference(onceki, heli.rotation.y) / maxf(dt, 0.001) * 0.9, -0.35, 0.35), minf(1.0, dt * 2.0))
	if heli_sesi:
		heli_sesi.volume_db = -6.0 if durum != "heli" else -80.0

var heli_sesi: AudioStreamPlayer3D

func atla() -> void:
	if durum == "heli":
		durum = "atla"
		poz.y -= 2
		bilgi("Serbest düşüş · PARAŞÜT düğmesine bas")
	elif durum == "atla":
		_parasut_ac()

func _parasut_ac() -> void:
	durum = "parasut"
	parasut = Node3D.new()
	add_child(parasut)
	for i in 10:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var halka := [[2.6, 4.0], [2.0, 4.8], [1.0, 5.3], [0.0, 5.45]]
		for j in 3:
			var p := []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = q[0] * TAU / 10.0
				p.append(Vector3(sin(a) * halka[q[1]][0], halka[q[1]][1], cos(a) * halka[q[1]][0]))
			for x in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[x])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.82, 0.04, 0.07) if i % 2 else Color(0.93, 0.93, 0.9)
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.roughness = 0.8
		mi.material_override = mt
		parasut.add_child(mi)
		var a := i * TAU / 10.0
		var uc := Vector3(sin(a) * 2.6, 4.0, cos(a) * 2.6)
		var ip := _kutu(parasut, Vector3(0.015, 0.015, uc.distance_to(Vector3(0, 1.5, 0))), (uc + Vector3(0, 1.5, 0)) / 2.0, Color(0.1, 0.1, 0.1))
		ip.look_at_from_position(ip.position, uc, Vector3.RIGHT)

# ---------- her kare ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	zaman += dt
	_kare_izle()
	mesaj_t -= dt
	vurus -= dt
	hasar -= dt
	surukle -= dt
	_trafik(dt)
	hava.izle(kam, dt)
	if durum == "menu" and ekran != "":
		return  # mağaza ve gardırop kendi vitrinini çizer
	if durum == "menu":
		var a := zaman * 0.06
		kam.position = poz + Vector3(sin(a) * 30, 16, cos(a) * 30)
		kam.look_at(poz + Vector3(0, 4, 0))
		return
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var sag := Vector3(-f.z, 0, f.x)
	var gir := hareket
	gir.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	gir.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	gir = gir.limit_length(1.0)
	var dx := sag * gir.x - f * gir.y
	if heli:
		_heli_uc(dt)
	if durum == "heli":
		var once := poz
		poz = heli.position
		# kamera helikopterle birlikte döner; parmakla çevrilen açı korunur
		var v := poz - once
		if v.length() > 0.05:
			yaw += angle_difference(rota_yon, atan2(v.x, v.z))
			rota_yon = atan2(v.x, v.z)
		ben.visible = false
		if rota_t > rota_sure:
			atla()
	else:
		ben.visible = true
	if durum == "atla" or durum == "parasut":
		var dusus := 6.0 if durum == "parasut" else 30.0
		poz += dx * (9.0 if durum == "parasut" else 16.0) * dt
		poz.y -= dusus * dt
		if durum == "atla" and poz.y < 45:
			_parasut_ac()
		var cati := kat.yukseklik(poz.x, poz.z)
		if cati > 0 and poz.y <= cati and poz.y > cati - 2.5:
			_in_yere(cati)
		elif poz.y < 25 and cati == 0 and dolu(poz.x, poz.z, 0.6):
			var h := _bos_yer(Vector3(poz.x, 0, poz.z), 0, 15)
			poz.x = move_toward(poz.x, h.x, dt * 10)
			poz.z = move_toward(poz.z, h.z, dt * 10)
		if durum != "yer" and poz.y <= 0:
			poz.y = 0
			if dolu(poz.x, poz.z, 0.5) or icerde(poz.x, poz.z):
				poz = _bos_yer(poz, 0, 20)
			_in_yere(0.0)
		ben.oyna("idle", 0)
	elif durum == "yer" and surus.arac:
		# araçta yön ve gaz ayrı düğmelerden gelir
		var t: Dictionary = hud.tuslar()
		var surgu := Vector2(float(t.sag) - float(t.sol), float(t.fren) - float(t.gaz))
		surgu.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
		surgu.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
		if surgu == Vector2.ZERO and sinama != "":
			surgu = gir
		surus.sur(dt, surgu)
		esya.guncelle(dt)
		_dusman(dt)
		if can <= 0 and durum == "yer":
			durum = "bitti"
			bilgi("VURULDUN")
	elif durum == "yer":
		# koşma sınırında parmak titrese de yürüyüşle koşu arasında gidip gelmez
		kosuyor = gir.length() > (0.42 if kosuyor else 0.6)
		var hiz := 2.0 if (egik or durbun) else ((6.6 if ben.tur != "lmg" else 5.6) if kosuyor else 2.6)
		if hava.tur == "kar":
			hiz *= 0.85
		elif hava.tur == "firtina":
			hiz *= 0.92
		if Profil.yukle().ayakkabi.begins_with("spor"):
			hiz *= 1.09
		var eski := poz
		if gir.length() > 0.12:
			if kat_b >= 0:
				# binada: duvarlar, merdiven basamakları ve çatı korkuluğu
				var y: Array = kat.yuru(kat_b, poz, dx.normalized() * minf(hiz, 4.2) * dt if poz.y > 0.02 and not kat.catida(kat_b, poz.y) else dx.normalized() * hiz * dt)
				poz = y[0]
				kat_b = y[1]
			else:
				var d := dx.normalized() * hiz * dt
				var w := Vector2(poz.x + d.x, poz.z + d.z)
				var g := kat.kapidan(w) if poz.y < 0.1 else -1
				if g >= 0:
					poz.x = w.x
					poz.z = w.y
					if Geometry2D.is_point_in_polygon(w, kat.poligon[g]):
						kat_b = g
						kat.ac(g)
				else:
					_yuru(d)
		if kat_b < 0 and poz.y < 0.1:
			var b := kat.bina(poz.x, poz.z)
			if b >= 0 and icerde(poz.x, poz.z):
				kat_b = b
				kat.ac(b)
		var gercek := eski.distance_to(poz) / maxf(dt, 0.001)
		# duvara sürtünürken anlık hız oynasa da adım düzeni bozulmaz
		adim_hizi = lerpf(adim_hizi, gercek, minf(1.0, dt * 6.0))
		var kos := kosuyor and not durbun and adim_hizi > (1.2 if ben.durum == "run" else 3.0)
		if egik:
			ben.oyna("crouch", 0)
		elif kos:
			ben.oyna("run", maxf(adim_hizi, 3.5))
		elif adim_hizi > (0.2 if ben.durum in ["walk", "run"] else 0.5):
			ben.oyna("walk", adim_hizi)
		else:
			ben.oyna("idle", 0)
		_silah(dt)
		_dusman(dt)
		esya.guncelle(dt)
		if can <= 0 and durum == "yer":
			durum = "bitti"
			bilgi("VURULDUN")
	if surus.arac:
		surus.surucu()
	else:
		ben.visible = durum != "heli"
		ben.position = poz
		ben.rotation.y = yaw
		ben.nisan = clampf(egim + 0.05, -0.6, 0.6)
	kat.goster(kat_b if durum == "yer" and surus.arac == null else -1)
	_adim_ve_motor()
	if parasut:
		parasut.position = poz
		parasut.rotation.y = yaw
	if not sabit_kamera:
		if surus.arac:
			surus.kamera(dt)
		else:
			_kamera(dt)

## duvara çarpınca takılmaz: eksen boyunca, olmazsa köşeden süzülerek geçer
func _yuru(d: Vector3) -> void:
	var eski := poz
	# duvara sıkışmışsa uzaklaşan yöne yürüyebilsin
	var sikisik := kat.takili(poz.x, poz.z, 0.25)
	var su_an := kat.aciklik(Vector2(poz.x, poz.z)) if sikisik else 0.0
	var arac_once := surus.engel(poz, 0.3)
	var gecer := func(x: float, z: float) -> bool:
		if surus.engel(Vector3(x, poz.y, z), 0.3) > arac_once + 0.001:
			return false
		return not kat.takili(x, z, 0.25) or (sikisik and kat.aciklik(Vector2(x, z)) > su_an + 0.001)
	if gecer.call(poz.x + d.x, poz.z):
		poz.x += d.x
	if gecer.call(poz.x, poz.z + d.z):
		poz.z += d.z
	if eski.distance_to(poz) > d.length() * 0.35:
		return
	for a in [0.6, -0.6, 1.15, -1.15, 1.5, -1.5]:
		var e := d.rotated(Vector3.UP, a)
		if not kat.takili(poz.x + e.x * 3.0, poz.z + e.z * 3.0, 0.25) and surus.engel(poz + e, 0.3) <= arac_once:
			poz += e
			return

func _in_yere(y: float) -> void:
	poz.y = y
	durum = "yer"
	kat_b = kat.bina(poz.x, poz.z) if y > 0 else -1
	if kat_b >= 0:
		kat.ac(kat_b)
	esya.inis(poz)
	surus.yakina(Vector3(poz.x, 0, poz.z))
	if parasut:
		parasut.queue_free()
		parasut = null
	egim = -0.1
	bilgi("Çatıya indin! Merdiven girişinden yürüyerek in." if y > 0 else "İndin. Son kalan sen ol!")

func zorluk_katsayisi() -> float:
	return [0.7, 1.0, 1.35][Profil.yukle().zorluk] + minf(Profil.seviye() - 1, 15) * 0.04

func _bakis() -> Vector3:
	return Vector3(sin(yaw) * cos(egim), sin(egim), cos(yaw) * cos(egim))

func _kamera(dt: float) -> void:
	var f := _bakis()
	var sag := Vector3(-cos(yaw), 0, sin(yaw))
	var boy := 1.1 if egik else 1.6
	var bas := poz + Vector3(0, boy, 0)
	var uzak := 3.4
	var yana := 0.7
	# omuz tarafı duvarsa kamera öbür omza geçer
	if durum == "yer" and kat_b < 0 and kat.takili(poz.x + sag.x * 0.8, poz.z + sag.z * 0.8, 0.1):
		yana = 0.15
	if durum == "heli":
		uzak = 19.0
		yana = 0.0
		bas.y += 2
	elif durum != "yer":
		uzak = 9.0
		yana = 0.0
		bas.y += 2
	if durbun:
		uzak = 0.9
		yana = minf(yana, 0.5) if yana > 0.2 else yana
	var hedef := bas + sag * yana - f * uzak
	if durum == "yer":
		# kamera duvarın içine girmesin
		var katta := kat_b >= 0 and not kat.catida(kat_b, poz.y)
		for i in range(1, 13):
			var p := bas.lerp(hedef, i / 12.0)
			var takildi := false
			if not katta:
				takildi = kat.engel(p) if poz.y > 1.5 else (p.y < kat.yukseklik(p.x, p.z) + 0.1 or (p.y < 3.0 and kat.takili(p.x, p.z, 0.15)))
			if takildi:
				hedef = bas.lerp(hedef, (i - 1) / 12.0)
				break
		hedef.y = maxf(hedef.y, maxf(0.3, poz.y + 0.2))
		# yalnız içerideyken ya da duvar kamerayı karaktere yapıştırınca gözden bakılır
		# (dürbünde kamera zaten yakın durur; bu yüzden gözden bakışa geçmez)
		var ara := Vector2(hedef.x - bas.x, hedef.z - bas.z).length()
		gozden = katta or ara < (0.95 if gozden else 0.7)
		if gozden:
			hedef = bas + Vector3(f.x, 0, f.z).normalized() * 0.12 + Vector3(0, 0.05, 0)
			ben.visible = false
	kam.position = hedef
	kam.look_at(hedef + f)
	kam.fov = lerpf(kam.fov, 24.0 if durbun else 62.0, minf(1.0, dt * 10))

## yürüdükçe adım sesi (koşarken uzun adım), sürerken rölanti ile gaz arasında geçen motor, düşerken rüzgâr
func _adim_ve_motor() -> void:
	var yurunen := Vector2(poz.x - adim_yeri.x, poz.z - adim_yeri.z).length()
	adim_yeri = poz
	if durum == "yer" and surus.arac == null and yurunen < 1.0:
		adim_yolu += yurunen
		var boy := 1.35 if ben.durum == "run" else 0.8
		if adim_yolu > boy:
			adim_yolu = 0.0
			_ses("adim%d" % (randi() % 5), poz, -20.0 if egik else (-9.0 if ben.durum == "run" else -13.0))
	var suruyor: bool = durum == "yer" and surus.arac != null
	var oran := 0.0
	if suruyor:
		oran = clampf(absf(surus.hiz) / Arac.TIP[surus.arac.tip].hiz, 0.0, 1.0)
	_dongu("motor_rolanti", suruyor, lerpf(-7.0, -20.0, oran), 0.9 + oran * 0.7)
	_dongu("motor_gaz", suruyor and oran > 0.02, lerpf(-24.0, -7.0, sqrt(oran)), 0.7 + oran * 0.75)
	_dongu("ruzgar", durum == "atla" or durum == "parasut", -6.0 if durum == "atla" else -15.0, 1.15 if durum == "atla" else 0.9)
	_dongu("pervane", durum == "heli", -8.0, 1.0)

## sürekli çalan sesler: istenince başlar, sesi ve perdesi yumuşak değişir
func _dongu(ad: String, acik: bool, db: float, perde: float) -> void:
	if not donguler.has(ad):
		if not acik:
			return
		var p := AudioStreamPlayer.new()
		p.stream = sesler[ad]
		p.volume_db = db
		p.pitch_scale = perde
		add_child(p)
		donguler[ad] = p
	var k: AudioStreamPlayer = donguler[ad]
	if acik:
		k.volume_db = lerpf(k.volume_db, db, 0.15)
		k.pitch_scale = lerpf(k.pitch_scale, perde, 0.12)
		if not k.playing:
			k.play()
	elif k.playing:
		k.stop()

# ---------- silah ve düşman ----------
## kendi silahın: konumsuz, süzgeçsiz ve her atışta yeni düğüm açmadan
func _atis_sesi(ad: String) -> void:
	if not kendi_silah.has(ad):
		var k := AudioStreamPlayer.new()
		k.stream = sesler[ad]
		k.max_polyphony = 4
		k.volume_db = -3.0
		add_child(k)
		kendi_silah[ad] = k
	kendi_silah[ad].pitch_scale = randf_range(0.97, 1.03)
	kendi_silah[ad].play()

func _ses(ad: String, yer: Vector3, db: float) -> void:
	# çok ses üst üste binince telefon kesik çalar
	if calan >= 10 and ad != "patlama":
		return
	calan += 1
	var p := AudioStreamPlayer3D.new()
	p.stream = sesler[ad]
	p.unit_size = 14
	# uzaktaki sesi boğan süzgeç kapalı
	p.attenuation_filter_cutoff_hz = 20500.0
	p.max_distance = 180.0
	p.tree_exited.connect(func(): calan -= 1)
	p.volume_db = db
	p.pitch_scale = randf_range(0.95, 1.05)
	add_child(p)
	p.position = yer
	p.finished.connect(p.queue_free)
	p.play()

func _iz(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 1:
		return
	var m := MeshInstance3D.new()
	var k := BoxMesh.new()
	k.size = Vector3(0.025, 0.025, minf(a.distance_to(b), 6.0))
	k.material = mermi_mat
	m.mesh = k
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.look_at_from_position(a.lerp(b, randf_range(0.25, 0.7)), b)
	var i := OmniLight3D.new()
	i.light_color = Color(1.0, 0.7, 0.3)
	i.omni_range = 6
	add_child(i)
	i.position = a
	get_tree().create_timer(0.05).timeout.connect(func():
		m.queue_free()
		i.queue_free())

func _hedefle(dt: float) -> void:
	var en := 0.22
	var hy := yaw
	var he := egim
	var menzil: float = SILAH[ben.tur][4]
	for d in dusmanlar:
		if d.can <= 0:
			continue
		var p: Vector3 = d.n.position + Vector3(0, 1.3, 0)
		var f := p - kam.position
		if f.length() > menzil or not _gorur(poz, d.n.position):
			continue
		var a := f.normalized().angle_to(_bakis())
		if a < en:
			en = a
			hy = atan2(f.x, f.z)
			he = atan2(f.y, Vector2(f.x, f.z).length())
	yaw = lerp_angle(yaw, hy, minf(1.0, dt * 7))
	egim = lerpf(egim, he, minf(1.0, dt * 7))

func _silah(dt: float) -> void:
	var s: Array = SILAH[ben.tur]
	bekle -= dt
	ben.savur = move_toward(ben.savur, 0.0, dt * 2.6)
	if ben.tur == "haydar":
		if (ates_basili or Input.is_key_pressed(KEY_SPACE)) and bekle <= 0:
			_savur()
		return
	if doldur > 0:
		doldur -= dt
		if doldur <= 0:
			var n := mini(s[3] - mermi, yedek)
			mermi += n
			yedek -= n
		return
	if oto and (ates_basili or durbun) and surukle <= 0.0:
		_hedefle(dt)
	var basili := ates_basili or Input.is_key_pressed(KEY_SPACE)
	if not basili or bekle > 0:
		return
	if mermi <= 0:
		yeniden_doldur()
		return
	mermi -= 1
	bekle = s[2]
	ses_t = 3.0
	ses_yeri = poz
	var o := kam.position
	var f := _bakis()
	var son: Vector3 = o + f * s[4]
	# mermi kameranın değil karakterin önünden itibaren duvara takılır
	var t := maxf(0.3, o.distance_to(poz + Vector3(0, 1.4, 0)) - 0.3)
	while t < s[4]:
		var p := o + f * t
		if kat_b >= 0 and kat.duvar_keser(kat_b, o, p):
			son = p
			break
		if p.y < 0 or kat.engel(p, kat_b):
			son = p
			break
		t += 0.5
	var vurulan = null
	var en := o.distance_to(son)
	var kafa := false
	for d in dusmanlar:
		if d.can <= 0:
			continue
		var tepe := 1.15 if d.egik else 1.72
		var y := Geometry3D.get_closest_points_between_segments(o, son, d.n.position + Vector3(0, 0.15, 0), d.n.position + Vector3(0, tepe, 0))
		if y[0].distance_to(y[1]) < 0.38 and o.distance_to(y[0]) < en:
			en = o.distance_to(y[0])
			vurulan = d
			kafa = y[1].y - d.n.position.y > tepe - 0.22
	if vurulan:
		son = o + f * en
		vurulan.can -= s[1] * (2.2 * (1.0 - KORUMA[vurulan.kask]) if kafa else 1.0 - KORUMA[vurulan.yelek])
		vurus = 0.2
		vurulan.n.sars = 1.0
		vurulan.ates = maxf(vurulan.ates, 0.5)
		vurulan.merak = poz
		if vurulan.can > 0:
			_tehdit(vurulan, "ben")
		if vurulan.can <= 0:
			_olum(vurulan, Vector3(f.x, 0, f.z).normalized(), son.y - vurulan.n.position.y)
			bilgi("Kafadan!" if kafa else "Rakip etkisiz")
	# yanından vızıldayan ya da yakında patlayan silah da kaçırtır
	for d in dusmanlar:
		if d.can <= 0 or d == vurulan:
			continue
		var g: Vector3 = d.n.position + Vector3(0, 1.0, 0)
		var siyirdi: bool = Geometry3D.get_closest_point_to_segment(g, o, son).distance_to(g) < 2.5
		if siyirdi or (d.mod == "" and g.distance_to(poz) < 30.0 and randf() < 0.12 and _gorur(d.n.position, poz)):
			_tehdit(d, "ben")
	var namlu := ben.silah.global_transform * Vector3(0, 0, 0.75)
	_iz(namlu, son)
	_atis_sesi(SES[ben.tur])

# cesedin duvarlardan geçmemesi için yakındaki dolu karelere geçici kutular
func _engel_kur(yer: Vector3) -> void:
	for i in range(-2, 3):
		for j in range(-2, 3):
			var x := floorf(yer.x + yarim.x) - yarim.x + i + 0.5
			var z := floorf(yer.z + yarim.y) - yarim.y + j + 0.5
			var k := _k(x, z)
			if k < 0 or not solid[k] or su[k]:
				continue
			var b := StaticBody3D.new()
			var s := CollisionShape3D.new()
			var kutu := BoxShape3D.new()
			kutu.size = Vector3(1, 3, 1)
			s.shape = kutu
			b.add_child(s)
			add_child(b)
			b.position = Vector3(x, 1.5, z)

func _savur() -> void:
	bekle = SILAH.haydar[2]
	ben.savur = 1.0
	var f := Vector3(sin(yaw), 0, cos(yaw))
	for d in dusmanlar:
		var u: Vector3 = d.n.position - poz
		if d.can > 0 and u.length() < SILAH.haydar[4] and f.dot(u.normalized()) > 0.35:
			d.can -= SILAH.haydar[1]
			vurus = 0.2
			d.n.sars = 1.0
			_ses("shotgun", d.n.position + Vector3(0, 1, 0), -14.0)
			_tehdit(d, "ben")
			if d.can <= 0:
				_olum(d, f, 1.6)
				bilgi("Haydar konuştu")
			break

func yeniden_doldur() -> void:
	if ben and ben.tur != "haydar" and doldur <= 0 and yedek > 0 and mermi < SILAH[ben.tur][3]:
		doldur = SILAH[ben.tur][5] * (0.75 if Profil.yukle().eldiven != "yok" else 1.0)
		_ses("sarjor", poz + Vector3(0, 1.2, 0), -4.0)

func _olum(d: Dictionary, yon: Vector3, vurulan_y: float, benim := true) -> void:
	d.can = minf(d.can, 0.0)
	var a: Asker = d.n
	_engel_kur(a.position)
	a.iskelet.process_mode = Node.PROCESS_MODE_INHERIT
	a.sars = 0.0
	a.oldur(yon, vurulan_y)
	# ceset ve düşen silahı birkaç saniye sonra kaldırılır
	var silahi: Node = a.silah.get_parent()
	get_tree().create_timer(4.0).timeout.connect(func():
		if is_instance_valid(a):
			a.queue_free()
		if silahi != a and is_instance_valid(silahi):
			silahi.queue_free())
	# çantası yere düşer
	var icerik := [d.t2, "mermi", ["can", "bomba"].pick_random()]
	for k in ["kask", "yelek", "canta"]:
		if d[k] > 0:
			icerik.append("%s%d" % [k, d[k]])
	if d.kiyafet != "":
		icerik.append("g_" + d.kiyafet)
	var zy := kat.yukseklik(a.position.x, a.position.z)
	esya.birak("ganimet", Vector3(a.position.x, zy if a.position.y > zy - 0.5 else 0.0, a.position.z), icerik)
	if benim:
		_odul(50, 100)
	if dusmanlar.all(func(x): return x.can <= 0):
		durum = "bitti"
		_kaydet()
		_odul(500, 600)
		bilgi("GÖREV TAMAMLANDI")

func _odul(para: int, xp: int) -> void:
	var k: float = [0.8, 1.0, 1.4][Profil.yukle().zorluk]
	kazanc[0] += int(para * k)
	kazanc[1] += int(xp * k)
	Profil.kazan(int(para * k), int(xp * k))

func _en_yakin_rakip(d: Dictionary) -> Dictionary:
	var en := 1e9 if kalan() <= 8 else 80.0 * 80.0
	var sec := {}
	for o in dusmanlar:
		if o != d and o.can > 0:
			var u: float = d.n.position.distance_squared_to(o.n.position)
			if u < en:
				en = u
				sec = o
	return sec

## herkes herkese karşı: rakipler birbirini de arar ve vurur
func _karar(d: Dictionary, avci: int) -> void:
	var a: Asker = d.n
	var gorus := 30.0 + 22.0 * zorluk
	var adaylar := []
	for o in dusmanlar:
		if o != d and o.can > 0 and a.position.distance_squared_to(o.n.position) < gorus * gorus:
			adaylar.append([a.position.distance_to(o.n.position), o])
	var u := a.position.distance_to(poz)
	# aynı anda seni kovalayanların sayısı sınırlı
	var sinir := 1 + int(round(zorluk * 1.6))
	if u < gorus and (avci < sinir or (d.hedef is String)):
		adaylar.append([u, "ben"])
	adaylar.sort_custom(func(x, y): return x[0] < y[0])
	var eski = d.hedef
	d.hedef = null
	for i in mini(4, adaylar.size()):
		var h = adaylar[i][1]
		var yer: Vector3 = poz if h is String else h.n.position
		if _gorur(a.position, yer):
			d.hedef = h
			break
	if d.hedef != null and typeof(d.hedef) != typeof(eski):
		d.ates = maxf(d.ates, 1.3 / zorluk)  # fark edince hemen ateş etmez
	# silah sesine bakmaya gelir
	if d.hedef == null and ses_t > 0.0 and u < 45.0 + 20.0 * zorluk and avci < sinir and randf() < 0.4 * zorluk:
		d.merak = ses_yeri

func _yol_ciz(a: Asker, hedef: Vector3) -> PackedVector2Array:
	yol_butce -= 1
	# uzak hedefe parça parça gidilir: tek karede uzun arama yapılmaz
	var h := a.position.move_toward(hedef, 60.0)
	# ulaşılamayan hedef bütün haritayı arattırır: aynı parçadaki en yakın noktaya çekilir
	var no := parca(a.position.x, a.position.z)
	if no > 0 and parca(h.x, h.z) != no:
		h = _acik_nokta(h, no)
		if h == Vector3.INF:
			return PackedVector2Array()
	var y := yol_ag.get_point_path(_h(a.position.x, a.position.z), _h(h.x, h.z))
	if y.size() > 0:
		y.remove_at(0)
	return y

func _tehdit_yeri(d: Dictionary) -> Vector3:
	if d.tehdit is Dictionary:
		return d.tehdit.n.position
	return poz

## ateş altında kalan rakip: yaralıysa uzağa kaçar, değilse yakındaki siper arkasına koşar
func _tehdit(d: Dictionary, kim: Variant) -> void:
	if d.can <= 0:
		return
	d.tehdit = kim
	d.toplam = 0.0
	var agir: bool = d.can < d.tam_can * 0.45
	if d.mod != "" and d.evre == "kos" and not (agir and d.mod != "kac"):
		return  # zaten siperine koşuyor
	var a: Asker = d.n
	var t := _tehdit_yeri(d)
	var s: Variant = _siper_bul(a.position, t, 14.0 if agir else 2.5, 40.0 if agir else 18.0)
	d.egik = false
	d.sure = 0.0
	if s == null:
		# açıkta: tehdide yan yan, zikzak çizerek kaçar
		var u := (a.position - t).normalized()
		var yan := Vector3(-u.z, 0, u.x) * (1.0 if randf() < 0.5 else -1.0)
		var h := a.position + (yan + u * (1.0 if agir else 0.3)).normalized() * randf_range(5.0, 10.0)
		if dolu(h.x, h.z, 0.5):
			h = _bos_yer(a.position, 4, 10)
		d.mod = "acik"
		d.siper = h
	else:
		d.mod = "kac" if agir else "siper"
		d.siper = s
	d.evre = "kos"
	d.yol = _yol_ciz(a, d.siper)

## tehdidin göremediği, yürünebilir en yakın nokta (yoksa null)
func _siper_bul(yer: Vector3, tehdit: Vector3, r0: float, r1: float) -> Variant:
	var en: Variant = null
	var en_puan := 1e9
	for i in 48:
		var a := i * 2.39996 + randf() * 0.3
		var r := lerpf(r0, r1, (i + 0.5) / 48.0)
		var p := Vector3(yer.x + cos(a) * r, 0, yer.z + sin(a) * r)
		if dolu(p.x, p.z, 0.45) or icerde(p.x, p.z) or _gorur(tehdit, p):
			continue
		var dolu_siper := false
		for o in dusmanlar:
			if o.can > 0 and o.mod != "" and o.siper.distance_to(p) < 1.6:
				dolu_siper = true
				break
		if dolu_siper:
			continue
		var puan := yer.distance_to(p) + maxf(0.0, yer.distance_to(tehdit) - p.distance_to(tehdit)) * 1.5
		if puan < en_puan:
			var y := yol_ag.get_point_path(_h(yer.x, yer.z), _h(p.x, p.z))
			if y.size() > 0 and y.size() * 2.0 < r * 2.0 + 8.0:
				en_puan = puan
				en = p
	return en

## siperin yanından tehdidi gören en yakın nokta
func _ates_yeri(yer: Vector3, tehdit: Vector3) -> Variant:
	for r in [1.2, 2.2, 3.5, 5.0, 7.0]:
		var sira := range(10)
		sira.shuffle()
		for i in sira:
			var p: Vector3 = yer + Vector3(cos(i * TAU / 10), 0, sin(i * TAU / 10)) * r
			if not dolu(p.x, p.z, 0.4) and not icerde(p.x, p.z) and _gorur(p, tehdit):
				return p
	return null

## yol boyunca ilerler; vardıysa true
func _ilerle(d: Dictionary, hedef: Vector3, hiz: float, dt: float) -> bool:
	var a: Asker = d.n
	var h := hedef
	if d.yol.size() > 1:
		h = Vector3(d.yol[0].x * 2 - yarim.x + 1, 0, d.yol[0].y * 2 - yarim.y + 1)
		if Vector2(h.x - a.position.x, h.z - a.position.z).length() < 0.6:
			d.yol.remove_at(0)
			return false
	var y := Vector3(h.x - a.position.x, 0, h.z - a.position.z)
	if y.length() < 0.35:
		return true
	var adim := y.normalized() * minf(hiz * dt, y.length())
	if dolu(a.position.x + adim.x, a.position.z + adim.z, 0.2) and d.yol.size() <= 1:
		return true
	_rakip_adim(a, adim)
	a.rotation.y = lerp_angle(a.rotation.y, atan2(y.x, y.z), minf(1.0, dt * 10))
	a.nisan = 0.0
	return false

## siper al → bekle (yaralıysa sargı) → köşeden çık → birkaç el ateş et → geri saklan
func _savun(d: Dictionary, dt: float) -> void:
	var a: Asker = d.n
	d.toplam += dt
	if (d.tehdit is Dictionary and d.tehdit.can <= 0) or d.toplam > 16.0:
		d.mod = ""
		d.egik = false
		d.yol = PackedVector2Array()
		return
	var t := _tehdit_yeri(d)
	var bak := atan2(t.x - a.position.x, t.z - a.position.z)
	var hiz := 3.6 + 0.6 * zorluk
	var anim := "idle"
	match d.evre:
		"kos":
			anim = "run"
			if _ilerle(d, d.siper, hiz, dt):
				d.evre = "bekle"
				d.sure = randf_range(3.5, 6.0) if d.mod == "kac" else (0.2 if d.mod == "acik" else randf_range(0.8, 2.2))
				if d.mod == "acik" and randf() < 0.5:
					_tehdit(d, d.tehdit)
					d.sure = 0.0
		"bekle":
			d.egik = d.mod != "acik"
			anim = "crouch" if d.egik else "idle"
			a.rotation.y = lerp_angle(a.rotation.y, bak, minf(1.0, dt * 6))
			if d.mod == "kac":
				d.can = minf(d.tam_can * 0.7, d.can + 8.0 * dt)
			d.sure -= dt
			if d.sure <= 0:
				var p: Variant = a.position if _gorur(a.position, t) else _ates_yeri(a.position, t)
				d.egik = false
				if p == null or a.position.distance_to(t) > 80.0:
					d.mod = ""
				else:
					d.evre = "cik"
					d.sure = 0.0
					d.cikis = p
					d.yol = _yol_ciz(a, p)
		"cik":
			anim = "run"
			d.sure += dt
			if _ilerle(d, d.cikis, hiz * 0.8, dt) or d.sure > 4.0:
				d.evre = "ates"
				d.mermi = randi_range(2, 4)
				d.sure = 0.45 / zorluk
		"ates":
			a.rotation.y = lerp_angle(a.rotation.y, bak, minf(1.0, dt * 9))
			var f := t - a.position
			a.nisan = clampf(atan2(f.y, Vector2(f.x, f.z).length()), -0.7, 0.7)
			d.sure -= dt
			if d.sure <= 0:
				d.sure = randf_range(0.25, 0.55) / sqrt(zorluk)
				d.mermi -= 1
				if d.mermi < 0 or not _gorur(a.position, t):
					d.evre = "kos"
					d.yol = _yol_ciz(a, d.siper)
				else:
					d.hedef = "ben" if not d.tehdit is Dictionary else d.tehdit
					_rakip_atesi(d, t, f.length())
	a.oyna(anim, hiz if anim == "run" else 1.0)

var yol_butce := 0

func _dusman(dt: float) -> void:
	ses_t -= dt
	yol_butce = 2
	var avci := 0
	for d in dusmanlar:
		if d.can > 0 and d.hedef is String:
			avci += 1
	var gorunen := 240.0 if durbun else 160.0
	for d in dusmanlar:
		if d.can <= 0:
			continue
		var a: Asker = d.n
		a.sars = move_toward(a.sars, 0.0, dt * 4.0)
		var u := a.position.distance_to(poz)
		var yakin := u < (200.0 if durbun else 90.0)
		a.visible = u < gorunen
		a.iskelet.process_mode = Node.PROCESS_MODE_INHERIT if yakin else Node.PROCESS_MODE_DISABLED
		a.oynatici.active = yakin
		if d.hedef is Dictionary and d.hedef.can <= 0:
			d.hedef = null
		if d.mod != "":
			_savun(d, dt)
			if u < 30.0 and d.mod != "" and d.evre in ["kos", "cik"]:
				d.adim = d.get("adim", 0.0) - dt
				if d.adim <= 0:
					d.adim = 0.36
					_ses("adim%d" % (randi() % 5), a.position, -12.0)
			continue
		d.t -= dt
		# bir karede en çok iki yol araması: sıradakiler sonraki kareye kalır
		if d.t <= 0 and yol_butce > 0:
			d.t = randf_range(0.8, 1.6)
			if d.hedef is String:
				avci -= 1
			_karar(d, avci)
			if d.hedef is String:
				avci += 1
			# nereye yürüyecek
			var gidis = null
			if d.hedef != null:
				var yer: Vector3 = poz if d.hedef is String else d.hedef.n.position
				if a.position.distance_to(yer) > 24.0:
					gidis = yer
			elif d.merak != null:
				gidis = d.merak
				if a.position.distance_to(d.merak) < 8.0:
					d.merak = null
			else:
				var av := _en_yakin_rakip(d) if randf() < (0.35 if kalan() > 8 else 0.9) else {}
				if not av.is_empty():
					d.gez = av.n.position
				elif a.position.distance_to(d.gez) < 3.0 or d.yol.is_empty():
					var m: Vector3 = esya.merkez
					var disari: bool = Vector2(a.position.x - m.x, a.position.z - m.z).length() > esya.yari_cap * 0.85
					d.gez = _bos_yer(a.position.move_toward(m, 25.0) if disari else a.position, 4, 22)
				gidis = d.gez
				# aramaya çıkar: az kişi kaldıkça ve zorlaştıkça seni daha çok arar
				if randf() < (0.012 if kalan() > 8 else 0.08) * zorluk:
					d.merak = _bos_yer(poz, 6, 30)
			d.yol = _yol_ciz(a, gidis) if gidis != null else PackedVector2Array()
		var yurur := false
		if d.hedef != null:
			var yer: Vector3 = poz if d.hedef is String else d.hedef.n.position
			var f := yer - a.position
			a.rotation.y = lerp_angle(a.rotation.y, atan2(f.x, f.z), minf(1.0, dt * 6))
			a.nisan = clampf(atan2(f.y, Vector2(f.x, f.z).length()), -0.7, 0.7)
			d.ates -= dt
			if d.ates <= 0:
				d.ates = randf_range(0.7, 1.7) / sqrt(zorluk)
				if _gorur(a.position, yer):
					_rakip_atesi(d, yer, f.length())
					# açıkta dikilip kalmaz: birkaç atıştan sonra siper arar
					if f.length() < 45.0 and randf() < 0.3:
						_tehdit(d, "ben" if d.hedef is String else d.hedef)
				else:
					d.hedef = null
		if d.yol.size() > 0 and (d.hedef == null or d.yol.size() > 0 and a.position.distance_to(poz if d.hedef is String else d.hedef.n.position) > 24.0):
			var h := Vector2(d.yol[0].x * 2 - yarim.x + 1, d.yol[0].y * 2 - yarim.y + 1)
			var y := Vector3(h.x, 0, h.y) - a.position
			if y.length() < 0.5:
				d.yol.remove_at(0)
			else:
				_rakip_adim(a, y.normalized() * (1.3 + 0.4 * zorluk) * dt)
				if d.hedef == null:
					a.rotation.y = lerp_angle(a.rotation.y, atan2(y.x, y.z), minf(1.0, dt * 8))
					a.nisan = 0.0
				yurur = true
		a.oyna("walk" if yurur else "idle", 1.5)
		if yurur and u < 22.0:
			d.adim = d.get("adim", 0.0) - dt
			if d.adim <= 0:
				d.adim = 0.36 if d.mod != "" else 0.55
				_ses("adim%d" % (randi() % 5), a.position, -13.0)

## rakip araçların içinden geçmez, yanından dolanır
func _rakip_adim(a: Asker, adim: Vector3) -> void:
	var simdi := surus.engel(a.position, 0.25)
	for aci in [0.0, 0.9, -0.9, 1.6, -1.6]:
		var q: Vector3 = a.position + adim.rotated(Vector3.UP, aci)
		if surus.engel(q, 0.25) <= simdi + 0.001 and (aci == 0.0 or not dolu(q.x, q.z, 0.2)):
			a.position = q
			return

func _rakip_atesi(d: Dictionary, yer: Vector3, u: float) -> void:
	var a: Asker = d.n
	var bana: bool = d.hedef is String
	if a.position.distance_to(poz) < 120.0:
		_ses(SES[d.t2], a.position + Vector3(0, 1.4, 0), -3.0)
	var sans := clampf((0.6 - u * 0.009) * zorluk - (0.15 if egik else 0.0), 0.05, 0.75) if bana else 0.28
	var tutar := randf() < sans
	var agiz := a.position + Vector3(0, 1.3, 0)
	var sapma := Vector3.ZERO if tutar else Vector3(randf_range(-1.5, 1.5), randf_range(-0.3, 0.6), randf_range(-1.5, 1.5))
	if a.position.distance_to(poz) < 90.0:
		_iz(agiz + (yer - a.position).normalized() * 0.6, yer + Vector3(0, 1.2, 0) + sapma)
	if not tutar:
		return
	if bana:
		yarala(8.0 * zorluk * (1.7 if d.t2 in ["pompa", "lmg"] and u < 15 else 1.0), randf() < 0.07 * zorluk)
	elif esya.sure > 20.0:
		var o: Dictionary = d.hedef
		o.can -= 15.0
		o.n.sars = 0.6
		if o.can > 0:
			_tehdit(o, d)
		if o.can <= 0:
			d.hedef = null
			_olum(o, (o.n.position - a.position).normalized(), 1.0, false)
			if durum == "yer":
				bilgi("Rakipler birbirini vuruyor · kalan %d" % kalan())

func yarala(d: float, kafa := false) -> void:
	if kafa:
		d *= 2.0 * (1.0 - KORUMA[kask])
	elif zirh > 0.0:
		var em: float = minf(zirh, d * KORUMA[yelek])
		zirh -= em
		d -= em
	can -= d
	hasar = 0.35

func silah_al(t: String) -> void:
	ben.silah_degistir(t, silah_mesh[t])
	asil_silah = t
	sopada = false
	mermi = SILAH[t][3]
	yedek = clampi(maxi(yedek, SILAH[t][3] * (5 if t == "pistol" else 3)), 0, yedek_siniri())
	doldur = 0.0
	bilgi(SILAH[t][0] + " alındı")

func iyiles() -> void:
	if med > 0 and can < 100:
		med -= 1
		can = minf(100.0, can + (70.0 if KAHRAMAN[kahraman][0] == "ZEYNEP" else 40.0))

func tamamlanan() -> Array:
	var c := ConfigFile.new()
	c.load("user://kayit.cfg")
	return c.get_value("oyun", "tamam", [])

func _kaydet() -> void:
	var t := tamamlanan()
	if ilce in t:
		return
	t.append(ilce)
	var c := ConfigFile.new()
	c.set_value("oyun", "tamam", t)
	c.save("user://kayit.cfg")

func sonraki_ilce() -> void:
	var t := tamamlanan()
	var i := 0
	for n in ILCE.size():
		if ILCE[n][0] == ilce:
			i = n
	for n in range(1, ILCE.size()):
		var kod: String = ILCE[(i + n) % ILCE.size()][0]
		if not kod in t:
			ilce = kod
			break
	get_tree().reload_current_scene()

func kalan() -> int:
	return dusmanlar.filter(func(x): return x.can > 0).size()

# ---------- otomatik sınama (yalnız geliştirme) ----------
func _kare(ad: String, n := 30) -> void:
	# çizim yalnız kayıttan önce açık (--fixed-fps ile çalışır)
	RenderingServer.render_loop_enabled = false
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("kare ", ad)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [sinama, ad])

func _sinama() -> void:
	await _kare("menu", 5)
	basla()
	await _kare("heli", 40)
	sabit_kamera = true
	kam.fov = 50
	kam.position = poz + Vector3(9.5, 3.5, 6.0)
	kam.look_at(poz + Vector3(0, 2.0, -1.2))
	await _kare("heli_yakin", 3)
	sabit_kamera = false
	kam.fov = 62
	atla()
	_parasut_ac()
	poz = _bos_yer(Vector3.ZERO, 0, 60) + Vector3(0, 35, 0)
	egim = -0.45
	await _kare("parasut", 4)
	poz.y = 0
	esya.inis(poz)
	await _kare("yer", 30)
	durbun = true
	await _kare("durbun", 20)
	durbun = false
	# ölüm: rakip karşıda, yandan izle
	var y := yaw
	for a in 24:
		var p := poz + Vector3(sin(a * TAU / 24), 0, cos(a * TAU / 24)) * 6.0
		if not dolu(p.x, p.z, 2.0) and _gorur(poz, p):
			y = a * TAU / 24
			break
	for d in dusmanlar:
		d.ates = 999.0
	var f := Vector3(sin(y), 0, cos(y))
	var v: Dictionary = dusmanlar[0]
	v.n.position = poz + f * 6.0
	v.n.rotation.y = y + PI
	await _kare("olum0", 10)
	sabit_kamera = true
	kam.fov = 45
	kam.position = v.n.position + Vector3(f.z, 0, -f.x) * 3.6 + Vector3(0, 1.4, 0) - f * 0.6
	kam.look_at(v.n.position + Vector3(0, 0.7, 0) + f * 0.4)
	v.can = 0
	_olum(v, f, 1.2)
	await _kare("olum1", 14)
	await _kare("olum2", 26)
	await _kare("olum3", 150)
	await _kare("ceset_yok", 150)
	sabit_kamera = false
	var ar = surus.arabalar[0]
	for x in surus.arabalar:
		if not x.trafik and (ar.trafik or x.n.position.distance_to(poz) < ar.n.position.distance_to(poz)):
			ar = x
	poz = ar.n.position + Vector3(2.0, 0, 0)
	yaw = ar.n.rotation.y
	await _kare("araba_yani", 6)
	surus.bin_in()
	var bas_yer: Vector3 = surus.arac.n.position
	hareket = Vector2(0, -0.8)
	await _kare("surus", 90)
	print("park cakisma=", surus._carpar(surus.arac.n.position, Vector3(sin(surus.arac.n.rotation.y), 0, cos(surus.arac.n.rotation.y))), " hiz=", surus.hiz, " can=", can, " durum=", durum)
	print("surus yol=", surus.arac.n.position.distance_to(bas_yer))
	hareket = Vector2.ZERO
	surus.ic_gorunum = true
	await _kare("ic_arac", 6)
	surus.bin_in()
	print("indi=", surus.arac == null, " dolu=", dolu(poz.x, poz.z, 0.28))
	var en_oda := odalar[0]
	for o in odalar:
		if o.distance_to(poz) < en_oda.distance_to(poz):
			en_oda = o
	poz = en_oda
	egim = -0.15
	for a in 8:
		yaw = a * TAU / 8
		if not dolu(poz.x + sin(yaw) * 2.0, poz.z + cos(yaw) * 2.0, 0.2):
			break
	await _kare("bina_ici", 6)
	print("oda=", odalar.size(), " icerde=", icerde(poz.x, poz.z))
	# sahil: suya yakın bir yerden denize bak
	var en := 1e9
	var yer := poz
	var yon := 0.0
	for k in 20000:
		var x := randf_range(-yarim.x + 20, yarim.x - 20)
		var z := randf_range(-yarim.y + 20, yarim.y - 20)
		if dolu(x, z, 0.8):
			continue
		for a in 8:
			var q := Vector3(x + sin(a * TAU / 8) * 9.0, 0, z + cos(a * TAU / 8) * 9.0)
			var q2 := Vector3(x + sin(a * TAU / 8) * 24.0, 0, z + cos(a * TAU / 8) * 24.0)
			var i := _k(q.x, q.z)
			var i2 := _k(q2.x, q2.z)
			if i >= 0 and i2 >= 0 and su[i] and su[i2]:
				var u := Vector2(x, z).length()
				if u < en:
					en = u
					yer = Vector3(x, 0, z)
					yon = a * TAU / 8
	poz = yer
	yaw = yon
	egim = -0.12
	ben.position = poz
	ben.rotation.y = yaw
	var on := Vector3(sin(yon), 0, cos(yon))
	var sg := Vector3(-on.z, 0, on.x)
	kam.fov = 62
	kam.position = poz - on * 4.0 + Vector3(0, 3.2, 0) - sg * 1.0
	kam.look_at(poz + on * 8.0)
	await _kare("sahil", 8)
	var kenar_u := 0.0
	while kenar_u < 40.0 and not su[maxi(_k(poz.x + on.x * kenar_u, poz.z + on.z * kenar_u), 0)]:
		kenar_u += 0.5
	var kenar_y := poz + on * kenar_u
	kam.position = kenar_y + on * 8.0 + sg * 6.0 + Vector3(0, 1.0, 0)
	kam.look_at(kenar_y - sg * 2.0 + Vector3(0, -0.4, 0))
	await _kare("kiyi", 6)
	print("sinama bitti, rakip=", kalan(), " ilce=", ilce, " hava=", hava.tur)
	get_tree().quit()
