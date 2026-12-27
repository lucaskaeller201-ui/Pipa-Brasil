extends "res://tests/test_case.gd"
## D-329: coisas novas na partida: o Dono do Bairro (um bot que vira o chefe
## por uns minutos, joga o melhor que sabe e vem atrás de você) e as pipas
## raras (pegou, ganhou).

const DT := 1.0 / 60.0


## D-336: o Lucas pediu para tirar o Dono do Bairro: ele não aparece mais.
func test_dono_do_bairro_nao_aparece_mais() -> void:
	assert_false(FreeMode.DONO_DO_BAIRRO)
	var m := FreeMode.new(5, 4, true)
	m.eventos_ligados = true
	m._chefe_conta = 1.0   # (antes ele vinha aqui)
	for k in roundi(20.0 / DT):
		m.update(DT)
		assert_eq(m.chefe, -1, "sem Dono do Bairro")
		if m.chefe != -1:
			break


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
