extends SceneTree
## Uso: xvfb-run godot --path . --rendering-method gl_compatibility \
##   --script res://tools/medir_desenho.gd -- --celular --mapa=praia
## Perfil do desenho (proxy da placa do celular): com o desenho por software
## (llvmpipe), o tempo de cada quadro é quase todo pintar pontos. Liga/desliga
## partes da cena e mede quanto o quadro cai.
var raiz: Node
var q := 0
var etapa := -1
var t0 := 0
var medidas := []
var desfazer: Callable
const N := 40
var testes := []
func _initialize() -> void:
	raiz = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(raiz)
func _amb() -> Environment:
	var we := raiz.find_children("*", "WorldEnvironment", true, false)
	return (we[0] as WorldEnvironment).environment if not we.is_empty() else null
func _sol() -> DirectionalLight3D:
	var s := raiz.find_children("*", "DirectionalLight3D", true, false)
	return s[0] if not s.is_empty() else null
func _ocultar(nome: String) -> Callable:
	var n := raiz.find_child(nome, true, false)
	if n == null:
		return func(): pass
	(n as Node3D).visible = false
	return func(): (n as Node3D).visible = true
func _montar() -> void:
	testes = [
		["base", func(): return func(): pass],
		["sem sombra do sol", func():
			var s := _sol(); s.shadow_enabled = false
			return func(): s.shadow_enabled = true],
		["céu cor lisa", func():
			var e := _amb(); var m := e.background_mode; e.background_mode = Environment.BG_COLOR
			return func(): e.background_mode = m],
		["sem ajuste de cor", func():
			var e := _amb(); e.adjustment_enabled = false
			return func(): e.adjustment_enabled = true],
		["sem névoa", func():
			var e := _amb(); var f := e.fog_enabled; e.fog_enabled = false
			return func(): e.fog_enabled = f],
		["sem tonemap", func():
			var e := _amb(); var t := e.tonemap_mode; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			return func(): e.tonemap_mode = t],
		["sem bairro", func(): return _ocultar("Bairro")],
		["sem natureza", func(): return _ocultar("Natureza")],
		["sem trânsito", func(): return _ocultar("Trafego")],
		["sem mãos", func(): return _ocultar("Maos")],
		["sem carretilha", func(): return _ocultar("Carretilha3D")],
		["3D a 0,5", func():
			var vp := root.get_viewport(); var s := vp.scaling_3d_scale; vp.scaling_3d_scale = 0.5
			return func(): vp.scaling_3d_scale = s],
	]
func _process(_d: float) -> bool:
	q += 1
	if q == 3:
		raiz.call("_jogar")
	if q < 150:
		return false
	if q == 150:
		_montar()
		etapa = 0
		desfazer = testes[0][1].call()
		t0 = Time.get_ticks_usec()
		return false
	var k := (q - 150) % (N + 5)
	if k == 5:
		t0 = Time.get_ticks_usec()
	if k == N + 4:
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (N - 1)
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		print("PERFIL %-22s %6.1f ms/quadro  %d desenhos" % [testes[etapa][0], ms, d])
		desfazer.call()
		etapa += 1
		if etapa >= testes.size():
			return true
		desfazer = testes[etapa][1].call()
	return false
