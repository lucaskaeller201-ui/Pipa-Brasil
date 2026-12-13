extends "res://tests/test_case.gd"
## D-241: casa no estilo novo (rua de teste no Bairro).

const CasaEstilo := preload("res://game/world/casa_estilo.gd")


func test_casa_estilizada_leve_e_com_colisao() -> void:
	var b := CasaEstilo.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 6:
		b.casa(Vector3(i * 9.0, 0.0, 0.0), Vector3(7.0, 3.0, 7.5), 1.0, rng)
	var m := b.malha()
	var tri := m.surface_get_array_len(0) / 3
	print("      [casa estilo] 6 casas: %d triângulos, 1 desenho" % tri)
	assert_eq(m.get_surface_count(), 1, "a fileira inteira é uma malha só")
	assert_true(tri < 6 * 3000, "leve: menos de 3 mil triângulos por casa")
	assert_true(b.caixas.size() >= 6, "cada casa tem colisão (a linha bate nela)")
	# a face de cima do corpo olha para cima (nada invertido)
	var a := m.surface_get_arrays(0)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var acima := 0
	for i in v.size():
		if n[i].y > 0.9:
			acima += 1
	assert_true(acima > 0)


func test_rua_de_teste_no_bairro() -> void:
	var Bairro = load("res://game/world/bairro.gd")
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 2, 7, "bairro")
	var rua := raiz.find_child("CasasEstilo", true, false)
	assert_not_null(rua, "as casas no estilo novo estão no Bairro (D-242)")
	raiz.free()
	var raiz2 := Node3D.new()
	tree.root.add_child(raiz2)
	Bairro.criar(raiz2, 2, 7, "praia")
	assert_not_null(raiz2.find_child("CasasEstilo", true, false), "D-243: etapa 3, a Praia também no estilo novo")
	raiz2.free()
