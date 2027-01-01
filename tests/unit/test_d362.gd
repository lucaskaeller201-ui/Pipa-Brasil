extends "res://tests/test_case.gd"
## D-362: preparação para as lojas. Política de privacidade (página e botão
## em Ajustes > Conta), idade só pelo sinal da loja (sem autodeclaração; sem
## ela, modo para todas as idades), versão da loja sem ferramenta de teste e o
## preset do AAB para a Play Store.

const Idade := preload("res://game/main/idade.gd")
const BuildInfo := preload("res://game/main/build_info.gd")


func test_idade_sem_sinal_da_loja_e_modo_para_todos() -> void:
	Idade.definir_pela_loja("desconhecida")
	assert_eq(Idade.faixa(), Idade.DESCONHECIDA, "o jogo não sabe a idade sozinho")
	assert_false(Idade.pode_compra_real(), "sem o sinal da loja: sem compra com dinheiro")
	assert_false(Idade.pode_anuncio(), "e sem anúncio")
	Idade.definir_pela_loja(Idade.ADOLESCENTE)
	assert_false(Idade.pode_compra_real(), "adolescente: sem compra com dinheiro")
	Idade.definir_pela_loja(Idade.ADULTO)
	assert_true(Idade.pode_compra_real(), "adulto confirmado pela loja: pode")
	Idade.definir_pela_loja("qualquer coisa")
	assert_eq(Idade.faixa(), Idade.DESCONHECIDA, "faixa estranha vira desconhecida")
	assert_false(Idade.pode_compra_real())


func test_politica_de_privacidade() -> void:
	var f := FileAccess.open("res://tools/web/privacidade.html", FileAccess.READ)
	assert_not_null(f, "a página da política existe")
	var t := f.get_as_text()
	for frase in ["não pede cadastro", "só no seu aparelho", "ECA Digital", "LGPD", "APAGAR TUDO", "ENVIAR PROBLEMA"]:
		assert_true(t.contains(frase), "a política fala de: %s" % frase)
	var ci := FileAccess.open("res://.github/workflows/ci.yml", FileAccess.READ)
	assert_not_null(ci)
	assert_true(ci.get_as_text().contains("cp tools/web/privacidade.html build/web/privacidade.html"), "vai junto com a página do jogo")


func test_preset_da_loja() -> void:
	assert_false(BuildInfo.versao_da_loja(), "aqui (e no link do iPhone) não é a versão da loja")
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	var achou := ""
	for s in cfg.get_sections():
		if String(cfg.get_value(s, "name", "")) == "Android Loja":
			achou = s
	assert_true(achou != "", "tem o preset Android Loja")
	assert_eq(String(cfg.get_value(achou, "custom_features", "")), "loja", "com a marca loja")
	assert_true(String(cfg.get_value(achou, "exclude_filter", "")).contains("game/lab/*"), "sem o laboratório")
	var op := achou + ".options"
	assert_true(bool(cfg.get_value(op, "gradle_build/use_gradle_build", false)), "build com Gradle")
	assert_eq(int(cfg.get_value(op, "gradle_build/export_format", 0)), 1, "formato AAB")
	var apk := ""
	for s in cfg.get_sections():
		if String(cfg.get_value(s, "name", "")) == "Android":
			apk = s
	assert_eq(int(cfg.get_value(op, "version/code", 0)), int(cfg.get_value(apk + ".options", "version/code", -1)), "mesmo número de versão do APK")
	assert_eq(String(cfg.get_value(op, "package/unique_name", "")), String(cfg.get_value(apk + ".options", "package/unique_name", "?")))


func test_ajustes_conta_tem_privacidade_e_idade() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	var lobby: Control = raiz.get("_lobby")
	assert_not_null(lobby)
	lobby.call("abrir_ajustes", "conta")
	var pag: Control = lobby.get("_pag_ajustes")
	assert_not_null(pag)
	pag.call("trocar_parte", "conta")
	assert_not_null(pag.find_child("Privacidade", true, false), "botão da política de privacidade")
	var tem_idade := false
	for l in pag.find_children("*", "Label", true, false):
		if (l as Label).text == Idade.texto():
			tem_idade = true
	assert_true(tem_idade, "cartão da idade explica o modo para todas as idades")
	pag.call("trocar_parte", "graficos")
	assert_not_null(pag.find_child("Diagnostico", true, false), "fora da loja o diagnóstico continua")
	tree.root.remove_child(raiz)
	raiz.queue_free()
