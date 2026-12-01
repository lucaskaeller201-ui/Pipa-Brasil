extends "res://tests/test_case.gd"
## D-150: gaiola de passarinho (quem passa na rua): monta para as quatro
## espécies, o passarinho pula e canta só de perto, e os cantos existem.


func test_gaiola_monta_e_canta_de_perto() -> void:
	var G: GDScript = load("res://game/vida/gaiola.gd")
	for e in G.ESPECIES:
		for v in 3:
			assert_true(ResourceLoader.exists("res://assets/sons/canto_%s_%d.ogg" % [e, v + 1]), "canto %s %d" % [e, v + 1])
		var g: Node3D = G.new()
		Engine.get_main_loop().root.add_child(g)
		g.call("construir", e, 1)
		assert_true(g.get_child_count() > 20, "grade, base, alça e passarinho")
		var voz: AudioStreamPlayer3D = g.get("_voz")
		# longe não canta
		for k in 600:
			g.call("passo", 1.0 / 60.0, g.global_position + Vector3(80.0, 0.0, 0.0))
		assert_false(voz.playing, "longe, nada")
		var cantou := false
		for k in 900:
			g.call("passo", 1.0 / 60.0, g.global_position + Vector3(3.0, 0.0, 0.0))
			cantou = cantou or voz.playing
		assert_true(cantou, "perto, o %s canta" % e)
		g.queue_free()
