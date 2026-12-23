extends "res://tests/test_case.gd"
## D-303: a seda e o plástico moles no vento. A vela embarriga com o vento que
## bate na pipa, murcha e treme mais quando ele afrouxa. Só desenho: o voo é o
## mesmo (KiteBody não muda).

const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")


func _vista(estilo: Dictionary) -> Array:
	var def := KiteDefinition.pipa_rio()
	var kite := KiteBody.new(def)
	kite.rotation = Quaternion.IDENTITY
	var v: Node3D = KiteView.new()
	tree.root.add_child(v)
	v.call("construir", def, estilo)
	return [v, kite]


func test_vela_enche_e_murcha_com_o_vento() -> void:
	var r := _vista(Estilos.ESTILOS[0])
	var v: Node3D = r[0]
	var kite: KiteBody = r[1]
	# vento firme de frente na vela (eixo z da pipa)
	kite.last_wind = Vector3(0, 0, 10)
	var cheia: Array = []
	for k in 90:
		cheia = v.call("vela_no_vento", kite, 1.0 / 30.0)
	# o vento cai para quase nada: murcha e fica mole
	kite.last_wind = Vector3(0, 0, 2)
	var mole: Array = []
	for k in 90:
		mole = v.call("vela_no_vento", kite, 1.0 / 30.0)
	print("      [vela] cheia: bojo %.3f m tremor %.4f · fraca: bojo %.3f tremor %.4f" % [cheia[0], cheia[1], mole[0], mole[1]])
	assert_true(float(cheia[0]) > 0.03, "com vento a vela embarriga")
	assert_true(float(mole[0]) < float(cheia[0]) * 0.6, "sem vento ela murcha")
	assert_true(float(mole[1]) > float(cheia[1]) * 1.5, "frouxa ela treme mais")
	v.free()


func test_rajada_estala() -> void:
	var r := _vista(Estilos.ESTILOS[0])
	var v: Node3D = r[0]
	var kite: KiteBody = r[1]
	kite.last_wind = Vector3(0, 0, 7)
	var antes: Array = []
	for k in 120:
		antes = v.call("vela_no_vento", kite, 1.0 / 30.0)
	kite.last_wind = Vector3(0, 0, 13)
	var rajada: Array = []
	for k in 8:
		rajada = v.call("vela_no_vento", kite, 1.0 / 30.0)
	assert_true(float(rajada[0]) > float(antes[0]), "a rajada enche")
	assert_true(float(rajada[1]) > float(antes[1]), "e estala (treme mais)")
	v.free()


func test_malha_da_vela_tem_uv2_e_material() -> void:
	var r := _vista(Estilos.ESTILOS[0])
	var v: Node3D = r[0]
	var vela := v.find_child("Vela", false, false) as MeshInstance3D
	var arr := vela.mesh.surface_get_arrays(0)
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	assert_true(uv2.size() > 100, "a vela tem a posição de lado a lado (UV2)")
	var mx := 0.0
	for q in uv2:
		mx = maxf(mx, absf(q.x))
	assert_near(mx, 1.0, 0.01, "de borda a borda")
	var m := vela.material_override as ShaderMaterial
	var nomes := []
	for u in m.shader.get_shader_uniform_list():
		nomes.append(String(u["name"]))
	for k in ["vela_bojo", "tremor", "tremor_freq"]:
		assert_true(nomes.has(k), "o shader da vela tem %s" % k)
	# o plástico (estampa) é mais mole que a seda
	var seda := float(v.get("_mole"))
	v.free()
	for i in Estilos.ESTILOS.size():
		if Estilos.estampa(Estilos.ESTILOS[i]) != "":
			var r2 := _vista(Estilos.ESTILOS[i])
			assert_true(float((r2[0] as Node).get("_mole")) > seda, "plástico mais mole que seda")
			(r2[0] as Node).free()
			break
