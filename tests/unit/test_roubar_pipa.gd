extends "res://tests/test_case.gd"
## D-168: pipa de outro que arriou ao seu alcance (ainda na linha do dono ou
## no aparo de outra pessoa): dá para arrebentar a linha e pegar, ou deixar.
## Bots fazem o mesmo com a pipa que arriou na laje deles. Só estado do jogo.


func test_pegar_pipa_arriada_de_outro() -> void:
	var modo := FreeMode.new(3, 1, false)
	var f: Flyer = modo.players[1]["flyer"]
	var base: Vector3 = modo.players[0]["base"]
	var mao := base + Vector3(0.0, 1.15, 0.0)
	assert_null(modo.roubavel(mao), "longe não dá")
	assert_false(modo.roubar(mao))
	f.kite.reset_pose(base + Vector3(0.8, 0.3, 0.5), Quaternion.IDENTITY)
	assert_eq(modo.roubavel(mao), f, "arriou perto: dá para pegar")
	assert_true(modo.roubar(mao))
	assert_eq(int(modo.players[0]["stock"]), 1, "foi para o seu estoque")
	assert_false(modo.world.flyers.has(f), "saiu do céu")
	assert_true(modo.players[1]["flyer"] != f, "o dono ficou sem ela")
	assert_eq(int(modo.players[1]["losses"]), 1)


func test_pegar_do_aparo_de_outro() -> void:
	var modo := FreeMode.new(3, 1, false)
	var av: Flyer = modo.players[1]["flyer"]
	av.cut_line(2)
	av.tag = -1
	modo.players[1]["flyer"] = null
	modo.players[1]["respawn"] = 99.0
	av.caught_by = modo.players[2]["flyer"]
	var base: Vector3 = modo.players[0]["base"]
	var mao := base + Vector3(0.0, 1.15, 0.0)
	av.kite.reset_pose(base + Vector3(0.5, 0.2, 0.5), Quaternion.IDENTITY)
	assert_eq(modo.xepar(mao), "", "no aparo de outro não é xepa automática")
	assert_true(modo.roubar(mao), "mas dá para escolher pegar")
	assert_eq(int(modo.players[0]["stock"]), 1)


func test_a_sua_pipa_nao_e_roubavel_por_voce() -> void:
	var modo := FreeMode.new(3, 1, false)
	var eu: Flyer = modo.you()
	if eu == null:
		return
	var base: Vector3 = modo.players[0]["base"]
	eu.kite.reset_pose(base + Vector3(0.5, 0.3, 0.5), Quaternion.IDENTITY)
	assert_null(modo.roubavel(base + Vector3(0.0, 1.15, 0.0)))


func test_bot_pega_ou_deixa_a_pipa_na_laje_dele() -> void:
	var pegou := 0
	var deixou := 0
	for semente in 12:
		var modo := FreeMode.new(2, semente + 1, false)
		var eu: Flyer = modo.players[0]["flyer"]
		if eu == null:
			modo._lancar_da_mao(0) if modo.has_method("_lancar_da_mao") else null
			eu = modo.players[0]["flyer"]
		if eu == null:
			continue
		var bb: Vector3 = modo.players[1]["base"]
		for k in 360:
			eu.kite.reset_pose(bb + Vector3(1.5, 0.3, 1.0), Quaternion.IDENTITY)
			modo._bots_roubam(1.0 / 60.0)
			if modo.players[0]["flyer"] != eu:
				break
		if modo.players[0]["flyer"] != eu:
			pegou += 1
			assert_true(modo.you_on_hand, "você fica sem a pipa (pega outra)")
			assert_eq(int(modo.players[1]["stock"]), 1, "foi para o estoque do bot")
		else:
			deixou += 1
	print("      [roubo] bots que pegaram: %d · que deixaram: %d" % [pegou, deixou])
	assert_true(pegou > 0 and deixou > 0, "é escolha: uns pegam, outros deixam")


## D-227: só a pipa que cai na SUA laje (você em cima da casa); na rua, do
## lado do bot com a pipa arriada, não dá.
func test_so_na_sua_laje() -> void:
	var modo := FreeMode.new(3, 1, false)
	var f: Flyer = modo.players[1]["flyer"]
	var rua := Vector3(20.0, 0.0, 20.0)
	modo.players[0]["base"] = rua
	modo.players[1]["base"] = rua + Vector3(2.0, 0.0, 0.0)
	f.kite.reset_pose(rua + Vector3(0.8, 0.3, 0.5), Quaternion.IDENTITY)
	assert_null(modo.roubavel(rua + Vector3(0.0, 1.15, 0.0)), "na rua não dá")
	var laje := Vector3(20.0, 6.0, 20.0)
	modo.players[0]["base"] = laje
	modo.players[1]["base"] = laje + Vector3(2.0, 0.0, 0.0)
	f.kite.reset_pose(laje + Vector3(0.8, 0.3, 0.5), Quaternion.IDENTITY)
	assert_null(modo.roubavel(laje + Vector3(0.0, 1.15, 0.0)), "o dono está do lado, na mesma laje: não dá")
	modo.players[1]["base"] = laje + Vector3(30.0, -6.0, 0.0)
	assert_eq(modo.roubavel(laje + Vector3(0.0, 1.15, 0.0)), f, "caiu na sua laje e o dono está longe: dá")
