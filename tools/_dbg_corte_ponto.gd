extends SceneTree
const DT := 1.0 / 60.0
func duelo(giro: float, va: float, vb: float, sub: int, leve: bool) -> String:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	w.substeps = sub
	w.leve = leve
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 60.0, 50.0, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(24.0, 0.0, -19.0), 70.0, 56.0, -65.0, true, 3.0)
	a.extra_sweeps = 4
	b.extra_sweeps = 4
	var t := 0.0
	var t0 := -1.0
	var cp := Vector3.INF
	while not a.cut and not b.cut and t < 10.0:
		if t0 < 0.0:
			for e in w.combat.engagements:
				t0 = t
				var eixo := (a.kite.position - a.hand_position).normalized()
				a.kite.rotation = Quaternion(eixo, deg_to_rad(giro)) * a.kite.rotation
		a.input.haul_speed = va if t0 >= 0.0 else 0.0
		b.input.haul_speed = vb if t0 >= 0.0 else 0.0
		if not w.combat.contact_points.is_empty():
			cp = w.combat.contact_points[0]
		w.step(DT)
		t += DT
		for ev in w.combat.take_events():
			if String(ev["type"]) == "ruptura":
				var p: Vector3 = ev["position"]
				return "giro %4.0f corte em %.2f s  dist corte↔cruzamento %.2f m  canal %s" % [giro, t - t0, p.distance_to(cp) if cp.is_finite() else -1.0, "laço" if ev.has("relo_t") else "contato"]
	return "giro %4.0f sem corte" % giro

func _init() -> void:
	for giro in [0.0, 60.0, -60.0, 120.0]:
		print(duelo(giro, 8.0, 0.0, 3, true))
	quit()
