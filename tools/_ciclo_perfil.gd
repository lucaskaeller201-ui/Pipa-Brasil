extends SceneTree
## Mede o tempo dos quadros na troca de horário (manhã -> meio-dia -> pôr do sol).
var cena: Node
var q := 0
var ultimo := 0
var marca := ""
var tempos := {}

func _initialize() -> void:
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _process(_d: float) -> bool:
	q += 1
	var agora := Time.get_ticks_usec()
	var dt := (agora - ultimo) / 1000.0
	ultimo = agora
	if q == 20:
		cena.call("_jogar")
	var c: Node = cena.get("_ciclo")
	if q == 100:
		print("hora=", cena.get("_hora"), " ciclo=", c)
	if q == 150 and c != null:
		c.set("t", 240.0 - 41.0)   # 1 s antes da troca manhã -> meio-dia
		c.set("velocidade", 4.0)
		marca = "manha"
		print("ciclo hora ", c.get("hora"))
	if q > 120 and c != null:
		var h := "%s_%s" % [c.get("hora"), "troca" if float(c.get("t")) > float(c.get("DURACAO")[c.get("hora")]) - 40.0 else "fixo"]
		if not tempos.has(h):
			tempos[h] = []
		(tempos[h] as Array).append(dt)
		if dt > 120.0:
			print("PICO %.0f ms em %s t=%.1f" % [dt, h, float(c.get("t"))])
		if c.get("hora") == "meio_dia" and float(c.get("t")) < 150.0 and marca == "manha":
			c.set("t", 240.0 - 41.0)
			marca = "meio"
		if c.get("hora") == "por_do_sol" and float(c.get("t")) > 20.0:
			for k in tempos:
				var a: Array = tempos[k]
				a.sort()
				print("%s: %d quadros, mediana %.0f ms, p95 %.0f, max %.0f" % [k, a.size(), a[a.size() / 2], a[int(a.size() * 0.95)], a[-1]])
			return true
	return q > 1500
