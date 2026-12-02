extends "res://tests/test_case.gd"
## D-167: aparando a avoada pela linha dela (longe da pipa) e puxando, a
## linha da avoada corre pela sua até a pipa encostar: a avoada vem junto,
## em vez de ficar lá atrás e "pular" para a mão na hora da aparada.

const DT := 1.0 / 120.0


func _aparo_longe() -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3(0.0, 0.0, 0.0), 30.0, 35.0, 0.0, true)
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3(0.0, 0.0, 10.0), 45.0, 25.0, 0.0, true)
	for i in roundi(6.0 / DT):
		w.step(DT)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	a.cut_line(2)
	var av: ParticleChain = a.trailing_line
	# preso a uns 3 pontos da ponta cortada (longe da pipa)
	var idx := 3
	var ponto := av.pos[idx]
	var seg := 0
	var sm := 0.0
	var melhor := INF
	for i in b.line.size() - 1:
		var pa := b.line.pos[i]
		var ab := b.line.pos[i + 1] - pa
		var t := clampf((ponto - pa).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var dd := ponto.distance_squared_to(pa + ab * t)
		if dd < melhor:
			melhor = dd
			seg = i
			sm = t
	w.combat.links.append({"avoada": a, "chain": av, "idx": idx, "catcher": b, "cchain": b.line,
		"m": b.line.material_coordinate(seg, sm), "captured": false, "forca": 2.0})
	a.caught_by = b
	return w


func test_avoada_acompanha_a_puxada() -> void:
	var w := _aparo_longe()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var longe := a.kite.position.distance_to(b.hand_position)
	var t := 0.0
	while not a.captured and t < 30.0 and a.caught_by == b:
		b.input.haul_speed = 3.0
		w.step(DT)
		t += DT
	var d := a.kite.position.distance_to(b.hand_position)
	print("      [aparo] pipa a %.1f m da mão no começo; aparada em %.1f s com a pipa a %.1f m da mão" % [longe, t, d])
	assert_true(a.captured, "puxando, a avoada chega na mão")
	assert_true(d < 6.0, "a pipa aparada chega junto, não fica lá atrás")
	assert_true(w.is_finite_state(), "física estável")
