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
