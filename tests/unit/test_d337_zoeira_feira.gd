extends "res://tests/test_case.gd"
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Zoeira := preload("res://game/modes/zoeira.gd")
## D-337: a zoeira do relô (bots falam com sentido; o seu chat de frases
## prontas), a feira de troca e a mão segurando a pipa andando.

const DT := 1.0 / 60.0


func test_frases_sem_material_de_corte_de_verdade() -> void:
	for lista in [Zoeira.CORTOU, Zoeira.AVOOU, Zoeira.PROVOCA, Zoeira.RESPONDE]:
		assert_true(lista.size() >= 5)
		for f in lista:
			var t := String(f).to_lower()
			for proibida in ["cerol", "chilena", "cortante", "vidro"]:
				assert_false(t.contains(proibida), "'%s' sem '%s'" % [f, proibida])


func test_bots_falam_com_sentido() -> void:
	var m := FreeMode.new(5, 3, true)
	m.eventos_ligados = true
	var cortou := 0
	var avoou := 0
	var outras := 0
	for k in 40:
		m._zoeira_corte(1 + k % 2, 3 + k % 2)
		for n in roundi(8.0 / DT):
			m.world.time += DT
			m._falas_passo()
		for f in m.take_falas():
			var q := int(f["quem"])
			if q <= 2 and Zoeira.CORTOU.has(f["texto"]):
				cortou += 1
			elif q >= 3 and Zoeira.AVOOU.has(f["texto"]):
				avoou += 1
			else:
				outras += 1
	print("      [zoeira] em 40 cortes: %d zoações de quem cortou, %d desculpas de quem avoou, %d fora do lugar" % [cortou, avoou, outras])
	assert_eq(outras, 0, "quem cortou zoa, quem avoou se desculpa")
	assert_true(cortou > 10 and cortou < 35, "nem sempre (às vezes)")
	assert_true(avoou > 6 and avoou < 30)


func test_bot_nao_repete_logo() -> void:
	var m := FreeMode.new(3, 3, true)
	m.eventos_ligados = true
	m._rng_falas.seed = 2
	for k in 30:
		m._falar(1, "oi")
	for n in roundi(4.0 / DT):
		m.world.time += DT
		m._falas_passo()
	assert_eq(m.take_falas().size(), 1, "uma fala por vez")


func test_voce_fala_e_o_bot_responde_com_sentido() -> void:
	var m := FreeMode.new(4, 5, true)
	m.eventos_ligados = true
	var respostas := 0
	for k in 30:
		m.world.time += 30.0
		m._zoeira_corte(0, 2)   # você cortou o 2
		m.take_falas()
		m._falas_pend.clear()
		m._ultima_fala.clear()
		m.voce_fala(Zoeira.CORTOU[0])
		var minhas := m.take_falas()
		assert_eq(int(minhas[0]["quem"]), 0)
		for n in roundi(4.0 / DT):
			m.world.time += DT
			m._falas_passo()
		for f in m.take_falas():
			respostas += 1
			assert_eq(int(f["quem"]), 2, "quem responde é quem você cortou")
			assert_true(Zoeira.AVOOU.has(f["texto"]), "com uma desculpa")
	assert_true(respostas > 5, "às vezes responde (%d de 30)" % respostas)


func test_feira_de_troca() -> void:
	var e := Economia.new("user://teste_d337.json")
	e.pipas.clear()
	var raras := Economia.pipas_da_raridade(Economia.Raridade.RARA)
	for k in 6:
		e.pipas[int(raras[k])] = true
	var equipada := int(raras[0])
	assert_eq(e.feira_quantas(0, equipada), 5, "a equipada não conta")
	var paga := e.feira_pagamento(0, equipada)
	assert_eq(paga.size(), 5)
	assert_false(paga.has(equipada), "a equipada nunca vai")
	var hoje := "2026-12-27"
	var premio := e.feira_premio(0, hoje)
	assert_eq(Economia.raridade(premio), Economia.Raridade.EPICA)
	assert_eq(e.feira_premio(0, hoje), premio, "a mesma pipa o dia todo")
	assert_eq(e.feira_trocar(0, hoje, equipada), "")
	assert_true(e.tem_pipa(premio), "ganhou a Épica")
	assert_true(e.tem_pipa(equipada), "a equipada ficou")
	for x in paga:
		assert_false(e.tem_pipa(int(x)), "as 5 saíram")
	assert_true(e.feira_trocar(0, hoje, equipada) != "", "uma vez por dia")
	assert_true(e.feira_trocar(1, hoje, equipada) != "", "sem Épicas bastantes, não troca")
	# Ultimate pela feira, Ultra nunca
	for t in Economia.TROCAS:
		assert_true(int(t[2]) <= Economia.Raridade.ULTIMATE)


func test_mao_no_ponto_da_tela() -> void:
	var M: GDScript = load("res://game/views/maos_view.gd")
	var mv: Node3D = M.new()
	mv.set("_escala", 1.8)
	var p: Vector3 = mv.call("_na_tela_das_maos", Vector3(0.36, -0.18, -0.6))
	assert_near(p.x * 1.8, 0.36, 1e-5)
	assert_near(p.y * 1.8, -0.18, 1e-5)
	assert_near(p.z, -0.6, 1e-6)
	mv.free()
