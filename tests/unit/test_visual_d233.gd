extends "res://tests/test_case.gd"
## D-233: "tarde de laje" (luz e cor naturais, céu leve, materiais foscos),
## painel de diagnóstico, economia por calor, sombra e objetos distantes.

const DT := 1.0 / 60.0
const Ambiente := preload("res://game/world/ambiente.gd")
const Diagnostico := preload("res://game/ui/diagnostico.gd")


func _ambiente(hora: String) -> Array:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Ambiente.criar(raiz, hora, "praia")
	var env: Environment = (raiz.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var sol: DirectionalLight3D = raiz.find_children("*", "DirectionalLight3D", true, false)[0]
	return [raiz, env, sol]


func test_luz_e_cor_naturais() -> void:
	for hora in ["manha", "meio_dia", "por_do_sol", "noite"]:
		var a := _ambiente(hora)
		var env: Environment = a[1]
		assert_eq(env.tonemap_mode, Environment.TONE_MAPPER_ACES, "%s: tonemap ACES (D-234)" % hora)
		assert_true(env.adjustment_saturation <= 1.101, "%s: sem filtro de saturação forte (%.2f)" % [hora, env.adjustment_saturation])
		assert_true(env.adjustment_contrast <= 1.081, "%s: contraste suave (%.2f)" % [hora, env.adjustment_contrast])
		assert_false(env.glow_enabled and Ambiente.celular_leve, "sem brilho no celular")
		if hora == "noite":
			assert_eq(env.reflected_light_source, Environment.REFLECTION_SOURCE_DISABLED, "noite: o céu que se mexe não refaz o reflexo todo quadro")
		(a[0] as Node).free()


func test_ceu_de_foto_leve_8_bits() -> void:
	for hora in ["manha", "meio_dia", "por_do_sol"]:
		assert_false(ResourceLoader.exists("res://assets/ceus/%s.hdr" % hora), "HDR saiu (%s)" % hora)
		var tex: Texture2D = load("res://assets/ceus/%s.webp" % hora)
		assert_not_null(tex, "céu 8 bits existe (%s)" % hora)
		assert_true(tex.get_width() <= 2048 and tex.get_height() <= 512, "tamanho certo (%dx%d)" % [tex.get_width(), tex.get_height()])
		var img := tex.get_image()
		assert_false(img.is_compressed() and img.get_format() >= Image.FORMAT_RF and img.get_format() <= Image.FORMAT_RGBAH, "não é ponto flutuante")
		# nuvens sem branco chapado: quase nenhum pixel saturado em 255
		img.decompress()
		var estourados := 0
		var total := 0
		for y in range(0, img.get_height(), 8):
			for x in range(0, img.get_width(), 8):
				var c := img.get_pixel(x, y)
				total += 1
				if c.r > 0.995 and c.g > 0.995 and c.b > 0.995:
					estourados += 1
		print("      [céu %s] %.2f%% de pixels brancos estourados" % [hora, 100.0 * estourados / total])
		assert_true(float(estourados) / total < 0.005, "nuvens não estouram (%s)" % hora)
	var a := _ambiente("manha")
	var env: Environment = a[1]
	var m := env.sky.sky_material as ShaderMaterial
	assert_not_null(m, "céu de foto em uso")
	(a[0] as Node).free()


func test_materiais_foscos() -> void:
	for nome in ["chao", "parede", "telha", "morro", "pedra_mato"]:
		var src := (load("res://game/world/shaders/%s.gdshader" % nome) as Shader).code
		assert_true(src.contains("SPECULAR"), "%s define o brilho especular (não o padrão 0,5)" % nome)
	var chao := (load("res://game/world/shaders/chao.gdshader") as Shader).code
	assert_false(chao.contains("vec3(0.7, 0.58, 0.41)"), "areia não é mais a dourada de D-223")


func test_sombra_do_celular_curta_e_leve_sem_sombra() -> void:
	var antes_f := Ambiente.sombra_faixas
	var antes_l := Ambiente.sombra_ligada
	Ambiente.sombra_faixas = 1
	Ambiente.sombra_ligada = true
	var a := _ambiente("manha")
	var sol: DirectionalLight3D = a[2]
	assert_near(sol.directional_shadow_max_distance, 35.0, 0.01, "celular: sombra até 35 m")
	assert_true(sol.shadow_enabled, "com sombra")
	(a[0] as Node).free()
	Ambiente.sombra_ligada = false
	a = _ambiente("manha")
	assert_false((a[2] as DirectionalLight3D).shadow_enabled, "Leve: sem sombra do sol")
	(a[0] as Node).free()
	Ambiente.sombra_faixas = antes_f
	Ambiente.sombra_ligada = antes_l


func test_diagnostico_guarda_minutos_e_relatorio() -> void:
	var d: PanelContainer = Diagnostico.new()
	tree.root.add_child(d)
	var t0: int = d.get("_inicio_ms")
	for k in 250:   # 125 s de amostras a cada 0,5 s
		d.call("amostra", {"fps": 30.0 if k <= 120 else 22.0, "quadro": 33.0, "jogo": 3.0, "fisica": 8.0, "resto": 22.0,
			"pior": 45.0, "desenhos": 250.0, "tri": 200000.0, "escala": 0.66, "pipas": 12.0, "avoadas": 2.0,
			"economia": 0.0 if k <= 120 else 1.0, "objetos": 7000.0, "memoria": 90.0}, t0 + k * 500)
	var linhas: Array = d.get("linhas")
	assert_eq(linhas.size(), 2, "dois minutos fechados")
	assert_near(float(linhas[0]["fps"]), 30.0, 0.01, "1º minuto a 30 FPS")
	assert_true(float(linhas[1]["fps"]) < 30.0 and float(linhas[1]["economia"]) > 0.0, "2º minuto mostra a queda e a economia")
	var rel: String = d.call("relatorio")
	assert_true(rel.contains("relatório de desempenho") and rel.contains(" 30 "), "relatório com as linhas")
	d.free()


func test_economia_por_calor_encurta_sombra_antes_da_resolucao() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo = raiz.get("modo")
	for i in 60:
		modo.update(DT)
	raiz.set("_celular", true)
	var vp := raiz.get_viewport()
	var escala0 := vp.scaling_3d_scale
	raiz.set("_escala_base", escala0)
	var sol: DirectionalLight3D = raiz.call("_sol")
	assert_not_null(sol)
	sol.shadow_enabled = true
	sol.set_meta("com_sombra", true)
	var dist0 := sol.directional_shadow_max_distance
	sol.set_meta("sombra_base", dist0)
	# D-251: a economia mira 30 quadros (com o limite em 60 e o jogo a 35, nada piora)
	for k in 40:
		raiz.call("_resolucao_dinamica", 35.0)
	assert_eq(int(raiz.get("_degrau_calor")), 0, "a 35 quadros a imagem não piora")
	assert_near(vp.scaling_3d_scale, escala0, 0.001, "nem a resolução")
	var alvo := minf(float(Engine.max_fps) if Engine.max_fps > 0 else 60.0, 30.0)
	for k in 20:   # 10 s lento
		raiz.call("_resolucao_dinamica", alvo * 0.6)
	assert_eq(int(raiz.get("_degrau_calor")), 1, "1º degrau: sombra mais curta")
	assert_true(sol.directional_shadow_max_distance < dist0, "sombra encurtou")
	assert_near(vp.scaling_3d_scale, escala0, 0.001, "resolução ainda igual")
	for k in 20:
		raiz.call("_resolucao_dinamica", alvo * 0.6)
	assert_eq(int(raiz.get("_degrau_calor")), 2, "2º degrau: sombra bem curta")
	# D-343: a sombra continua ligada (ligar/desligar refazia todo o desenho no
	# iPhone: tela congelada e a página caindo); só fica bem curta
	assert_true(sol.shadow_enabled, "sombra continua ligada")
	assert_true(sol.directional_shadow_max_distance < dist0 * 0.5, "bem curta")
	for k in 200:   # recuperou: volta tudo devagar
		raiz.call("_resolucao_dinamica", alvo)
	assert_eq(int(raiz.get("_degrau_calor")), 0, "voltou ao normal")
	assert_true(sol.shadow_enabled, "sombra de volta")
	assert_near(sol.directional_shadow_max_distance, dist0, 0.01, "distância de volta")
	raiz.free()


func test_grama_e_flores_em_pedacos_grandes() -> void:
	var Natureza := load("res://game/vida/natureza.gd")
	assert_near(float(Natureza.PEDACO), 64.0, 0.01, "pedaços de 64 m (menos desenhos)")


func test_bichos_longe_nao_sao_desenhados() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	var nat: Node3D = load("res://game/vida/natureza.gd").new()
	raiz.add_child(nat)
	nat.call("montar", "ultra")
	var sem_alcance := 0
	var bichos := 0
	for mi in nat.find_children("*", "MeshInstance3D", true, false):
		bichos += 1
		if (mi as GeometryInstance3D).visibility_range_end <= 0.0:
			sem_alcance += 1
	print("      [bichos] %d peças, %d sem alcance" % [bichos, sem_alcance])
	assert_true(bichos > 20, "tem pássaros e borboletas")
	assert_eq(sem_alcance, 0, "todo bicho tem distância máxima de desenho")
	raiz.free()
