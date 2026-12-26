extends "res://tests/test_case.gd"
## D-323: o bot ergue a pipa nas mãos antes de soltar (espera BOT_ERGUER) e
## foge menos; puxar a avoada pela rabiola continua trazendo ela.

const DT := 1.0 / 60.0


func test_bot_ergue_antes_de_soltar() -> void:
	var m := FreeMode.new(3, 5, false)
	m.bots_para_a_mao()
	var viu_erguendo := false
	var subiu := false
	for i in roundi(20.0 / DT):
		m.update(DT)
		var p: Dictionary = m.players[1]
		var esp := float(p.get("espera", -1.0))
		if esp >= 0.0 and esp <= FreeMode.BOT_ERGUER and p["flyer"] == null:
			viu_erguendo = true
		if p["flyer"] != null and viu_erguendo:
			subiu = true
			break
	assert_true(viu_erguendo, "passa pelo tempo de erguer com a pipa na mão")
	assert_true(subiu, "e depois a pipa sobe pela física")
	# cortada: a pipa nova também passa pelas mãos (não aparece no ar)
	var f: Flyer = m.players[1]["flyer"]
	f.cut_line(2)
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 0.01
	m.players[1]["sub"] = false
	m.update(DT)
	m.update(DT)
	assert_true(float(m.players[1].get("espera", -1.0)) > 0.0 and m.players[1]["flyer"] == null, "a nova vem para a mão primeiro")


func test_fujao_encara_mais() -> void:
	var src := (load("res://game/modes/free_mode.gd") as GDScript).source_code
	assert_true(src.contains('perfil == "fujao" and _rng.randf() < 0.9'), "o fujão encara 9 em 10 vezes (D-329; era 3 em 4)")
