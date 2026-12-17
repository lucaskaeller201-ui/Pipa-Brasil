extends Control
## D-277: os AJUSTES do lobby, em tela inteira. À esquerda a coluna com as
## partes (JOGO, SOM E CÂMERA, GRÁFICOS, CONTROLES, CONTA) e o VOLTAR; à
## direita cada ajuste com o nome, os botões de escolha (o escolhido fica
## amarelo) e uma linha explicando. Tudo fica salvo na hora.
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

const PARTES := [["jogo", "JOGO"], ["som", "SOM E CÂMERA"], ["graficos", "GRÁFICOS"], ["controles", "CONTROLES"], ["conta", "CONTA"]]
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
	_direita.name = "Direita"
	_direita.add_theme_stylebox_override("panel", E.caixa(Color(E.FUNDO, 0.97), 0))
	add_child(_direita)
	_coluna = Panel.new()
	_coluna.name = "Coluna"
	_coluna.add_theme_stylebox_override("panel", E.caixa(E.COLUNA, 0))
	add_child(_coluna)
	var t := E.rotulo("AJUSTES", 60, E.BRANCO, true)
	t.position = Vector2(36, 26)
	_coluna.add_child(t)
	var v := VBoxContainer.new()
	v.name = "Partes"
	v.position = Vector2(0, 138)
	v.add_theme_constant_override("separation", 4)
	_coluna.add_child(v)
	for p in PARTES:
		var b := _BotaoParte.new(String(p[1]))
		b.name = "Parte" + String(p[0]).capitalize()
		b.pressed.connect(trocar_parte.bind(String(p[0])))
		v.add_child(b)
		_botoes[String(p[0])] = b
	_voltar = E.botao("VOLTAR", true, 28, 56.0)
	_voltar.name = "Voltar"
	_voltar.pressed.connect(fechar)
	_coluna.add_child(_voltar)
	_rol = ScrollContainer.new()
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_direita.add_child(_rol)
	_lista = VBoxContainer.new()
	_lista.name = "Linhas"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 6)
	_rol.add_child(_lista)
	resized.connect(_posicionar)
	_posicionar()
	trocar_parte(parte)


func _posicionar() -> void:
	var t := size if size.x > 10.0 else get_viewport_rect().size
	var cw := clampf(roundf(t.x * 0.3), 300.0, 440.0)
	_coluna.position = Vector2.ZERO
	_coluna.size = Vector2(cw, t.y)
	_direita.position = Vector2(cw, 0)
	_direita.size = Vector2(t.x - cw, t.y)
	var partes: Control = _coluna.get_node("Partes")
	partes.size = Vector2(cw, 0)
	for b in partes.get_children():
		(b as Control).custom_minimum_size = Vector2(cw, 64)
	_voltar.size = Vector2(cw * 0.72, 56)
	_voltar.position = Vector2(cw - _voltar.size.x - 28.0, t.y - 56.0 - 36.0)
	_rol.position = Vector2(56, 40)
	_rol.size = Vector2(minf(t.x - cw - 112.0, 980.0), t.y - 72.0)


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
			_botao_apagar.text = "APAGAR TODO O PROGRESSO"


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
			_titulo("Seu nome")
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
			_lista.add_child(nome)
			_desc("Aparece no seu perfil. Até 16 letras.")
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
				"O celular vibra quando a sua linha cruza com outra.")
			_escolha("Camera", "Câmera", [[true, "DOS OLHOS DO PIPEIRO"], [false, "ATRÁS DO PIPEIRO"]],
				func() -> Variant: return bool(host.get("_primeira_pessoa")), "camera",
				"Como você vê a pipa na mão e a largada.")
		"graficos":
			_escolha("Qualidade", "Qualidade gráfica", [["ultra", "ULTRA"], ["classico", "CLÁSSICO"], ["alto", "ALTO"], ["leve", "LEVE"]],
				func() -> Variant: return String(host.get("_graficos")), "graficos", " ")
			_desc_graficos = _lista.get_child(_lista.get_child_count() - 1) as Label
			var fps: Array = []
			for f in [30, 60, 120, 144, 0]:
				fps.append([f, "∞" if f == 0 else str(f)])
			_escolha("FPS", "Limite de FPS", fps, func() -> Variant: return int(host.get("_limite_fps")), "fps",
				"Celular esquentando ou travando: Leve e 30.")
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
			_escolha("ToqueSolta", "Toque solta linha", [[true, "LIGADO"], [false, "DESLIGADO"]],
				func() -> Variant: return bool(host.get("toque_solta_linha")), "toque_solta",
				"Ligado: cada toque do tenteio também solta um pouco de linha.")
			_titulo("Força da puxada, giro e tenteio")
			_desc("São iguais para todo mundo: ninguém ganha vantagem mexendo nisso.")
		"conta":
			_titulo("Seu progresso")
			var eco: Object = host.get("economia")
			var ms: Object = host.get("missoes")
			if eco != null:
				var nv := Economia.nivel_de(int(eco.get("xp")))
				var pipas := 0
				for i in Estilos.ESTILOS.size():
					if bool(eco.call("tem_pipa", i)):
						pipas += 1
				_texto("Nível %d · %s · %s XP" % [nv, Economia.titulo(nv), Economia.kc(int(eco.get("xp")))])
				_texto("%s Kcoins · %d de %d pipas · carretilha %s" % [Economia.kc(int(eco.get("kcoins"))), pipas, Estilos.ESTILOS.size(), String(Economia.CARRETILHAS[int(eco.get("carretilha"))]["nome"])])
			if ms != null:
				_texto("Missões feitas: %d de %d" % [(ms.get("feitas") as Dictionary).size(), Missoes.LISTA.size()])
			_desc("Fica salvo neste aparelho (no iPhone, no Safari).")
			_titulo("Começar de novo")
			var b := E.botao("APAGAR TODO O PROGRESSO", false, 24)
			b.name = "Apagar"
			E.pintar(b, false, true)
			b.pressed.connect(_apertou_apagar)
			_lista.add_child(b)
			_botao_apagar = b
			_desc("Apaga Kcoins, mochila, XP, missões e recordes. Os ajustes ficam. Pede dois toques.")
			_titulo("Sobre")
			_texto("PIPA BRASIL %s" % ProjectSettings.get_setting("application/config/version", "?"))
			_desc(CREDITOS)


func _apertou_apagar() -> void:
	if _apagar_t > 0.0:
		_apagar_t = 0.0
		host.call("_apagar_progresso")
		trocar_parte("conta")
		if _botao_apagar != null:
			_botao_apagar.text = "PROGRESSO APAGADO: COMEÇOU DO ZERO"
		return
	_apagar_t = 4.0
	_botao_apagar.text = "TOQUE DE NOVO PARA APAGAR TUDO"


func _titulo(t: String) -> void:
	if _lista.get_child_count() > 0:
		var esp := Control.new()
		esp.custom_minimum_size = Vector2(0, 18)
		_lista.add_child(esp)
	_lista.add_child(E.rotulo(t, 26, E.BRANCO, false, 700))


func _desc(t: String) -> Label:
	var l := E.rotulo(t, 19, E.CINZA, false, 500)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(200, 0)
	_lista.add_child(l)
	return l


func _texto(t: String) -> void:
	var l := E.rotulo(t, 22, E.BRANCO, false, 600)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lista.add_child(l)


## Um ajuste: o nome, a fileira de escolhas e a explicação.
func _escolha(nome: String, titulo: String, opcoes: Array, ler: Callable, chave: String, desc: String) -> void:
	_titulo(titulo)
	var h := E.escolhas(nome, opcoes, ler.call(), func(v: Variant) -> void:
		host.call("_definir", chave, v)
		if chave == "graficos":
			_atualizar_desc_graficos(), 20 if opcoes.size() <= 5 else 18)
	_lista.add_child(h)
	_escolhas.append([h, ler])
	if desc != "":
		_desc(desc)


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


## Uma parte na coluna: texto grande à esquerda; a escolhida, faixa amarela.
class _BotaoParte extends Button:
	var rotulo := ""
	var ativo := false

	func _init(t: String) -> void:
		rotulo = t
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(300, 64)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		add_to_group("botao_livre")

	func _draw() -> void:
		if ativo:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.824, 0.251))
		elif is_hovered():
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.05))
		var f := Visual.fonte_rotulo()
		draw_string(f, Vector2(36.0, size.y * 0.5 + 14.0), rotulo, HORIZONTAL_ALIGNMENT_LEFT, size.x - 40.0, 36,
			Color(0.043, 0.09, 0.161) if ativo else Color(0.97, 0.98, 1.0))
