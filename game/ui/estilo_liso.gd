extends RefCounted
## D-277/D-278: o estilo liso do lobby (Perfil, Ajustes, Loja, Mochila).
## D-292: grafite escuro com laranja e amarelo (o Lucas pediu a tela inicial
## no jeito das dos jogos de ação).
## Paleta nossa (D-278): verde-petróleo escuro nos painéis, laranja-pipa no
## que está escolhido e nos botões principais, turquesa nas barras e
## bordas; botões em pílula e cartões bem arredondados. Medidas em
## múltiplos de 4 px.

const Visual := preload("res://game/ui/visual.gd")

const FUNDO := Color(0.05, 0.055, 0.08)           ## D-292: grafite escuro (era verde-petróleo)
const COLUNA := Color(0.035, 0.04, 0.06)          ## a coluna das partes
const CARTAO := Color(0.09, 0.095, 0.13)          ## cartões e botões
const CARTAO_CLARO := Color(0.14, 0.145, 0.19)    ## botão apertado
const ACENTO := Color(1.0, 0.45, 0.18)           ## #FF732E: laranja-pipa
const AMARELO := ACENTO
const MARINHO := Color(0.03, 0.03, 0.05)          ## texto escuro
const BRANCO := Color(0.97, 0.98, 1.0)
const CINZA := Color(0.78, 0.8, 0.86)
const VERDE := Color(0.3, 0.88, 0.55)
const VERMELHO := Color(0.95, 0.36, 0.33)
const RAIO := 18   ## D-282: era 14
const TURQUESA := Color(1.0, 0.78, 0.25)   ## D-292: as barras em amarelo (era turquesa)
const OURO := Color(1.0, 0.84, 0.3)   ## só o Kcoin
const ALTO_BOTAO := 60.0   ## D-282: botões maiores (era 52)
const BOTAO_FUNDO := Color(0.17, 0.18, 0.24)   ## D-282: botão comum, em relevo (D-292: grafite)
const LABIO := 6   ## D-282: px da "beirada" de baixo do botão (relevo)


static func caixa(cor: Color, raio := RAIO, borda := Color(0, 0, 0, 0), largura_borda := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.anti_aliasing = true
	if cor.a > 0.5:
		# D-282: cartões com sombra macia (saem da tela, não ficam chapados)
		sb.shadow_color = Color(0, 0, 0, 0.22)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 4)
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


## D-282: botão de jogo moderno: em relevo (uma beirada mais escura embaixo
## que afunda ao apertar), cantos arredondados, letra grossa com contorno e
## um pulinho ao tocar. Laranja = principal/escolhido; verde-petróleo = comum.
static func botao(texto: String, amarelo := false, tam := 26, alto := ALTO_BOTAO) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, alto)
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_constant_override("icon_max_width", int(tam * 1.2))
	pintar(b, amarelo)
	b.add_to_group("botao_livre")
	pulinho(b)
	return b


## D-282: o pulinho ao tocar (encolhe um pouco e volta), em qualquer botão.
static func pulinho(b: Control) -> void:
	if b.has_meta("pulinho"):
		return
	b.set_meta("pulinho", true)
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	if b is BaseButton:
		(b as BaseButton).button_down.connect(func() -> void: _escala(b, 0.94, 0.06))
		(b as BaseButton).button_up.connect(func() -> void: _escala(b, 1.0, 0.12))


static func _escala(c: Control, s: float, t: float) -> void:
	if not c.is_inside_tree():
		return
	var tw := c.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2(s, s), t)


static var _caixas := {}


## D-282: a caixa do botão em relevo (guardada: a mesma caixa serve para
## todos os botões da mesma cor; antes cada botão criava 6 caixas novas).
static func caixa_botao(cor: Color, apertado: bool, raio := 18) -> StyleBoxFlat:
	var chave := "%s|%s|%d" % [cor.to_html(), apertado, raio]
	if _caixas.has(chave):
		return _caixas[chave]
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.anti_aliasing = true
	sb.border_color = cor.darkened(0.45)
	sb.border_width_bottom = 2 if apertado else LABIO
	sb.border_blend = false
	sb.shadow_color = Color(0, 0, 0, 0.0 if apertado else 0.28)
	sb.shadow_size = 0 if apertado else 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 4 + (LABIO - 2 if apertado else 0)
	sb.content_margin_bottom = 2
	_caixas[chave] = sb
	return sb


## Pinta um botão como escolhido (laranja) ou não (verde-petróleo em relevo).
static func pintar(b: Button, escolhido: bool, perigo := false) -> void:
	var cor := ACENTO if escolhido else (Color(0.62, 0.17, 0.19) if perigo else BOTAO_FUNDO)
	var cor2 := cor.lightened(0.1)
	for st in ["normal", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, caixa_botao(cor, false))
	b.add_theme_stylebox_override("hover", caixa_botao(cor2, false))
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, caixa_botao(cor2, true))
	var tc := BRANCO if escolhido or perigo else Color(0.94, 0.95, 0.98)
	for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(fc, tc)
	b.add_theme_color_override("font_outline_color", cor.darkened(0.55) if escolhido or perigo else Color(0.0, 0.0, 0.02, 0.55))
	b.add_theme_color_override("font_disabled_color", tc.darkened(0.3))
	b.set_meta("escolhido", escolhido)


## Uma fileira de escolhas (um só fica amarelo). opcoes: [[valor, "TEXTO"], ...].
## Devolve o HBox; ao tocar chama aoescolher(valor).
static func escolhas(nome: String, opcoes: Array, atual: Variant, aoescolher: Callable, tam := 22) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = nome
	h.add_theme_constant_override("separation", 10)
	for o in opcoes:
		var b := botao(String(o[1]), o[0] == atual, tam, 56.0)
		b.name = String(o[1]).replace(" ", "_").replace("/", "_")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("valor", o[0])
		b.set_meta("rotulo", String(o[1]))
		_marca(b, o[0] == atual)
		b.pressed.connect(func() -> void:
			for irmao in h.get_children():
				pintar(irmao as Button, irmao == b)
				_marca(irmao as Button, irmao == b)
			aoescolher.call(o[0]))
		h.add_child(b)
	return h


## D-338: a escolhida leva um ✓ (dá para ver de longe qual está valendo)
static func _marca(b: Button, sim: bool) -> void:
	if b.has_meta("rotulo"):
		b.text = ("✓ " if sim else "") + String(b.get_meta("rotulo"))


## Marca de novo qual escolha está amarela (depois de mudar por fora).
static func marcar(h: HBoxContainer, atual: Variant) -> void:
	for b in h.get_children():
		pintar(b as Button, b.get_meta("valor") == atual)
		_marca(b as Button, b.get_meta("valor") == atual)
