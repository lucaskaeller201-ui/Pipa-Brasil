extends "res://tests/test_case.gd"
## D-279: desafio da semana, conquistas com RESGATAR, títulos dentro de
## Conquistas e a página PIPEIRO com o boneco e as escolhas à vista.

const ARQ := "user://teste_carteira_d279.json"


func test_semana() -> void:
	# segunda 14/12/2026 e domingo 20/12/2026 são da mesma semana; 21/12 não
	assert_eq(Missoes.semana_de("2026-12-14"), Missoes.semana_de("2026-12-20"))
	assert_true(Missoes.semana_de("2026-12-21") == Missoes.semana_de("2026-12-14") + 1)
	assert_eq(Missoes.dias_para_acabar("2026-12-14"), 7, "segunda: 7 dias")
	assert_eq(Missoes.dias_para_acabar("2026-12-20"), 1, "domingo: acaba hoje")
	var m := Missoes.new()
	m.atualizar_semana("2026-12-17")
	assert_eq(m.semanais.size(), Missoes.N_SEMANAIS)
	var tipos := {}
	for k in m.semanais:
		tipos[String(Missoes.SEMANAIS[int(k)][0])] = true
	assert_eq(tipos.size(), Missoes.N_SEMANAIS, "tipos diferentes")
	var m2 := Missoes.new()
	m2.atualizar_semana("2026-12-19")
	assert_eq(m2.semanais, m.semanais, "a mesma a semana toda")
	# cumprindo todas: Kcoins de cada e o prêmio final
	for k in m.semanais:
		var d: Array = Missoes.SEMANAIS[int(k)]
		if String(d[0]) == "linha_m":
			m.medir("linha_m", float(d[1]))
		else:
			m.notar(String(d[0]), float(d[1]))
	assert_eq(m.feitas_s.size(), Missoes.N_SEMANAIS)
	assert_true(m.premio_s)
	var final_ := false
	for c in m.concluidas_agora:
		if String(c[0]) == "semana_toda":
			final_ = true
			assert_eq(int(c[3]), Missoes.PREMIO_SEMANA[1])
	assert_true(final_, "prêmio final")
	assert_eq(float(m.totais.get("semana", 0.0)), 1.0, "conta para a conquista")
	var m3 := Missoes.new()
	m3.carregar(m.para_salvar())
	assert_eq(m3.feitas_s.size(), Missoes.N_SEMANAIS, "fica salvo")
	assert_true(m3.premio_s)


func test_conquistas() -> void:
	var ids := {}
	for c in Missoes.CONQUISTAS:
		ids[String(c[0])] = true
		assert_true(int(c[5]) > 0, "toda conquista dá Kcoins")
	assert_eq(ids.size(), Missoes.CONQUISTAS.size(), "ids únicos")
	var m := Missoes.new()
	assert_true(m.resgatar("c_corte1", {}).is_empty(), "sem cortar não resgata")
	m.notar("corte")
	var p := m.resgatar("c_corte1", {})
	assert_eq(p, [50, 100], "XP e Kcoins")
	assert_true(m.resgatar("c_corte1", {}).is_empty(), "uma vez só")
	assert_eq(m.para_resgatar({"nivel": 10}).size(), 1, "nível 10 pronta")
	var m2 := Missoes.new()
	m2.carregar(m.para_salvar())
	assert_true(m2.resgatadas.has("c_corte1"), "fica salvo")


func test_paginas_no_lobby() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var eco := Economia.new(ARQ)
	raiz.set("economia", eco)
	var ms: Missoes = Missoes.new()
	raiz.set("missoes", ms)
	ms.atualizar_dia(Economia.hoje())
	ms.atualizar_semana(Economia.hoje())
	var lobby: Control = raiz.get("_lobby")
	assert_not_null(lobby.find_child("AbaConquistas", true, false), "aba CONQUISTAS no trilho")
	lobby.call("mostrar", "missoes")
	var pm: Node = lobby.find_child("MetasMissoes", true, false)
	assert_not_null(pm.find_child("DesafioDaSemana", true, false))
	assert_eq(pm.find_child("Semanais", true, false).get_child_count(), Missoes.N_SEMANAIS)
	assert_eq(pm.find_child("Diarias", true, false).get_child_count(), Missoes.N_DIARIAS)
	# conquista pronta: a bolinha no trilho e o RESGATAR dá o prêmio
	ms.notar("corte")
	lobby.call("mostrar", "conquistas")
	var bt: Object = lobby.find_child("AbaConquistas", true, false)
	assert_true(int(bt.get("alerta")) >= 1, "aviso no trilho")
	var pc: Node = lobby.find_child("MetasConquistas", true, false)
	var card: Node = pc.find_child("c_corte1", true, false)
	var kc0 := eco.kcoins
	(card.find_child("Resgatar", true, false) as Button).pressed.emit()
	assert_eq(eco.kcoins, kc0 + 100, "ganhou os Kcoins")
	assert_true(ms.resgatadas.has("c_corte1"))
	# títulos dentro de conquistas
	lobby.call("mostrar", "titulos")
	assert_eq(String(lobby.get("aba")), "conquistas")
	assert_not_null(pc.find_child("Titulos", true, false), "a escada de títulos")
	# pipeiro: a câmera olha o boneco enquanto a página aparece
	lobby.call("mostrar", "pipeiro")
	assert_true(bool(raiz.get("perfil_aberto")), "o boneco aparece na página")
	lobby.call("mostrar", "jogar")
	assert_false(bool(raiz.get("perfil_aberto")), "e sai dela")
	raiz.call("_salvar_preferencias")
	raiz.queue_free()
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
