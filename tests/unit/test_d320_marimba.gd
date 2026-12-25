extends "res://tests/test_case.gd"
## D-320: a marimba (pedrinha na linha da lata): jogada com mais força vai
## mais longe; a linha que encosta na linha de uma avoada enrosca; puxando,
## traz a avoada até a mão.

const DT := 1.0 / 60.0


func _alcance(forca: float) -> float:
	var w := SimWorld.new()
	w.wind = WindField.new(0.5)
	var mao := Vector3(0, 1.4, 0)
	var m := Marimba.new(mao, Vector3(0, 1, -1).normalized(), forca)
	for i in roundi(6.0 / DT):
		m.passo(DT, w.wind, i * DT, mao, false, [])
	return Vector2(m.reu().x - mao.x, m.reu().z - mao.z).length()


func test_mais_forca_mais_longe() -> void:
	var fraco := _alcance(0.1)
	var medio := _alcance(0.5)
	var forte := _alcance(1.0)
	print("      [marimba] alcance: fraco %.1f m · médio %.1f m · forte %.1f m" % [fraco, medio, forte])
	assert_true(fraco < medio and medio < forte, "mais força, mais longe")
	assert_true(forte > 30.0 and forte <= Marimba.LINHA_MAX + 1.0, "no forte, longe (até a linha acabar)")
	assert_true(fraco > 3.0)


## Uma avoada (a pipa do bot cortada, como depois de um corte) caída a uns
## 14 m; a marimba jogada por cima dela enrosca e, puxando, traz até a mão.
func test_enrosca_na_avoada_e_traz() -> void:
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
	var lado := Vector3(1, 0, 0.3).normalized()
	av.kite.reset_pose(base + lado * 14.0 + Vector3(0, 0.1, 0), Quaternion.IDENTITY)
	for i in roundi(2.0 / DT):
		m.update(DT)
	var alvo := av.kite.position
	var dist := Vector2(alvo.x - mao.x, alvo.z - mao.z).length()
	var plano := Vector3(alvo.x - mao.x, 0, alvo.z - mao.z).normalized()
	var dir := (plano + Vector3.UP).normalized()
	var v := sqrt((dist + 5.0) * 9.81)
	var forca := clampf((v - Marimba.VEL_MIN) / (Marimba.VEL_MAX - Marimba.VEL_MIN), 0.0, 1.0)
	var estoque0 := int(m.players[0]["stock"])
	var giro_max := 0.0
	assert_true(m.jogar_marimba(mao, dir, forca))
	var enroscou := false
	var pegou := ""
	for i in roundi(30.0 / DT):
		m.marimba_mao = mao
		m.marimba_puxando = enroscou or i * DT > 4.0
		m.update(DT)
		for e in m.marimba_eventos:
			if e == "enroscou":
				enroscou = true
			if (e as String).begins_with("pegou:"):
				pegou = (e as String).substr(6)
		m.marimba_eventos.clear()
		if enroscou and pegou == "" and m.world.flyers.has(av):
			assert_true(av.rebocada, "enroscada: rebocada (como a aparada)")
			giro_max = maxf(giro_max, av.kite.angular_velocity.length())
		if pegou != "" or not m.marimba_ativa():
			break
	print("      [marimba] avoada a %.1f m; enroscou %s; trouxe: %s" % [dist, enroscou, pegou])
	assert_true(enroscou, "a linha da marimba enroscou na avoada")
	# D-327: pela linha, a linha da avoada fica na sua mão (comanda, solta,
	# amarra); pela rabiola ou pela pipa, vai para o estoque
	assert_true(pegou == "segurou" or pegou == "xepa", "puxando, a avoada veio até a mão")
	if pegou == "segurou":
		assert_true(m.you() == av and not av.cut, "a avoada agora é sua, pela linha dela")
		assert_false((m.linha_na_mao as Dictionary).is_empty(), "segurando a linha dela")
		assert_false(av.rebocada, "não está mais rebocada")
	else:
		assert_eq(int(m.players[0]["stock"]), estoque0 + 1, "e foi para o estoque")
	print("      [marimba] giro máximo da avoada enquanto vinha: %.1f rad/s" % giro_max)
	assert_true(giro_max < 6.0, "presa na marimba ela vem rebocada, sem rodopiar sozinha")
	assert_true(m.world.is_finite_state())


## Puxando sem ter pegado nada, a pedra volta para a lata.
func test_sem_pegar_volta_para_a_lata() -> void:
	var m := FreeMode.new(0, 3, false)
	m.put_you_on_hand()
	var mao: Vector3 = (m.players[0]["base"] as Vector3) + Vector3(0, 1.4, 0)
	assert_true(m.jogar_marimba(mao, Vector3(0, 1, -1).normalized(), 0.4))
	assert_false(m.jogar_marimba(mao, Vector3.FORWARD, 0.4), "uma marimba só")
	var voltou := false
	var t_puxando := 0.0
	for i in roundi(40.0 / DT):
		if i * DT > 3.0:
			t_puxando += DT
		m.marimba_mao = mao
		m.marimba_puxando = i * DT > 3.0
		m.update(DT)
		if m.marimba_eventos.has("voltou"):
			voltou = true
			break
	assert_true(voltou and m.marimba == null, "puxando, a pedra volta para a lata")
	print("      [marimba] voltou para a lata em %.1f s puxando" % t_puxando)
	assert_true(t_puxando < 6.0, "enrola rápido (antes demorava)")


## D-322: puxou um pouco e soltou o PUXAR: a lata não solta mais linha (antes,
## soltando o botão, a linha voltava a sair).
func test_soltar_o_puxar_nao_solta_linha() -> void:
	var m := FreeMode.new(0, 3, false)
	m.put_you_on_hand()
	var mao: Vector3 = (m.players[0]["base"] as Vector3) + Vector3(0, 1.4, 0)
	assert_true(m.jogar_marimba(mao, Vector3(0, 1, -1).normalized(), 0.8))
	for i in roundi(4.0 / DT):
		m.marimba_mao = mao
		m.update(DT)
	m.marimba_puxando = true
	for i in roundi(1.0 / DT):
		m.update(DT)
	m.marimba_puxando = false
	var c0: float = m.marimba.comprimento()
	var maior := c0
	for i in roundi(4.0 / DT):
		m.marimba_mao = mao
		m.update(DT)
		maior = maxf(maior, m.marimba.comprimento())
	print("      [marimba] soltou o PUXAR com %.1f m; depois, no máximo %.1f m" % [c0, maior])
	assert_true(maior <= c0 + 0.05, "a linha não sai mais depois de puxar")


## D-327: a avoada presa no ar pela linha (enroscada na marimba) e puxada não
## "cria vida": rebocada, ela vem como a aparada, sem rodopiar no vento.
func _giro_puxando_no_ar(rebocada: bool) -> float:
	var m := FreeMode.new(1, 3, false)
	for i in roundi(25.0 / DT):
		m.update(DT)
	var av: Flyer = m.players[1]["flyer"]
	av.cut_line(2)
	av.tag = -1
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 999.0
	m.update(DT)
	var tl := av.trailing_line
	var idx := tl.size() / 2
	var mao: Vector3 = tl.pos[idx]
	m.marimba_mao = mao
	m.marimba_trazendo = {"av": av, "cadeia": tl, "idx": idx, "w": tl.inv_mass[idx]}
	av.rebocada = rebocada
	m.marimba_puxando = true
	var maior := 0.0
	for i in roundi(6.0 / DT):
		m.update(DT)
		if not m.world.flyers.has(av) or m.marimba_trazendo.is_empty():
			break
		if i > 30:
			maior = maxf(maior, av.kite.angular_velocity.length())
	return maior


func test_presa_no_ar_nao_rodopia() -> void:
	var sem := _giro_puxando_no_ar(false)
	var com := _giro_puxando_no_ar(true)
	print("      [marimba] avoada puxada no ar: giro máximo %.1f rad/s solta (antes) · %.1f rebocada (agora)" % [sem, com])
	assert_true(com < 4.0, "rebocada não rodopia")
	assert_true(com <= sem, "e gira menos do que no modo de cair solta")
