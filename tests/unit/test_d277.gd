extends "res://tests/test_case.gd"
## D-277: Perfil em janela (boneco 3D de frente, setas, apelido, título,
## ícone, cor, números, SALVAR/CANCELAR) e Ajustes em tela inteira com
## botões de escolha. 10 bonecos (5 pipeiros e 5 pipeiras).

const ARQ := "user://teste_carteira_d277.json"
const PREF := "user://preferencias.json"


func _ler(p: String) -> String:
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""


func _escrever(p: String, t: String) -> void:
	if t == "":
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		return
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(t)
	f.close()


func _cena() -> Node:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	raiz.set("economia", Economia.new(ARQ))
	return raiz


func test_bonecos() -> void:
	var P := preload("res://game/world/pessoa.gd")
	assert_eq(P.BONECOS.size(), 10)
	var nomes := {}
	for b in P.BONECOS:
		assert_true(ResourceLoader.exists(P.PASTA + String(b[0]) + ".glb"), "%s existe" % b[0])
		nomes[String(b[1])] = true
	assert_eq(nomes.size(), 10, "nomes diferentes")
	assert_true(P.veste_time("Male_Adult_01"))
	# D-286: o boneco anime pinta a roupa pela parte do corpo: a pipeira
	# também veste camisa de time (antes o mapa de roupa dela não servia)
	assert_eq(P.veste_time("Female_Adult_01"), P.ANIME, "a pipeira veste time no anime")
	assert_eq(P.nome_do_boneco(11), P.nome_do_boneco(1), "dá a volta")


func test_janela_do_perfil() -> void:
	var pref := _ler(PREF)
	var raiz := _cena()
	var lobby: Control = raiz.get("_lobby")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	(lobby.get("_perfil") as Control).gui_input.emit(ev)
	var j: Control = lobby.get("_pag_perfil")
	assert_true(j.visible, "o cartão abre o Perfil")
	assert_true(bool(raiz.get("perfil_aberto")), "a câmera vai olhar o pipeiro")
	var rb: Rect2 = raiz.get("rect_boneco")
	assert_true(rb.size.x > 100.0 and rb.size.y > 150.0, "o lugar do boneco na tela (%s)" % rb)
	# a câmera fica de frente para o pipeiro
	raiz.call("_posicionar_camera", true)
	var cam: Camera3D = raiz.get("_camera")
	var corpo: Node3D = (raiz.get("_corpos") as Array)[0]
	var para_cam := cam.global_position - corpo.global_position
	para_cam.y = 0.0
	var frente := -corpo.global_basis.z
	frente.y = 0.0
	assert_true(para_cam.normalized().dot(frente.normalized()) > 0.9, "a câmera está na frente dele")
	# setas: troca o boneco na hora; CANCELAR volta
	var antes := int(raiz.get("_meu_boneco"))
	(j.find_child("BonecoProximo", true, false) as Button).pressed.emit()
	assert_eq(int(raiz.get("_meu_boneco")), (antes + 1) % 10)
	var corpo2: Node3D = (raiz.get("_corpos") as Array)[0]
	assert_true(corpo2 != corpo, "corpo novo")
	assert_eq(String(corpo2.get("_nome_modelo")), preload("res://game/world/pessoa.gd").arquivo_do_boneco(antes + 1))
	assert_eq((raiz.get("_corpos") as Array).size(), (raiz.get("modo") as FreeMode).players.size(), "os bots continuam")
	(j.find_child("Cancelar", true, false) as Button).pressed.emit()
	assert_false(j.visible)
	assert_false(bool(raiz.get("perfil_aberto")))
	assert_eq(int(raiz.get("_meu_boneco")), antes, "cancelar volta o boneco")
	# salvar: apelido, boneco, ícone, cor
	lobby.call("abrir_perfil")
	(j.find_child("Apelido", true, false) as LineEdit).text = "  KL do Morro  "
	for k in 5:
		(j.find_child("BonecoProximo", true, false) as Button).pressed.emit()
	(j.find_child("Icone3", true, false) as Button).pressed.emit()
	(j.find_child("Cor4", true, false) as Button).pressed.emit()
	(j.find_child("Salvar", true, false) as Button).pressed.emit()
	assert_eq(String(raiz.get("nome_pipeiro")), "KL do Morro")
	assert_eq(int(raiz.get("_meu_boneco")), (antes + 5) % 10, "pipeira")
	assert_eq(int(raiz.get("meu_icone")), 3)
	assert_eq(int(raiz.get("minha_cor_icone")), 4)
	var txt := _ler(PREF)
	assert_true(txt.contains("\"boneco\":%d" % ((antes + 5) % 10)) and txt.contains("\"icone\":3"), "salvo")
	assert_eq(String((lobby.get("_perfil") as Control).get("nome")), "KL do Morro", "o cartão do lobby mostra o nome")
	# título: só os que você já tem
	var e: Economia = raiz.get("economia")
	e.ganhar_xp(2000)
	lobby.call("abrir_perfil")
	var nv := Economia.nivel_de(e.xp)
	assert_true(nv >= 4)
	(j.find_child("Titulo", true, false) as Button).pressed.emit()
	assert_eq(int(j.get("titulo")), nv - 1, "o título de antes")
	(j.find_child("Salvar", true, false) as Button).pressed.emit()
	assert_eq(String(raiz.call("titulo_atual")), Economia.titulo(nv - 1))
	raiz.set("meu_titulo", 99)
	assert_eq(String(raiz.call("titulo_atual")), Economia.titulo(nv), "título que você não tem não vale")
	raiz.call("_trocar_boneco", 0)
	raiz.call("_definir_nome", "Pipeiro")
	raiz.queue_free()
	_escrever(PREF, pref)


func test_ajustes_com_escolhas() -> void:
	var pref := _ler(PREF)
	var raiz := _cena()
	var lobby: Control = raiz.get("_lobby")
	(lobby.find_child("Configuracoes", true, false) as Button).pressed.emit()
	var aj: Control = lobby.get("_pag_ajustes")
	assert_true(aj.visible, "a engrenagem abre os Ajustes")
	assert_eq(aj.get_index(), lobby.get_child_count() - 1, "por cima de tudo")
	for p in ["jogo", "som", "graficos", "controles", "conta"]:
		aj.call("trocar_parte", p)
		assert_true(aj.find_child("Linhas", true, false).get_child_count() >= 3, p)
	# escolher: amarelo no escolhido e o valor muda
	aj.call("trocar_parte", "som")
	var ef: HBoxContainer = aj.find_child("Efeitos", true, false)
	(ef.get_child(2) as Button).pressed.emit()
	assert_eq(int(raiz.get("_nivel_som")), 2, "BAIXO")
	assert_true(bool(ef.get_child(2).get_meta("escolhido")) and not bool(ef.get_child(0).get_meta("escolhido")))
	(ef.get_child(0) as Button).pressed.emit()
	var vib: HBoxContainer = aj.find_child("Vibrar", true, false)
	var v0 := bool(raiz.get("vibrar"))
	(vib.get_child(1 if v0 else 0) as Button).pressed.emit()
	assert_eq(bool(raiz.get("vibrar")), not v0)
	(vib.get_child(0 if v0 else 1) as Button).pressed.emit()
	aj.call("trocar_parte", "graficos")
	var fps: HBoxContainer = aj.find_child("FPS", true, false)
	var f0 := int(raiz.get("_limite_fps"))
	(fps.get_child(0) as Button).pressed.emit()
	assert_eq(int(raiz.get("_limite_fps")), 30)
	raiz.call("_definir", "fps", f0)
	assert_eq(int(raiz.get("_limite_fps")), f0)
	# sem sensibilidade (D-163)
	aj.call("trocar_parte", "controles")
	assert_null(aj.find_child("Giro", true, false))
	assert_null(aj.find_child("Sensibilidade", true, false))
	# o seu nome pelos Ajustes
	aj.call("trocar_parte", "jogo")
	var nome: LineEdit = aj.find_child("Nome", true, false)
	nome.text_changed.emit("Zezinho")
	assert_eq(String(raiz.get("nome_pipeiro")), "Zezinho")
	raiz.call("_definir_nome", "Pipeiro")
	# VOLTAR fecha
	(aj.find_child("Voltar", true, false) as Button).pressed.emit()
	assert_false(aj.visible)
	raiz.queue_free()
	_escrever(PREF, pref)
