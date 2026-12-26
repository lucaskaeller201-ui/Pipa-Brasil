extends Control
## D-277: a janela do PERFIL (tocar no seu cartão, no alto do lobby).
## À esquerda o seu pipeiro de verdade, de frente (a câmera do lobby o
## enquadra no cartão: livre.gd _camera_perfil), com as setas < > para
## trocar o boneco; embaixo o nome, o título e o nível. À direita o apelido,
## o título (entre os que você já tem), o ícone e a cor do seu avatar e os
## seus números. SALVAR guarda; CANCELAR volta como estava.

const E := preload("res://game/ui/estilo_liso.gd")
const Visual := preload("res://game/ui/visual.gd")
const Economia := preload("res://game/loja/economia.gd")
const Pessoa := preload("res://game/world/pessoa.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")

const PAD := 28.0
const TOPO := 72.0      ## a faixa do título PERFIL
const RODAPE := 150.0   ## no cartão: nome, título e nível embaixo do boneco

var host: Node
var painel := Rect2()
var cartao := Rect2()
var direita := Rect2()   ## D-278: o painel da direita (separado do cartão)
# rascunho (só vale ao SALVAR)
var boneco := 0
var _boneco_antes := 0
var titulo := -1
var icone := 0
var cor := 2

var _caixa_dir: VBoxContainer
var _apelido: LineEdit
var _botao_titulo: Button
var _icones: HBoxContainer
var _cores: HBoxContainer
var _numeros := {}
var _nome_boneco: Label
var _nome: Label
var _titulo_txt: Label
var _nivel: Label
var _seta_e: Button
var _seta_d: Button
var _visual: Button
var _cancelar: Button
var _salvar: Button
var _titulo_janela: Label

const NUMEROS := [
	["t:corte", "Cortes"], ["t:aparar", "Aparadas"], ["t:pegar", "Avoadas pegas"], ["c", "Troféus"],   # D-301: troféus de campeão (as missões estão na aba MISSÕES)
	["t:tempo_no_alto", "Tempo no alto"], ["m:linha_m", "Maior linha"], ["k", "Kcoins ganhos"], ["e:melhor_sequencia", "Melhor sequência"],
]


func _init(p_host: Node = null) -> void:
	host = p_host
	name = "JanelaPerfil"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_titulo_janela = E.rotulo("PERFIL", 44, E.BRANCO, true)
	add_child(_titulo_janela)
	# o cartão do boneco: setas e os textos de baixo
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
	_nome_boneco.name = "NomeBoneco"
	_nome_boneco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome_boneco.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nome_boneco.add_theme_stylebox_override("normal", E.caixa(Color(E.FUNDO, 0.85), 24))
	add_child(_nome_boneco)
	_nome = E.rotulo("", 36, E.BRANCO, true)
	_nome.name = "NomePipeiro"
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.clip_text = true
	add_child(_nome)
	_titulo_txt = E.rotulo("", 22, E.AMARELO, false, 700)
	_titulo_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_titulo_txt)
	_nivel = E.rotulo("", 22, E.BRANCO, true)
	_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nivel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nivel.add_theme_stylebox_override("normal", E.caixa(E.ACENTO, 18))
	add_child(_nivel)
	_visual = E.botao("CAMISA, BONÉ E CORDÃO", false, 22)
	_visual.name = "IrAoVisual"
	_visual.pressed.connect(_ir_ao_visual)
	add_child(_visual)
	# a coluna da direita
	_caixa_dir = VBoxContainer.new()
	_caixa_dir.add_theme_constant_override("separation", 6)
	add_child(_caixa_dir)
	_caixa_dir.add_child(_rot("Apelido"))
	_apelido = LineEdit.new()
	_apelido.name = "Apelido"
	_apelido.max_length = 16
	_apelido.placeholder_text = "Seu nome de pipeiro"
	_apelido.custom_minimum_size = Vector2(0, 54)
	_apelido.add_theme_font_override("font", Visual.fonte_condensada(600))
	_apelido.add_theme_font_size_override("font_size", 26)
	_apelido.add_theme_color_override("font_color", E.MARINHO)
	_apelido.add_theme_color_override("font_placeholder_color", Color(0.45, 0.5, 0.58))
	_apelido.add_theme_color_override("caret_color", E.MARINHO)
	var sb := E.caixa(Color(0.95, 0.96, 0.98))
	sb.content_margin_left = 18
	_apelido.add_theme_stylebox_override("normal", sb)
	var sbf := E.caixa(Color(1, 1, 1), E.RAIO, E.AMARELO, 3)
	sbf.content_margin_left = 18
	_apelido.add_theme_stylebox_override("focus", sbf)
	_apelido.text_changed.connect(func(_t: String) -> void: _atualizar_cartao())
	_apelido.text_submitted.connect(func(_t: String) -> void: _apelido.release_focus())
	_caixa_dir.add_child(_apelido)
	_caixa_dir.add_child(_espaco(8))
	_caixa_dir.add_child(_rot("Título"))
	_botao_titulo = E.botao("", false, 26, 58.0)
	_botao_titulo.name = "Titulo"
	_botao_titulo.pressed.connect(_proximo_titulo)
	_caixa_dir.add_child(_botao_titulo)
	_caixa_dir.add_child(_espaco(8))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 28)
	_caixa_dir.add_child(linha)
	var ci := VBoxContainer.new()
	ci.add_theme_constant_override("separation", 6)
	linha.add_child(ci)
	ci.add_child(_rot("Ícone"))
	_icones = HBoxContainer.new()
	_icones.name = "Icones"
	_icones.add_theme_constant_override("separation", 10)
	ci.add_child(_icones)
	var cc := VBoxContainer.new()
	cc.add_theme_constant_override("separation", 6)
	linha.add_child(cc)
	cc.add_child(_rot("Cor do ícone"))
	_cores = HBoxContainer.new()
	_cores.name = "Cores"
	_cores.add_theme_constant_override("separation", 10)
	cc.add_child(_cores)
	var icones: Array = host.get("ICONES") if host != null and host.get("ICONES") != null else ["pipa"]
	for i in icones.size():
		var b := _Bolinha.new()
		b.name = "Icone%d" % i
		b.icone = String(icones[i])
		b.pressed.connect(func() -> void:
			icone = i
			_atualizar_bolinhas())
		_icones.add_child(b)
	var cores: Array = host.get("CORES_ICONE") if host != null and host.get("CORES_ICONE") != null else [E.AMARELO]
	for i in cores.size():
		var b := _Bolinha.new()
		b.name = "Cor%d" % i
		b.cor = cores[i]
		b.so_cor = true
		b.pressed.connect(func() -> void:
			cor = i
			_atualizar_bolinhas())
		_cores.add_child(b)
	_caixa_dir.add_child(_espaco(8))
	_caixa_dir.add_child(_rot("Estatísticas"))
	var grade := GridContainer.new()
	grade.name = "Estatisticas"
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	_caixa_dir.add_child(grade)
	for n in NUMEROS:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", E.caixa(E.CARTAO))
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.custom_minimum_size = Vector2(0, 74)
		grade.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -2)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		pc.add_child(vb)
		var num := E.rotulo("0", 32, E.BRANCO, true)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(num)
		var nl := E.rotulo(String(n[1]), 15, E.CINZA, false, 500)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nl)
		_numeros[String(n[0])] = num
	_cancelar = E.botao("CANCELAR", false, 26)
	_cancelar.name = "Cancelar"
	_cancelar.pressed.connect(cancelar)
	add_child(_cancelar)
	_salvar = E.botao("SALVAR", true, 26)
	_salvar.name = "Salvar"
	_salvar.pressed.connect(salvar)
	add_child(_salvar)
	resized.connect(_posicionar)
	_posicionar()


func _rot(t: String) -> Label:
	return E.rotulo(t, 20, E.CINZA, false, 600)


func _espaco(a: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, a)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _posicionar() -> void:
	var t := size if size.x > 10.0 else get_viewport_rect().size
	var w := minf(t.x - 80.0, 1260.0)
	var h := minf(t.y - 40.0, 668.0)
	painel = Rect2((t - Vector2(w, h)) * 0.5, Vector2(w, h))
	var cw := roundf(w * 0.33)
	cartao = Rect2(painel.position, Vector2(cw, h - E.ALTO_BOTAO - 14.0))
	direita = Rect2(Vector2(cartao.end.x + 20.0, painel.position.y), Vector2(painel.end.x - cartao.end.x - 20.0, h))
	if _titulo_janela == null:
		return
	_titulo_janela.position = direita.position + Vector2(PAD, 12.0)
	var yb := cartao.end.y - RODAPE
	# o boneco: "< Dudu >" numa pílula embaixo dele
	var ys := yb - 62.0
	_seta_e.position = Vector2(cartao.get_center().x - 130.0, ys)
	_seta_e.size = Vector2(48, 48)
	_seta_d.position = Vector2(cartao.get_center().x + 82.0, ys)
	_seta_d.size = Vector2(48, 48)
	_nome_boneco.position = Vector2(cartao.get_center().x - 76.0, ys + 2.0)
	_nome_boneco.size = Vector2(152, 44)
	_nome.position = Vector2(cartao.position.x + 12.0, yb + 14.0)
	_nome.size = Vector2(cartao.size.x - 24.0, 48)
	_titulo_txt.position = Vector2(cartao.position.x, yb + 62.0)
	_titulo_txt.size = Vector2(cartao.size.x, 28)
	_nivel.size = Vector2(140, 36)
	_nivel.position = Vector2(cartao.get_center().x - 70.0, yb + 96.0)
	_visual.position = Vector2(cartao.position.x, cartao.end.y + 14.0)
	_visual.size = Vector2(cartao.size.x, E.ALTO_BOTAO)
	var x := direita.position.x + PAD
	var largura := direita.size.x - PAD * 2.0
	_caixa_dir.position = Vector2(x, direita.position.y + 70.0)
	_caixa_dir.size = Vector2(largura, 0)
	_caixa_dir.custom_minimum_size = Vector2(largura, 0)
	var bw := minf(220.0, (largura - 14.0) * 0.5)
	_salvar.size = Vector2(bw, E.ALTO_BOTAO)
	_salvar.position = Vector2(direita.end.x - PAD - bw, direita.end.y - PAD * 0.8 - E.ALTO_BOTAO)
	_cancelar.size = Vector2(bw, E.ALTO_BOTAO)
	_cancelar.position = _salvar.position - Vector2(bw + 14.0, 0)
	if visible and host != null:
		host.set("rect_boneco", Rect2(cartao.position + Vector2(0, 12), Vector2(cartao.size.x, cartao.size.y - RODAPE - 78.0)))
	queue_redraw()


func abrir() -> void:
	if host == null:
		return
	boneco = int(host.get("_meu_boneco"))
	_boneco_antes = boneco
	titulo = int(host.get("meu_titulo"))
	icone = int(host.get("meu_icone"))
	cor = int(host.get("minha_cor_icone"))
	_apelido.text = String(host.get("nome_pipeiro"))
	visible = true
	host.set("perfil_aberto", true)
	_posicionar()
	_atualizar_titulo()
	_atualizar_bolinhas()
	_atualizar_cartao()
	_atualizar_numeros()
	get_parent().move_child(self, -1)
	# D-282: a página aberta atrás aparecia no buraco do cartão do boneco
	# (por cima da Conquistas, a lista ficava no lugar do pipeiro)
	_paginas_atras(false)


func _paginas_atras(mostrar: bool) -> void:
	var lb: Node = get_parent()
	if lb == null or not (lb.get("_paginas") is Dictionary):
		return
	var pags: Dictionary = lb.get("_paginas")
	for k in pags:
		(pags[k] as Control).visible = mostrar and String(k) == String(lb.get("aba"))


func fechar() -> void:
	visible = false
	_paginas_atras(true)
	_apelido.release_focus()
	if host != null:
		host.set("perfil_aberto", false)
		host.set("rect_boneco", Rect2())
	# D-279: se a página PIPEIRO está aberta atrás, ela volta a mostrar o boneco
	var lb: Node = get_parent()
	if lb != null and String(lb.get("aba")) == "pipeiro" and lb.get("_pag_pipeiro") != null:
		(lb.get("_pag_pipeiro") as Node).call("_avisar_camera")


func cancelar() -> void:
	if host != null and boneco != _boneco_antes:
		host.call("_trocar_boneco", _boneco_antes)
	fechar()


func salvar() -> void:
	if host == null:
		return
	host.call("_definir_nome", _apelido.text)
	host.set("meu_titulo", titulo)
	host.set("meu_icone", icone)
	host.set("minha_cor_icone", cor)
	host.call("_salvar_preferencias")
	fechar()
	host.call("_atualizar_lobby")


func _ir_ao_visual() -> void:
	salvar()
	var lb: Node = get_parent()
	if lb != null and lb.has_method("mostrar"):
		lb.call("mostrar", "pipeiro")


func _mudar_boneco(passo: int) -> void:
	boneco = posmod(boneco + passo, Pessoa.BONECOS.size())
	host.call("_trocar_boneco", boneco)
	_atualizar_cartao()


func _nivel_atual() -> int:
	var eco: Object = host.get("economia")
	return Economia.nivel_de(int(eco.get("xp"))) if eco != null else 1


## Os títulos que você tem: os dos níveis e (D-333) os do álbum completo.
func _meus_titulos() -> Array:
	var eco: Object = host.get("economia")
	if eco != null and eco.has_method("titulos_meus"):
		return eco.call("titulos_meus")
	var out: Array = []
	for n in range(1, _nivel_atual() + 1):
		out.append(n)
	return out


func _proximo_titulo() -> void:
	# o seu nível primeiro (-1), depois os do álbum e os níveis de baixo
	var nv := _nivel_atual()
	var lista := _meus_titulos()
	var ordem: Array = [nv]
	for t in lista:
		if int(t) >= Economia.TITULO_ALBUM:
			ordem.append(int(t))
	for n in range(nv - 1, 0, -1):
		ordem.append(n)
	var atual := titulo if lista.has(titulo) else nv
	var k := ordem.find(atual)
	var prox: int = ordem[(k + 1) % ordem.size()]
	titulo = -1 if prox == nv else prox
	_atualizar_titulo()
	_atualizar_cartao()


func _titulo_escolhido() -> String:
	var nv := _nivel_atual()
	return Economia.nome_titulo(titulo if _meus_titulos().has(titulo) else nv)


func _atualizar_titulo() -> void:
	_botao_titulo.text = _titulo_escolhido() + "   ▾"


func _atualizar_bolinhas() -> void:
	var cores: Array = host.get("CORES_ICONE")
	for i in _icones.get_child_count():
		var b: _Bolinha = _icones.get_child(i)
		b.escolhida = i == icone
		b.cor = cores[cor]
		b.queue_redraw()
	for i in _cores.get_child_count():
		var b: _Bolinha = _cores.get_child(i)
		b.escolhida = i == cor
		b.queue_redraw()


func _atualizar_cartao() -> void:
	_nome_boneco.text = "Boneco: " + Pessoa.nome_do_boneco(boneco)
	var n := _apelido.text.strip_edges()
	_nome.text = n if n != "" else "Pipeiro"
	_titulo_txt.text = _titulo_escolhido()
	_nivel.text = "NÍVEL %d" % _nivel_atual()


func _atualizar_numeros() -> void:
	var eco: Object = host.get("economia")
	var ms: Object = host.get("missoes")
	var est: Dictionary = host.get("_estatisticas") if host.get("_estatisticas") is Dictionary else {}
	var tot: Dictionary = ms.get("totais") if ms != null else {}
	var mx: Dictionary = ms.get("maximos") if ms != null else {}
	for k in _numeros:
		var txt := "0"
		if k.begins_with("t:"):
			var v := float(tot.get(k.substr(2), 0.0))
			txt = ("%d:%02d" % [int(v) / 3600, (int(v) / 60) % 60]) if k == "t:tempo_no_alto" else Economia.kc(int(v))
		elif k.begins_with("m:"):
			txt = "%s jd" % Economia.kc(roundi(float(mx.get(k.substr(2), 0.0)) / Economia.M_POR_JARDA))
		elif k.begins_with("e:"):
			txt = Economia.kc(int(est.get(k.substr(2), 0)))
		elif k == "k" and eco != null:
			txt = Economia.kc(int(eco.get("ganhos_total")))
		elif k == "c" and eco != null:
			txt = str(int(eco.get("trofeus")))
		elif k == "f" and ms != null:
			txt = str((ms.get("feitas") as Dictionary).size())
		(_numeros[k] as Label).text = txt


func _process(_d: float) -> void:
	if visible and host != null and not bool(host.get("perfil_aberto")):
		host.set("perfil_aberto", true)


func _gui_input(ev: InputEvent) -> void:
	# tocar fora da janela fecha (como CANCELAR)
	if ev is InputEventMouseButton and ev.pressed and not cartao.grow(2).has_point(ev.position) and not direita.has_point(ev.position) \
			and not Rect2(cartao.position.x, cartao.end.y, cartao.size.x, E.ALTO_BOTAO + 14.0).has_point(ev.position):
		cancelar()
		accept_event()


func _draw() -> void:
	var t := size
	# D-278: o fundo escurecido com o cartão do boneco aberto (o 3D aparece);
	# o painel da direita separado, bem arredondado
	_moldura(Rect2(Vector2.ZERO, t), cartao, Color(0.0, 0.04, 0.04, 0.62))
	draw_style_box(E.caixa(Color(E.FUNDO, 0.97), 18), direita)
	var yb := cartao.end.y - RODAPE
	var grad := 90.0
	for k in 18:
		var a := float(k) / 18.0
		draw_rect(Rect2(cartao.position.x, yb - grad + grad * a, cartao.size.x, grad / 18.0 + 1.0), Color(E.FUNDO, 0.9 * a * a))
	var rod := E.caixa(Color(E.FUNDO, 0.94), 0)
	rod.corner_radius_bottom_left = 18
	rod.corner_radius_bottom_right = 18
	draw_style_box(rod, Rect2(cartao.position.x, yb, cartao.size.x, RODAPE))
	# os cantos de cima do cartão arredondados (tinta do fundo nos cantos)
	_cantos(cartao, 18.0, Color(0.0, 0.04, 0.04, 0.62))
	var borda := StyleBoxFlat.new()
	borda.draw_center = false
	borda.set_corner_radius_all(18)
	borda.set_border_width_all(2)
	borda.border_color = Color(E.TURQUESA, 0.55)
	borda.anti_aliasing = true
	draw_style_box(borda, cartao)
	# o avatar no canto do cartão
	var cores: Array = host.get("CORES_ICONE") if host != null else [E.ACENTO]
	var icones: Array = host.get("ICONES") if host != null else ["pipa"]
	var ca := Vector2(cartao.end.x - 46.0, cartao.position.y + 46.0)
	draw_circle(ca, 34.0, Color(E.FUNDO, 0.9))
	draw_circle(ca, 29.0, cores[cor])
	Visual.icone(self, String(icones[icone]), ca, 13.0, E.MARINHO)


## Pinta os 4 cantos de fora de um retângulo arredondado (o resto fica livre).
func _cantos(r: Rect2, raio: float, c: Color) -> void:
	for k in 4:
		var canto := [r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)][k] as Vector2
		var dentro := canto + Vector2(raio if k == 0 or k == 3 else -raio, raio if k < 2 else -raio)
		var pts := PackedVector2Array([canto])
		var a0 := [PI, PI * 1.5, 0.0, PI * 0.5][k] as float
		for j in 9:
			var a := a0 + PI * 0.5 * float(j) / 8.0
			pts.append(dentro + Vector2(cos(a), sin(a)) * raio)
		if k >= 2:
			continue   # embaixo fica o rodapé (já arredondado)
		draw_colored_polygon(pts, c)


## Pinta o retângulo de fora menos o de dentro (o buraco fica sem tinta).
func _moldura(fora: Rect2, dentro: Rect2, c: Color) -> void:
	draw_rect(Rect2(fora.position, Vector2(fora.size.x, dentro.position.y - fora.position.y)), c)
	draw_rect(Rect2(Vector2(fora.position.x, dentro.end.y), Vector2(fora.size.x, fora.end.y - dentro.end.y)), c)
	draw_rect(Rect2(Vector2(fora.position.x, dentro.position.y), Vector2(dentro.position.x - fora.position.x, dentro.size.y)), c)
	draw_rect(Rect2(Vector2(dentro.end.x, dentro.position.y), Vector2(fora.end.x - dentro.end.x, dentro.size.y)), c)


## Bolinha do ícone (com o desenho) ou da cor (só a cor).
class _Bolinha extends Button:
	var icone := "pipa"
	var cor := Color(1.0, 0.82, 0.25)
	var so_cor := false
	var escolhida := false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(56, 56)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 3.0
		if so_cor:
			draw_circle(c, r, cor)
			if escolhida:
				draw_arc(c, r + 1.0, 0.0, TAU, 48, Color(1, 1, 1), 4.0, true)
		else:
			draw_circle(c, r, cor if escolhida else Color(0.09, 0.095, 0.13))
			Visual.icone(self, icone, c, r * 0.45, Color(0.027, 0.106, 0.11) if escolhida else Color(0.85, 0.9, 0.96))
