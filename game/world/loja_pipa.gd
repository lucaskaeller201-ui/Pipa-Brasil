extends RefCounted
## D-269: Loja de Pipa (no lugar da "lojinha" de balcão e lona do Campo, que
## parecia banca de feira), no Bairro, no Campo e na Praia. Uma casa térrea de
## 8 × 6,5 m (cabem umas 6 pessoas lá dentro sem aperto), com a fachada e os
## lados grafitados (a logo PIPA BRASIL, "LOJA DE PIPA" no letreiro, pipas e o
## slogan), toldo listrado e porta de enrolar aberta. Dentro: piso de cerâmica,
## paredes coloridas, pipas de várias estampas nas paredes (com e sem
## rabiola) e penduradas no teto, bandeirinhas, prateleiras com linhas
## (tubos e cones), carretilhas, papel de seda e cola, rabiolas num varal,
## baldes de varetas, mesa de pipas e o balcão com vitrine e caixa.
##
## Leve: tudo em 3 desenhos (estrutura com cores nos pontos e o material das
## casas; grafite numa imagem; pipas numa imagem com 16 estampas). Sem luz a
## mais. Paredes, balcão, prateleiras e mesa são obstáculos (a linha bate e o
## boneco não atravessa); a porta é um vão de 2,6 m.

const CasaEstilo := preload("res://game/world/casa_estilo.gd")
const FACHADA := "res://assets/loja/loja_fachada.png"
const PIPAS := "res://assets/loja/loja_pipas.png"
const LETREIRO := "res://assets/loja/loja_letreiro.png"        ## D-270
const NEON := "res://assets/loja/loja_letreiro_neon.png"       ## D-270: a luz das letras à noite

const W := 8.0     ## largura (x)
const D := 6.5     ## fundo (z)
const H := 3.6     ## pé-direito
const ALTO := 4.5  ## com a platibanda (o letreiro fica acima do toldo)
const PORTA := Vector2(-2.6, 0.0)   ## x do vão da porta (2,6 m), na frente (+z)
const PORTA_H := 2.7

const CORES_VIVAS := [Color(1.0, 0.84, 0.1), Color(1.0, 0.2, 0.55), Color(0.1, 0.75, 0.95), Color(0.3, 0.85, 0.35),
	Color(1.0, 0.5, 0.1), Color(0.6, 0.3, 1.0), Color(0.95, 0.95, 0.95), Color(0.9, 0.12, 0.15)]

var e   ## o construtor da vez (ext ou dentro)
var ext   ## CasaEstilo de fora (material das casas)
var dentro_e   ## CasaEstilo de dentro (luz própria das luminárias)
var _st_graf := SurfaceTool.new()
var _st_pipas := SurfaceTool.new()
var _st_logo := SurfaceTool.new()   ## a placa da logo lá dentro (com a luz de dentro)
var _rng := RandomNumberGenerator.new()
var caixas: Array = []   ## [centro local, tamanho] (obstáculos)
var n_pipas := 0
var n_linhas := 0
var n_carretilhas := 0


## Monta a loja em `pai` com o chão em `base`; a porta olha para +z (frente
## = 1) ou −z (frente = −1). Devolve {"no", "balcao" (onde se compra, mundo),
## "vendedor" (lugar e para onde olha), "caixas" (obstáculos no mundo)}.
static func montar(pai: Node3D, base: Vector3, frente: float) -> Dictionary:
	var l = (load("res://game/world/loja_pipa.gd") as GDScript).new()
	return l._montar(pai, base, frente)


func _montar(pai: Node3D, base: Vector3, frente: float) -> Dictionary:
	_rng.seed = 269
	ext = CasaEstilo.new()
	dentro_e = CasaEstilo.new()
	e = ext
	_st_graf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_pipas.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_logo.begin(Mesh.PRIMITIVE_TRIANGLES)
	_predio()
	_fachada_e_lados()
	_toldo_e_porta()
	e = dentro_e
	_dentro()
	e = ext
	var no := Node3D.new()
	no.name = "LojaDePipa"
	no.position = base
	no.rotation.y = 0.0 if frente > 0.0 else PI
	pai.add_child(no)
	var est := MeshInstance3D.new()
	est.name = "LojaEstrutura"
	est.mesh = ext.malha()
	est.material_override = CasaEstilo.material()
	no.add_child(est)
	var den := MeshInstance3D.new()
	den.name = "LojaDentro"
	den.mesh = dentro_e.malha()
	var md := ShaderMaterial.new()
	md.shader = load("res://game/world/shaders/loja_dentro.gdshader")
	den.material_override = md
	no.add_child(den)
	var graf := MeshInstance3D.new()
	graf.name = "LojaGrafite"
	graf.mesh = _st_graf.commit()
	var mg := StandardMaterial3D.new()
	mg.albedo_texture = load(FACHADA) if ResourceLoader.exists(FACHADA) else null
	mg.roughness = 0.85
	mg.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	graf.material_override = mg
	no.add_child(graf)
	var logo := MeshInstance3D.new()
	logo.name = "LojaLogo"
	logo.mesh = _st_logo.commit()
	var ml := mg.duplicate() as StandardMaterial3D
	ml.emission_enabled = true
	ml.emission = Color.WHITE
	ml.emission_texture = mg.albedo_texture
	ml.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY   # a imagem × a cor (o "somar" clareava tudo)
	ml.emission_energy_multiplier = 0.45
	logo.material_override = ml
	logo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(logo)
	# D-270: o letreiro "LOJA DE PIPA" acende à noite (como neon): a mesma
	# imagem por cima do grafite, com luz própria que o Bairro liga à noite
	var st_l := SurfaceTool.new()
	st_l.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zl := D * 0.5 + 0.235
	var y0 := ALTO * (1.0 - 156.0 / 512.0)
	var y1 := ALTO * (1.0 - 6.0 / 512.0)
	_tq(st_l, Vector3(-W * 0.5, y0, zl), Vector3(W * 0.5, y0, zl), Vector3(W * 0.5, y1, zl), Vector3(-W * 0.5, y1, zl),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0))
	var letreiro := MeshInstance3D.new()
	letreiro.name = "LojaLetreiro"
	letreiro.mesh = st_l.commit()
	var mn := StandardMaterial3D.new()
	mn.albedo_texture = load(LETREIRO) if ResourceLoader.exists(LETREIRO) else null
	mn.roughness = 0.6
	mn.emission_enabled = true
	mn.emission = Color.WHITE
	mn.emission_texture = load(NEON) if ResourceLoader.exists(NEON) else null   # só as letras acendem
	mn.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mn.emission_energy_multiplier = 0.0
	letreiro.material_override = mn
	letreiro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(letreiro)
	var pip := MeshInstance3D.new()
	pip.name = "LojaPipas"
	pip.mesh = _st_pipas.commit()
	var mp := StandardMaterial3D.new()
	mp.albedo_texture = load(PIPAS) if ResourceLoader.exists(PIPAS) else null
	mp.vertex_color_use_as_albedo = true
	mp.roughness = 0.7
	mp.cull_mode = BaseMaterial3D.CULL_DISABLED   # pipa de papel: dos dois lados
	mp.emission_enabled = true   # a luz das luminárias (dentro da loja)
	mp.emission = Color.WHITE
	mp.emission_texture = mp.albedo_texture
	mp.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mp.emission_energy_multiplier = 0.4
	pip.material_override = mp
	pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(pip)
	var xf := Transform3D(Basis(Vector3.UP, no.rotation.y), base)
	var mundo: Array = []
	for c in caixas:
		var centro: Vector3 = xf * (c[0] as Vector3)
		mundo.append([centro, c[1]])   # (a volta de 180° não troca x por z)
	return {"no": no, "balcao": xf * Vector3(2.1, 0.0, -0.9), "vendedor": [xf * Vector3(2.1, 0.06, -2.55), xf * Vector3(2.1, 0.06, 2.0)],
		"caixas": mundo, "pipas": n_pipas, "linhas": n_linhas, "carretilhas": n_carretilhas}


# ---------------- peças ----------------

func _cx(c: Vector3, t: Vector3, cor: Color, obst := false) -> void:
	e.caixa(c, t, cor)
	if obst:
		caixas.append([c, t])


## Cilindro (eixo ao longo de `eixo`, centro da base em c), n lados, com tampas.
func _cil(c: Vector3, r: float, h: float, cor: Color, n := 8, eixo := Vector3.UP, tampa := true) -> void:
	var b := Basis.IDENTITY
	if eixo != Vector3.UP:
		var x := eixo.cross(Vector3.FORWARD if absf(eixo.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(eixo).normalized()
		b = Basis(x, eixo.normalized(), z)
	var p := func(a: float, y: float) -> Vector3: return c + b * Vector3(cos(a) * r, y, sin(a) * r)
	for k in n:
		var t1 := TAU * k / n
		var t2 := TAU * (k + 1) / n
		e._quad(p.call(t2, 0.0), p.call(t1, 0.0), p.call(t1, h), p.call(t2, h), cor.darkened(0.12 * absf(sin(t1 * 0.5))))
		if tampa:
			var topo: Vector3 = c + b * Vector3(0.0, h, 0.0)
			e._quad(topo, p.call(t2, h), p.call(t1, h), p.call(t1, h), cor.lightened(0.08))


## Quadrilátero com UV (a, b, c, d anti-horário visto de fora, como o _quad).
func _tq(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, cor := Color.WHITE) -> void:
	var n := (b - a).cross(c - a).normalized()
	var pts := [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]
	for pv in pts:
		st.set_color(cor)
		st.set_normal(n)
		st.set_uv(pv[1])
		st.add_vertex(pv[0])


func _predio() -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var esp := 0.2
	e = dentro_e   # paredes e piso: a luz de dentro
	# paredes (a cor de dentro: fundo amarelo, lados turquesa e rosa)
	_cx(Vector3(0.0, H * 0.5, -hd + esp * 0.5), Vector3(W, H, esp), Color(1.0, 0.82, 0.22), true)          # fundo
	_cx(Vector3(-hw + esp * 0.5, H * 0.5, 0.0), Vector3(esp, H, D), Color(0.12, 0.72, 0.78), true)         # esquerda
	_cx(Vector3(hw - esp * 0.5, H * 0.5, 0.0), Vector3(esp, H, D), Color(0.95, 0.35, 0.6), true)           # direita
	var fe := (PORTA.x + hw)
	_cx(Vector3(-hw + fe * 0.5, H * 0.5, hd - esp * 0.5), Vector3(fe, H, esp), Color(0.55, 0.35, 0.85), true)   # frente, à esquerda da porta
	var fd := hw - PORTA.y
	_cx(Vector3(PORTA.y + fd * 0.5, H * 0.5, hd - esp * 0.5), Vector3(fd, H, esp), Color(0.55, 0.35, 0.85), true)   # à direita
	_cx(Vector3((PORTA.x + PORTA.y) * 0.5, (PORTA_H + H) * 0.5, hd - esp * 0.5), Vector3(PORTA.y - PORTA.x, H - PORTA_H, esp), Color(0.55, 0.35, 0.85), true)
	# piso de cerâmica (dentro)
	e.caixa(Vector3(0.0, 0.03, 0.0), Vector3(W - 0.4, 0.06, D - 0.4), Color(0.86, 0.62, 0.42, 0.1))
	e.caixa(Vector3(0.0, H - 0.01, 0.0), Vector3(W - 0.4, 0.02, D - 0.4), Color(0.96, 0.95, 0.9), true)   # forro (a face de baixo)
	e = ext
	# laje, platibanda e caixa d'água
	e.caixa(Vector3(0.0, H + 0.1, 0.0), Vector3(W + 0.3, 0.2, D + 0.3), Color(0.94, 0.92, 0.86), true, CasaEstilo.piso_da_laje(Vector3(3.0, 0.0, 1.0)))
	caixas.append([Vector3(0.0, H + 0.1, 0.0), Vector3(W + 0.3, 0.2, D + 0.3)])
	for s: float in [-1.0, 1.0]:
		e.caixa(Vector3(0.0, (H + 0.2 + ALTO) * 0.5, s * (hd + 0.05)), Vector3(W + 0.3, ALTO - H - 0.2, 0.2), Color(0.2, 0.16, 0.36))
		e.caixa(Vector3(s * (hw + 0.05), (H + 0.2 + ALTO) * 0.5, 0.0), Vector3(0.2, ALTO - H - 0.2, D + 0.1), Color(0.2, 0.16, 0.36))
	e._caixa_dagua(Vector3(-2.2, H + 0.2, -1.6))
	# calçada na frente
	e.caixa(Vector3(0.0, 0.04, hd + 1.2), Vector3(W + 1.0, 0.08, 2.4), CasaEstilo.CALCADA)
	e.caixa(Vector3((PORTA.x + PORTA.y) * 0.5, 0.03, hd - 0.1), Vector3(PORTA.y - PORTA.x, 0.06, 0.24), CasaEstilo.CIMENTO)   # soleira


func _fachada_e_lados() -> void:
	var hw := W * 0.5
	var hd := D * 0.5 + 0.22   # na frente da platibanda (o letreiro não fica escondido)
	var u := func(x: float) -> float: return (x + hw) / W * 0.5          # fachada: metade esquerda da imagem
	var v := func(y: float) -> float: return 1.0 - y / ALTO
	# frente: painel esquerdo, direito e a faixa de cima (o vão da porta fica livre)
	for r in [[-hw, PORTA.x, 0.0, PORTA_H], [PORTA.y, hw, 0.0, PORTA_H], [-hw, hw, PORTA_H, ALTO]]:
		var x0: float = r[0]
		var x1: float = r[1]
		var y0: float = r[2]
		var y1: float = r[3]
		_tq(_st_graf, Vector3(x0, y0, hd), Vector3(x1, y0, hd), Vector3(x1, y1, hd), Vector3(x0, y1, hd),
			Vector2(u.call(x0), v.call(y0)), Vector2(u.call(x1), v.call(y0)), Vector2(u.call(x1), v.call(y1)), Vector2(u.call(x0), v.call(y1)))
	# lados (metade direita da imagem), vistos de fora sem espelhar
	var zd := D * 0.5
	var xl := hw + 0.17
	# lado +x: a direita de quem olha é −z
	_tq(_st_graf, Vector3(xl, 0.0, zd), Vector3(xl, 0.0, -zd), Vector3(xl, ALTO, -zd), Vector3(xl, ALTO, zd),
		Vector2(0.5, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.5, 0.0))
	# lado −x: a direita de quem olha é +z
	_tq(_st_graf, Vector3(-xl, 0.0, -zd), Vector3(-xl, 0.0, zd), Vector3(-xl, ALTO, zd), Vector3(-xl, ALTO, -zd),
		Vector2(0.5, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.5, 0.0))
	# fundos (sem grafite): a cor roxa da platibanda
	e.caixa(Vector3(0.0, ALTO * 0.5, -D * 0.5 - 0.06), Vector3(W + 0.2, ALTO, 0.04), Color(0.38, 0.24, 0.62))


func _toldo_e_porta() -> void:
	var hd := D * 0.5
	var x0 := PORTA.x - 0.4
	var x1 := PORTA.y + 0.4
	# rolo da porta de enrolar (aberta) e as guias
	e.caixa(Vector3((PORTA.x + PORTA.y) * 0.5, PORTA_H + 0.18, hd + 0.2), Vector3(PORTA.y - PORTA.x + 0.2, 0.36, 0.36), Color(0.62, 0.64, 0.68, 0.5))
	for x: float in [PORTA.x, PORTA.y]:
		e.caixa(Vector3(x, PORTA_H * 0.5, hd + 0.08), Vector3(0.08, PORTA_H, 0.1), Color(0.55, 0.57, 0.6, 0.5))
	# toldo listrado inclinado (sai 1,3 m), com a sanefa recortada na ponta
	var faixas := 12
	var y_alto := PORTA_H + 0.32
	var y_baixo := PORTA_H - 0.08
	for k in faixas:
		var xa := lerpf(x0, x1, float(k) / faixas)
		var xb := lerpf(x0, x1, float(k + 1) / faixas)
		var cor: Color = Color(0.95, 0.15, 0.2) if k % 2 == 0 else Color(1.0, 0.95, 0.9)
		var a := Vector3(xa, y_baixo, hd + 1.4)
		var b := Vector3(xb, y_baixo, hd + 1.4)
		var c := Vector3(xb, y_alto, hd + 0.15)
		var d := Vector3(xa, y_alto, hd + 0.15)
		e._quad(a, b, c, d, cor)          # em cima
		e._quad(b, a, d, c, cor.darkened(0.25))   # embaixo
		# sanefa (triângulo pendurado)
		var m := Vector3((xa + xb) * 0.5, y_baixo - 0.22, hd + 1.42)
		e._quad(Vector3(xa, y_baixo, hd + 1.42), Vector3(xb, y_baixo, hd + 1.42), m, m, cor)
		e._quad(Vector3(xb, y_baixo, hd + 1.4), Vector3(xa, y_baixo, hd + 1.4), m - Vector3(0, 0, 0.02), m - Vector3(0, 0, 0.02), cor.darkened(0.25))
	# pipas penduradas no toldo (chamam quem passa)
	for k in 3:
		_pipa_parede(Vector3(x0 + 0.6 + k * 1.1, PORTA_H - 0.45, hd + 1.25), Vector3.BACK, 0.55, k * 5 + 2, k != 1)
	# banco de madeira e dois vasos na calçada
	_cx(Vector3(2.0, 0.45, hd + 0.6), Vector3(1.8, 0.08, 0.42), CasaEstilo.MADEIRA)
	for x: float in [1.25, 2.75]:
		_cx(Vector3(x, 0.22, hd + 0.6), Vector3(0.08, 0.44, 0.38), CasaEstilo.MADEIRA.darkened(0.2))
	for x: float in [-3.4, 3.6]:
		_cil(Vector3(x, 0.0, hd + 0.4), 0.22, 0.45, Color(0.62, 0.3, 0.18, 0.2))
		for f in 5:
			var ang := TAU * f / 5.0
			_cx(Vector3(x + cos(ang) * 0.1, 0.62, hd + 0.4 + sin(ang) * 0.1), Vector3(0.08, 0.4, 0.08), Color(0.2, 0.5, 0.18))


## Pipa de papel na parede (estampa da imagem), olhando para `normal`, com as
## varetas e (às vezes) a rabiola pendurada.
func _pipa_parede(c: Vector3, normal: Vector3, alt: float, estampa: int, rabiola: bool) -> void:
	var lado := Vector3.UP.cross(normal).normalized()   # a direita de quem olha a pipa
	var up := Vector3.UP
	var giro := _rng.randf_range(-0.25, 0.25)
	var bx := lado * cos(giro) + up * sin(giro)
	var by := -lado * sin(giro) + up * cos(giro)
	var lg := alt * 0.8
	var topo := c + by * alt * 0.5
	var baixo := c - by * alt * 0.5
	var dir := c + bx * lg * 0.5 + by * alt * 0.08
	var esq := c - bx * lg * 0.5 + by * alt * 0.08
	var meio := c + by * alt * 0.08
	var tile := Vector2(estampa % 4, (estampa / 4) % 4) * 0.25
	var uvf := func(p: Vector2) -> Vector2: return tile + p * 0.25
	# 4 triângulos em leque (o meio para fora um pouco: a pipa envergada)
	var meio_f := meio + normal * alt * 0.04
	for par in [[topo, dir, Vector2(0.5, 0.0), Vector2(1.0, 0.42)], [dir, baixo, Vector2(1.0, 0.42), Vector2(0.5, 1.0)],
			[baixo, esq, Vector2(0.5, 1.0), Vector2(0.0, 0.42)], [esq, topo, Vector2(0.0, 0.42), Vector2(0.5, 0.0)]]:
		# (a, b do lado de fora, anti-horário visto de quem olha: meio, b, a)
		_tq(_st_pipas, meio_f, par[1], par[0], par[0], uvf.call(Vector2(0.5, 0.42)), uvf.call(par[3]), uvf.call(par[2]), uvf.call(par[2]))
	n_pipas += 1
	# varetas (a vertical e a curva)
	var vareta := Color(0.36, 0.24, 0.12, 0.6)
	var f := normal * 0.03
	_haste(topo + f, baixo + f, 0.012, vareta)
	_haste(esq + f, meio_f + f * 0.5, 0.01, vareta)
	_haste(meio_f + f * 0.5, dir + f, 0.01, vareta)
	if rabiola:
		var cor_a: Color = CORES_VIVAS[_rng.randi() % CORES_VIVAS.size()]
		var cor_b: Color = CORES_VIVAS[_rng.randi() % CORES_VIVAS.size()]
		var p := baixo + f
		var n := _rng.randi_range(8, 12)
		for k in n:
			var q := p - up * 0.11 + lado * sin(k * 0.9 + giro * 7.0) * 0.05
			_haste(p, q, 0.022, cor_a if k % 2 == 0 else cor_b)
			p = q


## Peça fina (vareta, fita, linha) de a até b: caixa alongada.
func _haste(a: Vector3, b: Vector3, larg: float, cor: Color) -> void:
	var d := b - a
	var comp := d.length()
	if comp < 0.001:
		return
	var y := d / comp
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var bs := Basis(x * larg, y * comp, z * larg)
	var c := (a + b) * 0.5
	var p := func(i: float, j: float, k: float) -> Vector3: return c + bs * Vector3(i * 0.5, j * 0.5, k * 0.5)
	# 4 lados (as pontas não aparecem)
	e._quad(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), cor)
	e._quad(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), cor)
	e._quad(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), cor.darkened(0.1))
	e._quad(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), cor.darkened(0.1))


func _dentro() -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var madeira := CasaEstilo.MADEIRA
	# ---- pipas nas paredes (em cima das prateleiras) ----
	var est := 0
	for k in 9:   # fundo
		var x := -3.3 + k * 0.82
		if x > 0.2 and x < 3.3:
			continue   # atrás do balcão fica a placa da logo
		_pipa_parede(Vector3(x, 2.75 + (k % 2) * 0.2, -hd + 0.22), Vector3.BACK, _rng.randf_range(0.65, 0.85), est % 16, k % 3 != 1)
		est += 1
	for k in 5:   # esquerda (em cima da prateleira)
		_pipa_parede(Vector3(-hw + 0.22, 2.85 + (k % 2) * 0.15, -2.5 + k * 1.15), Vector3.RIGHT, _rng.randf_range(0.6, 0.8), est % 16, k % 2 == 0)
		est += 1
	for k in 5:   # direita
		_pipa_parede(Vector3(hw - 0.22, 2.85 + (k % 2) * 0.15, -2.4 + k * 1.1), Vector3.LEFT, _rng.randf_range(0.6, 0.8), est % 16, k % 2 == 1)
		est += 1
	for k in 4:   # na parede da frente, por dentro (dos dois lados da porta)
		var xs: Array = [-3.5, 0.7, 1.9, 3.1]
		_pipa_parede(Vector3(xs[k], 2.2 + (k % 2) * 0.35, hd - 0.22), Vector3.FORWARD, _rng.randf_range(0.6, 0.85), est % 16, k % 2 == 0)
		est += 1
	for k in 3:   # penduradas no teto, viradas para a porta
		var c := Vector3(-1.6 + k * 1.5, 2.6, 0.2 + (k % 2) * 0.8)
		_haste(c + Vector3(0, 0.5, 0), Vector3(c.x, H, c.z), 0.006, Color(0.9, 0.9, 0.9, 0.5))
		_pipa_parede(c, Vector3.BACK, 0.75, (est + 3) % 16, true)
		est += 1
	# ---- placa da logo atrás do balcão (a logo da fachada, na mesma imagem) ----
	var lz := -hd + 0.215
	var ux0 := 532.0 / 2048.0
	var ux1 := 1002.0 / 2048.0
	var vy0 := 196.0 / 512.0
	var vy1 := 439.0 / 512.0
	e.caixa(Vector3(2.0, 2.4, lz - 0.01), Vector3(2.2, 1.25, 0.03), Color(0.1, 0.08, 0.2))
	_tq(_st_logo, Vector3(1.05, 1.9, lz + 0.01), Vector3(2.95, 1.9, lz + 0.01), Vector3(2.95, 2.88, lz + 0.01), Vector3(1.05, 2.88, lz + 0.01),
		Vector2(ux0, vy1), Vector2(ux1, vy1), Vector2(ux1, vy0), Vector2(ux0, vy0))
	# ---- balcão com vitrine de vidro e o caixa ----
	var bz := -1.25
	_cx(Vector3(2.1, 0.5, bz), Vector3(3.0, 1.0, 0.6), madeira, true)
	e.caixa(Vector3(2.1, 1.02, bz), Vector3(3.08, 0.05, 0.68), Color(0.9, 0.88, 0.84, 0.2))
	e.caixa(Vector3(2.1, 0.55, bz + 0.305), Vector3(2.6, 0.62, 0.02), CasaEstilo.VIDRO)   # vitrine na frente
	for k in 4:   # carretilhas na vitrine
		_carretilha(Vector3(1.0 + k * 0.72, 0.5, bz + 0.18), Vector3.BACK, 0.13, CORES_VIVAS[(k + 2) % CORES_VIVAS.size()])
	_cx(Vector3(3.2, 1.17, bz - 0.05), Vector3(0.4, 0.25, 0.32), Color(0.12, 0.12, 0.14, 0.5))   # caixa registradora
	e.caixa(Vector3(3.2, 1.33, bz - 0.12), Vector3(0.32, 0.12, 0.04), Color(0.2, 0.5, 0.3, 0.4))
	for k in 3:   # pipas dobradas em cima do balcão
		e.caixa(Vector3(1.0 + k * 0.45, 1.06 + k * 0.015, bz), Vector3(0.38, 0.012, 0.38), CORES_VIVAS[k + 1])
	# ---- prateleira grande na parede esquerda ----
	var px := -hw + 0.2 + 0.24
	caixas.append([Vector3(px, 1.25, -0.4), Vector3(0.5, 2.5, 4.6)])
	for z: float in [-2.7, -0.4, 1.9]:
		e.caixa(Vector3(px, 1.25, z), Vector3(0.48, 2.5, 0.05), madeira)
	e.caixa(Vector3(px - 0.22, 1.25, -0.4), Vector3(0.03, 2.5, 4.6), madeira.darkened(0.15))   # fundo da estante
	for yb: float in [0.35, 0.85, 1.35, 1.85, 2.35]:
		e.caixa(Vector3(px, yb, -0.4), Vector3(0.48, 0.04, 4.6), madeira.lightened(0.05))
	# prateleira 1: carretilhas de pé
	for k in 9:
		_carretilha(Vector3(px + 0.04, 0.37 + 0.14, -2.45 + k * 0.5), Vector3.RIGHT, 0.12, CORES_VIVAS[k % CORES_VIVAS.size()])
	# prateleira 2 e 3: tubos de linha (de tudo que é cor) e cones
	for fileira in 2:
		var yb := 0.87 if fileira == 0 else 1.37
		for k in 22:
			var cor: Color = CORES_VIVAS[(k * 3 + fileira) % CORES_VIVAS.size()]
			var z := -2.55 + k * 0.205
			if fileira == 0:
				_cil(Vector3(px + 0.06, yb, z), 0.07, 0.15, Color(cor, 0.5))   # tubo (plástico)
				_cil(Vector3(px + 0.06, yb + 0.15, z), 0.02, 0.02, Color(0.92, 0.92, 0.9, 0.5), 6)
			else:
				_cil(Vector3(px + 0.06, yb, z), 0.08, 0.04, Color(0.8, 0.72, 0.55, 0.6), 8)   # base do cone
				_cil(Vector3(px + 0.06, yb + 0.04, z), 0.075, 0.12, cor)                    # linha enrolada
			n_linhas += 1
	# prateleira 4: papel de seda em rolos e potes de cola
	for k in 12:
		var cor: Color = CORES_VIVAS[k % CORES_VIVAS.size()]
		_cil(Vector3(px, 1.92, -2.5 + k * 0.38), 0.05, 0.36, cor, 8, Vector3.RIGHT)
	for k in 6:
		_cil(Vector3(px + 0.05, 2.37, -2.4 + k * 0.8), 0.05, 0.16, Color(0.95, 0.95, 0.92, 0.5), 8)
		_cil(Vector3(px + 0.05, 2.53, -2.4 + k * 0.8), 0.02, 0.05, Color(1.0, 0.55, 0.1, 0.5), 6)
	# ---- parede direita: painel com carretilhas e o varal de rabiolas ----
	var rx := hw - 0.22
	e.caixa(Vector3(rx, 1.5, 0.3), Vector3(0.03, 1.4, 2.6), Color(0.85, 0.75, 0.55, 0.6))   # painel de madeira
	for i in 3:
		for j in 4:
			var cz := -0.75 + j * 0.7
			_haste(Vector3(rx, 1.05 + i * 0.45 + 0.17, cz), Vector3(rx - 0.15, 1.05 + i * 0.45 + 0.17, cz), 0.015, Color(0.7, 0.7, 0.72, 0.5))
			_carretilha(Vector3(rx - 0.08, 1.05 + i * 0.45, cz), Vector3.LEFT, 0.14, CORES_VIVAS[(i * 4 + j) % CORES_VIVAS.size()])
	# varal das rabiolas (de 1,6 a 2,6 m), perto da porta
	_haste(Vector3(rx - 0.15, 2.65, 1.7), Vector3(rx - 0.15, 2.65, 2.9), 0.02, Color(0.75, 0.75, 0.78, 0.5))
	for k in 6:
		var z := 1.78 + k * 0.2
		var cor_a: Color = CORES_VIVAS[k % CORES_VIVAS.size()]
		var cor_b: Color = CORES_VIVAS[(k + 3) % CORES_VIVAS.size()]
		var p := Vector3(rx - 0.15, 2.64, z)
		for s in 12:
			var q := p - Vector3(0.0, 0.1, 0.0) + Vector3(sin(s * 1.1 + k) * 0.02, 0.0, 0.0)
			_haste(p, q, 0.03, cor_a if s % 2 == 0 else cor_b)
			p = q
	# baldes de varetas (bambu) no canto do fundo à esquerda e perto do balcão
	for bc: Vector3 in [Vector3(-2.9, 0.0, -2.75), Vector3(-2.35, 0.0, -2.75), Vector3(0.0, 0.0, -2.7)]:
		_cil(bc, 0.2, 0.42, Color(0.15, 0.4, 0.8, 0.5), 10)
		caixas.append([bc + Vector3(0.0, 0.4, 0.0), Vector3(0.45, 0.8, 0.45)])
		for k in 14:
			var a := TAU * k / 14.0
			var r := 0.06 + 0.08 * float(k % 3) / 2.0
			var pe := bc + Vector3(cos(a) * r, 0.35, sin(a) * r)
			_haste(pe, pe + Vector3(cos(a) * 0.08, 1.05 + 0.15 * float(k % 4), sin(a) * 0.08), 0.012, Color(0.78, 0.66, 0.4, 0.6))
	# mesa no meio com pipas prontas empilhadas e dobradas
	_cx(Vector3(-0.9, 0.78, 0.6), Vector3(1.4, 0.06, 0.9), madeira.lightened(0.1), true)
	for sx: float in [-0.62, 0.62]:
		for sz: float in [-0.38, 0.38]:
			e.caixa(Vector3(-0.9 + sx, 0.38, 0.6 + sz), Vector3(0.06, 0.76, 0.06), madeira.darkened(0.2))
	for k in 8:
		var cor: Color = CORES_VIVAS[k % CORES_VIVAS.size()]
		e.caixa(Vector3(-1.35 + (k % 4) * 0.3, 0.82 + (k / 4) * 0.02, 0.4 + (k / 4) * 0.4), Vector3(0.26, 0.012, 0.32), cor)
	# bandeirinhas de festa cruzando o teto
	for linha in 2:
		var a := Vector3(-hw + 0.3, 3.35, -2.0 + linha * 2.6)
		var b := Vector3(hw - 0.3, 3.35, -0.8 + linha * 2.2)
		var n := 18
		for k in n:
			var t := float(k) / n
			var t2 := float(k + 1) / n
			var pa := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.25, 0)
			var pb := a.lerp(b, t2) - Vector3(0, sin(t2 * PI) * 0.25, 0)
			var m := (pa + pb) * 0.5 - Vector3(0, 0.2, 0)
			var cor: Color = CORES_VIVAS[k % CORES_VIVAS.size()]
			e._quad(pa, pb, m, m, cor)
			e._quad(pb, pa, m, m, cor.darkened(0.15))
	# luminárias (placas claras no teto)
	for x: float in [-2.0, 1.5]:
		e.caixa(Vector3(x, H - 0.04, 0.0), Vector3(1.2, 0.04, 0.3), Color(1.0, 1.0, 0.96, 0.5))


## Carretilha: dois discos com o miolo (linha enrolada) entre eles e o cabo.
func _carretilha(c: Vector3, eixo: Vector3, r: float, cor: Color) -> void:
	var lado_cor := Color(cor, 0.5)
	_cil(c - eixo * 0.035, r, 0.012, lado_cor, 10, eixo)
	_cil(c + eixo * 0.023, r, 0.012, lado_cor, 10, eixo)
	_cil(c - eixo * 0.023, r * 0.62, 0.046, Color(0.95, 0.95, 0.92), 10, eixo, false)   # linha branca enrolada
	n_carretilhas += 1
