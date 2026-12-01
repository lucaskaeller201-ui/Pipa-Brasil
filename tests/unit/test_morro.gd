extends "res://tests/test_case.gd"
## D-150: mapa do morro — o bairro num platô na encosta: em volta a encosta
## desce até a praia (frente), sobe atrás, com favela, orla, mar, Dois Irmãos,
## o Cristo e as pipas da galera; o pipeiro não sai do platô.
const Bairro := preload("res://game/world/bairro.gd")


func test_terreno_do_morro() -> void:
	var r := Bairro.MORRO_PLATO
	assert_true(absf(Bairro.altura_morro(r.get_center().x, r.get_center().y)) < 0.01, "o platô é reto (o chão do jogo)")
	assert_true(Bairro.altura_morro(0.0, r.position.y - 120.0) < -40.0, "a frente desce o morro")
	assert_true(Bairro.altura_morro(0.0, r.position.y - 400.0) <= Bairro.MORRO_MAR, "lá embaixo é o mar")
	assert_true(Bairro.altura_morro(0.0, r.end.y + 200.0) > 40.0, "atrás o morro continua subindo")
	assert_true(Bairro.altura_morro(-560.0, -560.0) > 50.0, "o Dois Irmãos sai da beira")


func test_monta_o_mapa_do_morro() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 4, 7, "morro")
	assert_true(Bairro.no_morro)
	for nome in ["Encosta", "Mar", "Casinhas", "PipasDoMorro", "Cristo"]:
		assert_false(raiz.find_children(nome, "", true, false).is_empty(), "tem %s" % nome)
	var casas: MultiMeshInstance3D = raiz.find_children("Casinhas", "MultiMeshInstance3D", true, false)[0]
	print("      [morro] %d casinhas na encosta" % casas.multimesh.instance_count)
	assert_true(casas.multimesh.instance_count > 3000, "encosta cheia de casas")
	var lim: Rect2 = Bairro.solidos.limites
	assert_true(lim.position.y >= Bairro.MORRO_PLATO.position.y, "o pipeiro não anda para fora do platô")
	raiz.free()
	Bairro.criar(Node3D.new(), 2, 7, "bairro")
	assert_false(Bairro.no_morro, "voltando ao bairro, nada do morro")
