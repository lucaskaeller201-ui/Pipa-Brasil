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
	["rara1", "Pegue uma pipa rara", "pegar_rara", 1, 150, 250],   # D-329
	["amarrar1", "Amarre na sua linha a linha de uma avoada", "amarrar", 1, 120, 120],
	["corte3", "Corte 3 pipas", "corte", 3, 150, 150],
	["chefe1", "Corte o Dono do Bairro", "corte_chefe", 1, 150, 200],   # D-329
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
	["chefe3", "Corte o Dono do Bairro 3 vezes", "corte_chefe", 3, 400, 500],   # D-329
	["xepa10", "Pegue 10 pipas avoadas", "pegar", 10, 400, 400],
	["rara3", "Pegue 3 pipas raras", "pegar_rara", 3, 400, 600],   # D-329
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
	# D-333: raridades
	["corte_rara3", "Corte 3 pipas raras", "corte_rara", 3, 300, 400],
	["raro600", "Fique 10 minutos no alto com uma pipa Épica ou mais rara", "tempo_raro", 600, 300, 300],
	["ultimate1", "Pegue uma pipa Ultimate ou Ultra Lendária", "pegar_ultimate", 1, 500, 800],
	["corte_rara15", "Corte 15 pipas raras", "corte_rara", 15, 800, 1200],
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
	["corte_chefe", 1, "Corte o Dono do Bairro %d vez", 120, 150],   # D-329
	["corte_rara", 1, "Corte %d pipa rara", 100, 150],   # D-333
	["tempo_raro", 300, "Fique %d minutos no alto com pipa Épica ou mais rara", 80, 100],   # D-333
	["turma_toda", 1, "Corte uma turma inteira (%d vez)", 150, 200],   # D-334
]
const N_DIARIAS := 3
const BONUS_DIARIAS := [60, 150]   ## XP e Kcoins por fazer as 3 do dia

## D-279: DESAFIO DA SEMANA: 8 metas maiores sorteadas pela semana (de
## segunda a domingo), cada uma com Kcoins; fazendo as 8, o prêmio final.
## [tipo, meta, texto (com %d), Kcoins]
const SEMANAIS := [
	["corte", 20, "Corte %d pipas", 250],
	["aparar", 8, "Apare %d avoadas", 220],
	["pegar", 8, "Pegue %d pipas avoadas", 200],
	["tempo_no_alto", 1800, "Fique %d minutos com a pipa no alto", 220],
	["tenteio", 300, "Dê %d tenteios", 150],
	["puxao", 150, "Dê %d puxões", 150],
	["no_alto", 15, "Coloque a pipa no alto %d vezes", 150],
	["linha_m", 400, "Mande %d m de linha", 180],
	["fatia", 5, "Fatie %d linhas soltas", 200],
	["amarrar", 4, "Amarre %d avoadas na sua linha", 200],
	["carinho", 10, "Faça %d carinhos em cachorros", 120],
	["comprar_pipa", 2, "Compre %d pipas na loja", 150],
	["pegar_rara", 2, "Pegue %d pipas raras", 250],   # D-329
	["corte_chefe", 3, "Corte o Dono do Bairro %d vezes", 250],   # D-329
	["corte_rara", 5, "Corte %d pipas raras", 250],   # D-333
	["pegar_ultimate", 1, "Pegue %d pipa Ultimate ou Ultra Lendária", 400],   # D-333
]
const N_SEMANAIS := 8
const PREMIO_SEMANA := [400, 2000]   ## XP e Kcoins por fazer as 8

## D-279: CONQUISTAS: metas grandes de toda a carreira, com prêmio para
## resgatar. [id, nome, descrição, fonte, meta, Kcoins, XP]
## fonte: "t:x" = total do acontecimento x; "m:linha_m" = maior linha (m);
## "nivel", "pipas" (na mochila), "missoes" (feitas), "ganhos" (Kcoins ganhos)
const CONQUISTAS := [
	["c_alto1", "Primeira no céu", "Coloque a pipa no alto", "t:no_alto", 1, 50, 30],
	["c_corte1", "Batismo de corte", "Corte 1 pipa", "t:corte", 1, 100, 50],
	["c_corte25", "Cortador de primeira", "Corte 25 pipas", "t:corte", 25, 300, 100],
	["c_corte100", "Cem no céu", "Corte 100 pipas", "t:corte", 100, 800, 200],
	["c_corte500", "Tesoura do bairro", "Corte 500 pipas", "t:corte", 500, 2000, 400],
	["c_corte1000", "Dono do relô", "Corte 1.000 pipas", "t:corte", 1000, 4000, 800],
	["c_aparo10", "Mão boa", "Apare 10 avoadas", "t:aparar", 10, 300, 100],
	["c_aparo100", "Rede de aparador", "Apare 100 avoadas", "t:aparar", 100, 1500, 300],
	["c_pega10", "Corredor de avoada", "Pegue 10 pipas avoadas", "t:pegar", 10, 300, 100],
	["c_pega50", "Pé na rua", "Pegue 50 pipas avoadas", "t:pegar", 50, 1000, 250],
	["c_fatia10", "Faxina no céu", "Fatie 10 linhas soltas", "t:fatia", 10, 300, 100],
	["c_no10", "Nó de marinheiro", "Amarre 10 avoadas na sua linha", "t:amarrar", 10, 400, 120],
	["c_ar1h", "Uma hora de céu", "Fique 1 hora com a pipa no alto (somando)", "t:tempo_no_alto", 3600, 500, 150],
	["c_ar5h", "Morador do céu", "Fique 5 horas com a pipa no alto (somando)", "t:tempo_no_alto", 18000, 1500, 300],
	["c_linha500", "Linha comprida", "Mande 500 jardas de linha", "m:linha_m", 457, 300, 100],
	["c_linha1000", "Mil jardas no ar", "Mande 1.000 jardas de linha", "m:linha_m", 914, 800, 200],
	["c_tenteio1000", "Pulso firme", "Dê 1.000 tenteios", "t:tenteio", 1000, 500, 150],
	["c_carinho10", "Patinha amiga", "Faça 10 carinhos em cachorros", "t:carinho", 10, 150, 50],
	["c_pipas30", "Coleção de pipas", "Tenha 30 pipas na mochila", "pipas", 30, 500, 150],
	["c_pipas80", "Museu da pipa", "Tenha 80 pipas na mochila", "pipas", 80, 1500, 300],
	["c_missoes20", "Missão dada", "Faça 20 missões", "missoes", 20, 400, 120],
	["c_missoes_todas", "Tudo cumprido", "Faça todas as missões", "missoes", 66, 2000, 400],   # D-329: 62 (eram 58); D-333: 66
	["c_chefe1", "Derrubou o Dono", "Corte o Dono do Bairro", "t:corte_chefe", 1, 300, 100],   # D-329
	["c_chefe25", "Novo dono do bairro", "Corte o Dono do Bairro 25 vezes", "t:corte_chefe", 25, 1500, 300],
	["c_rara10", "Caçador de raras", "Pegue 10 pipas raras", "t:pegar_rara", 10, 1000, 250],
	# D-333: raridades e o ÁLBUM (meta 0: a quantidade de pipas da raridade;
	# completar dá também o título do álbum)
	["c_ultra1", "Ultra no bolso", "Pegue uma pipa Ultra Lendária no céu", "t:pegar_ultra", 1, 2000, 400],
	["c_corte_rara25", "Caçador de lendas", "Corte 25 pipas raras", "t:corte_rara", 25, 1500, 300],
	["c_album0", "Álbum: Comuns", "Tenha todas as pipas Comuns · título Colecionador de pipas", "album:0", 0, 500, 150],
	["c_album1", "Álbum: Raras", "Tenha todas as pipas Raras · título Caçador de raras", "album:1", 0, 800, 200],
	["c_album2", "Álbum: Épicas", "Tenha todas as pipas Épicas · título Colecionador épico", "album:2", 0, 1500, 300],
	["c_album3", "Álbum: Lendárias", "Tenha todas as pipas Lendárias · título Guardião lendário", "album:3", 0, 3000, 500],
	["c_album4", "Álbum: Ultimate", "Tenha todas as pipas Ultimate · título Mestre Ultimate", "album:4", 0, 5000, 800],
	["c_album5", "Álbum: Ultra Lendárias", "Tenha todas as Ultra Lendárias · título Ultra Lendário", "album:5", 0, 10000, 1500],
	["c_turma10", "Desmanchou o bonde", "Corte uma turma inteira 10 vezes", "t:turma_toda", 10, 1500, 300],   # D-334
	["c_liga1", "Campeão da liga", "Termine a Liga da Semana em 1º lugar", "t:liga_campeao", 1, 1000, 300],   # D-334
	["c_semana1", "Semana completa", "Complete um desafio da semana", "t:semana", 1, 500, 150],
	["c_nivel10", "Subindo a escada", "Chegue ao nível 10", "nivel", 10, 500, 150],
	["c_nivel20", "Topo da escada", "Chegue ao nível 20", "nivel", 20, 3000, 0],
	["c_ganhos10k", "Cofrinho cheio", "Ganhe 10.000 Kcoins", "ganhos", 10000, 1000, 200],
]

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
## D-279: semana (número da semana) e as 8 metas dela; conquistas resgatadas
var semana := -1
var semanais: Array = []
var prog_s: Dictionary = {}
var feitas_s: Dictionary = {}
var premio_s := false
var resgatadas: Dictionary = {}
## D-334: LIGA DA SEMANA: você e 9 bots, somando pontos de segunda a domingo
var liga_semana := -1
var liga_pontos := 0.0
var liga_resultado: Dictionary = {}   ## a semana que acabou: {semana, pos, pontos, kc, pago}


# ---------------- D-334: LIGA DA SEMANA ----------------
## Pontos: corte 3, aparada 2, avoada pega 1, Dono do Bairro 10, pipa rara pega
## 5, corte de pipa rara +2, turma inteira 8. Os bots vão somando pontos ao
## longo da semana (pela hora: na segunda têm pouco, no domingo o total). No
## domingo à meia-noite fecha: 1º lugar ganha 3.000 Kcoins e uma pipa Ultimate
## (se já tem todas, +2.000), 2º 1.500, 3º 800, 4º e 5º 300, o resto 100.
const LIGA_PONTOS := {"corte": 3, "aparar": 2, "pegar": 1, "corte_chefe": 10, "pegar_rara": 5, "corte_rara": 2, "turma_toda": 8}
const LIGA_BOTS := 9
const LIGA_PREMIOS := [3000, 1500, 800, 300, 300]
const LIGA_PREMIO_RESTO := 100


## Os bots da liga da semana `sem` e os pontos deles com `frac` (0 a 1) da semana.
static func liga_bots(sem: int, frac: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("liga%d" % sem)
	var nomes: Array = FreeMode.APELIDOS.duplicate()
	for i in range(nomes.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: String = nomes[i]
		nomes[i] = nomes[j]
		nomes[j] = t
	var out: Array = []
	for k in LIGA_BOTS:
		var final_ := rng.randi_range(380, 620) if k == 0 else rng.randi_range(40, 330)
		var ritmo := rng.randf_range(0.9, 1.3)   # uns jogam mais no começo, outros no fim
		out.append([String(nomes[k]), roundi(final_ * pow(clampf(frac, 0.0, 1.0), ritmo))])
	return out


## Quanto da semana (segunda 0h a domingo 24h) já passou, pela hora do aparelho.
static func fracao_da_semana() -> float:
	var d := Time.get_datetime_dict_from_system()
	var dia := posmod(int(d["weekday"]) - 1, 7)   # segunda = 0
	return clampf((dia * 86400.0 + int(d["hour"]) * 3600.0 + int(d["minute"]) * 60.0) / 604800.0, 0.0, 1.0)


## A tabela: [nome, pontos, é você], do primeiro ao último.
func liga_tabela(sem: int, frac: float, pontos := -1.0) -> Array:
	var t: Array = []
	for b in liga_bots(sem, frac):
		t.append([b[0], int(b[1]), false])
	t.append(["Você", int(liga_pontos if pontos < 0.0 else pontos), true])
	t.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[1]) != int(b[1]):
			return int(a[1]) > int(b[1])
		return bool(a[2]) and not bool(b[2]))   # empate: você na frente
	return t


static func liga_premio(pos: int) -> int:
	return int(LIGA_PREMIOS[pos - 1]) if pos >= 1 and pos <= LIGA_PREMIOS.size() else LIGA_PREMIO_RESTO


## Virou a semana: fecha a liga da semana passada (o prêmio fica para pagar).
func _liga_virar(s: int) -> void:
	if liga_semana == s:
		return
	if liga_semana >= 0 and liga_pontos > 0.0:
		var tab := liga_tabela(liga_semana, 1.0)
		var pos := 1
		for k in tab.size():
			if bool(tab[k][2]):
				pos = k + 1
		liga_resultado = {"semana": liga_semana, "pos": pos, "pontos": int(liga_pontos), "kc": liga_premio(pos), "pago": false}
	liga_semana = s
	liga_pontos = 0.0


## O número da semana (segunda a domingo) de uma data "aaaa-mm-dd".
static func semana_de(data: String) -> int:
	var dias := int(Time.get_unix_time_from_datetime_string(data + "T12:00:00") / 86400.0)
	return int(floor((dias + 3) / 7.0))   # 1º/1/1970 foi quinta: +3 põe a segunda no começo


## Quantos dias faltam para a semana virar (1 = acaba hoje).
static func dias_para_acabar(data: String) -> int:
	var dias := int(Time.get_unix_time_from_datetime_string(data + "T12:00:00") / 86400.0)
	return 7 - posmod(dias + 3, 7)


## Troca o desafio quando muda a semana (sorteio pela semana: iguais a semana toda).
func atualizar_semana(hoje: String) -> void:
	var s := semana_de(hoje)
	_liga_virar(s)   # D-334
	if s == semana and semanais.size() == N_SEMANAIS:
		return
	semana = s
	semanais.clear()
	prog_s.clear()
	feitas_s.clear()
	premio_s = false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("semana%d" % s)
	var ordem: Array = range(SEMANAIS.size())
	for i in range(ordem.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: int = ordem[i]
		ordem[i] = ordem[j]
		ordem[j] = t
	for k in ordem.slice(0, N_SEMANAIS):
		semanais.append(int(k))


static func texto_semanal(k: int) -> String:
	var d: Array = SEMANAIS[k]
	var meta := int(d[1])
	if String(d[0]) == "tempo_no_alto" or String(d[0]) == "tempo_raro":
		meta = meta / 60
	return String(d[2]) % meta


func texto_progresso_s(k: int) -> String:
	var d: Array = SEMANAIS[k]
	return _texto(String(d[0]), minf(float(prog_s.get(k, 0.0)), float(d[1])), float(d[1]))


func _conferir_s(k: int) -> void:
	var d: Array = SEMANAIS[k]
	if float(prog_s.get(k, 0.0)) >= float(d[1]) and not feitas_s.has(k):
		feitas_s[k] = true
		concluidas_agora.append(["semanal_%d" % k, "Semana: " + texto_semanal(k), 0, int(d[3]), true])
		if feitas_s.size() >= N_SEMANAIS and not premio_s:
			premio_s = true
			totais["semana"] = float(totais.get("semana", 0.0)) + 1.0
			concluidas_agora.append(["semana_toda", "Desafio da semana completo!", PREMIO_SEMANA[0], PREMIO_SEMANA[1], true])


## Quanto da conquista já tem (ctx: nivel, pipas, ganhos, que vêm de fora).
func valor_conquista(c: Array, ctx: Dictionary) -> float:
	var fonte := String(c[3])
	if fonte.begins_with("t:"):
		return float(totais.get(fonte.substr(2), 0.0))
	if fonte.begins_with("m:"):
		return float(maximos.get(fonte.substr(2), 0.0))
	if fonte == "missoes":
		return float(feitas.size())
	return float(ctx.get(fonte, 0.0))


## D-333: a meta (as do álbum: quantas pipas existem da raridade, vindo do ctx)
static func meta_conquista(c: Array, ctx: Dictionary) -> float:
	if float(c[4]) <= 0.0:
		return maxf(1.0, float(ctx.get(String(c[3]) + ":total", 1.0)))
	return float(c[4])


## As conquistas prontas para resgatar.
func para_resgatar(ctx: Dictionary) -> Array:
	var out: Array = []
	for c in CONQUISTAS:
		if not resgatadas.has(c[0]) and valor_conquista(c, ctx) >= meta_conquista(c, ctx):
			out.append(c)
	return out


## Marca como resgatada; devolve [XP, Kcoins] (ou [] se ainda não dá).
func resgatar(id: String, ctx: Dictionary) -> Array:
	for c in CONQUISTAS:
		if String(c[0]) == id and not resgatadas.has(id) and valor_conquista(c, ctx) >= meta_conquista(c, ctx):
			resgatadas[id] = true
			return [int(c[6]), int(c[5])]
	return []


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
	if String(d[0]) == "tempo_no_alto" or String(d[0]) == "tempo_raro":
		meta = meta / 60
	return String(d[2]) % meta


## Soma um acontecimento (corte, tenteio...) nas missões abertas desse tipo.
func notar(tipo: String, quanto := 1.0) -> void:
	totais[tipo] = float(totais.get(tipo, 0.0)) + quanto
	if LIGA_PONTOS.has(tipo):
		liga_pontos += float(LIGA_PONTOS[tipo]) * quanto   # D-334
	for m in abertas():
		if m[2] == tipo:
			progresso[m[0]] = float(progresso.get(m[0], 0.0)) + quanto
			_conferir(m)
	for k in diarias:
		if String(DIARIAS[k][0]) == tipo and not feitas_d.has(k):
			prog_d[k] = float(prog_d.get(k, 0.0)) + quanto
			_conferir_d(k)
	for k in semanais:
		if String(SEMANAIS[k][0]) == tipo and not feitas_s.has(k):
			prog_s[k] = float(prog_s.get(k, 0.0)) + quanto
			_conferir_s(k)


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
	for k in semanais:
		if String(SEMANAIS[k][0]) == tipo and not feitas_s.has(k) and valor > float(prog_s.get(k, 0.0)):
			prog_s[k] = valor
			_conferir_s(k)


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
	if tipo == "tempo_no_alto" or tipo == "tempo_raro":
		return "%d:%02d / %d:%02d" % [int(v) / 60, int(v) % 60, int(meta) / 60, int(meta) % 60]
	if tipo == "linha_m":
		return "%d / %d m" % [int(v), int(meta)]
	return "%d / %d" % [int(v), int(meta)]


func para_salvar() -> Dictionary:
	return {"feitas": feitas.keys(), "progresso": progresso, "dia": dia, "diarias": diarias,
		"prog_d": prog_d, "feitas_d": feitas_d.keys(), "bonus_d": bonus_d, "totais": totais, "maximos": maximos,
		"semana": semana, "semanais": semanais, "prog_s": prog_s, "feitas_s": feitas_s.keys(), "premio_s": premio_s,
		"resgatadas": resgatadas.keys(), "liga_semana": liga_semana, "liga_pontos": liga_pontos, "liga_resultado": liga_resultado}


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
	semana = int(d.get("semana", -1))
	semanais.clear()
	for k in d.get("semanais", []):
		semanais.append(int(k))
	if d.get("prog_s") is Dictionary:
		for k in d["prog_s"]:
			prog_s[int(k)] = float(d["prog_s"][k])
	for k in d.get("feitas_s", []):
		feitas_s[int(k)] = true
	premio_s = bool(d.get("premio_s", false))
	for k in d.get("resgatadas", []):
		resgatadas[String(k)] = true
	liga_semana = int(d.get("liga_semana", -1))   # D-334
	liga_pontos = float(d.get("liga_pontos", 0.0))
	if d.get("liga_resultado") is Dictionary:
		liga_resultado = (d["liga_resultado"] as Dictionary).duplicate()
