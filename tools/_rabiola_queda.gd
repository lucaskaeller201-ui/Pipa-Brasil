extends SceneTree
## D-305: rabiola de 15 m em voo: quanto ela pende e balança com o arrasto ao
## longo dela de 1 (antes) a 0,1.
func _initialize() -> void:
	for vento in [6.0, 11.0]:
		for k in [1.0, 0.4, 0.2, 0.1]:
			var w := SimWorld.new()
			w.wind = WindField.new(vento)
			var d := FreeMode.kite_for(0)
			d.tail_arrasto_ao_longo = k
			var f := w.add_flyer(d, Vector3.ZERO, 60.0, 60.0, 0.0, true)
			var dt := 1.0 / 120.0
			var q_soma := 0.0
			var lat_max := 0.0
			var arco_s := 0.0
			var n := 0
			var ang_min := 999.0
			var ang_max := -999.0
			for i in roundi(40.0 / dt):
				w.step(dt)
				if i * dt > 15.0:
					var t := f.tail
					var a := t.pos[0]
					var b := t.pos[t.size() - 1]
					q_soma += a.y - b.y
					var arco := 0.0
					var ab := (b - a).normalized()
					var lat := 0.0
					for j in range(1, t.size()):
						arco += t.pos[j].distance_to(t.pos[j - 1])
						var v := t.pos[j] - a
						lat = maxf(lat, (v - ab * v.dot(ab)).length())
					arco_s += arco
					lat_max = maxf(lat_max, lat)
					n += 1
					var el := rad_to_deg(atan2(f.kite.position.y, Vector2(f.kite.position.x, f.kite.position.z).length()))
					ang_min = minf(ang_min, el)
					ang_max = maxf(ang_max, el)
			print("vento %4.1f ao_longo %.1f | queda média %.1f m | arco %.1f | desvio da reta até %.1f m | elevação da pipa %.0f–%.0f° | finito %s" % [vento, k, q_soma / n, arco_s / n, lat_max, ang_min, ang_max, w.is_finite_state()])
	quit()
