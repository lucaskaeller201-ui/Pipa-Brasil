extends "res://tests/test_case.gd"
## D-312: o pipeiro corre mais (6,8 m/s com o dedo a 85%) e o passo no chão
## não patina.


func test_corre_mais_rapido() -> void:
	assert_near(Andador.velocidade_para(0.55), Andador.ANDAR, 0.01, "andando, igual (os bots usam isso)")
	assert_near(Andador.velocidade_para(0.85), 6.8, 0.01, "a 85% do dedo já corre tudo")
	assert_near(Andador.velocidade_para(1.0), 6.8, 0.01)
	assert_true(Andador.velocidade_para(0.7) > 3.0)
