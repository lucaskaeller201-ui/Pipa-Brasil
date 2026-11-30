extends Node
## D-145: sons do jogo (só tocar; a física não sabe que eles existem).
## Todos os arquivos estão em assets/sons/ (feitos por síntese no projeto —
## tools/sons/gerar_sons.py — domínio público; as vozes das conversas vêm do
## Piper, ver assets/sons/vozes/LEIA-ME.txt).
##
## Toques de um tiro (interface, passos, pássaros, estalos) saem de um grupo
## pequeno de tocadores reaproveitados; os sons contínuos (vento, folhas, linha,
## motores) são laços com volume e tom ajustados a cada quadro.

const PASTA := "res://assets/sons/"
const TOCADORES_2D := 8
const TOCADORES_3D := 10

var volume_geral := 1.0   ## 0..1 (configurações)
var _cache := {}
var _p2: Array = []
var _p3: Array = []
var _i2 := 0
var _i3 := 0
var _lacos := {}


func _ready() -> void:
	for i in TOCADORES_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_p2.append(p)
	for i in TOCADORES_3D:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 4.0
		p.max_distance = 60.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_p3.append(p)


func som(nome: String) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var caminho := PASTA + nome + ".ogg"
	var st: AudioStream = null
	if ResourceLoader.exists(caminho):
		st = load(caminho)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = nome.ends_with("_loop")
	_cache[nome] = st
	return st


func _db(vol: float) -> float:
	return linear_to_db(maxf(vol * volume_geral, 0.0001))


## Toca um som sem posição (interface, coisas do próprio pipeiro).
func tocar(nome: String, vol := 1.0, tom := 1.0) -> void:
	var st := som(nome)
	if st == null or volume_geral <= 0.0:
		return
	var p: AudioStreamPlayer = _p2[_i2]
	_i2 = (_i2 + 1) % _p2.size()
	p.stream = st
	p.volume_db = _db(vol)
	p.pitch_scale = tom
	p.play()


## Toca um som num ponto do mundo (some com a distância).
func tocar_em(nome: String, pos: Vector3, vol := 1.0, tom := 1.0, alcance := 40.0) -> void:
	var st := som(nome)
	if st == null or volume_geral <= 0.0:
		return
	var p: AudioStreamPlayer3D = _p3[_i3]
	_i3 = (_i3 + 1) % _p3.size()
	p.stream = st
	p.volume_db = _db(vol)
	p.pitch_scale = tom
	p.max_distance = alcance
	p.global_position = pos
	p.play()


## Som contínuo sem posição: liga/desliga sozinho pelo volume (0 = parado).
func laco(chave: String, nome: String, vol: float, tom := 1.0, suave := 6.0, delta := 0.016) -> void:
	var p: AudioStreamPlayer = _lacos.get(chave)
	if p == null:
		var st := som(nome)
		if st == null:
			return
		p = AudioStreamPlayer.new()
		p.stream = st
		p.volume_db = -80.0
		add_child(p)
		_lacos[chave] = p
		p.set_meta("vol", 0.0)
	var atual: float = p.get_meta("vol")
	atual = lerpf(atual, vol * volume_geral, 1.0 - exp(-suave * delta))
	p.set_meta("vol", atual)
	p.pitch_scale = clampf(tom, 0.3, 3.0)
	if atual < 0.003:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(atual)
	if not p.playing:
		# começa num ponto qualquer do laço (vários laços iguais não ficam em fase)
		p.play(randf() * maxf(p.stream.get_length() - 0.1, 0.0))


## Som contínuo preso a um nó do mundo (motor de um veículo, por exemplo).
func laco_3d(chave: Variant, nome: String, pai: Node3D, vol: float, tom := 1.0, alcance := 35.0, delta := 0.016) -> void:
	var p: AudioStreamPlayer3D = _lacos.get(chave)
	if p == null or not is_instance_valid(p):
		var st := som(nome)
		if st == null or pai == null:
			return
		p = AudioStreamPlayer3D.new()
		p.stream = st
		p.unit_size = 3.0
		p.max_distance = alcance
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.set_meta("vol", 0.0)
		pai.add_child(p)
		_lacos[chave] = p
	var atual: float = p.get_meta("vol")
	atual = lerpf(atual, vol * volume_geral, 1.0 - exp(-5.0 * delta))
	p.set_meta("vol", atual)
	p.pitch_scale = clampf(tom, 0.3, 3.0)
	if atual < 0.003:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(atual)
	if not p.playing:
		p.play(randf() * maxf(p.stream.get_length() - 0.1, 0.0))


## Para todos os laços (pausa, menu).
func calar_lacos() -> void:
	for k in _lacos:
		var p: Node = _lacos[k]
		if is_instance_valid(p):
			p.call("stop")
			p.set_meta("vol", 0.0)
