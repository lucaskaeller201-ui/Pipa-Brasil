extends SceneTree
## Filma cenas do jogo para o vídeo de divulgação (sem a interface).
## --saida=pasta --so_mapa (só a foto aérea do mapa) --camp
var cena: Node
var q := 0
var saida := "/tmp/vid/cenas"
var so_mapa := false
var camp := false
var cm: Camera3D
var alvo_corte: Flyer
var pos_corte := Vector3.ZERO
var hora := ""
var mapa := ""
var so_fogo := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
		if a == "--so_mapa": so_mapa = true
		if a == "--camp": camp = true
		if a.begins_with("--hora="): hora = a.substr(7)
		if a.begins_with("--mapa="): mapa = a.substr(7)
		if a == "--so_fogo": so_fogo = true
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
	cm = Camera3D.new()
	cm.fov = 62
	cm.far = 3000.0

func _sem_interface() -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false

func _foto(nome: String) -> void:
	_sem_interface()
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.92)

func _usar(de: Vector3, para: Vector3) -> void:
	if cm.get_parent() == null:
		cena.add_child(cm)
	cm.look_at_from_position(de, para)
	cm.current = true

func _pipas() -> Array:
	var r: Array = []
	var modo = cena.get("modo")
	for i in range(1, modo.players.size()):
		var f: Flyer = modo.players[i]["flyer"]
		if f != null and not f.cut and f.kite.position.y > 15.0:
			r.append(f)
	return r

func _process(_d: float) -> bool:
	q += 1
	_sem_interface()
	if q == 4 and mapa != "":
		cena.call("_definir", "mapa", mapa)
	if q == 6 and hora != "":
		cena.call("_definir", "hora", hora)
	if q == 8:
		cena.call("_definir", "camera", false)   # terceira pessoa (sem os braços na tela)
	# o pipeiro com a aura de fogo, no lobby (de frente, girando em volta)
	if so_fogo:
		if q >= 60 and q < 135:
			var corpo0: Node3D = (cena.get("_corpos") as Array)[0]
			var t0 := (q - 60) / 75.0
			var ang := lerpf(-0.9, 0.5, t0)
			var c0 := corpo0.global_position + Vector3(0, 1.0, 0)
			var fr := -corpo0.global_transform.basis.z
			var de0 := c0 + fr.rotated(Vector3.UP, ang) * lerpf(3.4, 2.4, t0) + Vector3(0, lerpf(-0.5, 0.1, t0), 0)
			_usar(de0, c0 + Vector3(0, 0.1, 0))
			_foto("fogo_%03d" % (q - 60))
		return q >= 135
	if q == 10 and camp:
		cena.call("_trocar_modo_jogo")
	if q == 40:
		_usar(Vector3(-70, 55, 60), Vector3(0, 5, -30))
	if q == 46:
		_foto("mapa")
		if so_mapa:
			return true
		cm.current = false
	if q == 50:
		cena.call("_jogar")
	if q == 80:
		cena.call("_colocar_no_alto")
	var eu: Flyer = cena.get("modo").you() if q > 80 else null
	var corpo: Node3D = (cena.get("_corpos") as Array)[0] if q > 80 else null
	# 1) céu cheio de pipas: atrás da sua pipa, olhando as outras por cima dela
	if q >= 320 and q < 395:
		var ps := _pipas()
		var k0 := eu.kite.position
		ps.sort_custom(func(a, b): return (a as Flyer).kite.position.distance_to(k0) < (b as Flyer).kite.position.distance_to(k0))
		var alvo := k0
		var n := mini(3, ps.size())
		for k in n:
			alvo += (ps[k] as Flyer).kite.position
		alvo /= float(n + 1)
		var volta := (eu.hand_position - k0).normalized()
		var lado := volta.cross(Vector3.UP).normalized()
		var t := (q - 320) / 75.0
		cm.fov = 60
		_usar(k0 + volta * lerpf(6.0, 3.5, t) + lado * lerpf(-2.5, 2.5, t) + Vector3(0, -1.0, 0), alvo)
		_foto("ceu_%03d" % (q - 320))
	# 3) o corte: chega perto de uma pipa do outro time e ela estoura
	if q == 465:
		var ps := _pipas()
		var modo = cena.get("modo")
		var melhor := INF
		for f in ps:
			var d := (f as Flyer).kite.position.distance_to(eu.kite.position)
			if modo.time_de(int((f as Flyer).tag)) != 0 and d < melhor:
				melhor = d
				alvo_corte = f
		if alvo_corte == null and not ps.is_empty():
			alvo_corte = ps[0]
	if q >= 466 and q < 540 and alvo_corte != null:
		if q < 486:
			pos_corte = alvo_corte.kite.position
		var t := (q - 466) / 74.0
		var para_mim := (eu.hand_position - pos_corte).normalized()
		var de := pos_corte + para_mim * lerpf(7.0, 4.5, t) + para_mim.cross(Vector3.UP) * 1.5 + Vector3(0, 0.8, 0)
		cm.fov = 50
		_usar(de, pos_corte)
		if q == 486:
			cena.call("_estouro_em", pos_corte, {"vitima": -1})
			alvo_corte.cut_line(2)
		_foto("corte_%03d" % (q - 466))
	# 4) a parede de luz azul do campeonato
	if q >= 545 and q < 605:
		var t := (q - 545) / 60.0
		cm.fov = 62
		_usar(Vector3(lerpf(-18.0, -8.0, t), lerpf(14.0, 9.0, t), 16.0), Vector3(4.0, 5.0, -14.0))
		_foto("muro_%03d" % (q - 545))
	if q >= 605:
		return true
	return false
