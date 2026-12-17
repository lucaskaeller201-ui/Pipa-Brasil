extends "res://tests/test_case.gd"
## D-256: quem entra no cruzamento com a linha correndo (puxando rápido) tem a
## iniciativa no começo do relô. Antes o bot, reagindo em 0,1 s, empatava a
## velocidade e o aquecimento do relô (D-192) apagava o começo: entrando
## puxando rápido o jogador perdia sempre do Mestre do céu (0 de 6).
const DT := 1.0 / 120.0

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
	var sa := 0.0
	var sb := 0.0
	var n := 0
	var ta := 0.0
	var tb := 0.0
	var ultimo := {}
	while not a.cut and not b.cut and t < 15.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
				ultimo = e
		if lac and t_laco < 0.0:
			t_laco = t
		elif not lac:
			t_laco = -1.0
		var v := 0.0
		match jeito:
			"puxa_sempre":
				v = 5.0
			"puxa4":
				v = 4.0
			"puxa":
				if lac and t - t_laco > reage: v = 5.0
		if v > 0.0 and a.line_length() < 12.0:
			v = -4.0
		a.input.haul_speed = v
		if lac:
			modo._relo_do_bot(pb, b, "equilibrado", DT)
			sa += a.line_rate
			sb += b.line_rate
			ta += a.tension
			tb += b.tension
			n += 1
		else:
			b.input.haul_speed = 0.0
			pb["relo_t"] = -1.0
		w.step(DT)
		t += DT
	var r := "jogador" if b.cut else ("bot" if a.cut else "nada")
	if n > 0:
		var sa_e := 1.0 if ultimo.get("a") == a else 0.0
		if OS.get_environment("DIAG") != "": print("   s%d %s t=%.1f  corre jog %.2f bot %.2f  T jog %.1f bot %.1f  serra a %.2f b %.2f wa %.2f wb %.2f (a é jog? %d) idade %.1f" % [semente, r, t, sa / n, sb / n, ta / n, tb / n, float(ultimo.get("serra_a", 0)), float(ultimo.get("serra_b", 0)), float(ultimo.get("wa", 0)), float(ultimo.get("wb", 0)), int(sa_e), float(ultimo.get("idade", 0))])
	return r

func _placar(hab: float, jeito: String, n := 6) -> Dictionary:
	var r := {"jogador": 0, "bot": 0, "nada": 0}
	for s in n:
		r[_duelo(s, hab, jeito)] += 1
	print("      [D-256 %s] bot com mão %.1f: jogador %d · bot %d · nada %d" % [jeito, hab, r["jogador"], r["bot"], r["nada"]])
	return r


func test_entrando_puxando_rapido_corta_ate_o_mestre() -> void:
	var r := _placar(1.0, "puxa_sempre")
	assert_true(int(r["jogador"]) >= 4, "entrando puxando a 5 m/s corta o Mestre do céu na maioria (%d de 6)" % int(r["jogador"]))
	var r0 := _placar(0.0, "puxa_sempre")
	assert_true(int(r0["bot"]) == 0, "e nunca perde do Pipeiro de rua")


func test_puxada_mais_lenta_tambem_leva_vantagem() -> void:
	# D-259: com o Mestre reagindo em tempo de gente (0,25 s ou mais), quem
	# entra com a linha esticada correndo, mesmo a 4 m/s, sai na frente
	var r := _placar(1.0, "puxa4")
	assert_true(int(r["jogador"]) >= int(r["bot"]), "a 4 m/s, entrando correndo, contra o Mestre do céu (%d × %d)" % [int(r["jogador"]), int(r["bot"])])


func test_quem_reage_tarde_disputa_com_o_mestre() -> void:
	# D-259: antes (D-256) reagir em 0,35 s perdia sempre do Mestre, que
	# reagia em 0,08 s. D-281 (Manda Busca, "ele parado → reto"): puxar reto
	# enquanto o outro ainda está reagindo corta — a sua linha corre pelo
	# cruzamento e a dele gasta num ponto só. Reagir é o que vale.
	var r := _placar(1.0, "puxa")
	assert_true(int(r["jogador"]) >= 4, "reagir puxando reto contra o Mestre do céu ganha a maioria (%d × %d)" % [int(r["jogador"]), int(r["bot"])])
