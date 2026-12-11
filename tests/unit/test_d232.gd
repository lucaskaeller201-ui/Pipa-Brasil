extends "res://tests/test_case.gd"
## D-232: segurando a linha da avoada (antes do nó) as duas mãos puxam e a
## carretilha fica no chão; Bairro do tamanho das casas; Morro sem parede no
## meio e sem teletransporte; estado "explodido" não trava o desenho.

const DT := 1.0 / 60.0
const MaosView := preload("res://game/views/maos_view.gd")
const Bairro := preload("res://game/world/bairro.gd")


func test_segurando_a_avoada_a_carretilha_vai_para_o_chao() -> void:
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	var maos: Node3D = MaosView.new()
	cam.add_child(maos)
	maos.call("preparar", 0.45)
	maos.call("atualizar", cam, {"modo": "voo", "haul": 3.0, "tensao": 6.0}, DT)
	assert_true(bool(maos.get("segura_carretilha")), "voando normal: carretilha na mão")
	for i in 30:
		maos.call("atualizar", cam, {"modo": "voo", "haul": 3.0, "tensao": 6.0, "sem_carretilha": true}, DT)
	assert_false(bool(maos.get("segura_carretilha")), "segurando a avoada: sem carretilha")
	assert_true(bool(maos.get("_bracada")), "puxa com as duas mãos (braçada)")
	cam.free()


func test_bairro_anda_ate_as_ultimas_casas() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 3, 7, "bairro")
	var lim: Rect2 = Bairro.solidos.limites
	print("      [bairro] dá para andar %.0f × %.0f m" % [lim.size.x, lim.size.y])
	assert_true(lim.size.x >= 200.0 and lim.size.y >= 180.0, "o Bairro não é mais o pedaço pequeno de 120 × 95 m")
	# as ruas do bairro inteiras dentro do limite (sem parede no meio da rua)
	assert_true(lim.has_point(Vector2(-56.0, -58.0)) and lim.has_point(Vector2(66.0, 30.0)), "cruzamentos dentro")
	raiz.free()


func test_morro_sem_parede_no_meio_e_sem_teletransporte() -> void:
	var antes := Bairro.no_morro
	Bairro.no_morro = true
	assert_eq(Bairro.ajustar_morro(Vector2(90.0, 0.0)), Vector2(90.0, 0.0), "passa dos 60 m (antes era a parede invisível)")
	var c := Bairro.ajustar_morro(Vector2(140.0, 10.0))
	assert_true(c.distance_to(Vector2(105.0, 10.0)) < 0.01, "na beira fica na beira, não vai para a rua (%s)" % c)
	Bairro.no_morro = antes


func test_linha_explodida_sai_e_o_desenho_nao_trava() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 120:
		modo.update(DT)
	var fl: Flyer = modo.players[1]["flyer"]
	assert_not_null(fl)
	fl.line.pos[2] = Vector3(1e7, 5.0, 0.0)
	assert_true(FreeMode.estragada(fl), "ponto absurdo (finito) conta como estragado")
	modo.call("_sem_nan")
	assert_false(modo.world.flyers.has(fl), "a pipa estragada saiu")
	var lv = load("res://game/views/lines_view.gd").new()
	var t0 := Time.get_ticks_msec()
	lv.call("desenhar_fitinhas", PackedVector3Array([Vector3.ZERO, Vector3(1e6, 0.0, 0.0)]), [Color.RED], 0.0)
	assert_true(Time.get_ticks_msec() - t0 < 200, "o desenho pula o trecho absurdo")
	lv.free()
