extends "res://tests/test_case.gd"
## D-292: a tela inicial no jeito das dos jogos de ação: o pipeiro no meio, de
## frente para a câmera, posando; o menu da esquerda em botões largos (e de
## volta à coluna estreita nas outras páginas); ao começar a partida ele volta
## a olhar o céu.


func test_tela_inicial_pipeiro_de_frente() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if not bool(raiz.get("_no_lobby")):
		raiz.free()
		return
	var lobby: Control = raiz.get("_lobby")
	lobby.call("mostrar", "jogar")
	assert_true(bool(raiz.call("_vitrine_lobby")), "a tela inicial mostra o pipeiro")
	for i in 3:
		raiz.call("_posicionar_camera", true)
	var corpo: Node3D = (raiz.get("_corpos") as Array)[0]
	var cam: Camera3D = raiz.get("_camera")
	var para_cam := cam.global_position - corpo.global_position
	para_cam.y = 0.0
	var frente := -corpo.global_basis.z
	assert_true(frente.normalized().dot(para_cam.normalized()) > 0.9, "ele está de frente para a câmera")
	# o menu: largo na tela inicial, estreito nas outras
	var aba: Control = lobby.find_child("AbaLoja", true, false)
	assert_true(bool(aba.get("largo")), "botão largo na tela inicial")
	lobby.call("mostrar", "loja")
	assert_false(bool(aba.get("largo")), "coluna estreita na loja")
	assert_false(bool(raiz.call("_vitrine_lobby")), "na loja a câmera não fica no pipeiro")
	lobby.call("mostrar", "jogar")
	raiz.call("_posicionar_camera", true)
	var giro := float(raiz.get("_giro_antes_perfil"))
	assert_false(is_inf(giro), "guardou para onde ele olhava")
	raiz.call("_comecar_partida")
	assert_near(corpo.rotation.y, giro, 1e-4, "voltou a olhar o céu ao jogar")
	raiz.free()
