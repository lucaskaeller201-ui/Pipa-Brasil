extends "res://tests/test_case.gd"
## D-239: céu de dia azul, morros de mata com normais certas e passada sem
## patinar.

const Pessoa := preload("res://game/world/pessoa.gd")
const Bairro := preload("res://game/world/bairro.gd")


## Velocidade média (m/s) do pé enquanto ele está apoiado no chão.
func _deslize(vel: float) -> float:
	var p = Pessoa.new()
	tree.root.add_child(p)
	p.construir_modelo("Male_Adult_16", false)
	var esq: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0]
	var pe: int = -1
	for b in esq.get_bone_count():
		if esq.get_bone_name(b).to_lower().ends_with("r foot"):
			pe = b
	var dt := 1.0 / 60.0
	var amostras: Array = []
	for i in 360:
		p.position += Vector3(0, 0, -vel) * dt
		p.andar(Vector3(0, 0, -vel), dt)
		p.call("_pernas")
		var g: Vector3 = esq.global_transform * esq.get_bone_global_pose(pe).origin
		if i > 120:
			amostras.append(g)
	var ymin := INF
	for g in amostras:
		ymin = minf(ymin, (g as Vector3).y)
	var soma := 0.0
	var n := 0
	for i in range(1, amostras.size()):
		var a: Vector3 = amostras[i - 1]
		var b: Vector3 = amostras[i]
		if a.y < ymin + 0.015 and b.y < ymin + 0.015:
			soma += Vector2(b.x - a.x, b.z - a.z).length() / dt
			n += 1
	p.free()
	return soma / maxf(n, 1)


func test_pe_apoiado_nao_patina() -> void:
	for vel in [1.5, 4.5]:
		var d := _deslize(vel)
		assert_true(d < 0.25 * vel, "andando a %.1f m/s o pé no chão desliza %.2f m/s" % [vel, d])


func test_morro_da_praia_com_normal_para_fora() -> void:
	var m: ArrayMesh = Bairro.malha_morro(80.0, 140.0, 0.5, 1)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var s := 0.0
	var k := 0
	for i in v.size():
		if v[i].y > 120.0:
			s += nr[i].y
			k += 1
	assert_true(k > 0 and s / k > 0.3, "o alto do morro olha para cima")


func test_ceu_de_dia_azul_fundo() -> void:
	for hora in ["manha", "meio_dia"]:
		var img := (load("res://assets/ceus/%s.webp" % hora) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		# a cor mais comum no alto: azul fundo (não branco)
		var azul := 0
		for x in range(0, img.get_width(), 64):
			var c := img.get_pixel(x, 6)
			if c.b > 0.7 and c.r < 0.35:
				azul += 1
		assert_true(azul > img.get_width() / 64 / 2, hora + ": alto do céu azul fundo")
