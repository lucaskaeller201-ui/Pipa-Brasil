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
		# D-335: a gaiola é uma malha só (uma superfície por material) e o
		# passarinho outra: 4 desenhos (eram ~41)
		var sup := 0
		var tri := 0
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (mi as MeshInstance3D).mesh
			sup += m.get_surface_count()
			for k in m.get_surface_count():
				tri += (m.surface_get_arrays(k)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		assert_true(sup <= 4, "no máximo 4 desenhos (%d)" % sup)
		assert_true(tri > 500, "grade, base, alça e passarinho inteiros (%d triângulos)" % tri)
		assert_not_null(g.get("_passaro").get_node("Passaro"), "o passarinho pula (a malha dele no nó que se mexe)")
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


## D-335: as malhas dos bonecos anime têm LOD (de longe, menos triângulos;
## a diferença fica abaixo de um pixel) e continuam com o esqueleto.
func test_bonecos_com_lod() -> void:
	var A: GDScript = load("res://game/world/anime.gd")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var esf := SphereMesh.new()
	esf.radial_segments = 48
	esf.rings = 24
	var arr := esf.surface_get_arrays(0)
	var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	for k in n:
		ossos.append_array([0, 0, 0, 0])
		pesos.append_array([1.0, 0.0, 0.0, 0.0])
	arr[Mesh.ARRAY_BONES] = ossos
	arr[Mesh.ARRAY_WEIGHTS] = pesos
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var l: ArrayMesh = A.call("com_lod", m)
	assert_eq(l.get_surface_count(), 1)
	var a2 := l.surface_get_arrays(0)
	assert_not_null(a2[Mesh.ARRAY_BONES], "continua com os ossos")
	assert_eq((a2[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), "de perto, a malha inteira")
	assert_true(l != m, "ganhou os níveis de detalhe")
