extends "res://tests/test_case.gd"
## D-270: subir na arquibancada pela escadaria, letreiro da loja aceso à
## noite e os detalhes da rua (faixas, lixeiras, orelhões, placas, bueiros).

const Bairro := preload("res://game/world/bairro.gd")


func test_subir_na_arquibancada() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 6, 7, "campo")
	var m: MundoSolido = Bairro.solidos
	var c: Vector3 = Bairro.CAMPO_CENTRO
	var w: float = Bairro.CAMPO_TAM.x
	var l: float = Bairro.CAMPO_TAM.y
	for lado: float in [-1.0, 1.0]:
		var xb: float = c.x + lado * (w * 0.5 + 4.0)
		var zc: float = c.z + l * 0.5 + 0.95
		# subindo a escada de pouco em pouco (degrau de 45 cm no máximo)
		var y := 0.0
		for k in 51:
			var x := xb + lado * 5.0 * float(k) / 50.0
			var ny := m.chao(x, zc, y + 0.45)
			assert_true(ny >= y - 0.01, "lado %d: a escada não desce no meio (%.2f → %.2f)" % [lado, y, ny])
			y = ny
		assert_near(y, Bairro.ARQUIBANCADA.y, 0.05, "lado %d: chega lá em cima" % lado)
		# do patamar passa para o último degrau (mesma altura)
		var topo := m.chao(xb + lado * 5.5, c.z + l * 0.5 - 1.0, y + 0.45)
		assert_near(topo, Bairro.ARQUIBANCADA.y, 0.05, "lado %d: anda no último degrau" % lado)
	assert_not_null(raiz.find_child("Escadaria", true, false), "a escadaria aparece")
	assert_true(Bairro.n_detalhes_rua >= 30, "detalhes da rua (%d)" % Bairro.n_detalhes_rua)
	raiz.free()


func test_letreiro_acende_a_noite() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 6, 7, "bairro")
	var let := raiz.find_child("LojaLetreiro", true, false) as MeshInstance3D
	assert_not_null(let, "o letreiro da loja")
	var mat := let.material_override as StandardMaterial3D
	assert_near(mat.emission_energy_multiplier, 0.0, 0.001, "de dia apagado")
	Bairro.acender_noite(raiz, true)
	assert_true(mat.emission_energy_multiplier > 1.0, "à noite aceso")
	Bairro.acender_noite(raiz, false)
	assert_near(mat.emission_energy_multiplier, 0.0, 0.001, "de manhã apaga")
	raiz.free()
