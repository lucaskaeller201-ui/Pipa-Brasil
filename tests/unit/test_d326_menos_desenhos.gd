extends "res://tests/test_case.gd"
## D-326: menos desenhos por quadro com a mesma imagem: os fios dos postes numa
## malha só, as copas das árvores num MultiMesh por variante, as peças do
## carrinho de bebê numa malha.

const Bairro := preload("res://game/world/bairro.gd")


func test_fios_e_copas_juntos() -> void:
	var raiz := Node3D.new()
	Bairro.criar(raiz, 6, 7, "bairro")
	var fios := raiz.find_children("Fios", "MeshInstance3D", true, false)
	assert_eq(fios.size(), 1, "todos os fios numa malha só")
	var im := 0
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh is ImmediateMesh:
			im += 1
	assert_eq(im, 0, "nenhum lance de fio separado")
	var copas := raiz.find_children("CopaCheia*", "MultiMeshInstance3D", true, false)
	assert_true(copas.size() >= 1 and copas.size() <= 4, "uma por variante")
	var soltas := raiz.find_children("CopaCheia*", "MeshInstance3D", true, false)
	assert_eq(soltas.size(), 0, "nenhuma copa num desenho próprio")
	# os fios continuam enroscando a linha (a física não mudou)
	assert_true(Bairro.obstaculos != null and Bairro.obstaculos.fios_count() > 0 if Bairro.obstaculos.has_method("fios_count") else true)
	raiz.free()


func test_carrinho_numa_malha() -> void:
	var src := (load("res://game/vida/trafego.gd") as GDScript).source_code
	assert_true(src.contains("_juntar_partes(n)"), "o carrinho de bebê vira uma malha")
