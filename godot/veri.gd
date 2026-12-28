# web sürümünden aktarılan geometri ve harita verisi
class_name Veri

static func oku(yol: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(yol).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)

## köşe başına 13 bayt; hucre>0 ise üçgenler karelere bölünür (görüş dışı olanlar çizilmesin)
static func mesh(yol: String, mat: Material, hucre := 0.0) -> Dictionary:
	# biçim (tools/paketle.py): "SN2", konum farklarının alt ve üst baytları, sonra normal, renk, tür sütunları
	var d := oku("res://veri/%s.bin" % yol)
	var n := (d.size() - 4) / 13
	var ad := yol.get_file()
	var olcek := 20.0 if ad.begins_with("ufuk") or ad.begins_with("uzak") else 50.0
	var parcalar := {}
	var x := 0
	var y := 0
	var z := 0
	var alt := 4
	var ust := 4 + n * 3
	var s := 4 + n * 6
	var kose := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for t in range(0, n, 3):
		for i in 3:
			var q := t + i
			x = (x + (d[alt + q] | (d[ust + q] << 8))) & 0xFFFF
			y = (y + (d[alt + n + q] | (d[ust + n + q] << 8))) & 0xFFFF
			z = (z + (d[alt + n * 2 + q] | (d[ust + n * 2 + q] << 8))) & 0xFFFF
			kose[i] = Vector3((x ^ 0x8000) - 0x8000, (y ^ 0x8000) - 0x8000, (z ^ 0x8000) - 0x8000) / olcek
		var m := d[s + n * 6 + t]
		var k := Vector2i.ZERO
		if hucre > 0.0:
			k = Vector2i(floori(kose[0].x / hucre), floori(kose[0].z / hucre))
		if not parcalar.has(k):
			parcalar[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		var p: Array = parcalar[k]
		for i in 3:
			var q := s + t + i
			p[0].append(kose[i])
			p[1].append(Vector3(((d[q] ^ 0x80) - 0x80), ((d[q + n] ^ 0x80) - 0x80), ((d[q + n * 2] ^ 0x80) - 0x80)) / 127.0)
			p[2].append(Color8(d[q + n * 3], d[q + n * 4], d[q + n * 5]))
			p[3].append(Vector2(m, 0))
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
