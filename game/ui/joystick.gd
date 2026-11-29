extends Control
## D-118: joystick que aparece onde o dedo toca, no lado esquerdo da tela.
## Arrastar move; quanto mais longe do centro, mais rápido (caminhada lenta,
## rápida e corrida, sem degraus). Soltar: some e o pipeiro para.

const RAIO := 70.0            ## raio do anel (pixels da tela de 1280×720)
const ZONA := 0.4             ## fração da largura da tela que é do joystick

var ativo := false
var dedo := -1
var centro := Vector2.ZERO
var ponta := Vector2.ZERO
var _alfa := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Este toque é do joystick? (começou na zona da esquerda)
func na_zona(p: Vector2) -> bool:
	return p.x < get_viewport_rect().size.x * ZONA


func comecar(indice: int, p: Vector2) -> void:
	ativo = true
	dedo = indice
	centro = p
	ponta = p
	queue_redraw()


func arrastar(indice: int, p: Vector2) -> void:
	if indice != dedo:
		return
	var d := p - centro
	if d.length() > RAIO:
		d = d.normalized() * RAIO
	ponta = centro + d
	queue_redraw()


func soltar(indice: int) -> void:
	if indice != dedo:
		return
	ativo = false
	dedo = -1
	ponta = centro
	queue_redraw()


## (x, y) da tela, de -1 a 1; comprimento = força (0..1). y negativo = para cima.
func valor() -> Vector2:
	if not ativo:
		return Vector2.ZERO
	return (ponta - centro) / RAIO


func _process(delta: float) -> void:
	var antes := _alfa
	_alfa = move_toward(_alfa, 1.0 if ativo else 0.0, delta * 8.0)
	if _alfa != antes:
		queue_redraw()


func _draw() -> void:
	if _alfa <= 0.0:
		return
	var f := valor().length()
	var anel := Color(1, 1, 1, 0.22 * _alfa)
	var fundo := Color(0.05, 0.1, 0.2, 0.28 * _alfa)
	draw_circle(centro, RAIO, fundo)
	draw_arc(centro, RAIO, 0.0, TAU, 48, anel, 2.5, true)
	# marca da corrida (borda de fora acende quando passa de 55%)
	if f > 0.55:
		draw_arc(centro, RAIO - 4.0, 0.0, TAU, 48, Color(0.35, 0.85, 1.0, (f - 0.55) / 0.45 * 0.8 * _alfa), 4.0, true)
	draw_circle(ponta, 30.0, Color(1, 1, 1, 0.55 * _alfa))
	draw_arc(ponta, 30.0, 0.0, TAU, 32, Color(1, 1, 1, 0.8 * _alfa), 2.0, true)
