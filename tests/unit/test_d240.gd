extends "res://tests/test_case.gd"
## D-240: linha mais fina na tela e céu de dia com nuvens fofas (sem recorte).

const Livre := preload("res://game/match/livre.gd")


func test_linha_fina_na_tela() -> void:
	assert_true(Livre.LINHA_PIXELS <= 1.3, "linha de ~1 pixel, como a do Manda Busca (era 2)")
	assert_true(Livre.LINHA_PIXELS >= 1.0, "mas sem sumir (menos de 1 pixel pisca)")


func test_nuvens_com_borda_fofa() -> void:
	# do azul limpo até o branco da nuvem há tons no meio (borda fofa), não um
	# salto direto (recorte)
	var img := (load("res://assets/ceus/meio_dia.webp") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var meio := 0
	var y := img.get_height() / 3
	for x in img.get_width():
		var c := img.get_pixel(x, y)
		var branco := 1.0 - (c.b - c.r)   # 0,3 céu azul .. 1 nuvem
		if branco > 0.45 and branco < 0.8:
			meio += 1
	assert_true(meio > img.get_width() / 40, "tons de transição entre céu e nuvem")
