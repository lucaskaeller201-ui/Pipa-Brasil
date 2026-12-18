extends "res://tests/test_case.gd"
## D-259: o relô como no Manda Busca. Ganha quem corre mais linha esticada;
## linha parada ou frouxa perde; a largada vence linha segurada mas perde
## para a puxada forte; o Mestre do céu reage em tempo de gente.
const DT := 1.0 / 120.0
var _tempos: Array = []

func _duelo(semente: int, hab: float, jeito: String, reage := 0.35) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0 + rng.randf_range(-1, 1), -65.0, true, 3.0)
	var modo := FreeMode.new(1, semente + 1, false)
	modo.world = w
	var pb := {"hab": hab}
	var t := 0.0
	var t_laco := -1.0
	var t_laco0 := -1.0
	var toque := -10.0
	var lado := 1.0
	while not a.cut and not b.cut and t < 15.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
		if lac and t_laco < 0.0:
			t_laco = t
			if t_laco0 < 0.0:
				t_laco0 = t
		elif not lac:
			t_laco = -1.0
		var v := 0.0
		var tenteia := false
		if jeito == "puxa_sempre":
			v = 5.0
		if lac and t - t_laco > reage:
			var dt_l := t - t_laco - reage
			match jeito:
				"manda":
					v = -4.0
					tenteia = true
				"puxa":
					v = 5.0
				"parado":
					v = 0.0
				"frouxo":
					v = -1.2
				"tenteia":
					tenteia = true
				"puxa_sempre":
					v = 5.0
				"alterna":
					tenteia = fmod(dt_l, 1.4) >= 0.8
					v = -4.0 if tenteia else 5.0
		if v > 0.0 and a.line_length() < 12.0:
			v = -4.0
		a.input.haul_speed = v
		if tenteia and t - toque > 0.4:
			toque = t
			lado = -lado
			a.input.kick_side = lado
			a.input.kick_spin = 0.0
			a.input.kick_scale = 1.0
			a.input.kick_base_shift = 0.0
			a.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		if lac:
			modo._relo_do_bot(pb, b, "equilibrado", DT)
		else:
			b.input.haul_speed = 0.0
			pb["relo_t"] = -1.0
		w.step(DT)
		t += DT
	if a.cut or b.cut:
		_tempos.append(t - t_laco0)
	return "jogador" if b.cut else ("bot" if a.cut else "ninguém")


func _placar(hab: float, jeito: String, n := 6) -> Dictionary:
	var r := {"jogador": 0, "bot": 0, "ninguém": 0}
	for s in n:
		r[_duelo(s, hab, jeito)] += 1
	var tm := 0.0
	for x in _tempos:
		tm += x
	_tempos.clear()
	print("      [D-259 %s] mão %.0f: jogador %d · bot %d · nada %d (%.1f s)" % [jeito, hab, r["jogador"], r["bot"], r["ninguém"], tm / maxf(1.0, r["jogador"] + r["bot"])])
	return r


func test_linha_parada_ou_frouxa_perde_do_mestre() -> void:
	# D-281: parado, o Mestre puxa e o toque fica num ponto só da sua linha;
	# frouxo (dando linha devagar) o cruzamento vai junto com a sua linha.
	# Com a regra nova, um ou outro relô às vezes escapa (o vento mexe).
	var r0 := _placar(1.0, "parado")
	assert_true(int(r0["bot"]) >= 4 and int(r0["jogador"]) <= 1, "parado contra o Mestre do céu perde (%d × %d)" % [int(r0["jogador"]), int(r0["bot"])])
	# D-285: dando linha devagar, a linha corre pelo cruzamento e às vezes
	# leva a melhor (é a física da linha renovada); o Mestre ainda ganha uma
	# parte. Antes (D-281) o frouxo empatava ou perdia.
	var r1 := _placar(1.0, "frouxo")
	assert_true(int(r1["bot"]) >= 2, "frouxo não ganha sempre do Mestre do céu (%d × %d)" % [int(r1["jogador"]), int(r1["bot"])])


func test_largada_sozinha_nao_ganha_e_perde_para_a_puxada_do_mestre() -> void:
	# D-281 (Manda Busca): só descarregar leva o cruzamento junto com a sua
	# linha (o toque num ponto só dela): não ganha nem do fraco que puxa.
	# Antes (D-259) a largada cortava o Pipeiro de rua.
	var r0 := _placar(0.0, "manda")
	assert_true(int(r0["jogador"]) <= int(r0["bot"]), "só descarregar não ganha do Pipeiro de rua que puxa (%d × %d)" % [int(r0["jogador"]), int(r0["bot"])])
	var r1 := _placar(1.0, "manda")
	assert_true(int(r1["bot"]) >= 4, "o Mestre puxa forte e a largada perde (%d × %d)" % [int(r1["jogador"]), int(r1["bot"])])


func test_reagir_puxando_e_disputado_com_o_mestre() -> void:
	var r := _placar(1.0, "alterna")
	assert_true(int(r["jogador"]) >= 2 and int(r["bot"]) >= 1, "puxando e soltando contra o Mestre é disputado (%d × %d)" % [int(r["jogador"]), int(r["bot"])])


func test_largada_nao_vale_contra_puxada_forte() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, 0.0), 35.0, 56.0, -65.0, true, 3.0)
	a.kite.lunge = 1.0   # A com largada
	b.input.haul_speed = 0.0
	assert_eq(w.combat._largada_contra(a, b), 2.0, "contra linha segurada, a largada vale")
	b.input.haul_speed = 6.0
	assert_eq(w.combat._largada_contra(a, b), 1.0, "contra puxada forte, não vale")


func test_linha_frouxa_conta_como_frouxa() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	for i in 240:
		w.step(DT)
	var esticada := w.combat._frouxa(a)
	a.tension = 0.0
	a.tension_memo = 0.0
	var frouxa := w.combat._frouxa(a)
	print("      [D-259 frouxa] esticada %.2f · sem pressão %.2f" % [esticada, frouxa])
	assert_true(esticada < 0.2, "voando normal, a linha está esticada")
	assert_true(frouxa > 0.9, "sem pressão nenhuma, está frouxa")
