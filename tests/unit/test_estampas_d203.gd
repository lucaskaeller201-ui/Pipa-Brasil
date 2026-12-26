extends "res://tests/test_case.gd"
## D-203: pipas novas com estampa em imagem (alta resolução, desenhos nossos).
const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")
const Previa := preload("res://game/ui/previa_pipa.gd")


func test_estampas_existem_e_aparecem() -> void:
	var n := 0
	for k in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[k]
		var arq := Estilos.estampa(e)
		if arq == "":
			continue
		n += 1
		assert_true(ResourceLoader.exists(arq), "%s: a imagem existe" % e["nome"])
		var tex: Texture2D = load(arq)
		assert_not_null(tex, "%s: carrega" % e["nome"])
		if tex != null:
			# D-204: fonte em 1024 px, importada em 512 px para a web caber no iPhone
			assert_true(tex.get_width() >= 512, "%s: resolução boa (%d px)" % [e["nome"], tex.get_width()])
		var mini := arq.replace("res://assets/pipas/", "res://assets/pipas/miniaturas/")
		assert_true(ResourceLoader.exists(mini), "%s: miniatura para a tela de escolha" % e["nome"])
		# a pipa 3D usa a imagem
		var v := KiteView.new()
		v.construir(FreeMode.kite_for(k), e)
		var vela: MeshInstance3D = v.get_node("Vela")
		var mat := vela.material_override as ShaderMaterial
		assert_eq(float(mat.get_shader_parameter("usa_estampa")), 1.0, "%s: a vela usa a estampa" % e["nome"])
		v.free()
		# e a miniatura também
		var p := Previa.new()
		p.estilo = e
		assert_not_null(p._tex, "%s: miniatura carregada" % e["nome"])
		p.free()
	assert_eq(n, 86, "12 (D-203) + 11 ilustradas (D-204) + 13 do Lucas (D-205) + 44 do Lucas (D-210) + 6 dos vídeos (D-214)")


## D-204: a carretilha 3D com as laterais estampadas (D-291: 6 modelos, com
## os desenhos que o Lucas mandou).
func test_carretilha_3d_estampada() -> void:
	var C: GDScript = load("res://game/views/carretilha_3d.gd")
	var E: GDScript = load("res://game/loja/economia.gd")
	assert_eq((E.get("CARRETILHAS") as Array).size(), 8, "oito carretilhas (D-333: + Dragão Imperial e Fênix Cósmica)")
	for m in 8:
		var arq: String = C.lateral_de(m)
		assert_true(ResourceLoader.exists(arq), "lateral %d existe" % m)
		var c: Node3D = C.new(m, Color(1, 0, 0))
		var gira: Node3D = c.get_node("Gira")
		assert_true(gira.get_child_count() >= 5, "laterais, aros, linha e manivela")
		var disco: MeshInstance3D = gira.get_child(0)
		assert_not_null((disco.material_override as StandardMaterial3D).albedo_texture, "lateral %d estampada" % m)
		c.set("giro", 1.0)
		assert_near(gira.rotation.x, 1.0, 1e-6, "gira com a linha")
		c.free()
	# os desenhos são diferentes entre si (um por carretilha) e redondos
	var vistos := {}
	for m in 8:
		var img := (load(C.lateral_de(m)) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		assert_true(img.get_pixel(2, 2).a < 0.5, "lateral %d redonda (canto vazio)" % m)
		var meio := img.get_pixel(img.get_width() / 2, img.get_height() / 3)
		vistos[meio.to_html()] = true
	assert_eq(vistos.size(), 8, "oito desenhos diferentes")
