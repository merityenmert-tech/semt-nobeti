# Mağaza kartlarının resimleri. godot/ içine _resim.gd olarak kopyalanıp xvfb ile çalıştırılır.
extends SceneTree

func _init() -> void:
	calis()

func calis() -> void:
	var o = load("res://main.tscn").instantiate()
	root.add_child(o)
	for i in 5:
		await process_frame
	var vit := Vitrin.new(Vector2i(320, 320))
	vit.oyun = o
	vit.doner = false
	vit.yaklas = 0.8
	vit.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vit)
	var d := Dukkan.new()
	d.oyun = o
	root.add_child(d)
	d.vitrin = vit
	Profil.yukle()
	Profil.v.merge(Profil.BOS, true)
	for ad in Profil.URUN:
		d.bolum = Profil.URUN[ad][3]
		d.secili = ad
		vit.yaklas = 1.02 if d.bolum == "kombin" else 0.8
		d._vitrin()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		vit.get_texture().get_image().save_png("res://resim/%s.png" % ad)
	quit()
