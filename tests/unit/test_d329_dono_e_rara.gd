extends "res://tests/test_case.gd"
## D-329: coisas novas na partida: o Dono do Bairro (um bot que vira o chefe
## por uns minutos, joga o melhor que sabe e vem atrás de você) e as pipas
## raras (pegou, ganhou).

const DT := 1.0 / 60.0


func test_dono_do_bairro_aparece_vem_em_voce_e_sai() -> void:
	var m := FreeMode.new(5, 4, true)   # um bot pilota a sua
	m.eventos_ligados = true
	var apareceu := -1.0
	for k in roundi(200.0 / DT):
		m.update(DT)
		if m.chefe >= 0:
			apareceu = m.world.time
			break
	assert_true(apareceu > 0.0 and apareceu < FreeMode.CHEFE_PRIMEIRO + 40.0, "o Dono aparece (em %.0f s)" % apareceu)
	if apareceu < 0.0:
		return
	var c := m.chefe
	var hab_antes := FreeMode.habilidade_do_nivel(FreeMode.nivel_do_bot(String(m.players[c]["name"])))
	assert_eq(float(m.players[c]["hab"]), 1.0, "o Dono joga o melhor relô")
	var em_voce := 0
	var amostras := 0
	for k in roundi(40.0 / DT):
		m.update(DT)
		if m.chefe != c:
			break
		var vc: Flyer = m.players[0]["flyer"]
		if k % 30 == 0 and vc != null and not vc.cut:
			amostras += 1
			if int(m.players[c].get("alvo", -1)) == 0 and String(m.players[c].get("humor", "")) == "ataque":
				em_voce += 1
	print("      [Dono do Bairro] apareceu em %.0f s; atrás de você em %d de %d amostras" % [apareceu, em_voce, amostras])
	assert_true(amostras == 0 or em_voce >= amostras * 0.9, "o Dono vem atrás de você")
	# cortaram a pipa dele: deixa de ser o Dono e volta ao que era
	var fc: Flyer = m.players[c]["flyer"]
	if fc != null and not fc.cut:
		fc.cut_line(fc.line.size() / 2)
	m.update(DT)
	assert_eq(m.chefe, -1, "cortado, deixa de ser o Dono")
	assert_near(float(m.players[c]["hab"]), hab_antes, 1e-6, "volta à habilidade dele")
	assert_false(m.players[c].has("chefe"))


func test_sem_eventos_nos_testes_da_fisica() -> void:
	var m := FreeMode.new(4, 4, true)
	for k in roundi(130.0 / DT):
		m.update(DT)
	assert_eq(m.chefe, -1, "sem o jogo ligar, nada de Dono")
	assert_true(m.raras.is_empty(), "nem pipa rara")


func test_pipa_rara_sobe_as_vezes_e_pegar_da_premio() -> void:
	var m := FreeMode.new(6, 9, true)
	m.eventos_ligados = true
	var subidas := 0
	var raras := 0
	for k in 400:
		var i := 1 + k % 6
		m._lancar(i)
		subidas += 1
		var f: Flyer = m.players[i]["flyer"]
		if m.raras.has(f):
			raras += 1
			assert_true(Economia.raridade(int(m.raras[f])) >= Economia.Raridade.LENDARIA, "lendária ou mais (D-332)")
	print("      [pipa rara] %d de %d subidas (%.0f%%)" % [raras, subidas, 100.0 * raras / subidas])
	assert_true(raras > subidas * 0.06 and raras < subidas * 0.2, "às vezes (perto de 12%%)")
	# uma rara avoou e você pegou: o jogo recebe o aviso com o estilo
	var av: Flyer = null
	for k in 200:
		m._lancar(1)
		var f2: Flyer = m.players[1]["flyer"]
		if m.raras.has(f2):
			av = f2
			break
	assert_not_null(av)
	if av == null:
		return
	var est := int(m.raras[av])
	av.cut_line(av.line.size() / 2)
	av.tag = -1
	m.players[1]["flyer"] = null
	m.take_screen_events()
	m._xepa(av)
	var achou := false
	for e in m.take_screen_events():
		if e["type"] == "rara" and int(e["estilo"]) == est:
			achou = true
	assert_true(achou, "pegou a rara: o jogo avisa (prêmio e mochila)")
	assert_false(m.raras.has(av), "conta uma vez só")
