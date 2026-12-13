extends "res://tests/test_case.gd"
## D-242: etapa 2, o Bairro inteiro no estilo novo.

const Bairro := preload("res://game/world/bairro.gd")


func test_bairro_todo_no_estilo_novo() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 6, 7, "bairro")
	var reais := 0
	var tri := 0
	var blocos := 0
	for no in raiz.find_children("*", "Node3D", true, false):
		var n := (no as Node).scene_file_path
		if n.begins_with("res://assets/sketchfab/casa") or n.begins_with("res://assets/sketchfab/favela"):
			reais += 1
		if String(no.name).begins_with("CasasEstilo"):
			blocos += 1
			tri += ((no as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0) / 3
	print("      [D-242] %d blocos, %d triângulos, %d escadas, %d muretas com vão" % [blocos, tri, Bairro._escadas_casas.size(), Bairro._muretas_com_vao.size()])
	assert_eq(reais, 0, "nenhuma casa de modelo 3D no Bairro")
	assert_true(blocos >= 4, "em blocos do chão (o fora da tela não é desenhado)")
	assert_true(tri < 150000, "leve: menos de 150 mil triângulos nas casas")
	# o que as casas antigas tinham para o jogo continua
	assert_true(Bairro._escadas_casas.size() >= 20, "escadas por fora nas casas")
	assert_true(Bairro._muretas_com_vao.size() >= 10, "passagem na mureta onde a escada chega")
	assert_true(Bairro.canteiros.size() >= 40, "canteiros na frente das casas")
	raiz.free()
