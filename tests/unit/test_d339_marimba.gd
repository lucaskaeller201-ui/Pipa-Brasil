extends "res://tests/test_case.gd"
## D-339: a avoada enroscada na marimba não some do céu no meio da puxada
## (antes ela saía da física e, chegando na mão, virava a sua pipa
## "fantasma": sem desenho, sem linha, sem dar para enrolar); só chega na mão
## depois de recolher a linha da marimba até ela; e a sua pipa fora da física
## volta para a mão.

const DT := 1.0 / 60.0


func _cena() -> Dictionary:
	var m := FreeMode.new(1, 3, false)
	m.put_you_on_hand()
	for i in 120:
		m.update(DT)
	var av: Flyer = m.players[1]["flyer"]
	av.cut_line(2)
	av.tag = -1
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 99.0
	var base: Vector3 = m.players[0]["base"]
	var mao := base + Vector3(0, 1.4, 0)
	av.kite.reset_pose(base + Vector3(1, 0, 0.3).normalized() * 14.0 + Vector3(0, 0.1, 0), Quaternion.IDENTITY)
	for i in roundi(2.0 / DT):
		m.update(DT)
	return {"m": m, "av": av, "mao": mao}


func _jogar(m: FreeMode, av: Flyer, mao: Vector3) -> void:
	var alvo := av.kite.position
	var dist := Vector2(alvo.x - mao.x, alvo.z - mao.z).length()
	var plano := Vector3(alvo.x - mao.x, 0, alvo.z - mao.z).normalized()
	var v := sqrt((dist + 5.0) * 9.81)
	var forca := clampf((v - Marimba.VEL_MIN) / (Marimba.VEL_MAX - Marimba.VEL_MIN), 0.0, 1.0)
	assert_true(m.jogar_marimba(mao, (plano + Vector3.UP).normalized(), forca))


## A caída perdida estava marcada para sumir em poucos segundos: enroscou na
## marimba, ela fica até chegar (e chega de verdade, no céu).
func test_enroscada_nao_some_e_chega_de_verdade() -> void:
	var c := _cena()
	var m: FreeMode = c["m"]
	var av: Flyer = c["av"]
	var mao: Vector3 = c["mao"]
	av.lost = true
	_jogar(m, av, mao)
	var enroscou := false
	var pegou := ""
	var falta_ao_chegar := INF
	for i in roundi(40.0 / DT):
		m.marimba_mao = mao
		m.marimba_puxando = enroscou and i % 240 > 60   # puxa devagar, com pausas
		if m.marimba != null and not m.marimba.alvo.is_empty():
			falta_ao_chegar = m.marimba.linha_ate_o_alvo()
		m.update(DT)
		for e in m.marimba_eventos:
			if e == "enroscou":
				enroscou = true
				# e ainda por cima já estava na fila de sumir já
				m._remocoes.append([av, m.world.time + 0.5])
			if (e as String).begins_with("pegou:"):
				pegou = (e as String).substr(6)
		m.marimba_eventos.clear()
		if enroscou and pegou == "" and m.marimba_ativa():
			assert_true(m.world.flyers.has(av), "enroscada, não some do céu")
		if pegou != "" or (enroscou and not m.marimba_ativa()):
			break
	print("      [marimba] enroscou %s; trouxe: %s; faltava %.2f m de linha ao chegar" % [enroscou, pegou, falta_ao_chegar])
	assert_true(enroscou)
	assert_true(pegou == "segurou" or pegou == "xepa", "veio até a mão")
	assert_true(falta_ao_chegar < Marimba.CHEGOU + 0.5, "só chega depois de recolher a linha da marimba até ela")
	if pegou == "segurou":
		assert_true(m.world.flyers.has(m.you()), "a pipa que você segura está no céu (não é fantasma)")


## Se a sua pipa sai da física sem cortar (qualquer motivo), ela volta para a
## mão em vez de ficar presa na tela.
func test_pipa_fantasma_volta_para_a_mao() -> void:
	var m := FreeMode.new(1, 3, false)
	m.put_you_on_hand()
	for i in 60:
		m.update(DT)
	var av: Flyer = m.players[1]["flyer"]
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 99.0
	m.world.remove_flyer(av)
	av.tag = 0
	m.players[0]["flyer"] = av
	m.you_on_hand = false
	m.update(DT)
	assert_true(m.you() == null, "a fantasma saiu")
	assert_true(m.you_on_hand, "e a mão está livre para subir outra")
