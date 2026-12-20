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

const COR_TRACO := Color(0.09, 0.06, 0.07)
const PRETO := Color(0.06, 0.06, 0.07)

## Os bonecos: cabelo, cor do cabelo, cor dos olhos, tom de pele (índice de
## Pessoa.TONS), camiseta e bermuda do dia a dia.
const PERSONAGENS := {
	"Male_Adult_01": {"sobretudo": 0, "cabelo": "espetado", "cor_cabelo": Color(0.07, 0.06, 0.07), "olho": Color(0.42, 0.24, 0.1), "tom": 1,
		"camisa": Color(0.93, 0.93, 0.9), "bermuda": Color(0.12, 0.2, 0.42)},
	"Male_Adult_20": {"sobretudo": 3, "cabelo": "platinado", "cor_cabelo": Color(0.98, 0.86, 0.5), "olho": Color(0.36, 0.2, 0.08), "tom": 2,
		"camisa": Color(0.1, 0.1, 0.12), "bermuda": Color(0.85, 0.85, 0.83)},
	"Male_Adult_16": {"sobretudo": 4, "cabelo": "repicado", "cor_cabelo": Color(0.36, 0.2, 0.09), "olho": Color(0.2, 0.45, 0.22), "tom": 0,
		"camisa": Color(0.95, 0.55, 0.1), "bermuda": Color(0.2, 0.22, 0.25)},
	"Male_Adult_09": {"sobretudo": 2, "cabelo": "crespo", "cor_cabelo": Color(0.06, 0.05, 0.05), "olho": Color(0.3, 0.16, 0.07), "tom": 3,
		"camisa": Color(0.1, 0.55, 0.3), "bermuda": Color(0.12, 0.12, 0.14)},
	"Male_Adult_11": {"sobretudo": 5, "cabelo": "topete", "cor_cabelo": Color(0.14, 0.09, 0.06), "olho": Color(0.26, 0.3, 0.55), "tom": 1,
		"camisa": Color(0.85, 0.12, 0.15), "bermuda": Color(0.9, 0.88, 0.8)},
	"Male_Adult_17": {"sobretudo": 8, "cabelo": "repicado", "cor_cabelo": Color(0.1, 0.07, 0.06), "olho": Color(0.35, 0.2, 0.1), "tom": 2,
		"camisa": Color(0.3, 0.45, 0.7), "bermuda": Color(0.25, 0.25, 0.28)},
	"Male_Adult_04": {"sobretudo": 9, "cabelo": "espetado", "cor_cabelo": Color(0.3, 0.18, 0.1), "olho": Color(0.3, 0.2, 0.1), "tom": 0,
		"camisa": Color(0.95, 0.85, 0.3), "bermuda": Color(0.15, 0.15, 0.18)},
	"Female_Adult_01": {"sobretudo": 10, "cabelo": "rabo", "cor_cabelo": Color(0.3, 0.16, 0.08), "olho": Color(0.4, 0.22, 0.1), "tom": 0,
		"camisa": Color(0.95, 0.45, 0.6), "bermuda": Color(0.15, 0.2, 0.38)},
	"Female_Adult_02": {"sobretudo": 6, "cabelo": "liso", "cor_cabelo": Color(0.06, 0.05, 0.07), "olho": Color(0.3, 0.18, 0.1), "tom": 1,
		"camisa": Color(0.55, 0.35, 0.85), "bermuda": Color(0.1, 0.1, 0.12)},
	"Female_Adult_03": {"sobretudo": 11, "cabelo": "cacheado", "cor_cabelo": Color(0.08, 0.05, 0.04), "olho": Color(0.3, 0.16, 0.07), "tom": 3,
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
	return {"sobretudo": (h / 3) % 12, "cabelo": lista[h % lista.size()], "cor_cabelo": CORES_SORTEIO[(h / 7) % CORES_SORTEIO.size()],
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
				var du: Vector3 = f.call(uu + e, vv) - f.call(uu - e, vv)
				var v0 := maxf(vv - e, 0.0)
				var v1 := minf(vv + e, 1.0)
				var dv: Vector3 = f.call(uu, v1) - f.call(uu, v0)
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
	[-0.175, 0.06, 0.05, 0.0], [-0.165, 0.44, 0.31, 0.0], [-0.12, 0.67, 0.44, 0.0], [-0.04, 0.73, 0.47, 0.0],
	[0.05, 0.72, 0.47, 0.0], [0.15, 0.66, 0.45, 0.0], [0.3, 0.68, 0.47, 0.02], [0.45, 0.78, 0.52, 0.05],
	[0.6, 0.9, 0.56, 0.09], [0.74, 0.98, 0.55, 0.08], [0.84, 1.03, 0.5, 0.03], [0.905, 0.99, 0.45, 0.0],
	[0.95, 0.84, 0.38, 0.0], [0.978, 0.52, 0.31, 0.0], [1.0, 0.31, 0.28, 0.0],
]
const TRONCO_F := [
	[-0.2, 0.06, 0.05, 0.0], [-0.19, 0.5, 0.36, 0.0], [-0.13, 0.8, 0.52, 0.0], [-0.03, 0.88, 0.56, 0.0],
	[0.08, 0.84, 0.54, 0.0], [0.2, 0.72, 0.5, 0.0], [0.33, 0.66, 0.48, 0.0], [0.47, 0.72, 0.52, 0.03],
	[0.6, 0.8, 0.56, 0.18], [0.7, 0.85, 0.56, 0.16], [0.8, 0.92, 0.51, 0.03], [0.88, 0.95, 0.47, 0.0],
	[0.94, 0.8, 0.4, 0.0], [0.975, 0.5, 0.32, 0.0], [1.0, 0.32, 0.28, 0.0],
]
## braço: [a (0 ombro, 1 cotovelo, 2 punho), raio em cm]
const BRACO_M := [[0.0, 5.8], [0.22, 5.9], [0.5, 5.2], [0.85, 4.3], [1.0, 4.1], [1.2, 4.6], [1.5, 4.2], [1.8, 3.3], [2.0, 2.9]]
## perna: [l (0 quadril, 1 joelho, 2 tornozelo), raio em cm]
const PERNA_M := [[0.0, 9.4], [0.3, 8.7], [0.8, 6.3], [1.0, 5.6], [1.12, 5.8], [1.3, 6.3], [1.55, 5.4], [1.85, 4.0], [2.0, 3.8]]
const PERNA_F := [[0.0, 8.4], [0.3, 7.6], [0.8, 5.2], [1.0, 4.5], [1.12, 4.6], [1.3, 4.9], [1.55, 4.2], [1.85, 3.0], [2.0, 2.9]]
## pé (calçado): [s (0 calcanhar, 1 ponta), meia largura, altura] em cm
const PE_TAB := [[0.0, 3.3, 7.4], [0.15, 3.8, 7.8], [0.35, 4.0, 7.2], [0.55, 4.3, 5.8], [0.78, 4.6, 4.3], [0.92, 4.1, 3.6], [1.0, 3.0, 3.0]]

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
		return Vector3(float(centro_x.call(y)) + dx * _sp(cs, 0.8), y, w * _sp(sn, 0.8))
	var dentro_tronco := func(_uu: float, vv: float) -> Vector3:
		var y := lerpf(s0, s1, vv) * pescoco_y
		return Vector3(float(centro_x.call(y)), y, 0.0)
	var info_tronco := func(uu: float, vv: float, p: Vector3) -> Array:
		var pw: Array = pesos_y.call(p.y)
		return [Vector2(uu, 0.0), Vector2(TRONCO, p.y / pescoco_y), pw[0], pw[1]]
	c.grade(24, 26, f_tronco, dentro_tronco, info_tronco)
	# --- pescoço ---
	var cab: Vector3 = P["head"]
	var cab_c := cab + Vector3(4.2, 9.2, 0.0) * u   # centro da cabeça de anime
	var n0: Vector3 = (P["neck"] as Vector3) - Vector3(0.0, 2.0 * u, 0.0)
	var n1 := cab + (cab_c - cab) * 0.35
	var r_pesc := (4.4 if menina else 5.7) * u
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
			COXA, CANELA, fora, -0.14, 2.06)
		_mao(c, esq, o[lado + " hand"], P[lado + " forearm"], P[lado + " hand"], fora, esc_braco * u)
		_pe(c, o[lado + " foot"], P[lado + " foot"], P[lado + " toe0"], (0.9 if menina else 1.0) * u)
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
		var du: Vector3 = (f_s.call(uu + e, s) as Vector3) - (f_s.call(uu - e, s) as Vector3)
		var dv: Vector3 = (f_s.call(uu, s + e) as Vector3) - (f_s.call(uu, s - e) as Vector3)
		var nn := du.cross(dv).normalized()
		var p: Vector3 = f_s.call(uu, s)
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
				return [Vector2(d, 0.0), Vector2(FORRO if virar else CASACO, s), pw[0], pw[1]],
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
	var corpo := c.malha()
	var skin_corpo := c.skin(esq)
	# --- cabeça ---
	var cabeca := Construtor.new()
	var med := _medidas_cabeca(menina, u)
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
	var m_cabeca := cabeca.malha()
	var skin_cabeca := cabeca.skin(esq)
	# --- cabelo (sem boné e com boné) ---
	var estilo: String = pr["cabelo"]
	var cab_sem := _cabelo(esq, o["head"], cab_c, med, estilo, false, nome)
	var cab_com := _cabelo(esq, o["head"], cab_c, med, estilo, true, nome)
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
		fora: Vector3, a0: float, a1: float, extra := 0.0, parte_fixa := -1) -> void:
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
		return _lerp_tab(raios, a, 1) * esc + extra * (1.0 + 0.5 * smoothstep(1.75, 2.0, a))
	var f := func(uu: float, vv: float) -> Vector3:
		var a := lerpf(a0, a1, vv)
		var t: Vector3 = tang.call(a)
		var e1 := (fora - t * fora.dot(t)).normalized()
		var e2 := t.cross(e1)
		var th := uu * TAU
		return (pos.call(a) as Vector3) + (e1 * cos(th) + e2 * sin(th)) * float(raio.call(a))
	var dentro := func(_uu: float, vv: float) -> Vector3: return pos.call(lerpf(a0, a1, vv))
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
		if parte_fixa >= 0:
			# manga do casaco: UV.x = distância (cm) até o punho (a barra)
			return [Vector2((a1 - a) * C.distance_to(B), 0.0), Vector2(parte_fixa, t), ob, pw]
		return [Vector2(uu, 0.0), Vector2(parte, t), ob, pw]
	c.grade(14, 34, f, dentro, info)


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
	match estilo:
		"espetado":
			for i in 13:
				var az := rng.randf_range(-180.0, 180.0)
				var el := rng.randf_range(40.0, 82.0)
				mechas.append([az, el, rng.randf_range(8.5, 12.5), rng.randf_range(3.4, 4.4), "n", cima * 0.55 + tras * 0.45, 0.6])
			for i in 9:
				var az2 := rng.randf_range(95.0, 265.0)
				mechas.append([az2, rng.randf_range(0.0, 35.0), rng.randf_range(7.0, 10.0), rng.randf_range(3.0, 3.8), "n", tras * 0.5 + baixo * 0.2, 0.6])
			for i in 5:
				var az3 := -34.0 + 17.0 * i + rng.randf_range(-4.0, 4.0)
				mechas.append([az3, rng.randf_range(32.0, 40.0), rng.randf_range(6.5, 9.0), rng.randf_range(2.6, 3.2), fr * 0.4 + baixo, fr * -0.1, 0.55])
			for sz in [-1.0, 1.0]:
				mechas.append([78.0 * sz, 12.0, 6.5, 2.6, baixo + fr * 0.2, Vector3.ZERO, 0.6])
		"platinado":
			for i in 14:
				var az := rng.randf_range(-40.0, 40.0) + (180.0 if i > 9 else 0.0)
				mechas.append([az, rng.randf_range(40.0, 86.0), rng.randf_range(9.0, 13.0), rng.randf_range(3.2, 4.0), cima * 0.85 + tras * 0.3, tras * 0.3, 0.55])
			for i in 3:
				mechas.append([-15.0 + 15.0 * i, 42.0, 5.0, 2.6, fr * 0.6 + cima * 0.5, cima * 0.2, 0.5])
		"repicado":
			for i in 22:
				var az := rng.randf_range(-180.0, 180.0)
				var el := rng.randf_range(-5.0, 80.0)
				if absf(az) < 50.0 and el < 38.0:
					el = 40.0
				mechas.append([az, el, rng.randf_range(5.5, 9.0), rng.randf_range(3.0, 4.0), "n", baixo * 0.35 + tras * 0.1, 0.55])
			for i in 6:
				var az4 := -40.0 + 16.0 * i + rng.randf_range(-3.0, 3.0)
				mechas.append([az4, rng.randf_range(34.0, 42.0), rng.randf_range(7.0, 9.5), rng.randf_range(2.6, 3.2), fr * 0.35 + baixo, Vector3.ZERO, 0.5])
		"topete":
			for i in 5:
				mechas.append([-24.0 + 12.0 * i, rng.randf_range(44.0, 56.0), rng.randf_range(6.5, 8.5), rng.randf_range(3.4, 4.0), cima * 0.8 + fr * 0.5, tras * 0.5, 0.55])
			for i in 8:
				mechas.append([rng.randf_range(-180.0, 180.0), rng.randf_range(55.0, 85.0), rng.randf_range(4.0, 6.0), rng.randf_range(3.0, 3.8), cima * 0.4 + tras * 0.6, Vector3.ZERO, 0.6])
		"crespo":
			pass
		"rabo":
			for i in 5:
				var az5 := -32.0 + 16.0 * i
				mechas.append([az5, rng.randf_range(36.0, 44.0), rng.randf_range(5.5, 7.0), rng.randf_range(2.6, 3.0), fr * 0.4 + baixo, Vector3(0, 0, 0.15 * (i - 2)), 0.5])
			for i in 5:
				var za := rng.randf_range(-0.25, 0.25)
				mechas.append([180.0 + rng.randf_range(-12.0, 12.0), rng.randf_range(18.0, 30.0), rng.randf_range(22.0, 28.0), rng.randf_range(2.6, 3.4), tras * 0.6 + baixo + Vector3(0, 0, za), tras * -0.35, 0.6])
			for sz in [-1.0, 1.0]:
				mechas.append([62.0 * sz, 25.0, 13.0, 2.4, baixo + fr * 0.15, Vector3.ZERO, 0.45])
		"liso":
			for i in 7:
				mechas.append([-36.0 + 12.0 * i, rng.randf_range(38.0, 44.0), rng.randf_range(5.5, 7.0), rng.randf_range(2.6, 3.0), fr * 0.3 + baixo, Vector3.ZERO, 0.45])
			for i in 11:
				var az6 := 95.0 + 17.0 * i
				mechas.append([az6, rng.randf_range(10.0, 25.0), rng.randf_range(26.0, 32.0), rng.randf_range(3.4, 4.2), baixo + tras * 0.15, tras * 0.15, 0.35])
			for sz in [-1.0, 1.0]:
				mechas.append([68.0 * sz, 22.0, 24.0, 3.0, baixo + fr * 0.1, fr * 0.1, 0.4])
		"cacheado":
			for i in 16:
				var az7 := rng.randf_range(70.0, 290.0)
				mechas.append([az7, rng.randf_range(-10.0, 30.0), rng.randf_range(10.0, 15.0), rng.randf_range(4.2, 5.2), "nb", tras * 0.1, 0.8])
			for i in 5:
				mechas.append([-30.0 + 15.0 * i, 42.0, 5.0, 3.2, fr * 0.4 + baixo, Vector3.ZERO, 0.7])
		"coque":
			for i in 5:
				mechas.append([-30.0 + 15.0 * i, rng.randf_range(38.0, 44.0), rng.randf_range(5.0, 6.5), rng.randf_range(2.4, 2.9), fr * 0.4 + baixo, Vector3.ZERO, 0.5])
			for sz in [-1.0, 1.0]:
				mechas.append([64.0 * sz, 24.0, 11.0, 2.2, baixo + fr * 0.15, Vector3.ZERO, 0.45])
		"chanel":
			for i in 7:
				mechas.append([-36.0 + 12.0 * i, rng.randf_range(38.0, 44.0), 6.0, rng.randf_range(2.6, 3.0), fr * 0.2 + baixo, Vector3.ZERO, 0.45])
			for i in 13:
				var az8 := 62.0 + 18.6 * i
				mechas.append([az8, rng.randf_range(5.0, 18.0), rng.randf_range(10.5, 12.5), rng.randf_range(3.6, 4.2), baixo + Vector3(-0.05, 0, 0), Vector3.ZERO, 0.35])
	for m in mechas:
		var az := deg_to_rad(float(m[0]))
		var el := deg_to_rad(float(m[1]))
		var p := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
		if com_bone and p.y > 0.22:
			continue
		var nn := _cabeca_normal(p, med)
		var base := cc + _cabeca_pos(p, med) + nn * (grosso * 0.3) * u
		var dir: Vector3 = nn
		if m[4] is Vector3:
			dir = m[4]
		elif String(m[4]) == "nb":
			dir = nn * 0.45 + Vector3.DOWN
		dir = dir.normalized()
		var curva: Vector3 = m[5]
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
	c.grade(6, 5, func(uu: float, vv: float) -> Vector3:
			var r := rb * pow(1.0 - vv, 0.85)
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
	mat_rosto.set_shader_parameter("bravo", 0.0 if bool(d["menina"]) else 1.0)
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
		"mat_cabelo": mat_cabelo, "dados": d, "nome": nome, "com_bone": false}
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


static func nome_sobretudo(i: int) -> String:
	return String(SOBRETUDOS[posmod(i, SOBRETUDOS.size())][0])


## o sobretudo do dia a dia de cada boneco
static func roupa_do_dia(e: Dictionary) -> void:
	vestir_sobretudo(e, int(preset(String(e["nome"])).get("sobretudo", 0)))


## D-287: veste o sobretudo i (camisa de baixo de gola alta, calça, cinto, botas)
static func vestir_sobretudo(e: Dictionary, i: int) -> void:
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
	e["sobretudo"] = posmod(i, SOBRETUDOS.size())


## compatível com a camisa de time (D-224): no anime, o número vira o sobretudo
static func vestir_time(e: Dictionary, i: int) -> void:
	vestir_sobretudo(e, i)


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
