extends Node3D
## D-136: folhas que caem quando a linha de uma pipa raspa na copa de uma
## árvore. Só visual (a linha já agarra na copa pela física, nas "bolas" dos
## obstáculos); as folhas caem girando, balançam no ar e ficam um tempo no
## chão (ou no telhado). Um desenho só (MultiMesh) para todas.

const MAX := 160
const VIDA_NO_CHAO := 25.0

var mundo: RefCounted = null   ## MundoSolido (chão e telhados)
var _mm: MultiMesh
var _folhas: Array = []   ## [pos, vel, giro, eixo, fase, idade, no_chao]
var _espera := {}         ## bola -> segundos até soltar folha de novo
var _t := 0.0


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.06)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 1.0, 1.0)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.85
	q.material = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = q
	_mm.instance_count = MAX
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300.0, -5.0, -300.0), Vector3(600.0, 60.0, 600.0))
	add_child(mi)


## `linhas`: lista de PackedVector3Array (pos) e (prev) das linhas no ar.
var _grade := {}          ## D-138: célula de 8 m -> índices das copas (rápido)
var _bolas_n := -1


func _celula(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))


func _montar_grade(bolas: Array) -> void:
	_grade.clear()
	_bolas_n = bolas.size()
	for b in bolas.size():
		var c: Vector3 = bolas[b][0]
		var r: float = bolas[b][1]
		for x in range(floori((c.x - r) / 8.0), floori((c.x + r) / 8.0) + 1):
			for z in range(floori((c.z - r) / 8.0), floori((c.z + r) / 8.0) + 1):
				var k := Vector2i(x, z)
				if not _grade.has(k):
					_grade[k] = []
				(_grade[k] as Array).append(b)


func passo(dt: float, linhas: Array, bolas: Array, cam := Vector3(INF, 0.0, INF)) -> void:
	if bolas.size() != _bolas_n:
		_montar_grade(bolas)
	_t += dt
	for k in _espera.keys():
		_espera[k] = float(_espera[k]) - dt
		if float(_espera[k]) <= 0.0:
			_espera.erase(k)
	# raspou na copa? (confere a cada 0,15 s, um ponto em cada três)
	if fmod(_t, 0.15) < dt:
		for par in linhas:
			var pos: PackedVector3Array = par[0]
			var prev: PackedVector3Array = par[1]
			var i := 1
			while i < pos.size():
				var p := pos[i]
				var mexeu := (p - prev[i]).length() if i < prev.size() else 0.0
				var perto_cam := cam.x == INF or p.distance_squared_to(cam) < 3600.0
				if mexeu > 0.001 and perto_cam and _grade.has(_celula(p)):
					for b in _grade[_celula(p)]:
						var bola: Array = bolas[b]
						var c: Vector3 = bola[0]
						var r: float = bola[1]
						if absf(p.y - c.y) < r * 1.1 and p.distance_squared_to(c) < r * r * 1.15:
							if not _espera.has(b):
								_espera[b] = 0.35
								for n in randi_range(2, 4):
									_soltar(p + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), randf_range(-0.3, 0.3)))
				i += 3
	# folhas no ar: caem devagar, balançando e girando
	var vivas: Array = []
	for f in _folhas:
		var idade: float = f[5] + dt
		f[5] = idade
		if f[6]:
			if idade < VIDA_NO_CHAO:
				vivas.append(f)
			continue
		var pos: Vector3 = f[0]
		var vel: Vector3 = f[1]
		var fase: float = f[4]
		vel.y = move_toward(vel.y, -0.7, 2.5 * dt)
		var bal := Vector3(sin(_t * 3.1 + fase), 0.0, cos(_t * 2.3 + fase * 1.7)) * 0.6
		vel.x = lerpf(vel.x, bal.x, 2.0 * dt)
		vel.z = lerpf(vel.z, bal.z, 2.0 * dt)
		pos += vel * dt
		f[2] = float(f[2]) + dt * 5.0
		var chao := 0.02
		if mundo != null:
			chao = float(mundo.call("chao", pos.x, pos.z, pos.y + 0.05)) + 0.02
		if pos.y <= chao:
			pos.y = chao
			f[6] = true
			f[5] = 0.0
		f[0] = pos
		f[1] = vel
		vivas.append(f)
	_folhas = vivas
	_mm.visible_instance_count = _folhas.size()
	for i in _folhas.size():
		var f: Array = _folhas[i]
		var b := Basis(f[3] as Vector3, float(f[2]))
		if f[6]:
			b = Basis(Vector3.RIGHT, -PI * 0.5).rotated(Vector3.UP, float(f[4]))
		_mm.set_instance_transform(i, Transform3D(b, f[0]))
		var some := clampf((VIDA_NO_CHAO - float(f[5])) / 3.0, 0.0, 1.0) if f[6] else 1.0
		var verde := Color(0.18 + 0.15 * sin(float(f[4])), 0.42 + 0.1 * cos(float(f[4]) * 2.0), 0.1)
		_mm.set_instance_color(i, verde.lerp(Color(0.45, 0.4, 0.2), 0.3 if f[6] else 0.0) * Color(1, 1, 1, some))


func _soltar(p: Vector3) -> void:
	if _folhas.size() >= MAX:
		_folhas.pop_front()
	var eixo := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	_folhas.append([p, Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.3), randf_range(-0.5, 0.5)), randf() * TAU, eixo, randf() * TAU, 0.0, false])


func quantas() -> int:
	return _folhas.size()
