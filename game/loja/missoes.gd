class_name Missoes
extends RefCounted
## D-181: missões em sequência (3 abertas de cada vez). Cada uma conta um
## tipo de acontecimento do jogo; concluída, dá XP e faz um "plim".
## D-195: sem dinheiro; a recompensa é XP (as de comprar viraram outras).

## [id, texto, tipo, meta, recompensa em XP]
const LISTA := [
	["alto1", "Coloque a pipa no alto", "no_alto", 1, 50],
	["linha50", "Mande 50 m de linha", "linha_m", 50, 50],
	["tenteio10", "Dê 10 tenteios", "tenteio", 10, 50],
	["carinho1", "Faça carinho num cachorro", "carinho", 1, 30],
	["puxao5", "Dê 5 puxões", "puxao", 5, 50],
	["linha100", "Mande 100 m de linha", "linha_m", 100, 100],
	["corte1", "Corte uma pipa", "corte", 1, 100],
	["xepa1", "Pegue uma pipa avoada", "pegar", 1, 100],
	["tenteio25", "Dê 25 tenteios", "tenteio", 25, 50],
	["aparo1", "Apare uma avoada", "aparar", 1, 150],
	["ar120", "Fique 2 minutos com a pipa no alto", "tempo_no_alto", 120, 100],
	["fatia1", "Fatie uma linha solta", "fatia", 1, 100],
	["xepa3", "Pegue 3 pipas avoadas", "pegar", 3, 150],
	["amarrar1", "Amarre na sua linha a linha de uma avoada", "amarrar", 1, 150],
	["corte3", "Corte 3 pipas", "corte", 3, 200],
	["linha200", "Mande 200 m de linha", "linha_m", 200, 200],
	["tenteio50", "Dê 50 tenteios", "tenteio", 50, 100],
	["fatia3", "Fatie 3 linhas soltas", "fatia", 3, 150],
	["aparo3", "Apare 3 avoadas", "aparar", 3, 300],
	["carinho5", "Faça 5 carinhos em cachorros", "carinho", 5, 100],
	["ar300", "Fique 5 minutos com a pipa no alto", "tempo_no_alto", 300, 250],
	["corte10", "Corte 10 pipas", "corte", 10, 500],
	["linha300", "Mande 300 m de linha", "linha_m", 300, 300],
	["aparo10", "Apare 10 avoadas", "aparar", 10, 600],
	["ar900", "Fique 15 minutos com a pipa no alto", "tempo_no_alto", 900, 600],
	["corte25", "Corte 25 pipas", "corte", 25, 1000],
	["corte50", "Corte 50 pipas", "corte", 50, 2000],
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
