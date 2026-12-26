extends Control
## D-130: carretilha moderna (no lugar do carretel simples de D-064), vista de
## três quartos: lateral de trás, linha enrolada (1, 2 ou 3 cores, em
## voltas), lateral da frente com aro, furos ou raios, catraca dentada e
## manivela conforme o modelo. Desenho vetorial: fica nítido em qualquer
## tamanho e não pesa.
##   0 compacta · 1 catraca esportiva · 2 manivela clássica · 3 titanium · 4 raiada

var cor := Color.WHITE:
	set(v):
		cor = v
		queue_redraw()
var cores: Array = []:
	set(v):
		cores = v
		queue_redraw()
var modelo := 0:
	set(v):
		modelo = v
		queue_redraw()
var grossura := 1.0
var giro := 0.0:      ## gira a lateral (animação leve na prévia)
	set(v):
		giro = v
		queue_redraw()

## D-291: as cores de trás de cada desenho (a frente é a figura da lateral)
const LATERAIS := [
	[Color(0.95, 0.45, 0.1), Color(0.08, 0.06, 0.06)],    # tigre
	[Color(0.4, 0.2, 0.7), Color(0.08, 0.08, 0.2)],       # astronauta
	[Color(0.9, 0.65, 0.15), Color(0.08, 0.07, 0.05)],    # leão rei
	[Color(0.8, 0.1, 0.12), Color(0.08, 0.05, 0.05)],     # dragão
	[Color(0.75, 0.76, 0.78), Color(0.08, 0.08, 0.09)],   # caveira
	[Color(0.92, 0.7, 0.2), Color(0.08, 0.07, 0.05)],     # fênix
	[Color(1.0, 0.78, 0.2), Color(0.08, 0.07, 0.04)],     # D-333: dragão imperial (dourado)
	[Color(0.3, 1.0, 0.86), Color(0.04, 0.08, 0.08)],     # D-333: fênix cósmica (turquesa)
]
const Carretilha3D := preload("res://game/views/carretilha_3d.gd")
static var _texturas := {}


static func _textura(m: int) -> Texture2D:
	if not _texturas.has(m):
		var cam := Carretilha3D.lateral_de(m)
		_texturas[m] = load(cam) if ResourceLoader.exists(cam) else null
	return _texturas[m]


func _elipse(c: Vector2, rx: float, ry: float, n := 40) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


func _draw() -> void:
	var lista: Array = cores if not cores.is_empty() else [cor]
	var lado := minf(size.x, size.y)
	var c := size * 0.5
	var R := lado * 0.4
	var rx := R * 0.42                 # lateral vista de lado (elipse)
	var larg := R * (0.55 + 0.12 * grossura)
	var tras := c + Vector2(larg * 0.5, -R * 0.06)
	var frente := c - Vector2(larg * 0.5, -R * 0.06)
	var pal: Array = LATERAIS[clampi(modelo, 0, LATERAIS.size() - 1)]
	var lat: Color = pal[0]
	var esc: Color = pal[1]
	# sombra no chão
	draw_colored_polygon(_elipse(c + Vector2(0.0, R * 1.08), larg * 0.9 + rx, R * 0.12), Color(0, 0, 0, 0.25))
	# lateral de trás
	draw_colored_polygon(_elipse(tras, rx, R), esc)
	draw_colored_polygon(_elipse(tras, rx * 0.93, R * 0.93), lat.darkened(0.35))
	# linha enrolada (cilindro): voltas em faixas de cor, com brilho em cima
	var rl := R * 0.78
	var corpo := PackedVector2Array([frente + Vector2(0.0, -rl), tras + Vector2(0.0, -rl), tras + Vector2(0.0, rl), frente + Vector2(0.0, rl)])
	draw_colored_polygon(corpo, (lista[0] as Color).darkened(0.1))
	var faixas := 22
	for k in faixas:
		var t0 := float(k) / faixas
		var t1 := float(k + 1) / faixas
		var cc: Color = lista[k % lista.size()]
		var y0 := lerpf(-rl, rl, t0)
		var y1 := lerpf(-rl, rl, t1)
		var luz := 1.0 - absf(lerpf(-1.0, 1.0, (t0 + t1) * 0.5) + 0.35) * 0.45
		draw_colored_polygon(PackedVector2Array([frente + Vector2(0.0, y0), tras + Vector2(0.0, y0), tras + Vector2(0.0, y1), frente + Vector2(0.0, y1)]),
			cc.lerp(Color.BLACK, clampf(0.35 - luz * 0.35, 0.0, 0.35)).lerp(Color.WHITE, clampf(luz - 0.85, 0.0, 0.2)))
		# voltas da linha (traço fino inclinado)
		draw_line(frente + Vector2(0.0, y0), tras + Vector2(0.0, y1), cc.darkened(0.3), 1.0, true)
	# lateral da frente: aro, face, detalhes do modelo
	draw_colored_polygon(_elipse(frente, rx * 1.04, R * 1.04), esc)
	var tex := _textura(modelo)
	if tex != null:
		# D-291: o desenho da lateral (girando junto)
		var pts := _elipse(frente, rx, R, 48)
		var uvs := PackedVector2Array()
		for p in pts:
			var q := Vector2((p.x - frente.x) / rx, (p.y - frente.y) / R).rotated(-giro)
			uvs.append(Vector2(0.5, 0.5) + q * 0.5)
		draw_colored_polygon(pts, Color.WHITE, uvs, tex)
		draw_colored_polygon(_elipse(frente + Vector2(-rx * 0.25, -R * 0.35), rx * 0.35, R * 0.28), Color(1, 1, 1, 0.1))
		if modelo == 2 or modelo == 3:
			var a3 := giro + 0.6
			var ponta3 := frente + Vector2(cos(a3) * rx * 0.75, sin(a3) * R * 0.75)
			draw_line(frente, ponta3, Color(0.7, 0.72, 0.75), maxf(3.0, lado * 0.03), true)
			draw_colored_polygon(_elipse(ponta3 + Vector2(-rx * 0.15, 0.0), rx * 0.16, R * 0.1, 16), Color(0.12, 0.12, 0.13))
		return
	draw_colored_polygon(_elipse(frente, rx, R), lat)
	# brilho do acabamento (metal/verniz)
	draw_colored_polygon(_elipse(frente + Vector2(-rx * 0.25, -R * 0.35), rx * 0.35, R * 0.28), Color(1, 1, 1, 0.18 if modelo != 0 else 0.1))
	match modelo:
		0, 2:
			# furos redondos
			for k in 6:
				var a := TAU * k / 6.0 + giro
				var p := frente + Vector2(cos(a) * rx * 0.58, sin(a) * R * 0.58)
				draw_colored_polygon(_elipse(p, rx * 0.16, R * 0.16, 16), esc.darkened(0.2))
		1:
			# raios esportivos vazados (curvos)
			for k in 5:
				var a := TAU * k / 5.0 + giro
				var pts := PackedVector2Array()
				for q in 6:
					var t := float(q) / 5.0
					var aa := a + t * 0.6
					pts.append(frente + Vector2(cos(aa) * rx * lerpf(0.3, 0.88, t), sin(aa) * R * lerpf(0.3, 0.88, t)))
				for q in range(5, -1, -1):
					var t := float(q) / 5.0
					var aa := a + 0.45 + t * 0.6
					pts.append(frente + Vector2(cos(aa) * rx * lerpf(0.3, 0.88, t), sin(aa) * R * lerpf(0.3, 0.88, t)))
				draw_colored_polygon(pts, esc)
		3:
			# titanium: 8 raios retos e anel usinado
			for k in 8:
				var a := TAU * k / 8.0 + giro
				draw_line(frente + Vector2(cos(a) * rx * 0.25, sin(a) * R * 0.25), frente + Vector2(cos(a) * rx * 0.9, sin(a) * R * 0.9), esc, maxf(2.0, lado * 0.015), true)
			draw_polyline(_elipse(frente, rx * 0.92, R * 0.92) + PackedVector2Array([frente + Vector2(rx * 0.92, 0.0)]), Color(1, 1, 1, 0.35), 1.5, true)
		4:
			# raiada: muitos raios finos de bicicleta
			for k in 16:
				var a := TAU * k / 16.0 + giro
				draw_line(frente + Vector2(cos(a) * rx * 0.22, sin(a) * R * 0.22), frente + Vector2(cos(a + 0.35) * rx * 0.95, sin(a + 0.35) * R * 0.95), Color(0.85, 0.87, 0.9), 1.2, true)
	# catraca dentada (esportiva e titanium)
	if modelo == 1 or modelo == 3:
		var dentes := 14
		var pts2 := PackedVector2Array()
		for k in dentes * 2:
			var a := TAU * k / (dentes * 2) + giro * 2.0
			var r := 0.3 if k % 2 == 0 else 0.24
			pts2.append(frente + Vector2(cos(a) * rx * r, sin(a) * R * r))
		draw_colored_polygon(pts2, Color(0.78, 0.8, 0.83))
		draw_polyline(pts2 + PackedVector2Array([pts2[0]]), Color(0.3, 0.32, 0.35), 1.0, true)
	# cubo central com parafuso
	draw_colored_polygon(_elipse(frente, rx * 0.18, R * 0.18, 20), Color(0.82, 0.84, 0.87))
	draw_colored_polygon(_elipse(frente, rx * 0.08, R * 0.08, 12), Color(0.35, 0.37, 0.4))
	# manivela (clássica e titanium)
	if modelo == 2 or modelo == 3:
		var a2 := giro + 0.6
		var ponta := frente + Vector2(cos(a2) * rx * 0.75, sin(a2) * R * 0.75)
		draw_line(frente, ponta, Color(0.7, 0.72, 0.75), maxf(3.0, lado * 0.03), true)
		draw_colored_polygon(_elipse(ponta + Vector2(-rx * 0.15, 0.0), rx * 0.16, R * 0.1, 16), Color(0.12, 0.12, 0.13))
