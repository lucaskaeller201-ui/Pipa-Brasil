extends Node3D
## D-333: o brilho das pipas raras no céu (só enfeite: lê a posição que a
## simulação já calculou e não muda nada nela).
##   Lendária: um brilho laranja pulsando atrás da pipa;
##   Ultimate: o brilho vermelho e um rastro curto de brasas;
##   Ultra Lendária: o brilho dourado e faíscas douradas caindo.
## Leve para o iPhone (Compatibility): partículas na CPU com um halo feito no
## shader (brilho_raro.gdshader, mistura a cor), sem luz e sem textura; no máximo MAX pipas de uma
## vez (as mais perto da câmera).

const Economia := preload("res://game/loja/economia.gd")

const MAX := 6
static var _mat: ShaderMaterial


static func _mat_brilho() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://game/world/shaders/brilho_raro.gdshader")
	return _mat
const ATRAS := 0.5          ## m: o brilho fica atrás da pipa (a pipa por cima)
const CORES := {
	Economia.Raridade.LENDARIA: Color(1.0, 0.62, 0.15),
	Economia.Raridade.ULTIMATE: Color(1.0, 0.22, 0.15),
	Economia.Raridade.ULTRA_LENDARIA: Color(1.0, 0.82, 0.25),
}

var _efeitos := {}          ## chave (a pipa) -> {"raiz", "r"}


## A cada quadro: lista de [chave, posição da pipa, raridade] e a câmera.
func atualizar(pipas: Array, camera: Vector3) -> void:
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
			e = {"raiz": _criar(int(it[2])), "r": int(it[2])}
			_efeitos[it[0]] = e
		var raiz: Node3D = e["raiz"]
		var p: Vector3 = it[1]
		var esc := 1.0
		var atras := Vector3.ZERO
		if camera.is_finite():
			var d := p.distance_to(camera)
			esc = clampf(d / 14.0, 1.0, 7.0)   # de longe, o mesmo tamanho na tela
			if d > 0.01:
				atras = (p - camera) / d * ATRAS * esc
		raiz.global_position = p
		raiz.scale = Vector3.ONE * esc
		(raiz.get_node("Brilho") as Node3D).global_position = p + atras
	for k in _efeitos.keys():
		if not querem.has(k):
			(_efeitos[k]["raiz"] as Node).queue_free()
			_efeitos.erase(k)


func quantos() -> int:
	return _efeitos.size()


func _criar(r: int) -> Node3D:
	var cor: Color = CORES.get(r, Color(1, 0.7, 0.2))
	var raiz := Node3D.new()
	raiz.name = "Raro%d" % r
	add_child(raiz)
	# o brilho pulsando (3 halos que nascem e somem, um depois do outro)
	var b := CPUParticles3D.new()
	b.name = "Brilho"
	b.amount = 3
	b.lifetime = 1.2
	b.local_coords = true
	b.direction = Vector3.UP
	b.spread = 0.0
	b.initial_velocity_min = 0.0
	b.initial_velocity_max = 0.0
	b.gravity = Vector3.ZERO
	var cb := Curve.new()
	cb.add_point(Vector2(0.0, 0.7))
	cb.add_point(Vector2(0.5, 1.0))
	cb.add_point(Vector2(1.0, 1.15))
	b.scale_amount_curve = cb
	var gb := Gradient.new()
	gb.set_color(0, Color(cor, 0.0))
	gb.add_point(0.35, Color(cor, 0.85 if r == Economia.Raridade.LENDARIA else 0.95))
	gb.set_color(1, Color(cor, 0.0))
	b.color_ramp = gb
	var qb := QuadMesh.new()
	qb.size = Vector2(3.2, 3.2) if r == Economia.Raridade.LENDARIA else Vector2(3.6, 3.6)
	qb.material = _mat_brilho()
	b.mesh = qb
	raiz.add_child(b)
	if r == Economia.Raridade.ULTIMATE:
		# um rastro curto de brasas (ficam no lugar onde a pipa passou)
		var t := CPUParticles3D.new()
		t.name = "Brasas"
		t.amount = 22
		t.lifetime = 0.45
		t.local_coords = false
		t.direction = Vector3.UP
		t.spread = 180.0
		t.initial_velocity_min = 0.0
		t.initial_velocity_max = 0.4
		t.gravity = Vector3(0, 0.6, 0)
		var ct := Curve.new()
		ct.add_point(Vector2(0.0, 1.0))
		ct.add_point(Vector2(1.0, 0.2))
		t.scale_amount_curve = ct
		var gt := Gradient.new()
		gt.set_color(0, Color(1.0, 0.75, 0.3, 0.9))
		gt.add_point(0.3, Color(cor, 0.75))
		gt.set_color(1, Color(cor.darkened(0.3), 0.0))
		t.color_ramp = gt
		var qt := QuadMesh.new()
		qt.size = Vector2(0.55, 0.55)
		qt.material = _mat_brilho()
		t.mesh = qt
		raiz.add_child(t)
	elif r == Economia.Raridade.ULTRA_LENDARIA:
		# faíscas douradas caindo devagar
		var f := CPUParticles3D.new()
		f.name = "Faiscas"
		f.amount = 18
		f.lifetime = 1.3
		f.local_coords = false
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 0.5
		f.direction = Vector3.UP
		f.spread = 180.0
		f.initial_velocity_min = 0.5
		f.initial_velocity_max = 1.6
		f.damping_min = 1.0
		f.damping_max = 2.0
		f.gravity = Vector3(0, -1.8, 0)
		var gf := Gradient.new()
		gf.set_color(0, Color(1, 1, 0.85, 1.0))
		gf.add_point(0.4, Color(cor, 0.9))
		gf.set_color(1, Color(cor, 0.0))
		f.color_ramp = gf
		var qf := QuadMesh.new()
		qf.size = Vector2(0.3, 0.3)
		qf.material = _mat_brilho()
		f.mesh = qf
		raiz.add_child(f)
	for n in raiz.get_children():
		var ps := n as CPUParticles3D
		ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ps.emitting = true
	return raiz
