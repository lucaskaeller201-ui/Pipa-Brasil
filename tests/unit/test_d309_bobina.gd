extends "res://tests/test_case.gd"
## D-309: a linha na carretilha volta por volta: a da avoada entra por cima
## da sua conforme recolhe, sai primeiro, e só some quando vai embora.

const PRETA := Color(0.1, 0.1, 0.1)
const BRANCA := Color(0.95, 0.95, 0.95)


func test_voltas_da_avoada_por_cima() -> void:
	var b := Bobina.new(PRETA, [], 900.0, 914.0)
	b.soltar(100.0)
	assert_near(b.na_carretilha(), 800.0, 0.01)
	assert_near(b.do_lado_de_fora(), 100.0, 0.01)
	# cortaram a sua; você pegou uma avoada de linha branca e deu o nó
	b.perder_alem_de(0.0)
	b.amarrar(BRANCA, [], 50.0)
	assert_near(b.na_carretilha(), 800.0, 0.01, "a sua continua na carretilha")
	# uma volta só
	b.recolher(Bobina.METROS_POR_VOLTA)
	var d := b.desenho()
	assert_true((d["cor"] as Color).is_equal_approx(BRANCA), "a volta de cima é branca")
	assert_true((d["cor_baixo"] as Color).is_equal_approx(PRETA), "ao lado, a preta")
	assert_near(float(d["cobre"]), 1.0 / Bobina.VOLTAS_POR_CAMADA, 1e-4, "uma volta só")
	# mais voltas
	b.recolher(10.0)
	assert_true(float(b.desenho()["cobre"]) > 15.0 / Bobina.VOLTAS_POR_CAMADA)
	# mandando linha, a branca sai primeiro
	b.soltar(5.0)
	assert_near(float(b.camadas[b.camadas.size() - 1]["m"]), Bobina.METROS_POR_VOLTA + 5.0, 0.01)
	# a pipa chegou na mão: a linha dela fica na carretilha
	b.recolher_tudo()
	assert_near(float(b.camadas[b.camadas.size() - 1]["m"]), 50.0, 0.01, "a branca não some")
	assert_true((b.desenho()["cor"] as Color).is_equal_approx(BRANCA))
	# subiu outra pipa: sai a branca primeiro, depois a sua
	b.soltar(60.0)
	assert_true((b.desenho()["cor"] as Color).is_equal_approx(PRETA))
	assert_true((b.fora[0]["cor"] as Color).is_equal_approx(PRETA), "perto da mão, a preta")
	assert_true((b.fora[b.fora.size() - 1]["cor"] as Color).is_equal_approx(BRANCA), "lá na pipa, a branca")
	# cortaram: a branca foi embora com a pipa
	b.perder_alem_de(10.0)
	assert_near(b.do_lado_de_fora(), 10.0, 0.01)
	b.recolher_tudo()
	assert_near(b.na_carretilha(), 800.0, 0.01, "a sua volta; a branca foi embora")


func test_carretilha_esvazia_e_enche() -> void:
	var b := Bobina.new(PRETA, [], 914.0, 914.0)
	assert_near(float(b.desenho()["cheia"]), 1.0, 1e-3)
	b.soltar(457.0)
	assert_near(float(b.desenho()["cheia"]), 0.5, 1e-3)
	b.recolher(457.0)
	assert_near(float(b.desenho()["cheia"]), 1.0, 1e-3)
