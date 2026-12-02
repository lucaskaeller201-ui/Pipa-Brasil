extends "res://tests/test_case.gd"
## D-162: serrada. O ponto de encontro correndo pela linha do rival, na
## direção da mão dele, serra a linha dele. Correndo igual pelas duas linhas
## (paralelas) ninguém serra. Só geometria do contato: não é quem aperta mais.


func _cadeia(mao: Vector3, pipa: Vector3) -> ParticleChain:
	# índice 0 é a mão
	return ParticleChain.new(ParticleChain.Kind.LINE, mao, pipa, 10, 0.01, 0.0, 0.001, 1.0)


func _medir(a: ParticleChain, b: ParticleChain, de: Vector3, ate: Vector3) -> Dictionary:
	var c := KiteCombatSystem.new()
	var e := {}
	var n := 30
	for k in n + 1:
		var cp := de.lerp(ate, float(k) / n)
		c._medir_serrada(e, a, 5, b, 5, cp, 1.0 / 60.0)
	return e


func test_ponto_correndo_para_a_mao_do_rival_serra_ele() -> void:
	# A deitada no eixo x (mão em x = −10), B no eixo z (mão em z = −10): cruzam na origem
	var a := _cadeia(Vector3(-10, 0, 0), Vector3(10, 0, 0))
	var b := _cadeia(Vector3(0, 0, -10), Vector3(0, 0, 10))
	# o cruzamento escorrega pela linha de B, para a mão de B (2 m/s)
	var e := _medir(a, b, Vector3(0, 0, 0.5), Vector3(0, 0, 0.5 - 1.0))
	print("      [serrada] A serrando B: %.2f m/s · B serrando A: %.2f m/s" % [e["serra_a"], e["serra_b"]])
	assert_true(float(e["serra_a"]) > 1.0, "A serra B")
	assert_true(float(e["serra_b"]) < 0.05, "B não serra A")
	# indo para a pipa de B (longe da mão) não é serrada
	var e2 := _medir(a, b, Vector3(0, 0, -0.5), Vector3(0, 0, 0.5))
	assert_true(float(e2["serra_a"]) < 0.05 and float(e2["serra_b"]) < 0.05, "para a pipa não serra")


func test_linhas_paralelas_ninguem_serra() -> void:
	var a := _cadeia(Vector3(-10, 0, 0), Vector3(10, 0, 0))
	var b := _cadeia(Vector3(-10, 0.01, 0), Vector3(10, 0.01, 0))
	var e := _medir(a, b, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0))
	assert_true(float(e["serra_a"]) < 0.05 and float(e["serra_b"]) < 0.05, "paralelas: correm juntas, ninguém serra")


## Com as linhas correndo igual, quem serra gasta a linha do outro bem mais
## rápido: para segurar, o outro tem que correr muito mais linha.
func test_serrada_vence_quem_so_corre_um_pouco_mais() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(1.5, 0.0, 0.0), 30.0, 44.0, 0.0, true, 3.0)
	for k in 120:
		w.step(1.0 / 60.0)
	var e := {"a": a, "b": b, "ma": a.line.rest_total() * 0.5, "mb": b.line.rest_total() * 0.5}
	w.combat.engagements.append(e)
	w.step(1.0 / 60.0)
	# B corre linha um pouco mais (1,5×), A está serrando a 2 m/s
	a.line_rate = 1.0
	b.line_rate = 1.5
	e["serra_a"] = 2.0
	e["wa"] = 0.0
	e["wb"] = 0.0
	w.combat._solve_engagements(1.0 / 60.0, 1.0)
	print("      [serrada] desgaste na linha de A %.4f · na de B %.4f" % [e["wa"], e["wb"]])
	assert_true(float(e["wb"]) > 2.0 * float(e["wa"]), "a linha de B gasta bem mais (serrada)")
