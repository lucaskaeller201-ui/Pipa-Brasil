extends "res://tests/test_case.gd"
## D-318/D-319: rabiola de 30 m nas pipas comuns e 40 m nas grandes (o
## Lucas; eram 50 e 100), voando firme como antes.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const DT := 1.0 / 60.0


func _gigante() -> int:
	for k in Estilos.ESTILOS.size():
		if bool(Estilos.ESTILOS[k].get("gigante", false)) and float(Estilos.ESTILOS[k].get("rabiola", 0)) > 0.0:
			return k
	return -1


func test_tamanhos() -> void:
	assert_near(FreeMode.kite_for(0).tail_length, 30.0, 1e-6, "comum: 30 m")
	assert_near(FreeMode.kite_for(_gigante()).tail_length, 40.0, 1e-6, "grande: 40 m")
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		if int(e["rabiola"]) <= 0:
			assert_eq(Estilos.rabiola_m(e), 0.0, "%s: sem rabiola continua sem" % e["nome"])


func test_voa_firme_com_a_rabiola_longa() -> void:
	for est in [0, _gigante()]:
		ParticleChain.turbulencia_rabiola = 0.2
		var m := FreeMode.new(0, 5, false)
		m.vento_do_jogo()
		m.world.substeps = 3
		m.world.leve = true
		m.put_you_on_hand()
		m.launch_you(est, 0)
		var f := m.you()
		for i in roundi(20.0 / DT):
			f.input.haul_speed = -3.0 if i * DT < 12.0 else 0.0
			m.update(DT)
		var s1 := 0.0
		var s2 := 0.0
		var n := 0
		var alto := 0.0
		for i in roundi(10.0 / DT):
			m.update(DT)
			var b := f.nose_angle_deg()
			s1 += b
			s2 += b * b
			n += 1
			alto += f.kite.position.y
		ParticleChain.turbulencia_rabiola = 0.0
		var balanco := sqrt(maxf(s2 / n - (s1 / n) * (s1 / n), 0.0))
		print("      [rabiola %.0f m] bico ±%.1f°, pipa a %.0f m" % [f.tail.rest_total(), balanco, alto / n])
		assert_true(m.world.is_finite_state())
		assert_true(balanco < 6.0, "firme")
		assert_true(alto / n > 20.0, "sobe com a rabiola longa")
