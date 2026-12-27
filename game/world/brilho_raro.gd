extends Node3D
## D-333: o brilho das pipas raras no céu (só enfeite: lê a posição que a
## simulação já calculou e não muda nada nela).
## D-336: discreto, na cor da raridade (a da loja): um brilho fraco atrás da
## pipa e pontinhos de luz subindo em volta (Lendária 5, Ultimate 8, Ultra 12).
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
			esc = clampf(d / 22.0, 1.0, 4.0)   # de longe, um pouco maior (D-336: menos que antes)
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
	# D-336: mais discreto (o Lucas achou forte): um brilho pequeno e fraco
	# atrás da pipa e pontinhos de luz subindo em volta dela, na cor da
	# raridade (a mesma da loja). Sem rastro.
	var nivel := r - Economia.Raridade.LENDARIA   # 0, 1, 2
	var cor: Color = Economia.CORES_RARIDADE[r]
	var raiz := Node3D.new()
	raiz.name = "Raro%d" % r
	add_child(raiz)
	var b := CPUParticles3D.new()
	b.name = "Brilho"
	b.amount = 2
	b.lifetime = 1.6
	b.local_coords = true
	b.direction = Vector3.UP
	b.spread = 0.0
	b.initial_velocity_min = 0.0
	b.initial_velocity_max = 0.0
	b.gravity = Vector3.ZERO
	var cb := Curve.new()
	cb.add_point(Vector2(0.0, 0.85))
	cb.add_point(Vector2(1.0, 1.1))
	b.scale_amount_curve = cb
	var gb := Gradient.new()
	gb.set_color(0, Color(cor, 0.0))
	gb.add_point(0.5, Color(cor, 0.26 + 0.06 * nivel))
	gb.set_color(1, Color(cor, 0.0))
	b.color_ramp = gb
	var qb := QuadMesh.new()
	var tb := 1.5 + 0.2 * nivel
	qb.size = Vector2(tb, tb)
	qb.material = _mat_brilho()
	b.mesh = qb
	raiz.add_child(b)
	# pontinhos de luz subindo devagar em volta da pipa
	var f := CPUParticles3D.new()
	f.name = "Pontinhos"
	f.amount = [5, 8, 12][nivel]
	f.lifetime = 1.7
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.45
	f.direction = Vector3.UP
	f.spread = 25.0
	f.initial_velocity_min = 0.25
	f.initial_velocity_max = 0.55
	f.damping_min = 0.2
	f.damping_max = 0.4
	f.gravity = Vector3(0, 0.15, 0)
	var cf := Curve.new()
	cf.add_point(Vector2(0.0, 0.4))
	cf.add_point(Vector2(0.3, 1.0))
	cf.add_point(Vector2(1.0, 0.2))
	f.scale_amount_curve = cf
	var gf := Gradient.new()
	gf.set_color(0, Color(cor.lightened(0.5), 0.0))
	gf.add_point(0.25, Color(cor.lightened(0.35), 0.85))
	gf.set_color(1, Color(cor, 0.0))
	f.color_ramp = gf
	var qf := QuadMesh.new()
	qf.size = Vector2(0.11, 0.11) + Vector2.ONE * 0.015 * nivel
	qf.material = _mat_brilho()
	f.mesh = qf
	raiz.add_child(f)
	for n in raiz.get_children():
		var ps := n as CPUParticles3D
		ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ps.emitting = true
	return raiz
