# Oyuncu kaydı: para, tecrübe, seviye, satın alınanlar ve karakter görünümü
class_name Profil

const DOSYA := "user://profil.cfg"
# ad, fiyat, gereken seviye, bölüm, açıklama, görünüm (fiyatı 0 olan herkeste vardır)
const URUN := {
	"k_yazlik": ["Yazlık tişört & şort", 450, 1, "kombin", "Sıcak gün kombini", {"m": "m01", "f": "f17"}],
	"k_kot": ["Tişört & kot pantolon", 600, 1, "kombin", "Günlük şık", {"m": "m09", "f": "f08"}],
	"k_sweat": ["Sweatshirt & kot", 800, 2, "kombin", "Rahat ve sıcak", {"m": "m06", "f": "f05"}],
	"k_kapsonlu": ["Kapüşonlu spor takım", 900, 2, "kombin", "Sporcu tarzı", {"m": "m17", "f": "f12"}],
	"k_ceket": ["Fermuarlı spor ceket", 1100, 3, "kombin", "Antrenman tarzı", {"m": "m10", "f": "f01"}],
	"k_gomlek": ["Gömlek ceket & kot", 1300, 3, "kombin", "Şehir tarzı", {"m": "m07", "f": "f07"}],
	"k_kislik": ["Kışlık yelek & mont", 1600, 4, "kombin", "Soğuk havaya", {"m": "m05", "f": "f09"}],
	"k_ofis": ["Ofis gömleği", 1400, 4, "kombin", "Temiz ve sade", {"m": "m08", "f": "f02"}],
	"k_takim": ["Takım elbise", 2600, 5, "kombin", "Düğün, iş, görev", {"m": "mi", "f": "fi"}],
	"uniforma_ust": ["Asker parkası", 0, 1, "ust", "Görev üniforması", {}],
	"tisort": ["Beyaz tişört", 0, 1, "ust", "Yazlık pamuklu", {"renk": Color(0.910,0.910,0.894), "kol": 0.3, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"tisort_kirmizi": ["Kırmızı tişört", 150, 1, "ust", "Yazlık pamuklu", {"renk": Color(0.745,0.118,0.141), "kol": 0.3, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"atlet": ["Beyaz atlet", 100, 1, "ust", "Sıcak günlerin klasiği", {"renk": Color(0.933,0.933,0.918), "kol": 0.03, "desen": 9, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"polo": ["Polo yaka tişört", 250, 1, "ust", "Lacivert, yakalı", {"renk": Color(0.110,0.173,0.361), "kol": 0.34, "desen": 10, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"cizgili": ["Denizci tişörtü", 250, 1, "ust", "Lacivert beyaz çizgili", {"renk": Color(0.910,0.910,0.894), "kol": 0.4, "desen": 1, "renk2": Color(0.094,0.157,0.337), "sis": 0.0, "etek": 0.0}],
	"hawai": ["Tatil gömleği", 350, 1, "ust", "Çiçekli, kısa kollu", {"renk": Color(0.078,0.510,0.588), "kol": 0.34, "desen": 3, "renk2": Color(0.980,0.769,0.275), "sis": 0.0, "etek": 0.0}],
	"oduncu": ["Oduncu gömleği", 400, 1, "ust", "Kırmızı kareli", {"renk": Color(0.627,0.133,0.125), "kol": 0.95, "desen": 2, "renk2": Color(0.118,0.102,0.110), "sis": 0.0, "etek": 0.0}],
	"gomlek": ["Beyaz gömlek", 300, 1, "ust", "Uzun kollu", {"renk": Color(0.925,0.933,0.949), "kol": 0.96, "desen": 10, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"esofman_ust": ["Eşofman üstü", 350, 1, "ust", "Fermuarlı, şeritli", {"renk": Color(0.690,0.071,0.110), "kol": 0.97, "desen": 8, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"kapusonlu": ["Kapüşonlu", 450, 1, "ust", "Gri, rahat", {"renk": Color(0.471,0.478,0.502), "kol": 0.96, "desen": 11, "renk2": Color(0.353,0.361,0.384), "sis": 0.008, "etek": -0.04}],
	"kazak": ["Örgü kazak", 450, 1, "ust", "Kışlık, desenli", {"renk": Color(0.141,0.290,0.243), "kol": 0.96, "desen": 6, "renk2": Color(0.886,0.839,0.729), "sis": 0.008, "etek": 0.0}],
	"deri": ["Deri ceket", 900, 2, "ust", "Siyah hakiki deri", {"renk": Color(0.086,0.071,0.067), "kol": 0.97, "desen": 5, "renk2": Color(0.894,0.894,0.878), "sis": 0.008, "etek": -0.02}],
	"sisme": ["Şişme mont", 800, 2, "ust", "Kışlık, sıcak tutar", {"renk": Color(0.824,0.431,0.078), "kol": 0.97, "desen": 4, "renk2": Color(0.157,0.157,0.173), "sis": 0.028, "etek": -0.05}],
	"kaban": ["Uzun kaban", 1100, 3, "ust", "Deve tüyü rengi", {"renk": Color(0.651,0.486,0.306), "kol": 0.97, "desen": 7, "renk2": Color(0.925,0.925,0.910), "sis": 0.014, "etek": -0.28}],
	"takim_ust": ["Takım ceket", 1200, 3, "ust", "Gömlek ve kravatla", {"renk": Color(0.118,0.133,0.180), "kol": 0.97, "desen": 7, "renk2": Color(0.925,0.925,0.910), "sis": 0.004, "etek": -0.08}],
	"gece_ust": ["Gece tim üstü", 900, 3, "ust", "Siyah", {"renk": Color(0.063,0.067,0.082), "kol": 0.97, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0, "etek": 0.0}],
	"uniforma_alt": ["Asker pantolonu", 0, 1, "alt", "Görev üniforması", {}],
	"kot": ["Kot pantolon", 0, 1, "alt", "Mavi denim", {"renk": Color(0.180,0.322,0.502), "paca": 0.0, "desen": 12, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"kot_siyah": ["Siyah kot", 250, 1, "alt", "Denim", {"renk": Color(0.125,0.125,0.141), "paca": 0.0, "desen": 12, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"esofman_alt": ["Eşofman altı", 300, 1, "alt", "Şeritli", {"renk": Color(0.078,0.086,0.133), "paca": 0.0, "desen": 13, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"kumas": ["Kumaş pantolon", 400, 1, "alt", "Ütülü, gri", {"renk": Color(0.275,0.275,0.298), "paca": 0.0, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"takim_alt": ["Takım pantolonu", 600, 3, "alt", "Takım ceketle", {"renk": Color(0.118,0.133,0.180), "paca": 0.0, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"kadife": ["Kadife pantolon", 350, 1, "alt", "Kahverengi, fitilli", {"renk": Color(0.424,0.275,0.157), "paca": 0.0, "desen": 14, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"sort": ["Haki şort", 0, 1, "alt", "Diz üstü", {"renk": Color(0.510,0.455,0.322), "paca": 0.55, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"kapri": ["Kapri", 200, 1, "alt", "Diz altı", {"renk": Color(0.235,0.275,0.353), "paca": 0.34, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"deniz_sortu": ["Deniz şortu", 200, 1, "alt", "Çiçekli mayo şort", {"renk": Color(0.063,0.431,0.667), "paca": 0.62, "desen": 3, "renk2": Color(0.980,0.941,0.902), "sis": 0.0}],
	"gece_alt": ["Gece tim altı", 600, 3, "alt", "Siyah", {"renk": Color(0.055,0.059,0.075), "paca": 0.0, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.0}],
	"kar_alt": ["Kar pantolonu", 700, 2, "alt", "Kalın, su geçirmez", {"renk": Color(0.173,0.204,0.259), "paca": 0.0, "desen": 0, "renk2": Color(0.922,0.922,0.902), "sis": 0.022}],
	"bot": ["Asker botu", 0, 1, "ayak", "Görev botu", {}],
	"terlik_banyo": ["Banyo terliği", 0, 1, "ayak", "Mavi plastik klasik", {}],
	"terlik_parmak": ["Parmak arası terlik", 100, 1, "ayak", "Yazlık", {}],
	"sandalet": ["Deri sandalet", 250, 1, "ayak", "Yazlık", {}],
	"spor_beyaz": ["Beyaz spor ayakkabı", 300, 1, "ayak", "Daha hızlı koşarsın", {}],
	"spor_siyah": ["Siyah spor ayakkabı", 450, 1, "ayak", "Daha hızlı koşarsın", {}],
	"spor_kirmizi": ["Kırmızı spor ayakkabı", 500, 2, "ayak", "Daha hızlı koşarsın", {}],
	"kundura_siyah": ["Siyah kundura", 400, 1, "ayak", "Klasik bağcıklı", {}],
	"kundura_kahve": ["Kahve kundura", 400, 1, "ayak", "Klasik bağcıklı", {}],
	"yumurta": ["Yumurta topuk", 600, 1, "ayak", "Sivri burun rugan, beyaz çorap", {}],
	"bot_kar": ["Kürklü kar botu", 700, 2, "ayak", "Kışlık", {}],
	"kep": ["Lacivert şapka", 150, 1, "aksesuar", "Siperli kep", {"yer": "sapka"}],
	"kasket": ["Kasket", 250, 1, "aksesuar", "Tüvit, klasik", {"yer": "sapka"}],
	"bere": ["Ponponlu bere", 200, 1, "aksesuar", "Kışlık yün", {"yer": "sapka"}],
	"hasir": ["Hasır şapka", 250, 1, "aksesuar", "Yazlık", {"yer": "sapka"}],
	"gozluk": ["Güneş gözlüğü", 300, 1, "aksesuar", "Altın çerçeve", {"yer": "gozluk"}],
	"atki": ["Atkı", 200, 1, "aksesuar", "Kışlık yün", {"yer": "atki"}],
	"eldiven": ["Taktik eldiven", 250, 1, "aksesuar", "Daha hızlı şarjör", {"yer": "eldiven", "renk": Color(0.05,0.05,0.055)}],
	"eldiven_kis": ["Kışlık eldiven", 300, 1, "aksesuar", "Kalın, kahve deri", {"yer": "eldiven", "renk": Color(0.28,0.16,0.08)}],
	"haydar": ["Haydar", 400, 1, "techizat", "Yakın dövüş sopası", {}],
	"kask1": ["Kask Sv.1", 500, 1, "techizat", "Her göreve kaskla in", {}],
	"yelek1": ["Çelik yelek Sv.1", 700, 2, "techizat", "Her göreve yelekle in", {}],
	"canta1": ["Çanta Sv.1", 500, 1, "techizat", "Daha çok yük", {}],
	"kask2": ["Kask Sv.2", 1800, 4, "techizat", "Asker kaskı", {}],
	"yelek2": ["Çelik yelek Sv.2", 2400, 5, "techizat", "Asker yeleği", {}],
	"canta2": ["Çanta Sv.2", 1600, 4, "techizat", "Büyük çanta", {}],
}
## görevde bulunan hazır takımlar
const SET := {"sporcu": {"ust": "esofman_ust", "alt": "esofman_alt", "ayakkabi": "spor_beyaz"}, "sivil": {"ust": "deri", "alt": "kot"}, "gece": {"ust": "gece_ust", "alt": "gece_alt"}}
const BOS := {"kombin": "yok", "ust": "uniforma_ust", "alt": "uniforma_alt", "ayakkabi": "bot", "eldiven": "yok", "sapka": "yok", "gozluk": "yok", "atki": "yok"}
const TEN := [["Doğal", Color(1, 1, 1)], ["Açık", Color(1.18, 1.14, 1.1)], ["Buğday", Color(0.95, 0.86, 0.76)], ["Esmer", Color(0.75, 0.62, 0.52)], ["Koyu", Color(0.52, 0.41, 0.34)]]
const SAC := [["Doğal", null], ["Siyah", Color(0.05, 0.045, 0.045)], ["Kahve", Color(0.26, 0.15, 0.08)], ["Kumral", Color(0.48, 0.32, 0.17)], ["Sarı", Color(0.85, 0.66, 0.34)], ["Kızıl", Color(0.6, 0.18, 0.07)], ["Kır", Color(0.6, 0.6, 0.62)]]
const GOZ := [["Doğal", null], ["Kahve", Color(0.32, 0.17, 0.07)], ["Ela", Color(0.5, 0.36, 0.1)], ["Yeşil", Color(0.16, 0.45, 0.2)], ["Mavi", Color(0.18, 0.42, 0.75)], ["Gri", Color(0.45, 0.52, 0.56)]]
const OLCU := {"boy": [["Kısa", 0.94], ["Orta", 1.0], ["Uzun", 1.06]], "yapi": [["İnce", 0.9], ["Normal", 1.0], ["İri", 1.13]], "yuz": [["Dar", 0.93], ["Normal", 1.0], ["Geniş", 1.08]], "el": [["Küçük", 0.9], ["Normal", 1.0], ["Büyük", 1.14]], "ayak": [["Küçük", 0.92], ["Normal", 1.0], ["Büyük", 1.12]]}

static var v := {}

static func yukle() -> Dictionary:
	if not v.is_empty():
		return v
	v = {"para": 300, "xp": 0, "alinan": [], "ten": 0, "sac": 0, "goz": 0, "boy": 1, "yapi": 1, "yuz": 1, "el": 1, "ayak": 1, "zorluk": 1}
	v.merge(BOS)
	var c := ConfigFile.new()
	if c.load(DOSYA) == OK:
		for k in v:
			v[k] = c.get_value("p", k, v[k])
		_eski_kayit(c.get_value("p", "kiyafet", ""))
	return v

## önceki sürümde alınanlar ve giyilenler kaybolmaz
static func _eski_kayit(kiyafet: String) -> void:
	for k in ["sporcu", "sivil", "gece"]:
		if k in v.alinan:
			for p in SET[k].values():
				if not p in v.alinan:
					v.alinan.append(p)
	if "spor_ayakkabi" in v.alinan and not "spor_beyaz" in v.alinan:
		v.alinan.append("spor_beyaz")
	if v.ayakkabi == "spor":
		v.ayakkabi = "spor_beyaz"
	if v.eldiven == "var":
		v.eldiven = "eldiven"
	if SET.has(kiyafet) and v.ust == BOS.ust:
		v.merge(SET[kiyafet], true)

static func kaydet() -> void:
	var c := ConfigFile.new()
	for k in v:
		c.set_value("p", k, v[k])
	c.save(DOSYA)

static func seviye() -> int:
	return 1 + int(sqrt(yukle().xp / 300.0))

static func kazan(para: int, xp: int) -> void:
	yukle()
	v.para += para
	v.xp += xp
	kaydet()

static func var_mi(ad: String) -> bool:
	return ad in yukle().alinan or (URUN.has(ad) and URUN[ad][1] == 0)

## döndürür: olmadıysa nedeni
static func al(ad: String) -> String:
	yukle()
	var u: Array = URUN[ad]
	if var_mi(ad):
		return "Zaten sende"
	if seviye() < u[2]:
		return "Seviye %d gerekli" % u[2]
	if v.para < u[1]:
		return "Paran yetmiyor"
	v.para -= u[1]
	v.alinan.append(ad)
	giy(ad)
	kaydet()
	return ""

## ürünün takıldığı yer ("" = giyilmeyen teçhizat)
static func yer(ad: String) -> String:
	var u: Array = URUN[ad]
	match u[3]:
		"ust", "alt", "kombin":
			return u[3]
		"ayak":
			return "ayakkabi"
		"aksesuar":
			return u[5].yer
	return ""

static func giyili(ad: String) -> bool:
	var y := yer(ad)
	if (y == "ust" or y == "alt") and yukle().kombin != "yok":
		return false
	return y != "" and yukle()[y] == ad

static func giy(ad: String) -> void:
	if yer(ad) != "":
		yukle()[yer(ad)] = ad
		if yer(ad) == "ust" or yer(ad) == "alt":
			v.kombin = "yok"  # tek parça seçilince hazır kombin çıkar
		kaydet()

static func cikar(ad: String) -> void:
	if yer(ad) != "":
		yukle()[yer(ad)] = BOS[yer(ad)]
		kaydet()

## mağazadan alınmış başlangıç teçhizatı seviyesi
static func baslangic(tur: String) -> int:
	return 2 if var_mi(tur + "2") else (1 if var_mi(tur + "1") else 0)
