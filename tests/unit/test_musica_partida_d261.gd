extends "res://tests/test_case.gd"
## D-261: a música da partida ("Disputa na Laje", composição do projeto):
## laço sem começo nem fim, mais baixa que a do lobby, volume próprio salvo,
## entra devagar quando o jogador entra no mapa e some ao voltar ao lobby.

const Musica := preload("res://game/audio/musica.gd")


func test_arquivo_em_laco() -> void:
	var caminho := "res://" + Musica.PASTA + Musica.FAIXA_PARTIDA
	assert_true(FileAccess.file_exists(caminho), "arquivo da música da partida")
	var s := Musica.faixa_partida()
	assert_true(s is AudioStreamOggVorbis, "abre como música")
	assert_true((s as AudioStreamOggVorbis).loop, "em laço: não acaba nunca")
	var dur := s.get_length()
	print("      [D-261] Disputa na Laje: %.1f s por volta" % dur)
	assert_true(dur > 40.0 and dur < 60.0, "uma volta de uns 46 s")
	assert_true(FileAccess.file_exists("res://tools/musica/disputa_na_laje.py"), "o programa que gera a música fica no projeto")


func test_mais_baixa_que_a_do_lobby() -> void:
	var lobby := float(Musica.NIVEIS[Musica.NIVEL_PADRAO])
	var partida := float(Musica.NIVEIS_PARTIDA[Musica.NIVEL_PARTIDA_PADRAO])
	assert_true(partida > 0.0 and partida < lobby * 0.5, "padrão bem mais baixo que o do lobby (%.2f × %.2f)" % [partida, lobby])
	assert_true(float(Musica.NIVEIS_PARTIDA.max()) < lobby, "nem no máximo passa a do lobby")
	assert_eq(float(Musica.NIVEIS_PARTIDA[0]), 0.0, "dá para desligar")
	assert_eq(Musica.NIVEIS_PARTIDA.size(), Musica.NOMES.size())


func test_web_toca_em_laco_ao_lado_da_pagina() -> void:
	assert_true(Musica.JS_MUSICA.contains("b.loop = true"), "na web, o segundo áudio da página em laço")
	assert_true(Musica.JS_MUSICA.contains("ligarPartida"))
	var ci := FileAccess.get_file_as_string("res://.github/workflows/ci.yml")
	assert_true(ci.contains("extras/musica/*.ogg build/web/extras/musica/"), "o CI leva o arquivo para o lado da página")


func test_entra_no_mapa_e_sai_no_lobby() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	var m: Node = raiz.get("_musica")
	var painel: Control = raiz.find_children("Ajustes", "PanelContainer", true, false)[0]
	var bs := painel.find_children("MusicaPartida", "Button", true, false)
	assert_eq(bs.size(), 1, "volume da música da partida nas configurações")
	var b: Button = bs[0]
	m.set("nivel_partida", Musica.NIVEL_PARTIDA_PADRAO)
	raiz.call("_texto_musica")
	assert_true(b.text.contains("Baixa"), "começa em Baixa (%s)" % b.text)
	b.pressed.emit()
	assert_true(b.text.contains("Média"), "troca o nível")
	var f := FileAccess.open("user://preferencias.json", FileAccess.READ)
	if f != null:
		assert_true(f.get_as_text().contains('"musica_partida"'), "fica salvo")
	for i in 3:
		b.pressed.emit()   # volta para Baixa
	assert_true(b.text.contains("Baixa"))
	# no lobby não toca
	for i in 120:
		m.call("_process", 1.0 / 30.0)
	assert_false(bool(m.call("tocando_partida")), "no lobby, só a música do lobby")
	raiz.call("_jogar")
	m.call("_process", 1.0)
	assert_false(bool(m.call("tocando_partida")), "espera a tela de carregamento")
	for i in 90:
		m.call("_process", 1.0 / 10.0)
	assert_true(bool(m.call("tocando_partida")), "no mapa, a música da partida toca")
	var p: AudioStreamPlayer = m.get("_player_partida")
	assert_true(p.stream != null and p.playing, "tocando")
	assert_true(absf(db_to_linear(p.volume_db) - float(Musica.NIVEIS_PARTIDA[Musica.NIVEL_PARTIDA_PADRAO])) < 0.01, "no volume baixo")
	m.set("tocando_no_lobby", true)
	for i in 40:
		m.call("_process", 1.0 / 10.0)
	assert_false(bool(m.call("tocando_partida")), "de volta ao lobby, ela some")
	assert_false(p.playing)
	raiz.free()
