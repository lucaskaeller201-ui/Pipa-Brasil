extends SceneTree
## Quanto o bico da sua pipa balança parada no alto (zigue-zague), com e sem
## os redemoinhos na rabiola e o arrasto de fita.
func _initialize() -> void:
	for cfg in [[0.0, false], [0.2, false], [0.3, false]]:
		ParticleChain.turbulencia_rabiola = cfg[0]

		var tot := 0.0
		var queda_t := 0.0
		for sem in [5, 11]:
			var m := FreeMode.new(0, sem, false)
			m.vento_do_jogo()
			m.world.substeps = 3
			m.world.leve = true
			m.put_you_on_hand()
			m.launch_you(0, 0)
			var f := m.you()
			var dt := 1.0 / 60.0
			for i in 20 * 60:
				f.input.haul_speed = -3.0 if i < 12 * 60 else 0.0
				m.update(dt)
			var s1 := 0.0
			var s2 := 0.0
			var n := 0
			var q := 0.0
			for i in 15 * 60:
				m.update(dt)
				var b := f.nose_angle_deg()
				s1 += b
				s2 += b * b
				n += 1
				q += f.tail.pos[0].y - f.tail.pos[f.tail.size() - 1].y
			tot += sqrt(maxf(s2 / n - (s1 / n) * (s1 / n), 0.0))
			queda_t += q / n
		print("turb %.2f cruzado %s | bico balança ±%.1f° | rabiola cai %.1f m" % [cfg[0], cfg[1], tot / 2.0, queda_t / 2.0])
	quit()
