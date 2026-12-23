extends "res://tests/test_case.gd"
## D-310: os redemoinhos pequenos do vento balançam a rabiola de lado (ela
## aparece inteira, não colada na linha), e a pipa continua firme.

const DT := 1.0 / 60.0


func _voar(turb: float) -> Dictionary:
	var antes := ParticleChain.turbulencia_rabiola
	ParticleChain.turbulencia_rabiola = turb
	var m := FreeMode.new(0, 5, false)
	m.vento_do_jogo()
	m.world.substeps = 3
	m.world.leve = true
	m.put_you_on_hand()
	m.launch_you(0, 0)
	var f := m.you()
	var lat := 0.0
	var giro := 0.0
	var n := 0
	for i in roundi(30.0 / DT):
		f.input.haul_speed = -3.0 if i * DT < 12.0 else 0.0
		m.update(DT)
		if i * DT > 18.0:
			var t := f.tail
			var a := t.pos[0]
			var ab := (t.pos[t.size() - 1] - a).normalized()
			var mx := 0.0
			for j in t.size():
				var v := t.pos[j] - a
				mx = maxf(mx, (v - ab * v.dot(ab)).length())
			lat += mx
			giro += rad_to_deg(f.kite.angular_velocity.length())
			n += 1
	ParticleChain.turbulencia_rabiola = antes
	return {"lat": lat / n, "giro": giro / n, "finito": m.world.is_finite_state(), "comp": f.tail.rest_total()}


func test_rabiola_balanca_de_lado_e_a_pipa_fica_firme() -> void:
	var sem := _voar(0.0)
	var com := _voar(0.2)   # D-315: o valor do jogo
	print("      [rabiola 15 m] fora da reta %.2f m → %.2f m; giro da pipa %.0f → %.0f°/s" % [sem["lat"], com["lat"], sem["giro"], com["giro"]])
	assert_true(com["finito"])
	assert_near(float(com["comp"]), 30.0, 0.01)   # D-319
	assert_true(float(com["lat"]) > 0.25, "a rabiola balança de lado (S de verdade)")
	assert_true(float(com["lat"]) > float(sem["lat"]) + 0.15)
	assert_true(float(com["giro"]) < float(sem["giro"]) + 8.0, "a pipa continua firme")
