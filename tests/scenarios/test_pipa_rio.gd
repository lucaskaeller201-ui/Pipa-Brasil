extends "res://tests/test_case.gd"
## Pipa do Rio (D-026), com as regras pedidas pelo Lucas:
## 1. com a linha esticada não anda de lado: vai para onde o bico aponta;
## 2. dando linha, gira num ritmo constante e legível;
## 3. um toque (puxão curto) trava o giro e ela arranca reta;
## 4. tem rabiola. E o vento deixa ir bem para os lados.
## Faixas calibradas no protótipo (tools/prototipo/fase4/exp8.py e exp9.py).

const DT := 1.0 / 120.0


func _voo(semente := 2) -> SimWorld:
	var w := SimWorld.create_flight(WindField.new(5.0, 0.15, semente), KiteDefinition.pipa_rio(), 30.0, 45.0, 0.0, 4, true, 3.0)
	_rodar(w, 12.0)
	return w


func _rodar(w: SimWorld, s: float) -> void:
	for i in roundi(s / DT):
		w.step(DT)


func _dif(a: float, b: float) -> float:
	return wrapf(a - b, -180.0, 180.0)


func test_tem_rabiola_e_fica_parada_com_o_bico_para_cima() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	assert_not_null(f.tail, "a pipa do Rio tem rabiola")
	var bico := 0.0
	for i in roundi(10.0 / DT):
		w.step(DT)
		bico = maxf(bico, absf(f.nose_angle_deg()))
	print("      [pipa do Rio parada, turbulência] bico até %.0f°; elevação %.0f°" % [bico, f.elevation_deg()])
	assert_true(bico < 25.0, "bico para cima (máx %.0f°)" % bico)
	assert_true(f.elevation_deg() > 35.0)


func _taxas(w: SimWorld, f: Flyer, n: int, passo := 0.05) -> Array[float]:
	var out: Array[float] = []
	for i in n:
		var a := f.nose_angle_deg()
		_rodar(w, passo)
		out.append(absf(_dif(f.nose_angle_deg(), a)) / passo)
	return out


func _giro_medio(velocidade: float) -> float:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	f.input.haul_speed = -velocidade
	_rodar(w, 0.6)
	# Giro no plano da pipa (em torno da normal), medido no próprio corpo.
	var soma := 0.0
	var n := 0
	var soma_ceu := 0.0
	var taxas := _taxas(w, f, 16)
	for x in taxas:
		soma_ceu += x
	for i in roundi(0.8 / DT):
		w.step(DT)
		var normal := f.kite.rotation * Vector3(0.0, 0.0, 1.0)
		soma += absf(rad_to_deg(f.kite.angular_velocity.dot(normal)))
		n += 1
	print("      [giro %.1f m/s] no corpo %.0f°/s; visto do céu %.0f°/s; elevação %.0f°" % [velocidade, soma / n, soma_ceu / taxas.size(), f.elevation_deg()])
	return soma / n


func test_mandar_linha_gira_conforme_o_dedo() -> void:
	var devagar := _giro_medio(1.0)
	var rapido := _giro_medio(3.0)
	print("      [mandando linha] 1 m/s: %.0f°/s; 3 m/s: %.0f°/s" % [devagar, rapido])
	assert_true(devagar > 20.0 and devagar < 140.0, "devagar gira devagar (%.0f°/s)" % devagar)
	assert_true(rapido > devagar * 1.8, "mais rápido no dedo, mais giro")
	assert_true(rapido > 160.0 and rapido < 380.0, "rápido gira mais, sem furacão (%.0f°/s)" % rapido)


func test_soltar_o_dedo_freia_o_giro_em_fracao_de_segundo() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	f.input.haul_speed = -3.5
	_rodar(w, 1.0)
	var antes := _taxas(w, f, 1)[0]
	f.input.clear()
	var depois := _taxas(w, f, 12)
	print("      [soltou] antes %.0f°/s; depois (a cada 0,05 s): %s" % [antes, depois.map(func(x): return roundi(x))])
	assert_true(depois[0] > 0.25 * antes, "não para seco: freia")
	# freia até quase parar; depois o vento vai trazendo o bico para cima (mola)
	var menor: float = depois.min()
	assert_true(menor < 0.3 * antes, "em meio segundo quase parou (%.0f°/s)" % menor)


## Toque como no jogo: puxão curto e a mão recolhe a folga até esticar.
func _tocar(w: SimWorld, f: Flyer) -> void:
	f.input.clear()
	f.pilot.trigger(Pilot.Impulse.PUXAO, w.time)
	f.input.haul_speed = 4.0
	var t := 0.0
	while t < 0.4 and f.tension < 2.5:
		w.step(DT)
		t += DT
	f.input.clear()


func _tentear(w: SimWorld, f: Flyer, lado: float) -> void:
	f.input.kick_side = lado
	f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
	_rodar(w, 0.7)   # o arco do tenteio vai freando (D-040)


func test_tenteio_cada_toque_para_um_lado_e_o_vento_traz_de_volta() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var l0 := f.line_length()
	var b0 := f.nose_angle_deg()
	_tentear(w, f, 1.0)
	var b1 := f.nose_angle_deg()
	_tentear(w, f, -1.0)
	var b2 := f.nose_angle_deg()
	_tentear(w, f, -1.0)
	var b3 := f.nose_angle_deg()
	_rodar(w, 0.4)
	var b_pausa := f.nose_angle_deg()
	_rodar(w, 3.6)
	var b4 := f.nose_angle_deg()
	print("      [tenteio] bico %.0f° → (direita) %.0f° → (esquerda) %.0f° → (esquerda) %.0f°; parado 1 s: %.0f°; linha %.1f → %.1f m" % [b0, b1, b2, b3, b4, l0, f.line_length()])
	assert_true(_dif(b1, b0) > 25.0 and _dif(b1, b0) < 50.0, "toque para a direita: pulo firme (%.0f°)" % _dif(b1, b0))
	assert_true(_dif(b2, b1) < -10.0, "toque para a esquerda: pulo para o outro lado (%.0f°)" % _dif(b2, b1))
	assert_true(absf(_dif(b3, b2)) < 12.0, "outro para a esquerda: fica do lado esquerdo, não acumula (D-049)")
	assert_true(absf(_dif(b_pausa, b3)) < 15.0, "logo depois do toque, o bico fica onde foi (%.0f° → %.0f°)" % [b3, b_pausa])
	assert_true(absf(b4) < absf(b_pausa) - 4.0, "parando um tempo, o vento vai trazendo o bico para cima (%.0f° → %.0f°)" % [b_pausa, b4])
	assert_true(absf(f.line_length() - l0) < 0.5, "o tenteio não puxa nem solta linha de verdade")


func test_tenteio_e_puxada_vai_para_onde_o_bico_apontou() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var p0 := f.sky_position_deg()
	_tentear(w, f, 1.0)   # um toque: ~60° (vários seguidos dão a volta, D-038)
	var bico := f.nose_angle_deg()
	f.input.haul_speed = 3.0
	_rodar(w, 0.8)
	f.input.clear()
	var d := f.sky_position_deg() - p0
	print("      [tenteio + puxada] bico %.0f°; a pipa andou %.1f° de lado e %.1f° de altura" % [bico, d.x, d.y])
	assert_true(bico > 25.0 and bico < 120.0, "um toque para a direita (%.0f°)" % bico)
	assert_true(d.x > 2.0, "puxando, foi para a direita")


## Dá linha, espera o bico apontar perto de `alvo` graus, toca (puxão) e puxa.
func _mirar_e_puxar(w: SimWorld, alvo: float, segundos: float) -> Dictionary:
	var f: Flyer = w.flyers[0]
	# Descarrega até o bico chegar perto do alvo (soltando um pouco antes, porque
	# o giro freia em fração de segundo) e puxa.
	f.input.haul_speed = -2.5
	var t := 0.0
	while absf(_dif(f.nose_angle_deg(), alvo - 25.0 * f.kite.definition.spin_give_sign)) > 8.0 and t < 8.0:
		w.step(DT)
		t += DT
	var bico0 := f.nose_angle_deg()
	f.input.haul_speed = 3.0
	var b_antes := f.nose_angle_deg()
	_rodar(w, 0.3)
	var giro_toque := absf(_dif(f.nose_angle_deg(), b_antes)) / 0.3
	var bico_travado := f.nose_angle_deg()
	var p0 := f.sky_position_deg()
	var rumos: Array[float] = []
	var az_max := 0.0
	var el_min := 90.0
	var anterior := p0
	for i in roundi(segundos / 0.25):
		_rodar(w, 0.25)
		var p := f.sky_position_deg()
		var d := p - anterior
		if d.length() > 0.5:
			# azimute vale menos no alto do céu: corrige por cos(elevação)
			rumos.append(rad_to_deg(atan2(d.x * cos(deg_to_rad(p.y)), d.y)))
		anterior = p
		az_max = maxf(az_max, absf(p.x))
		el_min = minf(el_min, p.y)
	f.input.clear()
	return {"bico0": bico_travado, "bico_antes_do_toque": bico0, "bico1": f.nose_angle_deg(), "giro_toque": giro_toque, "rumos": rumos,
		"az_max": az_max, "el_min": el_min, "andou": f.sky_position_deg() - p0}


func test_puxando_a_pipa_vai_para_onde_o_bico_parou() -> void:
	for alvo in [-60.0, 50.0, 0.0]:
		var w := _voo()
		var r := _mirar_e_puxar(w, alvo, 2.0)
		var rumos: Array[float] = r["rumos"]
		print("      [mira %.0f°] bico %.0f° → %.0f°; giro logo após o toque %.0f°/s; rumo: %s; andou %s" % [
			alvo, r["bico0"], r["bico1"], r["giro_toque"], rumos.map(func(x): return roundi(x)), r["andou"]])
		assert_true(rumos.size() >= 4, "andou durante a puxada")
		var media := 0.0
		for x in rumos:
			media += x
		media /= maxf(1.0, rumos.size())
		for x in rumos:
			assert_true(absf(_dif(x, media)) < 20.0, "trajetória reta (rumo %.0f°, média %.0f°)" % [x, media])
		assert_true(absf(_dif(media, r["bico0"])) < 45.0, "vai para onde o bico aponta (rumo %.0f°, bico %.0f°)" % [media, r["bico0"]])
		assert_true(absf(_dif(r["bico0"], r["bico_antes_do_toque"])) < 60.0, "puxando, o giro freia logo")
		# (o "para cima" do céu muda com a posição da pipa, por isso a folga)
		assert_true(absf(_dif(r["bico1"], r["bico0"])) < 35.0, "o bico não vira durante a puxada")
		assert_true(w.is_finite_state())


func test_o_vento_deixa_ir_bem_para_o_lado() -> void:
	for alvo in [-90.0, 90.0]:
		var w := _voo()
		var r := _mirar_e_puxar(w, alvo, 4.0)
		print("      [para o lado %.0f°] chegou a %.0f° de azimute; elevação mínima %.0f°" % [alvo, r["az_max"], r["el_min"]])
		assert_true(r["az_max"] > 30.0, "foi longe para o lado (%.0f°)" % r["az_max"])
		assert_true(r["el_min"] > -5.0)


func test_tocar_rapido_tenteia_e_nao_roda() -> void:
	# D-049: dez toques rápidos (um para cada lado): o bico balança em volta
	# da direção em que estava, sem rodar.
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var b0 := f.nose_angle_deg()
	var maior := 0.0
	var lado := 1.0
	for k in 10:
		f.input.kick_spin = lado
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		lado = -lado
		for i in roundi(0.15 / DT):
			w.step(DT)
			maior = maxf(maior, absf(_dif(f.nose_angle_deg(), b0)))
	f.input.kick_spin = 0.0
	print("      [tenteio rápido] 10 toques: o bico saiu no máximo %.0f° da direção" % maior)
	assert_true(maior > 15.0, "o bico balança")
	assert_true(maior < 60.0, "não roda (%.0f°)" % maior)
	assert_true(w.is_finite_state())

func test_tenteio_murcha_um_lado() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var maior := 0.0
	for k in 3:
		f.input.kick_spin = 1.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		for i in roundi(0.2 / DT):
			w.step(DT)
			maior = maxf(maior, absf(rad_to_deg(f.kite.roll_angle())))
	f.input.kick_spin = 0.0
	_rodar(w, 3.0)
	var depois := absf(rad_to_deg(f.kite.roll_angle()))
	print("      [murcha] inclinação no tenteio até %.0f°; depois de parar %.0f°" % [maior, depois])
	assert_true(maior > 8.0, "girando, a pipa murcha de um lado (%.0f°)" % maior)
	assert_true(w.is_finite_state())


## D-042: largada — puxou forte e mandou linha logo depois: coice para a frente.
func test_largada_da_coice() -> void:
	var com := _coice(true)
	var sem := _coice(false)
	print("      [largada] avanço para a frente em 0,6 s: com puxada antes %.1f m, sem %.1f m" % [com, sem])
	assert_true(com > sem + 0.5, "na largada a pipa dá um coice para a frente")


func _coice(puxar_antes: bool) -> float:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	if puxar_antes:
		f.input.haul_speed = 5.0
		_rodar(w, 0.5)
	f.input.haul_speed = -3.0
	var bico := f.kite.rotation * Vector3.UP
	var p0 := f.kite.position
	var l0 := f.line_length()
	var paralinha := (f.kite.position - f.hand_position).normalized()
	var dir0 := f.kite.lunge_dir()
	_rodar(w, 0.6)
	f.input.clear()
	var dp := f.kite.position - p0
	print("      [largada %s] andou %.1f m (ao longo da linha %.1f m, bico·linha %.2f); linha %.1f → %.1f m" % [
		"com" if puxar_antes else "sem", dp.length(), dp.dot(paralinha), bico.dot(paralinha), l0, f.line_length()])
	if puxar_antes:
		assert_eq(f.lunges, 1, "deu uma largada")
	return dp.dot(dir0)


## D-050: cada toque duplo anda 30° a direção do bico; 12 duplos = uma volta.
## Entre os duplos o bico pode balançar, mas a direção vai andando.
func test_toques_duplos_viram_o_bico_de_30_em_30() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var giro := 0.0
	var antes := f.nose_angle_deg()
	for k in 12:
		for toque in 2:
			f.input.kick_spin = 1.0
			f.input.kick_base_shift = 0.0 if toque == 0 else 30.0
			f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
			for i in roundi((0.12 if toque == 0 else 0.3) / DT):
				w.step(DT)
				var agora := f.nose_angle_deg()
				giro += wrapf(agora - antes, -180.0, 180.0)
				antes = agora
	f.input.kick_spin = 0.0
	f.input.kick_base_shift = 0.0
	print("      [toques duplos] 12 duplos: o bico virou %.0f°" % giro)
	assert_true(absf(giro) > 330.0 and absf(giro) < 420.0, "de 30 em 30, 12 duplos = uma volta (%.0f°)" % giro)
	assert_true(w.is_finite_state())


## D-052: duplos seguidos viram sempre para o mesmo lado, mesmo com o 1º
## toque de cada duplo indo para o outro lado (como acontece na tela).
func test_duplos_seguidos_levam_o_bico_longe() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var giro := 0.0
	var antes := f.nose_angle_deg()
	var sentido := -1.0
	var dir_volta := 0.0
	for k in 4:
		sentido = -sentido
		f.input.kick_spin = sentido
		f.input.kick_base_shift = 0.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		for i in roundi(0.15 / DT):
			w.step(DT)
		if dir_volta != 0.0:
			sentido = dir_volta
		dir_volta = sentido
		f.input.kick_spin = sentido
		f.input.kick_base_shift = 30.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		for i in roundi(0.5 / DT):
			w.step(DT)
			var agora := f.nose_angle_deg()
			giro += wrapf(agora - antes, -180.0, 180.0)
			antes = agora
	f.input.kick_spin = 0.0
	f.input.kick_base_shift = 0.0
	print("      [duplos seguidos] 4 duplos: o bico foi a %.0f°" % absf(giro))
	assert_true(absf(giro) > 120.0 and absf(giro) < 200.0, "4 duplos = bico em ~150° (%.0f°)" % absf(giro))
	assert_true(w.is_finite_state())


## D-054: depois do tenteio, sem puxar, a pipa não dispara para onde o bico
## aponta (antes acelerava sozinha, "como vento forte").
func test_tenteio_sem_puxar_nao_dispara() -> void:
	var com := _velocidade_depois_do_tenteio(true)
	var sem := _velocidade_depois_do_tenteio(false)
	print("      [sem puxar] velocidade máxima depois do tenteio: com freio %.1f m/s, sem freio %.1f m/s" % [com, sem])
	assert_true(com < 0.8 * sem, "o freio deixa a pipa mais calma")
	assert_true(com > 0.5, "mas ela ainda anda")


func _velocidade_depois_do_tenteio(com_freio: bool) -> float:
	var def := KiteDefinition.pipa_rio()
	if not com_freio:
		def.nose_drag_rate = 0.0
	var w := SimWorld.create_flight(WindField.new(5.0, 0.15, 2), def, 30.0, 45.0, 0.0, 4, true, 3.0)
	_rodar(w, 12.0)
	var f: Flyer = w.flyers[0]
	f.input.kick_spin = 1.0
	f.input.kick_base_shift = 60.0
	f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
	var maior := 0.0
	for i in roundi(2.5 / DT):
		w.step(DT)
		maior = maxf(maior, f.kite.velocity.length())
	f.input.kick_spin = 0.0
	f.input.kick_base_shift = 0.0
	return maior


## D-055: mandando linha a pipa gira para o lado em que o bico aponta —
## tanto para a direita quanto para a esquerda.
func test_mandar_linha_gira_para_o_lado_do_bico() -> void:
	var dir := _giro_mandando(1.0)
	var esq := _giro_mandando(-1.0)
	print("      [lados] mandando linha com o bico para a direita: %.0f°; para a esquerda: %.0f°" % [dir, esq])
	assert_true(dir > 20.0, "bico à direita: gira para a direita (%.0f°)" % dir)
	assert_true(esq < -20.0, "bico à esquerda: gira para a esquerda (%.0f°)" % esq)


func _giro_mandando(lado: float) -> float:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	_tentear(w, f, lado)
	var b0 := f.nose_angle_deg()
	f.input.haul_speed = -3.0
	var giro := 0.0
	var antes := b0
	for i in roundi(0.4 / DT):
		w.step(DT)
		var agora := f.nose_angle_deg()
		giro += wrapf(agora - antes, -180.0, 180.0)
		antes = agora
	f.input.clear()
	return giro


## D-058: parada, sem comando, a pipa não roda para lado nenhum.
func test_parada_nao_tende_a_rodar() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var giro := 0.0
	var antes := f.nose_angle_deg()
	for i in roundi(8.0 / DT):
		w.step(DT)
		var agora := f.nose_angle_deg()
		giro += wrapf(agora - antes, -180.0, 180.0)
		antes = agora
	print("      [parada] 8 s sem comando: o bico girou %.0f° no total, está em %.0f°" % [giro, f.nose_angle_deg()])
	assert_true(absf(giro) < 90.0, "não rodou sozinha (%.0f°)" % giro)
	assert_true(absf(f.nose_angle_deg()) < 35.0, "bico para cima")


## D-058: tenteando com o bico para cima (toques simples), a pipa não roda.
func test_tentear_com_bico_para_cima_nao_roda() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var giro := 0.0
	var antes := f.nose_angle_deg()
	var lado := 1.0
	for k in 16:
		f.input.kick_spin = lado
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		lado = -lado
		for i in roundi(0.4 / DT):
			w.step(DT)
			var agora := f.nose_angle_deg()
			giro += wrapf(agora - antes, -180.0, 180.0)
			antes = agora
	f.input.kick_spin = 0.0
	print("      [tenteio para cima] 16 toques: o bico terminou a %.0f° (giro somado %.0f°)" % [f.nose_angle_deg(), giro])
	assert_true(absf(giro) < 60.0, "não rodou (%.0f°)" % giro)


## D-070: com o bico para a direita (toques duplos), tenteando com toques
## simples o bico FICA para a direita, balançando em volta dela.
func test_bico_de_lado_fica_tenteando() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	for k in 3:   # bico uns 90° para um lado com toques duplos
		f.input.kick_spin = 1.0
		f.input.kick_base_shift = 30.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		_rodar(w, 0.4)
	var de_lado := f.nose_angle_deg()
	f.input.kick_base_shift = 0.0
	var lado := -1.0
	var menor := absf(de_lado)
	var soma := 0.0
	for k in 12:
		f.input.kick_spin = lado
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		lado = -lado
		_rodar(w, 0.35)
		var b := f.nose_angle_deg()
		menor = minf(menor, absf(b))
		soma += b
	f.input.kick_spin = 0.0
	print("      [bico fica] de %.0f°: tenteando, média %.0f°, o mais perto do alto %.0f°" % [de_lado, soma / 12.0, menor])
	assert_true(absf(de_lado) > 60.0, "o bico foi para o lado (%.0f°)" % de_lado)
	assert_true(absf(soma / 12.0 - de_lado) < 25.0, "tenteando, fica em volta da direção escolhida")
	# (D-076: mira um pouco para cima para não afundar, mas não volta ao alto)
	assert_true(menor > 20.0, "não volta para cima sozinho com os toques")


## D-070: para voltar o bico para cima, toques duplos para o outro lado.
func test_duplos_para_o_outro_lado_trazem_o_bico_de_volta() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	for k in 4:
		f.input.kick_spin = 1.0
		f.input.kick_base_shift = 30.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		_rodar(w, 0.35)
	var ida := f.nose_angle_deg()
	for k in 4:
		f.input.kick_spin = -1.0
		f.input.kick_base_shift = 30.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		_rodar(w, 0.35)
	f.input.kick_spin = 0.0
	f.input.kick_base_shift = 0.0
	print("      [volta com duplos] foi a %.0f°, voltou a %.0f°" % [ida, f.nose_angle_deg()])
	assert_true(absf(ida) > 90.0, "4 duplos levam o bico longe (%.0f°)" % ida)
	assert_true(absf(f.nose_angle_deg()) < 40.0, "4 duplos de volta trazem para cima (%.0f°)" % f.nose_angle_deg())


## D-074: medido no vídeo do Pipa Combate — cada balanço do tenteio vai uns
## 40°, chega em uns 0,15 s e para seco (sem passar muito do ponto).
func test_balanco_do_tenteio_como_no_video() -> void:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	var b0 := f.nose_angle_deg()
	f.input.kick_spin = 1.0
	f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
	var serie: Array[float] = []
	for i in roundi(0.5 / DT):
		w.step(DT)
		serie.append(absf(_dif(f.nose_angle_deg(), b0)))
	f.input.kick_spin = 0.0
	var final := serie[serie.size() - 1]
	var maior := 0.0
	var t90 := -1.0
	for i in serie.size():
		maior = maxf(maior, serie[i])
		if t90 < 0.0 and serie[i] >= 0.9 * final:
			t90 = (i + 1) * DT
	print("      [balanço] foi %.0f° (pico %.0f°) e chegou a 90%% em %.2f s" % [final, maior, t90])
	assert_true(final > 32.0 and final < 50.0, "balança uns 40° (%.0f°)" % final)
	assert_true(t90 > 0.0 and t90 < 0.22, "rápido: chega em ~0,15 s (%.2f s)" % t90)
	assert_true(maior - final < 10.0, "para seco, sem passar muito (%.0f° a mais)" % (maior - final))



## D-076: tenteando com o bico para o lado (para ir até a mão do outro), a
## pipa vai para o lado sem afundar e sem rodar sozinha.
func _de_lado_tenteando(segura: bool) -> Array:
	var w := _voo()
	var f: Flyer = w.flyers[0]
	f.kite.segura_altura = segura
	for k in 3:   # direção uns 90° para o lado (toques duplos)
		f.input.kick_spin = 1.0
		f.input.kick_base_shift = 30.0
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		_rodar(w, 0.3)
	f.input.kick_base_shift = 0.0
	var y0 := f.kite.position.y
	var x0 := f.kite.position.x
	var lado := -1.0
	var bico_min := 999.0
	var bico_max := -999.0
	for k in 16:   # 4 s tenteando
		f.input.kick_spin = lado
		f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		lado = -lado
		_rodar(w, 0.25)
		bico_min = minf(bico_min, absf(f.nose_angle_deg()))
		bico_max = maxf(bico_max, absf(f.nose_angle_deg()))
	f.input.kick_spin = 0.0
	return [f.kite.position.y - y0, absf(f.kite.position.x - x0), bico_min, bico_max]


func test_de_lado_tenteando_nao_afunda_nem_roda() -> void:
	var sem: Array = _de_lado_tenteando(false)
	var com: Array = _de_lado_tenteando(true)
	print("      [de lado, 4 s tenteando] sem ajuda: altura %+.1f m, andou %.1f m, bico %.0f°–%.0f° | com: altura %+.1f m, andou %.1f m, bico %.0f°–%.0f°" % [sem[0], sem[1], sem[2], sem[3], com[0], com[1], com[2], com[3]])
	assert_true(com[0] > -4.0, "não afunda (%.1f m)" % com[0])
	assert_true(com[0] > sem[0], "afunda menos que sem a mira para cima")
	assert_true(com[1] > 3.0, "vai para o lado (%.1f m)" % com[1])
	assert_true(com[3] < 150.0, "não roda sozinha: o bico não passa de 150° (%.0f°)" % com[3])


## D-108/D-109: toque duplo vira para o LADO DA TELA tocado — medido como o
## pipeiro vê (projeção do bico de verdade olhando da mão para a pipa), na
## pipa do jogo. Bico à direita + duplos do lado esquerdo = bico à esquerda,
## passando por cima; e o contrário.
func test_duplo_vira_para_o_lado_tocado_como_o_pipeiro_ve() -> void:
	const Livre := preload("res://game/match/livre.gd")
	for lado_inicial in [1.0, -1.0]:
		var modo := FreeMode.new(1, 5, false)
		for i in roundi(6.0 / DT):
			modo.update(DT)
		var f: Flyer = modo.you()
		var volta := 0.0
		# 1) dois duplos do lado inicial
		for k in 2:
			volta = _duplo_na_tela(modo, f, lado_inicial, volta, k > 0)
		var depois: float = _bico_visto(f)
		# 2) quatro duplos do outro lado
		var menor := 999.0
		for k in 4:
			volta = _duplo_na_tela(modo, f, -lado_inicial, volta, k > 0)
			menor = minf(menor, absf(_bico_visto(f)))
		var fim: float = _bico_visto(f)
		print("      [duplo do lado tocado] lado %+.0f: bico a %.0f°; 4 duplos do outro lado: %.0f° (passou a %.0f° do alto); sinal %.0f" % [
			lado_inicial, depois, fim, menor, Livre.sinal_tela(f.kite)])
		assert_true(depois * lado_inicial > 40.0, "2 duplos de um lado: o bico vai para esse lado (%.0f°)" % depois)
		assert_true(fim * -lado_inicial > 40.0, "4 duplos do outro lado: o bico vai para lá (%.0f°)" % fim)
		assert_true(menor < 40.0, "passou por cima (%.0f° do alto)" % menor)
		assert_true(modo.world.is_finite_state())


## Ângulo do bico de verdade como o pipeiro vê (0 = cima, + = direita).
func _bico_visto(f: Flyer) -> float:
	var frente := f.kite.line_dir
	var direita := frente.cross(Vector3.UP).normalized()
	var cima := direita.cross(frente).normalized()
	var bico := f.kite.rotation * Vector3.UP
	return rad_to_deg(atan2(bico.dot(direita), bico.dot(cima)))


## Um toque duplo como na tela, tocando do lado `lado` (-1 esquerda, +1 direita).
func _duplo_na_tela(modo: FreeMode, f: Flyer, lado: float, volta: float, seguindo: bool) -> float:
	const Livre := preload("res://game/match/livre.gd")
	f.input.kick_side = -1.0
	f.input.kick_spin = -1.0
	f.input.kick_scale = 1.0
	f.input.kick_base_shift = 0.0
	f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, modo.world.time)
	for i in roundi(0.15 / DT):
		modo.update(DT)
	var na_tela := Livre.sentido_duplo(Livre.bico_na_tela(f.kite), lado, volta, seguindo)
	var s := Livre.sinal_tela(f.kite) * na_tela
	f.input.kick_side = s
	f.input.kick_spin = s
	f.input.kick_base_shift = 45.0
	f.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, modo.world.time)
	for i in roundi(0.5 / DT):
		modo.update(DT)
	f.input.kick_base_shift = 0.0
	return na_tela
