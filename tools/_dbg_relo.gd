extends SceneTree
const DT := 1.0 / 120.0

func duelo(sem: int, va: float, vb: float) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = sem
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0 + rng.randf_range(-1, 1), -65.0, true, 3.0)
	var t := 0.0
	var t0 := -1.0
	var ult := {}
	while not a.cut and not b.cut and t < 12.0:
		var lac := false
		for e in w.combat.engagements:
			if float(e.get("solto", 0.0)) == 0.0:
				lac = true
				ult = e
		if lac and t0 < 0.0:
			t0 = t
		a.input.haul_speed = va if t0 >= 0.0 and a.line_length() > 8.0 else 0.0
		b.input.haul_speed = vb if t0 >= 0.0 and b.line_length() > 8.0 else 0.0
		w.step(DT)
		t += DT
	var tr := float(ult.get("t_relo", 0.0))
	var ra := float(ult.get("soma_ren_a", 0.0)) / maxf(tr, 0.01)
	var rb := float(ult.get("soma_ren_b", 0.0)) / maxf(tr, 0.01)
	var quem := "EU cortei" if b.cut else ("FUI cortado" if a.cut else "ninguém")
	return "%s em %.2f s (laço %.2f s) ren eu %.1f ele %.1f  wa %.2f wb %.2f" % [quem, t - t0, tr, ra, rb, float(ult.get("wa", 0)), float(ult.get("wb", 0))]

func _init() -> void:
	for caso in [[8.0, 0.0], [0.0, 8.0], [-5.0, 0.0], [0.0, -5.0], [8.0, 8.0], [8.0, -5.0], [0.0, 0.0]]:
		for sem in 3:
			print("eu %4.1f ele %4.1f s%d: %s" % [caso[0], caso[1], sem, duelo(sem, caso[0], caso[1])])
	quit()
