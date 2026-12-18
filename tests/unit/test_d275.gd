extends "res://tests/test_case.gd"
## D-275: a subida "tentando" do COLOCAR NO ALTO (dá linha e a pipa murcha,
## puxa e ela sobe, tenteia de um lado e do outro), o toque que assume, e o
## RECARREGAR sempre à vista com o motivo.

const ARQ := "user://teste_carteira_d275.json"


func test_subida_tentando_sobe_balancando() -> void:
	for semente in [3, 7, 11]:
		var modo := FreeMode.new(1, semente, false)
		modo.subida_tentando = true
		modo.put_you_on_hand()
		modo.launch_you(5, 2, true)
		var eu: Flyer = modo.you()
		var base: Vector3 = modo.players[0]["base"]
		var r := 0
		var t := 0.0
		var lado_ant := 0.0
		var trocas := 0
		var murchou := 0
		var y_ant := eu.kite.position.y
		while r == 0 and t < 30.0:
			r = modo.subir(1.0 / 60.0)
			modo.update(1.0 / 60.0)
			t += 1.0 / 60.0
			var az := eu.sky_position_deg().x
			if absf(az) > 3.0 and signf(az) != lado_ant:
				trocas += 1
				lado_ant = signf(az)
			if String(modo.players[0].get("sub_fase", "")) == "dar" and eu.kite.position.y < y_ant - 0.004:
				murchou += 1
			y_ant = eu.kite.position.y
		var altura := eu.kite.position.y - (base.y + 1.2)
		print("      [subida tentando, semente %d] %.1f s, linha %.0f m, altura %.1f m, %d trocas de lado, %d quadros murchando" % [semente, t, eu.line_length(), altura, trocas, murchou])
		assert_eq(r, 1, "chegou no alto")
		assert_false(eu.cut, "inteira")
		assert_true(altura > 10.0, "alta de verdade (%.1f m)" % altura)
		assert_true(t < 22.0, "sem demorar demais (%.1f s)" % t)
		assert_true(trocas >= 1, "vai de um lado para o outro")
		assert_true(murchou > 10, "dando linha ela murcha")


func test_os_bots_continuam_com_a_subida_rapida() -> void:
	var modo := FreeMode.new(1, 3, false)
	modo.subida_tentando = true
	assert_true(modo.has_method("_subir_rapido"))
	# a tentando é só a sua (i = 0): os bots usam _subir_rapido
	modo.put_you_on_hand()
	modo.launch_you(5, 2, true)
	modo.subida_tentando = false
	var r := 0
	var t := 0.0
	while r == 0 and t < 10.0:
		r = modo.subir(1.0 / 60.0)
		modo.update(1.0 / 60.0)
		t += 1.0 / 60.0
	assert_eq(r, 1)
	assert_true(t < 6.0, "a rápida continua rápida (%.1f s)" % t)


func test_toque_assume_e_recarregar_com_motivo() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var e := Economia.new(ARQ)
	raiz.set("economia", e)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	modo.you_line = e.carretel_tipo
	var botao: Button = raiz.get("_botao_recarregar")
	raiz.call("_desenhar_carretel_jardas", raiz.get("_sobreposicao"), Vector2(300, 84), modo.you())
	# D-284: sem dar para recarregar o botão some (tela limpa); o motivo
	# continua no texto
	assert_false(botao.visible, "carretilha cheia: o botão some")
	assert_true(botao.disabled and botao.text == "CARRETILHA CHEIA", botao.text)
	e.perder_linha(300.0)
	raiz.call("_desenhar_carretel_jardas", raiz.get("_sobreposicao"), Vector2(300, 84), modo.you())
	assert_false(botao.disabled, "falta linha: dá para recarregar (%s)" % botao.text)
	assert_true(botao.visible, "dá para recarregar: aparece")
	assert_true(botao.text.begins_with("RECARREGAR"), botao.text)
	# colocar no alto: a subida tentando; um toque depois dos 10 m assume
	raiz.call("_colocar_no_alto_animado")
	var t := 0.0
	while (int(raiz.get("_lanc_fase")) != 4 or modo.you() == null or modo.you().line_length() < 11.0) and t < 30.0:
		raiz.call("_physics_process", 1.0 / 60.0)
		t += 1.0 / 60.0
	assert_eq(int(raiz.get("_lanc_fase")), 4, "subindo sozinha")
	assert_true(modo.subindo)
	raiz.call("_desenhar_carretel_jardas", raiz.get("_sobreposicao"), Vector2(300, 84), modo.you())
	assert_true(botao.disabled and botao.text == "RECOLHA PARA RECARREGAR", botao.text)
	assert_false(botao.visible, "voando: some")
	raiz.call("_toque", 0, Vector2(700, 400), true)
	raiz.call("_toque", 0, Vector2(700, 400), false)
	assert_eq(int(raiz.get("_lanc_fase")), 0, "o toque assumiu")
	assert_false(modo.subindo, "a automática parou")
	raiz.queue_free()
