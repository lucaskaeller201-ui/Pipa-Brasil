extends "res://tests/test_case.gd"
const Estilos := preload("res://game/views/estilos_pipa.gd")
## D-334: MONTE SUA PIPA, o clima que muda, as turmas rivais e a Liga da Semana.

const DT := 1.0 / 60.0


func test_pipa_montada_muda_so_o_desenho() -> void:
	var f := Economia.formatos()
	print("      [formatos] %d: %s" % [f.size(), f.map(func(k: int) -> String: return String(Estilos.ESTILOS[k]["nome"]))])
	assert_true(f.size() >= 5, "vários formatos")
	var e := Economia.new("user://teste_d334.json")
	var c := {"nome": "  Minha Brasileira de nome bem comprido  ", "base": int(f[1]), "padrao": "xadrez",
		"cores": ["ff0000", "00ff00", "0000ff", "ffffff"]}
	var k := e.salvar_criacao(c)
	assert_eq(k, 0)
	assert_eq(String(e.criacoes[0]["nome"]).length(), Economia.NOME_CRIACAO_MAX, "o nome é cortado")
	var est := Economia.estilo_criado(e.criacoes[0])
	var base: Dictionary = Estilos.ESTILOS[int(f[1])]
	assert_eq(est["m"], base["m"], "as medidas são as do formato")
	assert_eq(est["padrao"], "xadrez")
	assert_eq(int(est["base_i"]), int(f[1]))
	for campo in ["velocidade", "forca", "rabiola"]:
		assert_eq(est[campo], base[campo], "%s é o do formato (o voo não muda)" % campo)
	# em uso só com o formato equipado
	e.criacao = 0
	assert_false(e.estilo_em_uso(int(f[1])).is_empty())
	assert_true(e.estilo_em_uso(int(f[0])).is_empty())
	# limite e apagar
	for n in Economia.MAX_CRIACOES - 1:
		assert_true(e.salvar_criacao(c.duplicate(true)) >= 0)
	assert_eq(e.salvar_criacao(c.duplicate(true)), -1, "no máximo %d" % Economia.MAX_CRIACOES)
	e.apagar_criacao(0)
	assert_eq(e.criacao, -1, "apagou a que estava em uso")
	assert_eq(e.criacoes.size(), Economia.MAX_CRIACOES - 1)
	# inválida não entra
	assert_eq(e.salvar_criacao({"nome": "x", "base": 9999, "padrao": "xadrez", "cores": ["ff0000", "00ff00", "0000ff", "ffffff"]}), -1)
	# guarda e volta
	e.salvar_agora()
	var e2 := Economia.new("user://teste_d334.json")
	e2.carregar()
	assert_eq(e2.criacoes.size(), Economia.MAX_CRIACOES - 1, "as montadas ficam guardadas")


func test_clima_muda_o_vento_devagar_e_volta() -> void:
	var m := FreeMode.new(3, 11, true)
	m.eventos_ligados = true
	m.vento_do_jogo()
	m._chefe_conta = 9999.0
	m._hora_conta = 9999.0
	for k in roundi(2.0 / DT):
		m.update(DT)
	var dir0 := m.world.wind.direction.normalized()
	m._clima_conta = 0.01
	m._rng_eventos.seed = 1
	var visto := ""
	var maior_passo := 0.0
	var antes := m.world.wind.speed
	var extremo := FreeMode.VENTO_JOGO
	var giro_max := 0.0
	var encurtou := false
	for k in roundi((FreeMode.CLIMA_DURA + 60.0) / DT):
		m.update(DT)
		for ev in m.screen_events:
			if ev["type"] == "clima":
				visto = String(ev["clima"])
		m.screen_events.clear()
		# (para o teste andar rápido: chegou no vento do clima, acaba já)
		if not encurtou and visto != "" and m.world.time > 2.0 + 32.0:
			m._clima_t = 0.1
			encurtou = true
		if encurtou and m.clima == "" and absf(m.world.wind.speed - FreeMode.VENTO_JOGO) < 0.01 and absf(m._giro_atual - m._giro_base) < 0.01:
			break
		maior_passo = maxf(maior_passo, absf(m.world.wind.speed - antes))
		antes = m.world.wind.speed
		if absf(m.world.wind.speed - FreeMode.VENTO_JOGO) > absf(extremo - FreeMode.VENTO_JOGO):
			extremo = m.world.wind.speed
		giro_max = maxf(giro_max, rad_to_deg(dir0.angle_to(m.world.wind.direction.normalized())))
	print("      [clima] %s: vento foi a %.1f m/s, giro %.0f°, maior passo %.4f m/s" % [visto, extremo, giro_max, maior_passo])
	assert_true(FreeMode.CLIMAS.has(visto), "veio um clima")
	if visto == "virada":
		assert_true(giro_max > 30.0, "o vento virou")
	else:
		assert_near(extremo, float(FreeMode.CLIMAS[visto]["vento"]), 0.2, "o vento chegou ao do clima")
	assert_true(maior_passo < 0.02, "muda devagar, sem tranco")
	assert_eq(m.clima, "", "acabou")
	assert_near(m.world.wind.speed, FreeMode.VENTO_JOGO, 0.05, "voltou ao normal")
	if visto == "virada":
		# D-348: virou de vez para o outro lado (de frente para as costas)
		assert_near(m.world.wind.direction.normalized().angle_to(dir0), PI, 0.01, "ficou virado para o outro lado")
	else:
		assert_near(m.world.wind.direction.normalized().angle_to(dir0), 0.0, 0.01, "e na direção de antes")


func test_os_quatro_climas_existem() -> void:
	for c in ["ventania", "calmaria", "virada", "garoa"]:
		assert_true(FreeMode.CLIMAS.has(c))
	assert_true(float(FreeMode.CLIMAS["ventania"]["vento"]) > FreeMode.VENTO_JOGO)
	assert_true(float(FreeMode.CLIMAS["calmaria"]["vento"]) < FreeMode.VENTO_JOGO)


func test_turmas_inteira_e_brava() -> void:
	var m := FreeMode.new(7, 5, true)
	m.eventos_ligados = true
	m._chefe_conta = 9999.0
	m._hora_conta = 9999.0
	m.update(DT)
	print("      [turmas] ", m.turmas.map(func(t: Dictionary) -> String: return "%s %s" % [t["nome"], t["membros"]]))
	assert_true(m.turmas.size() >= 2, "os bots em turmas")
	var todos := {}
	for t in m.turmas:
		var n := (t["membros"] as Array).size()
		assert_true(n == 2 or n == 3, "turma de 2 ou 3")
		for i in t["membros"]:
			assert_false(todos.has(i), "cada bot numa turma só")
			todos[i] = true
			assert_eq(m.turma_de(int(i)), m.turmas.find(t))
	assert_eq(m.turma_de(0), -1, "você não tem turma")
	# corta a turma 0 inteira (o evento do corte é o mesmo do relô)
	var t0: Dictionary = m.turmas[0]
	var membros: Array = t0["membros"]
	m.screen_events.clear()
	m._turma_cortada(int(membros[0]))
	m._turma_cortada(int(membros[1]))
	var brava := false
	for ev in m.screen_events:
		if ev["type"] == "turma_brava":
			brava = true
	if membros.size() == 3:
		assert_true(brava, "cortou 2: ficou brava")
		assert_true(m.turma_brava(int(membros[2])))
		m._turma_cortada(int(membros[2]))
	var toda := false
	for ev in m.screen_events:
		if ev["type"] == "turma_toda":
			toda = true
	assert_true(toda, "cortou a turma inteira")
	assert_true((t0["cortados"] as Dictionary).is_empty(), "começa de novo")


func test_turma_brava_vem_atras_de_voce() -> void:
	var m := FreeMode.new(6, 9, true)
	m.eventos_ligados = true
	m._chefe_conta = 9999.0
	m._hora_conta = 9999.0
	for k in roundi(25.0 / DT):
		m.update(DT)
	var t: Dictionary = m.turmas[0]
	t["brava"] = 30.0
	var em_voce := 0
	var amostras := 0
	for k in roundi(10.0 / DT):
		m.update(DT)
		if k % 60 == 0:
			for i in t["membros"]:
				var f: Flyer = m.players[int(i)]["flyer"]
				if f != null and not f.cut and m.players[int(i)]["bot"] != null:
					amostras += 1
					if int(m.players[int(i)].get("alvo", -1)) == 0:
						em_voce += 1
	print("      [turma brava] mirando você em %d de %d amostras" % [em_voce, amostras])
	assert_true(amostras > 0)
	assert_true(em_voce >= amostras * 0.8, "a turma brava vem em você")


func test_liga_da_semana() -> void:
	var ms := Missoes.new()
	ms.atualizar_semana("2026-12-21")   # segunda
	var s := ms.liga_semana
	assert_eq(s, Missoes.semana_de("2026-12-21"))
	ms.notar("corte", 10.0)
	ms.notar("aparar", 5.0)
	ms.notar("tenteio", 100.0)
	assert_eq(ms.liga_pontos, 40.0, "corte 3, aparada 2, tenteio 0")
	var t0 := ms.liga_tabela(s, 0.0)
	var t1 := ms.liga_tabela(s, 1.0)
	assert_eq(t1.size(), Missoes.LIGA_BOTS + 1)
	assert_eq(ms.liga_tabela(s, 0.5), ms.liga_tabela(s, 0.5), "a mesma tabela o dia todo")
	var soma0 := 0
	var soma1 := 0
	for r in t0:
		if not bool(r[2]):
			soma0 += int(r[1])
	for r in t1:
		if not bool(r[2]):
			soma1 += int(r[1])
	assert_eq(soma0, 0, "na segunda 0h os bots não têm pontos")
	assert_true(soma1 > 1000, "no fim da semana têm")
	for k in t1.size() - 1:
		assert_true(int(t1[k][1]) >= int(t1[k + 1][1]), "em ordem")
	# virou a semana: fecha com o prêmio da posição
	ms.liga_pontos = 9999.0
	ms.atualizar_semana("2026-12-28")
	assert_eq(int(ms.liga_resultado["pos"]), 1)
	assert_eq(int(ms.liga_resultado["kc"]), 3000)
	assert_false(bool(ms.liga_resultado["pago"]))
	assert_eq(ms.liga_pontos, 0.0, "começa do zero")
	var d := ms.para_salvar()
	var ms2 := Missoes.new()
	ms2.carregar(JSON.parse_string(JSON.stringify(d)))
	assert_eq(int(ms2.liga_resultado["pos"]), 1, "fica guardado")
	assert_eq(ms2.liga_semana, ms.liga_semana)
