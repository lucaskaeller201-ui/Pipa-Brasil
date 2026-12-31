extends "res://tests/test_case.gd"
## D-360: banhistas arredondados (não mais caixas), a cerca aberta onde
## cruza a rua (os carros passam por ali) e as fitinhas da rabiola na placa de
## vídeo (com muitos bots o desenho das rabiolas pesava no processador).

const LinesView := preload("res://game/views/lines_view.gd")
const FundoVivo := preload("res://game/vida/fundo_vivo.gd")
const Bairro := preload("res://game/world/bairro.gd")


func _rabiola() -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 31:
		pts.append(Vector3(0.0, 20.0 - i * 0.1, 30.0 + i * 0.6))
	return pts


func test_fitinhas_na_placa_de_video() -> void:
	var cpu: MeshInstance3D = LinesView.new()
	tree.root.add_child(cpu)
	cpu.set("fitas_na_gpu", false)
	cpu.set("camera_position", Vector3.ZERO)
	cpu.call("desenhar_fitinhas", _rabiola(), [Color.RED, Color.YELLOW], 0.0)
	var tri_cpu: int = (cpu.get("_tv") as PackedVector3Array).size() / 3
	var gpu: MeshInstance3D = LinesView.new()
	tree.root.add_child(gpu)
	gpu.set("camera_position", Vector3.ZERO)
	gpu.call("desenhar_fitinhas", _rabiola(), [Color.RED, Color.YELLOW], 0.0)
	var n := int(gpu.get("n_fitas"))
	var fb: PackedFloat32Array = gpu.get("_fb")
	print("      [fitas] processador: %d triângulos; placa de vídeo: %d fitas (%d números)" % [tri_cpu, n, n * 20])
	assert_true(n > 20, "as fitas foram para a placa de vídeo")
	assert_eq((gpu.get("_tv") as PackedVector3Array).size(), 0, "sem triângulos de fita no processador")
	# cada fita: o nó no barbante e eixos de comprimento 1 (forma no shader)
	for k in n:
		var c := Vector3(fb[k * 20 + 3], fb[k * 20 + 7], fb[k * 20 + 11])
		assert_true(c.y <= 20.01 and c.y >= 16.9 and absf(c.x) < 0.01, "nó no barbante")
		var x := Vector3(fb[k * 20], fb[k * 20 + 4], fb[k * 20 + 8])
		var z := Vector3(fb[k * 20 + 2], fb[k * 20 + 6], fb[k * 20 + 10])
		assert_near(x.length(), 1.0, 0.01)
		assert_near(z.length(), 1.0, 0.01)
		assert_true(fb[k * 20 + 16] > 0.1, "comprimento da fita")
	# a mesma conta de forma nos dois lugares
	var sh := (load("res://game/views/shaders/fita.gdshader") as Shader).code
	var gd := FileAccess.get_file_as_string("res://game/views/lines_view.gd")
	for conta in ["comp * 1.25 * (s - 0.5 * s * s)", "comp * (0.3 * s + 0.65 * s * s)", "1.2 + 0.6 *"]:
		assert_true(sh.contains(conta) and gd.contains(conta), "mesma conta: " + conta)
	gpu.call("_enviar")
	var mm := gpu.get_node("Fitas") as MultiMeshInstance3D
	assert_eq(mm.multimesh.visible_instance_count, n, "a placa de vídeo desenha as %d" % n)
	cpu.free()
	gpu.free()


func test_banhistas_arredondados() -> void:
	var f := FundoVivo.new()
	tree.root.add_child(f)
	f.montar("ultra", "praia")
	var mi := f.find_child("Banhistas_em_pe", false, false) as MultiMeshInstance3D
	var m: Mesh = mi.multimesh.mesh
	var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	# caixa só tem normais em 6 direções; o corpo redondo tem muitas
	var dirs := {}
	for nn in ns:
		dirs[Vector3i(roundi(nn.x * 4.0), roundi(nn.y * 4.0), roundi(nn.z * 4.0))] = true
	var ab := m.get_aabb()
	print("      [banhista] %d pontos, %d direções de normal, %.2f m de altura" % [vs.size(), dirs.size(), ab.size.y])
	assert_true(dirs.size() > 30, "arredondado (não é caixa)")
	assert_near(ab.size.y, 1.78, 0.12, "uma pessoa de ~1,7 m")
	assert_true(vs.size() < 4000, "leve (%d pontos por pessoa)" % vs.size())
	var sh := (load("res://game/vida/shaders/banhistas.gdshader") as Shader).code
	assert_true(sh.contains("alt_peito"), "biquíni em metade das pessoas")
	f.free()


func test_cerca_aberta_na_rua() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 3, 7, "praia")
	var m: MundoSolido = Bairro.solidos
	var r := m.limites.grow(Bairro.CERCA_FORA)
	var fechou := 0
	for rua in Bairro._ruas:
		var rv: Vector4 = rua
		if rv.x < -500.0:
			# rua ao longo de x: cruza a cerca dos lados (x = início e fim)
			var zc := (rv.z + rv.w) * 0.5
			for x in [r.position.x, r.end.x]:
				if Bairro._cerca_cabe(m, Vector2(x, zc - 0.25), Vector2(x, zc + 0.25), true):
					fechou += 1
	assert_eq(fechou, 0, "a cerca não fecha nenhuma rua (os carros saem por ali)")
	raiz.queue_free()
