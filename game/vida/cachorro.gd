extends Node3D
## D-127: cachorro de rua (vira-lata caramelo, preto, branco, malhado...).
## Corpo de peças simples, patas que andam de verdade (o passo avança com a
## distância, sem deslizar), rabo abanando, cabeça que fareja o chão. Ou
## acompanha o dono, ou fica perto de "casa": anda, fareja, para, deita.

const Bairro := preload("res://game/world/bairro.gd")
const PELAGENS := [
	[Color(0.78, 0.52, 0.24), Color(0.92, 0.78, 0.6)],    # caramelo
	[Color(0.08, 0.07, 0.07), Color(0.2, 0.17, 0.15)],    # preto
	[Color(0.93, 0.91, 0.86), Color(0.98, 0.97, 0.94)],   # branco
	[Color(0.94, 0.92, 0.88), Color(0.15, 0.12, 0.1)],    # malhado (branco com manchas)
	[Color(0.45, 0.3, 0.18), Color(0.7, 0.55, 0.38)],     # marrom
]

var dono: Node3D
var casa := Vector3.INF
var mundo: MundoSolido
var _patas: Array = []
var _rabo: Node3D
var _cabeca: Node3D
var _corpo: Node3D
var _fase := 0.0
var _alvo := Vector3.ZERO
var _estado := "anda"
var _t := 0.0
var _vel := 0.0
var _rng := RandomNumberGenerator.new()
var _porte := 1.0
var _iniciado := false
## D-179: piso fixo (cachorro da laje: a laje fica acima do chão da rua)
var piso := NAN
## D-179: s de alegria depois de um carinho (abana o rabo, pula, corações)
var feliz := 0.0
var _t_feliz := 0.0
## D-272: cachorro dormindo na calçada (não sai do lugar; acorda com carinho
## e depois volta a dormir)
var dorme := false


## D-179: fazer carinho: ele vira para você e fica feliz uns segundos.
func carinho(de: Vector3) -> void:
	feliz = 4.0
	_estado = "feliz"
	_t = 4.0
	var d := de - position
	rotation.y = atan2(-d.x, -d.z)


func construir(pelagem: int, porte: float) -> void:
	_rng.seed = int(pelagem * 977 + porte * 1000.0) + get_instance_id()
	_porte = porte
	var cores: Array = PELAGENS[pelagem % PELAGENS.size()]
	var m1 := StandardMaterial3D.new()
	m1.albedo_color = cores[0]
	m1.roughness = 0.95
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = cores[1]
	m2.roughness = 0.95
	var olho := StandardMaterial3D.new()
	olho.albedo_color = Color(0.05, 0.04, 0.03)
	_corpo = Node3D.new()
	_corpo.scale = Vector3.ONE * porte
	add_child(_corpo)
	var tronco := _peca(_corpo, CapsuleMesh.new(), m1, Vector3(0.0, 0.42, 0.0))
	(tronco.mesh as CapsuleMesh).radius = 0.13
	(tronco.mesh as CapsuleMesh).height = 0.62
	tronco.rotation.x = PI * 0.5
	var barriga := _peca(_corpo, CapsuleMesh.new(), m2, Vector3(0.0, 0.37, 0.02))
	(barriga.mesh as CapsuleMesh).radius = 0.1
	(barriga.mesh as CapsuleMesh).height = 0.46
	barriga.rotation.x = PI * 0.5
	if pelagem % PELAGENS.size() == 3:
		var mancha := _peca(_corpo, SphereMesh.new(), m2, Vector3(0.07, 0.5, 0.08))
		(mancha.mesh as SphereMesh).radius = 0.09
		(mancha.mesh as SphereMesh).height = 0.12
	_cabeca = Node3D.new()
	_cabeca.position = Vector3(0.0, 0.55, -0.33)
	_corpo.add_child(_cabeca)
	var cranio := _peca(_cabeca, SphereMesh.new(), m1, Vector3.ZERO)
	(cranio.mesh as SphereMesh).radius = 0.1
	(cranio.mesh as SphereMesh).height = 0.19
	var focinho := _peca(_cabeca, CapsuleMesh.new(), m2, Vector3(0.0, -0.03, -0.1))
	(focinho.mesh as CapsuleMesh).radius = 0.045
	(focinho.mesh as CapsuleMesh).height = 0.16
	focinho.rotation.x = PI * 0.5
	var nariz := _peca(_cabeca, SphereMesh.new(), olho, Vector3(0.0, -0.02, -0.18))
	(nariz.mesh as SphereMesh).radius = 0.02
	(nariz.mesh as SphereMesh).height = 0.04
	for x in [-0.045, 0.045]:
		var o := _peca(_cabeca, SphereMesh.new(), olho, Vector3(x, 0.03, -0.08))
		(o.mesh as SphereMesh).radius = 0.014
		(o.mesh as SphereMesh).height = 0.028
		var orelha := _peca(_cabeca, PrismMesh.new(), m1, Vector3(x * 1.6, 0.09, 0.01))
		(orelha.mesh as PrismMesh).size = Vector3(0.06, 0.08, 0.02)
		orelha.rotation.z = -x * 6.0
	_rabo = Node3D.new()
	_rabo.position = Vector3(0.0, 0.5, 0.3)
	_corpo.add_child(_rabo)
	var r := _peca(_rabo, CapsuleMesh.new(), m1, Vector3(0.0, 0.1, 0.05))
	(r.mesh as CapsuleMesh).radius = 0.025
	(r.mesh as CapsuleMesh).height = 0.24
	r.rotation.x = -0.5
	for z in [-0.2, 0.2]:
		for x in [-0.08, 0.08]:
			var piv := Node3D.new()
			piv.position = Vector3(x, 0.36, z)
			_corpo.add_child(piv)
			var pata := _peca(piv, CapsuleMesh.new(), m1 if z < 0.0 else m1, Vector3(0.0, -0.17, 0.0))
			(pata.mesh as CapsuleMesh).radius = 0.032
			(pata.mesh as CapsuleMesh).height = 0.36
			_patas.append([piv, (0.0 if (x < 0.0) == (z < 0.0) else PI)])
	_alvo = position


func _peca(pai: Node3D, malha: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = m
	mi.position = pos
	pai.add_child(mi)
	return mi


func _chao(x: float, z: float) -> float:
	return piso if not is_nan(piso) else Bairro.chao_y(x, z)


func passo(dt: float, cam_pos: Vector3) -> void:
	_t -= dt
	if feliz > 0.0:
		feliz -= dt
		_vel = 0.0
		_t_feliz += dt
		var tt := _t_feliz
		position.y = _chao(position.x, position.z) + absf(sin(tt * 9.0)) * 0.07 * _porte   # pulinhos
		_rabo.rotation.y = sin(tt * 22.0) * 0.8
		_cabeca.rotation.x = lerpf(_cabeca.rotation.x, 0.35, 1.0 - exp(-6.0 * dt))
		_corpo.position.y = 0.0
		visible = position.distance_to(cam_pos) < 60.0
		if feliz <= 0.0:
			_estado = "anda"
			_t = 0.0
		return
	if dorme:
		_dormir(dt, cam_pos)
		return
	var quero := Vector3.INF
	var vmax := 1.3
	if dono != null and is_instance_valid(dono):
		var fr := -dono.global_basis.z
		var lado := dono.global_basis.x
		quero = dono.global_position + lado * 0.7 - fr * 0.4
		if _estado == "fareja" and _t > 0.0:
			quero = position
		elif _rng.randf() < dt / 9.0:
			_estado = "fareja"
			_t = _rng.randf_range(0.8, 1.8)
		else:
			_estado = "anda"
		vmax = 2.6
	elif casa != Vector3.INF:
		if _t <= 0.0:
			var r := _rng.randf()
			if r < 0.35:
				_estado = "deita"
				_t = _rng.randf_range(6.0, 14.0)
			elif r < 0.6:
				_estado = "fareja"
				_t = _rng.randf_range(1.5, 3.5)
			else:
				_estado = "anda"
				_t = _rng.randf_range(3.0, 6.0)
				var a := _rng.randf() * TAU
				_alvo = casa + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.5, 3.0 if is_nan(piso) else 1.6)   # D-179: na laje, perto do meio
		quero = _alvo if _estado == "anda" else position
		vmax = 1.1
	if quero == Vector3.INF:
		return
	if not _iniciado:
		# nasce junto do dono (ou de casa), não onde o nó foi criado
		_iniciado = true
		position = Vector3(quero.x, _chao(quero.x, quero.z), quero.z)
	var d := quero - position
	d.y = 0.0
	var alvo_v := clampf(d.length() * 1.4, 0.0, vmax) if d.length() > 0.15 else 0.0
	_vel = move_toward(_vel, alvo_v, 4.0 * dt)
	if _vel > 0.05 and d.length() > 0.05:
		var dir := d.normalized()
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-6.0 * dt))
	var antes := position
	position += -global_basis.z * _vel * dt
	if mundo != null:
		var c := mundo.empurrar(Vector2(position.x, position.z), 0.3 * _porte, 0.0, 0.1, 0.6)
		position = Vector3(c.x, _chao(c.x, c.y), c.y)
	position.y = _chao(position.x, position.z)
	var longe := position.distance_to(cam_pos) > 60.0
	visible = not longe
	if longe:
		return
	# patas: passo pela distância andada (não desliza); trote mais rápido
	_fase += (position - antes).length() / (0.18 * _porte) * PI
	var amp := clampf(_vel / 1.2, 0.0, 1.0) * 0.55
	for p in _patas:
		(p[0] as Node3D).rotation.x = sin(_fase + float(p[1])) * amp
	_rabo.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * (9.0 if _estado != "deita" else 2.0)) * 0.5
	var baixo := 0.0
	if _estado == "fareja":
		baixo = 0.6
	_cabeca.rotation.x = lerpf(_cabeca.rotation.x, -baixo, 1.0 - exp(-5.0 * dt))
	var deita := 1.0 if _estado == "deita" and _vel < 0.05 else 0.0
	_corpo.position.y = lerpf(_corpo.position.y, -0.22 * deita * _porte, 1.0 - exp(-3.0 * dt))
	if deita > 0.0:
		for p in _patas:
			(p[0] as Node3D).rotation.x = 1.3   # patas dobradas, deitado


## D-272: deitado de barriga, patas dobradas, a cabeça no chão, respirando
## devagar e o rabo mexendo de leve.
func _dormir(dt: float, cam_pos: Vector3) -> void:
	position.y = _chao(position.x, position.z)
	var longe := position.distance_to(cam_pos) > 60.0
	visible = not longe
	if longe:
		return
	var t := Time.get_ticks_msec() / 1000.0 + float(get_instance_id() % 97)
	_corpo.position.y = lerpf(_corpo.position.y, -0.22 * _porte, 1.0 - exp(-3.0 * dt))
	_corpo.scale = Vector3(_porte, _porte * (1.0 + 0.025 * sin(t * 2.1)), _porte)
	for p in _patas:
		(p[0] as Node3D).rotation.x = 1.3
	_cabeca.rotation.x = lerpf(_cabeca.rotation.x, -0.45, 1.0 - exp(-3.0 * dt))
	_rabo.rotation.y = sin(t * 1.4) * 0.12
