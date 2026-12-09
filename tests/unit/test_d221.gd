extends "res://tests/test_case.gd"
## D-221: mensagens só do que é com você; arrebentar a sua linha; pegar a
## avoada pela rabiola.

const DT := 1.0 / 60.0


func test_mensagens_so_sobre_voce() -> void:
	var modo := FreeMode.new(3, 1, false)
	var bot := String(modo.players[1]["name"])
	var outro := String(modo.players[2]["name"])
	assert_true(modo.sobre_voce("LARGADA!"), "sem rival: é sua")
	assert_true(modo.sobre_voce("Você cortou %s!" % bot), "você cortou")
	assert_true(modo.sobre_voce("%s cortou você!" % bot), "cortaram você")
	assert_true(modo.sobre_voce("%s fatiou a sua rabiola!" % bot), "a sua rabiola")
	assert_false(modo.sobre_voce("%s cortou %s!" % [bot, outro]), "entre bots: some")
	assert_false(modo.sobre_voce("%s perdeu a pipa." % bot), "do bot: some")


func test_arrebentar_a_sua_linha_vira_avoada() -> void:
	var modo := FreeMode.new(0, 3, false)
	for i in 240:
		modo.update(DT)
	var eu := modo.you()
	assert_not_null(eu)
	var cortes_antes := int(modo.players[0]["cuts"])
	assert_true(modo.arrebentar_minha(), "arrebentou")
	for i in 30:
		modo.update(DT)
	assert_true(eu.cut, "a sua pipa virou avoada")
	assert_true(eu.trailing_line != null, "foi embora com a linha dela")
	assert_eq(int(modo.players[0]["cuts"]), cortes_antes, "não conta corte")
	assert_false(modo.arrebentar_minha(), "sem pipa no alto não arrebenta de novo")
	assert_true(modo.world.is_finite_state())


func test_pegar_a_avoada_pela_rabiola() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 240:
		modo.update(DT)
	var av: Flyer = modo.players[1]["flyer"]
	av.line.last_contact = null
	av.line.add_wear(av.line.size() / 2, 0.5, av.line.strength * 3.0)
	for i in 10:
		modo.update(DT)
	assert_true(av.cut, "virou avoada")
	av.tag = -1
	var estoque := int(modo.players[0]["stock"])
	var mao := av.tail.pos[av.tail.size() - 1]
	assert_eq(modo.xepar(mao), "rabiola", "pegou pela rabiola")
	var t := 0.0
	while t < 20.0 and modo.world.flyers.has(av):
		modo.update(DT)
		modo.xepar(mao)
		t += DT
	print("      [rabiola] trouxe a pipa pela rabiola em %.1f s" % t)
	assert_false(modo.world.flyers.has(av), "a pipa chegou e saiu do céu")
	assert_eq(int(modo.players[0]["stock"]), estoque + 1, "foi para o estoque")
	assert_true(modo.world.is_finite_state())
