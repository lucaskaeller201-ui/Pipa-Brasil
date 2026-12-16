extends Node
## D-235: dia e noite passando sozinhos, como na vida real (pedido do Lucas:
## em vez de escolher manhã, meio-dia, pôr do sol ou noite, o tempo passa).
## Uma volta inteira leva 16 minutos: manhã 4, meio-dia 4, pôr do sol 3 e
## noite 5. Cada troca leva 40 s e acontece aos poucos:
## - entre duas horas de dia, a foto do céu da próxima hora entra por cima
##   (mistura) e a luz, o sol, a névoa e a exposição andam juntos;
## - para a noite, o céu de foto escurece até o azul da noite, troca pelo céu
##   da noite (estrelas e lua) no escuro, e as luzes da rua acendem;
## - ao amanhecer, o contrário.
## Só muda o que se vê (céu, luz, cor); a física, o vento e os bots não mudam.

const Ambiente := preload("res://game/world/ambiente.gd")
const Bairro := preload("res://game/world/bairro.gd")

const ORDEM := ["manha", "meio_dia", "por_do_sol", "noite"]
const DURACAO := {"manha": 240.0, "meio_dia": 240.0, "por_do_sol": 180.0, "noite": 300.0}
const TRANSICAO := 40.0

var we: WorldEnvironment
var sol: DirectionalLight3D
var cenario: Node3D
var hora := "manha"
var t := 0.0          ## s desde o começo da hora atual
var velocidade := 1.0 ## os testes aceleram
var _a := {}
var _b := {}
var _trocou := false


func comecar(we_: WorldEnvironment, sol_: DirectionalLight3D, cenario_: Node3D, hora_inicial: String, t_inicial := 0.0) -> void:
	we = we_
	sol = sol_
	cenario = cenario_
	hora = hora_inicial
	t = t_inicial
	_a = {"env": we.environment, "vals": _valores_env(we.environment, Ambiente.HORAS[hora], hora)}
	_b = {}


func proxima() -> String:
	return String(ORDEM[(ORDEM.find(hora) + 1) % ORDEM.size()])


## Duração de uma volta inteira (s).
static func volta() -> float:
	var s := 0.0
	for h in ORDEM:
		s += float(DURACAO[h])
	return s


func _valores_env(env: Environment, h: Dictionary, hr := "") -> Dictionary:
	return {"exp": env.tonemap_exposure, "amb_e": env.ambient_light_energy, "amb_c": env.ambient_light_color,
		"amb_s": env.ambient_light_sky_contribution, "fog_c": env.fog_light_color, "fog_d": env.fog_density,
		"sol_c": h["sol_cor"], "sol_f": float(h["sol_forca"]), "sombra": float(Ambiente.SOMBRA.get(hr, 0.85)),
		"sol_q": Basis.from_euler((h["sol_rot"] as Vector3) * (PI / 180.0)).get_rotation_quaternion()}


func _process(delta: float) -> void:
	passo(delta)


func passo(delta: float) -> void:
	if we == null or sol == null:
		return
	t += delta * velocidade
	var dur: float = DURACAO[hora]
	var ini := dur - TRANSICAO
	if t < ini:
		return
	if _b.is_empty():
		var luz := Ambiente.luz_da_hora(proxima())
		_b = {"env": luz["env"], "vals": _valores_env(luz["env"], luz["h"], proxima())}
		_trocou = false
		_preparar_ceu()
	var k := clampf((t - ini) / TRANSICAO, 0.0, 1.0)
	_misturar(k)
	if t >= dur:
		_terminar()


func _mat(env: Environment) -> ShaderMaterial:
	if env == null or env.sky == null:
		return null
	var m := env.sky.sky_material as ShaderMaterial
	return m if m != null and m.shader != null and m.shader.resource_path.ends_with("ceu_foto.gdshader") else null


func _preparar_ceu() -> void:
	var ma := _mat(_a["env"])
	var mb := _mat(_b["env"])
	if ma != null and mb != null:
		ma.set_shader_parameter("foto_b", mb.get_shader_parameter("foto"))
		ma.set_shader_parameter("foto_sol_u_b", mb.get_shader_parameter("foto_sol_u"))
		ma.set_shader_parameter("energia_b", mb.get_shader_parameter("energia"))
		_b["crep_a"] = ma.get_shader_parameter("crepusculo")
		_b["crep_b"] = mb.get_shader_parameter("crepusculo")
		_b["baixo_a"] = ma.get_shader_parameter("cor_baixo")
		_b["baixo_b"] = mb.get_shader_parameter("cor_baixo")


func _misturar(k: float) -> void:
	var noite := hora == "noite" or proxima() == "noite"
	var ma := _mat(_a["env"])
	var mb := _mat(_b["env"])
	var ks := smoothstep(0.0, 1.0, k)
	if not noite:
		if ma != null and mb != null:
			ma.set_shader_parameter("mistura", ks)
			var ca: Variant = _b.get("crep_a")
			var cb: Variant = _b.get("crep_b")
			if ca is Vector4 and cb is Vector4:
				ma.set_shader_parameter("crepusculo", (ca as Vector4).lerp(cb as Vector4, ks))
			var ba: Variant = _b.get("baixo_a")
			var bb: Variant = _b.get("baixo_b")
			if ba is Color and bb is Color:
				ma.set_shader_parameter("cor_baixo", (ba as Color).lerp(bb as Color, ks))
	elif proxima() == "noite":
		# escurece a foto até o azul da noite; no meio troca pelo céu da noite
		if ma != null:
			ma.set_shader_parameter("escurecer", clampf(k / 0.5, 0.0, 1.0))
		if k >= 0.5 and not _trocou:
			_trocar_env(true)
	else:
		# amanhecendo: o céu da noite até o meio; depois a foto da manhã clareando
		if k >= 0.5 and not _trocou:
			_trocar_env(false)
		if mb != null:
			mb.set_shader_parameter("escurecer", 1.0 - clampf((k - 0.5) / 0.5, 0.0, 1.0))
	_aplicar_valores(ks)


func _trocar_env(acender: bool) -> void:
	_trocou = true
	we.environment = _b["env"]
	if cenario != null:
		Bairro.acender_noite(cenario, acender)


func _aplicar_valores(k: float) -> void:
	var a: Dictionary = _a["vals"]
	var b: Dictionary = _b["vals"]
	var env := we.environment
	env.tonemap_exposure = lerpf(a["exp"], b["exp"], k)
	env.ambient_light_energy = lerpf(a["amb_e"], b["amb_e"], k)
	env.ambient_light_color = (a["amb_c"] as Color).lerp(b["amb_c"], k)
	env.ambient_light_sky_contribution = lerpf(a["amb_s"], b["amb_s"], k)
	env.fog_light_color = (a["fog_c"] as Color).lerp(b["fog_c"], k)
	env.fog_density = lerpf(a["fog_d"], b["fog_d"], k)
	sol.light_color = (a["sol_c"] as Color).lerp(b["sol_c"], k)
	sol.light_energy = lerpf(a["sol_f"], b["sol_f"], k)
	sol.shadow_opacity = lerpf(float(a.get("sombra", 0.85)), float(b.get("sombra", 0.85)), k)   # D-266
	var q := (a["sol_q"] as Quaternion).slerp(b["sol_q"], k)
	sol.basis = Basis(q)


func _terminar() -> void:
	if not _trocou:
		we.environment = _b["env"]
	_aplicar_valores(1.0)
	var ma := _mat(_a["env"])
	if ma != null:
		ma.set_shader_parameter("mistura", 0.0)
		ma.set_shader_parameter("escurecer", 0.0)
	var mb := _mat(_b["env"])
	if mb != null:
		mb.set_shader_parameter("escurecer", 0.0)
	t -= float(DURACAO[hora])
	hora = proxima()
	_a = _b
	_b = {}
