extends Node3D
## D-333: o efeito das pipas raras no céu (só enfeite: lê a posição que a
## simulação já calculou e não muda nada nela).
## D-352 tinha posto um rastro grande (fogo, faíscas, raio). D-353: o Lucas
## achou exagerado ("tira esse fogaréu"): agora é bem simples, só uns
## pontinhos pequenos saindo de trás da pipa e indo com o vento:
##   Lendária       foguinho: faisquinhas laranja que sobem um pouco e apagam
##   Ultimate       estrelinhas douradas piscando
##   Ultra Lendária estrelinhas na cor dela (ciano) com uns estalinhos
## Leve para o iPhone: um punhado de partículas na CPU, sem luz, sem textura;
## no máximo MAX pipas de uma vez (as mais perto).

const Economia := preload("res://game/loja/economia.gd")

const MAX := 6
const QUANTAS := [9, 9, 10]          ## partículas no ar por pipa (foguinho, estrelas, estrelas+estalo)
const VIDA := [0.7, 0.9, 0.8]       ## s que cada uma dura
const TAMANHO := [0.22, 0.32, 0.32]   ## m (perto); de longe cresce um pouco para aparecer
const DERIVA := 1.6                 ## m/s: vão com o vento
static var _mat_ponto: ShaderMaterial
static var _mat_estrela: ShaderMaterial


static func _mat_brilho() -> ShaderMaterial:
	if _mat_ponto == null:
		_mat_ponto = ShaderMaterial.new()
		_mat_ponto.shader = preload("res://game/world/shaders/brilho_raro.gdshader")
	return _mat_ponto


static func _mat_estrelinha() -> ShaderMaterial:
	if _mat_estrela == null:
		_mat_estrela = ShaderMaterial.new()
		_mat_estrela.shader = preload("res://game/world/shaders/brilho_raro.gdshader")
		_mat_estrela.set_shader_parameter("estrela", 1.0)
		_mat_estrela.set_shader_parameter("miolo_forca", 0.6)
	return _mat_estrela

var _efeitos := {}          ## chave (a pipa) -> {"raiz", "r", "f"}
var relogio := -1.0         ## (testes antigos) não usado mais


## A cada quadro: lista de [chave, posição da pipa, raridade (, vento)] e a câmera.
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
			e = _criar(int(it[2]))
			_efeitos[it[0]] = e
		var vento: Vector3 = it[3] if it.size() > 3 and it[3] is Vector3 else Vector3(0, 0, 1)
		_passo(e, it[1], vento, camera)
	for k in _efeitos.keys():
		if not querem.has(k):
			(_efeitos[k]["raiz"] as Node).queue_free()
			_efeitos.erase(k)


func quantos() -> int:
	return _efeitos.size()


func _passo(e: Dictionary, p: Vector3, vento: Vector3, camera: Vector3) -> void:
	var nivel := int(e["r"]) - Economia.Raridade.LENDARIA
	var raiz: Node3D = e["raiz"]
	raiz.global_position = p
	var f: CPUParticles3D = e["f"]
	var esc := 1.0
	if camera.is_finite():
		esc = clampf(p.distance_to(camera) / 30.0, 1.0, 2.2)
	(f.mesh as QuadMesh).size = Vector2.ONE * float(TAMANHO[nivel]) * esc
	# vão com o vento (o foguinho sobe um tiquinho, as estrelas caem devagar)
	f.gravity = vento.normalized() * DERIVA + Vector3(0, [0.6, -0.25, 0.0][nivel], 0)


func _criar(r: int) -> Dictionary:
	var nivel := r - Economia.Raridade.LENDARIA   # 0, 1, 2
	var cor: Color = Economia.CORES_RARIDADE[r]
	var raiz := Node3D.new()
	raiz.name = "Raro%d" % r
	add_child(raiz)
	var f := CPUParticles3D.new()
	f.name = "Pontinhos"
	f.local_coords = false
	f.amount = QUANTAS[nivel]
	f.lifetime = VIDA[nivel]
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.25
	f.direction = Vector3.UP
	f.spread = 180.0
	f.initial_velocity_min = 0.1
	f.initial_velocity_max = 0.5
	f.damping_min = 0.5
	f.damping_max = 1.0
	f.angle_min = 0.0
	f.angle_max = 45.0
	var cf := Curve.new()
	var gf := Gradient.new()
	match nivel:
		0:
			# foguinho: faisquinhas amarelo → laranja → apaga
			cf.add_point(Vector2(0.0, 1.0))
			cf.add_point(Vector2(1.0, 0.2))
			gf.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
			gf.add_point(0.4, Color(1.0, 0.55, 0.15, 0.9))
			gf.set_color(1, Color(0.85, 0.2, 0.05, 0.0))
		1:
			# estrelinhas douradas: aparecem, piscam e somem
			cf.add_point(Vector2(0.0, 0.3))
			cf.add_point(Vector2(0.25, 1.0))
			cf.add_point(Vector2(1.0, 0.0))
			gf.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
			gf.add_point(0.5, Color(1.0, 0.82, 0.35, 1.0))
			gf.set_color(1, Color(cor, 0.0))
		_:
			# estrelinhas na cor dela, com estalinho (algumas saem mais rápido)
			f.initial_velocity_max = 1.1
			cf.add_point(Vector2(0.0, 0.3))
			cf.add_point(Vector2(0.2, 1.0))
			cf.add_point(Vector2(1.0, 0.0))
			gf.set_color(0, Color(0.95, 1.0, 1.0, 1.0))
			gf.add_point(0.45, Color(cor.lightened(0.25), 1.0))
			gf.set_color(1, Color(cor, 0.0))
	f.scale_amount_curve = cf
	f.color_ramp = gf
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(TAMANHO[nivel])
	q.material = _mat_brilho() if nivel == 0 else _mat_estrelinha()
	f.mesh = q
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.emitting = true
	raiz.add_child(f)
	return {"raiz": raiz, "r": r, "f": f}
