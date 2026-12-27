extends Control
## D-273: a LOJA e a MOCHILA (a mesma tela, dois jeitos):
##   - LOJA: tudo o que existe (pipas, linhas, rabiolas), com o preço em
##     Kcoins, o filtro das pipas (básicas 70, bonitas 90, grandes 200) e o
##     botão COMPRAR (comprou, já equipa);
##   - MOCHILA: só o que é seu, para equipar.
## D-278: à esquerda o que está EQUIPADO (pipa, carretilha com as jardas,
## linha e rabiola; tocar abre a aba; o RECARREGAR fica ali); à direita as
## abas, os filtros e a grade de cartões, cada um com o desenho, o nome, os
## números em barras e o próprio botão (COMPRAR, EQUIPAR ou EQUIPADA).
## Usada no lobby (abas LOJA e MOCHILA) e no balcão da Loja de Pipa no jogo.
##
## O dono (host, o livre.gd) dá: `economia`, `_equipado(tipo) -> int`,
## `_usar(tipo, i)` e `_vitrine_comprar(tipo, i) -> String` ("" = comprou).

const Telas := preload("res://game/ui/telas.gd")
const E := preload("res://game/ui/estilo_liso.gd")
const Visual := preload("res://game/ui/visual.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Economia := preload("res://game/loja/economia.gd")
const PreviaPipa := preload("res://game/ui/previa_pipa.gd")
const Moldura := preload("res://game/ui/moldura_raridade.gd")   ## D-336
const Carretel := preload("res://game/ui/carretel.gd")
const KCOIN := "res://assets/ui/kcoin.png"

const CARTAO := Color(0.09, 0.095, 0.13, 0.92)
const CARTAO_SEL := Color(0.14, 0.145, 0.19, 0.96)
const CIANO := Color(0.24, 0.84, 0.78)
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
var _pilha: VBoxContainer          ## D-282: uma grade por aba, guardada
var _grades := {}                  ## aba → GridContainer
var _assinaturas := {}             ## aba → o estado com que a grade foi feita
var _rolagem: ScrollContainer
var _equipados: VBoxContainer
var _acao2: Button          ## RECARREGAR A CARRETILHA (embaixo do EQUIPADO)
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
	var raiz := HBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 18)
	add_child(raiz)
	# à esquerda: EQUIPADO
	var col := VBoxContainer.new()
	col.name = "ColunaEquipado"
	col.custom_minimum_size = Vector2(290, 0)
	col.add_theme_constant_override("separation", 8)
	raiz.add_child(col)
	col.add_child(E.rotulo("LOJA DE PIPA" if loja else "MOCHILA", 34, E.BRANCO, true))
	col.add_child(E.rotulo("EQUIPADO", 18, E.TURQUESA, false, 700))
	_equipados = VBoxContainer.new()
	_equipados.name = "Equipados"
	_equipados.add_theme_constant_override("separation", 8)
	col.add_child(_equipados)
	_acao2 = E.botao("RECARREGAR A CARRETILHA", false, 20, 56.0)
	_acao2.name = "Acao2"
	_acao2.set_meta("faz", "recarregar")
	_acao2.pressed.connect(_apertou_acao2)
	col.add_child(_acao2)
	_aviso = E.rotulo("", 16, E.VERMELHO, false, 600)
	_aviso.name = "Aviso"
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.custom_minimum_size = Vector2(280, 0)
	col.add_child(_aviso)
	# à direita: abas, saldo, filtros e a grade
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 10)
	raiz.add_child(dir)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	dir.add_child(topo)
	for par in [["pipa", "PIPAS"], ["carretilha", "CARRETILHAS"], ["linha", "LINHAS"], ["rabiola", "RABIOLAS"]]:   # D-274: + carretilhas
		var b := E.botao(String(par[1]), false, 24, 58.0)
		b.name = "Aba" + String(par[0]).capitalize()
		b.custom_minimum_size = Vector2(140 if String(par[0]) != "carretilha" else 180, 58)
		b.pressed.connect(trocar_aba.bind(String(par[0])))
		topo.add_child(b)
		_abas[String(par[0])] = b
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco)
	var chip := PanelContainer.new()
	chip.name = "Saldo"
	chip.add_theme_stylebox_override("panel", E.caixa(Color(0, 0, 0, 0.25), 24, Color(E.OURO, 0.5), 2))
	topo.add_child(chip)
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 8)
	chip.add_child(hs)
	hs.add_child(icone_kcoin(30))
	_saldo = E.rotulo("0", 26, E.OURO, true)
	_saldo.name = "SaldoValor"
	_saldo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hs.add_child(_saldo)
	if mostrar_fechar:
		var f := Telas.BotaoFechar.new()
		f.name = "Fechar"
		f.custom_minimum_size = Vector2(48, 48)
		f.pressed.connect(func() -> void: visible = false)
		topo.add_child(f)
	_filtros = HBoxContainer.new()
	_filtros.add_theme_constant_override("separation", 8)
	dir.add_child(_filtros)
	for par in [["", "TODAS"], ["basica", "BÁSICAS · 70"], ["bonita", "ESTAMPA · 90"], ["grande", "GRANDES · 200"]]:
		var bf := E.botao(String(par[1]), false, 19, 48.0)
		bf.name = "Filtro" + (String(par[0]).capitalize() if String(par[0]) != "" else "Todas")
		bf.custom_minimum_size = Vector2(110 if String(par[0]) == "" else 160, 48)
		bf.pressed.connect(func() -> void:
			filtro = String(par[0])
			recarregar())
		_filtros.add_child(bf)
		_botoes_filtro[String(par[0])] = bf
	if loja and host != null and host.has_method("abrir_feira"):
		# D-337: FEIRA DE TROCA (na loja)
		var fei := E.botao("FEIRA DE TROCA", true, 19, 48.0)
		fei.name = "FeiraDeTroca"
		fei.custom_minimum_size = Vector2(190, 48)
		fei.pressed.connect(func() -> void: host.call("abrir_feira"))
		_filtros.add_child(fei)
	if not loja and host != null and host.has_method("abrir_oficina"):
		# D-334: MONTE SUA PIPA (na mochila)
		var ofi := E.botao("MONTE A SUA", true, 19, 48.0)
		ofi.name = "MonteASua"
		ofi.custom_minimum_size = Vector2(170, 48)
		ofi.pressed.connect(func() -> void: host.call("abrir_oficina"))
		_filtros.add_child(ofi)
	_rolagem = ScrollContainer.new()
	RolarArrastando.ligar(_rolagem)   # D-311: rolar arrastando o dedo
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dir.add_child(_rolagem)
	_pilha = VBoxContainer.new()
	_pilha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(_pilha)
	_grade = _grade_da_aba(aba)
	_rolagem.resized.connect(func() -> void:
		for g in _grades.values():
			(g as GridContainer).columns = clampi(int(_rolagem.size.x / 244.0), 2, 6))
	# o dedo rolando a lista não aperta botão (D-078)
	_rolagem.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _rolou = true)


## D-282: cada aba tem a sua grade, feita uma vez e guardada (antes a grade
## inteira era refeita a cada toque numa aba ou ao abrir a página: travava).
func _grade_da_aba(qual: String) -> GridContainer:
	if _grades.has(qual):
		return _grades[qual]
	var g := GridContainer.new()
	g.name = "Grade" if _grades.is_empty() else "Grade" + qual.capitalize()
	g.columns = clampi(int(_rolagem.size.x / 244.0), 2, 6) if _rolagem.size.x > 10.0 else 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pilha.add_child(g)
	_grades[qual] = g
	return g


## O que muda os cartões de uma aba (se não mudou, a grade guardada serve).
func _assinatura() -> String:
	var eco := _eco()
	var donos := ""
	if eco != null:
		var n := Estilos.ESTILOS.size() if aba == "pipa" else (Estilos.LINHAS.size() if aba == "linha" else (Economia.CARRETILHAS.size() if aba == "carretilha" else Estilos.RABIOLAS.size()))
		for i in n:
			donos += "1" if eco.tem(aba, i) else "0"
			if aba == "linha" and eco.tem(aba, i):
				donos += str(eco.jardas_da_linha(i))
	var carretilha := _equipado("carretilha") if aba == "linha" or aba == "carretilha" else -1
	var linha := _equipado("linha") if aba == "carretilha" else -1
	var pipa := _equipado("pipa") if aba == "rabiola" else -1
	return "%s|%s|%d|%d|%s|%d|%d|%d" % [aba, filtro, eco.kcoins if eco != null else 0, _equipado(aba), donos, carretilha, linha, pipa]


func _notification(what: int) -> void:
	# as grades guardadas fora da árvore não são liberadas com a página
	if what == NOTIFICATION_PREDELETE:
		for g in _grades.values():
			if is_instance_valid(g) and (g as Node).get_parent() == null:
				(g as Node).free()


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
			# D-332/D-333: a Ultra Lendária (fora da loja) no fim
			pa = pa if Economia.na_loja_item(tipo, a) else 999999
			pb = pb if Economia.na_loja_item(tipo, b) else 999999
			return pa < pb if pa != pb else a < b)
	return out


func recarregar() -> void:
	if _grade == null:
		return
	var eco := _eco()
	if _saldo != null and eco != null:
		_saldo.text = Economia.kc(eco.kcoins)
	for k in _abas:
		E.pintar(_abas[k] as Button, String(k) == aba)
	_filtros.visible = aba == "pipa"
	for k in _botoes_filtro:
		E.pintar(_botoes_filtro[k] as Button, String(k) == filtro)
	_grade = _grade_da_aba(aba)
	# só a grade da aba aberta fica na tela (as outras ficam guardadas fora
	# da árvore: os nomes dos cartões, "Item3", se repetem entre as abas)
	for k in _grades:
		var g: GridContainer = _grades[k]
		if String(k) == aba and g.get_parent() == null:
			_pilha.add_child(g)
		elif String(k) != aba and g.get_parent() == _pilha:
			_pilha.remove_child(g)
	var sig := _assinatura()
	_itens = itens()
	var equipado := _equipado(aba)
	if String(_assinaturas.get(aba, "")) != sig:
		_assinaturas[aba] = sig
		for f in _grade.get_children():
			_grade.remove_child(f)
			f.queue_free()
		for i in _itens:
			_grade.add_child(_cartao(int(i), equipado))
		if _itens.is_empty():
			var vazio := E.rotulo("Nada aqui ainda. Compre na LOJA (no lobby ou no balcão da Loja de Pipa).", 22, E.CINZA, false, 500)
			vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vazio.custom_minimum_size = Vector2(400, 0)
			_grade.add_child(vazio)
	if not _itens.has(marcado):
		marcado = equipado if _itens.has(equipado) else (int(_itens[0]) if not _itens.is_empty() else -1)
	marcar(marcado)
	_atualizar_equipados()


func _equipado(tipo: String) -> int:
	return int(host.call("_equipado", tipo)) if host != null and host.has_method("_equipado") else -1


## A coluna EQUIPADO: as 4 coisas que você está usando.
func _atualizar_equipados() -> void:
	for f in _equipados.get_children():
		_equipados.remove_child(f)
		f.queue_free()
	var eco := _eco()
	var guarda := aba
	for par in [["pipa", "PIPA"], ["carretilha", "CARRETILHA"], ["linha", "LINHA"], ["rabiola", "RABIOLA"]]:
		var tipo := String(par[0])
		var i := _equipado(tipo)
		if i < 0:
			continue
		aba = tipo
		var b := Button.new()
		b.name = "Equipado" + tipo.capitalize()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 76)
		b.add_to_group("botao_livre")
		var sel := tipo == guarda
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(st, E.caixa(E.CARTAO_CLARO if sel or st != "normal" else E.CARTAO, 14, E.TURQUESA if sel else Color(0, 0, 0, 0), 2 if sel else 0))
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_right = -10
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var d := _desenho(i)
		d.custom_minimum_size = Vector2(64, 64)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(d)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		v.add_child(E.rotulo(String(par[1]), 14, E.ACENTO, false, 700))
		var n := E.rotulo(_nome_item(i), 20, E.BRANCO, false, 700)
		n.clip_text = true
		v.add_child(n)
		var sub := ""
		match tipo:
			"pipa":
				sub = Economia.nome_raridade(i) + " · " + {"basica": "Básica", "bonita": "Com estampa", "grande": "Grande"}[Economia.categoria_pipa(i)]   # D-332
			"carretilha":
				if eco != null:
					sub = "%s · %s de %s jd" % [Economia.RARIDADES[Economia.raridade_item("carretilha", i)], Economia.kc(roundi(eco.carretel_jd)), Economia.kc(eco.capacidade())]
			"linha":
				if eco != null:
					sub = "%s jd na mochila" % Economia.kc(eco.jardas_da_linha(i))
			"rabiola":
				var r: Dictionary = Estilos.RABIOLAS[i]
				sub = "Fita torcendo" if bool(r.get("fita", false)) else ("Nas cores da pipa" if (r["cores"] as Array).is_empty() else "Fitinhas de papel")
		v.add_child(E.rotulo(sub, 15, E.CINZA, false, 500))
		b.pressed.connect(trocar_aba.bind(tipo))
		_equipados.add_child(b)
	aba = guarda
	_acao2.visible = eco != null and eco.pode_recarregar()


func _cartao(i: int, equipado: int) -> Control:
	var eco := _eco()
	var tem := eco != null and eco.tem(aba, i)
	var c := PanelContainer.new()
	c.name = "Item%d" % i
	c.set_meta("i", i)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(220, 0)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	# D-336: a moldura da raridade (desenhada no próprio cartão, atrás de tudo)
	var rr := Economia.raridade_item(aba, i)
	c.set_meta("r", rr)
	c.set_meta("estado", 0)
	c.draw.connect(Moldura.desenhar.bind(c))
	if rr >= Economia.Raridade.LENDARIA:
		var an := Moldura.Anima.new()   # o reflexo passando de vez em quando
		an.name = "Anima"
		c.add_child(an)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 5)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(caixa)
	# D-282: o desenho num "palco" com a cor do item e um brilho atrás
	var palco := _Palco.new()
	palco.raridade = rr
	palco.cor = _cor_do_item(i)
	palco.custom_minimum_size = Vector2(0, 132)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(palco)
	var desenho := _desenho(i)
	desenho.set_anchors_preset(Control.PRESET_FULL_RECT)
	desenho.offset_top = 8
	desenho.offset_bottom = -8
	palco.add_child(desenho)
	palco.etiqueta = Economia.RARIDADES[Economia.raridade_item(aba, i)].to_upper()   # D-332/D-333: a raridade
	palco.cor_etiqueta = Economia.cor_raridade_item(aba, i)
	if tem and loja and aba != "linha":
		palco.etiqueta_dir = "SUA"
	var nome := E.rotulo(_nome_item(i), 22, E.BRANCO, false, 700)
	nome.clip_text = true
	caixa.add_child(nome)
	var sub := ""
	match aba:
		"pipa":
			var e: Dictionary = Estilos.ESTILOS[i]
			sub = {"basica": "Básica", "bonita": "Com estampa", "grande": "Grande"}[Economia.categoria_pipa(i)] + (" · rabiola %d m" % int(Estilos.rabiola_m(e)) if int(e["rabiola"]) > 0 else " · sem rabiola")
			if not tem and not Economia.na_loja(i) and not Economia.exclusiva(i):
				sub = "Só pegando a pipa rara no céu"   # D-332
		"linha":
			sub = "Rolo de %s jd" % Economia.kc(Economia.ROLO_JD)
			if tem:
				sub = "Você tem %s jd" % Economia.kc(eco.jardas_da_linha(i))
		"carretilha":
			sub = "Cabe %s jardas" % Economia.kc(int(Economia.CARRETILHAS[i]["jardas"]))
			if not tem and not Economia.na_loja_item("carretilha", i):
				sub = "Vem com a pipa Ultra Lendária"   # D-333
		_:
			var r: Dictionary = Estilos.RABIOLAS[i]
			sub = "Fita torcendo" if bool(r.get("fita", false)) else ("Nas cores da pipa" if (r["cores"] as Array).is_empty() else "Fitinhas de papel")
			if not tem and not Economia.na_loja_item("rabiola", i):
				sub = "Vem com a pipa Ultra Lendária"   # D-333
	if aba == "linha" and not tem and not Economia.na_loja_item("linha", i):
		sub = "Vem com a pipa Ultra Lendária"   # D-333
	caixa.add_child(E.rotulo(sub, 16, E.TURQUESA if tem else E.CINZA, false, 600))
	match aba:
		"pipa":
			var e2: Dictionary = Estilos.ESTILOS[i]
			caixa.add_child(_barra("Velocidade", float(e2["velocidade"]) / 65.0))
			caixa.add_child(_barra("Força", float(e2["forca"]) / 200.0))
		"linha":
			var l: Dictionary = Estilos.LINHAS[i]
			caixa.add_child(_barra("Proteção", float(l["resistencia"]) / 1.6))
			caixa.add_child(_barra("Corte", float(l.get("corte", 1.0)) / 1.4))
		"carretilha":
			caixa.add_child(_barra("Capacidade", float(Economia.CARRETILHAS[i]["jardas"]) / 4000.0))
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 4)
	caixa.add_child(esp)
	# o botão do cartão
	var b := E.botao("", false, 21, 54.0)
	b.name = "Botao"
	var p := Economia.preco_cheio(aba, i)
	var faz := "usar"
	if i == equipado and not (loja and aba == "linha"):
		b.text = "EQUIPADA  ✓" if aba != "carretilha" and aba != "rabiola" else "EQUIPADO  ✓"
		faz = ""
	elif tem and not (loja and aba == "linha"):
		b.text = "EQUIPAR"
		E.pintar(b, true)
	elif aba == "pipa" and Economia.exclusiva(i):
		b.text = "SÓ PARA CAMPEÃO"   # D-301: vem com o título do Campeonato
		b.disabled = true
		faz = ""
	elif not Economia.na_loja_item(aba, i):
		b.text = "SÓ NO CÉU"   # D-332/D-333: Ultra Lendária: só pegando a pipa rara
		b.disabled = true
		faz = ""
	else:
		var falta := eco != null and eco.kcoins < p
		b.text = ("COMPRAR ROLO  %s" if tem else "COMPRAR  %s") % Economia.kc(p) if not falta else "FALTAM %s" % Economia.kc(p - eco.kcoins)
		# D-282: o preço com a moedinha no fim
		b.icon = kcoin()
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if tem:
			b.add_theme_font_size_override("font_size", 18)
		faz = "rolo" if tem else "comprar"
		E.pintar(b, not falta)
	b.set_meta("faz", faz)
	b.pressed.connect(func() -> void:
		if _rolou:
			_rolou = false
			return
		marcar(i)
		if faz == "rolo":
			_comprar_rolo(i)
		elif faz != "":
			_apertou_acao())
	b.button_down.connect(func() -> void: _rolou = false)
	caixa.add_child(b)
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_rolou = false
			marcar(i))
	_pintar_cartao(c, i == equipado, false)
	return c


static var _caixas_cartao := {}


func _pintar_cartao(c: Control, equipado: bool, marcado_: bool) -> void:
	# D-336: o fundo e a borda são da moldura da raridade (Moldura.desenhar);
	# aqui só o estado (equipado: laranja, marcado: turquesa)
	if not _caixas_cartao.has(0):
		var sb := StyleBoxEmpty.new()
		sb.set_content_margin_all(14)
		_caixas_cartao[0] = sb
	c.add_theme_stylebox_override("panel", _caixas_cartao[0])
	c.set_meta("estado", 2 if equipado else (1 if marcado_ else 0))
	c.queue_redraw()


## D-282: a cor do palco de cada item.
func _cor_do_item(i: int) -> Color:
	match aba:
		"pipa":
			return Economia.cor_raridade(i)   # D-332: a cor da raridade
		"linha":
			return Estilos.LINHAS[i]["cor"]
		"rabiola":
			var cs: Array = Estilos.RABIOLAS[i]["cores"]
			return cs[0] if not cs.is_empty() else Color(1.0, 0.45, 0.18)
	return CIANO


func _barra(rotulo: String, valor: float) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := E.rotulo(rotulo, 14, E.CINZA, false, 500)
	r.custom_minimum_size = Vector2(76, 0)
	h.add_child(r)
	var fundo := ProgressBar.new()
	fundo.show_percentage = false
	fundo.custom_minimum_size = Vector2(0, 10)
	fundo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fundo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = E.TURQUESA
	fg.set_corner_radius_all(5)
	fundo.add_theme_stylebox_override("background", bg)
	fundo.add_theme_stylebox_override("fill", fg)
	fundo.max_value = 1.0
	fundo.value = clampf(valor, 0.04, 1.0)
	h.add_child(fundo)
	return h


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


## Marca o cartão escolhido (borda turquesa; o equipado tem borda laranja).
func marcar(i: int) -> void:
	marcado = i
	if _aviso != null:
		_aviso.text = ""
	var equipado := _equipado(aba)
	for c in _grade.get_children():
		if c.has_meta("i"):
			var k := int(c.get_meta("i"))
			_pintar_cartao(c as Control, k == equipado, k == i and k != equipado)


func _comprar_rolo(i: int) -> void:
	var erro := String(host.call("_vitrine_comprar", aba, i))
	_aviso.add_theme_color_override("font_color", E.VERMELHO if erro != "" else E.TURQUESA)
	_aviso.text = (erro + ". Ganhe Kcoins nas missões, cortando e aparando.") if erro != "" else "+%s jardas na mochila" % Economia.kc(Economia.ROLO_JD)
	var guarda := _aviso.text
	recarregar()
	_aviso.text = guarda


func _apertou_acao2() -> void:
	if host == null:
		return
	host.call("_recarregar")
	recarregar()


func _apertou_acao() -> void:
	var i := marcado
	if i < 0 or host == null:
		return
	var eco := _eco()
	if eco != null and not eco.tem(aba, i):
		var erro := String(host.call("_vitrine_comprar", aba, i))
		if erro != "":
			_aviso.add_theme_color_override("font_color", E.VERMELHO)
			_aviso.text = erro + ". Ganhe Kcoins nas missões, cortando e aparando."
			return
	host.call("_usar", aba, i)
	recarregar()
	marcar(i)


## D-282: o palco do desenho no cartão: fundo na cor do item, um brilho
## redondo atrás e as etiquetas (categoria à esquerda, "SUA" à direita).
class _Palco extends Control:
	var cor := Color(0.24, 0.84, 0.78)
	var raridade := 0
	var etiqueta := ""
	var etiqueta_dir := ""
	var cor_etiqueta := Color(0, 0, 0, 0)   ## D-333: a cor da raridade (transparente: a do palco)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# D-336: o palco fica mais aberto (a moldura da raridade aparece atrás)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(cor.darkened(0.6), 0.5 if raridade == 0 else 0.18)
		sb.set_corner_radius_all(14)
		sb.anti_aliasing = true
		draw_style_box(sb, r)
		var c := size * Vector2(0.5, 0.55)
		var raio := minf(size.x, size.y) * 0.5
		for k in 5:
			draw_circle(c, raio * (1.0 - k * 0.17), Color(cor, 0.07))
		var f := E.Visual.fonte_condensada(800)
		if etiqueta != "":
			Moldura.fita(self, f, etiqueta, raridade, cor if cor_etiqueta.a <= 0.0 else cor_etiqueta)
		if etiqueta_dir != "":
			var w2 := f.get_string_size(etiqueta_dir, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0
			var et2 := StyleBoxFlat.new()
			et2.bg_color = Color(0.24, 0.84, 0.78)
			et2.set_corner_radius_all(10)
			et2.anti_aliasing = true
			draw_style_box(et2, Rect2(size.x - w2 - 8, 8, w2, 22))
			draw_string(f, Vector2(size.x - w2, 24), etiqueta_dir, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.03, 0.1, 0.1))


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
