extends "res://tests/test_case.gd"
const Livre := preload("res://game/match/livre.gd")
## D-339: o INSPECIONAR mostra a pipa reta, o lado direito, o esquerdo e
## depois a carretilha, e volta tudo para o lugar no fim.


func test_sequencia_da_inspecao() -> void:
	var reta: Dictionary = Livre.inspec_pose_em(1.0)
	assert_true(float(reta["k"]) > 0.99 and absf(float(reta["giro"])) < 0.01, "primeiro, reta na frente")
	assert_true(float(Livre.inspec_pose_em(2.6)["giro"]) > 1.0, "depois vira para um lado")
	assert_true(float(Livre.inspec_pose_em(4.3)["giro"]) < -1.0, "depois para o outro")
	var carr: Dictionary = Livre.inspec_pose_em(6.2)
	assert_true(float(carr["c"]) > 0.99 and float(carr["k"]) < 0.01, "aí a carretilha na frente (a pipa abaixada)")
	assert_true(float(Livre.inspec_pose_em(7.0)["cg"]) > 0.9 and float(Livre.inspec_pose_em(7.9)["cg"]) < -0.9, "a carretilha vira dos dois lados")
	var fim: Dictionary = Livre.inspec_pose_em(Livre.INSPEC_DURA)
	for chave in ["k", "giro", "c", "cg"]:
		assert_true(absf(float(fim[chave])) < 0.01, "no fim, %s volta ao normal" % chave)
	# sem saltos: de um quadro para o outro muda pouco
	var antes: Dictionary = Livre.inspec_pose_em(0.0)
	for i in range(1, 541):
		var agora: Dictionary = Livre.inspec_pose_em(i / 60.0)
		for chave in ["k", "giro", "c", "cg"]:
			assert_true(absf(float(agora[chave]) - float(antes[chave])) < 0.12, "sem pulo em %s" % chave)
		antes = agora
