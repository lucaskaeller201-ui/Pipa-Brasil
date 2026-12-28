extends Control
## D-345: o COMBO DE CORTES (os cortes seguidos sem avoar). O contador é uma
## pipinha (losango) com o número, no alto da tela. A cada nível ela muda de
## cor e de material e ganha efeitos: neon, vento, aura de raios, reflexo de
## metal, faíscas, anel orbitando, eletricidade, arco-íris, chuva de estrelas
## e coroa de luz. A rabiola dela cresce a cada corte. Avoou: a pipinha quebra
## e cai girando, e o combo zera. Só desenho 2D (leve no celular); redesenha
## só enquanto aparece.

const Visual := preload("res://game/ui/visual.gd")

## [a partir de quantos cortes, título, cor principal]
const NIVEIS := [
	[1, "CORTOU", Color(0.78, 0.83, 0.93)],
	[5, "EMBALADO", Color(0.31, 0.86, 0.96)],
	[10, "IMPARÁVEL", Color(1.0, 0.8, 0.32)],
	[15, "REI DA LAJE", Color(1.0, 0.47, 0.36)],
	[20, "PREDADOR DO CÉU", Color(0.78, 0.6, 1.0)],
	[30, "LENDA DO CÉU", Color(1.0, 1.0, 1.0)],
	[50, "MITO", Color(1.0, 0.93, 0.6)],
]
const R := 38.0               ## px: meia altura do losango
const CAIR_S := 1.6           ## s da queda quando avoa
const TITULO_S := 2.4         ## s que o título do nível aparece
const MAX_PARTICULAS := 70

var n := 0                    ## cortes seguidos
var nivel := -1
var _t := 0.0
var _mostra := 0.0            ## 0..1 aparecendo
var _pulo := 0.0              ## 1 logo depois do corte, vai a 0
var _flash := 0.0             ## clarão do nível novo
var _titulo_ate := -1.0
var _caindo := -1.0           ## s desde que avoou (-1: não está caindo)
var _ondas: Array = []        ## [raio inicial, vida 0..1, cor, largura]
var _parts: Array = []        ## [pos, vel, vida, vida_max, cor, tam, tipo]
var _faiscas_acc := 0.0
var _raios_el: Array = []     ## eletricidade (zigue-zague) em volta
var _raios_t := 0.0
var _rng := RandomNumberGenerator.new()
var _atras: Control
var _frente: Control
var _mat_add := CanvasItemMaterial.new()


static func nivel_de(cortes: int) -> int:
	var k := -1
	for i in NIVEIS.size():
		if cortes >= int(NIVEIS[i][0]):
			k = i
	return k


static func titulo_de(cortes: int) -> String:
	var k := nivel_de(cortes)
	return "" if k < 0 else String(NIVEIS[k][1])


func _ready() -> void:
	_rng.seed = 7
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_atras = Control.new()
	_atras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atras.material = _mat_add
	_atras.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atras.show_behind_parent = true
	add_child(_atras)
	_atras.draw.connect(_desenhar_atras)
	_frente = Control.new()
	_frente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frente.material = _mat_add
	_frente.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frente)
	_frente.draw.connect(_desenhar_frente)
	visible = false


## Mais um corte seguido (`cortes` = a sequência agora).
func cortou(cortes: int) -> void:
	var antes := nivel
	n = maxi(cortes, 1)
	nivel = nivel_de(n)
	_caindo = -1.0
	visible = true
	_pulo = 1.0
	var cor := _cor(0.0)
	_ondas.append([R * 0.9, 0.0, cor, 3.0])
	_estouro(8 + 4 * nivel, cor, 140.0 + 30.0 * nivel)
	if nivel != antes:
		_flash = 1.0
		_titulo_ate = _t + TITULO_S
		_ondas.append([R * 0.6, -0.12, Color(1, 1, 1), 6.0])
		_ondas.append([R * 0.6, -0.25, cor, 4.0])
		_estouro(24 + 6 * nivel, cor, 260.0)


## Avoou: a pipinha quebra e cai girando; o combo zera.
func avoou() -> void:
	if n <= 0 or _caindo >= 0.0:
		return
	_caindo = 0.0
	_titulo_ate = -1.0
	var cor := _cor(0.0)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		_parts.append([_centro(), Vector2(cos(a), sin(a)) * 120.0 + Vector2(0, -60), 1.2, 1.2, cor, 9.0, 2])
	_estouro(18, Color(0.85, 0.85, 0.9), 180.0)


func zerar() -> void:
	n = 0
	nivel = -1
	visible = false
	_parts.clear()
	_ondas.clear()
	_caindo = -1.0


func _centro() -> Vector2:
	return Vector2(size.x * 0.5, R + 10.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_pulo = move_toward(_pulo, 0.0, delta * 3.0)
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	if _caindo >= 0.0:
		_caindo += delta
		_mostra = move_toward(_mostra, 0.0, delta / CAIR_S)
		if _caindo >= CAIR_S:
			zerar()
			return
	else:
		_mostra = move_toward(_mostra, 1.0, delta * 4.0)
	for o in _ondas:
		o[1] = float(o[1]) + delta * 1.4
	_ondas = _ondas.filter(func(o: Array) -> bool: return float(o[1]) < 1.0)
	# partículas contínuas pelo nível
	if _caindo < 0.0 and nivel >= 2:
		_faiscas_acc += delta * (4.0 + 3.0 * nivel)
		while _faiscas_acc >= 1.0:
			_faiscas_acc -= 1.0
			_emitir_continua()
	for p in _parts:
		p[0] = (p[0] as Vector2) + (p[1] as Vector2) * delta
		p[1] = (p[1] as Vector2) * (1.0 - 1.6 * delta) + Vector2(0, 40.0 if int(p[6]) != 1 else -20.0) * delta
		p[2] = float(p[2]) - delta
	_parts = _parts.filter(func(p: Array) -> bool: return float(p[2]) > 0.0)
	if nivel >= 4:
		_raios_t -= delta
		if _raios_t <= 0.0:
			_raios_t = 0.09
			_eletricidade()
	queue_redraw()
	_atras.queue_redraw()
	_frente.queue_redraw()


func _estouro(qtd: int, cor: Color, vel: float) -> void:
	var c := _centro()
	for i in qtd:
		if _parts.size() >= MAX_PARTICULAS:
			return
		var a := _rng.randf() * TAU
		var v := Vector2(cos(a), sin(a)) * vel * _rng.randf_range(0.4, 1.0)
		var vida := _rng.randf_range(0.5, 0.9)
		_parts.append([c, v, vida, vida, cor.lerp(Color(1, 1, 1), _rng.randf() * 0.5), _rng.randf_range(1.5, 3.2), 0])


func _emitir_continua() -> void:
	if _parts.size() >= MAX_PARTICULAS:
		return
	var c := _centro()
	var cor := _cor(_rng.randf())
	if nivel >= 5 and _rng.randf() < 0.45:
		# chuva de estrelas em volta
		var p := c + Vector2(_rng.randf_range(-130, 130), _rng.randf_range(-40, -10))
		_parts.append([p, Vector2(_rng.randf_range(-8, 8), 50.0), 1.4, 1.4, cor, 2.6, 3])
		return
	if nivel >= 3 and _rng.randf() < 0.5:
		# faísca saindo da ponta da rabiola
		var ponta := c + Vector2(_onda_rab(1.0) , R + 14.0 + _comp_rab())
		_parts.append([ponta, Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-30, 30)), 0.6, 0.6, cor, 2.0, 0])
		return
	# brilho dourado subindo dos lados
	var p2 := c + Vector2(_rng.randf_range(-R * 1.1, R * 1.1), _rng.randf_range(-R * 0.3, R * 0.8))
	_parts.append([p2, Vector2(_rng.randf_range(-6, 6), -45.0), 1.0, 1.0, cor, 1.8, 1])


func _eletricidade() -> void:
	_raios_el.clear()
	var c := _centro()
	for k in 2:
		var a := _rng.randf() * TAU
		var pts := PackedVector2Array()
		var r0 := R * 1.25
		for s in 6:
			var aa := a + s * 0.16
			var rr := r0 + _rng.randf_range(-6, 6)
			pts.append(c + Vector2(cos(aa), sin(aa)) * rr)
		_raios_el.append(pts)


## a cor do nível; no arco-íris ela gira com o tempo (`f` desloca o tom)
func _cor(f: float) -> Color:
	if nivel < 0:
		return Color(1, 1, 1)
	if nivel >= 5:
		return Color.from_hsv(fmod(_t * 0.25 + f, 1.0), 0.65, 1.0)
	return NIVEIS[nivel][2]


func _comp_rab() -> float:
	return minf(10.0 + 4.0 * n, 90.0)


func _onda_rab(u: float) -> float:
	return sin(_t * 5.0 - u * 6.0) * (3.0 + 7.0 * u)


## o losango (com o pulo e a queda)
func _losango(c: Vector2, esc: float, giro: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for v in [Vector2(0, -R), Vector2(R * 0.82, 0), Vector2(0, R), Vector2(-R * 0.82, 0)]:
		pts.append(c + (v as Vector2).rotated(giro) * esc)
	return pts


func _pose() -> Array:
	var c := _centro()
	var esc := (1.0 + 0.28 * _pulo * _pulo) * lerpf(0.6, 1.0, _mostra)
	var giro := sin(_t * 1.3) * 0.05
	if _caindo >= 0.0:
		c += Vector2(_caindo * 40.0, 260.0 * _caindo * _caindo)
		giro += _caindo * 5.0
	return [c, esc, giro]


# ---------------- desenho ----------------

func _desenhar_atras() -> void:
	if n <= 0:
		return
	var ps := _pose()
	var c: Vector2 = ps[0]
	var esc: float = ps[1]
	var a := _mostra
	var cor := _cor(0.0)
	# brilho macio atrás
	for k in 2:
		var rr := R * esc * (1.15 + 0.3 * k)
		_atras.draw_circle(c, rr, Color(cor.r, cor.g, cor.b, 0.03 * a * (1.0 + nivel / 6.0)))
	# aura de raios girando (Imparável em diante)
	if nivel >= 2:
		var nr := 10 + 2 * nivel
		for k in nr:
			var ang := TAU * k / nr + _t * 0.4
			var l := R * esc * (2.2 + 0.25 * sin(_t * 3.0 + k))
			var p1 := c + Vector2(cos(ang - 0.06), sin(ang - 0.06)) * R * 0.6 * esc
			var p2 := c + Vector2(cos(ang + 0.06), sin(ang + 0.06)) * R * 0.6 * esc
			var p3 := c + Vector2(cos(ang), sin(ang)) * l
			var ck := _cor(float(k) / nr)
			_atras.draw_colored_polygon(PackedVector2Array([p1, p3, p2]), Color(ck.r, ck.g, ck.b, 0.16 * a))
	# aura dupla tracejada girando ao contrário (Predador em diante)
	if nivel >= 4:
		for s in 2:
			var rr2 := R * esc * (1.55 + 0.25 * s)
			var dir := 1.0 if s == 0 else -1.0
			for k in 12:
				var a0 := TAU * k / 12.0 + _t * 0.9 * dir
				_atras.draw_arc(c, rr2, a0, a0 + 0.3, 6, Color(cor.r, cor.g, cor.b, 0.55 * a), 2.0, true)
	# coroa de luz (Mito)
	if nivel >= 6:
		for k in 5:
			var ang2 := -PI * 0.5 + (k - 2) * 0.32
			var b := c + Vector2(cos(ang2), sin(ang2)) * R * 1.15 * esc
			var t2 := c + Vector2(cos(ang2), sin(ang2)) * R * (1.7 + 0.1 * sin(_t * 4.0 + k)) * esc
			_atras.draw_line(b, t2, Color(1, 0.95, 0.7, 0.8 * a), 3.0, true)
	# vento passando dos lados (Embalado em diante)
	if nivel >= 1:
		for k in 4:
			var f := fmod(_t * 0.9 + k * 0.27, 1.0)
			var y := c.y - R * 0.6 + k * R * 0.4
			var x0 := lerpf(-R * 3.2, R * 3.2, f)
			var al := sin(f * PI) * 0.5 * a
			_atras.draw_line(Vector2(c.x + x0, y), Vector2(c.x + x0 + 26.0, y), Color(cor.r, cor.g, cor.b, al), 1.5, true)


func _draw() -> void:
	if n <= 0:
		return
	var ps := _pose()
	var c: Vector2 = ps[0]
	var esc: float = ps[1]
	var giro: float = ps[2]
	var a := _mostra
	var cor := _cor(0.0)
	# rabiola: fitas balançando, cresce com os cortes
	if _caindo < 0.0 or _caindo < 0.6:
		var comp := _comp_rab() * esc
		var base := c + Vector2(0, R * esc).rotated(giro)
		var pts := PackedVector2Array()
		for s in 13:
			var u := s / 12.0
			pts.append(base + Vector2(_onda_rab(u), u * comp))
		_draw_rabiola(pts, a)
	# o losango: vidro escuro com reflexo
	var los := _losango(c, esc, giro)
	draw_colored_polygon(los, Color(0.07, 0.08, 0.12, 0.88 * a))
	var meio := _losango(c + Vector2(0, -2) * esc, esc * 0.78, giro)
	var fundo := Color(cor.r * 0.25, cor.g * 0.25, cor.b * 0.25, 0.6 * a) if nivel >= 1 else Color(0.2, 0.22, 0.3, 0.6 * a)
	draw_colored_polygon(meio, fundo)
	# metade de cima mais clara (vidro)
	draw_colored_polygon(PackedVector2Array([los[0], los[1], c, los[3]]), Color(1, 1, 1, 0.06 * a))
	# reflexo de metal passando (Imparável em diante)
	if nivel >= 2:
		var f := fmod(_t * 0.45, 1.6) - 0.3
		var faixa := PackedVector2Array([
			c + Vector2(-R * 1.4 + f * R * 2.8, -R * 1.2), c + Vector2(-R * 1.1 + f * R * 2.8, -R * 1.2),
			c + Vector2(-R * 1.9 + f * R * 2.8, R * 1.2), c + Vector2(-R * 2.2 + f * R * 2.8, R * 1.2)])
		var corte := Geometry2D.intersect_polygons(faixa, los)
		for poly in corte:
			draw_colored_polygon(poly, Color(1, 1, 1, 0.32 * a))
	# contorno: fino e claro; do Embalado em diante, neon pulsando
	var fecha := PackedVector2Array(los)
	fecha.append(los[0])
	if nivel >= 5:
		for k in 4:
			draw_line(los[k], los[(k + 1) % 4], Color.from_hsv(fmod(_t * 0.4 + k * 0.25, 1.0), 0.7, 1.0, a), 3.5, true)
	else:
		var lw := 1.5 if nivel <= 0 else 3.0
		draw_polyline(fecha, Color(cor.r, cor.g, cor.b, a), lw, true)
	if nivel >= 1:
		var pulsa := 0.35 + 0.25 * sin(_t * 4.0)
		var fora := _losango(c, esc * 1.12, giro)
		var fecha2 := PackedVector2Array(fora)
		fecha2.append(fora[0])
		draw_polyline(fecha2, Color(cor.r, cor.g, cor.b, pulsa * a), 1.5, true)
	# vareta do meio e o arco (é uma pipinha)
	draw_line(los[0], los[2], Color(1, 1, 1, 0.12 * a), 1.0, true)
	# o número
	var fonte := Visual.fonte(800)
	var txt := str(n)
	var tam := 30 if n < 100 else 24
	var lw2 := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := c + Vector2(-lw2 * 0.5, tam * 0.36)
	draw_string(fonte, pos + Vector2(0, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.5 * a))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, a).lerp(cor, 0.15))
	# o título do nível
	if _titulo_ate > _t and nivel >= 0:
		var resta := _titulo_ate - _t
		var ent := clampf((TITULO_S - resta) / 0.25, 0.0, 1.0)
		var sai := clampf(resta / 0.4, 0.0, 1.0)
		var tit := String(NIVEIS[nivel][1])
		var ft := 20
		var tw := Visual.fonte(800).get_string_size(tit, HORIZONTAL_ALIGNMENT_LEFT, -1, ft).x
		# ao lado da pipinha (embaixo fica a rabiola)
		var x0 := c.x + R * 0.82 * esc + 18.0 + 12.0 * (1.0 - ent)
		var y := c.y + ft * 0.36
		var caixa := Rect2(x0 - 10.0, y - ft + 2.0, tw + 20.0, ft + 10.0)
		draw_rect(caixa, Color(0.05, 0.06, 0.1, 0.7 * ent * sai))
		draw_rect(Rect2(caixa.position.x, caixa.end.y - 2.0, caixa.size.x, 2.0), Color(cor.r, cor.g, cor.b, ent * sai))
		draw_string(Visual.fonte(800), Vector2(x0, y), tit, HORIZONTAL_ALIGNMENT_LEFT, -1, ft, Color(1, 1, 1, ent * sai).lerp(cor, 0.35))


func _draw_rabiola(pts: PackedVector2Array, a: float) -> void:
	var cor := _cor(0.0)
	draw_polyline(pts, Color(cor.r, cor.g, cor.b, 0.85 * a), 2.0, true)
	var fitas := mini(2 + nivel * 2 + n / 3, 14)
	for k in fitas:
		var u := (k + 1.0) / (fitas + 1.0)
		var i := clampi(int(u * (pts.size() - 1)), 0, pts.size() - 1)
		var p := pts[i]
		var ck := _cor(u * 0.6) if nivel >= 5 else cor.lerp(Color(1, 1, 1), 0.25 * (k % 2))
		var abre := 7.0 + 2.0 * sin(_t * 8.0 + k)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-abre, -2), p + Vector2(abre, -2), p + Vector2(abre * 0.7, 3), p + Vector2(-abre * 0.7, 3)]), Color(ck.r, ck.g, ck.b, 0.9 * a))


func _desenhar_frente() -> void:
	if n <= 0:
		return
	var ps := _pose()
	var c: Vector2 = ps[0]
	var a := _mostra
	var cor := _cor(0.0)
	# ondas de luz (cada corte; nível novo: maiores)
	for o in _ondas:
		var v: float = o[1]
		if v < 0.0:
			continue
		var cw: Color = o[2]
		_frente.draw_arc(c, float(o[0]) + v * R * 2.6, 0.0, TAU, 40, Color(cw.r, cw.g, cw.b, (1.0 - v) * (1.0 - v) * 0.6), float(o[3]) * (1.0 - v * 0.6), true)
	# clarão do nível novo
	if _flash > 0.0:
		_frente.draw_circle(c, R * (1.0 + 1.5 * (1.0 - _flash)), Color(1, 1, 1, 0.18 * _flash * _flash))
	# anel orbitando com três pontos (Rei da Laje em diante)
	if nivel >= 3:
		for k in 3:
			var ang := _t * 2.2 + TAU * k / 3.0
			var p := c + Vector2(cos(ang) * R * 1.5, sin(ang) * R * 0.55)
			_frente.draw_circle(p, 3.2, Color(cor.r, cor.g, cor.b, 0.9 * a))
			_frente.draw_circle(p, 6.0, Color(cor.r, cor.g, cor.b, 0.25 * a))
	# eletricidade (Predador em diante)
	if nivel >= 4 and _caindo < 0.0:
		for r in _raios_el:
			_frente.draw_polyline(r, Color(0.85, 0.8, 1.0, 0.8 * a), 1.5, true)
	# partículas
	for p in _parts:
		var vida := float(p[2]) / float(p[3])
		var pc: Color = p[4]
		var tp := int(p[6])
		if tp == 2:
			# caco do losango caindo
			var q := p[0] as Vector2
			var s := float(p[5])
			_frente.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -s), q + Vector2(s * 0.8, 0), q + Vector2(0, s * 0.5)]), Color(pc.r, pc.g, pc.b, vida))
		elif tp == 3:
			# estrela: cruzinha
			var q2 := p[0] as Vector2
			var s2 := float(p[5]) * (0.6 + 0.4 * sin(_t * 12.0 + q2.x))
			_frente.draw_line(q2 + Vector2(-s2, 0), q2 + Vector2(s2, 0), Color(pc.r, pc.g, pc.b, vida), 1.2, true)
			_frente.draw_line(q2 + Vector2(0, -s2), q2 + Vector2(0, s2), Color(pc.r, pc.g, pc.b, vida), 1.2, true)
		else:
			_frente.draw_circle(p[0] as Vector2, float(p[5]) * (0.5 + 0.5 * vida), Color(pc.r, pc.g, pc.b, vida))
