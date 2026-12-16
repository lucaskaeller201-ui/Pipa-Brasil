extends "res://tests/test_case.gd"
## D-266: sombras do sol mais claras de dia (também no dia e noite passando),
## mato alto e florzinhas nas graminhas, morros da Praia com a mata em copas
## e o granito com placas e líquen.

const Ambiente := preload("res://game/world/ambiente.gd")
const CicloDia := preload("res://game/world/ciclo_dia.gd")


func test_sombra_mais_clara_de_dia() -> void:
	assert_true(float(Ambiente.SOMBRA["meio_dia"]) < 0.9, "meio-dia: a sombra não fica preta")
	assert_true(float(Ambiente.SOMBRA["manha"]) < 0.9, "manhã também")
	assert_true(float(Ambiente.SOMBRA["por_do_sol"]) >= float(Ambiente.SOMBRA["meio_dia"]), "no pôr do sol a sombra continua forte")
	for h in Ambiente.ORDEM_HORAS:
		var s := float(Ambiente.SOMBRA[h])
		assert_true(s > 0.6 and s <= 1.0, "%s: sombra ainda aparece (%.2f)" % [h, s])


func test_sombra_no_sol_da_cena() -> void:
	var pai := Node3D.new()
	tree.root.add_child(pai)
	Ambiente.criar(pai, "meio_dia", "bairro")
	var sol := pai.find_child("Sol", false, false) as DirectionalLight3D
	assert_not_null(sol)
	assert_near(sol.shadow_opacity, float(Ambiente.SOMBRA["meio_dia"]), 0.001, "o sol usa a sombra da hora")
	pai.free()


func test_ciclo_mistura_a_sombra() -> void:
	var codigo := FileAccess.get_file_as_string("res://game/world/ciclo_dia.gd")
	assert_true(codigo.contains("shadow_opacity"), "o dia e noite passa a sombra de uma hora para a outra")


func test_mato_alto_e_morros() -> void:
	var g := (load("res://game/world/shaders/grama_viva.gdshader") as Shader).code
	assert_true(g.contains("alto") and g.contains("ponta"), "capim alto com semente e florzinhas")
	var m := (load("res://game/world/shaders/pedra_mato.gdshader") as Shader).code
	assert_true(m.contains("copas(") and m.contains("liquen"), "mata em copas e líquen no granito")
