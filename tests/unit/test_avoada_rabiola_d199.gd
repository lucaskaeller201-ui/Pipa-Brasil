extends "res://tests/test_case.gd"
## D-199: avoada balança de um lado para o outro sem girar (esteira de
## redemoinhos travada no balanço da rabiola) e rabiolas de pelo menos 10 m.


func _balanco(def: KiteDefinition, semente: int) -> Array:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0, 0.15, semente)
	w.substeps = 3
	w.leve = true
	var f := w.add_flyer(def, Vector3.ZERO, 40.0, 50.0, 0.0, true, 3.0)
	for k in 300:
		w.step(1.0 / 60.0)
	f.cut_line(f.line.size() - 4)
	var ant := f.kite.rotation * Vector3.UP
	var ang := 0.0
	var lat := []
	var t := 0.0
	while t < 12.0 and f.kite.position.y > 1.5:
		w.step(1.0 / 60.0)
		t += 1.0 / 60.0
		var nrm := f.kite.rotation * Vector3.BACK
		var b := f.kite.rotation * Vector3.UP
		var b0 := (ant - nrm * ant.dot(nrm)).normalized()
		ang += b0.signed_angle_to(b, nrm)
		ant = b
		lat.append(f.kite.position.x)
	# balanço de lado: desvio da média móvel de 3 s
	var dev := 0.0
	var n := 0
	for k in range(90, lat.size() - 90):
		var mm := 0.0
		for j in range(k - 90, k + 90, 6):
			mm += lat[j]
		mm /= 30.0
		dev += pow(lat[k] - mm, 2)
		n += 1
	return [sqrt(dev / maxf(n, 1)), absf(ang) / TAU]


func test_avoada_balanca_sem_girar() -> void:
	var def := FreeMode.kite_for(1)
	var sem := 0.0
	var com := 0.0
	var voltas := 0.0
	for s in [1, 2]:
		KiteBody.ESTEIRA_CL = 0.0
		var cm := KiteBody.ESTEIRA_CM
		KiteBody.ESTEIRA_CM = 0.0
		sem += float(_balanco(FreeMode.kite_for(1), s)[0]) / 2.0
		KiteBody.ESTEIRA_CL = 0.8
		KiteBody.ESTEIRA_CM = cm
		var r := _balanco(FreeMode.kite_for(1), s)
		com += float(r[0]) / 2.0
		voltas = maxf(voltas, float(r[1]))
	print("      [avoada D-199] balanço de lado ±%.2f m (sem a esteira ±%.2f m), voltas %.1f" % [com, sem, voltas])
	assert_true(com > 0.3, "balança de um lado para o outro (±%.2f m)" % com)
	assert_true(com > 3.0 * sem, "o balanço vem da esteira")
	assert_true(voltas < 0.5, "não gira como furacão (%.1f voltas)" % voltas)


func test_rabiolas_de_pelo_menos_10_m() -> void:
	var curtas := 0
	for k in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[k]
		var d := FreeMode.kite_for(k)
		if float(e.get("rabiola", 5)) > 0.0 and d.tail_length < 10.0 - 1e-6:
			curtas += 1
	assert_eq(curtas, 0, "nenhuma pipa com rabiola menor que 10 m")
	var m := FreeMode.new(2, 3)
	m.trocar_rabiola_bots(FreeMode.RABIOLA_MIN)
	assert_true((m.players[1]["flyer"] as Flyer).kite.definition.tail_length >= 10.0 - 1e-6, "bots com rabiola de 10 m")


const Estilos := preload("res://game/views/estilos_pipa.gd")
