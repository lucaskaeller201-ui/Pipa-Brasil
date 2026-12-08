extends "res://tests/test_case.gd"
## D-218: quando a sua avoa, você enrola na carretilha a linha que ficou até a
## ponta; só depois pega outra pipa.

const DT := 1.0 / 60.0


func test_avoou_enrola_a_linha_ate_a_ponta() -> void:
	var modo := FreeMode.new(0, 3, false)
	for i in 120:
		modo.update(DT)
	var eu := modo.you()
	assert_not_null(eu)
	eu.cut_line(eu.line.size() / 2)
	modo.players[0]["respawn"] = FreeMode.PIPA_NOVA_APOS
	var antes := eu.line.rest_total()
	var t := 0.0
	var viu := false
	while t < 30.0 and not modo.you_on_hand:
		modo.update(DT)
		viu = viu or modo.enrolando_avoou
		t += DT
	print("      [avoou] %.0f m de linha enrolados em %.1f s" % [antes, t])
	assert_true(viu, "enrolou a linha que ficou")
	assert_true(modo.you_on_hand, "depois de enrolar, pipa nova na mão")
	assert_true(t >= minf(antes / FreeMode.ENROLAR_AVOOU_V, 10.0) * 0.8, "não pulou a enrolada")
	assert_true(t < 13.0, "no máximo ~10 s enrolando")
	assert_true(modo.world.is_finite_state())
