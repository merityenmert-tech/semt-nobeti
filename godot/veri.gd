# web sürümünden aktarılan geometri ve harita verisi
class_name Veri

static func oku(yol: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(yol).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)

## köşe başına 20 bayt; hucre>0 ise üçgenler karelere bölünür (görüş dışı olanlar çizilmesin)
static func mesh(ad: String, mat: Material, hucre := 0.0) -> Dictionary:
	var d := oku("res://veri/%s.bin" % ad)
	var n := d.size() / 20
	var parcalar := {}
	for t in range(0, n, 3):
		var o := t * 20
		var m := d[o + 19]
		if m == 22 or (m >= 24 and m <= 26):
			continue
		var k := Vector2i.ZERO
		if hucre > 0.0:
			k = Vector2i(floori(d.decode_float(o) / hucre), floori(d.decode_float(o + 8) / hucre))
		if not parcalar.has(k):
			parcalar[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		var p: Array = parcalar[k]
		for i in 3:
			var q := (t + i) * 20
			p[0].append(Vector3(d.decode_float(q), d.decode_float(q + 4), d.decode_float(q + 8)))
			p[1].append(Vector3(d.decode_s8(q + 12), d.decode_s8(q + 13), d.decode_s8(q + 14)) / 127.0)
			p[2].append(Color8(d[q + 16], d[q + 17], d[q + 18]))
			p[3].append(Vector2(d[q + 19], 0))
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

static func tek(ad: String, mat: Material) -> ArrayMesh:
	return mesh(ad, mat).get(Vector2i.ZERO)
