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
			assert_true(tex.get_width() >= 1024, "%s: alta resolução (%d px)" % [e["nome"], tex.get_width()])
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
	assert_eq(n, 12, "12 pipas novas com estampa")
