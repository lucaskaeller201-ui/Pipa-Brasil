extends "res://tests/test_case.gd"
## D-356: bots mais em cima (linha mínima maior) e só atrás de quem a linha
## alcança; avoada que ninguém alcança (no canto da casa) sai rápido; a
## carretilha nunca passa da capacidade (era 4001 / 4000).

const ARQ := "user://teste_d356.json"
const Bairro := preload("res://game/world/bairro.gd")
const DT := 1.0 / 60.0


func test_carretilha_nao_passa_da_capacidade() -> void:
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ARQ)
	var e := Economia.new(ARQ)
	e.carretilha = Economia.CARRETILHAS.size() - 1
	var cap := float(e.capacidade())
	e.carretel_tipo = 1
	e.estoque[1] = 50
	e.carretel_jd = cap - 0.4   # jardas quebradas (vêm do crédito da avoada)
	e.recarregar()
	print("      %.1f / %d jd depois de recarregar" % [e.carretel_jd, int(cap)])
	assert_true(e.carretel_jd <= cap + 0.001, "recarregar não passa da capacidade")
	assert_eq(roundi(e.carretel_jd), int(cap), "e mostra cheia, não %d" % (int(cap) + 1))
	# quem já tinha salvo acima da capacidade volta ao normal ao abrir
	e.carretel_jd = cap + 7.0
	e.salvar_agora()
	var e2 := Economia.new(ARQ)
	e2.carregar()
	assert_near(e2.carretel_jd, cap, 0.001, "ao carregar, corta no máximo")
	assert_eq(int(e2.estoque.get(1, 0)), int(e.estoque.get(1, 0)) + 7, "o que passava volta para a mochila")
	DirAccess.remove_absolute(ARQ)


func _avoada(m: FreeMode) -> Flyer:
	var av: Flyer = m.players[1]["flyer"]
	av.cut_line(1)
	av.tag = -1
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 999.0
	return av


func _por(av: Flyer, onde: Vector3) -> void:
	av.kite.position = onde
	av.kite.velocity = Vector3.ZERO
	var tl := av.trailing_line
	if tl != null:
		for i in tl.size():
			tl.pos[i] = onde + Vector3(0.0, 0.05 * i / maxf(tl.size(), 1), 0.0)


func test_avoada_no_canto_da_casa_sai_rapido() -> void:
	var antes = Bairro.solidos
	var ms := MundoSolido.new()
	ms.limites = Rect2(-40.0, -40.0, 80.0, 80.0)
	ms.add_caixa(Vector3(0.0, 2.0, 0.0), Vector3(8.0, 4.0, 8.0))   # casa de 8 × 8 m, 4 m de alto
	Bairro.solidos = ms
	var m := FreeMode.new(1, 356, false)
	var av := _avoada(m)
	# dentro do canto da casa (a 1,5 m das duas paredes): ninguém chega
	_por(av, Vector3(2.5, 0.4, 2.5))
	assert_false(m.alcancavel(av), "enfiada no canto da casa: não alcança")
	# no canto, mas rente à parede: dá para pegar por fora
	_por(av, Vector3(3.6, 0.4, 3.6))
	assert_true(m.alcancavel(av), "rente ao canto: alcança por fora")
	# na rua: alcança
	_por(av, Vector3(10.0, 0.3, 0.0))
	assert_true(m.alcancavel(av), "na rua: alcança")
	# volta para dentro do canto e deixa o tempo passar (parada)
	_por(av, Vector3(2.5, 0.4, 2.5))
	var t := 0.0
	while t < FreeMode.INALCANCAVEL_SOME + 1.0 and not m._agendada(av):
		av.kite.velocity = Vector3.ZERO
		m.call("_sem_inalcancaveis", 0.5)
		t += 0.5
	print("      a avoada sem alcance saiu em %.1f s (antes: 20–25 s)" % t)
	assert_true(m._agendada(av), "a avoada sem alcance sai")
	assert_true(t <= FreeMode.INALCANCAVEL_SOME + 0.01, "e sai rápido")
	# a que dá para pegar não sai por isso
	var m2 := FreeMode.new(1, 357, false)
	var av2 := _avoada(m2)
	_por(av2, Vector3(10.0, 0.3, 0.0))
	for k in 20:
		av2.kite.velocity = Vector3.ZERO
		m2.call("_sem_inalcancaveis", 0.5)
	assert_false(m2._agendada(av2), "a que dá para pegar fica (o tempo de sempre)")
	Bairro.solidos = antes


func test_bots_mais_altos_e_so_atras_de_quem_alcancam() -> void:
	var m := FreeMode.new(6, 356, false)
	m.vento_do_jogo()
	m.world.leve = true
	var soma := 0.0
	var n := 0
	var abaixo := 0
	var alvos := 0
	var alcanca := 0
	for passo in roundi(90.0 / DT):
		m.update(DT)
		if passo < roundi(30.0 / DT) or passo % 30 != 0:
			continue
		for k in range(1, m.players.size()):
			var p: Dictionary = m.players[k]
			var f: Flyer = p["flyer"]
			if f == null or f.cut or bool(p.get("sub", false)) or f.holding > 0:
				continue
			var lt := (p["bot"] as BotPilot).line_target
			soma += lt
			n += 1
			if lt < FreeMode.BOT_LINHA_MIN - 0.01:
				abaixo += 1
			var a := int(p.get("alvo", -1))
			if String(p.get("humor", "")) == "ataque" and a >= 0 and a < m.players.size() and m.players[a]["flyer"] != null:
				alvos += 1
				if (m.players[a]["flyer"] as Flyer).kite.position.distance_to(f.hand_position) < FreeMode.BOT_LINHA_MAX + 15.0:
					alcanca += 1
	print("      linha desejada média %.1f m (n=%d, abaixo do mínimo %d); alvo ao alcance %d de %d" % [soma / maxf(n, 1), n, abaixo, alcanca, alvos])
	assert_true(n > 50)
	assert_true(soma / n >= 38.0, "linha desejada média alta (%.1f m)" % (soma / n))
	assert_true(float(abaixo) / n < 0.05, "quase nunca abaixo do mínimo")
	assert_true(alvos > 0 and float(alcanca) / alvos > 0.8, "vão atrás de quem a linha alcança")
	assert_true(m.world.is_finite_state())
