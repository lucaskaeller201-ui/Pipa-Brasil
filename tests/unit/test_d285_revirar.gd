extends "res://tests/test_case.gd"
## D-285: revirar a pipa (puxar com o bico de lado, lá no alto) não pode
## "tremer e pular". Antes, com a linha quase frouxa, a pipa capotava para
## lá e para cá (o bico ia e voltava a ~400°/s, até 100 trocas em 8 s).

const DT := 1.0 / 60.0


func _voo(giro: float, el: float, sem: int) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO, 0.15, sem)
	w.substeps = 3
	w.leve = true
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 50.0, el, 0.0, true, 3.0)
	for i in 120:
		w.step(DT)
	# o bico virado para o lado (como depois dos toques), e segura PUXAR
	var eixo := (a.kite.position - a.hand_position).normalized()
	a.kite.rotation = Quaternion(eixo, deg_to_rad(giro)) * a.kite.rotation
	var n0 := a.kite.rotation * Vector3.UP
	var t := 0.0
	var trocas := 0
	var pior := 0.0
	var sinal := 0.0
	while t < 8.0 and not a.cut and a.line_length() > 8.0:
		a.input.haul_speed = 4.0
		w.step(DT)
		t += DT
		var n := a.kite.rotation * Vector3.UP
		var giro_s := rad_to_deg(n0.angle_to(n)) / DT
		var s := signf(n0.cross(n).dot(eixo))
		if t > 0.6 and a.kite.position.y > 3.0:
			pior = maxf(pior, giro_s)
			if giro_s > 60.0 and s != 0.0 and sinal != 0.0 and s != sinal:
				trocas += 1
		if giro_s > 60.0:
			sinal = s
		n0 = n
	return {"trocas": trocas, "pior": pior}


func test_revirar_sem_tremer() -> void:
	var tot := 0
	var pior := 0.0
	for el in [62.0, 72.0]:
		for giro in [70.0, 100.0, -100.0]:
			for sem in 2:
				var r := _voo(giro, el, sem)
				tot += int(r.trocas)
				pior = maxf(pior, float(r.pior))
	print("      [D-285 revirar] 12 voos: trocas do bico %d, giro mais rápido %.0f°/s (antes: 100+ trocas, ~1500°/s)" % [tot, pior])
	assert_true(tot <= 6, "o bico não fica indo e voltando (%d trocas)" % tot)
	assert_true(pior < 400.0, "sem cambalhotas rápidas (%.0f°/s)" % pior)
