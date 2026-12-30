extends "res://tests/test_case.gd"
## D-264: telas do jogo no estilo do lobby. Configurações numa janela no meio
## (grupos, nome + valor, X e tocar fora fecham), Pausa nova com os números
## desta partida e o Voltar ao lobby com confirmação, escolha de pipa/linha
## nas cores do lobby com o EQUIPAR amarelo.

const Telas := preload("res://game/ui/telas.gd")


func _cena() -> Node:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	return raiz


func test_configuracoes_em_janela_com_grupos() -> void:
	var raiz := _cena()
	var painel: Control = raiz.find_children("Ajustes", "PanelContainer", true, false)[0]
	assert_true(painel.anchor_right == 1.0 and painel.anchor_bottom == 1.0, "ocupa a tela toda (escurece o jogo atrás)")
	for nome in ["Musica", "MusicaPartida", "Vibrar", "ModoPuxar", "LimiteFPS", "Diagnostico", "VoltarLobby"]:   # D-352: sem "ToqueSolta"
		var bs := painel.find_children(nome, "Button", true, false)
		assert_eq(bs.size(), 1, "opção %s" % nome)
		assert_true(bs[0] is Telas.LinhaAjuste, "%s no desenho novo (nome + valor)" % nome)
	assert_eq(painel.find_children("ToqueSolta", "Button", true, false).size(), 0, "D-352: a opção saiu")
	var textos := []
	for l in painel.find_children("*", "Label", true, false):
		textos.append((l as Label).text)
	for grupo in ["CONFIGURAÇÕES", "SOM E VIBRAÇÃO", "CONTROLES", "DESEMPENHO"]:
		assert_true(grupo in textos, "título %s" % grupo)
	# o X fecha
	painel.visible = true
	var x: Button = painel.find_children("Fechar", "Button", true, false)[0]
	x.pressed.emit()
	assert_false(painel.visible, "o X fecha")
	# no lobby não aparece "Voltar ao lobby"
	painel.visible = true
	assert_false((painel.find_children("VoltarLobby", "Button", true, false)[0] as Control).visible, "no lobby não tem Voltar ao lobby")
	painel.visible = false
	raiz.call("_jogar")
	painel.visible = true
	assert_true((painel.find_children("VoltarLobby", "Button", true, false)[0] as Control).visible, "jogando: tem Voltar ao lobby")
	raiz.free()


func test_texto_continua_nome_e_valor() -> void:
	var raiz := _cena()
	var b: Button = raiz.get("_botao_vibrar")
	assert_true(b.text.begins_with("Vibrar ao cruzar: "), "o texto continua \"Nome: valor\" (%s)" % b.text)
	var antes := b.text
	b.pressed.emit()
	assert_true(b.text != antes, "tocar troca o valor")
	b.pressed.emit()
	assert_eq(b.text, antes, "e volta")
	raiz.free()


func test_pausa_com_numeros_da_partida() -> void:
	var raiz := _cena()
	raiz.call("_jogar")
	var est: Dictionary = raiz.get("_estatisticas")
	est["cortes"] = int(est["cortes"]) + 3   # como se cortasse 3 nesta partida
	raiz.call("_pausar")
	assert_true(raiz.get_tree().paused, "pausou")
	var p: Control = raiz.get("_painel_pausa")
	assert_true(p.visible, "a pausa aparece")
	assert_true(p.anchor_right == 1.0 and p.anchor_bottom == 1.0, "tela toda")
	assert_eq(p.get_index(), p.get_parent().get_child_count() - 1, "por cima do HUD")
	var numeros: Dictionary = raiz.get("_pausa_numeros")
	assert_eq((numeros["cortes"] as Label).text, "3", "cortes desta partida")
	assert_eq((numeros["aparadas"] as Label).text, "0")
	assert_true((numeros["tempo"] as Label).text.contains(":"), "tempo em minutos:segundos")
	assert_not_null(p.find_child("Creditos", true, false), "os créditos continuam (CC BY)")
	assert_not_null(p.find_child("Continuar", true, false), "CONTINUAR")
	# Configurações pela pausa
	(p.find_child("AbrirConfiguracoes", true, false) as Button).pressed.emit()
	assert_true((raiz.get("_painel_ajustes") as Control).visible, "abre as configurações")
	# continuar fecha tudo
	(p.find_child("Continuar", true, false) as Button).pressed.emit()
	assert_false(raiz.get_tree().paused, "continua")
	assert_false(p.visible)
	assert_false((raiz.get("_painel_ajustes") as Control).visible, "as configurações fecham junto")
	raiz.free()


func test_pausa_voltar_ao_lobby_pede_confirmacao() -> void:
	var raiz := _cena()
	raiz.call("_jogar")
	raiz.call("_pausar")
	var b: Button = raiz.get("_pausa_sair")
	b.pressed.emit()
	assert_false(bool(raiz.get("_no_lobby")), "um toque não sai")
	assert_true(b.text.contains("de novo"), "pede confirmação")
	b.pressed.emit()
	assert_true(bool(raiz.get("_no_lobby")), "dois toques: lobby")
	assert_false(raiz.get_tree().paused, "sem pausa no lobby")
	raiz.free()


func test_escolha_nas_cores_do_lobby() -> void:
	var raiz := _cena()
	raiz.call("_abrir_pipas")
	var eq: Button = raiz.get("_sel_equipar")
	assert_true(eq is Telas.BotaoAcao, "EQUIPAR amarelo, como o JOGAR")
	assert_eq(eq.text, "EQUIPAR PIPA")
	var consts: Dictionary = raiz.get_script().get_script_constant_map()
	assert_eq(consts["SEL_CIANO"], Telas.AMARELO, "destaque amarelo (era ciano)")
	raiz.free()
