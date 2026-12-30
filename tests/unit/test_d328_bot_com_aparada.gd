extends "res://tests/test_case.gd"
## D-328: o bot com uma avoada no aparo traz ela sem afundar a pipa no chão
## (antes recolhia com o bico de lado e mergulhava).

const DT := 1.0 / 60.0


func _medir(sem_correcao: bool) -> Dictionary:
	var m := FreeMode.new(3, 13, false)   # D-356: na 11 os bots já se cortavam antes dos 25 s
	for i in roundi(25.0 / DT):
		m.update(DT)
	var bot: Flyer = m.players[1]["flyer"]
	var vit: Flyer = m.players[2]["flyer"]
	if bot == null or vit == null or bot.cut or vit.cut:
		return {}
	# a pipa do 2 é cortada e fica enroscada na linha do 1 (aparada)
	vit.cut_line(2)
	vit.tag = -1
	m.players[2]["flyer"] = null
	m.players[2]["respawn"] = 999.0
	var idx := mini(bot.line.size() / 2, bot.line.size() - 2)
	var cidx := mini(3, vit.trailing_line.size() - 1)
	m.world.combat.links.append({"avoada": vit, "chain": vit.trailing_line, "idx": cidx,
		"catcher": bot, "cchain": bot.line, "m": float(idx) / float(bot.line.size() - 1), "captured": false, "forca": 1.0,
		"fisico": true, "voltas": 1.0, "angs": [INF, INF], "contato": 0.0, "puxa": 0.0, "aperto": 0.0, "anel": 0.5})
	vit.caught_by = bot
	bot.holding += 1
	(m.players[1]["bot"] as BotPilot).manda_busca_antigo = sem_correcao
	var chao := 0.0
	var el_min := 90.0
	for i in roundi(30.0 / DT):
		m.update(DT)
		if bot.cut or not m.world.flyers.has(bot):
			break
		if bot.kite_on_ground:
			chao += DT
		var d := bot.kite.position - bot.hand_position
		if d.length() > 3.0:
			el_min = minf(el_min, rad_to_deg(asin(clampf(d.y / d.length(), -1.0, 1.0))))
		if bot.holding <= 0:
			break
	return {"chao": chao, "el": el_min}


func test_bot_traz_a_aparada_sem_afundar() -> void:
	var antes := _medir(true)
	var agora := _medir(false)
	assert_false(agora.is_empty(), "o bot estava no alto com a outra pipa")
	if agora.is_empty():
		return
	print("      [bot com aparada] no chão: %.1f s antes, %.1f s agora; elevação mínima %.0f° antes, %.0f° agora" % [float(antes.get("chao", 0.0)), float(agora["chao"]), float(antes.get("el", 0.0)), float(agora["el"])])
	assert_true(float(agora["chao"]) < 0.5, "a pipa do bot não afunda no chão")
	assert_true(float(agora["el"]) > 12.0, "e não desce até rente ao chão")


## Partidas de verdade (6 bots, vento do jogo, 3 sementes): enquanto algum bot
## traz uma avoada no aparo, a pipa dele quase não vai ao chão nem fica rente.
## Medido antes da D-328 (300 s): 8-26% do tempo no chão, 18-32% rente.
## D-329: uma partida só mudava demais de uma versão para outra (às vezes nem
## tinha aparo); agora soma três.
func test_partida_bots_trazem_sem_afundar() -> void:
	var com := 0.0
	var chao := 0.0
	var baixo := 0.0
	for semente in [21, 5, 33]:
		var m := FreeMode.new(6, semente, true)
		m.vento_do_jogo()
		m.rabiola_bots = 16
		for passo in roundi(150.0 / DT):
			m.update(DT)
			for i in range(1, m.players.size()):
				var f: Flyer = m.players[i]["flyer"]
				if f == null or f.cut or f.holding <= 0:
					continue
				com += DT
				if f.kite_on_ground:
					chao += DT
				var d := f.kite.position - f.hand_position
				if d.length() > 3.0 and d.y / d.length() < sin(deg_to_rad(12.0)):
					baixo += DT
	print("      [partidas] com avoada no aparo %.0f s; no chão %.1f s (%.0f%%); rente %.1f s (%.0f%%)" % [com, chao, 100.0 * chao / maxf(com, 1.0), baixo, 100.0 * baixo / maxf(com, 1.0)])
	assert_true(com > 30.0, "os bots pegaram avoadas no aparo")
	assert_true(chao < 0.08 * com, "pipa do bot quase nunca afunda no chão trazendo a avoada")
	# rente conta também a avoada que enroscou na linha com a pipa já baixa
	assert_true(baixo < 0.4 * com, "e fica pouco rente ao chão")


## D-328: a linha de quem avoou não fica branca: os pedaços levam a marca
## (a cor) da linha de onde saíram, mesmo cortados de novo.
func test_pedacos_da_linha_mantem_a_cor() -> void:
	var w := SimWorld.new()
	var f := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(0.0, 1.5, 0.0), 40.0)
	var cor := Color(0.9, 0.1, 0.6)
	f.line.marca = cor
	f.cut_line(f.line.size() / 2)
	assert_eq(f.trailing_line.marca, cor, "a linha que vai com a avoada tem a cor do dono")
	var resto := f.trailing_line.split(f.trailing_line.size() / 2)
	assert_eq(resto.marca, cor, "o pedaço que cai também")
	var fio := w.add_fixed_line(Vector3(-5, 6, 0), Vector3(5, 6, 0))
	assert_null(fio.marca, "fio de poste sem dono continua com a cor de sempre")
