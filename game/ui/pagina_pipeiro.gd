extends Control
## D-279: a página PIPEIRO no estilo liso. À esquerda o seu pipeiro de
## verdade, de frente (a mesma câmera do Perfil: livre.gd _camera_perfil),
## com "‹ boneco ›" embaixo; à direita as escolhas à vista: camisa de time,
## boné, cordão e tom de pele (toque e já veste). D-280: a roupa é a camisa
## de time ou o agasalho preto (as pipeiras sempre de agasalho).

const E := preload("res://game/ui/estilo_liso.gd")
const Visual := preload("res://game/ui/visual.gd")
const Pessoa := preload("res://game/world/pessoa.gd")
const Camisas := preload("res://game/world/camisas.gd")

var host: Node
var cartao := Rect2()
var direita := Rect2()
var _painel: Panel
var _rol: ScrollContainer
var _lista: VBoxContainer
var _seta_e: Button
var _seta_d: Button
var _nome_boneco: Label


func _init(p_host: Node = null) -> void:
	host = p_host
	name = "Pipeiro"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_painel = Panel.new()
	_painel.add_theme_stylebox_override("panel", E.caixa(Color(E.FUNDO, 0.96), 18))
	add_child(_painel)
	var t := E.rotulo("SEU PIPEIRO", 40, E.BRANCO, true)
	t.position = Vector2(28, 12)
	_painel.add_child(t)
	var s := E.rotulo("Toque e já veste. Fica salvo.", 17, E.CINZA, false, 500)
	s.position = Vector2(30, 62)
	_painel.add_child(s)
	_rol = ScrollContainer.new()
	RolarArrastando.ligar(_rol)   # D-311: rolar arrastando o dedo
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_painel.add_child(_rol)
	_lista = VBoxContainer.new()
	_lista.name = "Escolhas"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	_rol.add_child(_lista)
	_seta_e = E.botao("<", false, 30, 56.0)
	_seta_e.name = "BonecoAnterior"
	_seta_e.custom_minimum_size = Vector2(60, 56)
	_seta_e.pressed.connect(func() -> void: _mudar_boneco(-1))
	add_child(_seta_e)
	_seta_d = E.botao(">", false, 30, 56.0)
	_seta_d.name = "BonecoProximo"
	_seta_d.custom_minimum_size = Vector2(60, 56)
	_seta_d.pressed.connect(func() -> void: _mudar_boneco(1))
	add_child(_seta_d)
	_nome_boneco = E.rotulo("", 20, E.BRANCO, false, 700)
	_nome_boneco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome_boneco.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nome_boneco.add_theme_stylebox_override("normal", E.caixa(Color(E.FUNDO, 0.88), 24))
	add_child(_nome_boneco)
	resized.connect(_posicionar)
	visibility_changed.connect(_avisar_camera)
	_posicionar()
	atualizar()


func _posicionar() -> void:
	var t := size if size.x > 10.0 else get_viewport_rect().size
	var x0 := 128.0
	var y0 := 104.0
	var alto := t.y - y0 - 18.0
	var cw := clampf(roundf((t.x - x0 - 24.0) * 0.34), 300.0, 460.0)
	cartao = Rect2(x0, y0, cw, alto)
	direita = Rect2(x0 + cw + 18.0, y0, t.x - 24.0 - (x0 + cw + 18.0), alto)
	if _painel == null:
		return
	_painel.position = direita.position
	_painel.size = direita.size
	_rol.position = Vector2(28, 100)
	_rol.size = direita.size - Vector2(56, 116)
	var ys := cartao.end.y - 66.0
	_seta_e.position = Vector2(cartao.get_center().x - 130.0, ys)
	_seta_d.position = Vector2(cartao.get_center().x + 82.0, ys)
	_nome_boneco.position = Vector2(cartao.get_center().x - 76.0, ys + 2.0)
	_nome_boneco.size = Vector2(152, 44)
	_avisar_camera()
	queue_redraw()


## Enquanto a página aparece, a câmera do lobby olha o pipeiro no cartão.
func _avisar_camera() -> void:
	if host == null:
		return
	if is_visible_in_tree():
		host.set("perfil_aberto", true)
		host.set("rect_boneco", Rect2(cartao.position + Vector2(0, 8), Vector2(cartao.size.x, cartao.size.y - 84.0)))
	elif bool(host.get("perfil_aberto")):
		var j: Node = get_parent().get("_pag_perfil") if get_parent() != null else null
		if j == null or not (j as Control).visible:
			host.set("perfil_aberto", false)
			host.set("rect_boneco", Rect2())


func _mudar_boneco(passo: int) -> void:
	var n := posmod(int(host.get("_meu_boneco")) + passo, Pessoa.BONECOS.size())
	host.call("_trocar_boneco", n)
	host.call("_salvar_preferencias")
	atualizar()


func atualizar() -> void:
	if _lista == null or host == null:
		return
	var b := int(host.get("_meu_boneco"))
	_nome_boneco.text = Pessoa.nome_do_boneco(b)
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	var homem := Pessoa.veste_time(Pessoa.arquivo_do_boneco(b))
	# D-280: a roupa: camisa de time (short e chinelo) ou o agasalho preto
	var agasalho := not homem or String(host.get("minha_roupa")) == "agasalho"
	if Pessoa.ANIME:
		agasalho = false   # D-287: só os sobretudos de anime
	else:
		_grupo("Roupa", "" if homem else "A camisa de time ainda não serve nas pipeiras.")
		var opcoes: Array = [[0, "CAMISA DE TIME"], [1, "AGASALHO PRETO"]] if homem else [[1, "AGASALHO PRETO"]]
		var roupa := E.escolhas("Roupa", opcoes, 1 if agasalho else 0, func(v: Variant) -> void:
			host.call("_definir_visual", "roupa", int(v))
			atualizar(), 22)
		_lista.add_child(roupa)
		var esp0 := Control.new()
		esp0.custom_minimum_size = Vector2(0, 6)
		_lista.add_child(esp0)
	if homem and not agasalho:
		_grupo("Roupa de anime" if Pessoa.ANIME else "Camisa de time", "")
		var g := GridContainer.new()
		g.name = "Times"
		g.columns = clampi(int(maxf(_rol.size.x, 600.0) / 190.0), 2, 4)
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		_lista.add_child(g)
		for i in Pessoa.n_visuais():
			var tb := _Time.new(i, i == int(host.get("_meu_time")))
			tb.name = "Time%d" % i
			E.pulinho(tb)
			tb.pressed.connect(func() -> void:
				host.call("_definir_visual", "time", i)
				# D-282: só marca (antes refazia a página inteira a cada toque: travava)
				for irmao in g.get_children():
					irmao.set("escolhido", irmao == tb)
					(irmao as CanvasItem).queue_redraw())
			g.add_child(tb)
	# boné, cordão e pele em bolinhas
	var bones: Array = []
	for i in Pessoa.BONES.size():
		bones.append([String(Pessoa.BONES[i][0]), Pessoa.BONES[i][1]])
	var cordoes: Array = []
	for i in Pessoa.CORDOES.size():
		cordoes.append([String(Pessoa.CORDOES[i][0]), Pessoa.CORDOES[i][1]])
	if not bool(host.get("SEM_BONE_E_CORDAO")):   # D-295: sem boné e sem cordão
		_bolinhas("Boné", "Bones", bones, int(host.get("_meu_bone")), "bone")
		_bolinhas("Cordão", "Cordoes", cordoes, int(host.get("_meu_cordao")), "cordao")
	if true:   # D-280: o tom de pele vale para todos
		var tons: Array = []
		for i in Pessoa.TONS.size():
			tons.append([String(Pessoa.TONS[i][0]), Pessoa.TONS[i][1]])
		_bolinhas("Tom de pele", "Tons", tons, int(host.get("_minha_pele")), "pele")


func _grupo(t: String, nota: String) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_lista.add_child(h)
	h.add_child(E.rotulo(t.to_upper(), 26, E.BRANCO, true))
	var n := E.rotulo(nota, 18, E.TURQUESA, false, 600)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	return n


func _bolinhas(titulo: String, nome: String, opcoes: Array, atual: int, qual: String) -> void:
	var rot := _grupo(titulo, String(opcoes[atual][0]) if atual < opcoes.size() else "")
	var h := HBoxContainer.new()
	h.name = nome
	h.add_theme_constant_override("separation", 12)
	_lista.add_child(h)
	for i in opcoes.size():
		var b := _Cor.new()
		b.name = "%s%d" % [nome, i]
		b.cor = opcoes[i][1]
		b.escolhida = i == atual
		b.tooltip_text = String(opcoes[i][0])
		b.pressed.connect(func() -> void:
			host.call("_definir_visual", qual, i)
			# D-282: só marca a bolinha e o nome (sem refazer a página)
			for irmao in h.get_children():
				irmao.set("escolhida", irmao == b)
				(irmao as CanvasItem).queue_redraw()
			if rot != null:
				rot.text = String(opcoes[i][0]))
		E.pulinho(b)
		h.add_child(b)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 6)
	_lista.add_child(esp)


func _draw() -> void:
	# o cartão do boneco: borda turquesa e o rodapé para as setas
	var borda := StyleBoxFlat.new()
	borda.draw_center = false
	borda.set_corner_radius_all(18)
	borda.set_border_width_all(2)
	borda.border_color = Color(E.TURQUESA, 0.55)
	borda.anti_aliasing = true
	draw_style_box(borda, cartao)
	var rod := E.caixa(Color(E.FUNDO, 0.85), 0)
	rod.corner_radius_bottom_left = 18
	rod.corner_radius_bottom_right = 18
	draw_style_box(rod, Rect2(cartao.position.x, cartao.end.y - 76.0, cartao.size.x, 76.0))


## Um time: as cores da camisa e o nome; o escolhido com borda laranja.
class _Time extends Button:
	var i := 0
	var escolhido := false

	func _init(p_i: int, p_esc: bool) -> void:
		i = p_i
		escolhido = p_esc
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(180, 62)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		var t: Dictionary = Pessoa.visual(i)
		# D-282: em relevo, como os botões; o escolhido laranja com o visto
		draw_style_box(E.caixa_botao(E.ACENTO if escolhido else E.BOTAO_FUNDO, false, 18), Rect2(Vector2.ZERO, size))
		var meio := (size.y - E.LABIO) * 0.5
		# a camisinha: metade com cada cor
		var c := Vector2(32.0, meio)
		draw_circle(c, 18.0, t["c1"])
		draw_colored_polygon(_meia(c, 18.0), t["c2"])
		draw_arc(c, 18.0, 0.0, TAU, 32, Color(1, 1, 1, 0.75), 2.0, true)
		var f := Visual.fonte_condensada(700)
		draw_string(f, Vector2(60.0, meio + 8.0), String(t["nome"]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 70.0, 21, Color(1, 1, 1))

	func _meia(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array([c])
		for k in 17:
			var a := -PI * 0.5 + PI * k / 16.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts


## Bolinha de cor (boné, cordão, pele); "sem" (cor transparente) leva um risco.
class _Cor extends Button:
	var cor := Color.WHITE
	var escolhida := false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(66, 66)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 6.0
		# D-282: bolinha em relevo (sombra embaixo e brilho em cima)
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.3))
		if cor.a < 0.01:
			draw_circle(c, r, Color(0.17, 0.18, 0.24))
			draw_line(c + Vector2(-r * 0.6, r * 0.6), c + Vector2(r * 0.6, -r * 0.6), Color(0.95, 0.4, 0.35), 4.0, true)
		else:
			draw_circle(c, r, cor)
			draw_arc(c, r * 0.72, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.35), 3.0, true)
		draw_arc(c, r + 3.0, 0.0, TAU, 40, Color(1.0, 0.45, 0.18) if escolhida else Color(1, 1, 1, 0.22), 5.0 if escolhida else 2.0, true)
		if escolhida:
			# o visto no canto
			var v := c + Vector2(r * 0.72, -r * 0.72)
			draw_circle(v, 10.0, Color(1.0, 0.45, 0.18))
			draw_polyline(PackedVector2Array([v + Vector2(-5, 0), v + Vector2(-1.5, 4), v + Vector2(5, -4)]), Color.WHITE, 2.5, true)
