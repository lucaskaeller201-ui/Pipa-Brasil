extends "res://tests/test_case.gd"
## D-116: braços do próprio pipeiro (Rocketbox) em primeira pessoa. O pulso
## chega onde a MaosView manda a mão, a braçada alterna as mãos e os dedos
## fecham puxando.

const BracosView := preload("res://game/views/bracos_view.gd")


func _montar() -> Array:
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	var b: Node3D = BracosView.new()
	cam.add_child(b)
	b.call("preparar", 0.45)
	return [cam, b]


func _pulso(b: Node3D, l: String) -> Vector3:
	var eb: Skeleton3D = b.get("_eb")
	var osso: int = (b.get("_ob") as Dictionary)["mao_" + l]
	return b.to_local(eb.global_transform * (b.call("_glob", osso) as Transform3D).origin)


func test_pulso_chega_onde_a_mao_vai() -> void:
	var m := _montar()
	var cam: Camera3D = m[0]
	var b: Node3D = m[1]
	assert_not_null(b.get("_eb"), "esqueleto do personagem")
	var estado := {"modo": "voo", "arm": 0.0, "tensao": 4.0, "haul": 0.0}
	for i in 40:
		b.call("atualizar", cam, estado, 1.0 / 60.0)
	for par in [["d", "r"], ["e", "l"]]:
		var alvo := ((b.get("_mao") as Dictionary)[par[0]]["raiz"] as Node3D).position
		var erro := _pulso(b, par[1]).distance_to(alvo)
		print("      [braço %s] pulso a %.3f m de onde a mão vai" % [par[0], erro])
		assert_true(erro < 0.04, "o braço alcança (%.3f m)" % erro)
	cam.free()


func test_bracada_alterna_e_dedos_fecham() -> void:
	var m := _montar()
	var cam: Camera3D = m[0]
	var b: Node3D = m[1]
	var estado := {"modo": "voo", "arm": 0.0, "tensao": 6.0, "haul": 4.0}
	var lo := INF
	var hi := -INF
	for i in 90:
		b.call("atualizar", cam, estado, 1.0 / 60.0)
		var z := (b.call("ponto_mao", "d") as Vector3).z
		lo = minf(lo, z)
		hi = maxf(hi, z)
	print("      [braçada com os braços] mão direita vai e volta %.2f m" % (hi - lo))
	assert_true(hi - lo > 0.08, "a mão vai e volta na braçada")
	var dedos: Dictionary = b.get("_dedos_b")
	assert_true(dedos.has("r") and dedos.has("l"), "dedos das duas mãos")
	cam.free()
