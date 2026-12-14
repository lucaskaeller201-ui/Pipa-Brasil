extends "res://tests/test_case.gd"
## D-247: vento do jogo como no Manda Busca (11 a 12 m/s no alto) e a pipa
## avoada mais lenta que o vento real (dá para alcançar mandando linha e aparar).


func test_vento_de_11_a_12_no_alto() -> void:
	var modo := FreeMode.new(1, 3, true)
	modo.vento_do_jogo()
	var w := modo.world.wind
	var menor := INF
	var maior := 0.0
	for k in 200:
		var t := k * 0.5
		for h in [17.0, 30.0]:
			# o vento médio (sem as rajadinhas da turbulência), como no HUD
			var v: float = w.base_speed(t) * pow(h / WindField.ALTURA_REFERENCIA, WindField.EXPOENTE_PERFIL)
			menor = minf(menor, v)
			maior = maxf(maior, v)
	print("      [D-247] vento entre 17 e 30 m de altura: %.1f a %.1f m/s" % [menor, maior])
	assert_true(menor > 10.5 and maior < 12.8, "11 a 12 m/s no alto (era ~5,5)")
	assert_true(maior - menor > 0.5, "o vento sobe e desce")


func _rodar(semente: int) -> Dictionary:
	var modo := FreeMode.new(6, semente, true)
	modo.vento_do_jogo()
	modo.world.substeps = 3
	modo.world.leve = true
	modo.passadas_extras = 5
	var dt := 1.0 / 60.0
	var cortes := 0
	var avo := 0.0
	var avo_n := 0
	var voo := 0.0
	var voo_n := 0
	var elev := 0.0
	for k in 75 * 60:
		modo.update(dt)
		for e in modo.take_screen_events():
			if String(e.get("type", "")) == "corte":
				cortes += 1
		if k < 600 or k % 30 != 0:
			continue
		for f in modo.world.flyers:
			var fl: Flyer = f
			var hv := Vector2(fl.kite.velocity.x, fl.kite.velocity.z).length()
			if fl.cut:
				if fl.kite.position.y > 3.0:
					avo += hv
					avo_n += 1
			elif fl.line != null:
				voo += fl.kite.velocity.length()
				elev += fl.elevation_deg()
				voo_n += 1
	return {"cortes": cortes, "avoada": avo / maxf(avo_n, 1), "voo": voo / maxf(voo_n, 1),
		"elev": elev / maxf(voo_n, 1), "ok": modo.world.is_finite_state(), "n_avo": avo_n}


func test_partida_com_vento_forte() -> void:
	var r := _rodar(3)
	print("      [D-247] 75 s: %d cortes, elevação %.0f°, pipa no ar %.1f m/s, avoada %.1f m/s (%d amostras)" % [
		r["cortes"], r["elev"], r["voo"], r["avoada"], r["n_avo"]])
	assert_true(r["ok"], "física estável com o vento forte")
	assert_true(r["cortes"] >= 3, "os bots cortam")
	assert_true(r["elev"] > 15.0, "as pipas voam no alto")
	assert_true(r["n_avo"] > 0 and r["avoada"] < 3.5, "a avoada anda devagar (com o vento real seriam ~7 m/s)")
	assert_true(r["avoada"] < r["voo"] * 0.55, "a pipa de quem manda linha é bem mais rápida que a avoada")
