extends SceneTree
## D-343: procura vazamento (objetos/nós que só crescem) numa partida longa.
var cena: Node
var q := 0
var t0 := 0
func _initialize() -> void:
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
	t0 = Time.get_ticks_msec()
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 60:
		cena.set("_primeira_pessoa", true)
	if q % 600 == 0:
		print("q=%d obj=%d nos=%d orfaos=%d rec=%d mem=%.1fMB tempo=%ds" % [q,
			Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			(Time.get_ticks_msec() - t0) / 1000])
	return q >= 9000
