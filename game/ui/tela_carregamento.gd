extends Control
## D-222: tela de carregamento ao apertar Jogar.
##
## Cobre o primeiro quadro da partida (é nele que o celular prepara as mãos,
## a carretilha e a câmera pelos olhos — era o "travadinha" ao entrar). Mostra
## uma imagem do próprio jogo (capturada do jogo, sem a interface), uma dica e
## uma barra de carregamento que segue as etapas reais (livre.gd chama
## etapa()). Sem imagem (ainda baixando na web), usa um céu desenhado.

const Visual := preload("res://game/ui/visual.gd")
const Logo := preload("res://game/ui/logo.gd")

const PASTA := "extras/telas/"
const IMAGENS := ["tela_1.jpg", "tela_2.jpg", "tela_3.jpg", "tela_4.jpg", "tela_5.jpg"]
const TEMPO_MINIMO := 2.4   ## dá tempo de ler a dica
const SUMIR := 0.45

## Entre *asteriscos* fica em amarelo (como nas imagens de referência).
const DICAS := [
	"Deslize para cima para *mandar linha* e para baixo para puxar.",
	"Use o *tenteio* (um toque) para mudar a direção da sua pipa.",
	"Dois toques *viram* a pipa para o outro lado.",
	"Segure o dedo por 1 segundo para dar um *puxão* forte.",
	"Pipa avoada passando baixo? Pegue pela *rabiola*!",
	"Amarre uma *avoada* na sua linha e enrole até a carretilha.",
	"Linha ruim? *Arrebentar linha* (dois toques) solta a sua pipa.",
	"No lobby você troca o *mapa*, a hora do dia e os gráficos.",
	"A *música* do lobby tem volume próprio nas Configurações.",
	"Rabiola comprida deixa a pipa mais *firme* no vento.",
	"Use o *vento* a seu favor: fique de olho na seta no canto da tela.",
	"Aqui a briga é só no jogo: solte pipa *longe da rede elétrica*.",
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
var _degrade: GradientTexture2D
var _logo_desenhado: Control
var _coroa: Control
## O nome PIPA BRASIL com a coroa, recortado da imagem do Lucas (feita por
## ele com IA). Sem ele (ainda baixando na web), vale o nome desenhado.
var logo_textura: Texture2D:
	set(t):
		logo_textura = t
		if _logo_desenhado != null:
			_logo_desenhado.visible = t == null
			_coroa.visible = t == null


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
	# o mesmo nome do lobby (PIPA branca, BRASIL amarela, a pipa e o slogan)
	var logo: Control = Logo.new()
	_logo_desenhado = logo
	logo.position = Vector2(20.0, 8.0)
	add_child(logo)
	# a coroa em cima do P (na frente do nome)
	var coroa := Control.new()
	coroa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coroa.position = Vector2(92.0, 30.0)
	coroa.rotation = -0.35
	coroa.draw.connect(func() -> void:
		Visual.icone(coroa, "coroa", Vector2.ZERO, 34.0, Color(0.03, 0.06, 0.16))
		Visual.icone(coroa, "coroa", Vector2(0.0, -2.0), 30.0))
	add_child(coroa)
	_coroa = coroa
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.01, 0.05, 0.0))
	g.set_color(1, Color(0.02, 0.01, 0.05, 0.6))
	_degrade = GradientTexture2D.new()
	_degrade.gradient = g
	_degrade.width = 4
	_degrade.height = 64
	_degrade.fill_from = Vector2(0.0, 0.0)
	_degrade.fill_to = Vector2(0.0, 1.0)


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
			var c := Color(0.25, 0.2, 0.55).lerp(Color(1.0, 0.55, 0.25), a)
			draw_rect(Rect2(0.0, tela.y * a, tela.x, tela.y / n + 1.0), c)
	# um véu quente de fim de tarde por cima, e escurecido embaixo
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.45, 0.2, 0.35, 0.12))
	var faixa := 220.0
	draw_texture_rect(_degrade, Rect2(0.0, tela.y - faixa, tela.x, faixa), false)
	# pinceladas verde, amarela e azul atrás do nome (o Logo é um filho)
	if logo_textura != null:
		var lt := logo_textura.get_size()
		var lw := 540.0
		draw_texture_rect(logo_textura, Rect2(Vector2(22.0, 10.0), Vector2(lw, lw * lt.y / lt.x)), false)
		var slogan := "Solte, combata, apare, viva essa emoção!"
		var fs := Visual.fonte(800)
		draw_set_transform(Vector2(70.0, 318.0), -0.05, Vector2.ONE)
		draw_string_outline(fs, Vector2.ZERO, slogan, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 10, Color(0.02, 0.02, 0.05))
		draw_string(fs, Vector2.ZERO, slogan, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Visual.BRANCO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_pinceladas()
	_resto(tela)


func _pinceladas() -> void:
	Visual.pincel(self, Vector2(285.0, 112.0), Vector2(400.0, 66.0), Color(0.1, 0.62, 0.22, 0.9), 21)
	Visual.pincel(self, Vector2(300.0, 150.0), Vector2(390.0, 58.0), Color(1.0, 0.82, 0.12, 0.85), 22)
	Visual.pincel(self, Vector2(285.0, 186.0), Vector2(370.0, 54.0), Color(0.12, 0.3, 0.8, 0.9), 23)


func _resto(tela: Vector2) -> void:
	# dica no meio, numa pílula escura, com a lâmpada
	var f := Visual.fonte(650)
	var fb := Visual.fonte(800)
	var tam_t := 21
	var partes := dica.split("*")
	var larg := Visual.largura("Dica: ", tam_t, 800)
	for k in partes.size():
		larg += Visual.largura(partes[k], tam_t, 650)
	var cy := tela.y - 112.0
	var pill := Rect2(tela.x * 0.5 - larg * 0.5 - 52.0, cy - 22.0, larg + 80.0, 44.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.06, 0.62)
	sb.set_corner_radius_all(22)
	sb.anti_aliasing = true
	draw_style_box(sb, pill)
	_lampada(Vector2(pill.position.x + 30.0, cy))
	var x := pill.position.x + 54.0
	var base := cy + 7.0
	draw_string(fb, Vector2(x, base), "Dica: ", HORIZONTAL_ALIGNMENT_LEFT, -1, tam_t, Visual.BRANCO)
	x += Visual.largura("Dica: ", tam_t, 800)
	for k in partes.size():
		var cor := Visual.AMARELO if k % 2 == 1 else Visual.BRANCO
		draw_string(f, Vector2(x, base), partes[k], HORIZONTAL_ALIGNMENT_LEFT, -1, tam_t, cor)
		x += Visual.largura(partes[k], tam_t, 650)
	# barra de carregamento: cápsula larga no meio, amarela brilhando
	var bl := minf(tela.x * 0.62, 1100.0)
	var barra := Rect2(tela.x * 0.5 - bl * 0.5, tela.y - 70.0, bl, 22.0)
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(0.03, 0.03, 0.06, 0.75)
	trilho.set_corner_radius_all(11)
	trilho.set_border_width_all(2)
	trilho.border_color = Color(1, 1, 1, 0.22)
	trilho.anti_aliasing = true
	draw_style_box(trilho, barra.grow(3.0))
	if mostrado > 0.01:
		var cheio := Rect2(barra.position, Vector2(maxf(barra.size.x * mostrado, 22.0), barra.size.y))
		var brilho := StyleBoxFlat.new()
		brilho.bg_color = Color(1.0, 0.75, 0.1, 0.25)
		brilho.set_corner_radius_all(16)
		brilho.anti_aliasing = true
		draw_style_box(brilho, cheio.grow(5.0))
		var enche := StyleBoxFlat.new()
		enche.bg_color = Color(1.0, 0.8, 0.08)
		enche.set_corner_radius_all(11)
		enche.anti_aliasing = true
		draw_style_box(enche, cheio)
		var luz := StyleBoxFlat.new()
		luz.bg_color = Color(1.0, 0.95, 0.6, 0.55)
		luz.set_corner_radius_all(4)
		draw_style_box(luz, Rect2(cheio.position + Vector2(10.0, 4.0), Vector2(maxf(cheio.size.x - 20.0, 2.0), 4.0)))
	# embaixo, à direita: a etapa e a porcentagem
	var pct := "%d%%" % int(round(mostrado * 100.0))
	var lp := Visual.largura(pct, 30, 800)
	Visual.texto(self, Vector2(barra.end.x - lp, tela.y - 18.0), pct, 30, Visual.AMARELO, 800, 6)
	var le := Visual.largura(texto_etapa, 18, 650)
	Visual.texto(self, Vector2(barra.end.x - lp - 14.0 - le, tela.y - 22.0), texto_etapa, 18, Visual.BRANCO, 650, 5)


func _lampada(c: Vector2) -> void:
	var amarelo := Color(1.0, 0.82, 0.15)
	for k in 7:
		var a := -PI + PI * float(k) / 6.0
		draw_line(c + Vector2(cos(a), sin(a)) * 15.0 + Vector2(0, -3), c + Vector2(cos(a), sin(a)) * 19.0 + Vector2(0, -3), amarelo, 2.0, true)
	draw_arc(c + Vector2(0, -3), 9.0, 0.0, TAU, 24, amarelo, 2.5, true)
	draw_line(c + Vector2(-4, 8), c + Vector2(4, 8), amarelo, 2.5)
	draw_line(c + Vector2(-3, 12), c + Vector2(3, 12), amarelo, 2.5)
