extends Control
## D-250: lobby novo (pedido do Lucas: "reformulação geral, como nos jogos
## modernos e parecido com o do Manda Busca, mas sem copiar"). Barra de cima
## com o nome do jogo, as abas e o seu nível; o cenário 3D continua aparecendo
## atrás (a câmera passeia na laje). Abas:
##   JOGAR    — o cartão do modo (mapa grande, hora, câmera, gráficos, som),
##              o botão JOGAR, o seu cartão de pipeiro e a missão do dia;
##   PIPEIRO  — o visual (camisa, boné, cordão, pele) e os seus números;
##   MISSÕES  — as missões abertas com a barra de cada uma;
##   TÍTULOS  — a escada dos títulos (do Moleque da laje à Lenda do céu),
##              com o seu degrau marcado.
## Diferente do Manda Busca: vento ao vivo na barra de cima, o mapa em letra
## gigante no cartão do modo, a escada de títulos e cartões com uma fita da cor
## de cada coisa. Os botões chamam as mesmas funções do lobby antigo no jogo
## (livre.gd): nada da partida mudou.

const Visual := preload("res://game/ui/visual.gd")
const Economia := preload("res://game/loja/economia.gd")
const Bairro := preload("res://game/world/bairro.gd")
const Pessoa := preload("res://game/world/pessoa.gd")
const Camisas := preload("res://game/world/camisas.gd")
const Ambiente := preload("res://game/world/ambiente.gd")

const NAVY := Color(0.035, 0.07, 0.16, 0.94)
const NAVY_CARTAO := Color(0.05, 0.1, 0.22, 0.9)
const NAVY_CLARO := Color(0.12, 0.22, 0.42, 0.95)
const AMARELO := Color(1.0, 0.82, 0.18)
const CINZA := Color(0.72, 0.78, 0.9)
const ABAS := [["jogar", "JOGAR"], ["pipeiro", "PIPEIRO"], ["missoes", "MISSÕES"], ["titulos", "TÍTULOS"]]

var host: Node
var aba := "jogar"
var _botoes_aba := {}
var _paginas := {}
var _sublinha: ColorRect
var _vento: Label
var _nivel: Label
var _titulo_topo: Label
var _xp_barra: ProgressBar
# JOGAR
var _mapa_grande: Label
var _desc_modo: Label
var _linhas_modo := {}
var _cartao_nivel: Label
var _cartao_titulo: Label
var _cartao_xp: ProgressBar
var _cartao_xp_txt: Label
var _missao_dia: Label
var _missao_barra: ProgressBar
var _recorde: Button
# PIPEIRO
var _sel := {}
var _numeros := {}
# MISSÕES / TÍTULOS
var _lista_missoes: VBoxContainer
var _lista_titulos: VBoxContainer


func _init(p_host: Node) -> void:
	host = p_host
	name = "PaginaInicial"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("botao_livre")


func _ready() -> void:
	_fundo()
	_barra_de_cima()
	_paginas["jogar"] = _pagina_jogar()
	_paginas["pipeiro"] = _pagina_pipeiro()
	_paginas["missoes"] = _pagina_missoes()
	_paginas["titulos"] = _pagina_titulos()
	mostrar("jogar")
	atualizar()


# ---------------------------------------------------------------- peças

func _estilo(cor: Color, raio := 10, borda := Color(0, 0, 0, 0), largura_borda := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(raio)
	sb.anti_aliasing = true
	if largura_borda > 0:
		sb.border_color = borda
		sb.set_border_width_all(largura_borda)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _rotulo(texto: String, tamanho: int, cor := Color.WHITE, anton := true) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Visual.fonte_rotulo() if anton else Visual.fonte_condensada(500))
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _botao(texto: String, tamanho: int, fundo: Color, cor_texto := Color.WHITE, raio := 10) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", tamanho)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, cor_texto)
	b.add_theme_stylebox_override("normal", _estilo(fundo, raio))
	b.add_theme_stylebox_override("hover", _estilo(fundo.lightened(0.08), raio))
	b.add_theme_stylebox_override("pressed", _estilo(fundo.darkened(0.15), raio))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_to_group("botao_livre")
	return b


func _barra(cor := AMARELO) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, 10)
	var f := StyleBoxFlat.new()
	f.bg_color = Color(1, 1, 1, 0.12)
	f.set_corner_radius_all(5)
	var c := StyleBoxFlat.new()
	c.bg_color = cor
	c.set_corner_radius_all(5)
	p.add_theme_stylebox_override("background", f)
	p.add_theme_stylebox_override("fill", c)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _painel(pai: Control, r: Rect2, cor := NAVY_CARTAO, fita := Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(12)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	if fita.a > 0.0:
		sb.border_color = fita
		sb.border_width_top = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(p)
	return p


func _fundo() -> void:
	# o cenário 3D aparece; só escurece embaixo e à esquerda para ler
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.03, 0.1, 0.55))
	grad.set_color(1, Color(0.0, 0.03, 0.1, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.0, 1.0)
	tex.fill_to = Vector2(0.0, 0.45)
	var t := TextureRect.new()
	t.texture = tex
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)


func _barra_de_cima() -> void:
	var barra := Panel.new()
	barra.name = "BarraDeCima"
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra.offset_bottom = 78.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = NAVY
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.border_width_bottom = 2
	barra.add_theme_stylebox_override("panel", sb)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(barra)
	# nome do jogo: PIPA em branco, BRASIL em amarelo, com uma pipinha
	var logo := HBoxContainer.new()
	logo.position = Vector2(26, 8)
	logo.add_theme_constant_override("separation", 10)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	var pipinha := _Pipinha.new()
	pipinha.custom_minimum_size = Vector2(34, 60)
	logo.add_child(pipinha)
	logo.add_child(_rotulo("PIPA", 46))
	logo.add_child(_rotulo("BRASIL", 46, AMARELO))
	# abas
	var abas := HBoxContainer.new()
	abas.position = Vector2(318, 0)
	abas.custom_minimum_size = Vector2(0, 78)
	abas.add_theme_constant_override("separation", 4)
	add_child(abas)
	for a in ABAS:
		var b := _botao(String(a[1]), 27, Color(0, 0, 0, 0), CINZA, 0)
		b.name = "Aba" + String(a[0]).capitalize()
		b.custom_minimum_size = Vector2(0, 78)
		b.pressed.connect(mostrar.bind(String(a[0])))
		abas.add_child(b)
		_botoes_aba[String(a[0])] = b
	_sublinha = ColorRect.new()
	_sublinha.color = AMARELO
	_sublinha.size = Vector2(60, 6)
	_sublinha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sublinha)
	# à direita: vento ao vivo, o seu nível e as configurações
	var dir := HBoxContainer.new()
	dir.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dir.offset_left = -380.0
	dir.offset_right = -18.0
	dir.offset_top = 11.0
	dir.offset_bottom = 67.0
	dir.alignment = BoxContainer.ALIGNMENT_END
	dir.add_theme_constant_override("separation", 12)
	add_child(dir)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _estilo(NAVY_CLARO, 12))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dir.add_child(chip)
	_vento = _rotulo("VENTO 11,5 m/s", 20, Color.WHITE)
	_vento.name = "VentoAoVivo"
	_vento.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(_vento)
	var nivel := PanelContainer.new()
	nivel.add_theme_stylebox_override("panel", _estilo(NAVY_CLARO, 12))
	nivel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dir.add_child(nivel)
	var hn := HBoxContainer.new()
	hn.add_theme_constant_override("separation", 10)
	nivel.add_child(hn)
	var bola := _Bola.new()
	bola.custom_minimum_size = Vector2(40, 40)
	hn.add_child(bola)
	_nivel = bola.rotulo
	var vt := VBoxContainer.new()
	vt.add_theme_constant_override("separation", 0)
	hn.add_child(vt)
	_titulo_topo = _rotulo("XP", 15, CINZA)
	vt.add_child(_titulo_topo)
	_xp_barra = _barra()
	_xp_barra.custom_minimum_size = Vector2(64, 8)
	vt.add_child(_xp_barra)
	var aj := _botao("⚙", 30, NAVY_CLARO, Color.WHITE, 28)
	aj.name = "Configuracoes"
	aj.custom_minimum_size = Vector2(56, 56)
	aj.pressed.connect(func() -> void:
		var p: Control = host.get("_painel_ajustes")
		if p != null:
			p.visible = not p.visible
			if p.visible and p.get_parent() != null:
				p.get_parent().move_child(p, -1))
	dir.add_child(aj)


func mostrar(qual: String) -> void:
	aba = qual
	for k in _paginas:
		(_paginas[k] as Control).visible = k == qual
	for k in _botoes_aba:
		var b: Button = _botoes_aba[k]
		var cor := AMARELO if k == qual else CINZA
		for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(estado, cor)
	call_deferred("_mover_sublinha")
	if qual == "missoes" or qual == "titulos" or qual == "pipeiro":
		atualizar()


func _mover_sublinha() -> void:
	var b: Button = _botoes_aba.get(aba)
	if b == null:
		return
	_sublinha.position = Vector2(b.global_position.x - global_position.x + 14.0, 72.0)
	_sublinha.size = Vector2(maxf(b.size.x - 28.0, 20.0), 6.0)


func _pagina() -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


# ---------------------------------------------------------------- JOGAR

func _pagina_jogar() -> Control:
	var pg := _pagina()
	pg.name = "Jogar"
	# cartão do pipeiro (esquerda, em cima)
	_painel(pg, Rect2(28, 100, 430, 118), NAVY_CARTAO, AMARELO)
	var bola := _Bola.new()
	bola.position = Vector2(48, 124)
	bola.size = Vector2(74, 74)
	bola.grande = true
	pg.add_child(bola)
	_cartao_nivel = bola.rotulo
	_cartao_titulo = _rotulo("MOLEQUE DA LAJE", 32)
	_cartao_titulo.position = Vector2(140, 120)
	pg.add_child(_cartao_titulo)
	_cartao_xp = _barra()
	_cartao_xp.position = Vector2(142, 170)
	_cartao_xp.size = Vector2(290, 12)
	pg.add_child(_cartao_xp)
	_cartao_xp_txt = _rotulo("0 / 100 XP", 18, CINZA, false)
	_cartao_xp_txt.position = Vector2(142, 184)
	pg.add_child(_cartao_xp_txt)
	# missão do dia (esquerda)
	_painel(pg, Rect2(28, 232, 430, 96), NAVY_CARTAO, Color(0.35, 0.85, 0.45))
	var m := _rotulo("MISSÃO DO DIA", 20, Color(0.45, 0.95, 0.55))
	m.position = Vector2(48, 248)
	pg.add_child(m)
	_missao_dia = _rotulo("Coloque a pipa no alto", 26, Color.WHITE, false)
	_missao_dia.position = Vector2(48, 274)
	_missao_dia.size = Vector2(390, 30)
	_missao_dia.clip_text = true
	pg.add_child(_missao_dia)
	_missao_barra = _barra(Color(0.45, 0.95, 0.55))
	_missao_barra.position = Vector2(48, 310)
	_missao_barra.size = Vector2(390, 8)
	pg.add_child(_missao_barra)
	# recorde
	_recorde = _botao("MEU RECORDE", 22, NAVY_CARTAO, Color.WHITE, 12)
	_recorde.name = "Recorde"
	_recorde.position = Vector2(28, 342)
	_recorde.size = Vector2(430, 56)
	_recorde.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_recorde.pressed.connect(func() -> void: mostrar("pipeiro"))
	pg.add_child(_recorde)
	# cartão do modo (direita): o mapa em letra gigante
	var x0 := 828.0
	var largura := 424.0
	var card := _painel(pg, Rect2(x0, 100, largura, 452), Color(0.07, 0.3, 0.55, 0.88), AMARELO)
	card.name = "CartaoModo"
	var modo := _rotulo("MODO LIVRE  ·  VOCÊ E OS BOTS", 20, Color(0.75, 0.88, 1.0))
	modo.position = Vector2(x0 + 26, 122)
	pg.add_child(modo)
	_mapa_grande = _rotulo("BAIRRO", 92)
	_mapa_grande.position = Vector2(x0 + 22, 138)
	pg.add_child(_mapa_grande)
	_desc_modo = _rotulo("", 22, Color(0.9, 0.95, 1.0), false)
	_desc_modo.position = Vector2(x0 + 28, 262)
	_desc_modo.size = Vector2(largura - 56, 60)
	_desc_modo.autowrap_mode = TextServer.AUTOWRAP_WORD
	pg.add_child(_desc_modo)
	var linhas := VBoxContainer.new()
	linhas.position = Vector2(x0 + 18, 322)
	linhas.size = Vector2(largura - 36, 210)
	linhas.add_theme_constant_override("separation", 4)
	pg.add_child(linhas)
	for par in [["Mapa", "_trocar_mapa"], ["Hora", "_trocar_hora"], ["Camera", ""], ["Graficos", "_trocar_graficos"], ["Som", "_trocar_som"]]:
		var b := _botao("", 19, Color(0, 0, 0, 0.22), Color.WHITE, 8)
		b.name = String(par[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 38)
		for st in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = b.get_theme_stylebox(st).duplicate()
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
			b.add_theme_stylebox_override(st, sb)
		var fn := String(par[1])
		if fn == "":
			b.pressed.connect(func() -> void:
				host.set("_primeira_pessoa", not bool(host.get("_primeira_pessoa")))
				atualizar())
		else:
			b.pressed.connect(func() -> void:
				host.call(fn))
		linhas.add_child(b)
		_linhas_modo[String(par[0])] = b
	var jogar := _botao("JOGAR", 64, AMARELO, Color(0.05, 0.09, 0.2), 12)
	jogar.name = "Jogar"
	jogar.position = Vector2(x0, 568)
	jogar.size = Vector2(largura, 118)
	jogar.pressed.connect(func() -> void: host.call("_jogar"))
	pg.add_child(jogar)
	return pg


# ---------------------------------------------------------------- PIPEIRO

func _pagina_pipeiro() -> Control:
	var pg := _pagina()
	pg.name = "Pipeiro"
	var t := _rotulo("SEU PIPEIRO", 56)
	t.position = Vector2(40, 96)
	pg.add_child(t)
	var sub := _rotulo("Toque num cartão para trocar. Fica salvo.", 22, CINZA, false)
	sub.position = Vector2(44, 168)
	pg.add_child(sub)
	var cores := {"Camisa": Color(0.2, 0.6, 1.0), "Bone": Color(1.0, 0.45, 0.25), "Cordao": Color(1.0, 0.82, 0.18), "Pele": Color(0.85, 0.6, 0.45)}
	var nomes := {"Camisa": "CAMISA", "Bone": "BONÉ", "Cordao": "CORDÃO", "Pele": "PELE"}
	var k := 0
	for chave in ["Camisa", "Bone", "Cordao", "Pele"]:
		var x := 40.0 + (k % 2) * 300.0
		var y := 214.0 + (k / 2) * 150.0
		var b := _botao("", 24, NAVY_CARTAO, Color.WHITE, 12)
		b.name = chave
		b.position = Vector2(x, y)
		b.size = Vector2(282, 134)
		var sb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
		sb.border_color = cores[chave]
		sb.border_width_left = 8
		b.add_theme_stylebox_override("normal", sb)
		if chave == "Camisa":
			b.pressed.connect(func() -> void:
				host.call("_trocar_time")
				atualizar())
		else:
			b.pressed.connect(func() -> void:
				host.call("_trocar_visual", chave.to_lower())
				atualizar())
		pg.add_child(b)
		var r := _rotulo(nomes[chave], 22, cores[chave])
		r.position = Vector2(22, 14)
		b.add_child(r)
		var v := _rotulo("", 34)
		v.position = Vector2(22, 46)
		v.size = Vector2(250, 44)
		v.clip_text = true
		b.add_child(v)
		var seta := _rotulo("TROCAR  ›", 18, CINZA)
		seta.position = Vector2(22, 96)
		b.add_child(seta)
		_sel[chave] = v
		k += 1
	# números
	var nt := _rotulo("SEUS NÚMEROS", 30)
	nt.position = Vector2(680, 214)
	pg.add_child(nt)
	var j := 0
	for par in [["cortes", "CORTES"], ["aparadas", "APARADAS"], ["melhor_sequencia", "MELHOR SEQUÊNCIA"], ["perdidas", "PIPAS PERDIDAS"]]:
		var x := 680.0 + (j % 2) * 286.0
		var y := 262.0 + (j / 2) * 150.0
		_painel(pg, Rect2(x, y, 270, 134))
		var n := _rotulo("0", 64, AMARELO)
		n.position = Vector2(x + 22, y + 6)
		pg.add_child(n)
		var l := _rotulo(String(par[1]), 20, CINZA)
		l.position = Vector2(x + 24, y + 92)
		pg.add_child(l)
		_numeros[String(par[0])] = n
		j += 1
	return pg


# ---------------------------------------------------------------- MISSÕES

func _pagina_missoes() -> Control:
	var pg := _pagina()
	pg.name = "Missoes"
	var t := _rotulo("MISSÕES", 56)
	t.position = Vector2(40, 96)
	pg.add_child(t)
	var sub := _rotulo("Três de cada vez. Cada uma dá XP; terminou, abre a próxima.", 22, CINZA, false)
	sub.position = Vector2(44, 168)
	pg.add_child(sub)
	_lista_missoes = VBoxContainer.new()
	_lista_missoes.position = Vector2(40, 214)
	_lista_missoes.size = Vector2(1200, 460)
	_lista_missoes.add_theme_constant_override("separation", 12)
	pg.add_child(_lista_missoes)
	return pg


func _linha_missao(texto: String, prog: float, txt_prog: String, xp: int, feita: bool) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _estilo(Color(0.06, 0.24, 0.16, 0.92) if feita else NAVY_CARTAO, 12))
	pc.custom_minimum_size = Vector2(0, 92)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	pc.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(_rotulo(texto, 30, Color(0.45, 0.95, 0.55) if feita else Color.WHITE))
	var b := _barra(Color(0.45, 0.95, 0.55) if feita else AMARELO)
	b.value = prog * 100.0
	b.custom_minimum_size = Vector2(0, 10)
	v.add_child(b)
	var p := _rotulo(txt_prog, 28, CINZA)
	p.custom_minimum_size = Vector2(150, 0)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(p)
	var r := _rotulo("+%d XP" % xp, 30, AMARELO)
	r.custom_minimum_size = Vector2(130, 0)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(r)
	return pc


# ---------------------------------------------------------------- TÍTULOS

func _pagina_titulos() -> Control:
	var pg := _pagina()
	pg.name = "Titulos"
	var t := _rotulo("ESCADA DE TÍTULOS", 56)
	t.position = Vector2(40, 96)
	pg.add_child(t)
	var sub := _rotulo("Cada nível que você sobe te leva um degrau acima. Ganhe XP cortando, aparando e nas missões.", 22, CINZA, false)
	sub.position = Vector2(44, 168)
	pg.add_child(sub)
	_lista_titulos = VBoxContainer.new()
	_lista_titulos.position = Vector2(40, 210)
	_lista_titulos.size = Vector2(1200, 480)
	_lista_titulos.add_theme_constant_override("separation", 4)
	pg.add_child(_lista_titulos)
	return pg


# ---------------------------------------------------------------- dados

func _economia() -> Object:
	return host.get("economia")


func atualizar() -> void:
	if host == null or _mapa_grande == null:
		return
	var eco := _economia()
	var xp := int(eco.get("xp")) if eco != null else 0
	var nv := Economia.nivel_de(xp)
	var no_nivel := Economia.xp_no_nivel(xp)
	var precisa := Economia.xp_do_nivel(nv)
	var titulo := Economia.titulo(nv).to_upper()
	_nivel.text = str(nv)
	_titulo_topo.text = "%d%% XP" % roundi(100.0 * no_nivel / maxf(precisa, 1))
	_xp_barra.value = 100.0 * no_nivel / maxf(precisa, 1)
	_cartao_nivel.text = str(nv)
	_cartao_titulo.text = titulo
	_cartao_xp.value = _xp_barra.value
	_cartao_xp_txt.text = "%d / %d XP  ·  nível %d" % [no_nivel, precisa, nv]
	# modo
	var mapa := String(host.get("_mapa"))
	_mapa_grande.text = String(Bairro.NOMES_MAPAS.get(mapa, mapa)).to_upper()
	var descs := {"bairro": "Lajes, ruas e o Cristo no fundo. O céu cheio de pipa.",
		"praia": "Vento do mar, areia e calçadão. Avoada pode cair na água.",
		"morro": "A comunidade lá no alto: laje com vista pra cidade toda.",
		"campo": "Campo de várzea com arquibancada. Espaço de sobra pra correr atrás de avoada."}
	_desc_modo.text = String(descs.get(mapa, ""))
	var hora := String(host.get("_hora"))
	var nome_hora := "DIA E NOITE" if hora == "ciclo" else String(Ambiente.HORAS[hora]["nome"]).to_upper() if Ambiente.HORAS.has(hora) else hora
	_linhas_modo["Mapa"].text = "MAPA:  " + _mapa_grande.text + "   ›"
	_linhas_modo["Hora"].text = "HORA:  " + nome_hora + "   ›"
	_linhas_modo["Camera"].text = "CÂMERA:  " + ("PELOS OLHOS" if bool(host.get("_primeira_pessoa")) else "ATRÁS DO PIPEIRO") + "   ›"
	var consts: Dictionary = host.get_script().get_script_constant_map()
	var nomes_g: Dictionary = consts.get("NOMES_GRAFICOS", {})
	var g := String(host.get("_graficos"))
	_linhas_modo["Graficos"].text = "GRÁFICOS:  " + String(nomes_g.get(g, g)).get_slice(" ", 0).to_upper() + "   ›"
	var nomes_s: Array = consts.get("NOMES_SOM", [])
	var ns := int(host.get("_nivel_som"))
	_linhas_modo["Som"].text = "SOM:  " + (String(nomes_s[ns]).to_upper() if ns < nomes_s.size() else "") + "   ›"
	# missão do dia (a primeira aberta)
	var ms: Object = host.get("missoes")
	if ms != null:
		var ab: Array = ms.call("abertas")
		if ab.is_empty():
			_missao_dia.text = "Todas feitas!"
			_missao_barra.value = 100.0
		else:
			var mi: Array = ab[0]
			_missao_dia.text = String(mi[1])
			var prog: Dictionary = ms.get("progresso")
			_missao_barra.value = 100.0 * clampf(float(prog.get(mi[0], 0.0)) / maxf(float(mi[3]), 1.0), 0.0, 1.0)
	var est: Dictionary = host.get("_estatisticas") if host.get("_estatisticas") != null else {}
	_recorde.text = "MEU RECORDE:  %d CORTES  ·  %d APARADAS   ›" % [int(est.get("cortes", 0)), int(est.get("aparadas", 0))]
	# pipeiro
	if not _sel.is_empty():
		_sel["Camisa"].text = Camisas.nome(int(host.get("_meu_time")))
		_sel["Bone"].text = String(Pessoa.BONES[int(host.get("_meu_bone"))][0])
		_sel["Cordao"].text = String(Pessoa.CORDOES[int(host.get("_meu_cordao"))][0])
		_sel["Pele"].text = String(Pessoa.TONS[int(host.get("_minha_pele"))][0])
		for k in _numeros:
			(_numeros[k] as Label).text = str(int(est.get(k, 0)))
	# missões
	if _lista_missoes != null and ms != null and aba == "missoes":
		for c in _lista_missoes.get_children():
			c.queue_free()
		var prog2: Dictionary = ms.get("progresso")
		for mi in ms.call("abertas"):
			var feito := float(prog2.get(mi[0], 0.0))
			_lista_missoes.add_child(_linha_missao(String(mi[1]), clampf(feito / maxf(float(mi[3]), 1.0), 0.0, 1.0),
				"%d / %d" % [int(minf(feito, float(mi[3]))), int(mi[3])], int(mi[4]), false))
		var n_feitas := (ms.get("feitas") as Dictionary).size()
		var resumo := _rotulo("Feitas: %d de %d" % [n_feitas, Missoes.LISTA.size()], 26, CINZA)
		_lista_missoes.add_child(resumo)
	# títulos
	if _lista_titulos != null and aba == "titulos":
		for c in _lista_titulos.get_children():
			c.queue_free()
		for i in Economia.TITULOS.size():
			var atual := nv == i + 1 or (i == Economia.TITULOS.size() - 1 and nv > i + 1)
			var passou := nv > i + 1 and not atual
			var pc := PanelContainer.new()
			var sbt := _estilo(Color(0.55, 0.42, 0.05, 0.92) if atual else (Color(0.06, 0.22, 0.16, 0.9) if passou else NAVY_CARTAO), 10)
			sbt.content_margin_top = 2
			sbt.content_margin_bottom = 2
			pc.add_theme_stylebox_override("panel", sbt)
			pc.custom_minimum_size = Vector2(0, 40)
			pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var h := HBoxContainer.new()
			pc.add_child(h)
			var nl := _rotulo("NÍVEL %d" % (i + 1), 22, AMARELO if not atual else Color.WHITE)
			nl.custom_minimum_size = Vector2(150, 0)
			h.add_child(nl)
			var tl := _rotulo(String(Economia.TITULOS[i]).to_upper(), 23)
			tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(tl)
			h.add_child(_rotulo("VOCÊ ESTÁ AQUI" if atual else ("✓" if passou else ""), 21, Color.WHITE if atual else Color(0.45, 0.95, 0.55)))
			_lista_titulos.add_child(pc)


func _process(_delta: float) -> void:
	if not visible or _vento == null:
		return
	var modo: Object = host.get("modo")
	if modo == null:
		return
	var w: Object = (modo.get("world") as Object).get("wind") if modo.get("world") != null else null
	if w != null:
		var t := float((modo.get("world") as Object).get("time"))
		var v := float(w.call("base_speed", t)) * pow(20.0 / 10.0, 0.14)
		_vento.text = "VENTO  %.1f m/s" % v


# ---------------------------------------------------------------- desenhos

## A bolinha amarela com o nível dentro.
class _Bola extends Control:
	var rotulo: Label
	var grande := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotulo = Label.new()
		rotulo.set_anchors_preset(Control.PRESET_FULL_RECT)
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rotulo.add_theme_font_override("font", Visual.fonte_rotulo())
		rotulo.add_theme_color_override("font_color", Color(0.05, 0.09, 0.2))
		rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rotulo)

	func _ready() -> void:
		rotulo.add_theme_font_size_override("font_size", 40 if grande else 22)

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		draw_circle(size * 0.5, r, Color(1.0, 0.82, 0.18))
		draw_arc(size * 0.5, r - 2.0, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0, true)


## A pipinha do logo (losango com as cores do Brasil e a rabiola).
class _Pipinha extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 22.0)
		var p := PackedVector2Array([c + Vector2(0, -18), c + Vector2(15, 0), c + Vector2(0, 20), c + Vector2(-15, 0)])
		draw_colored_polygon(PackedVector2Array([p[0], p[1], c, p[3]]), Color(0.1, 0.65, 0.3))
		draw_colored_polygon(PackedVector2Array([c, p[1], p[2], p[3]]), Color(1.0, 0.82, 0.18))
		draw_circle(c, 5.0, Color(0.15, 0.35, 0.85))
		draw_polyline(PackedVector2Array([p[2], p[2] + Vector2(-6, 8), p[2] + Vector2(4, 16), p[2] + Vector2(-3, 22)]), Color(1, 1, 1, 0.8), 2.0, true)
