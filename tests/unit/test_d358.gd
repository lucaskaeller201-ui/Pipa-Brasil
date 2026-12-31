extends "res://tests/test_case.gd"
## D-358: oceano tropical na Praia (cor pela profundidade, reflexo do céu de
## verdade, brilho do sol, ondas que crescem e quebram, espuma rendada, fundo
## de areia com cáusticas), areia molhada junto com a onda, pegadas, conchas,
## espuma nas ilhas e coqueiros balançando.

const Ambiente := preload("res://game/world/ambiente.gd")
const Bairro := preload("res://game/world/bairro.gd")


func test_malha_do_mar() -> void:
	for d in [0, 1, 2]:
		var m := Oceano.malha(d)
		var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var tri := m.surface_get_array_index_len(0) / 3
		var zs := {}
		var x_max := 0.0
		var d_max := 0.0
		for v in vs:
			zs[snappedf(v.z, 0.001)] = true
			x_max = maxf(x_max, absf(v.x))
			d_max = maxf(d_max, Oceano.BEIRA - v.z)
		var lista: Array = zs.keys()
		lista.sort()
		lista.reverse()   # da beira para o mar
		var passo_beira: float = absf(float(lista[1]) - float(lista[0]))
		print("      [mar %d] %d pontos, %d triângulos, %.2f m entre fileiras na beira, até %.0f km" % [d, vs.size(), tri, passo_beira, d_max / 1000.0])
		assert_true(passo_beira <= 1.15, "fileiras juntas na beira (a onda tem frente íngreme)")
		assert_true(d_max >= 19000.0 and x_max >= 19000.0, "vai até o horizonte")
		assert_true(tri < 40000, "leve (%d triângulos)" % tri)
		assert_true(float(lista[0]) == Oceano.BEIRA, "a primeira fileira é a beira")


func test_praia_tem_oceano_com_o_ceu() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Ambiente.criar(raiz, "meio_dia", "praia")
	var mar := raiz.get_node_or_null("Mar") as Oceano
	assert_not_null(mar, "a praia tem o Oceano")
	var mat := mar.material_override as ShaderMaterial
	assert_true(mat.shader.resource_path.ends_with("agua.gdshader"))
	mar.copiar_luz()
	var ceu := (raiz.get_node("Ambiente") as WorldEnvironment).environment.sky.sky_material as ShaderMaterial
	assert_eq(float(mat.get_shader_parameter("usa_foto")), 1.0, "reflete a foto do céu")
	assert_eq(mat.get_shader_parameter("ceu_foto"), ceu.get_shader_parameter("foto"), "a mesma foto do céu do fundo")
	var sol := raiz.get_node("Sol") as DirectionalLight3D
	var para_sol: Vector3 = mat.get_shader_parameter("sol_dir")
	assert_vec_near(para_sol, sol.global_transform.basis.z.normalized(), 0.001, "o brilho do sol vem do sol do jogo")
	assert_true(Vector3(mat.get_shader_parameter("sol_cor")).length() > 0.5, "sol forte de dia")
	assert_eq(mar.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "o mar não faz sombra")
	raiz.free()


func test_agua_tem_tudo_e_e_leve() -> void:
	var sh := (load("res://game/world/shaders/agua.gdshader") as Shader).code
	for parte in ["fog_disabled", "ceu_foto", "causticas", "areia_foto", "ilhas", "celulas_f", "pow(1.0 - cosv, 5.0)", "mar_lavada(", "detalhe"]:
		assert_true(sh.contains(parte), "água: " + parte)
	for proibido in ["discard", "hint_screen_texture", "hint_depth_texture", "SCREEN_TEXTURE"]:
		assert_false(sh.contains(proibido), "sem %s (pesado/indisponível no iPhone)" % proibido)
	var ch := (load("res://game/world/shaders/chao.gdshader") as Shader).code
	assert_true(ch.contains("mar_comum.gdshaderinc") and sh.contains("mar_comum.gdshaderinc"), "água e areia com a mesma onda")
	assert_true(ch.contains("pegadas(") and ch.contains("recente") and ch.contains("conchinhas"), "areia: pegadas, espelho da onda, conchas")
	var pm := (load("res://game/world/shaders/pedra_mato.gdshader") as Shader).code
	assert_true(pm.contains("costao") and pm.contains("bate"), "ilha com costão e espuma batendo")


func test_ilhas_e_coqueiros() -> void:
	var pai := Node3D.new()
	Bairro._morros_verdes(pai)
	assert_eq(Bairro.ilhas.size(), 4, "4 ilhas para a espuma e o reflexo")
	assert_eq(Bairro.ilhas_alt.size(), 4)
	for v: Vector4 in Bairro.ilhas:
		assert_true(v.z >= v.w and v.w > 50.0, "raios da ilha")
	pai.free()
	Bairro._carregar_palmas()
	assert_true(not Bairro._palmas.is_empty(), "coqueiros carregados")
	for info in Bairro._palmas:
		var malha: Mesh = info[0]
		var sm := malha.surface_get_material(0) as ShaderMaterial
		assert_not_null(sm, "coqueiro com material que balança")
		assert_true(sm.shader.resource_path.ends_with("coqueiro.gdshader"))
		var pe: Vector3 = sm.get_shader_parameter("pe_local")
		var pe_mundo: Vector3 = (info[1] as Transform3D) * pe
		assert_vec_near(pe_mundo, Vector3.ZERO, 0.01, "o balanço começa no pé do tronco")
