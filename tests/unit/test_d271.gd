extends "res://tests/test_case.gd"
## D-271: grafites nas paredes lisas, ferros de espera nas lajes, carrinhos de
## picolé e pipoca (sólidos, fora da rua) e o mural das arquibancadas.

const Bairro := preload("res://game/world/bairro.gd")


func test_grafites_e_ferros_no_morro() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 6, 7, "morro")
	assert_true(Bairro.n_grafites >= 15, "grafites no Morro (%d)" % Bairro.n_grafites)
	assert_true(Bairro.n_ferros >= 5, "ferros de espera no Morro (%d)" % Bairro.n_ferros)
	var g := raiz.find_child("Grafites", true, false) as MeshInstance3D
	assert_not_null(g, "os grafites aparecem")
	# cada grafite é um retângulo colado na parede: 6 vértices, todos com a
	# mesma normal deitada (parede em pé) e a base acima do chão da casa
	var arr := g.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	assert_eq(vs.size(), Bairro.n_grafites * 6, "6 vértices por grafite")
	for i in ns.size():
		assert_near(ns[i].y, 0.0, 0.001, "normal deitada")
	assert_null(raiz.find_child("Carrinhos", true, false), "no Morro não tem carrinho")
	raiz.free()


func test_carrinhos_solidos_e_fora_da_rua() -> void:
	for mapa: String in ["bairro", "praia", "campo"]:
		var raiz := Node3D.new()
		tree.root.add_child(raiz)
		Bairro.criar(raiz, 6, 7, mapa)
		assert_true(Bairro.n_carrinhos >= (3 if mapa == "praia" else 1), "%s: carrinhos (%d)" % [mapa, Bairro.n_carrinhos])
		assert_not_null(raiz.find_child("Carrinhos", true, false), "%s: os carrinhos aparecem" % mapa)
		for p: Vector3 in Bairro.carrinhos:
			assert_false(Bairro._na_rua(p.x, p.z, 1.0, 1.0), "%s: carrinho fora da rua (%s)" % [mapa, p])
			# o boneco não atravessa: em cima do carrinho o chão fica no alto dele
			var topo := Bairro.solidos.chao(p.x, p.z, p.y + 3.0)
			assert_true(topo > p.y + 1.0, "%s: carrinho sólido (%.2f)" % [mapa, topo])
		assert_true(Bairro.n_grafites >= 5, "%s: grafites (%d)" % [mapa, Bairro.n_grafites])
		if mapa == "campo":
			assert_not_null(raiz.find_child("MuralArquibancada", true, false), "o mural nas costas das arquibancadas")
		raiz.free()
