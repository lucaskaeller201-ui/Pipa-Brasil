class_name Economia
extends RefCounted
## D-181: dinheiro do jogo (de mentira), o que você já tem e os preços da
## lojinha do Campo. Pipa R$ 0,70; linha mais cara quanto mais corta ou
## protege (números do jogo, como no Manda Busca). Fica guardado no aparelho.

const Estilos := preload("res://game/views/estilos_pipa.gd")
const ARQUIVO := "user://carteira.json"
const INICIAL := 200            ## centavos para começar (R$ 2,00)
const PRECO_PIPA := 70          ## centavos: cada pipa R$ 0,70
const PIPAS_GRATIS := 12        ## as primeiras pipas da lista já são suas

var centavos := INICIAL
var pipas: Dictionary = {}      ## índice do estilo -> true (comprada)
var linhas: Dictionary = {}     ## índice da linha -> true
var rabiolas: Dictionary = {0: true, 1: true}
var rabiola := 0                ## a rabiola que você usa (0 = a da pipa)
var missoes: Dictionary = {}    ## guardado pelas Missões
var _arquivo := ARQUIVO


func _init(arquivo := ARQUIVO) -> void:
	_arquivo = arquivo


static func reais(c: int) -> String:
	return "R$ %d,%02d" % [c / 100, c % 100]


## Preço de uma linha (centavos): grátis as normais; sobe com o corte e a
## proteção (resistência).
static func preco_linha(k: int) -> int:
	var l: Dictionary = Estilos.LINHAS[k]
	var res := float(l["resistencia"])
	var corte := float(l.get("corte", 1.0))
	if res <= 1.0 and corte <= 1.0:
		return 0
	return int(round((maxf(res, 1.0) + maxf(corte, 1.0) - 2.0) * 1500.0 / 5.0) * 5.0) + 200


static func preco_rabiola(k: int) -> int:
	return int((Estilos.RABIOLAS[k] as Dictionary).get("preco", 0))


## D-195: o Lucas tirou o dinheiro: tudo liberado (pipas, linhas,
## rabiolas). No lugar, XP e níveis com título (abaixo).
const GRATIS := true


func tem_pipa(i: int) -> bool:
	return GRATIS or i < PIPAS_GRATIS or pipas.has(i)


func tem_linha(k: int) -> bool:
	return GRATIS or preco_linha(k) == 0 or linhas.has(k)


func tem_rabiola(k: int) -> bool:
	return GRATIS or preco_rabiola(k) == 0 or rabiolas.has(k)


# ---------------- D-195: XP, níveis e títulos ----------------

const TITULOS := ["Moleque da laje", "Aprendiz de pipa", "Pipeiro de rua", "Tenteador",
	"Relozeiro", "Aparador", "Cortador do bairro", "Rei da laje", "Mestre do céu", "Lenda do céu"]
var xp := 0


## XP para passar do nível n para o n+1 (n começa em 1): 100, 150, 200...
static func xp_do_nivel(n: int) -> int:
	return 100 + 50 * (n - 1)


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


## Ganha XP; devolve true se subiu de nível.
func ganhar_xp(q: int) -> bool:
	var antes := nivel_de(xp)
	xp += maxi(q, 0)
	salvar()
	return nivel_de(xp) > antes


func preco(tipo: String, i: int) -> int:
	match tipo:
		"pipa":
			return 0 if tem_pipa(i) else PRECO_PIPA
		"linha":
			return 0 if tem_linha(i) else preco_linha(i)
		"rabiola":
			return 0 if tem_rabiola(i) else preco_rabiola(i)
	return 0


## Compra (ou já tem). Retorna "" se deu certo, ou o motivo.
func comprar(tipo: String, i: int) -> String:
	var p := preco(tipo, i)
	if p == 0:
		return ""
	if centavos < p:
		return "Falta %s" % reais(p - centavos)
	centavos -= p
	match tipo:
		"pipa":
			pipas[i] = true
		"linha":
			linhas[i] = true
		"rabiola":
			rabiolas[i] = true
	salvar()
	return ""


func ganhar(c: int) -> void:
	centavos += c
	salvar()


func salvar() -> void:
	var f := FileAccess.open(_arquivo, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"xp": xp, "centavos": centavos, "pipas": pipas.keys(), "linhas": linhas.keys(),
		"rabiolas": rabiolas.keys(), "rabiola": rabiola, "missoes": missoes}))


func carregar() -> void:
	if not FileAccess.file_exists(_arquivo):
		return
	var f := FileAccess.open(_arquivo, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return
	centavos = int(d.get("centavos", INICIAL))
	for k in d.get("pipas", []):
		pipas[int(k)] = true
	for k in d.get("linhas", []):
		linhas[int(k)] = true
	for k in d.get("rabiolas", []):
		rabiolas[int(k)] = true
	rabiola = int(d.get("rabiola", 0))
	xp = int(d.get("xp", 0))
	if d.get("missoes") is Dictionary:
		missoes = d["missoes"]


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
