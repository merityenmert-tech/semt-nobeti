# Karakter ölçülerini /tmp/olcu.json'a yazar (tools/techizat.py girdisi). godot/ içine kopyalayıp: godot --headless -s olc.gd
extends SceneTree
func _init():
	var out := {}
	for no in 8:
		var model = load("res://karakter/av%d/model.fbx" % no).instantiate()
		root.add_child(model)
		var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
		var mi: MeshInstance3D = sk.find_children("*", "MeshInstance3D", true, false)[0]
		var d := {}
		var isim := {"kafa": "Bip01 Head", "boyun": "Bip01 Neck", "gogus": "Bip01 Spine2", "bel": "Bip01 Spine", "pelvis": "Bip01 Pelvis", "dizL": "Bip01 L Calf", "dizR": "Bip01 R Calf", "kolL": "Bip01 L UpperArm"}
		for k in isim:
			var p: Vector3 = sk.get_bone_global_rest(sk.find_bone(isim[k])).origin
			d[k] = [p.x, p.y, p.z]
		# kemiğe göre köşe noktaları
		var v := {}
		var ucgen := []
		var bas := []  # yalnız baş yüzeyi (miğfersiz)
		for s in mi.mesh.get_surface_count():
			var a = mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bs = a[Mesh.ARRAY_BONES]
			var ws = a[Mesh.ARRAY_WEIGHTS]
			var n: int = bs.size() / vs.size()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			if "head" in mi.mesh.surface_get_material(s).resource_name:
				# alındaki gözlük ve kep kafanın ölçüsüne sayılmaz
				var b_ := a.duplicate()
				var u2 := PackedVector2Array()
				for q in vs:
					u2.append(Vector2(q.x, q.z))
				b_[Mesh.ARRAY_TEX_UV2] = u2
				Gorunum._baslik_sil(b_)
				var kalan := {}
				for i in b_[Mesh.ARRAY_INDEX]:
					kalan[i] = true
				for i in kalan:
					var q: Vector3 = vs[i]
					bas.append([snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001)])
			for i in ix.size():
				var q: Vector3 = vs[ix[i]]
				ucgen.append_array([snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001)])
			for i in vs.size():
				var en := 0
				for j in n:
					if ws[i * n + j] > ws[i * n + en]: en = j
				var b: int = bs[i * n + en]
				var ad: String = mi.skin.get_bind_name(b)
				if ad == "": ad = sk.get_bone_name(mi.skin.get_bind_bone(b))
				var p: Vector3 = vs[i]
				if not v.has(ad): v[ad] = []
				v[ad].append([snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)])
		d["v"] = v
		d["bas"] = bas
		d["ucgen"] = ucgen
		var t: Transform3D = sk.global_transform
		d["iskelet"] = str(t)
		d["mesh"] = str(mi.transform)
		d["olcek"] = str(mi.mesh.get_aabb())
		out["av%d" % no] = d
		model.free()
	FileAccess.open("/tmp/olcu.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
