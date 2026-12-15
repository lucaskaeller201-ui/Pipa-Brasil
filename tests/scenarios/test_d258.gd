extends "res://tests/test_case.gd"
## D-258: giro de 360° puxando ("tem que ser fácil puxar os 360"; opção 2:
## soltando, o vento traz a pipa de volta para a frente, devagar). Com o bico
## de lado e puxando, a pipa passa da lateral e vai para trás do pipeiro sem
## afundar; soltando lá atrás, volta para a frente sem cair; parada, igual.
const DT := 1.0 / 120.0


func _giro(bico_deg: float, puxa: float, puxando_s: float, depois_s: float) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 60.0, 30.0, 0.0, true, 3.0)
	var t := 0.0
	while t < 6.0:
		w.step(DT)
		t += DT
	var k := a.kite
	var eixo := (k.position - a.pilot.base - Pilot.SHOULDER).normalized()
	k.rotation = (Quaternion(eixo, deg_to_rad(bico_deg)) * k.rotation).normalized()
	k.angular_velocity = Vector3.ZERO
	var r := {"az_4s": 0.0, "az_max": 0.0, "el_min": 90.0, "az_fim": 0.0, "el_min_depois": 90.0}
	var az_prev := 0.0
	var az := 0.0
	var t0 := t
	while t - t0 < puxando_s + depois_s:
		var puxando := t - t0 < puxando_s
		a.input.haul_speed = puxa if puxando else 0.0
		w.step(DT)
		t += DT
		var hp := Vector2(k.position.x, -k.position.z)
		var agora := rad_to_deg(atan2(hp.x, hp.y))
		az += wrapf(agora - az_prev, -180.0, 180.0)
		az_prev = agora
		var el := rad_to_deg(atan2(k.position.y, hp.length()))
		if t - t0 <= 4.0:
			r["az_4s"] = absf(az)
		r["az_max"] = maxf(r["az_max"], absf(az))
		if puxando:
			r["el_min"] = minf(r["el_min"], el)
		else:
			r["el_min_depois"] = minf(r["el_min_depois"], el)
	r["az_fim"] = absf(az)
	assert_true(w.is_finite_state(), "a física não explode")
	return r


func test_puxando_passa_da_lateral_e_vai_para_tras() -> void:
	var r := _giro(90.0, 6.0, 6.0, 0.0)
	print("      [D-258] puxando a 6 m/s com o bico de lado: %.0f° em 4 s, %.0f° em 6 s, altura mínima %.0f°" % [r["az_4s"], r["az_max"], r["el_min"]])
	assert_true(r["az_4s"] >= 90.0, "chega na mão de quem está do lado em 4 s (%.0f°)" % r["az_4s"])
	assert_true(r["az_max"] >= 150.0, "e vai para trás do pipeiro (%.0f°)" % r["az_max"])
	assert_true(r["el_min"] >= 30.0, "sem afundar (%.0f°)" % r["el_min"])


func test_puxando_devagar_tambem_vai() -> void:
	var r := _giro(90.0, 3.0, 8.0, 0.0)
	print("      [D-258] puxando a 3 m/s: %.0f° em 8 s" % r["az_max"])
	assert_true(r["az_max"] >= 110.0, "passa da lateral puxando devagar (%.0f°)" % r["az_max"])


func test_soltando_o_vento_traz_de_volta_sem_cair() -> void:
	var r := _giro(90.0, 6.0, 4.0, 8.0)
	print("      [D-258] soltou a %.0f°: 8 s depois a %.0f°, altura mínima %.0f°" % [r["az_max"], r["az_fim"], r["el_min_depois"]])
	assert_true(r["az_fim"] < r["az_max"] - 40.0, "o vento traz de volta para a frente")
	assert_true(r["el_min_depois"] >= 25.0, "sem cair (%.0f°)" % r["el_min_depois"])
