extends Node3D
## D-348: a rabiola ENROLADA presa na pipa que está na sua mão (como no Manda
## Busca, mas de fitinhas de verdade). Um rolo pendurado no bico de baixo por
## um pedacinho de barbante e as pontas das fitinhas soltas para fora dele.
## O rolo balança como um pêndulo e as fitinhas tremulam com o vento e com o
## movimento da sua mão (mexer a tela, andar, pular, INSPECIONAR).
## Só desenho: a rabiola de verdade (a da física) nasce enrolada quando a
## pipa sai da mão e desenrola no ar (Flyer.rabiola_solta, D-206).

const MOLA := 700.0           ## 1/s²: o rolo segue a mão
const AMORTECE := 28.0        ## 1/s
const FOLGA_ROLO := 0.025     ## m: o máximo que ele sai do lugar
const RAIO := 0.03            ## m
const LARGO := 0.09           ## m (o comprimento do rolo)
const N_FITAS := 22
const PONTOS := 4             ## pontos de cada fitinha
const LARG_FITA := 0.011      ## m
const VENTO_K := 9.0          ## 1/s: o quanto o ar arrasta a fitinha
const VENTO_MAO := 0.35       ## perto do chão, na mão, o vento é mais fraco que lá em cima

var _rolo: MeshInstance3D
var _mat_rolo: ShaderMaterial
var _fitas_no: MeshInstance3D
var _malha := ImmediateMesh.new()
var _mat_fitas: StandardMaterial3D
var _p := Vector3.INF          ## centro do rolo (pêndulo)
var _pv := Vector3.ZERO        ## posição anterior
var _fitas: Array = []         ## [{raiz_local: Vector3, pos: PackedVector3Array, prev: PackedVector3Array, seg: float, cor: Color}]
var _cores: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rolo = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = RAIO * 0.92
	cil.bottom_radius = RAIO * 0.92
	cil.height = LARGO
	cil.radial_segments = 14
	cil.rings = 1
	_rolo.mesh = cil
	_mat_rolo = ShaderMaterial.new()
	_mat_rolo.shader = preload("res://game/world/shaders/rolo_rabiola.gdshader")
	_rolo.material_override = _mat_rolo
	_rolo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rolo)
	_fitas_no = MeshInstance3D.new()
	_fitas_no.mesh = _malha
	_mat_fitas = StandardMaterial3D.new()
	_mat_fitas.vertex_color_use_as_albedo = true
	_mat_fitas.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_fitas.roughness = 0.7
	_fitas_no.material_override = _mat_fitas
	_fitas_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fitas_no)
	top_level = true


## As cores das fitinhas da sua rabiola.
func cores(c: Array) -> void:
	if c == _cores or c.is_empty():
		return
	_cores = c.duplicate()
	_mat_rolo.set_shader_parameter("c0", _cores[0])
	_mat_rolo.set_shader_parameter("c1", _cores[1 % _cores.size()])
	_mat_rolo.set_shader_parameter("c2", _cores[2 % _cores.size()])
	_fitas.clear()


## Para os testes: as pontas das fitinhas e o centro do rolo.
func pontas() -> PackedVector3Array:
	var out := PackedVector3Array()
	for f in _fitas:
		var pos: PackedVector3Array = f["pos"]
		out.append(pos[pos.size() - 1])
	return out


func centro() -> Vector3:
	return _p


## Volta ao começo (a pipa apareceu de novo na mão).
func reiniciar() -> void:
	_p = Vector3.INF
	_fitas.clear()


## ancora: onde a rabiola amarra (bico de baixo) no mundo; alvo: onde o rolo
## fica (segurado junto com a pipa, na frente do papel, logo acima da mão);
## lado: a vareta atravessada (o rolo fica deitado nela); vento: m/s no mundo.
func atualizar(ancora: Vector3, alvo: Vector3, lado: Vector3, vento: Vector3, delta: float) -> void:
	if not ancora.is_finite() or not alvo.is_finite():
		return
	var dt := clampf(delta, 1.0 / 240.0, 1.0 / 20.0)
	var v_ar := vento * VENTO_MAO
	# o rolo vai junto com a mão, com uma molinha (quando a mão mexe ele
	# balança um tiquinho: está só apertado contra a pipa)
	if not _p.is_finite() or _p.distance_to(alvo) > 0.5:
		_p = alvo
		_pv = Vector3.ZERO
	var acel := (alvo - _p) * MOLA - _pv * AMORTECE + v_ar * 0.15
	_pv += acel * dt
	_p += _pv * dt
	if _p.distance_to(alvo) > FOLGA_ROLO:
		_p = alvo + (_p - alvo).normalized() * FOLGA_ROLO
	var eixo := lado.normalized() if lado.length() > 1e-4 else Vector3.RIGHT
	var cima := (alvo - ancora).normalized()
	if not cima.is_finite() or cima.length() < 0.5:
		cima = Vector3.UP
	eixo = (eixo - cima * eixo.dot(cima)).normalized()
	if not eixo.is_finite() or eixo.length() < 0.5:
		eixo = cima.cross(Vector3.FORWARD).normalized()
	# o cilindro tem o eixo em Y: Y = a vareta atravessada, X = para cima
	_rolo.global_transform = Transform3D(Basis(cima, eixo, cima.cross(eixo).normalized()), _p)
	_fitinhas(_rolo.global_transform, v_ar, dt)
	_desenhar(ancora)


func _criar_fitas(t: Transform3D) -> void:
	_fitas.clear()
	_rng.seed = 348
	var nc := maxi(1, _cores.size())
	for i in N_FITAS:
		var a := _rng.randf() * TAU
		var y := _rng.randf_range(-0.45, 0.45) * LARGO
		var raiz := Vector3(cos(a) * RAIO, y, sin(a) * RAIO)
		var comp := _rng.randf_range(0.07, 0.15)
		var pos := PackedVector3Array()
		var prev := PackedVector3Array()
		var w := t * raiz
		for k in PONTOS:
			var p := w + Vector3.DOWN * comp * float(k) / float(PONTOS - 1)
			pos.append(p)
			prev.append(p)
		var cor: Color = _cores[i % nc] if not _cores.is_empty() else Color(0.9, 0.2, 0.2)
		_fitas.append({"raiz": raiz, "pos": pos, "prev": prev, "seg": comp / float(PONTOS - 1), "cor": cor, "fase": _rng.randf() * TAU})


func _fitinhas(t: Transform3D, v_ar: Vector3, dt: float) -> void:
	if _fitas.is_empty():
		_criar_fitas(t)
	var tempo := Time.get_ticks_msec() / 1000.0
	for f in _fitas:
		var pos: PackedVector3Array = f["pos"]
		var prev: PackedVector3Array = f["prev"]
		var seg := float(f["seg"])
		pos[0] = t * (f["raiz"] as Vector3)
		prev[0] = pos[0]
		# o vento tremula (rajadinhas diferentes em cada fita)
		var trem := 0.55 + 0.45 * sin(tempo * 13.0 + float(f["fase"]))
		for k in range(1, pos.size()):
			var v := (pos[k] - prev[k]) / dt
			var a := Vector3(0.0, -9.8, 0.0) + (v_ar * trem - v) * VENTO_K
			var n := pos[k] + (pos[k] - prev[k]) * 0.96 + a * dt * dt
			prev[k] = pos[k]
			pos[k] = n
		for it in 2:
			for k in range(1, pos.size()):
				var d := pos[k] - pos[k - 1]
				var l := d.length()
				if l > 1e-6:
					pos[k] = pos[k - 1] + d / l * seg
			# não entra no rolo
			for k in range(1, pos.size()):
				var c := t.affine_inverse() * pos[k]
				var r := Vector2(c.x, c.z).length()
				if r < RAIO * 1.05 and absf(c.y) < LARGO * 0.5:
					var s := RAIO * 1.05 / maxf(r, 1e-4)
					pos[k] = t * Vector3(c.x * s, c.y, c.z * s)
		f["pos"] = pos
		f["prev"] = prev


func _desenhar(ancora: Vector3) -> void:
	_malha.clear_surfaces()
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var olho := cam.global_position if cam != null else ancora + Vector3.BACK
	# o barbante do bico até o rolo
	_fita_reta(ancora, _p, Color(0.93, 0.93, 0.9), 0.0016, olho)
	for f in _fitas:
		var pos: PackedVector3Array = f["pos"]
		var cor: Color = f["cor"]
		for k in range(1, pos.size()):
			_fita_reta(pos[k - 1], pos[k], cor.darkened(0.06 * k), LARG_FITA * (1.0 - 0.15 * k), olho)
	_malha.surface_end()


func _fita_reta(a: Vector3, b: Vector3, cor: Color, largura: float, olho: Vector3) -> void:
	var dir := b - a
	if dir.length() < 1e-6:
		return
	var lado := dir.cross(olho - a).normalized() * largura * 0.5
	if not lado.is_finite():
		return
	_malha.surface_set_color(cor)
	_malha.surface_add_vertex(a - lado)
	_malha.surface_add_vertex(a + lado)
	_malha.surface_add_vertex(b + lado)
	_malha.surface_add_vertex(a - lado)
	_malha.surface_add_vertex(b + lado)
	_malha.surface_add_vertex(b - lado)
