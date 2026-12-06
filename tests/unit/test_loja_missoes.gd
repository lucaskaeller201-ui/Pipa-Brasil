extends "res://tests/test_case.gd"
## D-181: dinheiro, lojinha e missões; mapa do Campo; "corte" das linhas.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const Bairro := preload("res://game/world/bairro.gd")


func _economia_limpa() -> Economia:
	var arq := "user://teste_carteira.json"
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	return Economia.new(arq)


func test_pipa_custa_70_centavos_e_compra_guarda() -> void:
	var e := _economia_limpa()
	assert_eq(e.centavos, Economia.INICIAL)
	var i := Economia.PIPAS_GRATIS + 3
	assert_false(e.tem_pipa(i))
	assert_eq(e.preco("pipa", i), 70, "pipa R$ 0,70")
	assert_eq(e.comprar("pipa", i), "")
	assert_true(e.tem_pipa(i))
	assert_eq(e.centavos, Economia.INICIAL - 70)
	var e2 := Economia.new("user://teste_carteira.json")
	e2.carregar()
	assert_true(e2.tem_pipa(i), "a compra fica guardada")
	assert_eq(e2.centavos, Economia.INICIAL - 70)


func test_sem_dinheiro_nao_compra() -> void:
	var e := _economia_limpa()
	e.centavos = 10
	var k := Estilos.LINHAS.size() - 1   # Escudo
	assert_true(Economia.preco_linha(k) > 10)
	assert_true(e.comprar("linha", k) != "", "falta dinheiro")
	assert_false(e.tem_linha(k))
	assert_eq(e.centavos, 10)


func test_linhas_mais_cortantes_e_protegidas_custam_mais() -> void:
	var gratis := 0
	for k in Estilos.LINHAS.size():
		if Economia.preco_linha(k) == 0:
			gratis += 1
	assert_true(gratis >= 6, "as linhas normais são de graça")
	var navalha := -1
	var linha10 := 2
	for k in Estilos.LINHAS.size():
		if String(Estilos.LINHAS[k]["nome"]) == "Linha Navalha":
			navalha = k
	assert_true(navalha >= 0)
	assert_true(float(Estilos.LINHAS[navalha]["corte"]) > 1.2, "navalha corta mais")
	assert_true(Economia.preco_linha(navalha) > Economia.preco_linha(linha10))


func test_corte_da_linha_gasta_mais_a_outra() -> void:
	var gastos: Array = []
	for corte in [1.0, 1.4]:
		var w := SimWorld.new()
		w.wind = WindField.new(5.0)
		var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
		var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(1.5, 0.0, 0.0), 30.0, 44.0, 0.0, true, 3.0)
		b.line.corte = corte
		var e := {"a": a, "b": b, "ma": a.line.rest_total() * 0.5, "mb": b.line.rest_total() * 0.5}
		w.combat.engagements.append(e)
		var ia := int(a.line.locate_material(float(e["ma"])).x)
		var ib := int(b.line.locate_material(float(e["mb"])).x)
		var st := LineContact.closest_params(a.line.pos[ia], a.line.pos[ia + 1], b.line.pos[ib], b.line.pos[ib + 1])
		var d := a.line.pos[ia].lerp(a.line.pos[ia + 1], st.x) - b.line.pos[ib].lerp(b.line.pos[ib + 1], st.y)
		for k in b.line.size():
			b.line.pos[k] += d
		b.line_rate = 3.0   # B corre linha
		e["f"] = 5.0
		w.combat._solve_engagements(1.0 / 60.0, 1.0)
		gastos.append(float(e.get("wa", 0.0)))
	print("      [corte] desgaste em A: corte 1,0 → %.4f · corte 1,4 → %.4f" % gastos)
	assert_true(gastos[1] > gastos[0] * 1.2, "linha mais cortante gasta mais a outra")


func test_missoes_em_sequencia_dao_dinheiro() -> void:
	var m := Missoes.new()
	var abertas := m.abertas()
	assert_eq(abertas.size(), Missoes.ABERTAS)
	assert_eq(String(abertas[0][0]), "alto1")
	m.notar("no_alto")
	assert_eq(m.concluidas_agora.size(), 1, "concluiu")
	assert_eq(int(m.concluidas_agora[0][2]), 50, "+R$ 0,50")
	assert_false(String(m.abertas()[0][0]) == "alto1", "a próxima abre")
	m.medir("linha_m", 30.0)
	m.medir("linha_m", 20.0)
	assert_near(float(m.progresso["linha50"]), 30.0, 1e-6, "guarda o maior")
	m.medir("linha_m", 55.0)
	assert_true(m.feitas.has("linha50"))
	var m2 := Missoes.new()
	m2.carregar(m.para_salvar())
	assert_true(m2.feitas.has("alto1") and m2.feitas.has("linha50"), "fica guardado")
	assert_true(Missoes.LISTA.size() >= 20, "muitas missões")


func test_som_da_missao_existe() -> void:
	var w := Economia.som_plim()
	assert_true(w.data.size() > 1000, "um plim curtinho, gerado sem arquivo")


func test_mapa_do_campo() -> void:
	var raiz := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	Bairro.criar(raiz, 7, 7, "campo")
	assert_true(Bairro.MAPAS.has("campo"))
	assert_not_null(raiz.find_child("Campo", true, false), "campo montado")
	var lim: Rect2 = Bairro.solidos.limites
	assert_true(lim.has_point(Vector2(Bairro.LOJA_POS.x, Bairro.LOJA_POS.z + 2.0)), "dá para andar até a lojinha")
	assert_true(lim.has_point(Vector2(0.0, 0.0)), "e na sua laje")
	# nenhuma casa no gramado
	var dentro := 0
	for c in Bairro.obstaculos.caixas:
		var mn: Vector3 = c[0]
		var mx: Vector3 = c[1]
		var meio := (mn + mx) * 0.5
		if absf(meio.x) < 15.0 and absf(meio.z - Bairro.CAMPO_CENTRO.z) < 25.0 and mx.y > 3.0 and Vector2(meio.x, meio.z).distance_to(Vector2(Bairro.LOJA_POS.x, Bairro.LOJA_POS.z)) > 3.0:
			dentro += 1
	assert_eq(dentro, 0, "o gramado fica livre (só a lojinha no meio)")
	raiz.queue_free()


func test_na_tela_dinheiro_missoes_e_loja() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	var eco: Economia = raiz.get("economia")
	var modo: FreeMode = raiz.get("modo")
	eco.centavos = 500
	assert_not_null(raiz.get("_dinheiro"), "botão do dinheiro e das missões")
	# pipa que não é sua e sem dinheiro: não equipa (D-183: com dinheiro, compra ali)
	var trancada := Economia.PIPAS_GRATIS + 5
	eco.pipas.erase(trancada)
	var antes := modo.you_style
	eco.centavos = 10
	raiz.set("_sel_modo", "pipa")
	raiz.set("_sel_marcada", trancada)
	raiz.call("_equipar")
	assert_eq(modo.you_style, antes, "trancada e sem dinheiro: não equipa")
	assert_true((raiz.get("_sel_equipar") as Button).text.begins_with("FALTA"), "o botão diz quanto falta")
	eco.centavos = 500
	# comprar na lojinha: paga, fica sua e já usa
	raiz.call("_comprar", "pipa", trancada)
	assert_true(eco.tem_pipa(trancada))
	assert_eq(eco.centavos, 430, "pagou R$ 0,70")
	assert_eq(modo.you_style, trancada, "e já usa")
	# missão concluída: dá dinheiro
	var m: Missoes = raiz.get("missoes")
	m.feitas.clear()
	m.notar("no_alto")
	raiz.call("_economia_por_quadro", 0.016)
	assert_eq(eco.centavos, 480, "+R$ 0,50 da missão")
	raiz.queue_free()


## D-183: escolhendo uma pipa que ainda não é sua, o botão diz COMPRAR com o
## preço e compra ali mesmo (antes não fazia nada e a pipa não subia).
func test_escolher_pipa_trancada_compra_e_segue() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	raiz.call("_jogar")
	var eco := Economia.new("user://teste_carteira_d183.json")
	raiz.set("economia", eco)
	var trancada := Economia.PIPAS_GRATIS + 3
	raiz.call("_abrir_pipas")
	raiz.call("_marcar_sem_toque", trancada)
	var botao: Button = raiz.get("_sel_equipar")
	assert_true(botao.text.begins_with("COMPRAR"), "o botão diz comprar (%s)" % botao.text)
	raiz.call("_equipar")
	assert_true(eco.tem_pipa(trancada), "comprou")
	assert_eq(eco.centavos, Economia.INICIAL - Economia.PRECO_PIPA, "pagou R$ 0,70")
	assert_eq(String(raiz.get("_sel_modo")), "linha", "seguiu para a linha")
	raiz.call("_marcar_sem_toque", 0)
	raiz.call("_equipar")
	assert_true(int(raiz.get("_lanc_fase")) >= 1, "começou a colocar no alto")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://teste_carteira_d183.json"))
	raiz.queue_free()
