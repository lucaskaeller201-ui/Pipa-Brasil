extends RefCounted
## D-264: peças das telas do jogo (Configurações, Pausa, escolha de pipa e
## linha) no mesmo estilo do lobby (D-250): letra condensada grossa (Anton)
## nos títulos, Roboto condensada nos textos. D-278: verde-petróleo nos
## painéis e laranja-pipa nos destaques. Tudo desenhado (sem imagem): nítido em qualquer
## tela e leve no celular.

const Visual := preload("res://game/ui/visual.gd")

const VIDRO := Color(0.06, 0.065, 0.09, 0.8)   ## D-325: grafite como o lobby (era verde-petróleo)
const VIDRO_FORTE := Color(0.05, 0.055, 0.08, 0.93)
const LINHA := Color(1, 1, 1, 0.06)
const BORDA := Color(1, 1, 1, 0.13)
const AMARELO := Color(1.0, 0.45, 0.18)
const LARANJA := Color(1.0, 0.56, 0.1)
const CINZA := Color(0.78, 0.8, 0.86)
const VERDE := Color(0.42, 0.95, 0.55)
const AZUL_VIVO := Color(0.35, 0.72, 1.0)
const VERMELHO := Color(1.0, 0.42, 0.38)
const MARINHO := Color(0.03, 0.03, 0.05)
const ESCURECE := Color(0.0, 0.015, 0.06, 0.74)


static func vidro(cor := VIDRO, raio := 18, borda := BORDA, sombra := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.anti_aliasing = true
	sb.border_color = borda
	sb.set_border_width_all(1)
	if sombra:
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## Fundo da tela inteira atrás de uma janela (escurece o jogo).
static func fundo_escuro() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = ESCURECE
	return sb


static func rotulo(texto: String, tamanho: int, cor := Color.WHITE, anton := true, peso := 600) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Visual.fonte_rotulo() if anton else Visual.fonte_condensada(peso))
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Botão com estilo de vidro e letra Anton (cor de fundo à escolha).
static func botao(texto: String, tamanho: int, fundo: Color, cor_texto := Color.WHITE, raio := 18, borda := BORDA) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", tamanho)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(estado, cor_texto)
	var normal := vidro(fundo, raio, borda, false)
	var claro := normal.duplicate() as StyleBoxFlat
	claro.bg_color = fundo.lightened(0.08)
	var escuro := normal.duplicate() as StyleBoxFlat
	escuro.bg_color = fundo.darkened(0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", claro)
	b.add_theme_stylebox_override("pressed", escuro)
	b.add_theme_stylebox_override("hover_pressed", escuro)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_to_group("botao_livre")
	return b


## Linha de configuração: ícone, o nome à esquerda e o valor numa pílula à
## direita. O texto do botão continua sendo "Nome: valor" (o jogo e os testes
## leem e trocam o texto como antes); só o desenho é que separa os dois.
class LinhaAjuste extends Button:
	var icone := ""
	var cor := Color(1.0, 0.45, 0.18)
	var perigo := false   ## "Voltar ao lobby": vermelho
	var _apertado := 0.0

	func _init(p_icone := "", p_cor := Color(1.0, 0.45, 0.18)) -> void:
		icone = p_icone
		cor = p_cor
		focus_mode = Control.FOCUS_NONE
		flat = true
		custom_minimum_size = Vector2(0, 62)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		# o texto é desenhado à mão (nome + valor); o do Button fica invisível
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			add_theme_color_override(k, Color(0, 0, 0, 0))
		add_to_group("botao_livre")
		button_down.connect(func() -> void:
			_apertado = 1.0
			queue_redraw())
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var apertado := button_pressed
		var fundo := Color(1, 1, 1, 0.12) if apertado else Color(1, 1, 1, 0.055)
		if perigo:
			fundo = Color(0.85, 0.22, 0.2, 0.5 if apertado else 0.3)
		var sb := StyleBoxFlat.new()
		sb.bg_color = fundo
		sb.set_corner_radius_all(16)
		sb.anti_aliasing = true
		sb.border_color = Color(1, 1, 1, 0.08) if not perigo else Color(1.0, 0.5, 0.45, 0.45)
		sb.set_border_width_all(1)
		draw_style_box(sb, r)
		var t := text
		var nome := t
		var valor := ""
		var corte := t.find(": ")
		if corte >= 0:
			nome = t.substr(0, corte)
			valor = t.substr(corte + 2)
		var x := 18.0
		if icone != "":
			var ci := Vector2(36.0, size.y * 0.5)
			draw_circle(ci, 18.0, Color(cor, 0.16))
			Visual.icone(self, icone, ci, 10.0, cor)
			x = 64.0
		var f := Visual.fonte_rotulo()
		var fc := Visual.fonte_condensada(600)
		var cor_nome := Color.WHITE if not perigo else Color(1.0, 0.86, 0.84)
		if valor == "":
			var tn := 20
			var wn := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tn).x
			var xn := (size.x - wn) * 0.5 if icone == "" else x
			draw_string(f, Vector2(xn, size.y * 0.5 + tn * 0.36), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tn, cor_nome)
			return
		# valor numa pílula à direita (diminui a letra se não cabe)
		var tv := 17
		var largura_max := size.x * 0.5
		while tv > 11 and fc.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tv).x > largura_max - 28.0:
			tv -= 1
		var wv := fc.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tv).x
		var liga := valor.begins_with("Ligad") or valor.begins_with("Alt") or valor.begins_with("Médi")
		var desl := valor.begins_with("Deslig")
		var pr := Rect2(Vector2(size.x - wv - 40.0, size.y * 0.5 - 16.0), Vector2(wv + 28.0, 32.0))
		var sp := StyleBoxFlat.new()
		sp.bg_color = Color(cor, 0.9) if liga else (Color(1, 1, 1, 0.1) if desl else Color(1, 1, 1, 0.14))
		sp.set_corner_radius_all(16)
		sp.anti_aliasing = true
		draw_style_box(sp, pr)
		var cor_valor := MARINHO_C if liga else (Color(0.72, 0.84, 0.82) if desl else Color.WHITE)
		draw_string(fc, Vector2(pr.position.x + 14.0, size.y * 0.5 + tv * 0.36), valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tv, cor_valor)
		# nome (diminui se encostar na pílula)
		var tn2 := 20
		var cabe := pr.position.x - x - 12.0
		while tn2 > 13 and f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tn2).x > cabe:
			tn2 -= 1
		draw_string(f, Vector2(x, size.y * 0.5 + tn2 * 0.36), nome, HORIZONTAL_ALIGNMENT_LEFT, cabe, tn2, cor_nome)

	const MARINHO_C := Color(0.027, 0.106, 0.11)


## Botão grande de ação, no estilo do JOGAR do lobby: degradê do amarelo ao
## laranja com a borda de baixo mais escura (ou outra cor), ícone à esquerda.
class BotaoAcao extends Button:
	var cor_cima := Color(1.0, 0.62, 0.28)   # D-278: laranja-pipa
	var cor_baixo := Color(0.93, 0.33, 0.1)
	var cor_texto := Color(1, 1, 1)
	var icone := ""
	var tamanho := 30

	func _init(p_texto := "", p_icone := "", p_cima := Color(1.0, 0.62, 0.28), p_baixo := Color(0.93, 0.33, 0.1), p_texto_cor := Color(1, 1, 1)) -> void:
		text = p_texto
		icone = p_icone
		cor_cima = p_cima
		cor_baixo = p_baixo
		cor_texto = p_texto_cor
		flat = true
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			add_theme_color_override(k, Color(0, 0, 0, 0))
		add_to_group("botao_livre")
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var desce := 3.0 if button_pressed else 0.0
		var raio := int(minf(22.0, size.y * 0.4))
		var sombra := StyleBoxFlat.new()
		sombra.bg_color = cor_baixo.darkened(0.35)
		sombra.set_corner_radius_all(raio)
		sombra.anti_aliasing = true
		draw_style_box(sombra, Rect2(Vector2(0, 5), size - Vector2(0, 5)))
		var corpo := Rect2(Vector2(0, desce), size - Vector2(0, 6))
		var faixas := 10
		for k in faixas:
			var t := float(k) / float(faixas - 1)
			var sb := StyleBoxFlat.new()
			sb.bg_color = cor_cima.lerp(cor_baixo, t)
			sb.anti_aliasing = true
			var y0 := corpo.position.y + corpo.size.y * float(k) / faixas
			var y1 := corpo.position.y + corpo.size.y * float(k + 1) / faixas
			if k == 0:
				sb.corner_radius_top_left = raio
				sb.corner_radius_top_right = raio
				y1 += raio
			elif k == faixas - 1:
				sb.corner_radius_bottom_left = raio
				sb.corner_radius_bottom_right = raio
				y0 -= raio
			draw_style_box(sb, Rect2(Vector2(0, y0), Vector2(size.x, y1 - y0)))
		var vid := StyleBoxFlat.new()
		vid.bg_color = Color(1, 1, 1, 0.2)
		vid.corner_radius_top_left = raio - 2
		vid.corner_radius_top_right = raio - 2
		vid.corner_radius_bottom_left = raio * 2
		vid.corner_radius_bottom_right = raio * 2
		vid.anti_aliasing = true
		draw_style_box(vid, Rect2(Vector2(5, desce + 3), Vector2(size.x - 10, corpo.size.y * 0.42)))
		var f := Visual.fonte_rotulo()
		var tam := tamanho
		while tam > 14 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > size.x - (90.0 if icone != "" else 30.0):
			tam -= 1
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var meio := corpo.position.y + corpo.size.y * 0.5
		var extra := 44.0 if icone != "" else 0.0
		var x := size.x * 0.5 - (w + extra) * 0.5 + extra
		if icone != "":
			var ci := Vector2(x - 26.0, meio)
			draw_circle(ci, 17.0, cor_texto)
			Visual.icone(self, icone, ci, 8.0, cor_cima)
		draw_string(f, Vector2(x, meio + tam * 0.36 + 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.18))
		draw_string(f, Vector2(x, meio + tam * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor_texto)


## Botão redondo de fechar (X) no canto das janelas.
class BotaoFechar extends Button:
	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(52, 52)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 2.0
		draw_circle(c, r, Color(1, 1, 1, 0.2 if button_pressed else 0.1))
		draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 1.5, true)
		var k := r * 0.36
		draw_line(c + Vector2(-k, -k), c + Vector2(k, k), Color.WHITE, 3.5, true)
		draw_line(c + Vector2(k, -k), c + Vector2(-k, k), Color.WHITE, 3.5, true)


## Cartão de número (a sua partida na pausa): valor grande e o nome embaixo.
static func cartao_numero(valor: String, nome: String, cor := Color(1.0, 0.45, 0.18)) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", vidro(Color(1, 1, 1, 0.06), 16, Color(1, 1, 1, 0.08), false))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(vb)
	var n := rotulo(valor, 40, cor)
	n.name = "Valor"
	vb.add_child(n)
	vb.add_child(rotulo(nome, 14, CINZA))
	return pc


## Título de seção: barrinha amarela e o nome em letra pequena espaçada.
static func secao(texto: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var barra := ColorRect.new()
	barra.color = AMARELO
	barra.custom_minimum_size = Vector2(4, 18)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(barra)
	var l := rotulo(texto, 17, CINZA)
	h.add_child(l)
	return h
