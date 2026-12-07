extends "res://tests/test_case.gd"
## D-181: lojinha e missões; mapa do Campo; "corte" das linhas.
## D-195: sem dinheiro (tudo liberado); missões e ações dão XP e nível.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const Bairro := preload("res://game/world/bairro.gd")


func _economia_limpa() -> Economia:
	var arq := "user://teste_carteira.json"
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	return Economia.new(arq)


## D-195: sem dinheiro: tudo liberado.
func test_tudo_liberado() -> void:
	var e := _economia_limpa()
	for i in Estilos.ESTILOS.size():
		assert_true(e.tem_pipa(i), "pipa %d liberada" % i)
		assert_eq(e.preco("pipa", i), 0)
	for k in Estilos.LINHAS.size():
		assert_true(e.tem_linha(k), "linha %d liberada" % k)
		assert_eq(e.preco("linha", k), 0)
	for k in Estilos.RABIOLAS.size():
		assert_true(e.tem_rabiola(k))
		assert_eq(e.preco("rabiola", k), 0)


## D-195: XP, níveis e títulos.
func test_xp_niveis_e_titulos() -> void:
	assert_eq(Economia.nivel_de(0), 1)
	assert_eq(Economia.nivel_de(99), 1)
	assert_eq(Economia.nivel_de(100), 2, "100 XP: nível 2")
	assert_eq(Economia.nivel_de(250), 3, "+150: nível 3")
	assert_eq(Economia.xp_no_nivel(260), 10)
	assert_eq(Economia.titulo(1), "Moleque da laje")
	assert_eq(Economia.titulo(10), "Lenda do céu")
	assert_eq(Economia.titulo(99), "Lenda do céu", "depois do 10 continua Lenda")
	var e := _economia_limpa()
	assert_false(e.ganhar_xp(60))
	assert_true(e.ganhar_xp(50), "passou de 100: subiu")
	var e2 := Economia.new("user://teste_carteira.json")
	e2.carregar()
	assert_eq(e2.xp, 110, "o XP fica guardado")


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
		e["idade"] = KiteCombatSystem.RELO_AQUECE   # D-192: relô já "esquentado"
		w.combat._solve_engagements(1.0 / 60.0, 1.0)
		gastos.append(float(e.get("wa", 0.0)))
	print("      [corte] desgaste em A: corte 1,0 → %.4f · corte 1,4 → %.4f" % gastos)
	assert_true(gastos[1] > gastos[0] * 1.2, "linha mais cortante gasta mais a outra")


func test_missoes_em_sequencia_dao_xp() -> void:
	var m := Missoes.new()
	var abertas := m.abertas()
	assert_eq(abertas.size(), Missoes.ABERTAS)
	assert_eq(String(abertas[0][0]), "alto1")
	m.notar("no_alto")
	assert_eq(m.concluidas_agora.size(), 1, "concluiu")
	assert_eq(int(m.concluidas_agora[0][2]), 50, "+50 XP")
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


func test_na_tela_nivel_missoes_e_ranking() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	raiz.set("economia", _economia_limpa())
	var eco: Economia = raiz.get("economia")
	var modo: FreeMode = raiz.get("modo")
	var botao: Button = raiz.get("_dinheiro")
	raiz.call("_economia_por_quadro", 0.016)
	assert_true(botao.text.begins_with("Nv 1"), "o botão mostra o nível (%s)" % botao.text)
	assert_false(botao.text.contains("R$"), "sem dinheiro na tela")
	# qualquer pipa: escolhe e já é a sua
	var ultima := Estilos.ESTILOS.size() - 1
	raiz.call("_abrir_pipas")
	raiz.call("_marcar_sem_toque", ultima)
	assert_eq((raiz.get("_sel_equipar") as Button).text, "EQUIPAR PIPA", "nada de comprar")
	raiz.call("_equipar")
	assert_eq(modo.you_style, ultima, "equipou")
	# missão concluída: dá XP
	var m: Missoes = raiz.get("missoes")
	m.feitas.clear()
	m.notar("no_alto")
	raiz.call("_economia_por_quadro", 0.016)
	assert_eq(eco.xp, 50, "+50 XP da missão")
	# cortar dá XP e sobe de nível
	raiz.call("_xp", 60)
	assert_eq(Economia.nivel_de(eco.xp), 2, "subiu para o nível 2")
	raiz.call("_economia_por_quadro", 0.016)
	assert_true(botao.text.begins_with("Nv 2"), botao.text)
	var rk := String(raiz.call("_texto_ranking"))
	assert_true(rk.contains("Você"), "ranking com você")
	assert_true(rk.contains("RANKING"), rk)
	raiz.queue_free()
