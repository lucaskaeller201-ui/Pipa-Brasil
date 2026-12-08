extends "res://tests/test_case.gd"
## D-197: puxando rápido e forte (recolhendo a 12–18 m/s com puxões) contra a
## linha de um bot, as linhas não podem se atravessar. Contador independente
## do solver: o par de pedaços troca de lado num passo e, no instante da
## troca, os pedaços se encontram de verdade (no meio deles).


func _orient(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	return ((q1 - p1).cross(q2 - p2)).dot(p2 - p1)


func _conta(A0: PackedVector3Array, A1: PackedVector3Array, B0: PackedVector3Array, B1: PackedVector3Array) -> int:
	var n := 0
	for i in A1.size() - 1:
		for j in B1.size() - 1:
			var o0 := _orient(A0[i], A0[i + 1], B0[j], B0[j + 1])
			var o1 := _orient(A1[i], A1[i + 1], B1[j], B1[j + 1])
			if o0 * o1 >= 0.0:
				continue
			var tau := o0 / (o0 - o1)
			var a0 := A0[i].lerp(A1[i], tau)
			var a1 := A0[i + 1].lerp(A1[i + 1], tau)
			var b0 := B0[j].lerp(B1[j], tau)
			var b1 := B0[j + 1].lerp(B1[j + 1], tau)
			var st := LineContact.closest_params(a0, a1, b0, b1)
			if st.x <= 0.0 or st.x >= 1.0 or st.y <= 0.0 or st.y >= 1.0:
				continue
			if (a0.lerp(a1, st.x) - b0.lerp(b1, st.y)).length() < 0.05:
				n += 1
	return n


func _rodar(semente: int, haul: float) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var w := SimWorld.new()
	w.wind = WindField.new(5.0, 0.15, semente)
	w.substeps = 3
	w.leve = true
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0 + rng.randf_range(-1, 1), -65.0, true, 3.0)
	b.extra_sweeps = 1
	var trav := 0
	var t := 0.0
	var prox := 0.3
	var base0 := a.pilot.base
	while t < 10.0 and not a.cut and not b.cut:
		a.input.haul_speed = haul if a.line_length() > 10.0 else -5.0
		a.pilot.base = base0 + Vector3(sin(t * 3.0) * 2.0, 0.0, 0.0)
		if t >= prox:
			prox += rng.randf_range(0.25, 0.5)
			a.pilot.trigger(Pilot.Impulse.PUXAO if rng.randf() < 0.6 else Pilot.Impulse.ARRANCAO, w.time)
		var A0 := a.line.pos.duplicate()
		var B0 := b.line.pos.duplicate()
		w.step(1.0 / 60.0)
		t += 1.0 / 60.0
		if A0.size() == a.line.pos.size() and B0.size() == b.line.pos.size():
			trav += _conta(A0, a.line.pos, B0, b.line.pos)
	return trav


func test_puxada_rapida_e_forte_nao_atravessa() -> void:
	# antes da D-197: 1 travessia em quase toda rodada (10 em 10 rodadas)
	var tot := 0
	for s in 5:
		tot += _rodar(s, 12.0) + _rodar(s, 18.0)
	print("      [puxada forte D-197] travessias em 10 rodadas: %d" % tot)
	assert_true(tot <= 1, "nenhuma travessia (%d em 10 rodadas; D-197: 3, D-217: 0)" % tot)
