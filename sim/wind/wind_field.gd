class_name WindField
extends RefCounted
## WindSystem: o vento do cenário.
##
## Determinístico: a mesma semente produz exatamente o mesmo vento, o que
## permite repetir experimentos, replays e testes de regressão.
## A velocidade cresce com a altura (perfil de potência) e pode ter
## turbulência suave e uma rajada em degrau.

const ALTURA_REFERENCIA := 10.0  ## m: "speed" vale a esta altura
const EXPOENTE_PERFIL := 0.14    ## perfil de vento em terreno aberto
const ALTURA_MINIMA := 0.5       ## m: evita vento zero colado no chão

var speed := 5.0                       ## m/s a 10 m de altura
var direction := Vector3(0.0, 0.0, -1.0)  ## para onde o vento sopra (horizontal)
var turbulence := 0.0                  ## intensidade relativa (0 = vento constante)
var gust_start := -1.0                 ## s; negativo = sem rajada
var gust_end := INF                    ## s
var gust_speed := 0.0                  ## m/s a 10 m durante a rajada

var _modes: Array = []  # cada modo: [direção: Vector3, omega: float, fase: float, número de onda: Vector3]
# D-187: os mesmos modos em vetores tipados (leitura rápida) e a parte que só
# depende do tempo (omega·t + fase) calculada uma vez por instante. As contas
# são as mesmas, na mesma ordem: o vento sai idêntico.
var _m_dir := PackedVector3Array()
var _m_k := PackedVector3Array()
var _m_omega := PackedFloat64Array()
var _m_fase := PackedFloat64Array()
var _arg_t := NAN
var _arg := PackedFloat64Array()


func _init(p_speed := 5.0, p_turbulence := 0.0, p_seed := 1) -> void:
	speed = p_speed
	turbulence = p_turbulence
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	for i in 3:
		var d := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 0.3), rng.randf_range(-1.0, 1.0))
		var omega := rng.randf_range(0.15, 0.9)
		var phase := rng.randf_range(0.0, TAU)
		var k := Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
		_modes.append([d, omega, phase, k])
		_m_dir.append(d)
		_m_k.append(k)
		_m_omega.append(omega)
		_m_fase.append(phase)
	_arg.resize(_m_omega.size())


## Rajada temporária (ou permanente, se duration for INF) a partir de start.
func set_gust(start: float, new_speed: float, duration := INF) -> void:
	gust_start = start
	gust_end = start + duration
	gust_speed = new_speed


func base_speed(t: float) -> float:
	if gust_start >= 0.0 and t >= gust_start and t < gust_end:
		return gust_speed
	return speed


## Velocidade do vento (m/s) no ponto pos, no instante t.
func sample(pos: Vector3, t: float) -> Vector3:
	var h := maxf(pos.y, ALTURA_MINIMA)
	var s := base_speed(t) * pow(h / ALTURA_REFERENCIA, EXPOENTE_PERFIL)
	var v := direction.normalized() * s
	if turbulence > 0.0:
		if t != _arg_t:
			for i in _m_omega.size():
				_arg[i] = _m_omega[i] * t + _m_fase[i]
			_arg_t = t
		var d := Vector3.ZERO
		for i in _m_dir.size():
			d += _m_dir[i] * sin(_arg[i] + _m_k[i].dot(pos))
		v += d * (turbulence * s / 1.7)
	return v
