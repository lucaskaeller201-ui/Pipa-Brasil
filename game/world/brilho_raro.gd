extends Node3D
## D-333: o efeito das pipas raras no céu (só enfeite: lê a posição que a
## simulação já calculou e não muda nada nela).
## D-352: no lugar do brilho, um RASTRO moderno (pedido do Lucas), um por
## raridade:
##   Lendária       FOGO: labaredas saindo de trás da pipa e brasas subindo
##   Ultimate       FAÍSCAS: fio de brasa cintilando e faíscas caindo
##   Ultra Lendária RAIO: um raio elétrico estalando atrás da pipa e estalos
## O rastro é uma fita de poucos triângulos virada para a câmera, refeita a
## cada quadro com as posições da pipa nos últimos décimos de segundo; as
## posições antigas vão com o vento (e o fogo sobe), então a pipa parada no
## alto também solta o rastro. Leve para o iPhone (Compatibility): sem luz,
## sem textura, partículas na CPU; no máximo MAX pipas de uma vez (as mais perto).

const Economia := preload("res://game/loja/economia.gd")

const MAX := 6
const PASSO := 0.035                 ## s entre dois pontos do rastro
const VIDA := [0.95, 1.1, 0.7]       ## s que o rastro dura (fogo, faíscas, raio)
const LARGURA := [0.85, 0.4, 0.55]   ## m (meia largura perto da pipa)
const DERIVA := 3.0                  ## m/s: o rastro vai com o vento
static var _mat_ponto: ShaderMaterial
static var _shader_rastro: Shader


static func _mat_brilho() -> ShaderMaterial:
	if _mat_ponto == null:
		_mat_ponto = ShaderMaterial.new()
		_mat_ponto.shader = preload("res://game/world/shaders/brilho_raro.gdshader")
	return _mat_ponto

var _efeitos := {}          ## chave (a pipa) -> {"raiz", "r", "fita", "pts", "t"}
var _t := 0.0
var relogio := -1.0         ## testes/fotos: um relógio de fora (s); < 0 = o do jogo


## A cada quadro: lista de [chave, posição da pipa, raridade (, vento)] e a câmera.
func atualizar(pipas: Array, camera: Vector3) -> void:
	var agora := relogio if relogio >= 0.0 else Time.get_ticks_msec() / 1000.0
	var dt := clampf(agora - _t, 0.0, 0.1) if _t > 0.0 else 0.016
	_t = agora
	var lista: Array = []
	for it in pipas:
		if int(it[2]) >= Economia.Raridade.LENDARIA and (it[1] as Vector3).is_finite():
			lista.append(it)
	if lista.size() > MAX and camera.is_finite():
		lista.sort_custom(func(a: Array, b: Array) -> bool:
			return (a[1] as Vector3).distance_squared_to(camera) < (b[1] as Vector3).distance_squared_to(camera))
		lista.resize(MAX)
	var querem := {}
	for it in lista:
		querem[it[0]] = true
		var e: Dictionary = _efeitos.get(it[0], {})
		if e.is_empty() or int(e["r"]) != int(it[2]):
			if not e.is_empty():
				(e["raiz"] as Node).queue_free()
			e = _criar(int(it[2]))
			_efeitos[it[0]] = e
		var vento: Vector3 = it[3] if it.size() > 3 and it[3] is Vector3 else Vector3(0, 0, 1)
		_passo(e, it[1], vento, camera, dt, agora)
	for k in _efeitos.keys():
		if not querem.has(k):
			(_efeitos[k]["raiz"] as Node).queue_free()
			_efeitos.erase(k)


func quantos() -> int:
	return _efeitos.size()


func _passo(e: Dictionary, p: Vector3, vento: Vector3, camera: Vector3, dt: float, agora: float) -> void:
	var nivel := int(e["r"]) - Economia.Raridade.LENDARIA
	var raiz: Node3D = e["raiz"]
	var esc := 1.0
	if camera.is_finite():
		esc = clampf(p.distance_to(camera) / 26.0, 1.0, 3.2)
	raiz.global_position = p
	(raiz.get_node("Pontinhos") as Node3D).scale = Vector3.ONE * esc
	var pts: Array = e["pts"]
	# os pontos antigos vão com o vento (o fogo também sobe; as faíscas caem um pouco)
	var v := vento.normalized() * DERIVA + Vector3(0, [1.1, -0.4, 0.2][nivel], 0)
	for q in pts:
		q[0] = (q[0] as Vector3) + v * dt
	if pts.is_empty() or agora - float(pts[-1][1]) >= PASSO:
		pts.append([p, agora])
	else:
		pts[-1][0] = p
	var vida: float = VIDA[nivel]
	while pts.size() > 2 and agora - float(pts[0][1]) > vida:
		pts.pop_front()
	# o primeiro ponto sempre na pipa
	pts[-1][0] = p
	_fita(e["fita"] as MeshInstance3D, pts, camera, agora, vida, LARGURA[nivel] * esc)


func _fita(mi: MeshInstance3D, pts: Array, camera: Vector3, agora: float, vida: float, larg: float) -> void:
	var im := mi.mesh as ImmediateMesh
	im.clear_surfaces()
	var n := pts.size()
	if n < 2 or not camera.is_finite():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in range(n - 1, -1, -1):
		var p: Vector3 = pts[k][0]
		var idade := clampf((agora - float(pts[k][1])) / vida, 0.0, 1.0)
		if k == n - 1:
			idade = 0.0
		var a: Vector3 = pts[mini(k + 1, n - 1)][0]
		var b: Vector3 = pts[maxi(k - 1, 0)][0]
		var ao_longo := a - b
		if ao_longo.length_squared() < 1e-6:
			ao_longo = Vector3.UP
		var lado := ao_longo.cross(p - camera)
		if lado.length_squared() < 1e-8:
			lado = Vector3.RIGHT
		lado = lado.normalized()
		# mais grosso logo atrás da pipa, afinando até a ponta
		var w := larg * (0.55 + 0.45 * sin(minf(idade * 3.0 + 0.5, PI * 0.5))) * (1.0 - idade * 0.75)
		var alfa := 1.0 - smoothstep(0.6, 1.0, idade)
		im.surface_set_color(Color(1, 1, 1, alfa))
		im.surface_set_uv(Vector2(idade, 0.0))
		im.surface_add_vertex(p - lado * w)
		im.surface_set_color(Color(1, 1, 1, alfa))
		im.surface_set_uv(Vector2(idade, 1.0))
		im.surface_add_vertex(p + lado * w)
	im.surface_end()


func _criar(r: int) -> Dictionary:
	var nivel := r - Economia.Raridade.LENDARIA   # 0, 1, 2
	var cor: Color = Economia.CORES_RARIDADE[r]
	var raiz := Node3D.new()
	raiz.name = "Raro%d" % r
	add_child(raiz)
	# a fita do rastro (fica no mundo: a malha já vem em coordenadas do mundo)
	var fita := MeshInstance3D.new()
	fita.name = "Rastro"
	fita.top_level = true
	fita.mesh = ImmediateMesh.new()
	fita.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fita.extra_cull_margin = 40.0
	if _shader_rastro == null:
		_shader_rastro = preload("res://game/world/shaders/rastro_raro.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader_rastro
	m.set_shader_parameter("tipo", nivel)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("semente", randf())
	fita.material_override = m
	raiz.add_child(fita)
	fita.global_transform = Transform3D.IDENTITY
	# as partículas: brasas subindo (fogo), faíscas caindo, estalos (raio)
	var f := CPUParticles3D.new()
	f.name = "Pontinhos"
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.3
	var cf := Curve.new()
	var gf := Gradient.new()
	var tam := 0.09
	match nivel:
		0:
			f.amount = 12
			f.lifetime = 1.0
			f.direction = Vector3.UP
			f.spread = 55.0
			f.initial_velocity_min = 0.4
			f.initial_velocity_max = 1.2
			f.gravity = Vector3(0, 1.4, 0)
			f.damping_min = 0.5
			f.damping_max = 1.0
			cf.add_point(Vector2(0.0, 1.0))
			cf.add_point(Vector2(1.0, 0.15))
			gf.set_color(0, Color(1.0, 0.92, 0.55, 1.0))
			gf.add_point(0.35, Color(1.0, 0.5, 0.1, 0.9))
			gf.set_color(1, Color(0.6, 0.08, 0.02, 0.0))
			tam = 0.1
		1:
			f.amount = 20
			f.lifetime = 0.6
			f.direction = Vector3.UP
			f.spread = 180.0
			f.initial_velocity_min = 1.6
			f.initial_velocity_max = 3.6
			f.gravity = Vector3(0, -7.0, 0)
			f.damping_min = 0.8
			f.damping_max = 1.6
			cf.add_point(Vector2(0.0, 1.0))
			cf.add_point(Vector2(1.0, 0.3))
			gf.set_color(0, Color(1.0, 1.0, 0.85, 1.0))
			gf.add_point(0.4, Color(1.0, 0.75, 0.25, 1.0))
			gf.set_color(1, Color(cor, 0.0))
			tam = 0.065
		_:
			f.amount = 10
			f.lifetime = 0.28
			f.explosiveness = 0.5
			f.direction = Vector3.UP
			f.spread = 180.0
			f.initial_velocity_min = 2.0
			f.initial_velocity_max = 4.5
			f.gravity = Vector3.ZERO
			f.damping_min = 6.0
			f.damping_max = 10.0
			cf.add_point(Vector2(0.0, 1.0))
			cf.add_point(Vector2(1.0, 0.2))
			gf.set_color(0, Color(0.95, 1.0, 1.0, 1.0))
			gf.add_point(0.5, Color(cor.lightened(0.3), 0.9))
			gf.set_color(1, Color(cor, 0.0))
			tam = 0.08
	f.scale_amount_curve = cf
	f.color_ramp = gf
	var qf := QuadMesh.new()
	qf.size = Vector2(tam, tam)
	qf.material = _mat_brilho()
	f.mesh = qf
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.emitting = true
	raiz.add_child(f)
	return {"raiz": raiz, "r": r, "fita": fita, "pts": []}
