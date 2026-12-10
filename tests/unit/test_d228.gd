extends "res://tests/test_case.gd"
## D-228: bambu guardado sozinho depois de pegar, rabiola à vista ao enrolar,
## sons (folhas, vento, motor de estacionado fora; catraca mais alta).

const DT := 1.0 / 60.0


func _cena() -> Node:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	return raiz


func test_bambu_some_sozinho_depois_de_pegar_mesmo_sem_poder_andar() -> void:
	var raiz := _cena()
	raiz.call("_jogar")
	var modo = raiz.get("modo")
	for i in 300:
		modo.update(DT)
	# como depois de pegar: descendo, e a pipa já no alto (não pode andar)
	raiz.set("_com_bambu", false)
	raiz.set("_bambu_desce", raiz.get("BAMBU_GUARDA"))
	for i in 60:
		raiz.call("_atualizar_bambu", DT)
	assert_true(float(raiz.get("_bambu_desce")) <= 0.0, "o tempo de descer corre sem depender de andar")
	var b: Node3D = raiz.get("_bambu")
	assert_true(b == null or not b.visible, "o bambu foi guardado")
	raiz.free()


func test_balanco_do_passo_move_vara_e_maos_juntas() -> void:
	var raiz := _cena()
	raiz.call("_jogar")
	var modo = raiz.get("modo")
	for i in 300:
		modo.update(DT)
	raiz.set("_com_bambu", true)
	var andador = raiz.get("_andador")
	if andador == null:
		raiz.free()
		return
	andador.vel = Vector3(4.0, 0.0, 0.0)
	var max_b := 0.0
	for i in 40:
		raiz.call("_atualizar_bambu", DT)
		max_b = maxf(max_b, (raiz.get("_bambu_balanco") as Vector3).length())
	assert_true(max_b > 0.01, "andando, a vara balança (%.3f m)" % max_b)
	andador.vel = Vector3.ZERO
	raiz.free()


func test_rabiola_amontoada_fica_no_chao_da_laje() -> void:
	var raiz := _cena()
	raiz.call("_jogar")
	var modo = raiz.get("modo")
	for i in 120:
		modo.update(DT)
	var base: Vector3 = modo.players[0]["base"]
	var v := Node3D.new()
	raiz.add_child(v)
	v.global_position = base + Vector3(0.0, 1.2, -0.4)
	var n := 30
	var p := PackedVector3Array()
	for i in n:
		p.append(base + Vector3(8.0, -5.0 - i, 0.0))   # pendurada fora da laje
	var rab := {"p": p, "q": p.duplicate(), "seg": 0.5, "enrola": 0.0}
	raiz.call("_rabiola_amontoar", rab, v, KiteDefinition.pipa_rio())
	for i in 60:
		raiz.call("_rabiola_passo", rab, raiz.call("_rabiola_ancora", v, KiteDefinition.pipa_rio()), 1.0 / 30.0)
	var pts: PackedVector3Array = rab["p"]
	for q in pts:
		assert_true(q.y > base.y - 0.05, "a rabiola fica em cima da laje (%.2f)" % (q.y - base.y))
		assert_true(Vector2(q.x - base.x, q.z - base.z).length() < 3.0, "perto do pipeiro")
	raiz.free()


func test_sons_de_fundo_sairam() -> void:
	var src := (load("res://game/match/livre.gd") as GDScript).source_code
	assert_true(src.contains('"folhas", "folhas_loop", 0.0'), "folhas desligadas")
	assert_true(src.contains('"vento", "vento_loop", 0.0'), "vento de fundo desligado")
	assert_true(src.contains("estacionado"), "estacionado sem motor")
