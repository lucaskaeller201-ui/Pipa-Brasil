extends "res://tests/test_case.gd"
## D-150: rabiola fatiada caindo: o pedaço é lembrado (para o desenho com os
## laços) e, encostando na sua linha no ar, fica de enfeite (sem ponto).
const DT := 1.0 / 60.0


func _pedaco(perto: Vector3) -> ParticleChain:
	return ParticleChain.new(ParticleChain.Kind.TAIL, perto + Vector3(0.0, 0.5, 0.0), perto + Vector3(0.0, -0.5, 0.0), 8, 0.012, 1.0e-4, 0.03, 1.2)


func test_fatiou_lembra_o_pedaco_de_rabiola() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 120:
		modo.update(DT)
	var c := _pedaco(Vector3(30.0, 20.0, -30.0))
	modo.world.loose_chains.append(c)
	var bot: Flyer = modo.players[1]["flyer"]
	modo._evento({"type": "fatiou", "flyer": modo.world.flyers.find(bot), "catcher": 0, "tail": true, "voando": true})
	assert_true(modo.rabiolas_soltas.has(c), "o pedaço caindo é de rabiola")
	assert_eq(int(modo.rabiolas_soltas[c]), int(modo.players[1]["style"]), "com o desenho do dono")


func test_rabiola_caindo_na_sua_linha_vira_enfeite() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 240:
		modo.update(DT)
	var eu := modo.you()
	var meio := eu.line.pos[eu.line.size() / 2]
	var c := _pedaco(meio + Vector3(0.1, 0.0, 0.0))
	modo.world.loose_chains.append(c)
	modo.rabiolas_soltas[c] = 5
	var pontos := int(modo.players[0]["cuts"]) + int(modo.players[0]["catches"])
	for i in 6:
		modo.update(DT)
	assert_eq(modo.enfeites.size(), 1, "ficou de enfeite na sua linha")
	assert_false(modo.world.loose_chains.has(c), "saiu da física (agora é só enfeite)")
	assert_eq(int(modo.players[0]["cuts"]) + int(modo.players[0]["catches"]), pontos, "não vale ponto")
	var m := float(modo.enfeites[0]["m"])
	assert_true(m > 0.0 and m < eu.line.rest_total(), "preso num ponto da linha")
	# a sua pipa sai do alto: o enfeite vai junto
	modo.put_you_on_hand()
	modo.update(DT)
	assert_true(modo.enfeites.is_empty(), "sem pipa no alto, sem enfeite")


func test_rabiola_longe_da_linha_continua_caindo() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 240:
		modo.update(DT)
	var c := _pedaco(Vector3(-40.0, 25.0, -60.0))
	modo.world.loose_chains.append(c)
	modo.rabiolas_soltas[c] = 5
	for i in 120:
		modo.update(DT)
	assert_true(modo.enfeites.is_empty())
	assert_true(c.pos[0].y < 25.0, "caindo")
	assert_true(modo.world.is_finite_state())
