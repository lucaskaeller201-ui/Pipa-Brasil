## D-222: as músicas do lobby (feitas pelo Lucas com IA).
##
## - Tocam só no lobby, em ordem sorteada a cada vez que o jogo abre; quando
##   uma acaba, entra a outra. Ao apertar Jogar, a música some aos poucos.
## - Volume baixo por padrão (fica embaixo dos sons do jogo) e com 4 níveis
##   nas Configurações (fica salvo).
## - Web (0.82.7): a música toca no NAVEGADOR, num elemento <audio> da página,
##   fora da memória do jogo (baixar e abrir a música dentro do jogo fazia o
##   Safari do iPhone fechar a página). O volume passa por um "ganho" do Web
##   Audio (no iPhone o volume do <audio> não muda). O iPhone só deixa tocar
##   depois de um toque na tela: a página liga a música no primeiro toque.
##   Os arquivos ficam ao lado da página (extras/musica), fora do pacote.
## - Android/Windows: AudioStreamPlayer com as músicas dentro do jogo.
extends Node

const PASTA := "extras/musica/"
const FAIXAS := ["musica_2.ogg", "musica_3_trap_funk.ogg"]
const NIVEIS := [0.0, 0.15, 0.3, 0.5]
const NOMES := ["Desligada", "Baixa", "Média", "Alta"]
const NIVEL_PADRAO := 2   # "Média": baixinha, atrás dos sons da pipa
const FADE := 1.5         # segundos para sumir/voltar

## Código da página (web): cria window.pbMusica uma vez só.
const JS_MUSICA := """
if (!window.pbMusica) { window.pbMusica = (function () {
	var base = location.href.split('#')[0].split('?')[0].replace(/[^\\/]*$/, '');
	var a = new Audio(); a.preload = 'auto'; a.setAttribute('playsinline', '');
	var ctx = null, g = null, lista = [], i = 0, ligada = false, vol = 0;
	function fonte() { if (lista.length) { a.src = base + 'extras/musica/' + lista[i]; } }
	a.addEventListener('ended', function () { i = (i + 1) % lista.length; fonte(); if (ligada) { a.play().catch(function () {}); } });
	function aplicar() { if (g) { g.gain.value = vol; } else { a.volume = Math.max(0, Math.min(1, vol)); } }
	function toque() {
		if (!ctx) { try { var C = window.AudioContext || window.webkitAudioContext; ctx = new C(); g = ctx.createGain(); ctx.createMediaElementSource(a).connect(g); g.connect(ctx.destination); aplicar(); } catch (e) { ctx = null; g = null; } }
		if (ctx && ctx.state !== 'running') { ctx.resume(); }
		if (ligada && a.paused && lista.length) { a.play().catch(function () {}); }
	}
	['touchend', 'pointerup', 'mouseup', 'keydown'].forEach(function (ev) { document.addEventListener(ev, toque, true); });
	return {
		iniciar: function (l, primeira) { lista = l; i = primeira; fonte(); },
		volume: function (v) { vol = v; aplicar(); },
		ligar: function (s) { ligada = s; if (s) { if (ctx && ctx.state !== 'running') { ctx.resume(); } if (ctx && lista.length && a.paused) { a.play().catch(function () {}); } } else { a.pause(); if (ctx && ctx.state === 'running') { ctx.suspend(); } } }
	};
})(); }
"""

## A ordem e a posição sobrevivem ao "Voltar ao lobby" (a cena recomeça).
static var _ordem: Array = []
static var _posicao := -1

var nivel := NIVEL_PADRAO
var tocando_no_lobby := true
var _web := false
var _player: AudioStreamPlayer
var _ganho := 0.0          # 0..1, para o fade
var _ultimo_vol := -1.0    # web: só avisa a página quando muda
var _ligada_web := false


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
	_web = OS.has_feature("web")
	_posicao = (_posicao + 1) % _ordem.size()
	if _web:
		JavaScriptBridge.eval(JS_MUSICA, true)
		JavaScriptBridge.eval("window.pbMusica.iniciar(%s, %d)" % [JSON.stringify(_ordem), _posicao], true)
		return
	_player = AudioStreamPlayer.new()
	_player.name = "Player"
	_player.volume_db = -80.0
	add_child(_player)
	_player.finished.connect(_proxima)
	_carregar()


func volume() -> float:
	return float(NIVEIS[clampi(nivel, 0, NIVEIS.size() - 1)])


func faixa_atual() -> String:
	return String(_ordem[_posicao]) if _posicao >= 0 and _posicao < _ordem.size() else ""


func _proxima() -> void:
	_posicao = (_posicao + 1) % _ordem.size()
	_carregar()


func _carregar() -> void:
	var s: Variant = load("res://" + PASTA + faixa_atual())
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = false
	if s is AudioStream:
		_player.stream = s
		if volume() > 0.0:
			_player.play()


func _process(delta: float) -> void:
	var alvo := 1.0 if tocando_no_lobby else 0.0
	_ganho = move_toward(_ganho, alvo, delta / FADE)
	var v := volume() * _ganho
	if _web:
		var ligar := v > 0.001 or (tocando_no_lobby and volume() > 0.0)
		if absf(v - _ultimo_vol) > 0.004 or (v == 0.0 and _ultimo_vol != 0.0):
			_ultimo_vol = v
			JavaScriptBridge.eval("window.pbMusica.volume(%.3f)" % v, true)
		if ligar != _ligada_web:
			_ligada_web = ligar
			JavaScriptBridge.eval("window.pbMusica.ligar(%s)" % ("true" if ligar else "false"), true)
		return
	if v <= 0.001:
		_player.volume_db = -80.0
		if _player.playing and _ganho <= 0.0:
			_player.stream_paused = true
	else:
		_player.volume_db = linear_to_db(v)
		if _player.stream != null:
			_player.stream_paused = false
			if not _player.playing:
				_player.play()


func trocar_nivel() -> void:
	nivel = (nivel + 1) % NIVEIS.size()
