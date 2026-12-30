extends RefCounted
## D-286: personagens anime originais (o Lucas pediu "um personagem tipo
## anime", com contorno médio, para o pipeiro e os bots). Nenhum é cópia de
## personagem de anime: são pipeiros brasileiros desenhados no estilo.
##
## A malha é feita aqui, em código, em cima do esqueleto dos personagens que
## o jogo já tinha (Rocketbox): os mesmos ossos com os mesmos nomes. Assim o
## braço da linha (IK até a mão da física), o andar, o agachar, a bicicleta,
## o cordão e a câmera de primeira pessoa continuam funcionando igual. Só a
## aparência muda: cabeça maior de anime com olhos grandes desenhados no
## shader, cabelos espetados (cada boneco o seu), corpo liso, luz de desenho
## (dois tons) e contorno escuro (casco invertido).
##
## As roupas são pintadas pelo shader conforme a parte do corpo (UV2): a
## camisa de time, a bermuda, o chinelo, o agasalho e a pele trocam só
## parâmetros, sem malha nova.

const SH_CORPO := preload("res://game/world/shaders/anime_corpo.gdshader")
const SH_ROSTO := preload("res://game/world/shaders/anime_rosto.gdshader")
const SH_CABELO := preload("res://game/world/shaders/anime_cabelo.gdshader")
const SH_CONTORNO := preload("res://game/world/shaders/anime_contorno.gdshader")
const Camisas := preload("res://game/world/camisas.gd")

## partes do corpo (UV2.x), as mesmas do anime_roupa.gdshaderinc
const TRONCO := 0
const BRACO := 1
const ANTEBRACO := 2
const MAO := 3
const COXA := 4
const CANELA := 5
const PE := 6
const PESCOCO := 7
const CASACO := 20        ## D-287: sobretudo por fora
const FORRO := 21         ## o forro (lado de dentro)
const MANGA_CASACO := 22  ## as mangas do sobretudo
const QUIMONO := 23       ## D-288: o quimono (com a estampa e a gola)
const OBI := 25           ## a faixa da cintura (e as pontas soltas)
const HAKAMA := 26        ## a calça larga de samurai
const MANGA_QUIMONO := 28 ## as mangas largas do quimono
const OBI_AVESSO := 29    ## o avesso das pontas da faixa (sem contorno)
## D-293: as roupas novas (moletom, jaqueta, colegial, ninja) pintadas pelo
## mesmo shader, com estas partes
const ROUPA_TRONCO := 30
const ROUPA_MANGA := 31
const ROUPA_CALCA := 32
const ROUPA_CAPUZ := 33
const ROUPA_PECA := 34    ## cordões e botões (uma cor só)
const ESTILOS_NOVOS := ["moletom", "jaqueta", "colegial", "ninja"]

const COR_TRACO := Color(0.09, 0.06, 0.07)
const PRETO := Color(0.06, 0.06, 0.07)

## Os bonecos: cabelo, cor do cabelo, cor dos olhos, tom de pele (índice de
## Pessoa.TONS), camiseta e bermuda do dia a dia.
const PERSONAGENS := {
	"Male_Adult_01": {"sobretudo": 0, "cabelo": "espetado", "cor_cabelo": Color(0.07, 0.06, 0.07), "olho": Color(0.42, 0.24, 0.1), "tom": 1,
		"camisa": Color(0.93, 0.93, 0.9), "bermuda": Color(0.12, 0.2, 0.42)},
	"Male_Adult_20": {"sobretudo": 3, "cabelo": "platinado", "cor_cabelo": Color(0.98, 0.86, 0.5), "olho": Color(0.36, 0.2, 0.08), "tom": 2,
		"camisa": Color(0.1, 0.1, 0.12), "bermuda": Color(0.85, 0.85, 0.83)},
	"Male_Adult_16": {"sobretudo": 12, "cabelo": "samurai", "cor_cabelo": Color(0.36, 0.2, 0.09), "olho": Color(0.2, 0.45, 0.22), "tom": 0,
		"camisa": Color(0.95, 0.55, 0.1), "bermuda": Color(0.2, 0.22, 0.25)},
	"Male_Adult_09": {"sobretudo": 13, "cabelo": "crespo", "cor_cabelo": Color(0.06, 0.05, 0.05), "olho": Color(0.3, 0.16, 0.07), "tom": 3,
		"camisa": Color(0.1, 0.55, 0.3), "bermuda": Color(0.12, 0.12, 0.14)},
	"Male_Adult_11": {"sobretudo": 5, "cabelo": "topete", "cor_cabelo": Color(0.14, 0.09, 0.06), "olho": Color(0.26, 0.3, 0.55), "tom": 1,
		"camisa": Color(0.85, 0.12, 0.15), "bermuda": Color(0.9, 0.88, 0.8)},
	"Male_Adult_17": {"sobretudo": 8, "cabelo": "repicado", "cor_cabelo": Color(0.1, 0.07, 0.06), "olho": Color(0.35, 0.2, 0.1), "tom": 2,
		"camisa": Color(0.3, 0.45, 0.7), "bermuda": Color(0.25, 0.25, 0.28)},
	"Male_Adult_04": {"sobretudo": 15, "cabelo": "espetado", "cor_cabelo": Color(0.3, 0.18, 0.1), "olho": Color(0.3, 0.2, 0.1), "tom": 0,
		"camisa": Color(0.95, 0.85, 0.3), "bermuda": Color(0.15, 0.15, 0.18)},
	"Female_Adult_01": {"sobretudo": 10, "cabelo": "rabo", "cor_cabelo": Color(0.3, 0.16, 0.08), "olho": Color(0.4, 0.22, 0.1), "tom": 0,
		"camisa": Color(0.95, 0.45, 0.6), "bermuda": Color(0.15, 0.2, 0.38)},
	"Female_Adult_02": {"sobretudo": 17, "cabelo": "liso", "cor_cabelo": Color(0.06, 0.05, 0.07), "olho": Color(0.3, 0.18, 0.1), "tom": 1,
		"camisa": Color(0.55, 0.35, 0.85), "bermuda": Color(0.1, 0.1, 0.12)},
	"Female_Adult_03": {"sobretudo": 14, "cabelo": "cacheado", "cor_cabelo": Color(0.08, 0.05, 0.04), "olho": Color(0.3, 0.16, 0.07), "tom": 3,
		"camisa": Color(1.0, 0.8, 0.15), "bermuda": Color(0.1, 0.12, 0.3)},
	"Female_Adult_04": {"sobretudo": 1, "cabelo": "coque", "cor_cabelo": Color(0.92, 0.75, 0.38), "olho": Color(0.2, 0.42, 0.55), "tom": 0,
		"camisa": Color(0.2, 0.7, 0.75), "bermuda": Color(0.92, 0.92, 0.9)},
	"Female_Adult_05": {"sobretudo": 7, "cabelo": "chanel", "cor_cabelo": Color(0.45, 0.1, 0.12), "olho": Color(0.4, 0.22, 0.1), "tom": 2,
		"camisa": Color(0.95, 0.95, 0.93), "bermuda": Color(0.6, 0.15, 0.2)},
}
const CABELOS_SORTEIO := ["espetado", "repicado", "topete", "crespo", "platinado"]
const CABELOS_SORTEIO_F := ["rabo", "liso", "cacheado", "coque", "chanel"]
const CORES_SORTEIO := [Color(0.07, 0.06, 0.07), Color(0.3, 0.17, 0.08), Color(0.14, 0.09, 0.06), Color(0.55, 0.32, 0.15)]


static func eh_menina(nome: String) -> bool:
	return nome.begins_with("Female")


static func preset(nome: String) -> Dictionary:
	if PERSONAGENS.has(nome):
		return PERSONAGENS[nome]
	# pedestres sem ficha: sorteio fixo pelo nome
	var h := absi(hash(nome))
	var lista: Array = CABELOS_SORTEIO_F if eh_menina(nome) else CABELOS_SORTEIO
	return {"sobretudo": (h / 3) % 20, "cabelo": lista[h % lista.size()], "cor_cabelo": CORES_SORTEIO[(h / 7) % CORES_SORTEIO.size()],
		"olho": Color(0.35, 0.2, 0.1), "tom": (h / 13) % 4,
		"camisa": Color.from_hsv(float(h % 360) / 360.0, 0.55, 0.85), "bermuda": Color(0.15, 0.16, 0.2)}


# ---------------------------------------------------------------------------
# Montagem da malha
# ---------------------------------------------------------------------------

class Construtor:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ob := PackedInt32Array()
	var pw := PackedFloat32Array()
	var ix := PackedInt32Array()
	var binds := {}           ## osso do esqueleto -> índice no Skin
	var ordem: Array = []     ## ossos na ordem dos binds

	func bind(osso: int) -> int:
		if not binds.has(osso):
			binds[osso] = ordem.size()
			ordem.append(osso)
		return binds[osso]

	func ponto(p: Vector3, nn: Vector3, a: Vector2, b: Vector2, ossos: Array, pesos: Array) -> int:
		v.append(p)
		n.append(nn)
		uv.append(a)
		uv2.append(b)
		var soma := 0.0
		for k in pesos.size():
			soma += float(pesos[k])
		for k in 4:
			if k < ossos.size():
				ob.append(bind(int(ossos[k])))
				pw.append(float(pesos[k]) / maxf(soma, 1e-6))
			else:
				ob.append(0)
				pw.append(0.0)
		return v.size() - 1

	## triângulo com a ordem certa (Godot: frente no sentido horário), pela
	## normal dos vértices
	func tri(a: int, b: int, c: int) -> void:
		var cr := (v[b] - v[a]).cross(v[c] - v[a])
		if cr.length_squared() < 1e-12:
			return
		if cr.dot(n[a] + n[b] + n[c]) > 0.0:
			ix.append(a)
			ix.append(c)
			ix.append(b)
		else:
			ix.append(a)
			ix.append(b)
			ix.append(c)

	## grade (u em volta, v ao longo). f(u, v) -> posição; dentro(u, v) ->
	## um ponto de dentro (a normal aponta para longe dele); info(u, v, p) ->
	## [uv, uv2, ossos, pesos].
	func grade(nu: int, nv: int, f: Callable, dentro: Callable, info: Callable, virar := false) -> void:
		var base := v.size()
		var e := 0.002
		for j in nv + 1:
			var vv := float(j) / nv
			for i in nu + 1:
				var uu := float(i) / nu
				var p: Vector3 = f.call(uu, vv)
				# diferenças de um lado só (3 contas por ponto em vez de 5)
				var du: Vector3 = (f.call(uu + e, vv) as Vector3) - p
				var dv: Vector3 = ((f.call(uu, vv + e) as Vector3) - p) if vv + e <= 1.0 else (p - (f.call(uu, vv - e) as Vector3))
				var nn := du.cross(dv)
				var cen: Vector3 = dentro.call(uu, vv)
				if nn.length_squared() < 1e-10:
					nn = p - cen
				nn = nn.normalized()
				if nn.dot(p - cen) < 0.0:
					nn = -nn
				if virar:
					nn = -nn   # o lado de dentro (forro do casaco)
				var inf: Array = info.call(uu, vv, p)
				ponto(p, nn, inf[0], inf[1], inf[2], inf[3])
		for j in nv:
			for i in nu:
				var a := base + j * (nu + 1) + i
				var b := a + 1
				var c := a + nu + 1
				var d := c + 1
				tri(a, c, b)
				tri(b, c, d)

	func normais_para(de: int, ate: int, centro: Vector3, k: float) -> void:
		for i in range(de, ate):
			n[i] = n[i].lerp((v[i] - centro).normalized(), k).normalized()

	func malha() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_BONES] = ob
		arr[Mesh.ARRAY_WEIGHTS] = pw
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	func skin(esq: Skeleton3D) -> Skin:
		var s := Skin.new()
		for o in ordem:
			s.add_named_bind(esq.get_bone_name(int(o)), esq.get_bone_global_rest(int(o)).affine_inverse())
		return s


static func _osso(esq: Skeleton3D, parte: String) -> int:
	for b in esq.get_bone_count():
		var nm := esq.get_bone_name(b).to_lower()
		if nm.ends_with(parte) and not nm.contains("nub"):
			return b
	return -1


static func _lerp_tab(tab: Array, x: float, col: int) -> float:
	if x <= float(tab[0][0]):
		return float(tab[0][col])
	for i in tab.size() - 1:
		var a: Array = tab[i]
		var b: Array = tab[i + 1]
		if x <= float(b[0]):
			var k := (x - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-6)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(float(a[col]), float(b[col]), k)
	return float(tab[-1][col])


static func _sp(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e)


## tronco: [altura / altura do pescoço, meia largura / ombro, meia
## profundidade / ombro, peito para a frente]
## D-287: corpo forte de herói de anime (peito em V, ombro largo, cintura fina)
const TRONCO_M := [
	[-0.175, 0.06, 0.05, 0.0], [-0.165, 0.44, 0.31, 0.0], [-0.12, 0.67, 0.44, 0.0], [-0.04, 0.72, 0.47, 0.0],
	[0.05, 0.7, 0.46, 0.0], [0.15, 0.64, 0.44, 0.0], [0.28, 0.66, 0.46, 0.03], [0.42, 0.78, 0.52, 0.06],
	[0.56, 0.94, 0.57, 0.15], [0.68, 1.02, 0.58, 0.17], [0.78, 1.08, 0.55, 0.1], [0.86, 1.1, 0.5, 0.03],
	[0.92, 1.04, 0.46, 0.0], [0.96, 0.9, 0.4, 0.0], [0.985, 0.58, 0.33, 0.0], [1.0, 0.34, 0.3, 0.0],
]
const TRONCO_F := [
	[-0.2, 0.06, 0.05, 0.0], [-0.19, 0.5, 0.36, 0.0], [-0.13, 0.8, 0.52, 0.0], [-0.03, 0.88, 0.56, 0.0],
	[0.08, 0.84, 0.54, 0.0], [0.2, 0.72, 0.5, 0.0], [0.33, 0.66, 0.48, 0.0], [0.47, 0.72, 0.52, 0.03],
	[0.6, 0.8, 0.56, 0.18], [0.7, 0.85, 0.56, 0.16], [0.8, 0.92, 0.51, 0.03], [0.88, 0.95, 0.47, 0.0],
	[0.94, 0.8, 0.4, 0.0], [0.975, 0.5, 0.32, 0.0], [1.0, 0.32, 0.28, 0.0],
]
## braço: [a (0 ombro, 1 cotovelo, 2 punho), raio em cm]
const BRACO_M := [[0.0, 6.6], [0.15, 6.9], [0.32, 6.0], [0.52, 6.3], [0.85, 4.6], [1.0, 4.3], [1.22, 5.3], [1.5, 4.7], [1.8, 3.5], [2.0, 3.0]]
## perna: [l (0 quadril, 1 joelho, 2 tornozelo), raio em cm]
const PERNA_M := [[0.0, 9.4], [0.3, 8.7], [0.8, 6.3], [1.0, 5.6], [1.12, 5.8], [1.3, 6.3], [1.55, 5.4], [1.85, 4.0], [2.0, 3.8]]
const PERNA_F := [[0.0, 8.4], [0.3, 7.6], [0.8, 5.2], [1.0, 4.5], [1.12, 4.6], [1.3, 4.9], [1.55, 4.2], [1.85, 3.0], [2.0, 2.9]]
## pé (calçado): [s (0 calcanhar, 1 ponta), meia largura, altura] em cm
const PE_TAB := [[0.0, 3.6, 9.0], [0.15, 4.0, 9.4], [0.35, 4.1, 8.0], [0.55, 4.3, 5.8], [0.78, 4.6, 4.3], [0.92, 4.1, 3.6], [1.0, 3.0, 3.0]]

static var _cache := {}


## As malhas do personagem (feitas uma vez por boneco): corpo, cabeça,
## cabelo (com e sem boné) e o Skin. Tudo no espaço do esqueleto.
static func dados(nome: String, esq: Skeleton3D) -> Dictionary:
	if _cache.has(nome):
		return _cache[nome]
	var menina := eh_menina(nome)
	var pr := preset(nome)
	var o := {}
	for k in ["pelvis", "spine", "spine1", "spine2", "neck", "head", "l upperarm", "l forearm", "l hand",
			"r upperarm", "r forearm", "r hand", "l thigh", "l calf", "l foot", "l toe0", "r thigh", "r calf",
			"r foot", "r toe0"]:
		o[k] = _osso(esq, k)
	var P := {}
	for k in o:
		P[k] = esq.get_bone_global_rest(int(o[k])).origin if int(o[k]) >= 0 else Vector3.ZERO
	var pescoco_y: float = (P["neck"] as Vector3).y
	var u: float = absf((P["head"] as Vector3).y - (P["r foot"] as Vector3).y) / 148.55   # cm do esqueleto
	var ombro: float = absf((P["r upperarm"] as Vector3).z)
	var cab: Vector3 = P["head"]
	var cab_c := cab + Vector3(4.2, 9.2, 0.0) * u   # centro da cabeça de anime
	var cr := corpo_roupa(nome, esq, tipo_de_roupa(int(pr.get("sobretudo", 0))))
	var corpo: ArrayMesh = cr[0]
	var skin_corpo: Skin = cr[1]
	# --- cabeça ---
	# a cabeça é a mesma para todos com o mesmo esqueleto (D-288: feita uma vez)
	var sig := _assinatura(esq)
	var med := _medidas_cabeca(menina, u)
	if not _cache_cabeca.has(sig):
		var cabeca := Construtor.new()
		cabeca.grade(36, 28, func(uu: float, vv: float) -> Vector3:
				return cab_c + _cabeca_pos(_esfera(uu, vv), med),
			func(_uu: float, _vv: float) -> Vector3: return cab_c + Vector3(1.5 * u, -2.0 * u, 0.0),
			func(_uu: float, vv: float, p: Vector3) -> Array:
				var l := p - cab_c
				var dir := _esfera(_uu, vv)
				return [Vector2(l.z / float(med["rz"]), l.y / float(med["ry"])), Vector2(dir.x, 0.0), [o["head"]], [1.0]])
		# rosto liso: normais da cabeça puxadas para "redondas" (a sombra de
		# desenho no rosto fica uma forma limpa, sem manchas no queixo e no nariz)
		cabeca.normais_para(0, cabeca.v.size(), cab_c + Vector3(0.0, -1.0 * u, 0.0), 0.7)
		# orelhas
		for sz in [-1.0, 1.0]:
			var oc := cab_c + Vector3(-0.6 * u, -2.0 * u, sz * float(med["rz"]) * 0.93)
			cabeca.grade(10, 8, func(uu: float, vv: float) -> Vector3:
					var d := _esfera(uu, vv)
					return oc + Vector3(d.x * 2.1, d.y * 3.2, d.z * 1.2) * u,
				func(_uu: float, _vv: float) -> Vector3: return oc,
				func(_uu: float, _vv: float, _p: Vector3) -> Array: return [Vector2(0, 0), Vector2(-1.0, 0.0), [o["head"]], [1.0]])
		_cache_cabeca[sig] = [com_lod(cabeca.malha()), cabeca.skin(esq)]
	var m_cabeca: ArrayMesh = _cache_cabeca[sig][0]
	var skin_cabeca: Skin = _cache_cabeca[sig][1]
	# --- cabelo (sem boné e com boné) ---
	var estilo: String = pr["cabelo"]
	var ch_cab := sig + "|" + estilo
	if not _cache_cabelo.has(ch_cab):
		_cache_cabelo[ch_cab] = [_cabelo(esq, o["head"], cab_c, med, estilo, false, estilo),
			_cabelo(esq, o["head"], cab_c, med, estilo, true, estilo)]
		for par in _cache_cabelo[ch_cab]:
			par[0] = com_lod(par[0])   # D-335
	var cab_sem: Array = _cache_cabelo[ch_cab][0]
	var cab_com: Array = _cache_cabelo[ch_cab][1]
	# medidas para o boné (espaço do modelo, metros): [topo, meia largura,
	# meio comprimento, centro em z]
	var bip := esq.get_parent() as Node3D
	var T := bip.transform if bip != null else Transform3D.IDENTITY
	var esc := T.basis.get_scale().x
	var topo := (T * (cab_c + Vector3(0.0, float(med["ry"]) + 1.1 * u, 0.0))).y
	var medida_bone := [topo, (float(med["rz"]) + 1.3 * u) * esc, (float(med["rx"]) + 1.1 * u) * esc, (T * (cab_c + Vector3(0.6 * u, 0, 0))).z]
	var r := {"corpo": corpo, "skin_corpo": skin_corpo, "cabeca": m_cabeca, "skin_cabeca": skin_cabeca,
		"cabelo": cab_sem[0], "skin_cabelo": cab_sem[1], "cabelo_bone": cab_com[0], "skin_cabelo_bone": cab_com[1],
		"bone": medida_bone, "menina": menina}
	_cache[nome] = r
	return r

static var _cache_corpo := {}


## D-335: as malhas dos bonecos ganham níveis de detalhe (LOD): de longe, o
## Godot desenha uma versão com menos triângulos, escolhida para a diferença
## ficar abaixo de um pixel na tela (a imagem não muda). Feito uma vez por
## malha (as malhas ficam no cache). Relatório do iPhone: ~150 mil triângulos
## só nos corpos (cada boneco é desenhado duas vezes por causa do contorno).
const LOD_BONECOS := true


static func com_lod(m: ArrayMesh) -> ArrayMesh:
	if not LOD_BONECOS or m == null or m.get_surface_count() == 0:
		return m
	var im := ImporterMesh.new()
	for s in m.get_surface_count():
		im.add_surface(m.surface_get_primitive_type(s), m.surface_get_arrays(s), [], {}, m.surface_get_material(s), m.surface_get_name(s), m.surface_get_format(s))
	im.generate_lods(25.0, 60.0, [])
	var out := im.get_mesh()
	return out if out != null and out.get_surface_count() == m.get_surface_count() else m
static var _cache_cabeca := {}
static var _cache_cabelo := {}


## a "impressão digital" do esqueleto (onde ficam a cabeça, o ombro e o pé)
static func _assinatura(esq: Skeleton3D) -> String:
	var t := ""
	for k in ["head", "r upperarm", "r foot", "neck"]:
		var b := _osso(esq, k)
		t += str(esq.get_bone_global_rest(b).origin.snapped(Vector3.ONE * 0.5)) if b >= 0 else "-"
	return t


## D-288: faz de antemão as malhas dos bonecos (na tela de carregamento), para
## nenhum boneco novo travar o jogo no meio da partida.
static func preparar(esq: Skeleton3D, nome: String) -> void:
	dados(nome, esq)
	corpo_roupa(nome, esq, "sobretudo")
	corpo_roupa(nome, esq, "jaqueta")   # D-294: o samurai saiu da lista


## D-287/D-288: a malha do corpo com a roupa (tipo: "sobretudo" ou "samurai").
## Uma por boneco e por tipo de roupa; a cabeça e o cabelo não mudam.
static func corpo_roupa(nome: String, esq: Skeleton3D, tipo: String) -> Array:
	# D-288: o corpo é o mesmo para todos com o mesmo esqueleto (os pipeiros
	# Rocketbox têm o mesmo; as pipeiras, outro): feito uma vez por tipo
	var chave := _assinatura(esq) + "|" + tipo
	if _cache_corpo.has(chave):
		return _cache_corpo[chave]
	var menina := eh_menina(nome)
	var pr := preset(nome)
	var o := {}
	for k in ["pelvis", "spine", "spine1", "spine2", "neck", "head", "l upperarm", "l forearm", "l hand",
			"r upperarm", "r forearm", "r hand", "l thigh", "l calf", "l foot", "l toe0", "r thigh", "r calf",
			"r foot", "r toe0"]:
		o[k] = _osso(esq, k)
	var P := {}
	for k in o:
		P[k] = esq.get_bone_global_rest(int(o[k])).origin if int(o[k]) >= 0 else Vector3.ZERO
	var pescoco_y: float = (P["neck"] as Vector3).y
	var u: float = absf((P["head"] as Vector3).y - (P["r foot"] as Vector3).y) / 148.55   # cm do esqueleto
	var ombro: float = absf((P["r upperarm"] as Vector3).z)
	var c := Construtor.new()
	# --- tronco ---
	var tab: Array = TRONCO_F if menina else TRONCO_M
	var s0 := float(tab[0][0])
	var s1 := float(tab[-1][0])
	var coluna := [["pelvis", 0.0], ["spine", 0.0], ["spine1", 0.0], ["spine2", 0.0], ["neck", 0.0]]
	for e in coluna:
		e[1] = (P[e[0]] as Vector3).y
	var centro_x := func(y: float) -> float:
		for i in coluna.size() - 1:
			var a: Array = coluna[i]
			var b: Array = coluna[i + 1]
			if y <= float(b[1]):
				var k := clampf((y - float(a[1])) / maxf(float(b[1]) - float(a[1]), 1e-4), 0.0, 1.0)
				return lerpf((P[a[0]] as Vector3).x, (P[b[0]] as Vector3).x, k)
		return (P["neck"] as Vector3).x
	var pesos_y := func(y: float) -> Array:
		if y <= float(coluna[0][1]):
			return [[o["pelvis"]], [1.0]]
		for i in coluna.size() - 1:
			var a: Array = coluna[i]
			var b: Array = coluna[i + 1]
			if y <= float(b[1]):
				var k := clampf((y - float(a[1])) / maxf(float(b[1]) - float(a[1]), 1e-4), 0.0, 1.0)
				return [[o[a[0]], o[b[0]]], [1.0 - k, k]]
		return [[o["neck"]], [1.0]]
	var f_tronco := func(uu: float, vv: float) -> Vector3:
		var s := lerpf(s0, s1, vv)
		var y := s * pescoco_y
		var w := _lerp_tab(tab, s, 1) * ombro
		var d := _lerp_tab(tab, s, 2) * ombro
		var peito := _lerp_tab(tab, s, 3) * ombro
		var th := uu * TAU
		var cs := cos(th)
		var sn := sin(th)
		var dx := d + (peito * smoothstep(0.0, 1.0, cs) if cs > 0.0 else 0.0)
		# D-289: o peitoral em dois (um sulco no meio do peito) e o abdômen
		if cs > 0.0 and not menina:
			var meio := exp(-pow(sn / 0.13, 2.0))
			var no_peito := smoothstep(0.5, 0.6, s) * (1.0 - smoothstep(0.8, 0.88, s))
			dx -= 1.3 * u * meio * no_peito * cs
			var na_barriga := smoothstep(0.12, 0.2, s) * (1.0 - smoothstep(0.48, 0.55, s))
			dx -= 0.6 * u * meio * na_barriga * cs
		return Vector3(float(centro_x.call(y)) + dx * _sp(cs, 0.8), y, w * _sp(sn, 0.8))
	var dentro_tronco := func(_uu: float, vv: float) -> Vector3:
		var y := lerpf(s0, s1, vv) * pescoco_y
		return Vector3(float(centro_x.call(y)), y, 0.0)
	var info_tronco := func(uu: float, vv: float, p: Vector3) -> Array:
		var pw: Array = pesos_y.call(p.y)
		return [Vector2(uu, 0.0), Vector2(TRONCO, p.y / pescoco_y), pw[0], pw[1]]
	c.grade(40, 30, f_tronco, dentro_tronco, info_tronco)
	# --- pescoço ---
	var cab: Vector3 = P["head"]
	var cab_c := cab + Vector3(4.2, 9.2, 0.0) * u   # centro da cabeça de anime
	var n0: Vector3 = (P["neck"] as Vector3) - Vector3(0.0, 2.0 * u, 0.0)
	var n1 := cab + (cab_c - cab) * 0.35
	var r_pesc := (4.4 if menina else 6.3) * u
	c.grade(14, 4, func(uu: float, vv: float) -> Vector3:
			var ax := (n1 - n0).normalized()
			var e1 := ax.cross(Vector3(0, 0, 1)).normalized()
			var e2 := ax.cross(e1)
			var th := uu * TAU
			return n0.lerp(n1, vv) + (e1 * cos(th) + e2 * sin(th)) * r_pesc,
		func(_uu: float, vv: float) -> Vector3: return n0.lerp(n1, vv),
		func(uu: float, vv: float, _p: Vector3) -> Array:
			var k := smoothstep(0.4, 1.0, vv)
			return [Vector2(uu, 0.0), Vector2(PESCOCO, vv), [o["neck"], o["head"]], [1.0 - k, k]])
	# --- braços e pernas ---
	var esc_braco := 0.82 if menina else 1.0
	for lado in ["l", "r"]:
		var fora := Vector3(0, 0, 1.0 if lado == "r" else -1.0)
		_membro(c, [P[lado + " upperarm"], P[lado + " forearm"], P[lado + " hand"]],
			[o[lado + " upperarm"], o[lado + " forearm"], o[lado + " hand"]], BRACO_M, esc_braco * u,
			BRACO, ANTEBRACO, fora, -0.04, 2.04)
		_membro(c, [P[lado + " thigh"], P[lado + " calf"], P[lado + " foot"]],
			[o[lado + " thigh"], o[lado + " calf"], o[lado + " foot"]], PERNA_F if menina else PERNA_M, u,
			COXA, CANELA, fora, -0.14, 2.2)   # D-294: entra mais no sapato (sem vão no tornozelo)
		_mao_dedos(c, esq, lado, fora, esc_braco * u)
		_pe(c, o[lado + " foot"], P[lado + " foot"], P[lado + " toe0"], (0.9 if menina else 1.0) * u)
	if tipo == "sobretudo":
		# --- D-287: sobretudo longo (casaco aberto na frente, gola alta, mangas
		# compridas e a saia do casaco até o meio da canela, abrindo atrás). Faz
		# parte da malha do corpo (o mesmo material e o mesmo contorno: nenhum
		# desenho a mais por boneco). Por fora (CASACO) e o forro por dentro
		# (FORRO). UV.x = distância em cm até a barra (a faixa de enfeite).
		var off := 1.3 * u
		var esp_cas := 0.6 * u
		var s_cin := 0.1
		var s_omb := 0.93
		var f_s := func(uu: float, s: float) -> Vector3:
			return f_tronco.call(uu, (s - s0) / (s1 - s0))
		var n_s := func(uu: float, s: float) -> Vector3:
			var e := 0.002
			var p: Vector3 = f_s.call(uu, s)
			var du: Vector3 = (f_s.call(uu + e, s) as Vector3) - p
			var dv: Vector3 = (f_s.call(uu, s + e) as Vector3) - p
			var nn := du.cross(dv).normalized()
			var y := p.y
			if nn.dot(p - Vector3(float(centro_x.call(y)), y, 0.0)) < 0.0:
				nn = -nn
			return nn
		var abertura := func(s: float) -> float:
			return deg_to_rad(lerpf(9.0, 36.0, smoothstep(0.4, 0.93, s)))
		for virar in [false, true]:
			var o_lado: float = off - (esp_cas if virar else 0.0)
			c.grade(22, 14, func(uu: float, vv: float) -> Vector3:
					var s := lerpf(s_cin, s_omb, vv)
					var g: float = abertura.call(s)
					var th := g + uu * (TAU - 2.0 * g)
					return (f_s.call(th / TAU, s) as Vector3) + (n_s.call(th / TAU, s) as Vector3) * o_lado,
				func(_uu: float, vv: float) -> Vector3:
					var y := lerpf(s_cin, s_omb, vv) * pescoco_y
					return Vector3(float(centro_x.call(y)), y, 0.0),
				func(uu: float, vv: float, p: Vector3) -> Array:
					var s := lerpf(s_cin, s_omb, vv)
					var g: float = abertura.call(s)
					var th := g + uu * (TAU - 2.0 * g)
					var d := minf(th - g, TAU - g - th) * 11.0 * u
					var pw: Array = pesos_y.call(p.y)
					return [Vector2(d, 1.0 + th / TAU), Vector2(FORRO if virar else CASACO, s), pw[0], pw[1]],
				virar)
		# gola alta (mais alta atrás), aberta na frente
		var pesc_p: Vector3 = P["neck"]
		var gola_y := s_omb * pescoco_y - 1.0 * u
		for virar in [false, true]:
			var dr: float = -esp_cas if virar else 0.0
			c.grade(18, 4, func(uu: float, vv: float) -> Vector3:
					var g := deg_to_rad(38.0)
					var th := g + uu * (TAU - 2.0 * g)
					var alto := (7.0 + 3.0 * maxf(-cos(th), 0.0)) * u
					var rx := lerpf(7.6, 9.4, vv) * u + dr
					var rz := lerpf(9.0, 10.8, vv) * u + dr
					return Vector3(pesc_p.x + 0.4 * u - 1.2 * u * vv + rx * cos(th), gola_y + alto * vv, rz * sin(th)),
				func(_uu: float, vv: float) -> Vector3: return Vector3(pesc_p.x, gola_y + 4.0 * u * vv, 0.0),
				func(uu: float, vv: float, _p: Vector3) -> Array:
					var g := deg_to_rad(38.0)
					var th := g + uu * (TAU - 2.0 * g)
					var alto := (7.0 + 3.0 * maxf(-cos(th), 0.0)) * u
					var d := minf((1.0 - vv) * alto, minf(th - g, TAU - g - th) * 9.0 * u)
					return [Vector2(d, 0.0), Vector2(FORRO if virar else CASACO, 1.0), [o["spine2"], o["neck"]], [0.4, 0.6]],
				virar)
		# mangas por cima dos braços, com o punho mais largo
		for lado in ["l", "r"]:
			var fora2 := Vector3(0, 0, 1.0 if lado == "r" else -1.0)
			_membro(c, [P[lado + " upperarm"], P[lado + " forearm"], P[lado + " hand"]],
				[o[lado + " upperarm"], o[lado + " forearm"], o[lado + " hand"]], BRACO_M, esc_braco * u,
				BRACO, ANTEBRACO, fora2, -0.06, 1.95, 1.1 * u, MANGA_CASACO)
		# a saia do casaco: duas metades (direita e esquerda), abertas na frente
		# e com a fenda atrás; embaixo cada metade acompanha a coxa do seu lado
		var y_top := s_cin * pescoco_y
		var w0 := _lerp_tab(tab, s_cin, 1) * ombro + off
		var d0 := _lerp_tab(tab, s_cin, 2) * ombro + off
		var cx0: float = centro_x.call(y_top)
		var joelho: Vector3 = P["r calf"]
		var pe_r: Vector3 = P["r foot"]
		var y_bot := joelho.y + (pe_r.y - joelho.y) * 0.45
		var comp := y_top - y_bot
		var largura := func(vv: float) -> Vector2:
			var k := pow(vv, 0.7)
			return Vector2(lerpf(w0, (19.0 if menina else 22.0) * u, k), lerpf(d0, (13.5 if menina else 15.0) * u, k))
		for lado in ["r", "l"]:
			for virar in [false, true]:
				var ang := func(uu: float, vv: float) -> float:
					var gf := deg_to_rad(lerpf(9.0, 30.0, vv))
					var gb := deg_to_rad(lerpf(0.0, 8.0, smoothstep(0.2, 1.0, vv)))
					if lado == "r":
						return lerpf(gf, PI - gb, uu)
					return lerpf(PI + gb, TAU - gf, uu)
				var dr2: float = esp_cas if virar else 0.0
				c.grade(14, 16, func(uu: float, vv: float) -> Vector3:
						var th: float = ang.call(uu, vv)
						var wd: Vector2 = largura.call(vv)
						var nr := Vector3(cos(th) / wd.y, 0.0, sin(th) / wd.x).normalized()
						return Vector3(cx0 - 1.5 * u * vv + wd.y * _sp(cos(th), 0.85), y_top - comp * vv, wd.x * _sp(sin(th), 0.85)) - nr * dr2,
					func(_uu: float, vv: float) -> Vector3: return Vector3(cx0, y_top - comp * vv, 0.0),
					func(uu: float, vv: float, _p: Vector3) -> Array:
						var th: float = ang.call(uu, vv)
						var wd: Vector2 = largura.call(vv)
						var r := (wd.x + wd.y) * 0.5
						var gf := deg_to_rad(lerpf(9.0, 30.0, vv))
						var frente := (th - gf) if lado == "r" else (TAU - gf - th)
						var d := minf(frente * r, (1.0 - vv) * comp)
						var pw: Array = pesos_y.call(y_top)
						var k := 0.7 * smoothstep(0.05, 1.0, vv)
						var ob: Array = (pw[0] as Array).duplicate()
						var pp: Array = []
						for q in (pw[1] as Array):
							pp.append(float(q) * (1.0 - k))
						ob.append(o[lado + " thigh"])
						pp.append(k)
						return [Vector2(d, 0.0), Vector2(FORRO if virar else CASACO, vv), ob, pp],
					virar)
	elif tipo == "samurai":
		_samurai(c, esq, o, P, menina, u, ombro, pescoco_y, tab, s0, s1, f_tronco, centro_x, pesos_y, esc_braco)
	elif tipo in ESTILOS_NOVOS:
		_estilo_novo(c, o, P, menina, u, pescoco_y, s0, s1, f_tronco, centro_x, pesos_y, esc_braco, tipo)
	var r := [com_lod(c.malha()), c.skin(esq)]
	_cache_corpo[chave] = r
	return r


## D-288: o pipeiro samurai (o Lucas mandou ilustrações de samurai de anime:
## "quero as roupas mais fodas"). Original: quimono aberto no peito com
## estampa forte, mangas largas até o cotovelo, faixa na cintura com as
## pontas soltas, hakama (calça larga) e faixas enroladas no antebraço.
static func _samurai(c: Construtor, esq: Skeleton3D, o: Dictionary, P: Dictionary, menina: bool, u: float,
		ombro: float, pescoco_y: float, tab: Array, s0: float, s1: float, f_tronco: Callable,
		centro_x: Callable, pesos_y: Callable, esc_braco: float) -> void:
	var f_s := func(uu: float, s: float) -> Vector3:
		return f_tronco.call(uu, (s - s0) / (s1 - s0))
	var n_s := func(uu: float, s: float) -> Vector3:
		var e := 0.002
		var p: Vector3 = f_s.call(uu, s)
		var du: Vector3 = (f_s.call(uu + e, s) as Vector3) - p
		var dv: Vector3 = (f_s.call(uu, s + e) as Vector3) - p
		var nn := du.cross(dv).normalized()
		if nn.dot(p - Vector3(float(centro_x.call(p.y)), p.y, 0.0)) < 0.0:
			nn = -nn
		return nn
	var esp := 0.6 * u
	# quimono: do quadril ao pescoço, aberto em "V" no peito (mais fechado
	# embaixo, onde entra na faixa); a gola é a barra pintada
	var s_a := -0.02
	var s_b := 0.97
	var abre := func(s: float) -> float:
		return deg_to_rad(lerpf(3.0, 27.0 if not menina else 18.0, smoothstep(0.3, 0.97, s)))
	for virar in [false, true]:
		var o_l: float = 1.2 * u - (esp if virar else 0.0)
		c.grade(22, 16, func(uu: float, vv: float) -> Vector3:
				var s := lerpf(s_a, s_b, vv)
				var g: float = abre.call(s)
				var th := g + uu * (TAU - 2.0 * g)
				return (f_s.call(th / TAU, s) as Vector3) + (n_s.call(th / TAU, s) as Vector3) * o_l,
			func(_uu: float, vv: float) -> Vector3:
				var y := lerpf(s_a, s_b, vv) * pescoco_y
				return Vector3(float(centro_x.call(y)), y, 0.0),
			func(uu: float, vv: float, p: Vector3) -> Array:
				var s := lerpf(s_a, s_b, vv)
				var g: float = abre.call(s)
				var th := g + uu * (TAU - 2.0 * g)
				var d := minf(th - g, TAU - g - th) * 11.0 * u
				var pw: Array = pesos_y.call(p.y)
				return [Vector2(th / TAU, d), Vector2(FORRO if virar else QUIMONO, s), pw[0], pw[1]],
			virar)
	# faixa (obi) por cima do quimono, fechada
	var s_f0 := 0.0
	var s_f1 := 0.15
	c.grade(24, 4, func(uu: float, vv: float) -> Vector3:
			var s := lerpf(s_f0, s_f1, vv)
			return (f_s.call(uu, s) as Vector3) + (n_s.call(uu, s) as Vector3) * 2.3 * u,
		func(_uu: float, vv: float) -> Vector3:
			var y := lerpf(s_f0, s_f1, vv) * pescoco_y
			return Vector3(float(centro_x.call(y)), y, 0.0),
		func(uu: float, vv: float, p: Vector3) -> Array:
			var pw: Array = pesos_y.call(p.y)
			return [Vector2(uu, vv), Vector2(OBI, 0.0), pw[0], pw[1]])
	# o nó na frente, do lado esquerdo, e as duas pontas soltas
	var th_no := -deg_to_rad(28.0)
	var s_no := 0.07
	var no_p: Vector3 = (f_s.call(th_no / TAU + 1.0, s_no) as Vector3) + (n_s.call(th_no / TAU + 1.0, s_no) as Vector3) * 3.6 * u
	var n_no: Vector3 = n_s.call(th_no / TAU + 1.0, s_no)
	var pw_no: Array = pesos_y.call(no_p.y)
	c.grade(10, 8, func(uu: float, vv: float) -> Vector3:
			var d := _esfera(uu, vv)
			return no_p + Vector3(d.x * 3.0, d.y * 3.6, d.z * 3.0) * u,
		func(_uu: float, _vv: float) -> Vector3: return no_p,
		func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(OBI, 0.0), pw_no[0], pw_no[1]])
	var lat := Vector3.UP.cross(n_no).normalized()
	for ponta in [[-1.0, 30.0, 0.08], [1.0, 24.0, -0.12]]:
		var comp: float = float(ponta[1]) * u
		var abre_p: float = float(ponta[2])
		var lado_p: float = float(ponta[0])
		for virar in [false, true]:
			c.grade(4, 10, func(uu: float, vv: float) -> Vector3:
					var largura := lerpf(4.0, 5.5, vv) * u
					var x := (uu - 0.5) * largura
					var base := no_p + lat * (lado_p * 1.6 * u) + n_no * (1.2 * u)
					var desce := Vector3.DOWN * comp * vv + lat * (abre_p * comp * vv) + n_no * (1.5 * u * vv * vv)
					return base + desce + lat * x + (n_no * (-esp) if virar else Vector3.ZERO),
				func(uu: float, vv: float) -> Vector3:
					var base := no_p + lat * (lado_p * 1.6 * u) + Vector3.DOWN * comp * vv
					return base - n_no * 5.0 * u,
				func(uu: float, vv: float, _p: Vector3) -> Array:
					var k := 0.45 * smoothstep(0.1, 1.0, vv)
					var ob: Array = (pw_no[0] as Array).duplicate()
					var pp: Array = []
					for q in (pw_no[1] as Array):
						pp.append(float(q) * (1.0 - k))
					ob.append(o["l thigh"] if lado_p < 0.0 else o["r thigh"])
					pp.append(k)
					return [Vector2(uu, vv), Vector2(OBI_AVESSO if virar else OBI, 0.0), ob, pp],
				virar)
	# mangas largas até um pouco depois do cotovelo, pendendo para baixo
	for lado in ["l", "r"]:
		var fora := Vector3(0, 0, 1.0 if lado == "r" else -1.0)
		var largas := func(a: float) -> float:
			return (1.4 + 7.5 * smoothstep(0.15, 1.05, a)) * u
		for virar in [false, true]:
			var largas_v := func(a: float) -> float:
				return float(largas.call(a)) - (esp if virar else 0.0)
			_membro(c, [P[lado + " upperarm"], P[lado + " forearm"], P[lado + " hand"]],
				[o[lado + " upperarm"], o[lado + " forearm"], o[lado + " hand"]], BRACO_M, esc_braco * u,
				BRACO, ANTEBRACO, fora, -0.06, 1.08, 0.0, FORRO if virar else MANGA_QUIMONO, largas_v, virar, 5.0 * u, 14, 12 if virar else 14)
	# hakama: calça larga em cada perna, abrindo até o tornozelo
	for lado in ["l", "r"]:
		var fora2 := Vector3(0, 0, 1.0 if lado == "r" else -1.0)
		for virar in [false, true]:
			var larga := func(a: float) -> float:
				return (3.2 + 6.0 * smoothstep(0.1, 1.85, a)) * u - (esp if virar else 0.0)
			_membro(c, [P[lado + " thigh"], P[lado + " calf"], P[lado + " foot"]],
				[o[lado + " thigh"], o[lado + " calf"], o[lado + " foot"]], PERNA_F if menina else PERNA_M, u,
				COXA, CANELA, fora2, -0.1, 1.86, 0.0, FORRO if virar else HAKAMA, larga, virar, 0.0, 18, 10 if virar else 14)


## D-293: as roupas novas, peça por peça.
static func _estilo_novo(c: Construtor, o: Dictionary, P: Dictionary, menina: bool, u: float, pescoco_y: float,
		s0: float, s1: float, f_tronco: Callable, centro_x: Callable, pesos_y: Callable, esc_braco: float, tipo: String) -> void:
	var f_s := func(uu: float, s: float) -> Vector3:
		return f_tronco.call(uu, (s - s0) / (s1 - s0))
	var n_s := func(uu: float, s: float) -> Vector3:
		var e := 0.002
		var p: Vector3 = f_s.call(uu, s)
		var du: Vector3 = (f_s.call(uu + e, s) as Vector3) - p
		var dv: Vector3 = (f_s.call(uu, s + e) as Vector3) - p
		var nn := du.cross(dv).normalized()
		if nn.dot(p - Vector3(float(centro_x.call(p.y)), p.y, 0.0)) < 0.0:
			nn = -nn
		return nn
	var esp := 0.6 * u
	# o corpo da roupa: casca em volta do tronco (abre: o meio da frente aberto)
	var casca := func(s_a: float, s_b: float, off: float, abre_graus: float, virar_tambem: bool) -> void:
		for virar in ([false, true] if virar_tambem else [false]):
			var o_l: float = off - (esp if virar else 0.0)
			c.grade(28, 18, func(uu: float, vv: float) -> Vector3:
					var s := lerpf(s_a, s_b, vv)
					var g := deg_to_rad(abre_graus)
					var th := g + uu * (TAU - 2.0 * g)
					return (f_s.call(th / TAU, s) as Vector3) + (n_s.call(th / TAU, s) as Vector3) * o_l,
				func(_uu: float, vv: float) -> Vector3:
					var y := lerpf(s_a, s_b, vv) * pescoco_y
					return Vector3(float(centro_x.call(y)), y, 0.0),
				func(uu: float, vv: float, p: Vector3) -> Array:
					var s := lerpf(s_a, s_b, vv)
					var g := deg_to_rad(abre_graus)
					var th := g + uu * (TAU - 2.0 * g)
					var d := minf(th - g, TAU - g - th) * 11.0 * u if abre_graus > 0.1 else 99.0
					var pw: Array = pesos_y.call(p.y)
					return [Vector2(th / TAU, d), Vector2(FORRO if virar else ROUPA_TRONCO, s), pw[0], pw[1]],
				virar)
	var mangas := func(a1: float, folga: Callable) -> void:
		for lado in ["l", "r"]:
			var fora := Vector3(0, 0, 1.0 if lado == "r" else -1.0)
			_membro(c, [P[lado + " upperarm"], P[lado + " forearm"], P[lado + " hand"]],
				[o[lado + " upperarm"], o[lado + " forearm"], o[lado + " hand"]], BRACO_M, esc_braco * u,
				BRACO, ANTEBRACO, fora, -0.05, a1, 0.0, ROUPA_MANGA, folga, false, 0.0, 30, 14)
	var calcas := func(l1: float, folga: Callable) -> void:
		for lado in ["l", "r"]:
			var fora2 := Vector3(0, 0, 1.0 if lado == "r" else -1.0)
			_membro(c, [P[lado + " thigh"], P[lado + " calf"], P[lado + " foot"]],
				[o[lado + " thigh"], o[lado + " calf"], o[lado + " foot"]], PERNA_F if menina else PERNA_M, u,
				COXA, CANELA, fora2, -0.1, l1, 0.0, ROUPA_CALCA, folga, false, 0.0, 30, 14)
	var pesc: Vector3 = P["neck"]
	var gola := func(alto: float, r0: float, r1: float, abre_g: float, parte: int) -> void:
		var y0 := 0.93 * pescoco_y - 1.0 * u
		for virar in [false, true]:
			var dr: float = -esp if virar else 0.0
			c.grade(18, 3, func(uu: float, vv: float) -> Vector3:
					var g := deg_to_rad(abre_g)
					var th := g + uu * (TAU - 2.0 * g)
					var rx := lerpf(r0 * 0.85, r1 * 0.85, vv) * u + dr
					var rz := lerpf(r0, r1, vv) * u + dr
					return Vector3(pesc.x + 0.3 * u + rx * cos(th), y0 + alto * u * vv, rz * sin(th)),
				func(_uu: float, vv: float) -> Vector3: return Vector3(pesc.x, y0 + alto * u * vv, 0.0),
				func(uu: float, vv: float, _p: Vector3) -> Array:
					return [Vector2(uu, (1.0 - vv) * alto), Vector2(FORRO if virar else parte, 1.0), [o["spine2"], o["neck"]], [0.4, 0.6]],
				virar)
	match tipo:
		"moletom":
			casca.call(-0.06, 0.985, 1.8 * u, 0.0, false)
			mangas.call(1.97, func(a: float) -> float: return (0.7 + 1.0 * smoothstep(0.05, 0.4, a) - 1.0 * smoothstep(1.84, 1.97, a)) * u)
			calcas.call(1.93, func(l: float) -> float: return (1.5 + 0.4 * smoothstep(0.3, 1.2, l) - 1.4 * smoothstep(1.78, 1.9, l)) * u)
			# o capuz deitado nas costas e os dois cordões na frente
			var cc := pesc + Vector3(-6.5 * u, 0.5 * u, 0.0)
			for virar in [false, true]:
				var k: float = 1.0 if not virar else 0.88
				c.grade(16, 10, func(uu: float, vv: float) -> Vector3:
						var th := lerpf(-PI * 0.5, PI * 0.5, uu)
						var fi := vv * PI * 0.62
						var d := Vector3(-sin(fi) * 0.9 - 0.1, cos(fi) * 0.35 - 0.2 * sin(fi), sin(th) * 0.0)
						var lado := sin(th)
						return cc + Vector3((-sin(fi) * 7.0 - 1.0) * u * k, (cos(fi) * 5.5 - sin(fi) * 6.0) * u * k, lado * (8.5 - 2.5 * sin(fi)) * u * k) + d * 0.0,
					func(_uu: float, _vv: float) -> Vector3: return cc + Vector3(2.0 * u, -2.0 * u, 0.0),
					func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(FORRO if virar else ROUPA_CAPUZ, 0.0), [o["spine2"], o["neck"]], [0.6, 0.4]],
					virar)
			for sz in [-1.0, 1.0]:
				var a := pesc + Vector3(6.2 * u, -1.5 * u, sz * 3.2 * u)
				c.grade(6, 6, func(uu: float, vv: float) -> Vector3:
						var th := uu * TAU
						return a + Vector3(0.6 * u * vv + cos(th) * 0.45 * u, -14.0 * u * vv, sin(th) * 0.45 * u),
					func(_uu: float, vv: float) -> Vector3: return a + Vector3(0.6 * u * vv, -14.0 * u * vv, 0.0),
					func(_uu: float, _vv: float, _p: Vector3) -> Array: return [Vector2(0, 0), Vector2(ROUPA_PECA, 0.0), [o["spine2"]], [1.0]])
		"jaqueta":
			casca.call(-0.04, 0.965, 2.1 * u, 9.0, true)
			gola.call(3.5, 7.4, 7.8, 24.0, ROUPA_CAPUZ)
			mangas.call(1.97, func(a: float) -> float: return (0.8 + 1.2 * smoothstep(0.05, 0.4, a) - 1.3 * smoothstep(1.84, 1.97, a)) * u)
			calcas.call(1.95, func(l: float) -> float: return (1.9 + 0.3 * smoothstep(0.2, 1.0, l)) * u)
		"colegial":
			casca.call(-0.13, 0.975, 1.5 * u, 0.0, false)
			gola.call(4.6, 7.0, 7.2, 14.0, ROUPA_CAPUZ)
			mangas.call(1.96, func(a: float) -> float: return (0.7 + 0.8 * smoothstep(0.05, 0.4, a) - 0.3 * smoothstep(1.8, 1.96, a)) * u)
			calcas.call(1.95, func(l: float) -> float: return (1.5 + 0.4 * smoothstep(0.6, 1.6, l)) * u)
		"ninja":
			casca.call(0.0, 0.965, 1.4 * u, 0.0, false)
			calcas.call(1.88, func(l: float) -> float: return ((2.2 + 3.2 * smoothstep(0.15, 1.1, l)) * (1.0 - smoothstep(1.15, 1.4, l)) + 0.9 * smoothstep(1.15, 1.4, l)) * u)
			# o capuz levantado (cobre o cabelo; o rosto fica de fora) e a gola
			# de pano no pescoço
			var cab: Vector3 = P["head"]
			var cab_c := cab + Vector3(4.2, 9.2, 0.0) * u
			var med := _medidas_cabeca(menina, u)
			for virar in [false, true]:
				var off: float = 2.6 - (0.6 if virar else 0.0)
				c.grade(34, 18, func(uu: float, vv: float) -> Vector3:
						# a volta toda menos o rosto: th de 50° a 310° em volta, e por
						# cima da testa
						var th := lerpf(deg_to_rad(48.0), deg_to_rad(312.0), uu)
						var fi := vv * deg_to_rad(128.0)
						var p := Vector3(sin(fi) * cos(th), cos(fi), sin(fi) * sin(th))
						return cab_c + _cabeca_pos(p, med) + _cabeca_normal(p, med) * off * u,
					func(_uu: float, _vv: float) -> Vector3: return cab_c,
					func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(FORRO if virar else ROUPA_CAPUZ, 0.0), [o["head"]], [1.0]],
					virar)
				# a aba por cima da testa
				c.grade(14, 6, func(uu: float, vv: float) -> Vector3:
						var th := lerpf(deg_to_rad(-52.0), deg_to_rad(52.0), uu)
						var fi := lerpf(deg_to_rad(10.0), deg_to_rad(52.0), vv)
						var p := Vector3(sin(fi) * cos(th), cos(fi), sin(fi) * sin(th))
						return cab_c + _cabeca_pos(p, med) + _cabeca_normal(p, med) * off * u,
					func(_uu: float, _vv: float) -> Vector3: return cab_c,
					func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(FORRO if virar else ROUPA_CAPUZ, 0.0), [o["head"]], [1.0]],
					virar)
			var n0 := pesc + Vector3(0.0, -1.0 * u, 0.0)
			var n1 := cab + (cab_c - cab) * 0.25
			var r_g := (6.8 if not menina else 6.0) * u
			c.grade(18, 5, func(uu: float, vv: float) -> Vector3:
					var th := uu * TAU
					var r := r_g * lerpf(1.25, 1.0, vv)
					return n0.lerp(n1, vv) + Vector3(cos(th) * r * 0.9, 0.0, sin(th) * r),
				func(_uu: float, vv: float) -> Vector3: return n0.lerp(n1, vv),
				func(uu: float, vv: float, _p: Vector3) -> Array:
					var k := smoothstep(0.3, 1.0, vv) * 0.6
					return [Vector2(uu, vv), Vector2(ROUPA_CAPUZ, 0.0), [o["neck"], o["head"]], [1.0 - k, k]])


static func _esfera(uu: float, vv: float) -> Vector3:
	var th := uu * TAU
	var fi := clampf(vv, 0.0, 1.0) * PI
	return Vector3(sin(fi) * cos(th), cos(fi), sin(fi) * sin(th))


static func _medidas_cabeca(menina: bool, u: float) -> Dictionary:
	var k := (0.95 if menina else 1.0) * u
	return {"rx": 11.4 * k, "ry": 12.6 * k, "rz": 10.5 * k, "ry_baixo": 12.2 * k, "queixo": 4.8 * k,
		"mandibula": 0.4 if menina else 0.46}


## forma da cabeça de anime: crânio redondo e a parte de baixo afinando até
## um queixo pequeno na frente
static func _cabeca_pos(p: Vector3, m: Dictionary) -> Vector3:
	var rx: float = m["rx"]
	var ry: float = m["ry"]
	var rz: float = m["rz"]
	if p.y >= 0.0:
		var nuca := 1.0 + 0.07 * maxf(-p.x, 0.0)
		return Vector3(p.x * rx * nuca, p.y * ry, p.z * rz * (1.0 + 0.03 * maxf(-p.x, 0.0)))
	var s := -p.y
	var kz := lerpf(1.0, float(m["mandibula"]), smoothstep(0.15, 1.0, s))
	var x := p.x * rx
	if p.x < 0.0:
		x *= lerpf(1.07, 0.55, smoothstep(0.0, 1.0, s))
	else:
		x *= lerpf(1.0, 0.82, smoothstep(0.2, 1.0, s))
	x += float(m["queixo"]) * smoothstep(0.3, 1.0, s)
	return Vector3(x, p.y * float(m["ry_baixo"]), p.z * rz * kz)


## normal da superfície da cabeça na direção p (por diferença)
static func _cabeca_normal(p: Vector3, m: Dictionary) -> Vector3:
	var t1 := p.cross(Vector3.UP if absf(p.y) < 0.95 else Vector3.RIGHT).normalized()
	var t2 := p.cross(t1).normalized()
	var e := 0.01
	var a := _cabeca_pos((p + t1 * e).normalized(), m) - _cabeca_pos((p - t1 * e).normalized(), m)
	var b := _cabeca_pos((p + t2 * e).normalized(), m) - _cabeca_pos((p - t2 * e).normalized(), m)
	var nn := a.cross(b).normalized()
	if nn.dot(_cabeca_pos(p, m)) < 0.0:
		nn = -nn
	return nn


## braço ou perna: tubo pelos três ossos (a: -cap..0 ombro/quadril, 1
## cotovelo/joelho, 2 punho/tornozelo), dobrando macio na junta
static func _membro(c: Construtor, pts: Array, ossos: Array, raios: Array, esc: float, p1: int, p2: int,
		fora: Vector3, a0: float, a1: float, extra := 0.0, parte_fixa := -1, extra_f := Callable(),
		virar := false, cai := 0.0, nv := 34, nu := 14) -> void:
	var A: Vector3 = pts[0]
	var B: Vector3 = pts[1]
	var C: Vector3 = pts[2]
	var pos := func(a: float) -> Vector3:
		if a <= 1.0:
			return A + (B - A) * a
		return B + (C - B) * (a - 1.0)
	var tang := func(a: float) -> Vector3:
		var d1 := (B - A).normalized()
		var d2 := (C - B).normalized()
		return d1.lerp(d2, smoothstep(0.9, 1.1, a)).normalized()
	var raio := func(a: float) -> float:
		if a < 0.0:
			var r0 := _lerp_tab(raios, 0.0, 1)
			return r0 * sqrt(maxf(0.0, 1.0 - pow(a / a0, 2.0))) * esc
		if a > 2.0:
			var r2 := _lerp_tab(raios, 2.0, 1)
			return r2 * sqrt(maxf(0.0, 1.0 - pow((a - 2.0) / (a1 - 2.0), 2.0))) * esc
		if extra_f.is_valid():
			return _lerp_tab(raios, clampf(a, 0.0, 2.0), 1) * esc + float(extra_f.call(a))
		return _lerp_tab(raios, a, 1) * esc + extra * (1.0 + 0.5 * smoothstep(1.75, 2.0, a))
	var f := func(uu: float, vv: float) -> Vector3:
		var a := lerpf(a0, a1, vv)
		var t: Vector3 = tang.call(a)
		var e1 := (fora - t * fora.dot(t)).normalized()
		var e2 := t.cross(e1)
		var th := uu * TAU
		# cai: a manga larga pende para baixo (cm na ponta)
		var desce := Vector3.DOWN * cai * smoothstep(0.2, 1.0, a)
		return (pos.call(a) as Vector3) + desce + (e1 * cos(th) + e2 * sin(th)) * float(raio.call(a))
	var dentro := func(_uu: float, vv: float) -> Vector3:
		var a := lerpf(a0, a1, vv)
		return (pos.call(a) as Vector3) + Vector3.DOWN * cai * smoothstep(0.2, 1.0, a)
	var info := func(uu: float, vv: float, _p: Vector3) -> Array:
		var a := lerpf(a0, a1, vv)
		# a coordenada é contínua (0..2) na parte de cima (braço/coxa): sem
		# costura falsa no cotovelo e no joelho
		var parte := p1
		var t := clampf(a, 0.0, 2.0)
		var ob: Array
		var pw: Array
		if a < 0.82:
			ob = [ossos[0]]
			pw = [1.0]
		elif a < 1.14:
			var k := smoothstep(0.82, 1.14, a)
			ob = [ossos[0], ossos[1]]
			pw = [1.0 - k, k]
		elif a < 1.86:
			ob = [ossos[1]]
			pw = [1.0]
		else:
			var k2 := smoothstep(1.86, 2.04, a) * 0.6
			ob = [ossos[1], ossos[2]]
			pw = [1.0 - k2, k2]
		if parte_fixa == MANGA_CASACO:
			# manga do casaco: UV.x = distância (cm) até o punho (a barra)
			return [Vector2((a1 - a) * C.distance_to(B), 1.0 + uu), Vector2(parte_fixa, t), ob, pw]
		if parte_fixa >= 0:
			# D-288: manga do quimono e hakama: UV.x = a volta (estampa e pregas),
			# UV.y = distância (cm) até a barra
			var fim := (a1 - a) * (B.distance_to(A) if a1 <= 1.05 else C.distance_to(B))
			return [Vector2(uu, fim), Vector2(parte_fixa, t), ob, pw]
		return [Vector2(uu, 0.0), Vector2(parte, t), ob, pw]
	c.grade(nu, nv, f, dentro, info, virar)


## mão fechada (o pipeiro sempre segura alguma coisa): um punho oval e o polegar
static func _mao(c: Construtor, esq: Skeleton3D, osso: int, cot: Vector3, pulso: Vector3, fora: Vector3, esc: float) -> void:
	var ao_longo := esq.get_bone_global_rest(osso).basis.x.normalized()
	if ao_longo.dot(pulso - cot) < 0.0:
		ao_longo = -ao_longo
	var grossura := (fora - ao_longo * fora.dot(ao_longo)).normalized()
	var largura := ao_longo.cross(grossura).normalized()
	if largura.x < 0.0:
		largura = -largura
	var centro := pulso + ao_longo * 4.0 * esc
	c.grade(12, 9, func(uu: float, vv: float) -> Vector3:
			var d := _esfera(uu, vv)
			# d.y ao longo da mão, d.x na largura, d.z na grossura
			return centro + ao_longo * (d.y * 4.4 * esc) + largura * (d.x * 4.1 * esc) + grossura * (d.z * 2.9 * esc),
		func(_uu: float, _vv: float) -> Vector3: return centro,
		func(uu: float, _vv: float, _p: Vector3) -> Array: return [Vector2(uu, 0), Vector2(MAO, 0.5), [osso], [1.0]])
	var pol := pulso + ao_longo * 2.6 * esc + largura * 3.3 * esc - grossura * 0.8 * esc
	var eixo := (ao_longo + largura * 0.6).normalized()
	c.grade(8, 6, func(uu: float, vv: float) -> Vector3:
			var d := _esfera(uu, vv)
			return pol + eixo * (d.y * 2.6 * esc) + largura * (d.x * 1.3 * esc) + grossura * (d.z * 1.3 * esc),
		func(_uu: float, _vv: float) -> Vector3: return pol,
		func(uu: float, _vv: float, _p: Vector3) -> Array: return [Vector2(uu, 0), Vector2(MAO, 0.5), [osso], [1.0]])


## D-290: a mão com os cinco dedos (o Lucas sentiu falta deles no punho
## fechado). A palma vai do pulso até a base dos dedos; cada dedo é um tubo
## pelos seus três ossos, preso a eles, então os dedos fecham na linha e no
## carretel como antes (a mesma animação dos dedos do D-238).
static func _mao_dedos(c: Construtor, esq: Skeleton3D, lado: String, fora: Vector3, esc: float) -> void:
	var mao := _osso(esq, lado + " hand")
	var pulso := esq.get_bone_global_rest(mao).origin
	var bases: Array = []
	for k in [1, 2, 3, 4]:
		var b := _osso(esq, "%s finger%d" % [lado, k])
		if b >= 0:
			bases.append(esq.get_bone_global_rest(b).origin)
	if bases.size() < 4:
		return
	var meio := Vector3.ZERO
	for q in bases:
		meio += q
	meio /= bases.size()
	var ao_longo := (meio - pulso).normalized()
	var largura := ((bases[0] as Vector3) - (bases[3] as Vector3))
	var meia_larg := largura.length() * 0.5 + 0.9 * esc
	largura = (largura - ao_longo * largura.dot(ao_longo)).normalized()
	var grossura := ao_longo.cross(largura).normalized()
	var meio_palma := pulso.lerp(meio, 0.52)
	var meio_comp := pulso.distance_to(meio) * 0.5 + 0.7 * esc
	c.grade(12, 10, func(uu: float, vv: float) -> Vector3:
			var d := _esfera(uu, vv)
			return meio_palma + ao_longo * (d.y * meio_comp) + largura * (_sp(d.x, 0.7) * meia_larg) + grossura * (d.z * 1.7 * esc),
		func(_uu: float, _vv: float) -> Vector3: return meio_palma,
		func(uu: float, _vv: float, _p: Vector3) -> Array: return [Vector2(uu, 0), Vector2(MAO, 0.5), [mao], [1.0]])
	# os dedos (o polegar é o 0)
	for k in [0, 1, 2, 3, 4]:
		var ossos: Array = []
		for sufixo in ["", "1", "2"]:
			var nome := "%s finger%d%s" % [lado, k, sufixo] if k > 0 or sufixo == "" else "%s finger0%s" % [lado, sufixo]
			var b := _osso(esq, nome)
			if b >= 0:
				ossos.append(b)
		if ossos.size() < 3:
			continue
		var pts: Array = []
		for b in ossos:
			pts.append(esq.get_bone_global_rest(int(b)).origin)
		var ult: Vector3 = (pts[2] as Vector3) - (pts[1] as Vector3)
		pts.append((pts[2] as Vector3) + ult.normalized() * ult.length() * 0.95)
		var r := ([1.25, 1.0, 1.05, 1.0, 0.86][k] as float) * esc
		_dedo(c, pts, ossos, r)


## um dedo: tubo pelos pontos (3 juntas e a ponta), cada pedaço preso ao seu
## osso, dobrando macio nas juntas, com a ponta arredondada
static func _dedo(c: Construtor, pts: Array, ossos: Array, raio: float) -> void:
	var n := pts.size() - 1   # pedaços
	var a0 := -0.35
	var pos := func(a: float) -> Vector3:
		var i := clampi(int(floor(a)), 0, n - 1)
		var t := a - float(i)
		return (pts[i] as Vector3).lerp(pts[i + 1] as Vector3, t)
	var tang := func(a: float) -> Vector3:
		var i := clampi(int(floor(a)), 0, n - 1)
		return ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
	var r_em := func(a: float) -> float:
		var r := raio * lerpf(1.0, 0.85, clampf(a / float(n), 0.0, 1.0))
		if a > float(n) - 0.45:
			var k := (a - (float(n) - 0.45)) / 0.45
			r *= sqrt(maxf(0.0, 1.0 - k * k))
		return r
	var ref := ((pts[1] as Vector3) - (pts[0] as Vector3)).cross(Vector3.UP)
	if ref.length_squared() < 1e-6:
		ref = Vector3.RIGHT
	c.grade(8, 10, func(uu: float, vv: float) -> Vector3:
			var a := lerpf(a0, float(n), vv)
			var t: Vector3 = tang.call(a)
			var e1 := (ref - t * ref.dot(t)).normalized()
			var e2 := t.cross(e1)
			var th := uu * TAU
			return (pos.call(a) as Vector3) + (e1 * cos(th) + e2 * sin(th)) * float(r_em.call(a)),
		func(_uu: float, vv: float) -> Vector3: return pos.call(lerpf(a0, float(n), minf(vv, 0.97))),
		func(uu: float, vv: float, _p: Vector3) -> Array:
			var a := lerpf(a0, float(n), vv)
			var i := clampi(int(floor(a)), 0, ossos.size() - 1)
			var t := a - float(i)
			if i + 1 < ossos.size() and t > 0.8:
				var k := (t - 0.8) / 0.2 * 0.5
				return [Vector2(uu, 0), Vector2(MAO, 0.5), [ossos[i], ossos[i + 1]], [1.0 - k, k]]
			return [Vector2(uu, 0), Vector2(MAO, 0.5), [ossos[i]], [1.0]])


## pé: chinelo ou tênis (a malha é a mesma; o shader pinta)
static func _pe(c: Construtor, osso: int, tornozelo: Vector3, dedo: Vector3, esc: float) -> void:
	var chao := dedo.y - 0.25 * esc
	var fr := Vector3(dedo.x - tornozelo.x, 0.0, dedo.z - tornozelo.z).normalized()
	var lat := Vector3.UP.cross(fr).normalized()
	var calc := Vector3(tornozelo.x, chao, tornozelo.z) - fr * 4.8 * esc
	var ponta := Vector3(dedo.x, chao, dedo.z) + fr * 5.6 * esc
	var f := func(uu: float, vv: float) -> Vector3:
		var s := vv
		var w := _lerp_tab(PE_TAB, s, 1) * esc
		var h := _lerp_tab(PE_TAB, s, 2) * esc
		var k := pow(sin(PI * clampf(s, 0.0, 1.0)), 0.3)
		var th := uu * TAU
		var x := _sp(cos(th), 0.55) * w * k
		var y := _sp(sin(th), 0.55) * h * 0.5 * maxf(k, 0.15)
		return calc.lerp(ponta, s) + lat * x + Vector3.UP * (h * 0.5 + y)
	var dentro := func(_uu: float, vv: float) -> Vector3:
		return calc.lerp(ponta, vv) + Vector3.UP * (_lerp_tab(PE_TAB, vv, 2) * esc * 0.5)
	var info := func(_uu: float, vv: float, p: Vector3) -> Array:
		var w := _lerp_tab(PE_TAB, vv, 1) * esc
		var h := _lerp_tab(PE_TAB, vv, 2) * esc
		var l := (p - calc.lerp(ponta, vv)).dot(lat) / maxf(w, 0.01)
		return [Vector2(l, clampf((p.y - chao) / maxf(h, 0.01), 0.0, 1.0)), Vector2(PE, vv), [osso], [1.0]]
	c.grade(16, 16, f, dentro, info)


# ---------------------------------------------------------------------------
# Cabelos
# ---------------------------------------------------------------------------

## altura (p.y da esfera) da linha do cabelo em volta da cabeça
static func _linha_cabelo(th: float, frente: float, lado: float, atras: float) -> float:
	var cs := cos(th)
	if cs >= 0.0:
		return lerpf(lado, frente, pow(cs, 1.4))
	return lerpf(lado, atras, pow(-cs, 1.1))


## [malha, skin]. com_bone: sem as mechas de cima (o boné cobre) e o volume
## apertado.
static func _cabelo(esq: Skeleton3D, osso: int, cc: Vector3, med: Dictionary, estilo: String, com_bone: bool, nome: String) -> Array:
	var c := Construtor.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(nome + estilo))
	var u: float = float(med["ry"]) / 12.6
	# linha do cabelo e grossura da casca por estilo
	var frente := 0.44
	var lado := -0.08
	var atras := -0.55
	var grosso := 1.3
	var bolhas := 0.0
	match estilo:
		"platinado":
			lado = 0.05
			atras = -0.4
			grosso = 0.6
		"topete":
			lado = 0.0
			grosso = 0.7
		"crespo":
			frente = 0.5
			grosso = 3.4
			bolhas = 1.0
		"cacheado":
			frente = 0.5
			grosso = 3.0
			bolhas = 1.0
		"rabo", "coque":
			frente = 0.5
			grosso = 1.0
		"samurai", "repicado", "espetado":
			frente = 0.42
			grosso = 0.9
		"liso", "chanel":
			frente = 0.5
			lado = -0.3
			grosso = 1.3
	if com_bone:
		grosso = minf(grosso, 1.0)
		bolhas = 0.0
	var linha := func(th: float) -> float: return _linha_cabelo(th, frente, lado, atras)
	var casca := func(uu: float, vv: float) -> Vector3:
		var th := uu * TAU
		var fi_lim := acos(clampf(float(linha.call(th)), -1.0, 1.0))
		var fi := vv * fi_lim
		var p := Vector3(sin(fi) * cos(th), cos(fi), sin(fi) * sin(th))
		var g := grosso
		if bolhas > 0.0:
			g += 0.9 * sin(th * 9.0 + 1.0) * sin(fi * 11.0)
		g *= lerpf(1.0, 0.35, smoothstep(0.8, 1.0, vv))
		return cc + _cabeca_pos(p, med) + _cabeca_normal(p, med) * g * u
	c.grade(40, 14, casca, func(_uu: float, _vv: float) -> Vector3: return cc,
		func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(0, 0), [osso], [1.0]])
	# mechas: [azimute°, elevação°, comprimento cm, raio da base cm, direção, curva, achatar]
	var mechas: Array = []
	var cima := Vector3.UP
	var tras := Vector3(-1, 0, 0)
	var baixo := Vector3.DOWN
	var fr := Vector3(1, 0, 0)
	# D-289: cabelo de anime de verdade: muitas mechas finas e achatadas que
	# saem do redemoinho e caem com a gravidade, franja por cima dos olhos e
	# pontas afiadas (o Lucas achou os cabelos feios: pareciam um capacete).
	# zonas: [quantas, azimute de, até, elevação de, até, comprimento de, até,
	# raio da base de, até, jeito, achatar]
	var zonas: Array = []
	match estilo:
		"espetado":
			# D-354: espetado de anime com volume (o Lucas: "cabelo com mais
			# volume"): pontas grossas e compridas subindo e abrindo para trás
			zonas = [[20, -180, 180, 44, 88, 15.0, 23.0, 5.0, 6.8, "subir", 0.5],
				[14, 65, 295, 2, 46, 12.0, 17.0, 4.3, 5.4, "lado", 0.45],
				[9, -52, 52, 30, 46, 11.0, 15.0, 3.4, 4.4, "franja", 0.36]]
		"repicado":
			zonas = [[16, -180, 180, 46, 86, 9.0, 13.0, 3.9, 4.9, "cair", 0.38],
				[16, 60, 300, 0, 46, 11.0, 15.0, 3.6, 4.5, "cair", 0.36],
				[11, -56, 56, 30, 47, 11.0, 15.0, 3.0, 3.9, "franja", 0.32]]
		"platinado":
			zonas = [[16, -180, 180, 46, 86, 9.0, 13.0, 3.9, 4.9, "cair", 0.38],
				[16, 60, 300, 0, 46, 12.0, 16.0, 3.6, 4.5, "cair", 0.36],
				[12, -58, 30, 30, 48, 12.0, 17.0, 3.0, 4.0, "franja", 0.32]]
		"samurai":
			zonas = [[12, -180, 180, 46, 86, 8.0, 12.0, 3.9, 4.9, "cair", 0.38],
				[14, 60, 300, 0, 44, 11.0, 15.0, 3.6, 4.5, "cair", 0.36],
				[11, -56, 56, 30, 46, 11.0, 15.0, 3.0, 3.9, "franja", 0.32]]
		"topete":
			zonas = [[7, -32, 32, 44, 60, 8.0, 10.0, 4.4, 5.2, "topete", 0.45],
				[14, -180, 180, 55, 86, 5.0, 7.0, 3.9, 4.7, "subir", 0.45],
				[12, 70, 290, 5, 40, 5.0, 7.0, 3.4, 4.2, "cair", 0.4]]
		"liso":
			zonas = [[10, -48, 48, 34, 46, 8.0, 11.0, 3.0, 3.8, "franja", 0.3],
				[12, -180, 180, 50, 86, 9.0, 12.0, 3.9, 4.7, "cair", 0.32],
				[20, 62, 298, 0, 38, 26.0, 34.0, 3.9, 4.9, "cair", 0.28]]
		"rabo":
			zonas = [[9, -48, 48, 34, 46, 7.0, 10.0, 3.0, 3.8, "franja", 0.3],
				[10, -180, 180, 50, 86, 7.0, 10.0, 3.9, 4.7, "cair", 0.34],
				[10, 70, 290, 5, 40, 8.0, 11.0, 3.4, 4.2, "cair", 0.32]]
		"chanel":
			zonas = [[10, -48, 48, 34, 46, 7.0, 9.0, 3.0, 3.8, "franja", 0.3],
				[10, -180, 180, 50, 86, 8.0, 11.0, 3.9, 4.7, "cair", 0.32],
				[18, 60, 300, 0, 38, 12.0, 14.0, 3.9, 4.7, "cair", 0.28]]
		"coque":
			zonas = [[9, -48, 48, 34, 46, 6.0, 9.0, 3.0, 3.8, "franja", 0.3],
				[10, -180, 180, 45, 86, 6.0, 9.0, 3.9, 4.7, "cair", 0.34],
				[10, 70, 290, 5, 40, 7.0, 10.0, 3.4, 4.2, "cair", 0.32]]
	# D-354: mais volume em todos (mechas mais compridas e mais grossas na
	# base; a casca um pouco mais alta). O boné aperta, como antes.
	var vol_comp := 1.0 if com_bone or estilo == "espetado" else 1.22
	var vol_base := 1.0 if com_bone or estilo == "espetado" else 1.15
	if not com_bone:
		grosso += 0.35
	for z in zonas:
		var vc := 1.0 if String(z[9]) == "franja" else vol_comp   # a franja não tampa os olhos
		z[5] = float(z[5]) * vc
		z[6] = float(z[6]) * vc
		z[7] = float(z[7]) * vol_base
		z[8] = float(z[8]) * vol_base
		for i in int(z[0]):
			var az := rng.randf_range(float(z[1]), float(z[2]))
			var el := rng.randf_range(float(z[3]), float(z[4]))
			mechas.append([az, el, rng.randf_range(float(z[5]), float(z[6])), rng.randf_range(float(z[7]), float(z[8])),
				String(z[9]), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.14, float(z[10])])
	match estilo:
		"crespo":
			pass
		"samurai":
			# o rabo alto atrás, em arco
			for i in 7:
				var za2 := rng.randf_range(-0.35, 0.35)
				mechas.append([180.0 + rng.randf_range(-10.0, 10.0), rng.randf_range(46.0, 56.0), rng.randf_range(16.0, 23.0), rng.randf_range(2.6, 3.4),
					cima * 0.8 + tras * 0.6 + Vector3(0, 0, za2), tras * 0.5 + baixo * 0.9, 0.45])
		"rabo":
			for i in 6:
				var za := rng.randf_range(-0.25, 0.25)
				mechas.append([180.0 + rng.randf_range(-12.0, 12.0), rng.randf_range(18.0, 30.0), rng.randf_range(22.0, 28.0), rng.randf_range(2.6, 3.4), tras * 0.6 + baixo + Vector3(0, 0, za), tras * -0.35, 0.5])
			for sz in [-1.0, 1.0]:
				mechas.append([62.0 * sz, 25.0, 13.0, 2.4, baixo + fr * 0.15, Vector3.ZERO, 0.4])
		"cacheado":
			for i in 16:
				var az7 := rng.randf_range(70.0, 290.0)
				mechas.append([az7, rng.randf_range(-10.0, 30.0), rng.randf_range(10.0, 15.0), rng.randf_range(4.2, 5.2), "nb", tras * 0.1, 0.8])
			for i in 5:
				mechas.append([-30.0 + 15.0 * i, 42.0, 5.0, 3.2, fr * 0.4 + baixo, Vector3.ZERO, 0.7])
		"coque", "chanel", "liso":
			for sz in [-1.0, 1.0]:
				mechas.append([66.0 * sz, 24.0, 14.0 if estilo != "liso" else 24.0, 2.4, baixo + fr * 0.12, Vector3.ZERO, 0.35])
	var redemoinho := _cabeca_pos(Vector3(-0.35, 0.94, 0.0).normalized(), med)
	for m in mechas:
		var az := deg_to_rad(float(m[0]))
		var el := deg_to_rad(float(m[1]))
		var p := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
		if com_bone and p.y > 0.22:
			continue
		var nn := _cabeca_normal(p, med)
		var pos_c := _cabeca_pos(p, med)
		var base := cc + pos_c + nn * (grosso * 0.3) * u
		var dir: Vector3 = nn
		var curva: Vector3 = m[5]
		# D-289: o fluxo: do redemoinho (atrás, em cima) para fora, pela cabeça
		var fl := pos_c - redemoinho
		fl = (fl - nn * fl.dot(nn))
		fl = fl.normalized() if fl.length() > 0.01 else tras
		if m[4] is Vector3:
			dir = m[4]
		else:
			var jeito := String(m[4])
			var mexe: Vector3 = m[5]
			match jeito:
				"nb":
					dir = nn * 0.45 + Vector3.DOWN
				"subir":
					dir = nn * 0.6 + cima * (0.85 if estilo == "espetado" else 0.6) + tras * 0.3 + fl * 0.35 + mexe
					curva = tras * 0.4 + baixo * 0.12
				"lado":
					dir = nn * 0.55 + fl * 0.65 + cima * 0.1 + mexe
					curva = baixo * 0.3 + tras * 0.15
				"cair":
					dir = fl * 0.55 + nn * 0.28 + baixo * 0.65 + mexe
					curva = baixo * 0.45 + nn * 0.1
				"franja":
					# cai na testa e por cima dos olhos, abrindo para os lados
					dir = fr * 0.36 + baixo + fl * 0.25 + mexe * 0.6
					curva = fr * 0.12 + nn * 0.04
				"topete":
					dir = cima * 0.8 + fr * 0.5 + mexe
					curva = tras * 0.5
				_:
					dir = nn
		dir = dir.normalized()
		_mecha(c, osso, base, dir, nn, float(m[2]) * u, float(m[3]) * u, curva * float(m[2]) * u, float(m[6]))
	# coque: uma bola atrás, em cima
	if estilo == "coque" and not com_bone:
		var pc := Vector3(cos(deg_to_rad(55.0)) * -1.0, sin(deg_to_rad(55.0)), 0.0).normalized()
		var bc := cc + _cabeca_pos(pc, med) + _cabeca_normal(pc, med) * 3.6 * u
		c.grade(14, 10, func(uu: float, vv: float) -> Vector3:
				var d := _esfera(uu, vv)
				return bc + Vector3(d.x * 5.0, d.y * 4.6, d.z * 5.4) * u,
			func(_uu: float, _vv: float) -> Vector3: return bc,
			func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(0, 0), [osso], [1.0]])
	return [c.malha(), c.skin(esq)]


## uma mecha: lâmina cônica achatada da base até a ponta, curvando
static func _mecha(c: Construtor, osso: int, base: Vector3, dir: Vector3, normal: Vector3, comp: float, rb: float, curva: Vector3, achatar: float) -> void:
	var a1 := dir.cross(normal)
	if a1.length_squared() < 1e-6:
		a1 = dir.cross(Vector3.RIGHT)
	a1 = a1.normalized()
	var a2 := dir.cross(a1).normalized()
	var eixo := func(t: float) -> Vector3: return base - dir * rb * 0.4 + dir * comp * t + curva * t * t
	c.grade(5, 5, func(uu: float, vv: float) -> Vector3:
			var r := rb * pow(1.0 - vv, 1.15)   # D-289: ponta afiada
			var th := uu * TAU
			return (eixo.call(vv) as Vector3) + a1 * (cos(th) * r) + a2 * (sin(th) * r * achatar),
		func(_uu: float, vv: float) -> Vector3: return eixo.call(minf(vv, 0.98)),
		func(uu: float, vv: float, _p: Vector3) -> Array: return [Vector2(uu, vv), Vector2(0, 0), [osso], [1.0]])


# ---------------------------------------------------------------------------
# Materiais e montagem no boneco
# ---------------------------------------------------------------------------

static var _contornos := {}


static func contorno(cor: Color) -> ShaderMaterial:
	var k := cor.to_html()
	if _contornos.has(k):
		return _contornos[k]
	var m := ShaderMaterial.new()
	m.shader = SH_CONTORNO
	m.set_shader_parameter("cor", cor)
	_contornos[k] = m
	return m


static func cor_do_contorno_cabelo(cor: Color) -> Color:
	return Color(cor.r * 0.3, cor.g * 0.26, cor.b * 0.28).lerp(COR_TRACO, 0.35)


## Troca as malhas do modelo Rocketbox pelas do anime. Devolve o estado do
## boneco (materiais e nós) para a Pessoa trocar roupa, pele e boné.
static func montar(modelo: Node3D, esq: Skeleton3D, nome: String, tom: Color) -> Dictionary:
	var d := dados(nome, esq)
	var pr := preset(nome)
	for no in modelo.find_children("*", "MeshInstance3D", true, false):
		var mi0 := no as MeshInstance3D
		if mi0.name.begins_with("bone_cap"):
			continue
		mi0.get_parent().remove_child(mi0)
		mi0.queue_free()
	var mat_corpo := ShaderMaterial.new()
	mat_corpo.shader = SH_CORPO
	mat_corpo.resource_name = "anime_corpo"
	mat_corpo.next_pass = contorno(COR_TRACO)
	var mat_rosto := ShaderMaterial.new()
	mat_rosto.shader = SH_ROSTO
	mat_rosto.resource_name = "anime_head"
	mat_rosto.next_pass = contorno(COR_TRACO)
	mat_rosto.set_shader_parameter("sombra_min", 0.4)
	mat_rosto.set_shader_parameter("recebe_sombra", 0.4)
	var cor_cab: Color = pr["cor_cabelo"]
	mat_rosto.set_shader_parameter("cor_olho", pr["olho"])
	mat_rosto.set_shader_parameter("cor_sobrancelha", cor_cab.darkened(0.25) if cor_cab.get_luminance() < 0.5 else cor_cab.darkened(0.55))
	mat_rosto.set_shader_parameter("menina", 1.0 if bool(d["menina"]) else 0.0)
	mat_rosto.set_shader_parameter("bravo", 0.3 if bool(d["menina"]) else 2.0)
	mat_rosto.set_shader_parameter("serio", 0.45 if bool(d["menina"]) else 1.0)   # D-289
	mat_rosto.set_shader_parameter("semente", float(absi(hash(nome)) % 1000) / 1000.0)
	var mat_cabelo := ShaderMaterial.new()
	mat_cabelo.shader = SH_CABELO
	mat_cabelo.resource_name = "anime_hair"
	mat_cabelo.set_shader_parameter("cor", cor_cab)
	mat_cabelo.set_shader_parameter("brilho_borda", 0.35)
	mat_cabelo.next_pass = contorno(cor_do_contorno_cabelo(cor_cab))
	var corpo := _instancia(esq, d["corpo"], d["skin_corpo"], mat_corpo, "anime_corpo")
	var cabeca := _instancia(esq, d["cabeca"], d["skin_cabeca"], mat_rosto, "anime_cabeca")
	var cabelo := _instancia(esq, d["cabelo"], d["skin_cabelo"], mat_cabelo, "anime_cabelo")
	var e := {"corpo": corpo, "cabeca": cabeca, "cabelo": cabelo, "mat_corpo": mat_corpo, "mat_rosto": mat_rosto,
		"mat_cabelo": mat_cabelo, "dados": d, "nome": nome, "com_bone": false,
		"tipo": tipo_de_roupa(int(pr.get("sobretudo", 0)))}
	pele(e, tom)
	roupa_do_dia(e)
	return e


static func _instancia(esq: Skeleton3D, m: Mesh, s: Skin, mat: Material, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	mi.skin = s
	mi.material_override = mat
	esq.add_child(mi)
	mi.skeleton = mi.get_path_to(esq)
	return mi


static func pele(e: Dictionary, cor: Color) -> void:
	(e["mat_corpo"] as ShaderMaterial).set_shader_parameter("pele", cor)
	(e["mat_rosto"] as ShaderMaterial).set_shader_parameter("pele", cor)


## D-287: os sobretudos (o Lucas: "personagens fortes, com aquelas roupas
## de anime bonitas"; escolheu o sobretudo longo e só roupa de anime).
## [nome, casaco, enfeite, forro, camisa de baixo, calça, bota, luva (alfa 0: sem)]
const SOBRETUDOS := [
	["Noite Rubra", Color(0.07, 0.07, 0.09), Color(0.85, 0.1, 0.14), Color(0.62, 0.05, 0.1), Color(0.18, 0.18, 0.2), Color(0.08, 0.08, 0.1), Color(0.24, 0.14, 0.09), Color(0.08, 0.08, 0.1, 1.0)],
	["Neve Dourada", Color(0.93, 0.93, 0.9), Color(0.95, 0.72, 0.18), Color(0.1, 0.16, 0.38), Color(0.08, 0.08, 0.1), Color(0.1, 0.15, 0.32), Color(0.35, 0.22, 0.12), Color(0, 0, 0, 0)],
	["Oceano", Color(0.08, 0.16, 0.4), Color(1.0, 0.55, 0.12), Color(1.0, 0.5, 0.1), Color(0.93, 0.93, 0.9), Color(0.25, 0.27, 0.3), Color(0.08, 0.08, 0.1), Color(0, 0, 0, 0)],
	["Brasa", Color(0.62, 0.06, 0.08), Color(0.06, 0.06, 0.07), Color(0.06, 0.06, 0.07), Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08), Color(0.62, 0.06, 0.08, 1.0)],
	["Mata", Color(0.08, 0.34, 0.18), Color(1.0, 0.8, 0.15), Color(1.0, 0.8, 0.15), Color(0.93, 0.93, 0.9), Color(0.55, 0.48, 0.34), Color(0.3, 0.19, 0.1), Color(0, 0, 0, 0)],
	["Tempestade", Color(0.2, 0.22, 0.26), Color(0.2, 0.85, 0.95), Color(0.15, 0.6, 0.75), Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08), Color(0.35, 0.36, 0.4), Color(0.07, 0.07, 0.08, 1.0)],
	["Ametista", Color(0.36, 0.14, 0.5), Color(0.85, 0.86, 0.9), Color(0.08, 0.06, 0.1), Color(0.93, 0.93, 0.9), Color(0.08, 0.08, 0.1), Color(0.08, 0.08, 0.1), Color(0, 0, 0, 0)],
	["Areia", Color(0.78, 0.68, 0.5), Color(0.38, 0.22, 0.12), Color(0.7, 0.12, 0.12), Color(0.07, 0.07, 0.08), Color(0.35, 0.24, 0.15), Color(0.22, 0.13, 0.08), Color(0.38, 0.22, 0.12, 1.0)],
	["Céu", Color(0.45, 0.7, 0.95), Color(0.97, 0.97, 0.97), Color(0.97, 0.97, 0.97), Color(0.08, 0.12, 0.3), Color(0.08, 0.12, 0.3), Color(0.92, 0.92, 0.9), Color(0, 0, 0, 0)],
	["Pipa", Color(0.95, 0.42, 0.1), Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08), Color(0.2, 0.2, 0.22), Color(0.07, 0.07, 0.08), Color(0, 0, 0, 0)],
	["Rosa Choque", Color(0.85, 0.2, 0.5), Color(0.07, 0.07, 0.08), Color(0.97, 0.97, 0.97), Color(0.97, 0.97, 0.97), Color(0.08, 0.08, 0.1), Color(0.97, 0.97, 0.97), Color(0, 0, 0, 0)],
	["Verde e Amarelo", Color(0.0, 0.45, 0.22), Color(1.0, 0.84, 0.05), Color(0.06, 0.22, 0.62), Color(0.97, 0.97, 0.97), Color(0.06, 0.22, 0.62), Color(0.97, 0.97, 0.97), Color(0, 0, 0, 0)],
]


## D-288: os samurais. [nome, quimono, estampa, desenho da estampa (1
## ziguezague, 2 losangos de pipa, 3 ondas, 4 listras, 5 pinceladas), gola,
## faixa (obi), hakama, faixas do braço, meia]
const SAMURAIS := [
	["Ronin do Sol", Color(0.42, 0.52, 0.62), Color(0.85, 0.16, 0.2), 1, Color(0.1, 0.08, 0.14), Color(0.8, 0.12, 0.16), Color(0.14, 0.11, 0.22), Color(0.45, 0.25, 0.5), Color(0.92, 0.9, 0.85)],
	["Lua Negra", Color(0.08, 0.07, 0.09), Color(0.9, 0.9, 0.88), 3, Color(0.85, 0.85, 0.82), Color(0.78, 0.66, 0.42), Color(0.1, 0.09, 0.1), Color(0.86, 0.84, 0.78), Color(0.9, 0.9, 0.86)],
	["Pipa no Céu", Color(0.25, 0.55, 0.9), Color(1.0, 0.85, 0.15), 2, Color(0.08, 0.12, 0.3), Color(1.0, 0.85, 0.15), Color(0.08, 0.12, 0.3), Color(0.95, 0.95, 0.92), Color(0.95, 0.95, 0.92)],
	["Brasa Viva", Color(0.62, 0.08, 0.1), Color(0.07, 0.06, 0.07), 1, Color(0.07, 0.06, 0.07), Color(0.07, 0.06, 0.07), Color(0.18, 0.06, 0.07), Color(0.7, 0.12, 0.14), Color(0.92, 0.9, 0.86)],
	["Tinta", Color(0.93, 0.92, 0.88), Color(0.08, 0.08, 0.1), 5, Color(0.08, 0.08, 0.1), Color(0.75, 0.1, 0.12), Color(0.1, 0.1, 0.12), Color(0.08, 0.08, 0.1), Color(0.92, 0.92, 0.9)],
	["Bambuzal", Color(0.12, 0.38, 0.2), Color(0.85, 0.78, 0.35), 4, Color(0.85, 0.78, 0.35), Color(0.3, 0.18, 0.1), Color(0.2, 0.2, 0.18), Color(0.85, 0.78, 0.35), Color(0.9, 0.88, 0.8)],
	["Maré", Color(0.08, 0.14, 0.32), Color(0.85, 0.92, 1.0), 3, Color(0.85, 0.92, 1.0), Color(0.55, 0.58, 0.62), Color(0.4, 0.42, 0.46), Color(0.85, 0.92, 1.0), Color(0.92, 0.92, 0.9)],
	["Ipê", Color(0.95, 0.75, 0.15), Color(0.48, 0.18, 0.4), 2, Color(0.48, 0.18, 0.4), Color(0.48, 0.18, 0.4), Color(0.12, 0.1, 0.14), Color(0.48, 0.18, 0.4), Color(0.92, 0.9, 0.86)],
]


## D-294: o efeito de cada sobretudo (o Lucas: "mais detalhes, com efeitos,
## saindo fogo, faíscas"): fogo, faíscas douradas, raios, folhas ou pétalas.
const EFEITOS_SOBRETUDO := ["fogo", "ouro", "raio", "fogo", "folhas", "raio", "rosa", "ouro", "raio", "fogo", "rosa", "ouro"]
const COR_EFEITO := {"fogo": Color(1.0, 0.45, 0.08), "ouro": Color(1.0, 0.82, 0.25), "raio": Color(0.35, 0.8, 1.0),
	"folhas": Color(0.45, 1.0, 0.4), "rosa": Color(1.0, 0.45, 0.8)}
## D-294: as jaquetas de time com calça cargo (o Lucas escolheu nas fotos).
## [nome, a corpo, b mangas, c calça, d punhos e gola, e escudo, camisa, tênis, sola]
const JAQUETAS := [
	["Azul Royal", Color(0.08, 0.14, 0.36), Color(0.95, 0.93, 0.88), Color(0.3, 0.32, 0.25), Color(0.95, 0.93, 0.88), Color(0.08, 0.14, 0.36), Color(0.1, 0.1, 0.12), Color(0.95, 0.95, 0.95), Color(0.1, 0.1, 0.12)],
	["Rubro e Preto", Color(0.6, 0.06, 0.1), Color(0.08, 0.08, 0.1), Color(0.12, 0.12, 0.14), Color(0.98, 0.8, 0.2), Color(0.6, 0.06, 0.1), Color(0.97, 0.97, 0.97), Color(0.08, 0.08, 0.1), Color(0.97, 0.97, 0.97)],
	["Verde Bandeira", Color(0.06, 0.36, 0.22), Color(0.95, 0.93, 0.88), Color(0.25, 0.3, 0.45), Color(1.0, 0.82, 0.1), Color(0.06, 0.36, 0.22), Color(0.97, 0.97, 0.97), Color(0.97, 0.97, 0.97), Color(0.06, 0.36, 0.22)],
	["Preto e Ouro", Color(0.07, 0.07, 0.09), Color(0.07, 0.07, 0.09), Color(0.2, 0.2, 0.22), Color(0.95, 0.75, 0.25), Color(0.95, 0.75, 0.25), Color(0.95, 0.75, 0.25), Color(0.07, 0.07, 0.09), Color(0.95, 0.75, 0.25)],
	["Roxo Neon", Color(0.38, 0.14, 0.6), Color(0.1, 0.1, 0.12), Color(0.15, 0.15, 0.18), Color(0.3, 0.95, 0.85), Color(0.38, 0.14, 0.6), Color(0.1, 0.1, 0.12), Color(0.3, 0.95, 0.85), Color(0.1, 0.1, 0.12)],
	["Laranja Pipa", Color(0.95, 0.45, 0.1), Color(0.97, 0.97, 0.95), Color(0.3, 0.32, 0.25), Color(0.08, 0.08, 0.1), Color(0.95, 0.45, 0.1), Color(0.08, 0.08, 0.1), Color(0.97, 0.97, 0.95), Color(0.95, 0.45, 0.1)],
	["Céu e Branco", Color(0.4, 0.68, 0.95), Color(0.97, 0.97, 0.97), Color(0.2, 0.22, 0.3), Color(0.08, 0.14, 0.36), Color(0.4, 0.68, 0.95), Color(0.97, 0.97, 0.97), Color(0.97, 0.97, 0.97), Color(0.4, 0.68, 0.95)],
	["Vinho", Color(0.4, 0.06, 0.12), Color(0.85, 0.8, 0.7), Color(0.35, 0.28, 0.2), Color(0.85, 0.8, 0.7), Color(0.4, 0.06, 0.12), Color(0.85, 0.8, 0.7), Color(0.35, 0.22, 0.14), Color(0.85, 0.8, 0.7)],
]


static func n_visuais() -> int:
	return SOBRETUDOS.size() + JAQUETAS.size()


## [nome, cor 1, cor 2] da roupa número i (os sobretudos e depois as jaquetas)
static func visual(i: int) -> Array:
	var k := posmod(i, n_visuais())
	if k < SOBRETUDOS.size():
		return [SOBRETUDOS[k][0], SOBRETUDOS[k][1], SOBRETUDOS[k][2]]
	var t: Array = JAQUETAS[k - SOBRETUDOS.size()]
	return [t[0], t[1], t[2]]


static func tipo_de_roupa(i: int) -> String:
	return "sobretudo" if posmod(i, n_visuais()) < SOBRETUDOS.size() else "jaqueta"


## o efeito da roupa número i ("" sem efeito: as jaquetas)
static func efeito_de(i: int) -> String:
	var k := posmod(i, n_visuais())
	return String(EFEITOS_SOBRETUDO[k]) if k < SOBRETUDOS.size() else ""


static func nome_sobretudo(i: int) -> String:
	return String(visual(i)[0])


## troca a malha do corpo para o tipo de roupa (sobretudo ou samurai)
static func _malha_do_tipo(e: Dictionary, tipo: String) -> void:
	if String(e.get("tipo", "")) == tipo:
		return
	var mi := e["corpo"] as MeshInstance3D
	var esq := mi.get_parent() as Skeleton3D
	var cr := corpo_roupa(String(e["nome"]), esq, tipo)
	mi.mesh = cr[0]
	mi.skin = cr[1]
	e["tipo"] = tipo


## D-288: veste a roupa número i (sobretudo ou samurai)
static func vestir_visual(e: Dictionary, i: int) -> void:
	var k := posmod(i, n_visuais())
	if k < SOBRETUDOS.size():
		vestir_sobretudo(e, k)
	else:
		var j: Array = JAQUETAS[k - SOBRETUDOS.size()]
		vestir_estilo(e, "jaqueta", {"a": j[1], "b": j[2], "c": j[3], "d": j[4], "e": j[5], "camisa": j[6], "sapato": j[7], "sola": j[8]})
		(e["mat_corpo"] as ShaderMaterial).set_shader_parameter("brilho_enfeite", 0.0)
	e["visual"] = k
	e["efeito"] = efeito_de(k)


## D-293: as roupas novas para o Lucas escolher (moletom, jaqueta, colegial,
## ninja). cores: a (corpo), b (mangas), c (calça), d (punhos/golas), e
## (estampa/botões), sapato, sola, camisa (a de baixo).
static func vestir_estilo(e: Dictionary, tipo: String, cores: Dictionary) -> void:
	_malha_do_tipo(e, tipo)
	var m := e["mat_corpo"] as ShaderMaterial
	var menina := bool((e["dados"] as Dictionary).get("menina", false))
	m.set_shader_parameter("modelo_roupa", ESTILOS_NOVOS.find(tipo) + 1)
	for k in ["a", "b", "c", "d", "e"]:
		m.set_shader_parameter("cor_" + k, cores.get(k, Color(0.12, 0.12, 0.16)))
	m.set_shader_parameter("forro", (cores.get("a", Color.BLACK) as Color).darkened(0.4))
	m.set_shader_parameter("barra_s", -0.13 if tipo == "colegial" else (-0.04 if tipo == "jaqueta" else -0.06))
	m.set_shader_parameter("camisa", cores.get("camisa", Color(0.95, 0.95, 0.93)))
	m.set_shader_parameter("estilo", 0)
	m.set_shader_parameter("bermuda", cores.get("c", Color.BLACK))
	m.set_shader_parameter("perna", 2.2)
	m.set_shader_parameter("manga", 2.2 if tipo != "ninja" else 0.0)
	m.set_shader_parameter("bota", 9.0)
	m.set_shader_parameter("gola_alta", 0.0)
	m.set_shader_parameter("peito_nu", 0.0)
	m.set_shader_parameter("musculos", 0.0 if menina else 1.0)
	m.set_shader_parameter("luva", Color(0, 0, 0, 0))
	m.set_shader_parameter("faixa_braco", 1.0 if tipo == "ninja" else 0.0)
	m.set_shader_parameter("enfaixe", cores.get("d", Color.WHITE))
	if tipo == "ninja":
		m.set_shader_parameter("chinelo", 1.0)
		m.set_shader_parameter("meia", cores.get("c", Color.BLACK))
		m.set_shader_parameter("calcado", Color(0.55, 0.42, 0.25))
	else:
		m.set_shader_parameter("chinelo", 0.0)
		m.set_shader_parameter("meia", Color(0, 0, 0, 0))
		m.set_shader_parameter("calcado", cores.get("sapato", Color(0.95, 0.95, 0.95)))
		m.set_shader_parameter("sola", cores.get("sola", Color(0.15, 0.15, 0.17)))
	# o ninja de capuz e máscara: sem o cabelo
	(e["cabelo"] as MeshInstance3D).visible = tipo != "ninja"
	(e["mat_rosto"] as ShaderMaterial).set_shader_parameter("mascara", 1.0 if tipo == "ninja" else 0.0)
	(e["mat_rosto"] as ShaderMaterial).set_shader_parameter("cor_mascara", cores.get("a", Color.BLACK))


static func _sem_roupa_nova(e: Dictionary) -> void:
	(e["mat_corpo"] as ShaderMaterial).set_shader_parameter("modelo_roupa", 0)
	(e["cabelo"] as MeshInstance3D).visible = true
	(e["mat_rosto"] as ShaderMaterial).set_shader_parameter("mascara", 0.0)

static func vestir_samurai(e: Dictionary, i: int) -> void:
	_malha_do_tipo(e, "samurai")
	_sem_roupa_nova(e)
	var t: Array = SAMURAIS[posmod(i, SAMURAIS.size())]
	var m := e["mat_corpo"] as ShaderMaterial
	m.set_shader_parameter("quimono", t[1])
	m.set_shader_parameter("estampa", t[2])
	m.set_shader_parameter("padrao", int(t[3]))
	m.set_shader_parameter("detalhe", t[4])
	m.set_shader_parameter("obi", t[5])
	m.set_shader_parameter("hakama", t[6])
	m.set_shader_parameter("enfaixe", t[7])
	m.set_shader_parameter("forro", (t[1] as Color).darkened(0.35))
	m.set_shader_parameter("estilo", 0)
	m.set_shader_parameter("camisa", t[1])
	m.set_shader_parameter("bermuda", t[6])
	m.set_shader_parameter("calcado", Color(0.32, 0.22, 0.14))
	m.set_shader_parameter("meia", Color(t[8].r, t[8].g, t[8].b, 1.0))
	m.set_shader_parameter("luva", Color(0, 0, 0, 0))
	m.set_shader_parameter("manga", 0.0)
	m.set_shader_parameter("perna", 2.2)
	m.set_shader_parameter("bota", 9.0)
	m.set_shader_parameter("chinelo", 1.0)
	m.set_shader_parameter("gola_alta", 0.0)
	# as pipeiras com uma faixa branca por baixo do quimono
	var menina := bool((e["dados"] as Dictionary).get("menina", false))
	m.set_shader_parameter("peito_nu", 0.0 if menina else 1.0)
	m.set_shader_parameter("musculos", 0.0 if menina else 1.0)   # D-289
	if menina:
		m.set_shader_parameter("camisa", Color(0.93, 0.91, 0.86))
	m.set_shader_parameter("faixa_braco", 1.0)


## o sobretudo do dia a dia de cada boneco
static func roupa_do_dia(e: Dictionary) -> void:
	vestir_visual(e, int(preset(String(e["nome"])).get("sobretudo", 0)))


## D-287: veste o sobretudo i (camisa de baixo de gola alta, calça, cinto, botas)
static func vestir_sobretudo(e: Dictionary, i: int) -> void:
	_malha_do_tipo(e, "sobretudo")
	_sem_roupa_nova(e)
	var t: Array = SOBRETUDOS[posmod(i, SOBRETUDOS.size())]
	var m := e["mat_corpo"] as ShaderMaterial
	m.set_shader_parameter("casaco", t[1])
	m.set_shader_parameter("detalhe", t[2])
	m.set_shader_parameter("forro", t[3])
	m.set_shader_parameter("estilo", 0)
	m.set_shader_parameter("camisa", t[4])
	m.set_shader_parameter("bermuda", t[5])
	m.set_shader_parameter("calcado", t[6])
	m.set_shader_parameter("sola", (t[6] as Color).darkened(0.5))
	var luva: Color = t[7]
	m.set_shader_parameter("luva", luva)
	m.set_shader_parameter("manga", 0.0)
	m.set_shader_parameter("perna", 2.2)
	m.set_shader_parameter("bota", 1.55)
	m.set_shader_parameter("chinelo", 0.0)
	m.set_shader_parameter("faixas", 0.0)
	m.set_shader_parameter("ziper", 0.0)
	m.set_shader_parameter("regata", 0.0)
	m.set_shader_parameter("gola_alta", 1.0)
	m.set_shader_parameter("cinto", Color(0.12, 0.08, 0.06))
	m.set_shader_parameter("meia", Color(0, 0, 0, 0))
	m.set_shader_parameter("peito_nu", 0.0)
	m.set_shader_parameter("musculos", 0.0 if bool((e["dados"] as Dictionary).get("menina", false)) else 1.0)
	m.set_shader_parameter("faixa_braco", 0.0)
	m.set_shader_parameter("brilho_enfeite", 0.9)   # D-294: o enfeite brilha, pulsando
	e["sobretudo"] = posmod(i, SOBRETUDOS.size())


## compatível com a camisa de time (D-224): no anime, o número vira o sobretudo
static func vestir_time(e: Dictionary, i: int) -> void:
	vestir_visual(e, i)


## com boné: o cabelo apertado (sem as mechas de cima)
static func usar_bone(e: Dictionary, com: bool) -> void:
	if bool(e.get("com_bone", false)) == com:
		return
	e["com_bone"] = com
	var d: Dictionary = e["dados"]
	var mi := e["cabelo"] as MeshInstance3D
	mi.mesh = d["cabelo_bone"] if com else d["cabelo"]
	mi.skin = d["skin_cabelo_bone"] if com else d["skin_cabelo"]


static var _mats_bone := {}


## o boné na luz de desenho, com contorno
static func material_bone(cor: Color) -> ShaderMaterial:
	var k := cor.to_html()
	if _mats_bone.has(k):
		return _mats_bone[k]
	var m := ShaderMaterial.new()
	m.shader = SH_CABELO
	m.resource_name = "anime_bone"
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("usar_cor_vertice", true)
	m.set_shader_parameter("brilho_borda", 0.0)
	m.next_pass = contorno(COR_TRACO)
	_mats_bone[k] = m
	return m


# ---------------------------------------------------------------------------
# D-294: a aura do sobretudo (fogo subindo dos pés, faíscas, raios, folhas ou
# pétalas em volta). Partículas de CPU (funcionam no iPhone), poucas, só no
# seu pipeiro e fora da primeira pessoa.
# ---------------------------------------------------------------------------

static var _mats_aura := {}


## D-299: o material das partículas: chama (forma 0) ou brilho (forma 1),
## feitos no shader (sem textura). Antes um degradê redondo num quadrado, que
## no iPhone aparecia como quadradinhos.
static func _mat_aura(_suave: bool) -> Material:
	return _mat_fogo(1)


static func _mat_fogo(forma: int) -> Material:
	var k := "fogo%d" % forma
	if _mats_aura.has(k):
		return _mats_aura[k]
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/world/shaders/fogo.gdshader")
	m.set_shader_parameter("forma", forma)
	_mats_aura[k] = m
	return m


static func aura(efeito: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Aura"
	var cor: Color = COR_EFEITO.get(efeito, Color(1, 0.6, 0.2))
	if efeito == "fogo":
		# chamas subindo de um anel em volta dos pés
		var p := CPUParticles3D.new()
		p.name = "Chamas"
		p.amount = 28
		p.lifetime = 0.75
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.36
		p.emission_ring_inner_radius = 0.16
		p.emission_ring_height = 0.05
		p.position = Vector3(0, 0.26, 0)
		p.direction = Vector3.UP
		p.spread = 8.0
		p.initial_velocity_min = 0.35
		p.initial_velocity_max = 0.75
		p.gravity = Vector3(0, 0.9, 0)
		p.anim_offset_max = 1.0   # D-299: semente de cada chama (o shader lê)
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.15
		var curva := Curve.new()
		curva.add_point(Vector2(0, 0.55))
		curva.add_point(Vector2(0.35, 1.0))
		curva.add_point(Vector2(1, 0.35))
		p.scale_amount_curve = curva
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.9, 0.7, 1.0))
		g.set_color(1, Color(1.0, 0.6, 0.4, 1.0))
		p.color_ramp = g
		var q := QuadMesh.new()
		q.size = Vector2(0.34, 0.56)
		q.material = _mat_fogo(0)
		p.mesh = q
		raiz.add_child(p)
	# faíscas (em todos os efeitos): pontinhos que sobem rodando em volta
	var f := CPUParticles3D.new()
	f.name = "Faiscas"
	f.amount = 22 if efeito == "fogo" else 30
	f.lifetime = 1.6
	f.local_coords = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.55
	f.position = Vector3(0, 0.9, 0)
	f.direction = Vector3.UP
	f.spread = 30.0
	f.initial_velocity_min = 0.15
	f.initial_velocity_max = 0.5
	f.gravity = Vector3(0, 0.25 if efeito != "folhas" and efeito != "rosa" else -0.15, 0)
	f.orbit_velocity_min = 0.08
	f.orbit_velocity_max = 0.2
	f.angular_velocity_min = -180.0
	f.angular_velocity_max = 180.0
	f.scale_amount_min = 0.5
	f.scale_amount_max = 1.0
	var g2 := Gradient.new()
	g2.set_color(0, Color(cor.r, cor.g, cor.b, 0.0))
	g2.add_point(0.15, Color(minf(cor.r * 1.3, 1.0), minf(cor.g * 1.3, 1.0), minf(cor.b * 1.3, 1.0), 1.0))
	g2.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	f.color_ramp = g2
	var q2 := QuadMesh.new()
	var tam := 0.05 if efeito != "folhas" and efeito != "rosa" else 0.07
	q2.size = Vector2(tam, tam * (1.0 if efeito != "raio" else 2.4))
	q2.material = _mat_aura(false)
	f.mesh = q2
	raiz.add_child(f)
	# D-297: aura mais forte: riscos de energia subindo em volta do corpo
	# (como o "carregar o poder" dos animes)
	var r3 := CPUParticles3D.new()
	r3.name = "Riscos"
	r3.amount = 16
	r3.lifetime = 0.7
	r3.local_coords = false
	r3.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	r3.emission_ring_axis = Vector3.UP
	r3.emission_ring_radius = 0.5
	r3.emission_ring_inner_radius = 0.38
	r3.emission_ring_height = 0.6
	r3.position = Vector3(0, 0.5, 0)
	r3.direction = Vector3.UP
	r3.spread = 4.0
	r3.initial_velocity_min = 1.6
	r3.initial_velocity_max = 2.6
	r3.gravity = Vector3.ZERO
	var g3 := Gradient.new()
	g3.set_color(0, Color(1, 1, 1, 0.0))
	g3.add_point(0.25, Color(minf(cor.r * 1.4, 1.0), minf(cor.g * 1.4, 1.0), minf(cor.b * 1.4, 1.0), 0.75))
	g3.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	r3.color_ramp = g3
	var q3 := QuadMesh.new()
	q3.size = Vector2(0.035, 0.42)
	q3.material = _mat_aura(false)
	r3.mesh = q3
	raiz.add_child(r3)
	for n in raiz.get_children():
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz
