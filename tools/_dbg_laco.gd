extends SceneTree
const DT := 1.0 / 120.0
func _init() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 56.0, -65.0, true, 3.0)
	for i in roundi(1.0 / DT):
		w.step(DT)
	b.input.haul_speed = float(OS.get_environment("VB")) if OS.get_environment("VB") != "" else -1.5
	var t := 0.0
	var k := 0
	while not a.cut and not b.cut and t < 8.0:
		w.step(DT)
		t += DT
		k += 1
		if k % 30 == 0 and not w.combat.engagements.is_empty():
			var e: Dictionary = w.combat.engagements[0]
			print("t=%.2f renA %.2f renB %.2f vmA %+.2f vmB %+.2f f %.2f wa %.3f wb %.3f solto %.2f Ta %.1f Tb %.1f" % [t, float(e.get("ren_a",0)), float(e.get("ren_b",0)), float(e.get("vm_a",0)), float(e.get("vm_b",0)), float(e.get("f",0)), float(e.get("wa",0)), float(e.get("wb",0)), float(e.get("solto",0)), a.tension, b.tension])
	print("fim t=", t, " A cut ", a.cut, " B cut ", b.cut)
	quit()
