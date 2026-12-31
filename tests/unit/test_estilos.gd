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
		if Estilos.tem_aro(estilo):
			# D-162: contorno curvo: uma faixa por pedaço do perfil (com papel)
			var com_papel := 0
			var pf := Estilos.perfil(estilo)
			for q in pf.size() - 1:
				if pf[q + 1].x - pf[q].x > 1e-5 and (pf[q].y > 1e-5 or pf[q + 1].y > 1e-5):
					com_papel += 1
			assert_eq(tris, com_papel * 16 * 2, "%s: vela pelo contorno" % estilo["nome"])
		else:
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
		assert_true(cores.size() >= 2 or Estilos.estampa(estilo) != "", "%s tem estampa" % estilo["nome"])   # D-203: a estampa em imagem
		v.free()


func test_rabiola_tem_fitinhas() -> void:
	var l: MeshInstance3D = LinesView.new()
	l.set("fitas_na_gpu", false)   # D-360: confere a forma da fita (o mesmo desenho que o fita.gdshader)
	l.set("camera_position", Vector3(0.0, -1.0, 2.0))   # de perto: fita com todos os pedaços
	var pontos := PackedVector3Array()
	for i in 11:
		pontos.append(Vector3(0.0, -0.2 * i, 0.0))
	l.call("desenhar_fitinhas", pontos, [Color.RED, Color.WHITE], 1.0)
	l.call("_enviar")   # D-086: a malha sobe no fim do quadro
	var im: ArrayMesh = l.mesh
	assert_eq(im.get_surface_count(), 1)
	var vertices: PackedVector3Array = im.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# D-160: uma fita a cada ~8,5 cm; D-214: a cada ~10 cm (2 m: ~20), presa pela
	# pontinha: uma tira só de 6 pedaços (2 triângulos cada) por nó
	var por_fita := 6 * 2 * 3
	var fitas := vertices.size() / por_fita
	print("      [rabiola] %d fitas em 2 m" % fitas)
	# D-236: fitas finas e separadas: uma a cada ~24 cm (2 m: ~8)
	assert_true(fitas >= 7 and fitas <= 10, "uma fita a cada ~24 cm (%d)" % fitas)
	# cada fita começa colada no barbante (amarrada pela ponta, não em V)
	for f in fitas:
		var v0: Vector3 = vertices[f * por_fita]
		assert_true(absf(v0.x) < 0.012, "a fita %d sai do barbante pela ponta (%.3f m)" % [f, v0.x])
	# e vai para trás, um pouco para o lado
	var x_max := 0.0
	for v in vertices:
		x_max = maxf(x_max, absf(v.x))
	assert_true(x_max > 0.12 and x_max < 0.45, "a fita abre para o lado e vai para trás, solta (D-353) (%.2f m)" % x_max)
	var y_min := 0.0
	for v in vertices:
		y_min = minf(y_min, v.y)
	assert_true(y_min < -2.0, "as fitas do fim passam do barbante (vão para trás, %.2f)" % y_min)
	l.free()


## D-048: de longe as fitinhas não engrossam (tamanho de verdade).
## D-300: mas aparecem (sumiam, e a rabiola parecia curta).
func test_rabiola_de_longe_nao_engrossa() -> void:
	var l: MeshInstance3D = LinesView.new()
	l.set("fitas_na_gpu", false)   # D-360: confere a forma da fita (o mesmo desenho que o fita.gdshader)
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
	# D-300: as fitas aparecem (antes sumiam e a rabiola parecia curta), mas
	# continuam menores que a pipa (D-048)
	assert_true(n > 0, "a 120 m a rabiola aparece")
	var lado := 0.0
	if im.get_surface_count() > 0:
		for v in im.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			lado = maxf(lado, Vector2((v as Vector3).x, (v as Vector3).z).length())
	assert_true(lado < 0.6, "a 120 m as fitinhas não aparecem maiores que a pipa (%.2f m)" % lado)
	l.free()



## D-064: cada pipa do catálogo tem velocidade, força e rabiola, e vira física.
func test_catalogo_tem_dados_e_vira_fisica() -> void:
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		assert_true(int(e["velocidade"]) > 0 and int(e["forca"]) > 0 and int(e["rabiola"]) >= 0, String(e["nome"]))
		var d := FreeMode.kite_for(i)
		var maximo := Estilos.rabiola_m(e) if int(e["rabiola"]) > 0 else 15.0   # D-318: 50 m as comuns, 100 m as grandes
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
		res[i] = float(v.call("enverga_atual"))
		for k in 60:
			v.call("envergar", 0.0, 0.0, 1.0 / 30.0)
		assert_true(float(v.call("enverga_atual")) < 0.01, "volta ao normal")
		v.free()
	# ângulo da ponta da asa (rad): a murcha dobra visivelmente, sem exagero
	assert_true(res[idx_m] > 2.5 * res[idx_b], "a murcha cede bem mais que a britt: %s" % res)
	# D-340: o Lucas pediu bem mais (como no Manda Busca): ~55° na ponta da murcha
	assert_true(res[idx_m] > 0.8 and res[idx_m] < 1.05, "murcha enverga bastante (D-340) sem dobrar ao meio: %s" % res)


## D-160: a puxada enverga mesmo com vento fraco (a força conta em relação
## à força normal daquela hora) e parada quase não enverga.
func test_puxada_vira_carga_com_vento_fraco() -> void:
	var Livre := load("res://game/match/livre.gd")
	var w := SimWorld.create_flight(WindField.new(5.0), FreeMode.kite_for(0), 13.0, 13.0, 0.0, 4, true)
	for k in 1800:
		w.step(1.0 / 120.0)
	var fl: Flyer = w.flyers[0]
	var base := fl.tension
	var parada: float = Livre.carga_da_pipa(fl, base)
	w.input.pull = 1.0
	var maior := 0.0
	for k in 90:
		w.step(1.0 / 120.0)
		maior = maxf(maior, Livre.carga_da_pipa(fl, base))
	print("      [enverga] carga parada %.2f, puxando %.2f (%.1f N → %.1f N)" % [parada, maior, base, fl.tension])
	assert_true(parada < 0.25, "parada quase não enverga")
	assert_true(maior > 0.7, "puxando enverga bem")


## D-162: a raquete é redonda (larga no meio do aro, estreita perto das
## pontas) e tem cabo sem papel; o balão afina até embaixo.
func test_raquete_redonda_com_cabo() -> void:
	var raquete: Dictionary = {}
	var balao: Dictionary = {}
	for e in Estilos.ESTILOS:
		if e["nome"] == "Raquete":
			raquete = e
		elif e["nome"] == "Pipa Balão":
			balao = e
	var pf := Estilos.perfil(raquete)
	var m: Array = raquete["m"]
	var r := float(m[1]) * 0.5
	# a parte redonda acaba antes do fim da vareta: o resto é o cabo
	assert_true(float(m[1]) < float(m[0]) - 20.0, "aro de %.0f cm e cabo até %.0f cm" % [float(m[1]), float(m[0])])
	for q in pf:
		if q.x <= r or q.y > 3.0:
			if q.x <= float(m[1]):
				assert_true(absf(Vector2(q.y, q.x - r).length() - r) < 0.5, "o contorno é um círculo")
	var pb := Estilos.perfil(balao)
	assert_true(pb[pb.size() - 2].y < pb[8].y * 0.2, "o balão afina embaixo")
	assert_true(Estilos.ESTILOS.size() >= 95, "catálogo grande (%d pipas)" % Estilos.ESTILOS.size())
	# D-165: o cabo da raquete tem papel (~3 cm para cada lado da vareta)
	var ultimo := pf[pf.size() - 2]
	assert_true(ultimo.x >= float(m[0]) - 0.1 and absf(ultimo.y - 3.0) < 0.01, "cabo de papel até o fim da vareta")


## D-162: estampas e materiais novos aparecem no catálogo.
func test_estampas_e_materiais_novos() -> void:
	var padroes := {}
	var materiais := {}
	var grandes := 0
	for e in Estilos.ESTILOS:
		padroes[String(e["padrao"])] = true
		materiais[Estilos.material(e)] = true
		if float((e["m"] as Array)[0]) >= 100.0:
			grandes += 1
	for p in ["seta", "t", "asterisco", "volantim", "carinha", "caveira", "robo", "gatinho", "onca", "chamas", "raio"]:
		assert_true(padroes.has(p), "tem a estampa %s" % p)
	assert_true(materiais.has("laminado") and materiais.has("transparente"), "laminada e transparente")
	assert_true(grandes >= 4, "pipas de 1 m ou mais (%d)" % grandes)


## D-165: a flechinha (= peixinho) é uma raia quadrada: varetas do mesmo
## tamanho cruzadas no meio. As pipas que o Lucas pediu para tirar saíram.
func test_flechinha_quadrada_e_pipas_removidas() -> void:
	var nomes := {}
	for e in Estilos.ESTILOS:
		nomes[String(e["nome"])] = e
	var f: Dictionary = nomes["Flechinha"]
	var m: Array = f["m"]
	assert_eq(float(m[1]), float(m[0]), "vareta atravessada do tamanho da central")
	assert_eq(float(m[3]), float(m[0]) * 0.5, "cruzadas no meio")
	for fora in ["Pião Treme", "Morcego", "Pipa de Praia", "Sputnik", "Peixinho", "Pião Raia", "Caixão", "Cafifa", "Papagaio", "Pipa Quadrada", "Morcegão", "Transparente 60"]:
		assert_false(nomes.has(fora), "%s saiu do catálogo" % fora)
