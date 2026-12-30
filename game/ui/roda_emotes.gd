extends Control
## D-354: a roda de emotes (pedido do Lucas): toca no seu pipeiro no lobby
## (ou no botão de emote na partida) e abre uma roda com 8 espaços; toque ou
## arraste até um e solte. As setas trocam de página (são 16 emotes). Cada
## espaço mostra o boneco na pose do emote (desenhado pela própria pose), o
## nome e a cor da raridade. Tocar fora da roda (ou no X do meio) fecha.

const Visual := preload("res://game/ui/visual.gd")
const EmotesDados := preload("res://game/world/emotes.gd")

signal escolheu(id: String)
signal fechou

const POR_PAGINA := 8
var pagina := 0
var _sob := -1          ## espaço sob o dedo (-1 nenhum)
var _apertado := false
var _abre := 0.0        ## animação de abrir (0..1)
var _seta_e: Rect2
var _seta_d: Rect2


func _ready() -> void:
	name = "RodaEmotes"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func abrir() -> void:
	if size.x < 2.0 and get_parent() is CanvasLayer:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		size = get_viewport_rect().size
	visible = true
	_abre = 0.0
	_sob = -1
	_apertado = false
	queue_redraw()


func fechar() -> void:
	if visible:
		visible = false
		fechou.emit()


func paginas() -> int:
	return ceili(EmotesDados.todos().size() / float(POR_PAGINA))


func emotes_da_pagina() -> Array:
	var t: Array = EmotesDados.todos()
	return t.slice(pagina * POR_PAGINA, mini((pagina + 1) * POR_PAGINA, t.size()))


func _process(delta: float) -> void:
	if visible and _abre < 1.0:
		_abre = minf(1.0, _abre + delta * 7.0)
		queue_redraw()


func _centro() -> Vector2:
	return size * 0.5


func _raio() -> float:
	return minf(size.x, size.y) * 0.4


## Em que espaço está o ponto (-1 = no miolo ou fora da roda).
func espaco_em(pt: Vector2) -> int:
	var d := pt - _centro()
	var r := _raio()
	if d.length() < r * 0.34 or d.length() > r * 1.08:
		return -1
	# espaço 0 em cima, no sentido do relógio
	var ang := fposmod(atan2(d.x, -d.y) + PI / POR_PAGINA, TAU)
	var k := int(ang / (TAU / POR_PAGINA))
	return k if k < emotes_da_pagina().size() else -1


func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2.INF
	var solta := false
	var aperta := false
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
		aperta = (ev as InputEventMouseButton).pressed
		solta = not aperta
	elif ev is InputEventScreenTouch:
		pos = (ev as InputEventScreenTouch).position
		aperta = (ev as InputEventScreenTouch).pressed
		solta = not aperta
	elif ev is InputEventMouseMotion or ev is InputEventScreenDrag:
		pos = ev.position
	if not pos.is_finite():
		return
	accept_event()
	if aperta:
		_apertado = true
	var k := espaco_em(pos)
	if k != _sob:
		_sob = k
		queue_redraw()
	if solta and _apertado:
		_apertado = false
		if _seta_e.has_point(pos):
			mudar_pagina(-1)
			return
		if _seta_d.has_point(pos):
			mudar_pagina(1)
			return
		if k >= 0:
			var id := String(emotes_da_pagina()[k]["id"])
			visible = false
			escolheu.emit(id)
		elif (pos - _centro()).length() > _raio() * 1.08 or (pos - _centro()).length() < _raio() * 0.3:
			fechar()


func mudar_pagina(d: int) -> void:
	pagina = posmod(pagina + d, paginas())
	_sob = -1
	queue_redraw()


func _draw() -> void:
	var c := _centro()
	var r := _raio() * (0.85 + 0.15 * _abre)
	var a := _abre
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.02, 0.06, 0.45 * a))
	var lista := emotes_da_pagina()
	var fonte := Visual.fonte_condensada(600)
	var passo := TAU / POR_PAGINA
	for k in POR_PAGINA:
		var a0 := -PI * 0.5 - passo * 0.5 + passo * k + 0.02
		var a1 := a0 + passo - 0.04
		var tem := k < lista.size()
		var e: Dictionary = lista[k] if tem else {}
		var cor_r: Color = EmotesDados.CORES_RARIDADE[int(e.get("raridade", 0))] if tem else Color(0.4, 0.4, 0.45)
		var fundo := Color(0.06, 0.08, 0.13, 0.86 * a)
		if k == _sob:
			fundo = Color(cor_r.r * 0.45, cor_r.g * 0.45, cor_r.b * 0.45, 0.92 * a)
		var pts := PackedVector2Array()
		var n := 14
		for j in n + 1:
			var ang := lerpf(a0, a1, float(j) / n)
			pts.append(c + Vector2(cos(ang), sin(ang)) * r)
		for j in range(n, -1, -1):
			var ang2 := lerpf(a0, a1, float(j) / n)
			pts.append(c + Vector2(cos(ang2), sin(ang2)) * r * 0.36)
		draw_colored_polygon(pts, fundo)
		# a borda de fora na cor da raridade
		var arco := PackedVector2Array()
		for j in n + 1:
			var ang3 := lerpf(a0, a1, float(j) / n)
			arco.append(c + Vector2(cos(ang3), sin(ang3)) * (r - 3.0))
		draw_polyline(arco, Color(cor_r, a), 5.0 if k == _sob else 3.0, true)
		if not tem:
			continue
		var meio_a := (a0 + a1) * 0.5
		var centro_esp := c + Vector2(cos(meio_a), sin(meio_a)) * r * 0.66
		_boneco(e, centro_esp + Vector2(0, -r * 0.07), r * 0.25, Color(1, 1, 1, a))
		var nome := String(e["nome"])
		var tam := int(clampf(r * 0.075, 11.0, 20.0))
		var largura := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(fonte, centro_esp + Vector2(-largura * 0.5, r * 0.23), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, a))
	# o miolo: o emote sob o dedo (nome e raridade) ou fechar
	draw_circle(c, r * 0.32, Color(0.04, 0.05, 0.09, 0.95 * a))
	draw_arc(c, r * 0.32, 0.0, TAU, 40, Color(1, 1, 1, 0.25 * a), 2.0, true)
	var t1 := "EMOTES"
	var t2 := "toque e solte"
	var cor_t := Color(1, 1, 1, a)
	if _sob >= 0:
		var es: Dictionary = lista[_sob]
		t1 = String(es["nome"])
		t2 = String(EmotesDados.NOMES_RARIDADE[int(es["raridade"])]).to_upper()
		cor_t = Color(EmotesDados.CORES_RARIDADE[int(es["raridade"])], a)
	var f1 := int(clampf(r * 0.085, 12.0, 22.0))
	var w1 := fonte.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, f1).x
	draw_string(fonte, c + Vector2(-w1 * 0.5, -2.0), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, Color(1, 1, 1, a))
	var f2 := int(f1 * 0.7)
	var w2 := fonte.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, f2).x
	draw_string(fonte, c + Vector2(-w2 * 0.5, f2 + 4.0), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, f2, cor_t)
	# página e setas (embaixo da roda)
	var pg := "%d/%d" % [pagina + 1, paginas()]
	var fp := int(f1 * 0.8)
	var wp := fonte.get_string_size(pg, HORIZONTAL_ALIGNMENT_LEFT, -1, fp).x
	var base := c + Vector2(0, r * 1.12 + fp)
	draw_string(fonte, base + Vector2(-wp * 0.5, 0), pg, HORIZONTAL_ALIGNMENT_LEFT, -1, fp, Color(1, 1, 1, 0.85 * a))
	var s := r * 0.13
	_seta_e = Rect2(base + Vector2(-wp - s * 2.6, -s * 1.1), Vector2(s * 1.8, s * 1.6))
	_seta_d = Rect2(base + Vector2(wp + s * 0.8, -s * 1.1), Vector2(s * 1.8, s * 1.6))
	for par in [[_seta_e, -1.0], [_seta_d, 1.0]]:
		var rr: Rect2 = par[0]
		var dd := float(par[1])
		var cc := rr.get_center()
		draw_circle(cc, s * 0.8, Color(0.06, 0.08, 0.13, 0.9 * a))
		draw_colored_polygon(PackedVector2Array([cc + Vector2(dd * s * 0.4, 0), cc + Vector2(-dd * s * 0.25, -s * 0.4), cc + Vector2(-dd * s * 0.25, s * 0.4)]), Color(1, 1, 1, a))


## O bonequinho na pose do emote (a mesma pose que o pipeiro faz), de frente.
func _boneco(e: Dictionary, onde: Vector2, h: float, cor: Color) -> void:
	var t := float(e.get("icone_t", float(e["dur"]) * 0.35))
	var pose: Dictionary = EmotesDados.amostrar(String(e["id"]), t)
	var esc := h / 1.85
	var pulo := float(pose["pulo"])
	var sobe := pulo - 0.45 * float(pose["ag"])   # o corpo sobe (pulo) ou desce (agachado)
	# de frente: a direita do boneco fica na esquerda da tela; y do pé = 0
	var pt := func(x: float, y: float) -> Vector2:
		return onde + Vector2(-x, -y + 0.95) * esc
	var quadril := Vector2(0.0, 0.95 + sobe)
	var peito := Vector2(-0.05 * float(pose["lat"]), 1.42 + sobe)
	var w := maxf(2.0, h * 0.075)
	draw_line(pt.call(quadril.x, quadril.y), pt.call(peito.x, peito.y), cor, w * 1.4, true)
	for lado in [1.0, -1.0]:
		var ombro := peito + Vector2(0.18 * lado, 0.0)
		var m3: Vector3 = pose["md"] if lado > 0.0 else pose["me"]
		var mao := Vector2(m3.x, m3.y + sobe)
		var p3: Vector3 = pose["pd"] if lado > 0.0 else pose["pe"]
		var meio := (ombro + mao) * 0.5
		var fora := (Vector2(p3.x, p3.y + sobe) - meio).normalized() * 0.08
		var cot := meio + fora
		draw_polyline(PackedVector2Array([pt.call(ombro.x, ombro.y), pt.call(cot.x, cot.y), pt.call(mao.x, mao.y)]), cor, w, true)
		draw_circle(pt.call(mao.x, mao.y), w * 0.75, cor)
		var pe_y := maxf(pulo, 0.0) + 0.02
		var joelho := Vector2(0.11 * lado + 0.07 * lado * float(pose["ag"]), (quadril.y + pe_y) * 0.5)
		draw_polyline(PackedVector2Array([pt.call(0.09 * lado, quadril.y), pt.call(joelho.x, joelho.y), pt.call(0.13 * lado, pe_y)]), cor, w * 1.1, true)
	draw_circle(pt.call(peito.x, peito.y + 0.27), h * 0.1, cor)
