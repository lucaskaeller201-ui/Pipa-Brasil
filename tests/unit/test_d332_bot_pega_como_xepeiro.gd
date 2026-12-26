extends "res://tests/test_case.gd"
## D-332: o bot que corre no chão (Campo, Praia) pega a avoada como o xepeiro:
## pela linha, segura e puxa mão sobre mão até a pipa chegar, e guarda (o jogo
## anima). A pipa não some do céu.

const Bairro := preload("res://game/world/bairro.gd")
const DT := 1.0 / 60.0


func test_bot_do_campo_segura_a_linha_puxa_e_guarda() -> void:
	Bairro.no_campo = true
	var modo := FreeMode.new(1, 3, false)
	var p: Dictionary = modo.players[1]
	var bf: Flyer = p["flyer"]
	modo.world.remove_flyer(bf)
	p["flyer"] = null
	p["respawn"] = 3.0
	var inicio: Vector3 = p["base"]
	# a linha da avoada passa pela mão do bot; a pipa está a 14 m
	var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), inicio + Vector3(0.0, 1.2, 0.0), 14.0)
	av.cut_line(1)
	av.tag = -1
	modo.take_moleque_eventos()
	var segurou := -1.0
	var guardou := -1.0
	var subiu_antes := false
	var dist_antes := INF
	var pulou := 0.0
	for k in int(40.0 / DT):
		modo.update(DT)
		if segurou < 0.0 and p.get("segura_av") == av:
			segurou = modo.world.time
		if p.has("segura_av") or p.has("guarda_t"):
			var f: Flyer = p["flyer"]
			if f != null and not f.cut:
				subiu_antes = true
		if modo.world.flyers.has(av):
			var d := av.kite.position.distance_to(p["base"])
			if dist_antes < INF:
				pulou = maxf(pulou, absf(d - dist_antes))
			dist_antes = d
		for e in modo.take_moleque_eventos():
			if e.get("bot", -1) == 1 and e["av"] == av:
				guardou = modo.world.time
		if guardou > 0.0:
			break
	Bairro.no_campo = false
	print("      [bot do campo] segurou a linha em %.1f s, guardou em %.1f s; estoque %d; maior salto %.2f m" % [segurou, guardou, int(p["stock"]), pulou])
	assert_true(segurou >= 0.0, "segura a linha")
	assert_true(guardou > segurou, "puxa e guarda")
	assert_eq(int(p["stock"]), 1, "vai para o estoque dele")
	assert_false(subiu_antes, "não sobe pipa nova enquanto traz e guarda")
	assert_true(pulou < 1.0, "a pipa vem pela linha, sem sumir")
