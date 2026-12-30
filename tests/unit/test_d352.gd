extends "res://tests/test_case.gd"
## D-352: a avoada pega pela linha dá a linha inteira; o nó soma as jardas na
## carretilha; covardia no aparo; xepeiros que descansam; a linha sem V's no
## desenho; a tempestade (céu fechando, raios, trovão atrasado, arco-íris e a
## luz que volta); os rastros das raras; a cerca; o Cristo.

const DT := 1.0 / 60.0
const Livre := preload("res://game/match/livre.gd")
const BrilhoRaro := preload("res://game/world/brilho_raro.gd")
const CristoMalha := preload("res://game/world/cristo.gd")
const ARQ := "user://teste_d352.json"
const Bairro := preload("res://game/world/bairro.gd")


func _jogo(sem: int, bots := 1) -> FreeMode:
	var m := FreeMode.new(bots, sem, false)
	m.trocar_rabiola_bots(FreeMode.RABIOLA_MIN)
	m.vento_do_jogo()
	m.world.substeps = 3
	m.world.leve = true
	m.rabiola_bots = 16
	m.segmento_bots = 2.5
	m.passadas_bots = 1
	m.passadas_extras = 5
	return m


func test_pegou_no_meio_da_linha_usa_a_linha_inteira() -> void:
	var m := _jogo(352)
	m.put_you_on_hand()
	for i in roundi(30.0 / DT):
		m.update(DT)
	var av: Flyer = m.players[1]["flyer"]
	av.cut_line(3)
	av.tag = -1
	m.players[1]["flyer"] = null
	m.players[1]["respawn"] = 999.0
	for i in roundi(1.5 / DT):
		m.update(DT)
	var tl := av.trailing_line
	var inteira := tl.rest_total()
	var idx := tl.size() / 2
	var mao: Vector3 = tl.pos[idx]
	m._segurar_linha(av, tl, idx, mao)
	var lm: Dictionary = m.linha_na_mao
	assert_true(not lm.is_empty(), "segurou a linha")
	print("      linha inteira %.1f m, dá para mandar até %.1f m" % [inteira, float(lm["max"])])
	assert_true(float(lm["max"]) >= inteira - 0.01, "pegou no meio: pode mandar a linha inteira (%.1f >= %.1f)" % [float(lm["max"]), inteira])


func test_no_da_avoada_soma_na_carretilha_e_sobra_vai_para_a_mochila() -> void:
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ARQ)
	var e := Economia.new(ARQ)
	var cap := float(e.capacidade())
	e.carretel_jd = cap - 30.0
	var tipo := 2
	var antes := int(e.estoque.get(tipo, 0))
	var entrou := e.ganhar_linha_da_avoada(80.0, tipo)
	assert_eq(entrou, 30, "enche só até a capacidade")
	assert_near(e.carretel_jd, cap, 0.01)
	assert_eq(int(e.estoque.get(tipo, 0)), antes + 50, "o que sobra vai para a mochila (na linha dela)")
	e.carretel_jd = 100.0
	assert_eq(e.ganhar_linha_da_avoada(45.0, tipo), 45, "cabe tudo: soma tudo")
	assert_near(e.carretel_jd, 145.0, 0.01)
	assert_eq(e.ganhar_linha_da_avoada(0.0, tipo), 0)
	DirAccess.remove_absolute(ARQ)


func test_covardia_acha_quem_esta_aparando_perto() -> void:
	var m := _jogo(353, 6)
	for i in roundi(20.0 / DT):
		m.update(DT)
	var vivos: Array = []
	for k in m.players.size():
		var f: Flyer = m.players[k]["flyer"]
		if f != null and not f.cut and k != 0:
			vivos.append(k)
	assert_true(vivos.size() >= 3, "tem bots no céu")
	for k in vivos:
		(m.players[k]["flyer"] as Flyer).holding = 0
	var i: int = vivos[0]
	var fi: Flyer = m.players[i]["flyer"]
	assert_eq(m._aparador_perto(i, fi), -1, "ninguém aparando: sem covardia")
	var j := -1
	for k in vivos:
		if k != i and not m.aliados(i, k):
			var fk: Flyer = m.players[k]["flyer"]
			if fk.kite.position.distance_to(fi.kite.position) < FreeMode.COVARDIA_LONGE:
				j = k
				break
	if j < 0:
		print("      (nenhum rival perto nesta semente)")
		return
	(m.players[j]["flyer"] as Flyer).holding = 3
	assert_eq(m._aparador_perto(i, fi), j, "quem está aparando perto vira alvo da covardia")
	assert_true(FreeMode.COVARDIA_CHANCE >= 0.5, "a maioria dos bots perto vai em cima")


func test_xepeiros_menos_eficientes() -> void:
	assert_true(FreeMode.MOLEQUE_SEGUE <= 50.0, "o xepeiro só corre atrás de avoada mais perto")
	assert_true(FreeMode.MOLEQUE_CORRE < 0.8, "corre mais devagar")
	assert_true(FreeMode.MOLEQUE_DESISTE <= 20.0, "desiste antes")


func test_linha_no_chao_sem_vs_e_no_ceu_igual() -> void:
	var pts := PackedVector3Array()
	for k in 12:
		var z := float(k)
		pts.append(Vector3((0.9 if k % 2 == 0 else -0.9), 0.3, z * 0.5))   # zigue-zague no chão (V's)
	var liso := Livre.sem_vs(pts, 8.0)
	var pior := 0.0
	for j in range(1, liso.size() - 1):
		var a := liso[j] - liso[j - 1]
		var b := liso[j + 1] - liso[j]
		pior = maxf(pior, rad_to_deg(a.angle_to(b)))
	var pior0 := 0.0
	for j in range(1, pts.size() - 1):
		pior0 = maxf(pior0, rad_to_deg((pts[j] - pts[j - 1]).angle_to(pts[j + 1] - pts[j])))
	print("      dobra mais fechada: %.0f° -> %.0f°" % [pior0, pior])
	assert_true(pior < pior0 - 20.0, "as dobras fechadas (V) ficam mais abertas")
	for j in liso.size():
		assert_true(liso[j].y >= pts[j].y - 0.0001, "nunca desce (não entra no chão)")
	var alto := PackedVector3Array()
	for p in pts:
		alto.append(p + Vector3(0, 30, 0))
	var igual := Livre.sem_vs(alto, 8.0)
	for j in alto.size():
		assert_true(igual[j].is_equal_approx(alto[j]), "no céu a linha fica como a física deixou")


func _tempestade() -> Array:
	var raiz := Node3D.new()
	Engine.get_main_loop().root.add_child(raiz)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_energy = 0.8
	env.fog_density = 0.002
	env.fog_light_color = Color(0.7, 0.8, 0.9)
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 1.4
	raiz.add_child(sol)
	sol.rotation_degrees = Vector3(-30, 40, 0)   # de dia, sol a 30°
	var t := Tempestade.new()
	raiz.add_child(t)
	t.set_process(false)
	t.we = we
	t.sol = sol
	return [raiz, t, env, sol]


func test_tempestade_fecha_o_ceu_antes_de_chover_e_tem_raios() -> void:
	var r := _tempestade()
	var t: Tempestade = r[1]
	var env: Environment = r[2]
	var sol: DirectionalLight3D = r[3]
	t.ligar(true)
	t.passo(DT)
	assert_true(not t.chovendo(), "a chuva não cai com o céu ainda azul")
	var quando := -1.0
	var tempo := 0.0
	for i in roundi(30.0 / DT):
		t.passo(DT)
		tempo += DT
		if quando < 0.0 and t.chovendo():
			quando = tempo
	print("      começou a chover aos %.1f s (céu %.0f%% fechado); %d raios em 30 s" % [quando, t.forca * 100.0, t.raios])
	assert_true(quando > 5.0, "só chove depois do céu fechar")
	assert_near(t.forca, 1.0, 0.001, "fechou")
	assert_true(t.raios >= 1, "caem raios")
	assert_true(sol.light_energy < 1.4 * 0.5, "o sol fica fraco com o céu fechado")
	assert_true(env.fog_density > 0.002, "a névoa engrossa")
	r[0].queue_free()


func test_trovao_chega_depois_do_clarao() -> void:
	var r := _tempestade()
	var t: Tempestade = r[1]
	t.ligar(true)
	t.forca = 1.0
	t.passo(DT)
	var n0 := t._trovoes.size()
	t._relampago()
	assert_eq(t._trovoes.size(), n0 + 1, "o trovão fica marcado")
	var tr: Array = t._trovoes[-1]
	assert_true(float(tr[0]) - t._t >= 160.0 / Tempestade.SOM - 0.01, "o som chega atrasado pela distância")
	t.passo(DT)
	assert_true(t.clarao > 0.3, "o clarão vem na hora")
	r[0].queue_free()


func test_depois_da_chuva_arco_iris_e_a_luz_volta() -> void:
	var r := _tempestade()
	var t: Tempestade = r[1]
	var env: Environment = r[2]
	var sol: DirectionalLight3D = r[3]
	var cam := Camera3D.new()
	r[0].add_child(cam)
	t.camera = cam
	t.ligar(true)
	for i in roundi(20.0 / DT):
		t.passo(DT)
	t.ligar(false)
	var viu_arco := false
	for i in roundi(110.0 / DT):
		t.passo(DT)
		if t.arco > 0.5:
			viu_arco = true
	assert_true(viu_arco, "o arco-íris aparece depois que a chuva passa (de dia)")
	assert_near(t.forca, 0.0, 0.0001)
	assert_near(sol.light_energy, 1.4, 0.001, "a luz do sol volta como era")
	assert_near(env.ambient_light_energy, 0.8, 0.001)
	assert_near(env.fog_density, 0.002, 0.00001)
	r[0].queue_free()


func test_de_noite_sem_arco_iris() -> void:
	var r := _tempestade()
	var t: Tempestade = r[1]
	(r[3] as DirectionalLight3D).rotation_degrees = Vector3(30, 40, 0)   # sol embaixo do horizonte
	t.camera = Camera3D.new()
	r[0].add_child(t.camera)
	t.ligar(true)
	for i in roundi(20.0 / DT):
		t.passo(DT)
	t.ligar(false)
	var viu := false
	for i in roundi(60.0 / DT):
		t.passo(DT)
		viu = viu or t.arco > 0.0
	assert_true(not viu, "de noite não tem arco-íris")
	r[0].queue_free()


func test_efeito_das_raras_simples() -> void:
	# D-353: só uns pontinhos (foguinho, estrelinhas), nada de fogaréu
	var b: Node3D = BrilhoRaro.new()
	Engine.get_main_loop().root.add_child(b)
	var cam := Vector3(0, 2, 10)
	var lista: Array = []
	for k in 3:
		lista.append([k, Vector3(k * 3.0, 20.0, 0.0), 3 + k, Vector3(0, 0, 1)])
	b.call("atualizar", lista, cam)
	assert_eq(int(b.call("quantos")), 3)
	var efeitos: Dictionary = b.get("_efeitos")
	for k in 3:
		var e: Dictionary = efeitos[k]
		var f: CPUParticles3D = e["f"]
		assert_true(f.amount <= 10, "poucas partículas")
		assert_true((f.mesh as QuadMesh).size.x <= 0.4, "pequenas")
		assert_true(e["raiz"].find_children("*", "MeshInstance3D", true, false).is_empty(), "sem fita de rastro")
	var m1 := ((efeitos[1]["f"] as CPUParticles3D).mesh as QuadMesh).material as ShaderMaterial
	assert_near(float(m1.get_shader_parameter("estrela")), 1.0, 0.01, "Ultimate solta estrelinhas")
	b.queue_free()


func test_cerca_nos_limites_sem_atravessar_casas() -> void:
	var raiz := Node3D.new()
	Engine.get_main_loop().root.add_child(raiz)
	Bairro.criar(raiz, 3, 7, "bairro")
	var n: int = Bairro.cerca_mouroes
	var cercas := raiz.find_children("Cerca_*", "MeshInstance3D", true, false)
	print("      %d mourões em %d pedaços" % [n, cercas.size()])
	assert_true(n > 150, "a cerca dá a volta no mapa")
	assert_true(cercas.size() >= 4, "em pedaços (só os de perto aparecem)")
	for c in cercas:
		assert_true((c as MeshInstance3D).visibility_range_end > 0.0, "some de longe")
	# nenhum vão de cerca passa por dentro de uma casa
	var m: MundoSolido = Bairro.solidos
	var r := m.limites.grow(Bairro.CERCA_FORA)
	var furou := 0
	for x in range(int(r.position.x), int(r.end.x), 3):
		for z in [r.position.y, r.end.y]:
			if not Bairro._cerca_cabe(m, Vector2(x, z), Vector2(x + 0.5, z), false):
				continue
			for i in m.perto(float(x), float(z), 0.1):
				var sd: Dictionary = m.solidos[i]
				if m.dentro(sd, float(x), float(z)) and m.topo(sd, float(x), float(z)) > 0.5:
					furou += 1
	assert_eq(furou, 0, "a cerca não atravessa nada")
	raiz.queue_free()


func test_cristo_de_braços_abertos() -> void:
	var m: ArrayMesh = CristoMalha.malha(1.0)
	var ab := m.get_aabb()
	print("      Cristo: %.1f m de altura (estátua), %.1f m de braço a braço, %d pontos" % [ab.end.y - 9.0, ab.size.x, m.surface_get_array_len(0)])
	assert_near(ab.size.x, 28.5, 2.0, "uns 28 m de braço a braço")
	assert_near(ab.end.y - 9.0, 21.0, 3.0, "do pé ao alto da cabeça (sem pedestal)")
	assert_true(m.surface_get_array_len(0) < 20000, "leve")
	var p: ArrayMesh = CristoMalha.pedestal(1.0)
	assert_near(p.get_aabb().end.y, 9.0, 0.2, "o pedestal")
