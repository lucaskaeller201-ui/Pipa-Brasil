extends "res://tests/test_case.gd"
## D-349 (vídeo do Lucas, aparando e puxando): soltando o PUXAR a trava sumia
## de uma vez e a pipa capotava (até 800 °/s em 0,1 s, a "tábua"); a aparada
## pela rabiola girava a 300 °/s ("furacão").

const DT := 1.0 / 60.0


func _puxa_e_solta(sem: int) -> float:
	var antes := ParticleChain.turbulencia_rabiola
	ParticleChain.turbulencia_rabiola = 0.2
	var m := FreeMode.new(0, sem, false)
	m.vento_do_jogo()
	m.world.substeps = 3
	m.world.leve = true
	m.put_you_on_hand()
	for i in 30:
		m.update(DT)
	m.launch_you(-1, -1, true)
	for i in roundi(6.0 / DT):
		m.subir(DT)
		m.update(DT)
	var f := m.you()
	f.extra_sweeps = 5
	for i in roundi(12.0 / DT):
		f.input.haul_speed = -6.0 if f.line.rest_total() < 70.0 else 0.0
		m.update(DT)
	f.input.haul_speed = 0.0
	for i in roundi(5.0 / DT):
		m.update(DT)
	# puxa até a linha curta e solta: o pico logo depois de soltar
	var soltou := -1
	var pico := 0.0
	for i in roundi(16.0 / DT):
		var pux := f.line.rest_total() > 15.0
		f.input.haul_speed = 4.0 if pux else 0.0
		if not pux and soltou < 0:
			soltou = i
		m.update(DT)
		if soltou >= 0 and i - soltou < roundi(1.5 / DT):
			pico = maxf(pico, rad_to_deg(f.kite.angular_velocity.length()))
	ParticleChain.turbulencia_rabiola = antes
	return pico


func test_soltar_o_puxar_sem_tranco() -> void:
	var pico := _puxa_e_solta(2)
	print("      [soltou o PUXAR] pico de giro %.0f °/s (era 795)" % pico)
	assert_true(pico < 450.0, "sem capotar de uma vez ao soltar")


func test_aparada_pela_rabiola_gira_devagar() -> void:
	assert_true(KiteBody.TAIL_TOW_SPIN_DEG <= 130.0, "parafuso mais calmo (era 300 °/s)")
	assert_true(KiteBody.REBOQUE_TETO <= 150.0)
