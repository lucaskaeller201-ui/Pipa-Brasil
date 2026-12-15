extends "res://tests/test_case.gd"
## D-262: materiais. Casas de bloco cerâmico sem reboco (com a estrutura de
## concreto à mostra), sujeira de chão e de chuva nas paredes (a altura do
## chão e do topo vai na UV), piso de cerâmica em placas nas lajes antigas
## (era um xadrez) e touceiras de grama de folhas finas (eram cones).

const CasaEstilo := preload("res://game/world/casa_estilo.gd")
const Bairro := preload("res://game/world/bairro.gd")


func test_um_quarto_das_casas_sem_reboco() -> void:
	var n := 0
	var sem := 0
	for x in range(-60, 60, 7):
		for z in range(-60, 60, 9):
			n += 1
			if CasaEstilo.sem_reboco(Vector3(x + 0.37, 0.0, z + 0.11)):
				sem += 1
	var f := float(sem) / n
	print("      [D-262] casas sem reboco: %.0f%%" % (f * 100.0))
	assert_true(f > 0.15 and f < 0.4, "cerca de 1 em 4")


func _cores_e_uvs(op: Dictionary) -> Array:
	var ce := CasaEstilo.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	ce.casa(Vector3(3.0, 1.5, -2.0), Vector3(7.0, 3.0, 7.5), 1.0, rng, op)
	var m := ce.malha()
	var arr := m.surface_get_arrays(0)
	return [arr[Mesh.ARRAY_COLOR], arr[Mesh.ARRAY_TEX_UV]]


func test_casa_de_tijolo_e_sujeira_por_altura() -> void:
	var r := _cores_e_uvs({"tijolo": true, "telhado": false})
	var cores: PackedColorArray = r[0]
	var uvs: PackedVector2Array = r[1]
	var tijolo := 0
	var viga := 0
	for c in cores:
		if absf(c.a - 0.3) < 0.01:
			tijolo += 1
		var dv := Vector4(c.r, c.g, c.b, c.a) - Vector4(CasaEstilo.VIGA.r, CasaEstilo.VIGA.g, CasaEstilo.VIGA.b, CasaEstilo.VIGA.a)
		if dv.length() < 0.02:
			viga += 1
	assert_true(tijolo > 50, "paredes de bloco cerâmico (alfa 0,3)")
	assert_true(viga > 20, "pilares e vigas de concreto à mostra")
	assert_eq(uvs.size(), cores.size(), "todo ponto tem a UV")
	assert_true(uvs[0].is_equal_approx(Vector2(1.5, 4.5)), "a UV leva o chão e o topo da casa (%s)" % uvs[0])
	var pintada := _cores_e_uvs({"tijolo": false, "telhado": true})
	var sem_tijolo := true
	for c in (pintada[0] as PackedColorArray):
		if absf(c.a - 0.3) < 0.01:
			sem_tijolo = false
	assert_true(sem_tijolo, "a pintada não tem tijolo")


func test_fora_de_casa_sem_altura() -> void:
	var ce := CasaEstilo.new()
	ce.caixa(Vector3.ZERO, Vector3.ONE, CasaEstilo.CIMENTO)
	var uvs: PackedVector2Array = ce.malha().surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	assert_true(uvs[0].x >= CasaEstilo.SEM_BASE, "peça solta não ganha sujeira por altura")


func test_shaders_novos() -> void:
	for p in ["res://game/world/shaders/casa_estilo.gdshader", "res://game/world/shaders/piso_ceramica.gdshader"]:
		var sh: Shader = load(p)
		assert_not_null(sh, p)
		assert_true(sh.get_code().contains("D-262"), "com as mudanças do D-262: " + p)
	var m: ShaderMaterial = Bairro.material_piso_laje()
	assert_true(m.shader.resource_path.ends_with("piso_ceramica.gdshader"), "o piso das lajes é a cerâmica em placas")
	assert_true(Bairro.material_piso_laje() == m, "um material só para todas as lajes")


func test_touceira_de_folhas_finas() -> void:
	var N = load("res://game/vida/natureza.gd")
	var nat: Node = N.new()
	var malha: ArrayMesh = nat.call("_malha_tufo", 0.32, 0.3)
	var v: PackedVector3Array = malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_eq(v.size(), 7 * 3, "7 folhas, um triângulo cada")
	for i in range(0, v.size(), 3):
		var largura := v[i].distance_to(v[i + 1])
		var altura := v[i + 2].y
		assert_true(largura < altura * 0.35, "folha fina (%.2f × %.2f)" % [largura, altura])
	nat.free()
