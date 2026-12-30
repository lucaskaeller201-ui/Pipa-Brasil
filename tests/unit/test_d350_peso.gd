extends "res://tests/test_case.gd"
## D-350: o celular do Lucas esquentava (23–28 FPS, ~515 desenhos por quadro).
## De longe os bonecos ficam sem contorno, depois sem sombra e, bem longe,
## não são desenhados; a graminha é desenhada em pedaços (o de trás da câmera
## não vai para a placa de vídeo).
const Pessoa := preload("res://game/world/pessoa.gd")


func test_boneco_perde_detalhe_de_longe() -> void:
	if not Pessoa.disponivel():
		return
	var tree := Engine.get_main_loop() as SceneTree
	var p = Pessoa.new()
	tree.root.add_child(p)
	p.construir_modelo("Male_Adult_16", false)
	assert_true(Pessoa.todas.has(p), "o boneco entra na lista")
	var corpo := p.find_child("anime_corpo", true, false) as MeshInstance3D
	assert_not_null(corpo)
	var mat := corpo.material_override as ShaderMaterial
	var contorno := mat.next_pass
	assert_not_null(contorno, "de perto, com contorno")
	p.detalhe_por_distancia(10.0)
	assert_eq(p.detalhe(), 2)
	assert_eq(mat.next_pass, contorno)
	p.detalhe_por_distancia(30.0)
	assert_null(mat.next_pass, "a 30 m, sem contorno (menos de 1 ponto)")
	assert_eq(corpo.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "mas com sombra")
	p.detalhe_por_distancia(60.0)
	assert_eq(corpo.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a 60 m, sem sombra")
	assert_true(corpo.visible)
	p.detalhe_por_distancia(97.0)
	assert_true(corpo.visible, "folga na beirada (não pisca)")
	p.detalhe_por_distancia(120.0)
	assert_false(corpo.visible, "bem longe, não é desenhado")
	p.detalhe_por_distancia(8.0)
	assert_true(corpo.visible, "voltou para perto: tudo de volta")
	assert_eq(mat.next_pass, contorno)
	assert_eq(corpo.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	p.queue_free()
	await tree.process_frame
	assert_false(Pessoa.todas.has(p), "e sai da lista")


func test_seu_boneco_so_sombra_continua() -> void:
	if not Pessoa.disponivel():
		return
	var tree := Engine.get_main_loop() as SceneTree
	var p = Pessoa.new()
	tree.root.add_child(p)
	p.construir_modelo("Male_Adult_16", false)
	p.so_sombra(true)
	p.detalhe_por_distancia(60.0)
	var corpo := p.find_child("anime_corpo", true, false) as MeshInstance3D
	assert_eq(corpo.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "a sombra do seu boneco não é mexida")
	p.queue_free()
