extends Control
const E := preload("res://game/ui/estilo_liso.gd")
## D-253: lobby moderno e nosso. O Lucas achou o lobby da D-250 (barra de
## abas em cima, cartões nos cantos) parecido demais com o do Manda Busca e
## pediu algo mais moderno e mais bonito, olhando os jogos de hoje. A base veio
## do que os jogos de celular atuais têm em comum (Brawl Stars, Fortnite,
## Free Fire, Stumble Guys): o cenário e o personagem livres no meio da tela,
## perfil com o anel de nível no canto, um trilho de botões redondos de lado,
## o modo de jogo num cartão ilustrado em cima de um botão JOGAR grande no
## canto de baixo e painéis de vidro escuro com borda fina.
##
## Do PIPA BRASIL, e não de outro jogo:
##   - o cartão do mapa é uma ilustração desenhada na hora (céu da hora
##     escolhida, o Cristo, o mar, a comunidade ou o campo, e pipas no céu);
##   - o vento ao vivo com a seta girando;
##   - o anel de XP em volta do nível e a escada de títulos.
##
## Os botões chamam as mesmas funções de antes (livre.gd: _jogar,
## _trocar_mapa, _trocar_hora, _trocar_graficos, _trocar_som...): a partida
## não muda. Os nomes dos nós que os testes procuram continuam os mesmos
## (AbaJogar, Jogar, Mapa, Configuracoes...).

const Visual := preload("res://game/ui/visual.gd")
const Economia := preload("res://game/loja/economia.gd")
const Bairro := preload("res://game/world/bairro.gd")
const Pessoa := preload("res://game/world/pessoa.gd")
const Camisas := preload("res://game/world/camisas.gd")
const JanelaPerfil := preload("res://game/ui/janela_perfil.gd")   ## D-277
const PaginaAjustes := preload("res://game/ui/pagina_ajustes.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
const Vitrine := preload("res://game/ui/vitrine.gd")   ## D-273
const PaginaMetas := preload("res://game/ui/pagina_metas.gd")   ## D-279
const PaginaPipeiro := preload("res://game/ui/pagina_pipeiro.gd")   ## D-279
var _pag_pipeiro: Control

# D-277: painéis lisos (azul-marinho chapado, cantos pequenos), como os Ajustes e o Perfil
const VIDRO := Color(0.05, 0.055, 0.08, 0.86)   ## D-292: grafite (era verde-petróleo)
const VIDRO_FORTE := Color(0.05, 0.055, 0.08, 0.95)
const BORDA := Color(1, 1, 1, 0.06)
const AMARELO := Color(1.0, 0.45, 0.18)
const LARANJA := Color(1.0, 0.52, 0.1)
const CINZA := Color(0.78, 0.8, 0.86)
const VERDE := Color(0.42, 0.95, 0.55)
const AZUL_VIVO := Color(0.35, 0.72, 1.0)
const MARINHO := Color(0.027, 0.106, 0.11)
const ABAS := [["jogar", "JOGAR", "casa"], ["loja", "LOJA", "loja"], ["mochila", "MOCHILA", "mochila"], ["pipeiro", "PIPEIRO", "camisa"], ["missoes", "MISSÕES", "missao"], ["conquistas", "CONQUISTAS", "trofeu"]]   # D-279: TÍTULOS fica dentro de CONQUISTAS   # D-273: LOJA e MOCHILA

var host: Node
var aba := "jogar"
var _botoes_aba := {}
var _paginas := {}
var _vento: Label
var _seta_vento: _Icone
var _perfil: _Perfil
var _pag_perfil: Control    ## D-276
var _pag_ajustes: Control   ## D-276
var _tempo := 0.0
# JOGAR
var _ilustra: _Ilustracao
var _mapa_nome: Label
var _desc_modo: Label
var _modo_titulo: Label   ## D-301
var _botao_modo: Button   ## D-301: LIVRE / CAMPEONATO
var _linhas_modo := {}
var _missao_dia: Label
var _missao_barra: ProgressBar
var _recorde: Button
var _jogar: _BotaoJogar
# PIPEIRO
var _sel := {}
var _numeros := {}
# MISSÕES / TÍTULOS
# D-273: LOJA, MOCHILA, saldo e o aviso do bônus do dia
var _vitrines := {}
var _saldo: Label
var _toast: Label
var _toast_t := 0.0


func _init(p_host: Node) -> void:
	host = p_host
	name = "PaginaInicial"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("botao_livre")


func _ready() -> void:
	_fundo()
	_topo()
	_trilho()
	_paginas["jogar"] = _pagina_jogar()
	_paginas["loja"] = _pagina_vitrine(true)
	_paginas["mochila"] = _pagina_vitrine(false)
	_pag_pipeiro = PaginaPipeiro.new(host)   # D-279: o pipeiro de verdade e as escolhas à vista
	add_child(_pag_pipeiro)
	_paginas["pipeiro"] = _pag_pipeiro
	_paginas["missoes"] = _pagina_metas("missoes")      # D-279
	_paginas["conquistas"] = _pagina_metas("conquistas")
	mostrar("jogar")
	atualizar()
	_toast = _rotulo("", 30, AMARELO)
	_toast.name = "Aviso"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -360.0
	_toast.offset_right = 360.0
	_toast.offset_top = 84.0
	_toast.offset_bottom = 124.0
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0.02, 0.1, 0.8))
	_toast.modulate.a = 0.0
	add_child(_toast)
	# D-277: PERFIL (janela) e AJUSTES (tela inteira), por cima de tudo
	_pag_perfil = JanelaPerfil.new(host)
	add_child(_pag_perfil)
	_pag_ajustes = PaginaAjustes.new(host)
	add_child(_pag_ajustes)
	var bonus := int(host.get("_bonus_do_dia")) if host != null and host.get("_bonus_do_dia") != null else 0
	if bonus > 0:
		avisar("BÔNUS DO DIA: +%d KCOINS" % bonus)
		host.set("_bonus_do_dia", 0)
	var liga := String(host.get("liga_aviso")) if host != null and host.get("liga_aviso") != null else ""
	if liga != "":
		avisar(liga)   # D-334: a Liga da Semana fechou
		host.set("liga_aviso", "")


## D-273: um aviso que aparece no alto e some.
func avisar(texto: String) -> void:
	if _toast == null:
		return
	_toast.text = texto
	_toast_t = 3.5


# ---------------------------------------------------------------- peças

static func vidro(cor := VIDRO, raio := 18, borda := BORDA) -> StyleBoxFlat:
	return _Estilo.vidro(cor, raio, borda)


func _rotulo(texto: String, tamanho: int, cor := Color.WHITE, anton := true, peso := 600) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Visual.fonte_rotulo() if anton else Visual.fonte_condensada(peso))
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _botao(texto: String, tamanho: int, estilo: StyleBoxFlat, cor_texto := Color.WHITE) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", tamanho)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(estado, cor_texto)
	var claro := estilo.duplicate() as StyleBoxFlat
	claro.bg_color = estilo.bg_color.lightened(0.08)
	var escuro := estilo.duplicate() as StyleBoxFlat
	escuro.bg_color = estilo.bg_color.darkened(0.2)
	b.add_theme_stylebox_override("normal", estilo)
	b.add_theme_stylebox_override("hover", claro)
	b.add_theme_stylebox_override("pressed", escuro)
	b.add_theme_stylebox_override("hover_pressed", escuro)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_to_group("botao_livre")
	return b


func _barra(cor := AMARELO, alto := 8) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, alto)
	var f := StyleBoxFlat.new()
	f.bg_color = Color(1, 1, 1, 0.12)
	f.set_corner_radius_all(alto)
	var c := StyleBoxFlat.new()
	c.bg_color = cor
	c.set_corner_radius_all(alto)
	p.add_theme_stylebox_override("background", f)
	p.add_theme_stylebox_override("fill", c)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Prende `c` num canto da tela: `canto` = "se", "sd", "ie", "id" (superior/
## inferior, esquerda/direita); `pos` = distância das bordas; `tam` = tamanho.
static func ancorar(c: Control, canto: String, pos: Vector2, tam: Vector2) -> void:
	var dir := canto.ends_with("d")
	var baixo := canto.begins_with("i")
	c.anchor_left = 1.0 if dir else 0.0
	c.anchor_right = c.anchor_left
	c.anchor_top = 1.0 if baixo else 0.0
	c.anchor_bottom = c.anchor_top
	c.offset_left = -pos.x - tam.x if dir else pos.x
	c.offset_right = c.offset_left + tam.x
	c.offset_top = -pos.y - tam.y if baixo else pos.y
	c.offset_bottom = c.offset_top + tam.y


func _pagina() -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


## Folha de vidro das abas PIPEIRO, MISSÕES e TÍTULOS (à direita do trilho).
func _folha(pg: Control, titulo: String, sub: String) -> Control:
	var f := Panel.new()
	f.name = "Folha"
	f.anchor_right = 1.0
	f.anchor_bottom = 1.0
	f.offset_left = 128.0
	f.offset_top = 108.0
	f.offset_right = -24.0
	f.offset_bottom = -22.0
	f.add_theme_stylebox_override("panel", vidro(VIDRO_FORTE, 22))
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(f)
	var t := _rotulo(titulo, 44)
	t.position = Vector2(30, 14)
	f.add_child(t)
	var s := _rotulo(sub, 20, CINZA, false, 500)
	s.position = Vector2(32, 72)
	f.add_child(s)
	return f


# ---------------------------------------------------------------- fundo e topo

func _fundo() -> void:
	# o cenário 3D (a sua laje) fica à mostra no meio; só escurece de leve as
	# bordas, onde ficam os painéis. D-292: faixa escura em cima (a barra do
	# perfil e das moedas) e embaixo, como nas telas iniciais dos jogos de ação
	for lado in [[Vector2(0.0, 0.5), Vector2(0.3, 0.5)], [Vector2(0.5, 1.0), Vector2(0.5, 0.7)], [Vector2(0.5, 0.0), Vector2(0.5, 0.2)], [Vector2(1.0, 0.5), Vector2(0.78, 0.5)]]:
		var grad := Gradient.new()
		grad.set_color(0, Color(0.0, 0.01, 0.04, 0.62))
		grad.set_color(1, Color(0.0, 0.02, 0.08, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill_from = lado[0]
		tex.fill_to = lado[1]
		var t := TextureRect.new()
		t.texture = tex
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)


func _topo() -> void:
	# perfil: anel de XP com o nível, título e XP
	_perfil = _Perfil.new()
	_perfil.name = "Perfil"
	# D-276: tocar no cartão abre a página PERFIL
	_perfil.mouse_filter = Control.MOUSE_FILTER_STOP
	_perfil.add_to_group("botao_livre")
	_perfil.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			abrir_perfil())
	ancorar(_perfil, "se", Vector2(20, 14), Vector2(360, 84))
	add_child(_perfil)
	# D-273: o saldo de Kcoins do lado do perfil (tocar abre a LOJA)
	var chip_k := Button.new()
	chip_k.name = "Kcoins"
	chip_k.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		chip_k.add_theme_stylebox_override(st, _Estilo.faixa(Color(0.03, 0.04, 0.07, 0.82) if st == "normal" else Color(0.12, 0.1, 0.08, 0.9), Color(1.0, 0.82, 0.2)))   # D-292
	chip_k.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ancorar(chip_k, "se", Vector2(392, 26), Vector2(210, 60))
	chip_k.add_to_group("botao_livre")
	chip_k.pressed.connect(mostrar.bind("loja"))
	add_child(chip_k)
	var hk := HBoxContainer.new()
	hk.set_anchors_preset(Control.PRESET_FULL_RECT)
	hk.offset_left = 12
	hk.add_theme_constant_override("separation", 8)
	hk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_k.add_child(hk)
	hk.add_child(Vitrine.icone_kcoin(40))
	_saldo = _rotulo("0", 28, AMARELO)
	_saldo.name = "SaldoKcoins"
	_saldo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_saldo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hk.add_child(_saldo)
	var mais := _rotulo("+", 30, VERDE)
	mais.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mais.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hk.add_child(mais)
	# logo no meio, pequeno
	var logo := HBoxContainer.new()
	logo.name = "Logo"
	# D-292: a logo no canto de cima à direita (do lado do vento)
	ancorar(logo, "sd", Vector2(330, 18), Vector2(250, 56))
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.add_theme_constant_override("separation", 8)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	var pipinha := _Pipinha.new()
	pipinha.custom_minimum_size = Vector2(30, 54)
	logo.add_child(pipinha)
	var t1 := _rotulo("PIPA", 40)
	t1.add_theme_constant_override("outline_size", 8)
	t1.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.55))
	logo.add_child(t1)
	var t2 := _rotulo("BRASIL", 40, Color(1.0, 0.84, 0.1))   # a logo fica com o amarelo da bandeira
	t2.add_theme_constant_override("outline_size", 8)
	t2.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.55))
	logo.add_child(t2)
	# à direita: vento ao vivo e configurações
	var aj := Button.new()
	aj.name = "Configuracoes"
	aj.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		aj.add_theme_stylebox_override(st, vidro(Color(0.03, 0.04, 0.07, 0.82) if st == "normal" else Color(0.15, 0.12, 0.08, 0.9), 10, Color(1.0, 0.82, 0.2, 0.5)))   # D-292
	aj.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ancorar(aj, "sd", Vector2(20, 18), Vector2(60, 60))
	aj.add_to_group("botao_livre")
	var ic := _Icone.new("engrenagem", 17.0)
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	aj.add_child(ic)
	# D-276: a engrenagem abre a página AJUSTES do lobby (tocar de novo volta)
	aj.pressed.connect(func() -> void: abrir_ajustes())
	add_child(aj)
	var chip := PanelContainer.new()
	chip.name = "Vento"
	chip.add_theme_stylebox_override("panel", _Estilo.faixa(Color(0.03, 0.04, 0.07, 0.82), Color(0.35, 0.72, 1.0)))   # D-292
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ancorar(chip, "sd", Vector2(92, 18), Vector2(222, 60))
	add_child(chip)
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(hv)
	_seta_vento = _Icone.new("vento", 15.0, AZUL_VIVO)
	_seta_vento.custom_minimum_size = Vector2(34, 34)
	hv.add_child(_seta_vento)
	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", -6)
	vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.add_child(vv)
	vv.add_child(_rotulo("VENTO AO VIVO", 13, CINZA))
	_vento = _rotulo("11,5 m/s", 24, Color.WHITE)
	_vento.name = "VentoAoVivo"
	vv.add_child(_vento)


var _trilho_no: VBoxContainer


func _trilho() -> void:
	var tr := VBoxContainer.new()
	tr.name = "Trilho"
	_trilho_no = tr
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	for a in ABAS:
		var b := _BotaoTrilho.new(String(a[1]), String(a[2]))
		b.name = "Aba" + String(a[0]).capitalize()
		b.pressed.connect(mostrar.bind(String(a[0])))
		tr.add_child(b)
		_botoes_aba[String(a[0])] = b
	_arrumar_trilho(true)


## D-292: na tela inicial o menu da esquerda é uma lista de botões largos
## (ícone e nome, cantos cortados, como nos jogos de ação); nas outras
## páginas volta a ser a coluna estreita de ladrilhos (as páginas começam
## logo depois dela).
func _arrumar_trilho(largo: bool) -> void:
	if _trilho_no == null:
		return
	if largo:
		ancorar(_trilho_no, "se", Vector2(20, 206), Vector2(250, ABAS.size() * 60))
		_trilho_no.add_theme_constant_override("separation", 8)
	else:
		ancorar(_trilho_no, "se", Vector2(20, 112), Vector2(92, ABAS.size() * 90))
		_trilho_no.add_theme_constant_override("separation", 2)
	for b in _trilho_no.get_children():
		var bt := b as _BotaoTrilho
		bt.largo = largo
		bt.custom_minimum_size = Vector2(250, 52) if largo else Vector2(92, 88)
		bt.queue_redraw()


func mostrar(qual: String) -> void:
	# D-277: PERFIL e AJUSTES abrem por cima da página que está aberta
	if qual == "perfil":
		abrir_perfil()
		return
	if qual == "ajustes":
		abrir_ajustes()
		return
	if _pag_perfil != null and _pag_perfil.visible:
		_pag_perfil.call("fechar")
	if _pag_ajustes != null:
		_pag_ajustes.visible = false
	if qual == "titulos":
		qual = "conquistas"
		if _metas.has("conquistas"):
			(_metas["conquistas"] as Control).set("parte", "titulos")
	aba = qual
	_arrumar_trilho(qual == "jogar")
	for k in _paginas:
		(_paginas[k] as Control).visible = k == qual
	for k in _botoes_aba:
		var b: _BotaoTrilho = _botoes_aba[k]
		b.ativo = k == qual
		b.queue_redraw()
	if qual == "missoes" or qual == "conquistas" or qual == "pipeiro":
		atualizar()
	if _vitrines.has(qual):
		(_vitrines[qual] as Control).call("recarregar")


# ---------------------------------------------------------------- D-276: PERFIL e AJUSTES

## Abre os AJUSTES já numa parte.
func abrir_ajustes(parte := "") -> void:
	if _pag_perfil != null and _pag_perfil.visible:
		_pag_perfil.call("fechar")
	if _pag_ajustes != null:
		_pag_ajustes.call("abrir", parte)


func abrir_perfil() -> void:
	if _pag_ajustes != null:
		_pag_ajustes.visible = false
	atualizar()
	if _pag_perfil != null:
		_pag_perfil.call("abrir")


# ---------------------------------------------------------------- JOGAR

func _pagina_jogar() -> Control:
	var pg := _pagina()
	pg.name = "Jogar"
	# D-354: tocar no pipeiro (no meio da tela) abre a roda de emotes
	var toque := Control.new()
	toque.name = "ToqueNoPipeiro"
	toque.anchor_left = 0.36
	toque.anchor_right = 0.64
	toque.anchor_top = 0.16
	toque.anchor_bottom = 0.9
	toque.mouse_filter = Control.MOUSE_FILTER_STOP
	var de := [Vector2.INF]
	toque.gui_input.connect(func(ev: InputEvent) -> void:
		var aperto := (ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or ev is InputEventScreenTouch
		if not aperto:
			return
		if ev.pressed:
			de[0] = ev.position
		elif de[0].is_finite() and (ev.position - de[0]).length() < 24.0:
			de[0] = Vector2.INF
			host.call("_abrir_emotes"))
	pg.add_child(toque)
	# canto de baixo à direita: o cartão do mapa, as escolhas e o JOGAR
	var largura := 430.0
	_jogar = _BotaoJogar.new()
	_jogar.name = "Jogar"
	ancorar(_jogar, "id", Vector2(24, 20), Vector2(largura, 104))
	_jogar.pressed.connect(func() -> void: host.call("_jogar"))
	pg.add_child(_jogar)
	# D-292: as escolhas (hora, câmera, gráficos, som) numa coluna à direita
	var pilulas := VBoxContainer.new()
	pilulas.name = "Escolhas"
	ancorar(pilulas, "sd", Vector2(20, 96), Vector2(170, 4 * 60))
	pilulas.add_theme_constant_override("separation", 6)
	pg.add_child(pilulas)
	for par in [["Hora", "_trocar_hora", "sol"], ["Camera", "", "camera"], ["Graficos", "_trocar_graficos", "graficos"], ["Som", "_trocar_som", "som"]]:
		var b := _Pilula.new(String(par[2]))
		b.name = String(par[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var fn := String(par[1])
		if fn == "":
			b.pressed.connect(func() -> void:
				if host.has_method("_alternar_camera"):
					host.call("_alternar_camera")   # D-276: fica salvo
				else:
					host.set("_primeira_pessoa", not bool(host.get("_primeira_pessoa")))
				atualizar())
		else:
			b.pressed.connect(func() -> void:
				host.call(fn))
		pilulas.add_child(b)
		_linhas_modo[String(par[0])] = b
	# o cartão do mapa (tocar troca o mapa)
	var card := Button.new()
	card.name = "Mapa"
	card.focus_mode = Control.FOCUS_NONE
	card.flat = true
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		card.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	ancorar(card, "id", Vector2(24, 136), Vector2(largura, 210))
	card.add_to_group("botao_livre")
	card.pressed.connect(func() -> void: host.call("_trocar_mapa"))
	pg.add_child(card)
	_ilustra = _Ilustracao.new()
	_ilustra.name = "Ilustracao"
	_ilustra.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(_ilustra)
	# D-301: o modo de jogo (toque troca: livre ou campeonato 5 contra 5)
	# (um botão em cima do cartão do mapa; o cartão continua trocando o mapa)
	_botao_modo = _botao("MODO LIVRE   ⇄", 17, _Estilo.faixa(Color(0.02, 0.03, 0.06, 0.82), Color(1.0, 0.55, 0.15)), Color.WHITE)
	_botao_modo.name = "ModoJogo"
	_botao_modo.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_botao_modo.position = Vector2(12, 8)
	_botao_modo.size = Vector2(250, 34)
	_botao_modo.pressed.connect(func() -> void:
		if host.has_method("_trocar_modo_jogo"):
			host.call("_trocar_modo_jogo"))
	var modo := _rotulo("", 15, Color(1, 1, 1, 0.92))
	modo.visible = false
	_modo_titulo = modo
	modo.position = Vector2(20, 14)
	modo.add_theme_constant_override("outline_size", 6)
	modo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45))
	card.add_child(modo)
	card.add_child(_botao_modo)
	_mapa_nome = _rotulo("BAIRRO", 64)
	_mapa_nome.name = "NomeMapa"
	_mapa_nome.position = Vector2(18, 98)
	_mapa_nome.add_theme_constant_override("outline_size", 12)
	_mapa_nome.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.6))
	card.add_child(_mapa_nome)
	_desc_modo = _rotulo("", 15, Color(1, 1, 1, 0.95), false, 600)
	_desc_modo.position = Vector2(20, 176)
	_desc_modo.size = Vector2(largura - 90, 24)
	_desc_modo.clip_text = true
	_desc_modo.add_theme_constant_override("outline_size", 6)
	_desc_modo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	card.add_child(_desc_modo)
	var troca := _rotulo("TROCAR ›", 16, MARINHO)
	troca.name = "TrocarMapa"
	troca.position = Vector2(largura - 96, 172)
	card.add_child(troca)
	# canto de baixo à esquerda: missão do dia e recorde
	var mis := PanelContainer.new()
	mis.name = "MissaoDoDia"
	mis.add_theme_stylebox_override("panel", _Estilo.faixa(Color(0.02, 0.03, 0.06, 0.82), Color(0.3, 0.88, 0.55)))
	# D-292: a missão do dia vira o "banner" de cima, à esquerda
	ancorar(mis, "se", Vector2(20, 104), Vector2(330, 92))
	mis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(mis)
	var vm := VBoxContainer.new()
	vm.add_theme_constant_override("separation", 2)
	vm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mis.add_child(vm)
	vm.add_child(_rotulo("MISSÃO DO DIA", 16, VERDE))
	_missao_dia = _rotulo("Coloque a pipa no alto", 24, Color.WHITE, false, 600)
	_missao_dia.clip_text = true
	vm.add_child(_missao_dia)
	_missao_barra = _barra(VERDE, 8)
	vm.add_child(_missao_barra)
	_recorde = _botao("MEU RECORDE", 18, _Estilo.faixa(Color(0.02, 0.03, 0.06, 0.78), Color(1.0, 0.82, 0.2)), Color.WHITE)
	_recorde.name = "Recorde"
	_recorde.alignment = HORIZONTAL_ALIGNMENT_LEFT
	ancorar(_recorde, "ie", Vector2(20, 22), Vector2(330, 50))
	_recorde.pressed.connect(func() -> void: abrir_perfil())   # D-279: os números estão no Perfil
	pg.add_child(_recorde)
	return pg


# ---------------------------------------------------------------- LOJA e MOCHILA (D-273)

func _pagina_vitrine(loja: bool) -> Control:
	var pg := _pagina()
	pg.name = "PaginaLoja" if loja else "PaginaMochila"
	var f := Panel.new()
	f.name = "Folha"
	f.anchor_right = 1.0
	f.anchor_bottom = 1.0
	f.offset_left = 128.0
	f.offset_top = 104.0
	f.offset_right = -24.0
	f.offset_bottom = -18.0
	f.add_theme_stylebox_override("panel", vidro(VIDRO_FORTE, 22))
	pg.add_child(f)
	var v: Control = Vitrine.new(host, loja)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22.0
	v.offset_top = 14.0
	v.offset_right = -22.0
	v.offset_bottom = -14.0
	f.add_child(v)
	_vitrines["loja" if loja else "mochila"] = v
	return pg


# ---------------------------------------------------------------- PIPEIRO

# ---------------------------------------------------------------- D-279: MISSÕES e CONQUISTAS

var _metas := {}


func _pagina_metas(modo: String) -> Control:
	var pg := _pagina()
	pg.name = "Missoes" if modo == "missoes" else "Conquistas"
	var f := _folha(pg, "MISSÕES" if modo == "missoes" else "CONQUISTAS",
		"Desafio da semana, diárias e a sequência. Tudo dá Kcoins." if modo == "missoes" else "Metas grandes: chegou, resgate o prêmio.")
	var m: Control = PaginaMetas.new(host, modo)
	m.anchor_right = 1.0
	m.anchor_bottom = 1.0
	m.offset_left = 30.0
	m.offset_top = 108.0
	m.offset_right = -30.0
	m.offset_bottom = -16.0
	f.add_child(m)
	_metas[modo] = m
	return pg


# ---------------------------------------------------------------- dados

func _economia() -> Object:
	return host.get("economia")


func atualizar() -> void:
	if host == null or _mapa_nome == null:
		return
	var eco := _economia()
	var xp := int(eco.get("xp")) if eco != null else 0
	var nv := Economia.nivel_de(xp)
	var no_nivel := Economia.xp_no_nivel(xp)
	var precisa := Economia.xp_do_nivel(nv)
	_perfil.nivel = nv
	_perfil.fracao = clampf(float(no_nivel) / maxf(float(precisa), 1.0), 0.0, 1.0)
	_perfil.titulo = (String(host.call("titulo_atual")) if host.has_method("titulo_atual") else Economia.titulo(nv)).to_upper()
	_perfil.xp_txt = "%d / %d XP" % [no_nivel, precisa]
	_perfil.nome = String(host.get("nome_pipeiro")) if host.get("nome_pipeiro") != null else ""
	if host.get("ICONES") != null:
		_perfil.icone = String(host.get("ICONES")[int(host.get("meu_icone"))])
		_perfil.cor = host.get("CORES_ICONE")[int(host.get("minha_cor_icone"))]
	_perfil.queue_redraw()
	if _pag_ajustes != null and _pag_ajustes.visible:
		_pag_ajustes.call("atualizar")
	if _saldo != null and eco != null:
		_saldo.text = Economia.kc(int(eco.get("kcoins")))
	# modo
	var mapa := String(host.get("_mapa"))
	var hora := String(host.get("_hora"))
	_mapa_nome.text = String(Bairro.NOMES_MAPAS.get(mapa, mapa)).to_upper()
	var descs := {"bairro": "Lajes, ruas e o Cristo no fundo.",
		"praia": "Vento do mar, areia e calçadão.",
		"morro": "A laje lá no alto, com a cidade toda.",
		"campo": "Várzea com espaço de sobra pra correr."}
	_desc_modo.text = String(descs.get(mapa, ""))
	# D-301: campeonato 5 contra 5
	var camp := bool(host.get("_campeonato")) if host.get("_campeonato") != null else false
	if _botao_modo != null:
		_botao_modo.text = "CAMPEONATO 5 × 5   ⇄" if camp else "MODO LIVRE   ⇄"
	if camp:
		_desc_modo.text = "Seu time × time vermelho: 50 cortes ganha."
	_ilustra.mapa = mapa
	_ilustra.hora = hora
	_ilustra.queue_redraw()
	var nome_hora := "DIA E NOITE" if hora == "ciclo" else String(Ambiente.HORAS[hora]["nome"]).to_upper() if Ambiente.HORAS.has(hora) else hora.to_upper()
	(_linhas_modo["Hora"] as _Pilula).definir("HORA", nome_hora)
	(_linhas_modo["Camera"] as _Pilula).definir("CÂMERA", "OLHOS" if bool(host.get("_primeira_pessoa")) else "ATRÁS")
	var consts: Dictionary = host.get_script().get_script_constant_map()
	var nomes_g: Dictionary = consts.get("NOMES_GRAFICOS", {})
	var g := String(host.get("_graficos"))
	(_linhas_modo["Graficos"] as _Pilula).definir("GRÁFICOS", String(nomes_g.get(g, g)).get_slice(" ", 0).to_upper())
	var nomes_s: Array = consts.get("NOMES_SOM", [])
	var ns := int(host.get("_nivel_som"))
	(_linhas_modo["Som"] as _Pilula).definir("SOM", String(nomes_s[ns]).to_upper() if ns < nomes_s.size() else "")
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
	_recorde.text = "RECORDE:  %d CORTES  ·  %d APARADAS  ›" % [int(est.get("cortes", 0)), int(est.get("aparadas", 0))]
	# pipeiro
	if not _sel.is_empty():
		_sel["Camisa"].text = String(Pessoa.visual(int(host.get("_meu_time")))["nome"])
		_sel["Bone"].text = String(Pessoa.BONES[int(host.get("_meu_bone"))][0])
		_sel["Cordao"].text = String(Pessoa.CORDOES[int(host.get("_meu_cordao"))][0])
		_sel["Pele"].text = String(Pessoa.TONS[int(host.get("_minha_pele"))][0])
		for k in _numeros:
			(_numeros[k] as Label).text = str(int(est.get(k, 0)))
	if aba == "pipeiro" and _pag_pipeiro != null:
		_pag_pipeiro.call("atualizar")
	# D-279: missões e conquistas (páginas novas)
	if _metas.has(aba):
		(_metas[aba] as Control).call("atualizar")
	# o aviso de conquista pronta no trilho
	if ms != null and _botoes_aba.has("conquistas") and host.has_method("ctx_conquistas"):
		var prontas: int = (ms.call("para_resgatar", host.call("ctx_conquistas")) as Array).size()
		var bt: _BotaoTrilho = _botoes_aba["conquistas"]
		if bt.alerta != prontas:
			bt.alerta = prontas
			bt.queue_redraw()


func _process(delta: float) -> void:
	if not visible or _vento == null:
		return
	_tempo += delta
	if _toast != null:
		_toast_t = maxf(_toast_t - delta, 0.0)
		_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)
	if _saldo != null and int(_tempo * 4.0) != int((_tempo - delta) * 4.0):
		var eco: Object = _economia()
		if eco != null:
			_saldo.text = Economia.kc(int(eco.get("kcoins")))
	if _jogar != null:
		_jogar.brilho = 0.5 + 0.5 * sin(_tempo * 2.6)
		_jogar.queue_redraw()
	var modo: Object = host.get("modo")
	if modo == null:
		return
	var w: Object = (modo.get("world") as Object).get("wind") if modo.get("world") != null else null
	if w != null:
		var t := float((modo.get("world") as Object).get("time"))
		var v := float(w.call("base_speed", t)) * pow(20.0 / 10.0, 0.14)
		_vento.text = ("%.1f m/s" % v).replace(".", ",")
		if _seta_vento != null:
			_seta_vento.balanco = sin(_tempo * 1.7) * 0.25
			_seta_vento.queue_redraw()


# ---------------------------------------------------------------- desenhos

## O vidro escuro dos painéis (as classes de dentro também usam).
class _Estilo:
	## D-292: painel escuro de canto cortado com a beirada colorida à
	## esquerda (o jeito dos painéis das telas iniciais dos jogos de ação)
	static func faixa(cor: Color, beira: Color) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = cor
		sb.border_color = beira
		sb.border_width_left = 5
		sb.border_width_bottom = 2
		sb.border_blend = false
		sb.corner_radius_top_right = 2
		sb.corner_radius_bottom_right = 2
		sb.skew = Vector2(-0.18, 0.0)
		sb.anti_aliasing = true
		sb.shadow_color = Color(0, 0, 0, 0.3)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(2, 3)
		sb.content_margin_left = 20
		sb.content_margin_right = 16
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		return sb

	static func vidro(cor := Color(0.05, 0.055, 0.08, 0.86), raio := 18, borda := Color(1, 1, 1, 0.06)) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = cor
		# D-277: cantos pequenos nos painéis; pílulas e círculos continuam redondos
		sb.set_corner_radius_all(raio if raio >= 30 else mini(raio, 8))
		sb.anti_aliasing = true
		sb.border_color = borda
		sb.set_border_width_all(1)
		sb.shadow_color = Color(0, 0, 0, 0.14)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 4)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		return sb


## Um ícone do Visual (ou um dos daqui) no meio do controle.
class _Icone extends Control:
	var nome := ""
	var raio := 16.0
	var cor := Color.WHITE
	var balanco := 0.0

	func _init(p_nome := "", p_raio := 16.0, p_cor := Color.WHITE) -> void:
		nome = p_nome
		raio = p_raio
		cor = p_cor
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		match nome:
			"casa":
				var r := raio
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, -r * 0.05), c + Vector2(-r, -r * 0.05)]), cor)
				draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.1), Vector2(r * 1.4, r * 0.95)), cor)
				draw_rect(Rect2(c + Vector2(-r * 0.2, r * 0.3), Vector2(r * 0.4, r * 0.55)), Color(0.027, 0.106, 0.11))
			"missao":
				var r := raio
				var sb := StyleBoxFlat.new()
				sb.bg_color = cor
				sb.set_corner_radius_all(int(r * 0.25))
				sb.anti_aliasing = true
				draw_style_box(sb, Rect2(c + Vector2(-r * 0.75, -r * 0.9), Vector2(r * 1.5, r * 1.85)))
				for k in 3:
					var y := -r * 0.45 + k * r * 0.5
					draw_polyline(PackedVector2Array([c + Vector2(-r * 0.5, y), c + Vector2(-r * 0.32, y + r * 0.16), c + Vector2(-r * 0.05, y - r * 0.14)]), Color(0.027, 0.106, 0.11), r * 0.13, true)
					draw_line(c + Vector2(r * 0.08, y), c + Vector2(r * 0.55, y), Color(0.027, 0.106, 0.11), r * 0.12, true)
			"vento":
				# três linhas de vento com a ponta virando; balança
				draw_set_transform(c, balanco, Vector2.ONE)
				for k in 3:
					var y := -raio * 0.55 + k * raio * 0.55
					var w := raio * (1.7 - 0.35 * absf(k - 1))
					draw_line(Vector2(-raio, y), Vector2(-raio + w, y), cor, raio * 0.2, true)
					draw_arc(Vector2(-raio + w, y - raio * 0.22), raio * 0.22, PI * 0.5, PI * 2.0, 10, cor, raio * 0.18, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_:
				Visual.icone(self, nome, c, raio, cor)


## Botão redondo do trilho da esquerda: ícone num círculo de vidro e o nome
## embaixo. O escolhido fica amarelo, com o anel e um brilho.
class _BotaoTrilho extends Button:
	var rotulo := ""
	var icone := ""
	var ativo := false
	var alerta := 0   ## D-279: quantas conquistas prontas (bolinha com o número)
	var largo := false   ## D-292: na tela inicial, botão largo com o nome do lado

	func _fundo() -> Color:
		if largo:
			return Color(1.0, 0.62, 0.12) if ativo else Color(0.03, 0.04, 0.07)
		return Color(1.0, 0.45, 0.18) if ativo else Color(0.14, 0.15, 0.2)

	func _init(p_rotulo: String, p_icone: String) -> void:
		rotulo = p_rotulo
		icone = p_icone
		flat = true
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 34.0)
		if largo:
			# D-292: faixa escura de canto cortado, beirada laranja à esquerda,
			# o ícone num quadradinho e o nome do lado (escolhido: laranja)
			var w := size.x
			var h := size.y
			var corte := 14.0
			var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - corte, h), Vector2(0, h)])
			draw_colored_polygon(PackedVector2Array([Vector2(3, 4), Vector2(w + 3, 4), Vector2(w - corte + 3, h + 4), Vector2(3, h + 4)]), Color(0, 0, 0, 0.35))
			draw_colored_polygon(pts, _fundo() if ativo else Color(0.03, 0.04, 0.07, 0.78))
			if ativo:
				draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - corte * 0.5, h * 0.5), Vector2(0, h * 0.5)]), Color(1, 1, 1, 0.16))
			draw_rect(Rect2(0, 0, 5, h), Color(1.0, 0.82, 0.2) if not ativo else Color(0.55, 0.22, 0.02))
			draw_polyline(PackedVector2Array([Vector2(w, 0), Vector2(w - corte, h)]), Color(1, 1, 1, 0.12), 1.0, true)
			c = Vector2(34.0, h * 0.5)
			var antes := ativo
			_desenhar_icone(c, Color(0.06, 0.05, 0.08) if ativo else Color(1.0, 0.82, 0.2), 13.0)
			ativo = antes
			var fl := Visual.fonte_rotulo()
			var tam := 22
			var pt := Vector2(62.0, h * 0.5 + tam * 0.36)
			if not ativo:
				draw_string_outline(fl, pt, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.6))
			draw_string(fl, pt, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.06, 0.05, 0.08) if ativo else Color.WHITE)
			if alerta > 0:
				var cb2 := Vector2(w - corte - 16.0, h * 0.5)
				draw_circle(cb2, 12.0, Color(0.93, 0.2, 0.25))
				var sa2 := str(mini(alerta, 9))
				var wa2 := fl.get_string_size(sa2, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				draw_string(fl, cb2 + Vector2(-wa2 * 0.5, 6.0), sa2, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
			return
		# D-282: ladrilho arredondado em relevo (beirada embaixo), maior; o
		# escolhido laranja com brilho em volta
		var tile := Rect2(c - Vector2(33, 32), Vector2(66, 64))
		if ativo:
			var glow := StyleBoxFlat.new()
			glow.bg_color = Color(1.0, 0.45, 0.18, 0.0)
			glow.set_corner_radius_all(22)
			glow.shadow_color = Color(1.0, 0.5, 0.2, 0.55)
			glow.shadow_size = 12
			draw_style_box(glow, tile)
		draw_style_box(E.caixa_botao(Color(1.0, 0.45, 0.18) if ativo else Color(0.14, 0.15, 0.2, 0.95), false, 20), tile)
		c.y -= 2.0
		_desenhar_icone(c, Color.WHITE, 15.0)
		var f := Visual.fonte_rotulo()
		var w := f.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var p := Vector2(size.x * 0.5 - w * 0.5, 86.0)
		draw_string_outline(f, p, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0, 0.02, 0.08, 0.7))
		draw_string(f, p, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.55, 0.25) if ativo else Color.WHITE)
		if alerta > 0:
			var cb := c + Vector2(28.0, -26.0)
			draw_circle(cb, 12.0, Color(0.93, 0.2, 0.25))
			var sa := str(mini(alerta, 9))
			var wa := f.get_string_size(sa, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(f, cb + Vector2(-wa * 0.5, 6.0), sa, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)



	## o desenho do ícone da aba (no ladrilho ou no botão largo)
	func _desenhar_icone(c: Vector2, cor_i: Color, tam: float) -> void:
		match icone:
			"casa":
				var r := tam
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, -r * 0.05), c + Vector2(-r, -r * 0.05)]), cor_i)
				draw_rect(Rect2(c + Vector2(-r * 0.7, -r * 0.1), Vector2(r * 1.4, r * 0.95)), cor_i)
				draw_rect(Rect2(c + Vector2(-r * 0.2, r * 0.3), Vector2(r * 0.4, r * 0.55)), _fundo())
			"missao":
				var r := tam * 0.94
				var sb := StyleBoxFlat.new()
				sb.bg_color = cor_i
				sb.set_corner_radius_all(3)
				sb.anti_aliasing = true
				draw_style_box(sb, Rect2(c + Vector2(-r * 0.75, -r * 0.9), Vector2(r * 1.5, r * 1.85)))
				var fundo := _fundo()
				for k in 3:
					var y := -r * 0.45 + k * r * 0.5
					draw_polyline(PackedVector2Array([c + Vector2(-r * 0.5, y), c + Vector2(-r * 0.32, y + r * 0.16), c + Vector2(-r * 0.05, y - r * 0.14)]), fundo, 2.0, true)
					draw_line(c + Vector2(r * 0.08, y), c + Vector2(r * 0.55, y), fundo, 2.0, true)
			"loja":
				# D-273: a lojinha (toldo listrado e a vitrine)
				var r := tam
				var fundo2 := _fundo()
				draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.1), Vector2(r * 1.6, r)), cor_i)
				for k in 4:
					var x0 := -r + k * r * 0.5
					draw_colored_polygon(PackedVector2Array([c + Vector2(x0, -r * 0.75), c + Vector2(x0 + r * 0.5, -r * 0.75), c + Vector2(x0 + r * 0.5, -r * 0.2), c + Vector2(x0, -r * 0.2)]), cor_i if k % 2 == 0 else Color(1.0, 0.45, 0.35))
				draw_rect(Rect2(c + Vector2(-r * 0.5, r * 0.15), Vector2(r * 0.45, r * 0.7)), fundo2)
				draw_rect(Rect2(c + Vector2(r * 0.15, r * 0.15), Vector2(r * 0.45, r * 0.4)), fundo2)
			"mochila":
				# D-273: mochila com bolso e alça
				var r := tam
				var fundo3 := _fundo()
				draw_arc(c + Vector2(0, -r * 0.75), r * 0.35, PI, TAU, 16, cor_i, 3.0, true)
				var sb2 := StyleBoxFlat.new()
				sb2.bg_color = cor_i
				sb2.set_corner_radius_all(6)
				sb2.anti_aliasing = true
				draw_style_box(sb2, Rect2(c + Vector2(-r * 0.75, -r * 0.75), Vector2(r * 1.5, r * 1.7)))
				var sb3 := StyleBoxFlat.new()
				sb3.bg_color = fundo3
				sb3.set_corner_radius_all(3)
				draw_style_box(sb3, Rect2(c + Vector2(-r * 0.45, r * 0.1), Vector2(r * 0.9, r * 0.6)))
				draw_line(c + Vector2(-r * 0.75, -r * 0.2), c + Vector2(r * 0.75, -r * 0.2), fundo3, 2.0)
			_:
				Visual.icone(self, icone, c, tam, cor_i)


## Perfil no canto de cima: o nível num disco amarelo com o anel de XP em
## volta, o título e o XP.
class _Perfil extends Control:
	var nivel := 1
	var fracao := 0.0
	var titulo := ""
	var xp_txt := ""
	var nome := ""
	var icone := "pipa"
	var cor := Color(0.2, 0.62, 0.98)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		# D-277: o avatar (ícone e cor escolhidos no Perfil) com o anel de XP e
		# o nível; ao lado o nome, o título e o XP
		# D-292: painel escuro de canto cortado, com a beirada laranja
		var w0 := size.x
		var h0 := size.y
		draw_colored_polygon(PackedVector2Array([Vector2(3, 4), Vector2(w0 + 3, 4), Vector2(w0 - 18 + 3, h0 + 4), Vector2(3, h0 + 4)]), Color(0, 0, 0, 0.35))
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w0, 0), Vector2(w0 - 18, h0), Vector2(0, h0)]), Color(0.03, 0.04, 0.07, 0.82))
		draw_rect(Rect2(0, h0 - 3, w0 - 18, 3), Color(1.0, 0.62, 0.12))
		var c := Vector2(size.y * 0.5, size.y * 0.5 - 2.0)
		var r := size.y * 0.5 - 8.0
		draw_arc(c, r, 0.0, TAU, 64, Color(1, 1, 1, 0.14), 5.0, true)
		if fracao > 0.0:
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * fracao, 64, Color(1.0, 0.45, 0.18), 5.0, true)
		draw_circle(c, r - 6.0, cor)
		Visual.icone(self, icone, c, (r - 6.0) * 0.42, Color(0.027, 0.106, 0.11))
		var f := Visual.fonte_rotulo()
		var s := str(nivel)
		var w := maxf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 12.0, 26.0)
		var nb := Rect2(c.x - w * 0.5, size.y - 22.0, w, 20.0)
		draw_style_box(_Estilo.vidro(Color(1.0, 0.45, 0.18), 6, Color(0, 0, 0, 0)), nb)
		draw_string(f, Vector2(nb.position.x + (w - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x) * 0.5, nb.end.y - 3.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.027, 0.106, 0.11))
		var x := size.y + 6.0
		var mostra := nome.to_upper() if nome != "" else titulo
		draw_string(f, Vector2(x, 36.0), mostra, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 12.0, 26, Color.WHITE)
		var fc := Visual.fonte_condensada(600)
		var linha2 := titulo if nome != "" else ""
		var lw := fc.get_string_size(linha2, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(fc, Vector2(x, 62.0), linha2, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 12.0, 17, Color(1.0, 0.45, 0.18))
		draw_string(fc, Vector2(x + (lw + 10.0 if linha2 != "" else 0.0), 62.0), xp_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - lw - 22.0, 16, Color(0.72, 0.84, 0.82))


## Escolha do modo numa pílula de vidro: ícone, nome pequeno e o valor.
class _Pilula extends Button:
	var icone := ""
	var nome := ""
	var valor := ""

	func _init(p_icone: String) -> void:
		icone = p_icone
		focus_mode = Control.FOCUS_NONE
		var sb := _Estilo.faixa(Color(0.03, 0.04, 0.07, 0.8), Color(1.0, 0.62, 0.12))   # D-292
		var sb2 := _Estilo.faixa(Color(0.12, 0.1, 0.08, 0.9), Color(1.0, 0.82, 0.2))
		for st in ["normal", "focus"]:
			add_theme_stylebox_override(st, sb)
		for st in ["hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(st, sb2)
		add_to_group("botao_livre")

	func definir(p_nome: String, p_valor: String) -> void:
		nome = p_nome
		valor = p_valor
		text = ""
		queue_redraw()

	func _draw() -> void:
		Visual.icone(self, icone, Vector2(26.0, size.y * 0.5), 10.0, Color(1.0, 0.82, 0.2))
		var f := Visual.fonte_rotulo()
		draw_string(f, Vector2(42.0, 22.0), nome, HORIZONTAL_ALIGNMENT_LEFT, size.x - 46.0, 12, Color(0.78, 0.8, 0.86))
		# D-263: texto comprido ("DIA E NOITE") diminui a letra em vez de sair cortado
		var cabe := size.x - 56.0
		var tam := 16
		while tam > 10 and f.get_string_size(valor, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > cabe:
			tam -= 1
		draw_string(f, Vector2(42.0, 42.0), valor, HORIZONTAL_ALIGNMENT_LEFT, size.x - 46.0, tam, Color.WHITE)


## O botão JOGAR: degradê do amarelo ao laranja, brilho por cima e um halo
## que pulsa devagar.
class _BotaoJogar extends Button:
	var brilho := 0.0

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		# D-292: o botão de começar das telas iniciais dos jogos de ação:
		# amarelo forte, de cantos cortados (inclinado), com um brilho que
		# passa e o halo pulsando
		var w := size.x
		var h := size.y - 8.0
		var corte := 26.0
		var apertado := button_pressed or is_pressed()
		var d := 3.0 if apertado else 0.0
		var forma := func(dy: float, enc := 0.0) -> PackedVector2Array:
			return PackedVector2Array([Vector2(corte + enc, dy + enc), Vector2(w - enc, dy + enc), Vector2(w - corte - enc, dy + h - enc), Vector2(enc, dy + h - enc)])
		# halo
		var halo_a := 0.18 + 0.22 * brilho
		for k in 3:
			var e := 6.0 + k * 5.0
			draw_colored_polygon(PackedVector2Array([Vector2(corte - e, -e), Vector2(w + e, -e), Vector2(w - corte + e, h + e), Vector2(-e, h + e)]), Color(1.0, 0.75, 0.15, halo_a / (k + 1.5)))
		# beirada de baixo (relevo)
		draw_colored_polygon(forma.call(8.0), Color(0.62, 0.32, 0.02))
		# corpo em degradê (amarelo em cima, laranja embaixo)
		var faixas := 12
		for k in faixas:
			var t0 := float(k) / faixas
			var t1 := float(k + 1) / faixas
			var y0 := d + h * t0
			var y1 := d + h * t1
			var x0a := corte * (1.0 - t0)
			var x0b := corte * (1.0 - t1)
			var cor := Color(1.0, 0.88, 0.22).lerp(Color(1.0, 0.6, 0.08), (t0 + t1) * 0.5)
			draw_colored_polygon(PackedVector2Array([Vector2(x0a, y0), Vector2(w - corte * t0, y0), Vector2(w - corte * t1, y1 + 0.5), Vector2(x0b, y1 + 0.5)]), cor)
		# brilho que passa (uma faixa inclinada clara)
		var passe := fmod(Time.get_ticks_msec() / 1000.0 * 0.35, 1.6) - 0.3
		var xb := passe * (w + 120.0) - 60.0
		var faixa := PackedVector2Array()
		for p in [Vector2(xb, d), Vector2(xb + 40.0, d), Vector2(xb + 40.0 - corte, d + h), Vector2(xb - corte, d + h)]:
			faixa.append(Vector2(clampf(p.x, 0.0, w), p.y))
		if xb > 0.0 and xb < w:
			draw_colored_polygon(faixa, Color(1, 1, 1, 0.22))
		# o contorno escuro
		var contorno: PackedVector2Array = forma.call(d)
		contorno.append(contorno[0])
		draw_polyline(contorno, Color(0.35, 0.16, 0.0, 0.85), 3.0, true)
		var f := Visual.fonte_rotulo()
		var s := "JOGAR"
		var tam := 60
		var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var meio := d + h * 0.5
		var p := Vector2(w * 0.5 - tw * 0.5 - 22.0, meio + tam * 0.36)
		draw_string(f, p + Vector2(0, 3), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.6, 0.3, 0.0, 0.4))
		draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.08, 0.06, 0.06))
		var cp := Vector2(p.x + tw + 40.0, meio)
		draw_colored_polygon(PackedVector2Array([cp + Vector2(-12, -18), cp + Vector2(16, 0), cp + Vector2(-12, 18)]), Color(0.08, 0.06, 0.06))


## O cartão do mapa: uma ilustração desenhada na hora (céu da hora
## escolhida, o cenário de cada mapa e pipas no céu), com os cantos redondos.
class _Ilustracao extends Control:
	var mapa := "bairro"
	var hora := "manha"
	var _forma := PackedVector2Array()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _poly(pts: PackedVector2Array, cor: Color) -> void:
		for p in Geometry2D.intersect_polygons(pts, _forma):
			if (p as PackedVector2Array).size() >= 3 and not Geometry2D.is_polygon_clockwise(p):
				draw_colored_polygon(p, cor)
			elif (p as PackedVector2Array).size() >= 3:
				draw_colored_polygon(p, cor)

	func _ret(r: Rect2, cor: Color) -> void:
		_poly(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), cor)

	func _forma_redonda(raio: float) -> void:
		_forma = PackedVector2Array()
		var cantos := [[Vector2(size.x - raio, raio), -PI * 0.5], [Vector2(size.x - raio, size.y - raio), 0.0],
			[Vector2(raio, size.y - raio), PI * 0.5], [Vector2(raio, raio), PI]]
		for cc in cantos:
			for k in 7:
				var a := float(cc[1]) + PI * 0.5 * float(k) / 6.0
				_forma.append((cc[0] as Vector2) + Vector2.from_angle(a) * raio)

	func _ceu() -> Array:
		match hora:
			"por_do_sol":
				return [Color(0.35, 0.2, 0.55), Color(1.0, 0.5, 0.3), Color(1.0, 0.78, 0.4)]
			"noite":
				return [Color(0.02, 0.04, 0.14), Color(0.08, 0.12, 0.3), Color(0.98, 0.95, 0.85)]
			"meio_dia":
				return [Color(0.15, 0.45, 0.92), Color(0.55, 0.8, 1.0), Color(1.0, 1.0, 0.9)]
			_:
				return [Color(0.2, 0.5, 0.95), Color(0.65, 0.85, 1.0), Color(1.0, 0.96, 0.75)]

	func _draw() -> void:
		if size.x < 10.0:
			return
		_forma_redonda(22.0)
		var ceu := _ceu()
		var faixas := 18
		for k in faixas:
			var t := float(k) / faixas
			_ret(Rect2(0, size.y * 0.8 * t, size.x, size.y * 0.8 / faixas + 1.0), (ceu[0] as Color).lerp(ceu[1], t))
		var noite := hora == "noite"
		if noite:
			for k in 30:
				var p := Vector2(fposmod(k * 97.3, size.x), fposmod(k * 41.7, size.y * 0.5))
				draw_circle(p, 1.2 + fposmod(k * 0.37, 1.0), Color(1, 1, 1, 0.7))
		# sol (ou lua)
		var sol := Vector2(size.x * 0.78, size.y * (0.52 if hora == "por_do_sol" else 0.26))
		draw_circle(sol, 34.0, Color(ceu[2], 0.25))
		draw_circle(sol, 22.0, ceu[2])
		var escuro := 0.45 if noite else (0.2 if hora == "por_do_sol" else 0.0)
		match mapa:
			"praia":
				_ret(Rect2(0, size.y * 0.6, size.x, size.y * 0.2), Color(0.1, 0.55, 0.75).darkened(escuro))
				for k in 6:
					_ret(Rect2(k * 80.0 + 10.0, size.y * 0.63 + (k % 3) * 8.0, 46, 3), Color(1, 1, 1, 0.5))
				_poly(PackedVector2Array([Vector2(0, size.y * 0.78), Vector2(size.x, size.y * 0.72), Vector2(size.x, size.y), Vector2(0, size.y)]), Color(0.93, 0.8, 0.52).darkened(escuro))
				# coqueiro
				var b := Vector2(size.x * 0.16, size.y * 0.86)
				var top := b + Vector2(18, -110)
				draw_line(b, top, Color(0.45, 0.3, 0.15).darkened(escuro), 7.0, true)
				for k in 6:
					var a := -PI * 0.5 + (k - 2.5) * 0.55
					var ponta := top + Vector2.from_angle(a) * 52.0 + Vector2(0, 22)
					_poly(PackedVector2Array([top, top + Vector2.from_angle(a) * 30.0 + Vector2.from_angle(a + 1.2) * 7.0, ponta]), Color(0.15, 0.55, 0.2).darkened(escuro))
			"morro":
				_poly(PackedVector2Array([Vector2(0, size.y), Vector2(0, size.y * 0.42), Vector2(size.x * 0.45, size.y * 0.3), Vector2(size.x, size.y * 0.55), Vector2(size.x, size.y)]), Color(0.25, 0.45, 0.25).darkened(escuro))
				var cores := [Color(0.85, 0.55, 0.4), Color(0.95, 0.85, 0.65), Color(0.7, 0.45, 0.35), Color(0.9, 0.9, 0.85), Color(0.95, 0.7, 0.5)]
				for k in 70:
					var x := fposmod(k * 53.0, size.x + 40.0) - 20.0
					var base := lerpf(size.y * 0.42, size.y * 0.55, clampf(x / size.x, 0.0, 1.0)) + float(k / 14) * 22.0
					var w := 24.0 + fposmod(k * 7.0, 14.0)
					var h := 16.0 + fposmod(k * 11.0, 12.0)
					_ret(Rect2(x, base - h + 12.0, w, h), (cores[k % cores.size()] as Color).darkened(escuro))
					_ret(Rect2(x + 5.0, base - h + 17.0, 5, 5), Color(1.0, 0.85, 0.4) if noite and k % 2 == 0 else Color(0.1, 0.12, 0.18, 0.8))
			"campo":
				_poly(PackedVector2Array([Vector2(0, size.y * 0.55), Vector2(size.x, size.y * 0.5), Vector2(size.x, size.y), Vector2(0, size.y)]), Color(0.25, 0.6, 0.25).darkened(escuro))
				for k in 5:
					_poly(PackedVector2Array([Vector2(k * 100.0, size.y * 0.55), Vector2(k * 100.0 + 50.0, size.y * 0.55), Vector2(k * 100.0 + 80.0, size.y), Vector2(k * 100.0 + 20.0, size.y)]), Color(1, 1, 1, 0.06))
				draw_line(Vector2(0, size.y * 0.8), Vector2(size.x, size.y * 0.74), Color(1, 1, 1, 0.8), 2.5, true)
				var g := Vector2(size.x * 0.2, size.y * 0.7)
				draw_polyline(PackedVector2Array([g, g + Vector2(0, -40), g + Vector2(70, -44), g + Vector2(70, -4)]), Color.WHITE, 4.0, true)
				for lx in [size.x * 0.08, size.x * 0.62]:
					draw_line(Vector2(lx, size.y * 0.6), Vector2(lx, size.y * 0.18), Color(0.3, 0.3, 0.35), 3.0)
					_ret(Rect2(lx - 14, size.y * 0.15, 28, 10), Color(1, 1, 0.8) if noite else Color(0.6, 0.6, 0.65))
			_:
				# bairro: o morro do Cristo, casas e lajes
				_poly(PackedVector2Array([Vector2(size.x * 0.05, size.y * 0.62), Vector2(size.x * 0.36, size.y * 0.26), Vector2(size.x * 0.48, size.y * 0.22), Vector2(size.x * 0.75, size.y * 0.62)]), Color(0.2, 0.42, 0.25).darkened(escuro))
				var cr := Vector2(size.x * 0.42, size.y * 0.22)
				_ret(Rect2(cr.x - 2.5, cr.y - 26, 5, 26), Color(0.95, 0.95, 0.92).darkened(escuro * 0.6))
				_ret(Rect2(cr.x - 13, cr.y - 22, 26, 4), Color(0.95, 0.95, 0.92).darkened(escuro * 0.6))
				var cores2 := [Color(0.95, 0.8, 0.55), Color(0.85, 0.92, 0.8), Color(0.98, 0.7, 0.6), Color(0.8, 0.88, 0.98), Color(1.0, 0.92, 0.7)]
				var x := -10.0
				var k := 0
				while x < size.x:
					var w := 46.0 + fposmod(k * 17.0, 26.0)
					var h := 34.0 + fposmod(k * 23.0, 30.0)
					var y := size.y - h
					_ret(Rect2(x, y, w - 4, h), (cores2[k % cores2.size()] as Color).darkened(escuro))
					if k % 3 == 1:
						_poly(PackedVector2Array([Vector2(x - 3, y), Vector2(x + (w - 4) * 0.5, y - 14), Vector2(x + w - 1, y)]), Color(0.78, 0.35, 0.2).darkened(escuro))
					else:
						_ret(Rect2(x - 2, y - 5, w, 5), Color(0.8, 0.8, 0.78).darkened(escuro))
					_ret(Rect2(x + 8, y + 9, 9, 9), Color(1.0, 0.85, 0.45) if noite else Color(0.12, 0.16, 0.24))
					_ret(Rect2(x + w - 22, y + 9, 9, 9), Color(1.0, 0.85, 0.45) if noite and k % 2 == 1 else Color(0.12, 0.16, 0.24))
					x += w
					k += 1
		# pipas no céu, com a linha descendo e a rabiola
		var pipas := [[Vector2(0.58, 0.2), Color(0.95, 0.25, 0.3), 1.0], [Vector2(0.3, 0.14), Color(0.2, 0.75, 0.35), 0.8],
			[Vector2(0.88, 0.42), Color(1.0, 0.45, 0.18), 0.7], [Vector2(0.18, 0.36), Color(0.3, 0.55, 1.0), 0.6]]
		for pp in pipas:
			var c := Vector2((pp[0] as Vector2).x * size.x, (pp[0] as Vector2).y * size.y)
			var e := float(pp[2]) * 13.0
			var cor: Color = pp[1]
			draw_line(c + Vector2(0, e), c + Vector2(-e * 4.0, size.y), Color(1, 1, 1, 0.35), 1.0, true)
			var rab := PackedVector2Array()
			for j in 8:
				rab.append(c + Vector2(sin(j * 0.9) * e * 0.35, e + j * e * 0.38))
			draw_polyline(rab, Color(1, 1, 1, 0.7), 1.5, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -e), c + Vector2(e * 0.8, 0), c + Vector2(0, e), c + Vector2(-e * 0.8, 0)]), cor)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -e), c + Vector2(e * 0.8, 0), c]), cor.lightened(0.25))
		# véu escuro embaixo (para ler o nome) e a borda de vidro
		for kk in 8:
			var t2 := float(kk) / 8.0
			_ret(Rect2(0, size.y * (0.45 + 0.55 * t2), size.x, size.y * 0.55 / 8.0 + 1.0), Color(0.0, 0.02, 0.08, 0.06 + 0.05 * t2))
		var borda := StyleBoxFlat.new()
		borda.bg_color = Color(0, 0, 0, 0)
		borda.set_corner_radius_all(22)
		borda.border_color = Color(1, 1, 1, 0.3)
		borda.set_border_width_all(2)
		borda.anti_aliasing = true
		draw_style_box(borda, Rect2(Vector2.ZERO, size))
		# etiqueta "TROCAR" no canto
		var et := StyleBoxFlat.new()
		et.bg_color = Color(1.0, 0.45, 0.18)
		et.set_corner_radius_all(14)
		et.anti_aliasing = true
		draw_style_box(et, Rect2(Vector2(size.x - 108, size.y - 46), Vector2(92, 30)))


## A pipinha do logo (losango com as cores do Brasil e a rabiola).
class _Pipinha extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 22.0)
		var p := PackedVector2Array([c + Vector2(0, -18), c + Vector2(15, 0), c + Vector2(0, 20), c + Vector2(-15, 0)])
		draw_colored_polygon(PackedVector2Array([p[0], p[1], c, p[3]]), Color(0.1, 0.65, 0.3))
		draw_colored_polygon(PackedVector2Array([c, p[1], p[2], p[3]]), Color(1.0, 0.45, 0.18))
		draw_circle(c, 5.0, Color(0.15, 0.35, 0.85))
		draw_polyline(PackedVector2Array([p[2], p[2] + Vector2(-6, 8), p[2] + Vector2(4, 16), p[2] + Vector2(-3, 22)]), Color(1, 1, 1, 0.8), 2.0, true)
