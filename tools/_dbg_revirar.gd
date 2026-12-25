extends SceneTree
const DT := 1.0 / 60.0
func voo(giro: float, haul: float, sem: int, verbose := false) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO, 0.15, sem)
	w.substeps = 3
	w.leve = true
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 50.0, float(OS.get_environment("EL")) if OS.get_environment("EL") != "" else 45.0, 0.0, true, 3.0)
	for i in 120:
		w.step(DT)
	var eixo := (a.kite.position - a.hand_position).normalized()
	a.kite.rotation = Quaternion(eixo, deg_to_rad(giro)) * a.kite.rotation
	var v0 := a.kite.velocity
	var n0 := a.kite.rotation * Vector3.UP
	var pior_dv := 0.0
	var pior_rot := 0.0
	var tremidas := 0
	var t := 0.0
	var ultimo_sinal := 0.0
	while t < 8.0 and not a.cut and a.line_length() > 8.0:
		a.input.haul_speed = haul
		w.step(DT)
		t += DT
		var dv := (a.kite.velocity - v0).length() / DT
		var n := a.kite.rotation * Vector3.UP
		var drot := rad_to_deg(n0.angle_to(n)) / DT
		# tremida: a velocidade angular troca de sentido rápido
		var s := signf(n0.cross(n).dot(eixo))
		if t > 0.6 and drot > 60.0 and s != 0.0 and ultimo_sinal != 0.0 and s != ultimo_sinal:
			tremidas += 1
		if drot > 60.0:
			ultimo_sinal = s
		if t > 0.6:
			pior_dv = maxf(pior_dv, dv)
			pior_rot = maxf(pior_rot, drot)
			if (dv > 150.0 or drot > 300.0) and verbose:
				var ld2 := (a.kite.position - a.hand_position).normalized()
				print("  SALTO t=%.2f dv=%.0f v=%.1f ld=(%.2f %.2f %.2f) tens=%.1f drot=%.0f wloc=%s cara=%.2f aoa=%.0f lunge=%.2f" % [t, dv, a.kite.velocity.length(), ld2.x, ld2.y, ld2.z, a.tension, drot, str((a.kite.rotation.inverse() * a.kite.angular_velocity).snapped(Vector3(0.1,0.1,0.1))), absf((a.kite.rotation * Vector3(0,0,1)).dot(ld2)), a.kite.last_aoa_deg, a.kite.lunge])
		if verbose and int(round(t * 60.0)) % 10 == 0:
			var ld := (a.kite.position - a.hand_position).normalized()
			print("t=%.2f pos=(%.1f %.1f %.1f) v=%.1f dv=%.0f drot=%.0f ld=(%.2f %.2f %.2f) tens=%.1f" % [t, a.kite.position.x, a.kite.position.y, a.kite.position.z, a.kite.velocity.length(), dv, drot, ld.x, ld.y, ld.z, a.tension])
		v0 = a.kite.velocity
		n0 = n
	return {"dv": pior_dv, "rot": pior_rot, "trem": tremidas}

func _init() -> void:
	var verbose := OS.get_environment("V") != ""
	var giros := [float(OS.get_environment("G"))] if OS.get_environment("G") != "" else [70.0, 100.0, -100.0, 140.0]
	for giro in giros:
		for sem in (1 if OS.get_environment("G") != "" else 2):
			var r := voo(giro, 4.0, sem, verbose)
			print("giro %4.0f s%d: pior aceleração %.0f m/s², pior giro %.0f°/s, tremidas %d" % [giro, sem, r.dv, r.rot, r.trem])
	quit()
