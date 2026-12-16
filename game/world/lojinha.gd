extends RefCounted
## D-272: lojinhas de bairro (bar, padaria, borracharia, açaí, bar do morro,
## mercadinho): casinha térrea de 6,5 × 5,5 m com a porta de aço enrolada lá
## em cima (o vão aberto para a rua), letreiro de caixa de luz em cima da
## porta (acende à noite), e dentro e na calçada as coisas de cada uma.
##
## Leve: todas as lojinhas do mapa viram 3 desenhos (estrutura com o material
## das casas, dentro com a luz própria da Loja de Pipa e os letreiros numa
## imagem só). Paredes, balcões, mesas e pilhas de pneu são obstáculos (a
## linha bate e o boneco não atravessa); o vão da porta fica livre.

const CasaEstilo := preload("res://game/world/casa_estilo.gd")
const LETREIROS := "res://assets/lojinhas/letreiros.png"
const TIPOS := ["bar", "padaria", "borracharia", "acai", "bar_morro", "mercadinho"]   ## a linha do letreiro na imagem

const W := 6.5     ## largura (x local)
const D := 5.5     ## fundo (z local); a porta olha para +z
const H := 3.2     ## pé-direito
const ALTO := 4.0  ## com a platibanda
const VAO := Vector2(-2.6, 1.4)   ## x do vão da porta (4 m)
const VAO_H := 2.6
const FRENTE_LIVRE := 1.6   ## m de calçada na frente (mesas, banco, pneus)

## [parede de fora, barrado, dentro (fundo), dentro (lados)]
const CORES := {
	"bar": [Color(0.98, 0.84, 0.25), Color(0.12, 0.5, 0.25), Color(0.95, 0.92, 0.82), Color(0.3, 0.62, 0.4)],
	"padaria": [Color(0.96, 0.9, 0.78), Color(0.55, 0.32, 0.16), Color(0.98, 0.94, 0.86), Color(0.92, 0.78, 0.55)],
	"borracharia": [Color(0.2, 0.42, 0.8), Color(0.98, 0.8, 0.1), Color(0.78, 0.78, 0.76), Color(0.62, 0.64, 0.66)],
	"acai": [Color(0.55, 0.22, 0.65), Color(0.95, 0.45, 0.75), Color(0.96, 0.9, 0.98), Color(0.7, 0.45, 0.8)],
	"bar_morro": [Color(0.86, 0.25, 0.22), Color(0.98, 0.82, 0.2), Color(0.95, 0.9, 0.8), Color(0.9, 0.55, 0.3)],
	"mercadinho": [Color(0.92, 0.95, 0.98), Color(0.15, 0.4, 0.75), Color(0.97, 0.97, 0.95), Color(0.75, 0.85, 0.95)],
}

var e        ## o construtor da vez (ext ou den)
var ext      ## CasaEstilo de fora
var den      ## CasaEstilo de dentro (luz própria)
var st_let := SurfaceTool.new()
var caixas: Array = []   ## [centro local, tamanho] (obstáculos)
var _rng := RandomNumberGenerator.new()

## os acumulados do mapa (todas as lojinhas)
var _ext_total := SurfaceTool.new()
var _den_total := SurfaceTool.new()
var _let_total := SurfaceTool.new()
var n := 0


func _init() -> void:
	_ext_total.begin(Mesh.PRIMITIVE_TRIANGLES)
	_den_total.begin(Mesh.PRIMITIVE_TRIANGLES)
	_let_total.begin(Mesh.PRIMITIVE_TRIANGLES)


## Uma lojinha com o chão em `base` e a porta virada para `para_rua` (um dos
## eixos). Devolve {"tipo", "caixas" (obstáculos no mundo: [centro, tamanho]),
## "atendente" ([lugar, para onde olha]), "bicicleta" ([lugar, frente, lado da
## parede]), "cachorro" (lugar), "centro"}.
func fazer(tipo: String, base: Vector3, para_rua: Vector3) -> Dictionary:
	_rng.seed = int(absf(base.x) * 31.0 + absf(base.z) * 17.0) + TIPOS.find(tipo)
	ext = CasaEstilo.new()
	den = CasaEstilo.new()
	st_let = SurfaceTool.new()
	st_let.begin(Mesh.PRIMITIVE_TRIANGLES)
	caixas = []
	e = ext
	var cores: Array = CORES.get(tipo, CORES["bar"])
	_predio(tipo, cores)
	_letreiro(tipo)
	match tipo:
		"bar", "bar_morro":
			_bar()
		"padaria":
			_padaria()
		"borracharia":
			_borracharia()
		"acai":
			_acai()
		_:
			_mercadinho()
	var ang := atan2(para_rua.x, para_rua.z)   # o +z local vira `para_rua`
	var xf := Transform3D(Basis(Vector3.UP, ang), base)
	_ext_total.append_from(ext.malha(), 0, xf)
	_den_total.append_from(den.malha(), 0, xf)
	_let_total.append_from(st_let.commit(), 0, xf)
	var mundo: Array = []
	for c in caixas:
		var t: Vector3 = c[1]
		var tw := (xf.basis * t).abs()
		mundo.append([xf * (c[0] as Vector3), tw])
	n += 1
	var atend := Vector3(-1.2, 0.06, -1.55)
	var olha := Vector3(-1.2, 0.06, 3.0)
	if tipo == "borracharia":
		atend = Vector3(0.6, 0.06, 1.9)
		olha = Vector3(2.5, 0.06, 6.0)
	elif tipo == "mercadinho":
		atend = Vector3(-1.9, 0.06, -0.85)
		olha = Vector3(-1.9, 0.06, 4.0)
	return {"tipo": tipo, "caixas": mundo, "centro": base, "frente": para_rua,
		"atendente": [xf * atend, xf * olha],
		"bicicleta": [xf * Vector3(W * 0.5 + 0.38, 0.0, 0.4), xf.basis * Vector3(0.0, 0.0, 1.0), xf.basis * Vector3(-1.0, 0.0, 0.0)],
		"cachorro": xf * (Vector3(-0.4, 0.0, D * 0.5 + 1.0) if tipo == "borracharia" else Vector3(-W * 0.5 + 0.4, 0.0, D * 0.5 + 1.05))}


## Os 3 desenhos de todas as lojinhas do mapa.
func fechar(pai: Node3D) -> void:
	if n == 0:
		return
	var no := Node3D.new()
	no.name = "Lojinhas"
	pai.add_child(no)
	var est := MeshInstance3D.new()
	est.name = "LojinhasEstrutura"
	est.mesh = _ext_total.commit()
	est.material_override = CasaEstilo.material()
	no.add_child(est)
	var dn := MeshInstance3D.new()
	dn.name = "LojinhasDentro"
	dn.mesh = _den_total.commit()
	var md := ShaderMaterial.new()
	md.shader = load("res://game/world/shaders/loja_dentro.gdshader")
	dn.material_override = md
	dn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(dn)
	var lt := MeshInstance3D.new()
	lt.name = "LojinhasLetreiro"
	lt.mesh = _let_total.commit()
	var ml := StandardMaterial3D.new()
	ml.albedo_texture = load(LETREIROS) if ResourceLoader.exists(LETREIROS) else null
	ml.roughness = 0.5
	ml.emission_enabled = true   # caixa de luz: acende à noite (Bairro.acender_noite)
	ml.emission = Color.WHITE
	ml.emission_texture = ml.albedo_texture
	ml.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	ml.emission_energy_multiplier = 0.0
	lt.material_override = ml
	lt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(lt)


# ---------------- peças ----------------

func _cx(c: Vector3, t: Vector3, cor: Color, obst := false) -> void:
	e.caixa(c, t, cor)
	if obst:
		caixas.append([c, t])


## Cilindro de pé (centro da base em c), n lados, com tampa.
func _cil(c: Vector3, r: float, h: float, cor: Color, lados := 10) -> void:
	for k in lados:
		var a1 := TAU * k / lados
		var a2 := TAU * (k + 1) / lados
		var p1 := c + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		var p2 := c + Vector3(cos(a2) * r, 0.0, sin(a2) * r)
		var up := Vector3(0.0, h, 0.0)
		e._quad(p2, p1, p1 + up, p2 + up, cor.darkened(0.1 * absf(sin(a1 * 0.5))))
		e._quad(c + up, p2 + up, p1 + up, p1 + up, cor.lightened(0.06))


## Pneu deitado (com o furo escuro em cima).
func _pneu(c: Vector3) -> void:
	_cil(c, 0.33, 0.21, Color(0.1, 0.1, 0.11, 0.5), 12)
	_cil(c + Vector3(0.0, 0.212, 0.0), 0.17, 0.004, Color(0.02, 0.02, 0.02, 0.5), 10)


## Pneu em pé (eixo x), encostado.
func _pneu_em_pe(c: Vector3) -> void:
	var lados := 12
	var r := 0.33
	var l := 0.21
	for k in lados:
		var a1 := TAU * k / lados
		var a2 := TAU * (k + 1) / lados
		var p1 := c + Vector3(0.0, r + sin(a1) * r, cos(a1) * r)
		var p2 := c + Vector3(0.0, r + sin(a2) * r, cos(a2) * r)
		var dx := Vector3(l * 0.5, 0.0, 0.0)
		e._quad(p1 - dx, p2 - dx, p2 + dx, p1 + dx, Color(0.1, 0.1, 0.11, 0.5))
		e._quad(p2 - dx, p1 - dx, p1 + dx, p2 + dx, Color(0.1, 0.1, 0.11, 0.5))
		for s: float in [-1.0, 1.0]:
			var m := c + Vector3(s * l * 0.5, r, 0.0)
			var q1 := p1 + dx * s
			var q2 := p2 + dx * s
			e._quad(m, q1, q2, m, Color(0.05, 0.05, 0.05, 0.5))
			e._quad(m, q2, q1, m, Color(0.05, 0.05, 0.05, 0.5))


func _predio(tipo: String, cores: Array) -> void:
	var hw := W * 0.5
	var hd := D * 0.5
	var esp := 0.2
	var fora: Color = cores[0]
	var barra: Color = cores[1]
	e = den
	_cx(Vector3(0.0, H * 0.5, -hd + esp * 0.5), Vector3(W, H, esp), cores[2], true)
	_cx(Vector3(-hw + esp * 0.5, H * 0.5, 0.0), Vector3(esp, H, D), cores[3], true)
	_cx(Vector3(hw - esp * 0.5, H * 0.5, 0.0), Vector3(esp, H, D), cores[3], true)
	var fe := VAO.x + hw
	_cx(Vector3(-hw + fe * 0.5, H * 0.5, hd - esp * 0.5), Vector3(fe, H, esp), cores[3], true)
	var fd := hw - VAO.y
	_cx(Vector3(VAO.y + fd * 0.5, H * 0.5, hd - esp * 0.5), Vector3(fd, H, esp), cores[3], true)
	_cx(Vector3((VAO.x + VAO.y) * 0.5, (VAO_H + H) * 0.5, hd - esp * 0.5), Vector3(VAO.y - VAO.x, H - VAO_H, esp), cores[3], true)
	var piso := Color(0.82, 0.8, 0.76, 0.1) if tipo != "borracharia" else Color(0.5, 0.5, 0.49, 0.2)
	e.caixa(Vector3(0.0, 0.03, 0.0), Vector3(W - 0.4, 0.06, D - 0.4), piso)
	e.caixa(Vector3(0.0, H - 0.01, 0.0), Vector3(W - 0.4, 0.02, D - 0.4), Color(0.96, 0.95, 0.92), true)   # forro
	for x: float in [-1.4, 1.4]:   # lâmpadas tubulares
		e.caixa(Vector3(x, H - 0.05, -0.4), Vector3(1.2, 0.05, 0.1), Color(1.0, 1.0, 0.95, 0.4))
	e = ext
	# a casca de fora: pintura, barrado e platibanda (um dedo para fora das paredes de dentro)
	var fz := hd + 0.02
	for r in [[-hw - 0.02, VAO.x], [VAO.y, hw + 0.02]]:
		var x0: float = r[0]
		var x1: float = r[1]
		e.caixa(Vector3((x0 + x1) * 0.5, H * 0.5, fz - 0.05), Vector3(x1 - x0, H, 0.1), fora)
		e.caixa(Vector3((x0 + x1) * 0.5, 0.4, fz), Vector3(x1 - x0, 0.8, 0.06), barra)
	e.caixa(Vector3((VAO.x + VAO.y) * 0.5, (VAO_H + H) * 0.5, fz - 0.05), Vector3(VAO.y - VAO.x, H - VAO_H, 0.1), fora)
	for s: float in [-1.0, 1.0]:
		e.caixa(Vector3(s * (hw + 0.02 - 0.05), H * 0.5, 0.0), Vector3(0.1, H, D + 0.04), fora)
		e.caixa(Vector3(s * (hw + 0.02), 0.4, 0.0), Vector3(0.06, 0.8, D + 0.04), barra)
	e.caixa(Vector3(0.0, H * 0.5, -hd - 0.02 + 0.05), Vector3(W + 0.04, H, 0.1), fora)
	# laje e platibanda (o letreiro fica na frente da platibanda)
	e.caixa(Vector3(0.0, H + 0.08, 0.0), Vector3(W + 0.2, 0.16, D + 0.2), Color(0.93, 0.92, 0.88), true, CasaEstilo.piso_da_laje(Vector3(1.0, 0.0, 3.0)))
	caixas.append([Vector3(0.0, H + 0.08, 0.0), Vector3(W + 0.2, 0.16, D + 0.2)])
	for s: float in [-1.0, 1.0]:
		e.caixa(Vector3(0.0, (H + 0.16 + ALTO) * 0.5, s * (hd + 0.02)), Vector3(W + 0.2, ALTO - H - 0.16, 0.16), fora.darkened(0.06))
		e.caixa(Vector3(s * (hw + 0.02), (H + 0.16 + ALTO) * 0.5, 0.0), Vector3(0.16, ALTO - H - 0.16, D + 0.2), fora.darkened(0.06))
	if _rng.randf() < 0.7:
		e._caixa_dagua(Vector3(1.6, H + 0.16, -1.4))
	# porta de aço enrolada e as guias
	e.caixa(Vector3((VAO.x + VAO.y) * 0.5, VAO_H + 0.17, hd + 0.2), Vector3(VAO.y - VAO.x + 0.2, 0.34, 0.34), Color(0.6, 0.62, 0.66, 0.5))
	for x: float in [VAO.x, VAO.y]:
		e.caixa(Vector3(x, VAO_H * 0.5, hd + 0.08), Vector3(0.08, VAO_H, 0.1), Color(0.52, 0.54, 0.58, 0.5))
	# calçada na frente e soleira
	e.caixa(Vector3(0.0, 0.04, hd + FRENTE_LIVRE * 0.5 + 0.05), Vector3(W + 0.6, 0.08, FRENTE_LIVRE + 0.1), CasaEstilo.CALCADA)
	e.caixa(Vector3((VAO.x + VAO.y) * 0.5, 0.03, hd - 0.1), Vector3(VAO.y - VAO.x, 0.06, 0.24), CasaEstilo.CIMENTO)


## O letreiro (caixa de luz) na frente da platibanda, em cima da porta.
func _letreiro(tipo: String) -> void:
	var k := maxi(0, TIPOS.find(tipo))
	var v0 := k * 160.0 / 1024.0
	var v1 := (k + 1) * 160.0 / 1024.0
	var z := D * 0.5 + 0.2
	var y0 := VAO_H + 0.42
	var y1 := ALTO - 0.04
	var x0 := -W * 0.5 + 0.1
	var x1 := W * 0.5 - 0.1
	# a caixa (moldura) e a face com a imagem
	e.caixa(Vector3(0.0, (y0 + y1) * 0.5, z - 0.08), Vector3(x1 - x0 + 0.12, y1 - y0 + 0.12, 0.16), Color(0.15, 0.15, 0.16, 0.5))
	var pts := [Vector3(x0, y0, z + 0.005), Vector3(x1, y0, z + 0.005), Vector3(x1, y1, z + 0.005), Vector3(x0, y1, z + 0.005)]
	var uvs := [Vector2(0.0, v1), Vector2(1.0, v1), Vector2(1.0, v0), Vector2(0.0, v0)]
	st_let.set_normal(Vector3(0.0, 0.0, 1.0))
	for i in [0, 2, 1, 0, 3, 2]:
		st_let.set_uv(uvs[i])
		st_let.add_vertex(pts[i])


## Vitrine de vidro (o que tem dentro aparece): fundo, cantoneiras e o tampo
## de vidro fino. `c` = o meio do fundo.
func _estufa(c: Vector3, t: Vector3) -> void:
	var metal := Color(0.75, 0.76, 0.78, 0.5)
	e.caixa(c + Vector3(0.0, 0.015, 0.0), Vector3(t.x, 0.03, t.z), metal)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			e.caixa(c + Vector3(sx * (t.x * 0.5 - 0.015), t.y * 0.5, sz * (t.z * 0.5 - 0.015)), Vector3(0.03, t.y, 0.03), metal)
	e.caixa(c + Vector3(0.0, t.y, 0.0), Vector3(t.x, 0.02, t.z), Color(0.82, 0.9, 0.95, 0.4))


## Mesa de plástico com 4 cadeiras (na calçada).
func _mesa_plastico(c: Vector3, cor: Color) -> void:
	var branco := Color(0.95, 0.95, 0.94, 0.5)
	e.caixa(c + Vector3(0.0, 0.72, 0.0), Vector3(0.72, 0.04, 0.72), cor)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			e.caixa(c + Vector3(sx * 0.3, 0.36, sz * 0.3), Vector3(0.04, 0.72, 0.04), cor)
	caixas.append([c + Vector3(0.0, 0.37, 0.0), Vector3(0.74, 0.74, 0.74)])
	var dirs := [Vector3(0.62, 0, 0), Vector3(-0.62, 0, 0), Vector3(0, 0, 0.62), Vector3(0, 0, -0.62)]
	for i in 4:
		var d: Vector3 = dirs[i]
		var p := c + d
		var cc := branco if i % 2 == 0 else cor
		e.caixa(p + Vector3(0.0, 0.44, 0.0), Vector3(0.42, 0.04, 0.42), cc)
		var atras := d.normalized() * 0.2
		e.caixa(p + atras + Vector3(0.0, 0.68, 0.0), Vector3(0.42 if absf(d.z) > 0.0 else 0.04, 0.46, 0.04 if absf(d.z) > 0.0 else 0.42), cc)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				e.caixa(p + Vector3(sx * 0.17, 0.22, sz * 0.17), Vector3(0.035, 0.44, 0.035), cc)


## Prateleira na parede do fundo (3 tábuas) com coisas coloridas.
func _prateleira_fundo(x0: float, x1: float, cores_coisas: Array, alto_coisa := 0.24) -> void:
	var z := -D * 0.5 + 0.38
	for k in 3:
		var y := 1.0 + k * 0.5
		e.caixa(Vector3((x0 + x1) * 0.5, y, z), Vector3(x1 - x0, 0.04, 0.34), Color(0.5, 0.33, 0.2, 0.6))
		var x := x0 + 0.08
		while x < x1 - 0.08:
			var cor: Color = cores_coisas[_rng.randi() % cores_coisas.size()]
			e.caixa(Vector3(x, y + 0.02 + alto_coisa * 0.5, z + _rng.randf_range(-0.05, 0.05)), Vector3(0.08, alto_coisa * _rng.randf_range(0.8, 1.1), 0.08), cor)
			x += _rng.randf_range(0.11, 0.16)
	for x: float in [x0, x1]:
		e.caixa(Vector3(x, 1.5, z), Vector3(0.04, 1.4, 0.34), Color(0.45, 0.3, 0.18, 0.6))


## Balcão ao longo de x (em z0), com tampo de madeira.
func _balcao(x0: float, x1: float, z0: float, frente_cor: Color) -> void:
	e.caixa(Vector3((x0 + x1) * 0.5, 0.5, z0), Vector3(x1 - x0, 1.0, 0.6), frente_cor)
	e.caixa(Vector3((x0 + x1) * 0.5, 1.03, z0), Vector3(x1 - x0 + 0.08, 0.06, 0.7), Color(0.35, 0.22, 0.13, 0.6))
	caixas.append([Vector3((x0 + x1) * 0.5, 0.55, z0), Vector3(x1 - x0, 1.1, 0.7)])


func _banquinho(c: Vector3, cor: Color) -> void:
	_cil(c, 0.03, 0.7, Color(0.6, 0.6, 0.62, 0.5), 6)
	_cil(c + Vector3(0.0, 0.7, 0.0), 0.18, 0.06, cor, 10)


func _bar() -> void:
	e = den
	_balcao(-2.9, 0.6, -0.9, Color(0.86, 0.86, 0.82, 0.1))
	_estufa(Vector3(-1.6, 1.06, -0.9), Vector3(1.0, 0.38, 0.5))   # estufa de salgado
	for k in 6:
		e.caixa(Vector3(-1.95 + k * 0.14, 1.12, -0.9), Vector3(0.1, 0.07, 0.1), Color(0.85, 0.55, 0.2, 0.5))
	_prateleira_fundo(-2.9, 0.2, [Color(0.15, 0.5, 0.2, 0.4), Color(0.45, 0.25, 0.1, 0.4), Color(0.85, 0.85, 0.8, 0.4), Color(0.8, 0.15, 0.12, 0.5)], 0.28)
	# freezer horizontal
	e.caixa(Vector3(2.1, 0.45, -2.1), Vector3(1.4, 0.9, 0.7), Color(0.95, 0.95, 0.96, 0.5))
	e.caixa(Vector3(2.1, 0.92, -2.1), Vector3(1.42, 0.05, 0.72), Color(0.85, 0.12, 0.12, 0.5))
	caixas.append([Vector3(2.1, 0.47, -2.1), Vector3(1.4, 0.95, 0.7)])
	# TV na parede do lado e um relógio
	e.caixa(Vector3(-W * 0.5 + 0.25, 2.4, 0.8), Vector3(0.08, 0.55, 0.95), Color(0.05, 0.05, 0.06, 0.4))
	e.caixa(Vector3(0.6, 2.5, -D * 0.5 + 0.22), Vector3(0.36, 0.36, 0.04), Color(0.98, 0.98, 0.96, 0.5))
	for x: float in [-2.3, -1.4, -0.5]:
		_banquinho(Vector3(x, 0.06, -0.25), Color(0.85, 0.15, 0.12, 0.5))
	# mesa de sinuca
	e.caixa(Vector3(1.6, 0.8, 0.6), Vector3(1.0, 0.08, 1.8), Color(0.1, 0.5, 0.25, 0.5))
	e.caixa(Vector3(1.6, 0.4, 0.6), Vector3(0.8, 0.75, 1.6), Color(0.35, 0.2, 0.1, 0.6))
	caixas.append([Vector3(1.6, 0.42, 0.6), Vector3(1.0, 0.85, 1.8)])
	e = ext
	# na calçada: duas mesas de plástico e engradados empilhados
	_mesa_plastico(Vector3(-1.6, 0.08, D * 0.5 + 0.85), Color(0.95, 0.85, 0.15, 0.5))
	_mesa_plastico(Vector3(1.3, 0.08, D * 0.5 + 0.85), Color(0.92, 0.2, 0.15, 0.5))
	for k in 3:   # do lado de fora, na parede do lado
		_cx(Vector3(W * 0.5 + 0.35, 0.17 + k * 0.32, -1.7), Vector3(0.36, 0.3, 0.45), Color(0.95, 0.75, 0.1, 0.5) if k % 2 == 0 else Color(0.85, 0.15, 0.1, 0.5))
	caixas.append([Vector3(W * 0.5 + 0.35, 0.5, -1.7), Vector3(0.4, 1.0, 0.5)])


func _padaria() -> void:
	e = den
	# vitrine de pães (balcão com vidro em cima) e o caixa
	e.caixa(Vector3(-0.9, 0.45, -0.7), Vector3(3.4, 0.9, 0.7), Color(0.55, 0.32, 0.18, 0.6))
	_estufa(Vector3(-0.9, 0.9, -0.7), Vector3(3.4, 0.5, 0.66))
	caixas.append([Vector3(-0.9, 0.7, -0.7), Vector3(3.4, 1.4, 0.7)])
	for k in 14:
		var x := -2.45 + k * 0.22
		e.caixa(Vector3(x, 0.98, -0.75 + (0.12 if k % 2 == 0 else -0.1)), Vector3(0.18, 0.08, 0.1), Color(0.82, 0.55, 0.25, 0.5))
	e.caixa(Vector3(1.5, 1.0, -0.7), Vector3(0.5, 0.2, 0.4), Color(0.2, 0.2, 0.22, 0.5))   # caixa registradora
	# cestos de pão na parede do fundo
	for k in 3:
		var y := 1.05 + k * 0.5
		e.caixa(Vector3(-0.8, y, -D * 0.5 + 0.4), Vector3(3.6, 0.05, 0.4), Color(0.5, 0.33, 0.2, 0.6))
		for j in 5:
			var x := -2.3 + j * 0.75
			e.caixa(Vector3(x, y + 0.1, -D * 0.5 + 0.4), Vector3(0.6, 0.16, 0.32), Color(0.75, 0.55, 0.3, 0.6))
			e.caixa(Vector3(x, y + 0.2, -D * 0.5 + 0.4), Vector3(0.5, 0.08, 0.24), Color(0.88, 0.62, 0.3, 0.5))
	# máquina de café e o balcão do cafezinho
	e.caixa(Vector3(2.4, 0.5, -1.9), Vector3(1.0, 1.0, 0.6), Color(0.9, 0.9, 0.88, 0.1))
	e.caixa(Vector3(2.4, 1.25, -1.95), Vector3(0.55, 0.5, 0.4), Color(0.7, 0.7, 0.72, 0.5))
	caixas.append([Vector3(2.4, 0.55, -1.9), Vector3(1.0, 1.1, 0.6)])
	for x: float in [1.8, 2.5]:
		_banquinho(Vector3(x, 0.06, -1.2), Color(0.55, 0.32, 0.16, 0.6))
	e = ext
	# na calçada: banco de madeira e a lousa "pão quentinho"
	e.caixa(Vector3(1.4, 0.45, D * 0.5 + 0.7), Vector3(1.6, 0.06, 0.4), Color(0.55, 0.35, 0.2, 0.6))
	for x: float in [0.75, 2.05]:
		e.caixa(Vector3(x, 0.22, D * 0.5 + 0.7), Vector3(0.06, 0.44, 0.36), Color(0.45, 0.28, 0.16, 0.6))
	caixas.append([Vector3(1.4, 0.25, D * 0.5 + 0.7), Vector3(1.6, 0.5, 0.4)])
	e.caixa(Vector3(-1.9, 0.55, D * 0.5 + 0.9), Vector3(0.6, 0.85, 0.05), Color(0.08, 0.1, 0.09, 0.5))
	e.caixa(Vector3(-1.9, 0.55, D * 0.5 + 0.93), Vector3(0.66, 0.91, 0.02), Color(0.5, 0.33, 0.2, 0.6))
	e.caixa(Vector3(-1.9, 0.7, D * 0.5 + 0.88), Vector3(0.42, 0.04, 0.01), Color(0.95, 0.95, 0.9, 0.5))
	e.caixa(Vector3(-1.9, 0.55, D * 0.5 + 0.88), Vector3(0.36, 0.04, 0.01), Color(0.95, 0.9, 0.4, 0.5))
	caixas.append([Vector3(-1.9, 0.45, D * 0.5 + 0.9), Vector3(0.7, 0.9, 0.3)])


func _borracharia() -> void:
	e = den
	# bancada com ferramentas no fundo e pneus na parede do lado
	e.caixa(Vector3(-0.6, 0.45, -D * 0.5 + 0.45), Vector3(3.2, 0.9, 0.6), Color(0.45, 0.47, 0.5, 0.5))
	e.caixa(Vector3(-0.6, 0.92, -D * 0.5 + 0.45), Vector3(3.3, 0.05, 0.66), Color(0.4, 0.26, 0.15, 0.6))
	caixas.append([Vector3(-0.6, 0.47, -D * 0.5 + 0.45), Vector3(3.2, 0.95, 0.6)])
	for k in 8:
		var cor: Color = [Color(0.85, 0.1, 0.1, 0.5), Color(0.15, 0.35, 0.8, 0.5), Color(0.2, 0.2, 0.2, 0.5), Color(0.95, 0.75, 0.1, 0.5)][k % 4]
		e.caixa(Vector3(-2.0 + k * 0.38, 1.0, -D * 0.5 + 0.4), Vector3(0.22, 0.1, 0.14), cor)
	e.caixa(Vector3(-0.6, 1.8, -D * 0.5 + 0.12), Vector3(2.4, 1.0, 0.03), Color(0.75, 0.6, 0.4, 0.6))   # painel de ferramentas
	for k in 10:
		e.caixa(Vector3(-1.6 + k * 0.22, 1.8 + (0.2 if k % 2 == 0 else -0.15), -D * 0.5 + 0.15), Vector3(0.04, 0.3, 0.03), Color(0.3, 0.3, 0.32, 0.5))
	for k in 4:
		_pneu_em_pe(Vector3(-W * 0.5 + 0.32, 0.06, 1.2 - k * 0.42))
	caixas.append([Vector3(-W * 0.5 + 0.32, 0.4, 0.55), Vector3(0.3, 0.8, 1.8)])
	# compressor vermelho
	e.caixa(Vector3(2.4, 0.35, -1.6), Vector3(1.0, 0.5, 0.45), Color(0.85, 0.12, 0.1, 0.5))
	e.caixa(Vector3(2.4, 0.75, -1.6), Vector3(0.4, 0.3, 0.3), Color(0.2, 0.2, 0.22, 0.5))
	caixas.append([Vector3(2.4, 0.45, -1.6), Vector3(1.0, 0.9, 0.5)])
	# pneus soltos no chão e tambores de óleo
	_pneu(Vector3(0.2, 0.06, -1.2))
	_pneu(Vector3(0.25, 0.27, -1.18))
	_pneu_em_pe(Vector3(1.5, 0.06, 0.6))
	for k in 2:
		_cil(Vector3(2.75, 0.06, 0.3 + k * 0.62), 0.29, 0.88, [Color(0.15, 0.35, 0.75, 0.5), Color(0.2, 0.2, 0.22, 0.5)][k], 12)
	caixas.append([Vector3(2.75, 0.5, 0.61), Vector3(0.6, 1.0, 1.24)])
	# macaco jacaré no chão
	e.caixa(Vector3(0.9, 0.14, -0.4), Vector3(0.35, 0.16, 0.9), Color(0.9, 0.15, 0.1, 0.5))
	e = ext
	# na calçada: pilhas de pneus e um pneu em pé encostado
	var pilhas := [Vector3(-2.6, 0.08, D * 0.5 + 0.75), Vector3(2.0, 0.08, D * 0.5 + 0.75), Vector3(2.75, 0.08, D * 0.5 + 0.4)]
	for i in pilhas.size():
		var p: Vector3 = pilhas[i]
		var alt := 3 + (i * 2) % 4
		for k in alt:
			_pneu(p + Vector3(_rng.randf_range(-0.04, 0.04), k * 0.21, _rng.randf_range(-0.04, 0.04)))
		caixas.append([p + Vector3(0.0, alt * 0.105, 0.0), Vector3(0.7, alt * 0.21, 0.7)])
	_pneu_em_pe(Vector3(-1.4, 0.08, D * 0.5 + 0.3))


func _acai() -> void:
	e = den
	_balcao(-2.9, 0.8, -0.8, Color(0.55, 0.22, 0.65, 0.5))
	_estufa(Vector3(-1.2, 1.06, -0.8), Vector3(1.6, 0.3, 0.5))   # vitrine de frutas
	for k in 7:
		e.caixa(Vector3(-1.85 + k * 0.22, 1.11, -0.8), Vector3(0.14, 0.1, 0.14), [Color(0.95, 0.2, 0.25, 0.5), Color(0.98, 0.85, 0.2, 0.5), Color(0.3, 0.8, 0.3, 0.5)][k % 3])
	_prateleira_fundo(-2.9, 0.4, [Color(0.45, 0.1, 0.5, 0.5), Color(0.95, 0.95, 0.95, 0.5), Color(0.98, 0.6, 0.15, 0.5)], 0.2)
	e.caixa(Vector3(2.2, 0.9, -2.15), Vector3(1.0, 1.8, 0.65), Color(0.92, 0.94, 0.97, 0.5))   # freezer de porta de vidro
	e.caixa(Vector3(2.2, 0.95, -1.81), Vector3(0.86, 1.5, 0.02), Color(0.6, 0.75, 0.85, 0.4))
	caixas.append([Vector3(2.2, 0.9, -2.15), Vector3(1.0, 1.8, 0.65)])
	for x: float in [-2.2, -1.2, -0.2]:
		_banquinho(Vector3(x, 0.06, -0.15), Color(0.98, 0.45, 0.75, 0.5))
	e = ext
	_mesa_plastico(Vector3(-1.4, 0.08, D * 0.5 + 0.85), Color(0.55, 0.22, 0.65, 0.5))
	_mesa_plastico(Vector3(1.4, 0.08, D * 0.5 + 0.85), Color(0.95, 0.95, 0.94, 0.5))


func _mercadinho() -> void:
	e = den
	_balcao(-2.9, -0.9, -0.2, Color(0.15, 0.4, 0.75, 0.5))
	for k in 2:
		var x := -0.3 + k * 1.6
		for j in 3:
			e.caixa(Vector3(x, 0.4 + j * 0.45, -1.2), Vector3(1.2, 0.04, 0.6), Color(0.7, 0.72, 0.75, 0.5))
			for i in 8:
				e.caixa(Vector3(x - 0.5 + i * 0.14, 0.52 + j * 0.45, -1.2 + _rng.randf_range(-0.15, 0.15)), Vector3(0.1, 0.2, 0.1),
					[Color(0.9, 0.2, 0.15, 0.5), Color(0.98, 0.85, 0.2, 0.5), Color(0.2, 0.55, 0.9, 0.5), Color(0.95, 0.95, 0.95, 0.5)][(i + j) % 4])
		caixas.append([Vector3(x, 0.75, -1.2), Vector3(1.2, 1.5, 0.6)])
	_prateleira_fundo(-2.9, 2.9, [Color(0.9, 0.2, 0.15, 0.5), Color(0.98, 0.85, 0.2, 0.5), Color(0.2, 0.55, 0.9, 0.5), Color(0.3, 0.7, 0.3, 0.5)], 0.22)
	e = ext
	# caixotes de frutas na calçada
	for k in 4:
		var x := -2.5 + k * 0.6 + (0.0 if k < 2 else 3.0)
		e.caixa(Vector3(x, 0.32, D * 0.5 + 0.5), Vector3(0.5, 0.5, 0.4), Color(0.6, 0.42, 0.25, 0.6))
		e.caixa(Vector3(x, 0.6, D * 0.5 + 0.5), Vector3(0.44, 0.08, 0.34), [Color(0.95, 0.2, 0.15, 0.5), Color(0.98, 0.7, 0.1, 0.5), Color(0.3, 0.75, 0.25, 0.5), Color(0.98, 0.9, 0.3, 0.5)][k])
	caixas.append([Vector3(-2.2, 0.35, D * 0.5 + 0.5), Vector3(1.2, 0.7, 0.45)])
	caixas.append([Vector3(1.6, 0.35, D * 0.5 + 0.5), Vector3(1.2, 0.7, 0.45)])
