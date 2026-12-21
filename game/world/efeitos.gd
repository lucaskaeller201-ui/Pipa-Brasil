extends Node3D
## D-297: efeitos só de enfeite (nada de física): o estouro quando você corta
## ou apara uma pipa e o rastro de luz atrás da sua pipa quando ela corre.
## Lê as posições que a simulação já calculou; não muda nada nela.
## Leve para o iPhone (Compatibility): partículas na CPU, material aditivo sem
## luz, um único desenho para o rastro.

const Anime := preload("res://game/world/anime.gd")

const RASTRO_PONTOS := 22          ## posições guardadas (~0,4 s)
const RASTRO_LARGURA := 0.5        ## m, na ponta junto da pipa
const RASTRO_VEL_MIN := 5.0        ## m/s: abaixo disso o rastro some
const ESTOURO_VIDA := 2.2          ## s até o estouro sumir

var _rastro: MeshInstance3D
var _malha: ImmediateMesh
var _pontos: Array[Vector3] = []
var _forca := 0.0                  ## 0..1: o rastro acende e apaga devagar
var _ultimo := Vector3.INF
var cor_rastro := Color(1.0, 0.55, 0.15)
var _estouros: Array = []          ## [nó, quando some]
var _camera := Vector3.INF         ## onde está a câmera (o tamanho na tela)


func _ready() -> void:
	_malha = ImmediateMesh.new()
	_rastro = MeshInstance3D.new()
	_rastro.name = "Rastro"
	_rastro.mesh = _malha
	_rastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rastro.material_override = _mat_rastro()
	add_child(_rastro)


static func _mat_rastro() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	return m


## A cada quadro: onde está a sua pipa (INF = sem pipa no ar), a câmera e o
## tempo. O rastro acende com a pipa correndo e apaga parada.
func atualizar(pipa: Vector3, camera: Vector3, delta: float) -> void:
	var vel := 0.0
	if pipa.is_finite() and _ultimo.is_finite() and delta > 0.0:
		vel = pipa.distance_to(_ultimo) / delta
	if pipa.is_finite() and _ultimo.is_finite() and pipa.distance_to(_ultimo) > 30.0:
		_pontos.clear()   # pulou (pipa nova na mão): sem risco atravessando o céu
	_ultimo = pipa
	_camera = camera
	var alvo := clampf((vel - RASTRO_VEL_MIN) / 6.0, 0.0, 1.0) if pipa.is_finite() else 0.0
	_forca = move_toward(_forca, alvo, delta * (4.0 if alvo > _forca else 1.5))
	if pipa.is_finite():
		_pontos.push_front(pipa)
		while _pontos.size() > RASTRO_PONTOS:
			_pontos.pop_back()
	elif not _pontos.is_empty():
		_pontos.pop_back()
	_desenhar_rastro(camera)
	_limpar_estouros()


func _desenhar_rastro(camera: Vector3) -> void:
	_malha.clear_surfaces()
	if _forca <= 0.01 or _pontos.size() < 3:
		_rastro.visible = false
		return
	_rastro.visible = true
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _pontos.size()
	for i in n:
		var p := _pontos[i]
		var dir := (_pontos[maxi(i - 1, 0)] - _pontos[mini(i + 1, n - 1)])
		if dir.length() < 0.001:
			dir = Vector3.UP
		var olhar := (camera - p).normalized()
		var lado := dir.cross(olhar).normalized() if dir.cross(olhar).length() > 0.0001 else Vector3.RIGHT
		var t := float(i) / float(n - 1)
		# de longe a pipa é pequena: o rastro engrossa com a distância (fica
		# com o mesmo tamanho na tela)
		var esc := maxf(1.0, p.distance_to(camera) / 30.0)
		var larg := RASTRO_LARGURA * esc * (1.0 - t * 0.85) * 0.5
		var a := _forca * pow(1.0 - t, 1.3) * 0.9
		var branco := clampf(1.0 - t * 6.0, 0.0, 1.0) * 0.5   # só a pontinha clareia
		var c := Color(lerpf(cor_rastro.r, 1.0, branco), lerpf(cor_rastro.g, 1.0, branco), lerpf(cor_rastro.b, 1.0, branco), a)
		_malha.surface_set_color(c)
		_malha.surface_add_vertex(p + lado * larg)
		_malha.surface_set_color(c)
		_malha.surface_add_vertex(p - lado * larg)
	_malha.surface_end()


## O estouro do corte: um clarão que abre em anel, faíscas na sua cor e
## papelzinhos coloridos caindo (a pipa cortada). Some sozinho.
func estouro(pos: Vector3, cor: Color, papel := true) -> void:
	if not pos.is_finite():
		return
	var raiz := Node3D.new()
	raiz.name = "Estouro"
	add_child(raiz)
	raiz.global_position = pos
	# de longe fica maior (o mesmo tamanho na tela)
	if _camera.is_finite():
		raiz.scale = Vector3.ONE * clampf(pos.distance_to(_camera) / 18.0, 1.0, 8.0)
	# clarão (poucas partículas grandes e suaves)
	var cl := CPUParticles3D.new()
	cl.name = "Clarao"
	cl.one_shot = true
	cl.explosiveness = 1.0
	cl.local_coords = true
	cl.amount = 3
	cl.lifetime = 0.45
	cl.direction = Vector3.UP
	cl.spread = 180.0
	cl.initial_velocity_min = 0.0
	cl.initial_velocity_max = 0.3
	cl.gravity = Vector3.ZERO
	var cc := Curve.new()
	cc.add_point(Vector2(0.0, 0.3))
	cc.add_point(Vector2(0.35, 1.0))
	cc.add_point(Vector2(1.0, 1.3))
	cl.scale_amount_curve = cc
	var gc := Gradient.new()
	gc.set_color(0, Color(minf(cor.r * 1.4, 1.0), minf(cor.g * 1.4 + 0.2, 1.0), minf(cor.b * 1.4 + 0.1, 1.0), 0.75))
	gc.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	cl.color_ramp = gc
	var qc := QuadMesh.new()
	qc.size = Vector2(3.2, 3.2)
	qc.material = Anime._mat_aura(true)
	cl.mesh = qc
	raiz.add_child(cl)
	# faíscas que espirram para todos os lados
	var f := CPUParticles3D.new()
	f.name = "Faiscas"
	f.one_shot = true
	f.local_coords = true
	f.explosiveness = 0.95
	f.amount = 40
	f.lifetime = 0.9
	f.direction = Vector3.UP
	f.spread = 180.0
	f.initial_velocity_min = 6.0
	f.initial_velocity_max = 14.0
	f.damping_min = 8.0
	f.damping_max = 14.0
	f.gravity = Vector3(0, -4.0, 0)
	var gf := Gradient.new()
	gf.set_color(0, Color(1, 1, 0.9, 1.0))
	gf.add_point(0.3, Color(minf(cor.r * 1.3, 1.0), minf(cor.g * 1.3, 1.0), minf(cor.b * 1.3, 1.0), 1.0))
	gf.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	f.color_ramp = gf
	var qf := QuadMesh.new()
	qf.size = Vector2(0.32, 0.32)
	qf.material = Anime._mat_aura(false)
	f.mesh = qf
	raiz.add_child(f)
	if papel:
		# papelzinhos coloridos caindo devagar, girando
		var p := CPUParticles3D.new()
		p.name = "Papel"
		p.one_shot = true
		p.local_coords = true
		p.explosiveness = 0.9
		p.amount = 24
		p.lifetime = ESTOURO_VIDA
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.damping_min = 2.0
		p.damping_max = 4.0
		p.gravity = Vector3(0, -2.2, 0)
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		p.angle_min = 0.0
		p.angle_max = 360.0
		var gp := Gradient.new()
		gp.set_color(0, Color(1, 1, 1, 1))
		gp.add_point(0.75, Color(1, 1, 1, 1))
		gp.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = gp
		p.color_initial_ramp = _arco_iris()
		var qp := QuadMesh.new()
		qp.size = Vector2(0.34, 0.22)
		var mp := StandardMaterial3D.new()
		mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mp.cull_mode = BaseMaterial3D.CULL_DISABLED
		mp.vertex_color_use_as_albedo = true
		mp.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qp.material = mp
		p.mesh = qp
		raiz.add_child(p)
	for n in raiz.get_children():
		var ps := n as CPUParticles3D
		ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ps.emitting = true
	_estouros.append([raiz, Time.get_ticks_msec() / 1000.0 + ESTOURO_VIDA + 0.2])
	while _estouros.size() > 4:   # no máximo 4 ao mesmo tempo
		(_estouros.pop_front()[0] as Node).queue_free()


static var _arco: Gradient

static func _arco_iris() -> Gradient:
	if _arco == null:
		_arco = Gradient.new()
		_arco.set_color(0, Color(1.0, 0.2, 0.25))
		_arco.add_point(0.25, Color(1.0, 0.8, 0.15))
		_arco.add_point(0.5, Color(0.2, 0.85, 0.35))
		_arco.add_point(0.75, Color(0.2, 0.55, 1.0))
		_arco.set_color(1, Color(0.9, 0.3, 0.9))
	return _arco


func _limpar_estouros() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	while not _estouros.is_empty() and float(_estouros[0][1]) < agora:
		(_estouros.pop_front()[0] as Node).queue_free()


func n_estouros() -> int:
	return _estouros.size()


func forca_rastro() -> float:
	return _forca
