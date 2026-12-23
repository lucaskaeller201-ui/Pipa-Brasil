extends SceneTree
const Estilos := preload("res://game/views/estilos_pipa.gd")
## D-318: pipa com rabiola de 50 m (comum) e 100 m (grande): voa firme?
func _initialize() -> void:
	ParticleChain.turbulencia_rabiola = 0.2
	var args := OS.get_cmdline_user_args()
	var gig := 0
	for k in Estilos.ESTILOS.size():
		if bool(Estilos.ESTILOS[k].get("gigante", false)) and float(Estilos.ESTILOS[k].get("rabiola", 0)) >= 20.0:
			gig = k
			break
	for est in [gig]:
		var m := FreeMode.new(0, 5, false)
		m.vento_do_jogo()
		m.world.substeps = 3
		m.world.leve = true
		m.put_you_on_hand()
		m.launch_you(est, 0)
		var f := m.you()
		var dt := 1.0 / 60.0
		var t0 := Time.get_ticks_usec()
		for i in 20 * 60:
			f.input.haul_speed = -3.0 if i < 12 * 60 else 0.0
			m.update(dt)
		var s1 := 0.0
		var s2 := 0.0
		var n := 0
		var el := 0.0
		for i in 15 * 60:
			m.update(dt)
			var b := f.nose_angle_deg()
			s1 += b
			s2 += b * b
			n += 1
			el += f.elevation_deg()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (35 * 60)
		var t := f.tail
		print("estilo %d | rabiola %.0f m, %d pontos, queda %.1f m | bico ±%.1f° | elevação %.0f° | %.2f ms/passo | finito %s" % [est, t.rest_total(), t.size(), t.pos[0].y - t.pos[t.size() - 1].y, sqrt(maxf(s2 / n - (s1 / n) * (s1 / n), 0.0)), el / n, ms, m.world.is_finite_state()])
	quit()
