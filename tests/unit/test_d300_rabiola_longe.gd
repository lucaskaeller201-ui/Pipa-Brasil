extends "res://tests/test_case.gd"
## D-300: a rabiola aparece inteira de longe. As fitas sumiam a mais de ~65 m
## da câmera e só o pedaço mais perto aparecia (15 a 25 m pareciam 5 m).

const LinesView := preload("res://game/views/lines_view.gd")


func _extensao(dist: float, comp_rabiola: float) -> Array:
	var v: MeshInstance3D = LinesView.new()
	v.set("fitas_na_gpu", false)   # D-360: confere a forma da fita (o mesmo desenho que o fita.gdshader)
	tree.root.add_child(v)
	v.set("camera_position", Vector3.ZERO)
	var pts := PackedVector3Array()
	var n := 30
	for i in n + 1:
		# rabiola deitada indo para longe da câmera (vento abaixo), como no jogo
		pts.append(Vector3(0.0, dist * 0.6 - i * 0.1, dist * 0.8 + comp_rabiola * float(i) / n))
	v.call("desenhar_fitinhas", pts, [Color.RED, Color.YELLOW], 0.0)
	var tv: PackedVector3Array = v.get("_tv")
	var zmin := INF
	var zmax := -INF
	for p in tv:
		zmin = minf(zmin, p.z)
		zmax = maxf(zmax, p.z)
	var tri := tv.size() / 3
	v.free()
	return [zmax - zmin if tri > 0 else 0.0, tri]


func test_rabiola_inteira_de_longe() -> void:
	for dist in [40.0, 80.0, 120.0, 150.0]:
		var r := _extensao(dist, 20.0)
		print("      [rabiola] a %.0f m: fitas de ponta a ponta %.1f m de 20 m (%d triângulos)" % [dist, r[0], r[1]])
		assert_true(float(r[0]) > 18.0, "a %.0f m a rabiola de 20 m aparece inteira (%.1f m)" % [dist, r[0]])
		assert_true(int(r[1]) < 1200, "leve (%d triângulos)" % r[1])
