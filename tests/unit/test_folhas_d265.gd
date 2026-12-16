extends "res://tests/test_case.gd"
## D-265: folhas das copas cheias (D-249) numa imagem nova pronta (512 × 512,
## borda lisa, folhas com forma de folha), cada tufo num tom, os tufos vistos
## de quina somem (sem as "lâminas" verdes esticadas na borda da copa).

const ArvoreCheia := preload("res://game/world/arvore_cheia.gd")


func test_imagem_nova_das_folhas() -> void:
	assert_true(ResourceLoader.exists(ArvoreCheia.FOLHAS_PNG), "a imagem fica no projeto")
	assert_true(FileAccess.file_exists("res://tools/texturas/gerar_folhas.py"), "o programa que faz a imagem também")
	var t := ArvoreCheia.textura()
	assert_not_null(t)
	assert_eq(t.get_width(), 512, "512 de lado (era 256)")
	assert_true(t.get_image().has_mipmaps() or t is CompressedTexture2D, "com mipmaps (de longe não cintila)")
	var imp := FileAccess.get_file_as_string("res://assets/vegetacao/folhas_copa.png.import")
	assert_true(imp.contains("compress/mode=2"), "comprimida na placa de vídeo (leve no celular)")
	assert_true(imp.contains("mipmaps/generate=true"))


func test_tom_por_tufo_e_quina() -> void:
	var m := ArvoreCheia.malha(0)
	var cores: PackedColorArray = m.surface_get_arrays(1)[Mesh.ARRAY_COLOR]
	var tons := {}
	for c in cores:
		tons[snappedf(c.b, 0.05)] = true
	assert_true(tons.size() > 8, "os tufos em tons diferentes (%d)" % tons.size())
	var sh := (load("res://game/world/shaders/arvore_cheia.gdshader") as Shader).code
	assert_true(sh.contains("de_frente"), "tufo de quina some")
	assert_true(sh.contains("tom"), "tom do tufo no shader")
