extends "res://tests/test_case.gd"
## D-185: bots profissionais no relô (mão inteira: puxa a 6 m/s e descarrega
## a 4 m/s, os mesmos limites do jogador). D-186: no Campo os bots ficam no
## gramado e, sem pipa no alto, correm atrás das avoadas.

const DT := 1.0 / 120.0
const Bairro := preload("res://game/world/bairro.gd")


## O jogador (gente: reage ~0,3 s depois do encosto) briga só puxando a 6 m/s
## ou só descarregando: o bot profissional ganha a maioria.
func _duelo(semente: int, v_jog: float, reage := 0.3) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0 + rng.randf_range(-1, 1), -65.0, true, 3.0)
	var modo := FreeMode.new(1, semente + 1, false)
	modo.world = w
	var pb := {}
	var t := 0.0
	var t_laco := -1.0
	while not a.cut and not b.cut and t < 15.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
		if lac and t_laco < 0.0:
			t_laco = t
		elif not lac:
			t_laco = -1.0
		var v := v_jog
		if v > 0.0 and a.line_length() < 12.0:
			v = -4.0
		a.input.haul_speed = v if lac and t - t_laco > reage else 0.0
		if lac:
			modo._relo_do_bot(pb, b, "equilibrado", DT)
		else:
			b.input.haul_speed = 0.0
			pb["relo_t"] = -1.0
		w.step(DT)
		t += DT
	return "jogador" if b.cut else ("bot" if a.cut else "ninguém")


func test_bot_profissional_no_relo() -> void:
	# D-259 (relô como no Manda Busca): o profissional reage em tempo de gente
	# e puxar forte com a linha esticada (aqui, por baixo da linha dele) vence;
	# só dar linha perde para ele, e ele nunca perde de quem só dá linha.
	var puxa := {"jogador": 0, "bot": 0, "ninguém": 0}
	var solta := {"jogador": 0, "bot": 0, "ninguém": 0}
	for s in 8:
		puxa[_duelo(s, 6.0)] += 1
		solta[_duelo(s, -4.0)] += 1
	print("      [bot pro] 8 relôs puxando a 6 m/s: bot %d · jogador %d · nada %d" % [puxa["bot"], puxa["jogador"], puxa["ninguém"]])
	print("      [bot pro] 8 relôs só dando linha a 4 m/s: bot %d · jogador %d · nada %d" % [solta["bot"], solta["jogador"], solta["ninguém"]])
	# D-281: com os dois puxando, ganha quem deixa o toque parado na linha do
	# outro (a direção da puxada), não mais o "por baixo" da D-259: é disputado
	assert_true(puxa["jogador"] >= 1 and puxa["bot"] >= 1, "puxando forte contra o profissional é disputado (%d × %d)" % [puxa["jogador"], puxa["bot"]])
	# D-281: dando linha, o toque fica num ponto só da sua linha: quase nunca
	# corta (o vento às vezes ajuda)
	assert_true(solta["jogador"] <= 1, "só dando linha quase nunca corta o profissional (%d)" % solta["jogador"])


func test_bot_usa_os_limites_do_jogador() -> void:
	assert_true(FreeMode.RELO_PUXA_V <= Pilot.HAUL_MAX_SPEED, "puxa no máximo o que o jogador puxa")
	assert_true(FreeMode.RELO_SOLTA_V <= 4.0, "dá linha no máximo o que o jogador dá (4 m/s)")


func test_no_campo_bots_no_gramado() -> void:
	Bairro.no_campo = true
	var c: Vector3 = Bairro.CAMPO_CENTRO
	var meia: Vector2 = Bairro.CAMPO_TAM * 0.5
	for i in range(1, 20):
		var b: Vector3 = Bairro.base_pipeiro(i)
		assert_near(b.y, 0.0, 0.01, "bot %d no chão" % i)
		assert_true(absf(b.x - c.x) < meia.x and absf(b.z - c.z) < meia.y, "bot %d dentro do campo %s" % [i, b])
		assert_true(Vector2(b.x - Bairro.LOJA_POS.x, b.z - Bairro.LOJA_POS.z).length() > 4.0, "longe da lojinha")
	assert_true(Bairro.base_pipeiro(0).y > 3.0, "você continua na sua laje")
	Bairro.no_campo = false
	assert_true(Bairro.base_pipeiro(1).y > 3.0, "nos outros mapas, os bots nas lajes")


func test_bot_sem_pipa_corre_e_pega_a_avoada() -> void:
	Bairro.no_campo = true
	var modo := FreeMode.new(1, 3, false)
	var p: Dictionary = modo.players[1]
	var bf: Flyer = p["flyer"]
	modo.world.remove_flyer(bf)
	p["flyer"] = null
	p["respawn"] = 3.0
	var inicio: Vector3 = p["base"]
	# uma avoada caindo no gramado, a uns 20 m do bot
	var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), inicio + Vector3(8.0, 0.0, 10.0), 12.0)
	av.cut = true
	av.tag = -1
	var pegou := false
	var andou := 0.0
	for k in int(25.0 / DT):
		modo.update(DT)
		andou = maxf(andou, ((p["base"] as Vector3) - inicio).length())
		if int(p["catches"]) > 0:
			pegou = true
			break
	print("      [corrida] o bot andou %.1f m e %s" % [andou, "pegou a avoada" if pegou else "não pegou"])
	assert_true(andou > 3.0, "correu atrás")
	assert_true(pegou, "pegou a avoada (estoque %d)" % int(p["stock"]))
	assert_true(((p["base"] as Vector3) - inicio).length() < 60.0, "sem teletransporte")
	Bairro.no_campo = false
