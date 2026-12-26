extends "res://tests/test_case.gd"
## D-330: os bots quase não deixam mais a pipa afundar. As quedas começavam
## com o bot mandando linha (rajada) ou puxando a linha sobrando com o bico
## já deitado ou para baixo: a pipa mergulhava até o chão. Medido em 6
## partidas de 200 s (tools/_bots_aparo.gd): pipa afundada 8,6% → 0,1% do
## tempo, com o mesmo tanto de cortes.

const DT := 1.0 / 60.0


func test_bots_nao_afundam_a_pipa() -> void:
	var voando := 0.0
	var afundada := 0.0
	var cortes := 0
	for semente in [21, 5]:
		var m := FreeMode.new(6, semente, true)
		m.vento_do_jogo()
		m.rabiola_bots = 16
		for passo in roundi(120.0 / DT):
			m.update(DT)
			for i in range(1, m.players.size()):
				var f: Flyer = m.players[i]["flyer"]
				if f == null or f.cut or f.line == null or bool(m.players[i].get("sub", false)) or f.line_length() <= 25.0:
					continue
				voando += DT
				if f.elevation_deg() < 8.0 or f.kite_on_ground:
					afundada += DT
		for p in m.players:
			cortes += int(p["cuts"])
	print("      [bots no céu] %.0f s voando; afundada %.1f s (%.1f%%); %d cortes" % [voando, afundada, 100.0 * afundada / voando, cortes])
	assert_true(afundada < 0.02 * voando, "a pipa dos bots quase nunca afunda (antes 8,6%)")
	assert_true(cortes >= 15, "e eles continuam cortando")
