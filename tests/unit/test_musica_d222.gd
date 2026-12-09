extends "res://tests/test_case.gd"
## D-222: músicas do lobby (ordem sorteada, volume baixo, ajuste salvo, fora do
## pacote da web) e a tela de carregamento ao apertar Jogar.

const Musica := preload("res://game/audio/musica.gd")
const TelaCarregamento := preload("res://game/ui/tela_carregamento.gd")


func test_as_duas_musicas_existem() -> void:
	assert_eq(Musica.FAIXAS.size(), 2, "as duas músicas do Lucas")
	for nome in Musica.FAIXAS:
		assert_true(FileAccess.file_exists("res://" + Musica.PASTA + nome), "arquivo: %s" % nome)
		var s: Variant = load("res://" + Musica.PASTA + nome)
		assert_true(s is AudioStream, "abre como música: %s" % nome)
		assert_true((s as AudioStream).get_length() > 120.0, "música inteira")


func test_ordem_sorteada() -> void:
	# cada abertura sorteia: as duas ordens aparecem, e nenhuma fica de fora
	var primeiras := {}
	for semente in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = semente
		var o := Musica.sortear_ordem(rng)
		assert_eq(o.size(), Musica.FAIXAS.size())
		for nome in Musica.FAIXAS:
			assert_true(o.has(nome))
		primeiras[o[0]] = true
	assert_eq(primeiras.size(), Musica.FAIXAS.size(), "às vezes começa por uma, às vezes pela outra")


func test_volume_baixo_e_ajustavel() -> void:
	var v_padrao := float(Musica.NIVEIS[Musica.NIVEL_PADRAO])
	assert_true(v_padrao > 0.0 and v_padrao <= 0.3, "padrão baixinho (atrás dos sons)")
	assert_eq(float(Musica.NIVEIS[0]), 0.0, "dá para desligar")
	assert_true(float(Musica.NIVEIS.max()) <= 0.5, "nem no máximo fica alta")
	assert_eq(Musica.NIVEIS.size(), Musica.NOMES.size())


func test_musica_toca_no_lobby_e_some_ao_jogar() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	var m: Node = raiz.get("_musica")
	assert_not_null(m, "tem música")
	assert_true(bool(m.get("tocando_no_lobby")), "toca no lobby")
	assert_true(String(m.call("faixa_atual")) != "", "uma das músicas escolhida")
	var painel: Control = raiz.find_children("Ajustes", "PanelContainer", true, false)[0]
	var bs := painel.find_children("Musica", "Button", true, false)
	assert_eq(bs.size(), 1, "volume da música nas configurações (engrenagem)")
	var b: Button = bs[0]
	assert_true(b.text.contains("Média"), "começa em Média")
	b.pressed.emit()
	assert_true(b.text.contains("Alta"), "troca o nível")
	b.pressed.emit()
	assert_true(b.text.contains("Desligada"))
	var f := FileAccess.open("user://preferencias.json", FileAccess.READ)
	if f != null:
		assert_true(f.get_as_text().contains("\"musica\""), "fica salvo")
	b.pressed.emit()
	b.pressed.emit()   # volta para Média
	raiz.call("_jogar")
	assert_false(bool(m.get("tocando_no_lobby")), "na partida a música some")
	assert_false(bool(raiz.get("_no_lobby")), "jogando")
	raiz.free()


func test_musicas_e_telas_fora_do_pacote_da_web() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	for sec in cfg.get_sections():
		if sec.begins_with("preset.") and not sec.ends_with(".options"):
			var exc := String(cfg.get_value(sec, "exclude_filter", ""))
			if String(cfg.get_value(sec, "platform", "")) == "Web":
				assert_true(exc.contains("extras/*"), "a web baixa as músicas à parte")
			else:
				assert_false(exc.contains("extras"), "Android/Windows levam as músicas dentro")
	var ci := FileAccess.get_file_as_string("res://.github/workflows/ci.yml")
	assert_true(ci.contains("extras/musica/*.ogg build/web/extras/musica/"), "o CI põe as músicas ao lado da página")
	assert_true(ci.contains("extras/telas/web/*.jpg build/web/extras/telas/"), "e as imagens de carregamento")


func test_tela_de_carregamento() -> void:
	for nome in TelaCarregamento.IMAGENS:
		assert_true(FileAccess.file_exists("res://" + TelaCarregamento.PASTA + nome), "imagem: %s" % nome)
	assert_true(TelaCarregamento.DICAS.size() >= 8, "várias dicas")
	assert_true(FileAccess.file_exists("res://game/ui/logo_pipa_brasil.png"), "o nome PIPA BRASIL com a coroa (imagem do Lucas)")
	var Logo := load("res://game/ui/logo.gd")
	assert_eq(String(Logo.SLOGAN), "Solte, combata, apare, viva essa emoção!", "o slogan do Lucas")
	var tela: Control = TelaCarregamento.new()
	tree.root.add_child(tela)
	assert_true(String(tela.get("dica")) != "", "sorteou uma dica")
	tela.call("etapa", 0.5, "Esticando a linha...")
	for i in 30:
		tela.call("_process", 1.0 / 60.0)
	var m := float(tela.get("mostrado"))
	assert_true(m > 0.2 and m <= 0.5, "a barra anda, mas não passa do que carregou: %.2f" % m)
	tela.call("etapa", 0.3, "x")
	assert_eq(float(tela.get("alvo")), 0.5, "o progresso não volta")
	tela.call("terminar")
	for i in 60:
		tela.call("_process", 1.0 / 60.0)
	assert_false(bool(tela.call("pronto_para_sumir")), "fica um tempo mínimo para ler a dica")
	for i in 240:
		if not is_instance_valid(tela) or tela.is_queued_for_deletion():
			break
		tela.call("_process", 1.0 / 60.0)
	assert_true(not is_instance_valid(tela) or tela.is_queued_for_deletion(), "some sozinha no fim")
	if is_instance_valid(tela):
		tela.free()


func test_jogar_mostra_a_tela_de_carregamento() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var tela: Variant = raiz.get("_tela_carga")
	assert_true(tela is Control and is_instance_valid(tela), "a tela de carregamento aparece")
	assert_eq(float((tela as Control).get("alvo")), 1.0, "carregou tudo")
	assert_eq((tela as Control).find_children("*", "Control", false, false).size(), 1, "o nome PIPA BRASIL em cima")
	raiz.free()


## D-222: o ícone do jogo (tela de início do celular, app Android e Windows)
## é a arte PIPA BRASIL do Lucas, quadrada.
func test_icone_do_jogo() -> void:
	var caminho := String(ProjectSettings.get_setting("application/config/icon", ""))
	assert_eq(caminho, "res://icon.png", "ícone novo")
	var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
	assert_not_null(img)
	assert_eq(img.get_width(), img.get_height(), "quadrado")
	assert_true(img.get_width() >= 512, "grande o bastante para o celular")
