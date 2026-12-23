extends "res://tests/test_case.gd"
## D-150: pipas com rabiola gigante (10, 20 e 25 m): a rabiola inteira vai
## para a física (mais pedaços), a pipa sobe e voa estável com ela.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const DT := 1.0 / 60.0


func test_rabiolas_gigantes_sobem_e_ficam_estaveis() -> void:
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		if not bool(e.get("gigante", false)):
			continue
		var d := FreeMode.kite_for(i)
		# D-318: as grandes com rabiola de 100 m (pontos a cada ~1,6 m)
		assert_true(absf(d.tail_length - Estilos.rabiola_m(e)) < 0.01, "%s: rabiola inteira" % e["nome"])
		assert_true(d.tail_segments >= 28 and d.tail_length / d.tail_segments < 1.7, "%s: pedaços curtos (rabiola molenga)" % e["nome"])
		var modo := FreeMode.new(1, 3, false)
		modo.put_you_on_hand()
		modo.launch_you(i, 2)
		var eu := modo.you()
		var maior := 0.0
		for k in 20 * 60:
			modo.update(DT)
			maior = maxf(maior, eu.kite.position.y - (modo.players[0]["base"] as Vector3).y)
		print("      [rabiola] %s: subiu até %.1f m, rabiola %d pedaços" % [e["nome"], maior, d.tail_segments])
		assert_true(modo.world.is_finite_state(), "%s: física estável" % e["nome"])
		assert_true(maior > 10.0, "%s: sobe com a rabiola gigante" % e["nome"])


## D-151: saindo da mão (largada da laje) a rabiola de 25 m travava o jogo
## (nascia atravessando a laje e o chão e a física explodia) e, quando não
## travava, a pipa não subia. Agora nasce estendida no ar e a pipa cresce
## com a rabiola: as três sobem da mão como as outras.
func test_rabiolas_gigantes_saem_da_mao() -> void:
	for i in Estilos.ESTILOS.size():
		if not bool(Estilos.ESTILOS[i].get("gigante", false)):
			continue
		var modo := FreeMode.new(1, 3, false)
		modo.world.substeps = 3
		modo.put_you_on_hand()
		modo.launch_you(i, 2, true)
		var eu := modo.you()
		var t := 0.0
		var r := 0
		var maior := 0.0
		while t < 25.0 and bool(modo.players[0].get("sub", false)):
			modo.update(DT)
			r = modo._subir(0, DT)
			t += DT
			for p in eu.tail.pos:
				maior = maxf(maior, p.distance_to(eu.kite.position))
		print("      [rabiola] %s: no alto em %.1f s" % [Estilos.ESTILOS[i]["nome"], t])
		assert_true(modo.world.is_finite_state(), "física estável na largada")
		assert_true(maior < Estilos.rabiola_m(Estilos.ESTILOS[i]) * 1.5 + 5.0, "a rabiola não estoura")
		assert_eq(r, 1, "chegou no alto")
		assert_true(t < 15.0, "sobe em pouco tempo")


func _giro_mandando(i: int, vel := 3.0) -> float:
	var modo := FreeMode.new(1, 3, false)
	modo.put_you_on_hand()
	modo.launch_you(i, 2)
	var eu := modo.you()
	for k in 15 * 60:
		modo.update(DT)
	var giro := 0.0
	var ant := eu.kite.rotation * Vector3.UP
	for k in 3 * 60:
		eu.input.haul_speed = -vel
		modo.update(DT)
		var b := eu.kite.rotation * Vector3.UP
		giro += rad_to_deg(ant.signed_angle_to(b, eu.kite.rotation * Vector3(0.0, 0.0, 1.0)))
		ant = b
	assert_true(modo.world.is_finite_state(), "estável girando")
	return absf(giro)


## D-152: mandando linha o rabiolão gira. Antes, deslizando o dedo numa
## velocidade comum (2 m/s), o de 25 m girava uns 4° em 3 s: a pipa grande
## estica a linha e a rabiola comprida freava o giro a cada passo. Agora o
## giro mandando linha é "firme" nessas pipas: gira o que o dedo pede, nos
## deslizes devagar, médios e rápidos.
func test_rabiolao_gira_mandando_linha() -> void:
	for vel: float in [1.5, 2.0, 3.0]:
		var pedido: float = 100.0 * vel * 3.0 * 0.75   # graus/s por m/s × 3 s (com o bico meio para cima)
		for i in Estilos.ESTILOS.size():
			if not bool(Estilos.ESTILOS[i].get("gigante", false)):
				continue
			var g := _giro_mandando(i, vel)
			print("      [rabiola] %s a %.1f m/s: %.0f° em 3 s" % [Estilos.ESTILOS[i]["nome"], vel, g])
			assert_true(g > pedido, "%s gira mandando linha a %.1f m/s" % [Estilos.ESTILOS[i]["nome"], vel])
			assert_true(g < 100.0 * vel * 3.0 * 1.6, "%s sem virar furacão" % Estilos.ESTILOS[i]["nome"])


## D-154: o rabiolão gira para os DOIS lados, como a pipa comum: tenteando
## para um lado e mandando linha ele descarrega para o lado em que o bico está
## (antes, com o giro firme, ia sempre para o mesmo lado).
func test_rabiolao_gira_para_os_dois_lados() -> void:
	for i in [0] + range(Estilos.ESTILOS.size()).filter(func(k): return bool(Estilos.ESTILOS[k].get("gigante", false))):
		var modo := FreeMode.new(1, 3, false)
		modo.put_you_on_hand()
		modo.launch_you(i, 2)
		var eu := modo.you()
		for k in 12 * 60:
			modo.update(DT)
		var sinais: Array = []
		for lado: float in [1.0, -1.0, 1.0, -1.0]:
			for t in 2:
				eu.input.kick_side = lado
				eu.input.kick_spin = 0.0
				eu.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, modo.world.time)
				for k in 18:
					modo.update(DT)
			var bico := float(eu.kite.call("_nose_ang", eu.kite.rotation * Vector3(0.0, 0.0, 1.0)))
			var giro := 0.0
			var ant := eu.kite.rotation * Vector3.UP
			for k in roundi(1.2 / DT):
				eu.input.haul_speed = -2.0
				modo.update(DT)
				var b := eu.kite.rotation * Vector3.UP
				giro += rad_to_deg(ant.signed_angle_to(b, eu.kite.rotation * Vector3(0.0, 0.0, 1.0)))
				ant = b
			eu.input.haul_speed = 0.0
			for k in 60:
				modo.update(DT)
			if absf(bico) > deg_to_rad(10.0):
				assert_true(signf(giro) == -signf(bico), "%s: descarrega para o lado do bico" % Estilos.ESTILOS[i]["nome"])
			sinais.append(signf(giro))
		print("      [rabiola] %s: lados do giro %s" % [Estilos.ESTILOS[i]["nome"], sinais])
		assert_true(sinais.has(1.0) and sinais.has(-1.0), "%s gira para os dois lados" % Estilos.ESTILOS[i]["nome"])
