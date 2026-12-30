extends "res://tests/test_case.gd"
## D-354: rabiola amarrada na ponta de baixo do desenho; emotes (poses que
## não atravessam o corpo, a roda, tocar e cancelar); memória no diagnóstico.

const Livre := preload("res://game/match/livre.gd")
const EmotesDados := preload("res://game/world/emotes.gd")
const RodaEmotes := preload("res://game/ui/roda_emotes.gd")
const Diagnostico := preload("res://game/ui/diagnostico.gd")


func test_rabiola_sai_da_ponta_de_baixo_desenhada() -> void:
	var w := SimWorld.new()
	var def := KiteDefinition.pipa_rio()
	var fl := w.add_flyer(def, Vector3(0, 20, 0), 30.0)
	var pts := PackedVector3Array()
	for i in 20:
		pts.append(fl.kite.world_point(def.tail_attach) + Vector3(0, -0.25 * i, 0.05 * i))
	var esc := 1.3
	var r := Livre.rabiola_no_desenho(fl.kite, pts, esc)
	var ponta := fl.kite.world_point(def.tow_point + (def.corners[1] - def.tow_point) * esc)
	print("      começo da rabiola a %.3f m da ponta desenhada (antes %.3f)" % [r[0].distance_to(ponta), pts[0].distance_to(ponta)])
	assert_true(r[0].distance_to(ponta) < 0.01, "a rabiola sai da ponta de baixo da pipa desenhada")
	assert_true(pts[0].distance_to(ponta) > 0.1, "(antes saía ~14 cm acima)")
	assert_true(r[-1].is_equal_approx(pts[-1]), "lá embaixo a rabiola é a da física")
	var igual := Livre.rabiola_no_desenho(fl.kite, pts, 1.0)
	assert_true(igual[0].is_equal_approx(pts[0]), "pipa gigante (sem crescer): igual")


func test_emotes_tem_poses_que_nao_atravessam_o_corpo() -> void:
	var todos: Array = EmotesDados.todos()
	assert_true(todos.size() >= 16, "16 emotes (%d)" % todos.size())
	var por_raridade := {}
	for e in todos:
		por_raridade[int(e["raridade"])] = int(por_raridade.get(int(e["raridade"]), 0)) + 1
	for r in 4:
		assert_true(int(por_raridade.get(r, 0)) >= 3, "tem emote %s" % EmotesDados.NOMES_RARIDADE[r])
	var ruins := 0
	for e in todos:
		var dur := float(e["dur"])
		for k in 40:
			var t := dur * k / 39.0
			var pose: Dictionary = EmotesDados.amostrar(String(e["id"]), t)
			for lado in [["md", "pd", 1.0], ["me", "pe", -1.0]]:
				var m: Vector3 = pose[lado[0]]
				var pl: Vector3 = pose[lado[1]]
				var s := float(lado[2])
				var ombro := Vector3(0.18 * s, 1.42, 0.0)
				# alcançável (o braço tem ~0,58 m; até 0,85 o IK só estica)
				if m.distance_to(ombro) > 0.85:
					ruins += 1
					print("      %s t=%.2f %s longe demais" % [e["id"], t, lado[0]])
				# na frente do tronco, a mão fica à frente do peito
				if absf(m.x) < 0.17 and m.y > 0.9 and m.y < 1.6 and m.z > -0.2:
					ruins += 1
					print("      %s t=%.2f %s dentro do corpo (%s)" % [e["id"], t, lado[0], str(m)])
				# a mão não cruza para o outro lado do corpo
				if m.x * s < -0.02:
					ruins += 1
					print("      %s t=%.2f %s cruzou (%s)" % [e["id"], t, lado[0], str(m)])
				# cotovelo para fora (o polo do lado certo)
				if pl.x * s < 0.3:
					ruins += 1
					print("      %s t=%.2f %s cotovelo para dentro" % [e["id"], t, lado[1]])
	assert_eq(ruins, 0, "nenhuma pose estranha")


func test_emote_em_laco_volta_ao_comeco_sem_pulo() -> void:
	for e in EmotesDados.todos():
		if not bool(e["loop"]):
			continue
		var a: Dictionary = EmotesDados.amostrar(String(e["id"]), 0.0)
		var b: Dictionary = EmotesDados.amostrar(String(e["id"]), float(e["dur"]) - 0.001)
		assert_true((a["md"] as Vector3).distance_to(b["md"]) < 0.02, "%s: o laço emenda" % e["id"])


func test_roda_de_emotes() -> void:
	var roda: Control = RodaEmotes.new()
	tree.root.add_child(roda)
	roda.set_anchors_preset(Control.PRESET_TOP_LEFT)
	roda.size = Vector2(1200, 700)
	roda.call("abrir")
	assert_eq(int(roda.call("paginas")), 2)
	var c := roda.size * 0.5
	var r := minf(roda.size.x, roda.size.y) * 0.4
	assert_eq(int(roda.call("espaco_em", c + Vector2(0, -r * 0.7))), 0, "em cima: o primeiro")
	assert_eq(int(roda.call("espaco_em", c + Vector2(r * 0.7, 0))), 2, "à direita: o terceiro")
	assert_eq(int(roda.call("espaco_em", c)), -1, "no meio: nenhum")
	var escolhido := [""]
	roda.escolheu.connect(func(id: String) -> void: escolhido[0] = id)
	var toque := InputEventMouseButton.new()
	toque.button_index = MOUSE_BUTTON_LEFT
	toque.position = c + Vector2(0, -r * 0.7)
	toque.pressed = true
	roda.call("_gui_input", toque)
	var solta := toque.duplicate()
	solta.pressed = false
	roda.call("_gui_input", solta)
	assert_eq(escolhido[0], String(EmotesDados.todos()[0]["id"]), "tocou e soltou: escolheu")
	assert_true(not roda.visible, "fecha depois de escolher")
	roda.call("abrir")
	roda.call("mudar_pagina", 1)
	assert_eq((roda.call("emotes_da_pagina") as Array)[0]["id"], EmotesDados.todos()[8]["id"], "página 2")
	roda.queue_free()


func test_diagnostico_mostra_a_memoria() -> void:
	var d: PanelContainer = Diagnostico.new()
	tree.root.add_child(d)
	d.call("amostra", {"fps": 30, "memoria": 512.0, "video": 140.0}, Time.get_ticks_msec())
	d.call("amostra", {"fps": 30, "memoria": 520.0, "video": 150.0}, Time.get_ticks_msec() + 61000)
	var txt := String(d.call("relatorio"))
	assert_true(txt.contains("mem") and txt.contains("víd"), "colunas de memória")
	assert_true(txt.contains(" 520 ") or txt.contains(" 512 "), "o valor aparece")
	d.queue_free()


func test_emote_no_lobby_e_na_partida() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	var corpos: Array = raiz.get("_corpos")
	if corpos.is_empty() or not (corpos[0] as Node).has_method("tocar_emote"):
		print("      (sem boneco nesta máquina)")
		raiz.queue_free()
		return
	var c: Node3D = corpos[0]
	# no lobby: toca e fica no laço; parar devolve a pose
	raiz.call("_tocar_meu_emote", "tchau")
	for i in 30:
		raiz.call("_process", 1.0 / 30.0)
	assert_true(bool(c.call("emote_ativo")), "tchau em laço")
	assert_near(float(c.call("emote_peso")), 1.0, 0.001, "entrou todo")
	c.call("parar_emote")
	for i in 12:
		raiz.call("_process", 1.0 / 30.0)
	assert_near(float(c.call("emote_peso")), 0.0, 0.001, "saiu misturando")
	# um de uma vez só termina sozinho
	c.call("tocar_emote", "joinha")
	for i in roundi(3.0 * 30):
		raiz.call("_process", 1.0 / 30.0)
	assert_true(not bool(c.call("emote_ativo")), "o Joinha termina sozinho")
	# na partida: a câmera vai para trás dele e volta; andar cancela
	raiz.call("_jogar")
	raiz.set("_primeira_pessoa", true)
	raiz.call("_tocar_meu_emote", "rei_da_laje")
	assert_true(not bool(raiz.get("_primeira_pessoa")), "durante o emote a câmera mostra o pipeiro")
	for i in 10:
		raiz.call("_process", 1.0 / 30.0)
	assert_true(bool(c.call("emote_ativo")))
	var an: Andador = raiz.get("_andador")
	if an != null:
		an.vel = Vector3(3.0, 0.0, 0.0)
		raiz.call("_emotes_por_quadro")
		assert_true(not bool(c.call("emote_ativo")), "andar cancela o emote")
		an.vel = Vector3.ZERO
	for i in 15:
		raiz.call("_process", 1.0 / 30.0)
	assert_true(bool(raiz.get("_primeira_pessoa")), "a câmera volta para os olhos")
	tree.root.remove_child(raiz)
	raiz.queue_free()
