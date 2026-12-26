extends Control
## D-279: as páginas de METAS do lobby, no estilo liso (D-278):
##   - "missoes": o DESAFIO DA SEMANA (8 metas e o prêmio final), as 3
##     DIÁRIAS de hoje e as MISSÕES abertas da sequência;
##   - "conquistas": as CONQUISTAS (metas de toda a carreira, com RESGATAR)
##     e a escada de TÍTULOS (uma pílula troca).
## O dono (host, o livre.gd) dá `missoes`, `economia`, ctx_conquistas() e
## _resgatar_conquista(id).

const E := preload("res://game/ui/estilo_liso.gd")
const Visual := preload("res://game/ui/visual.gd")
const Economia := preload("res://game/loja/economia.gd")
const Vitrine := preload("res://game/ui/vitrine.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")

var host: Object
var modo := "missoes"
var parte := "conquistas"     ## no modo conquistas: "conquistas" ou "titulos"
var _rol: ScrollContainer
var _lista: VBoxContainer
var _pilulas: HBoxContainer


func _init(p_host: Object = null, p_modo := "missoes") -> void:
	host = p_host
	modo = p_modo
	name = "Metas" + p_modo.capitalize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	if modo == "missoes":
		parte = "missoes"
	if true:
		_pilulas = HBoxContainer.new()
		_pilulas.add_theme_constant_override("separation", 8)
		v.add_child(_pilulas)
		var partes := [["conquistas", "CONQUISTAS"], ["album", "ÁLBUM DE PIPAS"], ["titulos", "ESCADA DE TÍTULOS"]]
		if modo == "missoes":
			partes = [["missoes", "MISSÕES"], ["liga", "LIGA DA SEMANA"]]   # D-334
		for par in partes:
			var b := E.botao(String(par[1]), false, 22, 54.0)
			b.name = "Parte" + String(par[0]).capitalize()
			b.custom_minimum_size = Vector2(170 if par[0] == "conquistas" else 210, 42)
			b.pressed.connect(func() -> void:
				parte = String(par[0])
				atualizar())
			_pilulas.add_child(b)
	_rol = ScrollContainer.new()
	RolarArrastando.ligar(_rol)   # D-311: rolar arrastando o dedo
	_rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_rol)
	_lista = VBoxContainer.new()
	_lista.name = "Lista"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 10)
	_rol.add_child(_lista)
	atualizar()


func atualizar() -> void:
	if _lista == null or host == null:
		return
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	var ms: Missoes = host.get("missoes")
	if ms == null:
		return
	for b in _pilulas.get_children():
		E.pintar(b as Button, String(b.name).to_lower() == "parte" + parte)
	if modo == "missoes":
		if parte == "liga":
			_montar_liga(ms)
		else:
			_montar_missoes(ms)
	else:
		if parte == "titulos":
			_montar_titulos()
		elif parte == "album":
			_montar_album()
		else:
			_montar_conquistas(ms)


# ------------------------------------------------------------ MISSÕES

func _montar_missoes(ms: Missoes) -> void:
	# o desafio da semana: cabeçalho com o prêmio final
	var feitas_s := ms.feitas_s.size()
	var cab := PanelContainer.new()
	cab.name = "DesafioDaSemana"
	var sb := E.caixa(E.CARTAO, 16, Color(E.ACENTO, 0.6), 2)
	sb.set_content_margin_all(16)
	cab.add_theme_stylebox_override("panel", sb)
	_lista.add_child(cab)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	cab.add_child(h)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.add_theme_constant_override("separation", 0)
	h.add_child(esq)
	esq.add_child(E.rotulo("DESAFIO DA SEMANA", 30, E.BRANCO, true))
	var dias := Missoes.dias_para_acabar(Economia.hoje())
	esq.add_child(E.rotulo("Acaba hoje" if dias <= 1 else "Acaba em %d dias" % dias, 18, E.TURQUESA, false, 700))
	esq.add_child(E.rotulo("Cumpra as %d metas da semana para levar o prêmio final." % Missoes.N_SEMANAIS, 17, E.CINZA, false, 500))
	var premio := PanelContainer.new()
	var sp := E.caixa(Color(0, 0, 0, 0.22), 14)
	sp.set_content_margin_all(12)
	premio.add_theme_stylebox_override("panel", sp)
	premio.custom_minimum_size = Vector2(330, 0)
	h.add_child(premio)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	premio.add_child(pv)
	var l1 := HBoxContainer.new()
	pv.add_child(l1)
	var pt := E.rotulo("PRÊMIO FINAL", 15, E.ACENTO, false, 700)
	pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l1.add_child(pt)
	l1.add_child(E.rotulo("%d / %d" % [feitas_s, Missoes.N_SEMANAIS], 24, E.BRANCO, true))
	var l2 := HBoxContainer.new()
	l2.add_theme_constant_override("separation", 10)
	pv.add_child(l2)
	l2.add_child(Vitrine.valor_kcoin(Missoes.PREMIO_SEMANA[1], 24, E.OURO))
	l2.add_child(E.rotulo("+ %d XP" % Missoes.PREMIO_SEMANA[0], 22, E.TURQUESA, true))
	pv.add_child(_barra(float(feitas_s) / Missoes.N_SEMANAIS, E.ACENTO, 10))
	# as 8 metas em duas colunas
	var g := GridContainer.new()
	g.name = "Semanais"
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_lista.add_child(g)
	var n := 0
	for k in ms.semanais:
		n += 1
		var d: Array = Missoes.SEMANAIS[int(k)]
		var fe := float(ms.prog_s.get(int(k), 0.0))
		var linha := _linha(n, Missoes.texto_semanal(int(k)), clampf(fe / maxf(float(d[1]), 1.0), 0.0, 1.0),
			ms.texto_progresso_s(int(k)), int(d[3]), 0, ms.feitas_s.has(int(k)))
		linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(linha)
	# as diárias de hoje
	_titulo("DIÁRIAS DE HOJE", "Faça as 3 e ganhe +%d Kcoins de bônus." % Missoes.BONUS_DIARIAS[1])
	var gd := GridContainer.new()
	gd.name = "Diarias"
	gd.columns = 3
	gd.add_theme_constant_override("h_separation", 10)
	_lista.add_child(gd)
	n = 0
	for k in ms.diarias:
		n += 1
		var dd: Array = Missoes.DIARIAS[int(k)]
		var fd := float(ms.prog_d.get(int(k), 0.0))
		var ld := _linha(n, Missoes.texto_diaria(int(k)), clampf(fd / maxf(float(dd[1]), 1.0), 0.0, 1.0),
			ms.texto_progresso_d(int(k)), int(dd[4]), int(dd[3]), ms.feitas_d.has(int(k)))
		ld.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gd.add_child(ld)
	# as missões da sequência
	_titulo("MISSÕES", "%d de %d feitas. Cada uma dá XP e Kcoins; ao terminar, abre a próxima." % [ms.feitas.size(), Missoes.LISTA.size()])
	var gm := GridContainer.new()
	gm.name = "Sequencia"
	gm.columns = 2
	gm.add_theme_constant_override("h_separation", 10)
	gm.add_theme_constant_override("v_separation", 10)
	_lista.add_child(gm)
	n = 0
	for mi in ms.abertas():
		n += 1
		var feito := float(ms.progresso.get(mi[0], 0.0))
		var lm := _linha(n, String(mi[1]), clampf(feito / maxf(float(mi[3]), 1.0), 0.0, 1.0),
			ms.texto_progresso(mi), int(mi[5]), int(mi[4]), false)
		lm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gm.add_child(lm)


func _titulo(t: String, sub: String) -> void:
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 6)
	_lista.add_child(esp)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_lista.add_child(h)
	h.add_child(E.rotulo(t, 26, E.BRANCO, true))
	var s := E.rotulo(sub, 17, E.CINZA, false, 500)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)


## Uma meta: o número (ou ✓), o texto com a barra, o progresso e o prêmio.
func _linha(n: int, texto: String, frac: float, prog: String, kc: int, xp: int, feita: bool) -> Control:
	var pc := PanelContainer.new()
	var sb := E.caixa(Color(0.09, 0.32, 0.24) if feita else E.CARTAO, 14)
	sb.content_margin_left = 12
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var bola := _Bola.new()
	bola.n = n
	bola.feita = feita
	bola.custom_minimum_size = Vector2(36, 36)
	bola.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bola)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var t := E.rotulo(texto, 19, E.VERDE if feita else E.BRANCO, false, 700)
	t.clip_text = true
	v.add_child(t)
	v.add_child(_barra(1.0 if feita else frac, E.VERDE if feita else E.TURQUESA, 8))
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 0)
	d.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(d)
	var p := E.rotulo("Feito!" if feita else prog, 17, E.CINZA, false, 600)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d.add_child(p)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 6)
	pr.alignment = BoxContainer.ALIGNMENT_END
	d.add_child(pr)
	if kc > 0:
		pr.add_child(Vitrine.valor_kcoin(kc, 17, E.OURO))
	if xp > 0:
		pr.add_child(E.rotulo("+%d XP" % xp, 16, E.TURQUESA, true))
	return pc


func _barra(frac: float, cor: Color, alto: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, alto)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.25)
	bg.set_corner_radius_all(alto / 2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = cor
	fg.set_corner_radius_all(alto / 2)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.max_value = 1.0
	b.value = clampf(frac, 0.0, 1.0)
	return b


# ------------------------------------------------------------ CONQUISTAS

func _montar_conquistas(ms: Missoes) -> void:
	var ctx: Dictionary = host.call("ctx_conquistas") if host.has_method("ctx_conquistas") else {}
	var lista: Array = []
	var feitas := 0
	for c in Missoes.CONQUISTAS:
		var v := ms.valor_conquista(c, ctx)
		var mt := Missoes.meta_conquista(c, ctx)   # D-333
		var pronta := v >= mt
		var resgatada := ms.resgatadas.has(c[0])
		if resgatada:
			feitas += 1
		# primeiro as prontas para resgatar, depois as que faltam (as mais perto
		# primeiro) e por último as já resgatadas
		var ordem := 0.0 if pronta and not resgatada else (2.0 if resgatada else 1.0 + (1.0 - clampf(v / mt, 0.0, 1.0)) * 0.99)
		lista.append([ordem, c, v, pronta, resgatada, mt])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 16)
	_lista.add_child(cab)
	var ft := E.rotulo("Feitas: %d de %d" % [feitas, Missoes.CONQUISTAS.size()], 22, E.BRANCO, false, 700)
	ft.name = "Feitas"
	cab.add_child(ft)
	var bar := _barra(float(feitas) / Missoes.CONQUISTAS.size(), E.ACENTO, 10)
	bar.custom_minimum_size = Vector2(360, 10)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(bar)
	var g := GridContainer.new()
	g.name = "Conquistas"
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_lista.add_child(g)
	_rol.resized.connect(func() -> void: g.columns = clampi(int(_rol.size.x / 250.0), 2, 5), CONNECT_ONE_SHOT)
	g.columns = clampi(int(maxf(_rol.size.x, 1000.0) / 250.0), 2, 5)
	for it in lista:
		g.add_child(_cartao_conquista(it[1], float(it[2]), bool(it[3]), bool(it[4]), float(it[5])))


func _cartao_conquista(c: Array, v: float, pronta: bool, resgatada: bool, meta := -1.0) -> Control:
	var pc := PanelContainer.new()
	pc.name = String(c[0])
	var sb := E.caixa(E.CARTAO, 16, E.VERDE if resgatada else (E.ACENTO if pronta else Color(0, 0, 0, 0)), 2 if pronta or resgatada else 0)
	sb.set_content_margin_all(12)
	pc.add_theme_stylebox_override("panel", sb)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.custom_minimum_size = Vector2(230, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	vb.add_child(h)
	var estrela := _Estrela.new()
	estrela.estado = 2 if resgatada else (1 if pronta else 0)
	estrela.custom_minimum_size = Vector2(44, 44)
	h.add_child(estrela)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	var nome := E.rotulo(String(c[1]), 20, E.BRANCO, false, 700)
	nome.clip_text = true
	tv.add_child(nome)
	var desc := E.rotulo(String(c[2]), 15, E.CINZA, false, 500)
	desc.clip_text = true
	tv.add_child(desc)
	if meta <= 0.0:
		meta = float(c[4])
	var txt := "%s / %s" % [Economia.kc(int(minf(v, meta))), Economia.kc(int(meta))]
	if String(c[3]) == "t:tempo_no_alto":
		txt = "%d:%02d / %dh" % [int(minf(v, meta)) / 3600, (int(minf(v, meta)) / 60) % 60, int(meta) / 3600]
	elif String(c[3]) == "m:linha_m":
		txt = "%s / %s jd" % [Economia.kc(roundi(minf(v, meta) / Economia.M_POR_JARDA)), Economia.kc(roundi(meta / Economia.M_POR_JARDA))]
	var lp := E.rotulo(txt, 14, E.CINZA, false, 600)
	lp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(lp)
	vb.add_child(_barra(1.0 if pronta or resgatada else v / meta, E.VERDE if resgatada else E.TURQUESA, 8))
	if pronta and not resgatada:
		var b := E.botao("RESGATAR  ·  %s" % Economia.kc(int(c[5])), true, 21, 52.0)
		b.name = "Resgatar"
		var id := String(c[0])
		b.pressed.connect(func() -> void:
			if bool(host.call("_resgatar_conquista", id)):
				atualizar())
		vb.add_child(b)
	else:
		var pr := PanelContainer.new()
		pr.add_theme_stylebox_override("panel", E.caixa(Color(0, 0, 0, 0.2), 21))
		pr.custom_minimum_size = Vector2(0, 42)
		vb.add_child(pr)
		var ph := HBoxContainer.new()
		ph.alignment = BoxContainer.ALIGNMENT_CENTER
		ph.add_theme_constant_override("separation", 10)
		pr.add_child(ph)
		if resgatada:
			ph.add_child(E.rotulo("RESGATADA  ✓", 19, E.VERDE, true))
		else:
			ph.add_child(Vitrine.valor_kcoin(int(c[5]), 19, E.OURO))
			if int(c[6]) > 0:
				ph.add_child(E.rotulo("+%d XP" % int(c[6]), 18, E.TURQUESA, true))
	return pc


# ------------------------------------------------------------ LIGA (D-334)

func _montar_liga(ms: Missoes) -> void:
	ms.atualizar_semana(Economia.hoje())
	var frac := Missoes.fracao_da_semana()
	var tab := ms.liga_tabela(ms.liga_semana, frac)
	var minha := 1
	for k in tab.size():
		if bool(tab[k][2]):
			minha = k + 1
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 18)
	_lista.add_child(cab)
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.add_theme_constant_override("separation", 0)
	cab.add_child(esq)
	esq.add_child(E.rotulo("LIGA DA SEMANA", 30, E.BRANCO, true))
	var dias := Missoes.dias_para_acabar(Economia.hoje())
	esq.add_child(E.rotulo(("Fecha hoje à meia-noite" if dias <= 1 else "Fecha em %d dias" % dias) + "  ·  você está em %dº" % minha, 18, E.TURQUESA, false, 700))
	esq.add_child(E.rotulo("Pontos: corte 3 · aparada 2 · avoada 1 · Dono do Bairro 10 · pipa rara 5 · turma inteira 8", 16, E.CINZA, false, 500))
	var pr := VBoxContainer.new()
	pr.add_theme_constant_override("separation", 0)
	cab.add_child(pr)
	pr.add_child(E.rotulo("1º: 3.000 Kcoins + pipa Ultimate", 17, E.OURO, false, 700))
	pr.add_child(E.rotulo("2º: 1.500  ·  3º: 800  ·  4º e 5º: 300", 16, E.CINZA, false, 600))
	if not ms.liga_resultado.is_empty():
		var r: Dictionary = ms.liga_resultado
		_lista.add_child(E.rotulo("Semana passada: você ficou em %dº com %d pontos (+%s Kcoins)." % [int(r["pos"]), int(r["pontos"]), Economia.kc(int(r["kc"]))], 17, E.VERDE, false, 600))
	var g := VBoxContainer.new()
	g.name = "Tabela"
	g.add_theme_constant_override("separation", 6)
	_lista.add_child(g)
	for k in tab.size():
		var eu := bool(tab[k][2])
		var pc := PanelContainer.new()
		var sb := E.caixa(E.ACENTO if eu else E.CARTAO, 14)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		pc.add_theme_stylebox_override("panel", sb)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.add_child(pc)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		pc.add_child(h)
		var pos := E.rotulo("%dº" % (k + 1), 22, E.BRANCO if eu else (E.OURO if k < 3 else E.CINZA), true)
		pos.custom_minimum_size = Vector2(54, 0)
		h.add_child(pos)
		var nm := E.rotulo(String(tab[k][0]), 21, E.BRANCO, false, 700)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		h.add_child(E.rotulo("%s pts" % Economia.kc(int(tab[k][1])), 20, E.BRANCO if eu else E.TURQUESA, true))


# ------------------------------------------------------------ ÁLBUM (D-333)

## O álbum de pipas: uma faixa por raridade com quantas você tem, a barra na
## cor da raridade, o título que ganha completando e as pipas (as suas acesas).
func _montar_album() -> void:
	var eco: Object = host.get("economia")
	if eco == null:
		return
	_lista.add_child(E.rotulo("Junte todas as pipas de uma raridade e ganhe Kcoins (em Conquistas) e um título para o Perfil.", 17, E.CINZA, false, 500))
	for r in range(Economia.RARIDADES.size() - 1, -1, -1):
		var a: Vector2i = eco.call("album", r)
		var cor: Color = Economia.CORES_RARIDADE[r]
		var completo := a.y > 0 and a.x >= a.y
		var pc := PanelContainer.new()
		pc.name = "Album%d" % r
		var sb := E.caixa(E.CARTAO, 16, cor if completo else Color(0, 0, 0, 0), 2 if completo else 0)
		sb.set_content_margin_all(12)
		pc.add_theme_stylebox_override("panel", sb)
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lista.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		pc.add_child(vb)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		vb.add_child(h)
		var nr := E.rotulo(String(Economia.RARIDADES[r]).to_upper(), 24, cor, true)
		nr.custom_minimum_size = Vector2(200, 0)
		h.add_child(nr)
		var cnt := E.rotulo("%d de %d" % [a.x, a.y], 20, E.BRANCO, false, 700)
		cnt.name = "Conta"
		h.add_child(cnt)
		var bar := _barra(float(a.x) / maxf(1.0, float(a.y)), cor, 10)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		var tt := E.rotulo(("✓ " if completo else "Título: ") + String(Economia.TITULOS_ALBUM[r]), 17, E.VERDE if completo else E.OURO, false, 700)
		h.add_child(tt)
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 6)
		fl.add_theme_constant_override("v_separation", 6)
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(fl)
		for k in Estilos.ESTILOS.size():
			if Economia.raridade(k) != r or Economia.exclusiva(k):
				continue
			var tem := bool(eco.call("tem_pipa", k))
			var ch := PanelContainer.new()
			var sc := E.caixa(cor.darkened(0.45) if tem else Color(0, 0, 0, 0.28), 12, cor if tem else Color(0, 0, 0, 0), 1 if tem else 0)
			sc.content_margin_left = 10
			sc.content_margin_right = 10
			sc.content_margin_top = 3
			sc.content_margin_bottom = 3
			ch.add_theme_stylebox_override("panel", sc)
			ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ch.add_child(E.rotulo(String(Estilos.ESTILOS[k]["nome"]), 15, E.BRANCO if tem else Color(0.5, 0.55, 0.58), false, 600))
			fl.add_child(ch)


# ------------------------------------------------------------ TÍTULOS

func _montar_titulos() -> void:
	var eco: Object = host.get("economia")
	var nv := Economia.nivel_de(int(eco.get("xp"))) if eco != null else 1
	var sub := E.rotulo("Cada nível te leva um degrau acima. Ganhe XP cortando, aparando, nas missões e nas conquistas.", 17, E.CINZA, false, 500)
	_lista.add_child(sub)
	var g := GridContainer.new()
	g.name = "Titulos"
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	_lista.add_child(g)
	for i in Economia.TITULOS.size():
		var atual := nv == i + 1 or (i == Economia.TITULOS.size() - 1 and nv > i + 1)
		var passou := nv > i + 1 and not atual
		var pc := PanelContainer.new()
		var sb := E.caixa(E.ACENTO if atual else (Color(0.09, 0.32, 0.24) if passou else E.CARTAO), 14)
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		pc.add_theme_stylebox_override("panel", sb)
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.add_child(pc)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		pc.add_child(h)
		var nl := E.rotulo("NÍVEL %d" % (i + 1), 18, E.BRANCO if atual else E.TURQUESA, true)
		nl.custom_minimum_size = Vector2(96, 0)
		h.add_child(nl)
		var tl := E.rotulo(String(Economia.TITULOS[i]).to_upper(), 21, E.BRANCO, true)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tl)
		h.add_child(E.rotulo("VOCÊ ESTÁ AQUI" if atual else ("✓" if passou else "+%s KC" % Economia.kc(Economia.premio_do_nivel(i + 1))), 17,
			E.BRANCO if atual else (E.VERDE if passou else E.OURO), true))


## A bolinha da meta: o número, ou ✓ verde quando feita.
class _Bola extends Control:
	var n := 1
	var feita := false

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		if feita:
			draw_circle(c, r, Color(0.3, 0.88, 0.55))
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.42, 0.0), c + Vector2(-r * 0.1, r * 0.32), c + Vector2(r * 0.45, -r * 0.35)]), Color(0.03, 0.2, 0.12), 4.0, true)
		else:
			draw_circle(c, r, Color(0, 0, 0, 0.28))
			var f := Visual.fonte_rotulo()
			var s := str(n)
			var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			draw_string(f, c + Vector2(-w * 0.5, 7.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.93, 0.92))


## A estrela da conquista: apagada (0), pronta para resgatar (1), feita (2).
class _Estrela extends Control:
	var estado := 0

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var fundo := [Color(0, 0, 0, 0.28), Color(1.0, 0.45, 0.18), Color(0.3, 0.88, 0.55)][estado] as Color
		draw_circle(c, r, fundo)
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI * 0.5 + PI * k / 5.0
			var rr := r * (0.62 if k % 2 == 0 else 0.27)
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, Color(0.55, 0.65, 0.65) if estado == 0 else Color(1, 1, 1))
