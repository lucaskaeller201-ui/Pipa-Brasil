extends "res://tests/test_case.gd"
## D-145: os sons existem, os laços sobem e somem pelo volume, e as vozes das
## conversas batem com o índice.

const NOMES := ["ui_toque", "ui_confirmar", "ui_voltar", "ui_jogar", "ui_abrir", "ui_alternar", "vento_loop", "rajada",
	"folhas_loop", "passaro_1", "passaro_2", "passaro_3", "passaro_4", "passo_concreto_1", "passo_grama_1", "passo_telha_1",
	"pulo", "aterrissar", "motor_carro_loop", "motor_moto_loop", "bicicleta_loop", "porta_carro", "pipa_ronco_loop",
	"linha_zunido_loop", "linha_puxando_loop", "lata_girando_loop", "desbicar", "pipa_rajada", "pipa_ar_loop", "linha_corte",
	"lata_chao", "papel_pipa", "tenteio_1", "tenteio_2", "tenteio_3",
	# D-197: a pipa puxada (seda e plástico)
	"puxada_seda_1", "puxada_seda_2", "puxada_seda_3", "puxada_plastico_1", "puxada_plastico_2", "puxada_plastico_3", "catraca_loop"]


func test_todos_os_sons_carregam() -> void:
	var S: GDScript = load("res://game/audio/sons.gd")
	var s: Node = S.new()
	Engine.get_main_loop().root.add_child(s)
	var faltando := 0
	for n in NOMES:
		var st: AudioStream = s.call("som", n)
		if st == null:
			faltando += 1
			print("      [sons] falta %s" % n)
		elif n.ends_with("_loop"):
			assert_true((st as AudioStreamOggVorbis).loop, "%s repete" % n)
	assert_eq(faltando, 0, "todos os sons existem")
	s.queue_free()


func test_laco_liga_e_desliga_pelo_volume() -> void:
	var S: GDScript = load("res://game/audio/sons.gd")
	var s: Node = S.new()
	Engine.get_main_loop().root.add_child(s)
	for i in 60:
		s.call("laco", "x", "vento_loop", 0.5, 1.0, 6.0, 1.0 / 60.0)
	var p: AudioStreamPlayer = s.get("_lacos")["x"]
	assert_true(p.playing and float(p.get_meta("vol")) > 0.4, "subiu e está tocando")
	for i in 240:
		s.call("laco", "x", "vento_loop", 0.0, 1.0, 6.0, 1.0 / 60.0)
	assert_false(p.playing, "sem volume, parou")
	s.queue_free()


func test_vozes_das_conversas() -> void:
	var caminho := "res://assets/sons/vozes/conversas.json"
	if not FileAccess.file_exists(caminho):
		print("      [sons] vozes ainda não geradas (workflow Vozes)")
		return
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	assert_true(dados is Array and (dados as Array).size() >= 6, "várias conversas")
	var ok := 0
	var total := 0
	for conv in dados:
		for f in conv:
			total += 1
			if ResourceLoader.exists("res://assets/sons/vozes/" + String(f["arquivo"])):
				ok += 1
	assert_eq(ok, total, "cada fala tem o seu arquivo")
