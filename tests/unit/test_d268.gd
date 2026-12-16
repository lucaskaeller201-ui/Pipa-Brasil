extends "res://tests/test_case.gd"
## D-268: graminha fora das calçadas e de perto das casas, gramado do campo de
## várzea com faixas e terra pisada, cimento do Morro mais quente e variado,
## mar sem listras ao longe, piscina com borda de pedra, gente na areia.

const GramaViva := preload("res://game/world/grama_viva.gd")
const FundoVivo := preload("res://game/vida/fundo_vivo.gd")


func test_mascara_da_graminha() -> void:
	var chao := ShaderMaterial.new()
	chao.shader = load("res://game/world/shaders/chao.gdshader")
	var gv := GramaViva.new()
	gv.preparar(chao, 8.0)
	# uma casa de 6 × 8 m no chão, um telhado solto no alto e uma caixa enorme
	var caixas := [[Vector3(10.0, 0.0, 20.0), Vector3(16.0, 6.0, 28.0), 0.5],
		[Vector3(-5.0, 7.0, -5.0), Vector3(5.0, 8.0, 5.0), 0.5],
		[Vector3(-300.0, -1.0, -300.0), Vector3(300.0, 2.0, 300.0), 0.5]]
	gv.mascara(caixas)
	var tex: Texture2D = (gv.material_override as ShaderMaterial).get_shader_parameter("mascara")
	assert_not_null(tex, "a máscara vai para o shader")
	var img := tex.get_image()
	var ponto := func(x: float, z: float) -> float:
		return img.get_pixel(int(x + 320.0), int(z + 320.0)).r
	assert_true(ponto.call(13.0, 24.0) > 0.5, "no lugar da casa não nasce")
	assert_true(ponto.call(13.0, 29.2) > 0.5, "nem na calçada da frente (1,2 m fora)")
	assert_true(ponto.call(13.0, 33.0) < 0.5, "a 5 m da casa nasce")
	assert_true(ponto.call(0.0, 0.0) < 0.5, "o que não encosta no chão não conta")
	assert_true(ponto.call(-200.0, 100.0) < 0.5, "caixa enorme (chão) não conta")
	gv.free()


func test_campo_e_morro() -> void:
	var b := FileAccess.get_file_as_string("res://game/world/bairro.gd")
	assert_true(b.contains("campo_grama.gdshader"), "o gramado do campo no shader novo")
	var cg := (load("res://game/world/shaders/campo_grama.gdshader") as Shader).code
	assert_true(cg.contains("pis") and cg.contains("faixas"), "faixas de corte e terra pisada")
	var ch := (load("res://game/world/shaders/chao.gdshader") as Shader).code
	assert_true(ch.contains("cimentado vermelho"), "cimento do Morro variado")
	var ag := (load("res://game/world/shaders/agua.gdshader") as Shader).code
	assert_true(ag.contains("float liso"), "mar sem listras ao longe")


func test_piscina_com_borda() -> void:
	var b := FileAccess.get_file_as_string("res://game/world/bairro.gd")
	assert_true(b.contains("_mat_fibra.albedo_color = Color(0.34, 0.6, 0.76)"), "fibra num azul mais fundo")
	assert_true(b.contains("borda de pedra"), "borda de pedra")


func test_banhistas() -> void:
	var f := FundoVivo.new()
	tree.root.add_child(f)
	f.montar("ultra", "praia")
	assert_true(f.n_banhistas >= 25, "gente na areia (%d)" % f.n_banhistas)
	var em_pe := f.find_child("Banhistas_em_pe", false, false) as MultiMeshInstance3D
	assert_not_null(em_pe)
	assert_eq(em_pe.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	f.free()
	var g := FundoVivo.new()
	tree.root.add_child(g)
	g.montar("ultra", "bairro")
	assert_eq(g.n_banhistas, 0, "só na Praia")
	g.free()
