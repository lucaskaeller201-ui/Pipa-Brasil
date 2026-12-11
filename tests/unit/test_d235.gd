extends "res://tests/test_case.gd"
## D-235: botão PUXAR, toque que solta linha, pipa na mão andando, largada
## virada para o vento e dia e noite passando sozinhos.

const DT := 1.0 / 60.0
const Ambiente := preload("res://game/world/ambiente.gd")
const CicloDia := preload("res://game/world/ciclo_dia.gd")


func _partida_no_alto() -> Node:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	raiz.call("_colocar_no_alto")
	raiz.call("avancar", 3.0)
	return raiz


func test_segurar_puxar_puxa_e_soltar_para() -> void:
	var raiz := _partida_no_alto()
	raiz.set("puxar_com_botao", true)
	var modo = raiz.get("modo")
	var eu: Flyer = modo.you()
	assert_not_null(eu)
	raiz.call("_atualizar_arrebentar", DT)
	var b: Control = raiz.get("_botao_puxar")
	assert_true(b.visible, "com a pipa no alto o PUXAR aparece")
	var centro := b.get_global_rect().get_center()
	raiz.call("_toque", 3, centro, true)
	assert_eq(int(raiz.get("_dedo_puxar")), 3, "o dedo no PUXAR fica segurando")
	var maior := 0.0
	for k in 20:
		raiz.call("_process", DT)
		raiz.call("_physics_process", 1.0 / 120.0)
		maior = maxf(maior, eu.input.haul_speed)
	print("      [puxar] segurando o botão: %.1f m/s" % maior)
	assert_true(maior >= 3.0, "segurando o PUXAR a mão puxa (%.1f m/s)" % maior)
	assert_true((raiz.get("_dedos") as Dictionary).is_empty(), "o dedo do botão não vira gesto")
	raiz.call("_toque", 3, centro, false)
	assert_eq(int(raiz.get("_dedo_puxar")), -99, "soltou")
	for k in 40:
		raiz.call("_process", DT)
		raiz.call("_physics_process", 1.0 / 120.0)
	assert_true(eu.input.haul_speed < 1.0, "soltou o botão: parou de puxar (%.1f)" % eu.input.haul_speed)
	raiz.queue_free()


func test_com_botao_deslizar_para_baixo_nao_puxa() -> void:
	var raiz := _partida_no_alto()
	raiz.set("puxar_com_botao", true)
	raiz.call("_toque", 0, Vector2(640, 300), true)
	var maior := 0.0
	var eu: Flyer = (raiz.get("modo")).you()
	for k in 6:
		raiz.call("_arrasto", 0, Vector2(640, 300 + 25 * (k + 1)), Vector2(0, 25))
		raiz.call("_process", DT)
		raiz.call("_physics_process", 1.0 / 120.0)
		maior = maxf(maior, eu.input.haul_speed)
	assert_true(maior < 1.0, "com o botão PUXAR, deslizar para baixo não puxa (%.1f)" % maior)
	raiz.queue_free()


func test_toque_solta_um_pouco_de_linha_depois_do_tranco() -> void:
	var raiz := _partida_no_alto()
	raiz.set("toque_solta_linha", true)
	raiz.call("_tentear")
	assert_true(bool(raiz.get("_solta_pendente")), "o toque marca a soltura")
	var soltou := false
	for k in 60:
		raiz.call("_process", DT)
		raiz.call("_physics_process", 1.0 / 120.0)
		if float(raiz.get("_embalo")) > 0.5:
			soltou = true
	assert_true(soltou, "depois do tranco a carretilha solta linha")
	raiz.set("toque_solta_linha", false)
	raiz.call("_tentear")
	assert_false(bool(raiz.get("_solta_pendente")), "desligado: o toque não solta")
	raiz.queue_free()


func test_andando_com_a_pipa_equipada_na_mao() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	for k in 5:
		raiz.call("_process", DT)
	var modo = raiz.get("modo")
	assert_true(modo.you_on_hand)
	assert_true(bool(raiz.call("_carregando_pipa")), "pipa na mão andando")
	raiz.call("_mostrar_pipa_carregada", true)
	var p: Node3D = raiz.get("_pipa_carregada")
	assert_not_null(p, "a pipa equipada aparece na mão")
	assert_eq(int(raiz.get("_pipa_carregada_estilo")), int(modo.you_style), "do estilo equipado")
	raiz.call("_mostrar_pipa_carregada", false)
	assert_false(p.visible, "some quando não está andando com ela")
	raiz.queue_free()


func test_largada_virada_para_o_vento() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	raiz.call("_process", DT)
	raiz.call("_colocar_no_alto_animado")
	var fr: Vector3 = raiz.get("_lanc_frente")
	assert_true(absf(fr.length() - 1.0) < 0.01 and absf(fr.y) < 0.001, "frente horizontal")
	var modo = raiz.get("modo")
	var base: Vector3 = modo.players[0]["base"]
	var w: Vector3 = modo.world.wind.sample(base + Vector3(0.0, 10.0, 0.0), modo.world.time)
	assert_true(fr.dot(Vector3(w.x, 0.0, w.z).normalized()) > 0.99, "a favor do vento")
	var olhos0: Transform3D = raiz.call("_olhos_largada")
	for k in 30:
		raiz.call("_process", DT)
	var pose: Dictionary = raiz.call("_pose_largada")
	var para_pipa := (pose["pipa"] as Vector3) - base
	assert_true(Vector3(para_pipa.x, 0.0, para_pipa.z).normalized().dot(fr) > 0.9, "a pipa fica na frente, do lado do vento")
	assert_true((pose["pipa"] as Vector3).y - base.y > 1.0, "na altura do peito, não no chão")
	var olhos1: Transform3D = raiz.call("_olhos_largada")
	var f0 := -olhos0.basis.z
	var f1 := -olhos1.basis.z
	assert_true(Vector3(f0.x, 0, f0.z).normalized().dot(Vector3(f1.x, 0, f1.z).normalized()) > 0.95, "a câmera não fica girando sozinha")
	raiz.queue_free()


func test_dia_e_noite_passam_sozinhos() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Ambiente.criar(raiz, "manha", "praia")
	var we: WorldEnvironment = raiz.find_children("*", "WorldEnvironment", true, false)[0]
	var sol: DirectionalLight3D = raiz.find_children("*", "DirectionalLight3D", true, false)[0]
	var c: Node = CicloDia.new()
	raiz.add_child(c)
	c.call("comecar", we, sol, raiz, "manha")
	var visto := ["manha"]
	var noite_cor := false
	var energia_min := 9.0
	var total: float = CicloDia.volta()
	assert_true(total >= 900.0 and total <= 1200.0, "uma volta entre 15 e 20 min (%.0f s)" % total)
	var t := 0.0
	while t < total + 1.0:
		c.call("passo", 1.0)
		t += 1.0
		var h := String(c.get("hora"))
		if visto.back() != h:
			visto.append(h)
		if h == "noite" and we.environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR:
			noite_cor = true
		energia_min = minf(energia_min, sol.light_energy)
		assert_true(we.environment.tonemap_exposure > 0.5 and we.environment.tonemap_exposure < 1.6, "exposição sã")
	print("      [ciclo] %s" % " → ".join(visto))
	assert_eq(visto, ["manha", "meio_dia", "por_do_sol", "noite", "manha"], "passa por todas as horas e volta")
	assert_true(noite_cor, "à noite a luz é a da noite")
	assert_true(energia_min < 0.4, "o sol fica fraco à noite (%.2f)" % energia_min)
	raiz.free()


func test_hora_padrao_e_dia_e_noite() -> void:
	var src := (load("res://game/match/livre.gd") as GDScript).source_code
	assert_true(src.contains('var _hora := "ciclo"'), "o padrão é o dia e noite automático")
