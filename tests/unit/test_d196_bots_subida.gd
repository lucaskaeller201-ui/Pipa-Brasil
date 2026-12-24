extends "res://tests/test_case.gd"
const Bairro := preload("res://game/world/bairro.gd")
## D-196: bots na rua/areia (longe da casa do jogador) e a subida automática
## desbicando, que manda linha mais rápido.


func test_lugar_no_chao_longe_da_casa_do_jogador() -> void:
	var antes: Array = Bairro._ruas
	var campo := Bairro.no_campo
	var morro := Bairro.no_morro
	Bairro.no_campo = false
	Bairro.no_morro = false
	Bairro._ruas = Bairro.RUAS_PRAIA   # D-197: só na Praia
	var m := FreeMode.new(3, 5)
	m.bots_no_chao = true
	var casa := Bairro.base_pipeiro(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 200:
		var q := m._lugar_no_chao(rng)
		assert_true(Vector2(q.x - casa.x, q.z - casa.z).length() >= FreeMode.PASSEIO_RAIO_CASA,
			"lugar perto da casa do jogador: %s" % q)
		assert_true(absf(q.y) < 0.01, "no chão")
		assert_true(q.z <= FreeMode.FRENTE_DAS_LAJES, "na frente das lajes (areia)")
	Bairro._ruas = antes
	Bairro.no_campo = campo
	Bairro.no_morro = morro


func test_sem_o_mapa_bots_ficam_nas_lajes() -> void:
	var m := FreeMode.new(4, 2)
	for i in range(1, m.players.size()):
		assert_true((m.players[i]["base"] as Vector3).distance_to(Bairro.base_pipeiro(i)) < 0.01,
			"bot %d fora da laje sem o mapa" % i)


func test_um_em_cada_tres_bots_vai_para_o_chao() -> void:
	var antes: Array = Bairro._ruas
	var campo := Bairro.no_campo
	var morro := Bairro.no_morro
	Bairro.no_campo = false   # outros testes podem ter deixado outro mapa
	Bairro.no_morro = false
	Bairro._ruas = Bairro.RUAS
	var m := FreeMode.new(6, 3)
	m.bots_no_chao = true
	assert_false(m._anda_no_chao(1), "no Bairro ficam nas lajes (D-197)")
	Bairro._ruas = Bairro.RUAS_PRAIA
	var no_chao := 0
	for i in range(1, 7):
		if m._anda_no_chao(i):
			no_chao += 1
			var b := m._base_inicial(i, 3)
			assert_true(absf(b.y) < 0.01, "bot %d no chão" % i)
	Bairro._ruas = antes
	Bairro.no_campo = campo
	Bairro.no_morro = morro
	assert_eq(no_chao, 3, "na Praia, metade dos bots solta da areia (D-323; era 1 em 3)")


func test_subida_automatica_sobe_desbicando_e_rapida() -> void:
	# a pipa sai da mão e o piloto automático (o mesmo dos bots) desbica até
	# ela subir e depois manda linha (D-196: 4 m/s). Sobe pela física, rápido.
	for semente in [3, 7, 11]:
		var modo := FreeMode.new(1, semente, false)
		modo.put_you_on_hand()
		modo.launch_you(5, 2, true)
		var eu: Flyer = modo.you()
		var r := 0
		var t := 0.0
		var desbiques := 0
		while r == 0 and t < 35.0:
			r = modo.subir(1.0 / 60.0)
			if modo.players[0].get("sub_toque", 0.0) > 0.44:
				desbiques += 1
			modo.update(1.0 / 60.0)
			t += 1.0 / 60.0
		print("      [subida D-196, semente %d] %.1f s, linha %.1f m, %d desbiques" % [semente, t, eu.line_length(), desbiques])
		assert_eq(r, 1, "chegou no alto")
		assert_true(t < 6.0, "subiu rápido: ~3 s até 10 m de linha, tenteando (D-201) (%.1f s)" % t)
