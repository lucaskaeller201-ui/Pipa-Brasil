extends Control
## D-273: a LOJA e a MOCHILA (a mesma tela, dois jeitos):
##   - LOJA: tudo o que existe (pipas, linhas, rabiolas), com o preço em
##     Kcoins, o filtro das pipas (básicas 70, bonitas 90, grandes 200) e o
##     botão COMPRAR (comprou, já equipa);
##   - MOCHILA: só o que é seu, para equipar.
## À esquerda a vitrine do item escolhido (desenho grande, nome, tipo, os
## números em barras, o preço e o botão); à direita a grade de cartões.
## Usada no lobby (abas LOJA e MOCHILA) e no balcão da Loja de Pipa no jogo.
##
## O dono (host, o livre.gd) dá: `economia`, `_equipado(tipo) -> int`,
## `_usar(tipo, i)` e `_vitrine_comprar(tipo, i) -> String` ("" = comprou).

const Telas := preload("res://game/ui/telas.gd")
const Visual := preload("res://game/ui/visual.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Economia := preload("res://game/loja/economia.gd")
const PreviaPipa := preload("res://game/ui/previa_pipa.gd")
const Carretel := preload("res://game/ui/carretel.gd")
const KCOIN := "res://assets/ui/kcoin.png"

const CARTAO := Color(0.09, 0.13, 0.25, 0.92)
const CARTAO_SEL := Color(0.14, 0.2, 0.36, 0.96)
const CIANO := Color(0.3, 0.85, 1.0)
const CORES_CAT := {"basica": Color(0.42, 0.95, 0.55), "bonita": Color(0.35, 0.72, 1.0), "grande": Color(1.0, 0.56, 0.1)}
const NOMES_CAT := {"basica": "BÁSICA", "bonita": "COM ESTAMPA", "grande": "GRANDE · RABIOLA GRANDE"}

var host: Object
var loja := true          ## false = mochila
var aba := "pipa"         ## pipa, linha, rabiola
var filtro := ""          ## pipas: "", "basica", "bonita", "grande"
var marcado := -1
var mostrar_fechar := false

var _saldo: Label
var _abas := {}
var _filtros: HBoxContainer
var _botoes_filtro := {}
var _grade: GridContainer
var _rolagem: ScrollContainer
var _prev_caixa: Control
var _nome: Label
var _sub: Label
var _barras: VBoxContainer
var _preco: HBoxContainer
var _acao: Button
var _acao2: Button
var _aviso: Label
var _itens: Array = []    ## índices na grade, em ordem
var _rolou := false
static var _tex_kcoin: Texture2D = null


static func kcoin() -> Texture2D:
	if _tex_kcoin == null and ResourceLoader.exists(KCOIN):
		_tex_kcoin = load(KCOIN)
	return _tex_kcoin


## Ícone da moeda do tamanho pedido.
static func icone_kcoin(tam: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = kcoin()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(tam, tam)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Moeda + número (para saldo e preço).
static func valor_kcoin(v: int, tam := 22, cor := Color(1.0, 0.86, 0.3)) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icone_kcoin(tam * 1.15))
	var l := Telas.rotulo(Economia.kc(v), tam, cor)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h


func _init(p_host: Object = null, p_loja := true) -> void:
	host = p_host
	loja = p_loja


func _ready() -> void:
	name = "Loja" if loja else "Mochila"
	_montar()
	recarregar()


func _eco() -> Economia:
	return host.get("economia") if host != null else null


func _montar() -> void:
	var coluna := VBoxContainer.new()
	coluna.set_anchors_preset(Control.PRESET_FULL_RECT)
	coluna.add_theme_constant_override("separation", 10)
	add_child(coluna)
	# topo: título, saldo e (no jogo) fechar
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	coluna.add_child(topo)
	var t := Telas.rotulo("LOJA DE PIPA" if loja else "MOCHILA", 34)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	var chip := PanelContainer.new()
	chip.name = "Saldo"
	var sb := Telas.vidro(Color(0.0, 0.0, 0.0, 0.35), 24, Color(1.0, 0.8, 0.2, 0.45), false)
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", sb)
	topo.add_child(chip)
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 8)
	chip.add_child(hs)
	hs.add_child(icone_kcoin(30))
	_saldo = Telas.rotulo("0", 26, Color(1.0, 0.86, 0.3))
	_saldo.name = "SaldoValor"
	hs.add_child(_saldo)
	hs.add_child(Telas.rotulo("KCOINS", 16, Telas.CINZA))
	if mostrar_fechar:
		var f := Telas.BotaoFechar.new()
		f.name = "Fechar"
		f.custom_minimum_size = Vector2(52, 52)
		f.pressed.connect(func() -> void: visible = false)
		topo.add_child(f)
	# abas e filtros
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", 8)
	coluna.add_child(faixa)
	for par in [["pipa", "PIPAS"], ["linha", "LINHAS"], ["carretilha", "CARRETILHAS"], ["rabiola", "RABIOLAS"]]:   # D-274: + carretilhas
		var b := Telas.botao(String(par[1]), 18, Color(1, 1, 1, 0.06), Color.WHITE, 16)
		b.name = "Aba" + String(par[0]).capitalize()
		b.custom_minimum_size = Vector2(118 if String(par[0]) != "carretilha" else 150, 46)
		b.pressed.connect(trocar_aba.bind(String(par[0])))
		faixa.add_child(b)
		_abas[String(par[0])] = b
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(16, 0)
	faixa.add_child(espaco)
	_filtros = HBoxContainer.new()
	_filtros.add_theme_constant_override("separation", 6)
	faixa.add_child(_filtros)
	for par in [["", "TODAS"], ["basica", "BÁSICAS"], ["bonita", "ESTAMPA"], ["grande", "GRANDES"]]:
		var bf := Telas.botao(String(par[1]), 15, Color(1, 1, 1, 0.05), Color.WHITE, 14)
		bf.name = "Filtro" + (String(par[0]).capitalize() if String(par[0]) != "" else "Todas")
		bf.custom_minimum_size = Vector2(94, 40)
		bf.pressed.connect(func() -> void:
			filtro = String(par[0])
			recarregar())
		_filtros.add_child(bf)
		_botoes_filtro[String(par[0])] = bf
	# corpo: vitrine e grade
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 14)
	coluna.add_child(corpo)
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel.size_flags_stretch_ratio = 0.75
	var ep := Telas.vidro(Color(0.05, 0.08, 0.17, 0.9), 22, Color(1, 1, 1, 0.1), false)
	ep.set_content_margin_all(14)
	painel.add_theme_stylebox_override("panel", ep)
	corpo.add_child(painel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	painel.add_child(pv)
	_prev_caixa = Control.new()
	_prev_caixa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_prev_caixa.custom_minimum_size = Vector2(0, 110)
	_prev_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(_prev_caixa)
	_nome = Telas.rotulo("", 30, Color(1.0, 0.86, 0.3))
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.clip_text = true
	pv.add_child(_nome)
	_sub = Telas.rotulo("", 15, Telas.CINZA, false, 500)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_sub)
	_barras = VBoxContainer.new()
	_barras.add_theme_constant_override("separation", 4)
	pv.add_child(_barras)
	_preco = HBoxContainer.new()
	_preco.alignment = BoxContainer.ALIGNMENT_CENTER
	_preco.add_theme_constant_override("separation", 6)
	_preco.custom_minimum_size = Vector2(0, 30)
	pv.add_child(_preco)
	_acao = Telas.BotaoAcao.new("", "")
	_acao.name = "Acao"
	_acao.custom_minimum_size = Vector2(0, 60)
	(_acao as Telas.BotaoAcao).tamanho = 26
	_acao.pressed.connect(_apertou_acao)
	pv.add_child(_acao)
	# D-274: a segunda ação (comprar mais um rolo de linha; recarregar)
	_acao2 = Telas.botao("", 17, Color(0.15, 0.35, 0.7, 0.9), Color.WHITE, 16)
	_acao2.name = "Acao2"
	_acao2.custom_minimum_size = Vector2(0, 44)
	_acao2.pressed.connect(_apertou_acao2)
	pv.add_child(_acao2)
	_aviso = Telas.rotulo("", 15, Telas.VERMELHO, false, 600)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_aviso)
	_rolagem = ScrollContainer.new()
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.size_flags_stretch_ratio = 1.25
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_rolagem)
	_grade = GridContainer.new()
	_grade.name = "Grade"
	_grade.columns = 4
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(_grade)
	_rolagem.resized.connect(func() -> void:
		_grade.columns = clampi(int(_rolagem.size.x / 150.0), 2, 6))
	# o dedo rolando a lista não escolhe cartão (D-078)
	_rolagem.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _rolou = true)


func trocar_aba(qual: String) -> void:
	aba = qual
	marcado = -1
	recarregar()


## Os índices da aba (na loja todos; na mochila só os seus), com o filtro.
func itens() -> Array:
	var eco := _eco()
	var n := Estilos.ESTILOS.size() if aba == "pipa" else (Estilos.LINHAS.size() if aba == "linha" else (Economia.CARRETILHAS.size() if aba == "carretilha" else Estilos.RABIOLAS.size()))
	var out: Array = []
	for i in n:
		if not loja and eco != null and not eco.tem(aba, i):
			continue
		if aba == "pipa" and filtro != "" and Economia.categoria_pipa(i) != filtro:
			continue
		out.append(i)
	if loja and eco != null:
		# na loja: primeiro o que ainda não é seu (do mais barato), depois o seu
		var e2 := eco
		var tipo := aba
		out.sort_custom(func(a: int, b: int) -> bool:
			var ta := e2.tem(tipo, a) and tipo != "linha"
			var tb := e2.tem(tipo, b) and tipo != "linha"
			if ta != tb:
				return tb
			var pa := Economia.preco_cheio(tipo, a)
			var pb := Economia.preco_cheio(tipo, b)
			return pa < pb if pa != pb else a < b)
	return out


func recarregar() -> void:
	if _grade == null:
		return
	var eco := _eco()
	if _saldo != null and eco != null:
		_saldo.text = Economia.kc(eco.kcoins)
	for k in _abas:
		var b: Button = _abas[k]
		var ativo := String(k) == aba
		var cor := Color(1.0, 0.82, 0.18) if ativo else Color(1, 1, 1, 0.06)
		var sb := Telas.vidro(cor, 16, Color(1, 1, 1, 0.13), false)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, sb)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(fc, Telas.MARINHO if ativo else Color.WHITE)
	_filtros.visible = aba == "pipa"
	for k in _botoes_filtro:
		var bf: Button = _botoes_filtro[k]
		var ativo2 := String(k) == filtro
		var cor2: Color = CORES_CAT.get(String(k), CIANO) if ativo2 else Color(1, 1, 1, 0.05)
		var sb2 := Telas.vidro(Color(cor2, 0.85) if ativo2 else cor2, 14, Color(1, 1, 1, 0.12), false)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			bf.add_theme_stylebox_override(st, sb2)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			bf.add_theme_color_override(fc, Telas.MARINHO if ativo2 else Color.WHITE)
	for f in _grade.get_children():
		_grade.remove_child(f)
		f.queue_free()
	_itens = itens()
	var equipado := int(host.call("_equipado", aba)) if host != null and host.has_method("_equipado") else -1
	for i in _itens:
		_grade.add_child(_cartao(int(i), equipado))
	if not _itens.has(marcado):
		marcado = equipado if _itens.has(equipado) else (int(_itens[0]) if not _itens.is_empty() else -1)
	marcar(marcado)


func _cartao(i: int, equipado: int) -> Button:
	var eco := _eco()
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(132, 170)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("i", i)
	b.add_to_group("botao_livre")
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 6
	caixa.offset_right = -6
	caixa.offset_top = 6
	caixa.offset_bottom = -6
	caixa.add_theme_constant_override("separation", 2)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caixa)
	var desenho := _desenho(i)
	desenho.custom_minimum_size = Vector2(0, 92)
	desenho.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(desenho)
	var nome := Telas.rotulo(_nome_item(i), 15)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.clip_text = true
	caixa.add_child(nome)
	var tem := eco != null and eco.tem(aba, i)
	if aba == "carretilha":
		var cap := Telas.rotulo("cabe %s jd" % Economia.kc(int(Economia.CARRETILHAS[i]["jardas"])), 13, Telas.CINZA, false, 600)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(cap)
	if aba == "linha" and eco != null and tem:
		var jd := Telas.rotulo("%s jd" % Economia.kc(eco.jardas_da_linha(i)), 14, Color(1.0, 0.86, 0.3))
		jd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(jd)
	if i == equipado:
		var e := Telas.rotulo("✓ EQUIPADA" if aba != "linha" else "✓ EQUIPADA", 14, Telas.VERDE)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(e)
	elif tem:
		var s := Telas.rotulo("NA MOCHILA" if loja else "TOQUE PARA VER", 13, CIANO)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(s)
	else:
		var p := valor_kcoin(Economia.preco_cheio(aba, i), 16)
		p.alignment = BoxContainer.ALIGNMENT_CENTER
		caixa.add_child(p)
	# a faixa da categoria (pipas) no alto do cartão
	if aba == "pipa":
		var cat := Economia.categoria_pipa(i)
		var tag := Telas.rotulo({"basica": "BÁSICA", "bonita": "ESTAMPA", "grande": "GRANDE"}[cat], 11, Telas.MARINHO)
		tag.position = Vector2(8, 6)
		var fundo := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = CORES_CAT[cat]
		st.set_corner_radius_all(8)
		st.content_margin_left = 6
		st.content_margin_right = 6
		fundo.add_theme_stylebox_override("panel", st)
		fundo.position = Vector2(6, 6)
		fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fundo.add_child(tag)
		b.add_child(fundo)
	b.pressed.connect(func() -> void:
		if _rolou:
			_rolou = false
			return
		marcar(i))
	b.button_down.connect(func() -> void: _rolou = false)
	return b


func _nome_item(i: int) -> String:
	match aba:
		"pipa":
			return String(Estilos.ESTILOS[i]["nome"])
		"linha":
			var l: Dictionary = Estilos.LINHAS[i]
			return String(l.get("vitrine", l["nome"]))
		"carretilha":
			return String(Economia.CARRETILHAS[i]["nome"])
	return String(Estilos.RABIOLAS[i]["nome"])


func _desenho(i: int) -> Control:
	var c: Control
	match aba:
		"pipa":
			c = PreviaPipa.new()
			c.set("estilo", Estilos.ESTILOS[i])
		"linha":
			var l: Dictionary = Estilos.LINHAS[i]
			c = Carretel.new()
			c.set("grossura", float(l["grossura"]))
			c.set("cor", l["cor"])
			c.set("cores", l.get("cores", []))
			c.set("modelo", int(l.get("carretilha", 0)) if host == null else int(Economia.CARRETILHAS[clampi(int(host.call("_equipado", "carretilha")), 0, Economia.CARRETILHAS.size() - 1)]["modelo"]))
		"carretilha":
			var lc: Dictionary = Estilos.LINHAS[clampi(int(host.call("_equipado", "linha")) if host != null else 2, 0, Estilos.LINHAS.size() - 1)]
			c = Carretel.new()
			c.set("grossura", 1.0)
			c.set("cor", lc["cor"])
			c.set("cores", lc.get("cores", []))
			c.set("modelo", int(Economia.CARRETILHAS[i]["modelo"]))
		_:
			c = _PreviaRabiola.new()
			var cores: Array = Estilos.RABIOLAS[i]["cores"]
			if cores.is_empty() and host != null and host.has_method("_equipado"):
				cores = Estilos.ESTILOS[int(host.call("_equipado", "pipa")) % Estilos.ESTILOS.size()].get("fitas", [Color.WHITE])
			(c as _PreviaRabiola).cores = cores
			(c as _PreviaRabiola).fita = bool(Estilos.RABIOLAS[i].get("fita", false))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Mostra o item na vitrine da esquerda.
func marcar(i: int) -> void:
	marcado = i
	_aviso.text = ""
	for b in _grade.get_children():
		var sel := int((b as Button).get_meta("i")) == i
		var sb := Telas.vidro(CARTAO_SEL if sel else CARTAO, 16, CIANO if sel else Color(1, 1, 1, 0.07), false)
		sb.set_border_width_all(3 if sel else 1)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			(b as Button).add_theme_stylebox_override(st, sb)
	for f in _prev_caixa.get_children():
		_prev_caixa.remove_child(f)
		f.queue_free()
	for f in _barras.get_children():
		_barras.remove_child(f)
		f.queue_free()
	for f in _preco.get_children():
		_preco.remove_child(f)
		f.queue_free()
	if i < 0:
		_nome.text = "NADA AQUI AINDA" if not loja else ""
		_sub.text = "Compre na loja: toque em LOJA no lobby ou vá no balcão da Loja de Pipa." if not loja else ""
		_acao.visible = false
		return
	_acao.visible = true
	var grande := _desenho(i)
	grande.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prev_caixa.add_child(grande)
	_nome.text = _nome_item(i).to_upper()
	match aba:
		"pipa":
			var e: Dictionary = Estilos.ESTILOS[i]
			_sub.text = NOMES_CAT[Economia.categoria_pipa(i)] + ("  ·  rabiola %d m" % int(e["rabiola"]) if int(e["rabiola"]) > 0 else "  ·  sem rabiola")
			_barra("Velocidade", float(e["velocidade"]) / 65.0, "%d km" % int(e["velocidade"]))
			_barra("Força", float(e["forca"]) / 200.0, "%d g" % int(e["forca"]))
		"linha":
			var l: Dictionary = Estilos.LINHAS[i]
			var eco_l := _eco()
			_sub.text = (String(l["desc_cores"]) + "  ·  " if l.has("desc_cores") else "") + "rolo de %s jardas" % Economia.kc(Economia.ROLO_JD)
			if eco_l != null and eco_l.tem_linha(i):
				_sub.text += "  ·  você tem %s jd" % Economia.kc(eco_l.jardas_da_linha(i))
			_barra("Proteção", float(l["resistencia"]) / 1.6, "%d%%" % roundi(float(l["resistencia"]) * 100.0))
			_barra("Corte", float(l.get("corte", 1.0)) / 1.4, "%d%%" % roundi(float(l.get("corte", 1.0)) * 100.0))
			_barra("Peso", float(l["peso"]) / 1.5, "%.2f" % float(l["peso"]))
		"carretilha":
			var cr: Dictionary = Economia.CARRETILHAS[i]
			var eco_c := _eco()
			_sub.text = "cabe %s jardas de linha" % Economia.kc(int(cr["jardas"]))
			if eco_c != null and i == eco_c.carretilha:
				_sub.text += "  ·  agora: %s jd" % Economia.kc(roundi(eco_c.carretel_jd))
			_barra("Capacidade", float(cr["jardas"]) / 3000.0, "%s jd" % Economia.kc(int(cr["jardas"])))
		_:
			var r: Dictionary = Estilos.RABIOLAS[i]
			_sub.text = "fita larga torcendo" if bool(r.get("fita", false)) else ("as cores da sua pipa" if (r["cores"] as Array).is_empty() else "fitinhas de papel")
	_atualizar_acao()


func _barra(rotulo: String, valor: float, texto: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_barras.add_child(h)
	var r := Telas.rotulo(rotulo, 15, Telas.CINZA)
	r.custom_minimum_size = Vector2(98, 0)
	h.add_child(r)
	var fundo := ProgressBar.new()
	fundo.show_percentage = false
	fundo.custom_minimum_size = Vector2(0, 10)
	fundo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fundo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = CIANO
	fg.set_corner_radius_all(5)
	fundo.add_theme_stylebox_override("background", bg)
	fundo.add_theme_stylebox_override("fill", fg)
	fundo.max_value = 1.0
	fundo.value = clampf(valor, 0.04, 1.0)
	h.add_child(fundo)
	var v := Telas.rotulo(texto, 16, Color(1.0, 0.86, 0.3))
	v.custom_minimum_size = Vector2(62, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)


func _atualizar_acao() -> void:
	var eco := _eco()
	var i := marcado
	for f in _preco.get_children():
		_preco.remove_child(f)
		f.queue_free()
	var equipado := int(host.call("_equipado", aba)) if host != null and host.has_method("_equipado") else -1
	var tem := eco != null and eco.tem(aba, i)
	var ba := _acao as Telas.BotaoAcao
	_acao2.visible = false
	# D-274: linha se compra de novo (mais um rolo); carretilha equipada: recarregar
	if aba == "linha" and tem and loja:
		_acao2.visible = true
		_acao2.text = "COMPRAR MAIS UM ROLO  ·  %s KCOINS" % Economia.kc(Economia.preco_cheio(aba, i))
		_acao2.set_meta("faz", "rolo")
	elif (aba == "linha" or aba == "carretilha") and i == equipado and eco != null and eco.pode_recarregar():
		_acao2.visible = true
		_acao2.text = "RECARREGAR A CARRETILHA"
		_acao2.set_meta("faz", "recarregar")
	if i == equipado:
		_acao.text = "EQUIPADA ✓"
		_acao.disabled = true
		ba.cor_cima = Color(0.45, 0.85, 0.55)
		ba.cor_baixo = Color(0.2, 0.6, 0.35)
	elif tem:
		_acao.text = "EQUIPAR"
		_acao.disabled = false
		ba.cor_cima = Color(0.45, 0.9, 1.0)
		ba.cor_baixo = Color(0.15, 0.55, 0.95)
	else:
		var p := Economia.preco_cheio(aba, i)
		_preco.add_child(valor_kcoin(p, 24))
		var falta := eco != null and eco.kcoins < p
		_acao.text = "COMPRAR" if not falta else "FALTAM %s" % Economia.kc(p - eco.kcoins)
		_acao.disabled = false
		ba.cor_cima = Color(1.0, 0.86, 0.22) if not falta else Color(0.6, 0.62, 0.68)
		ba.cor_baixo = Color(1.0, 0.56, 0.1) if not falta else Color(0.4, 0.42, 0.48)
	_acao.queue_redraw()


func _apertou_acao2() -> void:
	if host == null or marcado < 0:
		return
	match String(_acao2.get_meta("faz", "")):
		"rolo":
			var erro := String(host.call("_vitrine_comprar", aba, marcado))
			_aviso.text = (erro + ". Ganhe Kcoins nas missões, cortando e aparando.") if erro != "" else "+%s jardas na mochila" % Economia.kc(Economia.ROLO_JD)
		"recarregar":
			host.call("_recarregar")
	recarregar()
	marcar(marcado)


func _apertou_acao() -> void:
	var i := marcado
	if i < 0 or host == null:
		return
	var eco := _eco()
	if eco != null and not eco.tem(aba, i):
		var erro := String(host.call("_vitrine_comprar", aba, i))
		if erro != "":
			_aviso.text = erro + ". Ganhe Kcoins nas missões, cortando e aparando."
			return
	host.call("_usar", aba, i)
	recarregar()
	marcar(i)


## A fitinha da rabiola na vitrine (as cores em faixas, balançando de leve).
class _PreviaRabiola extends Control:
	var cores: Array = []
	var fita := false

	func _draw() -> void:
		if cores.is_empty():
			return
		var n := 14
		var w := size.x
		var h := size.y
		var lado := minf(w * 0.22, 40.0)
		var x0 := w * 0.5
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var y0 := 6.0 + t0 * (h - 12.0)
			var y1 := 6.0 + t1 * (h - 12.0)
			var c0 := x0 + sin(t0 * 7.0) * lado
			var c1 := x0 + sin(t1 * 7.0) * lado
			var cor: Color = cores[k % cores.size()]
			var lg := 16.0 if fita else 10.0
			draw_polygon(PackedVector2Array([Vector2(c0 - lg, y0), Vector2(c0 + lg, y0), Vector2(c1 + lg, y1), Vector2(c1 - lg, y1)]), PackedColorArray([cor, cor, cor.darkened(0.15), cor.darkened(0.15)]))
			if not fita:
				draw_line(Vector2(c0 - lg - 4, y0), Vector2(c0 + lg + 4, y0), Color(0.15, 0.1, 0.05, 0.7), 2.0)
