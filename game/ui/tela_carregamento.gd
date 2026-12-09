extends Control
## D-222: tela de carregamento ao apertar Jogar.
##
## Cobre o primeiro quadro da partida (é nele que o celular prepara as mãos,
## a carretilha e a câmera pelos olhos — era o "travadinha" ao entrar). Mostra
## uma imagem do próprio jogo (capturada do jogo, sem a interface), uma dica e
## uma barra de carregamento que segue as etapas reais (livre.gd chama
## etapa()). Sem imagem (ainda baixando na web), usa um céu desenhado.

const Visual := preload("res://game/ui/visual.gd")

const PASTA := "extras/telas/"
const IMAGENS := ["tela_1.jpg", "tela_2.jpg", "tela_3.jpg", "tela_4.jpg"]
const TEMPO_MINIMO := 2.4   ## dá tempo de ler a dica
const SUMIR := 0.45

const DICAS := [
	"Deslize para cima para mandar linha e para baixo para puxar.",
	"Um toque dá um tenteio; dois toques viram a pipa.",
	"Segure o dedo por 1 segundo para dar um puxão forte.",
	"Pipa avoada passando baixo? Corra e pegue pela rabiola!",
	"Amarre uma avoada na sua linha e enrole até a carretilha.",
	"Linha ruim? \"Arrebentar linha\" (dois toques) solta a sua pipa.",
	"No lobby você troca o mapa, a hora do dia e os gráficos.",
	"A música do lobby tem volume próprio nas Configurações.",
	"Rabiola comprida deixa a pipa mais firme no vento.",
	"Fique de olho na seta do vento no canto da tela.",
	"Céu cheio de pipa é dia bom na laje.",
	"Aqui a briga é só no jogo: brinque com segurança e longe da rede elétrica.",
]

var textura: Texture2D
var dica := ""
var texto_etapa := "Subindo na laje..."
var alvo := 0.0          ## progresso real (0..1), vem das etapas
var mostrado := 0.0      ## o que a barra mostra (anda suave até o alvo)
var _t := 0.0
var _terminou := false
var _sumindo := -1.0
var _zoom_dir := 1.0


static func sortear_dica(rng: RandomNumberGenerator) -> String:
	return String(DICAS[rng.randi_range(0, DICAS.size() - 1)])


func _init() -> void:
	name = "TelaCarregamento"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # nada passa para o jogo enquanto carrega
	process_mode = Node.PROCESS_MODE_ALWAYS
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	dica = sortear_dica(rng)
	_zoom_dir = 1.0 if rng.randf() < 0.5 else -1.0


func etapa(fracao: float, texto: String) -> void:
	alvo = maxf(alvo, clampf(fracao, 0.0, 1.0))
	texto_etapa = texto


func terminar() -> void:
	etapa(1.0, "Pronto! Bora soltar pipa!")
	_terminou = true


func pronto_para_sumir() -> bool:
	return _terminou and mostrado >= 0.999 and _t >= TEMPO_MINIMO


func _process(delta: float) -> void:
	_t += delta
	# a barra anda suave, mas nunca passa do que já carregou de verdade
	mostrado = move_toward(mostrado, alvo, delta * 1.1)
	if _sumindo < 0.0 and pronto_para_sumir():
		_sumindo = 0.0
	if _sumindo >= 0.0:
		_sumindo += delta
		modulate.a = clampf(1.0 - _sumindo / SUMIR, 0.0, 1.0)
		if _sumindo >= SUMIR:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var tela := size
	# fundo: a imagem do jogo cobrindo a tela, com um zoom lento
	if textura != null:
		var ts := textura.get_size()
		var esc := maxf(tela.x / ts.x, tela.y / ts.y) * (1.04 + 0.03 * sin(_t * 0.25) * _zoom_dir)
		var tam := ts * esc
		var pos := (tela - tam) * 0.5 + Vector2(sin(_t * 0.2) * 8.0 * _zoom_dir, 0.0)
		draw_texture_rect(textura, Rect2(pos, tam), false)
	else:
		var n := 24
		for i in n:
			var a := float(i) / n
			var c := Color(0.18, 0.45, 0.85).lerp(Color(1.0, 0.68, 0.38), a)
			draw_rect(Rect2(0.0, tela.y * a, tela.x, tela.y / n + 1.0), c)
	# escurece embaixo para o texto aparecer
	var faixa := 230.0
	for i in 20:
		var a := float(i) / 20.0
		draw_rect(Rect2(0.0, tela.y - faixa + faixa * a, tela.x, faixa / 20.0 + 1.0), Color(0.01, 0.02, 0.06, 0.15 + 0.6 * a))
	# dica
	var margem := 48.0
	var largura := tela.x - margem * 2.0
	var f := Visual.fonte(700)
	Visual.texto(self, Vector2(margem, tela.y - 150.0), "DICA", 18, Visual.AMARELO, 800, 5)
	draw_string_outline(f, Vector2(margem, tela.y - 116.0), dica, HORIZONTAL_ALIGNMENT_LEFT, largura, 26, 6, Color(0, 0, 0, 0.8))
	draw_string(f, Vector2(margem, tela.y - 116.0), dica, HORIZONTAL_ALIGNMENT_LEFT, largura, 26, Visual.BRANCO)
	# barra de carregamento (cápsula) e a etapa atual
	var barra := Rect2(margem, tela.y - 74.0, largura, 18.0)
	draw_rect(barra.grow(3.0), Color(0, 0, 0, 0.55))
	draw_rect(barra, Color(1, 1, 1, 0.14))
	var cheio := Rect2(barra.position, Vector2(barra.size.x * mostrado, barra.size.y))
	draw_rect(cheio, Visual.AMARELO)
	draw_rect(Rect2(cheio.position, Vector2(cheio.size.x, 5.0)), Color(1, 1, 1, 0.35))
	# a pipinha correndo na ponta da barra
	var p := Vector2(cheio.end.x, barra.position.y - 16.0 + sin(_t * 5.0) * 3.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -14), p + Vector2(11, -2), p + Vector2(0, 14), p + Vector2(-11, -2)]), Color(0.95, 0.2, 0.15))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -14), p + Vector2(11, -2), p + Vector2(0, -2)]), Visual.AMARELO)
	Visual.texto(self, Vector2(margem, tela.y - 26.0), texto_etapa, 18, Visual.BRANCO, 600, 5)
	var pct := "%d%%" % int(round(mostrado * 100.0))
	Visual.texto(self, Vector2(barra.end.x - Visual.largura(pct, 18, 800), tela.y - 26.0), pct, 18, Visual.AMARELO, 800, 5)
	# o nome do jogo no alto
	var tf := Visual.fonte_titulo()
	draw_string_outline(tf, Vector2(margem, 86.0), "PIPA BRASIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 54, 14, Color(0.03, 0.06, 0.16))
	draw_string(tf, Vector2(margem, 86.0), "PIPA BRASIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Visual.BRANCO)
