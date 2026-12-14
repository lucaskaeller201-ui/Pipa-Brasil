extends "res://tests/test_case.gd"
## D-155: mandando linha sai um pouco mais de linha por gesto (pega distância
## mais rápido), sem mudar o giro (que segue o gesto do dedo).

const DT := 1.0 / 60.0


func _mandar(fator: float) -> Array:
	var modo := FreeMode.new(1, 3, false)
	# D-251: a linha a mais por gesto sai com a pipa puxando (o vento do jogo)
	modo.vento_do_jogo()
	modo.put_you_on_hand()
	modo.launch_you(0, 2)
	var eu := modo.you()
	for k in 12 * 60:
		modo.update(DT)
	var antes := eu.line_length()
	var giro_max := 0.0
	for k in 3 * 60:
		eu.input.linha_por_gesto = fator
		eu.input.haul_speed = -2.5
		modo.update(DT)
		giro_max = maxf(giro_max, eu.kite.give_speed)
	return [eu.line_length() - antes, giro_max]


func test_mais_linha_por_gesto_sem_mudar_o_giro() -> void:
	var normal := _mandar(1.0)
	var mais := _mandar(1.35)
	print("      [mandar linha] em 3 s: %.1f m (antes %.1f m); gesto do giro %.1f m/s (antes %.1f)" % [mais[0], normal[0], mais[1], normal[1]])
	assert_true(float(mais[0]) > float(normal[0]) * 1.15, "sai mais linha")
	assert_true(float(mais[0]) < float(normal[0]) * 1.4, "sem exagero")
	assert_near(float(mais[1]), float(normal[1]), 0.01, "o giro segue o mesmo gesto")


func test_regulagem_passa_na_copia_e_nao_zera() -> void:
	var a := PilotInput.new()
	a.linha_por_gesto = 1.25
	a.clear()
	assert_eq(a.linha_por_gesto, 1.25, "clear() não zera a regulagem")
	var b := PilotInput.new()
	b.copy_from(a)
	assert_eq(b.linha_por_gesto, 1.25)
