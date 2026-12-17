extends Control
## D-276: os AJUSTES do lobby (uma página inteira, como nos outros jogos).
## À esquerda as partes (SOM, CONTROLES, GRÁFICOS, JOGO, CONTA); à direita
## as linhas da parte escolhida. Tocar numa linha troca o valor (fica salvo).
## Os controles finos (giro, puxada, tenteio) continuam fixos para todos
## (D-163). Na partida continua o painel de Ajustes de antes.
##
## O dono (host, o livre.gd) faz as trocas: _trocar_som, _trocar_musica,
## _alternar_vibrar, _alternar_puxar, _alternar_toque_solta, _alternar_camera,
## _alternar_dicas, _trocar_graficos, _ciclar_fps, _alternar_diag,
## _definir_nome, _trocar_mapa, _trocar_hora, _apagar_progresso.

const Telas := preload("res://game/ui/telas.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Economia := preload("res://game/loja/economia.gd")
const Bairro := preload("res://game/world/bairro.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
const Visual := preload("res://game/ui/visual.gd")
const Musica := preload("res://game/audio/musica.gd")

const PARTES := [["som", "SOM", "som"], ["controles", "CONTROLES", "pipa"], ["graficos", "GRÁFICOS", "graficos"],
	["jogo", "JOGO", "casa"], ["conta", "CONTA", "trofeu"]]

var host: Object
var parte := "som"
var _botoes := {}
var _lista: VBoxContainer
var _linhas: Array = []   ## [botão, função do texto]
var _apagar_t := 0.0
var _botao_apagar: Button


func _init(p_host: Object = null) -> void:
	host = p_host


func _ready() -> void:
	name = "Ajustes"
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 18)
	add_child(h)
	var lado := VBoxContainer.new()
	lado.custom_minimum_size = Vector2(210, 0)
	lado.add_theme_constant_override("separation", 8)
	h.add_child(lado)
	for p in PARTES:
		var b := Telas.botao(String(p[1]), 20, Color(1, 1, 1, 0.06), Color.WHITE, 16)
		b.name = "Parte" + String(p[0]).capitalize()
		b.custom_minimum_size = Vector2(210, 56)
		b.pressed.connect(trocar_parte.bind(String(p[0])))
		lado.add_child(b)
		_botoes[String(p[0])] = b
	var rol := ScrollContainer.new()
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(rol)
	_lista = VBoxContainer.new()
	_lista.name = "Linhas"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 10)
	rol.add_child(_lista)
	trocar_parte(parte)


func _process(delta: float) -> void:
	if _apagar_t > 0.0:
		_apagar_t -= delta
		if _apagar_t <= 0.0 and _botao_apagar != null:
			_botao_apagar.text = "Apagar todo o progresso: dois toques"
			_botao_apagar.queue_redraw()


func trocar_parte(qual: String) -> void:
	parte = qual
	for k in _botoes:
		var b: Button = _botoes[k]
		var ativo := String(k) == parte
		var sb := Telas.vidro(Color(1.0, 0.82, 0.18) if ativo else Color(1, 1, 1, 0.06), 16, Color(1, 1, 1, 0.12), false)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, sb)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(fc, Telas.MARINHO if ativo else Color.WHITE)
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	_linhas.clear()
	_botao_apagar = null
	match parte:
		"som":
			_secao("SOM E VIBRAÇÃO")
			_linha("Efeitos", "som", Telas.AMARELO, func() -> String: return "Efeitos sonoros: " + _nome_som(), func() -> void: host.call("_trocar_som"))
			_linha("MusicaLobby", "som", Telas.AMARELO, func() -> String: return "Música do lobby: " + _nome_musica(false), func() -> void: host.call("_trocar_musica", false))
			_linha("MusicaPartida", "som", Telas.AMARELO, func() -> String: return "Música da partida: " + _nome_musica(true), func() -> void: host.call("_trocar_musica", true))
			_linha("Vibrar", "carretel", Telas.AMARELO, func() -> String: return "Vibrar ao cruzar linha: " + _lig(bool(host.get("vibrar"))), func() -> void: host.call("_alternar_vibrar"))
		"controles":
			_secao("COMO VOCÊ JOGA")
			_linha("Puxar", "pipa", Telas.AZUL_VIVO, func() -> String: return "Puxar com: " + ("Botão PUXAR" if bool(host.get("puxar_com_botao")) else "Deslizar para baixo"), func() -> void: host.call("_alternar_puxar"))
			_linha("ToqueSolta", "pipa", Telas.AZUL_VIVO, func() -> String: return "Toque solta linha: " + _lig(bool(host.get("toque_solta_linha"))), func() -> void: host.call("_alternar_toque_solta"))
			_linha("Camera", "camera", Telas.AZUL_VIVO, func() -> String: return "Câmera: " + ("Dos olhos do pipeiro" if bool(host.get("_primeira_pessoa")) else "Atrás do pipeiro"), func() -> void: host.call("_alternar_camera"))
			_linha("Dicas", "seta", Telas.AZUL_VIVO, func() -> String: return "Dica dos gestos no começo: " + _lig(bool(host.get("mostrar_dicas"))), func() -> void: host.call("_alternar_dicas"))
			_nota("A força da puxada, o giro e o tenteio são iguais para todo mundo.")
		"graficos":
			_secao("GRÁFICOS E DESEMPENHO")
			_linha("Qualidade", "graficos", Telas.VERDE, func() -> String: return "Qualidade: " + _nome_graficos(), func() -> void: host.call("_trocar_graficos"))
			_linha("FPS", "graficos", Telas.VERDE, func() -> String:
				var lf := int(host.get("_limite_fps"))
				return "Limite de FPS: " + ("Sem limite" if lf == 0 else str(lf)), func() -> void: host.call("_ciclar_fps"))
			_linha("Diagnostico", "graficos", Telas.VERDE, func() -> String:
				var d: Object = host.get("_diag")
				return "Mostrar FPS e desempenho: " + _lig(d != null and bool(d.get("ligado"))), func() -> void: host.call("_alternar_diag"))
			_nota("Celular esquentando ou travando: Qualidade Leve e 30 FPS.")
		"jogo":
			_secao("SEU NOME")
			var nome := LineEdit.new()
			nome.name = "Nome"
			nome.text = String(host.get("nome_pipeiro"))
			nome.max_length = 16
			nome.placeholder_text = "Seu nome de pipeiro"
			nome.custom_minimum_size = Vector2(0, 58)
			nome.add_theme_font_override("font", Visual.fonte_rotulo())
			nome.add_theme_font_size_override("font_size", 26)
			var sb := Telas.vidro(Color(1, 1, 1, 0.07), 16, Color(1.0, 0.82, 0.18, 0.4), false)
			sb.content_margin_left = 18
			nome.add_theme_stylebox_override("normal", sb)
			nome.add_theme_stylebox_override("focus", Telas.vidro(Color(1, 1, 1, 0.12), 16, Color(1.0, 0.82, 0.18, 0.9), false))
			nome.text_changed.connect(func(t: String) -> void: host.call("_definir_nome", t))
			nome.text_submitted.connect(func(_t: String) -> void: nome.release_focus())
			_lista.add_child(nome)
			_secao("PARTIDA")
			_linha("Mapa", "mapa", Telas.AMARELO, func() -> String:
				var m := String(host.get("_mapa"))
				return "Mapa: " + String(Bairro.NOMES_MAPAS.get(m, m)), func() -> void: host.call("_trocar_mapa"))
			_linha("Hora", "sol", Telas.AMARELO, func() -> String:
				var h := String(host.get("_hora"))
				return "Hora: " + ("Dia e noite" if h == "ciclo" else String(Ambiente.HORAS[h]["nome"]) if Ambiente.HORAS.has(h) else h), func() -> void: host.call("_trocar_hora"))
		"conta":
			_secao("SEU PROGRESSO")
			var eco: Object = host.get("economia")
			var ms: Object = host.get("missoes")
			if eco != null:
				var nv := Economia.nivel_de(int(eco.get("xp")))
				var pipas := 0
				for i in Estilos.ESTILOS.size():
					if bool(eco.call("tem_pipa", i)):
						pipas += 1
				_nota("Nível %d · %s · %s XP" % [nv, Economia.titulo(nv), Economia.kc(int(eco.get("xp")))], 20, Color.WHITE)
				_nota("%s Kcoins · %d de %d pipas · carretilha %s" % [Economia.kc(int(eco.get("kcoins"))), pipas, Estilos.ESTILOS.size(), String(Economia.CARRETILHAS[int(eco.get("carretilha"))]["nome"])], 20, Color.WHITE)
			if ms != null:
				_nota("Missões feitas: %d de %d" % [(ms.get("feitas") as Dictionary).size(), Missoes.LISTA.size()], 20, Color.WHITE)
			_secao("COMEÇAR DE NOVO")
			var b := Telas.LinhaAjuste.new("", Telas.VERMELHO)
			b.name = "Apagar"
			b.perigo = true
			b.text = "Apagar todo o progresso: dois toques"
			b.pressed.connect(_apertou_apagar)
			_lista.add_child(b)
			_botao_apagar = b
			_nota("Apaga Kcoins, mochila, XP, missões e recordes. Os ajustes ficam.")
			_secao("SOBRE")
			_nota("PIPA BRASIL %s" % ProjectSettings.get_setting("application/config/version", "?"), 18, Color.WHITE)
			_nota("Personagens: Microsoft Rocketbox (MIT) · árvores e texturas: Poly Haven (CC0) · coqueiros: Yughues (CC0), hamzaunity3d e 00amza (CC BY) · casas: iagoDev e alexferrart3D · mãos: nikita887H · fontes: Baloo 2, Luckiest Guy, Anton e Roboto (OFL) · motor: Godot (MIT)")


func _apertou_apagar() -> void:
	if _apagar_t > 0.0:
		_apagar_t = 0.0
		host.call("_apagar_progresso")
		trocar_parte("conta")
		if _botao_apagar != null:
			_botao_apagar.text = "Progresso apagado: começou do zero"
		return
	_apagar_t = 4.0
	_botao_apagar.text = "Toque de novo para apagar TUDO"
	_botao_apagar.queue_redraw()


func _secao(t: String) -> void:
	_lista.add_child(Telas.secao(t))


func _nota(t: String, tam := 15, cor := Telas.CINZA) -> void:
	var l := Telas.rotulo(t, tam, cor, false, 500)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_child(l)


func _linha(nome: String, icone: String, cor: Color, texto: Callable, acao: Callable) -> void:
	var b := Telas.LinhaAjuste.new(icone, cor)
	b.name = nome
	b.text = String(texto.call())
	b.pressed.connect(func() -> void:
		acao.call()
		atualizar())
	_lista.add_child(b)
	_linhas.append([b, texto])


## Os textos de novo (depois de uma troca, ou ao abrir a página).
func atualizar() -> void:
	for par in _linhas:
		var b: Button = par[0]
		b.text = String((par[1] as Callable).call())
		b.queue_redraw()


func _lig(v: bool) -> String:
	return "Ligado" if v else "Desligado"


func _nome_som() -> String:
	var nomes: Array = host.get_script().get_script_constant_map().get("NOMES_SOM", [])
	var n := int(host.get("_nivel_som"))
	return String(nomes[n]) if n < nomes.size() else ""


func _nome_musica(partida: bool) -> String:
	var mu: Object = host.get("_musica")
	if mu == null:
		return "—"
	return String(Musica.NOMES[int(mu.get("nivel_partida" if partida else "nivel"))])


func _nome_graficos() -> String:
	var nomes: Dictionary = host.get_script().get_script_constant_map().get("NOMES_GRAFICOS", {})
	var g := String(host.get("_graficos"))
	return String(nomes.get(g, g))
