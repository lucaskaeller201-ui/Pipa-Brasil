extends Node3D
## D-347: o escudo das pipas que acabaram de subir (só enfeite: lê
## Flyer.protecao, que a simulação conta; não muda nada nela).
## Um anel bem fraco em volta da pipa enquanto ninguém pode cortar ela.

const TAM := 2.6           ## m: o anel em volta da pipa
const SOME := 0.8          ## s: no fim, o anel vai sumindo
const MAX := 8

static var _malha: QuadMesh
var _aneis := {}           ## Flyer -> MeshInstance3D


func atualizar(flyers: Array, camera: Vector3) -> void:
	var querem := {}
	for f in flyers:
		var fl := f as Flyer
		if fl == null or fl.cut or fl.protecao <= 0.0 or not fl.kite.position.is_finite():
			continue
		if querem.size() >= MAX:
			break
		querem[fl] = true
		var m: MeshInstance3D = _aneis.get(fl)
		if m == null:
			m = _criar()
			_aneis[fl] = m
		var esc := 1.0
		if camera.is_finite():
			esc = clampf(fl.kite.position.distance_to(camera) / 25.0, 1.0, 3.0)
		m.global_position = fl.kite.position
		m.scale = Vector3.ONE * esc
		(m.material_override as ShaderMaterial).set_shader_parameter("forca", clampf(fl.protecao / SOME, 0.0, 1.0))
	for k in _aneis.keys():
		if not querem.has(k):
			(_aneis[k] as Node).queue_free()
			_aneis.erase(k)


func quantos() -> int:
	return _aneis.size()


func _criar() -> MeshInstance3D:
	if _malha == null:
		_malha = QuadMesh.new()
		_malha.size = Vector2(TAM, TAM)
	var m := MeshInstance3D.new()
	m.mesh = _malha
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/world/shaders/escudo_subida.gdshader")
	m.material_override = mat
	add_child(m)
	return m
