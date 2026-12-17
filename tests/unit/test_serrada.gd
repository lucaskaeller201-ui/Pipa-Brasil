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


## D-281 (Manda Busca): arrebenta a linha que leva o atrito sempre no mesmo
## ponto. A linha de A parada no cruzamento (0,2 m/s renovada) e a de B
## correndo por ele (4 m/s): a de A gasta muito mais. (Antes, D-162, era a
## "serrada" medida pelo ponto correndo para a mão; a linha renovada é a
## mesma ideia, medida nas duas linhas.)
func test_linha_no_mesmo_ponto_gasta() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(1.5, 0.0, 0.0), 30.0, 44.0, 0.0, true, 3.0)
	for k in 120:
		w.step(1.0 / 60.0)
	var e := {"a": a, "b": b, "ma": a.line.rest_total() * 0.5, "mb": b.line.rest_total() * 0.5}
	w.combat.engagements.append(e)
	w.step(1.0 / 60.0)
	e["ren_a"] = 0.2
	e["ren_b"] = 4.0
	e["wa"] = 0.0
	e["wb"] = 0.0
	# D-174: o laço só gasta com as linhas encostadas (não puxa uma para a
	# outra): encosta a linha de B na de A no ponto do laço, apertando
	var ia := int(a.line.locate_material(float(e["ma"])).x)
	var ib := int(b.line.locate_material(float(e["mb"])).x)
	var st := LineContact.closest_params(a.line.pos[ia], a.line.pos[ia + 1], b.line.pos[ib], b.line.pos[ib + 1])
	var delta := a.line.pos[ia].lerp(a.line.pos[ia + 1], st.x) - b.line.pos[ib].lerp(b.line.pos[ib + 1], st.y)
	for k in b.line.size():
		b.line.pos[k] += delta
	e["f"] = 5.0
	e["idade"] = KiteCombatSystem.RELO_AQUECE   # D-192: relô já "esquentado"
	w.combat._solve_engagements(1.0 / 60.0, 1.0)
	print("      [D-281 mesmo ponto] desgaste na linha de A %.4f · na de B %.4f" % [e["wa"], e["wb"]])
	assert_true(float(e["wa"]) > 5.0 * float(e["wb"]), "a linha de A (o toque parado nela) gasta bem mais")
	assert_true(float(e["wa"]) > 0.0, "o relô gasta")


## D-174: o laço não é um ímã. Se as linhas se afastam (uma pipa sobe), o
## contato se desfaz: nada puxa uma linha de volta para a outra, e depois
## de LACO_ESQUECE separadas o laço é esquecido.
func test_laco_nao_gruda_as_linhas() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(1.5, 0.0, 0.0), 30.0, 44.0, 0.0, true, 3.0)
	for k in 60:
		w.step(1.0 / 60.0)
	var e := {"a": a, "b": b, "ma": a.line.rest_total() * 0.5, "mb": b.line.rest_total() * 0.5}
	w.combat.engagements.append(e)
	var ia := int(a.line.locate_material(float(e["ma"])).x)
	var ib := int(b.line.locate_material(float(e["mb"])).x)
	var st := LineContact.closest_params(a.line.pos[ia], a.line.pos[ia + 1], b.line.pos[ib], b.line.pos[ib + 1])
	# a linha de B bem acima e ao lado da de A no ponto do laço (a pipa de B subiu)
	var delta := a.line.pos[ia].lerp(a.line.pos[ia + 1], st.x) - b.line.pos[ib].lerp(b.line.pos[ib + 1], st.y) + Vector3(2.0, 3.0, 2.0)
	for k in b.line.size():
		b.line.pos[k] += delta
	var antes := b.line.pos[ib]
	for k in roundi((KiteCombatSystem.LACO_ESQUECE + 0.2) * 60.0):
		w.combat._solve_engagements(1.0 / 60.0, 1.0)
	print("      [laço] a linha de B se moveu %.3f m; laço ainda existe: %s" % [b.line.pos[ib].distance_to(antes), w.combat.engagements.has(e)])
	assert_true(b.line.pos[ib].distance_to(antes) < 1e-6, "nada puxa a linha de volta (sem ímã)")
	assert_false(w.combat.engagements.has(e), "separadas, o laço é esquecido")
