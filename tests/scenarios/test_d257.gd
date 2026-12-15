extends "res://tests/test_case.gd"
## D-257: puxando com o bico de lado, a pipa vai de lado na mesma altura (o
## bico guarda o ângulo com o céu). Antes, com o bico a 90°, ela seguia um
## círculo máximo da esfera da linha e chegava a ~55° de lado já no chão.
const DT := 1.0 / 120.0


func _voo(bico_deg: float, puxa: float, tempo: float, guarda := true) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var dd := KiteDefinition.pipa_rio()
	dd.pull_hold_sky = guarda
	dd.giro_livre = guarda   # D-258: "antes" = sem os dois
	var a := w.add_flyer(dd, Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var t := 0.0
	while t < 6.0:
		w.step(DT)
		t += DT
	var k := a.kite
	var eixo := (k.position - a.pilot.base - Pilot.SHOULDER).normalized()
	k.rotation = (Quaternion(eixo, deg_to_rad(bico_deg)) * k.rotation).normalized()
	k.angular_velocity = Vector3.ZERO
	var r := {"az_max": 0.0, "el_min": 90.0, "v_max": 0.0, "v_fim": 0.0, "el_fim": 0.0}
	var t0 := t
	while t - t0 < tempo:
		a.input.haul_speed = puxa
		w.step(DT)
		t += DT
		var hp := Vector2(k.position.x, -k.position.z)
		var el := rad_to_deg(atan2(k.position.y, hp.length()))
		r["az_max"] = maxf(r["az_max"], rad_to_deg(atan2(absf(hp.x), hp.y)))
		r["el_min"] = minf(r["el_min"], el)
		r["v_max"] = maxf(r["v_max"], k.velocity.length())
		r["v_fim"] = k.velocity.length()
		r["el_fim"] = el
	assert_true(is_finite(k.position.length()), "a física não explode")
	return r


func test_puxando_de_lado_vai_longe_sem_afundar() -> void:
	var r := _voo(90.0, 6.0, 3.0)
	var antes := _voo(90.0, 6.0, 3.0, false)
	print("      [D-257] bico de lado, puxando 3 s: %.0f° de lado, altura mínima %.0f° (sem guardar o ângulo: %.0f°, altura mínima %.0f°)" % [r["az_max"], r["el_min"], antes["az_max"], antes["el_min"]])
	assert_true(antes["el_min"] < 10.0, "antes ela afundava até o chão (%.0f°)" % antes["el_min"])
	assert_true(r["el_min"] >= 35.0, "agora vai de lado sem afundar (%.0f°)" % r["el_min"])
	assert_true(r["az_max"] >= 50.0, "e chega na lateral (%.0f°)" % r["az_max"])


func test_parada_continua_firme_no_alto() -> void:
	var r := _voo(0.0, 0.0, 2.0)
	print("      [D-257] parada: altura %.0f°, %.2f m/s" % [r["el_fim"], r["v_fim"]])
	assert_true(r["el_fim"] > 45.0 and r["el_fim"] < 60.0, "fica no alto (%.0f°)" % r["el_fim"])
	assert_true(r["v_fim"] < 0.5, "parada de verdade")
