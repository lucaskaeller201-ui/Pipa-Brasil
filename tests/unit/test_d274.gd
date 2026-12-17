extends "res://tests/test_case.gd"
## D-274: carretilha com jardas: capacidade, rolos de linha na mochila,
## recarregar, perder a linha no corte e o limite de linha no ar.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const ARQ := "user://teste_carteira_d274.json"


func _limpa() -> Economia:
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	return Economia.new(ARQ)


func _linha(nome: String) -> int:
	for k in Estilos.LINHAS.size():
		if String(Estilos.LINHAS[k]["nome"]) == nome:
			return k
	return -1


func test_comeca_com_a_compacta_cheia() -> void:
	var e := _limpa()
	var l10 := _linha("Linha 10 Amarela")
	var l4 := _linha("Linha 4 Branca")
	assert_eq(e.carretilha, 0)
	assert_eq(e.capacidade(), 1000, "Compacta: 1000 jardas")
	assert_eq(e.carretel_tipo, l10, "com a linha 10")
	assert_near(e.carretel_jd, 1000.0, 0.01, "cheia")
	assert_eq(int(e.estoque[l10]), 1000, "e mais um rolo de linha 10")
	assert_eq(int(e.estoque[l4]), 2000, "e dois de linha 4")
	assert_true(e.tem_linha(l10) and e.tem_linha(l4))
	assert_near(e.max_linha_m(), 914.4, 0.1, "no ar vai até ~914 m")


func test_perder_e_recarregar() -> void:
	var e := _limpa()
	var l10 := _linha("Linha 10 Amarela")
	e.perder_linha(900.0)
	assert_near(e.carretel_jd, 100.0, 0.01, "cortaram: sobraram 100 jardas")
	assert_true(e.pode_recarregar())
	assert_eq(e.recarregar(), 900, "recarregou 900")
	assert_near(e.carretel_jd, 1000.0, 0.01)
	assert_eq(int(e.estoque[l10]), 100, "sobrou 100 na mochila")
	assert_false(e.pode_recarregar(), "cheia")
	e.perder_linha(5000.0)
	assert_near(e.carretel_jd, 0.0, 0.01, "não fica negativo")
	assert_eq(e.recarregar(), 100, "só o que tinha")
	assert_false(e.pode_recarregar(), "acabou a linha 10")


func test_trocar_a_linha_da_carretilha() -> void:
	var e := _limpa()
	var l10 := _linha("Linha 10 Amarela")
	var l4 := _linha("Linha 4 Branca")
	e.perder_linha(400.0)
	e.carregar_linha(l4)
	assert_eq(e.carretel_tipo, l4)
	assert_near(e.carretel_jd, 1000.0, 0.01, "cheia de linha 4")
	assert_eq(int(e.estoque[l4]), 1000, "um rolo de linha 4 entrou")
	assert_eq(int(e.estoque[l10]), 1600, "os 600 da linha 10 voltaram para a mochila")


func test_comprar_rolo_e_carretilha_maior() -> void:
	var e := _limpa()
	var l10 := _linha("Linha 10 Amarela")
	e.kcoins = 1000
	assert_eq(e.preco("linha", l10), Economia.preco_linha(l10), "linha que já é sua: compra mais um rolo")
	assert_eq(e.comprar("linha", l10), "")
	assert_eq(int(e.estoque[l10]), 2000, "+1000 jardas")
	assert_eq(e.comprar("carretilha", 2), "", "Catraca Sport")
	assert_eq(e.kcoins, 1000 - Economia.preco_linha(l10) - 300)
	e.equipar_carretilha(2)
	assert_eq(e.capacidade(), 2000)
	assert_near(e.carretel_jd, 2000.0, 0.01, "encheu com a da mochila")
	assert_eq(int(e.estoque[l10]), 1000)
	e.equipar_carretilha(0)
	assert_near(e.carretel_jd, 1000.0, 0.01, "na menor: o que não cabe volta")
	assert_eq(int(e.estoque[l10]), 2000)
	var e2 := Economia.new(ARQ)
	e2.carregar()
	assert_true(e2.carretilhas.has(2), "fica guardado")
	assert_eq(int(e2.estoque[l10]), 2000)


func test_carteira_da_0_100_vira_rolos() -> void:
	var e := _limpa()
	var l4 := _linha("Linha 4 Branca")
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	f.store_string(JSON.stringify({"versao": 273, "xp": 100, "kcoins": 500, "pipas": [0, 1], "linhas": [l4, 8], "rabiolas": [0, 1]}))
	f = null
	e.carregar()
	assert_eq(e.kcoins, 500, "os Kcoins ficam")
	assert_eq(int(e.estoque[l4]), 1000, "cada linha sua vira um rolo")
	assert_eq(int(e.estoque[8]), 1000)
	assert_eq(e.carretel_tipo, -1, "a carretilha é carregada no jogo com a linha que você usa")


func test_limite_da_carretilha_na_mao() -> void:
	var p := Pilot.new()
	p.max_line = 20.0
	var inp := PilotInput.new()
	inp.free_spool = true
	var comp := 15.0
	for k in 600:
		var d := p.update(1.0 / 120.0, k / 120.0, inp, Vector3(0, 0.5, -1).normalized(), 30.0, comp)
		comp += d
	assert_near(comp, 20.0, 0.01, "não passa do que tem na carretilha")
	p.max_line = 10.0
	var d2 := p.update(1.0 / 120.0, 6.0, inp, Vector3(0, 0.5, -1).normalized(), 30.0, comp)
	assert_true(d2 >= -1e-6, "o limite menor não puxa a linha que já está fora")


func test_linha_comprida_com_pedacos_maiores() -> void:
	var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3.ZERO, Vector3(0, 0, -100), 80, 0.2, 1e-4, 0.001, 1.1)
	var por_m := c.mass_per_particle / c.rest_length
	var antes := c.rest_length
	c.segmento_para(300.0)
	assert_near(c.rest_length, 2.5, 1e-6, "pedaços de 2,5 m")
	assert_near(c.mass_per_particle / c.rest_length, por_m, 1e-9, "a mesma massa por metro")
	c.segmento_para(230.0)
	assert_near(c.rest_length, 2.5, 1e-6, "entre 200 e 260 m não muda (sem ficar trocando)")
	c.segmento_para(150.0)
	assert_near(c.rest_length, antes, 1e-6, "volta ao normal")


func test_no_jogo_corte_perde_linha_e_carretilha_vazia_nao_sobe() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	var e := _limpa()
	raiz.set("economia", e)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	modo.you_line = e.carretel_tipo
	# carretilha vazia: não começa a colocar no alto
	e.carretel_jd = 0.0
	raiz.call("_colocar_no_alto_animado")
	assert_eq(int(raiz.get("_lanc_fase")), 0, "vazia: não sobe")
	e.carretel_jd = 1000.0
	# no alto com 60 m de linha; cortam no meio: perde o pedaço da pipa
	modo.launch_you(modo.you_style, modo.you_line)
	var eu: Flyer = modo.you()
	for k in 30:
		eu.line.change_length(2.0)
	var total := eu.line.rest_total()
	raiz.call("_economia_por_quadro", 0.016)
	assert_near(eu.pilot.max_line, 914.4, 0.1, "o limite vem da carretilha")
	eu.cut_line(eu.line.size() / 2, 0.5)
	var foi := eu.trailing_line.rest_total()
	raiz.call("_economia_por_quadro", 0.016)
	assert_near(e.carretel_jd, 1000.0 - foi / Economia.M_POR_JARDA, 0.5, "perdeu as jardas do pedaço da pipa (%.0f de %.0f m)" % [foi, total])
	raiz.call("_economia_por_quadro", 0.016)
	assert_near(e.carretel_jd, 1000.0 - foi / Economia.M_POR_JARDA, 0.5, "só uma vez")
	raiz.queue_free()
