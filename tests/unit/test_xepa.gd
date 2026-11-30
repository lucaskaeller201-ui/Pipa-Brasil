extends "res://tests/test_case.gd"
## D-119: xepa andando pelo mapa. Pegar a avoada caída com a mão (estoque),
## amarrar a linha de uma avoada na sua linha (voa junto) e agarrar a linha de
## uma avoada quando você está sem pipa (ela vira a sua). Só muda o estado do
## jogo; a física continua a mesma.

const DT := 1.0 / 120.0
const Estilos := preload("res://game/views/estilos_pipa.gd")


## A pipa do bot 1 é cortada e vira avoada (como depois de um corte).
func _avoada(modo: FreeMode) -> Flyer:
	var av: Flyer = modo.players[1]["flyer"]
	av.cut_line(2)
	av.tag = -1
	modo.players[1]["flyer"] = null
	modo.players[1]["respawn"] = 99.0
	return av


func test_xepa_pipa_caida_vai_para_o_estoque() -> void:
	var modo := FreeMode.new(1, 3, false)
	var av := _avoada(modo)
	var base: Vector3 = modo.players[0]["base"]
	var mao := base + Vector3(0.0, 1.15, 0.0)
	assert_eq(modo.xepar(mao), "", "longe não pega")
	av.kite.reset_pose(base + Vector3(0.6, 0.1, 0.5), Quaternion.IDENTITY)
	assert_eq(modo.xepar(mao), "xepa", "perto pega")
	assert_true(av.captured)
	assert_eq(int(modo.players[0]["stock"]), 1, "foi para o estoque")
	assert_eq(modo.xepar(mao), "", "não conta duas vezes")
	for i in 60:
		modo.update(DT)
	assert_true(not modo.world.flyers.has(av), "saiu do mapa (guardada)")
	assert_true(modo.world.is_finite_state())


func test_amarra_a_linha_da_avoada_na_sua_e_voa_junto() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 240:
		modo.update(DT)
	var eu := modo.you()
	var av := _avoada(modo)
	# a mão alcança a linha da avoada (sem teletransportar nada)
	var mao := av.trailing_line.pos[2] + Vector3(0.3, 0.0, 0.0)
	assert_eq(modo.xepar(mao), "amarrou")
	assert_true(av.caught_by == eu, "presa na sua linha")
	for i in 360:
		modo.update(DT)
	assert_true(modo.world.is_finite_state(), "física estável")
	assert_true(modo.world.flyers.has(av), "continua no ar com você")
	assert_true(not eu.cut, "a sua linha não foi cortada")


func test_sem_pipa_agarra_a_linha_e_a_avoada_vira_sua() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 240:
		modo.update(DT)
	# a SUA linha rompe perto da mão; você fica sem pipa, e a ponta solta da
	# linha da avoada passa do seu lado
	var av := modo.you()
	av.cut_line(0)
	av.tag = -1
	modo.players[0]["flyer"] = null
	modo.you_on_hand = true
	var tl := av.trailing_line
	var mao := tl.pos[0].lerp(av.pilot.hand_position, 0.3)
	print("      [xepa] ponta solta a %.2f m da mão" % tl.pos[0].distance_to(av.pilot.hand_position))
	assert_eq(modo.xepar(mao), "segurou", "segura a linha da avoada no alto")
	assert_true(modo.you() == av, "segurando, você já comanda a pipa (D-137)")
	assert_false((modo.linha_na_mao as Dictionary).is_empty(), "ainda falta o nó")
	# comandos de sempre: puxar e desbicar com a linha da avoada na mão
	av.input.haul_speed = 2.0
	for i in 120:
		modo.update(DT)
	av.input.clear()
	assert_true(av.line.pos[0].distance_to(av.hand_position) < 0.05, "a ponta fica na mão")
	# D-139: mandando linha, para quando acaba a linha da avoada
	var maximo := float(modo.linha_na_mao["max"])
	for i in 600:
		av.input.haul_speed = -4.0
		modo.update(DT)
	av.input.clear()
	print("      [xepa] linha da avoada: %.1f m (máximo %.1f m)" % [av.line.rest_total(), maximo])
	assert_true(av.line.rest_total() <= maximo + 0.3, "não manda mais linha do que a avoada tinha")
	assert_true(modo.amarrar_na_linha(), "deu o nó")
	assert_true(modo.you() == av, "agora é a sua pipa")
	assert_true(not av.cut and av.line != null and av.trailing_line == null)
	assert_eq(av.tag, 0)
	assert_true(not modo.you_on_hand)
	assert_true(av.line.inv_mass[0] == 0.0, "linha presa na mão")
	for i in 600:
		modo.update(DT)
	assert_true(modo.world.is_finite_state(), "física estável")
	assert_true(av.line.pos[0].distance_to(av.hand_position) < 0.05, "a linha segue na mão")
	print("      [xepa] pegou pela linha: pipa a %.1f m de altura, linha %.1f m" % [av.kite.position.y, av.line_length()])


## D-121: pipa "sem rabiola" (0 m): o estabilizador da física não aparece e
## não enrosca; as outras continuam com rabiola de verdade.
func test_pipa_sem_rabiola_nao_mostra_nem_enrosca() -> void:
	var sem := -1
	var com := -1
	for i in Estilos.ESTILOS.size():
		var r := int(Estilos.ESTILOS[i]["rabiola"])
		if r == 0 and sem < 0:
			sem = i
		if r > 0 and com < 0:
			com = i
	assert_true(sem >= 0 and com >= 0)
	assert_true(FreeMode.kite_for(sem).tail_hidden, "sem rabiola: escondida")
	assert_false(FreeMode.kite_for(com).tail_hidden, "com rabiola: aparece")
	var w := SimWorld.new()
	var f := w.add_flyer(FreeMode.kite_for(sem), Vector3.ZERO, 20.0)
	assert_not_null(f.tail, "a física continua com o estabilizador")
	assert_false(f.chains().has(f.tail), "não enrosca")
	var g := w.add_flyer(FreeMode.kite_for(com), Vector3(10, 0, 0), 20.0)
	assert_true(g.chains().has(g.tail))
