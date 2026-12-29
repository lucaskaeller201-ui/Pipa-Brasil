extends "res://tests/test_case.gd"
## D-348: o vento vira como na vida real: perde a pressão, vira para o outro
## lado (de frente para as costas) enquanto está fraco e pega pressão de novo.

const DT := 1.0 / 60.0
const FreeMode := preload("res://game/modes/free_mode.gd")


func test_vento_perde_forca_vira_e_volta() -> void:
	var m := FreeMode.new(1, 7, false)
	m.eventos_ligados = true
	m.vento_do_jogo()
	m._chefe_conta = 9999.0
	m._hora_conta = 9999.0
	for k in 30:
		m.update(DT)
	var dir0 := m.world.wind.direction.normalized()
	m._clima_conta = 0.01
	var achou := false
	for tentativa in 40:
		m._rng_eventos.seed = tentativa
		m._clima_conta = 0.01
		m.clima = ""
		m.update(DT)
		if m.clima == "virada":
			achou = true
			break
		m.clima = ""
		m._giro_base = m._giro_atual
	assert_true(achou, "veio a virada")
	var mais_forte_de_lado := 0.0
	var mais_fraco := 99.0
	var t_virou := -1.0
	for k in roundi(60.0 / DT):
		m.update(DT)
		var ang := rad_to_deg(dir0.angle_to(m.world.wind.direction.normalized()))
		mais_fraco = minf(mais_fraco, m.world.wind.speed)
		if ang > 20.0 and ang < 160.0:
			mais_forte_de_lado = maxf(mais_forte_de_lado, m.world.wind.speed)
		if t_virou < 0.0 and ang > 179.5:
			t_virou = k * DT
	var fim := rad_to_deg(dir0.angle_to(m.world.wind.direction.normalized()))
	print("      [virada] mais fraco %.1f m/s · de lado no máximo %.1f m/s · virou em %.0f s · terminou a %.0f° com %.1f m/s" % [mais_fraco, mais_forte_de_lado, t_virou, fim, m.world.wind.speed])
	assert_true(mais_fraco < FreeMode.VENTO_JOGO * 0.4, "perdeu a pressão")
	assert_true(mais_forte_de_lado < FreeMode.VENTO_JOGO * 0.45, "só vira enquanto está fraco")
	assert_near(fim, 180.0, 0.5, "ficou de costas (o outro lado)")
	assert_near(m.world.wind.speed, FreeMode.VENTO_JOGO, 0.05, "pegou pressão de novo")
	assert_true(t_virou > 5.0 and t_virou < 40.0, "vira em segundos, não de uma vez")
