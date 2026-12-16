extends RefCounted
## D-241: casa no estilo novo (estilizado, como os jogos de celular do tipo do
## Manda Busca, sem copiar nada deles): parede pintada lisa com barrado,
## telhado de telha colonial ondulada com beiral e cumeeira, ou laje com
## platibanda e caixa d'água; porta e janelas com moldura, peitoril e
## veneziana; calçada na frente. Sem foto: a cor vai nos pontos da malha e
## todas as casas de uma rua viram UMA malha (um desenho só para o celular).

const PAREDES := [
	Color(1.0, 0.93, 0.76), Color(0.96, 0.62, 0.47), Color(0.66, 0.88, 0.85),
	Color(1.0, 0.86, 0.5), Color(0.78, 0.9, 0.66), Color(0.74, 0.84, 0.98),
	Color(1.0, 0.76, 0.72), Color(0.97, 0.97, 0.93),
]
## D-243: o alfa da cor diz o material (casa_estilo.gdshader): 1 parede,
## 0,8 telha, 0,6 madeira, 0,5 plástico/metal, 0,4 vidro, 0,2 cimento
const TELHA := Color(0.6, 0.27, 0.14, 0.8)   # D-263: barro de verdade (0,95/0,52/0,3 ficava amarelo-claro no sol)
const TELHA_ESCURA := Color(0.46, 0.19, 0.1, 0.8)
const MADEIRA := Color(0.45, 0.28, 0.17, 0.6)
const MOLDURA := Color(0.96, 0.95, 0.92)
const VIDRO := Color(0.16, 0.22, 0.28, 0.4)
const CALCADA := Color(0.74, 0.72, 0.68, 0.2)   # D-256: era 0,82 (estourava no sol)
const CIMENTO := Color(0.66, 0.65, 0.62, 0.2)
## D-262: casa sem reboco (bloco cerâmico, o "tijolo baiano" à mostra), como
## tantas casas de bairro; o alfa 0,3 é o tijolo no shader
const TIJOLO := Color(0.42, 0.19, 0.11, 0.3)
const VIGA := Color(0.32, 0.31, 0.3, 0.2)    # viga e pilar de concreto à mostra
const SEM_BASE := 100000.0   ## D-262: UV.x das peças que não são de uma casa (sem sujeira por altura)
const VENEZIANAS := [Color(0.2, 0.45, 0.62, 0.6), Color(0.25, 0.5, 0.3, 0.6), Color(0.55, 0.22, 0.18, 0.6), Color(0.92, 0.92, 0.9, 0.6)]

## D-256: pisos de laje como os de verdade (o topo da casa era da cor da
## parede: na casa branca, um branco estourado no sol). O alfa 0,2 é cimento
## (com juntas) e 0,1 é cerâmica (rejunte e placas de tons diferentes).
const PISOS_LAJE := [
	Color(0.55, 0.54, 0.51, 0.2),   # cimento queimado cinza
	Color(0.58, 0.27, 0.2, 0.2),    # cimentado vermelho (vermelhão)
	Color(0.7, 0.6, 0.47, 0.1),     # cerâmica bege
	Color(0.62, 0.34, 0.23, 0.1),   # cerâmica terracota
	Color(0.62, 0.61, 0.58, 0.1),   # cerâmica cinza
	Color(0.5, 0.49, 0.46, 0.2),    # cimento mais escuro (laje velha)
]


## O piso de cada laje vem do lugar (sem sortear: o resto do bairro sai igual).
static func piso_da_laje(base: Vector3) -> Color:
	var k := int(absf(floorf(base.x * 0.731 + base.z * 1.317))) % PISOS_LAJE.size()
	return PISOS_LAJE[k]


## SurfaceTool, ou (D-242, o bairro inteiro) um MalhaLeve em blocos do chão:
## os dois têm set_color / set_normal / add_vertex
var st
## caixas de colisão [centro, tamanho, atrito, (mureta com vão: [centro, tamanho])]
## e telhados [topo, vão, altura, comprimento]
var caixas: Array = []
var telhados: Array = []
## D-271: paredes sem janela (para os grafites): [meio da parede no chão, para fora, comprimento, pé-direito, altura]
var paredes_livres: Array = []
## D-271: as lajes feitas: [topo, tamanho, passagem da escada, piscina]
var lajes_feitas: Array = []


func _init(acumulador = null) -> void:
	if acumulador != null:
		st = acumulador
	else:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# D-262: a UV leva a altura do chão e do topo da casa (sujeira de baixo e
	# escorrido de cima no shader); fora de uma casa, sem altura
	st.set_uv(Vector2(SEM_BASE, 0.0))


## D-262: cerca de 1 casa em 4 fica sem reboco (pelo lugar: o resto do bairro
## sai igual, sem mexer no sorteio)
static func sem_reboco(base: Vector3) -> bool:
	var k := absf(sin(base.x * 12.9898 + base.z * 78.233) * 43758.5453)
	return k - floorf(k) < 0.27


func malha() -> ArrayMesh:
	return st.commit()


## D-243: material com o detalhe de cada peça (reboco, telha, madeira, vidro,
## cimento), pelo alfa da cor; um só para todas as casas
static var _mat: ShaderMaterial = null
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://game/world/shaders/casa_estilo.gdshader")
		var T = load("res://game/world/texturas.gd")
		T.aplicar(_mat, ["reboco", "telha", "concreto"])
	return _mat


## Quadrilátero (a, b, c, d no sentido anti-horário visto de fora) com uma cor.
## D-251: a normal agora aponta para fora (apontava para dentro: a parede de
## frente para o sol ficava escura e a de costas, acesa).
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	st.set_color(cor)
	st.set_normal(n)
	for p in [a, c, b, a, d, c]:   # o Godot desenha a face da frente em sentido anti-horário aqui
		st.add_vertex(p)


## Caixa com as 6 faces (embaixo só se `fundo`). Topo um pouco mais claro e
## lados um pouco mais escuros: a forma lê bem mesmo na sombra.
func caixa(c: Vector3, t: Vector3, cor: Color, fundo := false, cor_topo := Color(0, 0, 0, -1)) -> void:
	var h := t * 0.5
	var p := [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z),
		c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z)]
	# cima (D-251: estava ao contrário e não aparecia de cima: a laje "transparente");
	# D-256: o piso da laje tem a cor e o material dele (antes era a tinta da parede)
	_quad(p[4], p[7], p[6], p[5], cor_topo if cor_topo.a >= 0.0 else cor.lightened(0.04))
	_quad(p[3], p[2], p[6], p[7], cor)                    # +z
	_quad(p[1], p[0], p[4], p[5], cor)                    # -z
	_quad(p[2], p[1], p[5], p[6], cor.darkened(0.03))     # +x
	_quad(p[0], p[3], p[7], p[4], cor.darkened(0.03))     # -x
	if fundo:
		_quad(p[0], p[1], p[2], p[3], cor.darkened(0.2))


## Uma casa. base = centro do chão; t = largura (x), altura da parede, fundo
## (z); frente = +1 (a porta olha para +z) ou -1.
## op (D-242, todas opcionais): "andares" (int), "cor" (parede), "telhado"
## (bool; sem ela, sorteia), "sem_janela_x" (a escada encosta na parede +x),
## "vao_escada" (passagem na mureta +x, no canto +z), "piscina" (a laje deixa
## o canto +x −z livre) e "varal" (a caixa d'água fica na metade −z).
func casa(base: Vector3, t: Vector3, frente: float, rng: RandomNumberGenerator, op := {}) -> void:
	# D-267: de 4 andares para cima é prédio de apartamento (a orla da Praia).
	# A casa de antes é montada num rascunho jogado fora só para o sorteio
	# andar igual (o resto do mapa sai no mesmo lugar)
	if bool(op.get("predio", false)) and not bool(op.get("_rascunho", false)):
		var rasc = (get_script() as GDScript).new()
		var op2: Dictionary = op.duplicate()
		op2["_rascunho"] = true
		rasc.casa(base, t, frente, rng, op2)
		predio(base, t, frente, op)
		return
	var cor: Color = op["cor"] if op.has("cor") else PAREDES[rng.randi() % PAREDES.size()]
	var barra := cor.darkened(0.28) if rng.randf() < 0.6 else Color(0.82, 0.8, 0.76)
	var h := t.y
	var andares: int = int(op.get("andares", maxi(1, roundi(h / 3.0))))
	var pe := h / andares   # pé-direito de cada andar
	st.set_uv(Vector2(base.y, base.y + h))   # D-262
	var tijolo: bool = op.get("tijolo", sem_reboco(base))
	if tijolo:
		cor = TIJOLO
	# corpo, com o barrado (faixa de 70 cm embaixo, um dedo para fora)
	caixa(base + Vector3(0.0, h * 0.5, 0.0), t, cor)
	if not tijolo:
		caixa(base + Vector3(0.0, 0.35, 0.0), Vector3(t.x + 0.04, 0.7, t.z + 0.04), barra)
	caixas.append([base + Vector3(0.0, h * 0.5, 0.0), t + Vector3(0.3, 0.0, 0.3), 0.55])
	# cinta entre os andares (a laje de cada andar aparece na parede)
	for a in range(1, andares):
		caixa(base + Vector3(0.0, a * pe, 0.0), Vector3(t.x + 0.08, 0.16, t.z + 0.08), VIGA if tijolo else cor.darkened(0.12))
	if tijolo:
		# D-262: pilares de concreto nos cantos e a viga em cima (a estrutura à mostra)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				caixa(base + Vector3(sx * (t.x * 0.5 - 0.1), h * 0.5, sz * (t.z * 0.5 - 0.1)), Vector3(0.24, h, 0.24), VIGA)
		caixa(base + Vector3(0.0, h - 0.1, 0.0), Vector3(t.x + 0.04, 0.2, t.z + 0.04), VIGA)
	# calçada na frente
	var zf := base.z + frente * (t.z * 0.5 + 0.9)
	caixa(Vector3(base.x, base.y + 0.05, zf), Vector3(t.x + 0.6, 0.1, 1.8), CALCADA)
	# porta e janelas na fachada
	var face_z := base.z + frente * t.z * 0.5
	var porta_x := base.x + rng.randf_range(-0.25, 0.25) * t.x
	_porta(Vector3(porta_x, base.y, face_z), frente)
	var veneziana: Color = VENEZIANAS[rng.randi() % VENEZIANAS.size()]
	var xs: Array = []
	for lado: float in [-1.0, 1.0]:
		var jx := porta_x + lado * rng.randf_range(1.6, 2.2)
		if absf(jx - base.x) > t.x * 0.5 - 0.9:
			continue
		xs.append(jx)
		_janela(Vector3(jx, base.y + 1.0, face_z), frente, veneziana)
	# andares de cima: as janelas em cima das de baixo (casa estreita: uma no meio)
	var xs_cima: Array = xs if not xs.is_empty() else [porta_x]
	for a in range(1, andares):
		for jx: float in xs_cima:
			_janela(Vector3(jx, base.y + a * pe + 0.95, face_z), frente, veneziana)
	# janela do lado
	for sx: float in [-1.0, 1.0]:
		var zj := base.z + rng.randf_range(-0.2, 0.2) * t.z
		var escada_x := sx > 0.0 and bool(op.get("sem_janela_x", false))
		if rng.randf() < 0.6 and not escada_x:
			for a in andares:
				_janela_lado(Vector3(base.x + sx * t.x * 0.5, base.y + a * pe + (1.0 if a == 0 else 0.95), zj), sx, veneziana)
		elif not escada_x:
			paredes_livres.append([Vector3(base.x + sx * t.x * 0.5, base.y, base.z), Vector3(sx, 0.0, 0.0), t.z, pe, h])   # D-271
	# D-271: a parede de trás não tem janela (vai grafite nela)
	paredes_livres.append([Vector3(base.x, base.y, base.z - frente * t.z * 0.5), Vector3(0.0, 0.0, -frente), t.x, pe, h])
	var topo := base + Vector3(0.0, h, 0.0)
	var com_telhado: bool = op["telhado"] if op.has("telhado") else rng.randf() < 0.65
	if com_telhado:
		_telhado(topo, t, rng, TIJOLO if tijolo else Color(0.93, 0.9, 0.84))
	else:
		_laje(topo, t, cor, rng, op)
	st.set_uv(Vector2(SEM_BASE, 0.0))


## D-254: porta com almofadas (os dois quadros em relevo), maçaneta de
## alavanca com espelho de metal, verga em cima e soleira.
func _porta(c: Vector3, frente: float) -> void:
	var z := c.z + frente * 0.02
	caixa(Vector3(c.x, c.y + 2.2, z + frente * 0.03), Vector3(1.32, 0.12, 0.12), MOLDURA)            # verga
	caixa(Vector3(c.x, c.y + 1.06, z), Vector3(1.12, 2.16, 0.08), MOLDURA)                     # batente
	caixa(Vector3(c.x, c.y + 1.03, z + frente * 0.03), Vector3(0.92, 2.04, 0.06), MADEIRA)     # folha
	var almofada := MADEIRA.lightened(0.08)
	almofada.a = MADEIRA.a
	caixa(Vector3(c.x, c.y + 1.5, z + frente * 0.065), Vector3(0.66, 0.72, 0.02), almofada)    # almofada de cima
	caixa(Vector3(c.x, c.y + 0.55, z + frente * 0.065), Vector3(0.66, 0.62, 0.02), almofada)   # almofada de baixo
	var metal := Color(0.8, 0.72, 0.45, 0.5)
	caixa(Vector3(c.x + 0.33, c.y + 1.0, z + frente * 0.07), Vector3(0.05, 0.2, 0.012), metal)      # espelho
	caixa(Vector3(c.x + 0.28, c.y + 1.04, z + frente * 0.1), Vector3(0.13, 0.025, 0.025), metal)    # alavanca
	caixa(Vector3(c.x + 0.33, c.y + 0.94, z + frente * 0.075), Vector3(0.018, 0.03, 0.01), Color(0.1, 0.1, 0.1, 0.5))   # fechadura
	caixa(Vector3(c.x, c.y + 0.06, c.z + frente * 0.35), Vector3(1.3, 0.12, 0.6), CIMENTO)      # degrau


## D-254: janela de correr com o vidro em quatro (caixilho em cruz), verga,
## peitoril e as venezianas abertas com as palhetas desenhadas.
func _janela(c: Vector3, frente: float, veneziana: Color) -> void:
	var z := c.z + frente * 0.02
	caixa(Vector3(c.x, c.y + 1.32, z + frente * 0.03), Vector3(1.5, 0.1, 0.12), MOLDURA)     # verga
	caixa(Vector3(c.x, c.y + 0.6, z), Vector3(1.3, 1.3, 0.08), MOLDURA)
	caixa(Vector3(c.x, c.y + 0.6, z + frente * 0.02), Vector3(1.08, 1.08, 0.06), VIDRO)
	caixa(Vector3(c.x, c.y + 0.6, z + frente * 0.06), Vector3(0.05, 1.08, 0.03), MOLDURA)    # caixilho do meio
	caixa(Vector3(c.x, c.y + 0.6, z + frente * 0.06), Vector3(1.08, 0.04, 0.03), MOLDURA)    # travessa
	caixa(Vector3(c.x, c.y - 0.08, z + frente * 0.08), Vector3(1.45, 0.08, 0.2), MOLDURA)     # peitoril
	var palheta := veneziana.darkened(0.18)
	palheta.a = veneziana.a
	for lado: float in [-1.0, 1.0]:   # venezianas abertas
		var vx := c.x + lado * 0.95
		caixa(Vector3(vx, c.y + 0.6, z + frente * 0.03), Vector3(0.55, 1.25, 0.05), veneziana)
		for k in 5:
			caixa(Vector3(vx, c.y + 0.1 + k * 0.24, z + frente * 0.058), Vector3(0.45, 0.03, 0.012), palheta)


func _janela_lado(c: Vector3, sx: float, veneziana: Color) -> void:
	var x := c.x + sx * 0.02
	caixa(Vector3(x, c.y + 0.6, c.z), Vector3(0.08, 1.1, 1.1), MOLDURA)
	caixa(Vector3(x + sx * 0.02, c.y + 0.6, c.z), Vector3(0.06, 0.9, 0.9), VIDRO)
	caixa(Vector3(x + sx * 0.08, c.y - 0.04, c.z), Vector3(0.2, 0.08, 1.25), MOLDURA)
	for lado: float in [-1.0, 1.0]:
		caixa(Vector3(x + sx * 0.03, c.y + 0.6, c.z + lado * 0.78), Vector3(0.05, 1.05, 0.45), veneziana)


## Telhado de duas águas com telha colonial (ondulada), beiral de 45 cm,
## cumeeira e oitões (as pontas triangulares) da cor da parede.
func _telhado(topo: Vector3, t: Vector3, rng: RandomNumberGenerator, cor_oitao := Color(0.93, 0.9, 0.84)) -> void:
	var beiral := 0.45
	var meio_z := t.z * 0.5 + beiral
	var altura := t.z * rng.randf_range(0.2, 0.26)
	var x0 := topo.x - t.x * 0.5 - beiral
	var x1 := topo.x + t.x * 0.5 + beiral
	var y0 := topo.y - beiral * altura / (t.z * 0.5)   # a beira desce junto com a água
	var cumeeira := topo.y + altura
	var colunas := int((x1 - x0) / 0.24)
	var fileiras := 7
	for lado: float in [-1.0, 1.0]:
		var za := topo.z + lado * meio_z    # beira
		var zb := topo.z                    # cumeeira
		var normal := Vector3(0.0, meio_z, lado * (cumeeira - y0)).normalized()
		for f in fileiras:
			var s0 := float(f) / fileiras
			var s1 := float(f + 1) / fileiras
			var p0 := Vector3(0.0, lerpf(y0, cumeeira, s0), lerpf(za, zb, s0))
			var p1 := Vector3(0.0, lerpf(y0, cumeeira, s1), lerpf(za, zb, s1))
			# cada fileira começa um pouco levantada (a telha de cima por cima da de baixo)
			var degrau := normal * 0.05
			var cor_f := TELHA.lerp(TELHA_ESCURA, 0.15 * float(f % 2))
			for k in colunas:
				var xa := lerpf(x0, x1, float(k) / colunas)
				var xb := lerpf(x0, x1, float(k + 1) / colunas)
				var ondaa := absf(sin(float(k) * PI * 0.5)) * 0.05
				var ondab := absf(sin(float(k + 1) * PI * 0.5)) * 0.05
				var a := Vector3(xa, p0.y, p0.z) + normal * ondaa
				var b := Vector3(xb, p0.y, p0.z) + normal * ondab
				var c := Vector3(xb, p1.y, p1.z) + normal * ondab + degrau
				var d := Vector3(xa, p1.y, p1.z) + normal * ondaa + degrau
				var escuro := cor_f.darkened(0.12 * (1.0 - absf(sin((float(k) + 0.5) * PI * 0.5))))
				if lado > 0.0:
					_quad(a, b, c, d, escuro)
				else:
					_quad(b, a, d, c, escuro)
		# a borda da telha na beira (uma faixa escura dá espessura)
		var ba := Vector3(x0, y0, za)
		var bb := Vector3(x1, y0, za)
		if lado > 0.0:
			_quad(ba - Vector3(0, 0.12, 0), bb - Vector3(0, 0.12, 0), bb, ba, TELHA_ESCURA)
		else:
			_quad(bb - Vector3(0, 0.12, 0), ba - Vector3(0, 0.12, 0), ba, bb, TELHA_ESCURA)
		# forro do beiral (por baixo)
		var fz := topo.z + lado * (t.z * 0.5 + beiral * 0.5)
		caixa(Vector3(topo.x, topo.y - 0.04, fz), Vector3(t.x + beiral * 2.0, 0.06, beiral), MADEIRA.lightened(0.25))
	# cumeeira
	caixa(Vector3(topo.x, cumeeira + 0.06, topo.z), Vector3(x1 - x0 + 0.05, 0.14, 0.3), TELHA_ESCURA)
	# oitões
	for sx: float in [-1.0, 1.0]:
		var x := topo.x + sx * t.x * 0.5
		var a := Vector3(x, topo.y, topo.z - t.z * 0.5)
		var b := Vector3(x, topo.y, topo.z + t.z * 0.5)
		var c := Vector3(x, cumeeira - 0.05, topo.z)
		var n := Vector3(sx, 0.0, 0.0)
		st.set_color(cor_oitao)
		st.set_normal(n)
		for p in ([a, b, c] if sx > 0.0 else [a, c, b]):
			st.add_vertex(p)
	telhados.append([topo, t.z + beiral * 2.0, altura, t.x + beiral * 2.0])


## Laje com platibanda (mureta), pingadeira e caixa d'água azul. O piso da
## laje fica 5 cm acima do topo da parede (quem anda nela pisa no topo).
func _laje(topo: Vector3, t: Vector3, cor: Color, rng: RandomNumberGenerator, op := {}) -> void:
	# pingadeira (a placa em cima da parede: o topo dela é o piso da laje; D-256:
	# com o piso de verdade, antes cimento claro que estourava no sol)
	caixa(topo + Vector3(0.0, -0.03, 0.0), Vector3(t.x + 0.2, 0.16, t.z + 0.2), CIMENTO.darkened(0.05), false, piso_da_laje(topo))
	var mc := cor.darkened(0.05)
	var vao: bool = op.get("vao_escada", false)
	lajes_feitas.append([topo, t, vao, op.get("piscina", false)])   # D-271
	for lado: float in [-1.0, 1.0]:
		caixa(topo + Vector3(0.0, 0.45, lado * (t.z * 0.5 - 0.06)), Vector3(t.x, 0.8, 0.14), mc)
		caixas.append([topo + Vector3(0.0, 0.45, lado * (t.z * 0.5 - 0.06)), Vector3(t.x + 0.2, 0.8, 0.4), 0.5])
		var cx := topo + Vector3(lado * (t.x * 0.5 - 0.06), 0.45, 0.0)
		if lado > 0.0 and vao:
			# D-242: a passagem da escada no canto +z (1,2 m), como nas casas
			# antigas (D-121); a linha da pipa continua batendo na mureta inteira
			# D-243: passagem de 85 cm (z de t.z/2 − 1,3 a t.z/2 − 0,45) e um
			# pilarzinho fechando o canto (andando junto da mureta de trás o
			# boneco para no canto e não desce a escada de mão sem querer)
			var z0 := -t.z * 0.5 + 0.14
			var z1 := t.z * 0.5 - 1.3
			var cz := Vector3(cx.x, cx.y, topo.z + (z0 + z1) * 0.5)
			caixa(cz, Vector3(0.14, 0.8, z1 - z0), mc)
			var p0 := t.z * 0.5 - 0.45
			var p1 := t.z * 0.5 - 0.13
			var cp := Vector3(cx.x, cx.y, topo.z + (p0 + p1) * 0.5)
			caixa(cp, Vector3(0.14, 0.8, p1 - p0), mc)
			caixas.append([cx, Vector3(0.4, 0.8, t.z), 0.5, [[cz, Vector3(0.4, 0.8, z1 - z0 + 0.1)], [cp, Vector3(0.4, 0.8, p1 - p0 + 0.1)]]])
		else:
			caixa(cx, Vector3(0.14, 0.8, t.z - 0.28), mc)
			caixas.append([cx, Vector3(0.4, 0.8, t.z), 0.5])
	# chapim (o acabamento em cima da mureta da frente e de trás)
	for lado: float in [-1.0, 1.0]:
		caixa(topo + Vector3(0.0, 0.87, lado * (t.z * 0.5 - 0.06)), Vector3(t.x + 0.04, 0.06, 0.2), mc.lightened(0.15))
	if rng.randf() < 0.75:
		var fx := rng.randf_range(-0.3, 0.3)
		var fz := rng.randf_range(-0.25, 0.25)
		if op.get("piscina", false):
			fx = -absf(fx) - 0.05
		if op.get("varal", false):
			fz = -absf(fz) - 0.05
		var c := topo + Vector3(fx * t.x, 0.05, fz * t.z)
		_caixa_dagua(c)
		caixas.append([c + Vector3(0.0, 0.5, 0.0), Vector3(1.5, 1.0, 1.5), 0.5])


func _caixa_dagua(base: Vector3) -> void:
	var azul := Color(0.16, 0.38, 0.72, 0.5)
	var lados := 12
	var r0 := 0.62
	var r1 := 0.72
	var alt := 0.95
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var p0 := base + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var p1 := base + Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
		var q0 := base + Vector3(cos(a0) * r1, alt, sin(a0) * r1)
		var q1 := base + Vector3(cos(a1) * r1, alt, sin(a1) * r1)
		_quad(p1, p0, q0, q1, azul.darkened(0.08 * absf(sin(a0))))
		# tampa
		var tc := base + Vector3(0.0, alt + 0.08, 0.0)
		st.set_color(azul.lightened(0.1))
		st.set_normal(Vector3.UP)
		for p in [q0, q1, tc]:
			st.add_vertex(p)


## D-267: prédios de apartamento da orla (antes eram a casa com mais andares:
## caixas lisas que de longe pareciam cinza). Agora: cores de prédio de
## praia, térreo de pastilha com portaria de vidro e marquise, muro baixo,
## faixa entre os andares, varandas com vidro e corrimão alternando com
## janelas de alumínio (algumas com ar-condicionado), coluna da escada com
## outra cor, janelas dos lados e de trás, platibanda, casa de máquinas e
## reservatório no topo. Tudo na mesma malha e no mesmo material.
const PREDIOS := [
	Color(0.93, 0.82, 0.62), Color(0.92, 0.62, 0.46), Color(0.95, 0.8, 0.42), Color(0.45, 0.62, 0.86),
	Color(0.9, 0.66, 0.64), Color(0.5, 0.78, 0.68), Color(0.85, 0.5, 0.38), Color(0.96, 0.72, 0.5),
]
const ACENTOS := [Color(0.68, 0.38, 0.28), Color(0.3, 0.45, 0.62), Color(0.44, 0.44, 0.47), Color(0.35, 0.52, 0.46), Color(0.82, 0.62, 0.3)]
const VIDRO_VARANDA := Color(0.3, 0.46, 0.55, 0.4)
const ALUMINIO := Color(0.9, 0.9, 0.88, 0.5)


func predio(base: Vector3, t: Vector3, frente: float, op := {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(base.x * 10.0), roundi(base.z * 10.0)))
	var cor: Color = PREDIOS[rng.randi() % PREDIOS.size()]
	var acento: Color = ACENTOS[rng.randi() % ACENTOS.size()]
	var pastilha := Color(acento.lerp(Color(0.5, 0.48, 0.45), 0.4), 0.1)   # cerâmica (alfa 0,1)
	var h := t.y
	var andares: int = int(op.get("andares", maxi(4, roundi(h / 3.0))))
	var pe := h / andares
	var f := frente
	var face_z := base.z + f * t.z * 0.5
	st.set_uv(Vector2(base.y, base.y + h))
	# corpo e térreo de pastilha
	caixa(base + Vector3(0.0, h * 0.5, 0.0), t, cor)
	caixa(base + Vector3(0.0, pe * 0.5, 0.0), Vector3(t.x + 0.06, pe, t.z + 0.06), pastilha)
	caixas.append([base + Vector3(0.0, h * 0.5, 0.0), t + Vector3(0.3, 0.0, 0.3), 0.55])
	# faixas entre os andares
	var faixa := cor.darkened(0.14)
	for a in range(1, andares):
		caixa(base + Vector3(0.0, a * pe, 0.0), Vector3(t.x + 0.12, 0.22, t.z + 0.12), faixa)
	# calçada, muro baixo com o portão no meio e a portaria
	# (no mesmo espaço da calçada das casas: nada passa para a rua)
	var zf := base.z + f * (t.z * 0.5 + 0.25)
	caixa(Vector3(base.x, base.y + 0.05, base.z + f * (t.z * 0.5 + 0.9)), Vector3(t.x + 0.6, 0.1, 1.8), CALCADA)
	var vao := 3.2
	var meia := (t.x + 0.4 - vao) * 0.5
	for lado: float in [-1.0, 1.0]:
		var mx := base.x + lado * (vao * 0.5 + meia * 0.5)
		caixa(Vector3(mx, base.y + 0.45, zf + f * 1.4), Vector3(meia, 0.9, 0.18), pastilha)
		caixa(Vector3(mx, base.y + 0.93, zf + f * 1.4), Vector3(meia + 0.04, 0.06, 0.24), MOLDURA)
		# grade em cima do muro (barras finas de alumínio)
		var barras := int(meia / 0.35)
		for k in barras:
			caixa(Vector3(mx - meia * 0.5 + (k + 0.5) * meia / barras, base.y + 1.45, zf + f * 1.4), Vector3(0.035, 1.0, 0.035), ALUMINIO)
		caixa(Vector3(mx, base.y + 1.95, zf + f * 1.4), Vector3(meia, 0.05, 0.05), ALUMINIO)
	caixas.append([Vector3(base.x, base.y + 0.98, zf + f * 1.4), Vector3(t.x + 0.4, 1.96, 0.3), 0.5])
	var porta_c := Vector3(base.x, base.y, face_z)
	caixa(porta_c + Vector3(0.0, 1.25, f * 0.03), Vector3(2.7, 2.5, 0.06), ALUMINIO)
	caixa(porta_c + Vector3(0.0, 1.2, f * 0.06), Vector3(2.5, 2.3, 0.05), VIDRO)
	caixa(porta_c + Vector3(0.0, 1.2, f * 0.1), Vector3(0.05, 2.3, 0.03), ALUMINIO)
	caixa(porta_c + Vector3(0.0, 2.75, f * 0.75), Vector3(3.6, 0.16, 1.5), CIMENTO.lightened(0.1))   # marquise
	caixa(porta_c + Vector3(0.0, 0.06, f * 0.5), Vector3(3.0, 0.12, 1.0), CIMENTO)                   # degrau
	# janelas do térreo (dos dois lados da portaria)
	for lado: float in [-1.0, 1.0]:
		var jx := base.x + lado * (t.x * 0.25 + 0.8)
		if absf(jx - base.x) + 0.9 < t.x * 0.5:
			_janela_apto(Vector3(jx, base.y + 1.0, face_z), f, 1.4, rng)
	# andares de cima: vãos de ~2,6 m; varanda e janela alternando; a coluna
	# do meio (escada) com a cor de destaque e janelinhas
	var n := maxi(3, int(t.x / 2.6))
	if n % 2 == 0:
		n += 1
	var bw := t.x / n
	var meio := n / 2
	var com_varanda := rng.randf() < 0.8
	caixa(Vector3(base.x, base.y + (pe + h) * 0.5, face_z + f * 0.03), Vector3(bw * 0.8, h - pe, 0.08), Color(acento, 1.0))
	for a in range(1, andares):
		var y0 := base.y + a * pe
		for i in n:
			var x := base.x - t.x * 0.5 + (i + 0.5) * bw
			if i == meio:
				_janela_basculante(Vector3(x, y0 + 1.7, face_z + f * 0.07), f)
				continue
			var varanda := com_varanda and (i % 2 == (1 if meio % 2 == 0 else 0))
			if varanda:
				_varanda(Vector3(x, y0, face_z), f, bw * 0.92, cor)
			else:
				_janela_apto(Vector3(x, y0 + 0.95, face_z), f, minf(bw * 0.68, 1.7), rng)
	if com_varanda:
		caixas.append([Vector3(base.x, base.y + (pe + h) * 0.5, face_z + f * 0.6), Vector3(t.x, h - pe, 1.2), 0.5])
	# lados e fundo: janelas simples em cada andar
	for a in andares:
		var y0 := base.y + a * pe
		for sx: float in [-1.0, 1.0]:
			var x := base.x + sx * t.x * 0.5
			for zz: float in ([-0.22, 0.22] if t.z > 7.0 else [0.0]):
				_janela_simples(Vector3(x + sx * 0.03, y0 + 1.5, base.z + zz * t.z), Vector3(0.06, 1.1, 1.1))
		if a > 0:
			var zt := base.z - f * (t.z * 0.5 + 0.03)
			for i in n:
				_janela_simples(Vector3(base.x - t.x * 0.5 + (i + 0.5) * bw, y0 + 1.5, zt), Vector3(minf(bw * 0.6, 1.4), 1.1, 0.06))
	# topo: piso, platibanda, casa de máquinas, reservatório e antena
	var topo := base + Vector3(0.0, h, 0.0)
	caixa(topo + Vector3(0.0, -0.03, 0.0), Vector3(t.x + 0.24, 0.16, t.z + 0.24), faixa, false, piso_da_laje(topo))
	for lado: float in [-1.0, 1.0]:
		caixa(topo + Vector3(0.0, 0.55, lado * (t.z * 0.5 - 0.08)), Vector3(t.x, 1.0, 0.16), cor)
		caixa(topo + Vector3(lado * (t.x * 0.5 - 0.08), 0.55, 0.0), Vector3(0.16, 1.0, t.z - 0.32), cor)
		caixa(topo + Vector3(0.0, 1.08, lado * (t.z * 0.5 - 0.08)), Vector3(t.x + 0.06, 0.07, 0.24), faixa)
	var cm := topo + Vector3(rng.randf_range(-0.2, 0.2) * t.x, 1.25, -f * t.z * 0.15)
	caixa(cm, Vector3(minf(3.2, t.x * 0.4), 2.5, minf(3.0, t.z * 0.4)), cor.darkened(0.04))
	caixa(cm + Vector3(0.0, 1.25 + 0.75, 0.0), Vector3(minf(2.8, t.x * 0.36), 1.5, minf(2.6, t.z * 0.36)), CIMENTO)
	caixa(cm + Vector3(0.0, 2.0 + 0.85, 0.0), Vector3(minf(3.0, t.x * 0.38), 0.1, minf(2.8, t.z * 0.38)), CIMENTO.darkened(0.1))
	caixa(topo + Vector3(t.x * 0.3, 2.2, t.z * 0.2), Vector3(0.05, 4.0, 0.05), ALUMINIO)   # antena
	for lado: float in [-1.0, 1.0]:   # platibanda (a linha bate nela; o piso fica livre)
		caixas.append([topo + Vector3(0.0, 0.55, lado * (t.z * 0.5 - 0.08)), Vector3(t.x + 0.2, 1.1, 0.4), 0.5])
		caixas.append([topo + Vector3(lado * (t.x * 0.5 - 0.08), 0.55, 0.0), Vector3(0.4, 1.1, t.z), 0.5])
	caixas.append([cm + Vector3(0.0, 0.75, 0.0), Vector3(minf(3.2, t.x * 0.4), 4.0, minf(3.0, t.z * 0.4)), 0.5])
	st.set_uv(Vector2(SEM_BASE, 0.0))


## Janela de alumínio de apartamento (duas folhas de correr, peitoril) e, às
## vezes, o ar-condicionado embaixo.
func _janela_apto(c: Vector3, f: float, larg: float, rng: RandomNumberGenerator) -> void:
	var z := c.z + f * 0.02
	caixa(Vector3(c.x, c.y + 0.6, z), Vector3(larg + 0.12, 1.3, 0.08), ALUMINIO)
	caixa(Vector3(c.x, c.y + 0.6, z + f * 0.02), Vector3(larg, 1.18, 0.06), VIDRO)
	caixa(Vector3(c.x, c.y + 0.6, z + f * 0.06), Vector3(0.05, 1.18, 0.03), ALUMINIO)
	caixa(Vector3(c.x, c.y - 0.08, z + f * 0.08), Vector3(larg + 0.25, 0.07, 0.18), MOLDURA)
	if rng.randf() < 0.35:
		caixa(Vector3(c.x + larg * 0.25, c.y - 0.45, z + f * 0.28), Vector3(0.75, 0.45, 0.5), Color(0.9, 0.9, 0.88, 0.5))
		caixa(Vector3(c.x + larg * 0.25, c.y - 0.45, z + f * 0.535), Vector3(0.6, 0.32, 0.01), Color(0.55, 0.56, 0.58, 0.5))


## Varanda: a laje para fora, o guarda-corpo de vidro com corrimão e a
## porta de vidro atrás.
func _varanda(c: Vector3, f: float, larg: float, cor: Color) -> void:
	var y0 := c.y
	caixa(Vector3(c.x, y0 + 0.06, c.z + f * 0.6), Vector3(larg, 0.18, 1.2), cor.darkened(0.08))
	# peitoril de alvenaria na cor do prédio (um pouco mais claro) e uma faixa
	# de vidro com corrimão em cima: a fachada fica colorida (com vidro inteiro
	# o prédio parecia cinza)
	var peit := cor.lightened(0.08)
	caixa(Vector3(c.x, y0 + 0.5, c.z + f * 1.13), Vector3(larg, 0.72, 0.12), peit)
	caixa(Vector3(c.x, y0 + 0.98, c.z + f * 1.16), Vector3(larg, 0.24, 0.04), VIDRO_VARANDA)
	caixa(Vector3(c.x, y0 + 1.12, c.z + f * 1.16), Vector3(larg + 0.02, 0.06, 0.08), ALUMINIO)
	for sx: float in [-1.0, 1.0]:
		caixa(Vector3(c.x + sx * larg * 0.5, y0 + 0.6, c.z + f * 0.6), Vector3(0.05, 1.08, 1.2), ALUMINIO)
	caixa(Vector3(c.x, y0 + 1.15, c.z + f * 0.03), Vector3(larg * 0.72, 2.2, 0.06), ALUMINIO)
	caixa(Vector3(c.x, y0 + 1.12, c.z + f * 0.06), Vector3(larg * 0.66, 2.08, 0.05), VIDRO)
	caixa(Vector3(c.x, y0 + 1.12, c.z + f * 0.1), Vector3(0.05, 2.08, 0.03), ALUMINIO)


## Janelinha da escada (basculante).
func _janela_basculante(c: Vector3, f: float) -> void:
	caixa(c, Vector3(0.9, 0.55, 0.06), ALUMINIO)
	caixa(c + Vector3(0.0, 0.0, f * 0.02), Vector3(0.8, 0.45, 0.05), VIDRO)
	caixa(c + Vector3(0.0, 0.0, f * 0.045), Vector3(0.8, 0.03, 0.02), ALUMINIO)


## Janela sem detalhe (lados e fundo do prédio: de longe).
func _janela_simples(c: Vector3, tam: Vector3) -> void:
	caixa(c, tam + Vector3(0.08 if tam.x > 0.1 else 0.0, 0.08, 0.08 if tam.z > 0.1 else 0.0), ALUMINIO)
	caixa(c, tam + Vector3(0.0 if tam.x > 0.1 else 0.02, 0.0, 0.0 if tam.z > 0.1 else 0.02), VIDRO)
