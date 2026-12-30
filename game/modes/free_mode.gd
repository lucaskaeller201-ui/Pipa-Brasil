class_name FreeMode
extends RefCounted
## Modo livre: sem tempo, solta pipa até cansar. Placar de cortes e aparadas.
##
## Cada participante (você e os bots) fica numa laje. Quem tem a linha cortada
## ganha uma pipa nova depois de alguns segundos; a pipa cortada sai avoada e
## pode ser aparada por qualquer um (manda busca). Só lógica: a cena lê o
## estado e envia os comandos do jogador.

const Bairro := preload("res://game/world/bairro.gd")

const APELIDOS := ["Tião do Morro", "Biel Rabiola", "Nando Carretilha", "Dudu Desbica",
	"Neném do Beco", "Marquinho Cerca-Lourenço", "Cabeça de Linha", "Juninho Laje Alta", "Paulinho Manda-Busca",
	"Rafa Tenteio", "Sombra do Morro", "Léo Carrapeta", "Vavá do Varal", "Toninho Relô",
	"Kiko da Esquina", "Lelo Relo", "Zé da Laje"]
const LINHA_INICIAL := 20.0
const PIPA_NOVA_APOS := 3.0      ## s depois do corte
const SOME_APARADA := 4.0        ## s até a avoada aparada sair do céu
const SOME_PERDIDA := 25.0       ## s até a avoada perdida sumir do chão (D-119: dá tempo de ir xepar; era 6)
const RAIO_MAXIMO := 450.0
## D-164: avoada parada (em telhado, árvore, fio) não vira "perdida" (isso é
## só no chão) e ficava para sempre: com 10 min de jogo o céu acumulava pipas
## (física, linha, rabiola e desenho de cada uma) e o FPS caía. Parada este
## tempo sem ninguém aparar, ela sai; e há um limite de avoadas soltas.
const PARADA_SOME := 20.0      ## D-169: s presa/parada (fio, telhado, laje) até sair (era 40)
const MAX_AVOADAS := 5         ## D-169: avoadas no jogo, contando as do aparo dos bots (era 8, só as soltas)
## D-298: o limite vale para TODAS as avoadas fora da sua mão (soltas,
## presas e caídas no chão); a partida baixa para MAX_AVOADAS_LEVE quando a
## física fica pesada no celular. Caída longe de você sai logo (não dá para
## ir xepar a tempo); perto de você continua os 25 s.
var max_avoadas := MAX_AVOADAS
const MAX_AVOADAS_LEVE := 3
const PERDIDA_PERTO := 80.0      ## m: caída mais perto que isso fica SOME_PERDIDA
const SOME_PERDIDA_LONGE := 5.0  ## s: caída longe de você
const PARADA_RAIO := 3.0       ## D-169: m — balançando no vento sem sair deste raio conta como parada
var _parada := {}                 ## avoada -> s parada
var _parada_em := {}              ## D-169: avoada -> onde ficou parada
const MAX_LINHAS_SOLTAS := 6     ## D-169: pedaços de linha soltos (eram 10)
const LINHA_SOLTA_SOME := 30.0   ## D-169: s até o pedaço de linha solto sair
var _solta_desde := {}           ## D-169: pedaço -> quando apareceu


## D-169: avoada que está numa interação com você (no seu aparo, embolada
## na sua linha, ou você segurando a linha dela): nunca sai.
func _com_voce(fl: Flyer, eu: Flyer) -> bool:
	if _na_marimba(fl):
		return true   # D-339: enroscada na sua marimba: não some do céu
	if eu != null and fl.caught_by == eu:
		return true
	if not linha_na_mao.is_empty() and linha_na_mao.get("av") == fl:
		return true
	if eu != null:
		for e in world.combat.embolos:
			var d: Dictionary = e
			if (d.get("a") == fl and d.get("b") == eu) or (d.get("b") == fl and d.get("a") == eu):
				return true
	return false
const RECOLHER_LINHA := Pilot.MIN_LINE + 0.5   ## m: linha toda recolhida, a pipa chega na mão (D-037)
## Escolhas antes de subir a pipa (D-037). As pipas brasileiras novas entram
## aqui quando chegarem as fotos; por enquanto, a do Rio em três montagens.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const PIPAS := ["Rabiola média", "Rabiola curta", "Rabiola longa"]
const PIPAS_INFO := ["a de sempre", "mais ágil: gira e tenteia mais rápido", "mais firme: gira mais devagar"]
const LINHAS := ["Leve", "Comum", "Forte"]
const LINHAS_INFO := ["sobe fácil, mas rompe antes", "equilibrada", "pesada (faz barriga), mas aguenta mais no relô"]
const CAIDA_RELANCA := 16.0      ## s com a pipa do bot no chão (tentando tirar) até subir outra (D-251: era 6, e a sua também sumia)       ## m: avoada que vai mais longe que isso some

## Um participante: {"name", "base", "flyer", "bot", "cuts", "catches", "losses",
## "respawn" (s até a pipa nova; < 0 = voando)}
var players: Array = []
var world: SimWorld

# ---------------- D-301: Campeonato 5 contra 5 ----------------
## Dois times de 5 (você e 4 bots no AZUL, 5 bots no VERMELHO). O mapa é
## dividido no meio (x = MEIO_X) por uma parede de luz azul que os pipeiros
## não atravessam; as pipas voam por cima e brigam no céu. Corte no time de
## lá vale 1 ponto; quem chegar a META_CAMPEONATO primeiro ganha. Sem tempo.
## Os bots só atacam o time de lá (mesmos comandos do jogador; só muda o alvo).
const META_CAMPEONATO := 50
const MEIO_X := 4.0
const JOGADORES_CAMPEONATO := 10
var campeonato := false
var placar_times := [0, 0]      ## [azul, vermelho]
var vencedor_campeonato := -1   ## -1 jogando; 0 azul; 1 vermelho


## Time do pipeiro i (0 azul, 1 vermelho); -1 fora do campeonato.
func time_de(i: int) -> int:
	if not campeonato or i < 0 or i >= players.size():
		return -1
	return int(players[i].get("time", -1))


func aliados(a: int, b: int) -> bool:
	return campeonato and a >= 0 and b >= 0 and time_de(a) >= 0 and time_de(a) == time_de(b)


## Começa o campeonato: 10 pipeiros (você + 9 bots), time pelo lado do mapa
## (os pares no azul, do lado de x < MEIO_X; os ímpares no vermelho), placar
## zerado, os bots que andavam no chão ficam na laje (não cruzam a parede).
func iniciar_campeonato() -> void:
	while players.size() < JOGADORES_CAMPEONATO and add_bot():
		pass
	while players.size() > JOGADORES_CAMPEONATO and remove_bot():
		pass
	campeonato = true
	placar_times = [0, 0]
	vencedor_campeonato = -1
	bots_no_chao = false
	_andadores.clear()
	moleques.clear()
	for i in players.size():
		var p: Dictionary = players[i]
		p["time"] = i % 2
		p["cuts"] = 0
		p["catches"] = 0
		p["losses"] = 0
		p["streak"] = 0
		p["alvo"] = -1
		p["humor_t"] = 0.0
		var fp: Flyer = p["flyer"]
		if fp != null:
			fp.equipe = i % 2   # D-302
	realinhar_lajes()
	_messages.append("CAMPEONATO! Time AZUL × time VERMELHO: quem cortar %d primeiro ganha." % META_CAMPEONATO)


func encerrar_campeonato() -> void:
	campeonato = false
	for p in players:
		(p as Dictionary).erase("time")
		var fp: Flyer = (p as Dictionary).get("flyer")
		if fp != null:
			fp.equipe = -1


## Um corte valendo no campeonato (autor e vítima de times diferentes).
func _ponto_do_campeonato(autor: int, vitima: int) -> void:
	if not campeonato or vencedor_campeonato >= 0 or autor < 0 or vitima < 0:
		return
	if aliados(autor, vitima):
		_messages.append("Fogo amigo! %s cortou um parceiro: não vale ponto." % _nome(autor))
		return
	var t := time_de(autor)
	if t < 0:
		return
	placar_times[t] = int(placar_times[t]) + 1
	screen_events.append({"type": "ponto_time", "time": t, "placar": placar_times.duplicate()})
	if int(placar_times[t]) >= META_CAMPEONATO:
		vencedor_campeonato = t
		_messages.append("FIM DO CAMPEONATO! Time %s ganhou de %d a %d." % ["AZUL" if t == 0 else "VERMELHO", placar_times[t], placar_times[1 - t]])
		screen_events.append({"type": "campeonato_fim", "vencedor": t, "placar": placar_times.duplicate()})

var _messages: Array[String] = []
var _remocoes: Array = []        ## [Flyer, instante (s)]
var _rng := RandomNumberGenerator.new()
## Velocidade do giro mandando linha da SUA pipa (graus/s), ajustável na tela.
var your_spin_rate := 900.0
## Giro por toque do SEU tenteio (graus), ajustável na tela.
var your_kick_deg := 30.0   ## balanço do tenteio para cada lado (D-074)
## Acontecimentos para a tela (tremor, câmera lenta, avisos): {"type", ...}
var screen_events: Array = []
## Sua pipa está na mão, na laje: a tela mostra a escolha de pipa e linha e o
## botão de colocar no alto (D-037).
var you_on_hand := false
## D-106: pipas que chegaram na sua mão, para a animação de guardar no canto
## da laje: [Flyer, pela rabiola (bool), sua (bool)]. A cena tira daqui.
var guardar: Array = []
var _coices_vistos := 0
var you_kite := 0
var you_line := 2
var you_style := 0     ## desenho da sua pipa (estilos_pipa.gd)
var _you_bot := false
## Jeitos de jogar dos bots (Prompt 2 do Lucas): "alto" fica lá em cima
## esperando; "cacador" vai atrás da sua pipa; "fujao" foge do relô dando
## linha; "equilibrado" troca de alvo de tempos em tempos.
const PERFIS := ["cacador", "alto", "equilibrado", "fujao", "doido", "cacador", "tecnico", "equilibrado", "doido", "fujao"]
## D-124: limites de bots na partida (o jogo começa com BOTS_INICIAL).
const BOTS_MIN := 1
const BOTS_MAX := 19


## D-247: o vento do jogo, como no Manda Busca: 11 a 12 m/s no alto (o vento
## a 10 m de altura é 10,3 m/s e sobe e desce 3% devagar). A pipa avoada
## sente o vento mais fraco (38%, ~4 m/s): quem manda linha atrás
## dela é mais rápido e dá para aparar (pedido do Lucas). Os testes antigos
## continuam com o vento de 5 m/s do FreeMode.new.
const VENTO_JOGO := 10.3
const VENTO_OSCILA := 0.03
const VENTO_AVOADA := 0.38
var vento_avoada := 1.0


func vento_do_jogo() -> void:
	world.wind.speed = VENTO_JOGO
	world.wind.oscila = VENTO_OSCILA
	vento_avoada = VENTO_AVOADA
	_vento_jogo = true


## n_bots rivais; se `you_bot`, um bot também pilota a sua pipa (testes, capturas).
func _init(n_bots := 3, seed_ := 1, you_bot := false, variar := false) -> void:
	_rng.seed = seed_
	_rng_eventos.seed = seed_ * 7919 + 329
	_rng_falas.seed = seed_ * 104729 + 337   # D-337
	_semente_partida = seed_
	variar_partida = variar
	_you_bot = you_bot
	world = SimWorld.new()
	world.wind = WindField.new(5.0, 0.15, seed_)
	world.combat.wear_rate = 1.0
	var nomes := APELIDOS.duplicate()
	for i in nomes.size():
		var j := _rng.randi_range(i, nomes.size() - 1)
		var tmp = nomes[i]
		nomes[i] = nomes[j]
		nomes[j] = tmp
	_nomes = nomes
	var total := mini(n_bots + 1, Bairro.LAJES.size())
	for i in total:
		_novo_jogador(i, seed_)
		_lancar(i)


var _nomes: Array = []
## D-149: no jogo (não nos testes) cada partida embaralha os jeitos dos bots e
## o tempo de cada um decidir o primeiro alvo.
var variar_partida := false
var _semente_partida := 1


func _novo_jogador(i: int, seed_ := 1) -> void:
	var p := {
		"name": "Você" if i == 0 else String(_nomes[(i - 1) % _nomes.size()]),
		"base": _base_inicial(i, seed_),   # D-186: no Campo, os bots ficam no gramado; D-196: alguns na rua/areia
		"flyer": null, "bot": null, "cuts": 0, "catches": 0, "losses": 0, "respawn": -1.0, "stock": 0,
		"streak": 0, "profile": "jogador" if i == 0 else String(PERFIS[(i - 1 + (seed_ - 1 if variar_partida else 0)) % PERFIS.size()]),   # D-149: no jogo, cada partida embaralha os jeitos
		"style": 0 if i == 0 else (i * 7 + seed_) % 48,
		"linha": _linha_de_bot(i, seed_),   # D-177: bots com linha boa, como a do jogador
	}
	if i > 0:
		p["hab"] = habilidade_do_nivel(nivel_do_bot(String(p["name"])))   # D-251
		p["linha"] = _linha_de_bot(i, seed_, float(p["hab"]))
	if i > 0 or _you_bot:
		# D-177: bots bons (o Lucas achou fácil demais): ninguém mais no fácil
		var niveis := [BotDifficulty.Level.PROFISSIONAL, BotDifficulty.Level.PROFISSIONAL, BotDifficulty.Level.PROFISSIONAL]   # D-202: todos profissionais
		var nivel: BotDifficulty.Level = BotDifficulty.Level.DIFICIL if i == 0 else niveis[i % 3]
		var bot := BotPilot.new(BotDifficulty.create(nivel), seed_ * 31 + i)
		bot.line_target = _rng.randf_range(30.0, 55.0)
		if p["profile"] == "alto":
			bot.line_target = _rng.randf_range(65.0, 85.0)
		p["bot"] = bot
	players.append(p)


## D-152: trocou o mapa: cada pipeiro vai para a laje dele no mapa novo (no
## morro as lajes ficam em alturas diferentes); quem estava voando sobe a
## pipa de novo lá.
func realinhar_lajes() -> void:
	for i in players.size():
		var p: Dictionary = players[i]
		if i >= Bairro.LAJES.size():
			break
		var nova := _base_inicial(i, _semente_partida)
		p.erase("passeio")
		p["vel"] = Vector3.ZERO
		if (p["base"] as Vector3).distance_to(nova) < 0.01:
			continue
		p["base"] = nova
		var f: Flyer = p["flyer"]
		if f == null:
			continue
		world.remove_flyer(f)
		p["flyer"] = null
		if i == 0 and you_on_hand:
			continue
		_lancar(i)


## Pipa caída (sem cortar): mais baixa que a laje do pipeiro − 2 m, medido
## do CHÃO EMBAIXO DELA. D-154: no morro, mandando linha para o lado do mar,
## a pipa fica bem abaixo da laje e continua lá no alto da encosta; medindo
## pela altura da laje ela "caía" no ar e sumia.
func _caida(fl: Flyer, base: Vector3) -> bool:
	var k := fl.kite.position
	if world.terreno == null:
		return k.y < base.y - 2.0
	var chao_pipa := world.terreno.altura(k.x, k.z)
	var chao_base := world.terreno.altura(base.x, base.z)
	return k.y - chao_pipa < (base.y - chao_base) - 2.0


## D-124: quantos bots estão na partida.
func bot_count() -> int:
	return players.size() - 1


## D-124: entra mais um bot, na laje dele (que já existe no bairro), e coloca
## a pipa no alto da mão, como os outros. Não reinicia a partida.
func add_bot() -> bool:
	if bot_count() >= BOTS_MAX or players.size() >= Bairro.LAJES.size():
		return false
	var i := players.size()
	_novo_jogador(i, i * 13 + 7)
	_relancar(i)
	_messages.append(("%s chegou na rua." if _anda_no_chao(i) else "%s chegou na laje dele.") % String(players[i]["name"]))
	return true


## D-124: o último bot sai (a pipa dele sai do céu junto; nada fica sem dono).
func remove_bot() -> bool:
	if bot_count() <= BOTS_MIN:
		return false
	_andadores.erase(players.size() - 1)
	var p: Dictionary = players.pop_back()
	var f: Flyer = p["flyer"]
	if f != null:
		if f.cut:
			f.tag = -1
		else:
			world.remove_flyer(f)
	_messages.append("%s desceu da laje." % String(p["name"]))
	return true


## Pipa nova para um bot: da mão, subindo (jogo), ou já no alto (testes).
## D-323: o bot pega a pipa nova nas mãos e ergue antes de soltar (o desenho
## no livre.gd usa `espera` de BOT_ERGUER até 0); antes ela aparecia no ar.
const BOT_ERGUER := 2.2


## D-347: depois de colocar no alto, a pipa fica uns segundos sem poder ser
## cortada (nem cortar). 0 = desligado (os testes da física); o jogo liga 4 s.
var protecao_subida := 0.0
## D-347: m (no chão, em linha reta) que você precisa estar longe de outro
## pipeiro com pipa no ar para colocar a sua no alto (e o bot, de você).
## 0 = desligado (os testes); o jogo liga.
var distancia_minima := 0.0


## D-347: a menor distância (no chão) do pipeiro i até outro pipeiro que
## está com a pipa no ar ou subindo. INF se não tem ninguém.
func pipeiro_perto(i: int) -> float:
	var menor := INF
	if i < 0 or i >= players.size():
		return menor
	var b: Vector3 = players[i]["base"]
	for k in players.size():
		if k == i:
			continue
		# os bots só olham para você (bots vizinhos de laje não travam um ao outro)
		if i > 0 and k > 0:
			continue
		var pk: Dictionary = players[k]
		var fk: Flyer = pk["flyer"]
		var no_ar := fk != null and not fk.cut and world.flyers.has(fk)
		if not no_ar and not bool(pk.get("sub", false)):
			continue
		if k == 0 and you_on_hand:
			continue
		var bk: Vector3 = pk["base"]
		menor = minf(menor, Vector2(b.x - bk.x, b.z - bk.z).length())
	return menor


func _relancar(i: int) -> void:
	if largada_da_mao and i > 0:
		players[i]["espera"] = BOT_ERGUER
	else:
		_lancar(i)


func you() -> Flyer:
	return players[0]["flyer"]


## D-221: a mensagem é sobre você? (o Lucas: mostrar só o que eu faço e o
## que acontece comigo). As que não citam nenhum rival são suas; as que citam
## um rival só contam se falam de você ("Você", "sua", "seu").
func sobre_voce(msg: String) -> bool:
	var cita_rival := false
	for i in range(1, players.size()):
		if msg.contains(String(players[i]["name"])):
			cita_rival = true
			break
	if not cita_rival:
		return true
	for w in ["Você", "você", "sua ", "seu ", "Sua ", "Seu ", "sua!", "seu!", "sua.", "seu."]:
		if msg.contains(w):
			return true
	return false


func take_messages() -> Array[String]:
	var m := _messages
	_messages = []
	return m


## Placar ordenado: mais cortes primeiro.
func ranking() -> Array:
	var r := players.duplicate()
	r.sort_custom(func(a, b): return int(a["cuts"]) * 10 + int(a["catches"]) > int(b["cuts"]) * 10 + int(b["catches"]))
	return r


## Avança um passo de física. Os comandos do jogador já devem estar em you().input.
func update(dt: float) -> void:
	var t := world.time
	if protecao_subida > 0.0:
		# D-347: subindo (e uns segundos depois de chegar no alto): protegida
		for p0 in players:
			var f0: Flyer = p0["flyer"]
			if f0 != null and not f0.cut and bool(p0.get("sub", false)):
				f0.protecao = maxf(f0.protecao, protecao_subida)
	for f in world.flyers:
		(f as Flyer).vento_avoada = vento_avoada   # D-247
	for i in players.size():
		var p: Dictionary = players[i]
		var f: Flyer = p["flyer"]
		var bot: BotPilot = p["bot"]
		if i > 0 and float(p.get("espera", -1.0)) >= 0.0:
			# D-079: bot esperando a vez de colocar a dele no alto
			p["espera"] = float(p["espera"]) - dt
			if float(p["espera"]) < 0.0:
				if pipeiro_perto(i) < distancia_minima:
					p["espera"] = 1.0   # D-347: você está perto: ele espera você se afastar
				else:
					_lancar_da_mao(i)
			continue
		if i > 0 and bool(p.get("sub", false)):
			if _subir(i, dt) == -1:
				p["respawn"] = 2.0
			continue
		if bot != null and f != null and not f.cut:
			_humor_do_bot(i, p, f, bot, dt)
			if i == chefe or (not turmas.is_empty() and turma_brava(i)):
				_chefe_vem_em_voce(p, bot)   # D-329; D-334: a turma brava também
			bot.target_azimuth = _mira(i)
			bot.update(f, t)
			_atitude_do_bot(i, p, f, dt)
			_desenroscar(p, f, dt)
			# D-150: no embolo o bot puxa rápido até esticar e vai dando toques
			# (os mesmos comandos do jogador)
			if world.combat.no_embolo(f):
				f.input.reel_in = false
				f.input.haul_speed = 5.5
				if _rng.randf() < dt / 0.5:
					f.input.kick_side = -float(p.get("ultimo_lado", 1.0))
					p["ultimo_lado"] = f.input.kick_side
					f.input.kick_spin = 0.0
					f.input.kick_scale = 1.0
					f.input.kick_base_shift = 0.0
					f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, t)
			# Todo pipeiro tenteia: toques de vez em quando, cada um para um lado.
			# (só com a pipa já no alto: subindo, ele cuida de dar linha)
			var ritmo := 0.6 if p["profile"] == "doido" else (2.2 if p["profile"] == "alto" else 1.2)
			if f.input.haul_speed <= 0.1 and f.input.pull < 0.05 and f.line_length() > bot.line_target - 5.0 \
					and absf(f.nose_angle_deg()) < 25.0 and _rng.randf() < dt / ritmo:
				var lado := -float(p.get("ultimo_lado", 1.0))
				p["ultimo_lado"] = lado
				f.input.kick_side = lado
				f.input.kick_spin = 0.0
				f.input.kick_scale = 1.0
				f.input.kick_base_shift = 0.0
				f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, t)
			# Fujão: com a linha laçada (dá para ver), descarrega para escapar.
			# D-157: mas nem sempre foge (às vezes encara o relô)
			# D-323: o Lucas ainda achou que alguns fogem muito: o fujão encara
			# 3 em 4 vezes e, quando foge, dá linha mais devagar
			if p["profile"] == "fujao" and _lacado(f) and int(p.get("encara", 0)) == 0:
				f.input.haul_speed = -1.2
	_mao_na_linha()   # D-133: a ponta da linha da avoada que você segura
	_trazer_pela_marimba(dt)   # D-320: a avoada presa vindo até a mão
	world.step(dt)
	_passo_marimba(dt)   # D-320
	_aparar_rabiolas()
	_no_fraco_no_embolo(dt)
	_ver_largada()
	for e in world.combat.take_events():
		_evento(e)
	_bots_roubam(dt)   # D-168
	_bots_correm(dt)   # D-186: no Campo, sem pipa no alto, correm atrás das avoadas
	_bots_passeiam(dt)   # D-196: no Bairro e na Praia, quem está na rua/areia anda por aí
	_moleques_passo(dt)   # D-329: no Bairro e no Morro, moleques correm atrás das avoadas na rua
	_eventos_da_partida(dt)   # D-329: o Dono do Bairro e as pipas raras
	for i in players.size():
		var p: Dictionary = players[i]
		# Pipa caída no chão (sem cortar) por muito tempo: o pipeiro sobe outra.
		var fl: Flyer = p["flyer"]
		# D-251: encostar no chão não perde a pipa: a sua nunca some sozinha
		# (puxe para ela subir ou enrole a linha); a do bot só depois de
		# CAIDA_RELANCA s tentando tirar do chão (_desenroscar)
		var conta_caida := fl != null and not fl.cut and _caida(fl, p["base"]) \
				and (i > 0 or _you_bot) and (fl.kite_on_ground or fl.kite_snagged > 0.0)
		if conta_caida:
			p["chao"] = float(p.get("chao", 0.0)) + dt
			if float(p["chao"]) > CAIDA_RELANCA:
				p["chao"] = 0.0
				world.remove_flyer(fl)
				p["flyer"] = null
				if i == 0 and not _you_bot:
					you_on_hand = true
					_messages.append("Sua pipa caiu. Escolha e coloque outra no alto.")
					continue
				_relancar(i)
				if i == 0:
					_messages.append("Sua pipa caiu. Pipa nova no alto!")
				continue
		else:
			p["chao"] = 0.0
		# D-149: bot com a pipa presa numa casa (não conseguiu soltar em
		# PRESA_DESISTE s dando linha e puxando): desiste, como faria um
		# pipeiro, e sobe outra
		# D-211: vigia geral: pipa de bot baixa e parada (no chão, numa laje,
		# afundada, na subida que não deu) por BAIXA_DESISTE s: sobe outra
		if i > 0 and fl != null and not fl.cut:
			_vigia_baixa(p, fl, dt)
		if i > 0 and fl != null and not fl.cut and float(p.get("presa", 0.0)) > PRESA_DESISTE:
			p["presa"] = 0.0
			world.remove_flyer(fl)
			p["flyer"] = null
			_messages.append("%s perdeu a pipa." % String(p["name"]))
			_relancar(i)
			continue
		if i == 0:
			_enrolar_avoou(dt)
		if float(p["respawn"]) >= 0.0:
			p["respawn"] = float(p["respawn"]) - dt
			var atual: Flyer = p["flyer"]
			if i == 0 and atual != null and not atual.cut and world.flyers.has(atual):
				# D-225: já tem pipa nova voando (pegou uma avoada pela linha, amarrou,
				# subiu outra): a "pipa nova" que estava para chegar não vem mais.
				# Antes ela vinha e desligava a linha da pipa que estava voando: a
				# pipa ficava no ar sem linha, em cima da sua, e a conta estragava.
				p["respawn"] = -1.0
			elif float(p["respawn"]) < 0.0:
				if i == 0 and not _you_bot:
					_para_a_mao()
				else:
					_relancar(i)
	# Tirar do alto: recolheu a linha toda, a pipa chegou na mão (D-037).
	var eu := you()
	# (durante a subida a linha começa curta: não é "tirar do alto", D-078)
	if eu != null and not eu.cut and not _you_bot and not subindo and eu.line != null and eu.line_length() < RECOLHER_LINHA:
		_recolher()
	# Avoadas: somem depois de aparadas, perdidas ou muito longe.
	for f in world.flyers:
		var fl: Flyer = f
		if fl.tag >= 0 or _agendada(fl) or _na_marimba(fl):
			continue
		if fl.captured:
			_remocoes.append([fl, world.time + SOME_APARADA])
		elif fl.lost:
			var eu_p := you()
			var perto := eu_p != null and fl.kite.position.distance_to(eu_p.hand_position) < PERDIDA_PERTO
			_remocoes.append([fl, world.time + (SOME_PERDIDA if perto else SOME_PERDIDA_LONGE)])   # D-298
		elif Vector2(fl.kite.position.x, fl.kite.position.z).length() > RAIO_MAXIMO:
			_remocoes.append([fl, world.time])
	# D-164: avoadas paradas saem; e no máximo MAX_AVOADAS soltas (as mais
	# velhas saem primeiro; as que alguém está aparando ficam)
	# D-169 (auditoria de energia): cada avoada tem pipa e linha inteiras na
	# física; elas se acumulavam (presas no aparo dos bots não contavam, e as
	# presas num fio balançando no vento nunca ficavam "paradas") e a física
	# ficava 8× mais cara em 10 min. Agora conta a do aparo dos bots e parada
	# é não sair de um raio de PARADA_RAIO (mesmo balançando). A sua aparada
	# (no seu aparo) nunca sai.
	var eu_av := you()
	var soltas: Array = []
	for f in world.flyers:
		var fl: Flyer = f
		if fl.tag >= 0 or not fl.cut or fl.captured or _agendada(fl) or _com_voce(fl, eu_av):
			_parada.erase(fl)
			_parada_em.erase(fl)
			continue
		var onde: Vector3 = _parada_em.get(fl, fl.kite.position)
		if fl.kite.position.distance_to(onde) < PARADA_RAIO:
			_parada_em[fl] = onde
			_parada[fl] = float(_parada.get(fl, 0.0)) + dt
			if float(_parada[fl]) > PARADA_SOME:
				_parada.erase(fl)
				_parada_em.erase(fl)
				_remocoes.append([fl, world.time])
				continue
		else:
			_parada_em[fl] = fl.kite.position
			_parada.erase(fl)
		soltas.append(fl)
	# D-298: as caídas no chão (já marcadas para sair) também contam no
	# limite; passando dele, saem primeiro as caídas (a mais longe de você
	# primeiro) e depois as soltas mais velhas
	var caidas: Array = []
	for r in _remocoes:
		var fr: Flyer = r[0]
		if fr.lost and not fr.captured and not _com_voce(fr, eu_av) and float(r[1]) > world.time:
			caidas.append(r)
	var sobra := soltas.size() + caidas.size() - max_avoadas
	if sobra > 0 and not caidas.is_empty():
		var ref := eu_av.hand_position if eu_av != null else Vector3.ZERO
		caidas.sort_custom(func(a, b): return (a[0] as Flyer).kite.position.distance_to(ref) > (b[0] as Flyer).kite.position.distance_to(ref))
		for k in mini(sobra, caidas.size()):
			caidas[k][1] = world.time
		sobra -= mini(sobra, caidas.size())
	if sobra > 0:
		soltas.sort_custom(func(a, b): return (a as Flyer).cut_age > (b as Flyer).cut_age)
		for k in sobra:
			_remocoes.append([soltas[k], world.time])
	for fl_p in _parada.keys():
		if not world.flyers.has(fl_p):
			_parada.erase(fl_p)
	for fl_p in _parada_em.keys():
		if not world.flyers.has(fl_p):
			_parada_em.erase(fl_p)
	# Pedaços de linha soltos (cortes e decepadas): guarda só os mais novos.
	# D-169: e cada pedaço sai depois de LINHA_SOLTA_SOME (dá tempo de cair e
	# ser visto; depois é só física sem ninguém usar)
	while world.loose_chains.size() > MAX_LINHAS_SOLTAS:
		world.loose_chains.remove_at(0)
	for c in world.loose_chains.duplicate():
		if not _solta_desde.has(c):
			_solta_desde[c] = world.time
		elif world.time - float(_solta_desde[c]) > LINHA_SOLTA_SOME:
			world.loose_chains.erase(c)
	for c in _solta_desde.keys():
		if not world.loose_chains.has(c):
			_solta_desde.erase(c)
	_sem_inalcancaveis(dt)
	for r in _remocoes.duplicate():
		if _na_marimba(r[0]):
			_remocoes.erase(r)   # D-339: enroscou na marimba: não some mais
		elif world.time >= float(r[1]):
			world.remove_flyer(r[0])
			_remocoes.erase(r)
	_sem_nan()
	_sem_pipa_fantasma()


## D-356: o Lucas: "algumas pipas caem no canto das casas, as rabiolas passam
## por dentro da casa e não dá para pegar, e fica ali um bom tempo". A avoada
## parada (ou caída) num lugar onde ninguém alcança, nem a pipa nem a linha
## (dentro do canto da casa, em cima da beirada do telhado), sai em
## INALCANCAVEL_SOME s, em vez de ficar 20-25 s enfeitando o canto.
const INALCANCAVEL_SOME := 5.0
const INALCANCAVEL_VEL := 1.5      ## m/s: mais que isso ainda está caindo/voando
const INALCANCAVEL_CHECA := 0.5    ## s entre as conferências (é barato, mas não precisa todo quadro)
var _inalc := {}                   ## avoada -> s parada sem alcance
var _inalc_t := 0.0


func _sem_inalcancaveis(dt: float) -> void:
	_inalc_t += dt
	if _inalc_t < INALCANCAVEL_CHECA:
		return
	var passo := _inalc_t
	_inalc_t = 0.0
	var eu_av := you()
	for fl_p in _inalc.keys():
		if not world.flyers.has(fl_p):
			_inalc.erase(fl_p)
	for f in world.flyers:
		var fl: Flyer = f
		if not _avoada_livre(fl) or _com_voce(fl, eu_av) or _na_marimba(fl) or fl.kite.velocity.length() > INALCANCAVEL_VEL:
			_inalc.erase(fl)
			continue
		if alcancavel(fl):
			_inalc.erase(fl)
			continue
		_inalc[fl] = float(_inalc.get(fl, 0.0)) + passo
		if float(_inalc[fl]) >= INALCANCAVEL_SOME:
			_inalc.erase(fl)
			var achou := false
			for r in _remocoes:
				if r[0] == fl:
					r[1] = minf(float(r[1]), world.time)
					achou = true
			if not achou:
				_remocoes.append([fl, world.time])


## D-356: dá para pegar essa avoada (a pipa ou a linha dela) a pé? Procura um
## lugar livre para ficar em pé, em volta, com a mão na altura (as mesmas
## contas do xepar). Sem o mapa de sólidos (testes da física), sempre dá.
func alcancavel(fl: Flyer) -> bool:
	if Bairro.solidos == null:
		return true
	var pontos: Array[Vector3] = [fl.kite.position]
	if fl.trailing_line != null:
		var tl := fl.trailing_line
		var n := tl.size()
		for i in range(0, n, maxi(n / 8, 1)):
			pontos.append(tl.pos[i])
		if n > 0:
			pontos.append(tl.pos[n - 1])
	for q in pontos:
		if _da_para_ficar_perto(q):
			return true
	return false


const _ALCANCE_DIRS := 8


func _da_para_ficar_perto(q: Vector3) -> bool:
	var ms = Bairro.solidos
	var lim: Rect2 = ms.limites
	for raio in [0.0, 0.6, 1.2]:   # o xepar alcança 1,3 m no plano
		for k in (1 if raio == 0.0 else _ALCANCE_DIRS):
			var ang := TAU * float(k) / float(_ALCANCE_DIRS)
			var x: float = q.x + cos(ang) * raio
			var z: float = q.z + sin(ang) * raio
			if not lim.has_point(Vector2(x, z)):
				continue
			var chao: float = ms.chao(x, z, q.y + 0.6)
			var mao_y := chao + 1.15
			# o xepar pega com a pipa entre 2,2 m abaixo e 1 m acima da mão
			if q.y < mao_y - 2.2 or q.y > mao_y + 1.0:
				continue
			if ms.dentro_de_algo(Vector3(x, chao, z), 0.3, 1.7):   # o corpo do pipeiro (Andador)
				continue
			return true
	return false


## D-339: rede de segurança. A sua pipa (não cortada) tem que estar no céu
## (na física); se não está, ela ficava "fantasma": sem desenho, sem linha e
## sem dar para enrolar (só fechando o jogo). Volta para a mão.
func _sem_pipa_fantasma() -> void:
	if _you_bot or players.is_empty():
		return
	var eu: Flyer = players[0]["flyer"]
	if eu == null or eu.cut or world.flyers.has(eu):
		return
	players[0]["flyer"] = null
	players[0]["respawn"] = -1.0
	linha_na_mao = {}
	no_da_linha = {}
	you_on_hand = true
	nan_consertados += 1
	_messages.append("A linha escapou da mão! Escolha e coloque outra no alto.")


## D-225: rede de segurança. Se a conta de alguma pipa estragar (número
## inválido, NaN — raro, num contato muito forte), ela não pode travar a
## tela: a câmera seguia a sua pipa "em lugar nenhum" (só céu, sem dar para
## mexer). A pipa estragada sai do jogo como se a linha tivesse arrebentado:
## a sua volta para a mão, a do bot ele sobe outra, a avoada some.
var nan_consertados := 0


static func estragada(f: Flyer) -> bool:
	var k := f.kite
	if not (k.position.is_finite() and k.velocity.is_finite() and k.rotation.is_finite() and k.angular_velocity.is_finite()):
		return true
	# D-232: "explodida" também conta: um número enorme (mas finito) fazia o
	# desenho da linha/rabiola dar milhões de voltas e o jogo congelava
	if absf(k.position.x) > LONGE_DEMAIS or absf(k.position.y) > LONGE_DEMAIS or absf(k.position.z) > LONGE_DEMAIS:
		return true
	for c in [f.line, f.tail, f.trailing_line]:
		if c == null:
			continue
		var ch: ParticleChain = c
		for i in ch.size():
			if not (ch.pos[i].is_finite() and ch.prev[i].is_finite()):
				return true
			var q := ch.pos[i]
			if absf(q.x) > LONGE_DEMAIS or absf(q.y) > LONGE_DEMAIS or absf(q.z) > LONGE_DEMAIS:
				return true
		for r in ch.rest:
			if not is_finite(r) or r > LONGE_DEMAIS:
				return true
	return false


const LONGE_DEMAIS := 20000.0   ## m: nenhum ponto de pipa ou linha vai tão longe


func _sem_nan() -> void:
	# D-232: linha solta estragada também sai (o desenho dela travava o jogo)
	for c in world.loose_chains.duplicate():
		var lc: ParticleChain = c
		for i in lc.size():
			var q := lc.pos[i]
			if not q.is_finite() or absf(q.x) > LONGE_DEMAIS or absf(q.y) > LONGE_DEMAIS or absf(q.z) > LONGE_DEMAIS:
				world.loose_chains.erase(lc)
				nan_consertados += 1
				break
	for f in world.flyers.duplicate():
		var fl: Flyer = f
		if not estragada(fl):
			continue
		nan_consertados += 1
		if not rabiola_na_mao.is_empty() and rabiola_na_mao.get("av") == fl:
			rabiola_na_mao = {}
		if not linha_na_mao.is_empty() and linha_na_mao.get("av") == fl:
			linha_na_mao = {}
		_remocoes = _remocoes.filter(func(r: Array) -> bool: return r[0] != fl)
		world.remove_flyer(fl)
		for i in players.size():
			var p: Dictionary = players[i]
			if p["flyer"] != fl:
				continue
			p["flyer"] = null
			if i == 0:
				enrolando_avoou = false
				if not _you_bot:
					you_on_hand = true
					players[0]["respawn"] = -1.0
					_messages.append("A linha embolou e arrebentou! Pegue outra pipa.")
				else:
					p["respawn"] = 1.0
			else:
				p["respawn"] = 2.0


const PRESA_DESISTE := 14.0   ## D-149: s tentando soltar a pipa presa até desistir
const BAIXA_DESISTE := 18.0   ## D-211: s com a pipa baixa e parada até o bot subir outra (D-251: era 12; antes tenta tirar do chão)


## D-149: pipa do bot presa em casa/telhado/árvore (encostada e quase parada,
## lá embaixo). Ele faz o que o jogador faria, com os mesmos comandos: dá
## linha para a pipa sair do lugar e depois puxa para ela subir.
## D-211: pipa de bot baixa e parada por BAIXA_DESISTE s: marca para o bot
## desistir dela (sobe outra no próximo quadro), mesmo no meio da subida.
func _vigia_baixa(p: Dictionary, fl: Flyer, dt: float) -> void:
	# D-356: arrastando no chão (lá longe, com a linha toda) também conta: o
	# bot ficava puxando a pipa pelo chão sem fim (medido: 50 s com 300 m)
	var arrastando := (fl.kite_on_ground or fl.elevation_deg() < 3.0) and fl.line_length() > 15.0
	if (fl.elevation_deg() < 8.0 or fl.kite_on_ground) and (fl.kite.velocity.length() < 2.0 or arrastando):
		p["baixa"] = float(p.get("baixa", 0.0)) + dt
	else:
		p["baixa"] = maxf(float(p.get("baixa", 0.0)) - dt * 2.0, 0.0)
	if float(p["baixa"]) > BAIXA_DESISTE:
		p["presa"] = PRESA_DESISTE + 1.0
		p["baixa"] = 0.0
		p["sub"] = false


func _desenroscar(p: Dictionary, f: Flyer, dt: float) -> void:
	# encostada num obstáculo (a física marca kite_snagged no contato) e quase
	# parada; voando parada no céu não conta
	# D-206: ou caída no chão/laje e sem subir (afundada no chão: o bot
	# ficava puxando à toa)
	var no_chao := f.kite_on_ground or f.elevation_deg() < 4.0
	var encostada := (f.kite_snagged > 0.0 or no_chao) and f.kite.velocity.length() < 2.0
	# D-211: no chão conta mesmo com pouca linha (a pipa que caiu na subida)
	if encostada and (f.line_length() > 6.0 or no_chao) and not bool(p.get("sub", false)):
		p["presa"] = float(p.get("presa", 0.0)) + dt
	else:
		p["presa"] = maxf(float(p.get("presa", 0.0)) - dt * 2.0, 0.0)
		return
	var tp := float(p["presa"])
	f.input.reel_in = false
	f.input.pull = 0.0
	if no_chao and f.kite_snagged <= 0.0:
		# D-251: tirar do chão como o pipeiro tira: puxadas curtas e fortes
		# (o vento pega a pipa e ela sobe), com uma pausa entre elas
		if tp < 0.6:
			return
		f.input.haul_speed = 5.5 if fmod(tp, 1.5) < 0.9 else 0.0
		return
	if tp < 2.0:
		return
	# ciclo de 2,4 s: 0,8 s dando linha (a pipa folga e escorrega), 1,6 s puxando
	var fase := fmod(tp, 2.4)
	f.input.haul_speed = -2.5 if fase < 0.8 else 4.0


## D-150: linha com nó é mais fraca no nó: no embolo, puxando, ela se gasta
## mais ali (e tende a arrebentar no nó).
func _no_fraco_no_embolo(dt: float) -> void:
	var eu := you()
	if eu == null or eu.cut or eu.line == null or no_da_linha.is_empty() or no_da_linha.get("av") != eu:
		return
	if not world.combat.no_embolo(eu):
		return
	var forca := clampf((eu.tension - KiteCombatSystem.EMBOLO_TENSAO) / 24.0, 0.0, 1.0)
	if forca <= 0.0:
		return
	var loc := eu.line.locate_material(float(no_da_linha["m"]))
	eu.line.add_wear(int(loc.x), loc.y, forca * KiteCombatSystem.EMBOLO_DESGASTE * 1.5 * dt)


## D-150: pedaços de rabiola fatiada caindo (chain -> desenho do dono) e os
## que você aparou na linha, que ficam de enfeite ({"m": metros da pipa, "estilo"}).
var rabiolas_soltas := {}
var enfeites: Array = []
var _apara_quadro := 0
const APARA_RABIOLA := 0.3   ## m: a rabiola caindo encosta na sua linha e fica


## D-150: a rabiola fatiada que vem caindo encosta na sua linha (no ar) e fica
## enroscada, de enfeite: não vale ponto. Some quando a sua pipa sai do alto.
func _aparar_rabiolas() -> void:
	for ch in rabiolas_soltas.keys():
		if not world.loose_chains.has(ch):
			rabiolas_soltas.erase(ch)
	var eu := you()
	if eu == null or eu.cut or eu.line == null:
		enfeites.clear()
		return
	_apara_quadro += 1
	if _apara_quadro % 3 != 0 or rabiolas_soltas.is_empty():
		return
	var ln := eu.line
	for ch in rabiolas_soltas.keys():
		var c: ParticleChain = ch
		var meio := c.pos[c.size() / 2]
		if meio.y < (0.0 if world.terreno == null else world.terreno.altura(meio.x, meio.z)) + 0.5:   # D-152
			continue   # já no chão
		var achou := -1
		var s_achou := 0.0
		for i in range(0, c.size(), 2):
			var q := c.pos[i]
			for k in ln.size() - 1:
				var a := ln.pos[k]
				var b := ln.pos[k + 1]
				var ab := b - a
				var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
				if q.distance_to(a + ab * t) < APARA_RABIOLA:
					achou = k
					s_achou = t
					break
			if achou >= 0:
				break
		if achou < 0:
			continue
		enfeites.append({"m": ln.material_coordinate(achou, s_achou), "estilo": int(rabiolas_soltas[ch]), "pedacos": c.size()})
		rabiolas_soltas.erase(ch)
		world.loose_chains.erase(ch)
		_messages.append("Aparou a rabiola! Ficou de enfeite na sua linha.")


func _agendada(f: Flyer) -> bool:
	for r in _remocoes:
		if r[0] == f:
			return true
	return false


## Para onde o bot i mira: a pipa de outro participante, trocando de alvo de
## tempos em tempos (cada bot tem o seu).
func _lacado(f: Flyer) -> bool:
	for e in world.combat.engagements:
		if float(e.get("solto", 0.0)) > 0.0:
			continue   # D-174/D-177: as linhas já se separaram (não está mais no relô)
		if KiteCombatSystem.piloto(e, "a") == f or KiteCombatSystem.piloto(e, "b") == f:
			return true   # D-152: inclusive brigando com a linha da sua aparada
	return false


var _ultima_largada := -10.0


## Avisa a tela quando você dá uma largada no relô.
func _ver_largada() -> void:
	var eu := you()
	if eu == null or eu.cut or world.time - _ultima_largada < 1.5:
		return
	if eu.lunges > _coices_vistos:
		_coices_vistos = eu.lunges
		_ultima_largada = world.time
		_messages.append("LARGADA!")
		return
	if _lacado(eu) and world.combat._largada(eu) > 1.0:
		_ultima_largada = world.time
		_messages.append("LARGADA!")


## Relô da sua linha agora: {"other": índice do rival, "you": desgaste da sua
## linha no laço, "them": desgaste da dele} ou vazio.
func your_relo() -> Dictionary:
	var eu := you()
	for e in world.combat.engagements:
		var pa := KiteCombatSystem.piloto(e, "a")
		var pb := KiteCombatSystem.piloto(e, "b")
		if pa == eu or pb == eu:
			# D-152: o lado pode ser a linha da sua aparada (você comanda)
			var meu := "a" if pa == eu else "b"
			var outro: Flyer = pb if meu == "a" else pa
			var w_eu := float(e.get("w" + meu, 0.0))
			var w_ele := float(e.get("wb" if meu == "a" else "wa", 0.0))
			var minha: ParticleChain = e.get("c" + meu, eu.line)
			return {"other": outro.tag, "you": w_eu, "them": w_ele, "strength": minha.strength if minha != null else 1.0}
	return {}


func _mira(i: int) -> float:
	var p: Dictionary = players[i]
	var me: Flyer = p["flyer"]
	var humor := String(p.get("humor", "ataque"))
	var bot: BotPilot = p["bot"]
	if p["profile"] == "alto" and bot != null and me.line_length() < bot.line_target - 8.0:
		return 0.0   # o "alto" sobe reto primeiro (dando linha), como antes
	if humor == "reposiciona" or p["profile"] == "alto" and humor != "ataque":
		return float(p.get("mira_livre", 0.0))
	var alvo_i := int(p.get("alvo", -1))
	if alvo_i < 0 or alvo_i >= players.size() or alvo_i == i:
		return float(p.get("mira_livre", 0.0))
	var outro: Flyer = players[alvo_i]["flyer"]
	if outro == null or outro.cut:
		return float(p.get("mira_livre", 0.0))
	var d := outro.kite.position - me.hand_position
	var az := rad_to_deg(atan2(d.x, -d.z))
	# D-221: chegando perto, varre de um lado para o outro do alvo (tenteia
	# por cima da linha dele) para cruzar e laçar, em vez de ficar parado
	var perto := outro.kite.position.distance_to(me.kite.position)
	if perto < VARRE_PERTO:
		var k := 1.0 - perto / VARRE_PERTO
		az += sin(world.time * float(p.get("varre_w", 2.2)) + float(i) * 1.7) * VARRE_GRAUS * (0.4 + 0.6 * k)
	return clampf(az, -55.0, 55.0)


const VARRE_PERTO := 45.0   ## D-221: m entre as pipas para começar a varrer
const VARRE_GRAUS := 26.0


## D-124: o "humor" de cada bot muda de tempos em tempos, conforme o jeito
## dele: ataque (vai atrás de uma pipa), reposiciona (sobe, desce, vai para
## outro lado do céu) ou defesa (sobe e se afasta). Escolhe um alvo de
## verdade (a pipa mais perto, ou você, ou alguém ao acaso). Nada de física
## nova: só muda para onde ele mira e quanta linha quer.
func _humor_do_bot(i: int, p: Dictionary, f: Flyer, bot: BotPilot, dt: float) -> void:
	if variar_partida and not p.has("humor_t"):
		# D-149: no jogo, no começo cada bot espera um tempo diferente antes de
		# decidir (antes todos decidiam no primeiro quadro, sempre igual). Tirado
		# da semente sem gastar o sorteio (o resto continua igual).
		p["humor_t"] = fposmod(sin(float(_semente_partida) * 12.9898 + float(i) * 78.233) * 43758.5453, 1.0) * 10.0
	p["humor_t"] = float(p.get("humor_t", 0.0)) - dt
	var perfil := String(p["profile"])
	# parado demais? (quase não saiu do lugar em 8 s) -> muda tudo
	p["parado_t"] = float(p.get("parado_t", 0.0)) + dt
	if float(p["parado_t"]) > 6.0:
		var ant: Vector3 = p.get("parado_pos", f.kite.position)
		p["parado_pos"] = f.kite.position
		p["parado_t"] = 0.0
		if ant.distance_to(f.kite.position) < 4.0:
			p["humor_t"] = 0.0
	# D-352: alguém aparou uma pipa: os bots vêm em cima dele (covardia!)
	var aparador := _aparador_perto(i, f)
	if aparador >= 0 and int(p.get("alvo", -1)) != aparador and int(p.get("covardia_de", -2)) != aparador:
		p["covardia_de"] = aparador
		if _rng.randf() < COVARDIA_CHANCE:
			p["humor"] = "ataque"
			p["alvo"] = aparador
			p["humor_t"] = _rng.randf_range(8.0, 14.0)
			var ao: Flyer = players[aparador]["flyer"]
			bot.line_target = clampf(ao.line_length() + _rng.randf_range(0.0, 10.0), BOT_LINHA_MIN, BOT_LINHA_MAX)
			return
	if aparador < 0:
		p.erase("covardia_de")
	if float(p["humor_t"]) > 0.0 and not _alvo_sumiu(p):
		return
	# o "alto" primeiro chega lá em cima (dando linha), depois varia
	if perfil == "alto" and p.has("humor") and f.line_length() < bot.line_target - 8.0:
		p["humor_t"] = 2.0
		return
	# D-157: mais ação (o Lucas achou os bots fugindo e parados demais):
	# mais tempo atacando, menos se afastando
	# D-202: mais iniciativa ainda (o Lucas: os bots não vêm tentar me cortar)
	# D-329: o Lucas ainda via bot fugindo: menos tempo se afastando ("reposiciona")
	var pesos := {"ataque": 0.92, "reposiciona": 0.07, "defesa": 0.01}   # D-356: era 0,87/0,1/0,03
	match perfil:
		"cacador":
			pesos = {"ataque": 0.95, "reposiciona": 0.04, "defesa": 0.01}
		"fujao":
			pesos = {"ataque": 0.87, "reposiciona": 0.11, "defesa": 0.02}   # D-217: um pouco mais (o teste da D-202 caiu para 58%); D-323/D-329: foge menos
		"alto":
			pesos = {"ataque": 0.8, "reposiciona": 0.16, "defesa": 0.04}
		"tecnico":
			pesos = {"ataque": 0.9, "reposiciona": 0.09, "defesa": 0.01}
		"doido":
			pesos = {"ataque": 0.83, "reposiciona": 0.15, "defesa": 0.02}
	var r := _rng.randf()
	var humor := "ataque"
	for k in pesos:
		r -= float(pesos[k])
		if r <= 0.0:
			humor = k
			break
	p["humor"] = humor
	p["encara"] = 1 if perfil == "fujao" and _rng.randf() < 0.9 else 0   # D-157: o fujão às vezes encara; D-323: quase sempre; D-329: 9 em 10
	p["humor_t"] = _rng.randf_range(3.0, 6.0) if perfil == "doido" else _rng.randf_range(4.0, 8.0)   # D-356: era 5–10   # D-157: decide mais vezes; D-202: ainda mais
	p["varre_w"] = _rng.randf_range(1.6, 3.0)   # D-221: o ritmo de cada um varrer
	p["passa"] = _rng.randf_range(BOT_PASSA.x, BOT_PASSA.y)   # D-221: chega um pouco antes ou passa por cima; D-356: mais por cima
	p["mira_livre"] = _rng.randf_range(-25.0, 25.0) if perfil == "alto" else _rng.randf_range(-45.0, 45.0)
	# D-356: o Lucas: "os bots devem ser mais ativos e irem mais para cima"
	var faixa := BOT_FAIXA_ALTO if perfil == "alto" else BOT_FAIXA
	if humor == "defesa":
		faixa = Vector2(faixa.y, faixa.y + 8.0)   # D-157: se afasta menos
	bot.line_target = _rng.randf_range(faixa.x, faixa.y)
	# alvo: o caçador prefere você; os outros, a pipa mais perto (ou ao acaso)
	var alvo := -1
	if humor == "ataque":
		# D-185: você é o alvo preferido (o caçador quase sempre; os outros, metade das vezes)
		var vc: Flyer = players[0]["flyer"]
		var voce_no_alto := vc != null and not vc.cut and i != 0 and not aliados(i, 0)   # D-301: parceiro não ataca você
		# D-356: só vai atrás de quem a linha alcança (antes mirava pipa lá do
		# outro lado do bairro, ficava com a linha toda no máximo e parado)
		voce_no_alto = voce_no_alto and _alcanca(f, vc)
		if voce_no_alto and _rng.randf() < (0.95 if perfil == "cacador" else 0.75):   # D-202: era 0,8 / 0,5
			alvo = 0
		elif perfil == "doido" and not campeonato:
			alvo = _rng.randi_range(0, players.size() - 1)
		else:
			var melhor := INF
			for k in players.size():
				var o: Flyer = players[k]["flyer"]
				if k == i or o == null or o.cut or aliados(i, k):   # D-301: só o time de lá
					continue
				var d := o.kite.position.distance_to(f.kite.position) * _rng.randf_range(0.8, 1.25)
				if not _alcanca(f, o):
					d += 1000.0   # D-356: longe demais só se não tiver outro
				if d < melhor:
					melhor = d
					alvo = k
		if alvo >= 0 and alvo != i:
			var ao: Flyer = players[alvo]["flyer"]
			if ao != null:
				# pega a mesma altura do alvo (mais ou menos)
				bot.line_target = clampf(ao.line_length() + _rng.randf_range(-2.0, 12.0), 60.0 if perfil == "alto" else BOT_LINHA_MIN, BOT_LINHA_MAX)
	p["alvo"] = alvo


## D-356: a pipa do alvo está ao alcance da linha do bot (da mão dele)?
func _alcanca(f: Flyer, o: Flyer) -> bool:
	return o != null and o.kite.position.distance_to(f.hand_position) < BOT_LINHA_MAX + 5.0


## D-352: a chance de um bot largar o que fazia e ir em cima de quem aparou
## (o Lucas: "quando um bot apara uma pipa, os outros poderiam ser mais
## agressivos contra o que aparou, para fazer covardia")
const COVARDIA_CHANCE := 0.7
const COVARDIA_LONGE := 140.0   ## m: só vem quem está por perto


## Quem (não aliado) está aparando uma pipa perto do bot i (-1: ninguém).
func _aparador_perto(i: int, f: Flyer) -> int:
	var melhor := COVARDIA_LONGE
	var achou := -1
	for k in players.size():
		if k == i or aliados(i, k):
			continue
		var o: Flyer = players[k]["flyer"]
		if o == null or o.cut or o.holding <= 0:
			continue
		var d := o.kite.position.distance_to(f.kite.position)
		if d < melhor:
			melhor = d
			achou = k
	return achou


## D-330: a rajada (chegar junto mandando linha) só começa com o bico para
## cima e a pipa alta, e para se o bico deitar ou a pipa baixar
const RAJADA_BICO_COMECA := 45.0   ## graus
const RAJADA_BICO_PARA := 75.0     ## graus
const RAJADA_EL_MIN := 15.0        ## graus de elevação
var pilotagem_segura := true       ## só para o teste comparar com o jeito de antes
const ATAQUE_DE := 38.0   ## D-221: m para chegar junto mandando linha (D-202: 45, mas fazia a linha sobrar); D-356: 30 -> 38
const ATAQUE_RITMO := 0.2  ## D-356: s (em média) até partir para cima quando dá (era 0,3)
## D-356: o Lucas achou os bots parados e baixos. Mais linha (mais alto),
## chegam por cima do alvo e partem para cima mais vezes.
## (medido: linha de 100 m ou mais faz barriga e a pipa fica MAIS baixa, a
## ~20° do chão; a altura boa vem de 35 a 70 m de linha com o bico para cima)
const BOT_FAIXA := Vector2(35.0, 65.0)        ## m de linha sem alvo (era 25–60)
const BOT_FAIXA_ALTO := Vector2(65.0, 88.0)   ## o perfil "alto" (igual)
const BOT_LINHA_MIN := 30.0                   ## m: atacando, nunca menos que isso (era 20)
const BOT_LINHA_MAX := 88.0                   ## m (era 90)
const BOT_PASSA := Vector2(0.0, 10.0)         ## m além da pipa do alvo (era -2 a 8)


func _alvo_sumiu(p: Dictionary) -> bool:
	var a := int(p.get("alvo", -1))
	if String(p.get("humor", "")) != "ataque" or a < 0:
		return false
	if a >= players.size():
		return true
	var o: Flyer = players[a]["flyer"]
	return o == null or o.cut


## D-124: o que o bot faz por cima do piloto básico, com os MESMOS comandos
## do jogador: perto da pipa-alvo, manda linha ou dá puxadas (relô); laçado,
## reage (cada perfil do seu jeito); de vez em quando erra (tenteio para o
## lado errado, demora para reagir).
func _atitude_do_bot(i: int, p: Dictionary, f: Flyer, dt: float) -> void:
	var perfil := String(p["profile"])
	var rajada := float(p.get("rajada", 0.0))
	f.input.enrolar = f.holding > 0   # D-307: o bot traz a aparada enrolando (não fatia)
	if f.holding > 0:
		p["rajada"] = 0.0   # D-221: com avoada no aparo, traz (manda busca), sem rajada
		rajada = 0.0
	if _desafogar(i, p, f, dt):
		return
	# D-330: a rajada para se o bico deitou ou a pipa baixou (medido: as quedas
	# de bot começavam com a rajada mandando linha com o bico já de lado ou
	# para baixo, e a pipa mergulhava até o chão)
	if rajada > 0.0 and pilotagem_segura and (absf(f.nose_angle_deg()) > RAJADA_BICO_PARA or f.elevation_deg() < RAJADA_EL_MIN):
		p["rajada"] = 0.0
		rajada = 0.0
	if rajada > 0.0:
		p["rajada"] = rajada - dt
		f.input.haul_speed = float(p.get("rajada_v", -2.5))
		f.input.reel_in = false   # D-221: nunca as duas coisas juntas (dava NaN)
		return
	if _lacado(f):
		_relo_do_bot(p, f, perfil, dt)
		return
	p["relo_t"] = -1.0
	# D-221: linha sobrando demais (a pipa baixa e longe, "parada"): abraça a
	# linha como o jogador (até 5 m/s) para voltar ao jogo
	var bot_s: BotPilot = p["bot"]
	# D-330: só com o bico para cima (puxar com o bico deitado ou para baixo
	# era mergulhar a pipa no chão: medido nas quedas)
	var bico_ok := not pilotagem_segura or absf(f.nose_angle_deg()) < RAJADA_BICO_COMECA
	if bot_s != null and bico_ok and f.line_length() > bot_s.line_target + 15.0 and f.input.haul_speed <= 0.0:
		f.input.haul_speed = clampf((f.line_length() - bot_s.line_target) * 0.12, 2.0, 5.0)
		f.input.reel_in = false
	var alvo := int(p.get("alvo", -1))
	if String(p.get("humor", "")) != "ataque" or alvo < 0 or alvo >= players.size():
		return
	var o: Flyer = players[alvo]["flyer"]
	if o == null or o.cut:
		return
	var d := o.kite.position.distance_to(f.kite.position)
	if not _alcanca(f, o):
		p["humor_t"] = minf(float(p.get("humor_t", 0.0)), 1.0)   # D-356: fugiu do alcance: escolhe outro logo
	# D-221: vai de verdade até a pipa do alvo: quer a linha do tamanho da
	# distância da mão dele até ela (antes copiava o tamanho da linha do alvo,
	# que sai de outra laje: ficavam a ~70 m um do outro)
	var bot_a: BotPilot = p["bot"]
	if bot_a != null:
		var quer := o.kite.position.distance_to(f.hand_position) + float(p.get("passa", 4.0))
		bot_a.line_target = clampf(quer, BOT_LINHA_MIN, BOT_LINHA_MAX + 5.0)
	# D-221: a rajada (chegar junto mandando linha) só de perto e sem já
	# estar com linha sobrando (antes, de 45 m, mandava linha demais: a pipa
	# ia lá longe e baixa, parada)
	var pode_rajada := not pilotagem_segura or (absf(f.nose_angle_deg()) < RAJADA_BICO_COMECA and f.elevation_deg() > RAJADA_EL_MIN + 5.0)   # D-330
	if pode_rajada and d < ATAQUE_DE and f.line_length() < float(bot_a.line_target if bot_a != null else 999.0) + 10.0 and _rng.randf() < dt / ATAQUE_RITMO:   # D-202: parte para cima de mais longe (45 m) e mais vezes   # D-185: de mais longe ainda (era 20 m)   # D-157: parte para cima de mais longe e mais vezes (era 14 m, 1,5 s)
		# chega junto: manda linha para cruzar por cima (ou puxa, o técnico)
		# D-202: mais ágil: chega com a linha toda (4 m/s, o máximo do jogador)
		p["rajada"] = _rng.randf_range(1.5, 3.5)
		p["rajada_v"] = 4.0 if perfil == "tecnico" and _rng.randf() < 0.5 else -4.0


## D-329: o Lucas: "os bots afundam as pipas no chão". Com o bico deitado
## (de lado, quase para baixo) a folga do piloto não trazia o bico de volta:
## a pipa ficava parada de lado, descendo devagar até o chão (medido: bico a
## ~105° por 10 s). Agora, deitada, ele solta a carretilha (sem tensão, a
## rabiola e o vento endireitam a pipa), como o piloto já fazia com o bico
## além de 110°. Os mesmos comandos do jogador. Testados e piores: toques
## para o lado e, no chão, puxar a pipa arrastando até a mão.
const DEITADA_BICO := 75.0     ## graus: daqui para fora o bico está deitado
const DEITADA_ESPERA := 0.8    ## s deitada antes do primeiro toque


## Devolve true quando cuidou dos comandos (pipa no chão).
func _desafogar(i: int, p: Dictionary, f: Flyer, dt: float) -> bool:
	if not desafogar_ligado or f.line == null or _lacado(f):
		p["deitada_t"] = 0.0
		p["chao_t"] = 0.0
		return false
	# no chão: puxar arrastando até a mão foi testado e deixava a pipa mais
	# tempo no chão (medido em 3 partidas); fica como era
	if CHAO_PUXAR and f.kite_on_ground and f.holding == 0:
		p["chao_t"] = float(p.get("chao_t", 0.0)) + dt
		if float(p["chao_t"]) > CHAO_ESPERA:
			f.input.slack = 0.0
			f.input.free_spool = false
			f.input.reel_in = false
			f.input.pull = 0.0
			f.input.haul_speed = CHAO_PUXA
			if f.line_length() < CHAO_PEGA:
				_recolher_do_chao(i)
			return true
		return false
	p["chao_t"] = 0.0
	var nz := f.nose_angle_deg()
	if absf(nz) < DEITADA_BICO or f.elevation_deg() > 40.0:
		p["deitada_t"] = 0.0
		return false
	p["deitada_t"] = float(p.get("deitada_t", 0.0)) + dt
	if float(p["deitada_t"]) > DEITADA_ESPERA:
		# solta a carretilha: sem tensão, a rabiola e o vento endireitam a pipa
		# (o piloto só soltava assim com o bico além de 110°)
		f.input.reel_in = false
		f.input.haul_speed = 0.0
		f.input.pull = 0.0
		f.input.slack = 1.0
		f.input.free_spool = true
	return false


const CHAO_PUXAR := false
const CHAO_ESPERA := 3.0   ## s no chão antes de começar a puxar
const CHAO_PUXA := 6.0     ## m/s puxando a pipa caída (o máximo da mão do jogador)
const CHAO_PEGA := 14.0    ## m de linha: a pipa chegou perto, pega e sobe de novo


func _recolher_do_chao(i: int) -> void:
	var p: Dictionary = players[i]
	var f: Flyer = p["flyer"]
	world.combat.forget(f)
	world.remove_flyer(f)
	p["flyer"] = null
	p["chao_t"] = 0.0
	_relancar(i)


## Só para o teste comparar com o jeito de antes (D-329)
var desafogar_ligado := true


## D-177: relô de bot bom, com os mesmos comandos do jogador. Sente o
## encosto (as linhas se tocando dá para ver) e reage rápido (0,08–0,25 s,
## como um pipeiro atento); aí briga como se briga: puxa um instante para
## dar pressão e descarrega de uma vez (largada), tenteando enquanto a linha
## corre, e repete. De vez em quando ainda erra (puxa na hora errada).
const RELO_PUXA := 1.0         ## s abraçando (puxando) antes de soltar (D-185: era 0,22)
const RELO_SOLTA := Vector2(0.4, 0.65)  ## s descarregando em cada largada (D-185: era 0,7–1,3)
## D-185: no relô o bot usa a mão inteira, como o jogador: puxa até 6 m/s
## (abraçando) e descarrega a 4 m/s (o máximo de dar linha do jogador). Antes
## puxava a 4 e soltava a 3,5 e perdia sempre de quem só puxa (medido: 0 de 6).
const RELO_PUXA_V := 6.0
const RELO_REACAO_MIN := 0.25  ## D-259: s, a reação mais rápida do melhor bot no laço
const RELO_REACAO_MAX := 0.45
const RELO_RESPONDE := 0.7    ## D-259: chance (× mão) de responder puxada forte com puxada
const RELO_VE_PUXADA := 4.0   ## D-259: m/s de linha recolhendo que o bot vê como puxada forte
const RELO_SOLTA_V := 4.0
const RELO_TENTEIO := 0.28     ## s entre os toques enquanto descarrega


## D-251: título de cada rival (fixo pelo nome), do Pipeiro de rua (2) ao
## Mestre do céu (8), e a mão dele no relô (0 a 1) que vem do título: quem
## tem título mais alto briga melhor. Os mesmos comandos do jogador; só muda
## o tempo de reação, os erros e o quanto ele usa da mão.
static func nivel_do_bot(nome: String) -> int:
	return 2 + int(absi(hash(nome))) % 7


static func habilidade_do_nivel(nivel: int) -> float:
	return clampf(float(nivel - 2) / 6.0, 0.0, 1.0)


func _relo_do_bot(p: Dictionary, f: Flyer, perfil: String, dt: float) -> void:
	var hab := float(p.get("hab", 1.0))
	var t := float(p.get("relo_t", -1.0))
	if t < 0.0:
		# acabou de encostar: tempo de reação de cada um
		# D-259: reação de gente (o melhor pipeiro leva uns 0,25 s para sentir
		# o laço e reagir); antes o Mestre reagia em 0,08 s e o relô ficava
		# decidido antes de qualquer pessoa conseguir puxar.
		var reage := _rng.randf_range(lerpf(0.4, RELO_REACAO_MIN, hab), lerpf(0.8, RELO_REACAO_MAX, hab))
		if perfil == "tecnico" or perfil == "cacador":
			reage *= 0.7
		p["relo_reage"] = reage
		p["relo_fase"] = 1   # D-185: o ciclo começa puxando (abraçando)
		p["relo_fim"] = 0.0
		p["relo_aval"] = -10.0   # D-281: decide logo ao reagir
		t = 0.0
	t += dt
	p["relo_t"] = t
	if t < float(p["relo_reage"]):
		return
	var e := f.input
	e.reel_in = false
	# D-281 (Manda Busca: "arrebenta a linha que leva o atrito sempre no mesmo
	# ponto"; "ele puxa → vai pra mão dele; ele descarrega → vai pra pipa
	# dele; ele parado → reto, nunca pra mão"). O bot puxa no relô e olha o
	# cruzamento (o que todo mundo vê: o ponto andando pela linha de cada um).
	# Se o toque está parado na linha dele e correndo na do outro, ele está se
	# serrando: dá um toque para o bico (e a puxada) ir para o outro lado.
	# Bot fraco erra mais (descarrega, ou demora a ver). Mesmos comandos do
	# jogador; nenhuma informação escondida.
	_outro_puxando_forte(p, f, dt)   # (atualiza o que ele vê da linha do outro)
	var ren := _renovadas(f)
	if t - float(p.get("relo_aval", -10.0)) > lerpf(0.7, 0.25, hab) * (0.8 if perfil == "tecnico" else 1.0):
		p["relo_aval"] = t
		var erra := _rng.randf() < lerpf(0.45, 0.04, hab) * (1.4 if perfil == "doido" else 1.0)
		p["relo_jeito"] = "solta" if erra else "puxa"
		if not erra and ren.x >= 0.0 and ren.x < 0.8 * ren.y and ren.y > 1.0 and _rng.randf() < lerpf(0.35, 0.9, hab):
			var lado_n := -float(p.get("ultimo_lado", 1.0))
			p["ultimo_lado"] = lado_n
			e.kick_side = lado_n
			e.kick_spin = 0.0
			e.kick_scale = 1.0
			e.kick_base_shift = 0.0
			f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, world.time)
	# o difícil um pouco menos de mão que o profissional; D-251: e o título
	var mao := lerpf(0.55, 1.0, hab)
	var bot_p: BotPilot = p.get("bot")
	if bot_p != null and bot_p.difficulty.level == BotDifficulty.Level.DIFICIL:
		mao *= 0.85
	if String(p.get("relo_jeito", "puxa")) == "puxa" and (f.line == null or f.line_length() >= 12.0):
		e.haul_speed = RELO_PUXA_V * mao
	else:
		# descarregando (o erro do fraco, ou pouca linha para puxar)
		e.haul_speed = -RELO_SOLTA_V * mao


## D-281: linha renovada no cruzamento (m/s): x = a deste pipeiro, y = a
## do outro; x < 0 sem laço.
func _renovadas(f: Flyer) -> Vector2:
	if world == null or world.combat == null:
		return Vector2(-1.0, -1.0)
	for en in world.combat.engagements:
		if float(en.get("solto", 0.0)) > 0.0:
			continue
		if world.combat.piloto(en, "a") == f:
			return Vector2(float(en.get("ren_a", 0.0)), float(en.get("ren_b", 0.0)))
		if world.combat.piloto(en, "b") == f:
			return Vector2(float(en.get("ren_b", 0.0)), float(en.get("ren_a", 0.0)))
	return Vector2(-1.0, -1.0)


## D-259: o outro do laço está recolhendo linha rápido? Mede pelo
## comprimento da linha dele (o que se vê), não pelo comando.
func _outro_puxando_forte(p: Dictionary, f: Flyer, dt: float) -> bool:
	if world == null or world.combat == null:
		return false
	var outro: Flyer = null
	for en in world.combat.engagements:
		if world.combat.piloto(en, "a") == f:
			outro = world.combat.piloto(en, "b")
		elif world.combat.piloto(en, "b") == f:
			outro = world.combat.piloto(en, "a")
		if outro != null:
			break
	if outro == null or outro.line == null:
		p.erase("outro_len")
		return false
	var comp := outro.line_length()
	var antes := float(p.get("outro_len", comp))
	p["outro_len"] = comp
	var v := lerpf(float(p.get("outro_v", 0.0)), (antes - comp) / maxf(dt, 1e-4), 1.0 - exp(-dt / 0.1))
	p["outro_v"] = v
	return v > RELO_VE_PUXADA


## D-177: linha de bot — uma das linhas de resistência normal ou forte, a
## mesma regra (apply_line) da sua. Cada bot com a sua, pela semente.
## D-251: as linhas comuns (resistência 1,0 a 1,1); só os títulos mais altos
## (Rei da laje e Mestre do céu) usam as linhas 24; a Escudo (1,6) ninguém.
static func _linha_de_bot(i: int, seed_: int, hab := 0.0) -> int:
	var boas: Array = []
	var maxima := 1.3 if hab >= 0.8 else 1.1
	for k in Estilos.LINHAS.size():
		var r := float((Estilos.LINHAS[k] as Dictionary).get("resistencia", 1.0))
		if bool((Estilos.LINHAS[k] as Dictionary).get("raro", false)):
			continue   # D-333: as linhas raras não entram na escolha dos bots
		if r >= 1.0 and r <= maxima + 1e-3:
			boas.append(k)
	if boas.is_empty():
		return -1
	return int(boas[(i * 13 + seed_ * 7) % boas.size()])


## Coloca a sua pipa no alto com a pipa e a linha escolhidas.
## kite: pipa do catálogo (Estilos.ESTILOS); line_kind: linha (Estilos.LINHAS).
func launch_you(kite := -1, line_kind := -1, da_mao := false) -> void:
	if kite >= 0:
		you_style = clampi(kite, 0, Estilos.ESTILOS.size() - 1)
	if line_kind >= 0:
		you_line = clampi(line_kind, 0, Estilos.LINHAS.size() - 1)
	you_on_hand = false
	players[0]["style"] = you_style
	if da_mao:
		# D-078: largada de verdade — a pipa sai da mão com pouca linha e sobe
		# pela física, com o pipeiro dando linha e tenteando (subir()).
		_lancar_da_mao(0)
	else:
		_lancar(0)


## D-078: subida depois da largada. O pipeiro dá linha com o bico para cima
## e ela alta; dá uma puxadinha quando cai; com o bico de lado, segura e
## desbica para cima. Tudo pelos mesmos comandos do jogador (PilotInput/
## Pilot) — os bots sobem do mesmo jeito (D-079).
## Devolve 0 = subindo, 1 = no alto (o controle volta), -1 = caiu.
const SUBIDA_LINHA_INICIAL := 5.0   ## a linha mínima da carretilha
static var SUBIDA_ALTURA := 0.0         ## D-201: m acima da mão para terminar a subida
static var SUBIDA_ELEV := 25.0          ## ° abaixo disso desbica para subir; acima manda linha (D-201: era 35)
static var SUBIDA_TENTEIO := 0.35       ## D-201: s entre os toques do tenteio na subida (0 = sem)
static var SUBIDA_TENTEIO_FORCA := 1.0  ## D-201: o toque inteiro (como o seu)
const SUBIDA_LINHA := 10.0          ## D-079: com 10 m o controle é seu (o Lucas achou 20 m muito)
var subir_motivo := ""
## true: os bots também começam com a pipa na mão e sobem pela física (o jogo
## liga; os testes de combate deixam desligado para começar já no alto).
var largada_da_mao := false
## D-083: pontos da rabiola dos bots no jogo (0 = o da pipa; o jogo usa 12)
var rabiola_bots := 0
## D-143: comprimento dos pedaços da linha dos rivais (0 = o mesmo da sua,
## 1,25 m). Com 2,5 m a linha deles tem metade dos pontos: o vento, a pipa, o
## contato e o corte são os mesmos, só com menos pontos na linha (como a
## rabiola deles, D-083). A sua linha não muda.
var segmento_bots := 0.0
## D-143: passadas extras da linha dos rivais (-1 = as mesmas da sua). As
## passadas a mais deixam a linha firme de perto (D-086); de longe não se vê.
var passadas_bots := -1
## D-085: passadas extras nas linhas (o jogo usa 2, com 2 subpassos)
var passadas_extras := 0

var subindo: bool:
	get:
		return players.size() > 0 and bool(players[0].get("sub", false))


func subir(dt: float) -> int:
	return _subir(0, dt)


func _lancar_da_mao(i: int) -> void:
	_lancar(i, SUBIDA_LINHA_INICIAL, 30.0, 0.0)
	var p: Dictionary = players[i]
	if p["flyer"] != null:
		(p["flyer"] as Flyer).kite.calma = 0.4   # D-346: sai da mão sem tranco
	if p["flyer"] != null and RABIOLA_DESEMBOLA:
		(p["flyer"] as Flyer).rabiola_solta = 0.0   # D-206: sai embolada e desembola no ar
	p["sub"] = true
	p["sub_t"] = 0.0
	p["sub_toque"] = 0.3
	p["sub_ciclos"] = 0
	p["sub_fase"] = "tentear"


## Os bots descem para a laje e cada um coloca a sua no alto, um de cada vez.
func bots_para_a_mao() -> void:
	largada_da_mao = true
	for i in range(1, players.size()):
		var p: Dictionary = players[i]
		var f: Flyer = p["flyer"]
		if f != null:
			world.remove_flyer(f)
			p["flyer"] = null
		p["espera"] = 1.0 + 2.5 * i + _rng.randf_range(0.0, 1.5)


## D-275: a subida "tentando" (a sua, pelo COLOCAR NO ALTO), como no Manda
## Busca e na laje: o pipeiro dá linha e a pipa recua e murcha (cai um pouco,
## de bico baixo); dá o puxão e ela sobe; tenteia para um lado; dá linha de
## novo, puxa, tenteia para o outro... até ela ficar alta de verdade. Tudo
## pelos comandos de sempre (a física é a mesma; os bots continuam com a
## subida rápida da D-196).
var subida_tentando := false
const TENTANDO_RAPIDA_ATE := 9.0   ## m de linha da subida rápida antes de começar a tentar
const TENTANDO_CICLOS_MIN := 4      ## puxão-linha-toque no mínimo (vento forte: não acaba antes de ver)
const TENTANDO_ALTURA := 17.0    ## m acima da mão para terminar
const TENTANDO_LINHA_MAX := 36.0 ## m: com isso de linha, alta o bastante, termina
const TENTANDO_TEMPO_MAX := 20.0 ## s: no máximo (o controle volta)
const TENTANDO_DAR := 0.65       ## s dando linha (a pipa recua e murcha)
const TENTANDO_PUXAR := 0.3      ## s do puxão (ela sobe e puxa)
const TENTANDO_TENTEIO := 0.4    ## s do toque de lado (ela vai para o lado)


func _subir_tentando(i: int, dt: float) -> int:
	var p: Dictionary = players[i]
	var f: Flyer = p["flyer"]
	p["sub_t"] = float(p.get("sub_t", 0.0)) + dt
	p["sub_toque"] = float(p.get("sub_toque", 0.0)) - dt
	var e := f.input
	var elev := f.elevation_deg()
	var bico := f.nose_angle_deg()
	var altura := f.kite.position.y - (p["base"] as Vector3).y
	e.kick_base_shift = 0.0
	# os primeiros metros: a subida rápida de sempre (desbica até ela pegar vento)
	if f.line_length() < TENTANDO_RAPIDA_ATE:
		var r0 := _subir_rapido(i, dt, p, f, TENTANDO_RAPIDA_ATE)
		if r0 == 1:
			p["sub"] = true
			return 0
		return r0
	var ciclos_ok := int(p.get("sub_ciclos", 0)) >= TENTANDO_CICLOS_MIN
	if ciclos_ok and (altura >= TENTANDO_ALTURA and elev >= 30.0 or f.line_length() >= TENTANDO_LINHA_MAX and elev >= 30.0) or float(p["sub_t"]) > TENTANDO_TEMPO_MAX:
		e.haul_speed = 0.0
		e.kick_spin = 0.0
		p["sub"] = false
		return 1
	if f.kite.position.y < (p["base"] as Vector3).y - 1.0:
		e.haul_speed = 0.0
		subir_motivo = "caiu (y %.1f)" % f.kite.position.y
		p["sub"] = false
		return -1
	# bico de lado: segura e desbica para cima (como a subida rápida)
	if absf(bico) > 35.0:
		e.haul_speed = 0.0
		if float(p["sub_toque"]) <= 0.0:
			p["sub_toque"] = 0.35
			e.kick_side = signf(bico)
			e.kick_spin = signf(bico)
			e.kick_scale = 0.3
			e.kick_base_shift = minf(30.0, absf(bico))
			f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, world.time)
			p["sub_fase"] = "dar"
		return 0
	# baixa demais: tranquinhos para cima até ela subir
	if elev < 24.0:
		e.haul_speed = 0.6
		if float(p["sub_toque"]) <= 0.0:
			p["sub_toque"] = 0.45
			f.pilot.trigger(Pilot.Impulse.DESBICAR, world.time)
			p["sub_fase"] = "dar"
		return 0
	var fase := String(p.get("sub_fase", "tentear"))
	if float(p["sub_toque"]) > 0.0:
		# no meio de um passo: na fase de dar, a linha corre (ela recua e murcha)
		e.haul_speed = -6.0 if fase == "dar" else 0.0
		return 0
	# acabou o passo: o próximo. puxão (ela sobe e puxa) -> dá linha com
	# ela puxando (ela recua e murcha) -> toque de lado -> puxão...
	match fase:
		"dar":
			# deu linha: um toque de lado (um lado de cada vez)
			e.haul_speed = 0.0
			var lado := -float(p.get("sub_lado", -1.0))
			p["sub_lado"] = lado
			e.kick_side = lado
			e.kick_spin = lado
			e.kick_scale = 1.0
			f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, world.time)
			p["sub_fase"] = "tentear"
			p["sub_toque"] = TENTANDO_TENTEIO
		"tentear":
			p["sub_ciclos"] = int(p.get("sub_ciclos", 0)) + 1
			f.pilot.trigger(Pilot.Impulse.PUXAO, world.time)
			p["sub_fase"] = "puxar"
			p["sub_toque"] = TENTANDO_PUXAR
		_:
			p["sub_fase"] = "dar"
			p["sub_toque"] = TENTANDO_DAR
	return 0


func _subir(i: int, dt: float) -> int:
	var p: Dictionary = players[i]
	var f: Flyer = p["flyer"]
	if f == null or f.cut or f.line == null:
		subir_motivo = "sem pipa" if f == null else ("cortada" if f.cut else "sem linha")
		p["sub"] = false
		return -1
	if i == 0 and subida_tentando:
		return _subir_tentando(i, dt)
	return _subir_rapido(i, dt, p, f)


## D-196/D-201: a subida rápida (os bots; e os primeiros metros da sua).
func _subir_rapido(i: int, dt: float, p: Dictionary, f: Flyer, linha_fim := SUBIDA_LINHA) -> int:
	if not (i == 0 and subida_tentando):   # (a tentando já contou o tempo)
		p["sub_t"] = float(p.get("sub_t", 0.0)) + dt
		p["sub_toque"] = float(p.get("sub_toque", 0.0)) - dt
	var e := f.input
	var elev := f.elevation_deg()
	var bico := f.nose_angle_deg()
	e.kick_base_shift = 0.0
	if absf(bico) > 35.0:
		# bico de lado: segura a linha e desbica para cima (como o pipeiro
		# faz); dar linha agora faria a pipa girar mais (D-055)
		e.haul_speed = 0.0
		if float(p["sub_toque"]) <= 0.0:
			p["sub_toque"] = 0.35
			e.kick_side = signf(bico)
			e.kick_spin = signf(bico)
			e.kick_scale = 0.3
			e.kick_base_shift = minf(30.0, absf(bico))
			f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, world.time)
	elif elev < SUBIDA_ELEV:
		# D-196: baixa: vai desbicando (tranquinhos para cima) até ela subir,
		# como o pipeiro faz depois de jogar a pipa
		e.haul_speed = 0.6
		if float(p["sub_toque"]) <= 0.0:
			p["sub_toque"] = 0.45
			f.pilot.trigger(Pilot.Impulse.DESBICAR, world.time)
	else:
		e.haul_speed = -6.0     # bico para cima e alta: manda linha (D-199: 6 m/s; D-196: 4; antes 2)
		# D-201: e vai tenteando, um toque para cada lado, como o pipeiro
		# colocando no alto: a pipa vai para um lado recuando (o lado de lá
		# vai para trás, o de cá vem para a frente), volta, e no outro toque
		# vai para o outro lado. Toques mais fortes que o desbique de lado.
		if SUBIDA_TENTEIO > 0.0 and float(p["sub_toque"]) <= 0.0:
			p["sub_toque"] = SUBIDA_TENTEIO
			var lado := -float(p.get("sub_lado", -1.0))
			p["sub_lado"] = lado
			e.kick_side = lado
			e.kick_spin = lado
			e.kick_scale = SUBIDA_TENTEIO_FORCA
			e.kick_base_shift = 0.0
			f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, world.time)
	var altura := f.kite.position.y - (p["base"] as Vector3).y
	if (f.line_length() >= linha_fim and elev >= minf(28.0, SUBIDA_ELEV) and altura >= SUBIDA_ALTURA) or float(p["sub_t"]) > 30.0:
		e.haul_speed = 0.0
		e.kick_spin = 0.0
		p["sub"] = false
		return 1
	if f.kite.position.y < (p["base"] as Vector3).y - 1.0:
		e.haul_speed = 0.0
		subir_motivo = "caiu (y %.1f)" % f.kite.position.y
		p["sub"] = false
		return -1
	return 0


## Deixa você na laje sem pipa no alto (início do jogo ou depois do corte).
func put_you_on_hand() -> void:
	var eu := you()
	if eu != null and not eu.cut:
		world.remove_flyer(eu)
		players[0]["flyer"] = null
	elif eu != null:
		_para_a_mao()
	you_on_hand = true


## D-218: avoou (cortaram a sua ou a linha rompeu): você enrola na carretilha
## o pedaço de linha que ficou na mão até chegar a ponta, e só então pega
## outra pipa. A linha encolhe pela física (como recolher), a uns 5 m/s (no
## máximo ~10 s, mesmo com muita linha).
const ENROLAR_AVOOU_V := 10.0   ## m/s (D-218: 5; o Lucas achou demorado)
var enrolando_avoou := false


func _enrolar_avoou(dt: float) -> void:
	var eu: Flyer = players[0]["flyer"]
	enrolando_avoou = false
	if eu == null or not eu.cut or eu.line == null or _you_bot:
		return
	var resta := eu.line.rest_total()
	# chegou a ponta (sobram só os 2 últimos pedaços da física, ~1 m)
	if eu.line.size() <= 3 or resta <= 0.6:
		return
	enrolando_avoou = true
	eu.line.change_length(-maxf(ENROLAR_AVOOU_V, resta / 5.0) * dt)   # no máximo ~5 s
	players[0]["respawn"] = maxf(float(players[0]["respawn"]), 0.4)   # pipa nova só depois de enrolar


func _para_a_mao() -> void:
	var velha: Flyer = players[0]["flyer"]
	if velha != null and not velha.cut:
		world.remove_flyer(velha)   # D-225: nunca deixa uma pipa voando sem linha
	elif velha != null:
		velha.tag = -1
		velha.line = null
	players[0]["flyer"] = null
	players[0]["respawn"] = -1.0
	you_on_hand = true


## Pipa na mão: o que estava enroscado na sua linha vai para o estoque.
func _recolher() -> void:
	var eu := you()
	var trouxe := 0
	var vistas := {}
	# D-150: como de verdade, primeiro vem a SUA pipa para a mão; depois o
	# pipeiro desembola e guarda as aparadas (que vêm presas na sua)
	guardar.append([eu, false, true])
	# D-283: a avoada que você segurou pela linha (ou amarrou na sua) chegou
	# na mão: a linha dela vem junto para a mochila (toda, ou até o nó)
	if eu != null:
		if not linha_na_mao.is_empty() and linha_na_mao.get("av") == eu:
			_ganhar_linha(eu, int(linha_na_mao.get("tipo", eu.line_kind)), float(linha_na_mao.get("max", 0.0)))
		elif not no_da_linha.is_empty() and no_da_linha.get("av") == eu:
			_ganhar_linha(eu, int(no_da_linha.get("tipo", -1)), float(no_da_linha.get("m", 0.0)))
	for l in world.combat.links.duplicate():
		if l["catcher"] != eu:
			continue
		var av: Flyer = l["avoada"]
		if vistas.has(av):
			continue   # D-107: a mesma pipa embolada por dois lados conta uma vez
		vistas[av] = true
		if not av.captured:
			players[0]["catches"] = int(players[0]["catches"]) + 1
			players[0]["stock"] = int(players[0]["stock"]) + 1
			screen_events.append({"type": "aparada", "quem": 0})
			_ganhar_linha(av, av.line_kind, _linha_que_vem(av))   # D-283
			guardar.append([av, av.caught_by_tail and l["chain"] == av.tail, false])
		trouxe += 1
		av.captured = true
		if not _agendada(av):
			_remocoes.append([av, world.time])
	world.remove_flyer(eu)
	players[0]["flyer"] = null
	you_on_hand = true
	if trouxe > 0:
		_messages.append("Pipa na mão! %d para o estoque (estoque: %d)." % [trouxe, int(players[0]["stock"])])
	else:
		_messages.append("Pipa na mão. Escolha e coloque no alto de novo.")


## A pipa do catálogo vira física (D-064): velocidade muda o quanto ela anda
## e gira; rabiola muda o tamanho e o peso da rabiola (as "sem rabiola" levam
## uma curtinha, de 1,5 m, para a física continuar estável).
const RABIOLA_MIN := 10.0   ## m (D-199: 10; D-209: 15; D-211: o catálogo agora tem 10 ou 15 m, como o Lucas pediu)
## D-202: o estabilizador invisível das pipas "sem rabiola". Com 2,5 m elas
## capotavam (a face virava de um lado para o outro da linha 6–8 vezes em 4 s
## mandando linha: o "furacão"); a de 10 m não capota nenhuma vez.
static var ESTAB_SEM_RABIOLA := 2.5


## A rabiola de r metros (D-151/D-152/D-199): até 8 m de fitas de seda; o que
## passa de 8 m é de plástico bem fino (leve, fita fina), em mais pedaços.
## É jogo: mandando linha a pipa de rabiola comprida gira quase como as
## outras (o arrasto da rabiola comprida freava o giro pela metade).
## D-206: a rabiola sai embolada da mão e desembola no ar (os testes desligam)
static var RABIOLA_DESEMBOLA := true
## D-206: rabiola mais leve (o Lucas: "mais molenga e leve")
const RABIOLA_LEVE := 0.65


## D-212: a rabiola de 15 m voa como a de 10 m (o Lucas: "o movimento pode
## continuar o mesmo, não precisa deixar mais pesada ou mais lenta"): o mesmo
## arrasto total da de 10 m, espalhado pelos 15 m (fita mais fina por metro),
## e o peso a meio caminho entre a de 10 e a de 15 (com o peso todo da de 10
## a linha fazia "V" no cabresto: test_barriga). É física de verdade, só com
## outra fita.
const RABIOLA_VOO_IGUAL := 10.0
const RABIOLA_BOTS := 15.0   ## D-212: m


static func rabiola_voo_igual(d: KiteDefinition, r: float) -> void:
	var ref := KiteDefinition.pipa_rio()
	rabiola_comprida(ref, RABIOLA_VOO_IGUAL)
	d.tail_mass = lerpf(d.tail_mass, ref.tail_mass, 0.5)   # metade do caminho até o peso da de 10 m
	d.tail_drag_coefficient = ref.tail_drag_coefficient * RABIOLA_VOO_IGUAL / r
	d.tail_width = ref.tail_width
	d.rebuild()


## D-305: arrasto da rabiola ao longo dela (1 = igual em todas as direções).
## D-306: de volta a 1 (com menos, a pipa ficava solta e girava na puxada);
## a rabiola aparece inteira pelos redemoinhos (D-310).
static var RABIOLA_AO_LONGO := 1.0


## D-318: estica a rabiola até `m` metros com o mesmo peso e o mesmo arrasto
## no total (a pipa voa igual; cada metro fica mais leve e com menos arrasto,
## como fita fina comprida). Pontos: um a cada ~1,25 m (as comuns) ou ~1,6 m
## (as grandes).
static func rabiola_longa(d: KiteDefinition, m: float, gigante := false) -> void:
	if m <= d.tail_length:
		return
	d.tail_drag_coefficient *= d.tail_length / m
	d.tail_length = m
	d.tail_segments = RABIOLA_LONGA_PONTOS_GIGANTE if gigante else RABIOLA_LONGA_PONTOS
	d.rebuild()


const RABIOLA_LONGA_PONTOS := 30          ## D-318/D-319: 30 m (um ponto por metro)
const RABIOLA_LONGA_PONTOS_GIGANTE := 40  ## D-318/D-319: 40 m


static func rabiola_comprida(d: KiteDefinition, r: float) -> void:
	d.tail_length = r
	d.tail_arrasto_ao_longo = RABIOLA_AO_LONGO
	if r <= 8.0:
		d.tail_mass = 0.0015 * r * RABIOLA_LEVE
		d.tail_segments = clampi(roundi(r * 4.0), 8, 28)
		return
	d.tail_mass = (0.0015 * 8.0 + 0.0005 * (r - 8.0)) * RABIOLA_LEVE
	d.tail_segments = clampi(28 + roundi((r - 8.0) * 2.0), 28, 64)
	d.tail_width = 0.009   # fita fina (menos arrasto na rabiola comprida)
	d.tail_drag_coefficient *= 1.0 - 0.025 * (r - 8.0)   # 10 m: −5%, 20 m: −30%, 25 m: −42%
	d.spin_give_firme = true   # D-152: girando mandando linha mesmo com a rabiola comprida
	d.rebuild()


static func kite_for(estilo_i: int) -> KiteDefinition:
	var d := KiteDefinition.pipa_rio()
	var e: Dictionary = Estilos.ESTILOS[clampi(estilo_i, 0, Estilos.ESTILOS.size() - 1)]
	var v := float(e.get("velocidade", 55)) / 55.0
	d.pull_assist *= v
	d.spin_give_rate_deg *= clampf(v, 0.7, 1.4)
	d.nose_drag_rate /= clampf(v, 0.6, 1.4)
	# D-150: as pipas "gigante" levam a rabiola inteira (10, 20, 25 m); as
	# outras continuam até 8 m (como antes)
	var gigante := bool(e.get("gigante", false))
	# D-199: rabiola de pelo menos 10 m em todas que têm rabiola (o Lucas: as
	# pequenas ficavam feias); as comuns vão até 15 m, as gigantes até 25 m
	var r_cat := float(e.get("rabiola", 15))   # D-211: sem o número, 15 m
	var r := clampf(maxf(r_cat, RABIOLA_MIN), 1.5, 25.0 if gigante else 15.0)
	if r_cat <= 0.0:
		r = ESTAB_SEM_RABIOLA   # D-125: estabilizador invisível (não aparece nem enrosca); D-202: maior
	rabiola_comprida(d, r)
	if not gigante and d.tail_segments > 34:
		d.tail_segments = 34   # D-211: rabiola de 15 m com 34 pedaços (era 42): física mais leve
		d.rebuild()
	if not gigante and r > RABIOLA_VOO_IGUAL:
		rabiola_voo_igual(d, r)
	# D-318: a rabiola de verdade fica com 50 m (as comuns) e 100 m (as
	# grandes), voando como antes (o mesmo peso e o mesmo arrasto no total da
	# rabiola de antes, espalhados no comprimento todo)
	if r_cat > 0.0:
		rabiola_longa(d, Estilos.rabiola_m(e), gigante)
	if r_cat <= 0.0:
		d.tail_mass /= RABIOLA_LEVE   # D-206: o estabilizador invisível continua com o peso de antes (D-202)
	if gigante and r > 8.0:
		# D-151: rabiola gigante só sobe em pipa grande (como na vida real):
		# a pipa cresce com a rabiola (área e peso juntos, a vareta é a mesma)
		var esc := (1.2 + 0.025 * (r - 8.0)) * float(e.get("escala", 1.0))   # D-227: as pipas grandes
		var tri := PackedVector3Array()
		for q in d.triangles:
			tri.append(q * esc)
		d.triangles = tri
		var cantos := PackedVector3Array()
		for q in d.corners:
			cantos.append(q * esc)
		d.corners = cantos
		d.tow_point *= esc
		d.tail_attach *= esc
		d.reference_chord *= esc
		d.mass *= esc * esc
		d.inertia *= esc * esc * esc * esc
		d.rebuild()
	d.tail_hidden = float(e.get("rabiola", 5)) <= 0.0   # D-121: "sem rabiola" não mostra rabiola
	if d.tail_hidden:
		# D-125 (física autorizada só para estas): sem rabiola ela gira e
		# vira com vontade, mas não vira furacão — giro mandando linha um pouco
		# menor e, solta, o giro morre mais rápido
		d.spin_give_rate_deg *= 0.7
		d.spin_release_drag *= 2.2
	return d


## Força da pipa (g) no relô: multiplica a resistência da linha.
static func kite_strength(estilo_i: int) -> float:
	var e: Dictionary = Estilos.ESTILOS[clampi(estilo_i, 0, Estilos.ESTILOS.size() - 1)]
	return clampf(0.8 + float(e.get("forca", 100)) / 500.0, 0.85, 1.15)


## Linhas fictícias do jogo: resistência, espessura e peso (D-064).
## D-206: linha mais esticada no jogo (o Lucas: muita barriga, encostava no
## chão): o vento empurra menos a linha (menos arrasto). 1 = como antes.
static var LINHA_ESTICADA := 0.7


static func esticar_linha(f: Flyer, k: float) -> void:
	# só o arrasto: com a linha mais leve a física fazia "V" perto do cabresto
	f.line.drag_coefficient *= k


static func apply_line(f: Flyer, k: int, estilo_i := -1) -> void:
	if f.line == null:
		return
	var l: Dictionary = Estilos.LINHAS[clampi(k, 0, Estilos.LINHAS.size() - 1)]
	f.line_kind = clampi(k, 0, Estilos.LINHAS.size() - 1)   # D-283
	var forca: float = float(l["resistencia"]) * (kite_strength(estilo_i) if estilo_i >= 0 else 1.0)
	var grossura: float = float(l["grossura"])
	var peso: float = float(l["peso"])
	f.line.strength *= forca
	f.line.corte = float(l.get("corte", 1.0))   # D-181
	f.line.thickness *= grossura
	f.line.mass_per_particle *= peso
	for j in f.line.inv_mass.size():
		if f.line.inv_mass[j] > 0.0:
			f.line.inv_mass[j] /= peso


func _lancar(i: int, comprimento := LINHA_INICIAL, elevacao := 45.0, tensao := 3.0) -> void:
	var p: Dictionary = players[i]
	var velha: Flyer = p["flyer"]
	if velha != null:
		velha.tag = -1           # vira avoada de ninguém
		velha.line = null        # o pedaço que ficou na mão vai junto com o pipeiro
	var def := KiteDefinition.pipa_rio()
	if i > 0 and rabiola_bots_min > 0.0:
		# D-199: rabiola de pelo menos 10 m; D-212: os bots com 15 m, voando
		# como com a de 10 m (mesmo peso e arrasto total)
		rabiola_comprida(def, maxf(rabiola_bots_min, RABIOLA_BOTS))
		if def.tail_length > RABIOLA_VOO_IGUAL:
			rabiola_voo_igual(def, def.tail_length)
		rabiola_longa(def, Estilos.RABIOLA_COMUM_M)   # D-318: os bots também (D-319: 30 m)
	if i == 0:
		def = kite_for(you_style)
		def.spin_give_rate_deg = your_spin_rate * def.spin_give_rate_deg / KiteDefinition.pipa_rio().spin_give_rate_deg
		def.spin_kick_rate_deg = your_kick_deg
	if i > 0 and rabiola_bots > 0:
		def.tail_segments = rabiola_bots
	var f := world.add_flyer(def, p["base"], comprimento, elevacao, 0.0, true, tensao)
	f.extra_sweeps = passadas_extras
	if i > 0 and segmento_bots > 0.0:
		f.line.rest_length = maxf(f.line.rest_length, segmento_bots)
	if i > 0 and passadas_bots >= 0:
		f.extra_sweeps = passadas_bots
	if i == 0:
		apply_line(f, you_line, you_style)
	elif int(p.get("linha", -1)) >= 0:
		apply_line(f, int(p["linha"]), int(p.get("style", -1)))   # D-177: mesma regra da sua
	if LINHA_ESTICADA != 1.0:
		esticar_linha(f, LINHA_ESTICADA)
	f.tag = i
	f.equipe = time_de(i)   # D-302: parceiro não corta parceiro
	f.protecao = protecao_subida   # D-347: recém-subida: ninguém corta por uns segundos
	p["flyer"] = f
	p["respawn"] = -1.0
	# D-329: às vezes o bot sobe uma pipa rara (só o desenho muda: a pipa e a
	# rabiola da física são as mesmas dos outros bots)
	if i > 0 and eventos_ligados and not campeonato and (hora_lendaria > 0.0 or _rng_eventos.randf() < RARA_CHANCE):
		var est := _estilo_raro()
		raras[f] = est
		_messages.append("%s subiu uma pipa %s: %s! Corte e pegue." % [_nome(i), Economia.nome_raridade(est).to_upper(), String(Estilos.ESTILOS[est]["nome"])])


func _dono(id: int) -> int:
	if id < 0 or id >= world.flyers.size():
		return -1
	return (world.flyers[id] as Flyer).tag


## D-281: o placar do relô para quem jogou (como no Manda Busca): quanto
## durou, a linha renovada de cada um e o porquê, numa linha.
static func placar_relo(cortei: bool, t: float, ren_autor: float, ren_vitima: float) -> String:
	var sua := ren_autor if cortei else ren_vitima
	var dele := ren_vitima if cortei else ren_autor
	var por := ""
	if cortei:
		por = "a sua linha correu e a dele gastou num ponto só" if dele < 0.6 * sua else "a sua linha renovou mais"
	else:
		por = "o toque ficou num ponto só da sua linha" if sua < 0.6 * dele else "a linha dele renovou mais"
	return "%s em %s s · linha renovada: sua %s, dele %s m/s · %s" % ["Você cortou" if cortei else "Você foi cortado",
		String.num(t, 1).replace(".", ","), String.num(sua, 1).replace(".", ","), String.num(dele, 1).replace(".", ","), por]


func _evento(e: Dictionary) -> void:
	match e["type"]:
		"ruptura":
			var vitima := _dono(int(e["flyer"]))
			var autor := _dono(int(e.get("by", -1)))
			if vitima < 0:
				return
			players[vitima]["losses"] = int(players[vitima]["losses"]) + 1
			players[vitima]["respawn"] = PIPA_NOVA_APOS
			players[vitima]["streak"] = 0
			var ev := {"type": "corte", "autor": autor, "vitima": vitima, "pos": e.get("position", Vector3.INF)}
			var fv: Flyer = world.flyers[int(e["flyer"])]
			if raras.has(fv):
				ev["rara"] = int(raras[fv])   # D-333: cortou uma pipa rara
			if autor == 0 and not turmas.is_empty():
				_turma_cortada(vitima)   # D-334
			if e.has("relo_t"):
				# D-281: o placar do relô (cartão na tela de quem jogou)
				ev["relo_t"] = e["relo_t"]
				ev["ren_autor"] = e["ren_autor"]
				ev["ren_vitima"] = e["ren_vitima"]
			screen_events.append(ev)
			_zoeira_corte(autor, vitima)   # D-337
			if autor >= 0 and autor != vitima:
				_ponto_do_campeonato(autor, vitima)   # D-301
				players[autor]["cuts"] = int(players[autor]["cuts"]) + 1
				if vitima == chefe:
					# D-329: cortaram o Dono do Bairro
					screen_events.append({"type": "chefe_cortado", "autor": autor})
					_messages.append("%s cortou o DONO DO BAIRRO!" % ("Você" if autor == 0 else _nome(autor)))
				players[autor]["streak"] = int(players[autor]["streak"]) + 1
				_messages.append("%s cortou %s!" % [_nome(autor), _nome_obj(vitima)])
			else:
				_messages.append("A linha de %s rompeu!" % _nome_obj(vitima))
		"lacou":
			var x := _dono(int(e["flyer"]))
			var y := _dono(int(e["other"]))
			if x >= 0 and y >= 0:
				_messages.append("Laçou! %s × %s" % [_nome(x), _nome(y)])
		"enroscou":
			var quem := _dono(int(e["catcher"]))
			if quem >= 0:
				# D-304: o seu enganche não avisa (é só ir trazendo); o dos bots sim
				if quem > 0:
					_messages.append("Embolou na linha de %s!" % _nome_obj(quem))
		"embolo_firme":
			pass   # D-304: sem aviso
		"fatiou_solta":
			# D-162: pedaço solto fatiado (a tela mostra o estalo no ponto)
			screen_events.append({"type": "fatia", "pos": e["position"], "autor": _dono(int(e.get("by", -1)))})
		"decepou":
			if e.has("position"):
				screen_events.append({"type": "fatia", "pos": e["position"], "autor": _dono(int(e.get("by", -1)))})
			var quem := _dono(int(e["catcher"]))
			if quem >= 0:
				var parte := "rabiola" if bool(e["tail"]) else "linha"
				if quem > 0:
					_messages.append("%s fatiou a %s da avoada." % [_nome(quem), parte])
				else:
					_messages.append("FATIOU a %s da avoada!" % parte)
		"embolo":
			# D-150: duas pipas no ar enroscadas pela rabiola
			var q1 := _dono(int(e["flyer"]))
			var q2 := _dono(int(e["other"]))
			if q1 == 0 or q2 == 0:
				var outro_e := q2 if q1 == 0 else q1
				_messages.append("EMBOLO com %s! Puxa rápido até a linha esticar e dá toques!" % _nome(outro_e))
			elif q1 >= 0 and q2 >= 0:
				_messages.append("%s e %s no embolo!" % [_nome(q1), _nome(q2)])
		"desembolou":
			if _dono(int(e["flyer"])) == 0 or _dono(int(e["other"])) == 0:
				_messages.append("Desembolou! As pipas se soltaram.")
		"fatiou":
			# D-150: o pedaço de rabiola que caiu (o último solto) é lembrado
			# para ser desenhado com os laços e poder ser aparado no ar
			if bool(e.get("tail", false)) and not world.loose_chains.is_empty():
				var fid := int(e["flyer"])
				var dono_t := (world.flyers[fid] as Flyer).tag if fid >= 0 and fid < world.flyers.size() else -1
				rabiolas_soltas[world.loose_chains.back()] = int(players[dono_t]["style"]) if dono_t >= 0 and dono_t < players.size() else 0
			if bool(e.get("voando", false)):
				var quem3 := _dono(int(e["catcher"]))
				var vitima := _dono(int(e["flyer"]))
				if quem3 == 0:
					_messages.append("FATIOU a rabiola de %s!" % _nome(vitima))
				elif vitima == 0:
					_messages.append("%s fatiou a sua rabiola!" % _nome(quem3))
		"tirou_do_aparo":
			# D-152: cortaram a linha da pipa que estava no aparo de alguém
			var quem_t := _dono(int(e.get("by", -1)))
			var de_quem := _dono(int(e.get("catcher", -1)))
			if quem_t == 0:
				_messages.append("TIROU DO APARO de %s! Agora apara ela!" % _nome(de_quem))
			elif de_quem == 0:
				_messages.append("%s tirou a pipa do seu aparo!" % _nome(quem_t))
			elif quem_t >= 0 and de_quem >= 0:
				_messages.append("%s tirou a pipa do aparo de %s." % [_nome(quem_t), _nome(de_quem)])
		"soltou":
			if _dono(int(e["catcher"])) == 0:
				_messages.append("Tenteou e a avoada saiu do aparo.")
		"aparada":
			var quem := _dono(int(e["catcher"]))
			if quem >= 0:
				players[quem]["catches"] = int(players[quem]["catches"]) + 1
				players[quem]["stock"] = int(players[quem]["stock"]) + 1
				screen_events.append({"type": "aparada", "quem": quem})
				_messages.append("MANDA BUSCA! %s aparou a pipa." % _nome(quem))
				var idx := int(e["flyer"])
				if quem == 0 and idx >= 0 and idx < world.flyers.size():
					var av: Flyer = world.flyers[idx]
					_ganhar_linha(av, av.line_kind, _linha_que_vem(av))   # D-283
					if not _ja_guardando(av):
						guardar.append([av, av.caught_by_tail, false])


func _nome(i: int) -> String:
	return "Você" if i == 0 else String(players[i]["name"])


func _nome_obj(i: int) -> String:
	return "você" if i == 0 else String(players[i]["name"])


func _ja_guardando(f: Flyer) -> bool:
	for g in guardar:
		if g[0] == f:
			return true
	return false


func take_guardar() -> Array:
	var g := guardar
	guardar = []
	return g


func take_screen_events() -> Array:
	var e := screen_events
	screen_events = []
	return e


# ---------------- D-119: xepa (andando pelo mapa) ----------------

const XEPA_ALCANCE := 1.3     ## m (no plano) da mão até a pipa caída para pegar
const LINHA_ALCANCE := 1.1    ## m (no plano) da mão até a linha de uma avoada para agarrar
const AMARRA_ACIMA := 4.0     ## m da sua linha acima da mão onde a avoada fica amarrada


## Avoadas que dá para pegar com a mão (cortadas, sem dono, ainda no jogo).
# ---------------- D-320: a marimba ----------------
## A marimba jogada (null = na lata, ou guardada). `marimba_mao`: onde está a
## lata (a sua mão); `marimba_puxando`: segurando o PUXAR. `marimba_eventos`:
## "enroscou", "pegou:<o que fez>", "voltou", "soltou" (o jogo mostra).
var marimba: Marimba = null
var marimba_mao := Vector3.ZERO
var marimba_puxando := false
var marimba_eventos: Array = []
## D-320: a linha da marimba chegou à mão com a avoada presa: segurando PUXAR,
## a linha (ou a rabiola) dela vem até a mão, a pipa chega e vai para o
## estoque. {av, cadeia, idx, w}
var marimba_trazendo := {}
const MARIMBA_TRAZ := 6.0      ## m/s: puxando, a avoada vem pela linha/rabiola dela
const MARIMBA_NA_MAO := 1.5    ## m: a pipa chegou na mão (vai para o estoque)


## D-341: com menos linha que isso entre o enrosco e a pipa, a marimba traz a
## pipa para o estoque em vez de deixar você segurando a linha dela.
const MARIMBA_LINHA_MIN := 12.0


## D-339: a avoada está presa na sua marimba (enroscada ou vindo)?
func _na_marimba(fl: Flyer) -> bool:
	if fl == null:
		return false
	if marimba != null and marimba.alvo.get("av") == fl:
		return true
	return not marimba_trazendo.is_empty() and marimba_trazendo.get("av") == fl


## Marimba fora da lata: voando, presa ou trazendo uma avoada.
func marimba_ativa() -> bool:
	return marimba != null or not marimba_trazendo.is_empty()


## Joga a marimba da mão (força de 0 a 1). Só com a mão livre (sem pipa no
## alto, sem segurar linha ou rabiola).
func jogar_marimba(mao: Vector3, dir: Vector3, forca: float) -> bool:
	if _you_bot or marimba_ativa():
		return false
	var eu := you()
	if eu != null and not eu.cut:
		return false
	if not linha_na_mao.is_empty() or not rabiola_na_mao.is_empty():
		return false
	marimba_mao = mao
	marimba = Marimba.new(mao, dir, forca)
	return true


## Guarda a marimba na lata (a linha enrola toda na hora).
func guardar_marimba() -> void:
	if marimba != null:
		marimba.largar()
	marimba = null
	_soltar_trazendo()
	marimba_puxando = false


func _passo_marimba(dt: float) -> void:
	if marimba == null:
		return
	var avs: Array = []
	for f in world.flyers:
		if _avoada_livre(f):
			avs.append(f)
	# D-339: a avoada presa saiu do céu (por qualquer motivo): desenrosca
	var presa: Flyer = marimba.alvo.get("av")
	if presa != null and not world.flyers.has(presa):
		marimba.largar()
		marimba_eventos.append("soltou")
	var ev := marimba.passo(dt, world.wind, world.time, marimba_mao, marimba_puxando, avs, world.terreno, world.obstacles)
	match ev:
		"enroscou", "soltou":
			marimba_eventos.append(ev)
		"voltou":
			marimba = null
			marimba_eventos.append(ev)
		"chegou":
			_comecar_a_trazer()


## O ponto preso da avoada chegou na mão: a marimba volta para a lata e a mão
## segura ali; puxando, o resto vem (ver `_trazer_pela_marimba`).
func _comecar_a_trazer() -> void:
	var al: Dictionary = marimba.alvo.duplicate()
	marimba.largar()
	marimba = null
	var av: Flyer = al.get("av")
	if av == null or not world.flyers.has(av) or not _avoada_livre(av):
		marimba_eventos.append("soltou")
		return
	var c: ParticleChain = al["cadeia"]
	var idx := int(al["idx"])
	# D-327: pela linha, a linha da avoada chega na sua mão e fica com você
	# (como pegar com a mão, D-119): você comanda, solta ou amarra na sua.
	# Pela rabiola ou pela pipa, ela vem até a mão e vai para o estoque.
	# D-341: com pouca linha até a pipa (enroscou perto dela), segurar ficava
	# uma pipa num fiapo de linha que revirava no vento sozinha: ela vem para
	# a mão e vai para o estoque, como pela pipa
	var ate_a_pipa := 0.0
	if c == av.trailing_line:
		for j in range(idx, c.size() - 1):
			ate_a_pipa += c.rest[j]
	if c == av.trailing_line and you() == null and linha_na_mao.is_empty() and idx < c.size() - 2 \
			and ate_a_pipa >= MARIMBA_LINHA_MIN:
		_segurar_linha(av, c, idx, marimba_mao)
		# começa calma na sua mão (sem o balanço de quando vinha rebocada)
		av.rebocada = false
		av.kite.angular_velocity = Vector3.ZERO
		marimba_eventos.append("pegou:segurou")
		return
	marimba_trazendo = {"av": av, "cadeia": c, "idx": idx, "w": c.inv_mass[idx]}
	av.rebocada = true   # D-327
	marimba_eventos.append("chegou")


func _soltar_trazendo() -> void:
	if marimba_trazendo.is_empty():
		return
	var c: ParticleChain = marimba_trazendo["cadeia"]
	var idx := int(marimba_trazendo["idx"])
	var av_s: Flyer = marimba_trazendo.get("av")
	if av_s != null:
		av_s.rebocada = false   # D-327
	if c != null and idx < c.size() and float(marimba_trazendo["w"]) > 0.0:
		c.inv_mass[idx] = float(marimba_trazendo["w"])
	marimba_trazendo = {}


## Como a rabiola segura na mão (D-221): o ponto preso fica na mão e, puxando,
## os pedaços entre ele e a pipa encolhem (a linha passa pela mão para a
## lata): a pipa vem de verdade, arrastada pela linha dela.
func _trazer_pela_marimba(dt: float) -> void:
	if marimba_trazendo.is_empty():
		return
	var av: Flyer = marimba_trazendo["av"]
	var c: ParticleChain = marimba_trazendo["cadeia"]
	if not world.flyers.has(av) or not _avoada_livre(av) or (c != av.trailing_line and c != av.tail) or c.size() < 2:
		_soltar_trazendo()
		marimba_eventos.append("soltou")
		return
	var idx := mini(int(marimba_trazendo["idx"]), c.size() - 1)
	c.pos[idx] = marimba_mao
	c.prev[idx] = marimba_mao
	c.vel[idx] = Vector3.ZERO
	c.inv_mass[idx] = 0.0
	# a pipa fica na ponta da linha dela e no começo da rabiola
	var ponta := c.size() - 1 if c == av.trailing_line else 0
	var a := mini(idx, ponta)
	var b := maxi(idx, ponta)
	if marimba_puxando and b > a:
		var junta := MARIMBA_TRAZ * dt / float(b - a)
		for i in range(a, b):
			c.rest[i] = maxf(c.rest[i] - junta, 0.01)
	var resta := 0.0
	for i in range(a, b):
		resta += c.rest[i]
	if av.kite.position.distance_to(marimba_mao) < MARIMBA_NA_MAO or resta < 0.4:
		_soltar_trazendo()
		_xepa(av)
		marimba_eventos.append("pegou:xepa")


func _avoada_livre(f: Flyer) -> bool:
	return f.tag < 0 and f.cut and not f.captured and f.caught_by == null and players[0]["flyer"] != f


## Mão do pipeiro em `mao`: pega uma avoada ao alcance. Retorna o que fez:
## "xepa" (pipa caída/baixa vai para o estoque), "amarrou" (a linha da avoada
## foi amarrada na sua linha no alto e voa junto), "pegou" (você estava sem
## pipa no alto: agarrou a linha da avoada e agora ela é a sua) ou "".
## Só mexe no estado do jogo, como a aparada: a física continua a mesma.
func xepar(mao: Vector3) -> String:
	if _you_bot:
		return ""
	if not rabiola_na_mao.is_empty():
		var agora := world.time
		_puxar_rabiola(clampf(agora - float(rabiola_na_mao.get("t", agora)), 0.0, 0.1), mao)   # D-221: puxando pela rabiola
		if not rabiola_na_mao.is_empty():
			rabiola_na_mao["t"] = agora
		return ""
	for f in world.flyers:
		var av: Flyer = f
		if not _avoada_livre(av) or _agendada(av) and not av.lost:
			continue
		var k := av.kite.position
		if Vector2(k.x - mao.x, k.z - mao.z).length() < XEPA_ALCANCE and k.y > mao.y - 2.2 and k.y < mao.y + 1.0:
			_xepa(av)
			return "xepa"
	for f in world.flyers:
		var av: Flyer = f
		# D-137: também a linha caída no chão (abaixa e pega) e a de avoada que já
		# ia sumir ou com a pipa no chão
		if not _avoada_livre(av) or av.trailing_line == null:
			continue
		var tl := av.trailing_line
		var perto := -1
		for i in tl.size():
			var q := tl.pos[i]
			if Vector2(q.x - mao.x, q.z - mao.z).length() < LINHA_ALCANCE and q.y > mao.y - 1.6 and q.y < mao.y + 1.1:
				perto = i
				break
		if perto < 0:
			continue
		var eu := you()
		if eu != null and not eu.cut and eu.line != null and not you_on_hand:
			_amarrar(av, tl, perto, eu)
			return "amarrou"
		if eu == null and you_on_hand and perto < tl.size() - 2 and linha_na_mao.is_empty():
			_segurar_linha(av, tl, perto, mao)
			return "segurou"
	# D-221: a rabiola da avoada passando ao alcance da mão: pega por ela
	if rabiola_na_mao.is_empty():
		for f in world.flyers:
			var av: Flyer = f
			if not _avoada_livre(av) or av.tail == null or av.kite.definition.tail_hidden:
				continue
			var tt := av.tail
			for i in range(tt.size() - 1, -1, -1):
				var q := tt.pos[i]
				if Vector2(q.x - mao.x, q.z - mao.z).length() < LINHA_ALCANCE and q.y > mao.y - 1.6 and q.y < mao.y + 1.1:
					_pegar_pela_rabiola(av, i, mao)
					return "rabiola"
	return ""


## D-227: pegar com o bambu. A vara inteira (de a até a ponta b) encosta: a
## pipa, a linha ou a rabiola de uma avoada que passar a menos de BAMBU_RAIO
## da vara. (Com a mão sozinha o ponto era só a ponta e a pipa passava "por
## dentro" do bambu sem pegar; e a avoada que um bot estava indo buscar não
## valia.) Devolve "" ou o que pegou ("xepa", "segurou", "rabiola").
const BAMBU_RAIO := 0.7


func xepar_bambu(a: Vector3, b: Vector3) -> String:
	if _you_bot or not rabiola_na_mao.is_empty():
		return ""
	var melhor := ""
	var melhor_d := BAMBU_RAIO
	var alvo: Array = []
	for f in world.flyers:
		var av: Flyer = f
		if not _avoada_livre(av):
			continue
		var dk := _dist_segmento(av.kite.position, a, b)
		if dk < melhor_d + 0.3:   # a pipa é grande: um pouco mais de folga
			melhor_d = dk - 0.3
			melhor = "xepa"
			alvo = [av]
		for c in [av.trailing_line, av.tail]:
			if c == null:
				continue
			var ch: ParticleChain = c
			for i in ch.size():
				var d := _dist_segmento(ch.pos[i], a, b)
				if d < melhor_d:
					melhor_d = d
					melhor = "segurou" if c == av.trailing_line else "rabiola"
					alvo = [av, i]
	if melhor == "":
		return ""
	var av2: Flyer = alvo[0]
	match melhor:
		"xepa":
			_xepa(av2)
		"segurou":
			if you() != null or not you_on_hand or not linha_na_mao.is_empty() or int(alvo[1]) >= av2.trailing_line.size() - 2:
				return ""
			_segurar_linha(av2, av2.trailing_line, int(alvo[1]), b)
		"rabiola":
			if av2.kite.definition.tail_hidden:
				return ""
			_pegar_pela_rabiola(av2, int(alvo[1]), b)
	return melhor


static func _dist_segmento(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## D-221: pegou a avoada pela rabiola: a mão segura a rabiola ali (física:
## esse pedaço fica preso na mão) e vai puxando, juntando a rabiola, até a
## pipa chegar; aí ela vai para o estoque (enrola a rabiola e guarda nas
## costas, como a xepa).
var rabiola_na_mao := {}
const RABIOLA_PUXA := 2.5   ## m/s juntando a rabiola


func _pegar_pela_rabiola(av: Flyer, idx: int, mao: Vector3) -> void:
	world.combat.forget(av)
	rabiola_na_mao = {"av": av, "idx": idx, "mao": mao, "t": world.time}
	_messages.append("Pegou pela rabiola! Puxando a pipa…")


func _puxar_rabiola(dt: float, mao: Vector3) -> void:
	if rabiola_na_mao.is_empty():
		return
	var av: Flyer = rabiola_na_mao["av"]
	if not world.flyers.has(av) or av.captured or av.tail == null or not av.cut:
		rabiola_na_mao = {}
		return
	var tt := av.tail
	var idx := mini(int(rabiola_na_mao["idx"]), tt.size() - 1)
	rabiola_na_mao["mao"] = mao
	tt.pos[idx] = mao
	tt.prev[idx] = mao
	tt.vel[idx] = Vector3.ZERO
	tt.inv_mass[idx] = 0.0
	# junta a rabiola entre a pipa e a mão (os pedaços encolhem)
	var junta := RABIOLA_PUXA * dt / float(maxi(idx, 1))
	for i in idx:
		tt.rest[i] = maxf(tt.rest[i] - junta, 0.01)
	var resta := 0.0
	for i in idx:
		resta += tt.rest[i]
	if av.kite.position.distance_to(mao) < 1.4 or resta < 0.4:
		rabiola_na_mao = {}
		_xepa(av)


# ---------------- D-133: segurar a linha da avoada e amarrar na sua ----------------

## D-283: pegou uma pipa (aparou, pegou na mão, pela linha, na laje): a linha
## que veio com ela vai para a sua mochila, somando com a mesma linha que você
## já tem. Uma vez por pipa. `metros` de linha; vira jardas.
const M_POR_JARDA := 0.9144


func _linha_que_vem(av: Flyer) -> float:
	if av == null:
		return 0.0
	if av.cut:
		return av.trailing_line.rest_total() if av.trailing_line != null else 0.0
	return 0.0


func _ganhar_linha(av: Flyer, tipo: int, metros: float) -> void:
	# D-329: a pipa rara que você pegou (aparou ou pegou na mão)
	if av != null and raras.has(av):
		screen_events.append({"type": "rara", "estilo": int(raras[av])})
		_messages.append("Você pegou a pipa %s %s!" % [Economia.nome_raridade(int(raras[av])).to_upper(), String(Estilos.ESTILOS[int(raras[av])]["nome"])])
		raras.erase(av)
	if av == null or tipo < 0 or av.has_meta("linha_ganha"):
		return
	var jd := int(floorf(metros / M_POR_JARDA))
	if jd < 1:
		return
	av.set_meta("linha_ganha", true)
	screen_events.append({"type": "linha_ganha", "tipo": tipo, "jd": jd})


## {"av": Flyer} enquanto você segura a ponta da linha de uma avoada no alto.
var linha_na_mao := {}


## D-137: agarrou a linha da avoada: o pedaço de baixo da mão cai solto e o
## de cima (até a pipa) já fica na sua mão como a sua linha — dá para
## desbicar, puxar e mandar com os mesmos comandos de sempre (a física é a
## mesma). A linha ainda é a da avoada até você dar o nó na sua (AMARRAR).
func _segurar_linha(av: Flyer, tl: ParticleChain, idx: int, mao: Vector3) -> void:
	# D-352: a linha INTEIRA da avoada é sua para mandar (o Lucas: pegou nos
	# 50 m de uma avoada com 100 m, tem que poder usar os 100). O pedaço de
	# baixo da mão sai do desenho (D-227), mas conta: vem da mão como linha.
	var inteira := tl.rest_total()
	_pegar_pela_linha(av, tl, idx, mao)
	# D-139: dá para mandar linha só até acabar a linha da avoada; para mandar
	# mais, tem que dar o nó na sua
	linha_na_mao = {"av": av, "max": maxf(inteira, av.line.rest_total()), "tipo": av.line_kind}
	_messages.append("Segurou a linha da avoada! Comande a pipa e amarre na sua linha.")


## Larga o "segurando" se a pipa deixou de ser sua (cortaram, caiu).
func _mao_na_linha() -> void:
	if linha_na_mao.is_empty():
		return
	var av: Flyer = linha_na_mao["av"]
	if not world.flyers.has(av) or you() != av or av.cut or av.line == null:
		linha_na_mao = {}
		return
	# D-139: acabou a linha da avoada: não dá mais linha (só puxar) até o nó
	if av.input.haul_speed < 0.0 and av.line.rest_total() >= float(linha_na_mao.get("max", INF)) - 0.05:
		av.input.haul_speed = 0.0


## D-221: arrebentar a sua linha de propósito, perto da mão: a pipa vai
## embora como avoada (com a linha dela), e dá para pegar de novo e amarrar
## na sua linha, como qualquer avoada. A linha rompe pela física (desgaste
## além da resistência, como num corte), sem dar corte para ninguém.
func arrebentar_minha() -> bool:
	var eu := you()
	if eu == null or eu.cut or eu.line == null or eu.line.size() < 3 or _you_bot:
		return false
	eu.line.last_contact = null
	eu.line.add_wear(1, 0.5, eu.line.strength * 3.0)
	linha_na_mao = {}
	no_da_linha = {}
	_messages.append("Você arrebentou a sua linha: a pipa virou avoada!")
	return true


## Soltar a linha (sem amarrar): para de contar como "segurando" (a pipa
## continua na sua mão; recolha ou corte como uma pipa sua).
func soltar_linha() -> void:
	linha_na_mao = {}


## Depois do nó: a linha passa a ser a da sua carretilha (com os atributos da
## linha equipada).
func amarrar_na_linha() -> bool:
	if linha_na_mao.is_empty():
		return false
	var av: Flyer = linha_na_mao["av"]
	var linha_na_mao_antes: Dictionary = linha_na_mao
	linha_na_mao = {}
	if not world.flyers.has(av) or you() != av or av.line == null:
		return false
	no_da_linha = {"av": av, "m": av.line.rest_total(), "tipo": av.line_kind, "inteira": float(linha_na_mao_antes.get("max", av.line.rest_total()))}
	av.set_meta("linha_ganha", true)   # D-352: a linha dela já entrou na sua carretilha (no nó)
	apply_line(av, you_line, you_style)
	_messages.append("Nó dado! A avoada agora está na sua linha.")
	return true


## D-139: onde fica o nó (metros de linha contados da pipa) na sua linha, depois
## de amarrar uma avoada: dali até a pipa é a linha dela, dali até a mão a sua.
var no_da_linha := {}


## Quanto de linha dá para ter na mão segurando a avoada sem nó (INF = sem limite).
func limite_de_linha() -> float:
	if linha_na_mao.is_empty():
		return INF
	return float(linha_na_mao.get("max", INF))


# ---------------- D-168: pegar a pipa que arriou na sua laje ----------------

const ROUBO_ALCANCE := 2.0       ## m (no plano) da mão até a pipa arriada
const ROUBO_BOT_LAJE := 4.0      ## m: o bot vai até a pipa que arriou na laje dele
const ROUBO_BOT_ESPERA := 2.5    ## s com a pipa parada ali até o bot decidir (e chegar)
const ROUBO_BOT_CHANCE := 0.5    ## metade dos bots pega; os outros deixam ali

## Pipa de outro (ainda na linha do dono, ou no aparo de outra pessoa) arriada
## ao alcance de `mao`: o pipeiro `quem` pode arrebentar a linha e ficar com
## ela, ou deixar. Só estado do jogo, como a xepa: a física continua a mesma.
func roubavel(mao: Vector3, quem := 0, alcance := ROUBO_ALCANCE) -> Flyer:
	if quem == 0 and _you_bot:
		return null
	var minha: Flyer = players[quem]["flyer"]
	for f in world.flyers:
		var fl: Flyer = f
		if fl == minha or fl.captured or fl.lost:
			continue
		var alheia := (fl.cut and fl.caught_by != null and fl.caught_by != minha) or (not fl.cut and fl.tag >= 0 and fl.tag != quem)
		if not alheia:
			continue
		var k := fl.kite.position
		if Vector2(k.x - mao.x, k.z - mao.z).length() < alcance and k.y > mao.y - 2.2 and k.y < mao.y + 1.0:
			if quem == 0 and not _caiu_na_sua_laje(fl):
				continue
			return fl
	return null


## D-227: você só pega a pipa dos outros que CAIU NA SUA LAJE (você em cima de
## uma casa, a pipa no chão dela e o dono longe, em outra casa). Na rua, do
## lado do bot com a pipa arriada no chão, não vale.
const LAJE_MIN := 1.5   ## m: acima disto você está em cima de uma casa


func _caiu_na_sua_laje(fl: Flyer) -> bool:
	var base: Vector3 = players[0]["base"]
	if base.y < LAJE_MIN:
		return false
	var k := fl.kite.position
	if k.y < base.y - 0.6 or k.y > base.y + 1.6:
		return false   # não está no chão da sua laje
	var dono := fl.tag if (not fl.cut and fl.tag >= 0) else -1
	if dono > 0:
		var b_dono: Vector3 = players[dono]["base"]
		if Vector2(b_dono.x - base.x, b_dono.z - base.z).length() < 8.0 and absf(b_dono.y - base.y) < 1.5:
			return false   # o dono está ali do lado, na mesma laje
	return true


## Você arrebenta a linha da pipa arriada perto da sua mão e ela vai para o
## seu estoque. Retorna true se pegou.
func roubar(mao: Vector3) -> bool:
	var fl := roubavel(mao)
	if fl == null:
		return false
	_roubar(fl, 0)
	return true


func _roubar(fl: Flyer, ladrao: int) -> void:
	var dono := fl.tag if (not fl.cut and fl.tag >= 0) else -1
	var nome_dono := _nome(dono) if dono >= 0 else ""
	var de_quem := -1
	if fl.cut and fl.caught_by != null:
		de_quem = fl.caught_by.tag
	if dono >= 0:
		players[dono]["flyer"] = null
		players[dono]["losses"] = int(players[dono]["losses"]) + 1
		players[dono]["streak"] = 0
		fl.tag = -1
	world.combat.forget(fl)
	fl.captured = true
	players[ladrao]["stock"] = int(players[ladrao]["stock"]) + 1
	for r in _remocoes.duplicate():
		if r[0] == fl:
			_remocoes.erase(r)
	if ladrao == 0:
		screen_events.append({"type": "aparada", "quem": 0, "xepa": true})
		_ganhar_linha(fl, fl.line_kind, _linha_que_vem(fl))   # D-283
		guardar.append([fl, false, false, true])
	world.remove_flyer(fl)
	if dono == 0 and not _you_bot:
		you_on_hand = true
		linha_na_mao = {}
		_messages.append("%s arrebentou a sua linha e pegou a sua pipa!" % _nome(ladrao))
	elif dono > 0:
		_relancar(dono)
		_messages.append("%s arrebentou a linha de %s e pegou a pipa." % [_nome(ladrao), nome_dono] if ladrao > 0 else "Você arrebentou a linha de %s e pegou a pipa (estoque: %d)." % [nome_dono, int(players[0]["stock"])])
	elif ladrao == 0:
		_messages.append("Você pegou a pipa do aparo de %s (estoque: %d)." % [_nome(de_quem), int(players[0]["stock"])] if de_quem >= 0 else "Você pegou a pipa (estoque: %d)." % int(players[0]["stock"]))
	else:
		_messages.append("%s pegou a pipa que arriou na laje dele." % _nome(ladrao))


## Bots: pipa arriada na laje deles (parada ali uns segundos) — metade pega,
## metade deixa (cada bot decide uma vez por pipa).
func _bots_roubam(dt: float) -> void:
	for i in range(1, players.size()):
		var p: Dictionary = players[i]
		var mao: Vector3 = (p["base"] as Vector3) + Vector3(0.0, 1.15, 0.0)
		var fl := roubavel(mao, i, ROUBO_BOT_LAJE)
		if fl == null:
			p["roubo_t"] = 0.0
			continue
		var decidiu: Dictionary = p.get("roubo_decidiu", {})
		p["roubo_decidiu"] = decidiu
		if decidiu.has(fl):
			continue
		p["roubo_t"] = float(p.get("roubo_t", 0.0)) + dt
		if float(p["roubo_t"]) < ROUBO_BOT_ESPERA:
			continue
		p["roubo_t"] = 0.0
		var chance := ROUBO_BOT_CHANCE + (0.3 if p["profile"] == "doido" else 0.0)
		if _rng.randf() < chance:
			_roubar(fl, i)
			return
		decidiu[fl] = true


# ---------------- D-186: bots correm atrás das avoadas (no Campo) ----------------

const CORRIDA_BOT := 5.2          ## m/s: o mesmo correr do jogador (Andador.CORRER)
const CORRIDA_ACELERA := 9.0      ## m/s² (o do jogador)
const CORRIDA_DESISTE := 20.0     ## s atrás da mesma avoada sem pegar: desiste
const CORRIDA_RAIO := 70.0        ## m: só vai atrás do que está perto
const CORRIDA_X := 32.0           ## m: no gramado (as arquibancadas começam em 34)
const CORRIDA_PULO := 0.9         ## m a mais de alcance (pula para pegar, como o jogador)


## No Campo os bots ficam no chão: quem está sem pipa no alto (cortaram ou
## esperando a vez) corre até a avoada mais perto, a pé, na velocidade do
## jogador, e pega a pipa (ou a linha que arrasta) com a mão — como a xepa
## do jogador. Só vê o que se vê: onde a avoada e a linha dela estão.
func _bots_correm(dt: float) -> void:
	if not Bairro.no_campo:
		return
	var z_min := Bairro.CAMPO_CENTRO.z - Bairro.CAMPO_TAM.y * 0.5 - 4.0
	var z_max := Bairro.CAMPO_CENTRO.z + Bairro.CAMPO_TAM.y * 0.5 + 4.0
	for i in range(1, players.size()):
		var p: Dictionary = players[i]
		var f: Flyer = p["flyer"]
		var vel: Vector3 = p.get("vel", Vector3.ZERO)
		var base: Vector3 = p["base"]
		if _bot_com_a_avoada(i, p, base, dt):
			p["vel"] = Vector3.ZERO   # D-332: segurando a linha ou guardando
			continue
		var sem_pipa := (f == null or f.cut) and not bool(p.get("sub", false))
		var alvo := Vector3.INF
		var av_alvo: Flyer = null
		if sem_pipa:
			var melhor := CORRIDA_RAIO
			for fo in world.flyers:
				var av: Flyer = fo
				if not _avoada_livre(av) or av.lost or (p.get("desistiu", {}) as Dictionary).has(av):
					continue
				var ponto := _ponto_de_pegar(av)
				if absf(ponto.x) > CORRIDA_X or ponto.z < z_min or ponto.z > z_max:
					continue   # fora do campo (nas casas, nas arquibancadas)
				var d := Vector2(ponto.x - base.x, ponto.z - base.z).length()
				if d < melhor:
					melhor = d
					alvo = ponto
					av_alvo = av
		var quer := Vector3.ZERO
		if av_alvo != null:
			if p.get("corre_av") != av_alvo:
				p["corre_av"] = av_alvo
				p["corre_t"] = 0.0
			p["corre_t"] = float(p.get("corre_t", 0.0)) + dt
			if float(p["corre_t"]) > CORRIDA_DESISTE:
				var des: Dictionary = p.get("desistiu", {})
				des[av_alvo] = true
				p["desistiu"] = des
			# correndo atrás: ainda não sobe pipa nova
			if float(p["respawn"]) >= 0.0:
				p["respawn"] = maxf(float(p["respawn"]), 0.5)
			if float(p.get("espera", -1.0)) >= 0.0:
				p["espera"] = maxf(float(p["espera"]), 0.5)
			var dir := Vector3(alvo.x - base.x, 0.0, alvo.z - base.z)
			if dir.length() > 0.4:
				quer = dir.normalized() * minf(CORRIDA_BOT, dir.length() * 3.0)
		vel = vel.move_toward(quer, CORRIDA_ACELERA * dt)
		base += vel * dt
		base.x = clampf(base.x, -CORRIDA_X, CORRIDA_X)
		base.z = clampf(base.z, z_min, z_max)
		p["base"] = base
		p["vel"] = vel
		if f != null and f.pilot != null:
			f.pilot.base = base
		if av_alvo != null and _bot_pega(av_alvo, base + Vector3(0.0, 1.15 + CORRIDA_PULO, 0.0)):
			_bot_pega_como_xepeiro(i, av_alvo, base + Vector3(0.0, 1.15 + CORRIDA_PULO, 0.0))
			p["corre_av"] = null
			p["vel"] = Vector3.ZERO


# --- D-196: bots na rua e na areia, andando por aí -------------------------
## O Lucas: "não deixe os bots somente em cima de casas; podem ficar nas praias,
## podem ser mais espertos para se mover para onde quiserem, menos minha casa".
## Um em cada três bots solta pipa do chão (na rua, ou na areia na Praia) e
## anda para onde quer, a pé, devagar com a pipa no alto (como o pipeiro que
## vai acompanhando a pipa) e mais rápido sem pipa. Anda com o mesmo Andador
## do jogador (bate nas paredes, não atravessa nada) e nunca vai para perto da
## casa do jogador. A pipa e a linha seguem a mão dele pela física (a base do
## piloto anda, como no Campo).
const PASSEIO_RAIO_CASA := 16.0    ## m: não chega perto da casa do jogador
const FRENTE_DAS_LAJES := -28.0    ## m (z): os do chão ficam na frente das lajes (D-197)
const PASSEIO_COM_PIPA := 1.0      ## m/s (Andador.ANDAR_LENTO)
const PASSEIO_SEM_PIPA := 1.9      ## m/s (Andador.ANDAR)
const PASSEIO_PARADO := Vector2(4.0, 12.0)   ## s parado entre uma andada e outra
const PASSEIO_DESISTE := 25.0      ## s: não chegou (algo no caminho): escolhe outro lugar
var _andadores := {}               ## i → Andador dos bots que andam
## D-199: rabiola dos bots (m). O jogo liga (10 m); os testes da física
## continuam com a pipa do Rio de 5 m.
var rabiola_bots_min := 0.0


func trocar_rabiola_bots(m: float) -> void:
	rabiola_bots_min = m
	for i in range(1, players.size()):
		var f: Flyer = players[i]["flyer"]
		if f != null and not f.cut:
			world.remove_flyer(f)
			players[i]["flyer"] = null
			_lancar(i)
## Ligado pelo jogo depois de montar o mapa (os testes da física não usam).
var bots_no_chao := false


func _anda_no_chao(i: int) -> bool:
	# D-197: só na Praia (areia aberta na frente, o mar). No Bairro, do chão
	# a pipa subia baixa por cima das casas da frente e enroscava nos
	# telhados, e a linha passava pelas lajes dos outros: lá ficam nas lajes.
	return bots_no_chao and i > 0 and i % 2 == 1 and Bairro.esta_na_praia()   # D-323: metade (era 1 em 3)


## Onde o pipeiro i começa: a laje dele, ou (D-196) um lugar da rua/areia.
func _base_inicial(i: int, seed_: int) -> Vector3:
	if not _anda_no_chao(i):
		return Bairro.base_pipeiro(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 977 + i * 131
	return _lugar_no_chao(rng)


## Um lugar livre para ficar: na Praia a areia (ou a calçada da orla); no
## Bairro o meio de uma rua. Longe da casa do jogador.
func _lugar_no_chao(rng: RandomNumberGenerator) -> Vector3:
	var casa := Bairro.base_pipeiro(0)
	for tent in 20:
		var q := Vector3.ZERO
		if Bairro.esta_na_praia():
			q = Vector3(rng.randf_range(-50.0, 50.0), 0.0, rng.randf_range(-70.0, -33.0))
		else:
			# a rua da frente e o que dá para andar na frente das lajes
			q = Vector3(rng.randf_range(-56.0, 56.0), 0.0, rng.randf_range(-48.0, -30.0))
		if Bairro.solidos != null:
			# dentro do mapa de andar (o mesmo limite do jogador)
			var lim: Rect2 = Bairro.solidos.limites.grow(-1.5)
			q.x = clampf(q.x, lim.position.x, lim.end.x)
			q.z = clampf(q.z, lim.position.y, lim.end.y)
		if Vector2(q.x - casa.x, q.z - casa.z).length() < PASSEIO_RAIO_CASA:
			continue
		# D-197: só na frente das lajes (para onde as pipas vão): de trás, a
		# linha passava por cima das lajes dos outros e embolava com todas
		if q.z > FRENTE_DAS_LAJES:
			continue
		if Bairro.solidos != null and Bairro.solidos.dentro_de_algo(q, Andador.RAIO, Andador.ALTURA):
			continue   # caiu dentro de um poste, banca, coqueiro…
		return q
	return Vector3(-50.0, 0.0, -40.0)


## D-323: a avoada que o bot do chão vai buscar: livre, caída ou baixa (dá
## para pegar do chão), perto, onde ele pode andar e não perto da sua casa.
const CORRIDA_RUA_RAIO := 45.0


func _avoada_para_correr(i: int, pos: Vector3) -> Flyer:
	var p: Dictionary = players[i]
	var casa := Bairro.base_pipeiro(0)
	var lim: Rect2 = Bairro.solidos.limites.grow(-1.5) if Bairro.solidos != null else Rect2(-1e6, -1e6, 2e6, 2e6)
	var melhor := CORRIDA_RUA_RAIO
	var achou: Flyer = null
	for fo in world.flyers:
		var av: Flyer = fo
		if not _avoada_livre(av) or (p.get("desistiu", {}) as Dictionary).has(av):
			continue
		var pt := _ponto_de_pegar(av)
		if pt.y > pos.y + 6.0:
			continue   # ainda alta: espera cair
		if not lim.has_point(Vector2(pt.x, pt.z)) or pt.z > FRENTE_DAS_LAJES:
			continue
		if Vector2(pt.x - casa.x, pt.z - casa.z).length() < PASSEIO_RAIO_CASA:
			continue
		# outro bot já vai atrás dela
		var outro := false
		for k in range(1, players.size()):
			if k != i and players[k].get("corre_av") == av:
				outro = true
				break
		if outro:
			continue
		var d := Vector2(pt.x - pos.x, pt.z - pos.z).length()
		if d < melhor:
			melhor = d
			achou = av
	return achou


func _bots_passeiam(dt: float) -> void:
	if not bots_no_chao or not Bairro.esta_na_praia() or Bairro.solidos == null:
		return   # nos testes (sem o mapa) ninguém passeia
	var casa := Bairro.base_pipeiro(0)
	for i in range(1, players.size()):
		if not _anda_no_chao(i):
			continue
		var p: Dictionary = players[i]
		var f: Flyer = p["flyer"]
		var ps: Dictionary = p.get("passeio", {})
		if ps.is_empty():
			ps = {"alvo": Vector3.INF, "parado": _rng.randf_range(PASSEIO_PARADO.x, PASSEIO_PARADO.y), "t": 0.0}
			p["passeio"] = ps
		var an: Andador = _andadores.get(i)
		if an == null or an.mundo != Bairro.solidos:
			an = Andador.new(Bairro.solidos, p["base"])
			_andadores[i] = an
		if _bot_com_a_avoada(i, p, an.pos, dt):
			an.passo(Vector2.ZERO, dt)   # D-332: segurando a linha ou guardando
			p["vel"] = Vector3.ZERO
			continue
		var subindo := bool(p.get("sub", false))
		var com_pipa := f != null and not f.cut
		# D-323: sem pipa no alto, corre atrás da avoada que caiu perto (como
		# no Campo, D-186); enquanto corre não pega pipa nova
		var av_c := _avoada_para_correr(i, an.pos) if not com_pipa and not subindo else null
		if av_c != null:
			if p.get("corre_av") != av_c:
				p["corre_av"] = av_c
				p["corre_t"] = 0.0
			p["corre_t"] = float(p.get("corre_t", 0.0)) + dt
			if float(p["corre_t"]) > CORRIDA_DESISTE:
				var des: Dictionary = p.get("desistiu", {})
				des[av_c] = true
				p["desistiu"] = des
			if float(p["respawn"]) >= 0.0:
				p["respawn"] = maxf(float(p["respawn"]), 0.5)
			if float(p.get("espera", -1.0)) >= 0.0:
				p["espera"] = maxf(float(p["espera"]), BOT_ERGUER + 0.5)
			var pt := _ponto_de_pegar(av_c)
			ps["alvo"] = Vector3(pt.x, an.pos.y, pt.z)
			ps["t"] = 0.0
			ps["corre"] = true
		elif bool(ps.get("corre", false)):
			ps["corre"] = false
			ps["alvo"] = Vector3.INF
			ps["parado"] = 1.5
			p["corre_av"] = null
		var alvo: Vector3 = ps["alvo"]
		var dir := Vector2.ZERO
		if subindo:
			pass   # subindo a pipa: fica parado
		elif alvo == Vector3.INF:
			ps["parado"] = float(ps["parado"]) - dt
			if float(ps["parado"]) <= 0.0:
				var rng := RandomNumberGenerator.new()
				rng.seed = _rng.randi()
				ps["alvo"] = _lugar_no_chao(rng)
				ps["t"] = 0.0
		else:
			ps["t"] = float(ps["t"]) + dt
			var d := Vector2(alvo.x - an.pos.x, alvo.z - an.pos.z)
			if d.length() < 0.8 or float(ps["t"]) > PASSEIO_DESISTE:
				ps["alvo"] = Vector3.INF
				ps["parado"] = _rng.randf_range(PASSEIO_PARADO.x, PASSEIO_PARADO.y)
			else:
				var rapido := PASSEIO_COM_PIPA if com_pipa else PASSEIO_SEM_PIPA
				var forca := 0.1 if rapido <= Andador.ANDAR_LENTO else 0.55   # 0,08 exato dá 0 (arredondamento)
				if bool(ps.get("corre", false)):
					forca = 1.0   # correndo atrás da avoada
				dir = d.normalized() * forca
				# nunca passa perto da casa do jogador: desvia para fora
				var fora := Vector2(an.pos.x - casa.x, an.pos.z - casa.z)
				if fora.length() < PASSEIO_RAIO_CASA:
					dir = fora.normalized() * forca
		var antes: Vector3 = p["base"]
		an.passo(dir, dt)
		var nova := an.pos
		if Vector2(nova.x - antes.x, nova.z - antes.z).length() > maxf(Andador.CORRER * dt * 2.0, 0.3) or absf(nova.y - antes.y) > 0.5:
			# o Andador "desprendeu" (começou encostado em algo) e pulou longe:
			# a mão do pipeiro nunca pula; fica onde estava e escolhe outro lugar
			an.teleportar(antes)
			nova = antes
			ps["alvo"] = Vector3.INF
			ps["parado"] = 1.0
		p["vel"] = Vector3(an.vel.x, 0.0, an.vel.z)
		p["base"] = nova
		if f != null and f.pilot != null:
			f.pilot.base = nova
		if av_c != null and _bot_pega(av_c, nova + Vector3(0.0, 1.15 + CORRIDA_PULO, 0.0)):
			_bot_pega_como_xepeiro(i, av_c, nova + Vector3(0.0, 1.15 + CORRIDA_PULO, 0.0))
			p["corre_av"] = null
			ps["corre"] = false
			ps["alvo"] = Vector3.INF
			ps["parado"] = 2.0


# --- D-329: xepeiros (eram "moleques da rua", D-331) correndo atrás das avoadas
## O Lucas: "Não vejo bots correndo atrás de pipa". No Bairro e no Morro os
## bots soltam das lajes (do chão a pipa enroscava nos telhados, D-197), então
## a rua ganha moleques que não soltam pipa: andam pela rua da frente e, quando
## uma avoada vem caindo por perto, vão acompanhando por baixo dela e correm
## para pegar a pipa ou a linha com a mão quando ela chega baixa — disputando
## com você. Andam com o mesmo Andador do jogador (batem nas paredes, não
## atravessam nada, não pulam de lugar), alcançam como o jogador e só veem o
## que se vê: onde a avoada e a linha dela estão. Nunca entram na sua casa.
const MOLEQUES := 3
const MOLEQUE_SEGUE := 45.0       ## m: vai acompanhando a avoada que vem caindo (D-352: era 70)
const MOLEQUE_CORRE := 0.72       ## força no Andador correndo (D-352: era 0.9; o Lucas: "estão pegando quase todas")
## D-352: depois de pegar uma, o xepeiro descansa (guarda, conta vantagem)
const MOLEQUE_DESCANSO := Vector2(25.0, 45.0)   ## s sem correr atrás de nada depois de pegar
const MOLEQUE_BAIXA := 10.0       ## m acima da mão: daqui para baixo corre
const MOLEQUE_DESISTE := 18.0     ## s atrás da mesma avoada sem pegar: desiste (D-352: era 30)
## Cada moleque: {an: Andador, alvo, parado, t, av, av_t, desistiu, pegou}
var moleques: Array = []


func _moleques_ligados() -> bool:
	return bots_no_chao and Bairro.solidos != null and not Bairro.esta_na_praia() and not Bairro.no_campo


func _avoada_do_moleque(k: int, pos: Vector3) -> Flyer:
	var m: Dictionary = moleques[k]
	var casa := Bairro.base_pipeiro(0)
	var lim: Rect2 = Bairro.solidos.limites.grow(-1.5)
	var melhor := MOLEQUE_SEGUE
	var achou: Flyer = null
	for fo in world.flyers:
		var av: Flyer = fo
		if not _avoada_livre(av) or av.rebocada or av.lost or (m["desistiu"] as Dictionary).has(av):
			continue
		var pt := _ponto_do_moleque(av, lim)
		if pt == Vector3.INF or pt.z > FRENTE_DAS_LAJES:
			continue   # caiu nas lajes, atrás delas ou longe do mapa: lá não vai
		if Vector2(pt.x - casa.x, pt.z - casa.z).length() < PASSEIO_RAIO_CASA:
			continue
		var outro := false
		for j in moleques.size():
			if j != k and (moleques[j] as Dictionary).get("av") == av:
				outro = true
		for j in range(1, players.size()):
			if players[j].get("corre_av") == av:
				outro = true
		if outro:
			continue
		var d := Vector2(pt.x - pos.x, pt.z - pos.z).length()
		if d < melhor:
			melhor = d
			achou = av
	return achou


func _moleques_passo(dt: float) -> void:
	if not _moleques_ligados():
		if not moleques.is_empty():
			moleques.clear()
		return
	if moleques.is_empty() or (moleques[0]["an"] as Andador).mundo != Bairro.solidos:
		moleques.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = _rng.randi()
		for k in MOLEQUES:
			var q := _lugar_no_chao(rng)
			q.y = Bairro.solidos.chao(q.x, q.z, Bairro.chao_y(q.x, q.z) + 0.5)   # no Morro, na ladeira
			moleques.append({"an": Andador.new(Bairro.solidos, q), "alvo": Vector3.INF,
				"parado": rng.randf_range(0.5, 4.0), "t": 0.0, "av": null, "av_t": 0.0, "desistiu": {}, "pegou": 0})
	var casa := Bairro.base_pipeiro(0)
	for k in moleques.size():
		var m: Dictionary = moleques[k]
		var an: Andador = m["an"]
		# D-331: segurando a linha de uma avoada, ou guardando a que pegou
		if String(m.get("estado", "")) == "guarda":
			m["guarda_t"] = float(m["guarda_t"]) - dt
			an.passo(Vector2.ZERO, dt)
			if float(m["guarda_t"]) <= 0.0:
				m["estado"] = ""
			continue
		if String(m.get("estado", "")) == "linha":
			_moleque_com_a_linha(k, m, an, dt)
			continue
		# D-352: pegou uma: descansa um tempo
		if int(m.get("pegou", 0)) > int(m.get("pegou_visto", 0)):
			m["pegou_visto"] = int(m["pegou"])
			m["descanso"] = _rng.randf_range(MOLEQUE_DESCANSO.x, MOLEQUE_DESCANSO.y)
		m["descanso"] = float(m.get("descanso", 0.0)) - dt
		var av: Flyer = null if float(m["descanso"]) > 0.0 else _avoada_do_moleque(k, an.pos)
		if av != m["av"]:
			m["av"] = av
			m["av_t"] = 0.0
		var av_perto := av
		var dir := Vector2.ZERO
		if av != null:
			m["av_t"] = float(m["av_t"]) + dt
			if float(m["av_t"]) > MOLEQUE_DESISTE:
				(m["desistiu"] as Dictionary)[av] = true
			var pt := _ponto_do_moleque(av, Bairro.solidos.limites.grow(-1.5))
			var d := Vector2(pt.x - an.pos.x, pt.z - an.pos.z)
			# alta: vai acompanhando por baixo; baixa: corre para pegar
			var forca := MOLEQUE_CORRE if pt.y < an.pos.y + MOLEQUE_BAIXA else 0.55
			if d.length() > 0.5:
				dir = d.normalized() * forca
			m["alvo"] = Vector3.INF
			m["parado"] = 1.5
		else:
			var alvo: Vector3 = m["alvo"]
			if alvo == Vector3.INF:
				m["parado"] = float(m["parado"]) - dt
				if float(m["parado"]) <= 0.0:
					var rng2 := RandomNumberGenerator.new()
					rng2.seed = _rng.randi()
					m["alvo"] = _lugar_no_chao(rng2)
					m["t"] = 0.0
			else:
				m["t"] = float(m["t"]) + dt
				var d2 := Vector2(alvo.x - an.pos.x, alvo.z - an.pos.z)
				if d2.length() < 0.8 or float(m["t"]) > PASSEIO_DESISTE:
					m["alvo"] = Vector3.INF
					m["parado"] = _rng.randf_range(PASSEIO_PARADO.x, PASSEIO_PARADO.y)
				else:
					dir = d2.normalized() * 0.55
		# nunca passa perto da sua casa
		var fora := Vector2(an.pos.x - casa.x, an.pos.z - casa.z)
		if fora.length() < PASSEIO_RAIO_CASA and dir != Vector2.ZERO:
			dir = fora.normalized() * dir.length()
		var antes := an.pos
		an.passo(dir, dt)
		if Vector2(an.pos.x - antes.x, an.pos.z - antes.z).length() > maxf(Andador.CORRER * dt * 2.0, 0.3) or absf(an.pos.y - antes.y) > 0.5:
			an.teleportar(antes)   # o Andador desprendeu de algo: não pula de lugar
			m["alvo"] = Vector3.INF
			m["parado"] = 1.0
		if av_perto != null:
			# D-331: como você: pegou a pipa, guarda; pegou a linha, segura
			var mao := an.pos + Vector3(0.0, 1.05 + CORRIDA_PULO, 0.0)
			var k_ := av_perto.kite.position
			if Vector2(k_.x - mao.x, k_.z - mao.z).length() < XEPA_ALCANCE and k_.y > mao.y - 2.2 and k_.y < mao.y + 1.0:
				_moleque_guarda(k, av_perto)
			else:
				var j := _ponto_da_linha_ao_alcance(av_perto, mao)
				if j >= 0:
					_moleque_segura_linha(k, av_perto, j)


## Para onde o moleque corre: embaixo do ponto de pegar; se a avoada foi para
## fora do mapa de andar (perto da beira), até a beira esperando a linha passar.
func _ponto_do_moleque(av: Flyer, lim: Rect2) -> Vector3:
	var pt := _ponto_de_pegar(av)
	if lim.has_point(Vector2(pt.x, pt.z)):
		return pt
	var cx := clampf(pt.x, lim.position.x, lim.end.x)
	var cz := clampf(pt.z, lim.position.y, lim.end.y)
	if Vector2(pt.x - cx, pt.z - cz).length() > 25.0:
		return Vector3.INF
	return Vector3(cx, pt.y, cz)


## D-331: o Lucas: "ele tem que ser que nem eu". Antes a avoada sumia do céu
## quando o moleque chegava. Agora:
## - pegou na PIPA (baixa, ao alcance): a pipa vai para as mãos, ele enrola a
##   rabiola e guarda nas costas (o jogo anima, como a sua);
## - pegou na LINHA: a linha da avoada passa a ficar na mão dele (a pipa
##   continua no céu, com a física de sempre). Às vezes ele dá o nó na linha
##   dele e empina a avoada um tempo (pilotando com os mesmos comandos dos
##   bots); depois, ou na hora, puxa mão sobre mão até a pipa chegar e guarda.
##   Se alguém cortar a linha na mão dele, a pipa avoa de novo.
const MOLEQUE_EMPINA_CHANCE := 0.5      ## chance de dar o nó e empinar antes de puxar
const MOLEQUE_EMPINA := Vector2(12.0, 25.0)   ## s empinando
const MOLEQUE_NO := 2.5                 ## s dando o nó (segura a linha parado)
const MOLEQUE_PUXA := 2.5               ## m/s puxando mão sobre mão
const MOLEQUE_GUARDA := 3.2             ## s parado guardando (chega, enrola a rabiola, costas)
const MOLEQUE_CHEGOU := 1.8             ## m da pipa até a mão: chegou
## Para o jogo animar: {"tipo": "guardar", "k": moleque, "av": Flyer}
var moleque_eventos: Array = []


func take_moleque_eventos() -> Array:
	var r := moleque_eventos
	moleque_eventos = []
	return r


## O ponto da linha da avoada ao alcance da mão (índice na linha), ou -1.
func _ponto_da_linha_ao_alcance(av: Flyer, mao: Vector3) -> int:
	if av.trailing_line == null:
		return -1
	var tl := av.trailing_line
	var melhor := -1
	var dm := INF
	for j in tl.size() - 1:
		var q := tl.pos[j]
		var d := Vector2(q.x - mao.x, q.z - mao.z).length()
		if d < LINHA_ALCANCE and q.y > mao.y - 2.2 and q.y < mao.y + 1.1 and d < dm:
			dm = d
			melhor = j
	return melhor


func _mao_do_moleque(an: Andador) -> Vector3:
	return an.pos


func _moleque_guarda(k: int, av: Flyer) -> void:
	var m: Dictionary = moleques[k]
	world.combat.forget(av)
	av.captured = true
	raras.erase(av)
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	moleque_eventos.append({"tipo": "guardar", "k": k, "av": av})
	world.remove_flyer(av)
	m["pegou"] = int(m["pegou"]) + 1
	m["av"] = null
	m["fl"] = null
	m["estado"] = "guarda"
	m["guarda_t"] = MOLEQUE_GUARDA
	m["parado"] = 1.5
	screen_events.append({"type": "moleque_pegou", "position": av.kite.position})
	_messages.append("Um xepeiro pegou a avoada e guardou nas costas!")


func _moleque_segura_linha(k: int, av: Flyer, j: int) -> void:
	var m: Dictionary = moleques[k]
	var an: Andador = m["an"]
	world.combat.forget(av)
	var tl := av.trailing_line
	var nova := tl.split(j) if j > 0 else tl
	var pl := Pilot.new()
	pl.base = _mao_do_moleque(an)
	pl.hand_position += pl.base
	nova.pos[0] = pl.hand_position
	nova.prev[0] = pl.hand_position
	nova.vel[0] = Vector3.ZERO
	nova.inv_mass[0] = 0.0
	av.pilot = pl
	av.hand_position = pl.hand_position
	av.line = nova
	av.trailing_line = null
	av.cut = false
	av.cut_age = 0.0
	av.lost = false
	av.caught_by = null
	av.input.clear()
	av.tag = -1   # de nenhum pipeiro: o corte nela não conta para o placar
	av.captured = false
	for g in guardar.duplicate():
		if g[0] == av:
			guardar.erase(g)
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	m["estado"] = "linha"
	m["fl"] = av
	m["av"] = null
	var empina := _rng_eventos.randf() < MOLEQUE_EMPINA_CHANCE
	m["no_t"] = MOLEQUE_NO if empina else 0.0
	m["empina_t"] = _rng_eventos.randf_range(MOLEQUE_EMPINA.x, MOLEQUE_EMPINA.y) if empina else 0.0
	if empina and m.get("bot") == null:
		m["bot"] = BotPilot.new(BotDifficulty.create(BotDifficulty.Level.PROFISSIONAL), 900 + k)
	_messages.append("Um xepeiro pegou a linha da avoada e vai puxar!" if not empina else "Um xepeiro pegou a linha da avoada e vai dar o nó para empinar!")


func _moleque_com_a_linha(k: int, m: Dictionary, an: Andador, dt: float) -> void:
	var fl: Flyer = m.get("fl")
	an.passo(Vector2.ZERO, dt)
	if fl == null or not world.flyers.has(fl) or fl.cut or fl.line == null:
		# cortaram na mão dele (ou caiu): a pipa avoa de novo
		m["estado"] = ""
		m["fl"] = null
		m["parado"] = 1.0
		return
	fl.pilot.base = _mao_do_moleque(an)
	var t := world.time
	if float(m["no_t"]) > 0.0:
		# dando o nó: segura a linha parado
		m["no_t"] = float(m["no_t"]) - dt
		fl.input.clear()
	elif float(m["empina_t"]) > 0.0:
		m["empina_t"] = float(m["empina_t"]) - dt
		var bot: BotPilot = m["bot"]
		bot.line_target = 30.0
		bot.target_azimuth = 0.0
		bot.update(fl, t)
	else:
		fl.input.clear()
		fl.input.haul_speed = MOLEQUE_PUXA   # mão sobre mão
	var mao := fl.hand_position
	# a mão puxa até sobrar o mínimo da carretilha (Pilot.MIN_LINE); dali a
	# pipa vem para as mãos (o jogo anima a chegada, como a sua)
	if fl.kite.position.distance_to(mao) < MOLEQUE_CHEGOU or (float(m["empina_t"]) <= 0.0 and float(m["no_t"]) <= 0.0 and fl.line.rest_total() < Pilot.MIN_LINE + 0.4):
		_moleque_guarda(k, fl)


# --- D-329: coisas novas na partida -----------------------------------------
## O DONO DO BAIRRO: de vez em quando um bot vira o chefe do bairro por uns
## minutos: o melhor relô (habilidade máxima) e vem sempre atrás de você. Os
## mesmos comandos de todo bot; só escolhe você e joga o melhor que sabe.
## Cortar o Dono dá um prêmio. A PIPA RARA: às vezes um bot sobe uma pipa
## dourada ou especial; se ela avoar e você pegar (aparando ou na mão), ganha
## Kcoins e, se ainda não tinha, ela vai para a sua mochila.
## D-336: o Lucas pediu para tirar o Dono do Bairro. O código fica (as turmas
## bravas usam a mesma escolha de alvo), mas ele não aparece mais.
const DONO_DO_BAIRRO := false
const CHEFE_PRIMEIRO := 100.0     ## s de partida até o primeiro Dono aparecer
const CHEFE_INTERVALO := 240.0    ## s entre um Dono e o próximo
const CHEFE_DURA := 180.0         ## s que ele fica de Dono (se ninguém cortar)
const RARA_CHANCE := 0.12         ## chance de um bot subir uma pipa rara
## D-332: a pipa rara sai Lendária (70%), Ultimate (25%) ou Ultra Lendária (5%)
const RARA_SORTEIO := [[Economia.Raridade.LENDARIA, 0.70], [Economia.Raridade.ULTIMATE, 0.25], [Economia.Raridade.ULTRA_LENDARIA, 0.05]]


func _estilo_raro() -> int:
	var x := _rng_eventos.randf()
	var r: int = Economia.Raridade.LENDARIA
	for par in (RARA_SORTEIO_HORA if hora_lendaria > 0.0 else RARA_SORTEIO):
		if x < float(par[1]):
			r = int(par[0])
			break
		x -= float(par[1])
	var lista := Economia.pipas_da_raridade(r)
	return int(lista[_rng_eventos.randi() % lista.size()])
## D-333: a HORA DA LENDÁRIA: de vez em quando, por 90 s, as pipas de até 3
## bots no alto viram raras (só o desenho muda) e todo bot que sobe pipa nova
## sobe uma rara; a Ultimate e a Ultra saem mais.
const HORA_PRIMEIRA := 210.0      ## s de partida até a primeira
const HORA_INTERVALO := 420.0     ## s entre uma e a próxima
const HORA_DURA := 90.0           ## s que dura
const HORA_VIRAM := 3             ## pipas no alto que viram raras quando começa
const RARA_SORTEIO_HORA := [[Economia.Raridade.LENDARIA, 0.55], [Economia.Raridade.ULTIMATE, 0.33], [Economia.Raridade.ULTRA_LENDARIA, 0.12]]
var hora_lendaria := 0.0          ## s que faltam (0: não está na Hora)
var _hora_conta := HORA_PRIMEIRA
## Ligado pelo jogo (os testes da física não têm Dono nem pipa rara)
var eventos_ligados := false
var chefe := -1                   ## o jogador que é o Dono do Bairro agora
var _chefe_conta := CHEFE_PRIMEIRO
var _chefe_hab := 0.0
var raras := {}                   ## Flyer -> índice do estilo raro
var _rng_eventos := RandomNumberGenerator.new()   ## à parte: não muda o resto da partida

# --- D-337: a ZOEIRA (o chat do relô) -----------------------------------------
const Zoeira := preload("res://game/modes/zoeira.gd")
var _rng_falas := RandomNumberGenerator.new()   ## à parte (não muda nada da partida)
var falas: Array = []             ## prontas para a tela: {"quem": i, "texto"}
var _falas_pend: Array = []       ## esperando a hora: {"t", "quem", "texto"}
var _ultima_fala := {}            ## quem -> world.time da última fala
var _cortou_voce := {"quem": -1, "t": -99.0}    ## o último que te cortou
var _voce_cortou := {"quem": -1, "t": -99.0}    ## o último que você cortou


func take_falas() -> Array:
	var f := falas
	falas = []
	return f


## Põe uma fala na fila (aparece depois de "digitar"). Bot não repete logo.
func _falar(quem: int, texto: String, atraso := 0.0) -> void:
	if quem > 0 and world.time - float(_ultima_fala.get(quem, -99.0)) < Zoeira.ESPERA_FALA:
		return
	_ultima_fala[quem] = world.time
	var t := world.time + atraso + _rng_falas.randf_range(Zoeira.DIGITANDO.x, Zoeira.DIGITANDO.y)
	_falas_pend.append({"t": t, "quem": quem, "texto": texto})


func _falas_passo() -> void:
	var k := 0
	while k < _falas_pend.size():
		var f: Dictionary = _falas_pend[k]
		if world.time >= float(f["t"]):
			falas.append({"quem": int(f["quem"]), "texto": String(f["texto"])})
			_falas_pend.remove_at(k)
		else:
			k += 1


## Um corte: quem cortou zoa, quem avoou se desculpa (às vezes; os dois bots).
func _zoeira_corte(autor: int, vitima: int) -> void:
	if not eventos_ligados:
		return
	if vitima == 0 and autor > 0:
		_cortou_voce = {"quem": autor, "t": world.time}
	if autor == 0 and vitima > 0:
		_voce_cortou = {"quem": vitima, "t": world.time}
	var falou := false
	if autor > 0 and autor < players.size() and _rng_falas.randf() < Zoeira.CHANCE_CORTOU:
		_falar(autor, Zoeira.sortear(Zoeira.CORTOU, _rng_falas))
		falou = true
	if vitima > 0 and vitima < players.size() and _rng_falas.randf() < Zoeira.CHANCE_AVOOU:
		_falar(vitima, Zoeira.sortear(Zoeira.AVOOU, _rng_falas), 1.5 if falou else 0.0)


## Você mandou uma frase do chat. Às vezes um bot responde, com sentido: se a
## frase é de quem cortou e você acabou de cortar alguém, ele se desculpa; se
## é desculpa e alguém acabou de te cortar, ele zoa; senão, um bot provoca.
func voce_fala(texto: String) -> void:
	falas.append({"quem": 0, "texto": texto})
	_ultima_fala[0] = world.time
	if players.size() < 2 or _rng_falas.randf() >= Zoeira.CHANCE_RESPONDE:
		return
	var recente := 20.0
	if Zoeira.CORTOU.has(texto) and world.time - float(_voce_cortou["t"]) < recente and int(_voce_cortou["quem"]) > 0:
		_falar(int(_voce_cortou["quem"]), Zoeira.sortear(Zoeira.AVOOU, _rng_falas))
	elif Zoeira.AVOOU.has(texto) and world.time - float(_cortou_voce["t"]) < recente and int(_cortou_voce["quem"]) > 0:
		_falar(int(_cortou_voce["quem"]), Zoeira.sortear(Zoeira.CORTOU, _rng_falas))
	else:
		_falar(1 + _rng_falas.randi() % (players.size() - 1), Zoeira.sortear(Zoeira.RESPONDE, _rng_falas))


func _hora_da_lendaria(dt: float) -> void:
	if hora_lendaria > 0.0:
		hora_lendaria -= dt
		if hora_lendaria <= 0.0:
			hora_lendaria = 0.0
			screen_events.append({"type": "hora_fim"})
			_messages.append("Acabou a Hora da Lendária.")
		return
	_hora_conta -= dt
	if _hora_conta > 0.0:
		return
	if chefe >= 0:
		_hora_conta = 20.0   # não junto com o Dono do Bairro: daqui a pouco
		return
	_hora_conta = HORA_INTERVALO
	hora_lendaria = HORA_DURA
	var viraram: Array = []
	var cand: Array = []
	for i in range(1, players.size()):
		var f: Flyer = players[i]["flyer"]
		if f != null and not f.cut and not raras.has(f) and not bool(players[i].get("sub", false)):
			cand.append(f)
	while not cand.is_empty() and viraram.size() < HORA_VIRAM:
		var f2: Flyer = cand.pop_at(_rng_eventos.randi() % cand.size())
		raras[f2] = _estilo_raro()
		viraram.append(f2)
	screen_events.append({"type": "hora_lendaria", "viraram": viraram})
	_messages.append("HORA DA LENDÁRIA! As pipas raras estão no céu: corte e pegue.")


# --- D-334: o CLIMA muda e as TURMAS rivais -----------------------------------
## O clima: de vez em quando, por 2 min, o vento muda de verdade (é o mesmo
## vento para todos, na física): VENTANIA (mais forte: a pipa corre mais e
## corta mais fácil), CALMARIA (fraco: custa a subir), VENTO VIRANDO (a
## direção gira uns 35°) e GAROA (um pouco mais fraco, com chuva fina na tela).
## Muda devagar (nada de tranco) e volta ao normal no fim.
const CLIMA_PRIMEIRO := 150.0     ## s de partida até o primeiro
const CLIMA_INTERVALO := 300.0    ## s entre um e o próximo
const CLIMA_DURA := 120.0         ## s que dura
const CLIMAS := {
	"ventania": {"vento": 13.8, "giro": 0.0, "nome": "VENTANIA", "msg": "VENTANIA! O vento ficou forte: a pipa corre mais e o relô fica brabo."},
	"calmaria": {"vento": 7.4, "giro": 0.0, "nome": "CALMARIA", "msg": "CALMARIA: o vento caiu. Tenteie para a pipa não descer."},
	"virada": {"vento": 10.3, "giro": 180.0, "nome": "VENTO VIRANDO", "msg": "O VENTO VAI VIRAR: ele perde força, vira para o outro lado e pega pressão de novo."},
	"garoa": {"vento": 9.2, "giro": 0.0, "nome": "TEMPORAL", "msg": "VEM CHUVA: o céu está fechando, com raios e trovões. O vento fica um pouco mais fraco."},
}
const CLIMA_MUDA := 0.35          ## m/s por segundo (a velocidade do vento muda devagar)
const CLIMA_GIRA := 1.2           ## graus por segundo
## D-348: o vento virando como na vida real (pedido do Lucas): ele não gira
## de lado, ele fica ou de frente ou de costas para você. Quando vai virar,
## perde a pressão (cai para ~35%), vira para o outro lado enquanto está fraco
## e depois pega pressão de novo. E fica virado (até a próxima virada).
const VIRADA_FRACA := 0.35        ## fração do vento normal enquanto vira
const VIRADA_MUDA := 0.8          ## m/s por segundo: perde e pega pressão
const VIRADA_GIRA := 12.0         ## graus por segundo enquanto está fraco
var _giro_base := 0.0             ## graus: para onde o vento fica (0 ou ±180)
var _pegando_pressao := false
var clima := ""                   ## "" = normal
var _clima_conta := CLIMA_PRIMEIRO
var _clima_t := 0.0
var _vento_jogo := false
var _dir_vento0 := Vector3.ZERO
var _giro_atual := 0.0


func _clima_passo(dt: float) -> void:
	if not _vento_jogo:
		return
	if _dir_vento0 == Vector3.ZERO:
		_dir_vento0 = world.wind.direction.normalized()
	if clima != "":
		_clima_t -= dt
		if _clima_t <= 0.0:
			screen_events.append({"type": "clima_fim", "clima": clima})
			_messages.append("O tempo voltou ao normal.")
			clima = ""
	else:
		_clima_conta -= dt
		if _clima_conta <= 0.0:
			_clima_conta = CLIMA_INTERVALO
			var nomes := CLIMAS.keys()
			clima = String(nomes[_rng_eventos.randi() % nomes.size()])
			_clima_t = CLIMA_DURA
			if clima == "virada":
				# vira para o outro lado (passando por um lado ou pelo outro)
				_giro_base += 180.0 if _rng_eventos.randf() < 0.5 else -180.0
			screen_events.append({"type": "clima", "clima": clima})
			_messages.append(String(CLIMAS[clima]["msg"]))
	var alvo_v := VENTO_JOGO if clima == "" else float(CLIMAS[clima]["vento"])
	var taxa := CLIMA_MUDA
	if absf(_giro_base - _giro_atual) > 0.01:
		# D-348: virando: primeiro perde a pressão, e só vira quando está fraco
		alvo_v = VENTO_JOGO * VIRADA_FRACA
		taxa = VIRADA_MUDA
		_pegando_pressao = true
		if world.wind.speed <= alvo_v + 0.3:
			_giro_atual = move_toward(_giro_atual, _giro_base, VIRADA_GIRA * dt)
	elif _pegando_pressao:
		taxa = VIRADA_MUDA   # pega pressão de novo
		if absf(world.wind.speed - alvo_v) < 0.01:
			_pegando_pressao = false
	world.wind.speed = move_toward(world.wind.speed, alvo_v, taxa * dt)
	world.wind.direction = _dir_vento0.rotated(Vector3.UP, deg_to_rad(_giro_atual))


## As turmas: os bots andam em turma (2 ou 3), cada uma com nome e cor de
## linha (só o desenho da linha: a física é a de cada bot). Cortou a turma
## inteira: prêmio. Cortou 2 da mesma turma: ela fica brava e vem atrás de
## você por 60 s (os mesmos comandos de todo bot: só escolhe você).
const TURMAS := [["Bonde da Laje", Color(1.0, 0.32, 0.26)], ["Turma do Morro", Color(0.3, 0.62, 1.0)],
	["Galera do Beco", Color(0.32, 0.9, 0.42)], ["Os Relozeiros", Color(1.0, 0.8, 0.2)]]
const TURMA_BRAVA := 60.0
var turmas: Array = []            ## [{"nome", "cor", "membros": [i], "cortados": {i: true}, "brava": s}]


func _formar_turmas() -> void:
	var bots: Array = []
	for i in range(1, players.size()):
		bots.append(i)
	if bots.size() < 2:
		return
	for k in range(bots.size() - 1, 0, -1):
		var j := _rng_eventos.randi() % (k + 1)
		var tmp: int = bots[k]
		bots[k] = bots[j]
		bots[j] = tmp
	var t := 0
	while bots.size() >= 2 and t < TURMAS.size():
		var n := 3 if bots.size() >= 5 or bots.size() == 3 else 2
		var membros: Array = bots.slice(0, n)
		bots = bots.slice(n)
		turmas.append({"nome": String(TURMAS[t][0]), "cor": TURMAS[t][1], "membros": membros, "cortados": {}, "brava": 0.0})
		for i in membros:
			players[i]["turma"] = t
		t += 1


func turma_de(i: int) -> int:
	if i <= 0 or i >= players.size():
		return -1
	return int(players[i].get("turma", -1))


func _turma_cortada(vitima: int) -> void:
	var t := turma_de(vitima)
	if t < 0:
		return
	var tm: Dictionary = turmas[t]
	(tm["cortados"] as Dictionary)[vitima] = true
	var n := (tm["cortados"] as Dictionary).size()
	var total := (tm["membros"] as Array).size()
	if n >= total:
		tm["cortados"] = {}
		tm["brava"] = 0.0
		screen_events.append({"type": "turma_toda", "turma": t})
		_messages.append("Você cortou a turma inteira: %s!" % String(tm["nome"]))
		return
	_messages.append("%d de %d do %s cortados." % [n, total, String(tm["nome"])])
	if n >= 2 and float(tm["brava"]) <= 0.0:
		tm["brava"] = TURMA_BRAVA
		screen_events.append({"type": "turma_brava", "turma": t})
		_messages.append("O %s ficou bravo e vem atrás de você!" % String(tm["nome"]))


func turma_brava(i: int) -> bool:
	var t := turma_de(i)
	return t >= 0 and float(turmas[t]["brava"]) > 0.0


func _eventos_da_partida(dt: float) -> void:
	if eventos_ligados:
		_falas_passo()   # D-337: a zoeira (também no campeonato)
	# pipas raras que saíram do mundo (aparadas por outro, perdidas) saem da lista
	if not raras.is_empty() and int(world.time * 60.0) % 60 == 0:
		for k in raras.keys():
			if not world.flyers.has(k):
				raras.erase(k)
	if not eventos_ligados or campeonato:
		if chefe >= 0:
			_fim_do_chefe("")
		hora_lendaria = 0.0
		return
	_hora_da_lendaria(dt)
	_clima_passo(dt)   # D-334
	if turmas.is_empty() and players.size() > 2:
		_formar_turmas()   # D-334
	for tm in turmas:
		if float(tm["brava"]) > 0.0:
			tm["brava"] = maxf(0.0, float(tm["brava"]) - dt)
	if not DONO_DO_BAIRRO:
		return   # D-336
	if chefe >= 0:
		var p: Dictionary = players[chefe] if chefe < players.size() else {}
		var f: Flyer = p.get("flyer") if not p.is_empty() else null
		if f == null or f.cut:
			_fim_do_chefe("")   # cortaram o Dono (a mensagem vem do corte)
			return
		_chefe_conta -= dt
		if _chefe_conta <= 0.0:
			_fim_do_chefe("%s deixou de ser o Dono do Bairro." % _nome(chefe))
		return
	_chefe_conta -= dt
	if _chefe_conta > 0.0:
		return
	var vc: Flyer = players[0]["flyer"]
	var candidatos: Array = []
	for i in range(1, players.size()):
		var f2: Flyer = players[i]["flyer"]
		if f2 != null and not f2.cut and not bool(players[i].get("sub", false)) and players[i]["bot"] != null:
			candidatos.append(i)
	if candidatos.is_empty() or vc == null or vc.cut:
		_chefe_conta = 10.0   # tenta de novo daqui a pouco (com você no alto)
		return
	chefe = candidatos[_rng_eventos.randi() % candidatos.size()]
	_chefe_conta = CHEFE_DURA
	var pc: Dictionary = players[chefe]
	_chefe_hab = float(pc.get("hab", 1.0))
	pc["hab"] = 1.0
	pc["chefe"] = true
	screen_events.append({"type": "chefe", "quem": chefe})
	_messages.append("%s é o DONO DO BAIRRO e vem atrás de você! Corte ele." % _nome(chefe))


func _fim_do_chefe(msg: String) -> void:
	if chefe >= 0 and chefe < players.size():
		players[chefe]["hab"] = _chefe_hab
		players[chefe].erase("chefe")
		if msg != "":
			_messages.append(msg)
			screen_events.append({"type": "chefe_fim", "quem": chefe})
	chefe = -1
	_chefe_conta = CHEFE_INTERVALO


func _chefe_vem_em_voce(p: Dictionary, bot: BotPilot) -> void:
	var vc: Flyer = players[0]["flyer"]
	if vc == null or vc.cut:
		return
	p["humor"] = "ataque"
	if int(p.get("alvo", -1)) != 0:
		p["alvo"] = 0
		bot.line_target = clampf(vc.line_length() + _rng_eventos.randf_range(-4.0, 6.0), 20.0, 90.0)


## Onde dá para pegar a avoada do chão: a pipa, se está baixa; senão o ponto
## mais baixo da linha que ela arrasta.
func _ponto_de_pegar(av: Flyer) -> Vector3:
	var k := av.kite.position
	var melhor := k
	if av.trailing_line != null:
		var tl := av.trailing_line
		for j in tl.size():
			if tl.pos[j].y < melhor.y:
				melhor = tl.pos[j]
	return melhor


func _bot_pega(av: Flyer, mao: Vector3) -> bool:
	var k := av.kite.position
	if Vector2(k.x - mao.x, k.z - mao.z).length() < XEPA_ALCANCE and k.y > mao.y - 2.2 and k.y < mao.y + 1.0:
		return true
	if av.trailing_line != null:
		var tl := av.trailing_line
		for j in tl.size():
			var q := tl.pos[j]
			if Vector2(q.x - mao.x, q.z - mao.z).length() < LINHA_ALCANCE and q.y > mao.y - 2.2 and q.y < mao.y + 1.1:
				return true
	return false


func _xepa_bot(av: Flyer, i: int) -> void:
	world.combat.forget(av)
	av.captured = true
	players[i]["catches"] = int(players[i]["catches"]) + 1
	players[i]["stock"] = int(players[i]["stock"]) + 1
	screen_events.append({"type": "aparada", "quem": i, "xepa": true})
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	world.remove_flyer(av)
	_messages.append("%s correu e pegou a avoada!" % _nome(i))


## D-332: o bot do chão (Praia, Campo) pega como o xepeiro (D-331): pegou na
## pipa, guarda (o jogo anima: enrola a rabiola, costas); pegou na linha,
## segura e puxa mão sobre mão até a pipa chegar, e guarda. Enquanto isso fica
## parado e não sobe pipa nova. Antes a avoada sumia do céu na hora.
func _bot_pega_como_xepeiro(i: int, av: Flyer, mao: Vector3) -> void:
	var k_ := av.kite.position
	if Vector2(k_.x - mao.x, k_.z - mao.z).length() < XEPA_ALCANCE and k_.y > mao.y - 2.2 and k_.y < mao.y + 1.0:
		_bot_guarda(i, av)
		return
	var j := _ponto_da_linha_ao_alcance(av, mao)
	if j < 0:
		_bot_guarda(i, av)   # (o _bot_pega achou um ponto que este não acha: guarda)
		return
	var p: Dictionary = players[i]
	world.combat.forget(av)
	var tl := av.trailing_line
	var nova := tl.split(j) if j > 0 else tl
	var pl := Pilot.new()
	pl.base = Vector3(mao.x, mao.y - 1.15 - CORRIDA_PULO, mao.z)
	pl.hand_position += pl.base
	nova.pos[0] = pl.hand_position
	nova.prev[0] = pl.hand_position
	nova.vel[0] = Vector3.ZERO
	nova.inv_mass[0] = 0.0
	av.pilot = pl
	av.hand_position = pl.hand_position
	av.line = nova
	av.trailing_line = null
	av.cut = false
	av.cut_age = 0.0
	av.lost = false
	av.caught_by = null
	av.input.clear()
	av.tag = -1
	av.captured = false
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	p["segura_av"] = av
	_messages.append("%s pegou a linha da avoada e está puxando!" % _nome(i))


func _bot_guarda(i: int, av: Flyer) -> void:
	var p: Dictionary = players[i]
	world.combat.forget(av)
	av.captured = true
	raras.erase(av)
	p["catches"] = int(p["catches"]) + 1
	p["stock"] = int(p["stock"]) + 1
	screen_events.append({"type": "aparada", "quem": i, "xepa": true})
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	moleque_eventos.append({"tipo": "guardar", "bot": i, "av": av})
	world.remove_flyer(av)
	p.erase("segura_av")
	p["guarda_t"] = MOLEQUE_GUARDA
	_messages.append("%s pegou a avoada e guardou nas costas!" % _nome(i))


## Segurando a linha (puxa) ou guardando: devolve true (o bot fica parado).
func _bot_com_a_avoada(i: int, p: Dictionary, base: Vector3, dt: float) -> bool:
	if p.has("guarda_t"):
		p["guarda_t"] = float(p["guarda_t"]) - dt
		if float(p["guarda_t"]) <= 0.0:
			p.erase("guarda_t")
			return false
	elif p.has("segura_av"):
		var fl: Flyer = p["segura_av"]
		if fl == null or not world.flyers.has(fl) or fl.cut or fl.line == null:
			p.erase("segura_av")   # cortaram na mão dele: avoa de novo
			return false
		fl.pilot.base = base
		fl.input.clear()
		fl.input.haul_speed = MOLEQUE_PUXA
		if fl.kite.position.distance_to(fl.hand_position) < MOLEQUE_CHEGOU or fl.line.rest_total() < Pilot.MIN_LINE + 0.4:
			_bot_guarda(i, fl)
	else:
		return false
	# ocupado: não sobe pipa nova agora
	if float(p["respawn"]) >= 0.0:
		p["respawn"] = maxf(float(p["respawn"]), 0.5)
	if float(p.get("espera", -1.0)) >= 0.0:
		p["espera"] = maxf(float(p["espera"]), BOT_ERGUER + 0.5)
	return true


func _xepa(av: Flyer) -> void:
	_ganhar_linha(av, av.line_kind, _linha_que_vem(av))   # D-283
	world.combat.forget(av)
	av.captured = true
	players[0]["catches"] = int(players[0]["catches"]) + 1
	players[0]["stock"] = int(players[0]["stock"]) + 1
	screen_events.append({"type": "aparada", "quem": 0, "xepa": true})
	guardar.append([av, false, false, true])
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	world.remove_flyer(av)   # sai do céu na hora, como a sua pipa recolhida
	_messages.append("Xepou! Pipa para o estoque (estoque: %d)." % int(players[0]["stock"]))


func _amarrar(av: Flyer, tl: ParticleChain, idx: int, eu: Flyer) -> void:
	var m := maxf(0.0, eu.line.rest_total() - AMARRA_ACIMA)
	world.combat.links.append({"avoada": av, "chain": tl, "idx": idx, "catcher": eu, "cchain": eu.line,
		"m": m, "captured": false, "forca": 2.0})
	av.caught_by = eu
	eu.holding += 1
	_messages.append("Amarrou a avoada na sua linha! Recolha para levar ao estoque.")


## D-351: cada pedaço da linha passa a ter de repouso o tamanho que já tem
## (só cresce; nunca encurta).
static func ajustar_linha_ao_esticado(c: ParticleChain) -> void:
	for j in c.rest.size():
		var real := c.pos[j].distance_to(c.pos[j + 1])
		if is_finite(real) and real > c.rest[j]:
			c.rest[j] = real


func _pegar_pela_linha(av: Flyer, tl: ParticleChain, idx: int, mao: Vector3) -> void:
	world.combat.forget(av)
	# o de cima (até a pipa) vira a sua linha. D-227: o pedaço de baixo da mão
	# (a sobra da linha da avoada) sai: ficava pendurado na mão e na carretilha
	# depois do nó, um "pedacinho de linha" da cor da avoada
	var nova := tl.split(idx) if idx > 0 else tl
	var pl := Pilot.new()
	pl.base = players[0]["base"]
	pl.hand_position += pl.base
	nova.pos[0] = pl.hand_position
	nova.prev[0] = pl.hand_position
	nova.vel[0] = Vector3.ZERO
	nova.inv_mass[0] = 0.0
	av.pilot = pl
	av.hand_position = pl.hand_position
	# D-149: a linha da avoada (de bot) vinha mais leve de calcular (menos
	# passadas): na sua mão ela esticava menos e fazia barriga. Agora é calculada
	# como a sua.
	av.extra_sweeps = passadas_extras
	# D-351: a linha da avoada chega esticada (a marimba arrastando a pipa
	# pelo vento, com a linha de bot calculada com poucas passadas): 25 m de
	# repouso ocupando 33 m. Na sua mão, com as passadas cheias, ela voltava aos
	# 25 m num passo e jogava a pipa a 90 m/s: a pipa virava um furacão e caía
	# ("revirando o vento sozinha"). Agora cada pedaço fica do tamanho que já
	# está (a linha não dá tranco); a pipa vem como estava.
	ajustar_linha_ao_esticado(nova)
	av.line = nova
	av.trailing_line = null
	av.cut = false
	# D-348: passa da avoada para a sua mão sem revirar: o vento volta ao
	# inteiro aos poucos e o primeiro segundo é de acomodar (como ao subir)
	av.vento_volta = 0.0 if av.vento_avoada != 1.0 else 1.0
	av.kite.calma = 1.0
	av.cut_age = 0.0
	av.lost = false
	av.caught_by = null
	av.input.clear()
	av.tag = 0
	av.captured = false
	# D-188: se ela estava na fila de guardar, não vai mais (agora é a sua)
	for g in guardar.duplicate():
		if g[0] == av:
			guardar.erase(g)
	for r in _remocoes.duplicate():
		if r[0] == av:
			_remocoes.erase(r)
	players[0]["flyer"] = av
	players[0]["respawn"] = -1.0
	players[0]["chao"] = 0.0
	you_on_hand = false
