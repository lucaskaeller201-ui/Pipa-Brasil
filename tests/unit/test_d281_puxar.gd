extends "res://tests/test_case.gd"
## D-281: segurando PUXAR por muito tempo com a pipa no alto, ela não pode
## ficar "travada" (passar por cima da cabeça, a linha afrouxar, dar voltas)
## — pedido do Lucas: "coloque uma pipa no alto e segure uns 20 segundos o
## botão de puxar". Ela sobe até o teto da janela e vem descendo com a linha
## esticada até a mão.


func _voo(sem: int, az: float, el: float) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0, 0.15, sem)
	w.substeps = 3
	w.leve = true
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 66.0, el, az, true, 3.0)
	for i in 120:
		w.step(1.0 / 60.0)
	var t := 0.0
	var frouxa := 0.0   # s com a linha frouxa depois dos 3 primeiros segundos
	var seguida := 0.0
	var pior := 0.0
	var voltas := 0.0   # quanto o bico girou em volta da linha (rad)
	var bico0 := a.kite.rotation * Vector3.UP
	while t < 22.0 and not a.cut and a.line_length() > 8.0:
		a.input.haul_speed = 4.0
		w.step(1.0 / 60.0)
		t += 1.0 / 60.0
		var bico := a.kite.rotation * Vector3.UP
		voltas += bico0.angle_to(bico)
		bico0 = bico
		if t > 3.0 and a.tension < 2.0 and a.kite.position.y > 4.0:
			frouxa += 1.0 / 60.0
			seguida += 1.0 / 60.0
			pior = maxf(pior, seguida)
		else:
			seguida = 0.0
	return {"t": t, "frouxa": frouxa, "pior": pior, "chegou": a.line_length() <= 8.0, "voltas": voltas}


func test_segurar_puxar_vem_sem_travar() -> void:
	var tot := 0.0
	var pior := 0.0
	var chegaram := 0
	var giro := 0.0
	var n := 0
	for sem in 2:
		for az in [-35.0, 0.0, 35.0]:
			for el in [40.0, 55.0]:
				var r := _voo(sem, az, el)
				tot += r.frouxa
				pior = maxf(pior, r.pior)
				giro = maxf(giro, r.voltas)
				n += 1
				if r.chegou:
					chegaram += 1
	print("      [D-281 segurar puxar] %d voos: frouxa %.1f s, pior %.1f s, chegaram %d, bico girou até %.0f°" % [n, tot, pior, chegaram, rad_to_deg(giro)])
	assert_eq(chegaram, n, "todas chegam na mão segurando PUXAR")
	assert_true(tot < 1.0, "linha frouxa no total %.1f s (antes da D-281: 7,4 s, a pior 1,8 s seguida)" % tot)
	assert_true(pior < 0.5, "nenhuma afrouxada longa (%.1f s)" % pior)
