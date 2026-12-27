# Oyuncu kaydı: para, tecrübe, seviye, satın alınanlar ve karakter görünümü
class_name Profil

const DOSYA := "user://profil.cfg"
# ad, fiyat, gereken seviye, açıklama
const URUN := {
	"sporcu": ["Sporcu kıyafeti", 600, 1, "Eşofman takımı"],
	"sivil": ["Sivil kıyafet", 500, 1, "Kot pantolon, mont"],
	"gece": ["Gece operasyonu", 1500, 3, "Siyah tim kıyafeti"],
	"spor_ayakkabi": ["Spor ayakkabı", 300, 1, "Daha hızlı koşarsın"],
	"eldiven": ["Taktik eldiven", 250, 1, "Daha hızlı şarjör"],
	"haydar": ["Haydar", 400, 1, "Yakın dövüş sopası"],
	"kask1": ["Başlangıç kaskı Sv.1", 500, 1, "Her göreve kaskla in"],
	"yelek1": ["Başlangıç yeleği Sv.1", 700, 2, "Her göreve yelekle in"],
	"canta1": ["Başlangıç çantası Sv.1", 500, 1, "Daha çok yük"],
	"kask2": ["Başlangıç kaskı Sv.2", 1800, 4, "Asker kaskı"],
	"yelek2": ["Başlangıç yeleği Sv.2", 2400, 5, "Asker yeleği"],
	"canta2": ["Başlangıç çantası Sv.2", 1600, 4, "Büyük çanta"],
}
const TEN := [["Doğal", Color(1, 1, 1)], ["Açık", Color(1.18, 1.14, 1.1)], ["Buğday", Color(0.95, 0.86, 0.76)], ["Esmer", Color(0.75, 0.62, 0.52)], ["Koyu", Color(0.52, 0.41, 0.34)]]
const SAC := [["Doğal", null], ["Siyah", Color(0.05, 0.045, 0.045)], ["Kahve", Color(0.26, 0.15, 0.08)], ["Kumral", Color(0.48, 0.32, 0.17)], ["Sarı", Color(0.85, 0.66, 0.34)], ["Kızıl", Color(0.6, 0.18, 0.07)], ["Kır", Color(0.6, 0.6, 0.62)]]
const GOZ := [["Doğal", null], ["Kahve", Color(0.32, 0.17, 0.07)], ["Ela", Color(0.5, 0.36, 0.1)], ["Yeşil", Color(0.16, 0.45, 0.2)], ["Mavi", Color(0.18, 0.42, 0.75)], ["Gri", Color(0.45, 0.52, 0.56)]]
const OLCU := {"boy": [["Kısa", 0.94], ["Orta", 1.0], ["Uzun", 1.06]], "yapi": [["İnce", 0.9], ["Normal", 1.0], ["İri", 1.13]], "yuz": [["Dar", 0.93], ["Normal", 1.0], ["Geniş", 1.08]], "el": [["Küçük", 0.9], ["Normal", 1.0], ["Büyük", 1.14]], "ayak": [["Küçük", 0.92], ["Normal", 1.0], ["Büyük", 1.12]]}

static var v := {}

static func yukle() -> Dictionary:
	if not v.is_empty():
		return v
	v = {"para": 300, "xp": 0, "alinan": [], "kiyafet": "askeri", "ayakkabi": "bot", "eldiven": "yok",
		"ten": 0, "sac": 0, "goz": 0, "boy": 1, "yapi": 1, "yuz": 1, "el": 1, "ayak": 1, "zorluk": 1}
	var c := ConfigFile.new()
	if c.load(DOSYA) == OK:
		for k in v:
			v[k] = c.get_value("p", k, v[k])
	return v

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
	return ad in yukle().alinan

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
	if ad in ["sporcu", "sivil", "gece"]:
		v.kiyafet = ad
	elif ad == "spor_ayakkabi":
		v.ayakkabi = "spor"
	elif ad == "eldiven":
		v.eldiven = "var"
	kaydet()
	return ""

## mağazadan alınmış başlangıç teçhizatı seviyesi
static func baslangic(tur: String) -> int:
	return 2 if var_mi(tur + "2") else (1 if var_mi(tur + "1") else 0)
