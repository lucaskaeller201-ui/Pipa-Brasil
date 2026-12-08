extends "res://tests/test_case.gd"
## D-082: quanto custa um passo da física no jogo (7 pipas, cenário com
## obstáculos). No iPhone (WebAssembly, um núcleo) costuma ser 2–3× mais
## lento que no computador do CI. Só mede e imprime; o limite é folgado.

const DT := 1.0 / 120.0


func test_custo_do_passo_da_fisica() -> void:
	var B = load("res://game/world/bairro.gd")
	var raiz := Node3D.new()
	var modo := FreeMode.new(6, 7, true)
	modo.world.substeps = 3   # como no jogo (D-086)
	modo.world.leve = true
	modo.passadas_extras = 4
	for p in modo.players:
		if p["flyer"] != null:
			(p["flyer"] as Flyer).extra_sweeps = 4
	B.criar(raiz, modo.players.size(), 7)
	modo.world.obstacles = B.obstaculos
	var DT := 1.0 / 60.0   # como no jogo (60 passos × 3 subpassos)
	for k in roundi(8.0 / DT):
		modo.update(DT)
	var partes := {"total": 0, "sem obstáculos": 0}
	modo.world.medir = true
	var t0 := Time.get_ticks_usec()
	for k in 600:
		modo.update(DT)
	partes["total"] = Time.get_ticks_usec() - t0
	modo.world.medir = false
	var fisica := 0
	for k in modo.world.perfil:
		fisica += int(modo.world.perfil[k])
	for k in modo.world.perfil:
		print("      [desempenho] %s: %.2f ms por passo" % [k, float(modo.world.perfil[k]) / 600.0 / 1000.0])
	print("      [desempenho] fora da física (bots, modo): %.2f ms por passo" % [float(partes["total"] - fisica) / 600.0 / 1000.0])
	var obs = modo.world.obstacles
	modo.world.obstacles = null
	t0 = Time.get_ticks_usec()
	for k in 600:
		modo.update(DT)
	partes["sem obstáculos"] = Time.get_ticks_usec() - t0
	modo.world.obstacles = obs
	var por_passo := float(partes["total"]) / 600.0 / 1000.0
	var sem := float(partes["sem obstáculos"]) / 600.0 / 1000.0
	var particulas := 0
	for f in modo.world.flyers:
		for c in (f as Flyer).chains():
			particulas += (c as ParticleChain).pos.size()
	print("      [desempenho] um passo de física (1/60 s): %.2f ms (sem obstáculos %.2f ms); %d pipas, %d pontos de linha/rabiola" % [por_passo, sem, modo.world.flyers.size(), particulas])
	print("      [desempenho] por segundo de jogo: %.0f ms de física (no celular, uns %.0f–%.0f ms)" % [por_passo * 60.0, por_passo * 120.0, por_passo * 180.0])
	assert_true(por_passo < 20.0, "passo de física razoável")
	raiz.free()



## D-082: comparação de estabilidade entre jeitos de rodar a física: com
## menos subpassos (mais leve) as pipas têm que voar como com 4.
func _voo(passo: float, sub: int) -> Array:
	var modo := FreeMode.new(6, 3, true)
	modo.world.substeps = sub
	var elev := 0.0
	var n := 0
	var pior := 0.0
	for k in roundi(30.0 / passo):
		modo.update(passo)
		if k * passo > 10.0:
			for f in modo.world.flyers:
				var fl: Flyer = f
				if fl.cut or fl.line == null:
					continue
				elev += fl.elevation_deg()
				n += 1
				pior = maxf(pior, fl.kite.velocity.length())
	return [elev / maxf(n, 1.0), pior]


func test_voo_estavel_com_menos_subpassos() -> void:
	var base := _voo(1.0 / 120.0, 4)
	var dois := _voo(1.0 / 120.0, 2)
	var leve := _voo(1.0 / 60.0, 2)
	print("      [estabilidade] elevação média das pipas / maior velocidade: 120 Hz×4 %.0f° %.1f m/s · 120 Hz×2 %.0f° %.1f m/s · 60 Hz×2 %.0f° %.1f m/s" % [base[0], base[1], dois[0], dois[1], leve[0], leve[1]])
	assert_true(absf(dois[0] - base[0]) < 8.0, "120 Hz × 2 voa como 120 Hz × 4")
	assert_true(dois[1] < 40.0, "nada explode")


## D-155: no iPhone o navegador segura o jogo inteiro (o arquivo .pck) na
## memória e recarrega a página passando de ~300 MB. Na 0.47 as texturas
## foram para o formato da placa de vídeo nos DOIS formatos (computador e
## celular) e os dados da web foram de 161 para 242 MB: o site reiniciava toda
## hora. A web leva só o formato de celular e as texturas pequenas na tela têm
## tamanho limitado; este teste não deixa crescer de novo.
func test_jogo_da_web_cabe_no_iphone() -> void:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	var web := ""
	for sec in cfg.get_sections():
		if sec.begins_with("preset.") and not sec.ends_with(".options") and String(cfg.get_value(sec, "platform", "")) == "Web":
			web = sec + ".options"
	assert_true(web != "", "tem a exportação para a web")
	assert_false(bool(cfg.get_value(web, "vram_texture_compression/for_desktop", true)), "a web não leva o formato de computador (dobrava o tamanho)")
	assert_true(bool(cfg.get_value(web, "vram_texture_compression/for_mobile", false)), "a web leva o formato de celular")
	# D-163: sem app offline (service worker): ele guardava o jogo de novo na
	# memória do Safari ao carregar e abria a versão velha (carga dupla)
	assert_false(bool(cfg.get_value(web, "progressive_web_app/enabled", true)), "sem app offline na web")
	assert_true(FileAccess.file_exists("res://tools/web/index.service.worker.js"), "desinstalador do app offline antigo")
	assert_true(String(cfg.get_value(web, "html/head_include", "")).contains("unregister"), "a página desinstala o app offline antigo")
	# D-165: a tela do iPhone (3×) é desenhada em 2× (2,25× menos pontos)
	assert_true(String(cfg.get_value(web, "html/head_include", "")).contains("devicePixelRatio"), "tela limitada a 2×")
	var total := 0
	var sem_compressao: Array = []
	var pilha: Array = ["res://assets", "res://game"]
	while not pilha.is_empty():
		var pasta: String = pilha.pop_back()
		var d := DirAccess.open(pasta)
		if d == null:
			continue
		for sub in d.get_directories():
			pilha.append(pasta + "/" + sub)
		for arq in d.get_files():
			if not arq.ends_with(".import"):
				continue
			var imp := ConfigFile.new()
			if imp.load(pasta + "/" + arq) != OK:
				continue
			if String(imp.get_value("remap", "importer", "")) == "texture" and int(imp.get_value("params", "compress/mode", 0)) == 0 \
					and not pasta.contains("/ceus") and not pasta.contains("/ui") and not pasta.contains("/miniaturas"):   # D-203: miniaturas só no 2D
				sem_compressao.append(arq)
			for dest in imp.get_value("deps", "dest_files", []):
				var caminho := String(dest)
				if caminho.contains(".s3tc."):
					continue
				var f := FileAccess.open(caminho, FileAccess.READ)
				if f != null:
					total += f.get_length()
	print("      [web] dados do jogo na web: %.0f MB; texturas 3D sem compressão: %d" % [total / 1048576.0, sem_compressao.size()])
	assert_true(total < 75 * 1048576, "os dados da web cabem no iPhone (era 242 MB na 0.47; 90 na 0.53)")
	assert_eq(sem_compressao.size(), 0, "nenhuma textura 3D sem compressão: %s" % [sem_compressao.slice(0, 5)])
