extends SceneTree
func _init() -> void:
	var sem := int(OS.get_environment("SEM")) if OS.get_environment("SEM") != "" else 0
	var el := float(OS.get_environment("EL")) if OS.get_environment("EL") != "" else 60.0
	var w := SimWorld.new()
	w.wind = WindField.new(5.0, 0.15, sem)
	w.substeps = 3
	w.leve = true
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 66.0, el, 0.0, true, 3.0)
	for i in 240:
		w.step(1.0 / 60.0)
	var t := 0.0
	var k := a.kite
	while t < 16.0 and not a.cut and a.line_length() > 6.0:
		a.input.haul_speed = 4.0
		w.step(1.0 / 60.0)
		t += 1.0 / 60.0
		if int(round(t * 60.0)) % 15 == 0:
			var nar := k.rotation * Vector3.UP
			var ld: Vector3 = k.line_dir
			print("t=%5.2f L=%5.1f pos=(%5.1f %5.1f %5.1f) v=%5.1f nar=(%5.2f %5.2f %5.2f) ld.y=%.2f tens=%5.1f lock=%5.2f segurou=%s taut=%s aoa=%5.1f" % [t, a.line_length(), k.position.x, k.position.y, k.position.z, k.velocity.length(), nar.x, nar.y, nar.z, ld.y, a.tension, k.get("_lock_ang"), str(k.get("_segurou_ceu")), str(k.pull_taut), k.last_aoa_deg])
	quit()
