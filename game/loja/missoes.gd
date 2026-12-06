class_name Missoes
extends RefCounted
## D-181: missões em sequência (3 abertas de cada vez). Cada uma conta um
## tipo de acontecimento do jogo; concluída, dá dinheiro e faz um "plim".

## [id, texto, tipo, meta, recompensa em centavos]
const LISTA := [
	["alto1", "Coloque a pipa no alto", "no_alto", 1, 50],
	["linha50", "Mande 50 m de linha", "linha_m", 50, 50],
	["tenteio10", "Dê 10 tenteios", "tenteio", 10, 50],
	["carinho1", "Faça carinho num cachorro", "carinho", 1, 30],
	["puxao5", "Dê 5 puxões", "puxao", 5, 50],
	["linha100", "Mande 100 m de linha", "linha_m", 100, 100],
	["corte1", "Corte uma pipa", "corte", 1, 100],
	["xepa1", "Pegue uma pipa avoada", "pegar", 1, 100],
	["compra_pipa", "Compre uma pipa na lojinha do Campo", "comprar_pipa", 1, 50],
	["aparo1", "Apare uma avoada", "aparar", 1, 150],
	["ar120", "Fique 2 minutos com a pipa no alto", "tempo_no_alto", 120, 100],
	["fatia1", "Fatie uma linha solta", "fatia", 1, 100],
	["compra_linha", "Compre uma linha na lojinha", "comprar_linha", 1, 50],
	["amarrar1", "Amarre na sua linha a linha de uma avoada", "amarrar", 1, 150],
	["corte3", "Corte 3 pipas", "corte", 3, 200],
	["linha200", "Mande 200 m de linha", "linha_m", 200, 200],
	["tenteio50", "Dê 50 tenteios", "tenteio", 50, 100],
	["compra_rabiola", "Compre uma rabiola na lojinha", "comprar_rabiola", 1, 50],
	["aparo3", "Apare 3 avoadas", "aparar", 3, 300],
	["carinho5", "Faça 5 carinhos em cachorros", "carinho", 5, 100],
	["ar300", "Fique 5 minutos com a pipa no alto", "tempo_no_alto", 300, 250],
	["corte10", "Corte 10 pipas", "corte", 10, 500],
]
const ABERTAS := 3

var feitas: Dictionary = {}       ## id -> true
var progresso: Dictionary = {}    ## id -> valor
var concluidas_agora: Array = []  ## [id, texto, recompensa] para a tela avisar


## As missões abertas agora (as 3 primeiras ainda não feitas).
func abertas() -> Array:
	var out: Array = []
	for m in LISTA:
		if not feitas.has(m[0]):
			out.append(m)
			if out.size() >= ABERTAS:
				break
	return out


## Soma um acontecimento (corte, tenteio...) nas missões abertas desse tipo.
func notar(tipo: String, quanto := 1.0) -> void:
	for m in abertas():
		if m[2] == tipo:
			progresso[m[0]] = float(progresso.get(m[0], 0.0)) + quanto
			_conferir(m)


## Valor atual (linha mandada): guarda o maior.
func medir(tipo: String, valor: float) -> void:
	for m in abertas():
		if m[2] == tipo and valor > float(progresso.get(m[0], 0.0)):
			progresso[m[0]] = valor
			_conferir(m)


func _conferir(m: Array) -> void:
	if float(progresso.get(m[0], 0.0)) >= float(m[3]) and not feitas.has(m[0]):
		feitas[m[0]] = true
		concluidas_agora.append([m[0], m[1], int(m[4])])


func texto_progresso(m: Array) -> String:
	var v := minf(float(progresso.get(m[0], 0.0)), float(m[3]))
	if m[2] == "tempo_no_alto":
		return "%d:%02d / %d:%02d" % [int(v) / 60, int(v) % 60, int(m[3]) / 60, int(m[3]) % 60]
	if m[2] == "linha_m":
		return "%d / %d m" % [int(v), int(m[3])]
	return "%d / %d" % [int(v), int(m[3])]


func para_salvar() -> Dictionary:
	return {"feitas": feitas.keys(), "progresso": progresso}


func carregar(d: Dictionary) -> void:
	for k in d.get("feitas", []):
		feitas[String(k)] = true
	if d.get("progresso") is Dictionary:
		for k in d["progresso"]:
			progresso[String(k)] = float(d["progresso"][k])
