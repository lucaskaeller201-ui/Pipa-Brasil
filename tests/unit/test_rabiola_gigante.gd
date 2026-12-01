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
		assert_true(absf(d.tail_length - float(e["rabiola"])) < 0.01, "%s: rabiola inteira" % e["nome"])
		assert_true(d.tail_segments >= 28 and d.tail_length / d.tail_segments < 0.45, "%s: pedaços curtos (rabiola molenga)" % e["nome"])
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
		assert_true(maior < float(Estilos.ESTILOS[i]["rabiola"]) * 1.5 + 5.0, "a rabiola não estoura")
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
