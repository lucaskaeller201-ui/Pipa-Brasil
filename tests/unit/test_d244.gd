extends "res://tests/test_case.gd"
## D-244: interface no estilo dos jogos de pipa de celular, mais resolução e
## a favela de longe com telhados.

const Visual := preload("res://game/ui/visual.gd")
const Graficos := preload("res://game/world/graficos.gd")
const Bairro := preload("res://game/world/bairro.gd")


func test_fontes_do_hud() -> void:
	assert_true(Visual.fonte_rotulo() is FontFile, "Anton carregada")
	assert_true(Visual.fonte_condensada(600) is FontVariation, "Roboto condensada")
	var normal := FontVariation.new()
	normal.base_font = load("res://game/assets/fontes/Roboto-Variavel.ttf")
	normal.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	var larga := normal.get_string_size("MISSÃO DO DIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var cond := Visual.largura_c("MISSÃO DO DIA", 20, 600)
	assert_true(cond < larga * 0.93, "a condensada (largura 75%%) ocupa menos (%.0f × %.0f)" % [cond, larga])


func test_ultra_na_tela_inteira() -> void:
	var vp := (Engine.get_main_loop() as SceneTree).root
	var antes := vp.scaling_3d_scale
	Graficos.aplicar(vp, "ultra", true)
	assert_near(vp.scaling_3d_scale, 1.0, 1e-4)
	Graficos.aplicar(vp, "alto", true)
	assert_near(vp.scaling_3d_scale, 0.9, 1e-4)
	vp.scaling_3d_scale = antes


func test_favela_de_longe_com_telhados() -> void:
	var raiz := Node3D.new()
	Bairro.criar(raiz, 6, 7, "morro")
	var tel: Array = raiz.find_children("TelhadosLonge", "MultiMeshInstance3D", true, false)
	assert_eq(tel.size(), 1, "telhados de telha na favela de longe")
	var casas: MultiMeshInstance3D = raiz.find_children("Casinhas", "MultiMeshInstance3D", true, false)[0]
	var n := (tel[0] as MultiMeshInstance3D).multimesh.instance_count
	print("      [favela] %d casinhas, %d com telhado" % [casas.multimesh.instance_count, n])
	assert_true(n > casas.multimesh.instance_count * 0.25 and n < casas.multimesh.instance_count * 0.45, "~35% com telhado")
	raiz.free()
