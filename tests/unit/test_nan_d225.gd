extends "res://tests/test_case.gd"
## D-225: uma pipa com número inválido (NaN) não trava mais o jogo: ela sai
## como se a linha arrebentasse, e a câmera e as mãos se recuperam.

const DT := 1.0 / 60.0


func test_sua_pipa_estragada_volta_para_a_mao() -> void:
	var modo := FreeMode.new(2, 3, false)
	for i in 240:
		modo.update(DT)
	var eu := modo.you()
	assert_not_null(eu)
	eu.kite.velocity = Vector3(NAN, 0.0, 0.0)
	assert_true(FreeMode.estragada(eu))
	modo.update(DT)
	assert_null(modo.you(), "a pipa estragada saiu")
	assert_false(modo.world.flyers.has(eu))
	assert_true(modo.you_on_hand, "pipa na mão de novo")
	assert_true(modo.take_messages().any(func(m: String) -> bool: return m.contains("arrebentou")), "avisa")
	for i in 120:
		modo.update(DT)
	assert_true(modo.world.is_finite_state(), "o resto segue normal")


func test_pipa_de_bot_estragada_ele_sobe_outra() -> void:
	var modo := FreeMode.new(2, 3, false)
	for i in 240:
		modo.update(DT)
	var bot: Flyer = modo.players[1]["flyer"]
	assert_not_null(bot)
	bot.line.pos[3] = Vector3(INF, 0.0, 0.0)
	modo.update(DT)
	assert_false(modo.world.flyers.has(bot), "saiu")
	assert_true(float(modo.players[1]["respawn"]) > 0.0, "o bot vai subir outra")
	assert_eq(modo.nan_consertados, 1)


func test_camera_e_maos_se_recuperam() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var cam: Camera3D = raiz.get("_camera")
	cam.global_transform = Transform3D(Basis(), Vector3(NAN, 0.0, 0.0))
	raiz.set("_olhar_yaw", NAN)
	raiz.call("_camera_sem_nan")
	assert_true(cam.global_position.is_finite(), "a câmera volta aos olhos")
	assert_true(is_finite(float(raiz.get("_olhar_yaw"))), "o olhar também")
	assert_eq(int(raiz.get("camera_consertada")), 1)
	var maos: Node = raiz.get("_maos")
	if maos != null:
		var atual: Dictionary = maos.get("_atual")
		atual["d"] = Transform3D(Basis(), Vector3(NAN, NAN, NAN))
		for i in 3:
			raiz.call("_process", DT)
		assert_true((atual["d"] as Transform3D).origin.is_finite(), "a mão volta")
	raiz.free()


## A causa achada: com a "pipa nova" para chegar (depois de cortarem a sua),
## pegar outra pipa (avoada pela linha, amarrar, subir outra) e o tempo da
## pipa nova vencer desligava a linha da pipa que estava voando: ficava uma
## pipa sem linha no ar, em cima da sua — a conta estragava (NaN).
func test_pipa_nova_atrasada_nao_desliga_a_que_voa() -> void:
	var modo := FreeMode.new(2, 3, false)
	for i in 240:
		modo.update(DT)
	var velha := modo.you()
	assert_true(modo.arrebentar_minha())
	for i in 30:
		modo.update(DT)
	modo.players[0]["respawn"] = 0.5   # a pipa nova ainda vai chegar
	modo.enrolando_avoou = false
	modo.launch_you()                  # mas você já subiu outra
	var nova := modo.you()
	assert_true(nova != null and nova != velha)
	for i in 120:
		modo.update(DT)
	assert_eq(modo.you(), nova, "a que voa continua sua")
	assert_not_null(nova.line, "e com linha")
	for f in modo.world.flyers:
		var fl: Flyer = f
		assert_false(fl.pilot != null and not fl.cut and fl.line == null, "nenhuma pipa voando sem linha")
	assert_true(modo.world.is_finite_state())
