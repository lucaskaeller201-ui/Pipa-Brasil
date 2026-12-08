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
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in 90:
		b.call("atualizar", cam, estado, 1.0 / 60.0)
		var p := b.call("ponto_mao", "d") as Vector3
		lo = lo.min(p)
		hi = hi.max(p)
	# D-205: puxando, a mão gira a carretilha (antes: braçada)
	print("      [carretilha com os braços] mão direita roda %.2f m" % (hi - lo).length())
	assert_true((hi - lo).length() > 0.08, "a mão roda com a carretilha")
	var dedos: Dictionary = b.get("_dedos_b")
	assert_true(dedos.has("r") and dedos.has("l"), "dedos das duas mãos")
	cam.free()


## Diagnóstico (D-116): o que fica visível no modelo de visão e onde.
func test_diagnostico_partes_visiveis() -> void:
	var m := _montar()
	var cam: Camera3D = m[0]
	var b: Node3D = m[1]
	var estado := {"modo": "voo", "arm": 0.0, "tensao": 4.0, "haul": 0.0}
	for i in 10:
		b.call("atualizar", cam, estado, 1.0 / 60.0)
	var corpo: Node3D = b.get("_corpo")
	var visiveis := 0
	for no in corpo.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var linhas := []
		for s in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(s)
			var ov := mi.get_surface_override_material(s)
			var esc := ov is StandardMaterial3D
			if not esc:
				visiveis += 1
			linhas.append("%s%s" % [orig.resource_name if orig != null else "?", " (escondida)" if esc else ""])
		print("      [diag] malha '%s' visível=%s pele=%s: %s" % [mi.name, mi.is_visible_in_tree(), mi.skin != null, ", ".join(linhas)])
	var eb: Skeleton3D = b.get("_eb")
	for k in ["ombro_r", "cot_r", "mao_r"]:
		var p: Vector3 = cam.to_local(eb.global_transform * (b.call("_glob", int((b.get("_ob") as Dictionary)[k])) as Transform3D).origin)
		print("      [diag] %s no olho: %s" % [k, p])
	print("      [diag] corpo em %s escala %s" % [corpo.position, eb.global_transform.basis.get_scale()])
	assert_true(visiveis > 0, "alguma parte do corpo fica visível")
	cam.free()


## D-209: o braço esquerdo (antebraço) não atravessa a carretilha.
func test_braco_nao_atravessa_a_carretilha() -> void:
	var m := _montar()
	var cam: Camera3D = m[0]
	var b: Node3D = m[1]
	var C3: GDScript = load("res://game/views/carretilha_3d.gd")
	var r_disco: float = C3.RAIO
	var meia: float = C3.LARGURA * 0.5
	var pior := INF
	for estado in [{"modo": "voo", "tensao": 4.0}, {"modo": "voo", "tensao": 5.0, "haul": 3.0}, {"modo": "voo", "tensao": 5.0, "haul": -3.0}]:
		for i in 45:
			b.call("atualizar", cam, estado, 1.0 / 60.0)
		var ct: Transform3D = b.call("carretilha_t")
		var inv := ct.affine_inverse()
		var cot := (b.get("_ob") as Dictionary)["cot_l"] as int
		var eb: Skeleton3D = b.get("_eb")
		var p_cot := b.to_local(eb.global_transform * (b.call("_glob", cot) as Transform3D).origin)
		var p_mao := _pulso(b, "l")
		for k in 11:
			var p := inv * p_cot.lerp(p_mao, k / 10.0)
			# folga: fora do disco (raio) ou fora da largura (eixo X local)
			var fora := maxf(Vector2(p.y, p.z).length() - r_disco, absf(p.x) - meia)
			pior = minf(pior, fora)
	print("      [carretilha] antebraço a %.3f m da carretilha (negativo = dentro)" % pior)
	assert_true(pior > 0.02, "o antebraço fica fora da carretilha (%.3f m)" % pior)
	cam.free()
