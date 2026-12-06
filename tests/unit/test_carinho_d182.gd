extends "res://tests/test_case.gd"
## D-182: fazer carinho de verdade: o pipeiro se abaixa, a mão vai até a
## cabeça do cachorro e passa para a frente e para trás; depois levanta.

const Pessoa := preload("res://game/world/pessoa.gd")


func test_boneco_agacha_e_a_mao_chega_embaixo() -> void:
	var p: Node3D = Pessoa.new()
	tree.root.add_child(p)
	p.call("construir_pessoa", 0, true, Color.RED)
	var alvo := Vector3(0.15, 0.55, -0.55)
	p.set("agachar", 1.0)
	for k in 30:
		p.call("atualizar", alvo, Vector3(0.0, 0.5, -1.0), 0.0, 1.0 / 60.0)
	var modelo: Node3D = p.get("_modelo")
	assert_near(modelo.position.y, -0.48, 0.01, "o quadril desceu")
	var esq: Skeleton3D = p.get("_esq")
	var b: int = (p.get("_ossos") as Dictionary)["mao_d"]
	var mao: Vector3 = esq.global_transform * (p.call("_global", b) as Transform3D).origin
	assert_true(mao.distance_to(alvo) < 0.15, "a mão chega na cabeça do cachorro (%.2f m)" % mao.distance_to(alvo))
	for lado in ["d", "e"]:
		var pe: int = (p.get("_ossos") as Dictionary)["pe_" + lado]
		var y_pe: float = (esq.global_transform * (p.call("_global", pe) as Transform3D).origin).y
		assert_true(y_pe < 0.2, "o pé %s fica no chão (%.2f)" % [lado, y_pe])
	p.set("agachar", 0.0)
	for k in 5:
		p.call("atualizar", alvo, Vector3(0.0, 0.5, -1.0), 0.0, 1.0 / 60.0)
	assert_true(modelo.position.y > -0.1, "levantou")
	p.free()


func test_carinho_abaixa_a_camera_e_leva_a_mao() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var tr: Node = raiz.get("_trafego")
	var cao: Node3D = tr.get_node("CachorroDaLaje")
	var perto := cao.global_position + Vector3(0.0, 0.0, 0.9)

	(raiz.get("modo") as FreeMode).players[0]["base"] = perto
	for k in 3:
		raiz.call("_process", 1.0 / 60.0)
	var olho_em_pe: float = (raiz.get("_camera") as Camera3D).global_position.y
	raiz.set("_cao_perto", cao)
	raiz.call("_fazer_carinho")
	assert_true(raiz.call("_carinho_ativo"), "começou o carinho")
	var menor := 99.0
	var mao_perto := 99.0
	for k in 90:
		raiz.call("_process", 1.0 / 60.0)
		var cam: Camera3D = raiz.get("_camera")
		menor = minf(menor, cam.global_position.y)
		if float(raiz.call("_carinho_mao_k")) > 0.99:
			mao_perto = minf(mao_perto, (raiz.call("_mao_carinho") as Vector3).distance_to(raiz.call("_cabeca_do_cao")))
	assert_true(menor < olho_em_pe - 0.5, "abaixou (%.2f → %.2f m)" % [olho_em_pe, menor])
	assert_true(mao_perto < 0.25, "a mão fica em cima da cabeça (%.2f m)" % mao_perto)
	var corpo: Node3D = (raiz.get("_corpos") as Array)[0]
	assert_true(float(corpo.get("agachar")) > 0.9, "o corpo agachado")
	for k in 120:
		raiz.call("_process", 1.0 / 60.0)
	assert_false(raiz.call("_carinho_ativo"), "terminou e levantou")
	assert_near(float(corpo.get("agachar")), 0.0, 0.01, "de pé de novo")
	raiz.queue_free()
