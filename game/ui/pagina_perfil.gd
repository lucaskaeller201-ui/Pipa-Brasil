extends Control
## D-276: o PERFIL (tocar no cartão do nível, no lobby). À esquerda o seu
## pipeiro: nome (troca nos Ajustes > Jogo), nível com o anel de XP, título
## e o próximo título; à direita os seus números desde o começo (cortes,
## aparadas, avoadas, tempo no alto, maior linha, Kcoins ganhos, mochila...).

const Telas := preload("res://game/ui/telas.gd")
const Visual := preload("res://game/ui/visual.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Economia := preload("res://game/loja/economia.gd")
const Camisas := preload("res://game/world/camisas.gd")

var host: Object
var _avatar: _Avatar
var _nome: Label
var _titulo: Label
var _xp: Label
var _barra: ProgressBar
var _proximo: Label
var _grade: GridContainer
var _numeros := {}

## [chave, rótulo, cor]: "t:..." = total (missões), "m:..." = maior medido,
## "e:..." = recordes, "k" = Kcoins ganhos, "p" = pipas, "f" = missões feitas
const CAIXAS := [
	["t:corte", "CORTES", Color(1.0, 0.42, 0.38)],
	["t:aparar", "APARADAS", Color(0.42, 0.95, 0.55)],
	["t:pegar", "AVOADAS PEGAS", Color(0.35, 0.72, 1.0)],
	["t:fatia", "LINHAS FATIADAS", Color(1.0, 0.56, 0.1)],
	["t:amarrar", "AMARRAÇÕES", Color(0.8, 0.55, 1.0)],
	["t:tempo_no_alto", "TEMPO NO ALTO", Color(1.0, 0.82, 0.18)],
	["m:linha_m", "MAIOR LINHA", Color(1.0, 0.82, 0.18)],
	["t:tenteio", "TENTEIOS", Color(0.35, 0.72, 1.0)],
	["t:no_alto", "VEZES NO ALTO", Color(0.42, 0.95, 0.55)],
	["e:melhor_sequencia", "MELHOR SEQUÊNCIA", Color(1.0, 0.42, 0.38)],
	["k", "KCOINS GANHOS", Color(1.0, 0.82, 0.18)],
	["p", "PIPAS NA MOCHILA", Color(0.35, 0.72, 1.0)],
	["f", "MISSÕES FEITAS", Color(0.42, 0.95, 0.55)],
	["t:carinho", "CARINHOS", Color(1.0, 0.6, 0.75)],
	["e:perdidas", "PIPAS PERDIDAS", Color(0.74, 0.8, 0.92)],
]


func _init(p_host: Object = null) -> void:
	host = p_host


func _ready() -> void:
	name = "Perfil"
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 22)
	add_child(h)
	# o pipeiro
	var esq := PanelContainer.new()
	esq.custom_minimum_size = Vector2(330, 0)
	var sb := Telas.vidro(Color(1, 1, 1, 0.05), 22, Color(1.0, 0.82, 0.18, 0.3), false)
	sb.set_content_margin_all(16)
	esq.add_theme_stylebox_override("panel", sb)
	h.add_child(esq)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	esq.add_child(v)
	_avatar = _Avatar.new()
	_avatar.custom_minimum_size = Vector2(0, 190)
	v.add_child(_avatar)
	_nome = Telas.rotulo("PIPEIRO", 34, Color.WHITE)
	_nome.name = "NomePipeiro"
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.clip_text = true
	v.add_child(_nome)
	_titulo = Telas.rotulo("", 22, Telas.AMARELO)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titulo)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(0, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Telas.AMARELO
	fg.set_corner_radius_all(6)
	_barra.add_theme_stylebox_override("background", bg)
	_barra.add_theme_stylebox_override("fill", fg)
	v.add_child(_barra)
	_xp = Telas.rotulo("", 16, Telas.CINZA, false, 500)
	_xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_xp)
	_proximo = Telas.rotulo("", 16, Telas.CINZA, false, 500)
	_proximo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_proximo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_proximo)
	var trocar := Telas.botao("TROCAR NOME", 16, Color(1, 1, 1, 0.07), Color.WHITE, 14)
	trocar.name = "TrocarNome"
	trocar.custom_minimum_size = Vector2(0, 44)
	trocar.pressed.connect(func() -> void:
		var lb: Node = get_parent()
		while lb != null and not lb.has_method("abrir_ajustes"):
			lb = lb.get_parent()
		if lb != null:
			lb.call("abrir_ajustes", "jogo"))
	v.add_child(trocar)
	# os números
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 10)
	h.add_child(dir)
	dir.add_child(Telas.rotulo("SEUS NÚMEROS DESDE O COMEÇO", 22))
	var rol := ScrollContainer.new()
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dir.add_child(rol)
	_grade = GridContainer.new()
	_grade.name = "Numeros"
	_grade.columns = 3
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	rol.add_child(_grade)
	rol.resized.connect(func() -> void: _grade.columns = clampi(int(rol.size.x / 210.0), 2, 4))
	for c in CAIXAS:
		var pc := PanelContainer.new()
		var st := Telas.vidro(Color(1, 1, 1, 0.06), 16, Color(c[2], 0.35), false)
		st.set_content_margin_all(10)
		pc.add_theme_stylebox_override("panel", st)
		pc.custom_minimum_size = Vector2(190, 92)
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grade.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -4)
		pc.add_child(vb)
		var n := Telas.rotulo("0", 38, c[2])
		vb.add_child(n)
		vb.add_child(Telas.rotulo(String(c[1]), 14, Telas.CINZA))
		_numeros[String(c[0])] = n
	atualizar()


func atualizar() -> void:
	if host == null or _nome == null:
		return
	var eco: Object = host.get("economia")
	var ms: Object = host.get("missoes")
	var est: Dictionary = host.get("_estatisticas") if host.get("_estatisticas") != null else {}
	var xp := int(eco.get("xp")) if eco != null else 0
	var nv := Economia.nivel_de(xp)
	var no := Economia.xp_no_nivel(xp)
	var precisa := Economia.xp_do_nivel(nv)
	_nome.text = String(host.get("nome_pipeiro")).to_upper()
	_titulo.text = "NÍVEL %d · %s" % [nv, Economia.titulo(nv).to_upper()]
	_barra.max_value = precisa
	_barra.value = no
	_xp.text = "%d / %d XP para o nível %d" % [no, precisa, nv + 1]
	if nv < Economia.TITULOS.size():
		_proximo.text = "Próximo título: %s" % Economia.titulo(nv + 1)
	else:
		_proximo.text = "Você chegou no último título!"
	_avatar.nivel = nv
	_avatar.fracao = float(no) / maxf(float(precisa), 1.0)
	var nm := String(host.get("nome_pipeiro")).strip_edges()
	_avatar.inicial = nm.left(1).to_upper() if nm != "" else "P"
	_avatar.cor_camisa = _cor_camisa()
	_avatar.queue_redraw()
	var tot: Dictionary = ms.get("totais") if ms != null else {}
	var mx: Dictionary = ms.get("maximos") if ms != null else {}
	for c in CAIXAS:
		var k := String(c[0])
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
		elif k == "p" and eco != null:
			var n := 0
			for i in Estilos.ESTILOS.size():
				if bool(eco.call("tem_pipa", i)):
					n += 1
			txt = "%d/%d" % [n, Estilos.ESTILOS.size()]
		elif k == "f" and ms != null:
			txt = "%d/%d" % [(ms.get("feitas") as Dictionary).size(), Missoes.LISTA.size()]
		(_numeros[k] as Label).text = txt


func _cor_camisa() -> Color:
	var t: Dictionary = Camisas.TIMES[posmod(int(host.get("_meu_time")), Camisas.TIMES.size())]
	return t["c1"]


## O "retrato" do pipeiro: o anel de XP, o rosto com a inicial e a camisa.
class _Avatar extends Control:
	var nivel := 1
	var fracao := 0.0
	var inicial := "P"
	var cor_camisa := Color(0.2, 0.5, 0.95)

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		var r := minf(size.x, size.y) * 0.46
		draw_arc(c, r, 0.0, TAU, 72, Color(1, 1, 1, 0.12), 9.0, true)
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(fracao, 0.0, 1.0), 72, Color(1.0, 0.82, 0.18), 9.0, true)
		draw_circle(c, r - 12.0, Color(0.08, 0.14, 0.28))
		# ombros com a camisa e o rosto
		var ombro := PackedVector2Array()
		for k in 25:
			var a := PI + PI * k / 24.0
			ombro.append(c + Vector2(cos(a) * (r - 30.0), r * 0.62 + sin(a) * r * 0.45))
		draw_colored_polygon(ombro, cor_camisa)
		draw_circle(c + Vector2(0, -r * 0.12), r * 0.32, Color(0.85, 0.62, 0.45))
		var f := Visual.fonte_rotulo()
		var tam := int(r * 0.42)
		var w := f.get_string_size(inicial, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(f, c + Vector2(-w * 0.5, -r * 0.12 + tam * 0.36), inicial, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.25, 0.14, 0.08))
		# o nível no alto do anel
		var cn := c + Vector2(0, -r)
		draw_circle(cn, 22.0, Color(1.0, 0.82, 0.18))
		var s := str(nivel)
		var w2 := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(f, cn + Vector2(-w2 * 0.5, 9.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.05, 0.08, 0.18))
