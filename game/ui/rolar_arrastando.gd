class_name RolarArrastando
extends Node
## D-311: rolar arrastando o dedo na lista (Mochila, Loja, Ajustes...), como
## em qualquer celular. Antes só a barrinha do lado rolava: os cartões e
## botões seguravam o toque. Arrastou mais que uns pontos: rola (com embalo
## ao soltar) e o botão embaixo do dedo não é apertado.

const LIMIAR := 14.0       ## pontos de arrasto até virar rolagem
const ATRITO := 4.0        ## o embalo cai assim por segundo

var alvo: ScrollContainer
var _apertado := false
var _rolando := false
var _inicio := Vector2.ZERO
var _ultimo := Vector2.ZERO
var _vel := 0.0
var _usa_toque := false
var _injetando := false
## D-352: tela de toque: o ScrollContainer rola sozinho (os de dentro deixam
## o toque passar); aqui só cancela o botão embaixo do dedo
var _nativo := DisplayServer.is_touchscreen_available()


static func ligar(sc: ScrollContainer) -> Node:
	var n: Node = (load("res://game/ui/rolar_arrastando.gd") as GDScript).new()
	n.set("alvo", sc)
	n.name = "RolarArrastando"
	sc.add_child(n, false, Node.INTERNAL_MODE_FRONT)
	return n


func _ready() -> void:
	set_process(true)
	# D-352: o Lucas ainda não conseguia rolar arrastando no iPhone. O próprio
	# ScrollContainer do Godot rola arrastando em tela de toque, mas só quando
	# o que está dentro deixa o toque passar (MOUSE_FILTER_PASS): os cartões e
	# botões seguravam (STOP). Agora tudo dentro da lista deixa passar (o botão
	# continua funcionando no toque curto).
	_deixar_passar(alvo)
	get_tree().node_added.connect(_novo)
	if alvo != null:
		alvo.scroll_deadzone = int(LIMIAR)


func _novo(n: Node) -> void:
	if alvo != null and is_instance_valid(alvo) and n is Control and alvo.is_ancestor_of(n):
		_deixar_passar(n)


static func _deixar_passar(n: Node) -> void:
	if n == null:
		return
	if n is Control and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP and not (n is ScrollBar):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	for c in n.get_children():
		_deixar_passar(c)


func _dentro(p: Vector2) -> bool:
	return alvo != null and alvo.is_visible_in_tree() and alvo.get_global_rect().has_point(p)


func _input(e: InputEvent) -> void:
	if alvo == null or _injetando:
		return
	# rolando: o mouse (o de verdade ou o que o celular cria do toque) não
	# chega nos botões
	if _rolando and e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		if _usa_toque:
			return
	var apertou := false
	var soltou := false
	var moveu := false
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch:
		_usa_toque = true
		if (e as InputEventScreenTouch).index != 0:
			return
		pos = (e as InputEventScreenTouch).position
		apertou = (e as InputEventScreenTouch).pressed
		soltou = not apertou
	elif e is InputEventScreenDrag:
		_usa_toque = true
		if (e as InputEventScreenDrag).index != 0:
			return
		pos = (e as InputEventScreenDrag).position
		moveu = true
	elif not _usa_toque and e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (e as InputEventMouseButton).position
		apertou = (e as InputEventMouseButton).pressed
		soltou = not apertou
	elif not _usa_toque and e is InputEventMouseMotion and _apertado:
		pos = (e as InputEventMouseMotion).position
		moveu = true
	else:
		return
	if apertou:
		_apertado = _dentro(pos)
		_rolando = false
		_inicio = pos
		_ultimo = pos
		_vel = 0.0
		return
	if not _apertado:
		return
	if moveu:
		if not _rolando and absf(pos.y - _inicio.y) > LIMIAR:
			_rolando = true
			_cancelar_botao()
		if _rolando and _usa_toque and _nativo:
			pass   # D-352: no celular quem rola é o próprio ScrollContainer (não rola em dobro)
		elif _rolando:
			var dy := pos.y - _ultimo.y
			alvo.scroll_vertical = int(alvo.scroll_vertical - dy)
			var dt := maxf(get_process_delta_time(), 1.0 / 120.0)
			_vel = lerpf(_vel, -dy / dt, 0.5)
			get_viewport().set_input_as_handled()
		_ultimo = pos
		return
	if soltou:
		_apertado = false
		_rolando = false


## Virou rolagem: o botão que estava embaixo do dedo "vê" o dedo saindo de
## cima dele, e ao soltar não dispara.
func _cancelar_botao() -> void:
	var m := InputEventMouseMotion.new()
	m.position = Vector2(-99999.0, -99999.0)
	m.global_position = m.position
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	_injetando = true
	get_viewport().push_input(m)
	_injetando = false


func _process(delta: float) -> void:
	if _apertado or absf(_vel) < 5.0 or alvo == null or (_usa_toque and _nativo):
		return
	alvo.scroll_vertical = int(alvo.scroll_vertical + _vel * delta)
	_vel *= exp(-ATRITO * delta)
