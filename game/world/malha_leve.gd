extends RefCounted
## D-157: acumulador leve de triângulos (o mesmo jeito de usar do SurfaceTool:
## set_color / set_normal / set_uv / add_vertex / commit). O SurfaceTool guarda
## cada vértice com ~200 bytes e listas extras: juntando os detalhes de todas
## as casas do bairro a memória subia ~190 MB só durante a montagem (no
## iPhone, o pico fica reservado e o Safari recarregava a página). Aqui são
## listas simples: 48 bytes por vértice.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _cor := Color.WHITE
var _normal := Vector3.UP
var _uv_atual := Vector2.ZERO
var _tem_uv := false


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
	_v.append(p)
	_n.append(_normal)
	_c.append(_cor)
	_uv.append(_uv_atual)


## Normais lisas por triângulo (o mesmo que o SurfaceTool faz sem índices).
func generate_normals() -> void:
	for i in range(0, _v.size() - 2, 3):
		var n := (_v[i + 2] - _v[i]).cross(_v[i + 1] - _v[i]).normalized()
		_n[i] = n
		_n[i + 1] = n
		_n[i + 2] = n


func vertices() -> int:
	return _v.size()


func commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	if _tem_uv:
		arr[Mesh.ARRAY_TEX_UV] = _uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_c = PackedColorArray()
	_uv = PackedVector2Array()
	return m
