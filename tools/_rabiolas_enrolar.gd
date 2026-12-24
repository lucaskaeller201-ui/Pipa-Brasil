extends SceneTree
## D-324: para cada pipa do catálogo, sobe a sua, recolhe e confere a animação
## de enrolar a rabiola: se acontece, se termina, se as voltas ficam na pipa e
## o tamanho da rabiola desenhada (antes de enrolar).
var cena: Node
var q := 0
var i := -1
var fase := ""
var t := 0.0
var res := []
var info := {}
var so := []   ## estilos para testar (vazio = todos)
var fotos := false
var xepa := false
var aparada := false
var av: Flyer
var ultima_fase_foto := -1

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--aparada":
			aparada = true
		if a == "--xepa":
			xepa = true
		if a == "--terceira":
			pass
		if a == "--fotos":
			fotos = true
			DirAccess.make_dir_recursive_absolute("/tmp/rab")
			Engine.time_scale = 1.0
		if a.begins_with("--so="):
			for x in a.trim_prefix("--so=").split(","):
				so.append(int(x))
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
	if not fotos:
		Engine.time_scale = 3.0

func _proxima() -> void:
	var E = cena.get("Estilos")
	while true:
		i += 1
		if i >= E.ESTILOS.size():
			return
		if not so.is_empty() and not so.has(i):
			continue
		if float(E.ESTILOS[i].get("rabiola", 5)) > 0.0:
			return

func _comprimento(p: PackedVector3Array) -> float:
	var c := 0.0
	for k in range(1, p.size()):
		c += p[k].distance_to(p[k - 1])
	return c

func _process(d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q < 60:
		return false
	var modo = cena.get("modo")
	var E = cena.get("Estilos")
	match fase:
		"":
			_proxima()
			if i >= E.ESTILOS.size():
				_fim()
				return true
			cena.set("_guardando", {})
			(cena.get("_guardar_fila") as Array).clear()
			if xepa:
				var base: Vector3 = modo.players[0]["base"]
				av = modo.world.add_flyer(modo.kite_for(i), base + Vector3(3.0, 0.0, -2.0), 10.0, 40.0)
				av.cut_line(2)
				av.tag = -1
				cena.get("_estilo_de")[av] = E.ESTILOS[i]
			else:
				modo.you_style = 0 if aparada else i
				modo.you_on_hand = false
				modo._lancar(0, 14.0, 55.0)
				if aparada:
					var eu_g: Flyer = modo.you()
					av = modo.world.add_flyer(modo.kite_for(i), eu_g.kite.position + Vector3(2.0, -1.0, 3.0), 10.0)
					av.cut = true
					av.tag = -1
					av.caught_by = eu_g
					cena.get("_estilo_de")[av] = E.ESTILOS[i]
					modo.world.combat.links.append({"avoada": av, "catcher": eu_g, "chain": av.line if av.line != null else eu_g.line, "idx": 1, "cchain": eu_g.line, "m": 1.0, "captured": false, "forca": 1.0})
			info = {"i": i, "nome": E.ESTILOS[i].get("nome", "?"), "m": E.rabiola_m(E.ESTILOS[i]), "rab": "?", "n": 0,
				"fase5": false, "enrolada": false, "comp_antes": 0.0, "comp_fisica": 0.0, "longe": 0.0, "nan": false}
			fase = "voando"
			t = 0.0
		"voando":
			t += d
			if t > 1.2:
				var eu: Flyer = av if (xepa or aparada) else modo.you()
				if eu != null and eu.tail != null:
					info["comp_fisica"] = _comprimento(eu.tail.pos)
					info["n"] = eu.tail.size()
				if xepa:
					modo._xepa(av)
				else:
					modo._recolher()
				fase = "guardando"
				t = 0.0
		"guardando":
			t += d
			var g: Dictionary = cena.get("_guardando")
			if not g.is_empty() and bool(g.get("sua", false)) != (xepa or aparada):
				var rab: Dictionary = g.get("rab", {})
				info["rab"] = "vazia" if rab.is_empty() else "ok"
				if not rab.is_empty():
					var p: PackedVector3Array = rab["p"]
					for v in p:
						if not v.is_finite():
							info["nan"] = true
					if int(g["fase"]) <= 2:
						info["comp_antes"] = maxf(float(info["comp_antes"]), _comprimento(p))
					if fotos and int(g["fase"]) != ultima_fase_foto or (fotos and int(g["fase"]) == 5 and q % 8 == 0):
						ultima_fase_foto = int(g["fase"])
						root.get_viewport().get_texture().get_image().save_jpg("/tmp/rab/%03d_%d_%04d.jpg" % [i, int(g["fase"]), q], 0.8)
					if int(g["fase"]) == 5:
						info["fase5"] = true
					if bool(rab.get("enrolada", false)) and not bool(info["enrolada"]):
						info["enrolada"] = true
						var c: Vector3 = (g["v"] as Node3D).global_position
						var longe := 0.0
						for v in p:
							longe = maxf(longe, v.distance_to(c))
						info["longe"] = longe
			if bool(info["enrolada"]) or t > 25.0 or (info["rab"] == "vazia" and t > 2.0):
				res.append(info)
				print("PIPA %3d %-22s rab=%s m=%.0f pts=%d fisica=%.1fm antes=%.1fm fase5=%s enrolada=%s longe=%.2fm nan=%s" % [info["i"], info["nome"], info["rab"], info["m"], info["n"], info["comp_fisica"], info["comp_antes"], info["fase5"], info["enrolada"], info["longe"], info["nan"]])
				fase = ""
	return false

func _fim() -> void:
	var ruins := 0
	for r in res:
		if r["rab"] != "ok" or not r["enrolada"] or r["nan"] or float(r["longe"]) > 1.2 or float(r["comp_antes"]) < float(r["m"]) * 0.5 or float(r["comp_antes"]) > float(r["m"]) * 1.15:
			ruins += 1
	print("TOTAL %d pipas, %d com problema" % [res.size(), ruins])
