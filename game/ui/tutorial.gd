extends Control
## D-325: o tutorial da primeira vez. Um cartão em cima, no meio da tela, com
## um passo de cada vez: colocar no alto, dar linha, puxar, tentear, relô,
## aparar e guardar. Os passos de fazer avançam sozinhos quando você faz
## (lido do estado do jogo); os de explicar têm ENTENDI. PULAR encerra.
## Feito uma vez, não aparece mais (preferência "tutorial"; em Ajustes > Jogo
## dá para ver de novo).
##
## O dono (livre.gd) chama `passo(delta)` a cada quadro na partida e
## `evento(nome)` no corte e na aparada; quando termina chama
## host._definir("tutorial", true).

const E := preload("res://game/ui/estilo_liso.gd")

const PASSOS := [
	{"id": "alto", "titulo": "COLOCAR NO ALTO", "texto": "Toque em COLOCAR NO ALTO: o pipeiro amarra a linha, ergue a pipa e solta no vento."},
	{"id": "linha", "titulo": "DAR LINHA", "texto": "Deslize o dedo para CIMA na tela: você dá linha e a pipa sobe e vai mais longe."},
	{"id": "puxar", "titulo": "PUXAR", "texto": "Segure PUXAR: a pipa corre para onde o bico aponta. Soltou, ela para e vira."},
	{"id": "tenteio", "titulo": "TENTEIO", "texto": "Toque na tela: a pipa dá uma cabeçada (tenteio). Dois toques seguidos: ela vira."},
	{"id": "relo", "titulo": "RELÔ", "texto": "Encoste a sua linha na de outra pipa e puxe ou dê linha: a linha que corre pelo encontro corta. Estique antes de cruzar: linha frouxa não corta.", "entendi": true},
	{"id": "aparar", "titulo": "APARAR", "texto": "Pipa cortada (avoada) cai com a linha. Passe a sua linha nela para aparar: ela vem para o seu estoque.", "entendi": true},
	{"id": "guardar", "titulo": "GUARDAR", "texto": "Enrole toda a linha (deslize para BAIXO ou segure ENROLAR): a pipa vem para a mão e vai para a mochila.", "entendi": true},
	{"id": "fim", "titulo": "BOA PIPA!", "texto": "É isso. Corte, apare e junte pipas. As missões do dia dão Kcoins para a Loja.", "entendi": true},
]

var host: Object
var indice := 0
var _t := 0.0          ## tempo no passo
var _acum := 0.0       ## tempo fazendo a ação (puxar)
var _linha_ini := -1.0
var _cartao: Panel
var _num: Label
var _titulo: Label
var _texto: Label
var _entendi: Button
var _pular: Button
var terminou := false


func _init(p_host: Object = null) -> void:
	host = p_host
	name = "Tutorial"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_cartao = Panel.new()
	_cartao.name = "Cartao"
	_cartao.add_theme_stylebox_override("panel", E.caixa(Color(E.FUNDO, 0.93), E.RAIO, E.ACENTO, 3))
	_cartao.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cartao)
	_num = E.rotulo("1/8", 18, E.ACENTO, true)
	_num.position = Vector2(20, 12)
	_cartao.add_child(_num)
	_titulo = E.rotulo("", 30, E.BRANCO, true)
	_titulo.position = Vector2(76, 6)
	_cartao.add_child(_titulo)
	_texto = E.rotulo("", 20, E.CINZA, false, 500)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.position = Vector2(20, 50)
	_cartao.add_child(_texto)
	_entendi = E.botao("ENTENDI", true, 20, 46.0)
	_entendi.name = "Entendi"
	_entendi.pressed.connect(avancar)
	_cartao.add_child(_entendi)
	_pular = E.botao("PULAR", false, 16, 40.0)
	_pular.name = "Pular"
	_pular.pressed.connect(encerrar)
	_cartao.add_child(_pular)
	resized.connect(_posicionar)
	_mostrar()


func _posicionar() -> void:
	var tela := get_viewport_rect().size
	var w := minf(tela.x - 80.0, 640.0)
	_texto.size = Vector2(w - 40.0, 0)
	_texto.custom_minimum_size = Vector2(w - 40.0, 0)
	var alto_texto := maxf(_texto.get_minimum_size().y, 28.0)
	var h := 50.0 + alto_texto + 64.0
	_cartao.size = Vector2(w, h)
	_cartao.position = Vector2((tela.x - w) * 0.5, 96.0)
	_entendi.size = Vector2(150, 46)
	_entendi.position = Vector2(w - 150.0 - 18.0, h - 46.0 - 12.0)
	_pular.size = Vector2(110, 40)
	_pular.position = Vector2(18, h - 40.0 - 14.0)
	_titulo.size = Vector2(w - 96.0, 40)


func _mostrar() -> void:
	if _cartao == null:
		return
	var p: Dictionary = PASSOS[indice]
	_num.text = "%d/%d" % [indice + 1, PASSOS.size()]
	_titulo.text = String(p["titulo"])
	_texto.text = String(p["texto"])
	_entendi.visible = bool(p.get("entendi", false))
	_entendi.text = "JOGAR!" if String(p["id"]) == "fim" else "ENTENDI"
	_pular.visible = String(p["id"]) != "fim"
	_t = 0.0
	_acum = 0.0
	_linha_ini = -1.0
	_posicionar()


func avancar() -> void:
	indice += 1
	if indice >= PASSOS.size():
		encerrar()
		return
	_mostrar()


func encerrar() -> void:
	terminou = true
	visible = false
	if host != null:
		host.call("_definir", "tutorial", true)
	queue_free()


## No corte e na aparada (o dono chama).
func evento(nome: String) -> void:
	if terminou:
		return
	var id := String(PASSOS[indice]["id"])
	if (nome == "corte" and id == "relo") or (nome == "aparada" and id == "aparar"):
		avancar()


func passo(delta: float, pode_mostrar: bool) -> void:
	if terminou:
		return
	if _cartao != null and absf(_cartao.position.x + _cartao.size.x * 0.5 - get_viewport_rect().size.x * 0.5) > 2.0:
		_posicionar()
	visible = pode_mostrar
	if not pode_mostrar:
		return
	_t += delta
	var modo: Object = host.get("modo")
	var eu: Flyer = modo.call("you") if modo != null else null
	var voando := eu != null and not eu.cut and not bool(modo.get("you_on_hand"))
	match String(PASSOS[indice]["id"]):
		"alto":
			if voando and eu.line != null and eu.line.rest_total() > 8.0:
				avancar()
		"linha":
			if voando and eu.line != null:
				var l := eu.line.rest_total()
				if _linha_ini < 0.0:
					_linha_ini = l
				if l > _linha_ini + 15.0 or l > 60.0:
					avancar()
		"puxar":
			if voando and (eu.input.haul_speed > 0.1 or eu.input.pull > 0.05):
				_acum += delta
			if _acum > 1.2:
				avancar()
		"tenteio":
			if voando and eu.pilot != null and eu.pilot.is_desbicando(modo.world.time):
				avancar()
			elif _t > 25.0:
				avancar()   # sem tentear em 25 s: segue (não trava o jogo)
		"relo":
			if voando and _t > 1.0:
				for e in modo.world.combat.engagements:
					if (e as Dictionary).get("a") == eu or (e as Dictionary).get("b") == eu:
						_acum += delta
						break
				if _acum > 2.0:
					avancar()
		"guardar":
			if bool(host.call("_guardar_ativo")):
				avancar()
