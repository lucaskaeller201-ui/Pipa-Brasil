extends Control
## Desenho 2D de uma pipa do catálogo (D-064): formato pelas medidas do
## pipeiro, estampa e varetas. Usado nas telas de escolha.

const Estilos := preload("res://game/views/estilos_pipa.gd")

var estilo: Dictionary = {}:
	set(v):
		estilo = v
		# D-203: a miniatura da estampa carregada aqui (carregada dentro do
		# _draw ela saía branca no primeiro desenho)
		var arq := Estilos.estampa(v).replace("res://assets/pipas/", "res://assets/pipas/miniaturas/") if not v.is_empty() else ""
		_tex = load(arq) if arq != "" and ResourceLoader.exists(arq) else null
		queue_redraw()
var _tex: Texture2D = null


func _draw() -> void:
	if estilo.is_empty():
		return
	# D-164: tudo num lote de triângulos (eram ~300 desenhos por miniatura; a
	# tela de escolha tem 113 delas)
	var lote := Lote2D.new()
	var m: Array = estilo["m"]
	# D-162: o contorno vem do perfil (pipas comuns, raquete, balão)
	var pf := Estilos.perfil(estilo)
	var largura := 0.0
	for q in pf:
		largura = maxf(largura, q.y * 2.0)
	var area := size
	var escala := minf((area.y - 10.0) / float(m[0]), (area.x - 10.0) / maxf(largura, 1.0))
	var cx := area.x * 0.5
	var y0 := (area.y - float(m[0]) * escala) * 0.5
	var tb := float(m[3]) / float(m[0])
	var tc := (float(m[3]) + float(m[4])) / float(m[0])
	var meia := largura * 0.5
	var inicio := 1 if Estilos.aberto(estilo) else 0
	# D-203: estampa em imagem: a miniatura já recortada no formato do papel
	# (assets/pipas/miniaturas), esticada sobre o papel
	var tex := _tex
	if tex != null:
		var y_papel: float = pf[inicio].x
		draw_texture_rect(tex, Rect2(cx - meia * escala, y0 + y_papel * escala, 2.0 * meia * escala, (float(m[0]) - y_papel) * escala), false)
	for fx in range(inicio, pf.size() - 1):
		var y_a := pf[fx].x
		var y_b := pf[fx + 1].x
		if y_b - y_a < 0.01 or (pf[fx].y < 0.001 and pf[fx + 1].y < 0.001):
			continue
		var nf := 8 if pf.size() <= 4 else 2
		for j in nf:
			var ya := lerpf(y_a, y_b, j / float(nf))
			var yb := lerpf(y_a, y_b, (j + 1) / float(nf))
			var wa := lerpf(pf[fx].y, pf[fx + 1].y, j / float(nf))
			var wb := lerpf(pf[fx].y, pf[fx + 1].y, (j + 1) / float(nf))
			for i in 14:
				var u0 := lerpf(-1.0, 1.0, i / 14.0)
				var u1 := lerpf(-1.0, 1.0, (i + 1) / 14.0)
				var cxm := (u0 + u1) * 0.25 * (wa + wb)
				var cor := Estilos.cor(estilo, cxm / maxf(meia, 0.01), (ya + yb) * 0.5 / float(m[0]), tb, tc)
				if Estilos.material(estilo) == "transparente":
					cor.a = 0.6
				var pts := PackedVector2Array([
					Vector2(cx + u0 * wa * escala, y0 + ya * escala), Vector2(cx + u1 * wa * escala, y0 + ya * escala),
					Vector2(cx + u1 * wb * escala, y0 + yb * escala), Vector2(cx + u0 * wb * escala, y0 + yb * escala)])
				if wa < 0.001:
					pts = PackedVector2Array([pts[0], pts[2], pts[3]])
				elif wb < 0.001:
					pts = PackedVector2Array([pts[0], pts[1], pts[2]])
				if tex == null:
					lote.poligono(pts, cor)
	var topo := Vector2(cx, y0)
	var marrom := Color(0.35, 0.22, 0.1, 0.8)
	if Estilos.aberto(estilo):
		var ys1: float = y0 + pf[1].x * escala
		var ws1: float = pf[1].y * escala
		lote.linha(topo, Vector2(cx - ws1, ys1), Color(0.95, 0.95, 0.95), 1.5)
		lote.linha(topo, Vector2(cx + ws1, ys1), Color(0.95, 0.95, 0.95), 1.5)
	lote.linha(topo, Vector2(cx, y0 + float(m[0]) * escala), marrom, 1.5)
	if Estilos.tem_aro(estilo):
		# o aro de fibra e a vareta atravessada no meio
		for k in pf.size() - 1:
			for lado in [-1.0, 1.0]:
				lote.linha(Vector2(cx + lado * pf[k].y * escala, y0 + pf[k].x * escala), Vector2(cx + lado * pf[k + 1].y * escala, y0 + pf[k + 1].x * escala), marrom, 1.5)
		var yv: float = y0 + float(m[3]) * escala
		var wv := float(m[1]) * 0.5 * escala
		lote.linha(Vector2(cx - wv, yv), Vector2(cx + wv, yv), marrom, 1.5)
	else:
		for k in [1, 2]:
			var y: float = y0 + pf[k].x * escala
			lote.linha(Vector2(cx - pf[k].y * escala, y), Vector2(cx + pf[k].y * escala, y), marrom, 1.5)
	lote.desenhar(self)
