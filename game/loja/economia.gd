class_name Economia
extends RefCounted
## D-181: dinheiro do jogo (de mentira), o que você já tem e os preços.
## D-195: o dinheiro tinha saído (tudo liberado), só XP e níveis.
## D-273: o Lucas pediu o dinheiro de volta, como nos outros jogos: a moeda é
## o **Kcoin**. Quem começa ganha 15 pipas variadas (básicas, bonitas e
## grandes), duas linhas simples e as rabiolas de sempre, e vai comprando o
## resto com o que ganha jogando, nas missões e nas diárias (fácil de ganhar).
## Preços: pipa básica 70, pipa com estampa 90, pipa grande (com rabiola
## grande) 200; linha mais forte é mais cara. Fica guardado no aparelho.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const ARQUIVO := "user://carteira.json"
const VERSAO := 274              ## D-273: Kcoins; D-274: carretilha com jardas e estoque de linha
const INICIAL := 250             ## Kcoins para começar
const BONUS_DO_DIA := 50         ## primeira vez que joga no dia
const PRECO_BASICA := 70
const PRECO_BONITA := 90
const PRECO_GRANDE := 200
## pipas do kit inicial (15): de cada tipo, espalhadas pela lista
const KIT_BASICAS := 8
const KIT_BONITAS := 5
const KIT_GRANDES := 2
const LINHAS_INICIAIS := ["Linha 4 Branca", "Linha 10 Amarela"]

# ---------------- D-274: carretilhas e jardas ----------------
## A linha vem em rolos de 1000 jardas; a carretilha guarda até a capacidade
## dela (a maior carretilha, mais linha). No alto vai até ~1000 jardas.
const M_POR_JARDA := 0.9144
const ROLO_JD := 1000
const MAX_NO_AR_JD := 1000.0     ## o mais longe que a linha vai (~914 m)
const MIN_PARA_SUBIR_JD := 30.0  ## menos que isso na carretilha: não dá para pôr no alto
## [nome, modelo desenhado (carretel.gd / carretilha_3d.gd), jardas, preço]
## D-291: as laterais com os desenhos que o Lucas mandou (tigre, leão,
## astronauta, caveira, dragão e fênix); a Fênix Real é a nova, a maior.
const CARRETILHAS := [
	{"nome": "Tigre", "modelo": 0, "jardas": 1000, "preco": 0},
	{"nome": "Leão Rei", "modelo": 2, "jardas": 1500, "preco": 150},
	{"nome": "Astronauta", "modelo": 1, "jardas": 2000, "preco": 300},
	{"nome": "Caveira", "modelo": 4, "jardas": 2500, "preco": 450},
	{"nome": "Dragão", "modelo": 3, "jardas": 3000, "preco": 700},
	{"nome": "Fênix Real", "modelo": 5, "jardas": 3500, "preco": 950},
	# D-333: a Ultimate e a Ultra Lendária (esta só pegando no céu)
	{"nome": "Dragão Imperial", "modelo": 6, "jardas": 4000, "preco": 2500},
	{"nome": "Fênix Cósmica", "modelo": 7, "jardas": 4000, "preco": 0, "so_no_ceu": true},
]
## no começo: a carretilha Tigre (a primeira) cheia de Linha 10 e mais rolos na mochila
const ESTOQUE_INICIAL := {"Linha 10 Amarela": 1000, "Linha 4 Branca": 2000}
const CARRETEL_INICIAL := "Linha 10 Amarela"

var kcoins := INICIAL
var pipas: Dictionary = {}      ## índice do estilo -> true (é sua)
var linhas: Dictionary = {}     ## índice da linha -> true
var rabiolas: Dictionary = {0: true, 1: true}
var rabiola := 0                ## a rabiola que você usa (0 = a da pipa)
var missoes: Dictionary = {}    ## guardado pelas Missões
var ultimo_dia := ""            ## "aaaa-mm-dd" do último bônus do dia
var migrou := false             ## a carteira antiga (tudo liberado) virou Kcoins agora
var ganhos_total := 0           ## D-276: Kcoins ganhos desde o começo (o perfil mostra)
var carretilhas: Dictionary = {0: true}   ## D-274: as carretilhas que são suas
var carretilha := 0              ## a equipada
var estoque: Dictionary = {}     ## D-274: índice da linha -> jardas na mochila
var carretel_tipo := -1          ## a linha que está na carretilha (-1 = vazia)
var carretel_jd := 0.0           ## jardas na carretilha (contando as que estão no ar)
var trofeus := 0                 ## D-301: campeonatos ganhos (o perfil mostra)
var campeonatos := 0             ## D-301: campeonatos jogados até o fim
var criacoes: Array = []         ## D-334: as pipas que você montou ({nome, base, padrao, cores})
var criacao := -1                ## D-334: a montada que você está usando (-1 = nenhuma)
var feira_dia := ""              ## D-337: o dia das trocas feitas
var feira_feitas: Array = []     ## D-337: as trocas (0, 1, 2) já feitas nesse dia
var _arquivo := ARQUIVO


func _init(arquivo := ARQUIVO) -> void:
	_arquivo = arquivo
	dar_kit_inicial()


## "1.250" (o número com ponto de milhar).
static func kc(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if v < 0 else "") + s + out


## Compatível com o código antigo: o preço já em texto ("90 Kcoins").
static func reais(v: int) -> String:
	return "%s Kcoins" % kc(v)


# ---------------- catálogo e preços ----------------

## "basica", "bonita" (com estampa ilustrada) ou "grande" (1,2 m ou mais,
## rabiola grande).
static func categoria_pipa(i: int) -> String:
	var e: Dictionary = Estilos.ESTILOS[i]
	if bool(e.get("gigante", false)):
		return "grande"
	if e.has("estampa"):
		return "bonita"
	return "basica"


## D-301: a pipa do campeão (não se compra; vem com o título do Campeonato).
static func exclusiva(i: int) -> bool:
	return i >= 0 and i < Estilos.ESTILOS.size() and bool((Estilos.ESTILOS[i] as Dictionary).get("exclusiva", false))


static func pipa_exclusiva() -> int:
	for i in Estilos.ESTILOS.size():
		if exclusiva(i):
			return i
	return -1


static func preco_pipa(i: int) -> int:
	return int(PRECOS_RARIDADE[raridade(i)])   # D-332: pela raridade


# --- D-332: raridade das pipas ----------------------------------------------
## O Lucas: "pipas com skins raras, épicas, lendárias, ultimate, Ultra
## Lendária". Comum e Rara são as básicas e as com estampa; Épica, as grandes e
## as estampas desenhadas; Lendária, Ultimate e Ultra Lendária, as especiais
## (metal, cromo, ouro, fogo). A Ultra Lendária não está na loja: só pegando a
## pipa rara no céu (ou, a Taça de Ouro, ganhando o Campeonato). Só a aparência
## muda: a física de cada pipa é a mesma de antes.
enum Raridade { COMUM, RARA, EPICA, LENDARIA, ULTIMATE, ULTRA_LENDARIA }
const RARIDADES := ["Comum", "Rara", "Épica", "Lendária", "Ultimate", "Ultra Lendária"]
const CORES_RARIDADE := [Color(0.74, 0.77, 0.82), Color(0.3, 0.66, 1.0), Color(0.74, 0.42, 1.0), Color(1.0, 0.78, 0.2), Color(1.0, 0.32, 0.3), Color(0.3, 1.0, 0.86)]
const PRECOS_RARIDADE := [70, 90, 200, 600, 2000, 0]   ## 0: não está na loja
const LENDARIAS := ["Laminada Prata 60", "Cristal 55", "Caveira em Chamas", "Serpente Neon", "Olho Cósmico",
	"Coroa Cromada", "Leão Coroado", "Águia Coroada", "Dragão Verde", "Penas Arco-Íris"]
const ULTIMATES := ["Laminada Ouro 70", "Fênix de Fogo", "Águia Dourada", "Máscara Dourada"]
const ULTRA_LENDARIAS := ["Dragão Dourado", "Leão de Ouro", "Taça de Ouro 1,2 m"]
## As estampas desenhadas (da Sorriso Neon à Plástico Amarelo Neon) são épicas
const PRIMEIRA_DESENHADA := "Sorriso Neon"
const ULTIMA_DESENHADA := "Plástico Amarelo Neon"
static var _raridade_cache: PackedInt32Array = PackedInt32Array()


static func raridade(i: int) -> int:
	if _raridade_cache.size() != Estilos.ESTILOS.size():
		_raridade_cache.resize(Estilos.ESTILOS.size())
		var ini := -1
		var fim := -1
		for k in Estilos.ESTILOS.size():
			var nome := String(Estilos.ESTILOS[k]["nome"])
			if nome == PRIMEIRA_DESENHADA:
				ini = k
			if nome == ULTIMA_DESENHADA:
				fim = k
		for k in Estilos.ESTILOS.size():
			var e: Dictionary = Estilos.ESTILOS[k]
			var nome := String(e["nome"])
			var r := Raridade.COMUM
			if ULTRA_LENDARIAS.has(nome) or bool(e.get("exclusiva", false)):
				r = Raridade.ULTRA_LENDARIA
			elif ULTIMATES.has(nome):
				r = Raridade.ULTIMATE
			elif LENDARIAS.has(nome):
				r = Raridade.LENDARIA
			elif bool(e.get("gigante", false)) or (k >= ini and k <= fim and ini >= 0):
				r = Raridade.EPICA
			elif e.has("estampa"):
				r = Raridade.RARA
			_raridade_cache[k] = r
	if i < 0 or i >= _raridade_cache.size():
		return Raridade.COMUM
	return _raridade_cache[i]


static func nome_raridade(i: int) -> String:
	return String(RARIDADES[raridade(i)])


static func cor_raridade(i: int) -> Color:
	return CORES_RARIDADE[raridade(i)]


## Na loja? (a Ultra Lendária só no céu)
static func na_loja(i: int) -> bool:
	return PRECOS_RARIDADE[raridade(i)] > 0


## As pipas de uma raridade (para sortear a pipa rara da partida).
static func pipas_da_raridade(r: int) -> Array:
	var out: Array = []
	for k in Estilos.ESTILOS.size():
		if raridade(k) == r and not exclusiva(k):
			out.append(k)
	return out


# ---------------- D-337: FEIRA DE TROCA ----------------
## O Seu Zé da feira troca pipas que você tem por uma mais rara: 5 Raras por 1
## Épica, 4 Épicas por 1 Lendária, 3 Lendárias por 1 Ultimate. As pipas que
## ele leva saem da mochila (nunca a que está equipada nem a do formato da sua
## pipa montada em uso). A pipa que ele dá muda todo dia (uma que você não
## tem); cada troca uma vez por dia. A Ultra Lendária não: só no céu.
const TROCAS := [[Raridade.RARA, 5, Raridade.EPICA], [Raridade.EPICA, 4, Raridade.LENDARIA], [Raridade.LENDARIA, 3, Raridade.ULTIMATE]]


## A pipa que o Seu Zé oferece hoje na troca `k` (-1: você já tem todas).
func feira_premio(k: int, hoje: String) -> int:
	var falta: Array = []
	for e in pipas_da_raridade(int(TROCAS[k][2])):
		if not pipas.has(int(e)):
			falta.append(int(e))
	if falta.is_empty():
		return -1
	return int(falta[posmod(hash("feira%s%d" % [hoje, k]), falta.size())])


## As pipas que ele levaria na troca `k` (as de menor índice; nunca a
## equipada nem a protegida). Vazio: você não tem o bastante.
func feira_pagamento(k: int, equipada: int) -> Array:
	var de := int(TROCAS[k][0])
	var n := int(TROCAS[k][1])
	var protegida := int(criacoes[criacao]["base"]) if criacao >= 0 and criacao < criacoes.size() else -1
	var lista: Array = []
	for e in pipas.keys():
		var i := int(e)
		if raridade(i) == de and i != equipada and i != protegida and not exclusiva(i):
			lista.append(i)
	lista.sort()
	return lista.slice(0, n) if lista.size() >= n else []


func feira_quantas(k: int, equipada: int) -> int:
	var de := int(TROCAS[k][0])
	var protegida := int(criacoes[criacao]["base"]) if criacao >= 0 and criacao < criacoes.size() else -1
	var c := 0
	for e in pipas.keys():
		var i := int(e)
		if raridade(i) == de and i != equipada and i != protegida and not exclusiva(i):
			c += 1
	return c


func feira_feita(k: int, hoje: String) -> bool:
	return feira_dia == hoje and feira_feitas.has(k)


## Faz a troca. Devolve "" (deu certo) ou o motivo.
func feira_trocar(k: int, hoje: String, equipada: int) -> String:
	if k < 0 or k >= TROCAS.size():
		return "Troca inválida"
	if feira_feita(k, hoje):
		return "Essa troca já foi feita hoje: volte amanhã"
	var premio := feira_premio(k, hoje)
	if premio < 0:
		return "Você já tem todas dessa raridade"
	var paga := feira_pagamento(k, equipada)
	if paga.is_empty():
		return "Faltam pipas para essa troca"
	for e in paga:
		pipas.erase(int(e))
	pipas[premio] = true
	if feira_dia != hoje:
		feira_dia = hoje
		feira_feitas.clear()
	feira_feitas.append(k)
	salvar()
	return ""


# ---------------- D-333: raridade das linhas, rabiolas e carretilhas ----------------
const RARIDADE_LINHAS := {
	"Carretilha Neon": 1, "Linha 24 Vermelha": 1, "Linha 24 Roxa": 1, "Linha Maré": 1,
	"Linha Canarinho": 1, "Linha Farol": 1, "Linha Tigre": 1,
	"Linha Eclipse": 2, "Linha Aurora": 2, "Linha Tricolor": 2, "Linha Prisma": 2,
	"Linha Navalha": 3, "Linha Escudo": 3, "Linha Ouro": 3,
	"Linha Fogo Vivo": 4, "Linha Aurora Boreal": 5,
}
const RARIDADE_RABIOLAS := {
	"Arco-íris": 1, "Brasil": 1, "Neon Verde": 1, "Neon Rosa": 1, "Neon Amarela": 1,
	"Fogo": 2, "Noite": 2, "Neon": 2, "Neon Mix": 2, "Fita Preta": 2, "Fita Neon": 2,
	"Fita Ouro": 3, "Fita Brasa": 4, "Fita Arco-Íris Real": 5,
}
const RARIDADE_CARRETILHAS := [0, 1, 1, 2, 2, 3, 4, 5]
## preço mínimo do rolo da linha pela raridade (a Ultra não se compra)
const PRECO_LINHA_RARIDADE := [0, 60, 120, 250, 600, 0]


## A raridade de qualquer item da loja ("pipa", "linha", "rabiola", "carretilha").
static func raridade_item(tipo: String, i: int) -> int:
	match tipo:
		"pipa":
			return raridade(i)
		"linha":
			if i < 0 or i >= Estilos.LINHAS.size():
				return Raridade.COMUM
			return int(RARIDADE_LINHAS.get(String(Estilos.LINHAS[i]["nome"]), 0))
		"rabiola":
			if i < 0 or i >= Estilos.RABIOLAS.size():
				return Raridade.COMUM
			return int(RARIDADE_RABIOLAS.get(String(Estilos.RABIOLAS[i]["nome"]), 0))
		"carretilha":
			return int(RARIDADE_CARRETILHAS[clampi(i, 0, RARIDADE_CARRETILHAS.size() - 1)])
	return Raridade.COMUM


static func cor_raridade_item(tipo: String, i: int) -> Color:
	return CORES_RARIDADE[raridade_item(tipo, i)]


## Está à venda? A Ultra Lendária (de qualquer tipo) e a do Campeonato não.
static func na_loja_item(tipo: String, i: int) -> bool:
	if tipo == "pipa":
		return na_loja(i) and not exclusiva(i)
	return raridade_item(tipo, i) != Raridade.ULTRA_LENDARIA


## Os itens Ultra Lendária que não são pipa (vêm junto quando você pega uma
## pipa Ultra Lendária no céu): [tipo, índice].
static func ultras_extras() -> Array:
	var out: Array = []
	for k in Estilos.RABIOLAS.size():
		if raridade_item("rabiola", k) == Raridade.ULTRA_LENDARIA:
			out.append(["rabiola", k])
	for k in Estilos.LINHAS.size():
		if raridade_item("linha", k) == Raridade.ULTRA_LENDARIA:
			out.append(["linha", k])
	for k in CARRETILHAS.size():
		if raridade_item("carretilha", k) == Raridade.ULTRA_LENDARIA:
			out.append(["carretilha", k])
	return out


## Pegou uma pipa Ultra Lendária no céu: ganha o próximo extra Ultra que
## ainda não tem (rabiola, linha, carretilha). Devolve o nome ou "".
func ganhar_extra_ultra() -> String:
	for par in ultras_extras():
		var tipo := String(par[0])
		var k := int(par[1])
		if tipo == "linha":
			if linhas.has(k):
				continue
			linhas[k] = true
			estoque[k] = int(estoque.get(k, 0)) + ROLO_JD
			salvar()
			return "a linha " + String(Estilos.LINHAS[k]["nome"])
		if tem(tipo, k):
			continue
		_marcar(tipo, k)
		salvar()
		return ("a rabiola " + String(Estilos.RABIOLAS[k]["nome"])) if tipo == "rabiola" else ("a carretilha " + String(CARRETILHAS[k]["nome"]))
	return ""


# ---------------- D-334: MONTE SUA PIPA ----------------
## Você escolhe o formato (uma pipa pintada do catálogo: o voo é o dela), o
## desenho, as 4 cores e o nome. Só o desenho muda: a física é a do formato.
const MAX_CRIACOES := 6
const NOME_CRIACAO_MAX := 16
const PADROES := ["estrela", "olhos", "xadrez", "raios", "diagonal", "coracao", "v", "v_listras",
	"x", "x_largo", "olho", "listras_v", "colunas"]
const NOMES_PADROES := {"estrela": "Estrela", "olhos": "Olhos", "xadrez": "Xadrez", "raios": "Raios",
	"diagonal": "Diagonal", "coracao": "Coração", "v": "V", "v_listras": "V listrado", "x": "X",
	"x_largo": "X largo", "olho": "Olho", "listras_v": "Listras", "colunas": "Colunas"}
const PALETA := [Color(0.07, 0.07, 0.08), Color(0.97, 0.97, 0.97), Color(0.9, 0.1, 0.12), Color(1.0, 0.86, 0.1),
	Color(0.45, 0.75, 1.0), Color(0.55, 0.95, 0.2), Color(0.55, 0.1, 0.85), Color(1.0, 0.1, 0.55),
	Color(1.0, 0.55, 0.1), Color(0.1, 0.3, 0.85), Color(0.1, 0.6, 0.3), Color(1.0, 0.6, 1.0),
	Color(0.55, 0.35, 0.2), Color(0.6, 0.62, 0.66), Color(0.1, 0.9, 0.85), Color(1.0, 0.78, 0.2)]
static var _formas: Array = []


## Os formatos que dá para escolher: pipas pintadas (sem estampa), comuns, de
## medidas diferentes (uma de cada).
static func formatos() -> Array:
	if _formas.is_empty():
		var vistos := {}
		for k in Estilos.ESTILOS.size():
			var e: Dictionary = Estilos.ESTILOS[k]
			if e.has("estampa") or bool(e.get("gigante", false)) or exclusiva(k) or raridade(k) != Raridade.COMUM:
				continue
			if String(e.get("material", "seda")) != "seda":
				continue
			var chave := str(e["m"]) + String(e.get("forma", ""))
			if vistos.has(chave):
				continue
			vistos[chave] = true
			_formas.append(k)
	return _formas


static func criacao_valida(c: Dictionary) -> bool:
	if not (c.has("base") and c.has("padrao") and c.has("cores") and c.has("nome")):
		return false
	if not formatos().has(int(c["base"])) or not PADROES.has(String(c["padrao"])):
		return false
	return c["cores"] is Array and (c["cores"] as Array).size() == 4


## O estilo (o desenho) de uma pipa montada: o do formato com o desenho, as
## cores e o nome trocados. "base_i": o índice do formato (o voo).
static func estilo_criado(c: Dictionary) -> Dictionary:
	var base := int(c["base"])
	var e: Dictionary = (Estilos.ESTILOS[base] as Dictionary).duplicate(true)
	var cores: Array = []
	for h in c["cores"]:
		cores.append(Color.html(String(h)))
	e["cores"] = cores
	e["fitas"] = [cores[0], cores[1]]
	e["padrao"] = String(c["padrao"])
	e["nome"] = String(c["nome"])
	e["criada"] = true
	e["base_i"] = base
	return e


## Guarda uma pipa montada (nova, ou por cima da `k`). Devolve o índice ou -1.
func salvar_criacao(c: Dictionary, k := -1) -> int:
	var nome := String(c.get("nome", "")).strip_edges().left(NOME_CRIACAO_MAX)
	c["nome"] = nome if nome != "" else "Minha pipa"
	if not criacao_valida(c):
		return -1
	if k >= 0 and k < criacoes.size():
		criacoes[k] = c
	elif criacoes.size() < MAX_CRIACOES:
		criacoes.append(c)
		k = criacoes.size() - 1
	else:
		return -1
	salvar()
	return k


func apagar_criacao(k: int) -> void:
	if k < 0 or k >= criacoes.size():
		return
	criacoes.remove_at(k)
	if criacao == k:
		criacao = -1
	elif criacao > k:
		criacao -= 1
	salvar()


## A pipa montada que está em uso, se o formato é o da pipa equipada.
func estilo_em_uso(estilo_i: int) -> Dictionary:
	if criacao >= 0 and criacao < criacoes.size() and int(criacoes[criacao]["base"]) == estilo_i:
		return estilo_criado(criacoes[criacao])
	return {}


# ---------------- D-333: o álbum de pipas ----------------
## Quantas pipas de cada raridade você tem e quantas existem (a do Campeonato
## não conta: o álbum dá para completar só jogando).
func album(r: int) -> Vector2i:
	var tem_ := 0
	var total := 0
	for k in Estilos.ESTILOS.size():
		if raridade(k) != r or exclusiva(k):
			continue
		total += 1
		if pipas.has(k):
			tem_ += 1
	return Vector2i(tem_, total)


func album_completo(r: int) -> bool:
	var a := album(r)
	return a.y > 0 and a.x >= a.y


## Os títulos do álbum (um por raridade completa). No perfil, o título 100+r.
const TITULOS_ALBUM := ["Colecionador de pipas", "Caçador de raras", "Colecionador épico",
	"Guardião lendário", "Mestre Ultimate", "Ultra Lendário"]
const TITULO_ALBUM := 100


static func nome_titulo(id: int) -> String:
	if id >= TITULO_ALBUM and id < TITULO_ALBUM + TITULOS_ALBUM.size():
		return String(TITULOS_ALBUM[id - TITULO_ALBUM])
	return titulo(id)


## Os títulos que você pode usar: os dos níveis (1 até o seu) e os do álbum.
func titulos_meus() -> Array:
	var out: Array = []
	for n in range(1, nivel_de(xp) + 1):
		out.append(n)
	for r in TITULOS_ALBUM.size():
		if album_completo(r):
			out.append(TITULO_ALBUM + r)
	return out


## Linha: quanto mais corta ou protege, mais cara (a mais simples 40).
static func preco_linha(k: int) -> int:
	var l: Dictionary = Estilos.LINHAS[k]
	var m := maxf(float(l["resistencia"]), float(l.get("corte", 1.0)))
	return maxi(maxi(40, roundi((40.0 + 400.0 * (m - 0.9)) / 10.0) * 10), int(PRECO_LINHA_RARIDADE[raridade_item("linha", k)]))   # D-333


static func preco_rabiola(k: int) -> int:
	return int((Estilos.RABIOLAS[k] as Dictionary).get("preco", 0))


## Os índices das 15 pipas do começo (sempre as mesmas).
static func kit_pipas() -> Array:
	var por := {"basica": [], "bonita": [], "grande": []}
	for i in Estilos.ESTILOS.size():
		if exclusiva(i):
			continue   # D-301: a do campeão não vem no kit
		(por[categoria_pipa(i)] as Array).append(i)
	var kit: Array = []
	for par in [["basica", KIT_BASICAS], ["bonita", KIT_BONITAS], ["grande", KIT_GRANDES]]:
		var lista: Array = por[par[0]]
		var n: int = mini(int(par[1]), lista.size())
		for k in n:
			kit.append(lista[int(float(k) * lista.size() / n)])
	return kit


static func kit_linhas() -> Array:
	var out: Array = []
	for k in Estilos.LINHAS.size():
		if String(Estilos.LINHAS[k]["nome"]) in LINHAS_INICIAIS:
			out.append(k)
	return out


func dar_kit_inicial() -> void:
	for i in kit_pipas():
		pipas[int(i)] = true
	for k in kit_linhas():
		linhas[int(k)] = true
	for k in Estilos.LINHAS.size():
		var nome := String(Estilos.LINHAS[k]["nome"])
		if ESTOQUE_INICIAL.has(nome):
			estoque[k] = int(ESTOQUE_INICIAL[nome])
		if nome == CARRETEL_INICIAL:
			carretel_tipo = k
			carretel_jd = float(capacidade())
	for k in Estilos.RABIOLAS.size():
		if preco_rabiola(k) == 0 and not bool((Estilos.RABIOLAS[k] as Dictionary).get("so_no_ceu", false)):
			rabiolas[k] = true


func tem_pipa(i: int) -> bool:
	return pipas.has(i)


## D-274: a linha é sua se tem rolo dela na mochila ou na carretilha.
func tem_linha(k: int) -> bool:
	return int(estoque.get(k, 0)) > 0 or (carretel_tipo == k and carretel_jd >= 1.0)


func tem_rabiola(k: int) -> bool:
	return rabiolas.has(k)


func tem(tipo: String, i: int) -> bool:
	match tipo:
		"pipa":
			return tem_pipa(i)
		"linha":
			return tem_linha(i)
		"rabiola":
			return tem_rabiola(i)
		"carretilha":
			return carretilhas.has(i)
	return false


## Preço do item (0 se já é seu). D-274: linha se compra sempre (rolo).
func preco(tipo: String, i: int) -> int:
	if tem(tipo, i) and tipo != "linha":
		return 0
	return preco_cheio(tipo, i)


static func preco_cheio(tipo: String, i: int) -> int:
	match tipo:
		"pipa":
			return preco_pipa(i)
		"linha":
			return preco_linha(i)
		"rabiola":
			return preco_rabiola(i)
		"carretilha":
			return int(CARRETILHAS[i]["preco"])
	return 0


## Compra (ou já tem). Retorna "" se deu certo, ou o motivo.
func comprar(tipo: String, i: int) -> String:
	if tipo == "pipa" and exclusiva(i) and not tem_pipa(i):
		return "Só para quem ganha o Campeonato"   # D-301
	if tipo == "pipa" and not na_loja(i) and not tem_pipa(i):
		return "Ultra Lendária: só pegando no céu"   # D-332
	if tipo != "pipa" and not na_loja_item(tipo, i) and (tipo == "linha" or not tem(tipo, i)):
		return "Ultra Lendária: só pegando no céu"   # D-333
	var p := preco(tipo, i)
	if p == 0:
		if not tem(tipo, i):
			_marcar(tipo, i)   # de graça
			salvar()
		return ""
	if kcoins < p:
		return "Faltam %s Kcoins" % kc(p - kcoins)
	kcoins -= p
	_marcar(tipo, i)
	if tipo == "linha":
		estoque[i] = int(estoque.get(i, 0)) + ROLO_JD   # D-274: um rolo de 1000 jardas
	salvar()
	return ""


func _marcar(tipo: String, i: int) -> void:
	match tipo:
		"pipa":
			pipas[i] = true
		"linha":
			linhas[i] = true
		"rabiola":
			rabiolas[i] = true
		"carretilha":
			carretilhas[i] = true


# ---------------- D-274: a carretilha ----------------

func capacidade() -> int:
	return int(CARRETILHAS[clampi(carretilha, 0, CARRETILHAS.size() - 1)]["jardas"])


## Jardas de uma linha: na mochila e na carretilha.
func jardas_da_linha(k: int) -> int:
	return int(estoque.get(k, 0)) + (int(carretel_jd) if carretel_tipo == k else 0)


## Põe a linha `k` na carretilha (a que estava volta para a mochila) e enche.
func carregar_linha(k: int) -> void:
	if carretel_tipo != k:
		if carretel_tipo >= 0 and carretel_jd >= 1.0:
			estoque[carretel_tipo] = int(estoque.get(carretel_tipo, 0)) + int(carretel_jd)
		carretel_tipo = k
		carretel_jd = 0.0
	recarregar()


## Enche a carretilha com a mesma linha que está nela, da mochila. Devolve as
## jardas que entraram.
func recarregar() -> int:
	if carretel_tipo < 0:
		return 0
	# D-356: com jardas quebradas (3999,6) o int() arredondava para baixo e
	# enchia 1 jd a mais: a carretilha mostrava 4001 / 4000
	var falta := maxi(int(floor(float(capacidade()) - carretel_jd + 0.001)), 0)
	var tem_jd := int(estoque.get(carretel_tipo, 0))
	var entra := mini(falta, tem_jd)
	if entra <= 0:
		return 0
	estoque[carretel_tipo] = tem_jd - entra
	carretel_jd = minf(carretel_jd + entra, float(capacidade()))
	salvar()
	return entra


## Dá para encher mais (tem espaço na carretilha e linha igual na mochila)?
func pode_recarregar() -> bool:
	return carretel_tipo >= 0 and carretel_jd < capacidade() - 0.5 and int(estoque.get(carretel_tipo, 0)) > 0


## Troca a carretilha (o que não cabe volta para a mochila) e enche.
func equipar_carretilha(i: int) -> void:
	if not carretilhas.has(i):
		return
	carretilha = i
	var cap := float(capacidade())
	if carretel_jd > cap and carretel_tipo >= 0:
		estoque[carretel_tipo] = int(estoque.get(carretel_tipo, 0)) + int(carretel_jd - cap)
		carretel_jd = cap
	recarregar()
	salvar()


## D-352: deu o nó numa avoada: a linha dela passa a ser sua. Entra na
## carretilha (até encher); o que não cabe vai para a mochila, na linha dela.
## Devolve as jardas que entraram na carretilha.
func ganhar_linha_da_avoada(jd: float, tipo: int) -> int:
	if jd <= 0.0:
		return 0
	var cabe := maxf(float(capacidade()) - carretel_jd, 0.0)
	var entra := minf(jd, cabe)
	carretel_jd += entra
	var sobra := int(round(jd - entra))
	if sobra > 0 and tipo >= 0:
		estoque[tipo] = int(estoque.get(tipo, 0)) + sobra
	salvar()
	return int(round(entra))


## Cortaram (ou arrebentou): a linha que foi junto com a pipa se perde.
func perder_linha(jd: float) -> void:
	carretel_jd = maxf(carretel_jd - maxf(jd, 0.0), 0.0)
	salvar()


## Metros que dá para mandar (a carretilha toda, até o limite no ar).
func max_linha_m() -> float:
	return minf(carretel_jd, MAX_NO_AR_JD) * M_POR_JARDA


func ganhar(q: int) -> void:
	kcoins += maxi(q, 0)
	ganhos_total += maxi(q, 0)
	salvar()


## Primeira vez no dia: o bônus. Devolve quanto ganhou (0 se já tinha ganhado).
func bonus_do_dia(hoje: String) -> int:
	if hoje == ultimo_dia:
		return 0
	ultimo_dia = hoje
	kcoins += BONUS_DO_DIA
	ganhos_total += BONUS_DO_DIA
	salvar()
	return BONUS_DO_DIA


static func hoje() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


# ---------------- XP, níveis e títulos (D-195; D-273: mais fácil) ----------------

const TITULOS := ["Moleque da laje", "Aprendiz de pipa", "Pipeiro de rua", "Tenteador", "Puxador",
	"Relozeiro", "Aparador", "Pega-avoada", "Cortador do bairro", "Brabo da laje",
	"Rei da laje", "Rei do bairro", "Mestre do relô", "Mestre do céu", "Fera do céu",
	"Lenda da comunidade", "Lenda do Rio", "Lenda do Brasil", "Lenda do céu", "Rei das pipas"]
var xp := 0


## XP para passar do nível n para o n+1 (n começa em 1): 60, 100, 140...
static func xp_do_nivel(n: int) -> int:
	return 60 + 40 * (n - 1)


static func nivel_de(total: int) -> int:
	var n := 1
	var resto := total
	while resto >= xp_do_nivel(n):
		resto -= xp_do_nivel(n)
		n += 1
	return n


## XP já feito dentro do nível atual.
static func xp_no_nivel(total: int) -> int:
	var n := 1
	var resto := total
	while resto >= xp_do_nivel(n):
		resto -= xp_do_nivel(n)
		n += 1
	return resto


static func titulo(n: int) -> String:
	return TITULOS[clampi(n - 1, 0, TITULOS.size() - 1)]


## Kcoins de presente ao chegar no nível n.
static func premio_do_nivel(n: int) -> int:
	return 50 + 10 * n


## Ganha XP; devolve true se subiu de nível (e já soma o prêmio do nível).
func ganhar_xp(q: int) -> bool:
	var antes := nivel_de(xp)
	xp += maxi(q, 0)
	var agora := nivel_de(xp)
	for n in range(antes + 1, agora + 1):
		kcoins += premio_do_nivel(n)
		ganhos_total += premio_do_nivel(n)
	salvar()
	return agora > antes


## D-285: na partida o jogo pede para juntar as gravações (cada gravação no
## iPhone mexe no armazenamento do navegador; num corte eram 3 ou 4 de uma vez
## e o jogo dava um tranco). Com `adiar`, salvar() só marca; quem chama grava
## com salvar_agora() de tempos em tempos e ao sair.
var adiar := false
var sujo := false


func salvar() -> void:
	if adiar:
		sujo = true
		return
	salvar_agora()


func salvar_agora() -> void:
	sujo = false
	var f := FileAccess.open(_arquivo, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"versao": VERSAO, "xp": xp, "kcoins": kcoins, "pipas": pipas.keys(), "linhas": linhas.keys(),
		"rabiolas": rabiolas.keys(), "rabiola": rabiola, "missoes": missoes, "ultimo_dia": ultimo_dia,
		"carretilhas": carretilhas.keys(), "carretilha": carretilha, "estoque": estoque,
		"carretel_tipo": carretel_tipo, "carretel_jd": carretel_jd, "ganhos_total": ganhos_total,
		"trofeus": trofeus, "campeonatos": campeonatos, "criacoes": criacoes, "criacao": criacao,
		"feira_dia": feira_dia, "feira_feitas": feira_feitas}))


func carregar() -> void:
	if not FileAccess.file_exists(_arquivo):
		return
	var f := FileAccess.open(_arquivo, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return
	xp = int(d.get("xp", 0))
	rabiola = int(d.get("rabiola", 0))
	if d.get("missoes") is Dictionary:
		missoes = d["missoes"]
	ultimo_dia = String(d.get("ultimo_dia", ""))
	var versao := int(d.get("versao", 0))
	if versao == 273:
		# D-274: a carteira da 0.100.0 (Kcoins sem jardas): cada linha sua vira
		# um rolo de 1000 jardas; a carretilha Compacta (carregada depois com a
		# linha que você usa, em _iniciar_economia)
		kcoins = int(d.get("kcoins", INICIAL))
		for k in d.get("pipas", []):
			pipas[int(k)] = true
		estoque.clear()
		carretel_tipo = -1
		carretel_jd = 0.0
		for k in d.get("linhas", []):
			linhas[int(k)] = true
			estoque[int(k)] = ROLO_JD
		for k in d.get("rabiolas", []):
			rabiolas[int(k)] = true
		migrou = true
		salvar()
		return
	if versao < 273:
		# carteira antiga (D-181/D-195: tudo liberado): começa com o kit, o
		# saldo inicial e um agrado por nível já feito
		kcoins = INICIAL + 30 * (nivel_de(xp) - 1)
		migrou = true
		for k in d.get("pipas", []):
			pipas[int(k)] = true   # a pipa e a linha que já usava ficam
		for k in d.get("linhas", []):
			linhas[int(k)] = true
			estoque[int(k)] = maxi(int(estoque.get(int(k), 0)), ROLO_JD)
		salvar()
		return
	kcoins = int(d.get("kcoins", INICIAL))
	for k in d.get("pipas", []):
		pipas[int(k)] = true
	for k in d.get("linhas", []):
		linhas[int(k)] = true
	for k in d.get("rabiolas", []):
		rabiolas[int(k)] = true
	carretilhas.clear()
	for k in d.get("carretilhas", [0]):
		carretilhas[int(k)] = true
	carretilhas[0] = true
	carretilha = int(d.get("carretilha", 0))
	estoque.clear()
	if d.get("estoque") is Dictionary:
		for k in d["estoque"]:
			estoque[int(k)] = int(d["estoque"][k])
	carretel_tipo = int(d.get("carretel_tipo", -1))
	ganhos_total = int(d.get("ganhos_total", 0))
	trofeus = int(d.get("trofeus", 0))
	campeonatos = int(d.get("campeonatos", 0))
	# D-334: as pipas que você montou
	criacoes.clear()
	var cr: Variant = d.get("criacoes", [])
	if cr is Array:
		for c in cr:
			if c is Dictionary and criacao_valida(c):
				criacoes.append(c)
	criacao = int(d.get("criacao", -1))
	feira_dia = String(d.get("feira_dia", ""))   # D-337
	feira_feitas.clear()
	for x in d.get("feira_feitas", []):
		feira_feitas.append(int(x))
	if criacao >= criacoes.size():
		criacao = -1
	carretel_jd = float(d.get("carretel_jd", 0.0))
	_caber_na_carretilha()   # D-356: quem já tinha 4001 / 4000 salvo


## D-356: nunca mais jardas na carretilha do que ela leva (o que passa volta
## para a mochila, como na troca de carretilha).
func _caber_na_carretilha() -> void:
	var cap := float(capacidade())
	if carretel_jd > cap:
		var sobra := int(floor(carretel_jd - cap + 0.001))
		if sobra > 0 and carretel_tipo >= 0:
			estoque[carretel_tipo] = int(estoque.get(carretel_tipo, 0)) + sobra
		carretel_jd = cap


## Som curtinho (gerado aqui, sem arquivo): duas notas subindo.
static func som_plim(notas := [880.0, 1318.5], dur := 0.11) -> AudioStreamWAV:
	var taxa := 22050
	var dados := PackedByteArray()
	for n in notas:
		var amostras := int(dur * taxa)
		for k in amostras:
			var t := float(k) / taxa
			var env := exp(-t * 18.0) * minf(1.0, t * 400.0)
			var v := sin(TAU * float(n) * t) * 0.6 + sin(TAU * float(n) * 2.0 * t) * 0.15
			var s := int(clampf(v * env, -1.0, 1.0) * 26000.0)
			dados.append(s & 0xFF)
			dados.append((s >> 8) & 0xFF)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.stereo = false
	w.data = dados
	return w


# ---------------- D-301: prêmio do Campeonato ----------------
const PREMIO_CAMPEAO := 3000
const PREMIO_PARTICIPOU := 300

## Fim do campeonato: quem ganhou leva os Kcoins, o troféu e a pipa
## exclusiva; quem perdeu leva um agrado por ter jogado até o fim. Devolve os
## Kcoins dados.
func premiar_campeonato(ganhou: bool) -> int:
	campeonatos += 1
	var q := PREMIO_CAMPEAO if ganhou else PREMIO_PARTICIPOU
	if ganhou:
		trofeus += 1
		var ex := pipa_exclusiva()
		if ex >= 0:
			pipas[ex] = true
	ganhar(q)
	salvar()
	return q
