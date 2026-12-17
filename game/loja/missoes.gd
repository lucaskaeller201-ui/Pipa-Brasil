class_name Missoes
extends RefCounted
## D-181: missões em sequência; cada uma conta um tipo de acontecimento do
## jogo; concluída, dá XP e faz um "plim".
## D-195: sem dinheiro; a recompensa era só XP.
## D-273: com os Kcoins de volta, cada missão dá XP e Kcoins; a lista ficou
## bem maior (~60, 4 abertas de cada vez) e todo dia tem 3 missões diárias
## (sorteadas pela data: as mesmas o dia todo), com um bônus por fazer as 3.

## [id, texto, tipo, meta, XP, Kcoins]
const LISTA := [
	["alto1", "Coloque a pipa no alto", "no_alto", 1, 40, 50],
	["linha50", "Mande 50 m de linha", "linha_m", 50, 40, 40],
	["tenteio10", "Dê 10 tenteios", "tenteio", 10, 40, 40],
	["loja1", "Compre uma pipa na loja", "comprar_pipa", 1, 50, 60],
	["puxao5", "Dê 5 puxões", "puxao", 5, 40, 40],
	["carinho1", "Faça carinho num cachorro", "carinho", 1, 30, 30],
	["linha100", "Mande 100 m de linha", "linha_m", 100, 60, 60],
	["corte1", "Corte uma pipa", "corte", 1, 80, 80],
	["xepa1", "Pegue uma pipa avoada", "pegar", 1, 80, 80],
	["tenteio25", "Dê 25 tenteios", "tenteio", 25, 50, 50],
	["aparo1", "Apare uma avoada", "aparar", 1, 100, 100],
	["ar120", "Fique 2 minutos com a pipa no alto", "tempo_no_alto", 120, 80, 80],
	["rabiola1", "Compre uma rabiola", "comprar_rabiola", 1, 40, 50],
	["fatia1", "Fatie uma linha solta", "fatia", 1, 80, 80],
	["alto5", "Coloque a pipa no alto 5 vezes", "no_alto", 5, 80, 80],
	["xepa3", "Pegue 3 pipas avoadas", "pegar", 3, 120, 120],
	["amarrar1", "Amarre na sua linha a linha de uma avoada", "amarrar", 1, 120, 120],
	["corte3", "Corte 3 pipas", "corte", 3, 150, 150],
	["linha200", "Mande 200 m de linha", "linha_m", 200, 150, 150],
	["linhaloja1", "Compre uma linha nova", "comprar_linha", 1, 60, 80],
	["tenteio50", "Dê 50 tenteios", "tenteio", 50, 80, 80],
	["puxao25", "Dê 25 puxões", "puxao", 25, 80, 80],
	["fatia3", "Fatie 3 linhas soltas", "fatia", 3, 120, 120],
	["aparo3", "Apare 3 avoadas", "aparar", 3, 200, 200],
	["carinho5", "Faça 5 carinhos em cachorros", "carinho", 5, 80, 80],
	["ar300", "Fique 5 minutos com a pipa no alto", "tempo_no_alto", 300, 200, 200],
	["nivel5", "Chegue ao nível 5", "nivel", 5, 100, 200],
	["corte5", "Corte 5 pipas", "corte", 5, 200, 200],
	["alto10", "Coloque a pipa no alto 10 vezes", "no_alto", 10, 120, 120],
	["xepa5", "Pegue 5 pipas avoadas", "pegar", 5, 200, 200],
	["loja3", "Compre 3 pipas na loja", "comprar_pipa", 3, 120, 150],
	["carretilha1", "Compre uma carretilha maior", "comprar_carretilha", 1, 150, 150],
	["linha300", "Mande 300 m de linha", "linha_m", 300, 250, 250],
	["corte10", "Corte 10 pipas", "corte", 10, 400, 400],
	["aparo5", "Apare 5 avoadas", "aparar", 5, 300, 300],
	["tenteio100", "Dê 100 tenteios", "tenteio", 100, 150, 150],
	["amarrar3", "Amarre 3 avoadas na sua linha", "amarrar", 3, 250, 250],
	["ar600", "Fique 10 minutos com a pipa no alto", "tempo_no_alto", 600, 300, 300],
	["nivel10", "Chegue ao nível 10", "nivel", 10, 200, 400],
	["fatia5", "Fatie 5 linhas soltas", "fatia", 5, 200, 200],
	["puxao50", "Dê 50 puxões", "puxao", 50, 120, 120],
	["corte15", "Corte 15 pipas", "corte", 15, 500, 500],
	["xepa10", "Pegue 10 pipas avoadas", "pegar", 10, 400, 400],
	["alto20", "Coloque a pipa no alto 20 vezes", "no_alto", 20, 200, 200],
	["aparo10", "Apare 10 avoadas", "aparar", 10, 500, 500],
	["carinho10", "Faça 10 carinhos em cachorros", "carinho", 10, 120, 120],
	["ar900", "Fique 15 minutos com a pipa no alto", "tempo_no_alto", 900, 400, 400],
	["corte25", "Corte 25 pipas", "corte", 25, 800, 800],
	["loja5", "Compre 5 pipas na loja", "comprar_pipa", 5, 200, 300],
	["tenteio250", "Dê 250 tenteios", "tenteio", 250, 300, 300],
	["nivel15", "Chegue ao nível 15", "nivel", 15, 400, 600],
	["xepa20", "Pegue 20 pipas avoadas", "pegar", 20, 600, 600],
	["aparo20", "Apare 20 avoadas", "aparar", 20, 800, 800],
	["corte50", "Corte 50 pipas", "corte", 50, 1500, 1500],
	["ar1800", "Fique 30 minutos com a pipa no alto", "tempo_no_alto", 1800, 800, 800],
	["amarrar10", "Amarre 10 avoadas na sua linha", "amarrar", 10, 600, 600],
	["corte100", "Corte 100 pipas", "corte", 100, 3000, 3000],
	["nivel20", "Chegue ao nível 20", "nivel", 20, 1000, 2000],
]
const ABERTAS := 4

## Diárias: [tipo, meta, texto (com %d), XP, Kcoins]
const DIARIAS := [
	["corte", 3, "Corte %d pipas", 120, 120],
	["tenteio", 40, "Dê %d tenteios", 60, 80],
	["tempo_no_alto", 180, "Fique %d minutos com a pipa no alto", 80, 100],
	["pegar", 2, "Pegue %d pipas avoadas", 100, 100],
	["aparar", 1, "Apare %d avoada", 100, 120],
	["linha_m", 150, "Mande %d m de linha", 60, 80],
	["puxao", 20, "Dê %d puxões", 60, 60],
	["carinho", 3, "Faça %d carinhos em cachorros", 40, 60],
	["fatia", 1, "Fatie %d linha solta", 80, 100],
	["no_alto", 3, "Coloque a pipa no alto %d vezes", 60, 80],
	["amarrar", 1, "Amarre %d avoada na sua linha", 80, 100],
]
const N_DIARIAS := 3
const BONUS_DIARIAS := [60, 150]   ## XP e Kcoins por fazer as 3 do dia

var feitas: Dictionary = {}       ## id -> true
var progresso: Dictionary = {}    ## id -> valor
## [id, texto, XP, Kcoins, diária?] para a tela avisar
var concluidas_agora: Array = []
var dia := ""                     ## "aaaa-mm-dd" das diárias de agora
var diarias: Array = []           ## índices em DIARIAS
var prog_d: Dictionary = {}       ## índice -> valor
var feitas_d: Dictionary = {}     ## índice -> true
var bonus_d := false
## D-276: o total de cada acontecimento desde o começo (o perfil mostra) e o
## maior valor medido (linha mandada)
var totais: Dictionary = {}
var maximos: Dictionary = {}


## As missões abertas agora (as primeiras ainda não feitas).
func abertas() -> Array:
	var out: Array = []
	for m in LISTA:
		if not feitas.has(m[0]):
			out.append(m)
			if out.size() >= ABERTAS:
				break
	return out


## Troca as diárias quando muda o dia (sorteio pela data: o dia todo iguais).
func atualizar_dia(hoje: String) -> void:
	if hoje == dia and diarias.size() == N_DIARIAS:
		return
	dia = hoje
	diarias.clear()
	prog_d.clear()
	feitas_d.clear()
	bonus_d = false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(hoje)
	var tipos := {}
	var tentativas := 0
	while diarias.size() < N_DIARIAS and tentativas < 100:
		tentativas += 1
		var k := rng.randi() % DIARIAS.size()
		var tipo := String(DIARIAS[k][0])
		if tipos.has(tipo):
			continue
		tipos[tipo] = true
		diarias.append(k)


static func texto_diaria(k: int) -> String:
	var d: Array = DIARIAS[k]
	var meta := int(d[1])
	if String(d[0]) == "tempo_no_alto":
		meta = meta / 60
	return String(d[2]) % meta


## Soma um acontecimento (corte, tenteio...) nas missões abertas desse tipo.
func notar(tipo: String, quanto := 1.0) -> void:
	totais[tipo] = float(totais.get(tipo, 0.0)) + quanto
	for m in abertas():
		if m[2] == tipo:
			progresso[m[0]] = float(progresso.get(m[0], 0.0)) + quanto
			_conferir(m)
	for k in diarias:
		if String(DIARIAS[k][0]) == tipo and not feitas_d.has(k):
			prog_d[k] = float(prog_d.get(k, 0.0)) + quanto
			_conferir_d(k)


## Valor atual (linha mandada, nível): guarda o maior.
func medir(tipo: String, valor: float) -> void:
	if valor > float(maximos.get(tipo, 0.0)):
		maximos[tipo] = valor
	for m in abertas():
		if m[2] == tipo and valor > float(progresso.get(m[0], 0.0)):
			progresso[m[0]] = valor
			_conferir(m)
	for k in diarias:
		if String(DIARIAS[k][0]) == tipo and not feitas_d.has(k) and valor > float(prog_d.get(k, 0.0)):
			prog_d[k] = valor
			_conferir_d(k)


func _conferir(m: Array) -> void:
	if float(progresso.get(m[0], 0.0)) >= float(m[3]) and not feitas.has(m[0]):
		feitas[m[0]] = true
		concluidas_agora.append([m[0], m[1], int(m[4]), int(m[5]), false])


func _conferir_d(k: int) -> void:
	var d: Array = DIARIAS[k]
	if float(prog_d.get(k, 0.0)) >= float(d[1]) and not feitas_d.has(k):
		feitas_d[k] = true
		concluidas_agora.append(["diaria_%d" % k, "Diária: " + texto_diaria(k), int(d[3]), int(d[4]), true])
		if feitas_d.size() >= N_DIARIAS and not bonus_d:
			bonus_d = true
			concluidas_agora.append(["diarias_todas", "Todas as diárias de hoje!", BONUS_DIARIAS[0], BONUS_DIARIAS[1], true])


func texto_progresso(m: Array) -> String:
	var v := minf(float(progresso.get(m[0], 0.0)), float(m[3]))
	return _texto(String(m[2]), v, float(m[3]))


func texto_progresso_d(k: int) -> String:
	var d: Array = DIARIAS[k]
	return _texto(String(d[0]), minf(float(prog_d.get(k, 0.0)), float(d[1])), float(d[1]))


static func _texto(tipo: String, v: float, meta: float) -> String:
	if tipo == "tempo_no_alto":
		return "%d:%02d / %d:%02d" % [int(v) / 60, int(v) % 60, int(meta) / 60, int(meta) % 60]
	if tipo == "linha_m":
		return "%d / %d m" % [int(v), int(meta)]
	return "%d / %d" % [int(v), int(meta)]


func para_salvar() -> Dictionary:
	return {"feitas": feitas.keys(), "progresso": progresso, "dia": dia, "diarias": diarias,
		"prog_d": prog_d, "feitas_d": feitas_d.keys(), "bonus_d": bonus_d, "totais": totais, "maximos": maximos}


func carregar(d: Dictionary) -> void:
	for k in d.get("feitas", []):
		feitas[String(k)] = true
	if d.get("progresso") is Dictionary:
		for k in d["progresso"]:
			progresso[String(k)] = float(d["progresso"][k])
	dia = String(d.get("dia", ""))
	diarias.clear()
	for k in d.get("diarias", []):
		diarias.append(int(k))
	if d.get("prog_d") is Dictionary:
		for k in d["prog_d"]:
			prog_d[int(k)] = float(d["prog_d"][k])
	for k in d.get("feitas_d", []):
		feitas_d[int(k)] = true
	bonus_d = bool(d.get("bonus_d", false))
	if d.get("totais") is Dictionary:
		for k in d["totais"]:
			totais[String(k)] = float(d["totais"][k])
	if d.get("maximos") is Dictionary:
		for k in d["maximos"]:
			maximos[String(k)] = float(d["maximos"][k])
