extends "res://tests/test_case.gd"
## D-150: embolo no ar (duas pipas voando, rabiola enroscada na outra, sem
## corte): segura uma na outra; puxando, as linhas esticadas se gastam e a
## mais fraca rompe primeiro; quem rompeu vira avoada presa na outra.

const DT := 1.0 / 120.0


func _dois() -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3(0.0, 0.0, 0.0), 30.0, 35.0, 0.0, true)
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3(0.0, 0.0, 10.0), 45.0, 25.0, 0.0, true)
	for i in roundi(6.0 / DT):
		w.step(DT)
	return w


func _embolar(w: SimWorld) -> Dictionary:
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	# a rabiola de A encosta na linha de B: o ponto mais perto das duas
	var ia := a.tail.size() - 1
	var melhor := INF
	var kb := 0
	var sb := 0.0
	for i in a.tail.size():
		for k in b.line.size() - 1:
			var pa := b.line.pos[k]
			var ab := b.line.pos[k + 1] - pa
			var t := clampf((a.tail.pos[i] - pa).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			var d := a.tail.pos[i].distance_to(pa + ab * t)
			if d < melhor:
				melhor = d
				ia = i
				kb = k
				sb = t
	print("      [embolo] encostaram a %.2f m" % melhor)
	var e := {"a": a, "chain": a.tail, "idx": ia, "b": b, "cchain": b.line,
		"m": b.line.material_coordinate(kb, sb), "t": 0.0}
	w.combat.embolos.append(e)
	return e


func test_embolo_segura_uma_pipa_na_outra() -> void:
	var w := _dois()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var e := _embolar(w)
	assert_true(w.combat.no_embolo(a) and w.combat.no_embolo(b))
	for i in roundi(3.0 / DT):
		w.step(DT)
	var loc: Vector2 = b.line.locate_material(float(e["m"]))
	var p := b.line.pos[int(loc.x)].lerp(b.line.pos[int(loc.x) + 1], loc.y)
	var d := a.tail.pos[int(e["idx"])].distance_to(p)
	print("      [embolo] ponta da rabiola a %.2f m do ponto na linha da outra" % d)
	assert_true(d < 0.6, "a rabiola fica enroscada na linha da outra")
	assert_true(w.is_finite_state(), "física estável")


func test_puxando_a_linha_mais_fraca_rompe_e_vira_aparo() -> void:
	var w := _dois()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	a.line.strength = 0.6
	b.line.strength = 1.6
	_embolar(w)
	var rompeu := false
	for i in roundi(10.0 / DT):
		a.tension = 30.0
		b.tension = 30.0
		w.combat.avancar_embolos(DT)
		w.combat.check_breaks(w.flyers, w.loose_chains)
		if a.cut or b.cut:
			rompeu = true
			break
	assert_true(rompeu, "puxando, uma das duas rompe")
	assert_true(a.cut and not b.cut, "a linha mais fraca rompe primeiro")
	w.combat.avancar_embolos(DT)
	assert_false(w.combat.no_embolo(b), "o embolo acabou")
	assert_true(a.caught_by == b, "quem rompeu fica presa (aparada) na outra")
	for i in roundi(2.0 / DT):
		w.step(DT)
	assert_true(w.is_finite_state())


func test_sem_puxar_ninguem_rompe_e_o_vento_desenrola() -> void:
	var w := _dois()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	_embolar(w)
	for i in roundi((KiteCombatSystem.EMBOLO_SOLTA + 1.0) / DT):
		a.tension = 2.0
		b.tension = 2.0
		w.combat.avancar_embolos(DT)
	assert_false(a.cut or b.cut, "sem puxar, ninguém rompe")
	assert_false(w.combat.no_embolo(a), "desenrolou sozinho com o tempo")
