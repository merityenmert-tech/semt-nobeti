# Mağaza ve gardırop: resimli ürün kartları, dönen üç boyutlu deneme, satın alma ve giyme
class_name Dukkan
extends Control

var oyun
var vitrin: Vitrin
var bolum := "ust"
var sayfa := 0
var secili := ""
var uyari := ""
var basili_yer := Vector2.ZERO
var suruyor := false
var cevriliyor := false

const BOLUM := [["kombin", "Kombin"], ["ust", "Üst giyim"], ["alt", "Alt giyim"], ["ayak", "Ayakkabı"], ["aksesuar", "Aksesuar"], ["techizat", "Teçhizat"]]
const VUCUT := [["kahraman", "Asker"], ["ten", "Ten rengi"], ["sac", "Saç rengi"], ["goz", "Göz rengi"], ["boy", "Boy"], ["yapi", "Vücut yapısı"], ["yuz", "Yüz genişliği"], ["el", "El boyutu"], ["ayak", "Ayak boyutu"]]
var resimler := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func ac() -> void:
	visible = true
	bolum = "kombin"
	sayfa = 0
	uyari = ""
	var l := urunler()
	var k: String = Profil.yukle().kombin
	secili = k if k != "yok" else ("" if l.is_empty() else l[0])
	sayfa = maxi(0, l.find(secili)) / 6
	if not vitrin:
		vitrin = Vitrin.new()
		vitrin.oyun = oyun
		add_child(vitrin)
	_vitrin()

func kapat() -> void:
	visible = false
	oyun.ekran = ""
	if vitrin:
		vitrin.queue_free()
		vitrin = null

func magaza() -> bool:
	return oyun.ekran == "magaza"

func urunler() -> Array:
	return Profil.URUN.keys().filter(func(a): return Profil.URUN[a][3] == bolum and (magaza() or Profil.var_mi(a)))

## vitrinde seçili ürün karakterin üstünde denenir (satın almadan)
func _vitrin() -> void:
	var v: Dictionary = Profil.yukle().duplicate()
	var teci := [Profil.baslangic("kask"), Profil.baslangic("yelek"), Profil.baslangic("canta")]
	var odak := "tam"
	if secili != "" and bolum != "vucut":
		if Profil.yer(secili) != "":
			v[Profil.yer(secili)] = secili
		if bolum == "ust" or bolum == "alt":
			v.kombin = "yok"
		match bolum:
			"ust": odak = "ust" if Profil.URUN[secili][5].get("etek", 0.0) > -0.2 else "boy"
			"alt": odak = "alt"
			"ayak":
				odak = "ayak"
				if v.alt == "uniforma_alt":
					v.alt = "sort"  # ayakkabı paçanın altında kalmasın
			"aksesuar":
				if v.kombin == "yok" and v.ust == "uniforma_ust":
					v.kombin = "k_kot"
				odak = "kafa" if Profil.URUN[secili][5].yer in ["sapka", "gozluk"] else "ust"
				if Profil.URUN[secili][5].yer == "sapka":
					teci[0] = 0
			"techizat":
				if secili == "haydar":
					odak = "sopa"
				else:
					var sv := int(secili.right(1))
					var i := ["kask", "yelek", "canta"].find(secili.left(-1))
					teci = [0, 0, 0]
					teci[i] = sv
					odak = ["kafa", "ust", "sirt"][i]
	vitrin.aci = 0.35
	vitrin.goster(oyun.kahraman, v, teci, odak)

# ---------- yerleşim ----------
func dugmeler() -> Dictionary:
	var s := size
	var d := {}
	var sol := s.x * 0.6
	d["geri"] = Rect2(s.x - 150, 12, 132, 52)
	var bl: Array = BOLUM + ([] if magaza() else [["vucut", "Vücut"]])
	for i in bl.size():
		d["b_" + bl[i][0]] = Rect2(20 + i * (sol - 20) / bl.size(), 74, (sol - 20) / bl.size() - 10, 50)
	if bolum == "vucut":
		for i in VUCUT.size():
			var x := 20 + (i % 2) * (sol - 20) / 2.0
			var y := 142 + (i / 2) * (s.y - 148) / 5.0
			var w := (sol - 20) / 2.0 - 14
			var h := (s.y - 148) / 5.0 - 10
			d["v-" + VUCUT[i][0]] = Rect2(x, y, 64, h)
			d["v+" + VUCUT[i][0]] = Rect2(x + w - 64, y, 64, h)
	else:
		var l := urunler()
		var kw := (sol - 20) / 3.0
		var kh := (s.y - 140 - 66) / 2.0
		for i in range(sayfa * 6, mini(l.size(), sayfa * 6 + 6)):
			var j := i - sayfa * 6
			d["u_" + l[i]] = Rect2(20 + (j % 3) * kw, 140 + (j / 3) * kh, kw - 14, kh - 12)
		if l.size() > 6:
			d["geri_sayfa"] = Rect2(20, s.y - 62, 150, 50)
			d["ileri_sayfa"] = Rect2(sol - 164, s.y - 62, 150, 50)
	if secili != "" and bolum != "vucut":
		d["islem"] = Rect2(sol + 30, s.y - 72, s.x - sol - 50, 58)
	return d

func _vitrin_alani() -> Rect2:
	var s := size
	var y := 74.0
	var h := s.y - y - (142.0 if bolum != "vucut" else 14.0)
	var w := minf(s.x * 0.4 - 30, h * 0.8)
	return Rect2(s.x * 0.6 + 10 + (s.x * 0.4 - 30 - w) / 2.0, y, w, h)

## düğme yazısı ve yapılabilir mi
func _islem() -> Array:
	var u: Array = Profil.URUN[secili]
	if not Profil.var_mi(secili):
		if Profil.seviye() < u[2]:
			return ["SEVİYE %d GEREKLİ" % u[2], false]
		return ["SATIN AL  %d ₺" % u[1], Profil.yukle().para >= u[1]]
	if Profil.yer(secili) == "":
		return ["SENDE VAR ✓", false]
	if Profil.giyili(secili):
		var bos: bool = Profil.BOS[Profil.yer(secili)] == secili
		return ["GİYİLİ ✓" if bos else "ÇIKAR", not bos]
	return ["GİY", true]

func _bas(ad: String) -> void:
	uyari = ""
	if ad == "geri":
		kapat()
		return
	if ad.begins_with("b_"):
		bolum = ad.substr(2)
		sayfa = 0
		var l := urunler()
		secili = "" if l.is_empty() else l[0]
		for x in l:
			if Profil.giyili(x):
				secili = x
				sayfa = l.find(x) / 6
	elif ad.begins_with("u_"):
		secili = ad.substr(2)
		if not magaza() and not Profil.giyili(secili):
			Profil.giy(secili)  # gardıropta dokununca giyilir
	elif ad == "geri_sayfa" or ad == "ileri_sayfa":
		var n := (urunler().size() + 5) / 6
		sayfa = posmod(sayfa + (1 if ad == "ileri_sayfa" else -1), n)
		return
	elif ad == "islem":
		if not _islem()[1]:
			if not Profil.var_mi(secili):
				uyari = "Paran ya da seviyen yetmiyor: görev yaparak kazan"
			return
		if not Profil.var_mi(secili):
			var hata := Profil.al(secili)
			uyari = "Alındı ve giyildi" if hata == "" else hata
		elif Profil.giyili(secili):
			Profil.cikar(secili)
			secili = ""
		else:
			Profil.giy(secili)
	elif ad.begins_with("v"):
		_vucut(ad.substr(2), 1 if ad[1] == "+" else -1)
	_vitrin()

func _vucut(k: String, yon: int) -> void:
	var v := Profil.yukle()
	if k == "kahraman":
		oyun.kahraman = posmod(oyun.kahraman + yon, oyun.KAHRAMAN.size())
		oyun.secili_kahraman = oyun.kahraman
	else:
		var n: int = Profil.TEN.size() if k == "ten" else (Profil.SAC.size() if k == "sac" else (Profil.GOZ.size() if k == "goz" else Profil.OLCU[k].size()))
		v[k] = posmod(v[k] + yon, n)
	Profil.kaydet()

func _deger(k: String) -> String:
	var v := Profil.yukle()
	match k:
		"kahraman": return oyun.KAHRAMAN[oyun.kahraman][0]
		"ten": return Profil.TEN[v.ten][0]
		"sac": return Profil.SAC[v.sac][0]
		"goz": return Profil.GOZ[v.goz][0]
	return Profil.OLCU[k][v[k]][0]

# ---------- dokunma: vitrin sürüklenerek döner, düğmeler parmak kalkınca çalışır ----------
func _input(e: InputEvent) -> void:
	if not visible:
		return
	if (e is InputEventScreenTouch and e.index == 0) or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		if e.pressed:
			basili_yer = e.position
			suruyor = true
			cevriliyor = _vitrin_alani().has_point(e.position)
		elif suruyor:
			suruyor = false
			cevriliyor = false
			if e.position.distance_to(basili_yer) < 30:
				var d := dugmeler()
				for ad in d:
					if d[ad].grow(5).has_point(e.position):
						_bas(ad)
						break
	elif cevriliyor and vitrin and (e is InputEventScreenDrag or e is InputEventMouseMotion):
		vitrin.cevir(e.relative.x)

func _process(_dt: float) -> void:
	if visible:
		queue_redraw()

# ---------- çizim ----------
func _yaz(p: Vector2, s: String, boyut := 22, renk := Color.WHITE, orta := false, en := -1.0) -> void:
	var f := get_theme_default_font()
	if en > 0:
		while boyut > 12 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut).x > en:
			boyut -= 1
	if orta:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut).x / 2
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boyut, renk)

func _kutu(r: Rect2, renk: Color, kenar := Color(0, 0, 0, 0)) -> void:
	var k := StyleBoxFlat.new()
	k.bg_color = renk
	k.set_corner_radius_all(12)
	if kenar.a > 0:
		k.border_color = kenar
		k.set_border_width_all(3)
	draw_style_box(k, r)

func _resim(ad: String) -> Texture2D:
	if not resimler.has(ad):
		var yol := "res://resim/%s.png" % ad
		resimler[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return resimler[ad]

func _draw() -> void:
	var s := size
	var d := dugmeler()
	var altin := Color(1, 0.8, 0.28)
	var soluk := Color(0.66, 0.71, 0.8)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.055, 0.07, 0.1))
	_yaz(Vector2(22, 48), "MAĞAZA" if magaza() else "GARDIROP", 34, altin)
	_yaz(Vector2(250, 46), "%d ₺   ·   Seviye %d" % [Profil.yukle().para, Profil.seviye()], 24)
	_kutu(d.geri, Color(0.7, 0.14, 0.14))
	_yaz(d.geri.get_center() + Vector2(0, 9), "GERİ", 24, Color.WHITE, true)
	for ad in d:
		var r: Rect2 = d[ad]
		if ad.begins_with("b_"):
			var sec: bool = ad.substr(2) == bolum
			_kutu(r, altin if sec else Color(0.12, 0.15, 0.21))
			var yazi := "Vücut"
			for b in BOLUM:
				if b[0] == ad.substr(2):
					yazi = b[1]
			_yaz(r.get_center() + Vector2(0, 7), yazi, 20, Color(0.08, 0.07, 0.04) if sec else Color.WHITE, true, r.size.x - 8)
		elif ad.begins_with("u_"):
			var a: String = ad.substr(2)
			var u: Array = Profil.URUN[a]
			_kutu(r, Color(0.11, 0.14, 0.2), altin if a == secili else Color(0, 0, 0, 0))
			var h := r.size.y - 58
			var t := _resim(a)
			if t:
				draw_texture_rect(t, Rect2(r.get_center().x - h / 2.0, r.position.y + 6, h, h), false)
			_yaz(Vector2(r.get_center().x, r.end.y - 30), u[0], 19, Color.WHITE, true, r.size.x - 12)
			var alt_yazi := "Giyili ✓" if Profil.giyili(a) else ("Sende var" if Profil.var_mi(a) else "%d ₺" % u[1])
			if not Profil.var_mi(a) and Profil.seviye() < u[2]:
				alt_yazi = "Seviye %d · %d ₺" % [u[2], u[1]]
			_yaz(Vector2(r.get_center().x, r.end.y - 9), alt_yazi, 17, Color(0.5, 0.9, 0.55) if Profil.var_mi(a) else altin, true)
		elif ad.begins_with("v"):
			_kutu(r, Color(0.8, 0.52, 0.1))
			_yaz(r.get_center() + Vector2(0, 9), "◄" if ad[1] == "-" else "►", 26, Color.WHITE, true)
			if ad[1] == "-":
				var sag: Rect2 = d["v+" + ad.substr(2)]
				var m := (r.position.x + sag.end.x) / 2.0
				for x in VUCUT:
					if x[0] == ad.substr(2):
						_yaz(Vector2(m, r.position.y + r.size.y * 0.38), x[1], 15, soluk, true)
				_yaz(Vector2(m, r.position.y + r.size.y * 0.8), _deger(ad.substr(2)), 22, Color.WHITE, true)
	if d.has("ileri_sayfa"):
		for x in [["geri_sayfa", "◄ Önceki"], ["ileri_sayfa", "Sonraki ►"]]:
			_kutu(d[x[0]], Color(0.16, 0.2, 0.28))
			_yaz(d[x[0]].get_center() + Vector2(0, 7), x[1], 20, Color.WHITE, true)
		_yaz(Vector2(s.x * 0.3 + 10, s.y - 30), "%d / %d" % [sayfa + 1, (urunler().size() + 5) / 6], 20, soluk, true)
	var va := _vitrin_alani()
	_kutu(Rect2(s.x * 0.6 + 14, va.position.y, s.x * 0.4 - 34, va.size.y), Color(0.13, 0.17, 0.25))
	if vitrin:
		draw_texture_rect(vitrin.get_texture(), va, false)
	_yaz(Vector2(va.get_center().x, va.end.y - 8), "◄ parmağınla çevir ►", 14, soluk, true)
	if secili != "" and bolum != "vucut":
		var m: float = s.x * 0.8
		_yaz(Vector2(m, s.y - 112), Profil.URUN[secili][0], 24, Color.WHITE, true, s.x * 0.38)
		_yaz(Vector2(m, s.y - 86), uyari if uyari != "" else Profil.URUN[secili][4], 17, altin if uyari != "" else soluk, true, s.x * 0.38)
		var i := _islem()
		_kutu(d.islem, Color(0.16, 0.55, 0.28) if i[1] else Color(0.22, 0.25, 0.3))
		_yaz(d.islem.get_center() + Vector2(0, 9), i[0], 25, Color.WHITE, true)
