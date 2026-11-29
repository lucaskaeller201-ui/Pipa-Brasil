extends "res://tests/test_case.gd"
## D-119: xepa andando pelo mapa. Pegar a avoada caída com a mão (estoque),
## amarrar a linha de uma avoada na sua linha (voa junto) e agarrar a linha de
## uma avoada quando você está sem pipa (ela vira a sua). Só muda o estado do
## jogo; a física continua a mesma.

const DT := 1.0 / 120.0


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
	var mao := eu.pilot.hand_position
	av.trailing_line.pos[1] = mao + Vector3(0.2, 0.0, 0.0)
	av.trailing_line.prev[1] = av.trailing_line.pos[1]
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
	var av := _avoada(modo)
	modo.put_you_on_hand()
	var base: Vector3 = modo.players[0]["base"]
	var mao := base + Vector3(0.0, 1.15, 0.0)
	var tl := av.trailing_line
	tl.pos[1] = mao + Vector3(0.0, 0.3, 0.0)
	tl.prev[1] = tl.pos[1]
	assert_eq(modo.xepar(mao), "pegou")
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
