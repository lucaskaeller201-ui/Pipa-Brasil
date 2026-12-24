extends "res://tests/test_case.gd"
## D-324: a rabiola desenhada na animação de guardar não fica esticada (a
## aparada chegava na mão com a rabiola de 40 m desenhada com 64 m, uma linha
## subindo até onde a pipa foi aparada).


func test_rabiola_desenhada_nao_estica() -> void:
	var Bairro := load("res://game/world/bairro.gd")
	var solidos_antes = Bairro.solidos
	Bairro.solidos = null   # outros testes deixam o mapa montado (o chão empurra os pontos)
	var livre: Node = (load("res://game/match/livre.gd") as GDScript).new()
	var n := 41
	var p := PackedVector3Array()
	for i in n:
		p.append(Vector3(0.0, 1.0 + 1.6 * i, -0.5 * i))   # esticada: ~1,7 m por pedaço
	var rab := {"p": p, "q": p.duplicate(), "seg": 1.0, "enrola": 0.0}
	livre.call("_rabiola_passo", rab, Vector3(0.0, 1.0, 0.0), 1.0 / 30.0)
	var pts: PackedVector3Array = rab["p"]
	var total := 0.0
	var maior := 0.0
	for i in range(1, n):
		var l := pts[i].distance_to(pts[i - 1])
		total += l
		maior = maxf(maior, l)
	print("      [rabiola] depois de 1 quadro: %.1f m (40 m de verdade), maior pedaço %.2f m" % [total, maior])
	assert_true(maior <= 1.03, "nenhum pedaço maior que o de verdade")
	assert_true(total <= 41.0, "a rabiola desenhada tem o tamanho dela")
	livre.free()
	Bairro.solidos = solidos_antes


func test_relo_sem_erro_de_idade() -> void:
	var src := (load("res://sim/combat/combat_system.gd") as GDScript).source_code
	assert_false(src.contains('float(e["idade"])'), "o laço novo sem idade não para o relô")
