extends "res://tests/test_case.gd"
## D-263: o chão ganha o grão das fotos CC0 (grama, terra, concreto e
## asfalto) em DUAS imagens só (o D-245 tinha tirado 10 pela memória do
## celular), relevo na grama e na terra, barro úmido, trincas e manchas na
## calçada, óleo e trilha de pneu no asfalto, marolas na areia; telha cor de
## barro de verdade.

const Ambiente := preload("res://game/world/ambiente.gd")
const CasaEstilo := preload("res://game/world/casa_estilo.gd")


func test_duas_imagens_comprimidas() -> void:
	for nome in ["chao_grao", "chao_relevo"]:
		var p := "res://assets/texturas/%s.png" % nome
		assert_true(ResourceLoader.exists(p), p)
		var t: Texture2D = load(p)
		assert_eq(t.get_width(), 1024, "1k")
		var imp := FileAccess.get_file_as_string(p + ".import")
		assert_true(imp.contains("compress/mode=2"), "comprimida na placa de vídeo (memória do iPhone)")
		assert_true(imp.contains("mipmaps/generate=true"), "com mipmaps (sem chuvisco de longe)")
	assert_true(FileAccess.file_exists("res://tools/texturas/empacotar_chao.py"), "o programa que junta as fotos fica no projeto")


func _chao(mapa: String) -> ShaderMaterial:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Ambiente.criar(raiz, "meio_dia", mapa)
	var mi: MeshInstance3D = raiz.find_child("Chao", true, false)
	var m: ShaderMaterial = mi.material_override
	raiz.free()
	return m


func test_chao_usa_o_grao() -> void:
	for mapa in ["bairro", "praia"]:
		var m := _chao(mapa)
		assert_eq(float(m.get_shader_parameter("com_grao")), 1.0, "com o grão: " + mapa)
		assert_not_null(m.get_shader_parameter("t_grao"))
		assert_not_null(m.get_shader_parameter("relevo_chao"))
	var codigo: String = (load("res://game/world/shaders/chao.gdshader") as Shader).get_code()
	for trecho in ["umido", "trinca", "oleo", "marola"]:
		assert_true(codigo.contains(trecho), "chão com " + trecho)


func test_no_celular_sem_relevo() -> void:
	var antes := Ambiente.celular_leve
	Ambiente.celular_leve = true
	var m := _chao("bairro")
	Ambiente.celular_leve = antes
	assert_eq(float(m.get_shader_parameter("relevo_on")), 0.0, "no celular, uma leitura a menos")


func test_telha_cor_de_barro() -> void:
	var t := CasaEstilo.TELHA
	assert_true(t.r > t.g * 1.8 and t.g > t.b, "laranja-avermelhada")
	assert_true(t.r < 0.75, "não estoura em amarelo-claro no sol")
