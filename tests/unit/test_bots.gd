extends "res://tests/test_case.gd"
## D-124: quantidade de bots (1 a 19, sem reiniciar) e bots que participam
## (andam pelo céu, sobem e descem, vão atrás das pipas), com os mesmos
## comandos do jogador.

const DT := 1.0 / 60.0


func test_entra_e_sai_bot_nos_limites() -> void:
	var modo := FreeMode.new(4, 3, false)
	assert_eq(modo.bot_count(), 4)
	var n := 0
	while modo.add_bot():
		n += 1
		modo.update(DT)
	print("      [bots] entraram %d: agora %d bots" % [n, modo.bot_count()])
	assert_eq(modo.bot_count(), FreeMode.BOTS_MAX, "no máximo 19")
	assert_false(modo.add_bot(), "não passa de 19")
	for k in 120:
		modo.update(DT)
	assert_true(modo.world.is_finite_state())
	while modo.remove_bot():
		modo.update(DT)
	assert_eq(modo.bot_count(), FreeMode.BOTS_MIN, "no mínimo 1")
	assert_false(modo.remove_bot(), "não fica sem bot")
	for f in modo.world.flyers:
		var fl: Flyer = f
		assert_true(fl.tag < modo.players.size(), "nenhuma pipa de bot que saiu ficou com dono")
	for k in 60:
		modo.update(DT)
	assert_true(modo.world.is_finite_state())


func test_bot_novo_fica_na_laje_dele() -> void:
	var modo := FreeMode.new(2, 3, false)
	modo.add_bot()
	var p: Dictionary = modo.players[3]
	var b: Vector3 = p["base"]
	for i in modo.players.size() - 1:
		assert_true(b.distance_to(modo.players[i]["base"]) > 10.0, "longe dos outros pipeiros")
	assert_near(b.y, 6.0, 0.01, "em cima da laje")


func test_bots_participam_e_nao_ficam_parados() -> void:
	var modo := FreeMode.new(6, 5, false)
	modo.put_you_on_hand()
	var caminho := {}
	var ultimo := {}
	var linhas := {}
	var t := 0.0
	var lacadas := 0
	while t < 70.0:
		modo.update(DT)
		t += DT
		if int(t / DT) % 30 == 0:
			for i in range(1, modo.players.size()):
				var f: Flyer = modo.players[i]["flyer"]
				if f == null or f.cut:
					continue
				if ultimo.has(i):
					caminho[i] = float(caminho.get(i, 0.0)) + (f.kite.position - (ultimo[i] as Vector3)).length()
				ultimo[i] = f.kite.position
				var l: Array = linhas.get(i, [INF, -INF])
				l[0] = minf(l[0], f.line_length())
				l[1] = maxf(l[1], f.line_length())
				linhas[i] = l
			lacadas += modo.world.combat.engagements.size()
	var parados := 0
	for i in caminho:
		var l: Array = linhas[i]
		print("      [bots] bot %d (%s): andou %.0f m no céu, linha de %.0f a %.0f m" % [i, modo.players[i]["profile"], caminho[i], l[0], l[1]])
		if float(caminho[i]) < 60.0:
			parados += 1
	print("      [bots] amostras com linhas laçadas: %d" % lacadas)
	assert_true(caminho.size() >= 4, "bots voando")
	assert_true(parados <= 1, "quase nenhum bot parado")
	assert_true(modo.world.is_finite_state())
