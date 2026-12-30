extends Node3D
## Pipeiro de verdade (D-099): personagens Microsoft Rocketbox (licença MIT),
## convertidos no GitHub pelo tools/recursos/converter.py. Mesma interface do
## Boneco (construir/atualizar), então a partida usa um ou outro sem mudar
## nada na física: o braço da linha vai até a mão da física com IK de dois
## ossos e o outro braço fica na barriga (abraçando a linha ao puxar).
##
## Se os modelos não estiverem no jogo, `disponivel()` devolve false e a
## partida continua com o Boneco antigo.

## D-224: pipeiros só com os personagens de camiseta (mesmo mapa de roupa: o
## shader da camisa de time sabe onde fica a camisa, o short e o pé). Os de
## jaqueta (17, 04) continuam andando na rua (OUTROS).
const MODELOS := ["Male_Adult_01", "Male_Adult_20", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11"]
const OUTROS := ["Male_Adult_17", "Male_Adult_04"]
## D-277: os bonecos para escolher no Perfil: [arquivo, nome]. Os pipeiros
## vestem a camisa de time e trocam a pele; as pipeiras usam a roupa e a
## pele delas (o mapa de roupa delas é outro: a camisa de time não encaixa).
const BONECOS := [
	["Male_Adult_01", "Dudu"], ["Male_Adult_20", "Biel"], ["Male_Adult_16", "Tiago"],
	["Male_Adult_09", "Juninho"], ["Male_Adult_11", "Leléu"],
	["Female_Adult_01", "Bia"], ["Female_Adult_02", "Rose"], ["Female_Adult_03", "Dandara"],
	["Female_Adult_04", "Jéssica"], ["Female_Adult_05", "Carla"],
]


static func arquivo_do_boneco(n: int) -> String:
	return String(BONECOS[posmod(n, BONECOS.size())][0])


static func nome_do_boneco(n: int) -> String:
	return String(BONECOS[posmod(n, BONECOS.size())][1])


## O boneco veste camisa de time e troca o tom de pele (só os pipeiros).
## D-287: as roupas para escolher (no anime, os sobretudos; antes, as camisas
## de time): quantas, o nome e as duas cores da bolinha.
static func n_visuais() -> int:
	return Anime.n_visuais() if ANIME else Camisas.TIMES.size()


static func visual(i: int) -> Dictionary:
	if ANIME:
		var t: Array = Anime.visual(i)   # D-288: sobretudos e samurais
		return {"nome": t[0], "c1": t[1], "c2": t[2]}
	return Camisas.TIMES[posmod(i, Camisas.TIMES.size())]


## D-288: faz as malhas anime de todos os bonecos de uma vez (na tela de
## carregamento): os corpos (sobretudo e samurai, um por esqueleto), as
## cabeças e os cabelos. Depois, entrar um bot não trava o jogo.
static func preparar_anime() -> void:
	if not ANIME or not disponivel():
		return
	for b in BONECOS:
		var cena := load(PASTA + String(b[0]) + ".glb") as PackedScene
		if cena == null:
			continue
		var m := cena.instantiate() as Node3D
		var achados := m.find_children("*", "Skeleton3D", true, false)
		if not achados.is_empty():
			Anime.preparar(achados[0] as Skeleton3D, String(b[0]))
		m.free()


static func veste_time(arquivo: String) -> bool:
	return ANIME or MODELOS.has(arquivo)
const Camisas := preload("res://game/world/camisas.gd")
const Anime := preload("res://game/world/anime.gd")
const EmoteFx := preload("res://game/world/emote_fx.gd")   ## D-354
const EmotesDados := preload("res://game/world/emotes.gd")   ## D-354
## D-286: personagens anime (malha feita em código sobre o mesmo esqueleto)
const ANIME := true
var _anime := {}
## D-294: a aura do sobretudo (fogo, faíscas): só no seu pipeiro
var com_aura := false
var _aura: Node3D
var _aura_tipo := ""
const PASTA := "res://assets/personagens/"

var _modelo: Node3D
var _esq: Skeleton3D
var _ossos := {}          # nome curto -> índice do osso
var _repouso := {}        # índice -> Quaternion de repouso (local)
var _t := 0.0
var _inclinar := 0.0
## D-157: mão direita num ponto fixo do corpo (x à direita, y para cima, −z à
## frente), ex.: segurando a gaiola por baixo, à frente do peito.
var mao_alvo_local := Vector3.INF
var _braco_len := -1.0   ## D-154: comprimento do braço da linha (do ombro à mão)
var _mao_s := Vector3.INF   ## D-154: a mão da física alisada (ela anda aos passos da física)
var _abraco := 0.0
var posando := false   ## D-281: braços soltos ao lado do corpo (Perfil e "Seu pipeiro")
## D-325: a mão esquerda num ponto do mundo (puxando mão sobre mão, segurando
## a lata da marimba, a carretilha, a pipa enrolando a rabiola). INF: a de sempre.
var mao_e_alvo := Vector3.INF
## D-325: quanto cada mão fecha (-1: o de sempre)
var fecha_d := -1.0
var fecha_e := -1.0
var _olhar := Vector3.ZERO
var _bone_no: Node3D
var _nome_modelo := ""
var time := -1   ## D-224: camisa de time vestida (-1: a roupa original)


static func disponivel() -> bool:
	return ResourceLoader.exists(PASTA + MODELOS[0] + ".glb")


## i: número do participante (escolhe o personagem); bone: boné na cabeça;
## cor: cor do boné.
func construir_pessoa(i: int, bone: bool, cor: Color) -> void:
	construir_modelo(MODELOS[i % MODELOS.size()], bone, cor)


## D-127: qualquer personagem pelo nome do arquivo (pedestres: mulheres e
## crianças também, quando estão no jogo).
func construir_modelo(nome: String, bone: bool, cor := Color(0.2, 0.2, 0.25)) -> void:
	for filho in get_children():
		filho.queue_free()
	var cena := load(PASTA + nome + ".glb") as PackedScene
	if cena == null:
		return
	_modelo = cena.instantiate() as Node3D
	_nome_modelo = nome
	# o glTF olha para +Z; o pipeiro do jogo olha para -Z (como o Boneco)
	_modelo.rotation.y = PI
	add_child(_modelo)
	var achados := _modelo.find_children("*", "Skeleton3D", true, false)
	if achados.is_empty():
		return
	_esq = achados[0] as Skeleton3D
	var nomes := {"ombro_d": "r upperarm", "cot_d": "r forearm", "mao_d": "r hand",
			"ombro_e": "l upperarm", "cot_e": "l forearm", "mao_e": "l hand",
			"cabeca": "head", "coluna": "spine1", "coluna2": "spine2",
			"clav_d": "r clavicle", "clav_e": "l clavicle",
			"coxa_d": "r thigh", "joelho_d": "r calf", "pe_d": "r foot",
			"coxa_e": "l thigh", "joelho_e": "l calf", "pe_e": "l foot"}
	for chave in nomes:
		_ossos[chave] = _achar_osso(String(nomes[chave]))
	for b in _esq.get_bone_count():
		_repouso[b] = _esq.get_bone_pose_rotation(b)
	_anime = {}
	if ANIME:
		var pr := Anime.preset(nome)
		_anime = Anime.montar(_modelo, _esq, nome, TONS[int(pr["tom"]) % TONS.size()][1])
		Anime.usar_bone(_anime, bone)
		var chave := "anime:" + nome
		CABECAS_EXTRA[chave] = (_anime["dados"] as Dictionary)["bone"]
		for no in _modelo.find_children("bone_cap*", "MeshInstance3D", true, false):
			var mi := no as MeshInstance3D
			mi.mesh = malha_bone(chave)
			mi.visible = bone
			mi.material_override = Anime.material_bone(cor)
		_preparar_dedos()
		return
	# D-238: canelas com anatomia (a malha era a perna da calça, um cilindro)
	if MODELOS.has(nome):
		for no in _modelo.find_children("*", "MeshInstance3D", true, false):
			var mi := no as MeshInstance3D
			if mi.skin != null and mi.mesh is ArrayMesh:
				mi.mesh = _canelas_afinadas(nome + "/" + String(mi.name), mi.mesh as ArrayMesh, mi.skin, _esq)
	# D-112: boné medido na cabeça de cada personagem (vem no GLB); sem ele no
	# arquivo, nenhum boné (o feito por código não encaixava)
	var bones := _modelo.find_children("bone_cap*", "MeshInstance3D", true, false)
	for no in bones:
		var mi := no as MeshInstance3D
		# D-281: boné de verdade, de aba curva ("aba torta"), feito na medida
		# da cabeça de cada personagem (o do arquivo era uma tigela com uma
		# tábua na frente)
		if CABECAS.has(nome):
			mi.mesh = malha_bone(nome)
		mi.visible = bone
		if bone:
			mi.material_override = _material_bone(cor)
	_preparar_dedos()


## D-238: perfil da canela (raio em cm, do joelho ao tornozelo; t = 0 no
## joelho, 1 no tornozelo). A malha dos Rocketbox é a perna da calça: quase o
## mesmo raio (7 a 8 cm) do joelho ao pé. Com o short pintado por cima, ficava
## um cilindro cor de pele. Aqui cada seção é encolhida até o raio de uma
## perna de verdade: panturrilha cheia no terço de cima e afinando até o
## tornozelo, sem mexer no comprimento, nos ossos ou nos pés.
const CANELA := [[0.0, 5.6], [0.12, 5.9], [0.3, 6.2], [0.5, 5.3], [0.7, 4.3], [0.88, 3.6], [1.0, 3.7]]
static var _malhas_canela := {}


static func raio_canela(t: float) -> float:
	for i in CANELA.size() - 1:
		var a: Array = CANELA[i]
		var b: Array = CANELA[i + 1]
		if t <= float(b[0]):
			var k := clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(float(a[1]), float(b[1]), k)
	return float(CANELA[-1][1])


## Devolve uma cópia da malha com as canelas afinadas (uma vez por personagem).
static func _canelas_afinadas(chave: String, malha: ArrayMesh, skin: Skin, esq: Skeleton3D) -> ArrayMesh:
	if _malhas_canela.has(chave):
		return _malhas_canela[chave]
	var nova := ArrayMesh.new()
	var lados := []
	for nome_osso in ["r calf", "l calf"]:
		var calf := -1
		var pe := -1
		for b in esq.get_bone_count():
			var n := esq.get_bone_name(b).to_lower()
			if n.ends_with(nome_osso):
				calf = b
			elif n.ends_with(nome_osso.replace("calf", "foot")):
				pe = b
		var bc := -1
		var bf := -1
		for i in skin.get_bind_count():
			var bn := skin.get_bind_name(i)
			var idx := skin.get_bind_bone(i) if bn == "" else esq.find_bone(bn)
			if idx == calf:
				bc = i
			elif idx == pe:
				bf = i
		if bc < 0 or pe < 0:
			continue
		var bp := skin.get_bind_pose(bc)
		# comprimento da canela no espaço do osso (até o tornozelo)
		var tornozelo := bp * (skin.get_bind_pose(bf).affine_inverse().origin if bf >= 0 else Vector3.ZERO)
		lados.append({"bc": bc, "bf": bf, "bp": bp, "inv": bp.affine_inverse(), "len": maxf(absf(tornozelo.x), 1.0)})
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ossos = arr[Mesh.ARRAY_BONES]
		var pesos = arr[Mesh.ARRAY_WEIGHTS]
		if ossos != null and pesos != null and v.size() > 0:
			var nb: int = (ossos as Variant).size() / v.size()
			var uv = arr[Mesh.ARRAY_TEX_UV]
			for lado in lados:
				_afinar_lado(v, ossos, pesos, nb, lado, uv)
			arr[Mesh.ARRAY_VERTEX] = v
		var formas := malha.surface_get_blend_shape_arrays(s)
		nova.add_surface_from_arrays(malha.surface_get_primitive_type(s), arr, formas, {}, malha.surface_get_format(s))
		nova.surface_set_material(s, malha.surface_get_material(s))
		nova.surface_set_name(s, malha.surface_get_name(s))
	_malhas_canela[chave] = nova
	return nova


static func _afinar_lado(v: PackedVector3Array, ossos: Variant, pesos: Variant, nb: int, lado: Dictionary, uv: Variant) -> void:
	var bc: int = lado["bc"]
	var bf: int = lado["bf"]
	var bp: Transform3D = lado["bp"]
	var inv: Transform3D = lado["inv"]
	var comp: float = lado["len"]
	# 1) o eixo da perna (reta pelo centro das seções, ajustada nos vértices
	# da canela) e o raio medido em 6 fatias (mediana: a malha é leve, poucos
	# anéis por fatia)
	const FATIAS := 6
	var sel := PackedInt32Array()
	var pe_w := PackedFloat32Array()
	var loc := PackedVector3Array()
	var st := 0.0
	var stt := 0.0
	var sy := 0.0
	var sz := 0.0
	var sty := 0.0
	var stz := 0.0
	var nfit := 0.0
	for j in v.size():
		var w := 0.0
		for q in nb:
			var o := int(ossos[j * nb + q])
			if o == bc or o == bf:
				w += float(pesos[j * nb + q])
		if w < 0.05:
			continue
		var p := bp * v[j]
		var t := p.x / comp
		if t < -0.05 or t > 1.3:
			continue
		sel.append(j)
		pe_w.append(w)
		loc.append(p)
		if w > 0.5 and t >= 0.0 and t <= 1.0:
			st += t
			stt += t * t
			sy += p.y
			sz += p.z
			sty += t * p.y
			stz += t * p.z
			nfit += 1.0
	if nfit < 12.0:
		return
	var den := maxf(nfit * stt - st * st, 1e-6)
	var by := (nfit * sty - st * sy) / den
	var bz := (nfit * stz - st * sz) / den
	var ay := (sy - by * st) / nfit
	var az := (sz - bz * st) / nfit
	# a barra da calça cai por cima do pé (pesa no osso do pé): é reconhecida
	# pela textura (o mesmo pedaço do mapa que o resto da canela), o chinelo não
	var uvs := []
	if uv != null:
		for i in sel.size():
			var t := loc[i].x / comp
			if t > 0.3 and t < 0.8 and pe_w[i] > 0.5:
				uvs.append((uv[sel[i]] as Vector2).y)
	uvs.sort()
	var uv_a := -INF
	var uv_b := INF
	if uvs.size() >= 6:
		uv_a = float(uvs[int(uvs.size() * 0.05)]) - 0.04
		uv_b = float(uvs[int(uvs.size() * 0.95)]) + 0.15
	var raios := []
	for i in FATIAS:
		raios.append([])
	for i in sel.size():
		var p := loc[i]
		var t := p.x / comp
		if pe_w[i] > 0.5 and t >= 0.0 and t <= 1.0:
			(raios[mini(int(t * FATIAS), FATIAS - 1)] as Array).append(Vector2(p.y - ay - by * t, p.z - az - bz * t).length())
	var medido := PackedFloat32Array()
	for i in FATIAS:
		var r: Array = raios[i]
		if r.size() < 3:
			medido.append(-1.0)
			continue
		r.sort()
		medido.append(float(r[r.size() / 2]))
	# fatias sem vértices: copiam a vizinha
	for passo in 2:
		for i in FATIAS:
			if medido[i] < 0.0:
				var viz := i - 1 if (passo == 0 and i > 0) else i + 1
				if viz >= 0 and viz < FATIAS and medido[viz] > 0.0:
					medido[i] = medido[viz]
	# 2) encolhe cada vértice em direção ao eixo
	for i in sel.size():
		var p := loc[i]
		var t := p.x / comp
		var ft := clampf(t * FATIAS - 0.5, 0.0, FATIAS - 1.0)
		var a := int(floor(ft))
		var b := mini(a + 1, FATIAS - 1)
		var rm := lerpf(medido[a], medido[b], ft - a)
		if rm <= 0.0:
			continue
		var c := Vector2(ay + by * t, az + bz * t)
		var d := Vector2(p.y, p.z) - c
		var calca := uv == null or ((uv[sel[i]] as Vector2).y >= uv_a and (uv[sel[i]] as Vector2).y <= uv_b)
		if t > 1.0:
			# abaixo do tornozelo: só a barra da calça, recolhida para dentro do pé
			if not calca:
				continue
			var alvo := raio_canela(1.0) * 0.9
			d = d.normalized() * minf(d.length(), alvo) if d.length() > 0.001 else d
			p.y = c.x + d.x
			p.z = c.y + d.y
			v[sel[i]] = inv * p
			continue
		var esc := clampf(raio_canela(clampf(t, 0.0, 1.0)) / rm, 0.4, 1.0)
		# perto do joelho encolhe menos (emenda com a coxa)
		var junta := smoothstep(-0.05, 0.08, t)
		esc = lerpf(1.0, esc, junta * clampf(pe_w[i] if calca else 0.0, 0.0, 1.0))
		d *= esc
		p.y = c.x + d.x
		p.z = c.y + d.y
		v[sel[i]] = inv * p


## D-224: veste a camisa do time i (com short preto e chinelo) trocando o
## material da superfície do corpo. Só nos personagens de MODELOS.
func vestir(i: int) -> bool:
	if not _anime.is_empty():
		Anime.vestir_time(_anime, i)
		time = i
		roupa = ""
		_atualizar_aura()
		return true
	# D-280: a camisa de time só nos pipeiros (o mapa de roupa das mulheres é outro)
	if _modelo == null or not Camisas.PELES.has(_nome_modelo) or not veste_time(_nome_modelo):
		return false
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.name.begins_with("bone_cap"):
			continue
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s)
			if base is StandardMaterial3D and (base as StandardMaterial3D).albedo_texture != null \
					and (base as StandardMaterial3D).albedo_texture.resource_path.get_file().begins_with(_nome_modelo + "_Map") and s == 0:
				var pe_y := -79.36
				var cab_y := 69.19
				if _esq != null and int(_ossos.get("pe_d", -1)) >= 0 and int(_ossos.get("cabeca", -1)) >= 0:
					pe_y = _esq.get_bone_global_rest(int(_ossos["pe_d"])).origin.y
					cab_y = _esq.get_bone_global_rest(int(_ossos["cabeca"])).origin.y
				mi.set_surface_override_material(s, Camisas.material(base, i, _nome_modelo, pe_y, cab_y))
				time = i
				roupa = ""
				return true
	return false


## D-280: o agasalho preto (casaco com zíper e faixa nas mangas, calça de
## moletom com a faixa do lado, tênis). Serve em todos os bonecos: a parte
## do corpo vem dos ossos (Camisas.parte_do_osso), não do mapa de roupa.
var roupa := ""   ## "agasalho" quando vestido


func vestir_agasalho() -> bool:
	if not _anime.is_empty():
		return false   # D-287: no anime só os sobretudos (o Lucas tirou o agasalho)
	if _modelo == null or not Camisas.PELES.has(_nome_modelo):
		return false
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.skin == null or mi.name.begins_with("bone_cap"):
			continue
		var base := mi.mesh.surface_get_material(0)
		if not (base is StandardMaterial3D and (base as StandardMaterial3D).albedo_texture != null \
				and (base as StandardMaterial3D).albedo_texture.resource_path.get_file().begins_with(_nome_modelo + "_Map")):
			continue
		var partes := PackedInt32Array()
		for b in mi.skin.get_bind_count():
			var nome := String(mi.skin.get_bind_name(b))
			if nome == "" and _esq != null and mi.skin.get_bind_bone(b) >= 0:
				nome = _esq.get_bone_name(mi.skin.get_bind_bone(b))
			partes.append(Camisas.parte_do_osso(nome))
		var pe_y := -79.36
		var cab_y := 69.19
		if _esq != null and int(_ossos.get("pe_d", -1)) >= 0 and int(_ossos.get("cabeca", -1)) >= 0:
			pe_y = _esq.get_bone_global_rest(int(_ossos["pe_d"])).origin.y
			cab_y = _esq.get_bone_global_rest(int(_ossos["cabeca"])).origin.y
		mi.set_surface_override_material(0, Camisas.material_agasalho(base, _nome_modelo, partes, pe_y, cab_y))
		# a 3ª parte (cabelo, cílios, enfeites): o que está no corpo some
		if mi.mesh.get_surface_count() > 2 and mi.mesh.surface_get_material(2) is StandardMaterial3D:
			var op := ShaderMaterial.new()
			op.shader = SHADER_OPACIDADE
			op.set_shader_parameter("foto", (mi.mesh.surface_get_material(2) as StandardMaterial3D).albedo_texture)
			var arr := PackedInt32Array()
			arr.resize(128)
			arr.fill(5)
			for b in mini(partes.size(), 128):
				arr[b] = partes[b]
			op.set_shader_parameter("partes", arr)
			mi.set_surface_override_material(2, op)
		roupa = "agasalho"
		time = -1
		if tom >= 0:
			tom_de_pele(tom)
		return true
	return false


## D-226: o visual escolhido no lobby (boné, cordão, cor de pele).
## D-246: tons um pouco mais escuros e quentes (o "Clara" saía quase branco no sol)
const TONS := [
	["Clara", Color(0.86, 0.66, 0.53)], ["Morena clara", Color(0.76, 0.54, 0.4)],
	["Morena", Color(0.6, 0.4, 0.29)], ["Negra", Color(0.38, 0.24, 0.17)],
]
const BONES := [
	["Sem boné", Color(0, 0, 0, 0)], ["Preto", Color(0.06, 0.06, 0.07)], ["Branco", Color(0.92, 0.92, 0.9)],
	["Vermelho", Color(0.75, 0.08, 0.1)], ["Azul", Color(0.08, 0.2, 0.6)], ["Verde", Color(0.05, 0.45, 0.2)],
]
const CORDOES := [["Sem cordão", Color(0, 0, 0, 0)], ["Prata", Color(0.86, 0.87, 0.9)], ["Dourado", Color(1.0, 0.77, 0.28)]]
const SHADER_PELE := preload("res://game/world/shaders/pele_tom.gdshader")
const SHADER_OPACIDADE := preload("res://game/world/shaders/roupa_opacidade.gdshader")   ## D-280

var tom := -1
var cordao := 0
var _cordao_no: Node3D


func usar_bone(i: int) -> void:
	if _modelo == null:
		return
	var b: Array = BONES[posmod(i, BONES.size())]
	var cor: Color = b[1]
	if not _anime.is_empty():
		Anime.usar_bone(_anime, cor.a > 0.0)
	for no in _modelo.find_children("bone_cap*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		mi.visible = cor.a > 0.0
		if cor.a > 0.0:
			mi.material_override = _material_bone(cor)


static var _mats_bone := {}


## D-281: tecido do boné (a cor das costuras, do botão e de baixo da aba vem
## da cor do vértice). Um material por cor (pouca troca de estado).
static func _material_bone(cor: Color) -> StandardMaterial3D:
	var chave := cor.to_html()
	if _mats_bone.has(chave):
		return _mats_bone[chave]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats_bone[chave] = mat
	return mat


## D-281: medidas da cabeça (espaço do modelo, metros; +Z é a frente):
## [topo do cabelo, meia largura, meio comprimento, centro em z], medidas
## nos vértices da cabeça entre 6 e 9 cm abaixo do topo (tools: _dbg_cabeca).
const CABECAS := {
	"Male_Adult_01": [1.823, 0.092, 0.106, 0.012],
	"Male_Adult_20": [1.805, 0.085, 0.098, 0.018],
	"Male_Adult_16": [1.809, 0.082, 0.096, 0.026],
	"Male_Adult_09": [1.821, 0.086, 0.094, 0.022],
	"Male_Adult_11": [1.802, 0.081, 0.096, 0.027],
}
const BONE_FOLGA := 0.015     ## m de folga do tecido sobre o cabelo
const BONE_ALTURA := 0.096    ## m do topo até a faixa (testa)
const BONE_ABA := 0.082       ## m da aba para a frente, no meio
const BONE_ABA_ANG := 56.0    ## graus de cada lado em que a aba vai até a ponta
const BONE_CURVA := 0.022     ## m que as pontas da aba descem (a aba curva)
const BONE_ABA_DESCE := 0.027  ## m que a aba desce na ponta do meio (~18°)
const BONE_GOMOS := 6
static var _malhas_bone := {}
static var CABECAS_EXTRA := {}   ## D-286: medidas das cabeças anime ("anime:" + arquivo)


## D-281: o boné: copa de 6 gomos com costuras, botão no topo, faixa mais
## baixa atrás, e a aba curva (descendo nas pontas), com o lado de baixo mais
## escuro e a borda grossa.
static func malha_bone(nome: String) -> ArrayMesh:
	if _malhas_bone.has(nome):
		return _malhas_bone[nome]
	var c: Array = CABECAS[nome] if CABECAS.has(nome) else CABECAS_EXTRA[nome]
	var topo := float(c[0]) + BONE_FOLGA * 0.6
	var rx := float(c[1]) + BONE_FOLGA
	var rz := float(c[2]) + BONE_FOLGA
	var zc := float(c[3])
	var faixa := float(c[0]) - BONE_ALTURA
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NU := 48
	const NV := 10
	# copa: a faixa cai 1,8 cm atrás (o boné senta inclinado na cabeça)
	var anel: Array = []
	for j in NV + 1:
		var v := float(j) / NV
		var linha := PackedVector3Array()
		var cores := PackedColorArray()
		for i in NU + 1:
			var fi := TAU * float(i) / NU
			var frente := cos(fi)   # fi = 0: frente (+z)
			var base := faixa - 0.02 * maxf(0.0, -frente) + 0.024 * maxf(0.0, frente)
			var th := v * PI * 0.5
			# perfil: lados quase retos embaixo, topo achatado (copa de boné)
			var raio := pow(cos(th), 0.85)
			var y := base + (topo - base) * sin(th)
			# a frente da copa é mais alta e reta (o painel da frente)
			var r_z := rz * (1.04 if frente > 0.0 else 1.07)
			var p := Vector3(rx * raio * sin(fi), y, zc + r_z * raio * cos(fi))
			linha.append(p)
			var gomo := fposmod(fi / (TAU / BONE_GOMOS) + 0.5, 1.0)
			var costura := 1.0 - 0.16 * clampf(1.0 - absf(gomo - 0.5) * 2.0 * 12.0, 0.0, 1.0)
			var furo := 1.0
			cores.append(Color(costura * furo, costura * furo, costura * furo))
		anel.append([linha, cores])
	for j in NV:
		var l0: Array = anel[j]
		var l1: Array = anel[j + 1]
		for i in NU:
			var a0: Vector3 = (l0[0] as PackedVector3Array)[i]
			var a1: Vector3 = (l0[0] as PackedVector3Array)[i + 1]
			var b0: Vector3 = (l1[0] as PackedVector3Array)[i]
			var b1: Vector3 = (l1[0] as PackedVector3Array)[i + 1]
			var ca0: Color = (l0[1] as PackedColorArray)[i]
			var ca1: Color = (l0[1] as PackedColorArray)[i + 1]
			var cb0: Color = (l1[1] as PackedColorArray)[i]
			var cb1: Color = (l1[1] as PackedColorArray)[i + 1]
			_tri(st, a0, b0, a1, ca0, cb0, ca1)
			_tri(st, a1, b0, b1, ca1, cb0, cb1)
	# botão no topo
	var bt := Vector3(0.0, topo + 0.002, zc)
	for i in 12:
		var f0 := TAU * i / 12.0
		var f1 := TAU * (i + 1) / 12.0
		var p0 := bt + Vector3(sin(f0) * 0.009, -0.003, cos(f0) * 0.009)
		var p1 := bt + Vector3(sin(f1) * 0.009, -0.003, cos(f1) * 0.009)
		_tri(st, bt + Vector3(0, 0.004, 0), p1, p0, Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8))
	# aba curva: da frente da faixa para fora; mais comprida no meio,
	# arredondada vista de cima, e as pontas descem (a "aba torta")
	const NA := 24
	const NR := 5
	var esp := 0.006
	var claro := Color(1, 1, 1)
	var escuro := Color(0.32, 0.32, 0.32)
	var cima: Array = []
	for r in NR + 1:
		var t := float(r) / NR
		var lin := PackedVector3Array()
		for k in NA + 1:
			var u := float(k) / NA * 2.0 - 1.0   # -1 a 1 de um lado ao outro
			var fi := deg_to_rad(BONE_ABA_ANG) * u
			var borda := Vector3(rx * sin(fi), faixa + 0.024 * cos(fi), zc + rz * 1.04 * cos(fi))
			# a aba aponta para a frente (não para fora, em leque)
			var fora := Vector3(sin(fi) * 0.3, 0.0, 1.0).normalized()
			var comp := BONE_ABA * pow(maxf(0.0, 1.0 - u * u), 0.45) * t
			var p := borda + fora * comp
			# inclinada para baixo (~12°) e curva: as pontas de fora descem
			# mais (a "aba torta"); a raiz segue a copa (sem abas nas orelhas)
			p.y -= BONE_ABA_DESCE * t + BONE_CURVA * u * u * t
			lin.append(p)
		cima.append(lin)
	for r in NR:
		var l0: PackedVector3Array = cima[r]
		var l1: PackedVector3Array = cima[r + 1]
		for k in NA:
			var d := Vector3(0.0, -esp, 0.0)
			# em cima (cor do boné)
			_tri(st, l0[k], l0[k + 1], l1[k], claro, claro, claro)
			_tri(st, l0[k + 1], l1[k + 1], l1[k], claro, claro, claro)
			# embaixo (mais escuro, como o forro da aba)
			_tri(st, l0[k] + d, l1[k] + d, l0[k + 1] + d, escuro, escuro, escuro)
			_tri(st, l0[k + 1] + d, l1[k] + d, l1[k + 1] + d, escuro, escuro, escuro)
	# borda da aba (grossura)
	var ult: PackedVector3Array = cima[NR]
	var d2 := Vector3(0.0, -esp, 0.0)
	for k in NA:
		var cb := Color(0.85, 0.85, 0.85)
		_tri(st, ult[k], ult[k] + d2, ult[k + 1], cb, cb, cb)
		_tri(st, ult[k + 1], ult[k] + d2, ult[k + 1] + d2, cb, cb, cb)
	st.index()
	st.generate_normals()
	var m := st.commit()
	_malhas_bone[nome] = m
	return m


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)


## Tom de pele: rosto, braços, mãos, pescoço e canelas (o shader só mexe no
## que tem cor de pele). i < 0: a pele do próprio personagem.
func tom_de_pele(i: int) -> void:
	tom = i
	if not _anime.is_empty():
		var pr := Anime.preset(_nome_modelo)
		Anime.pele(_anime, TONS[(int(pr["tom"]) if i < 0 else i) % TONS.size()][1])
		return
	if _modelo == null or not Camisas.PELES.has(_nome_modelo):
		return
	var orig: Color = Camisas.PELES[_nome_modelo]
	var alvo: Color = orig if i < 0 else (TONS[i % TONS.size()][1] as Color)
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.name.begins_with("bone_cap"):
			continue
		var corpo := mi.get_surface_override_material(0)
		if corpo is ShaderMaterial:
			(corpo as ShaderMaterial).set_shader_parameter("alvo", alvo)
		# o rosto: a 2ª superfície (mapa da cabeça)
		if mi.mesh.get_surface_count() > 1:
			var base := mi.mesh.surface_get_material(1)
			if base is StandardMaterial3D and (base as StandardMaterial3D).albedo_texture != null:
				var b := base as StandardMaterial3D
				var sm := mi.get_surface_override_material(1) as ShaderMaterial
				if sm == null or sm.shader != SHADER_PELE:
					sm = ShaderMaterial.new()
					sm.shader = SHADER_PELE
					sm.set_shader_parameter("foto", b.albedo_texture)
					if b.normal_enabled and b.normal_texture != null:
						sm.set_shader_parameter("relevo", b.normal_texture)
						sm.set_shader_parameter("tem_relevo", 1.0)
					mi.set_surface_override_material(1, sm)
				sm.set_shader_parameter("pele", orig)
				sm.set_shader_parameter("alvo", alvo)


## Cordão no pescoço (0 sem, 1 prata, 2 dourado): uma corrente fina que cai
## um pouco mais na frente, com uma medalhinha.
func usar_cordao(i: int) -> void:
	cordao = posmod(i, CORDOES.size())
	if _cordao_no != null:
		_cordao_no.queue_free()
		_cordao_no = null
	var cor: Color = CORDOES[cordao][1]
	if cor.a <= 0.0 or _esq == null:
		return
	var pesc := _achar_osso("neck")
	var pe := int(_ossos.get("pe_d", -1))
	var cab := int(_ossos.get("cabeca", -1))
	if pesc < 0 or pe < 0 or cab < 0:
		return
	var rp := _esq.get_bone_global_rest(pesc)
	var y_pe := _esq.get_bone_global_rest(pe).origin.y
	var u := absf(_esq.get_bone_global_rest(cab).origin.y - y_pe) / 1.49   # unidades por metro
	var dedo := _achar_osso("r toe0")
	var frente := Vector3(0, 0, 1)
	if dedo >= 0:
		var d := _esq.get_bone_global_rest(dedo).origin - _esq.get_bone_global_rest(pe).origin
		d.y = 0.0
		if d.length() > 0.001:
			frente = d.normalized()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.metallic = 0.35          # metal de verdade fica preto sem reflexo no celular
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = cor * 0.25
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = CORDAO_RAIO - 0.0035
	toro.outer_radius = CORDAO_RAIO + 0.0035
	toro.rings = 24
	toro.ring_segments = 6
	anel.mesh = toro
	anel.material_override = mat
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var medalha := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.014
	cil.bottom_radius = 0.014
	cil.height = 0.003
	cil.radial_segments = 12
	medalha.mesh = cil
	medalha.material_override = mat
	medalha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# no espaço do esqueleto: o anel em volta da base do pescoço, inclinado
	# (a frente cai mais), e a medalha pendurada na frente
	var normal := Vector3.UP.rotated(frente.cross(Vector3.UP).normalized(), -deg_to_rad(CORDAO_INCLINA))
	var f2 := (frente - normal * frente.dot(normal)).normalized()
	var base := Basis(normal.cross(f2).normalized(), normal, f2)
	var centro := rp.origin + frente * (CORDAO_FRENTE * u) - Vector3.UP * (CORDAO_ABAIXO * u)
	var anexo := BoneAttachment3D.new()
	anexo.bone_idx = pesc
	_esq.add_child(anexo)
	var no := Node3D.new()
	anexo.add_child(no)
	var t_esq := Transform3D(base.scaled_local(Vector3(u, u, u * CORDAO_OVAL)), centro)   # oval: a frente fica para fora do peito
	no.transform = rp.affine_inverse() * t_esq
	no.add_child(anel)
	medalha.position = Vector3(0.0, -0.012, CORDAO_RAIO)   # local: z = frente
	medalha.rotation = Vector3(PI * 0.5, 0, 0)
	no.add_child(medalha)
	_cordao_no = anexo


const CORDAO_RAIO := 0.092      ## m
const CORDAO_OVAL := 1.25       ## mais comprido para a frente
const CORDAO_INCLINA := 22.0    ## ° (a frente mais baixa)
const CORDAO_FRENTE := 0.05     ## m à frente da base do pescoço
const CORDAO_ABAIXO := 0.03     ## m abaixo da base do pescoço


## Compatível com a chamada do Boneco (cores viram a escolha do personagem).
func construir(_pele: Color, camisa: Color, _bermuda: Color, bone := true) -> void:
	construir_pessoa(int(absf(camisa.h) * 97.0) % MODELOS.size(), bone, camisa.darkened(0.35))


func _achar_osso(parte: String) -> int:
	for b in _esq.get_bone_count():
		var n := _esq.get_bone_name(b).to_lower()
		if n.ends_with(parte) and not n.contains("nub"):
			return b
	return -1


## Pose global do osso no espaço do esqueleto, calculada pela cadeia de poses
## locais (não depende do cache do Skeleton3D, que só atualiza no fim do quadro).
func _global(b: int) -> Transform3D:
	var t := _esq.get_bone_pose(b)
	var p := _esq.get_bone_parent(b)
	while p >= 0:
		t = _esq.get_bone_pose(p) * t
		p = _esq.get_bone_parent(p)
	return t


func _global_pai(b: int) -> Transform3D:
	var p := _esq.get_bone_parent(b)
	return _global(p) if p >= 0 else Transform3D.IDENTITY


## Gira o osso b (no espaço do esqueleto) pela rotação q.
func _girar(b: int, q: Quaternion) -> void:
	var g := _global(b)
	var nova := Basis(q) * g.basis.orthonormalized()
	var local := _global_pai(b).basis.orthonormalized().inverse() * nova
	_esq.set_bone_pose_rotation(b, local.get_rotation_quaternion())


static func _de_para(a: Vector3, b: Vector3) -> Quaternion:
	if a.length_squared() < 1e-10 or b.length_squared() < 1e-10:
		return Quaternion.IDENTITY
	return Quaternion(a.normalized(), b.normalized())


## IK de dois ossos no espaço do esqueleto: alvo e polo (para onde o cotovelo
## aponta) já convertidos.
func _ik(ombro: int, cot: int, mao: int, alvo: Vector3, polo: Vector3) -> float:
	var a := _global(ombro).origin
	var b := _global(cot).origin
	var c := _global(mao).origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var para := alvo - a
	var d0 := para.length()
	if d0 < 1e-4:
		return 0.0
	var dir := para / d0
	var d := clampf(d0, absf(l1 - l2) + 1e-3, l1 + l2 - 1e-3)
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var lado := (polo - a) - dir * (polo - a).dot(dir)
	if lado.length_squared() < 1e-8:
		lado = dir.cross(Vector3.RIGHT)
	var cotovelo := a + dir * x + lado.normalized() * h
	_girar(ombro, _de_para(b - a, cotovelo - a))
	var b2 := _global(cot).origin
	var c2 := _global(mao).origin
	_girar(cot, _de_para(c2 - b2, a + dir * d - b2))
	return d0 - (l1 + l2)   # > 0: longe demais


## D-112: dedos fechados na linha (mão direita) e na barriga (esquerda).
## Para cada lado: [[ossos de um dedo], ...], o eixo e o sinal da dobra
## (medidos: o que leva a ponta do indicador para perto da base do polegar).
var _dedos := {}


func _preparar_dedos() -> void:
	_dedos.clear()
	for lado in ["r", "l"]:
		var cadeias: Array = []
		for f in 5:
			var cad: Array = []
			for suf in ["", "1", "2"]:
				var b := _achar_osso("%s finger%d%s" % [lado, f, suf])
				if b >= 0:
					cad.append(b)
			if not cad.is_empty():
				cadeias.append(cad)
		if cadeias.size() < 3:
			continue
		# eixo/sinal: testa Z e Y, + e -, no indicador (cadeia 1); fica com
		# o que aproxima a ponta da base do polegar
		var indic: Array = cadeias[1]
		var polegar := _global(int((cadeias[0] as Array)[0])).origin
		var melhor := INF
		var eixo := Vector3(0, 0, 1)
		var sinal := 1.0
		for e in [Vector3(0, 0, 1), Vector3(0, 1, 0)]:
			for sg in [1.0, -1.0]:
				for b in indic:
					_esq.set_bone_pose_rotation(b, _repouso[b] * Quaternion(e, sg * 0.9))
				var ponta := _global(int(indic[indic.size() - 1])).origin
				var d := ponta.distance_to(polegar)
				if d < melhor:
					melhor = d
					eixo = e
					sinal = sg
				for b in indic:
					_esq.set_bone_pose_rotation(b, _repouso[b])
		_dedos[lado] = [cadeias, eixo, sinal]


func _fechar_dedos(lado: String, quanto: float) -> void:
	if not _dedos.has(lado):
		return
	var d: Array = _dedos[lado]
	var cadeias: Array = d[0]
	var eixo: Vector3 = d[1]
	var sinal: float = d[2]
	for i in cadeias.size():
		var ang := quanto * (0.35 if i == 0 else 1.0)   # polegar dobra menos
		for b in cadeias[i]:
			_esq.set_bone_pose_rotation(b, _repouso[b] * Quaternion(eixo, sinal * ang))


## D-118: andando. vel = velocidade no chão (m/s, mundo); chao_em = função
## (x, z) -> altura do chão (para o pé pisar no degrau certo), ou null.
## sem_linha: sem pipa no alto, os braços balançam.
var _vel_andar := Vector3.ZERO
var _fase := 0.0
var _anda := 0.0              ## 0 parado .. 1 andando (suave)
var _planta := 0.0            ## D-312: amplitude do passo (cai só parado)
var _parado_t := 0.0
var _yaw_ant := INF           ## D-314: para os passinhos girando parado
var _gira_passo := 0.0        ## D-314: 0..1 girando no lugar (pisa no lugar)
var _poeira: CPUParticles3D   ## D-314: poeirinha dos pés correndo
var com_poeira := false
var sem_linha := false
## D-145: conversando na rua: 0 = não; > 0 = parado conversando. `falando`
## (0..1) = está com a palavra (gesticula com as mãos; ouvindo, mexe pouco).
var conversando := 0.0
var falando := 0.0
var _fala_s := 0.0
var chao_em: Callable


func andar(vel: Vector3, delta: float) -> void:
	_vel_andar = Vector3(vel.x, 0.0, vel.z)
	var v := _vel_andar.length()
	_anda = lerpf(_anda, 1.0 if v > 0.15 else 0.0, 1.0 - exp(-10.0 * delta))
	# passo: meia passada de 0,65 m andando a 0,95 m correndo; a fase anda
	# com a distância (o pé não desliza no chão)
	var meia := lerpf(0.65, 1.3, clampf((v - 1.9) / 4.9, 0.0, 1.0))   # D-312: correndo, passada longa (1,3 m)
	# D-312: o pé no chão não escorrega: a amplitude do passo só cai depois
	# de parado um tempinho (antes encolhia junto com o _anda e o pé patinava
	# na arrancada e na freada)
	if v > 0.15:
		_planta = 1.0
		_parado_t = 0.0
	else:
		_parado_t += delta
		if _parado_t > 0.25:
			_planta = move_toward(_planta, 0.0, delta * 3.0)
	_fase = fmod(_fase + v * delta / meia * PI, TAU)


## D-122: ponto dos olhos (osso da cabeça) no mundo, para a câmera de
## primeira pessoa ficar presa ao corpo de verdade.
func olho() -> Vector3:
	var cab := int(_ossos.get("cabeca", -1))
	if _esq == null or cab < 0:
		return global_position + Vector3(0.0, 1.62, 0.0)
	return _esq.global_transform * _esq.get_bone_global_pose(cab).origin


## D-132: em primeira pessoa, a cabeça, o cabelo, os olhos e o boné do
## próprio pipeiro não aparecem para a câmera, mas continuam fazendo sombra
## (shader que só desenha no passe de sombra). Assim dá para olhar o corpo e
## ver a própria sombra inteira, sem o rosto entrar na tela.
const PARTES_CABECA := ["head", "hair", "eye", "lash", "teeth", "tongue", "opacity"]
static var _mat_so_sombra: ShaderMaterial
var _cabeca_escondida := false
var _cabeca_orig: Array = []   ## [MeshInstance3D, superfície (-1 = override), material original]


## D-164: em primeira pessoa, com as mãos da tela aparecendo, os antebraços
## do corpo (e as mãos dele) somem: senão, sentado ou olhando para baixo,
## apareciam três mãos (as duas da tela e a do corpo no joelho).
var _bracos_escondidos := false


func esconder_bracos(sim: bool) -> void:
	if sim == _bracos_escondidos or _esq == null:
		return
	_bracos_escondidos = sim
	for k in ["cot_d", "cot_e"]:
		var b := int(_ossos.get(k, -1))
		if b >= 0:
			_esq.set_bone_pose_scale(b, Vector3.ONE * (0.001 if sim else 1.0))


func esconder_cabeca(sim: bool) -> void:
	if sim == _cabeca_escondida or _modelo == null:
		return
	_cabeca_escondida = sim
	if _mat_so_sombra == null:
		_mat_so_sombra = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode cull_disabled;\nvoid fragment() {\n\tif (!IN_SHADOW_PASS) { discard; }\n\tALBEDO = vec3(0.4);\n}\n"
		_mat_so_sombra.shader = sh
	if not sim:
		for e in _cabeca_orig:
			var mi0: MeshInstance3D = e[0]
			if not is_instance_valid(mi0):
				continue
			if int(e[1]) < 0:
				mi0.material_override = e[2]
			else:
				mi0.set_surface_override_material(int(e[1]), e[2])
		_cabeca_orig.clear()
		return
	for no in _modelo.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.name.to_lower().begins_with("bone_cap") or mi.name == "anime_cabeca" or mi.name == "anime_cabelo":
			_cabeca_orig.append([mi, -1, mi.material_override])
			mi.material_override = _mat_so_sombra
			continue
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k)
			var nome := (m.resource_name if m != null else "").to_lower()
			for parte in PARTES_CABECA:
				if nome.contains(parte):
					_cabeca_orig.append([mi, k, mi.get_surface_override_material(k)])
					mi.set_surface_override_material(k, _mat_so_sombra)
					break


var _malhas: Array = []
var _so_sombra := false


## D-122: na primeira pessoa voando, o corpo não aparece, mas a sombra sim
## (com a pose de verdade: braços puxando, desbicando...).
func so_sombra(sim: bool) -> void:
	if sim == _so_sombra and not _malhas.is_empty():
		return
	_so_sombra = sim
	if _malhas.is_empty() and _modelo != null:
		_malhas = _modelo.find_children("*", "MeshInstance3D", true, false)
	for m in _malhas:
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not sim and _detalhe != 2:
		var d0 := _detalhe
		_detalhe = 2
		detalhe_por_distancia(CONTORNO_ATE if d0 == 1 else SOMBRA_ATE + 1.0)   # D-350


## D-350: detalhe pela distância (o celular esquentava: os 50 bonecos do
## bairro eram desenhados com contorno e sombra mesmo a 150 m, ~350 desenhos
## por quadro só neles). Longe, o contorno tem menos de 1 ponto da tela e a
## sombra é um borrão de poucos pontos: tirar não muda a imagem.
const CONTORNO_ATE := 26.0   ## m: até aqui o boneco tem o contorno de desenho
const SOMBRA_ATE := 40.0     ## m: até aqui ele faz sombra
const VISTO_ATE := 95.0      ## m: mais longe que isso o boneco tem uns 7 pontos de altura no celular: não é desenhado
var _detalhe := 2            ## 2 = tudo; 1 = sem contorno; 0 = sem contorno e sem sombra; -1 = não desenha
var _contornos := {}         ## material -> o contorno dele (para devolver)


func detalhe_por_distancia(d: float) -> void:
	if _anime.is_empty():
		return
	var n := 2 if d < CONTORNO_ATE else (1 if d < SOMBRA_ATE else (0 if d < VISTO_ATE else -1))
	# folga de 5 m para não piscar na beirada
	if n == -1 and _detalhe == 0 and d < VISTO_ATE + 5.0:
		n = 0
	if n == _detalhe:
		return
	if (n == -1) != (_detalhe == -1):
		for k in ["corpo", "cabeca", "cabelo"]:
			var mv := _anime.get(k) as GeometryInstance3D
			if mv != null and is_instance_valid(mv):
				mv.visible = n != -1
	_detalhe = n
	for k in ["mat_corpo", "mat_rosto", "mat_cabelo"]:
		var m := _anime.get(k) as ShaderMaterial
		if m == null:
			continue
		if n == 2:
			if _contornos.has(m) and m.next_pass == null:
				m.next_pass = _contornos[m]
		elif m.next_pass != null:
			_contornos[m] = m.next_pass
			m.next_pass = null
	if _so_sombra:
		return   # o seu boneco na primeira pessoa (só a sombra): não mexe
	for k in ["corpo", "cabeca", "cabelo"]:
		var mi := _anime.get(k) as GeometryInstance3D
		if mi != null and is_instance_valid(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if n >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func detalhe() -> int:
	return _detalhe


## D-350: todos os bonecos na cena (para o jogo ajustar o detalhe de longe)
static var todas: Array = []


func _enter_tree() -> void:
	todas.append(self)


func _exit_tree() -> void:
	todas.erase(self)


## D-121: primeira pessoa olhando os pés: a cabeça (e o boné) somem, para o
## olho não ficar dentro dela.
var sem_cabeca := false


## D-127: montado na bicicleta/moto: pés presos aos pedais (no mundo).
var montado_pes: Array = []
var abaixar := 0.0   ## D-150: sentado (quanto o quadril desce)
var agachar := 0.0   ## D-182: 0..1 agachado (fazendo carinho no cachorro)
## D-338: no ar (pulo ou queda): as pernas encolhem; ao pousar, o corpo desce
## um pouco e volta (os joelhos amortecem). Quem dá: o jogo (andador).
var no_ar := false
var _no_ar_s := 0.0
var _pouso := 0.0
var _no_ar_antes := false


func _pernas() -> void:
	_pernas_base()
	# D-354: o emote mexe o corpo inteiro (pulinho, quadril de lado, giro)
	if _modelo != null:
		_modelo.rotation.y = PI + _em_giro * _em_w
		_modelo.position.x += _em_lado * _em_w
		_modelo.position.y += _em_pulo * _em_w


func _pernas_base() -> void:
	var cab := int(_ossos.get("cabeca", -1))
	if cab >= 0:
		_esq.set_bone_pose_scale(cab, Vector3.ONE * (0.001 if sem_cabeca else 1.0))
	if montado_pes.size() == 2 and _ossos.get("coxa_d", -1) >= 0 and _ossos.get("coxa_e", -1) >= 0:
		_modelo.position.y = -abaixar
		_modelo.position.x = 0.0
		var inv0 := _esq.global_transform.affine_inverse()
		var fr := -global_basis.z
		for par in [["e", 0], ["d", 1]]:
			var alvo: Vector3 = montado_pes[int(par[1])]
			var polo := alvo + fr * 0.8 + Vector3.UP * 0.6
			var l: String = par[0]
			_ik(_ossos["coxa_" + l], _ossos["joelho_" + l], _ossos["pe_" + l], inv0 * alvo, inv0 * polo)
		return
	if _ossos.get("coxa_d", -1) < 0 or _ossos.get("coxa_e", -1) < 0:
		return
	var inv := _esq.global_transform.affine_inverse()
	var ag_t := maxf(agachar, _em_ag * _em_w)   # D-354: o emote também agacha
	if ag_t > 0.01:
		# D-182: agachado: o quadril desce, os pés ficam no chão e os joelhos
		# dobram para a frente
		_modelo.position.y = -0.48 * ag_t
		_modelo.position.x = 0.0
		inv = _esq.global_transform.affine_inverse()
		var fr := -global_basis.z
		var dr := global_basis.x
		var chao0 := global_position.y
		if chao_em.is_valid():
			chao0 = float(chao_em.call(global_position.x, global_position.z, global_position.y + 0.3))
		for par in [["d", 1.0], ["e", -1.0]]:
			var l: String = par[0]
			var pe := global_position + dr * (0.14 * float(par[1])) + fr * 0.08
			pe.y = chao0 + 0.09
			var polo := pe + fr * 1.0 + Vector3.UP * 0.5 + dr * (0.2 * float(par[1]))
			_ik(_ossos["coxa_" + l], _ossos["joelho_" + l], _ossos["pe_" + l], inv * pe, inv * polo)
		return
	var v := _vel_andar.length()
	var dt_a := maxf(get_process_delta_time(), 1e-3)
	# D-338: pouso (o corpo desce e volta, os joelhos amortecem)
	if _no_ar_antes and not no_ar:
		_pouso = 1.0
	_no_ar_antes = no_ar
	_pouso = move_toward(_pouso, 0.0, dt_a * 4.5)
	_no_ar_s = move_toward(_no_ar_s, 1.0 if no_ar else 0.0, dt_a * (7.0 if no_ar else 12.0))
	if _no_ar_s > 0.02:
		# no ar: os pés sobem para perto do corpo (joelhos dobrados para a
		# frente), um pouco desencontrados como quem pula andando
		_modelo.position.y = 0.0
		_modelo.position.x = 0.0
		inv = _esq.global_transform.affine_inverse()
		var fr_a := -global_basis.z
		var dr_a := global_basis.x
		for par in [["d", 1.0], ["e", -1.0]]:
			var l2: String = par[0]
			var s2 := float(par[1])
			var chao_a := global_position.y
			var pe_chao := global_position + dr_a * (0.11 * s2)
			var pe_ar := pe_chao + Vector3.UP * (0.28 + 0.06 * s2) - fr_a * (0.06 + 0.05 * s2)
			var pe_a := pe_chao.lerp(pe_ar, smoothstep(0.0, 1.0, _no_ar_s))
			pe_a.y = maxf(pe_a.y, chao_a + 0.09)
			var polo_a := pe_a + fr_a * 1.0 + Vector3.UP * 0.6 + dr_a * (0.15 * s2)
			_ik(_ossos["coxa_" + l2], _ossos["joelho_" + l2], _ossos["pe_" + l2], inv * pe_a, inv * polo_a)
		if no_ar:
			return
	# D-314: girando parado, o boneco dá passinhos no lugar (antes girava
	# deslizando, com os pés grudados no chão como num pião)
	var dt_p := maxf(get_process_delta_time(), 1e-3)
	if is_finite(_yaw_ant):
		var w := absf(wrapf(rotation.y - _yaw_ant, -PI, PI)) / dt_p
		var quer_g := 1.0 if (w > 0.9 and v < 0.15 and ag_t < 0.01 and _em_w < 0.01) else 0.0
		_gira_passo = move_toward(_gira_passo, quer_g, dt_p * (6.0 if quer_g > 0.0 else 2.5))
		if _gira_passo > 0.0 and v < 0.15:
			_fase = fmod(_fase + dt_p * 9.0 * _gira_passo, TAU)
	_yaw_ant = rotation.y
	var correndo := clampf((v - 1.9) / 4.9, 0.0, 1.0)
	# quadril desce um pouco andando (os joelhos dobram) e sobe e desce no passo
	# D-312: correndo, o corpo sobe no voo (os dois pés no ar) e desce no apoio
	_modelo.position.y = -_anda * (0.03 + 0.04 * correndo) - _anda * absf(cos(_fase)) * (0.02 + 0.02 * correndo) + _anda * correndo * 0.05 * absf(sin(_fase))
	# D-338: o pouso do pulo (desce e volta) e o quadril indo de um lado para
	# o outro no passo (o peso passa de um pé para o outro; menos correndo)
	_modelo.position.y -= 0.11 * sin(_pouso * PI) if _pouso > 0.0 else 0.0
	_modelo.position.x = -sin(_fase) * 0.022 * _anda * (1.0 - 0.7 * correndo)
	if posando:
		_modelo.position.x = sin(_t * 0.55) * 0.014   # D-338: o peso passa de uma perna para a outra
	inv = _esq.global_transform.affine_inverse()
	if _anda < 0.02 and _planta < 0.02 and _gira_passo < 0.02:
		return
	var dir := (_vel_andar / v) if v > 0.05 else -global_basis.z
	var direita := global_basis.x
	# D-239: metade exata do que o corpo anda num apoio (andar() usa a mesma
	# conta): o pé no chão volta na mesma velocidade em que o corpo vai, sem patinar
	var meia := lerpf(0.65, 1.3, correndo) * 0.5
	var levanta := lerpf(0.1, 0.34, correndo)   # D-312: correndo, o joelho sobe
	# D-121: subindo ou descendo escada — joelho mais alto e o pé pisa no degrau
	var inclinacao := 0.0
	if chao_em.is_valid():
		var pf := global_position + dir * 0.4
		var pt := global_position - dir * 0.4
		inclinacao = absf(float(chao_em.call(pf.x, pf.z, global_position.y + 0.6)) - float(chao_em.call(pt.x, pt.z, global_position.y + 0.6))) / 0.8
	var na_escada := inclinacao > 0.3 and inclinacao < 3.0
	if na_escada:
		levanta += 0.14
		meia *= 0.85
	for par in [["d", 0.0, 1.0], ["e", PI, -1.0]]:
		var f: float = _fase + float(par[1])
		var base := global_position + direita * (0.11 * float(par[2]))
		# vai à frente no ar (curva suave) e volta apoiado no chão em linha
		# reta, na velocidade do corpo (D-239: com o cosseno o pé deslizava)
		var fm := fposmod(f, TAU)
		var avanco := 0.0
		if fm < PI:
			avanco = -cos(fm) * meia
		else:
			avanco = meia * (1.0 - 2.0 * (fm - PI) / PI)
		avanco *= _planta   # D-312: não encolhe com o _anda (o pé patinava)
		avanco *= 1.0 - _gira_passo   # D-314: girando parado, pisa no lugar
		var alto := maxf(0.0, sin(fm)) * levanta * maxf(_anda, _gira_passo * 0.5)
		# D-314: correndo, poeirinha quando o pé pousa
		if com_poeira and correndo > 0.5 and fm >= PI and fm < PI + 0.35 and _anda > 0.5:
			_soltar_poeira(base + dir * avanco, dir, float(par[1]))
		var alvo := base + dir * avanco
		var chao := global_position.y
		if chao_em.is_valid():
			chao = float(chao_em.call(alvo.x, alvo.z, global_position.y + 0.3))
			if na_escada:
				# em cima do degrau, não na rampa (D-243: na escada de mão,
				# íngreme, os degraus são de 28 cm)
				var deg := 0.28 if inclinacao > 1.2 else 0.185
				chao = ceilf(chao / deg - 0.1) * deg
		alvo.y = chao + 0.09 + alto
		var polo := base + Vector3.UP * 0.5 + dir * 1.0
		var lado: String = par[0]
		_ik(_ossos["coxa_" + lado], _ossos["joelho_" + lado], _ossos["pe_" + lado], inv * alvo, inv * polo)


# ---------------------------------------------------------------------------
# D-354: emotes (game/world/emotes.gd): a pose do emote vai por cima da pose
# normal, misturada (entra e sai em EMOTE_MISTURA s). Os braços continuam
# no IK com os cotovelos para fora: nada atravessa o corpo.
# ---------------------------------------------------------------------------
const EMOTE_MISTURA := 0.25
var emote := ""                 ## o emote tocando ("" = nenhum)
var emote_t := 0.0
var emote_olhar := Vector3.INF  ## (efeitos) a cabeça segue este ponto do mundo
var _em_id := ""                ## o último (continua enquanto sai da mistura)
var _em_w := 0.0
var _em_pose := {}
var _em_ag := 0.0
var _em_pulo := 0.0
var _em_giro := 0.0
var _em_lado := 0.0
var _em_fx: Node3D
signal emote_acabou(id: String)


func tocar_emote(id: String) -> void:
	if EmotesDados.pegar(id).is_empty():
		return
	parar_emote(false)
	emote = id
	_em_id = id
	emote_t = 0.0
	_em_s.clear()
	_em_vel.clear()
	emote_olhar = Vector3.INF
	var dados: Dictionary = EmotesDados.pegar(id)
	var fx := String(dados.get("fx", ""))
	var rar := int(dados.get("raridade", 0))
	if fx != "" or rar >= 1:
		_em_fx = EmoteFx.new()
		_em_fx.name = "EmoteFx"
		add_child(_em_fx)
		_em_fx.call("comecar", self, fx, rar)   # D-355: e a luz da raridade no chão


func parar_emote(avisar := true) -> void:
	var era := emote
	emote = ""
	emote_olhar = Vector3.INF
	if _em_fx != null and is_instance_valid(_em_fx):
		_em_fx.call("acabar")
	_em_fx = null
	if avisar and era != "":
		emote_acabou.emit(era)


func emote_ativo() -> bool:
	return emote != ""


## Peso do emote agora (0..1): para quem quiser saber se ainda está saindo.
func emote_peso() -> float:
	return _em_w


func _emote_passo(delta: float) -> void:
	if emote != "":
		emote_t += delta
		var e: Dictionary = EmotesDados.pegar(emote)
		if not bool(e["loop"]) and emote_t >= float(e["dur"]):
			parar_emote()
	_em_w = move_toward(_em_w, 1.0 if emote != "" else 0.0, delta / EMOTE_MISTURA)
	if _em_w <= 0.0:
		_em_ag = 0.0
		_em_pulo = 0.0
		_em_giro = 0.0
		_em_lado = 0.0
		return
	_em_pose = _emote_mola(EmotesDados.amostrar(_em_id, emote_t), delta)
	_em_ag = float(_em_pose["ag"])
	_em_pulo = float(_em_pose["pulo"])
	_em_giro = float(_em_pose["giro"])
	_em_lado = float(_em_pose["lado"])
	if _em_fx != null and is_instance_valid(_em_fx):
		_em_fx.call("passo", emote_t, delta)


## D-355: o Lucas achou os emotes "robóticos". Duas coisas tiram o jeito de
## máquina: (1) cada parte segue a pose por uma mola (inércia): a mão chega
## um tiquinho atrasada, passa um pouco e assenta, e o corpo vai mais
## pesado que as mãos (follow-through); (2) uma camada de vida por cima:
## respiração, a cabeça mexendo um pouco, o peso passando de um pé para o
## outro. As chaves continuam as mesmas (e os testes de pose valem).
var _em_s := {}      ## pose alisada
var _em_vel := {}    ## velocidade de cada canal
const MOLA_MAO := [17.0, 0.72]    ## ω (rad/s), amortecimento: mãos e cotovelos (passa um pouquinho)
const MOLA_CORPO := [11.0, 0.95]  ## tronco, cabeça, quadril (mais pesado, sem passar)
const MOLA_GIRO := [14.0, 1.0]


func _emote_mola(alvo: Dictionary, dt: float) -> Dictionary:
	if _em_s.is_empty() or emote_t <= dt * 1.5:
		_em_s = alvo.duplicate()
		_em_vel.clear()
	var t := _t
	# a camada de vida (no alvo, antes da mola: fica macia também)
	var vida := alvo.duplicate()
	vida["col"] = float(alvo["col"]) + 0.014 * sin(t * 1.9)
	vida["cab"] = (alvo["cab"] as Vector2) + Vector2(0.035 * sin(t * 0.7 + 0.4), 0.025 * sin(t * 1.3 + 1.0))
	vida["lado"] = float(alvo["lado"]) + 0.01 * sin(t * 0.85)
	vida["md"] = (alvo["md"] as Vector3) + Vector3(0.0, 0.006 * sin(t * 2.3), 0.0)
	vida["me"] = (alvo["me"] as Vector3) + Vector3(0.0, 0.006 * sin(t * 2.1 + 1.7), 0.0)
	var h := clampf(dt, 0.0, 0.05)
	for c in vida:
		var m: Array = MOLA_MAO if c in ["md", "me", "pd", "pe", "dd", "de"] else (MOLA_GIRO if c == "giro" else MOLA_CORPO)
		var w := float(m[0])
		var z := float(m[1])
		var x: Variant = _em_s.get(c, vida[c])
		var v: Variant = _em_vel.get(c, vida[c] * 0.0)
		# mola semi-implícita (estável no passo do quadro)
		v = v + ((vida[c] - x) * (w * w) - v * (2.0 * z * w)) * h
		x = x + v * h
		_em_s[c] = x
		_em_vel[c] = v
	return _em_s


func _emote_tf() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, _em_giro * _em_w), Vector3(_em_lado * _em_w, _em_pulo * _em_w, 0.0))


func _emote_olhar_dir(cabeca: Vector3) -> Vector3:
	if emote_olhar.is_finite() and emote_olhar.distance_to(cabeca) > 0.3:
		return (emote_olhar - cabeca).normalized()
	var gb := global_basis * Basis(Vector3.UP, _em_giro * _em_w)
	var c: Vector2 = _em_pose["cab"]
	return (Basis(Vector3.UP, c.x) * Basis(gb.x.normalized(), c.y)) * (-gb.z).normalized()


## Onde está a mão agora no mundo ("d" ou "e"): para os efeitos.
func mao_no_mundo(lado: String) -> Vector3:
	var b := int(_ossos.get("mao_" + lado, -1))
	if b < 0 or _esq == null:
		return global_position + Vector3(0, 1.2, 0)
	return _esq.global_transform * _global(b).origin


func cabeca_no_mundo() -> Vector3:
	var b := int(_ossos.get("cabeca", -1))
	if b < 0 or _esq == null:
		return global_position + Vector3(0, 1.65, 0)
	return _esq.global_transform * _global(b).origin


## mao: onde está a mão da física; alvo: a pipa; puxando: 0..1.
func atualizar(mao: Vector3, alvo: Vector3, puxando: float, delta: float) -> void:
	if _esq == null or not is_inside_tree():
		return
	_t += delta
	# D-154: a mão da física muda só nos passos da física (no celular, 1 ou 2
	# por quadro): o braço seguia aos trancos e tremia. Alisada (sem atraso
	# perceptível: ~50 ms).
	if not mao.is_finite():
		mao = _mao_s if _mao_s.is_finite() else global_position + Vector3(0.3, 1.2, -0.4)   # D-225
	if not _mao_s.is_finite() or _mao_s.distance_to(mao) > 1.5:
		_mao_s = mao
	else:
		_mao_s = _mao_s.lerp(mao, 1.0 - exp(-20.0 * delta))
	mao = _mao_s
	_emote_passo(delta)   # D-354
	var para := alvo - global_position
	para.y = 0.0
	if para.length_squared() > 0.01 and _em_w < 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-para.x, -para.z), 1.0 - exp(-6.0 * delta))
	for b in _repouso:
		_esq.set_bone_pose_rotation(b, _repouso[b])
	var inv := _esq.global_transform.affine_inverse()
	var ib := inv.basis
	var frente := -global_basis.z
	var direita := global_basis.x
	# corpo debruça um pouco (dando linha longe) e balança ao puxar
	var p := clampf(puxando, 0.0, 1.0)
	if _ossos["coluna"] >= 0:
		# D-312: correndo, o corpo vai para a frente e os ombros giram contra o
		# passo (como gente correndo)
		var corre_c := clampf((_vel_andar.length() - 1.9) / 4.9, 0.0, 1.0) * _anda
		var ang := _inclinar + 0.08 * p + sin(_t * 1.7) * 0.012 + 0.45 * agachar + 0.05 * _anda + 0.22 * corre_c
		_girar(_ossos["coluna"], Quaternion((ib * direita).normalized(), -ang))
		if _anda > 0.05:
			_girar(_ossos["coluna"], Quaternion((ib * Vector3.UP).normalized(), sin(_fase) * (0.06 + 0.12 * corre_c) * _anda))
		if _em_w > 0.001:
			# D-354: o tronco no emote (debruça, gira, de lado), nos eixos já girados
			var gb := global_basis * Basis(Vector3.UP, _em_giro * _em_w)
			var pose_c: Dictionary = _em_pose
			_girar(_ossos["coluna"], Quaternion((ib * gb.x).normalized(), -float(pose_c["col"]) * _em_w))
			_girar(_ossos["coluna"], Quaternion((ib * gb.y).normalized(), float(pose_c["tor"]) * _em_w))
			_girar(_ossos["coluna"], Quaternion((ib * -gb.z).normalized(), float(pose_c["lat"]) * _em_w))
	# braço da linha (direito) até a mão da física
	var ombro_d := global_transform * Vector3(0.18, 1.42, 0.0)
	var polo_d := ombro_d + Vector3.DOWN * 0.6 + direita * 0.35 - frente * 0.1
	var falta := 0.0
	if sem_linha and _anda > 0.05:
		# D-118: sem pipa no alto e andando, o braço balança ao lado do corpo
		var corr := clampf((_vel_andar.length() - 1.9) / 4.9, 0.0, 1.0)
		var bal := sin(_fase + PI) * lerpf(0.18, 0.42, corr)
		var parado := mao
		# D-312: correndo, cotovelo dobrado e a mão sobe na frente (bombeia)
		mao = global_transform * Vector3(0.22 - 0.04 * corr, lerpf(0.92, 1.12, corr) + 0.08 * corr * maxf(0.0, -bal), bal * -1.0)
		polo_d = global_transform * Vector3(0.45, lerpf(0.9, 1.0, corr), 0.35 * corr + 0.1)
		mao = parado.lerp(mao, _anda)
	if sem_linha and _no_ar_s > 0.02:
		# D-338: no ar, os braços abrem um pouco para equilibrar
		mao = mao.lerp(global_transform * Vector3(0.36, 1.2, -0.12), 0.7 * _no_ar_s)
	if mao_alvo_local != Vector3.INF:
		# D-157: braço à frente segurando a gaiola por baixo (sobe e desce um
		# pouquinho com o passo)
		var bob := sin(_fase * 2.0) * 0.012 * _anda
		mao = global_transform * (mao_alvo_local + Vector3(0.0, bob, 0.0))
	# D-145: conversando: quem fala gesticula (mãos na frente do peito, abrindo,
	# apontando, mexendo no ritmo da fala); quem ouve fica com as mãos baixas e
	# às vezes cruza na frente
	_fala_s = lerpf(_fala_s, falando, 1.0 - exp(-4.0 * delta))
	if conversando > 0.0:
		var g1 := sin(_t * 3.1) * 0.5 + sin(_t * 5.3 + 1.0) * 0.5
		var g2 := sin(_t * 2.6 + 2.0) * 0.5 + sin(_t * 4.4) * 0.5
		var falando_d := global_transform * Vector3(0.22 + 0.06 * g1, 1.1 + 0.1 * g2, -0.3 - 0.08 * absf(g1))
		var ouvindo_d := global_transform * Vector3(0.2, 0.9 + 0.02 * sin(_t * 0.8), -0.08)
		mao = ouvindo_d.lerp(falando_d, _fala_s)
	if posando:
		# D-281: posando para a foto (Perfil, "Seu pipeiro")
		# D-338: a mão direita na cintura (cotovelo para fora), pose de quem
		# manda na laje; respira e muda o peso de perna devagar
		mao = global_transform * Vector3(0.2, 0.97 + sin(_t * 1.6) * 0.004, 0.04)
		polo_d = global_transform * Vector3(0.6, 1.08, 0.12)
	if _em_w > 0.001:
		var etf := _emote_tf()
		mao = mao.lerp(etf * (_em_pose["md"] as Vector3), _em_w)
		polo_d = polo_d.lerp(etf * (_em_pose["pd"] as Vector3), _em_w)
	if _ossos["ombro_d"] >= 0:
		falta = _ik(_ossos["ombro_d"], _ossos["cot_d"], _ossos["mao_d"], inv * mao, inv * polo_d)
	# D-154: debruçar suave. Antes, liga-desliga a cada quadro pelo que o IK
	# dizia faltar (+0,06 / −0,03): a pose medida alterna de um quadro para o
	# outro e o peito ia e voltava a cada quadro (o boneco "tremia"). Agora
	# a conta é direta (do ombro em pé até a mão, menos o braço) e o corpo vai
	# até lá alisado.
	if _ossos["ombro_d"] >= 0 and _braco_len < 0.0 and not _bracos_escondidos:
		var a0 := _global(_ossos["ombro_d"]).origin
		var b0 := _global(_ossos["cot_d"]).origin
		var c0 := _global(_ossos["mao_d"]).origin
		_braco_len = a0.distance_to(b0) + b0.distance_to(c0)
	var alcance := maxf(_braco_len, 0.4)
	var quer_inc := clampf((ombro_d.distance_to(mao) - alcance) / 0.9, 0.0, 0.5)
	_inclinar = lerpf(_inclinar, quer_inc, 1.0 - exp(-5.0 * delta))
	# outra mão na barriga; puxando, abraça (vai e volta rápido)
	_abraco = lerpf(_abraco, p, 1.0 - exp(-8.0 * delta))
	var vai := sin(_t * 9.0) * 0.16 * _abraco
	var barriga := global_transform * Vector3(-0.05, 1.05 + vai * 0.4, -0.28 - vai)
	if sem_linha and _anda > 0.05:
		var corr2 := clampf((_vel_andar.length() - 1.9) / 4.9, 0.0, 1.0)
		var bal2 := sin(_fase) * lerpf(0.18, 0.42, corr2)
		barriga = barriga.lerp(global_transform * Vector3(-0.22 + 0.04 * corr2, lerpf(0.92, 1.12, corr2) + 0.08 * corr2 * maxf(0.0, -bal2), -bal2), _anda)
	if conversando > 0.0:
		var h1 := sin(_t * 2.8 + 0.7) * 0.5 + sin(_t * 4.9 + 2.2) * 0.5
		var h2 := sin(_t * 3.4 + 1.5) * 0.5 + sin(_t * 1.9) * 0.5
		var falando_e := global_transform * Vector3(-0.22 - 0.06 * h1, 1.05 + 0.09 * h2, -0.28 - 0.07 * absf(h2))
		var ouvindo_e := global_transform * Vector3(-0.2, 0.9 + 0.02 * sin(_t * 0.9 + 1.0), -0.08)
		barriga = ouvindo_e.lerp(falando_e, _fala_s * 0.8)
	var polo_e := global_transform * Vector3(-0.6, 0.7, 0.1)
	if sem_linha and _anda > 0.05:
		var corr3 := clampf((_vel_andar.length() - 1.9) / 4.9, 0.0, 1.0)
		polo_e = polo_e.lerp(global_transform * Vector3(-0.45, lerpf(0.9, 1.0, corr3), 0.35 * corr3 + 0.1), _anda)
	if sem_linha and _no_ar_s > 0.02:
		barriga = barriga.lerp(global_transform * Vector3(-0.36, 1.2, -0.12), 0.7 * _no_ar_s)   # D-338
	if posando:
		barriga = global_transform * Vector3(-0.29, 0.88, -0.02)
		polo_e = global_transform * Vector3(-0.3, 1.05, 0.35)
	if mao_e_alvo.is_finite():
		barriga = mao_e_alvo
		polo_e = global_transform * Vector3(-0.5, 0.85, 0.15)
	if _em_w > 0.001:
		var etf2 := _emote_tf()
		barriga = barriga.lerp(etf2 * (_em_pose["me"] as Vector3), _em_w)
		polo_e = polo_e.lerp(etf2 * (_em_pose["pe"] as Vector3), _em_w)
	if _ossos["ombro_e"] >= 0:
		_ik(_ossos["ombro_e"], _ossos["cot_e"], _ossos["mao_e"], inv * barriga, inv * polo_e)
	# cabeça olha para a pipa (limitada)
	var cab := _ossos["cabeca"] as int
	if cab >= 0:
		var g := _esq.global_transform * _global(cab).origin
		var olho := (alvo - g)
		if olho.length() > 0.5:
			var quer := olho.normalized()
			var plano := Vector3(quer.x, 0.0, quer.z)
			if plano.length() < 0.2:
				plano = frente
			# guinada limitada a ±60°, inclinação a -30°..+60°
			var yaw := clampf(frente.signed_angle_to(plano.normalized(), Vector3.UP), -1.05, 1.05)
			var pitch := clampf(atan2(quer.y, Vector3(quer.x, 0.0, quer.z).length()), -0.5, 1.05)
			var dir_cab := (Basis(Vector3.UP, yaw) * Basis(direita, pitch)) * frente
			if _em_w > 0.001:
				dir_cab = dir_cab.slerp(_emote_olhar_dir(g), _em_w)   # D-354
			_olhar = dir_cab if _olhar == Vector3.ZERO else _olhar.slerp(dir_cab, 1.0 - exp(-8.0 * delta))
			_girar(cab, _de_para(ib * frente, ib * _olhar))
	_pernas()
	# D-112: mão da linha fechada; a outra fecha mais quando abraça
	var fd := 1.15 if fecha_d < 0.0 else fecha_d
	var fe := lerpf(0.6, 1.1, _abraco) if fecha_e < 0.0 else fecha_e
	if _em_w > 0.001:
		fd = lerpf(fd, float(_em_pose["dd"]), _em_w)
		fe = lerpf(fe, float(_em_pose["de"]), _em_w)
	_fechar_dedos("r", fd)
	_fechar_dedos("l", fe)


## D-294: põe (ou tira) a aura do efeito da roupa vestida
func _atualizar_aura() -> void:
	var ef := String(_anime.get("efeito", "")) if com_aura else ""
	if ef == _aura_tipo:
		return
	_aura_tipo = ef
	if _aura != null:
		_aura.queue_free()
		_aura = null
	if ef != "":
		_aura = Anime.aura(ef)
		add_child(_aura)


## D-294: some na primeira pessoa (passaria na frente da câmera)
func aura_visivel(v: bool) -> void:
	if _aura != null and _aura.visible != v:
		_aura.visible = v
		for p in _aura.get_children():
			(p as CPUParticles3D).emitting = v



## D-314: correndo, uma poeirinha sobe de onde o pé pousa (uma por passo).
var _ultimo_pe := -1.0
var _poeiras: Array = []


func _soltar_poeira(onde: Vector3, dir: Vector3, qual: float) -> void:
	if qual == _ultimo_pe:
		return
	_ultimo_pe = qual
	if _poeiras.is_empty():
		var q := QuadMesh.new()
		q.size = Vector2(0.3, 0.3)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		var g := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		g.gradient = gr
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		m.albedo_texture = g
		q.material = m
		var cr := Gradient.new()
		cr.set_color(0, Color(0.82, 0.76, 0.66, 0.6))
		cr.set_color(1, Color(0.8, 0.74, 0.64, 0.0))
		var sc := Curve.new()
		sc.add_point(Vector2(0, 0.5))
		sc.add_point(Vector2(1, 1.7))
		for k in 2:
			var p := CPUParticles3D.new()
			p.name = "Poeira%d" % k
			p.emitting = false
			p.one_shot = true
			p.amount = 5
			p.explosiveness = 1.0
			p.lifetime = 0.55
			p.local_coords = false
			p.gravity = Vector3(0, -0.4, 0)
			p.damping_min = 2.0
			p.damping_max = 3.0
			p.spread = 70.0
			p.initial_velocity_min = 0.4
			p.initial_velocity_max = 1.0
			p.mesh = q
			p.color_ramp = cr
			p.scale_amount_curve = sc
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.top_level = true
			add_child(p)
			_poeiras.append(p)
	var chao := onde.y
	if chao_em.is_valid():
		chao = float(chao_em.call(onde.x, onde.z, global_position.y + 0.3))
	var pz: CPUParticles3D = _poeiras[0 if qual < 1.0 else 1]
	pz.global_position = Vector3(onde.x, chao + 0.04, onde.z)
	pz.direction = (-dir * 0.8 + Vector3.UP * 0.5).normalized()
	pz.restart()
