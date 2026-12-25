extends SceneTree
const DT := 1.0 / 120.0

func duelo(bx: float, bz: float, baz: float, ael: float, va: float, vb: float, fi := 0.0) -> String:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, ael, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(bx, 0.0, bz), 35.0, 56.0, baz, true, 3.0)
	var t := 0.0
	var t0 := -1.0
	var ult := {}
	var mb0 := 0.0
	var ma0 := 0.0
	var ang := 0.0
	while not a.cut and not b.cut and t < 8.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
				ult = e
		if lac and t0 < 0.0:
			t0 = t
			mb0 = float(ult["mb"])
			ma0 = float(ult["ma"])
			var ia := int(ult.get("ia", 0))
			var ib := int(ult.get("ib", 0))
			var ta := (a.line.pos[ia + 1] - a.line.pos[ia]).normalized()
			var tb := (b.line.pos[ib + 1] - b.line.pos[ib]).normalized()
			ang = rad_to_deg(acos(absf(ta.dot(tb))))
			var eixo := (a.kite.position - a.hand_position).normalized()
			a.kite.rotation = Quaternion(eixo, deg_to_rad(fi)) * a.kite.rotation
		a.input.haul_speed = va if t0 >= 0.0 and a.line_length() > 8.0 else 0.0
		b.input.haul_speed = vb if t0 >= 0.0 and b.line_length() > 8.0 else 0.0
		w.step(DT)
		t += DT
	if t0 < 0.0:
		return "sem laço"
	var tr := float(ult.get("t_relo", 0.0))
	var ra := float(ult.get("soma_ren_a", 0.0)) / maxf(tr, 0.01)
	var rb := float(ult.get("soma_ren_b", 0.0)) / maxf(tr, 0.01)
	var quem := "EU cortei" if b.cut else ("FUI cortado" if a.cut else "ninguém")
	return "ang %3.0f° %s em %.2f s ren eu %.1f ele %.1f  dmb %+.1f dma %+.1f" % [ang, quem, t - t0, ra, rb, float(ult.get("mb", 0)) - mb0, float(ult.get("ma", 0)) - ma0]

func _init() -> void:
	for fi in [-120.0, -80.0, -40.0, 0.0, 40.0, 80.0, 120.0]:
		print("giro %4.0f: %s" % [fi, duelo(12.0, -9.6, -65.0, 50.0, 8.0, 0.0, fi)])
	quit()
