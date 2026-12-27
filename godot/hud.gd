extends Control
var oyun
var sol_id := -1
var sol_merkez := Vector2.ZERO
var sol_nokta := Vector2.ZERO
var bak_id := -1
var basili := {}  # parmak -> düğme

func dugmeler() -> Dictionary:
	var s := size
	var d := {}
	if oyun.durum == "menu" and oyun.ekran == "magaza":
		var ad := Profil.URUN.keys()
		for i in ad.size():
			d["u_" + ad[i]] = Rect2(40 + (i % 3) * (s.x - 60) / 3.0, 130 + (i / 3) * 122, (s.x - 60) / 3.0 - 20, 108)
		d["geri"] = Rect2(s.x - 220, 30, 180, 68)
	elif oyun.durum == "menu" and oyun.ekran == "karakter":
		for i in KARAKTER.size():
			var y := 80 + i * (s.y - 86) / KARAKTER.size()
			d["c-" + KARAKTER[i][0]] = Rect2(s.x - 470, y, 74, (s.y - 86) / KARAKTER.size() - 5)
			d["c+" + KARAKTER[i][0]] = Rect2(s.x - 114, y, 74, (s.y - 86) / KARAKTER.size() - 5)
		d["geri"] = Rect2(40, s.y - 110, 200, 76)
	elif oyun.durum == "menu":
		d["magaza"] = Rect2(s.x - 440, 30, 190, 68)
		d["karakter"] = Rect2(s.x - 230, 30, 190, 68)
		for i in oyun.KAHRAMAN.size():
			d["k%d" % i] = Rect2(40 + (i % 4) * 190, s.y - 250 + (i / 4) * 80, 178, 68)
		d["basla"] = Rect2(s.x - 330, s.y - 130, 290, 90)
		for i in 3:
			d["z%d" % i] = Rect2(210 + i * 171, 310, 163, 42)
		for i in oyun.ILCE.size():
			d["i%d" % i] = Rect2(40 + (i % 8) * 150, 120 + (i / 8) * 46, 144, 42)
		var hv := ["rastgele", "acik", "bulutlu", "yagmur", "kar", "firtina"]
		for i in hv.size():
			d["h_" + hv[i]] = Rect2(40 + i * 171, 262, 163, 40)
	elif oyun.durum == "heli" or oyun.durum == "atla":
		d["atla"] = Rect2(s.x - 240, s.y - 240, 180, 180)
	elif oyun.durum == "yer" and oyun.surus.arac:
		d["sol"] = Rect2(40, s.y - 190, 140, 140)
		d["sag"] = Rect2(210, s.y - 190, 140, 140)
		d["gaz"] = Rect2(s.x - 190, s.y - 260, 150, 150)
		d["fren"] = Rect2(s.x - 360, s.y - 170, 130, 130)
		d["bin"] = Rect2(s.x / 2 - 130, 84, 120, 62)
		d["gorunum"] = Rect2(s.x / 2 + 10, 84, 190, 62)
	elif oyun.durum == "yer":
		if oyun.surus.yakin_araba():
			d["bin"] = Rect2(s.x / 2 - 70, 84, 140, 64)
		d["ates"] = Rect2(s.x - 210, s.y - 250, 150, 150)
		d["egil"] = Rect2(s.x - 360, s.y - 120, 100, 100)
		d["doldur"] = Rect2(s.x - 240, s.y - 95, 90, 90)
		d["durbun"] = Rect2(s.x - 340, s.y - 260, 100, 100)
		d["oto"] = Rect2(s.x - 130, s.y - 355, 90, 90)
		d["can"] = Rect2(s.x / 2 - 260, s.y - 100, 86, 86)
		d["bomba"] = Rect2(s.x / 2 + 174, s.y - 100, 86, 86)
		if oyun.esya.yakin:
			d["al"] = Rect2(s.x / 2 - 170, s.y / 2 + 70, 340, 56)
		if oyun.sopa:
			d["sopa"] = Rect2(s.x - 130, s.y - 460, 90, 90)
		var g = oyun.esya.ganimet
		if g:
			for i in mini(g.icerik.size(), 8):
				d["g%d" % i] = Rect2(s.x - 660, 150 + i * 52, 260, 48)
			d["gh"] = Rect2(s.x - 660, 150 + mini(g.icerik.size(), 8) * 52 + 6, 260, 56)
	if oyun.durum != "menu" and oyun.durum != "bitti":
		d["menu"] = Rect2(16, 82, 100, 40)
	if oyun.durum == "bitti":
		d["tekrar"] = Rect2(s.x / 2 - 320, s.y / 2 + 40, 300, 90)
		d["sonraki"] = Rect2(s.x / 2 + 20, s.y / 2 + 40, 300, 90)
	return d

func _bas(ad: String) -> void:
	if ad.begins_with("u_"):
		var hata := Profil.al(ad.substr(2))
		uyari = "Alındı" if hata == "" else hata
	elif ad == "magaza" or ad == "karakter":
		oyun.ekran = ad
		uyari = ""
	elif ad == "geri":
		oyun.ekran = ""
	elif ad.begins_with("c-") or ad.begins_with("c+"):
		_degistir(ad.substr(2), 1 if ad[1] == "+" else -1)
	elif ad.begins_with("k"):
		oyun.kahraman = int(ad.substr(1))
	elif ad.begins_with("i"):
		var kod: String = oyun.ILCE[int(ad.substr(1))][0]
		if kod != oyun.ilce:
			oyun.ilce = kod
			oyun.secili_kahraman = oyun.kahraman
			get_tree().call_deferred("reload_current_scene")
	elif ad.begins_with("h_"):
		oyun.secili_hava = ad.substr(2)
		oyun.secili_kahraman = oyun.kahraman
		get_tree().call_deferred("reload_current_scene")
	elif ad == "basla":
		oyun.basla()
	elif ad == "atla":
		oyun.atla()
	elif ad == "ates":
		oyun.ates_basili = true
	elif ad == "egil":
		oyun.egik = not oyun.egik
	elif ad == "doldur":
		oyun.yeniden_doldur()
	elif ad == "durbun":
		oyun.durbun = not oyun.durbun
	elif ad == "oto":
		oyun.oto = not oyun.oto
		oyun.secili_oto = oyun.oto
	elif ad == "menu":
		oyun.secili_kahraman = oyun.kahraman
		get_tree().call_deferred("reload_current_scene")
	elif ad == "bin":
		oyun.surus.bin_in()
	elif ad == "gorunum":
		oyun.surus.ic_gorunum = not oyun.surus.ic_gorunum
	elif ad == "can":
		oyun.iyiles()
	elif ad == "bomba":
		oyun.esya.bomba_at()
	elif ad == "sopa":
		oyun.sopa_degistir()
	elif ad.begins_with("z"):
		Profil.yukle().zorluk = int(ad.substr(1))
		Profil.kaydet()
	elif ad == "gh":
		oyun.esya.ganimet_al(-1)
	elif ad.begins_with("g") and ad.length() == 2 and ad[1].is_valid_int():
		oyun.esya.ganimet_al(int(ad.substr(1)))
	elif ad == "al" and oyun.esya.yakin:
		oyun.esya.al(oyun.esya.yakin)
	elif ad == "sonraki":
		oyun.sonraki_ilce()
	elif ad == "tekrar":
		get_tree().reload_current_scene()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for ad in dugmeler():
				if dugmeler()[ad].grow(12).has_point(e.position):
					basili[e.index] = ad
					_bas(ad)
					if ad == "ates" and bak_id < 0:
						bak_id = e.index
					return
			if oyun.durum == "menu":
				return
			if e.position.x < size.x * 0.42 and sol_id < 0:
				sol_id = e.index
				sol_merkez = e.position
				sol_nokta = e.position
			elif bak_id < 0 or basili.get(bak_id, "") == "ates":
				bak_id = e.index
		else:
			if basili.get(e.index, "") == "ates":
				oyun.ates_basili = false
			basili.erase(e.index)
			if e.index == sol_id:
				sol_id = -1
				oyun.hareket = Vector2.ZERO
			if e.index == bak_id:
				bak_id = -1
	elif e is InputEventScreenDrag:
		# direksiyon parmağı kaldırılmadan sağdan sola kaydırılabilir
		if basili.get(e.index, "") in ["sol", "sag", "gaz", "fren"]:
			var d := dugmeler()
			for ad in ["sol", "sag", "gaz", "fren"]:
				if d.has(ad) and d[ad].grow(12).has_point(e.position):
					basili[e.index] = ad
			return
		if e.index == sol_id:
			sol_nokta = e.position
			oyun.hareket = ((e.position - sol_merkez) / 90.0).limit_length(1.0)
		elif e.index == bak_id:
			var k := 0.0022 if oyun.durbun else 0.0068
			if e.relative.length() > 2.0:
				oyun.surukle = 0.35
			oyun.yaw -= e.relative.x * k
			oyun.egim = clampf(oyun.egim - e.relative.y * k, -1.1, 0.7)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		for ad in dugmeler():
			if dugmeler()[ad].has_point(e.position):
				_bas(ad)
	elif e is InputEventMouseButton and not e.pressed:
		oyun.ates_basili = false

func tuslar() -> Dictionary:
	var t := {"sol": false, "sag": false, "gaz": false, "fren": false}
	for ad in basili.values():
		if t.has(ad):
			t[ad] = true
	return t

const KARAKTER := [["kahraman", "Asker"], ["kiyafet", "Kıyafet"], ["ayakkabi", "Ayakkabı"], ["eldiven", "Eldiven"], ["ten", "Ten rengi"], ["sac", "Saç rengi"], ["goz", "Göz rengi"], ["boy", "Boy"], ["yapi", "Vücut yapısı"], ["yuz", "Yüz genişliği"], ["el", "El boyutu"], ["ayak", "Ayak boyutu"]]
var uyari := ""
var biten: Array = []

func _secenekler(k: String) -> Array:
	var sahip := func(l: Array) -> Array: return l.filter(func(x): return x[2] == "" or Profil.var_mi(x[2]))
	match k:
		"kiyafet":
			return sahip.call([["askeri", "Asker üniforması", ""], ["sporcu", "Sporcu", "sporcu"], ["sivil", "Sivil", "sivil"], ["gece", "Gece", "gece"]])
		"ayakkabi":
			return sahip.call([["bot", "Asker botu", ""], ["spor", "Spor ayakkabı", "spor_ayakkabi"]])
		"eldiven":
			return sahip.call([["yok", "Yok", ""], ["var", "Taktik eldiven", "eldiven"]])
	return []

func _deger(k: String) -> String:
	var v := Profil.yukle()
	if k == "kahraman":
		return oyun.KAHRAMAN[oyun.kahraman][0]
	if k == "ten":
		return Profil.TEN[v.ten][0]
	if k == "sac":
		return Profil.SAC[v.sac][0]
	if k == "goz":
		return Profil.GOZ[v.goz][0]
	if Profil.OLCU.has(k):
		return Profil.OLCU[k][v[k]][0]
	for x in _secenekler(k):
		if x[0] == v[k]:
			return x[1]
	return "-"

func _degistir(k: String, yon: int) -> void:
	var v := Profil.yukle()
	if k == "kahraman":
		oyun.kahraman = posmod(oyun.kahraman + yon, oyun.KAHRAMAN.size())
		oyun.secili_kahraman = oyun.kahraman
	elif k in ["kiyafet", "ayakkabi", "eldiven"]:
		var l := _secenekler(k)
		var i := 0
		for j in l.size():
			if l[j][0] == v[k]:
				i = j
		v[k] = l[posmod(i + yon, l.size())][0]
		if l.size() < 2:
			uyari = "Yenileri mağazada ya da görevlerde"
	else:
		var n: int = Profil.TEN.size() if k == "ten" else (Profil.SAC.size() if k == "sac" else (Profil.GOZ.size() if k == "goz" else Profil.OLCU[k].size()))
		v[k] = posmod(v[k] + yon, n)
	Profil.kaydet()
	if oyun.onizleme:
		oyun.onizleme.queue_free()
		oyun.onizleme = null

func _menu_ekrani() -> void:
	var s := size
	var v := Profil.yukle()
	var d := dugmeler()
	if oyun.ekran == "magaza":
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.04, 0.07, 0.9))
		_yaz(Vector2(40, 70), "MAĞAZA", 44, Color(1, 0.82, 0.25))
		_yaz(Vector2(300, 70), "Para: %d ₺ · Seviye %d   %s" % [v.para, Profil.seviye(), uyari], 26)
		for ad in Profil.URUN:
			var u: Array = Profil.URUN[ad]
			var r: Rect2 = d["u_" + ad]
			var sahip := Profil.var_mi(ad)
			draw_rect(r, Color(0.1, 0.28, 0.16, 0.95) if sahip else Color(0.12, 0.15, 0.2, 0.95))
			_yaz(r.position + Vector2(14, 34), u[0], 23)
			_yaz(r.position + Vector2(14, 62), u[3], 17, Color(0.8, 0.8, 0.8))
			var alt := "Alındı ✓" if sahip else ("Seviye %d gerekli" % u[2] if Profil.seviye() < u[2] else "%d ₺" % u[1])
			_yaz(r.position + Vector2(14, 94), alt, 22, Color(1, 0.82, 0.25))
	else:
		draw_rect(Rect2(s.x - 490, 0, 490, s.y), Color(0.02, 0.04, 0.07, 0.82))
		_yaz(Vector2(s.x - 470, 56), "KARAKTER", 38, Color(1, 0.82, 0.25))
		for i in KARAKTER.size():
			var k: String = KARAKTER[i][0]
			var y := 80 + i * (s.y - 86) / KARAKTER.size()
			_yaz(Vector2(s.x - 240, y + 17), KARAKTER[i][1], 14, Color(0.7, 0.75, 0.8), true)
			_yaz(Vector2(s.x - 240, y + 40), _deger(k), 21, Color.WHITE, true)
			for yon in ["-", "+"]:
				var r: Rect2 = d["c" + yon + k]
				draw_rect(r, Color(0.85, 0.55, 0.1, 0.9))
				_yaz(r.get_center() + Vector2(0, 9), "◄" if yon == "-" else "►", 26, Color.WHITE, true)
		_yaz(Vector2(40, 50), uyari, 22)
	var g: Rect2 = d["geri"]
	draw_rect(g, Color(0.75, 0.1, 0.1, 0.92))
	_yaz(g.get_center() + Vector2(0, 10), "GERİ", 28, Color.WHITE, true)

func _ready() -> void:
	biten = oyun.tamamlanan()

func _durbun_cizimi() -> void:
	var m := size / 2
	var r := size.y * 0.46
	draw_arc(m, r + size.x / 2, 0, TAU, 96, Color.BLACK, size.x)
	draw_line(m - Vector2(r, 0), m + Vector2(r, 0), Color(0, 0, 0, 0.7), 1.5)
	draw_line(m - Vector2(0, r), m + Vector2(0, r), Color(0, 0, 0, 0.7), 1.5)

## sağ üstte, baktığın yön yukarıda olacak şekilde dönen harita
func _kucuk_harita() -> void:
	var R := 96.0
	var m := Vector2(size.x - R - 18, R + 16)
	var gorus := 90.0  # yarıçapa sığan metre
	var k := R / gorus
	var don: float = oyun.yaw - PI
	var poz := Vector2(oyun.poz.x, oyun.poz.z)
	var nokta := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 40:
		var v := Vector2.from_angle(i * TAU / 40) * R
		nokta.append(m + v)
		uv.append((poz + v.rotated(-don) / k + oyun.yarim) / (2.0 * oyun.yarim))
	draw_colored_polygon(nokta, Color.WHITE, uv, oyun.deniz.zemin)
	var yer := func(w: Vector3) -> Vector2:
		return m + ((Vector2(w.x, w.z) - poz) * k).rotated(don).limit_length(R - 5)
	for e in oyun.esya.liste:
		var u: float = poz.distance_to(Vector2(e.n.position.x, e.n.position.z))
		if u < gorus:
			draw_circle(yer.call(e.n.position), 3.5, Esya.RENK.silah if oyun.SILAH.has(e.tur) else Esya.RENK.get(e.tur, Esya.RENK.zirh))
	# daralan alanın sınırı
	var onceki := Vector2.ZERO
	for i in 73:
		var a := i * TAU / 72
		var w: Vector3 = oyun.esya.merkez + Vector3(cos(a), 0, sin(a)) * oyun.esya.yari_cap
		var q := m + ((Vector2(w.x, w.z) - poz) * k).rotated(don)
		if i > 0 and q.distance_to(m) < R and onceki.distance_to(m) < R:
			draw_line(onceki, q, Color(0.75, 0.55, 1.0), 2.5)
		onceki = q
	for d in oyun.dusmanlar:
		if d.can > 0 and (oyun.kalan() <= 5 or poz.distance_to(Vector2(d.n.position.x, d.n.position.z)) < 55):
			draw_circle(yer.call(d.n.position), 5, Color(1, 0.25, 0.2))
	if oyun.esya.kutu and not oyun.esya.kutu_alindi:
		draw_circle(yer.call(oyun.esya.kutu.position), 7, Color(1, 0.85, 0.1))
	draw_arc(m, R, 0, TAU, 48, Color(1, 1, 1, 0.7), 2.5)
	draw_colored_polygon(PackedVector2Array([m + Vector2(0, -10), m + Vector2(7, 8), m + Vector2(-7, 8)]), Color(0.3, 0.65, 1.0))

func _yaz(p: Vector2, s: String, boyut := 24, renk := Color.WHITE, orta := false) -> void:
	var f := get_theme_default_font()
	if orta:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut).x / 2
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut, 6, Color(0, 0, 0, 0.7))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut, renk)

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var s := size
	var ad := {"basla":"GÖREVE BAŞLA","atla":"ATLA" if oyun.durum == "heli" else "PARAŞÜT","ates":"ATEŞ","egil":"EĞİL","doldur":"DOLDUR","durbun":"DÜRBÜN","oto":"OTO\nNİŞAN","tekrar":"TEKRAR OYNA","sonraki":"SONRAKİ İLÇE","can":"","bomba":"","al":"","bin":"BİN","gorunum":"İÇ GÖRÜNÜM","sol":"◄","sag":"►","gaz":"GAZ","fren":"FREN","menu":"MENÜ"}
	if oyun.durum == "yer" and oyun.surus.arac:
		ad["bin"] = "İN"
	elif oyun.durum == "yer":
		ad["can"] = "CAN\n%d" % oyun.med
		ad["bomba"] = "BOMBA\n%d" % oyun.bomba
		if oyun.esya.yakin:
			ad["al"] = "AL: " + oyun.esya.ad_ver(oyun.esya.yakin.tur)
	if oyun.durum == "menu" and oyun.ekran != "":
		_menu_ekrani()
		return
	ad["magaza"] = "MAĞAZA"
	ad["karakter"] = "KARAKTER"
	ad["sopa"] = "SİLAH" if oyun.sopada else "HAYDAR"
	for i in 3:
		ad["z%d" % i] = ["Kolay", "Normal", "Zor"][i]
	ad["gh"] = "HEPSİNİ AL"
	var gn = oyun.esya.ganimet if oyun.durum == "yer" else null
	if gn:
		for i in mini(gn.icerik.size(), 8):
			ad["g%d" % i] = oyun.esya.ad_ver(gn.icerik[i])
	if oyun.durum == "yer" and oyun.durbun and oyun.ben.tur == "sniper":
		_durbun_cizimi()
	if oyun.durum == "menu":
		draw_rect(Rect2(0, s.y - 290, s.x, 290), Color(0.02, 0.04, 0.07, 0.72))
		draw_rect(Rect2(0, 0, s.x, s.y - 290), Color(0.02, 0.04, 0.07, 0.35))
		_yaz(Vector2(40, 70), "SEMT NÖBETİ 3D", 52, Color(1, 0.82, 0.25))
		_yaz(Vector2(40, 108), "İstanbul sahil ilçeleri · hava: %s" % Hava.AD[oyun.hava.tur], 24)
		_yaz(Vector2(40, s.y - 262), "Askerini seç", 22)
		_yaz(Vector2(40, 339), "Zorluk:", 24, Color(1, 0.82, 0.25))
		_yaz(Vector2(730, 339), "Seviyen arttıkça rakipler güçlenir", 18, Color(0.85, 0.85, 0.85))
		var p := Profil.yukle()
		_yaz(Vector2(s.x - 610, 72), "%d ₺ · Seviye %d" % [p.para, Profil.seviye()], 22, Color(1, 0.82, 0.25), true)
	for k in dugmeler():
		var r: Rect2 = dugmeler()[k]
		if k.length() == 2 and k[0] == "k" and oyun.durum == "menu":
			var i := int(k.substr(1))
			draw_rect(r, Color(0.85, 0.55, 0.1, 0.9) if i == oyun.kahraman else Color(0.12, 0.15, 0.2, 0.85))
			_yaz(r.position + Vector2(12, 30), oyun.KAHRAMAN[i][0], 24)
			_yaz(r.position + Vector2(12, 55), oyun.KAHRAMAN[i][3], 16, Color(0.85, 0.85, 0.85))
		elif k.begins_with("i") or k.begins_with("h_"):
			var secili: bool
			var yazi: String
			if k.begins_with("h_"):
				secili = oyun.secili_hava == k.substr(2)
				yazi = Hava.AD.get(k.substr(2), "Rastgele")
			else:
				secili = oyun.ILCE[int(k.substr(1))][0] == oyun.ilce
				yazi = oyun.ILCE[int(k.substr(1))][1]
				if oyun.ILCE[int(k.substr(1))][0] in biten:
					yazi += " ✓"
			draw_rect(r, Color(0.85, 0.55, 0.1, 0.92) if secili else Color(0.1, 0.13, 0.18, 0.82))
			_yaz(r.get_center() + Vector2(0, 7), yazi, 19, Color.WHITE, true)
		elif k.begins_with("z") and oyun.durum == "menu":
			draw_rect(r, Color(0.85, 0.55, 0.1, 0.92) if int(k.substr(1)) == Profil.yukle().zorluk else Color(0.1, 0.13, 0.18, 0.82))
			_yaz(r.get_center() + Vector2(0, 7), ad[k], 20, Color.WHITE, true)
		elif k == "al" or r.size.x != r.size.y:
			draw_rect(r, Color(0.85, 0.55, 0.1, 0.92))
			_yaz(r.get_center() + Vector2(0, 9), ad[k], 24, Color.WHITE, true)
		elif k == "basla" or k == "tekrar" or k == "sonraki":
			draw_rect(r, Color(0.75, 0.1, 0.1, 0.92))
			_yaz(r.get_center() + Vector2(0, 11), ad[k], 30, Color.WHITE, true)
		else:
			var renk := Color(0.8, 0.15, 0.1, 0.6) if k == "ates" else Color(0, 0, 0, 0.42)
			if (k == "oto" and oyun.oto) or (k == "egil" and oyun.egik) or (k == "durbun" and oyun.durbun):
				renk = Color(0.85, 0.55, 0.1, 0.7)
			draw_circle(r.get_center(), r.size.x / 2, renk)
			draw_arc(r.get_center(), r.size.x / 2, 0, TAU, 40, Color(1, 1, 1, 0.35), 2)
			var satir: PackedStringArray = ad[k].split("\n")
			for j in satir.size():
				_yaz(r.get_center() + Vector2(0, 7 + (j - (satir.size() - 1) / 2.0) * 22), satir[j], 20, Color.WHITE, true)
	if oyun.durum == "menu":
		return
	if sol_id >= 0:
		draw_circle(sol_merkez, 90, Color(1, 1, 1, 0.12))
		draw_circle(sol_merkez + (sol_nokta - sol_merkez).limit_length(90), 40, Color(1, 1, 1, 0.4))
	var ilce_adi := ""
	for i in oyun.ILCE:
		if i[0] == oyun.ilce:
			ilce_adi = i[1]
	_yaz(Vector2(24, 40), "%s · %s" % [ilce_adi, Hava.AD[oyun.hava.tur]], 28, Color(1, 0.82, 0.25))
	_yaz(Vector2(24, 72), "Kalan rakip: %d" % oyun.kalan(), 22)
	if oyun.durum == "heli" or oyun.durum == "atla" or oyun.durum == "parasut":
		_yaz(Vector2(s.x / 2, 90), "İrtifa %d m" % int(oyun.poz.y), 26, Color.WHITE, true)
	if oyun.durum == "yer" and oyun.surus.arac:
		_yaz(Vector2(s.x / 2, s.y - 44), "%d km/s" % int(absf(oyun.surus.hiz) * 3.6), 34, Color.WHITE)
		var cb := Rect2(s.x / 2 - 150, s.y - 28, 300, 10)
		draw_rect(cb, Color(0, 0, 0, 0.55))
		draw_rect(Rect2(cb.position, Vector2(3.0 * clampf(oyun.can, 0, 100), 10)), Color(0.3, 0.85, 0.35))
		_kucuk_harita()
	elif oyun.durum == "yer":
		var m := s / 2
		var c := Color(1, 0.25, 0.2) if oyun.vurus > 0 else Color.WHITE
		for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(m + v * 6, m + v * 16, c, 2)
		var cubuk := Rect2(s.x / 2 - 150, s.y - 36, 300, 14)
		draw_rect(Rect2(cubuk.position - Vector2(0, 12), Vector2(300, 8)), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(cubuk.position - Vector2(0, 12), Vector2(3.0 * oyun.zirh, 8)), Color(0.3, 0.65, 1.0))
		_kucuk_harita()
		draw_rect(cubuk, Color(0, 0, 0, 0.55))
		draw_rect(Rect2(cubuk.position, Vector2(300 * clampf(oyun.can / 100.0, 0, 1), 14)), Color(0.3, 0.85, 0.35) if oyun.can > 35 else Color(0.9, 0.3, 0.2))
		var bilgi := "Dolduruluyor..." if oyun.doldur > 0 else "%s  %d / %d" % [oyun.SILAH[oyun.ben.tur][0], oyun.mermi, oyun.yedek]
		if oyun.ben.tur == "haydar":
			bilgi = "Haydar · yaklaş ve ATEŞ'e bas"
		_yaz(Vector2(s.x / 2, s.y - 84), "Kask %d · Yelek %d · Çanta %d" % [oyun.kask, oyun.yelek, oyun.canta], 18, Color(0.75, 0.85, 1.0), true)
		_yaz(Vector2(s.x / 2, s.y - 58), bilgi, 22, Color.WHITE, true)
	if oyun.mesaj_t > 0 or oyun.durum == "bitti":
		_yaz(Vector2(s.x / 2, s.y / 2 - 40 if oyun.durum == "bitti" else 56), oyun.mesaj, 44 if oyun.durum == "bitti" else 26, Color(1, 0.85, 0.3), true)
		if oyun.durum == "bitti":
			_yaz(Vector2(s.x / 2, s.y / 2 + 10), "Kazanç: %d ₺ · %d XP · Seviye %d" % [oyun.kazanc[0], oyun.kazanc[1], Profil.seviye()], 26, Color.WHITE, true)
	if oyun.durum == "yer" and oyun.alan_disi:
		_yaz(Vector2(s.x / 2, 128), "ALAN DIŞINDASIN! Canın azalıyor, mor çemberin içine gir", 28, Color(1, 0.35, 0.3), true)
	if oyun.hasar > 0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.8, 0, 0, oyun.hasar * 0.6))
