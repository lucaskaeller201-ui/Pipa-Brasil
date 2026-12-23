extends SceneTree
## Segurando PUXAR (4 m/s), como no jogo (vento do jogo, 60 Hz × 3, leve):
## a pipa zigue-zagueia, gira ou vira de lado? Compara a rabiola de fita
## (D-305) com a de antes.
func _initialize() -> void:
	for k in [1.0, 0.5]:
		for estilo in [0, 7]:
			FreeMode.RABIOLA_AO_LONGO = k
			var m := FreeMode.new(0, 5, false)
			m.vento_do_jogo()
			m.world.substeps = 3
			m.world.leve = true
			m.passadas_extras = 5
			m.put_you_on_hand()
			m.launch_you(estilo, 0)
			var f := m.you()
			f.extra_sweeps = 5
			var dt := 1.0 / 60.0
			for i in 20 * 60:
				f.input.haul_speed = -3.0 if i < 14 * 60 else 0.0
				m.update(dt)
			var bicos := PackedFloat32Array()
			var face := 0.0
			var wmax := 0.0
			var traco := ""
			for i in 6 * 60:
				f.input.haul_speed = 4.0
				m.update(dt)
				if f.cut or f.line_length() < 12.0:
					break
				var b := f.nose_angle_deg()
				bicos.append(b)
				wmax = maxf(wmax, rad_to_deg(f.kite.angular_velocity.length()))
				# face: o quanto a face da pipa deixa de olhar para a mão (de lado)
				var n := f.kite.rotation * Vector3.BACK
				var para_mao := (f.hand_position - f.kite.position).normalized()
				face = maxf(face, rad_to_deg(acos(clampf(absf(n.dot(para_mao)), 0.0, 1.0))))
				if i % 15 == 0:
					traco += "%.0f " % b
			var trocas := 0
			for i in range(2, bicos.size()):
				if signf(bicos[i] - bicos[i - 1]) != signf(bicos[i - 1] - bicos[i - 2]) and absf(bicos[i] - bicos[i - 2]) > 0.5:
					trocas += 1
			f.input.clear()
			print("ao_longo %.1f estilo %d | giro máx %4.0f°/s | face de lado até %3.0f° | trocas de direção do bico %d | linha %.0f m\n   bico: %s" % [k, estilo, wmax, face, trocas, f.line_length(), traco])
	quit()
