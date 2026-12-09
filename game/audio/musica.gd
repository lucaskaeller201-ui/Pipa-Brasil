## D-222: as músicas do lobby (feitas pelo Lucas com IA).
##
## - Tocam só no lobby, em ordem sorteada a cada vez que o jogo abre; quando
##   uma acaba, entra a outra. Ao apertar Jogar, a música some aos poucos.
## - Volume baixo por padrão (fica embaixo dos sons do jogo) e com 4 níveis
##   nas Configurações (fica salvo).
## - Na web as músicas NÃO vão dentro do pacote do jogo (ele já está no limite
##   do iPhone): ficam ao lado da página (pasta extras/musica) e são baixadas
##   em segundo plano, uma de cada vez, só quando vão tocar.
extends Node

const PASTA := "extras/musica/"
const FAIXAS := ["musica_2.ogg", "musica_3_trap_funk.ogg"]
const NIVEIS := [0.0, 0.15, 0.3, 0.5]
const NOMES := ["Desligada", "Baixa", "Média", "Alta"]
const NIVEL_PADRAO := 2   # "Média": baixinha, atrás dos sons da pipa
const FADE := 1.5         # segundos para sumir/voltar

## A ordem e a posição sobrevivem ao "Voltar ao lobby" (a cena recomeça).
static var _ordem: Array = []
static var _posicao := -1

var nivel := NIVEL_PADRAO
var tocando_no_lobby := true
var _player: AudioStreamPlayer
var _ganho := 0.0          # 0..1, para o fade
var _baixando := false
var _http: HTTPRequest
var _cache := {}           # nome -> AudioStream (já baixada)


static func sortear_ordem(rng: RandomNumberGenerator) -> Array:
	var o: Array = FAIXAS.duplicate()
	for i in range(o.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = o[i]
		o[i] = o[j]
		o[j] = t
	return o


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _ordem.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		_ordem = sortear_ordem(rng)
	_player = AudioStreamPlayer.new()
	_player.name = "Player"
	_player.volume_db = -80.0
	add_child(_player)
	_player.finished.connect(_proxima)
	if OS.has_feature("web"):
		_http = HTTPRequest.new()
		add_child(_http)
		_http.request_completed.connect(_baixou)
	_proxima()


func volume() -> float:
	return float(NIVEIS[clampi(nivel, 0, NIVEIS.size() - 1)])


func faixa_atual() -> String:
	return String(_ordem[_posicao]) if _posicao >= 0 and _posicao < _ordem.size() else ""


func _proxima() -> void:
	_posicao = (_posicao + 1) % _ordem.size()
	_player.stream = null   # não repete a anterior enquanto a próxima baixa
	_carregar(faixa_atual())


func _carregar(nome: String) -> void:
	if _cache.has(nome):
		_tocar(_cache[nome])
		return
	if _http == null:
		var s: Variant = load("res://" + PASTA + nome)
		if s is AudioStream:
			_cache[nome] = s
			_tocar(s)
		return
	if _baixando:
		return
	_baixando = true
	var base := String(JavaScriptBridge.eval("location.href.split('#')[0].split('?')[0].replace(/[^\\/]*$/, '')", true))
	if _http.request(base + PASTA + nome) != OK:
		_baixando = false


func _baixou(resultado: int, codigo: int, _cab: PackedStringArray, corpo: PackedByteArray) -> void:
	_baixando = false
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200 or corpo.is_empty():
		return   # sem música (sem internet etc.): o jogo segue normal
	var s := AudioStreamOggVorbis.load_from_buffer(corpo)
	if s == null:
		return
	var nome := faixa_atual()
	_cache.clear()   # guarda só a que está tocando (memória do iPhone)
	_cache[nome] = s
	_tocar(s)


func _tocar(s: AudioStream) -> void:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = false
	_player.stream = s
	_ganho = 0.0
	if volume() > 0.0:
		_player.play()


func _process(delta: float) -> void:
	var alvo := 1.0 if tocando_no_lobby else 0.0
	_ganho = move_toward(_ganho, alvo, delta / FADE)
	var v := volume() * _ganho
	if v <= 0.001:
		_player.volume_db = -80.0
		if _player.playing and (not tocando_no_lobby or volume() <= 0.0) and _ganho <= 0.0:
			_player.stream_paused = true
	else:
		_player.volume_db = linear_to_db(v)
		if _player.stream != null:
			_player.stream_paused = false
			if not _player.playing:
				_player.play()


func trocar_nivel() -> void:
	nivel = (nivel + 1) % NIVEIS.size()
