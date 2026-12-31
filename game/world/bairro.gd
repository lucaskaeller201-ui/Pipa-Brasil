extends RefCounted
## Cenário do bairro (D-057): lajes de onde se solta pipa, casas com reboco ou
## tijolo aparente, janelas e portas (shader), caixas d'água, antenas, varais,
## árvores e coqueiros, postes com fios nas ruas e o morro com casinhas ao
## fundo. Tudo gerado por código, sem modelos externos (custo zero).
## Só visual: a física ainda não colide com casas (o chão da física é y = 0).

const Texturas := preload("res://game/world/texturas.gd")
const Modelos := preload("res://game/world/modelos.gd")
const MalhaLeve := preload("res://game/world/malha_leve.gd")
const CasaEstilo := preload("res://game/world/casa_estilo.gd")
const LojaPipa := preload("res://game/world/loja_pipa.gd")   ## D-269
const Lojinha := preload("res://game/world/lojinha.gd")   ## D-272
const ArvoreCheia := preload("res://game/world/arvore_cheia.gd")   ## D-249
const ALTURA_LAJE := 6.0
## Lajes de onde se solta pipa (a primeira é a sua). O vento sopra para -Z.
const LAJES_PLANO := [Vector3(0.0, 0.0, 0.0), Vector3(16.0, 0.0, -4.0), Vector3(-16.0, 0.0, -2.0),
	Vector3(30.0, 0.0, 6.0), Vector3(-30.0, 0.0, 8.0), Vector3(8.0, 0.0, 18.0),
	Vector3(-8.0, 0.0, 20.0), Vector3(44.0, 0.0, -6.0),
	# D-124: até 19 bots — mais lajes de pipeiro pelo bairro (fora das ruas e
	# sem encostar umas nas outras, com a escada de cada uma livre)
	Vector3(-44.0, 0.0, -4.0), Vector3(22.0, 0.0, 20.0), Vector3(-22.0, 0.0, 20.0),
	Vector3(44.0, 0.0, 14.0), Vector3(-44.0, 0.0, 16.0), Vector3(30.0, 0.0, -20.0),
	Vector3(-30.0, 0.0, -20.0), Vector3(84.0, 0.0, 4.0), Vector3(-78.0, 0.0, 4.0),
	Vector3(84.0, 0.0, 20.0), Vector3(-78.0, 0.0, 20.0), Vector3(98.0, 0.0, -10.0)]
## D-259: meia largura da laje de pipeiro (8,2 m) para afastar das ruas
const LAJE_MEIA := 4.1
## D-152: as lajes do mapa atual (no morro cada uma fica na altura da encosta)
static var LAJES: Array = LAJES_PLANO.duplicate()
const CORES_LAJE := [Color(0.93, 0.78, 0.55), Color(0.55, 0.70, 0.80), Color(0.85, 0.45, 0.35),
	Color(0.70, 0.80, 0.55), Color(0.86, 0.83, 0.76), Color(0.80, 0.62, 0.75),
	Color(0.62, 0.58, 0.55), Color(0.93, 0.78, 0.55)]   # D-267: a laje branca virou gelo (estourava no sol)

const CORES_PAREDE := [
	Color(0.93, 0.78, 0.55), Color(0.85, 0.45, 0.35), Color(0.55, 0.70, 0.80),
	Color(0.95, 0.92, 0.85), Color(0.70, 0.80, 0.55), Color(0.80, 0.62, 0.75),
	Color(0.62, 0.58, 0.55), Color(0.98, 0.85, 0.35),
]
## Ruas (as mesmas do shader do chão): [xmin, xmax, zmin, zmax].
const RUAS := [Vector4(-1000.0, 1000.0, 26.0, 34.0), Vector4(-1000.0, 1000.0, -62.0, -54.0),
	Vector4(-60.0, -52.0, -1000.0, 1000.0), Vector4(62.0, 70.0, -1000.0, 1000.0)]

## Na praia a rua de baixo vira a avenida da orla (D-063).
const RUAS_PRAIA := [Vector4(-1000.0, 1000.0, 26.0, 34.0), Vector4(-1000.0, 1000.0, -29.0, -21.0),
	Vector4(-60.0, -52.0, -21.0, 1000.0), Vector4(62.0, 70.0, -21.0, 1000.0)]
const MAPAS := ["bairro", "praia", "morro", "campo"]
const NOMES_MAPAS := {"bairro": "Bairro", "praia": "Praia", "morro": "Morro", "campo": "Campo"}
## D-181: campo de futebol de várzea na frente das lajes (para onde as pipas
## vão), com mini arquibancadas nas laterais, traves, refletores e a lojinha
## no meio do campo.
const CAMPO_CENTRO := Vector3(0.0, 0.0, -128.0)
const CAMPO_TAM := Vector2(60.0, 100.0)     ## m: largura (x) e comprimento (z) — campo grande de várzea
## D-269: a Loja de Pipa (loja_pipa.gd), entre a rua da frente e o campo, com a
## porta para a rua (+z). No Bairro fica no mesmo lugar; na Praia, de frente
## para a avenida da orla. A lojinha de lona no meio do campo saiu.
const LOJA_POS := Vector3(18.0, 0.0, -68.2)
const LOJA_PRAIA := Vector3(18.0, 0.0, -14.6)   ## porta para −z (a avenida)
static var loja_balcao := Vector3.INF   ## onde se compra (INF = mapa sem loja)
static var loja_vendedor: Array = []    ## [lugar, para onde olha]
const ARQUIBANCADA := Vector2(6.0, 6.0)     ## m: fundo e altura de cada arquibancada (a lateral toda)
static var no_campo := false


## D-186: onde fica o pipeiro i. Você (0) na sua laje; no Campo os bots ficam
## no gramado (a metade de perto do campo, fora da lojinha), no chão.
## D-196: o mapa atual é a Praia?
static func esta_na_praia() -> bool:
	return _ruas == RUAS_PRAIA and not no_morro and not no_campo


static func base_pipeiro(i: int) -> Vector3:
	if no_campo and i > 0:
		var k := i - 1
		var cols := [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]
		var linha := k / cols.size()
		var x: float = cols[k % cols.size()] + (2.0 if linha % 2 == 1 else 0.0)
		var z := CAMPO_CENTRO.z + CAMPO_TAM.y * 0.5 - 6.0 - 10.0 * linha
		return Vector3(x, 0.0, z)
	return (LAJES[i] as Vector3) + Vector3(0.0, ALTURA_LAJE, 0.0)
## D-150: no "morro" o bairro fica no alto (um platô na encosta, como o
## Vidigal ou o Pavão-Pavãozinho): a frente desce até a praia lá embaixo, atrás
## o morro continua subindo cheio de casas, e de longe o Dois Irmãos e o Cristo.
static var no_morro := false
const MORRO_PLATO := Rect2(-118.0, -78.0, 241.0, 158.0)   ## onde o chão é reto (o jogo); a frente cai logo depois da 2ª rua
const MORRO_MAR := -114.0

static var _mats := {}
static var _ruas: Array = RUAS


## D-079: as formas que a linha e a pipa não atravessam, montadas junto com o
## cenário (a cena passa para SimWorld.obstacles).
static var obstaculos := Obstacles.new()
## D-118: o que é sólido para andar (montado no fim do criar()).
static var solidos: MundoSolido = null
static var _caixas_das_lajes := {}   ## índices em obstaculos.caixas que vêm das lajes (refeitas à mão)
static var _escadas: Array = []      ## [base da laje] com escada
## D-121: escadas por fora das casas (sobe na laje ou no telhado)
static var _candidatas_escada: Array = []
static var _escadas_casas: Array = []
## D-270: rampas a mais para andar (escadarias das arquibancadas): [mn, mx, eixo, y0, y1]
static var _rampas_extra: Array = []
static var _caixas_sem_andar := {}   ## obstáculos da linha que, para andar, viram mureta com vão
static var _muretas_com_vao: Array = []
## D-128: canteiros de flores na frente das casas: [centro, tamanho (x, z)]
static var canteiros: Array = []   ## [centro, tamanho] das muretas com a passagem da escada
## D-100: qualidade dos gráficos ("ultra", "alto", "leve"), definida pela partida.
static var qualidade := "ultra"
static var celular := false   ## D-133: menos árvores extras no celular
## Árvores de verdade (Poly Haven, CC0) em cartões: [nome, altura, largura,
## escala no jogo]. Altura e largura vêm do relatório do converter.py.
const CARTOES := [["island_tree_01", 5.03, 4.82, 1.9], ["tree_small_02", 4.56, 4.29, 2.1], ["jacaranda_tree", 19.47, 24.42, 0.45]]


static func _cartoes_existem() -> bool:
	return ResourceLoader.exists("res://assets/vegetacao/%s_cartoes.png" % CARTOES[0][0])


## Mata em cartões (D-100): uma MultiMesh por espécie; cada posição é a base
## da árvore no chão e o tamanho, um fator.
static func _mata_cartoes(pai: Node3D, bases: Array, rng: RandomNumberGenerator, nome_no: String) -> void:
	var por_especie: Array = [[], [], []]
	for b in bases:
		por_especie[rng.randi() % 3].append(b)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var grupo := Node3D.new()
	grupo.name = nome_no
	pai.add_child(grupo)
	for e in 3:
		var info: Array = CARTOES[e]
		var lista: Array = por_especie[e]
		if lista.is_empty():
			continue
		var lado := maxf(info[1], info[2]) * 1.05
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = lista.size()
		for k in lista.size():
			var base: Vector3 = lista[k][0]
			var f: float = float(info[3]) * float(lista[k][1])
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * lado * f), base + Vector3(0.0, float(info[1]) * 0.5 * f - 0.3, 0.0))
			mm.set_instance_transform(k, t)
		var no := MultiMeshInstance3D.new()
		no.name = "%s_%s" % [nome_no, info[0]]
		no.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/world/shaders/arvore_cartao.gdshader")
		mat.set_shader_parameter("atlas", load("res://assets/vegetacao/%s_cartoes.png" % info[0]))
		mat.set_shader_parameter("tom", [Color(0.95, 1.0, 0.9), Color(1.0, 1.0, 1.0), Color(0.9, 1.05, 0.9)][e])
		no.material_override = mat
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grupo.add_child(no)


static func criar(pai: Node3D, lajes := 2, semente := 7, mapa := "bairro") -> void:
	obstaculos = Obstacles.new()
	_fios_pts = PackedVector3Array()   # D-326
	ArvoreCheia._copas.clear()
	_mats.clear()
	# D-157: acumuladores leves (o SurfaceTool fazia a memória subir ~190 MB
	# durante a montagem e o iPhone recarregava a página)
	# D-242: no Bairro todas as casas no estilo novo, num acumulador em blocos
	# D-243 (etapa 3): em todos os mapas (Praia, Morro e Campo também)
	_estilo = CasaEstilo.new(MalhaLeve.new(BLOCO))
	_det = MalhaLeve.new(BLOCO)   # D-158: em blocos do chão (o longe e o fora da tela não são desenhados)
	_vid = MalhaLeve.new(BLOCO)
	_met = MalhaLeve.new(BLOCO)
	_janelas_luz.clear()
	_mat_folha.clear()
	_mat_telha = null
	_malha_caixa_agua = null
	_mat_piscina = null
	piscinas.clear()
	cadeiras.clear()
	var praia := mapa == "praia"
	no_morro = mapa == "morro"
	no_campo = mapa == "campo"
	_ruas = RUAS_PRAIA if praia else RUAS
	# D-152: no morro o chão desce em declive; as lajes ficam na altura dele
	LAJES = LAJES_PLANO.duplicate()
	if praia:
		# D-259: na Praia a avenida da orla (z de -29 a -21) passava por cima
		# das lajes de pipeiro de (±30, -20): a casa ficava no meio da rua, com
		# os carros atravessando. Elas sobem para fora da avenida.
		for i in LAJES.size():
			var lp: Vector3 = LAJES[i]
			if lp.z < -21.0 + LAJE_MEIA + 1.5 and lp.z > -29.0 - LAJE_MEIA:
				LAJES[i] = Vector3(lp.x, lp.y, -21.0 + LAJE_MEIA + 1.5)
	terreno = null
	if no_morro:
		for i in LAJES.size():
			var lp: Vector3 = LAJES_PLANO[i]
			LAJES[i] = Vector3(lp.x, _plato_y(lp.x, lp.z), lp.z)
		terreno = Terreno.de_funcao(altura_morro, Vector2(-345.0, -365.0), Vector2(150.0, 110.0), 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var raiz := Node3D.new()
	raiz.name = "Bairro"
	pai.add_child(raiz)
	_caixas_das_lajes.clear()
	_escadas.clear()
	_candidatas_escada.clear()
	canteiros.clear()
	varais.clear()
	_escadas_casas.clear()
	_rampas_extra.clear()
	_reservas.clear()
	lojinhas.clear()
	_caixas_sem_andar.clear()
	_muretas_com_vao.clear()
	for i in mini(lajes, LAJES.size()):
		var antes := obstaculos.caixas.size()
		_laje(raiz, LAJES[i], CORES_LAJE[i % CORES_LAJE.size()], rng, i == 0)
		for k in range(antes, obstaculos.caixas.size()):
			_caixas_das_lajes[k] = true
	# D-269: a Loja de Pipa (antes das casas: os lotes em volta ficam livres)
	loja_balcao = Vector3.INF
	loja_vendedor = []
	if not no_morro:
		var lp := LOJA_PRAIA if praia else LOJA_POS
		var info: Dictionary = LojaPipa.montar(raiz, Vector3(lp.x, chao_y(lp.x, lp.z), lp.z), -1.0 if praia else 1.0)
		for cx in info["caixas"]:
			obstaculos.add_caixa(cx[0], cx[1], 0.5)
		loja_balcao = info["balcao"]
		loja_vendedor = info["vendedor"]
	# D-241: rua de teste do estilo novo (só no Bairro), antes das outras casas:
	# os lotes dela ficam ocupados e as casas sorteadas não entram ali
	if mapa == "bairro":
		_rua_estilizada(raiz)
	# Casas em quadras, fora das ruas e do espaço das lajes.
	var feitas := 0
	var tentativas := 0
	# D-151: no morro é comunidade: muito mais casas, menores e coladas
	var quero_casas := 85 if not no_morro else 190
	while feitas < quero_casas and tentativas < (600 if not no_morro else 2600):
		tentativas += 1
		var x := rng.randf_range(-100.0, 110.0)
		var z := rng.randf_range(-16.0, 75.0) if praia else rng.randf_range(-120.0, 70.0)
		var largura := rng.randf_range(5.0, 9.0)
		var fundo := rng.randf_range(6.0, 11.0)
		if no_morro:
			largura = rng.randf_range(4.0, 6.5)
			fundo = rng.randf_range(4.5, 7.5)
		if _perto_de_laje(x, z, lajes) or _na_rua(x, z, largura, fundo):
			continue
		if no_morro and z - fundo * 0.5 < MORRO_PLATO.position.y + 3.0:
			continue   # D-150: no morro, depois da beira é encosta
		if no_campo and _no_campo(x, z, largura * 0.5 + 6.0, fundo * 0.5 + 6.0):
			continue   # D-181: o campo e as arquibancadas ficam livres
		# D-137: casa não entra em outra casa (antes umas ficavam dentro das outras)
		if not _lote_livre(x, z, largura, fundo, 1.0 if not no_morro else 0.35):
			continue
		var andares := rng.randi_range(3, 8) if praia and z > 36.0 else rng.randi_range(1, 3)
		if no_morro and z >= -6.0:
			andares = rng.randi_range(2, 4)   # D-150: no morro as casas sobem (laje sobre laje)
		# D-079: na frente das lajes (para onde as pipas vão) só casas baixas,
		# de 1 andar: não tapam a pipa nem pegam a linha logo na saída
		if not praia and z < -6.0 and z > -70.0 and absf(x) < 45.0:
			andares = 1 if not no_morro else rng.randi_range(1, 3)   # D-152: no morro a frente já fica mais baixa (ladeira)
		var altura := andares * 3.0 - rng.randf_range(0.0, 0.3)
		var cor: Color = CORES_PAREDE[rng.randi() % CORES_PAREDE.size()]
		# D-114: casas brasileiras de verdade (iagoDev e Favela Modular, CC BY)
		# em parte dos lotes de 2 e 3 andares; a frente baixa das lajes e os
		# prédios da praia continuam como estavam
		var sorteio := rng.randf()
		var y_casa := _chao_do_lote(x, z, largura, fundo)   # D-152: no morro cada casa na altura da encosta
		if _estilo != null:
			# D-242: etapa 2, o Bairro inteiro no estilo aprovado (no lugar das
			# casas de caixa e das casas de modelo 3D)
			_casa_nova(raiz, Vector3(x, y_casa, z), Vector3(largura, altura, fundo), andares, rng)
			feitas += 1
			continue
		if andares >= 2 and not (praia and z > 36.0) and sorteio < FRACAO_CASAS_REAIS and _casa_real(raiz, Vector3(x, y_casa, z), andares, rng):
			feitas += 1
			continue
		_casa(raiz, Vector3(x, y_casa, z), Vector3(largura, altura, fundo), cor, rng.randf() < 0.3, rng)
		feitas += 1
	# Árvores e coqueiros nas calçadas.
	for k in 26:
		var r: Vector4 = _ruas[k % _ruas.size()]
		var ao_longo_x := r.x < -500.0
		var t := rng.randf_range(-90.0, 100.0)
		var lado := r.z - 2.4 if rng.randf() < 0.5 else r.w + 2.4
		if not ao_longo_x:
			lado = r.x - 2.4 if rng.randf() < 0.5 else r.y + 2.4
		var pos := Vector3(t, 0.0, lado) if ao_longo_x else Vector3(lado, 0.0, t)
		pos.y = chao_y(pos.x, pos.z)
		if praia and pos.z < -19.0:
			continue   # na praia, da avenida para o mar só o que é da orla
		if no_morro and pos.z < MORRO_PLATO.position.y + 3.0:
			continue
		if not _lote_livre(pos.x, pos.z, 1.0, 1.0, 1.2):
			continue   # D-137: árvore não nasce dentro de casa
		if no_campo and _no_campo(pos.x, pos.z, 4.0, 4.0):
			continue
		# D-139: nem no asfalto de outra rua (perto dos cruzamentos a calçada de
		# uma rua cai no meio da outra)
		var no_asfalto := false
		for r2 in _ruas:
			var rr2: Vector4 = r2
			if pos.x > rr2.x - 1.0 and pos.x < rr2.y + 1.0 and pos.z > rr2.z - 1.0 and pos.z < rr2.w + 1.0:
				no_asfalto = true
		if no_asfalto:
			continue
		if rng.randf() < 0.35:
			_coqueiro(raiz, pos, rng)
		else:
			_arvore(raiz, pos, rng)
	# D-272: bar, padaria, borracharia... (antes dos postes, que desviam delas)
	_lojinhas(raiz, praia, lajes)
	# Postes com fios na rua da frente.
	var topo_anterior := Vector3.INF
	for x in range(-90, 111, 20):
		var topo := _poste(raiz, Vector3(float(x), chao_y(float(x), 25.0), 25.0))
		if topo_anterior != Vector3.INF:
			_fio(raiz, topo_anterior, topo)
		topo_anterior = topo
	# D-254: mais postes e fios: do outro lado da rua da frente e nas outras
	# ruas do bairro (a linha enrosca nos fios, D-080)
	if not praia and not no_morro:
		_postes_da_rua(raiz, Vector3(-100.0, 0.0, 35.2), Vector3(120.0, 0.0, 35.2), 22.0, Vector3(0, 0, -1))
		_postes_da_rua(raiz, Vector3(-110.0, 0.0, -52.8), Vector3(120.0, 0.0, -52.8), 22.0, Vector3(0, 0, -1))
		_postes_da_rua(raiz, Vector3(-50.8, 0.0, -110.0), Vector3(-50.8, 0.0, 110.0), 22.0, Vector3(-1, 0, 0))
		_postes_da_rua(raiz, Vector3(71.2, 0.0, -110.0), Vector3(71.2, 0.0, 110.0), 22.0, Vector3(-1, 0, 0))
	if praia:
		_orla(raiz, rng)
		_morros_verdes(raiz)
	elif no_morro:
		_vista_do_morro(raiz)
	else:
		_morro(raiz)
	if no_campo:
		_campo_de_futebol(raiz)
	_mais_arvores(raiz, praia, lajes)
	if not praia and not no_morro:
		_rua_detalhes(raiz)   # D-270: faixa de pedestre, lixeiras, orelhões, placas e bueiros
	if not no_morro:
		_escadas_das_casas(lajes)   # D-152: no morro as casas ficam na encosta (sem escada por fora)
	# D-271: grafites nas paredes lisas, ferros de espera nas lajes, carrinhos
	# de picolé e pipoca e o mural das arquibancadas
	_grafites(raiz)
	_ferros_de_espera(raiz)
	_carrinhos(raiz, praia)
	if no_campo:
		_mural_arquibancadas(raiz)
	_fechar_estilo(raiz)
	_fechar_detalhes(raiz)
	_simplificar_primitivas(raiz)   # D-227: cilindros e esferas com menos triângulos
	_juntar_fios(raiz)   # D-326
	ArvoreCheia.fechar(raiz)   # D-326: as copas das árvores num MultiMesh por variante
	_juntar_malhas(raiz)   # D-152: menos desenhos por quadro (FPS no celular)
	solidos = _montar_solidos(praia)
	_cerca(raiz, solidos, praia)   # D-352


## D-352: cerca de madeira nos limites do mapa (pedido do Lucas): mourões a
## cada 2,4 m com três tábuas, logo do lado de fora do limite de andar (onde o
## pipeiro já para). Acompanha o chão (o morro), não passa por dentro de casa,
## árvore, poste ou muro (ali fica o vão) e não entra na areia da praia nem no
## mar. Pedaços de ~60 m (um desenho cada) que só aparecem de perto.
const CERCA_VAO := 2.4
const CERCA_FORA := 0.35
const CERCA_ALTURA := 1.15
const CERCA_PEDACO := 60.0
const CERCA_VE_ATE := 110.0
static var cerca_mouroes := 0   ## quantos mourões (testes)


static func _cerca(raiz: Node3D, m: MundoSolido, praia: bool) -> void:
	cerca_mouroes = 0
	var r := m.limites.grow(CERCA_FORA)
	var cantos := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/madeira.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 352
	var pedacos := {}
	for lado in 4:
		var a: Vector2 = cantos[lado]
		var b: Vector2 = cantos[(lado + 1) % 4]
		var comp := a.distance_to(b)
		var n := int(ceil(comp / CERCA_VAO))
		var dir := (b - a) / comp
		for k in n:
			var p0 := a + dir * (comp * k / n)
			var p1 := a + dir * (comp * (k + 1) / n)
			if not _cerca_cabe(m, p0, p1, praia):
				continue
			var chave := "%d_%d" % [lado, int(comp * k / n / CERCA_PEDACO)]
			if not pedacos.has(chave):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				pedacos[chave] = st
			_cerca_vao(pedacos[chave], p0, p1, rng, lado)
	for chave in pedacos:
		var st: SurfaceTool = pedacos[chave]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Cerca_" + String(chave)
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.visibility_range_end = CERCA_VE_ATE
		mi.visibility_range_end_margin = 10.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)


## Um vão de cerca cabe se nada sólido está no caminho e o chão não é praia/mar.
static func _cerca_cabe(m: MundoSolido, p0: Vector2, p1: Vector2, praia: bool) -> bool:
	for k in 7:
		var p := p0.lerp(p1, k / 6.0)
		if praia and p.y < -38.0:
			return false
		# D-360: onde a cerca cruza uma rua fica aberta (a rua continua para
		# fora do mapa; os carros e as motos passam por ali, não pela cerca)
		if _na_rua(p.x, p.y, 0.5, 0.5):
			return false
		var y0 := chao_y(p.x, p.y)
		for i in m.perto(p.x, p.y, 0.6):
			var sd: Dictionary = m.solidos[i]
			for d in [Vector2.ZERO, Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
				if m.dentro(sd, p.x + d.x, p.y + d.y) and m.topo(sd, p.x + d.x, p.y + d.y) > y0 + 0.3:
					return false
	return true


## Um mourão no começo do vão (e no fim, se o próximo não vier) e três tábuas.
static func _cerca_vao(st: SurfaceTool, p0: Vector2, p1: Vector2, rng: RandomNumberGenerator, lado: int) -> void:
	var y0 := chao_y(p0.x, p0.y)
	var y1 := chao_y(p1.x, p1.y)
	var dir := Vector3(p1.x - p0.x, y1 - y0, p1.y - p0.y)
	var ao := Vector3(dir.x, 0, dir.z).normalized()
	var fora := Vector3(ao.z, 0, -ao.x)   # perpendicular (as tábuas ficam do lado de fora do mourão)
	for pp in [[p0, y0], [p1, y1]]:
		var c := Vector3((pp[0] as Vector2).x, float(pp[1]), (pp[0] as Vector2).y)
		var tom := rng.randf_range(0.85, 1.05)
		var cor := Color(0.42, 0.3, 0.2) * tom
		var alt := CERCA_ALTURA + 0.15 + rng.randf_range(-0.04, 0.04)
		_cerca_caixa(st, c + Vector3(0, alt * 0.5 - 0.05, 0), ao, fora, Vector3(0.13, alt, 0.13), cor, true)
		cerca_mouroes += 1
	for t in 3:
		var hh := 0.32 + t * 0.36
		var a := Vector3(p0.x, y0 + hh, p0.y) + fora * 0.09
		var b := Vector3(p1.x, y1 + hh, p1.y) + fora * 0.09
		var cor: Color = [Color(0.6, 0.45, 0.3), Color(0.52, 0.4, 0.29), Color(0.55, 0.52, 0.47), Color(0.66, 0.5, 0.33)][rng.randi() % 4]
		cor = cor * rng.randf_range(0.88, 1.06)
		var meio := (a + b) * 0.5 + Vector3(0, rng.randf_range(-0.015, 0.015), 0)
		var eixo := (b - a)
		_cerca_caixa(st, meio, eixo.normalized(), fora, Vector3(0.03, 0.14, eixo.length() + 0.12), cor, false, true)


## Caixa com UV de madeira (UV.x ao longo do comprimento, UV.y de lado).
## `ao` = eixo do comprimento (z local), `fora` = a espessura (x local).
static func _cerca_caixa(st: SurfaceTool, c: Vector3, ao: Vector3, fora: Vector3, t: Vector3, cor: Color, mourao: bool, tabua := false) -> void:
	var ex: Vector3
	var ey: Vector3
	var ez: Vector3
	if tabua:
		ez = ao * t.z * 0.5
		ex = fora * t.x * 0.5
		ey = ez.cross(ex).normalized() * t.y * 0.5
		if ey.y < 0.0:
			ey = -ey
	else:
		ex = ao * t.x * 0.5
		ey = Vector3.UP * t.y * 0.5
		ez = fora * t.z * 0.5
	var faces := [[ex, ey, ez], [-ex, ey, -ez], [ez, ey, -ex], [-ez, ey, ex], [ey, ez, ex], [-ey, ez, -ex]]
	for f in faces:
		var nrm: Vector3 = f[0]
		var u: Vector3 = f[2]
		var v: Vector3 = f[1]
		var centro: Vector3 = c + nrm
		var comp_u := u.length() * 2.0
		var cs := [centro - u - v, centro + u - v, centro + u + v, centro - u + v]
		var esc := 1.0 / 0.6
		var uvs := [Vector2(0, 0), Vector2(comp_u * esc, 0), Vector2(comp_u * esc, 1), Vector2(0, 1)]
		if tabua or mourao:
			# o comprimento da tábua (ou a altura do mourão) é o "ao longo" do veio
			var longo: Vector3 = ez if tabua else ey
			var ul := absf((u.normalized()).dot(longo.normalized())) > 0.5
			if not ul:
				var cl := v.length() * 2.0 * esc
				uvs = [Vector2(0, 0), Vector2(0, 1), Vector2(cl, 1), Vector2(cl, 0)]
		var ordem := [0, 1, 2, 0, 2, 3]
		# virar o triângulo para fora (Godot: a frente é a do sentido horário)
		if (cs[1] - cs[0]).cross(cs[2] - cs[0]).dot(nrm) > 0.0:
			ordem = [0, 2, 1, 0, 3, 2]
		for i in ordem:
			st.set_color(cor)
			st.set_uv(uvs[i])
			st.add_vertex(cs[i])


## D-241: uma fileira de casas no estilo novo (CasaEstilo) na frente das
## lajes, de frente para elas (a rua de teste que o Lucas aprovou). D-242:
## agora no mesmo acumulador do resto do Bairro.
const RUA_ESTILO_Z := -46.0
static func _rua_estilizada(_pai: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 241
	var x := -40.0
	while x < 38.0:
		var t := Vector3(rng.randf_range(6.0, 7.6), rng.randf_range(2.9, 3.2), rng.randf_range(7.0, 8.0))
		var base := Vector3(x + t.x * 0.5, 0.0, RUA_ESTILO_Z)
		base.y = chao_y(base.x, base.z)
		_casa_estilizada(base, t, 1.0, rng, {})
		x += t.x + rng.randf_range(1.2, 2.2)


## D-242: acumulador das casas no estilo novo (só no Bairro; null nos outros mapas)
static var _estilo: CasaEstilo = null


## Uma casa no estilo novo, com a colisão dela (corpo, muretas, caixa d'água
## e telhado) igual à das casas antigas.
static func _casa_estilizada(base: Vector3, t: Vector3, frente: float, rng: RandomNumberGenerator, op: Dictionary) -> void:
	var n0 := _estilo.caixas.size()
	var t0 := _estilo.telhados.size()
	_embasamento(base, t)
	_estilo.casa(base, t, frente, rng, op)
	for i in range(n0, _estilo.caixas.size()):
		var c: Array = _estilo.caixas[i]
		if c.size() > 3:
			_caixas_sem_andar[obstaculos.caixas.size()] = true
			for pedaco in c[3]:   # D-243: a mureta e o pilarzinho do canto
				_muretas_com_vao.append(pedaco)
		obstaculos.add_caixa(c[0], c[1], float(c[2]) if c.size() > 2 else 0.55)
	for i in range(t0, _estilo.telhados.size()):
		var tl: Array = _estilo.telhados[i]
		obstaculos.add_telhado(tl[0], float(tl[1]), float(tl[2]), float(tl[3]), true, 0.5)


## D-242: uma casa sorteada do Bairro no estilo novo. Fica com o que as casas
## antigas tinham para o jogo: escada por fora (D-121) nas mesmas casas,
## canteiros na frente (D-128), piscina (D-150) e varal na laje.
static func _casa_nova(pai: Node3D, base: Vector3, t: Vector3, andares: int, rng: RandomNumberGenerator, frente_dada := 0.0) -> void:
	# a frente olha para a rua mais perto (na frente das lajes: para as lajes)
	var frente := -1.0 if base.z > 34.0 else 1.0
	if frente_dada != 0.0:
		frente = frente_dada
	var cor: Color = CasaEstilo.PAREDES[rng.randi() % CasaEstilo.PAREDES.size()]
	var com_telhado := rng.randf() < (0.6 if andares == 1 else 0.4) and andares <= 3   # prédio da orla: laje
	if no_morro:
		com_telhado = rng.randf() < 0.3   # D-243: na comunidade quase tudo é laje
	var op := {"andares": andares, "cor": cor, "telhado": com_telhado}
	# D-267: os prédios da orla (Praia, 4 andares ou mais) viram prédio de apartamento
	op["predio"] = andares >= 4 and not no_morro and _ruas == RUAS_PRAIA
	# D-121: escada por fora em 2 de cada 3 casas (a mesma conta de antes).
	if not no_morro and t.y <= 9.6 and int(absf(base.x * 3.1 + base.z * 1.7)) % 3 != 0:
		# D-243: casa com escada de mão é de laje (subir num telhado de telha
		# não serve para nada); a escada encosta na parede +x
		com_telhado = false
		op["telhado"] = false
		var eixo := 2
		var cand := _escada_geometria(base, t, eixo)
		cand["cor"] = cor
		_candidatas_escada.append(cand)
		if eixo == 2:
			op["sem_janela_x"] = true
			op["vao_escada"] = true
	var topo := base + Vector3(0.0, t.y, 0.0)
	var piscina := not com_telhado and t.x >= 6.0 and t.z >= 6.0 and fposmod(base.x * 0.53 + base.z * 0.29, 1.0) < 0.22
	var varal := not com_telhado and rng.randf() < 0.25
	op["piscina"] = piscina
	op["varal"] = varal
	_casa_estilizada(base, t, frente, rng, op)
	# D-128: canteiros dos dois lados da porta (as borboletas vão neles)
	var zc := base.z + frente * (t.z * 0.5 + 0.5)
	var meio := (t.x - 1.6) * 0.5
	if meio > 0.8:
		for sx: float in [-1.0, 1.0]:
			canteiros.append([Vector3(base.x + sx * (0.8 + meio * 0.5), base.y, zc), Vector2(meio - 0.2, 0.55)])
	if piscina:
		_piscina(pai, topo + Vector3(t.x * 0.5 - 1.9, 0.05, -t.z * 0.5 + 1.5), Vector2(2.8, 1.8))
	if varal:
		_varal(pai, topo + Vector3(0.0, 0.05, t.z * 0.2), t.x * 0.7, rng)


## D-242: as casas no estilo novo viram uma malha por bloco do chão (o que está
## fora da tela não é desenhado), com sombra. Um material só.
static func _fechar_estilo(raiz: Node3D) -> void:
	if _estilo == null:
		return
	var mat := CasaEstilo.material()
	var k := 0
	for malha in (_estilo.st as RefCounted).call("commit_blocos"):
		var mi := MeshInstance3D.new()
		mi.name = "CasasEstilo%d" % k if k > 0 else "CasasEstilo"
		mi.mesh = malha
		mi.material_override = mat
		raiz.add_child(mi)
		k += 1
	_estilo = null


## D-181: (x, z) dentro do campo (com folga)?
static func _no_campo(x: float, z: float, fx: float, fz: float) -> bool:
	var meia := CAMPO_TAM * 0.5 + Vector2(4.0 + ARQUIBANCADA.x + 2.0, 4.0)   # + arquibancadas e refletores
	return absf(x - CAMPO_CENTRO.x) < meia.x + fx and absf(z - CAMPO_CENTRO.z) < meia.y + fz


## D-181: campo de várzea: grama, linhas brancas, traves, duas mini
## arquibancadas (7 m × 5 m de altura) nas laterais, 4 refletores e a lojinha.
static func _campo_de_futebol(pai: Node3D) -> void:
	var c := CAMPO_CENTRO
	var w := CAMPO_TAM.x
	var l := CAMPO_TAM.y
	var no := Node3D.new()
	no.name = "Campo"
	pai.add_child(no)
	# grama (um pouco maior que o campo) e terra batida em volta
	# D-188: a terra é uma moldura EM VOLTA da grama (antes era uma caixa
	# inteira por baixo dela, 2 cm abaixo: no celular as duas superfícies quase
	# no mesmo plano "brigavam" e o chão parecia transparente), mais alta que o
	# chão do bairro (4 cm) e com a foto de terra batida
	# D-245 (etapa 4): terra e grama do Campo sem foto, em cor lisa
	var mat_terra := _mat_liso(Color(0.44, 0.34, 0.24), 0.95)
	var larg_t := w + 2.0 * (4.0 + ARQUIBANCADA.x + 3.0)
	var comp_t := l + 8.0
	var gw := w + 3.0
	var gl := l + 3.0
	var y_t := 0.025
	var alt_t := 0.05   # de -0,025 a 0,05 (o chão do bairro fica em 0)
	for faixa_t in [
			[Vector3(c.x, y_t, c.z - (gl + comp_t) * 0.25), Vector3(larg_t, alt_t, (comp_t - gl) * 0.5)],
			[Vector3(c.x, y_t, c.z + (gl + comp_t) * 0.25), Vector3(larg_t, alt_t, (comp_t - gl) * 0.5)],
			[Vector3(c.x - (gw + larg_t) * 0.25, y_t, c.z), Vector3((larg_t - gw) * 0.5, alt_t, gl)],
			[Vector3(c.x + (gw + larg_t) * 0.25, y_t, c.z), Vector3((larg_t - gw) * 0.5, alt_t, gl)]]:
		var tb := _caixa(no, faixa_t[0], faixa_t[1], Color(0.42, 0.33, 0.23), 0.95)
		tb.material_override = mat_terra
		tb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# grama de verdade (foto CC0) em faixas de corte claro/escuro, como campo aparado
	var faixas := 10
	# D-268: um shader só para o gramado (faixas de corte, grão, grama seca e a
	# terra pisada nas áreas e no meio), no lugar das duas cores lisas
	var mat_g := ShaderMaterial.new()
	mat_g.shader = load("res://game/world/shaders/campo_grama.gdshader")
	mat_g.set_shader_parameter("centro", c)
	mat_g.set_shader_parameter("tam", Vector2(w, l))
	mat_g.set_shader_parameter("faixas", float(faixas))
	var mat_g1 := mat_g
	var mat_g2 := mat_g
	for k in faixas:
		var zf := c.z - (l + 3.0) * 0.5 + (l + 3.0) * (k + 0.5) / faixas
		var gr := _caixa(no, Vector3(c.x, 0.0225, zf), Vector3(w + 3.0, 0.095, (l + 3.0) / faixas), Color(0.22, 0.4, 0.15), 0.95)   # D-188: de -2,5 a 7 cm (sem plano comum com o chão)
		gr.material_override = mat_g1 if k % 2 == 0 else mat_g2
		gr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# linhas (12 cm, brancas): contorno, meio, círculo central, áreas, traves
	var lb := 0.15
	var b := Color(0.96, 0.96, 0.93)
	var mat_cal := StandardMaterial3D.new()   # cal branca: não escurece com a sombra
	mat_cal.albedo_color = b
	mat_cal.emission_enabled = true
	mat_cal.emission = Color(0.35, 0.35, 0.33)
	mat_cal.roughness = 1.0
	var y := 0.085   # D-188: 1,5 a 3,5 cm acima da grama (topo em 7 cm)
	var faixa := func(p0: Vector3, p1: Vector3) -> void:
		var d := p1 - p0
		var f := _caixa(no, Vector3((p0.x + p1.x) * 0.5, y, (p0.z + p1.z) * 0.5), Vector3(lb, 0.02, d.length() + lb), b, 0.9)
		f.material_override = mat_cal
		f.rotation.y = atan2(d.x, d.z)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var x0 := c.x - w * 0.5
	var x1 := c.x + w * 0.5
	var z0 := c.z - l * 0.5
	var z1 := c.z + l * 0.5
	faixa.call(Vector3(x0, 0, z0), Vector3(x1, 0, z0))
	faixa.call(Vector3(x0, 0, z1), Vector3(x1, 0, z1))
	faixa.call(Vector3(x0, 0, z0), Vector3(x0, 0, z1))
	faixa.call(Vector3(x1, 0, z0), Vector3(x1, 0, z1))
	faixa.call(Vector3(x0, 0, c.z), Vector3(x1, 0, c.z))
	var raio := 9.0
	for k in 24:
		var a1 := TAU * k / 24.0
		var a2 := TAU * (k + 1) / 24.0
		faixa.call(c + Vector3(cos(a1), 0, sin(a1)) * raio, c + Vector3(cos(a2), 0, sin(a2)) * raio)
	for lado in [-1.0, 1.0]:
		var zg: float = c.z + lado * l * 0.5
		var za: float = zg - lado * 16.0
		faixa.call(Vector3(c.x - 20.0, 0, zg), Vector3(c.x - 20.0, 0, za))
		faixa.call(Vector3(c.x + 20.0, 0, zg), Vector3(c.x + 20.0, 0, za))
		faixa.call(Vector3(c.x - 20.0, 0, za), Vector3(c.x + 20.0, 0, za))
		var zp: float = zg - lado * 5.5
		faixa.call(Vector3(c.x - 9.0, 0, zg), Vector3(c.x - 9.0, 0, zp))
		faixa.call(Vector3(c.x + 9.0, 0, zg), Vector3(c.x + 9.0, 0, zp))
		faixa.call(Vector3(c.x - 9.0, 0, zp), Vector3(c.x + 9.0, 0, zp))
		# trave (6 m × 2,2 m)
		var cor_t := Color(0.96, 0.96, 0.96)
		for px in [-3.0, 3.0]:
			_cilindro(no, Vector3(c.x + px, 0.0, zg), 0.06, 0.06, 2.2, cor_t, 6)
			obstaculos.add_haste(Vector3(c.x + px, 0.0, zg), Vector3(c.x + px, 2.2, zg), 0.08, 0.4)
		_caixa(no, Vector3(c.x, 2.2, zg), Vector3(6.12, 0.12, 0.12), cor_t, 0.5)
		obstaculos.add_caixa(Vector3(c.x, 2.2, zg), Vector3(6.12, 0.12, 0.12))
	# arquibancadas ocupando a lateral toda (esquerda e direita), em degraus
	var degraus := 6
	for lado in [-1.0, 1.0]:
		var xb: float = c.x + lado * (w * 0.5 + 4.0)
		var prof := ARQUIBANCADA.x / degraus
		for k in degraus:
			var alt := ARQUIBANCADA.y * (k + 1) / degraus
			var xk: float = xb + lado * (k * prof + prof * 0.5)
			var cor := Color(0.62, 0.62, 0.6) if k % 2 == 0 else Color(0.56, 0.56, 0.55)
			var bx := _caixa(no, Vector3(xk, alt * 0.5, c.z), Vector3(prof, alt, l), cor, 0.9)
			bx.material_override = Texturas.material("concreto", cor, 1.5)
			obstaculos.add_caixa(Vector3(xk, alt * 0.5, c.z), Vector3(prof, alt, l))
			# assento colorido em cada degrau
			_caixa(no, Vector3(xk - lado * prof * 0.2, alt + 0.05, c.z), Vector3(prof * 0.45, 0.1, l - 0.6), [Color(0.1, 0.4, 0.85), Color(0.95, 0.8, 0.1)][k % 2], 0.6)
		# mureta na frente da arquibancada
		_caixa(no, Vector3(xb - lado * 0.1, 0.6, c.z), Vector3(0.2, 1.2, l), Color(0.85, 0.85, 0.82), 0.9)
		# D-270: escadaria na ponta (do lado das lajes) para subir até o último
		# degrau (o Lucas quer subir na arquibancada para soltar pipa), com
		# patamar lá em cima, corrimão e guarda-corpo atrás do último degrau
		_escadaria_arquibancada(no, xb, lado, c.z + l * 0.5, l, c.z)
	# casas ao fundo (atrás do gol do fundo)
	var rng_c := RandomNumberGenerator.new()
	rng_c.seed = 4242
	for k in 9:
		var xc := -48.0 + k * 12.0
		var tam := Vector3(rng_c.randf_range(7.0, 10.0), rng_c.randi_range(1, 3) * 3.0, rng_c.randf_range(7.0, 9.0))
		var cor_c: Color = CORES_PAREDE[rng_c.randi() % CORES_PAREDE.size()]
		rng_c.randf()
		if _estilo != null:
			# D-243: estilo novo também atrás do gol, de frente para o campo
			_casa_nova(no, Vector3(xc, 0.0, c.z - l * 0.5 - 14.0), tam, int(round(tam.y / 3.0)), rng_c, 1.0)
		else:
			_casa(no, Vector3(xc, 0.0, c.z - l * 0.5 - 14.0), tam, cor_c, false, rng_c)
	# refletores nos 4 cantos (postes de 14 m com a cabeça de luz)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var base := Vector3(c.x + sx * (w * 0.5 + 4.0 + ARQUIBANCADA.x + 1.5), 0.0, c.z + sz * (l * 0.5 - 2.0))
			_cilindro(no, base, 0.3, 0.18, 18.0, Color(0.55, 0.55, 0.55), 8)
			obstaculos.add_haste(base, base + Vector3(0.0, 18.0, 0.0), 0.3, 0.4)
			var cab := _caixa(no, base + Vector3(-sx * 0.4, 18.2, 0.0), Vector3(1.4, 1.1, 3.0), Color(0.2, 0.2, 0.22), 0.6)
			cab.rotation.z = sx * 0.35
			var luz := _caixa(no, base + Vector3(-sx * 0.85, 18.0, 0.0), Vector3(0.1, 0.9, 2.8), Color(1.0, 0.97, 0.85), 0.2)
			var ml := StandardMaterial3D.new()
			ml.albedo_color = Color(1.0, 0.97, 0.85)
			ml.emission_enabled = true
			ml.emission = Color(1.0, 0.95, 0.8)
			ml.emission_energy_multiplier = 2.0
			luz.material_override = ml
			luz.rotation.z = sx * 0.35
			obstaculos.add_bola(base + Vector3(-sx * 0.4, 18.2, 0.0), 1.4, 0.3)
	# D-269: a lojinha de lona no meio do campo saiu (a Loja de Pipa fica
	# entre o campo e a rua da frente: loja_pipa.gd)


## D-118: sólidos para andar. Casas, telhados, postes e troncos vêm das mesmas
## formas que seguram as linhas; as lajes dos pipeiros são refeitas aqui com o
## piso no lugar certo, a mureta com a passagem da escada e a escada (rampa).
static func _montar_solidos(praia: bool) -> MundoSolido:
	var m := MundoSolido.new()
	# D-202: o Lucas ficou preso numa rua por paredes invisíveis: o limite de
	# andar (D-179, 120 m de largura) cortava as ruas no meio. Agora vai até
	# onde o bairro tem casas e ruas (o mesmo retângulo das casas).
	if praia:
		# D-160: areia até a beira do mar; atrás, até as últimas casas.
		# D-359: o Lucas pediu para entrar na água: até MAR_ENTRA m mar adentro,
		# afundando devagar (o fundo desce até a cintura)
		m.limites = Rect2(-105.0, MAR_BEIRA - MAR_ENTRA, 210.0, 75.0 - (MAR_BEIRA - MAR_ENTRA))
		m.piso = fundo_do_mar
		m.com_mar = true
	elif no_campo:
		m.limites = Rect2(-105.0, CAMPO_CENTRO.z - CAMPO_TAM.y * 0.5 - 6.0, 210.0, 70.0 - (CAMPO_CENTRO.z - CAMPO_TAM.y * 0.5 - 6.0))   # D-181: até o fundo do campo
	elif no_morro:
		m.limites = Rect2(-105.0, MORRO_PLATO.position.y + 2.0, 210.0, 75.0 - MORRO_PLATO.position.y - 2.0)   # D-150: não cai do morro
		# D-151: e desce o morro pelo asfalto
		m.piso = piso_morro
		m.ajustar = ajustar_morro
		m.fundo = MORRO_MAR - 10.0
	else:
		# D-232: o Bairro tinha ficado com o limite pequeno de D-179 (120 × 95 m,
		# cortando as ruas): D-202 tinha aumentado os outros mapas e este ficou
		# de fora. Agora vai até as últimas casas e ruas (215 × 197 m).
		m.limites = Rect2(-105.0, -122.0, 215.0, 197.0)
	for k in obstaculos.caixas.size():
		if _caixas_das_lajes.has(k) or _caixas_sem_andar.has(k):
			continue
		var c: Array = obstaculos.caixas[k]
		var mn: Vector3 = c[0]
		var mx: Vector3 = c[1]
		m.add_caixa((mn + mx) * 0.5, mx - mn)
	for t in obstaculos.telhados:
		var tt: Array = t
		var tmn: Vector3 = tt[0]
		var tmx: Vector3 = tt[1]
		var ao_x: bool = tt[2]
		var alt: float = tt[3]
		var vao := float(tt[4]) * 2.0
		var comp := (tmx.x - tmn.x) if ao_x else (tmx.z - tmn.z)
		m.add_telhado(Vector3((tmn.x + tmx.x) * 0.5, tmn.y, (tmn.z + tmx.z) * 0.5), vao, alt, comp, ao_x)
	for hh in obstaculos.hastes:
		var a: Vector3 = hh[0]
		var b: Vector3 = hh[1]
		var r: float = hh[2]
		if b.y - a.y > 1.0:
			m.add_cilindro(a, r, b.y - a.y)
	for mv in _muretas_com_vao:
		m.add_caixa(mv[0], mv[1])
	for rp in _rampas_extra:   # D-270
		m.add_rampa(rp[0], rp[1], int(rp[2]), float(rp[3]), float(rp[4]))
	for es in _escadas_casas:
		var d: Dictionary = es
		# D-243: escada de mão: o alto (h) no começo do eixo, na parede
		var bb: Vector3 = d["base"]
		# (eixo 2 = encostada na parede +x: a rampa corre ao longo de x)
		m.add_rampa(d["rampa_mn"], d["rampa_mx"], 0 if int(d["eixo"]) == 2 else 2, bb.y + float(d["rampa_y0"]), bb.y, bb.y + float(d["h"]))
		for cx in d["caixas"]:
			m.add_caixa(cx[0], cx[1])
	var hl := ALTURA_LAJE
	var e: Dictionary = ESCADA
	for base in _escadas:
		var bs: Vector3 = base
		m.add_caixa(bs + Vector3(0.0, hl * 0.5, 0.0), Vector3(8.2, hl, 8.2))           # corpo + piso (alto = 6 m)
		m.add_caixa(bs + Vector3(0.0, hl + 0.45, 4.0), Vector3(8.2, 0.9, 0.2))          # mureta de trás
		var frente_alta := 0.25 if bs == (LAJES[0] as Vector3) else 0.9
		m.add_caixa(bs + Vector3(0.0, hl + frente_alta * 0.5, -4.0), Vector3(8.2, frente_alta, 0.2))
		m.add_caixa(bs + Vector3(-4.0, hl + 0.45, 0.0), Vector3(0.2, 0.9, 8.2))         # mureta da esquerda
		# direita: com a passagem para a escada (z de 2,6 a 4,1)
		m.add_caixa(bs + Vector3(4.0, hl + 0.45, -0.75), Vector3(0.2, 0.9, 6.7))
		m.add_caixa(bs + Vector3(-2.8, hl + 0.6, 2.8), Vector3(1.3, 1.2, 1.3))          # caixa d'água
		m.add_cilindro(bs + Vector3(-3.3, hl, -0.5), 0.32, 0.9)                         # bombona
		# D-243: escada de mão: rampa íngreme (78°, D-246) do alto da laje (x_topo,
		# na passagem da mureta) até o chão (x_pe); sem patamar nem corrimão
		var xt: float = float(e["x_topo"])
		# a rampa começa dentro da laje (plana, no alto) e desce íngreme depois
		# do degrau do alto; o pilarzinho fecha o canto de trás da passagem
		var xa := xt - ESCADA_DENTRO
		m.add_rampa(bs + Vector3(xa, 0.0, float(e["z0"]) - 0.1), bs + Vector3(float(e["x_pe"]), 0.0, float(e["z1"]) + 0.1), 0,
			bs.y + (float(e["x_pe"]) - xa) * ESCADA_MAO_INCL, bs.y, bs.y + hl)
		m.add_caixa(bs + Vector3(4.0, hl + 0.45, 3.7), Vector3(0.2, 0.9, 0.4))
	return m


## D-118: escada de cada laje de pipeiro, por fora, no lado direito (+x).
## D-243: escada de mão (como a da foto do Lucas) no lugar da de concreto:
## encostada na parede +x, de frente para a passagem da mureta (z de 2,6 a
## 3,9); sobe para −x. Pé em x_pe, topo na parede (x_topo).
const ESCADA_MAO_INCL := 4.7    ## subida por metro (78°: escada de mão encostada na parede, como no Manda Busca; D-246, era 1,88 = 62°)
## Em cima, um degrau de 35 cm na altura da laje (o corpo tem 30 cm de raio:
## sem ele o pé não alcança o piso ao lado da parede).
const ESCADA_MAO_TOPO := 0.35
## A passagem da mureta fica de z 2,6 a 3,5 (um pilarzinho fecha o canto de
## trás: correndo na diagonal o boneco para no canto, não desce sem querer).
const ESCADA := {"z0": 2.65, "z1": 3.45, "x_topo": 4.1, "x_pe": 4.1 + ESCADA_MAO_TOPO + 6.0 / ESCADA_MAO_INCL}
const ESCADA_DENTRO := 0.45   ## m da rampa dentro da laje (plana, no alto dela)


static func _escada(base: Vector3, _cor: Color) -> void:
	var e := ESCADA
	var zc := (float(e["z0"]) + float(e["z1"])) * 0.5
	_escada_mao(_det, base + Vector3(float(e["x_pe"]), 0.0, zc), base + Vector3(float(e["x_topo"]) + 0.06, ALTURA_LAJE, zc))


## D-243: escada de mão de madeira: dois banzos e degraus redondos a cada
## 28 cm de altura (o pé do boneco pisa neles, pessoa.gd); os banzos passam
## 90 cm do alto, para segurar ao subir. ~200 triângulos (a de concreto tinha
## ~900 e o corrimão).
const COR_ESCADA_MAO := Color(0.34, 0.25, 0.17)
const DEGRAU_MAO := 0.28
static func _escada_mao(st, pe: Vector3, topo: Vector3, largura := 0.5) -> void:
	var sobe := topo - pe
	var horiz := Vector3(sobe.x, 0.0, sobe.z).normalized()
	var lado := horiz.cross(Vector3.UP).normalized() * largura * 0.5
	var dir := sobe.normalized()
	var alem := topo + dir * (0.9 / maxf(dir.y, 0.3))
	for sx: float in [-1.0, 1.0]:
		_st_tubo(st, pe + lado * sx, alem + lado * sx, 0.032, COR_ESCADA_MAO, 6)
	var n := int(floor(sobe.y / DEGRAU_MAO))
	for k in range(1, n + 1):
		var p := pe + sobe * (float(k) * DEGRAU_MAO / sobe.y)
		_st_tubo(st, p - lado, p + lado, 0.02, COR_ESCADA_MAO.darkened(0.12), 5)
	# pés de borracha no chão
	for sx: float in [-1.0, 1.0]:
		_st_caixa(st, pe + lado * sx + Vector3(0.0, 0.02, 0.0), Vector3(0.09, 0.04, 0.09), Color(0.1, 0.1, 0.1))


## D-121: escada por fora de uma casa. D-243: escada de mão, de frente para
## a parede (sobe em direção a ela, 78°: D-246), sem patamar nem corrimão.
## eixo 2: na parede +x, no canto +z (onde a mureta tem a passagem), subindo
## para −x; eixo 0: na parede +z (beiral), subindo para −z.
static func _escada_geometria(base: Vector3, t: Vector3, eixo: int) -> Dictionary:
	var h := t.y
	var run := h / ESCADA_MAO_INCL
	var d := {"h": h, "eixo": eixo, "base": base, "tam": t, "caixas": []}
	if eixo == 2:
		var xt := base.x + t.x * 0.5 + 0.15   # a parede (com a folga da colisão)
		var zc := base.z + t.z * 0.5 - 0.875   # meio da passagem da mureta (CasaEstilo)
		var xr := xt + ESCADA_MAO_TOPO          # onde começa a parte íngreme
		# rampa: começa dentro da laje (plana no alto, "teto" = h) e desce
		# íngreme depois do degrau do alto até o chão
		d["rampa_mn"] = Vector3(xt - ESCADA_DENTRO, 0.0, zc - 0.4)
		d["rampa_mx"] = Vector3(xr + run, 0.0, zc + 0.4)
		d["rampa_y0"] = (run + ESCADA_MAO_TOPO + ESCADA_DENTRO) * ESCADA_MAO_INCL
		d["ret"] = Rect2(xt - 0.05, zc - 0.7, run + ESCADA_MAO_TOPO + 1.4, 1.4)
		d["pe"] = Vector3(xr + run + 0.6, 0.0, zc)
		d["subir"] = Vector2(-1.0, 0.0)
		d["entrar"] = Vector2(-1.0, 0.0)
		d["borda"] = xt - 0.15
		d["desenho"] = [Vector3(xr + run, 0.0, zc), Vector3(xt - 0.09, h, zc)]
	else:
		var zt := base.z + t.z * 0.5 + 0.45   # beira do beiral
		var xc := base.x + t.x * 0.5 - 0.9
		var zr := zt + ESCADA_MAO_TOPO
		d["rampa_mn"] = Vector3(xc - 0.4, 0.0, zt - ESCADA_DENTRO)
		d["rampa_mx"] = Vector3(xc + 0.4, 0.0, zr + run)
		d["rampa_y0"] = (run + ESCADA_MAO_TOPO + ESCADA_DENTRO) * ESCADA_MAO_INCL
		d["ret"] = Rect2(xc - 0.7, zt - 0.05, 1.4, run + ESCADA_MAO_TOPO + 1.4)
		d["pe"] = Vector3(xc, 0.0, zr + run + 0.6)
		d["subir"] = Vector2(0.0, -1.0)
		d["entrar"] = Vector2(0.0, -1.0)
		d["borda"] = zt - 0.45
		d["desenho"] = [Vector3(xc, 0.0, zr + run), Vector3(xc, h, zt - 0.3)]
	return d


## D-121: confere as escadas candidatas (não pegam rua, laje de pipeiro,
## casa vizinha, poste, árvore nem outra escada) e desenha as que ficam.
static func _escadas_das_casas(lajes: int) -> void:
	var aceitas: Array = []
	for c in _candidatas_escada:
		var d: Dictionary = c
		var ret: Rect2 = d["ret"]
		var mn := ret.position
		var mx := ret.end
		var lim := Rect2(-108.0, -123.0, 221.0, 196.0) if _ruas != RUAS_PRAIA else Rect2(-108.0, -38.0, 221.0, 116.0)
		var ok := lim.encloses(ret)
		for r in _ruas:
			var rr: Vector4 = r
			# D-127: longe da calçada (por onde andam os pedestres)
			if mx.x > rr.x - 2.3 and mn.x < rr.y + 2.3 and mx.y > rr.z - 2.3 and mn.y < rr.w + 2.3:
				ok = false
		for k in mini(lajes, LAJES.size()):
			var l: Vector3 = LAJES[k]
			if mx.x > l.x - 6.5 and mn.x < l.x + 6.5 and mx.y > l.z - 6.5 and mn.y < l.z + 6.5:
				ok = false
		for outra in aceitas:
			if (outra as Rect2).intersects(ret):
				ok = false
		var b: Vector3 = d["base"]
		var t: Vector3 = d["tam"]
		if ok:
			for cx in obstaculos.caixas:
				var cmn: Vector3 = cx[0]
				var cmx: Vector3 = cx[1]
				if cmx.y < 0.3:
					continue
				# a própria casa (e o que está em cima dela) não conta
				if cmn.x >= b.x - t.x * 0.5 - 0.6 and cmx.x <= b.x + t.x * 0.5 + 0.6 and cmn.z >= b.z - t.z * 0.5 - 0.6 and cmx.z <= b.z + t.z * 0.5 + 0.6:
					continue
				if cmx.x > mn.x and cmn.x < mx.x and cmx.z > mn.y and cmn.z < mx.y:
					ok = false
					break
		if ok:
			for tl in obstaculos.telhados:
				var tmn: Vector3 = tl[0]
				var tmx: Vector3 = tl[1]
				if tmn.x >= b.x - t.x * 0.5 - 0.6 and tmx.x <= b.x + t.x * 0.5 + 0.6 and tmn.z >= b.z - t.z * 0.5 - 0.6 and tmx.z <= b.z + t.z * 0.5 + 0.6:
					continue
				if tmx.x > mn.x and tmn.x < mx.x and tmx.z > mn.y and tmn.z < mx.y:
					ok = false
					break
		if ok:
			for hh in obstaculos.hastes:
				var ha: Vector3 = hh[0]
				var hr: float = float(hh[2]) + 0.35
				if ha.x + hr > mn.x and ha.x - hr < mx.x and ha.z + hr > mn.y and ha.z - hr < mx.y:
					ok = false
					break
		if not ok:
			continue
		aceitas.append(ret)
		_escadas_casas.append(d)
		_escada_casa(d)


static func _escada_casa(d: Dictionary) -> void:
	var dz: Array = d["desenho"]
	var b: Vector3 = d["base"]
	_escada_mao(_det, (dz[0] as Vector3) + Vector3(0.0, b.y, 0.0), (dz[1] as Vector3) + Vector3(0.0, b.y, 0.0))


## D-128: bairro mais arborizado — árvores em quintais e terrenos vazios,
## longe de ruas, calçadas, casas, lajes de pipeiro e escadas. Sorteio
## próprio (o resto do bairro sai igual).
static func _mais_arvores(pai: Node3D, praia: bool, lajes: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var quero := 22 if qualidade == "leve" else (44 if qualidade == "alto" else 70)   # D-138: mais árvores; D-255: mais ainda (eram 36 e 55)
	if no_morro:
		quero = quero / 3   # D-151: na comunidade quase não sobra lugar para árvore
	if celular:
		quero = mini(quero, 40)   # D-255: era 32
	var feitas := 0
	for tent in 500:
		if feitas >= quero:
			break
		var p := Vector3(rng.randf_range(-100.0, 108.0), 0.0, rng.randf_range(-14.0, 70.0) if praia else rng.randf_range(-118.0, 68.0))
		var ok := not (no_morro and p.z < MORRO_PLATO.position.y + 3.0)
		if no_campo and _no_campo(p.x, p.z, 4.0, 4.0):
			ok = false   # D-181: árvore não nasce no campo
		for r in _ruas:
			var rr: Vector4 = r
			if p.x > rr.x - 4.0 and p.x < rr.y + 4.0 and p.z > rr.z - 4.0 and p.z < rr.w + 4.0:
				ok = false
				break
		if not ok:
			continue
		for l in LAJES.slice(0, mini(lajes, LAJES.size())):
			var lv: Vector3 = l
			if absf(p.x - lv.x) < 9.0 and absf(p.z - lv.z) < 10.0:
				ok = false
				break
		if not ok:
			continue
		for c in obstaculos.caixas:
			var mn: Vector3 = c[0]
			var mx: Vector3 = c[1]
			if p.x > mn.x - 2.6 and p.x < mx.x + 2.6 and p.z > mn.z - 2.6 and p.z < mx.z + 2.6:
				ok = false
				break
		if not ok:
			continue
		for e in _candidatas_escada:
			if (e["ret"] as Rect2).grow(2.5).has_point(Vector2(p.x, p.z)):
				ok = false
				break
		for cv in canteiros:
			if (cv[0] as Vector3).distance_to(p) < 2.0:
				ok = false
				break
		if not ok:
			continue
		p.y = chao_y(p.x, p.z)
		if rng.randf() < 0.25:
			_coqueiro(pai, p, rng)
		else:
			_arvore(pai, p, rng)
		feitas += 1


## D-137: o lote (centro x,z, tamanho lx × lz, mais a folga) não toca em nada
## que já está no chão (casas, lajes, muros).
static func _lote_livre(x: float, z: float, lx: float, lz: float, folga: float) -> bool:
	var a := Rect2(x - lx * 0.5 - folga, z - lz * 0.5 - folga, lx + folga * 2.0, lz + folga * 2.0)
	for r: Rect2 in _reservas:   # D-272: a calçada da frente das lojinhas
		if a.intersects(r):
			return false
	for c in obstaculos.caixas:
		var mn: Vector3 = c[0]
		var mx: Vector3 = c[1]
		if mn.y > 1.0:
			continue
		if a.intersects(Rect2(mn.x, mn.z, mx.x - mn.x, mx.z - mn.z)):
			return false
	return true


## Centro (no espaço da cena, sem escala) de tudo que é desenhado nela.
static func _meio_do_desenho(no: Node3D) -> Vector3:
	var caixa := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != no:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var bb := t * m.mesh.get_aabb()
		caixa = bb if primeiro else caixa.merge(bb)
		primeiro = false
	return caixa.get_center() if not primeiro else Vector3.ZERO


static func _perto_de_laje(x: float, z: float, lajes: int) -> bool:
	for k in mini(lajes, LAJES.size()):
		var l: Vector3 = LAJES[k]
		if absf(x - l.x) < 10.0 and absf(z - l.z) < 11.0:
			return true
	return false


static func _na_rua(x: float, z: float, largura: float, fundo: float) -> bool:
	for r in _ruas:
		var rr: Vector4 = r
		if x + largura * 0.5 > rr.x - 2.0 and x - largura * 0.5 < rr.y + 2.0 and z + fundo * 0.5 > rr.z - 2.0 and z - fundo * 0.5 < rr.w + 2.0:
			return true
	# D-152: no morro, o começo do asfalto que desce (dentro da comunidade)
	if no_morro and z < MORRO_PLATO.position.y + 30.0 and x < MORRO_PLATO.position.x + 40.0:
		if float(estrada_perto(x, z)[0]) < ESTRADA_LARGURA * 0.5 + maxf(largura, fundo) * 0.5 + 1.5:
			return true
	return false


static func _material_parede(cor: Color, tijolo: bool) -> ShaderMaterial:
	var chave := "%s|%s" % [cor.to_html(), tijolo]
	if _mats.has(chave):
		return _mats[chave]
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/parede.gdshader")
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("tijolo", 1.0 if tijolo else 0.0)
	m.set_shader_parameter("semente", float(_mats.size()) * 1.7)
	m.set_shader_parameter("janelas", 0.0)   # D-069: janelas 3D (fachada)
	# D-149: barrado pintado embaixo (comum no bairro) em parte das casas, e a
	# cor da casa um pouco mais "de tinta" (menos chapada)
	var h := fposmod(cor.r * 13.1 + cor.g * 7.3 + cor.b * 3.7, 1.0)
	if not tijolo and h > 0.45:
		var barra := cor.darkened(0.4) if h < 0.75 else Color(0.85, 0.84, 0.8)
		m.set_shader_parameter("barra", 1.0)
		m.set_shader_parameter("barra_cor", barra)
	Texturas.aplicar(m, ["reboco", "tijolo", "concreto"])
	_mats[chave] = m
	return m


static func _casa(pai: Node3D, base: Vector3, tamanho: Vector3, cor: Color, tijolo: bool, rng: RandomNumberGenerator) -> void:
	_embasamento(base, tamanho)
	var corpo := _caixa(pai, base + Vector3(0.0, tamanho.y * 0.5, 0.0), tamanho, cor, 0.9)
	obstaculos.add_caixa(base + Vector3(0.0, tamanho.y * 0.5, 0.0), tamanho + Vector3(0.3, 0.0, 0.3), 0.55)
	corpo.material_override = _material_parede(cor, tijolo)
	# D-068: porta de enrolar (comércio) e plantas na frente de algumas casas
	var frente := 1.0 if rng.randf() < 0.5 else -1.0
	var comercio := rng.randf() < 0.3
	var com_telhado := tamanho.y < 7.0 and rng.randf() < 0.45
	_fachada(base, tamanho, tijolo, frente, comercio, not com_telhado, rng)
	# D-128: canteiros de flores na frente (dos dois lados da porta), sem sortear
	if not comercio:
		var zc := base.z + frente * (tamanho.z * 0.5 + 0.5)
		var meio := (tamanho.x - 1.6) * 0.5
		if meio > 0.8:
			for sx in [-1.0, 1.0]:
				canteiros.append([Vector3(base.x + sx * (0.8 + meio * 0.5), base.y, zc), Vector2(meio - 0.2, 0.55)])
	if comercio:
		Modelos.por_variante(pai, "rollershutter_door", "rollershutter_door" if rng.randf() < 0.6 else "rollershutter_door_graffiti",
			base + Vector3(rng.randf_range(-0.25, 0.25) * tamanho.x, 0.0, frente * tamanho.z * 0.5 - frente * 0.05),
			0.0 if frente > 0.0 else PI, Vector3(1.6, 1.15, 1.0))
	if rng.randf() < 0.45:
		var esc := rng.randf_range(4.0, 6.5)
		Modelos.por_variante(pai, "shrub_03", "shrub_03_" + "abcd"[rng.randi() % 4],
			base + Vector3(tamanho.x * 0.5 - 0.6, 0.0, frente * (tamanho.z * 0.5 + 0.7)), rng.randf() * TAU, Vector3(esc * 1.3, esc, esc * 1.3))
	if rng.randf() < 0.3:
		Modelos.por_variante(pai, "fern_02", "fern_02_" + "abcd"[rng.randi() % 4],
			base + Vector3(-tamanho.x * 0.5 + 0.8, 0.0, frente * (tamanho.z * 0.5 + 0.8)), rng.randf() * TAU, Vector3.ONE * 1.6)
	var topo := base + Vector3(0.0, tamanho.y, 0.0)
	# D-121: escada por fora, no lado +x, em 2 de cada 3 casas de até 3 andares
	# (sem sortear: o resto do bairro sai igual). Conferida no fim (rua, vizinhas).
	var esc_cand := {}
	if not no_morro and tamanho.y <= 9.6 and int(absf(base.x * 3.1 + base.z * 1.7)) % 3 != 0:
		# telhado com cumeeira ao longo de x: a escada chega pelo beiral (+z)
		var pelo_z := com_telhado and tamanho.x >= tamanho.z
		esc_cand = _escada_geometria(base, tamanho, 0 if pelo_z else 2)
		esc_cand["cor"] = cor
		_candidatas_escada.append(esc_cand)
	# D-065: parte das casas com telhado de telha de barro (menos "caixote")
	if com_telhado:
		_telhado(pai, topo, tamanho, rng)
		return
	# mureta da laje em algumas casas
	if rng.randf() < 0.5:
		var mc := cor.darkened(0.08)
		for lado in [Vector3(0.0, 0.0, tamanho.z * 0.5), Vector3(0.0, 0.0, -tamanho.z * 0.5)]:
			_caixa(pai, topo + Vector3(0.0, 0.4, 0.0) + lado, Vector3(tamanho.x, 0.8, 0.12), mc, 0.9)
			obstaculos.add_caixa(topo + Vector3(0.0, 0.4, 0.0) + lado, Vector3(tamanho.x + 0.2, 0.8, 0.4), 0.5)
		for lado in [Vector3(tamanho.x * 0.5, 0.0, 0.0), Vector3(-tamanho.x * 0.5, 0.0, 0.0)]:
			if lado.x > 0.0 and not esc_cand.is_empty() and int(esc_cand["eixo"]) == 2:
				# D-121: com a passagem da escada no canto (a linha da pipa
				# continua batendo na mureta inteira, como antes)
				var comp := tamanho.z - 1.2
				var cz := -tamanho.z * 0.5 + comp * 0.5
				_caixa(pai, topo + Vector3(0.0, 0.4, cz) + lado, Vector3(0.12, 0.8, comp), mc, 0.9)
				_caixas_sem_andar[obstaculos.caixas.size()] = true
				obstaculos.add_caixa(topo + Vector3(0.0, 0.4, 0.0) + lado, Vector3(0.4, 0.8, tamanho.z + 0.2), 0.5)
				_muretas_com_vao.append([topo + Vector3(0.0, 0.4, cz) + lado, Vector3(0.4, 0.8, comp + 0.1)])
				continue
			_caixa(pai, topo + Vector3(0.0, 0.4, 0.0) + lado, Vector3(0.12, 0.8, tamanho.z), mc, 0.9)
			obstaculos.add_caixa(topo + Vector3(0.0, 0.4, 0.0) + lado, Vector3(0.4, 0.8, tamanho.z + 0.2), 0.5)
	# ferragem saindo da laje (casa "em obra"), comum no bairro
	if tijolo and rng.randf() < 0.5:
		for k in 4:
			var px := (-0.5 if k % 2 == 0 else 0.5) * (tamanho.x - 0.4)
			var pz := (-0.5 if k < 2 else 0.5) * (tamanho.z - 0.4)
			_caixa(pai, topo + Vector3(px, 0.5, pz), Vector3(0.04, 1.0, 0.04), Color(0.35, 0.2, 0.15), 0.6)
	# D-150: piscina em parte das lajes das casas (sem sortear: o resto sai igual)
	if tamanho.x >= 6.0 and tamanho.z >= 6.0 and fposmod(base.x * 0.53 + base.z * 0.29, 1.0) < 0.22:
		_piscina(pai, topo + Vector3(tamanho.x * 0.5 - 1.9, 0.0, -tamanho.z * 0.5 + 1.5), Vector2(2.8, 1.8))
	if rng.randf() < 0.5:
		_caixa_dagua(pai, topo + Vector3(rng.randf_range(-1.5, 1.5), 0.0, rng.randf_range(-2.0, 2.0)))
	if rng.randf() < 0.3:
		_antena(pai, topo + Vector3(-tamanho.x * 0.3, 0.0, 0.0))
	elif qualidade != "leve" and rng.randf() < 0.3:
		_parabolica(pai, topo + Vector3(tamanho.x * 0.3, 0.0, rng.randf_range(-1.0, 1.0)), rng)
	if rng.randf() < 0.25:
		_varal(pai, topo + Vector3(0.0, 0.0, tamanho.z * 0.2), tamanho.x * 0.7, rng)


static var _mat_telha: ShaderMaterial


static func _telhado(pai: Node3D, topo: Vector3, tamanho: Vector3, rng: RandomNumberGenerator) -> void:
	if _mat_telha == null:
		_mat_telha = ShaderMaterial.new()
		_mat_telha.shader = load("res://game/world/shaders/telha.gdshader")
		Texturas.aplicar(_mat_telha, ["telha"])
	var m := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	var ao_longo_x := tamanho.x >= tamanho.z
	var vao := tamanho.z if ao_longo_x else tamanho.x
	var comp := tamanho.x if ao_longo_x else tamanho.z
	prisma.size = Vector3(vao + 0.6, vao * rng.randf_range(0.28, 0.4), comp + 0.6)
	m.mesh = prisma
	m.material_override = _mat_telha
	m.position = topo + Vector3(0.0, prisma.size.y * 0.5, 0.0)
	# telhado de duas águas de verdade: a linha escorrega pelas águas
	obstaculos.add_telhado(topo, vao + 0.6, prisma.size.y, comp + 0.6, ao_longo_x, 0.5)
	if ao_longo_x:
		m.rotation.y = PI * 0.5
	pai.add_child(m)


## D-262: um só material para todos os pisos de cerâmica das lajes antigas.
static var _mat_piso_laje: ShaderMaterial = null
static func material_piso_laje() -> ShaderMaterial:
	if _mat_piso_laje == null:
		_mat_piso_laje = ShaderMaterial.new()
		_mat_piso_laje.shader = load("res://game/world/shaders/piso_ceramica.gdshader")
		Texturas.aplicar(_mat_piso_laje, ["concreto"])
	return _mat_piso_laje


static func _laje(pai: Node3D, base: Vector3, cor_parede: Color, rng: RandomNumberGenerator, sua := false) -> void:
	var h := ALTURA_LAJE
	_embasamento(base, Vector3(8.0, h, 8.0))
	var corpo := _caixa(pai, base + Vector3(0.0, h * 0.5 - 0.1, 0.0), Vector3(8.0, h - 0.2, 8.0), cor_parede, 0.9)
	obstaculos.add_caixa(base + Vector3(0.0, h * 0.5 - 0.05, 0.0), Vector3(8.2, h - 0.1, 8.2), 0.55)
	corpo.material_override = _material_parede(cor_parede, false)
	_fachada(base, Vector3(8.0, h - 0.2, 8.0), false, -1.0, false, false, rng)
	# Piso de cerâmica avermelhada, pouco rugosa (brilho do sol baixo).
	# Piso de cerâmica com verniz leve: brilha com o sol, sem ofuscar (D-063).
	var piso := _caixa(pai, base + Vector3(0.0, h - 0.05, 0.0), Vector3(8.2, 0.1, 8.2), Color(0.62, 0.27, 0.18), 0.32)
	# D-262: cerâmica em placas de 45 cm com rejunte (a foto do D-080 era um
	# piso xadrez, que parecia tabuleiro de jogo)
	piso.material_override = material_piso_laje()
	# Mureta. Na SUA laje a da frente (para onde a pipa vai) é baixinha, para
	# não tapar a pipa quando você afunda (D-060).
	for lado in [Vector3(0, 0, 4.0), Vector3(0, 0, -4.0)]:
		var alta := 0.25 if (sua and lado.z < 0.0) else 0.9
		var mu := _caixa(pai, base + Vector3(0.0, h + alta * 0.5, 0.0) + lado, Vector3(8.2, alta, 0.15), cor_parede.darkened(0.1), 0.9)
		mu.material_override = _material_parede(cor_parede.darkened(0.1), false)   # D-080: reboco
		# (obstáculo mais grosso que o muro: a linha não "pula" entre dois pontos)
		obstaculos.add_caixa(base + Vector3(0.0, h + alta * 0.5, 0.0) + lado, Vector3(8.4, alta, 0.4), 0.5)
	for lado in [Vector3(4.0, 0, 0), Vector3(-4.0, 0, 0)]:
		# D-118: a da direita tem a passagem para a escada (z de 2,6 a 4,1)
		var direita: bool = lado.x > 0.0
		var comp := 6.7 if direita else 8.2
		var dz := -0.75 if direita else 0.0
		var mu2 := _caixa(pai, base + Vector3(0.0, h + 0.45, dz) + lado, Vector3(0.15, 0.9, comp), cor_parede.darkened(0.1), 0.9)
		mu2.material_override = _material_parede(cor_parede.darkened(0.1), false)
		obstaculos.add_caixa(base + Vector3(0.0, h + 0.45, 0.0) + lado, Vector3(0.4, 0.9, 8.4), 0.5)
	# D-243: pilarzinho no canto de trás da passagem da escada de mão
	var pil := _caixa(pai, base + Vector3(4.0, h + 0.45, 3.7), Vector3(0.15, 0.9, 0.4), cor_parede.darkened(0.1), 0.9)
	pil.material_override = _material_parede(cor_parede.darkened(0.1), false)
	_escada(base, cor_parede)
	_escadas.append(base)
	_caixa_dagua(pai, base + Vector3(-2.8, h, 2.8))
	# D-150: piscina (de fibra) em parte das lajes de pipeiro (sem sortear)
	if not sua and fposmod(base.x * 0.37 + base.z * 0.71, 1.0) < 0.45:
		_piscina(pai, base + Vector3(-1.0, h, -2.6), Vector2(2.6, 1.6))
	# D-068: coisas de laje — cadeira de plástico, engradado, bombona, vasos
	# D-150: as cadeiras ficam guardadas (dá para sentar nelas)
	var g1 := PI + rng.randf_range(-0.5, 0.5)
	if Modelos.por(pai, "plastic_monobloc_chair_01", base + Vector3(2.6, h, 2.6), g1) != null:
		cadeiras.append([base + Vector3(2.6, h, 2.6), g1])
	var g2 := PI + rng.randf_range(-0.6, 0.6)
	if Modelos.por(pai, "plastic_monobloc_chair_01", base + Vector3(1.6, h, 3.1), g2) != null:
		cadeiras.append([base + Vector3(1.6, h, 3.1), g2])
	# D-152: no celular, os enfeites da laje (engradado, barril, vasos) só na
	# sua (o sorteio é o mesmo: o resto do bairro sai igual)
	var enfeites := not (celular and not sua)
	var g_eng := rng.randf() * TAU
	if Modelos.existe("plastic_crate_02"):
		var g_eng2 := rng.randf() * TAU
		if enfeites:
			Modelos.por(pai, "plastic_crate_02", base + Vector3(3.3, h, 0.8), g_eng)
			Modelos.por(pai, "plastic_crate_02", base + Vector3(3.3, h + 0.25, 0.8), g_eng2)
	if enfeites:
		Modelos.por(pai, "Barrel_02", base + Vector3(-3.3, h, -0.5), 0.0)
		Modelos.por(pai, "potted_plant_04", base + Vector3(-3.5, h, -3.4), 0.0, 2.2)
		Modelos.por(pai, "planter_pot_clay", base + Vector3(3.5, h, -3.4), 0.0, 2.0)
	if rng.randf() < 0.6:
		_varal(pai, base + Vector3(0.0, h, 3.65), 5.0, rng)   # D-150: mais para trás (sentado na cadeira, a roupa não fica na cara)


static func _mat_simples(cor: Color, rugosidade: float) -> StandardMaterial3D:
	var chave := "simples|%s|%.2f" % [cor.to_html(), rugosidade]
	if not _mats.has(chave):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		mat.roughness = rugosidade
		_mats[chave] = mat
	return _mats[chave]


static func _caixa(pai: Node3D, centro: Vector3, tamanho: Vector3, cor: Color, rugosidade: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tamanho
	m.mesh = malha
	m.material_override = _mat_simples(cor, rugosidade)   # D-152: o mesmo material para a mesma cor (as peças se juntam)
	m.position = centro
	pai.add_child(m)
	return m


static func _cilindro(pai: Node3D, base: Vector3, raio_baixo: float, raio_topo: float, altura: float, cor: Color, lados := 10) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var malha := CylinderMesh.new()
	malha.top_radius = raio_topo
	malha.bottom_radius = raio_baixo
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	m.mesh = malha
	m.material_override = _mat_simples(cor, 0.8)
	m.position = base + Vector3(0.0, altura * 0.5, 0.0)
	pai.add_child(m)
	return m


## D-101: antena parabólica (prato inclinado num pé).
static func _parabolica(pai: Node3D, base: Vector3, rng: RandomNumberGenerator) -> void:
	_cilindro(pai, base, 0.03, 0.03, 0.9, Color(0.3, 0.3, 0.32), 6)
	var prato := _cilindro(pai, base + Vector3(0.0, 0.85, 0.0), 0.32, 0.4, 0.06, Color(0.82, 0.82, 0.8), 14)
	prato.rotation = Vector3(0.9, rng.randf() * TAU, 0.0)
	prato.position = base + Vector3(0.0, 1.0, 0.0)


static func _caixa_dagua(pai: Node3D, base: Vector3) -> void:
	obstaculos.add_caixa(base + Vector3(0.0, 0.57, 0.0), Vector3(1.4, 1.14, 1.4), 0.5)
	# D-149: caixa d'água de polietileno como as de verdade: corpo que abre
	# para cima, frisos em volta, boca, tampa com aba e domo e o respiro. Uma
	# malha só (2 partes: corpo e tampa), feita uma vez e usada em todas.
	if _malha_caixa_agua == null:
		_malha_caixa_agua = _fazer_caixa_agua()
	var m := MeshInstance3D.new()
	m.mesh = _malha_caixa_agua
	m.position = base
	m.rotation.y = fposmod(base.x * 1.7 + base.z * 0.9, TAU)
	pai.add_child(m)


static var _malha_caixa_agua: ArrayMesh
static var _mat_piscina: ShaderMaterial
static var _mat_fibra: StandardMaterial3D
static var piscinas: Array = []   ## D-150: [centro da água, tamanho]
static var cadeiras: Array = []   ## D-150: [pé da cadeira, giro] nas lajes (dá para sentar)


## D-150: piscina de fibra na laje: borda azul-clara, paredes, água com
## ondinhas (shader). As paredes são obstáculo (não se atravessa).
static func _piscina(pai: Node3D, base: Vector3, t: Vector2) -> void:
	if _mat_piscina == null:
		_mat_piscina = ShaderMaterial.new()
		_mat_piscina.shader = load("res://game/world/shaders/piscina.gdshader")
		_mat_fibra = StandardMaterial3D.new()
		# D-268: azul da fibra mais fundo (o azul-claro de antes virava branco no sol)
		_mat_fibra.albedo_color = Color(0.34, 0.6, 0.76)
		_mat_fibra.roughness = 0.3
		_mat_fibra.metallic_specular = 0.7
	var alt := 0.6
	var esp := 0.1
	var paredes := [
		[Vector3(0.0, alt * 0.5, t.y * 0.5), Vector3(t.x + esp * 2.0, alt, esp)],
		[Vector3(0.0, alt * 0.5, -t.y * 0.5), Vector3(t.x + esp * 2.0, alt, esp)],
		[Vector3(t.x * 0.5, alt * 0.5, 0.0), Vector3(esp, alt, t.y)],
		[Vector3(-t.x * 0.5, alt * 0.5, 0.0), Vector3(esp, alt, t.y)],
	]
	for pp in paredes:
		var mi := _caixa(pai, base + (pp[0] as Vector3), pp[1], Color.WHITE, 0.3)
		mi.material_override = _mat_fibra
		obstaculos.add_caixa(base + (pp[0] as Vector3), (pp[1] as Vector3) + Vector3(0.05, 0.0, 0.05), 0.5)
	# D-268: borda de pedra em volta (como nas piscinas de laje de verdade);
	# antes a borda era a própria fibra azul-clara, branca no sol
	var pedra := _mat_simples(Color(0.6, 0.55, 0.48), 0.85)
	var lb := 0.24
	for bb in [[Vector3(0.0, alt + 0.03, t.y * 0.5 + esp * 0.5), Vector3(t.x + esp * 2.0 + lb * 2.0, 0.06, lb)],
			[Vector3(0.0, alt + 0.03, -t.y * 0.5 - esp * 0.5), Vector3(t.x + esp * 2.0 + lb * 2.0, 0.06, lb)],
			[Vector3(t.x * 0.5 + esp * 0.5, alt + 0.03, 0.0), Vector3(lb, 0.06, t.y)],
			[Vector3(-t.x * 0.5 - esp * 0.5, alt + 0.03, 0.0), Vector3(lb, 0.06, t.y)]]:
		var borda := _caixa(pai, base + (bb[0] as Vector3), bb[1], Color(0.6, 0.55, 0.48), 0.85)
		borda.material_override = pedra
		borda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# borda arredondada em cima (faixa mais larga) e o fundo
	var fundo_p := _caixa(pai, base + Vector3(0.0, 0.03, 0.0), Vector3(t.x, 0.06, t.y), Color.WHITE, 0.3)
	fundo_p.material_override = _mat_fibra
	var agua := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = t
	agua.mesh = pl
	agua.material_override = _mat_piscina
	agua.position = base + Vector3(0.0, alt - 0.1, 0.0)
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(agua)
	piscinas.append([agua.position, t])


static func _fazer_caixa_agua() -> ArrayMesh:
	var corpo := StandardMaterial3D.new()
	corpo.albedo_color = Color(0.09, 0.3, 0.68)
	corpo.roughness = 0.42
	corpo.metallic_specular = 0.6
	var tampa := StandardMaterial3D.new()
	tampa.albedo_color = Color(0.13, 0.38, 0.8)
	tampa.roughness = 0.38
	tampa.metallic_specular = 0.6
	var grupos := [
		[corpo, [[0.0, 0.55, 0.66, 0.9], [0.28, 0.6, 0.6, 0.035], [0.55, 0.63, 0.63, 0.035], [0.86, 0.69, 0.69, 0.06]]],
		[tampa, [[0.9, 0.72, 0.72, 0.05], [0.95, 0.7, 0.36, 0.16], [1.11, 0.12, 0.1, 0.04]]],
	]
	var saida := ArrayMesh.new()
	for g in grupos:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for pt in g[1]:
			var cm := CylinderMesh.new()
			cm.bottom_radius = float(pt[1])
			cm.top_radius = float(pt[2])
			cm.height = float(pt[3])
			cm.radial_segments = 24
			cm.rings = 1
			st.append_from(cm, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, float(pt[0]) + float(pt[3]) * 0.5, 0.0)))
		st.set_material(g[0])
		st.commit(saida)
	return saida


static func _antena(pai: Node3D, base: Vector3) -> void:
	_caixa(pai, base + Vector3(0.0, 1.2, 0.0), Vector3(0.05, 2.4, 0.05), Color(0.7, 0.7, 0.7), 0.4)
	_caixa(pai, base + Vector3(0.0, 2.2, 0.0), Vector3(1.2, 0.04, 0.04), Color(0.7, 0.7, 0.7), 0.4)
	_caixa(pai, base + Vector3(0.0, 1.9, 0.0), Vector3(0.9, 0.04, 0.04), Color(0.7, 0.7, 0.7), 0.4)


## D-129: varal com roupa de verdade (camiseta, camisa, calça, bermuda,
## short, cueca, meia, toalha): formato, dobras e cores; balança com o vento
## e cede quando o pipeiro passa (shader roupa.gdshader). Uma malha por varal.
## (Os sorteios são os mesmos de antes: o resto do bairro não muda.)
static var mat_roupa: ShaderMaterial
static var varais: Array = []   ## [ponta a, ponta b] do fio (para o contato)


static func _varal(pai: Node3D, base: Vector3, largura: float, rng: RandomNumberGenerator) -> void:
	var a := base + Vector3(-largura * 0.5, 0.0, 0.0)
	var b := base + Vector3(largura * 0.5, 0.0, 0.0)
	_caixa(pai, a + Vector3(0.0, 0.9, 0.0), Vector3(0.05, 1.8, 0.05), Color(0.6, 0.6, 0.6), 0.5)
	_caixa(pai, b + Vector3(0.0, 0.9, 0.0), Vector3(0.05, 1.8, 0.05), Color(0.6, 0.6, 0.6), 0.5)
	_caixa(pai, base + Vector3(0.0, 1.75, 0.0), Vector3(largura, 0.015, 0.015), Color(0.9, 0.9, 0.9), 0.5)
	varais.append([a + Vector3(0.0, 1.75, 0.0), b + Vector3(0.0, 1.75, 0.0)])
	var cores := [Color(0.9, 0.2, 0.2), Color(0.2, 0.4, 0.9), Color(1.0, 1.0, 1.0), Color(1.0, 0.8, 0.1), Color(0.2, 0.7, 0.3),
		Color(0.12, 0.12, 0.14), Color(0.55, 0.7, 0.9), Color(0.95, 0.55, 0.7), Color(0.35, 0.3, 0.55)]
	if mat_roupa == null:
		mat_roupa = ShaderMaterial.new()
		mat_roupa.shader = load("res://game/world/shaders/roupa.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# D-227: a roupa do varal tinha ~40 mil triângulos (passo de 4 cm); no
	# celular 10 cm já balança igual de longe
	var passo := 0.1 if celular else (0.07 if qualidade == "leve" else 0.04)
	var x := -largura * 0.5 + 0.4
	var k := 0
	while x < largura * 0.5 - 0.4:
		var w := rng.randf_range(0.35, 0.7)
		var h := rng.randf_range(0.4, 0.75)
		var cor: Color = cores[rng.randi() % 5]
		var tipo := int(absf(base.x * 7.0 + base.z * 13.0 + x * 31.0 + k * 5.0)) % 8
		cor = cores[(int(absf(base.x * 3.0 + x * 17.0)) + k) % cores.size()] if tipo != 7 else cor
		_peca_roupa(st, base + Vector3(x + w * 0.5, 1.75, 0.0), w, h, tipo, cor, passo)
		x += w + rng.randf_range(0.1, 0.5)
		k += 1
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_roupa
	pai.add_child(mi)


## contorno da peça (x de -0.5 a 0.5 da largura, y de 0 no fio até -1 embaixo)
static func _contorno_roupa(tipo: int) -> PackedVector2Array:
	match tipo:
		0, 1:   # camiseta / camisa (mangas)
			return PackedVector2Array([Vector2(-0.18, 0.0), Vector2(-0.5, -0.06), Vector2(-0.5, -0.3), Vector2(-0.3, -0.3), Vector2(-0.3, -1.0),
				Vector2(0.3, -1.0), Vector2(0.3, -0.3), Vector2(0.5, -0.3), Vector2(0.5, -0.06), Vector2(0.18, 0.0), Vector2(0.08, -0.08), Vector2(-0.08, -0.08)])
		2:   # calça (duas pernas compridas)
			return PackedVector2Array([Vector2(-0.4, 0.0), Vector2(0.4, 0.0), Vector2(0.44, -1.0), Vector2(0.08, -1.0), Vector2(0.0, -0.3),
				Vector2(-0.08, -1.0), Vector2(-0.44, -1.0)])
		3:   # bermuda
			return PackedVector2Array([Vector2(-0.45, 0.0), Vector2(0.45, 0.0), Vector2(0.5, -0.75), Vector2(0.06, -0.75), Vector2(0.0, -0.45),
				Vector2(-0.06, -0.75), Vector2(-0.5, -0.75)])
		4:   # cueca
			return PackedVector2Array([Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.45, -0.35), Vector2(0.12, -0.6), Vector2(-0.12, -0.6), Vector2(-0.45, -0.35)])
		5:   # meias (par)
			return PackedVector2Array([Vector2(-0.45, 0.0), Vector2(-0.15, 0.0), Vector2(-0.15, -0.7), Vector2(-0.02, -0.85), Vector2(-0.05, -1.0),
				Vector2(-0.4, -0.95), Vector2(-0.45, -0.7)])
		6:   # short (curto)
			return PackedVector2Array([Vector2(-0.48, 0.0), Vector2(0.48, 0.0), Vector2(0.5, -0.55), Vector2(0.08, -0.55), Vector2(0.0, -0.35),
				Vector2(-0.08, -0.55), Vector2(-0.5, -0.55)])
	# toalha
	return PackedVector2Array([Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, -1.0), Vector2(-0.5, -1.0)])


static func _peca_roupa(st, topo: Vector3, w: float, h: float, tipo: int, cor: Color, passo: float) -> void:
	var cont := _contorno_roupa(tipo)
	var largura := w
	var altura := h
	if tipo == 2:
		altura = h * 1.6   # calça é comprida
	elif tipo == 4 or tipo == 5:
		largura = w * 0.55
		altura = h * 0.55
	var nx := maxi(2, ceili(largura / passo))
	var ny := maxi(2, ceili(altura / passo))
	var detalhe := cor.darkened(0.25)
	for j in ny:
		for i in nx:
			var u0 := float(i) / nx
			var u1 := float(i + 1) / nx
			var v0 := float(j) / ny
			var v1 := float(j + 1) / ny
			var centro := Vector2(lerpf(-0.5, 0.5, (u0 + u1) * 0.5), -(v0 + v1) * 0.5)
			if not Geometry2D.is_point_in_polygon(centro, cont):
				continue
			var cs := []
			for q in [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]:
				var px := lerpf(-0.5, 0.5, float(q[0])) * largura
				var py := -float(q[1]) * altura
				# dobras verticais do tecido pendurado (mais fundas embaixo)
				var dob := sin(float(q[0]) * TAU * 3.0 + tipo) * 0.5 + 0.5
				var pz := (dob - 0.5) * 0.035 * (0.3 + float(q[1]))
				var c := cor
				# barra, gola e costura um pouco mais escuras; o fundo da dobra também
				if float(q[1]) < 0.05 or (tipo <= 1 and absf(float(q[0]) - 0.5) < 0.012 and tipo == 1):
					c = detalhe
				c.a = dob
				cs.append([topo + Vector3(px, py, pz), Vector2(float(q[0]), float(q[1])), c])
			for idx in [0, 1, 2, 0, 2, 3]:
				var vtx: Array = cs[idx]
				st.set_color(vtx[2])
				st.set_uv(vtx[1])
				st.set_normal(Vector3(0.0, 0.0, 1.0))
				st.add_vertex(vtx[0])
	# pregadores
	for sx in [-0.38, 0.38]:
		_st_caixa_cor(st, topo + Vector3(sx * largura, -0.015, 0.0), Vector3(0.02, 0.05, 0.025), Color(0.95, 0.75, 0.2))


static func _st_caixa_cor(st, c: Vector3, t: Vector3, cor: Color) -> void:
	var h := t * 0.5
	for f in [[Vector3.BACK, [Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]],
			[Vector3.FORWARD, [Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z)]]]:
		var vs: Array = f[1]
		for idx in [0, 1, 2, 0, 2, 3]:
			var cc := cor
			cc.a = 1.0
			st.set_color(cc)
			st.set_uv(Vector2(0.5, 0.0))
			st.set_normal(f[0])
			st.add_vertex(c + (vs[idx] as Vector3))


static var _mat_folha: Array = []
static var _mat_palha: ShaderMaterial
static var _mat_tronco: StandardMaterial3D


static func _materiais_arvore() -> void:
	if not _mat_folha.is_empty():
		return
	var sh: Shader = load("res://game/world/shaders/folhagem.gdshader")
	for par in [[Color(0.09, 0.24, 0.07), Color(0.33, 0.52, 0.15)], [Color(0.12, 0.28, 0.06), Color(0.45, 0.58, 0.18)],
			[Color(0.07, 0.2, 0.09), Color(0.26, 0.46, 0.2)]]:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("verde_escuro", par[0])
		m.set_shader_parameter("verde_claro", par[1])
		_mat_folha.append(m)
	_mat_palha = ShaderMaterial.new()
	_mat_palha.shader = load("res://game/world/shaders/palha.gdshader")
	_mat_palha.set_shader_parameter("comprimento", 3.0)
	_mat_tronco = StandardMaterial3D.new()
	_mat_tronco.albedo_color = Color(0.33, 0.24, 0.17)
	_mat_tronco.roughness = 0.95
	if Texturas.existe("casca"):
		# D-067: casca de árvore de verdade, projetada nos três eixos
		_mat_tronco.albedo_color = Color(1.0, 0.95, 0.9)
		_mat_tronco.albedo_texture = Texturas.cor("casca")
		_mat_tronco.normal_enabled = true
		_mat_tronco.normal_texture = Texturas.relevo("casca")
		_mat_tronco.uv1_triplanar = true
		_mat_tronco.uv1_scale = Vector3(0.8, 0.8, 0.8)
		_mat_tronco.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


## Árvore (D-065): tronco que afina, galhos, e uma copa feita de várias bolas
## de folhagem furadas por ruído (parece um monte de folhas), balançando.
## D-114: casas do Sketchfab. Cada uma: [arquivo, andares que ela tem]. As
## medidas (largura, altura, fundo) vêm de assets/sketchfab/medidas.json.
## D-146: a "favela_modular" é um kit de blocos soltos (montado para encosta:
## no chão reto ficava bloco no ar) e as "casas_antigas_1" vêm em cima de uma
## rua em rampa (sem ela, metade das casas fica no ar). Saíram do sorteio.
const CASAS_REAIS := [["casa_favela_1", 3.0], ["casa_favela_2", 3.0], ["casas_antigas_2", 2.0]]
const FRACAO_CASAS_REAIS := 0.55
static var _medidas_casas := {}
static var _cenas_casas := {}


static func _casas_reais_existem() -> bool:
	if _medidas_casas.is_empty() and ResourceLoader.exists("res://assets/sketchfab/medidas.json"):
		var j := load("res://assets/sketchfab/medidas.json") as JSON
		if j != null and j.data is Dictionary:
			_medidas_casas = j.data
	return not _medidas_casas.is_empty()


## Uma casa de verdade no lote, na altura de `andares` (3 m cada). false =
## não tem o arquivo (fica a casa feita por código).
static func _casa_real(pai: Node3D, base: Vector3, andares: int, rng: RandomNumberGenerator) -> bool:
	if qualidade == "leve" or not _casas_reais_existem():
		return false
	var escolha: Array = CASAS_REAIS[rng.randi() % CASAS_REAIS.size()]
	var nome: String = escolha[0]
	if not _medidas_casas.has(nome):
		return false
	var arq := "res://assets/sketchfab/%s.glb" % nome
	if not _cenas_casas.has(nome):
		if not ResourceLoader.exists(arq):
			return false
		_cenas_casas[nome] = load(arq)
	# D-144: as medidas saem do próprio desenho (sem o chão e a rua que vêm
	# junto em alguns modelos: eram a "rua" que não dava para subir e
	# empurravam a casa para longe da caixa de colisão)
	var casa := (_cenas_casas[nome] as PackedScene).instantiate() as Node3D
	var partes := _partes_da_casa(casa, nome)
	var vis: AABB = partes["caixa"]
	# alguns modelos foram feitos numa encosta (a casa fica abaixo do zero do
	# modelo): o pé da casa vai no chão do bairro, sem ficar enterrada nem no ar
	var tam := Vector3(vis.size.x, maxf(vis.size.y, 0.5), vis.size.z)
	# escala: a casa fica com a altura de andares × 3 m (as fileiras de casas
	# antigas ficam do tamanho delas: 2 andares)
	var pisos := minf(float(andares), float(escolha[1]))
	var alvo := pisos * 3.0 + 1.2   # + a mureta/caixa d'água em cima
	var esc := clampf(alvo / maxf(tam.y, 0.1), 0.25, 1.6)
	var giro := float(rng.randi() % 4) * PI * 0.5
	var t := tam * esc
	if int(round(giro / (PI * 0.5))) % 2 == 1:
		t = Vector3(t.z, t.y, t.x)
	# não pode pegar rua nem laje de pipeiro (as fileiras são grandes), nem
	# passar da borda do bairro (lá fora o chão acaba e a casa ficava no ar)
	if _na_rua(base.x, base.z, t.x, t.z) or not _lote_livre(base.x, base.z, t.x, t.z, 1.0):
		casa.free()
		return false
	if base.x - t.x * 0.5 < -104.0 or base.x + t.x * 0.5 > 112.0 or base.z - t.z * 0.5 < -122.0 or base.z + t.z * 0.5 > 72.0:
		casa.free()
		return false
	for l in LAJES:
		var lv: Vector3 = l
		if absf(base.x - lv.x) < t.x * 0.5 + 6.0 and absf(base.z - lv.z) < t.z * 0.5 + 6.0:
			casa.free()
			return false
	var meio := vis.get_center()
	var bas := Basis(Vector3.UP, giro).scaled(Vector3.ONE * esc)
	if no_morro:
		base.y = _chao_do_lote(base.x, base.z, t.x, t.z)   # D-152: o tamanho de verdade do modelo
	casa.transform = Transform3D(bas, base - bas * Vector3(meio.x, vis.position.y, meio.z))
	_embasamento(base, t)
	pai.add_child(casa)
	for mi in casa.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# física: uma caixa para cada parte de verdade da casa (antes era uma caixa
	# do tamanho de tudo, e os vãos e a calçada do modelo viravam parede)
	var feitas := 0
	for bb in partes["partes"]:
		var w: AABB = casa.transform * (bb as AABB)
		var fundo := maxf(w.position.y, base.y)
		var topo := w.end.y
		if topo < base.y + 0.4 or maxf(w.size.x, w.size.z) < 0.8:
			continue
		obstaculos.add_caixa(Vector3(w.get_center().x, (fundo + topo) * 0.5, w.get_center().z), Vector3(w.size.x, topo - fundo, w.size.z), 0.55)
		feitas += 1
	if feitas == 0:
		obstaculos.add_caixa(base + Vector3(0.0, t.y * 0.5, 0.0), t + Vector3(0.2, 0.0, 0.2), 0.55)
	return true


## D-144: separa o que é casa do que é chão/rua no modelo: peça baixinha e
## larga perto do chão (rua, calçada, terreno) fica escondida. Devolve a caixa
## de tudo que sobra e a caixa de cada parte (no espaço do modelo).
## Peças de chão/rua que vêm nos modelos (medido nos arquivos: a rua e o
## terreno da casa_favela_2, a rua e as calçadas das casas_antigas_2).
const CHAO_DOS_MODELOS := {"casa_favela_2": ["Cubo"], "casas_antigas_2": ["Object_2", "Object_3", "Object_4", "Object_5", "Object_6", "Object_7", "Object_32", "Object_33", "Object_34"]}   # D-150: + a calçada alta branca (34), o bueiro (4) e os postes com fios (32, 33) do modelo


static func _partes_da_casa(casa: Node3D, nome := "") -> Dictionary:
	var caixa := AABB()
	var primeiro := true
	var partes: Array = []
	for mi in casa.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var tr := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != casa:
			if n is Node3D:
				tr = (n as Node3D).transform * tr
			n = n.get_parent()
		var bb := tr * m.mesh.get_aabb()
		var eh_chao := false
		for pre in CHAO_DOS_MODELOS.get(nome, []):
			if String(m.name) == String(pre) or (String(pre) == "Cubo" and String(m.name).begins_with("Cubo")):
				eh_chao = true
		if eh_chao:
			m.visible = false   # chão/rua/calçada do modelo: o bairro já tem
			continue
		caixa = bb if primeiro else caixa.merge(bb)
		primeiro = false
		partes.append(bb)
	return {"caixa": caixa, "partes": partes}


## D-111: árvores de perto de verdade (Poly Haven, CC0): tronco reduzido +
## copa em cartão de 8 lados. nome -> {malha, info, mat}.
static var _perto := {}
const PERTO_JSON := "res://assets/vegetacao/arvores_perto.json"


static func _carregar_perto() -> void:
	if not _perto.is_empty() or not ResourceLoader.exists(PERTO_JSON):
		return
	var j := load(PERTO_JSON) as JSON
	if j == null or not (j.data is Dictionary):
		return
	var dados: Dictionary = j.data
	for nome in dados:
		var info: Dictionary = dados[nome]
		var glb := "res://assets/vegetacao/%s_tronco.glb" % nome
		var png := "res://assets/vegetacao/%s_copa.png" % nome
		if not ResourceLoader.exists(png):
			continue
		var malha: Mesh = null
		if ResourceLoader.exists(glb):
			var cena := (load(glb) as PackedScene).instantiate()
			var achou := cena.find_children("*", "MeshInstance3D", true, false)
			if not achou.is_empty():
				malha = (achou[0] as MeshInstance3D).mesh
			cena.free()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/world/shaders/arvore_perto.gdshader")
		mat.set_shader_parameter("atlas", load(png))
		_perto[nome] = {"malha": malha, "info": info, "mat": mat}


static func _arvore_real(pai: Node3D, base: Vector3, rng: RandomNumberGenerator) -> bool:
	_carregar_perto()
	if _perto.is_empty():
		return false
	var nomes := _perto.keys()
	var nome: String = nomes[rng.randi() % nomes.size()]
	var p: Dictionary = _perto[nome]
	var info: Dictionary = p["info"]
	var alt := float(info.get("altura", 5.0))
	var f := rng.randf_range(6.0, 8.5) / maxf(alt, 0.5)
	var giro := Basis(Vector3.UP, rng.randf() * TAU)
	var c: Array = info.get("centro", [0.0, alt * 0.6, 0.0])
	var centro := base + giro * (Vector3(float(c[0]), float(c[1]), float(c[2])) * f)
	var lado := float(info.get("lado", alt)) * f
	_materiais_arvore()
	if p["malha"] != null:
		var tr := MeshInstance3D.new()
		tr.mesh = p["malha"]
		tr.transform = Transform3D(giro.scaled(Vector3.ONE * f), base)
		pai.add_child(tr)
		# D-140: reforço do tronco (em algumas árvores o tronco da malha é fino
		# demais ou não chega no chão, e de longe a copa parecia flutuar)
		var reforco := _cilindro(pai, base, 0.17, 0.1, maxf((centro.y - base.y) * 0.75, 1.8), Color(0.33, 0.24, 0.17), 8)
		reforco.material_override = _mat_tronco
	else:
		# D-136: sem a malha do tronco, um tronco de verdade (antes ficava só a copa)
		var alto_tronco := maxf(centro.y - base.y, 2.0)
		var tronco := _cilindro(pai, base, 0.22, 0.12, alto_tronco, Color(0.33, 0.24, 0.17), 9)
		tronco.material_override = _mat_tronco
	# D-249: copa cheia e fixa (miolo fechado + tufos de folhas parados em
	# volta): antes era um cartão com 8 fotos que girava para a câmera (mudava
	# de forma a cada ângulo e ficava rala)
	ArvoreCheia.tufos = 56 if celular else 80
	# o sorteio do bairro continua o mesmo (as mesmas contas de antes); a
	# copa sorteia pelo lugar da árvore
	rng.randi()
	for k in (1 if celular else 3):
		rng.randf()
	var rng_c := RandomNumberGenerator.new()
	rng_c.seed = hash(Vector2i(roundi(centro.x * 10.0), roundi(centro.z * 10.0)))
	ArvoreCheia.copa(pai, centro, lado * 0.3, rng_c)
	# física: tronco liso, a copa agarra (como antes)
	obstaculos.add_haste(base, base + Vector3(0.0, float(c[1]) * f, 0.0), 0.25, 0.5)
	# D-255: a bola da copa do tamanho das folhas que se vê (a copa cheia vai
	# a ~0,38 do lado nas pontas e é achatada): antes a pipa e a linha entravam
	# ~0,7 m nas folhas antes de encostar
	obstaculos.add_bola(centro - Vector3(0.0, lado * 0.03, 0.0), lado * 0.35, 0.12)
	return true


static func _arvore(pai: Node3D, base: Vector3, rng: RandomNumberGenerator) -> void:
	if _arvore_real(pai, base, rng):
		return
	_materiais_arvore()
	var altura := rng.randf_range(4.2, 5.8)   # D-137: tronco aparecendo embaixo da copa
	var tronco := _cilindro(pai, base, 0.2, 0.11, altura, Color(0.33, 0.24, 0.17), 10)
	# tronco liso; a copa agarra (atrito baixo): linha e pipa ficam presas
	obstaculos.add_haste(base, base + Vector3(0.0, altura, 0.0), 0.25, 0.5)
	obstaculos.add_bola(base + Vector3(0.0, altura + 0.8, 0.0), 2.2, 0.12)
	tronco.material_override = _mat_tronco
	var mat_f: ShaderMaterial = _mat_folha[rng.randi() % _mat_folha.size()]
	var topo := base + Vector3(0.0, altura, 0.0)
	# galhos abrindo para os lados
	for k in 3:
		var ang := TAU * k / 3.0 + rng.randf() * 0.8
		var galho := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.04
		cil.bottom_radius = 0.08
		cil.height = 1.5
		cil.radial_segments = 6
		cil.rings = 1
		galho.mesh = cil
		galho.material_override = _mat_tronco
		galho.position = topo + Vector3(sin(ang) * 0.45, -0.3, cos(ang) * 0.45)
		galho.rotation = Vector3(0.0, ang, 0.0)
		galho.rotate_object_local(Vector3.RIGHT, 0.8)
		pai.add_child(galho)
	# D-068: copa com folhas de verdade (arbusto CC0 do Poly Haven, ampliado)
	if Modelos.existe("shrub_03"):
		for k in 4:
			var var_nome := "shrub_03_" + "abcd"[rng.randi() % 4]
			var esc := rng.randf_range(9.0, 12.0)
			var ang3 := TAU * k / 4.0 + rng.randf() * 0.6
			var desl := Vector3(sin(ang3), 0.0, cos(ang3)) * (0.0 if k == 0 else rng.randf_range(0.5, 1.0))
			Modelos.por_variante(pai, "shrub_03", var_nome, topo + desl + Vector3(0.0, -1.0 + rng.randf_range(0.0, 0.5), 0.0),
				rng.randf() * TAU, Vector3(esc * 1.3, esc, esc * 1.3))
		# miolo escuro para a copa não ficar vazada demais
		var miolo := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 1.1
		bm.height = 1.8
		bm.radial_segments = 12
		bm.rings = 6
		miolo.mesh = bm
		miolo.material_override = mat_f
		miolo.position = topo + Vector3(0.0, 0.6, 0.0)
		pai.add_child(miolo)
		return
	# copa: bolas de folhagem
	var raio := rng.randf_range(1.6, 2.3)
	for k in 6:
		var m := MeshInstance3D.new()
		var bola := SphereMesh.new()
		var r := raio * rng.randf_range(0.55, 0.85)
		bola.radius = r
		bola.height = r * 1.7
		bola.radial_segments = 14
		bola.rings = 8
		m.mesh = bola
		m.material_override = mat_f
		var ang2 := rng.randf() * TAU
		var d := raio * rng.randf_range(0.2, 0.6) if k > 0 else 0.0
		m.position = topo + Vector3(sin(ang2) * d, rng.randf_range(-0.2, 0.9) + (0.5 if k == 0 else 0.0), cos(ang2) * d)
		pai.add_child(m)


## D-101: coqueiros de verdade (Yughues, CC0): [malha, ajuste, altura, topo].
static var _palmas: Array = []


static func _carregar_palmas() -> void:
	if not _palmas.is_empty() or not ResourceLoader.exists("res://assets/vegetacao/coqueiros.glb"):
		return
	var cena := (load("res://assets/vegetacao/coqueiros.glb") as PackedScene).instantiate()
	for mi in cena.find_children("*", "MeshInstance3D", true, false):
		var t := (mi as Node3D).transform
		var no := (mi as Node).get_parent()
		while no != null and no != cena:
			if no is Node3D:
				t = (no as Node3D).transform * t
			no = no.get_parent()
		var malha := (mi as MeshInstance3D).mesh
		# D-233: folhas do coqueiro com recorte (alpha scissor) no lugar da
		# transparência com pré-passada de profundidade (duas passadas por
		# coqueiro e ordenação), um verde um pouco mais vivo (contra o céu
		# claro elas ficavam pretas) e foscas
		# D-358: o mesmo, num material que balança com o vento (coqueiro.gdshader)
		for sup in malha.get_surface_count():
			var mt := malha.surface_get_material(sup) as StandardMaterial3D
			if mt != null and not mt.has_meta("d233"):
				var sm := ShaderMaterial.new()
				sm.shader = load("res://game/world/shaders/coqueiro.gdshader")
				sm.set_shader_parameter("tex", mt.albedo_texture)
				sm.set_shader_parameter("corte", 0.45)
				malha.surface_set_material(sup, sm)
		var caixa := t * malha.get_aabb()
		# pé do tronco = média dos vértices mais baixos; copa = dos mais altos
		# (nos coqueiros tortos o pé não fica no meio da caixa)
		var pe := Vector3.ZERO
		var copa := Vector3.ZERO
		var npe := 0
		var ncopa := 0
		for sup in malha.get_surface_count():
			var verts: PackedVector3Array = malha.surface_get_arrays(sup)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in verts:
				var w := t * v
				if w.y < caixa.position.y + caixa.size.y * 0.04:
					pe += w
					npe += 1
				elif w.y > caixa.position.y + caixa.size.y * 0.8:
					copa += w
					ncopa += 1
		pe = pe / maxf(npe, 1) if npe > 0 else caixa.get_center()
		copa = copa / maxf(ncopa, 1) if ncopa > 0 else caixa.get_center() + Vector3(0.0, caixa.size.y * 0.35, 0.0)
		var ajuste := Transform3D(Basis(), Vector3(-pe.x, -caixa.position.y, -pe.z)) * t
		# D-358: onde fica o pé do coqueiro na malha (o balanço cresce dali para cima)
		for sup in malha.get_surface_count():
			var smt := malha.surface_get_material(sup) as ShaderMaterial
			if smt != null:
				smt.set_shader_parameter("pe_local", ajuste.affine_inverse() * Vector3.ZERO)
		_palmas.append([malha, ajuste, caixa.size.y, Vector3(copa.x - pe.x, copa.y - caixa.position.y, copa.z - pe.z)])
	cena.free()


## Coqueiro (D-065): tronco curvado em gomos e folhas de palha que vergam.
static func _coqueiro(pai: Node3D, base: Vector3, rng: RandomNumberGenerator) -> void:
	_carregar_palmas()
	if not _palmas.is_empty():
		var info: Array = _palmas[rng.randi() % _palmas.size()]
		var mi := MeshInstance3D.new()
		mi.mesh = info[0]
		var esc := rng.randf_range(7.0, 9.5) / float(info[2])
		var giro := Basis(Vector3.UP, rng.randf() * TAU)
		# D-137: o coqueiro tomba para o lado livre (a copa não entra na casa)
		for tent in 8:
			var topo_t := base + giro * (info[3] as Vector3) * esc
			if _lote_livre(topo_t.x, topo_t.z, 3.0, 3.0, 0.5):
				break
			giro = giro.rotated(Vector3.UP, PI * 0.25)
		mi.transform = Transform3D(giro.scaled(Vector3.ONE * esc), base) * (info[1] as Transform3D)
		pai.add_child(mi)
		var topo_r := base + giro * (info[3] as Vector3) * esc
		obstaculos.add_haste(base, topo_r, 0.22, 0.5)
		obstaculos.add_bola(topo_r, 2.4, 0.15)
		return
	_materiais_arvore()
	var altura := rng.randf_range(6.0, 9.0)
	var inclina := Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
	var gomos := 6
	var anterior := base
	for k in gomos:
		var t := (k + 1.0) / gomos
		var p := base + Vector3(0.0, altura * t, 0.0) + inclina * t * t
		var seg := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = lerpf(0.2, 0.13, t)
		cil.bottom_radius = lerpf(0.2, 0.13, t - 1.0 / gomos) + 0.015
		cil.height = anterior.distance_to(p)
		cil.radial_segments = 9
		cil.rings = 1
		seg.mesh = cil
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.5, 0.41, 0.3).darkened(0.08 * float(k % 2))
		mat.roughness = 0.95
		seg.material_override = mat
		seg.position = (anterior + p) * 0.5
		var dir := (p - anterior).normalized()
		if absf(dir.dot(Vector3.UP)) < 0.999:
			seg.basis = Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP.angle_to(dir))
		pai.add_child(seg)
		anterior = p
	var topo := anterior
	obstaculos.add_haste(base, topo, 0.22, 0.5)
	obstaculos.add_bola(topo + Vector3(0.0, -0.4, 0.0), 2.4, 0.15)
	# D-068: copa de folhas de verdade (samambaia CC0 ampliada parece palma)
	var com_modelo := Modelos.existe("fern_02")
	if com_modelo:
		for k in 3:
			var esc := rng.randf_range(5.0, 6.2)
			Modelos.por_variante(pai, "fern_02", "fern_02_" + "abcd"[rng.randi() % 4], topo + Vector3(0.0, -1.0 + k * 0.15, 0.0),
				k * 2.1 + rng.randf() * 0.5, Vector3(esc, esc * 1.1, esc))
	for k in (0 if com_modelo else 9):
		var ang := TAU * k / 9.0 + rng.randf() * 0.25
		var folha := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2(0.9, 3.0)
		plano.subdivide_depth = 10
		plano.orientation = PlaneMesh.FACE_Y
		folha.mesh = plano
		folha.material_override = _mat_palha
		folha.position = topo + Vector3(sin(ang), 0.15, cos(ang)) * 1.45
		folha.rotation = Vector3(-0.25 + rng.randf() * 0.3, ang, 0.0)
		pai.add_child(folha)
	# cocos
	for k in 3:
		var coco := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = 0.13
		b.height = 0.26
		b.radial_segments = 8
		b.rings = 4
		coco.mesh = b
		var mc := StandardMaterial3D.new()
		mc.albedo_color = Color(0.32, 0.4, 0.12)
		coco.material_override = mc
		coco.position = topo + Vector3(sin(k * 2.1) * 0.22, -0.25, cos(k * 2.1) * 0.22)
		pai.add_child(coco)


## D-245: material de cor lisa e fosca (sem foto), para o chão estilizado.
static func _mat_liso(cor: Color, aspereza := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspereza
	m.metallic_specular = 0.25
	return m


## D-254: poste de concreto com a cruzeta atravessada na rua (antes ficava
## no sentido dos fios), braço com luminária virada para a rua e a lâmpada
## acesa (amarela, brilha de noite). `para_rua`: de onde o braço aponta.
static func _poste(pai: Node3D, base: Vector3, simples := false, para_rua := Vector3(0, 0, 1)) -> Vector3:
	var pc := _cilindro(pai, base, 0.17, 0.11, 9.0, Color(0.62, 0.62, 0.6), 8)
	pc.material_override = Texturas.material("concreto", Color(0.6, 0.6, 0.58), 1.5)   # D-080
	obstaculos.add_haste(base, base + Vector3(0.0, 9.0, 0.0), 0.2, 0.4)
	var pr := Vector3(para_rua.x, 0.0, para_rua.z).normalized()
	# cruzeta atravessada na rua, com os isoladores
	var cruz := Vector3(absf(pr.x) * 1.9 + 0.1, 0.12, absf(pr.z) * 1.9 + 0.1)
	_caixa(pai, base + Vector3(0.0, 8.6, 0.0), cruz, Color(0.5, 0.5, 0.48), 0.8)
	for lado in [-0.85, 0.0, 0.85]:
		_cilindro(pai, base + Vector3(0.0, 8.66, 0.0) + pr * lado, 0.05, 0.04, 0.16, Color(0.86, 0.86, 0.82), 6)
	# caixinha do transformador em alguns
	if int(absf(base.x + base.z)) % 3 == 0:
		_caixa(pai, base + Vector3(0.0, 6.6, 0.0) - pr * 0.42, Vector3(0.62, 0.9, 0.62), Color(0.42, 0.46, 0.44), 0.5)
	# braço e luminária
	_caixa(pai, base + Vector3(0.0, 7.75, 0.0) + pr * 0.75, Vector3(absf(pr.x) * 1.5 + 0.08, 0.08, absf(pr.z) * 1.5 + 0.08), Color(0.35, 0.36, 0.38), 0.6)
	var cabeca := base + Vector3(0.0, 7.68, 0.0) + pr * 1.55
	_caixa(pai, cabeca, Vector3(absf(pr.x) * 0.62 + 0.26, 0.13, absf(pr.z) * 0.62 + 0.26), Color(0.28, 0.29, 0.31), 0.5)
	var luz := _caixa(pai, cabeca + Vector3(0.0, -0.08, 0.0), Vector3(absf(pr.x) * 0.42 + 0.16, 0.03, absf(pr.z) * 0.42 + 0.16), Color(1.0, 0.86, 0.55), 0.3)
	luz.material_override = _mat_lampada()
	if not simples and int(base.x) % 40 == 0:
		Modelos.por(pai, "utility_box_01", base + Vector3(0.0, 1.2, 0.0) - pr * 0.2, atan2(pr.x, pr.z) + PI, 1.0)
	return base + Vector3(0.0, 8.7, 0.0)


## A lâmpada do poste: amarela e acesa (de dia quase não se nota).
static func _mat_lampada() -> StandardMaterial3D:
	if not _mats.has("lampada"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.88, 0.6)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.8, 0.45)
		m.emission_energy_multiplier = 1.6
		_mats["lampada"] = m
	return _mats["lampada"]


## Fios entre dois postes, com a barriga do peso: dois de energia nas pontas
## da cruzeta e um de telefone mais baixo (D-254: antes os dois fios ficavam
## um em cima do outro, deslocados no sentido da rua).
static func _fio(_pai: Node3D, a: Vector3, b: Vector3) -> void:
	# D-326: os fios de todos os postes viram uma malha só no fim da montagem
	# (`_juntar_fios`). Antes cada lance era uma malha com 3 partes e um
	# material próprio: ~60 desenhos por quadro só de fio. Os mesmos pontos,
	# a mesma cor, sem luz e sem sombra: a imagem é a mesma.
	var lado := (b - a).cross(Vector3.UP)
	lado = lado.normalized() if lado.length_squared() > 1e-6 else Vector3.FORWARD
	for fio in [[-0.85, 0.0, 1.1], [0.85, 0.0, 1.1], [0.0, -1.5, 0.8]]:
		var antes := Vector3.INF
		for k in 13:
			var t := k / 12.0
			var p := a.lerp(b, t) + lado * float(fio[0]) + Vector3(0.0, float(fio[1]) - float(fio[2]) * 4.0 * t * (1.0 - t), 0.0)
			if antes != Vector3.INF:
				obstaculos.add_fio(antes, p)   # D-080: a linha enrosca no fio
				_fios_pts.append(antes)
				_fios_pts.append(p)
			antes = p


static var _fios_pts := PackedVector3Array()


## D-326: todos os fios numa malha de linhas só, com um material.
static func _juntar_fios(raiz: Node3D) -> void:
	if _fios_pts.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _fios_pts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.05)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.surface_set_material(0, mat)
	var m := MeshInstance3D.new()
	m.name = "Fios"
	m.mesh = am
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(m)
	_fios_pts = PackedVector3Array()


## D-254: postes com fios ao longo de uma rua, de `de` até `ate`, a cada
## `passo` m, na calçada (`para_rua` aponta da calçada para o asfalto). Pula
## onde tem casa ou outra rua (e então começa um lance novo de fios).
static func _postes_da_rua(pai: Node3D, de: Vector3, ate: Vector3, passo: float, para_rua: Vector3) -> void:
	var n := maxi(int(floor(de.distance_to(ate) / passo)), 1)
	var anterior := Vector3.INF
	for k in n + 1:
		var p := de.lerp(ate, float(k) / float(n))
		var no_asfalto := false
		for r in _ruas:
			var rr: Vector4 = r
			if p.x > rr.x - 0.6 and p.x < rr.y + 0.6 and p.z > rr.z - 0.6 and p.z < rr.w + 0.6:
				no_asfalto = true
		if no_asfalto or not _lote_livre(p.x, p.z, 0.5, 0.5, 0.4):
			anterior = Vector3.INF
			continue
		p.y = chao_y(p.x, p.z)
		var topo := _poste(pai, p, true, para_rua)
		if anterior != Vector3.INF:
			_fio(pai, anterior, topo)
		anterior = topo


## Morros com casinhas ao fundo (para onde o vento leva as pipas).
## Serra ao fundo (D-075): terreno de verdade com picos e vales (ruído), em
## vez de bolas lisas; favela de casinhas 3D grudadas subindo as encostas,
## mais tijolo que reboco, caixas d'água azuis, alguns telhados, e mata no
## alto. A névoa da distância deixa tudo azulado, como de verdade.
const SERRA_X := Vector2(-760.0, 760.0)
const SERRA_Z := Vector2(-780.0, -360.0)


# ---------------- D-150: mapa do morro (zona sul do Rio) ----------------

## D-151: o asfalto que desce o morro, em zigue-zague, do platô até a praia
## (x, z). A altura vai caindo junto com o comprimento (~9%).
const ESTRADA_MORRO := [Vector2(-92.0, -60.0), Vector2(-92.0, -86.0), Vector2(-112.0, -100.0), Vector2(-300.0, -118.0),
	Vector2(-322.0, -136.0), Vector2(-300.0, -154.0), Vector2(-90.0, -168.0), Vector2(-70.0, -186.0),
	Vector2(-90.0, -204.0), Vector2(-300.0, -218.0), Vector2(-322.0, -236.0), Vector2(-300.0, -254.0),
	Vector2(-90.0, -268.0), Vector2(-70.0, -286.0), Vector2(-90.0, -304.0), Vector2(-260.0, -326.0), Vector2(-290.0, -338.0)]
const ESTRADA_LARGURA := 7.0
static var _estrada_s := PackedFloat32Array()   ## metros acumulados em cada ponto


static func _estrada_comprimentos() -> void:
	if _estrada_s.size() == ESTRADA_MORRO.size():
		return
	_estrada_s.clear()
	var acum := 0.0
	for k in ESTRADA_MORRO.size():
		if k > 0:
			acum += (ESTRADA_MORRO[k] as Vector2).distance_to(ESTRADA_MORRO[k - 1])
		_estrada_s.append(acum)


## Altura do asfalto a s metros do começo: dentro da comunidade acompanha a
## ladeira (até a beira, em z = −78) e depois vai caindo até a praia.
static func estrada_altura(s_m: float) -> float:
	_estrada_comprimentos()
	var total := _estrada_s[_estrada_s.size() - 1]
	var a: Vector2 = ESTRADA_MORRO[0]
	var beira := a.y - MORRO_PLATO.position.y   # metros até a beira (descendo reto em z)
	if s_m < beira:
		return _plato_y(a.x, a.y - s_m)
	var u := clampf((s_m - beira) / (total - beira), 0.0, 1.0)
	return lerpf(0.0, MORRO_MAR + 1.2, u)


# ---------------- D-152: o morro em declive (comunidade) ----------------

## Quanto a comunidade sobe da beira (z = −78) até o fundo (z = 80): 40 m.
const MORRO_SUBIDA := 40.0
static var terreno: Terreno = null   ## a encosta inteira para a física (só no morro)


## Altura do chão onde ficam as coisas: 0 nos mapas retos; no morro, a encosta.
static func chao_y(x: float, z: float) -> float:
	if not no_morro:
		return 0.0
	if MORRO_PLATO.has_point(Vector2(x, z)):
		return _plato_y(x, z)
	return altura_morro(x, z)


## Ladeira da comunidade: sobe para o fundo (+z); as ruas ao longo de x ficam
## niveladas na largura (dá para o carro e a calçada) e o morro sobe mais
## entre elas; as ruas ao longo de z viram ladeiras de asfalto.
static func _ladeira(z: float) -> float:
	var r := MORRO_PLATO
	var z0 := r.position.y
	var z1 := r.end.y
	var zz := clampf(z, z0, z1)
	var plano := 0.0
	var plano_ate := 0.0
	for ru in RUAS:
		var rv: Vector4 = ru
		if rv.x > -500.0:
			continue   # só as ruas ao longo de x
		var a := maxf(rv.z - 1.5, z0)
		var b := minf(rv.w + 1.5, z1)
		plano += maxf(b - a, 0.0)
		plano_ate += clampf(zz - a, 0.0, maxf(b - a, 0.0))
	var inclinado := (z1 - z0) - plano
	return MORRO_SUBIDA * ((zz - z0) - plano_ate) / inclinado


## Chão da comunidade: a ladeira e, em volta de cada laje de pipeiro, um
## patamar cortado no morro (a escada desce para −z até o chão reto).
static func _plato_y(x: float, z: float) -> float:
	var h := _ladeira(z)
	# o patamar mais perto manda (dentro do seu patamar, a laje vizinha não muda nada)
	var melhor := 0.0
	var h_pat := h
	for l in LAJES_PLANO:
		var lv: Vector3 = l
		var dx := absf(x - lv.x) - 5.8
		var dz := (lv.z - z) - 8.0 if z < lv.z else (z - lv.z) - 4.6
		var d := maxf(maxf(dx, dz), 0.0)
		if d < 3.0:
			var w := 1.0 - smoothstep(0.0, 3.0, d)
			if w > melhor:
				melhor = w
				h_pat = _ladeira(lv.z)
	return lerpf(h, h_pat, melhor)


## D-152: a casa fica na altura do ponto mais alto do lote (não enterra na
## encosta); embaixo, a base de concreto vai até o lado mais baixo.
static func _chao_do_lote(x: float, z: float, lx: float, lz: float) -> float:
	var y := chao_y(x, z)
	if not no_morro:
		return y
	for q in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		y = maxf(y, chao_y(x + q.x * lx, z + q.y * lz))
	return y


## D-152: base de concreto embaixo das casas no morro (a encosta não é reta:
## o lado de baixo da casa fica em cima de uma base, como na favela).
static func _embasamento(base: Vector3, t: Vector3) -> void:
	if not no_morro:
		return
	var baixo := base.y
	for q in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		baixo = minf(baixo, chao_y(base.x + q.x * t.x, base.z + q.y * t.z))
	var fundo := base.y - baixo + 0.6   # até o chão do lado mais baixo
	_st_caixa(_det, base + Vector3(0.0, -fundo * 0.5 + 0.02, 0.0), Vector3(t.x - 0.02, fundo, t.z - 0.02), COR_CONCRETO.darkened(0.08))


## [distância do ponto ao eixo do asfalto, altura do asfalto ali, ponto do eixo]
static func estrada_perto(x: float, z: float) -> Array:
	_estrada_comprimentos()
	var q := Vector2(x, z)
	var melhor := INF
	var alt := 0.0
	var eixo := Vector2.ZERO
	for k in ESTRADA_MORRO.size() - 1:
		var a: Vector2 = ESTRADA_MORRO[k]
		var b: Vector2 = ESTRADA_MORRO[k + 1]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var pt := a + ab * t
		var d := q.distance_to(pt)
		if d < melhor:
			melhor = d
			eixo = pt
			alt = estrada_altura(lerpf(_estrada_s[k], _estrada_s[k + 1], t))
	return [melhor, alt, eixo]


## Chão para andar no morro: a comunidade em declive e o asfalto descendo.
static func piso_morro(x: float, z: float) -> float:
	if MORRO_PLATO.has_point(Vector2(x, z)):
		return _plato_y(x, z)
	var e := estrada_perto(x, z)
	return float(e[1]) if float(e[0]) <= ESTRADA_LARGURA * 0.5 + 1.0 else -1000.0


## Onde se anda no morro: dentro do platô ou em cima do asfalto (com a calçada).
const MORRO_DESCIDA := 0.0    ## D-173: m de rua que dá para descer além da beira do platô (D-179: nenhum)


## D-173: o ponto do meio da rua onde ela passa por z = fundo (onde o pipeiro
## para de descer).
static func _fim_da_rua(fundo: float) -> Vector2:
	for k in range(1, ESTRADA_MORRO.size()):
		var p0: Vector2 = ESTRADA_MORRO[k - 1]
		var p1: Vector2 = ESTRADA_MORRO[k]
		if p0.y >= fundo and p1.y < fundo:
			return p0.lerp(p1, (p0.y - fundo) / maxf(p0.y - p1.y, 1e-6))
	return ESTRADA_MORRO[0]


static func ajustar_morro(c: Vector2) -> Vector2:
	# D-232: o Morro tinha duas regras de limite brigando: o mapa ia até
	# x = ±105 (D-202), mas aqui ainda valia o retângulo pequeno de D-179
	# (±60 m: a parede invisível na ponta) e, fora dele, "na encosta" você era
	# levado para a rua que desce (o pulo passava a parede e te teletransportava
	# para a rua, onde ficava preso). Agora: só o platô, sem rua para descer.
	var r := MORRO_ANDAR
	return Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))


const MORRO_ANDAR := Rect2(-105.0, -76.0, 210.0, 151.0)   ## D-232: onde se anda no Morro (= limites)


## D-173/D-179: a regra antiga (rua que desce), guardada só para comparação.
static func _ajustar_morro_antigo(c: Vector2) -> Vector2:
	var r := Rect2(-60.0, MORRO_PLATO.position.y + 0.5, 120.0, 45.0 - MORRO_PLATO.position.y - 0.5)   # D-179: menor
	if r.has_point(c):
		return c
	var e := estrada_perto(c.x, c.y)
	var meia := ESTRADA_LARGURA * 0.5 + 0.7
	# D-173: desce a rua só até MORRO_DESCIDA m além da beira (não vai mais
	# até os prédios da praia: lá embaixo é só paisagem)
	var fundo_rua := r.position.y - MORRO_DESCIDA
	if c.y < fundo_rua:
		return _fim_da_rua(fundo_rua)
	if float(e[0]) <= meia:
		return c
	var eixo: Vector2 = e[2]
	var na_estrada := eixo + (c - eixo).normalized() * meia
	if na_estrada.y < fundo_rua:
		na_estrada = _fim_da_rua(fundo_rua)   # D-173
	var no_plato := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return na_estrada if na_estrada.distance_to(c) < no_plato.distance_to(c) else no_plato

static var _ruido_morro: FastNoiseLite


## Altura do terreno em volta do platô: a frente (para onde as pipas vão)
## desce até a praia; atrás sobe o morro; dos lados desce mais devagar. No
## mar, do outro lado da praia, o Dois Irmãos; atrás, à direita, o Corcovado.
static func altura_morro(x: float, z: float) -> float:
	if _ruido_morro == null:
		_ruido_morro = FastNoiseLite.new()
		_ruido_morro.seed = 23
		_ruido_morro.frequency = 0.006
		_ruido_morro.fractal_octaves = 4
	var r := MORRO_PLATO
	if r.has_point(Vector2(x, z)):
		return _plato_y(x, z)   # D-152: a comunidade em declive
	var fora_x := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var frente := maxf(r.position.y - z, 0.0)   # z menor que o platô: descendo para o mar
	var atras := maxf(z - r.end.y, 0.0)
	var n := _ruido_morro.get_noise_2d(x, z)
	var h := _ladeira(z)   # D-152: em volta continua da altura da ladeira
	# descida da frente: íngreme logo na beira (encosta de morro), suavizando
	# perto da praia
	var d := clampf(frente / 270.0, 0.0, 1.0)
	h += (MORRO_MAR + 2.0) * (1.0 - pow(1.0 - d, 2.2))
	# atrás o morro continua subindo
	var a := clampf(atras / 280.0, 0.0, 1.0)
	h += 95.0 * a * (0.8 + 0.2 * a) + 18.0 * n * a
	# dos lados desce devagar (e acompanha a frente)
	var lado := clampf(fora_x / 320.0, 0.0, 1.0)
	h += -55.0 * lado * lado * (1.0 - a)
	h += 6.0 * n * clampf((frente + fora_x + atras) / 60.0, 0.0, 1.0)
	# praia e mar: lá embaixo fica reto
	if frente > 270.0:
		h = lerpf(h, MORRO_MAR + 1.0, clampf((frente - 270.0) / 40.0, 0.0, 1.0))
	if frente > 330.0:
		h = MORRO_MAR - 3.0
	# Dois Irmãos (os dois picos saindo da beira, à esquerda) e o Corcovado
	h = maxf(h, MORRO_MAR - 3.0 + 205.0 * exp(-(pow((x + 560.0) / 95.0, 2.0) + pow((z + 560.0) / 85.0, 2.0))) + 120.0 * exp(-(pow((x + 400.0) / 75.0, 2.0) + pow((z + 520.0) / 70.0, 2.0))))
	h += 230.0 * exp(-(pow((x - 520.0) / 130.0, 2.0) + pow((z - 240.0) / 120.0, 2.0)))
	# D-151: o terreno acompanha o asfalto (corte na encosta / aterro)
	if frente > 0.0 or fora_x > 0.0:
		var e := estrada_perto(x, z)
		var dd := float(e[0])
		if dd < 16.0:
			var junta := smoothstep(16.0, ESTRADA_LARGURA * 0.5 + 1.5, dd)
			h = lerpf(h, float(e[1]) - 0.15, junta)
	return h


static func _vista_do_morro(pai: Node3D) -> void:
	# terreno em volta (sem o platô, que é o chão do jogo)
	var st = MalhaLeve.new()   # D-157: leve (o SurfaceTool pesava ~30 MB a mais na montagem)
	var passo := 18.0
	var x0 := -1000.0
	var z0 := -1100.0
	var nx := int(2000.0 / passo)
	var nz := int(1800.0 / passo)
	var alturas: Array = []
	for iz in nz + 1:
		var linha := PackedFloat32Array()
		for ix in nx + 1:
			linha.append(altura_morro(x0 + ix * passo, z0 + iz * passo) - 0.4)
		alturas.append(linha)
	var plato := MORRO_PLATO.grow(-passo)
	# D-152: perto da comunidade e da descida, malha fina (de 6 em 6 m): o
	# asfalto e as casinhas ficam em cima do chão (a malha grossa passava por
	# cima da rua)
	var fino := Rect2(-352.0, -380.0, 540.0, 486.0)   # alinhado com a malha grossa
	var pf := 6.0
	var fnx := int(fino.size.x / pf)
	var fnz := int(fino.size.y / pf)
	var fa: Array = []
	for iz in fnz + 1:
		var linha := PackedFloat32Array()
		for ix in fnx + 1:
			var fx := fino.position.x + ix * pf
			var fz := fino.position.y + iz * pf
			var hf := altura_morro(fx, fz) - 0.35
			var e := estrada_perto(fx, fz)
			if float(e[0]) < ESTRADA_LARGURA * 0.5 + 2.0:
				hf = minf(hf, float(e[1]) - 0.3)   # embaixo do asfalto
			linha.append(hf)
		fa.append(linha)
	var plato_f := MORRO_PLATO.grow(-1.0)
	for iz in fnz:
		for ix in fnx:
			var xa := fino.position.x + ix * pf
			var za := fino.position.y + iz * pf
			if plato_f.has_point(Vector2(xa, za)) and plato_f.has_point(Vector2(xa + pf, za + pf)):
				continue
			var a := Vector3(xa, fa[iz][ix], za)
			var b := Vector3(xa + pf, fa[iz][ix + 1], za)
			var c := Vector3(xa, fa[iz + 1][ix], za + pf)
			var dd := Vector3(xa + pf, fa[iz + 1][ix + 1], za + pf)
			for v in [a, b, c, b, dd, c]:
				st.add_vertex(v)
	for iz in nz:
		for ix in nx:
			var xa := x0 + ix * passo
			var za := z0 + iz * passo
			if plato.has_point(Vector2(xa, za)) and plato.has_point(Vector2(xa + passo, za + passo)):
				continue
			if fino.has_point(Vector2(xa, za)) and fino.has_point(Vector2(xa + passo, za + passo)):
				continue
			var a := Vector3(xa, alturas[iz][ix], za)
			var b := Vector3(xa + passo, alturas[iz][ix + 1], za)
			var c := Vector3(xa, alturas[iz + 1][ix], za + passo)
			var dd := Vector3(xa + passo, alturas[iz + 1][ix + 1], za + passo)
			for v in [a, b, c, b, dd, c]:   # D-152: virado para cima (antes, visto de cima, o chão sumia)
				st.add_vertex(v)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/morro.gdshader")
	mat.set_shader_parameter("so_mata", true)
	mat.set_shader_parameter("areia_ate", MORRO_MAR + 2.5)
	var m := MeshInstance3D.new()
	m.name = "Encosta"
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	# o mar lá embaixo
	var mar := MeshInstance3D.new()
	mar.name = "Mar"
	var pl := PlaneMesh.new()
	pl.size = Vector2(4000.0, 2400.0)
	mar.mesh = pl
	mar.position = Vector3(0.0, MORRO_MAR - 1.5, -130.0 - 330.0 - 1200.0)
	var ma := ShaderMaterial.new()
	ma.shader = load("res://game/world/shaders/agua.gdshader")
	ma.set_shader_parameter("beira", -130.0 - 318.0)
	mar.material_override = ma
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mar)
	_estrada_do_morro(pai)
	_favela_morro(pai)
	_cristo(pai, null, Vector3(520.0, altura_morro(520.0, 240.0), 240.0))
	_pipas_do_morro(pai)


## D-151: o asfalto descendo o morro: pista com faixa amarela no meio, meio-fio
## dos dois lados e postes (que acendem à noite).
static var postes_estrada: Array = []


static func _estrada_do_morro(pai: Node3D) -> void:
	_estrada_comprimentos()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faixa := SurfaceTool.new()
	faixa.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meio := SurfaceTool.new()
	meio.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := _estrada_s[_estrada_s.size() - 1]
	var passo := 2.0
	var ant_e := Vector3.ZERO
	var ant_d := Vector3.ZERO
	var ant_ce := Vector3.ZERO
	var ant_cd := Vector3.ZERO
	var tem := false
	postes_estrada.clear()
	var s_m := 0.0
	var k := 0
	while s_m <= total + 0.01:
		# ponto e direção no eixo a s_m metros
		while k < _estrada_s.size() - 2 and _estrada_s[k + 1] < s_m:
			k += 1
		var a: Vector2 = ESTRADA_MORRO[k]
		var b: Vector2 = ESTRADA_MORRO[k + 1]
		var t := clampf((s_m - _estrada_s[k]) / maxf(_estrada_s[k + 1] - _estrada_s[k], 1e-4), 0.0, 1.0)
		var c2 := a.lerp(b, t)
		var dir := (b - a).normalized()
		var lado2 := Vector2(-dir.y, dir.x)
		var y := estrada_altura(s_m) + 0.02
		var meia := ESTRADA_LARGURA * 0.5
		var pe := Vector3(c2.x + lado2.x * meia, y, c2.y + lado2.y * meia)
		var pd := Vector3(c2.x - lado2.x * meia, y, c2.y - lado2.y * meia)
		var ce := pe + Vector3(lado2.x, 0.0, lado2.y) * 0.9 + Vector3(0.0, 0.15, 0.0)
		var cd := pd - Vector3(lado2.x, 0.0, lado2.y) * 0.9 + Vector3(0.0, 0.15, 0.0)
		if tem:
			# D-152: virados para cima (antes, vistos de cima, sumiam)
			for v in [ant_e, ant_d, pe, ant_d, pd, pe]:
				st.add_vertex(v)
			for v in [ant_ce, ant_e, ce, ant_e, pe, ce]:
				meio.add_vertex(v)
			for v in [ant_d, ant_cd, pd, ant_cd, cd, pd]:
				meio.add_vertex(v)
			if int(s_m / passo) % 3 == 0:
				var c3 := Vector3(c2.x, y + 0.01, c2.y)
				var ant_c := (ant_e + ant_d) * 0.5 + Vector3(0.0, 0.01, 0.0)
				var l3 := Vector3(lado2.x, 0.0, lado2.y) * 0.08
				for v in [ant_c + l3, ant_c - l3, c3 + l3, ant_c - l3, c3 - l3, c3 + l3]:
					faixa.add_vertex(v)
		if int(s_m) % 26 == 0 and s_m > 20.0:
			postes_estrada.append(Vector3(ce.x, y, ce.z))
		ant_e = pe
		ant_d = pd
		ant_ce = ce
		ant_cd = cd
		tem = true
		s_m += passo
	var asf := StandardMaterial3D.new()
	asf.albedo_color = Color(0.2, 0.2, 0.21)
	asf.roughness = 0.9
	var amarelo := StandardMaterial3D.new()
	amarelo.albedo_color = Color(0.95, 0.78, 0.15)
	var calcada := StandardMaterial3D.new()
	calcada.albedo_color = Color(0.62, 0.6, 0.56)
	calcada.roughness = 0.9
	for par in [[st, asf, "Asfalto"], [faixa, amarelo, "Faixa"], [meio, calcada, "Calcada"]]:
		(par[0] as SurfaceTool).generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Estrada" + String(par[2])
		mi.mesh = (par[0] as SurfaceTool).commit()
		mi.material_override = par[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(mi)
	# postes ao longo da descida
	for pp in postes_estrada:
		_poste(pai, pp, true)


## Casinhas em toda a encosta (frente descendo, atrás subindo, dos lados), com
## caixas d'água; mata nas partes muito íngremes e no alto.
static func _favela_morro(pai: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var mancha := FastNoiseLite.new()
	mancha.seed = 8
	mancha.frequency = 0.01
	var casas: Array = []
	var r := MORRO_PLATO
	for k in 90000:
		if casas.size() >= 6500:
			break
		var x := rng.randf_range(-700.0, 700.0)
		var z := rng.randf_range(-430.0, 420.0)
		if r.grow(4.0).has_point(Vector2(x, z)):
			continue
		if float(estrada_perto(x, z)[0]) < ESTRADA_LARGURA * 0.5 + 5.0:
			continue   # D-151: casa não fica em cima do asfalto
		var h := altura_morro(x, z)
		if h < MORRO_MAR + 6.0 or h > 120.0:
			continue
		if mancha.get_noise_2d(x, z) < -0.25:
			continue   # manchas de mata
		var dx := altura_morro(x + 3.0, z) - h
		var dz := altura_morro(x, z + 3.0) - h
		if Vector2(dx, dz).length() / 3.0 > 2.4:
			continue   # favela sobe até em encosta bem íngreme
		casas.append(Vector3(x, h, z))
	# a orla lá embaixo: uma fileira de prédios altos na beira da praia
	var orla: Array = []
	var zo := MORRO_PLATO.position.y - 258.0
	for k in 80:
		var xo := -720.0 + k * 18.0 + rng.randf_range(-3.0, 3.0)
		var ho := altura_morro(xo, zo)
		if ho > MORRO_MAR + 12.0:
			continue   # o morro chega na água (Dois Irmãos)
		orla.append(Vector3(xo, ho, zo + rng.randf_range(-6.0, 6.0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE
	mm.mesh = caixa
	mm.instance_count = casas.size() + orla.size()
	var caixas_dagua: Array = []
	var tijolos := [Color(0.62, 0.32, 0.2), Color(0.7, 0.38, 0.24), Color(0.55, 0.28, 0.19), Color(0.66, 0.42, 0.3)]
	for k in orla.size():
		var po: Vector3 = orla[k]
		var t2 := Vector3(rng.randf_range(12.0, 16.0), rng.randi_range(6, 14) * 2.9, rng.randf_range(10.0, 14.0))
		mm.set_instance_transform(casas.size() + k, Transform3D(Basis.IDENTITY.scaled(t2), Vector3(po.x, po.y + t2.y * 0.5 - 1.0, po.z)))
		mm.set_instance_color(casas.size() + k, [Color(0.92, 0.9, 0.86), Color(0.85, 0.82, 0.76), Color(0.75, 0.8, 0.85), Color(0.95, 0.88, 0.75)][rng.randi() % 4])
	# D-244 (etapa 3 do plano): casinhas no estilo das casas novas: parede
	# pintada nas cores da CasaEstilo (ou tijolo), e 35% com telhado de telha
	# de verdade (outra malha, com altura fixa: o telhado não estica com os
	# andares). As de laje ficam com a caixa d'água.
	var telhados: Array = []   # [transform, cor]
	for k in casas.size():
		var p: Vector3 = casas[k]
		var andares := 1 + int(rng.randf() < 0.6) + int(rng.randf() < 0.35) + int(rng.randf() < 0.15)
		var t := Vector3(rng.randf_range(3.5, 7.0), andares * 2.9 + 1.5, rng.randf_range(3.5, 7.0))
		var giro := rng.randf_range(-0.2, 0.2)
		var b := Basis(Vector3.UP, giro).scaled(t)
		# o pé fica enterrado na encosta (casa no morro tem o andar de baixo meio no chão)
		mm.set_instance_transform(k, Transform3D(b, Vector3(p.x, p.y + t.y * 0.5 - 2.4, p.z)))
		var c: Color = tijolos[rng.randi() % tijolos.size()] if rng.randf() < 0.35 else CasaEstilo.PAREDES[rng.randi() % CasaEstilo.PAREDES.size()]
		mm.set_instance_color(k, c.darkened(rng.randf() * 0.15))
		var topo := p.y + t.y - 2.4
		if rng.randf() < 0.35:
			var bt := Basis(Vector3.UP, giro).scaled(Vector3(t.x + 0.7, minf(t.z, t.x) * 0.24 + 0.4, t.z + 0.7))
			telhados.append([Transform3D(bt, Vector3(p.x, topo - 0.15, p.z)), CasaEstilo.TELHA.lerp(CasaEstilo.TELHA_ESCURA, rng.randf() * 0.6)])
		elif rng.randf() < 0.6:
			caixas_dagua.append(Vector3(p.x + rng.randf_range(-1.0, 1.0), topo, p.z + rng.randf_range(-1.0, 1.0)))
	var no := MultiMeshInstance3D.new()
	no.name = "Casinhas"
	no.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/casinha_longe.gdshader")
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	_telhados_longe(pai, telhados)
	var mc := MultiMesh.new()
	mc.transform_format = MultiMesh.TRANSFORM_3D
	var cil := CylinderMesh.new()
	cil.top_radius = 0.75
	cil.bottom_radius = 0.65
	cil.height = 1.0
	cil.radial_segments = 6 if celular else 8   # D-227: centenas de caixas d'água ao longe
	cil.rings = 0
	mc.mesh = cil
	mc.instance_count = caixas_dagua.size()
	for k in caixas_dagua.size():
		mc.set_instance_transform(k, Transform3D(Basis(), (caixas_dagua[k] as Vector3) + Vector3(0.0, 0.5, 0.0)))
	var nc := MultiMeshInstance3D.new()
	nc.name = "CaixasDagua"
	nc.multimesh = mc
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.16, 0.36, 0.72)
	azul.roughness = 0.6
	nc.material_override = azul
	nc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(nc)


## D-244: telhados de duas águas das casinhas de longe (uma malha só,
## instanciada): 10 triângulos cada, telha laranja com a cumeeira escura.
static func _telhados_longe(pai: Node3D, telhados: Array) -> void:
	if telhados.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# unidade: base de 1 × 1 em y = 0, cumeeira ao longo de x em y = 1
	var a := Vector3(-0.5, 0.0, -0.5)
	var b := Vector3(0.5, 0.0, -0.5)
	var c := Vector3(0.5, 0.0, 0.5)
	var d := Vector3(-0.5, 0.0, 0.5)
	var e := Vector3(-0.5, 1.0, 0.0)
	var f := Vector3(0.5, 1.0, 0.0)
	var tris := [[a, e, f], [a, f, b], [d, c, f], [d, f, e], [a, d, e], [b, f, c], [a, b, c], [a, c, d]]
	for tri in tris:
		var n: Vector3 = ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
		for v: Vector3 in tri:
			st.set_normal(-n)
			# a cumeeira mais escura (a cor da instância multiplica)
			st.set_color(Color(1, 1, 1) if v.y < 0.5 else Color(0.78, 0.74, 0.72))
			st.add_vertex(v)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = telhados.size()
	for k in telhados.size():
		mm.set_instance_transform(k, telhados[k][0])
		mm.set_instance_color(k, telhados[k][1])
	var no := MultiMeshInstance3D.new()
	no.name = "TelhadosLonge"
	no.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)


## Pipas da galera nas lajes do morro (enfeite de longe: balançam no vento,
## cada uma com a sua linha descendo até uma laje). Não são física.
static func _pipas_do_morro(pai: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var losango := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0.7, 0), Vector3(-0.5, 0.1, 0), Vector3(0, -0.6, 0), Vector3(0.5, 0.1, 0)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	losango.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mm.mesh = losango
	var n := 42
	mm.instance_count = n
	var linhas := SurfaceTool.new()
	linhas.begin(Mesh.PRIMITIVE_LINES)
	var cores := [Color(0.95, 0.2, 0.15), Color(0.1, 0.4, 0.95), Color(1.0, 0.85, 0.1), Color(0.1, 0.7, 0.3), Color(0.9, 0.2, 0.8), Color(0.95, 0.95, 0.95), Color(0.08, 0.08, 0.08)]
	for k in n:
		var x := rng.randf_range(-600.0, 600.0)
		var z := rng.randf_range(-360.0, 380.0)
		if MORRO_PLATO.grow(20.0).has_point(Vector2(x, z)):
			z += 260.0 if z > -25.0 else -200.0
		var chao := maxf(altura_morro(x, z), MORRO_MAR + 5.0)
		var alto := chao + rng.randf_range(25.0, 60.0)
		var pipa := Vector3(x + rng.randf_range(-15.0, 15.0), alto, z - rng.randf_range(20.0, 45.0))
		var esc := rng.randf_range(1.0, 1.4)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * esc), pipa))
		mm.set_instance_color(k, cores[rng.randi() % cores.size()])
		linhas.add_vertex(pipa + Vector3(0.0, 0.1, 0.0))
		linhas.add_vertex(Vector3(x, chao + 3.0, z))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/pipa_longe.gdshader")
	var no := MultiMeshInstance3D.new()
	no.name = "PipasDoMorro"
	no.multimesh = mm
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(0.9, 0.9, 0.9, 0.35)
	ml.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var li := MeshInstance3D.new()
	li.name = "LinhasDoMorro"
	li.mesh = linhas.commit()
	li.material_override = ml
	li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(li)


static func _altura_serra(ruido: FastNoiseLite, x: float, z: float) -> float:
	var frente := clampf((-z - 380.0) / 160.0, 0.0, 1.0)   # começa no pé, perto do bairro
	frente = frente * frente * (3.0 - 2.0 * frente)
	var n := ruido.get_noise_2d(x, z) * 0.5 + 0.5
	var h := (25.0 + 95.0 * n * n) * frente
	# dois morros mais altos (silhueta do Rio)
	h += 70.0 * exp(-(pow((x + 60.0) / 140.0, 2.0) + pow((z + 640.0) / 110.0, 2.0)))
	h += 45.0 * exp(-(pow((x - 330.0) / 110.0, 2.0) + pow((z + 560.0) / 90.0, 2.0)))
	return h


static func _morro(pai: Node3D) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 11
	ruido.frequency = 0.0045
	ruido.fractal_octaves = 4
	var nx := 110
	var nz := 34
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	for iz in nz + 1:
		var linha: Array = []
		for ix in nx + 1:
			var x := lerpf(SERRA_X.x, SERRA_X.y, float(ix) / nx)
			var z := lerpf(SERRA_Z.y, SERRA_Z.x, float(iz) / nz)
			linha.append(Vector3(x, _altura_serra(ruido, x, z) - 1.0, z))
		pts.append(linha)
	for iz in nz:
		for ix in nx:
			var a: Vector3 = pts[iz][ix]
			var b: Vector3 = pts[iz][ix + 1]
			var c: Vector3 = pts[iz + 1][ix]
			var d: Vector3 = pts[iz + 1][ix + 1]
			for v in [a, c, b, b, c, d]:
				st.add_vertex(v)
	st.index()   # D-239: normais suaves
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/morro.gdshader")
	mat.set_shader_parameter("so_mata", true)
	var m := MeshInstance3D.new()
	m.name = "Serra"
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	# D-240: a serra do Cristo sem as casinhas (o Lucas quer o fundo mais limpo:
	# só a mata, as pedras e o Cristo)
	_favela(pai, ruido, false)
	_cristo(pai, ruido)


## D-095: estátua de braços abertos no pico mais alto da serra, virada para o
## bairro (como o Cristo no Corcovado). Peças simples, pedra clara; vista de
## longe, é a silhueta que conta.
static func _cristo(pai: Node3D, ruido: FastNoiseLite, onde := Vector3.INF) -> void:
	var melhor := Vector3(-60.0, 0.0, -640.0)
	if onde != Vector3.INF:
		melhor = onde
	else:
		for ix in range(-6, 7):
			for iz in range(-6, 7):
				var x := -60.0 + ix * 15.0
				var z := -640.0 + iz * 15.0
				var h := _altura_serra(ruido, x, z)
				if h > melhor.y:
					melhor = Vector3(x, h, z)
	var raiz := Node3D.new()
	raiz.name = "Cristo"
	raiz.position = melhor + Vector3(0.0, -3.0, 0.0)
	# D-352: virado para o bairro (o centro do mapa)
	raiz.rotation.y = atan2(-melhor.x, -melhor.z)
	pai.add_child(raiz)
	# D-352: o Cristo mais realista (game/world/cristo.gd): pedra-sabão clara
	# um pouco esverdeada, o pedestal de concreto mais cinza e a porta escura
	var s := 1.5   # um pouco maior que o de verdade, para aparecer de longe
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color(0.86, 0.87, 0.82)
	pedra.roughness = 0.82
	var base := StandardMaterial3D.new()
	base.albedo_color = Color(0.76, 0.75, 0.71)
	base.roughness = 0.9
	var escuro := StandardMaterial3D.new()
	escuro.albedo_color = Color(0.16, 0.14, 0.12)
	escuro.roughness = 0.9
	for p in [[CristoMalha.malha(s), pedra, "Estatua"], [CristoMalha.pedestal(s), base, "Pedestal"], [CristoMalha.porta(s), escuro, "Porta"]]:
		var mi := MeshInstance3D.new()
		mi.name = p[2]
		mi.mesh = p[0]
		mi.material_override = p[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)


const CristoMalha := preload("res://game/world/cristo.gd")


static func _malha_caixa(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


static func _malha_cilindro(cima: float, baixo: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = cima
	c.bottom_radius = baixo
	c.height = altura
	c.radial_segments = 14
	return c


static func _favela(pai: Node3D, ruido: FastNoiseLite, com_casas := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	if not com_casas:
		_mata_da_serra(pai, ruido, rng, FastNoiseLite.new(), false)
		return
	var mancha := FastNoiseLite.new()   # onde é favela e onde é mata
	mancha.seed = 5
	mancha.frequency = 0.012
	var casas: Array = []
	for k in 30000:
		if casas.size() >= 2600:
			break
		var x := rng.randf_range(-620.0, 620.0)
		var z := rng.randf_range(-640.0, -395.0)
		var h := _altura_serra(ruido, x, z)
		if h < 2.0 or h > 70.0:
			continue
		if mancha.get_noise_2d(x, z) < -0.05:
			continue   # mancha de mata no meio da favela
		# encosta muito íngreme não tem casa
		var dx := _altura_serra(ruido, x + 3.0, z) - h
		var dz := _altura_serra(ruido, x, z + 3.0) - h
		if Vector2(dx, dz).length() / 3.0 > 0.9:
			continue
		casas.append(Vector3(x, h, z))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var caixa := BoxMesh.new()
	caixa.size = Vector3.ONE
	mm.mesh = caixa
	mm.instance_count = casas.size()
	var caixas_dagua: Array = []
	var tijolos := [Color(0.62, 0.32, 0.2), Color(0.7, 0.38, 0.24), Color(0.55, 0.28, 0.19), Color(0.66, 0.42, 0.3)]
	for k in casas.size():
		var p: Vector3 = casas[k]
		var andares := 1 + int(rng.randf() < 0.55) + int(rng.randf() < 0.25)
		var t := Vector3(rng.randf_range(3.5, 6.5), andares * 2.9, rng.randf_range(3.5, 6.5))
		var b := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)).scaled(t)
		mm.set_instance_transform(k, Transform3D(b, Vector3(p.x, p.y + t.y * 0.5 - 1.2, p.z)))
		var c: Color
		if rng.randf() < 0.55:
			c = tijolos[rng.randi() % tijolos.size()]
		else:
			c = CORES_PAREDE[rng.randi() % CORES_PAREDE.size()]
		mm.set_instance_color(k, c.darkened(rng.randf() * 0.2))
		if rng.randf() < 0.4:
			caixas_dagua.append(Vector3(p.x + rng.randf_range(-1.0, 1.0), p.y + t.y - 1.2, p.z + rng.randf_range(-1.0, 1.0)))
	var no := MultiMeshInstance3D.new()
	no.name = "Casinhas"
	no.multimesh = mm
	# D-085: material leve (sem fotos): de longe não se vê a textura e pesava
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/casinha_longe.gdshader")
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	# caixas d'água azuis nas lajes
	var mc := MultiMesh.new()
	mc.transform_format = MultiMesh.TRANSFORM_3D
	var cil := CylinderMesh.new()
	cil.top_radius = 0.75
	cil.bottom_radius = 0.65
	cil.height = 1.0
	cil.radial_segments = 6 if celular else 8   # D-227: centenas de caixas d'água ao longe
	cil.rings = 0
	mc.mesh = cil
	mc.instance_count = caixas_dagua.size()
	for k in caixas_dagua.size():
		mc.set_instance_transform(k, Transform3D(Basis(), (caixas_dagua[k] as Vector3) + Vector3(0.0, 0.5, 0.0)))
	var nc := MultiMeshInstance3D.new()
	nc.name = "CaixasDagua"
	nc.multimesh = mc
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.16, 0.36, 0.72)
	azul.roughness = 0.6
	nc.material_override = azul
	nc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(nc)
	# árvores espalhadas no meio das casas e na mata
	_mata_da_serra(pai, ruido, rng, mancha, true)


## Árvores da serra: no meio das casas e na mata; sem casas (D-240), a mata
## cobre a serra toda.
static func _mata_da_serra(pai: Node3D, ruido: FastNoiseLite, rng: RandomNumberGenerator, mancha: FastNoiseLite, com_casas: bool) -> void:
	_materiais_arvore()
	var ma := MultiMesh.new()
	ma.transform_format = MultiMesh.TRANSFORM_3D
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 1.7
	bola.radial_segments = 10
	bola.rings = 6
	ma.mesh = bola
	var arvores: Array = []
	var maximo := 1400 if qualidade == "leve" or not _cartoes_existem() else (2600 if qualidade == "ultra" else 2000)
	for k in 9000:
		if arvores.size() >= maximo:
			break
		var x := rng.randf_range(-700.0, 700.0)
		var z := rng.randf_range(-740.0, -390.0)
		var h := _altura_serra(ruido, x, z)
		if h < 1.0:
			continue
		if not com_casas:
			# D-241: sem as casinhas, árvore só onde a encosta segura terra: nas
			# partes íngremes aparece a pedra do morro (o Lucas: "só mato não fica legal")
			var gx := _altura_serra(ruido, x + 3.0, z) - h
			var gz := _altura_serra(ruido, x, z + 3.0) - h
			if Vector2(gx, gz).length() / 3.0 > 0.55 or rng.randf() < 0.35:
				continue
		var na_mata := not com_casas or mancha.get_noise_2d(x, z) < -0.05 or h > 70.0
		if not na_mata and rng.randf() > 0.15:
			continue
		arvores.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(3.0, 6.0)), Vector3(x, h + 1.5, z)))
	if _cartoes_existem():
		# D-100: árvores de verdade (cartões) no lugar das bolas verdes
		var bases: Array = []
		for t in arvores:
			bases.append([(t as Transform3D).origin - Vector3(0.0, 1.5, 0.0), (t as Transform3D).basis.get_scale().x / 4.5])
		_mata_cartoes(pai, bases, rng, "MataDaSerra")
		return
	ma.instance_count = arvores.size()
	for k in arvores.size():
		ma.set_instance_transform(k, arvores[k])
	var na := MultiMeshInstance3D.new()
	na.name = "MataDaSerra"
	na.multimesh = ma
	var copa := ShaderMaterial.new()
	copa.shader = load("res://game/world/shaders/copa_longe.gdshader")   # D-085: sólida e leve
	na.material_override = copa
	na.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(na)


## Orla da praia (D-063): coqueiros no calçadão, quiosques, guarda-sóis
## coloridos na areia e postes da avenida.
static func _orla(pai: Node3D, rng: RandomNumberGenerator) -> void:
	for x in range(-150, 151, 14):
		_coqueiro(pai, Vector3(float(x) + rng.randf_range(-2.0, 2.0), 0.0, -31.0), rng)
	for x in range(-140, 141, 45):
		_quiosque(pai, Vector3(float(x) + 7.0, 0.0, -34.0), rng)
	var cores := [Color(0.95, 0.2, 0.2), Color(1.0, 0.85, 0.1), Color(0.15, 0.45, 0.95), Color(0.2, 0.75, 0.35), Color(1.0, 0.5, 0.1)]
	for k in 40:
		var p := Vector3(rng.randf_range(-150.0, 150.0), 0.0, rng.randf_range(-78.0, -42.0))
		_guarda_sol(pai, p, cores[rng.randi() % cores.size()])
	var anterior := Vector3.INF
	for x in range(-120, 121, 24):
		var topo := _poste(pai, Vector3(float(x), 0.0, -20.0))
		if anterior != Vector3.INF:
			_fio(pai, anterior, topo)
		anterior = topo


static func _quiosque(pai: Node3D, base: Vector3, rng: RandomNumberGenerator) -> void:
	_caixa(pai, base + Vector3(0.0, 1.2, 0.0), Vector3(3.0, 2.4, 2.4), Color(0.95, 0.95, 0.92), 0.6)
	var telhado := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 2.4
	cone.height = 1.0
	cone.radial_segments = 4
	telhado.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.albedo_color = [Color(0.1, 0.5, 0.3), Color(0.85, 0.3, 0.2), Color(0.2, 0.4, 0.8)][rng.randi() % 3]
	mat.roughness = 0.7
	telhado.material_override = mat
	telhado.position = base + Vector3(0.0, 2.9, 0.0)
	telhado.rotation.y = PI * 0.25
	pai.add_child(telhado)


static func _guarda_sol(pai: Node3D, base: Vector3, cor: Color) -> void:
	_cilindro(pai, base, 0.03, 0.03, 2.1, Color(0.9, 0.9, 0.9), 5)
	var m := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 1.2
	cone.height = 0.45
	cone.radial_segments = 10
	m.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.8
	m.material_override = mat
	m.position = base + Vector3(0.0, 2.1, 0.0)
	pai.add_child(m)


static var _mat_morros: ShaderMaterial


## D-226: a cor do ar longe (a névoa da hora do dia) no véu dos morros.
static func ar_dos_morros(cor: Color) -> void:
	if _mat_morros != null:
		_mat_morros.set_shader_parameter("ar", cor)


## D-359: dá para entrar no mar da Praia. O fundo desce devagar a partir da
## beira até MAR_FUNDO_MAX (a água chega na cintura) e para em MAR_ENTRA m.
const MAR_BEIRA := -95.0
const MAR_ENTRA := 20.0
const MAR_DESCE := 0.06        ## m de fundo por m mar adentro
const MAR_FUNDO_MAX := 0.95    ## m abaixo da areia, no máximo


static func fundo_do_mar(_x: float, z: float) -> float:
	if z >= MAR_BEIRA:
		return 0.0
	return -minf((MAR_BEIRA - z) * MAR_DESCE, MAR_FUNDO_MAX)


## D-358: as ilhas no mar (x, z, raio em x, raio em z) para a espuma do costão.
static var ilhas: Array = []
static var ilhas_alt: Array = []


## Morros saindo do mar (como os do Rio), dos dois lados da praia.
## D-226: eram meias-esferas cinza; agora pão de açúcar: paredão de pedra
## íngreme com o topo arredondado e mata nas encostas mais deitadas.
static func _morros_verdes(pai: Node3D) -> void:
	ilhas.clear()
	ilhas_alt.clear()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/shaders/pedra_mato.gdshader")
	_mat_morros = mat
	# [x, z, raio da base, altura, forma (0 = pão de açúcar, 1 = morro de mata), semente]
	for d in [[-330.0, -420.0, 82.0, 155.0, 0.0, 1], [-250.0, -470.0, 65.0, 90.0, 0.5, 2],
			[320.0, -450.0, 115.0, 135.0, 0.2, 3], [40.0, -900.0, 260.0, 80.0, 1.0, 4]]:
		var m := MeshInstance3D.new()
		m.mesh = malha_morro(float(d[2]), float(d[3]), float(d[4]), int(d[5]))
		m.material_override = mat
		m.position = Vector3(float(d[0]), -2.0, float(d[1]))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(m)
		# D-358: onde a ilha encontra a água (a espuma do mar em volta)
		var rng_i := RandomNumberGenerator.new()
		rng_i.seed = int(d[5])
		rng_i.randf()
		rng_i.randf()
		rng_i.randf()
		var alonga := 1.0 + rng_i.randf_range(0.1, 0.35)
		ilhas.append(Vector4(float(d[0]), float(d[1]), float(d[2]) * alonga, float(d[2])))
		ilhas_alt.append(float(d[3]) - 2.0)


## Malha de um morro: anéis do pé ao topo. forma 0: lados quase em pé e topo
## redondo (pão de açúcar); 1: encosta mais deitada (morro de mata). Bordas
## irregulares (ruído no raio) e um pouco mais comprido num sentido.
static func malha_morro(raio: float, altura: float, forma: float, semente: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := 26   # D-239: mais anéis e lados, com relevo (era 16 x 36, liso e facetado)
	var lados := 60
	var relevo := FastNoiseLite.new()
	relevo.seed = semente * 7 + 1
	relevo.frequency = 0.035
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var fases := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var alonga := 1.0 + rng.randf_range(0.1, 0.35)
	var pts: Array = []
	for a in aneis + 1:
		var h := float(a) / aneis
		# perfil: pão de açúcar (paredão) misturado com domo deitado
		var r_pao := pow(maxf(1.0 - pow(h, 2.4), 0.0), 0.42)
		var r_domo := sqrt(maxf(1.0 - h, 0.0)) * (1.0 - h * 0.25)
		var rr := lerpf(r_pao, r_domo, forma)
		var linha: Array = []
		for s in lados:
			var ang := TAU * float(s) / lados
			var irreg := 1.0 + 0.09 * sin(ang * 3.0 + fases[0]) + 0.05 * sin(ang * 7.0 + fases[1] + h * 3.0) + 0.03 * sin(ang * 13.0 + fases[2])
			var r := raio * rr * irreg
			var p := Vector3(cos(ang) * r * alonga, h * altura * (1.0 + 0.04 * sin(ang * 2.0 + fases[2])), sin(ang) * r)
			# D-239: lombadas e grotas (o morro não é um domo liso); some no topo e no pé
			var lomb := relevo.get_noise_3d(p.x, p.y, p.z) * sin(h * PI) * raio * 0.07
			p += Vector3(cos(ang), 0.0, sin(ang)) * lomb
			linha.append(p)
		pts.append(linha)
	for a in aneis:
		for s in lados:
			var s2 := (s + 1) % lados
			var p00: Vector3 = pts[a][s]
			var p01: Vector3 = pts[a][s2]
			var p10: Vector3 = pts[a + 1][s]
			var p11: Vector3 = pts[a + 1][s2]
			for v in [p00, p10, p11, p00, p11, p01]:
				st.add_vertex(v)
	st.index()   # D-239: vértices compartilhados = normais suaves (sem faceta)
	# D-239: a ordem dos triângulos dava normais para dentro (o alto do morro
	# ficava "de cabeça para baixo": escuro e com cor de paredão)
	st.generate_normals(true)
	return st.commit()


# ---------------------------------------------------------------------------
# D-069: fachadas 3D. Janelas com vidro, caixilho, peitoril e grade; portas;
# sacadas com guarda-corpo; ar-condicionado; beiral da laje; pilares e vigas
# nas casas de tijolo. Tudo vai para DUAS malhas só (detalhes e vidros), para
# o celular desenhar rápido.

static var _det: RefCounted   ## MalhaLeve (D-157)
static var _vid: RefCounted
static var _met: RefCounted   ## D-149: caixilhos e grades de metal (brilham de leve)
static var _janelas_luz: Array = []   ## D-150: [centro, normal, eixo, largura, altura, variação] de cada janela

const COR_CAIXILHO := [Color(0.88, 0.88, 0.86), Color(0.72, 0.74, 0.76), Color(0.4, 0.26, 0.16), Color(0.15, 0.15, 0.16)]
const COR_CONCRETO := Color(0.6, 0.59, 0.56)
const COR_GRADE := Color(0.12, 0.12, 0.13)


static func _st_caixa(st, c: Vector3, t: Vector3, cor: Color) -> void:
	if st == null:
		return
	var h := t * 0.5
	var faces := [
		[Vector3.RIGHT, Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, -h.y, h.z)],
		[Vector3.LEFT, Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z), Vector3(-h.x, -h.y, -h.z)],
		[Vector3.UP, Vector3(-h.x, h.y, -h.z), Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z)],
		[Vector3.DOWN, Vector3(-h.x, -h.y, h.z), Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z)],
		[Vector3.BACK, Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, -h.y, h.z)],
		[Vector3.FORWARD, Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, -h.y, -h.z)],
	]
	st.set_color(cor)
	for f in faces:
		st.set_normal(f[0])
		# D-251: na ordem em que o Godot desenha a face de fora (antes a caixa
		# ficava "do avesso": de fora só se via a face de dentro)
		for i in [1, 3, 2, 1, 4, 3]:
			st.add_vertex(c + (f[i] as Vector3))


## D-122: tubo redondo (corrimão de ferro) de a até b, com tampas.
static func _st_tubo(st, a: Vector3, b: Vector3, raio: float, cor: Color, lados := 8) -> void:
	if st == null or a.distance_to(b) < 1e-4:
		return
	var eixo := (b - a).normalized()
	var ref := Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var v := eixo.cross(u).normalized()
	st.set_color(cor)
	var tri := func(p0: Vector3, p1: Vector3, p2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, nf: Vector3) -> void:
		# D-251: a face da frente do Godot é a do sentido horário (antes ficava
		# a de dentro: o tubo aceso do lado contrário ao sol)
		if (p1 - p0).cross(p2 - p0).dot(nf) > 0.0:
			var tp := p1
			p1 = p2
			p2 = tp
			var tn := n1
			n1 = n2
			n2 = tn
		st.set_normal(n0)
		st.add_vertex(p0)
		st.set_normal(n1)
		st.add_vertex(p1)
		st.set_normal(n2)
		st.add_vertex(p2)
	for k in lados:
		var a0 := TAU * k / lados
		var a1 := TAU * (k + 1) / lados
		var n0 := u * cos(a0) + v * sin(a0)
		var n1 := u * cos(a1) + v * sin(a1)
		var nm := (n0 + n1).normalized()
		tri.call(a + n0 * raio, b + n0 * raio, b + n1 * raio, n0, n0, n1, nm)
		tri.call(a + n0 * raio, b + n1 * raio, a + n1 * raio, n0, n1, n1, nm)
		tri.call(b, b + n0 * raio, b + n1 * raio, eixo, eixo, eixo, eixo)
		tri.call(a, a + n1 * raio, a + n0 * raio, -eixo, -eixo, -eixo, -eixo)


## D-122: corrimão de verdade numa escada: pilares redondos, barra de mão
## contínua (tubo) acompanhando a inclinação, barra do meio e curva no alto
## até o patamar. pe/topo = pontos da quina dos degraus (no lado de fora).
static func _corrimao(st, pe: Vector3, topo: Vector3, fim_patamar: Vector3, pilares: int) -> void:
	var ferro := Color(0.16, 0.16, 0.18)
	var alto := Vector3(0.0, 0.95, 0.0)
	var meio := Vector3(0.0, 0.48, 0.0)
	for k in pilares + 1:
		var p := pe.lerp(topo, float(k) / pilares)
		_st_tubo(st, p, p + alto, 0.022, ferro)
	_st_tubo(st, pe + alto, topo + alto, 0.03, ferro, 10)
	_st_tubo(st, pe + meio, topo + meio, 0.018, ferro)
	# no patamar: a barra continua reta até a parede, com o último pilar
	_st_tubo(st, topo + alto, fim_patamar + alto, 0.03, ferro, 10)
	_st_tubo(st, topo + meio, fim_patamar + meio, 0.018, ferro)
	_st_tubo(st, fim_patamar, fim_patamar + alto, 0.022, ferro)
	# ponta de baixo: a barra desce até o chão (acabamento, sem ponta solta)
	_st_tubo(st, pe + alto, pe + alto + (pe - topo).normalized() * 0.12 - Vector3(0.0, 0.1, 0.0), 0.03, ferro, 10)


## Caixa presa numa parede: u = ao longo da parede, y = altura, d = para fora.
## tu, ty, td = tamanho nessas direções.
static func _na_parede(st, parede: Dictionary, u: float, y: float, d: float, tu: float, ty: float, td: float, cor: Color) -> void:
	var n: Vector3 = parede["n"]
	var eixo: Vector3 = parede["u"]
	var c: Vector3 = (parede["c"] as Vector3) + eixo * u + Vector3(0.0, y, 0.0) + n * d
	var t := Vector3(absf(eixo.x) * tu + absf(n.x) * td, ty, absf(eixo.z) * tu + absf(n.z) * td)
	_st_caixa(st, c, t, cor)


static func _fachada(base: Vector3, tamanho: Vector3, tijolo: bool, frente: float, comercio: bool, laje: bool, rng: RandomNumberGenerator) -> void:
	var paredes := [
		{"n": Vector3(0, 0, frente), "u": Vector3.RIGHT, "c": base + Vector3(0, 0, frente * tamanho.z * 0.5), "l": tamanho.x, "frente": true},
		{"n": Vector3(0, 0, -frente), "u": Vector3.RIGHT, "c": base + Vector3(0, 0, -frente * tamanho.z * 0.5), "l": tamanho.x, "frente": false},
		{"n": Vector3.RIGHT, "u": Vector3.BACK, "c": base + Vector3(tamanho.x * 0.5, 0, 0), "l": tamanho.z, "frente": false},
		{"n": Vector3.LEFT, "u": Vector3.BACK, "c": base + Vector3(-tamanho.x * 0.5, 0, 0), "l": tamanho.z, "frente": false},
	]
	var andares := maxi(1, int(round(tamanho.y / 3.0)))
	var caixilho: Color = COR_CAIXILHO[rng.randi() % COR_CAIXILHO.size()]
	var com_grade := rng.randf() < 0.45
	for p in paredes:
		var e_frente: bool = p["frente"]
		var l: float = p["l"]
		var modulos := maxi(1, int(l / 2.7))
		var porta_mod := rng.randi() % modulos
		for f in andares:
			var y0 := f * 3.0
			for i in modulos:
				var u := -l * 0.5 + (i + 0.5) * l / modulos
				if e_frente and f == 0 and i == porta_mod:
					if not comercio:
						_porta(p, u, y0, caixilho, rng)
					continue
				if rng.randf() > (0.85 if e_frente else 0.55):
					continue
				_janela(p, u, y0, caixilho, com_grade and f == 0, rng)
				if f > 0 and rng.randf() < 0.12:
					_na_parede(_det, p, u + rng.randf_range(-0.3, 0.3), y0 + 0.55, 0.16, 0.75, 0.45, 0.3, Color(0.9, 0.89, 0.85))   # ar-condicionado
			# sacada na frente de alguns andares de cima
			if e_frente and f > 0 and rng.randf() < 0.3:
				_sacada(p, rng.randf_range(-0.2, 0.2) * l, y0, l * rng.randf_range(0.4, 0.65), Color(0.15, 0.15, 0.16) if rng.randf() < 0.6 else caixilho)
		# faixa entre andares (reboco) ou vigas (tijolo)
		for f in range(1, andares + 1):
			var yv := f * 3.0 - 0.1
			if yv > tamanho.y + 0.01:
				break
			if tijolo:
				_na_parede(_det, p, 0.0, yv - 0.05, 0.02, l + 0.04, 0.22, 0.06, COR_CONCRETO)
			elif f < andares:
				_na_parede(_det, p, 0.0, yv, 0.02, l, 0.08, 0.04, Color(0.82, 0.8, 0.76))
	# D-101: mais coisa de bairro de verdade na fachada da frente
	var pf: Dictionary = paredes[0]
	var lf: float = pf["l"]
	# relógio de luz (caixa cinza com visor) perto da porta
	var ur := rng.randf_range(-0.35, 0.35) * lf
	_na_parede(_det, pf, ur, 1.5, 0.08, 0.32, 0.42, 0.16, Color(0.62, 0.63, 0.6))
	_na_parede(_vid, pf, ur, 1.58, 0.165, 0.18, 0.12, 0.01, Color.WHITE)
	# fio de luz saindo do relógio até o alto da parede
	_na_parede(_det, pf, ur + 0.1, 1.72 + (tamanho.y - 1.9) * 0.5, 0.05, 0.025, tamanho.y - 1.9, 0.025, Color(0.08, 0.08, 0.08))
	# cano de descida da calha num canto (PVC claro ou ferro escuro)
	if laje or rng.randf() < 0.6:
		var lado_cano := (0.5 if rng.randf() < 0.5 else -0.5) * lf - signf(rng.randf() - 0.5) * 0.25
		var cor_cano := Color(0.85, 0.85, 0.82) if rng.randf() < 0.6 else Color(0.25, 0.25, 0.26)
		_na_parede(_det, pf, lado_cano, tamanho.y * 0.5, 0.09, 0.09, tamanho.y, 0.09, cor_cano)
		_na_parede(_det, pf, lado_cano, 0.15, 0.2, 0.12, 0.06, 0.28, cor_cano)
	# ar-condicionado também no térreo de algumas casas
	if not comercio and rng.randf() < 0.3:
		_na_parede(_det, pf, rng.randf_range(-0.4, 0.4) * lf, 2.35, 0.16, 0.75, 0.45, 0.3, Color(0.9, 0.89, 0.85))
	# número da casa (plaquinha)
	if rng.randf() < 0.6:
		_na_parede(_det, pf, ur - 0.55, 2.0, 0.025, 0.22, 0.14, 0.02, [Color(0.1, 0.25, 0.6), Color(0.95, 0.95, 0.92), Color(0.6, 0.15, 0.1)][rng.randi() % 3])
	# toldo listrado no comércio
	if comercio:
		var c1: Color = [Color(0.85, 0.15, 0.12), Color(0.1, 0.45, 0.25), Color(0.15, 0.3, 0.7), Color(0.95, 0.7, 0.1)][rng.randi() % 4]
		var faixas := maxi(4, int(lf * 0.7 / 0.35))
		var largura_t := lf * 0.7
		for k in faixas:
			var uk := -largura_t * 0.5 + (k + 0.5) * largura_t / faixas
			_na_parede(_det, pf, uk, 2.75, 0.5, largura_t / faixas, 0.05, 1.0, c1 if k % 2 == 0 else Color(0.95, 0.94, 0.9))
		_na_parede(_det, pf, 0.0, 2.65, 1.0, largura_t, 0.22, 0.03, c1)
	if tijolo:
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				_st_caixa(_det, base + Vector3(sx * tamanho.x, tamanho.y * 0.5, sz * tamanho.z), Vector3(0.26, tamanho.y, 0.26), COR_CONCRETO)
	if laje:
		# beiral: a borda da laje sobrando um pouco para fora
		# D-122: o alto do beiral ficava EXATAMENTE na altura do alto da casa:
		# duas faces no mesmo plano (z-fighting) — a laje "piscava" ao mexer a
		# câmera. Agora a laje de concreto fica 3 cm acima e cobre o alto todo.
		_st_caixa(_det, base + Vector3(0.0, tamanho.y - 0.065, 0.0), Vector3(tamanho.x + 0.3, 0.19, tamanho.z + 0.3), COR_CONCRETO)


static func _janela(p: Dictionary, u: float, y0: float, caixilho: Color, grade: bool, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(1.0, 1.4)
	var h := 1.15
	var yc := y0 + 1.0 + h * 0.5
	# D-149: janela de verdade — vão escuro em volta (dá profundidade), vidro,
	# caixilho de metal (alumínio/ferro pintado) e, em parte delas, o modelo
	# basculante (tiras horizontais) em vez das duas folhas. Variação por um
	# número tirado do lugar (sem sortear: o resto do bairro sai igual).
	var c: Vector3 = (p["c"] as Vector3) + (p["u"] as Vector3) * u
	var var_j := fposmod(sin(c.x * 12.9898 + c.z * 78.233 + y0 * 3.17) * 43758.5453, 1.0)
	_na_parede(_det, p, u, yc, 0.004, w + 0.14, h + 0.14, 0.01, Color(0.16, 0.15, 0.14))   # vão
	_na_parede(_vid, p, u, yc, 0.015, w, h, 0.03, Color.WHITE)          # vidro
	# D-150: guarda a janela para acender à noite
	_janelas_luz.append([(p["c"] as Vector3) + (p["u"] as Vector3) * u + Vector3(0.0, yc, 0.0), p["n"], p["u"], w, h, var_j])
	var e := 0.055
	_na_parede(_met, p, u, yc + h * 0.5, 0.04, w + e * 2.0, e, 0.07, caixilho)   # caixilho
	_na_parede(_met, p, u, yc - h * 0.5, 0.04, w + e * 2.0, e, 0.07, caixilho)
	_na_parede(_met, p, u - w * 0.5, yc, 0.04, e, h, 0.07, caixilho)
	_na_parede(_met, p, u + w * 0.5, yc, 0.04, e, h, 0.07, caixilho)
	if var_j < 0.35:
		# basculante: tiras de vidro inclinadas (as travessas)
		for k in range(1, 5):
			_na_parede(_met, p, u, yc - h * 0.5 + h * float(k) / 5.0, 0.045, w, 0.025, 0.05, caixilho)
		_na_parede(_met, p, u, yc, 0.04, 0.03, h, 0.05, caixilho)
	else:
		# duas folhas de correr, uma na frente da outra
		_na_parede(_met, p, u - w * 0.25, yc, 0.03, 0.035, h, 0.04, caixilho)
		_na_parede(_met, p, u + w * 0.25, yc, 0.05, 0.035, h, 0.04, caixilho)
		_na_parede(_met, p, u, yc, 0.04, 0.035, h, 0.05, caixilho)          # folha do meio
		_na_parede(_met, p, u, yc + h * 0.18, 0.04, w, 0.02, 0.04, caixilho)
	_na_parede(_det, p, u, y0 + 0.97, 0.08, w + 0.24, 0.05, 0.16, COR_CONCRETO)   # peitoril
	_na_parede(_det, p, u, yc + h * 0.5 + 0.1, 0.05, w + 0.2, 0.08, 0.1, COR_CONCRETO.darkened(0.05))   # verga
	if grade:
		var barras := int(w / 0.12)
		for k in barras + 1:
			_na_parede(_met, p, u - w * 0.5 + k * w / barras, yc, 0.11, 0.018, h, 0.018, COR_GRADE)
		for yy in [yc - h * 0.45, yc + h * 0.45]:
			_na_parede(_met, p, u, yy, 0.11, w, 0.025, 0.025, COR_GRADE)


static func _porta(p: Dictionary, u: float, y0: float, caixilho: Color, rng: RandomNumberGenerator) -> void:
	var madeira := Color(0.36, 0.22, 0.12) if rng.randf() < 0.5 else Color(0.2, 0.24, 0.28)
	_na_parede(_det, p, u, y0 + 1.05, 0.025, 0.92, 2.1, 0.05, madeira)
	_na_parede(_det, p, u, y0 + 2.14, 0.05, 1.08, 0.08, 0.08, caixilho)
	_na_parede(_det, p, u - 0.5, y0 + 1.05, 0.05, 0.08, 2.1, 0.08, caixilho)
	_na_parede(_det, p, u + 0.5, y0 + 1.05, 0.05, 0.08, 2.1, 0.08, caixilho)
	_na_parede(_det, p, u + 0.32, y0 + 1.0, 0.07, 0.05, 0.05, 0.05, Color(0.75, 0.7, 0.5))   # maçaneta
	_na_parede(_det, p, u, y0 + 0.06, 0.25, 1.2, 0.12, 0.5, COR_CONCRETO)     # degrau


static func _sacada(p: Dictionary, u: float, y0: float, largura: float, cor: Color) -> void:
	_na_parede(_det, p, u, y0 + 0.06, 0.55, largura, 0.12, 1.1, COR_CONCRETO)
	_na_parede(_met, p, u, y0 + 1.05, 1.06, largura, 0.05, 0.05, cor)     # corrimão
	var postes := int(largura / 0.14)
	for k in postes + 1:
		_na_parede(_met, p, u - largura * 0.5 + k * largura / postes, y0 + 0.6, 1.06, 0.025, 0.9, 0.025, cor)
	for lado in [-0.5, 0.5]:
		_na_parede(_met, p, u + lado * largura, y0 + 1.05, 0.55, 0.05, 0.05, 1.05, cor)
		for k in 7:
			_na_parede(_met, p, u + lado * largura, y0 + 0.6, 0.08 + k * 0.15, 0.025, 0.9, 0.025, cor)


## D-158: tamanho dos blocos do chão em que as malhas juntadas são separadas.
const BLOCO := 32.0


static func _fechar_detalhes(raiz: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.1, 0.13, 0.17)
	vidro.metallic = 0.7
	vidro.roughness = 0.06
	vidro.metallic_specular = 0.9
	vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	# D-149: caixilhos, grades e corrimãos: metal pintado (brilho de leve)
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.45
	metal.roughness = 0.38
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	# D-158: um pedaço por bloco do chão; detalhe pequeno não faz sombra e
	# some de longe (antes: 1 malha do bairro inteiro, sempre desenhada,
	# inclusive em cada passada da sombra)
	for item in [[_det, mat, "Fachadas", 220.0], [_vid, vidro, "Vidros", 130.0], [_met, metal, "Caixilhos", 110.0]]:
		var k := 0
		for malha in (item[0] as RefCounted).call("commit_blocos"):
			var mi := MeshInstance3D.new()
			mi.name = "%s%d" % [item[2], k] if k > 0 else String(item[2])
			mi.mesh = malha
			mi.material_override = item[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = float(item[3])
			mi.visibility_range_end_margin = 10.0
			raiz.add_child(mi)
			k += 1
	_det = null
	_vid = null
	_met = null


# ---------------- D-135: postes acesos à noite ----------------

## Postes com luminária acesa nas calçadas de todas as ruas, com a poça de luz
## no chão (barata: um desenho só, somado à cor do chão). No computador, as
## luzes perto da laje do jogador também iluminam de verdade (OmniLight3D).
static func luzes_da_noite(pai: Node3D, centro: Vector3, luzes_reais: int) -> void:
	var raiz := Node3D.new()
	raiz.name = "LuzesDaNoite"
	pai.add_child(raiz)
	var praia := _ruas == RUAS_PRAIA
	var lim := Rect2(-104.0, -120.0, 214.0, 190.0) if not praia else Rect2(-104.0, -34.0, 214.0, 104.0)
	if no_morro:
		lim = Rect2(-104.0, MORRO_PLATO.position.y + 3.0, 214.0, 70.0 - MORRO_PLATO.position.y - 3.0)
	var lugares: Array = []   # [base, direção para o meio da rua]
	for k in _ruas.size():
		var r: Vector4 = _ruas[k]
		var ao_longo_x := r.x < -500.0
		if ao_longo_x:
			var x := lim.position.x
			var lado := 0
			while x < lim.end.x:
				# rua da frente já tem postes do lado das casas (z = 25): luz do outro lado
				var z := (r.w + 1.0) if (k == 0 or lado % 2 == 1) else (r.z - 1.0)
				var dz := -1.0 if z > r.w else 1.0
				if lim.has_point(Vector2(x, z)):
					lugares.append([Vector3(x + 10.0, chao_y(x + 10.0, z), z), Vector3(0.0, 0.0, dz)])
				x += 14.0   # D-150: mais postes (antes 26 m): luz em cada pedaço da calçada
				lado += 1
		else:
			var z0 := maxf(r.z, lim.position.y)
			var z1 := minf(r.w, lim.end.y)
			var z := z0 + 6.0
			var lado := 0
			while z < z1:
				var x := (r.x - 1.0) if lado % 2 == 0 else (r.y + 1.0)
				var dx := 1.0 if x < r.x else -1.0
				# não põe poste no meio do cruzamento
				var no_cruzamento := false
				for o in _ruas:
					var ov: Vector4 = o
					if ov.x < -500.0 and z > ov.z - 3.0 and z < ov.w + 3.0:
						no_cruzamento = true
				if not no_cruzamento:
					lugares.append([Vector3(x, chao_y(x, z), z), Vector3(dx, 0.0, 0.0)])
				z += 13.0   # D-150: antes 24 m
				lado += 1
	var st_poste := SurfaceTool.new()
	st_poste.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_lamp := SurfaceTool.new()
	st_lamp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_poca := SurfaceTool.new()
	st_poca.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perto: Array = []
	if no_morro:
		# D-151: os postes do asfalto que desce o morro também acendem
		for pp in postes_estrada:
			var pv: Vector3 = pp
			var e := estrada_perto(pv.x, pv.z)
			var eixo: Vector2 = e[2]
			var para := Vector3(eixo.x - pv.x, 0.0, eixo.y - pv.z).normalized()
			lugares.append([pv, para, true])
	for l in lugares:
		var base: Vector3 = l[0]
		var dir: Vector3 = l[1]
		var so_luz: bool = l.size() > 2 and bool(l[2])
		var cabeca := base + Vector3(0.0, 6.2 if not so_luz else 8.4, 0.0) + dir * 1.4
		if not so_luz:
			_prisma(st_poste, base, base + Vector3(0.0, 6.4, 0.0), 0.07)
			obstaculos.add_haste(base, base + Vector3(0.0, 6.4, 0.0), 0.1, 0.4)
		_prisma(st_poste, base + Vector3(0.0, cabeca.y - base.y + 0.15, 0.0), cabeca + Vector3(0.0, 0.12, 0.0), 0.045)
		_prisma(st_lamp, cabeca + Vector3(0.0, 0.08, 0.0), cabeca - Vector3(0.0, 0.06, 0.0), 0.2)
		var chao := Vector3(cabeca.x, base.y + 0.035, cabeca.z)
		var rp := 8.5
		var n := 18
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			st_poca.set_uv(Vector2(0.0, 0.0))
			st_poca.add_vertex(chao)
			st_poca.set_uv(Vector2(1.0, 0.0))
			st_poca.add_vertex(chao + Vector3(cos(a1), 0.0, sin(a1)) * rp)
			st_poca.set_uv(Vector2(1.0, 0.0))
			st_poca.add_vertex(chao + Vector3(cos(a0), 0.0, sin(a0)) * rp)
		perto.append(cabeca)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.35, 0.36, 0.38)
	mp.roughness = 0.6
	mp.metallic = 0.4
	mp.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi_p := MeshInstance3D.new()
	st_poste.generate_normals()
	mi_p.mesh = st_poste.commit()
	mi_p.material_override = mp
	raiz.add_child(mi_p)
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(1.0, 0.85, 0.55)
	ml.emission_enabled = true
	ml.emission = Color(1.0, 0.78, 0.45)
	ml.emission_energy_multiplier = 6.0
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_l := MeshInstance3D.new()
	mi_l.mesh = st_lamp.commit()
	mi_l.material_override = ml
	mi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi_l)
	var poca := ShaderMaterial.new()
	poca.shader = load("res://game/world/shaders/poca_luz.gdshader")
	var mi_c := MeshInstance3D.new()
	mi_c.mesh = st_poca.commit()
	mi_c.material_override = poca
	mi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi_c)
	_acender_janelas(raiz)
	acender_noite(pai, true)
	# luzes de verdade nas mais perto do jogador (só no computador)
	perto.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(centro) < b.distance_squared_to(centro))
	for i in mini(luzes_reais, perto.size()):
		var luz := OmniLight3D.new()
		luz.position = (perto[i] as Vector3) - Vector3(0.0, 0.3, 0.0)
		luz.light_color = Color(1.0, 0.8, 0.52)
		luz.light_energy = 2.2
		luz.omni_range = 13.0
		luz.omni_attenuation = 1.4
		luz.shadow_enabled = false
		raiz.add_child(luz)


## D-235: acende ou apaga as luzes da noite (postes, janelas, piscina, Cristo,
## o morro lá longe) sem refazer nada: o ciclo de dia e noite chama ao
## anoitecer e ao amanhecer.
static func acender_noite(pai: Node3D, ligado: bool) -> void:
	var v := 1.0 if ligado else 0.0
	for raiz in pai.find_children("LuzesDaNoite", "Node3D", true, false):
		(raiz as Node3D).visible = ligado
	if _mat_piscina != null:
		_mat_piscina.set_shader_parameter("noite", v)   # D-150: luz da piscina acesa
	# D-150: o Cristo iluminado (como de verdade, luz branca)
	for no in pai.find_children("Cristo", "Node3D", true, false):
		for mi in (no as Node3D).find_children("*", "MeshInstance3D", true, false):
			var pedra := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if pedra == null or mi.name == "Porta":
				continue
			if not pedra.has_meta("d235"):
				pedra = pedra.duplicate()   # D-152: o material pode ser o mesmo de outras peças
				pedra.set_meta("d235", true)
				(mi as MeshInstance3D).material_override = pedra
			pedra.emission_enabled = ligado
			pedra.emission = Color(0.85, 0.9, 1.0)
			pedra.emission_energy_multiplier = 1.6
	# D-270: o letreiro da Loja de Pipa acende (neon)
	for no in pai.find_children("LojaLetreiro", "MeshInstance3D", true, false):
		var ml := (no as MeshInstance3D).material_override as StandardMaterial3D
		if ml != null:
			ml.emission_energy_multiplier = 1.1 if ligado else 0.0
	# D-272: os letreiros das lojinhas (caixa de luz)
	for no in pai.find_children("LojinhasLetreiro", "MeshInstance3D", true, false):
		var ml2 := (no as MeshInstance3D).material_override as StandardMaterial3D
		if ml2 != null:
			ml2.emission_energy_multiplier = 0.85 if ligado else 0.0
	# D-150: o morro lá longe também acende
	for no in pai.find_children("Casinhas", "MultiMeshInstance3D", true, false):
		var mt := (no as MultiMeshInstance3D).material_override as ShaderMaterial
		if mt != null:
			mt.set_shader_parameter("noite", v)


## D-150: à noite, parte das janelas acende (luz amarelada de lâmpada, umas
## poucas azuladas de TV, algumas com cortina meio fechada). Uma malha só,
## sem luz de verdade (barato no celular).
static func _acender_janelas(raiz: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_acesas := 0
	for j in _janelas_luz:
		var c: Vector3 = j[0]
		var h_j := fposmod(sin(c.x * 3.11 + c.y * 7.7 + c.z * 1.37) * 9137.5, 1.0)
		if h_j > 0.55:
			continue
		var n: Vector3 = j[1]
		var eu: Vector3 = j[2]
		var w: float = float(j[3]) * 0.96
		var hh: float = float(j[4]) * 0.94
		var cor := Color(1.0, 0.76, 0.42) if h_j > 0.08 else Color(0.55, 0.68, 1.0)   # lâmpada / TV
		cor = cor.lerp(Color(1.0, 0.9, 0.7), fposmod(h_j * 7.3, 1.0) * 0.35)
		var p0 := c + n * 0.034
		var meia_u := eu * w * 0.5
		var meia_y := Vector3(0.0, hh * 0.5, 0.0)
		# luz um pouco mais forte embaixo da cortina (metade de cima mais fraca)
		var cortina := fposmod(h_j * 13.1, 1.0) < 0.4
		var cima := cor * (0.55 if cortina else 1.0)
		st.set_color(cor)
		st.add_vertex(p0 - meia_u - meia_y)
		st.add_vertex(p0 + meia_u - meia_y)
		st.set_color(cima)
		st.add_vertex(p0 + meia_u + meia_y)
		st.set_color(cor)
		st.add_vertex(p0 - meia_u - meia_y)
		st.set_color(cima)
		st.add_vertex(p0 + meia_u + meia_y)
		st.add_vertex(p0 - meia_u + meia_y)
		n_acesas += 1
	if n_acesas == 0:
		return
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.4, 1.4, 1.4)   # um pouco acima de 1: o brilho da noite pega
	var mi := MeshInstance3D.new()
	mi.name = "JanelasAcesas"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)


## Prisma de 6 lados de a até b (poste, braço, luminária).
static func _prisma(st, a: Vector3, b: Vector3, r: float) -> void:
	var eixo := (b - a).normalized()
	var ref := Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT
	var u := eixo.cross(ref).normalized() * r
	var w := eixo.cross(u.normalized()).normalized() * r
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		var p0 := u * cos(a0) + w * sin(a0)
		var p1 := u * cos(a1) + w * sin(a1)
		# ordem dos cantos no sentido que o Godot considera "frente" (horário)
		for q in [a + p0, b + p0, b + p1, a + p0, b + p1, a + p1, b, b + p1, b + p0, a, a + p0, a + p1]:
			st.add_vertex(q)


## D-152: o bairro tinha mais de mil pecinhas paradas (paredes, telhados,
## muretas, troncos...), cada uma um desenho por quadro: o celular sofria. As
## peças simples e paradas, com o mesmo material, viram uma malha só. Fica de
## fora o que mexe, tem nome (é procurado depois), é modelo importado ou usa
## shader que depende da posição do nó.
static var juntadas := 0


## D-227: o cenário tinha ~530 mil triângulos por quadro no celular. Muitos
## vinham de formas prontas do Godot (cilindro, esfera, cápsula) com o
## detalhe padrão: um cilindro tem 64 lados e uma esfera 64 × 32 (4 mil
## triângulos) — para um poste, uma caixa-d'água ou um vaso a 30 m. Aqui elas
## ganham um detalhe do tamanho delas (no máximo 16 lados; esfera 16 × 8).
static var _primitivas_simples := {}


static func _simplificar_primitivas(raiz: Node) -> void:
	_primitivas_simples.clear()
	for no in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var m := mi.mesh
		if not (m is PrimitiveMesh):
			continue
		var nova := simples(m as PrimitiveMesh)
		if nova != m:
			mi.mesh = nova


static func simples(m: PrimitiveMesh) -> PrimitiveMesh:
	if _primitivas_simples.has(m):
		return _primitivas_simples[m]
	var n: PrimitiveMesh = m
	if m is CylinderMesh and ((m as CylinderMesh).radial_segments > 16 or (m as CylinderMesh).rings > 1):
		var c := m.duplicate() as CylinderMesh
		var r := maxf(c.top_radius, c.bottom_radius)
		c.radial_segments = clampi(int(r * 40.0) + 6, 6, 16)
		c.rings = 0
		n = c
	elif m is SphereMesh and ((m as SphereMesh).radial_segments > 16 or (m as SphereMesh).rings > 8):
		var s := m.duplicate() as SphereMesh
		s.radial_segments = clampi(int(s.radius * 24.0) + 8, 8, 16)
		s.rings = clampi(s.radial_segments / 2, 4, 8)
		n = s
	elif m is CapsuleMesh and ((m as CapsuleMesh).radial_segments > 16 or (m as CapsuleMesh).rings > 4):
		var k := m.duplicate() as CapsuleMesh
		k.radial_segments = 12
		k.rings = 3
		n = k
	elif m is TorusMesh and ((m as TorusMesh).rings > 24 or (m as TorusMesh).ring_segments > 12):
		var t := m.duplicate() as TorusMesh
		t.rings = 20
		t.ring_segments = 8
		n = t
	_primitivas_simples[m] = n
	return n


static func _juntar_malhas(raiz: Node3D) -> void:
	juntadas = 0
	# D-157: junta direto em listas (o SurfaceTool.append_from fazia a memória
	# subir ~100 MB durante a montagem; no iPhone o pico derrubava a página)
	var grupos := {}   ## [material, sombra] -> Juntador
	var tirar: Array = []
	for filho in raiz.get_children():
		if not (filho is MeshInstance3D):
			continue
		var mi := filho as MeshInstance3D
		if not String(mi.name).begins_with("@") or mi.get_child_count() > 0 or mi.get_script() != null:
			continue
		if mi.visibility_range_end > 0.0 or not mi.visible:
			continue
		var m := mi.mesh
		if m == null or not (m is PrimitiveMesh or m is ArrayMesh) or m.get_surface_count() < 1:
			continue
		# D-164: malhas de várias partes também (cada parte no grupo do seu material)
		var ok_m := true
		var mats_m: Array = []
		for sf in m.get_surface_count():
			if m is ArrayMesh and (m as ArrayMesh).surface_get_primitive_type(sf) != Mesh.PRIMITIVE_TRIANGLES:
				ok_m = false
			var mat: Material = mi.material_override if mi.material_override != null else mi.get_surface_override_material(sf)
			if mat == null:
				mat = m.surface_get_material(sf)
			if mat == null or not _material_juntavel(mat):
				ok_m = false
			mats_m.append(mat)
		if not ok_m:
			continue
		for sf in m.get_surface_count():
			var comum := _material_comum(mats_m[sf])   # D-164: materiais iguais (menos a cor) viram um só
			var chave := [comum[0], mi.cast_shadow, _bloco_de(mi.transform.origin)]   # D-158: por bloco do chão
			if not grupos.has(chave):
				grupos[chave] = Juntador.new()
			var g: Juntador = grupos[chave]
			g.juntar(m.surface_get_arrays(sf), mi.transform, comum[1], comum[2])
			g.n += 1 if m.get_surface_count() == 1 else 2
			if sf == 0:
				tirar.append([mi, chave])
	# as partes dos modelos importados leves (as casas de verdade: dezenas de
	# pedacinhos cada) também se juntam; os pesados (luminária, engradado,
	# cadeira...) ficam como estão (o Godot diminui o detalhe de longe)
	var partes: Array = []
	for filho in raiz.get_children():
		if filho is Node3D and not (filho is MeshInstance3D) and String(filho.name).begins_with("@") and filho.get_script() == null:
			if filho.find_children("*", "AnimationPlayer", true, false).is_empty() and filho.find_children("*", "Skeleton3D", true, false).is_empty():
				partes.append_array(filho.find_children("*", "MeshInstance3D", true, false))
	var tirar_partes: Array = []
	for no in partes:
		var mi := no as MeshInstance3D
		var m := mi.mesh as ArrayMesh
		if m == null or mi.get_script() != null or not mi.visible or mi.visibility_range_end > 0.0:
			continue
		var tri := 0
		var ok := true
		for sf in m.get_surface_count():
			tri += m.surface_get_array_index_len(sf) / 3 if m.surface_get_array_index_len(sf) > 0 else m.surface_get_array_len(sf) / 3
			if m.surface_get_primitive_type(sf) != Mesh.PRIMITIVE_TRIANGLES:
				ok = false
			var mat0: Material = mi.material_override if mi.material_override != null else mi.get_surface_override_material(sf)
			if mat0 == null:
				mat0 = m.surface_get_material(sf)
			if mat0 == null or not _material_juntavel(mat0):
				ok = false
		if tri > 1500 or not ok:
			continue
		var t := Transform3D.IDENTITY
		var q: Node = mi
		while q != null and q != raiz:
			if q is Node3D:
				t = (q as Node3D).transform * t
			q = q.get_parent()
		for sf in m.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override != null else mi.get_surface_override_material(sf)
			if mat == null:
				mat = m.surface_get_material(sf)
			var comum2 := _material_comum(mat)   # D-164
			var chave := [comum2[0], mi.cast_shadow, _bloco_de(t.origin)]   # D-158
			if not grupos.has(chave):
				grupos[chave] = Juntador.new()
			var g: Juntador = grupos[chave]
			g.juntar(m.surface_get_arrays(sf), t, comum2[1], comum2[2])
			g.n += 2   # parte de modelo: sempre junta
		tirar_partes.append(mi)
	for chave in grupos:
		var g: Juntador = grupos[chave]
		if g.n < 2:
			continue
		var junta := MeshInstance3D.new()
		junta.name = "Juntas%d" % juntadas
		var planta := _tipo_planta(chave[0])
		if planta != "":
			# D-227: plantas (moita, samambaia, árvore, coqueiro) por bloco, com o
			# seu lugar: longe ou fora da tela não são desenhadas (antes a malha
			# ficava no ponto 0 e era desenhada sempre, com milhares de folhas)
			var c := g.centro()
			junta.mesh = g.malha(c)
			junta.position = c
			var pequena := planta == "pequena"
			# D-243: no celular as árvores sumiam a 130 m e ficava um vão pelado
			# até a mata da serra; agora vão até 200 m (moitas 55 → 70 m)
			junta.visibility_range_end = (70.0 if pequena else 200.0) if celular else (110.0 if pequena else 260.0)
			junta.visibility_range_end_margin = 12.0
		else:
			junta.mesh = g.malha()
		junta.material_override = chave[0]
		junta.cast_shadow = chave[1]
		if planta == "pequena" and celular:
			junta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # moitinha: a sombra nem aparece
		raiz.add_child(junta)
		juntadas += 1
	for par in tirar:
		if (grupos[par[1]] as Juntador).n < 2:
			continue
		var mi: Node = par[0]
		raiz.remove_child(mi)
		mi.free()
	for mi in tirar_partes:
		(mi as Node).get_parent().remove_child(mi)
		(mi as Node).free()


static func _bloco_de(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / BLOCO_JUNTAS), floori(p.z / BLOCO_JUNTAS))


## D-158: blocos das peças juntadas. D-164: 64 m (com 32 m eram ~800 peças:
## no Safari cada peça é um desenho, e era isso que derrubava o FPS)
const BLOCO_JUNTAS := 128.0


## D-164: materiais de cor lisa (sem textura, opacos) iguais em tudo menos na
## cor viram um material só, com a cor gravada nos pontos da malha: cada
## material diferente era mais um desenho em cada bloco.
static var _comuns := {}


static func _material_comum(mat: Material) -> Array:
	if not (mat is StandardMaterial3D):
		return [mat, Color.WHITE, 0]
	var sm := mat as StandardMaterial3D
	if sm.emission_enabled or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.albedo_color.a < 1.0 \
			or sm.detail_enabled or sm.refraction_enabled or sm.rim_enabled or sm.clearcoat_enabled:
		return [mat, Color.WHITE, 0]
	var tex := func(t: Texture2D) -> String: return t.resource_path if t != null else "-"
	var assinatura := "%d|%d|%.2f|%.2f|%.2f|%d|%d|%d|%s|%s|%s|%s|%s|%s|%s|%d|%d|%d|%.2f" % [sm.shading_mode, sm.cull_mode, sm.roughness, sm.metallic,
		sm.metallic_specular, int(sm.disable_receive_shadows), sm.diffuse_mode, sm.specular_mode,
		tex.call(sm.albedo_texture), tex.call(sm.normal_texture) if sm.normal_enabled else "-", tex.call(sm.roughness_texture),
		tex.call(sm.metallic_texture), tex.call(sm.ao_texture) if sm.ao_enabled else "-", str(sm.uv1_scale), str(sm.uv1_offset),
		int(sm.uv1_triplanar), int(sm.vertex_color_use_as_albedo), int(sm.vertex_color_is_srgb), sm.normal_scale]
	if not _comuns.has(assinatura):
		var c := sm.duplicate() as StandardMaterial3D
		c.albedo_color = Color.WHITE
		c.vertex_color_use_as_albedo = true
		if not sm.vertex_color_use_as_albedo:
			c.vertex_color_is_srgb = true   # a cor gravada é a mesma do material (sRGB)
		_comuns[assinatura] = c
	if sm.vertex_color_use_as_albedo:
		# já usava a cor dos pontos: multiplica (no espaço em que o material lia)
		var tinta := sm.albedo_color if sm.vertex_color_is_srgb else sm.albedo_color.srgb_to_linear()
		return [_comuns[assinatura], tinta, 2]
	return [_comuns[assinatura], sm.albedo_color, 1]


## D-157: junta superfícies (já na posição do mundo) em listas simples.
class Juntador:
	var n := 0
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var tan := PackedFloat32Array()
	var uv := PackedVector2Array()
	var cor := PackedColorArray()
	var idx := PackedInt32Array()
	var tem_cor := false

	## D-164: modo 0 = mantém as cores; 1 = a cor de cada ponto vira `tinta`;
	## 2 = multiplica a cor de cada ponto por `tinta`.
	func juntar(arr: Array, t: Transform3D, tinta := Color.WHITE, modo := 0) -> void:
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var base := v.size()
		var nb := t.basis.inverse().transposed()
		var ns = arr[Mesh.ARRAY_NORMAL]
		var ts = arr[Mesh.ARRAY_TANGENT]
		var us = arr[Mesh.ARRAY_TEX_UV]
		var cs = arr[Mesh.ARRAY_COLOR]
		var tem_n: bool = ns != null and (ns as PackedVector3Array).size() == vs.size()
		var tem_t: bool = ts != null and (ts as PackedFloat32Array).size() == vs.size() * 4
		var tem_u: bool = us != null and (us as PackedVector2Array).size() == vs.size()
		var tem_c: bool = cs != null and (cs as PackedColorArray).size() == vs.size()
		if modo == 1:
			tem_c = false   # D-164: a cor do material vira a cor de cada ponto
		if (tem_c or modo != 0) and not tem_cor:
			tem_cor = true
			for k in v.size():
				cor.append(Color.WHITE)
		for k in vs.size():
			v.append(t * vs[k])
			nor.append((nb * (ns as PackedVector3Array)[k]).normalized() if tem_n else Vector3.UP)
			if tem_t:
				var tt: PackedFloat32Array = ts
				var tv := (t.basis * Vector3(tt[k * 4], tt[k * 4 + 1], tt[k * 4 + 2])).normalized()
				tan.append_array([tv.x, tv.y, tv.z, tt[k * 4 + 3]])
			else:
				tan.append_array([1.0, 0.0, 0.0, 1.0])
			uv.append((us as PackedVector2Array)[k] if tem_u else Vector2.ZERO)
			if tem_cor:
				cor.append(((cs as PackedColorArray)[k] * (tinta if modo == 2 else Color.WHITE)) if tem_c else tinta)
		var ii = arr[Mesh.ARRAY_INDEX]
		if ii != null and (ii as PackedInt32Array).size() > 0:
			for x in (ii as PackedInt32Array):
				idx.append(base + x)
		else:
			for k in vs.size():
				idx.append(base + k)

	func centro() -> Vector3:
		if v.is_empty():
			return Vector3.ZERO
		var a := AABB(v[0], Vector3.ZERO)
		for p in v:
			a = a.expand(p)
		return a.get_center()

	func malha(desloca := Vector3.ZERO) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		if desloca != Vector3.ZERO:
			for k in v.size():
				v[k] -= desloca
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nor
		arr[Mesh.ARRAY_TANGENT] = tan
		arr[Mesh.ARRAY_TEX_UV] = uv
		if tem_cor:
			arr[Mesh.ARRAY_COLOR] = cor
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## "pequena" (moita, samambaia, vaso, flor), "arvore" ou "" (não é planta).
static func _tipo_planta(mat: Material) -> String:
	if not (mat is BaseMaterial3D) or (mat as BaseMaterial3D).albedo_texture == null:
		return ""
	var nome := (mat as BaseMaterial3D).albedo_texture.resource_path.get_file().to_lower()
	for p in ["shrub", "fern", "potted", "plant", "flor", "grass", "bush", "moita"]:
		if nome.contains(p):
			return "pequena"
	for p in ["tree", "coqueiro", "palm", "arvore", "folha", "leaf", "branch"]:
		if nome.contains(p):
			return "arvore"
	return ""


static func _material_juntavel(mat: Material) -> bool:
	if mat is ShaderMaterial:
		var sh := (mat as ShaderMaterial).shader
		if sh == null:
			return false
		var cod := sh.code
		return not (cod.contains("MODEL_MATRIX[3]") or cod.contains("NODE_POSITION_WORLD") or cod.contains("INSTANCE_"))
	return true


## D-270: escadaria de concreto da arquibancada: começa no chão do lado do
## campo (x = xb) e sobe ao longo de x até o patamar de 6 m, encostada na
## ponta da arquibancada (z0 = a ponta, saindo para +z). Degraus de 25 cm,
## corrimão dos dois lados e guarda-corpo atrás do último degrau (ninguém
## cai lá de cima). O boneco sobe pela rampa (MundoSolido); o patamar é uma
## caixa. Tudo numa malha só (o material das casas).
static func _escadaria_arquibancada(pai: Node3D, xb: float, lado: float, z0: float, l: float, cz: float) -> void:
	var est = CasaEstilo.new()
	var alt := ARQUIBANCADA.y
	var larg := 1.8
	var corrida := 5.0
	var degraus := int(alt / 0.25)
	var zc := z0 + larg * 0.5 + 0.05
	var conc := Color(0.62, 0.61, 0.58, 0.2)
	for k in degraus:
		var y1 := alt * float(k + 1) / degraus
		var x0 := xb + lado * corrida * float(k) / degraus
		var x1 := xb + lado * corrida * float(k + 1) / degraus
		est.caixa(Vector3((x0 + x1) * 0.5, y1 * 0.5, zc), Vector3(absf(x1 - x0) + 0.01, y1, larg), conc if k % 2 == 0 else conc.darkened(0.06))
	# patamar
	var xp := xb + lado * (corrida + 0.5)
	est.caixa(Vector3(xp, alt * 0.5, zc), Vector3(1.0, alt, larg), conc)
	obstaculos.add_caixa(Vector3(xp, alt * 0.5, zc), Vector3(1.0, alt, larg), 0.5)
	# a rampa de andar (de 0 no chão a 6 m no fim da corrida)
	var xa := minf(xb, xb + lado * corrida)
	var xz := maxf(xb, xb + lado * corrida)
	_rampas_extra.append([Vector3(xa, 0.0, zc - larg * 0.5), Vector3(xz, alt, zc + larg * 0.5), 0, 0.0 if lado > 0.0 else alt, alt if lado > 0.0 else 0.0])
	# corrimão dos dois lados (cano de ferro pintado de amarelo)
	var ferro := Color(0.95, 0.75, 0.1, 0.5)
	for sz: float in [-1.0, 1.0]:
		var z := zc + sz * (larg * 0.5 - 0.05)
		if sz < 0.0:
			continue   # do lado da arquibancada a própria arquibancada segura
		var a := Vector3(xb, 1.0, z)
		var b := Vector3(xb + lado * corrida, alt + 1.0, z)
		var n := 8
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			est.caixa(Vector3(p.x, p.y - 0.5, z), Vector3(0.05, 1.0, 0.05), ferro)
		var meio := (a + b) * 0.5
		var comp := a.distance_to(b)
		var corr := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(comp, 0.06, 0.06)
		corr.mesh = cm
		corr.material_override = _mat_simples(Color(0.95, 0.75, 0.1), 0.5)
		corr.position = meio
		corr.rotation.z = atan2(b.y - a.y, b.x - a.x)
		pai.add_child(corr)
	# guarda-corpo atrás do último degrau (e em volta do patamar)
	var xg := xb + lado * (ARQUIBANCADA.x - 0.08)
	est.caixa(Vector3(xg, alt + 0.55, cz), Vector3(0.12, 1.1, l), conc.lightened(0.05))
	obstaculos.add_caixa(Vector3(xg, alt + 0.55, cz), Vector3(0.3, 1.1, l), 0.5)
	est.caixa(Vector3(xp + lado * 0.44, alt + 0.55, zc), Vector3(0.12, 1.1, larg), conc.lightened(0.05))
	obstaculos.add_caixa(Vector3(xp + lado * 0.44, alt + 0.55, zc), Vector3(0.3, 1.1, larg), 0.5)
	est.caixa(Vector3(xp, alt + 0.55, zc + larg * 0.5 - 0.06), Vector3(1.0, 1.1, 0.12), conc.lightened(0.05))
	obstaculos.add_caixa(Vector3(xp, alt + 0.55, zc + larg * 0.5 - 0.06), Vector3(1.0, 1.1, 0.3), 0.5)
	var mi := MeshInstance3D.new()
	mi.name = "Escadaria"
	mi.mesh = est.malha()
	mi.material_override = CasaEstilo.material()
	pai.add_child(mi)


## D-270: detalhes da rua (Bairro e Campo): faixas de pedestre nos quatro
## cruzamentos, lixeiras laranja nas calçadas, orelhões, placas de rua azuis
## e de PARE nas esquinas e bueiros na beira do asfalto. Uma malha só (o
## material das casas); lixeira, orelhão e placa seguram o boneco e a linha.
static var n_detalhes_rua := 0
static func _rua_detalhes(raiz: Node3D) -> void:
	var est = CasaEstilo.new()
	n_detalhes_rua = 0
	var tinta := Color(0.92, 0.92, 0.88, 0.2)
	var cruz := [Vector2(-56.0, 30.0), Vector2(66.0, 30.0), Vector2(66.0, -58.0), Vector2(-56.0, -58.0)]
	var meia := 4.0   # meia largura da rua
	var livre := func(x: float, z: float, r: float) -> bool:
		if not _lote_livre(x, z, r, r, 0.3):
			return false
		if no_campo and _no_campo(x, z, 2.0, 2.0):
			return false
		for hh in obstaculos.hastes:
			var a: Vector3 = hh[0]
			if Vector2(a.x - x, a.z - z).length() < 1.6:
				return false
		return true
	# faixas de pedestre: nos 4 braços de cada cruzamento, logo depois do cruzamento
	for c: Vector2 in cruz:
		for s: float in [-1.0, 1.0]:
			# atravessando a rua ao longo de x (o carro anda em x): listras ao longo de x
			var xf := c.x + s * (meia + 2.6)
			for k in 8:
				var z := c.y - meia + 0.55 + k * 0.98
				est.caixa(Vector3(xf, 0.012, z), Vector3(3.0, 0.02, 0.5), tinta)
			# atravessando a rua ao longo de z
			var zf := c.y + s * (meia + 2.6)
			for k in 8:
				var x := c.x - meia + 0.55 + k * 0.98
				est.caixa(Vector3(x, 0.012, zf), Vector3(0.5, 0.02, 3.0), tinta)
			n_detalhes_rua += 2
	# placas nas esquinas: o nome da rua (azul) e PARE (vermelho) em duas delas
	var k_esq := 0
	for c: Vector2 in cruz:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				k_esq += 1
				if k_esq % 2 == 0:
					continue
				var p := Vector3(c.x + sx * (meia + 0.8), 0.0, c.y + sz * (meia + 0.8))
				if not livre.call(p.x, p.z, 0.5):
					continue
				p.y = chao_y(p.x, p.z)
				est.caixa(p + Vector3(0.0, 1.4, 0.0), Vector3(0.07, 2.8, 0.07), Color(0.55, 0.56, 0.58, 0.5))
				est.caixa(p + Vector3(0.0, 2.65, 0.0), Vector3(0.9, 0.24, 0.03), Color(0.08, 0.28, 0.62, 0.5))
				est.caixa(p + Vector3(0.0, 2.38, 0.0), Vector3(0.03, 0.24, 0.9), Color(0.08, 0.28, 0.62, 0.5))
				if k_esq % 4 == 1:
					est.caixa(p + Vector3(0.0, 2.0, -sz * 0.05), Vector3(0.62, 0.62, 0.03), Color(0.95, 0.95, 0.95, 0.5))
					est.caixa(p + Vector3(0.0, 2.0, -sz * 0.07), Vector3(0.54, 0.54, 0.03), Color(0.8, 0.08, 0.08, 0.5))
					est.caixa(p + Vector3(0.0, 2.0, -sz * 0.09), Vector3(0.36, 0.08, 0.02), Color(0.95, 0.95, 0.95, 0.5))
				obstaculos.add_caixa(p + Vector3(0.0, 1.4, 0.0), Vector3(0.2, 2.8, 0.2), 0.5)
				n_detalhes_rua += 1
	# lixeiras e bueiros ao longo das duas ruas compridas (x) e das duas de lado (z)
	var ruas_x := [[30.0, -100.0, 110.0], [-58.0, -100.0, 110.0]]
	var ruas_z := [[-56.0, -118.0, 68.0], [66.0, -118.0, 68.0]]
	var lix := func(p: Vector3) -> void:
		p.y = chao_y(p.x, p.z)
		est.caixa(p + Vector3(0.0, 0.45, 0.0), Vector3(0.06, 0.9, 0.06), Color(0.4, 0.4, 0.42, 0.5))
		est.caixa(p + Vector3(0.0, 0.82, 0.0), Vector3(0.42, 0.55, 0.34), Color(1.0, 0.5, 0.08, 0.5))
		est.caixa(p + Vector3(0.0, 1.11, 0.0), Vector3(0.44, 0.04, 0.36), Color(0.85, 0.4, 0.05, 0.5))
		obstaculos.add_caixa(p + Vector3(0.0, 0.55, 0.0), Vector3(0.45, 1.1, 0.4), 0.5)
		n_detalhes_rua += 1
	var bueiro := func(p: Vector3, ao_x: bool) -> void:
		p.y = chao_y(p.x, p.z)
		est.caixa(p + Vector3(0.0, 0.01, 0.0), Vector3(0.9, 0.02, 0.45) if ao_x else Vector3(0.45, 0.02, 0.9), Color(0.16, 0.16, 0.17, 0.5))
		for i in 5:
			var o := -0.32 + i * 0.16
			est.caixa(p + Vector3(o if ao_x else 0.0, 0.022, 0.0 if ao_x else o), Vector3(0.05, 0.01, 0.4) if ao_x else Vector3(0.4, 0.01, 0.05), Color(0.3, 0.3, 0.31, 0.5))
	for r in ruas_x:
		var zc: float = r[0]
		var x := float(r[1]) + 9.0
		var i := 0
		while x < float(r[2]):
			for s: float in [-1.0, 1.0]:
				var zl := zc + s * (meia + 0.6)
				if (i + int(s > 0.0)) % 2 == 0 and livre.call(x, zl, 0.6):
					lix.call(Vector3(x, 0.0, zl))
				bueiro.call(Vector3(x + 6.0, 0.0, zc + s * (meia - 0.3)), true)
			x += 22.0
			i += 1
	for r in ruas_z:
		var xc: float = r[0]
		var z := float(r[1]) + 11.0
		var i := 0
		while z < float(r[2]):
			for s: float in [-1.0, 1.0]:
				var xl := xc + s * (meia + 0.6)
				if (i + int(s > 0.0)) % 2 == 0 and livre.call(xl, z, 0.6):
					lix.call(Vector3(xl, 0.0, z))
				bueiro.call(Vector3(xc + s * (meia - 0.3), 0.0, z + 6.0), false)
			z += 22.0
			i += 1
	# orelhões: um perto da Loja de Pipa e dois na rua de trás das lajes
	for p: Vector3 in [LOJA_POS + Vector3(6.0, 0.0, 4.7), Vector3(-12.0, 0.0, 25.2), Vector3(36.0, 0.0, 25.2)]:
		if not livre.call(p.x, p.z, 0.8):
			continue
		p.y = chao_y(p.x, p.z)
		est.caixa(p + Vector3(0.0, 1.0, 0.0), Vector3(0.1, 2.0, 0.1), Color(0.5, 0.5, 0.52, 0.5))
		# a concha (laranja, aberta para a calçada) e o telefone
		est.caixa(p + Vector3(0.0, 2.05, 0.0), Vector3(0.9, 0.12, 0.8), Color(1.0, 0.55, 0.1, 0.5))
		for sx: float in [-1.0, 1.0]:
			est.caixa(p + Vector3(sx * 0.42, 1.75, 0.0), Vector3(0.08, 0.6, 0.8), Color(1.0, 0.55, 0.1, 0.5))
		est.caixa(p + Vector3(0.0, 1.75, -0.36), Vector3(0.84, 0.6, 0.08), Color(1.0, 0.55, 0.1, 0.5))
		est.caixa(p + Vector3(0.0, 1.45, -0.28), Vector3(0.26, 0.4, 0.1), Color(0.15, 0.15, 0.16, 0.5))
		est.caixa(p + Vector3(0.08, 1.55, -0.22), Vector3(0.06, 0.2, 0.05), Color(0.1, 0.1, 0.1, 0.5))
		obstaculos.add_caixa(p + Vector3(0.0, 1.05, -0.1), Vector3(0.9, 2.1, 0.6), 0.5)
		n_detalhes_rua += 1
	var mi := MeshInstance3D.new()
	mi.name = "DetalhesDaRua"
	mi.mesh = est.malha()
	mi.material_override = CasaEstilo.material()
	raiz.add_child(mi)


# ---------------- D-271: grafites, ferros de espera, carrinhos e mural ----------------

static var n_grafites := 0
static var n_ferros := 0
static var n_carrinhos := 0
static var carrinhos: Array = []   ## onde ficou cada carrinho
const GRAFITES := "res://assets/grafite/grafites.png"
const MURAL := "res://assets/grafite/mural.png"
const GRAFITE_PECAS := 12   ## 2 colunas × 6 linhas de 1024 × 341 em 2048 × 2048


## Um número de 0 a 1 que só depende do lugar (o sorteio do mapa não muda).
static func _sorte(a: float, b: float) -> float:
	var k := absf(sin(a * 12.9898 + b * 78.233) * 43758.5453)
	return k - floorf(k)


## Um retângulo de imagem colado na parede (a, b, c, d: embaixo à esquerda,
## embaixo à direita, em cima à direita, em cima à esquerda, vistos de fora).
static func _placa_uv(st: SurfaceTool, c: Vector3, n: Vector3, w: float, h: float, uv0: Vector2, uv1: Vector2) -> void:
	var dir := (-n).cross(Vector3.UP).normalized()   # a direita de quem olha a parede
	var a := c - dir * w * 0.5
	var b := c + dir * w * 0.5
	var pts := [a, b, b + Vector3(0.0, h, 0.0), a + Vector3(0.0, h, 0.0)]
	var uvs := [Vector2(uv0.x, uv1.y), Vector2(uv1.x, uv1.y), Vector2(uv1.x, uv0.y), Vector2(uv0.x, uv0.y)]
	st.set_normal(n)
	for i in [0, 2, 1, 0, 3, 2]:
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])


## Grafites nas paredes sem janela (os fundos e os lados lisos das casas):
## letras de bolha coloridas (assets/grafite/grafites.png, um desenho só para o
## mapa inteiro). No Morro tem bem mais.
static func _grafites(raiz: Node3D) -> void:
	n_grafites = 0
	if _estilo == null or not ResourceLoader.exists(GRAFITES):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var chance := 0.6 if no_morro else 0.26
	for p: Array in _estilo.paredes_livres:
		var base: Vector3 = p[0]
		var n: Vector3 = p[1]
		var comp: float = p[2]
		var pe: float = p[3]
		var hp: float = p[4]
		if _sorte(base.x * 1.7 + n.x * 3.1, base.z * 1.3 + n.z * 2.3) > chance:
			continue
		var w := minf(comp - 0.6, 6.5)
		var alto := minf(hp, pe * 2.0) - 0.55   # até um pouco abaixo da cinta (ou do 2º andar)
		var h := w / 3.0
		if h > alto - 0.3:
			h = alto - 0.3
			w = h * 3.0
		if w < 1.8:
			continue
		var s2 := _sorte(base.z * 0.7 + n.x, base.x * 0.9 + n.z)
		var folga := (comp - 0.6 - w) * 0.5
		var dir := (-n).cross(Vector3.UP).normalized()
		var c := base + n * 0.05 + dir * (s2 * 2.0 - 1.0) * folga + Vector3(0.0, 0.3 + s2 * maxf(0.0, alto - 0.3 - h) * 0.4, 0.0)
		var k := int(_sorte(base.x * 0.37 + n.z, base.z * 0.53 + n.x) * GRAFITE_PECAS) % GRAFITE_PECAS
		var u0 := float(k % 2) * 0.5
		var v0 := float(k / 2) * 341.0 / 2048.0
		_placa_uv(st, c, n, w, h, Vector2(u0, v0), Vector2(u0 + 0.5, v0 + 341.0 / 2048.0))
		n_grafites += 1
	if n_grafites == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Grafites"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(GRAFITES)
	m.albedo_color = Color(0.9, 0.9, 0.9)   # tinta na parede (sem brilhar mais que o reboco)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 0.9
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)


## Ferros de espera: em parte das lajes, o pilarzinho de concreto nos cantos
## com os vergalhões enferrujados para cima (a laje de cima "um dia"). Só
## enfeite (a linha e o boneco ficam com a mureta como antes).
static func _ferros_de_espera(raiz: Node3D) -> void:
	n_ferros = 0
	if _estilo == null:
		return
	var est = CasaEstilo.new()
	var chance := 0.55 if no_morro else 0.3
	var concreto := Color(0.6, 0.59, 0.56, 0.2)
	var ferrugem := Color(0.42, 0.21, 0.11, 0.5)
	for L: Array in _estilo.lajes_feitas:
		var topo: Vector3 = L[0]
		var t: Vector3 = L[1]
		var vao: bool = L[2]
		if _sorte(topo.x * 0.31, topo.z * 0.57) > chance:
			continue
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if vao and sx > 0.0 and sz > 0.0:
					continue   # o canto da escada fica livre
				var s := _sorte(topo.x + sx * 3.0, topo.z + sz * 5.0)
				if s < 0.2:
					continue
				var cp := topo + Vector3(sx * (t.x * 0.5 - 0.1), 0.9, sz * (t.z * 0.5 - 0.1))
				var hp := 0.2 + s * 0.3
				est.caixa(cp + Vector3(0.0, hp * 0.5, 0.0), Vector3(0.26, hp, 0.26), concreto)
				for ox: float in [-0.07, 0.07]:
					for oz: float in [-0.07, 0.07]:
						var hf := 0.45 + _sorte(cp.x + ox * 9.0, cp.z + oz * 7.0) * 0.35
						est.caixa(cp + Vector3(ox, hp + hf * 0.5, oz), Vector3(0.03, hf, 0.03), ferrugem)
				n_ferros += 1
	if n_ferros == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "FerrosDeEspera"
	mi.mesh = est.malha()
	mi.material_override = CasaEstilo.material()
	raiz.add_child(mi)


## Roda (prisma de 8 lados deitado no eixo z), as duas faces desenhadas.
static func _roda(est, c: Vector3, r: float, larg: float, cor: Color) -> void:
	var lados := 8
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var p0 := c + Vector3(cos(a0) * r, sin(a0) * r, 0.0)
		var p1 := c + Vector3(cos(a1) * r, sin(a1) * r, 0.0)
		var z := Vector3(0.0, 0.0, larg * 0.5)
		est._quad(p0 + z, p1 + z, p1 - z, p0 - z, cor)
		est._quad(p0 - z, p1 - z, p1 + z, p0 + z, cor)
		for lado: float in [-1.0, 1.0]:
			var cz := c + z * lado
			est._quad(cz, p0 + z * lado, p1 + z * lado, cz, cor.lightened(0.25))
			est._quad(cz, p1 + z * lado, p0 + z * lado, cz, cor.lightened(0.25))


## Guarda-sol (cone de 8 gomos de duas cores), as duas faces desenhadas.
static func _guarda_sol_est(est, topo: Vector3, raio: float, cor1: Color, cor2: Color) -> void:
	var lados := 8
	var ponta := topo + Vector3(0.0, 0.3, 0.0)
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var p0 := topo + Vector3(cos(a0) * raio, 0.0, sin(a0) * raio)
		var p1 := topo + Vector3(cos(a1) * raio, 0.0, sin(a1) * raio)
		var cor := cor1 if i % 2 == 0 else cor2
		est._quad(p0, p1, ponta, ponta, cor)
		est._quad(p1, p0, ponta, ponta, cor.darkened(0.25))


## Carrinho de picolé: caixa de isopor branca e azul em duas rodas, pé na
## frente, puxador e guarda-sol listrado.
static func _carrinho_picole(est, p: Vector3) -> void:
	var branco := Color(0.94, 0.95, 0.96, 0.5)
	var azul := Color(0.1, 0.38, 0.85, 0.5)
	var metal := Color(0.62, 0.63, 0.66, 0.5)
	est.caixa(p + Vector3(0.0, 0.78, 0.0), Vector3(1.1, 0.6, 0.72), branco, true)
	est.caixa(p + Vector3(0.0, 0.74, 0.0), Vector3(1.12, 0.12, 0.74), azul)
	est.caixa(p + Vector3(0.0, 1.1, 0.0), Vector3(1.14, 0.06, 0.76), azul)
	est.caixa(p + Vector3(-0.18, 1.15, 0.0), Vector3(0.34, 0.04, 0.5), Color(0.98, 0.85, 0.2, 0.5))   # a tampinha
	for sz: float in [-1.0, 1.0]:
		_roda(est, p + Vector3(-0.35, 0.24, sz * 0.42), 0.24, 0.07, Color(0.12, 0.12, 0.13, 0.5))
		est.caixa(p + Vector3(0.45, 0.24, sz * 0.28), Vector3(0.04, 0.48, 0.04), metal)   # pé
		est.caixa(p + Vector3(0.7, 1.0, sz * 0.3), Vector3(0.3, 0.035, 0.035), metal)    # puxador
	est.caixa(p + Vector3(0.86, 1.0, 0.0), Vector3(0.04, 0.04, 0.64), Color(0.15, 0.15, 0.16, 0.5))
	est.caixa(p + Vector3(-0.42, 1.8, 0.3), Vector3(0.04, 1.4, 0.04), metal)
	_guarda_sol_est(est, p + Vector3(-0.42, 2.45, 0.3), 1.0, Color(0.96, 0.96, 0.94, 0.5), Color(0.95, 0.25, 0.2, 0.5))


## Carrinho de pipoca: carroceria vermelha, a vitrine aberta cheia de pipoca,
## telhadinho, quatro rodinhas e o puxador.
static func _carrinho_pipoca(est, p: Vector3) -> void:
	var verm := Color(0.86, 0.12, 0.12, 0.5)
	var metal := Color(0.7, 0.71, 0.74, 0.5)
	est.caixa(p + Vector3(0.0, 0.62, 0.0), Vector3(1.2, 0.62, 0.76), verm, true)
	est.caixa(p + Vector3(0.0, 0.55, 0.385), Vector3(1.0, 0.08, 0.02), Color(0.98, 0.85, 0.2, 0.5))   # friso
	est.caixa(p + Vector3(0.0, 0.55, -0.385), Vector3(1.0, 0.08, 0.02), Color(0.98, 0.85, 0.2, 0.5))
	est.caixa(p + Vector3(0.0, 0.95, 0.0), Vector3(1.24, 0.05, 0.8), Color(0.9, 0.9, 0.92, 0.5))
	est.caixa(p + Vector3(0.0, 1.09, 0.0), Vector3(1.0, 0.22, 0.62), Color(1.0, 0.93, 0.68, 0.1))   # a pipoca
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			est.caixa(p + Vector3(sx * 0.53, 1.27, sz * 0.34), Vector3(0.035, 0.6, 0.035), metal)   # cantos da vitrine
			_roda(est, p + Vector3(sx * 0.42, 0.16, sz * 0.4), 0.16, 0.06, Color(0.12, 0.12, 0.13, 0.5))
	est.caixa(p + Vector3(0.0, 1.6, 0.0), Vector3(1.34, 0.07, 0.9), verm)
	est.caixa(p + Vector3(0.0, 1.71, 0.0), Vector3(0.9, 0.16, 0.5), Color(0.97, 0.97, 0.95, 0.5))
	est.caixa(p + Vector3(0.0, 1.83, 0.0), Vector3(0.5, 0.08, 0.28), verm)
	for sz: float in [-1.0, 1.0]:
		est.caixa(p + Vector3(0.78, 0.95, sz * 0.3), Vector3(0.36, 0.035, 0.035), metal)
	est.caixa(p + Vector3(0.96, 0.95, 0.0), Vector3(0.04, 0.04, 0.64), Color(0.15, 0.15, 0.16, 0.5))


## Carrinhos de picolé e de pipoca: na areia da Praia, perto do Campo e da
## Loja de Pipa. Sólidos (a linha e o boneco não atravessam).
static func _carrinhos(raiz: Node3D, praia: bool) -> void:
	n_carrinhos = 0
	carrinhos.clear()
	if no_morro:
		return
	var lugares: Array = []   # [lugar, "picole" ou "pipoca"]
	if praia:
		lugares = [[Vector3(-26.0, 0.0, -41.0), "picole"], [Vector3(47.0, 0.0, -44.0), "picole"], [Vector3(-88.0, 0.0, -43.0), "picole"],
			[Vector3(6.0, 0.0, -16.0), "pipoca"]]
	elif no_campo:
		lugares = [[Vector3(-12.0, 0.0, -70.0), "pipoca"], [Vector3(-36.0, 0.0, -72.0), "picole"]]
	else:
		lugares = [[Vector3(8.0, 0.0, -66.0), "pipoca"], [Vector3(-22.0, 0.0, -50.5), "picole"]]
	var est = CasaEstilo.new()
	for item: Array in lugares:
		var p: Vector3 = item[0]
		var ok := false
		for tentativa in 6:
			var q := p + Vector3(tentativa * 1.7 * (1.0 if tentativa % 2 == 0 else -1.0), 0.0, 0.0)
			if not _lote_livre(q.x, q.z, 1.6, 1.2, 0.3) or _na_rua(q.x, q.z, 1.6, 1.2):
				continue
			if no_campo and _no_campo(q.x, q.z, 1.0, 1.0):
				continue
			var perto := false
			for hh in obstaculos.hastes:
				var a: Vector3 = hh[0]
				if Vector2(a.x - q.x, a.z - q.z).length() < 1.8:
					perto = true
			if perto:
				continue
			p = q
			ok = true
			break
		if not ok:
			continue
		p.y = chao_y(p.x, p.z)
		if String(item[1]) == "picole":
			_carrinho_picole(est, p)
		else:
			_carrinho_pipoca(est, p)
		obstaculos.add_caixa(p + Vector3(0.05, 0.6, 0.0), Vector3(1.5, 1.2, 0.85), 0.5)
		n_carrinhos += 1
		carrinhos.append(p)
	if n_carrinhos == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Carrinhos"
	mi.mesh = est.malha()
	mi.material_override = CasaEstilo.material()
	raiz.add_child(mi)


## Mural pintado nas costas das arquibancadas do Campo (a parede de concreto
## de 6 m): três painéis de 20 × 5 m de cada lado (assets/grafite/mural.png).
static func _mural_arquibancadas(raiz: Node3D) -> void:
	if not ResourceLoader.exists(MURAL):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := CAMPO_CENTRO
	for lado: float in [-1.0, 1.0]:
		var xo: float = c.x + lado * (CAMPO_TAM.x * 0.5 + 4.0 + ARQUIBANCADA.x + 0.03)
		for k in 3:
			var zc: float = c.z + (k - 1) * 25.0
			var painel := (k + (1 if lado > 0.0 else 0)) % 2
			_placa_uv(st, Vector3(xo, 0.6, zc), Vector3(lado, 0.0, 0.0), 20.0, 5.0,
				Vector2(0.0, 0.5 * painel), Vector2(1.0, 0.5 * painel + 0.5))
	var mi := MeshInstance3D.new()
	mi.name = "MuralArquibancada"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(MURAL)
	m.albedo_color = Color(0.92, 0.92, 0.92)
	m.roughness = 0.9
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)


# ---------------- D-272: lojinhas de bairro ----------------

## As lojinhas do mapa: {"tipo", "caixas", "centro", "atendente", "bicicleta", "cachorro"} (lojinha.gd).
static var lojinhas: Array = []
static var _reservas: Array = []   ## Rect2 (x, z) que nada mais ocupa (a frente e o lado das lojinhas)


## Bar, padaria, borracharia (açaí e mercadinho na Praia; bar do morro e
## padaria no Morro) de frente para a rua, recuadas da calçada (quem anda na
## calçada passa na frente), a uns 45 m da sua laje, longe umas das outras e
## da Loja de Pipa, em lote livre. Depois das casas e das árvores da calçada
## (o sorteio do mapa não muda); antes dos postes, das lixeiras e dos
## carrinhos (que desviam delas).
static func _lojinhas(raiz: Node3D, praia: bool, lajes: int) -> void:
	lojinhas.clear()
	_reservas.clear()
	var tipos: Array = ["bar", "padaria", "borracharia"]
	if praia:
		tipos = ["acai", "bar", "mercadinho"]
	elif no_morro:
		tipos = []   # o platô do Morro é em degraus e cheio de casas: não cabe
	elif no_campo:
		tipos = ["bar", "borracharia"]
	var largura: float = Lojinha.W
	var fundo: float = Lojinha.D
	var frente_livre: float = Lojinha.FRENTE_LIVRE
	var recuo := 4.0 + fundo * 0.5   # da beira do asfalto até o meio da lojinha
	var ref: Vector3 = LAJES[0]
	var cands: Array = []   # [preferência, x, z, para a rua]
	for r in _ruas:
		var rr: Vector4 = r
		for s: float in [-1.0, 1.0]:
			if rr.x < -500.0:
				var z := rr.z - recuo if s < 0.0 else rr.w + recuo
				var x := -96.0
				while x <= 106.0:
					cands.append([absf(Vector2(x - ref.x, z - ref.z).length() - 45.0), x, z, Vector3(0.0, 0.0, -s)])
					x += 3.0
			else:
				var x2 := rr.x - recuo if s < 0.0 else rr.y + recuo
				var z2 := -110.0
				while z2 <= 100.0:
					cands.append([absf(Vector2(x2 - ref.x, z2 - ref.z).length() - 45.0), x2, z2, Vector3(-s, 0.0, 0.0)])
					z2 += 3.0
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var loja_c := Vector3.INF
	if loja_balcao != Vector3.INF:
		loja_c = LOJA_PRAIA if praia else LOJA_POS
	var lj = Lojinha.new()
	for c: Array in cands:
		if lojinhas.size() >= tipos.size():
			break
		var x: float = c[1]
		var z: float = c[2]
		var d: Vector3 = c[3]
		var ao_z := absf(d.z) > 0.5   # a porta olha para ±z
		var bw := largura if ao_z else fundo   # o prédio no mundo (x, z)
		var bd := fundo if ao_z else largura
		var lx := (largura + 2.0) if ao_z else (fundo + frente_livre + 0.6)   # com a calçada da frente e a bicicleta do lado
		var lz := (fundo + frente_livre + 0.6) if ao_z else (largura + 2.0)
		var cx := x + d.x * frente_livre * 0.5
		var cz := z + d.z * frente_livre * 0.5
		if praia and z < -14.0:
			continue   # da avenida para o mar só o que é da orla
		if no_morro and not MORRO_PLATO.grow(-4.0).has_point(Vector2(x, z)):
			continue
		var perto := false
		for k in mini(lajes, LAJES.size()):
			var l: Vector3 = LAJES[k]
			if absf(x - l.x) < 7.5 + bw * 0.5 and absf(z - l.z) < 7.5 + bd * 0.5:
				perto = true
		for f: Dictionary in lojinhas:
			if (f["centro"] as Vector3).distance_to(Vector3(x, (f["centro"] as Vector3).y, z)) < 30.0:
				perto = true
		if loja_c != Vector3.INF and Vector2(x - loja_c.x, z - loja_c.z).length() < 18.0:
			perto = true
		if perto or _na_rua(x, z, bw, bd):
			continue
		if no_campo and _no_campo(cx, cz, lx * 0.5 + 2.0, lz * 0.5 + 2.0):
			continue
		if not _lote_livre(cx, cz, lx, lz, 0.6):
			continue
		for hh in obstaculos.hastes:
			var a: Vector3 = hh[0]
			if absf(a.x - cx) < lx * 0.5 + 0.6 and absf(a.z - cz) < lz * 0.5 + 0.6:
				perto = true
		if perto:
			continue
		# no chão torto (a ladeira do Morro) fica em cima de um calço de cimento
		# na altura do canto mais alto (no máximo 85 cm, com um degrau na frente:
		# o boneco sobe degraus de até 45 cm)
		var y_min := chao_y(x, z)
		var y := y_min
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var yc := chao_y(cx + sx * lx * 0.5, cz + sz * lz * 0.5)
				y_min = minf(y_min, yc)
				y = maxf(y, yc)
		if y - y_min > 0.85:
			continue
		if y - y_min > 0.03 and _estilo != null:
			var cal := Vector3(cx, (y + y_min) * 0.5 - 0.1, cz)
			var tc := Vector3(lx - 0.6, y - y_min + 0.2, lz - 0.4)
			_estilo.caixa(cal, tc, Color(0.62, 0.6, 0.57, 0.2))
			obstaculos.add_caixa(cal, tc, 0.5)
			# degrau na frente (meia altura), na largura da porta
			var pf := Vector3(cx, 0.0, cz) + d * (( lz if ao_z else lx) * 0.5 - 0.2 + 0.25)
			var yf := chao_y(pf.x, pf.z)
			if y - yf > 0.4:
				var td := Vector3(4.4, (y + yf) * 0.5 - yf + 0.1, 0.5) if ao_z else Vector3(0.5, (y + yf) * 0.5 - yf + 0.1, 4.4)
				var cd := Vector3(pf.x, yf - 0.1 + td.y * 0.5, pf.z)
				_estilo.caixa(cd, td, Color(0.62, 0.6, 0.57, 0.2))
				obstaculos.add_caixa(cd, td, 0.5)
		var info: Dictionary = lj.fazer(String(tipos[lojinhas.size()]), Vector3(x, y, z), d)
		for cxx in info["caixas"]:
			obstaculos.add_caixa(cxx[0], cxx[1], 0.5)
		_reservas.append(Rect2(cx - lx * 0.5, cz - lz * 0.5, lx, lz))
		lojinhas.append(info)
	lj.fechar(raiz)
