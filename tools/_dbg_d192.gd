extends SceneTree
func _init() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(float(OS.get_environment("VENTO")) if OS.get_environment("VENTO") != "" else 5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0, -65.0, true, 3.0)
	var t := 0.0
	var t0 := -1.0
	var k := 0
	while not a.cut and not b.cut and t < 6.0:
		if t0 < 0.0 and not w.combat.engagements.is_empty():
			t0 = t
		a.input.haul_speed = 6.0 if t0 >= 0.0 and t - t0 > 0.3 else 0.0
		w.step(1.0 / 120.0)
		t += 1.0 / 120.0
		k += 1
		if k % 24 == 0 and not w.combat.engagements.is_empty():
			var e: Dictionary = w.combat.engagements[0]
			print("t=%.2f renA %.2f renB %.2f f %.2f wa %.3f wb %.3f solto %.2f Ta %.1f Tb %.1f La %.1f" % [t - t0, float(e.get("ren_a",0)), float(e.get("ren_b",0)), float(e.get("f",0)), float(e.get("wa",0)), float(e.get("wb",0)), float(e.get("solto",0)), a.tension, b.tension, a.line_length()])
	print("fim ", t - t0, " A ", a.cut, " B ", b.cut)
	quit()
