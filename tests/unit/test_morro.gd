extends "res://tests/test_case.gd"
## D-150: mapa do morro — o bairro num platô na encosta: em volta a encosta
## desce até a praia (frente), sobe atrás, com favela, orla, mar, Dois Irmãos,
## o Cristo e as pipas da galera; o pipeiro não sai do platô.
const Bairro := preload("res://game/world/bairro.gd")


func test_terreno_do_morro() -> void:
	var r := Bairro.MORRO_PLATO
	# D-152: a comunidade é uma ladeira (nada reto): sobe da beira até o fundo
	assert_true(absf(Bairro.altura_morro(0.0, r.position.y + 0.5)) < 0.5, "na beira da frente está no nível da descida")
	assert_near(Bairro.altura_morro(30.0, r.end.y - 0.5), Bairro.MORRO_SUBIDA, 0.5, "no fundo está lá em cima")
	var ant := -1.0
	for z in range(int(r.position.y), int(r.end.y), 4):
		var hz := Bairro._ladeira(float(z))
		assert_true(hz >= ant - 0.001, "sempre subindo para o fundo")
		ant = hz
	# as ruas ao longo de x ficam niveladas na largura (carro e calçada)
	assert_near(Bairro._ladeira(26.0), Bairro._ladeira(34.0), 0.01, "rua de trás nivelada")
	assert_near(Bairro._ladeira(-62.0), Bairro._ladeira(-54.0), 0.01, "rua da frente nivelada")
	# as ruas ao longo de z são ladeiras de asfalto
	assert_true(Bairro.altura_morro(-56.0, 10.0) - Bairro.altura_morro(-56.0, -40.0) > 8.0, "a rua de lado é ladeira")
	# cada laje de pipeiro num patamar (a escada desce até o chão reto)
	for l in Bairro.LAJES_PLANO:
		var lv: Vector3 = l
		var h0 := Bairro._plato_y(lv.x, lv.z)
		assert_near(Bairro._plato_y(lv.x + 4.8, lv.z - 6.5), h0, 0.05, "patamar no pé da escada da laje %s" % lv)
	assert_true(Bairro.altura_morro(0.0, r.position.y - 120.0) < -40.0, "a frente desce o morro")
	assert_true(Bairro.altura_morro(0.0, r.position.y - 400.0) <= Bairro.MORRO_MAR, "lá embaixo é o mar")
	assert_true(Bairro.altura_morro(0.0, r.end.y + 200.0) > 40.0, "atrás o morro continua subindo")
	assert_true(Bairro.altura_morro(-560.0, -560.0) > 50.0, "o Dois Irmãos sai da beira")


func test_monta_o_mapa_do_morro() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 4, 7, "morro")
	assert_true(Bairro.no_morro)
	for nome in ["Encosta", "Mar", "Casinhas", "PipasDoMorro", "Cristo"]:
		assert_false(raiz.find_children(nome, "", true, false).is_empty(), "tem %s" % nome)
	var casas: MultiMeshInstance3D = raiz.find_children("Casinhas", "MultiMeshInstance3D", true, false)[0]
	print("      [morro] %d casinhas na encosta" % casas.multimesh.instance_count)
	assert_true(casas.multimesh.instance_count > 3000, "encosta cheia de casas")
	var lim: Rect2 = Bairro.solidos.limites
	assert_true(lim.position.y >= Bairro.MORRO_PLATO.position.y, "o pipeiro não anda para fora do platô")
	raiz.free()
	Bairro.criar(Node3D.new(), 2, 7, "bairro")
	assert_false(Bairro.no_morro, "voltando ao bairro, nada do morro")


## D-151: no morro desce-se pelo asfalto: andando pela estrada o pipeiro vai
## descendo até a praia; fora do asfalto (na encosta) não se anda.
func test_desce_o_morro_pelo_asfalto() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 4, 7, "morro")
	var Andador: GDScript = load("res://game/movimento/andador.gd")
	var inicio: Vector2 = Bairro.ESTRADA_MORRO[0]
	var a = Andador.new(Bairro.solidos, Vector3(inicio.x, Bairro.piso_morro(inicio.x, inicio.y), inicio.y))
	var alvo := 1
	var menor := 0.0
	var fora := 0.0
	for i in 60 * 400:
		if alvo >= Bairro.ESTRADA_MORRO.size():
			break
		var w: Vector2 = Bairro.ESTRADA_MORRO[alvo]
		var d := w - Vector2(a.pos.x, a.pos.z)
		if d.length() < 2.5:
			alvo += 1
			continue
		a.passo(d.normalized(), 1.0 / 60.0)
		menor = minf(menor, a.pos.y)
		var e: Array = Bairro.estrada_perto(a.pos.x, a.pos.z)
		if not Bairro.MORRO_PLATO.has_point(Vector2(a.pos.x, a.pos.z)):
			fora = maxf(fora, float(e[0]))
			assert_true(absf(a.pos.y - float(e[1])) < 0.6, "o pé no asfalto (%.1f contra %.1f)" % [a.pos.y, float(e[1])])
			if absf(a.pos.y - float(e[1])) >= 0.6:
				break
	print("      [morro] desceu até %.1f m (praia em %.1f), %d de %d curvas" % [menor, Bairro.MORRO_MAR, alvo, Bairro.ESTRADA_MORRO.size()])
	# D-173: desce só um trecho da rua (não vai mais até a praia)
	assert_true(menor < -3.0, "desce um trecho da rua")
	assert_true(menor > Bairro.MORRO_MAR + 20.0, "não chega lá embaixo na praia")
	assert_true(fora <= Bairro.ESTRADA_LARGURA * 0.5 + 0.8, "sempre em cima do asfalto")
	# sair da estrada para a encosta: não deixa
	var c: Vector2 = Bairro.ajustar_morro(Vector2(-200.0, -150.0))
	assert_true(float(Bairro.estrada_perto(c.x, c.y)[0]) <= Bairro.ESTRADA_LARGURA * 0.5 + 0.8, "na encosta não se anda")
	raiz.free()


## D-152: no morro tudo fica no chão da ladeira: as lajes dos pipeiros em
## alturas diferentes, as casas apoiadas (nem enterradas nem no ar) e a física
## com o terreno da encosta (a pipa que cai para na encosta, não em y = 0).
func test_comunidade_em_declive() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, Bairro.LAJES_PLANO.size(), 7, "morro")
	var alturas := {}
	for l in Bairro.LAJES:
		var lv: Vector3 = l
		assert_near(lv.y, Bairro.chao_y(lv.x, lv.z), 0.05, "laje no chão")
		alturas[snappedf(lv.y, 0.5)] = true
	print("      [morro] lajes em %d alturas diferentes" % alturas.size())
	assert_true(alturas.size() >= 4, "lajes em alturas diferentes")
	assert_true(Bairro.terreno != null, "a física tem o terreno do morro")
	assert_near(Bairro.terreno.altura(0.0, 60.0), Bairro.chao_y(0.0, 60.0), 0.6, "terreno da física = chão do mapa")
	assert_near(Bairro.terreno.altura(-200.0, -200.0), Bairro.altura_morro(-200.0, -200.0), 3.0, "inclusive na encosta")
	# as casas apoiadas: o pé de cada caixa de casa perto do chão
	var longe := 0
	var casas := 0
	for c in Bairro.obstaculos.caixas:
		var mn: Vector3 = c[0]
		var mx: Vector3 = c[1]
		if mx.y - mn.y < 2.5 or (mx.x - mn.x) < 3.5 or (mx.z - mn.z) < 3.5:
			continue
		var meio := (mn + mx) * 0.5
		if not Bairro.MORRO_PLATO.has_point(Vector2(meio.x, meio.z)):
			continue
		casas += 1
		# a casa não enterra na encosta (a base de concreto cobre o lado de baixo)
		var baixo := INF
		var alto := -INF
		for q in [Vector2(mn.x, mn.z), Vector2(mx.x, mn.z), Vector2(mn.x, mx.z), Vector2(mx.x, mx.z)]:
			var g := Bairro.chao_y(q.x, q.y)
			baixo = minf(baixo, g)
			alto = maxf(alto, g)
		if alto - mn.y > 0.4 or mn.y - baixo > 9.0:
			longe += 1
	print("      [morro] %d casas, %d fora do chão" % [casas, longe])
	assert_true(casas > 100, "comunidade cheia")
	assert_eq(longe, 0, "nenhuma casa no ar ou enterrada")
	# sem o morro volta a não ter terreno (chão reto da física)
	raiz.free()
	Bairro.criar(Node3D.new(), 2, 7, "bairro")
	assert_true(Bairro.terreno == null, "no bairro o chão é reto")
	assert_eq(Bairro.chao_y(10.0, 10.0), 0.0)


## D-152: partida no morro: cada pipeiro na laje dele (alturas diferentes), as
## pipas sobem e nada (pipa, linha, rabiola) atravessa a encosta.
func test_partida_no_morro() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, Bairro.LAJES_PLANO.size(), 7, "morro")
	var modo := FreeMode.new(5, 3, false)
	modo.world.obstacles = Bairro.obstaculos
	modo.world.terreno = Bairro.terreno
	var dt := 1.0 / 60.0
	var pior := 0.0
	var alto := 0
	for k in 25 * 60:
		modo.update(dt)
	for i in modo.players.size():
		var p: Dictionary = modo.players[i]
		var base: Vector3 = p["base"]
		assert_near(base.y, (Bairro.LAJES[i] as Vector3).y + Bairro.ALTURA_LAJE, 0.01, "pipeiro %d na laje dele" % i)
		var f: Flyer = p["flyer"]
		if f == null:
			continue
		if f.kite.position.y - base.y > 8.0:
			alto += 1
		for c in f.chains():
			for q in (c as ParticleChain).pos:
				pior = minf(pior, q.y - Bairro.terreno.altura(q.x, q.z))
	print("      [morro] %d de %d pipas no alto; o mais fundo na encosta %.2f m" % [alto, modo.players.size(), pior])
	assert_true(modo.world.is_finite_state(), "física estável")
	assert_true(alto >= modo.players.size() - 2, "as pipas sobem das lajes do morro")
	assert_true(pior > -0.05, "nada atravessa a encosta")
	raiz.free()
	Bairro.criar(Node3D.new(), 2, 7, "bairro")


## D-154: no morro, mandando linha para o lado do mar, a pipa desce a
## encosta junto e fica bem abaixo da sua laje, ainda no alto. Antes o jogo
## achava que ela tinha caído (mais baixa que a laje) e tirava do céu.
func test_mandando_linha_para_o_mar_a_pipa_nao_some() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, Bairro.LAJES_PLANO.size(), 7, "morro")
	var modo := FreeMode.new(1, 3, false)
	modo.world.obstacles = Bairro.obstaculos
	modo.world.terreno = Bairro.terreno
	var eu := modo.you()
	var base: Vector3 = modo.players[0]["base"]
	var menor := INF
	var dt := 1.0 / 60.0
	for k in roundi(75.0 / dt):
		eu.input.haul_speed = -3.0
		modo.update(dt)
		if modo.you() != eu:
			break
		menor = minf(menor, eu.kite.position.y)
	print("      [morro] linha %.0f m; a pipa chegou a %.0f m abaixo da laje" % [eu.line_length(), base.y - menor])
	assert_true(modo.you() == eu, "a pipa continua no céu (não 'caiu')")
	assert_false(eu.cut, "e a linha inteira")
	assert_true(base.y - menor > 20.0, "bem abaixo da laje, lá para o lado do mar")
	assert_true(eu.kite.position.y - Bairro.terreno.altura(eu.kite.position.x, eu.kite.position.z) > 5.0, "no alto da encosta")
	raiz.free()
	Bairro.criar(Node3D.new(), 2, 7, "bairro")
