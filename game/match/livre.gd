extends Node3D
## Modo livre na laje (tela principal, celular deitado).
##
## Sem botões de comando: os gestos são os do pipeiro.
##   • Deslizar o dedo para BAIXO: puxa linha com a mão ("abraçar"); rápido = puxada forte.
##   • Deslizar para CIMA: dá linha (até 4 m/s); a pipa descarrega e gira num
##     ritmo constante, mostrando o bico para todos os lados.
##   • TOQUE rápido: tenteio — o bico dá um pulo de uns 25°, cada toque para um
##     lado; parando, o vento traz o bico de volta para cima. Puxe (deslize
##     para baixo) quando o bico apontar para onde quer ir (D-035).
##   • LARGADA: com a linha laçada, puxe (pressão) e logo deslize para cima de
##     uma vez: a linha corre e serra a do rival com o dobro de força.
## No PC: W/↓ puxa, S/↑ dá linha, Espaço desbica, arrastar com o mouse também vale.
## A física é a mesma do laboratório: os gestos viram comandos do PilotInput.

const BuildInfo := preload("res://game/main/build_info.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
const Graficos := preload("res://game/world/graficos.gd")
const Bairro := preload("res://game/world/bairro.gd")
const Boneco := preload("res://game/world/boneco.gd")
const Pessoa := preload("res://game/world/pessoa.gd")
const Trafego := preload("res://game/vida/trafego.gd")
const Cachorro := preload("res://game/vida/cachorro.gd")
const Natureza := preload("res://game/vida/natureza.gd")
const FundoVivo := preload("res://game/vida/fundo_vivo.gd")   ## D-267
const Folhas := preload("res://game/vida/folhas.gd")
const CicloDia := preload("res://game/world/ciclo_dia.gd")   ## D-235
const Veiculo := preload("res://game/vida/veiculo.gd")
const Sons := preload("res://game/audio/sons.gd")
const Musica := preload("res://game/audio/musica.gd")
const TelaCarregamento := preload("res://game/ui/tela_carregamento.gd")
const Camisas := preload("res://game/world/camisas.gd")
const TexturasLeve := preload("res://game/world/texturas.gd")
const Joystick := preload("res://game/ui/joystick.gd")
const PELES := [Color(0.55, 0.36, 0.24), Color(0.85, 0.64, 0.48), Color(0.4, 0.26, 0.18), Color(0.72, 0.5, 0.35)]
const BERMUDAS := [Color(0.15, 0.25, 0.55), Color(0.2, 0.2, 0.22), Color(0.5, 0.42, 0.3), Color(0.1, 0.45, 0.25)]
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const LinesView := preload("res://game/views/lines_view.gd")
const MaosView := preload("res://game/views/maos_view.gd")
const Carretilha3D := preload("res://game/views/carretilha_3d.gd")
const BracosView := preload("res://game/views/bracos_view.gd")
const Visual := preload("res://game/ui/visual.gd")
const ComboCortes := preload("res://game/ui/combo_cortes.gd")   # D-345
var _combo: Control
const BotaoRedondo := preload("res://game/ui/botao_redondo.gd")
const BotaoCapsula := preload("res://game/ui/botao_capsula.gd")
const Logo := preload("res://game/ui/logo.gd")
const Diagnostico := preload("res://game/ui/diagnostico.gd")   ## D-233
const LobbyNovo := preload("res://game/ui/lobby.gd")   ## D-250
const Telas := preload("res://game/ui/telas.gd")   ## D-264: Configurações, Pausa e escolha no estilo do lobby
const Vitrine := preload("res://game/ui/vitrine.gd")   ## D-273: loja e mochila

## Ajustes finos (também na tela, no botão "Ajustes"):
## velocidade do giro mandando linha (graus/s) e força da puxada (m/s de linha
## que a mão recolhe no toque e no máximo ao deslizar para baixo).
@export var velocidade_giro_mandando_linha := 360.0
@export var forca_puxada := 6.0

const BOTS := 9   ## D-124: começa com 9 rivais (5 de antes + 4); de 1 a 19 pelos botões
const ARQUIVO_ESTATISTICAS := "user://estatisticas.json"
const LINHA_POR_TELA := 2.5     ## m de linha por altura de tela deslizada
const DESCARREGAR := 2.5        ## m/s de linha saindo com a tecla S/↑
const TOQUE_RECOLHE := 0.4      ## s: no desbico, a mão recolhe a folga até a linha esticar
const TOQUE_VELOCIDADE := 4.0   ## m/s dessa recolhida (abaixo do que decepa)
const TOQUE_TENSAO := 2.5       ## N: linha esticada de novo
const EMBALO := 0.35            ## s que a carretilha leva para parar depois de mandar linha
const DAR_LINHA_MAX := 4.0      ## m/s: o mais rápido que se dá linha (segurando e deslizando para cima)
const PUXOU_PX := 6.0           ## px para baixo que transformam o dedo em dedo de puxar
const TOQUE_MAX_S := 0.35    ## D-080: toque um pouco mais demorado ainda vale (era 0,25 s)
const TOQUE_MAX_PX := 32.0   ## D-080: o dedo pode escorregar um pouco no toque rápido (era 18)
const CORES := [Color(0.97, 0.97, 0.97), Color(1.0, 0.82, 0.25), Color(0.45, 0.85, 1.0),
	Color(0.6, 1.0, 0.5), Color(1.0, 0.55, 0.8), Color(0.85, 0.7, 1.0), Color(1.0, 0.6, 0.3), Color(0.7, 0.7, 0.7)]

var modo: FreeMode
## D-181: dinheiro, lojinha e missões
var economia := Economia.new()
var missoes := Missoes.new()
var _som_plim: AudioStreamPlayer
var _som_moeda: AudioStreamPlayer
var _dinheiro: Button
var _painel_missoes: PanelContainer
var _lista_missoes: VBoxContainer
var _botao_loja: Button
var _painel_loja: PanelContainer
var _botao_recarregar: Button   ## D-274
var _eu_contado: Object = null   ## D-274: o voo (Flyer) cujo corte já descontou a linha
var _loja_do_balcao := false   ## D-273: aberta no balcão (fecha ao sair de perto)
var _bonus_do_dia := 0      ## D-273: Kcoins do bônus do dia (o lobby avisa)
var _dia_t := 0.0
var _kc_alto_acc := 0.0
var _vitrine_loja: Control   ## D-273
var _painel_mochila: PanelContainer   ## D-273: a mochila na partida
var _vitrine_mochila: Control
var _vendedor: Node3D
var _no_alto_contou := false
var _tempo_alto_acc := 0.0

var _semente := 1
var _semente_dada := false
var _busca_arg := false
var _sentar_arg := false
var _pipa_arg := -1
var _automatico := false
var _celular_arg := false   ## D-164: --celular simula as configurações do celular (para medir)
var _primeira_pessoa := true
var _camera: Camera3D
var _maos: Node3D               # D-089: as duas mãos em primeira pessoa
var _vitrine_maos := false
var _vitrine_no := false
var _placar_painel: PanelContainer   # D-094: placar completo (abre tocando no placar compacto)
var _botao_placar: Button
var _painel_pausa: PanelContainer
var _botao_alto: Button
var _banner_ini := 0.0
var _largada_arg := false
var _guardar_arg := 0       ## D-106: captura: 1 põe uma aparada na linha, 2 recolhe, 3 feito
var _estilo_av_arg := -1    ## D-145: captura: modelo da aparada (índice em ESTILOS)
var _linhas: MeshInstance3D
var _vistas := {}               # Flyer -> KiteView
var _estilo_de := {}            # Flyer -> estilo (desenho e fitinhas)
var _quadros_medidos := 0
## D-118: andar pelo mapa
var _andador: Andador = null
var _joy: Control = null
var _andar_arg := Vector2.ZERO   ## captura: direção fixa do joystick (--andar)
var _boneco_antigo := false   ## D-099: --boneco-antigo volta ao boneco feito por código
var _maos_xr_arg := false     ## D-117: --maos-xr usa as mãos antigas (XR Tools) em primeira pessoa
var _corpos: Array = []         # boneco de cada participante

# gestos
var _dedos := {}                # índice -> {"ini": Vector2, "t0": float, "ult": Vector2}
var _dy_quadro := 0.0           # pixels deslizados neste quadro (+ = para baixo)
var _velocidade_mao := 0.0      # m/s (+ = puxando)
var _puxada := Vector3.ZERO     # D-104: (média do dedo, puxada alisada, tempo sem puxar)
var _giro_carretilha := 0.0
var _embalo := 0.0              # m/s de linha ainda saindo pelo embalo da carretilha
var _toque_ate := -1.0          # até quando a mão recolhe a folga do desbico
var _ultimo_lado := 1.0         # lado do último tenteio
var _ultimo_toque := -99.0      # instante do último toque (s)
var _ultimo_duplo := false      # o último toque fechou um toque duplo
var _duplo_t := -99.0           # instante do último toque duplo (s)
var _puxao_ate := -1.0          # até quando o puxão também recolhe linha pela mão
var _puxoes := 0
var _camera_fixa := Transform3D()   ## D-256: captura com a câmera parada (--camera-fixa)
var _camera_fixa_ligada := false
var _olhar_yaw := 0.0     ## D-077: graus, para onde a câmera olha com a pipa na mão
var _olhar_pitch := 18.0  ## graus acima do horizonte                # D-070: quantos puxões (segurar a tela) o jogador deu
var _dir_volta := 0.0           # sentido em que os toques duplos estão virando
var _sentido_antes := 1.0       # lado do bico antes do último toque simples
var _penultimo_toque := -99.0   # instante do toque antes do último (s)
const BICO_DE_LADO_DEG := 20.0  ## o duplo só vira a pipa com o bico já para o lado (D-059)
var _sentido := -1.0            # sentido do giro do último tenteio (+1/-1)
## Tenteio (D-049, D-050): cada toque balança o bico ~30° para um lado e o
## próximo para o outro, em volta da direção em que a pipa estava (tocar não
## faz rodar). Toque DUPLO (dois toques bem juntos): a direção anda 30° para
## o lado do toque — de 30 em 30 o bico vai para o lado, para baixo, ou dá a
## volta (12 duplos = 360°).
const PUXAO_LINHA_S := 0.25      ## s em que o puxão recolhe linha no máximo da mão (~1,5 m)
const PUXAO_SEGURAR_S := 1.0     ## D-070: segurar o dedo parado 1 s = puxão (tranco forte)
const TOQUE_DUPLO_S := 0.28     ## s: o mais separado que os dois toques do duplo podem estar (D-073, D-076)
const RITMO_DUPLO := 2.0        ## o intervalo antes do par tem que ser 2× maior (D-076: tentear num ritmo irregular não vira duplo)      ## s entre os dois toques do toque duplo
const VOLTA_SEGUE_S := 1.5      ## s: outro duplo logo depois continua virando para o mesmo lado (D-052)
@export var graus_por_toque := 45.0   ## quanto cada toque duplo vira a direção (D-074: medido no vídeo)
@export var balanco_tenteio := 30.0   ## quanto o bico balança para cada lado no tenteio (D-074)

# interface
var _placar: Label
var _aviso: Label
var _aviso_ate := 0.0
var _info: Label
var _dica: Label
var _sobreposicao: Control
var _painel_ajustes: PanelContainer
var _banner: Label
var _banner_ate := 0.0
var _tremor := 0.0              # força do tremor da câmera (decai)
var _lenta_ate := 0.0           # até quando (tempo real) fica em câmera lenta
var _painel_mao: PanelContainer     # escolher pipa e linha e colocar no alto (D-037)
# Página inicial (D-063): mapa, hora do dia e JOGAR, com a cidade ao vivo atrás.
var _lobby: Control
var _no_lobby := false
var _mapa := "bairro"
var _hora := "ciclo"   ## D-235: "ciclo" = dia e noite passando sozinhos (padrão)
var _cenario: Node3D
var _botao_mapa: Button
var _botao_hora: Button
var _botao_graficos: Button
## D-066: qualidade dos gráficos (ULTRA por padrão).
const GRAFICOS := ["ultra", "classico", "alto", "leve"]
## D-169: "ultra" = Ultra eficiente (no celular, 30 FPS travados: a física
## continua com 60 passos por segundo); "classico" = o Ultra de antes (60 FPS)
const NOMES_GRAFICOS := {"ultra": "ULTRA eficiente", "classico": "Clássico (Ultra a 60 FPS)", "alto": "Alto", "leve": "Leve (celular fraco)"}
var _graficos := "ultra"
## D-248: limite de FPS escolhido nas Configurações (0 = sem limite). No
## iPhone o Safari desenha no máximo 60 por segundo.
const LIMITES_FPS := [30, 60, 120, 144, 0]
var _limite_fps := 60
var _titulo_pipa: Control
const ARQUIVO_PREFERENCIAS := "user://preferencias.json"
var _mapa_arg := ""
var _hora_arg := ""
var _ciclo_veloz := 1.0
var _sem_hud := false
var _inicio_arg := false
var _escolha_arg := false
var _cantos: Control
var _inicio_jogo := 0.0
var _rotulo_mao: Label
var _estatisticas := {"cortes": 0, "aparadas": 0, "perdidas": 0, "melhor_sequencia": 0}


var _sons: Node   ## D-145: sons do jogo
var _musica: Node   ## D-222: músicas do lobby
var _botao_musica: Button
var _botao_musica_partida: Button   ## D-261
var _meu_time := 0   ## D-224: camisa de time do seu pipeiro (Camisas.TIMES; 0 = Brasil)
var _botao_time: Button
## D-226: o visual do seu pipeiro (Pessoa.BONES / CORDOES / TONS)
var _meu_bone := 1
## D-295: o Lucas pediu sem boné e sem cordão (no seu pipeiro e nos bots)
const SEM_BONE_E_CORDAO := true
var _meu_cordao := 0
var _minha_pele := 2
var _botao_bone: Button
var _botao_cordao: Button
var _botao_pele: Button


func _ready() -> void:
	_sons = Sons.new()
	_sons.name = "Sons"
	add_child(_sons)
	get_tree().node_added.connect(_botao_com_som)
	for arg in OS.get_cmdline_user_args():
		if arg == "--auto":
			_automatico = true
		elif arg == "--sem-hud":
			_sem_hud = true   # D-222: capturas para a tela de carregamento
		elif arg == "--terceira":
			_primeira_pessoa = false
		elif arg.begins_with("--semente="):
			_semente = arg.trim_prefix("--semente=").to_int()
			_semente_dada = true
		elif arg.begins_with("--mapa="):
			_mapa_arg = arg.trim_prefix("--mapa=")
		elif arg.begins_with("--hora="):
			_hora_arg = arg.trim_prefix("--hora=")
		elif arg.begins_with("--ciclo-veloz="):
			_ciclo_veloz = float(arg.trim_prefix("--ciclo-veloz="))   # D-235: captura do dia e noite acelerado
		elif arg == "--inicio":
			_inicio_arg = true
		elif arg == "--escolha":
			_escolha_arg = true
		elif arg == "--maos-xr":
			_maos_xr_arg = true
		elif arg == "--boneco-antigo":
			_boneco_antigo = true
		elif arg == "--largada":
			_largada_arg = true    # D-089: captura da largada pelos olhos
		elif arg == "--busca":
			_largada_arg = true
			_busca_arg = true   # D-149: captura buscando a pipa no chão da laje
		elif arg.begins_with("--andar="):
			var pp := arg.substr(8).split(",")
			_andar_arg = Vector2(float(pp[0]), float(pp[1]))   # D-118: captura andando
		elif arg.begins_with("--dirigir="):
			_dirigir_arg = arg.substr(10)   # D-127: captura dirigindo
		elif arg == "--escolha-linha":
			_escolha_linha_arg = true
		elif arg.begins_with("--pipa="):
			_pipa_arg = arg.trim_prefix("--pipa=").to_int()   # D-151: captura com um desenho de pipa
		elif arg == "--celular":
			_celular_arg = true   # D-164: medir aqui com as configurações do celular
		elif arg == "--sentar":
			_sentar_arg = true   # D-150: captura sentado na cadeira da laje
		elif arg.begins_with("--olhar="):
			var oo := arg.trim_prefix("--olhar=").split(",")
			_olhar_yaw = float(oo[0])   # D-149: captura olhando para um lado (casas)
			_olhar_pitch = float(oo[1])
		elif arg.begins_with("--camera-fixa="):
			# D-256: captura com a câmera parada num ponto (x,y,z,giro,inclinação)
			var cf := arg.trim_prefix("--camera-fixa=").split(",")
			if cf.size() >= 5:
				_camera_fixa = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(cf[4])), deg_to_rad(float(cf[3])), 0.0)), Vector3(float(cf[0]), float(cf[1]), float(cf[2])))
				_camera_fixa_ligada = true
		elif arg == "--pes":
			_olhar_pitch = -55.0   # D-121: captura olhando os pés
		elif arg.begins_with("--estilo-aparada="):
			_estilo_av_arg = arg.trim_prefix("--estilo-aparada=").to_int()
		elif arg == "--guardar":
			_guardar_arg = 1       # D-106: captura da animação de guardar
		elif arg == "--vitrine-no":
			_vitrine_maos = true
			_vitrine_no = true   # D-220: captura do nó na linha da avoada
		elif arg == "--vitrine-maos":
			_vitrine_maos = true   # D-089: captura das mãos em cada movimento
	if not _semente_dada and not _automatico:
		# D-149: cada partida é diferente (antes a semente era sempre 1: o mesmo
		# bot, com a mesma pipa, vinha atrás de você toda vez). As capturas e os
		# testes continuam com a semente fixa.
		_semente = randi_range(2, 999999)
	ThemeDB.fallback_font = Visual.fonte(600)   # D-094: Baloo 2 em toda a interface
	if _largada_arg or _andar_arg != Vector2.ZERO or _dirigir_arg != "" or _escolha_linha_arg:
		_automatico = false   # a captura passa --auto; a largada é sua, pelos olhos
	_conferir_versao_nova()
	# D-137: no celular começa com 6 rivais (a física de cada pipa pesa); dá
	# para pôr mais no botão de bots
	var no_celular := OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile")
	modo = FreeMode.new(BOTS if not no_celular else 6, _semente, _automatico, not _automatico and not _semente_dada)
	modo.trocar_rabiola_bots(FreeMode.RABIOLA_MIN)   # D-199: bots com rabiola de pelo menos 10 m (D-211: o catálogo tem 10 ou 15)
	if _pipa_arg >= 0 and _pipa_arg < Estilos.ESTILOS.size():
		modo.you_style = _pipa_arg   # D-151
	# D-082: no jogo, 2 subpassos por passo (era 4): a física custava quase um
	# segundo de processador por segundo de jogo e o celular travava
	# D-086: 60 passos × 3 subpassos (1/180 s) + 4 passadas extras na linha e
	# vento/pares por passo: linha como na física de referência (sem barriga
	# nem "V") e mais barato que a de 0.30.3 (medido em test_barriga.gd)
	modo.vento_do_jogo()   # D-247: 11 a 12 m/s, como no Manda Busca; avoada mais lenta
	modo.world.substeps = 3
	modo.world.leve = true
	ParticleChain.turbulencia_rabiola = TURBULENCIA_RABIOLA   # D-310: os redemoinhos balançam as rabiolas
	# D-142: cada pipa num núcleo do processador (no navegador não há núcleos extras)
	modo.world.paralelo = not OS.has_feature("web") and OS.get_processor_count() > 2
	modo.world.medir = true   # D-086: detalhe do tempo no canto da tela
	modo.rabiola_bots = 16    # D-083: rabiola dos bots com menos pontos (são vistos de longe); D-319: 16 para os 30 m
	modo.segmento_bots = 2.5  # D-143: linha dos bots com metade dos pontos (física de cada rival pela metade)
	modo.passadas_bots = 1   # D-143: rivais com 1 passada extra (a sua continua com 4)
	modo.passadas_extras = 5  # D-245: com a linha resolvida inteira (Flyer.passadas_diretas), 5 bastam também no computador (era 10): barriga 1,5% e menos conta; D-206: no celular 5 (a linha mais leve estica com menos passadas; era 7); D-157: no celular um pouco menos (FPS); D-086: linha firme como na referência (sem barriga nem "V"); D-155: a sua mais esticada, mais perto da física de referência (era 4)
	for p in modo.players:
		if p["flyer"] != null:
			(p["flyer"] as Flyer).extra_sweeps = modo.passadas_extras if int(p["flyer"].tag) == 0 else 4
	if not _automatico:
		modo.bots_para_a_mao()   # D-079: os bots também colocam a pipa no alto
	_carregar_estatisticas()
	_aplicar_giro()
	_musica = Musica.new()
	_musica.name = "Musica"
	add_child(_musica)
	_carregar_preferencias()
	_texto_musica()
	_preparar_imagem_carga()
	_iniciar_economia()
	if Bairro.MAPAS.has(_mapa_arg):
		_mapa = _mapa_arg
	if Ambiente.HORAS.has(_hora_arg) or _hora_arg == "ciclo":
		_hora = _hora_arg
	_no_lobby = (not _automatico or _inicio_arg) and not _largada_arg and _andar_arg == Vector2.ZERO and _dirigir_arg == "" and not _escolha_linha_arg
	_musica.tocando_no_lobby = _no_lobby
	_aplicar_graficos()
	_montar_cenario()
	Pessoa.preparar_anime()   # D-288: todos os bonecos anime feitos agora (sem tranco depois)
	for i in modo.players.size():
		_criar_corpo(i)
	_linhas = LinesView.new()
	_linhas.name = "Linhas"
	add_child(_linhas)
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.near = 0.05
	_camera.far = 2000.0
	_camera.current = true
	add_child(_camera)
	# D-089: mãos em primeira pessoa, presas à câmera
	# D-116: os braços do próprio pipeiro (Rocketbox); sem o modelo, as mãos XR
	# D-116/D-117: braços do próprio pipeiro (alinhados pela mão XR medida);
	# --maos-xr volta às mãos antigas
	_maos = BracosView.new() if Pessoa.disponivel() and not _maos_xr_arg and not _boneco_antigo else MaosView.new()
	_maos.name = "Maos"
	if _maos.get("arquivo") != null:
		_maos.set("arquivo", Pessoa.arquivo_do_boneco(_meu_boneco))   # D-277
	_camera.add_child(_maos)
	_maos.call("preparar", 0.45)
	_tom_nos_bracos()
	if not _automatico:
		modo.put_you_on_hand()
	_criar_interface()
	_posicionar_camera(true)
	if _escolha_arg:
		_abrir_pipas()   # captura da tela de escolha
	if _escolha_linha_arg:
		_abrir_pipas()
		_escolheu_pipa(modo.you_style)   # captura da escolha da linha (carretilhas)
	if _dirigir_arg != "":
		call_deferred("_capturar_dirigindo")


## Céu, chão, casas e enfeites do mapa e da hora escolhidos (D-063).
func _montar_cenario() -> void:
	if _cenario != null:
		# D-163: solta o mapa antigo ANTES de montar o novo (com queue_free os
		# dois ficavam na memória juntos: pico de ~230 MB, o Safari recarregava)
		remove_child(_cenario)
		_trafego = null
		_natureza = null
		_folhas = null
		_no_veiculo = null
		_cenario.free()
		_cenario = null
	_cenario = Node3D.new()
	_cenario.name = "Cenario"
	add_child(_cenario)
	move_child(_cenario, 0)
	var hora_ini := _hora if _hora != "ciclo" else "manha"
	Ambiente.criar(_cenario, hora_ini, _mapa)
	Bairro._mat_morros = null
	Bairro.criar(_cenario, Bairro.LAJES.size(), 7, _mapa)   # D-124: todas as lajes (bots entram e saem)
	# D-268: graminha não fura a calçada nem nasce encostada nas casas
	var gv := _cenario.find_child("GramaViva", true, false)
	if gv != null and gv.has_method("mascara"):
		gv.call("mascara", Bairro.obstaculos.caixas)
	var we := _cenario.find_children("*", "WorldEnvironment", true, false)
	if not we.is_empty() and (we[0] as WorldEnvironment).environment != null:
		Bairro.ar_dos_morros((we[0] as WorldEnvironment).environment.fog_light_color)   # D-226
	modo.world.obstacles = Bairro.obstaculos   # D-079: a linha e a pipa não atravessam
	modo.world.terreno = Bairro.terreno        # D-152: no morro o chão é a encosta (nos outros, null = reto)
	modo.bots_no_chao = true   # D-196: um em cada três bots solta do chão e anda por aí
	modo.eventos_ligados = true   # D-329: o Dono do Bairro e as pipas raras
	modo.protecao_subida = PROTECAO_SUBIDA   # D-347: recém-subida não é cortada
	modo.distancia_minima = DISTANCIA_MINIMA # D-347: não sobe colada em outro pipeiro
	modo.realinhar_lajes()
	# D-127/D-128: rua viva (trânsito, pedestres, cachorros) e natureza
	_no_veiculo = null
	_trafego = Trafego.new()
	_trafego.name = "Trafego"
	_cenario.add_child(_trafego)
	# D-133: no celular, menos gente e carro (o celular esquentava)
	var vida := _nivel() if not _celular else ("medio" if _nivel() == "ultra" else "leve")
	_trafego.call("montar", vida, Bairro.solidos)
	# D-179: um cachorro na sua laje (dá para fazer carinho)
	var base_c: Vector3 = modo.players[0]["base"]
	var cao_laje: Node3D = Cachorro.new()
	cao_laje.name = "CachorroDaLaje"
	_trafego.add_child(cao_laje)
	cao_laje.call("construir", (_semente + 1) % 5, 0.9)
	cao_laje.set("casa", base_c + Vector3(1.2, 0.0, 0.8))
	cao_laje.set("piso", base_c.y)
	cao_laje.position = base_c + Vector3(1.2, 0.0, 0.8)
	(_trafego.get("caes") as Array).append({"c": cao_laje})
	# D-181: o vendedor da lojinha (no Campo)
	# D-269: o vendedor atrás do balcão da Loja de Pipa (Bairro, Campo e Praia)
	if not Bairro.loja_vendedor.is_empty() and _trafego.has_method("_pessoa"):
		var mods: Dictionary = _trafego.call("_modelos_disponiveis")
		if not (mods["homens"] as Array).is_empty():
			_vendedor = _trafego.call("_pessoa", String(mods["homens"][0]))
			_vendedor.name = "Vendedor"
			_vendedor.position = Bairro.loja_vendedor[0]
			_vendedor.look_at(Vector3(Bairro.loja_vendedor[1].x, _vendedor.position.y, Bairro.loja_vendedor[1].z), Vector3.UP)
			_vendedor.set("conversando", 1.0)
	if _celular:
		# D-165: no celular os carros não fazem sombra (cada peça era desenhada
		# de novo para a sombra do sol)
		for no in _trafego.find_children("*", "GeometryInstance3D", true, false):
			if not (no.get_parent() is Skeleton3D):
				(no as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# D-227: carro e pedestre a mais de 90 m (do tamanho de um grão na
			# tela do celular) não são desenhados
			if (no as GeometryInstance3D).visibility_range_end <= 0.0:
				# D-233: 90 → 70 m (eram ~70 desenhos por quadro do trânsito)
				(no as GeometryInstance3D).visibility_range_end = 70.0
				(no as GeometryInstance3D).visibility_range_end_margin = 6.0
	_natureza = Natureza.new()
	_natureza.name = "Natureza"
	_cenario.add_child(_natureza)
	_natureza.call("montar", vida)
	# D-267: urubus, bandos, gaivotas e barcos ao fundo (tudo na placa de vídeo)
	var fundo_vivo := FundoVivo.new()
	fundo_vivo.name = "FundoVivo"
	_cenario.add_child(fundo_vivo)
	fundo_vivo.montar(vida, _mapa)
	var b_no := _cenario.get_node_or_null("Bairro")
	if b_no != null:
		_otimizar_desenho(b_no)
	_folhas = Folhas.new()
	_folhas.name = "Folhas"
	_folhas.set("mundo", Bairro.solidos)
	_cenario.add_child(_folhas)
	# D-135: à noite os postes acendem (luz de verdade só no computador)
	if _hora == "noite" or _hora == "ciclo":
		Bairro.luzes_da_noite(_cenario, Vector3.ZERO, 0 if _celular else 10)
	# D-235: dia e noite passando sozinhos (as luzes da rua já existem, apagadas)
	_ciclo = null
	if _hora == "ciclo":
		Bairro.acender_noite(_cenario, hora_ini == "noite")
		_ciclo = CicloDia.new()
		_ciclo.name = "CicloDia"
		_cenario.add_child(_ciclo)
		var we_c := _cenario.find_children("*", "WorldEnvironment", true, false)
		var sol_c := _cenario.find_children("*", "DirectionalLight3D", true, false)
		if not we_c.is_empty() and not sol_c.is_empty():
			_ciclo.call("comecar", we_c[0], sol_c[0], _cenario, hora_ini)
			_ciclo.set("velocidade", _ciclo_veloz)


## D-150: pedaços soltos caindo (linha cortada, rabiola fatiada) e as
## rabiolas aparadas de enfeite na sua linha.
func _desenhar_soltos() -> void:
	var tempo := Time.get_ticks_msec() / 1000.0
	var cam := _camera.global_position
	var rabs: Dictionary = modo.get("rabiolas_soltas") if modo.get("rabiolas_soltas") != null else {}
	for ch in modo.world.loose_chains:
		var c: ParticleChain = ch
		if c.size() < 2 or c.pos[c.size() / 2].distance_squared_to(cam) > 22500.0:
			continue
		if rabs.has(c):
			var est: Dictionary = Estilos.ESTILOS[clampi(int(rabs[c]), 0, Estilos.ESTILOS.size() - 1)]
			_linhas.call("desenhar_cadeia", c.pos, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 3)
			_linhas.call("desenhar_fitinhas", c.pos, est["fitas"], tempo)
		else:
			# D-328: com a cor da linha de quem era (antes sempre branca)
			_linhas.call("desenhar_cadeia", _linha_visual(c.pos), c.marca if c.marca is Color else Color(0.92, 0.92, 0.9), 0.0012, 1.0, 3)
	var eu := modo.you()
	var enf: Array = modo.get("enfeites") if modo.get("enfeites") != null else []
	if eu == null or eu.cut or eu.line == null or enf.is_empty():
		return
	var vento: Vector3 = modo.world.wind.sample(eu.kite.position, modo.world.time)
	var leva := Vector3(vento.x, 0.0, vento.z) * 0.04
	for e in enf:
		var d: Dictionary = e
		var loc: Vector2 = eu.line.locate_material(float(d["m"]))
		var k := int(loc.x)
		if k < 0 or k >= eu.line.size() - 1:
			continue
		var p0 := eu.line.pos[k].lerp(eu.line.pos[k + 1], loc.y)
		# o pedaço enroscado: umas voltas na linha e o resto pendurado, balançando
		var pts := PackedVector3Array()
		var n := clampi(int(d.get("pedacos", 8)), 4, 12)
		for j in n:
			var s := float(j) / float(n - 1)
			var balanco := Vector3(sin(tempo * 3.0 + j * 0.7), 0.0, cos(tempo * 2.3 + j * 0.5)) * 0.04 * s
			pts.append(p0 + Vector3(0.0, -0.75 * s, 0.0) + leva * s * 2.0 + balanco)
		var est2: Dictionary = Estilos.ESTILOS[clampi(int(d["estilo"]), 0, Estilos.ESTILOS.size() - 1)]
		_linhas.call("desenhar_cadeia", pts, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 2)
		_linhas.call("desenhar_fitinhas", pts, est2["fitas"], tempo)


var _cor_de := {}   ## D-139: Flyer -> cor da linha do dono (a avoada mantém a cor)
var _no_bolinha: MeshInstance3D


## D-139: a sua linha com a avoada: segurando sem nó, a linha é toda da cor da
## avoada; depois do nó, da mão até o nó é a sua linha e do nó até a pipa a da
## avoada, com um nozinho no meio. Retorna false se não é o caso.
## D-355: a linha (tipo) da avoada que você segura pela linha ou amarrou
## (-1 = não é uma).
func _tipo_da_avoada_na_mao(fl: Flyer) -> int:
	var lm: Dictionary = modo.linha_na_mao
	if not lm.is_empty() and lm.get("av") == fl:
		return int(lm.get("tipo", -1))
	var nd: Dictionary = modo.no_da_linha
	if not nd.is_empty() and nd.get("av") == fl:
		return int(nd.get("tipo", -1))
	return -1


func _linha_com_no(fl: Flyer, cor_sua: Color) -> bool:
	var segurando: bool = not (modo.linha_na_mao as Dictionary).is_empty()
	var nd: Dictionary = modo.no_da_linha
	var com_no: bool = not nd.is_empty() and nd.get("av") == fl and not fl.cut
	if _no_bolinha != null:
		_no_bolinha.visible = false
	if not segurando and not com_no:
		return false
	var cor_av: Color = _cor_de.get(fl, Color(0.85, 0.85, 0.85))
	if segurando or _no_t >= 0.0:
		_linhas.call("desenhar_cadeia", _linha_visual(_linha_da_mao(fl.line.pos)), cor_av, 0.0012, 1.0, 4)
		return true
	var m := float(nd["m"])
	if fl.line.rest_total() < m - 0.05:
		# D-221: o nó já está na carretilha: a linha toda é a da avoada
		_linhas.call("desenhar_cadeia", _linha_visual(_linha_da_mao(fl.line.pos)), cor_av, 0.0012, 1.0, 4)
		return true
	var k := 0
	var soma := 0.0
	for i in range(fl.line.rest.size() - 1, -1, -1):
		soma += fl.line.rest[i]
		if soma >= m:
			k = i
			break
	k = clampi(k, 1, fl.line.pos.size() - 2)
	# D-149: a linha inteira sai da mão (antes, logo depois do nó, o pedaço da
	# mão até o nó tinha poucos pontos e não passava pela mão: ficava saindo
	# de baixo da tela). Depois corta no ponto mais perto do nó para pintar.
	var toda := _linha_da_mao(fl.line.pos)
	var p_no: Vector3 = fl.line.pos[k]
	var j := 1
	var melhor := INF
	for q in range(1, toda.size() - 1):
		var dq := toda[q].distance_squared_to(p_no)
		if dq < melhor:
			melhor = dq
			j = q
	var sua := toda.slice(0, j + 1)
	var dela := toda.slice(j)
	var desgaste := clampf(fl.line.max_wear() / fl.line.strength, 0.0, 1.0)
	_linhas.call("desenhar_cadeia", _linha_visual(sua), cor_sua.lerp(Color(1.0, 0.1, 0.05), desgaste), 0.0012, 1.0, 4)
	_linhas.call("desenhar_cadeia", _linha_visual(dela), cor_av, 0.0012, 1.0, 4)
	if _no_bolinha == null:
		_no_bolinha = MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.012
		esf.height = 0.03
		esf.radial_segments = 8
		esf.rings = 4
		_no_bolinha.mesh = esf
		var mt := StandardMaterial3D.new()
		mt.albedo_color = cor_av.lerp(cor_sua, 0.5).darkened(0.3)
		_no_bolinha.material_override = mt
		add_child(_no_bolinha)
	_no_bolinha.position = fl.line.pos[k]
	_no_bolinha.visible = true
	return true


var _escala_base := -1.0
var _trocas_escala := 0
const TROCAS_ESCALA_WEB := 6


## D-139: no celular, a resolução do 3D se ajusta sozinha: caindo de 40 fps,
## desenha com um pouco menos de pontos (quase não se nota); passando de 55,
## volta para a do modo gráfico escolhido. Menos trabalho para a placa de vídeo.
func _resolucao_dinamica(fps_teste := -1.0) -> void:
	if not _celular or (_automatico and fps_teste < 0.0):
		return
	var vp := get_viewport()
	if vp == null:
		return
	if _escala_base < 0.0:
		_escala_base = vp.scaling_3d_scale
	var fps := Engine.get_frames_per_second() if fps_teste < 0.0 else fps_teste
	# D-169: relativo ao limite (com 30 FPS travados, 30 é o normal, não lento)
	var alvo := float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
	if OS.has_feature("web"):
		alvo = minf(alvo, 60.0)   # D-248: o navegador do celular não passa de 60
	# D-251: a imagem só piora se o jogo não segura nem 30 quadros. Antes,
	# com o limite em 60 e o iPhone fazendo ~35 (a conta da física e do
	# navegador, não a placa de vídeo), a sombra saía e o 3D caía para 0,75
	# da tela: a imagem pixelada do print, sem ganhar quadro nenhum.
	alvo = minf(alvo, ALVO_QUALIDADE)
	# D-233: quando o aparelho fica lento por muito tempo (calor: o iPhone
	# reduz a velocidade), primeiro a sombra do sol fica mais curta e depois
	# sai; só então a resolução 3D cai. A sombra longe quase não se vê; a
	# resolução se vê na tela toda. Volta tudo quando o FPS se recupera.
	if fps < alvo * 0.8:
		_lento_s += 0.5
		_folga_s = 0.0
	elif fps > alvo * 0.95:
		_folga_s += 0.5
		_lento_s = 0.0
	if _lento_s >= CALOR_LENTO_S and _degrau_calor < 2:
		_degrau_calor += 1
		_lento_s = 0.0
		_aplicar_degrau_calor()
		return
	if _folga_s >= CALOR_FOLGA_S and _degrau_calor > 0 and vp.scaling_3d_scale >= _escala_base - 0.001:
		_degrau_calor -= 1
		_folga_s = 0.0
		_aplicar_degrau_calor()
		return
	# D-343: cada troca da resolução refaz as imagens do 3D na placa (tranco e
	# memória); no máximo uma troca a cada 6 s (12 chamadas de 0,5 s)
	_escala_espera = maxi(_escala_espera - 1, 0)
	if _escala_espera > 0:
		return
	# D-354: no navegador (iPhone), a página reiniciava sozinha depois de
	# 15–20 min. A memória do jogo fica parada numa partida longa (medido);
	# o que cresce é a da placa de vídeo, e cada troca de resolução deixa as
	# imagens velhas do 3D para o navegador soltar quando quiser. No
	# navegador: no máximo uma troca por minuto e 6 por partida.
	var web := OS.has_feature("web")
	var espera := 120 if web else 12
	if web and _trocas_escala >= TROCAS_ESCALA_WEB:
		return
	if fps < alvo * 0.67 and _degrau_calor >= 2 and vp.scaling_3d_scale > maxf(0.45, _escala_base - 0.25):
		vp.scaling_3d_scale -= 0.1 if web else 0.05
		_escala_espera = espera
		_trocas_escala += 1
	elif fps > alvo * 0.92 and vp.scaling_3d_scale < _escala_base:
		vp.scaling_3d_scale = minf(_escala_base, vp.scaling_3d_scale + (0.1 if web else 0.05))
		_escala_espera = espera
		_trocas_escala += 1


const ALVO_QUALIDADE := 30.0   ## D-251: FPS abaixo do qual (×0,8) a economia começa

## D-233: degraus de economia por calor (0 = normal, 1 = sombra curta, 2 = sem sombra)
var _degrau_calor := 0
var _fis_media := 0.0   ## D-298: física por quadro (média suave, ms)

## D-298: relatório do Lucas (iPhone, Praia): com 9 pipas no ar e 12 avoadas
## a física chegou a 57 ms por quadro (13 FPS). Cada avoada tem pipa e linha
## inteiras na física. Quando a física pesa (média > 12 ms por quadro), o
## limite de avoadas fora da sua mão cai de 5 para 3; volta abaixo de 7 ms.
func _ajustar_avoadas(fisica_ms: float) -> void:
	if modo == null or not ("max_avoadas" in modo):
		return
	_fis_media = lerpf(_fis_media, fisica_ms, 0.35)
	var leve: int = modo.MAX_AVOADAS_LEVE
	var normal: int = modo.MAX_AVOADAS
	if _fis_media > 12.0 and int(modo.max_avoadas) != leve:
		modo.max_avoadas = leve
	elif _fis_media < 7.0 and int(modo.max_avoadas) != normal:
		modo.max_avoadas = normal
var _lento_s := 0.0
var _folga_s := 0.0
var _escala_espera := 0   ## D-343: chamadas até poder mudar a resolução 3D de novo
const CALOR_LENTO_S := 8.0    ## s seguidos abaixo de 80% do limite de FPS para descer um degrau
const CALOR_FOLGA_S := 40.0   ## s seguidos no limite para subir um degrau


func _sol() -> DirectionalLight3D:
	var s := find_children("*", "DirectionalLight3D", true, false)
	return s[0] if not s.is_empty() else null


func _aplicar_degrau_calor() -> void:
	var sol := _sol()
	if sol == null:
		return
	var base: float = sol.get_meta("sombra_base", sol.directional_shadow_max_distance)
	sol.set_meta("sombra_base", base)
	var com_sombra: bool = sol.get_meta("com_sombra", sol.shadow_enabled)
	sol.set_meta("com_sombra", com_sombra)
	# D-343: o 2º degrau não desliga mais a sombra: ligar e desligar a sombra
	# do sol faz o navegador do iPhone montar de novo o desenho de todas as
	# coisas (segundos de tela congelada) e a cada vez guarda mais uma versão
	# na memória da placa (até a página cair e recarregar). Com o FPS do Lucas
	# entre 26 e 34, isso acontecia várias vezes por partida. Agora só a
	# distância da sombra muda (não monta nada de novo): 65% e depois 35%.
	sol.directional_shadow_max_distance = base * ([1.0, 0.65, 0.35][clampi(_degrau_calor, 0, 2)])
	sol.shadow_enabled = com_sombra


## D-140: o pipeiro não atravessa carro, moto nem bicicleta (parados ou no
## trânsito): sai empurrado para fora dos círculos do veículo.
func _nao_atravessa_veiculo() -> void:
	if _trafego == null or not is_instance_valid(_trafego) or _andador == null:
		return
	var p := _andador.pos
	for vv in _trafego.call("todos_veiculos"):
		var v: Node3D = vv
		if not v.visible or v == _no_veiculo:
			continue
		var dv := Vector2(v.global_position.x - p.x, v.global_position.z - p.z)
		if dv.length() > 4.0 or p.y > v.global_position.y + 1.3:
			continue
		var tipo := String(v.get("tipo"))
		var prm: Dictionary = Veiculo.PARAM.get(tipo, {})
		if prm.is_empty():
			continue
		var fr: Vector3 = v.call("frente")
		var r := float(prm["raio"]) + Andador.RAIO + 0.05
		for c in prm["circulos"]:
			var cc := v.global_position + fr * float(c)
			var d := Vector2(p.x - cc.x, p.z - cc.z)
			var l := d.length()
			if l < r:
				var sai := d / l if l > 1e-3 else Vector2(-fr.z, fr.x)
				var alvo := Vector2(cc.x, cc.z) + sai * r
				p.x = alvo.x
				p.z = alvo.y
	if p != _andador.pos:
		_andador.pos = p


# ---------------- D-145: sons ----------------

## Todo botão da interface que aparecer ganha um toque suave (jogar, ajustes,
## voltar e chaves têm o seu); os de segurar (dirigir, pular) não.
func _botao_com_som(n: Node) -> void:
	if not (n is BaseButton) or n.has_meta("som"):
		return
	n.set_meta("som", true)
	(n as BaseButton).pressed.connect(_som_do_botao.bind(n))


func _som_do_botao(b: Node) -> void:
	if _sons == null:
		return
	var nome := String(b.name).to_lower()
	var texto := ""
	if b is Button:
		texto = (b as Button).text.to_lower()
	if nome.begins_with("dirigir") or nome.contains("pular") or texto.contains("pular"):
		return
	if nome == "jogar" or texto.contains("jogar"):
		_sons.call("tocar", "ui_jogar", 0.9)
	elif nome.contains("voltar") or nome.contains("fechar") or texto.contains("voltar") or texto == "x" or texto == "✕":
		_sons.call("tocar", "ui_voltar", 0.8)
	elif b is CheckButton or b is CheckBox or (b as BaseButton).toggle_mode:
		_sons.call("tocar", "ui_alternar", 0.8)
	elif b.get("icone") == "engrenagem" or nome.contains("ajuste") or nome.contains("config"):
		_sons.call("tocar", "ui_abrir", 0.9)
	else:
		_sons.call("tocar", "ui_toque", 0.8)


var _som_passo_m := 0.0
var _som_no_ar := false
var _som_vel_y := 0.0
var _som_vento_liso := -1.0
var _som_rajada_espera := 0.0
var _som_desbica_espera := 0.0
var _som_puxada_espera := 0.0   ## D-197: o próximo "fuip" de puxar
var _som_subida_t := 0.0
var _som_tensao_antes := 0.0
var _som_passaro_t := 3.0
var _som_cortadas := {}
var _som_veiculo_antes: Node3D = null


func _audio(delta: float) -> void:
	if _sons == null or modo == null or _camera == null:
		return
	_sons.volume_geral = NIVEIS_SOM[_nivel_som]
	var cam := _camera.global_position
	var agora := modo.world.time
	var ativo := not _no_lobby and not get_tree().paused
	# vento: mais forte no alto e com a rajada
	# D-196: vento do ambiente bem baixinho e sem crescer com a pipa no alto
	# D-228: o vento de fundo (com rajadas fortes de vez em quando) e o
	# chiado das folhas (um sopro que sobe, some e volta a cada ~3 s: o
	# "som esquisito que se repete" que o Lucas ouvia) saíram a pedido dele
	_sons.call("laco", "vento", "vento_loop", 0.0, 1.0, 2.0, delta)
	_sons.call("laco", "folhas", "folhas_loop", 0.0, 1.0, 2.0, delta)
	if not ativo:
		for k in ["ronco", "ar", "zunido", "puxando", "lata"]:
			_sons.call("laco", k, "pipa_ronco_loop", 0.0, 1.0, 8.0, delta)
		return
	# pássaros cantando de vez em quando, num poleiro ou árvore por perto
	_som_passaro_t -= delta
	if _som_passaro_t <= 0.0:
		_som_passaro_t = randf_range(6.0, 14.0)   # D-228: menos vezes
		var onde := cam + Vector3(randf_range(-18.0, 18.0), randf_range(3.0, 8.0), randf_range(-18.0, 18.0))
		_sons.call("tocar_em", "passaro_%d" % (randi() % 4 + 1), onde, 0.2, randf_range(0.93, 1.08), 45.0)   # D-228: mais baixo (era 0,5)
	# passos (concreto, grama, telha), pulo e queda
	if _andador != null and _no_veiculo == null:
		var h := Vector2(_andador.vel.x, _andador.vel.z).length()
		if _andador.no_chao and h > 0.4:
			_som_passo_m += h * delta
			var passo := 1.05 if h > 3.5 else 0.72
			if _som_passo_m >= passo:
				_som_passo_m = 0.0
				var tipo := "grama"
				var p := _andador.pos
				if p.y > 0.4:
					tipo = "concreto"
					var m := Bairro.solidos
					if m != null:
						for i in m.perto(p.x, p.z, 1.0):
							var sd: Dictionary = m.solidos[i]
							var mn: Vector3 = sd["mn"]
							var mx: Vector3 = sd["mx"]
							if p.x >= mn.x and p.x <= mx.x and p.z >= mn.z and p.z <= mx.z and absf(mx.y - p.y) < 0.6 and int(sd["tipo"]) == MundoSolido.TELHADO:
								tipo = "telha"
				elif Bairro._na_rua(p.x, p.z, 1.0, 1.0):
					tipo = "concreto"
				var n := 3 if tipo == "telha" else 4
				_sons.call("tocar", "passo_%s_%d" % [tipo, randi() % n + 1], (0.22 if h > 3.5 else 0.15), randf_range(0.92, 1.08))   # D-228: passos mais baixos (eram 0,55/0,38)
		if not _andador.no_chao and not _som_no_ar and _andador.vel.y > 2.0:
			_sons.call("tocar", "pulo", 0.3)
		if _andador.no_chao and _som_no_ar and _som_vel_y < -3.0:
			_sons.call("tocar", "aterrissar", clampf(-_som_vel_y / 8.0, 0.2, 0.45))
		_som_no_ar = not _andador.no_chao
		_som_vel_y = _andador.vel.y
	# veículos: motor (carro, moto) ou catraca (bicicleta), o seu mais alto
	if _som_veiculo_antes != _no_veiculo:
		if (_no_veiculo != null and String(_no_veiculo.get("tipo")) == "carro") or (_som_veiculo_antes != null and is_instance_valid(_som_veiculo_antes) and String(_som_veiculo_antes.get("tipo")) == "carro"):
			_sons.call("tocar", "porta_carro", 0.7)
		_som_veiculo_antes = _no_veiculo
	if _trafego != null and is_instance_valid(_trafego):
		for vv in _trafego.call("todos_veiculos"):
			var v: Node3D = vv
			var dist := v.global_position.distance_to(cam)
			var tipo_v := String(v.get("tipo"))
			var vel_v := float(v.get("v"))
			var meu := v == _no_veiculo
			var vol := 0.0
			# D-228: estacionado (ninguém dirigindo) fica de motor desligado:
			# o carro/moto parado perto da casinha da rua roncava sem parar
			var estacionado: bool = not meu and _trafego.get("estacionados").has(v)
			if dist < 40.0 and v.visible and not estacionado:
				vol = 1.0 if meu else 0.5
			if tipo_v == "bicicleta":
				_sons.call("laco_3d", v, "bicicleta_loop", v, vol * clampf(absf(vel_v) / 4.0, 0.0, 1.0) * 0.6, 0.8 + absf(vel_v) * 0.06, 20.0, delta)
			else:
				var base := 0.6 if tipo_v == "carro" else 0.75
				var tom := base + absf(vel_v) * (0.05 if tipo_v == "carro" else 0.07)
				_sons.call("laco_3d", v, "motor_carro_loop" if tipo_v == "carro" else "motor_moto_loop", v, vol * (0.45 + 0.04 * absf(vel_v)), tom, 45.0, delta)
	# a sua pipa: ronco do papel no vento, zunido da linha esticada, linha nos
	# dedos ao puxar, a lata girando ao mandar; desbicada, rajada e estalo
	var eu: Flyer = modo.you()
	_som_rajada_espera -= delta
	_som_desbica_espera -= delta
	if eu != null and not eu.cut:
		var kp := eu.kite.position
		var vento_pipa: Vector3 = modo.world.wind.sample(kp, agora)
		var ar := (vento_pipa - eu.kite.velocity).length()
		var dist_p := kp.distance_to(cam)
		var perto := clampf(1.0 - dist_p / 140.0, 0.15, 1.0)
		var puxa := maxf(eu.input.haul_speed, 0.0)
		var manda := maxf(-eu.input.haul_speed, 0.0)
		var tensao := clampf(eu.tension / 45.0, 0.0, 1.5)
		# D-148: tudo sutil e sem batida. Só lê a física (vento relativo,
		# giro, tensão, velocidade de puxar e de mandar); não mexe em nada.
		var giro := eu.kite.angular_velocity.length()
		var anda := eu.kite.velocity.length()
		# D-149: subindo (colocando no alto) a pipa ganha vento rápido e ia
		# disparando a "rajada" e o sopro de ar: ali só a seda
		var subida := bool(modo.subindo) or _som_subida_t > 0.0
		_som_subida_t = 4.0 if bool(modo.subindo) else maxf(_som_subida_t - delta, 0.0)
		if subida:
			anda = 0.0
			giro = minf(giro, 3.0)
		# A. a seda na brisa: some com pouco vento, cresce devagar com o vento
		# D-196: os sons de vento antigos (ronco da seda, ar do giro, zunido da
		# linha, rajada) saíram a pedido do Lucas; ficam o fuip do tenteio e do
		# desbique e a carretilha
		# B. ar passando: só quando a pipa gira ou anda rápido (giro lento: nada)
		# C. linha esticada: só com tensão de verdade e vento, quase imperceptível
		# D. linha correndo nos dedos ao puxar e saindo da lata ao mandar
		# D-194: a carretilha — "trrrr" ao puxar (a catraca acelera com a
		# velocidade: a 6 m/s ~36 cliques/s) e girando solta ao mandar linha
		# D-197: sem som ao mandar linha e sem a catraca ao puxar (o Lucas não
		# gostou). Puxando, a pipa faz o "fffuip" do papel batendo no ar (seda)
		# ou o "chhrrr" crepitante (plástico), medidos nos áudios que ele
		# mandou: um a cada ~0,5 s (seda) / ~0,4 s (plástico), mais seguidos
		# quanto mais rápido puxa, e mais forte com a pipa cortando o ar.
		_som_puxada_espera -= delta
		if puxa > 0.8 and not subida and _som_puxada_espera <= 0.0:
			var plastico := Estilos.material(Estilos.ESTILOS[modo.you_style % Estilos.ESTILOS.size()]) != "seda"
			var forca_p := clampf(puxa / 6.0, 0.0, 1.0)
			var no_ar := clampf((ar - 3.0) / 12.0, 0.0, 1.0)
			_som_puxada_espera = (0.4 if plastico else 0.52) * lerpf(1.15, 0.65, forca_p) * randf_range(0.88, 1.12)
			var vol_p := (0.18 + 0.32 * forca_p) * (0.45 + 0.55 * no_ar) * perto
			_sons.call("tocar", ("puxada_plastico_%d" if plastico else "puxada_seda_%d") % (randi() % 3 + 1), vol_p, randf_range(0.93, 1.07) * lerpf(0.97, 1.05, forca_p))
		# rajada chegando na pipa
		var vp := vento_pipa.length()
		if _som_vento_liso < 0.0:
			_som_vento_liso = vp
		_som_vento_liso = lerpf(_som_vento_liso, vp, 1.0 - exp(-0.8 * delta))
		if subida:
			_som_vento_liso = vp
		elif vp - _som_vento_liso > 1.6 and _som_rajada_espera <= 0.0:
			_som_rajada_espera = 4.0
			pass   # D-196: sem o som de rajada
		_som_do_tenteio(eu)
		# desbicada: a pipa gira rápido (puxão)
		if eu.kite.angular_velocity.length() > 6.5 and _som_desbica_espera <= 0.0 and puxa > 0.5:
			_som_desbica_espera = 0.7
			_sons.call("tocar", "desbicar", 0.4 + 0.2 * perto, randf_range(0.95, 1.05))   # D-196: o fuip do desbique
		# D-148: o "estalo" da linha (tom de metal) saiu: a tensão já se ouve na
		# ressonância da linha (C) e o puxão se vê no braço e na pipa
		_som_tensao_antes = eu.tension
	else:
		for k in ["ronco", "ar", "zunido", "puxando", "lata"]:
			_sons.call("laco", k, "pipa_ronco_loop", 0.0, 1.0, 8.0, delta)
	# D-251: o som do corte (o papel tremulando no vento, um "sopro de
	# rajada") saiu a pedido do Lucas: cortar não faz mais barulho de vento
	for fl in modo.world.flyers:
		var f: Flyer = fl
		if f.cut and not _som_cortadas.has(f):
			_som_cortadas[f] = true
	if _som_cortadas.size() > 64:
		for k in _som_cortadas.keys():
			if not modo.world.flyers.has(k):
				_som_cortadas.erase(k)


## D-137: objetos pequenos do cenário somem de longe (onde nem se vê) e não
## fazem sombra; os médios somem bem longe. Menos desenhos por quadro: o
## celular esquenta menos e o jogo fica mais liso.
func _otimizar_desenho(raiz: Node) -> void:
	var k := 0.9 if _celular else 1.0   # D-243: 0,75 → 0,9 (as coisas sumiam perto demais no celular)
	for n in raiz.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g is MultiMeshInstance3D or not g.is_visible_in_tree() or g.visibility_range_end > 0.0:
			continue
		var bb := g.get_aabb()
		var esc := g.global_transform.basis.get_scale()
		var tam := (bb.size * esc).length()
		if tam < 0.01:
			continue
		if tam < 1.2:
			g.visibility_range_end = 40.0 * k
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif tam < 3.0:
			g.visibility_range_end = 75.0 * k
			if _celular:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif tam < 7.0:
			g.visibility_range_end = 150.0 * k
			g.visibility_range_end_margin = 10.0
			continue
		else:
			continue
		g.visibility_range_end_margin = 4.0


## D-066: suavização das bordas (antisserrilhado), sombras nítidas e
## texturas nítidas de longe. É isso que tira o "pixelado"/serrilhado.
## D-169: o Clássico é o Ultra (mesmo visual), só sem o limite de 30 FPS.
func _nivel() -> String:
	return "ultra" if _graficos == "classico" else _graficos


## D-169: limite de FPS do celular: 30 no Ultra eficiente, Alto e Leve (metade
## do trabalho de desenho; a física não muda: 2 passos de 1/60 s por quadro),
## 60 no Clássico.
func _fps_celular() -> int:
	return _limite_fps   # D-248: o que o jogador escolheu (era 30, e 60 no Clássico)


## D-202: no celular, com o jogo pausado ou nas telas de menu, desenha a 15
## quadros por segundo (nada se mexe ali): o celular descansa e esquenta menos.
func _fps_descanso() -> void:
	if not _celular:
		return
	var descanso := get_tree().paused or _no_lobby
	Engine.max_fps = 15 if descanso else _fps_celular()


func _aplicar_graficos() -> void:
	Bairro.qualidade = _nivel()   # D-100: quantas árvores e detalhes no cenário
	_escala_base = -1.0
	var vp := get_viewport()
	if vp == null:
		return
	# D-082: no navegador do celular a tela tem 3× mais pontos (iPhone): o 3D
	# é desenhado numa resolução menor e ampliado — quase não se nota e pesa
	# bem menos para a placa de vídeo.
	var celular := OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile") or _celular_arg
	_celular = celular
	Bairro.celular = celular
	TexturasLeve.leve = celular   # D-227: sem relevo no chão e nas paredes no celular
	# D-083: sombra do sol mais simples no celular (2 faixas, até 70 m; no
	# Leve, 1 faixa): cada faixa desenha a cena inteira de novo
	Ambiente.sombra_faixas = 4 if not celular else 1   # D-164: no celular, uma faixa (ver Ambiente)
	Ambiente.celular_leve = celular   # D-166
	# D-249: graminhas 3D: no Leve não; no celular até 12 m (Alto 9 m); no computador 18 m
	var nv := _nivel()
	Ambiente.grama_raio = 0.0 if nv == "leve" else ((12.0 if nv != "alto" else 9.0) if celular else 18.0)
	# D-233: no Leve do celular (aparelho fraco) o sol não faz sombra: a
	# passada de sombra desenha a cena de novo. As paredes já têm a sombra de
	# contato pintada no pé (parede.gdshader), o que mantém a profundidade.
	Ambiente.sombra_ligada = not (celular and _nivel() == "leve")
	var sol_g := _sol()
	if sol_g != null:
		sol_g.set_meta("com_sombra", Ambiente.sombra_ligada)
		sol_g.shadow_enabled = Ambiente.sombra_ligada   # D-343: o calor não liga/desliga a sombra
	# D-137: no celular, no máximo 2 passos de física por quadro: quando um
	# quadro atrasa, não acumula passos (era isso que derrubava para 15 fps:
	# 3 passos de 11 ms num quadro). O passo é o mesmo (física igual).
	Engine.max_physics_steps_per_frame = 2 if celular else 3
	# D-170: a 30 FPS são 2 passos por quadro. D-173: sem a folga de 3: no
	# iPhone, num lugar pesado, ela fazia 2,5 passos por quadro (17,9 ms de
	# física) e o FPS afundava para 19 (cada passo extra atrasa o próximo quadro)
	if celular:
		Engine.max_fps = 15 if (_no_lobby or get_tree().paused) else _fps_celular()   # D-139 / D-169; D-202: 15 no menu
		Graficos.aplicar(vp, _nivel(), true)   # D-243: valores e histórico em game/world/graficos.gd
		return
	Graficos.aplicar(vp, _nivel(), false)
	# D-248: no computador, o limite escolhido (sem limite: sem esperar a tela)
	Engine.max_fps = _limite_fps
	if not OS.has_feature("web") and not _automatico:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if _limite_fps == 0 or _limite_fps > 60 else DisplayServer.VSYNC_ENABLED)


func _trocar_graficos() -> void:
	_graficos = String(GRAFICOS[(GRAFICOS.find(_graficos) + 1) % GRAFICOS.size()])
	_aplicar_graficos()
	_montar_cenario()   # a sombra do sol muda com a qualidade (D-083)
	_salvar_preferencias()
	_atualizar_lobby()


func _carregar_preferencias() -> void:
	if not FileAccess.file_exists(ARQUIVO_PREFERENCIAS):
		return
	var f := FileAccess.open(ARQUIVO_PREFERENCIAS, FileAccess.READ)
	if f == null:
		return
	var dados = JSON.parse_string(f.get_as_text())
	if dados is Dictionary:
		tutorial_feito = bool((dados as Dictionary).get("tutorial", true))   # D-325
		if Bairro.MAPAS.has(String((dados as Dictionary).get("mapa", ""))):
			_mapa = String(dados["mapa"])
		var hs := String((dados as Dictionary).get("hora", ""))
		# D-235: quem tinha uma hora salva passa para o dia e noite automático
		# uma vez (depois, a escolha dele vale de novo)
		if bool((dados as Dictionary).get("ciclo_d235", false)) and (Ambiente.HORAS.has(hs) or hs == "ciclo"):
			_hora = hs
		var ns: Variant = (dados as Dictionary).get("som", null)
		if (ns is float or ns is int) and int(ns) >= 0 and int(ns) < NIVEIS_SOM.size():
			_nivel_som = int(ns)
		for chave in [["bone", "_meu_bone", Pessoa.BONES.size()], ["cordao", "_meu_cordao", Pessoa.CORDOES.size()], ["pele", "_minha_pele", Pessoa.TONS.size()],
				["boneco", "_meu_boneco", Pessoa.BONECOS.size()], ["icone", "meu_icone", ICONES.size()], ["cor_icone", "minha_cor_icone", CORES_ICONE.size()]]:
			var v: Variant = (dados as Dictionary).get(chave[0], null)
			if (v is float or v is int) and int(v) >= 0 and int(v) < int(chave[2]):
				set(chave[1], int(v))
		var tm: Variant = (dados as Dictionary).get("time", null)
		if (tm is float or tm is int) and int(tm) >= 0 and int(tm) < Pessoa.n_visuais():
			_meu_time = int(tm)
		var nm: Variant = (dados as Dictionary).get("musica", null)
		if (nm is float or nm is int) and int(nm) >= 0 and int(nm) < Musica.NIVEIS.size() and _musica != null:
			_musica.nivel = int(nm)
		var mp: Variant = (dados as Dictionary).get("musica_partida", null)
		if (mp is float or mp is int) and int(mp) >= 0 and int(mp) < Musica.NIVEIS_PARTIDA.size() and _musica != null:
			_musica.nivel_partida = int(mp)
		var vb: Variant = (dados as Dictionary).get("vibrar", null)
		if vb is bool:
			vibrar = vb
			_texto_vibrar()
		var lf: Variant = (dados as Dictionary).get("fps", null)
		if (lf is float or lf is int) and LIMITES_FPS.has(int(lf)):
			_limite_fps = int(lf)
		var dg: Variant = (dados as Dictionary).get("diagnostico", null)
		if dg is bool:
			_diag_salvo = dg and not BuildInfo.versao_da_loja()   # D-362
		# D-276: nome, dicas e câmera
		var nome_salvo: Variant = (dados as Dictionary).get("nome", null)
		if nome_salvo is String and String(nome_salvo).strip_edges() != "":
			nome_pipeiro = String(nome_salvo).strip_edges().left(NOME_MAX)
		var rp: Variant = (dados as Dictionary).get("roupa", null)
		if rp is String and (rp == "time" or rp == "agasalho"):
			minha_roupa = rp
		var tt: Variant = (dados as Dictionary).get("titulo", null)
		if tt is float or tt is int:
			meu_titulo = int(tt)
		var dc: Variant = (dados as Dictionary).get("dicas", null)
		if dc is bool:
			mostrar_dicas = dc
		var ol: Variant = (dados as Dictionary).get("olhos", null)
		if ol is bool:
			_primeira_pessoa = ol
		var pb: Variant = (dados as Dictionary).get("puxar_botao", null)
		if pb is bool:
			puxar_com_botao = pb
		# D-237: o tenteio volta a ser como antes do D-235 (o toque não solta
		# linha); só vale o "toque_solta" salvo depois desta versão
		# D-352: a opção saiu; o toque nunca solta linha (o salvo é ignorado)
		if GRAFICOS.has(String((dados as Dictionary).get("graficos", ""))):
			_graficos = String(dados["graficos"])
		# D-130: pipa e linha equipadas (arquivos antigos não têm: fica o padrão;
		# índice fora da lista é ignorado — as linhas antigas mantêm a posição)
		var pp: Variant = (dados as Dictionary).get("pipa", null)
		if (pp is float or pp is int) and int(pp) >= 0 and int(pp) < Estilos.ESTILOS.size():
			modo.you_style = int(pp)
		var ll: Variant = (dados as Dictionary).get("linha", null)
		if (ll is float or ll is int) and int(ll) >= 0 and int(ll) < Estilos.LINHAS.size():
			modo.you_line = int(ll)
		# D-163: os "ajustes" salvos por versões antigas são ignorados: giro,
		# puxada, tenteio e toque agora são fixos para todos


func _salvar_preferencias() -> void:
	var f := FileAccess.open(ARQUIVO_PREFERENCIAS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"mapa": _mapa, "hora": _hora, "ciclo_d235": true, "graficos": _graficos, "som": _nivel_som, "vibrar": vibrar,
			"musica": int(_musica.nivel) if _musica != null else Musica.NIVEL_PADRAO, "time": _meu_time,
			"musica_partida": int(_musica.nivel_partida) if _musica != null else Musica.NIVEL_PARTIDA_PADRAO,
			"bone": _meu_bone, "cordao": _meu_cordao, "pele": _minha_pele,
			"diagnostico": _diag != null and _diag.ligado, "fps": _limite_fps,
			"puxar_botao": puxar_com_botao, "toque_solta": toque_solta_linha, "toque_solta_d237": true,
			"pipa": modo.you_style if modo != null else 0, "linha": modo.you_line if modo != null else 2,
			"nome": nome_pipeiro, "dicas": mostrar_dicas, "tutorial": tutorial_feito, "olhos": _primeira_pessoa,   # D-276
			"boneco": _meu_boneco, "roupa": minha_roupa, "icone": meu_icone, "cor_icone": minha_cor_icone, "titulo": meu_titulo}))   # D-277


# ---------------- D-276: perfil e ajustes do lobby ----------------

## D-279: o que as conquistas medem fora das missões.
func ctx_conquistas() -> Dictionary:
	var pipas := 0
	if economia != null:
		for i in Estilos.ESTILOS.size():
			if economia.tem_pipa(i):
				pipas += 1
	var ctx := {"nivel": Economia.nivel_de(economia.xp) if economia != null else 1, "pipas": pipas,
		"ganhos": economia.ganhos_total if economia != null else 0}
	if economia != null:
		for r in Economia.RARIDADES.size():   # D-333: o álbum
			var a := economia.album(r)
			ctx["album:%d" % r] = a.x
			ctx["album:%d:total" % r] = a.y
	return ctx


## D-279: resgata o prêmio de uma conquista pronta (true = deu).
func _resgatar_conquista(id: String) -> bool:
	if missoes == null or economia == null:
		return false
	var p: Array = missoes.resgatar(id, ctx_conquistas())
	if p.is_empty():
		return false
	_premio(int(p[0]), int(p[1]))
	economia.missoes = missoes.para_salvar()
	economia.salvar()
	_atualizar_lobby()
	return true


## D-277: o boneco (Pessoa.BONECOS), o ícone e a cor do avatar, o título
## escolhido (-1: o do seu nível).
const ICONES := ["pipa", "carretel", "camisa", "trofeu", "coroa", "sol"]
const CORES_ICONE := [Color(1.0, 0.8, 0.2), Color(0.93, 0.2, 0.55), Color(0.2, 0.62, 0.98),
	Color(0.25, 0.82, 0.5), Color(1.0, 0.52, 0.16), Color(0.95, 0.96, 1.0)]
var _meu_boneco := 0
var minha_roupa := "time"   ## D-280: "time" (camisa de time) ou "agasalho"
var meu_icone := 0
var minha_cor_icone := 2
var meu_titulo := -1
var perfil_aberto := false   ## a janela do Perfil: a câmera do lobby olha o pipeiro de frente
var rect_boneco := Rect2()   ## onde o pipeiro aparece (em pixels da tela)


## O título que aparece no perfil: o escolhido, se você já chegou nele.
func titulo_atual() -> String:
	var nv := Economia.nivel_de(economia.xp) if economia != null else 1
	if economia != null and meu_titulo >= 1 and economia.titulos_meus().has(meu_titulo):
		return Economia.nome_titulo(meu_titulo)   # D-333: também os do álbum
	return Economia.titulo(nv)


func _trocar_boneco(n: int) -> void:
	n = posmod(n, Pessoa.BONECOS.size())
	if n == _meu_boneco and not _corpos.is_empty():
		return
	_meu_boneco = n
	if not _corpos.is_empty():
		var velho: Node3D = _corpos[0]
		var xf := velho.global_transform
		_corpos.remove_at(0)
		velho.queue_free()
		_criar_corpo(0)
		var novo: Node3D = _corpos.pop_back()
		_corpos.insert(0, novo)
		novo.global_transform = xf
	if _maos != null and _maos.has_method("usar_modelo"):
		_maos.call("usar_modelo", Pessoa.arquivo_do_boneco(n))
	_tom_nos_bracos()


## D-277: um ajuste direto (os botões de escolha dos AJUSTES).
func _definir(chave: String, v: Variant) -> void:
	var guarda := 0
	match chave:
		"som":
			_nivel_som = clampi(int(v), 0, NIVEIS_SOM.size() - 1)
			if _sons != null:
				_sons.volume_geral = NIVEIS_SOM[_nivel_som]
		"musica", "musica_partida":
			if _musica != null:
				var campo := "nivel" if chave == "musica" else "nivel_partida"
				while int(_musica.get(campo)) != int(v) and guarda < 8:
					_trocar_musica(chave == "musica_partida")
					guarda += 1
		"vibrar":
			if vibrar != bool(v):
				_alternar_vibrar()
		"puxar":
			if puxar_com_botao != bool(v):
				_alternar_puxar()
		"toque_solta":
			if toque_solta_linha != bool(v):
				_alternar_toque_solta()
		"camera":
			_primeira_pessoa = bool(v)
		"dicas":
			mostrar_dicas = bool(v)
		"tutorial":
			tutorial_feito = bool(v)
			if not tutorial_feito:
				_criar_tutorial()
		"diag":
			if _diag != null and _diag.ligado != bool(v):
				_alternar_diag()
		"fps":
			while _limite_fps != int(v) and guarda < 8:
				_ciclar_fps()
				guarda += 1
		"graficos":
			if GRAFICOS.has(String(v)) and _graficos != String(v):
				_graficos = String(v)
				_aplicar_graficos()
				_montar_cenario()
		"mapa":
			if Bairro.MAPAS.has(String(v)) and _mapa != String(v):
				_mapa = String(v)
				_montar_cenario()
		"hora":
			if String(v) != _hora and (String(v) == "ciclo" or Ambiente.HORAS.has(String(v))):
				_hora = String(v)
				_montar_cenario()
	_salvar_preferencias()
	_atualizar_lobby()


const NOME_MAX := 16
var nome_pipeiro := "Pipeiro"   ## o nome no perfil (fica salvo)
var mostrar_dicas := true       ## a dica dos gestos no começo da partida
## D-325: o tutorial da primeira vez já foi visto (quem já tinha preferências
## salvas antes dele, já joga: conta como visto; em Ajustes dá para ver)
var tutorial_feito := false
var _tutorial: Control


func _definir_nome(t: String) -> void:
	var n := t.strip_edges().left(NOME_MAX)
	nome_pipeiro = n if n != "" else "Pipeiro"
	_salvar_preferencias()
	if _lobby != null and _lobby.get("_perfil") != null:
		(_lobby.get("_perfil") as Control).set("nome", nome_pipeiro)   # D-277: o cartão do lobby
		(_lobby.get("_perfil") as Control).queue_redraw()


func _ciclar_fps() -> void:
	_limite_fps = int(LIMITES_FPS[(LIMITES_FPS.find(_limite_fps) + 1) % LIMITES_FPS.size()])
	_texto_fps()
	_aplicar_graficos()
	_salvar_preferencias()


func _alternar_diag() -> void:
	if _diag == null:
		return
	_diag.mostrar(not _diag.ligado)
	_diag.visible = _diag.ligado and not _no_lobby
	_texto_diag()
	_salvar_preferencias()


func _alternar_vibrar() -> void:
	vibrar = not vibrar
	_texto_vibrar()
	_salvar_preferencias()
	if vibrar:
		_pulso_vibrar()


func _alternar_puxar() -> void:
	puxar_com_botao = not puxar_com_botao
	_texto_controles()
	_salvar_preferencias()


func _alternar_toque_solta() -> void:
	toque_solta_linha = not toque_solta_linha
	_texto_controles()
	_salvar_preferencias()


func _alternar_camera() -> void:
	_primeira_pessoa = not _primeira_pessoa
	_salvar_preferencias()


func _alternar_dicas() -> void:
	mostrar_dicas = not mostrar_dicas
	_salvar_preferencias()


func _trocar_musica(partida: bool) -> void:
	if _musica == null:
		return
	if partida:
		_musica.trocar_nivel_partida()
	else:
		_musica.trocar_nivel()
	_texto_musica()
	_salvar_preferencias()


## D-276: começa do zero (Kcoins, mochila, XP, missões e recordes). As
## configurações ficam.
func _apagar_progresso() -> void:
	var arq := String(economia.get("_arquivo")) if economia != null else Economia.ARQUIVO
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	economia = Economia.new(arq)
	missoes = Missoes.new()
	_estatisticas = {"cortes": 0, "aparadas": 0, "perdidas": 0, "melhor_sequencia": 0}
	_salvar_estatisticas()
	_iniciar_economia()
	economia.missoes = missoes.para_salvar()
	economia.salvar()
	if _lobby != null and _lobby.has_method("atualizar"):
		_lobby.call("atualizar")


## D-157: limites de cada configuração (os mesmos dos controles).
const AJUSTES_LIMITES := {"giro": Vector2(60.0, 900.0), "puxada": Vector2(2.0, 10.0),
	"balanco": Vector2(15.0, 90.0), "toque": Vector2(15.0, 90.0)}


## D-157: aplica uma configuração (do controle ou do arquivo salvo).
func _definir_ajuste(qual: String, v: float) -> void:
	if qual == "toque":
		graus_por_toque = v
	elif qual == "balanco":
		balanco_tenteio = v
		modo.your_kick_deg = v
		if modo.you() != null:
			modo.you().kite.definition.spin_kick_rate_deg = v
	elif qual == "giro":
		velocidade_giro_mandando_linha = v
		_aplicar_giro()
	else:
		forca_puxada = v


## Avança o jogo (também usado pelos testes).
func avancar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		_physics_process(1.0 / Engine.physics_ticks_per_second)


func _physics_process(delta: float) -> void:
	ParticleChain.turbulencia_rabiola = TURBULENCIA_RABIOLA   # D-315: sempre ligado no jogo
	var eu := modo.you()
	if _lanc_fase > 0:
		_largada_passo(delta)   # a largada comanda; os dedos esperam
	elif _guardar_ativo() and eu != null and not eu.cut and not _automatico:
		eu.input.clear()   # D-107: guardando a aparada, segura a linha parada
		_puxada = Vector3.ZERO
	elif not _automatico and eu != null and not eu.cut:
		_ler_comandos(eu, delta)
	var t0 := Time.get_ticks_usec()
	_interp_guardar()   # D-323
	modo.update(delta)
	_medir_tempo("passo", t0)
	_passos += 1
	for msg in modo.take_messages():
		if modo.sobre_voce(msg):   # D-221: só o que é com você
			_avisar(msg)
	for f in modo.take_falas():
		_chat_mostrar(int(f["quem"]), String(f["texto"]))   # D-337


const PUXADA_MEDIA := 0.08      ## s: janela da média do dedo (os toques chegam aos pulos)
const PUXADA_QUEDA := 8.0       ## m/s²: quanto a puxada perde por segundo entre braçadas
const PUXADA_PAUSA := 0.15      ## s sem o dedo puxar: parou de abraçar, a puxada para na hora (D-106)


## D-104: puxada alisada. estado = (média do dedo, puxada, tempo sem puxar).
## A média junta os toques que chegam fora do ritmo dos quadros; na volta do
## dedo para a próxima braçada (menos de PUXADA_PAUSA) a puxada segue no
## embalo. D-106: parou de abraçar (dedo parado ou fora da tela por mais que
## isso), para na hora. Mandar linha corta na hora.
static func suavizar_puxada(estado: Vector3, dedo: float, delta: float) -> Vector3:
	if dedo < -0.3:
		return Vector3.ZERO
	var sem := 0.0 if dedo > 0.3 else estado.z + delta
	if sem > PUXADA_PAUSA:
		return Vector3(0.0, 0.0, sem)
	var media := lerpf(estado.x, maxf(dedo, 0.0), 1.0 - exp(-delta / PUXADA_MEDIA))
	var puxada := media if media >= estado.y else maxf(media, estado.y - PUXADA_QUEDA * delta)
	if puxada < 0.05:
		puxada = 0.0
	return Vector3(media, puxada, sem)


## D-155: mandando linha, sai ~20% mais linha por gesto (pega distância mais
## rápido); o giro continua seguindo o gesto, como antes.
const LINHA_POR_GESTO := 2.0   ## D-196: era 1,35 (mais linha por gesto; o giro segue o gesto, igual)


func _ler_comandos(eu: Flyer, delta: float) -> void:
	var e := eu.input
	e.linha_por_gesto = LINHA_POR_GESTO
	e.enrolar = false
	var v := _velocidade_mao   # + = puxando (para baixo); - = mandando linha (para cima)
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_DOWN):
		v = maxf(v, 3.0)
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_UP):
		v = minf(v, -DESCARREGAR)
	# Mandando linha (deslizar para cima): a carretilha embala e continua
	# soltando um pouco depois do dedo parar; puxar corta o embalo na hora.
	if v < -0.3:
		_embalo = maxf(_embalo, -v)
	elif v > 0.3:
		_embalo = 0.0
	else:
		_embalo = move_toward(_embalo, 0.0, delta * DAR_LINHA_MAX / EMBALO)
		if _embalo > 0.2:
			v = -_embalo
	# D-196: mandando linha (dedo deslizando para cima) dá para tentear e
	# desbicar ao mesmo tempo, como na vida real: o toque e o puxão continuam
	# (o tranco no bico), mas a linha segue saindo
	# D-235: depois do tranco do toque, a carretilha solta um pouco de linha
	if _solta_pendente and modo.world.time >= _toque_ate:
		_solta_pendente = false
		if _dedo_puxar == -99:
			_embalo = maxf(_embalo, TOQUE_SOLTA_EMBALO)
	var mandando := _velocidade_mao < -0.3 or _embalo > 0.2
	if modo.world.time < _toque_ate:
		if eu.tension < TOQUE_TENSAO and not mandando:
			v = maxf(v, TOQUE_VELOCIDADE)
		elif eu.tension >= TOQUE_TENSAO:
			_toque_ate = -1.0
	if modo.world.time < _puxao_ate and not mandando:
		v = Pilot.HAUL_MAX_SPEED   # puxão: o tranco recolhe linha no máximo
		e.haul_speed = v
		return
	e.haul_speed = clampf(v, -DAR_LINHA_MAX, forca_puxada)
	# D-307: segurando o ENROLAR (e não o PUXAR, nem mandando linha), a
	# carretilha recolhe devagar, com jeito (não fatia a avoada do aparo)
	# D-327: o Lucas apertava e não acontecia nada: o embalo da carretilha
	# (depois de mandar linha) e o tranco do toque contavam como "mandando" e
	# o ENROLAR esperava eles acabarem. Agora apertar o ENROLAR segura a
	# carretilha (o embalo para na hora) e enrola; só não enrola com o outro
	# dedo deslizando para mandar linha.
	e.enrolar = _dedo_enrolar != -99 and _dedo_puxar == -99 and _velocidade_mao >= -0.3
	if e.enrolar:
		_embalo = 0.0
		_solta_pendente = false
		_toque_ate = -1.0
		e.haul_speed = ENROLAR_VEL
	# D-139: segurando a linha da avoada (sem nó), só manda linha até acabar a
	# linha dela; depois só puxar (ou dar o nó na sua para mandar mais)
	var limite: float = modo.limite_de_linha()
	if e.haul_speed < 0.0 and eu.line != null and eu.line.rest_total() >= limite - 0.05:
		e.haul_speed = 0.0
		_embalo = 0.0
		if Time.get_ticks_msec() / 1000.0 > _aviso_ate:
			_avisar("A linha da avoada acabou! Toque AMARRAR para dar o nó na sua linha e mandar mais.")


var _versao: Label
var _fps_t := 0.0
## D-086: onde vai o tempo, por pedaço (µs somados desde o último relatório)
var _tempos := {}
var _passos := 0
var _quadros := 0
var _tempo_quadros := 0.0   ## D-165: soma dos quadros (para a média na tela)
var _olhar_anim := Vector2.ZERO   ## D-166: graus (lado, cima) que o dedo girou durante as animações


func _medir_tempo(nome: String, t0: int) -> int:
	var t := Time.get_ticks_usec()
	_tempos[nome] = int(_tempos.get(nome, 0)) + (t - t0)
	return t


## D-084: o app da tela de início (PWA) guarda o jogo no celular e às vezes
## abre a versão velha. No navegador, o jogo pergunta ao site qual é a versão
## atual (versao.txt, sem cache); se for outra, apaga o que está guardado e
## recarrega sozinho (uma vez por sessão, para não ficar em laço).
func _conferir_versao_nova() -> void:
	if not OS.has_feature("web"):
		return
	var minha := String(ProjectSettings.get_setting("application/config/version", ""))
	var js := """
(function(minha){
  try {
    if (sessionStorage.getItem('pipa_atualizou') === minha) return;
    fetch('versao.txt?t=' + Date.now(), {cache: 'no-store'}).then(function(r){ return r.ok ? r.text() : ''; }).then(function(t){
      t = (t || '').trim();
      if (!t || t === minha) return;
      sessionStorage.setItem('pipa_atualizou', minha);
      var limpar = [];
      if (window.caches) limpar.push(caches.keys().then(function(ks){ return Promise.all(ks.map(function(k){ return caches.delete(k); })); }));
      if (navigator.serviceWorker) limpar.push(navigator.serviceWorker.getRegistrations().then(function(rs){ return Promise.all(rs.map(function(r){ return r.unregister(); })); }));
      Promise.all(limpar).then(function(){ location.reload(); });
    }).catch(function(){});
  } catch (e) {}
})(%s);
""" % JSON.stringify(minha)
	JavaScriptBridge.eval(js, true)


# ---------------- D-193: vibrar enquanto as linhas se cruzam ----------------

var vibrar := true
var _botao_vibrar: Button
var _vib_t := 0.0
var _vib_js := false
const VIBRA_A_CADA := 0.15   ## s entre um pulso e outro enquanto cruza


## D-233: painel de diagnóstico (Configurações)
var _diag: PanelContainer
var _botao_diag: Button
var _pior_quadro := 0.0
var _diag_salvo := false   ## lido das preferências antes da tela existir


var _botao_modo_puxar: Button
var _botao_toque_solta: Button


func _texto_controles() -> void:
	if _dica != null:
		_dica.text = ("Deslize ↑ manda linha · segure PUXAR (ENROLAR: devagar) · toque: tenteio · 2 toques: vira" if puxar_com_botao
			else "Deslize ↑ manda linha · ↓ puxa · ENROLAR: devagar · toque: tenteio · 2 toques: vira")
	if _botao_modo_puxar != null:
		_botao_modo_puxar.text = "Puxar com: " + ("Botão PUXAR" if puxar_com_botao else "Deslizar para baixo")
	if _botao_toque_solta != null:
		_botao_toque_solta.text = "Toque solta linha: " + ("Ligado" if toque_solta_linha else "Desligado")


var _botao_fps: Button


func _texto_fps() -> void:
	if _botao_fps != null:
		var t := "Sem limite" if _limite_fps == 0 else str(_limite_fps)
		_botao_fps.text = "Limite de FPS: " + t + (" (iPhone: até 60)" if _limite_fps == 0 or _limite_fps > 60 else "")


func _texto_diag() -> void:
	if _botao_diag != null:
		_botao_diag.text = "Diagnóstico de desempenho: " + ("Ligado" if _diag != null and _diag.ligado else "Desligado")


func _amostra_diag(fps: float, quadro_ms: float, jogo_ms: float, fisica_ms: float) -> void:
	if _diag == null:
		return
	var av := 0
	for f in modo.world.flyers:
		if (f as Flyer).cut:
			av += 1
	_diag.info = {"gráficos": NOMES_GRAFICOS.get(_graficos, _graficos), "mapa": _mapa,
		"hora": ("ciclo (%s)" % _ciclo.get("hora")) if _ciclo != null and is_instance_valid(_ciclo) else _hora,
		"aparelho": "celular" if _celular else "computador", "limite de FPS": Engine.max_fps}
	_diag.amostra({"fps": fps, "quadro": quadro_ms, "jogo": jogo_ms, "fisica": fisica_ms,
		"resto": maxf(quadro_ms - jogo_ms - fisica_ms, 0.0), "pior": _pior_quadro * 1000.0,
		"desenhos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"tri": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"escala": get_viewport().scaling_3d_scale, "pipas": modo.world.flyers.size(), "avoadas": av,
		"economia": _degrau_calor,
		"objetos": Performance.get_monitor(Performance.OBJECT_COUNT),
		"memoria": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0})
	_pior_quadro = 0.0


func _texto_vibrar() -> void:
	if _botao_vibrar != null:
		_botao_vibrar.text = "Vibrar ao cruzar: " + ("Ligado" if vibrar else "Desligado")


## Um pulso curto. Android (app): vibração do aparelho. Navegador: a
## vibração do navegador (Android); no iPhone o Safari não deixa sites
## vibrarem, então usa o "tique" de um interruptor (input switch) escondido,
## que o iOS 18 ou mais novo dá ao ser trocado.
func _pulso_vibrar() -> void:
	if OS.has_feature("web"):
		if not _vib_js:
			_pulso_vibrar_preparar()
		JavaScriptBridge.eval("window.__pipaVib && window.__pipaVib()", true)
	elif OS.get_name() == "Android" or OS.get_name() == "iOS":
		Input.vibrate_handheld(25)


func _pulso_vibrar_preparar() -> void:
	if OS.has_feature("web") and not _vib_js:
		if true:
			_vib_js = true
			JavaScriptBridge.eval("""
window.__pipaVib = function () {
  try {
    if (navigator.vibrate && navigator.vibrate(25)) return;
    // D-206: como a biblioteca ios-haptics: um interruptor novo a cada
    // pulso, escondido (display:none), clicado e retirado
    var l = document.createElement('label');
    l.ariaHidden = 'true'; l.style.display = 'none';
    var i = document.createElement('input');
    i.type = 'checkbox'; i.setAttribute('switch', '');
    l.appendChild(i); document.head.appendChild(l);
    l.click();
    document.head.removeChild(l);
  } catch (e) {}
};
// D-352: o "tique" do iPhone só sai junto de um toque na tela (o iOS só
// deixa durante o toque). Enquanto as linhas estão encostadas, cada toque
// (tenteio, puxar, soltar o dedo) já dá o tique na hora, dentro do toque.
window.__pipaContato = false;
['pointerdown', 'pointerup', 'touchend'].forEach(function (ev) {
  document.addEventListener(ev, function () {
    if (window.__pipaContato && window.__pipaVib) window.__pipaVib();
  }, {capture: true, passive: true});
});""", true)


## D-352: avisa a página (navegador) se as linhas estão encostadas: lá cada
## toque na tela dá o tique do iPhone na hora (só muda quando muda).
var _contato_avisado := false


func _contato_js(sim: bool) -> void:
	if sim == _contato_avisado or not OS.has_feature("web"):
		return
	_contato_avisado = sim
	if not _vib_js:
		_pulso_vibrar_preparar()
	JavaScriptBridge.eval("window.__pipaContato = %s" % ("true" if sim else "false"), true)


func _vibrar_por_quadro(delta: float) -> void:
	if not vibrar or _no_lobby or modo == null:
		_contato_js(false)
		return
	var eu := modo.you()
	# D-206: também no atrito (a sua linha encostando em outra), não só no relô
	var atrito := eu != null and eu.line != null and eu.line.contato_resta > 0.8
	var encostou := eu != null and not eu.cut and (atrito or modo._lacado(eu))
	_contato_js(encostou)
	if not encostou:
		_vib_t = 0.0
		return
	_vib_t -= delta
	if _vib_t <= 0.0:
		_vib_t = VIBRA_A_CADA
		_pulso_vibrar()


func _process(delta: float) -> void:
	# D-356: a câmera lenta do corte volta ao normal LOGO no começo do quadro
	# (estava no fim: se algo no meio falhasse, o jogo ficava a 30% da
	# velocidade e os bots pareciam parados)
	if Engine.time_scale < 1.0 and Time.get_ticks_msec() / 1000.0 > _lenta_ate:
		Engine.time_scale = 1.0
	_gravar_t += delta
	if _gravar_t >= GRAVAR_CADA_S:
		_gravar_t = 0.0
		_gravar_pendentes()
	_economia_por_quadro(delta)
	_vibrar_por_quadro(delta)
	# D-103: custo de desenho (chamadas, triângulos, objetos) para comparar
	# versões nas capturas do CI (o FPS de lá não vale: não tem placa de vídeo)
	_quadros_medidos += 1
	var t_som := Time.get_ticks_usec()
	_audio(delta)
	_medir_tempo("som", t_som)
	if _folhas != null and is_instance_valid(_folhas):
		var linhas: Array = []
		for fl in modo.world.flyers:
			if fl.line != null:
				linhas.append([fl.line.pos, fl.line.prev])
		var t_f := Time.get_ticks_usec()
		_folhas.call("passo", delta, linhas, Bairro.obstaculos.bolas, _camera.global_position)
		_medir_tempo("folhas", t_f)
	if _automatico and _quadros_medidos % 100 == 0 and _quadros_medidos <= 300:
		print("DESENHO quadro=%d chamadas=%d triangulos=%d objetos=%d memoria_video_mb=%.0f" % [_quadros_medidos,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	# D-082: quadros por segundo ao lado da versão (para ver se está travando)
	_fps_t += delta
	_tempo_quadros += delta
	_pior_quadro = maxf(_pior_quadro, delta)
	if _versao != null and _fps_t > 0.5:
		_fps_t = 0.0
		_resolucao_dinamica()
		# D-083: e onde vai o tempo de cada quadro, para achar o que trava
		var fis := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var logica := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var des := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		# D-165: médias (o "lógica" do Godot é o PIOR quadro do segundo): o
		# quadro inteiro, o jogo (o que este script mede), a física, e o resto
		# é desenhar + o navegador
		var q0 := maxf(_quadros, 1.0)
		var quadro_ms := _tempo_quadros / q0 * 1000.0
		var jogo_ms := 0.0
		for k0 in ["linhas", "bonecos", "vistas", "câmera", "textos", "tela", "folhas", "som", "trafego", "natureza"]:
			jogo_ms += int(_tempos.get(k0, 0)) / q0 / 1000.0
		var fisica_ms := int(_tempos.get("passo", 0)) / q0 / 1000.0
		_ajustar_avoadas(fisica_ms)
		_tempo_quadros = 0.0
		if not _no_lobby:
			_amostra_diag(Engine.get_frames_per_second(), quadro_ms, jogo_ms, fisica_ms)
		_versao.text = "PIPA BRASIL %s · build %s · %d fps · média: quadro %.0f ms = jogo %.1f + física %.1f + desenho/navegador %.1f · %d desenhos · pior lógica %.0f ms" % [ProjectSettings.get_setting("application/config/version", "?"), BuildInfo.COMMIT, Engine.get_frames_per_second(), quadro_ms, jogo_ms, fisica_ms, maxf(quadro_ms - jogo_ms - fisica_ms, 0.0), des, logica]
		# D-086: segunda linha com o detalhe (para o Lucas mandar no print)
		var q := maxf(_quadros, 1.0)
		var ps := maxf(_passos, 1.0)
		var det := "passos/quadro %.1f · passo %.1f ms" % [_passos / q, int(_tempos.get("passo", 0)) / ps / 1000.0]
		for k in modo.world.perfil:
			det += " · %s %.1f" % [String(k).get_slice(" ", 0), int(modo.world.perfil[k]) / ps / 1000.0]
		for no in [_trafego, _natureza]:
			if no != null and is_instance_valid(no):
				_tempos[String(no.name).to_lower()] = int(no.get("custo_us"))
				no.set("custo_us", 0)
		for k in ["linhas", "bonecos", "vistas", "câmera", "textos", "tela", "folhas", "som", "trafego", "natureza"]:
			det += " · %s %.1f" % [k, int(_tempos.get(k, 0)) / q / 1000.0]
		_versao.text += "\n" + det
		_tempos.clear()
		modo.world.perfil.clear()
		_passos = 0
		_quadros = 0
	_quadros += 1
	if _guardar_arg == 1 and modo.you() != null and modo.world.time > 2.5:
		# captura: uma avoada enroscada na sua linha (como em test_modo_livre)
		var eu_g: Flyer = modo.you()
		var av_g := modo.world.add_flyer(KiteDefinition.pipa_rio(), eu_g.kite.position + Vector3(2.0, -1.0, 3.0), 10.0)
		av_g.cut = true
		av_g.tag = -1
		av_g.caught_by = eu_g
		if _estilo_av_arg >= 0:
			_estilo_de[av_g] = Estilos.ESTILOS[_estilo_av_arg % Estilos.ESTILOS.size()]
		modo.world.combat.links.append({"avoada": av_g, "catcher": eu_g, "chain": av_g.line if av_g.line != null else eu_g.line, "idx": 1, "cchain": eu_g.line, "m": 1.0, "captured": false, "forca": 1.0})
		_guardar_arg = 2
	elif _guardar_arg == 2 and modo.world.time > 3.0:
		# a aparada chega na mão com a sua pipa ainda no alto (D-107)
		for l_g in modo.world.combat.links:
			if l_g["catcher"] == modo.you():
				l_g["m"] = (l_g["cchain"] as ParticleChain).rest_total()
		_guardar_arg = 3
	elif _guardar_arg == 3 and modo.world.time > 11.0:
		modo._recolher()   # e depois a sua, tirando do alto
		_guardar_arg = 4
	if _sentar_arg and _sentado.is_empty() and modo.world.time > 1.0 and _andador != null and not Bairro.cadeiras.is_empty():
		_sentar_arg = false
		var mais := 0
		var p0: Vector3 = modo.players[0]["base"]
		for k in Bairro.cadeiras.size():
			if (Bairro.cadeiras[k][0] as Vector3).distance_to(p0) < (Bairro.cadeiras[mais][0] as Vector3).distance_to(p0):
				mais = k
		_sentar(mais)
	if _largada_arg and _lanc_fase == 0 and modo.you_on_hand and modo.world.time > 1.0:
		if _pipa_arg >= 0 and _pipa_arg < Estilos.ESTILOS.size():
			modo.you_style = _pipa_arg   # D-151: captura com este desenho (as preferências salvas não valem aqui)
		if _busca_arg and _pilha.is_empty() and _laje_do_jogador() >= 0:
			# D-149: captura da busca: uma pipa do mesmo desenho no canto da laje
			var vb: Node3D = KiteView.new()
			add_child(vb)
			vb.call("construir", modo.kite_for(modo.you_style), _estilo_meu())
			vb.global_transform = _guardar_canto(0, _laje_do_jogador())
			_pilha.append({"v": vb, "rab": {}, "def": modo.kite_for(modo.you_style), "estilo_i": modo.you_style})
		_colocar_no_alto_animado()   # captura: coloca no alto sozinho
	var tq := Time.get_ticks_usec()
	_ver_toque_pendente()
	_andar(delta)
	_roupas(delta)
	_atualizar_amarrar(delta)
	_atualizar_arrebentar(delta)   # D-221
	_animar_bonecos(delta)
	_animar_moleques(delta)   # D-329
	_xepeiros_guardam(delta)   # D-331
	_atualizar_letreiros()   # D-329
	tq = _medir_tempo("bonecos", tq)
	if _no_lobby and _titulo_pipa != null:
		_titulo_pipa.queue_redraw()
	# Velocidade da mão a partir do deslizar deste quadro.
	var altura := maxf(1.0, get_viewport().get_visible_rect().size.y)
	var alvo := (_dy_quadro / altura) * LINHA_POR_TELA / maxf(delta, 1e-3)
	alvo = alvo if not _dedos.is_empty() else 0.0
	if _dedo_puxar != -99 and alvo > -0.3:
		alvo = maxf(alvo, PUXAR_BOTAO_VEL)   # D-235: segurando o PUXAR
	# D-104: puxada lisa — o dedo chega aos pulos (toques do iPhone fora do
	# ritmo dos quadros, e o dedo sobe entre uma braçada e outra); a mão
	# segue puxando no embalo, sem trancos na pipa.
	_puxada = suavizar_puxada(_puxada, alvo, delta)
	_velocidade_mao = alvo if alvo < -0.3 else _puxada.y
	_dy_quadro = 0.0

	tq = Time.get_ticks_usec()
	_interp_aplicar()   # D-323: desenha entre o passo anterior e o atual
	_atualizar_vistas()
	_guardar_passo(delta)
	tq = _medir_tempo("vistas", tq)
	_posicionar_camera(false)
	if _camera_fixa_ligada:
		_camera.global_transform = _camera_fixa
	_atualizar_maos(modo.you(), delta)
	_atualizar_bobina(delta)   # D-309
	_atualizar_carretilha_3d(delta)   # D-204
	tq = _medir_tempo("câmera", tq)
	_linhas.set("camera_position", _camera.global_position)
	# D-240: linha de 1,2 pixel (era 2): fina como a do Manda Busca
	_linhas.set("min_width_per_meter", LINHA_PIXELS * 2.0 * tan(deg_to_rad(_camera.fov * 0.5)) / altura)
	_linhas.call("limpar")
	if _no_bolinha != null:
		_no_bolinha.visible = false
	_frustum = _camera.get_frustum()   # D-360: só desenha linha e rabiola que aparecem na tela
	for f in modo.world.flyers:
		var fl: Flyer = f
		if _tomadas.has(fl):
			continue   # D-106: está sendo guardada (a animação desenha o nó)
		var cor: Color = CORES[fl.tag % CORES.size()] if fl.tag >= 0 else Color(0.85, 0.85, 0.85)
		if fl.tag == 0:
			cor = Estilos.LINHAS[modo.you_line]["cor"]   # a linha que você escolheu
			# D-355: a avoada que você pegou pela linha continua com a cor DELA
			# (pegou a verde: é verde até você avoar com ela ou perder tudo)
			var tipo_av := _tipo_da_avoada_na_mao(fl)
			if tipo_av >= 0 and tipo_av < Estilos.LINHAS.size():
				_cor_de[fl] = Estilos.LINHAS[tipo_av]["cor"]
			else:
				_cor_de[fl] = cor   # D-328: a sua avoada também mantém a cor (ficava branca)
		elif fl.tag > 0:
			# D-352: a cor da linha que o bot usa (o Lucas: "todos os bots
			# usam ou a linha vermelha ou azul" — era a cor da turma, D-334)
			if fl.line_kind >= 0 and fl.line_kind < Estilos.LINHAS.size():
				cor = Estilos.LINHAS[fl.line_kind]["cor"]
			_cor_de[fl] = cor   # D-139: a avoada continua com a cor da linha do dono
		elif _cor_de.has(fl):
			cor = _cor_de[fl]
		# D-328: os pedaços que caem (linha cortada de novo, fatiada) levam a cor
		if fl.line != null:
			fl.line.marca = cor
		if fl.trailing_line != null:
			fl.trailing_line.marca = cor
		if fl.line != null and fl.tag == 0 and _linha_com_no(fl, cor):
			pass
		elif fl.line != null and fl.tag == 0 and _saida_t < SAIDA_DA_MAO:
			pass   # D-176: a pipa ainda saindo da mão (a linha aparece quando ela chega)
		elif fl.line != null and fl.tag != 0 and not _na_tela(fl.line.pos):
			pass   # D-360: a linha do rival fora da tela (atrás de você, de lado) não é desenhada
		elif fl.line != null:
			# D-142: linha de rival longe (mais de 50 m da câmera até a pipa):
			# desenha só pelos pontos da física (sem pontos extras de curva)
			var suave_l := 4 if fl.tag == 0 else (2 if fl.kite.position.distance_squared_to(_camera.global_position) < 2500.0 else 1)
			var cores_l: Array = Estilos.LINHAS[modo.you_line].get("cores", []) if fl.tag == 0 else []
			if fl.tag > 0 and suave_l >= 2 and fl.line_kind >= 0 and fl.line_kind < Estilos.LINHAS.size():
				cores_l = Estilos.LINHAS[fl.line_kind].get("cores", [])   # D-352: a linha de 2–3 cores do bot (de perto)
			_linhas.call("desenhar_cadeia", _linha_visual(_linha_da_mao(fl.line.pos) if fl.tag == 0 else fl.line.pos), cor.lerp(Color(1.0, 0.1, 0.05), clampf(fl.line.max_wear() / fl.line.strength, 0.0, 1.0)), 0.0012, 1.0, suave_l, cores_l if cores_l.size() > 1 and fl.line.max_wear() < 0.3 * fl.line.strength else [])
		if fl.trailing_line != null and _na_tela(fl.trailing_line.pos):
			_linhas.call("desenhar_cadeia", _linha_visual(_sem_vs(fl.trailing_line.pos)), cor, 0.0012)
		if fl.holding > 0 and not fl.cut:
			_desenhar_voltas(fl)
		if fl.tail != null and not fl.kite.definition.tail_hidden:
			# Rabiola: o barbante fininho e as fitinhas coloridas (D-043).
			var estilo: Dictionary = _estilo_de.get(fl, Estilos.ESTILOS[0])
			# D-133: de volta às fitinhas (o Lucas prefere a rabiola de fitinhas)
			# D-142: de longe (mais de 70 m) o barbante e as fitinhas são menores
			# que um ponto da tela: não desenha
			# D-211: até 160 m (a rabiola de 15 m se vê de longe: a aparada lá
			# longe aparecia sem rabiola); presa numa linha, sempre
			var d2_r := fl.kite.position.distance_squared_to(_camera.global_position)
			if (fl.tag == 0 or d2_r < 25600.0 or fl.caught_by != null) and (fl.tag == 0 or _na_tela(fl.tail.pos, 1.0)):
				var rab_pts := rabiola_no_desenho(fl.kite, fl.tail.pos, KiteView.escala_de(estilo))   # D-354
				_linhas.call("desenhar_cadeia", rab_pts, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 4 if fl.tag == 0 else (2 if d2_r < 4900.0 else 1))   # D-150: barbante da rabiola mais liso
				var fitas: Array = estilo["fitas"]
				var fita_larga := false
				if fl.tag == 0 and economia.rabiola > 0 and economia.rabiola < Estilos.RABIOLAS.size():
					fitas = Estilos.RABIOLAS[economia.rabiola]["cores"]   # D-181: a rabiola comprada
					fita_larga = bool(Estilos.RABIOLAS[economia.rabiola].get("fita", false))
				if fita_larga:
					_linhas.call("desenhar_rabiola", rab_pts, fitas, Time.get_ticks_msec() / 1000.0, fl.kite.velocity.length())   # D-216
				else:
					_linhas.call("desenhar_fitinhas", rab_pts, fitas, Time.get_ticks_msec() / 1000.0)
	_desenhar_soltos()
	_desenhar_marimba()   # D-320
	if _tutorial != null and is_instance_valid(_tutorial):
		_tutorial.call("passo", get_process_delta_time(), not _no_lobby and not perfil_aberto and not get_tree().paused)
	_atualizar_recarga(get_process_delta_time())   # D-323 (depois de limpar as linhas)
	if _primeira_pessoa and _maos != null and _maos.visible and _pipa_mao != null and _pipa_mao.visible and not _buscando():
		# D-089: na largada, a linha vai da mão até o cabresto da pipa na mão
		var tp := _pipa_mao.global_transform
		var cabresto := tp * (_pipa_mao.call("ponto_do_no") as Vector3)   # D-255: cabresto curto
		var pts := PackedVector3Array([_camera.global_transform * (_maos.call("ponto_mao", "d") as Vector3)])
		# D-091: o nó no cabresto — as voltas da linha vão aparecendo enquanto amarra
		var voltas := 3.0 if _lanc_fase != 1 else clampf(_t_amarrar() / LARGADA_AMARRAR, 0.0, 1.0) * 3.0
		var n := int(voltas * 10.0)
		for k in n:
			var a := float(k) / 10.0 * TAU
			pts.append(cabresto + tp.basis * Vector3(cos(a) * 0.0022, sin(a) * 0.0022, -0.0015 + 0.001 * float(k) / 10.0))   # D-217: nó apertado, uma bolinha (era um anel de 1,8 cm)
		pts.append(cabresto)
		_linhas.call("desenhar_cadeia", pts, Estilos.LINHAS[modo.you_line]["cor"], 0.0012, 1.0, 1)
	if _guardar_ativo() and int(_guardando["fase"]) <= 2 and is_instance_valid(_guardando["v"]):
		# D-106: as voltas da linha (ou da rabiola) no cabresto vão sumindo
		var gv: Node3D = _guardando["v"]
		var tp2 := gv.global_transform
		var cab2 := tp2 * (_guardando["def"] as KiteDefinition).tow_point
		var resta := 1.0 if int(_guardando["fase"]) == 1 else 1.0 - clampf(float(_guardando["t"]) / GUARDAR_TIRAR, 0.0, 1.0)
		var pts2 := PackedVector3Array()
		var n2 := int(30.0 * resta)
		for k in n2:
			var a2 := float(k) / 10.0 * TAU
			pts2.append(cab2 + tp2.basis * Vector3(cos(a2) * 0.0025, sin(a2) * 0.0025, -0.0015 + 0.001 * float(k) / 10.0))   # D-217
		if n2 > 1:
			# a ponta solta pendurada
			pts2.append(pts2[pts2.size() - 1] + Vector3(0.0, -0.25 * resta, 0.0))
			var cor2: Color = Estilos.LINHAS[modo.you_line]["cor"] if bool(_guardando["sua"]) else (Color(0.95, 0.95, 0.95) if bool(_guardando["rabiola"]) else Color(0.85, 0.85, 0.85))
			_linhas.call("desenhar_cadeia", pts2, cor2, 0.003 if bool(_guardando["rabiola"]) else 0.0012, 1.0, 1)
	_desenhar_rabiolas_guardadas(delta)
	_interp_restaurar()   # D-323: a física continua do estado de verdade
	tq = _medir_tempo("linhas", tq)
	var eu := modo.you()
	_tratar_acontecimentos()
	_efeitos_por_quadro(eu, delta)
	var agora_real := Time.get_ticks_msec() / 1000.0
	_banner.visible = agora_real < _banner_ate
	if eu != null:
		_giro_carretilha += eu.input.haul_speed * delta * 3.0
	_painel_mao.visible = _no_veiculo == null and modo.you_on_hand and not _no_lobby and not _selecao.visible and _lanc_fase == 0 and not _guardar_ativo() and _guardar_fila.is_empty()
	# D-164: a tela de escolha cobre tudo: não desenha o 3D atrás dela (o jogo
	# continua; só não gasta a placa de vídeo com o que ninguém vê)
	get_viewport().disable_3d = _selecao.visible and _selecao.modulate.a > 0.99
	# D-171: com o 3D escondido, trânsito, pedestres e bichos também param (a
	# física das pipas continua: o jogo não pausa)
	var mundo_visivel := not get_viewport().disable_3d
	for no_v in [_trafego, _natureza]:
		if no_v != null and is_instance_valid(no_v) and no_v.is_processing() != mundo_visivel:
			no_v.set_process(mundo_visivel)
	if modo.you_on_hand:
		_atualizar_painel_mao()
	tq = Time.get_ticks_usec()
	_atualizar_textos(eu)
	_sobreposicao.queue_redraw()
	_medir_tempo("textos", tq)
	_emotes_por_quadro()   # D-354


func _atualizar_vistas() -> void:
	_saida_t += minf(get_process_delta_time(), 0.05)   # D-327: um quadro longo não pula a saída da mão
	for g in modo.take_guardar():
		_tomar(g[0], bool(g[1]), bool(g[2]), g.size() > 3 and bool(g[3]))
	for e in modo.take_moleque_eventos():   # D-331: o xepeiro pegou: a vista vai para a animação dele
		if String(e["tipo"]) != "guardar":
			continue
		if e.has("bot"):
			var ib := int(e["bot"])   # D-332: o bot do chão também
			if ib < _corpos.size():
				_xepeiro_tomar("b%d" % ib, _corpos[ib], e["av"])
		elif int(e["k"]) < _moleques_corpos.size():
			_xepeiro_tomar("m%d" % int(e["k"]), _moleques_corpos[int(e["k"])], e["av"])
	# D-188: a sua pipa no alto nunca fica com a vista presa na animação de
	# guardar (a vista parava no céu e a linha e a rabiola sumiam). Se uma
	# avoada que ia ser guardada virou a sua (pegou pela linha e deu o nó),
	# a vista volta para a física.
	var eu_v := modo.you()
	if eu_v != null and not eu_v.cut and _tomadas.has(eu_v):
		_devolver_vista(eu_v)
	var vivos := {}
	for f in modo.world.flyers:
		var fl: Flyer = f
		vivos[fl] = true
		if _tomadas.has(fl):
			continue
		if not _vistas.has(fl):
			var v: Node3D = KiteView.new()
			add_child(v)
			var estilo: Dictionary = Estilos.ESTILOS[int(modo.players[fl.tag].get("style", 0))] if fl.tag >= 0 else Estilos.ESTILOS[0]
			if fl.tag == 0 and int(modo.players[0].get("style", 0)) == modo.you_style:
				estilo = _estilo_meu()   # D-334: a pipa que você montou
			if modo.raras.has(fl):
				estilo = Estilos.ESTILOS[int(modo.raras[fl])]   # D-329: a pipa rara
			_estilo_de[fl] = estilo
			_raridade_de[fl] = Economia.raridade(_indice_do_estilo(estilo))   # D-333
			v.call("construir", fl.kite.definition, estilo)
			_vistas[fl] = v
		(_vistas[fl] as Node3D).call("atualizar", fl.kite)
		_bot_saindo_da_mao(fl, _vistas[fl] as Node3D)   # D-323
		if _saida_t < SAIDA_DA_MAO and fl == modo.you():
			# D-176: saindo da mão: o desenho vai da mão até a pipa da física
			var vs: Node3D = _vistas[fl]
			var u := smoothstep(0.0, 1.0, _saida_t / SAIDA_DA_MAO)
			vs.global_transform = _saida_de.interpolate_with(vs.global_transform, u)
		var carga_v := _carga_suave(fl, get_process_delta_time())
		if fl.tag >= 0 and fl.tag < modo.players.size() and bool(modo.players[fl.tag].get("sub", false)):
			# D-206: subindo, cada toque dá uma murchada na pipa
			carga_v = maxf(carga_v, 0.9 * exp(-fl.tenteio_age * 4.0))
		elif not fl.cut and fl.tenteio_age < 0.6:
			# D-216: em todo desbique/tenteio a pipa enverga no tranco (como no
			# vídeo que o Lucas mandou) e volta
			# D-227: o Lucas quer a murchada do vídeo do Manda Busca em cada
			# tenteio: murcha rápido no tranco (0,1 s) e volta (era 0,45 de leve)
			var a_t := fl.tenteio_age
			var murcha := (a_t / 0.1) if a_t < 0.1 else exp(-(a_t - 0.1) * 5.0)
			carga_v = maxf(carga_v, 0.8 * murcha)
		if fl.tag == 0 and not fl.cut and fl.line != null:
			# D-355: nos últimos metros até a mão, a pipa já não enverga (a mão
			# segura ela reta, não a linha esticada)
			carga_v *= smoothstep(1.5, 5.0, fl.line.rest_total())
		(_vistas[fl] as Node3D).call("envergar", carga_v, clampf(fl.kite.roll_angle() / deg_to_rad(20.0), -1.0, 1.0), get_process_delta_time())
	for fl in _vistas.keys():
		if not vivos.has(fl):
			if not _tomadas.has(fl):
				(_vistas[fl] as Node).queue_free()
			_vistas.erase(fl)
			_estilo_de.erase(fl)
			_raridade_de.erase(fl)
			_cor_de.erase(fl)
			_tensao_base.erase(fl)   # D-164: guardava a pipa removida para sempre
			_som_cortadas.erase(fl)
	for fl in _tomadas.keys():
		if not vivos.has(fl):
			_tomadas.erase(fl)


## D-159/D-160: quanto a pipa está sendo forçada agora (0..1), para ela
## envergar: a linha esticando além do normal daquela hora (puxada, puxão),
## um pouco com vento forte, e o tranco do desbico e do tenteio. Só desenho:
## lê a física, não muda nada nela. `base` é a força normal (média lenta).
static func carga_da_pipa(fl: Flyer, base: float) -> float:
	if fl.cut:
		return 0.0
	var t := fl.tension
	var c := clampf((t - 1.5) / 10.0, 0.0, 0.35)
	c += clampf((t - base) / (0.5 * base + 1.0), 0.0, 1.0)
	# D-166: o tranco do tenteio aparece mais (também na subida, quando o
	# pipeiro tenteia para ela ganhar altura)
	if fl.kite.spin_mode == KiteBody.SpinMode.SPIN_KICK or fl.tenteio_age < 0.4:
		c += 0.8
	if fl.kite.lunge > 0.0:
		c += 0.3
	return clampf(c, 0.0, 1.0)


## D-160: força normal da linha de cada pipa (média de ~3 s), para a puxada
## aparecer como envergada mesmo com vento fraco.
var _tensao_base := {}


func _carga_suave(fl: Flyer, delta: float) -> float:
	var b := float(_tensao_base.get(fl, fl.tension))
	var c := carga_da_pipa(fl, b)
	_tensao_base[fl] = lerpf(b, fl.tension, 1.0 - exp(-delta / 3.0))
	return c


## D-361: a rabiola que a pipa tem AGORA, para a animação de enrolar. O Lucas:
## "mesmo com a rabiola decepada o personagem fazia a animação de enrolar; com
## um pedacinho fazia bugado, lento". A conta usava o comprimento da rabiola
## inteira (de fábrica) dividido pelos pontos que sobraram: com 2 pontos dava
## um "segmento" de 20 m, e enrolava 2 s mesmo sem nada. Agora: o comprimento
## de verdade do que sobrou (repouso da física); sem rabiola (menos de
## RAB_MINIMA m), não tem o que enrolar; o tempo de enrolar acompanha o
## tamanho (o pedaço curto enrola rápido).
const RAB_MINIMA := 0.6     ## m: menos que isso é só o nó (nada para enrolar)
const RAB_DUR_MIN := 0.35   ## s: o pedacinho mais curto ainda dá uma volta


## [comprimento de verdade da rabiola (m), tempo de enrolar (s)]; [0, 0] sem rabiola.
static func rab_tamanho(fl: Flyer) -> Array:
	if fl.tail == null or fl.kite.definition.tail_hidden or fl.tail.size() < 2:
		return [0.0, 0.0]
	var comp := 0.0
	for r in fl.tail.rest:
		comp += r
	if comp < RAB_MINIMA:
		return [0.0, 0.0]
	var inteira := maxf(fl.kite.definition.tail_length, 0.01)
	return [comp, maxf(ENROLAR * clampf(comp / inteira, 0.0, 1.0), RAB_DUR_MIN)]


func _rab_da_pipa(fl: Flyer) -> Dictionary:
	var tam := rab_tamanho(fl)
	var comp := float(tam[0])
	if comp <= 0.0:
		return {}
	var est: Dictionary = _estilo_de.get(fl, Estilos.ESTILOS[0])
	var cc: Array = KiteView.contorno(fl.kite.definition, est)
	return {"p": fl.tail.pos.duplicate(), "q": fl.tail.pos.duplicate(),
		"seg": comp / float(fl.tail.size() - 1), "cores": est["fitas"], "enrola": 0.0,
		"sup": cc[1], "inf": cc[2], "topo": cc[0], "base": cc[3], "voltas": 0, "tow": fl.kite.definition.tow_point, "escala": KiteView.escala_de(est),
		"dur": float(tam[1]), "comp": comp}


## D-106: a vista desta pipa passa para a animação de guardar.
func _tomar(fl: Flyer, rabiola: bool, sua: bool, xepa := false) -> void:
	if _tomadas.has(fl) or not _vistas.has(fl):
		return
	var v: Node3D = _vistas[fl]
	_tomadas[fl] = true
	# D-123: a rabiola continua (pega os pontos da física na hora) e a pipa
	# vem de onde estava, puxada pela linha (sem pular)
	var rab := _rab_da_pipa(fl)   # D-361
	var item := {"v": v, "def": fl.kite.definition, "rabiola": rabiola, "sua": sua, "origem": v.global_transform, "rab": rab, "xepa": xepa,
		"cor": _cor_de.get(fl, Color(0.85, 0.85, 0.85)),   # D-328: a linha chega com a cor dela
		"estilo_i": _indice_do_estilo(_estilo_de.get(fl, Estilos.ESTILOS[0]))}
	if sua:
		_vista_sua_vindo = v
	elif not xepa and _vista_sua_vindo != null and is_instance_valid(_vista_sua_vindo):
		# D-150: a aparada vem presa na sua (na rabiola ou na linha), logo abaixo
		item["presa_em"] = _vista_sua_vindo
	_guardar_fila.append(item)


## D-188: tira a pipa da fila de guardar (ou da animação em curso) e devolve
## a vista dela para a física.
func _devolver_vista(fl: Flyer) -> void:
	var v: Node3D = _vistas.get(fl)
	for item in _guardar_fila.duplicate():
		if item.get("v") == v:
			_guardar_fila.erase(item)
	if not _guardando.is_empty() and _guardando.get("v") == v:
		_guardando = {}
		_andar_forcado = Vector2.ZERO
	if _vista_sua_vindo == v:
		_vista_sua_vindo = null
	_tomadas.erase(fl)


## D-118: pode andar agora? (não no início, na escolha, na largada nem guardando)
func _pode_andar() -> bool:
	# D-121: com a pipa no alto o joystick, o pulo e o mini mapa somem (os
	# dedos são da pipa)
	var eu := modo.you() if modo != null else null
	if eu != null and not eu.cut:
		return false
	if _no_veiculo != null:
		return false   # D-127: dirigindo (o joystick dirige)
	return not _no_lobby and _lanc_fase == 0 and not _guardar_ativo() and _guardar_fila.is_empty() \
		and (_selecao == null or not _selecao.visible) and Bairro.solidos != null and _sentado.is_empty()


# ---------------- D-127: bicicleta, moto e carro ----------------

var _celular := false
var _trafego: Node3D
var _natureza: Node3D
var _folhas: Node3D   ## D-136: folhas que caem quando a linha raspa na copa
var _no_veiculo: Node3D
var _botao_veiculo: Button
var _botoes_dirigir: Array = []
var _dirigindo := {"esq": false, "dir": false, "freio": false, "acel": false}


func _criar_botao_veiculo(raiz: Control) -> void:
	_botao_veiculo = Button.new()
	_botao_veiculo.name = "Veiculo"
	_botao_veiculo.focus_mode = Control.FOCUS_NONE
	_botao_veiculo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_botao_veiculo.offset_left = -170.0
	_botao_veiculo.offset_right = -40.0
	_botao_veiculo.offset_top = -420.0
	_botao_veiculo.offset_bottom = -350.0
	_botao_veiculo.add_theme_font_size_override("font_size", 18)
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.05, 0.1, 0.2, 0.55)
	e.set_corner_radius_all(18)
	e.border_color = Color(1.0, 0.84, 0.22, 0.8)
	e.set_border_width_all(3)
	_botao_veiculo.add_theme_stylebox_override("normal", e)
	_botao_veiculo.add_theme_stylebox_override("hover", e)
	var e2 := e.duplicate() as StyleBoxFlat
	e2.bg_color = Color(1.0, 0.84, 0.22, 0.5)
	_botao_veiculo.add_theme_stylebox_override("pressed", e2)
	_botao_veiculo.add_to_group("botao_livre")
	_botao_veiculo.visible = false
	_estilo_botao_hud(_botao_veiculo, Color(1.0, 0.84, 0.22), 18)   # D-338: no mesmo estilo dos outros
	for st_v in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		(_botao_veiculo.get_theme_stylebox(st_v) as StyleBoxFlat).set_corner_radius_all(22)
	_botao_veiculo.pressed.connect(_entrar_ou_sair)
	raiz.add_child(_botao_veiculo)
	# D-133: controles de direção na tela (como nos jogos de celular):
	# ◀ ▶ embaixo à esquerda; freio ▼ e acelerador ▲ embaixo à direita
	_botoes_dirigir.clear()
	for bd in [["esq", "◀", Control.PRESET_BOTTOM_LEFT, 30.0], ["dir", "▶", Control.PRESET_BOTTOM_LEFT, 160.0],
			["freio", "▼", Control.PRESET_BOTTOM_RIGHT, -250.0], ["acel", "▲", Control.PRESET_BOTTOM_RIGHT, -130.0]]:
		var b := Button.new()
		b.name = "Dirigir_" + String(bd[0])
		# D-138: seta desenhada (a fonte do celular não tem ◀ ▶ ▲ ▼: aparecia um quadradinho)
		b.text = ""
		var seta := Polygon2D.new()
		var pontas := {"esq": [Vector2(30, 55), Vector2(75, 28), Vector2(75, 82)],
			"dir": [Vector2(80, 55), Vector2(35, 28), Vector2(35, 82)],
			"acel": [Vector2(55, 28), Vector2(28, 78), Vector2(82, 78)],
			"freio": [Vector2(55, 82), Vector2(28, 32), Vector2(82, 32)]}
		seta.polygon = PackedVector2Array(pontas[String(bd[0])])
		seta.color = Color(1, 1, 1, 0.9)
		b.add_child(seta)
		b.focus_mode = Control.FOCUS_NONE
		b.set_anchors_preset(bd[2])
		b.offset_left = float(bd[3])
		b.offset_right = float(bd[3]) + 110.0
		b.offset_top = -150.0
		b.offset_bottom = -40.0
		b.add_theme_font_size_override("font_size", 40)
		var est := StyleBoxFlat.new()
		est.bg_color = Color(0.05, 0.08, 0.14, 0.35)
		est.set_corner_radius_all(55)
		est.border_color = Color(1, 1, 1, 0.55)
		est.set_border_width_all(3)
		b.add_theme_stylebox_override("normal", est)
		b.add_theme_stylebox_override("hover", est)
		var est2 := est.duplicate() as StyleBoxFlat
		est2.bg_color = Color(0.35, 0.85, 1.0, 0.45)
		b.add_theme_stylebox_override("pressed", est2)
		b.add_to_group("botao_livre")
		b.visible = false
		var chave: String = bd[0]
		b.button_down.connect(func() -> void: _dirigindo[chave] = true)
		b.button_up.connect(func() -> void: _dirigindo[chave] = false)
		raiz.add_child(b)
		_botoes_dirigir.append(b)


# ---------------- D-150: sentar nas cadeiras da laje ----------------

var _sentado := {}   ## {"i": índice em Bairro.cadeiras, "pos": onde senta, "frente": para onde olha}


## Cadeira a até 1,3 m do pipeiro (no mesmo piso), ou -1.
func _cadeira_perto() -> int:
	if _andador == null:
		return -1
	var p: Vector3 = modo.players[0]["base"]
	var melhor := -1
	var menor := 1.3
	for k in Bairro.cadeiras.size():
		var c: Vector3 = Bairro.cadeiras[k][0]
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		if d < menor and absf(c.y - p.y) < 0.6:
			menor = d
			melhor = k
	return melhor


func _sentar(k: int) -> void:
	var c: Vector3 = Bairro.cadeiras[k][0]
	var giro: float = Bairro.cadeiras[k][1]
	var frente := Basis(Vector3.UP, giro) * Vector3(0.0, 0.0, 1.0)   # a frente do modelo da cadeira
	_sentado = {"i": k, "pos": c - frente * 0.04, "frente": frente, "volta": modo.players[0]["base"]}
	_olhar_yaw = rad_to_deg(atan2(-frente.x, -frente.z))
	_olhar_pitch = -8.0
	_avisar("Sentou. Toque em LEVANTAR para sair.")


func _levantar() -> void:
	if _sentado.is_empty():
		return
	var volta: Vector3 = _sentado["volta"]
	_sentado = {}
	_corpos[0].set("montado_pes", [])
	_corpos[0].set("abaixar", 0.0)
	if _andador != null:
		_andador.teleportar(volta)
	modo.players[0]["base"] = volta


## O corpo sentado: quadril no assento, pés no chão na frente, mãos nos
## joelhos; a cabeça olha para onde a câmera olha.
func _pose_sentado(corpo: Node3D, dt: float) -> void:
	var pos: Vector3 = _sentado["pos"]
	var fr: Vector3 = _sentado["frente"]
	var lado := Vector3(-fr.z, 0.0, fr.x)
	modo.players[0]["base"] = pos
	corpo.position = pos
	corpo.rotation.y = atan2(-fr.x, -fr.z)
	corpo.set("abaixar", 0.47)
	corpo.set("montado_pes", [pos + fr * 0.5 - lado * 0.15 + Vector3(0.0, 0.09, 0.0), pos + fr * 0.5 + lado * 0.15 + Vector3(0.0, 0.09, 0.0)])   # [esquerdo, direito]
	corpo.call("atualizar", pos + fr * 0.38 + lado * 0.18 + Vector3(0.0, 0.55, 0.0), pos + fr * 20.0 + Vector3(0.0, 1.1, 0.0), 0.0, dt)


var _dirigir_arg := ""
var _escolha_linha_arg := false


func _capturar_dirigindo() -> void:
	if _trafego == null:
		return
	for v in _trafego.get("estacionados"):
		if String((v as Node3D).get("tipo")) == _dirigir_arg:
			if _andador == null:
				_andador = Andador.new(Bairro.solidos, modo.players[0]["base"])
			var p: Vector3 = (v as Node3D).position + Vector3(1.0, 0.0, 0.0)
			p.y = Bairro.solidos.chao(p.x, p.z, 0.5)
			_andador.teleportar(p)
			modo.players[0]["base"] = p
			_entrar_ou_sair()
			break


func _veiculo_perto() -> Node3D:
	if _trafego == null or _andador == null:
		return null
	return _trafego.call("veiculo_perto", _andador.pos) as Node3D


func _entrar_ou_sair() -> void:
	if not _sentado.is_empty():
		_levantar()
		return
	if _no_veiculo != null:
		_sair_do_veiculo()
		return
	if not _pode_andar():
		return
	var v := _veiculo_perto()
	if v == null:
		var c := _cadeira_perto()
		if c >= 0:
			_sentar(c)
		return
	_no_veiculo = v
	v.set("com_jogador", true)
	v.set("parado_na_rua", false)
	var tipo := String(v.get("tipo"))
	_avisar("Dirigindo: joystick para frente acelera, para trás freia e dá ré; para os lados vira." if tipo == "carro" else "Pedalando: joystick para frente anda, para trás freia; para os lados vira." if tipo == "bicicleta" else "Pilotando: joystick para frente acelera, para trás freia; para os lados vira.")


func _sair_do_veiculo() -> void:
	var v := _no_veiculo
	_no_veiculo = null
	if v == null:
		return
	v.set("com_jogador", false)
	v.set("parado_na_rua", true)
	v.call("primeira_pessoa", false)
	v.set("v", 0.0)
	# desce do lado (esquerdo, direito ou atrás), num lugar livre e no chão
	var fr: Vector3 = v.call("frente")
	var lado := Vector3(-fr.z, 0.0, fr.x)
	var largura := 1.35 if String(v.get("tipo")) == "carro" else 0.8
	for off in [-lado * largura, lado * largura, -fr * 2.6, fr * 2.6]:
		var p: Vector3 = v.position + off
		p.y = Bairro.solidos.chao(p.x, p.z, 0.5) if Bairro.solidos != null else 0.0
		if Bairro.solidos == null or not Bairro.solidos.dentro_de_algo(p, Andador.RAIO, Andador.ALTURA):
			_andador.teleportar(p)
			break
	modo.players[0]["base"] = _andador.pos
	if not _corpos.is_empty():
		_corpos[0].visible = true
		_corpos[0].set("montado_pes", [])
		_corpos[0].rotation = Vector3(0.0, v.rotation.y, 0.0)


func _veiculos(delta: float) -> void:
	if _trafego == null:
		return
	_trafego.set("camera", _camera)
	_trafego.set("jogador_veiculo", _no_veiculo)
	if _andador != null:
		_trafego.set("jogador_pos", _andador.pos if _no_veiculo == null else Vector3(9999, 0, 9999))
	if _natureza != null:
		_natureza.set("camera", _camera)
	if _botao_veiculo != null:
		var perto := _veiculo_perto() if _no_veiculo == null and _pode_andar() else null
		var cadeira := _cadeira_perto() if perto == null and _no_veiculo == null and _pode_andar() else -1
		_botao_veiculo.visible = _no_veiculo != null or perto != null or cadeira >= 0 or not _sentado.is_empty()
		if not _sentado.is_empty():
			_botao_veiculo.text = "LEVANTAR"
		elif _no_veiculo != null:
			_botao_veiculo.text = "SAIR" if String(_no_veiculo.get("tipo")) == "carro" else "DESCER"
		elif perto != null:
			_botao_veiculo.text = "ENTRAR" if String(perto.get("tipo")) == "carro" else "MONTAR"
		elif cadeira >= 0:
			_botao_veiculo.text = "SENTAR"
	for b in _botoes_dirigir:
		(b as Button).visible = _no_veiculo != null
	if _no_veiculo == null:
		for k in _dirigindo:
			_dirigindo[k] = false
		return
	var j := Vector2.ZERO
	if _joy != null:
		j = _joy.valor()
	# botões de direção (somam com o joystick)
	var bx := float(_dirigindo["dir"]) - float(_dirigindo["esq"])
	var by := float(_dirigindo["freio"]) - float(_dirigindo["acel"])
	if bx != 0.0 or by != 0.0:
		j = Vector2(clampf(j.x + bx, -1.0, 1.0), clampf(j.y + by, -1.0, 1.0))
	var kx := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var ky := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	if kx != 0.0 or ky != 0.0:
		j = Vector2(kx, ky)
	if _andar_arg != Vector2.ZERO:
		j = _andar_arg
	_no_veiculo.call("dirigir", -j.y, j.x, delta, Bairro.solidos, _trafego.call("todos_veiculos"))
	var v := _no_veiculo
	var chao := Vector3(v.position.x, Bairro.chao_y(v.position.x, v.position.z), v.position.z)   # D-152
	if _andador != null:
		_andador.teleportar(chao)
	modo.players[0]["base"] = chao
	if not _corpos.is_empty():
		var c: Node3D = _corpos[0]
		var tipo := String(v.get("tipo"))
		if tipo == "carro":
			c.visible = false   # dentro do carro
		else:
			c.visible = true
			var assento: Vector3 = v.call("assento")
			c.global_position = assento - v.global_basis.y * 0.93
			c.global_rotation = v.global_rotation
			c.set("montado_pes", v.call("pes"))
			c.call("atualizar", v.call("guidao"), assento + (v.call("frente") as Vector3) * 20.0, 0.0, delta)


func _camera_veiculo(imediato: bool) -> void:
	var v := _no_veiculo
	var fr: Vector3 = v.call("frente")
	var tipo := String(v.get("tipo"))
	var quer: Transform3D
	v.call("primeira_pessoa", _primeira_pessoa)
	if _primeira_pessoa:
		var olho: Vector3 = v.global_transform * Vector3(-0.38, 1.22, 0.12) if tipo == "carro" else (v.call("assento") as Vector3) + Vector3(0.0, 0.75, 0.0) + fr * 0.25
		# D-138: na bicicleta e na moto, o olho é o da cabeça do pipeiro (que é
		# escondida da câmera, como andando): a cabeça não tampa mais a visão
		if tipo != "carro" and not _corpos.is_empty() and _corpos[0].has_method("olho"):
			olho = (_corpos[0].call("olho") as Vector3) + Vector3(0.0, 0.07, 0.0) + fr * 0.2
		quer = Transform3D(Basis.looking_at(fr + Vector3(0.0, -0.08, 0.0), Vector3.UP), olho)
	else:
		# D-139: um pouco mais longe e mais alto na moto/bicicleta (o pipeiro não
		# tampa a rua) e a câmera anda junto (só a direção é suavizada: antes ela
		# ficava para trás ao acelerar e o corpo enchia a tela)
		var dist := 6.0 if tipo == "carro" else 5.2
		var olho2 := v.global_position - fr * dist + Vector3(0.0, 2.3 if tipo == "carro" else 2.25, 0.0)
		var alvo := v.global_position + fr * 4.0 + Vector3(0.0, 1.1, 0.0)
		quer = Transform3D(Basis.looking_at(alvo - olho2, Vector3.UP), olho2)
	if imediato:
		_camera.global_transform = quer
	else:
		var gb := _camera.global_basis.orthonormalized().slerp(quer.basis.orthonormalized(), 0.25)
		_camera.global_transform = Transform3D(gb, quer.origin)
	_camera.fov = lerpf(_camera.fov, 70.0, 0.2)
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	if not _corpos.is_empty():
		_corpos[0].set("sem_cabeca", false)
		if _corpos[0].has_method("esconder_cabeca"):
			_corpos[0].call("esconder_cabeca", _primeira_pessoa)


## D-129: o corpo passando pelo varal: as roupas cedem e depois balançam.
var _contato_roupa := 99.0
var _ponto_roupa := Vector3(9999, 0, 9999)


func _roupas(delta: float) -> void:
	if Bairro.mat_roupa == null or _andador == null:
		return
	var p := _andador.pos
	_contato_roupa += delta
	for vr in Bairro.varais:
		var a: Vector3 = vr[0]
		var b: Vector3 = vr[1]
		if p.y > a.y + 0.2 or p.y + Andador.ALTURA < a.y - 1.3:
			continue
		var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, b)
		if Vector2(q.x - p.x, q.z - p.z).length() < 0.55 and _andador.rapidez() > 0.2:
			if _contato_roupa > 0.35:
				_contato_roupa = 0.0
			_ponto_roupa = q
	Bairro.mat_roupa.set_shader_parameter("jogador", p)
	Bairro.mat_roupa.set_shader_parameter("contato", _ponto_roupa)
	Bairro.mat_roupa.set_shader_parameter("desde_contato", _contato_roupa)


## D-179: corações subindo do cachorro feliz.
func _desenhar_coracoes(c: Control) -> void:
	if _trafego == null or not is_instance_valid(_trafego) or _camera == null:
		return
	var tt := Time.get_ticks_msec() / 1000.0
	for e in _trafego.get("caes"):
		var cao: Node3D = (e as Dictionary)["c"]
		if not is_instance_valid(cao) or float(cao.get("feliz")) <= 0.0:
			continue
		for k in 3:
			var u := fposmod(tt * 0.6 + k / 3.0, 1.0)
			var p := cao.global_position + Vector3(sin(k * 2.1 + tt) * 0.25, 0.7 + u * 0.9, 0.0)
			if _camera.is_position_behind(p):
				continue
			var s := _camera.unproject_position(p)
			var r := 7.0 * (1.0 - 0.4 * u)
			var cor := Color(1.0, 0.25, 0.4, 1.0 - u)
			c.draw_circle(s + Vector2(-r * 0.5, 0.0), r * 0.55, cor)
			c.draw_circle(s + Vector2(r * 0.5, 0.0), r * 0.55, cor)
			c.draw_colored_polygon(PackedVector2Array([s + Vector2(-r, r * 0.15), s + Vector2(r, r * 0.15), s + Vector2(0.0, r * 1.2)]), cor)


## D-179: o cachorro mais perto (até 1,6 m), ou null.
func _cachorro_perto(p: Vector3) -> Node3D:
	if _trafego == null or not is_instance_valid(_trafego):
		return null
	var melhor: Node3D = null
	var md := 1.6
	for e in _trafego.get("caes"):
		var c: Node3D = (e as Dictionary)["c"]
		if not is_instance_valid(c) or not c.visible:
			continue
		var d := Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length()
		if d < md and absf(c.global_position.y - p.y) < 1.2:
			md = d
			melhor = c
	return melhor


func _fazer_carinho() -> void:
	if _carinho_t >= 0.0:
		return
	if _cao_perto != null and is_instance_valid(_cao_perto):
		_cao_perto.call("carinho", _andador.pos if _andador != null else Vector3.ZERO)
		_cao_carinho = _cao_perto
		_carinho_t = 0.0
		Input.vibrate_handheld(40)
		carinhos += 1
		missoes.notar("carinho")   # D-181
		_xp(2)   # D-195


var carinhos := 0   ## D-179: quantos carinhos (para as missões)

## D-182: o carinho de verdade: o pipeiro se abaixa, estica a mão e passa na
## cabeça do cachorro (vai e volta), depois levanta. Parado enquanto isso.
const CARINHO_DUR := 2.8
var _carinho_t := -1.0
var _cao_carinho: Node3D
var _cam_carinho_aplicado := false
var _cam_sem_carinho := Transform3D()


func _carinho_ativo() -> bool:
	return _carinho_t >= 0.0 and _cao_carinho != null and is_instance_valid(_cao_carinho)


## 0..1: quanto está abaixado.
func _carinho_k() -> float:
	return smoothstep(0.0, 0.45, _carinho_t) * (1.0 - smoothstep(CARINHO_DUR - 0.45, CARINHO_DUR, _carinho_t))


## 0..1: quanto a mão está esticada até a cabeça.
func _carinho_mao_k() -> float:
	return smoothstep(0.25, 0.75, _carinho_t) * (1.0 - smoothstep(CARINHO_DUR - 0.65, CARINHO_DUR - 0.2, _carinho_t))


func _cabeca_do_cao() -> Vector3:
	var cab = _cao_carinho.get("_cabeca")
	if cab is Node3D:
		return (cab as Node3D).global_position
	return _cao_carinho.global_position + Vector3(0.0, 0.5, 0.0)


## Onde fica o pulso: a palma em cima da cabeça, passando para a frente e
## para trás (no sentido do pelo).
func _mao_carinho() -> Vector3:
	var cab := _cabeca_do_cao()
	var eu_p: Vector3 = _andador.pos if _andador != null else modo.players[0]["base"]
	var d := Vector3(cab.x - eu_p.x, 0.0, cab.z - eu_p.z)
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	var vai := sin(maxf(_carinho_t - 0.75, 0.0) * TAU * 1.4) * 0.07
	return cab + Vector3.UP * 0.1 - d * 0.1 + d * vai


func _carinho_por_quadro(delta: float) -> void:
	if _carinho_t < 0.0:
		return
	_carinho_t += delta
	if _carinho_t > CARINHO_DUR or not _carinho_ativo():
		_carinho_t = -1.0
		_cao_carinho = null


## D-168: arrebenta a linha da pipa arriada perto da mão e leva para o estoque.
func _roubar_pipa() -> void:
	if modo.has_method("roubar") and modo.roubar(_mao_roubo):
		Input.vibrate_handheld(60)
		_botao_roubar.visible = false


func _pular() -> void:
	if _andador != null and _pode_andar():
		_andador.pular()


## D-118: joystick (ou WASD no computador) -> andador -> onde o pipeiro está.
## A física da pipa só fica sabendo de onde está a mão (pilot.base), como
## quando o pipeiro anda de verdade segurando a linha.
func _andar(delta: float) -> void:
	if Bairro.solidos == null:
		return
	var base: Vector3 = modo.players[0]["base"]
	if _andador == null or _andador.mundo != Bairro.solidos:
		_andador = Andador.new(Bairro.solidos, base)
	elif _andador.pos.distance_to(base) > 0.5:
		_andador.teleportar(base)   # a partida pôs o pipeiro em outro lugar
	var j := Vector2.ZERO
	var pode := _pode_andar() or _andar_guardando()
	_veiculos(delta)
	if not pode and _no_veiculo == null and _joy != null and _joy.ativo:
		_joy.soltar(_joy.dedo)
	if _botao_pular != null:
		_botao_pular.visible = pode and not _andar_guardando()
	if _botao_bambu != null:
		# D-228: segurando a linha ou a rabiola de uma avoada (pegou), o bambu
		# é guardado sozinho e o botão some até terminar
		var pegando: bool = modo != null and (not (modo.linha_na_mao as Dictionary).is_empty() \
			or not (modo.rabiola_na_mao as Dictionary).is_empty())
		_botao_bambu.visible = _pode_andar() and not _andar_guardando() and not pegando
		_botao_bambu.text = "BAIXAR\nBAMBU" if _com_bambu else "BAMBU"
		if not _pode_andar():
			_com_bambu = false
			_bambu_desce = 0.0   # a pipa subiu (ou foi guardar): o bambu some
		elif pegando and _com_bambu:
			_com_bambu = false
			_bambu_desce = maxf(_bambu_desce, BAMBU_GUARDA)
		if _botao_marimba != null:
			_botao_marimba.visible = _botao_bambu.visible
	_atualizar_bambu(delta)
	_atualizar_marimba(delta)   # D-320
	_atualizar_inspecionar(delta)   # D-339
	if _no_veiculo != null:
		return   # o andador acompanha o veículo (em _veiculos)
	if not _sentado.is_empty():
		return   # D-150: sentado na cadeira (o corpo fica no assento)
	if pode and _carinho_t < 0.0:   # D-182: fazendo carinho, fica parado
		if _joy != null:
			j = _joy.valor()
		var kx := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		var ky := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		if kx != 0.0 or ky != 0.0:
			j = Vector2(kx, ky).normalized() * (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.5)
		if _andar_arg != Vector2.ZERO:
			j = _andar_arg
			if _joy != null and _joy.valor() == Vector2.ZERO:
				# captura: mostra o joystick como se o dedo estivesse nele
				var c0 := Vector2(170.0, get_viewport().get_visible_rect().size.y - 170.0)
				_joy.comecar(99, c0)
				_joy.arrastar(99, c0 + _andar_arg * 70.0)
	# para onde a câmera olha (no chão)
	var frente := -_camera.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var direita := Vector3(-frente.z, 0.0, frente.x)
	var dir := direita * j.x + frente * (-j.y)
	if _andar_forcado != Vector2.ZERO:
		dir = Vector3(_andar_forcado.x, 0.0, _andar_forcado.y)   # D-123: indo ao canto da laje
	_andador.passo(Vector2(dir.x, dir.z), delta)
	if _primeira_pessoa or modo.you_on_hand:
		_andador.afastar_da_frente(Vector2(frente.x, frente.z))   # D-246: mãos e pipa não entram na parede
	_nao_atravessa_veiculo()
	_parede_do_campeonato()
	var nova := _andador.pos
	modo.players[0]["base"] = nova
	var eu := modo.you()
	if eu != null:
		eu.pilot.base = nova
	# D-119: xepa — passando a mão perto de uma avoada caída (ou da linha dela)
	if _pode_andar() and modo.has_method("xepar"):
		var mao := nova + Vector3(0.0, 1.15, 0.0)
		if eu != null and eu.pilot != null:
			mao = eu.pilot.hand_position
		var fez_b := ""
		if _com_bambu:
			# D-227: a vara inteira pega (do meio até a ponta), não só a ponta
			var a_b := _mao_do_bambu() + _direcao_bambu() * (BAMBU_COMPRIMENTO * 0.35)
			fez_b = modo.xepar_bambu(a_b, ponta_do_bambu())
			mao = ponta_do_bambu()
			if fez_b != "":
				Input.vibrate_handheld(60)
				_com_bambu = false
				_bambu_desce = BAMBU_GUARDA
				_ponta_pegou = mao
				_avisar("Pegou com o bambu!")
		elif _bambu_desce > 0.0:
			# pegou: o bambu desce trazendo a linha/pipa até a mão (o tempo
			# corre em _atualizar_bambu, mesmo sem poder andar: D-228)
			mao = mao.lerp(_ponta_pegou, _bambu_desce / BAMBU_GUARDA)
		if fez_b == "" and not (modo.rabiola_na_mao as Dictionary).is_empty() and _maos_puxando_ok():
			# D-323: a rabiola fica na mão que está puxando (mão sobre mão)
			var ms := _maos_puxando()
			mao = _camera.global_transform * (ms[ms["pega"]] as Vector3)
		elif fez_b == "" and not (modo.rabiola_na_mao as Dictionary).is_empty() and not _corpos.is_empty() and not _corpo_em_1p():
			# D-325: em 3ª pessoa, na mão do boneco que está puxando
			var ms3 := _maos_puxando_3p(_corpos[0])
			mao = ms3[ms3["pega"]]
		var fez: String = modo.xepar(mao) if fez_b == "" else ""
		if fez != "":
			Input.vibrate_handheld(60)
			if _com_bambu:
				_com_bambu = false
				_bambu_desce = BAMBU_GUARDA
				_ponta_pegou = mao
				_avisar("Pegou com o bambu!")
	# D-168: pipa de outro arriada ao alcance: pegar (arrebenta a linha) ou deixar
	if _botao_roubar != null:
		var pode_roubar := false
		if _pode_andar() and modo.has_method("roubavel"):
			_mao_roubo = nova + Vector3(0.0, 1.15, 0.0)
			if eu != null and eu.pilot != null:
				_mao_roubo = eu.pilot.hand_position
			pode_roubar = modo.roubavel(_mao_roubo) != null
		_botao_roubar.visible = pode_roubar
	# D-179: cachorro perto: fazer carinho
	if _botao_carinho != null:
		_cao_perto = _cachorro_perto(nova)
		_botao_carinho.visible = _pode_andar() and _cao_perto != null and not _botao_roubar.visible
	if not _corpos.is_empty() and _corpos[0].has_method("andar"):
		_corpos[0].call("andar", _andador.vel, delta)
		_corpos[0].set("sem_linha", eu == null or eu.cut)
		if not (_corpos[0].get("chao_em") as Callable).is_valid():
			_corpos[0].set("chao_em", Bairro.solidos.chao)


## Onde a pipa fica segura na frente do pipeiro (como na largada).
var _guardar_dir := Vector3.FORWARD   ## D-123: para onde o pipeiro olha guardando
var _andar_forcado := Vector2.ZERO     ## D-123: o andador anda sozinho (indo ao canto)


func _guardar_segura(na_mao: bool) -> Transform3D:
	var base: Vector3 = modo.players[0]["base"]
	var b := Basis.looking_at(_guardar_dir, Vector3.UP)
	var pos := base + b * (Vector3(0.0, 1.15, -0.45) if na_mao else Vector3(-0.45, 1.05, -0.35))
	return Transform3D(b * Basis(Vector3.RIGHT, -0.55), pos)


## D-123: em qual laje de pipeiro o jogador está pisando (índice em
## Bairro._escadas), ou -1 (rua, calçada, laje ou telhado de outra casa).
## Não é só a altura: tem que estar dentro da pegada da laje e no piso dela.
func _laje_do_jogador() -> int:
	var p: Vector3 = modo.players[0]["base"]
	var bases: Array = Bairro._escadas
	for k in bases.size():
		var b: Vector3 = bases[k]
		if absf(p.x - b.x) < 3.9 and absf(p.z - b.z) < 3.9 and absf(p.y - (b.y + Bairro.ALTURA_LAJE)) < 0.3:
			return k
	return -1


## Lugar da k-ésima pipa guardada: deitada no canto da laje em que está,
## no piso de verdade (altura medida no mundo sólido).
func _guardar_canto(k: int, laje: int) -> Transform3D:
	var b: Vector3 = Bairro._escadas[laje]
	var giro := Basis(Vector3.UP, 0.35 * float(k % 5) - 0.6)
	var x := b.x + 3.0 + 0.06 * float(k % 3)
	var z := b.z - 2.3 + 0.05 * float(k % 2)
	var piso := Bairro.solidos.chao(x, z, b.y + Bairro.ALTURA_LAJE + 0.5) if Bairro.solidos != null else b.y + Bairro.ALTURA_LAJE
	# D-184: deitada de costas; o papel desenhado (30% maior em volta do
	# cabresto, D-176) fica ~8 cm atrás do plano da física: sobe isso para não
	# entrar no piso
	var costas := (KiteView.ESCALA_DESENHO - 1.0) * KiteDefinition.pipa_rio().tow_point.z
	return Transform3D(giro * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, piso + 0.04 + costas + 0.03 * float(k), z))


## D-123: fora da laje de pipeiro a pipa vai para as costas do pipeiro
## (estoque nas costas), presa no corpo.
func _guardar_costas(k: int) -> Transform3D:
	var c: Node3D = _corpos[0]
	var t := c.global_transform
	return t * Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI), Vector3(0.0, 1.22 + 0.02 * float(k), 0.2 + 0.025 * float(k)))


func _guardar_ativo() -> bool:
	return not _guardando.is_empty()


## D-150: com a pipa nas mãos (tirando a linha, enrolando a rabiola) dá para
## olhar em volta e andar; a pipa e as mãos continuam na frente.
func _andar_guardando() -> bool:
	return _guardar_ativo() and bool(_guardando.get("na_mao", false)) and int(_guardando.get("fase", 0)) in [2, 5] \
		and _lanc_fase == 0 and Bairro.solidos != null and not _no_lobby


var _vista_sua_vindo: Node3D = null   ## D-150: a sua pipa que está vindo para a mão


## D-150: as aparadas esperando a vez: vêm presas embaixo da sua pipa enquanto
## ela chega; com a sua já na mão, ficam no chão do seu lado, emboladas,
## esperando você desembolar.
func _aparadas_esperando(delta: float) -> void:
	var k := 0
	for g in _guardar_fila:
		var d: Dictionary = g
		if not d.has("presa_em") or not is_instance_valid(d["v"]):
			continue
		var v: Node3D = d["v"]
		var sua: Node3D = d["presa_em"]
		var alvo: Transform3D
		var vindo: bool = is_instance_valid(sua) and _guardar_ativo() and _guardando.get("v") == sua and int(_guardando.get("fase", 0)) == 1
		if vindo:
			alvo = Transform3D(sua.global_basis, sua.global_position + Vector3(0.35 + 0.25 * k, -0.9, 0.25))
		else:
			var base: Vector3 = modo.players[0]["base"]
			var lado := Vector3(-_guardar_dir.z, 0.0, _guardar_dir.x)
			var p := base + _guardar_dir * 0.9 + lado * (0.7 + 0.5 * k)
			var piso := Bairro.solidos.chao(p.x, p.z, base.y + 0.5) if Bairro.solidos != null else base.y
			alvo = Transform3D(Basis(Vector3.UP, 0.5 + k) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, piso + 0.05 + 0.03 * k, p.z))
		var f := 1.0 - exp(-(12.0 if vindo else 5.0) * delta)
		v.global_transform = Transform3D(v.global_basis.orthonormalized().slerp(alvo.basis.orthonormalized(), f), v.global_position.lerp(alvo.origin, f))
		# D-324: a rabiola dela vem junto (antes ficava onde a pipa foi aparada)
		var rab_e: Dictionary = d.get("rab", {})
		if not rab_e.is_empty():
			_rabiola_passo(rab_e, _rabiola_ancora(v, d["def"]), minf(delta, 1.0 / 30.0))
		k += 1


func _guardar_passo(delta: float) -> void:
	_aparadas_esperando(delta)
	if _guardando.is_empty():
		if _guardar_fila.is_empty():
			return
		_guardando = _guardar_fila.pop_front()
		if _guardando.has("presa_em") and is_instance_valid(_guardando["v"]):
			_guardando["origem"] = (_guardando["v"] as Node3D).global_transform   # D-150: de onde está esperando
		_guardando["t"] = 0.0
		_guardando["fase"] = 1
		_guardando["na_mao"] = true
		var base0: Vector3 = modo.players[0]["base"]
		var o0: Transform3D = _guardando["origem"]
		var d0 := o0.origin - base0
		d0.y = 0.0
		_guardar_dir = d0.normalized() if d0.length() > 0.3 else Vector3.FORWARD
		# chega puxada pela linha, na velocidade de quem recolhe (não pula)
		var dist := o0.origin.distance_to(_guardar_segura(true).origin)
		_guardando["chegar"] = clampf(dist / 4.5, 0.45, 1.8)   # D-143: vem mais rápido; D-155: mais ainda
		_guardando["laje"] = _laje_do_jogador()
		var quem := "a sua pipa" if bool(_guardando["sua"]) else ("a avoada" if bool(_guardando.get("xepa", false)) else "a aparada")
		if _guardando.has("presa_em"):
			_avisar("Desembolando a aparada da sua %s…" % ("rabiola" if bool(_guardando["rabiola"]) else "linha"))
		else:
			_avisar("Trazendo %s…" % quem)
	var g := _guardando
	var v: Node3D = g["v"]
	if not is_instance_valid(v):
		_guardando = {}
		_andar_forcado = Vector2.ZERO
		return
	g["t"] = float(g["t"]) + delta
	var t: float = g["t"]
	# D-355: chegando e na mão, a pipa volta a ficar reta (sem a linha
	# puxando, a vareta desenverga e a vela desmurcha)
	if v.has_method("relaxar"):
		v.call("relaxar", delta, 3.0 if int(g["fase"]) <= 1 else 8.0)
	var segura := _guardar_segura(bool(g["na_mao"]))
	match int(g["fase"]):
		1:
			var dur: float = g["chegar"]
			var k := smoothstep(0.0, 1.0, t / dur)
			var o: Transform3D = g["origem"]
			# vem descendo pela linha: um pouco de barriga no meio do caminho
			var pos := o.origin.lerp(segura.origin, k) + Vector3(0.0, -0.4 * sin(k * PI) * minf(1.0, o.origin.distance_to(segura.origin) / 6.0), 0.0)
			v.global_transform = Transform3D(o.basis.orthonormalized().slerp(segura.basis, k), pos)
			if t >= dur:
				g["fase"] = 2
				# D-150: daqui em diante o dedo olha em volta (começa de onde já olhava)
				_olhar_yaw = rad_to_deg(atan2(-_guardar_dir.x, -_guardar_dir.z))
				_olhar_pitch = -32.0
				if _sons != null: _sons.call("tocar", "papel_pipa", 0.35)   # D-145: a pipa chega na mão
				_rabiola_amontoar(g.get("rab", {}), v, g["def"])   # D-228
				g["t"] = 0.0
				if bool(g["sua"]):
					_avisar("Desamarrando a linha do cabresto…")
				else:
					if bool(g.get("xepa", false)):
						_avisar("Enrolando a linha da avoada…")
					else:
						_avisar("Tirando a rabiola do aparo…" if bool(g["rabiola"]) else "Tirando a linha do aparo…")
		2:
			v.global_transform = segura
			v.rotate_object_local(Vector3.FORWARD, sin(t * 9.0) * 0.05)
			if t >= GUARDAR_TIRAR and not (g.get("rab", {}) as Dictionary).is_empty() and not bool(g["rab"].get("enrolada", false)):
				# D-140: antes de guardar, enrola a rabiola na pipa
				g["fase"] = 5
				g["t"] = 0.0
				if _sons != null:
					_sons.call("tocar", "papel_pipa", 0.3, 1.05)
				_avisar("Enrolando a rabiola na pipa…")
			elif t >= GUARDAR_TIRAR:
				g["t"] = 0.0
				g["laje"] = _laje_do_jogador()   # D-150: pode ter andado enquanto enrolava
				g["slot"] = _pilha.size() if int(g["laje"]) >= 0 else _costas.size()
				if int(g["laje"]) >= 0:
					g["fase"] = 3
					_avisar("Levando para o canto da laje…")
				else:
					g["fase"] = 4
					g["de"] = v.global_transform
					_avisar("Guardando nas costas…")
		5:
			# D-140: a mão direita enrola a rabiola em volta da pipa, da ponta
			# da vareta de baixo até a ponta da vareta de cima (voltas cruzando
			# a frente e as costas); a esquerda segura a pipa
			# D-142: a pipa fica de costas para o pipeiro (a rabiola é enrolada
			# por trás, de bico a bico)
			v.global_transform = segura.rotated_local(Vector3.UP, PI)
			var rab5: Dictionary = g["rab"]
			var n5 := (rab5["p"] as PackedVector3Array).size()
			var dur5 := float(rab5.get("dur", ENROLAR))   # D-361: pedaço curto enrola rápido
			rab5["voltas"] = clampi(int(floor(smoothstep(0.0, 1.0, t / dur5) * n5)), 0, n5)
			if t >= dur5:
				rab5["voltas"] = n5
				rab5["enrolada"] = true
				g["t"] = 0.0
				g["laje"] = _laje_do_jogador()   # D-150: pode ter andado enquanto enrolava
				g["slot"] = _pilha.size() if int(g["laje"]) >= 0 else _costas.size()
				if int(g["laje"]) >= 0:
					g["fase"] = 3
					_avisar("Levando para o canto da laje…")
				else:
					g["fase"] = 4
					g["de"] = v.global_transform
					_avisar("Guardando nas costas…")
		3:
			# anda até perto do canto (o andador anda de verdade, com colisão)
			v.global_transform = segura
			var alvo := _guardar_canto(int(g["slot"]), int(g["laje"])).origin
			var base: Vector3 = modo.players[0]["base"]
			var falta := Vector2(alvo.x - base.x, alvo.z - base.z)
			var chegou := falta.length() < 0.75 or t > 8.0
			if not chegou:
				var dir2 := falta.normalized()
				_guardar_dir = _guardar_dir.slerp(Vector3(dir2.x, 0.0, dir2.y), minf(1.0, delta * 6.0)).normalized()
				_andar_forcado = dir2 * 1.0   # D-166: vai ao canto apressado (era 0,7; antes 0,42)
			else:
				_andar_forcado = Vector2.ZERO
				g["fase"] = 4
				g["t"] = 0.0
				g["de"] = v.global_transform
				_avisar("Pondo no chão…")
		4:
			var k := smoothstep(0.0, 1.0, t / GUARDAR_POR)
			var de: Transform3D = g["de"]
			var para := _guardar_canto(int(g["slot"]), int(g["laje"])) if int(g["laje"]) >= 0 else _guardar_costas(int(g["slot"]))
			var pos := de.origin.lerp(para.origin, k) + Vector3(0.0, 0.12 * sin(k * PI), 0.0)
			v.global_transform = Transform3D(de.basis.orthonormalized().slerp(para.basis, k), pos)
			var rab: Dictionary = g.get("rab", {})
			if not rab.is_empty() and not bool(rab.get("enrolada", false)):
				rab["enrola"] = k
			if t >= GUARDAR_POR:
				v.global_transform = para
				if int(g["laje"]) >= 0:
					_pilha.append({"v": v, "rab": rab, "def": g["def"], "estilo_i": int(g.get("estilo_i", -1))})
					while _pilha.size() > PILHA_MAX:
						var velha: Dictionary = _pilha.pop_front()
						if is_instance_valid(velha["v"]):
							(velha["v"] as Node).queue_free()
				else:
					_costas.append(v)
					while _costas.size() > 3:
						var vc: Node3D = _costas.pop_front()
						if is_instance_valid(vc):
							vc.queue_free()
				_guardando = {}
				if _guardar_fila.is_empty():
					_avisar(("Guardada no canto da laje! Estoque: %d" if int(g["laje"]) >= 0 else "Guardada nas costas! Estoque: %d") % int(modo.players[0]["stock"]))


var _costas: Array = []   ## D-123: pipas nas costas do pipeiro (até 3 aparecem)
var _botao_amarrar: Button
var _no_t := -1.0          ## D-133: animação do nó (s); -1 = parado
const NO_DURACAO := 4.4   ## D-139: põe a lata no chão, pega as pontas, dá o nó, aperta
var _lata: Node3D


## D-133: segurando a ponta da linha de uma avoada que está no alto, aparece
## AMARRAR NA MINHA LINHA. O pipeiro pega a lata, puxa a ponta da linha dela
## e dá o nó na linha da avoada (mãos + voltas da linha); no fim a avoada
## está na linha da sua lata e é a sua pipa (mande linha para subir).
func _atualizar_amarrar(delta: float) -> void:
	if _botao_amarrar == null:
		return
	var segurando: bool = not (modo.linha_na_mao as Dictionary).is_empty()
	_botao_amarrar.visible = segurando and _no_t < 0.0 and _no_veiculo == null
	if _no_t >= 0.0:
		_no_t += delta
		if _no_t >= 0.8 and _no_t - delta < 0.8 and _sons != null:
			_sons.call("tocar_em", "lata_chao", _lata_chao(), 0.45, 1.0, 15.0)   # D-145: a lata no chão
		_mexer_lata()
		if not segurando:
			_fim_do_no()
		elif _no_t >= NO_DURACAO:
			_fim_do_no()
			if modo.amarrar_na_linha():
				missoes.notar("amarrar")   # D-181
				_premio(15, 10)   # D-195/D-273
				_tremor = 0.2
				_mostrar_banner("NÓ DADO! A avoada está na sua linha.")
				# D-352: a linha da avoada entra na sua conta. D-355: aos poucos,
				# conforme você enrola (o Lucas: "quanto mais eu enrolar, mais
				# aumenta"); o pedaço solto que sobrava além da mão entra no nó
				_comecar_credito_avoada()


var _botao_arrebentar: Button
var _arrebentar_confirma := 0.0   ## D-221: s para o segundo toque confirmar

## D-235: PUXAR por botão (como no Manda Busca): segurando o botão a mão puxa
## sem parar; mandar linha continua deslizando para cima e o tenteio/desbico
## continua no toque. "Puxar com: Botão/Deslizar" em Configurações.
var puxar_com_botao := true
const LINHA_PIXELS := 1.2   ## D-240: largura mínima da linha na tela (era 2 pixels)
var _botao_puxar: Panel
var _dedo_puxar := -99            ## índice do dedo segurando o PUXAR (-99 = nenhum)
const PUXAR_BOTAO_VEL := 4.0      ## m/s que a mão puxa segurando o botão (deslizando chega a 6)
## D-310: os redemoinhos nas rabiolas (D-315: 0,2; com 0,3 o bico da pipa
## balançava mais, zigue-zague)
const TURBULENCIA_RABIOLA := 0.2
## D-307: ENROLAR (segurar), ao lado do PUXAR: a carretilha recolhe devagar e
## com jeito; a avoada do aparo vem sem ser fatiada (com o PUXAR, uns 3 s
## puxando fatiam a linha dela).
var _botao_enrolar: Panel
var _dedo_enrolar := -99
const ENROLAR_VEL := 2.0          ## m/s
## D-235: o toque (tenteio/desbico) também solta um pouco de linha depois do
## tranco ("toque solta linha" em Configurações). D-237: desligado por padrão,
## o tenteio volta a ser exatamente como antes do D-235
var toque_solta_linha := false
const TOQUE_SOLTA_EMBALO := 2.4   ## m/s do embalo da carretilha depois do toque (some em EMBALO s)
var _solta_pendente := false


func _no_botao_enrolar(posicao: Vector2) -> bool:
	return _botao_enrolar != null and _botao_enrolar.is_visible_in_tree() \
		and posicao.distance_to(_botao_enrolar.get_global_rect().get_center()) <= _botao_enrolar.size.x * 0.5 + 10.0


func _pintar_enrolar() -> void:
	if _botao_enrolar == null:
		return
	var st := _botao_enrolar.get_theme_stylebox("panel") as StyleBoxFlat
	if st != null:
		st.bg_color = Color(0.2, 0.75, 0.95, 0.55) if _dedo_enrolar != -99 else Color(0.05, 0.06, 0.1, 0.62)
	_botao_enrolar.pivot_offset = _botao_enrolar.size * 0.5
	_pulsar(_botao_enrolar, 0.92 if _dedo_enrolar != -99 else 1.0)   # D-313


func _no_botao_puxar(posicao: Vector2) -> bool:
	return _botao_puxar != null and _botao_puxar.is_visible_in_tree() \
		and posicao.distance_to(_botao_puxar.get_global_rect().get_center()) <= _botao_puxar.size.x * 0.5 + 12.0


func _pintar_puxar() -> void:
	if _botao_puxar == null:
		return
	var st := _botao_puxar.get_theme_stylebox("panel") as StyleBoxFlat
	if st != null:
		st.bg_color = Color(0.95, 0.75, 0.15, 0.55) if _dedo_puxar != -99 else Color(0.05, 0.06, 0.1, 0.62)
		st.shadow_size = 16 if _dedo_puxar != -99 else 8
	_botao_puxar.pivot_offset = _botao_puxar.size * 0.5
	_pulsar(_botao_puxar, 0.92 if _dedo_puxar != -99 else 1.0)   # D-313

func _atualizar_arrebentar(delta: float) -> void:
	if _botao_arrebentar == null:
		return
	var eu := modo.you()
	# D-263: no lobby os botões da partida não aparecem (o PUXAR ficava atrás do JOGAR)
	var pode := eu != null and not eu.cut and _lanc_fase == 0 and not modo.you_on_hand and _no_t < 0.0 and not _guardar_ativo() and not _no_lobby
	_botao_arrebentar.visible = pode and (_botao_pular == null or not _botao_pular.visible)
	if _botao_puxar != null:
		_botao_puxar.visible = puxar_com_botao and pode
		if not _botao_puxar.visible and _dedo_puxar != -99:
			_dedo_puxar = -99
			_pintar_puxar()
	if _botao_enrolar != null:
		_botao_enrolar.visible = pode
		if not _botao_enrolar.visible and _dedo_enrolar != -99:
			_dedo_enrolar = -99
			_pintar_enrolar()
	if _arrebentar_confirma > 0.0:
		_arrebentar_confirma -= delta
		if _arrebentar_confirma <= 0.0:
			_botao_arrebentar.text = "ARREBENTAR\nLINHA"


func _toque_arrebentar() -> void:
	if _arrebentar_confirma <= 0.0:
		_arrebentar_confirma = 2.0
		_botao_arrebentar.text = "TOQUE DE\nNOVO"
		return
	_arrebentar_confirma = 0.0
	_botao_arrebentar.text = "ARREBENTAR\nLINHA"
	if modo.arrebentar_minha():
		_tremor = 0.15


func _amarrar_avoada() -> void:
	if (modo.linha_na_mao as Dictionary).is_empty() or _no_t >= 0.0:
		return
	_no_t = 0.0
	_botao_amarrar.visible = false
	_avisar("Pegando a lata e dando o nó na linha da avoada…")
	if _lata == null:
		_lata = _nova_lata()
		_lata_cor = Color(-1, -1, -1)
		_lata_chave = ""
		add_child(_lata)
	_lata.visible = true
	_mexer_lata()


## D-139: a lata sai da mão, vai para o chão na frente do pipeiro (enquanto ele
## dá o nó) e volta para a mão no fim.
func _lata_mao() -> Vector3:
	if _primeira_pessoa and _maos != null and _maos.visible:
		return (_maos.call("carretilha_no_mundo", _camera) as Transform3D).origin   # D-205
	var base: Vector3 = modo.players[0]["base"]
	var fr := _frente_plana()
	return base + Vector3(0.0, 0.95, 0.0) + fr * 0.3 + Vector3(-fr.z, 0.0, fr.x) * 0.25


func _frente_plana() -> Vector3:
	var f3 := -_camera.global_basis.z
	var fr := Vector3(f3.x, 0.0, f3.z)
	return fr.normalized() if fr.length() > 0.01 else Vector3.FORWARD


func _lata_chao() -> Vector3:
	var base: Vector3 = modo.players[0]["base"]
	var fr := _frente_plana()
	return base + fr * 0.5 + Vector3(-fr.z, 0.0, fr.x) * 0.12 + Vector3(0.0, 0.06, 0.0)


func _mexer_lata() -> void:
	if _lata == null:
		return
	var t := _no_t
	var p := _lata_chao()
	if _lata_chao_fixo != Vector3.INF:
		p = _lata_chao_fixo   # D-232: ela já estava no chão (segurando a avoada)
	if t < 0.8 and _lata_chao_fixo == Vector3.INF:
		p = _lata_mao().lerp(p, smoothstep(0.0, 0.8, t))
	elif t > NO_DURACAO - 0.4:
		p = p.lerp(_lata_mao(), smoothstep(NO_DURACAO - 0.4, NO_DURACAO, t))
	_lata.global_position = p
	_lata.global_basis = Basis(Vector3.FORWARD, PI * 0.5)   # D-204: deitada no chão


func _fim_do_no() -> void:
	_no_t = -1.0
	if _lata != null:
		_lata.visible = false
	# D-232: no fim do nó a carretilha já voltou para a mão
	_lata_no_chao = 0.0
	_lata_chao_fixo = Vector3.INF


## D-204: a carretilha 3D estampada (no lugar da lata de leite): a da linha
## que você escolheu (cada modelo tem a sua lateral).
## D-213: catraca baixinha enquanto a carretilha enrola (o tom/velocidade dos
## cliques acompanha o giro); soltando linha ou parada, silêncio.
func _som_catraca(na_mao: bool, delta: float) -> void:
	if _sons == null:
		return
	var g := float(_maos.get("giro_carretilha")) if na_mao else _catraca_giro
	var voltas := (_catraca_giro - g) / TAU / maxf(delta, 1e-4)   # + enrolando
	_catraca_giro = g
	if absf(voltas) > 40.0:
		voltas = 0.0   # a volta do contador (fmod)
	var enrola := na_mao and voltas > 0.4
	_sons.call("laco", "catraca", "catraca_loop", 0.3 if enrola else 0.0, clampf(voltas / 2.2, 0.6, 1.7), 14.0, delta)   # D-228: mais alta (era 0,12)


func _nova_lata() -> Node3D:
	var l: Dictionary = Estilos.LINHAS[modo.you_line]
	var mod := _modelo_carretilha()
	var n := Carretilha3D.new(mod, l["cor"])
	n.name = "Carretilha3D"
	_lata_modelo = mod
	_lata_linha = modo.you_line
	return n


## D-274: o desenho da carretilha equipada (antes vinha da linha).
func _modelo_carretilha() -> int:
	if economia == null:
		return int(Estilos.LINHAS[modo.you_line].get("carretilha", 0))
	return int(Economia.CARRETILHAS[clampi(economia.carretilha, 0, Economia.CARRETILHAS.size() - 1)]["modelo"])


var _lata_modelo := -1
var _lata_linha := -1
var _lata_no_chao := 0.0   ## 0 = na mão, 1 = no chão (vai e volta suave)
var _lata_chao_fixo := Vector3.INF
var _lata_cor := Color(-1, -1, -1)   ## D-221
var _lata_chave := ""   ## D-309
## D-309: a linha na carretilha, volta por volta, e a de fora (da mão à pipa)
var _bobina: Bobina = null
var _bob_cap := -1
var _bob_flyer: Flyer = null
var _bob_L := 0.0
var _bob_linha := -1
var _catraca_giro := 0.0   ## D-213: o giro da carretilha no quadro anterior   ## D-206: onde a carretilha foi posta no chão


## D-204: a carretilha na mão esquerda em primeira pessoa (gira com a linha);
## na largada, enquanto dá o nó do cabresto, ela vai para o chão e volta para
## a mão no arremesso. No nó da avoada (_no_t), _mexer_lata cuida.
## D-221: depois do nó na linha da avoada, recolhendo, o nó entra na
## carretilha: a linha que está na mão e por cima do carretel é a da avoada
## (na cor dela) até você mandar linha e o nó sair de novo.
func _no_na_carretilha() -> bool:
	var nd: Dictionary = modo.no_da_linha
	var eu := modo.you()
	return eu != null and not eu.cut and eu.line != null and not nd.is_empty() \
		and nd.get("av") == eu and eu.line.rest_total() < float(nd["m"]) - 0.05


## D-309: conta a linha que entra e sai da carretilha (camadas com a cor de
## cada linha). Só desenho e contagem: a física e as jardas não mudam.
func _atualizar_bobina(delta: float) -> void:
	var cap_agora := economia.capacidade() if economia != null else 1000
	if _bobina == null or _bob_linha != modo.you_line or cap_agora != _bob_cap:
		_bob_cap = cap_agora   # D-352: trocou de carretilha: outra capacidade
		var l: Dictionary = Estilos.LINHAS[modo.you_line]
		var cap := 914.0
		var tem := cap
		if economia != null:
			tem = clampf(float(economia.carretel_jd) * 0.9144, 0.0, 5000.0)
			# D-352: cheia = a capacidade da SUA carretilha (era sempre 1000 jd)
			cap = maxf(float(economia.capacidade()) * 0.9144, tem)
		_bobina = Bobina.new(l["cor"], l.get("cores", []), tem, cap)
		_bob_linha = modo.you_line
		_bob_flyer = null
	var eu := modo.you()
	var segurando: bool = not (modo.linha_na_mao as Dictionary).is_empty()
	if eu == null or eu.line == null or segurando or not modo.world.flyers.has(eu):
		if _bob_flyer != null:
			_bobina.recolher_tudo()   # a pipa chegou na mão (ou a linha que sobrou foi enrolada)
		_bob_flyer = null
		return
	var L := eu.line.rest_total()
	if eu != _bob_flyer:
		_bobina.recolher_tudo()
		var nd: Dictionary = modo.no_da_linha
		if not nd.is_empty() and nd.get("av") == eu:
			# deu o nó numa avoada: a linha de fora é a dela
			_bobina.amarrar(_cor_de.get(eu, Color(0.92, 0.92, 0.9)), [], L)
			# D-352: e o resto da linha dela (a que não tinha saído) entra por
			# cima da sua, na cor dela, até você mandar
			var resto := float(nd.get("inteira", L)) - L
			if resto > 0.5:
				_bobina.carregar(_cor_de.get(eu, Color(0.92, 0.92, 0.9)), [], resto)
		else:
			_bobina.soltar(L)   # subiu uma pipa: a linha saiu da carretilha
		_bob_flyer = eu
		_bob_L = L
		return
	var d := L - _bob_L
	if d > 0.0:
		_bobina.soltar(d)
	elif d < 0.0:
		if -d > 8.0 * delta + 1.5:
			_bobina.perder_alem_de(L)   # cortaram: o resto foi com a pipa
		else:
			_bobina.recolher(-d)
	_bob_L = L
	var fora := _bobina.do_lado_de_fora()
	if fora < L - 0.5:
		_bobina.soltar(L - fora)
	elif fora > L + 0.5:
		_bobina.perder_alem_de(L)


func _atualizar_carretilha_3d(delta: float) -> void:
	if _no_t >= 0.0:
		return
	var eu := modo.you()
	var mostrar := _primeira_pessoa and _maos != null and _maos.visible and not _no_lobby and _no_veiculo == null and not _com_bambu and _bambu_desce <= 0.0 and not _com_marimba \
		and (_lanc_fase > 0 or (eu != null and not eu.cut) or modo.you_on_hand or modo.enrolando_avoou)
	if not mostrar:
		if _lata != null:
			_lata.visible = false
		return
	if _lata == null or _lata_linha != modo.you_line or _lata_modelo != _modelo_carretilha():
		if _lata != null:
			_lata.queue_free()
		_lata = _nova_lata()
		_lata_cor = Color(-1, -1, -1)
		_lata_chave = ""
		add_child(_lata)
	_lata.visible = true
	# D-205: na mão esquerda (segurando o cabo) enquanto voa; no chão na
	# largada (dando o nó, levando e erguendo a pipa) e com a pipa na mão
	var na_mao := bool(_maos.get("segura_carretilha"))
	_lata_no_chao = move_toward(_lata_no_chao, 0.0 if na_mao else 1.0, delta / 0.45)
	var u := smoothstep(0.0, 1.0, _lata_no_chao)
	var t_mao: Transform3D = _maos.call("carretilha_no_mundo", _camera)
	# no chão à esquerda, onde aparece enquanto você amarra (a pipa fica no meio)
	var fr := _frente_plana()
	var chao_e := _lata_chao() + fr * 0.6 - Vector3(-fr.z, 0.0, fr.x) * 0.95 + Vector3(0.0, 0.02, 0.0)
	if not (modo.linha_na_mao as Dictionary).is_empty():
		chao_e = _lata_chao()   # D-232: segurando a avoada, no lugar onde o nó pega a carretilha
	# D-206: no chão ela fica onde foi posta (não segue você até o canto da
	# laje quando vai enrolar a rabiola); pega de novo quando volta para a mão
	if na_mao and _lata_no_chao <= 0.0:
		_lata_chao_fixo = Vector3.INF
	elif not na_mao and _lata_chao_fixo == Vector3.INF:
		_lata_chao_fixo = chao_e
	if _lata_chao_fixo != Vector3.INF:
		chao_e = _lata_chao_fixo
	var t_chao := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), chao_e)
	if u <= 0.0:
		_lata.global_transform = t_mao
	elif u >= 1.0:
		_lata.global_transform = t_chao
	else:
		var b := Basis(t_mao.basis.x.lerp(t_chao.basis.x, u), t_mao.basis.y.lerp(t_chao.basis.y, u), t_mao.basis.z.lerp(t_chao.basis.z, u))
		_lata.global_transform = Transform3D(b, t_mao.origin.lerp(t_chao.origin, u))
	_lata.set("giro", float(_maos.get("giro_carretilha")) if na_mao else _giro_carretilha)
	# D-309: a linha enrolada volta por volta (a da avoada entra por cima da
	# sua conforme você recolhe, e sai primeiro quando manda linha)
	if _bobina != null:
		var dsn := _bobina.desenho()
		var chave := "%s|%s|%.3f|%.3f|%d" % [str(dsn["cor"]), str(dsn["cor_baixo"]), float(dsn["cobre"]), float(dsn["cheia"]), (dsn["cores"] as Array).size()]
		if chave != _lata_chave:
			_lata_chave = chave
			_lata.call("mostrar_bobina", dsn)
	_som_catraca(na_mao, delta)



## D-123: rabiola de verdade durante a animação (corrente leve com gravidade,
## presa na pipa, pisa no chão medido no mundo sólido) e enrolando ao guardar.
func _rabiola_passo(rab: Dictionary, ancora: Vector3, dt: float) -> void:
	var p: PackedVector3Array = rab["p"]
	var q: PackedVector3Array = rab["q"]
	var n := p.size()
	var seg := float(rab["seg"]) * (1.0 - 0.85 * float(rab.get("enrola", 0.0)))
	var g := Vector3(0.0, -9.8, 0.0) * dt * dt
	var vento := Vector3(0.6, 0.0, 0.2) * dt * dt
	for i in range(1, n):
		var atual := p[i]
		p[i] += (p[i] - q[i]) * 0.96 + g + vento
		q[i] = atual
	for _it in 4:
		p[0] = ancora
		for i in n - 1:
			var d := p[i + 1] - p[i]
			var l := d.length()
			if l <= seg:
				continue   # D-228: rabiola é barbante: estica, mas amontoa sem empurrar
			var corr := d * ((l - seg) / l)
			if i == 0:
				p[i + 1] -= corr
			else:
				p[i] += corr * 0.5
				p[i + 1] -= corr * 0.5
	# D-324: siga-o-líder: nenhum pedaço fica mais comprido que `seg`. Com 4
	# passadas a rabiola de 30-40 m (31-41 pontos) levava segundos para
	# encolher: a aparada chegava na mão e a rabiola ficava esticada até onde
	# a pipa estava no céu ("só uma linha atrás da pipa", 40 m virando 64 m).
	# O ponto anda junto com o de antes (q também), sem ganhar velocidade.
	p[0] = ancora
	for i in range(1, n):
		var d2 := p[i] - p[i - 1]
		var l2 := d2.length()
		if l2 > seg * 1.02 and l2 > 1e-6:
			var novo := p[i - 1] + d2 * (seg / l2)
			q[i] += novo - p[i]
			p[i] = novo
	if Bairro.solidos != null:
		for i in range(1, n):
			# D-228: procura o chão a partir de onde o ponto ESTAVA (q): caindo
			# do alto, num passo ele passava mais de 25 cm da laje, achava a
			# rua lá embaixo e a rabiola sumia debaixo da laje (a animação de
			# enrolar acontecia sem a rabiola aparecer)
			var ch := Bairro.solidos.chao(p[i].x, p[i].z, maxf(p[i].y, q[i].y) + 0.25)
			if p[i].y < ch + 0.01:
				p[i].y = ch + 0.01
				q[i] = q[i].lerp(p[i], 0.5)   # atrito no chão
	rab["p"] = p
	rab["q"] = q


## D-123: a linha desenhada não atravessa telhado, parede nem mureta. A
## física da linha só tem pontos a cada ~1,25 m: entre dois pontos o traço
## reto cortava a quina do telhado. Aqui o desenho ganha pontos extras
## empurrados para fora das mesmas formas que seguram a linha na física
## (Obstacles). Só o desenho muda; a física continua a mesma.
## D-352: a linha da avoada caída (no chão, nos telhados) se dobrava em
## "V" (o Lucas: "a linha fica cheia de V's"): a física só segura a linha
## esticada; deitada, os pedaços de ~1,25 m se dobram em sanfona. Só no
## desenho e só embaixo (nos obstáculos e no chão; no céu, onde a linha
## encosta em outra, o bico é de verdade e fica): cada dobra fechada vira
## curva (o ponto do bico vai para perto da média dos vizinhos).
func _sem_vs(pts: PackedVector3Array) -> PackedVector3Array:
	var teto := 2.0
	var obs: Obstacles = modo.world.obstacles
	if obs != null and not obs.vazio():
		teto = obs.altura_max + 0.5
	return sem_vs(pts, teto)


## Só o desenho: abaixo de `teto`, as dobras mais fechadas que 95° são
## alisadas (duas passadas, puxando o ponto para o meio dos vizinhos sem
## descer). Em cima de tudo (no céu) a linha fica como a física deixou.
static func sem_vs(pts: PackedVector3Array, teto: float) -> PackedVector3Array:
	if pts.size() < 3:
		return pts
	var out := pts.duplicate()
	for volta in 2:
		for j in range(1, out.size() - 1):
			var p := out[j]
			if p.y > teto:
				continue
			var a := p - out[j - 1]
			var b := out[j + 1] - p
			if a.length_squared() < 1e-6 or b.length_squared() < 1e-6:
				continue
			if a.angle_to(b) > deg_to_rad(95.0):
				var meio := (out[j - 1] + out[j + 1]) * 0.5
				out[j] = Vector3(lerpf(p.x, meio.x, 0.75), maxf(p.y, meio.y), lerpf(p.z, meio.z, 0.75))
	return out


func _linha_visual(pts: PackedVector3Array) -> PackedVector3Array:
	var obs: Obstacles = modo.world.obstacles
	if obs == null or obs.vazio() or pts.size() < 2:
		return pts
	var saida := PackedVector3Array()
	var mexeu := false
	var cam := _camera.global_position if _camera != null else Vector3.ZERO
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		saida.append(a)
		if minf(a.y, b.y) > obs.altura_max:
			continue
		# D-137: longe da câmera (mais de 45 m) ninguém vê o desvio de 2 cm
		# (D-142: 30 m)
		if cam.distance_squared_to(a) > 900.0 and cam.distance_squared_to(b) > 900.0:
			continue
		# D-142: trecho onde não tem nenhum obstáculo (células vazias nas pontas
		# e no meio): não precisa procurar ponto a ponto
		var m := (a + b) * 0.5
		var cel := Obstacles.CELULA_LARGA   # D-329: as células de 8 m de antes
		if not obs.ocupada8.has(Vector2i(floori(a.x / cel), floori(a.z / cel))) \
				and not obs.ocupada8.has(Vector2i(floori(b.x / cel), floori(b.z / cel))) \
				and not obs.ocupada8.has(Vector2i(floori(m.x / cel), floori(m.z / cel))):
			continue
		# D-180: um ponto a cada 40 cm (era 20 cm, até 24 por trecho): o desvio
		# de 2 cm nos telhados continua; metade das consultas por quadro
		var n := clampi(ceili(a.distance_to(b) / 0.4), 1, 12)
		for k in range(1, n):
			var p := a.lerp(b, float(k) / n)
			var c := obs.contato(p)
			if not c.is_empty():
				saida.append(p + (c[0] as Vector3) * (float(c[1]) + 0.02))
				mexeu = true
	saida.append(pts[pts.size() - 1])
	return saida if mexeu else pts


## D-228: a pipa chegou na mão: a rabiola (que vinha arrastando do céu e
## podia ter ficado pendurada para fora da laje, atrás da mureta) fica
## pendurada da pipa até o chão e o resto amontoado no chão ali na frente, à
## vista enquanto você enrola (o Lucas via a animação de enrolar sem a
## rabiola nas avoadas e aparadas).
func _rabiola_amontoar(rab: Dictionary, v: Node3D, def: KiteDefinition, frente_p := Vector3.ZERO) -> void:
	if rab.is_empty() or not is_instance_valid(v):
		return
	var p: PackedVector3Array = rab["p"]
	var q: PackedVector3Array = rab["q"]
	var n := p.size()
	var a := _rabiola_ancora(v, def)
	var chao := a.y - 1.2
	if Bairro.solidos != null:
		chao = Bairro.solidos.chao(a.x, a.z, a.y)
	var seg := float(rab["seg"])
	var dir_g := frente_p if frente_p != Vector3.ZERO else _guardar_dir   # D-331: também o xepeiro
	var frente := Vector3(dir_g.x, 0.0, dir_g.z)
	if frente.length() < 0.1:
		frente = Vector3(0.0, 0.0, -1.0)
	frente = frente.normalized()
	# o monte fica à frente e à direita (atrás da pipa, a pipa na mão o escondia)
	var monte := Vector3(a.x, chao + 0.01, a.z) + frente * 0.7 + frente.cross(Vector3.UP) * 0.6
	var h := 0.0
	for i in n:
		var pt: Vector3
		if a.y - h > chao + 0.02:
			pt = a + Vector3(0.0, -h, 0.0)
			h += seg
		else:
			# espiral no chão (as voltas da rabiola amontoada)
			var k := float(i) * 1.9
			var r := 0.08 + 0.012 * float(i)
			pt = monte + Vector3(cos(k) * minf(r, 0.35), 0.0, sin(k) * minf(r, 0.35))
		p[i] = pt
		q[i] = pt
	rab["p"] = p
	rab["q"] = q


## D-123: ponta da rabiola na pipa.
func _rabiola_ancora(v: Node3D, def: KiteDefinition) -> Vector3:
	if v.has_method("no_desenho"):
		return v.global_transform * (v.call("no_desenho", def.tail_attach) as Vector3)   # D-176
	return v.global_transform * def.tail_attach


func _desenhar_rabiolas_guardadas(delta: float) -> void:
	_desenhar_rabiolas_dos_xepeiros(delta)   # D-331
	# as pipas nas costas andam junto com o pipeiro
	for k in _costas.size():
		if is_instance_valid(_costas[k]) and not _corpos.is_empty():
			(_costas[k] as Node3D).global_transform = _guardar_costas(k)
	if _guardar_ativo():
		var g := _guardando
		var rab: Dictionary = g.get("rab", {})
		if not rab.is_empty() and is_instance_valid(g["v"]):
			var pts_r := _rabiola_com_voltas(rab, g["v"], _ponto_de_enrolar(rab, g["v"]) if int(g["fase"]) == 5 else Vector3.INF, delta)
			_linhas.call("desenhar_cadeia", pts_r, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 2)
			_linhas.call("desenhar_fitinhas", pts_r, rab["cores"], Time.get_ticks_msec() / 1000.0, 0.09)   # D-159: enrolando, fitas mais curtas
		# a linha puxando a pipa até a mão enquanto ela chega
		if int(g["fase"]) == 1 and is_instance_valid(g["v"]):
			var mao := _guardar_segura(true).origin + Vector3(0.0, -0.15, 0.15)
			if _primeira_pessoa and _maos != null and _maos.visible:
				mao = _maos.call("ponto_linha_no_mundo", _camera, 1.5)
			var cab := (g["v"] as Node3D).global_transform * (g["def"] as KiteDefinition).tow_point
			var cor: Color = Estilos.LINHAS[modo.you_line]["cor"] if bool(g["sua"]) else g.get("cor", Color(0.85, 0.85, 0.85))
			_linhas.call("desenhar_cadeia", _linha_visual(PackedVector3Array([mao, mao.lerp(cab, 0.5) + Vector3(0.0, -0.08 * mao.distance_to(cab) / 3.0, 0.0), cab])), cor, 0.0012, 1.0, 4)
	for item in _pilha:
		var d: Dictionary = item
		var r: Dictionary = d["rab"]
		if r.is_empty() or not is_instance_valid(d["v"]):
			continue
		if bool(r.get("enrolada", false)):
			var pts_e := _rabiola_com_voltas(r, d["v"], Vector3.INF, delta)
			_linhas.call("desenhar_cadeia", pts_e, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 1)
			_linhas.call("desenhar_fitinhas", pts_e, r["cores"], 0.0, 0.05)   # D-159: enrolada: fitas curtinhas
			continue
		if float(r.get("parada", 0.0)) < 3.0:
			r["parada"] = float(r.get("parada", 0.0)) + delta
			_rabiola_passo(r, _rabiola_ancora(d["v"], d["def"]), minf(delta, 1.0 / 30.0))
		_linhas.call("desenhar_cadeia", r["p"], Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 1)
		_linhas.call("desenhar_fitinhas", r["p"], r["cores"], 0.0, 0.05)


## D-143: ponto i (de n) da rabiola enrolada, no espaço da pipa — como se faz
## de verdade (fotos do Lucas): pelas costas, ao longo da vareta do meio, do
## bico de cima ao bico de baixo e de volta, dando a volta em cada bico; as
## idas ficam lado a lado, juntinhas da vareta, e as fitinhas ficam penduradas.
func _volta_local(rab: Dictionary, i: int, n: int) -> Vector3:
	# D-184: a pipa é desenhada 30% maior em volta do cabresto (D-176): as
	# voltas vão no mesmo tamanho, senão ficavam na frente do papel
	var tow: Vector3 = rab.get("tow", Vector3.ZERO)
	return tow + (_volta_local_fisica(rab, i, n) - tow) * float(rab.get("escala", KiteView.ESCALA_DESENHO))   # D-315


func _volta_local_fisica(rab: Dictionary, i: int, n: int) -> Vector3:
	var topo: Vector3 = rab.get("topo", rab["sup"])
	var base: Vector3 = rab.get("base", rab["inf"])
	# D-144: a volta de cima é na ponta da vareta (no bico), não no cabresto
	var cima := Vector3(0.0, topo.y + 0.012, 0.0)   # D-145: por cima do bico (a volta abraça a ponta da vareta)
	var baixo := Vector3(0.0, base.y + 0.004, 0.0)
	var comp := float(rab["seg"]) * float(n - 1)
	var idas := clampf(round(comp / maxf(0.2, cima.distance_to(baixo) + 0.06)), 2.0, 16.0)
	var u := float(i) / maxf(1.0, float(n - 1)) * idas
	var ida := minf(floorf(u), idas - 1.0)
	var f := u - ida
	# cada ida um pouquinho para um lado da vareta (feixe junto da vareta)
	var lado := Vector3((fmod(ida, 4.0) - 1.5) * 0.004, 0.0, 0.0)
	var de := baixo if int(ida) % 2 == 0 else cima
	var para := cima if int(ida) % 2 == 0 else baixo
	const VOLTA := 0.14   # pedaço da ida que é a volta no bico
	if f > 1.0 - VOLTA:
		var a := (f - (1.0 - VOLTA)) / VOLTA * TAU
		var sinal := 1.0 if para == cima else -1.0
		return para + lado + Vector3(0.0, 0.018 * sin(a) * sinal, -0.014 * cos(a))
	return de.lerp(para, f / (1.0 - VOLTA)) + lado + Vector3(0.0, 0.0, -0.012)


## Onde a mão está enrolando agora (no mundo): a próxima volta, um pouco à frente.
func _ponto_de_enrolar(rab: Dictionary, v: Node3D) -> Vector3:
	var n := (rab["p"] as PackedVector3Array).size()
	var i := clampi(int(rab.get("voltas", 0)), 0, n - 1)
	return v.global_transform * (_volta_local(rab, i, n) + Vector3(0.0, 0.0, -0.03))


## D-140: a rabiola com as voltas já dadas presas na pipa; o resto pende da
## mão (`mao`) ou, sem mão (INF), do último ponto enrolado.
func _rabiola_com_voltas(rab: Dictionary, v: Node3D, mao: Vector3, delta: float) -> PackedVector3Array:
	var p: PackedVector3Array = rab["p"]
	var q: PackedVector3Array = rab["q"]
	var n := p.size()
	var nw := clampi(int(rab.get("voltas", 0)), 0, n)
	var tr := v.global_transform
	for i in nw:
		p[i] = tr * _volta_local(rab, i, n)
		q[i] = p[i]
	if nw < n:
		var resto := {"p": p.slice(nw), "q": q.slice(nw), "seg": rab["seg"], "enrola": 0.0}
		var ancora := mao if mao != Vector3.INF else (p[nw - 1] if nw > 0 else _rabiola_ancora(v, _guardando.get("def", KiteDefinition.pipa_rio())))
		_rabiola_passo(resto, ancora, minf(delta, 1.0 / 30.0))
		var rp: PackedVector3Array = resto["p"]
		var rq: PackedVector3Array = resto["q"]
		for i in rp.size():
			p[nw + i] = rp[i]
			q[nw + i] = rq[i]
	rab["p"] = p
	rab["q"] = q
	return p


## Onde a pipa da animação está agora (para a câmera, as mãos e o boneco).
func _guardar_ponto() -> Vector3:
	var v: Node3D = _guardando.get("v")
	return v.global_position if v != null and is_instance_valid(v) else (modo.players[0]["base"] as Vector3) + Vector3(0.0, 1.1, -0.5)


# ---------------- câmera ----------------

var _ultimo_toque_ms := -100000
var _botao_pular: Button
## D-226: bambu (vara de ~4,5 m) para alcançar avoada alta
const BAMBU_COMPRIMENTO := 4.5
var _botao_bambu: Button
var _com_bambu := false
var _bambu_desce := 0.0
var _dir_bambu := Vector3.UP
var _pipa_escondida_bambu := false
var _ponta_pegou := Vector3.ZERO
var _bambu: Node3D


func _alternar_bambu() -> void:
	_com_bambu = not _com_bambu
	if _com_bambu and _com_marimba:
		_alternar_marimba()   # D-320: uma coisa de cada vez na mão
	if not _com_bambu:
		_bambu_desce = 0.0   # baixar: guarda na hora


## D-228: depois de pegar, o bambu desce e é guardado sozinho (era 1 s e o
## tempo só corria podendo andar: com a pipa no alto ele ficava na mão).
const BAMBU_GUARDA := 0.6
## D-228: andando, a vara e as mãos balançam com o passo (no espaço da câmera)
var _bambu_fase := 0.0
var _bambu_balanco := Vector3.ZERO


## A vara sai da mão direita apontando para onde você olha (no mínimo 35°
## para cima): olhando para a linha da avoada, a ponta vai até ela.
func _direcao_bambu() -> Vector3:
	var pitch := deg_to_rad(maxf(_olhar_pitch, 35.0))
	var yaw := deg_to_rad(_olhar_yaw)
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)).normalized()


## D-227: em 1ª pessoa a vara sai de baixo, à direita, segura pelas duas
## mãos (BAMBU_NA_TELA: onde a mão de baixo fica, no espaço da câmera).
const BAMBU_NA_TELA := Vector3(0.16, -0.32, -0.36)


func _mao_do_bambu() -> Vector3:
	if _primeira_pessoa and _camera != null:
		return _camera.global_transform * (BAMBU_NA_TELA + _bambu_balanco)
	var base: Vector3 = modo.players[0]["base"]
	var yaw := deg_to_rad(_olhar_yaw)
	var direita := Vector3(cos(yaw), 0.0, -sin(yaw))
	return base + Vector3(0.0, 1.2, 0.0) + direita * 0.28


func ponta_do_bambu() -> Vector3:
	return _mao_do_bambu() + _direcao_bambu() * (BAMBU_COMPRIMENTO - 0.3)


func _atualizar_bambu(delta: float = 0.0) -> void:
	if not _com_bambu:
		_bambu_desce = maxf(_bambu_desce - delta, 0.0)
	# D-228: o passo balança a vara e as mãos juntas (antes as mãos ficavam
	# paradas na vara enquanto você andava)
	var v := 0.0
	if _andador != null:
		v = clampf(Vector2(_andador.vel.x, _andador.vel.z).length() / 6.0, 0.0, 1.0)
	_bambu_fase += delta * (1.1 + 1.0 * v) * minf(v * 4.0, 1.0)
	var bal := sin(_bambu_fase * TAU) * v
	var passo := absf(sin(_bambu_fase * TAU)) * v
	_bambu_balanco = Vector3(0.03 * bal, -0.025 * passo, 0.02 * bal)
	if not _com_bambu and _bambu_desce <= 0.0:
		if _bambu != null:
			_bambu.visible = false
		if _pipa_escondida_bambu:
			_pipa_escondida_bambu = false
			if is_instance_valid(_pipa_mao):
				_pipa_mao.visible = true
		return
	# D-227: com as duas mãos na vara a pipa da mão fica guardada
	if is_instance_valid(_pipa_mao) and _pipa_mao.visible:
		_pipa_mao.visible = false
		_pipa_escondida_bambu = true
	if _bambu == null:
		_bambu = _criar_bambu()
		add_child(_bambu)
	_bambu.visible = true
	var d := _direcao_bambu()
	if _primeira_pessoa and _camera != null:
		d = (d + _camera.global_transform.basis.x * (0.05 * bal)).normalized()   # a ponta balança junto
	if not _com_bambu:
		d = d.lerp(Vector3(d.x, 0.15, d.z), 1.0 - _bambu_desce / BAMBU_GUARDA).normalized()   # descendo
	_dir_bambu = d
	var origem := _mao_do_bambu()
	var lado := d.cross(Vector3.UP)
	if lado.length() < 0.01:
		lado = Vector3.RIGHT
	var b := Basis(lado.normalized(), d, lado.normalized().cross(d).normalized())
	_bambu.global_transform = Transform3D(b, origem)


## Vara de bambu: gomos verde-amarelados com os nós mais escuros.
func _criar_bambu() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Bambu"
	var gomos := 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.68, 0.36)
	mat.roughness = 0.55
	var mat_no := StandardMaterial3D.new()
	mat_no.albedo_color = Color(0.45, 0.4, 0.2)
	for k in gomos:
		var g := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var r := lerpf(0.03, 0.018, float(k) / gomos)
		c.top_radius = r * 0.95
		c.bottom_radius = r
		c.height = BAMBU_COMPRIMENTO / gomos
		c.radial_segments = 8
		c.rings = 1
		g.mesh = c
		g.material_override = mat
		g.position = Vector3(0.0, (float(k) + 0.5) * BAMBU_COMPRIMENTO / gomos - 0.3, 0.0)
		raiz.add_child(g)
		var n := MeshInstance3D.new()
		var cn := CylinderMesh.new()
		cn.top_radius = r * 1.12
		cn.bottom_radius = r * 1.12
		cn.height = 0.025
		cn.radial_segments = 8
		n.mesh = cn
		n.material_override = mat_no
		n.position = Vector3(0.0, float(k + 1) * BAMBU_COMPRIMENTO / gomos - 0.3, 0.0)
		raiz.add_child(n)
	return raiz
var _botao_roubar: Button   ## D-168
var _botao_carinho: Button  ## D-179
var _cao_perto: Node3D = null
var _mao_roubo := Vector3.ZERO
var _foco_andar := 0.0   ## D-118: 0 = câmera na pipa · 1 = atrás do pipeiro andando


## D-122: o corpo do jogador inteiro (1), só a sombra (2).
var _giro_antes_perfil := INF   ## D-278: para onde ele olhava antes do Perfil
var _d_lado_livre := 0.0        ## D-292: a distância usada para achar o lado livre
var _frente_perfil := Vector3.BACK
var _luz_perfil: OmniLight3D
var _luz_contorno: OmniLight3D   ## D-338
var _chao_brilho: MeshInstance3D   ## D-338


## D-278: o lado (de 8) com a vista livre até o pipeiro, a d metros.
## Começa por onde ele olha e pelo lado da câmera do lobby.
func _lado_livre(pe: Vector3, d: float) -> Vector3:
	var olhando := -(_corpos[0] as Node3D).global_basis.z
	olhando.y = 0.0
	var base_ang := atan2(olhando.x, olhando.z) if olhando.length() > 0.01 else PI
	var candidatos: Array[Vector3] = [Vector3.BACK]
	for k in 8:
		var a := base_ang + PI * 0.25 * k
		candidatos.append(Vector3(sin(a), 0.0, cos(a)))
	var melhor := Vector3.BACK
	var melhor_livre := -1.0
	for f in candidatos:
		var cam := pe + Vector3.UP * 1.43 + f * d
		var livre := minf(_vista_livre(cam, pe + Vector3.UP * 0.92), _vista_livre(cam, pe + Vector3.UP * 0.25))
		if livre >= 1.0:
			return f
		if livre > melhor_livre:
			melhor_livre = livre
			melhor = f
	return melhor


## Quanto do caminho de a até b está livre (1 = todo).
func _vista_livre(a: Vector3, b: Vector3) -> float:
	if Bairro.solidos == null:
		return 1.0
	var n := 24
	for i in range(0, n):
		var t := float(i) / n
		var p := a.lerp(b, t)
		if Bairro.solidos.dentro_de_algo(p, 0.12, 0.05) or _no_varal(p):
			return t
	return 1.0


## A roupa pendurada nos varais (não é parede, mas tapa a vista).
func _no_varal(p: Vector3) -> bool:
	for v in Bairro.varais:
		var a: Vector3 = v[0]
		var b: Vector3 = v[1]
		if p.y < a.y - 0.9 or p.y > a.y + 0.1 or absf(p.z - a.z) > 0.25:
			continue
		if p.x >= minf(a.x, b.x) - 0.2 and p.x <= maxf(a.x, b.x) + 0.2:
			return true
	return false


## D-277: no Perfil, a câmera olha o seu pipeiro de frente e o põe dentro
## do cartão da esquerda da janela (rect_boneco, em pixels da tela).
## D-292: a tela inicial (aba JOGAR do lobby) mostra o pipeiro de frente
func _vitrine_lobby() -> bool:
	return _no_lobby and not perfil_aberto and _lobby != null and not _corpos.is_empty() \
		and String(_lobby.get("aba")) == "jogar"


func _camera_perfil(imediato: bool, rect := Rect2()) -> void:
	if rect.size.x < 1.0:
		rect = rect_boneco
	var c: Node3D = _corpos[0]
	var tela := get_viewport().get_visible_rect().size
	var fov := 50.0
	var tv := tan(deg_to_rad(fov) * 0.5)
	var th := tv * tela.x / maxf(tela.y, 1.0)
	var alto := 2.7   # o pipeiro com folga em cima e embaixo
	var d := alto / maxf(2.0 * tv * rect.size.y / maxf(tela.y, 1.0), 0.05)
	# D-278: na primeira vez, escolhe um lado livre (sem parede, casa ou
	# mureta entre a câmera e ele, da cabeça aos pés) e ele vira para lá
	if is_inf(_giro_antes_perfil):
		_giro_antes_perfil = c.rotation.y
		_frente_perfil = _lado_livre(c.global_position, d)
		_d_lado_livre = d
	elif absf(d - _d_lado_livre) > 0.3:
		# D-292: da tela inicial para o cartão a distância muda: procura de novo
		# um lado sem parede para essa distância
		_frente_perfil = _lado_livre(c.global_position, d)
		_d_lado_livre = d
	var frente := _frente_perfil
	c.rotation.y = atan2(-frente.x, -frente.z)
	var centro := c.global_position + Vector3.UP * 0.96
	var olho := centro + frente * d + Vector3.UP * 0.55   # um pouco de cima: passa por cima de vaso e moita
	# uma luz de frente, fraca, só enquanto o Perfil está aberto (de noite ele sumia no escuro)
	if _luz_perfil == null:
		_luz_perfil = OmniLight3D.new()
		_luz_perfil.name = "LuzPerfil"
		_luz_perfil.omni_range = 7.0
		_luz_perfil.light_energy = 1.1
		_luz_perfil.light_color = Color(1.0, 0.95, 0.88)
		_luz_perfil.shadow_enabled = false
		add_child(_luz_perfil)
	_luz_perfil.visible = true
	_luz_perfil.global_position = centro + frente * 2.2 + Vector3.UP * 0.9
	# D-338: luz de contorno por trás (separa o pipeiro do fundo) e um brilho
	# redondo no chão embaixo dele, como nas telas iniciais de jogo
	if _luz_contorno == null:
		_luz_contorno = OmniLight3D.new()
		_luz_contorno.name = "LuzContorno"
		_luz_contorno.omni_range = 4.5
		_luz_contorno.light_energy = 1.8
		_luz_contorno.light_color = Color(1.0, 0.72, 0.42)
		_luz_contorno.shadow_enabled = false
		add_child(_luz_contorno)
		_chao_brilho = MeshInstance3D.new()
		_chao_brilho.name = "BrilhoNoChao"
		var q := QuadMesh.new()
		q.size = Vector2(2.4, 2.4)
		q.orientation = PlaneMesh.FACE_Y
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color(1.0, 0.9, 0.7, 0.2))
		gr.set_color(1, Color(1.0, 0.9, 0.7, 0.0))
		gt.gradient = gr
		gt.width = 128
		gt.height = 128
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.albedo_texture = gt
		mt.disable_receive_shadows = true
		q.material = mt
		_chao_brilho.mesh = q
		_chao_brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_chao_brilho)
	_luz_contorno.visible = true
	_luz_contorno.global_position = centro - frente * 1.3 + Vector3.UP * 1.0
	_chao_brilho.visible = true
	_chao_brilho.global_position = Vector3(centro.x, (_corpos[0] as Node3D).global_position.y + 0.03, centro.z)
	# D-278: o pipeiro vai para o cartão girando a câmera (sem h_offset, que
	# a deslocava metros para o lado, às vezes para dentro de uma parede)
	var fx := rect.get_center().x / maxf(tela.x, 1.0)
	var fy := rect.get_center().y / maxf(tela.y, 1.0)
	var b := Basis.looking_at(centro - olho, Vector3.UP)
	b = Basis(Vector3.UP, atan((fx - 0.5) * 2.0 * th)) * b
	b = b * Basis(Vector3.RIGHT, -atan((0.5 - fy) * 2.0 * tv))
	var xf := Transform3D(b.orthonormalized(), olho)
	_camera.fov = fov
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	_camera.global_transform = xf if imediato else _camera.global_transform.interpolate_with(xf, 0.25)


func _corpo_jogador(como: int) -> void:
	if _corpos.is_empty():
		return
	var c: Node3D = _corpos[0]
	if c.has_method("so_sombra"):
		c.visible = true
		c.call("so_sombra", como == 2)
	else:
		c.visible = como == 1


var _mira_suave := Vector3.INF   ## D-154: a pipa seguida pela câmera, alisada


## D-154: zoom (o botão dos olhos): 1x, 2x, 4x e volta. Aplicado em cima da
## câmera de cada modo (a abertura sem zoom fica guardada).
const ZOOMS := [1.0, 2.0, 4.0]
var zoom_nivel := 0
var _zoom_atual := 1.0
var _fov_sem_zoom := -1.0
var _botao_zoom: Button


func trocar_zoom() -> void:
	zoom_nivel = (zoom_nivel + 1) % ZOOMS.size()
	if _botao_zoom != null:
		_botao_zoom.set("legenda", "" if zoom_nivel == 0 else "%dx" % int(ZOOMS[zoom_nivel]))
	_avisar("Zoom %dx" % int(ZOOMS[zoom_nivel]) if zoom_nivel > 0 else "Zoom normal")


## D-225: se a conta da câmera estragar (número inválido, NaN), a tela ficava
## só no céu e não voltava (a câmera vai se aproximando do alvo a partir de
## onde estava: inválido continua inválido). Volta para os olhos do pipeiro.
func _camera_sem_nan() -> void:
	var t := _camera.global_transform
	if t.origin.is_finite() and t.basis.x.is_finite() and t.basis.y.is_finite() and t.basis.z.is_finite() \
			and is_finite(_olhar_yaw) and is_finite(_olhar_pitch):
		return
	if not is_finite(_olhar_yaw):
		_olhar_yaw = 0.0
	if not is_finite(_olhar_pitch):
		_olhar_pitch = 0.0
	var base: Vector3 = modo.players[0]["base"]
	if not base.is_finite():
		base = Vector3.ZERO
	_camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(_olhar_pitch), deg_to_rad(_olhar_yaw), 0.0)), base + Vector3(0.0, 1.62, 0.0))
	camera_consertada += 1


var camera_consertada := 0


func _posicionar_camera(imediato: bool) -> void:
	if not _no_lobby and _luz_perfil != null and _luz_perfil.visible:
		_luz_perfil.visible = false   # D-279: a luz do Perfil/Pipeiro é só do lobby
		perfil_aberto = false
	if _fov_sem_zoom > 0.0:
		_camera.fov = _fov_sem_zoom
	if _cam_carinho_aplicado:
		_camera.global_transform = _cam_sem_carinho   # D-182: sem acumular o abaixar
		_cam_carinho_aplicado = false
	_posicionar_camera_sem_zoom(imediato)
	_camera_sem_nan()
	_camera_acima_da_agua()
	if _carinho_ativo() and _no_veiculo == null and not _no_lobby:
		# D-182: abaixa (em primeira pessoa: os olhos descem e olham o cachorro)
		_cam_sem_carinho = _camera.global_transform
		_cam_carinho_aplicado = true
		var k := _carinho_k()
		if _primeira_pessoa:
			var o := _camera.global_position
			var cab := _cabeca_do_cao()
			var d := Vector3(cab.x - o.x, 0.0, cab.z - o.z)
			var dist := d.length()
			d = d / dist if dist > 0.01 else Vector3.FORWARD
			# olhos a ~45 cm acima da cabeça dele e a ~55 cm de distância
			var quer_o := Vector3(cab.x, cab.y + 0.48, cab.z) - d * 0.55
			var olho := o.lerp(quer_o, k)
			var olhar := Basis.looking_at((cab + Vector3(0.0, -0.05, 0.0)) - olho, Vector3.UP)
			_corpo_jogador(2)   # o corpo vira só sombra (as mãos da tela fazem o carinho)
			var b := Quaternion(_camera.global_basis.orthonormalized()).slerp(Quaternion(olhar), k)
			_camera.global_transform = Transform3D(Basis(b), olho)
		else:
			_camera.global_position += Vector3.DOWN * 0.4 * k
	_fov_sem_zoom = _camera.fov
	var quer: float = ZOOMS[zoom_nivel]
	_zoom_atual = quer if imediato else lerpf(_zoom_atual, quer, 1.0 - exp(-10.0 * clampf(get_process_delta_time(), 0.001, 0.1)))
	# abrir o ângulo dividido pelo zoom (pela tangente: 2x mostra metade da altura)
	var meia := deg_to_rad(_fov_sem_zoom * 0.5)
	_camera.fov = clampf(rad_to_deg(2.0 * atan(tan(meia) / _zoom_atual)), 2.0, 120.0)


## D-360: os planos da câmera neste quadro (para não desenhar o que não aparece).
var _frustum: Array[Plane] = []


## D-360: algum pedaço da cadeia (pela caixa que envolve os pontos, com folga
## de `folga` m para a fita e a largura) pode aparecer na tela? Com muitos bots,
## metade das linhas e rabiolas fica atrás ou do lado: o desenho delas (feito
## no processador, ponto a ponto) era o que mais pesava depois da física.
func _na_tela(pts: PackedVector3Array, folga := 0.5) -> bool:
	var n := pts.size()
	if n == 0 or _frustum.is_empty():
		return true
	var mn := pts[0]
	var mx := pts[0]
	for i in range(1, n):
		mn = mn.min(pts[i])
		mx = mx.max(pts[i])
	var c := (mn + mx) * 0.5
	var e := (mx - mn) * 0.5 + Vector3(folga, folga, folga)
	for pl in _frustum:
		var nn := pl.normal
		# os planos da câmera apontam para fora: a caixa toda do lado de fora
		if pl.distance_to(c) - (absf(nn.x) * e.x + absf(nn.y) * e.y + absf(nn.z) * e.z) > 0.0:
			return false
	return true


## D-359: dentro do mar a câmera nunca desce abaixo da água (por baixo não
## tem nada desenhado). Acima das ondas mais altas que chegam ali.
func _camera_acima_da_agua() -> void:
	if Bairro.solidos == null or not Bairro.solidos.com_mar:
		return
	var c := _camera.global_position
	if c.z < Bairro.MAR_BEIRA + 0.5 and c.y < Oceano.ALTURA + 0.6:
		c.y = Oceano.ALTURA + 0.6
		_camera.global_position = c


func _posicionar_camera_sem_zoom(imediato: bool) -> void:
	if not _corpos.is_empty() and _corpos[0].has_method("esconder_cabeca"):
		_corpos[0].call("esconder_cabeca", false)   # só a primeira pessoa esconde (abaixo)
	if _no_veiculo != null and not _no_lobby:
		_camera_veiculo(imediato)
		return
	if _no_lobby:
		# Página inicial: a câmera passeia devagar em volta das lajes.
		# D-095: atrás do pipeiro, na laje, olhando o morro (e o Cristo), com
		# um balanço lento — como na imagem de referência
		var t := Time.get_ticks_msec() / 1000.0
		var base_l: Vector3 = modo.players[0]["base"]
		_corpo_jogador(1)
		if perfil_aberto and rect_boneco.size.x > 1.0 and not _corpos.is_empty():
			_camera_perfil(imediato)
			return
		if _vitrine_lobby():
			# D-292: na tela inicial o pipeiro fica no meio, de frente, posando
			# (como nas telas iniciais dos jogos de ação)
			var tl := get_viewport().get_visible_rect().size
			_camera_perfil(imediato, Rect2(tl.x * 0.3, tl.y * 0.04, tl.x * 0.4, tl.y * 0.96))
			return
		if _luz_perfil != null:
			_luz_perfil.visible = false
		if _luz_contorno != null:
			_luz_contorno.visible = false
			_chao_brilho.visible = false
		if not is_inf(_giro_antes_perfil) and not _corpos.is_empty():
			(_corpos[0] as Node3D).rotation.y = _giro_antes_perfil   # volta a olhar o céu
			_giro_antes_perfil = INF
		var olho2 := base_l + Vector3(1.6 + sin(t * 0.13) * 0.5, 2.1 + sin(t * 0.21) * 0.15, 3.9)
		var alvo_l := base_l + Vector3(-3.0 + sin(t * 0.09) * 2.0, 9.0, -60.0)
		_camera.global_transform = Transform3D(Basis.looking_at(alvo_l - olho2, Vector3.UP), olho2)
		_camera.fov = 60.0
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		return
	var eu := modo.you()
	var base: Vector3 = modo.players[0]["base"]
	if (modo.you_on_hand or (_lanc_fase >= 1 and _lanc_fase <= 3) or _guardar_ativo()) and _primeira_pessoa:
		# D-089: primeira pessoa com a pipa na mão — pelos olhos do pipeiro.
		# Escolhendo: o dedo olha em volta. Na largada: olha a pipa nas mãos
		# (amarrando), anda até a beira (com o balanço do passo) e ergue.
		# D-122: andando pela laje/rua o corpo aparece (olhando para baixo: tronco,
		# pernas e pés; a cabeça fica atrás da câmera). Na largada e guardando,
		# as mãos de primeira pessoa fazem o trabalho e o corpo vira só sombra.
		_corpo_jogador(1 if _corpo_em_1p() else 2)
		if _corpos[0].has_method("esconder_cabeca"):
			_corpos[0].call("esconder_cabeca", true)   # D-132: sem rosto na frente; a sombra continua com cabeça
		var olhos_q := _olhos_largada()
		# D-166: o olhar do dedo por cima da animação (volta devagar ao soltar)
		if _dedos.is_empty() or _joy != null and _dedos.size() == 1 and _dedos.has(_joy.dedo):
			_olhar_anim = _olhar_anim.move_toward(Vector2.ZERO, 90.0 * get_process_delta_time())
		if _olhar_anim != Vector2.ZERO:
			var b_q := olhos_q.basis
			b_q = Basis(Vector3.UP, deg_to_rad(_olhar_anim.x)) * b_q
			b_q = b_q * Basis(Vector3.RIGHT, deg_to_rad(_olhar_anim.y))
			olhos_q.basis = b_q.orthonormalized()
		# D-352: abastecendo, ele olha para baixo (a bobina no chão) e depois volta
		var alvo_rec := 0.0
		if not _recarga.is_empty() and float(_recarga["t"]) > 0.25 and _recarga_k() < 0.92:
			alvo_rec = OLHAR_RECARGA
		_olhar_recarga = move_toward(_olhar_recarga, alvo_rec, 60.0 * get_process_delta_time())
		if _olhar_recarga != 0.0:
			olhos_q.basis = (olhos_q.basis * Basis(Vector3.RIGHT, deg_to_rad(_olhar_recarga))).orthonormalized()
		# D-122: andando, a câmera não pode ficar atrasada (atrasada, o corpo
		# passava à frente dela e aparecia de costas)
		if imediato or _corpo_em_1p():
			_camera.global_transform = olhos_q
		else:
			_camera.global_transform = _camera.global_transform.interpolate_with(olhos_q, 0.3)
		_camera.fov = lerpf(_camera.fov, 90.0, 0.2)   # D-121: mais amplo (era 66); D-157: mais (era 76); D-189: 90 (era 84)
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		return
	if modo.you_on_hand:
		# D-077: pipa na mão — câmera atrás do pipeiro, olhando em volta (o
		# dedo gira); dá para ver as pipas no céu, as lajes e o morro.
		_corpo_jogador(1)
		var yaw := deg_to_rad(_olhar_yaw)
		# D-121: andando, a câmera abaixa o olhar para o corpo inteiro aparecer
		var andando := _andador != null and _andador.rapidez() > 0.3
		_foco_andar = move_toward(_foco_andar, 1.0 if andando else 0.0, (0.05 if andando else 0.012))
		var pit := deg_to_rad(lerpf(_olhar_pitch, minf(_olhar_pitch, -8.0), smoothstep(0.0, 1.0, _foco_andar)))
		var frente := Vector3(-sin(yaw) * cos(pit), sin(pit), -cos(yaw) * cos(pit))
		var ombro := base + Vector3(0.0, 1.6, 0.0)
		var plano := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var olho_m := ombro - plano * 4.0 + Vector3(0.0, 1.2, 0.0) + plano.cross(Vector3.UP) * 0.8
		var quer := Transform3D(Basis.looking_at(frente, Vector3.UP), olho_m)
		if imediato:
			_camera.global_transform = quer
		else:
			_camera.global_transform = _camera.global_transform.interpolate_with(quer, 0.35)
		_camera.fov = lerpf(_camera.fov, 78.0, 0.2)   # D-121: mais amplo (era 62); D-157: mais (era 72)
		return
	var olho := base + Pilot.SHOULDER + Vector3(0.0, 0.2, 0.15)
	if not _primeira_pessoa:
		olho = base + Pilot.SHOULDER + Vector3(1.5, 1.5, 6.5)
	_corpo_jogador(2 if _primeira_pessoa else 1)   # D-122: voando em 1ª pessoa, a sombra continua
	var mira := eu.kite.position if eu != null else olho + Vector3(0.0, 14.0, -22.0)
	# D-154: a pipa anda aos passos da física (no celular, 1 ou 2 por quadro):
	# seguida direto, a câmera (com zoom nela) andava aos trancos e o mapa
	# "tremia". Segue a pipa alisada, no tempo de verdade (não por quadro).
	var dt_cam := clampf(get_process_delta_time(), 0.001, 0.1)
	if imediato or _mira_suave == Vector3.INF or _mira_suave.distance_to(mira) > 25.0:
		_mira_suave = mira
	else:
		_mira_suave = _mira_suave.lerp(mira, 1.0 - exp(-14.0 * dt_cam))
	mira = _mira_suave
	var alvo := mira - olho
	var dist := alvo.length()
	# Zoom (1ª pessoa): a pipa ocupa uns 10% da altura da tela (dá para ver o modelo). Na 3ª pessoa,
	# visão aberta para ver as lajes e as outras pipas.
	var envergadura := 0.6
	# D-074: como no Pipa Combate, a pipa aparece maior e no meio da tela
	# D-157: um pouco mais de visão dos lados e de cima (a pipa ~8,5% da altura; antes 10%)
	# D-189: o Lucas achou pouca visão em 1ª pessoa: a pipa ocupa ~5,5% da
	# altura (era 8,5%) e o ângulo fica entre 40° e 75° (era 15° a 63°: com a
	# pipa longe a câmera fechava em 15°, quase um binóculo)
	var fov := clampf(rad_to_deg(envergadura / maxf(dist, 1.0)) / 0.055, 40.0, 75.0)
	if not _primeira_pessoa:
		fov = 66.0   # D-121: era 50; D-157: era 58
	var guinada := atan2(-alvo.x, -alvo.z)
	var elevacao := rad_to_deg(atan2(alvo.y, Vector2(alvo.x, alvo.z).length()))
	# A pipa fica um pouco acima do meio (acima dos textos de baixo). A câmera
	# também olha para baixo do horizonte: afundando a pipa, ela continua na
	# tela (D-059).
	var inclinacao := clampf(elevacao - fov * 0.06, -45.0, 75.0)
	# D-118: terceira pessoa andando — a câmera desce para trás do pipeiro e
	# olha para a frente (o corpo inteiro aparece); parado, volta a seguir a pipa
	if not _primeira_pessoa:
		var andando := _andador != null and _andador.rapidez() > 0.3
		_foco_andar = move_toward(_foco_andar, 1.0 if andando else 0.0, (0.05 if andando else 0.012))
		if _foco_andar > 0.0:
			var tras := Vector3(sin(guinada), 0.0, cos(guinada))
			var lado := Vector3(cos(guinada), 0.0, -sin(guinada))
			var f := smoothstep(0.0, 1.0, _foco_andar)
			olho = olho.lerp(base + tras * 4.3 + lado * 0.7 + Vector3(0.0, 2.4, 0.0), f)
			inclinacao = lerpf(inclinacao, -12.0, f)
	# D-143: dando o nó, a cabeça acompanha o que as mãos fazem: olha para o
	# chão quando a lata desce e a mão pega a ponta da sua linha, depois para
	# as mãos dando as voltas e, no fim, volta para a pipa (sem zoom)
	var t_no := _no_t
	if _vitrine_no:
		t_no = fmod(modo.world.time, NO_DURACAO + 0.6)
	if t_no >= 0.0 and _primeira_pessoa:
		var olhar_baixo := -62.0 if t_no < 1.5 else -38.0
		var k_no := smoothstep(0.0, 0.5, t_no) * (1.0 - smoothstep(NO_DURACAO - 0.5, NO_DURACAO, t_no))
		inclinacao = lerpf(inclinacao, olhar_baixo, k_no)
		fov = lerpf(fov, 72.0, k_no)
	var desejada := Transform3D(Basis.from_euler(Vector3(deg_to_rad(inclinacao), guinada, 0.0)), olho)
	if imediato:
		_camera.global_transform = desejada
		_camera.fov = fov
	else:
		# segue a pipa o tempo todo, com um atraso pequeno e suave (D-074);
		# D-154: no tempo de verdade (antes 30% por quadro: com o FPS mudando,
		# a câmera andava aos trancos)
		_camera.global_transform = _camera.global_transform.interpolate_with(desejada, 1.0 - exp(-21.0 * dt_cam))
		_camera.fov = lerpf(_camera.fov, fov, 1.0 - exp(-5.0 * dt_cam))
	# Tremor (corte): deslocamento pequeno da imagem, que some rápido.
	_camera.h_offset = randf_range(-1.0, 1.0) * _tremor * 0.02
	_camera.v_offset = randf_range(-1.0, 1.0) * _tremor * 0.02
	_tremor = maxf(0.0, _tremor - 0.06)


## D-089: os olhos do pipeiro com a pipa na mão (e na largada).
func _olhos_largada() -> Transform3D:
	var base: Vector3 = modo.players[0]["base"]
	if _guardar_ativo() and bool(_guardando["na_mao"]) and _lanc_fase == 0:
		# D-106: olha a pipa que está guardando (e o canto da laje no fim)
		var olho_g := base + Vector3(0.0, 1.62, 0.0)
		var mira_g := _guardar_ponto()
		if int(_guardando["fase"]) == 1:
			mira_g = mira_g.lerp(_guardar_segura(true).origin, 0.5)
		if _andar_guardando():
			# D-150: o dedo olha em volta; a pipa nas mãos vem junto (fica na frente)
			_olhar_pitch = clampf(_olhar_pitch, -55.0, 25.0)
			var yw := deg_to_rad(_olhar_yaw)
			var pt := deg_to_rad(_olhar_pitch)
			var fr := Vector3(-sin(yw) * cos(pt), sin(pt), -cos(yw) * cos(pt))
			_guardar_dir = Vector3(fr.x, 0.0, fr.z).normalized()
			return Transform3D(Basis.looking_at(fr, Vector3.UP), olho_g)
		return Transform3D(Basis.looking_at(mira_g - olho_g + Vector3(0.0, 0.001, 0.0), Vector3.UP), olho_g)
	if _lanc_fase >= 1 and _lanc_fase <= 3:
		var pose := _pose_largada()
		var olho: Vector3 = (pose["corpo"] as Vector3) + Vector3(0.0, 1.62, 0.0)
		var pipa: Vector3 = pose["pipa"]
		var mira := pipa
		if _buscando():
			mira = pose["olha"]
			olho.y += 0.025 * sin(_lanc_t * TAU * 1.8)
			if _lanc_t > BUSCA_IR and _lanc_t < BUSCA_IR + BUSCA_PEGAR:
				olho.y -= 0.45 * sin((_lanc_t - BUSCA_IR) / BUSCA_PEGAR * PI)   # abaixa para pegar
		match _lanc_fase:
			2:
				# andando: balança com o passo e olha para a frente, a pipa embaixo
				olho.y += 0.025 * sin(_lanc_t * TAU * 1.8)
				olho.x += 0.012 * sin(_lanc_t * PI * 1.8)
				mira = pipa + Vector3(0.0, 0.25, -3.0)
			3:
				var fr3 := _lanc_frente if _lanc_frente != Vector3.ZERO else _frente_plana()
				mira = pipa + Vector3(0.0, 1.2, 0.0) + fr3 * 3.0
		if _lanc_fase == 1 and not _buscando():
			# D-235: olha a pipa na frente (de leve para baixo), não o chão
			var fr1 := _lanc_frente if _lanc_frente != Vector3.ZERO else _frente_plana()
			mira = pipa + Vector3(0.0, 0.0, 0.0) + fr1 * 1.0
		return Transform3D(Basis.looking_at(mira - olho, Vector3.UP), olho)
	var yaw := deg_to_rad(_olhar_yaw)
	var pit := deg_to_rad(_olhar_pitch)
	var frente := Vector3(-sin(yaw) * cos(pit), sin(pit), -cos(yaw) * cos(pit))
	var olho2 := base + Vector3(0.0, 1.62, 0.0)
	# D-122: o olho sai do osso da cabeça do próprio corpo (que olha para onde a
	# câmera olha) e fica logo à frente do rosto: a cabeça e o boné ficam atrás
	# da câmera; olhando para baixo, aparecem o tronco, as pernas e os pés
	if _corpo_em_1p() and _corpos[0].has_method("olho"):
		var cab: Vector3 = _corpos[0].call("olho")
		# D-133: olhando para baixo o olho vai mais à frente do peito (antes dava
		# para ver o lado de dentro da camisa)
		var baixo2 := clampf((-_olhar_pitch - 15.0) / 50.0, 0.0, 1.0)
		olho2 = Vector3(base.x, cab.y + 0.07 - 0.05 * baixo2, base.z) + Vector3(-sin(yaw), 0.0, -cos(yaw)) * (0.18 + 0.27 * baixo2)
	return Transform3D(Basis.looking_at(frente, Vector3.UP), olho2)


func _corpo_em_1p() -> bool:
	return _primeira_pessoa and modo.you_on_hand and _lanc_fase == 0 and not _guardar_ativo()


func _olhando_os_pes() -> bool:
	return _corpo_em_1p() and _olhar_pitch < -25.0


## D-089: atualiza as mãos com o que a física está fazendo (ou com a fase da largada).
func _atualizar_maos(eu: Flyer, delta: float) -> void:
	if _maos == null:
		return
	# D-133: com a pipa na mão e nada para fazer, os braços ficam no corpo
	# (antes as mãos apareciam segurando uma linha que não existia)
	var segurando: bool = not (modo.linha_na_mao as Dictionary).is_empty()
	var ocupado := _lanc_fase > 0 or _guardar_ativo() or _no_t >= 0.0 or segurando or (eu != null and not eu.cut) or _carinho_ativo()
	# D-137: sem nada nas mãos, elas aparecem soltas (balançando ao andar),
	# sem linha; olhando para os pés, vale o corpo (não as mãos da tela)
	# D-139: no carro, em primeira pessoa, as mãos ficam no volante
	var no_carro := _no_veiculo != null and String(_no_veiculo.get("tipo")) == "carro"
	# D-306: com a pipa e a carretilha na mão, olhando para baixo elas
	# continuam na mão (antes sumiam a partir de 25° para baixo). D-316: só na
	# conta do que aparece; para o resto a pipa na mão não é "ocupado" (assim
	# ela continua carregada na mão; na 0.124 ficava invisível)
	var mostrar := _primeira_pessoa and not _no_lobby and (_no_veiculo == null or no_carro) \
		and not (_olhando_os_pes() and not ocupado and not modo.you_on_hand)
	_maos.visible = mostrar
	# D-164: com as mãos da tela aparecendo, as do corpo somem (eram 3 mãos)
	if not _corpos.is_empty() and _corpos[0].has_method("esconder_bracos"):
		_corpos[0].call("esconder_bracos", mostrar and _primeira_pessoa and _no_veiculo == null)
	if not mostrar:
		_mostrar_pipa_carregada(false)
		return
	var estado := {"modo": "voo"}
	if no_carro:
		var pg: Array = _no_veiculo.call("pegada_volante")
		if pg.size() >= 4:
			var inv_c := _camera.global_transform.affine_inverse()
			_maos.call("atualizar", _camera, {"modo": "volante", "e": inv_c * (pg[0] as Vector3), "d": inv_c * (pg[1] as Vector3), "giro": float(pg[3])}, delta)
		return
	if _carinho_ativo():
		# D-182: a mão direita desce até a cabeça do cachorro e faz carinho
		var inv_k := _camera.global_transform.affine_inverse()
		_maos.call("atualizar", _camera, {"modo": "carinho", "ponto": inv_k * _mao_carinho(), "r": _carinho_mao_k()}, delta)
		return
	if _vitrine_maos:
		# captura: parado, puxando, mandando, desbicando, amarrando, erguendo
		var t := modo.world.time
		estado = {"modo": "voo", "tensao": 6.0, "lado": 1.0}
		if t < 4.0:
			pass
		elif t < 8.0:
			estado["haul"] = 3.0
		elif t < 12.0:
			estado["haul"] = -3.0
		elif t < 16.0:
			estado["desbico"] = fmod(t - 12.0, 0.6)
			estado["lado"] = 1.0 if fmod(t, 1.2) < 0.6 else -1.0
		elif t < 19.0:
			estado = {"modo": "amarrar", "fase": (t - 16.0) / 3.0, "pipa": Vector3(0.0, -0.45, -0.55)}
		else:
			estado = {"modo": "erguer", "fase": (t - 19.0) / 3.0, "pipa": Vector3(0.0, -0.1 + (t - 19.0) * 0.12, -0.55)}
		if _vitrine_no:
			estado = {"modo": "no_linha", "t": fmod(t, NO_DURACAO + 0.6), "dur": NO_DURACAO, "lata": Vector3(0.12, -0.9, -0.5)}
			_maos.set("cor_avoada", Color(0.92, 0.92, 0.92))
		_maos.call("atualizar", _camera, estado, delta)
		return
	if _lanc_fase >= 1 and _lanc_fase <= 3:
		var pose := _pose_largada()
		var duracao: float = [1.0, LARGADA_AMARRAR, LARGADA_ANDAR, LARGADA_ERGUER][_lanc_fase]
		var inv := _camera.global_transform.affine_inverse()
		var t_fase := _t_amarrar() if _lanc_fase == 1 else _lanc_t
		estado = {"modo": ["", "amarrar", "andar", "erguer"][_lanc_fase],
			"fase": clampf(t_fase / duracao, 0.0, 1.0),
			"pipa": inv * (pose["pipa"] as Vector3),
			"uma_mao": _lanc_fase >= 2}   # D-206: joga com a direita; a esquerda com a carretilha
		if _buscando():
			# D-149: andando até a pipa e voltando com ela (mãos de quem anda)
			estado = {"modo": "andar", "fase": clampf(_lanc_t / _busca_total(), 0.0, 1.0), "pipa": inv * (pose["pipa"] as Vector3)}
		if _pipa_mao != null and _pipa_mao.visible:
			estado["pipa_t"] = inv * _pipa_mao.global_transform
			estado["corpo"] = inv.basis * Basis(Vector3.UP, _corpos[0].rotation.y)
			estado["cabresto"] = inv * (_pipa_mao.global_transform * (_pipa_mao.call("ponto_do_no") as Vector3))   # D-255: cabresto curto
			if _lanc_fase >= 2:
				estado["pegada"] = inv * (_pipa_mao.global_transform * (_pipa_mao.call("ponto_da_pegada") as Vector3))
	elif _guardar_ativo() and bool(_guardando["na_mao"]):
		# D-106: pega a pipa, desfaz o nó e põe no canto
		var inv2 := _camera.global_transform.affine_inverse()
		var gv2: Node3D = _guardando["v"]
		var f2 := int(_guardando["fase"])
		var tt: float = _guardando["t"]
		var perto := inv2 * gv2.global_position
		if f2 == 5:
			# D-140: a direita dá as voltas da rabiola; a esquerda segura a pipa
			var rab_m: Dictionary = _guardando["rab"]
			estado = {"modo": "enrolar", "pipa": perto, "ponto": inv2 * _ponto_de_enrolar(rab_m, gv2)}
		elif f2 == 2:
			estado = {"modo": "amarrar", "fase": 1.0 - clampf(tt / GUARDAR_TIRAR, 0.0, 1.0), "pipa": perto,
				"pipa_t": inv2 * gv2.global_transform, "corpo": inv2.basis * Basis(Vector3.UP, _corpos[0].rotation.y),
				"cabresto": inv2 * (gv2.global_transform * (_guardando["def"] as KiteDefinition).tow_point)}
		elif f2 == 1:
			# D-141: a pipa vindo: as mãos continuam puxando a linha (mão sobre
			# mão) até ela chegar
			estado = {"modo": "recolher", "t": tt}
		elif perto.length() < 1.1:
			# segurando pelos lados; no fim da fase 3 solta no chão
			var solta := clampf(tt / GUARDAR_POR, 0.0, 0.999) if f2 == 4 else 0.0
			estado = {"modo": "erguer" if f2 == 4 else "andar", "fase": solta, "pipa": perto}
		else:
			estado = {"modo": "mao"}
	elif _no_t >= 0.0:
		# D-139: o nó: a lata vai para o chão, a mão direita pega a ponta da sua
		# linha, as duas mãos dão as voltas e apertam
		var lata_cam := _camera.global_transform.affine_inverse() * (_lata.global_position if _lata != null else _lata_chao())
		estado = {"modo": "no_linha", "t": _no_t, "dur": NO_DURACAO, "lata": lata_cam}
		var av_no: Flyer = (modo.linha_na_mao as Dictionary).get("av")
		_maos.set("cor_avoada", _cor_de.get(av_no, Color(0.85, 0.85, 0.85)))   # D-220
		_maos.set("cor_linha", Estilos.LINHAS[modo.you_line]["cor"])
		_maos.set("cores_linha", Estilos.LINHAS[modo.you_line].get("cores", []))
	elif modo.enrolando_avoou:
		# D-218: avoou: o dedo no furo, enrolando a linha que ficou até a ponta
		estado = {"modo": "recolher", "t": 0.0, "giro": 5.0}   # D-219: enrolando rápido
		_maos.set("cor_linha", Estilos.LINHAS[modo.you_line]["cor"])
		_maos.set("cores_linha", Estilos.LINHAS[modo.you_line].get("cores", []))
	elif not ocupado:
		var v := 0.0
		if _andador != null:
			v = clampf(Vector2(_andador.vel.x, _andador.vel.z).length() / 6.0, 0.0, 1.0)
		estado = {"modo": "solto", "vel": v, "no_ar": _andador != null and absf(_andador.vel.y) > 0.5}
		if _carregando_pipa():
			# D-235: andando com a pipa equipada na mão direita (a carretilha na
			# esquerda), como no Manda Busca
			estado = {"modo": "andar", "uma_mao": true, "fase": 0.0, "pipa": PIPA_CARREGADA + _bambu_balanco * 1.3}
			# D-255: a mão na vareta do meio, embaixo (não no cabresto)
			# D-337: a pipa vai para o lugar deste quadro antes (antes a mão
			# mirava a pipa do quadro anterior: andando, ficava para trás)
			_mostrar_pipa_carregada(_lanc_fase == 0)
			if _pipa_carregada != null and _pipa_carregada.visible:
				estado["pegada"] = _camera.global_transform.affine_inverse() * (_pipa_carregada.global_transform * (_pipa_carregada.call("ponto_da_pegada") as Vector3))
			if _inspec_t >= 0.0:
				var ps2 := _inspec_pose()
				estado["giro_mao"] = float(ps2["giro"])
				estado["carr_mostra"] = float(ps2["c"])
				estado["carr_giro"] = float(ps2["cg"])
	elif modo.you_on_hand or eu == null:
		estado = {"modo": "mao"}
	else:
		estado["arm"] = eu.pilot.arm_offset
		estado["tensao"] = eu.tension
		estado["haul"] = eu.input.haul_speed
		estado["desbico"] = eu.tenteio_age
		estado["lado"] = _ultimo_lado
		estado["puxao"] = eu.pilot.is_pulling(modo.world.time)
		estado["sem_carretilha"] = segurando   # D-232: antes do nó, a linha nas duas mãos
		if _no_na_carretilha():
			# D-221: o nó já passou para a carretilha: na mão é a linha da avoada
			_maos.set("cor_linha", _cor_de.get(eu, Estilos.LINHAS[modo.you_line]["cor"]))
			_maos.set("cores_linha", [])
		else:
			_maos.set("cor_linha", Estilos.LINHAS[modo.you_line]["cor"])
			_maos.set("cores_linha", Estilos.LINHAS[modo.you_line].get("cores", []))
	if (_com_bambu or _bambu_desce > 0.0) and _bambu != null and _bambu.visible:
		# D-227: as duas mãos na vara (a carretilha some)
		estado = {"modo": "bambu", "base": BAMBU_NA_TELA + _bambu_balanco, "dir": _camera.global_transform.basis.inverse() * _dir_bambu}
	if not (modo.rabiola_na_mao as Dictionary).is_empty() and _maos_puxando_ok():
		# D-323: puxando a rabiola da avoada, mão sobre mão
		var ms := _maos_puxando()
		estado = {"modo": "mao_sobre_mao", "d": ms["d"], "e": ms["e"], "gd": ms["gd"], "ge": ms["ge"]}
	if not _recarga.is_empty() and not _com_bambu and not _com_marimba:
		# D-323: enrolando a linha do rolo na carretilha
		estado = {"modo": "recolher", "t": 0.0, "giro": 6.0 if float(_recarga["t"]) >= RECARGA_PREPARO else 0.0}
		_maos.set("cor_linha", Estilos.LINHAS[modo.you_line]["cor"])
		_maos.set("cores_linha", Estilos.LINHAS[modo.you_line].get("cores", []))
	if _com_marimba:
		# D-320: a lata na mão esquerda, a direita na linha
		estado = {"modo": "marimba", "lata": LATA_NA_TELA + _bambu_balanco, "mao_d": _mao_d_tela(),
			"joga": clampf(1.0 - _marimba_jogou_t / 0.35, 0.0, 1.0)}
	_mostrar_pipa_carregada(String(estado.get("modo", "")) == "andar" and bool(estado.get("uma_mao", false)) and _lanc_fase == 0)
	_maos.call("atualizar", _camera, estado, delta)
	_colar_pipa_na_mao(estado)
	_rolo_da_rabiola(delta)   # D-348


## D-340: a pipa carregada fica presa no punho de verdade: depois que a mão
## chega (com o atraso dela, o tamanho do modelo e a tela do celular), a pipa
## anda o que falta para o bico ficar dentro da mão fechada. A mão mira a
## pipa do quadro (não esta posição corrigida): não tem como ir derivando.
func _colar_pipa_na_mao(estado: Dictionary) -> void:
	if _pipa_carregada == null or not _pipa_carregada.visible or not estado.has("pegada"):
		return
	var punho: Vector3 = _maos.call("ponto_mao_no_mundo", _camera, "d")
	var bico: Vector3 = _pipa_carregada.global_transform * (_pipa_carregada.call("ponto_da_pegada") as Vector3)
	var falta := punho - bico
	if falta.length() > 0.3:
		return   # a mão ainda está chegando (acabou de pegar)
	_pipa_carregada.global_position += falta


## D-339: INSPECIONAR (como olhar a arma nos jogos de tiro): a mão levanta a
## pipa pelo bico de baixo e mostra reta, vira para mostrar o lado direito,
## depois o esquerdo; aí abaixa e a esquerda mostra a carretilha (de frente,
## de um lado e do outro). Só desenho: nada muda na partida.
const INSPEC_PIPA := Vector3(0.04, 0.17, -0.66)   ## a pipa reta na frente dos olhos (espaço da câmera)
const INSPEC_DURA := 11.2                        ## s: a inspeção inteira (D-346: só a frente)
const INSPEC_GIRO := 1.15                        ## rad: o quanto vira para cada lado
var _botao_inspec: Button
var _inspec_t := -1.0   ## -1: parado; senão, o tempo da inspeção


func _pode_inspecionar() -> bool:
	return _carregando_pipa() and _primeira_pessoa and not _pulando_agora()


func _pulando_agora() -> bool:
	return _andador != null and not _andador.no_chao


func _alternar_inspecionar() -> void:
	if _inspec_t >= 0.0:
		_inspec_t = -1.0
	elif _pode_inspecionar():
		_inspec_t = 0.0


## D-361: o Lucas: "a opção de desequipar a pipa e a linha para ficar com as
## mãos vazias". Com a pipa na mão (parado no chão, sem nada acontecendo),
## MÃOS LIVRES guarda a pipa e a carretilha: as mãos ficam soltas (1ª pessoa)
## e os braços descem do lado do corpo (3ª pessoa). PEGAR A PIPA (ou Colocar
## no Alto) pega de volta. Só o que está na mão: nada muda na partida.
var _maos_livres := false
var _botao_maos: Button


func _pode_maos_livres() -> bool:
	if modo == null or not modo.you_on_hand or _no_lobby:
		return false
	if _maos_livres:
		return _lanc_fase == 0
	return _carregando_pipa()


func _alternar_maos_livres() -> void:
	if not _pode_maos_livres():
		return
	_maos_livres = not _maos_livres
	_inspec_t = -1.0
	if _sons != null:
		_sons.call("tocar", "papel_pipa", 0.25, 0.95 if _maos_livres else 1.05)
	_avisar("Pipa e carretilha guardadas: mãos livres." if _maos_livres else "Pegou a pipa e a carretilha.")


func _atualizar_maos_livres() -> void:
	if modo != null and not modo.you_on_hand:
		_maos_livres = false   # subiu a pipa (por qualquer caminho): as mãos estão na linha
	if _botao_maos != null:
		_botao_maos.visible = _pode_maos_livres()
		var txt := "PEGAR\nA PIPA" if _maos_livres else "MÃOS\nLIVRES"
		if _botao_maos.text != txt:
			_botao_maos.text = txt


func _atualizar_inspecionar(delta: float) -> void:
	_atualizar_maos_livres()
	if _botao_inspec != null:
		_botao_inspec.visible = _pode_inspecionar() or _inspec_t >= 0.0 and _carregando_pipa()
	if _inspec_t < 0.0:
		return
	if not _carregando_pipa() or not _primeira_pessoa:
		_inspec_t = -1.0
		return
	_inspec_t += delta
	if _inspec_t >= INSPEC_DURA:
		_inspec_t = -1.0


static func _suave(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


## O quadro da inspeção em `t` segundos: k (0 = pipa na mão andando, 1 = reta
## na frente), giro (rad, em volta do bico), c (0..1: a carretilha subindo
## para a frente) e cg (giro da carretilha).
static func inspec_pose_em(t: float) -> Dictionary:
	# D-346: só a frente (o Lucas preferiu): reta, o lado direito, de frente de
	# novo, o lado esquerdo e de frente; depois a carretilha
	var k := _suave(t, 0.0, 0.6) * (1.0 - _suave(t, 6.8, 7.4))
	var giro := INSPEC_GIRO * (_suave(t, 1.6, 2.4) - _suave(t, 3.0, 3.8) - _suave(t, 4.4, 5.2) + _suave(t, 5.8, 6.6))
	var c := _suave(t, 7.5, 8.1) * (1.0 - _suave(t, 10.5, 11.1))
	var cg := 1.0 * (_suave(t, 8.6, 9.2) - 2.0 * _suave(t, 9.4, 10.1) + _suave(t, 10.2, 10.8))
	return {"k": k, "giro": giro, "c": c, "cg": cg}


func _inspec_pose() -> Dictionary:
	return inspec_pose_em(_inspec_t)


## D-235: a pipa equipada na mão enquanto anda (1ª pessoa): um desenho da
## pipa, do mesmo estilo, segura pelo meio pela mão direita.
const PIPA_CARREGADA := Vector3(0.34, 0.12, -0.82)
## D-341: onde fica o bico de baixo da pipa carregada (espaço da câmera): a
## mão fecha nele. Medido na pose da D-339 (olhando reto).
const PEGADA_NA_TELA := Vector3(0.37, -0.5, -0.571)   ## D-342: mais embaixo e à direita: a pipa não tampa a vista, só os dedos no bico aparecem   ## no espaço da câmera (m); D-255: um pouco mais alta e perto; D-337: um pouco mais longe e alta (com a câmera a 90°, a mão na pegada ficava embaixo da tela)
var _pipa_carregada: Node3D
var _pipa_carregada_estilo := -1
var _pipa_carregada_criada := -1   ## D-334: qual montada (a chave)
var _pipa_carregada_def: KiteDefinition
var _rolo: Node3D   ## D-348: a rabiola enrolada pendurada na pipa da mão
const RoloRabiola := preload("res://game/views/rolo_rabiola.gd")
const ROLO_NA_PIPA := Vector3(0.0, -0.07, 0.03)   ## m (espaço da pipa), do ponto da rabiola até o rolo. D-352: abaixo dele (o Lucas: estava em cima da pipa)


## D-348: a rabiola enrolada (rolo + pontas das fitinhas) na pipa que está na
## sua mão, balançando com o vento e com a sua mão. Só desenho.
func _rolo_da_rabiola(delta: float) -> void:
	var mostra := _pipa_carregada != null and _pipa_carregada.visible and _pipa_carregada_def != null \
		and not _pipa_carregada_def.tail_hidden and _pipa_carregada_def.tail_length > 0.5
	if not mostra:
		if _rolo != null and _rolo.visible:
			_rolo.visible = false
		return
	if _rolo == null:
		_rolo = RoloRabiola.new()
		_rolo.name = "RoloRabiola"
		add_child(_rolo)
	if not _rolo.visible:
		_rolo.visible = true
		_rolo.call("reiniciar")
	var fitas: Array = _estilo_meu().get("fitas", [])
	if economia != null and economia.rabiola > 0 and economia.rabiola < Estilos.RABIOLAS.size():
		fitas = Estilos.RABIOLAS[economia.rabiola]["cores"]   # a rabiola comprada (D-181)
	_rolo.call("cores", fitas)
	var ancora := _rabiola_ancora(_pipa_carregada, _pipa_carregada_def)
	# o rolo fica apertado na frente do papel, logo acima da mão (como se
	# segura de verdade, e como no Manda Busca)
	var alvo: Vector3 = _pipa_carregada.global_transform * (_pipa_carregada.call("no_desenho", _pipa_carregada_def.tail_attach + ROLO_NA_PIPA) as Vector3)
	var lado := _pipa_carregada.global_transform.basis.x
	var vento := modo.world.wind.direction.normalized() * modo.world.wind.speed
	_rolo.call("atualizar", ancora, alvo, lado, vento, delta)
	_cabresto_carregada(delta)


## D-348: o cabresto da pipa na mão: frouxo, balança e fica para trás
## quando a mão mexe (uma molinha no desenho).
var _cab_pos_ant := Vector3.INF
var _cab_vel_ant := Vector3.ZERO
var _cab_off := Vector3.ZERO
var _cab_off_v := Vector3.ZERO


func _cabresto_carregada(delta: float) -> void:
	var dt := clampf(delta, 1.0 / 240.0, 1.0 / 20.0)
	var p := _pipa_carregada.global_position
	var vel := Vector3.ZERO if not _cab_pos_ant.is_finite() else (p - _cab_pos_ant) / dt
	var acel := (vel - _cab_vel_ant) / dt
	_cab_pos_ant = p
	_cab_vel_ant = vel
	if acel.length() > 60.0:
		acel = acel.normalized() * 60.0
	# mola amortecida: a aceleração da mão empurra o barbante para trás
	_cab_off_v += (-acel * 0.0012 - _cab_off * 120.0 - _cab_off_v * 9.0) * dt
	_cab_off += _cab_off_v * dt
	_cab_off = _cab_off.limit_length(0.05)
	var mexe := clampf(vel.length() * 0.6, 0.0, 1.5)
	_pipa_carregada.call("cabresto_mole", 1.0, 1.0 + mexe, _cab_off)


func _carregando_pipa() -> bool:
	return modo != null and modo.you_on_hand and _lanc_fase == 0 and not _guardar_ativo() and not _maos_livres \
		and not _com_bambu and _bambu_desce <= 0.0 and not _com_marimba and _sentado.is_empty() and _no_veiculo == null \
		and (modo.linha_na_mao as Dictionary).is_empty() and not _no_lobby and _recarga.is_empty() \
		and (modo.rabiola_na_mao as Dictionary).is_empty()


func _mostrar_pipa_carregada(sim: bool) -> void:
	if not sim or _camera == null:
		if _pipa_carregada != null:
			_pipa_carregada.visible = false
		return
	if _pipa_carregada == null or _pipa_carregada_estilo != modo.you_style or _pipa_carregada_criada != _chave_estilo_meu():
		if _pipa_carregada != null:
			_pipa_carregada.queue_free()
		_pipa_carregada = KiteView.new()
		_pipa_carregada.name = "PipaCarregada"
		_pipa_carregada.set("cabresto_curto", true)   # D-255
		add_child(_pipa_carregada)
		_pipa_carregada_def = modo.kite_for(modo.you_style)
		_pipa_carregada.call("construir", _pipa_carregada_def, _estilo_meu())
		_pipa_carregada_estilo = modo.you_style
		_pipa_carregada_criada = _chave_estilo_meu()   # D-334
	_pipa_carregada.visible = true
	var cam := _camera.global_transform
	var yaw := atan2(-cam.basis.z.x, -cam.basis.z.z)
	var t := Transform3D(Basis(Vector3.UP, yaw + PI), cam * (PIPA_CARREGADA + _bambu_balanco * 1.3))
	# a frente (o desenho) para você, um pouco deitada para trás e de lado
	t.basis = t.basis * Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.FORWARD, 0.18 + 0.05 * _bambu_balanco.x / 0.03)
	# D-341: olhando para baixo, a pipa deita para a frente junto (a ponta de
	# cima não vem para o rosto) e o bico de baixo fica sempre no mesmo lugar
	# da tela, onde a mão alcança (antes a pipa ficava em pé lá na frente e a
	# mão não chegava nela)
	var pitch := asin(clampf(-cam.basis.z.y, -1.0, 1.0))
	if pitch < 0.0:
		t.basis = Basis(cam.basis.x.normalized(), pitch * 0.85) * t.basis
	var pega_l := _pipa_carregada.call("ponto_da_pegada") as Vector3
	t.origin = cam * (PEGADA_NA_TELA + _bambu_balanco * 1.3) - t.basis * pega_l
	if _inspec_t >= 0.0:
		# D-339: inspecionando: sobe na frente dos olhos, reta, segura pelo
		# bico de baixo, e gira em volta do bico (lado direito, lado esquerdo)
		var ps := _inspec_pose()
		# D-342: reta de frente para a câmera mesmo olhando para baixo (antes
		# ficava em pé no mundo e longe da mão)
		# D-343: a base da câmera já põe a frente (o desenho) para você; o
		# PI a mais da D-342 deixava de costas
		var reta := Transform3D(cam.basis.orthonormalized(), cam * INSPEC_PIPA)
		t = t.interpolate_with(reta, float(ps["k"]))
		var giro := float(ps["giro"])
		if absf(giro) > 1e-4:
			var bico := t * (_pipa_carregada.call("ponto_da_pegada") as Vector3)
			t = Transform3D(Basis.IDENTITY, bico) * Transform3D(Basis(cam.basis.y.normalized(), giro), Vector3.ZERO) \
				* Transform3D(Basis.IDENTITY, -bico) * t
		# mostrando a carretilha, a pipa desce um pouco (sai da frente)
		t.origin += cam.basis * Vector3(0.06, -0.2, 0.0) * float(ps["c"])
	_pipa_carregada.global_transform = t


## D-089: na 1ª pessoa, a sua linha sai da mão da frente (o começo dela, perto
## dos olhos, é trocado pelo ponto da tela onde a mão está; daí em diante é a
## linha da física, ponto por ponto).
func _linha_da_mao(pos: PackedVector3Array) -> PackedVector3Array:
	if _maos == null or not _maos.visible or not _primeira_pessoa or pos.size() < 3:
		return pos
	# D-175: avoada no seu aparo: a linha desenhada passa sempre pelo ponto
	# onde ela está presa (antes, puxando rápido, esse trecho perto e abaixo
	# da mão era pulado e a avoada aparecia separada da sua linha)
	var ate_aparo := pos.size()
	var eu := modo.you() if modo != null else null
	if eu != null and eu.line != null and eu.line.pos.size() == pos.size():
		for l in modo.world.combat.links:
			var lk: Dictionary = l
			if lk["cchain"] == eu.line and not bool(lk["captured"]):
				ate_aparo = mini(ate_aparo, int(eu.line.locate_material(float(lk["m"])).x))
	var inicio: Vector3 = _maos.call("ponto_linha_no_mundo", _camera, 1.5)
	var out := PackedVector3Array([inicio])
	var olho := _camera.global_position
	var y_mao := _camera.unproject_position(inicio).y
	var achou := false
	for i in range(1, pos.size()):
		# D-090: pula o começo da linha da física, que fica perto dos olhos e,
		# com a linha frouxa, abaixo da mão (saía da mão para baixo da tela e
		# voltava pelo meio). Junta onde a linha já aparece acima da mão.
		var perto := pos[i].distance_to(olho) < 4.0
		var abaixo := pos[i].distance_to(olho) < 25.0 and (_camera.is_position_behind(pos[i]) or _camera.unproject_position(pos[i]).y > y_mao)
		if not achou and (perto or abaixo) and i < pos.size() - 2 and i < ate_aparo:
			continue
		achou = true
		out.append(pos[i])
	return out


# ---------------- gestos ----------------

func _input(evento: InputEvent) -> void:
	if _selecao != null and _selecao.visible and _rolar_lista(evento):
		return
	if evento is InputEventScreenTouch:
		var t := evento as InputEventScreenTouch
		_ultimo_toque_ms = Time.get_ticks_msec()
		_toque(t.index, t.position, t.pressed)
	elif evento is InputEventScreenDrag:
		var d := evento as InputEventScreenDrag
		_ultimo_toque_ms = Time.get_ticks_msec()
		_arrasto(d.index, d.position, d.relative)
	elif Time.get_ticks_msec() - _ultimo_toque_ms < 1500 and (evento is InputEventMouseButton or evento is InputEventMouseMotion):
		return   # D-121: o navegador do celular também manda "mouse" do toque: não conta duas vezes
	elif evento is InputEventMouseButton and evento.device != InputEvent.DEVICE_ID_EMULATION:
		var m := evento as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			_toque(-2, m.position, m.pressed)
	elif evento is InputEventMouseMotion and evento.device != InputEvent.DEVICE_ID_EMULATION:
		var mm := evento as InputEventMouseMotion
		if _dedos.has(-2):
			_arrasto(-2, mm.position, mm.relative)
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		var tecla := (evento as InputEventKey).physical_keycode
		if tecla == KEY_Q or tecla == KEY_LEFT:
			_sentido = -1.0
			_desbicar(-1.0, -1.0)
		elif tecla == KEY_E or tecla == KEY_RIGHT:
			_sentido = 1.0
			_desbicar(1.0, 1.0)
		elif tecla == KEY_SPACE:
			if _pode_andar():
				_pular()
			else:
				_tentear()


func _toque(indice: int, posicao: Vector2, apertou: bool) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	# D-118: o dedo do joystick é só do joystick (não vira gesto da pipa)
	if _joy != null and not apertou and indice == _joy.dedo:
		_joy.soltar(indice)
		return
	if not apertou and indice == _dedo_puxar:
		_dedo_puxar = -99   # D-235: soltou o PUXAR
		_pintar_puxar()
		return
	if not apertou and indice == _dedo_enrolar:
		_dedo_enrolar = -99   # D-307: soltou o ENROLAR
		_pintar_enrolar()
		return
	if not apertou and indice == _dedo_marimba:
		_soltar_botao_marimba()   # D-320: soltou: joga (ou para de puxar)
		return
	if apertou and toque_no_mapa(posicao):
		return   # D-355: o mini mapa abre/fecha o mapa grande
	if apertou:
		# D-275: na subida tentando, um toque (ou o PUXAR) e o controle é seu
		if _lanc_fase == 4 and modo.subindo and modo.you() != null and modo.you().line_length() >= FreeMode.SUBIDA_LINHA:
			_assumir_subida()
		if _no_botao_puxar(posicao):
			_dedo_puxar = indice   # D-235: segurando o PUXAR
			_pintar_puxar()
			return
		if _no_botao_enrolar(posicao):
			_dedo_enrolar = indice   # D-307: segurando o ENROLAR
			_embalo = 0.0   # D-327: a mão segura a carretilha na hora
			_solta_pendente = false
			_pintar_enrolar()
			return
		if _no_botao_jogar_marimba(posicao):
			_dedo_marimba = indice   # D-320: segurando: a barra de força corre
			_marimba_t = 0.0
			_aperto_jogar = not modo.marimba_ativa()
			return
		if _sobre_botao(posicao):
			return
		if _joy != null and (_pode_andar() or _andar_guardando() or _no_veiculo != null) and not _joy.ativo and _joy.na_zona(posicao):
			_joy.comecar(indice, posicao)
			return
		if _guardar_ativo() and not _andar_guardando():
			return   # D-107: guardando a pipa, os dedos esperam (uns 3 s)
		# D-152: enrolando a rabiola, o dedo só gira a tela (não vira tenteio)
		_dedos[indice] = {"ini": posicao, "t0": agora, "ult": posicao, "puxou": false, "so_olhar": _guardar_ativo()}
		return
	if not _dedos.has(indice):
		return
	# D-080: o dedo sempre sai da lista ao soltar (antes, soltar em cima de um
	# botão deixava um "dedo fantasma": puxava linha ou dava puxão sozinho)
	var d: Dictionary = _dedos[indice]
	_dedos.erase(indice)
	if bool(d.get("so_olhar", false)) or _guardar_ativo():
		return
	if agora - float(d["t0"]) < TOQUE_MAX_S and posicao.distance_to(d["ini"]) < TOQUE_MAX_PX:
		_tentear()
		_marcar_toque(posicao, _ultimo_duplo)


## D-080: um círculo onde o dedo tocou: branco = tenteio, amarelo = toque
## duplo. Mostra na hora se o jogo entendeu o toque.
class MarcaToque extends Control:
	var vida := 0.35
	var cor := Color.WHITE
	func _process(delta: float) -> void:
		vida -= delta
		if vida <= 0.0:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var f := clampf(vida / 0.35, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 18.0 + (1.0 - f) * 26.0, 0.0, TAU, 32, Color(cor.r, cor.g, cor.b, 0.85 * f), 4.0)


var _camada_marcas: CanvasLayer


func _marcar_toque(posicao: Vector2, duplo: bool) -> void:
	if _camada_marcas == null or _automatico:
		return
	var m := MarcaToque.new()
	m.position = posicao
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.cor = Color(1.0, 0.85, 0.2) if duplo else Color.WHITE
	_camada_marcas.add_child(m)


func _arrasto(indice: int, posicao: Vector2, relativo: Vector2) -> void:
	if _joy != null and indice == _joy.dedo:
		_joy.arrastar(indice, posicao)
		return
	if not _dedos.has(indice):
		return
	if (_lanc_fase >= 1 and _lanc_fase <= 3 or _guardar_ativo()) and _primeira_pessoa and not _andar_guardando() and not _no_lobby:
		# D-166: nas animações (amarrar, ir à beira, erguer, guardar) o dedo
		# olha em volta sem andar; soltando, o olhar volta para a pipa
		var ult_a: Vector2 = (_dedos[indice] as Dictionary)["ult"]
		var rel_a := (posicao - ult_a).limit_length(60.0)
		_olhar_anim.x = clampf(_olhar_anim.x - rel_a.x * 0.25, -100.0, 100.0)
		_olhar_anim.y = clampf(_olhar_anim.y - rel_a.y * 0.2, -55.0, 65.0)
		(_dedos[indice] as Dictionary)["ult"] = posicao
		return
	if (modo.you_on_hand or _pode_andar() or _andar_guardando()) and not _no_lobby:
		# D-077: pipa na mão — arrastar o dedo gira a câmera e olha em volta
		# D-121: o quanto andou é medido pelo próprio dedo (no navegador o
		# "relative" às vezes vinha do OUTRO dedo e a câmera dava meia-volta)
		var ult: Vector2 = (_dedos[indice] as Dictionary)["ult"]
		var rel := (posicao - ult).limit_length(60.0)
		_olhar_yaw -= rel.x * 0.25
		# D-096: arrastar para cima olha para cima (era invertido)
		# D-121: dá para olhar para baixo até os pés
		_olhar_pitch = clampf(_olhar_pitch - rel.y * 0.2, -72.0, 75.0)
		(_dedos[indice] as Dictionary)["ult"] = posicao
		return
	# D-235: com o botão PUXAR, deslizar para baixo não puxa (só para cima
	# manda linha)
	_dy_quadro += minf(relativo.y, 0.0) if puxar_com_botao else relativo.y
	var d: Dictionary = _dedos[indice]
	d["ult"] = posicao
	if relativo.y > 0.0 and posicao.y - (d["ini"] as Vector2).y > PUXOU_PX and not puxar_com_botao:
		d["puxou"] = true   # este dedo é de puxar (enquanto estiver na tela)


## D-227: um "fuip" para cada tranco de tenteio da sua pipa (o seu toque ou
## os toques automáticos ao colocar no alto), no instante em que ele acontece.
var _tenteio_antes := 99.0


func _som_do_tenteio(eu: Flyer) -> void:
	var a := eu.tenteio_age
	if a < 0.03 and _tenteio_antes > 0.12 and _sons != null:
		_sons.call("tocar", "tenteio_%d" % (randi() % 3 + 1), 0.55, randf_range(0.94, 1.06))
	_tenteio_antes = a
	# D-228: no toque duplo o 2º toque chega com o 1º tranco ainda correndo
	# (a idade do tenteio não volta a subir): tocava um "fuip" só
	var agora_ms := Time.get_ticks_msec()
	if _tenteio_extra_ms > 0 and agora_ms >= _tenteio_extra_ms and _sons != null:
		_tenteio_extra_ms = 0
		_sons.call("tocar", "tenteio_%d" % (randi() % 3 + 1), 0.5, randf_range(0.98, 1.1))


var _tenteio_extra_ms := 0


## Tenteio pelo toque (D-041).
func _tentear() -> void:
	if _lanc_fase > 0:
		return
	if modo.you() != null:
		missoes.notar("tenteio")   # D-181
		_solta_pendente = toque_solta_linha and not modo.you_on_hand
		var eu_t: Flyer = modo.you()
		if not eu_t.cut and eu_t.tenteio_age < 0.12:
			_tenteio_extra_ms = Time.get_ticks_msec() + 40   # D-228: o 2º do duplo também soa
		# D-227: o "fuip" do tenteio agora toca quando a pipa dá o tranco de
		# verdade (em _som_do_tenteio), não no toque: assim também soa nos
		# tenteios do "colocar no alto", um som para cada tranco
	var agora := Time.get_ticks_msec() / 1000.0
	if _eh_toque_duplo(agora):
		# 2º toque do duplo: a direção anda 30° (D-050). Duplos seguidos
		# continuam virando para o MESMO lado (D-052): 60°, 90°, 120°...
		_ultimo_duplo = true
		# D-055: o duplo vira para o lado em que o bico já estava (antes do 1º
		# toque dele): bico para a direita + duplo = mais para a direita.
		_sentido = _sentido_antes
		if agora - _duplo_t < VOLTA_SEGUE_S and _dir_volta != 0.0:
			_sentido = _dir_volta
		_dir_volta = _sentido
		_duplo_t = agora
		_desbicar(_sentido, _sentido, 1.0, graus_por_toque)
		_avisar("↻ %d°" % roundi(graus_por_toque) if _sentido > 0.0 else "↺ %d°" % roundi(graus_por_toque))
	else:
		# toque simples: o bico vai ~30° para o outro lado (na hora)
		_ultimo_duplo = false
		_sentido_antes = _sentido
		_sentido = -_sentido
		_desbicar(_sentido, _sentido, 1.0)
	_penultimo_toque = _ultimo_toque
	_ultimo_toque = agora


## Toque duplo (D-070, D-073): na tela toda, com o bico em qualquer posição.
## O jeito do Lucas é "um toque... e dois rápidos": o par conta como duplo
## quando é bem mais junto que o intervalo antes dele (ritmo diferente), até
## 0,4 s — assim tentear num ritmo constante continua sendo tenteio, mesmo
## rápido. Logo depois de um duplo, outro par continua a volta.
func _eh_toque_duplo(agora: float) -> bool:
	if _ultimo_duplo:
		return false
	var junto := agora - _ultimo_toque
	if junto >= TOQUE_DUPLO_S:
		return false
	if agora - _duplo_t < VOLTA_SEGUE_S:
		return true
	var antes := _ultimo_toque - _penultimo_toque
	return antes >= RITMO_DUPLO * junto

## D-070: puxão — o dedo ficou parado na tela por PUXAO_SEGURAR_S, sem
## arrastar: a mão dá um tranco forte para trás (o mesmo puxão da física,
## Pilot.Impulse.PUXAO; a pipa responde conforme o estado em que está).
func _ver_toque_pendente() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	for k in _dedos:
		var d: Dictionary = _dedos[k]
		if d.get("puxao", false) or bool(d["puxou"]):
			continue
		if (d["ult"] as Vector2).distance_to(d["ini"]) > TOQUE_MAX_PX:
			continue
		if agora - float(d["t0"]) >= PUXAO_SEGURAR_S:
			d["puxao"] = true
			_puxao()


func _puxao() -> void:
	if modo.you() != null:
		missoes.notar("puxao")   # D-181
	var eu := modo.you()
	if eu == null or eu.cut or eu.line == null:
		return
	eu.pilot.trigger(Pilot.Impulse.PUXAO, modo.world.time)
	_puxao_ate = modo.world.time + PUXAO_LINHA_S
	_puxoes += 1
	_avisar("PUXÃO!")


func _desbicar(lado: float, sentido := 0.0, escala := 1.0, anda := 0.0) -> void:
	var eu := modo.you()
	if _automatico or eu == null or eu.cut or eu.pilot == null:
		return
	# Tenteio (D-035): o bico dá um pulo curto para um lado (cada toque para
	# um lado), sem puxar; o vento traz de volta. Puxe quando apontar certo.
	_ultimo_lado = lado
	eu.input.kick_side = lado
	eu.input.kick_spin = sentido
	eu.input.kick_scale = escala
	eu.input.kick_base_shift = anda
	eu.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, modo.world.time)
	_embalo = 0.0


func _sobre_botao(posicao: Vector2) -> bool:
	for b in get_tree().get_nodes_in_group("botao_livre"):
		if (b as Control).is_visible_in_tree() and (b as Control).get_global_rect().has_point(posicao):
			return true
	return false


# ---------------- interface ----------------

var _textos_t := 0.0


func _atualizar_textos(eu: Flyer) -> void:
	# D-085: trocar o texto de um rótulo refaz o desenho das letras (caro no
	# celular): o placar é refeito 4 vezes por segundo, e só se mudou
	_aviso.visible = Time.get_ticks_msec() / 1000.0 < _aviso_ate and not _no_lobby
	_dica.visible = mostrar_dicas and modo.world.time - _inicio_jogo < 15.0 and not _no_lobby
	# na página inicial, só a cidade e os botões (D-063)
	_botao_placar.visible = not _no_lobby
	if _no_lobby:
		_placar_painel.visible = false
	_info.visible = not _no_lobby
	_sobreposicao.visible = not _no_lobby
	_cantos.visible = not _no_lobby
	_versao.visible = not _no_lobby and _diag != null and _diag.ligado   # D-244: o medidor só com o Diagnóstico ligado
	if _diag != null:
		_diag.visible = _diag.ligado and not _no_lobby
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - _textos_t < 0.25 and not _automatico:
		return
	_textos_t = agora
	var linhas: Array[String] = []
	for p in modo.ranking():
		linhas.append("%s — %d %s · %d %s · estoque %d" % [p["name"], p["cuts"], "corte" if int(p["cuts"]) == 1 else "cortes", p["catches"], "aparada" if int(p["catches"]) == 1 else "aparadas", p["stock"]])
	var seq := int(modo.players[0]["streak"])
	if seq >= 2:
		linhas.append("Sequência: %d cortes · x%d%s" % [seq, _multiplicador(seq), "  · REI DA LAJE" if seq >= 3 else ""])
	linhas.append("Total salvo: %d cortes · %d aparadas · melhor sequência %d" % [_estatisticas["cortes"], _estatisticas["aparadas"], _estatisticas["melhor_sequencia"]])
	var novo := "\n".join(linhas)
	if _placar.text != novo:
		_placar.text = novo
	var p0: Dictionary = modo.players[0]
	if eu == null:
		_info.text = "Pipa na mão · estoque %d" % int(p0["stock"])
	elif eu.cut:
		_info.text = "Sua linha foi cortada…"
	else:
		var extra := "   ENROSCOU: puxe a linha toda para trazer!" if eu.holding > 0 else ""
		_info.text = "Linha %d m · altura %d m%s" % [roundi(eu.line_length()), roundi(eu.kite.position.y - (p0["base"] as Vector3).y), extra]


func _avisar(texto: String) -> void:
	_aviso.text = texto
	_aviso_ate = Time.get_ticks_msec() / 1000.0 + 3.5


## Desenha a carretilha, a seta do bico da sua pipa e os nomes/setas dos rivais.
func _desenhar_sobreposicao() -> void:
	var t_hud := Time.get_ticks_usec()
	_desenhar_sobreposicao_tudo()
	_medir_tempo("tela", t_hud)


func _desenhar_sobreposicao_tudo() -> void:
	var c := _sobreposicao
	_desenhar_coracoes(c)
	var tela := c.get_viewport_rect().size
	var fonte := ThemeDB.fallback_font
	# Carretilha no canto de baixo à esquerda (gira com a linha) — só na 3ª
	# pessoa; na 1ª, as mãos mostram a linha (D-089).
	# (D-118: some enquanto o joystick está no mesmo canto)
	var voando := modo.you() != null and not modo.you().cut and _no_veiculo == null
	if not _primeira_pessoa and voando and (_joy == null or float(_joy.get("_alfa")) <= 0.01):
		_desenhar_carretilha(c, tela)
	_desenhar_relo_e_vento(c, tela)
	if _pode_andar() and _andador != null:
		_desenhar_mini_mapa(c)
	else:
		mapa_grande = false
	_desenhar_resto_sobreposicao(c, tela, fonte)
	_desenhar_hud(c, tela)
	_desenhar_placar_campeonato(c, tela)   # D-301
	_desenhar_placar_relo(c, tela)   # D-281: por cima de tudo


## D-121: mini mapa (tipo GTA): gira com a câmera (para cima = para onde você
## olha), ruas, casas, a sua casa com o ícone e você no meio. Some com a pipa
## no alto.
const MAPA_CENTRO := Vector2(96.0, 236.0)   ## D-244: abaixo do cartão do vento (era y 178)
const MAPA_RAIO := 74.0
const MAPA_METROS := 45.0
## D-355: tocar no mini mapa abre o mapa grande (mais longe, no meio da
## tela); tocar de novo volta. Mostra também as avoadas (com seta na borda e
## a distância quando estão fora), os xepeiros, as árvores e a cerca do limite.
var mapa_grande := false
const MAPA_GRANDE_RAIO := 190.0
const MAPA_GRANDE_METROS := 120.0


func _mapa_centro() -> Vector2:
	if mapa_grande:
		return get_viewport().get_visible_rect().size * 0.5
	return MAPA_CENTRO


func _mapa_raio() -> float:
	return MAPA_GRANDE_RAIO if mapa_grande else MAPA_RAIO


func _mapa_metros() -> float:
	return MAPA_GRANDE_METROS if mapa_grande else MAPA_METROS


## Tocou no mini mapa? (troca pequeno ↔ grande). Devolve true se era nele.
func toque_no_mapa(pos: Vector2) -> bool:
	if _no_lobby or not _pode_andar() or _andador == null:
		return false
	if pos.distance_to(_mapa_centro()) <= _mapa_raio() + 6.0 or (mapa_grande and pos.distance_to(_mapa_centro()) > _mapa_raio() + 6.0):
		mapa_grande = not mapa_grande
		_mapa_chave = Vector3.INF
		return true
	return false


var _lote_mapa := Lote2D.new()
var _mapa_chave := Vector3.INF   ## D-166: posição e direção do último mini mapa montado
var _mapa_pts := PackedVector2Array()
var _mapa_cores := PackedColorArray()
var _mapa_idx := PackedInt32Array()


func _desenhar_mini_mapa(c: Control) -> void:
	# D-139: mini mapa moderno (estilo app de mapa): fundo escuro translúcido,
	# ruas claras com faixa no meio, casas com contorno, cone de visão, norte,
	# as lajes dos rivais com a cor deles e a sua casa
	var p := _andador.pos
	var f3 := -_camera.global_basis.z
	var fw := Vector2(f3.x, f3.z)
	fw = fw.normalized() if fw.length() > 0.01 else Vector2(0, -1)
	var rt := Vector2(-fw.y, fw.x)
	var M := _mapa_metros()
	var R := _mapa_raio()
	var k := R / M
	var C := _mapa_centro()
	if mapa_grande:
		c.draw_rect(Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size), Color(0.0, 0.02, 0.06, 0.45))
	# sombra e fundo
	c.draw_circle(C + Vector2(0.0, 3.0), R + 5.0, Color(0.0, 0.0, 0.0, 0.28))
	c.draw_circle(C, R + 3.0, Color(1.0, 0.55, 0.15, 0.9))   # D-296: aro laranja
	c.draw_circle(C, R, Color(0.11, 0.15, 0.19, 0.9))
	c.draw_arc(C, 20.0 * k, 0.0, TAU, 48, Color(1, 1, 1, 0.06), 1.0, true)   # 20 m
	var lote := _lote_mapa   # D-164: ruas e casas num desenho só
	# D-166: só remonta quando você anda 25 cm ou gira a câmera; senão usa o pronto
	var chave_mapa := Vector3(snappedf(p.x, 0.25), snappedf(p.z, 0.25), snappedf(atan2(fw.y, fw.x), 0.02) + (100.0 if mapa_grande else 0.0))
	if chave_mapa != _mapa_chave or _mapa_idx.is_empty():
		_mapa_chave = chave_mapa
		# ruas: faixa clara, borda (calçada) e a faixa amarela tracejada no meio
		for r in Bairro._ruas:
			var rv: Vector4 = r
			var ao_x := rv.x < -500.0
			var meio := (rv.z + rv.w) * 0.5 if ao_x else (rv.x + rv.y) * 0.5
			var larg := (rv.w - rv.z) if ao_x else (rv.y - rv.x)
			var w0 := Vector2(p.x - M * 1.8, meio) if ao_x else Vector2(meio, p.z - M * 1.8)
			var w1 := Vector2(p.x + M * 1.8, meio) if ao_x else Vector2(meio, p.z + M * 1.8)
			var a0 := C + Vector2((w0 - Vector2(p.x, p.z)).dot(rt), -(w0 - Vector2(p.x, p.z)).dot(fw)) * k
			var a1 := C + Vector2((w1 - Vector2(p.x, p.z)).dot(rt), -(w1 - Vector2(p.x, p.z)).dot(fw)) * k
			var d := a1 - a0
			var f := a0 - C
			var aa := d.dot(d)
			var bb := 2.0 * f.dot(d)
			var cc := f.dot(f) - (R - 1.0) * (R - 1.0)
			var disc := bb * bb - 4.0 * aa * cc
			if disc <= 0.0 or aa < 1e-6:
				continue
			var t0 := clampf((-bb - sqrt(disc)) / (2.0 * aa), 0.0, 1.0)
			var t1 := clampf((-bb + sqrt(disc)) / (2.0 * aa), 0.0, 1.0)
			if t1 - t0 < 1e-3:
				continue
			var s0 := a0 + d * t0
			var s1 := a0 + d * t1
			lote.linha(s0, s1, Color(0.52, 0.56, 0.62, 0.55), maxf(3.0, (larg + 3.2) * k))   # calçadas
			lote.linha(s0, s1, Color(0.27, 0.3, 0.35, 1.0), maxf(2.0, larg * k * 0.92))
			var comp := s0.distance_to(s1)
			var dir := (s1 - s0) / maxf(comp, 1e-3)
			var x := 0.0
			while x < comp:
				lote.linha(s0 + dir * x, s0 + dir * minf(x + 4.0, comp), Color(1.0, 0.82, 0.25, 0.75), 1.2)
				x += 9.0
		# casas e escadas, com contorno
		var m := Bairro.solidos
		# D-355: a cerca do limite (o tracejado marrom onde não dá para passar)
		var lim := m.limites.grow(0.35)
		var cantos := [Vector2(lim.position.x, lim.position.y), Vector2(lim.end.x, lim.position.y), Vector2(lim.end.x, lim.end.y), Vector2(lim.position.x, lim.end.y)]
		for lado_l in 4:
			var q0: Vector2 = cantos[lado_l] - Vector2(p.x, p.z)
			var q1: Vector2 = cantos[(lado_l + 1) % 4] - Vector2(p.x, p.z)
			var e0 := C + Vector2(q0.dot(rt), -q0.dot(fw)) * k
			var e1 := C + Vector2(q1.dot(rt), -q1.dot(fw)) * k
			var de := e1 - e0
			var comp_l := de.length()
			var passo_l := 0.0
			while passo_l < comp_l:
				var u0 := e0 + de * (passo_l / comp_l)
				var u1 := e0 + de * (minf(passo_l + 5.0, comp_l) / comp_l)
				if u0.distance_to(C) < R - 2.0 and u1.distance_to(C) < R - 2.0:
					lote.linha(u0, u1, Color(0.72, 0.5, 0.3, 0.95), 2.2)
				passo_l += 9.0
		for i in m.perto(p.x, p.z, M * 1.05):
			var sd: Dictionary = m.solidos[i]
			var mx3: Vector3 = sd["mx"]
			if int(sd["tipo"]) == MundoSolido.CILINDRO:
				# D-355: árvores (os cilindros grossos) como bolinhas verdes
				var rr := float(sd.get("r", 0.0))
				if rr >= 0.5 and mx3.y > 3.0:
					var cc2: Vector2 = (sd["c"] as Vector2) - Vector2(p.x, p.z)
					var ct := C + Vector2(cc2.dot(rt), -cc2.dot(fw)) * k
					if ct.distance_to(C) < R - 4.0:
						var raio_t := maxf(2.0, minf(rr * 2.2, 3.5) * k)
						var circ := PackedVector2Array()
						for kk2 in 8:
							circ.append(ct + Vector2.from_angle(kk2 * TAU / 8.0) * raio_t)
						lote.poligono(circ, Color(0.22, 0.55, 0.3, 0.85))
				continue
			if mx3.y < 2.5:
				continue
			var mn3: Vector3 = sd["mn"]
			var centro := Vector2((mn3.x + mx3.x) * 0.5, (mn3.z + mx3.z) * 0.5) - Vector2(p.x, p.z)
			var cs := C + Vector2(centro.dot(rt), -centro.dot(fw)) * k
			if cs.distance_to(C) > R - 3.0:
				continue
			var pol := PackedVector2Array()
			for q in [Vector2(mn3.x, mn3.z), Vector2(mx3.x, mn3.z), Vector2(mx3.x, mx3.z), Vector2(mn3.x, mx3.z)]:
				var dq: Vector2 = (q as Vector2) - Vector2(p.x, p.z)
				var t := C + Vector2(dq.dot(rt), -dq.dot(fw)) * k
				var dd := t - C
				if dd.length() > R - 1.5:
					t = C + dd.normalized() * (R - 1.5)
				pol.append(t)
			var area := 0.0
			for kk in 4:
				area += pol[kk].cross(pol[(kk + 1) % 4])
			if absf(area) < 4.0:
				continue
			var tipo := int(sd["tipo"])
			var cor := Color(0.3, 0.34, 0.42) if tipo != MundoSolido.TELHADO else Color(0.42, 0.33, 0.32)
			if tipo == MundoSolido.RAMPA:
				cor = Color(0.25, 0.75, 0.95)
			lote.poligono(pol, cor)
			lote.contorno(pol, Color(0.62, 0.68, 0.78, 0.55) if tipo != MundoSolido.RAMPA else Color(0.7, 0.95, 1.0, 0.8), 1.0)
		_mapa_pts = lote.pts.duplicate()
		_mapa_cores = lote.cores.duplicate()
		_mapa_idx = lote.idx.duplicate()
		lote.limpar()
	if not _mapa_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _mapa_idx, _mapa_pts, _mapa_cores)
	# D-355: os xepeiros (bolinhas laranja)
	for mo in modo.moleques:
		var an_m: Andador = mo.get("an")
		if an_m == null:
			continue
		var dm := Vector2(an_m.pos.x - p.x, an_m.pos.z - p.z)
		var pm := C + Vector2(dm.dot(rt), -dm.dot(fw)) * k
		if pm.distance_to(C) < R - 4.0:
			c.draw_circle(pm, 3.6, Color(0.05, 0.07, 0.1, 0.9))
			c.draw_circle(pm, 2.5, Color(1.0, 0.55, 0.15))
	# lajes dos rivais (a cor de cada um)
	for i in range(1, modo.players.size()):
		var b: Vector3 = modo.players[i]["base"]
		var db := Vector2(b.x - p.x, b.z - p.z)
		var pb := C + Vector2(db.dot(rt), -db.dot(fw)) * k
		if pb.distance_to(C) < R - 5.0:
			c.draw_circle(pb, 4.5, Color(0.05, 0.07, 0.1, 0.9))
			c.draw_circle(pb, 3.2, CORES[i % CORES.size()])
	# D-355: as avoadas (pipinha amarela piscando); longe, uma seta na borda
	# com quantos metros
	var pisca := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 160.0)
	for f in modo.world.flyers:
		var fa: Flyer = f
		if not fa.cut or fa.tag >= 0 or fa.caught_by != null:
			continue
		var da := Vector2(fa.kite.position.x - p.x, fa.kite.position.z - p.z)
		var pa := C + Vector2(da.dot(rt), -da.dot(fw)) * k
		var cor_a := Color(1.0, 0.85, 0.2, pisca)
		if pa.distance_to(C) < R - 8.0:
			var ps := PackedVector2Array([pa + Vector2(0, -6.5), pa + Vector2(5.0, -0.5), pa + Vector2(0, 7.0), pa + Vector2(-5.0, -0.5)])
			c.draw_colored_polygon(ps, cor_a)
			ps.append(ps[0])
			c.draw_polyline(ps, Color(0.1, 0.08, 0.02, 0.9), 1.2, true)
		else:
			var dir_a := (pa - C).normalized()
			var na_borda := C + dir_a * (R - 7.0)
			var ld := Vector2(-dir_a.y, dir_a.x)
			c.draw_colored_polygon(PackedVector2Array([na_borda + dir_a * 7.0, na_borda + ld * 5.0, na_borda - ld * 5.0]), cor_a)
			if mapa_grande or da.length() < 200.0:
				c.draw_string(ThemeDB.fallback_font, na_borda - dir_a * 14.0 + Vector2(-10, 4), "%dm" % roundi(da.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.9, 0.5))
	# borda: anel e o norte
	c.draw_arc(C, R + 1.0, 0.0, TAU, 64, Color(1, 1, 1, 0.85), 2.0, true)
	if mapa_grande:
		c.draw_string(ThemeDB.fallback_font, C + Vector2(-60, R + 30), "toque para fechar", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))
	var norte := Vector2(0.0, -1.0)
	var pn := C + Vector2(norte.dot(rt), -norte.dot(fw)).normalized() * (R + 1.0)
	c.draw_circle(pn, 9.0, Color(0.85, 0.2, 0.22))
	c.draw_string(ThemeDB.fallback_font, pn + Vector2(-4.5, 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	# a sua casa (ícone num alfinete), presa na borda se estiver longe
	var casa: Vector3 = Bairro.LAJES[0]
	var dc := Vector2(casa.x - p.x, casa.z - p.z)
	var pc := C + Vector2(dc.dot(rt), -dc.dot(fw)) * k
	if pc.distance_to(C) > R - 11.0:
		pc = C + (pc - C).normalized() * (R - 11.0)
	c.draw_circle(pc, 10.0, Color(1.0, 0.78, 0.2))
	c.draw_circle(pc, 8.0, Color(0.08, 0.1, 0.14))
	c.draw_colored_polygon(PackedVector2Array([pc + Vector2(-4.5, 0.5), pc + Vector2(4.5, 0.5), pc + Vector2(4.5, 5.0), pc + Vector2(-4.5, 5.0)]), Color(1.0, 0.84, 0.22))
	c.draw_colored_polygon(PackedVector2Array([pc + Vector2(-6.0, 1.0), pc + Vector2(0.0, -5.5), pc + Vector2(6.0, 1.0)]), Color(1.0, 0.84, 0.22))
	# você: cone de visão (a câmera olha sempre para cima no mapa) e a seta
	var cone := PackedVector2Array([C])
	for kk in 9:
		cone.append(C + Vector2.from_angle(-PI * 0.5 - 0.5 + kk * 0.125) * (34.0 if not mapa_grande else 60.0))
	c.draw_colored_polygon(cone, Color(0.35, 0.8, 1.0, 0.16))
	var olha := Vector2(-sin(_andador.rumo), -cos(_andador.rumo))
	var dir_v := Vector2(olha.dot(rt), -olha.dot(fw)).normalized()
	var lado := Vector2(-dir_v.y, dir_v.x)
	c.draw_circle(C, 9.0, Color(0.35, 0.8, 1.0, 0.25))
	var seta := PackedVector2Array([C + dir_v * 9.0, C - dir_v * 6.0 + lado * 6.5, C - dir_v * 3.0, C - dir_v * 6.0 - lado * 6.5])
	c.draw_colored_polygon(seta, Color(1, 1, 1))
	seta.append(seta[0])
	c.draw_polyline(seta, Color(0.1, 0.55, 0.9), 1.5, true)


func _desenhar_carretilha(c: Control, tela: Vector2) -> void:
	# D-296: a sua carretilha de verdade (o desenho da lateral, girando com a
	# linha) num círculo grafite com o aro laranja, no jeito da tela inicial
	var centro := Vector2(104.0, tela.y - 104.0)
	var R := 78.0
	c.draw_circle(centro + Vector2(0.0, 4.0), R + 6.0, Color(0, 0, 0, 0.3))
	c.draw_circle(centro, R + 6.0, Color(1.0, 0.55, 0.15, 0.95))
	c.draw_circle(centro, R + 2.0, Color(0.03, 0.04, 0.07, 0.9))
	# a linha enrolada (anel com a cor da linha)
	var cor_l: Color = Estilos.LINHAS[modo.you_line]["cor"]
	c.draw_arc(centro, R - 4.0, 0.0, TAU, 64, cor_l, 6.0, true)
	var m := int(Estilos.LINHAS[modo.you_line].get("carretilha", 0))
	var tex := Carretel._textura(m)
	if tex != null:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for k in 48:
			var a := TAU * k / 48.0
			var q := Vector2(cos(a), sin(a))
			pts.append(centro + q * (R - 9.0))
			uvs.append(Vector2(0.5, 0.5) + q.rotated(-_giro_carretilha) * 0.5)
		c.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
	else:
		c.draw_circle(centro, R - 9.0, Color(0.18, 0.19, 0.24))
		for k in 4:
			var a := _giro_carretilha + k * PI / 2.0
			c.draw_line(centro + Vector2.from_angle(a) * 22.0, centro + Vector2.from_angle(a) * (R - 12.0), Color(1, 1, 1, 0.35), 3.0)
	# o eixo e a manivela
	c.draw_circle(centro, 13.0, Color(0.12, 0.12, 0.14))
	c.draw_circle(centro, 8.0, Color(0.78, 0.8, 0.84))
	var cabo := centro + Vector2.from_angle(_giro_carretilha) * (R - 22.0)
	c.draw_circle(cabo, 11.0, Color(0.06, 0.06, 0.08))
	c.draw_circle(cabo, 7.0, Visual.AMARELO_HUD)


var _fatias: Array = []   ## D-162: [posição, quando] dos últimos fatiados


func _desenhar_resto_sobreposicao(c: Control, tela: Vector2, fonte: Font) -> void:
	# D-162: estalo branco curto onde uma linha foi fatiada
	var agora_f := Time.get_ticks_msec() / 1000.0
	for fz in _fatias.duplicate():
		var idade := agora_f - float(fz[1])
		if idade > 0.45:
			_fatias.erase(fz)
			continue
		var pz: Vector3 = fz[0]
		if _camera.is_position_behind(pz):
			continue
		var sz := _camera.unproject_position(pz)
		var raio := 6.0 + 40.0 * idade
		var alfa := 1.0 - idade / 0.45
		for k in 8:
			var ang := k * PI / 4.0 + 0.3
			c.draw_line(sz + Vector2.from_angle(ang) * raio * 0.5, sz + Vector2.from_angle(ang) * raio, Color(1, 1, 1, alfa), 2.0)
	# D-172: sem a faísca nos pontos em que as linhas se tocam (pedido do Lucas)

	# D-251: os nomes ficam em cima dos pipeiros, não nas pipas (no céu
	# eram tantos nomes e setas que quase não dava para ver as pipas). Sem
	# o "avoada!" e sem as setas na borda da tela.
	var eu := modo.you()
	if eu != null and not eu.cut:
		_seta_do_bico(eu)
	var cam_pos := _camera.global_position
	for i in range(1, mini(_corpos.size(), modo.players.size())):
		var corpo: Node3D = _corpos[i]
		if corpo == null or not corpo.visible:
			continue
		var cabeca := corpo.global_position + Vector3(0.0, 2.05, 0.0)
		var dist := cabeca.distance_to(cam_pos)
		if dist > 60.0 or _camera.is_position_behind(cabeca):
			continue
		var s := _camera.unproject_position(cabeca)
		if not Rect2(Vector2(20, 20), tela - Vector2(40, 40)).has_point(s):
			continue
		var nome := String(modo.players[i]["name"])
		var cor: Color = CORES[i % CORES.size()]
		var tt := modo.turma_de(i) if not modo.turmas.is_empty() else -1
		if tt >= 0:
			cor = modo.turmas[tt]["cor"]   # D-334: a bolinha na cor da turma
		var alfa := clampf((60.0 - dist) / 20.0, 0.0, 1.0)
		var tam := int(clampf(lerpf(18.0, 13.0, dist / 60.0), 13.0, 18.0))
		# D-284: só o nome (o título em cima de cada um enchia a tela)
		var w := Visual.largura_c(nome, tam, 700)
		Visual.texto_c(c, s + Vector2(-w * 0.5 + 6.0, 0.0), nome, tam, Color(Visual.AZUL_NOME, alfa), 700, 4)
		c.draw_circle(s + Vector2(-w * 0.5 - 5.0, -float(tam) * 0.32), 4.5, Color(0, 0, 0, 0.6 * alfa))
		c.draw_circle(s + Vector2(-w * 0.5 - 5.0, -float(tam) * 0.32), 3.5, Color(cor, alfa))
		if tt >= 0:
			var tn := String(modo.turmas[tt]["nome"])
			var wt := Visual.largura_c(tn, tam - 4, 600)
			Visual.texto_c(c, s + Vector2(-wt * 0.5, float(tam) * 0.95), tn, tam - 4, Color(cor.lightened(0.2), alfa * 0.9), 600, 3)


## D-244: botão redondo do HUD: círculo escuro translúcido e letra Anton.
func _estilo_botao_hud(b: Button, cor: Color, tam: int) -> void:
	# D-264: o mesmo azul-marinho translúcido dos botões redondos de cima
	# (antes era cinza com aro claro)
	# D-296: grafite com o aro na cor do botão (como a tela inicial)
	# D-313: mais moderno: vidro escuro, aro com degradê para dentro e brilho
	# na cor do botão em volta; apertando, acende e encolhe um pouco
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.05, 0.06, 0.1, 0.68)
	e.set_corner_radius_all(60)
	e.border_color = Color(cor, 0.95)
	e.set_border_width_all(3)
	e.border_blend = true
	e.anti_aliasing = true
	e.shadow_color = Color(cor, 0.28)
	e.shadow_size = 9
	e.shadow_offset = Vector2(0, 0)
	var e2 := e.duplicate() as StyleBoxFlat
	e2.bg_color = Color(cor.darkened(0.35), 0.9)
	e2.shadow_color = Color(cor, 0.55)
	e2.shadow_size = 14
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, e)
	b.add_theme_stylebox_override("pressed", e2)
	b.add_theme_stylebox_override("hover_pressed", e2)
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", tam)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, cor)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	b.add_theme_constant_override("outline_size", 4)
	_apertar_anima(b)
	if not b.has_meta("brilho"):
		b.set_meta("brilho", true)
		b.draw.connect(_brilho_do_botao.bind(b, cor))   # D-338


## D-338: o acabamento dos botões da partida: um aro fino por dentro na cor do
## botão e um reflexo de vidro em cima (meia-lua clara), como botão de app
## moderno. Apertado: o aro de dentro acende. Desenhado antes do texto.
func _brilho_do_botao(b: Button, cor: Color) -> void:
	var r := b.size
	var raio := minf(r.x, r.y) * 0.5
	var redondo := absf(r.x - r.y) < 8.0
	var apertado := b.is_pressed() or b.button_pressed
	if redondo:
		var c := r * 0.5
		b.draw_arc(c, raio - 6.0, 0.0, TAU, 40, Color(cor, 0.55 if apertado else 0.22), 1.5, true)
		# reflexo: meia-lua clara na parte de cima
		var pts := PackedVector2Array()
		var cs := PackedColorArray()
		for k in 17:
			var a := PI + PI * float(k) / 16.0
			pts.append(c + Vector2(cos(a) * (raio - 9.0), sin(a) * (raio - 9.0) * 0.62 - raio * 0.12))
			cs.append(Color(1, 1, 1, 0.13 if apertado else 0.09))
		for k in range(16, -1, -1):
			var a2 := PI + PI * float(k) / 16.0
			pts.append(c + Vector2(cos(a2) * (raio - 14.0), sin(a2) * (raio - 14.0) * 0.25 - raio * 0.08))
			cs.append(Color(1, 1, 1, 0.0))
		b.draw_polygon(pts, cs)
	else:
		var rr := Rect2(Vector2(6, 6), r - Vector2(12, 12))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = Color(cor, 0.55 if apertado else 0.22)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(int(minf(rr.size.y * 0.5, 26.0)))
		sb.anti_aliasing = true
		b.draw_style_box(sb, rr)
		b.draw_rect(Rect2(Vector2(14, 8), Vector2(r.x - 28, r.y * 0.28)), Color(1, 1, 1, 0.07 if not apertado else 0.11))


## D-313: o botão encolhe um pouco ao apertar e volta com um pulinho.
func _apertar_anima(c: Control) -> void:
	c.resized.connect(func() -> void: c.pivot_offset = c.size * 0.5)
	c.pivot_offset = c.size * 0.5
	if c is BaseButton:
		(c as BaseButton).button_down.connect(func() -> void: _pulsar(c, 0.9))
		(c as BaseButton).button_up.connect(func() -> void: _pulsar(c, 1.0))


func _pulsar(c: Control, alvo: float) -> void:
	if not is_instance_valid(c):
		return
	var tw := c.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * alvo, 0.12 if alvo < 1.0 else 0.22)


## D-244: título de cada rival (fixo pelo nome): os títulos dos níveis do jogo.
func _titulo_do_bot(nome: String) -> String:
	return Economia.titulo(FreeMode.nivel_do_bot(nome))   # D-251: o mesmo número que dá a mão do bot no relô


## Seta curta saindo da sua pipa na direção do bico: ajuda a desbicar.
func _seta_do_bico(f: Flyer) -> void:
	var p := f.kite.position
	if _camera.is_position_behind(p):
		return
	var bico := f.kite.rotation * Vector3(0.0, 1.0, 0.0)
	var a := _camera.unproject_position(p)
	var b := _camera.unproject_position(p + bico * 0.6)
	var dir := (b - a)
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	var ponta := a + dir * 46.0
	_sobreposicao.draw_line(a + dir * 22.0, ponta, Color(1, 1, 1, 0.75), 3.0)
	_sobreposicao.draw_colored_polygon(PackedVector2Array([ponta + dir * 12.0, ponta + dir.orthogonal() * 7.0, ponta - dir.orthogonal() * 7.0]), Color(1, 1, 1, 0.75))


func _criar_interface() -> void:
	var camada := CanvasLayer.new()
	_camada_marcas = camada
	camada.name = "Interface"
	add_child(camada)
	if _sem_hud:
		camada.visible = false
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(raiz)

	# D-118: joystick do lado esquerdo (aparece onde o dedo toca)
	_joy = Joystick.new()
	_joy.name = "Joystick"
	raiz.add_child(_joy)
	_criar_botao_veiculo(raiz)
	_botao_amarrar = Button.new()
	_botao_amarrar.name = "Amarrar"
	_botao_amarrar.text = "AMARRAR NA MINHA LINHA"
	_botao_amarrar.focus_mode = Control.FOCUS_NONE
	_botao_amarrar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_botao_amarrar.offset_left = -170.0
	_botao_amarrar.offset_right = 170.0
	_botao_amarrar.offset_top = -190.0
	_botao_amarrar.offset_bottom = -130.0
	# D-313: no mesmo jeito dos outros (vidro escuro, aro e brilho amarelos)
	_estilo_botao_hud(_botao_amarrar, Color(1.0, 0.84, 0.22), 21)
	for st_a in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		(_botao_amarrar.get_theme_stylebox(st_a) as StyleBoxFlat).set_corner_radius_all(30)
	_botao_amarrar.add_to_group("botao_livre")
	_botao_amarrar.visible = false
	_botao_amarrar.pressed.connect(_amarrar_avoada)
	raiz.add_child(_botao_amarrar)
	_criar_loja_e_missoes(raiz)   # D-181
	# D-221: arrebentar a sua linha (a pipa vira avoada); dois toques
	_botao_arrebentar = Button.new()
	_botao_arrebentar.name = "Arrebentar"
	_botao_arrebentar.text = "ARREBENTAR\nLINHA"
	_botao_arrebentar.focus_mode = Control.FOCUS_NONE
	_botao_arrebentar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_botao_arrebentar.offset_left = -150.0
	_botao_arrebentar.offset_right = -50.0
	_botao_arrebentar.offset_top = -320.0
	_botao_arrebentar.offset_bottom = -220.0
	_botao_arrebentar.add_theme_font_size_override("font_size", 13)
	var eab := StyleBoxFlat.new()
	eab.bg_color = Color(0.2, 0.03, 0.03, 0.35)
	eab.set_corner_radius_all(50)
	eab.border_color = Color(1.0, 0.35, 0.3, 0.75)
	eab.set_border_width_all(3)
	_botao_arrebentar.add_theme_stylebox_override("normal", eab)
	_botao_arrebentar.add_theme_stylebox_override("hover", eab)
	_botao_arrebentar.add_theme_stylebox_override("pressed", eab)
	_botao_arrebentar.add_to_group("botao_livre")
	_botao_arrebentar.visible = false
	_botao_arrebentar.pressed.connect(_toque_arrebentar)
	raiz.add_child(_botao_arrebentar)
	# D-235: PUXAR (segurar), grande no canto de baixo à direita
	_botao_puxar = Panel.new()
	_botao_puxar.name = "Puxar"
	_botao_puxar.mouse_filter = Control.MOUSE_FILTER_IGNORE   # o toque é lido em _toque (vários dedos)
	_botao_puxar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_botao_puxar.offset_left = -300.0
	_botao_puxar.offset_right = -150.0
	_botao_puxar.offset_top = -200.0
	_botao_puxar.offset_bottom = -50.0
	var epx := StyleBoxFlat.new()
	# D-244: círculo escuro translúcido com o texto amarelo (como o SUBIR dos
	# jogos de pipa de celular)
	# D-296: aro amarelo-laranja grosso (o botão principal, como o JOGAR)
	epx.bg_color = Color(0.05, 0.06, 0.1, 0.62)
	epx.border_blend = true   # D-313
	epx.set_corner_radius_all(75)
	epx.border_color = Color(1.0, 0.72, 0.15, 0.9)
	epx.set_border_width_all(5)
	epx.shadow_color = Color(1.0, 0.55, 0.1, 0.35)
	epx.shadow_size = 8
	epx.anti_aliasing = true
	_botao_puxar.add_theme_stylebox_override("panel", epx)
	var lpx := Label.new()
	lpx.text = "PUXAR"
	lpx.set_anchors_preset(Control.PRESET_FULL_RECT)
	lpx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lpx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lpx.add_theme_font_override("font", Visual.fonte_rotulo())
	lpx.add_theme_font_size_override("font_size", 32)
	lpx.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	lpx.add_theme_color_override("font_outline_color", Color(0.35, 0.12, 0.0, 0.85))
	lpx.add_theme_constant_override("outline_size", 6)
	lpx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao_puxar.add_child(lpx)
	_botao_puxar.visible = false
	raiz.add_child(_botao_puxar)
	# D-307: ENROLAR (segurar), menor, à esquerda do PUXAR, aro azul
	_botao_enrolar = Panel.new()
	_botao_enrolar.name = "Enrolar"
	_botao_enrolar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao_enrolar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_botao_enrolar.offset_left = -420.0
	_botao_enrolar.offset_right = -310.0
	_botao_enrolar.offset_top = -310.0   # acima, à esquerda do PUXAR (embaixo ficava atrás da dica)
	_botao_enrolar.offset_bottom = -200.0
	var eer := epx.duplicate() as StyleBoxFlat
	eer.set_corner_radius_all(55)
	eer.border_color = Color(0.35, 0.85, 1.0, 0.9)
	eer.set_border_width_all(4)
	eer.shadow_color = Color(0.2, 0.7, 1.0, 0.3)
	_botao_enrolar.add_theme_stylebox_override("panel", eer)
	var ler := lpx.duplicate() as Label
	ler.text = "ENROLAR"
	ler.add_theme_font_size_override("font_size", 19)
	ler.add_theme_color_override("font_color", Color(0.7, 0.93, 1.0))
	ler.add_theme_color_override("font_outline_color", Color(0.0, 0.12, 0.25, 0.85))
	_botao_enrolar.add_child(ler)
	_botao_enrolar.visible = false
	raiz.add_child(_botao_enrolar)
	# D-121: botão de pular (some com a pipa no alto)
	_botao_pular = Button.new()
	_botao_pular.name = "Pular"
	_botao_pular.text = "PULAR"
	_botao_pular.focus_mode = Control.FOCUS_NONE
	_botao_pular.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_botao_pular.offset_left = -150.0
	_botao_pular.offset_right = -50.0
	_botao_pular.offset_top = -320.0
	_botao_pular.offset_bottom = -220.0
	_botao_pular.add_theme_font_size_override("font_size", 18)
	var ep := StyleBoxFlat.new()
	ep.bg_color = Color(0.05, 0.1, 0.2, 0.35)
	ep.set_corner_radius_all(50)
	ep.border_color = Color(0.4, 0.9, 1.0, 0.7)
	ep.set_border_width_all(3)
	_botao_pular.add_theme_stylebox_override("normal", ep)
	_botao_pular.add_theme_stylebox_override("hover", ep)
	var ep2 := ep.duplicate() as StyleBoxFlat
	ep2.bg_color = Color(0.3, 0.8, 1.0, 0.45)
	_botao_pular.add_theme_stylebox_override("pressed", ep2)
	_botao_pular.add_to_group("botao_livre")
	_botao_pular.button_down.connect(_pular)
	_botao_pular.visible = false
	raiz.add_child(_botao_pular)
	# D-168: pegar a pipa de outro que arriou ao seu alcance (ou deixar ali)
	_botao_roubar = Button.new()
	_botao_roubar.name = "Roubar"
	_botao_roubar.text = "PEGAR\nA PIPA"
	_botao_roubar.focus_mode = Control.FOCUS_NONE
	_botao_roubar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_botao_roubar.offset_left = -150.0
	_botao_roubar.offset_right = -50.0
	_botao_roubar.offset_top = -440.0
	_botao_roubar.offset_bottom = -340.0
	_botao_roubar.add_theme_font_size_override("font_size", 16)
	var er := ep.duplicate() as StyleBoxFlat
	er.border_color = Color(1.0, 0.8, 0.2, 0.9)
	_botao_roubar.add_theme_stylebox_override("normal", er)
	_botao_roubar.add_theme_stylebox_override("hover", er)
	_botao_roubar.add_theme_stylebox_override("pressed", ep2)
	_botao_roubar.add_to_group("botao_livre")
	_botao_roubar.pressed.connect(_roubar_pipa)
	_botao_roubar.visible = false
	raiz.add_child(_botao_roubar)
	# D-226: bambu para pegar avoada alta (linha, rabiola ou a pipa)
	_botao_bambu = _botao_roubar.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button
	_botao_bambu.name = "Bambu"
	_botao_bambu.text = "BAMBU"
	_botao_bambu.offset_left = -270.0
	_botao_bambu.offset_right = -170.0
	_botao_bambu.offset_top = -320.0
	_botao_bambu.offset_bottom = -220.0
	_botao_bambu.pressed.connect(_alternar_bambu)
	raiz.add_child(_botao_bambu)
	_criar_botoes_marimba(raiz)   # D-320
	# D-339: INSPECIONAR (mostrar a pipa e a carretilha de perto)
	_botao_inspec = _botao_roubar.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button
	_botao_inspec.name = "Inspecionar"
	_botao_inspec.text = "INSPE-\nCIONAR"
	_botao_inspec.offset_left = -390.0
	_botao_inspec.offset_right = -290.0
	_botao_inspec.offset_top = -440.0
	_botao_inspec.offset_bottom = -340.0
	_botao_inspec.pressed.connect(_alternar_inspecionar)
	_botao_inspec.visible = false
	raiz.add_child(_botao_inspec)
	# D-361: guardar a pipa e a carretilha e ficar de mãos vazias
	_botao_maos = _botao_roubar.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button
	_botao_maos.name = "MaosLivres"
	_botao_maos.text = "MÃOS\nLIVRES"
	_botao_maos.offset_left = -510.0
	_botao_maos.offset_right = -410.0
	_botao_maos.offset_top = -440.0
	_botao_maos.offset_bottom = -340.0
	_botao_maos.pressed.connect(_alternar_maos_livres)
	_botao_maos.visible = false
	raiz.add_child(_botao_maos)
	_raiz_hud_tutorial = raiz
	if not tutorial_feito:
		_criar_tutorial()   # D-325
	# D-179: fazer carinho no cachorro
	_botao_carinho = _botao_roubar.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button   # sem copiar o "pegar a pipa"
	_botao_carinho.name = "Carinho"
	_botao_carinho.text = "FAZER\nCARINHO"
	_botao_carinho.pressed.connect(_fazer_carinho)
	raiz.add_child(_botao_carinho)
	# D-244: botões de ação no mesmo estilo (círculo escuro translúcido, letra
	# condensada grossa)
	_estilo_botao_hud(_botao_arrebentar, Color(1.0, 0.6, 0.55), 17)

	_estilo_botao_hud(_botao_pular, Visual.LARANJA_CLARO, 22)
	if _botao_inspec != null:
		_estilo_botao_hud(_botao_inspec, Color(0.62, 0.92, 1.0), 15)
	if _botao_maos != null:
		_estilo_botao_hud(_botao_maos, Color(0.85, 0.95, 0.7), 15)   # D-361
	for bt in [_botao_roubar, _botao_bambu, _botao_carinho]:
		_estilo_botao_hud(bt, Color(1.0, 0.86, 0.36), 18)
	_estilo_botao_hud(_botao_marimba, Color(0.6, 0.92, 1.0), 16)

	_sobreposicao = Control.new()
	_sobreposicao.name = "Sobreposicao"
	_sobreposicao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sobreposicao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sobreposicao.draw.connect(_desenhar_sobreposicao)
	raiz.add_child(_sobreposicao)

	# D-094: placar completo num painel que abre tocando no placar compacto
	_placar_painel = PanelContainer.new()
	_placar_painel.name = "PlacarCompleto"
	_placar_painel.add_theme_stylebox_override("panel", Visual.caixa(18))
	_placar_painel.position = Vector2(20.0, 84.0)
	_placar_painel.visible = false
	_placar_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_placar_painel)
	_placar = _rotulo(_placar_painel, 17, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_placar.add_theme_constant_override("outline_size", 0)
	_botao_placar = Button.new()
	_botao_placar.name = "Placar"
	_botao_placar.flat = true
	_botao_placar.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		_botao_placar.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_botao_placar.position = Vector2(20.0, 16.0)
	_botao_placar.size = Vector2(330.0, 58.0)
	_botao_placar.add_to_group("botao_livre")
	_botao_placar.pressed.connect(func() -> void: _placar_painel.visible = not _placar_painel.visible)
	raiz.add_child(_botao_placar)
	_info = _rotulo(raiz, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_info.offset_left = -360.0
	_info.offset_right = 360.0
	_info.offset_top = -48.0
	_info.offset_bottom = -12.0
	_aviso = _rotulo(raiz, 32, Color(1.0, 0.85, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.offset_left = -420.0
	_aviso.offset_right = 420.0
	_aviso.offset_top = 70.0
	_aviso.offset_bottom = 160.0
	_banner = _rotulo(raiz, 48, Color(1.0, 0.82, 0.15), HORIZONTAL_ALIGNMENT_CENTER)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.offset_left = -520.0
	_banner.offset_right = 520.0
	_banner.offset_top = -120.0
	_banner.offset_bottom = -40.0
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.visible = false
	# D-345: o combo de cortes (a pipinha no alto, no meio)
	_combo = ComboCortes.new()
	_combo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo.offset_left = -170.0
	_combo.offset_right = 170.0
	_combo.offset_top = 6.0
	_combo.offset_bottom = 250.0
	raiz.add_child(_combo)
	_dica = _rotulo(raiz, 20, Color(0.9, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_dica.text = "Deslize ↑ manda linha · ↓ puxa · toque: tenteio · 2 toques: vira · segure 1 s: puxão"
	_texto_controles()   # D-235
	_dica.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dica.offset_left = -420.0
	_dica.offset_right = 420.0
	_dica.offset_top = -90.0
	_dica.offset_bottom = -54.0
	# D-094: estes rótulos guardam o texto; o desenho é feito pela interface nova
	for l in [_info, _aviso, _banner, _dica]:
		l.modulate.a = 0.0

	# D-094: botões redondos com ícone — câmera, ajustes, pausa (o Lab fica na pausa)
	var cantos := HBoxContainer.new()
	cantos.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cantos.offset_left = -720.0   # D-154: + o botão do zoom; D-273: + a mochila; D-337: + o chat
	cantos.offset_right = -20.0
	cantos.offset_top = 14.0
	cantos.alignment = BoxContainer.ALIGNMENT_END
	cantos.add_theme_constant_override("separation", 14)
	raiz.add_child(cantos)
	_cantos = cantos
	# D-154: zoom (olhos): 2x, 4x e volta ao normal
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(10.0, 1.0)
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cantos.add_child(vao)
	# D-274: RECARREGAR a carretilha (aparece embaixo do medidor de jardas)
	_botao_recarregar = Telas.BotaoAcao.new("RECARREGAR", "")
	_botao_recarregar.name = "Recarregar"
	(_botao_recarregar as Telas.BotaoAcao).tamanho = 16
	_botao_recarregar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_botao_recarregar.visible = false
	_botao_recarregar.pressed.connect(_recarregar)
	raiz.add_child(_botao_recarregar)
	# D-337: o chat da zoeira (frases prontas)
	var chat: Button = BotaoRedondo.new("chat")
	chat.name = "BotaoChat"
	cantos.add_child(chat)
	chat.pressed.connect(_abrir_chat)
	_criar_chat(raiz)
	# D-273: a mochila (equipar pipa, linha e rabiola sem sair da partida)
	# D-354: a roda de emotes
	var bt_emote: Button = BotaoRedondo.new("emote")
	bt_emote.name = "BotaoEmote"
	cantos.add_child(bt_emote)
	bt_emote.pressed.connect(_abrir_emotes)
	var moch: Button = BotaoRedondo.new("mochila")
	moch.name = "BotaoMochila"
	cantos.add_child(moch)
	moch.pressed.connect(_abrir_mochila)
	_botao_zoom = BotaoRedondo.new("olhos")
	_botao_zoom.name = "Zoom"
	cantos.add_child(_botao_zoom)
	_botao_zoom.pressed.connect(trocar_zoom)
	var cam: Button = BotaoRedondo.new("camera")
	cam.name = "Camera"
	cantos.add_child(cam)
	cam.pressed.connect(func() -> void: _primeira_pessoa = not _primeira_pessoa)
	# D-284: a engrenagem saiu do alto (Configurações fica na Pausa)
	var pausa: Button = BotaoRedondo.new("pausa")
	pausa.name = "Pausa"
	cantos.add_child(pausa)
	pausa.pressed.connect(_pausar)
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_pausa(raiz)

	_criar_ajustes(raiz)

	_criar_painel_mao(raiz)
	_criar_lobby(raiz)
	_criar_roda_emotes()   # D-354

	var versao := Label.new()
	_versao = versao
	versao.text = "PIPA BRASIL %s · build %s" % [ProjectSettings.get_setting("application/config/version", "?"), BuildInfo.COMMIT]
	versao.add_theme_font_size_override("font_size", 11)
	versao.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	versao.offset_left = 12.0
	versao.offset_top = -34.0
	versao.modulate.a = 0.7
	versao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(versao)


## D-264: Configurações numa janela no meio da tela, no estilo do lobby:
## o jogo escurece atrás, as opções em grupos (Som, Controles, Desempenho),
## cada linha com o nome e o valor numa pílula; X ou tocar fora fecha. Os
## botões e os nomes são os mesmos de antes (os textos "Nome: valor" também).
func _criar_ajustes(raiz: Control) -> void:
	_painel_ajustes = PanelContainer.new()
	_painel_ajustes.name = "Ajustes"
	_painel_ajustes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_ajustes.add_theme_stylebox_override("panel", Telas.fundo_escuro())
	_painel_ajustes.visible = false
	_painel_ajustes.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_ajustes.add_to_group("botao_livre")
	raiz.add_child(_painel_ajustes)
	_painel_ajustes.gui_input.connect(func(ev: InputEvent) -> void:
		# tocar fora da janela fecha
		if (ev is InputEventMouseButton and not (ev as InputEventMouseButton).pressed) or (ev is InputEventScreenTouch and not (ev as InputEventScreenTouch).pressed):
			_painel_ajustes.visible = false)
	_painel_ajustes.visibility_changed.connect(func() -> void:
		if _botao_lobby != null:
			_botao_lobby.visible = not _no_lobby
		if _painel_ajustes.visible and _painel_ajustes.get_parent() != null:
			_painel_ajustes.get_parent().move_child(_painel_ajustes, -1))
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_ajustes.add_child(centro)
	var folha := PanelContainer.new()
	folha.name = "Janela"
	var est := Telas.vidro(Telas.VIDRO_FORTE, 26)
	est.content_margin_left = 30
	est.content_margin_right = 26
	est.content_margin_top = 20
	est.content_margin_bottom = 24
	folha.add_theme_stylebox_override("panel", est)
	folha.custom_minimum_size = Vector2(1000.0, 0.0)
	folha.mouse_filter = Control.MOUSE_FILTER_STOP
	centro.add_child(folha)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 16)
	folha.add_child(caixa)
	# cabeçalho: título, frase e o X
	var cab := HBoxContainer.new()
	caixa.add_child(cab)
	var tit := VBoxContainer.new()
	tit.add_theme_constant_override("separation", -2)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	var titulo_aj := Telas.rotulo("CONFIGURAÇÕES", 42)
	titulo_aj.name = "Titulo"
	tit.add_child(titulo_aj)
	tit.add_child(Telas.rotulo("Toque numa opção para trocar. Tudo fica salvo neste aparelho.", 18, Telas.CINZA, false, 500))
	var fechar := Telas.BotaoFechar.new()
	fechar.name = "Fechar"
	fechar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	fechar.pressed.connect(func() -> void: _painel_ajustes.visible = false)
	cab.add_child(fechar)
	# duas colunas de opções
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 24)
	caixa.add_child(colunas)
	var col1 := VBoxContainer.new()
	col1.add_theme_constant_override("separation", 10)
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_child(col1)
	var col2 := VBoxContainer.new()
	col2.add_theme_constant_override("separation", 10)
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_child(col2)
	var linha := func(pai: Control, nome: String, icone: String, cor: Color) -> Button:
		var b := Telas.LinhaAjuste.new(icone, cor)
		b.name = nome
		pai.add_child(b)
		return b
	col1.add_child(Telas.secao("SOM E VIBRAÇÃO"))
	# D-222: volume da música do lobby (fica salvo)
	_botao_musica = linha.call(col1, "Musica", "som", Telas.AMARELO)
	_botao_musica.pressed.connect(func() -> void:
		_musica.trocar_nivel()
		_texto_musica()
		_salvar_preferencias())
	# D-261: volume da música da partida (fica salvo)
	_botao_musica_partida = linha.call(col1, "MusicaPartida", "som", Telas.AMARELO)
	_botao_musica_partida.pressed.connect(func() -> void:
		_musica.trocar_nivel_partida()
		_texto_musica()
		_salvar_preferencias())
	_texto_musica()
	# D-193: vibrar enquanto a sua linha cruza com outra (fica salvo)
	_botao_vibrar = linha.call(col1, "Vibrar", "carretel", Telas.AMARELO)
	_botao_vibrar.pressed.connect(_alternar_vibrar)   # o toque no botão já testa (no iPhone precisa ser num toque)
	_texto_vibrar()
	# D-233: painel de diagnóstico (fica salvo)
	_diag = Diagnostico.new()
	raiz.add_child(_diag)
	_diag.mostrar(_diag_salvo)
	_diag.visible = _diag_salvo and not _no_lobby
	# D-235: puxar com botão ou deslizando; toque solta linha
	col2.add_child(Telas.secao("CONTROLES"))
	_botao_modo_puxar = linha.call(col2, "ModoPuxar", "pipa", Telas.AZUL_VIVO)
	_botao_modo_puxar.pressed.connect(_alternar_puxar)
	# D-352: "Toque solta linha" saiu (o Lucas: "péssima, remove")
	_texto_controles()
	col2.add_child(Telas.secao("DESEMPENHO"))
	# D-248: limite de FPS (30, 60, 120, 144 ou sem limite; fica salvo)
	_botao_fps = linha.call(col2, "LimiteFPS", "graficos", Telas.VERDE)
	_botao_fps.pressed.connect(_ciclar_fps)
	_texto_fps()
	_botao_diag = linha.call(col2, "Diagnostico", "graficos", Telas.VERDE)
	_botao_diag.pressed.connect(func() -> void:
		_diag.mostrar(not _diag.ligado)
		_texto_diag()
		_salvar_preferencias())
	_texto_diag()
	_botao_diag.visible = not BuildInfo.versao_da_loja()   # D-362: na loja, sem ferramenta de teste
	# rodapé: a versão e o Voltar ao lobby (D-161: dois toques)
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 16)
	caixa.add_child(rodape)
	var ver := Telas.rotulo("PIPA BRASIL %s" % ProjectSettings.get_setting("application/config/version", "?"), 15, Color(Telas.CINZA, 0.7), false, 500)
	ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rodape.add_child(ver)
	var sair := Telas.LinhaAjuste.new("", Telas.VERMELHO)
	sair.perigo = true
	sair.text = "Voltar ao lobby"
	sair.custom_minimum_size = Vector2(300.0, 58.0)
	_botao_lobby = sair
	_botao_lobby.name = "VoltarLobby"
	_botao_lobby.pressed.connect(_voltar_ao_lobby)
	rodape.add_child(sair)


func _rotulo(pai: Control, tamanho: int, cor: Color, alinhamento: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = alinhamento
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if alinhamento == HORIZONTAL_ALIGNMENT_CENTER else TextServer.AUTOWRAP_OFF
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func _botao(pai: Control, texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	estilo.set_corner_radius_all(14)
	estilo.set_content_margin_all(10)
	b.add_theme_stylebox_override("normal", estilo)
	b.add_theme_stylebox_override("hover", estilo)
	b.add_to_group("botao_livre")
	pai.add_child(b)
	return b


## D-329: os moleques da rua (free_mode.moleques) correndo atrás das avoadas.
var _moleques_corpos: Array = []
## D-329: o letreiro em cima da pipa do Dono do Bairro e das pipas raras
var _letreiros: Dictionary = {}   ## Flyer -> Label3D
const LETREIROS := false   ## D-336


func _atualizar_letreiros() -> void:
	# D-336: sem letreiro (o Lucas pediu: o brilho já mostra a pipa rara)
	var querem := {}
	if not LETREIROS:
		for k in _letreiros.keys():
			(_letreiros[k] as Node).queue_free()
		_letreiros.clear()
		return
	if modo.chefe >= 0 and modo.chefe < modo.players.size():
		var fc: Flyer = modo.players[modo.chefe]["flyer"]
		if fc != null and not fc.cut:
			querem[fc] = ["DONO DO BAIRRO", Color(1.0, 0.82, 0.2)]
	for fr in modo.raras:
		if modo.world.flyers.has(fr) and not querem.has(fr):
			# D-332: o nome e a cor da raridade
			var est_r := int(modo.raras[fr])
			var nr := "PIPA " + Economia.nome_raridade(est_r).to_upper()
			querem[fr] = [nr if not (fr as Flyer).cut else nr + " AVOOU!", Economia.cor_raridade(est_r).lightened(0.15)]
	for k in _letreiros.keys():
		if not querem.has(k) or _tomadas.has(k):
			(_letreiros[k] as Node).queue_free()
			_letreiros.erase(k)
	for k in querem:
		if _tomadas.has(k):
			continue
		var l: Label3D = _letreiros.get(k)
		if l == null:
			l = Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.fixed_size = true
			l.pixel_size = 0.0016
			l.font_size = 30
			l.outline_size = 10
			l.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
			add_child(l)
			_letreiros[k] = l
		l.text = String(querem[k][0])
		l.modulate = querem[k][1]
		l.global_position = (k as Flyer).kite.position + Vector3(0.0, 1.6, 0.0)


func _animar_moleques(delta: float) -> void:
	var ms: Array = modo.moleques
	while _moleques_corpos.size() > ms.size():
		(_moleques_corpos.pop_back() as Node).queue_free()
	while _moleques_corpos.size() < ms.size() and Pessoa.disponivel() and not _boneco_antigo:
		var k := _moleques_corpos.size()
		var c: Node3D = Pessoa.new()
		add_child(c)
		c.call("construir_pessoa", 13 + k * 3, k != 1, CORES[(k + 5) % CORES.size()].darkened(0.2))
		c.set("sem_linha", true)
		for mi in c.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.position = (ms[k]["an"] as Andador).pos
		_moleques_corpos.append(c)
	for k in mini(ms.size(), _moleques_corpos.size()):
		var c: Node3D = _moleques_corpos[k]
		var an: Andador = ms[k]["an"]
		c.position = an.pos
		var dcam := c.global_position.distance_to(_camera.global_position) if _camera != null else 0.0
		c.visible = dcam < 75.0
		if not c.visible:
			continue
		var dt_b := delta
		if dcam > 45.0:
			if (Engine.get_process_frames() + k) % 3 != 0:
				continue
			dt_b = delta * 3.0
		c.call("andar", an.vel, dt_b)
		if _pose_do_xepeiro("m%d" % k, c, ms[k], dt_b):
			continue
		c.set("mao_e_alvo", Vector3.INF)
		c.set("fecha_d", 0.0)
		c.set("fecha_e", 0.0)
		c.set("sem_linha", true)
		var av: Flyer = ms[k].get("av")
		var olha := an.pos + Vector3(-sin(an.rumo), 0.0, -cos(an.rumo)) * 20.0 + Vector3(0.0, 1.5, 0.0)
		if av != null and is_instance_valid(av) and modo.world.flyers.has(av):
			olha = av.kite.position   # de olho na avoada
		c.call("atualizar", c.global_transform * Vector3(0.3, 0.95, -0.1), olha, 0.0, dt_b)


## D-331: o xepeiro faz o que você faz: segurando a linha (o nó, empinando,
## mão sobre mão) e guardando a pipa (chega nas mãos, enrola a rabiola, vai
## para as costas). Devolve true quando posou o boneco.
var _xepeiro_guarda: Dictionary = {}   ## k -> item da animação de guardar
var _xepeiro_costas: Dictionary = {}   ## chave -> Array de vistas nas costas (até 2)
var _xepeiro_corpo_de: Dictionary = {}  ## chave -> corpo (boneco) dono das costas


func _bot_com_pipa(i: int) -> bool:
	if i <= 0 or i >= modo.players.size():
		return false
	var f: Flyer = modo.players[i]["flyer"]
	return f != null and not f.cut


func _pose_do_xepeiro(chave: String, c: Node3D, m: Dictionary, dt: float) -> bool:
	var fr := -c.global_basis.z
	var lado := c.global_basis.x
	var g: Dictionary = _xepeiro_guarda.get(chave, {})
	if not g.is_empty() and is_instance_valid(g.get("v")):
		var v: Node3D = g["v"]
		var gp := v.global_position
		c.set("sem_linha", false)
		match int(g["fase"]):
			5:
				# a esquerda segura a pipa, a direita dá as voltas da rabiola
				var rab: Dictionary = g.get("rab", {})
				var volta := gp
				if not rab.is_empty():
					volta = _ponto_de_enrolar(rab, v)
				var w := modo.world.time * TAU * 2.2
				c.set("mao_e_alvo", gp + Vector3(0.0, -0.12, 0.0) - lado * 0.08)
				c.call("atualizar", volta + (lado * cos(w) + fr * sin(w)) * 0.1, gp + fr * 0.6 + Vector3(0.0, -0.3, 0.0), 0.0, dt)
			4:
				# leva a pipa para as costas
				c.set("mao_e_alvo", gp - lado * 0.1)
				c.call("atualizar", gp + lado * 0.1, c.global_position + fr * 3.0 + Vector3(0.0, 1.4, 0.0), 0.0, dt)
			_:
				# a pipa chegando / nas mãos
				c.set("mao_e_alvo", gp - lado * 0.12)
				c.call("atualizar", gp + lado * 0.12, gp, 0.0, dt)
		return true
	# o xepeiro guarda a linha em "fl" (estado "linha"); o bot, em "segura_av"
	var fl: Flyer = m.get("segura_av") if m.has("segura_av") else (m.get("fl") if String(m.get("estado", "")) == "linha" else null)
	if fl == null or not modo.world.flyers.has(fl) or fl.line == null:
		return false
	c.set("sem_linha", false)
	var peito := c.global_transform * Vector3(0.0, 1.1, -0.25)
	if float(m.get("no_t", 0.0)) > 0.0:
		# dando o nó: as duas mãos juntas na frente, dando as voltas
		var w2 := modo.world.time * TAU * 1.8
		c.set("mao_e_alvo", peito - lado * 0.05 + Vector3(0.0, 0.03 * sin(w2), 0.0))
		c.set("fecha_e", 1.0)
		c.set("fecha_d", 0.6)
		var kp := fl.kite.position
		c.call("atualizar", peito + lado * 0.05 + (Vector3.UP * cos(w2) + fr * sin(w2)) * 0.06, Vector3(kp.x, peito.y - 0.3, kp.z), 0.0, dt)   # de frente para a pipa
		return true
	if float(m.get("empina_t", 0.0)) > 0.0:
		# empinando a avoada: a mão na linha, olhando a pipa
		c.set("mao_e_alvo", Vector3.INF)
		c.set("fecha_d", 1.0)
		c.set("fecha_e", 0.0)
		c.call("atualizar", fl.hand_position, fl.kite.position, 0.3, dt)
		return true
	# puxando mão sobre mão
	var maos := _maos_puxando_3p(c, fl)
	c.set("mao_e_alvo", maos["e"])
	c.set("fecha_d", 1.15 * float(maos["gd"]))
	c.set("fecha_e", 1.15 * float(maos["ge"]))
	c.call("atualizar", maos["d"], fl.kite.position, 0.6, dt)
	return true


## D-331: o xepeiro pegou a pipa: a vista dela passa para a animação dele.
func _xepeiro_tomar(chave: String, corpo: Node3D, fl: Flyer) -> void:
	if not _vistas.has(fl) or corpo == null or not is_instance_valid(corpo):
		return
	var v: Node3D = _vistas[fl]
	_tomadas[fl] = true
	var rab := _rab_da_pipa(fl)   # D-361
	var velho: Dictionary = _xepeiro_guarda.get(chave, {})
	if not velho.is_empty() and is_instance_valid(velho.get("v")):
		(velho["v"] as Node).queue_free()
	_xepeiro_guarda[chave] = {"v": v, "def": fl.kite.definition, "rab": rab, "fase": 1, "t": 0.0, "origem": v.global_transform,
		"cor": _cor_de.get(fl, Color(0.85, 0.85, 0.85)), "corpo": corpo}


func _xepeiro_segura(c: Node3D) -> Transform3D:
	var b := c.global_basis.orthonormalized()
	return Transform3D(b * Basis(Vector3.RIGHT, -0.55), c.global_transform * Vector3(0.0, 1.1, -0.42))


func _xepeiro_costas_t(c: Node3D, slot: int) -> Transform3D:
	return c.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI), Vector3(0.0, 1.22 + 0.02 * float(slot), 0.2 + 0.025 * float(slot)))


func _xepeiros_guardam(delta: float) -> void:
	for k in _xepeiro_guarda.keys():
		var g: Dictionary = _xepeiro_guarda[k]
		var v: Node3D = g.get("v")
		var corpo: Node3D = g.get("corpo")
		if not is_instance_valid(v) or corpo == null or not is_instance_valid(corpo):
			if is_instance_valid(v):
				v.queue_free()
			_xepeiro_guarda.erase(k)
			continue
		g["t"] = float(g["t"]) + delta
		var t := float(g["t"])
		var segura := _xepeiro_segura(corpo)
		var rab: Dictionary = g.get("rab", {})
		match int(g["fase"]):
			1:
				# vem pela linha até as mãos (sem pular)
				var o: Transform3D = g["origem"]
				var dur := clampf(o.origin.distance_to(segura.origin) / 4.5, 0.3, 1.2)
				var kk := smoothstep(0.0, 1.0, t / dur)
				v.global_transform = Transform3D(o.basis.orthonormalized().slerp(segura.basis, kk), o.origin.lerp(segura.origin, kk) + Vector3(0.0, -0.3 * sin(kk * PI), 0.0))
				if t >= dur:
					g["fase"] = 5 if not rab.is_empty() else 4
					g["t"] = 0.0
					g["de"] = v.global_transform
					if not rab.is_empty():
						_rabiola_amontoar(rab, v, g["def"], -corpo.global_basis.z)
			5:
				v.global_transform = segura.rotated_local(Vector3.UP, PI)
				var n5 := (rab["p"] as PackedVector3Array).size()
				var dur_x := float(rab.get("dur", ENROLAR))   # D-361
				rab["voltas"] = clampi(int(floor(smoothstep(0.0, 1.0, t / dur_x) * n5)), 0, n5)
				if t >= dur_x:
					rab["voltas"] = n5
					rab["enrolada"] = true
					g["fase"] = 4
					g["t"] = 0.0
					g["de"] = v.global_transform
			4:
				var costas: Array = _xepeiro_costas.get(k, [])
				var para := _xepeiro_costas_t(corpo, costas.size())
				var kk4 := smoothstep(0.0, 1.0, t / GUARDAR_POR)
				var de: Transform3D = g["de"]
				v.global_transform = Transform3D(de.basis.orthonormalized().slerp(para.basis, kk4), de.origin.lerp(para.origin, kk4) + Vector3(0.0, 0.12 * sin(kk4 * PI), 0.0))
				if t >= GUARDAR_POR:
					costas.append(v)
					while costas.size() > 2:
						var vc: Node3D = costas.pop_front()
						if is_instance_valid(vc):
							vc.queue_free()
					_xepeiro_costas[k] = costas
					_xepeiro_corpo_de[k] = corpo
					_xepeiro_guarda.erase(k)
	# as pipas nas costas andam junto
	for k in _xepeiro_costas.keys():
		var costas2: Array = _xepeiro_costas[k]
		var c2: Node3D = _xepeiro_corpo_de.get(k)
		if c2 == null or not is_instance_valid(c2):
			continue
		# o bot subiu pipa nova: as das costas ficam guardadas (somem)
		var some := String(k).begins_with("b") and _bot_com_pipa(int(String(k).substr(1)))
		for i in costas2.size():
			if is_instance_valid(costas2[i]):
				(costas2[i] as Node3D).global_transform = _xepeiro_costas_t(c2, i)
				(costas2[i] as Node3D).visible = c2.visible and not some


func _desenhar_rabiolas_dos_xepeiros(delta: float) -> void:
	for k in _xepeiro_guarda:
		var g: Dictionary = _xepeiro_guarda[k]
		var rab: Dictionary = g.get("rab", {})
		if rab.is_empty() or not is_instance_valid(g.get("v")) or int(g["fase"]) == 1 and float(g["t"]) < 0.05:
			continue
		var v: Node3D = g["v"]
		var mao := _ponto_de_enrolar(rab, v) if int(g["fase"]) == 5 else Vector3.INF
		var pts: PackedVector3Array = _rabiola_com_voltas(rab, v, mao, delta) if int(g["fase"]) != 1 else rab["p"]
		if int(g["fase"]) == 1:
			_rabiola_passo(rab, _rabiola_ancora(v, g["def"]), minf(delta, 1.0 / 30.0))
			pts = rab["p"]
		_linhas.call("desenhar_cadeia", pts, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 2)
		_linhas.call("desenhar_fitinhas", pts, rab["cores"], Time.get_ticks_msec() / 1000.0, 0.09)


## Bonecos (D-057): viram para a pipa, um braço na linha, o outro abraça ao
## puxar.
func _animar_bonecos(delta: float) -> void:
	for i in mini(_corpos.size(), modo.players.size()):
		var corpo: Node3D = _corpos[i]
		# D-141: rivais longe da câmera: o corpo anima 1 quadro em 3 (e some
		# bem longe, onde nem se enxerga) — menos trabalho com muitos bots
		var dt_b := delta
		if i > 0 and _camera != null:
			var dcam := corpo.global_position.distance_to(_camera.global_position)
			var longe := 150.0 if Bairro.no_campo else 75.0   # D-186: no Campo os bots ficam a ~100 m da sua laje
			corpo.visible = dcam < longe   # D-143: lá longe o boneco é um risquinho
			if dcam > longe:
				continue
			if dcam > 45.0:
				if (Engine.get_process_frames() + i) % 3 != 0:
					continue
				dt_b = delta * 3.0
		var fl: Flyer = modo.players[i]["flyer"]
		var base: Vector3 = modo.players[i]["base"]
		if i == 0 and _no_veiculo != null:
			continue   # D-127: montado/dirigindo (_veiculos cuida do corpo)
		if i == 0 and _lanc_fase >= 1 and _lanc_fase <= 3:
			var pose := _pose_largada()
			corpo.position = pose["corpo"]
			# D-235: o corpo olha para onde a pipa vai (antes sempre para o -Z
			# do mapa: às vezes de costas para a própria pipa)
			var fr_l := _lanc_frente if _lanc_frente != Vector3.ZERO else Vector3(0.0, 0.0, -1.0)
			corpo.call("atualizar", pose["mao"], pose.get("olha", (pose["corpo"] as Vector3) + Vector3(0.0, 8.0, 0.0) + fr_l * 20.0), 0.0, dt_b)
			if _pipa_mao != null and _pipa_mao.visible:
				_pipa_mao.global_position = pose["pipa"]
				_pipa_mao.global_rotation = Vector3(0.0, corpo.rotation.y, 0.0)
				# D-091: a frente da pipa (papel e cabresto) fica virada para o
				# pipeiro; amarrando, deitada para os olhos verem o cabresto;
				# andando, meio inclinada; erguendo, vai ficando em pé
				var deita := -0.3   # D-235: mais em pé na frente (era -0,55, quase deitada)
				if _lanc_fase == 2:
					deita = lerpf(-0.55, -0.35, smoothstep(0.0, 1.0, _lanc_t / LARGADA_ANDAR))
				elif _lanc_fase == 3:
					deita = lerpf(-0.3, 0.1, _lanc_t / LARGADA_ERGUER)
				_pipa_mao.rotate_object_local(Vector3.RIGHT, deita)
				# amarrando: a pipa balança um pouco na mão
				if _lanc_fase == 1:
					_pipa_mao.rotate_object_local(Vector3.FORWARD, sin(_lanc_t * 9.0) * 0.05)
					if _buscando():
						_pipa_mao.rotate_object_local(Vector3.RIGHT, -0.4)   # voltando com ela na mão
			continue
		if i == 0:
			corpo.position = base
		if i == 0 and not _sentado.is_empty():
			_pose_sentado(corpo, dt_b)
			continue
		if i == 0:
			corpo.set("no_ar", _andador != null and not _andador.no_chao and _no_veiculo == null)   # D-338
			corpo.set("agachar", _carinho_k() if _carinho_ativo() else 0.0)
			if _carinho_ativo():
				# D-182: abaixado, a mão direita na cabeça do cachorro
				var parado_m := corpo.global_transform * Vector3(0.3, 0.9, -0.35)
				corpo.call("atualizar", parado_m.lerp(_mao_carinho(), _carinho_mao_k()), _cabeca_do_cao(), 0.0, dt_b)
				continue
		if i == 0:
			corpo.set("mao_e_alvo", Vector3.INF)
			corpo.set("fecha_d", -1.0)
			corpo.set("fecha_e", -1.0)
			if not _no_lobby and corpo.has_method("emote_peso") and float(corpo.call("emote_peso")) > 0.0:
				# D-354: fazendo emote na partida: a pose do emote manda no corpo
				var fr_em := -corpo.global_basis.z
				corpo.call("atualizar", corpo.global_transform * Vector3(0.22, 0.87, -0.03), corpo.global_position + fr_em * 20.0 + Vector3(0.0, 1.6, 0.0), 0.0, dt_b)
				if _andador != null:
					corpo.call("andar", _andador.vel, dt_b)
				continue
			if not _corpo_em_1p() and _pose_3p(corpo, dt_b):
				continue
		if i == 0 and _guardar_ativo() and bool(_guardando["na_mao"]):
			var gp := _guardar_ponto()
			corpo.call("atualizar", gp, gp + _guardar_dir * 0.6 + Vector3(0.0, -0.3, 0.0), 0.0, dt_b)
			if _andador != null:
				corpo.call("andar", _andador.vel, dt_b)
			continue
		if i > 0:
			# D-186: o bot anda/corre (no Campo, atrás das avoadas): o corpo vai junto
			corpo.position = base
			if corpo.has_method("andar"):
				var vb: Vector3 = modo.players[i].get("vel", Vector3.ZERO)
				corpo.call("andar", vb, dt_b)
				# D-332: segurando a linha da avoada ou guardando, como o xepeiro
				if _pose_do_xepeiro("b%d" % i, corpo, modo.players[i], dt_b):
					continue
				corpo.set("mao_e_alvo", Vector3.INF)
				corpo.set("fecha_d", -1.0)
				corpo.set("fecha_e", -1.0)
				corpo.set("sem_linha", fl == null or fl.cut)
				if vb.length() > 0.3 and (fl == null or fl.cut or fl.line == null):
					corpo.call("atualizar", corpo.global_transform * Vector3(0.3, 1.0, -0.4), base + vb.normalized() * 20.0 + Vector3(0.0, 1.6, 0.0), 0.0, dt_b)
					continue
		var posa := (perfil_aberto or _vitrine_lobby()) and not is_inf(_giro_antes_perfil)
		if i == 0:
			corpo.set("posando", posa)
			if corpo.has_method("aura_visivel"):
				corpo.call("aura_visivel", posa or not _corpo_em_1p())
		if i == 0 and posa:
			# D-281: no Perfil e no "Seu pipeiro" ele posa para a câmera, braços
			# soltos do lado do corpo. Antes o corpo continuava virando para o
			# céu (contra o giro da câmera) e a mão ia para o ponto de antes do
			# giro: o braço ficava torto, atravessado nas costas.
			var fr_p := -corpo.global_basis.z
			corpo.call("atualizar", corpo.global_transform * Vector3(0.2, 0.86, -0.02), corpo.global_position + fr_p * 20.0 + Vector3(0.0, 1.6, 0.0), 0.0, dt_b)
			continue
		if i > 0 and (fl == null or fl.cut) and _bot_erguendo(i, corpo, base, dt_b):
			continue
		if fl == null or fl.cut or fl.line == null:
			var olha := base + Vector3(0.0, 10.0, -20.0)
			if i == 0 and _andador != null and _andador.rapidez() > 0.2:
				olha = base + Vector3(_andador.vel.x, 0.0, _andador.vel.z).normalized() * 20.0 + Vector3(0.0, 1.6, 0.0)
			if i == 0 and _corpo_em_1p():
				# D-122: em primeira pessoa o corpo olha para onde a câmera olha
				# (andando de lado, as pernas andam de lado)
				var yw := deg_to_rad(_olhar_yaw)
				olha = base + Vector3(-sin(yw), 0.0, -cos(yw)) * 20.0 + Vector3(0.0, 1.6, 0.0)
			var mao_p := corpo.global_transform * Vector3(0.3, 1.0, -0.4) if i == 0 else base + Vector3(0.3, 1.0, -0.4)
			if i == 0 and _maos_livres:
				mao_p = corpo.global_transform * Vector3(0.2, 0.86, -0.02)   # D-361: braço solto do lado do corpo
			corpo.call("atualizar", mao_p, olha, 0.0, dt_b)
			if i == 0 and _corpo_em_1p():
				corpo.rotation.y = deg_to_rad(_olhar_yaw)   # sem atraso: a cabeça nunca entra na frente
			continue
		var puxando := 1.0 if fl.input.haul_speed > 0.1 or fl.input.pull > 0.05 or fl.pilot.is_pulling(modo.world.time) else 0.0
		corpo.call("atualizar", fl.hand_position, fl.kite.position, puxando, dt_b)


func _boneco(cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.22
	cap.height = 1.6
	m.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	m.material_override = mat
	add_child(m)
	return m


func _ao_abrir_laboratorio() -> void:
	get_tree().change_scene_to_file("res://scenes/lab/lab.tscn")


func _aplicar_giro() -> void:
	modo.your_spin_rate = velocidade_giro_mandando_linha
	var eu := modo.you()
	if eu != null:
		eu.kite.definition.spin_give_rate_deg = velocidade_giro_mandando_linha * (0.7 if eu.kite.definition.tail_hidden else 1.0)


func _ao_ajustar(v: float, qual: String, rotulo: Label, nome: String) -> void:
	rotulo.text = "%s: %s" % [nome, str(v)]
	_definir_ajuste(qual, v)
	_salvar_preferencias()   # D-157: fica salvo (antes voltava ao padrão)


func _ajuste(caixa: VBoxContainer, nome: String, minimo: float, maximo: float, passo: float, valor: float, qual: String) -> void:
	var rotulo := Label.new()
	rotulo.add_theme_font_size_override("font_size", 18)
	caixa.add_child(rotulo)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = passo
	s.value = valor
	s.custom_minimum_size = Vector2(380.0, 40.0)
	caixa.add_child(s)
	rotulo.text = "%s: %s" % [nome, str(valor)]
	s.value_changed.connect(_ao_ajustar.bind(qual, rotulo, nome))



# ---------------- impacto, relô, sequência e estatísticas ----------------

func _tratar_acontecimentos() -> void:
	for e in modo.take_screen_events():
		match e["type"]:
			"corte":
				if int(e["autor"]) == 0 and _tutorial != null and is_instance_valid(_tutorial):
					_tutorial.call("evento", "corte")   # D-325
				# D-285: um estalo bem no ponto onde a linha rompeu (de longe,
				# duas linhas que se cruzam na tela podem estar a metros uma da
				# outra; o estalo mostra onde elas se tocaram de verdade)
				var pc: Vector3 = e.get("pos", Vector3.INF)
				if pc.is_finite() and (int(e["autor"]) == 0 or int(e["vitima"]) == 0):
					_fatias.append([pc, Time.get_ticks_msec() / 1000.0])
					if _fatias.size() > 12:
						_fatias.pop_front()
				if MOSTRAR_PLACAR_RELO and e.has("relo_t") and (int(e["autor"]) == 0 or int(e["vitima"]) == 0):
					var cortei := int(e["autor"]) == 0
					_placar_relo = {"cortei": cortei, "t": float(e["relo_t"]),
						"sua": float(e["ren_autor"]) if cortei else float(e["ren_vitima"]),
						"dele": float(e["ren_vitima"]) if cortei else float(e["ren_autor"]),
						"texto": FreeMode.placar_relo(cortei, float(e["relo_t"]), float(e["ren_autor"]), float(e["ren_vitima"])),
						"desde": Time.get_ticks_msec() / 1000.0, "ate": Time.get_ticks_msec() / 1000.0 + PLACAR_RELO_S}
				if int(e["autor"]) == 0:
					_estouro_em(pc, e)   # D-297
					missoes.notar("corte")   # D-181
					if e.has("rara"):
						missoes.notar("corte_rara")   # D-333
					_premio(20, 15)   # D-195/D-273
					_tremor = 1.0
					# D-285: sem câmera lenta no corte (o Lucas sentia como travada)
					var seq := int(modo.players[0]["streak"])
					_mostrar_banner("CORTOU! +%d" % _multiplicador(seq))
					if _combo != null:
						_combo.call("cortou", seq)   # D-345
					_estatisticas["cortes"] = int(_estatisticas["cortes"]) + 1
					_estatisticas["melhor_sequencia"] = maxi(int(_estatisticas["melhor_sequencia"]), seq)
					_salvar_estatisticas()
				elif int(e["vitima"]) == 0:
					_tremor = 0.7
					_mostrar_banner("AVOOU! Sua linha foi cortada.")
					if _combo != null:
						_combo.call("avoou")   # D-345: o combo zera
					_estatisticas["perdidas"] = int(_estatisticas["perdidas"]) + 1
					_salvar_estatisticas()
			"chefe":
				_mostrar_banner("O DONO DO BAIRRO CHEGOU! Corte ele.")   # D-329
			"hora_lendaria":
				# D-333: as pipas que viraram raras trocam de desenho com um estouro dourado
				_mostrar_banner("HORA DA LENDÁRIA! Pipas raras no céu: corte e pegue!")
				for fv in e.get("viraram", []):
					if _vistas.has(fv) and not _tomadas.has(fv):
						(_vistas[fv] as Node).queue_free()
						_vistas.erase(fv)
						_estilo_de.erase(fv)
						_raridade_de.erase(fv)
						_garantir_efeitos().estouro((fv as Flyer).kite.position, Color(1.0, 0.82, 0.25), false)
			"hora_fim":
				pass
			"clima":
				# D-334: o tempo mudou (o vento na física já está mudando devagar)
				var cl := String(e["clima"])
				_mostrar_banner(String(FreeMode.CLIMAS[cl]["nome"]) + "!")
				_tempestade_ligar(cl == "garoa")   # D-352: a chuva vem com o céu fechando
			"clima_fim":
				_tempestade_ligar(false)
			"turma_brava":
				_mostrar_banner("O %s FICOU BRAVO! Eles vêm atrás de você." % String(modo.turmas[int(e["turma"])]["nome"]).to_upper())
			"turma_toda":
				missoes.notar("turma_toda")   # D-334
				_premio(150, 300)
				_mostrar_banner("CORTOU A TURMA INTEIRA: %s! +300 Kcoins" % String(modo.turmas[int(e["turma"])]["nome"]).to_upper())
			"chefe_cortado":
				if int(e.get("autor", -1)) == 0:
					missoes.notar("corte_chefe")   # D-329
					_premio(100, 200)
					_mostrar_banner("VOCÊ DERRUBOU O DONO DO BAIRRO! +200 Kcoins")
			"rara":
				# D-329: pegou a pipa rara: Kcoins e, se não tinha, ela é sua
				missoes.notar("pegar_rara")
				var est := int(e["estilo"])
				if Economia.raridade(est) >= Economia.Raridade.ULTIMATE:
					missoes.notar("pegar_ultimate")   # D-333
				if Economia.raridade(est) == Economia.Raridade.ULTRA_LENDARIA:
					missoes.notar("pegar_ultra")   # D-333
				var nova := economia != null and not economia.tem_pipa(est)
				if nova:
					economia.pipas[est] = true
					economia.salvar()
				# D-332: o prêmio cresce com a raridade
				var r_n := Economia.raridade(est)
				var kc_r := 150 if r_n <= Economia.Raridade.LENDARIA else (300 if r_n == Economia.Raridade.ULTIMATE else 600)
				_premio(60 + 30 * maxi(0, r_n - Economia.Raridade.LENDARIA), kc_r)
				var tit := "PIPA %s!" % Economia.nome_raridade(est).to_upper()
				var extra := ""
				if economia != null and r_n == Economia.Raridade.ULTRA_LENDARIA:
					extra = economia.ganhar_extra_ultra()   # D-333: + rabiola, linha ou carretilha Ultra
				_mostrar_banner("%s A %s agora é sua (está na Mochila)." % [tit, String(Estilos.ESTILOS[est]["nome"])] if nova else "%s +%d Kcoins" % [tit, kc_r])
				if extra != "":
					_avisar("Veio junto %s Ultra Lendária! Está na Mochila." % extra)
			"ponto_time":
				_ponto_t = Time.get_ticks_msec() / 1000.0   # D-301: o placar pisca
				_ponto_time = int(e["time"])
			"campeonato_fim":
				_fim_do_campeonato(int(e["vencedor"]), e["placar"])
			"fatia":
				if int(e.get("autor", -1)) == 0:
					missoes.notar("fatia")   # D-181
					_premio(10, 6)   # D-195/D-273
				# D-162: estalo onde a linha foi fatiada (as pontas se separam)
				_fatias.append([e["pos"], Time.get_ticks_msec() / 1000.0])
				if _fatias.size() > 12:
					_fatias.pop_front()
			"linha_ganha":
				# D-283: a linha que veio com a pipa pega vai para a mochila
				# (soma com a mesma linha que você já tem)
				var tipo := int(e["tipo"])
				var jd := int(e["jd"])
				if economia != null and tipo >= 0 and tipo < Estilos.LINHAS.size() and jd > 0:
					economia.linhas[tipo] = true
					economia.estoque[tipo] = int(economia.estoque.get(tipo, 0)) + jd
					economia.salvar()
					var nome_l := String(Estilos.LINHAS[tipo].get("vitrine", Estilos.LINHAS[tipo]["nome"]))
					_avisar("+%s jardas de %s na mochila (agora %s jd)" % [Economia.kc(jd), nome_l, Economia.kc(economia.jardas_da_linha(tipo))])
					_estatisticas["linha_ganha_jd"] = int(_estatisticas.get("linha_ganha_jd", 0)) + jd
			"aparada":
				if int(e["quem"]) == 0 and _tutorial != null and is_instance_valid(_tutorial):
					_tutorial.call("evento", "aparada")   # D-325
				if int(e["quem"]) == 0:
					missoes.notar("pegar" if bool(e.get("xepa", false)) else "aparar")   # D-181
					_premio(10 if bool(e.get("xepa", false)) else 15, 10 if bool(e.get("xepa", false)) else 12)   # D-195/D-273
					# D-133: pegar avoada na mão (xepa) não é aparar
					if not bool(e.get("xepa", false)) and modo.you() != null and not modo.you().cut:
						_garantir_efeitos().estouro(modo.you().kite.position, Color(1.0, 0.82, 0.25), false)   # D-297
					_mostrar_banner("PEGOU A AVOADA! Foi para o estoque." if bool(e.get("xepa", false)) else "APAROU! A pipa foi para o estoque.")
					_estatisticas["aparadas"] = int(_estatisticas["aparadas"]) + 1
					_salvar_estatisticas()


## D-297: os efeitos de enfeite (estouro do corte, rastro da sua pipa).
func _garantir_efeitos() -> Node3D:
	if _efeitos == null or not is_instance_valid(_efeitos):
		_efeitos = Efeitos.new()
		_efeitos.name = "Efeitos"
		add_child(_efeitos)
	return _efeitos


## A cor do seu efeito (a do sobretudo); laranja com a jaqueta.
func _cor_do_meu_efeito() -> Color:
	if not _corpos.is_empty() and is_instance_valid(_corpos[0]):
		var an: Variant = (_corpos[0] as Node).get("_anime")
		if an is Dictionary:
			var ef := String((an as Dictionary).get("efeito", ""))
			if ef != "":
				return Anime.COR_EFEITO.get(ef, Visual.LARANJA)
	return Visual.LARANJA


func _estouro_em(pc: Vector3, e: Dictionary) -> void:
	var onde := pc
	var v := int(e.get("vitima", -1))
	if v >= 0 and v < modo.players.size():
		var fl: Flyer = modo.players[v].get("flyer")
		if fl != null and fl.kite != null and fl.kite.position.is_finite():
			onde = fl.kite.position   # na pipa cortada (é ela que se desfaz)
	if not onde.is_finite():
		return
	_garantir_efeitos().estouro(onde, _cor_do_meu_efeito())


func _efeitos_por_quadro(eu: Flyer, delta: float) -> void:
	if _no_lobby and (_efeitos == null or not is_instance_valid(_efeitos)):
		return
	var fx := _garantir_efeitos()
	fx.set("cor_rastro", _cor_do_meu_efeito())
	var pipa := Vector3.INF
	# D-299: o Lucas pediu para tirar o rastro de luz da pipa (RASTRO_PIPA)
	if RASTRO_PIPA and eu != null and not eu.cut and not modo.you_on_hand and not _no_lobby:
		pipa = eu.kite.position
	fx.call("atualizar", pipa, _camera.global_position, delta)
	_brilho_das_raras()
	_escudos()   # D-347
	_detalhe_dos_bonecos(delta)   # D-350
	_chuva_segue_camera()
	_chat_passo()   # D-337


## D-334: a Liga da Semana fechou: paga o prêmio (uma vez) e avisa.
var liga_aviso := ""


func _pagar_liga() -> void:
	if economia == null or missoes == null or missoes.liga_resultado.is_empty() or bool(missoes.liga_resultado.get("pago", true)):
		return
	var r: Dictionary = missoes.liga_resultado
	var kc := int(r["kc"])
	var extra := ""
	if int(r["pos"]) == 1:
		missoes.notar("liga_campeao")
		var falta: Array = []
		for k in Economia.pipas_da_raridade(Economia.Raridade.ULTIMATE):
			if not economia.tem_pipa(int(k)):
				falta.append(int(k))
		if falta.is_empty():
			kc += 2000
		else:
			var est: int = falta[0]
			economia.pipas[est] = true
			extra = " e a pipa ULTIMATE %s" % String(Estilos.ESTILOS[est]["nome"])
	economia.ganhar(kc)
	r["pago"] = true
	economia.missoes = missoes.para_salvar()
	economia.salvar()
	liga_aviso = "LIGA DA SEMANA: você ficou em %dº! +%s Kcoins%s" % [int(r["pos"]), Economia.kc(kc), extra]
	_avisar(liga_aviso)


## D-337: o CHAT da zoeira. Embaixo dos botões do alto, à direita: as últimas
## 4 falas (nome na cor da turma ou do pipeiro), somem depois de 8 s. O botão
## do balão abre as frases prontas (CORTOU, AVOOU, PROVOCAR): tocou, mandou.
const CHAT_DURA := 8.0
const CHAT_MAX := 4
const CHAT_ESPERA := 2.5   ## s entre duas frases suas
var _chat_feed: VBoxContainer
var _chat_painel: PanelContainer
var _chat_linhas: Array = []   ## [Control, t]
var _chat_ultima := -99.0


func _criar_chat(raiz: Control) -> void:
	_chat_feed = VBoxContainer.new()
	_chat_feed.name = "ChatFeed"
	_chat_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_chat_feed.offset_left = -470.0
	_chat_feed.offset_right = -20.0
	_chat_feed.offset_top = 84.0
	_chat_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_chat_feed.add_theme_constant_override("separation", 5)
	_chat_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_chat_feed)
	_chat_painel = PanelContainer.new()
	_chat_painel.name = "ChatPainel"
	_chat_painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_chat_painel.offset_left = -560.0
	_chat_painel.offset_right = -20.0
	_chat_painel.offset_top = 84.0
	_chat_painel.offset_bottom = 84.0 + 380.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.92)
	sb.set_corner_radius_all(18)
	sb.border_color = Color(1.0, 0.78, 0.25, 0.7)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	sb.anti_aliasing = true
	_chat_painel.add_theme_stylebox_override("panel", sb)
	_chat_painel.visible = false
	_chat_painel.add_to_group("botao_livre")
	raiz.add_child(_chat_painel)
	var rol := ScrollContainer.new()
	RolarArrastando.ligar(rol)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_chat_painel.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	rol.add_child(v)
	for grupo in [["QUANDO VOCÊ CORTA", FreeMode.Zoeira.CORTOU, Color(1.0, 0.78, 0.25)], ["QUANDO VOCÊ AVOA", FreeMode.Zoeira.AVOOU, Color(0.45, 0.85, 1.0)], ["PROVOCAR", FreeMode.Zoeira.PROVOCA, Color(1.0, 0.45, 0.4)]]:
		var t := Label.new()
		t.text = String(grupo[0])
		t.add_theme_font_override("font", Visual.fonte(800))
		t.add_theme_font_size_override("font_size", 15)
		t.add_theme_color_override("font_color", grupo[2])
		v.add_child(t)
		for frase in grupo[1]:
			var b := Button.new()
			b.text = String(frase)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 40)
			b.add_theme_font_override("font", Visual.fonte(600))
			b.add_theme_font_size_override("font_size", 16)
			for st in ["normal", "hover", "pressed", "focus"]:
				var sbb := StyleBoxFlat.new()
				sbb.bg_color = Color(1, 1, 1, 0.06 if st == "normal" else 0.14)
				sbb.set_corner_radius_all(12)
				sbb.border_color = Color(grupo[2], 0.5)
				sbb.border_width_left = 3
				sbb.content_margin_left = 12
				sbb.content_margin_right = 8
				b.add_theme_stylebox_override(st, sbb)
			b.pressed.connect(_chat_enviar.bind(String(frase)))
			v.add_child(b)


func _abrir_chat() -> void:
	if _chat_painel != null:
		_chat_painel.visible = not _chat_painel.visible
		if _chat_feed != null:
			_chat_feed.visible = not _chat_painel.visible


func _chat_enviar(frase: String) -> void:
	if _rolou:
		return   # o dedo estava rolando a lista
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - _chat_ultima < CHAT_ESPERA or modo == null:
		return
	_chat_ultima = agora
	modo.voce_fala(frase)
	_chat_painel.visible = false
	_chat_feed.visible = true


func _chat_mostrar(quem: int, texto: String) -> void:
	if _chat_feed == null or modo == null:
		return
	var nome := "Você" if quem == 0 else String(modo.players[quem]["name"]) if quem < modo.players.size() else "?"
	var cor: Color = Color(1.0, 0.6, 0.15) if quem == 0 else CORES[quem % CORES.size()]
	if quem > 0 and not modo.turmas.is_empty() and modo.turma_de(quem) >= 0:
		cor = modo.turmas[modo.turma_de(quem)]["cor"]
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.72)
	sb.set_corner_radius_all(12)
	sb.border_color = Color(cor, 0.9)
	sb.border_width_left = 3
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	pc.add_theme_stylebox_override("panel", sb)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.custom_minimum_size = Vector2(420, 0)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.add_theme_font_override("normal_font", Visual.fonte(600))
	rt.add_theme_font_override("bold_font", Visual.fonte(800))
	rt.add_theme_font_size_override("normal_font_size", 16)
	rt.add_theme_font_size_override("bold_font_size", 16)
	rt.text = "[b][color=#%s]%s:[/color][/b] %s" % [cor.to_html(false), nome.replace("[", ""), texto.replace("[", "")]
	pc.add_child(rt)
	_chat_feed.add_child(pc)
	_chat_linhas.append([pc, Time.get_ticks_msec() / 1000.0])
	while _chat_linhas.size() > CHAT_MAX:
		(_chat_linhas[0][0] as Node).queue_free()
		_chat_linhas.remove_at(0)


func _chat_passo() -> void:
	if _chat_feed == null:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var k := 0
	while k < _chat_linhas.size():
		var it: Array = _chat_linhas[k]
		var idade := agora - float(it[1])
		if idade > CHAT_DURA:
			(it[0] as Node).queue_free()
			_chat_linhas.remove_at(k)
			continue
		(it[0] as Control).modulate.a = clampf((CHAT_DURA - idade) / 1.0, 0.0, 1.0)
		k += 1
	if _no_lobby and _chat_painel != null:
		_chat_painel.visible = false


## D-334: a GAROA: chuva fina em volta da câmera (só enfeite; leve no
## iPhone: partículas na CPU, um risquinho sem luz).
var _chuva: CPUParticles3D


func _chuva_ligar(ligar: bool) -> void:
	if ligar and (_chuva == null or not is_instance_valid(_chuva)):
		_chuva = CPUParticles3D.new()
		_chuva.name = "Chuva"
		_chuva.amount = 320
		_chuva.lifetime = 1.1
		_chuva.local_coords = false
		_chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_chuva.emission_box_extents = Vector3(11.0, 1.0, 11.0)
		_chuva.direction = Vector3.DOWN
		_chuva.spread = 4.0
		_chuva.initial_velocity_min = 14.0
		_chuva.initial_velocity_max = 17.0
		_chuva.gravity = Vector3(0, -4.0, 0)
		var q := QuadMesh.new()
		q.size = Vector2(0.02, 0.6)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.88, 0.92, 1.0, 0.5)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.disable_receive_shadows = true
		q.material = m
		_chuva.mesh = q
		_chuva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_chuva)
	if _chuva != null and is_instance_valid(_chuva):
		_chuva.emitting = ligar
		if not ligar:
			_chuva.queue_free()
			_chuva = null


## D-355: a linha da avoada amarrada entra na carretilha conforme é
## enrolada. No nó: o pedaço solto além da mão (que já fica no carretel) e a
## cor dela. Depois, cada metro dela que entra na carretilha (a linha no ar
## diminuindo) soma. Se cortarem antes, o que não tinha sido enrolado se
## perde (não era seu). Guarda em degraus de 10 jardas (não grava a cada metro).
var _credito_av := {}
const CREDITO_DEGRAU_JD := 10.0


func _comecar_credito_avoada() -> void:
	var nd: Dictionary = modo.no_da_linha
	var av: Flyer = nd.get("av")
	if economia == null or av == null or av.line == null:
		return
	var l_no := av.line.rest_total()
	var inteira := float(nd.get("inteira", l_no))
	_credito_av = {"av": av, "tipo": int(nd.get("tipo", -1)), "l_no": l_no, "l_min": l_no,
		"resto": maxf(inteira - l_no, 0.0), "feito": 0.0, "jd_total": 0}
	_creditar_avoada(true)


## Metros da linha da avoada no ar que ainda não entraram na sua conta.
func _avoada_pendente_m(eu: Flyer) -> float:
	if _credito_av.is_empty() or eu == null or _credito_av.get("av") != eu:
		return 0.0
	return float(_credito_av["l_min"])


func _creditar_avoada(forcar := false) -> void:
	if _credito_av.is_empty() or economia == null:
		return
	var av: Flyer = _credito_av["av"]
	var acabou := false
	if not is_instance_valid(av) or av.cut:
		_credito_av = {}   # cortaram: o resto foi embora com a pipa
		return
	if not modo.world.flyers.has(av) or av.line == null or modo.you_on_hand:
		_credito_av["l_min"] = 0.0   # chegou na mão: enrolou tudo
		acabou = true
	else:
		_credito_av["l_min"] = minf(float(_credito_av["l_min"]), av.line.rest_total())
	var alvo := float(_credito_av["resto"]) + float(_credito_av["l_no"]) - float(_credito_av["l_min"])
	var falta_jd := (alvo - float(_credito_av["feito"])) / Economia.M_POR_JARDA
	if falta_jd >= CREDITO_DEGRAU_JD or (falta_jd >= 1.0 and (acabou or forcar)):
		var jd := floorf(falta_jd)
		economia.ganhar_linha_da_avoada(jd, int(_credito_av["tipo"]))
		_credito_av["feito"] = float(_credito_av["feito"]) + jd * Economia.M_POR_JARDA
		_credito_av["jd_total"] = int(_credito_av["jd_total"]) + int(jd)
	if acabou:
		var total := int(_credito_av["jd_total"])
		_credito_av = {}
		if total > 0:
			_avisar("+%d jardas da avoada na carretilha (%d no total)." % [total, roundi(economia.carretel_jd)])


## D-354: EMOTES. A roda (game/ui/roda_emotes.gd) abre tocando no pipeiro no
## lobby ou no botão de emote na partida. Na partida, com a pipa no alto não
## dá (a mão está na linha); com ela na mão, a pipa some da mão durante o
## emote e a câmera vai para trás do pipeiro (para você se ver) e volta no
## fim. Andar, pular, colocar no alto ou guardar cancela na hora (a pose
## volta misturando em 0,25 s).
const RodaEmotes := preload("res://game/ui/roda_emotes.gd")
var _roda: Control
var _emote_cam_antes := -1      ## -1: a câmera não foi mexida; 0/1: era 1ª pessoa?
var _pipa_escondida_emote := false
var ultimo_emote := ""          ## (testes)


func _criar_roda_emotes() -> void:
	var camada := CanvasLayer.new()
	camada.name = "CamadaEmotes"
	camada.layer = 60
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	_roda = RodaEmotes.new()
	camada.add_child(_roda)
	_roda.add_to_group("botao_livre")
	_roda.escolheu.connect(_tocar_meu_emote)


func _abrir_emotes() -> void:
	if _roda == null or _corpos.is_empty():
		return
	if not _no_lobby and _pipa_voando():
		_avisar("Recolha a pipa para fazer emote: a mão está na linha.")
		return
	if not _no_lobby and (_lanc_fase != 0 or _guardar_ativo()):
		return
	_roda.call("abrir")


func _tocar_meu_emote(id: String) -> void:
	if _corpos.is_empty():
		return
	var c: Node3D = _corpos[0]
	if not c.has_method("tocar_emote"):
		return
	if not _no_lobby and _emote_cam_antes < 0:
		_emote_cam_antes = 1 if _primeira_pessoa else 0
		_primeira_pessoa = false
	ultimo_emote = id
	c.call("tocar_emote", id)


func _emotes_por_quadro() -> void:
	if _corpos.is_empty():
		return
	var c: Node3D = _corpos[0]
	if not c.has_method("emote_ativo"):
		return
	var ativo := bool(c.call("emote_ativo"))
	if ativo:
		var cancela := false
		if _no_lobby:
			cancela = not _vitrine_lobby()
		else:
			cancela = (_andador != null and _andador.rapidez() > 0.25) or _lanc_fase != 0 or _pipa_voando() \
				or _guardar_ativo() or (_andador != null and not _andador.no_chao)
		if cancela:
			c.call("parar_emote")
	var peso := float(c.call("emote_peso"))
	var esconder := peso > 0.01 and not _no_lobby
	if esconder and is_instance_valid(_pipa_mao) and _pipa_mao.visible:
		_pipa_mao.visible = false
		_pipa_escondida_emote = true
	elif not esconder and _pipa_escondida_emote:
		_pipa_escondida_emote = false
		if is_instance_valid(_pipa_mao) and modo.you_on_hand:
			_pipa_mao.visible = true
	if _emote_cam_antes >= 0 and not bool(c.call("emote_ativo")) and peso <= 0.0:
		_primeira_pessoa = _emote_cam_antes == 1
		_emote_cam_antes = -1


## D-354: a rabiola amarrada na ponta de baixo do DESENHO da pipa. A pipa é
## desenhada 30% maior que a da física (D-176, crescendo em volta do
## cabresto), mas a rabiola prende na ponta de baixo da física: no desenho
## ela saía ~14 cm acima da ponta (o Lucas: "parece amarrada no meio da
## pipa"). Só o desenho: o começo da rabiola vai para a ponta desenhada e o
## deslocamento some ao longo do primeiro 1,5 m; a física não muda.
const RABIOLA_EMENDA := 1.5


static func rabiola_no_desenho(kite: KiteBody, pts: PackedVector3Array, escala: float) -> PackedVector3Array:
	if pts.is_empty() or absf(escala - 1.0) < 0.001:
		return pts
	var def := kite.definition
	var tow := def.tow_point
	var d := kite.world_point(tow + (def.tail_attach - tow) * escala) - kite.world_point(def.tail_attach)
	var out := pts.duplicate()
	var andou := 0.0
	for i in out.size():
		if i > 0:
			andou += pts[i].distance_to(pts[i - 1])
		var f := 1.0 - smoothstep(0.0, RABIOLA_EMENDA, andou)
		if f <= 0.0:
			break
		out[i] = pts[i] + d * f
	return out


## D-352: a tempestade (céu fechando, relâmpagos, trovões, arco-íris depois).
var _tempestade: Tempestade


func _tempestade_ligar(sim: bool) -> void:
	if sim and (_tempestade == null or not is_instance_valid(_tempestade)):
		_tempestade = Tempestade.new()
		_tempestade.name = "Tempestade"
		add_child(_tempestade)
	if _tempestade == null or not is_instance_valid(_tempestade):
		return
	var we := find_children("*", "WorldEnvironment", true, false)
	_tempestade.we = we[0] if not we.is_empty() else null
	_tempestade.sol = _sol()
	_tempestade.sons = _sons
	_tempestade.camera = _camera
	_tempestade.ligar(sim)


func _chuva_segue_camera() -> void:
	if _tempestade != null and is_instance_valid(_tempestade):
		if _no_lobby or modo == null or modo.clima != "garoa":
			_tempestade.ligar(false)
		var quer := _tempestade.chovendo()
		if quer != (_chuva != null and is_instance_valid(_chuva)):
			_chuva_ligar(quer)
	if _chuva != null and (_no_lobby or modo == null or modo.clima != "garoa"):
		_chuva_ligar(false)
	if _chuva != null and is_instance_valid(_chuva) and _camera != null:
		_chuva.global_position = _camera.global_position + Vector3(0.0, 9.0, 0.0)


## D-334: o desenho da sua pipa: a que você montou (se está em uso e o
## formato é o equipado) ou a do catálogo.
func _estilo_meu() -> Dictionary:
	if economia != null and modo != null:
		var c := economia.estilo_em_uso(modo.you_style)
		if not c.is_empty():
			return c
	return Estilos.ESTILOS[clampi(modo.you_style if modo != null else 0, 0, Estilos.ESTILOS.size() - 1)]


func _chave_estilo_meu() -> int:
	return modo.you_style * 100 + (economia.criacao + 1 if economia != null and not economia.estilo_em_uso(modo.you_style).is_empty() else 0)


## O índice no catálogo (a montada: o do formato).
static func _indice_do_estilo(e: Dictionary) -> int:
	if e.has("base_i"):
		return int(e["base_i"])
	return Estilos.ESTILOS.find(e)


## D-334: MONTE SUA PIPA (abre por cima de tudo).
var _oficina: Control


func abrir_oficina() -> void:
	if _oficina == null or not is_instance_valid(_oficina):
		var cl := CanvasLayer.new()
		cl.name = "CamadaOficina"
		cl.layer = 60
		add_child(cl)
		_oficina = Oficina.new(self)
		cl.add_child(_oficina)
	_oficina.call("abrir")


## D-337: FEIRA DE TROCA (abre por cima de tudo, da loja).
var _feira: Control


func abrir_feira() -> void:
	if _feira == null or not is_instance_valid(_feira):
		var cl := CanvasLayer.new()
		cl.name = "CamadaFeira"
		cl.layer = 60
		add_child(cl)
		_feira = Feira.new(self)
		cl.add_child(_feira)
		_feira.visibility_changed.connect(func() -> void:
			# fechou a feira: a loja e a mochila mostram as pipas de agora
			if not _feira.visible:
				for vt in [get("_vitrine_loja"), get("_vitrine_mochila")]:
					if vt != null and is_instance_valid(vt) and (vt as Object).has_method("recarregar"):
						(vt as Object).call("recarregar"))
	_feira.call("abrir")


## A oficina usou uma pipa montada: o formato vira a sua pipa.
func usar_criacao(k: int) -> void:
	if economia == null or k < 0 or k >= economia.criacoes.size():
		return
	economia.criacao = k
	modo.you_style = int(economia.criacoes[k]["base"])
	economia.salvar()
	_salvar_preferencias()
	_avisar("Pipa %s escolhida: vale para a próxima que você colocar no alto." % String(economia.criacoes[k]["nome"]))


## D-333: o brilho das pipas Lendária, Ultimate e Ultra Lendária no céu.
var _brilho: Node3D
var _raridade_de := {}   ## Flyer -> raridade do desenho (calculada uma vez)


func _brilho_das_raras() -> void:
	if _no_lobby or modo == null:
		if _brilho != null and is_instance_valid(_brilho):
			_brilho.call("atualizar", [], Vector3.INF)
		return
	if _brilho == null or not is_instance_valid(_brilho):
		_brilho = BrilhoRaro.new()
		_brilho.name = "BrilhoRaro"
		add_child(_brilho)
	var lista: Array = []
	for fl in _vistas:
		if _tomadas.has(fl) or not _raridade_de.has(fl):
			continue
		var r := int(_raridade_de[fl])
		if r >= Economia.Raridade.LENDARIA and not (fl == modo.you() and modo.you_on_hand):
			lista.append([fl, (fl as Flyer).kite.position, r, modo.world.wind.direction])
	_brilho.call("atualizar", lista, _camera.global_position)


## D-350: de longe, os bonecos sem contorno e (mais longe) sem sombra.
var _detalhe_t := 0.0


func _detalhe_dos_bonecos(delta: float) -> void:
	_detalhe_t -= delta
	if _detalhe_t > 0.0 or _camera == null:
		return
	_detalhe_t = 0.3
	var olho := _camera.global_position
	for p in Pessoa.todas:
		var no := p as Node3D
		if no != null and is_instance_valid(no) and no.is_inside_tree():
			no.call("detalhe_por_distancia", olho.distance_to(no.global_position))


## D-347: o anel das pipas protegidas (acabaram de subir) e o aviso da sua.
var _escudo: Node3D
var _escudo_txt: Label


func _escudos() -> void:
	if _escudo == null or not is_instance_valid(_escudo):
		_escudo = EscudoSubida.new()
		_escudo.name = "EscudoSubida"
		add_child(_escudo)
	if _no_lobby or modo == null:
		_escudo.call("atualizar", [], Vector3.INF)
		if _escudo_txt != null:
			_escudo_txt.visible = false
		return
	_escudo.call("atualizar", modo.world.flyers, _camera.global_position)
	if _escudo_txt == null and _banner != null:
		_escudo_txt = _rotulo(_banner.get_parent() as Control, 26, Color(0.6, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
		_escudo_txt.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_escudo_txt.offset_left = -260.0
		_escudo_txt.offset_right = 260.0
		_escudo_txt.offset_top = 252.0
		_escudo_txt.offset_bottom = 292.0
		_escudo_txt.add_theme_constant_override("outline_size", 8)
	if _escudo_txt != null:
		var eu := modo.you()
		var prot := eu.protecao if eu != null and not eu.cut and not modo.you_on_hand else 0.0
		_escudo_txt.visible = prot > 0.0
		if prot > 0.0:
			_escudo_txt.text = "PROTEGIDA %d" % int(ceilf(prot))


## Sequência de cortes sem perder a pipa: 2 seguidos valem 2, 3 ou mais valem 3, 5 ou mais valem 5.
func _multiplicador(seq: int) -> int:
	if seq >= 5:
		return 5
	if seq >= 3:
		return 3
	if seq >= 2:
		return 2
	return 1


func _camera_lenta(segundos: float) -> void:
	Engine.time_scale = 0.3
	_lenta_ate = Time.get_ticks_msec() / 1000.0 + segundos


func _mostrar_banner(texto: String) -> void:
	_banner.text = texto
	_banner_ini = Time.get_ticks_msec() / 1000.0
	_banner_ate = _banner_ini + 1.7


func _carregar_estatisticas() -> void:
	if not FileAccess.file_exists(ARQUIVO_ESTATISTICAS):
		return
	var f := FileAccess.open(ARQUIVO_ESTATISTICAS, FileAccess.READ)
	if f == null:
		return
	var dados = JSON.parse_string(f.get_as_text())
	if dados is Dictionary:
		for k in _estatisticas:
			if (dados as Dictionary).has(k):
				_estatisticas[k] = int(dados[k])


func _salvar_estatisticas() -> void:
	# D-285: na partida, junta com as outras gravações (sem tranco no corte)
	if economia != null and economia.adiar:
		_estat_sujas = true
		return
	_salvar_estatisticas_agora()


func _salvar_estatisticas_agora() -> void:
	_estat_sujas = false
	var f := FileAccess.open(ARQUIVO_ESTATISTICAS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_estatisticas))


var _estat_sujas := false
var _gravar_t := 0.0
const GRAVAR_CADA_S := 4.0   ## D-285: de quanto em quanto tempo grava o que juntou


## D-285: grava o que juntou (Kcoins, XP, estatísticas). Chamado a cada
## GRAVAR_CADA_S na partida, e já ao pausar, voltar ao lobby ou sair do app.
func _gravar_pendentes() -> void:
	if economia != null and economia.sujo:
		economia.salvar_agora()
	if _estat_sujas:
		_salvar_estatisticas_agora()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_gravar_pendentes()


## D-172: a barra do relô (verde/vermelho) saiu; o vento é desenhado no HUD.
func _desenhar_relo_e_vento(_c: Control, _tela: Vector2) -> void:
	pass   # D-172: sem a barra verde/vermelha do relô (pedido do Lucas)


# ---------------- interface nova (D-094) ----------------

## Pílulas e mensagens desenhadas: placar compacto, vento, linha e altura,
## aviso, dica e as mensagens de combate (LARGADA!, CORTE!…).
const MISSAO_HUD_S := 6.0   ## D-284: s que a missão do dia fica na tela quando aparece
var _missao_vista := ""
var _missao_ate := 0.0


## D-281: o placar do relô (como o do Manda Busca): quem cortou, em quanto
## tempo e a linha renovada de cada um, com a barra de cada linha e o porquê.
const PLACAR_RELO_S := 5.0
var _placar_relo := {}
## D-290: o Lucas não quer o cartão "Você cortou… em X s" depois do corte
const MOSTRAR_PLACAR_RELO := false


func _desenhar_placar_relo(c: Control, tela: Vector2) -> void:
	if _placar_relo.is_empty():
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var falta := float(_placar_relo["ate"]) - agora
	if falta <= 0.0:
		_placar_relo = {}
		return
	var alfa := clampf(falta / 0.4, 0.0, 1.0) * clampf((agora - float(_placar_relo.get("desde", agora - 1.0))) / 0.2, 0.0, 1.0)
	var cortei := bool(_placar_relo["cortei"])
	var w := 430.0
	var r := Rect2(Vector2((tela.x - w) * 0.5, 198.0), Vector2(w, 118.0))   # abaixo do medidor da carretilha
	Visual.cartao(c, r, Color(0.031, 0.125, 0.133, 0.9 * alfa), 16)
	var cor_t := Color(1.0, 0.45, 0.18, alfa) if cortei else Color(1.0, 0.36, 0.36, alfa)
	var titulo := ("VOCÊ CORTOU" if cortei else "VOCÊ FOI CORTADO") + " · " + String.num(float(_placar_relo["t"]), 1).replace(".", ",") + " s"
	Visual.rotulo(c, r.position + Vector2(18.0, 34.0), titulo, 24, cor_t)
	Visual.texto_c(c, r.position + Vector2(18.0, 54.0), "LINHA RENOVADA NO CRUZAMENTO", 13, Color(0.75, 0.9, 0.9, alfa), 600)
	var topo := maxf(8.0, maxf(float(_placar_relo["sua"]), float(_placar_relo["dele"])))
	var barras := [["SUA", float(_placar_relo["sua"]), Color(0.24, 0.84, 0.78, alfa)], ["DELE", float(_placar_relo["dele"]), Color(1.0, 0.45, 0.18, alfa)]]
	for k in 2:
		var b: Array = barras[k]
		var y := r.position.y + 64.0 + k * 20.0
		Visual.texto_c(c, Vector2(r.position.x + 18.0, y + 13.0), String(b[0]), 14, Color(1, 1, 1, alfa), 700)
		var fundo := Rect2(Vector2(r.position.x + 70.0, y + 3.0), Vector2(w - 170.0, 11.0))
		c.draw_rect(fundo, Color(1, 1, 1, 0.12 * alfa))
		c.draw_rect(Rect2(fundo.position, Vector2(fundo.size.x * clampf(float(b[1]) / topo, 0.02, 1.0), fundo.size.y)), b[2])
		Visual.texto_c(c, Vector2(fundo.end.x + 10.0, y + 13.0), String.num(float(b[1]), 1).replace(".", ",") + " m/s", 14, Color(1, 1, 1, alfa), 600)
	var txt := String(_placar_relo["texto"])
	var por := txt.substr(txt.rfind("·") + 1).strip_edges()
	Visual.texto_c(c, r.position + Vector2(18.0, 112.0), por, 14, Color(1.0, 0.84, 0.3, alfa), 600)


var _vento_hud := Vector2(0.0, 1.0)   ## D-341: direção do vento geral (x, z), alisada


func _desenhar_hud(c: Control, tela: Vector2) -> void:
	var m := 20.0
	var eu := modo.you()
	var agora := Time.get_ticks_msec() / 1000.0
	# D-244: cartão do jogador (nível num círculo amarelo, título, XP e a
	# barra), como nos jogos de pipa de celular; ao lado, cortes e sequência
	var nv := Economia.nivel_de(economia.xp)
	var xp_n := Economia.xp_no_nivel(economia.xp)
	var xp_t := Economia.xp_do_nivel(nv)
	var titulo := Economia.titulo(nv).to_upper()
	var xp_txt := "%d / %d XP" % [xp_n, xp_t]
	var w_cartao := maxf(Visual.largura_rotulo(titulo, 25) + Visual.largura_c(xp_txt, 17, 500) + 40.0, 250.0)
	var rj := Rect2(Vector2(m, 14.0), Vector2(70.0 + w_cartao, 62.0))
	Visual.painel(c, rj)   # D-296: no jeito da tela inicial
	var cc := rj.position + Vector2(33.0, 31.0)
	# D-296: o anel laranja do XP em volta do nível (como no lobby)
	var f_xp := clampf(float(xp_n) / maxf(float(xp_t), 1.0), 0.0, 1.0)
	c.draw_arc(cc, 22.0, 0.0, TAU, 48, Color(1, 1, 1, 0.14), 4.0, true)
	c.draw_arc(cc, 22.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(f_xp, 0.02), 48, Visual.LARANJA, 4.0, true)
	c.draw_circle(cc, 17.0, Visual.AMARELO_HUD)
	var nv_txt := str(nv)
	Visual.rotulo(c, cc + Vector2(-Visual.largura_rotulo(nv_txt, 22) * 0.5, 10.0), nv_txt, 22, Color(0.12, 0.09, 0.03))
	Visual.rotulo(c, rj.position + Vector2(66.0, 32.0), titulo, 25, Visual.BRANCO)
	Visual.texto_c(c, rj.position + Vector2(66.0, 52.0), xp_txt, 16, Visual.LARANJA, 600)
	# cortes | sequência (tocar abre o placar completo)
	# D-284: tela limpa: cortes e sequência saíram do alto (estão na Pausa);
	# tocar no cartão do nível abre o placar
	var r := Rect2(Vector2(rj.end.x, 14.0), Vector2(0.0, 46.0))
	_botao_placar.position = rj.position
	_botao_placar.size = rj.size

	# D-273: os Kcoins do lado (a moeda e o saldo)
	var kc_txt := Economia.kc(economia.kcoins)
	var rk := Rect2(Vector2(r.end.x + 10.0, 14.0), Vector2(66.0 + Visual.largura_rotulo(kc_txt, 26), 46.0))
	Visual.painel(c, rk, Visual.AMARELO_HUD)
	var tex_k := Vitrine.kcoin()
	if tex_k != null:
		c.draw_texture_rect(tex_k, Rect2(rk.position + Vector2(8.0, 7.0), Vector2(32.0, 32.0)), false)
	Visual.rotulo(c, rk.position + Vector2(46.0, 35.0), kc_txt, 26, Visual.AMARELO_HUD)
	# vento: cartão embaixo do jogador, com a direção vista da câmera num círculo
	var ref := eu.kite.position if eu != null else _camera.global_position + Vector3(0.0, 15.0, 0.0)
	var vento := modo.world.wind.sample(ref, modo.world.time)
	# D-341: a seta mostra para onde o vento vai em volta de você, como no
	# minimapa: só o giro da câmera para os lados conta (olhar para baixo ou
	# para cima não vira a seta) e a direção é a do vento geral, lá no alto e
	# alisada (as rajadas e o redemoinho das casas faziam a seta mudar e
	# parecia que o vento tinha virado)
	var geral := modo.world.wind.sample(Vector3(ref.x, (modo.players[0]["base"] as Vector3).y + 40.0, ref.z), modo.world.time)
	var g2 := Vector2(geral.x, geral.z)
	if g2.length() > 0.05:
		_vento_hud = _vento_hud.lerp(g2.normalized(), clampf(get_process_delta_time() * 1.5, 0.0, 1.0))
	var cb := _camera.global_transform.basis
	var fw2 := Vector2(-cb.z.x, -cb.z.z)
	fw2 = fw2.normalized() if fw2.length() > 1e-3 else Vector2(-cb.y.x, -cb.y.z).normalized()
	var rt2 := Vector2(-fw2.y, fw2.x)
	var dir := Vector2(_vento_hud.dot(rt2), -_vento_hud.dot(fw2))
	dir = dir.normalized() if dir.length() > 0.01 else Vector2.DOWN
	var vtxt := ("%.1f m/s" % vento.length()).replace(".", ",")
	var alt_v := ref.y - (modo.players[0]["base"] as Vector3).y
	var onde := "a %d m" % roundi(maxf(alt_v, 0.0))
	var rv := Rect2(Vector2(m, 84.0), Vector2(rj.size.x, 50.0))
	Visual.painel(c, rv, Color(0.45, 0.75, 1.0))
	Visual.icone(c, "vento", rv.position + Vector2(26.0, 25.0), 14.0, Visual.BRANCO)
	Visual.rotulo(c, rv.position + Vector2(52.0, 33.0), "VENTO", 17, Color(1, 1, 1, 0.92))
	var xv := rv.position.x + 52.0 + Visual.largura_rotulo("VENTO", 17) + 10.0
	Visual.rotulo(c, Vector2(xv, rv.position.y + 34.0), vtxt, 22, Visual.AMARELO_HUD)
	Visual.texto_c(c, Vector2(rv.end.x - 74.0 - Visual.largura_c(onde, 17, 500), rv.position.y + 32.0), onde, 17, Color(1, 1, 1, 0.85), 500)
	var pc := Vector2(rv.end.x - 38.0, rv.position.y + 25.0)
	c.draw_circle(pc, 17.0, Color(1, 1, 1, 0.14))
	c.draw_line(pc - dir * 9.0, pc + dir * 6.0, Visual.AMARELO_HUD, 3.0, true)
	c.draw_colored_polygon(PackedVector2Array([pc + dir * 12.0, pc + dir * 4.0 + dir.orthogonal() * 6.0, pc + dir * 4.0 - dir.orthogonal() * 6.0]), Visual.AMARELO_HUD)
	_desenhar_carretel_jardas(c, Vector2(rv.end.x + 10.0, 84.0), eu)
	# missão do dia: cartão no alto à direita, embaixo dos botões (tocar abre a lista)
	var abertas := missoes.abertas()
	var mostra_missao := false
	if not abertas.is_empty() and not _no_lobby:
		# D-284: a missão do dia aparece só uns segundos: no começo da partida
		# e quando ela avança (antes ficava o tempo todo na tela)
		var chave_m := String(abertas[0][1]) + missoes.texto_progresso(abertas[0])
		if chave_m != _missao_vista:
			_missao_vista = chave_m
			_missao_ate = agora + MISSAO_HUD_S
		mostra_missao = agora < _missao_ate
	if _dinheiro != null and not mostra_missao:
		_dinheiro.size = Vector2.ZERO
	if mostra_missao:
		var mi: Array = abertas[0]
		var mtxt := String(mi[1])
		var prog := missoes.texto_progresso(mi)
		var wm := maxf(Visual.largura_c(mtxt, 25, 500) + 16.0 + Visual.largura_c(prog, 25, 700), Visual.largura_rotulo("MISSÃO DO DIA", 17)) + 36.0
		var rm := Rect2(Vector2(tela.x - m - wm, 90.0), Vector2(wm, 72.0))
		Visual.painel(c, rm, Color(0.3, 0.88, 0.55), true)
		Visual.rotulo(c, rm.position + Vector2(18.0, 28.0), "MISSÃO DO DIA", 17, Visual.AMARELO_HUD)
		Visual.texto_c(c, rm.position + Vector2(18.0, 59.0), mtxt, 25, Visual.BRANCO, 500)
		Visual.texto_c(c, Vector2(rm.end.x - 18.0 - Visual.largura_c(prog, 25, 700), rm.position.y + 59.0), prog, 25, Visual.BRANCO, 700)
		if _dinheiro != null:
			_dinheiro.position = rm.position
			_dinheiro.size = rm.size
	# linha e altura (ou pipa na mão / cortada), embaixo no meio
	# D-284: embaixo no meio só quando precisa (enroscou); linha e altura já
	# estão no medidor da carretilha e no vento
	var partes: Array = []   # [texto, cor, tamanho, ícone]
	if eu != null and not eu.cut and eu.holding > 0:
		partes = [["ENROSCOU: puxe tudo!", Visual.AMARELO, 22, ""]]
	# D-244: cartão escuro com os números em Anton amarelo
	var larg := 36.0
	for pt in partes:
		larg += 30.0 if String(pt[3]) != "" else (Visual.largura_rotulo(String(pt[0]), int(pt[2])) if pt[1] == Visual.AMARELO else Visual.largura_c(String(pt[0]), int(pt[2]), 600))
	var rb := Rect2(Vector2((tela.x - larg) * 0.5, tela.y - 66.0), Vector2(larg, 48.0))
	if not _no_lobby and not partes.is_empty():
		Visual.painel(c, rb, Visual.VERMELHO_HUD)
		var x := rb.position.x + 18.0
		for pt in partes:
			if String(pt[3]) != "":
				Visual.icone(c, String(pt[3]), Vector2(x + 13.0, rb.position.y + 24.0), 12.0, Visual.BRANCO)
				x += 30.0
			elif pt[1] == Visual.AMARELO:
				Visual.rotulo(c, Vector2(x, rb.position.y + 34.0), String(pt[0]), int(pt[2]), Visual.AMARELO_HUD)
				x += Visual.largura_rotulo(String(pt[0]), int(pt[2]))
			else:
				Visual.texto_c(c, Vector2(x, rb.position.y + 32.0), String(pt[0]), int(pt[2]), pt[1], 600)
				x += Visual.largura_c(String(pt[0]), int(pt[2]), 600)
	# dica dos gestos (só no começo)
	if _dica.visible and _dica.text != "":
		# D-264: no estilo dos outros cartões do HUD (Roboto condensada)
		var wd := Visual.largura_c(_dica.text, 19, 500) + 40.0
		var rd := Rect2(Vector2((tela.x - wd) * 0.5, tela.y - 116.0), Vector2(wd, 38.0))
		Visual.painel(c, rd, Visual.LARANJA, true, 0.85, 12.0)
		Visual.texto_c(c, rd.position + Vector2(20.0, 26.0), _dica.text, 19, Color(0.92, 0.94, 0.98), 500)
	# aviso curto (toast) no alto, no meio
	if _aviso.visible and _aviso.text != "":
		var wa := Visual.largura(_aviso.text, 20, 700) + 48.0
		var ra := Rect2(Vector2((tela.x - wa) * 0.5, 90.0), Vector2(wa, 44.0))
		Visual.painel(c, ra, Visual.AMARELO_HUD)
		Visual.texto(c, ra.position + Vector2(20.0, 29.0), _aviso.text, 20, Visual.BRANCO, 700)
	# mensagem de combate: faixa de pincel, letra grossa amarela, entra e some
	if agora < _banner_ate and _banner.text != "":
		var t := agora - _banner_ini
		var esc := 1.0
		if t < 0.12:
			esc = lerpf(0.5, 1.12, t / 0.12)
		elif t < 0.25:
			esc = lerpf(1.12, 1.0, (t - 0.12) / 0.13)
		var alfa := clampf((_banner_ate - agora) / 0.3, 0.0, 1.0)
		var tam := 64
		var fonte_t := Visual.fonte_titulo()
		var wt := fonte_t.get_string_size(_banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var centro := Vector2(tela.x * 0.5, tela.y * 0.3)
		c.draw_set_transform(centro, -0.06, Vector2(esc, esc))
		Visual.pincel(c, Vector2.ZERO, Vector2(wt + 60.0, 92.0), Color(0.06, 0.07, 0.1, 0.88 * alfa), hash(_banner.text) % 97)
		var pos := Vector2(-wt * 0.5, tam * 0.36)
		c.draw_string_outline(fonte_t, pos + Vector2(3, 4), _banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 12, Color(0.35, 0.12, 0.0, 0.8 * alfa))
		c.draw_string_outline(fonte_t, pos, _banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.5, 0.2, 0.0, alfa))
		c.draw_string(fonte_t, pos, _banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1.0, 0.82, 0.12, alfa))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pausa (D-094): para o jogo; dá para continuar ou abrir o laboratório de voo.
## D-264: Pausa nova, no estilo do lobby: o jogo escurece atrás; à esquerda
## o título e os botões (CONTINUAR, Configurações, Voltar ao lobby); à direita
## "SUA PARTIDA" com os números desta partida e a missão do dia. Os créditos
## (D-114) ficam embaixo, pequenos.
var _pausa_numeros := {}
var _pausa_missao: Label
var _pausa_sair: Button
var _estat_inicio := {}      ## _estatisticas no começo da partida
var _xp_inicio := 0


func _criar_pausa(raiz: Control) -> void:
	_painel_pausa = PanelContainer.new()
	_painel_pausa.name = "Pausa"
	_painel_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_pausa.add_theme_stylebox_override("panel", Telas.fundo_escuro())
	_painel_pausa.visible = false
	_painel_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_pausa.add_to_group("botao_livre")
	raiz.add_child(_painel_pausa)
	var margem := MarginContainer.new()
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 60)
	for lado in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 36)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_pausa.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 18)
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(coluna)
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 28)
	corpo.alignment = BoxContainer.ALIGNMENT_CENTER
	corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(corpo)
	# esquerda: título e botões
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(400.0, 0.0)
	esq.add_theme_constant_override("separation", 14)
	esq.alignment = BoxContainer.ALIGNMENT_CENTER
	esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corpo.add_child(esq)
	var t := Telas.rotulo("PAUSA", 76, Telas.AMARELO)
	t.name = "Titulo"
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.5))
	esq.add_child(t)
	var sub := Telas.rotulo("A pipa fica parada no ar esperando você.", 19, Telas.CINZA, false, 500)
	esq.add_child(sub)
	var vao := Control.new()
	vao.custom_minimum_size = Vector2(1.0, 6.0)
	vao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esq.add_child(vao)
	var cont := Telas.BotaoAcao.new("CONTINUAR", "play")
	cont.name = "Continuar"
	cont.custom_minimum_size = Vector2(400.0, 84.0)
	cont.tamanho = 38
	cont.pressed.connect(_pausar)
	esq.add_child(cont)
	var aj := Telas.LinhaAjuste.new("engrenagem", Telas.AMARELO)
	aj.name = "AbrirConfiguracoes"
	aj.text = "Configurações"
	aj.custom_minimum_size = Vector2(400.0, 60.0)
	aj.pressed.connect(func() -> void: _painel_ajustes.visible = true)
	esq.add_child(aj)
	_pausa_sair = Telas.LinhaAjuste.new("", Telas.VERMELHO)
	_pausa_sair.name = "SairLobby"
	_pausa_sair.perigo = true
	_pausa_sair.text = "Voltar ao lobby"
	_pausa_sair.custom_minimum_size = Vector2(400.0, 60.0)
	_pausa_sair.pressed.connect(func() -> void: _voltar_ao_lobby(_pausa_sair))
	esq.add_child(_pausa_sair)
	# D-284: quantos bots na sala fica aqui (saiu do alto da tela da partida)
	var linha_bots := HBoxContainer.new()
	linha_bots.add_theme_constant_override("separation", 14)
	linha_bots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esq.add_child(linha_bots)
	linha_bots.add_child(Telas.rotulo("BOTS NA SALA", 22, Telas.CINZA))
	_criar_controle_bots(linha_bots)
	# direita: a sua partida
	var dir := PanelContainer.new()
	dir.name = "SuaPartida"
	var est := Telas.vidro(Telas.VIDRO_FORTE, 24)
	est.content_margin_left = 24
	est.content_margin_right = 24
	est.content_margin_top = 18
	est.content_margin_bottom = 20
	dir.add_theme_stylebox_override("panel", est)
	dir.custom_minimum_size = Vector2(520.0, 0.0)
	dir.mouse_filter = Control.MOUSE_FILTER_STOP
	corpo.add_child(dir)
	var vd := VBoxContainer.new()
	vd.add_theme_constant_override("separation", 12)
	vd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dir.add_child(vd)
	vd.add_child(Telas.secao("SUA PARTIDA"))
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vd.add_child(grade)
	for par in [["cortes", "CORTES", Telas.VERDE], ["aparadas", "APARADAS", Telas.AMARELO], ["perdidas", "PIPAS PERDIDAS", Telas.VERMELHO],
			["sequencia", "SEQUÊNCIA", Telas.AMARELO], ["xp", "XP GANHO", Telas.AZUL_VIVO], ["tempo", "TEMPO", Color.WHITE]]:
		var c := Telas.cartao_numero("0", String(par[1]), par[2])
		c.name = "Numero" + String(par[0]).capitalize()
		c.custom_minimum_size = Vector2(150.0, 86.0)
		grade.add_child(c)
		_pausa_numeros[String(par[0])] = c.find_child("Valor", true, false)
	vd.add_child(Telas.secao("MISSÃO DO DIA"))
	_pausa_missao = Telas.rotulo("", 22, Color.WHITE, false, 600)
	_pausa_missao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vd.add_child(_pausa_missao)
	# D-114: créditos dos modelos (CC BY pede o nome dos autores)
	var cred := Label.new()
	cred.name = "Creditos"
	cred.text = "Créditos — personagens: Microsoft Rocketbox (MIT) · árvores e texturas: Poly Haven (CC0) · coqueiros: Yughues (CC0) · casas: iagoDev e alexferrart3D · mãos: nikita887H · coqueiros: hamzaunity3d e 00amza (CC BY, Sketchfab) · fontes: Baloo 2, Luckiest Guy, Anton e Roboto (OFL)"
	cred.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cred.add_theme_font_override("font", Visual.fonte_condensada(500))
	cred.add_theme_font_size_override("font_size", 13)
	cred.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	cred.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cred.custom_minimum_size = Vector2(940.0, 0.0)
	cred.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	coluna.add_child(cred)


## Números desta partida na Pausa (diferença desde o começo da partida).
func _atualizar_pausa() -> void:
	if _pausa_numeros.is_empty():
		return
	var dif := func(k: String) -> int:
		return maxi(int(_estatisticas.get(k, 0)) - int(_estat_inicio.get(k, 0)), 0)
	(_pausa_numeros["cortes"] as Label).text = str(dif.call("cortes"))
	(_pausa_numeros["aparadas"] as Label).text = str(dif.call("aparadas"))
	(_pausa_numeros["perdidas"] as Label).text = str(dif.call("perdidas"))
	(_pausa_numeros["sequencia"] as Label).text = str(int(modo.players[0]["streak"])) if modo != null and modo.players.size() > 0 else "0"
	(_pausa_numeros["xp"] as Label).text = "+%d" % maxi(int(economia.xp) - _xp_inicio, 0) if economia != null else "+0"
	var seg := int(maxf(modo.world.time - _inicio_jogo, 0.0)) if modo != null else 0
	(_pausa_numeros["tempo"] as Label).text = "%d:%02d" % [seg / 60, seg % 60]
	if _pausa_missao != null and missoes != null:
		var ab: Array = missoes.abertas()
		if ab.is_empty():
			_pausa_missao.text = "Todas as missões feitas!"
		else:
			var mi: Array = ab[0]
			var feito := float((missoes.progresso as Dictionary).get(mi[0], 0.0))
			_pausa_missao.text = "%s   %d / %d" % [String(mi[1]), int(minf(feito, float(mi[3]))), int(mi[3])]


func _botao_capsula(pai: Control, texto: String, cor: Color) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(300.0, 58.0)
	b.add_theme_font_override("font", Visual.fonte(780))
	b.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(29)
	sb.anti_aliasing = true
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	var ap := sb.duplicate() as StyleBoxFlat
	ap.bg_color = cor.darkened(0.2)
	ap.shadow_size = 1
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", ap)
	b.add_theme_stylebox_override("hover_pressed", ap)
	b.add_to_group("botao_livre")
	pai.add_child(b)
	return b


## D-124: − BOT · quantidade · + BOT, pequeno, ao lado dos botões de cima.
var _bots_rotulo: Label
var _bot_menos: Button
var _bot_mais: Button


func _criar_controle_bots(pai: Control) -> void:
	var pilula := PanelContainer.new()
	pilula.name = "Bots"
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.02, 0.05, 0.12, 0.6)   # D-244: como os outros cartões do HUD
	est.set_corner_radius_all(24)
	est.anti_aliasing = true
	est.set_content_margin_all(5)
	pilula.add_theme_stylebox_override("panel", est)
	pilula.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pilula.add_to_group("botao_livre")
	pai.add_child(pilula)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 4)
	pilula.add_child(linha)
	var faz := func(texto: String) -> Button:
		var b := Button.new()
		b.text = texto
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(40.0, 40.0)
		b.add_theme_font_size_override("font_size", 20)
		var e := StyleBoxFlat.new()
		e.bg_color = Color(1, 1, 1, 0.08)
		e.set_corner_radius_all(20)
		b.add_theme_stylebox_override("normal", e)
		b.add_theme_stylebox_override("hover", e)
		var e2 := e.duplicate() as StyleBoxFlat
		e2.bg_color = Color(0.35, 0.85, 1.0, 0.45)
		b.add_theme_stylebox_override("pressed", e2)
		b.add_theme_stylebox_override("disabled", e)
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.25))
		b.add_to_group("botao_livre")
		return b
	_bot_menos = faz.call("−")
	_bot_menos.name = "MenosBot"
	linha.add_child(_bot_menos)
	_bots_rotulo = Label.new()
	_bots_rotulo.custom_minimum_size = Vector2(64.0, 0.0)
	_bots_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bots_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bots_rotulo.add_theme_font_override("font", Visual.fonte_rotulo())
	_bots_rotulo.add_theme_font_size_override("font_size", 17)
	_bots_rotulo.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	linha.add_child(_bots_rotulo)
	_bot_mais = faz.call("+")
	_bot_mais.name = "MaisBot"
	linha.add_child(_bot_mais)
	_bot_menos.pressed.connect(_menos_bot)
	_bot_mais.pressed.connect(_mais_bot)
	_atualizar_controle_bots()


func _atualizar_controle_bots() -> void:
	if _bots_rotulo == null:
		return
	var n := modo.bot_count()
	_bots_rotulo.text = "%d BOT%s" % [n, "S" if n != 1 else ""]
	_bot_menos.disabled = n <= FreeMode.BOTS_MIN
	_bot_mais.disabled = n >= FreeMode.BOTS_MAX or modo.players.size() >= Bairro.LAJES.size()


func _mais_bot() -> void:
	if modo.add_bot():
		_sincronizar_corpos()
	_atualizar_controle_bots()


func _menos_bot() -> void:
	if modo.remove_bot():
		_sincronizar_corpos()
	_atualizar_controle_bots()


func _criar_corpo(i: int) -> void:
	# D-099: personagens Rocketbox quando estão no jogo; senão o Boneco
	var corpo: Node3D = Pessoa.new() if Pessoa.disponivel() and not _boneco_antigo else Boneco.new()
	add_child(corpo)
	if corpo.has_method("construir_pessoa"):
		# D-112: boné medido na cabeça (no GLB) em 2 de cada 3 pipeiros
		if i == 0:
			# D-277: o boneco escolhido no Perfil
			corpo.call("construir_modelo", Pessoa.arquivo_do_boneco(_meu_boneco), not SEM_BONE_E_CORDAO, CORES[2].darkened(0.2))
		elif Pessoa.MODELOS[i % Pessoa.MODELOS.size()] == Pessoa.arquivo_do_boneco(_meu_boneco):
			corpo.call("construir_pessoa", i + 1, i % 3 != 2 and not SEM_BONE_E_CORDAO, CORES[(i + 2) % CORES.size()].darkened(0.2))   # sem gêmeo do seu
		else:
			corpo.call("construir_pessoa", i, i % 3 != 2 and not SEM_BONE_E_CORDAO, CORES[(i + 2) % CORES.size()].darkened(0.2))
		corpo.call("vestir", _time_de(i))   # D-224: camisa de time, short preto e chinelo
		if i > 0 and i % 4 == 3:
			corpo.call("vestir_agasalho")   # D-280: um em cada 4 bots de agasalho preto
		if i == 0:
			_vestir_meu(corpo)   # D-226: boné, cordão e pele escolhidos no lobby
			corpo.set("com_poeira", true)   # D-314: poeirinha correndo
		elif i % 3 == 1 and not SEM_BONE_E_CORDAO:
			corpo.call("usar_cordao", 1 + (i / 3) % 2)   # alguns bots de cordão
	else:
		corpo.call("construir", PELES[i % PELES.size()], CORES[i % CORES.size()].darkened(0.15), BERMUDAS[i % BERMUDAS.size()], i % 3 != 2)
	# D-122: os pipeiros Rocketbox têm poucas peças: fazem sombra (menos no Leve)
	if i > 0 and (not corpo.has_method("construir_pessoa") or not Pessoa.disponivel() or _graficos == "leve" or _celular):
		# D-083: os bonecos dos bots não fazem sombra (cada um tem ~45 peças
		# e cada faixa de sombra desenharia todas de novo)
		for m in corpo.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# D-073: no lugar do pipeiro da física (antes ficava 25 cm atrás e o
	# braço não alcançava a mão: parecia que a linha soltava da mão)
	corpo.position = modo.players[i]["base"] as Vector3
	_corpos.append(corpo)


## D-124: um corpo por participante (entra bot: corpo novo na laje dele;
## sai bot: o corpo some).
func _sincronizar_corpos() -> void:
	while _corpos.size() > modo.players.size():
		var c: Node = _corpos.pop_back()
		c.queue_free()
	while _corpos.size() < modo.players.size():
		_criar_corpo(_corpos.size())


func _pausar() -> void:
	var pausado := not get_tree().paused
	get_tree().paused = pausado
	if pausado:
		_gravar_pendentes()   # D-285
		_atualizar_pausa()   # D-264
		if _painel_pausa.get_parent() != null:
			_painel_pausa.get_parent().move_child(_painel_pausa, -1)   # por cima de todo o HUD
	elif _painel_ajustes != null:
		_painel_ajustes.visible = false
	_painel_pausa.visible = pausado
	_fps_descanso()


func _mostrar_aviso_curto(texto: String) -> void:
	_avisar(texto)


# ---------------- pipa na mão (D-037) ----------------

func _criar_painel_mao(raiz: Control) -> void:
	# Pipa na mão (D-064): o estoque e o botão COLOCAR NO ALTO, que abre a
	# escolha da pipa e depois da linha (como no Pipa Combate).
	# D-094: o COLOCAR NO ALTO é um botão redondo no canto de baixo à direita,
	# com aro amarelo iluminado (o estoque aparece na pílula de baixo)
	_painel_mao = PanelContainer.new()
	_painel_mao.name = "PipaNaMao"
	_painel_mao.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_painel_mao.offset_left = -190.0
	_painel_mao.offset_right = -24.0
	_painel_mao.offset_top = -190.0
	_painel_mao.offset_bottom = -24.0
	_painel_mao.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_painel_mao.add_to_group("botao_livre")
	raiz.add_child(_painel_mao)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 8)
	_painel_mao.add_child(caixa)
	_rotulo_mao = _rotulo(caixa, 18, Color(1.0, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	_rotulo_mao.visible = false
	var subir: Button = BotaoRedondo.new("pipa", "alto", "Colocar\nno Alto")
	subir.name = "ColocarNoAlto"
	caixa.add_child(subir)
	_botao_alto = subir
	subir.pressed.connect(_apertou_alto)
	_painel_mao.visible = modo.you_on_hand
	_criar_selecao(raiz)


## D-353: "Colocar no Alto" sobe a pipa que já está equipada (a da mão),
## com a linha que está na carretilha, sem abrir a escolha (o Lucas: "a pipa
## que sobe é a que já está equipada"). Para trocar, é pela Mochila. A
## escolha só abre se não tem pipa equipada sua ou a carretilha está vazia.
func _apertou_alto() -> void:
	_maos_livres = false   # D-361: pega a pipa e a carretilha de volta
	if _pode_subir_direto():
		modo.you_line = economia.carretel_tipo if economia != null else modo.you_line
		_colocar_no_alto_animado()
	else:
		_abrir_pipas()


func _pode_subir_direto() -> bool:
	if economia == null:
		return true
	var pipa_ok := economia.criacao >= 0 or economia.tem_pipa(modo.you_style)
	var linha_ok := economia.carretel_tipo >= 0 and economia.carretel_jd > 0.5
	return pipa_ok and linha_ok


func _atualizar_painel_mao() -> void:
	var e: Dictionary = _estilo_meu()
	_rotulo_mao.text = "Sua pipa está na mão · estoque: %d · última: %s" % [int(modo.players[0]["stock"]), String(e["nome"])]


# ---------------- escolha da pipa e da linha (D-064) ----------------

var _selecao: Control
var _sel_titulo: Label
var _sel_grade: GridContainer
var _sel_rolagem: ScrollContainer
var _rolou := false          ## D-078: o dedo arrastou a lista (não é escolha)
var _rol_ini := Vector2.ZERO
const PreviaPipa := preload("res://game/ui/previa_pipa.gd")
const Carretel := preload("res://game/ui/carretel.gd")
const Efeitos := preload("res://game/world/efeitos.gd")   ## D-297
const BrilhoRaro := preload("res://game/world/brilho_raro.gd")   ## D-333
const EscudoSubida := preload("res://game/world/escudo_subida.gd")   ## D-347
const Oficina := preload("res://game/ui/oficina_pipa.gd")   ## D-334
const Feira := preload("res://game/ui/feira.gd")   ## D-337
const Anime := preload("res://game/world/anime.gd")
var _efeitos: Node3D
const RASTRO_PIPA := false   ## D-299: sem o rastro de luz atrás da pipa


## D-078: arrastar o dedo rola a lista de pipas/linhas (o iPhone não rolava:
## os cartões pegavam o toque). Se o dedo andou, soltar não escolhe nada.
func _rolar_lista(evento: InputEvent) -> bool:
	if evento is InputEventScreenTouch:
		var t := evento as InputEventScreenTouch
		if t.pressed:
			_rolou = false
			_rol_ini = t.position
		return false
	if evento is InputEventScreenDrag:
		var d := evento as InputEventScreenDrag
		if d.position.distance_to(_rol_ini) > 14.0:
			_rolou = true
		if _rolou and _sel_rolagem != null:
			_sel_rolagem.scroll_vertical -= roundi(d.relative.y)
		return false
	return false


## D-120: tela de escolha nova — fundo grafite azulado, destaque ciano,
## detalhes amarelos; prévia grande à esquerda (com os atributos em barras) e
## a grade à direita. Tocar um cartão só marca; EQUIPAR confirma (chama as
## mesmas funções de antes: _escolheu_pipa / _escolheu_linha).
## D-264: nas cores do lobby (azul-marinho, amarelo no destaque).
## D-278: verde-petróleo com laranja-pipa (a paleta do lobby).
const SEL_FUNDO := Color(0.027, 0.11, 0.118, 0.97)
const SEL_PAINEL := Color(0.06, 0.065, 0.09)   # D-325: grafite (era verde-petróleo)
const SEL_CARTAO := Color(0.071, 0.224, 0.227)
const SEL_CIANO := Color(1.0, 0.45, 0.18)
const SEL_AMARELO := Color(1.0, 0.45, 0.18)
var _sel_modo := ""            ## "pipa" ou "linha"
var _sel_marcada := 0
var _sel_previa: Control
var _sel_previa_caixa: Control
var _sel_nome: Label
var _sel_sub: Label
var _sel_barras: VBoxContainer
var _sel_equipar: Button
var _sel_passo: Label


func _caixa_estilo(cor: Color, raio := 14, borda := Color(0, 0, 0, 0), largura := 0) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = cor
	e.set_corner_radius_all(raio)
	e.border_color = borda
	e.set_border_width_all(largura)
	e.set_content_margin_all(10)
	return e


func _criar_selecao(raiz: Control) -> void:
	_selecao = PanelContainer.new()
	_selecao.name = "Selecao"
	_selecao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_selecao.add_theme_stylebox_override("panel", _caixa_estilo(SEL_FUNDO, 0))
	_selecao.add_to_group("botao_livre")
	_selecao.visible = false
	raiz.add_child(_selecao)
	var margem := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 14)
	_selecao.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	margem.add_child(coluna)
	# barra de cima: voltar, título, passo 1/2 · 2/2
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	coluna.add_child(topo)
	var voltar := Telas.botao("‹  VOLTAR", 20, Color(1, 1, 1, 0.08), Color.WHITE, 16)
	voltar.name = "Voltar"
	voltar.custom_minimum_size = Vector2(130.0, 48.0)
	topo.add_child(voltar)
	voltar.pressed.connect(_voltar_selecao)
	_sel_titulo = _rotulo(topo, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_sel_titulo.add_theme_font_override("font", Visual.fonte_rotulo())
	_sel_titulo.add_theme_constant_override("outline_size", 0)
	_sel_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_passo = _rotulo(topo, 18, SEL_CIANO, HORIZONTAL_ALIGNMENT_RIGHT)
	_sel_passo.add_theme_font_override("font", Visual.fonte_rotulo())
	_sel_passo.add_theme_constant_override("outline_size", 0)
	# corpo: prévia (esquerda) e grade (direita)
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 14)
	coluna.add_child(corpo)
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel.size_flags_stretch_ratio = 0.8
	var est_p := Telas.vidro(SEL_PAINEL, 22, Color(1, 1, 1, 0.1), false)
	est_p.set_content_margin_all(14)
	painel.add_theme_stylebox_override("panel", est_p)
	corpo.add_child(painel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	painel.add_child(pv)
	_sel_previa_caixa = Control.new()
	_sel_previa_caixa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sel_previa_caixa.custom_minimum_size = Vector2(0.0, 120.0)
	_sel_previa_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(_sel_previa_caixa)
	_sel_nome = _rotulo(pv, 34, SEL_AMARELO, HORIZONTAL_ALIGNMENT_CENTER)
	_sel_nome.add_theme_font_override("font", Visual.fonte_rotulo())
	_sel_nome.add_theme_constant_override("outline_size", 0)
	_sel_sub = _rotulo(pv, 16, Telas.CINZA, HORIZONTAL_ALIGNMENT_CENTER)
	_sel_sub.add_theme_font_override("font", Visual.fonte_condensada(500))
	_sel_sub.add_theme_constant_override("outline_size", 0)
	_sel_barras = VBoxContainer.new()
	_sel_barras.add_theme_constant_override("separation", 6)
	pv.add_child(_sel_barras)
	# D-264: o EQUIPAR é o botão amarelo do lobby (como o JOGAR)
	_sel_equipar = Telas.BotaoAcao.new("", "")
	_sel_equipar.name = "Equipar"
	_sel_equipar.custom_minimum_size = Vector2(0.0, 66.0)
	(_sel_equipar as Telas.BotaoAcao).tamanho = 30
	_sel_equipar.pressed.connect(_equipar)
	pv.add_child(_sel_equipar)
	_sel_rolagem = ScrollContainer.new()
	RolarArrastando.ligar(_sel_rolagem)   # D-311: rolar arrastando o dedo
	_sel_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sel_rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_rolagem.size_flags_stretch_ratio = 1.2
	_sel_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(_sel_rolagem)
	_sel_grade = GridContainer.new()
	_sel_grade.columns = 4
	_sel_grade.add_theme_constant_override("h_separation", 10)
	_sel_grade.add_theme_constant_override("v_separation", 10)
	_sel_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_rolagem.add_child(_sel_grade)
	# responsivo: colunas pelo tamanho da tela
	_sel_rolagem.resized.connect(func() -> void:
		_sel_grade.columns = clampi(int(_sel_rolagem.size.x / 150.0), 2, 6))


## D-273: o último cartão da escolha: ir à loja comprar mais.
func _cartao_loja() -> Button:
	var b := _cartao("", [])
	var caixa: VBoxContainer = b.get_meta("caixa")
	var ic := Vitrine.icone_kcoin(64)
	ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(ic)
	_linha_info(caixa, "LOJA", true)
	_linha_info(caixa, "comprar mais")
	b.name = "IrALoja"
	b.pressed.connect(func() -> void:
		if _rolou:
			return
		_vitrine_loja.trocar_aba("pipa" if _sel_modo == "pipa" else "linha")
		_loja_do_balcao = false
		_abrir_loja())
	return b


func _limpar_grade() -> void:
	for filho in _sel_grade.get_children():
		_sel_grade.remove_child(filho)
		filho.queue_free()
	_sel_rolagem.scroll_vertical = 0


func _cartao(texto_cima: String, _linhas: Array) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(130.0, 158.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var normal := _caixa_estilo(SEL_CARTAO, 16, Color(1, 1, 1, 0.07), 1)
	normal.anti_aliasing = true
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	var apertado := _caixa_estilo(SEL_CARTAO.lightened(0.08), 16, SEL_CIANO, 2)
	apertado.anti_aliasing = true
	b.add_theme_stylebox_override("pressed", apertado)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 6.0
	caixa.offset_right = -6.0
	caixa.offset_top = 4.0
	caixa.offset_bottom = -4.0
	caixa.add_theme_constant_override("separation", 2)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caixa)
	var numero := Label.new()
	numero.text = texto_cima
	numero.add_theme_font_override("font", Visual.fonte_rotulo())
	numero.add_theme_font_size_override("font_size", 13)
	numero.add_theme_color_override("font_color", Color(0.6, 0.68, 0.8, 0.8))
	numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(numero)
	b.set_meta("caixa", caixa)
	return b


func _linha_info(caixa: VBoxContainer, texto: String, grande := false) -> void:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Visual.fonte_rotulo() if grande else Visual.fonte_condensada(500))
	l.add_theme_font_size_override("font_size", 15 if grande else 12)
	l.add_theme_color_override("font_color", Color.WHITE if grande else Color(0.74, 0.8, 0.92))
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(l)


## Uma barra de atributo (0..1) com o valor escrito.
func _barra(rotulo: String, valor: float, texto: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	_sel_barras.add_child(linha)
	var r := Label.new()
	r.text = rotulo
	r.custom_minimum_size = Vector2(110.0, 0.0)
	r.add_theme_font_override("font", Visual.fonte_rotulo())
	r.add_theme_font_size_override("font_size", 16)
	r.add_theme_color_override("font_color", Color(0.74, 0.8, 0.92))
	linha.add_child(r)
	var fundo := Panel.new()
	fundo.custom_minimum_size = Vector2(0.0, 10.0)
	fundo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fundo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fundo.add_theme_stylebox_override("panel", _caixa_estilo(Color(1, 1, 1, 0.08), 5))
	linha.add_child(fundo)
	var cheio := Panel.new()
	cheio.add_theme_stylebox_override("panel", _caixa_estilo(SEL_CIANO, 5))
	cheio.anchor_bottom = 1.0
	cheio.anchor_right = 0.0
	fundo.add_child(cheio)
	var tw := create_tween()
	tw.tween_property(cheio, "anchor_right", clampf(valor, 0.04, 1.0), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var v := Label.new()
	v.text = texto
	v.custom_minimum_size = Vector2(64.0, 0.0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_font_override("font", Visual.fonte_rotulo())
	v.add_theme_font_size_override("font_size", 17)
	v.add_theme_color_override("font_color", SEL_AMARELO)
	linha.add_child(v)


func _abrir_selecao_animada() -> void:
	if not _selecao.visible:
		_selecao.modulate.a = 0.0
		_selecao.visible = true
		create_tween().tween_property(_selecao, "modulate:a", 1.0, 0.18)


func _abrir_pipas() -> void:
	_limpar_grade()
	_sel_modo = "pipa"
	_sel_titulo.text = "Escolha a sua pipa"
	_sel_passo.text = "1/2 · PIPA"
	_sel_equipar.text = "EQUIPAR PIPA"
	# D-273: só as pipas da sua mochila (e o cartão da loja no fim)
	for i in Estilos.ESTILOS.size():
		if not economia.tem_pipa(i):
			continue
		var e: Dictionary = Estilos.ESTILOS[i]
		var b := _cartao(str(i + 1), [])
		b.set_meta("i", i)
		var caixa: VBoxContainer = b.get_meta("caixa")
		var previa: Control = PreviaPipa.new()
		previa.custom_minimum_size = Vector2(0.0, 92.0)
		previa.size_flags_vertical = Control.SIZE_EXPAND_FILL
		previa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(previa)
		previa.set("estilo", e)
		_linha_info(caixa, String(e["nome"]), true)
		_linha_info(caixa, Economia.nome_raridade(i) + " · " + {"basica": "Básica", "bonita": "Com estampa", "grande": "Grande"}[Economia.categoria_pipa(i)])   # D-332
		b.pressed.connect(_marcar.bind(i))
		_sel_grade.add_child(b)
	_sel_grade.add_child(_cartao_loja())
	_marcar_sem_toque(modo.you_style)
	_abrir_selecao_animada()


func _escolheu_pipa(i: int) -> void:
	if _rolou:
		return   # D-078: o dedo estava rolando a lista, não escolhendo
	modo.you_style = i
	if economia != null:
		economia.criacao = -1   # D-334: escolheu uma do catálogo
	_abrir_linhas()


func _abrir_linhas() -> void:
	_limpar_grade()
	_sel_modo = "linha"
	_sel_titulo.text = "Agora escolha a linha"
	_sel_passo.text = "2/2 · LINHA"
	_sel_equipar.text = "EQUIPAR LINHA"
	for i in Estilos.LINHAS.size():
		if not economia.tem_linha(i):
			continue   # D-273: só as da mochila
		var l: Dictionary = Estilos.LINHAS[i]
		var b := _cartao("", [])
		b.set_meta("i", i)
		var caixa: VBoxContainer = b.get_meta("caixa")
		var c: Control = Carretel.new()
		c.custom_minimum_size = Vector2(0.0, 92.0)
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set("grossura", float(l["grossura"]))
		c.set("cor", l["cor"])
		c.set("cores", l.get("cores", []))
		c.set("modelo", int(l.get("carretilha", 0)))
		caixa.add_child(c)
		_linha_info(caixa, String(l.get("vitrine", l["nome"])), true)
		_linha_info(caixa, "%d jardas · corte %d%%" % [economia.jardas_da_linha(i), roundi(float(l.get("corte", 1.0)) * 100.0)])
		b.pressed.connect(_marcar.bind(i))
		_sel_grade.add_child(b)
	_sel_grade.add_child(_cartao_loja())
	_marcar_sem_toque(modo.you_line)
	_abrir_selecao_animada()


## Tocou um cartão: só marca (prévia grande + atributos). EQUIPAR confirma.
func _marcar(i: int) -> void:
	if _rolou:
		return
	_marcar_sem_toque(i)


func _marcar_sem_toque(i: int) -> void:
	_sel_marcada = i
	_texto_equipar()
	for k in _sel_grade.get_child_count():
		var b := _sel_grade.get_child(k) as Button
		if not b.has_meta("i"):
			continue   # o cartão da loja
		var marcado := int(b.get_meta("i")) == i
		var e := _caixa_estilo(SEL_CARTAO.lightened(0.06) if marcado else SEL_CARTAO, 14,
			SEL_CIANO if marcado else Color(1, 1, 1, 0.06), 3 if marcado else 1)
		b.add_theme_stylebox_override("normal", e)
		b.add_theme_stylebox_override("hover", e)
	for filho in _sel_previa_caixa.get_children():
		_sel_previa_caixa.remove_child(filho)
		filho.queue_free()
	for filho in _sel_barras.get_children():
		_sel_barras.remove_child(filho)
		filho.queue_free()
	var grande: Control
	if _sel_modo == "pipa":
		var e: Dictionary = Estilos.ESTILOS[i]
		grande = PreviaPipa.new()
		grande.set("estilo", e)
		_sel_nome.text = String(e["nome"]).to_upper()
		_sel_sub.text = "Pipa %d de %d" % [i + 1, Estilos.ESTILOS.size()]
		var vmax := 1.0
		var fmax := 1.0
		var rmax := 1.0
		for o in Estilos.ESTILOS:
			vmax = maxf(vmax, float(o["velocidade"]))
			fmax = maxf(fmax, float(o["forca"]))
			rmax = maxf(rmax, Estilos.rabiola_m(o))
		_barra("Velocidade", float(e["velocidade"]) / vmax, "%d km" % int(e["velocidade"]))
		_barra("Força", float(e["forca"]) / fmax, "%d g" % int(e["forca"]))
		_barra("Rabiola", Estilos.rabiola_m(e) / rmax, "%d m" % int(Estilos.rabiola_m(e)) if int(e["rabiola"]) > 0 else "sem")
	else:
		var l: Dictionary = Estilos.LINHAS[i]
		grande = Carretel.new()
		grande.set("grossura", float(l["grossura"]))
		grande.set("cor", l["cor"])
		grande.set("cores", l.get("cores", []))
		grande.set("modelo", int(l.get("carretilha", 0)))
		_sel_nome.text = String(l.get("vitrine", l["nome"])).to_upper()
		var peso := float(l["peso"])
		var nc := (l.get("cores", [l["cor"]]) as Array).size()
		_sel_sub.text = ("%s · " % String(l["desc_cores"]) if l.has("desc_cores") else "") + "%s · %s · peso %s" % [["Carretilha Tigre", "Carretilha Astronauta", "Carretilha Leão Rei", "Carretilha Dragão", "Carretilha Caveira", "Carretilha Fênix Real"][clampi(int(l.get("carretilha", 0)), 0, 5)],
			"1 cor" if nc == 1 else "%d cores" % nc, "leve" if peso < 0.9 else ("pesada" if peso > 1.2 else "médio")]
		# a carretilha gira devagar na vitrine
		var tw_g := create_tween().set_loops(3)
		tw_g.tween_property(grande, "giro", TAU, 2.4).from(0.0)
		_barra("Resistência", float(l["resistencia"]) / 1.3, "%d%%" % roundi(float(l["resistencia"]) * 100.0))
		_barra("Peso", peso / 1.5, "%.2f" % peso)
	grande.set_anchors_preset(Control.PRESET_FULL_RECT)
	grande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sel_previa_caixa.add_child(grande)
	# animação leve: a prévia nasce pequena e cresce
	grande.pivot_offset = _sel_previa_caixa.size * 0.5
	grande.scale = Vector2(0.85, 0.85)
	grande.modulate.a = 0.3
	var tw := create_tween().set_parallel(true)
	tw.tween_property(grande, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(grande, "modulate:a", 1.0, 0.15)


## EQUIPAR: confirma com as mesmas funções de antes.
func _equipar() -> void:
	_rolou = false
	# D-181: o que ainda não é seu se compra na lojinha (mapa Campo)
	# D-183: compra ali mesmo (antes mandava para a lojinha e o botão parecia
	# não fazer nada: o aviso ficava atrás da tela de escolha)
	var tipo := "pipa" if _sel_modo == "pipa" else "linha"
	var preco := 0 if economia.tem(tipo, _sel_marcada) else economia.preco(tipo, _sel_marcada)   # D-274: linha sua não se compra aqui
	if preco > 0:
		var erro := economia.comprar(tipo, _sel_marcada)
		if erro != "":
			_sel_equipar.text = "%s · faça missões" % erro.to_upper()
			return
		if _som_moeda != null:
			_som_moeda.play()
		missoes.notar("comprar_" + tipo)
		economia.missoes = missoes.para_salvar()
		economia.salvar()
	if _sel_modo == "pipa":
		_escolheu_pipa(_sel_marcada)
	else:
		_escolheu_linha(_sel_marcada)


## D-183: o botão diz o que vai acontecer: equipar, ou comprar (com o preço).
func _texto_equipar() -> void:
	if _sel_equipar == null or economia == null:
		return
	var tipo := "pipa" if _sel_modo == "pipa" else "linha"
	var preco := 0 if economia.tem(tipo, _sel_marcada) else economia.preco(tipo, _sel_marcada)   # D-274: linha sua não se compra aqui
	if preco > 0:
		_sel_equipar.text = "COMPRAR %s · %s" % ["PIPA" if tipo == "pipa" else "LINHA", Economia.reais(preco)]
	else:
		_sel_equipar.text = "EQUIPAR PIPA" if tipo == "pipa" else "EQUIPAR LINHA"


func _voltar_selecao() -> void:
	if _sel_modo == "linha":
		_abrir_pipas()   # volta para a escolha da pipa
	else:
		_fechar_selecao()


func _escolheu_linha(i: int) -> void:
	if _rolou:
		return   # D-078: o dedo estava rolando a lista, não escolhendo
	if economia.carretel_tipo != i:
		economia.carregar_linha(i)   # D-274: a linha escolhida vai para a carretilha
	modo.you_line = i
	_selecao.visible = false
	_salvar_preferencias()   # D-130: o equipamento fica guardado
	_colocar_no_alto_animado()


func _fechar_selecao() -> void:
	_selecao.visible = false


## D-078: colocar no alto como gente: pega a pipa, amarra a linha no
## cabresto, vai até a beira da laje, larga — e ela sobe pela física, com o
## pipeiro dando linha e tenteando (FreeMode.subir) até uns 20 m. Aí o
## controle é seu.
const LARGADA_AMARRAR := 0.9    ## D-202: o Lucas achou rápido demais pegar e dar o nó (D-199 tinha posto 0,3; D-176: 0,5)
const LARGADA_ANDAR := 0.45     ## D-176: era 0,7 (antes 1,0)
const LARGADA_ERGUER := 0.6     ## D-202: o arremesso com mais corpo (era 0,35)
const SAIDA_DA_MAO := 0.35      ## D-176: s do desenho da pipa indo da mão até a física
var _saida_t := 99.0
var _saida_de := Transform3D()
## D-106: pipa chegando na mão → tirar a linha ou a rabiola → canto da laje.
const GUARDAR_CHEGAR := 0.55   ## D-166: era 0,8
const GUARDAR_TIRAR := 0.6     ## D-166: arrebentar a linha do cabresto mais rápido (era 1,0)
const ENROLAR := 2.0           ## D-141: s para enrolar a rabiola na pipa; D-166: era 1,5 (0,9); D-213: o Lucas achou rápido demais
const GUARDAR_POR := 0.45      ## D-166: era 0,7
const PILHA_MAX := 12
var _guardar_fila: Array = []     ## [{v, def, rabiola, sua, origem}]
var _guardando := {}              ## a da vez (+ "t", "fase", "na_mao")
var _tomadas := {}                ## Flyer -> true: a vista é da animação
var _pilha: Array = []            ## [{v, rab}] já guardadas no canto (D-123: com a rabiola enrolada)
## D-347: s em que a pipa que acabou de subir não pode ser cortada (nem
## corta); m de distância de outro pipeiro com pipa no ar para subir a sua
const PROTECAO_SUBIDA := 4.0
const DISTANCIA_MINIMA := 15.0
var _lanc_fase := 0         ## 0 parado · 1 amarrando · 2 indo para a beira · 3 erguendo · 4 subindo
var _lanc_t := 0.0
var _pipa_mao: Node3D


func _colocar_no_alto_animado() -> void:
	if not _sentado.is_empty():
		_levantar()   # D-150: levanta da cadeira para colocar no alto
	if not modo.you_on_hand or _lanc_fase != 0 or _guardar_ativo() or not _guardar_fila.is_empty():
		return
	# D-347: colado em outro pipeiro com pipa no ar não sobe
	var perto := modo.pipeiro_perto(0)
	if perto < modo.distancia_minima and not _automatico:
		_mostrar_banner("MUITO PERTO!")
		_avisar("Tem pipeiro a %d m. Afaste-se uns %d m para colocar no alto." % [int(perto), int(ceilf(modo.distancia_minima - perto))])
		return
	# D-274: sem linha na carretilha não sobe
	if economia != null and economia.carretel_jd < Economia.MIN_PARA_SUBIR_JD and not _automatico:
		_mostrar_banner("CARRETILHA VAZIA!")
		_avisar("Toque em RECARREGAR (ou compre linha na loja).")
		return
	_painel_mao.visible = false
	_dedos.clear()
	_lanc_fase = 1
	_lanc_t = 0.0
	# D-235: a largada fica virada para onde a pipa vai subir (a favor do
	# vento), escolhida uma vez. Antes a frente vinha da própria câmera, que
	# seguia a pipa na mão: as duas se corrigiam e a câmera ia girando até
	# ficar de costas ("o personagem olha para trás").
	_lanc_frente = _frente_do_vento()
	_pipa_mao = KiteView.new()
	_pipa_mao.name = "PipaNaMao"
	_pipa_mao.set("cabresto_curto", true)   # D-255
	add_child(_pipa_mao)
	_pipa_mao.call("construir", modo.kite_for(modo.you_style), _estilo_meu())
	_busca = {}
	var k := _item_da_pilha(modo.you_style)
	if k >= 0:
		# D-196: não anda mais até o canto: a pipa guardada vem direto para a mão
		_pilha_tirar(k)
		k = -1
	if k >= 0 and _laje_do_jogador() >= 0:
		# D-149: a pipa escolhida está no chão da laje: vai até ela, pega e
		# volta para o meio antes de amarrar (rápido)
		var item: Dictionary = _pilha[k]
		_busca = {"item": item, "pos": (item["v"] as Node3D).global_position, "pegou": false}
		_pipa_mao.visible = false
		_avisar("Buscando a pipa no canto da laje…")
		return
	_avisar("Amarrando a linha no cabresto…")


## D-149: busca da pipa no chão da laje (vai, abaixa e pega, volta).
const BUSCA_IR := 0.65      ## D-155: mais ágil (era 0,85)
const BUSCA_PEGAR := 0.35   ## era 0,45
const BUSCA_VOLTAR := 0.65  ## era 0,85
var _busca := {}


func _busca_total() -> float:
	return 0.0 if _busca.is_empty() else BUSCA_IR + BUSCA_PEGAR + BUSCA_VOLTAR


## Índice (na pilha do canto da laje) da pipa guardada com este desenho, ou -1.
func _item_da_pilha(estilo_i: int) -> int:
	for k in range(_pilha.size() - 1, -1, -1):
		var it: Dictionary = _pilha[k]
		if int(it.get("estilo_i", -1)) == estilo_i and is_instance_valid(it["v"]):
			return k
	return -1


## Tempo da amarração (a fase 1 começa com a busca, se houver).
func _t_amarrar() -> float:
	return maxf(_lanc_t - _busca_total(), 0.0)


## Na busca (fase 1, antes de amarrar)?
func _buscando() -> bool:
	return _lanc_fase == 1 and not _busca.is_empty() and _lanc_t < _busca_total()


## D-196: tira a pipa da pilha do canto sem ir buscar.
func _pilha_tirar(k: int) -> void:
	var item: Dictionary = _pilha[k]
	_pilha.erase(item)
	if is_instance_valid(item["v"]):
		(item["v"] as Node).queue_free()


## Pega a pipa do chão: ela sai da pilha e passa para a mão.
func _pegar_da_pilha() -> void:
	if _busca.is_empty() or bool(_busca["pegou"]):
		return
	_busca["pegou"] = true
	var item: Dictionary = _busca["item"]
	_pilha.erase(item)
	if is_instance_valid(item["v"]):
		(item["v"] as Node).queue_free()
	if _pipa_mao != null:
		_pipa_mao.visible = true
	if _sons != null:
		_sons.call("tocar", "papel_pipa", 0.3)


func _largada_passo(delta: float) -> void:
	_lanc_t += delta
	match _lanc_fase:
		1:
			if not _busca.is_empty() and not bool(_busca["pegou"]) and _lanc_t >= BUSCA_IR + BUSCA_PEGAR * 0.6:
				_pegar_da_pilha()
				_avisar("Pegou! Voltando para o meio da laje…")
			if not _busca.is_empty() and not bool(_busca.get("amarrando", false)) and _lanc_t >= _busca_total():
				_busca["amarrando"] = true
				_avisar("Amarrando a linha no cabresto…")
			if _lanc_t >= LARGADA_AMARRAR + _busca_total():
				_pegar_da_pilha()
				_busca = {}
				# D-196: não vai mais até a beira da laje: joga dali mesmo
				_lanc_fase = 3
				_lanc_t = 0.0
		2:
			if _lanc_t >= LARGADA_ANDAR:
				_lanc_fase = 3
				_lanc_t = 0.0
		3:
			if _lanc_t >= LARGADA_ERGUER:
				if _pipa_mao != null:
					# D-176: a pipa sai da mão (o desenho voa da mão até onde a
					# física começa, a 5 m; a física não muda)
					_saida_de = _pipa_mao.global_transform
					_saida_t = 0.0
					_pipa_mao.queue_free()
					_pipa_mao = null
				modo.subida_tentando = not _automatico   # D-275: a subida tentando (a captura e os testes antigos: a rápida)
				modo.launch_you(modo.you_style, modo.you_line, true)
				_embalo = 0.0
				_lanc_fase = 4
				_lanc_t = 0.0
				_avisar("Largou! Tentando colocar no alto… (toque para assumir)")
		4:
			var r := modo.subir(delta)
			if r == 1:
				_lanc_fase = 0
				_avisar("No alto! Agora é com você.")
			elif r == -1:
				_lanc_fase = 0
				modo.put_you_on_hand()
				_avisar("Não subiu… tenta de novo.")


var _lanc_frente := Vector3.ZERO


## D-235: a direção horizontal para onde o vento leva a pipa (a frente da largada).
func _frente_do_vento() -> Vector3:
	var base: Vector3 = modo.players[0]["base"]
	var w: Vector3 = modo.world.wind.sample(base + Vector3(0.0, 10.0, 0.0), modo.world.time)
	var h := Vector3(w.x, 0.0, w.z)
	return h.normalized() if h.length() > 0.05 else _frente_plana()


## Onde o boneco e a pipa na mão ficam durante a largada (fases 1 a 3).
func _pose_largada() -> Dictionary:
	var base: Vector3 = modo.players[0]["base"]
	var atras := base + Vector3(0.0, 0.0, 1.8)
	if _buscando():
		# D-149: base -> perto da pipa no chão -> atrás do meio da laje
		var alvo: Vector3 = _busca["pos"]
		var no_chao := Vector3(alvo.x, base.y, alvo.z)
		var perto := no_chao + (atras - no_chao).normalized() * 0.65
		var tb := _lanc_t
		var corpo := perto
		var olha := alvo
		var mao := alvo + Vector3(0.0, 0.1, 0.0)
		if tb < BUSCA_IR:
			corpo = base.lerp(perto, smoothstep(0.0, 1.0, tb / BUSCA_IR))
			mao = corpo + Vector3(0.25, 1.0, 0.0)
		elif tb < BUSCA_IR + BUSCA_PEGAR:
			var u := (tb - BUSCA_IR) / BUSCA_PEGAR
			mao = (corpo + Vector3(0.25, 1.0, 0.0)).lerp(alvo + Vector3(0.0, 0.1, 0.0), sin(u * PI))
		else:
			var u2 := smoothstep(0.0, 1.0, (tb - BUSCA_IR - BUSCA_PEGAR) / BUSCA_VOLTAR)
			corpo = perto.lerp(atras, u2)
			olha = corpo + (atras - perto).normalized() * 4.0 + Vector3(0.0, 1.0, 0.0)
			mao = corpo + Vector3(0.0, 1.15, -0.3)
		var pipa_b := alvo if not bool(_busca["pegou"]) else corpo + Vector3(0.0, 1.15, -0.45)
		return {"corpo": corpo, "pipa": pipa_b, "mao": mao, "olha": olha}
	# D-196: fica onde está (não anda até a beira). Na fase 3 joga a pipa
	# para o alto: o braço desce um pouco (pega impulso) e sobe rápido,
	# soltando a pipa para cima e para a frente
	var pos := base
	# D-235: a pipa fica em pé na frente, na altura do peito, segura pela
	# linha (como no Manda Busca), e não lá embaixo perto do chão
	var alto := 1.45
	var frente := -0.6
	if _lanc_fase == 3:
		var u := clampf(_lanc_t / LARGADA_ERGUER, 0.0, 1.0)
		if u < 0.35:
			alto = lerpf(1.45, 1.2, smoothstep(0.0, 1.0, u / 0.35))   # impulso
		else:
			var v := smoothstep(0.0, 1.0, (u - 0.35) / 0.65)
			alto = lerpf(1.2, 2.6, v)                                 # joga para o alto
			frente = lerpf(-0.6, -1.0, v)
	# D-206: com uma mão só (a direita); a esquerda já está com a carretilha
	var fr := _lanc_frente if _lanc_frente != Vector3.ZERO else _frente_plana()
	var direita := Vector3(-fr.z, 0.0, fr.x)
	var pipa := pos + Vector3(0.0, alto, 0.0) + fr * -frente + direita * 0.1
	return {"corpo": pos, "pipa": pipa, "mao": pipa + Vector3(0.0, -0.25, 0.15)}


func _colocar_no_alto() -> void:
	if not modo.you_on_hand:
		return
	if modo.pipeiro_perto(0) < modo.distancia_minima and not _automatico:
		_mostrar_banner("MUITO PERTO!")
		return
	modo.launch_you(modo.you_style, modo.you_line)
	_dedos.clear()
	_embalo = 0.0
	_painel_mao.visible = false


# ---------------- página inicial (D-063) ----------------

func _criar_lobby(raiz: Control) -> void:
	# D-250: lobby novo (game/ui/lobby.gd): barra de cima com abas, cartão do
	# modo com o mapa em letra gigante, JOGAR amarelo, o seu cartão de pipeiro,
	# missões e a escada de títulos. Os botões chamam as funções de sempre.
	_lobby = LobbyNovo.new(self)
	raiz.add_child(_lobby)
	_atualizar_lobby()
	_lobby.visible = _no_lobby


var _botao_som: Button
const NIVEIS_SOM := [1.0, 0.6, 0.3, 0.0]
const NOMES_SOM := ["Alto", "Médio", "Baixo", "Desligado"]
var _nivel_som := 0


## D-224: o seu time é o escolhido no lobby; cada bot ganha um time sorteado
## pela semente da partida (fica o mesmo enquanto ele estiver lá).
func _time_de(i: int) -> int:
	if i == 0:
		return _meu_time
	return 1 + int(posmod(_semente * 7919 + i * 104729, Pessoa.n_visuais() - 1)) if i % 5 != 0 else 0


func _vestir_meu(corpo: Node) -> void:
	if corpo == null or not corpo.has_method("usar_bone"):
		return
	if "com_aura" in corpo:
		corpo.set("com_aura", true)   # D-294: a aura do sobretudo só no seu pipeiro
	# D-280: agasalho preto (sempre nas pipeiras; nos pipeiros, se escolhido)
	if corpo.has_method("vestir_agasalho"):
		if _de_agasalho():
			corpo.call("vestir_agasalho")
		elif String(corpo.get("roupa")) == "agasalho" or int(corpo.get("time")) != _meu_time:
			corpo.call("vestir", _meu_time)
	corpo.call("usar_bone", 0 if SEM_BONE_E_CORDAO else _meu_bone)
	corpo.call("usar_cordao", 0 if SEM_BONE_E_CORDAO else _meu_cordao)
	corpo.call("tom_de_pele", _minha_pele)
	if corpo.has_method("_atualizar_aura"):
		corpo.call("_atualizar_aura")


## D-280: o seu boneco está de agasalho preto?
func _de_agasalho() -> bool:
	if Pessoa.ANIME:
		return false   # D-287: no anime só os sobretudos
	return minha_roupa == "agasalho" or not Pessoa.veste_time(Pessoa.arquivo_do_boneco(_meu_boneco))


func _tom_nos_bracos() -> void:
	if _maos != null and _maos.has_method("usar_tom"):
		# D-246: a pele do boneco dos braços (antes sempre a do 1º boneco)
		var arq := Pessoa.arquivo_do_boneco(_meu_boneco)
		# D-280: a manga do agasalho nos braços da 1ª pessoa
		if _maos.has_method("usar_manga"):
			_maos.call("usar_manga", Color(0.055, 0.058, 0.066) if _de_agasalho() else Color(0, 0, 0, 0))
		var orig: Color = Camisas.PELES.get(arq, Color(0.73, 0.52, 0.42))
		_maos.call("usar_tom", Pessoa.TONS[_minha_pele][1], orig)
		if _maos.has_method("copiar_roupa") and not _corpos.is_empty():
			_maos.call("copiar_roupa", _corpos[0])   # D-286


func _trocar_visual(qual: String) -> void:
	match qual:
		"bone":
			_meu_bone = (_meu_bone + 1) % Pessoa.BONES.size()
		"cordao":
			_meu_cordao = (_meu_cordao + 1) % Pessoa.CORDOES.size()
		"pele":
			_minha_pele = (_minha_pele + 1) % Pessoa.TONS.size()
			_tom_nos_bracos()
	if not _corpos.is_empty():
		_vestir_meu(_corpos[0])
	_salvar_preferencias()
	_atualizar_lobby()


## D-279: escolhe direto (a página PIPEIRO): "time", "bone", "cordao", "pele".
func _definir_visual(qual: String, i: int) -> void:
	match qual:
		"roupa":
			minha_roupa = "agasalho" if i == 1 else "time"   # D-280
			_tom_nos_bracos()
		"time":
			_meu_time = posmod(i, Pessoa.n_visuais())
			minha_roupa = "time"
			_tom_nos_bracos()
		"bone":
			_meu_bone = posmod(i, Pessoa.BONES.size())
		"cordao":
			_meu_cordao = posmod(i, Pessoa.CORDOES.size())
		"pele":
			_minha_pele = posmod(i, Pessoa.TONS.size())
			_tom_nos_bracos()
	if not _corpos.is_empty():
		_vestir_meu(_corpos[0])
	_salvar_preferencias()
	_atualizar_lobby()


func _trocar_time() -> void:
	_meu_time = (_meu_time + 1) % Pessoa.n_visuais()
	if not _corpos.is_empty() and _corpos[0].has_method("vestir"):
		_corpos[0].call("vestir", _meu_time)
	_salvar_preferencias()
	_atualizar_lobby()


func _trocar_som() -> void:
	_nivel_som = (_nivel_som + 1) % NIVEIS_SOM.size()
	if _sons != null:
		_sons.volume_geral = NIVEIS_SOM[_nivel_som]
	_salvar_preferencias()
	_atualizar_lobby()


func _atualizar_lobby() -> void:
	if _lobby != null and _lobby.has_method("atualizar"):
		_lobby.call("atualizar")


func _trocar_mapa() -> void:
	var i := Bairro.MAPAS.find(_mapa)
	_mapa = String(Bairro.MAPAS[(i + 1) % Bairro.MAPAS.size()])
	if _campeonato and _mapa == "campo":
		_mapa = String(Bairro.MAPAS[(i + 2) % Bairro.MAPAS.size()])   # D-301: o campeonato é nas lajes
	_montar_cenario()
	_salvar_preferencias()
	_atualizar_lobby()


var _ciclo: Node   ## D-235


func _trocar_hora() -> void:
	var ordem: Array = ["ciclo"] + Ambiente.ORDEM_HORAS   # D-235: "Dia e noite" primeiro
	var i := ordem.find(_hora)
	_hora = String(ordem[(i + 1) % ordem.size()])
	_montar_cenario()
	_salvar_preferencias()
	_atualizar_lobby()


## D-161: o botão "Voltar ao lobby" das configurações. O primeiro toque pede
## confirmação (3 s); o segundo encerra a partida e abre o lobby de novo (a
## cena recomeça do zero, como ao abrir o jogo; as configurações ficam salvas).
var _botao_lobby: Button
var _confirma_lobby_ate := 0.0
var _botao_confirmando: Button   ## D-264: o da Pausa ou o das Configurações


func _voltar_ao_lobby(botao: Button = null) -> void:
	var b := botao if botao != null else _botao_lobby
	var agora := Time.get_ticks_msec() / 1000.0
	if _no_lobby:
		_painel_ajustes.visible = false
		return
	if agora > _confirma_lobby_ate or b != _botao_confirmando:
		_confirma_lobby_ate = agora + 3.0
		_botao_confirmando = b
		b.text = "Toque de novo para sair"
		get_tree().create_timer(3.0, true).timeout.connect(func() -> void:
			if is_instance_valid(b):
				b.text = "Voltar ao lobby")
		return
	_confirma_lobby_ate = 0.0
	_salvar_preferencias()
	get_tree().paused = false
	if get_tree().current_scene == self:
		get_tree().call_deferred("reload_current_scene")
	else:
		# cena montada à mão (testes): abre o lobby aqui mesmo
		_painel_ajustes.visible = false
		_painel_pausa.visible = false
		_no_lobby = true
		economia.adiar = false   # D-285: no lobby grava na hora
		_gravar_pendentes()
		_lobby.visible = true
		_musica.tocando_no_lobby = true
		_fps_descanso()


func _texto_musica() -> void:
	if _botao_musica != null and _musica != null:
		_botao_musica.text = "Música do lobby: " + String(Musica.NOMES[_musica.nivel])
	if _botao_musica_partida != null and _musica != null:
		_botao_musica_partida.text = "Música da partida: " + String(Musica.NOMES[_musica.nivel_partida])


## D-222: imagem da tela de carregamento, sorteada e preparada ainda no
## lobby (na web é baixada em segundo plano; fica fora do pacote do jogo).
var _imagem_carga: Texture2D
var _tela_carga: Control


func _preparar_imagem_carga() -> void:
	var nome := String(TelaCarregamento.IMAGENS[randi() % TelaCarregamento.IMAGENS.size()])
	if OS.has_feature("web"):
		# 0.82.7: na web, só depois que o jogo abriu (a abertura é o pico de
		# memória do Safari)
		await get_tree().create_timer(6.0).timeout
	_imagem_da_tela(nome, func(t: Texture2D) -> void: _imagem_carga = t)


## Native: vem de dentro do jogo. Web: baixada ao lado da página (JPG ou PNG).
func _imagem_da_tela(nome: String, pronto: Callable) -> void:
	if not OS.has_feature("web"):
		var t: Variant = load("res://" + TelaCarregamento.PASTA + nome)
		if t is Texture2D:
			pronto.call(t)
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(res: int, cod: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
		if res == HTTPRequest.RESULT_SUCCESS and cod == 200:
			var img := Image.new()
			var ok := img.load_png_from_buffer(corpo) if nome.ends_with(".png") else img.load_jpg_from_buffer(corpo)
			if ok == OK:
				pronto.call(ImageTexture.create_from_image(img))
		http.queue_free())
	var base := String(JavaScriptBridge.eval("location.href.split('#')[0].split('?')[0].replace(/[^\\/]*$/, '')", true))
	http.request(base + TelaCarregamento.PASTA + nome)


## Ao apertar Jogar: primeiro aparece a tela de carregamento (um quadro
## desenhado), depois a partida começa por baixo dela; as etapas seguem os
## quadros reais da partida (o primeiro, pelos olhos, é o mais pesado).
func _jogar() -> void:
	if not _no_lobby or is_instance_valid(_tela_carga):
		return
	if _musica != null:
		_musica.tocando_no_lobby = false   # D-222: some aos poucos
	var camada := CanvasLayer.new()
	camada.name = "Carregamento"
	camada.layer = 100
	add_child(camada)
	var tela: Control = TelaCarregamento.new()
	tela.textura = _imagem_carga
	_imagem_carga = null   # some com a tela (memória do iPhone)
	camada.add_child(tela)
	tela.tree_exited.connect(camada.queue_free)
	_tela_carga = tela
	tela.etapa(0.08, "Subindo na laje...")
	if DisplayServer.get_name() == "headless":   # testes: sem quadros desenhados
		_comecar_partida()
		tela.terminar()
		return
	await RenderingServer.frame_post_draw   # a tela já está na frente
	_comecar_partida()
	tela.etapa(0.35, "Preparando as mãos e a carretilha...")
	await RenderingServer.frame_post_draw   # 1º quadro pelos olhos (o pesado)
	tela.etapa(0.6, "Esticando a linha...")
	await RenderingServer.frame_post_draw
	tela.etapa(0.8, "Chamando a galera das lajes...")
	_aquecer()   # D-316: estampas e efeitos carregados agora, não no meio do jogo
	await RenderingServer.frame_post_draw
	tela.etapa(0.92, "Sentindo o vento...")
	await RenderingServer.frame_post_draw
	if is_instance_valid(tela):
		tela.terminar()


## D-316: tranco no celular ao subir a pipa e logo depois do corte: era a
## primeira vez de cada coisa (a estampa da pipa que sobe, o estouro do
## corte, a poeira). Na tela de carregamento: as estampas de todas as pipas
## da partida e um estouro bem longe, na frente da câmera (o celular prepara o
## desenho dele uma vez só).
func _aquecer() -> void:
	for p in modo.players:
		var st := int((p as Dictionary).get("style", 0))
		if st >= 0 and st < Estilos.ESTILOS.size():
			KiteView.preparar(Estilos.ESTILOS[st])
	KiteView.preparar(Estilos.ESTILOS[clampi(modo.you_style, 0, Estilos.ESTILOS.size() - 1)])
	if _camera != null:
		var frente := -_camera.global_transform.basis.z
		_garantir_efeitos().estouro(_camera.global_position + frente * 400.0, Color(1, 1, 1, 0.0), true)
		_aquecer_pipas(frente)
		_aquecer_materiais(frente)   # D-352
		if not _corpos.is_empty() and _corpos[0].has_method("_soltar_poeira"):
			_corpos[0].call("_soltar_poeira", _camera.global_position + frente * 400.0 + Vector3.DOWN * 50.0, Vector3.FORWARD, 9.0)


## D-343: os desenhos de pipa que ainda não apareceram (papel transparente,
## estampa com skin animada) são montados agora, na tela de carregamento: uma
## pipa de cada lá longe na frente da câmera por dois quadros. Antes, a
## primeira vez que uma dessas subia no céu, o iPhone parava para montar.
func _aquecer_pipas(frente: Vector3) -> void:
	var estilos: Array = []
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		if Estilos.material(e) == "transparente" and estilos.size() < 1:
			estilos.append(i)
	for i in Estilos.ESTILOS.size():
		if KiteView.SkinsAnimadas.efeitos_de(Estilos.ESTILOS[i]) != 0:
			estilos.append(i)
			break
	var k := 0
	for i in estilos:
		var v: Node3D = KiteView.new()
		add_child(v)
		v.call("construir", FreeMode.kite_for(int(i)), Estilos.ESTILOS[int(i)])
		v.global_position = _camera.global_position + frente * (60.0 + 3.0 * k)
		k += 1
		_some_depois(v, 2)


## D-352: "às vezes trava" (o Lucas): a primeira vez que um efeito aparece,
## o iPhone (WebGL) para para montar o desenho dele. Na tela de carregamento,
## um quadradinho de cada desenho que só aparece no meio do jogo (rastros das
## raras, raio e arco-íris da chuva, escudo da subida, rolo da rabiola, a
## cerca que só aparece de perto, a bobina de recarregar...) lá na frente da
## câmera por dois quadros: o celular monta tudo antes de começar.
const AQUECER_SHADERS := ["res://game/world/shaders/brilho_raro.gdshader",
	"res://game/world/shaders/arco_iris.gdshader", "res://game/world/shaders/escudo_subida.gdshader",
	"res://game/world/shaders/madeira.gdshader", "res://game/world/shaders/fogo.gdshader",
	"res://game/views/shaders/linha_enrolada.gdshader", "res://game/world/shaders/rolo_rabiola.gdshader",
	"res://game/world/shaders/cabresto_mole.gdshader"]


func _aquecer_materiais(frente: Vector3) -> void:
	var raiz := Node3D.new()
	raiz.name = "Aquecer"
	add_child(raiz)
	var mats: Array = []
	for caminho in AQUECER_SHADERS:
		if ResourceLoader.exists(caminho):
			var m := ShaderMaterial.new()
			m.shader = load(caminho)
			mats.append(m)
	# o raio e as gotas da chuva (materiais comuns com transparência)
	var raio := StandardMaterial3D.new()
	raio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	raio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	raio.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	raio.disable_fog = true
	raio.cull_mode = BaseMaterial3D.CULL_DISABLED
	raio.vertex_color_use_as_albedo = true
	mats.append(raio)
	var gota := StandardMaterial3D.new()
	gota.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gota.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	gota.disable_receive_shadows = true
	mats.append(gota)
	var lado := _camera.global_transform.basis.x
	for k in mats.size():
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.4, 0.4)
		mi.mesh = q
		mi.material_override = mats[k]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
		mi.global_position = _camera.global_position + frente * 40.0 + lado * (float(k) - mats.size() * 0.5) * 0.5
		mi.look_at(_camera.global_position)
	_some_depois(raiz, 2)


func _some_depois(n: Node, quadros: int) -> void:
	for q in quadros:
		await RenderingServer.frame_post_draw
	if is_instance_valid(n):
		n.queue_free()


func _comecar_partida() -> void:
	_no_lobby = false
	# D-292: ele estava de frente para a câmera da tela inicial: volta a olhar o céu
	if not is_inf(_giro_antes_perfil) and not _corpos.is_empty():
		(_corpos[0] as Node3D).rotation.y = _giro_antes_perfil
		_giro_antes_perfil = INF
	if _luz_perfil != null:
		_luz_perfil.visible = false
	economia.adiar = true   # D-285: na partida junta as gravações
	_estat_inicio = _estatisticas.duplicate()   # D-264: os números da Pausa são desta partida
	_xp_inicio = int(economia.xp) if economia != null else 0
	_fps_descanso()   # D-202
	_inicio_jogo = modo.world.time
	_lobby.visible = false
	if _campeonato:
		_iniciar_campeonato()   # D-301
	_posicionar_camera(true)


func _ir_laboratorio() -> void:
	get_tree().change_scene_to_file("res://scenes/lab/lab.tscn")


## A pipinha do título, balançando no vento.
func _desenhar_pipinha() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var c := Vector2(55.0, 60.0)
	var ang := sin(t * 1.6) * 0.25
	var b := Transform2D(ang, c + Vector2(sin(t * 0.9) * 6.0, cos(t * 1.3) * 4.0))
	var topo := b * Vector2(0.0, -42.0)
	var esq := b * Vector2(-34.0, -6.0)
	var dir := b * Vector2(34.0, -6.0)
	var baixo := b * Vector2(0.0, 48.0)
	_titulo_pipa.draw_colored_polygon(PackedVector2Array([topo, dir, b * Vector2(0.0, -6.0)]), Color(0.95, 0.2, 0.15))
	_titulo_pipa.draw_colored_polygon(PackedVector2Array([topo, b * Vector2(0.0, -6.0), esq]), Color(1.0, 0.85, 0.15))
	_titulo_pipa.draw_colored_polygon(PackedVector2Array([esq, dir, baixo]), Color(0.1, 0.45, 0.9))
	# rabiola de fitinhas
	var p := baixo
	for k in 9:
		var q := p + Vector2(sin(t * 4.0 + k * 0.8) * 5.0, 9.0)
		_titulo_pipa.draw_line(p, q, Color(1, 1, 1, 0.8), 1.5)
		_titulo_pipa.draw_line(q + Vector2(-5.0, 0.0), q + Vector2(5.0, 0.0), [Color(0.95, 0.2, 0.15), Color(1.0, 0.85, 0.15)][k % 2], 3.0)
		p = q



# ---------------- D-181: dinheiro, lojinha do Campo e missões ----------------

func _iniciar_economia() -> void:
	# D-273: Kcoins. Carteira nova: o kit de 15 pipas, 2 linhas e as rabiolas
	# simples (Economia._init). Carteira antiga (tudo liberado): o kit, o
	# saldo inicial e a pipa e a linha que você estava usando.
	economia.carregar()
	if economia.migrou:
		economia.pipas[modo.you_style] = true
		economia.linhas[modo.you_line] = true
		economia.salvar()
	missoes.carregar(economia.missoes)
	missoes.atualizar_dia(Economia.hoje())
	missoes.atualizar_semana(Economia.hoje())   # D-279
	_pagar_liga()   # D-334
	_bonus_do_dia = economia.bonus_do_dia(Economia.hoje())
	if not economia.tem_pipa(modo.you_style):
		modo.you_style = int(Economia.kit_pipas()[0])
	if not economia.tem_linha(modo.you_line):
		var kl := Economia.kit_linhas()
		modo.you_line = int(kl[kl.size() - 1]) if not kl.is_empty() else 2
	if not economia.tem_rabiola(economia.rabiola):
		economia.rabiola = 0
	# D-274: a linha que voa é a da carretilha
	if economia.carretel_tipo < 0 or economia.carretel_jd < 1.0 and economia.carretel_tipo != modo.you_line:
		economia.carregar_linha(modo.you_line)
	if economia.carretel_tipo >= 0:
		modo.you_line = economia.carretel_tipo
	economia.salvar()


## D-273: prêmio por jogar (corte, aparada, avoada...): Kcoins e XP.
func _premio(xp: int, kcoins: int) -> void:
	if economia == null:
		return
	if kcoins > 0:
		economia.ganhar(kcoins)
	var subiu := economia.ganhar_xp(xp) if xp > 0 else false
	if subiu:
		_anunciar_nivel()
	elif kcoins > 0:
		_avisar("+%d XP  ·  +%d Kcoins" % [xp, kcoins])
	elif xp > 0:
		_avisar("+%d XP" % xp)
	if _painel_missoes != null and _painel_missoes.visible:
		_atualizar_missoes()


func _anunciar_nivel() -> void:
	var nv := Economia.nivel_de(economia.xp)
	_mostrar_banner("NÍVEL %d! %s  ·  +%d KCOINS" % [nv, Economia.titulo(nv).to_upper(), Economia.premio_do_nivel(nv)])
	if _som_plim != null:
		_som_plim.pitch_scale = 1.25
		_som_plim.play()
		get_tree().create_timer(0.25).timeout.connect(func() -> void: _som_plim.pitch_scale = 1.0)


var _lod_t := 0.0


func _economia_por_quadro(delta: float) -> void:
	_carinho_por_quadro(delta)   # D-182
	# D-206: rivais longe (mais de 70 m da sua laje) sem passada extra na
	# linha (de longe não se vê a diferença; a física fica mais leve)
	_lod_t -= delta
	if _lod_t <= 0.0 and modo != null and modo.players.size() > 0:
		_lod_t = 1.0
		var base0: Vector3 = modo.players[0]["base"]
		for i in range(1, modo.players.size()):
			var fb: Flyer = modo.players[i]["flyer"]
			if fb != null and not fb.cut:
				var longe := Vector2(fb.kite.position.x - base0.x, fb.kite.position.z - base0.z).length() > 70.0
				fb.extra_sweeps = 0 if longe else maxi(modo.passadas_bots, 0)
	if _vendedor != null and is_instance_valid(_vendedor) and _vendedor.visible:
		_vendedor.call("andar", Vector3.ZERO, delta)   # parado, de pé (sem a pose em T)
		var frente := -_vendedor.global_basis.z
		_vendedor.call("atualizar", _vendedor.global_transform * Vector3(0.2, 0.95, -0.1), _vendedor.global_position + frente * 5.0 + Vector3(0.0, 1.5, 0.0), 0.0, delta)
		# chegando perto da lojinha, ele fala (gesticula)
		var perto_v := _andador != null and _andador.pos.distance_to(_vendedor.global_position) < 6.0
		_vendedor.set("falando", 0.8 if perto_v else 0.0)
	var eu := modo.you() if modo != null else null
	# D-274: o máximo de linha é o que tem na carretilha; cortaram: a linha que
	# foi junto com a pipa se perde (o pedaço da mão volta enrolado)
	_creditar_avoada()   # D-355
	if eu != null and eu.pilot != null and not _automatico:
		eu.pilot.max_line = economia.max_linha_m() + _avoada_pendente_m(eu)
	if eu != null and eu.cut and _eu_contado != eu:
		_eu_contado = eu
		var foi := eu.trailing_line.rest_total() if eu.trailing_line != null else 0.0
		# D-355: a linha da avoada que ainda não tinha sido enrolada não era sua
		foi = maxf(foi - _avoada_pendente_m(eu), 0.0)
		_credito_av = {}
		var foi_jd := foi / Economia.M_POR_JARDA
		if foi_jd >= 1.0 and not _automatico:
			economia.perder_linha(foi_jd)
			_avisar("Perdeu %d jardas de linha · sobraram %d na carretilha" % [roundi(foi_jd), roundi(economia.carretel_jd)])
	if eu != null and not eu.cut and eu.line != null and _lanc_fase == 0:
		missoes.medir("linha_m", eu.line.rest_total())
		var base: Vector3 = modo.players[0]["base"]
		if eu.kite.position.y - base.y > 8.0:
			if not _no_alto_contou:
				_no_alto_contou = true
				missoes.notar("no_alto")
			_tempo_alto_acc += delta
			if _tempo_alto_acc >= 1.0:
				missoes.notar("tempo_no_alto", _tempo_alto_acc)
				if Economia.raridade(modo.you_style) >= Economia.Raridade.EPICA:
					missoes.notar("tempo_raro", _tempo_alto_acc)   # D-333
				_tempo_alto_acc = 0.0
	else:
		_no_alto_contou = false
	# D-273: nível nas missões, troca das diárias na virada do dia, e um
	# trocado a cada 30 s com a pipa no alto
	_dia_t -= delta
	if _dia_t <= 0.0:
		_dia_t = 30.0
		missoes.atualizar_dia(Economia.hoje())
		missoes.atualizar_semana(Economia.hoje())   # D-279
		_pagar_liga()   # D-334
		missoes.medir("nivel", float(Economia.nivel_de(economia.xp)))
	if _no_alto_contou:
		_kc_alto_acc += delta
		if _kc_alto_acc >= 30.0:
			_kc_alto_acc = 0.0
			economia.ganhar(3)
	if not missoes.concluidas_agora.is_empty():
		var c: Array = missoes.concluidas_agora.pop_front()
		economia.missoes = missoes.para_salvar()
		# D-273: XP e Kcoins (as diárias também)
		var kc_m := int(c[3]) if c.size() > 3 else 0
		var tipo_m := "MISSÃO CUMPRIDA!"
		if String(c[0]).begins_with("semanal_"):
			tipo_m = "DESAFIO DA SEMANA!"   # D-279
		elif String(c[0]) == "semana_toda":
			tipo_m = "SEMANA COMPLETA!"
		elif c.size() > 4 and bool(c[4]):
			tipo_m = "DIÁRIA CUMPRIDA!"
		_mostrar_banner(("%s +%d KCOINS" % [tipo_m, kc_m]) if int(c[2]) <= 0 else ("%s +%d XP · +%d KCOINS" % [tipo_m, int(c[2]), kc_m]))
		_avisar("%s ✔" % String(c[1]))
		if _som_plim != null:
			_som_plim.play()
		economia.ganhar(kc_m)
		_xp(int(c[2]), false)
		_atualizar_missoes()
	if _dinheiro != null:
		var nv := Economia.nivel_de(economia.xp)
		_dinheiro.text = "Nv %d · %s · %s Kcoins" % [nv, Economia.titulo(nv), Economia.kc(economia.kcoins)]
	if _botao_loja != null:
		var perto := Bairro.loja_balcao != Vector3.INF and _andador != null and Vector2(_andador.pos.x - Bairro.loja_balcao.x, _andador.pos.z - Bairro.loja_balcao.z).length() < 2.6   # D-269
		_botao_loja.visible = perto and _pode_andar() and (_painel_loja == null or not _painel_loja.visible)
		if not perto and _loja_do_balcao and _painel_loja != null and _painel_loja.visible:
			_painel_loja.visible = false   # saiu de perto do balcão


func _estilo_painel() -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.06, 0.09, 0.16, 0.94)
	e.set_corner_radius_all(18)
	e.border_color = Color(0.3, 0.85, 1.0, 0.5)
	e.set_border_width_all(2)
	e.content_margin_left = 18
	e.content_margin_right = 18
	e.content_margin_top = 14
	e.content_margin_bottom = 14
	return e


func _botao_simples(texto: String, cor := Color(1.0, 0.84, 0.22)) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.05, 0.08, 0.12))
	var e := StyleBoxFlat.new()
	e.bg_color = cor
	e.set_corner_radius_all(14)
	e.content_margin_left = 14
	e.content_margin_right = 14
	e.content_margin_top = 6
	e.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", e)
	b.add_theme_stylebox_override("hover", e)
	b.add_theme_stylebox_override("pressed", e)
	return b


func _criar_loja_e_missoes(raiz: Control) -> void:
	_som_plim = AudioStreamPlayer.new()
	_som_plim.stream = Economia.som_plim()
	_som_plim.volume_db = -4.0
	add_child(_som_plim)
	_som_moeda = AudioStreamPlayer.new()
	_som_moeda.stream = Economia.som_plim([1568.0, 2093.0], 0.07)
	_som_moeda.volume_db = -6.0
	add_child(_som_moeda)
	# dinheiro + missões (embaixo do vento, à direita)
	# D-195: no lugar do dinheiro, o seu nível e título (toque: missões e ranking)
	_dinheiro = _botao_simples("Nv 1 · Moleque da laje", Color(0.3, 0.85, 0.45))
	_dinheiro.name = "Dinheiro"
	# D-244: o nível agora é desenhado no cartão do jogador; este botão fica
	# invisível em cima do cartão "Missão do dia" (tocar abre as missões)
	_dinheiro.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_dinheiro.position = Vector2(-1000.0, -1000.0)
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		_dinheiro.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_dinheiro.add_theme_color_override("font_color", Color(0, 0, 0, 0))
	_dinheiro.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
	_dinheiro.add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
	_dinheiro.add_to_group("botao_livre")
	_dinheiro.pressed.connect(func() -> void:
		_painel_missoes.visible = not _painel_missoes.visible
		_atualizar_missoes())
	raiz.add_child(_dinheiro)
	_painel_missoes = PanelContainer.new()
	_painel_missoes.name = "Missoes"
	_painel_missoes.add_theme_stylebox_override("panel", _estilo_painel())
	_painel_missoes.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_painel_missoes.offset_left = -470.0
	_painel_missoes.offset_right = -16.0
	_painel_missoes.offset_top = 172.0   # D-244: embaixo do cartão "Missão do dia"
	_painel_missoes.visible = false
	_lista_missoes = VBoxContainer.new()
	_lista_missoes.add_theme_constant_override("separation", 8)
	_painel_missoes.add_child(_lista_missoes)
	raiz.add_child(_painel_missoes)
	# botão da lojinha (perto do vendedor, no Campo)
	_botao_loja = _botao_simples("LOJA DE PIPA")
	_botao_loja.name = "BotaoLoja"
	_botao_loja.add_theme_font_size_override("font_size", 22)
	_botao_loja.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_botao_loja.offset_left = -110.0
	_botao_loja.offset_right = 110.0
	_botao_loja.offset_top = -250.0
	_botao_loja.offset_bottom = -196.0
	_botao_loja.add_to_group("botao_livre")
	_botao_loja.visible = false
	_botao_loja.pressed.connect(func() -> void:
		_loja_do_balcao = true
		_abrir_loja())
	raiz.add_child(_botao_loja)
	# D-273: a Loja de Pipa do balcão é a mesma vitrine da LOJA do lobby
	_painel_loja = PanelContainer.new()
	_painel_loja.name = "PainelLoja"
	_painel_loja.add_theme_stylebox_override("panel", _fundo_vitrine())
	_painel_loja.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_loja.visible = false
	_painel_loja.add_to_group("botao_livre")
	var margem_l := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margem_l.add_theme_constant_override("margin_" + lado, 26 if lado in ["left", "right"] else 18)
	_painel_loja.add_child(margem_l)
	_vitrine_loja = Vitrine.new(self, true)
	_vitrine_loja.mostrar_fechar = true
	_vitrine_loja.visibility_changed.connect(func() -> void:
		if not _vitrine_loja.visible:
			_painel_loja.visible = false
			_vitrine_loja.visible = true
			_loja_do_balcao = false
			# voltou da loja para a escolha: a mochila pode ter coisa nova
			if _selecao != null and _selecao.visible:
				if _sel_modo == "pipa":
					_abrir_pipas()
				else:
					_abrir_linhas())
	margem_l.add_child(_vitrine_loja)
	# numa camada por cima do HUD (o HUD é desenhado por cima da interface)
	var camada_loja := CanvasLayer.new()
	camada_loja.name = "CamadaLoja"
	camada_loja.layer = 8
	add_child(camada_loja)
	camada_loja.add_child(_painel_loja)
	# D-273: a MOCHILA dentro da partida (botão de mochila lá em cima)
	_painel_mochila = PanelContainer.new()
	_painel_mochila.name = "PainelMochila"
	_painel_mochila.add_theme_stylebox_override("panel", _fundo_vitrine())
	_painel_mochila.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_mochila.visible = false
	_painel_mochila.add_to_group("botao_livre")
	var margem_m := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margem_m.add_theme_constant_override("margin_" + lado, 26 if lado in ["left", "right"] else 18)
	_painel_mochila.add_child(margem_m)
	_vitrine_mochila = Vitrine.new(self, false)
	_vitrine_mochila.mostrar_fechar = true
	_vitrine_mochila.visibility_changed.connect(func() -> void:
		if not _vitrine_mochila.visible:
			_painel_mochila.visible = false
			_vitrine_mochila.visible = true)
	margem_m.add_child(_vitrine_mochila)
	camada_loja.add_child(_painel_mochila)
	_atualizar_missoes()


## D-195: XP por jogar (cortar, aparar, pegar avoada...) e pelas missões;
## subiu de nível: faixa na tela e o "plim".
func _xp(q: int, banner_pequeno := true) -> void:
	if economia == null or q <= 0:
		return
	if economia.ganhar_xp(q):
		_anunciar_nivel()
	elif banner_pequeno:
		_avisar("+%d XP" % q)
	if _painel_missoes != null and _painel_missoes.visible:
		_atualizar_missoes()


## Ranking da partida: você e os bots pelos cortes.
func _texto_ranking() -> String:
	var lista: Array = []
	for i in modo.players.size():
		lista.append([int(modo.players[i]["cuts"]), "Você" if i == 0 else String(modo._nome(i)), i])
	lista.sort_custom(func(a, b) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[2] < b[2]))
	var txt := "RANKING DA PARTIDA (cortes)"
	var minha := 0
	for k in lista.size():
		if int(lista[k][2]) == 0:
			minha = k
	for k in mini(5, lista.size()):
		txt += "\n%d. %s — %d%s" % [k + 1, lista[k][1], lista[k][0], "  ◀" if int(lista[k][2]) == 0 else ""]
	if minha >= 5:
		txt += "\n%d. Você — %d  ◀" % [minha + 1, lista[minha][0]]
	return txt


func _atualizar_missoes() -> void:
	if _lista_missoes == null:
		return
	for f in _lista_missoes.get_children():
		_lista_missoes.remove_child(f)
		f.queue_free()
	# D-195: nível, XP até o próximo e o ranking da partida
	var nv := Economia.nivel_de(economia.xp)
	var cab := Label.new()
	cab.text = "Nv %d · %s\n%d / %d XP para o Nv %d (%s)" % [nv, Economia.titulo(nv), Economia.xp_no_nivel(economia.xp), Economia.xp_do_nivel(nv), nv + 1, Economia.titulo(nv + 1)]
	cab.add_theme_font_size_override("font_size", 19)
	cab.add_theme_color_override("font_color", Color(0.45, 0.95, 0.55))
	_lista_missoes.add_child(cab)
	var barra := ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(400.0, 10.0)
	barra.max_value = Economia.xp_do_nivel(nv)
	barra.value = Economia.xp_no_nivel(economia.xp)
	_lista_missoes.add_child(barra)
	var rk := Label.new()
	rk.text = _texto_ranking()
	rk.add_theme_font_size_override("font_size", 16)
	_lista_missoes.add_child(rk)
	var t := Label.new()
	t.text = "MISSÕES · %d de %d feitas" % [missoes.feitas.size(), Missoes.LISTA.size()]
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22))
	_lista_missoes.add_child(t)
	var abertas := missoes.abertas()
	if abertas.is_empty():
		var l0 := Label.new()
		l0.text = "Todas feitas! Mestre da laje."
		_lista_missoes.add_child(l0)
	for m in abertas:
		var l := Label.new()
		l.text = "• %s — %s  (+%d XP)" % [String(m[1]), missoes.texto_progresso(m), int(m[4])]
		l.add_theme_font_size_override("font_size", 17)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(400.0, 0.0)
		_lista_missoes.add_child(l)


func _abrir_loja() -> void:
	_painel_loja.visible = true
	if _painel_loja.get_parent() != null:
		_painel_loja.get_parent().move_child(_painel_loja, -1)
	_vitrine_loja.recarregar()


## D-273: fundo quase opaco atrás da loja e da mochila (o HUD não aparece).
func _fundo_vitrine() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.055, 0.08, 0.97)   # D-278; D-325: grafite como o lobby
	return sb


## D-274: o medidor da carretilha: quanto tem nela (do total), quanto está
## no ar, e a barra (amarela: no ar; branca: o que sobra). Do lado, o
## RECARREGAR quando dá (pipa na mão, espaço e linha igual na mochila).
func _desenhar_carretel_jardas(c: Control, pos: Vector2, eu: Flyer) -> void:
	if economia == null or _no_lobby:
		if _botao_recarregar != null:
			_botao_recarregar.visible = false
		return
	var cap := float(economia.capacidade())
	var tem := economia.carretel_jd
	if not _recarga.is_empty():
		# D-323: enrolando: o número sobe junto com a linha entrando
		tem -= float(_recarga["jd"]) * (1.0 - _recarga_k())
	var no_ar := 0.0
	if eu != null and not eu.cut and eu.line != null and not modo.you_on_hand:
		no_ar = minf(eu.line.rest_total() / Economia.M_POR_JARDA, tem)
	var resta := maxf(tem - no_ar, 0.0)
	# D-275: em cima o total que é seu (o que está no ar também conta);
	# embaixo quanto está na carretilha e quanto está no ar
	var t1 := "%d / %d jd" % [roundi(tem), roundi(cap)]
	# D-284: a 2ª linha só com a pipa no alto (menos texto na tela)
	var t2 := "NO AR %d jd" % roundi(no_ar) if no_ar >= 1.0 else ""
	var w := 64.0 + maxf(Visual.largura_rotulo(t1, 22), Visual.largura_rotulo(t2, 15)) + 14.0
	var r := Rect2(pos, Vector2(maxf(w, 190.0) + 12.0, 50.0))
	Visual.painel(c, r, Visual.LARANJA)
	# o carretel (miniatura) com o tanto de linha
	var cc := r.position + Vector2(27.0, 25.0)
	var cor_l: Color = Estilos.LINHAS[modo.you_line]["cor"]
	c.draw_circle(cc, 18.0, Color(0.2, 0.22, 0.26))
	c.draw_circle(cc, 7.0 + 10.0 * clampf(tem / maxf(cap, 1.0), 0.0, 1.0), cor_l)
	c.draw_circle(cc, 5.0, Color(0.75, 0.76, 0.8))
	var vazio := tem < Economia.MIN_PARA_SUBIR_JD
	Visual.rotulo(c, r.position + Vector2(54.0, 24.0), t1, 22, Color(1.0, 0.42, 0.38) if vazio else Visual.AMARELO_HUD)
	Visual.rotulo(c, r.position + Vector2(54.0, 42.0), t2, 15, Color(1, 1, 1, 0.85))
	# barra fina embaixo: no ar (amarelo) e na carretilha (branco)
	var rb := Rect2(r.position + Vector2(10.0, r.size.y - 9.0), Vector2(r.size.x - 40.0, 3.0))
	c.draw_rect(rb, Color(1, 1, 1, 0.12))
	var f_tem := clampf(tem / maxf(cap, 1.0), 0.0, 1.0)
	var f_ar := clampf(no_ar / maxf(cap, 1.0), 0.0, 1.0)
	c.draw_rect(Rect2(rb.position, Vector2(rb.size.x * f_tem, rb.size.y)), Color(1, 1, 1, 0.7))
	c.draw_rect(Rect2(rb.position, Vector2(rb.size.x * f_ar, rb.size.y)), Visual.AMARELO_HUD)
	if _botao_recarregar != null:
		# D-275: sempre à vista; apagado com o motivo quando não dá
		var motivo := ""
		if _pipa_voando() or _lanc_fase != 0:
			motivo = "RECOLHA PARA RECARREGAR"
		elif not _recarga.is_empty():
			motivo = "ENROLANDO…"
		elif tem >= cap - 0.5:
			motivo = "CARRETILHA CHEIA"
		elif not economia.pode_recarregar():
			motivo = "SEM ROLO DESTA LINHA"
		var b := _botao_recarregar as Telas.BotaoAcao
		var txt := "RECARREGAR +%d jd" % mini(int(cap - tem), int(economia.estoque.get(economia.carretel_tipo, 0))) if motivo == "" else motivo
		if b.text != txt:
			b.text = txt
			b.disabled = motivo != ""
			b.cor_cima = Color(1.0, 0.86, 0.22) if motivo == "" else Color(0.42, 0.45, 0.52, 0.85)
			b.cor_baixo = Color(1.0, 0.56, 0.1) if motivo == "" else Color(0.28, 0.3, 0.36, 0.85)
			b.cor_texto = Color(0.06, 0.08, 0.18) if motivo == "" else Color(0.9, 0.92, 0.96)
			b.queue_redraw()
		# D-284: só aparece quando dá para recarregar (antes ficava sempre,
		# apagado com o motivo: era mais uma coisa na tela)
		_botao_recarregar.visible = motivo == ""
		_botao_recarregar.position = Vector2(r.position.x, r.end.y + 8.0)
		_botao_recarregar.size = Vector2(maxf(r.size.x, 230.0), 40.0)


## D-275: o jogador tocou durante a subida automática: ela para e o controle é dele.
func _assumir_subida() -> void:
	_lanc_fase = 0
	modo.players[0]["sub"] = false
	var eu := modo.you()
	if eu != null:
		eu.input.clear()
	_avisar("Agora é com você!")


## D-274: a sua pipa está no ar (com linha fora da carretilha)?
func _pipa_voando() -> bool:
	if modo == null:
		return false
	var eu := modo.you()
	return eu != null and not eu.cut and eu.line != null and not modo.you_on_hand


## D-274: RECARREGAR: enche a carretilha com a mesma linha, da mochila.
func _recarregar() -> void:
	if _pipa_voando():
		_avisar("Recolha a pipa para recarregar a carretilha.")
		return
	if not _recarga.is_empty():
		return
	var entrou := economia.recarregar()
	if entrou > 0:
		# D-323: o pipeiro enrola a linha do rolo na carretilha (a carretilha
		# gira com o dedo no furo, a linha engrossa nela e o número sobe)
		var dur := clampf(0.9 + float(entrou) / 250.0, 1.4, 3.2)
		_recarga = {"t": 0.0, "dur": dur, "jd": float(entrou), "m": float(entrou) * 0.9144, "feito": 0.0}
	elif economia.carretel_jd >= economia.capacidade() - 0.5:
		_avisar("A carretilha já está cheia.")
	else:
		_avisar("Sem rolo desta linha na mochila: compre na loja ou equipe outra linha.")


## D-273: a mochila na partida.
func _abrir_mochila() -> void:
	if _painel_mochila == null:
		return
	_painel_mochila.visible = true
	_vitrine_mochila.recarregar()


## D-273: o que está equipado (a vitrine marca o cartão).
func _equipado(tipo: String) -> int:
	match tipo:
		"pipa":
			return modo.you_style if modo != null else 0
		"linha":
			return modo.you_line if modo != null else 2
		"rabiola":
			return economia.rabiola
		"carretilha":
			return economia.carretilha
	return -1


## D-273: comprar pela vitrine (loja do lobby ou do balcão). "" = comprou.
func _vitrine_comprar(tipo: String, i: int) -> String:
	var erro := economia.comprar(tipo, i)
	if erro != "":
		return erro
	if _som_moeda != null:
		_som_moeda.play()
	missoes.notar("comprar_" + tipo)
	economia.missoes = missoes.para_salvar()
	economia.salvar()
	return ""


func _comprar(tipo: String, i: int) -> void:
	var erro := _vitrine_comprar(tipo, i)
	if erro != "":
		_avisar("%s para comprar." % erro)
		return
	_usar(tipo, i)


func _usar(tipo: String, i: int) -> void:
	match tipo:
		"pipa":
			modo.you_style = i
			economia.criacao = -1   # D-334: escolheu uma do catálogo
			economia.salvar()
			_salvar_preferencias()   # D-353: a equipada fica guardada (Colocar no Alto sobe ela)
			_avisar("Pipa equipada: é ela que sobe quando você apertar Colocar no Alto.")
		"linha":
			# D-274: a linha vai para a carretilha (a outra volta para a mochila);
			# com a pipa no alto não dá para trocar
			if _pipa_voando():
				_avisar("Recolha a pipa para trocar a linha da carretilha.")
				return
			economia.carregar_linha(i)
			modo.you_line = i
			_salvar_preferencias()   # D-353
			_avisar("Carretilha com %s: %d jardas." % [String(Estilos.LINHAS[i].get("vitrine", Estilos.LINHAS[i]["nome"])), roundi(economia.carretel_jd)])
		"carretilha":
			if _pipa_voando():
				_avisar("Recolha a pipa para trocar de carretilha.")
				return
			economia.equipar_carretilha(i)
			_avisar("Carretilha %s: %d de %d jardas." % [String(Economia.CARRETILHAS[i]["nome"]), roundi(economia.carretel_jd), economia.capacidade()])
		"rabiola":
			economia.rabiola = i
			economia.salvar()
	_salvar_preferencias()
	if _lobby != null and _lobby.has_method("atualizar"):
		_lobby.call("atualizar")



# ---------------- D-301: Campeonato 5 contra 5 ----------------
## O Lucas: "um time de 5 pra cada lado, divide o mapa no meio para não
## atravessar, com uma luz azul; o time que cortar 50 primeiro ganha", sem
## tempo; prêmio: Kcoins, troféu no perfil e uma pipa exclusiva.
var _campeonato := false
var _muro: MeshInstance3D
var _fim_camp: CanvasLayer
var _premio_camp := -1        ## Kcoins dados no fim (-1 ainda não)
var _ponto_t := -10.0
var _ponto_time := -1
var _aviso_parede_t := -10.0
const COR_AZUL_TIME := Color(0.25, 0.6, 1.0)
const COR_VERMELHO_TIME := Color(1.0, 0.3, 0.25)


func _trocar_modo_jogo() -> void:
	_campeonato = not _campeonato
	if _campeonato and _mapa == "campo":
		_mapa = "bairro"   # nas lajes, um time de cada lado
		_montar_cenario()
		_salvar_preferencias()
	_atualizar_lobby()


func _iniciar_campeonato() -> void:
	modo.iniciar_campeonato()
	_sincronizar_corpos()
	# os bots com o uniforme do time (jaqueta azul ou vermelha); você com a sua
	for i in range(1, mini(_corpos.size(), modo.players.size())):
		var c: Node = _corpos[i]
		if is_instance_valid(c) and c.has_method("vestir"):
			c.call("vestir", Anime.SOBRETUDOS.size() + (0 if modo.time_de(i) == 0 else 1))
	_criar_muro()
	_atualizar_controle_bots()
	_premio_camp = -1
	_mostrar_banner("CAMPEONATO! 50 cortes ganha")


## A parede de luz azul no meio do mapa (de ponta a ponta, do chão para cima).
func _criar_muro() -> void:
	if _muro != null and is_instance_valid(_muro):
		return
	var ymin := INF
	var ymax := -INF
	for l in Bairro.LAJES:
		ymin = minf(ymin, (l as Vector3).y)
		ymax = maxf(ymax, (l as Vector3).y)
	var fundo := ymin - 14.0
	var alto := ymax + 16.0 - fundo
	_muro = MeshInstance3D.new()
	_muro.name = "MuroDeLuz"
	var q := QuadMesh.new()
	q.size = Vector2(240.0, alto)
	_muro.mesh = q
	_muro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/world/shaders/muro_luz.gdshader")
	m.set_shader_parameter("altura", alto)
	m.set_shader_parameter("base_y", 13.0 / alto)   # o chão (as lajes ficam acima)
	_muro.material_override = m
	add_child(_muro)
	_muro.rotation.y = PI * 0.5
	_muro.position = Vector3(FreeMode.MEIO_X, fundo + alto * 0.5, -40.0)


## Você não passa para o lado do outro time.
func _parede_do_campeonato() -> void:
	if not modo.campeonato or _andador == null:
		return
	var lim := FreeMode.MEIO_X - 0.6
	if _andador.pos.x > lim:
		var p := _andador.pos
		p.x = lim
		_andador.pos = p
		var agora := Time.get_ticks_msec() / 1000.0
		if agora - _aviso_parede_t > 4.0:
			_aviso_parede_t = agora
			_avisar("A luz azul divide os times: o lado de lá é do time vermelho.")


## O placar no alto, no meio: AZUL × VERMELHO e a meta.
func _desenhar_placar_campeonato(c: Control, tela: Vector2) -> void:
	if not modo.campeonato or _no_lobby:
		return
	var w := 380.0
	var r := Rect2(Vector2(tela.x * 0.5 - w * 0.5, 12.0), Vector2(w, 58.0))
	Visual.painel(c, r, Visual.AMARELO_HUD, false, 1.0, 12.0)
	var agora := Time.get_ticks_msec() / 1000.0
	var pisca := clampf(1.0 - (agora - _ponto_t) / 0.8, 0.0, 1.0)
	var meio := r.position + Vector2(w * 0.5 - 6.0, 0.0)
	# as duas metades com a cor de cada time
	c.draw_rect(Rect2(r.position + Vector2(0, 0), Vector2(8, r.size.y - 3)), COR_AZUL_TIME)
	c.draw_rect(Rect2(r.position + Vector2(w - 26.0, 0), Vector2(8, r.size.y - 3)), COR_VERMELHO_TIME)
	var pa := int(modo.placar_times[0])
	var pv := int(modo.placar_times[1])
	var ca := COR_AZUL_TIME.lerp(Color.WHITE, pisca if _ponto_time == 0 else 0.0)
	var cv := COR_VERMELHO_TIME.lerp(Color.WHITE, pisca if _ponto_time == 1 else 0.0)
	Visual.rotulo(c, r.position + Vector2(20.0, 26.0), "SEU TIME", 15, Color(1, 1, 1, 0.8))
	Visual.rotulo(c, r.position + Vector2(20.0, 50.0), "AZUL", 17, COR_AZUL_TIME)
	var ta := str(pa)
	Visual.rotulo(c, meio + Vector2(-16.0 - Visual.largura_rotulo(ta, 40), 46.0), ta, 40, ca)
	Visual.rotulo(c, meio + Vector2(-6.0, 42.0), "×", 26, Color(1, 1, 1, 0.7))
	Visual.rotulo(c, meio + Vector2(16.0, 46.0), str(pv), 40, cv)
	var tv := "VERMELHO"
	Visual.rotulo(c, Vector2(r.end.x - 34.0 - Visual.largura_rotulo(tv, 17), r.position.y + 50.0), tv, 17, COR_VERMELHO_TIME)
	var tm := "META %d" % FreeMode.META_CAMPEONATO
	Visual.rotulo(c, Vector2(r.end.x - 34.0 - Visual.largura_rotulo(tm, 15), r.position.y + 26.0), tm, 15, Color(1, 1, 1, 0.8))


## Fim: o prêmio (uma vez) e a tela do resultado.
func _fim_do_campeonato(vencedor: int, placar: Array) -> void:
	var ganhou := vencedor == 0
	if _premio_camp < 0 and economia != null:
		_premio_camp = economia.premiar_campeonato(ganhou)
		economia.salvar_agora()
	if _fim_camp != null and is_instance_valid(_fim_camp):
		return
	var camada := CanvasLayer.new()
	camada.name = "FimCampeonato"
	camada.layer = 60
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.name = "Resultado"
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.custom_minimum_size = Vector2(560, 0)
	caixa.position = Vector2(-280, -190)
	caixa.add_theme_constant_override("separation", 10)
	fundo.add_child(caixa)
	var titulo := Label.new()
	titulo.text = "CAMPEÃO!" if ganhou else "FIM DO CAMPEONATO"
	titulo.add_theme_font_override("font", Visual.fonte_rotulo())
	titulo.add_theme_font_size_override("font_size", 64 if ganhou else 48)
	titulo.add_theme_color_override("font_color", Visual.AMARELO_HUD if ganhou else Color.WHITE)
	titulo.add_theme_color_override("font_outline_color", Color(0.3, 0.1, 0.0))
	titulo.add_theme_constant_override("outline_size", 10)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)
	var pl := Label.new()
	pl.text = "AZUL %d × %d VERMELHO" % [int(placar[0]), int(placar[1])]
	pl.add_theme_font_override("font", Visual.fonte_rotulo())
	pl.add_theme_font_size_override("font_size", 36)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(pl)
	var pr := Label.new()
	if ganhou:
		pr.text = "Seu time ganhou!\n+%s Kcoins  ·  troféu no perfil  ·  pipa Taça de Ouro liberada na mochila" % Economia.kc(_premio_camp)
	else:
		pr.text = "O time vermelho chegou a %d primeiro.\n+%s Kcoins por jogar até o fim. Na próxima é sua!" % [FreeMode.META_CAMPEONATO, Economia.kc(_premio_camp)]
	pr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pr.add_theme_font_size_override("font_size", 22)
	caixa.add_child(pr)
	var b := Button.new()
	b.name = "VoltarLobby"
	b.text = "VOLTAR AO LOBBY"
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_override("font", Visual.fonte_rotulo())
	b.add_theme_font_size_override("font_size", 28)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.62, 0.12)
	sb.set_corner_radius_all(10)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_color", Color(0.15, 0.07, 0.0))
	b.pressed.connect(func() -> void:
		_salvar_preferencias()
		if get_tree().current_scene == self:
			get_tree().call_deferred("reload_current_scene"))
	caixa.add_child(b)
	_fim_camp = camada
	if ganhou:
		_estouro_em(modo.you().kite.position if modo.you() != null else Vector3.INF, {"vitima": -1})



## D-304: as voltas que a linha da avoada deu na sua (só desenho: o número de
## voltas é o da física): uma espiral fininha da cor da linha dela em volta da
## sua, uma volta por volta (até 6), perto da câmera.
func _desenhar_voltas(ct: Flyer) -> void:
	for v in modo.world.combat.voltas_desenho(ct):
		var p: Vector3 = v[0]
		var eixo: Vector3 = v[1]
		var n := mini(roundi(float(v[2])), 6)
		if n < 1 or not p.is_finite() or eixo.length_squared() < 0.5:
			continue
		if p.distance_squared_to(_camera.global_position) > 3600.0:
			continue   # longe (60 m): a espiral fica menor que um ponto da tela
		var av: Flyer = v[3]
		var cor: Color = _cor_de.get(av, Color(0.85, 0.85, 0.85))
		var e1 := eixo.cross(Vector3.UP)
		if e1.length_squared() < 1e-4:
			e1 = eixo.cross(Vector3.RIGHT)
		e1 = e1.normalized()
		var e2 := eixo.cross(e1)
		var pts := PackedVector3Array()
		var passos := n * 10
		var comp := 0.03 * n   # 3 cm por volta, ao longo da sua linha
		for k in passos + 1:
			var u := float(k) / passos
			var ang := TAU * n * u
			pts.append(p + eixo * (u - 0.5) * comp + (e1 * cos(ang) + e2 * sin(ang)) * 0.006)
		_linhas.call("desenhar_cadeia", pts, cor, 0.0012, 1.0, 1)



## D-310: os redemoinhos das rabiolas são do jogo (a física dos testes começa
## sem eles).
func _exit_tree() -> void:
	ParticleChain.turbulencia_rabiola = 0.0


# ---------------------------------------------------------------------------
# D-320: marimba. Como na vida real: uma lata com a linha enrolada e um
# "réu" (pedrinha) amarrado na ponta. Você joga por cima de uma avoada (a pipa
# caída, presa ou cortada, a linha ou a rabiola dela), a linha enrosca e,
# puxando, traz a avoada até a mão. Só pega avoada: jogar em pipa que está
# voando não pega (na rua isso é feio). A física é a sim/rope/marimba.gd.

var _botao_marimba: Button
var _com_marimba := false
var _botao_jogar_marimba: Panel
var _rotulo_jogar_marimba: Label
var _barra_marimba: Panel
var _barra_marimba_cheia: Panel
var _dedo_marimba := -99
## D-322: este toque começou como JOGAR (com a lata cheia)? Só esse toque gira
## a pedra e joga ao soltar; o toque que estava PUXANDO, quando a pedra volta,
## não joga de novo (era preciso soltar e apertar outra vez).
var _aperto_jogar := false
var _marimba_t := 0.0            ## segundos segurando JOGAR (a barra sobe e desce)
var _lata_marimba: Node3D
var _reu_vista: MeshInstance3D
var _pipa_escondida_marimba := false
var _marimba_jogou_t := 9.0      ## segundos desde que jogou (o braço vai para a frente)
var _giro_marimba := 0.0         ## rad: a pedra girando na mão antes de jogar
var _enrola_marimba := 0.0       ## rad: a mão dando voltas em volta da lata (enrolando)
const GIRO_RAIO := 0.32          ## m: a pedra gira a isso da mão (1ª pessoa)
const GIRO_RAIO_3P := 0.55
const MIRA_S := 0.9              ## s de trajetória mostrados na mira (pontilhado)
const MARIMBA_BARRA_HZ := 0.8    ## a barra de força sobe e desce 0,8 vez por segundo
const LATA_NA_TELA := Vector3(-0.25, -0.3, -0.46)   ## 1ª pessoa, no espaço da câmera
const COR_LINHA_MARIMBA := Color(0.93, 0.91, 0.84)


func _alternar_marimba() -> void:
	_com_marimba = not _com_marimba
	if _com_marimba:
		if _com_bambu:
			_com_bambu = false
			_bambu_desce = 0.0
	elif modo != null:
		modo.guardar_marimba()
	_dedo_marimba = -99
	_marimba_t = 0.0


## A barra de força: de 0 (fraco, perto) a 1 (forte, longe), subindo e
## descendo enquanto o botão fica apertado.
func _forca_marimba() -> float:
	return 0.5 - 0.5 * cos(_marimba_t * TAU * MARIMBA_BARRA_HZ)


## A lata (mão esquerda), no mundo.
func _lata_pos() -> Vector3:
	if _primeira_pessoa and _camera != null:
		return _camera.global_transform * (LATA_NA_TELA + _bambu_balanco)
	var base: Vector3 = modo.players[0]["base"]
	var yaw := deg_to_rad(_olhar_yaw)
	var frente := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var direita := Vector3(cos(yaw), 0.0, -sin(yaw))
	return base + Vector3(0.0, 1.1, 0.0) - direita * 0.22 + frente * 0.25


## A mão direita (de onde a linha sai) no espaço da câmera, 1ª pessoa: parada
## perto da lata, erguida girando a pedra, para a frente depois de jogar, e
## dando voltas em volta da lata enrolando.
func _mao_d_tela() -> Vector3:
	var lata := LATA_NA_TELA + _bambu_balanco
	var jogada: bool = modo != null and modo.marimba_ativa()
	if jogada and _dedo_marimba != -99:
		return lata + Vector3(cos(_enrola_marimba) * 0.1, 0.04, sin(_enrola_marimba) * 0.1)
	if not jogada and _dedo_marimba != -99 and _aperto_jogar:
		return Vector3(0.2, -0.1, -0.46)
	var base := Vector3(0.1, -0.19, -0.44) if not jogada else Vector3(0.12, -0.17, -0.5)
	var joga := clampf(1.0 - _marimba_jogou_t / 0.4, 0.0, 1.0)
	return base.lerp(Vector3(0.14, -0.1, -0.62), joga)


## De onde a linha sai: a mão direita (no mundo).
func _mao_da_marimba() -> Vector3:
	if _primeira_pessoa and _camera != null:
		return _camera.global_transform * _mao_d_tela()
	var base: Vector3 = modo.players[0]["base"]
	var yaw := deg_to_rad(_olhar_yaw)
	var frente := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var direita := Vector3(cos(yaw), 0.0, -sin(yaw))
	var jogada: bool = modo.marimba_ativa()
	if jogada and _dedo_marimba != -99:
		return _lata_pos() + (direita * cos(_enrola_marimba) + frente * sin(_enrola_marimba)) * 0.14 + Vector3(0.0, 0.05, 0.0)
	if not jogada and _dedo_marimba != -99 and _aperto_jogar:
		return base + Vector3(0.0, 1.55, 0.0) + direita * 0.35 + frente * 0.1
	return base + Vector3(0.0, 1.15, 0.0) + direita * 0.28 + frente * 0.3


## A pedra antes de jogar: pendurada na mão, ou girando em roda (como se gira
## a marimba para tacar: quanto mais força, mais rápido gira).
func _reu_na_mao() -> Vector3:
	var mao := _mao_da_marimba()
	var segurando := _dedo_marimba != -99 and _aperto_jogar
	var cima := Vector3.UP
	var frente := Vector3.FORWARD
	var raio := GIRO_RAIO_3P
	if _primeira_pessoa and _camera != null:
		var bc := _camera.global_transform.basis
		cima = bc.y
		frente = (bc * Vector3(0.45, 0.0, -1.0)).normalized()
		raio = GIRO_RAIO
	else:
		var yaw := deg_to_rad(_olhar_yaw)
		frente = Vector3(-sin(yaw), 0.0, -cos(yaw))
	if segurando:
		return mao + (cima * cos(_giro_marimba) + frente * sin(_giro_marimba)) * raio
	var balanca := sin(Time.get_ticks_msec() * 0.004) * 0.025
	return mao + Vector3(0.0, -0.14, 0.0) + frente * balanca


## Para onde a pedra vai: para onde você olha (o ângulo da mira), um pouco
## mais para cima: olhando mais para o alto, sobe mais e cai mais perto.
func _direcao_marimba() -> Vector3:
	var pitch := deg_to_rad(clampf(_olhar_pitch + 10.0, 5.0, 75.0))
	var yaw := deg_to_rad(_olhar_yaw)
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)).normalized()


func _no_botao_jogar_marimba(posicao: Vector2) -> bool:
	return _botao_jogar_marimba != null and _botao_jogar_marimba.is_visible_in_tree() \
		and posicao.distance_to(_botao_jogar_marimba.get_global_rect().get_center()) <= _botao_jogar_marimba.size.x * 0.5 + 12.0


func _soltar_botao_marimba() -> void:
	var estava := _dedo_marimba != -99 and _aperto_jogar
	_dedo_marimba = -99
	_aperto_jogar = false
	if not estava or modo == null:
		_marimba_t = 0.0
		return
	if not modo.marimba_ativa() and _com_marimba:
		var f := _forca_marimba()
		if modo.jogar_marimba(_reu_na_mao(), _direcao_marimba(), f):
			Input.vibrate_handheld(40)
			_marimba_jogou_t = 0.0
	_marimba_t = 0.0


func _atualizar_marimba(delta: float) -> void:
	if _botao_jogar_marimba == null or modo == null:
		return
	if _com_marimba and (not _pode_andar() or _andar_guardando()):
		_com_marimba = false   # a pipa subiu, foi guardar ou pegou com a marimba
		modo.guardar_marimba()
		_dedo_marimba = -99
	var jogada: bool = modo.marimba_ativa()
	_botao_marimba.text = "GUARDAR\nMARIMBA" if _com_marimba else "MARIMBA"
	_botao_jogar_marimba.visible = _com_marimba
	if not _com_marimba and _dedo_marimba != -99:
		_dedo_marimba = -99
	_rotulo_jogar_marimba.text = "PUXAR" if jogada else "JOGAR\nMARIMBA"
	_rotulo_jogar_marimba.add_theme_font_size_override("font_size", 30 if jogada else 20)
	_marimba_jogou_t += delta
	var segurando := _dedo_marimba != -99
	var armando := segurando and _aperto_jogar and not jogada
	if armando:
		_marimba_t += delta
		_giro_marimba = fmod(_giro_marimba + delta * TAU * (1.0 + 2.2 * _forca_marimba()), TAU)
	elif not armando:
		_giro_marimba = 0.0
	if segurando and jogada and not _aperto_jogar:
		_enrola_marimba = fmod(_enrola_marimba + delta * TAU * 2.2, TAU)
	_barra_marimba.visible = _com_marimba and armando
	if _barra_marimba.visible:
		var f := _forca_marimba()
		var h := _barra_marimba.size.y - 8.0
		_barra_marimba_cheia.position = Vector2(4.0, 4.0 + h * (1.0 - f))
		_barra_marimba_cheia.size = Vector2(_barra_marimba.size.x - 8.0, maxf(h * f, 2.0))
		var st_b := _barra_marimba_cheia.get_theme_stylebox("panel") as StyleBoxFlat
		if st_b != null:
			st_b.bg_color = Color(0.35, 0.9, 0.45).lerp(Color(1.0, 0.35, 0.2), f)
	var st := _botao_jogar_marimba.get_theme_stylebox("panel") as StyleBoxFlat
	if st != null:
		st.bg_color = Color(0.3, 0.8, 0.95, 0.5) if armando or (jogada and segurando) else Color(0.05, 0.06, 0.1, 0.62)
	_botao_jogar_marimba.pivot_offset = _botao_jogar_marimba.size * 0.5
	_pulsar(_botao_jogar_marimba, 0.92 if armando or (jogada and segurando) else 1.0)
	modo.marimba_mao = _mao_da_marimba()
	modo.marimba_puxando = jogada and segurando and not _aperto_jogar
	for ev in modo.marimba_eventos:
		var e := String(ev)
		if e == "enroscou":
			Input.vibrate_handheld(80)
			_avisar("Enroscou! Segure PUXAR.")
		elif e == "soltou":
			_avisar("Desenroscou…")
		elif e == "chegou":
			Input.vibrate_handheld(40)
			_avisar("Na mão! Segure PUXAR para trazer a pipa.")
		elif e == "pegou:segurou":
			Input.vibrate_handheld(60)
			_com_marimba = false
			_avisar("A linha da avoada chegou na mão! Comande, solte ou toque AMARRAR.")
		elif e.begins_with("pegou:"):
			Input.vibrate_handheld(60)
			_avisar("Pegou com a marimba! Pipa para o estoque.")
	modo.marimba_eventos.clear()
	# a pipa da mão fica guardada enquanto a lata está na mão
	if _com_marimba and is_instance_valid(_pipa_mao) and _pipa_mao.visible:
		_pipa_mao.visible = false
		_pipa_escondida_marimba = true
	elif not _com_marimba and _pipa_escondida_marimba:
		_pipa_escondida_marimba = false
		if is_instance_valid(_pipa_mao):
			_pipa_mao.visible = true


## A lata na mão, a pedra (o réu) e a linha da marimba: da lata para a mão
## direita e dela para a pedra (na mão, girando ou voando).
func _desenhar_marimba() -> void:
	if not _com_marimba or modo == null:
		if _lata_marimba != null:
			_lata_marimba.visible = false
		if _reu_vista != null:
			_reu_vista.visible = false
		return
	if _lata_marimba == null:
		_lata_marimba = _criar_lata()
		add_child(_lata_marimba)
		_reu_vista = MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.045
		esf.height = 0.075
		esf.radial_segments = 10
		esf.rings = 5
		_reu_vista.mesh = esf
		var mp := StandardMaterial3D.new()
		mp.albedo_color = Color(0.36, 0.34, 0.32)
		mp.roughness = 0.95
		_reu_vista.material_override = mp
		_reu_vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_reu_vista)
	var lata := _lata_pos()
	var mao := _mao_da_marimba()
	var b := Basis.IDENTITY
	if _camera != null:
		b = _camera.global_transform.basis * Basis(Vector3.RIGHT, 0.35)
	_lata_marimba.global_transform = Transform3D(b, lata)
	_lata_marimba.visible = true
	var mr: Marimba = modo.marimba
	# a linha enrolada na lata engrossa conforme volta
	var fora := mr.comprimento() / Marimba.LINHA_MAX if mr != null else 0.0
	var rolo := _lata_marimba.get_child(1) as Node3D
	if rolo != null:
		rolo.scale = Vector3(1.0, lerpf(1.0, 0.25, clampf(fora, 0.0, 1.0)), 1.0)
	var pts := PackedVector3Array([lata, mao])
	var reu := Vector3.ZERO
	var ver_reu := true
	if mr != null:
		for i in range(1, mr.linha.size()):
			pts.append(mr.linha.pos[i])
		reu = mr.reu()
	elif modo.marimba_ativa():
		ver_reu = false   # a pedra voltou; a linha da avoada sai da mão
	else:
		reu = _reu_na_mao()
		pts.append(reu)
	_linhas.call("desenhar_cadeia", pts, COR_LINHA_MARIMBA, 0.0012, 1.0, 2)
	_reu_vista.visible = ver_reu
	if ver_reu:
		_reu_vista.global_position = reu
		# de longe a pedrinha some na tela: o desenho cresce um pouco com a
		# distância (só o desenho; a física é a pedra de verdade)
		var dist := reu.distance_to(_camera.global_position) if _camera != null else 1.0
		_reu_vista.scale = Vector3.ONE * maxf(1.0, dist * 0.02)
	# a mira: o comecinho do arco que a pedra vai fazer, pontilhado
	if _dedo_marimba != -99 and _aperto_jogar and mr == null and not modo.marimba_ativa():
		var v := _direcao_marimba() * lerpf(Marimba.VEL_MIN, Marimba.VEL_MAX, _forca_marimba())
		var g := Vector3(0.0, -9.81, 0.0)
		var p0 := mao
		var passos := 18
		for k in passos:
			var t0 := MIRA_S * float(k) / float(passos)
			var t1 := t0 + MIRA_S * 0.5 / float(passos)
			if k % 2 == 1:
				continue
			var a0 := p0 + v * t0 + g * (0.5 * t0 * t0)
			var a1 := p0 + v * t1 + g * (0.5 * t1 * t1)
			_linhas.call("desenhar_cadeia", PackedVector3Array([a0, a1]), Color(1.0, 0.95, 0.6, 0.9), 0.003, 1.0, 1)


## Lata de leite em pó, a linha enrolada em volta.
func _criar_lata() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "LataMarimba"
	var lata := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.042
	cil.bottom_radius = 0.042
	cil.height = 0.1
	cil.radial_segments = 14
	cil.rings = 1
	lata.mesh = cil
	var ml := StandardMaterial3D.new()
	ml.albedo_color = Color(0.78, 0.8, 0.82)
	ml.metallic = 0.8
	ml.roughness = 0.35
	lata.material_override = ml
	raiz.add_child(lata)
	var rolo := MeshInstance3D.new()
	var cr := CylinderMesh.new()
	cr.top_radius = 0.046
	cr.bottom_radius = 0.046
	cr.height = 0.06
	cr.radial_segments = 14
	cr.rings = 1
	rolo.mesh = cr
	var mr := StandardMaterial3D.new()
	mr.albedo_color = COR_LINHA_MARIMBA.darkened(0.08)
	mr.roughness = 0.9
	rolo.material_override = mr
	raiz.add_child(rolo)
	for n: MeshInstance3D in [lata, rolo]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


func _criar_botoes_marimba(raiz: Control) -> void:
	_botao_marimba = _botao_roubar.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button
	_botao_marimba.name = "Marimba"
	_botao_marimba.text = "MARIMBA"
	_botao_marimba.offset_left = -390.0
	_botao_marimba.offset_right = -290.0
	_botao_marimba.offset_top = -320.0
	_botao_marimba.offset_bottom = -220.0
	_botao_marimba.pressed.connect(_alternar_marimba)
	_botao_marimba.visible = false
	raiz.add_child(_botao_marimba)
	# JOGAR MARIMBA / PUXAR: segurar (o toque é lido em _toque: vários dedos)
	_botao_jogar_marimba = Panel.new()
	_botao_jogar_marimba.name = "JogarMarimba"
	_botao_jogar_marimba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao_jogar_marimba.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	# acima do BAMBU (embaixo ficava em cima do "Colocar no Alto" e da dica)
	_botao_jogar_marimba.offset_left = -310.0
	_botao_jogar_marimba.offset_right = -170.0
	_botao_jogar_marimba.offset_top = -480.0
	_botao_jogar_marimba.offset_bottom = -340.0
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.05, 0.06, 0.1, 0.62)
	e.border_blend = true
	e.set_corner_radius_all(70)
	e.border_color = Color(0.45, 0.88, 1.0, 0.9)
	e.set_border_width_all(5)
	e.shadow_color = Color(0.2, 0.7, 1.0, 0.35)
	e.shadow_size = 8
	e.anti_aliasing = true
	_botao_jogar_marimba.add_theme_stylebox_override("panel", e)
	_rotulo_jogar_marimba = Label.new()
	_rotulo_jogar_marimba.text = "JOGAR\nMARIMBA"
	_rotulo_jogar_marimba.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotulo_jogar_marimba.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_jogar_marimba.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo_jogar_marimba.add_theme_font_override("font", Visual.fonte_rotulo())
	_rotulo_jogar_marimba.add_theme_font_size_override("font_size", 20)
	_rotulo_jogar_marimba.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	_rotulo_jogar_marimba.add_theme_color_override("font_outline_color", Color(0.0, 0.12, 0.25, 0.85))
	_rotulo_jogar_marimba.add_theme_constant_override("outline_size", 5)
	_rotulo_jogar_marimba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao_jogar_marimba.add_child(_rotulo_jogar_marimba)
	_botao_jogar_marimba.visible = false
	raiz.add_child(_botao_jogar_marimba)
	# a barrinha de força, à esquerda do botão (sobe e desce)
	_barra_marimba = Panel.new()
	_barra_marimba.name = "ForcaMarimba"
	_barra_marimba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_marimba.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_barra_marimba.offset_left = -350.0
	_barra_marimba.offset_right = -322.0
	_barra_marimba.offset_top = -480.0
	_barra_marimba.offset_bottom = -330.0
	var eb := StyleBoxFlat.new()
	eb.bg_color = Color(0.05, 0.06, 0.1, 0.7)
	eb.set_corner_radius_all(10)
	eb.border_color = Color(1.0, 1.0, 1.0, 0.75)
	eb.set_border_width_all(2)
	eb.anti_aliasing = true
	_barra_marimba.add_theme_stylebox_override("panel", eb)
	_barra_marimba_cheia = Panel.new()
	_barra_marimba_cheia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ec := StyleBoxFlat.new()
	ec.bg_color = Color(0.35, 0.9, 0.45)
	ec.set_corner_radius_all(7)
	_barra_marimba_cheia.add_theme_stylebox_override("panel", ec)
	_barra_marimba.add_child(_barra_marimba_cheia)
	var lf := Label.new()
	lf.text = "FORÇA"
	lf.position = Vector2(-14.0, -24.0)
	lf.add_theme_font_override("font", Visual.fonte_rotulo())
	lf.add_theme_font_size_override("font_size", 14)
	lf.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	lf.add_theme_constant_override("outline_size", 4)
	_barra_marimba.add_child(lf)
	_barra_marimba.visible = false
	raiz.add_child(_barra_marimba)


# ---------------------------------------------------------------------------
# D-323: puxando mão sobre mão (a rabiola da avoada). Cada mão vai para a
# frente aberta, fecha na rabiola e puxa para junto do corpo; a outra faz o
# mesmo meio ciclo depois. A rabiola fica presa na mão que está puxando.

const PUXA_CICLOS := 1.6     ## ciclos por segundo (as duas mãos)
const PUXA_FECHA := 0.55     ## parte do ciclo em que a mão está fechada puxando


func _maos_puxando_ok() -> bool:
	return _primeira_pessoa and _camera != null and _maos != null


## Onde cada mão está (espaço da câmera), quanto fecha e qual segura agora.
func _maos_puxando() -> Dictionary:
	var t := modo.world.time * PUXA_CICLOS
	# para onde a rabiola vai (a pipa), no espaço da câmera
	var dir := Vector3(0.0, -0.1, -1.0)
	var rab: Dictionary = modo.rabiola_na_mao
	var av: Flyer = rab.get("av")
	if av != null and av.kite != null:
		var d := _camera.global_transform.basis.inverse() * (av.kite.position - _camera.global_position)
		if d.length() > 0.01:
			dir = d.normalized()
	dir.z = minf(dir.z, -0.35)
	dir = dir.normalized()
	var r := {}
	var pega := "d"
	for lado in ["d", "e"]:
		var sx := 1.0 if lado == "d" else -1.0
		var p := fmod(t + (0.0 if lado == "d" else 0.5), 1.0)
		var frente := Vector3(sx * 0.05, -0.09, -0.44) + dir * 0.14
		var corpo := Vector3(sx * 0.17, -0.17, -0.36)
		var pos: Vector3
		var grip: float
		if p < PUXA_FECHA:
			var u := smoothstep(0.0, 1.0, p / PUXA_FECHA)
			pos = frente.lerp(corpo, u)
			grip = 1.0
			if p < PUXA_FECHA * 0.5:
				pega = lado
		else:
			var u := smoothstep(0.0, 1.0, (p - PUXA_FECHA) / (1.0 - PUXA_FECHA))
			pos = corpo.lerp(frente, u) + Vector3(sx * 0.04, 0.05, 0.0) * sin(PI * u)
			grip = 0.25
		r[lado] = pos
		r["g" + lado] = grip
	r["pega"] = pega
	return r


# ---------------------------------------------------------------------------
# D-323: o bot coloca a pipa no alto com ela nas mãos: pega, ergue acima da
# cabeça (de frente para o vento) e solta; o desenho vai da mão até a pipa da
# física nos primeiros 0,45 s (como a sua, D-176). Antes a pipa nova do bot
# aparecia direto no ar.

var _bot_pipa_mao := {}       ## i -> KiteView na mão do bot
var _bot_erguida := {}        ## i -> Transform3D da pipa na mão (último quadro)
var _bot_saida := {}          ## Flyer -> {"de": Transform3D, "t": s}
const BOT_SAIDA := 0.45


func _bot_erguendo(i: int, corpo: Node3D, base: Vector3, dt: float) -> bool:
	var esp := float(modo.players[i].get("espera", -1.0))
	var v: Node3D = _bot_pipa_mao.get(i)
	if esp < 0.0 or esp > FreeMode.BOT_ERGUER or not corpo.visible:
		if v != null:
			v.visible = false
		return false
	if v == null:
		v = KiteView.new()
		v.name = "PipaBotMao%d" % i
		v.set("cabresto_curto", true)
		add_child(v)
		var st := int(modo.players[i].get("style", 0))
		v.call("construir", KiteDefinition.pipa_rio(), Estilos.ESTILOS[clampi(st, 0, Estilos.ESTILOS.size() - 1)])
		_bot_pipa_mao[i] = v
	v.visible = true
	var u := clampf(1.0 - esp / FreeMode.BOT_ERGUER, 0.0, 1.0)
	var fr := Vector3(0.0, 0.0, -1.0)   # a pipa sobe para o -Z (a favor do vento)
	var sobe := smoothstep(0.1, 0.7, u)
	var pos := base + Vector3(0.0, lerpf(1.15, 2.2, sobe), 0.0) + fr * lerpf(0.45, 0.35, sobe)
	pos.y += sin(u * 40.0) * 0.015 * sobe   # segurando no vento
	v.global_position = pos
	v.global_rotation = Vector3.ZERO
	v.rotate_object_local(Vector3.RIGHT, lerpf(-0.5, 0.15, sobe))
	_bot_erguida[i] = v.global_transform
	corpo.position = base
	corpo.call("andar", Vector3.ZERO, dt)
	corpo.set("sem_linha", true)
	corpo.call("atualizar", pos + Vector3(0.0, -0.22, 0.05), pos + fr * 20.0 + Vector3(0.0, 6.0, 0.0), 0.0, dt)
	return true


func _bot_saindo_da_mao(fl: Flyer, vista: Node3D) -> void:
	if fl.tag <= 0:
		return
	if not _bot_saida.has(fl):
		if _bot_erguida.has(fl.tag) and bool(modo.players[fl.tag].get("sub", false)) and float(modo.players[fl.tag].get("sub_t", 9.0)) < 0.2:
			_bot_saida[fl] = {"de": _bot_erguida[fl.tag], "t": 0.0}
			_bot_erguida.erase(fl.tag)
			var vm: Node3D = _bot_pipa_mao.get(fl.tag)
			if vm != null:
				vm.visible = false
		else:
			return
	var sd: Dictionary = _bot_saida[fl]
	sd["t"] = float(sd["t"]) + get_process_delta_time()
	var u := smoothstep(0.0, 1.0, float(sd["t"]) / BOT_SAIDA)
	vista.global_transform = (sd["de"] as Transform3D).interpolate_with(vista.global_transform, u)
	if float(sd["t"]) >= BOT_SAIDA:
		_bot_saida.erase(fl)


# ---------------------------------------------------------------------------
# D-323: RECARREGAR com o pipeiro enrolando: o rolo de linha da mochila na
# frente, a linha saindo dele e entrando na carretilha (dedo no furo, girando)
# e o número de jardas subindo junto. Antes a linha aparecia na hora.

var _recarga := {}
var _rolo_recarga: Node3D
const ROLO_NA_TELA := Vector3(0.3, -0.2, -0.6)
## D-352: antes de enrolar (pedido do Lucas): o pipeiro tira a bobina da linha
## certa (na cor dela) da mochila, põe no chão na frente dele, dá o nó da
## ponta na carretilha e só então enrola, com a bobina girando no chão e
## esvaziando. As jardas só começam a subir quando ele começa a enrolar.
const RECARGA_PEGA := 0.45       ## s: a bobina sobe da mochila para a mão
const RECARGA_CHAO := 0.55       ## s: desce até o chão
const RECARGA_NO := 0.6          ## s: dando o nó
const RECARGA_PREPARO := RECARGA_PEGA + RECARGA_CHAO + RECARGA_NO
const BOBINA_NO_CHAO := Vector2(1.35, 2.6)   ## m: à direita e à frente do pé (à vista ao lado da mão enrolando)
const BOBINA_RAIO := 0.09
const OLHAR_RECARGA := -38.0   ## graus: olha para baixo enquanto abastece
var _olhar_recarga := 0.0
const BOBINA_ALTURA := 0.15


## Quanto da linha já entrou (0..1): só conta enrolando, depois do preparo.
func _recarga_k() -> float:
	if _recarga.is_empty():
		return 1.0
	return clampf((float(_recarga["t"]) - RECARGA_PREPARO) / float(_recarga["dur"]), 0.0, 1.0)


func _atualizar_recarga(delta: float) -> void:
	if _recarga.is_empty():
		if _rolo_recarga != null:
			_rolo_recarga.visible = false
		return
	_recarga["t"] = float(_recarga["t"]) + delta
	var k := _recarga_k()
	var deve := float(_recarga["m"]) * k
	var falta := deve - float(_recarga["feito"])
	var l: Dictionary = Estilos.LINHAS[modo.you_line]
	if falta > 0.0 and _bobina != null:
		_bobina.carregar(l["cor"], l.get("cores", []), falta)
	_recarga["feito"] = deve
	if _primeira_pessoa and _camera != null and _maos != null and _maos.visible:
		_bobina_desenhar(float(_recarga["t"]), k, l)
	elif _rolo_recarga != null:
		_rolo_recarga.visible = false
	if k >= 1.0:
		var jd := int(_recarga["jd"])
		_recarga = {}
		if _som_moeda != null:
			_som_moeda.play()
		_mostrar_banner("RECARREGOU +%d JARDAS" % jd)


## A bobina: tubo de papelão com a linha enrolada (o mesmo desenho de voltas
## da carretilha, na cor e nas cores da linha) e as pontas do tubo de fora.
func _bobina_criar() -> void:
	_rolo_recarga = Node3D.new()
	_rolo_recarga.name = "BobinaDeLinha"
	add_child(_rolo_recarga)
	var corpo := MeshInstance3D.new()
	corpo.name = "Linha"
	var cil := CylinderMesh.new()
	cil.top_radius = BOBINA_RAIO
	cil.bottom_radius = BOBINA_RAIO
	cil.height = BOBINA_ALTURA
	cil.radial_segments = 20
	cil.rings = 1
	corpo.mesh = cil
	var ml := ShaderMaterial.new()
	ml.shader = preload("res://game/views/shaders/linha_enrolada.gdshader")
	corpo.material_override = ml
	_rolo_recarga.add_child(corpo)
	var tubo := MeshInstance3D.new()
	tubo.name = "Tubo"
	var ct := CylinderMesh.new()
	ct.top_radius = 0.024
	ct.bottom_radius = 0.024
	ct.height = BOBINA_ALTURA + 0.022
	ct.radial_segments = 14
	ct.rings = 1
	tubo.mesh = ct
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.62, 0.48, 0.32)
	mt.roughness = 0.95
	tubo.material_override = mt
	_rolo_recarga.add_child(tubo)
	# o furo do tubo (escuro, em cima e embaixo)
	for lado in [-1.0, 1.0]:
		var furo := MeshInstance3D.new()
		var cf := CylinderMesh.new()
		cf.top_radius = 0.016
		cf.bottom_radius = 0.016
		cf.height = 0.002
		cf.radial_segments = 12
		cf.rings = 1
		furo.mesh = cf
		var mf := StandardMaterial3D.new()
		mf.albedo_color = Color(0.12, 0.09, 0.06)
		furo.material_override = mf
		furo.position = Vector3(0, lado * (BOBINA_ALTURA * 0.5 + 0.012), 0)
		_rolo_recarga.add_child(furo)
	for n in _rolo_recarga.get_children():
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _bobina_desenhar(t: float, k: float, l: Dictionary) -> void:
	if _rolo_recarga == null:
		_bobina_criar()
	_rolo_recarga.visible = true
	var corpo := _rolo_recarga.get_node("Linha") as MeshInstance3D
	var ml := corpo.material_override as ShaderMaterial
	var cores: Array = l.get("cores", [])
	ml.set_shader_parameter("cor", cores[0] if cores.size() > 1 else l["cor"])
	ml.set_shader_parameter("n_cores", mini(cores.size(), 3) if cores.size() > 1 else 1)
	if cores.size() > 1:
		ml.set_shader_parameter("cor2", cores[1])
		ml.set_shader_parameter("cor3", cores[2] if cores.size() > 2 else cores[0])
	# esvazia enquanto enrola (o volume da linha some até perto do tubo)
	var esvazia := lerpf(1.0, 0.42, k)
	corpo.scale = Vector3(esvazia, 1.0, esvazia)
	# onde fica no chão: à frente e à direita do pé (o pé do andador)
	var pe := _andador.pos if _andador != null else _camera.global_position - Vector3(0, 1.6, 0)
	var frente := -_camera.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length_squared() > 1e-4 else Vector3.FORWARD
	var direita := frente.cross(Vector3.UP)
	# no chão à frente (onde dá para ver entre a carretilha e a mão); se ali
	# não é o mesmo piso (beira da laje, parede), mais perto
	var no_chao := pe + frente * 1.2 + direita * 0.5
	for tentativa in 4:
		var f := lerpf(BOBINA_NO_CHAO.y, 1.2, tentativa / 3.0)
		var c := pe + frente * f + direita * BOBINA_NO_CHAO.x
		if Bairro.solidos == null:
			no_chao = c
			break
		c.y = Bairro.solidos.chao(c.x, c.z, pe.y + 0.4)
		if absf(c.y - pe.y) < 0.4 and not Bairro.solidos.dentro_de_algo(c + Vector3(0, 0.05, 0), 0.1, 0.2):
			no_chao = c
			break
	if absf(no_chao.y - pe.y) > 0.4:
		no_chao.y = pe.y
	no_chao.y += BOBINA_ALTURA * 0.5
	var em_pe := Basis(Vector3.UP, atan2(frente.x, frente.z))
	var na_mao_t := _camera.global_transform * Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, 0.25), ROLO_NA_TELA)
	var de_baixo := _camera.global_transform * Transform3D(na_mao_t.basis, ROLO_NA_TELA + Vector3(0.12, -0.55, 0.15))
	de_baixo.basis = na_mao_t.basis
	var tf: Transform3D
	if t < RECARGA_PEGA:
		# tirando da mochila: sobe de baixo da tela para a mão
		var u := smoothstep(0.0, 1.0, t / RECARGA_PEGA)
		tf = de_baixo.interpolate_with(na_mao_t, u)
	elif t < RECARGA_PEGA + RECARGA_CHAO:
		# abaixa e põe no chão (fazendo um arquinho), de pé
		var u := smoothstep(0.0, 1.0, (t - RECARGA_PEGA) / RECARGA_CHAO)
		var chao_t := Transform3D(em_pe, no_chao)
		tf = na_mao_t.interpolate_with(chao_t, u)
		tf.origin += Vector3(0, sin(u * PI) * 0.12, 0)
	else:
		# no chão: parada no nó, girando (desenrolando) quando enrola
		var giro := maxf(t - RECARGA_PREPARO, 0.0) * 9.0
		tf = Transform3D(em_pe * Basis(Vector3.UP, giro), no_chao)
	_rolo_recarga.global_transform = tf
	# a linha: da bobina (o lado de cima, por onde ela sai) até a carretilha
	if t >= RECARGA_PEGA:
		var de: Vector3 = _maos.call("ponto_linha_no_mundo", _camera, 0.5)
		var saida := tf.origin + tf.basis.y.normalized() * (BOBINA_ALTURA * 0.5) + tf.basis.x.normalized() * BOBINA_RAIO * esvazia
		var pts := PackedVector3Array([saida])
		if t < RECARGA_PREPARO and t >= RECARGA_PEGA + RECARGA_CHAO:
			# o nó: a ponta da linha dá umas voltinhas perto da carretilha
			var u := (t - RECARGA_PEGA - RECARGA_CHAO) / RECARGA_NO
			var meio := saida.lerp(de, 0.92)
			var lado := (_camera.global_transform.basis.x * 0.012)
			pts.append(meio)
			for v in 3:
				var ang := (u * 3.0 + v * 0.33) * TAU
				pts.append(de + lado.rotated(_camera.global_transform.basis.z.normalized(), ang) * (1.0 - u * 0.6))
		pts.append(de)
		_linhas.call("desenhar_cadeia", pts, l["cor"], 0.0008, 1.0, 1)


# ---------------------------------------------------------------------------
# D-323: desenho liso entre os passos da física. A física anda em passos de
# 1/60 s; no celular (~30 quadros por segundo, com quadros mais longos de vez
# em quando) cada quadro pegava 1, 2 ou 3 passos e a pipa andava aos trancos:
# "teletransporte", "vai e volta com lag". Agora o desenho fica entre o estado
# de antes do último passo e o de agora, na fração do tempo que já passou
# (Engine.get_physics_interpolation_fraction). Só no desenho: antes de
# desenhar as posições são trocadas pelas do meio do caminho e, depois de
# desenhar, voltam às de verdade (a física nunca vê as do desenho).

var _interp_prev := {}     ## Flyer -> [pos, rot, line, tail, trailing]
var _interp_salvo := {}    ## Flyer -> o mesmo, de verdade, enquanto desenha
var interp_ligada := true


func _interp_guardar() -> void:
	_interp_prev.clear()
	if not interp_ligada:
		return
	for f in modo.world.flyers:
		var fl: Flyer = f
		_interp_prev[fl] = [fl.kite.position, fl.kite.rotation,
			fl.line.pos if fl.line != null else null,
			fl.tail.pos if fl.tail != null else null,
			fl.trailing_line.pos if fl.trailing_line != null else null]


static func _interp_cadeia(c: ParticleChain, antes: Variant, k: float) -> Variant:
	if c == null or antes == null:
		return null
	var a: PackedVector3Array = antes
	var agora := c.pos
	if a.size() != agora.size():
		return null
	var meio := PackedVector3Array()
	meio.resize(agora.size())
	for i in agora.size():
		meio[i] = a[i].lerp(agora[i], k)
	c.pos = meio
	return agora


func _interp_aplicar() -> void:
	_interp_salvo.clear()
	if not interp_ligada or _interp_prev.is_empty():
		return
	var k := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	if k >= 0.999:
		return
	for f in modo.world.flyers:
		var fl: Flyer = f
		var pv: Array = _interp_prev.get(fl, [])
		if pv.is_empty():
			continue
		var salvo := [fl.kite.position, fl.kite.rotation, null, null, null]
		fl.kite.position = (pv[0] as Vector3).lerp(fl.kite.position, k)
		fl.kite.rotation = (pv[1] as Quaternion).slerp(fl.kite.rotation, k)
		salvo[2] = _interp_cadeia(fl.line, pv[2], k)
		salvo[3] = _interp_cadeia(fl.tail, pv[3], k)
		salvo[4] = _interp_cadeia(fl.trailing_line, pv[4], k)
		_interp_salvo[fl] = salvo


func _interp_restaurar() -> void:
	for f in _interp_salvo:
		var fl: Flyer = f
		var sv: Array = _interp_salvo[f]
		fl.kite.position = sv[0]
		fl.kite.rotation = sv[1]
		if sv[2] != null and fl.line != null:
			fl.line.pos = sv[2]
		if sv[3] != null and fl.tail != null:
			fl.tail.pos = sv[3]
		if sv[4] != null and fl.trailing_line != null:
			fl.trailing_line.pos = sv[4]
	_interp_salvo.clear()


# ---------------------------------------------------------------------------
# D-325: em 3ª pessoa o boneco faz o que as mãos fazem na 1ª: enrolando a
# rabiola (a direita dá as voltas, a esquerda segura a pipa), puxando a
# rabiola mão sobre mão, a marimba (lata na esquerda, a direita gira a pedra e
# enrola) e o RECARREGAR (a direita gira a carretilha na esquerda).

func _pose_3p(corpo: Node3D, dt: float) -> bool:
	var tf := corpo.global_transform
	var fr := -corpo.global_basis.z
	# enrolando a rabiola na pipa (fase 5 de guardar, com ela nas mãos)
	if _guardar_ativo() and bool(_guardando.get("na_mao", false)) and int(_guardando.get("fase", 0)) == 5:
		var gp := _guardar_ponto()
		var rab: Dictionary = _guardando.get("rab", {})
		var v: Node3D = _guardando.get("v")
		var volta := gp
		if not rab.is_empty() and v != null and is_instance_valid(v):
			volta = _ponto_de_enrolar(rab, v)
		var w := modo.world.time * TAU * 2.2
		var lado := corpo.global_basis.x
		corpo.set("mao_e_alvo", gp + Vector3(0.0, -0.12, 0.0) - lado * 0.08)
		corpo.call("atualizar", volta + (lado * cos(w) + fr * sin(w)) * 0.1, gp + fr * 0.6 + Vector3(0.0, -0.3, 0.0), 0.0, dt)
		if _andador != null:
			corpo.call("andar", _andador.vel, dt)
		return true
	# puxando a rabiola da avoada, mão sobre mão
	if not (modo.rabiola_na_mao as Dictionary).is_empty():
		var ms := _maos_puxando_3p(corpo)
		corpo.set("mao_e_alvo", ms["e"])
		corpo.set("fecha_d", 1.15 * float(ms["gd"]))
		corpo.set("fecha_e", 1.15 * float(ms["ge"]))
		var av: Flyer = (modo.rabiola_na_mao as Dictionary).get("av")
		var olha: Vector3 = av.kite.position if av != null else tf * Vector3(0.0, 1.2, -5.0)
		corpo.call("atualizar", ms["d"], olha, 0.6, dt)
		return true
	# marimba: lata na esquerda, a direita na linha (gira a pedra, enrola)
	if _com_marimba:
		corpo.set("mao_e_alvo", _lata_pos())
		var yw := deg_to_rad(_olhar_yaw)
		var olha_m := corpo.global_position + Vector3(-sin(yw), 0.4, -cos(yw)) * 20.0 + Vector3(0.0, 1.6, 0.0)
		corpo.call("atualizar", _mao_da_marimba(), olha_m, 0.0, dt)
		return true
	# recarregando a carretilha
	if not _recarga.is_empty():
		var carr := tf * Vector3(-0.05, 1.02, -0.34)
		var w2 := float(_recarga["t"]) * TAU * 3.0
		corpo.set("mao_e_alvo", carr + corpo.global_basis.x * -0.05)
		corpo.call("atualizar", carr + (corpo.global_basis.x * cos(w2) + Vector3.UP * sin(w2)) * 0.07 + corpo.global_basis.x * 0.04, carr + fr * 2.0 + Vector3(0.0, -1.0, 0.0), 0.0, dt)
		return true
	return false


## Mão sobre mão em 3ª pessoa (no mundo): como `_maos_puxando`, a partir do
## peito do boneco e na direção da pipa.
func _maos_puxando_3p(corpo: Node3D, av_p: Flyer = null) -> Dictionary:
	var t := modo.world.time * PUXA_CICLOS
	var tf := corpo.global_transform
	var peito := tf * Vector3(0.0, 1.15, -0.15)
	var dir := -corpo.global_basis.z
	var rab: Dictionary = modo.rabiola_na_mao
	var av: Flyer = av_p if av_p != null else rab.get("av")   # D-331: também o xepeiro
	if av != null and av.kite != null and peito.distance_to(av.kite.position) > 0.3:
		dir = (av.kite.position - peito).normalized()
	var lado := corpo.global_basis.x
	var r := {}
	var pega := "d"
	for ld in ["d", "e"]:
		var sx := 1.0 if ld == "d" else -1.0
		var p := fmod(t + (0.0 if ld == "d" else 0.5), 1.0)
		var frente := peito + dir * 0.5 + lado * (sx * 0.05)
		var junto := tf * Vector3(sx * 0.18, 1.0, -0.22)
		var pos: Vector3
		var grip: float
		if p < PUXA_FECHA:
			pos = frente.lerp(junto, smoothstep(0.0, 1.0, p / PUXA_FECHA))
			grip = 1.0
			if p < PUXA_FECHA * 0.5:
				pega = ld
		else:
			var u := smoothstep(0.0, 1.0, (p - PUXA_FECHA) / (1.0 - PUXA_FECHA))
			pos = junto.lerp(frente, u) + (lado * (sx * 0.05) + Vector3.UP * 0.06) * sin(PI * u)
			grip = 0.3
		r[ld] = pos
		r["g" + ld] = grip
	r["pega"] = pega
	return r


# D-325: o tutorial da primeira vez (game/ui/tutorial.gd)
var _raiz_hud_tutorial: Control


func _criar_tutorial() -> void:
	if _raiz_hud_tutorial == null or (_tutorial != null and is_instance_valid(_tutorial)):
		return
	_tutorial = (load("res://game/ui/tutorial.gd") as GDScript).new(self)
	_raiz_hud_tutorial.add_child(_tutorial)
	_tutorial.visible = false
