extends "res://tests/test_case.gd"
## D-125: a pipa sem rabiola não vira "furacão". Mandando linha ela gira (é
## pipa), mas solta o giro morre logo e ela não capota sem parar; e continua
## no alto. Compara com uma pipa com rabiola do mesmo catálogo.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const DT := 1.0 / 120.0


func _indice(com_rabiola: bool) -> int:
	for i in Estilos.ESTILOS.size():
		if (int(Estilos.ESTILOS[i]["rabiola"]) > 0) == com_rabiola:
			return i
	return 0


func _voo(estilo: int, vento: float) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(vento, 0.15, 7)
	var f := w.add_flyer(FreeMode.kite_for(estilo), Vector3.ZERO, 30.0, 45.0, 0.0, true, 3.0)
	var t := 0.0
	var capota := 0.0
	var gira_solta := 0.0
	var max_w := 0.0
	var elev_soma := 0.0
	var elev_n := 0
	while t < 14.0:
		f.input.clear()
		if t > 3.0 and t < 6.0:
			f.input.haul_speed = -2.0   # mandando linha: gira
		w.step(DT)
		t += DT
		var n := f.kite.rotation * Vector3(0.0, 0.0, 1.0)
		var wv := f.kite.angular_velocity
		var fora := (wv - n * wv.dot(n)).length()
		max_w = maxf(max_w, wv.length())
		if t > 10.0:
			elev_soma += f.elevation_deg()
			elev_n += 1
		if t > 6.0:
			capota += fora * DT
			if t > 7.5:
				gira_solta += absf(wv.dot(n)) * DT
	return {"capota": capota, "voltas_soltas": gira_solta / TAU, "max_w": max_w,
		"elev": elev_soma / maxf(1.0, elev_n), "ok": w.is_finite_state()}


func test_sem_rabiola_nao_vira_furacao() -> void:
	for vento in [4.0, 6.0, 8.0]:
		var com := _voo(_indice(true), vento)
		var sem := _voo(_indice(false), vento)
		print("      [sem rabiola] vento %.0f: com rabiola capota %.2f rad, %.2f voltas soltas, elev %.0f° · sem rabiola capota %.2f rad, %.2f voltas soltas, elev %.0f°" % [
			vento, com["capota"], com["voltas_soltas"], com["elev"], sem["capota"], sem["voltas_soltas"], sem["elev"]])
		assert_true(sem["ok"] and com["ok"])
		assert_true(float(sem["voltas_soltas"]) < 1.5, "solta, ela não fica rodando (vento %.0f)" % vento)
		# balança mais que a de rabiola (é pipa sem rabiola), mas sem capotar sem
		# parar: média abaixo de ~0,7 rad/s depois de soltar
		assert_true(float(sem["capota"]) < float(com["capota"]) * 3.0 + 3.5, "não capota muito mais que a de rabiola")
		assert_true(float(sem["elev"]) > 8.0, "continua no alto (vento %.0f)" % vento)
