extends Node3D
## D-127: bicicleta, moto e carro. Modelo próprio (peças simples, leves no
## celular), rodas que giram e esterçam, e dois jeitos de andar:
##  - dirigido pelo jogador: modelo de bicicleta (entre-eixos), acelera,
##    freia, dá ré, colide com o mundo sólido (o mesmo do andador) e com os
##    outros veículos;
##  - no trânsito: segue a faixa (Trafego), para quando tem alguém na frente.

const CARRO := "carro"
const MOTO := "moto"
const BICICLETA := "bicicleta"

## parâmetros de cada tipo
const PARAM := {
	"carro": {"vmax": 13.0, "re": 4.0, "acel": 3.5, "freio": 8.0, "eixos": 2.5, "esterco": 0.6, "raio": 0.95, "circulos": [-0.95, 0.95], "roda": 0.32},
	"moto": {"vmax": 15.0, "re": 1.5, "acel": 4.5, "freio": 9.0, "eixos": 1.4, "esterco": 0.55, "raio": 0.45, "circulos": [0.0], "roda": 0.31},
	"bicicleta": {"vmax": 6.5, "re": 1.0, "acel": 1.8, "freio": 5.0, "eixos": 1.05, "esterco": 0.7, "raio": 0.4, "circulos": [0.0], "roda": 0.34},
}

var tipo := CARRO
var cor := Color(0.8, 0.1, 0.1)
var v := 0.0             ## m/s (negativo = ré)
var rumo := 0.0          ## como rotation.y (frente = -Z)
var volante := 0.0       ## ângulo das rodas da frente (rad)
var inclina := 0.0       ## moto/bicicleta: deita na curva
var parado_na_rua := true   ## estacionado (o jogador pode pegar)
var com_jogador := false
var no_transito := false
var _rodas: Array = []   ## [Node3D, frente (bool)]
var _pedal: Node3D
var _giro_roda := 0.0
var _corpo: Node3D


func construir(p_tipo: String, p_cor: Color) -> void:
	tipo = p_tipo
	cor = p_cor
	for f in get_children():
		f.queue_free()
	_rodas.clear()
	_corpo = Node3D.new()
	add_child(_corpo)
	match tipo:
		CARRO:
			_carro()
		MOTO:
			_moto()
		_:
			_bicicleta()


func param(chave: String) -> float:
	return float(PARAM[tipo][chave])


func frente() -> Vector3:
	return Vector3(-sin(rumo), 0.0, -cos(rumo))


## Onde o jogador senta (e para onde olham os pés e as mãos).
func assento() -> Vector3:
	match tipo:
		CARRO:
			return _corpo.global_transform * Vector3(-0.38, 0.55, 0.15)
		MOTO:
			return _corpo.global_transform * Vector3(0.0, 0.82, 0.18)
	return _corpo.global_transform * Vector3(0.0, 0.95, 0.28)


func guidao() -> Vector3:
	match tipo:
		CARRO:
			return _corpo.global_transform * Vector3(-0.38, 0.95, -0.35)
		MOTO:
			return _corpo.global_transform * Vector3(0.22, 1.0, -0.5)
	return _corpo.global_transform * Vector3(0.22, 1.05, -0.38)


## Pés: na bicicleta, nos pedais (girando); na moto, nas pedaleiras.
func pes() -> Array:
	if tipo == BICICLETA and _pedal != null:
		var a := _pedal.rotation.x
		var c := _corpo.global_transform * Vector3(0.0, 0.32, 0.02)
		var b := _corpo.global_basis
		return [c + b * Vector3(-0.15, -sin(a) * 0.17, cos(a) * 0.17), c + b * Vector3(0.15, sin(a) * 0.17, -cos(a) * 0.17)]
	return [_corpo.global_transform * Vector3(-0.22, 0.32, 0.0), _corpo.global_transform * Vector3(0.22, 0.32, 0.0)]


## Dirigindo: acel (-1..1: para trás freia e depois dá ré), virar (-1..1).
## mundo: colisão com casas, muros, postes e limites; outros: veículos.
func dirigir(acel: float, virar: float, dt: float, mundo: MundoSolido, outros: Array) -> void:
	if dt <= 0.0:
		return
	var vmax := param("vmax")
	if acel > 0.05:
		if v < -0.1:
			v = move_toward(v, 0.0, param("freio") * dt)
		else:
			v = move_toward(v, vmax * acel, param("acel") * dt)
	elif acel < -0.05:
		if v > 0.1:
			v = move_toward(v, 0.0, param("freio") * dt)
		else:
			v = move_toward(v, -param("re") * -acel, param("acel") * 0.6 * dt)
	else:
		v = move_toward(v, 0.0, (1.2 if tipo == CARRO else 0.8) * dt)   # roda solto
	# esterço: menos em alta velocidade (não capota de lado)
	var lim := param("esterco") * lerpf(1.0, 0.45, clampf(absf(v) / vmax, 0.0, 1.0))
	volante = move_toward(volante, -virar * lim, 2.5 * dt)
	rumo += v / param("eixos") * tan(volante) * dt
	var passo := frente() * v * dt
	var n := maxi(1, ceili(passo.length() / 0.1))
	var bateu := false
	for k in n:
		position += passo / n
		if mundo != null:
			for c in PARAM[tipo]["circulos"]:
				var centro := position + frente() * float(c)
				var c2 := Vector2(centro.x, centro.z)
				var novo := mundo.empurrar(c2, param("raio"), 0.0, 0.02, 1.4)   # não sobe degrau nem escada
				if novo.distance_to(c2) > 1e-4:
					position += Vector3(novo.x - c2.x, 0.0, novo.y - c2.y)
					bateu = true
		for o in outros:
			var ov: Node3D = o
			if ov == self or not is_instance_valid(ov):
				continue
			var d := Vector2(position.x - ov.position.x, position.z - ov.position.z)
			var r := param("raio") + float(ov.get("raio_colisao") if ov.get("raio_colisao") != null else 1.0)
			if d.length() < r and d.length() > 1e-4:
				var sai := d.normalized() * (r - d.length())
				position += Vector3(sai.x, 0.0, sai.y)
				bateu = true
	if bateu:
		v *= 0.35
	position.y = 0.0
	_animar(dt)


## No trânsito: a posição e o rumo vêm da faixa; só anima.
func seguir(pos: Vector3, novo_rumo: float, vel: float, dt: float) -> void:
	var dr := wrapf(novo_rumo - rumo, -PI, PI)
	volante = clampf(dr / maxf(dt, 1e-3) * param("eixos") / maxf(absf(vel), 0.5), -0.6, 0.6)
	position = pos
	rumo = novo_rumo
	v = vel
	_animar(dt)


var raio_colisao: float:
	get:
		return param("raio") + (0.9 if tipo == CARRO else 0.0)


func _animar(dt: float) -> void:
	rotation.y = rumo
	_giro_roda += v / param("roda") * dt
	for r in _rodas:
		var no: Node3D = r[0]
		no.rotation = Vector3(-_giro_roda, volante if bool(r[1]) else 0.0, 0.0)
	if tipo != CARRO:
		# deita na curva como de verdade (aceleração lateral / gravidade)
		var lateral := v * v / param("eixos") * tan(volante)
		inclina = lerpf(inclina, clampf(atan(lateral / 9.8), -0.5, 0.5), 1.0 - exp(-6.0 * dt))
		_corpo.rotation.z = inclina
	if _pedal != null:
		_pedal.rotation.x = _giro_roda * 0.55


# ---------------- modelos (peças simples) ----------------

func _mat(c: Color, rug := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rug
	m.metallic = metal
	return m


func _caixa(pai: Node3D, c: Vector3, t: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.material_override = m
	mi.position = c
	pai.add_child(mi)
	return mi


func _tubo(pai: Node3D, a: Vector3, b: Vector3, raio: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raio
	cil.bottom_radius = raio
	cil.height = a.distance_to(b)
	cil.radial_segments = 8
	cil.rings = 1
	mi.mesh = cil
	mi.material_override = m
	pai.add_child(mi)
	var eixo := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(eixo.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := eixo.cross(ref).normalized()
	mi.transform = Transform3D(Basis(x, eixo, x.cross(eixo)), (a + b) * 0.5)
	return mi


func _roda(pai: Node3D, c: Vector3, raio: float, largura: float, frente_: bool, raios := false) -> void:
	var piv := Node3D.new()
	piv.position = c
	pai.add_child(piv)
	var giro := Node3D.new()   # o eixo da roda é o X local
	piv.add_child(giro)
	var pneu := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = raio * (0.62 if raios else 0.55)
	t.outer_radius = raio
	t.rings = 16
	t.ring_segments = 8
	pneu.mesh = t
	pneu.material_override = _mat(Color(0.06, 0.06, 0.07), 0.9)
	pneu.rotation.z = PI * 0.5
	pneu.scale = Vector3(1.0, largura / (raio * 0.4), 1.0)
	giro.add_child(pneu)
	var aro := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raio * (0.6 if raios else 0.5)
	cil.bottom_radius = cil.top_radius
	cil.height = largura * (0.15 if raios else 0.8)
	cil.radial_segments = 10
	aro.mesh = cil
	aro.material_override = _mat(Color(0.75, 0.76, 0.78), 0.35, 0.8)
	aro.rotation.z = PI * 0.5
	giro.add_child(aro)
	if raios:
		for k in 6:
			var a := TAU * k / 6.0
			_tubo(giro, Vector3.ZERO, Vector3(0.0, cos(a), sin(a)) * raio * 0.58, 0.004, _mat(Color(0.8, 0.8, 0.82), 0.3, 0.9))
	else:
		# marca no aro para ver a roda girando
		_caixa(giro, Vector3(largura * 0.42, raio * 0.3, 0.0), Vector3(0.02, raio * 0.2, raio * 0.2), _mat(Color(0.3, 0.3, 0.32)))
	_rodas.append([giro, frente_])


func _carro() -> void:
	var tinta := _mat(cor, 0.35, 0.3)
	var vidro := _mat(Color(0.12, 0.16, 0.2, 1.0), 0.1, 0.4)
	var preto := _mat(Color(0.08, 0.08, 0.09), 0.8)
	var c := _corpo
	_caixa(c, Vector3(0.0, 0.55, 0.0), Vector3(1.72, 0.55, 3.9), tinta)          # carroceria
	_caixa(c, Vector3(0.0, 0.42, -1.92), Vector3(1.7, 0.32, 0.12), preto)        # para-choque
	_caixa(c, Vector3(0.0, 0.42, 1.92), Vector3(1.7, 0.32, 0.12), preto)
	_caixa(c, Vector3(0.0, 1.06, 0.25), Vector3(1.55, 0.5, 1.95), tinta)         # cabine
	_caixa(c, Vector3(0.0, 1.06, -0.74), Vector3(1.42, 0.42, 0.06), vidro)       # para-brisa
	_caixa(c, Vector3(0.0, 1.06, 1.24), Vector3(1.42, 0.42, 0.06), vidro)
	_caixa(c, Vector3(0.785, 1.07, 0.25), Vector3(0.02, 0.38, 1.7), vidro)        # janelas
	_caixa(c, Vector3(-0.785, 1.07, 0.25), Vector3(0.02, 0.38, 1.7), vidro)
	var farol := _mat(Color(1.0, 0.97, 0.85), 0.2)
	farol.emission_enabled = true
	farol.emission = Color(0.6, 0.58, 0.5)
	_caixa(c, Vector3(0.6, 0.62, -1.96), Vector3(0.32, 0.14, 0.04), farol)
	_caixa(c, Vector3(-0.6, 0.62, -1.96), Vector3(0.32, 0.14, 0.04), farol)
	_caixa(c, Vector3(0.62, 0.66, 1.96), Vector3(0.28, 0.12, 0.04), _mat(Color(0.7, 0.05, 0.05), 0.3))
	_caixa(c, Vector3(-0.62, 0.66, 1.96), Vector3(0.28, 0.12, 0.04), _mat(Color(0.7, 0.05, 0.05), 0.3))
	_caixa(c, Vector3(0.0, 0.5, -1.99), Vector3(0.36, 0.1, 0.02), _mat(Color(0.95, 0.95, 0.95), 0.4))   # placa
	for x in [-0.78, 0.78]:
		_roda(c, Vector3(x, 0.32, -1.25), 0.32, 0.22, true)
		_roda(c, Vector3(x, 0.32, 1.25), 0.32, 0.22, false)


func _moto() -> void:
	var tinta := _mat(cor, 0.3, 0.4)
	var preto := _mat(Color(0.07, 0.07, 0.08), 0.7)
	var cromo := _mat(Color(0.78, 0.79, 0.8), 0.2, 0.95)
	var c := _corpo
	_roda(c, Vector3(0.0, 0.31, -0.7), 0.31, 0.11, true)
	_roda(c, Vector3(0.0, 0.31, 0.7), 0.31, 0.13, false)
	_tubo(c, Vector3(0.0, 0.31, -0.7), Vector3(0.0, 0.95, -0.52), 0.025, cromo)    # garfo
	_tubo(c, Vector3(0.0, 0.31, 0.7), Vector3(0.0, 0.5, 0.05), 0.03, preto)        # balança
	_caixa(c, Vector3(0.0, 0.5, 0.0), Vector3(0.28, 0.32, 0.5), preto)             # motor
	_caixa(c, Vector3(0.0, 0.78, -0.18), Vector3(0.3, 0.2, 0.5), tinta)            # tanque
	_caixa(c, Vector3(0.0, 0.8, 0.32), Vector3(0.26, 0.09, 0.6), preto)            # banco
	_caixa(c, Vector3(0.0, 0.75, 0.6), Vector3(0.24, 0.12, 0.3), tinta)            # rabeta
	_tubo(c, Vector3(-0.32, 1.0, -0.5), Vector3(0.32, 1.0, -0.5), 0.016, cromo)    # guidão
	_tubo(c, Vector3(0.12, 0.42, 0.25), Vector3(0.14, 0.45, 0.85), 0.035, cromo)   # escape
	var farol := _mat(Color(1.0, 0.97, 0.85), 0.2)
	farol.emission_enabled = true
	farol.emission = Color(0.5, 0.48, 0.4)
	_caixa(c, Vector3(0.0, 0.92, -0.62), Vector3(0.14, 0.12, 0.06), farol)


func _bicicleta() -> void:
	var quadro := _mat(cor, 0.35, 0.5)
	var preto := _mat(Color(0.07, 0.07, 0.08), 0.7)
	var c := _corpo
	_roda(c, Vector3(0.0, 0.34, -0.52), 0.34, 0.035, true, true)
	_roda(c, Vector3(0.0, 0.34, 0.52), 0.34, 0.035, false, true)
	var mov := Vector3(0.0, 0.32, 0.02)
	_tubo(c, mov, Vector3(0.0, 0.88, 0.22), 0.018, quadro)                        # selim
	_tubo(c, mov, Vector3(0.0, 0.84, -0.4), 0.02, quadro)                         # diagonal
	_tubo(c, Vector3(0.0, 0.84, 0.18), Vector3(0.0, 0.84, -0.4), 0.018, quadro)    # superior
	_tubo(c, mov, Vector3(0.0, 0.34, 0.52), 0.014, quadro)                        # baixo de trás
	_tubo(c, Vector3(0.0, 0.84, 0.2), Vector3(0.0, 0.34, 0.52), 0.012, quadro)
	_tubo(c, Vector3(0.0, 0.34, -0.52), Vector3(0.0, 1.0, -0.4), 0.016, quadro)    # garfo
	_tubo(c, Vector3(-0.27, 1.02, -0.4), Vector3(0.27, 1.02, -0.4), 0.012, preto)  # guidão
	_caixa(c, Vector3(0.0, 0.92, 0.24), Vector3(0.12, 0.05, 0.24), preto)          # selim
	_pedal = Node3D.new()
	_pedal.position = mov
	c.add_child(_pedal)
	_tubo(_pedal, Vector3(-0.13, 0.0, 0.0), Vector3(0.13, 0.0, 0.0), 0.012, preto)
	_tubo(_pedal, Vector3(-0.13, 0.0, 0.0), Vector3(-0.13, 0.0, 0.17), 0.01, preto)
	_tubo(_pedal, Vector3(0.13, 0.0, 0.0), Vector3(0.13, 0.0, -0.17), 0.01, preto)
