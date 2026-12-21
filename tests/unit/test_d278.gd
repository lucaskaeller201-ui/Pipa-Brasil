extends "res://tests/test_case.gd"
## D-278: paleta própria (verde-petróleo, laranja-pipa, turquesa) e a
## Mochila/Loja com EQUIPADO à esquerda e cartões com o próprio botão.

const Vitrine := preload("res://game/ui/vitrine.gd")
const E := preload("res://game/ui/estilo_liso.gd")
const ARQ := "user://teste_carteira_d278.json"


func test_paleta_propria() -> void:
	# nada do azul-marinho com amarelo. D-292: o painel virou grafite escuro
	# (o Lucas pediu a tela inicial no jeito dos jogos de ação); o destaque
	# continua laranja
	assert_true(E.FUNDO.get_luminance() < 0.08 and absf(E.FUNDO.r - E.FUNDO.g) < 0.03, "painel grafite escuro")
	assert_true(E.ACENTO.r > 0.9 and E.ACENTO.g < 0.55 and E.ACENTO.b < 0.3, "destaque laranja")
	var b := E.botao("X", true)
	var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
	assert_eq(sb.bg_color, E.ACENTO)
	assert_true(sb.corner_radius_top_left >= 16, "bem arredondado")
	assert_true(sb.border_width_bottom >= 4, "D-282: botão em relevo (beirada embaixo)")


func test_mochila_e_loja_com_equipado_e_cartoes() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var eco := Economia.new(ARQ)
	raiz.set("economia", eco)
	var modo: FreeMode = raiz.get("modo")
	var estilo_antes := modo.you_style
	var loja: Control = Vitrine.new(raiz, true)
	var mochila: Control = Vitrine.new(raiz, false)
	raiz.add_child(loja)
	raiz.add_child(mochila)
	var eq: Node = mochila.find_child("Equipados", true, false)
	assert_eq(eq.get_child_count(), 4, "pipa, carretilha, linha e rabiola")
	# tocar no equipado abre a aba
	(eq.find_child("EquipadoLinha", true, false) as Button).pressed.emit()
	assert_eq(String(mochila.get("aba")), "linha")
	# na loja, o botão do próprio cartão compra e equipa
	loja.call("trocar_aba", "pipa")
	var alvo := -1
	for i in loja.call("itens"):
		if Economia.categoria_pipa(int(i)) == "basica" and not eco.tem_pipa(int(i)):
			alvo = int(i)
			break
	var cartao: Node = loja.find_child("Item%d" % alvo, true, false)
	assert_not_null(cartao)
	var botao: Button = cartao.find_child("Botao", true, false)
	assert_true(botao.text.begins_with("COMPRAR"), botao.text)
	botao.pressed.emit()
	assert_true(eco.tem_pipa(alvo), "comprou")
	assert_eq(modo.you_style, alvo, "e equipou")
	cartao = loja.find_child("Item%d" % alvo, true, false)
	assert_true(String((cartao.find_child("Botao", true, false) as Button).text).begins_with("EQUIPAD"), "agora mostra EQUIPADA")
	# linha que você já tem: na loja compra mais um rolo
	loja.call("trocar_aba", "linha")
	var tem := eco.carretel_tipo
	var jd := eco.jardas_da_linha(tem)
	var bl: Button = loja.find_child("Item%d" % tem, true, false).find_child("Botao", true, false)
	assert_true(bl.text.begins_with("COMPRAR ROLO"), bl.text)
	bl.pressed.emit()
	assert_eq(eco.jardas_da_linha(tem), jd + Economia.ROLO_JD, "+1 rolo")
	modo.you_style = estilo_antes
	raiz.call("_salvar_preferencias")
	raiz.queue_free()
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
