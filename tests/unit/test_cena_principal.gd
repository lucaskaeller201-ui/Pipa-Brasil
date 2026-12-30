extends "res://tests/test_case.gd"

const Estilos := preload("res://game/views/estilos_pipa.gd")
const Bairro := preload("res://game/world/bairro.gd")
## Testes de fumaça: a partida (cena principal) e o laboratório de voo abrem,
## montam o que deveriam e as pipas voam usando o núcleo físico.


func test_laboratorio_abre_e_a_pipa_voa() -> void:
	var cena: PackedScene = load("res://scenes/lab/lab.tscn")
	assert_not_null(cena, "o laboratório precisa carregar")
	if cena == null:
		return

	var raiz := cena.instantiate()
	assert_not_null(raiz, "a cena principal precisa instanciar")
	if raiz == null:
		return

	tree.root.add_child(raiz)  # dispara _ready()
	assert_true(raiz.is_node_ready(), "_ready() precisa ter rodado ao entrar na árvore")
	for nome in ["Ambiente", "Sol", "Chao", "Pipeiro", "Pipa", "Linhas", "Forcas", "Camera", "Interface"]:
		assert_not_null(raiz.get_node_or_null(nome), "faltou o nó %s" % nome)

	raiz.call("avancar", 3.0)
	var world: SimWorld = raiz.get("world")
	assert_not_null(world)
	if world != null:
		assert_true(world.is_finite_state())
		assert_true(world.kite.position.y > 5.0, "depois de 3 s a pipa está no ar (y = %.1f m)" % world.kite.position.y)

	var texto: String = raiz.call("texto_info")
	assert_true(texto.contains("PIPA BRASIL"), "o painel mostra o nome do jogo")
	assert_true(texto.contains("Tensão"), "o painel mostra a tensão da linha")

	# Liga a pipa rival (bot) e o piloto automático: o mundo passa a ter 2 pipeiros.
	raiz.call("_ao_mudar_rival", true)
	raiz.call("_ao_mudar_piloto", true)
	world = raiz.get("world")
	assert_eq(world.flyers.size(), 2, "a rival entra no mundo")
	for i in 120:
		raiz.call("_physics_process", 1.0 / 120.0)
	assert_true(world.is_finite_state())

	raiz.queue_free()


func test_modo_livre_abre_e_as_pipas_voam() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	assert_not_null(cena, "a cena principal precisa carregar")
	if cena == null:
		return
	var raiz := cena.instantiate()
	raiz.set("_automatico", true)  # um bot pilota a sua pipa no teste
	tree.root.add_child(raiz)
	for nome in ["Linhas", "Camera", "Interface"]:
		assert_not_null(raiz.get_node_or_null(nome), "faltou o nó %s" % nome)
	assert_not_null(raiz.find_child("Sobreposicao", true, false), "faltou a sobreposição (carretilha e setas)")
	var modo: FreeMode = raiz.get("modo")
	assert_not_null(modo)
	assert_eq(modo.players.size(), 10, "você e 9 bots (D-124)")
	var alto := {}
	for k in 20:
		raiz.call("avancar", 1.0)
		for p in modo.players:
			var f: Flyer = p["flyer"]
			# D-196: alguns bots soltam do chão (rua/areia): conta a altura acima do pipeiro
			alto[p["name"]] = maxf(float(alto.get(p["name"], 0.0)), f.kite.position.y - (p["base"] as Vector3).y)
	for nome in alto:
		assert_true(float(alto[nome]) > 9.0, "%s subiu a pipa (máx %.1f m acima dele)" % [nome, alto[nome]])
	assert_true(modo.world.is_finite_state())
	raiz.call("_process", 0.016)
	raiz.queue_free()


## Gesto de puxar: dedo na tela deslizando para baixo vira puxada (não descarrega).
func test_deslizar_para_baixo_puxa() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	var modo: FreeMode = raiz.get("modo")
	assert_true(modo.you_on_hand, "o jogo começa com a pipa na mão (D-037)")
	assert_null(modo.you(), "nenhuma pipa sua no alto antes de escolher")
	raiz.call("_process", 1.0 / 60.0)   # a tela sem pipa no alto não quebra
	raiz.call("_jogar")   # sai da página inicial (D-063)
	raiz.call("_colocar_no_alto")
	raiz.call("avancar", 3.0)
	var eu := modo.you()
	assert_not_null(eu, "colocou a pipa no alto")
	raiz.set("puxar_com_botao", false)   # D-235: o jeito de deslizar continua (Configurações)
	var toque := InputEventScreenTouch.new()
	toque.index = 0
	toque.position = Vector2(640, 300)
	toque.pressed = true
	raiz.call("_input", toque)
	# dedo parado um tempo (como quem encosta antes de puxar)
	var dedos: Dictionary = raiz.get("_dedos")
	(dedos[0] as Dictionary)["t0"] = float((dedos[0] as Dictionary)["t0"]) - 1.0
	var maior := 0.0
	for k in 6:
		var arrasto := InputEventScreenDrag.new()
		arrasto.index = 0
		arrasto.position = Vector2(640, 300 + 25 * (k + 1))
		arrasto.relative = Vector2(0, 25)
		raiz.call("_input", arrasto)
		raiz.call("_process", 1.0 / 60.0)
		raiz.call("_physics_process", 1.0 / 120.0)
		maior = maxf(maior, eu.input.haul_speed)
	print("      [gesto] puxada pelo deslizar: %.1f m/s" % maior)
	assert_true(maior > 2.0, "deslizar para baixo puxa (%.1f m/s)" % maior)
	# parou o dedo depois de puxar: segura, não descarrega
	raiz.call("_process", 1.0 / 60.0)
	raiz.call("_physics_process", 1.0 / 120.0)
	assert_true(eu.input.haul_speed >= 0.0, "dedo de puxar parado não descarrega")
	raiz.queue_free()


## D-070: duplo = dois toques com menos de 0,3 s, com o bico em qualquer
## posição (sem as travas de pausa e de 20°); segurar parado 1 s = puxão.
func test_toque_duplo_livre_e_puxao_segurando() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")   # sai da página inicial (D-063)
	raiz.call("_colocar_no_alto")
	raiz.call("avancar", 3.0)
	var t := 100.0
	raiz.set("_duplo_t", -99.0)
	raiz.set("_ultimo_duplo", false)
	var modo: FreeMode = raiz.get("modo")
	print("      [duplo] bico em %.0f°" % modo.you().nose_angle_deg())
	# D-073: "um toque... e dois rápidos" (o jeito do Lucas), com o bico para cima
	raiz.set("_penultimo_toque", t - 0.85)
	raiz.set("_ultimo_toque", t - 0.25)
	assert_true(bool(raiz.call("_eh_toque_duplo", t)), "toque, pausa, dois rápidos (0,25 s) = duplo, com o bico para cima")
	raiz.set("_penultimo_toque", t - 0.5)
	raiz.set("_ultimo_toque", t - 0.12)
	assert_true(bool(raiz.call("_eh_toque_duplo", t)), "toque e logo dois bem rápidos = duplo")
	# tentear num ritmo constante, mesmo rápido, é tenteio
	raiz.set("_penultimo_toque", t - 0.5)
	raiz.set("_ultimo_toque", t - 0.25)
	assert_false(bool(raiz.call("_eh_toque_duplo", t)), "ritmo constante (0,25 s) = tenteio")
	raiz.set("_penultimo_toque", t - 2.0)
	raiz.set("_ultimo_toque", t - 0.45)
	assert_false(bool(raiz.call("_eh_toque_duplo", t)), "toques separados = tenteio")
	raiz.set("_ultimo_toque", t - 0.1)
	raiz.set("_ultimo_duplo", true)
	assert_false(bool(raiz.call("_eh_toque_duplo", t)), "o toque depois de um duplo começa de novo")
	# puxão: segurar o dedo parado
	var eu: Flyer = modo.you()
	raiz.call("_toque", 0, Vector2(900, 400), true)
	var dedos: Dictionary = raiz.get("_dedos")
	dedos[0]["t0"] = float(dedos[0]["t0"]) - 0.5
	raiz.call("_ver_toque_pendente")
	assert_eq(int(raiz.get("_puxoes")), 0, "meio segundo ainda não é puxão")
	var linha0 := eu.line_length()
	var tensao0 := eu.tension
	dedos[0]["t0"] = float(dedos[0]["t0"]) - 0.6
	raiz.call("_ver_toque_pendente")
	raiz.call("_ver_toque_pendente")
	assert_eq(int(raiz.get("_puxoes")), 1, "1 s parado = um puxão (só um por dedo)")
	var maior := tensao0
	for k in 40:
		raiz.call("_physics_process", 1.0 / 120.0)
		maior = maxf(maior, eu.tension)
	print("      [puxão] tensão %.1f → pico %.1f N; recolheu %.2f m" % [tensao0, maior, linha0 - eu.line_length()])
	assert_true(maior > tensao0 * 1.3, "o puxão dá um tranco na linha")
	assert_true(linha0 - eu.line_length() > 0.8, "e recolhe linha")
	raiz.call("_toque", 0, Vector2(900, 400), false)
	raiz.queue_free()



## D-063: o jogo abre na página inicial; trocar mapa e hora remonta o cenário.
func test_pagina_inicial_mapa_e_hora() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	assert_true(bool(raiz.get("_no_lobby")), "abre na página inicial")
	var lobby: Control = raiz.get("_lobby")
	assert_true(lobby.visible)
	var mapa_antes := String(raiz.get("_mapa"))
	raiz.call("_trocar_mapa")
	assert_true(String(raiz.get("_mapa")) != mapa_antes, "trocou o mapa")
	# D-150: três mapas (bairro, praia, morro): dá a volta e chega no primeiro
	for k in Bairro.MAPAS.size() - 1:
		raiz.call("_trocar_mapa")
	assert_eq(String(raiz.get("_mapa")), mapa_antes, "volta ao primeiro mapa")
	for k in 3:
		raiz.call("_trocar_hora")
	# D-066: começa em ULTRA (antisserrilhado ligado) e troca de qualidade
	assert_eq(String(raiz.get("_graficos")), "ultra")
	assert_eq(raiz.get_viewport().msaa_3d, Viewport.MSAA_4X, "ULTRA liga o antisserrilhado")
	for k in 4:
		raiz.call("_trocar_graficos")
	assert_eq(String(raiz.get("_graficos")), "ultra", "volta ao ULTRA (D-169: 4 opções com o Clássico)")
	raiz.set("_mapa", "praia")
	raiz.call("_montar_cenario")
	var cenario: Node3D = raiz.get("_cenario")
	assert_not_null(cenario.get_node_or_null("Mar"), "a praia tem mar")
	raiz.call("_process", 1.0 / 60.0)
	raiz.call("_jogar")
	assert_false(lobby.visible, "JOGAR fecha a página inicial")
	raiz.call("_process", 1.0 / 60.0)
	raiz.queue_free()



## D-064: COLOCAR NO ALTO abre a escolha da pipa e depois da linha.
## D-273: a escolha mostra só o que está na mochila; aqui tudo é seu.
func _tudo_na_mochila(raiz: Node) -> void:
	var eco := Economia.new("user://teste_cena_mochila.json")
	for i in Estilos.ESTILOS.size():
		eco.pipas[i] = true
	for k in Estilos.LINHAS.size():
		eco.linhas[k] = true
		eco.estoque[k] = 1000   # D-274: um rolo de cada
	raiz.set("economia", eco)


## D-353: Colocar no Alto sobe a pipa equipada, sem abrir a escolha.
func test_colocar_no_alto_sobe_a_equipada_sem_mochila() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	_tudo_na_mochila(raiz)
	var eco: Economia = raiz.get("economia")
	eco.carregar_linha(4)
	modo.you_style = 7
	var selecao: Control = raiz.get("_selecao")
	var botao: Button = raiz.get("_botao_alto")
	botao.pressed.emit()
	assert_true(not selecao.visible, "não abriu a escolha de pipa")
	assert_eq(int(raiz.get("_lanc_fase")), 1, "começou a colocar no alto direto")
	assert_eq(modo.you_style, 7, "sobe a equipada")
	assert_eq(modo.you_line, 4, "com a linha da carretilha")
	tree.root.remove_child(raiz)
	raiz.queue_free()
	# sem linha na carretilha: aí sim abre a escolha
	var raiz2 := cena.instantiate()
	tree.root.add_child(raiz2)
	raiz2.call("_jogar")
	_tudo_na_mochila(raiz2)
	var eco2: Economia = raiz2.get("economia")
	eco2.carretel_tipo = -1
	eco2.carretel_jd = 0.0
	(raiz2.get("_botao_alto") as Button).pressed.emit()
	assert_true((raiz2.get("_selecao") as Control).visible, "carretilha vazia: abre a escolha")
	raiz2.call("_fechar_selecao")   # a tela de escolha aberta pegaria o dedo dos próximos testes
	tree.root.remove_child(raiz2)
	raiz2.queue_free()


func test_escolher_pipa_e_linha() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	assert_true(modo.you_on_hand)
	_tudo_na_mochila(raiz)
	raiz.call("_abrir_pipas")
	var grade: GridContainer = raiz.get("_sel_grade")
	assert_eq(grade.get_child_count(), Estilos.ESTILOS.size() + 1, "um cartão por pipa (D-273: + o da loja)")
	raiz.call("_escolheu_pipa", 13)
	assert_eq(grade.get_child_count() > 0, true)
	raiz.call("_process", 1.0 / 60.0)
	raiz.call("_escolheu_linha", 3)
	# D-078: escolher a linha começa a largada animada (amarra, vai, larga)
	assert_eq(int(raiz.get("_lanc_fase")), 1, "começou a colocar no alto")
	assert_eq(modo.you_style, 13)
	assert_eq(modo.you_line, 3)
	raiz.queue_free()



## D-077: com a pipa na mão, arrastar o dedo gira a câmera (olhar em volta),
## e a câmera fica atrás do pipeiro (não olhando para o céu vazio).
func test_pipa_na_mao_olha_em_volta() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	assert_true(modo.you_on_hand, "começa com a pipa na mão")
	raiz.call("_posicionar_camera", true)
	var cam: Camera3D = raiz.get("_camera")
	var base: Vector3 = modo.players[0]["base"]
	assert_true(cam.global_position.distance_to(base) < 8.0, "câmera perto do pipeiro")
	var antes := -cam.global_transform.basis.z
	raiz.call("_toque", 0, Vector2(600, 400), true)
	for k in 20:
		raiz.call("_arrasto", 0, Vector2(600 + 15 * k, 400), Vector2(15, 0))
	raiz.call("_toque", 0, Vector2(900, 400), false)
	raiz.call("_posicionar_camera", true)
	var depois := -cam.global_transform.basis.z
	var giro := rad_to_deg(Vector2(antes.x, antes.z).angle_to(Vector2(depois.x, depois.z)))
	print("      [olhar em volta] arrastando 300 px a câmera girou %.0f°" % giro)
	assert_true(absf(giro) > 40.0, "arrastar gira a câmera")
	# D-096: arrastar para cima olha para cima
	var pitch0: float = raiz.get("_olhar_pitch")
	raiz.call("_toque", 0, Vector2(600, 500), true)
	for k in 10:
		raiz.call("_arrasto", 0, Vector2(600, 500 - 15 * k), Vector2(0, -15))
	raiz.call("_toque", 0, Vector2(600, 350), false)
	assert_true(float(raiz.get("_olhar_pitch")) > pitch0 + 10.0, "arrastar para cima olha para cima")
	raiz.queue_free()


## D-078: colocar no alto com animação: amarra, vai à beira, larga e sobe
## pela física; só depois o controle é do jogador. E a lista rola com o dedo.
func test_colocar_no_alto_animado_e_lista_rola() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	# lista de pipas: arrastar rola e não escolhe
	raiz.call("_abrir_pipas")
	var rol: ScrollContainer = raiz.get("_sel_rolagem")
	# (sem desenhar quadros no teste, a barra não sabe o tamanho da lista)
	rol.get_v_scroll_bar().max_value = 5000.0
	rol.get_v_scroll_bar().page = 500.0
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	toque.position = Vector2(640, 600)
	raiz.call("_input", toque)
	for k in 10:
		var arr := InputEventScreenDrag.new()
		arr.position = Vector2(640, 600 - 30 * (k + 1))
		arr.relative = Vector2(0, -30)
		raiz.call("_input", arr)
	print("      [lista] rolou para %d px" % rol.scroll_vertical)
	assert_true(rol.scroll_vertical > 100, "arrastar o dedo rola a lista")
	var antes := modo.you_style
	raiz.call("_escolheu_pipa", 7)
	assert_eq(modo.you_style, antes, "soltar depois de rolar não escolhe")
	raiz.set("_rolou", false)
	(raiz.get("_selecao") as Control).visible = false
	# largada animada
	raiz.call("_colocar_no_alto_animado")
	assert_eq(int(raiz.get("_lanc_fase")), 1, "começa amarrando")
	assert_not_null(raiz.get("_pipa_mao"), "a pipa aparece na mão")
	var t := 0.0
	var largou_em := -1.0
	while int(raiz.get("_lanc_fase")) != 0 and t < 40.0:
		raiz.call("_physics_process", 1.0 / 60.0)
		t += 1.0 / 60.0
		if largou_em < 0.0 and int(raiz.get("_lanc_fase")) == 4:
			largou_em = t
			# D-176: a pipa sai da mão (o desenho começa na mão, a física a ~5 m)
			raiz.call("_process", 1.0 / 60.0)
			var vf: Node3D = (raiz.get("_vistas") as Dictionary).get(modo.you())
			var de: Transform3D = raiz.get("_saida_de")
			if vf != null:
				print("      [saída da mão] desenho a %.2f m da mão; física a %.1f m" % [vf.global_position.distance_to(de.origin), modo.you().kite.position.distance_to(de.origin)])
				assert_true(vf.global_position.distance_to(de.origin) < 0.8, "a pipa sai da mão")
	var eu: Flyer = modo.you()
	print("      [colocar no alto] largou em %.1f s, no alto em %.1f s, linha %.1f m, motivo '%s'" % [largou_em, t, eu.line_length() if eu != null else -1.0, modo.subir_motivo])
	# D-196: não anda mais até a beira: amarra e joga (rápido, mas não instantâneo)
	assert_true(largou_em > 1.2 and largou_em < 2.2, "antes de largar: pega, dá o nó e joga para o alto (D-202) (%.1f s)" % largou_em)
	assert_eq(int(raiz.get("_lanc_fase")), 0, "terminou")
	assert_false(modo.you_on_hand, "a pipa ficou no alto")
	assert_true(eu.line_length() > 9.0, "com linha dada")
	raiz.queue_free()


## D-080: soltar o dedo em cima de um botão não deixa "dedo fantasma"
## (antes ele ficava na lista e puxava linha / dava puxão sozinho).
func test_soltar_em_cima_de_botao_nao_deixa_dedo_fantasma() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	raiz.call("_colocar_no_alto")
	raiz.call("avancar", 2.0)
	raiz.call("_toque", 0, Vector2(640, 400), true)
	var dedos: Dictionary = raiz.get("_dedos")
	assert_eq(dedos.size(), 1)
	# solta num canto onde há botão (Câmera/Ajustes ficam no canto de cima)
	var botao: Control = null
	for b in raiz.get_tree().get_nodes_in_group("botao_livre"):
		if (b as Control).visible and (b as Control).get_global_rect().size.x > 10.0:
			botao = b
			break
	var onde := botao.get_global_rect().get_center() if botao != null else Vector2(1240, 30)
	raiz.call("_toque", 0, onde, false)
	assert_eq(dedos.size(), 0, "o dedo saiu da lista")
	raiz.queue_free()


## D-120: tela de escolha nova. Tocar no cartão só marca (prévia grande);
## EQUIPAR PIPA / EQUIPAR LINHA confirmam, com a mesma lógica de antes.
## Todas as pipas e linhas abrem a prévia sem erro.
func test_tela_de_escolha_marca_e_equipa() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	_tudo_na_mochila(raiz)
	raiz.call("_abrir_pipas")
	var antes := modo.you_style
	for i in Estilos.ESTILOS.size():
		raiz.call("_marcar", i)
		assert_eq(int(raiz.get("_sel_marcada")), i)
	assert_eq(modo.you_style, antes, "marcar não equipa")
	raiz.call("_marcar", 0)   # D-183: numa pipa que é sua o botão diz EQUIPAR (trancada: COMPRAR)
	assert_eq((raiz.get("_sel_equipar") as Button).text, "EQUIPAR PIPA")
	raiz.call("_marcar", 9)
	raiz.call("_equipar")
	assert_eq(modo.you_style, 9, "EQUIPAR PIPA equipa a marcada")
	assert_eq((raiz.get("_sel_equipar") as Button).text, "EQUIPAR LINHA")
	assert_eq((raiz.get("_sel_grade") as GridContainer).get_child_count(), Estilos.LINHAS.size() + 1, "um cartão por linha (D-273: + o da loja)")
	for i in Estilos.LINHAS.size():
		raiz.call("_marcar", i)
	# voltar da linha volta para a pipa
	raiz.call("_voltar_selecao")
	assert_eq((raiz.get("_sel_equipar") as Button).text, "EQUIPAR PIPA")
	raiz.call("_equipar")
	raiz.call("_marcar", 4)
	raiz.call("_equipar")
	assert_eq(modo.you_line, 4, "EQUIPAR LINHA equipa a marcada")
	assert_eq(int(raiz.get("_lanc_fase")), 1, "e começa a colocar no alto")
	raiz.queue_free()


## D-121: com a pipa no alto o joystick, o pulo e o mini mapa somem; com a
## pipa na mão, voltam.
func test_joystick_some_com_a_pipa_no_alto() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	assert_true(modo.you_on_hand)
	assert_true(bool(raiz.call("_pode_andar")), "pipa na mão: anda")
	modo.launch_you(5, 2, true)
	assert_false(bool(raiz.call("_pode_andar")), "pipa no alto: não anda")
	raiz.call("_process", 1.0 / 60.0)
	assert_false((raiz.get("_botao_pular") as Button).visible, "pulo some")
	# tocar no canto esquerdo não abre o joystick
	raiz.call("_toque", 5, Vector2(100, 500), true)
	assert_false(bool((raiz.get("_joy") as Object).get("ativo")), "joystick não aparece")
	raiz.call("_toque", 5, Vector2(100, 500), false)
	raiz.queue_free()


## D-123: guardar a pipa recolhida: na laje, o pipeiro vai até o canto e põe
## a pipa no piso da laje (dentro dela, sem flutuar), com a rabiola
## continuando; na rua, a pipa vai para as costas (sem canto de laje).
func _guardar_em(base: Vector3, na_laje := false) -> Node:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	if na_laje:
		# D-155: a laje do mapa que carregou (o mapa salvo pode ser o morro)
		base = (Bairro.LAJES[0] as Vector3) + Vector3(-2.5, Bairro.ALTURA_LAJE, 1.5)
	var modo: FreeMode = raiz.get("modo")
	modo.launch_you(5, 2, true)
	modo.players[0]["base"] = base
	modo.you().pilot.base = base
	for i in 3:
		raiz.call("_process", 1.0 / 60.0)
	modo.call("_recolher")
	var t := 0.0
	raiz.call("_process", 1.0 / 60.0)
	while t < 20.0 and (bool(raiz.call("_guardar_ativo")) or not (raiz.get("_guardar_fila") as Array).is_empty()):
		raiz.call("_process", 1.0 / 30.0)
		t += 1.0 / 30.0
	print("      [guardar] em %s: %.1f s" % [base, t])
	raiz.set_meta("t_guardar", t)
	return raiz


func test_guardar_na_laje_vai_ao_canto_e_poe_no_piso() -> void:
	var raiz := _guardar_em(Vector3.ZERO, true)
	var laje: Vector3 = Bairro.LAJES[0]
	var pilha: Array = raiz.get("_pilha")
	assert_eq(pilha.size(), 1, "uma pipa no canto")
	var v: Node3D = pilha[0]["v"]
	var p := v.global_position
	print("      [guardar] pipa no canto em %s" % p)
	assert_true(absf(p.x - laje.x) < 3.8 and absf(p.z - laje.z) < 3.8, "dentro da laje")
	assert_near(p.y, laje.y + Bairro.ALTURA_LAJE + 0.04, 0.12, "no piso (sem flutuar)")
	var modo: FreeMode = raiz.get("modo")
	var eu: Vector3 = modo.players[0]["base"]
	assert_true(Vector2(eu.x - p.x, eu.z - p.z).length() < 1.6, "o pipeiro foi até o canto")
	var rab: Dictionary = pilha[0]["rab"]
	if not rab.is_empty():
		# D-140: a rabiola foi enrolada na pipa (toda em volta dela)
		assert_true(bool(rab.get("enrolada", false)), "rabiola enrolada antes de guardar")
		for q in (rab["p"] as PackedVector3Array):
			assert_true(q.y > laje.y + Bairro.ALTURA_LAJE - 0.05, "a rabiola fica no piso")
			assert_true(q.distance_to(p) < 0.8, "a rabiola está enrolada na pipa")
	assert_eq((raiz.get("_costas") as Array).size(), 0)
	raiz.queue_free()


func test_guardar_na_rua_vai_para_as_costas() -> void:
	var raiz := _guardar_em(Vector3(2.0, 0.0, 30.0))
	# D-155: animações mais ágeis (trazer, desamarrar, enrolar, guardar): eram 7 s
	assert_true(float(raiz.get_meta("t_guardar")) < 5.6, "guardar sem demora")
	assert_eq((raiz.get("_pilha") as Array).size(), 0, "na rua não usa o canto da laje")
	var costas: Array = raiz.get("_costas")
	assert_eq(costas.size(), 1, "foi para as costas")
	var modo: FreeMode = raiz.get("modo")
	var eu: Vector3 = modo.players[0]["base"]
	assert_true((costas[0] as Node3D).global_position.distance_to(eu + Vector3(0, 1.2, 0)) < 0.8, "presa nas costas")
	raiz.queue_free()


## D-152: enrolando a rabiola (pipa nas mãos) o dedo arrastado gira a tela,
## e soltar o dedo não vira tenteio.
func test_gira_a_tela_enrolando_a_rabiola() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	modo.launch_you(5, 2, true)
	for i in 3:
		raiz.call("_process", 1.0 / 60.0)
	modo.call("_recolher")
	var t := 0.0
	raiz.call("_process", 1.0 / 60.0)
	while t < 20.0 and not bool(raiz.call("_andar_guardando")):
		raiz.call("_process", 1.0 / 30.0)
		t += 1.0 / 30.0
	assert_true(bool(raiz.call("_andar_guardando")), "chegou na hora de enrolar/tirar a linha")
	var yaw0: float = raiz.get("_olhar_yaw")
	var tela := Vector2(900.0, 300.0)
	raiz.call("_toque", 7, tela, true)
	for k in 10:
		raiz.call("_arrasto", 7, tela + Vector2(-20.0 * (k + 1), 0.0), Vector2(-20.0, 0.0))
	raiz.call("_toque", 7, tela + Vector2(-200.0, 0.0), false)
	var yaw1: float = raiz.get("_olhar_yaw")
	print("      [guardar] tela girou %.0f°" % (yaw1 - yaw0))
	assert_true(absf(yaw1 - yaw0) > 20.0, "arrastar o dedo gira a tela")
	raiz.queue_free()


## D-154: o botão dos olhos dá zoom 2x, 4x e volta ao normal (a abertura da
## câmera diminui pela tangente: 2x mostra metade da altura da imagem).
func test_zoom_dos_olhos() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	assert_not_null(raiz.find_child("Zoom", true, false), "tem o botão do zoom")
	var cam: Camera3D = raiz.get("_camera")
	raiz.call("_posicionar_camera", true)
	var normal := cam.fov
	var esperado := {}
	for z in [2.0, 4.0]:
		raiz.call("trocar_zoom")
		raiz.call("_posicionar_camera", true)
		normal = raiz.get("_fov_sem_zoom")   # a abertura do modo (ela também se ajeita sozinha)
		var tan_z := tan(deg_to_rad(cam.fov * 0.5))
		var tan_n := tan(deg_to_rad(normal * 0.5))
		print("      [zoom] %dx: %.1f° (normal %.1f°)" % [int(z), cam.fov, normal])
		assert_near(tan_n / tan_z, z, 0.15, "zoom %dx" % int(z))
	raiz.call("trocar_zoom")
	raiz.call("_posicionar_camera", true)
	assert_near(cam.fov, float(raiz.get("_fov_sem_zoom")), 0.01, "volta ao normal")
	raiz.queue_free()


## D-157: as configurações (giro, puxada, tenteio, toque) ficam salvas: mudou,
## fechou e abriu de novo, continuam como deixou (antes voltavam ao padrão).
## E o botão do laboratório de voo saiu (tudo fica em Configurações).
## D-161: nas configurações tem "Voltar ao lobby"; o primeiro toque só pede
## confirmação, o segundo volta ao lobby.
func test_configuracoes_voltam_ao_lobby() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	assert_false(bool(raiz.get("_no_lobby")), "jogando")
	var painel: Control = raiz.find_children("Ajustes", "PanelContainer", true, false)[0]
	var bs := painel.find_children("VoltarLobby", "Button", true, false)
	assert_eq(bs.size(), 1, "botão nas configurações")
	var b: Button = bs[0]
	painel.visible = true
	b.pressed.emit()
	assert_false(bool(raiz.get("_no_lobby")), "um toque só não sai")
	assert_true(b.text.contains("de novo"), "pede confirmação")
	b.pressed.emit()
	assert_true(bool(raiz.get("_no_lobby")), "dois toques: volta ao lobby")
	assert_true((raiz.get("_lobby") as Control).visible, "lobby aparece")
	assert_false(painel.visible, "configurações fecham")
	raiz.free()


func test_configuracoes_fixas_para_todos() -> void:
	# D-163: giro, puxada, tenteio e toque são fixos (os do print do Lucas),
	# mesmo que o arquivo salvo de uma versão antiga tenha outros valores
	var arq := "user://preferencias.json"
	var antes := FileAccess.get_file_as_string(arq) if FileAccess.file_exists(arq) else ""
	var f0 := FileAccess.open(arq, FileAccess.WRITE)
	f0.store_string(JSON.stringify({"ajustes": {"giro": 520.0, "puxada": 8.5, "balanco": 55.0, "toque": 70.0}}))
	f0.close()
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	assert_eq(float(raiz.get("velocidade_giro_mandando_linha")), 360.0, "giro fixo")
	assert_eq(float(raiz.get("forca_puxada")), 6.0, "puxada fixa")
	assert_eq(float(raiz.get("balanco_tenteio")), 30.0, "tenteio fixo")
	assert_eq(float(raiz.get("graus_por_toque")), 45.0, "toque fixo")
	assert_eq(float((raiz.get("modo") as FreeMode).your_spin_rate), 360.0, "e aplicado na pipa")
	var painel: Control = raiz.find_children("Ajustes", "PanelContainer", true, false)[0]
	assert_eq(painel.find_children("*", "HSlider", true, false).size(), 0, "sem controles para mudar")
	assert_eq(painel.find_children("VoltarLobby", "Button", true, false).size(), 1, "o painel continua com Voltar ao lobby")
	var tem_lab := false
	for b in raiz.find_children("*", "Button", true, false):
		if b.get("icone_nome") == "lab" or String(b.get("text")).contains("Laboratório"):
			tem_lab = true
	assert_false(tem_lab, "sem botão do laboratório de voo")
	raiz.free()
	if antes != "":
		var f := FileAccess.open(arq, FileAccess.WRITE)
		f.store_string(antes)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))


func test_equipamento_salvo_e_migracao() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	var arq := "user://preferencias.json"
	var antes := FileAccess.get_file_as_string(arq) if FileAccess.file_exists(arq) else ""
	var modo: FreeMode = raiz.get("modo")
	var f := FileAccess.open(arq, FileAccess.WRITE)
	f.store_string('{"mapa": "bairro", "hora": "por_do_sol", "graficos": "ultra"}')
	f.close()
	var linha0 := modo.you_line
	raiz.call("_carregar_preferencias")
	assert_eq(modo.you_line, linha0, "arquivo antigo: fica como estava")
	modo.you_style = 9
	modo.you_line = 16
	raiz.call("_salvar_preferencias")
	modo.you_style = 0
	modo.you_line = 0
	raiz.call("_carregar_preferencias")
	assert_eq(modo.you_style, 9, "pipa guardada")
	assert_eq(modo.you_line, 16, "linha guardada (nova, de 3 cores)")
	f = FileAccess.open(arq, FileAccess.WRITE)
	f.store_string('{"pipa": 999, "linha": -3}')
	f.close()
	raiz.call("_carregar_preferencias")
	assert_eq(modo.you_line, 16, "índice inválido ignorado")
	f = FileAccess.open(arq, FileAccess.WRITE)
	f.store_string(antes)
	f.close()
	raiz.queue_free()


## D-133: segurando a linha de uma avoada no alto aparece AMARRAR NA MINHA
## LINHA; o nó leva uns segundos (animação) e no fim ela é a sua pipa.
func test_amarrar_avoada_na_sua_linha() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	raiz.call("_process", 1.0 / 60.0)
	assert_false((raiz.get("_botao_amarrar") as Button).visible, "sem linha na mão, não aparece")
	# um bot perde a pipa e a ponta da linha dela passa pela sua mão
	# (espera o bot pôr a pipa no alto: no começo ele ainda está na largada)
	var espera := 0
	while modo.players[1]["flyer"] == null and espera < 3600:
		modo.update(1.0 / 60.0)
		espera += 1
	var av: Flyer = modo.players[1]["flyer"]
	assert_not_null(av, "o bot pôs a pipa no alto")
	if av == null:
		raiz.queue_free()
		return
	av.cut_line(1)
	av.tag = -1
	modo.players[1]["flyer"] = null
	modo.players[1]["respawn"] = 99.0
	var mao: Vector3 = av.trailing_line.pos[0]
	modo.players[0]["base"] = mao - Vector3(0.0, 1.15, 0.0)
	assert_eq(modo.xepar(mao), "segurou")
	raiz.call("_process", 1.0 / 60.0)
	assert_true((raiz.get("_botao_amarrar") as Button).visible, "segurando a linha: aparece")
	raiz.call("_amarrar_avoada")
	var t := 0.0
	while t < 6.0 and not (modo.linha_na_mao as Dictionary).is_empty():
		raiz.call("_process", 1.0 / 30.0)
		t += 1.0 / 30.0
	print("      [nó] amarrou em %.1f s" % t)
	assert_true(t > 2.0, "teve a animação do nó")
	assert_true(modo.you() == av, "a avoada é a sua pipa, na sua linha")
	raiz.queue_free()
