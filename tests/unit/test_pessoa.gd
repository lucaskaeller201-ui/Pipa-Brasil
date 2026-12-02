extends "res://tests/test_case.gd"
## D-099: personagens Rocketbox. Cada um carrega com esqueleto, tem altura de
## gente e a mão da linha chega até a mão da física (IK), em qualquer lado.

const Pessoa := preload("res://game/world/pessoa.gd")


func _pessoa(i: int) -> Node3D:
	var p: Node3D = Pessoa.new()
	tree.root.add_child(p)
	p.call("construir_pessoa", i, true, Color.RED)
	return p


func _mao_d(p: Node3D) -> Vector3:
	var esq: Skeleton3D = p.get("_esq")
	var b: int = (p.get("_ossos") as Dictionary)["mao_d"]
	return esq.global_transform * (p.call("_global", b) as Transform3D).origin


func test_modelos_estao_no_jogo() -> void:
	assert_true(Pessoa.disponivel(), "assets/personagens com os GLB")


func test_cada_personagem_carrega_com_os_ossos_do_braco() -> void:
	for i in Pessoa.MODELOS.size():
		var p := _pessoa(i)
		assert_not_null(p.get("_esq"), "esqueleto %d" % i)
		for k in ["ombro_d", "cot_d", "mao_d", "ombro_e", "cot_e", "mao_e", "cabeca"]:
			assert_true(int((p.get("_ossos") as Dictionary)[k]) >= 0, "osso %s no %d" % [k, i])
		var cab: int = (p.get("_ossos") as Dictionary)["cabeca"]
		var esq: Skeleton3D = p.get("_esq")
		var altura := (esq.global_transform * (p.call("_global", cab) as Transform3D).origin).y
		assert_true(altura > 1.4 and altura < 1.85, "cabeça a %.2f m no %d" % [altura, i])
		p.free()


func test_mao_da_linha_alcanca_a_mao_da_fisica() -> void:
	var p := _pessoa(0)
	var alvos := [Vector3(0.35, 1.35, -0.4), Vector3(0.1, 1.6, -0.45), Vector3(0.45, 1.1, -0.2), Vector3(-0.1, 1.4, -0.5)]
	for alvo in alvos:
		var pipa := (alvo as Vector3) + Vector3(0.0, 15.0, -30.0)
		for k in 10:
			p.call("atualizar", alvo, pipa, 0.0, 1.0 / 60.0)
		var erro := _mao_d(p).distance_to(alvo)
		assert_true(erro < 0.06, "mão a %.3f m do alvo %s" % [erro, alvo])
	p.free()


func test_puxando_a_outra_mao_vai_e_volta() -> void:
	var p := _pessoa(1)
	var esq: Skeleton3D = p.get("_esq")
	var b: int = (p.get("_ossos") as Dictionary)["mao_e"]
	var lo := INF
	var hi := -INF
	for k in 120:
		p.call("atualizar", Vector3(0.35, 1.35, -0.4), Vector3(0.0, 15.0, -30.0), 1.0, 1.0 / 60.0)
		var z := (esq.global_transform * (p.call("_global", b) as Transform3D).origin).z
		lo = minf(lo, z)
		hi = maxf(hi, z)
	assert_true(hi - lo > 0.08, "abraço com %.2f m de vaivém" % (hi - lo))
	p.free()


## D-112: mãos fechadas (dedos achados nos dois lados) e boné medido na
## cabeça (só aparece quando pedido).
func test_dedos_fecham_e_bone_aparece_quando_pedido() -> void:
	var p := _pessoa(0)
	var dedos: Dictionary = p.get("_dedos")
	assert_true(dedos.has("r") and dedos.has("l"), "dedos das duas mãos")
	var bones := p.find_children("bone_cap*", "MeshInstance3D", true, false)
	assert_false(bones.is_empty(), "o boné medido veio no personagem")
	for b in bones:
		assert_true((b as MeshInstance3D).visible, "pedido: aparece")
	p.free()
	var q: Node3D = Pessoa.new()
	tree.root.add_child(q)
	q.call("construir_pessoa", 0, false, Color.RED)
	for b in q.find_children("bone_cap*", "MeshInstance3D", true, false):
		assert_false((b as MeshInstance3D).visible, "sem boné: escondido")
	q.free()


## D-154: parado segurando a linha o boneco fica parado. Antes o tronco
## debruçava e voltava a cada quadro (liga-desliga) quando a mão ficava perto
## do limite do braço, e o braço seguia a mão da física aos trancos (ela anda
## aos passos da física): o boneco "tremia".
func test_parado_nao_treme() -> void:
	var p := _pessoa(0)
	var dt := 1.0 / 30.0
	for alvo: Vector3 in [Vector3(0.3, 1.3, -0.62), Vector3(0.25, 1.4, -0.75), Vector3(0.2, 1.3, -0.4)]:
		var mao := p.global_transform * alvo
		var pipa := p.global_position + Vector3(0.0, 20.0, -30.0)
		var trocas := 0
		var maior := 0.0
		var ant := 0.0
		var d_ant := 0.0
		for k in 150:
			# a mão da física em degraus (1 ou 2 passos de física por quadro)
			var m := mao + Vector3(0.0, 0.0, 0.004 * float(k % 2))
			p.call("atualizar", m, pipa, 0.0, dt)
			var inc: float = p.get("_inclinar")
			if k > 60:
				var d := inc - ant
				maior = maxf(maior, absf(d))
				if absf(d) > 1e-4 and absf(d_ant) > 1e-4 and signf(d) != signf(d_ant):
					trocas += 1
				d_ant = d
			ant = inc
		print("      [parado] alvo %s: tronco %.2f rad, maior mudança %.4f/quadro, %d idas e voltas" % [alvo, ant, maior, trocas])
		assert_true(trocas <= 2, "o tronco não vai e volta")
		assert_true(maior < 0.01, "e não dá trancos")
	p.free()


## D-164: em primeira pessoa, com as mãos da tela aparecendo, as mãos do corpo
## somem (sentado apareciam três mãos); e voltam quando as da tela somem.
func test_esconder_bracos_em_primeira_pessoa() -> void:
	var p := _pessoa(0)
	var esq: Skeleton3D = p.get("_esq")
	var ossos: Dictionary = p.get("_ossos")
	var cot := int(ossos["cot_d"])
	var mao := int(ossos["mao_d"])
	var antes := esq.get_bone_global_pose(mao).origin.distance_to(esq.get_bone_global_pose(cot).origin)
	p.call("esconder_bracos", true)
	var escondido := esq.get_bone_global_pose(mao).origin.distance_to(esq.get_bone_global_pose(cot).origin)
	assert_true(escondido < antes * 0.05, "o antebraço some (%.3f → %.3f m)" % [antes, escondido])
	p.call("esconder_bracos", false)
	var volta := esq.get_bone_global_pose(mao).origin.distance_to(esq.get_bone_global_pose(cot).origin)
	assert_true(absf(volta - antes) < 0.01, "e volta")
