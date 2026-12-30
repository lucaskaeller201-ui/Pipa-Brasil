extends PanelContainer
## D-233: painel de diagnóstico de desempenho (liga em Configurações).
## Guarda, minuto a minuto, o que o jogo consegue medir no próprio aparelho:
## FPS (médio e o pior meio segundo), tempo do quadro e o pior quadro, jogo,
## física, o resto (desenho + navegador + espera), desenhos, triângulos, a
## resolução 3D adaptativa (cai quando o aparelho fica lento: é o sinal de que
## o celular reduziu a velocidade por calor), pipas no ar e objetos/memória.
## "eco" = degrau de economia por calor (0 normal, 1 sombra curta, 2 sem
## sombra; média do minuto).
## "Copiar relatório" põe tudo na área de transferência para mandar ao Claude.
## Temperatura não aparece: o navegador não informa.

const Visual := preload("res://game/ui/visual.gd")

var ligado := false
var linhas: Array = []          ## minutos fechados (Dictionary cada)
var info := {}                  ## gráficos, mapa, hora, aparelho
var _acum := {}                 ## somas do minuto em andamento
var _n := 0
var _inicio_ms := 0
var _minuto_ms := 0
var _texto: Label
var _copiar: Button

const MINUTO_MS := 60000
const CAMPOS := ["fps", "quadro", "jogo", "fisica", "resto", "desenhos", "tri", "escala", "pipas", "avoadas", "economia"]


func _ready() -> void:
	name = "Diagnostico"
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", Visual.caixa(12))
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(12.0, 120.0)
	var caixa := VBoxContainer.new()
	add_child(caixa)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 12)
	_texto.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(_texto)
	var botoes := HBoxContainer.new()
	caixa.add_child(botoes)
	_copiar = Button.new()
	_copiar.text = "Copiar relatório"
	_copiar.focus_mode = Control.FOCUS_NONE
	_copiar.add_to_group("botao_livre")
	_copiar.pressed.connect(copiar)
	botoes.add_child(_copiar)
	var zerar := Button.new()
	zerar.text = "Zerar"
	zerar.focus_mode = Control.FOCUS_NONE
	zerar.add_to_group("botao_livre")
	zerar.pressed.connect(zerar_medidas)
	botoes.add_child(zerar)
	visible = ligado
	zerar_medidas()


func zerar_medidas() -> void:
	linhas.clear()
	_acum.clear()
	_n = 0
	_inicio_ms = Time.get_ticks_msec()
	_minuto_ms = _inicio_ms
	_atualizar_texto()


## Uma amostra (a partida manda a cada 0,5 s). `agora_ms` só para os testes.
func amostra(d: Dictionary, agora_ms := -1) -> void:
	var t := Time.get_ticks_msec() if agora_ms < 0 else agora_ms
	for c in CAMPOS:
		_acum[c] = float(_acum.get(c, 0.0)) + float(d.get(c, 0.0))
	_acum["fps_min"] = minf(float(_acum.get("fps_min", 999.0)), float(d.get("fps", 0.0)))
	_acum["pior"] = maxf(float(_acum.get("pior", 0.0)), float(d.get("pior", 0.0)))
	_acum["objetos"] = float(d.get("objetos", 0.0))
	_acum["memoria"] = float(d.get("memoria", 0.0))
	_acum["video"] = float(d.get("video", 0.0))   # D-354
	_n += 1
	if t - _minuto_ms >= MINUTO_MS:
		_fechar_minuto(t)
	if ligado and visible:
		_atualizar_texto(d)


func _fechar_minuto(t: int) -> void:
	if _n == 0:
		return
	var l := {"min": snappedf((t - _inicio_ms) / 60000.0, 0.1)}
	for c in CAMPOS:
		l[c] = float(_acum[c]) / _n
	l["fps_min"] = _acum["fps_min"]
	l["pior"] = _acum["pior"]
	l["objetos"] = _acum["objetos"]
	l["memoria"] = _acum["memoria"]
	l["video"] = _acum.get("video", 0.0)
	linhas.append(l)
	if linhas.size() > 90:
		linhas.remove_at(0)   # guarda até 1h30
	_acum.clear()
	_n = 0
	_minuto_ms = t


func _linha_txt(l: Dictionary) -> String:
	# D-354: memória do jogo e de vídeo (MB) no fim de cada minuto: a página
	# que reinicia depois de 15–20 min é a memória crescendo
	return "%5.1f %4.0f %4.0f %5.1f %5.0f %5.1f %5.1f %5.1f %4.0f %5.0f %4.2f %3.0f %3.0f %3.1f %4.0f %4.0f" % [
		float(l["min"]), float(l["fps"]), float(l["fps_min"]), float(l["quadro"]), float(l["pior"]),
		float(l["jogo"]), float(l["fisica"]), float(l["resto"]), float(l["desenhos"]), float(l["tri"]) / 1000.0,
		float(l["escala"]), float(l["pipas"]), float(l["avoadas"]), float(l["economia"]),
		float(l.get("memoria", 0.0)), float(l.get("video", 0.0))]


const CABECALHO := "  min  fps  mín quadro  pior  jogo físic resto desen tri.k  3D  pip avo eco  mem  víd"


func _atualizar_texto(atual := {}) -> void:
	if _texto == null:
		return
	var s := "DIAGNÓSTICO (médias por minuto; ms)\n" + CABECALHO
	for l in linhas.slice(maxi(linhas.size() - 6, 0)):
		s += "\n" + _linha_txt(l)
	if not atual.is_empty():
		s += "\nagora: %d fps · quadro %.0f ms · 3D %.2f · %d desenhos · %dk tri · mem %d MB · vídeo %d MB" % [
			int(atual.get("fps", 0)), float(atual.get("quadro", 0)), float(atual.get("escala", 0)),
			int(atual.get("desenhos", 0)), int(float(atual.get("tri", 0)) / 1000.0),
			int(atual.get("memoria", 0)), int(atual.get("video", 0))]
	_texto.text = s


func relatorio() -> String:
	var s := "PIPA BRASIL %s · relatório de desempenho\n" % ProjectSettings.get_setting("application/config/version", "?")
	for k in info:
		s += "%s: %s\n" % [k, str(info[k])]
	s += "objetos/memória no último minuto: %s / %s MB\n" % [
		str(int(linhas.back()["objetos"])) if not linhas.is_empty() else "-",
		str(int(linhas.back()["memoria"])) if not linhas.is_empty() else "-"]
	s += CABECALHO + "\n"
	for l in linhas:
		s += _linha_txt(l) + "\n"
	return s


func copiar() -> void:
	DisplayServer.clipboard_set(relatorio())
	if _copiar != null:
		_copiar.text = "Copiado!"
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if is_instance_valid(_copiar):
				_copiar.text = "Copiar relatório")


func mostrar(sim: bool) -> void:
	ligado = sim
	visible = sim
	_atualizar_texto()
