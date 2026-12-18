extends "res://tests/test_case.gd"
## D-283: pegou uma pipa (na mão, aparando, pela linha): a linha que veio com
## ela vai para a sua mochila, somando com a mesma linha que você já tem.

const DT := 1.0 / 120.0


func _avoada(modo: FreeMode) -> Flyer:
	var av: Flyer = modo.players[1]["flyer"]
	av.cut_line(2)
	av.tag = -1
	modo.players[1]["flyer"] = null
	modo.players[1]["respawn"] = 99.0
	return av


func _eventos(modo: FreeMode, tipo: String) -> Array:
	var out: Array = []
	for e in modo.take_screen_events():
		if String(e["type"]) == tipo:
			out.append(e)
	return out


func test_pegou_na_mao_ganha_a_linha_dela() -> void:
	var modo := FreeMode.new(1, 3, false)
	var av := _avoada(modo)
	assert_true(av.line_kind >= 0, "a linha da pipa tem o tipo marcado")
	var metros := av.trailing_line.rest_total()
	var esperado := int(floorf(metros / 0.9144))
	var base: Vector3 = modo.players[0]["base"]
	av.kite.reset_pose(base + Vector3(0.6, 0.1, 0.5), Quaternion.IDENTITY)
	modo.take_screen_events()
	assert_eq(modo.xepar(base + Vector3(0.0, 1.15, 0.0)), "xepa")
	var ev := _eventos(modo, "linha_ganha")
	print("      [D-283] pegou a avoada com %.1f m de linha: +%d jd" % [metros, int(ev[0]["jd"]) if not ev.is_empty() else 0])
	assert_eq(ev.size(), 1, "uma vez")
	assert_eq(int(ev[0]["jd"]), esperado, "as jardas que vieram com ela")
	assert_eq(int(ev[0]["tipo"]), av.line_kind, "a linha dela")
	# pegar de novo a mesma pipa não dá linha outra vez
	modo._ganhar_linha(av, av.line_kind, metros)
	assert_true(_eventos(modo, "linha_ganha").is_empty(), "não conta duas vezes")


func test_soma_na_mochila_da_mesma_linha() -> void:
	var cena: Node = load("res://scenes/main/main.tscn").instantiate()
	Engine.get_main_loop().root.add_child(cena)
	await Engine.get_main_loop().process_frame
	var eco: Economia = cena.get("economia")
	var arq_antes := FileAccess.get_file_as_string(Economia.ARQUIVO) if FileAccess.file_exists(Economia.ARQUIVO) else ""
	var tipo := 3
	var antes := eco.jardas_da_linha(tipo)
	var modo: FreeMode = cena.get("modo")
	modo.screen_events.append({"type": "linha_ganha", "tipo": tipo, "jd": 235})
	cena.call("_tratar_acontecimentos")
	assert_eq(eco.jardas_da_linha(tipo), antes + 235, "+235 jardas na mochila")
	assert_true(eco.tem_linha(tipo), "a linha passa a ser sua")
	modo.screen_events.append({"type": "linha_ganha", "tipo": tipo, "jd": 100})
	cena.call("_tratar_acontecimentos")
	assert_eq(eco.jardas_da_linha(tipo), antes + 335, "vai somando")
	cena.queue_free()
	if arq_antes != "":
		var f := FileAccess.open(Economia.ARQUIVO, FileAccess.WRITE)
		f.store_string(arq_antes)
		f.close()
