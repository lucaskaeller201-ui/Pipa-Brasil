# Sons do PIPA BRASIL

- Efeitos (`assets/sons/*.ogg`): feitos por síntese no próprio projeto com
  `tools/sons/gerar_sons.py` (numpy/scipy). Domínio público (CC0).
- Vozes das conversas (`assets/sons/vozes/`): geradas com o Piper
  (https://github.com/rhasspy/piper, licença MIT), voz pt_BR "faber" medium
  (modelo MIT; gravações do conjunto de vozes da NabuCasa, CC0). Os textos
  das conversas foram escritos para o jogo (`tools/sons/vozes/conversas.json`).

- tenteio_1..3, carretilha_puxar_loop, carretilha_mandar_loop (D-194): síntese
  em tools/sons/gerar_sons.py (função carretilha), domínio público (CC0). As
  medidas (faixa de frequência, ataque, queda, cliques por segundo) vieram de
  um vídeo de referência; nenhum trecho de áudio dele foi usado.

- trovao_1..3, trovao_longe_1..2, chuva_loop (D-352): síntese em
  tools/sons/gerar_tempestade.py (ruído marrom com várias ondas de ronco,
  estalo inicial nos de perto; chuva = chiado filtrado com gotinhas),
  domínio público (CC0).
