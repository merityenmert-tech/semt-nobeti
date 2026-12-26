# web sürümünden aktarılan geometri ve harita verisi
class_name Veri

static func oku(yol: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(yol).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)

## köşe başına 13 bayt; hucre>0 ise üçgenler karelere bölünür (görüş dışı olanlar çizilmesin)
static func mesh(yol: String, mat: Material, hucre := 0.0) -> Dictionary:
	var d := oku("res://veri/%s.bin" % yol)
	var n := d.size() / 13
	var ad := yol.get_file()
	var olcek := 20.0 if ad.begins_with("ufuk") or ad.begins_with("uzak") else 50.0
	var parcalar := {}
	for t in range(0, n, 3):
		var o := t * 13
		var m := d[o + 12]
		if m == 22 or (m >= 24 and m <= 26):
			continue
		var k := Vector2i.ZERO
		if hucre > 0.0:
			k = Vector2i(floori(d.decode_s16(o) / olcek / hucre), floori(d.decode_s16(o + 4) / olcek / hucre))
		if not parcalar.has(k):
			parcalar[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		var p: Array = parcalar[k]
		for i in 3:
			var q := (t + i) * 13
			p[0].append(Vector3(d.decode_s16(q), d.decode_s16(q + 2), d.decode_s16(q + 4)) / olcek)
			p[1].append(Vector3(d.decode_s8(q + 6), d.decode_s8(q + 7), d.decode_s8(q + 8)) / 127.0)
			p[2].append(Color8(d[q + 9], d[q + 10], d[q + 11]))
			p[3].append(Vector2(d[q + 12], 0))
	var sonuc := {}
	for k in parcalar:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = parcalar[k][0]
		a[Mesh.ARRAY_NORMAL] = parcalar[k][1]
		a[Mesh.ARRAY_COLOR] = parcalar[k][2]
		a[Mesh.ARRAY_TEX_UV] = parcalar[k][3]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, mat)
		sonuc[k] = am
	return sonuc

static func tek(yol: String, mat: Material) -> ArrayMesh:
	return mesh(yol, mat).get(Vector2i.ZERO)
