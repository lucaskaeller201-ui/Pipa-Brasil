extends "res://tests/test_case.gd"
const Livre := preload("res://game/match/livre.gd")
## D-339: o INSPECIONAR mostra a pipa reta, o lado direito, o esquerdo e
## depois a carretilha, e volta tudo para o lugar no fim.


func test_sequencia_da_inspecao() -> void:
	var reta: Dictionary = Livre.inspec_pose_em(1.0)
	assert_true(float(reta["k"]) > 0.99 and absf(float(reta["giro"])) < 0.01, "primeiro, reta na frente")
	assert_true(float(Livre.inspec_pose_em(2.7)["giro"]) > 1.0, "depois vira para um lado")
	# D-346: só a frente: volta de frente e vira para o outro lado (nunca de costas)
	assert_near(float(Livre.inspec_pose_em(4.1)["giro"]), 0.0, 0.01, "de frente de novo")
	assert_true(float(Livre.inspec_pose_em(5.5)["giro"]) < -1.0, "o outro lado")
	for i in 700:
		assert_true(absf(float(Livre.inspec_pose_em(i / 60.0)["giro"])) < PI * 0.5, "nunca de costas")
	var carr: Dictionary = Livre.inspec_pose_em(8.5)
	assert_true(float(carr["c"]) > 0.99 and float(carr["k"]) < 0.01, "aí a carretilha na frente (a pipa abaixada)")
	assert_true(float(Livre.inspec_pose_em(9.3)["cg"]) > 0.9 and float(Livre.inspec_pose_em(10.15)["cg"]) < -0.9, "a carretilha vira dos dois lados")
	var fim: Dictionary = Livre.inspec_pose_em(Livre.INSPEC_DURA)
	for chave in ["k", "giro", "c", "cg"]:
		assert_true(absf(float(fim[chave])) < 0.01, "no fim, %s volta ao normal" % chave)
	# sem saltos: de um quadro para o outro muda pouco
	var antes: Dictionary = Livre.inspec_pose_em(0.0)
	for i in range(1, int(Livre.INSPEC_DURA * 60.0) + 1):
		var agora: Dictionary = Livre.inspec_pose_em(i / 60.0)
		for chave in ["k", "giro", "c", "cg"]:
			assert_true(absf(float(agora[chave]) - float(antes[chave])) < 0.12, "sem pulo em %s" % chave)
		antes = agora
