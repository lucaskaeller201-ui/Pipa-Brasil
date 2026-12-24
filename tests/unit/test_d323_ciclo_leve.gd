extends "res://tests/test_case.gd"
## D-323: a troca de horário não pode refazer o céu a cada quadro (travava o
## celular): passos de CicloDia.PASSO, céu incremental e, entre horas de dia,
## o mesmo ambiente (só a foto entra).

const Ambiente := preload("res://game/world/ambiente.gd")
const CicloDia := preload("res://game/world/ciclo_dia.gd")


func test_troca_em_passos_e_sem_trocar_o_ambiente_de_dia() -> void:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Ambiente.criar(raiz, "manha", "praia")
	var we: WorldEnvironment = raiz.find_children("*", "WorldEnvironment", true, false)[0]
	var sol: DirectionalLight3D = raiz.find_children("*", "DirectionalLight3D", true, false)[0]
	assert_eq(we.environment.sky.process_mode, Sky.PROCESS_MODE_INCREMENTAL, "o céu refaz o reflexo aos poucos")
	var c: Node = CicloDia.new()
	raiz.add_child(c)
	var dur: float = CicloDia.DURACAO["manha"]
	c.call("comecar", we, sol, raiz, "manha", dur - CicloDia.TRANSICAO - 1.0)
	var env0 := we.environment
	var mudancas := 0
	var ultimo := sol.light_energy
	var ultimo_q := sol.quaternion
	var quadros := 0
	while String(c.get("hora")) == "manha" and quadros < 4000:
		c.call("passo", 1.0 / 60.0)
		quadros += 1
		if sol.light_energy != ultimo or not sol.quaternion.is_equal_approx(ultimo_q):
			mudancas += 1
			ultimo = sol.light_energy
			ultimo_q = sol.quaternion
	var maximo := int(CicloDia.TRANSICAO / CicloDia.PASSO) + 3
	print("      [ciclo] %d quadros na troca, o sol mudou %d vezes (máx %d)" % [quadros, mudancas, maximo])
	assert_eq(String(c.get("hora")), "meio_dia")
	assert_true(mudancas <= maximo, "a troca anda em passos, não a cada quadro")
	assert_true(we.environment == env0, "de manhã para meio-dia o ambiente é o mesmo (só a foto entra)")
	raiz.free()
