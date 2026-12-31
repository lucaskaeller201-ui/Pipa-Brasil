class_name Oceano
extends MeshInstance3D
## D-358: o mar da praia. A malha tem pontos juntinhos perto da areia (a
## ondulação sobe e quebra de verdade) e vai abrindo para o horizonte, até
## 20 km (a água encontra o céu, sem faixa vazia). O material (agua.gdshader)
## reflete a mesma foto do céu que está no fundo: esta classe copia do céu e do
## sol os valores que mudam com a hora, a cada OLHAR_CEU segundos.

const BEIRA := -95.0            ## z da beira da areia (igual ao chão)
const OLHAR_CEU := 0.25         ## s entre as cópias da luz e do céu
const LARGURA_PERTO := 160.0    ## m para cada lado com pontos juntos
const ALTURA := 0.05            ## m: nível da água (acima da areia, que é y = 0)

var _sol: DirectionalLight3D
var _mundo: WorldEnvironment
var _t := 0.0
var _mat: ShaderMaterial


static func criar(pai: Node3D, sol: DirectionalLight3D, mundo: WorldEnvironment, detalhe: int) -> Oceano:
	var o := Oceano.new()
	o.name = "Mar"
	o._sol = sol
	o._mundo = mundo
	o.mesh = malha(detalhe)
	o.position = Vector3(0.0, ALTURA, 0.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/agua.gdshader")
	m.set_shader_parameter("beira", BEIRA)
	m.set_shader_parameter("detalhe", float(detalhe))
	if ResourceLoader.exists("res://assets/texturas/areia_cor.jpg"):
		m.set_shader_parameter("areia_foto", load("res://assets/texturas/areia_cor.jpg"))
	o._mat = m
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin = 8.0   # a beira sobe na areia e as ondas sobem
	pai.add_child(o)
	o.copiar_luz()
	return o


## Pontos ao longo da praia (x) e mar adentro (z). Perto da areia: a cada
## 0,75 m mar adentro (a onda tem frente íngreme) e 2,5 m ao longo da praia; longe,
## cada vez mais abertos. detalhe 0 (Leve): metade dos pontos.
static func malha(detalhe: int) -> ArrayMesh:
	var passo_x := 2.5 if detalhe >= 1 else 3.5
	var passo_z := 0.75 if detalhe >= 1 else 1.1
	var xs: Array[float] = []
	var x := -LARGURA_PERTO
	while x <= LARGURA_PERTO + 0.01:
		xs.append(x)
		x += passo_x
	# para os lados: cada vez mais aberto, até 20 km
	var lado := LARGURA_PERTO
	var p := passo_x * 2.0
	while lado < 20000.0:
		lado += p
		p *= 1.35
		xs.append(minf(lado, 20000.0))
		xs.push_front(-minf(lado, 20000.0))
	var ds: Array[float] = [0.0]
	var d := 0.0
	while d < 26.0:   # a onda cresce e quebra nos primeiros ~15 m
		d += passo_z
		ds.append(d)
	var pz := passo_z
	while d < 20000.0:
		pz = minf(pz * 1.15, 40.0) if d < 200.0 else pz * 1.35
		d += pz
		ds.append(minf(d, 20000.0))
	var nx := xs.size()
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	vs.resize(nx * ds.size())
	uvs.resize(vs.size())
	for j in ds.size():
		for i in nx:
			vs[j * nx + i] = Vector3(xs[i], 0.0, BEIRA - ds[j])
			uvs[j * nx + i] = Vector2(xs[i], ds[j])
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	ns.fill(Vector3.UP)
	var idx := PackedInt32Array()
	for j in ds.size() - 1:
		for i in nx - 1:
			var k := j * nx + i
			# horário visto de cima (a face da frente)
			idx.append_array([k, k + nx, k + 1, k + 1, k + nx, k + nx + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-20000.0, -1.0, BEIRA - 20000.0), Vector3(40000.0, 3.0, 20000.0 + 8.0))
	return m


func _process(delta: float) -> void:
	_t += delta
	if _t < OLHAR_CEU:
		return
	_t = 0.0
	copiar_luz()


## Copia do sol e do céu (que mudam com a hora, a chuva e a noite) o que o
## material da água precisa para refletir o mesmo céu e o mesmo sol.
func copiar_luz() -> void:
	if _mat == null:
		return
	if is_instance_valid(_sol):
		var para_sol := _sol.global_transform.basis.z.normalized()
		_mat.set_shader_parameter("sol_dir", para_sol)
		var c := _sol.light_color
		var f := _sol.light_energy if _sol.visible else 0.0
		_mat.set_shader_parameter("sol_cor", Vector3(c.r, c.g, c.b) * f)
	if not is_instance_valid(_mundo) or _mundo.environment == null:
		return
	var env := _mundo.environment
	_mat.set_shader_parameter("nevoa_d", env.fog_density if env.fog_enabled else 0.0)
	var B = load("res://game/world/bairro.gd")
	var ilhas: Array = B.ilhas
	if not ilhas.is_empty():
		var v4 := PackedVector4Array()
		for k in 4:
			v4.append(ilhas[k] if k < ilhas.size() else Vector4.ZERO)
		_mat.set_shader_parameter("ilhas", v4)
		var alts: Array = B.ilhas_alt
		var a4 := Vector4.ZERO
		for k in mini(alts.size(), 4):
			a4[k] = float(alts[k])
		_mat.set_shader_parameter("ilhas_alt", a4)
	var ceu_m: Material = env.sky.sky_material if env.sky != null else null
	var sm := ceu_m as ShaderMaterial
	if sm == null:
		_mat.set_shader_parameter("usa_foto", 0.0)
		return
	var foto: Variant = sm.get_shader_parameter("foto")
	if foto is Texture2D:
		_mat.set_shader_parameter("usa_foto", 1.0)
		_mat.set_shader_parameter("ceu_foto", foto)
		for nome in ["foto_sol_u", "energia", "mistura", "escurecer", "tempestade"]:
			var v: Variant = sm.get_shader_parameter(nome)
			if v != null:
				_mat.set_shader_parameter(nome, v)
		var fb: Variant = sm.get_shader_parameter("foto_b")
		if fb is Texture2D:
			_mat.set_shader_parameter("ceu_foto_b", fb)
			_mat.set_shader_parameter("foto_sol_u_b", sm.get_shader_parameter("foto_sol_u_b"))
			_mat.set_shader_parameter("energia_b", sm.get_shader_parameter("energia_b"))
		var cn: Variant = sm.get_shader_parameter("cor_noite")
		if cn != null:
			_mat.set_shader_parameter("cor_noite", cn)
		_mat.set_shader_parameter("noite", 0.0)
	else:
		# céu desenhado (a noite): cores do alto e do horizonte
		_mat.set_shader_parameter("usa_foto", 0.0)
		for par in [["topo", "ceu_topo"], ["horizonte", "ceu_horizonte"], ["tempestade", "tempestade"], ["noite", "noite"]]:
			var v2: Variant = sm.get_shader_parameter(par[0])
			if v2 != null:
				_mat.set_shader_parameter(par[1], v2)
