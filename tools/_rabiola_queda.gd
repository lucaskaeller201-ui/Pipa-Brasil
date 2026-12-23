extends SceneTree
## D-305/D-310: rabiola de 15 m em voo no vento do jogo: quanto ela pende e
## balança de lado (redemoinhos pequenos), e se a pipa continua firme.
func _initialize() -> void:
	for tb in [0.0, 0.2, 0.3, 0.4]:
		ParticleChain.turbulencia_rabiola = tb
		var m := FreeMode.new(0, 5, false)
		m.vento_do_jogo()
		m.world.substeps = 3
		m.world.leve = true
		m.put_you_on_hand()
		m.launch_you(0, 0)
		var f := m.you()
		var dt := 1.0 / 60.0
		var lat_soma := 0.0
		var lat_max := 0.0
		var giro := 0.0
		var lado_max := 0.0
		var n := 0
		var giro_p := 0.0
		var np := 0
		for i in 40 * 60:
			f.input.haul_speed = -3.0 if i < 12 * 60 else (4.0 if i >= 34 * 60 else 0.0)
			m.update(dt)
			if i > 18 * 60 and i < 34 * 60:
				var t := f.tail
				var a := t.pos[0]
				var b := t.pos[t.size() - 1]
				var ab := (b - a).normalized()
				var lat := 0.0
				for j in t.size():
					var v := t.pos[j] - a
					lat = maxf(lat, (v - ab * v.dot(ab)).length())
				lat_soma += lat
				lat_max = maxf(lat_max, lat)
				giro += rad_to_deg(f.kite.angular_velocity.length())
				var r := f.kite.rotation * Vector3.RIGHT
				lado_max = maxf(lado_max, rad_to_deg(asin(clampf(absf(r.y), 0.0, 1.0))))
				n += 1
			if i >= 34 * 60 and f.line_length() > 12.0:
				giro_p += rad_to_deg(f.kite.angular_velocity.length())
				np += 1
		print("turb %.1f | rabiola fora da reta: média %.2f m, máx %.2f m | pipa parada: giro médio %.0f°/s, de lado até %.0f° | puxando: giro médio %.0f°/s | finito %s" % [tb, lat_soma / n, lat_max, giro / n, lado_max, giro_p / maxf(np, 1), m.world.is_finite_state()])
	quit()
