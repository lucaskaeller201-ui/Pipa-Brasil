class_name MundoSolido
extends RefCounted
## D-118: o que é sólido para quem anda pelo mapa. Cada sólido é uma "coluna"
## com uma pegada no chão (retângulo ou círculo) e uma faixa de altura; o alto
## pode ser plano (caixa), inclinado (rampa de escada) ou em duas águas
## (telhado). Geometria de verdade (as mesmas caixas que seguram as linhas),
## não verificação visual. Puro GDScript: testável sem rodar o jogo.

const CAIXA := 0
const RAMPA := 1
const CILINDRO := 2
const TELHADO := 3
const CELULA := 6.0

## cada sólido: {"tipo", "mn": Vector3, "mx": Vector3, ...}
##   RAMPA: "eixo" (0 = x, 2 = z), "y0", "y1" (alto no início e no fim do eixo)
##   CILINDRO: "c": Vector2, "r"
##   TELHADO: "eixo" (direção da cumeeira: 0 = x, 2 = z), "base", "alt"
var solidos: Array = []
var limites := Rect2(-60.0, -50.0, 120.0, 95.0)   ## x, z, largura, fundo (D-179: era 225 × 200 m)
## D-151: chão que não é reto (o asfalto descendo o morro): piso(x, z) -> y.
## Vazio = chão da rua em y = 0.
var piso := Callable()
var com_mar := false   ## D-359: dá para entrar no mar (Praia)
## D-151: onde se pode andar além do retângulo (o asfalto do morro):
## ajustar(c: Vector2) -> Vector2 traz o ponto para o lugar permitido.
var ajustar := Callable()
var fundo := -5.0   ## y abaixo do qual o pipeiro "caiu no vazio" (volta)
var _grade := {}


func add_caixa(centro: Vector3, tamanho: Vector3) -> void:
	_add({"tipo": CAIXA, "mn": centro - tamanho * 0.5, "mx": centro + tamanho * 0.5})


## Rampa sobre o retângulo mn..mx (xz); o alto vai de y0 (no começo do eixo)
## a y1 (no fim). Por baixo é cheia (é a escada com o vão fechado).
## D-243: `teto` corta o alto (a escada de mão começa dentro da laje, plana,
## e só depois desce íngreme: o corpo, com 30 cm de raio, chega no piso).
func add_rampa(mn: Vector3, mx: Vector3, eixo: int, y0: float, y1: float, teto := INF) -> void:
	_add({"tipo": RAMPA, "mn": Vector3(mn.x, minf(mn.y, 0.0), mn.z), "mx": Vector3(mx.x, minf(maxf(y0, y1), teto), mx.z), "eixo": eixo, "y0": y0, "y1": y1, "teto": teto})


func add_cilindro(base: Vector3, raio: float, altura: float) -> void:
	_add({"tipo": CILINDRO, "mn": base - Vector3(raio, 0.0, raio), "mx": base + Vector3(raio, altura, raio), "c": Vector2(base.x, base.z), "r": raio})


## Telhado de duas águas (o mesmo de Obstacles.add_telhado): base = meio da
## linha de baixo, vão, altura da cumeeira e comprimento.
func add_telhado(base: Vector3, vao: float, altura: float, comprimento: float, ao_longo_x: bool) -> void:
	var meio := Vector3(comprimento, 0.0, vao) * 0.5 if ao_longo_x else Vector3(vao, 0.0, comprimento) * 0.5
	_add({"tipo": TELHADO, "mn": Vector3(base.x - meio.x, base.y, base.z - meio.z), "mx": Vector3(base.x + meio.x, base.y + altura, base.z + meio.z),
		"eixo": 0 if ao_longo_x else 2, "base": base.y, "alt": altura})


func _add(s: Dictionary) -> void:
	var i := solidos.size()
	solidos.append(s)
	var mn: Vector3 = s["mn"]
	var mx: Vector3 = s["mx"]
	for gx in range(floori(mn.x / CELULA), floori(mx.x / CELULA) + 1):
		for gz in range(floori(mn.z / CELULA), floori(mx.z / CELULA) + 1):
			var k := Vector2i(gx, gz)
			if not _grade.has(k):
				_grade[k] = []
			(_grade[k] as Array).append(i)


## Sólidos cuja pegada pode tocar o círculo (x, z, r).
func perto(x: float, z: float, r: float) -> Array:
	var vistos := {}
	var out: Array = []
	for gx in range(floori((x - r) / CELULA), floori((x + r) / CELULA) + 1):
		for gz in range(floori((z - r) / CELULA), floori((z + r) / CELULA) + 1):
			for i in _grade.get(Vector2i(gx, gz), []):
				if not vistos.has(i):
					vistos[i] = true
					out.append(i)
	return out


## Alto do sólido no ponto (x, z) (que deve estar dentro da pegada).
func topo(s: Dictionary, x: float, z: float) -> float:
	var mn: Vector3 = s["mn"]
	var mx: Vector3 = s["mx"]
	match int(s["tipo"]):
		RAMPA:
			var t := (x - mn.x) / maxf(mx.x - mn.x, 1e-4) if int(s["eixo"]) == 0 else (z - mn.z) / maxf(mx.z - mn.z, 1e-4)
			return minf(lerpf(float(s["y0"]), float(s["y1"]), clampf(t, 0.0, 1.0)), float(s.get("teto", INF)))
		TELHADO:
			# a água cai do meio (cumeeira) para as bordas, de través ao eixo
			var u := absf(z - (mn.z + mx.z) * 0.5) / maxf((mx.z - mn.z) * 0.5, 1e-4) if int(s["eixo"]) == 0 \
				else absf(x - (mn.x + mx.x) * 0.5) / maxf((mx.x - mn.x) * 0.5, 1e-4)
			return float(s["base"]) + float(s["alt"]) * (1.0 - clampf(u, 0.0, 1.0))
	return mx.y


## O ponto (x, z) está dentro da pegada?
func dentro(s: Dictionary, x: float, z: float) -> bool:
	if int(s["tipo"]) == CILINDRO:
		return Vector2(x, z).distance_to(s["c"]) <= float(s["r"])
	var mn: Vector3 = s["mn"]
	var mx: Vector3 = s["mx"]
	return x >= mn.x and x <= mx.x and z >= mn.z and z <= mx.z


## Chão sob o ponto: o maior alto que não passe de y_max (o pé + o degrau).
## O chão da rua é y = 0.
func chao(x: float, z: float, y_max: float) -> float:
	var melhor := 0.0 if not piso.is_valid() else float(piso.call(x, z))
	for i in perto(x, z, 0.0):
		var s: Dictionary = solidos[i]
		if not dentro(s, x, z):
			continue
		var t := topo(s, x, z)
		if t <= y_max and t > melhor:
			melhor = t
	return melhor


## Empurra o círculo (centro x,z; raio r) para fora dos sólidos que são parede
## para quem está com o pé em y (alto acima de y + degrau, e o corpo, de y a
## y + altura, na faixa do sólido). Devolve o novo centro.
func empurrar(c: Vector2, r: float, y: float, degrau: float, altura: float) -> Vector2:
	for _volta in 4:
		var mexeu := false
		for i in perto(c.x, c.y, r):
			var s: Dictionary = solidos[i]
			var mn: Vector3 = s["mn"]
			if mn.y >= y + altura or float((s["mx"] as Vector3).y) <= y + degrau:
				continue
			var tipo := int(s["tipo"])
			if tipo == CILINDRO:
				var cc: Vector2 = s["c"]
				var rr := float(s["r"]) + r
				var d := c - cc
				var dl := d.length()
				if dl < rr:
					c = cc + (d / dl if dl > 1e-5 else Vector2(1, 0)) * rr
					mexeu = true
				continue
			var mx: Vector3 = s["mx"]
			# ponto da pegada mais perto do centro
			var px := clampf(c.x, mn.x, mx.x)
			var pz := clampf(c.y, mn.z, mx.z)
			# rampa e telhado: só é parede onde o alto passa do degrau
			if tipo != CAIXA and topo(s, px, pz) <= y + degrau:
				continue
			var d2 := Vector2(c.x - px, c.y - pz)
			var dl2 := d2.length()
			if dl2 >= r:
				continue
			if dl2 > 1e-5:
				c = Vector2(px, pz) + d2 / dl2 * r
			else:
				# centro dentro da pegada: sai pelo lado mais perto
				var saidas := [c.x - mn.x, mx.x - c.x, c.y - mn.z, mx.z - c.y]
				var k := 0
				for j in 4:
					if saidas[j] < saidas[k]:
						k = j
				match k:
					0: c.x = mn.x - r
					1: c.x = mx.x + r
					2: c.y = mn.z - r
					3: c.y = mx.z + r
			mexeu = true
		if not mexeu:
			break
	# limites do mapa
	if ajustar.is_valid():
		return ajustar.call(c)
	c.x = clampf(c.x, limites.position.x + r, limites.end.x - r)
	c.y = clampf(c.y, limites.position.y + r, limites.end.y - r)
	return c


## Há sólido ocupando o corpo (para os testes: nunca pode acontecer).
## D-246: o ponto p está dentro de uma parede (caixa, telhado ou tronco)?
## Rampas (escadas) não contam: o pipeiro chega nelas de frente para subir.
func parede_em(p: Vector3) -> bool:
	for i in perto(p.x, p.z, 0.05):
		var s: Dictionary = solidos[i]
		var tipo := int(s["tipo"])
		if tipo == RAMPA:
			continue
		var mn: Vector3 = s["mn"]
		var mx: Vector3 = s["mx"]
		if p.y < mn.y or p.y > mx.y:
			continue
		if tipo == CILINDRO:
			if Vector2(p.x, p.z).distance_to(s["c"]) < float(s["r"]):
				return true
			continue
		if p.x > mn.x and p.x < mx.x and p.z > mn.z and p.z < mx.z and topo(s, p.x, p.z) > p.y:
			return true
	return false


func dentro_de_algo(p: Vector3, r: float, altura: float, folga := 0.02) -> bool:
	for i in perto(p.x, p.z, r):
		var s: Dictionary = solidos[i]
		var mn: Vector3 = s["mn"]
		if mn.y >= p.y + altura:
			continue
		if int(s["tipo"]) == CILINDRO:
			if Vector2(p.x, p.z).distance_to(s["c"]) < float(s["r"]) + r - folga and float((s["mx"] as Vector3).y) > p.y + folga:
				return true
			continue
		var mx: Vector3 = s["mx"]
		var px := clampf(p.x, mn.x, mx.x)
		var pz := clampf(p.z, mn.z, mx.z)
		if Vector2(p.x - px, p.z - pz).length() < r - folga and topo(s, px, pz) > p.y + 0.25:
			return true
	return false
