extends "res://tests/test_case.gd"
## D-089: mãos em primeira pessoa. Os modelos e as poses carregam, e cada
## comando tem um movimento próprio (puxando ≠ mandando ≠ desbicando), que
## vem do estado da física.

const MaosView := preload("res://game/views/maos_view.gd")


func _montar() -> Array:
	var cam := Camera3D.new()
	tree.root.add_child(cam)
	var maos: Node3D = MaosView.new()
	cam.add_child(maos)
	maos.call("preparar", 0.45)
	return [cam, maos]


func _rodar(cam: Camera3D, maos: Node3D, estado: Dictionary, s: float) -> Array:
	var traj: Array = []
	for i in roundi(s * 60.0):
		maos.call("atualizar", cam, estado, 1.0 / 60.0)
		traj.append(maos.call("ponto_mao", "d"))
	return traj


func _alcance(traj: Array) -> float:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p in traj:
		lo = lo.min(p)
		hi = hi.max(p)
	return (hi - lo).length()


func test_maos_carregam_com_esqueleto_e_poses() -> void:
	var r := _montar()
	var maos: Node3D = r[1]
	assert_true(bool(maos.get("pronto")))
	var dados: Dictionary = maos.get("_mao")
	for lado in ["d", "e"]:
		var m: Dictionary = dados[lado]
		assert_not_null(m["esqueleto"], "mão %s com esqueleto" % lado)
		var poses: Dictionary = m["poses"]
		for p in ["default_pose", "pinch_tight", "pinch_large", "grip", "hold"]:
			assert_true((poses[p] as Dictionary).size() >= 10, "pose %s da mão %s com os ossos dos dedos" % [p, lado])
	(r[0] as Node).queue_free()


func test_cada_comando_tem_movimento_proprio() -> void:
	var r := _montar()
	var cam: Camera3D = r[0]
	var maos: Node3D = r[1]
	var parado := _rodar(cam, maos, {"modo": "voo", "tensao": 5.0}, 2.0)
	var puxando := _rodar(cam, maos, {"modo": "voo", "tensao": 5.0, "haul": 3.0}, 2.0)
	var mandando := _rodar(cam, maos, {"modo": "voo", "tensao": 5.0, "haul": -3.0}, 2.0)
	var p_parado: Vector3 = parado[parado.size() - 1]
	var p_mandando: Vector3 = mandando[mandando.size() - 1]
	# desbico: estalo curto
	var desb: Array = []
	for i in 15:
		maos.call("atualizar", cam, {"modo": "voo", "tensao": 5.0, "desbico": i / 60.0, "lado": 1.0}, 1.0 / 60.0)
		desb.append(maos.call("ponto_mao", "d"))
	print("      [mãos] alcance da mão da linha: parado %.3f m · puxando %.3f m · mandando %.3f m · desbico %.3f m" % [
		_alcance(parado.slice(60)), _alcance(puxando.slice(30)), _alcance(mandando.slice(60)), _alcance(desb)])
	assert_true(_alcance(parado.slice(60)) < 0.02, "parada, a mão quase não mexe")
	assert_true(_alcance(puxando.slice(30)) > 0.08, "puxando, a braçada leva a mão para trás e para a frente")
	assert_true(p_mandando.z < p_parado.z - 0.02, "mandando, a mão vai para a frente (deixa a linha correr)")
	assert_true(_alcance(desb) > 0.02, "o desbico mexe a mão de uma vez")
	# D-205: puxando, a mão direita põe o dedo num furo da carretilha (na mão
	# esquerda) e gira rápido; a linha sai do carretel (antes: braçada, D-092)
	var g0: float = maos.get("giro_carretilha")
	for i in 60:
		maos.call("atualizar", cam, {"modo": "voo", "tensao": 5.0, "haul": 3.0}, 1.0 / 60.0)
	# D-206: enrolando, gira para a frente (horário olhando a lateral: negativo)
	var voltas := (g0 - float(maos.get("giro_carretilha"))) / TAU
	print("      [mãos] carretilha: %.1f voltas em 1 s puxando" % voltas)
	assert_true(bool(maos.get("segura_carretilha")), "a esquerda segura a carretilha no voo")
	assert_true(voltas >= 1.5, "puxando, a carretilha gira rápido")
	var furo: Vector3 = maos.call("_furo_pos", int(maos.get("_furo")))
	assert_true((maos.call("ponto_mao", "d") as Vector3).distance_to(furo) < 0.06, "o dedo vai no furo da carretilha")
	assert_true((maos.call("ponto_saida") as Vector3).distance_to(maos.call("ponto_carretel")) < 0.001, "girando, a linha sai do carretel")
	# soltando linha gira para o outro lado (anti-horário)
	var g1: float = maos.get("giro_carretilha")
	for i in 30:
		maos.call("atualizar", cam, {"modo": "voo", "tensao": 5.0, "haul": -3.0}, 1.0 / 60.0)
	assert_true(float(maos.get("giro_carretilha")) > g1, "mandando linha, a carretilha gira para trás")
	# D-206: desbicando, só a direita mexe (a esquerda segura a carretilha)
	for i in 30:
		maos.call("atualizar", cam, {"modo": "voo", "tensao": 5.0}, 1.0 / 60.0)
	var e0: Vector3 = ((maos.get("_mao") as Dictionary)["e"]["raiz"] as Node3D).position
	var mexeu := 0.0
	for i in 15:
		maos.call("atualizar", cam, {"modo": "voo", "tensao": 5.0, "desbico": i / 60.0, "lado": 1.0}, 1.0 / 60.0)
		mexeu = maxf(mexeu, (((maos.get("_mao") as Dictionary)["e"]["raiz"] as Node3D).position).distance_to(e0))
	assert_true(mexeu < 0.005, "desbicando, a mão da carretilha fica parada (%.3f m)" % mexeu)
	# a mão da frente acompanha o braço da física (Pilot.arm_offset)
	var recuada := _rodar(cam, maos, {"modo": "voo", "arm": -0.4}, 1.0)
	var avancada := _rodar(cam, maos, {"modo": "voo", "arm": 0.4}, 1.0)
	assert_true((avancada[avancada.size() - 1] as Vector3).z < (recuada[recuada.size() - 1] as Vector3).z - 0.1, "a mão segue o braço do pipeiro da física")
	cam.queue_free()


## D-213: a catraca da carretilha só toca enrolando (no jogo, pelo giro).
func test_catraca_so_enrolando() -> void:
	var s: Node = load("res://game/audio/sons.gd").new()
	Engine.get_main_loop().root.add_child(s)
	assert_not_null(s.call("som", "catraca_loop"), "o som da catraca existe")
	assert_true((s.call("som", "catraca_loop") as AudioStreamOggVorbis).loop, "em laço")
	s.free()
