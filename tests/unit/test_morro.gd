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


## D-151: no morro desce-se pelo asfalto: andando pela estrada o pipeiro vai
## descendo até a praia; fora do asfalto (na encosta) não se anda.
func test_desce_o_morro_pelo_asfalto() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 4, 7, "morro")
	var Andador: GDScript = load("res://game/movimento/andador.gd")
	var inicio: Vector2 = Bairro.ESTRADA_MORRO[0]
	var a = Andador.new(Bairro.solidos, Vector3(inicio.x, 0.0, inicio.y))
	var alvo := 1
	var menor := 0.0
	var fora := 0.0
	for i in 60 * 400:
		if alvo >= Bairro.ESTRADA_MORRO.size():
			break
		var w: Vector2 = Bairro.ESTRADA_MORRO[alvo]
		var d := w - Vector2(a.pos.x, a.pos.z)
		if d.length() < 2.5:
			alvo += 1
			continue
		a.passo(d.normalized(), 1.0 / 60.0)
		menor = minf(menor, a.pos.y)
		var e: Array = Bairro.estrada_perto(a.pos.x, a.pos.z)
		if not Bairro.MORRO_PLATO.has_point(Vector2(a.pos.x, a.pos.z)):
			fora = maxf(fora, float(e[0]))
			assert_true(absf(a.pos.y - float(e[1])) < 0.6, "o pé no asfalto (%.1f contra %.1f)" % [a.pos.y, float(e[1])])
			if absf(a.pos.y - float(e[1])) >= 0.6:
				break
	print("      [morro] desceu até %.1f m (praia em %.1f), %d de %d curvas" % [menor, Bairro.MORRO_MAR, alvo, Bairro.ESTRADA_MORRO.size()])
	assert_true(menor < Bairro.MORRO_MAR + 5.0, "chegou lá embaixo na praia")
	assert_true(fora <= Bairro.ESTRADA_LARGURA * 0.5 + 0.8, "sempre em cima do asfalto")
	# sair da estrada para a encosta: não deixa
	var c: Vector2 = Bairro.ajustar_morro(Vector2(-200.0, -150.0))
	assert_true(float(Bairro.estrada_perto(c.x, c.y)[0]) <= Bairro.ESTRADA_LARGURA * 0.5 + 0.8, "na encosta não se anda")
	raiz.free()
