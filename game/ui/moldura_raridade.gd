extends RefCounted
## D-336: a moldura dos cartões da loja e da mochila, uma por raridade. Tudo
## desenhado por código (nada de imagem): o fundo em degradê na cor da
## raridade, a borda, e quanto mais rara, mais enfeite:
##   COMUM: fundo grafite e borda fina.
##   RARA: fundo azul, borda azul e riscos finos em diagonal.
##   ÉPICA: fundo roxo, borda dupla e uma trama de losangos.
##   LENDÁRIA: fundo dourado, raios de sol atrás da pipa, borda dupla, pedras
##     nos cantos e um reflexo que passa de vez em quando.
##   ULTIMATE: fundo vermelho-escuro, raios, chamas no pé do cartão, pedras e
##     o reflexo.
##   ULTRA LENDÁRIA: fundo turquesa, raios, a borda com as cores girando,
##     pedras e o reflexo.
## A fita da raridade (no canto do desenho) leva losangos: 1 na Comum, 6 na
## Ultra Lendária. Leve: só os cartões Lendária para cima se redesenham (o
## reflexo), e só quando estão na tela.

const Economia := preload("res://game/loja/economia.gd")
const RAIO := 18.0
const FUNDO := Color(0.06, 0.065, 0.09)


## Desenha a moldura no cartão `c` (meta "r" = raridade, "estado" = 0 nada,
## 1 marcado, 2 equipado). Ligado ao sinal draw do cartão.
static func desenhar(c: Control) -> void:
	var r := int(c.get_meta("r", 0))
	var estado := int(c.get_meta("estado", 0))
	var cor: Color = Economia.CORES_RARIDADE[r]
	var rect := Rect2(Vector2.ZERO, c.size)
	var forma := _arredondado(rect.grow(-1.0), RAIO)
	# o fundo: a cor da raridade em cima, escurecendo para baixo
	var topo := cor.darkened(0.55) if r > 0 else Color(0.13, 0.14, 0.17)
	if r >= Economia.Raridade.LENDARIA:
		topo = cor.darkened(0.35)
	var cores := PackedColorArray()
	for p in forma:
		var t := clampf(p.y / maxf(1.0, rect.size.y), 0.0, 1.0)
		cores.append(topo.lerp(FUNDO, smoothstep(0.0, 0.85, t)))
	c.draw_polygon(forma, cores)
	var meio := Vector2(rect.size.x * 0.5, 14.0 + 66.0)   # o centro do desenho do item
	var tempo := Time.get_ticks_msec() / 1000.0
	match r:
		Economia.Raridade.RARA:
			_riscos(c, forma, rect, Color(cor.lightened(0.3), 0.07))
		Economia.Raridade.EPICA:
			_losangos(c, forma, rect, Color(cor.lightened(0.35), 0.09))
		_:
			if r >= Economia.Raridade.LENDARIA:
				_raios(c, forma, meio, rect, Color(cor.lightened(0.45), 0.16), tempo * 0.06)
	if r == Economia.Raridade.ULTIMATE:
		_chamas(c, forma, rect, cor, tempo)
	if r >= Economia.Raridade.LENDARIA:
		_reflexo(c, forma, rect, tempo)
	# a borda
	var borda := Color(cor, 0.35) if r == 0 else cor
	var larg := 2.0 if r <= Economia.Raridade.RARA else 3.0
	var contorno := forma.duplicate()
	contorno.append(forma[0])
	if r == Economia.Raridade.ULTRA_LENDARIA:
		# as cores girando em volta
		var cs := PackedColorArray()
		for k in contorno.size():
			var h := fposmod(float(k) / float(contorno.size()) + tempo * 0.12, 1.0)
			cs.append(Color.from_hsv(h, 0.55, 1.0))
		c.draw_polyline_colors(contorno, cs, larg, true)
	else:
		c.draw_polyline(contorno, borda, larg, true)
	if r >= Economia.Raridade.EPICA:
		var dentro := _arredondado(rect.grow(-6.0), RAIO - 5.0)
		dentro.append(dentro[0])
		c.draw_polyline(dentro, Color(cor.lightened(0.4), 0.35), 1.0, true)
	if r >= Economia.Raridade.LENDARIA:
		for canto in [Vector2(10, 10), Vector2(rect.size.x - 10, 10), Vector2(10, rect.size.y - 10), Vector2(rect.size.x - 10, rect.size.y - 10)]:
			_pedra(c, canto, 7.0, cor)
	# o estado: equipado (laranja) ou marcado (turquesa) por fora
	if estado > 0:
		var fora := _arredondado(rect.grow(-0.5), RAIO)
		fora.append(fora[0])
		c.draw_polyline(fora, Color(1.0, 0.55, 0.12) if estado == 2 else Color(0.24, 0.84, 0.78), 4.0, true)


## A fita da raridade no canto do desenho: um losango por nível e o nome.
static func fita(ctrl: Control, f: Font, texto: String, r: int, cor: Color) -> void:
	var tam := 13
	var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var n := r + 1
	var larg := 14.0 + n * 9.0 + 4.0 + w + 14.0
	var a := 22.0
	var x0 := 6.0
	var y0 := 6.0
	# a fita com a ponta cortada em V do lado direito
	var pts := PackedVector2Array([Vector2(x0, y0), Vector2(x0 + larg, y0), Vector2(x0 + larg - 8.0, y0 + a * 0.5), Vector2(x0 + larg, y0 + a), Vector2(x0, y0 + a)])
	var cs := PackedColorArray([cor.lightened(0.25), cor.lightened(0.05), cor, cor.darkened(0.2), cor.darkened(0.1)])
	ctrl.draw_polygon(pts, cs)
	ctrl.draw_line(Vector2(x0, y0 + 1.0), Vector2(x0 + larg - 1.0, y0 + 1.0), Color(1, 1, 1, 0.45), 1.0)
	var escuro := Color(0.05, 0.06, 0.08)
	for k in n:
		var p := Vector2(x0 + 12.0 + k * 9.0, y0 + a * 0.5)
		ctrl.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4), p + Vector2(-4, 0)]), escuro)
	ctrl.draw_string(f, Vector2(x0 + 14.0 + n * 9.0 + 2.0, y0 + 16.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, escuro)


# ------------------------------------------------------------- enfeites

static func _arredondado(r: Rect2, raio: float, seg := 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cantos := [[r.position + Vector2(r.size.x - raio, raio), -PI * 0.5], [r.end - Vector2(raio, raio), 0.0],
		[r.position + Vector2(raio, r.size.y - raio), PI * 0.5], [r.position + Vector2(raio, raio), PI]]
	for cn in cantos:
		for k in seg + 1:
			var ang: float = float(cn[1]) + PI * 0.5 * float(k) / float(seg)
			pts.append((cn[0] as Vector2) + Vector2(cos(ang), sin(ang)) * raio)
	return pts


static func _recortado(c: Control, forma: PackedVector2Array, poli: PackedVector2Array, cor: Color) -> void:
	for q in Geometry2D.intersect_polygons(poli, forma):
		if (q as PackedVector2Array).size() >= 3:
			c.draw_colored_polygon(q, cor)


static func _riscos(c: Control, forma: PackedVector2Array, r: Rect2, cor: Color) -> void:
	var passo := 14.0
	var x := -r.size.y
	while x < r.size.x:
		_recortado(c, forma, PackedVector2Array([Vector2(x, r.size.y), Vector2(x + 2.0, r.size.y), Vector2(x + 2.0 + r.size.y, 0), Vector2(x + r.size.y, 0)]), cor)
		x += passo


static func _losangos(c: Control, forma: PackedVector2Array, r: Rect2, cor: Color) -> void:
	var l := 26.0
	var y := 0.0
	var linha := 0
	while y < r.size.y + l:
		var x := -l + (l * 0.5 if linha % 2 == 1 else 0.0)
		while x < r.size.x + l:
			var p := Vector2(x, y)
			var q := PackedVector2Array([p + Vector2(0, -l * 0.5), p + Vector2(l * 0.5, 0), p + Vector2(0, l * 0.5), p + Vector2(-l * 0.5, 0)])
			var aro := q.duplicate()
			aro.append(q[0])
			if r.has_point(p):
				c.draw_polyline(aro, cor, 1.0, true)
			x += l
		y += l * 0.5
		linha += 1


static func _raios(c: Control, forma: PackedVector2Array, centro: Vector2, r: Rect2, cor: Color, giro: float) -> void:
	var n := 14
	var longe := r.size.length()
	for k in n:
		var a0 := giro + TAU * float(k) / float(n)
		var a1 := a0 + TAU / float(n) * 0.42
		var tri := PackedVector2Array([centro, centro + Vector2(cos(a0), sin(a0)) * longe, centro + Vector2(cos(a1), sin(a1)) * longe])
		_recortado(c, forma, tri, cor)
	# o miolo claro atrás do desenho
	for k in 4:
		c.draw_circle(centro, 70.0 - k * 14.0, Color(cor.lightened(0.3), 0.05))


static func _chamas(c: Control, forma: PackedVector2Array, r: Rect2, cor: Color, t: float) -> void:
	var n := 9
	var w := r.size.x / float(n)
	for k in n:
		var x := w * float(k)
		var h := 26.0 + 18.0 * (0.5 + 0.5 * sin(t * 2.0 + k * 1.7))
		var pts := PackedVector2Array([Vector2(x - 4.0, r.size.y), Vector2(x + w * 0.5, r.size.y - h), Vector2(x + w + 4.0, r.size.y)])
		_recortado(c, forma, pts, Color(cor.lerp(Color(1.0, 0.6, 0.15), 0.35), 0.22))


static func _reflexo(c: Control, forma: PackedVector2Array, r: Rect2, t: float) -> void:
	# uma faixa clara em diagonal atravessando o cartão a cada 4 s
	var ciclo := fposmod(t, 4.0) / 1.2
	if ciclo > 1.0:
		return
	var x := lerpf(-r.size.y - 60.0, r.size.x + 60.0, ciclo)
	var faixa := PackedVector2Array([Vector2(x, r.size.y), Vector2(x + 36.0, r.size.y), Vector2(x + 36.0 + r.size.y * 0.6, 0), Vector2(x + r.size.y * 0.6, 0)])
	_recortado(c, forma, faixa, Color(1, 1, 1, 0.09))


static func _pedra(c: Control, p: Vector2, t: float, cor: Color) -> void:
	var q := PackedVector2Array([p + Vector2(0, -t), p + Vector2(t, 0), p + Vector2(0, t), p + Vector2(-t, 0)])
	c.draw_colored_polygon(q, cor.darkened(0.25))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -t * 0.7), p + Vector2(t * 0.7, 0), p, p + Vector2(-t * 0.7, 0)]), cor.lightened(0.35))
	c.draw_circle(p + Vector2(-t * 0.2, -t * 0.35), t * 0.16, Color(1, 1, 1, 0.8))


## Faz o cartão (pai) se redesenhar enquanto está na tela (o reflexo e os
## raios girando devagar), uns 30 quadros por segundo.
class Anima extends Node:
	var _acc := 0.0

	func _process(delta: float) -> void:
		var p := get_parent() as Control
		if p == null or not p.is_visible_in_tree():
			return
		_acc += delta
		if _acc < 1.0 / 30.0:
			return
		_acc = 0.0
		# só se está dentro da tela (a grade rola)
		var vr := p.get_viewport_rect()
		if p.get_global_rect().intersects(vr):
			p.queue_redraw()
