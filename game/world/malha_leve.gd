extends RefCounted
## D-157: acumulador leve de triângulos (o mesmo jeito de usar do SurfaceTool:
## set_color / set_normal / set_uv / add_vertex / commit). O SurfaceTool guarda
## cada vértice com ~200 bytes e listas extras: juntando os detalhes de todas
## as casas do bairro a memória subia ~190 MB só durante a montagem (no
## iPhone, o pico fica reservado e o Safari recarregava a página). Aqui são
## listas simples: 48 bytes por vértice.
## D-158: com `bloco` > 0 os triângulos são separados em blocos do chão
## (bloco × bloco metros): cada bloco vira uma malha, e o que está fora da tela
## ou longe não é desenhado (uma malha só do bairro inteiro era desenhada
## sempre, inclusive nas sombras).

var bloco := 0.0
var _blocos := {}   ## Vector2i -> Bloco


## Um bloco: listas simples (dentro de um objeto, para crescerem no lugar:
## numa lista comum as listas compactas viram cópias).
class Bloco:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()

	func add(p: Vector3, nn: Vector3, cc: Color, u: Vector2) -> void:
		v.append(p)
		n.append(nn)
		c.append(cc)
		uv.append(u)
var _cor := Color.WHITE
var _normal := Vector3.UP
var _uv_atual := Vector2.ZERO
var _tem_uv := false
var _pend_v: Array = []
var _pend_n: Array = []
var _pend_uv: Array = []
var _pend_c: Array = []


func _init(p_bloco := 0.0) -> void:
	bloco = p_bloco


func begin(_primitiva: int = Mesh.PRIMITIVE_TRIANGLES) -> void:
	pass


func set_color(c: Color) -> void:
	_cor = c


func set_normal(n: Vector3) -> void:
	_normal = n


func set_uv(uv: Vector2) -> void:
	_uv_atual = uv
	_tem_uv = true


func add_vertex(p: Vector3) -> void:
	_pend_v.append(p)
	_pend_n.append(_normal)
	_pend_c.append(_cor)
	_pend_uv.append(_uv_atual)
	if _pend_v.size() < 3:
		return
	var chave := Vector2i.ZERO
	if bloco > 0.0:
		var m: Vector3 = (_pend_v[0] + _pend_v[1] + _pend_v[2]) / 3.0
		chave = Vector2i(floori(m.x / bloco), floori(m.z / bloco))
	if not _blocos.has(chave):
		_blocos[chave] = Bloco.new()
	var b: Bloco = _blocos[chave]
	for k in 3:
		b.add(_pend_v[k], _pend_n[k], _pend_c[k], _pend_uv[k])
	_pend_v.clear()
	_pend_n.clear()
	_pend_c.clear()
	_pend_uv.clear()


## Normais lisas por triângulo (o mesmo que o SurfaceTool faz sem índices).
func generate_normals() -> void:
	for chave in _blocos:
		var b: Bloco = _blocos[chave]
		for i in range(0, b.v.size() - 2, 3):
			var nn := (b.v[i + 2] - b.v[i]).cross(b.v[i + 1] - b.v[i]).normalized()
			b.n[i] = nn
			b.n[i + 1] = nn
			b.n[i + 2] = nn


func vertices() -> int:
	var t := 0
	for chave in _blocos:
		t += (_blocos[chave] as Bloco).v.size()
	return t


func _malha(b: Bloco) -> ArrayMesh:
	var m := ArrayMesh.new()
	if b.v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_NORMAL] = b.n
	arr[Mesh.ARRAY_COLOR] = b.c
	if _tem_uv:
		arr[Mesh.ARRAY_TEX_UV] = b.uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Uma malha só com tudo.
func commit() -> ArrayMesh:
	var tudo := Bloco.new()
	for chave in _blocos:
		var b: Bloco = _blocos[chave]
		tudo.v.append_array(b.v)
		tudo.n.append_array(b.n)
		tudo.c.append_array(b.c)
		tudo.uv.append_array(b.uv)
	_blocos.clear()
	return _malha(tudo)


## Uma malha por bloco do chão.
func commit_blocos() -> Array:
	var out: Array = []
	for chave in _blocos:
		out.append(_malha(_blocos[chave]))
	_blocos.clear()
	return out
