extends "res://tests/test_case.gd"
## Desenhos das pipas e rabiola de fitinhas (D-043): só visual.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")
const LinesView := preload("res://game/views/lines_view.gd")


func test_todos_os_desenhos_montam_a_pipa() -> void:
	assert_true(Estilos.ESTILOS.size() >= 40, "muitos modelos de pipa (D-064)")
	for e in Estilos.ESTILOS:
		var estilo: Dictionary = e
		var v: Node3D = KiteView.new()
		v.call("construir", KiteDefinition.pipa_rio(), estilo)
		var vela: MeshInstance3D = v.get_node("Vela")
		assert_not_null(vela, "%s tem vela" % estilo["nome"])
		var tris: int = vela.mesh.surface_get_array_len(0) / 3
		var faixas := 2 if Estilos.aberto(estilo) else 3
		var m0: Array = estilo["m"]
		if float(m0[4]) <= 0.0:
			faixas = 3   # losango: bico e rabeta com papel (a caixa tem altura 0)
		assert_eq(tris, faixas * 16 * 6 * 2, "%s: vela em grade" % estilo["nome"])
		var m: Array = estilo["m"]
		assert_true(absf(float(m[3]) + float(m[4]) + float(m[5]) - float(m[0])) < 1.0, "%s: medidas somam a vareta central" % estilo["nome"])
		# a estampa usa mais de uma cor na caixa e na rabeta
		var cores := {}
		for i in 39:
			for j in 13:
				var x := -0.95 + 0.05 * i
				var t := 0.35 + 0.05 * j
				cores[Estilos.cor(estilo, x, t, 0.3, 0.65).to_html()] = true
		assert_true(cores.size() >= 2, "%s tem estampa" % estilo["nome"])
		v.free()


func test_rabiola_tem_fitinhas() -> void:
	var l: MeshInstance3D = LinesView.new()
	l.set("camera_position", Vector3(0.0, 0.0, 10.0))
	var pontos := PackedVector3Array()
	for i in 11:
		pontos.append(Vector3(0.0, -0.2 * i, 0.0))
	l.call("desenhar_fitinhas", pontos, [Color.RED, Color.WHITE], 1.0)
	l.call("_enviar")   # D-086: a malha sobe no fim do quadro
	var im: ArrayMesh = l.mesh
	assert_eq(im.get_surface_count(), 1)
	var vertices: PackedVector3Array = im.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# D-159: uma fita a cada ~8,5 cm (2 m de rabiola: ~23), amarrada pelo meio:
	# duas metades de 7 pedaços (2 triângulos cada)
	var fitas := vertices.size() / (2 * 7 * 2 * 3)
	print("      [rabiola] %d fitas em 2 m" % fitas)
	assert_true(fitas >= 22 and fitas <= 25, "uma fita a cada ~8,5 cm")
	# as metades são compridas (~15 cm), como as fitas de 30 cm de verdade
	var x_max := 0.0
	for v in vertices:
		x_max = maxf(x_max, absf(v.x))
	assert_true(x_max > 0.04 and x_max < 0.12, "a fita abre um pouco para o lado e vai para trás (%.2f m)" % x_max)
	var y_min := 0.0
	for v in vertices:
		y_min = minf(y_min, v.y)
	assert_true(y_min < -2.0 - 0.08, "as fitas do fim passam do barbante (vão para trás, compridas)")
	l.free()


## D-048: de longe as fitinhas somem (tamanho de verdade) e fica o barbante.
func test_rabiola_de_longe_nao_engrossa() -> void:
	var l: MeshInstance3D = LinesView.new()
	l.set("camera_position", Vector3(0.0, 0.0, 120.0))
	l.set("min_width_per_meter", 0.002)
	var pontos := PackedVector3Array()
	for i in 11:
		pontos.append(Vector3(0.0, -0.2 * i, 0.0))
	l.call("desenhar_fitinhas", pontos, [Color.RED, Color.WHITE], 1.0)
	l.call("_enviar")
	var im: ArrayMesh = l.mesh
	var n := 0
	if im.get_surface_count() > 0:
		var vertices: PackedVector3Array = im.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		n = vertices.size()
	assert_eq(n, 0, "a 120 m as fitinhas não aparecem maiores que a pipa")
	l.free()



## D-064: cada pipa do catálogo tem velocidade, força e rabiola, e vira física.
func test_catalogo_tem_dados_e_vira_fisica() -> void:
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		assert_true(int(e["velocidade"]) > 0 and int(e["forca"]) > 0 and int(e["rabiola"]) >= 0, String(e["nome"]))
		var d := FreeMode.kite_for(i)
		var maximo := 25.0 if bool(e.get("gigante", false)) else 8.0   # D-150: rabiolas gigantes
		assert_true(d.tail_length >= 1.5 and d.tail_length <= maximo, "%s: rabiola na física" % e["nome"])
	assert_true(Estilos.LINHAS.size() >= 8, "várias linhas")
	for l in Estilos.LINHAS:
		var nome := String((l as Dictionary)["nome"]).to_lower()
		assert_false(nome.contains("cerol") or nome.contains("chilena"), "linhas fictícias, sem cerol/chilena")


## D-159: a pipa enverga na puxada (só desenho): a murcha cede mais que a
## britt, nada parada, e sem exagero (menos de 8% da largura na ponta).
func test_pipa_enverga_na_puxada() -> void:
	var idx_m := -1
	var idx_b := -1
	for i in Estilos.ESTILOS.size():
		var nome := String(Estilos.ESTILOS[i]["nome"])
		if nome == "Murcha":
			idx_m = i
		elif nome.begins_with("Britt"):
			idx_b = i
	assert_true(idx_m >= 0 and idx_b >= 0, "acha a murcha e a britt")
	var res := {}
	for i in [idx_m, idx_b]:
		var v: Node3D = KiteView.new()
		v.call("construir", FreeMode.kite_for(i), Estilos.ESTILOS[i])
		v.call("envergar", 0.0, 0.0, 0.1)
		assert_true(float(v.call("enverga_atual")) < 0.001, "parada não enverga")
		for k in 30:
			v.call("envergar", 1.0, 0.0, 1.0 / 30.0)
		var meia := float(v.get("_meia"))
		res[i] = float(v.call("enverga_atual")) / (2.0 * meia)
		for k in 60:
			v.call("envergar", 0.0, 0.0, 1.0 / 30.0)
		assert_true(float(v.call("enverga_atual")) < 0.01 * meia, "volta ao normal")
		v.free()
	assert_true(res[idx_m] > 2.5 * res[idx_b], "a murcha cede bem mais que a britt: %s" % res)
	assert_true(res[idx_m] > 0.05 and res[idx_m] < 0.13, "murcha enverga sem exagero: %s" % res)
