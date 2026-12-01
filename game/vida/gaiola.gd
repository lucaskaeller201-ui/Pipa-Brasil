extends Node3D
## D-150: gaiola de passarinho na mão de quem passa na rua (bem de
## comunidade): base de madeira, grade de arame, teto, alça, poleiro e o
## passarinho (trinca-ferro, coleiro, tiziu ou chorão) pulando de vez em
## quando e cantando (som 3D: só se ouve perto). Feita por código.

const ESPECIES := ["trinca_ferro", "coleiro", "tiziu", "chorao"]
## cores: [corpo, cabeça, barriga, detalhe]
const CORES := {
	"trinca_ferro": [Color(0.42, 0.43, 0.36), Color(0.36, 0.37, 0.32), Color(0.78, 0.6, 0.42), Color(0.95, 0.95, 0.92)],
	"coleiro": [Color(0.22, 0.22, 0.22), Color(0.05, 0.05, 0.05), Color(0.82, 0.8, 0.76), Color(0.95, 0.95, 0.95)],
	"tiziu": [Color(0.04, 0.05, 0.12), Color(0.03, 0.04, 0.1), Color(0.05, 0.06, 0.14), Color(0.2, 0.25, 0.45)],
	"chorao": [Color(0.48, 0.5, 0.52), Color(0.12, 0.12, 0.12), Color(0.86, 0.86, 0.84), Color(0.1, 0.1, 0.1)],
}

var especie := "trinca_ferro"
var _passaro: Node3D
var _voz: AudioStreamPlayer3D
var _espera := 2.0
var _pulo := -1.0
var _t := 0.0


func construir(qual: String, semente: int) -> void:
	especie = qual if CORES.has(qual) else ESPECIES[0]
	var madeira := _mat(Color(0.45, 0.3, 0.16), 0.8)
	var arame := _mat(Color(0.85, 0.85, 0.82), 0.35, 0.6)
	var lar := 0.34
	var fun := 0.22
	var alt := 0.32
	# base (bandeja) e teto
	_caixa(Vector3(0.0, 0.02, 0.0), Vector3(lar + 0.03, 0.04, fun + 0.03), madeira)
	_caixa(Vector3(0.0, alt, 0.0), Vector3(lar + 0.02, 0.025, fun + 0.02), madeira)
	# arames em volta
	var n := 14
	for k in n:
		var u := float(k) / float(n)
		var p: Vector3
		if u < 0.5:
			var s := u * 2.0
			p = Vector3(-lar * 0.5 + lar * s, alt * 0.5, fun * 0.5 if k % 2 == 0 else -fun * 0.5)
		else:
			var s2 := (u - 0.5) * 2.0
			p = Vector3(lar * 0.5 if k % 2 == 0 else -lar * 0.5, alt * 0.5, -fun * 0.5 + fun * s2)
		_haste(p - Vector3(0.0, alt * 0.5, 0.0), p + Vector3(0.0, alt * 0.5, 0.0), 0.004, arame)
	for x in [-1.0, -0.33, 0.33, 1.0]:
		for z in [-1.0, 1.0]:
			_haste(Vector3(x * lar * 0.5, 0.04, z * fun * 0.5), Vector3(x * lar * 0.5, alt, z * fun * 0.5), 0.004, arame)
	# alça em cima (onde a mão segura) e poleiro
	_haste(Vector3(-0.04, alt, 0.0), Vector3(-0.03, alt + 0.07, 0.0), 0.005, arame)
	_haste(Vector3(0.04, alt, 0.0), Vector3(0.03, alt + 0.07, 0.0), 0.005, arame)
	_haste(Vector3(-0.03, alt + 0.07, 0.0), Vector3(0.03, alt + 0.07, 0.0), 0.006, arame)
	_haste(Vector3(-lar * 0.4, 0.13, 0.0), Vector3(lar * 0.4, 0.13, 0.0), 0.006, madeira)
	# comedouro
	_caixa(Vector3(lar * 0.32, 0.06, fun * 0.3), Vector3(0.05, 0.03, 0.04), _mat(Color(0.95, 0.75, 0.2), 0.6))
	# o passarinho no poleiro
	_passaro = Node3D.new()
	_passaro.position = Vector3(-0.02, 0.14, 0.0)
	add_child(_passaro)
	var c: Array = CORES[especie]
	_bola(_passaro, Vector3(0.0, 0.035, 0.0), Vector3(0.032, 0.03, 0.05), c[0])
	_bola(_passaro, Vector3(0.0, 0.03, -0.012), Vector3(0.026, 0.024, 0.034), c[2])
	_bola(_passaro, Vector3(0.0, 0.07, -0.03), Vector3(0.022, 0.022, 0.022), c[1])
	_bola(_passaro, Vector3(0.0, 0.07, -0.052), Vector3(0.006, 0.006, 0.012), Color(0.85, 0.7, 0.3) if especie != "tiziu" else Color(0.1, 0.1, 0.1))
	_bola(_passaro, Vector3(0.0, 0.03, 0.06), Vector3(0.012, 0.006, 0.035), c[0].darkened(0.2))   # rabo
	if especie == "coleiro":
		_bola(_passaro, Vector3(0.0, 0.056, -0.025), Vector3(0.024, 0.008, 0.02), c[3])   # a coleira branca
	elif especie == "trinca_ferro":
		_bola(_passaro, Vector3(0.0, 0.078, -0.036), Vector3(0.02, 0.005, 0.012), c[3])   # a sobrancelha
	for olho in [-1.0, 1.0]:
		_bola(_passaro, Vector3(olho * 0.016, 0.074, -0.038), Vector3(0.004, 0.004, 0.004), Color(0.02, 0.02, 0.02))
	_voz = AudioStreamPlayer3D.new()
	_voz.unit_size = 3.0
	_voz.max_distance = 32.0
	_voz.volume_db = -4.0
	_voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_voz.position = Vector3(0.0, 0.2, 0.0)
	add_child(_voz)
	_espera = 1.0 + float(semente % 7)
	_t = float(semente % 13)


## Por quadro: o passarinho pula de vez em quando e canta (só perto).
func passo(delta: float, cam_pos: Vector3) -> void:
	_t += delta
	if _passaro == null:
		return
	var dist := global_position.distance_to(cam_pos)
	if dist > 60.0:
		return
	# pulinho de um lado para o outro do poleiro
	if _pulo < 0.0 and fmod(_t, 3.1) < delta:
		_pulo = 0.0
	if _pulo >= 0.0:
		_pulo += delta
		var k := clampf(_pulo / 0.25, 0.0, 1.0)
		_passaro.position.y = 0.14 + sin(k * PI) * 0.05
		_passaro.position.x = lerpf(-0.03, 0.03, k) if int(_t / 3.1) % 2 == 0 else lerpf(0.03, -0.03, k)
		_passaro.rotation.y = PI if int(_t / 3.1) % 2 == 0 else 0.0
		if k >= 1.0:
			_pulo = -1.0
	_passaro.rotation.x = sin(_t * 7.0) * 0.08   # mexe a cabeça
	_espera -= delta
	if _espera <= 0.0 and dist < 32.0:
		var arq := "res://assets/sons/canto_%s_%d.ogg" % [especie, 1 + int(_t * 7.0) % 3]
		if ResourceLoader.exists(arq):
			_voz.stream = load(arq)
			_voz.pitch_scale = 0.96 + 0.08 * fposmod(_t * 3.3, 1.0)
			_voz.play()
		_espera = 3.0 + fposmod(_t * 5.7, 1.0) * 6.0


func _mat(cor: Color, rug: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	m.metallic = metal
	return m


func _caixa(c: Vector3, t: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.material_override = m
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _haste(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 4
	c.rings = 1
	mi.mesh = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var eixo := (b - a).normalized()
	var ref := Vector3.RIGHT if absf(eixo.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var x := ref.cross(eixo).normalized()
	var z := x.cross(eixo).normalized()
	mi.transform = Transform3D(Basis(x, eixo, z), (a + b) * 0.5)
	add_child(mi)


func _bola(pai: Node3D, c: Vector3, raio: Vector3, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 10
	s.rings = 6
	mi.mesh = s
	mi.scale = raio
	mi.position = c
	mi.material_override = _mat(cor, 0.7)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
