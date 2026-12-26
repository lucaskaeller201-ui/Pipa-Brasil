extends Control
## D-334: MONTE SUA PIPA. Tela inteira por cima do jogo: à esquerda a prévia
## da pipa; à direita o formato (uma pipa pintada do catálogo: o voo é o
## dela), o desenho, as 4 cores, o nome e as suas pipas guardadas (até 6).
## Só o desenho muda: a física é a do formato (Economia.estilo_criado).
## O dono (host, o livre.gd) dá `economia` e usar_criacao(k).

const E := preload("res://game/ui/estilo_liso.gd")
const Telas := preload("res://game/ui/telas.gd")
const Economia := preload("res://game/loja/economia.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const PreviaPipa := preload("res://game/ui/previa_pipa.gd")
const PARTES := ["FUNDO", "COR 2", "COR 3", "TOPO"]

var host: Object
var atual := {}          ## a pipa que está sendo montada
var editando := -1       ## qual guardada está sendo mudada (-1 = nova)
var parte := 0           ## a cor que a paleta pinta
var _previa: Control
var _nome_previa: Label
var _lista: VBoxContainer
var _nome: LineEdit
var _aviso: Label


func _init(p_host: Object = null) -> void:
	host = p_host
	name = "Oficina"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var fundo := Panel.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.add_theme_stylebox_override("panel", E.caixa(Color(0.05, 0.055, 0.08, 0.98), 0))
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, 22)
	add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	m.add_child(h)
	# esquerda: título e a prévia
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(380, 0)
	esq.add_theme_constant_override("separation", 10)
	h.add_child(esq)
	esq.add_child(E.rotulo("MONTE SUA PIPA", 40, E.BRANCO, true))
	esq.add_child(E.rotulo("Só o desenho muda: ela voa como o formato escolhido.", 16, E.CINZA, false, 500))
	var palco := PanelContainer.new()
	palco.add_theme_stylebox_override("panel", E.caixa(E.CARTAO, 20))
	palco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(palco)
	_previa = PreviaPipa.new()
	_previa.name = "Previa"
	_previa.custom_minimum_size = Vector2(300, 300)
	palco.add_child(_previa)
	_nome_previa = E.rotulo("", 26, E.BRANCO, true)
	_nome_previa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	esq.add_child(_nome_previa)
	var bts := HBoxContainer.new()
	bts.add_theme_constant_override("separation", 10)
	esq.add_child(bts)
	var salvar := E.botao("GUARDAR", false, 22, 56.0)
	salvar.name = "Guardar"
	salvar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	salvar.pressed.connect(_guardar.bind(false))
	bts.add_child(salvar)
	var usar := E.botao("USAR ESTA", true, 22, 56.0)
	usar.name = "Usar"
	usar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	usar.pressed.connect(_guardar.bind(true))
	bts.add_child(usar)
	_aviso = E.rotulo("", 16, E.TURQUESA, false, 600)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	esq.add_child(_aviso)
	# direita: as escolhas (rolando)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dir)
	var topo := HBoxContainer.new()
	dir.add_child(topo)
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(esp)
	var fechar := Telas.BotaoFechar.new()
	fechar.name = "Fechar"
	fechar.custom_minimum_size = Vector2(48, 48)
	fechar.pressed.connect(func() -> void: visible = false)
	topo.add_child(fechar)
	var rol := ScrollContainer.new()
	RolarArrastando.ligar(rol)
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dir.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 10)
	rol.add_child(_lista)


func _eco() -> Object:
	return host.get("economia") if host != null else null


## Abre com uma pipa nova (o primeiro formato, cores do Brasil).
func abrir() -> void:
	visible = true
	if atual.is_empty():
		_nova()
	_aviso.text = ""
	_montar()


func _nova() -> void:
	var f: Array = Economia.formatos()
	atual = {"nome": "Minha pipa", "base": int(f[0]) if not f.is_empty() else 0, "padrao": "estrela",
		"cores": [Economia.PALETA[5].to_html(false), Economia.PALETA[3].to_html(false), Economia.PALETA[9].to_html(false), Economia.PALETA[1].to_html(false)]}
	editando = -1


func _montar() -> void:
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	_previa.set("estilo", Economia.estilo_criado(atual))
	_nome_previa.text = String(atual["nome"]).to_upper()
	# FORMATO
	_lista.add_child(_titulo("FORMATO"))
	var gf := HFlowContainer.new()
	gf.add_theme_constant_override("h_separation", 8)
	gf.add_theme_constant_override("v_separation", 8)
	_lista.add_child(gf)
	for k in Economia.formatos():
		var b := _escolha(String(Estilos.ESTILOS[k]["nome"]), int(atual["base"]) == int(k))
		b.name = "Formato%d" % int(k)
		b.pressed.connect(func() -> void:
			atual["base"] = int(k)
			_montar())
		gf.add_child(b)
	# DESENHO
	_lista.add_child(_titulo("DESENHO"))
	var gd := HFlowContainer.new()
	gd.add_theme_constant_override("h_separation", 8)
	gd.add_theme_constant_override("v_separation", 8)
	_lista.add_child(gd)
	for pd in Economia.PADROES:
		var b2 := _escolha(String(Economia.NOMES_PADROES[pd]), String(atual["padrao"]) == pd)
		b2.name = "Desenho" + String(pd).capitalize()
		b2.pressed.connect(func() -> void:
			atual["padrao"] = String(pd)
			_montar())
		gd.add_child(b2)
	# CORES: a parte e a paleta
	_lista.add_child(_titulo("CORES"))
	var hp := HBoxContainer.new()
	hp.add_theme_constant_override("separation", 8)
	_lista.add_child(hp)
	for k2 in 4:
		var b3 := _escolha(PARTES[k2], parte == k2)
		b3.name = "Parte%d" % k2
		b3.icon = _bolinha(Color.html(String(atual["cores"][k2])))
		b3.pressed.connect(func() -> void:
			parte = k2
			_montar())
		hp.add_child(b3)
	var gp := GridContainer.new()
	gp.columns = 8
	gp.add_theme_constant_override("h_separation", 8)
	gp.add_theme_constant_override("v_separation", 8)
	_lista.add_child(gp)
	for k3 in Economia.PALETA.size():
		var cor: Color = Economia.PALETA[k3]
		var bc := Button.new()
		bc.name = "Cor%d" % k3
		bc.custom_minimum_size = Vector2(52, 44)
		var marcada := Color.html(String(atual["cores"][parte])).is_equal_approx(Color(cor.to_html(false)))
		for st in ["normal", "hover", "pressed", "focus"]:
			bc.add_theme_stylebox_override(st, E.caixa(cor, 12, E.BRANCO if marcada else Color(1, 1, 1, 0.12), 3 if marcada else 1))
		bc.pressed.connect(func() -> void:
			var cs: Array = atual["cores"]
			cs[parte] = cor.to_html(false)
			_montar())
		gp.add_child(bc)
	# NOME
	_lista.add_child(_titulo("NOME"))
	_nome = LineEdit.new()
	_nome.name = "Nome"
	_nome.text = String(atual["nome"])
	_nome.max_length = Economia.NOME_CRIACAO_MAX
	_nome.custom_minimum_size = Vector2(0, 52)
	_nome.add_theme_font_size_override("font_size", 22)
	_nome.add_theme_stylebox_override("normal", E.caixa(E.CARTAO, 14))
	_nome.add_theme_stylebox_override("focus", E.caixa(E.CARTAO_CLARO, 14, E.ACENTO, 2))
	_nome.text_changed.connect(func(t: String) -> void:
		atual["nome"] = t
		_nome_previa.text = t.to_upper())
	_lista.add_child(_nome)
	# MINHAS PIPAS
	var eco := _eco()
	if eco == null:
		return
	var cr: Array = eco.get("criacoes")
	_lista.add_child(_titulo("MINHAS PIPAS  ·  %d de %d" % [cr.size(), Economia.MAX_CRIACOES]))
	var gm := HFlowContainer.new()
	gm.add_theme_constant_override("h_separation", 8)
	gm.add_theme_constant_override("v_separation", 8)
	_lista.add_child(gm)
	var nova := _escolha("+ NOVA", editando == -1)
	nova.name = "Nova"
	nova.pressed.connect(func() -> void:
		_nova()
		_montar())
	gm.add_child(nova)
	for k4 in cr.size():
		var em_uso := int(eco.get("criacao")) == k4
		var b4 := _escolha(String(cr[k4]["nome"]) + ("  ✓" if em_uso else ""), editando == k4)
		b4.name = "Minha%d" % k4
		b4.pressed.connect(func() -> void:
			atual = (cr[k4] as Dictionary).duplicate(true)
			editando = k4
			_montar())
		gm.add_child(b4)
	if editando >= 0:
		var apagar := E.botao("APAGAR ESTA", false, 18, 46.0)
		apagar.name = "Apagar"
		E.pintar(apagar, false, true)
		apagar.pressed.connect(func() -> void:
			eco.call("apagar_criacao", editando)
			_nova()
			_aviso.text = "Apagada."
			_montar())
		_lista.add_child(apagar)


## Guarda (e, com `usar`, já põe como a sua pipa).
func _guardar(usar: bool) -> void:
	var eco := _eco()
	if eco == null:
		return
	var k: int = eco.call("salvar_criacao", atual.duplicate(true), editando)
	if k < 0:
		_aviso.text = "Você já tem %d pipas montadas: apague uma para guardar outra." % Economia.MAX_CRIACOES
		return
	editando = k
	atual = (eco.get("criacoes")[k] as Dictionary).duplicate(true)
	if usar and host != null and host.has_method("usar_criacao"):
		host.call("usar_criacao", k)
		_aviso.text = "Pronto! É a sua pipa agora."
	else:
		_aviso.text = "Guardada em Minhas pipas."
	_montar()


func _titulo(t: String) -> Label:
	return E.rotulo(t, 20, E.ACENTO, true)


func _escolha(texto: String, marcado: bool) -> Button:
	var b := E.botao(texto, false, 18, 46.0)
	b.custom_minimum_size = Vector2(0, 46)
	E.pintar(b, marcado)
	return b


static var _bolinhas := {}


func _bolinha(c: Color) -> Texture2D:
	var chave := c.to_html(false)
	if not _bolinhas.has(chave):
		var img := Image.create(22, 22, false, Image.FORMAT_RGBA8)
		for y in 22:
			for x in 22:
				var d := Vector2(x - 10.5, y - 10.5).length()
				img.set_pixel(x, y, Color(c, clampf(10.5 - d, 0.0, 1.0)) if d < 9.0 else Color(1, 1, 1, clampf(11.0 - d, 0.0, 1.0) * 0.9))
		_bolinhas[chave] = ImageTexture.create_from_image(img)
	return _bolinhas[chave]
