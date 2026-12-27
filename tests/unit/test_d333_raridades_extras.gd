extends "res://tests/test_case.gd"
const Estilos := preload("res://game/views/estilos_pipa.gd")
const BrilhoRaro := preload("res://game/world/brilho_raro.gd")
## D-333: raridade nas linhas, rabiolas e carretilhas; o álbum de pipas e os
## títulos dele; os extras Ultra; a Hora da Lendária; o brilho das raras.

const DT := 1.0 / 60.0


func test_linhas_rabiolas_e_carretilhas_tem_raridade() -> void:
	for tipo in ["linha", "rabiola", "carretilha"]:
		var n: int = Estilos.LINHAS.size() if tipo == "linha" else (Estilos.RABIOLAS.size() if tipo == "rabiola" else Economia.CARRETILHAS.size())
		var conta := [0, 0, 0, 0, 0, 0]
		for k in n:
			conta[Economia.raridade_item(tipo, k)] += 1
		print("      [%s] %s" % [tipo, conta])
		for r in 6:
			assert_true(int(conta[r]) > 0, "%s tem %s" % [tipo, Economia.RARIDADES[r]])
	# os nomes das tabelas existem
	var nl := {}
	for l in Estilos.LINHAS:
		nl[String(l["nome"])] = true
	for n2 in Economia.RARIDADE_LINHAS:
		assert_true(nl.has(n2), "linha '%s' existe" % n2)
	var nr := {}
	for r2 in Estilos.RABIOLAS:
		nr[String(r2["nome"])] = true
	for n3 in Economia.RARIDADE_RABIOLAS:
		assert_true(nr.has(n3), "rabiola '%s' existe" % n3)
	assert_eq(Economia.RARIDADE_CARRETILHAS.size(), Economia.CARRETILHAS.size())


func test_ultra_lendaria_de_qualquer_tipo_nao_se_compra() -> void:
	var e := Economia.new("user://teste_d333.json")
	e.dar_kit_inicial()
	e.kcoins = 999999
	var extras := Economia.ultras_extras()
	assert_eq(extras.size(), 3, "uma rabiola, uma linha e uma carretilha Ultra")
	for par in extras:
		assert_false(e.tem(String(par[0]), int(par[1])), "o kit não dá %s Ultra" % par[0])
		assert_true(e.comprar(String(par[0]), int(par[1])) != "", "%s Ultra não se compra" % par[0])
		assert_false(e.tem(String(par[0]), int(par[1])))
	assert_eq(e.kcoins, 999999, "não gastou nada")
	# a Ultimate se compra (carretilha Dragão Imperial)
	assert_eq(e.comprar("carretilha", 6), "")
	assert_eq(e.kcoins, 999999 - 2500)


func test_bots_nao_sobem_com_as_linhas_raras() -> void:
	for i in 12:
		for sem in 8:
			for hab in [0.0, 0.9]:
				var k := FreeMode._linha_de_bot(i, sem, hab)
				assert_false(bool((Estilos.LINHAS[k] as Dictionary).get("raro", false)), "bot com linha comum")
	# as linhas raras novas têm os números da Linha 10 (só a cor muda)
	for l in Estilos.LINHAS:
		if bool((l as Dictionary).get("raro", false)):
			for c in ["resistencia", "corte", "peso", "grossura"]:
				assert_eq(float(l[c]), 1.0, "%s: %s igual à Linha 10" % [l["nome"], c])


func test_extras_ultra_vem_um_por_vez() -> void:
	var e := Economia.new("user://teste_d333.json")
	e.dar_kit_inicial()
	var vieram: Array = []
	for k in 4:
		vieram.append(e.ganhar_extra_ultra())
	print("      [extras] ", vieram)
	assert_true(String(vieram[0]).begins_with("a rabiola"))
	assert_true(String(vieram[1]).begins_with("a linha"))
	assert_true(String(vieram[2]).begins_with("a carretilha"))
	assert_eq(String(vieram[3]), "", "depois de ter os três, nada")
	var lk: int = Economia.ultras_extras()[1][1]
	assert_eq(e.jardas_da_linha(lk), Economia.ROLO_JD, "um rolo da linha Ultra")


func test_album_e_titulos() -> void:
	var e := Economia.new("user://teste_d333.json")
	var a := e.album(Economia.Raridade.LENDARIA)
	assert_eq(a.x, 0)
	assert_eq(a.y, Economia.LENDARIAS.size(), "10 lendárias")
	assert_false(e.titulos_meus().has(Economia.TITULO_ALBUM + 3))
	for k in Estilos.ESTILOS.size():
		if Economia.raridade(k) == Economia.Raridade.LENDARIA:
			e.pipas[k] = true
	assert_true(e.album_completo(Economia.Raridade.LENDARIA))
	assert_true(e.titulos_meus().has(Economia.TITULO_ALBUM + 3), "ganhou o título do álbum")
	assert_eq(Economia.nome_titulo(Economia.TITULO_ALBUM + 3), "Guardião lendário")
	assert_eq(Economia.nome_titulo(1), Economia.titulo(1))
	# a conquista do álbum usa a quantidade de pipas da raridade como meta
	var ms := Missoes.new()
	var ctx := {"album:3": a.y, "album:3:total": a.y}
	var c3: Array = []
	for c in Missoes.CONQUISTAS:
		if String(c[0]) == "c_album3":
			c3 = c
	assert_eq(Missoes.meta_conquista(c3, ctx), float(a.y))
	assert_true(ms.resgatar("c_album3", {"album:3": a.y - 1, "album:3:total": a.y}).is_empty(), "faltando uma: não")
	assert_eq(ms.resgatar("c_album3", ctx), [500, 3000], "completo: resgata")
	# a conquista de todas as missões conta todas
	for c in Missoes.CONQUISTAS:
		if String(c[0]) == "c_missoes_todas":
			assert_eq(int(c[4]), Missoes.LISTA.size())


func test_hora_da_lendaria() -> void:
	var m := FreeMode.new(7, 6, true)
	m.eventos_ligados = true
	m._chefe_conta = 9999.0   # sem o Dono atrapalhando
	for k in roundi(20.0 / DT):
		m.update(DT)
	m.screen_events.clear()
	m._hora_conta = 0.05
	var comecou := false
	var viraram := 0
	for k in roundi(2.0 / DT):
		m.update(DT)
		for ev in m.screen_events:
			if ev["type"] == "hora_lendaria":
				comecou = true
				viraram = (ev["viraram"] as Array).size()
		m.screen_events.clear()
	assert_true(comecou, "começou a Hora da Lendária")
	assert_true(viraram >= 1 and viraram <= FreeMode.HORA_VIRAM, "%d pipas viraram raras" % viraram)
	assert_true(m.raras.size() >= viraram)
	for f in m.raras:
		assert_true(Economia.raridade(int(m.raras[f])) >= Economia.Raridade.LENDARIA)
	assert_true(m.hora_lendaria > FreeMode.HORA_DURA - 3.0, "dura %d s" % int(FreeMode.HORA_DURA))
	m.hora_lendaria = 1.0   # (para o teste andar rápido)
	var acabou := false
	for k in roundi(3.0 / DT):
		m.update(DT)
		for ev in m.screen_events:
			if ev["type"] == "hora_fim":
				acabou = true
		m.screen_events.clear()
		if acabou:
			break
	assert_true(acabou, "acabou")
	assert_eq(m.hora_lendaria, 0.0)


func test_brilho_so_nas_raras_e_no_maximo_seis() -> void:
	var b: Node3D = BrilhoRaro.new()
	Engine.get_main_loop().root.add_child(b)
	var lista: Array = []
	for k in 9:
		lista.append([k, Vector3(k * 3.0, 20.0, 0.0), [3, 4, 5][k % 3]])
	b.call("atualizar", lista, Vector3(0, 2, -10))
	assert_eq(int(b.call("quantos")), 6, "9 raras: só as 6 mais perto brilham")
	b.call("atualizar", [[1, Vector3(0, 20, 0), 1], [2, Vector3(0, 22, 0), 3]], Vector3(0, 2, -10))
	assert_eq(int(b.call("quantos")), 1, "Rara e Épica sem brilho; a Lendária com")
	b.call("atualizar", [], Vector3(0, 2, -10))
	assert_eq(int(b.call("quantos")), 0)
	b.queue_free()
