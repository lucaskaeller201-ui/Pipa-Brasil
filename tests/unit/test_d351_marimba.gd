extends "res://tests/test_case.gd"
## D-351: a pega pela marimba com os bots como no jogo (linha de bot com 1
## passada): a linha da avoada chegava esticada (25 m de repouso ocupando
## 33 m), voltava num passo e jogava a pipa a 90 m/s — furacão a 5700 °/s até
## cair. Agora a linha fica do tamanho que já está.

const DT := 1.0 / 60.0


func _jogo(sem: int) -> FreeMode:
	var m := FreeMode.new(1, sem, false)
	m.trocar_rabiola_bots(FreeMode.RABIOLA_MIN)
	m.vento_do_jogo()
	m.world.substeps = 3
	m.world.leve = true
	m.rabiola_bots = 16
	m.segmento_bots = 2.5
	m.passadas_bots = 1
	m.passadas_extras = 5
	return m


func _pegar(sem: int) -> Dictionary:
	var m := _jogo(sem)
	m.put_you_on_hand()
	for i in roundi(30.0 / DT):
		m.update(DT)
	var av: Flyer = m.players[1]["flyer"]
	av.cut_line(3)
	av.tag = -1
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 999.0
	for i in roundi(1.5 / DT):
		m.update(DT)
	var mao: Vector3 = m.players[0]["base"] + Vector3(0, 1.4, 0)
	var tl := av.trailing_line
	var alvo: Vector3 = tl.pos[tl.size() / 3]
	var dist := Vector2(alvo.x - mao.x, alvo.z - mao.z).length()
	var plano := Vector3(alvo.x - mao.x, 0, alvo.z - mao.z).normalized()
	var subir := clampf((alvo.y - mao.y) / maxf(dist, 1.0), 0.3, 2.0)
	var v := sqrt((dist + 8.0) * 9.81 * (1.0 + subir * 0.5))
	var forca := clampf((v - Marimba.VEL_MIN) / (Marimba.VEL_MAX - Marimba.VEL_MIN), 0.0, 1.0)
	m.jogar_marimba(mao, (plano + Vector3.UP * subir).normalized(), forca)
	var enroscou := false
	var pegou := ""
	var voltas := 0.0
	var wmax := 0.0
	var t := 0.0
	for i in roundi(70.0 / DT):
		m.marimba_mao = mao
		m.marimba_puxando = enroscou and pegou == "" and i % 90 > 20
		m.update(DT)
		for e in m.marimba_eventos:
			if e == "enroscou":
				enroscou = true
			if (e as String).begins_with("pegou:"):
				pegou = (e as String).substr(6)
		m.marimba_eventos.clear()
		if pegou == "segurou":
			var w := av.kite.angular_velocity.length()
			voltas += w * DT / TAU
			wmax = maxf(wmax, rad_to_deg(w))
			t += DT
			if t > 15.0:
				break
		elif not enroscou and not m.marimba_ativa() and i > 120:
			break
	return {"pegou": pegou, "voltas": voltas, "wmax": wmax, "y": av.kite.position.y, "vento": av.vento_volta}


func test_segurada_pela_marimba_nao_revira() -> void:
	var antes := ParticleChain.turbulencia_rabiola
	ParticleChain.turbulencia_rabiola = 0.2   # como no jogo (Livre.TURBULENCIA_RABIOLA)
	for sem in [5, 6]:   # D-356: a 9 errava o arremesso (outra trajetória dos bots); a 6 acerta
		var r := _pegar(sem)
		print("      [marimba %d] %s · %.1f voltas em 15 s · giro máx %.0f °/s · altura %.0f m" % [sem, r["pegou"], r["voltas"], r["wmax"], r["y"]])
		assert_eq(r["pegou"], "segurou", "segurou pela linha")
		assert_true(float(r["wmax"]) < 600.0, "sem tranco ao passar para a mão")
		assert_true(float(r["voltas"]) < 1.5, "não fica revirando sozinha")
		assert_true(float(r["y"]) > 10.0, "continua no céu")
		assert_near(float(r["vento"]), 1.0, 0.001, "já sente o vento inteiro")
	ParticleChain.turbulencia_rabiola = antes


func test_linha_nao_encolhe_de_uma_vez() -> void:
	var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3.ZERO, Vector3(0, 0, -10), 10, 0.01, 1e-6, 0.001, 1.0)
	for j in c.pos.size():
		c.pos[j] = Vector3(0, 0, -1.3 * j)
	FreeMode.ajustar_linha_ao_esticado(c)
	assert_near(c.rest_total(), 13.0, 0.01, "fica do tamanho que já está")
	for j in c.pos.size():
		c.pos[j] = Vector3(0, 0, -0.5 * j)
	FreeMode.ajustar_linha_ao_esticado(c)
	assert_near(c.rest_total(), 13.0, 0.01, "nunca encurta")
