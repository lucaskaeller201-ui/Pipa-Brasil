class_name Bobina
extends RefCounted
## D-309: a linha enrolada na carretilha, volta por volta (só desenho e
## contagem; a física não muda). A carretilha guarda camadas de linha, da
## mais funda até a de cima, cada uma com a sua cor e os metros. A linha que
## está fora (da mão até a pipa) também é contada, da mão para fora. Recolher
## põe por cima da carretilha a linha que entra (a da mão); mandar linha tira
## de cima. Amarrar uma avoada: a linha de fora passa a ser a dela; recolhendo,
## as voltas dela vão entrando por cima da sua, e ficam lá até saírem de novo
## (e se perderem num corte).

## m de linha por volta numa camada: a volta tem ~2πr (r ≈ 10 cm)
const METROS_POR_VOLTA := 0.65
## voltas lado a lado numa camada (de uma lateral à outra)
const VOLTAS_POR_CAMADA := 140
const CAMADA_M := METROS_POR_VOLTA * VOLTAS_POR_CAMADA

var camadas: Array = []   ## [{"cor": Color, "cores": Array, "m": float}], do fundo para cima
var fora: Array = []      ## [{"cor", "cores", "m"}], da mão para a pipa
var capacidade := 914.0   ## m (1000 jardas)


func _init(cor := Color(0.9, 0.9, 0.9), cores: Array = [], metros := 914.0, cap := 914.0) -> void:
	capacidade = maxf(cap, 1.0)
	camadas = [{"cor": cor, "cores": cores, "m": maxf(metros, 0.0)}]


func na_carretilha() -> float:
	var t := 0.0
	for c in camadas:
		t += float(c["m"])
	return t


func do_lado_de_fora() -> float:
	var t := 0.0
	for c in fora:
		t += float(c["m"])
	return t


## Mandou linha: sai de cima da carretilha para a mão.
func soltar(m: float) -> void:
	while m > 1e-6 and not camadas.is_empty():
		var topo: Dictionary = camadas[camadas.size() - 1]
		var tira := minf(m, float(topo["m"]))
		_por_na_frente(fora, topo, tira)
		topo["m"] = float(topo["m"]) - tira
		m -= tira
		if float(topo["m"]) <= 1e-6:
			camadas.pop_back()


## Recolheu linha: a da mão entra por cima da carretilha.
func recolher(m: float) -> void:
	while m > 1e-6 and not fora.is_empty():
		var mao: Dictionary = fora[0]
		var tira := minf(m, float(mao["m"]))
		_por_em_cima(mao, tira)
		mao["m"] = float(mao["m"]) - tira
		m -= tira
		if float(mao["m"]) <= 1e-6:
			fora.pop_front()


## Recolheu tudo o que estava fora (a pipa chegou na mão).
func recolher_tudo() -> void:
	recolher(do_lado_de_fora() + 1.0)


## A linha de fora ficou com `resta` m (cortaram): o resto, do lado da pipa,
## foi embora com ela.
func perder_alem_de(resta: float) -> void:
	var soma := 0.0
	var nova: Array = []
	for c in fora:
		if soma >= resta:
			break
		var m := minf(float(c["m"]), resta - soma)
		nova.append({"cor": c["cor"], "cores": c["cores"], "m": m})
		soma += m
	fora = nova


## Deu o nó numa avoada: a linha de fora agora é a dela (a sua continua na
## carretilha); recolhendo, ela entra por cima.
func amarrar(cor: Color, cores: Array, metros: float) -> void:
	fora = [{"cor": cor, "cores": cores, "m": maxf(metros, 0.0)}]


## Recarregou: linha nova por cima.
func carregar(cor: Color, cores: Array, metros: float) -> void:
	_por_em_cima({"cor": cor, "cores": cores}, metros)


## Para o desenho: cor da camada de cima, quanto dela cobre a de baixo (0..1,
## de uma lateral para a outra, em voltas inteiras), cor da de baixo e o
## quanto a carretilha está cheia (0..1).
func desenho() -> Dictionary:
	var total := na_carretilha()
	var cheia := clampf(total / capacidade, 0.0, 1.0)
	if camadas.is_empty():
		return {"cor": Color(0.5, 0.5, 0.5), "cores": [], "cobre": 1.0, "cor_baixo": Color(0.5, 0.5, 0.5), "cores_baixo": [], "cheia": 0.0}
	var topo: Dictionary = camadas[camadas.size() - 1]
	# menos de uma camada inteira por cima: aparecem as voltas dela e, ao
	# lado, a camada de baixo
	var cobre := 1.0
	var baixo: Dictionary = topo
	if float(topo["m"]) < CAMADA_M and camadas.size() >= 2:
		cobre = clampf(ceilf(float(topo["m"]) / METROS_POR_VOLTA) / VOLTAS_POR_CAMADA, 0.0, 1.0)
		baixo = camadas[camadas.size() - 2]
	return {"cor": topo["cor"], "cores": topo["cores"], "cobre": cobre, "cor_baixo": baixo["cor"], "cores_baixo": baixo["cores"], "cheia": cheia}


static func _mesma(a: Dictionary, cor: Color, cores: Array) -> bool:
	return (a["cor"] as Color).is_equal_approx(cor) and (a["cores"] as Array) == cores


func _por_em_cima(de: Dictionary, m: float) -> void:
	if m <= 0.0:
		return
	if not camadas.is_empty() and _mesma(camadas[camadas.size() - 1], de["cor"], de["cores"]):
		camadas[camadas.size() - 1]["m"] = float(camadas[camadas.size() - 1]["m"]) + m
	else:
		camadas.append({"cor": de["cor"], "cores": de["cores"], "m": m})


static func _por_na_frente(lista: Array, de: Dictionary, m: float) -> void:
	if m <= 0.0:
		return
	if not lista.is_empty() and _mesma(lista[0], de["cor"], de["cores"]):
		lista[0]["m"] = float(lista[0]["m"]) + m
	else:
		lista.push_front({"cor": de["cor"], "cores": de["cores"], "m": m})
