extends RefCounted
## Monta o ambiente de fim de tarde (céu, sol baixo, chão envernizado).
## Versão simples da identidade visual; o ciclo de dia e noite vem na Fase 7.


## Horas do dia (D-063): cores do céu, do sol e da névoa.
const HORAS := {
	"manha": {"nome": "Manhã", "topo": Color(0.22, 0.47, 0.86), "horizonte": Color(0.78, 0.86, 0.95),
		"baixo": Color(0.5, 0.55, 0.6), "nuvens": 0.42, "sol_cor": Color(1.0, 0.94, 0.84), "sol_forca": 1.05,
		"sol_rot": Vector3(-32.0, 75.0, 0.0), "nevoa": Color(0.62, 0.72, 0.85), "nevoa_d": 0.0012, "ambiente": 0.45, "brilho": false},
	"meio_dia": {"nome": "Meio-dia", "topo": Color(0.12, 0.36, 0.82), "horizonte": Color(0.66, 0.8, 0.95),
		"baixo": Color(0.5, 0.55, 0.6), "nuvens": 0.38, "sol_cor": Color(1.0, 0.98, 0.94), "sol_forca": 1.1,
		"sol_rot": Vector3(-62.0, 50.0, 0.0), "nevoa": Color(0.6, 0.72, 0.88), "nevoa_d": 0.001, "ambiente": 0.4, "brilho": false},
	"por_do_sol": {"nome": "Pôr do sol", "topo": Color(0.13, 0.24, 0.52), "horizonte": Color(1.0, 0.58, 0.28),
		"baixo": Color(0.32, 0.22, 0.16), "nuvens": 0.5, "sol_cor": Color(1.0, 0.66, 0.34), "sol_forca": 1.5,
		"sol_rot": Vector3(-14.0, 60.0, 0.0), "nevoa": Color(0.95, 0.66, 0.45), "nevoa_d": 0.0035, "ambiente": 0.9},
	# D-135: noite com lua e os postes acesos (Bairro.luzes_da_noite)
	# D-150: começo de noite — azul (não preto), muitas estrelas, lua sem ofuscar
	"noite": {"nome": "Noite", "topo": Color(0.04, 0.08, 0.22), "horizonte": Color(0.14, 0.22, 0.42),
		"baixo": Color(0.04, 0.05, 0.08), "nuvens": 0.22, "sol_cor": Color(0.6, 0.7, 0.98), "sol_forca": 0.28,
		"sol_rot": Vector3(-48.0, 120.0, 0.0), "nevoa": Color(0.07, 0.1, 0.2), "nevoa_d": 0.0032, "ambiente": 0.42, "brilho": true},
}
const ORDEM_HORAS := ["manha", "meio_dia", "por_do_sol", "noite"]


static func criar_por_do_sol(pai: Node3D, com_marcos := true) -> void:
	criar(pai, "por_do_sol", "bairro", com_marcos)


## D-083: quantas faixas de sombra o sol usa (4 no computador, menos no
## celular — a cena escolhe pela qualidade dos gráficos).
static var sombra_faixas := 4
static var sombra_ligada := true   ## D-233
static var celular_leve := false   ## D-166: no celular, sem brilho (glow) e céu atualizado aos poucos
## D-249: até onde nascem as graminhas 3D (0 = sem). O jogo escolhe pela qualidade.
static var grama_raio := 16.0
const GramaViva := preload("res://game/world/grama_viva.gd")


static var _ceus_info := {}
## D-233: "tarde de laje": céu natural, luz quente, sombras azuladas, sem
## filtro de saturação na tela inteira
const ENERGIA_CEU := 1.0
const NEVOA_DIA := 0.00045   ## D-243: névoa de dia (era 0,001 a 0,0012)
## D-266: quanto a sombra do sol escurece (1 = tudo o que a luz do sol dá).
## De dia a sombra ficava quase preta (o céu de foto tem pouca luz ambiente):
## o ar e o chão claro em volta clareiam a sombra de verdade.
const SOMBRA := {"manha": 0.8, "meio_dia": 0.78, "por_do_sol": 0.88, "noite": 0.9}
const EXPOSICAO := {"manha": 0.85, "meio_dia": 0.8, "por_do_sol": 0.74, "noite": 1.15}


## Material do céu de foto da hora, com o sol e a exposição medidos pelo
## tools/baixar_ceus.py (assets/ceus/ceus.json). Vazio se não houver foto.
static func _ceu_foto(hora: String) -> Dictionary:
	# D-233: céu de foto em 8 bits (tools/ceus/ceus_ldr.py), já com os brilhos
	# fortes comprimidos: era um HDR de 1536 px em ponto flutuante (~9 MB de
	# textura, nuvens estouradas no branco)
	var caminho := "res://assets/ceus/%s.webp" % hora
	if not ResourceLoader.exists(caminho):
		return {}
	if _ceus_info.is_empty():
		var arq := FileAccess.open("res://assets/ceus/ceus.json", FileAccess.READ)
		if arq == null:
			return {}
		var dados = JSON.parse_string(arq.get_as_text())
		if not dados is Dictionary:
			return {}
		_ceus_info = dados
	if not _ceus_info.has(hora):
		return {}
	var info: Dictionary = _ceus_info[hora]
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/ceu_foto.gdshader")
	m.set_shader_parameter("foto", load(caminho))
	m.set_shader_parameter("foto_sol_u", float(info["sol_azimute"]) / 360.0)
	# exposição: a foto já vem com o brilho certo (ceus_ldr.py usa a mesma
	# conta de antes, 0,6 / mediana do céu)
	m.set_shader_parameter("energia", ENERGIA_CEU * float({"por_do_sol": 1.1, "meio_dia": 0.9}.get(hora, 1.0)))
	var hz: Array = info["horizonte"]
	var nevoa := Color(float(hz[0]), float(hz[1]), float(hz[2])) * 0.7
	m.set_shader_parameter("cor_baixo", nevoa)
	# D-238: o pôr do sol já vem pintado (tools/ceus/pintar_por_do_sol.py):
	# vermelho-laranja no horizonte, rosa, roxo e anil no alto; sem tinta por cima
	return {"material": m, "elevacao": clampf(float(info["sol_elevacao"]), 4.0, 75.0), "nevoa": nevoa}


## Céu, sol, névoa e chão para a hora e o mapa ("bairro" ou "praia").
## D-235: o céu e a luz de uma hora (o Environment pronto e o sol), sem
## criar nada na cena: usado ao montar o cenário e pelo ciclo de dia e noite.
static func luz_da_hora(hora: String) -> Dictionary:
	var h: Dictionary = HORAS.get(hora, HORAS["por_do_sol"])
	# Céu por shader (D-057): degradê, sol e nuvens que andam.
	var ceu_material := ShaderMaterial.new()
	ceu_material.shader = load("res://game/world/shaders/ceu.gdshader")
	ceu_material.set_shader_parameter("topo", h["topo"])
	ceu_material.set_shader_parameter("horizonte", h["horizonte"])
	ceu_material.set_shader_parameter("baixo", h["baixo"])
	ceu_material.set_shader_parameter("cobertura", h["nuvens"])
	ceu_material.set_shader_parameter("noite", 1.0 if hora == "noite" else 0.0)

	var ceu := Sky.new()
	ceu.sky_material = ceu_material
	# D-075: céu de foto real, quando a foto da hora existir (baixada pelo CI)
	var foto := _ceu_foto(hora) if hora != "noite" else {}
	if not foto.is_empty():
		ceu.sky_material = foto["material"]
		h = h.duplicate()
		# a luz vem do sol da foto (mesma altura), virada para o lado do jogo
		var rot: Vector3 = h["sol_rot"]
		h["sol_rot"] = Vector3(-float(foto["elevacao"]), rot.y, rot.z)
		h["nevoa"] = foto["nevoa"]
		# o céu de foto ilumina muito mais que o de código: menos luz ambiente
		# e névoa mais leve, senão a cena fica lavada (vimos nas capturas)
		h["ambiente"] = float(h["ambiente"]) * 0.5
		h["nevoa_d"] = minf(float(h["nevoa_d"]), 0.0016)
		if hora == "manha" or hora == "meio_dia":
			# D-243: de dia a névoa pegava a cor do horizonte da foto, um branco
			# esverdeado (0,62; 0,70; 0,66), e a 500 m cobria ~40% da serra: era
			# isso que deixava os morros verde-claro desbotado. Agora é o azul do
			# ar ao longe e mais rala (a 500 m ~20%): dá profundidade sem apagar
			h["nevoa"] = Color(0.54, 0.62, 0.8) if hora == "meio_dia" else Color(0.58, 0.63, 0.78)
			h["nevoa_d"] = NEVOA_DIA
		h["sol_forca"] = minf(float(h["sol_forca"]), 1.15)
		if hora == "por_do_sol":
			# D-238: fim de tarde como o do Manda Busca: sol vermelho-alaranjado
			# baixo, sombras arroxeadas e o fundo sumindo numa névoa vermelha
			h["nevoa"] = Color(0.55, 0.22, 0.26)
			h["nevoa_d"] = 0.0042
			h["sol_cor"] = Color(1.0, 0.5, 0.26)
			h["sol_forca"] = 1.15
			h["ambiente"] = float(h["ambiente"]) * 0.8
	ceu.radiance_size = Sky.RADIANCE_SIZE_128
	# D-323: o mapa de reflexo do céu é refeito aos poucos (um pedaço por
	# quadro), não tudo num quadro: na troca de horário travava o celular
	ceu.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# D-233: AgX trata os brilhos fortes como uma câmera (sem estourar nuvens,
	# papel de pipa e areia) e não satura demais; ACES deixava tudo "gritando"
	# D-234: o AgX tirava a cor do azul do céu (o Lucas quer o azul quase como
	# o antigo); com o céu 8 bits as nuvens já não estouram no ACES
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Brilho (glow) só no pôr do sol: de dia ele estourava as cores claras.
	env.glow_enabled = bool(h.get("brilho", true)) and not celular_leve   # D-166: o brilho borra a tela inteira várias vezes por quadro
	env.ambient_light_energy = float(h["ambiente"])
	env.ambient_light_sky_contribution = 0.7 if foto.is_empty() else 0.6
	env.tonemap_exposure = float(EXPOSICAO.get(hora, 1.0))
	env.tonemap_white = 6.0
	if hora == "por_do_sol":
		# D-226: a luz de fim de tarde é quente também nas sombras (a foto do
		# céu é azulada longe do sol e deixava a laje fria)
		env.ambient_light_sky_contribution = 0.35
		env.ambient_light_color = Color(0.62, 0.36, 0.55)   # D-238: sombra arroxeada
	if hora == "noite":
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		# D-233: o céu da noite se mexe (estrelas, nuvens): com reflexo do céu o
		# Godot refazia o mapa de reflexo a cada quadro. A luz da noite já vem de
		# uma cor fixa; o reflexo também.
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.ambient_light_color = Color(0.36, 0.43, 0.68)   # D-150: um pouco mais de luz azul (não um breu)
		env.glow_intensity = 0.55   # D-150: a lua brilha sem estourar
		env.glow_bloom = 0.05           # D-122: o branco só satura bem mais alto (céu não chapa)
	# Névoa leve: a cidade some no horizonte (profundidade).
	env.fog_enabled = true
	env.fog_light_color = h["nevoa"]
	env.fog_density = float(h["nevoa_d"])
	env.fog_sky_affect = 0.0
	# D-102: correção de cor (como num filme): um pouco mais de contraste e de
	# cor, para o cenário não ficar "lavado". Barato (uma conta por pixel).
	env.adjustment_enabled = true
	# D-223 pedia mais contraste e cor (1,12 e 1,15); D-233: o "claro demais"
	# vinha do céu estourado e do tonemap. Com AgX, só um toque de contraste e
	# a cor das coisas como ela é.
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.0 if hora == "por_do_sol" else 1.1   # D-238: o pôr do sol já é colorido
	env.adjustment_brightness = 1.0

	return {"env": env, "h": h, "foto": foto}


static func criar(pai: Node3D, hora := "por_do_sol", mapa := "bairro", com_marcos := false) -> void:
	var luz := luz_da_hora(hora)
	var env: Environment = luz["env"]
	var h: Dictionary = luz["h"]
	var mundo := WorldEnvironment.new()
	mundo.name = "Ambiente"
	mundo.environment = env
	pai.add_child(mundo)

	# Sol de lado e um pouco atrás do pipeiro: ilumina a face da pipa.
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.light_color = h["sol_cor"]
	sol.light_energy = float(h["sol_forca"])
	sol.shadow_enabled = sombra_ligada   # D-233: no Leve do celular, sem sombra do sol
	# D-140: no celular a sombra ia só até 55 m e o limite andava junto com o
	# pipeiro (onde tinha sombra virava sol). Agora vai até 85 m, as faixas se
	# misturam e a borda some devagar (sem "linha" de sombra aparecendo)
	# D-164: no celular, uma faixa só (até 60 m): cada faixa desenha de novo
	# tudo o que faz sombra (eram ~370 desenhos a mais por quadro no iPhone)
	# D-223: celular 60 → 45 m; D-233: 45 → 35 m (a faixa única fica com mais
	# pontos por metro, borda menos serrilhada, e menos coisas são desenhadas de
	# novo; longe, a sombra de contato pintada nas paredes segura a aparência)
	sol.directional_shadow_max_distance = 120.0 if sombra_faixas >= 4 else (85.0 if sombra_faixas == 2 else 35.0)
	sol.directional_shadow_blend_splits = true
	sol.directional_shadow_fade_start = 0.7
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if sombra_faixas >= 4 else (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if sombra_faixas == 2 else DirectionalLight3D.SHADOW_ORTHOGONAL)
	sol.shadow_blur = 1.5   # D-066: sombra com borda macia, não serrilhada
	sol.shadow_opacity = float(SOMBRA.get(hora, 0.85))   # D-266
	sol.rotation_degrees = h["sol_rot"]
	pai.add_child(sol)

	var malha := PlaneMesh.new()
	malha.size = Vector2(1600.0, 1600.0)
	if mapa == "morro":
		# D-150: no morro o chão reto é só o platô (em volta, a encosta desce)
		malha.size = Vector2(241.0, 158.0)
	# Chão com ruas, calçadas e terra (D-057); na praia, calçadão e areia.
	var material := ShaderMaterial.new()
	material.shader = load("res://game/world/shaders/chao.gdshader")
	# D-245 (etapa 4): o chão não usa mais as fotos (cores lisas e detalhe
	# desenhado no shader): 10 texturas a menos na memória do celular
	# D-263: o grão das fotos do chão volta, em 2 imagens (antes eram 10)
	var grao: Variant = load("res://assets/texturas/chao_grao.png") if ResourceLoader.exists("res://assets/texturas/chao_grao.png") else null
	if grao != null:
		material.set_shader_parameter("t_grao", grao)
		material.set_shader_parameter("relevo_chao", load("res://assets/texturas/chao_relevo.png"))
		material.set_shader_parameter("com_grao", 1.0)
		material.set_shader_parameter("relevo_on", 0.0 if celular_leve else 1.0)
	if mapa == "praia":
		material.set_shader_parameter("praia", 1.0)
		# D-257: o grão e o relevo da foto de areia (só a areia usa)
		material.set_shader_parameter("areia_foto", load("res://assets/texturas/areia_cor.jpg"))
		material.set_shader_parameter("areia_relevo", load("res://assets/texturas/areia_normal.jpg"))
		material.set_shader_parameter("areia_com_foto", 1.0)
		material.set_shader_parameter("rua_x2", Vector4(-1000.0, 1000.0, -29.0, -21.0))  # avenida da orla
		material.set_shader_parameter("rua_z1", Vector4(-60.0, -52.0, -21.0, 1000.0))
		material.set_shader_parameter("rua_z2", Vector4(62.0, 70.0, -21.0, 1000.0))
	var chao := MeshInstance3D.new()
	chao.name = "Chao"
	chao.mesh = malha
	chao.material_override = material
	if mapa == "morro":
		# D-152: a comunidade em declive: o chão (ruas, calçadas, terra) segue a
		# ladeira; as ruas ao longo de z viram ladeiras de asfalto
		chao.mesh = _chao_do_morro()
		material.set_shader_parameter("comunidade", 1.0)
	pai.add_child(chao)
	# D-249: graminhas 3D perto da câmera (não no morro: o chão lá é ladeira
	# de cimento; nem com o raio 0 do Leve)
	if grama_raio > 0.0 and mapa != "morro":
		var gv := GramaViva.new()
		gv.preparar(material, grama_raio)
		if mapa == "campo":
			var B = load("res://game/world/bairro.gd")
			var meia: Vector2 = B.CAMPO_TAM * 0.5 + Vector2(4.0 + B.ARQUIBANCADA.x + 3.0, 6.0)
			var cc: Vector3 = B.CAMPO_CENTRO
			gv.sem_grama(Vector2(cc.x - meia.x, cc.z - meia.y), Vector2(cc.x + meia.x, cc.z + meia.y))
		pai.add_child(gv)
	if mapa == "praia":
		# o mar, do fim da areia até o horizonte
		var agua := MeshInstance3D.new()
		agua.name = "Mar"
		var plano := PlaneMesh.new()
		plano.size = Vector2(3000.0, 1500.0)
		# D-267: pontos a cada ~8 m na beira (a água sobe na areia trecho a trecho)
		plano.subdivide_width = 380
		agua.mesh = plano
		agua.position = Vector3(0.0, 0.04, -95.0 - 750.0)
		var mat_agua := ShaderMaterial.new()
		mat_agua.shader = load("res://game/world/shaders/agua.gdshader")
		agua.material_override = mat_agua
		agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		agua.extra_cull_margin = 8.0   # D-267: a beira sobe na areia (fora da caixa da malha)
		pai.add_child(agua)

	if not com_marcos:
		return
	# Postes de referência a cada 10 m, para dar noção de distância e altura.
	var marcos := Node3D.new()
	marcos.name = "Marcos"
	var poste := BoxMesh.new()
	poste.size = Vector3(0.15, 3.0, 0.15)
	var cor_poste := StandardMaterial3D.new()
	cor_poste.albedo_color = Color(0.85, 0.85, 0.80)
	for z in range(-10, -110, -10):
		for x in [-15.0, 15.0]:
			var m := MeshInstance3D.new()
			m.mesh = poste
			m.material_override = cor_poste
			m.position = Vector3(x, 1.5, z)
			marcos.add_child(m)
	pai.add_child(marcos)


## D-152: malha do chão da comunidade (de 2 em 2 m) na altura da ladeira.
static func _chao_do_morro() -> ArrayMesh:
	var B: GDScript = load("res://game/world/bairro.gd")
	var r: Rect2 = B.MORRO_PLATO
	var passo := 2.0
	var nx := int(ceil(r.size.x / passo)) + 1
	var nz := int(ceil(r.size.y / passo)) + 1
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uvs := PackedVector2Array()
	vs.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := minf(r.position.x + i * passo, r.end.x)
			var z := minf(r.position.y + j * passo, r.end.y)
			vs[j * nx + i] = Vector3(x, float(B._plato_y(x, z)), z)
			uvs.append(Vector2(x, z))
	ns.resize(vs.size())
	for j in nz:
		for i in nx:
			var a := vs[j * nx + maxi(i - 1, 0)]
			var b := vs[j * nx + mini(i + 1, nx - 1)]
			var c := vs[maxi(j - 1, 0) * nx + i]
			var d := vs[mini(j + 1, nz - 1) * nx + i]
			ns[j * nx + i] = (d - c).cross(b - a).normalized()
	var idx := PackedInt32Array()
	for j in nz - 1:
		for i in nx - 1:
			var k := j * nx + i
			idx.append_array([k, k + 1, k + nx, k + 1, k + nx + 1, k + nx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
