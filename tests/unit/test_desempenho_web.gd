extends "res://tests/test_case.gd"
## D-164: o que derrubava o FPS e a memória no iPhone: desenhos demais (mini
## mapa, miniaturas, peças do cenário, faixas de sombra), avoadas paradas que
## nunca saíam e pipas removidas que ficavam guardadas.

const Bairro := preload("res://game/world/bairro.gd")


## O lote 2D junta polígonos e linhas em triângulos (um desenho só).
func test_lote_2d_junta_em_triangulos() -> void:
	var l := Lote2D.new()
	l.poligono(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10)]), Color.RED)
	l.linha(Vector2(0, 0), Vector2(5, 5), Color.WHITE, 2.0)
	l.circulo(Vector2(20, 20), 4.0, Color.BLUE, 12)
	assert_eq(l.idx.size(), (2 + 2 + 10) * 3, "quadrado, linha e círculo viram triângulos")
	assert_eq(l.pts.size(), l.cores.size(), "uma cor por ponto")


## O morro monta com poucas peças: materiais iguais (menos a cor) juntos e
## blocos de 128 m (eram ~800 peças: cada uma um desenho no navegador).
func test_cenario_com_poucas_pecas() -> void:
	Bairro.celular = true
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 7, 7, "morro")
	var juntas := raiz.find_children("Juntas*", "MeshInstance3D", true, false).size()
	var soltas := 0
	for no in raiz.find_children("*", "MeshInstance3D", true, false):
		if String(no.name).begins_with("@"):
			soltas += 1
	print("      [cenário] peças juntadas %d, malhas soltas %d" % [juntas, soltas])
	assert_true(juntas < 320, "poucas peças juntadas (eram ~770)")
	assert_true(soltas < 150, "poucas malhas soltas (eram ~530)")
	raiz.free()
	Bairro.celular = false


## Cor lisa e textura repetida viram um material só (a cor vai nos pontos).
func test_materiais_iguais_menos_a_cor_viram_um() -> void:
	var a := StandardMaterial3D.new()
	a.albedo_color = Color.RED
	var b := StandardMaterial3D.new()
	b.albedo_color = Color.BLUE
	var ra: Array = Bairro._material_comum(a)
	var rb: Array = Bairro._material_comum(b)
	assert_true(ra[0] == rb[0], "um material só")
	assert_eq(ra[1], Color.RED, "a cor de cada um vai nos pontos")
	var t := StandardMaterial3D.new()
	t.albedo_color = Color.RED
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	assert_true(Bairro._material_comum(t)[0] == t, "transparente fica como está")


## A avoada parada em cima de uma laje (não vira "perdida": isso é só no
## chão) sai depois de PARADA_SOME; e há limite de avoadas soltas.
func test_avoada_parada_sai_e_ha_limite() -> void:
	var modo := FreeMode.new(1, 7, true)
	modo.world.obstacles = Obstacles.new()
	for k in 600:
		modo.update(1.0 / 60.0)
	# uma laje grande embaixo de onde as pipas estão
	var bot: Flyer = modo.players[1]["flyer"]
	var p := bot.kite.position
	modo.world.obstacles.add_caixa(Vector3(p.x, 3.0, p.z), Vector3(60.0, 6.0, 60.0))
	bot.cut_line(2)
	bot.tag = -1   # vira avoada de ninguém (no jogo, quando o dono sobe outra)
	modo.players[1]["flyer"] = null
	var saiu := false
	var parada_max := 0.0
	for k in roundi((maxf(FreeMode.PARADA_SOME, FreeMode.SOME_PERDIDA) + 40.0) * 60.0):
		modo.update(1.0 / 60.0)
		parada_max = maxf(parada_max, float(modo._parada.get(bot, 0.0)))
		if not modo.world.flyers.has(bot):
			saiu = true
			break
	print("      [parada] saiu: %s (parada no máximo %.0f s; perdida %s)" % [saiu, parada_max, bot.lost])
	assert_true(saiu, "a avoada parada na laje saiu")
	# limite de soltas
	for k in FreeMode.MAX_AVOADAS + 3:
		var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), Vector3(5.0 + k * 3.0, 0.0, 5.0), 20.0)
		av.tag = -1
		av.cut_line(2)
	for k in 30:
		modo.update(1.0 / 60.0)
	var soltas := 0
	for f in modo.world.flyers:
		if (f as Flyer).tag < 0 and not modo._agendada(f):
			soltas += 1
	assert_true(soltas <= FreeMode.MAX_AVOADAS, "no máximo %d avoadas soltas (%d)" % [FreeMode.MAX_AVOADAS, soltas])


## O combate esquece a pipa removida (antes ficava guardada para sempre).
func test_combate_esquece_pipa_removida() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 20.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(3, 0, 0), 20.0)
	w.combat._cut_acc[b] = 1.0
	w.combat._embolo_formando[[a, b]] = 0.5
	w.combat._tangle[[b, a, b.line]] = 0.3
	w.remove_flyer(b)
	assert_false(w.combat._cut_acc.has(b))
	assert_true(w.combat._embolo_formando.is_empty(), "embolo em formação esquecido")
	assert_true(w.combat._tangle.is_empty(), "enrosco esquecido")


## D-166: o boneco anda a mesma distância com 60 ou 20 quadros por segundo
## (quadro longo é dividido em passos curtos).
func test_andar_igual_com_qualquer_fps() -> void:
	var Andador: GDScript = load("res://game/movimento/andador.gd")
	var distancias: Array = []
	for fps in [60.0, 20.0]:
		var a = Andador.new(MundoSolido.new(), Vector3.ZERO)
		for k in roundi(2.0 * fps):
			a.passo(Vector2(0.0, -1.0), 1.0 / fps)
		distancias.append(absf((a.pos as Vector3).z))
	print("      [andar] 60 fps: %.2f m · 20 fps: %.2f m em 2 s" % [distancias[0], distancias[1]])
	assert_true(absf(float(distancias[0]) - float(distancias[1])) < 0.05 * float(distancias[0]), "mesma distância")


## D-166: a luz do céu (calculada a cada quadro porque as nuvens andam) usa só
## o degradê; sem "return" no meio (no navegador o céu ficava preto).
func test_ceu_leve_na_luz_do_ceu() -> void:
	var cod := FileAccess.get_file_as_string("res://game/world/shaders/ceu.gdshader")
	assert_true(cod.contains("AT_CUBEMAP_PASS"), "o cálculo da luz do céu é simples")
	var sky := cod.substr(cod.find("void sky()"))
	assert_false(sky.contains("return"), "sem return na função do céu")


## D-169: avoadas no aparo dos bots contam no limite, e a presa balançando no
## vento (sem sair de PARADA_RAIO) conta como parada e sai depois de
## PARADA_SOME. A do seu aparo fica.
func test_avoadas_nao_se_acumulam() -> void:
	var modo := FreeMode.new(3, 7, false)
	for k in 300:
		modo.update(1.0 / 60.0)
	var bot: Flyer = modo.players[1]["flyer"]
	var avs: Array = []
	for k in FreeMode.MAX_AVOADAS + 3:
		var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), Vector3(5.0 + k * 3.0, 0.0, 5.0), 20.0)
		av.tag = -1
		av.cut_line(2)
		av.caught_by = bot   # no aparo do bot
		avs.append(av)
	for k in 30:
		modo.update(1.0 / 60.0)
	var no_jogo := 0
	for av in avs:
		if modo.world.flyers.has(av) and not modo._agendada(av):
			no_jogo += 1
	print("      [avoadas] no aparo dos bots: %d de %d ficaram (limite %d)" % [no_jogo, avs.size(), FreeMode.MAX_AVOADAS])
	assert_true(no_jogo <= FreeMode.MAX_AVOADAS, "as do aparo dos bots contam no limite")


func test_presa_balancando_sai() -> void:
	var modo := FreeMode.new(1, 7, false)
	var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), Vector3(5.0, 0.0, 5.0), 20.0)
	av.tag = -1
	av.cut_line(2)
	var centro := av.kite.position
	var saiu_em := -1.0
	for k in roundi((FreeMode.PARADA_SOME + 5.0) * 60.0):
		# presa num fio: balança 1 m para os lados, rápido, sem sair do lugar
		var t := k / 60.0
		av.kite.reset_pose(centro + Vector3(sin(t * 6.0), 0.0, 0.0), Quaternion.IDENTITY)
		modo.update(1.0 / 60.0)
		if not modo.world.flyers.has(av):
			saiu_em = t
			break
	print("      [avoadas] presa balançando saiu em %.1f s" % saiu_em)
	assert_true(saiu_em > 0.0 and saiu_em < FreeMode.PARADA_SOME + 3.0, "presa balançando sai")


func test_sua_aparada_nao_sai() -> void:
	var modo := FreeMode.new(1, 7, false)
	var eu: Flyer = modo.you()
	if eu == null:
		return
	var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), Vector3(5.0, 0.0, 5.0), 20.0)
	av.tag = -1
	av.cut_line(2)
	av.caught_by = eu
	var centro := av.kite.position
	for k in roundi((FreeMode.PARADA_SOME + 5.0) * 60.0):
		av.kite.reset_pose(centro, Quaternion.IDENTITY)
		modo.update(1.0 / 60.0)
	assert_true(modo.world.flyers.has(av), "a do seu aparo fica")



## D-169: pedaços de linha soltos saem depois de LINHA_SOLTA_SOME.
func test_linha_solta_sai_com_o_tempo() -> void:
	var modo := FreeMode.new(1, 7, false)
	var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(0, 10, 0), Vector3(5, 10, 0), 5, 0.001, 0.0, 0.001, 1.0)
	modo.world.loose_chains.append(c)
	var saiu_em := -1.0
	for k in roundi((FreeMode.LINHA_SOLTA_SOME + 5.0) * 60.0):
		modo.update(1.0 / 60.0)
		if not modo.world.loose_chains.has(c):
			saiu_em = k / 60.0
			break
	print("      [linhas soltas] saiu em %.1f s" % saiu_em)
	assert_true(saiu_em > FreeMode.LINHA_SOLTA_SOME - 1.0, "fica um tempo para ser vista")
	assert_true(saiu_em > 0.0, "e depois sai")


## D-169 fase 2: Ultra eficiente (30 FPS no celular) e Clássico (o Ultra de
## antes, 60 FPS). O limite é só do desenho: a física continua a 60 passos
## por segundo (2 por quadro, com folga de 3 para compensar atraso).
func test_ultra_eficiente_e_classico() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	raiz.set("_celular_arg", true)
	raiz.set("_graficos", "ultra")
	raiz.set("_no_lobby", false)   # D-202: no menu é 15 (descanso); jogando, o limite escolhido
	raiz.set("_limite_fps", 30)
	raiz.call("_aplicar_graficos")
	assert_eq(Engine.max_fps, 30, "D-248: limite de 30 escolhido")
	raiz.set("_limite_fps", 60)
	raiz.call("_aplicar_graficos")
	assert_eq(Engine.max_fps, 60, "D-248: 60 (o padrão; era 30 fixo)")
	assert_eq(Engine.max_physics_steps_per_frame, 2, "D-173: sem passo extra (afundava o FPS)")
	assert_eq(Engine.physics_ticks_per_second, 60, "física com a mesma frequência")
	assert_near(raiz.get_viewport().scaling_3d_scale, 1.0, 1e-4, "resolução do Ultra no celular (D-223: 0,66; D-243: 0,85; D-244: 1,0)")
	assert_eq(raiz.get_viewport().msaa_3d, Viewport.MSAA_4X, "D-243: antisserrilhado que funciona na Web (o FXAA não existe no Compatibility); D-251: 4×")
	raiz.set("_graficos", "classico")
	raiz.call("_aplicar_graficos")
	assert_eq(Engine.max_fps, 60, "Clássico: o limite escolhido (60)")
	assert_eq(Engine.max_physics_steps_per_frame, 2, "Clássico: como antes")
	assert_near(raiz.get_viewport().scaling_3d_scale, 1.0, 1e-4, "mesmo visual do Ultra")
	# D-202: no menu (ou pausado), 15 quadros por segundo no celular
	raiz.set("_no_lobby", true)
	raiz.call("_fps_descanso")
	assert_eq(Engine.max_fps, 15, "no menu o celular descansa (15 FPS)")
	assert_eq(String(raiz.call("_nivel")), "ultra")
	Engine.max_fps = 0
	Engine.max_physics_steps_per_frame = 3
	raiz.queue_free()


## D-171 fase 3: com a tela de escolha cobrindo tudo, trânsito e bichos param
## (o 3D já não era desenhado); a física das pipas continua.
func test_tela_de_escolha_para_transito_e_bichos() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	raiz.call("_process", 0.016)
	var tr: Node = raiz.get("_trafego")
	var sel: Control = raiz.get("_selecao")
	assert_true(tr.is_processing(), "jogando: o trânsito anda")
	sel.visible = true
	sel.modulate.a = 1.0
	var modo: FreeMode = raiz.get("modo")
	var t0 := modo.world.time
	raiz.call("_physics_process", 1.0 / 60.0)
	raiz.call("_process", 0.016)
	assert_false(tr.is_processing(), "tela de escolha cobrindo: trânsito parado")
	assert_true(modo.world.time > t0, "a física continua")
	sel.visible = false
	raiz.call("_process", 0.016)
	assert_true(tr.is_processing(), "voltou: o trânsito anda")
	raiz.queue_free()


## D-173: no morro dá para descer a rua só um trecho (não até os prédios da
## praia lá embaixo).
func test_morro_desce_a_rua_so_um_trecho() -> void:
	var antes := Bairro.no_morro
	Bairro.no_morro = true
	var fim: Vector2 = Bairro.ESTRADA_MORRO[Bairro.ESTRADA_MORRO.size() - 1]
	var c := Bairro.ajustar_morro(fim)
	var limite := Bairro.MORRO_PLATO.position.y - Bairro.MORRO_DESCIDA
	print("      [morro] fim da rua z=%.0f → fica em z=%.1f (limite %.0f)" % [fim.y, c.y, limite])
	assert_true(c.y >= limite - 0.01, "não desce até a praia")
	# D-232: dentro do platô anda normal; fora, fica na beira (sem teletransporte)
	var meio := Vector2(10.0, 0.0)
	assert_eq(Bairro.ajustar_morro(meio), meio, "no platô anda normal")
	var beira := Bairro.ajustar_morro(Vector2(80.0, -120.0))
	assert_true(beira.distance_to(Vector2(80.0, -76.0)) < 0.01, "fora do platô fica na beira mais perto (%s)" % beira)
	Bairro.no_morro = antes


## D-298: as caídas no chão também contam no limite (saem primeiro as mais
## longe de você); a caída longe sai logo; a perto fica para xepar.
func test_caidas_contam_no_limite_d298() -> void:
	var modo := FreeMode.new(1, 7, false)
	for k in 60:
		modo.update(1.0 / 60.0)
	var eu: Flyer = modo.you()
	var caidas: Array = []
	for k in FreeMode.MAX_AVOADAS + 4:
		# metade perto de você (20 m), metade longe (150 m)
		var dist := 20.0 if k % 2 == 0 else 150.0
		var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), eu.hand_position + Vector3(dist, 0.0, 3.0 * k), 20.0)
		av.tag = -1
		av.cut_line(2)
		av.lost = true
		caidas.append(av)
	for k in 30:
		modo.update(1.0 / 60.0)
	var ficaram := 0
	var perto_ficaram := 0
	for av in caidas:
		if modo.world.flyers.has(av):
			ficaram += 1
			if (av as Flyer).kite.position.distance_to(eu.hand_position) < FreeMode.PERDIDA_PERTO:
				perto_ficaram += 1
	print("      [avoadas] caídas: %d de %d ficaram (%d perto)" % [ficaram, caidas.size(), perto_ficaram])
	assert_true(ficaram <= FreeMode.MAX_AVOADAS, "caídas contam no limite")
	assert_true(perto_ficaram >= 3, "as perto de você ficam para xepar")
	# física pesada: o limite cai para 3
	modo.max_avoadas = FreeMode.MAX_AVOADAS_LEVE
	for k in 30:
		modo.update(1.0 / 60.0)
	ficaram = 0
	for av in caidas:
		if modo.world.flyers.has(av):
			ficaram += 1
	assert_true(ficaram <= FreeMode.MAX_AVOADAS_LEVE, "limite leve (%d)" % ficaram)


func test_limite_baixa_com_fisica_pesada_d298() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	var modo = raiz.get("modo")
	for k in 10:
		raiz.call("_ajustar_avoadas", 30.0)
	assert_eq(int(modo.max_avoadas), FreeMode.MAX_AVOADAS_LEVE, "física pesada: limite 3")
	for k in 20:
		raiz.call("_ajustar_avoadas", 3.0)
	assert_eq(int(modo.max_avoadas), FreeMode.MAX_AVOADAS, "física leve: volta a 5")
	raiz.free()
