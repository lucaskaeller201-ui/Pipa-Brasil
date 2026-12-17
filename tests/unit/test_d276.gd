extends "res://tests/test_case.gd"
## D-276: lobby com PERFIL (nome, nível, números desde o começo) e AJUSTES
## em página inteira (SOM, CONTROLES, GRÁFICOS, JOGO, CONTA).

const ARQ := "user://teste_carteira_d276.json"
const PREF := "user://preferencias.json"
const EST := "user://estatisticas.json"


func _ler(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)


func _escrever(p: String, t: String) -> void:
	if t == "":
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		return
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(t)
	f.close()


func _cena() -> Node:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	raiz.set("economia", Economia.new(ARQ))
	return raiz


func test_totais_e_kcoins_ganhos() -> void:
	var m := Missoes.new()
	m.notar("corte")
	m.notar("corte")
	m.notar("tempo_no_alto", 75.5)
	m.medir("linha_m", 120.0)
	m.medir("linha_m", 80.0)
	assert_near(float(m.totais["corte"]), 2.0, 0.001)
	assert_near(float(m.totais["tempo_no_alto"]), 75.5, 0.001)
	assert_near(float(m.maximos["linha_m"]), 120.0, 0.001, "guarda o maior")
	var m2 := Missoes.new()
	m2.carregar(m.para_salvar())
	assert_near(float(m2.totais["corte"]), 2.0, 0.001, "fica salvo")
	assert_near(float(m2.maximos["linha_m"]), 120.0, 0.001)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var e := Economia.new(ARQ)
	var antes := e.ganhos_total
	e.ganhar(40)
	assert_eq(e.ganhos_total, antes + 40, "conta o que ganhou")
	e.salvar()
	var e2 := Economia.new(ARQ)
	e2.carregar()
	assert_eq(e2.ganhos_total, antes + 40, "fica salvo")


func test_paginas_perfil_e_ajustes() -> void:
	var pref := _ler(PREF)
	var raiz := _cena()
	var lobby: Control = raiz.get("_lobby")
	assert_not_null(lobby)
	var paginas: Dictionary = lobby.get("_paginas")
	assert_true(paginas.has("perfil") and paginas.has("ajustes"), "as duas páginas novas")
	# engrenagem: abre a página de ajustes (e não mais a janela)
	(lobby.find_child("Configuracoes", true, false) as Button).pressed.emit()
	assert_eq(String(lobby.get("aba")), "ajustes")
	assert_true((paginas["ajustes"] as Control).visible)
	var aj: Control = lobby.get("_pag_ajustes")
	for parte in ["som", "controles", "graficos", "jogo", "conta"]:
		aj.call("trocar_parte", parte)
		var linhas: Node = aj.find_child("Linhas", true, false)
		assert_true(linhas.get_child_count() >= 3, "parte %s com linhas" % parte)
	# controles: alternar as dicas troca e salva
	aj.call("trocar_parte", "controles")
	var dicas: Button = aj.find_child("Dicas", true, false)
	var antes := bool(raiz.get("mostrar_dicas"))
	dicas.pressed.emit()
	assert_eq(bool(raiz.get("mostrar_dicas")), not antes, "dicas trocou")
	assert_true(dicas.text.contains("Desligado" if antes else "Ligado"), dicas.text)
	assert_true(_ler(PREF).contains("\"dicas\":%s" % ("false" if antes else "true")), "salvou")
	dicas.pressed.emit()
	# sem os ajustes finos de sensibilidade (D-163)
	assert_null(aj.find_child("Giro", true, false))
	assert_null(aj.find_child("Sensibilidade", true, false))
	# nome: corta espaços e limita a 16 letras; vazio volta a "Pipeiro"
	raiz.call("_definir_nome", "  Kaeller do Morro da Pipa Avoada  ")
	assert_eq(String(raiz.get("nome_pipeiro")), "Kaeller do Morro", "16 letras")
	raiz.call("_definir_nome", "   ")
	assert_eq(String(raiz.get("nome_pipeiro")), "Pipeiro")
	raiz.call("_definir_nome", "KL")
	assert_true(_ler(PREF).contains("\"nome\":\"KL\""), "nome salvo")
	# perfil: tocar no cartão abre, mostra o nome e os números
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	(lobby.get("_perfil") as Control).gui_input.emit(ev)
	assert_eq(String(lobby.get("aba")), "perfil", "o cartão abre o perfil")
	var pf: Control = lobby.get("_pag_perfil")
	assert_eq((pf.find_child("NomePipeiro", true, false) as Label).text, "KL")
	var ms: Missoes = raiz.get("missoes")
	ms.notar("corte", 3.0)
	ms.notar("tempo_no_alto", 3725.0)
	pf.call("atualizar")
	var nums: Dictionary = pf.get("_numeros")
	assert_true(int((nums["t:corte"] as Label).text) >= 3, (nums["t:corte"] as Label).text)
	assert_true((nums["t:tempo_no_alto"] as Label).text.contains(":"), "tempo em h:mm")
	assert_true((nums["p"] as Label).text.contains("/"), "pipas x/y")
	# "Trocar nome" leva aos Ajustes > Jogo
	(pf.find_child("TrocarNome", true, false) as Button).pressed.emit()
	assert_eq(String(lobby.get("aba")), "ajustes")
	assert_eq(String(aj.get("parte")), "jogo")
	assert_not_null(aj.find_child("Nome", true, false) as LineEdit)
	raiz.call("_definir_nome", "Pipeiro")
	raiz.queue_free()
	_escrever(PREF, pref)


func test_apagar_progresso_dois_toques() -> void:
	var pref := _ler(PREF)
	var est := _ler(EST)
	var raiz := _cena()
	var e: Economia = raiz.get("economia")
	e.ganhar(5000)
	e.ganhar_xp(900)
	(raiz.get("missoes") as Missoes).notar("corte", 9.0)
	(raiz.get("_estatisticas") as Dictionary)["cortes"] = 9
	var lobby: Control = raiz.get("_lobby")
	lobby.call("abrir_ajustes", "conta")
	var aj: Control = lobby.get("_pag_ajustes")
	var b: Button = aj.find_child("Apagar", true, false)
	assert_not_null(b)
	b.pressed.emit()
	assert_true(int((raiz.get("economia") as Economia).kcoins) > 5000, "um toque não apaga")
	assert_true(b.text.contains("de novo"), b.text)
	b.pressed.emit()
	var e2: Economia = raiz.get("economia")
	assert_eq(e2.kcoins, Economia.INICIAL + Economia.BONUS_DO_DIA, "começou do zero (com o bônus do dia)")
	assert_eq(e2.xp, 0)
	assert_true((raiz.get("missoes") as Missoes).totais.is_empty(), "números zerados")
	assert_eq(int((raiz.get("_estatisticas") as Dictionary).get("cortes", -1)), 0, "recordes zerados")
	assert_true(e2.tem_pipa(int(Economia.kit_pipas()[0])), "ganha o kit de novo")
	assert_true(e2.carretel_jd > 0.0, "carretilha carregada")
	raiz.queue_free()
	_escrever(PREF, pref)
	_escrever(EST, est)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
