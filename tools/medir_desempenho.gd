extends SceneTree
# D-142: rode com: godot --headless --fixed-fps 60 --path . --script res://tools/medir_desempenho.gd
# Mede o custo por quadro com N bots (headless, sem desenho).
var raiz: Node
var quadros := 0
var t_fis := 0
var t_proc := 0
var acum := {}
var t_ult := 0
var t_quadro := 0
const N := int(19)

func _initialize() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	raiz = cena.instantiate()
	root.add_child(raiz)

func _process(delta: float) -> bool:
	quadros += 1
	if quadros == 2:
		raiz.call("_jogar")
	if quadros == 6:
		raiz.set("_fps_t", -100000.0)   # não zera as medidas
	if quadros == 1200:
		for no in [raiz.get("_trafego"), raiz.get("_natureza")]:
			no.set("custo_us", 0)
	if quadros == 5:
		for i in N:
			if raiz.get("modo").players.size() - 1 < N:
				raiz.call("_mais_bot")
		print("bots: ", raiz.get("modo").players.size() - 1)
	if quadros == 1200:
		# começa a medir depois de 10 s (as pipas já subiram)
		raiz.get("modo").world.perfil.clear()
		raiz.set("_tempos", {})
		t_fis = 0
		t_proc = 0
	var agora := Time.get_ticks_usec()
	if quadros > 1200:
		t_quadro += agora - t_ult
	t_ult = agora
	if quadros > 1200:
		t_fis += int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1e6)
		t_proc += int(Performance.get_monitor(Performance.TIME_PROCESS) * 1e6)
	if quadros == 1500:
		var q := 300.0
		print("quadro inteiro %.2f ms" % (t_quadro / q / 1000.0))
		for no in [raiz.get("_trafego"), raiz.get("_natureza")]:
			print("  %s %.2f ms" % [no.name, int(no.get("custo_us")) / q / 1000.0])
		print("fisica/quadro %.2f ms  processo/quadro %.2f ms" % [t_fis / q / 1000.0, t_proc / q / 1000.0])
		var perf: Dictionary = raiz.get("modo").world.perfil
		for k in perf:
			print("  fis %s: %.2f ms/quadro" % [k, perf[k] / q / 1000.0])
		var tt: Dictionary = raiz.get("_tempos")
		for k in tt:
			print("  log %s: %.2f ms/quadro" % [k, tt[k] / q / 1000.0])
		var vivos := 0
		for f in raiz.get("modo").world.flyers:
			vivos += 1
		print("pipas no ar: ", vivos)
		var np := 0
		var nt := 0
		for f in raiz.get("modo").world.flyers:
			if f.line != null: np += f.line.pos.size()
			if f.tail != null: nt += f.tail.pos.size()
		print("  pontos de linha %d, de rabiola %d" % [np, nt])
		return true
	return false
