extends Node3D
## D-354: os efeitos e objetos dos emotes (só enfeite). Cada tipo cria o que
## precisa em `comecar`, mexe a cada quadro em `passo` (com a pose do boneco:
## as mãos e a cabeça de verdade) e some em `acabar` (as partículas que já
## saíram terminam sozinhas). Tudo sem luz nova nem sombra (no iPhone uma luz
## nova faz montar o desenho de tudo de novo): o brilho vem das partículas
## (o mesmo desenho das raras: bolinha, estrela, coração, pipinha, clarão).

const SHADER_PONTO := preload("res://game/world/shaders/brilho_raro.gdshader")
static var _mats := {}

var p: Node3D            ## o Pessoa
var tipo := ""
var _t := 0.0
var _parts: Array = []   ## CPUParticles3D deste efeito
var _fita: MeshInstance3D
var _obj: Node3D
var _obj2: Node3D
var _som: AudioStreamPlayer3D
var _rastro: Array = []
var _raio_vida := 0.0
var _rng := RandomNumberGenerator.new()
var _pivo: Node3D
var _feixe: MeshInstance3D


static func mat(forma: int) -> ShaderMaterial:
	if not _mats.has(forma):
		var m := ShaderMaterial.new()
		m.shader = SHADER_PONTO
		m.set_shader_parameter("forma", forma)
		m.set_shader_parameter("miolo_forca", 0.5)
		_mats[forma] = m
	return _mats[forma]


func _particulas(forma: int, n: int, vida: float, tam: float, cores: Array, local := false) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.local_coords = local
	f.amount = n
	f.lifetime = vida
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	q.material = mat(forma)
	f.mesh = q
	var g := Gradient.new()
	g.set_color(0, cores[0])
	if cores.size() > 2:
		g.add_point(0.5, cores[1])
	g.set_color(1, cores[-1])
	f.color_ramp = g
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	_parts.append(f)
	return f


func _fita_mi() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.top_level = true
	mi.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 30.0
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	return mi


var _anel: MeshInstance3D
var _anel_mat: ShaderMaterial
var _raridade := 0
const SHADER_LUZ := preload("res://game/world/shaders/emote_luz.gdshader")
const CORES_RARIDADE := [Color(0.8, 0.82, 0.86), Color(0.3, 0.62, 1.0), Color(0.72, 0.38, 1.0), Color(1.0, 0.75, 0.2)]


## D-355: anel de luz no chão (raro para cima) e estrelinhas subindo dele
## (épico e lendário), na cor da raridade.
func _luz_da_raridade(r: int) -> void:
	_raridade = r
	if r < 1:
		return
	_anel = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.9) * (1.0 + 0.15 * (r - 1))
	_anel.mesh = pm
	_anel_mat = ShaderMaterial.new()
	_anel_mat.shader = SHADER_LUZ
	_anel_mat.set_shader_parameter("modo", 0)
	_anel_mat.set_shader_parameter("cor", CORES_RARIDADE[r])
	_anel_mat.set_shader_parameter("forca", 0.0)
	_anel.material_override = _anel_mat
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel.top_level = true
	add_child(_anel)
	if r >= 2:
		var cr: Color = CORES_RARIDADE[r]
		var f := _particulas(1, 10 + 6 * (r - 2), 1.4, 0.12, [Color(1, 1, 1, 0.0), Color(cr.lightened(0.3), 1.0), Color(cr, 0.0)])
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		f.emission_ring_axis = Vector3.UP
		f.emission_ring_radius = 0.85
		f.emission_ring_inner_radius = 0.6
		f.emission_ring_height = 0.02
		f.direction = Vector3.UP
		f.spread = 8.0
		f.initial_velocity_min = 0.5
		f.initial_velocity_max = 1.0
		f.gravity = Vector3.ZERO
		f.set_meta("chao", true)


func comecar(pessoa: Node3D, qual: String, raridade := 0) -> void:
	p = pessoa
	tipo = qual
	_luz_da_raridade(raridade)
	_rng.seed = hash(qual) + Time.get_ticks_msec()
	match tipo:
		"coracoes":
			var f := _particulas(2, 12, 1.8, 0.22, [Color(1.0, 0.5, 0.66, 1.0), Color(1.0, 0.3, 0.5, 0.95), Color(1.0, 0.3, 0.5, 0.0)])
			f.direction = Vector3.UP
			f.spread = 25.0
			f.initial_velocity_min = 0.45
			f.initial_velocity_max = 0.85
			f.gravity = Vector3(0, 0.15, 0)
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			f.emission_sphere_radius = 0.05
		"brilho_dedo":
			var f2 := _particulas(1, 6, 0.6, 0.14, [Color(1, 1, 0.9, 1), Color(1.0, 0.85, 0.4, 1), Color(1.0, 0.8, 0.3, 0.0)])
			f2.spread = 180.0
			f2.initial_velocity_min = 0.1
			f2.initial_velocity_max = 0.3
			f2.gravity = Vector3.ZERO
		"rabiola":
			_fita = _fita_mi()
		"carretilha":
			_obj = _carretilha()
			var f3 := _particulas(0, 18, 0.5, 0.06, [Color(1, 1, 0.8, 1), Color(1.0, 0.7, 0.2, 1), Color(1.0, 0.4, 0.1, 0.0)])
			f3.spread = 180.0
			f3.initial_velocity_min = 1.4
			f3.initial_velocity_max = 3.0
			f3.gravity = Vector3(0, -6.0, 0)
			var f4 := _particulas(1, 14, 0.8, 0.18, [Color(1, 1, 0.9, 1), Color(1.0, 0.8, 0.3, 1), Color(1.0, 0.7, 0.2, 0.0)])
			f4.one_shot = true
			f4.explosiveness = 1.0
			f4.spread = 180.0
			f4.initial_velocity_min = 1.0
			f4.initial_velocity_max = 2.2
			f4.gravity = Vector3.ZERO
			f4.damping_min = 2.0
			f4.damping_max = 3.0
			f4.emitting = false
		"pipinhas":
			var f5 := _particulas(3, 26, 2.8, 0.26, [Color(1, 1, 1, 1), Color(1, 1, 1, 0.0)])
			f5.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			f5.emission_box_extents = Vector3(1.6, 0.1, 1.6)
			f5.direction = Vector3.DOWN
			f5.spread = 30.0
			f5.initial_velocity_min = 0.2
			f5.initial_velocity_max = 0.5
			f5.gravity = Vector3(0, -0.7, 0)
			f5.damping_min = 0.3
			f5.damping_max = 0.6
			var cores := Gradient.new()
			cores.set_color(0, Color(1.0, 0.25, 0.25))
			cores.add_point(0.25, Color(1.0, 0.85, 0.15))
			cores.add_point(0.5, Color(0.2, 0.8, 0.35))
			cores.add_point(0.75, Color(0.25, 0.5, 1.0))
			cores.set_color(1, Color(0.75, 0.35, 1.0))
			f5.color_initial_ramp = cores
			# a cor sorteada some no fim (o color_ramp multiplica)
			var g5 := Gradient.new()
			g5.set_color(0, Color(1, 1, 1, 1))
			g5.add_point(0.8, Color(1, 1, 1, 1))
			g5.set_color(1, Color(1, 1, 1, 0))
			f5.color_ramp = g5
		"coroa":
			_obj = _coroa()
			_feixe = MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.55
			cm.bottom_radius = 0.75
			cm.height = 6.0
			cm.cap_top = false
			cm.cap_bottom = false
			cm.radial_segments = 20
			_feixe.mesh = cm
			var mfx := ShaderMaterial.new()
			mfx.shader = SHADER_LUZ
			mfx.set_shader_parameter("modo", 1)
			mfx.set_shader_parameter("cor", Color(1.0, 0.8, 0.35))
			mfx.set_shader_parameter("forca", 0.0)
			_feixe.material_override = mfx
			_feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_feixe.top_level = true
			add_child(_feixe)
			var f6 := _particulas(1, 26, 1.8, 0.14, [Color(1, 1, 0.85, 1), Color(1.0, 0.8, 0.3, 1), Color(1.0, 0.7, 0.2, 0.0)])
			f6.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			f6.emission_ring_axis = Vector3.UP
			f6.emission_ring_radius = 0.75
			f6.emission_ring_inner_radius = 0.55
			f6.emission_ring_height = 0.05
			f6.direction = Vector3.UP
			f6.spread = 10.0
			f6.initial_velocity_min = 0.5
			f6.initial_velocity_max = 1.1
			f6.gravity = Vector3.ZERO
			var f7 := _particulas(4, 3, 1.0, 1.6, [Color(1.0, 0.85, 0.4, 0.5), Color(1.0, 0.8, 0.3, 0.0)])
			f7.one_shot = true
			f7.explosiveness = 1.0
			f7.gravity = Vector3.ZERO
			f7.initial_velocity_max = 0.0
			f7.emitting = false
		"pipa_voadora":
			_obj = _pipinha()
			_fita = _fita_mi()
			var f8 := _particulas(1, 16, 0.7, 0.12, [Color(1, 1, 1, 1), Color(0.6, 0.9, 1.0, 1), Color(0.5, 0.8, 1.0, 0.0)])
			f8.spread = 180.0
			f8.initial_velocity_min = 0.05
			f8.initial_velocity_max = 0.2
			f8.gravity = Vector3.ZERO
			f8.emitting = false
		"trovao":
			var f9 := _particulas(1, 22, 0.35, 0.12, [Color(0.9, 1, 1, 1), Color(0.4, 0.85, 1.0, 1), Color(0.3, 0.6, 1.0, 0.0)])
			f9.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			f9.emission_sphere_radius = 0.55
			f9.spread = 180.0
			f9.initial_velocity_min = 0.6
			f9.initial_velocity_max = 1.6
			f9.gravity = Vector3.ZERO
			var f10 := _particulas(4, 2, 0.45, 1.3, [Color(0.85, 0.95, 1.0, 0.4), Color(0.6, 0.8, 1.0, 0.0)])
			f10.one_shot = true
			f10.explosiveness = 1.0
			f10.initial_velocity_max = 0.0
			f10.gravity = Vector3.ZERO
			f10.emitting = false
			_fita = _fita_mi()
			_som = AudioStreamPlayer3D.new()
			_som.stream = load("res://assets/sons/trovao_1.ogg")
			_som.volume_db = -4.0
			_som.unit_size = 12.0
			add_child(_som)
		"vento":
			_pivo = Node3D.new()
			add_child(_pivo)
			var f11 := _particulas(0, 40, 1.2, 0.07, [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.0)], true)
			_parts.erase(f11)
			remove_child(f11)
			_pivo.add_child(f11)
			_parts.append(f11)
			f11.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			f11.emission_ring_axis = Vector3.UP
			f11.emission_ring_radius = 0.95
			f11.emission_ring_inner_radius = 0.75
			f11.emission_ring_height = 1.6
			f11.direction = Vector3.UP
			f11.spread = 5.0
			f11.initial_velocity_min = 0.3
			f11.initial_velocity_max = 0.7
			f11.gravity = Vector3.ZERO
			var f12 := _particulas(3, 10, 1.6, 0.11, [Color(0.35, 0.75, 0.3, 0.0), Color(0.4, 0.8, 0.3, 1.0), Color(0.4, 0.75, 0.3, 0.0)], true)
			_parts.erase(f12)
			remove_child(f12)
			_pivo.add_child(f12)
			_parts.append(f12)
			f12.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			f12.emission_ring_axis = Vector3.UP
			f12.emission_ring_radius = 1.1
			f12.emission_ring_inner_radius = 0.9
			f12.emission_ring_height = 1.2
			f12.direction = Vector3.UP
			f12.initial_velocity_min = 0.4
			f12.initial_velocity_max = 0.8
			f12.gravity = Vector3.ZERO
	passo(0.0, 0.0)


func acabar() -> void:
	for f in _parts:
		if is_instance_valid(f):
			(f as CPUParticles3D).emitting = false
	for o in [_obj, _obj2, _fita, _anel, _feixe]:
		if o != null and is_instance_valid(o):
			(o as Node3D).visible = false
	if p != null and is_instance_valid(p):
		p.set("emote_olhar", Vector3.INF)
	set_meta("acabando", true)
	get_tree().create_timer(3.0).timeout.connect(queue_free)


func passo(t: float, dt: float) -> void:
	_t = t
	if p == null or not is_instance_valid(p) or has_meta("acabando"):
		return
	var md: Vector3 = p.call("mao_no_mundo", "d")
	var me: Vector3 = p.call("mao_no_mundo", "e")
	var cab: Vector3 = p.call("cabeca_no_mundo")
	var gb := p.global_basis
	if _anel != null:
		_anel.global_position = p.global_position + Vector3(0, 0.03, 0)
		_anel_mat.set_shader_parameter("forca", smoothstep(0.0, 0.35, t))
	for f0 in _parts:
		if (f0 as Node).has_meta("chao"):
			(f0 as CPUParticles3D).global_position = p.global_position + Vector3(0, 0.05, 0)
	match tipo:
		"coracoes":
			var f: CPUParticles3D = _parts[0]
			f.global_position = (md + me) * 0.5 - gb.z * 0.08 + Vector3(0, 0.05, 0)
			f.emitting = t > 0.3 and t < 2.4
		"brilho_dedo":
			var f2: CPUParticles3D = _parts[0]
			f2.global_position = md + Vector3(0, 0.1, 0)
			f2.emitting = t > 0.2
		"rabiola":
			_desenhar_rabiola(md, t)
		"carretilha":
			var meio := (md + me) * 0.5
			var eixo := (md - me)
			if eixo.length() < 0.05:
				eixo = gb.x
			eixo = eixo.normalized()
			var gira := t * (18.0 if t < 2.0 else 6.0)
			var b := Basis.looking_at(eixo, Vector3.UP).orthonormalized()
			_obj.global_transform = Transform3D(b * Basis(Vector3.FORWARD, gira), meio - gb.z * 0.02)
			var f3: CPUParticles3D = _parts[0]
			f3.global_position = meio
			f3.emitting = t > 0.3 and t < 2.0
			var f4: CPUParticles3D = _parts[1]
			f4.global_position = meio
			if t >= 2.1 and not f4.has_meta("foi"):
				f4.set_meta("foi", true)
				f4.restart()
				f4.emitting = true
		"pipinhas":
			var f5: CPUParticles3D = _parts[0]
			f5.global_position = p.global_position + Vector3(0, 3.4, 0)
			f5.emitting = t > 0.2 and t < 3.0
		"coroa":
			_feixe.global_position = p.global_position + Vector3(0, 3.0, 0)
			var fx_f := smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(2.2, 3.4, t))
			(_feixe.material_override as ShaderMaterial).set_shader_parameter("forca", fx_f)
			var u := smoothstep(0.3, 1.4, t)
			var topo := cab + Vector3(0, 0.17, 0)
			_obj.global_position = topo + Vector3(0, 1.3 * (1.0 - u), 0)
			_obj.rotation.y = t * 1.2 * (1.0 - u) + p.global_rotation.y
			var f6: CPUParticles3D = _parts[0]
			f6.global_position = p.global_position + Vector3(0, 0.05, 0)
			f6.emitting = t > 0.2 and t < 3.4
			var f7: CPUParticles3D = _parts[1]
			f7.global_position = topo
			if t >= 1.35 and not f7.has_meta("foi"):
				f7.set_meta("foi", true)
				f7.emitting = true
		"pipa_voadora":
			_pipa_voadora(md, me, t, gb)
		"trovao":
			var f9: CPUParticles3D = _parts[0]
			f9.global_position = p.global_position + Vector3(0, 1.1, 0) if t < 1.0 else md
			f9.emitting = t < 2.4
			if t >= 1.0 and not _parts[1].has_meta("foi"):
				_parts[1].set_meta("foi", true)
				(_parts[1] as CPUParticles3D).global_position = md
				(_parts[1] as CPUParticles3D).emitting = true
				_som.global_position = md
				_som.play()
				_raio_vida = 0.4
				(_parts[0] as CPUParticles3D).emission_sphere_radius = 0.15
			if _raio_vida > 0.0:
				_raio_vida -= dt
				_desenhar_raio(md)
			elif _fita != null:
				(_fita.mesh as ImmediateMesh).clear_surfaces()
		"vento":
			_pivo.global_position = p.global_position
			_pivo.rotation.y += dt * 5.0


# --- os objetos ----------------------------------------------------------------

func _carretilha() -> Node3D:
	var raiz := Node3D.new()
	raiz.top_level = true
	add_child(raiz)
	var linha := MeshInstance3D.new()
	var cl := CylinderMesh.new()
	cl.top_radius = 0.07
	cl.bottom_radius = 0.07
	cl.height = 0.07
	cl.radial_segments = 18
	linha.mesh = cl
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(0.9, 0.15, 0.15)
	ml.roughness = 0.6
	linha.material_override = ml
	linha.rotation.x = PI * 0.5
	raiz.add_child(linha)
	for lado in [-1.0, 1.0]:
		var aro := MeshInstance3D.new()
		var ca := CylinderMesh.new()
		ca.top_radius = 0.1
		ca.bottom_radius = 0.1
		ca.height = 0.008
		ca.radial_segments = 18
		aro.mesh = ca
		var ma := StandardMaterial3D.new()
		ma.albedo_color = Color(0.12, 0.12, 0.14)
		ma.metallic = 0.6
		ma.roughness = 0.35
		aro.material_override = ma
		aro.rotation.x = PI * 0.5
		aro.position = Vector3(0, 0, 0.04 * lado)
		raiz.add_child(aro)
		# um furinho claro no aro (para ver girando)
		var furo := MeshInstance3D.new()
		var cf := CylinderMesh.new()
		cf.top_radius = 0.014
		cf.bottom_radius = 0.014
		cf.height = 0.012
		furo.mesh = cf
		var mf := StandardMaterial3D.new()
		mf.albedo_color = Color(1.0, 0.8, 0.25)
		mf.emission_enabled = true
		mf.emission = Color(1.0, 0.7, 0.2)
		furo.material_override = mf
		furo.rotation.x = PI * 0.5
		furo.position = Vector3(0.065, 0, 0.042 * lado)
		raiz.add_child(furo)
	for n in raiz.get_children():
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


func _coroa() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var r := 0.12
	var h := 0.05
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		# a faixa (por fora e por dentro)
		for q in [[p0, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)], [p0, p1 + Vector3(0, h, 0), p1]]:
			for v in q:
				st.set_normal(Vector3(v.x, 0, v.z).normalized())
				st.add_vertex(v)
			for v in [q[0], q[2], q[1]]:
				st.set_normal(-Vector3(v.x, 0, v.z).normalized())
				st.add_vertex(v)
	# cinco pontas
	for k in 5:
		var a := TAU * k / 5.0
		var c := Vector3(cos(a) * r, h, sin(a) * r)
		var t := Vector3(-sin(a), 0, cos(a)) * 0.045
		var ponta := Vector3(cos(a) * r * 1.05, h + 0.07, sin(a) * r * 1.05)
		var nn := Vector3(cos(a), 0.3, sin(a)).normalized()
		for v in [c - t, ponta, c + t]:
			st.set_normal(nn)
			st.add_vertex(v)
		for v in [c - t, c + t, ponta]:
			st.set_normal(-nn)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.78, 0.25)
	m.metallic = 0.85
	m.roughness = 0.22
	m.emission_enabled = true
	m.emission = Color(0.55, 0.35, 0.05)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	# pedrinhas nas pontas
	for k in 5:
		var a := TAU * k / 5.0
		var pedra := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.013
		sm.height = 0.026
		sm.radial_segments = 8
		sm.rings = 4
		pedra.mesh = sm
		var mp := StandardMaterial3D.new()
		mp.albedo_color = [Color(0.9, 0.1, 0.15), Color(0.15, 0.4, 1.0), Color(0.1, 0.8, 0.35)][k % 3]
		mp.emission_enabled = true
		mp.emission = mp.albedo_color * 0.6
		pedra.material_override = mp
		pedra.position = Vector3(cos(a) * 0.127, 0.085, sin(a) * 0.127)
		pedra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(pedra)
	return mi


func _pipinha() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := Vector3(0, 0.24, 0)
	var baixo := Vector3(0, -0.3, 0)
	var esq := Vector3(-0.19, 0.04, 0)
	var dir := Vector3(0.19, 0.04, 0)
	var cores := [Color(0.1, 0.7, 0.3), Color(1.0, 0.85, 0.1), Color(0.15, 0.35, 0.9), Color(1.0, 0.85, 0.1)]
	var tris := [[topo, dir, Vector3.ZERO], [dir, baixo, Vector3.ZERO], [baixo, esq, Vector3.ZERO], [esq, topo, Vector3.ZERO]]
	for k in 4:
		var c: Color = cores[k]
		for v in tris[k]:
			st.set_color(c)
			st.set_normal(Vector3.BACK)
			st.add_vertex(v + Vector3(0, 0.04, 0) * (1.0 if v == Vector3.ZERO else 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	return mi


# --- os desenhos de cada quadro -------------------------------------------------

const ARCO := [Color(1.0, 0.25, 0.25), Color(1.0, 0.6, 0.1), Color(1.0, 0.9, 0.15), Color(0.2, 0.8, 0.35), Color(0.25, 0.5, 1.0), Color(0.7, 0.35, 1.0)]


## A rabiola girando em espiral em cima da mão (mais longe, mais atrasada).
func _desenhar_rabiola(mao: Vector3, t: float) -> void:
	var pts: Array = []
	var n := 20
	for i in n:
		var u := float(i) / (n - 1)
		var ang := t * TAU * 1.0 - u * 2.6
		var raio := 0.06 + u * 0.85
		pts.append(mao + Vector3(cos(ang) * raio, 0.08 - u * 0.25 + sin(t * 7.0 - u * 6.0) * 0.06 * u, sin(ang) * raio))
	_tira(pts, 0.05, true)


## Uma tira colorida pelos pontos (virada para a câmera), afinando na ponta.
func _tira(pts: Array, larg: float, arco_iris: bool, cor := Color.WHITE) -> void:
	var im := _fita.mesh as ImmediateMesh
	im.clear_surfaces()
	if pts.size() < 2:
		return
	var cam := get_viewport().get_camera_3d()
	var olho := cam.global_position if cam != null else Vector3(0, 2, 5)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var c: Vector3 = pts[i]
		var lado := (b - a).cross(olho - c)
		lado = lado.normalized() if lado.length_squared() > 1e-8 else Vector3.UP
		var u := float(i) / (pts.size() - 1)
		var w := larg * (1.0 - 0.6 * u)
		var cc: Color = ARCO[int(u * 11.99) % ARCO.size()] if arco_iris else cor
		cc.a = 1.0 - 0.5 * u * u
		im.surface_set_color(cc)
		im.surface_add_vertex(c - lado * w)
		im.surface_set_color(cc)
		im.surface_add_vertex(c + lado * w)
	im.surface_end()


func _pipa_voadora(md: Vector3, me: Vector3, t: float, gb: Basis) -> void:
	var centro := p.global_position + Vector3(0, 3.0, 0)
	var raio := 2.5
	var fr := -gb.z
	var th0 := atan2(fr.z, fr.x)
	var na_mao := md + Vector3(0, 0.22, 0) + fr * 0.05
	var pos := na_mao
	var voando := false
	if t < 0.45:
		pos = na_mao
	elif t < 1.0:
		var u := smoothstep(0.45, 1.0, t)
		var alvo := centro + Vector3(cos(th0), 0, sin(th0)) * raio
		pos = na_mao.lerp(alvo, u) + Vector3(0, sin(u * PI) * 0.8, 0)
		voando = true
	elif t < 3.6:
		var th := th0 + (t - 1.0) / 2.6 * TAU * 1.25
		pos = centro + Vector3(cos(th), 0, sin(th)) * raio + Vector3(0, 0.45 * sin(th * 2.0), 0)
		voando = true
	elif t < 4.0:
		var th2 := th0 + TAU * 1.25
		var de := centro + Vector3(cos(th2), 0, sin(th2)) * raio
		pos = de.lerp(na_mao, smoothstep(3.6, 4.0, t))
		voando = true
	# a pipinha de frente para o centro, inclinada para onde vai
	var anterior: Vector3 = _rastro[-1] if not _rastro.is_empty() else pos
	var vel := pos - anterior
	var para_fora := (pos - centro)
	para_fora.y = 0.0
	if not voando or para_fora.length() < 0.1:
		para_fora = -fr
	var up := Vector3.UP
	if vel.length() > 0.001:
		up = (Vector3.UP * 0.5 + vel.normalized()).normalized()
	var z := para_fora.normalized()
	var x := up.cross(z).normalized()
	if x.length() < 0.5:
		x = gb.x
	var y := z.cross(x).normalized()
	_obj.global_transform = Transform3D(Basis(x, y, z), pos)
	# rastro (a rabiolinha) e a linha da mão esquerda até ela
	if voando:
		_rastro.append(pos)
		if _rastro.size() > 14:
			_rastro.pop_front()
		p.set("emote_olhar", pos)
	else:
		_rastro.clear()
		p.set("emote_olhar", Vector3.INF)
	var f8: CPUParticles3D = _parts[0]
	f8.global_position = pos
	f8.emitting = voando
	if _rastro.size() >= 2:
		var r := _rastro.duplicate()
		r.reverse()
		_tira(r, 0.03, true)
	else:
		(_fita.mesh as ImmediateMesh).clear_surfaces()
	if voando:
		# a linha fininha (da mão esquerda até a pipa), desenhada como tira à parte
		var im := _fita.mesh as ImmediateMesh
		var cam := get_viewport().get_camera_3d()
		var olho := cam.global_position if cam != null else Vector3(0, 2, 5)
		var lado := (pos - me).cross(olho - me).normalized() * 0.004
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for v in [me - lado, me + lado, pos - lado, pos + lado]:
			im.surface_set_color(Color(0.95, 0.95, 0.95, 0.9))
			im.surface_add_vertex(v)
		im.surface_end()


func _desenhar_raio(mao: Vector3) -> void:
	var im := _fita.mesh as ImmediateMesh
	im.clear_surfaces()
	var topo := mao + Vector3(_rng.randf_range(-3, 3), 26.0, _rng.randf_range(-3, 3))
	var pts: Array = []
	var n := 14
	for k in n + 1:
		var u := float(k) / n
		var pp := topo.lerp(mao, u)
		if k > 0 and k < n:
			pp += Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 1.1 * (1.0 - u * 0.7)
		pts.append(pp)
	var cam := get_viewport().get_camera_3d()
	var olho := cam.global_position if cam != null else Vector3(0, 2, 5)
	var forca := clampf(_raio_vida / 0.4, 0.0, 1.0)
	# galhos: saem de uns pontos do raio, menores
	var galhos: Array = [pts]
	for g in 3:
		var de: Vector3 = pts[_rng.randi_range(2, n - 4)]
		var gp: Array = [de]
		var dir_g := Vector3(_rng.randf_range(-1, 1), -0.9, _rng.randf_range(-1, 1)).normalized()
		for k2 in 4:
			gp.append((gp[-1] as Vector3) + dir_g * 1.4 + Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5)))
		galhos.append(gp)
	for ramo in galhos:
		_strip_raio(im, ramo, olho, forca, 1.0 if ramo == pts else 0.45)


func _strip_raio(im: ImmediateMesh, pts: Array, olho: Vector3, forca: float, esc: float) -> void:
	for camada in 2:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var w := (0.25 if camada == 0 else 0.07) * esc
		var cor := Color(0.5, 0.75, 1.0, 0.45 * forca) if camada == 0 else Color(1, 1, 1, forca)
		for i in pts.size():
			var a: Vector3 = pts[maxi(i - 1, 0)]
			var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
			var lado := (b - a).cross(olho - pts[i]).normalized() * w
			im.surface_set_color(cor)
			im.surface_add_vertex(pts[i] - lado)
			im.surface_set_color(cor)
			im.surface_add_vertex(pts[i] + lado)
		im.surface_end()
