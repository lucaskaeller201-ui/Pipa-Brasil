extends "res://tests/test_case.gd"
## D-243: nitidez no celular, névoa de dia, escada de mão e etapa 3.

const Graficos := preload("res://game/world/graficos.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
const Bairro := preload("res://game/world/bairro.gd")


func test_celular_mais_nitido() -> void:
	var vp := (Engine.get_main_loop() as SceneTree).root
	var antes := [vp.scaling_3d_scale, vp.msaa_3d]
	Graficos.aplicar(vp, "ultra", true)
	assert_near(vp.scaling_3d_scale, 1.0, 1e-4, "Ultra do celular: 3D na tela inteira (D-244; era 0,66 e 0,85)")
	assert_eq(vp.msaa_3d, Viewport.MSAA_4X, "antisserrilhado que existe no Compatibility (D-251: 4×)")
	Graficos.aplicar(vp, "leve", true)
	assert_near(vp.scaling_3d_scale, 0.7, 1e-4, "Leve: 0,7 (era 0,65)")
	assert_eq(int(ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level")), 3, "anisotrópico 8× (o da Web vem daqui)")
	vp.scaling_3d_scale = antes[0]
	vp.msaa_3d = antes[1]


func test_nevoa_de_dia_azul_e_rala() -> void:
	for hora in ["manha", "meio_dia"]:
		var l: Dictionary = Ambiente.luz_da_hora(hora)
		var e: Environment = l["env"]
		var c := e.fog_light_color
		print("      [névoa %s] %.5f %s" % [hora, e.fog_density, c])
		assert_true(e.fog_density <= 0.0005, "%s: névoa rala (a serra a 500 m fica ~20%% coberta)" % hora)
		assert_true(c.b > c.g and c.g > c.r, "%s: azul do ar ao longe, não branco esverdeado" % hora)
	# o pôr do sol continua como era (D-238)
	var ps: Environment = (Ambiente.luz_da_hora("por_do_sol") as Dictionary)["env"]
	assert_true(ps.fog_density > 0.003, "pôr do sol com a névoa vermelha de antes")


func test_escadas_de_mao() -> void:
	var raiz := Node3D.new()
	Bairro.criar(raiz, 6, 7, "bairro")
	var e: Dictionary = Bairro.ESCADA
	assert_true(float(e["x_pe"]) - float(e["x_topo"]) < 4.0, "escada de mão íngreme (a de concreto ia 8,6 m)")
	for d in Bairro._escadas_casas:
		var t: Vector3 = (d as Dictionary)["tam"]
		var mn: Vector3 = d["rampa_mn"]
		var mx: Vector3 = d["rampa_mx"]
		assert_true(mx.x - mn.x < t.y / Bairro.ESCADA_MAO_INCL + 1.0, "casa: escada de mão encostada")
	raiz.free()
