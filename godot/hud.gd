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
	if oyun.durum == "menu":
		for i in oyun.KAHRAMAN.size():
			d["k%d" % i] = Rect2(40 + (i % 4) * 190, s.y - 250 + (i / 4) * 80, 178, 68)
		d["basla"] = Rect2(s.x - 330, s.y - 130, 290, 90)
		for i in oyun.ILCE.size():
			d["i%d" % i] = Rect2(40 + (i % 7) * 171, 128 + (i / 7) * 52, 163, 46)
		var hv := ["rastgele", "acik", "bulutlu", "yagmur", "kar", "firtina"]
		for i in hv.size():
			d["h_" + hv[i]] = Rect2(40 + i * 171, 252, 163, 42)
	elif oyun.durum == "heli" or oyun.durum == "atla":
		d["atla"] = Rect2(s.x - 240, s.y - 240, 180, 180)
	elif oyun.durum == "yer":
		d["ates"] = Rect2(s.x - 210, s.y - 250, 150, 150)
		d["egil"] = Rect2(s.x - 360, s.y - 120, 100, 100)
		d["doldur"] = Rect2(s.x - 240, s.y - 95, 90, 90)
		d["durbun"] = Rect2(s.x - 340, s.y - 260, 100, 100)
		d["oto"] = Rect2(s.x - 140, s.y - 370, 100, 100)
	elif oyun.durum == "bitti":
		d["tekrar"] = Rect2(s.x / 2 - 150, s.y / 2 + 40, 300, 90)
	return d

func _bas(ad: String) -> void:
	if ad.begins_with("k"):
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
	elif ad == "tekrar":
		get_tree().reload_current_scene()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for ad in dugmeler():
				if dugmeler()[ad].has_point(e.position):
					basili[e.index] = ad
					_bas(ad)
					if ad == "ates" and bak_id < 0:
						bak_id = e.index
					return
			if e.position.x < size.x * 0.42 and sol_id < 0:
				sol_id = e.index
				sol_merkez = e.position
				sol_nokta = e.position
			elif bak_id < 0:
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
		if e.index == sol_id:
			sol_nokta = e.position
			oyun.hareket = ((e.position - sol_merkez) / 90.0).limit_length(1.0)
		elif e.index == bak_id:
			var k := 0.0016 if oyun.durbun else 0.0045
			oyun.yaw -= e.relative.x * k
			oyun.egim = clampf(oyun.egim - e.relative.y * k, -1.1, 0.7)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		for ad in dugmeler():
			if dugmeler()[ad].has_point(e.position):
				_bas(ad)
	elif e is InputEventMouseButton and not e.pressed:
		oyun.ates_basili = false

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
	var ad := {"basla":"GÖREVE BAŞLA","atla":"ATLA" if oyun.durum == "heli" else "PARAŞÜT","ates":"ATEŞ","egil":"EĞİL","doldur":"DOLDUR","durbun":"DÜRBÜN","oto":"OTO\nNİŞAN","tekrar":"TEKRAR OYNA"}
	if oyun.durum == "menu":
		draw_rect(Rect2(0, s.y - 290, s.x, 290), Color(0.02, 0.04, 0.07, 0.72))
		draw_rect(Rect2(0, 0, s.x, s.y - 290), Color(0.02, 0.04, 0.07, 0.35))
		_yaz(Vector2(40, 70), "SEMT NÖBETİ 3D", 52, Color(1, 0.82, 0.25))
		_yaz(Vector2(40, 108), "İstanbul sahil ilçeleri · hava: %s" % Hava.AD[oyun.hava.tur], 24)
		_yaz(Vector2(40, s.y - 262), "Askerini seç", 22)
	for k in dugmeler():
		var r: Rect2 = dugmeler()[k]
		if k.begins_with("k") and oyun.durum == "menu":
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
			draw_rect(r, Color(0.85, 0.55, 0.1, 0.92) if secili else Color(0.1, 0.13, 0.18, 0.82))
			_yaz(r.get_center() + Vector2(0, 8), yazi, 21, Color.WHITE, true)
		elif k == "basla" or k == "tekrar":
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
	if oyun.durum == "yer":
		var m := s / 2
		var c := Color(1, 0.25, 0.2) if oyun.vurus > 0 else Color.WHITE
		for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(m + v * 6, m + v * 16, c, 2)
		var cubuk := Rect2(s.x / 2 - 150, s.y - 36, 300, 14)
		draw_rect(cubuk, Color(0, 0, 0, 0.55))
		draw_rect(Rect2(cubuk.position, Vector2(300 * clampf(oyun.can / 100.0, 0, 1), 14)), Color(0.3, 0.85, 0.35) if oyun.can > 35 else Color(0.9, 0.3, 0.2))
		var bilgi := "Dolduruluyor..." if oyun.doldur > 0 else "%s  %d / %d" % [oyun.SILAH[oyun.ben.tur][0], oyun.mermi, oyun.yedek]
		_yaz(Vector2(s.x / 2, s.y - 50), bilgi, 22, Color.WHITE, true)
	if oyun.mesaj_t > 0 or oyun.durum == "bitti":
		_yaz(Vector2(s.x / 2, s.y / 2 - 40 if oyun.durum == "bitti" else 56), oyun.mesaj, 44 if oyun.durum == "bitti" else 26, Color(1, 0.85, 0.3), true)
	if oyun.hasar > 0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.8, 0, 0, oyun.hasar * 0.6))
