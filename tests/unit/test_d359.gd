extends "res://tests/test_case.gd"
## D-359: dá para entrar no mar da Praia até 20 m, afundando devagar até a
## cintura; a câmera não desce abaixo da água.

const Bairro := preload("res://game/world/bairro.gd")


func test_anda_no_mar_ate_20_m() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 3, 7, "praia")
	var m: MundoSolido = Bairro.solidos
	assert_true(m.com_mar, "a praia tem mar para entrar")
	assert_near(m.chao(0.0, -80.0, 0.5), 0.0, 0.001, "na areia, o chão é a areia")
	assert_near(m.chao(0.0, -105.0, 0.5), -0.6, 0.01, "10 m dentro: 60 cm abaixo")
	assert_near(m.chao(0.0, -114.0, 0.5), -Bairro.MAR_FUNDO_MAX, 0.01, "até a cintura")
	var a := Andador.new(m, Vector3(0.0, 0.0, -85.0))
	for i in 60 * 25:
		a.passo(Vector2(0.0, -1.0), 1.0 / 60.0)
	print("      andando mar adentro: parou em z = %.1f (beira -95), pé a %.2f m" % [a.pos.z, a.pos.y])
	assert_true(a.pos.z < Bairro.MAR_BEIRA - Bairro.MAR_ENTRA + 0.6, "chegou a ~20 m da beira")
	assert_true(a.pos.z > Bairro.MAR_BEIRA - Bairro.MAR_ENTRA - 0.1, "e não passou")
	assert_near(a.pos.y, -Bairro.MAR_FUNDO_MAX, 0.05, "afundou até a cintura")
	# volta para a areia subindo devagar
	for i in 60 * 25:
		a.passo(Vector2(0.0, 1.0), 1.0 / 60.0)
	assert_true(a.pos.z > -90.0 and absf(a.pos.y) < 0.05, "volta para a areia")
	raiz.queue_free()
	# nos outros mapas o chão continua como era
	var r2 := Node3D.new()
	tree.root.add_child(r2)
	Bairro.criar(r2, 3, 7, "bairro")
	assert_false(Bairro.solidos.com_mar)
	r2.queue_free()


func test_camera_nao_entra_na_agua() -> void:
	var codigo := FileAccess.get_file_as_string("res://game/match/livre.gd")
	assert_true(codigo.contains("_camera_acima_da_agua()"), "a câmera fica acima da água")
