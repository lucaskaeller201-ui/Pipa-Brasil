extends "res://tests/test_case.gd"
## D-348: a avoada pega pela linha com a marimba não revira sozinha na sua
## mão: ela voava sentindo o vento de avoada e passava a sentir o vento
## inteiro de uma vez (tranco de até 1900 °/s). Agora o vento volta aos poucos
## e o primeiro segundo é de acomodar. (Com a configuração do jogo.)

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
	for p in m.players:
		if p["flyer"] != null:
			(p["flyer"] as Flyer).extra_sweeps = 5 if int(p["flyer"].tag) == 0 else 4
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
	for sem in [9, 13]:
		var r := _pegar(sem)
		print("      [marimba %d] %s · %.1f voltas em 15 s · giro máx %.0f °/s · altura %.0f m" % [sem, r["pegou"], r["voltas"], r["wmax"], r["y"]])
		assert_eq(r["pegou"], "segurou", "segurou pela linha")
		assert_true(float(r["wmax"]) < 600.0, "sem tranco ao passar para a mão")
		assert_true(float(r["voltas"]) < 1.5, "não fica revirando sozinha")
		assert_true(float(r["y"]) > 10.0, "continua no céu")
		assert_near(float(r["vento"]), 1.0, 0.001, "já sente o vento inteiro")
	ParticleChain.turbulencia_rabiola = antes


func test_vento_volta_aos_poucos() -> void:
	var w := SimWorld.create_flight(WindField.new(10.0), KiteDefinition.raia_laboratorio(), 30.0, 30.0, 0.0, 4, true)
	var f: Flyer = w.flyers[0]
	f.vento_avoada = 0.38
	f.vento_volta = 0.0
	var meio := -1.0
	for i in roundi(3.0 / DT):
		w.step(DT)
		if meio < 0.0 and f.vento_volta >= 0.5:
			meio = w.time
	assert_near(meio, Flyer.VENTO_VOLTA_S * 0.5, 0.05)
	assert_eq(f.vento_volta, 1.0)
