extends "res://tests/test_case.gd"
## D-361: enrolar a rabiola só com a rabiola que sobrou (decepada: nada; um
## pedaço: rápido, com o tamanho certo) e MÃOS LIVRES (guardar a pipa e a
## carretilha).

const Livre := preload("res://game/match/livre.gd")


func _flyer_com_rabiola() -> Flyer:
	var m := FreeMode.new(1, 361, false)
	for i in 120:
		m.update(1.0 / 60.0)
	return m.players[1]["flyer"]


func test_rabiola_inteira_pedaco_e_decepada() -> void:
	var fl := _flyer_com_rabiola()
	var inteira := fl.kite.definition.tail_length
	var t0 := Livre.rab_tamanho(fl)
	print("      [rabiola] inteira: %.1f m de %.1f, enrola em %.2f s" % [t0[0], inteira, t0[1]])
	assert_near(float(t0[0]), inteira, inteira * 0.1, "inteira: o comprimento de verdade")
	assert_near(float(t0[1]), Livre.ENROLAR, 0.25, "inteira: o tempo de sempre")
	# fatiada no meio: sobra metade (o pedaço que cai sai da rabiola)
	var n := fl.tail.size()
	var cai := fl.tail.split(n / 2)
	assert_not_null(cai)
	var t1 := Livre.rab_tamanho(fl)
	print("      [rabiola] pedaço: %.1f m, enrola em %.2f s" % [t1[0], t1[1]])
	assert_true(float(t1[0]) < inteira * 0.7 and float(t1[0]) > inteira * 0.3, "metade da rabiola")
	assert_true(float(t1[1]) < Livre.ENROLAR * 0.75, "o pedaço enrola mais rápido")
	# decepada rente à pipa: sobra só o nó
	var cai2 := fl.tail.split(0)
	assert_not_null(cai2)
	var t2 := Livre.rab_tamanho(fl)
	print("      [rabiola] decepada: %.2f m (%d pontos), enrola em %.2f s" % [t2[0], fl.tail.size(), t2[1]])
	assert_eq(float(t2[0]), 0.0, "sem rabiola, nada para enrolar")


func test_maos_livres() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	raiz.call("_process", 1.0 / 30.0)
	var modo: FreeMode = raiz.get("modo")
	assert_true(modo.you_on_hand, "começa com a pipa na mão")
	assert_true(bool(raiz.call("_carregando_pipa")), "carregando a pipa")
	raiz.call("_atualizar_maos_livres")
	var bt: Button = raiz.get("_botao_maos")
	assert_not_null(bt)
	assert_true(bt.visible, "o botão MÃOS LIVRES aparece")
	raiz.call("_alternar_maos_livres")
	raiz.call("_atualizar_maos_livres")
	assert_true(bool(raiz.get("_maos_livres")))
	assert_false(bool(raiz.call("_carregando_pipa")), "mãos vazias: não carrega a pipa")
	assert_eq(bt.text, "PEGAR\nA PIPA")
	raiz.call("_alternar_maos_livres")
	assert_false(bool(raiz.get("_maos_livres")), "pega de volta")
	raiz.call("_alternar_maos_livres")
	raiz.call("_apertou_alto")
	assert_false(bool(raiz.get("_maos_livres")), "Colocar no Alto pega a pipa de volta")
	tree.root.remove_child(raiz)
	raiz.queue_free()
