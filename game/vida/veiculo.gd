extends Node3D
## D-127: bicicleta, moto e carro. Modelo próprio (peças simples, leves no
## celular), rodas que giram e esterçam, e dois jeitos de andar:
##  - dirigido pelo jogador: modelo de bicicleta (entre-eixos), acelera,
##    freia, dá ré, colide com o mundo sólido (o mesmo do andador) e com os
##    outros veículos;
##  - no trânsito: segue a faixa (Trafego), para quando tem alguém na frente.

const Bairro := preload("res://game/world/bairro.gd")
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
	position.y = Bairro.chao_y(position.x, position.z)   # D-152: no morro, a ladeira
	_animar(dt)


## No trânsito: a posição e o rumo vêm da faixa; só anima.
func seguir(pos: Vector3, novo_rumo: float, vel: float, dt: float) -> void:
	var dr := wrapf(novo_rumo - rumo, -PI, PI)
	volante = clampf(dr / maxf(dt, 1e-3) * param("eixos") / maxf(absf(vel), 0.5), -0.6, 0.6)
	position = Vector3(pos.x, Bairro.chao_y(pos.x, pos.z), pos.z)
	rumo = novo_rumo
	v = vel
	_animar(dt)


var raio_colisao: float:
	get:
		return param("raio") + (0.9 if tipo == CARRO else 0.0)


func _animar(dt: float) -> void:
	rotation.y = rumo
	if Bairro.no_morro:
		# D-152: na ladeira o veículo inclina junto com a rua
		var fr := Vector3(-sin(rumo), 0.0, -cos(rumo))
		var a := position + fr * 1.4
		var b := position - fr * 1.4
		rotation.x = atan2(Bairro.chao_y(a.x, a.z) - Bairro.chao_y(b.x, b.z), 2.8)
	_giro_roda += v / param("roda") * dt
	for r in _rodas:
		var no: Node3D = r[0]
		var orig: Basis = r[2]
		no.basis = Basis(Vector3.UP, volante if bool(r[1]) else 0.0) * orig * Basis(Vector3.RIGHT, -_giro_roda)
	if tipo != CARRO:
		# deita na curva como de verdade (aceleração lateral / gravidade)
		var lateral := v * v / param("eixos") * tan(volante)
		inclina = lerpf(inclina, clampf(atan(lateral / 9.8), -0.5, 0.5), 1.0 - exp(-6.0 * dt))
		_corpo.rotation.z = inclina
	if _pedal != null:
		_pedal.rotation.x = _giro_roda * 0.55
	if _volante_gira != null:
		_volante_gira.rotation.y = volante * 4.0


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
	_rodas.append([giro, frente_, Basis.IDENTITY])


const CARROS_KENNEY := ["sedan-sports", "race", "hatchback-sports", "sedan", "taxi", "suv", "police", "van"]
var modelo_carro := -1   ## -1 = escolhe pela cor
var _cabine: Node3D
var _volante_no: Node3D
var _volante_gira: Node3D   ## D-139: gira no eixo da coluna (o pai é inclinado)


## D-133: carro de verdade (Car Kit da Kenney, CC0) quando está no jogo;
## senão o carro de peças. Rodas do modelo giram e esterçam.
func _carro_kenney() -> bool:
	var disp: Array = []
	for n in CARROS_KENNEY:
		if ResourceLoader.exists("res://assets/veiculos/%s.glb" % n):
			disp.append(n)
	if disp.is_empty():
		return false
	var idx := modelo_carro if modelo_carro >= 0 else int(absf(cor.r * 97.0 + cor.g * 31.0 + cor.b * 7.0))
	var cena := load("res://assets/veiculos/%s.glb" % disp[idx % disp.size()]) as PackedScene
	if cena == null:
		return false
	var m := cena.instantiate() as Node3D
	var raiz := Node3D.new()
	_corpo.add_child(raiz)
	raiz.add_child(m)
	var caixa := AABB()
	var primeiro := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var vi := mi as MeshInstance3D
		var a := (m.global_transform.affine_inverse() * vi.global_transform) * vi.get_aabb() if vi.is_inside_tree() else vi.transform * vi.get_aabb()
		caixa = a if primeiro else caixa.merge(a)
		primeiro = false
	var comp := maxf(caixa.size.x, caixa.size.z)
	var esc := 4.1 / maxf(comp, 0.01)
	if caixa.size.x > caixa.size.z:
		raiz.rotation.y = PI * 0.5
	else:
		raiz.rotation.y = PI   # o glTF olha para +Z; o carro do jogo, para -Z
	raiz.scale = Vector3.ONE * esc
	raiz.position.y = -caixa.position.y * esc
	for no in m.find_children("*wheel*", "Node3D", true, false):
		var w := no as Node3D
		_rodas.append([w, w.name.to_lower().contains("front"), w.basis])
	var mat := _mat_kenney(String(disp[idx % disp.size()]), cor)
	for no in m.find_children("*", "MeshInstance3D", true, false):
		(no as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		(no as MeshInstance3D).material_override = mat
	return true


## D-256: o quadro da paleta da Kenney que é a lataria de cada modelo (o
## táxi e a polícia ficam com as cores deles)
const LATARIA_KENNEY := {"sedan-sports": Vector2(6, 1), "race": Vector2(6, 1), "hatchback-sports": Vector2(3, 1),
	"sedan": Vector2(6, 1), "taxi": Vector2(-1, -1), "suv": Vector2(3, 1), "police": Vector2(-1, -1), "van": Vector2(7, 1)}
static var _mats_kenney := {}


## D-256: pintura de carro de verdade (lisa, reflete o céu), vidro escuro que
## reflete, pneu fosco e roda metálica, na cor do carro. Um material por
## modelo e cor (os carros iguais dividem o mesmo).
static func _mat_kenney(modelo: String, c: Color) -> ShaderMaterial:
	var chave := "%s/%s" % [modelo, c.to_html(false)]
	if _mats_kenney.has(chave):
		return _mats_kenney[chave]
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/vida/shaders/veiculo.gdshader")
	sm.set_shader_parameter("usa_paleta", true)
	sm.set_shader_parameter("paleta", load("res://assets/veiculos/Textures/colormap.png"))
	# tinta branca de verdade não passa de ~0,85
	var pc := Color(minf(c.r, 0.85), minf(c.g, 0.85), minf(c.b, 0.85))
	sm.set_shader_parameter("pintura", pc)
	sm.set_shader_parameter("celula_pintura", LATARIA_KENNEY.get(modelo, Vector2(-1, -1)))
	_mats_kenney[chave] = sm
	return sm


## D-133: por dentro do carro (primeira pessoa): painel, volante que gira e as
## mãos no volante; a carroceria some para o vidro não atrapalhar a visão.
func primeira_pessoa(sim: bool) -> void:
	if tipo != CARRO:
		return
	if sim and _cabine == null:
		_cabine = Node3D.new()
		add_child(_cabine)
		_montar_cabine()
	if _cabine != null:
		_cabine.visible = sim
	_corpo.visible = not sim


## D-139: cabine de verdade (antes eram caixas): capô na cor do carro, painel
## curvo, cluster com dois mostradores acesos, tela central, colunas finas, teto,
## portas com o vidro aberto, retrovisor e volante de três raios que gira. As
## mãos no volante são as mãos da primeira pessoa (livre.gd, modo "volante").
func _montar_cabine() -> void:
	var guardado := _st
	var escuro := Color(0.09, 0.09, 0.1)
	var plast := Color(0.16, 0.16, 0.17)
	# capô (na frente do para-brisa, abaulado no meio)
	_st_ini()
	var nx := 10
	var nz := 6
	for iz in nz:
		for ix in nx:
			var q := func(a: int, b: int) -> Vector3:
				var x := lerpf(-0.86, 0.86, float(a) / nx)
				var t := float(b) / nz
				var z := lerpf(-1.02, -2.25, t)
				var y := lerpf(0.97, 0.86, t) + 0.05 * cos(x * 1.8) - 0.04 * t * t
				return Vector3(x, y, z)
			var c := cor.darkened(0.05 * (iz % 2))
			_tri3(q.call(ix, iz), q.call(ix + 1, iz), q.call(ix + 1, iz + 1), c, Vector3.UP)
			_tri3(q.call(ix, iz), q.call(ix + 1, iz + 1), q.call(ix, iz + 1), c, Vector3.UP)
	_st_fim(_cabine, 0.25, 0.45).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# painel: perfil (z, y) puxado ao longo do x, com o tampo curvo
	_st_ini()
	var perfil := [Vector2(-0.46, 0.62), Vector2(-0.47, 0.8), Vector2(-0.52, 0.9), Vector2(-0.62, 0.95), Vector2(-0.82, 0.98), Vector2(-1.02, 0.97)]
	var nseg := 16
	for k in nseg:
		var x0 := lerpf(-0.84, 0.84, float(k) / nseg)
		var x1 := lerpf(-0.84, 0.84, float(k + 1) / nseg)
		for j in perfil.size() - 1:
			var a: Vector2 = perfil[j]
			var b: Vector2 = perfil[j + 1]
			var cy0 := 0.02 * cos(x0 * 2.0)
			var cy1 := 0.02 * cos(x1 * 2.0)
			var c := plast if j >= 3 else escuro
			_tri3(Vector3(x0, a.y + cy0, a.x), Vector3(x1, a.y + cy1, a.x), Vector3(x1, b.y + cy1, b.x), c, Vector3(0.0, 1.0, 1.0))
			_tri3(Vector3(x0, a.y + cy0, a.x), Vector3(x1, b.y + cy1, b.x), Vector3(x0, b.y + cy0, b.x), c, Vector3(0.0, 1.0, 1.0))
	# capelinha do cluster atrás do volante
	_s_elip(Vector3(-0.38, 0.95, -0.6), Vector3(0.22, 0.06, 0.1), escuro)
	# console central, saídas de ar, colunas, teto e portas
	_s_caixa(Vector3(0.0, 0.5, -0.25), Vector3(0.22, 0.25, 0.6), escuro)
	for x in [-0.62, -0.15, 0.15, 0.62]:
		_s_caixa(Vector3(x, 0.86, -0.5), Vector3(0.12, 0.04, 0.02), Color(0.04, 0.04, 0.045))
	for lado in [-1.0, 1.0]:
		_s_tubo(Vector3(0.8 * lado, 0.97, -1.0), Vector3(0.72 * lado, 1.47, -0.22), 0.035, escuro)
		_s_tubo(Vector3(0.72 * lado, 1.47, -0.22), Vector3(0.72 * lado, 1.47, 0.6), 0.03, escuro)
		# porta: painel embaixo e a moldura do vidro
		_s_caixa(Vector3(0.86 * lado, 0.72, -0.15), Vector3(0.05, 0.5, 1.2), plast)
		_s_caixa(Vector3(0.83 * lado, 0.98, -0.15), Vector3(0.1, 0.04, 1.2), escuro)
		_s_caixa(Vector3(0.82 * lado, 0.88, 0.05), Vector3(0.06, 0.04, 0.35), Color(0.3, 0.3, 0.32))   # puxador
	_s_tubo(Vector3(-0.72, 1.47, -0.22), Vector3(0.72, 1.47, -0.22), 0.04, escuro)
	_s_caixa(Vector3(0.0, 1.4, -0.3), Vector3(0.24, 0.07, 0.02), escuro)   # retrovisor
	_s_caixa(Vector3(0.0, 1.43, -0.27), Vector3(0.03, 0.06, 0.03), escuro)
	_st_fim(_cabine, 0.7, 0.05).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# mostradores e tela (acesos)
	var luz := StandardMaterial3D.new()
	luz.vertex_color_use_as_albedo = true
	luz.emission_enabled = true
	luz.emission = Color(0.25, 0.6, 0.9)
	luz.emission_energy_multiplier = 0.6
	_st_ini()
	for x in [-0.47, -0.29]:
		var c0 := Vector3(x, 0.92, -0.555)
		for k in 20:
			var a0 := TAU * k / 20.0
			var a1 := TAU * (k + 1) / 20.0
			var r0 := Vector3(cos(a0), sin(a0), 0.0)
			var r1 := Vector3(cos(a1), sin(a1), 0.0)
			_tri3(c0, c0 + r0 * 0.055, c0 + r1 * 0.055, Color(0.02, 0.03, 0.05), Vector3.BACK)
			_tri3(c0 + r0 * 0.05 + Vector3(0, 0, 0.001), c0 + r0 * 0.058 + Vector3(0, 0, 0.001), c0 + r1 * 0.058 + Vector3(0, 0, 0.001), Color(0.5, 0.85, 1.0), Vector3.BACK)
		_tri3(c0 + Vector3(0, 0, 0.002), c0 + Vector3(0.04, 0.025, 0.002), c0 + Vector3(0.004, -0.004, 0.002), Color(1.0, 0.35, 0.1), Vector3.BACK)
	_s_caixa(Vector3(0.0, 0.93, -0.58), Vector3(0.26, 0.15, 0.015), Color(0.06, 0.25, 0.4))
	var mi := _st_fim(_cabine, 0.3, 0.0)
	mi.material_override = luz
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# volante: aro de couro, três raios e o miolo; gira no eixo da coluna
	_volante_no = Node3D.new()
	_volante_no.position = Vector3(-0.38, 0.97, -0.42)
	_volante_no.rotation.x = 1.15
	_cabine.add_child(_volante_no)
	_volante_gira = Node3D.new()
	_volante_no.add_child(_volante_gira)
	_st_ini()
	var n := 32
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		_s_tubo(Vector3(sin(a0) * 0.18, 0.0, -cos(a0) * 0.18), Vector3(sin(a1) * 0.18, 0.0, -cos(a1) * 0.18), 0.022, Color(0.07, 0.07, 0.075), 8)
	for a in [PI * 0.5, -PI * 0.5, PI]:
		_s_tubo(Vector3.ZERO, Vector3(sin(a) * 0.17, -0.01, -cos(a) * 0.17), 0.014, Color(0.2, 0.2, 0.21), 6)
	_s_tubo(Vector3(0.0, -0.03, 0.0), Vector3(0.0, 0.02, 0.0), 0.06, Color(0.12, 0.12, 0.13), 14)
	_s_tubo(Vector3(0.0, 0.021, 0.0), Vector3(0.0, 0.026, 0.0), 0.022, Color(0.75, 0.76, 0.8), 10)
	_st_fim(_volante_gira, 0.55, 0.1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_st_ini()
	_s_tubo(Vector3(0.0, -0.03, 0.0), Vector3(0.0, -0.35, 0.0), 0.035, escuro, 8)   # coluna
	_st_fim(_volante_no, 0.55, 0.1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_st = guardado


## D-139: onde as mãos seguram o volante (no mundo): 10 e 2 horas, girando
## junto com ele.
func pegada_volante() -> Array:
	if _volante_gira == null:
		return []
	var out: Array = []
	for a in [-0.95, 0.95]:
		out.append(_volante_gira.global_transform * Vector3(sin(a) * 0.18, 0.0, -cos(a) * 0.18))
	out.append(_volante_gira.global_transform.origin)
	out.append(-volante * 4.0)
	return out


func _carro() -> void:
	if _carro_kenney():
		return
	var tinta := _mat(cor, 0.35, 0.3)
	var vidro := _mat(Color(0.12, 0.16, 0.2, 1.0), 0.1, 0.4)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # D-133: vidro de verdade
	vidro.albedo_color.a = 0.3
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


# ---------------- D-133: moto e bicicleta mais bonitas (uma malha só) ----------------

var _st: SurfaceTool


func _st_ini() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _st_fim(pai: Node3D, rug := 0.4, metal := 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = rug
	m.metallic = metal
	mi.material_override = m
	pai.add_child(mi)
	return mi


## D-256: moto e bicicleta com o material dos veículos (o alfa da cor diz o
## material: pintura, cromado, alumínio, borracha, plástico, luz, vidro); um
## material só para todas, um desenho por peça.
const M_PINTURA := 1.0
const M_CROMO := 0.75
const M_ALUMINIO := 0.6
const M_BORRACHA := 0.5
const M_PLASTICO := 0.3
const M_LUZ := 0.15
const M_VIDRO := 0.05
static var _mat_v: ShaderMaterial = null


static func material_veiculo() -> ShaderMaterial:
	if _mat_v == null:
		_mat_v = ShaderMaterial.new()
		_mat_v.shader = load("res://game/vida/shaders/veiculo.gdshader")
	return _mat_v


func _st_fim_v(pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	mi.material_override = material_veiculo()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(mi)
	return mi


static func _m(c: Color, mat: float) -> Color:
	return Color(c.r, c.g, c.b, mat)


## D-256: triângulo com uma normal em cada ponta (superfície lisa)
func _tri3n(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, cor: Color) -> void:
	var nf := (b - a).cross(c - a)
	if nf.length_squared() < 1e-14:
		return
	if nf.dot(na + nb + nc) < 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
	# o Godot desenha a face da frente no sentido horário: a, c, b
	_st.set_color(cor)
	_st.set_normal(na)
	_st.add_vertex(a)
	_st.set_normal(nc)
	_st.add_vertex(c)
	_st.set_normal(nb)
	_st.add_vertex(b)


## D-256: tubo liso (normais por ponto); `tampas` fecha as pontas
func _s_tubo_liso(a: Vector3, b: Vector3, r: float, cor: Color, lados := 10, tampas := true, r_b := -1.0) -> void:
	var eixo := b - a
	if eixo.length_squared() < 1e-10:
		return
	eixo = eixo.normalized()
	var rb := r if r_b < 0.0 else r_b
	var ref := Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var w := eixo.cross(u).normalized()
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var d0 := u * cos(a0) + w * sin(a0)
		var d1 := u * cos(a1) + w * sin(a1)
		_tri3n(a + d0 * r, b + d0 * rb, b + d1 * rb, d0, d0, d1, cor)
		_tri3n(a + d0 * r, b + d1 * rb, a + d1 * r, d0, d1, d1, cor)
		if tampas:
			_tri3n(b, b + d1 * rb, b + d0 * rb, eixo, eixo, eixo, cor)
			_tri3n(a, a + d0 * r, a + d1 * r, -eixo, -eixo, -eixo, cor)


## D-256: elipsoide liso (a normal de cada ponto é a da superfície)
func _s_elip_liso(c: Vector3, raios: Vector3, cor: Color, giro := Basis.IDENTITY, anel := 14, fatias := 9) -> void:
	var inv := Vector3(1.0 / (raios.x * raios.x), 1.0 / (raios.y * raios.y), 1.0 / (raios.z * raios.z))
	var q := func(t: float, a: float) -> Vector3:
		return Vector3(sin(t) * cos(a) * raios.x, cos(t) * raios.y, sin(t) * sin(a) * raios.z)
	for j in fatias:
		var t0 := PI * j / fatias
		var t1 := PI * (j + 1) / fatias
		for k in anel:
			var a0 := TAU * k / anel
			var a1 := TAU * (k + 1) / anel
			var p00: Vector3 = q.call(t0, a0)
			var p10: Vector3 = q.call(t1, a0)
			var p11: Vector3 = q.call(t1, a1)
			var p01: Vector3 = q.call(t0, a1)
			var n00 := giro * (p00 * inv)
			var n10 := giro * (p10 * inv)
			var n11 := giro * (p11 * inv)
			var n01 := giro * (p01 * inv)
			_tri3n(c + giro * p00, c + giro * p10, c + giro * p11, n00.normalized(), n10.normalized(), n11.normalized(), cor)
			_tri3n(c + giro * p00, c + giro * p11, c + giro * p01, n00.normalized(), n11.normalized(), n01.normalized(), cor)


## D-256: arco de chapa (para-lama) em volta do eixo x, de ang0 a ang1
## (0 = em cima, positivo para trás), raio r e largura l
func _s_paralama(c: Vector3, r: float, l: float, ang0: float, ang1: float, cor: Color, n := 12) -> void:
	for k in n:
		var a0 := lerpf(ang0, ang1, float(k) / n)
		var a1 := lerpf(ang0, ang1, float(k + 1) / n)
		var d0 := Vector3(0.0, cos(a0), sin(a0))
		var d1 := Vector3(0.0, cos(a1), sin(a1))
		var ab := Vector3(l * 0.5, 0.0, 0.0)
		# casca de cima (lisa, normal para fora) e as bordas viradas
		_tri3n(c + d0 * r - ab, c + d1 * r - ab, c + d1 * r + ab, d0, d1, d1, cor)
		_tri3n(c + d0 * r - ab, c + d1 * r + ab, c + d0 * r + ab, d0, d1, d0, cor)
		var ri := r - 0.006   # o lado de dentro (visto de baixo)
		_tri3n(c + d0 * ri - ab, c + d1 * ri - ab, c + d1 * ri + ab, -d0, -d1, -d1, cor.darkened(0.3))
		_tri3n(c + d0 * ri - ab, c + d1 * ri + ab, c + d0 * ri + ab, -d0, -d1, -d0, cor.darkened(0.3))
		for sx in [-1.0, 1.0]:
			var lado := Vector3(sx, 0.0, 0.0)
			var e := Vector3(sx * l * 0.5, 0.0, 0.0)
			_tri3n(c + d0 * r + e, c + d1 * r + e, c + d1 * (r - 0.035) + e, lado, lado, lado, cor)
			_tri3n(c + d0 * r + e, c + d1 * (r - 0.035) + e, c + d0 * (r - 0.035) + e, lado, lado, lado, cor)


## triângulo com a normal virada para `fora` (direção para fora da peça)
func _tri3(a: Vector3, b: Vector3, c: Vector3, cor: Color, fora := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	if fora != Vector3.ZERO and n.dot(fora) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	_st.set_color(cor)
	_st.set_normal(n)
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)


## tubo de a até b (lados facetados), com tampas
func _s_tubo(a: Vector3, b: Vector3, r: float, cor: Color, lados := 8) -> void:
	var eixo := (b - a).normalized()
	var ref := Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var w := eixo.cross(u).normalized()
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var p0 := (u * cos(a0) + w * sin(a0)) * r
		var p1 := (u * cos(a1) + w * sin(a1)) * r
		_tri3(a + p0, b + p0, b + p1, cor, p0 + p1)
		_tri3(a + p0, b + p1, a + p1, cor, p0 + p1)
		_tri3(b, b + p1, b + p0, cor, eixo)
		_tri3(a, a + p0, a + p1, cor, -eixo)


## elipsoide (tanque, banco, carenagem), girado por `giro`
func _s_elip(c: Vector3, raios: Vector3, cor: Color, giro := Basis.IDENTITY, anel := 10, fatias := 7) -> void:
	for j in fatias:
		var t0 := PI * j / fatias
		var t1 := PI * (j + 1) / fatias
		for k in anel:
			var a0 := TAU * k / anel
			var a1 := TAU * (k + 1) / anel
			var q := func(t: float, a: float) -> Vector3:
				return c + giro * Vector3(sin(t) * cos(a) * raios.x, cos(t) * raios.y, sin(t) * sin(a) * raios.z)
			var m0: Vector3 = q.call((t0 + t1) * 0.5, (a0 + a1) * 0.5)
			_tri3(q.call(t0, a0), q.call(t1, a0), q.call(t1, a1), cor, m0 - c)
			_tri3(q.call(t0, a0), q.call(t1, a1), q.call(t0, a1), cor, m0 - c)


func _s_caixa(c: Vector3, t: Vector3, cor: Color) -> void:
	var h := t * 0.5
	var v := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	for f in [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]:
		var centro_f: Vector3 = (v[f[0]] + v[f[1]] + v[f[2]] + v[f[3]]) * 0.25
		_tri3(c + v[f[0]], c + v[f[1]], c + v[f[2]], cor, centro_f)
		_tri3(c + v[f[0]], c + v[f[2]], c + v[f[3]], cor, centro_f)


## roda bonita: pneu (toro com cravos), aro, raios ou estrela, disco de freio
func _roda2(pai: Node3D, c: Vector3, raio: float, largura: float, frente_: bool, raios: int, cor_aro: Color) -> void:
	var piv := Node3D.new()
	piv.position = c
	pai.add_child(piv)
	var giro := Node3D.new()
	piv.add_child(giro)
	var guardado := _st
	_st_ini()
	var borr := Color(0.05, 0.05, 0.055)
	var n := 28
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		for lado in [-1.0, 1.0]:
			var r_in := raio * 0.8
			var p0 := Vector3(lado * largura * 0.5, cos(a0), sin(a0))
			var p1 := Vector3(lado * largura * 0.5, cos(a1), sin(a1))
			# laterais do pneu
			_tri3(Vector3(p0.x, p0.y * r_in, p0.z * r_in), Vector3(p0.x, p0.y * raio, p0.z * raio), Vector3(p1.x, p1.y * raio, p1.z * raio), borr, Vector3(lado, 0.0, 0.0))
			_tri3(Vector3(p0.x, p0.y * r_in, p0.z * r_in), Vector3(p1.x, p1.y * raio, p1.z * raio), Vector3(p1.x, p1.y * r_in, p1.z * r_in), borr, Vector3(lado, 0.0, 0.0))
		# banda de rodagem (com cravos alternados)
		var rr := raio * (1.0 if k % 2 == 0 else 0.985)
		var e0 := Vector3(0.0, cos(a0), sin(a0)) * rr
		var e1 := Vector3(0.0, cos(a1), sin(a1)) * rr
		var lx := Vector3(largura * 0.5, 0.0, 0.0)
		_tri3(e0 - lx, e1 - lx, e1 + lx, borr, e0 + e1)
		_tri3(e0 - lx, e1 + lx, e0 + lx, borr, e0 + e1)
	# aro
	var ar := raio * 0.8
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		_s_tubo(Vector3(0.0, cos(a0), sin(a0)) * ar, Vector3(0.0, cos(a1), sin(a1)) * ar, largura * 0.22, cor_aro, 5)
	# raios (bicicleta) ou estrela de 5 (moto) e cubo
	for k in raios:
		var a := TAU * k / raios
		var fim := Vector3(0.0, cos(a), sin(a)) * ar
		var lado := 0.02 if k % 2 == 0 else -0.02
		_s_tubo(Vector3(lado, 0.0, 0.0), fim, 0.0035 if raios > 8 else 0.018, cor_aro.lightened(0.2), 4)
	_s_tubo(Vector3(-largura * 0.5, 0.0, 0.0), Vector3(largura * 0.5, 0.0, 0.0), raio * 0.09, Color(0.75, 0.76, 0.78), 8)
	if raios <= 8:
		# disco de freio
		_s_tubo(Vector3(largura * 0.3, 0.0, 0.0), Vector3(largura * 0.36, 0.0, 0.0), raio * 0.5, Color(0.7, 0.71, 0.73), 14)
	var mi := _st_fim(giro, 0.45, 0.4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_st = guardado
	_rodas.append([giro, frente_, Basis.IDENTITY])


## D-256: roda lisa: pneu de verdade (seção oval, lisa e com sombra), aro,
## raios ou estrela, cubo e disco de freio. Um desenho por roda.
func _roda3(pai: Node3D, c: Vector3, raio: float, largura: float, frente_: bool, raios: int, cor_aro: Color, aro_mat := M_ALUMINIO, disco := false, alto := 0.22) -> void:
	var piv := Node3D.new()
	piv.position = c
	pai.add_child(piv)
	var giro := Node3D.new()
	piv.add_child(giro)
	var guardado := _st
	_st_ini()
	var borr := _m(Color(0.045, 0.045, 0.05), M_BORRACHA)
	var hs := raio * alto * 0.5          # meia altura do pneu
	var rx := largura * 0.5
	var R := raio - hs
	var na := 36
	var nb := 10
	for k in na:
		var a0 := TAU * k / na
		var a1 := TAU * (k + 1) / na
		for j in nb:
			var b0 := TAU * j / nb
			var b1 := TAU * (j + 1) / nb
			var pts := []
			var nos := []
			for ab in [[a0, b0], [a1, b0], [a1, b1], [a0, b1]]:
				var a: float = ab[0]
				var b: float = ab[1]
				var rr := R + hs * sin(b)
				pts.append(Vector3(rx * cos(b), rr * cos(a), rr * sin(a)))
				var nx := cos(b) / rx
				var nr := sin(b) / hs
				nos.append(Vector3(nx, nr * cos(a), nr * sin(a)).normalized())
			_tri3n(pts[0], pts[1], pts[2], nos[0], nos[1], nos[2], borr)
			_tri3n(pts[0], pts[2], pts[3], nos[0], nos[2], nos[3], borr)
	# aro (anel liso) e a faixa do aro
	var ar := R - hs * 0.75
	var aro := _m(cor_aro, aro_mat)
	for k in na:
		var a0 := TAU * k / na
		var a1 := TAU * (k + 1) / na
		var d0 := Vector3(0.0, cos(a0), sin(a0))
		var d1 := Vector3(0.0, cos(a1), sin(a1))
		for sx in [-1.0, 1.0]:
			var e := Vector3(sx * rx * 0.75, 0.0, 0.0)
			var lado := Vector3(sx, 0.0, 0.0)
			_tri3n(d0 * ar + e, d1 * ar + e, d1 * (ar + hs * 0.9) + e, lado, lado, lado, aro)
			_tri3n(d0 * ar + e, d1 * (ar + hs * 0.9) + e, d0 * (ar + hs * 0.9) + e, lado, lado, lado, aro)
		var ex := Vector3(rx * 0.75, 0.0, 0.0)
		_tri3n(d0 * ar - ex, d1 * ar - ex, d1 * ar + ex, -d0, -d1, -d1, aro)
		_tri3n(d0 * ar - ex, d1 * ar + ex, d0 * ar + ex, -d0, -d1, -d0, aro)
	# raios (finos e cruzados) ou estrela; cubo
	var cubo_r := raio * (0.09 if raios > 8 else 0.13)
	if raios > 8:
		var cr := _m(Color(0.78, 0.79, 0.82), M_CROMO)
		for k in raios:
			var a := TAU * k / raios
			var lado := (1.0 if k % 2 == 0 else -1.0) * rx * 0.55
			var cruza := 0.35 * (1.0 if (k / 2) % 2 == 0 else -1.0)
			var ini := Vector3(lado, cos(a + cruza) * cubo_r, sin(a + cruza) * cubo_r)
			_s_tubo_liso(ini, Vector3(0.0, cos(a), sin(a)) * ar, raio * 0.006 + 0.0015, cr, 3, false)
	else:
		for k in raios:
			var a := TAU * k / raios
			var a2 := a + 0.25
			_s_tubo_liso(Vector3(0.0, cos(a), sin(a)) * cubo_r, Vector3(0.0, cos(a2), sin(a2)) * ar, largura * 0.12, aro, 6, false)
	_s_tubo_liso(Vector3(-rx * 0.9, 0.0, 0.0), Vector3(rx * 0.9, 0.0, 0.0), cubo_r, _m(Color(0.72, 0.73, 0.75), M_ALUMINIO), 12)
	if disco:
		_s_tubo_liso(Vector3(-rx * 0.95, 0.0, 0.0), Vector3(-rx * 0.95 - 0.006, 0.0, 0.0), raio * 0.5, _m(Color(0.62, 0.63, 0.66), M_CROMO), 20)
	_st_fim_v(giro)
	_st = guardado
	_rodas.append([giro, frente_, Basis.IDENTITY])


## D-256: moto "de rua" como as que mais rodam no Brasil (estilo CG): farol
## redondo, guidão alto, tanque com faixa, banco comprido, bagageiro, motor
## com aletas, escapamento cromado, amortecedores com mola e rodas raiadas.
## Tudo liso (normais por ponto) e com o material de cada peça.
func _moto() -> void:
	var tinta := _m(cor, M_PINTURA)
	var preto := _m(Color(0.05, 0.05, 0.055), M_PLASTICO)
	var preto_brilho := _m(Color(0.04, 0.04, 0.045), M_PINTURA)
	var cromo := _m(Color(0.8, 0.81, 0.84), M_CROMO)
	var alu := _m(Color(0.66, 0.67, 0.69), M_ALUMINIO)
	var borracha := _m(Color(0.06, 0.06, 0.065), M_BORRACHA)
	var banco := _m(Color(0.07, 0.07, 0.075), M_BORRACHA)
	var faixa := _m(Color(0.92, 0.92, 0.9), M_PINTURA)
	var c := _corpo
	var F := Vector3(0.0, 0.31, -0.68)
	var R := Vector3(0.0, 0.31, 0.66)
	_roda3(c, F, 0.31, 0.09, true, 36, Color(0.75, 0.76, 0.78), M_CROMO, true, 0.24)
	_roda3(c, R, 0.31, 0.11, false, 36, Color(0.75, 0.76, 0.78), M_CROMO, false, 0.26)
	_st_ini()
	# garfo: bengala de alumínio embaixo, tubo cromado e a capa preta em cima
	var topo_garfo := Vector3(0.0, 0.98, -0.49)
	for x in [-0.075, 0.075]:
		var a := F + Vector3(x, 0.0, 0.0)
		var b := topo_garfo + Vector3(x, 0.0, 0.0)
		_s_tubo_liso(a, a.lerp(b, 0.42), 0.026, alu, 10)
		_s_tubo_liso(a.lerp(b, 0.42), a.lerp(b, 0.78), 0.018, cromo, 10)
		_s_tubo_liso(a.lerp(b, 0.78), b, 0.022, preto, 10)
	_s_elip_liso(topo_garfo + Vector3(0.0, 0.0, 0.0), Vector3(0.11, 0.022, 0.05), preto, Basis.IDENTITY, 12, 5)   # mesa
	_s_elip_liso(topo_garfo + Vector3(0.0, -0.13, 0.03), Vector3(0.1, 0.02, 0.045), preto, Basis.IDENTITY, 12, 5)
	# para-lama da frente (na cor) com a haste
	_s_paralama(F, 0.37, 0.1, -0.95, 0.55, tinta, 12)
	# farol redondo, piscas e painel
	var fc := Vector3(0.0, 0.93, -0.6)
	_s_tubo_liso(fc + Vector3(0.0, 0.0, 0.07), fc + Vector3(0.0, 0.0, -0.035), 0.09, preto_brilho, 16)
	_s_tubo_liso(fc + Vector3(0.0, 0.0, -0.035), fc + Vector3(0.0, 0.0, -0.045), 0.094, cromo, 16)
	_s_elip_liso(fc + Vector3(0.0, 0.0, -0.045), Vector3(0.082, 0.082, 0.025), _m(Color(1.0, 0.97, 0.86), M_LUZ), Basis.IDENTITY, 16, 6)
	for x in [-1.0, 1.0]:
		var base_p := fc + Vector3(x * 0.07, 0.0, 0.03)
		_s_tubo_liso(base_p, base_p + Vector3(x * 0.08, 0.0, 0.0), 0.008, preto, 6)
		_s_elip_liso(base_p + Vector3(x * 0.1, 0.0, -0.01), Vector3(0.028, 0.022, 0.035), _m(Color(1.0, 0.55, 0.1), M_LUZ), Basis.IDENTITY, 10, 5)
	_s_tubo_liso(Vector3(0.0, 1.04, -0.5), Vector3(0.0, 1.08, -0.47), 0.045, preto, 14)
	_s_tubo_liso(Vector3(0.0, 1.08, -0.47), Vector3(0.0, 1.083, -0.468), 0.038, _m(Color(0.85, 0.88, 0.95), M_LUZ), 14)
	# guidão alto, manoplas, manetes e retrovisores
	var g := [Vector3(-0.37, 1.04, -0.4), Vector3(-0.15, 1.03, -0.48), Vector3(0.15, 1.03, -0.48), Vector3(0.37, 1.04, -0.4)]
	for k in 3:
		_s_tubo_liso(g[k], g[k + 1], 0.012, cromo, 8, false)
	_s_tubo_liso(Vector3(0.0, 0.99, -0.49), Vector3(0.0, 1.03, -0.48), 0.02, preto, 8)
	for x in [-1.0, 1.0]:
		_s_tubo_liso(Vector3(x * 0.27, 1.037, -0.425), Vector3(x * 0.375, 1.041, -0.398), 0.019, borracha, 10)
		_s_tubo_liso(Vector3(x * 0.2, 1.045, -0.44), Vector3(x * 0.33, 1.035, -0.49), 0.006, alu, 5)
		var haste := Vector3(x * 0.2, 1.05, -0.45)
		var esp := Vector3(x * 0.29, 1.26, -0.47)
		_s_tubo_liso(haste, esp, 0.006, preto, 5)
		_s_elip_liso(esp, Vector3(0.055, 0.038, 0.012), preto, Basis(Vector3.UP, x * 0.25), 10, 5)
		_s_elip_liso(esp + Vector3(0.0, 0.0, 0.012), Vector3(0.048, 0.032, 0.003), _m(Color(0.5, 0.6, 0.7), M_VIDRO), Basis(Vector3.UP, x * 0.25), 10, 4)
	# quadro (berço simples) e subquadro
	_s_tubo_liso(Vector3(0.0, 0.86, -0.45), Vector3(0.0, 0.76, -0.05), 0.03, preto_brilho, 10)
	_s_tubo_liso(Vector3(0.0, 0.76, -0.05), Vector3(0.0, 0.44, 0.07), 0.028, preto_brilho, 10)
	_s_tubo_liso(Vector3(0.0, 0.82, -0.45), Vector3(0.0, 0.42, -0.24), 0.026, preto_brilho, 10)
	for x in [-0.09, 0.09]:
		_s_tubo_liso(Vector3(0.0, 0.76, -0.05), Vector3(x, 0.84, 0.55), 0.015, preto_brilho, 8)
		_s_tubo_liso(Vector3(0.0, 0.46, 0.08), Vector3(x, 0.8, 0.42), 0.014, preto_brilho, 8)
	# motor: cárter de alumínio, tampa redonda do lado, cilindro com aletas
	_s_elip_liso(Vector3(0.0, 0.42, -0.03), Vector3(0.11, 0.12, 0.17), alu, Basis.IDENTITY, 14, 8)
	_s_tubo_liso(Vector3(0.1, 0.4, -0.0), Vector3(0.14, 0.4, -0.0), 0.095, alu, 18)
	_s_tubo_liso(Vector3(0.14, 0.4, -0.0), Vector3(0.145, 0.4, -0.0), 0.05, cromo, 12)
	_s_tubo_liso(Vector3(-0.1, 0.43, -0.08), Vector3(-0.135, 0.43, -0.08), 0.075, alu, 16)
	var cil_a := Vector3(0.0, 0.48, -0.13)
	var cil_b := Vector3(0.0, 0.7, -0.22)
	_s_tubo_liso(cil_a, cil_b, 0.055, alu, 12)
	for k in 7:
		var t := 0.12 + 0.11 * k
		var p := cil_a.lerp(cil_b, t)
		var dir := (cil_b - cil_a).normalized()
		_s_tubo_liso(p, p + dir * 0.012, 0.088 - 0.004 * k, alu, 14)
	_s_tubo_liso(cil_b, cil_b + (cil_b - cil_a).normalized() * 0.05, 0.075, preto, 12)   # cabeçote
	_s_tubo_liso(Vector3(0.0, 0.66, -0.12), Vector3(0.0, 0.64, 0.02), 0.025, alu, 8)       # carburador
	_s_elip_liso(Vector3(0.0, 0.66, 0.08), Vector3(0.085, 0.07, 0.08), preto, Basis.IDENTITY, 12, 6)   # filtro de ar
	# escapamento cromado com o protetor preto e a ponteira
	var esc := [Vector3(0.0, 0.62, -0.27), Vector3(0.05, 0.4, -0.31), Vector3(0.12, 0.25, -0.12), Vector3(0.15, 0.3, 0.26)]
	for k in 3:
		_s_tubo_liso(esc[k], esc[k + 1], 0.022, cromo, 10, false)
	_s_tubo_liso(Vector3(0.15, 0.3, 0.24), Vector3(0.17, 0.44, 0.78), 0.058, cromo, 16, true, 0.05)
	_s_elip_liso(Vector3(0.21, 0.37, 0.46), Vector3(0.012, 0.045, 0.16), preto, Basis(Vector3.RIGHT, -0.26), 10, 5)
	_s_tubo_liso(Vector3(0.17, 0.44, 0.78), Vector3(0.172, 0.452, 0.82), 0.03, preto, 10)
	# balança, amortecedores com mola e a capa da corrente
	for x in [-0.065, 0.065]:
		_s_tubo_liso(Vector3(x, 0.42, 0.08), R + Vector3(x, 0.0, 0.0), 0.02, preto_brilho, 8)
		var ma := Vector3(x * 1.4, 0.36, 0.56)
		var mb := Vector3(x * 1.5, 0.8, 0.43)
		_s_tubo_liso(ma, mb, 0.012, cromo, 8)
		_s_tubo_liso(ma.lerp(mb, 0.15), ma.lerp(mb, 0.8), 0.027, _m(Color(0.7, 0.08, 0.06), M_PINTURA), 10)
	_s_elip_liso(Vector3(-0.085, 0.37, 0.38), Vector3(0.012, 0.035, 0.27), preto, Basis(Vector3.RIGHT, 0.08), 10, 5)
	# tanque na cor com a faixa e a tampa
	var giro_t := Basis(Vector3.RIGHT, 0.14)
	_s_elip_liso(Vector3(0.0, 0.85, -0.24), Vector3(0.15, 0.115, 0.26), tinta, giro_t, 18, 10)
	for x in [-1.0, 1.0]:
		_s_elip_liso(Vector3(x * 0.128, 0.86, -0.26), Vector3(0.026, 0.03, 0.17), faixa, giro_t, 12, 6)
	_s_tubo_liso(Vector3(0.0, 0.955, -0.3), Vector3(0.0, 0.968, -0.3), 0.035, cromo, 12)
	# tampas laterais, banco comprido e rabeta
	for x in [-1.0, 1.0]:
		_s_elip_liso(Vector3(x * 0.1, 0.71, 0.16), Vector3(0.03, 0.085, 0.13), tinta, Basis.IDENTITY, 12, 6)
	_s_elip_liso(Vector3(0.0, 0.83, 0.22), Vector3(0.135, 0.055, 0.33), banco, Basis(Vector3.RIGHT, -0.04), 16, 8)
	_s_elip_liso(Vector3(0.0, 0.8, 0.6), Vector3(0.1, 0.055, 0.2), tinta, Basis(Vector3.RIGHT, -0.12), 14, 7)
	# para-lama de trás, lanterna, placa e bagageiro
	_s_paralama(R, 0.37, 0.13, -0.15, 1.5, preto_brilho, 12)
	_s_elip_liso(Vector3(0.0, 0.8, 0.79), Vector3(0.065, 0.032, 0.03), _m(Color(0.95, 0.08, 0.06), M_LUZ), Basis.IDENTITY, 12, 5)
	for x in [-1.0, 1.0]:
		_s_elip_liso(Vector3(x * 0.1, 0.76, 0.8), Vector3(0.022, 0.018, 0.025), _m(Color(1.0, 0.55, 0.1), M_LUZ), Basis.IDENTITY, 8, 4)
	_s_caixa_v(Vector3(0.0, 0.66, 0.88), Vector3(0.2, 0.13, 0.008), _m(Color(0.93, 0.93, 0.92), M_PLASTICO))
	_s_caixa_v(Vector3(0.0, 0.715, 0.884), Vector3(0.2, 0.025, 0.006), _m(Color(0.1, 0.25, 0.65), M_PLASTICO))   # faixa azul da placa
	for x in [-0.1, 0.1]:
		_s_tubo_liso(Vector3(x, 0.89, 0.42), Vector3(x, 0.89, 0.84), 0.01, preto_brilho, 6)
	_s_tubo_liso(Vector3(-0.1, 0.89, 0.84), Vector3(0.1, 0.89, 0.84), 0.01, preto_brilho, 6)
	_s_tubo_liso(Vector3(-0.1, 0.89, 0.66), Vector3(0.1, 0.89, 0.66), 0.008, preto_brilho, 6)
	# pedaleiras (piloto e garupa) e o descanso
	for x in [-1.0, 1.0]:
		_s_tubo_liso(Vector3(x * 0.07, 0.31, 0.02), Vector3(x * 0.2, 0.31, 0.02), 0.016, borracha, 8)
		_s_tubo_liso(Vector3(x * 0.08, 0.42, 0.36), Vector3(x * 0.18, 0.42, 0.36), 0.012, borracha, 8)
	_st_fim_v(c)


## D-256: caixa com o material dos veículos (faces com a normal de cada lado)
func _s_caixa_v(c: Vector3, t: Vector3, cor: Color) -> void:
	var h := t * 0.5
	var v := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	for f in [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]:
		var n: Vector3 = ((v[f[0]] + v[f[1]] + v[f[2]] + v[f[3]]) * 0.25).normalized()
		var nn := Vector3(signf(n.x) if absf(n.x) > 0.5 else 0.0, signf(n.y) if absf(n.y) > 0.5 else 0.0, signf(n.z) if absf(n.z) > 0.5 else 0.0)
		if nn == Vector3.ZERO:
			nn = n
		_tri3n(c + v[f[0]], c + v[f[1]], c + v[f[2]], nn, nn, nn, cor)
		_tri3n(c + v[f[0]], c + v[f[2]], c + v[f[3]], nn, nn, nn, cor)


## D-256: bicicleta de rua (mountain bike): quadro liso na cor com as
## soldas, suspensão na frente, pneus de cravo, freios, coroa, catraca,
## câmbio, selim e guidão reto com manoplas.
func _bicicleta() -> void:
	var quadro := _m(cor, M_PINTURA)
	var preto := _m(Color(0.05, 0.05, 0.055), M_PLASTICO)
	var cromo := _m(Color(0.8, 0.81, 0.84), M_CROMO)
	var alu := _m(Color(0.62, 0.63, 0.66), M_ALUMINIO)
	var borracha := _m(Color(0.06, 0.06, 0.065), M_BORRACHA)
	var c := _corpo
	_roda3(c, Vector3(0.0, 0.34, -0.52), 0.34, 0.055, true, 28, Color(0.12, 0.12, 0.13), M_PLASTICO, false, 0.15)
	_roda3(c, Vector3(0.0, 0.34, 0.52), 0.34, 0.055, false, 28, Color(0.12, 0.12, 0.13), M_PLASTICO, false, 0.15)
	_st_ini()
	var mov := Vector3(0.0, 0.32, 0.02)
	var canote := Vector3(0.0, 0.86, 0.2)
	var caixa_dir := Vector3(0.0, 0.88, -0.38)
	_s_tubo_liso(mov, canote, 0.019, quadro, 10)                                  # tubo do selim
	_s_tubo_liso(mov, caixa_dir + Vector3(0.0, -0.08, 0.0), 0.026, quadro, 10)   # diagonal (grosso)
	_s_tubo_liso(canote + Vector3(0.0, -0.04, 0.0), caixa_dir + Vector3(0.0, -0.01, 0.0), 0.021, quadro, 10)   # superior
	for x in [-0.045, 0.045]:
		_s_tubo_liso(mov + Vector3(x, 0.0, 0.0), Vector3(x, 0.34, 0.52), 0.011, quadro, 8)    # baixo de trás
		_s_tubo_liso(canote + Vector3(x * 0.4, -0.03, 0.0), Vector3(x, 0.34, 0.52), 0.01, quadro, 8)
	_s_elip_liso(mov, Vector3(0.05, 0.035, 0.035), quadro, Basis.IDENTITY, 10, 5)     # solda do movimento
	_s_elip_liso(canote + Vector3(0.0, -0.03, 0.0), Vector3(0.026, 0.03, 0.026), quadro, Basis.IDENTITY, 10, 5)
	# caixa de direção e garfo com suspensão (pernas pretas, tubos de alumínio)
	_s_tubo_liso(caixa_dir + Vector3(0.0, -0.13, 0.0), caixa_dir + Vector3(0.0, 0.08, 0.02), 0.024, quadro, 12)
	_s_elip_liso(caixa_dir + Vector3(0.0, -0.13, 0.0), Vector3(0.075, 0.02, 0.03), preto, Basis.IDENTITY, 10, 4)   # coroa do garfo
	for x in [-0.045, 0.045]:
		var ponta := Vector3(x, 0.34, -0.52)
		var alto := caixa_dir + Vector3(x * 1.4, -0.13, 0.0)
		_s_tubo_liso(ponta, ponta.lerp(alto, 0.55), 0.017, preto, 8)
		_s_tubo_liso(ponta.lerp(alto, 0.55), alto, 0.013, alu, 8)
	_s_tubo_liso(caixa_dir + Vector3(0.0, 0.08, 0.02), Vector3(0.0, 1.03, -0.42), 0.017, preto, 8)                   # avanço
	_s_tubo_liso(Vector3(-0.31, 1.03, -0.42), Vector3(0.31, 1.03, -0.42), 0.012, preto, 8)                           # guidão reto
	for x in [-1.0, 1.0]:
		_s_tubo_liso(Vector3(x * 0.22, 1.03, -0.42), Vector3(x * 0.32, 1.03, -0.42), 0.017, borracha, 10)          # manoplas
		_s_tubo_liso(Vector3(x * 0.16, 1.035, -0.43), Vector3(x * 0.27, 1.025, -0.5), 0.005, alu, 5)               # manetes
	# freios (V-brake) nas duas rodas
	for zc in [-0.52, 0.52]:
		for x in [-0.05, 0.05]:
			_s_tubo_liso(Vector3(x, 0.58, zc + 0.03), Vector3(x * 1.6, 0.68, zc + 0.04), 0.007, alu, 5)
	# canote, selim e o refletor de trás
	_s_tubo_liso(canote, canote + Vector3(0.0, 0.09, 0.02), 0.013, alu, 8)
	_s_elip_liso(canote + Vector3(0.0, 0.11, 0.03), Vector3(0.07, 0.028, 0.14), _m(Color(0.05, 0.05, 0.055), M_BORRACHA), Basis(Vector3.RIGHT, 0.05), 12, 6)
	_s_elip_liso(Vector3(0.0, 0.62, 0.32), Vector3(0.02, 0.03, 0.01), _m(Color(0.9, 0.08, 0.05), M_LUZ), Basis.IDENTITY, 8, 4)
	# movimento central, coroa (dentes), catraca e corrente; câmbio de trás
	_s_tubo_liso(mov + Vector3(-0.055, 0.0, 0.0), mov + Vector3(0.055, 0.0, 0.0), 0.025, alu, 10)
	_s_tubo_liso(mov + Vector3(0.06, 0.0, 0.0), mov + Vector3(0.066, 0.0, 0.0), 0.1, alu, 24)
	_s_tubo_liso(mov + Vector3(0.066, 0.0, 0.0), mov + Vector3(0.068, 0.0, 0.0), 0.06, preto, 16)
	for k in 5:
		_s_tubo_liso(Vector3(0.05 + k * 0.004, 0.34, 0.52), Vector3(0.053 + k * 0.004, 0.34, 0.52), 0.06 - k * 0.008, cromo, 14)
	var corrente := _m(Color(0.3, 0.3, 0.32), M_ALUMINIO)
	_s_tubo_liso(mov + Vector3(0.063, 0.1, 0.0), Vector3(0.063, 0.39, 0.52), 0.004, corrente, 4, false)
	_s_tubo_liso(mov + Vector3(0.063, -0.1, 0.0), Vector3(0.063, 0.25, 0.48), 0.004, corrente, 4, false)
	_s_tubo_liso(Vector3(0.063, 0.25, 0.48), Vector3(0.063, 0.3, 0.52), 0.004, corrente, 4, false)
	_s_elip_liso(Vector3(0.07, 0.25, 0.5), Vector3(0.012, 0.04, 0.02), preto, Basis.IDENTITY, 8, 4)
	_st_fim_v(c)
	_pedal = Node3D.new()
	_pedal.position = mov
	c.add_child(_pedal)
	_st_ini()
	_s_tubo_liso(Vector3(-0.075, 0.0, 0.0), Vector3(-0.075, 0.0, 0.17), 0.011, alu, 8)
	_s_tubo_liso(Vector3(0.075, 0.0, 0.0), Vector3(0.075, 0.0, -0.17), 0.011, alu, 8)
	_s_tubo_liso(Vector3(-0.075, 0.0, 0.17), Vector3(-0.13, 0.0, 0.17), 0.007, alu, 6)
	_s_tubo_liso(Vector3(0.075, 0.0, -0.17), Vector3(0.13, 0.0, -0.17), 0.007, alu, 6)
	_s_caixa_v(Vector3(-0.17, 0.0, 0.17), Vector3(0.09, 0.02, 0.06), preto)
	_s_caixa_v(Vector3(0.17, 0.0, -0.17), Vector3(0.09, 0.02, 0.06), preto)
	_st_fim_v(_pedal)
