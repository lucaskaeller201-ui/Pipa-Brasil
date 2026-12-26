extends "res://tests/test_case.gd"

const DT := 1.0 / 60.0


## D-329: bot com a pipa de bico deitado (de lado, baixando): solta a
## carretilha e a pipa endireita, em vez de ir descendo até o chão.
func test_bot_endireita_a_pipa_deitada() -> void:
	var resultados := {}
	for ligado in [false, true]:
		var m := FreeMode.new(1, 3, true)
		m.vento_do_jogo()
		m.desafogar_ligado = ligado
		for k in roundi(25.0 / DT):
			m.update(DT)
		var f: Flyer = m.players[1]["flyer"]
		var linha := (f.kite.position - f.hand_position).normalized()
		f.kite.reset_pose(f.kite.position, Quaternion(linha, deg_to_rad(105.0)) * f.kite.rotation)
		if absf(f.nose_angle_deg()) < 80.0:
			f.kite.reset_pose(f.kite.position, Quaternion(linha, deg_to_rad(-210.0)) * f.kite.rotation)
		var bico0 := f.nose_angle_deg()
		var el_min := 90.0
		var endireitou := -1.0
		for k in roundi(12.0 / DT):
			m.update(DT)
			f = m.players[1]["flyer"]
			if f == null or f.cut:
				break
			el_min = minf(el_min, f.elevation_deg())
			if endireitou < 0.0 and absf(f.nose_angle_deg()) < 45.0:
				endireitou = k * DT
		resultados[ligado] = [bico0, endireitou, el_min]
	print("      [bico deitado] sem: bico %.0f°, endireitou em %.1f s, elevação mín %.0f° · com: bico %.0f°, endireitou em %.1f s, elevação mín %.0f°" % [
		resultados[false][0], resultados[false][1], resultados[false][2], resultados[true][0], resultados[true][1], resultados[true][2]])
	assert_true(float(resultados[true][1]) >= 0.0, "com o bico deitado, o bot endireita a pipa")
	assert_true(float(resultados[true][2]) > 3.0, "e ela não vai ao chão")
