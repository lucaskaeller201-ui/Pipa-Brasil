extends "res://tests/test_case.gd"
## D-273: Kcoins, kit do começo, preços, compra, mochila, diárias e a
## carteira antiga virando Kcoins.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const Vitrine := preload("res://game/ui/vitrine.gd")
const ARQ := "user://teste_carteira_d273.json"


func _limpa() -> Economia:
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	return Economia.new(ARQ)


func test_kit_tem_15_pipas_variadas() -> void:
	var kit := Economia.kit_pipas()
	assert_eq(kit.size(), 15, "15 pipas")
	var n := {"basica": 0, "bonita": 0, "grande": 0}
	for i in kit:
		n[Economia.categoria_pipa(int(i))] += 1
	assert_eq(n["basica"], 8, "básicas")
	assert_eq(n["bonita"], 5, "com estampa")
	assert_eq(n["grande"], 2, "grandes com rabiola grande")
	assert_eq(Economia.kit_linhas().size(), 2, "duas linhas simples")
	for k in Economia.kit_linhas():
		assert_true(Economia.preco_linha(int(k)) <= 80, "não começa com a melhor linha")


func test_precos_das_pipas() -> void:
	# D-332: o preço vem da raridade (Comum 70, Rara 90, Épica 200, Lendária
	# 600, Ultimate 2000; a Ultra Lendária não está na loja)
	for i in Estilos.ESTILOS.size():
		var p := Economia.preco_pipa(i)
		assert_eq(p, [70, 90, 200, 600, 2000, 0][Economia.raridade(i)], "pipa %d" % i)
		match Economia.categoria_pipa(i):
			"basica":
				assert_true(Economia.raridade(i) in [0, 3, 4], "básica: comum (ou metal/cristal especial)")
			"grande":
				assert_true(Economia.raridade(i) >= 2, "grande: épica ou mais")


func test_comprar_com_e_sem_dinheiro() -> void:
	var e := _limpa()
	var grande := -1
	for i in Estilos.ESTILOS.size():
		if Economia.categoria_pipa(i) == "grande" and not e.tem_pipa(i):
			grande = i
			break
	assert_true(grande >= 0)
	e.kcoins = 150
	var erro := e.comprar("pipa", grande)
	assert_true(erro.contains("Faltam 50"), "falta dinheiro (%s)" % erro)
	assert_false(e.tem_pipa(grande))
	e.ganhar(60)
	assert_eq(e.comprar("pipa", grande), "", "agora dá")
	assert_true(e.tem_pipa(grande))
	assert_eq(e.kcoins, 10, "pagou 200")
	var e2 := Economia.new(ARQ)
	e2.carregar()
	assert_true(e2.tem_pipa(grande), "fica guardado")
	assert_eq(e2.kcoins, 10)


func test_carteira_antiga_vira_kcoins() -> void:
	var e := _limpa()
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	f.store_string(JSON.stringify({"xp": 400, "centavos": 200, "pipas": [140], "linhas": [9], "rabiolas": [0, 1]}))
	f = null
	e.carregar()
	assert_true(e.migrou, "migrou")
	assert_true(e.tem_pipa(140), "a pipa que usava fica")
	assert_true(e.tem_linha(9), "a linha que usava fica")
	for i in Economia.kit_pipas():
		assert_true(e.tem_pipa(int(i)), "e o kit")
	assert_eq(e.kcoins, Economia.INICIAL + 30 * (Economia.nivel_de(400) - 1), "saldo pelo nível")
	assert_eq(e.xp, 400, "o XP continua")


func test_bonus_do_dia_uma_vez() -> void:
	var e := _limpa()
	assert_eq(e.bonus_do_dia("2026-12-16"), Economia.BONUS_DO_DIA)
	assert_eq(e.bonus_do_dia("2026-12-16"), 0, "no mesmo dia, uma vez")
	assert_eq(e.bonus_do_dia("2026-12-17"), Economia.BONUS_DO_DIA, "no outro dia de novo")


func test_diarias_do_dia_e_bonus() -> void:
	var m := Missoes.new()
	m.atualizar_dia("2026-12-16")
	assert_eq(m.diarias.size(), 3)
	var tipos := {}
	for k in m.diarias:
		tipos[String(Missoes.DIARIAS[int(k)][0])] = true
	assert_eq(tipos.size(), 3, "3 tipos diferentes")
	var m2 := Missoes.new()
	m2.atualizar_dia("2026-12-16")
	assert_eq(m2.diarias, m.diarias, "o mesmo dia, as mesmas diárias")
	# fazer as 3: cada uma dá XP e Kcoins, e as 3 dão o bônus
	m.feitas = {}
	for k in m.diarias.duplicate():
		var d: Array = Missoes.DIARIAS[int(k)]
		if String(d[0]) == "linha_m":
			m.medir("linha_m", float(d[1]))
		else:
			m.notar(String(d[0]), float(d[1]))
	var diarias_feitas := 0
	var bonus := false
	for c in m.concluidas_agora:
		if bool(c[4]):
			if String(c[0]) == "diarias_todas":
				bonus = true
				assert_eq(int(c[3]), Missoes.BONUS_DIARIAS[1])
			else:
				diarias_feitas += 1
				assert_true(int(c[2]) > 0 and int(c[3]) > 0, "XP e Kcoins")
	assert_eq(diarias_feitas, 3)
	assert_true(bonus, "bônus das 3")
	var m3 := Missoes.new()
	m3.carregar(m.para_salvar())
	assert_eq(m3.feitas_d.size(), 3, "fica guardado")
	m3.atualizar_dia("2026-12-17")
	assert_eq(m3.feitas_d.size(), 0, "dia novo, diárias novas")


func test_loja_e_mochila_no_jogo() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	raiz.set("economia", _limpa())
	var eco: Economia = raiz.get("economia")
	var loja: Control = Vitrine.new(raiz, true)
	var mochila: Control = Vitrine.new(raiz, false)
	raiz.add_child(loja)
	raiz.add_child(mochila)
	assert_eq(loja.call("itens").size(), Estilos.ESTILOS.size(), "a loja mostra todas as pipas")
	assert_eq(mochila.call("itens").size(), 15, "a mochila só as suas")
	loja.set("filtro", "grande")
	for i in loja.call("itens"):
		assert_eq(Economia.categoria_pipa(int(i)), "grande", "filtro das grandes")
	# comprar pela vitrine: tira os Kcoins, equipa e entra na mochila
	var basica := -1
	for i in Estilos.ESTILOS.size():
		if Economia.categoria_pipa(i) == "basica" and not eco.tem_pipa(i):
			basica = i
			break
	var modo_l: FreeMode = raiz.get("modo")
	var estilo_antes := modo_l.you_style
	loja.set("filtro", "")
	loja.call("recarregar")
	loja.call("marcar", basica)
	loja.call("_apertou_acao")
	assert_true(eco.tem_pipa(basica), "comprou")
	assert_eq(eco.kcoins, Economia.INICIAL - 70)
	assert_eq((raiz.get("modo") as FreeMode).you_style, basica, "e já equipou")
	mochila.call("recarregar")
	assert_eq(mochila.call("itens").size(), 16, "entrou na mochila")
	modo_l.you_style = estilo_antes   # não deixa a escolha do teste guardada
	raiz.call("_salvar_preferencias")
	raiz.queue_free()


func test_mochila_dentro_da_partida() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	raiz.set("economia", _limpa())
	raiz.call("_jogar")
	var botao := raiz.find_child("BotaoMochila", true, false) as Button
	assert_not_null(botao, "o botão da mochila na partida")
	botao.pressed.emit()
	var painel: Control = raiz.get("_painel_mochila")
	assert_true(painel.visible, "abre a mochila")
	var v: Control = raiz.get("_vitrine_mochila")
	assert_eq(v.call("itens").size(), 15, "só as suas")
	raiz.queue_free()
