extends "res://tests/test_case.gd"
## D-202: os bots tomam iniciativa: a maior parte do tempo estão atacando, e
## a maioria deles vem atrás de você.


func test_bots_vem_atras_de_voce() -> void:
	var modo := FreeMode.new(5, 4, true)   # um bot pilota a sua (você fica no alto)
	var atacando := 0.0
	var em_voce := 0.0
	var amostras := 0.0
	for k in 90 * 60:
		modo.update(1.0 / 60.0)   # o passo do jogo
		if k % 30 != 0:
			continue
		for i in range(1, modo.players.size()):
			var p: Dictionary = modo.players[i]
			# D-217: só conta quem está com a pipa no alto (subindo outra ou
			# sem pipa não dá para atacar)
			if p["flyer"] == null or (p["flyer"] as Flyer).cut or bool(p.get("sub", false)):
				continue
			amostras += 1.0
			if String(p.get("humor", "")) == "ataque":
				atacando += 1.0
				if int(p.get("alvo", -1)) == 0:
					em_voce += 1.0
	assert_true(modo.world.is_finite_state(), "física estável")
	print("      [bots D-202] atacando %.0f%% do tempo; atrás de você %.0f%%" % [100.0 * atacando / amostras, 100.0 * em_voce / amostras])
	assert_true(atacando / amostras > 0.6, "atacam a maior parte do tempo")
	assert_true(em_voce / amostras > 0.35, "muitos vêm atrás de você")
