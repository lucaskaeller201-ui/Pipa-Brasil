extends "res://tests/test_case.gd"
## D-281: boné de verdade (aba curva, na medida da cabeça) e o placar do relô.
const Pessoa := preload("res://game/world/pessoa.gd")


func test_bone_com_aba_curva_na_frente() -> void:
	for nome in Pessoa.CABECAS:
		var m: ArrayMesh = Pessoa.malha_bone(nome)
		assert_true(m != null and m.get_surface_count() == 1, "boné de %s" % nome)
		var c: Array = Pessoa.CABECAS[nome]
		var aabb := m.get_aabb()
		var frente := float(c[3]) + float(c[2])
		# a aba passa da testa uns 7 cm, a copa cobre o topo da cabeça
		assert_true(aabb.end.z > frente + 0.05, "%s: aba para a frente (%.3f × testa %.3f)" % [nome, aabb.end.z, frente])
		assert_true(aabb.end.y > float(c[0]), "%s: a copa cobre o topo" % nome)
		assert_true(aabb.position.z < float(c[3]) - float(c[2]) + 0.01, "%s: cobre a nuca" % nome)
		# aba curva: as pontas descem abaixo do meio da aba
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var meio_y := -INF
		var ponta_y := INF
		for p in v:
			if p.z > frente + 0.04 and absf(p.x) < 0.01:
				meio_y = maxf(meio_y, p.y)
			if absf(p.x) > float(c[1]) * 0.8 and p.z > float(c[3]):
				ponta_y = minf(ponta_y, p.y)
		assert_true(ponta_y < meio_y - 0.015, "%s: pontas da aba descem (aba torta) %.3f × %.3f" % [nome, ponta_y, meio_y])
		assert_true(v.size() < 12000, "%s: leve (%d vértices)" % [nome, v.size()])


func test_placar_do_relo() -> void:
	var t := FreeMode.placar_relo(true, 0.72, 8.2, 0.0)
	assert_true(t.begins_with("Você cortou em 0,7 s"), t)
	assert_true(t.contains("sua 8,2, dele 0,0 m/s"), t)
	assert_true(t.contains("num ponto só"), t)
	var t2 := FreeMode.placar_relo(false, 1.2, 12.2, 3.9)
	assert_true(t2.begins_with("Você foi cortado em 1,2 s") and t2.contains("sua 3,9, dele 12,2"), t2)
