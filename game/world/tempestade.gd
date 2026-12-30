class_name Tempestade
extends Node3D
## D-352: a CHUVA de verdade (pedido do Lucas: "chove mesmo com o céu azul").
## Quando vai chover, o céu fecha de nuvem preta aos poucos, a luz do sol cai,
## a névoa engrossa, e vêm relâmpagos (clarão no céu e no chão, o raio
## desenhado longe) e o trovão chega atrasado pela distância (som a 343 m/s).
## A chuva só começa quando o céu já está fechado. Depois que passa, o céu
## abre e aparece um arco-íris do lado oposto ao sol.
##
## Só visual e som: a física (o vento do clima) não muda por causa disto.
## Leve no iPhone: o céu de foto não usa TIME (só é refeito quando um valor
## muda, em degraus), o raio é uma fita de poucos triângulos, o arco-íris um
## arco de 64 pedaços e nada aqui faz sombra.

const FECHA := 14.0          ## s para o céu fechar
const ABRE := 22.0           ## s para abrir depois da chuva
const CHUVA_DESDE := 0.55    ## a chuva cai com o céu fechado a partir daqui
const RAIO_MIN := 4.0        ## s entre relâmpagos
const RAIO_MAX := 10.0
const ARCO_DURA := 75.0      ## s do arco-íris
const SOM := 343.0           ## m/s
const DEGRAU := 0.04         ## o céu só é refeito a cada 4% de mudança

var we: WorldEnvironment
var sol: DirectionalLight3D
var sons: Node
var camera: Camera3D
var ligada := false
var forca := 0.0             ## 0 = céu limpo, 1 = fechado
var clarao := 0.0            ## o relâmpago agora (0..1+)
var arco := 0.0              ## 0..1 o arco-íris
var _arco_t := 0.0
var _arco_pendente := false
var _prox_raio := 3.0
var _piscadas: Array = []    ## [t, força] dos clarões do relâmpago atual
var _t := 0.0
var _trovoes: Array = []     ## [t, nome, vol]
var _rng := RandomNumberGenerator.new()
var _base := {}
var _ceu_forca := -1.0
var _ceu_clarao := -1.0
var _raio: MeshInstance3D
var _raio_mat: StandardMaterial3D
var _raio_vida := 0.0
var _arco_mesh: MeshInstance3D
var _arco_mat: ShaderMaterial
var raios := 0               ## quantos já caíram (testes)
var _sujo := false           ## mexeu na luz/céu (falta devolver)


func _ready() -> void:
	_rng.seed = 352


func ligar(sim: bool) -> void:
	if sim and not ligada:
		_prox_raio = _rng.randf_range(4.0, 7.0)
		_arco_pendente = false
	if ligada and not sim:
		_arco_pendente = true
	ligada = sim


## A chuva (as gotas) cai só com o céu já fechado.
func chovendo() -> bool:
	return ligada and forca >= CHUVA_DESDE


func _process(delta: float) -> void:
	passo(minf(delta, 0.1))


func passo(dt: float) -> void:
	_t += dt
	forca = move_toward(forca, 1.0 if ligada else 0.0, dt / (FECHA if ligada else ABRE))
	# relâmpagos: só com o céu bem fechado
	if ligada and forca > 0.7:
		_prox_raio -= dt
		if _prox_raio <= 0.0:
			_prox_raio = _rng.randf_range(RAIO_MIN, RAIO_MAX)
			_relampago()
	clarao = 0.0
	for p in _piscadas:
		var dtp := _t - float(p[0])
		if dtp >= 0.0 and dtp < 0.5:
			clarao = maxf(clarao, float(p[1]) * exp(-dtp / 0.07))
	if not _piscadas.is_empty() and _t - float(_piscadas[-1][0]) > 0.6:
		_piscadas.clear()
	for tr in _trovoes.duplicate():
		if _t >= float(tr[0]):
			_trovoes.erase(tr)
			if sons != null and is_instance_valid(sons):
				sons.call("tocar", String(tr[1]), float(tr[2]), _rng.randf_range(0.9, 1.08))
	if _raio != null and _raio.visible:
		_raio_vida -= dt
		_raio_mat.albedo_color.a = clampf(clarao * 1.4, 0.0, 1.0)
		if _raio_vida <= 0.0:
			_raio.visible = false
	# o arco-íris: quando a chuva para e o céu começa a abrir (só de dia)
	if _arco_pendente and forca < 0.45:
		_arco_pendente = false
		if _sol_alto():
			_arco_t = ARCO_DURA
	if _arco_t > 0.0:
		_arco_t -= dt
		var sobe := clampf((ARCO_DURA - _arco_t) / 12.0, 0.0, 1.0)
		var desce := clampf(_arco_t / 15.0, 0.0, 1.0)
		arco = sobe * desce * (1.0 - forca)
	else:
		arco = 0.0
	_som(dt)
	_aplicar()
	_arco_desenhar()
	if _sujo and forca == 0.0 and clarao == 0.0:
		_restaurar()


func _sol_alto() -> bool:
	if sol == null or not is_instance_valid(sol):
		return false
	var para_o_sol := sol.global_transform.basis.z
	return para_o_sol.y > 0.06 and para_o_sol.y < 0.7 and sol.visible


# --- o relâmpago ---------------------------------------------------------------

func _relampago() -> void:
	raios += 1
	# um, dois ou três clarões seguidos (o raio "pisca")
	var n := _rng.randi_range(1, 3)
	var t0 := _t
	for k in n:
		_piscadas.append([t0, _rng.randf_range(0.65, 1.0) if k == 0 else _rng.randf_range(0.4, 0.9)])
		t0 += _rng.randf_range(0.08, 0.16)
	var cam := camera.global_position if camera != null and is_instance_valid(camera) else Vector3.ZERO
	var ang := _rng.randf() * TAU
	var dist := _rng.randf_range(160.0, 520.0)
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var pe := cam + dir * dist
	pe.y = 0.0
	_ceu_dir = (pe + Vector3(0, 120, 0) - cam).normalized()
	if dist < 380.0:
		_desenhar_raio(pe, cam)
	var nome := ("trovao_%d" % _rng.randi_range(1, 3)) if dist < 280.0 else ("trovao_longe_%d" % _rng.randi_range(1, 2))
	var vol := clampf(1.25 - dist / 600.0, 0.45, 1.0)
	_trovoes.append([_t + minf(dist / SOM, 3.2), nome, vol])

var _ceu_dir := Vector3(0.0, 0.3, -1.0)


func _desenhar_raio(pe: Vector3, cam: Vector3) -> void:
	if _raio == null:
		_raio = MeshInstance3D.new()
		_raio.name = "Raio"
		_raio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_raio_mat = StandardMaterial3D.new()
		_raio_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_raio_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_raio_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_raio_mat.albedo_color = Color(0.85, 0.9, 1.0, 1.0)
		_raio_mat.disable_fog = true
		_raio_mat.no_depth_test = false
		_raio_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_raio_mat.vertex_color_use_as_albedo = true
		_raio.material_override = _raio_mat
		_raio.mesh = ImmediateMesh.new()
		add_child(_raio)
	var im := _raio.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := pe + Vector3(_rng.randf_range(-30, 30), _rng.randf_range(150.0, 210.0), _rng.randf_range(-30, 30))
	_fita(im, topo, pe, cam, 2.2, 14, true)
	im.surface_end()
	_raio.visible = true
	_raio_vida = 0.5


## Uma fita quebrada (zigue-zague) de `a` até `b`, virada para a câmera, com
## um miolo branco e um brilho azulado em volta; solta galhos menores.
func _fita(im: ImmediateMesh, a: Vector3, b: Vector3, cam: Vector3, larg: float, partes: int, galhos: bool) -> void:
	var pts: Array = [a]
	var comp := a.distance_to(b)
	for k in range(1, partes):
		var f := float(k) / partes
		var p := a.lerp(b, f)
		p += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1, 1)) * comp * 0.045
		pts.append(p)
	pts.append(b)
	for k in pts.size() - 1:
		var p0: Vector3 = pts[k]
		var p1: Vector3 = pts[k + 1]
		var ao_olho := ((p0 + p1) * 0.5 - cam).normalized()
		var lado := (p1 - p0).cross(ao_olho).normalized()
		for camada in 2:
			var w := larg * (3.5 if camada == 0 else 1.0)
			var cor := Color(0.45, 0.55, 1.0, 0.35) if camada == 0 else Color(1.0, 1.0, 1.0, 1.0)
			var a0 := p0 - lado * w
			var a1 := p0 + lado * w
			var b0 := p1 - lado * w
			var b1 := p1 + lado * w
			for v in [[a0, cor], [a1, cor], [b1, cor], [a0, cor], [b1, cor], [b0, cor]]:
				im.surface_set_color(v[1])
				im.surface_add_vertex(v[0])
		if galhos and k > 1 and k < pts.size() - 3 and _rng.randf() < 0.3:
			var fim := p1 + (p1 - p0).normalized() * comp * 0.12 + Vector3(_rng.randf_range(-1, 1), -0.6, _rng.randf_range(-1, 1)).normalized() * comp * 0.15
			_fita(im, p1, fim, cam, larg * 0.45, 5, false)


# --- luz, névoa e céu ------------------------------------------------------------

## Ajusta um valor do ambiente por cima do que o jogo (ou o ciclo de dia e
## noite) colocou: se alguém mudou o valor desde a última vez, aquele vira a
## base nova; senão, parte da base guardada (não vai multiplicando).
func _ajustar(obj: Object, prop: StringName, novo: Callable) -> void:
	if obj == null or not is_instance_valid(obj):
		return
	var chave := "%d:%s" % [obj.get_instance_id(), prop]
	var atual: Variant = obj.get(prop)
	var reg: Array = _base.get(chave, [])
	var base: Variant = atual
	if not reg.is_empty() and _igual(reg[1], atual):
		base = reg[0]
	var v: Variant = novo.call(base)
	obj.set(prop, v)
	_base[chave] = [base, obj.get(prop), obj, prop]


static func _igual(a: Variant, b: Variant) -> bool:
	if a is Color and b is Color:
		return (a as Color).is_equal_approx(b)
	if a is float and b is float:
		return absf(float(a) - float(b)) < 0.0005
	return a == b


func _restaurar() -> void:
	for chave in _base:
		var reg: Array = _base[chave]
		var obj: Object = reg[2]
		if obj != null and is_instance_valid(obj) and _igual(obj.get(reg[3]), reg[1]):
			obj.set(reg[3], reg[0])
	_base.clear()
	_ceu(0.0, 0.0)
	_sujo = false


func _aplicar() -> void:
	if forca <= 0.0 and clarao <= 0.0:
		return
	_sujo = true
	var f := forca
	var c := clarao
	if sol != null and is_instance_valid(sol):
		_ajustar(sol, &"light_energy", func(b: float) -> float: return b * lerpf(1.0, 0.25, f) + c * 1.6)
		_ajustar(sol, &"shadow_opacity", func(b: float) -> float: return b * lerpf(1.0, 0.35, f))
	var env: Environment = we.environment if we != null and is_instance_valid(we) else null
	if env != null:
		_ajustar(env, &"ambient_light_energy", func(b: float) -> float: return b * lerpf(1.0, 0.62, f) + c * 0.9)
		_ajustar(env, &"fog_density", func(b: float) -> float: return b * lerpf(1.0, 2.0, f))
		_ajustar(env, &"fog_light_color", func(b: Color) -> Color: return b.lerp(Color(0.33, 0.35, 0.39), f * 0.85).lerp(Color(0.8, 0.85, 1.0), c * 0.3))
		if env.adjustment_enabled:
			_ajustar(env, &"adjustment_saturation", func(b: float) -> float: return b * lerpf(1.0, 0.72, f))
	_ceu(f, c)


func _ceu(f: float, c: float) -> void:
	var fq := snappedf(f, DEGRAU)
	var cq := snappedf(c, 0.1)
	if is_equal_approx(fq, _ceu_forca) and is_equal_approx(cq, _ceu_clarao):
		return
	_ceu_forca = fq
	_ceu_clarao = cq
	var env: Environment = we.environment if we != null and is_instance_valid(we) else null
	if env == null or env.sky == null:
		return
	var m := env.sky.sky_material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter("tempestade", fq)
	m.set_shader_parameter("relampago", cq)
	m.set_shader_parameter("raio_dir", _ceu_dir)


# --- som -------------------------------------------------------------------------

func _som(dt: float) -> void:
	if sons == null or not is_instance_valid(sons):
		return
	var v := clampf((forca - CHUVA_DESDE) / (1.0 - CHUVA_DESDE), 0.0, 1.0) if ligada else clampf(forca / CHUVA_DESDE - 0.6, 0.0, 1.0)
	sons.call("laco", "chuva", "chuva_loop", v * 0.55, 1.0, 1.5, dt)


# --- arco-íris -------------------------------------------------------------------

func _arco_desenhar() -> void:
	if arco <= 0.001:
		if _arco_mesh != null:
			_arco_mesh.visible = false
		return
	if camera == null or not is_instance_valid(camera) or sol == null:
		return
	if _arco_mesh == null:
		_arco_mesh = MeshInstance3D.new()
		_arco_mesh.name = "ArcoIris"
		_arco_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arco_mat = ShaderMaterial.new()
		_arco_mat.shader = load("res://game/world/shaders/arco_iris.gdshader")
		_arco_mesh.material_override = _arco_mat
		_arco_mesh.mesh = arco_malha(64)
		add_child(_arco_mesh)
	_arco_mesh.visible = true
	_arco_mat.set_shader_parameter("forca", arco)
	# centro: o ponto oposto ao sol (a sombra da sua cabeça), a 600 m;
	# o arco fica a 42° dele (o secundário a ~51°)
	var anti := -sol.global_transform.basis.z   # para onde a luz vai
	var d := 600.0
	var centro := camera.global_position + anti * d
	var r := d * tan(deg_to_rad(42.0))
	var z := -anti
	var x := Vector3.UP.cross(z).normalized()
	if x.length() < 0.5:
		x = Vector3.RIGHT
	var y := z.cross(x).normalized()
	_arco_mesh.global_transform = Transform3D(Basis(x * r, y * r, z), centro)


## Meia coroa no plano XY (raio 1, de dentro 0.93 a fora 1.22), de -10° a 190°:
## UV.x ao longo do arco, UV.y de dentro para fora.
static func arco_malha(partes: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dentro := 0.93
	var fora := 1.22
	var a0 := deg_to_rad(-10.0)
	var a1 := deg_to_rad(190.0)
	for k in partes:
		var u0 := float(k) / partes
		var u1 := float(k + 1) / partes
		var t0 := lerpf(a0, a1, u0)
		var t1 := lerpf(a0, a1, u1)
		var p00 := Vector3(cos(t0) * dentro, sin(t0) * dentro, 0)
		var p01 := Vector3(cos(t0) * fora, sin(t0) * fora, 0)
		var p10 := Vector3(cos(t1) * dentro, sin(t1) * dentro, 0)
		var p11 := Vector3(cos(t1) * fora, sin(t1) * fora, 0)
		for v in [[p00, Vector2(u0, 0)], [p01, Vector2(u0, 1)], [p11, Vector2(u1, 1)], [p00, Vector2(u0, 0)], [p11, Vector2(u1, 1)], [p10, Vector2(u1, 0)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	return st.commit()
