extends Control
## D-337: FEIRA DE TROCA. Tela inteira por cima do jogo: o Seu Zé da feira
## troca pipas que você tem por uma mais rara (Economia.TROCAS). Um cartão por
## troca: as pipas que ele leva (em fichinhas), a seta e a pipa que ele dá
## (a prévia, na moldura da raridade dela). TROCAR pede a confirmação antes.
## O dono (host, o livre.gd) dá `economia` e `modo` (a pipa equipada).

const E := preload("res://game/ui/estilo_liso.gd")
const Telas := preload("res://game/ui/telas.gd")
const Economia := preload("res://game/loja/economia.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const PreviaPipa := preload("res://game/ui/previa_pipa.gd")
const Moldura := preload("res://game/ui/moldura_raridade.gd")

var host: Object
var _lista: HBoxContainer
var _aviso: Label
var _confirmar := -1   ## a troca esperando o "CONFIRMAR"


func _init(p_host: Object = null) -> void:
	host = p_host
	name = "Feira"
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
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var tit := VBoxContainer.new()
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_constant_override("separation", 0)
	topo.add_child(tit)
	tit.add_child(E.rotulo("FEIRA DE TROCA", 40, E.BRANCO, true))
	tit.add_child(E.rotulo("O Seu Zé leva pipas que você tem e dá uma mais rara. Cada troca uma vez por dia; amanhã ele traz outras.", 16, E.CINZA, false, 500))
	var fechar := Telas.BotaoFechar.new()
	fechar.name = "Fechar"
	fechar.custom_minimum_size = Vector2(48, 48)
	fechar.pressed.connect(func() -> void: visible = false)
	topo.add_child(fechar)
	_aviso = E.rotulo("", 18, E.TURQUESA, false, 700)
	v.add_child(_aviso)
	_lista = HBoxContainer.new()
	_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 16)
	v.add_child(_lista)


func abrir() -> void:
	visible = true
	_confirmar = -1
	_aviso.text = ""
	_montar()


func _eco() -> Object:
	return host.get("economia") if host != null else null


func _equipada() -> int:
	var modo: Object = host.get("modo") if host != null else null
	return int(modo.get("you_style")) if modo != null else -1


func _montar() -> void:
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	var eco := _eco()
	if eco == null:
		return
	var hoje := Economia.hoje()
	for k in Economia.TROCAS.size():
		_lista.add_child(_cartao(eco, k, hoje))


func _cartao(eco: Object, k: int, hoje: String) -> Control:
	var tr: Array = Economia.TROCAS[k]
	var de := int(tr[0])
	var n := int(tr[1])
	var para := int(tr[2])
	var premio: int = eco.call("feira_premio", k, hoje)
	var tem: int = eco.call("feira_quantas", k, _equipada())
	var feita: bool = eco.call("feira_feita", k, hoje)
	var c := PanelContainer.new()
	c.name = "Troca%d" % k
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(16)
	c.add_theme_stylebox_override("panel", sb)
	c.set_meta("r", para)
	c.set_meta("estado", 0)
	c.draw.connect(Moldura.desenhar.bind(c))
	if para >= Economia.Raridade.LENDARIA:
		var an := Moldura.Anima.new()
		c.add_child(an)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(v)
	# o que ele leva
	var leva := E.rotulo("%d %s" % [n, (String(Economia.RARIDADES[de]) + "s").to_upper()], 22, Economia.CORES_RARIDADE[de], true)
	v.add_child(leva)
	v.add_child(E.rotulo("Você tem %d (fora a equipada)" % tem, 15, E.CINZA, false, 600))
	var seta := E.rotulo("▼  por  ▼", 18, E.BRANCO, true)
	seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(seta)
	# o que ele dá
	var pv := PreviaPipa.new()
	pv.custom_minimum_size = Vector2(0, 170)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if premio >= 0:
		pv.set("estilo", Estilos.ESTILOS[premio])
	v.add_child(pv)
	var nome := E.rotulo(String(Estilos.ESTILOS[premio]["nome"]) if premio >= 0 else "Você já tem todas", 22, E.BRANCO, true)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.clip_text = true
	v.add_child(nome)
	var rr := E.rotulo("1 " + String(Economia.RARIDADES[para]).to_upper(), 18, Economia.CORES_RARIDADE[para], true)
	rr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rr)
	var esp := Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(esp)
	var b := E.botao("TROCAR", true, 22, 56.0)
	b.name = "Trocar"
	if feita:
		b.text = "FEITA HOJE"
		b.disabled = true
	elif premio < 0:
		b.text = "TEM TODAS"
		b.disabled = true
	elif tem < n:
		b.text = "FALTAM %d" % (n - tem)
		b.disabled = true
	elif _confirmar == k:
		b.text = "CONFIRMAR"
	b.pressed.connect(_trocar.bind(k))
	v.add_child(b)
	if _confirmar == k:
		var paga: Array = eco.call("feira_pagamento", k, _equipada())
		var nomes: Array = []
		for e in paga:
			nomes.append(String(Estilos.ESTILOS[int(e)]["nome"]))
		var lv := E.rotulo("Saem da mochila: " + ", ".join(nomes), 14, E.CINZA, false, 600)
		lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(lv)
	return c


func _trocar(k: int) -> void:
	var eco := _eco()
	if eco == null:
		return
	if _confirmar != k:
		_confirmar = k   # primeiro toque: mostra o que sai e pede confirmação
		_aviso.text = "Confira as pipas que saem e toque em CONFIRMAR."
		_montar()
		return
	var hoje := Economia.hoje()
	var premio: int = eco.call("feira_premio", k, hoje)
	var erro: String = eco.call("feira_trocar", k, hoje, _equipada())
	_confirmar = -1
	if erro == "":
		_aviso.text = "Fechado! A %s está na sua mochila." % String(Estilos.ESTILOS[premio]["nome"])
	else:
		_aviso.text = erro
	_montar()
