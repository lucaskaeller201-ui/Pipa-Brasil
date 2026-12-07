extends "res://tests/test_case.gd"
## D-188: pegou a avoada pela linha e deu o nó: a linha e a rabiola sumiam
## (a vista da pipa ficava presa na fila de guardar). E o chão do Campo sem
## superfícies "brigando" no mesmo plano.

const DT := 1.0 / 120.0


func test_avoada_que_vira_sua_sai_da_fila_de_guardar() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 240:
		modo.update(DT)
	var av := modo.you()
	av.cut_line(0)
	av.tag = -1
	modo.players[0]["flyer"] = null
	modo.you_on_hand = true
	modo.guardar.append([av, false, false])   # estava para ser guardada
	var tl := av.trailing_line
	var mao := tl.pos[0].lerp(av.pilot.hand_position, 0.3)
	assert_eq(modo.xepar(mao), "segurou")
	for g in modo.guardar:
		assert_true(g[0] != av, "agora é a sua: não vai mais ser guardada")
	assert_false(av.captured)


func test_sua_pipa_no_alto_nunca_fica_presa_na_animacao() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	modo.launch_you(0, 2)
	for k in 3:
		raiz.call("_atualizar_vistas")
	var eu := modo.you()
	assert_true((raiz.get("_vistas") as Dictionary).has(eu), "a sua pipa tem vista")
	raiz.call("_tomar", eu, false, false)   # foi parar na fila de guardar
	assert_true((raiz.get("_tomadas") as Dictionary).has(eu))
	raiz.call("_atualizar_vistas")
	assert_false((raiz.get("_tomadas") as Dictionary).has(eu), "a vista volta para a física (linha e rabiola aparecem)")
	assert_true((raiz.get("_guardar_fila") as Array).is_empty(), "e sai da fila")
	raiz.queue_free()


func test_chao_do_campo_sem_planos_coincidentes() -> void:
	var B: GDScript = load("res://game/world/bairro.gd")
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	B.call("_campo_de_futebol", raiz)
	var campo: Node3D = raiz.get_node("Campo")
	var tops := []
	for m in campo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		if not (mi.mesh is BoxMesh):
			continue
		var bx: BoxMesh = mi.mesh
		if bx.size.y > 0.2:
			continue   # só os pisos (terra, grama, linhas)
		var topo := mi.global_position.y + bx.size.y * 0.5
		tops.append(topo)
		assert_true(absf(topo) > 0.02, "nenhum piso com o topo no plano do chão do bairro (%.3f)" % topo)
	assert_true(tops.size() > 10, "achou os pisos do campo")
	raiz.queue_free()
