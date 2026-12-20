extends "res://tests/test_case.gd"
## D-238: canelas com anatomia (afinando até o tornozelo) e o pôr do sol
## vermelho e roxo.

const Pessoa := preload("res://game/world/pessoa.gd")
const Ambiente := preload("res://game/world/ambiente.gd")


func test_perfil_da_canela_afina_ate_o_tornozelo() -> void:
	var panturrilha := Pessoa.raio_canela(0.3)
	var tornozelo := Pessoa.raio_canela(0.88)
	assert_true(panturrilha > 5.5 and panturrilha < 6.6, "panturrilha de homem adulto (raio ~6 cm)")
	assert_true(tornozelo > 3.0 and tornozelo < 4.2, "tornozelo fino, mas não um palito")
	var antes := panturrilha
	for i in range(4, 10):
		var r := Pessoa.raio_canela(i / 10.0)
		assert_true(r <= antes + 0.001, "da panturrilha para baixo só afina")
		antes = r


## Raio mediano (cm, em volta do osso) dos vértices da canela entre t0 e t1.
func _raio(p: Node3D, t0: float, t1: float) -> float:
	var esq: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0]
	var calf := -1
	for b in esq.get_bone_count():
		if esq.get_bone_name(b).to_lower().ends_with("r calf"):
			calf = b
	for no in p.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.skin == null:
			continue
		var bi := -1
		for i in mi.skin.get_bind_count():
			var bn := mi.skin.get_bind_name(i)
			if (esq.find_bone(bn) if bn != "" else mi.skin.get_bind_bone(i)) == calf:
				bi = i
		if bi < 0:
			continue
		var bp := mi.skin.get_bind_pose(bi)
		var rs := []
		var soma := Vector2.ZERO
		var pts := []
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bo = a[Mesh.ARRAY_BONES]
			var w = a[Mesh.ARRAY_WEIGHTS]
			if bo == null:
				continue
			var nb: int = bo.size() / v.size()
			# D-288: no anime, só a perna (a hakama e o casaco por cima não contam)
			var uv2 = a[Mesh.ARRAY_TEX_UV2]
			for j in v.size():
				if uv2 != null and (uv2 as PackedVector2Array).size() == v.size() and int(round((uv2 as PackedVector2Array)[j].x)) >= 20:
					continue
				var wc := 0.0
				for q in nb:
					if int(bo[j * nb + q]) == bi:
						wc += float(w[j * nb + q])
				var q3 := bp * v[j]
				var t := q3.x / 39.67
				if wc > 0.5 and t >= t0 and t <= t1:
					pts.append(Vector2(q3.y, q3.z))
					soma += Vector2(q3.y, q3.z)
		if pts.size() < 3:
			continue
		var c := soma / pts.size()
		for q in pts:
			rs.append((q - c).length())
		rs.sort()
		return float(rs[rs.size() / 2])
	return -1.0


func test_pipeiros_tem_canela_afinando() -> void:
	for nome in ["Male_Adult_16", "Male_Adult_09", "Male_Adult_20"]:
		var p = Pessoa.new()
		tree.root.add_child(p)
		p.construir_modelo(nome, false)
		var cima := _raio(p, 0.15, 0.45)
		var baixo := _raio(p, 0.7, 1.0)
		assert_true(cima > 0.0 and baixo > 0.0, nome + ": achou a canela")
		assert_true(baixo < 5.2, nome + ": tornozelo afinado (era a perna da calça, 7-8 cm)")
		assert_true(cima > baixo * 1.15, nome + ": panturrilha mais cheia que o tornozelo")
		p.free()


func test_por_do_sol_vermelho_e_roxo() -> void:
	var luz: Dictionary = Ambiente.luz_da_hora("por_do_sol")
	var env: Environment = luz["env"]
	var h: Dictionary = luz["h"]
	var nevoa: Color = h["nevoa"]
	assert_true(nevoa.r > nevoa.g * 1.8, "névoa avermelhada no fundo")
	var sol: Color = h["sol_cor"]
	assert_true(sol.g < 0.6 and sol.b < 0.35, "sol vermelho-alaranjado")
	assert_true(env.tonemap_exposure < 0.8, "fim de tarde mais escuro que o dia")
	var img := (load("res://assets/ceus/por_do_sol.webp") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var alto := img.get_pixel(img.get_width() / 2, 10)
	var horizonte := img.get_pixel(int(img.get_width() * 0.6), img.get_height() - 8)
	assert_true(alto.b > alto.r and alto.b > alto.g, "alto do céu anil/roxo")
	assert_true(horizonte.r > 0.8 and horizonte.r > horizonte.b * 2.0, "horizonte vermelho-laranja do lado do sol")
