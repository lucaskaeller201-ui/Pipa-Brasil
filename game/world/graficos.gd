extends RefCounted
## D-243: o que cada modo gráfico usa na tela: resolução do 3D, antisserrilhado,
## filtro das texturas e sombra do sol. Antes ficava dentro do livre.gd; aqui
## as capturas de comparação usam exatamente as mesmas contas do jogo.
##
## No celular (versão Web, renderizador Compatibility):
## - o FXAA não existe nesse renderizador (a tela saía igual com ou sem ele);
##   o antisserrilhado que funciona é o MSAA;
## - o filtro anisotrópico vem da configuração do projeto
##   (rendering/textures/default_filters/anisotropic_filtering_level = 8×), não
##   do viewport;
## - D-243: a tela já é limitada a 2× (D-165); com o 3D em 0,66 dela, no iPhone
##   (3× de verdade) o 3D saía com 44% dos pontos em cada direção: era isso o
##   "pixelado e desfocado até de perto". Ultra 0,66 → 0,85 com MSAA 2×, Alto
##   0,8, Leve 0,65 → 0,7. A resolução dinâmica (D-139) e os degraus de calor
##   (D-233) continuam baixando sozinhos se o aparelho esquentar.
## - D-244: o Lucas quer mais pontos ainda: Ultra 1,0 (o 3D na tela inteira,
##   2× no iPhone, 2,25× mais pontos que a 0.93) e Alto 0,9.
## - D-251: Ultra com MSAA 4× e Alto com 2×; a imagem só fica mais leve se o
##   jogo não segurar 30 quadros (livre.gd, _resolucao_dinamica).


static func aplicar(vp: Viewport, nivel: String, celular: bool) -> void:
	if celular:
		match nivel:
			"ultra":
				# D-251: MSAA 4× (era 2×): bordas e linhas lisas; na placa de vídeo
				# do iPhone (desenha em blocos na memória rápida) custa pouco
				vp.msaa_3d = Viewport.MSAA_4X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
				vp.scaling_3d_scale = 1.0   # D-244: a tela inteira (era 0,85)
				vp.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
				RenderingServer.directional_shadow_atlas_set_size(1024, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			"alto":
				vp.msaa_3d = Viewport.MSAA_2X   # D-251: sem serrilhado também no Alto
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
				vp.scaling_3d_scale = 0.9   # D-244: era 0,8
				vp.anisotropic_filtering_level = Viewport.ANISOTROPY_4X
				RenderingServer.directional_shadow_atlas_set_size(2048, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			_:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
				vp.scaling_3d_scale = 0.7
				vp.anisotropic_filtering_level = Viewport.ANISOTROPY_2X
				RenderingServer.directional_shadow_atlas_set_size(1024, true)
				RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		return
	match nivel:
		"ultra":
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.scaling_3d_scale = 1.0
			vp.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		"alto":
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_scale = 1.0
			vp.anisotropic_filtering_level = Viewport.ANISOTROPY_4X
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		_:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_scale = 0.8
			vp.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
