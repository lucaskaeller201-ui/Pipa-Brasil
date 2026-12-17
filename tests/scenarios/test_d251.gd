extends "res://tests/test_case.gd"
## D-251: relô justo. A mão do bot vem do título dele (Pipeiro de rua mais
## fraco, Mestre do céu mais forte), com os mesmos comandos do jogador. Com
## o vento do jogo (10,3 m/s), quem joga como gente (reage em ~0,35 s, manda
## linha tenteando) ganha dos títulos baixos e às vezes dos altos.

const DT := 1.0 / 120.0


## jeito: "manda" (descarrega a 4 m/s tenteando), "puxa" (abraça a 5 m/s),
## "alterna" (puxa 0,8 s e descarrega 0,6 s, tenteando).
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
	var toque := -10.0
	var lado := 1.0
	while not a.cut and not b.cut and t < 15.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
		if lac and t_laco < 0.0:
			t_laco = t
		elif not lac:
			t_laco = -1.0
		var v := 0.0
		var tenteia := false
		if lac and t - t_laco > reage:
			var dt_l := t - t_laco - reage
			match jeito:
				"manda":
					v = -4.0
					tenteia = true
				"puxa":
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
	return "jogador" if b.cut else ("bot" if a.cut else "ninguém")


func _placar(hab: float, jeito: String, n := 8) -> Dictionary:
	var r := {"jogador": 0, "bot": 0, "ninguém": 0}
	for s in n:
		r[_duelo(s, hab, jeito)] += 1
	print("      [relô %s] bot com mão %.2f: jogador %d · bot %d · nada %d" % [jeito, hab, r["jogador"], r["bot"], r["ninguém"]])
	return r


func test_titulo_baixo_perde_de_quem_joga_como_gente() -> void:
	# D-281: "jogar como gente" agora é a regra do Manda Busca: puxar reto e
	# puxar/soltar. Só descarregar ("manda") deixa o toque num ponto só da
	# sua linha e perde até do fraco (a regra nova; antes a largada ganhava).
	var total_j := 0
	var total_b := 0
	for jeito in ["puxa", "alterna"]:
		var r := _placar(0.0, jeito)
		total_j += int(r["jogador"])
		total_b += int(r["bot"])
	assert_true(total_j > total_b, "o Pipeiro de rua perde mais do que ganha (%d × %d)" % [total_j, total_b])


func test_titulo_alto_ainda_e_dificil_mas_da() -> void:
	var total_j := 0
	var total_b := 0
	for jeito in ["manda", "alterna"]:
		var r := _placar(1.0, jeito)
		total_j += int(r["jogador"])
		total_b += int(r["bot"])
	assert_true(total_j >= 1, "dá para cortar até o Mestre do céu (%d)" % total_j)


func test_titulo_vem_do_nome() -> void:
	for nome in FreeMode.APELIDOS:
		var n := FreeMode.nivel_do_bot(String(nome))
		assert_true(n >= 2 and n <= 8, "título entre Pipeiro de rua e Mestre do céu")
		assert_near(FreeMode.habilidade_do_nivel(n), float(n - 2) / 6.0, 1e-6)
	var modo := FreeMode.new(3, 1, false)
	for i in range(1, modo.players.size()):
		var p: Dictionary = modo.players[i]
		assert_near(float(p["hab"]), FreeMode.habilidade_do_nivel(FreeMode.nivel_do_bot(String(p["name"]))), 1e-6, "mão do bot pelo título")


## Laça as duas pipas e força o corte da linha do bot (b) no relô; devolve
## [mundo, a, b, ponto do cruzamento na hora do corte].
func _corte_forcado(semente := 3) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0 + rng.randf_range(-1, 1), -65.0, true, 3.0)
	w.combat.wear_rate = 0.0
	a.vento_avoada = FreeMode.VENTO_AVOADA
	b.vento_avoada = FreeMode.VENTO_AVOADA
	var t := 0.0
	var cp := Vector3.ZERO
	while t < 12.0 and not b.cut:
		# D-258: puxando, a pipa agora gira (passa da linha do bot antes de o
		# laço firmar): laçou, ela para de puxar e segura até o corte
		a.input.haul_speed = 3.0 if w.combat.engagements.is_empty() else 0.0
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0 and float(e.get("idade", 0.0)) > 1.0:
				if w.combat.contact_points.size() > 0:
					cp = w.combat.contact_points[0]
				if e["a"] == b:
					e["wa"] = 99.0
				else:
					e["wb"] = 99.0
		w.step(DT)
		t += DT
	return [w, a, b, cp]


func test_corte_no_ponto_do_cruzamento_e_sem_coice() -> void:
	# D-257: a pipa puxando guarda o bico em relação ao céu e anda mais; em
	# algumas montagens ela passa por cima da linha do bot sem cruzar: usa a
	# primeira montagem em que as linhas laçam
	var r := _corte_forcado()
	for semente in [4, 5, 6, 7, 8, 9]:
		if (r[2] as Flyer).cut:
			break
		r = _corte_forcado(semente)
	var w: SimWorld = r[0]
	var a: Flyer = r[1]
	var b: Flyer = r[2]
	var cp: Vector3 = r[3]
	assert_true(b.cut, "a linha do bot foi cortada")
	if not b.cut:
		return
	var tl := b.trailing_line
	var ponta_pipa := tl.pos[0]
	var ponta_mao := b.line.pos[b.line.pos.size() - 1]
	print("      [corte] ponta da avoada a %.2f m do cruzamento; ponta da mão a %.2f m" % [ponta_pipa.distance_to(cp), ponta_mao.distance_to(cp)])
	assert_true(ponta_pipa.distance_to(cp) < 0.35, "a linha da avoada começa no cruzamento")
	assert_true(ponta_mao.distance_to(cp) < 0.35, "o pedaço do bot acaba no cruzamento")
	# sem coice: as pontas cortadas não disparam
	var vmax := 0.0
	var vmax_a := 0.0
	var vmax_b := 0.0
	var ant_a := tl.pos[0]
	var ant_b := ponta_mao
	for k in int(0.5 / DT):
		a.input.haul_speed = 0.0
		w.step(DT)
		var pa := b.trailing_line.pos[0]
		var pb := b.line.pos[b.line.pos.size() - 1]
		vmax_a = maxf(vmax_a, pa.distance_to(ant_a) / DT)
		vmax_b = maxf(vmax_b, pb.distance_to(ant_b) / DT)
		ant_a = pa
		ant_b = pb
	vmax = maxf(vmax_a, vmax_b)
	print("      [corte] velocidade máxima no primeiro meio segundo: ponta da avoada %.1f m/s, ponta do bot %.1f m/s (pipa %.1f m/s)" % [vmax_a, vmax_b, b.kite.velocity.length()])
	assert_true(vmax < 9.0, "a ponta cortada não dá coice (%.1f m/s)" % vmax)
	# o pedaço da avoada não fica preso na sua linha
	for k in int(2.0 / DT):
		w.step(DT)
	var perto := INF
	for p in b.trailing_line.pos:
		for j in a.line.pos.size() - 1:
			perto = minf(perto, _dist(p, a.line.pos[j], a.line.pos[j + 1]))
	print("      [corte] 2,5 s depois, a linha da avoada está a %.2f m da sua" % perto)
	assert_true(b.caught_by == null, "a avoada não ficou presa na sua linha")


func _dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _barriga(fl: Flyer) -> float:
	var pos := fl.line.pos
	var a := pos[0]
	var b := pos[pos.size() - 1]
	var L := (b - a).length()
	var dir := (b - a) / L
	var maior := 0.0
	for i in range(1, pos.size() - 1):
		var r := pos[i] - a
		maior = maxf(maior, (r - dir * r.dot(dir)).length())
	return maior / L * 100.0


## Mandando linha com o vento do jogo, como o jogador (2× de linha por gesto
## e as passadas da sua linha): menos barriga, a linha sai quase do mesmo jeito.
func test_mandando_linha_sem_barriga() -> void:
	var dt := 1.0 / 60.0
	var modo := FreeMode.new(0, 7, false)
	modo.vento_do_jogo()
	var eu := modo.you()
	eu.extra_sweeps = 10
	for k in int(8.0 / dt):
		modo.update(dt)
	var l0 := eu.line_length()
	var pior := 0.0
	var soma := 0.0
	var n := 0
	for k in int(5.0 / dt):
		eu.input.linha_por_gesto = 2.0
		eu.input.haul_speed = -4.0
		modo.update(dt)
		if k > 30:
			var b := _barriga(eu)
			soma += b
			pior = maxf(pior, b)
			n += 1
	var saiu := eu.line_length() - l0
	print("      [mandar linha] barriga média %.1f%% (pior %.1f%%), %.1f m de linha em 5 s" % [soma / n, pior, saiu])
	assert_true(pior < 4.0, "pior barriga mandando linha abaixo de 4%% (era 6%%): %.1f%%" % pior)
	assert_true(saiu > 25.0, "a linha continua saindo rápido (%.1f m em 5 s)" % saiu)
