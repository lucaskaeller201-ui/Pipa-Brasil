extends RefCounted
## D-277/D-278: o estilo liso do lobby (Perfil, Ajustes, Loja, Mochila).
## Paleta nossa (D-278): verde-petróleo escuro nos painéis, laranja-pipa no
## que está escolhido e nos botões principais, turquesa nas barras e
## bordas; botões em pílula e cartões bem arredondados. Medidas em
## múltiplos de 4 px.

const Visual := preload("res://game/ui/visual.gd")

const FUNDO := Color(0.043, 0.165, 0.173)         ## #0B2A2C: a janela (verde-petróleo)
const COLUNA := Color(0.031, 0.125, 0.133)        ## #082022: a coluna das partes
const CARTAO := Color(0.071, 0.224, 0.227)        ## #12393A: cartões e botões
const CARTAO_CLARO := Color(0.094, 0.29, 0.29)    ## #184A4A: botão apertado
const ACENTO := Color(1.0, 0.45, 0.18)           ## #FF732E: laranja-pipa
const AMARELO := ACENTO
const MARINHO := Color(0.027, 0.106, 0.11)        ## texto escuro
const BRANCO := Color(0.97, 0.98, 1.0)
const CINZA := Color(0.72, 0.84, 0.82)
const VERDE := Color(0.3, 0.88, 0.55)
const VERMELHO := Color(0.95, 0.36, 0.33)
const RAIO := 14
const TURQUESA := Color(0.24, 0.84, 0.78)
const OURO := Color(1.0, 0.84, 0.3)   ## só o Kcoin
const ALTO_BOTAO := 52.0


static func caixa(cor: Color, raio := RAIO, borda := Color(0, 0, 0, 0), largura_borda := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.anti_aliasing = true
	if largura_borda > 0:
		sb.border_color = borda
		sb.set_border_width_all(largura_borda)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


## Texto condensado (Anton nos títulos, Roboto condensada no resto).
static func rotulo(texto: String, tam: int, cor := BRANCO, titulo := false, peso := 600) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Visual.fonte_rotulo() if titulo else Visual.fonte_condensada(peso))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Botão chapado: amarelo (principal) ou marinho.
static func botao(texto: String, amarelo := false, tam := 24, alto := ALTO_BOTAO) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, alto)
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", tam)
	pintar(b, amarelo)
	b.add_to_group("botao_livre")
	return b


## Pinta um botão como escolhido (amarelo) ou não (marinho).
static func pintar(b: Button, escolhido: bool, perigo := false) -> void:
	var cor := ACENTO if escolhido else (Color(0.42, 0.13, 0.15) if perigo else CARTAO_CLARO)
	var cor2 := cor.lightened(0.08) if escolhido else (Color(0.5, 0.16, 0.18) if perigo else CARTAO_CLARO.lightened(0.08))
	var raio := 40   # D-278: pílula
	for st in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, caixa(cor, raio))
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, caixa(cor2, raio))
	var tc := BRANCO if escolhido else (Color(1, 0.86, 0.85) if perigo else CINZA.lightened(0.15))
	for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(fc, tc)
	b.add_theme_color_override("font_disabled_color", tc.darkened(0.3))
	b.set_meta("escolhido", escolhido)


## Uma fileira de escolhas (um só fica amarelo). opcoes: [[valor, "TEXTO"], ...].
## Devolve o HBox; ao tocar chama aoescolher(valor).
static func escolhas(nome: String, opcoes: Array, atual: Variant, aoescolher: Callable, tam := 20) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = nome
	h.add_theme_constant_override("separation", 8)
	for o in opcoes:
		var b := botao(String(o[1]), o[0] == atual, tam, 48.0)
		b.name = String(o[1]).replace(" ", "_").replace("/", "_")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("valor", o[0])
		b.pressed.connect(func() -> void:
			for irmao in h.get_children():
				pintar(irmao as Button, irmao == b)
			aoescolher.call(o[0]))
		h.add_child(b)
	return h


## Marca de novo qual escolha está amarela (depois de mudar por fora).
static func marcar(h: HBoxContainer, atual: Variant) -> void:
	for b in h.get_children():
		pintar(b as Button, b.get_meta("valor") == atual)
