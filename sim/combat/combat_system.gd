class_name KiteCombatSystem
extends RefCounted
## Combate virtual entre linhas. Extensão do núcleo físico, não um sistema à
## parte: usa as mesmas linhas, pipas e vento do voo normal.
##
## A cada subpasso, encontra os pares de segmentos próximos de pipeiros
## diferentes, resolve o contato (as linhas se dobram uma na outra) e acumula
## um desgaste virtual proporcional à força de contato e ao deslizamento.
## Quando o desgaste de um segmento passa da resistência da linha, ela rompe:
## o pedaço da mão fica com o pipeiro e a pipa sai avoada com o resto.
##
## Aparar ("manda busca"): quando a linha ou a rabiola de uma pipa avoada
## encosta na linha ou na rabiola de um pipeiro, ela enrosca (uma ligação no
## ponto de contato, presa ao material da linha de quem aparou). Recolhendo,
## o ponto enroscado vem com a linha até a mão: pipa aparada. Se a avoada
## chega ao chão sem ninguém aparar, é pipa perdida.
##
## Nada aqui descreve materiais cortantes reais; "desgaste" e "resistência"
## são grandezas do jogo.

const CONTACT_RADIUS := 0.02   ## m: distância em que duas linhas se tocam
const CONTACT_ITERATIONS := 2  ## passadas do solver de contato por subpasso
## D-217: mais uma passada só do contato entre linhas de pipas no ar
## (inclusive laçadas; sem avoada, aparo ou embolo): puxando forte ainda atravessava 3 em 10 rodadas;
## com ela, nenhuma (~0,1 ms por passo). Os aparos e embolos ficam com 2
## (com 3 a física da aparada escapava)
const CONTACT_EXTRA := true
const CONTACT_EXTRA_MOV := 0.06   ## m por subpasso (as duas linhas juntas) para a passada extra
const LACO_SOLTA := 0.15        ## D-174: m além do contato em que as linhas do laço já se separaram
const LACO_ESQUECE := 1.0       ## D-174: s separadas até o laço (e o desgaste dele) ser esquecido
const LACO_ENCOSTA := 0.03      ## D-174: m — até aqui além do raio as linhas estão encostadas (apertando)
const LACO_APERTO := 0.15        ## D-174: força no cruzamento encostado, em tensões (Ta + Tb)
const RELO_AQUECE := 0.6        ## D-192: s de linhas encostadas até o desgaste do relô chegar ao normal (D-281: era 2,5; D-285: 0,35 cortava "mal encostou")
const RELO_MIN_S := 0.65        ## D-285: s mínimos de relô até poder cortar
const RELO_CALOR := 0.28        ## D-281: desgaste por (√N de aperto · m/s de esfrega · s)
const RENOVA_REF := 0.6         ## D-281: m/s; abaixo disso a linha conta como "no mesmo ponto"
const RENOVA_TREMIDO := 0.25    ## D-285: m/s de tremido do vento descontados
const RENOVA_BASE := 0.15       ## D-281: m/s de esfrega mesmo parados (o vento mexe as linhas)
const RENOVA_TAU := 0.2         ## D-281: s, média da linha renovada (o ponto treme)
const RENOVA_PULO := 40.0       ## D-281: m/s acima disso foi pulo do ponto, não renovação

var enabled := true
const GRUPO_EQUIPE := -1000000   ## D-302: grupo das linhas de um time (bem longe dos ids e dos pedaços)
## D-357: as avoadas presas no aparo de um mesmo pipeiro formam um grupo (não
## se encostam entre si; cada uma continua encostando na linha de quem aparou
## e em todo o resto). O Lucas aparou muitas de uma vez: todas enroladas no
## mesmo ponto da linha, cada par de linha/rabiola delas virava contato e o
## contato entre linhas foi de 0,2 para 4 ms por quadro (medido com 8).
const GRUPO_APARO := -2000000
static var aparo_em_grupo := true   ## (os testes comparam com e sem)
var wear_rate := 1.0           ## desgaste por (N · m/s · s), no ponto de contato
## Eventos desde o último `take_events()`: dicionários com "type" e dados.
var events: Array = []

const CAPTURE_DISTANCE := 3.0  ## m da mão em que a pipa enroscada é considerada aparada
const TANGLE_TIME := 0.12      ## s em contato para enganchar (D-029; D-178: 0,6 girando; D-304: encostou, engancha — sem girar, sem aviso)
## D-304: o aparo sem cola. A linha (ou a rabiola) da avoada que encostou na
## sua fica ENCOSTADA de verdade: escorrega com atrito, vem junto quando você
## recolhe, e cada volta que ela dá em volta da sua linha aperta mais (atrito
## de corda enrolada: cada volta segura muito mais). Com menos de meia volta
## ela só está apoiada: se sair de cima da sua linha, escapa. Pode dar quantas
## voltas quiser (embolar, rodar); as voltas aparecem desenhadas.
const ATRITO_APARO := 0.6      ## atrito da linha da avoada na sua (no contato)
const VOLTA_ANEL := 0.5        ## pegou: a linha dela fica por cima da sua (meia volta)
const VOLTA_SOLTA := 0.05      ## desenrolou (virou para o outro lado da sua linha): escapa
const ANEL := 0.05             ## m: a linha dela fica a no máximo isso da sua
const CAPSTAN := 0.3           ## atrito por radiano a mais de volta (corda enrolada: e^(μθ))
const VOLTAS_MAX := 12.0
const GIRO_DA_AVOADA := 4.0    ## D-178: rad/s — avoada girando suspensa pela rabiola (enrosco de sorte)
const TANGLE_GAP := 0.3        ## s: encostou há menos que isso ainda conta como "em contato"
const DECEPAR_METROS := 3.0   ## m de linha puxada rápido em contato para decepar (D-044)
const DECEPAR_RAPIDO := 4.5   ## m/s: com o embolo fraco, puxar acima disso vai decepando (D-105; era 3,5)
## D-105: embolo mais firme aguenta puxada mais rápida e mais longa.
const FIRMEZA_RAPIDO := 0.9   ## m/s a mais no limite de decepar por ponto de firmeza
const APERTA_POR_S := 0.6     ## firmeza ganha por segundo mandando linha (girando) com a avoada no aparo
const FIRMEZA_MAX := 4.0      ## firmeza máxima de um embolo
const FIRMEZA_AVISO := 2.0    ## a partir daqui avisa "embolou firme"
## D-105: a avoada desce pela linha de quem aparou (vem um pouco mais rápido
## que a própria pipa): metros de linha por segundo, e fração da puxada.
const DESCE_BASE := 0.5
const DESCE_PUXANDO := 0.4
const FATIAR_METROS := 1.5    ## m puxados rápido (abraçando) em cima da rabiola do rival para fatiá-la (D-056)
## D-344: m/s de puxada acima dos quais a linha em cima da rabiola de quem está
## voando vai fatiando. Era o DECEPAR_RAPIDO (4,5), mas o PUXAR do jogo recolhe
## a 4 m/s: encostava, a pipa ficava pesada e não cortava. O ENROLAR (2 m/s)
## continua sem fatiar.
const FATIAR_RAPIDO := 3.0
const SAIR_APARO := 3.0       ## s tenteando sem parar para a avoada sair do aparo (D-044)
const PERDIDA_CHAO := 5.0     ## s com a pipa no chão até virar perdida (a linha ainda cai)
const CUT_RATE := 5.5          ## m/s de linha puxada acima dos quais o contato decepa
const DECEPAR_GRACE := 4.0     ## s depois do corte em que a avoada não decepa (dá tempo de aparar)
const LARGADA_PRESSAO := 8.0  ## N: pressão (puxada) acima do voo parado que arma a largada
const RELO_LINHA_PARADA := 1.5  ## D-259: m/s abaixo disso a linha conta como parada (o tenteio serra)
const LARGADA_PERDE_PUXADA := 4.5  ## D-259: m/s de puxada do outro que derruba a largada
const RELO_ESPALHA := 0.4     ## D-259: por m/s de linha correndo, quanto o atrito se espalha (a linha parada leva tudo num ponto)
const RELO_PRESSAO := 1.0     ## D-259: quanto a linha com menos pressão (frouxa) perde
const RELO_POSICAO := 0.8     ## D-259: vantagem de cruzar perto da pipa do outro com a sua longe
const RELO_POR_BAIXO := 0.3   ## D-259: quem puxa por baixo da linha do outro serra 30% a mais
const INICIATIVA_V := 3.0     ## D-256: m/s de linha correndo ao encostar para ter a iniciativa
const INICIATIVA_S := 1.2     ## D-256: s de relô em que vale a iniciativa
const INICIATIVA_K := 1.45    ## D-256: quanto a mais serra quem entrou correndo
const LINK_SLACK := 0.3        ## m de folga no ponto embolado (pêndulo)
## D-162: serrada. O ponto de encontro escorregando pela linha do rival, na
## direção da mão dele, serra a linha dele (quem empurra o cruzamento para o
## boneco do outro leva vantagem). Conta junto com a linha que corre (puxada,
## largada): para segurar uma serrada o outro precisa correr bem mais linha.
const SERRA_PESO := 1.6
const SERRA_MAX := 12.0        ## m/s: acima disso é pulo do ponto, não serrada
## D-162: fatiar linha de avoada e pedaços soltos (estava "grudento")
const FATIAR_AVOADA_RAPIDO := 1.5   ## m/s: puxando acima disso em cima da linha da avoada (fora do aparo)
const FATIAR_AVOADA_GRACA := 1.5    ## s depois do corte (antes disso a linha ainda está caindo de quem cortou)
const FATIAR_AVOADA_METROS := 0.2   ## m de linha puxada em contato para fatiar (encostou puxando, fatia)
const FATIAR_SOLTA_METROS := 0.35   ## m de movimento da sua linha em contato com um pedaço solto
const RECUO_PONTA := 0.5            ## m/s: as pontas cortadas se afastam (D-251: era 3, dava coice)
const SEM_GRUDAR := 0.6             ## s: os pedaços recém-cortados não grudam na linha de quem cortou
const SEM_GRUDAR_CORTE := 1.5       ## D-251: s em que os pedaços do relô passam livres pelas outras linhas

## Enroscos ativos. Cada um: {"avoada": Flyer, "chain": ParticleChain (da
## avoada), "idx": int (partícula enroscada), "catcher": Flyer, "cchain":
## ParticleChain (linha ou rabiola de quem aparou), "m": float (coordenada no
## material de cchain), "captured": bool}
var links: Array = []

## Linhas laçadas (D-027): depois que duas linhas em voo se encostam, ficam
## juntas até uma romper. Cada uma: {"a": Flyer, "b": Flyer, "ma": float,
## "mb": float} (coordenadas no material das linhas, a partir da pipa).
var engagements: Array = []
## Pontos de encontro das linhas laçadas (para a tela mostrar faísca).
var contact_points: PackedVector3Array = PackedVector3Array()

var _pairs: Array = []
## D-086: reaproveitar a lista de pares do subpasso anterior (SimWorld leve)
var reusar_pares := false
const FOLGA_LEVE := 0.5   ## m: folga da lista quando ela vale por um passo inteiro
var _assinatura := PackedInt64Array()
var _tangle := {}              ## [avoada, pipeiro, pedaço] -> embolo em formação
## D-150: EMBOLO no ar (duas pipas voando, sem corte): a rabiola de uma
## enrosca na linha ou na rabiola da outra quando uma delas está girando.
## Cada um: {"a": dono da rabiola, "chain": a rabiola, "idx", "b": a outra,
## "cchain": linha ou rabiola dela, "m": ponto no material, "t": idade}.
var embolos: Array = []
var _embolo_formando := {}     ## [a, b] -> s em contato girando
var _pedaco_want := {}         ## D-162: pedaço solto -> [segmento, quem encostou]
var _pedaco_acc := {}
var _sem_grudar := {}          ## D-162: id da cadeia -> até quando não gruda em linha de pipeiro
const EMBOLO_TEMPO := 0.5      ## s em contato, girando, para a rabiola enroscar
const EMBOLO_TENSAO := 6.0     ## N: acima disso, puxando, as linhas vão se gastando no embolo
const EMBOLO_DESGASTE := 0.25  ## desgaste por segundo com as duas linhas bem esticadas (1 = linha comum rompe)
const EMBOLO_SOLTA := 25.0     ## s: embolo que ninguém resolve acaba se soltando (o vento desenrola)
var _clock := 0.0
var _cut_want := {}            ## avoada -> [cadeia, segmento, quem] (neste subpasso)
var _fatia_want := {}          ## pipa em voo -> [rabiola, segmento, quem] (neste subpasso)
var _fatia_acc := {}           ## pipa em voo -> m puxados rápido em cima da rabiola dela
var _fatia_last := {}          ## pipa em voo -> [instante do último contato, rabiola, segmento, quem]
var _cut_acc := {}             ## avoada -> m puxados rápido em contato
var _puxa_aparo := {}          ## D-307: avoada -> s seguidos puxando com força no aparo
const PUXA_FATIA_APARO := 3.5  ## D-307: m/s da sua linha entrando: puxando (o PUXAR dá 4)
const FATIAR_APARO_S := 3.0    ## D-307: s puxando assim para fatiar a avoada do aparo
var _solta_acc := {}           ## avoada -> s de tenteio de quem aparou
var _chao := {}                ## avoada -> s com a pipa no chão
var _snag_clock := 0.0
var _last_cut := {}            ## avoada -> instante do último decepar
var _pending_cuts: Array = []  ## [avoada, cadeia, segmento, quem decepou]
var _h := 0.0
var _chains: Array = []
var _groups := PackedInt32Array()
var _owners: Array = []
var contacts_last_step := 0
var max_contact_force := 0.0


## Reúne as cadeias de todos os pipeiros (e pedaços soltos) e resolve contatos.
var _leve_proximo := false   ## o SimWorld está no modo leve


func solve(flyers: Array, loose: Array, h: float) -> void:
	if not enabled:
		return
	_h = h
	_clock += h
	_advance_tangles(h)
	avancar_embolos(h)
	_apertar_e_descer(h)
	_chains.clear()
	_owners.clear()
	_groups.clear()
	for f in flyers:
		var fl: Flyer = f
		# D-302: em voo, o mesmo time é um grupo só (as linhas não se encostam);
		# avoada (cortada) volta a ser dela mesma (dá para aparar)
		var grupo := fl.id if (fl.equipe < 0 or fl.cut) else GRUPO_EQUIPE - fl.equipe
		if aparo_em_grupo and fl.cut and fl.caught_by != null and not fl.captured:
			grupo = GRUPO_APARO - fl.caught_by.id   # D-357
		for c in fl.chains():
			_chains.append(c)
			_owners.append(fl)
			_groups.append(grupo)
	for c in loose:
		_chains.append(c)
		_owners.append(null)
		_groups.append(-1 - _groups.size())  # pedaços soltos colidem com tudo
	if _chains.size() < 2:
		contacts_last_step = 0
		return
	var assinatura := PackedInt64Array()
	for c in _chains:
		assinatura.append((c as ParticleChain).get_instance_id())
		assinatura.append((c as ParticleChain).pos.size())
	if not (reusar_pares and assinatura == _assinatura):
		# no 1º subpasso do modo leve a lista sai com folga para valer o passo todo
		var folga := FOLGA_LEVE if _leve_proximo else 0.0
		_pairs = LineContact.find_pairs(_chains, _groups, CONTACT_RADIUS * 2.0 + folga)
	_assinatura = assinatura
	var lacadas := {}
	for e in engagements:
		var fa: Flyer = e["a"]
		var fb: Flyer = e["b"]
		if fa.line != null and fb.line != null:
			lacadas[Vector2i(fa.line.get_instance_id(), fb.line.get_instance_id())] = e
			lacadas[Vector2i(fb.line.get_instance_id(), fa.line.get_instance_id())] = e
		e["f"] = 0.0
	contacts_last_step = 0
	max_contact_force = 0.0
	# D-166: o que não muda entre as passadas (laço, se gasta, se pula) é
	# calculado uma vez por par, não a cada passada (mesmo resultado, menos conta)
	var np := _pairs.size()
	var par_laco: Array = []
	par_laco.resize(np)
	var par_ok := PackedByteArray()
	par_ok.resize(np)
	var par_gasta := PackedByteArray()
	par_gasta.resize(np)
	var par_atrito := PackedByteArray()   # D-304: linha da avoada na de quem está voando
	par_atrito.resize(np)
	for k in np:
		var p: Array = _pairs[k]
		var a0: ParticleChain = _chains[p[0]]
		var b0: ParticleChain = _chains[p[2]]
		var ok := 1
		# D-162: pedaço recém-cortado não gruda na linha de pipeiro (cai livre);
		# D-251: vale também para os dois lados da linha cortada no relô
		if not _sem_grudar.is_empty() \
				and (float(_sem_grudar.get(a0.get_instance_id(), -1.0)) > _clock or float(_sem_grudar.get(b0.get_instance_id(), -1.0)) > _clock):
			ok = 0
		par_ok[k] = ok
		var laco0 = lacadas.get(Vector2i(a0.get_instance_id(), b0.get_instance_id())) if not lacadas.is_empty() else null
		par_laco[k] = laco0
		# Linhas laçadas: o desgaste é calculado no laço (quem corre gasta a outra).
		# Rabiola não corta linha (só enrosca); linhas laçadas gastam no laço.
		par_gasta[k] = 1 if (laco0 == null and a0.kind != ParticleChain.Kind.TAIL and b0.kind != ParticleChain.Kind.TAIL) else 0
		par_atrito[k] = 1 if (_par_de_aparo(_owners[p[0]], a0, _owners[p[2]], b0) or _par_de_aparo(_owners[p[2]], b0, _owners[p[0]], a0)) else 0
		# D-304: a linha da avoada no seu aparo encosta e escorrega na sua sem
		# gastar (a sua aparada não briga com você)
		if par_atrito[k] == 1 and ((_owners[p[0]] as Flyer).caught_by == _owners[p[2]] or (_owners[p[2]] as Flyer).caught_by == _owners[p[0]]):
			par_gasta[k] = 0
	# D-197: só as cadeias que estão em algum par medem o quanto andaram
	var usadas := PackedByteArray()
	usadas.resize(_chains.size())
	for k in np:
		var p: Array = _pairs[k]
		usadas[p[0]] = 1
		usadas[p[2]] = 1
	for it in CONTACT_ITERATIONS:
		for ci in _chains.size():
			if usadas[ci] == 1:
				(_chains[ci] as ParticleChain).medir_mov_max()   # corte rápido dos pares longe
		for k in np:
			if par_ok[k] == 0:
				continue
			var p: Array = _pairs[k]
			var a: ParticleChain = _chains[p[0]]
			var b: ParticleChain = _chains[p[2]]
			var laco = par_laco[k]
			var gasta := it == 0 and par_gasta[k] == 1
			var force := LineContact.solve_pair(a, p[1], b, p[3], CONTACT_RADIUS, h, wear_rate if gasta else 0.0, ATRITO_APARO if par_atrito[k] == 1 else 0.0)
			if laco != null and it == 0:
				laco["f"] = maxf(float(laco["f"]), force)
			if force > 0.0 and it == 0:
				contacts_last_step += 1
				max_contact_force = maxf(max_contact_force, force)
				a.last_contact = _owners[p[2]]
				b.last_contact = _owners[p[0]]
				a.contato_resta = 1.0
				b.contato_resta = 1.0
				_maybe_snag(p[0], p[1], p[2], p[3])
				if par_atrito[k] == 1:
					_contato_do_aparo(p[0], p[1], p[2], p[3])
				_maybe_engage(p[0], p[1], p[2], p[3])
				_maybe_fatiar_solta(p[0], p[1], p[2], p[3])
		_solve_links()
		_solve_embolos()
		_solve_engagements(h, wear_rate if it == 0 else 0.0, it == 0)
	_voltas_e_deslize(h)
	if CONTACT_EXTRA:
		for ci in _chains.size():
			if usadas[ci] == 1:
				(_chains[ci] as ParticleChain).medir_mov_max()
		for k in np:
			if par_ok[k] == 0:
				continue
			var p: Array = _pairs[k]
			var fa: Flyer = _owners[p[0]]
			var fb: Flyer = _owners[p[2]]
			if fa == null or fb == null or fa.cut or fb.cut:
				continue
			# nem com avoada presa na linha (o aparo puxa a linha à parte: com a
			# passada extra dava NaN mandando linha rápido)
			if fa.holding > 0 or fb.holding > 0 or fa.caught_by != null or fb.caught_by != null \
					or (not embolos.is_empty() and (no_embolo(fa) or no_embolo(fb))):
				continue
			var ca: ParticleChain = _chains[p[0]]
			var cb: ParticleChain = _chains[p[2]]
			if ca.mov_max + cb.mov_max < CONTACT_EXTRA_MOV:
				continue   # só onde as linhas andam rápido (puxada forte)
			LineContact.solve_pair(_chains[p[0]], p[1], _chains[p[2]], p[3], CONTACT_RADIUS, h, 0.0)
	# Puxada rápida com a avoada embolada: o embolo arrebenta.
	# D-307: enrolando (botão ENROLAR) nunca fatia; puxando com o PUXAR
	# (3,5 m/s ou mais) por uns 3 s seguidos, fatia a linha dela no aparo.
	var puxou_agora := {}
	for l in links:
		var ct: Flyer = l["catcher"]
		if bool(l["captured"]) or ct.input.enrolar or ct.kite.spin_mode != KiteBody.SpinMode.SPIN_LOCK:
			continue
		var av_l: Flyer = l["avoada"]
		if ct.line_rate > decepar_rapido(av_l):
			_cut_want[av_l] = [l["chain"], maxi(0, int(l["idx"]) - 1), ct]
		if ct.line_rate >= PUXA_FATIA_APARO and not puxou_agora.has(av_l) and av_l.cut_age > DECEPAR_GRACE:
			puxou_agora[av_l] = true
			_puxa_aparo[av_l] = float(_puxa_aparo.get(av_l, 0.0)) + h
			if float(_puxa_aparo[av_l]) >= FATIAR_APARO_S:
				_puxa_aparo.erase(av_l)
				_pending_cuts.append([av_l, l["chain"], maxi(0, int(l["idx"]) - 1), ct])
	for av_p in _puxa_aparo.keys():
		if not puxou_agora.has(av_p):
			_puxa_aparo[av_p] = float(_puxa_aparo[av_p]) - h
			if float(_puxa_aparo[av_p]) <= 0.0:
				_puxa_aparo.erase(av_p)
	# Decepar (D-044): puxar devagar traz para a mão; puxar RÁPIDO e MUITOS
	# metros (DECEPAR_METROS) arrebenta o embolo. Um tranco não decepa.
	for av in _cut_acc.keys():
		if not _cut_want.has(av):
			_cut_acc[av] = float(_cut_acc[av]) - 1.5 * h
			if float(_cut_acc[av]) <= 0.0:
				_cut_acc.erase(av)
	for av in _cut_want:
		var quem: Flyer = (_cut_want[av] as Array)[2]
		_cut_acc[av] = float(_cut_acc.get(av, 0.0)) + quem.line_rate * h
		var precisa := float((_cut_want[av] as Array)[3]) if (_cut_want[av] as Array).size() > 3 else DECEPAR_METROS * firmeza(av)
		if float(_cut_acc[av]) >= precisa:
			var c: Array = _cut_want[av]
			_pending_cuts.append([av, c[0], c[1], c[2]])
			_cut_acc.erase(av)
	_cut_want.clear()
	# Fatiar a rabiola de quem está em voo (D-056).
	for f in _fatia_want:
		var fw0: Array = _fatia_want[f]
		_fatia_last[f] = [_clock, fw0[0], fw0[1], fw0[2]]
	for f in _fatia_acc.keys():
		if not _fatia_last.has(f) or _clock - float((_fatia_last[f] as Array)[0]) > TANGLE_GAP:
			_fatia_acc[f] = float(_fatia_acc[f]) - 1.5 * h
			if float(_fatia_acc[f]) <= 0.0:
				_fatia_acc.erase(f)
	# contato recente (menos de TANGLE_GAP) e ainda abraçando: vai fatiando
	for f in _fatia_last.keys():
		var fl0: Array = _fatia_last[f]
		var q0: Flyer = fl0[3]
		if _clock - float(fl0[0]) > TANGLE_GAP or q0.cut or q0.kite.spin_mode != KiteBody.SpinMode.SPIN_LOCK or q0.line_rate <= FATIAR_RAPIDO:
			if _clock - float(fl0[0]) > TANGLE_GAP:
				_fatia_last.erase(f)
			continue
		var fw: Array = [fl0[1], fl0[2], fl0[3]]
		var quem2: Flyer = fw[2]
		if protegidas(f as Flyer, quem2):
			_fatia_acc.erase(f)   # D-347: recém-subida: ninguém fatia (nem ela fatia)
			continue
		_fatia_acc[f] = float(_fatia_acc.get(f, 0.0)) + quem2.line_rate * h
		if float(_fatia_acc[f]) >= FATIAR_METROS:
			_fatia_acc.erase(f)
			_fatia_last.erase(f)
			var dono: Flyer = f
			var rab: ParticleChain = fw[0]
			if rab == dono.tail and rab.size() >= 3 and _clock - float(_last_cut.get(dono, -10.0)) >= 0.5:
				_last_cut[dono] = _clock
				var antes_m := rab.rest_total()
				var pedaco := rab.split(clampi(int(fw[1]), 0, rab.size() - 2))
				_separar(rab, pedaco)
				# D-317: o pedaço que ficou segura a pipa como a rabiola inteira
				# (o mesmo arrasto no total): sem ela, a pipa ficava dando coice
				# e zigue-zague depois de ter a rabiola fatiada
				rabiola_fatiada(dono, antes_m)
				loose.append(pedaco)
				events.append({"type": "fatiou", "flyer": dono.id, "catcher": quem2.id, "tail": true, "voando": true})
	_fatia_want.clear()
	for c in _pending_cuts:
		var av: Flyer = c[0]
		if _clock - float(_last_cut.get(av, -10.0)) < 0.5 or (c[1] != av.trailing_line and c[1] != av.tail):
			continue
		_last_cut[av] = _clock
		_decepar(av, c[1], int(c[2]), c[3], loose)
	_pending_cuts.clear()
	_fatiar_soltas(loose, h)


## Aparar (D-029): a linha ou a rabiola de uma avoada encosta na linha ou na
## rabiola de quem está em voo. Só EMBOLA se quem está em voo estiver mandando
## linha (girando) em contato por TANGLE_TIME. Puxando rápido (acima de
## CUT_RATE) em contato, DECEPA o pedaço da avoada no ponto de contato.
## Puxando forte e rápido (abraçando a linha): passa cortando o que encosta.
static func abracando(ct: Flyer) -> bool:
	return ct.kite.spin_mode == KiteBody.SpinMode.SPIN_LOCK and ct.line_rate > DECEPAR_RAPIDO


## D-317: a rabiola de quem está voando foi fatiada (tinha `antes_m`): o
## pedaço que ficou passa a ter o arrasto da inteira (até 6 vezes o dele).
static func rabiola_fatiada(dono: Flyer, antes_m: float) -> void:
	var rab := dono.tail
	if rab != null and rab.rest_total() > 0.3:
		dono.escalar_arrasto_rabiola(clampf(antes_m / rab.rest_total(), 1.0, 6.0))


## D-150: quem está abraçando decepa a avoada (solta ou no aparo de alguém),
## passado o tempo de graça logo depois do corte.
static func pode_decepar(av: Flyer, ct: Flyer) -> bool:
	return av.cut and not av.lost and not ct.cut and av != ct and av.cut_age > DECEPAR_GRACE


func _maybe_snag(ia: int, i: int, ib: int, j: int) -> void:
	for ordem in 2:
		var av_idx := ia if ordem == 0 else ib
		var av_seg := i if ordem == 0 else j
		var ct_idx := ib if ordem == 0 else ia
		var ct_seg := j if ordem == 0 else i
		var av: Flyer = _owners[av_idx]
		var ct: Flyer = _owners[ct_idx]
		var chain: ParticleChain = _chains[av_idx]
		var cchain: ParticleChain = _chains[ct_idx]
		# Fatiar (D-056): passando a linha em cima da RABIOLA de uma pipa em voo,
		# abraçando (puxando forte), a rabiola dela é fatiada — não precisa
		# estar avoada.
		if av != null and ct != null and not av.cut and not ct.cut and chain == av.tail and cchain == ct.line \
				and ct.kite.spin_mode == KiteBody.SpinMode.SPIN_LOCK and ct.line_rate > FATIAR_RAPIDO:
			_fatia_want[av] = [chain, av_seg, ct]
			continue
		# D-150: embolo no ar — a rabiola de uma pipa voando encosta na linha
		# (ou na rabiola) de outra voando e uma das duas está girando
		if av != null and ct != null and av != ct and not av.cut and not ct.cut and chain == av.tail \
				and (cchain == ct.line or cchain == ct.tail) and (_girando(av) or _girando(ct)) and not _emboladas(av, ct):
			var chave_e := [av.get_instance_id(), ct.get_instance_id()]
			var fe: Dictionary = _embolo_formando.get(chave_e, {"t": 0.0})
			fe["t"] = float(fe["t"]) + _h
			fe["last"] = _clock
			_embolo_formando[chave_e] = fe
			if float(fe["t"]) >= EMBOLO_TEMPO:
				_embolo_formando.erase(chave_e)
				var st_e := LineContact.closest_params(chain.pos[av_seg], chain.pos[av_seg + 1], cchain.pos[ct_seg], cchain.pos[ct_seg + 1])
				embolos.append({"a": av, "chain": chain, "idx": av_seg if st_e.x < 0.5 else av_seg + 1, "b": ct, "cchain": cchain,
					"m": cchain.material_coordinate(ct_seg, st_e.y), "t": 0.0})
				events.append({"type": "embolo", "flyer": av.id, "other": ct.id})
			continue
		if av == null or ct == null or not av.cut or av.lost or ct.cut:
			continue
		if not (chain == av.trailing_line or chain == av.tail):
			continue
		if not (cchain == ct.line or cchain == ct.tail):
			continue
		# D-162: fora do aparo, puxando por cima da linha (ou rabiola) da
		# avoada, ela é fatiada fácil: não gruda
		if av.caught_by == null and ct.kite.spin_mode == KiteBody.SpinMode.SPIN_LOCK \
				and ct.line_rate > FATIAR_AVOADA_RAPIDO and cchain == ct.line and av.cut_age > FATIAR_AVOADA_GRACA and not av.lost:
			_cut_want[av] = [chain, av_seg, ct, FATIAR_AVOADA_METROS]
			return
		if abracando(ct):
			if av.caught_by == ct and _tem_link(av, chain):
				continue   # o próprio embolo (já preso neste pedaço) é tratado pelos links
			# abraçando em cima da linha ou da rabiola da avoada: fatia (D-056).
			# D-150: vale também para a avoada que está no aparo de OUTRO
			# pipeiro — dá para tirar a pipa do aparo dele, como uma pipa normal
			if pode_decepar(av, ct):
				_cut_want[av] = [chain, av_seg, ct]
			return
		# D-061: já no seu aparo (pela linha), dá para embolar também pela
		# rabiola (e vice-versa) — só não emaranha de novo no mesmo pedaço,
		# nem com outro pipeiro.
		if av.caught_by != null and (av.caught_by != ct or _tem_link(av, chain)):
			continue
		# D-304: encostou, engancha (não precisa girar; antes D-178 pedia girar)
		# Encostou: o enganche começa (ou continua) a se formar.
		var chave := [av.get_instance_id(), ct.get_instance_id(), chain.get_instance_id()]
		var st := LineContact.closest_params(chain.pos[av_seg], chain.pos[av_seg + 1], cchain.pos[ct_seg], cchain.pos[ct_seg + 1])
		var t: Dictionary = _tangle.get(chave, {"t": 0.0})
		t["last"] = _clock
		t["av"] = av
		t["ct"] = ct
		t["chain"] = chain
		t["idx"] = av_seg if st.x < 0.5 else av_seg + 1
		t["cchain"] = cchain
		t["m"] = cchain.material_coordinate(ct_seg, st.y)
		_tangle[chave] = t
		return


## O embolo cresce enquanto quem aparou segue mandando linha com o contato
## recente (encostou há menos de TANGLE_GAP); senão desfaz devagar.
func _advance_tangles(h: float) -> void:
	for chave in _tangle.keys():
		var t: Dictionary = _tangle[chave]
		var av: Flyer = t["av"]
		var ct: Flyer = t["ct"]
		# D-178: embolar é girar a sua pipa em volta (mandando linha ou
		# desbicando para girar), não um toque; ou, de sorte, a rabiola da
		# avoada enroscando na sua linha com ela girando suspensa por ela
		var ativo := _clock - float(t["last"]) < TANGLE_GAP   # D-304: só encostar
		t["t"] = float(t["t"]) + (h if ativo else -0.5 * h)   # D-178: parou de girar, desfaz (era −0,5)
		var chain: ParticleChain = t["chain"]
		if float(t["t"]) <= 0.0 or ct.cut or not av.cut \
				or (av.caught_by != null and (av.caught_by != ct or _tem_link(av, chain))):
			_tangle.erase(chave)
			continue
		var cchain: ParticleChain = t["cchain"]
		if chain != av.trailing_line and chain != av.tail or (cchain != ct.line and cchain != ct.tail):
			_tangle.erase(chave)
			continue
		if float(t["t"]) >= TANGLE_TIME:
			_tangle.erase(chave)
			links.append({"avoada": av, "chain": chain, "idx": clampi(int(t["idx"]), 0, chain.size() - 1),
				"catcher": ct, "cchain": cchain, "m": float(t["m"]), "captured": false, "forca": 1.0,
				"fisico": true, "voltas": VOLTA_ANEL, "angs": [INF, INF], "contato": _clock, "puxa": 0.0, "aperto": 0.0, "anel": ANEL})
			av.caught_by = ct
			ct.holding += 1
			events.append({"type": "enroscou", "flyer": av.id, "catcher": ct.id, "by_tail": cchain == ct.tail})


## D-105: firmeza do aparo de uma avoada = soma da firmeza dos seus embolos
## (embolada pela linha e pela rabiola conta os dois). 1 = embolo fraco.
func firmeza(av: Flyer) -> float:
	var f := 0.0
	for l in links:
		if l["avoada"] == av and not bool(l["captured"]):
			f += float(l.get("forca", 1.0))
	return maxf(f, 1.0)


## Velocidade de puxada acima da qual o embolo desta avoada vai decepando.
func decepar_rapido(av: Flyer) -> float:
	return DECEPAR_RAPIDO + FIRMEZA_RAPIDO * (firmeza(av) - 1.0)


## D-105: mandando linha (pipa girando) com a avoada no aparo, o embolo aperta;
## e a avoada desce pela linha até a mão, um pouco mais rápido que a puxada.
func _apertar_e_descer(h: float) -> void:
	for l in links:
		if bool(l["captured"]):
			continue
		var ct: Flyer = l["catcher"]
		var av: Flyer = l["avoada"]
		if ct.cut:
			continue
		var fisico := bool(l.get("fisico", false))
		if ct.kite.spin_mode == KiteBody.SpinMode.SPIN_GIVE:
			var antes := firmeza(av)
			if fisico:
				# D-304: girando (mandando linha) a linha dela vai dando voltas na sua
				var vt := float(l.get("voltas", 0.0))
				l["voltas"] = clampf(vt + (1.0 if vt >= 0.0 else -1.0) * APERTA_POR_S * h, -VOLTAS_MAX, VOLTAS_MAX)
			else:
				l["forca"] = minf(float(l.get("forca", 1.0)) + APERTA_POR_S * h, FIRMEZA_MAX)
			if antes < FIRMEZA_AVISO and firmeza(av) >= FIRMEZA_AVISO:
				events.append({"type": "embolo_firme", "flyer": av.id, "catcher": ct.id})
		var cchain: ParticleChain = l["cchain"]
		var puxando := ct.line_rate if ct.kite.spin_mode == KiteBody.SpinMode.SPIN_LOCK else 0.0
		if cchain == ct.line and not fisico:
			var desce := (DESCE_BASE + DESCE_PUXANDO * puxando) * h
			l["m"] = minf(float(l["m"]) + desce, cchain.rest_total() - 0.1)
		if cchain == ct.line or cchain == ct.tail:
			# D-167: o embolo não é um nó na linha da avoada: a linha dela corre
			# pela sua (escorrega pelo cruzamento) até a pipa encostar. Assim a
			# avoada vem junto quando você puxa, em vez de ficar lá atrás.
			# D-178: também presa na sua rabiola (antes ficava pendurada lá
			# longe, na ponta da linha dela)
			var ch: ParticleChain = l["chain"]
			if ch == av.trailing_line:
				var ultimo := ch.size() - 1   # a ponta da pipa
				# posição contínua no segmento idx..idx+1 (sem trancos)
				var sa := float(l.get("s", 0.0))
				var i0 := int(l["idx"])
				if i0 < ultimo - 1 or sa > 0.0:
					sa += (DESCE_BASE + puxando) * h / maxf(ch.rest[mini(i0, ultimo - 1)], 0.05)
					while sa >= 1.0 and i0 < ultimo - 1:
						sa -= 1.0
						i0 += 1
					if i0 >= ultimo - 1:
						sa = 0.0
					l["idx"] = i0
					l["s"] = sa


## Decepa o pedaço da avoada (linha solta ou rabiola) no segmento indicado:
## a parte de fora cai solta; a avoada continua livre.
func _decepar(av: Flyer, chain: ParticleChain, seg: int, ct: Flyer, loose: Array, avisar := true) -> void:
	if chain.size() < 3:
		return
	for l in links.duplicate():
		if l["avoada"] == av:
			links.erase(l)
			(l["catcher"] as Flyer).holding = maxi(0, (l["catcher"] as Flyer).holding - 1)
	av.caught_by = null
	seg = clampi(seg, 0, chain.size() - 2)
	var pedaco := chain.split(seg)
	_separar(chain, pedaco)
	if chain == av.trailing_line:
		# a ponta presa à pipa fica com ela; o resto da linha cai
		av.trailing_line = pedaco
		loose.append(chain)
	else:
		loose.append(pedaco)
	if avisar:
		events.append({"type": "decepou", "flyer": av.id, "catcher": ct.id, "tail": chain == av.tail, "position": pedaco.pos[0]})
		events.append({"type": "fatiou", "flyer": av.id, "catcher": ct.id, "tail": chain == av.tail, "voando": false})


## D-162: pedaço solto (linha de pipa perdida, rabiola fatiada) encostando na
## linha de um pipeiro que está se mexendo: é fatiado no ponto de contato.
func _maybe_fatiar_solta(ia: int, i: int, ib: int, j: int) -> void:
	for ordem in 2:
		var solta_idx := ia if ordem == 0 else ib
		var outro_idx := ib if ordem == 0 else ia
		if _owners[solta_idx] != null or _owners[outro_idx] == null:
			continue
		var f: Flyer = _owners[outro_idx]
		if f.cut or _chains[outro_idx] != f.line:
			continue
		var solta: ParticleChain = _chains[solta_idx]
		# linha presa nas pontas (varal, linha esticada fixa) não é pedaço caindo
		if solta.inv_mass[0] == 0.0 or solta.inv_mass[solta.inv_mass.size() - 1] == 0.0:
			continue
		_pedaco_want[solta] = [i if ordem == 0 else j, f]


func _fatiar_soltas(loose: Array, h: float) -> void:
	for c in _pedaco_acc.keys():
		if not _pedaco_want.has(c):
			_pedaco_acc.erase(c)
	for c in _pedaco_want.keys():
		var ch: ParticleChain = c
		var w: Array = _pedaco_want[c]
		var f: Flyer = w[1]
		# a sua linha correndo (puxada, largada) ou varrendo (a pipa andando)
		_pedaco_acc[c] = float(_pedaco_acc.get(c, 0.0)) + (f.line_rate + 0.3 * f.kite.velocity.length()) * h
		if float(_pedaco_acc[c]) >= FATIAR_SOLTA_METROS and ch.size() >= 4 and loose.has(ch):
			_pedaco_acc.erase(c)
			var seg := clampi(int(w[0]), 0, ch.size() - 2)
			var onde := ch.pos[seg].lerp(ch.pos[seg + 1], 0.5)
			var resto := ch.split(seg)
			_separar(ch, resto)
			loose.append(resto)
			events.append({"type": "fatiou_solta", "position": onde, "by": f.id})
	_pedaco_want.clear()


## D-162: as duas pontas do corte recuam, cada uma para o seu lado (a linha
## estava esticada), e por um instante não grudam em linha de pipeiro: dá
## para ver a linha se separando e caindo.
func _separar(a: ParticleChain, b: ParticleChain) -> void:
	a.relaxar(true)   # D-251: sem coice
	b.relaxar(false)
	var na := a.pos.size()
	if na >= 2:
		var da := (a.pos[na - 2] - a.pos[na - 1])
		if da.length_squared() > 1e-8:
			da = da.normalized()
			for k in mini(4, na - 1):
				var i := na - 1 - k
				if a.inv_mass[i] > 0.0:
					a.vel[i] += da * RECUO_PONTA * (1.0 - 0.25 * k)
			a.pos[na - 1] += da * 0.03
			a.prev[na - 1] = a.pos[na - 1]
	var nb := b.pos.size()
	if nb >= 2:
		var db := (b.pos[1] - b.pos[0])
		if db.length_squared() > 1e-8:
			db = db.normalized()
			for k in mini(4, nb - 1):
				if b.inv_mass[k] > 0.0:
					b.vel[k] += db * RECUO_PONTA * (1.0 - 0.25 * k)
			b.pos[0] += db * 0.03
			b.prev[0] = b.pos[0]
	_sem_grudar[a.get_instance_id()] = _clock + SEM_GRUDAR
	_sem_grudar[b.get_instance_id()] = _clock + SEM_GRUDAR
	if _sem_grudar.size() > 64:
		for k in _sem_grudar.keys():
			if float(_sem_grudar[k]) < _clock:
				_sem_grudar.erase(k)


## D-251: por `tempo` s os dois pedaços de uma linha cortada não encostam em
## outra linha (passam livres pelo cruzamento e caem).
func _livres_por(a: ParticleChain, b: ParticleChain, tempo: float) -> void:
	for c in [a, b]:
		if c != null:
			_sem_grudar[(c as ParticleChain).get_instance_id()] = _clock + tempo


## D-164: esquece tudo o que guardava desta pipa (ela saiu do mundo). Sem
## isso, cada pipa removida continuava na memória (com linha e rabiola) e as
## contas iam ficando mais lentas numa partida longa.
func esquecer(f: Flyer) -> void:
	var cadeias := {}
	var ids := {}
	for c in f.chains():
		cadeias[c] = true
		ids[(c as Object).get_instance_id()] = true
	for d in [_tangle, _embolo_formando, _pedaco_want, _pedaco_acc, _cut_want, _fatia_want, _fatia_acc, _fatia_last, _cut_acc, _solta_acc, _chao, _last_cut, _puxa_aparo]:
		for k in (d as Dictionary).keys():
			var fora := false
			if k is Flyer or k is ParticleChain:
				fora = k == f or cadeias.has(k)
			elif k is Array:
				for x in k:
					# (as chaves têm Flyer, ParticleChain ou o número de um deles)
					if x is Object:
						if x == f or (x is ParticleChain and cadeias.has(x)):
							fora = true
					elif x is int and (x == f.get_instance_id() or ids.has(x)):
						fora = true
			if not fora:
				var v = d[k]
				if v is Array:
					for x in v:
						if x is Object and (x == f or cadeias.has(x)):
							fora = true
			if fora:
				(d as Dictionary).erase(k)
	for c in cadeias:
		_sem_grudar.erase((c as Object).get_instance_id())


## Mantém cada ponto enroscado preso ao seu lugar no material da outra linha.
## D-150: pipas no embolo estão voando presas uma à outra?
func _emboladas(a: Flyer, b: Flyer) -> bool:
	for e in embolos:
		if (e["a"] == a and e["b"] == b) or (e["a"] == b and e["b"] == a):
			return true
	return false


## D-150: está num embolo (com alguém)?
func no_embolo(f: Flyer) -> bool:
	for e in embolos:
		if e["a"] == f or e["b"] == f:
			return true
	return false


## D-150: mantém a rabiola enroscada no seu ponto da outra (como um aparo).
func _solve_embolos() -> void:
	for e in embolos:
		var chain: ParticleChain = e["chain"]
		var cchain: ParticleChain = e["cchain"]
		var a: Flyer = e["a"]
		var b: Flyer = e["b"]
		if a.cut or b.cut or chain != a.tail or (cchain != b.line and cchain != b.tail):
			continue
		var idx := clampi(int(e["idx"]), 0, chain.size() - 1)
		var loc := cchain.locate_material(float(e["m"]))
		var seg := int(loc.x)
		var s := loc.y
		var p := cchain.pos[seg].lerp(cchain.pos[seg + 1], s)
		var d := chain.pos[idx] - p
		var dist := d.length()
		if dist < LINK_SLACK:
			continue
		var n := d / dist
		var wq := chain.inv_mass[idx]
		var wp := cchain.inv_mass[seg] * (1.0 - s) * (1.0 - s) + cchain.inv_mass[seg + 1] * s * s
		if wq + wp < 1e-12:
			continue
		# corrige devagar (no máximo 5 cm por passo): a rabiola é leve e um
		# puxão grande dela faz a física explodir
		var dl := -minf(dist - LINK_SLACK, 0.05) / (wq + wp)
		chain.pos[idx] += n * (wq * dl)
		cchain.pos[seg] -= n * (cchain.inv_mass[seg] * (1.0 - s) * dl)
		cchain.pos[seg + 1] -= n * (cchain.inv_mass[seg + 1] * s * dl)


## D-150: o embolo se resolve como na vida real: os dois puxam até esticar as
## linhas; esticadas, as duas se gastam (perto da pipa) e a mais fraca rompe
## primeiro. Quem rompeu vira avoada presa na outra (aparada no embolo).
## Ninguém resolvendo, o vento acaba desenrolando.
func avancar_embolos(h: float) -> void:
	for chave in _embolo_formando.keys():
		if _clock - float((_embolo_formando[chave] as Dictionary).get("last", 0.0)) > TANGLE_GAP:
			_embolo_formando.erase(chave)
	for e in embolos.duplicate():
		var a: Flyer = e["a"]
		var b: Flyer = e["b"]
		e["t"] = float(e["t"]) + h
		if a.tail == null or e["chain"] != a.tail or (e["cchain"] != b.line and e["cchain"] != b.tail):
			embolos.erase(e)   # rabiola fatiada, linha trocada
			continue
		if a.cut or b.cut:
			embolos.erase(e)
			_embolo_vira_aparo(e)
			continue
		var cc: ParticleChain = e["cchain"]
		var lc := cc.locate_material(float(e["m"]))
		var pc := cc.pos[int(lc.x)].lerp(cc.pos[mini(int(lc.x) + 1, cc.size() - 1)], lc.y)
		if (e["chain"] as ParticleChain).pos[clampi(int(e["idx"]), 0, (e["chain"] as ParticleChain).size() - 1)].distance_to(pc) > 4.0:
			embolos.erase(e)   # escapou (separou demais): desfaz
			events.append({"type": "desembolou", "flyer": a.id, "other": b.id})
			continue
		if float(e["t"]) > EMBOLO_SOLTA:
			embolos.erase(e)
			events.append({"type": "desembolou", "flyer": a.id, "other": b.id})
			continue
		for f in [a, b]:
			var fl: Flyer = f
			if fl.line == null:
				continue
			var forca := clampf((fl.tension - EMBOLO_TENSAO) / 24.0, 0.0, 1.0)
			if forca > 0.0:
				# gasta perto da pipa (onde a linha dá o tranco no embolo)
				fl.line.add_wear(fl.line.size() - 2, 0.5, forca * EMBOLO_DESGASTE * h)


func _embolo_vira_aparo(e: Dictionary) -> void:
	var a: Flyer = e["a"]
	var b: Flyer = e["b"]
	var av: Flyer = a if a.cut else b
	var ct: Flyer = b if av == a else a
	if av.cut and ct.cut:
		return
	# o ponto do embolo, na corrente de quem ficou e na de quem caiu
	var ponto: Vector3 = (e["chain"] as ParticleChain).pos[clampi(int(e["idx"]), 0, (e["chain"] as ParticleChain).size() - 1)]
	var cadeia_ct: ParticleChain = ct.tail if ct == a else (ct.line if e["cchain"] == ct.line else ct.tail)
	var cadeia_av: ParticleChain = av.tail
	if av == b and av.trailing_line != null:
		cadeia_av = av.trailing_line
	if cadeia_ct == null or cadeia_av == null or cadeia_ct.size() < 2 or cadeia_av.size() < 2:
		return
	var idx := 0
	var melhor := INF
	for i in cadeia_av.size():
		var dd := cadeia_av.pos[i].distance_squared_to(ponto)
		if dd < melhor:
			melhor = dd
			idx = i
	var seg := 0
	var sm := 0.0
	melhor = INF
	for i in cadeia_ct.size() - 1:
		var pa := cadeia_ct.pos[i]
		var ab := cadeia_ct.pos[i + 1] - pa
		var t := clampf((ponto - pa).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var dd := ponto.distance_squared_to(pa + ab * t)
		if dd < melhor:
			melhor = dd
			seg = i
			sm = t
	links.append({"avoada": av, "chain": cadeia_av, "idx": idx, "catcher": ct, "cchain": cadeia_ct,
		"m": cadeia_ct.material_coordinate(seg, sm), "captured": false, "forca": 2.0})
	av.caught_by = ct
	ct.holding += 1
	events.append({"type": "enroscou", "flyer": av.id, "catcher": ct.id, "by_tail": cadeia_ct == ct.tail, "embolo": true})


func _solve_links() -> void:
	_solve_links_uma()
	# D-202: o aparo puxa pontos da sua rabiola (ou da linha dela) que já
	# tinham sido presos na pipa neste subpasso: puxando rápido, a rabiola
	# descolava da sua pipa (e a ponta da linha da avoada da pipa dela) — a
	# "separação" no desenho. Prende de novo, depois do aparo.
	for l in links:
		var ct: Flyer = l["catcher"]
		var av: Flyer = l["avoada"]
		if ct.cut:
			continue
		if l["cchain"] == ct.tail and ct.tail != null:
			ct._attach(ct.tail, 0, ct.kite.definition.tail_attach)
		if l["chain"] == av.trailing_line and av.trailing_line != null and av.trailing_line.size() >= 2:
			av._attach(av.trailing_line, av.trailing_line.size() - 1, av.kite.definition.tow_point)
		if l["chain"] == av.tail and av.tail != null:
			av._attach(av.tail, 0, av.kite.definition.tail_attach)


func _solve_links_uma() -> void:
	for l in links:
		var chain: ParticleChain = l["chain"]
		var cchain: ParticleChain = l["cchain"]
		var ct: Flyer = l["catcher"]
		var av: Flyer = l["avoada"]
		# Ligação que perdeu o sentido (quem aparou foi cortado, a avoada mudou
		# de pedaço): não puxa nada; check_snags desfaz no fim do subpasso.
		if ct.cut or (cchain != ct.line and cchain != ct.tail) or (chain != av.trailing_line and chain != av.tail):
			continue
		var idx: int = l["idx"]
		var loc := cchain.locate_material(float(l["m"]))
		var seg := int(loc.x)
		var s := loc.y
		var p := cchain.pos[seg].lerp(cchain.pos[seg + 1], s)
		# D-167: o ponto na linha da avoada pode estar entre dois pontos (sa)
		var sa := float(l.get("s", 0.0))
		var i1 := mini(idx + 1, chain.size() - 1)
		var q := chain.pos[idx] if sa <= 0.0 else chain.pos[idx].lerp(chain.pos[i1], sa)
		var d := q - p
		var dist := d.length()
		var folga := float(l.get("anel", LINK_SLACK))
		if dist < folga:
			continue
		var n := d / dist
		var wq := chain.inv_mass[idx] if sa <= 0.0 else chain.inv_mass[idx] * (1.0 - sa) * (1.0 - sa) + chain.inv_mass[i1] * sa * sa
		var wp := cchain.inv_mass[seg] * (1.0 - s) * (1.0 - s) + cchain.inv_mass[seg + 1] * s * s
		if wq + wp < 1e-12:
			continue
		var dl := -minf(dist - folga, 0.5) / (wq + wp)   # no máximo 0,5 m por passo
		if sa <= 0.0:
			chain.pos[idx] += n * (wq * dl)
		else:
			chain.pos[idx] += n * (chain.inv_mass[idx] * (1.0 - sa) * dl)
			chain.pos[i1] += n * (chain.inv_mass[i1] * sa * dl)
		cchain.pos[seg] -= n * (cchain.inv_mass[seg] * (1.0 - s) * dl)
		cchain.pos[seg + 1] -= n * (cchain.inv_mass[seg + 1] * s * dl)
		if bool(l.get("fisico", false)):
			# o quanto a avoada puxa o anel ao longo da sua linha (para a mão +)
			# (e o quanto aperta contra ela): atrito de Coulomb no anel
			var para_mao := (cchain.pos[seg] - cchain.pos[seg + 1]).normalized()
			var corr := n * (-dl) * wq
			var par := corr.dot(para_mao)
			l["puxa"] = float(l.get("puxa", 0.0)) + par
			l["aperto"] = float(l.get("aperto", 0.0)) + (corr - para_mao * par).length()


## Pipa aparada (chegou na mão), pipa perdida (chão) e enroscos desfeitos.
func check_snags(flyers: Array) -> void:
	var dt := clampf(_clock - _snag_clock, 0.0, 0.1)
	_snag_clock = _clock
	for f in flyers:
		(f as Flyer).caught_by_tail = false
	var contadas := {}
	for l in links.duplicate():
		if not links.has(l):
			continue   # já solto neste passo (outro embolo da mesma avoada)
		var av: Flyer = l["avoada"]
		var ct: Flyer = l["catcher"]
		var cchain: ParticleChain = l["cchain"]
		if ct.cut or (cchain != ct.line and cchain != ct.tail):
			# quem aparou teve a linha cortada: a avoada se solta de novo
			links.erase(l)
			av.caught_by = null
			ct.holding = maxi(0, ct.holding - 1)
			continue
		if l["chain"] == av.tail:
			av.caught_by_tail = true   # presa (também) pela rabiola: vem rodando
		if bool(l["captured"]):
			continue
		# Sair do aparo (D-044): tenteando sem parar uns 3 s, o embolo solta
		# (todos os embolos da avoada; conta uma vez por avoada, D-061).
		if not contadas.has(av):
			contadas[av] = true
			# D-304: enrolada de verdade (uma volta ou mais) não sai no tenteio
			if ct.tenteio_age < 0.6 and absf(float(l.get("voltas", 0.0))) < 1.0:
				_solta_acc[av] = float(_solta_acc.get(av, 0.0)) + dt
			else:
				_solta_acc[av] = maxf(0.0, float(_solta_acc.get(av, 0.0)) - 0.5 * dt)
		if float(_solta_acc.get(av, 0.0)) >= SAIR_APARO:
			for l2 in links.duplicate():
				if l2["avoada"] == av:
					links.erase(l2)
			av.caught_by = null
			_solta_acc.erase(av)
			_cut_acc.erase(av)
			events.append({"type": "soltou", "flyer": av.id, "catcher": ct.id})
			continue
		var loc := cchain.locate_material(float(l["m"]))
		var p := cchain.pos[int(loc.x)].lerp(cchain.pos[int(loc.x) + 1], loc.y)
		var na_mao := p.distance_to(ct.hand_position) < CAPTURE_DISTANCE
		if cchain == ct.line and float(l["m"]) >= cchain.rest_total() - 0.3:
			na_mao = true
		# D-304: a linha toda recolhida (a pipa já perto da mão) e a avoada
		# enrolada nela: chegou (escorregou até a sua pipa, vem com ela)
		if cchain == ct.line and bool(l.get("fisico", false)) and cchain.rest_total() <= Pilot.MIN_LINE + 1.0:
			na_mao = true
		# D-167: presa pela linha dela, só é aparada quando a linha correu até
		# a pipa (a pipa chega junto na mão)
		# D-304: enrolada na sua linha e ela na sua mão, a linha dela está na
		# mão: aparada (não precisa esperar a linha correr até a pipa)
		if na_mao and not bool(l.get("fisico", false)) and l["chain"] == av.trailing_line and int(l["idx"]) < (l["chain"] as ParticleChain).size() - 2:
			na_mao = false
		if na_mao:
			# D-107: uma aparada é UMA pipa, mesmo embolada pela linha e pela
			# rabiola (dois embolos): conta e avisa uma vez só
			var ja := av.captured
			for l2 in links:
				if l2["avoada"] == av:
					l2["captured"] = true
			av.captured = true
			if not ja:
				ct.catches += 1
				events.append({"type": "aparada", "flyer": av.id, "catcher": ct.id})
	# Enroscos ainda não trazidos, contados de novo (o aviso não fica preso).
	for f in flyers:
		(f as Flyer).holding = 0
	for l in links:
		if not bool(l["captured"]):
			(l["catcher"] as Flyer).holding += 1
	for f in flyers:
		var fl: Flyer = f
		# Pipa no chão ainda pode ser aparada enquanto a linha e a rabiola
		# caem (D-044); só depois de um tempo no chão vira perdida.
		if fl.cut and fl.caught_by == null and not fl.lost and fl.kite_on_ground:
			_chao[fl] = float(_chao.get(fl, 0.0)) + dt
			if float(_chao[fl]) >= PERDIDA_CHAO:
				fl.lost = true
				_chao.erase(fl)
				events.append({"type": "perdida", "flyer": fl.id})


## D-347: alguma das duas acabou de subir (proteção dos primeiros segundos)?
static func protegidas(a: Flyer, b: Flyer) -> bool:
	return (a != null and a.protecao > 0.0) or (b != null and b.protecao > 0.0)


## Verifica rupturas. Chamar uma vez por subpasso, depois de `solve`.
func check_breaks(flyers: Array, loose: Array) -> void:
	if not enabled:
		return
	# Laços: rompe a linha que perdeu a integridade, no ponto de encontro.
	for e in engagements.duplicate():
		var ca := _linha_do_laco(e, "a")
		var cb := _linha_do_laco(e, "b")
		if ca == null or cb == null or not e.has("ia"):
			continue
		var perde: Flyer = null
		var cadeia: ParticleChain = null
		var seg := 0
		var autor: Flyer = null
		var ponto := Vector2(-1.0, 0.5)
		if float(e.get("wa", 0.0)) >= ca.strength and float(e.get("wa", 0.0)) >= float(e.get("wb", 0.0)):
			perde = e["a"]
			cadeia = ca
			seg = int(e["ia"])
			autor = piloto(e, "b")
			if e.has("ma"):
				ponto = ca.locate_material(float(e["ma"]))
		elif float(e.get("wb", 0.0)) >= cb.strength:
			perde = e["b"]
			cadeia = cb
			seg = int(e["ib"])
			autor = piloto(e, "a")
			if e.has("mb"):
				ponto = cb.locate_material(float(e["mb"]))
		if perde == null:
			continue
		if protegidas(e["a"] as Flyer, e["b"] as Flyer):
			# D-347: uma das duas acabou de subir: o relô não corta ninguém
			# (e o desgaste não fica guardado para cortar quando acabar)
			e["wa"] = 0.0
			e["wb"] = 0.0
			continue
		# D-251: rompe no ponto exato em que as linhas se cruzam (antes, no
		# meio do pedaço de linha, até meio pedaço longe do cruzamento)
		var s_corte := 0.5
		if ponto.x >= 0.0 and absi(int(ponto.x) - seg) <= 1:
			seg = int(ponto.x)
			s_corte = ponto.y
		seg = clampi(seg, 0, cadeia.size() - 2)
		var onde := cadeia.pos[seg].lerp(cadeia.pos[seg + 1], s_corte)
		engagements.erase(e)
		if perde.cut:
			# D-152: cortaram a linha da pipa que estava no aparo: ela sai do
			# aparo (avoada de novo) e o pedaço de linha de fora cai
			var de_quem: Flyer = perde.caught_by
			_decepar(perde, cadeia, seg, autor, loose, false)
			events.append({"type": "tirou_do_aparo", "flyer": perde.id, "catcher": de_quem.id if de_quem != null else -1, "by": autor.id})
			continue
		perde.cut_line(seg, s_corte)
		# D-251: os dois pedaços passam livres pela linha de quem cortou
		# (antes um pedaço ficava em cima dela e a avoada saía arrastando)
		_livres_por(perde.line, perde.trailing_line, SEM_GRUDAR_CORTE)
		# D-281: o placar do relô (como no Manda Busca): quanto durou e a
		# linha renovada de cada um, em média
		var tr := maxf(float(e.get("t_relo", 0.0)), 0.01)
		var ren_a := float(e.get("soma_ren_a", 0.0)) / tr
		var ren_b := float(e.get("soma_ren_b", 0.0)) / tr
		var perdeu_a: bool = perde == e["a"]
		events.append({"type": "ruptura", "flyer": perde.id, "segment": seg, "position": onde, "by": autor.id,
			"relo_t": float(e.get("idade", tr)), "ren_vitima": ren_a if perdeu_a else ren_b, "ren_autor": ren_b if perdeu_a else ren_a})
	for f in flyers:
		var fl: Flyer = f
		if fl.cut or fl.line == null:
			continue
		var quem_p := fl.line.last_contact as Flyer
		if fl.protecao > 0.0 or (quem_p != null and quem_p.protecao > 0.0):
			fl.line.wear_bins.clear()   # D-347: protegida (ela ou quem encostou): a linha não gasta
			continue
		if fl.line.max_wear() >= fl.line.strength:
			var seg := fl.line.weakest_segment()
			var onde := fl.line.pos[seg].lerp(fl.line.pos[seg + 1], 0.5)
			var quem: Flyer = fl.line.last_contact as Flyer
			for e in engagements:
				if e["a"] == fl:
					quem = e["b"]
				elif e["b"] == fl:
					quem = e["a"]
			fl.cut_line(seg)
			_livres_por(fl.line, fl.trailing_line, SEM_GRUDAR_CORTE)
			events.append({"type": "ruptura", "flyer": fl.id, "segment": seg, "position": onde,
				"by": quem.id if quem != null else -1})
	# Rabiolas e pedaços soltos também podem romper (menos importante por ora).
	for c in loose.duplicate():
		var ch: ParticleChain = c
		if ch.max_wear() >= ch.strength and ch.pos.size() > 3:
			var seg := ch.weakest_segment()
			var resto := ch.split(seg)
			loose.append(resto)
			events.append({"type": "pedaco", "segment": seg})


func take_events() -> Array:
	var e := events
	events = []
	return e


## Esquece enroscos que envolvem um pipeiro que saiu do mundo.
func forget(f: Flyer) -> void:
	for e in embolos.duplicate():
		if e["a"] == f or e["b"] == f:
			embolos.erase(e)
	_cut_acc.erase(f)
	_puxa_aparo.erase(f)
	_fatia_acc.erase(f)
	_fatia_last.erase(f)
	_solta_acc.erase(f)
	_chao.erase(f)
	_last_cut.erase(f)
	for e in engagements.duplicate():
		if e["a"] == f or e["b"] == f:
			engagements.erase(e)
	for l in links.duplicate():
		if l["avoada"] == f or l["catcher"] == f:
			links.erase(l)
			if l["catcher"] != f and not bool(l["captured"]):
				(l["catcher"] as Flyer).holding = maxi(0, (l["catcher"] as Flyer).holding - 1)
			if l["avoada"] != f:
				(l["avoada"] as Flyer).caught_by = null
	esquecer(f)   # D-164: e o resto (embolos em formação, pedaços, fatias)


## D-152: quem comanda esta linha no relô. A linha de uma pipa em voo é do
## dono; a linha de uma pipa NO APARO (embolada na linha de alguém, ainda no
## alto) é comandada por quem aparou: ela briga como uma pipa no alto — dá
## para cortar com ela, e dá para tirá-la do aparo cortando a linha dela.
## null = esta linha não entra no relô.
static func piloto_da_linha(f: Flyer, c: ParticleChain) -> Flyer:
	if f == null or c == null:
		return null
	if not f.cut:
		return f if c == f.line else null
	if c != f.trailing_line or f.lost or f.captured or f.caught_by == null or f.caught_by.cut:
		return null
	if f.cut_age <= DECEPAR_GRACE:
		return null   # logo depois do corte ainda não (dá tempo de aparar)
	return f.caught_by


## Quem comanda o lado a / b de um laço (o dono, ou quem aparou).
static func piloto(e: Dictionary, lado: String) -> Flyer:
	return e.get("p" + lado, e[lado])


func _linha_do_laco(e: Dictionary, lado: String) -> ParticleChain:
	var f: Flyer = e[lado]
	var c: ParticleChain = e.get("c" + lado, f.line)
	return c if piloto_da_linha(f, c) == piloto(e, lado) and piloto(e, lado) != null else null


func _maybe_engage(ia: int, i: int, ib: int, j: int) -> void:
	var fa: Flyer = _owners[ia]
	var fb: Flyer = _owners[ib]
	if fa == null or fb == null or fa == fb:
		return
	var a: ParticleChain = _chains[ia]
	var b: ParticleChain = _chains[ib]
	var pa := piloto_da_linha(fa, a)
	var pb := piloto_da_linha(fb, b)
	if pa == null or pb == null or pa == pb:
		return   # (a sua aparada não briga com você)
	for e in engagements:
		if (e["a"] == fa and e["b"] == fb) or (e["a"] == fb and e["b"] == fa):
			return
	var st := LineContact.closest_params(a.pos[i], a.pos[i + 1], b.pos[j], b.pos[j + 1])
	engagements.append({"a": fa, "b": fb, "pa": pa, "pb": pb, "ca": a, "cb": b,
		"ma": a.material_coordinate(i, st.x), "mb": b.material_coordinate(j, st.y),
		"ini_a": _entrou_correndo(pa), "ini_b": _entrou_correndo(pb)})
	events.append({"type": "lacou", "flyer": fa.id, "other": fb.id})


## Acha de novo o ponto de encontro perto do anterior e segura as linhas juntas.
func _solve_engagements(h: float, wear_k: float, primeira := true) -> void:
	contact_points.clear()
	for e in engagements.duplicate():
		var a := _linha_do_laco(e, "a")
		var b := _linha_do_laco(e, "b")
		if a == null or b == null:
			engagements.erase(e)
			continue
		var fa: Flyer = piloto(e, "a")   # D-152: no aparo, quem comanda é quem aparou
		var fb: Flyer = piloto(e, "b")
		var ia := int(a.locate_material(float(e["ma"])).x)
		var ib := int(b.locate_material(float(e["mb"])).x)
		var melhor := INF
		var bi := ia
		var bj := ib
		var bst := Vector2.ZERO
		for i in range(maxi(0, ia - 3), mini(a.size() - 1, ia + 4)):
			for j in range(maxi(0, ib - 3), mini(b.size() - 1, ib + 4)):
				var st := LineContact.closest_params(a.pos[i], a.pos[i + 1], b.pos[j], b.pos[j + 1])
				var d := a.pos[i].lerp(a.pos[i + 1], st.x).distance_squared_to(b.pos[j].lerp(b.pos[j + 1], st.y))
				if d < melhor:
					melhor = d
					bi = i
					bj = j
					bst = st
		var ma := a.material_coordinate(bi, bst.x)
		var mb := b.material_coordinate(bj, bst.y)
		e["ma"] = ma
		e["mb"] = mb
		# D-174: o laço não é um ímã. As linhas só ficam juntas enquanto se
		# apertam uma contra a outra (o contato normal, que só empurra); se uma
		# pipa sobe, desbica ou puxa e as linhas se afastam, o contato se desfaz
		# na hora. Antes, um "segura junto" puxava as linhas de volta e elas
		# ficavam grudadas até uma cortar. O desgaste do relô fica guardado um
		# pouco (LACO_ESQUECE), para um encosta-solta rápido não zerar o relô.
		var longe := sqrt(melhor) > CONTACT_RADIUS + LACO_SOLTA
		if longe:
			e["solto"] = float(e.get("solto", 0.0)) + h
			if float(e["solto"]) > LACO_ESQUECE:
				engagements.erase(e)
				events.append({"type": "laco_soltou", "flyer": (e["a"] as Flyer).id, "other": (e["b"] as Flyer).id})
			continue
		e["solto"] = 0.0
		var f := float(e.get("f", 0.0))
		# Encostadas de verdade num cruzamento, as linhas se apertam com uma
		# força da ordem da tensão delas (o solver de contato só vê a
		# penetração de cada subpasso, que quase some com as linhas já
		# separadas pelo raio): é ela que gasta no relô.
		if sqrt(melhor) <= CONTACT_RADIUS + LACO_ENCOSTA:
			f = maxf(f, LACO_APERTO * (fa.tension + fb.tension))
		# A força no ponto de encontro não passa muito da tensão das linhas.
		f = minf(f, 2.0 * (fa.tension + fb.tension) + 1.0)
		# D-192: o relô "esquenta": o desgaste começa fraco e chega ao normal
		# depois de RELO_AQUECE s de linhas encostadas (o tempo conta só
		# encostado; se soltam e voltam, continua de onde parou até o laço ser
		# esquecido). Um encosto de passagem não corta; o relô segurado, sim.
		# D-285: conta o tempo só na passada que gasta (antes contava em todas
		# as passadas do solver: o relô "esquentava" duas vezes mais rápido)
		if primeira:
			e["idade"] = float(e.get("idade", 0.0)) + h
		var aquece := clampf(float(e.get("idade", 0.0)) / RELO_AQUECE, 0.0, 1.0)   # D-324: laço novo numa passada que não é a primeira não tinha "idade" (erro parava o relô)
		if wear_k > 0.0:
			# D-281 (como no Manda Busca, "a regra de tudo"): ARREBENTA A LINHA
			# QUE LEVA O ATRITO SEMPRE NO MESMO PONTO. Linha renovada = quantos
			# metros da linha de cada um passam pelo cruzamento por segundo
			# (a coordenada material do ponto de encontro em cada linha). Quem
			# atravessa (a sua linha corre pelo ponto e o ponto fica parado na
			# linha dele) corta; quem só raspa (o ponto anda pela linha dele e
			# fica parado na sua) se serra. Puxar para a mão de quem está parado
			# arrasta o cruzamento pela linha dele: você se serra.
			_medir_renovada(e, ma, mb, h)
			var ren_a := float(e.get("ren_a", 0.0))
			var ren_b := float(e.get("ren_b", 0.0))
			# o atrito: força de aperto × velocidade de esfrega no cruzamento
			# D-285: o tremido do vento (até ~0,6 m/s) não conta como esfregar
			var esfrega := maxf(sqrt(ren_a * ren_a + ren_b * ren_b) - RENOVA_TREMIDO, 0.0) + RENOVA_BASE
			# quem renova menos leva quase todo o calor no mesmo ponto
			var qa := (ren_a + RENOVA_REF) * (ren_a + RENOVA_REF)
			var qb := (ren_b + RENOVA_REF) * (ren_b + RENOVA_REF)
			var parte_a := qb / (qa + qb)
			var parte_b := qa / (qa + qb)
			# D-181: a linha que esfrega corta conforme o "corte" dela; D-259:
			# linha frouxa (com barriga) não aperta a outra: perde
			var gasta_a := parte_a * b.corte * (1.0 + RELO_PRESSAO * _frouxa(fa))
			var gasta_b := parte_b * a.corte * (1.0 + RELO_PRESSAO * _frouxa(fb))
			# o aperto entra pela raiz: apertando mais, o encosto alarga e o
			# calor se espalha nele (vento fraco não deixa o relô eterno)
			var k := wear_k * aquece * aquece * RELO_CALOR * sqrt(f) * esfrega * h   # D-285: começa bem fraco
			e["wa"] = float(e.get("wa", 0.0)) + k * gasta_a
			e["wb"] = float(e.get("wb", 0.0)) + k * gasta_b
			# D-285: "mal encosta e já corta": nenhum relô corta antes de
			# RELO_MIN_S de linhas encostadas (o Manda Busca corta em 0,7 a 1,2 s)
			if float(e.get("idade", 0.0)) < RELO_MIN_S:
				e["wa"] = minf(float(e["wa"]), 0.95 * a.strength)
				e["wb"] = minf(float(e["wb"]), 0.95 * b.strength)
			# o placar do relô (para a mensagem do fim, como no Manda Busca)
			e["t_relo"] = float(e.get("t_relo", 0.0)) + h
			e["soma_ren_a"] = float(e.get("soma_ren_a", 0.0)) + ren_a * h
			e["soma_ren_b"] = float(e.get("soma_ren_b", 0.0)) + ren_b * h
		e["ia"] = bi
		e["ib"] = bj
		var cp := a.pos[bi].lerp(a.pos[bi + 1], bst.x)
		_medir_serrada(e, a, bi, b, bj, cp, h)
		contact_points.append(cp)


## D-281: linha renovada de cada lado (m/s): quanto a coordenada material do
## ponto de encontro anda em cada linha. Pulo grande (o ponto foi achado em
## outro lugar) não conta.
func _medir_renovada(e: Dictionary, ma: float, mb: float, h: float) -> void:
	if e.has("ma_ant") and h > 0.0:
		# com sinal: o ponto achado de novo a cada passo treme para lá e para
		# cá; só o que anda de verdade (na média) é linha renovada
		var da := (ma - float(e["ma_ant"])) / h
		var db := (mb - float(e["mb_ant"])) / h
		if absf(da) < RENOVA_PULO and absf(db) < RENOVA_PULO:
			var k := 1.0 - exp(-h / RENOVA_TAU)
			e["vm_a"] = lerpf(float(e.get("vm_a", 0.0)), da, k)
			e["vm_b"] = lerpf(float(e.get("vm_b", 0.0)), db, k)
			e["ren_a"] = absf(float(e["vm_a"]))
			e["ren_b"] = absf(float(e["vm_b"]))
	e["ma_ant"] = ma
	e["mb_ant"] = mb


## D-162: quanto o ponto de encontro está correndo pela linha de cada um, na
## direção da mão (índice 0 é a mão). Correr pela linha de B para a mão de B
## é A serrando B (serra_a), e vice-versa. Só geometria: não importa quem
## aperta mais o botão, e sim como as linhas entram e se mexem.
func _medir_serrada(e: Dictionary, a: ParticleChain, ia: int, b: ParticleChain, ib: int, cp: Vector3, h: float) -> void:
	if e.has("cp") and h > 0.0:
		var v: Vector3 = (cp - (e["cp"] as Vector3)) / h
		if v.length() < SERRA_MAX:
			var ta := a.pos[ia] - a.pos[ia + 1]
			var tb := b.pos[ib] - b.pos[ib + 1]
			var para_mao_a := maxf(0.0, v.dot(ta.normalized())) if ta.length_squared() > 1e-8 else 0.0
			var para_mao_b := maxf(0.0, v.dot(tb.normalized())) if tb.length_squared() > 1e-8 else 0.0
			var k := 1.0 - exp(-h / 0.12)
			# correndo igual pelas duas (linhas paralelas) ninguém serra
			e["serra_a"] = lerpf(float(e.get("serra_a", 0.0)), maxf(0.0, para_mao_b - para_mao_a), k)
			e["serra_b"] = lerpf(float(e.get("serra_b", 0.0)), maxf(0.0, para_mao_a - para_mao_b), k)
	e["cp"] = cp


## D-256: a linha já estava correndo rápido quando as linhas se encostaram?
static func _entrou_correndo(f: Flyer) -> bool:
	return f != null and not f.cut and absf(f.input.haul_speed) > 0.1 and f.line_rate >= INICIATIVA_V


## Largada (D-034): puxou (linha com pressão) e soltou de uma vez no relô —
## a linha corre com força e serra a outra: desgaste em dobro.
## D-259: quanto a linha está frouxa (com barriga) no relô: 0 esticada,
## 1 sem pressão nenhuma, comparando com a força normal dela naquela hora.
## Linha frouxa não aperta a outra: perde o relô.
func _frouxa(f: Flyer) -> float:
	var pr := maxf(f.tension, 0.6 * f.tension_memo)
	return clampf(1.0 - pr / (0.5 * f.tension_media + 0.5), 0.0, 1.0)


## D-259: a largada contra o outro: não vale se ele está dando uma puxada
## forte ou desbicando (aí quem largou fica com menos pressão e perde).
func _largada_contra(f: Flyer, outro: Flyer) -> float:
	if outro.input.haul_speed > LARGADA_PERDE_PUXADA or outro.tenteio_age < 0.3:
		return 1.0
	return _largada(f)


func _largada(f: Flyer) -> float:
	# D-162: pressão acima de 8 N ou bem acima da força normal daquela hora
	var pressao := f.tension_memo > LARGADA_PRESSAO or (f.tension_memo > 3.0 and f.tension_memo > 1.6 * f.tension_media)
	if f.kite.lunge > 0.0 or (f.kite.spin_mode == KiteBody.SpinMode.SPIN_GIVE and pressao and f.line_rate > 1.5):
		return 2.0
	return 1.0


## D-178: girando de verdade para embolar uma avoada (mandando linha ou no
## giro do desbique) — um toque de tenteio sozinho não embola.
func _girando_para_embolar(f: Flyer) -> bool:
	return f.kite.spin_mode == KiteBody.SpinMode.SPIN_GIVE or f.kite.spin_mode == KiteBody.SpinMode.SPIN_KICK


## Girando a pipa para embolar: mandando linha ou tenteando.
func _girando(f: Flyer) -> bool:
	return f.kite.spin_mode == KiteBody.SpinMode.SPIN_GIVE or f.kite.spin_mode == KiteBody.SpinMode.SPIN_KICK or f.tenteio_age < 0.4


## A avoada já tem um embolo neste pedaço (linha solta ou rabiola)?
func _tem_link(av: Flyer, chain: ParticleChain) -> bool:
	for l in links:
		if l["avoada"] == av and l["chain"] == chain:
			return true
	return false



# ---------------- D-304: o aparo sem cola ----------------
## Par de contato entre a linha (ou rabiola) de uma avoada e a linha (ou
## rabiola) de quem está voando: tem atrito.
func _par_de_aparo(fa: Flyer, ca: ParticleChain, fb: Flyer, cb: ParticleChain) -> bool:
	if fa == null or fb == null or fa == fb or not fa.cut or fa.lost or fb.cut:
		return false
	return (ca == fa.trailing_line or ca == fa.tail) and (cb == fb.line or cb == fb.tail)


## Encostou: o enganche apoiado acompanha o ponto onde as linhas se tocam
## (escorrega junto) e lembra quando encostou.
func _contato_do_aparo(ia: int, i: int, ib: int, j: int) -> void:
	for ordem in 2:
		var av_idx := ia if ordem == 0 else ib
		var ct_idx := ib if ordem == 0 else ia
		var av: Flyer = _owners[av_idx]
		var ct: Flyer = _owners[ct_idx]
		if av == null or ct == null or av.caught_by != ct:
			continue
		var chain: ParticleChain = _chains[av_idx]
		var cchain: ParticleChain = _chains[ct_idx]
		var av_seg := i if ordem == 0 else j
		var ct_seg := j if ordem == 0 else i
		for l in links:
			if l["avoada"] != av or l["chain"] != chain or l["cchain"] != cchain or not bool(l.get("fisico", false)) or bool(l["captured"]):
				continue
			l["contato"] = _clock


## A cada subpasso: conta as voltas que a linha dela deu em volta da sua
## (o ângulo dela em volta da sua linha, somado), solta a apoiada que saiu de
## cima, e deixa a enrolada escorregar quando ela puxa mais do que as voltas
## seguram.
func _voltas_e_deslize(_h: float) -> void:
	for l in links.duplicate():
		if not bool(l.get("fisico", false)) or bool(l["captured"]):
			continue
		var av: Flyer = l["avoada"]
		var ct: Flyer = l["catcher"]
		var chain: ParticleChain = l["chain"]
		var cchain: ParticleChain = l["cchain"]
		if ct.cut or chain.size() < 2 or cchain.size() < 2:
			continue
		var loc := cchain.locate_material(float(l["m"]))
		var seg := int(loc.x)
		var p := cchain.pos[seg].lerp(cchain.pos[seg + 1], loc.y)
		var tc := cchain.pos[seg + 1] - cchain.pos[seg]
		if tc.length_squared() < 1e-10:
			continue
		tc = tc.normalized()
		var idx := clampi(int(l["idx"]), 0, chain.size() - 1)
		# a linha dela girando inteira em volta da sua (os dois lados do
		# cruzamento juntos) é volta; um lado só balançando conta metade
		var e1 := tc.cross(Vector3.UP)
		if e1.length_squared() < 1e-6:
			e1 = tc.cross(Vector3.RIGHT)
		e1 = e1.normalized()
		var e2 := tc.cross(e1)
		var angs: Array = l.get("angs", [INF, INF])
		var soma := 0.0
		for lado in 2:
			var viz := idx + (1 if lado == 0 else -1)
			if viz < 0 or viz >= chain.size():
				angs[lado] = INF
				continue
			var v := chain.pos[viz] - p
			var vp := v - tc * v.dot(tc)
			if vp.length_squared() < 0.0025:   # 5 cm do eixo: perto dele o ângulo não vale
				angs[lado] = INF
				continue
			var ang := atan2(vp.dot(e2), vp.dot(e1))
			var ant := float(angs[lado])
			if is_finite(ant):
				var dang := wrapf(ang - ant, -PI, PI)
				if absf(dang) < 2.0:
					soma += dang
			angs[lado] = ang
		l["angs"] = angs
		l["voltas"] = clampf(float(l.get("voltas", 0.0)) + soma * 0.5 / TAU, -VOLTAS_MAX, VOLTAS_MAX)
		var voltas := absf(float(l.get("voltas", 0.0)))
		l["forca"] = 1.0 + maxf(voltas - VOLTA_ANEL, 0.0)
		if voltas < VOLTA_SOLTA:
			l["puxa"] = 0.0
			l["aperto"] = 0.0
			if true:
				# desenrolou (girou para o outro lado): saiu de cima da sua linha
				links.erase(l)
				var ainda := false
				for l2 in links:
					if l2["avoada"] == av:
						ainda = true
				if not ainda:
					av.caught_by = null
				ct.holding = maxi(0, ct.holding - 1)
				events.append({"type": "escapou", "flyer": av.id, "catcher": ct.id})
			continue
		# escorrega ao longo da sua linha quando ela puxa de lado mais do que o
		# atrito segura; cada volta a mais segura muito mais (e^(μθ), como corda
		# enrolada num poste). Meia volta: escorrega até a sua pipa se ela puxar
		# para lá; duas voltas: não escorrega mais.
		var puxa := float(l.get("puxa", 0.0))
		var aperto := float(l.get("aperto", 0.0))
		l["puxa"] = 0.0
		l["aperto"] = 0.0
		var segura := ATRITO_APARO * exp(CAPSTAN * TAU * maxf(voltas - VOLTA_ANEL, 0.0)) * aperto
		if absf(puxa) > segura:
			l["m"] = clampf(float(l["m"]) + signf(puxa) * minf(absf(puxa) - segura, 0.05), 0.15, maxf(cchain.rest_total() - 0.05, 0.2))


## Voltas da avoada na sua linha (para o desenho): lista de [ponto, eixo, voltas, linha da avoada].
func voltas_desenho(ct: Flyer) -> Array:
	var out: Array = []
	for l in links:
		if l["catcher"] != ct or not bool(l.get("fisico", false)) or bool(l["captured"]):
			continue
		var cchain: ParticleChain = l["cchain"]
		var loc := cchain.locate_material(float(l["m"]))
		var seg := int(loc.x)
		var p := cchain.pos[seg].lerp(cchain.pos[seg + 1], loc.y)
		var eixo := (cchain.pos[seg + 1] - cchain.pos[seg]).normalized()
		out.append([p, eixo, absf(float(l.get("voltas", 0.0))), l["avoada"]])
	return out
