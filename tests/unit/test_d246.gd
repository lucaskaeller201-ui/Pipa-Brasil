extends "res://tests/test_case.gd"
## D-246: escada de mão colada na parede; mãos e pipa não entram na parede.

const Bairro := preload("res://game/world/bairro.gd")


func test_escada_quase_em_pe() -> void:
	var ang := rad_to_deg(atan(Bairro.ESCADA_MAO_INCL))
	print("      [D-246] escada de mão a %.0f°" % ang)
	assert_true(ang > 75.0 and ang < 82.0, "encostada na parede (era 62°)")
	var e: Dictionary = Bairro.ESCADA
	assert_true(float(e["x_pe"]) - float(e["x_topo"]) < 2.0, "o pé fica perto da parede")


func _mundo_com_parede() -> MundoSolido:
	var m := MundoSolido.new()
	m.limites = Rect2(-50.0, -50.0, 100.0, 100.0)
	m.add_caixa(Vector3(0.0, 1.5, -5.0), Vector3(8.0, 3.0, 0.3))    # parede de casa (de z −5,15 a −4,85)
	m.add_caixa(Vector3(10.0, 0.45, -5.0), Vector3(8.0, 0.9, 0.2))  # mureta (mais baixa que as mãos)
	return m


func test_maos_nao_entram_na_parede() -> void:
	var m := _mundo_com_parede()
	var a := Andador.new(m, Vector3(0.0, 0.0, 0.0))
	for k in 180:   # 3 s correndo de frente para a parede
		a.passo(Vector2(0.0, -1.0), 1.0 / 60.0)
		a.afastar_da_frente(Vector2(0.0, -1.0))
	var ate := a.pos.z - (-4.85)
	print("      [D-246] parou a %.2f m da parede (o corpo tem 0,3 m de raio)" % ate)
	assert_true(ate >= Andador.ALCANCE_MAOS - 0.06, "as mãos (0,8 m à frente) ficam fora da parede")
	# de lado para a parede ele passa rente (nada muda)
	var b := Andador.new(m, Vector3(-6.0, 0.0, -4.4))
	for k in 60:
		b.passo(Vector2(1.0, 0.0), 1.0 / 60.0)
		b.afastar_da_frente(Vector2(1.0, 0.0))
	assert_near(b.pos.z, -4.4, 0.02, "andando ao longo da parede, continua rente")
	# na mureta (mais baixa que as mãos) chega encostado, como antes
	var c := Andador.new(m, Vector3(10.0, 0.0, 0.0))
	for k in 180:
		c.passo(Vector2(0.0, -1.0), 1.0 / 60.0)
		c.afastar_da_frente(Vector2(0.0, -1.0))
	print("      [D-246] na mureta: a %.2f m" % (c.pos.z - (-4.9)))
	assert_true(c.pos.z - (-4.9) < 0.4, "na mureta encosta (debruça na beira da laje)")


func test_chega_no_pe_da_escada_de_frente() -> void:
	# escada (rampa de 78°) encostada na parede: dá para chegar e subir de frente
	var m := MundoSolido.new()
	m.limites = Rect2(-50.0, -50.0, 100.0, 100.0)
	m.add_caixa(Vector3(0.0, 3.0, -8.0), Vector3(8.0, 6.0, 6.0))   # casa (frente em z = −5)
	var incl := Bairro.ESCADA_MAO_INCL
	var run := 6.0 / incl
	# sobe para −z: alto (6 m) em z = −5, pé em z = −5 + run
	m.add_rampa(Vector3(-0.4, 0.0, -5.0), Vector3(0.4, 0.0, -5.0 + run), 2, 6.0, 0.0)
	var a := Andador.new(m, Vector3(0.0, 0.0, 3.0))
	var subiu := 0.0
	for k in 600:
		a.passo(Vector2(0.0, -1.0), 1.0 / 60.0)
		a.afastar_da_frente(Vector2(0.0, -1.0))
		subiu = maxf(subiu, a.pos.y)
	print("      [D-246] de frente para a escada: subiu até %.1f m" % subiu)
	assert_true(subiu > 3.0, "a escada não conta como parede para as mãos")
