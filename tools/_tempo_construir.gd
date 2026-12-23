extends SceneTree
## Quanto custa montar o desenho de uma pipa (KiteView.construir), a primeira
## vez e a segunda (com o que dá para guardar já guardado).
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
func _initialize() -> void:
	var r := Node3D.new(); root.add_child(r)
	for volta in 2:
		var tot := 0.0
		var mx := 0.0
		var qual := ""
		var n := 0
		for i in range(0, Estilos.ESTILOS.size(), 3):
			var def := FreeMode.kite_for(i)
			var v := KiteView.new()
			r.add_child(v)
			var t0 := Time.get_ticks_usec()
			v.construir(def, Estilos.ESTILOS[i])
			var dt := (Time.get_ticks_usec() - t0) / 1000.0
			tot += dt
			n += 1
			if dt > mx:
				mx = dt
				qual = Estilos.ESTILOS[i]["nome"]
			v.queue_free()
		print("CONSTRUIR volta %d: média %.1f ms, pior %.1f ms (%s), %d pipas" % [volta + 1, tot / n, mx, qual, n])
	quit()
