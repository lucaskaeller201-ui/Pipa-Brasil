extends Node3D
## D-204: carretilha 3D (como as das fotos do Lucas): duas laterais
## estampadas com o anel de furos, a linha enrolada no meio (na cor da sua
## linha), aro e manivela. Fica na mão esquerda em primeira pessoa e vai para
## o chão quando o pipeiro dá o nó. Só desenho.
##
## O eixo da carretilha é o X local; `giro` gira as laterais e a linha.

const RAIO := 0.134        ## D-227: 0,12 → 0,134 (o Lucas: um pouco maior). m: raio das laterais (D-207: maior, como na foto do Lucas)
const LARGURA := 0.115     ## D-227: 0,105 → 0,115. m: distância entre as laterais (D-213: carretel mais largo, como as de verdade)
const CABO := 0.1         ## m: o cabo atrás, onde a mão esquerda segura (D-207)
const RAIO_LINHA := 0.128  ## D-227: 0,106 → 0,119; D-352: 0,128 (o Lucas: cheia tem que "quase encher a lateral", não chegar na borda). m: a linha enrolada
const ESPESSURA := 0.005

var _gira: Node3D
var _mat_linha: ShaderMaterial
var _cil_linha: CylinderMesh   ## D-309: a linha enrolada (o raio muda com o quanto tem)
const RAIO_MIOLO := 0.03       ## D-309: m, o carretel vazio
var giro := 0.0:
	set(v):
		giro = v
		if _gira != null:
			_gira.rotation.x = v


static func lateral_de(modelo: int) -> String:
	return "res://assets/carretilhas/lateral_%d.png" % clampi(modelo, 0, 7)   # D-291: 6 desenhos; D-333: + Dragão Imperial e Fênix Cósmica


func _init(modelo := 0, cor_linha := Color(0.9, 0.9, 0.9)) -> void:
	_gira = Node3D.new()
	_gira.name = "Gira"
	add_child(_gira)
	var tex: Texture2D = load(lateral_de(modelo)) if ResourceLoader.exists(lateral_de(modelo)) else null
	var mat_lat := StandardMaterial3D.new()
	mat_lat.albedo_texture = tex
	mat_lat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_lat.alpha_scissor_threshold = 0.5
	mat_lat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_lat.roughness = 0.25
	mat_lat.metallic_specular = 0.8
	for lado in [-1.0, 1.0]:
		var disco := MeshInstance3D.new()
		disco.mesh = _disco(RAIO)
		disco.material_override = mat_lat
		disco.position = Vector3(lado * LARGURA * 0.5, 0.0, 0.0)
		disco.rotation = Vector3(0.0, 0.0 if lado > 0.0 else PI, 0.0)
		disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gira.add_child(disco)
		# aro de metal em volta
		var aro := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = RAIO
		c.bottom_radius = RAIO
		c.height = ESPESSURA
		c.radial_segments = 32
		c.cap_top = false
		c.cap_bottom = false
		aro.mesh = c
		var ma := StandardMaterial3D.new()
		ma.albedo_color = Color(0.22, 0.22, 0.26)
		ma.metallic = 0.7
		ma.roughness = 0.35
		ma.cull_mode = BaseMaterial3D.CULL_DISABLED
		aro.material_override = ma
		aro.rotation = Vector3(0.0, 0.0, PI * 0.5)
		aro.position = disco.position
		_gira.add_child(aro)
	# a linha enrolada
	var linha := MeshInstance3D.new()
	var cl := CylinderMesh.new()
	cl.top_radius = RAIO_LINHA
	cl.bottom_radius = RAIO_LINHA
	cl.height = LARGURA - 0.004
	cl.radial_segments = 28
	linha.mesh = cl
	_cil_linha = cl
	# D-209: fios finos, áspera, com pontinhos brilhantes (shader)
	_mat_linha = ShaderMaterial.new()
	_mat_linha.shader = preload("res://game/views/shaders/linha_enrolada.gdshader")
	_mat_linha.set_shader_parameter("cor", cor_linha)
	linha.material_override = _mat_linha
	linha.rotation = Vector3(0.0, 0.0, PI * 0.5)
	_gira.add_child(linha)
	# o miolo de metal (D-206: a mão segura a carretilha pela borda, por trás,
	# como na foto do Lucas; sem cabo)
	# D-207: o cabo saindo da lateral de trás (a mão esquerda segura por trás)
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.12, 0.12, 0.14)
	mc.roughness = 0.45
	var cabo := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.015
	cc.bottom_radius = 0.017
	cc.height = CABO
	cc.radial_segments = 16
	cabo.mesh = cc
	cabo.material_override = mc
	cabo.rotation = Vector3(0.0, 0.0, PI * 0.5)
	cabo.position = Vector3(-(LARGURA * 0.5 + CABO * 0.5), 0.0, 0.0)
	cabo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cabo)
	var eixo := MeshInstance3D.new()
	var ce := CylinderMesh.new()
	ce.top_radius = 0.012
	ce.bottom_radius = 0.012
	ce.height = LARGURA + 0.014
	ce.radial_segments = 16
	eixo.mesh = ce
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.75, 0.76, 0.8)
	mm.metallic = 0.85
	mm.roughness = 0.25
	eixo.material_override = mm
	eixo.rotation = Vector3(0.0, 0.0, PI * 0.5)
	add_child(eixo)
	_sem_sombra(self)


## D-211: nenhuma peça faz sombra (cada peça com sombra é desenhada de novo
## no mapa de sombra a cada quadro; colada na câmera ela quase não aparece)
func _sem_sombra(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sem_sombra(c)


func mudar_linha(cor: Color, cores: Array = []) -> void:
	if _mat_linha != null:
		_mat_linha.set_shader_parameter("cor", cores[0] if cores.size() > 1 else cor)
		_mat_linha.set_shader_parameter("n_cores", mini(cores.size(), 3) if cores.size() > 1 else 1)
		if cores.size() > 1:
			_mat_linha.set_shader_parameter("cor2", cores[1])
			_mat_linha.set_shader_parameter("cor3", cores[2] if cores.size() > 2 else cores[0])


## D-309: as voltas da linha que está na carretilha (Bobina.desenho()): a
## camada de cima volta por volta, a de baixo ao lado, e o tanto de linha
## (a carretilha esvazia mandando linha e enche recolhendo).
func mostrar_bobina(d: Dictionary) -> void:
	if _mat_linha == null:
		return
	mudar_linha(d["cor"], d["cores"])
	_mat_linha.set_shader_parameter("cor_baixo", d["cor_baixo"])
	_mat_linha.set_shader_parameter("cobre", float(d["cobre"]))
	var cheia := clampf(float(d["cheia"]), 0.0, 1.0)
	var r := sqrt(RAIO_MIOLO * RAIO_MIOLO + cheia * (RAIO_LINHA * RAIO_LINHA - RAIO_MIOLO * RAIO_MIOLO))
	if _cil_linha != null and absf(_cil_linha.top_radius - r) > 0.0008:
		_cil_linha.top_radius = r
		_cil_linha.bottom_radius = r


## Disco no plano YZ (normal +X), com UV do círculo.
static func _disco(r: float, n := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.RIGHT)
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		for q in [Vector2.ZERO, Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))]:
			var qq: Vector2 = q
			st.set_uv(Vector2(0.5 + 0.5 * qq.x, 0.5 - 0.5 * qq.y))
			st.add_vertex(Vector3(0.0, qq.y * r, qq.x * r))
	return st.commit()
