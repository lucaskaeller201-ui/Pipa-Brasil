class_name Lote2D
extends RefCounted
## D-164: junta muitos desenhos 2D simples (polígonos convexos, linhas,
## círculos) num só lote de triângulos. No navegador cada draw_line /
## draw_colored_polygon virava um desenho separado: o mini mapa sozinho fazia
## ~800 desenhos por quadro e derrubava o FPS no iPhone.

var pts := PackedVector2Array()
var cores := PackedColorArray()
var idx := PackedInt32Array()


func limpar() -> void:
	pts.clear()
	cores.clear()
	idx.clear()


## Polígono convexo (em leque).
func poligono(pol: PackedVector2Array, cor: Color) -> void:
	var n := pol.size()
	if n < 3:
		return
	var b := pts.size()
	for p in pol:
		pts.append(p)
		cores.append(cor)
	for k in range(1, n - 1):
		idx.append(b)
		idx.append(b + k)
		idx.append(b + k + 1)


func linha(a: Vector2, c: Vector2, cor: Color, largura: float) -> void:
	var d := c - a
	if d.length_squared() < 1e-8:
		return
	var l := Vector2(-d.y, d.x).normalized() * (largura * 0.5)
	poligono(PackedVector2Array([a + l, c + l, c - l, a - l]), cor)


## Contorno fechado (cada lado é uma linha).
func contorno(pol: PackedVector2Array, cor: Color, largura: float) -> void:
	for k in pol.size():
		linha(pol[k], pol[(k + 1) % pol.size()], cor, largura)


func circulo(centro: Vector2, raio: float, cor: Color, lados := 16) -> void:
	var pol := PackedVector2Array()
	for k in lados:
		pol.append(centro + Vector2.from_angle(TAU * k / lados) * raio)
	poligono(pol, cor)


## Desenha tudo num desenho só (na ordem em que foi juntado) e esvazia.
func desenhar(ci: CanvasItem) -> void:
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cores)
	limpar()
