extends SceneTree
## Segura PUXAR (4 m/s) por 20 s em várias pipas e mede "travadas".

func _rodar(sem: int, az: float, el: float, comp: float, vento: float) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(vento, 0.15, sem)
	w.substeps = 3
	w.leve = true
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, comp, el, az, true, 3.0)
	# deixa assentar
	for i in 240:
		w.step(1.0 / 60.0)
	var frouxa := 0.0
	var baixo := 0.0
	var pior_frouxa := 0.0
	var seg_frouxa := 0.0
	var t := 0.0
	var vmax := 0.0
	while t < 20.0 and not a.cut and a.line_length() > 6.0:
		a.input.haul_speed = 4.0
		w.step(1.0 / 60.0)
		t += 1.0 / 60.0
		var nar := a.kite.rotation * Vector3.UP
		if a.tension < 2.0 and a.kite.position.y > 3.0:
			frouxa += 1.0 / 60.0
			seg_frouxa += 1.0 / 60.0
			pior_frouxa = maxf(pior_frouxa, seg_frouxa)
		else:
			seg_frouxa = 0.0
		var vw := w.wind.sample(a.kite.position, w.time)
		var lh := Vector3(a.kite.position.x, 0, a.kite.position.z)
		if lh.dot(Vector3(vw.x, 0, vw.z)) < 0.0 and a.kite.position.y > 3.0:
			baixo += 1.0 / 60.0
		vmax = maxf(vmax, a.kite.velocity.length())
	return {"frouxa": frouxa, "pior": pior_frouxa, "baixo": baixo, "t": t, "alt": a.kite.position.y, "vmax": vmax}


func _init() -> void:
	var tf := 0.0
	var tb := 0.0
	var n := 0
	for sem in 4:
		for az in [-60.0, -30.0, 0.0, 30.0, 60.0]:
			for el in [45.0, 60.0]:
				var r := _rodar(sem, az, el, 66.0, 5.0)
				tf += r.frouxa
				tb += r.baixo
				n += 1
				if r.pior > 0.3 or r.vmax > 18.0:
					print("sem=%d az=%3.0f el=%2.0f frouxa=%.1f pior=%.1f passou=%.1f vmax=%.0f t=%.1f" % [sem, az, el, r.frouxa, r.pior, r.baixo, r.vmax, r.t])
	print("TOTAL %d voos: frouxa %.1f s, passou da cabeça %.1f s" % [n, tf, tb])
	quit()
