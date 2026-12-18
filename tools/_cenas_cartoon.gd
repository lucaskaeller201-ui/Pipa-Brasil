extends SceneTree
## D-285: três cenas de teste de estilo (laje, pipeiro, pipa no céu) para o
## Lucas escolher. Fora do jogo. xvfb-run godot --rendering-method gl_compatibility
## --resolution 1560x720 --path . --script res://tools/_cenas_cartoon.gd -- --estilo=1 --saida=/tmp/c1.png
const Pessoa := preload("res://game/world/pessoa.gd")
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
const K := "res://assets/teste_cartoon/"
var f := 0
var saida := "/tmp/cartoon.png"
var estilo := 1
var raiz: Node3D
var _anim: AnimationPlayer
var _pessoa: Node3D
var _mao := Vector3.ZERO
var _alvo := Vector3.ZERO


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			saida = a.trim_prefix("--saida=")
		if a.begins_with("--estilo="):
			estilo = int(a.trim_prefix("--estilo="))
	raiz = Node3D.new()
	root.add_child(raiz)
	_ambiente()
	match estilo:
		1:
			_cena_kaykit(true)
		2:
			_cena_kaykit(false)
		3:
			_cena_kenney()


func _ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.18, 0.45, 0.95) if estilo != 3 else Color(0.35, 0.62, 0.98)
	mat.sky_horizon_color = Color(0.72, 0.86, 1.0)
	mat.ground_horizon_color = Color(0.72, 0.86, 1.0)
	mat.ground_bottom_color = Color(0.4, 0.5, 0.6)
	mat.sun_angle_max = 20.0
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	we.environment = env
	raiz.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, -35, 0)
	sol.light_energy = 1.0
	sol.light_color = Color(1.0, 0.96, 0.88)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 60.0
	raiz.add_child(sol)


func _por(arq: String, pos: Vector3, giro := 0.0, esc := 1.0) -> Node3D:
	var n := (load(arq) as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = giro
	n.scale = Vector3.ONE * esc
	raiz.add_child(n)
	return n


func _caixa(tam: Vector3, pos: Vector3, cor: Color, rugoso := 0.9) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var mt := StandardMaterial3D.new()
	mt.albedo_color = cor
	mt.roughness = rugoso
	m.material_override = mt
	m.position = pos
	raiz.add_child(m)
	return m


## A laje do pipeiro (piso, mureta, caixa d'água) nas cores do estilo.
func _laje(piso: Color, mureta: Color, parede: Color, altura := 6.0) -> void:
	_caixa(Vector3(9, altura, 9), Vector3(0, altura * 0.5 - 0.15, 0), parede)
	_caixa(Vector3(9.2, 0.3, 9.2), Vector3(0, altura, 0), piso)
	for lado in [[Vector3(9.2, 0.9, 0.3), Vector3(0, altura + 0.6, -4.45)], [Vector3(9.2, 0.9, 0.3), Vector3(0, altura + 0.6, 4.45)], [Vector3(0.3, 0.9, 9.2), Vector3(-4.45, altura + 0.6, 0)], [Vector3(0.3, 0.9, 9.2), Vector3(4.45, altura + 0.6, 0)]]:
		_caixa(lado[0], lado[1], mureta)
	# caixa d'água azul de laje
	var cx := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.65
	cil.bottom_radius = 0.55
	cil.height = 1.0
	cx.mesh = cil
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.18, 0.45, 0.85)
	mt.roughness = 0.6
	cx.material_override = mt
	cx.position = Vector3(3.2, altura + 0.65, 3.0)
	raiz.add_child(cx)
	_caixa(Vector3(1.4, 0.12, 1.4), Vector3(3.2, altura + 1.2, 3.0), Color(0.12, 0.3, 0.7))


## A pipa no céu e a linha até a mão.
func _pipa_no_ceu(mao: Vector3, onde: Vector3) -> void:
	var def := KiteDefinition.pipa_rio()
	var kb := KiteBody.new(def)
	kb.position = onde
	var para_mao := (mao - onde).normalized()
	kb.rotation = Basis.looking_at(-para_mao, Vector3.UP).get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(-20.0))
	var v := KiteView.new()
	raiz.add_child(v)
	v.construir(def, Estilos.ESTILOS[3])
	v.atualizar(kb)
	v.scale = Vector3.ONE * 2.2
	var linha := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for k in 40:
		var t0 := float(k) / 40.0
		var t1 := float(k + 1) / 40.0
		var p0 := mao.lerp(onde, t0) + Vector3.DOWN * sin(t0 * PI) * 1.2
		var p1 := mao.lerp(onde, t1) + Vector3.DOWN * sin(t1 * PI) * 1.2
		im.surface_add_vertex(p0)
		im.surface_add_vertex(p1)
	im.surface_end()
	linha.mesh = im
	var ml := StandardMaterial3D.new()
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ml.albedo_color = Color(1, 1, 1)
	linha.material_override = ml
	raiz.add_child(linha)


func _toon(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.8
	return m


func _camera(pos: Vector3, alvo: Vector3, fov := 55.0) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	raiz.add_child(cam)
	cam.look_at_from_position(pos, alvo, Vector3.UP)
	cam.make_current()


func _bairro_kaykit(esc: float) -> void:
	var predios := ["building_A_withoutBase", "building_B_withoutBase", "building_C_withoutBase", "building_D_withoutBase", "building_E_withoutBase", "building_F_withoutBase"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 22:
		var ang := float(i) / 22.0 * TAU + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(20.0, 40.0)
		var p := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if p.z > 6.0 and absf(p.x) < 8.0:
			continue   # não tapa a câmera
		_por(K + "kaykit/" + String(predios[i % predios.size()]) + ".gltf", p, rng.randf_range(0, 4) * 90.0, esc)
	for i in 6:
		_por(K + "kaykit/bush.gltf", Vector3(rng.randf_range(-12, 12), 0.0, rng.randf_range(-18, -8)), 0.0, esc)
	_por(K + "kaykit/car_sedan.gltf", Vector3(-7.5, 0.0, 6.0), 90.0, esc)
	_por(K + "kaykit/streetlight.gltf", Vector3(-6.0, 0.0, 9.0), 0.0, esc)
	_caixa(Vector3(200, 0.2, 200), Vector3(0, -0.1, 0), Color(0.42, 0.46, 0.5))


func _cena_kaykit(boneco_normal: bool) -> void:
	_bairro_kaykit(4.0)
	_laje(Color(0.82, 0.45, 0.32), Color(0.95, 0.9, 0.82), Color(0.98, 0.78, 0.45))
	var chao := Vector3(-1.0, 6.15, 1.0)
	if boneco_normal:
		# colorido com proporção normal: o boneco atual com camisa do Brasil e boné
		var p := Pessoa.new()
		raiz.add_child(p)
		p.construir_modelo("Male_Adult_01", true, Color(0.75, 0.08, 0.1))
		p.call("vestir", 0)
		p.position = chao
		p.rotation.y = deg_to_rad(-15.0)
		_pessoa = p
	else:
		# fofinho: o boneco cabeçudo do KayKit, parado
		var b := _por(K + "kaykit/Rogue.glb", chao + Vector3(0, 1.12 * 0.55, 0), 165.0, 0.55)
		# sem as armas e a capa; camisa amarela e bermuda preta (pipeiro)
		for mi in b.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name)
			if not nm.begins_with("Rogue_") or nm == "Rogue_Cape":
				(mi as Node3D).visible = false
			elif nm == "Rogue_Body":
				(mi as MeshInstance3D).material_override = _toon(Color(1.0, 0.85, 0.1))
			elif nm.begins_with("Rogue_Leg"):
				(mi as MeshInstance3D).material_override = _toon(Color(0.1, 0.1, 0.12))
		var ap := b.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			_anim = ap[0] as AnimationPlayer
			_anim.play("Idle")
	_pipa_no_ceu(chao + Vector3(0.3, 1.3, -0.4), chao + Vector3(4.0, 10.0, -11.0))
	_camera(chao + Vector3(-2.2, 2.4, 6.0), chao + Vector3(1.4, 3.0, -6.0))
	_mao = chao + Vector3(0.3, 1.3, -0.4)
	_alvo = chao + Vector3(4.0, 10.0, -11.0)


func _cena_kenney() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var nomes := ["building-small-a", "building-small-b", "building-small-c", "building-small-d", "building-garage"]
	for i in 26:
		var ang := float(i) / 26.0 * TAU
		var r := rng.randf_range(20.0, 38.0)
		var p := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if p.z > 6.0 and absf(p.x) < 8.0:
			continue
		_por(K + "kenney_city/" + String(nomes[i % nomes.size()]) + ".glb", p, rng.randf_range(0, 4) * 90.0, 5.0)
	for i in 8:
		_por(K + "kenney_city/grass-trees.glb", Vector3(rng.randf_range(-20, 20), 0.0, rng.randf_range(-26, -10)), 0.0, 5.0)
	_caixa(Vector3(200, 0.2, 200), Vector3(0, -0.1, 0), Color(0.55, 0.78, 0.42))
	_laje(Color(0.92, 0.6, 0.45), Color(1.0, 1.0, 1.0), Color(0.55, 0.75, 0.95))
	var chao := Vector3(-1.0, 6.15, 1.0)
	var b := _por(K + "kenney_plat/character.glb", chao + Vector3(0, 0.2 * 1.8, 0), 165.0, 1.8)
	var ap := b.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		_anim = ap[0] as AnimationPlayer
		_anim.play("idle")
	_pipa_no_ceu(chao + Vector3(0.3, 1.0, -0.4), chao + Vector3(4.0, 10.0, -11.0))
	_camera(chao + Vector3(-2.2, 2.4, 6.0), chao + Vector3(1.4, 3.0, -6.0))
	_mao = chao + Vector3(0.3, 1.3, -0.4)
	_alvo = chao + Vector3(4.0, 10.0, -11.0)


func _process(d: float) -> bool:
	f += 1
	if _pessoa != null:
		_pessoa.call("atualizar", _mao, _alvo, 0.0, d)
	if f == 25:
		root.get_texture().get_image().save_png(saida)
		print("foto ", saida)
		quit()
	return false
