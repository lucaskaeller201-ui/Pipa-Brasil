extends "res://tests/test_case.gd"
## D-177: bots bons no relô. Com os mesmos comandos do jogador, o bot sente o
## encosto, reage rápido e briga (puxa para dar pressão, descarrega de uma vez
## e tenteia enquanto a linha corre). Um jogador que só descarrega ou só puxa
## não ganha sempre (antes ganhava 14 de 16).

const DT := 1.0 / 120.0


func _duelo(semente: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0 + rng.randf_range(-1, 1), -65.0, true, 3.0)
	var modo := FreeMode.new(1, semente + 1, false)
	modo.world = w   # só para o relô do bot usar o tempo deste mundo
	var pb := {}
	var a_v := -3.0 if semente % 2 == 0 else 3.0   # o "jogador": só descarrega ou só puxa
	var t := 0.0
	while not a.cut and not b.cut and t < 15.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
		a.input.haul_speed = a_v if lac and t > 0.3 else 0.0
		if lac:
			modo._relo_do_bot(pb, b, "equilibrado", DT)
		else:
			b.input.haul_speed = 0.0
			pb["relo_t"] = -1.0
		w.step(DT)
		t += DT
	return "jogador" if b.cut else ("bot" if a.cut else "ninguém")


func test_bot_briga_no_relo() -> void:
	var res := {"jogador": 0, "bot": 0, "ninguém": 0}
	for s in 8:
		res[_duelo(s)] += 1
	print("      [relô] em 8 duelos: jogador %d · bot %d · ninguém %d" % [res["jogador"], res["bot"], res["ninguém"]])
	assert_true(res["bot"] >= 2, "o bot ganha relô de quem só descarrega ou só puxa")
	# D-192: com o relô "esquentando", contra este jogador (±3 m/s) o bot não perde;
	# que dá para ganhar dele está em test_bots_d185 (jogador rápido puxando)
	assert_eq(res["jogador"] + res["bot"] + res["ninguém"], 8, "todos os duelos rodaram")


func test_bots_com_linha_boa_e_sem_facil() -> void:
	var modo := FreeMode.new(9, 3, false)
	for i in range(1, modo.players.size()):
		var p: Dictionary = modo.players[i]
		var l: Dictionary = FreeMode.Estilos.LINHAS[int(p["linha"])]
		assert_true(float(l["resistencia"]) >= 1.0, "bot %d com linha boa" % i)
		var bot: BotPilot = p["bot"]
		assert_true(bot.difficulty.level != BotDifficulty.Level.FACIL, "nenhum bot fácil")
