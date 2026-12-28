extends "res://tests/test_case.gd"
## D-344: passando a linha em cima da rabiola de uma pipa no ar e segurando o
## PUXAR (4 m/s), a rabiola dela é fatiada; com o ENROLAR (devagar), não.

const DT := 1.0 / 120.0


func _montagem() -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(6.0)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(0.0, 0.0, 0.0), 40.0, 30.0, 0.0, true)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(8.0, 0.0, 0.0), 30.0, 30.0, 0.0, true)
	for f in w.flyers:
		(f as Flyer).esteira = false
	for i in roundi(12.0 / DT):
		w.step(DT)
	return w


## põe a rabiola de B atravessada em cima da linha de A (como se tivesse
## passado por cima dela)
func _rabiola_em_cima(a: Flyer, b: Flyer) -> void:
	var p: Vector3 = a.line.pos[a.line.size() / 2]
	var n := b.tail.size()
	for k in range(1, n):
		var q := p + Vector3((k - n * 0.5) * 0.25, 0.02, 0.0)
		b.tail.pos[k] = q
		b.tail.prev[k] = q


func _fatia(vel: float) -> float:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(b.tail != null and b.tail.size() >= 6, "B tem rabiola")
	var n0 := b.tail.size()
	for i in roundi(3.0 / DT):
		_rabiola_em_cima(a, b)
		a.input.haul_speed = vel
		w.step(DT)
		for e in w.combat.take_events():
			if e["type"] == "fatiou" and bool(e.get("voando", false)):
				print("      [fatiar a %.1f m/s] fatiou em %.2f s (line_rate %.1f; rabiola %d → %d pontos)" % [vel, i * DT, a.line_rate, n0, b.tail.size()])
				return i * DT
	print("      [fatiar a %.1f m/s] não fatiou (line_rate %.1f; spin %d)" % [vel, a.line_rate, a.kite.spin_mode])
	return -1.0


func test_puxar_fatia_a_rabiola_no_ar() -> void:
	var t := _fatia(4.0)   # PUXAR_BOTAO_VEL
	assert_true(t >= 0.0 and t < 1.5, "segurando o PUXAR, fatia a rabiola (%.2f s)" % t)


func test_enrolar_nao_fatia_a_rabiola() -> void:
	assert_true(_fatia(2.0) < 0.0, "ENROLAR devagar não fatia")
