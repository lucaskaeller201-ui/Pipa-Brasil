extends Control
## D-277/D-278: os AJUSTES do lobby, em tela inteira. Em cima as partes em
## pílulas com ícone (JOGO, SOM E CÂMERA, GRÁFICOS, CONTROLES, CONTA) e o
## VOLTAR; embaixo um cartão por ajuste: à esquerda o nome e uma linha
## explicando, à direita as escolhas em pílulas (a escolhida em laranja).
## Tudo fica salvo na hora.
## Os controles finos (giro, puxada, tenteio) são iguais para todos (D-163).
## Na partida continua o painel de Ajustes da D-264.
##
## O dono (host, o livre.gd) aplica: _definir(chave, valor), _definir_nome,
## _apagar_progresso.

const E := preload("res://game/ui/estilo_liso.gd")
const Visual := preload("res://game/ui/visual.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Economia := preload("res://game/loja/economia.gd")
const Bairro := preload("res://game/world/bairro.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
const Musica := preload("res://game/audio/musica.gd")
const Idade := preload("res://game/main/idade.gd")
const BuildInfo := preload("res://game/main/build_info.gd")

const PARTES := [["jogo", "JOGO", "mapa"], ["som", "SOM E CÂMERA", "som"], ["graficos", "GRÁFICOS", "graficos"], ["controles", "CONTROLES", "pipa"], ["conta", "CONTA", "trofeu"]]
const CREDITOS := "Personagens: Microsoft Rocketbox (MIT) · árvores e texturas: Poly Haven (CC0) · coqueiros: Yughues (CC0), hamzaunity3d e 00amza (CC BY) · casas: iagoDev e alexferrart3D · mãos: nikita887H · fontes: Baloo 2, Luckiest Guy, Anton e Roboto (OFL) · motor: Godot (MIT)"
const DESC_GRAFICOS := {
	"ultra": "O mais bonito, a 30 quadros por segundo: gasta menos bateria e esquenta menos.",
	"classico": "O Ultra a 60 quadros por segundo: mais liso, gasta mais bateria.",
	"alto": "Menos detalhes de longe. Bom para celulares médios.",
	"leve": "Para celular fraco ou esquentando: menos sombras e menos gente na rua.",
}

var host: Object
var parte := "jogo"
var _coluna: Panel
var _direita: Panel
var _botoes := {}
var _lista: VBoxContainer
var _rol: ScrollContainer
var _escolhas: Array = []   ## [HBox, Callable que lê o valor atual]
var _desc_graficos: Label
var _apagar_t := 0.0
var _botao_apagar: Button
var _voltar: Button


func _init(p_host: Object = null) -> void:
	host = p_host
	name = "Ajustes"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_direita = Panel.new()
	_direita.name = "Fundo"
	_direita.add_theme_stylebox_override("panel", E.caixa(Color(E.FUNDO, 0.97), 0))
	_direita.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_direita)
	_coluna = Panel.new()   # a faixa de cima (título, partes e VOLTAR)
	_coluna.name = "Topo"
	_coluna.add_theme_stylebox_override("panel", E.caixa(E.COLUNA, 0))
	add_child(_coluna)
	var t := E.rotulo("AJUSTES", 44, E.BRANCO, true)
	t.name = "TituloAjustes"
	t.position = Vector2(40, 14)
	_coluna.add_child(t)
	var v := HBoxContainer.new()
	v.name = "Partes"
	v.add_theme_constant_override("separation", 10)
	_coluna.add_child(v)
	for p in PARTES:
		var b := _BotaoParte.new(String(p[1]), String(p[2]))
		b.name = "Parte" + String(p[0]).capitalize()
		b.pressed.connect(trocar_parte.bind(String(p[0])))
		v.add_child(b)
		_botoes[String(p[0])] = b
	_voltar = E.botao("VOLTAR", true, 26, 56.0)
	_voltar.name = "Voltar"
	_voltar.pressed.connect(fechar)
	_coluna.add_child(_voltar)
	_rol = ScrollContainer.new()
	RolarArrastando.ligar(_rol)   # D-311: rolar arrastando o dedo
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_rol)
	_lista = VBoxContainer.new()
	_lista.name = "Linhas"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 12)
	_rol.add_child(_lista)
	resized.connect(_posicionar)
	_posicionar()
	trocar_parte(parte)


func _posicionar() -> void:
	var t := size if size.x > 10.0 else get_viewport_rect().size
	var alto_topo := 150.0
	_coluna.position = Vector2.ZERO
	_coluna.size = Vector2(t.x, alto_topo)
	var partes: Control = _coluna.get_node("Partes")
	partes.position = Vector2(40, 82)
	_voltar.size = Vector2(170, 48)
	_voltar.position = Vector2(t.x - 170.0 - 40.0, 18)
	var w := minf(t.x - 80.0, 1160.0)
	_rol.position = Vector2((t.x - w) * 0.5, alto_topo + 20.0)
	_rol.size = Vector2(w, t.y - alto_topo - 32.0)


func abrir(qual := "") -> void:
	if qual != "":
		parte = qual
	visible = true
	get_parent().move_child(self, -1)
	trocar_parte(parte)


func fechar() -> void:
	visible = false
	if _lista != null:
		var n := _lista.find_child("Nome", true, false) as LineEdit
		if n != null:
			n.release_focus()


func _process(delta: float) -> void:
	if _apagar_t > 0.0:
		_apagar_t -= delta
		if _apagar_t <= 0.0 and _botao_apagar != null:
			_botao_apagar.text = "APAGAR TUDO"


func trocar_parte(qual: String) -> void:
	parte = qual
	for k in _botoes:
		var b: _BotaoParte = _botoes[k]
		b.ativo = String(k) == parte
		b.queue_redraw()
	if _lista == null:
		return
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	_escolhas.clear()
	_botao_apagar = null
	_desc_graficos = null
	match parte:
		"jogo":
			var nome := LineEdit.new()
			nome.name = "Nome"
			nome.text = String(host.get("nome_pipeiro"))
			nome.max_length = 16
			nome.placeholder_text = "Seu nome de pipeiro"
			nome.custom_minimum_size = Vector2(0, 54)
			nome.add_theme_font_override("font", Visual.fonte_condensada(600))
			nome.add_theme_font_size_override("font_size", 26)
			nome.add_theme_color_override("font_color", E.MARINHO)
			nome.add_theme_color_override("caret_color", E.MARINHO)
			var sb := E.caixa(Color(0.95, 0.96, 0.98))
			sb.content_margin_left = 18
			nome.add_theme_stylebox_override("normal", sb)
			var sbf := E.caixa(Color(1, 1, 1), E.RAIO, E.AMARELO, 3)
			sbf.content_margin_left = 18
			nome.add_theme_stylebox_override("focus", sbf)
			nome.text_changed.connect(func(t: String) -> void: host.call("_definir_nome", t))
			nome.text_submitted.connect(func(_t: String) -> void: nome.release_focus())
			_cartao("Seu nome", "Aparece no seu perfil. Até 16 letras.", nome, 0.5)
			var mapas: Array = []
			for m in Bairro.MAPAS:
				mapas.append([String(m), String(Bairro.NOMES_MAPAS.get(m, m)).to_upper()])
			_escolha("Mapa", "Mapa", mapas, func() -> Variant: return String(host.get("_mapa")), "mapa",
				"Onde fica a sua laje. Troca na hora.")
			var horas: Array = [["ciclo", "DIA E NOITE"]]
			for h in Ambiente.ORDEM_HORAS:
				horas.append([String(h), String(Ambiente.HORAS[h]["nome"]).to_upper()])
			_escolha("Hora", "Hora", horas, func() -> Variant: return String(host.get("_hora")), "hora",
				"Dia e noite: o sol anda sozinho, do amanhecer até a noite.")
			_escolha("Dicas", "Dica dos gestos no começo", [[true, "LIGADA"], [false, "DESLIGADA"]],
				func() -> Variant: return bool(host.get("mostrar_dicas")), "dicas",
				"A mãozinha que ensina a puxar, dar linha e tentear quando a partida começa.")
			_escolha("Tutorial", "Tutorial da primeira vez", [[false, "VER DE NOVO"], [true, "JÁ VI"]],
				func() -> Variant: return bool(host.get("tutorial_feito")), "tutorial",
				"O passo a passo: colocar no alto, dar linha, puxar, tentear, relô, aparar e guardar.")
		"som":
			var niveis := [[0, "ALTO"], [1, "MÉDIO"], [2, "BAIXO"], [3, "DESLIGADO"]]
			_escolha("Efeitos", "Efeitos sonoros", niveis, func() -> Variant: return int(host.get("_nivel_som")), "som",
				"O vento, a carretilha, a pipa puxada e o corte.")
			var mus: Array = []
			for i in range(Musica.NOMES.size() - 1, -1, -1):
				mus.append([i, String(Musica.NOMES[i]).to_upper()])
			_escolha("MusicaLobby", "Música do lobby", mus, func() -> Variant: return _nivel_musica(false), "musica", "")
			_escolha("MusicaPartida", "Música da partida", mus, func() -> Variant: return _nivel_musica(true), "musica_partida",
				"Fica mais baixa que a do lobby, atrás dos sons da pipa.")
			_escolha("Vibrar", "Vibração", [[true, "LIGADA"], [false, "DESLIGADA"]],
				func() -> Variant: return bool(host.get("vibrar")), "vibrar",
				"O celular treme quando a sua linha cruza com outra.")
			_escolha("Camera", "Câmera", [[true, "DOS OLHOS DO PIPEIRO"], [false, "ATRÁS DO PIPEIRO"]],
				func() -> Variant: return bool(host.get("_primeira_pessoa")), "camera",
				"Como você vê a pipa na mão e a largada.")
		"graficos":
			_escolha("Qualidade", "Qualidade gráfica", [["ultra", "ULTRA"], ["classico", "CLÁSSICO"], ["alto", "ALTO"], ["leve", "LEVE"]],
				func() -> Variant: return String(host.get("_graficos")), "graficos", " ")
			var fps: Array = []
			for f in [30, 60, 120, 144, 0]:
				fps.append([f, "∞" if f == 0 else str(f)])
			_escolha("FPS", "Limite de FPS", fps, func() -> Variant: return int(host.get("_limite_fps")), "fps",
				"Quantas imagens por segundo. Celular esquentando ou travando: escolha LEVE e 30.")
			if not BuildInfo.versao_da_loja():   # D-362: ferramenta de teste fica fora da loja
				_escolha("Diagnostico", "Mostrar FPS e desempenho", [[true, "LIGADO"], [false, "DESLIGADO"]],
					func() -> Variant:
						var d: Object = host.get("_diag")
						return d != null and bool(d.get("ligado")), "diag",
					"Um painel pequeno no canto com os quadros por segundo.")
			_atualizar_desc_graficos()
		"controles":
			_escolha("Puxar", "Puxar a linha", [[true, "BOTÃO PUXAR"], [false, "DESLIZAR PARA BAIXO"]],
				func() -> Variant: return bool(host.get("puxar_com_botao")), "puxar",
				"Botão: segure PUXAR. Deslizar: arraste o dedo para baixo no meio da tela. Dar linha é igual nos dois.")
			# D-352: no lugar do "toque solta linha" (saiu), como os toques funcionam
			_cartao("Toques na tela", "Um toque: tenteio. Dois toques: vira a pipa. Deslizar para cima: manda linha.")
			_cartao("Força da puxada, giro e tenteio", "São iguais para todo mundo: ninguém ganha vantagem mexendo nisso.")
		"conta":
			var eco: Object = host.get("economia")
			var ms: Object = host.get("missoes")
			var linhas: Array = []
			if eco != null:
				var nv := Economia.nivel_de(int(eco.get("xp")))
				var pipas := 0
				for i in Estilos.ESTILOS.size():
					if bool(eco.call("tem_pipa", i)):
						pipas += 1
				linhas.append("Nível %d · %s · %s XP" % [nv, Economia.titulo(nv), Economia.kc(int(eco.get("xp")))])
				linhas.append("%s Kcoins · %d de %d pipas · carretilha %s" % [Economia.kc(int(eco.get("kcoins"))), pipas, Estilos.ESTILOS.size(), String(Economia.CARRETILHAS[int(eco.get("carretilha"))]["nome"])])
			if ms != null:
				linhas.append("Missões feitas: %d de %d" % [(ms.get("feitas") as Dictionary).size(), Missoes.LISTA.size()])
			linhas.append("Salva sozinho a cada 4 segundos e quando você pausa ou sai. Fica neste aparelho (no iPhone, no Safari: não apague os dados do site).")
			_cartao("Seu progresso", "\n".join(linhas))
			var b := E.botao("APAGAR TUDO", false, 22, 56.0)
			b.name = "Apagar"
			E.pintar(b, false, true)
			b.pressed.connect(_apertou_apagar)
			_botao_apagar = b
			_cartao("Começar de novo", "Apaga Kcoins, mochila, XP, missões e recordes. Os ajustes ficam. Pede dois toques.", b, 0.4)
			_cartao("Idade", Idade.texto())   # D-362
			var bpol := E.botao("ABRIR", false, 20, 56.0)
			bpol.name = "Privacidade"
			bpol.pressed.connect(func() -> void: OS.shell_open(PAGINA_PRIVACIDADE))
			_cartao("Privacidade", "O que o jogo guarda (tudo fica neste aparelho) e o que ele não faz com os seus dados.", bpol, 0.4)
			var bp := E.botao("ENVIAR PROBLEMA", false, 20, 56.0)
			bp.name = "EnviarProblema"
			bp.pressed.connect(_enviar_problema)
			_cartao("Achou um problema?", "Abre a página de problemas do jogo com a versão, o aparelho e os ajustes já escritos (o texto também é copiado). Conte o que aconteceu.", bp, 0.4)
			_cartao("PIPA BRASIL %s" % ProjectSettings.get_setting("application/config/version", "?"), CREDITOS)


## D-325: abre um problema novo no GitHub do jogo, com o relatório já escrito
## (e copia o relatório, para colar onde quiser).
const PAGINA_PROBLEMAS := "https://github.com/lucaskaeller201-ui/pipa-brasil/issues/new"
## D-362: a política de privacidade (publicada junto com a página do jogo)
const PAGINA_PRIVACIDADE := "https://lucaskaeller201-ui.github.io/Pipa-Brasil/privacidade.html"


func relatorio() -> String:
	var linhas := PackedStringArray()
	linhas.append("O que aconteceu:")
	linhas.append("")
	linhas.append("")
	linhas.append("---")
	linhas.append("Versão: %s" % ProjectSettings.get_setting("application/config/version", "?"))
	linhas.append("Aparelho: %s %s" % [OS.get_name(), OS.get_model_name()])
	linhas.append("Tela: %s" % str(DisplayServer.window_get_size()))
	linhas.append("Gráficos: %s · FPS agora: %d" % [str(host.get("_graficos")) if host != null else "?", Engine.get_frames_per_second()])
	linhas.append("Mapa: %s · Hora: %s" % [str(host.get("_mapa")) if host != null else "?", str(host.get("_hora")) if host != null else "?"])
	return "\n".join(linhas)


func _enviar_problema() -> void:
	var r := relatorio()
	DisplayServer.clipboard_set(r)
	var url := "%s?title=%s&body=%s" % [PAGINA_PROBLEMAS, "Problema no jogo".uri_encode(), r.uri_encode()]
	OS.shell_open(url)


func _apertou_apagar() -> void:
	if _apagar_t > 0.0:
		_apagar_t = 0.0
		host.call("_apagar_progresso")
		trocar_parte("conta")
		if _botao_apagar != null:
			_botao_apagar.text = "APAGADO"
		return
	_apagar_t = 4.0
	_botao_apagar.text = "TOQUE DE NOVO"


## Um cartão: à esquerda o nome e a explicação; à direita o controle.
## D-338: o ícone de cada ajuste (bolinha com o desenho), para achar de olho
const ICONES := {"Seu nome": "chat", "Mapa": "mapa", "Hora": "sol", "Dica dos gestos no começo": "pipa",
	"Tutorial da primeira vez": "play", "Efeitos sonoros": "som", "Música do lobby": "som", "Música da partida": "som",
	"Vibração": "chat", "Câmera": "camera", "Qualidade gráfica": "graficos", "Limite de FPS": "graficos",
	"Mostrar FPS e desempenho": "lab", "Puxar a linha": "carretel",
	"Seu progresso": "trofeu", "Começar de novo": "engrenagem", "Achou um problema?": "chat",
	"Idade": "bone", "Privacidade": "olhos"}


class _Icone extends Control:
	var nome := ""
	var cor := Color(1.0, 0.6, 0.15)

	func _init(n: String) -> void:
		nome = n
		custom_minimum_size = Vector2(52, 52)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 25.0, Color(cor, 0.16))
		draw_arc(c, 25.0, 0.0, TAU, 32, Color(cor, 0.55), 2.0, true)
		Visual.icone(self, nome, c, 13.0, cor)


func _cartao(titulo: String, desc: String, controle: Control = null, largura_controle := 0.5) -> Label:
	var pc := PanelContainer.new()
	var sb := E.caixa(E.CARTAO, E.RAIO)
	sb.content_margin_left = 22
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	pc.add_theme_stylebox_override("panel", sb)
	_lista.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	pc.add_child(h)
	if ICONES.has(titulo):
		h.add_child(_Icone.new(String(ICONES[titulo])))   # D-338
	var esq := VBoxContainer.new()
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	esq.size_flags_stretch_ratio = 1.0 - largura_controle
	esq.alignment = BoxContainer.ALIGNMENT_CENTER
	esq.add_theme_constant_override("separation", 2)
	h.add_child(esq)
	esq.add_child(E.rotulo(titulo, 26, E.BRANCO, false, 700))   # D-338: letra maior
	var l := E.rotulo(desc, 18, E.CINZA, false, 500)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(160, 0)
	l.visible = desc != ""
	esq.add_child(l)
	if controle != null:
		controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controle.size_flags_stretch_ratio = largura_controle
		controle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(controle)
	return l


func _titulo(t: String) -> void:
	_cartao(t, "")


func _desc(t: String) -> Label:
	var l := E.rotulo(t, 17, E.CINZA, false, 500)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(200, 0)
	_lista.add_child(l)
	return l


func _texto(t: String) -> void:
	var l := E.rotulo(t, 22, E.BRANCO, false, 600)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lista.add_child(l)


## Um ajuste: o cartão com o nome, a explicação e as escolhas em pílulas.
func _escolha(nome: String, titulo: String, opcoes: Array, ler: Callable, chave: String, desc: String) -> void:
	var h := E.escolhas(nome, opcoes, ler.call(), func(v: Variant) -> void:
		host.call("_definir", chave, v)
		if chave == "graficos":
			_atualizar_desc_graficos(), 18 if opcoes.size() <= 4 else 16)
	var l := _cartao(titulo, desc, h, 0.58 if opcoes.size() >= 4 else 0.46)
	_escolhas.append([h, ler])
	if chave == "graficos":
		_desc_graficos = l
		l.visible = true


func _atualizar_desc_graficos() -> void:
	if _desc_graficos != null:
		_desc_graficos.text = String(DESC_GRAFICOS.get(String(host.get("_graficos")), ""))


## Marca de novo o que está escolhido (mudou por fora, como pelo lobby).
func atualizar() -> void:
	for par in _escolhas:
		if is_instance_valid(par[0]):
			E.marcar(par[0] as HBoxContainer, (par[1] as Callable).call())
	_atualizar_desc_graficos()


func _nivel_musica(partida: bool) -> int:
	var mu: Object = host.get("_musica")
	if mu == null:
		return Musica.NIVEL_PARTIDA_PADRAO if partida else Musica.NIVEL_PADRAO
	return int(mu.get("nivel_partida" if partida else "nivel"))


## Uma parte: pílula com ícone; a escolhida em laranja.
class _BotaoParte extends Button:
	var rotulo := ""
	var icone := ""
	var ativo := false

	func _init(t: String, ic := "") -> void:
		rotulo = t
		icone = ic
		flat = true
		focus_mode = Control.FOCUS_NONE
		var f := Visual.fonte_rotulo()
		custom_minimum_size = Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 80.0, 48)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.45, 0.18) if ativo else (Color(0.18, 0.19, 0.25) if is_hovered() else Color(0.14, 0.145, 0.19))
		sb.set_corner_radius_all(24)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var cor := Color(1, 1, 1) if ativo else Color(0.85, 0.93, 0.92)
		Visual.icone(self, icone, Vector2(30.0, size.y * 0.5), 9.0, cor)
		draw_string(Visual.fonte_rotulo(), Vector2(50.0, size.y * 0.5 + 9.0), rotulo, HORIZONTAL_ALIGNMENT_LEFT, size.x - 56.0, 22, cor)
