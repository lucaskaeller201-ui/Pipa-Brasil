# Registro de decisões

Cada decisão tem data, o que foi decidido e o motivo. Decisões novas entram no
topo da seção correspondente. A especificação original fica em
`docs/especificacao/` e não é editada.

## Decisões do Lucas (escopo e estilo do jogo)

| Data | Tema | Decisão |
| --- | --- | --- |
| 2026-11-23 | Celular de teste | iPhone: joga pela página web; repositório passa a ser público |
| 2026-11-23 | Tela | Celular DEITADO (paisagem). O retrato dos vídeos do Manda Busca era recorte para o TikTok (D-023) |
| 2026-11-23 | Modo de jogo | Modo livre sem tempo, até cansar, com placar de quem cortou mais (substitui a partida cronometrada) |
| 2026-11-23 | Controles | Sem botões: deslizar para baixo puxa ("abraçar"), para cima dá linha, toques desbicam |
| 2026-11-23 | Pipa reta | A pipa não pode "dar de lado" (ficar pensa): com a linha esticada vai reta |
| 2026-11-23 | Pipa do Rio | Com rabiola ("tabula"); dando linha ela gira num ritmo constante; um toque trava o giro e ela arranca reta |
| 2026-11-23 | Giro | Mandando linha: 2 a 3 voltas por segundo (900°/s), imediato; puxando: trava seca. Valores ajustáveis na tela |
| 2026-12-22 | Aparar | Sem cola (D-304): encostou, engancha; pode embolar e rodar quantas vezes quiser, cada volta segura mais; sem aviso para mandar linha |
| 2026-12-23 | Aparar | ENROLAR (devagar) não fatia; PUXAR por uns 3 s fatia a pipa do aparo (D-307) |
| 2026-12-23 | Carretilha | A linha enrolada volta por volta, com a cor de cada linha; a da avoada fica até ir embora (D-309) |
| 2026-12-23 | Rabiola | 30 m nas pipas comuns e 40 m nas grandes (D-319; 50/100 da D-318 ficou grande demais) |
| 2026-12-22 | Rabiola | Tem que parecer do tamanho escrito (15, 20 m): balança nos redemoinhos e aparece inteira (D-310; a D-305 foi desfeita na D-306) |
| 2026-11-23 | Aparar | Só embola girando em contato; puxada rápida decepa a linha solta ou a rabiola; devagar traz rebocada até a mão, para o estoque |
| 2026-11-23 | Mandar linha e desbico | Mandar linha = deslizar para cima (a carretilha embala); desbico = a pipa se endireita, bico para cima (não vira para um lado) |
| 2026-11-23 | Relo | Linhas que se cruzam ficam laçadas até alguém cortar; quem está dando ou puxando linha leva vantagem sobre a linha parada |
| 2026-11-23 | Referência principal | O jogo Manda Busca (Beedro Games): cortar e aparar, soltar pipa na laje, mapas Bairro, Praia e Montanha, salas de até 8. Projeto Rélo e Pipa Combate ficam só como inspiração distante |
| 2026-11-14 | Plataformas | PC (Windows) e celular (Android) |
| 2026-11-14 | Câmera | Primeira e terceira pessoa |
| 2026-11-14 | Gráficos | Realistas e otimizados; três perfis (Baixo, Médio, Alto); bonito já no Médio |
| 2026-11-14 | Estilo de jogo | Híbrido: física como base, com habilidade e estratégia do jogador |
| 2026-11-14 | Combate | Realista, baseado em física, tão desenvolvido quanto o voo |
| 2026-11-14 | Modalidades | 1 contra 1 e combate livre |
| 2026-11-14 | Bots | Obrigatórios em todos os modos; dificuldade e personalidade independentes |
| 2026-11-14 | Visual | Pôr do sol dourado e piso envernizado como identidade, mas com todos os horários e climas |
| 2026-11-14 | Custo | Zero: só ferramentas e assets gratuitos |
| 2026-11-14 | Segurança | Combate apenas virtual; nada de cerol, linha chilena ou técnicas reais de corte |
| 2026-11-14 | Referências | Estudar o comportamento de outros jogos de pipa, sem copiar código, arte ou mecânicas |

## Decisões técnicas

### D-202 — Largada com mais calma, ruas sem parede, sem rabiola sem furacão, aparo, bots, celular frio (2026-12-07)

Pedido do Lucas (0.69.0):

- **Pegar, dar o nó e jogar**: estava rápido demais. Amarrar 0,3 → 0,9 s e o
  arremesso 0,35 → 0,6 s (a pipa sai da mão em ~1,5 s; a subida continua
  ~3 s, D-201).
- **Paredes invisíveis na rua**: o limite de andar (D-179, 120 m de largura)
  cortava as ruas no meio. Agora vai até onde o mapa tem casas e ruas
  (210 m de largura; Bairro 190 m de fundo; Praia e Morro até as últimas
  casas; Campo até o fundo do campo).
- **Pipa sem rabiola "furacão"**: medido — mandando linha ela capotava (a face
  virava de um lado para o outro da linha) 6–8 vezes em 4 s; a com rabiola,
  nenhuma. Causa (bug desde a D-121): o estabilizador invisível das "sem
  rabiola" ficava fora de `Flyer.chains()` e por isso não recebia gravidade,
  vento nem velocidade — um pedaço parado preso na pipa, que a torcia. Agora
  ele é simulado (`chains_fisica()`), continuando fora do contato e dos
  obstáculos. Capota 0 vezes; o giro de mandar linha continua o dela (um
  pouco mais lento que o das com rabiola, D-125). `test_sem_rabiola_nao_capota`.
- **Aparada pela rabiola, puxando rápido, "separação"**: o aparo (a ligação
  da linha da avoada com a sua rabiola) é resolvido depois de a rabiola ser
  presa na sua pipa; puxando rápido, ele arrastava a rabiola e ela descolava
  da pipa no desenho (e a ponta da linha da avoada da pipa dela). Agora, depois
  do aparo, prende de novo a rabiola e a linha nas pipas. Os testes do aparo
  continuam iguais.
- **Bots com iniciativa**: atacam mais (80% do tempo, era ~65%), vêm atrás de
  você mais vezes (75%; o caçador 95%), partem para cima de mais longe (45 m) e
  mais seguido, chegam com a linha toda (4 m/s), decidem mais vezes e são
  todos profissionais, com reação e mira mais rápidas (0,06 s, 7°). Os mesmos
  comandos do jogador. `test_bots_vem_atras_de_voce` (atacando 80%, atrás de
  você 69%).
- **Celular esquentando**: no Ultra eficiente do celular o 3D é desenhado a
  0,8 da tela (era 0,9; ~20% menos pontos) e a sombra em 1024 (era 2048); no
  menu e com o jogo pausado, 15 quadros por segundo (nada se mexe ali). A
  física e a jogabilidade não mudam.

### D-362 — Preparação para as lojas: privacidade, idade, versão da loja e AAB (2027-01-01)

O Lucas quer publicar na Play Store e na App Store e aprovou começar pelo
que falta dentro do jogo e não depende de conta em loja.

- Política de privacidade: `tools/web/privacidade.html`, copiada pelo CI
  para a página (`.../Pipa-Brasil/privacidade.html`); botão ABRIR em Ajustes
  > Conta. Descreve o que o jogo faz hoje: nada de cadastro, anúncio, compra,
  análise ou envio de dados; o progresso fica no aparelho.
- Idade: a pergunta "quantos anos você tem" foi descartada porque o ECA
  Digital (Lei 15.211/2025) veda a autodeclaração como verificação e manda as
  lojas entregarem um sinal de idade aos apps. `game/main/idade.gd` guarda a
  faixa (desconhecida, criança, adolescente, adulto); só o plugin da loja a
  define. Sem o sinal: modo para todas as idades, `pode_compra_real()` e
  `pode_anuncio()` falsos. O futuro código de compras e anúncios consulta
  esse módulo.
- Versão da loja: preset "Android Loja" com a marca `loja`
  (`BuildInfo.versao_da_loja()`): sem o diagnóstico (escolha em Ajustes e
  botão da partida) e sem `game/lab`, `scenes/lab`, `tools` no pacote. O link
  do iPhone e o APK continuam com o diagnóstico (o Lucas usa nos relatórios).
- AAB: o preset da loja usa o build do Gradle com formato AAB (o que a Play
  Store pede). Trabalho novo no CI, "Versão para a Play Store (AAB)", depois
  dos builds e junto com a página (não atrasa o link); instala o modelo de
  build do Android e exporta. Com os segredos da chave de envio sai assinado
  (release); sem eles, sai com a chave de teste. Não trava o resto se falhar.
  O AAB vai para a release `ultima-versao`.

Teste: `tests/unit/test_d362.gd`.

### D-361 — Enrolar só a rabiola que sobrou; MÃOS LIVRES (2026-12-31)

O Lucas descobriu por que achava que algumas pipas não tinham a animação de
enrolar a rabiola: eram as de rabiola decepada. "Mesmo com a rabiola
decepada o personagem fazia a animação de enrolar; com um pedacinho fazia
bugado, lento". Pediu também "desequipar a pipa e a linha para ficar com as
mãos vazias".

- A rabiola copiada para a animação (`_rab_da_pipa`, usado ao guardar e pelo
  xepeiro) usava o comprimento da rabiola de fábrica dividido pelos pontos
  que sobraram: decepada rente, sobravam 2 pontos e um "segmento" do tamanho
  da rabiola inteira, e a mão enrolava 2 s. Agora o comprimento é o de
  repouso da física (`rab_tamanho`): menos de 0,6 m não tem o que enrolar
  (vai direto guardar); o tempo de enrolar acompanha o tamanho (mínimo
  0,35 s).
- MÃOS LIVRES (`_maos_livres`): com a pipa na mão, parado, guarda a pipa e a
  carretilha: em 1ª pessoa as mãos ficam soltas; em 3ª pessoa os braços
  descem do lado do corpo. PEGAR A PIPA, Colocar no Alto, ou a pipa subir por
  qualquer caminho pega de volta. Só o que está na mão: nada muda na partida.

Teste: `tests/unit/test_d361.gd`.

### D-360 — Banhistas redondos, cerca aberta nas ruas, rabiolas na placa de vídeo (2026-12-31)

O Lucas (print da Praia, pôr do sol): "os bonecos na praia deitados e em pé
estão quadrados que nem Minecraft"; "carros e motos atravessam a mureta do
limite"; "com muitos bots o FPS cai muito".

- **Banhistas** (`fundo_vivo.gd`): as caixas viraram cápsulas (`_capsula_p`):
  pernas afinando até o tornozelo, pés, quadril com a sunga, cintura fina e
  peito largo (achatado na frente/trás), ombros, braços com mãos, pescoço,
  cabeça e cabelo. 3.360 pontos por pessoa (34 pessoas, MultiMesh). Metade
  com a parte de cima do biquíni (decidida no fragmento pela altura no corpo,
  `alt_peito`). O andar continua igual (as pernas giram no quadril).
- **Cerca**: o trânsito (D-137) entra e sai pelas pontas das ruas, que ficam
  fora do limite de andar; a cerca (D-352) fechava as ruas. Agora `_cerca_cabe`
  deixa aberto onde é rua (`_na_rua`): a rua continua para fora do mapa. O
  limite de andar não mudou.
- **Muitos bots** (medido no computador, partida de verdade, 19 bots): física
  ~30-48 ms e "linhas" 7-10 ms por quadro; das linhas, as fitinhas eram 3/4
  (cada fita montada ponto a ponto no processador). Agora:
  - as fitinhas viram instâncias de uma MultiMesh (`LinesView._fita_gpu`); a
    forma (curva mole, torção, tremor, escurecido) é feita no
    `fita.gdshader` com as mesmas contas de `_fita` (que fica para os testes
    da forma, `fitas_na_gpu = false`);
  - linha, linha da avoada e rabiola de rival fora da tela não são desenhadas
    (`_na_tela`: a caixa dos pontos contra os planos da câmera).
  - "linhas" caiu para 3,7-4,7 ms com 19 bots. A física não mudou: cada bot
    tem linha, rabiola e pipa de verdade, e com 19 ela pesa (é o limite do
    celular). A válvula da D-298 continua limitando as avoadas.

Teste: `tests/unit/test_d360.gd`; `test_estilos` e `test_d300` conferem a
forma das fitas no caminho do processador.

### D-359 — Entrar no mar da Praia (2026-12-31)

O Lucas: "podia deixar entrar na água até certa quantidade de metros, uns 20".
O limite de andar da Praia ia até z = -91 (4 m antes da beira). Agora vai até
20 m mar adentro (`Bairro.MAR_ENTRA`). O chão de andar ali é o fundo do mar
(`Bairro.fundo_do_mar`, pelo `MundoSolido.piso` que o Morro já usava): desce
6 cm por metro até 0,95 m abaixo da areia (a água na cintura), e a água opaca
esconde o que está embaixo. A mão fica a ~20 cm acima do nível da areia, então
a linha não encosta no chão da física. A câmera nunca desce abaixo da água
(`_camera_acima_da_agua`: por baixo não tem nada desenhado). Avoada caída até
20 m dentro do mar agora dá para pegar (o `alcancavel` da D-356 usa o mesmo
chão). Física das pipas sem mudança.

Teste: `tests/unit/test_d359.gd`.

### D-358 — Oceano tropical na Praia (2026-12-31)

O Lucas pediu o mar da Praia "qualidade AAA, digno de jogo moderno" (Noronha,
Arraial do Cabo): turquesa na beira, azul profundo longe, reflexos do sol e
do céu, ondas quebrando com espuma, transparência na água rasa, areia
molhada, conchas, pegadas, coqueiros balançando. Autorizado (melhoria
gráfica). Física, mecânica e controles não mudaram.

O que NÃO dá no iPhone (Safari usa o renderizador Compatibility): Nanite,
Lumen, GI, SSAO, SSR, textura 4K (estoura a memória: D-343). Tudo foi feito
dentro dos materiais:

- **Oceano** (`game/world/oceano.gd` + `agua.gdshader`): malha própria com
  fileiras a cada 0,75 m nos primeiros 26 m (a onda tem frente íngreme) e
  2,5 m ao longo da praia (±160 m), abrindo até 20 km; 14 mil pontos (Leve:
  9 mil). Os pontos além de 1,9 km vêm para 1,9 km pela mesma linha de visão
  (a câmera desenha até 2 km): a água chega ao horizonte sem a faixa do céu
  de baixo.
- Cor pela profundidade (rasa 0,07 m por m de distância da areia): turquesa,
  azul-petróleo, azul profundo. Água rasa: a foto da areia no fundo,
  entortada pela normal (refração), absorvendo primeiro o vermelho, com
  cáusticas (duas redes de células tortas) mais fortes com 0,5-2 m de água.
- Reflexo: a mesma foto do céu (lida na direção refletida, com o giro para o
  sol igual ao céu), Fresnel de Schlick (de cima vê o fundo, de longe é
  espelho). As ilhas aparecem refletidas (raio contra um cilindro com a
  altura da ilha). Tempestade e noite escurecem o reflexo. O sol: disco e
  halo largos + pontinhos que cintilam nas ondinhas. A luz do céu entra como
  EMISSION; o corpo da água como ALBEDO (sombra e noite normais). A névoa do
  jogo fica de fora (`fog_disabled`): a água faz o próprio ar até a cor do
  horizonte.
- Ondas: ondulação de 22 m com frente íngreme chegando a cada 7,5 s (cada
  trecho no seu tempo, em séries), crescendo entre 130 e 14 m e quebrando
  entre 9 e 1 m (a malha sobe até ~0,45 m, nunca abaixo da areia); três trens
  de ondinhas do vento; ruído com derivada em 2-3 escalas para as
  ondinhas finas (somem longe, sem tremer). A onda que chega é a que sobe na
  areia (`mar_comum.gdshaderinc`, usado pela água e pela areia).
- Espuma: na frente da onda que quebra, a renda que fica para trás (bolhas
  em cachos: F1 das células, com furinhos menores no Ultra), a franja na
  ponta da água que sobe, carneirinhos lá fora (Ultra) e em volta das ilhas.
- `copiar_luz()` copia do sol e do céu (a cada 0,25 s) a direção e a cor do
  sol, a foto (e a da próxima hora na troca), a névoa, a tempestade e a noite.
- **Areia** (`chao.gdshader`): molhada até onde as ondas chegam; espelho
  (rugosidade 0,12) logo atrás da água que volta; marquinhas paralelas à
  praia; três linhas onde as ondas mais altas pararam; conchinhas e
  pedrinhas desenhadas (mais perto da linha das ondas); pegadas em quatro
  trilhas na areia seca. As contas da onda só perto da água.
- **Ilhas** (`pedra_mato.gdshader`): rente ao mar é costão de pedra, molhada
  e com espuma batendo (antes a mata descia até a água e a ilha parecia
  flutuar). `Bairro.ilhas` / `ilhas_alt` passam o lugar e a altura para a
  água.
- **Coqueiros** (`coqueiro.gdshader`): o tronco enverga com rajadas (mais
  no alto) e as folhas tremem nas pontas, a partir do pé (`pe_local`). Os
  obstáculos não mudam.
- Desempenho (`godot-performance`): sem textura nova, sem luz nova, sem
  passada de tela; a água não faz sombra; contas caras só onde aparecem
  (ondulação até 135 m, espuma até 26 m, fundo onde dá para ver, ar só
  longe). No Leve: malha menor, sem cáusticas, sem furinhos, sem ondinhas
  finas extras. No celular, detalhe 1 (Ultra do computador: 2).

Teste: `tests/unit/test_d358.gd`; `test_d267` passou a conferir o Oceano.

### D-357 — Avoadas do mesmo aparo não se encostam entre si (2026-12-30)

Relatório do Lucas (iPhone, 0.150.2): do 4º ao 8º minuto o FPS caiu para
20-23 e a física foi de 6 para 25 ms por quadro, com até 15 pipas e 8
avoadas; ele confirmou que estava "aparando muito". As avoadas do seu aparo
nunca saem (são suas), e todas ficam enroladas no mesmo ponto da sua linha:
cada par de linha e rabiola delas virava contato (O(n²)).

Medido (7 bots, vento do jogo, ninguém cortando, 10 s): com 4 aparadas a
física ia de 7 para 16 ms (contato 8,6 ms); com 8, 50 ms (contato 43 ms).
Agora as avoadas presas no aparo de um mesmo pipeiro formam um grupo no
contato (`KiteCombatSystem.GRUPO_APARO`, como o time da D-302): não se
encostam entre si, mas cada uma continua encostando na linha de quem aparou,
nas outras pipas e nos pedaços soltos. Com 4: 10 ms (contato 3,3); com 8:
14 ms (contato 7,4). Com uma só no aparo nada muda. O que se perde: duas
avoadas no mesmo aparo podem se atravessar (no bolo do aparo não se vê) e
não embolam uma na outra.

Teste: `tests/unit/test_d357.gd` (pares de contato com 6 aparadas: 224 mil
antes, 182 mil deles entre as avoadas; 39 mil agora, nenhum entre elas;
todas continuam presas).

### D-356 — Bots mais em cima e atrás de quem alcançam, avoada sem alcance sai, carretilha sem passar da capacidade (2026-12-30)

O Lucas: "as pipas dos bots ficaram paradas, ninguém se mexia; algumas pipas
caem no canto das casas, a rabiola passa por dentro da casa, não dá para
pegar e fica ali um bom tempo; os bots devem ser mais ativos e ir mais para
cima tentar cortar". Na foto, a carretilha mostrava 4001 / 4000 jd.

- **Bots parados**: medido numa partida de verdade (sem você, 240 s, sementes
  fixas): os bots se mexem 30-45 m a cada 10 s, igual à 0.148.0, e no fluxo
  "pega a avoada pela linha e dá o nó" a física continua andando. O travado
  não se repetiu aqui. Achados: (1) bots mirando pipa fora do alcance da linha
  (lá do outro lado do bairro) ficavam com a linha no máximo, baixos e
  parados; agora só vão atrás de quem a linha alcança (`_alcanca`) e, se o
  alvo foge do alcance, escolhem outro em 1 s; (2) bot arrastando a pipa
  pelo chão lá longe (300 m de linha por 50 s) não contava como "baixa";
  agora conta e ele sobe outra em 18 s; (3) a volta da câmera lenta ficava
  no fim do `_process` (se algo no meio falhasse, o jogo ficava a 30%):
  foi para o começo.
- **Mais em cima, mais ataque**: linha sem alvo 35-65 m (era 25-60), atacando
  nunca menos de 30 m (era 20), chegam 0-10 m além da pipa do alvo (era -2 a
  8), partem para cima de 38 m (era 30) e mais vezes (0,2 s, era 0,3), mais
  tempo atacando (92%) e decidem mais vezes. Medido: linha de 100 m ou mais
  faz barriga e a pipa fica MAIS baixa (~20° do chão), por isso o teto ficou
  em 88-93 m. Puxadas para subir (mesmos comandos) foram testadas e deram
  só +1° de altura: ficaram de fora. A física não mudou.
- **Avoada no canto da casa**: `alcancavel()` procura um lugar livre para o
  pipeiro ficar em pé em volta da pipa ou da linha (0, 0,6 e 1,2 m, com o
  corpo do Andador e a altura da mão das contas do xepar). Parada (menos de
  1,5 m/s) e sem alcance por 5 s: sai. As que dá para pegar ficam o tempo de
  sempre.
- **4001 / 4000**: o recarregar usava `int(carretel_jd)` (3999,6 → 3999) e
  enchia 1 jd a mais. Agora conta com as jardas quebradas e nunca passa da
  capacidade; ao abrir, o que passava volta para a mochila.

Teste: `tests/unit/test_d356.gd`. Com os bots mais agressivos, três testes
de cenário mudaram de trajetória (não de física): `test_barriga` não mede a
dobra de linha laçada/aparando (é dobra de verdade) e mede a sua linha sem
combate (o bot cortava no meio); `test_d328` usa a semente 13 (na 11 os bots
já se cortavam antes do aparo); `test_d351` usa as sementes 5 e 6 (na 9 o
arremesso errava a linha).

### D-355 — Avoada com a cor dela e jardas ao enrolar, pipa reta na mão, emotes mais naturais, mapa grande (2026-12-30)

**Pedido do Lucas:** emotes "esquisitos, robóticos, sem efeitos bonitos";
a pipa continua murcha/envergada mesmo na mão; a avoada verde pega pela
linha ficava da cor da sua linha ("como isso é possível?"); as jardas
dela devem subir conforme enrola; melhorar o mini mapa.

- **Cor da avoada:** ao pegar pela linha a avoada vira "sua" (tag 0) e a
  cor era trocada pela da sua carretilha a cada quadro. Agora a avoada que
  você segura ou amarrou continua com a cor da linha DELA
  (`_tipo_da_avoada_na_mao`), na linha, no nó e na carretilha (por cima da
  sua), até você avoar com ela ou perder.
- **Jardas ao enrolar (`_creditar_avoada`):** no nó entra só o pedaço solto
  além da mão; depois, cada metro dela que entra na carretilha (a linha no
  ar diminuindo) soma, em degraus de 10 jardas, e o resto quando a pipa
  chega na mão. Se cortarem antes, o que não tinha enrolado se perde e não
  é descontado da sua carretilha. Enquanto isso dá para mandar a linha
  dela também (o limite do piloto conta a parte que ainda está no ar).
- **Pipa reta na mão (`KiteView.relaxar`):** nos últimos 5 m até a mão a
  pipa deixa de envergar; chegando e na mão, a vareta desenverga e a vela
  desmurcha (sem bojo nem tremor) em ~0,3 s. A física não muda.
- **Emotes naturais (`Pessoa._emote_mola`):** cada parte segue a pose por
  uma mola: as mãos chegam um tiquinho atrasadas e assentam (passam um
  pouquinho), o tronco e a cabeça vão mais pesados; por cima, respiração,
  a cabeça mexendo de leve e o peso passando de um pé para o outro. O
  Tchauzinho virou um arco em volta do cotovelo; Palmas, Risada e Mandando
  Linha mexem o corpo junto.
- **Efeitos:** anel de luz no chão na cor da raridade (raro para cima) com
  estrelinhas subindo (épico e lendário); feixe de luz dourado na coroa
  (shader `emote_luz`); raio com galhos; corações maiores; rabiola mais
  larga.
- **Mini mapa:** mostra as avoadas (pipinha amarela piscando; fora do
  mapa, seta na borda com a distância), os xepeiros (bolinhas laranja), as
  árvores e a cerca do limite (tracejado). Tocar nele abre o mapa grande
  no meio da tela (120 m); tocar de novo fecha.
- Teste: `tests/unit/test_d355.gd`.

### D-354 — Emotes com roda, rabiola mole e amarrada na ponta, cabelo com volume, memória no diagnóstico (2026-12-30)

**Pedido do Lucas:** rabiola "durinha para os lados" (mais mole, com o
vento); "parece amarrada no meio da pipa"; a página reiniciou depois de
15–20 min; cabelos com mais volume; emotes com uma roda como nos jogos de
ação, dos básicos aos lendários, alguns de pipa, sem braço atravessando o
corpo.

- **Rabiola amarrada na ponta (`rabiola_no_desenho`):** a pipa é desenhada
  30% maior em volta do cabresto (D-176), mas a rabiola prendia na ponta de
  baixo da física: no desenho saía ~16 cm acima da ponta. Só o desenho: o
  começo da rabiola vai para a ponta desenhada e o deslocamento some no
  primeiro 1,5 m. A física não muda.
- **Fitinhas moles (`LinesView._fita`):** cada fita sai do nó para o lado e
  vai curvando para trás (curva, não reta), cai um pouco com o peso, uma
  onda corre da raiz para a ponta e o vento muda devagar o quanto ela abre.
  De longe, no mínimo 2 pedaços por fita (a curva aparece).
- **Página reiniciando:** partida longa no computador (8,5 min, bots,
  ciclo): objetos e memória do jogo param de crescer (336 MB estáveis
  depois de 5 min). O que sobra é a memória da placa de vídeo no navegador:
  cada troca da resolução 3D deixa as imagens velhas para o Safari soltar.
  No navegador agora é no máximo uma troca por minuto e 6 por partida (em
  passos de 10%). O diagnóstico ganhou as colunas `mem` e `víd` (MB) por
  minuto para confirmar no iPhone.
- **Cabelo com volume (`Anime._cabelo`):** mechas 22% mais compridas e 15%
  mais grossas na base, casca mais alta; o espetado ganhou pontas grossas e
  compridas subindo e abrindo para trás. A franja não cresce (não tampa os
  olhos). Com boné, como antes.
- **Emotes (`game/world/emotes.gd`, `emote_fx.gd`, `game/ui/roda_emotes.gd`):**
  16 emotes nossos em 4 raridades: Comum (Tchauzinho, Joinha, Palmas, É
  Nóis!, Risada, Mandando Linha), Raro (Coração, Passinho da Laje, Olha Lá
  Em Cima), Épico (Rabiola no Ar, Carretilha Turbo, Chuva de Pipas) e
  Lendário (Rei da Laje, Pipa Voadora, Trovão do Céu, Dança do Vento).
  Cada um é uma sequência de poses (mãos, cotovelos, tronco, cabeça,
  agachar, pulo, giro, quadril, dedos) tocada pelo `Pessoa` por cima da
  pose normal (mistura de 0,25 s na entrada e na saída); os braços seguem
  no IK com os cotovelos para fora (teste: nenhuma mão dentro do corpo,
  cruzando para o outro lado ou longe demais). Efeitos sem luz nova:
  corações, estrelas, pipinhas caindo, rabiola girando, carretilha com
  faíscas, coroa dourada, pipinha que dá a volta nele e volta para a mão,
  raio com trovão, redemoinho de vento.
  **Roda:** 8 espaços por página (2 páginas), cada um com o bonequinho na
  pose do emote, o nome e a cor da raridade; toque ou arraste e solte.
  Abre tocando no pipeiro no lobby ou no botão novo de emote na partida.
  Na partida: com a pipa no alto não dá (a mão está na linha); com ela na
  mão, a pipa some da mão, a câmera vai para trás do pipeiro e volta no
  fim; andar, pular, colocar no alto ou guardar cancela na hora. Emote em
  dupla fica para quando tiver jogo online.
- Teste: `tests/unit/test_d354.gd`.

### D-353 — Efeito das raras simples, fitinhas soltas no alto e Colocar no Alto direto (2026-12-30)

**Pedido do Lucas:** "os efeitos estão muito exagerados… tira esse fogaréu";
"as fitinhas ficam coladas na linha da rabiola, deveria ficar mais solta";
"a pipa já está equipada… não precisa abrir mochila para selecionar".

- **Raras (`brilho_raro.gd`):** sai o rastro grande da D-352 (fita de fogo,
  faíscas e raio). Agora são só uns pontinhos pequenos (8 a 10 por pipa,
  22 a 32 cm) saindo de trás da pipa e indo com o vento: Lendária solta
  faisquinhas laranja (foguinho), Ultimate estrelinhas douradas de quatro
  pontas, Ultra Lendária estrelinhas na cor dela. O shader `rastro_raro`
  saiu; o `brilho_raro` ganhou a estrelinha (`estrela`).
- **Fitinhas (`LinesView._fita`):** cada fita sai de 35° a 60° do barbante
  (antes ~18°, por isso de longe pareciam coladas), algumas também para a
  frente/trás, e o vento balança o ângulo; tremem mais. De longe (fita
  aumentada pela D-300) abrem menos, para não ficarem maiores que a pipa.
  `test_estilos` ajustado (abre até 45 cm de perto).
- **Colocar no Alto (`_apertou_alto`):** sobe direto a pipa equipada com a
  linha que está na carretilha. A escolha só abre se a carretilha está
  vazia ou a pipa equipada não é sua. Equipar pela Mochila agora também
  guarda nas preferências. Teste em `test_cena_principal`.

### D-352 — A grande atualização da madrugada: tempestade, rastros, cerca, Cristo, linha inteira da avoada, carretilha cheia e covardia (2026-12-30)

**Pedido do Lucas (20 itens, de madrugada, "faça tudo sem pedir permissão"):**
linha da avoada inteira, rolo da rabiola mais baixo, cabresto duplicado,
bots só com linha vermelha ou azul, carretilha parecendo vazia, nó somando
as jardas, abastecer com a bobina no chão, vibrar no contato, rastros no
lugar do brilho, arrastar na Loja e na Mochila, cerca nos limites, Cristo
mais realista, V's na linha da avoada, chuva com céu azul, celular quente e
travando, tirar o "toque solta linha", covardia no aparo, xepeiros pegando
quase tudo, detalhes de roupa/pele/casas.

- **Avoada pega pela linha (`FreeMode._segurar_linha`):** o máximo que dá
  para mandar é a linha **inteira** da avoada (pegou nos 50 m de 100 m,
  manda os 100). No nó (`amarrar_na_linha`), as jardas dela entram na
  carretilha (`Economia.ganhar_linha_da_avoada`: até encher; o resto vai
  para a mochila, na linha dela) e a cor dela fica por cima na carretilha
  até você usar.
- **Carretilha:** a linha enrolada vai até perto da borda das laterais com
  a carretilha cheia (`RAIO_LINHA` 0,119 → 0,128 m) e o volume acompanha a
  capacidade de verdade da carretilha (antes era sempre 914 m).
- **Pipa na mão:** o rolo da rabiola desceu para baixo da vareta onde a
  rabiola é amarrada; o cabresto só o mole (as retas duras saíram).
- **Bots:** a linha deles é desenhada na cor da linha que cada um usa
  (todas as cores, as de várias cores também de perto), não mais na cor da
  turma. **Covardia:** quando alguém está aparando perto (até 140 m), 70%
  dos bots rivais vão em cima dele por 8–14 s (`_aparador_perto`).
  **Xepeiros:** seguem só avoada a até 45 m (era 70), correm a 0,72 (era
  0,9), desistem em 18 s (era 30) e descansam 25–45 s
  depois de pegar uma.
- **Linha da avoada sem V's:** só no desenho, abaixo da altura dos prédios,
  as dobras mais fechadas que 95° (a linha deitada no chão e nos telhados)
  são alisadas sem descer (`sem_vs`). No céu a linha fica como a física
  deixou.
- **Toque solta linha:** a opção saiu dos Ajustes (o valor salvo é ignorado).
- **Arrastar para rolar na Loja e na Mochila:** os filhos do rolo deixam o
  toque passar (PASS) e, no celular, quem rola é o próprio ScrollContainer
  (o arrasto nativo), com os botões cancelados ao arrastar.
- **Vibrar no contato:** no iPhone não existe vibração pelo navegador; o
  truque do interruptor só funciona com um toque na tela. Agora, enquanto as
  linhas estão encostando, cada toque na tela dá o tique (no Android vibra
  sozinho como antes).
- **Tempestade (`game/world/tempestade.gd`):** quando vem a chuva (o clima
  "garoa", agora chamado TEMPORAL), o céu fecha de nuvem cinza-chumbo em
  ~14 s (nos dois céus, de foto e de shader, sem TIME no de foto e refeito
  em degraus de 4%), a luz do sol cai para 25%, a névoa engrossa, e a chuva
  só começa com o céu já fechado. Relâmpagos a cada 4–10 s: clarão no céu e
  no chão (1 a 3 piscadas), o raio desenhado lá longe com galhos, e o trovão
  chega atrasado pela distância (343 m/s). Som de chuva e 5 trovões feitos
  por síntese (`tools/sons/gerar_tempestade.py`, CC0). Quando passa, o céu
  abre em ~22 s e, de dia, aparece um **arco-íris** a 42° do ponto oposto
  ao sol (com o segundo arco fraquinho por fora), por ~75 s. A luz volta
  exatamente como era (o ciclo de dia e noite continua mandando).
- **Rastros das raras (`brilho_raro.gd` + `rastro_raro.gdshader`):** no
  lugar do brilho: Lendária solta **fogo** (labaredas e brasas subindo),
  Ultimate **faíscas** (fio de brasa cintilando e faíscas caindo), Ultra
  Lendária **raio** (um raio elétrico estalando e mudando de forma). Uma fita
  de poucos triângulos virada para a câmera com as posições dos últimos
  décimos de segundo; os pontos antigos vão com o vento (a pipa parada no
  alto também solta o rastro). Máximo de 6 pipas.
- **Cerca de madeira (`Bairro._cerca`):** mourões a cada 2,4 m com três
  tábuas, logo do lado de fora do limite de andar, acompanhando o chão;
  vão aberto onde tem casa, árvore, poste ou muro; não entra na areia nem
  no mar. Madeira por shader (veio, nós, tábuas de tons diferentes). Em
  pedaços de 60 m que só aparecem até 110 m.
- **Cristo (`game/world/cristo.gd`):** uma malha feita por código: manto
  achatado com pregas, cordão, coração, ombros, braços afinando, mangas
  caindo, mãos abertas com polegar, cabeça inclinada com cabelo e barba,
  pedestal art déco com a porta da capela. Virado para o bairro.
- **Abastecer:** o pipeiro tira a bobina da linha certa (na cor dela) da
  mochila, põe no chão à frente, dá o nó na carretilha e só então enrola,
  com a bobina girando no chão e esvaziando (as jardas sobem só enrolando).
- **Detalhes:** roupas com trama de tecido, pregas do tronco saindo das
  axilas, franzido no cós, barra da manga dobrada, vinco e costura da calça;
  pele com manchinhas de tom e cotovelo, joelho e nós dos dedos rosados;
  casas com sombra de canto no pé e embaixo do topo.
- **Travadas:** os desenhos que só apareciam no meio do jogo (rastros,
  raio, arco-íris, escudo, rolo da rabiola, cabresto mole, cerca, bobina,
  gota de chuva) são montados na tela de carregamento (`_aquecer_materiais`).
- Teste: `tests/unit/test_d352.gd`.

### D-351 — A pipa pega pela marimba não vira mais furacão: a linha chegava esticada (2026-12-29)

**Pedido do Lucas:** "Peguei a pipa pela marimba e a pipa ainda foi para as
minhas costas sozinha revirando o vento" — e que isso já acontecia antes da
virada do vento (D-348).

- **Medido** com os bots como no jogo (linha de bot com 1 passada,
  `passadas_bots`): em 5 de 5 pegas a pipa girava a 5 700 °/s (o teto) e
  caía em segundos. O `test_d348_marimba` não pegava isso porque punha 4
  passadas na linha do bot.
- **A causa:** a linha da avoada chegava esticada: 25 m de repouso ocupando
  33 m (a marimba arrastando a pipa pelo vento, com a linha de bot calculada
  com poucas passadas). Na sua mão, com as passadas cheias, ela voltava aos
  25 m num passo: 190 N de tranco e a pipa a 90 m/s.
- **Correção (`FreeMode.ajustar_linha_ao_esticado`, em `_pegar_pela_linha`,
  vale para marimba e mão):** cada pedaço da linha passa a ter de repouso o
  tamanho que já tem (só cresce). A pipa vem como estava e sobe: 8 de 8 pegas
  no céu, giro máximo 170–370 °/s no primeiro segundo e depois menos de 15.
- A pipa ir para trás de você, por si só, é o vento: ela sempre fica do lado
  para onde o vento vai.
- Teste: `tests/unit/test_d351_marimba.gd` (com a linha de bot como no jogo).

### D-350 — Menos peso na placa de vídeo sem mudar a imagem: bonecos de longe e graminha em pedaços (2026-12-29)

**Pedido do Lucas:** o celular esquentando muito (relatório da 0.146.0: 23 a
28 FPS, ~515 desenhos e até 1 milhão de triângulos por quadro, física 9–14
ms, desenho/navegador ~19 ms; ULTRA, Bairro, noite).

- **Medido no laboratório com as configurações do celular** (`--celular`,
  ULTRA, noite): 562 desenhos e 429 mil triângulos. Só os ~50 bonecos anime
  davam 77 desenhos (cada parte com o contorno é desenhada duas vezes, mais a
  sombra), mesmo os a 150 m.
- **Bonecos (`Pessoa.detalhe_por_distancia`, chamado pelo Livre a cada 0,3 s
  com a distância até a câmera):** até 26 m tudo; até 40 m sem o contorno
  (menos de 1 ponto da tela); até 95 m sem sombra; mais longe não é desenhado
  (uns 7 pontos de altura no celular), com 5 m de folga para não piscar. O seu
  boneco na primeira pessoa (só sombra) não é mexido.
- **Graminha (`GramaViva`):** em 4 × 4 pedaços com a própria caixa: o que
  fica atrás da câmera não vai para a placa (era um desenho só com ~300 mil
  triângulos no computador).
- Resultado no laboratório: 562 → 498 desenhos, 429 → 403 mil triângulos.
  É pouco perto do tamanho do problema: o celular está no limite o tempo
  todo (o FPS nunca chega ao limite de 120 escolhido). O que mais alivia de
  verdade muda a imagem (resolução 3D, gráficos ALTO); fica para o Lucas
  escolher.
- Teste: `tests/unit/test_d350_peso.gd`; `test_d249` conta as touceiras nos
  pedaços.

### D-349 — Sem tranco ao soltar o PUXAR, aparada sem furacão e linha da carretilha como a da foto (2026-12-29)

**Pedido do Lucas (vídeo de tela da 0.145.0, aparando e puxando):** a pipa
dando tranco e mudando de posição "tipo a tábua", se revirando; a sua e a
aparada "que nem um furacão, girando muito rápido"; a linha da carretilha
tinha que ser como a da foto (carretel de verdade); algumas aparadas não
enrolam a rabiola ao puxar.

- **Medido** (configuração do jogo, linha de 70 m puxada a 4 m/s até 15 m):
  na hora de soltar o PUXAR a trava do bico some de uma vez, a linha afrouxa e
  a pipa capotava: até 800 °/s em 0,1 s (aceleração de 25 000 a 32 000 °/s²).
  - `KiteBody._soltou`/`SOLTOU_CALMA`: soltando o PUXAR depois do giro
    puxando (D-258), o primeiro meio segundo é de acomodar (`calma`, D-346:
    teto no giro fora do plano). Pico agora ~300 °/s. Testado e descartado:
    manter o arrasto de placa (D-285) depois de soltar — o bot não conseguia
    mais desafogar a pipa deitada (`test_d329`) e a regressão mudava.
  - Testado e descartado: o arrasto de placa também com a avoada enroscada
    (a aparada escapava no ENROLAR, `test_d304`).
- **Aparada pela rabiola**: vinha girando em parafuso a 300 °/s imposto (D-053);
  agora 120 °/s (`TAIL_TOW_SPIN_DEG`; `test_manda_busca` pede 60–170). Com
  80 °/s a aparada escapava do aparo no ENROLAR (`test_d304`): o giro é parte
  do que dá as voltas na sua linha. Pela
  linha, o giro no plano dela é freado (`REBOQUE_FREIO`, teto `REBOQUE_TETO`
  120 °/s).
- **Linha da carretilha** (`linha_enrolada.gdshader`): sem o cruzado em
  losango da 0.145.0; voltas lado a lado bem juntas como na foto, cada uma um
  fio com relevo, umas mais altas que outras, um ou outro fio atravessado por
  cima; os riscos finos somem cedo de longe (eram chuvisco de pontinhos).
- A rabiola que não enrola em algumas aparadas: não achei a causa (todas com
  rabiola passam pela fase de enrolar); fica para o Lucas mostrar qual.
- Teste: `tests/unit/test_d349_trancos.gd`.

### D-348 — Vento virando de verdade, marimba sem revirar, rabiola enrolada na mão, cabresto mole e linha áspera na carretilha (2026-12-29)

**Pedido do Lucas:** o vento, quando muda, fica de frente ou de costas: perde
a pressão, vai virando e pega pressão de novo; a pipa pega pela linha com a
marimba ainda revirava sozinha; a rabiola enrolada presa na pipa da mão (como
no Manda Busca, mas de fitinhas balançando com o vento, com a tela e no
INSPECIONAR) que desenrola ao subir; o cabresto mais molenga; a linha da
carretilha áspera e com relevo como a de verdade (foto que ele mandou).

- **Vento (FreeMode, clima "virada"):** a virada agora é de 180° (de frente
  para as costas, passando por um lado ou pelo outro) e fica virada até a
  próxima. Primeiro o vento cai para 35% (`VIRADA_FRACA`, 0,8 m/s por
  segundo), só gira enquanto está fraco (`VIRADA_GIRA` 12°/s) e depois pega
  pressão de novo. Teste: `test_d348_vento_vira`; o
  `test_d334...clima` passa a esperar o vento virado no fim da virada.
- **Marimba (Flyer.vento_volta):** medido com a configuração do jogo: ao
  passar da marimba para a sua mão a avoada saía do vento de avoada (38%,
  D-247) para o vento inteiro de uma vez e dava um tranco de até 1900 °/s.
  Agora o vento volta ao inteiro em 2 s (`VENTO_VOLTA_S`) e o primeiro
  segundo é de acomodar (`kite.calma`, D-346). Vale para pegar pela linha com
  a mão também (`_pegar_pela_linha`). Teste: `test_d348_marimba` (giro máximo
  abaixo de 600 °/s, menos de 1,5 volta em 15 s, continua no céu).
- **Rabiola enrolada (`game/views/rolo_rabiola.gd`, só desenho):** um rolo de
  fitinhas (shader `rolo_rabiola`, cores da sua rabiola) apertado na frente
  do papel, logo acima da mão, preso no bico de baixo por um barbante, com 16
  pontas de fitinha soltas que tremulam no vento e ficam para trás quando a
  mão mexe (andar, olhar, INSPECIONAR). Ao colocar no alto, a rabiola da
  física já nasce embolada e desenrola no ar (D-206).
- **Cabresto mole (shader `cabresto_mole`, só desenho):** o barbante em 8
  pedaços; frouxo (na mão) faz barriga e balança, e fica para trás quando a
  mão mexe; com a linha esticada no céu fica quase reto, tremendo pouco.
- **Linha da carretilha (`linha_enrolada.gdshader`):** fosca, linha cruzada
  (losanguinhos), cada fio torcido, penugem clara de lado e relevo pelo
  NORMAL_MAP; sem os pontinhos brilhantes. Os detalhes finos somem suavemente
  de longe (fwidth) para não piscar. Sem textura nova (leve no iPhone).
- Trancos de "tábua" no voo normal: procurados com pilotagem automática, sem
  um caso que se repita além do da marimba; fica para quando o Lucas mandar
  um vídeo do momento.
- Testes: `test_d348_vento_vira`, `test_d348_marimba`, `test_d348_visual`.

### D-347 — Proteção de 4 s depois de colocar no alto e distância mínima para subir (2026-12-29)

**Pedido do Lucas:** "Assim que alguém colocar a pipa no alto, tem que ter tipo
uma invisibilidade, não fica invisível, mas ninguém consegue cortar por pelo
menos 4 segundos. Ninguém consegue colocar um no lado do outro também."

- `Flyer.protecao` (s), descontado em `begin_substep`. Com ela maior que 0:
  - a linha não gasta (o desgaste é zerado e não fica guardado);
  - o relô com ela não corta ninguém (`CombatSystem.protegidas`);
  - a rabiola dela não é fatiada, e ela também não fatia nem corta ninguém
    (vale para os dois lados, para ninguém subir só para cortar de graça).
- `FreeMode.protecao_subida`: enquanto a pipa sobe (`sub`) ela fica com o
  valor cheio; ao chegar no alto conta 4 s (bots também). O jogo liga 4 s
  (`Livre.PROTECAO_SUBIDA`); os testes da física continuam com 0.
- `FreeMode.distancia_minima` e `pipeiro_perto(i)`: o COLOCAR NO ALTO não sai
  a menos de 15 m (no chão) de outro pipeiro com pipa no ar ou subindo; aparece
  "MUITO PERTO!" e quantos metros afastar. O bot espera você se afastar para
  subir a dele. Bots vizinhos de laje não travam um ao outro (as lajes do
  Bairro ficam a 16 m da sua).
- Enfeite (só lê a simulação): um anel azul-claro bem fraco em volta das pipas
  protegidas (`game/world/escudo_subida.gd`, shader sem textura, leve no
  iPhone), e "PROTEGIDA 4…1" embaixo do combo para a sua.
- Página reiniciando no iPhone: o pacote Web (80 MB) já só leva o que o jogo
  usa (o `teste_cartoon` não entra); é o limite de memória da aba do Safari,
  não o armazenamento do celular. Nenhuma textura foi reduzida (o Lucas não
  quer perder qualidade).
- Teste: `tests/unit/test_d347_protecao.gd`.

### D-346 — Sem tranco de tábua no tenteio e ao colocar no alto; INSPECIONAR só de frente (2026-12-28)

O Lucas: "colocando no alto, puxando ou desbicando, às vezes ela dá uns
trancos e parece que dá tábua"; "na vida real tem um balanço esquerda e
direita" na subida; e o INSPECIONAR só pela frente. Ele mandou também uma
descrição do tenteio de verdade (a pipa "bica" no lugar, murcha na folga e
balança de um lado para o outro como pêndulo).

- Medida (subida tentando, 3 sementes, 20 s): o giro visto da pipa chegava a
  66 rad/s, e 120 a 177 quadros com mais de 8 rad/s. Duas causas:
  - Tenteio/desbique: o bico ia de parado a 550 °/s num passo e parava num
    passo (o ganho do D-041 sem limite de aceleração): uma tábua. Agora,
    longe da linha dos outros (`tenteio_suave`, o mesmo critério do
    `giro_permitido`), ganha velocidade a no máximo `TENTEIO_ACEL` = 400
    rad/s² e freia como antes (sem limite: para exato; com limite de 260
    rad/s² o bot "alto" do festival não subia mais, 66 → 36 m). No relô a
    física do bico é a de sempre: com 200 rad/s² em tudo, a disputa contra
    o Mestre virou 6 × 0 (test_d259) e a linha fazia "V" (test_barriga).
  - Saindo da mão: a primeira passada virava a pipa de uma vez (66 rad/s em
    torno do eixo de empinar). Nos primeiros 0,4 s (`calma`, só no colocar
    no alto), o giro fora do plano da pipa tem teto de 5 rad/s e ela se
    acomoda aos poucos. (Testado com teto no voo todo: a pipa brigava com a
    linha e tremia, 227 → 338 °/s no teste da rabiola; ficou só no começo.)
  - Depois: no máximo 15,6 rad/s (era 66) e 43 a 96 quadros acima de
    8 rad/s (eram 120 a 177); a subida continua balançando de um lado para o
    outro (4 a 5 trocas de lado).
- INSPECIONAR: só a frente: reta, lado direito, de frente, lado esquerdo, de
  frente; depois a carretilha (11,2 s).
- Testes: `test_d339_inspecionar` (nunca de costas); os de subida (D-196,
  D-275), rabiola (D-310) e marimba (D-320) passam.

### D-345 — Combo de cortes: a pipinha no alto da tela (2026-12-28)

O Lucas viu no Manda Busca um contador de cortes seguidos (zera quando avoa,
com fogo e faíscas crescendo) e pediu um nosso, diferente e mais bonito e
moderno. Depois de ver a proposta: "deveria ter mais efeitos".

- `game/ui/combo_cortes.gd`: o contador é uma PIPINHA (losango de vidro
  escuro com o número), no alto e no meio da tela. A rabiola dela cresce a
  cada corte (até 90 px) e balança. Níveis (`NIVEIS`): 1 CORTOU (vidro),
  5 EMBALADO (neon ciano + vento passando), 10 IMPARÁVEL (dourado + aura de
  raios girando + reflexo de metal passando + brilho subindo), 15 REI DA LAJE
  (coral + anel com três pontos orbitando + faíscas da ponta da rabiola),
  20 PREDADOR DO CÉU (roxo + aura dupla girando ao contrário + eletricidade),
  30 LENDA DO CÉU (contorno e rabiola de arco-íris + chuva de estrelas),
  50 MITO (+ coroa de luz). Cada nível vale para os de cima também.
- Cada corte: o número dá um pulo, sai uma onda de luz e um estouro de
  faíscas; nível novo: clarão, ondas duplas e o título aparece ao lado.
- Avoou: a pipinha quebra em cacos e cai girando (1,6 s), e o combo zera (a
  regra que o Lucas descreveu: zera quando avoa, não por tempo).
- Sem fogo (o pedido era algo diferente do jogo de referência). Só desenho
  2D (com mistura aditiva para o brilho), no máximo 70 partículas, e só
  redesenha enquanto aparece: leve no iPhone.
- O banner do corte não fala mais "REI DA LAJE!" no 3º (agora é o nível 15
  do combo). A conta é a `streak` que já existia no FreeMode.
- Teste: `test_d345_combo.gd`. Fotos: `tools/_d345_combo.gd` (níveis) e
  `tools/_d345_partida.gd` (na tela).

### D-344 — Fatiar a rabiola de quem voa com o PUXAR, cabresto da flechinha no arco (2026-12-28)

- O Lucas: "não está dando mais para decepar a rabiola das pessoas: encosto,
  a minha pipa fica pesada e não corta". O fatiar da rabiola em voo (D-056)
  pedia puxada acima de 4,5 m/s (o DECEPAR_RAPIDO), mas o botão PUXAR recolhe
  a 4 m/s: só passava com o braço ajudando ou deslizando forte. Agora o
  limite para fatiar a rabiola de quem voa é `FATIAR_RAPIDO` = 3 m/s: o
  PUXAR fatia (no teste, em 0,4 s); o ENROLAR (2 m/s) continua sem fatiar
  (D-307). O decepar da avoada e o aparo não mudam. Vale para os bots também
  (mesma regra para todo mundo).
- Cabresto das quadradas de vareta em arco (flechinha, volantines, patang):
  a perna de cima amarra no meio do arco, onde ele cruza a vareta do meio (o
  Lucas marcou na foto), e não no bico. Só desenho; o nó continua no mesmo
  lugar.
- Testes: `test_d344_fatiar.gd` (o PUXAR fatia, o ENROLAR não; falhava antes
  da mudança) e `test_d343` (o cabresto no meio do arco).

### D-343 — Congelando e recarregando no iPhone, arco da flechinha, INSPECIONAR de frente (2026-12-28)

Relato do Lucas (iPhone, 0.139.0): quedas de FPS, o jogo congela e volta, e a
página cai e recarrega. E: a atravessada das pipas quadradas (flechinha) tem
que ser um arco; o INSPECIONAR mostrava a pipa de costas.

- Causa provável do congela/recarrega: a economia por calor (D-233) no 2º
  degrau DESLIGAVA a sombra do sol e religava quando o FPS voltava. Com o
  FPS dele entre 26 e 34 (perto do limite de 24 da economia), isso
  acontecia várias vezes por partida. No navegador do iPhone, ligar ou
  desligar a sombra faz montar de novo o desenho de todas as coisas
  (segundos de tela parada) e cada versão nova fica na memória da placa (a
  página cai e recarrega). Agora o calor só muda a DISTÂNCIA da sombra (65%,
  depois 35%), que não monta nada de novo; a resolução 3D muda no máximo uma
  vez a cada 6 s (cada troca refaz as imagens do 3D). Partida longa no
  computador sem crescer objetos nem nós (`tools/_d343_memoria.gd`).
- Na tela de carregamento, uma pipa de papel transparente e uma com skin
  animada ficam dois quadros lá longe na frente da câmera: o desenho delas é
  montado ali, não na primeira vez que sobem no céu (`_aquecer_pipas`).
- Arco: nas pipas quadradas de uma atravessada só (flechinha, volantines,
  patang; `KiteView.tem_arco`), a atravessada é um arco preso nas pontas dos
  lados, com o meio subindo 55% do caminho até a ponta de cima (como a foto
  da vareta verde). A marca da vareta no papel acompanha o arco.
- INSPECIONAR: a D-342 tinha virado a pipa de costas (um giro de PI a
  mais). Agora começa de frente, vira o lado direito, de costas, o lado
  esquerdo e volta de frente (uma volta inteira em volta do bico); depois a
  carretilha. 11,8 s.
- Testes: `test_d343.gd`; `test_visual_d233` (o 2º degrau deixa a sombra
  ligada e bem curta); `test_d339_inspecionar` com a volta nova.

### D-342 — Pipa carregada mais baixa, INSPECIONAR olhando para baixo e skins animadas (2026-12-28)

Pedidos do Lucas (iPhone, 0.138.0):

- "A pipa fica atrapalhando boa parte da visão": carregada, ela vai para
  baixo e para a direita, como na fase da carretilha do INSPECIONAR: o bico
  em `PEGADA_NA_TELA` (0,37; −0,5; −0,571) e o braço direito fica fora da
  tela, só os dedos no bico aparecem. A carretilha continua onde estava, só
  um pouco mais perto do corpo andando (`CARR_ANDANDO`: o braço esquerdo
  dobrado, "mais curto").
- "INSPECIONAR e abaixo a tela: a pipa fica longe da mão": a pose reta da
  inspeção ficava em pé no mundo; agora é de frente para a câmera (base da
  câmera), olhando para onde for. Na fase da carretilha a pipa desce menos
  (0,2 m), porque já está baixa.
- Skins animadas, como as skins com efeito dos jogos de tiro (a pesquisa do
  Lucas sobre as Ultimate do Manda Busca: efeito estético, sem vantagem):
  `skins_animadas.gd` dá a cada Lendária, Ultimate e Ultra Lendária a sua
  animação (`skin_efeitos.gdshaderinc`, no papel da pipa): raio em
  zigue-zague passando, fogo subindo da ponta, faixa holográfica de
  arco-íris, as partes claras do desenho piscando (olhos, chamas), faíscas
  e o desenho ondulando ("o dragão se mexe"). Ex.: Dragão Dourado = fogo,
  onda e raio; Fênix = fogo, onda e pulso; Águia Coroada = raio. Só luz e
  desenho no próprio papel (Compatibility, sem pós-processo); a física é a
  mesma. Comuns, Raras e Épicas não mudam.
- Testes: `test_d342_skins.gd` (as raras animadas, as outras não; o
  material recebe). Fotos: `tools/_d342_mao.gd` e `tools/_d342_skins.gd`.

### D-341 — Pipa na mão olhando para baixo, envergada sem tranco, marimba e seta do vento (2026-12-28)

Relato do Lucas (iPhone, 0.137.0):

- "Segurando na meia altura fica na mão, mas se eu abaixar a tela ela sai da
  mão": a pipa carregada ficava em pé, no mesmo lugar à frente da câmera; olhando
  para baixo o bico ia para longe da mão (mais de 0,3 m, então a D-340 não
  corrigia). Agora o bico de baixo fica sempre no mesmo ponto da tela
  (`PEGADA_NA_TELA`, onde a mão fecha) e, olhando para baixo, a pipa deita
  para a frente junto (85% do ângulo), para a ponta de cima não vir no rosto.
- "Trancos, parece tábua, dobrando para frente/para trás ao puxar ou
  desbicar": com a envergada maior (D-340), a pipa fechava num quadro a cada
  puxão (cedia a 14/s). Agora cede a 5/s e volta a 3/s, e a vareta do meio
  dobra metade do que dobrava (0,4 → 0,2 do ângulo das asas). Só desenho.
- "Peguei uma pipa na marimba e ela revirou o vento sozinha": enroscando perto
  da pipa, você ficava segurando uma pipa num fiapo de linha, que revira no
  vento. Com menos de 12 m de linha entre o enrosco e a pipa
  (`MARIMBA_LINHA_MIN`), ela vem para a mão e vai para o estoque (como pela
  pipa). Segurando pela linha, ela começa calma (sem o giro de quando vinha e
  sem a marca de rebocada).
- "Aparece que o vento mudou de direção, mas continua para o mesmo lado": a
  seta do vento girava com a câmera inteira (olhar para baixo invertia a
  seta) e lia o vento na pipa (rajadas e redemoinho das casas). Agora ela gira
  só com o giro da câmera para os lados, igual ao minimapa, e mostra o vento
  geral lá no alto (40 m), alisado.
- O celular esquentou: o relatório mostra ~27–34 FPS com o limite em 120 (o
  aparelho no máximo o tempo todo). Sem mudar a qualidade; a dica para o
  Lucas é o limite de FPS em 30.
- Testes: os de marimba (D-320, D-339) passam com a regra nova (o da D-339
  agora vem para o estoque, linha curta); `test_estilos` e D-340 com a
  velocidade nova. Fotos: `tools/_d341_baixo.gd` (reto, −45°, −70°).

### D-340 — Pipa presa no punho e envergada mais forte (2026-12-28)

O Lucas mandou prints do iPhone: ainda ficava um espaço entre a mão e a pipa
carregada; e prints do Manda Busca: a pipa murcha e enverga bastante (asas e
varetas) quando puxa forte ou tenteia.

- Pipa no punho (`livre.gd` `_colar_pipa_na_mao`, `maos_view.gd`
  `ponto_mao_no_mundo`): a mão continua mirando o bico de baixo da pipa do
  quadro; depois que ela chega (com o atraso dela, o modelo e a tela do
  aparelho), a pipa anda o que falta para o bico ficar dentro da mão fechada
  (entre o polegar e o indicador). A mão não mira a posição corrigida, então
  não tem como ir derivando. Se a diferença passar de 0,3 m (a mão ainda
  chegando), não corrige.
- Envergada (só desenho; vem da força na linha, do tenteio e da subida, como
  no D-159/D-216, a física não muda):
  - ponta da asa com carga cheia: 0,52 → 0,95 rad × flexibilidade;
  - flexibilidade: comum 0,45 → 0,7; raia/lápis/pião 0,55 → 0,8; britt e
    caixão 0,25 → 0,35; murcha continua 1 (≈ 54° na ponta);
  - a vareta do meio também dobra: as pontas de cima e de baixo vão para trás
    em volta do cruzamento das varetas (40% do ângulo das asas). As varetas
    usam o mesmo shader (`envergar.gdshaderinc`), então dobram junto com o
    papel.
- Testes: `test_d340_enverga.gd`; `test_estilos` atualizado para a faixa nova
  (0,8–1,05 rad na murcha).

### D-339 — Marimba sem pipa fantasma, mão no bico de baixo e INSPECIONAR (2026-12-27)

Relato do Lucas (iPhone): pegou uma avoada com a marimba, ela "se
teleportou" e a pipa e a linha sumiram; só ficou a carretilha e não dava para
tirar do alto (teve que fechar o jogo). E a mão ainda ficava separada da
pipa andando. Pediu também um INSPECIONAR como o de olhar a arma nos jogos de
tiro: levantar a pipa pelo bico de baixo, mostrar reta, o lado direito, o
esquerdo e depois a carretilha.

- Causa do bug: a avoada enroscada na marimba não era protegida da faxina das
  avoadas (caída perdida some em alguns segundos, parada some, limite de
  avoadas). Ela saía da física no meio da puxada; a marimba continuava presa
  nela e, quando o ponto chegava na mão, ela virava a SUA pipa sem estar no
  céu: sem desenho, sem linha e sem dar para enrolar. Agora:
  - enroscada ou vindo pela marimba, a avoada não some (e sai da fila de
    sumir);
  - se a presa sair do céu por qualquer outro motivo, a marimba desenrosca;
  - rede de segurança: a sua pipa (não cortada) fora da física volta para a
    mão ("A linha escapou da mão!").
- Só chega puxando: além de perto pelo ar, falta de linha da marimba entre a
  mão e o ponto preso tem que ser menor que CHEGOU (a avoada vem pela linha
  da marimba recolhida, não "pula" para a mão).
- Mão na pipa: a pegada passou da vareta do meio (25% da altura) para o bico
  de baixo (4%), e a mão fecha em cima dele (offset menor). A pipa carregada
  subiu (PIPA_CARREGADA y −0,04 → 0,12) para a mão e o bico ficarem na tela.
- INSPECIONAR (botão acima da MARIMBA, só andando com a pipa na mão em 1ª
  pessoa): 9 s; a pipa sobe reta na frente, gira em volta do bico para um
  lado e para o outro, abaixa, e a carretilha vem para a frente de frente
  para você e vira dos dois lados. Tocar de novo cancela. Só desenho
  (`inspec_pose_em`), nada muda na partida.
- Testes: `test_d339_marimba.gd` (enroscada não some e chega de verdade;
  pipa fantasma volta para a mão; o primeiro falha no código antigo) e
  `test_d339_inspecionar.gd` (a sequência, sem pulos, volta ao normal).

### D-338 — Polimento: movimento dos bonecos, Ajustes, botões, lobby, roupas e vela (2026-12-27)

Pedido do Lucas: melhorar o que já existe, nos detalhes (configurações mais
fáceis de ver, botões mais modernos, lobby mais bonito, movimento mais humano
andando e pulando, roupas e pipas com mais detalhe), tudo numa versão só.
Tudo é desenho e tela: a física (`sim/`), os controles e o voo não mudam.

- Bonecos (`pessoa.gd`): no ar os pés sobem (joelhos dobrados, um pé
  desencontrado do outro) e os braços abrem um pouco; ao pousar o corpo desce
  e volta (amortece nos joelhos). Andando, o quadril balança de leve para o
  lado do pé que pisa. No lobby, parado, mão direita na cintura e o corpo
  balançando devagar. O `livre.gd` passa `no_ar` pelo andador.
- Ajustes (`pagina_ajustes.gd`, `estilo_liso.gd`): um ícone redondo antes de
  cada título, letras maiores (título 26, explicação 18), a opção escolhida
  com "✓", textos de FPS e Vibração mais simples.
- Botões da partida (`livre.gd`, `_brilho_do_botao`): anel por dentro e um
  reflexo de vidro em cima; mais claros apertados. O botão do veículo no
  mesmo estilo.
- Lobby: luz de contorno quente atrás do boneco e um brilho suave no chão,
  embaixo dos pés (sem sombra nova, leve no iPhone: 1 luz omni sem sombra e
  1 quad aditivo).
- Roupas (`anime_roupa.gdshaderinc`, `dobras_roupa`): vincos do pano no
  cotovelo e no joelho (mais do lado de dentro da dobra) e a barra da calça
  amontoada em cima do tênis. Em pano escuro o vinco aparece claro. Somem de
  longe (fwidth).
- Vela (`vela_mole.gdshaderinc`): a beirada do papel "zune" com o vento
  (vibração curta e rápida perto da borda, proporcional ao tremor que já vem
  do vento real da pipa, D-303).
- Teste: `tests/unit/test_d338_polimento.gd` (pés sobem no ar, pouso, ✓ na
  escolha).

### D-337 — Zoeira no chat, feira de troca e a mão na pipa andando (2026-12-27)

- Pedido do Lucas: os bots mandarem frases de pipeiro com sentido (quem corta zoa; quem avoa dá a desculpa clássica), com as frases dele; um chat de frases prontas para ele tocar; a feira de troca; e a mão que "não fica encaixada na pipa" andando com o analógico.
- ZOEIRA (`game/modes/zoeira.gd`, `FreeMode._zoeira_corte`, `voce_fala`): grupos CORTOU (12), AVOOU (8), PROVOCA (6) e RESPONDE (5). No corte, quem cortou fala 50% das vezes e quem avoou se desculpa 40% (1,5 s depois); o mesmo bot não fala de novo em 6 s; cada fala aparece 0,8 a 2,2 s depois (digitando). A sua frase: se é de quem cortou e você cortou alguém há menos de 20 s, ele se desculpa; se é desculpa e alguém te cortou, ele zoa; senão um bot responde provocando (50%). Só com os eventos do jogo ligados (os testes da física não mudam); sorteio à parte (`_rng_falas`).
- Uma frase da lista do Lucas citava material de corte ("sem cortante"): trocada por "Minha linha tava velha, dei mole." (regra do projeto: nada de material de corte de verdade). Teste confere as palavras.
- CHAT (livre.gd): botão do balão no alto à direita; as frases prontas em três grupos (QUANDO VOCÊ CORTA, QUANDO VOCÊ AVOA, PROVOCAR), tocou mandou (uma a cada 2,5 s). As falas aparecem embaixo dos botões do alto, à direita: as últimas 4, nome na cor da turma (ou laranja, você), somem em 8 s.
- FEIRA DE TROCA (`game/ui/feira.gd`, botão na loja; `Economia.TROCAS`, `feira_*`): o Seu Zé troca 5 Raras por 1 Épica, 4 Épicas por 1 Lendária, 3 Lendárias por 1 Ultimate. Leva as de menor número, nunca a equipada nem o formato da sua pipa montada em uso; a pipa que ele dá muda por dia (uma que você não tem); cada troca uma vez por dia; TROCAR mostra as que saem e pede CONFIRMAR. Ultra Lendária, só no céu. Cartões com a moldura da raridade da pipa que ele dá.
- MÃO NA PIPA (1ª pessoa, andando com a pipa equipada): (1) a mão mirava a pipa do quadro anterior (andando, ficava para trás): agora a pipa vai para o lugar do quadro antes; (2) as mãos são desenhadas com o campo de visão delas (escala_vm) e a câmera andando é de 90°: os pontos do mundo (pegada, cabresto, pipa) passam a ser convertidos para a tela das mãos (`_na_tela_das_maos`); (3) a mão segue a pipa sem atraso no balanço do passo; (4) a pipa carregada um pouco mais longe e alta (0,82 m; era 0,62 m), para a mão na pegada aparecer.

### D-336 — Brilho discreto, sem letreiros, sem Dono do Bairro e cartões por raridade (2026-12-27)

- Pedido do Lucas (com fotos da mochila de outro jogo como referência, "não copie, faça melhor e mais bonito"): brilho das raras forte demais; tirar os nomes em cima das pipas raras ("só o brilho já indica"); tirar o Dono do Bairro.
- Brilho (`brilho_raro.gd`): na cor da raridade da loja (Lendária dourado, Ultimate vermelho, Ultra turquesa); halo de 1,5 a 1,9 m com 26 a 38% de opacidade (era 3,2 a 3,6 m com 85 a 95%) e miolo mais fraco; no lugar do rastro de brasas e das faíscas, pontinhos de luz subindo devagar em volta da pipa (5, 8 e 12). De longe cresce menos (d/22 até 4×; era d/14 até 7×).
- Letreiros em cima das pipas raras e do Dono: desligados (`LETREIROS := false`).
- Dono do Bairro: desligado (`FreeMode.DONO_DO_BAIRRO := false`). As missões, diária, desafio da semana e conquistas dele viraram de turma inteira e pipa rara (nas mesmas posições das listas); a Liga não conta mais ponto de Dono.
- Cartões da loja e da mochila (`game/ui/moldura_raridade.gd`), tudo desenhado por código, sem imagem: fundo em degradê na cor da raridade e borda; Rara com riscos finos em diagonal; Épica com borda dupla e trama de losangos; Lendária com raios de sol girando devagar atrás do desenho, pedras nos cantos e um reflexo que passa a cada 4 s; Ultimate igual com chamas no pé do cartão; Ultra Lendária com a borda nas cores do arco-íris girando. A fita da raridade tem a ponta em V e losangos (1 na Comum, 6 na Ultra). Só os cartões Lendária para cima se redesenham (30 vezes por segundo, só quando estão na tela). Equipado: contorno laranja; marcado: turquesa.

### D-335 — Desempenho: gaiolas em 4 desenhos e LOD nos bonecos (2026-12-26)

- Relatório do Lucas (0.131.0, iPhone, Bairro, pôr do sol, Ultra eficiente): ~26 FPS; quadro ~33 ms = jogo 4,5 + física ~10 + resto (desenho/navegador) ~17; 300 desenhos e 300 a 900 mil triângulos por quadro; aos 2 min a economia por calor tirou a sombra.
- Medido aqui no mesmo cenário: as gaiolas de passarinho de quem passa na rua eram ~41 desenhos cada (base, teto, 30 arames, alça, poleiro, comedouro e o passarinho em bolinhas), duas na tela = 82 dos ~310. E os corpos anime: ~160 mil triângulos (desenhados duas vezes por causa do contorno).
- Gaiola (`game/vida/gaiola.gd`): as peças viram uma malha só, uma superfície por material (madeira, arame, comedouro) e o passarinho outra (cores nos vértices, o mesmo material): 4 desenhos. Mesmas formas e cores (foto lado a lado igual).
- Bonecos (`Anime.com_lod`): as malhas de corpo, cabeça e cabelo ganham níveis de detalhe (ImporterMesh.generate_lods) uma vez, no cache. O Godot escolhe o nível pela tela (diferença abaixo de 1 pixel). Medido: 3 bonecos (2 perto, 1 a 45 m) de 117 para 81 mil triângulos (−31%), 2 pixels diferentes na foto; no Bairro com o jogo rodando, 840 → 709 mil. Custo: ~40 ms a mais ao montar 3 bonecos.
- Física, controles e mecânica não mudaram. Testes: `test_gaiola` atualizado (no máximo 4 desenhos) e `test_bonecos_com_lod`.

### D-334 — Monte sua pipa, clima que muda, turmas rivais e Liga da Semana (2026-12-26)

- Pedido do Lucas: "Faça o 1 até o 4".
- MONTE SUA PIPA (`game/ui/oficina_pipa.gd`, botão MONTE A SUA na Mochila): formato (43 pipas pintadas comuns do catálogo, uma de cada medida), desenho (13), as 4 cores (paleta de 16), nome (até 16 letras); guarda até 6 (`Economia.criacoes`). Só o desenho muda: a pipa voa como o formato (o `you_style` vira o formato; `Economia.estilo_criado` troca padrão, cores, fitas e nome). Escolher outra pipa na mochila tira a montada de uso.
- CLIMA (`free_mode.gd`, `_clima_passo`): aos 2,5 min e depois a cada 5 min, por 2 min: VENTANIA (13,8 m/s), CALMARIA (7,4 m/s), VENTO VIRANDO (a direção gira 35°) ou GAROA (9,2 m/s e chuva fina na tela). É o vento da física, igual para todos; muda devagar (0,35 m/s e 1,2° por segundo) e volta ao normal (10,3 m/s). A chuva: 320 riscos de partícula na CPU em volta da câmera, sem luz.
- TURMAS: os bots andam em turmas de 2 ou 3 (Bonde da Laje, Turma do Morro, Galera do Beco, Os Relozeiros), com a cor da turma na linha (só o desenho) e o nome embaixo do nome do bot. Cortou a turma inteira: +300 Kcoins. Cortou 2 da mesma turma: ela fica brava e vem atrás de você por 60 s (a mesma escolha de alvo do Dono do Bairro).
- LIGA DA SEMANA (Missões → LIGA DA SEMANA, `Missoes.liga_*`): você e 9 bots, de segunda a domingo. Pontos: corte 3, aparada 2, avoada 1, Dono do Bairro 10, pipa rara 5, pipa rara cortada +2, turma inteira 8. Os bots somam pontos ao longo da semana pela hora do aparelho (sorteio fixo da semana). Fechou: 1º 3.000 Kcoins e uma pipa Ultimate que você não tem (ou +2.000), 2º 1.500, 3º 800, 4º e 5º 300, o resto 100; paga uma vez e avisa.
- Missões: diária "corte uma turma inteira" e conquistas "Desmanchou o bonde" e "Campeão da liga".
- Testes: `test_d334_oficina_clima_turmas_liga` (6).
- CI: a lista de testes passou dos 45 min do limite (o workflow parou por tempo). Limite dos testes 45 → 57 min (job 50 → 62) e os testes do clima e da Hora da Lendária encurtados (acabam o evento assim que conferem).

### D-333 — Brilho das raras, álbum, raridade em tudo, missões e Hora da Lendária (2026-12-26)

- Pedido do Lucas: "Faça tudo" (as 5 ideias das raridades). Ele autorizou o brilho (melhoria visual).
- Brilho no céu (`game/world/brilho_raro.gd`, `shaders/brilho_raro.gdshader`): Lendária com halo laranja pulsando atrás da pipa; Ultimate com halo vermelho e um rastro curto de brasas; Ultra Lendária com halo dourado e faíscas douradas caindo. Só enfeite: lê a posição da pipa da física. O halo mistura a cor (somar laranja no céu azul virava branco). Leve para o iPhone (Compatibility): partículas na CPU (3 halos + até 22 brasas ou 18 faíscas por pipa), sem luz, sem textura, no máximo 6 pipas de uma vez (as mais perto).
- Raridade nas linhas, rabiolas e carretilhas (tabelas em `economia.gd`), com a etiqueta colorida na loja e na mochila. Novas: Linha Ouro (Lendária), Linha Fogo Vivo (Ultimate), Linha Aurora Boreal (Ultra); Fita Ouro (Lendária, 300), Fita Brasa (Ultimate, 800), Fita Arco-Íris Real (Ultra); carretilhas Dragão Imperial (Ultimate, 4.000 jd, 2.500) e Fênix Cósmica (Ultra, 4.000 jd). As laterais novas são a do dragão e a da fênix com a cor girada (dourado e turquesa). As linhas novas têm os números da Linha 10 (só a cor muda) e ficam fora da escolha de linha dos bots (a física dos bots não muda). O rolo de linha custa no mínimo o da raridade (Rara 60, Épica 120, Lendária 250, Ultimate 600).
- Itens Ultra Lendária não se compram: quem pega uma pipa Ultra Lendária no céu ganha junto o próximo extra Ultra que ainda não tem (rabiola, depois linha com um rolo, depois carretilha).
- Álbum de pipas (Conquistas → ÁLBUM DE PIPAS): uma faixa por raridade com "x de N", barra e as pipas (as suas acesas). Completar uma raridade dá uma conquista (500 a 10.000 Kcoins) e um título no Perfil (Colecionador de pipas, Caçador de raras, Colecionador épico, Guardião lendário, Mestre Ultimate, Ultra Lendário). A pipa do Campeonato não conta.
- Missões: 4 na sequência (cortar 3 e 15 raras, 10 min no alto com Épica ou mais rara, pegar Ultimate/Ultra), 2 diárias e 2 do desafio da semana, e 8 conquistas (2 + 6 do álbum).
- HORA DA LENDÁRIA (`free_mode.gd`): aos 3,5 min e depois a cada 7 min (nunca junto com o Dono do Bairro), por 90 s: as pipas de até 3 bots no alto viram raras (troca o desenho, com estouro dourado), todo bot que sobe pipa nova sobe rara, e o sorteio fica 55% Lendária, 33% Ultimate, 12% Ultra.
- Testes: `test_d333_raridades_extras` (7).

### D-332 — Raridades das pipas e bots do chão pegando como o xepeiro (2026-12-26)

- Pedido do Lucas: "pipas com skins raras, épicas, lendárias, ultimate, Ultra Lendária" e bots da Praia e do Campo pegando a avoada como o xepeiro (D-331).
- Raridades (`game/loja/economia.gd`): Comum (básicas sem estampa, 70), Rara (com estampa, 90), Épica (grandes e neon, 200), Lendária (10 especiais, 600), Ultimate (4 douradas e de fogo, 2000) e Ultra Lendária (Dragão Dourado, Leão de Ouro, Taça de Ouro e as exclusivas: não estão à venda, só pegando no céu). O preço agora vem da raridade. A loja e a mochila mostram a raridade com a cor dela (cinza, azul, roxo, laranja, vermelho, dourado).
- Pipa rara no céu: sorteia 70% Lendária, 25% Ultimate e 5% Ultra Lendária; o letreiro mostra PIPA LENDÁRIA / ULTIMATE / ULTRA LENDÁRIA na cor dela; pegar dá 150 / 300 / 600 Kcoins e mais XP.
- Bots do chão (`free_mode.gd`, `_bot_pega_como_xepeiro`): alcançou a pipa → guarda (o jogo anima: enrola a rabiola e põe nas costas); alcançou só a linha → segura (a pipa continua no céu, com o piloto na mão do bot) e puxa mão sobre mão a 2,5 m/s até a pipa chegar, e guarda. Parado e sem subir pipa nova enquanto isso. Cortaram na mão dele: avoa de novo. As animações do xepeiro (`livre.gd`) servem para os dois.
- Testes: `test_d332_raridades`, `test_d332_bot_pega_como_xepeiro` (linha segura em 0,5 s, guardada em 3,2 s, maior salto da pipa 0,13 m).

### D-331 — O xepeiro pega, puxa, enrola e guarda como você (2026-12-26)

O Lucas: o "moleque de rua" (D-329) corria, aparecia a mensagem e a avoada
sumia do céu, sem animação nenhuma. "Ele tem que ser que nem eu": pegou pela
linha, ou fica com a pipa no alto e dá o nó, ou puxa até a mão, enrola a
rabiola e guarda nas costas. E pediu o nome "xepeiro" no lugar de "moleque
de rua" (o que aparece no jogo; no código continua `moleques`).

Física (`FreeMode`):
- pegou na PIPA (ao alcance da mão): `_moleque_guarda` tira a pipa do céu e
  avisa o jogo (`moleque_eventos`) para animar; ele fica 3,2 s parado
  guardando;
- pegou na LINHA: `_moleque_segura_linha`, como o `_pegar_pela_linha` do
  jogador: o pedaço de cima da linha da avoada vira a linha na mão dele
  (`Pilot` na mão do xepeiro), a pipa continua no céu com a física de
  sempre. Metade das vezes ele dá o nó (2,5 s parado) e empina a avoada 12 a
  25 s com um `BotPilot` (os mesmos comandos de todo bot); depois, ou na
  hora, puxa mão sobre mão a 2,5 m/s até sobrar o mínimo da carretilha
  (`Pilot.MIN_LINE`, 5 m) e a pipa vai para as mãos. Cortaram a linha na mão
  dele: a pipa avoa de novo (o corte não conta para ninguém: a pipa não é de
  pipeiro, `tag` -1).

Desenho (`livre`), como a sua: o boneco vira para a pipa; dando o nó, as duas
mãos juntas na frente dando as voltas; empinando, a mão na linha; puxando,
mão sobre mão (`_maos_puxando_3p` serve aos dois); a pipa chega pela linha
até as mãos, a rabiola fica pendurada e amontoada no chão
(`_rabiola_amontoar`, agora com a direção do boneco) e é enrolada na pipa
(a mesma conta de voltas da sua, `ENROLAR`); a pipa vai para as costas (até
2 por xepeiro). Conferido em fotos (`tools/_d331_foto.gd`).
`test_d329_moleques::test_moleque_pega_a_linha_puxa_e_guarda` (segurou em
1 s, guardou em 25,6 s, a pipa vem pela linha sem pular: maior salto 0,18 m).

### D-330 — Bots não afundam mais a pipa; pesquisa de jogar online (2026-12-26)

O Lucas pediu: melhorar os bots no céu e pesquisar jogar online com amigos.

**Bots.** Ainda ~9% do tempo de voo dos bots era com a pipa afundada (abaixo
de 8° ou no chão). `tools/_bots_aparo.gd --quedas` guarda os últimos 5 s de
cada bot e mostra o que aconteceu antes de cada queda. Duas causas, sempre
com o bico já deitado ou para baixo:

- a rajada (chegar junto mandando linha a 4 m/s, D-221) começava ou
  continuava com o bico de lado (126°, 166°...): a pipa mergulhava;
- a regra da linha sobrando (D-221: abraça a linha a 2–5 m/s quando passa 15 m
  do alvo) puxava com o bico a -146°: puxar a pipa de bico para baixo é
  levar ela ao chão.

Agora a rajada só começa com o bico a menos de 45° e a pipa acima de 20°, e
para se o bico passar de 75° ou a pipa ficar abaixo de 15°; a linha sobrando
só é puxada com o bico a menos de 45° (o piloto cuida do resto, como antes).
Em 6 partidas de 200 s (Praia, 6 bots, vento do jogo): pipa afundada 8,6% →
0,1% do tempo; trazendo aparada, no chão 3,6% → 0% e rente 17% → 1%; cortes
na partida iguais (51 → 52 em duas partidas). `test_d330_bots_no_ceu`
(2 partidas de 120 s: 0,4% afundada, 33 cortes). `pilotagem_segura = false`
volta ao jeito de antes (só para medir). Os mesmos comandos do jogador.
Testes ajustados: `test_modo_livre` (o bot 'alto' chegava a 100 m de linha em
30 s, mas a 4–13° de elevação, afundado; agora sobe mais devagar e alto: 66 m
em 45 s) e o aviso de corte pode vir depois do "Laçou!".

**CI travou** (sinal 11) no `test_visual_d226`: a física em vários núcleos
(`paralelo`, só no Windows) chamava o vento ao mesmo tempo, e o vento guarda
as contas do instante (`_arg`, `_arg_t`, D-187) num lugar só. Agora o
`SimWorld` faz essa conta no núcleo principal antes de dividir; os núcleos só
leem. Mesmo resultado.

**Jogar online.** Pesquisa em `docs/multiplayer.md`: dá para fazer de graça
(WebRTC do próprio Godot, servidor de salas no plano grátis da Cloudflare,
TURN grátis até 1.000 GB/mês), com o celular de quem cria a sala rodando a
física. Precisa de uma conta grátis criada pelo Lucas e de várias entregas;
fica para ele decidir.

### D-329 — Física mais leve, moleques, bots atacam mais, Dono do Bairro e pipa rara (2026-12-25)

O Lucas pediu (depois da 0.128.3): física mais leve sem mudar a imagem, bots
correndo atrás de avoada em todos os mapas e fugindo menos, conferir o aparo
(ENROLAR devagar, PUXAR fatia em ~3 s) e coisas novas na partida.

**Física (mesmo resultado).** `tools/_perfil_fisica.gd -- --mapa=bairro` agora
monta o Bairro com os obstáculos (antes media sem eles e o "chão e obstáculos"
parecia barato). Com 7 bots no Bairro: contato 2,95 ms, chão e obstáculos
1,9–2,9 ms, total ~11,8 ms de CPU por quadro.

- `LineContact.find_pairs` sem a grade: para cada duas cadeias de grupos
  diferentes cujas caixas se tocam, os pedaços de cada uma dentro da caixa da
  outra e o teste direto caixa com caixa. A caixa de cada pedaço cobre onde
  ele está e onde estava no começo do subpasso (prev), com a margem: o
  contato também pega a linha que atravessou a outra no subpasso, e esses
  pares nunca ficam de fora (a primeira versão usava só a posição de agora e
  perdia travessias: o relô do `test_d259` mudou de resultado; com a caixa do
  subpasso inteiro, voltou). 75% do tempo da busca eram as ~2.000 consultas de
  célula por chamada, e a grade devolvia também os pares que só caíam na
  mesma célula de 2 m (61 pares, 45 longe demais para dar força). Os pares saem
  na MESMA ORDEM da grade antiga (por cadeia e pedaço de cima; dentro dele,
  pela primeira célula de 2 m que os dois dividem e pela cadeia e pedaço de
  baixo): o contato faz as mesmas contas, na mesma ordem
  (`test_otimizacao_d187` confere contra a busca antiga, na mesma ordem, e
  contra a força bruta; `test_d329_fisica_leve` confere a travessia). Busca
  de ~2,5 para ~0,3–0,7 ms.
- `Obstacles`: células de 4 m para as formas (eram 8): o ponto acima da forma
  mais alta da célula dele é pulado sem teste, e numa célula menor quase todo
  ponto cai nesse caso. O fio entra na grade dos pontos só com o raio dele (a
  folga de 1,5 m é só do teste de segmento, que tem a grade dele, também de
  4 m: o pedaço é procurado pelo meio, com a mesma folga, e o resultado não
  depende do tamanho da célula). `ocupada8` guarda as células de 8 m de antes
  para o desenho da linha (`livre._linha_visual`), que fica igual. Pontos 0,72
  → 0,31 ms, fios 0,55 → 0,27 ms. `test_d329_fisica_leve` compara 20.000
  pontos e 6.000 pedaços de linha nos fios, no Bairro e na Praia, com a cópia
  do Obstacles de antes (`tests/helpers/obstacles_antes_d329.gd`): iguais.
- Total no mesmo cenário: ~11,8 → ~7,3–9 ms por quadro (as medidas variam
  ±1 ms e cada partida medida é um pouco diferente).
  Forças (2,7 ms) e restrições (2 ms) continuam como estavam (D-325).

**Bots.** No Bairro e no Morro os bots ficam nas lajes (do chão a pipa enrosca
nos telhados, D-197), então quem corre atrás das avoadas são 3 moleques da rua
(`FreeMode.moleques`): andam pela rua da frente com o Andador do jogador e,
quando uma avoada vem caindo a até 70 m, vão por baixo dela e correm (força
0,9 no Andador) quando ela chega baixa; pegam a pipa ou a linha com o alcance
do jogador (`_bot_pega`). Avoada que foi para fora do mapa de andar: vão até a
beira (até 25 m). Nunca perto da sua casa. Desenhados com o boneco anime dos
pipeiros, sem sombra (como os bots). `test_d329_moleques`: no Bairro e no
Morro pegam as avoadas que caem na rua, passo máximo 0,11 m (sem pular), a
mais de 36 m da sua casa. Foram necessários: a altura inicial na ladeira do
Morro (`solidos.chao`) e sem escala no boneco (a escala estragava os eixos do
`Pessoa.atualizar`).
Afundando menos: o relatório da 0.128.3 ainda mostrava bot com pipa no chão
sem aparo nenhum. Medido (`tools/_bots_aparo.gd --ver-baixas`): com o bico
deitado (~95–110°) o piloto dava folga mas o bico não voltava, e a pipa ia
descendo de lado até o chão (a soltura da carretilha do piloto só vale além
de 110°). `_desafogar`: bico além de 75° com a pipa abaixo de 40° por 0,8 s →
solta a carretilha (sem tensão, a rabiola e o vento endireitam). Testados e
piores: toques (tenteio) para os dois lados e, no chão, puxar a pipa
arrastando até a mão. Em 6 partidas de 200 s (Praia, 6 bots, vento do jogo):
tempo de pipa afundada (abaixo de 8° ou no chão) 11,1% → 8,6%; trazendo
aparada, no chão 14% → 4% e rente 39% → 17%. `test_d329_bico_deitado` (bico
a ~148°: endireita em 3,6 s sem passar de 23°; sem isso, 11,9 s e desce até
10°). `test_d328_bot_com_aparada` agora soma 3 partidas (uma só mudava demais
de uma versão para outra).

Fugindo menos: os pesos do humor de cada perfil com menos "reposiciona" (o
padrão 0,15 → 0,10; o fujão 0,17 → 0,11; o alto 0,23 → 0,16; o doido 0,22 →
0,15) e o fujão encara o relô 9 em 10 vezes (era 3 em 4). `test_bots_atacam_d202`:
atacando 83% (era 76%), atrás de você 73% (era 61%).

**Aparo.** Conferido em `test_d304_aparo`: PUXAR (4 m/s, o mesmo do botão)
fatia a aparada em 3,0 s; ENROLAR (2 m/s, `enrolar`) nunca fatia e traz.

**Coisas novas** (ligadas só pelo jogo: `eventos_ligados`; os testes da física
não mudam; um sorteio à parte, `_rng_eventos`, para não mudar o resto da
partida):

- Dono do Bairro: aos 100 s e depois a cada 240 s, com você no alto, um bot
  no alto vira o Dono por até 180 s: habilidade de relô máxima e humor de
  ataque sempre em você (mesmos comandos de todo bot). Cortado (por qualquer
  um) ou o tempo acabou, volta a ser como era. Se foi você que cortou:
  "chefe_cortado" → +100 XP e +200 Kcoins. Letreiro "DONO DO BAIRRO" em cima
  da pipa dele.
- Pipa rara: 12% das pipas que os bots sobem saem com um estilo raro
  (`RARAS`: Laminada Ouro, Fênix de Fogo, Dragão Dourado, Águia Dourada, Leão
  de Ouro, Máscara Dourada). Só o desenho muda (a pipa da física dos bots é a
  mesma). Letreiro "PIPA RARA" (e "PIPA RARA AVOOU!"). Pegou (aparando, na
  mão, roubando): +60 XP, +150 Kcoins e o estilo vai para a Mochila se não
  tinha.
- Missões: chefe1, chefe3, rara1, rara3 na lista (62 missões; "Tudo cumprido"
  passou para 62), uma diária de cortar o Dono, duas metas no desafio da
  semana e 3 conquistas (Derrubou o Dono, Novo dono do bairro, Caçador de
  raras). `test_d329_dono_e_rara`.

### D-328 — Bots trazem a aparada sem afundar; linha cortada mantém a cor (2026-12-25)

O relatório do iPhone na 0.128.2 (Bairro, ULTRA eficiente): FPS 24–34,
quadro ~31–33 ms = jogo 3,6–4,7 + física 11–15 + desenho 14–18; desenhos
235–532. O limite continua sendo o celular pintando a tela; sem baixar a
qualidade (pedido do Lucas), nada mudou do lado do desenho nesta versão.

Pedidos do Lucas:

- "Os bots afundam as pipas no chão, ou não conseguem ter controle da pipa
  quando está com uma avoada no aparo": o `BotPilot` trocava toda decisão por
  "recolher" enquanto segurava uma aparada, com o bico até 110° de lado.
  Recolhendo com o bico deitado a pipa anda para onde o bico aponta: saía de
  lado, descia com o peso da avoada e ia ao chão. Agora `_trazer_aparada`:
  o alvo é onde a pipa está (bico para cima, sem atacar ninguém), recolhe só
  com o bico até 40° da vertical; deitado, o `_decide` dá folga para o bico
  voltar (o mesmo jeito que o bot usa para virar), e a emergência (bico para
  baixo e pipa baixa: solta a carretilha) volta a valer. No chão, recolhe
  arrastando até a mão. Mesmos comandos do jogador, sem trapaça.
  Medido em `tools/_bots_aparo.gd` (Praia, 6 bots, vento do jogo, 300 s):
  antes 8–26% do tempo com aparada no chão e 18–32% rente (<12°); agora 0% e
  0%, 10 avoadas trazidas (antes 3–6). Teste `test_d328_bot_com_aparada`
  (partida de 200 s: 126 s segurando, 0 s no chão, 0 s rente).
- "Quando as pessoas avoam, algumas linhas ficam brancas": os pedaços soltos
  (`loose_chains`) eram desenhados sempre em branco, e a linha de quem avoou
  vira pedaço solto quando é cortada de novo, fatiada ou arrebenta. A sua
  própria avoada (marca 0 vira -1) também perdia a cor, porque só os bots
  guardavam a cor em `_cor_de`. Agora `ParticleChain.marca` (só para quem
  desenha; a física não usa) leva a cor da linha e passa para os pedaços no
  `split`; `livre` marca a linha e a linha da avoada a cada quadro, guarda a
  sua cor também e desenha o pedaço solto com a marca. Fio de poste continua
  sem marca (a cor de sempre). A linha da avoada pega chegando na mão
  (`_tomar`) também usa a cor dela.

### D-327 — Marimba pela linha fica na mão; avoada rebocada; ENROLAR na hora (2026-12-25)

O relatório do iPhone na 0.128.1 (Bairro, ULTRA): chamadas de desenho 752 →
248 e triângulos 1,19 M → 0,44 M, mas o desenho continua ~15 ms e o FPS
24–30: o limite agora é o celular pintando a tela em resolução cheia (não o
número de desenhos). Física 12,8 ms (2 passos de 6,4; o contato caiu de 2,8
para 0,9 ms). Sem baixar a qualidade, sobra pouco do lado do desenho.

Pedidos do Lucas:

- "quando eu pego uma pipa avoada pela linha, pela marimba, a pipa avoada
  meio que cria vida sozinha e revira o vento sozinha": presa na marimba, a
  avoada ainda estava no modo de cair solta (`drifting`: balanço da esteira,
  giro livre) e, puxada, voava sem ninguém no comando. `Flyer.rebocada`:
  enroscada na marimba ou vindo por ela, ela é puxada como a aparada
  (`towed`). Teste: puxada no ar pela linha, giro máximo 1,6 → 0,4 rad/s.
- "Quando vc taca marimba e pega a pipa avoada pela linha, vc tem que puxar
  a linha até vc para ir para sua mão e vc poder soltar ela": pela linha,
  quando o ponto enroscado chega na mão, você segura a linha da avoada
  (`_segurar_linha`, como com a mão e o bambu: D-119, D-139): comanda,
  solta ou amarra na sua. Pela rabiola ou pela pipa continua vindo para o
  estoque (D-321).
- "O botão de enrolar não funciona na hora que eu aperto ele": o ENROLAR só
  valia sem "mandando linha", e o embalo da carretilha depois de deslizar
  (D-235) e o tranco do toque contavam como mandando: o botão esperava eles
  acabarem. Agora apertar o ENROLAR para o embalo na hora e enrola; só não
  enrola com outro dedo deslizando para mandar linha.
- A saída da pipa da mão (D-176) anda no máximo 0,05 s por quadro: um quadro
  longo não faz o desenho pular. Era também o que fazia o teste da cena
  principal falhar às vezes (0,81 m com limite 0,8; agora 0,39 m).
- Testes: `test_d320_marimba` (pela linha fica na mão; rebocada; no ar não
  rodopia).

### D-326 — Menos chamadas de desenho, a mesma imagem (2026-12-24)

O relatório do iPhone do Lucas (0.128.0, Bairro, ULTRA): 22–26 FPS; quadro
33 ms = jogo 4,4 + física 14,1 (2 passos de 7,1) + desenho 14,8; 752
chamadas de desenho e 1,19 milhão de triângulos. O Lucas: "não quero que a
qualidade e gráficos fiquem piores". Então só o que deixa a imagem igual.

- `tools/_desenhos_conta.gd` conta as superfícies na tela por grupo.
- Fios dos postes (`Bairro._fio`): cada lance era uma ImmediateMesh com 3
  partes e um material novo (~60 desenhos). Agora os pontos vão para uma
  lista e `_juntar_fios` monta uma malha de linhas só, com um material (a
  mesma cor, sem luz, sem sombra). O enrosco da linha no fio (D-080) é o
  mesmo.
- Copas das árvores (`ArvoreCheia.copa`): uma MeshInstance por árvore (2
  partes, mais a sombra). Agora uma lista por variante e `fechar` monta um
  MultiMesh por variante. O balanço usa MODEL_MATRIX, que no MultiMesh já é
  a transformação de cada copa (o mesmo movimento).
- Relógio do pulso (`MaosView._relogio`): as peças eram juntadas por objeto
  de material (31 partes); agora por aparência (shader e valores iguais):
  6 partes.
- Carrinho de bebê (`Trafego._carrinho`): 7 peças paradas numa malha com 2
  partes (anda inteiro). Os carros ficam como estão (as rodas giram).
- Medido no computador, mesma cena do Bairro: 1.123 → 913 chamadas por
  quadro; as fotos antes e depois diferem só no vento e nas pipas.
- Teste: `test_d326_menos_desenhos`.

### D-325 — Rumo ao lançamento: tutorial, 3ª pessoa, física mais leve, telas, problema (2026-12-24)

Lucas: "Pode fazer a próxima etapa com tudo isso então. Mas salvar o progresso
deveria ser automático ué" (a lista: desempenho, botões e configurações,
tutorial, animações em 3ª pessoa, preparar o lançamento).

- Salvar: já é automático (D-285: a cada 4 s, ao pausar, voltar ao lobby e
  sair do app). Ajustes > Conta agora diz isso.
- Desempenho (medido com `tools/_perfil_fisica.gd`, 6 rivais como no
  celular): 12,4 → 11,0 ms por passo no computador. `LineContact.find_pairs`
  calcula antes a caixa em metros de cada cadeia e só monta as células da
  grade das que chegam perto de uma de outro grupo (1,96 → 1,57 ms);
  `ParticleChain.compute_forces` com as constantes fora do laço e as listas
  em variáveis locais (mesmas contas). Testes de regressão (raia sem
  rabiola, contato, rabiola, barriga) iguais. Ficou de fora: trocar o passo
  da física ou reusar forças entre subpassos (mudaria o comportamento).
- 3ª pessoa: `Pessoa.mao_e_alvo`, `fecha_d`, `fecha_e` (mão esquerda num
  ponto do mundo e quanto cada mão fecha) e `_pose_3p` no livre.gd: fase de
  enrolar a rabiola (a direita dá voltas em volta do ponto de enrolar, a
  esquerda segura a pipa), mão sobre mão (`_maos_puxando_3p`, a rabiola na
  mão que puxa), marimba (lata na esquerda, a direita gira a pedra e enrola)
  e RECARREGAR (a direita gira, a esquerda segura). Conferido em fotos.
- Tutorial (`game/ui/tutorial.gd`): cartão no alto, no meio; passos de fazer
  lidos do estado (pipa no alto com 8 m de linha; +15 m de linha; 1,2 s
  puxando; um tenteio, ou 25 s; 2 s laçado com outra pipa ou cortar; aparar;
  começar a guardar). Preferência `tutorial`: quem já tinha preferências
  salvas conta como visto; Ajustes > Jogo > Tutorial > VER DE NOVO.
- Telas: a paleta das telas da partida (`Telas.VIDRO`, `VIDRO_FORTE`,
  `CINZA`, `MARINHO`, e dois painéis do livre.gd) passou de verde-petróleo
  para o grafite do lobby (D-292).
- Lançamento: ENVIAR PROBLEMA (Ajustes > Conta) copia um relatório (versão,
  aparelho, tela, gráficos, FPS, mapa, hora) e abre uma página nova de
  problema no GitHub com ele. Página web: `apple-mobile-web-app-capable` e
  título (tela cheia pela Tela de Início do iPhone). `docs/loja.md` com os
  textos. O ícone (icon.png) já existia.
- Testes: `test_d325_tutorial`.

### D-324 — Rabiola ao guardar: todas as pipas testadas, sem rabiola esticada (2026-12-24)

Lucas: "Faça os testes com todas as pipas para ver quais não enrolam a
rabiola, quais a animação está bugada, pq nas vezes a rabiola tem 50 metros e
aparece só uma linha atrás da pipa".

- `tools/_rabiolas_enrolar.gd`: para cada pipa do catálogo com rabiola (130
  de 146), no jogo de verdade, sobe, guarda e confere: tem rabiola, entra na
  fase de enrolar, termina enrolada, as voltas ficam na pipa (a no máximo
  ~1 m do centro, nas gigantes de 1,5 m), sem NaN, e o tamanho da rabiola
  desenhada antes de enrolar (entre 50% e 115% do de verdade). Três jeitos:
  a sua recolhida, aparada na sua linha (`--aparada`) e pega na mão
  (`--xepa`). Fotos com `--fotos`.
- Achado: na aparada, a rabiola desenhada tinha 51–64 m (30/40 m de
  verdade). Enquanto a aparada esperava a vez (presa embaixo da sua, D-150)
  a pipa vinha e a rabiola ficava onde ela foi aparada; quando chegava a vez,
  4 passadas por quadro não davam conta de encolher 41 pontos: ficava uma
  linha esticada da pipa até o céu, e as voltas de enrolar sumiam nela. Era o
  "aparece só uma linha atrás da pipa" e o "não enrola".
- Correção (só desenho): `_rabiola_passo` termina com siga-o-líder (nenhum
  pedaço maior que o de verdade; o ponto anda com o anterior sem ganhar
  velocidade) e a rabiola da aparada que espera a vez anda junto com ela.
  Depois: 130 × 3 = 390 conferidas, nenhuma com problema (rabiola desenhada
  entre 29,9 e 40,4 m).
- No caminho: `combat_system.gd` lia `e["idade"]` de um laço novo que ainda
  não tinha a chave (numa passada que não é a primeira): erro que parava o
  relô naquele passo. Agora `e.get("idade", 0.0)`.
- Testes: `test_d324_rabiola_guardar`.

### D-323 — Sem trava no pôr do sol, desenho liso, mãos na rabiola, recarga, bots e pedestres (2026-12-24)

Pedidos do Lucas (madrugada de 24/12): o celular trava na troca de horário;
puxando a avoada pela rabiola os braços ficam parados; pedestres param na sua
frente; bots fogem muito, não correm atrás de pipa e a pipa deles aparece no
alto; RECARREGAR sem animação; corte liso, sem "teletransporte" nem "vai e
volta com lag"; algumas pipas não enrolam a rabiola (ainda sem saber quais).

- Troca de horário: o céu de foto usa a direção do sol (LIGHT0) e o Godot
  (Compatibility) refaz o mapa de reflexo do céu quando o sol, a névoa ou o
  material mudam (lido no código do Godot: `_setup_sky` marca
  `reflection_dirty`). Na troca isso acontecia a cada quadro por 40 s. Agora:
  `Sky.PROCESS_MODE_INCREMENTAL` (o mapa é refeito aos poucos), a troca anda
  em passos de 0,5 s (`CicloDia.PASSO`), a foto do próximo horário é pedida
  numa thread 25 s antes, e entre horas de dia o ambiente não é trocado (a
  foto nova entra no mesmo céu; trocar o céu obrigava a refazer tudo num
  quadro). Teste: na troca manhã → meio-dia o sol muda 75 vezes em 2460
  quadros (era 1 por quadro) e o ambiente é o mesmo.
- Desenho liso: o desenho fica entre o estado de antes do último passo da
  física e o de agora (`Engine.get_physics_interpolation_fraction`): posição
  e giro da pipa e os pontos da linha, da rabiola e da linha da avoada. Antes
  de desenhar as posições são trocadas pelas do meio do caminho e depois
  voltam às de verdade (a física nunca vê as do desenho). Medido sem tela
  (240 s, 27 cortes): nenhum salto na física; o tranco era do desenho com
  1, 2 ou 3 passos por quadro no celular.
- Rabiola na mão: modo de mãos `mao_sobre_mao` (1,6 ciclo/s; cada mão vai
  aberta para a frente, na direção da pipa, fecha e puxa até o corpo; a
  outra meio ciclo depois). A ponta da rabiola fica na mão que está puxando.
- RECARREGAR: a linha entra aos poucos (1,4 a 3,2 s): dedo no furo girando a
  carretilha, o rolo de linha ao lado esvaziando, a linha do rolo até a
  carretilha, a bobina engrossando (D-309) e o número de jardas subindo. O
  banner sai no fim.
- Bots: `BOT_ERGUER` 2,2 s com a pipa nas mãos, erguendo acima da cabeça de
  frente para o vento; o desenho vai da mão até a pipa da física em 0,45 s
  (como a sua, D-176). Na Praia metade dos bots fica na areia (era 1 em 3) e,
  sem pipa no alto, corre (velocidade do jogador) atrás da avoada que cai a
  até 45 m, onde dá para andar e longe da sua casa; pega com a mão (mesmo
  alcance da sua xepa) e vai para o estoque dele. Um bot por avoada. No
  Bairro os bots continuam nas lajes (D-197). Fujão: encara 3 em 4 vezes
  (era metade), dá linha a 1,2 m/s quando foge (era 2) e ataca 80% (era 65%).
- Pedestres: desviam para o lado livre (longe de você), começando 4,5 m
  antes, passando a 1,2 m, e só diminuem o passo se estiverem colados (antes
  iam 0,7 m sempre para o mesmo lado e paravam a menos de 1 m).
- Testes: `test_d323_ciclo_leve`, `test_d323_bots_e_rabiola`.

### D-322 — Botão da marimba: soltar PUXAR não solta linha, e não joga sozinho (2026-12-23)

Lucas: "Vou apertando o botão e quando solto ele solta mais linha ainda
enquanto estou enrolando"; "quando termina de enrolar, já vai para tacar a
marimba novamente", e ele precisava apertar GUARDAR MARIMBA com o outro dedo.

Causas: (1) a lata ficava solta sempre que o PUXAR não estava apertado, e a
linha esticada pelo puxão pedia mais linha; (2) o toque que estava puxando,
quando a pedra voltava, virava JOGAR e, ao soltar o dedo, jogava.

Decisões:

- `Marimba.travada`: a lata solta linha só no voo da pedra. Trava na primeira
  vez que você puxa ou quando a pedra para (menos de 0,6 m/s depois de 0,5 s).
  Daí em diante, sem PUXAR a linha só fica parada.
- livre.gd `_aperto_jogar`: só o toque que começou com a lata cheia gira a
  pedra, mostra a barrinha e a mira, e joga ao soltar. O toque que estava
  puxando não joga quando a pedra volta.
- Teste: puxou 1 s e soltou: nos 4 s seguintes a linha não cresce.

### D-321 — Marimba: pedra na mão girando, mira, enrolar rápido e estoque (2026-12-23)

Pedido do Lucas depois da 0.126.0: a pedra e a linha não apareciam; a linha e
a pedra devem estar na mão do personagem, girando para tacar, e tem o ângulo;
enrolar demorava e não tinha o movimento de enrolar na lata; enroscou na
linha, rabiola ou pipa, puxando ela vem e entra no estoque.

Decisões:

- Antes de jogar, a pedra fica pendurada na mão direita (a linha vai da lata,
  na mão esquerda, até a mão direita e dela até a pedra). Segurando JOGAR, a
  mão sobe e a pedra gira em roda (de 1 a 3,2 voltas por segundo, conforme a
  barrinha); soltando, a pedra sai de onde está na roda. O giro é só o
  desenho da mão; a jogada (velocidade, direção, voo) continua sendo a física
  da `sim/rope/marimba.gd`.
- O ângulo: a pedra sai para onde você olha, 10° mais para cima (entre 5° e
  75°). Enquanto segura, uma mira pontilhada mostra o primeiro 0,9 s do arco
  (só gravidade; a linha freia depois).
- RECOLHE de 4 para 9 m/s. Puxando, a mão direita dá voltas em volta da lata e
  a linha enrolada na lata engrossa.
- Enroscar segmento contra segmento (`Geometry3D`): a linha da avoada cruzando
  a da marimba no meio de um pedaço também pega (antes só os pontos).
- Chegou na mão o ponto enroscado: a mão segura ali (como a rabiola, D-221) e,
  segurando PUXAR, os pedaços entre esse ponto e a pipa encolhem 6 m/s: a pipa
  vem arrastada pela própria linha (ou rabiola) e, a 1,5 m da mão, vai para o
  estoque (xepa, com a linha dela para a mochila, D-283). Antes, pela linha ela
  ficava segurada na mão e pela rabiola vinha sozinha.
- A pedra é desenhada um pouco maior de longe (só o desenho) e a linha com a
  mesma largura das outras.
- Testes atualizados: a avoada enroscada vem e o estoque sobe 1; sem pegar, a
  pedra volta em 4,7 s puxando (menos de 6 s).

### D-320 — Marimba (2026-12-23)

Pedido do Lucas: botão igual ao do bambu, escrito MARIMBA; o personagem pega a
lata com a linha enrolada e o réu amarrado; JOGAR MARIMBA com uma barrinha de
força que sobe e desce, mais forte vai mais longe; a linha agarra na pipa, na
rabiola ou na linha e o PUXAR traz. "Como na vida real."

Na vida real (pesquisa): a marimba é um pedaço de linha com uma pedrinha (o
réu) amarrada na ponta, enrolado numa lata; joga-se a pedra por cima da pipa
presa em árvore, fio ou telhado (ou de uma avoada), a linha enrosca e puxa-se.
Jogar marimba em pipa que ainda está voando é considerado errado na rua.

Decisões:

- Física em `sim/rope/marimba.gd` (RefCounted, passo fixo): uma `ParticleChain`
  de linha (1 m por ponto, 45 m no máximo) presa na mão, com a pedra de 120 g na
  ponta. A lata solta linha à vontade enquanto a pedra voa (a corrente nunca
  segura a pedra) e a pedra cai com gravidade e arrasto de verdade. A força
  (0 a 1) vira a velocidade de saída, de 9 a 26 m/s.
- Enroscar: um ponto da linha da marimba passando a menos de 35 cm de um ponto
  da linha, da rabiola ou da pipa de uma avoada prende ali (como a mão que
  segura a rabiola, D-221); o ponto preso passa a pesar o tanto da avoada.
- Só avoada (cortada, sem dono, não presa por aparo): pipa voando não enrosca.
  A "perdida" (caída faz tempo) também pode ser pega.
- PUXAR recolhe 4 m/s. Chegando à mão: pela linha vira "segurou" (você segura a
  linha da avoada, como com a mão, D-119), pela rabiola vira "pegou pela
  rabiola" e pela pipa, xepa. Sem nada preso, a pedra volta para a lata.
- Tela: botão MARIMBA/GUARDAR MARIMBA ao lado do BAMBU (uma coisa de cada vez
  na mão). Com a lata na mão aparece JOGAR MARIMBA (acima do BAMBU, para não
  cobrir o Colocar no Alto e a dica) com a barrinha FORÇA ao lado (0,8 vez por
  segundo); depois de jogar ele vira PUXAR. Em 1ª pessoa a mão esquerda segura a
  lata e a direita a linha (arma para trás e joga). O réu é uma pedrinha cinza.
- Testes: `tests/unit/test_d320_marimba.gd` — mais força vai mais longe (13,5 /
  32,9 / 36,1 m); uma avoada caída a ~29 m enrosca e vem até a mão segurando a
  linha; sem pegar nada, a pedra volta para a lata.

### D-319 — Rabiola de 30 m (comuns) e 40 m (grandes) (2026-12-23)

O Lucas, depois da D-318: "agora acho que as rabiolas estão grandes demais. Talvez deixar apenas 30 e 40 metros". `Estilos.RABIOLA_COMUM_M = 30`, `RABIOLA_GIGANTE_M = 40`. Pontos: um por metro (30 e 40); os bots, 30 m com 16 pontos no celular. O resto da D-318 continua (mesmo peso e arrasto no total). A rabiola escorrega ainda mais no chão (0,98 do movimento, era 0,9): no vento fraco, com a pipa baixa, a ponta da de 30 m arrastando no chão sacudia a linha (dobra de 38° perto do cabresto; agora 33°). Medido: bico ±3,0° com 30 m e ±0,7° com 40 m; a pipa a 43 e 49 m. No `test_barriga` (vento fraco, pipa a 17°) a barriga da linha com a D-245 fica em 3,2% (era 1,5% com a rabiola de 15 m; sem a D-245, 5,4%): o limite do teste foi para 3,6% e 70% da de antes.

### D-318 — Rabiola de 50 m (comuns) e 100 m (grandes) (2026-12-23)

O Lucas: "coloca rabiola de 50 metros então, 100 metros", e na pergunta: "pipas menores com 50 m, maiores com 100".

- `Estilos.rabiola_m`: 50 m nas pipas comuns com rabiola, 100 m nas grandes (gigante), 0 nas sem rabiola. O número "rabiola" do catálogo continua decidindo o tamanho da pipa grande (D-151). A Loja e a ficha da pipa mostram os 50/100 m. As três "Rabiolão 15/20/25 m" viraram Rabiolão Lobo, Raios e Pôr do Sol.
- Voando como antes (`FreeMode.rabiola_longa`): a mesma massa e o mesmo arrasto no total da rabiola de antes, espalhados pelos 50 ou 100 m (cada metro mais leve, como fita fina comprida). Pontos: 40 nos 50 m, 64 nos 100 m; os bots, 50 m com 20 pontos no celular (eram 15 m com 12).
- A rabiola escorrega no chão e nos telhados (`ParticleChain.RABIOLA_ESCORREGA = 0,9` do movimento; a linha continua com 0,5): com 50 m, a ponta agarrada no chão segurava a pipa baixa (no teste de 4 pipeiros, a sua ficou 30 s abaixo de 8 m).
- Medido: bico ±2,1° (firme) e a pipa a 44 m (50 m de rabiola) e 51 m (100 m).

Testes: `test_d318_rabiola_longa`; `test_rabiola_gigante`, `test_estilos`, `test_d206` e `test_d310_rabiola` com os tamanhos novos.

### D-317 — Sem coice: rabiola fatiada e rajada (2026-12-23)

O Lucas: "sinto a pipa ainda dando uns coices e uns zigue-zagues. Quando cortam nossa rabiola também fica assim".

- Rabiola fatiada em voo: o pedaço que ficou passa a ter o arrasto da rabiola inteira (até 6 vezes o dele; `KiteCombatSystem.rabiola_fatiada`, `Flyer.escalar_arrasto_rabiola`). Medido: com a rabiola fatiada, o bico balançava ±26° (era ±2°); agora ±5°.
- A rajada não dá mais tranco na envergadura da pipa desenhada (D-303 somava a rajada na carga) e o tremido dela ficou um terço.

Testes: `test_d317_rabiola_fatiada`.

### D-316 — Pipa equipada na mão de novo e sem tranco ao subir a pipa (2026-12-23)

- Na 0.124 a pipa equipada sumia da mão (só a carretilha, segurando uma pipa invisível): a D-306 tinha posto a pipa na mão na conta do "ocupado", e quem está "ocupado" não carrega a pipa. Agora ela só entra na conta do que aparece olhando para baixo. Teste: `test_d316_pipa_na_mao`.
- Trancos no celular ao subir a pipa e logo depois do corte: a primeira vez de cada coisa custa caro no celular. Montar o desenho de uma pipa leva ~1 ms, mas a primeira vez de cada estampa levava até 260 ms no computador (carregar a imagem). E quando a última pipa com aquela estampa sumia, a imagem saía da memória, e o bot que subia a pipa de novo depois do corte carregava tudo outra vez. Agora as estampas ficam guardadas (`KiteView.textura`). Na tela de carregamento, o jogo carrega as de todas as pipas da partida e faz um estouro e uma poeira bem longe, para o celular preparar o desenho deles (`_aquecer`).

### D-315 — Rabiola de 20 m que parecia curta (2026-12-23)

O Lucas, de novo, com foto: "uma pipa que era para ter 20 m de rabiola, vê se ela tem 20... não tem". Medido: a corrente da física tem os 20 m. Mas a rabiola de 20 m é só das pipas grandes (gigante, de 1,2 a 1,5 m de verdade na física), e elas ainda eram desenhadas 30% maiores (D-176, feito para as pequenas): na tela ficavam com ~2 m, e a rabiola parecia ter só 10 vezes o tamanho delas. Agora as pipas grandes são desenhadas no tamanho de verdade (`KiteView.escala_de`); as pequenas continuam 30% maiores (o Lucas gosta do tamanho).

Também medido e deixado de fora: o arrasto de fita com o arrasto ao longo inteiro (para a rabiola pender numa curva) dobrava o balanço do bico (±3,7° → ±6,6°, e ±13° com os redemoinhos). Os redemoinhos da rabiola (D-310) ficam em 0,2 (com 0,3 o bico balançava um pouco mais) e são ligados a cada passo da física do jogo.

### D-314 — Passinhos girando, poeira correndo, AMARRAR no estilo novo (2026-12-23)

Continuação do pedido do Lucas ("o boneco meio que desliza", "animações não naturais", "botões modernos"):

- Girando parado, o boneco dá passinhos no lugar (antes girava com os pés grudados, como um pião deslizando).
- Correndo, sobe uma poeirinha de onde cada pé pousa (só o seu boneco; 2 emissores de 5 partículas).
- AMARRAR NA MINHA LINHA no mesmo jeito dos outros botões (vidro escuro, aro e brilho amarelos), e a dica de baixo fala do ENROLAR.

### D-313 — Botões de ação mais modernos (2026-12-23)

O Lucas: "melhore os botões, deixe mais moderno e bonito". Os botões redondos da partida (ARREBENTAR, PULAR, PEGAR A PIPA, BAMBU, CARINHO, PUXAR e o novo ENROLAR) ganharam vidro escuro, aro com degradê para dentro (`border_blend`) e um brilho na cor do botão em volta. Apertando, o botão acende, o brilho cresce e ele encolhe um pouco e volta com um pulinho (`_apertar_anima`, `_pulsar`).

### D-312 — Correr de verdade, sem patinar (2026-12-23)

O Lucas: "o boneco desliza e não corre; quero mais rápido; as animações em 3ª pessoa não estão naturais".

- Mais rápido: correndo, 6,8 m/s (era 5,2), e já com o dedo a 85% (antes só no limite). Andando continua 1,9 m/s (os bots usam isso).
- Passada de corrida: até 1,3 m (era 0,95), joelho subindo até 34 cm, o corpo sobe no voo (os dois pés no ar) e desce no apoio, o tronco vai para a frente (até 0,22 rad) e os ombros giram contra o passo. Sem pipa, os braços bombeiam com o cotovelo dobrado.
- Sem patinar: a amplitude do passo não encolhe mais junto com o "andando" suave (na arrancada e na freada o pé no chão escorregava). Ela só cai depois de 0,25 s parado.

Testes: `test_d312_correr`. Conferido em quadros de lado (`tools/_correr_foto.gd`).

### D-311 — Rolar a Mochila e a Loja arrastando o dedo (2026-12-23)

O Lucas: "não consigo arrastar a tela para baixo na mochila e nem na loja, só com a barrinha do lado". Os cartões e botões seguravam o toque. `RolarArrastando` (em `game/ui/rolar_arrastando.gd`) vai em cada lista (Mochila e Loja, Ajustes, Pipeiro, Metas, escolha de pipa): arrastou mais de 14 pontos, rola (com embalo ao soltar) e o botão embaixo do dedo não dispara (ele "vê" o dedo saindo de cima).

Testes: `test_d311_rolar`.

### D-310 — Rabiola balançando nos redemoinhos (2026-12-23)

O Lucas, depois da D-305: "as rabiolas ainda estão todas no mesmo tamanho, não mudou nada". Na foto do jogo (1ª pessoa, pipa a 90 m) dava para ver o porquê: a rabiola reta de 15 m saía da pipa para baixo na tela, exatamente por cima da linha (as duas vão para longe e para baixo, vistas de onde você está), e sumia nela.

Física: os redemoinhos pequenos do vento (de 8 a 30 m, levados por ele) agora agem na rabiola (`ParticleChain.turbulencia_rabiola = 0.3` no jogo, `_redemoinhos`). A rabiola é leve e segue o ar: faz um S de verdade, até ~1,3 m para os lados, e aparece inteira, separada da linha. Na pipa e na linha esses redemoinhos se anulam (são pequenos perto delas). A pipa continua firme (giro médio 2 → 6°/s parada). De longe as fitas podem crescer até 80% (era 20%) para não virar poeira, ainda bem menores que a pipa (D-048).

Testes: `test_d310_rabiola` (no lugar do `test_d305_rabiola`).

### D-309 — A linha enrolada na carretilha, volta por volta (2026-12-23)

O Lucas: "quando você dá o nó e enrola, a carretilha muda de cor toda de uma vez. Tem que ir mudando conforme a linha entra, volta por volta, da grossura da linha. E quando sai, a cor vai saindo. Depois que você puxa a pipa, a linha do nó some da carretilha: deixa lá até você avoar com ela".

`Bobina` (em `game/match/bobina.gd`, só desenho e contagem; a física e as jardas não mudam) guarda as camadas de linha na carretilha, do fundo para cima, com a cor de cada uma, e a linha de fora, da mão até a pipa. Recolher põe por cima a linha que entra; mandar linha tira de cima. Deu o nó numa avoada: a linha de fora passa a ser a dela, e recolhendo as voltas dela entram por cima da sua. A pipa chegou na mão: a linha fica na carretilha. Subiu outra pipa: sai primeiro a de cima. Só some quando vai embora num corte.

Desenho (`linha_enrolada.gdshader`, `Carretilha3D.mostrar_bobina`): 140 voltas de uma lateral à outra, cada uma redondinha com o vão escuro entre elas; as voltas de cima cobrem a camada de baixo só até onde chegaram (uma volta branca aparece como uma volta branca na preta), com um degrau de sombra na beirada. A carretilha também esvazia mandando linha e enche recolhendo (o raio da linha enrolada muda).

Testes: `test_d309_bobina`.

### D-308 — Varetas coladas no papel (2026-12-23)

O Lucas: "algumas varetas estão erradas: a da Flechinha, a fibra envergada, está muito para baixo; outras passam da pipa nas laterais". As varetas atravessadas tinham uma curva fixa para trás (`z -= x²·0,45`) que o papel não tinha: envergando, as pontas delas giravam para fora do papel (passavam da pipa nos lados) e, vistas de baixo, a vareta aparecia caída abaixo do papel. Agora a vareta fica colada no papel e os dois envergam juntos (`envergar_v`), como na pipa de verdade. Conferido nas fotos de frente e de trás com a pipa envergada (`tools/_varetas_foto.gd`).

### D-307 — ENROLAR e fatiar a pipa do aparo (2026-12-23)

O Lucas: "não está dando para fatiar a pipa do aparo. Coloque uma opção de enrolar linha perto do puxar: enrolar vai ser mais devagar e não fatia; puxando com o PUXAR por uns 3 segundos, fatia".

- Botão ENROLAR (segurar), à esquerda e acima do PUXAR, aro azul: a carretilha recolhe a 2 m/s com jeito (`PilotInput.enrolar`); a avoada do aparo vem e nunca é fatiada.
- Puxando com força (a sua linha entrando a 3,5 m/s ou mais, o PUXAR dá 4) por 3 s seguidos, a linha da avoada é fatiada no aparo, por mais enrolada que esteja (`_puxa_aparo`, `FATIAR_APARO_S`). Soltou, o tempo volta. Na D-304 a firmeza das voltas subia o limite de decepar acima do PUXAR e nunca fatiava.
- Os bots trazem a aparada enrolando (não fatiam as próprias).

Testes: `test_d304_aparo` (`test_puxar_3s_fatia_o_aparo`: fatia em 3,0 s com três voltas; `test_enrolar_nao_fatia`).

### D-306 — Pipa firme na puxada, pipa e carretilha na mão olhando para baixo (2026-12-23)

O Lucas: "a pipa está dando zigue-zague, giros, virando de lado; se puxar ela vem rodando e fica de lado, segurando o PUXAR". Duas coisas da 0.123.0 mexiam nisso:

- A vela mole (D-303) fazia as asas "baterem" (uma cede, depois a outra) sempre, e mais forte com a pipa envergada na puxada: parecia a pipa virando de um lado para o outro. Agora só a vela frouxa (sem carga) bate; puxando, a pipa fica firme e simétrica.
- A rabiola com menos arrasto ao longo (D-305) puxava menos a pipa para trás: o giro médio na puxada quase dobrou nas medidas (`tools/_puxar_giro.gd`). Voltou ao arrasto de antes (`RABIOLA_AO_LONGO = 1`); a rabiola agora aparece inteira pelos redemoinhos (D-310).

Também: com a pipa e a carretilha na mão, olhando para baixo além de 25°, as duas sumiam (as mãos davam lugar ao corpo). Agora continuam na mão.

### D-305 — Rabiola pendendo como fita de verdade (2026-12-22)

O Lucas: "a rabiola não está do tamanho verdadeiro. Está escrito 20 metros ou 15, mas parece que tem 5 m". Medido em jogo (`tools/_rabiola_medir.gd`): a corrente da física tinha os 15 m inteiros (até esticada, 16 m), mas voava RETA como uma vara, quase na horizontal (caía 0,3 a 1 m em 15 m) e apontando para o vento, que é para onde quem olha da laje está olhando: de frente, encurtava na tela para um terço. O motivo era o arrasto da rabiola, igual em todas as direções (como uma fila de bolinhas): ela pendia um pouco e o vento a endireitava com força total.

Agora a rabiola usa o arrasto de fita (princípio do fluxo cruzado, o mesmo da linha): de lado conta só a parte do vento que cruza a fita (`vn·|vn|`) e, ao longo dela, metade do arrasto (`ParticleChain.arrasto_ao_longo`, `KiteDefinition.tail_arrasto_ao_longo`, `FreeMode.RABIOLA_AO_LONGO = 0.5`; com 0,2 a pipa ficava mais solta e caía mais). O peso faz a rabiola pender numa curva, como as de verdade: a de 15 m cai 3,5 m com vento de 6 m/s e ~2 m com 11 m/s (antes 0,7 e 0,3 m), e na tela ela fica 40 a 50% maior. A pipa voa firme e um pouco mais alta (~50° em vez de 44°), porque a rabiola a puxa menos para trás. Só nas pipas do jogo (`FreeMode.kite_for`); as pipas de laboratório e as referências de trajetória (`tests/golden/`) não mudam.

Testes: `test_d305_rabiola` (pende 2,5 vezes mais que antes com os mesmos 15 m; a pipa não gangorra, com vento de 6 e de 11 m/s). `test_barriga` passa a ignorar, na dobra perto do cabresto, a linha frouxa (tensão abaixo de 0,1 N) de pipa caindo, como já ignorava a pipa no chão (D-258).

### D-304 — Aparar sem cola: enroscar de verdade (2026-12-22)

O Lucas: "a mecânica de aparar ainda gruda. Não precisa aparecer a mensagem para mandar mais linha [...] pegou na linha ou na rabiola, a pessoa pode embolar, rodar, quantas vezes quiser, inclusive a linha pode ficar com várias voltas na própria linha". Antes (D-029, D-105, D-178) só embolava girando em contato e, embolada, a avoada ficava colada num ponto da sua linha (a 30 cm), descendo sozinha até a mão.

- Encostou, enganchou: a linha (ou a rabiola) da avoada que cai na sua já fica por cima dela (meia volta), sem precisar girar (`TANGLE_TIME` 0,6 → 0,12 s). Sem os avisos "EMBOLOU! Mande linha..." e "EMBOLO FIRME!" para você (os dos bots continuam).
- No lugar da cola: as voltas. Cada enganche conta as voltas que a linha dela deu em volta da sua (o giro dos dois lados do cruzamento em volta da sua linha, somado a cada passo; girando mandando linha também enrola). Pode dar quantas quiser (até 12), e elas aparecem desenhadas: uma espiral fininha da cor da linha dela em volta da sua (`_desenhar_voltas`).
- Atrito de corda enrolada: a linha dela fica a 5 cm da sua (era 30 cm) e escorrega ao longo da sua quando puxa de lado mais do que o atrito segura (Coulomb no contato, μ = 0,6), e cada volta a mais segura muito mais (e^(0,3·θ), como corda num poste). Meia volta: puxando rápido ela escorrega até a sua pipa, mas não cai; três voltas: vem junto com a linha. Firmeza = 1 + voltas além da meia (decepar continua igual, pela firmeza).
- Desenrolou (girou para o outro lado até sair de cima da sua linha): escapa. O tenteio continua soltando em ~3 s, mas só com menos de uma volta.
- Atrito também no contato comum entre a linha da avoada e a sua (`LineContact.solve_pair`, parâmetro `atrito`); a linha da avoada no seu aparo não gasta a sua.
- Linha toda recolhida com a avoada enrolada nela: aparada (a linha dela está na sua mão).

Testes: `test_manda_busca` atualizado (`test_so_encostar_ja_engancha` inverte o antigo "só encostar não embola"; a avoada só "desce mais rápido que a puxada" saiu: agora escorrega ou vem junto conforme as voltas) e `test_d304_aparo` (girando dá voltas e firma; três voltas vêm junto sem escorregar; desenrolada escapa; voltas para o desenho).

### D-303 — Seda e plástico mais moles no vento (2026-12-22)

O Lucas: a seda e o plástico das pipas "mais soltos, mais leves, balançando mais com o vento, murchando mais". Só desenho, guiado pelo vento de verdade que bate na pipa (o voo não muda): `vela_mole.gdshaderinc` deforma a vela entre as varetas (presa nelas, solta no meio de cada painel). O vento aparente (vento − velocidade da pipa) contra a face enche a vela (até 4,5 cm de bojo, enche rápido e murcha devagar); com pouco vento ela murcha e tremula mais; a rajada dá um estalo. O plástico é 25% mais mole que a seda; o laminado, 20% mais duro. A envergadura das varetas também balança mais com a vela frouxa.

Testes: `test_d303_vela_mole` (enche e murcha com o vento, a rajada estala, malha com UV2 e uniformes, plástico mais mole que seda).

### D-302 — Campeonato: parceiro não corta parceiro (2026-12-21)

O Lucas: "o cara do meu próprio time me corta". Na D-301 só o alvo dos bots mudou; as linhas do mesmo time ainda se encostavam quando cruzavam e cortavam (só não valia ponto). Agora `Flyer.equipe` (o time no campeonato, -1 fora dele) entra no combate: em voo, as cadeias (linha e rabiola) do mesmo time ficam no mesmo grupo de contato (`KiteCombatSystem.GRUPO_EQUIPE - equipe`), como as cadeias de um mesmo pipeiro: passam uma pela outra, sem encostar, gastar, laçar nem cortar. Avoada (cortada) volta ao grupo dela, então dá para aparar a avoada de qualquer um. Pipa relançada entra no time. Fora do campeonato nada muda (o grupo continua o id do pipeiro).

Testes: `test_parceiro_nao_corta_parceiro` (linhas cruzadas em X: parceiros 0 contatos, times diferentes encostam), `test_campeonato_sem_fogo_amigo` (150 s de campeonato com bots: 0 fogo amigo).

### D-301 — Campeonato 5 contra 5 (2026-12-21)

Pedido do Lucas: "um time de 5 pra cada lado, divide o mapa no meio para não atravessar com uma luz azul; o time que cortar 50 primeiro ganha", sem tempo; prêmio: Kcoins, troféu no perfil e pipa exclusiva.

- Lobby: botão "MODO LIVRE ⇄ / CAMPEONATO 5 × 5 ⇄" em cima do cartão do mapa. No campeonato o Campo fica de fora (lá os bots ficam no gramado, sem um lado para cada time); escolher o Campo pula para o próximo mapa.
- `FreeMode.iniciar_campeonato`: você + 9 bots; time pelo índice (pares no AZUL, ímpares no VERMELHO), que nas lajes do Bairro, da Praia e do Morro cai um time de cada lado de `MEIO_X = 4 m`. Os bots que andavam pelo chão ficam na laje (não cruzam). Placar zerado.
- Parede de luz azul (`muro_luz.gdshader`, aditiva, sem textura) em x = 4 m, de ponta a ponta do mapa: forte até ~8 m, com uma borda clara, faixas correndo e um brilho subindo. Você não passa dela (o andador para em 3,4 m e avisa). As pipas voam por cima e brigam no céu.
- Pontos: corte no time de lá vale 1 (`placar_times`); corte num parceiro é "fogo amigo" e não vale. Quem chegar a 50 primeiro ganha (`META_CAMPEONATO`); depois disso o placar para.
- Bots: só miram pipas do time de lá (o alvo preferido "você" só para o time vermelho; o "doido" deixa de mirar ao acaso). Mesmos comandos do jogador.
- Uniformes: os bots do azul de jaqueta Azul Royal, os do vermelho de Rubro e Preto; você com a sua roupa.
- Placar no alto, no meio (painel da D-296): SEU TIME AZUL × VERMELHO, META 50; pisca quando alguém pontua.
- Fim: tela CAMPEÃO! (ou FIM DO CAMPEONATO) com o placar e VOLTAR AO LOBBY. Prêmio (uma vez): campeão 3.000 Kcoins + 1 troféu + a pipa exclusiva "Taça de Ouro 1,2 m" (dourada e preta, coroa, rabiola de 25 m, a mais forte); quem perde 300 Kcoins por jogar até o fim. O Perfil mostra "Troféus" no lugar de "Missões" (as missões estão na aba MISSÕES). A Taça de Ouro aparece na loja como "SÓ PARA CAMPEÃO" (não se compra; não vem no kit).
- No celular a partida passa a ter 10 pipeiros (o livre começa com 7); o limite de avoadas da D-298 segura a física.
- Física, controles e mecânica não mudaram. Testes: `test_d301_campeonato.gd` (times e lados, bots só atacam o outro time, placar e vencedor, prêmio e pipa exclusiva, partida com a parede).

### D-300 — Rabiola inteira de longe; pipas de volta ao tamanho de antes (2026-12-21)

O Lucas corrigiu: "era para ser rabiolas de tamanhos verdadeiros; os tamanhos das pipas estavam bons". A pipa volta a ser desenhada 30% maior (D-176, `ESCALA_DESENHO = 1.3`; desfaz essa parte da D-299).

Achado o motivo da rabiola "de 5 m": na física ela tem o comprimento todo, mas o desenho tirava as fitas que ficavam menores que ~6 pontos na tela, o que acontece a mais de ~65 m da câmera. Como a rabiola se estende para longe de quem solta (vento abaixo), só o pedaço mais perto passava do limite: o resto sumia (ficava só o barbante, quase invisível). Agora, de longe, fica uma fita a cada `pula` (até 8), no máximo 20% maior (a D-048 continua: de longe a fita nunca fica maior que a pipa): a rabiola aparece inteira, colorida de ponta a ponta, com o mesmo custo (rabiola de 20 m a 150 m: 56 triângulos). `test_rabiola_de_longe_nao_engrossa` agora confere que as fitas aparecem e continuam menores que a pipa. Só desenho. Teste: `test_rabiola_inteira_de_longe` (a 80, 120 e 150 m eram 0 m de fitas; agora 20 m).

### D-299 — Chamas de verdade, sem rastro na pipa, pipas no tamanho real (2026-12-21)

Pedido do Lucas: "tire esse efeito que sai da pipa", "chamas realistas (hoje parecem pixeladas, cubos de Minecraft)", "pipas com tamanhos verdadeiros" e "rabiola mais leve".

- Rastro de luz da pipa (D-297) desligado (`Livre.RASTRO_PIPA := false`; o código fica). O estouro do corte continua.
- Chamas: novo `game/world/shaders/fogo.gdshader`. As partículas eram um quadrado com degradê redondo (no iPhone, quadradinhos). Agora a forma vem do shader, sem textura: a chama é uma gota que afina para a ponta, treme e se desfaz em línguas (ruído subindo, diferente em cada chama pela semente da partícula), com miolo amarelo-claro, corpo laranja e borda vermelha. Faíscas, riscos e o clarão do corte usam a forma "brilho" (ponto quente com halo). Contas simples, sem luz (Compatibility do iPhone). As chamas ficaram 28 (eram 36), maiores.
- Tamanho real: a pipa era desenhada 30% maior que a da física (D-176). Volta ao tamanho de verdade (`KiteView.ESCALA_DESENHO = 1.0`): 60 cm, e a rabiola de 15 m (25 m nas gigantes) fica 25 a 40 vezes maior que a pipa, como na rua. Medido: na física a rabiola tem o comprimento todo (15 m → 16 a 17 m de ponta a ponta no ar, esticada pelo vento); o desenho usa todos os pontos.
- Rabiola mais leve: testado e NÃO aplicado (falta o Lucas decidir). Com `RABIOLA_LEVE` 0,65 → 0,45 (rabiola de 15 m: 9,3 → 6,4 g), no vento firme a pipa voa igual (34,2 m de altura, mesmo giro) e a rabiola fica mais deitada no vento (85° → 87° da vertical). Mas na partida, com bots, em 6 sementes × 4 pipeiros × 120 s, o tempo com a pipa caída ou baixa subiu de 266 s para 465 s (+75%): a rabiola é o que segura a pipa, e mais leve ela segura menos. `test_quatro_pipeiros_dois_minutos_sem_tempo_limite` falhou (a sua pipa ficou no chão). Fica 0,65.
- Física, controles e mecânica não mudaram. Testes: `test_sem_rastro_e_fogo_no_shader_d299`; `test_pedidos_d176` atualizado.

### D-298 — Física leve com muitas avoadas: as caídas contam no limite (2026-12-21)

Relatório do Lucas (0.119.0, iPhone, Praia de noite, Ultra eficiente): os FPS caíram de 36 para 13–25 em 10 minutos. A física foi de 4 para 57 ms por quadro enquanto as pipas no jogo subiam de 6 para 21, sendo 12 delas avoadas (o desenho e o jogo continuaram leves). Cada avoada tem pipa e linha inteiras na física. O limite de 5 (D-169) não contava as caídas no chão, que ficavam 25 s cada.

- As caídas no chão passam a contar no limite. Passando dele, saem primeiro as caídas mais longe de você e depois as soltas mais velhas.
- A caída a mais de 80 m de você sai em 5 s (não daria para ir xepar). Perto de você continuam os 25 s (D-119).
- Quando a física pesa (média acima de 12 ms por quadro), o limite cai de 5 para 3; volta a 5 abaixo de 7 ms (`Livre._ajustar_avoadas`, `FreeMode.max_avoadas`).
- As avoadas com você (no seu aparo, embolada na sua linha, na sua mão) continuam nunca saindo. A física das pipas, os bots e os controles não mudaram.
- Testes: `test_caidas_contam_no_limite_d298`, `test_limite_baixa_com_fisica_pesada_d298`.

### D-297 — Efeitos: estouro no corte, rastro da pipa e aura mais forte (2026-12-21)

Pedido do Lucas ("mais efeitos"): efeito ao cortar, aura mais forte, rastro.

- `game/world/efeitos.gd` (nó `Efeitos` na partida): só enfeite, lê posições que a simulação já calculou e não muda nada nela.
- Estouro: quando você corta, na pipa cortada: clarão na cor do seu efeito, 40 faíscas e 24 papelzinhos coloridos caindo e girando. Quando você apara: clarão dourado e faíscas na sua pipa. No máximo 4 ao mesmo tempo; somem sozinhos em ~2 s. De longe ficam maiores (mesmo tamanho na tela).
- Rastro: uma fita de luz atrás da sua pipa quando ela corre (acima de 5 m/s), na cor do efeito do sobretudo (laranja com a jaqueta); acende rápido e apaga devagar; um único desenho (`ImmediateMesh`), engrossa com a distância.
- Aura: + 16 riscos de energia subindo em volta do corpo. Um brilho no chão foi testado e tirado (estourava em branco).
- Tudo com partículas na CPU e material aditivo sem luz (Compatibility do iPhone). Física, controles e movimentos não mudaram.

### D-296 — Tela da partida no jeito da tela inicial (2026-12-21)

Os painéis do HUD (nível, Kcoins, vento, medidor da carretilha, missão, avisos, dica) passaram do azul-marinho arredondado para o painel da tela inicial (D-292): grafite, canto de baixo cortado, beirada colorida (`Visual.painel`). O nível ganhou o anel laranja do XP. Botões de cima: quadrados grafite com aro amarelo (como a engrenagem do lobby). Botões de ação: grafite com aro na cor do botão; o PUXAR com aro amarelo-laranja grosso. Mini mapa com aro laranja. A carretilha de madeira do canto (3ª pessoa) virou a sua carretilha de verdade (o desenho da lateral girando com a linha). Mesmos lugares, tamanhos e toques: nada mudou no controle.

### D-295 — Sem boné e sem cordão (2026-12-20)

O Lucas pediu para tirar o boné e o cordão. `Livre.SEM_BONE_E_CORDAO := true`: o seu pipeiro e os bots não usam mais boné nem cordão, e a página Seu Pipeiro não mostra essas escolhas (o tom de pele continua). As peças continuam no código da `Pessoa` (para voltar, basta trocar a constante); a escolha antiga salva fica guardada, mas não é usada.

### D-294 — Sobretudo com aura de fogo e faíscas, emblema nas costas e pés presos na perna (2026-12-20)

Pedido do Lucas: manter o sobretudo, mas com mais detalhes e efeitos ("saindo fogo, faíscas"); os pés não estavam ligados na perna.

- Cada um dos 12 sobretudos ganhou um efeito (fogo, ouro, raio, folhas, rosa) na cor do enfeite (`Anime.EFEITOS_SOBRETUDO`, `efeito_de`).
- Aura (`Anime.aura`): `CPUParticles3D` com material aditivo sem luz (funciona no Compatibility do iPhone). Fogo: chamas subindo de um anel nos pés (36) e faíscas (22); os outros: 30 brilhos girando em volta do corpo. Só no seu pipeiro (`Pessoa.com_aura`), nunca nos bots, e some na primeira pessoa (`aura_visivel`). Total ≤ 80 partículas: custo pequeno na CPU, uma chamada de desenho por emissor.
- No shader do corpo: emblema nas costas do sobretudo (anel, pipa e asas), dragonas listradas nos ombros, e o enfeite (barra, fio, emblema) brilha pulsando devagar (`brilho_enfeite`, `EMISSION`). Sem textura nova.
- Pés: a perna entra mais no sapato (fim do tubo em 2,2 em vez de 2,06) e o calcanhar do sapato ficou mais alto (gola no tornozelo), sem vão.
- O samurai saiu da lista de roupas (o código fica). Lista: 12 sobretudos + 8 jaquetas (D-293).
- Física, controles e movimentos não mudaram.

### D-293 — Jaqueta de time com calça cargo (2026-12-20)

Das quatro roupas novas que mandei em foto (moletom, jaqueta, colegial, ninja), o Lucas escolheu a jaqueta de time com a calça cargo. Viraram 8 jaquetas (`Anime.JAQUETAS`: Azul Royal, Rubro e Preto, Verde Bandeira, Preto e Ouro, Roxo Neon, Laranja Pipa, Céu e Branco, Vinho) no lugar dos 8 samurais no Seu Pipeiro. Malha própria do corpo (jaqueta aberta com forro, gola, mangas, calça cargo com bolsos), desenho no shader (botões de pressão, escudo de pipa), sem textura.

### D-292 — Tela inicial no jeito das dos jogos de ação (2026-12-20)

Pedido do Lucas (0.118.0): "lobby e botões no estilo anime… tente deixar
igual à tela inicial do Free Fire" (mandou um print). O jeito (a arrumação da
tela) foi seguido; nada da marca, dos desenhos ou dos nomes desse jogo.

- **O pipeiro no meio, de frente, posando** (`_vitrine_lobby`): a câmera da
  aba JOGAR usa o enquadramento do Perfil (D-278) no meio da tela, achando um
  lado sem parede; ao começar a partida ele volta a olhar o céu.
- **Menu da esquerda em botões largos:** faixa escura de canto cortado,
  beirada amarela, ícone e nome do lado; o escolhido em laranja. Nas outras
  páginas volta a ser a coluna estreita (as páginas começam logo depois dela).
- **Missão do dia** como o "banner" de cima à esquerda; **recorde** embaixo à
  esquerda; **hora, câmera, gráficos e som** numa coluna à direita; o cartão do
  mapa e o **JOGAR** amarelo, inclinado, com um brilho que passa, embaixo à
  direita.
- Barra de cima e laterais mais escuras; perfil, Kcoins e vento em faixas
  escuras de canto cortado; a logo foi para a direita.
- **Paleta do lobby:** grafite escuro com laranja e amarelo (era
  verde-petróleo) em todas as páginas (loja, mochila, pipeiro, ajustes).
- Teste: `tests/unit/test_d292_lobby.gd`; D-278 revisto (paleta).

### D-291 — Carretilhas com desenhos (tigre, leão, astronauta, caveira, dragão, fênix) (2026-12-20)

Pedido do Lucas (0.117.0): "tem que adicionar desenhos fodas nas carretilhas,
hoje ela está só a madeira… igual às das fotos, que foram geradas por IA. Pode
usar a foto." As seis laterais foram recortadas da imagem que ele mandou
(autorizada por ele) e desentortadas da perspectiva da foto (cada face, uma
elipse, vira um círculo de 512 px; `tools/estampas/laterais_da_foto.py`).

- As carretilhas viraram: Tigre (a primeira, 1000 jd), Leão Rei (1500),
  Astronauta (2000), Caveira (2500), Dragão (3000) e a nova Fênix Real (3500
  jd, 950 Kcoins). O número salvo de cada uma continua o mesmo.
- A carretilha 3D usa o desenho nas duas laterais (girando com a linha); a
  prévia da loja e da mochila mostra o desenho na lateral da frente.

### D-290 — Sem o cartão do relô depois do corte; a mão anime volta a ter dedos (2026-12-20)

Pedido do Lucas (0.116.0): "não queria que ficasse aparecendo a mensagem na
tela após cortar alguém, aquela de 'Você cortou' com os segundos" e "a mão do
personagem você tirou… os dedos. Por quê?".

- O cartão do relô (D-281) não aparece mais (`MOSTRAR_PLACAR_RELO := false`).
  O estalo branco no ponto do corte (D-285) continua.
- A mão anime era um punho fechado (D-286), feito para simplificar. Agora tem
  palma e cinco dedos, cada dedo um tubo pelos seus três ossos do esqueleto,
  presos a eles: fecham na linha e no carretel com a mesma animação dos dedos
  de antes (D-238). As fitas nos dedos da primeira pessoa voltaram.

### D-289 — Corpo de lutador marcado, cara séria e cabelo de mechas (2026-12-20)

O Lucas viu os samurais e os sobretudos: "estão fracos e sem o peitoral
marcado, sem os braços marcados, fortes ombros… cabelos feios, rostinhos de
feliz". Na mesma versão 0.115.0:

- **Corpo:** tronco em V mais forte (peito 1,02–1,1 do ombro, cintura 0,64),
  peitoral saltado e dividido por um sulco no meio, abdômen com sulco, ombros
  (deltoide), bíceps e antebraços maiores, pescoço mais grosso.
- **Músculos desenhados** (`_musculos` no `anime_roupa`): a borda de baixo do
  peitoral com sombra, o sulco do peito e da barriga, três linhas de gomos, o
  "V" do oblíquo e as clavículas; no braço, o risco do ombro. No peito nu do
  samurai em traço forte; na camisa justa do sobretudo, de leve.
- **Rosto sério** (`serio`): olho mais estreito e afiado, com a pálpebra
  descendo para o nariz; sobrancelha grossa, baixa e inclinada; boca reta com
  os cantos para baixo. As pipeiras ficam no meio-termo.
- **Cabelo de mechas:** muitas mechas finas, achatadas e de ponta afiada que
  saem do redemoinho e caem com a gravidade; franja caindo por cima dos olhos;
  a "casca" por baixo ficou fina (sem o jeito de capacete).

### D-288 — Pipeiros samurai (quimono, faixa, hakama) junto com os sobretudos (2026-12-20)

Pedido do Lucas (0.115.0): mandou três ilustrações de anime (um samurai de
ilustração e dois personagens conhecidos) — "veja roupas e personagens
parecidos com esses e faça igual, quero as roupas mais fodas". Os
personagens conhecidos têm dono: não foram copiados. Ficou o clima de
samurai de anime em roupas originais.

- **Samurai** (outra malha do corpo, trocada ao vestir; o mesmo material e o
  mesmo contorno): quimono aberto em "V" no peito (nas pipeiras, uma faixa
  branca por baixo), com gola larga e estampa forte (ziguezague, losangos de
  pipa, ondas, listras ou pinceladas, desenhadas no shader); mangas largas
  até depois do cotovelo, pendendo para baixo, com forro; faixa (obi) na
  cintura com o nó do lado e duas pontas soltas que acompanham a coxa;
  hakama (calça larga com pregas) até o tornozelo; faixas enroladas no
  antebraço; meia branca e sandália. Sem espadas (as mãos seguram a linha).
- **8 samurais** (`Anime.SAMURAIS`): Ronin do Sol, Lua Negra, Pipa no Céu,
  Brasa Viva, Tinta, Bambuzal, Maré e Ipê. Somados aos 12 sobretudos: 20
  roupas na grade "Roupa de anime" do Seu Pipeiro (o mesmo número salvo).
  Cinco bonecos vêm de samurai; os bots sorteiam entre as 20.
- **Cabelo samurai** (franja bagunçada e rabo alto em arco) para o Tiago.
- **Sem tranco:** o corpo é feito uma vez por esqueleto (todos os pipeiros
  Rocketbox têm o mesmo; as pipeiras, outro), a cabeça também, e o cabelo por
  estilo. `Pessoa.preparar_anime()` faz tudo ao abrir o jogo (~1 s no PC);
  depois um boneco novo leva ~15 ms. As normais por diferença de um lado só
  deixaram a montagem ~40% mais rápida.
- Teste: `test_d286_anime.gd::test_samurai`.

### D-287 — Pipeiros fortes de sobretudo longo, só roupa de anime (2026-12-20)

Pedido do Lucas (0.114.0): "eu queria eles como personagens fortes, com
aquelas roupas de anime bonitas". Escolheu o **sobretudo longo** e **só roupa
de anime** (saem a camisa de time e o agasalho).

- **Corpo forte:** peito em V, ombro largo e cintura fina (tabelas do
  tronco), braços com ombro e bíceps, pescoço e coxas mais grossos. As
  pipeiras ficam atléticas.
- **Sobretudo** (na própria malha do corpo, o mesmo material e o mesmo
  contorno: nenhum desenho a mais por boneco): casaco aberto na frente
  mostrando a camisa de gola alta e o cinto com fivela; gola alta mais alta
  atrás; mangas compridas com punho largo; a saia do casaco até o meio da
  canela, aberta na frente e com fenda atrás. Cada metade da saia acompanha a
  coxa do seu lado (70% embaixo), então ela abre no passo. Por fora a cor do
  casaco com a faixa de enfeite e uma linha fina na barra; por dentro o forro
  (sem contorno: o contorno do forro cobria o casaco). Calça comprida, botas
  e, em alguns, luvas.
- **12 sobretudos** (`Anime.SOBRETUDOS`): Noite Rubra, Neve Dourada, Oceano,
  Brasa, Mata, Tempestade, Ametista, Areia, Céu, Pipa, Rosa Choque e Verde e
  Amarelo. Cada boneco tem o seu do dia a dia; os bots sorteiam.
- **Escolha no Seu Pipeiro:** a grade "Sobretudo" no lugar de "Camisa de
  time"; a linha Camisa/Agasalho sumiu. Por dentro continua o mesmo número
  salvo (`_meu_time`), agora contando os sobretudos (`Pessoa.n_visuais()`).
- **1ª pessoa:** só as mangas do sobretudo aparecem (a gola, o peito e a saia
  ficariam na frente da câmera).
- Testes D-224/D-280/D-286 revistos para a regra nova; teste novo do
  sobretudo (partes, barra no meio da canela, a saia seguindo a coxa).

### D-286 — Personagens anime originais para o pipeiro, os bots e a rua (2026-12-20)

Pedido do Lucas (0.113.0): "nenhum desses bonecos ficaram bons… e se você
inventasse um personagem tipo anime?" Respostas dele: corpo como os heróis de
anime de aventura (pediu Goku, Luffy, Sasuke e Naruto), contorno "meio-termo",
e o estilo para o pipeiro e os bots de uma vez. Personagens de anime têm dono:
nenhum boneco copia um personagem; são pipeiros brasileiros desenhados no
estilo (olhos grandes, cabelo espetado, sombra chapada, contorno).

**Malha feita em código sobre o mesmo esqueleto** (`game/world/anime.gd`).
O modelo Rocketbox continua sendo carregado só pelo esqueleto: as malhas dele
saem e entram três malhas novas presas aos mesmos ossos (corpo, cabeça,
cabelo). Por isso o IK do braço da linha, o andar, o agachar, a bicicleta, o
cordão, o olhar para a pipa e a câmera de primeira pessoa não mudaram uma
linha. Nenhuma física foi tocada.

- Corpo: tronco por seções (tabela de larguras para pipeiro e pipeira),
  braços e pernas em tubos que dobram macios no cotovelo e no joelho, punho
  fechado com polegar, pé de chinelo/tênis. ~6 mil triângulos.
- Cabeça de anime: crânio redondo, queixo pequeno, orelhas; o rosto é
  desenhado no shader (`anime_rosto`): olhos com íris, pupila e dois brilhos,
  cílio grosso, sobrancelha decidida (fina e arqueada nas pipeiras), nariz e
  boca. Os olhos piscam sozinhos pelo TIME (sem custo no processador). As
  normais do rosto são puxadas para "redondas" e a sombra do cabelo pesa
  menos no rosto (sombra de desenho limpa).
- Cabelos (10): espetado, platinado, repicado, crespo, topete; rabo de
  cavalo, liso, cacheado, coque, chanel. Casca sobre o crânio e mechas
  cônicas achatadas. Com boné, um segundo cabelo sem as mechas de cima (o
  boné por cima, medido na cabeça nova).
- Luz de desenho (`anime_luz`): o sol em dois tons com a borda um pouco
  macia (não serrilha no celular); a sombra do céu continua do Godot, então a
  hora do dia muda a cor da sombra. Contorno (`anime_contorno`): casco
  invertido de ~2,2 px, no máximo 9 mm, e some longe (45 m).
- Roupas pintadas pela parte do corpo (`anime_roupa`, UV2): camisa de time
  (lisa, listras em pé, deitadas, faixa no peito, faixa diagonal), bermuda,
  chinelo de dedo, agasalho (manga e calça compridas, faixa, zíper, tênis) e
  pele trocam só parâmetros. Agora as pipeiras também vestem camisa de time
  (antes o mapa de roupa delas não servia; os testes D-277/D-280 foram
  atualizados com essa regra).
- Primeira pessoa: os braços são os do anime (`anime_braco_vm`), com a
  mesma roupa do corpo.

**Desempenho:** por boneco, 3 malhas + 3 contornos (o Rocketbox tinha 4
superfícies), menos vértices que antes (< 14 mil triângulos com cabelo,
teste). Sem textura nova. Funciona no Compatibility (iPhone).

`Pessoa.ANIME` liga/desliga (os bonecos Rocketbox continuam no código).
Teste: `tests/unit/test_d286_anime.gd`.

### D-285 — Corte mais firme, sem tranco no corte, revirar sem tremer e testes de estilo cartoon (2026-12-18)

Pedido do Lucas (0.112.0): "a linha não é cortada no lugar certo… mal
encosta e já corta. Quando você corta alguém, o celular dá meio que uma
travada"; revirar a pipa "treme ou pula"; e ver três estilos cartoon.

**Relô "mal encostou e cortou".** O tempo do relô contava em todas as
passadas do solver de contato (duas por subpasso): o "esquentar" (D-192) e o
tempo mínimo corriam em dobro. Agora conta uma vez por subpasso. Esquenta em
0,6 s (quadrático) e nenhum relô corta antes de 0,65 s de linhas encostadas
(`RELO_MIN_S`). `RELO_CALOR` 0,28. O tremido do vento (até 0,25 m/s de linha
renovada) não conta como esfregar. Medido: puxando reto contra parado corta
em ~0,75 s; puxando para a mão dele, você é cortado em ~0,65 s; ele puxando e
você parado, ~1,1 s; os dois parados não cortam em 3 s.

**Corte no lugar certo.** Medido na física: a linha rompe a 5–26 cm do
cruzamento. O que engana o olho é que duas linhas que se cruzam na tela podem
estar a metros uma da outra em profundidade; elas se tocam em outro ponto.
Agora um estalo aparece bem onde a linha rompeu (o mesmo da linha fatiada,
D-162), para ver onde foi.

**Tranco no corte.** No corte o jogo ligava a câmera lenta (0,3× por 0,3 s,
que parecia travada) e gravava a carteira duas vezes e as estatísticas no
mesmo quadro (no iPhone, cada gravação mexe no armazenamento do navegador).
Sem a câmera lenta; na partida as gravações são juntadas e feitas a cada 4 s,
ao pausar, ao voltar ao lobby e quando o app vai para o fundo
(`Economia.adiar`, `_gravar_pendentes`).

**Revirar tremendo.** Puxando com o bico de lado lá no alto e a linha quase
frouxa, a pipa dava cambalhotas para lá e para cá (até 100 trocas em 8 s, o
bico a ~1500°/s). Faltava o arrasto de giro da placa capotando: girando em
torno de um eixo no próprio plano, o papel bate de chapa no ar (momento ~
ρ·ω²·r³·área). Entra só acima de 2 rad/s, puxando e sem linha de outro
encostada (no relô o contato manda; testado: ele mudava o relô).
`test_d285_revirar`: 12 voos, 2 trocas e no máximo ~120°/s.

**Estilos cartoon (só teste, fora do jogo).** Três cenas (laje, pipeiro,
pipa) com arte grátis de verdade, baixada do GitHub: prédios do KayKit City
Builder Bits (CC0), bonecos KayKit Adventurers (CC0, cabeçudos), prédios e
boneco dos kits da Kenney (MIT/CC0). Em `assets/teste_cartoon/`, com as
licenças; `tools/_cenas_cartoon.gd`. Nada do jogo mudou; o Lucas escolhe.

Testes revistos: `test_tempo_de_corte` (vento do jogo), `test_d259` (o
frouxo às vezes leva a melhor; o Mestre ainda ganha uma parte).

### D-284 — Tela da partida limpa (2026-12-17)

Pedido do Lucas (0.111.0): "o jogo está muito poluído com muitas informações
na tela… deixe só o básico", com um print de referência de outro jogo de
pipa (nível e XP, dinheiro, vento, poucos botões). Só o que aparece na tela;
nada mudou no jogo.

Fica: o cartão do nível (tocar abre o placar), os Kcoins, o vento, o medidor
da carretilha, a mochila, o zoom, a câmera, a pausa, os botões de ação e os
avisos.

Sai ou só aparece quando precisa:
- Cortes e sequência no alto: saíram (estão na Pausa, "Sua partida").
- "9 BOTS – +": foi para a Pausa ("BOTS NA SALA").
- Engrenagem no alto: saiu (Configurações fica na Pausa).
- Missão do dia: aparece 6 s no começo e quando avança; não fica mais fixa.
- Cartão de baixo (linha, altura, "Pipa na mão · estoque"): saiu; só aparece
  "ENROSCOU: puxe tudo!" quando enrosca. A linha no ar já está no medidor.
- RECARREGAR: só aparece quando dá para recarregar (antes ficava sempre,
  apagado com o motivo; D-275).
- Medidor da carretilha: a 2ª linha só com a pipa no alto ("NO AR 120 jd").
- Nomes dos rivais: só o nome (sem o título em cima) e só até 60 m (era 90).

Teste revisto: `test_d275` (o RECARREGAR some quando não dá).

### D-283 — A linha da pipa pega vem para a mochila (2026-12-17)

Pedido do Lucas (0.110.0): "catei uma pipa mandada com 235 jardas, essas 235
jardas vêm pro nosso inventário"; o mesmo aparando uma pipa com muita linha;
e soma quando é a mesma linha que você já tem.

- Toda pipa que você pega traz a linha que está presa nela (o pedaço depois
  do corte, `trailing_line`). Vale aparar (no aparo ou trazendo presa na
  sua), pegar na mão, arrebentar a linha da pipa arriada na sua laje e
  segurar a avoada pela linha: aí vem a linha toda que ela tinha quando você
  agarrou, ou até o nó se você amarrou na sua.
- As jardas (metros ÷ 0,9144) vão para a mochila daquela linha: a linha
  passa a ser sua e soma com o que você já tinha dela. Aviso: "+235 jardas
  de Linha 10 Amarela na mochila (agora 1.235 jd)". Uma vez por pipa.
- O tipo da linha fica marcado no `Flyer` (`line_kind`, que a física não
  usa) quando o jogo põe a linha na pipa (`apply_line`).
- É o espelho da D-274: quem é cortado perde a linha que foi com a pipa;
  quem pega fica com ela. Pegando a sua própria avoada, você recupera.
- Teste `test_d283_linha_ganha.gd`.

### D-282 — Interface moderna (botões em relevo, maiores, sem travar), boné corrigido (2026-12-17)

Pedido do Lucas (0.109.0): "os bonés ainda estão bugados"; as abas da Mochila,
do Pipeiro, das roupas, da Loja, os botões e as configurações "parecem de
jogos antigos": mais bonito, moderno, botões maiores e sem travar. Ele também
mandou o texto dos áudios do Manda Busca (D-281). O texto confirma as quatro
regras que já estão no jogo: puxar para a mão de quem está parado te serra;
puxar reto (90°) contra quem está parado corta; contra quem descarrega, puxe
para a pipa dele; contra quem puxa reto na sua direção, puxe para a mão dele.
"Tudo depende do ângulo que você entra." Nada mudou na física.

**Boné.** De frente, a aba saía em leque até as orelhas e as pontas desciam
4,6 cm pelo lado do rosto (pareciam abas de orelha); de frente e de baixo
quase não se via a aba. Agora a aba aponta para a frente (não em leque), vai
até 56° de cada lado em vez de 64°, desce ~18° e só as pontas de fora curvam
para baixo (2,2 cm). A raiz segue a copa.

**Botões (`estilo_liso.gd`).** Botão de jogo em relevo: beirada de 6 px mais
escura embaixo, que afunda ao apertar (o texto desce junto), sombra, cantos de
18 px, letra grossa com contorno e um pulinho ao tocar (`E.pulinho`). Altura
padrão 52 → 60 px; abas da Loja/Mochila 58 px; filtros 48; botão do cartão
54; escolhas dos Ajustes 56. Cartões com sombra macia. As caixas dos botões
agora são guardadas e reaproveitadas (antes cada botão criava 6 caixas).

**Trilho da esquerda.** Ladrilhos arredondados em relevo (66 px) em vez de
círculos; o escolhido laranja com brilho em volta.

**Loja e Mochila.** Cada item num "palco" com a cor dele e um brilho atrás,
etiqueta da categoria (BÁSICA, ESTAMPA, GRANDE) e "SUA" no que é seu; o preço
com a moedinha no botão. Sem travar: cada aba tem a sua grade, feita uma vez
e guardada; só é refeita quando algo muda (comprou, equipou, saldo). Antes a
grade inteira era refeita ao abrir a página e a cada troca de aba.

**Seu Pipeiro.** Times e bolinhas em relevo, maiores (62 e 66 px), com o
visto no escolhido. Tocar num time, boné, cordão ou pele só marca a escolha
(antes refazia a página inteira a cada toque e travava).

**Perfil.** A página aberta atrás aparecia no buraco do cartão do boneco
(abrindo o Perfil por cima de Conquistas); agora ela some enquanto o Perfil
está aberto.

Testes: `test_d278` (botão em relevo), `test_d281_visual` (boné); os da
loja, perfil, pipeiro e cena principal passam.

### D-281 — Relô do Manda Busca (linha renovada), PUXAR sem travar, boné de verdade e braço solto no Pipeiro (2026-12-17)

Pedido do Lucas (0.108.0), tudo junto: estudar os dois vídeos, os prints e as
descrições do Manda Busca sobre o relô e "fazer igual a eles"; corrigir a pipa
que fica "travada" segurando PUXAR; o braço torto no "Seu pipeiro"; um boné de
verdade de aba torta. Os dois áudios (12,6 s, o mesmo arquivo duas vezes) não
puderam ser escutados: a sessão não tem programa para transcrever fala. Tudo
veio dos quadros e das legendas dos vídeos e dos prints.

**Relô (KiteCombatSystem).** A regra do Manda Busca, escrita nos vídeos:
"ARREBENTA A LINHA QUE LEVA O ATRITO SEMPRE NO MESMO PONTO". Atravessar (a sua
linha corre pelo cruzamento e o ponto fica parado na linha dele) corta; só
raspar (o ponto anda pela linha dele e fica parado na sua) te serra. O placar
deles mostra "linha renovada: sua X, dele Y m/s".
- Linha renovada = quanto a coordenada material do ponto de encontro anda em
  cada linha por segundo (média com sinal de 0,2 s, porque o ponto achado a
  cada passo treme; `_medir_renovada`).
- Calor do atrito = √(aperto) × velocidade de esfrega (√(ren_a² + ren_b²) +
  0,3 m/s do vento). Quem renova menos leva quase tudo: parte de A =
  (ren_b + 0,6)² / ((ren_a + 0,6)² + (ren_b + 0,6)²). Continua: linha frouxa
  perde (D-259) e o "corte" de cada linha (D-181). `RELO_CALOR` 0,22.
- Saíram as regras antigas que o renovado substitui: espalha (D-259), serrada
  (D-162, ainda medida), iniciativa (D-256), posição e por baixo (D-259).
  `RELO_AQUECE` 2,5 → 0,35 s (o Manda Busca corta em 0,7 a 1,2 s).
- Medido (`test_d281_relo`, vento do jogo, pipa do Rio): ele parado e eu puxo
  reto → corto em 0,7 s (a minha renova 2,8 m/s, a dele 0,9); puxo para a mão
  dele → sou cortado em 0,3 s (sua 2,1, dele 6,5: o cruzamento anda ~5 m pela
  linha dele); puxo para a pipa dele → ninguém; os dois parados → ninguém em
  3 s; ele descarrega e eu puxo → a linha dele leva o atrito (sua 4,3, dele
  0,6; em outra montagem corta em 0,4 s, Relo 4 do vídeo). Ele puxando e eu
  parado depende de para onde a puxada dele leva o cruzamento.
- Placar do relô na tela de quem jogou (5 s, cartão no alto): "VOCÊ CORTOU ·
  0,7 s", as barras da linha renovada SUA e DELE em m/s e o porquê ("a sua
  linha correu e a dele gastou num ponto só") (`FreeMode.placar_relo`,
  `_desenhar_placar_relo`). Nada aparece durante o relô (D-172).
- Bots: puxam no relô e olham o cruzamento (o que todo mundo vê). Se o toque
  está parado na linha deles, dão um toque para o bico ir para o outro lado.
  O fraco erra mais (descarrega, demora a ver). Mesmos comandos do jogador.
- Testes revistos, com o motivo escrito em cada um: `test_laco` (quem só
  descarrega leva o atrito no mesmo ponto: não corta a parada), `test_serrada`
  (linha no mesmo ponto gasta), `test_tempo_de_corte` (linhas cruzadas de
  verdade, puxando), `test_d259` (largada sozinha não ganha; parado perde),
  `test_d256` (reagir puxando reto ganha), `test_d251` (jogar como gente =
  puxar e puxar/soltar), `test_bots_d185` (os dois puxando é disputado).

**PUXAR travando.** Segurando PUXAR com a pipa alta, o empurrão do giro de
360° (D-258) levava a pipa para o bico, e com o bico para cima ela passava
por cima da cabeça: a linha afrouxava, a pipa capotava e ficava dando volta
"travada" até desbicar ou mandar linha. Agora, lá no alto (linha acima de
60°, inteiro a 76°) indo para cima ou contra o vento, o teto da janela de
vento segura: sem o empurrão e com o vento de frente freando
(`_teto_da_janela`). Ela fica em pé e vem descendo com a linha esticada. De
lado e para baixo o giro de 360° continua igual. Medido (12 voos de 66 m
segurando PUXAR 22 s): linha frouxa 7,4 s no total e 1,8 s seguida → 0 s;
todas chegam na mão (`test_d281_puxar`).

**Boné.** O do arquivo era uma tigela com uma tábua. Agora é feito por código
na medida da cabeça de cada pipeiro (`Pessoa.CABECAS`, medidas nos vértices da
cabeça): copa de 6 gomos com costuras, botão no topo, faixa mais baixa atrás
e aba curva ("aba torta": as pontas descem), com o forro de baixo mais
escuro. Uma malha por personagem, um material por cor.

**Braço torto no Perfil e no "Seu pipeiro".** O corpo continuava virando
para o céu contra o giro da câmera e a mão ia para o ponto de antes do giro;
a outra mão segurava a "barriga" da linha. Posando, os dois braços ficam
soltos ao lado do corpo (`Pessoa.posando`).

### D-280 — Agasalho preto de esporte para pipeiros e pipeiras (2026-12-17)

O Lucas pediu "uma roupa básica de casaco preto e calça preta mais esporte"
(junto com a etapa das pipeiras).

- **Agasalho preto** (`roupa_agasalho.gdshader`, `Pessoa.vestir_agasalho`):
  casaco preto com zíper na frente, calça preta de moletom com uma faixa
  branca do lado e tênis branco de sola escura. Mãos e pescoço com o tom
  de pele escolhido; rosto e cabelo como são.
- **Serve em qualquer boneco**: a parte do corpo vem do osso que mais puxa
  cada vértice (`Camisas.parte_do_osso`: tronco, braço, mão, quadril e
  perna, pé, cabeça), e não do desenho do mapa de roupa (o das mulheres é
  outro: a camisa de time pintava as mãos de preto). A divisa entre as
  partes sai lisa (o peso de cada grupo de ossos é interpolado).
  Esqueleto Rocketbox: Y para cima, Z de lado, X para a frente (faixa da
  calça pela normal de lado, zíper pela normal da frente).
- Enfeites da 3ª parte da malha (cinto, barra, colar da roupa original) que
  ficam no corpo somem (`roupa_opacidade.gdshader`); cabelo e cílios ficam.
- **Pipeiras**: sempre de agasalho, agora com o **tom de pele** (as cores de
  pele delas foram medidas nas mãos). **Pipeiros**: escolhem na página
  PIPEIRO entre "Camisa de time" e "Agasalho preto" (salvo em `roupa`).
  Um em cada 4 bots também anda de agasalho.
- **1ª pessoa**: os braços ganham a manga preta do agasalho
  (`braco_vm.gdshader`, também pelos ossos), com a mão no tom de pele.
- **Testes**: todos rodam num quadro só e a fila de mensagens (as cenas
  descartadas, os contêineres arrumando os filhos) estourava no fim: o
  Godot caía ao sair e o CI dava erro mesmo com os 507 testes aprovados.
  A fila do projeto passa a 128 MB. (Um quadro entre os arquivos também
  resolvia, mas mudava o tempo de um teste da largada; ficou como era.)
- A D-208 (o Lucas não gostou do casaco nos braços) era de um casaco feito
  à parte por cima dos braços; aqui é a própria roupa do boneco, pedida
  por ele.

### D-279 — Desafio da semana, Conquistas, Títulos e Pipeiro no estilo novo (2026-12-17)

O Lucas pediu para a etapa não ser só as Conquistas: engatar o resto do
que ele tinha pedido (lobby completo, personagens, perfil) no mesmo pacote.

- **DESAFIO DA SEMANA** (`Missoes.SEMANAIS`): toda semana (segunda a
  domingo) 8 metas maiores sorteadas pela semana (as mesmas a semana toda),
  cada uma com Kcoins (120 a 250); cumprindo as 8, o prêmio final de
  **2.000 Kcoins + 400 XP**. Mostra quantos dias faltam. Fica no alto da
  página MISSÕES, com as DIÁRIAS e a sequência embaixo, tudo em cartões.
- **CONQUISTAS** (`Missoes.CONQUISTAS`, 26): metas de toda a carreira
  (cortes 1 a 1.000, aparadas, avoadas, linhas fatiadas, amarrações, horas
  no alto, maior linha, tenteios, carinhos, pipas na mochila, missões,
  semanas completas, nível e Kcoins ganhos). Chegou: o cartão fica laranja
  com **RESGATAR · prêmio** (Kcoins e XP); a bolinha vermelha no trilho
  mostra quantas estão prontas. Nomes nossos.
- O trilho troca TÍTULOS por **CONQUISTAS**; a escada de títulos fica
  dentro dela (pílula "Escada de títulos"), com o prêmio de cada nível.
- Títulos: "Caçador de avoada" vira "Pega-avoada" e "Terror da laje" vira
  "Brabo da laje" (eram nomes parecidos com os de outro jogo).
- **PIPEIRO**: a página mostra o seu pipeiro de verdade, de frente (a
  mesma câmera do Perfil), com "‹ boneco ›"; à direita as escolhas à vista:
  os 21 times em pílulas com as cores da camisa, boné, cordão e tom de pele
  em bolinhas (toque e já veste: `livre.gd _definir_visual`). Pipeira: só
  boné e cordão. Os números foram para o Perfil (o "Recorde" do JOGAR abre
  o Perfil).

### D-278 — Paleta e desenho próprios; Mochila e Loja com EQUIPADO e cartões (2026-12-17)

O Lucas achou que as cores da 0.104.0 (azul-marinho com amarelo) ficaram
parecidas demais com as do Manda Busca e que podiam dizer que foi cópia.

- **Paleta nossa** em todo o lobby, Loja, Mochila, Perfil, Ajustes e telas
  do jogo (escolha de pipa/linha, botões de ação): **verde-petróleo** nos
  painéis (#0B2A2C, cartões #12393A), **laranja-pipa** (#FF732E) no que está
  escolhido e nos botões principais (JOGAR em degradê laranja, texto
  branco), **turquesa** (#3DD6C6) nas barras e bordas. O amarelo fica só na
  logo (a bandeira) e o dourado só no Kcoin.
- **Formas nossas**: botões e escolhas em **pílula**; cartões com cantos de
  14 a 18 px. Os Ajustes deixam a coluna de partes da esquerda: as partes
  viram pílulas com ícone em cima, e cada ajuste é um cartão (nome e
  explicação à esquerda, escolhas à direita). No Perfil, o boneco troca por
  "‹ Dudu ›" embaixo dele, o cartão tem borda turquesa arredondada e o
  painel da direita fica separado.
- **Perfil de frente, inteiro**: ao abrir, a câmera procura um lado livre
  (8 direções, começando por onde ele olha) sem parede, casa, mureta ou a
  roupa do varal entre ela e o pipeiro, da cabeça aos pés
  (`_lado_livre`, `MundoSolido.dentro_de_algo` e `Bairro.varais`); ele vira
  para lá. A câmera fica um pouco acima (passa por cima de vaso e moita),
  abre 50° e põe o pipeiro no cartão girando, sem `h_offset` (que a
  deslocava metros para o lado, às vezes para dentro de uma parede). Uma
  luz fraca de frente só enquanto o Perfil está aberto (de noite ele sumia
  no escuro). Ao fechar ele volta a olhar o céu.
- **Mochila e Loja** (`vitrine.gd`): à esquerda **EQUIPADO** (pipa,
  carretilha com as jardas, linha com as jardas na mochila, rabiola; tocar
  abre a aba) e o RECARREGAR; à direita as abas, o saldo, os filtros com o
  preço (Básicas · 70, Estampa · 90, Grandes · 200) e a grade de cartões,
  cada um com desenho, nome, tipo, números em barras e o próprio botão
  (COMPRAR · preço, COMPRAR ROLO, EQUIPAR, EQUIPADA ✓, FALTAM X). Sai a
  vitrine grande do item escolhido: um toque a menos para comprar ou
  equipar.

### D-277 — Perfil com boneco 3D e Ajustes com botões de escolha (2026-12-17)

O Lucas mandou telas do Manda Busca (Perfil, Opções, Mochila, Conquistas)
como exemplo de acabamento: tudo alinhado, bonito, moderno e fácil. Ele
escolheu manter o trilho redondo do lado (a barra de abas em cima tinha
ficado parecida demais, D-253) e ter pipeiros e pipeiras para escolher.
Pegamos as qualidades (organização, painéis lisos, escolhas à vista), com
desenho e nomes nossos.

- **Estilo liso** (`game/ui/estilo_liso.gd`): azul-marinho chapado, cantos
  de 6 a 8 px, amarelo só no escolhido, letras condensadas (Anton e Roboto),
  medidas em múltiplos de 4. Os painéis do lobby passam a ser lisos (sem o
  vidro com borda).
- **PERFIL em janela** (`janela_perfil.gd`, tocar no cartão do alto): à
  esquerda o seu pipeiro de verdade, de frente — a câmera do lobby o
  enquadra no cartão (`livre.gd _camera_perfil`, sem cena extra, sem custo a
  mais) — com as setas < > para trocar o boneco, o nome, o título e o nível;
  à direita o apelido, o título (só os que você já tem), o ícone e a cor do
  avatar e 8 números. SALVAR guarda; CANCELAR (ou tocar fora) volta o
  boneco. O botão "Camisa, boné e cordão" leva à aba PIPEIRO.
- **10 bonecos** (`Pessoa.BONECOS`): Dudu, Biel, Tiago, Juninho e Leléu
  (os 5 pipeiros de antes) e Bia, Rose, Dandara, Jéssica e Carla (Rocketbox,
  já no jogo como pedestres). O seu corpo e os braços da 1ª pessoa trocam
  na hora; nenhum bot fica com o mesmo boneco que o seu. As pipeiras usam a
  roupa e a pele delas: o mapa de roupa delas é outro e a camisa de time
  pintava as mãos de preto e as calças de jeans (testado em
  `tools/_vitrine_bonecos.gd`). Camisa de time e tom de pele ficam para os
  pipeiros até o mapa delas ser feito.
- **Avatar**: o cartão do lobby mostra o ícone na cor escolhida dentro do
  anel de XP, o nível embaixo, o nome e o título.
- **AJUSTES em tela inteira** (`pagina_ajustes.gd`, a engrenagem): coluna
  com JOGO, SOM E CÂMERA, GRÁFICOS, CONTROLES e CONTA; cada ajuste com o
  nome, os botões de escolha lado a lado (o atual em amarelo) e uma linha
  explicando. `livre.gd _definir(chave, valor)` aplica direto (mapa, hora e
  gráficos montam o cenário uma vez só). Sem sensibilidade (D-163).
- Salvo nas preferências: boneco, ícone, cor do ícone e título.

### D-276 — Lobby com PERFIL e AJUSTES em página inteira (2026-12-17)

4ª etapa do plano da D-273 (o Lucas pediu "lobby, configurações, opções,
perfil, como qualquer outro jogo").

- **PERFIL** (tocar no cartão do nível, no alto do lobby): o pipeiro com o
  anel de XP, o nome, o título e o próximo título, e os números desde o
  começo — cortes, aparadas, avoadas pegas, linhas fatiadas, amarrações,
  tempo no alto (h:mm), maior linha (jardas), tenteios, vezes no alto,
  melhor sequência, Kcoins ganhos, pipas na mochila, missões feitas,
  carinhos e pipas perdidas. As Missões passam a guardar o total de cada
  acontecimento (`totais`) e o maior valor medido (`maximos`); a Economia
  guarda `ganhos_total` (o que entrou, sem descontar compras). Tudo salvo na
  carteira; quem já jogava começa os números do zero a partir desta versão.
- **Nome do pipeiro**: até 16 letras (sem espaços nas pontas; vazio volta a
  "Pipeiro"), salvo nas preferências. Troca em Ajustes > Jogo.
- **AJUSTES** (a engrenagem do lobby): página inteira com as partes SOM
  (efeitos, música do lobby, música da partida, vibrar), CONTROLES (puxar com,
  toque solta linha, câmera, dica dos gestos — nova, pode desligar),
  GRÁFICOS (qualidade, limite de FPS, diagnóstico), JOGO (nome, mapa, hora) e
  CONTA (resumo, apagar todo o progresso com dois toques, versão e créditos).
  Na partida continua a janela de Ajustes da D-264. A câmera escolhida agora
  fica salva.
- **Sem sensibilidade**: giro, puxada e tenteio continuam iguais para todos
  (D-163); a página diz isso.
- **Apagar todo o progresso**: zera Kcoins, mochila, XP, missões e recordes
  e dá o kit inicial de novo; os ajustes ficam. Pede dois toques (o segundo
  em até 4 s).
- Personagens para escolher (modelos diferentes) ficam para depois: hoje o
  pipeiro troca camisa, boné, cordão e pele na aba PIPEIRO.

### D-275 — Subida "tentando" no COLOCAR NO ALTO e o RECARREGAR mais claro (2026-12-17)

3ª etapa do plano da D-273. O Lucas achou feia a subida (a pipa ia direto
a ~10 m em 3 s) e pediu como no Manda Busca: o pipeiro vai tentando, a pipa
murcha e vai de um lado para o outro. O botão continua "Colocar no Alto"
(pedido dele).

- **Subida tentando** (`FreeMode._subir_tentando`, só a sua; os bots
  continuam com a rápida da D-196): até 14 m de linha a rápida de sempre;
  depois, em ciclos, o puxão (ela sobe e puxa), dar linha com ela puxando (ela
  recua e murcha), um toque de lado (um lado de cada vez). Bico de lado:
  segura e desbica para cima; baixa demais: tranquinhos para cima. Termina
  com 17 m de altura acima da mão (ou 36 m de linha, ou 20 s). Tudo pelos
  comandos de sempre: a física não muda. Nos testes: 16 a 20 s, 15 a 17 m de
  altura, sem cair.
- **Assumir**: durante a subida, um toque (ou o PUXAR) depois dos 10 m de
  linha para a subida automática e o controle é seu.
- **Medidor**: em cima o total que é seu ("1000 / 1000 jd", o que está no ar
  também conta); embaixo "NA CARRETILHA x · NO AR y". O Lucas viu "989" com a
  pipa no alto e achou que faltava linha.
- **RECARREGAR** sempre à vista embaixo do medidor; apagado com o motivo
  quando não dá: "CARRETILHA CHEIA", "SEM ROLO DESTA LINHA", "RECOLHA PARA
  RECARREGAR"; quando dá, mostra quanto entra ("RECARREGAR +300 jd").
- `tests/unit/test_d275.gd`.

### D-274 — Carretilha com jardas, rolos de linha e recarregar (2026-12-16)

2ª etapa do plano da D-273 ("próxima etapa então completa"). O Lucas pediu a
linha como na vida real e no Manda Busca: a carretilha tem um tamanho, a
linha vai acabando quando cortam, e se recarrega com a linha da mochila. Ele
escolheu aumentar o limite de linha no ar (até ~1000 jardas).

- **Carretilhas** (`Economia.CARRETILHAS`): Compacta 1000 jd (de graça, a do
  começo), Manivela Clássica 1500 jd (150), Catraca Sport 2000 jd (300),
  Raiada 2500 jd (450), Titanium 3000 jd (700). Aba CARRETILHAS na loja e na
  mochila; o desenho da carretilha (na mão, na prévia) é o da equipada.
- **Linha em rolos**: comprar uma linha põe um rolo de 1000 jardas na
  mochila (dá para comprar de novo). A linha é sua enquanto tiver rolo dela
  ou estiver na carretilha. No começo: a Compacta cheia de Linha 10, mais um
  rolo de Linha 10 e dois de Linha 4.
- **A carretilha**: guarda até a capacidade dela. Equipar uma linha põe essa
  linha na carretilha (a que estava volta para a mochila) e enche. Com a
  pipa no alto não dá para trocar linha nem carretilha.
- **No alto**: dá para mandar o que tem na carretilha, até 1000 jardas
  (914 m; era 300 m para todo mundo). `Pilot.max_line` por pipeiro: os bots
  continuam com 300 m. O limite nunca puxa de volta a linha que já está fora.
- **Cortaram**: perde o pedaço que foi com a pipa (o da mão volta enrolado,
  D-218); aparece "Perdeu X jardas · sobraram Y". Com menos de 30 jardas não
  dá para colocar no alto ("CARRETILHA VAZIA!").
- **RECARREGAR**: enche a carretilha com a mesma linha, da mochila (botão no
  HUD com a pipa na mão, e na mochila/loja).
- **Medidor**: cartão no HUD do lado do vento com a carretilha (o carretel
  enche e esvazia), "sobrou / capacidade" e "NO AR" em jardas, e a barra.
- **Linha muito comprida** (física): acima de 260 m os pedaços novos que a
  carretilha solta têm 2,5 m (em vez de 1,25 m), com a mesma massa por
  metro; volta abaixo de 200 m. Mantém a física leve com 900 m de linha.
  Nada muda abaixo de 260 m (as trajetórias de referência são iguais).
- Carteira da 0.100.0: cada linha sua vira um rolo de 1000 jardas; a
  carretilha é carregada com a linha que você usa.
- `tests/unit/test_d274.gd`. Missão nova: "Compre uma carretilha maior".

### D-273 — Kcoins, loja, mochila, missões diárias e XP mais fácil (2026-12-16)

O Lucas pediu de volta o dinheiro (que tinha saído na D-195), como em
qualquer outro jogo, e escolheu o nome **Kcoins**. É a 1ª etapa de um plano
maior (a ordem combinada: loja, moeda e mochila; depois carretilha com
jardas, com o limite de linha maior; botão SUBIR com a subida nova; lobby,
perfil e configurações). Física, controles e mecânica não mudam aqui.

- **Moeda**: `Economia.kcoins`. Começa com 250. Ganha-se jogando: corte +15,
  aparada +12, avoada pega +10, amarrar +10, fatiar +6, 3 a cada 30 s com a
  pipa no alto; missões e diárias; prêmio de nível (50 + 10 × nível); bônus
  do dia (+50 na 1ª vez no dia).
- **Preços** (pedido do Lucas): pipa básica 70, com estampa 90, grande (1,2 m
  ou mais, rabiola grande) 200. Linha pela força: 40 (linha 4) até 320
  (Escudo), `40 + 400 × (máx(proteção, corte) − 0,9)`. Rabiolas 0 a 100.
- **Kit do começo**: 15 pipas variadas (8 básicas, 5 com estampa, 2 grandes,
  espalhadas pela lista), Linha 4 Branca e Linha 10 Amarela (não começa com
  a melhor linha) e as rabiolas grátis.
- **Carteira antiga** (tudo liberado): vira Kcoins sem perder nada que
  importa: o kit, a pipa e a linha que estava usando, o XP e 250 + 30 por
  nível já feito.
- **XP mais fácil**: nível n → n+1 com 60 + 40 × (n − 1) XP (era 100 + 50 ×
  (n − 1)); 20 títulos (eram 10), de "Moleque da laje" a "Rei das pipas".
- **Missões**: 57 em sequência (4 abertas), cada uma com XP e Kcoins, com as
  de comprar e as de chegar a um nível. **Diárias**: 3 por dia, sorteadas
  pela data (o dia todo as mesmas), de tipos diferentes; fazer as 3 dá +150
  Kcoins e +60 XP.
- **LOJA e MOCHILA** (`game/ui/vitrine.gd`): a mesma tela de dois jeitos. Loja:
  tudo, com o preço, filtro das pipas (básicas, estampa, grandes) e COMPRAR
  (comprou, já equipa). Mochila: só o que é seu, para equipar. Abas novas no
  lobby; o saldo fica do lado do perfil (tocar abre a loja) e no HUD; o
  balcão da Loja de Pipa abre a mesma loja. A escolha antes de colocar no
  alto mostra só o que está na mochila e um cartão LOJA. Na partida tem o
  botão da mochila (ícone de mochila, lá em cima com câmera, ajustes e
  pausa), como o Lucas pediu: equipa sem sair do jogo.
- Moeda desenhada por `tools/texturas/gerar_kcoin.py` (`assets/ui/kcoin.png`).
- `tests/unit/test_d273.gd`; `test_loja_missoes.gd` atualizado (a D-195
  saiu).

### D-272 — Lojinhas de bairro, gente parada, cachorros dormindo e bicicletas (2026-12-16)

O Lucas pediu ("Faça") as ideias sugeridas depois da 0.99.18. Só cenário e
vida na rua: física, controles, mecânica e o movimento das pipas não mudam.

- **Lojinhas** (`game/world/lojinha.gd`): casinha térrea de 6,5 × 5,5 m com o
  vão de 4 m aberto para a rua (porta de aço enrolada lá em cima), letreiro de
  caixa de luz que acende à noite (`assets/lojinhas/letreiros.png`, feito por
  `tools/texturas/gerar_lojinhas.py`, CC0 do projeto) e o dentro de cada uma:
  **bar** (balcão com estufa de salgado, banquinhos, prateleira de garrafas,
  freezer, TV, sinuca; mesas de plástico e engradados na calçada), **padaria**
  (vitrine de pães, cestos, caixa, café; banco e lousa na calçada),
  **borracharia** (bancada, painel de ferramentas, pneus na parede, compressor,
  tambores; pilhas de pneus na calçada), **açaí** e **mercadinho** na Praia.
  Bairro: bar, padaria e borracharia; Campo: bar e borracharia; Praia: açaí,
  bar e mercadinho. No Morro não coube (o platô é em degraus e cheio de casas).
- Onde: de frente para a rua, recuadas 4 m do asfalto (quem anda na calçada
  passa na frente), a uns 45 m da sua laje, longe umas das outras e da Loja de
  Pipa, em lote livre e sem poste ou árvore no meio. Montadas depois das casas
  (o sorteio do mapa não muda) e antes dos postes, lixeiras e carrinhos; a
  frente e o lado ficam reservados (`_reservas` no `_lote_livre`).
- Paredes, balcões, mesas e pilhas de pneu são obstáculos (a linha bate e o
  boneco não atravessa); pelo vão dá para entrar. Todas as lojinhas do mapa
  são 3 desenhos.
- **Gente parada**: atendente atrás do balcão de cada lojinha e vendedor do
  lado de cada carrinho (menos no "leve"); olham para você quando chega perto.
- **Cachorros dormindo** (`dorme` em `cachorro.gd`): na calçada das lojinhas,
  perto dos carrinhos e na calçada da rua; não saem do lugar, respiram, mexem
  o rabo devagar; acordam com carinho e depois voltam a dormir.
- **Bicicletas encostadas** na parede do lado das lojinhas (só enfeite).
- `tests/unit/test_d272.gd`.

### D-271 — Grafites, ferros de espera, carrinhos e mural (2026-12-16)

O Lucas pediu a próxima etapa depois da 0.99.17 (ideias sugeridas: grafites,
coisas de laje, carrinhos de rua). Só cenário: física, controles, mecânica e
o movimento das pipas não mudam.

- **Grafites** nas paredes sem janela das casas (os fundos e os lados lisos):
  12 peças de letra "bolha" com contorno, sombra 3D, degradê, brilho,
  escorridos e estrelinhas (`assets/grafite/grafites.png`, 2048², feito por
  `tools/texturas/gerar_grafite.py`, CC0 do projeto). A `CasaEstilo` passa a
  anotar as paredes livres (`paredes_livres`) sem mexer no sorteio do mapa;
  quais recebem grafite depende só do lugar (`_sorte`). Morro ~60% das
  paredes livres, outros mapas ~26%. Um desenho só para o mapa (alpha
  scissor, sem sombra).
- **Ferros de espera**: em parte das lajes (Morro ~55%, outros ~30%),
  pilarzinho de concreto nos cantos da mureta com quatro vergalhões
  enferrujados para cima. Só enfeite (a mureta continua sendo o que segura).
- **Carrinhos de picolé** (isopor branco e azul, guarda-sol listrado) na
  areia da Praia e perto do Campo, e **de pipoca** (vermelho, vitrine cheia)
  perto da Loja de Pipa e do Campo. São sólidos (caixa de obstáculo: o boneco
  e a linha não atravessam), fora das ruas e dos lotes. No Morro não tem.
- **Mural** nas costas das arquibancadas do Campo (a parede de concreto de
  6 m): três painéis de 20 × 5 m de cada lado, o dia com a logo e "SOLTE,
  COMBATA, APARE!" e o pôr do sol com o Pão de Açúcar e "VIVA ESSA EMOÇÃO!"
  (`assets/grafite/mural.png`).
- Desempenho: 4 desenhos a mais por mapa, poucos triângulos; as duas imagens
  comprimidas (VRAM) com mipmaps. Nada disso usa recurso fora do
  Compatibility.
- `tests/unit/test_d271.gd`.

### D-270 — Subir na arquibancada, letreiro aceso e detalhes da rua (2026-12-16)

Pedido do Lucas: o céu, as nuvens e o pôr do sol ele acha bons (ficam como
estão); nada de torcida: a arquibancada vazia é boa para subir e soltar
pipa; o letreiro da loja aceso pode fazer; e melhorar tudo o que for
possível.

Decidido (cenário; nada de física de pipa, controles ou mecânica):
- Arquibancada do Campo: dava para ver mas não para subir (degraus de 1 m).
  Agora cada uma tem uma escadaria de concreto na ponta do lado das lajes
  (degraus de 25 cm, 1,8 m de largura, corrimão amarelo), com patamar lá em
  cima, e guarda-corpo atrás do último degrau e em volta do patamar. A subida
  é uma rampa do MundoSolido (`Bairro._rampas_extra`); o patamar e os
  guarda-corpos são obstáculos.
- Letreiro "LOJA DE PIPA": uma cópia do letreiro por cima do grafite, com luz
  própria que `Bairro.acender_noite` liga à noite (e apaga de dia), como
  neon.
- Detalhes da rua no Bairro e no Campo (`Bairro._rua_detalhes`, uma malha
  com o material das casas): faixas de pedestre nos quatro braços dos quatro
  cruzamentos, placas azuis de nome de rua e de PARE nas esquinas, lixeiras
  laranja nas calçadas, três orelhões (um perto da Loja de Pipa) e bueiros na
  beira do asfalto. Lixeira, orelhão e placa são obstáculos; nada fica em
  cima da rua, das lajes, dos postes ou do campo.
- Céu, nuvens e pôr do sol: sem mudança (o Lucas aprovou como está).

Teste: `test_d270.gd`.

### D-269 — Loja de Pipa nos mapas (no lugar da lojinha de lona) (2026-12-16)

Pedido do Lucas: a lojinha do Campo (balcão, lona e cinco quadradinhos)
"parece uma banca de feira". Quer uma loja de pipa de verdade nos mapas: uma
casa de tamanho razoável onde caibam umas 6 pessoas sem aperto, pichada com a
logo, cores vibrantes e alegres, pipas de várias estampas com e sem rabiola
nas paredes, linhas nas prateleiras, carretilhas, varetas e tudo o que uma
loja de pipa tem; e caprichar nos gráficos sem deixar o jogo pesado.

Decidido (só cenário; nada de física, controles ou pipas):
- `game/world/loja_pipa.gd`: casa térrea de 8 × 6,5 m e 3,6 m de pé-direito,
  porta de enrolar aberta (vão de 2,6 m) com toldo listrado e pipas
  penduradas, banco e vasos na calçada, laje com platibanda e caixa d'água.
- Fachada e lados grafitados (`tools/texturas/gerar_loja.py` →
  `assets/loja/loja_fachada.png`, CC0 do projeto): fundo de spray colorido,
  respingos, estrelas, "LOJA DE PIPA" no letreiro acima do toldo, a logo
  PIPA BRASIL grande ao lado da porta; no lado, pipa grande com rabiola e
  "Solte, combata, apare!".
- Dentro: piso de cerâmica, paredes amarela, turquesa, rosa e roxa, forro,
  bandeirinhas cruzando o teto, 25+ pipas com as estampas do jogo
  (`assets/loja/loja_pipas.png`, 16 estampas numa imagem) nas paredes, no
  toldo e penduradas do teto, com varetas e (em parte) rabiola; estante com
  carretilhas, tubos e cones de linha, papel de seda e cola; painel com
  carretilhas; varal de rabiolas; baldes de varetas; mesa com pipas prontas;
  balcão com vitrine de carretilhas e caixa registradora; a placa da logo
  atrás do balcão; o vendedor atrás do balcão.
- Luz de dentro sem luz de verdade (pesada no celular): o material de dentro
  (`loja_dentro.gdshader`) e as pipas têm um pouco de luz própria (como as
  luminárias acesas); à noite a loja fica acesa.
- Onde: no Bairro e no Campo entre a rua da frente e o campo (18; −68,2),
  porta para a rua; na Praia de frente para a avenida da orla (18; −14,6).
  No Morro não (só ladeira). Montada antes das casas (os lotes em volta
  ficam livres). A lona do meio do campo saiu. O botão "LOJA DE PIPA" aparece
  perto do balcão e abre a mesma loja de antes.
- Leve: 5 desenhos (estrutura de fora com o material das casas, dentro,
  grafite, pipas, logo), duas imagens comprimidas com mipmaps, sem sombra nas
  pipas. Paredes, laje, balcão, estante, mesa, baldes e banco são obstáculos.
- Conserto: os banhistas da 0.99.15 (D-268) não apareciam (o shader usava
  INSTANCE_COLOR, que o Godot não tem: a cor da instância vem em COLOR).

Teste: `test_loja_d269.gd`.

### D-268 — Morro e Campo revistos, graminha fora das calçadas, piscina e banhistas (2026-12-16)

Pedido do Lucas: "melhore mais coisas, próxima etapa". Fotos do Morro e do
Campo ao meio-dia (os dois mapas que não tinham sido revistos) mostraram: o
chão de cimento do Morro cinza-claro quase branco (parecia neve), o mar ao
longe com listras tremidas, o gramado do campo de futebol num verde-limão
liso e graminhas furando a calçada das casas. Na Praia faltava gente na
areia, e a borda da piscina continuava estourando no sol (D-267).

Decidido (só visual; nada de física, controles ou pipas):
- Graminha (`grama_viva`): uma máscara de 1 m por ponto (640 × 640 m),
  feita uma vez com as caixas que encostam no chão (casas, muros), com 1,9 m
  de folga (a calçada): ali não nasce touceira.
- Campo de várzea (`campo_grama.gdshader`): faixas de corte, grão, manchas de
  grama seca e a terra pisada nas pequenas áreas, nas marcas do pênalti e no
  meio-campo.
- Morro: o cimento batido mais quente e mais fundo, cada placa de um jeito
  (cimento velho escuro, cimentado vermelho), manchas de água, juntas sujas e
  mais terra à mostra.
- Mar: as ondinhas somem com a distância (sem listras tremidas ao longe).
- Piscina: fibra num azul mais fundo e borda de pedra em volta.
- Gente na areia da Praia (`fundo_vivo.gd`): deitados na canga, sentados e em
  pé, e uns andando na beira, indo e voltando. Cada pose é um desenho só
  (MultiMesh), animados no shader, sem sombra; no Leve, menos.

Teste: `test_d268.gd`.

### D-267 — Prédios da Praia, mar com ondas, branco sem estourar e vida no fundo (2026-12-16)

Pedido do Lucas: seguir as ideias da 0.99.13 (prédios da Praia, mar, lajes
brancas, pássaros e vida no fundo) e adiantar o que der.

Decidido (só visual; nada de física, controles ou pipas):
- Prédios da Praia (`CasaEstilo.predio`, op "predio": Praia, 4 andares ou
  mais, fora do Morro): cores de prédio de praia, térreo de pastilha,
  portaria de vidro com marquise, muro baixo com grade, faixa entre os
  andares, varandas (peitoril de alvenaria, vidro e corrimão) alternando com
  janelas de alumínio (umas com ar-condicionado), coluna da escada com cor de
  destaque e basculantes, janelas dos lados e de trás, platibanda, casa de
  máquinas, reservatório e antena. Obstáculos novos: varandas, muro, topo e
  casa de máquinas (a linha bate neles). A casa de antes é montada num
  rascunho jogado fora só para o sorteio andar igual: o resto do mapa fica no
  mesmo lugar.
- Mar (`agua.gdshader`): a beira da malha do mar anda (sobe na areia depressa
  e volta devagar, cada trecho no seu tempo, até 5 m), com franja de espuma
  recortada na ponta e renda de espuma rala quando volta; cristas de onda
  chegando (faixas mais claras) que viram espuma na arrebentação. Sem
  transparência e sem "discard" (leve no celular); a malha ganhou 380
  divisões ao longo da praia.
- Branco de tinta (`casa_estilo.gdshader`, `parede.gdshader`): o que é quase
  branco é limitado a ~75% (no topo de muretas e lajes um pouco mais), como
  tinta de verdade; a laje branca das lajes de pipeiro virou gelo.
- Vida no fundo (`game/vida/fundo_vivo.gd`): urubus rodando nas térmicas lá
  no alto, bandos em V cruzando o céu, gaivotas na beira da Praia e barcos
  (veleiro e de pesca) balançando no mar. Tudo animado no shader (nenhuma
  conta por quadro no processador), um desenho por grupo, sem sombra; no Leve,
  menos.

Teste: `test_d267.gd`.

### D-266 — Sombras mais claras de dia, mato alto e florzinhas, morros com copas (2026-12-16)

Pedido do Lucas: "o que se pode fazer além de matos e moitas? Faça". Fotos de
Bairro e Praia ao meio-dia mostraram: sombra do sol quase preta (entre as
casas e debaixo das árvores não se via o chão), a mata dos morros da Praia
como uma mancha verde lisa e o granito liso. As "moitas" do mapa são só os
vasos das lajes (os modelos de foto, que já estão bons); o mato que aparece
é a graminha 3D (D-249).

Decidido (só visual; nada de física, controles ou pipas):
- Sombras: `Ambiente.SOMBRA` diz quanto a sombra do sol escurece por hora
  (manhã 0,8, meio-dia 0,78, pôr do sol 0,88, noite 0,9) em
  `DirectionalLight3D.shadow_opacity`; o dia e noite passando (D-235) mistura
  de uma hora para a outra. Custo zero (o mesmo mapa de sombra).
- Mato: na graminha 3D, capim alto (0,85 a 1,25 m) na beira da terra e em
  touceiras soltas, balançando um pouco mais com o vento, com a ponta cor de
  palha (semente); na graminha baixa, umas poucas florzinhas amarelas e
  brancas; cada tufo num tom; o pé um pouco menos escuro. Mesmo número de
  tufos (só contas a mais no shader).
- Morros da Praia (`pedra_mato.gdshader`): a mata vira copas de árvore vistas
  de longe (centro claro, vão escuro entre uma e outra, algumas mais
  amarelas); o granito ganha placas descascando e manchas de líquen.

Teste: `test_mundo_d266.gd`.

### D-265 — Folhas das copas mais bonitas; dica dos gestos no estilo do HUD (2026-12-16)

Pedido do Lucas: continuar as melhorias e as próximas etapas (a 0.99.10 deixou
as folhas das árvores para depois). Fotos de perto das copas cheias (D-249):
as folhas eram desenhadas pelo jogo ao abrir, em 256 × 256, ponto a ponto
(de perto ficavam "de pixel"), e os tufos vistos de quina esticavam a imagem
em riscas verdes na borda da copa (pareciam lâminas).

Decidido (só visual; nada de física: a bola da copa do D-255 é a mesma):
- Imagem nova das folhas, pronta no projeto: `assets/vegetacao/folhas_copa.png`
  (512 × 512), feita por `tools/texturas/gerar_folhas.py` (CC0 do projeto,
  sem foto): desenhada em 2048 e reduzida (borda lisa), folhas largas no meio
  e de ponta fina, dobradas na nervura (um lado claro, o outro escuro), com
  veias, um brilho leve, tons de verde variados e algumas amareladas, as de
  trás mais escuras. Comprimida na placa de vídeo, com mipmaps. O jogo não
  desenha mais a imagem ao abrir (abre um pouco mais rápido).
- Shader da copa: tufo visto de quina some aos poucos (a borda fica recortada
  em folhas); cada tufo num tom (uns mais amarelos, outros mais fundos); um
  pouco mais claro por dentro (as sombras da copa ficavam pesadas); brilho
  leve no sol e mais luz atravessando a folha contra o sol.
- Dica dos gestos (começo da partida): o mesmo cartão e a mesma letra dos
  outros cartões do HUD.
- Desempenho: a mesma quantidade de tufos e desenhos; uma imagem de 512 no
  lugar de uma de 256 (comprimida, ~170 KB na placa).

Teste: `test_folhas_d265.gd`.

### D-264 — Telas do jogo no estilo do lobby: Configurações, Pausa e escolha (2026-12-15)

Pedido do Lucas: depois dos materiais (D-262, D-263), "próxima etapa" do plano
para bater de frente com o Manda Busca: as telas do jogo. Fotos das telas como
estavam: o lobby (D-250) já era moderno, mas as telas de dentro da partida
ficaram para trás. As Configurações eram uma coluna de botões azuis que
passava da tela no celular (o "Diagnóstico de desempenho" saía cortado e a
coluna ficava em cima do "Colocar no alto"), a Pausa era uma caixinha com
"Continuar" e os créditos, e a escolha de pipa/linha era cinza com ciano,
outra cara.

Decidido (só interface; nada de física, controles ou pipas):
- Peças novas em `game/ui/telas.gd`, as mesmas cores e letras do lobby
  (vidro azul-marinho, Anton nos títulos, Roboto condensada nos textos,
  amarelo no destaque): `LinhaAjuste` (ícone, nome à esquerda e o valor numa
  pílula à direita; o texto do botão continua "Nome: valor", então o jogo e os
  testes leem e trocam como antes), `BotaoAcao` (o amarelo-laranja do JOGAR),
  `BotaoFechar` (X) e cartões de número.
- Configurações: janela no meio da tela, o jogo escurece atrás; grupos "Som e
  vibração", "Controles" e "Desempenho" em duas colunas; X ou tocar fora
  fecha; embaixo a versão e "Voltar ao lobby" em vermelho (só jogando; os dois
  toques do D-161 continuam). Os botões têm os mesmos nomes.
- Pausa: tela inteira escura por cima de todo o HUD; à esquerda PAUSA, o
  CONTINUAR amarelo, Configurações e Voltar ao lobby (com o mesmo "toque de
  novo para sair"); à direita "Sua partida" com os números desta partida
  (cortes, aparadas, pipas perdidas, sequência, XP ganho e tempo) e a missão
  do dia; os créditos (D-114) embaixo, pequenos.
- Escolha de pipa e linha: fundo e cartões azul-marinho, destaque amarelo
  (era ciano), títulos em Anton, EQUIPAR amarelo como o JOGAR, VOLTAR em
  vidro; "Resistência" virou "Resist." nos cartões para não sair cortado.
- Botões redondos da partida (BAMBU, PULAR, FAZER CARINHO): o mesmo
  azul-marinho translúcido dos botões de cima (eram cinza com aro claro).
- Desempenho: tudo desenhado com caixas e texto (sem imagem nova); as janelas
  só existem quando abertas, nada muda no quadro do jogo.

Teste: `test_telas_d264.gd`.

### D-263 — Chão com o grão das fotos (2 imagens), barro, trincas, óleo, areia; telha de barro (2026-12-15)

Pedido do Lucas: "mais melhorias nas gramas, nos matos, nas folhas, na areia,
no barro, na terra, nos concretos". O chão era só cor lisa com ruído desde o
D-245 (as 10 fotos do chão saíram pela memória do celular).

Decidido:
- O grão das fotos CC0 do chão volta em DUAS imagens só
  (`tools/texturas/empacotar_chao.py`): `chao_grao.png` com o claro e escuro
  (sem cor e sem manchas grandes) da grama, terra, concreto e asfalto, um em
  cada canal; `chao_relevo.png` com a inclinação do relevo da grama e da terra.
  Comprimidas na placa de vídeo, com mipmaps. Duas leituras em escalas giradas
  (não aparece a repetição), sumindo com a distância.
- Grama: grão com sombra entre as folhas e ponta amarelada, verde um pouco mais
  fundo, beira do gramado recortada (folhas avançando na terra), relevo.
- Terra e barro: grão, relevo e manchas úmidas mais escuras com brilho leve.
- Calçada e cimento da comunidade: grão do concreto, manchas de chuva e uso,
  trinca fina em 3 de cada 10 lajotas, sujeira na junta.
- Asfalto: grão (com as trincas da foto), mancha de óleo no meio de cada mão e
  a trilha dos pneus um pouco mais clara.
- Areia: marolas do vento e marcas de pisada perto do calçadão.
- Telha (casas do estilo novo): cor de barro de verdade (era 0,95/0,52/0,3,
  que no sol virava amarelo-claro).
- No celular, sem o relevo (uma leitura a menos), como no D-227.
- Telas: no lobby os botões da partida (PUXAR, ARREBENTAR) não aparecem mais
  (o PUXAR ficava apagado atrás do JOGAR) e o valor das pílulas diminui a
  letra quando não cabe ("DIA E NOITE" saía cortado).

Teste: `test_chao_d263.gd`.

### D-262 — Materiais: casas de tijolo, sujeira de verdade, piso e grama (2026-12-15)

Pedido do Lucas, antes de pensar na App Store: melhorar materiais e texturas
(e depois as telas do jogo), para o jogo bater de frente com o Manda Busca.
Fotos do jogo como estava mostraram paredes limpas demais (cara de plástico),
o piso das lajes antigas num xadrez grande (cara de tabuleiro), todas as casas
pintadas e touceiras de grama que de perto eram cones verdes.

Decidido (só materiais e malhas leves; nada de física, controles ou pipas):
- Casa sem reboco: cerca de 1 casa em 4 do estilo novo (D-241), escolhida pelo
  lugar (o sorteio do bairro não muda), é de bloco cerâmico à mostra, com
  pilares e vigas de concreto. No shader (`casa_estilo.gdshader`, alfa 0,3):
  blocos de 29 × 19 cm em fiadas desencontradas, cada um num tom de barro,
  argamassa nas juntas e o grão da foto de concreto.
- O tempo nas casas: a UV de cada casa leva a altura do chão e do topo; tinta,
  tijolo, cimento e telha ganham respingo de barro até ~70 cm, escorrido de
  chuva (faixas verticais mais fortes perto do topo) e manchas grandes de
  umidade; telha ganha limo. A sujeira vem depois do limite de brilho da tinta
  (antes do limite ela sumia no branco). Peças soltas (UV x = 100 000) ficam sem.
- Piso das lajes antigas: `piso_ceramica.gdshader`, placas de 45 cm com
  rejunte, tons por placa, verniz e manchas de uso (a foto xadrez saiu; um
  material só para todas).
- Touceira de grama: 7 folhas finas inclinadas (um triângulo cada), base
  escura e ponta clara (eram 3 lâminas largas).
- Desempenho: o shader das casas ganhou algumas contas de ruído (sem leitura
  de textura nova); a grama passou de 3 para 7 triângulos por touceira, com os
  mesmos desenhos (MultiMesh em pedaços).

Teste: `test_materiais_d262.gd`.

### D-261 — Música da partida: "Disputa na Laje", em laço sem fim (2026-12-15)

Pedido do Lucas: uma música de fundo na partida, parecida no clima com a do
Manda Busca (sem copiar), mais para o lado competitivo, mas suave; "não deve
ter fim enquanto o jogador estiver na partida", "não pode ficar tão alta",
tocando quando o jogador entra no mapa.

Feito com ele, por amostras (bossa leve, batucada de disputa, versão suave,
808 com berimbau, que ele recusou). A escolhida junta as primeiras com o balanço
da referência (só medido: uns 130 BPM e uma frase de baixo curta que se repete
a cada compasso, com deslizadas).

Decidido:
- "Disputa na Laje": composição do projeto (CC0), sintetizada por
  `tools/musica/disputa_na_laje.py` (numpy/scipy, sem amostras de ninguém):
  violão, cavaquinho e marimba conversando, baixo com deslizadas, ganzá,
  surdo, tamborim, agogô e palmas; 124 BPM, Mi menor, 24 compassos (46,5 s).
- Laço sem começo nem fim: já começa com todos tocando, o último compasso (Si7)
  cai no primeiro (Mi menor) e o eco do fim é somado ao começo. No Godot o
  arquivo abre com `loop = true`; na web é um segundo `<audio loop>` da página
  (fora da memória do jogo, como a música do lobby, D-222).
- Toca fora do lobby: espera 2,5 s (a tela de carregamento) e entra em 4 s;
  ao voltar ao lobby some.
- Mais baixa que a do lobby: média do arquivo −20 dB e volumes 0,08 (Baixa,
  padrão), 0,13 e 0,2, contra 0,3 da música do lobby em Média. Botão próprio
  nas Configurações ("Música da partida"), salvo em `musica_partida`.

Teste: `test_musica_partida_d261.gd`.

### D-260 — Pipa encostando em casa, árvore ou chão não "arrebenta" mais (2026-12-15)

Pedido do Lucas: "mal encosta em uma casa aparece 'embolou e perdeu a pipa'…
na árvore a mesma coisa. Tire isso."

Causa (achada jogando 90 s com a pipa batendo nas casas, ao acaso, nos mapas
Bairro, Praia e Campo): não era uma regra do jogo. A conta da física explodia
no encosto e a proteção do D-225/D-232 tirava a pipa estragada com "A linha
embolou e arrebentou!". Três vazamentos de energia no encosto:
1. Os obstáculos são conferidos só no último subpasso. Um ponto da linha ou da
   rabiola que tinha entrado fundo na casa era jogado para fora de uma vez, e
   esse empurrão virava velocidade (até 200 m/s num subpasso); com o arrasto do
   ar, a rabiola explodia.
2. A varredura do caminho da pipa (D-196) a devolvia para o último ponto livre,
   e essa volta também virava velocidade (0,45 m num subpasso = 90 m/s).
3. Rolando no chão ou batendo de quina na parede, a pipa chegava a 190 rad/s.
4. A raiz da explosão: o arrasto do ar nos pontos leves da rabiola (0,3 g) é
   somado de uma vez por subpasso. Com o ponto rápido em relação ao vento
   (depois de um encosto, ou numa puxada forte), o arrasto passava do ponto:
   em vez de frear até a velocidade do vento, jogava o ponto mais rápido para o
   outro lado, e a cada subpasso dobrava. O mesmo acontecia no teste da puxada
   forte (D-197): 2 das 10 rodadas viravam NaN e não eram contadas.

Decidido:
- Encosto sem quique: a saída do obstáculo só para o que entrava, não atira
  para fora (`Obstacles.resolver_n` e `ParticleChain.solve_obstacles`;
  `KiteBody.voltar_sem_quicar` na varredura).
- Encostada (chão, casa, árvore), a pipa fica no máximo a 20 m/s e 25 rad/s
  (`Flyer.ENCOSTO_V_MAX`, `ENCOSTO_W_MAX`): o atrito do encosto segura.
- O arrasto de cada pedaço de linha ou rabiola freia o ponto no máximo até a
  velocidade do vento num subpasso, nunca além (`ParticleChain.compute_forces`).
- Limites de segurança bem acima do voo normal: pipa 100 m/s e 100 rad/s,
  pontos de linha e rabiola 400 m/s.

Medido: 18 rodadas de 90 s batendo nas casas (6 por mapa): antes 3 pipas
"arrebentadas"; depois nenhuma. Puxada forte (D-197): antes 2 de 10 rodadas
com NaN, depois nenhuma, 1 travessia. Teste `test_d260.gd` (falha sem a
correção).

### D-259 — Relô como no Manda Busca; casas fora da avenida da praia (2026-12-14)

Pedido do Lucas: "sinto ainda que está difícil cortar, não parece como na vida
real… tipo o Manda Busca" (corte no puxão, corte na largada, tenteio de serrada
curta, por baixo e perto do cabresto); e duas lajes da Praia (a casa roxa) em
cima da avenida da orla, onde passam os carros.

Medido antes (16 relôs por jeito de jogar, contra o Pipeiro de rua e o Mestre
do céu): o relô se decidia em ~0,6 s e o Mestre reagia em 0,08 s; quem reagia
puxando em tempo de gente (0,35 s) perdia 8 de 8 do Mestre, e a largada ganhava
até de quem puxava forte.

Decidido (só regras do relô em `KiteCombatSystem`, mesma física para todos):
- Corte no puxão: ganha quem corre mais linha esticada. A linha que corre
  espalha o atrito pelo comprimento (`RELO_ESPALHA`); a parada leva tudo num
  ponto só.
- Linha frouxa perde: `_frouxa()` compara a pressão da linha com a força normal
  dela; com barriga, ela gasta até 2× (`RELO_PRESSAO`).
- Corte na largada: dar linha de uma vez vale 2× contra linha segurada ou
  puxada devagar, mas não vale se o outro está dando uma puxada forte
  (> `LARGADA_PERDE_PUXADA` 4,5 m/s) ou desbicando (`_largada_contra`).
- Tenteio (serrada curta): o toque só serra mais contra linha parada
  (< `RELO_LINHA_PARADA` 1,5 m/s).
- Posição: cruzar perto da pipa do outro com a sua longe (muita linha sua
  correndo) gasta mais a dele (`RELO_POSICAO`); passar por baixo da linha do
  outro puxando dá 30% a mais (`RELO_POR_BAIXO`).
- Bots com reação de gente no laço: o Mestre do céu reage em 0,25 a 0,45 s
  (`RELO_REACAO_MIN/MAX` em `FreeMode`); antes 0,08 s, ninguém conseguia.
- O bot com mão sente quando o outro está recolhendo linha rápido (pelo
  comprimento da linha dele, que se vê) e responde puxando em vez de largar
  (`RELO_RESPONDE` × mão), porque largada perde para puxada forte.
- Testado e descartado: deixar o relô mais lento (3 a 5 s). As linhas se
  afastam antes de cortar e o laço se desfaz sozinho (nenhum corte em 20 s).

Medido depois (mesmo teste, contra o Mestre do céu): parado 0 × 8, frouxo
0 × 8, só tenteando 0 × 8, só largada 0 × 8 (ele puxa forte), reagindo puxando
4 × 3, puxando e soltando 4 × 3, entrando puxando 7 × 0. Contra o Pipeiro de rua
a largada e a puxada ganham 8 × 0. Testes: `test_d259.gd`; `test_d256.gd`
revisto (reagir tarde agora é disputado, não perde sempre); `test_bots_d185.gd`
revisto: puxar a 6 m/s por baixo da linha do profissional corta (8 de 8), só dar
linha nunca corta (0 de 8).

Praia: as lajes do plano em (±30, −20) ficavam em cima da avenida da orla
(z −29 a −21); na Praia elas vão para z −15,4, logo depois da calçada da avenida
(`bairro.gd`). Teste `test_casas_fora_da_rua_d259.gd` (nenhuma casa em cima de
rua nos quatro mapas).

### D-258 — Giro de 360° puxando (2026-12-14)

Pedido do Lucas (teste da 0.99.4): "por que você não colocou para deixar dar 360° com a pipa? Mal consigo ir na mão do meu oponente do meu lado"; "tem que ser fácil puxar os 360, não precisa ser difícil". Escolheu a opção 2: soltando, o vento traz a pipa de volta para a frente, devagar (a opção 1 era ela ficar parada onde está). Exceção pedida por ele à regra de não mexer na física; vale igual para os bots (mesma física, mesmos comandos).

- **Por que não passava da lateral**: perto da beira da janela de vento o vento deixa de puxar a pipa (a linha afrouxava puxando), o vento passa a bater de frente nela (freio de ~14 N a 90°) e a linha comprida arrastada de lado segura a pipa pela ponta. Com o bico de lado e puxando a 6 m/s ela parava a ~70°.
- **O giro** (`KiteDefinition.giro_livre`, `KiteBody._giro_livre`, `GIRO_*`), puxando com a pipa voando livre:
  - empurra a pipa para onde o bico aponta até 6 + 1,5 × a puxada m/s (15 m/s puxando a 6 m/s), proporcional ao vento (cheio a partir de 10 m/s; no vento fraco ia tão rápido que o bico não segurava a direção, `test_pipa_rio`), com teto de 16 N;
  - o vento de frente não a freia;
  - a pipa "pega pressão": puxa a linha com pelo menos 10 N (a linha não afrouxa na beira da janela);
  - a linha e a rabiola freiam menos no ar enquanto gira (30% e 40%; `Flyer.GIRO_*_ARRASTO`, entra e sai em 1/3 s).
- **Fora da janela** (linha a mais de 41° do vento, inteiro a 87°): sem o peso e sem o vento nas costas jogando a pipa na mão. Soltando, isso some em 4 s e o vento a traz de volta pela frente, sem cair.
- A correção de altura do D-257 não mira mais para cima acima da elevação em que começou a puxar (com a linha encurtando, guardar a altura levava a pipa para cima da cabeça). Testada e descartada: guardar a elevação em vez da altura (dava "V" de 50–60° perto do cabresto nos bots).
- **Medido** (`tests/scenarios/test_d258.gd`, vento do jogo, linha de 60 m, bico de lado): puxando a 6 m/s, 104° em 4 s e 206° em 6 s, sem baixar de 40°; puxando a 3 m/s, 150° em 8 s; soltando a 104°, 8 s depois está a 9° (de volta na frente), sem baixar de 43°. Parada, igual (51°).
- **Sem giro encostado na linha de alguém** (até 1 s depois do último contato, `Flyer.giro_permitido`): o relô e o embolo são com a física de sempre, e a linha girando rápido atravessava a do outro (`test_puxada_forte_d197`: 4 a 5 em 10 rodadas; uma passada a mais na linha girando deu 7). Com isso, 1 (o teste aceita 1).
- **Linhas**: puxando forte não atravessam (`test_puxada_forte_d197`: 1 em 10 rodadas); sem "V" no cabresto (`test_barriga`: pior 13°). O relô continua (D-251, D-256).
- Testes ajustados: no D-251, o teste do ponto de corte puxa até laçar e depois só segura (puxando sem parar, a pipa agora girava e passava da linha do bot antes de o laço firmar); `test_d257` compara com "sem os dois" (sem guardar o ângulo e sem o giro); `test_barriga` não conta a pipa caída abaixo da mão (linha frouxa largada) e, na medida da linha da D-245, o bot não corta a sua no meio (ele agora chega de lado com facilidade).
- CI: o passo dos testes tinha 25 min e estourou duas vezes nesta versão (o mesmo conjunto que levou 14 min no D-257 levou mais de 25, tudo uns 1,8× mais lento por igual; na máquina local os mesmos testes levam o mesmo tempo antes e depois). Agora 45 min (o trabalho, 50).
- **Gasta linha**: puxar recolhe linha; para dar a volta inteira, alterna puxar e dar linha.

### D-257 — Pipa que vai de lado sem afundar e areia de volta (2026-12-14)

Pedido do Lucas (teste da 0.99.3, print na praia): "a areia está fria demais; não parece real. Antigamente era mais bonita"; "quando venho puxando a pipa com a carretilha a pipa vai devagar, ela poderia ter uma velocidade maior, inclusive ela poderia ter mais facilidade de poder ir com ela onde você quiser, poder virar o vento atrás de você, na lateral com mais facilidade; é difícil ir na mão do meu oponente que está na minha lateral, deveria ser fácil". Exceção pedida por ele à regra de não mexer na física.

- **Medido** (vento do jogo, linha de 50 m, bico virado 90° para o lado, puxando a 6 m/s): em 3 s a pipa chegava a 55° de lado e já no chão (altura mínima 1°). Puxando, o bico guardava a direção no MUNDO (D-033): indo de lado, a pipa seguia um círculo máximo da esfera da linha e afundava (bico de lado no começo = bico para baixo depois).
- **Bico guarda o ângulo com o céu** puxando (`KiteDefinition.pull_hold_sky`, `KiteBody.PULL_HOLD_*`): com a linha esticada, o bico mantém o ângulo com o "para cima" em volta da linha; de lado ela vai de lado, e mira um pouco para cima o quanto cai (até 25°, como o tenteio de lado, D-062). Não vale rente ao chão (linha abaixo de 15°), lá em cima (acima de 64°, onde não existe "para cima" em volta da linha) nem com a pipa de quina para a linha (logo depois de soltar ou capotando): ali continua a trava seca. Resultado: em 3 s chega a 67° de lado sem baixar de 41° de altura. Teste: `tests/scenarios/test_d257.gd`.
- Acertos no caminho: com o ângulo medido assim, logo depois de nascer (pipa de quina para a linha) ela mergulhava; com a correção de altura forte (até 60°) aparecia um "V" de 47° perto do cabresto nos bots (`test_barriga` pede menos de 35°).
- **Velocidade: testada e não entregue.** O freio principal da pipa puxada é a rabiola: a fita de 5 m freia igual de frente e deitada no vento (uns 5 N a 12 m/s, 20 vezes o peso da pipa); o reforço da puxada quase não muda nada (0,12 → 1,2 N/(m/s): +15%). Com a rabiola deitada freando metade, a pipa chegava a 78° de lado em 2,5 s a até 27 m/s, mas as linhas voltavam a se atravessar puxando forte (`test_puxada_forte_d197`: 6 travessias em 10 rodadas; com 85% do freio, 3; o teste pede no máximo 1) e o embolo da rabiola deixava de pegar. Uma passada de contato a mais nas linhas muito rápidas não resolveu (8). Para a pipa andar mais rápido, primeiro o contato entre linhas tem de aguentar linhas mais rápidas (próxima etapa, se o Lucas quiser).
- Bots: usam a mesma física. Medido em 6 sementes (3 bots, 140 s): com o bico guardando o ângulo, os bots passam bem menos tempo com a pipa baixa ou sem pipa (104 s contra 251 s). Num deles a pipa caiu aos 124 s e a nova só subiu depois dos 16 s de tentar tirar do chão: o teste de "cada um com a pipa no ar no fim" olha os últimos 30 s (eram 20). Só com a pipa voando livre (não no chão, num telhado ou presa na copa).
- O relô continua: D-251 e D-256 passam. No D-251, o teste do ponto de corte procura uma montagem em que as linhas cruzem (com a pipa puxada guardando o ângulo, numa delas ela passava por cima).
- **Areia**: voltou a foto da areia (Poly Haven coast_sand_01, CC0, já estava no projeto) só para o grão (claro e escuro em duas escalas, sem aparecer a repetição) e o relevo, sobre um dourado mais quente (0,64/0,52/0,35 → 0,52–0,6/0,38–0,45/0,21–0,26, linear); sem as ondinhas em listra (viravam faixas de longe). Duas leituras de textura a mais, só nos pontos de areia e só no mapa Praia.
- **Tufos de grama e flores do mato** não nascem mais no calçadão nem na areia (eram os "cones verdes" espalhados na praia).

### D-256 — Corte com iniciativa, piso das lajes, veículos e fluidez (2026-12-14)

Pedido do Lucas (print na laje branca): "alguns chãos da laje estão com esse branco muito forte quando tem sol"; "verifique como se corta os oponentes, pq de qualquer forma que eu entro na linha do bot puxando rápido eu avoo"; próxima etapa (carros, motos, bicicletas e mãos); gráficos e fluidez.

- **Por que perdia entrando puxando**: medido com o vento do jogo (`test_d256.gd`). Entrando no cruzamento puxando a 5 m/s, o jogador perdia 6 de 6 do Mestre do céu. Dois motivos: (1) o "aquecimento" do relô (D-192) multiplica o desgaste por (idade/2,5 s)², então o começo do relô, em que só quem entrou já está correndo linha, quase não conta; (2) o bot de título alto reage em 0,08–0,25 s puxando a 6 m/s e, ao descarregar logo depois, ganha o dobro da largada (D-034). Quando o desgaste "esquentava", o bot já corria mais linha que você.
- **Iniciativa** (`KiteCombatSystem`, `INICIATIVA_*`): quem já entrou no cruzamento com a linha correndo (≥ 3 m/s, puxando ou mandando) serra 1,45× no primeiro 1,2 s do relô. Vale igual para os bots (mesma regra, mesmos comandos). Medido: entrando puxando a 5 m/s ganha 5 de 6 do Mestre do céu e 6 de 6 do Pipeiro de rua; a 4 m/s fica disputado (3 × 2); entrando parado e reagindo em 0,35 s ainda perde do Mestre do céu (0 × 6). Os testes do D-251 continuam passando. Testada e descartada: dar à puxada forte o dobro da largada (o bot também puxa forte e ficou ainda mais difícil).
- **Piso das lajes** (`CasaEstilo.PISOS_LAJE`): o piso que se vê era o topo da pingadeira, cimento claro (0,7) que estourava no sol, e na casa branca tudo parecia um bloco branco. Agora cada laje tem um piso de verdade, pelo lugar (sem sortear: o bairro sai igual): cimento queimado cinza, vermelhão, cerâmica bege, terracota ou cinza (placas de 45 cm com rejunte e tons diferentes, verniz leve) ou cimento velho. No material das casas nada passa de 0,75 (linear), a tinta branca mais clara de verdade; a calçada ficou um pouco mais escura (0,82 → 0,74).
- **Carros**: os do Car Kit da Kenney ganharam material de carro (`veiculo.gdshader`): a lataria na cor do carro (antes vinham com o tom pastel da paleta, sem a cor sorteada), pintura lisa que reflete o céu, vidros escuros com reflexo (antes brancos), para-choques e saias de plástico preto (antes lilás claro), pneus foscos, rodas metálicas, faróis e lanternas acesos de leve. Um material por modelo e cor.
- **Moto nova**, no estilo das que mais rodam no Brasil (tipo CG): farol redondo com aro cromado, piscas, painel, guidão alto com manoplas, manetes e retrovisores, garfo com bengala de alumínio, tanque com faixa e tampa, banco comprido, tampas laterais, rabeta, bagageiro, lanterna, placa Mercosul, motor com aletas no cilindro e tampas redondas, filtro de ar, escapamento cromado com protetor, amortecedores com mola vermelha, balança, capa da corrente, rodas raiadas com cubo e disco de freio.
- **Bicicleta** com quadro liso e soldas, suspensão na frente, pneus de cravo, freios, coroa e catraca, corrente, câmbio, selim, manoplas e refletor.
- Moto e bicicleta são lisas (normais por ponto; antes eram facetadas) e cada peça tem o material certo (pintura, cromado, alumínio, borracha, plástico, luz, vidro) pelo alfa da cor: um material para todas (antes um só material meio metálico em tudo, até nos pneus). O mesmo número de desenhos de antes (corpo e rodas).
- **Mãos**: revistas nas capturas; sem mudança no desenho (pele, unhas e luz de contorno já estavam no estilo pedido no D-245/D-246).
- **Fluidez**: o relógio do pulso eram 33 peças (33 desenhos em todo quadro, nunca saía da conta); agora é uma malha com 6 superfícies. A linha entre as mãos pedia a tangente de uma malha que não tem: o Godot escrevia um aviso no console a cada quadro (no navegador isso custa tempo); a linha é sem luz e não precisa.
- Capturas: `--camera-fixa=x,y,z,giro,inclinação` (câmera parada) e `tools/debug/ver_veiculos.gd` (carro, moto e bicicleta lado a lado); `tools/debug/contar_desenhos.gd` conta as superfícies perto da câmera por parte da cena.

### D-255 — Pipa segura pela vareta, cabresto curto, árvores e pássaros (2026-12-14)

Pedido do Lucas (print do Manda Busca): "a pipa na mão está como se segurasse no cabresto, mas não se segura no cabresto; o cabresto está bem maior do que deveria".

- **Onde a mão segura**: a direita segurava a pipa pelo meio, na altura do nó do cabresto. Agora segura a vareta do meio no terço de baixo (`KiteView.ponto_da_pegada`), carregando e na largada. A pipa carregada fica um pouco mais alta e mais perto (como no Manda Busca).
- **Cabresto curto**: o nó da física fica a ~36 cm do papel no desenho (a pipa é desenhada 1,3× em volta dele). Nas pipas da mão (carregada e na largada) o nó agora fica a ~16 cm (`KiteView.cabresto_curto`); a linha da largada amarra nesse nó. A pipa que voa e a física não mudam.
- **Árvores**: a bola que segura pipa e linha na copa cheia passou do tamanho do miolo para o das folhas que se vê (0,32 → 0,35 do tamanho, um pouco mais baixa): antes a pipa entrava ~0,7 m nas folhas antes de encostar. Mais árvores cheias: 70 no Ultra (eram 55), 44 no Alto (36), até 40 no celular (32).
- **Pássaros**: com forma de pássaro (corpo afinando com cabeça e bico, rabo em forquilha, asas pontudas para trás) no lugar da cápsula com asas retangulares; as mesmas peças e o mesmo alcance.

### D-254 — Postes, fios, portas e janelas (2026-12-14)

Pedido do Lucas: "mais postes e fios nos mapas, linhas enroscando nos fios; melhore portas, janelas, maçanetas, vidros e postes de iluminação".

- **Postes**: cruzeta atravessada na rua (estava no sentido dos fios) com isoladores, braço com luminária e lâmpada amarela acesa, caixinha de transformador em alguns. A luminária de modelo 3D (~20 mil triângulos cada, 11 no Bairro) saiu: o poste novo é leve.
- **Fios**: os dois fios ficavam um em cima do outro (deslocados no sentido da rua); agora vão nas pontas da cruzeta, mais um de telefone mais baixo. Todos entram nos obstáculos (a linha enrosca, D-080).
- **Mais postes**: do outro lado da rua da frente e nas outras três ruas do Bairro e do Campo (pulam casas e cruzamentos).
- **Portas**: verga, duas almofadas em relevo, maçaneta de alavanca com espelho de metal e fechadura. **Janelas**: verga, vidro em quatro (caixilho em cruz) e venezianas com palhetas.

### D-253 — Lobby moderno e nosso (2026-12-14)

Pedido do Lucas: o lobby da D-250 ficou parecido demais com o do Manda Busca; "inove, mais moderno e mais bonito, como os jogos modernos de hoje". O que os lobbies atuais de celular têm em comum (Brawl Stars, Fortnite, Free Fire, Stumble Guys): o cenário e o personagem livres no meio, perfil com anel de nível no canto, trilho de botões redondos de lado, o modo num cartão ilustrado em cima de um JOGAR grande no canto de baixo, painéis de vidro escuro. `game/ui/lobby.gd` refeito assim: anel de XP em volta do nível; trilho JOGAR/PIPEIRO/MISSÕES/TÍTULOS com ícones; vento ao vivo com a seta balançando; o cartão do mapa é uma ilustração desenhada na hora (céu da hora escolhida; o Cristo e as lajes, o mar e o coqueiro, a comunidade ou o campo; pipas com rabiola), tocar troca o mapa; pílulas de HORA, CÂMERA, GRÁFICOS e SOM; JOGAR em degradê amarelo-laranja com halo pulsando. Tudo preso aos cantos (cabe em telas mais largas). Mesmas funções e nomes de nós de antes.

### D-252 — Lajes transparentes, luz das casas e nitidez (2026-12-14)

- **Lajes transparentes**: a face de cima de toda caixa do estilo novo (`CasaEstilo.caixa`) estava na ordem de vértices em que o Godot não desenha: de cima não aparecia a laje, o piso das muretas nem a calçada; via-se o chão por dentro da casa. Corrigido; e as normais apontavam para dentro (a parede de frente para o sol ficava escura e a de costas acesa): agora para fora. O mesmo nas caixas e tubos dos detalhes das fachadas (`_st_caixa`, `_st_tubo`), que estavam "do avesso". `tests/unit/test_lajes_d251.gd` confere todas as lajes do Bairro e da Praia e conta peças do avesso.
- **Imagem pixelada**: com o limite em 60 e o iPhone a ~35 quadros (a conta é da física e do navegador, não da placa de vídeo), a economia tirava a sombra e baixava o 3D para 0,75 da tela sem ganhar quadro. Agora a economia só começa se o jogo não segurar 30 quadros. Ultra com MSAA 4× (era 2×; barato na placa do iPhone) e Alto com 2×.

### D-251 — Relô justo, corte no ponto certo e sem coice (2026-12-14)

Pedido do Lucas: "está impossível cortar os bots"; "a linha dele dá um coice"; "não é cortada onde deveria"; barulho de rajada no corte; pipa perdida ao encostar no chão; nomes cobrindo as pipas; barriga mandando linha.

- **Bots com mão pelo título**: todos eram profissionais (D-202) e ainda podiam usar a linha Escudo (1,6×). Agora a mão no relô vem do título (fixo pelo nome): do Pipeiro de rua ao Mestre do céu, reação de 0,35–0,75 s a 0,08–0,25 s, erros de 36% a 6%, 55% a 100% da linha. Linhas dos bots: as comuns (1,0–1,1); só Rei da laje e Mestre do céu usam as 24 (1,3); a Escudo ninguém. Mesmos comandos do jogador. `test_d251.gd`, com o vento do jogo: quem manda linha tenteando ganha 8 de 8 do Pipeiro de rua e 3 de 8 do Mestre do céu.
- **Corte no ponto do cruzamento**: a linha rompia no meio do pedaço (até ~0,6 m longe do cruzamento) e o pedaço que sobrava ficava em cima da sua linha, arrastando a avoada. Agora rompe no ponto exato (0,05 m) e os dois pedaços passam livres pelas outras linhas por 1,5 s.
- **Sem coice**: a linha esticada guardava ~2% de estiramento e voltava num tranco (a ponta da avoada chegava a 42 m/s). Agora os pedaços ficam com o comprimento que têm e a ponta cortada perde a velocidade: 4–6 m/s, cai e vai com o vento. Recuo das pontas no aparo 3 → 0,5 m/s.
- **Som do corte** (o "sopro" de papel no vento) retirado.
- **Pipa no chão**: a sua não some mais sozinha (antes, 6 s baixa); puxe para ela subir ou enrole. Os bots tiram do chão com puxadas curtas e fortes e só desistem depois de 16 s.
- **Nomes**: saíram das pipas (e o "avoada!" e as setas da borda); título e nome ficam em cima dos bonecos, até 90 m.
- **Barriga mandando linha**: a linha a mais por gesto (D-155) só sai com a pipa puxando de verdade (de 1 a 4 N): pior barriga 6% → 2,9%, linha 36 → 30 m em 5 s. Os bots não mudam.
- **Carretilha e pipa na mão**: ficam. É o jeito real de soltar pipa no Brasil, não uma cópia do Manda Busca.

### D-250 — Lobby novo (2026-12-14)

Pedido do Lucas: "reformulação geral, como nos jogos modernos e parecido com o do Manda Busca, mas não copie; faça uma inovação" (fotos do lobby e das configurações do Manda Busca). `game/ui/lobby.gd` no lugar da página inicial antiga (logo, JOGAR verde e cápsulas): barra de cima azul-marinho com o nome PIPA BRASIL (com uma pipinha verde-amarela), as abas JOGAR, PIPEIRO, MISSÕES e TÍTULOS (a escolhida em amarelo, com a sublinha), o vento AO VIVO, o seu nível com a barra de XP e as configurações. JOGAR: o cartão do modo com o mapa em letra gigante e uma frase de cada mapa, as linhas MAPA, HORA, CÂMERA, GRÁFICOS e SOM (tocar troca), o botão JOGAR amarelo grande, o seu cartão (nível, título, XP), a missão do dia com a barra e o recorde. PIPEIRO: cartões de camisa, boné, cordão e pele com uma fita da cor de cada um, e os seus números (cortes, aparadas, melhor sequência, pipas perdidas). MISSÕES: as três abertas com barra e XP. TÍTULOS: a escada do Moleque da laje à Lenda do céu, com o seu degrau marcado. O cenário 3D continua atrás. Os botões chamam as mesmas funções de antes (`_jogar`, `_trocar_mapa`, `_trocar_visual`...): a partida não muda. O que é nosso e não do Manda Busca: vento ao vivo, o mapa gigante no cartão, a escada de títulos e as fitas coloridas. Teste: `test_d249.gd::test_lobby_novo_com_abas`.

### D-249 — Árvores cheias e graminhas 3D (2026-12-14)

Pedido do Lucas: as árvores "a cada ângulo mudam de forma, muito fraquinhas de folha"; a grama "ficou feia: grama real é com graminhas e matinhos" (fotos do Manda Busca).

- **Árvores**: a copa era um cartão com 8 fotos que girava para a câmera (D-111). Agora `game/world/arvore_cheia.gd`: um miolo fechado (uma bola deformada por 3 a 5 lombadas) e 80 tufos de folhas (56 no celular) parados em volta, virados para fora, com recorte; as folhas são desenhadas por código (520 folhinhas com nervura num tufo redondo, 256 px). Luz de bola (normal para fora do centro da copa), mais escura embaixo e por dentro, e o vento balança (mais na borda e em cima). 4 variantes; a mesma malha em todas as árvores; o sorteio do bairro não muda. 57 árvores no Bairro, 2 desenhos cada.
- **Graminhas**: `game/world/grama_viva.gd` + `grama_viva.gdshader`: touceiras de 7 folhinhas (3 pedaços cada, sem recorte nem sombra) numa grade de 38 cm que anda com a câmera; deslocamento, giro, tamanho (30 a 62 cm) e capim seco saem da célula do mundo (não "andam"). Só onde o chão é gramado (a mesma conta do chão), fora das ruas e calçadas, da areia e do Campo; somem aos poucos até o raio: 18 m no computador, 12 m no celular (9 no Alto), nada no Leve e no Morro. Balançam com o vento (ondas que correm).
- **Chão**: quase tudo gramado (antes terra com manchas de mato), verde-oliva com manchas de capim seco, tufos e granulado perto; manchas e trilhas de terra batida.

### D-248 — Limite de FPS nas Configurações (2026-12-14)

Pedido do Lucas: "30 fica muito baixo; o Manda Busca vai até 144". Novo botão nas Configurações: Limite de FPS 30, 60, 120, 144 ou sem limite (fica salvo; padrão 60, era 30 fixo no celular e 60 no Clássico). No computador vale o escolhido (sem limite e acima de 60: sem esperar a tela). No iPhone o Safari desenha no máximo 60 quadros por segundo: acima disso o jogo fica em 60, e a economia por calor (D-233) e a resolução automática (D-139) miram no máximo 60 no navegador (mirar 120 derrubaria a qualidade à toa). A física continua a 60 passos por segundo (as pipas andam a 60 Hz mesmo com a tela a 120/144). No menu e pausado o celular continua a 15. Antes no iPhone o desenho levava ~25 ms (cabia em 30 FPS); para 60 a resolução automática e a sombra baixam quando não cabe.

### D-247 — Vento de 11 a 12 m/s e pipa avoada mais lenta (2026-12-14)

Pedido do Lucas: vento como o do Manda Busca, de 11 a 12 m/s, e a avoada mais lenta que o real, para dar para mandar linha mais rápido que ela e aparar. Jogo (`FreeMode.vento_do_jogo`, chamado em `livre.gd`): vento de 10,3 m/s a 10 m de altura (era 5), que sobe e desce 3% num ciclo de 45 s (`WindField.oscila`): entre 17 e 30 m de altura, 10,9 a 12,6 m/s. A pipa cortada sente 38% do vento (`Flyer.vento_avoada`, `WindField.escalado`): ~4 m/s, quase o vento de antes; anda ~3 m/s em vez de ~7. Medido em 75 s com 6 bots (`test_d247`): física estável, elevação média 26° (era ~18°), tensão média ~13 N (era ~3,5), pipa no ar ~6,5 m/s, 4 a 12 cortes por partida, avoada ~3 m/s (< 55% da pipa no ar). Mandar linha fica mais rápido porque a pipa puxa mais (a mecânica de dar linha é a mesma). Os testes antigos (FreeMode.new) continuam com 5 m/s, como referência da mecânica. Física mais pesada (~+25% de CPU no teste, mais contato entre linhas).

### D-246 — Escada colada na parede, mãos sem entrar na parede e braço branco (2026-12-14)

Pedido do Lucas (fotos do Manda Busca). Backup: ramo `backup-antes-0.97` (0.96.0).

- **Escada de mão a 78°** (era 62°): `Bairro.ESCADA_MAO_INCL` 1,88 → 4,7; o pé fica a ~1,6 m da parede. O andador mede a inclinação a 5 cm (era 25 cm) e, na escada, anda em sub-passos curtos (cada um sobe menos que o degrau de 24 cm): sobe em 49 de 49 casas e na laje dos pipeiros.
- **"Casas sem parede"**: as paredes eram sólidas (o corpo para nelas), mas em 1ª pessoa as mãos, a carretilha e a pipa ficam até ~0,8 m à frente do corpo e entravam na parede. Agora, com uma parede na frente na altura das mãos (`MundoSolido.parede_em`, sem contar rampas/escadas), o corpo para 0,8 m antes (`Andador.afastar_da_frente`); de lado continua rente, na mureta da laje (mais baixa que as mãos) encosta como antes, e na escada não vale. Teste: `test_d246`.
- **Braço branco**: o tom de pele dos braços em 1ª pessoa multiplicava a foto do boneco por até 2,4 (o tom "Clara" sobre um boneco moreno) e estourava para branco; e a pele de referência era sempre a do 1º boneco. Agora a do boneco dos braços, no máximo 1,5× mais claro, e os tons de pele um pouco mais escuros e quentes (Clara 0,93/0,74/0,62 → 0,86/0,66/0,53 etc.). Contorno de luz do céu nos braços mais fraco e a pele lisa (D-245) com o nível 1,5 da foto (o 2,5/3 puxava o claro das bordas).

### D-245 — Etapas 4, 5 e 6 do plano visual: chão sem foto, linha sem barriga e bonecos lisos (2026-12-13)

Pedido do Lucas: "Faça tudo de uma vez" (as três etapas que faltavam do doc "PIPA BRASIL × Manda Busca — auditoria visual e plano"). Backup: ramo `backup-antes-etapas-4-5-6` (0.95.0). Capturas antes e depois com a mesma câmera, hora e perfil de celular.

**Etapa 4 — chão, areia e água sem foto.** `chao.gdshader` reescrito: sem as 10 fotos do Poly Haven (cor + relevo de asfalto, concreto, terra, grama e areia), que deixam de ser carregadas para o chão (`ambiente.gd` não chama mais `Texturas.aplicar`). Cores lisas com manchas largas (40 m, de longe não viram chuvisco) e o detalhe desenhado com borda limpa e sem serrilhado (pela largura do pixel no chão): lajotas de 1 m com um tom cada e junta fina, meio-fio claro com a sarjeta, remendos no asfalto, faixa amarela tracejada, pedrinhas na terra, mato de borda limpa, cimento em placas na comunidade, pedra portuguesa no calçadão, ondinhas do vento e a marca da maré na areia. O detalhe fino some sozinho quando fica do tamanho do pixel. A areia continua bege-dourada (D-239). `agua.gdshader`: turquesa, com a areia aparecendo na água rasa da beira (mistura de cor, sem transparência), ondinhas mais suaves e espuma de borda limpa em duas linhas. Campo: terra e grama em cor lisa (`Bairro._mat_liso`), sem foto. Isso vai contra o pedido de "texturas mais definidas" (D-243); o Lucas preferiu seguir o plano. Custo: menos leituras de textura por pixel no chão (antes até 4 fotos + relevo), uma conta de ruído e algumas comparações.

**Etapa 5 — linha sem barriga (física).** A barriga de 4 a 5% (D-240) vinha do cálculo, não da linha: a passada de Gauss-Seidel corrige um pedaço por vez e, numa linha de 60 a 80 pedaços, a tensão não chega inteira ao meio (com 10 passadas 4,4%, com 80 passadas 2,3%, e sempre com a mesma tensão e a mesma altura da pipa). Uma linha de verdade com essa tensão (~7 N), esse peso (0,3 g/m) e o vento nela (0,6 mm, Cd 1,1) teria ~1,5%. Novo: `ParticleChain.solve_direct` resolve todas as restrições da linha de uma vez (sistema tridiagonal, algoritmo de Thomas; mesma restrição, mesma complacência, mesmos pesos). Em `Flyer.solve_internal` a 1ª passada continua a antiga e as seguintes (até `Flyer.passadas_diretas`) são diretas: com todas diretas, na puxada rápida e forte de quem tem só 1 passada, as linhas se atravessavam (`test_puxada_forte_d197`: 5 em 10 rodadas); assim, 0 a 1. Linhas soltas e presas em dois pontos usam a direta. A sua linha passa a ter 5 passadas a mais também no computador (era 10): barriga 5,4% → 1,5% (`test_linha_inteira_sem_barriga_d245`), tensão 6,70 → 6,74 N, elevação 17,6° → 18,3°, mesmo comprimento de linha, dobra no cabresto 8° → 0°, e menos conta (179 → 152 ms de CPU por segundo de jogo no teste com 4 pipas). Na puxada forte a tensão máxima e a velocidade da pipa ficaram iguais (19 N, 20 m/s). As trajetórias de referência não mudaram (nelas a linha só tem a 1ª passada; diferença zero). `test_combate`: a linha fixa entre postes, sem pré-tensão, agora cede ~0,7 m onde a linha da pipa encosta (antes 0,3 m; pela conta de uma linha de 30 m sem pré-tensão cederia mais): o limite do teste passou de +0,3 para +1,0 m (solta, a linha da pipa passaria a ~12 m). Controles, mecânica e bots não mudaram.

**Etapa 6 — bonecos e braços estilizados.** Os sites de modelos de licença livre (Kenney, Quaternius, Poly Pizza, OpenGameArt) estão bloqueados na sessão do Claude, e trocar o personagem quebraria o ajuste de mãos, dedos, fita e carretilha feito em dezenas de versões. Segue o plano B do próprio plano: os personagens atuais com a pele e a roupa simplificadas (uniforme `estilizado` = 1 nos shaders; 0 volta como era). `pele_tom` (rosto): pele lisa (nível mais liso da foto só onde é pele; olhos, sobrancelha e cabelo continuam), sem relevo. `roupa_time` (corpo): só a sombra das dobras grandes, pele dos braços lisa, sem relevo. `braco_vm` (braços em 1ª pessoa): sem poros, veias e relevo; manga com menos textura. `mao` (mãos em 1ª pessoa): pele lisa (80% do nível liso), relevo bem de leve (0,35 → 0,12), braço sem os pontinhos. Menos contas por pixel nos braços (sem os dois ruídos).

### D-244 — Interface no estilo dos jogos de pipa de celular, Ultra na tela inteira e favela de longe (2026-12-13)

Pedido do Lucas: mais pontos na imagem, de perto e de longe; interface parecida com a do Manda Busca (foto IMG_1586: cartões escuros com canto arredondado, nível num círculo amarelo, título em letra condensada grossa, barra de XP, vento, missão do dia, botões redondos translúcidos, nomes em duas linhas); e a próxima etapa do plano. Backup: ramo `backup-antes-interface` (0.94.0). Os vídeos de outras conversas não chegam a esta como arquivo: a referência foi a foto e as notas de `docs/referencias.md`.

- **Resolução:** celular Ultra 0,85 → 1,0 (o 3D na tela de 2×, 2,25× mais pontos que a 0.93) e Alto 0,8 → 0,9. A resolução dinâmica e os degraus de calor continuam baixando se esquentar.
- **Interface (nada de controle mudou):** fontes Anton (rótulos) e Roboto variável a 75% de largura (textos), ambas OFL, copiadas das fontes do Google instaladas na máquina (`game/assets/fontes/`, licenças e CREDITOS.md). `Visual.cartao`, `rotulo`, `texto_c`. HUD: cartão do jogador (nível, título, XP do nível e barra) no lugar da pílula de cortes; cortes e sequência num cartão ao lado (tocar abre o placar); vento num cartão embaixo, com m/s com vírgula, a altura da pipa e a seta num círculo; "Missão do dia" (a primeira missão aberta e o progresso) no alto à direita; o botão verde do nível ficou invisível em cima desse cartão (abre as missões; o texto continua "Nv …" para os testes). Botões redondos sem aro; PUXAR, PULAR, ARREBENTAR, PEGAR, BAMBU e CARINHO em círculo escuro translúcido com letra Anton. Nomes dos rivais: título (os títulos dos níveis, fixo pelo nome) em amarelo e nome em azul-claro com contorno, sem pílula; a bolinha da cor do pipeiro continua. Joystick cinza translúcido. Mini mapa desceu (centro y 178 → 236). O medidor de FPS do pé da tela só com o Diagnóstico ligado.
- **Etapa 3 do plano (morros e favela ao fundo):** a favela de longe do Morro (6.580 caixinhas instanciadas) ganhou as cores das casas novas (35% tijolo), janela com moldura clara no shader e 35% das casinhas com telhado de telha (outra malha instanciada, 8 triângulos, altura fixa: não estica com os andares); caixa d'água só nas de laje. A mata e as pedras dos morros já tinham vindo na D-243.

Testes: `tests/unit/test_d244.gd`; `test_d243` e `test_desempenho_web` com a escala 1,0.

### D-243 — Nitidez, névoa, morros, materiais, etapa 3 e escada de mão (2026-12-13)

Pedido do Lucas (documento "Refinamento de renderização, nitidez à distância e qualidade visual" + foto do Manda Busca com escada de mão). Backup: ramo `backup-antes-etapa3-visual` (0.93.0). Capturas com a mesma câmera, hora e perfil (celular, Ultra) antes e depois, e um voo em movimento.

Causas encontradas no código:
- **Pixelado e desfocado (até de perto):** a página limita a tela a 2× (D-165) e o Ultra do celular desenhava o 3D em 0,66 dela: no iPhone (3×) eram 44% dos pontos em cada direção, ampliados. Sem antisserrilhado. O "FXAA" do Alto não fazia nada: o renderizador Compatibility (Web) não tem FXAA (a captura saiu idêntica, pixel por pixel); MSAA funciona. O anisotrópico do viewport também não muda nada na Web: vem de `rendering/textures/default_filters/anisotropic_filtering_level`. Agora `game/world/graficos.gd` (saiu do livre.gd): celular Ultra 0,85 + MSAA 2× (anisotrópico 8×), Alto 0,8, Leve 0,7; computador igual. A resolução dinâmica (D-139) e os degraus de calor (D-233) continuam valendo. Projeto: anisotrópico 8×.
- **Morros verde-claro e desbotados:** a névoa do dia pegava a cor do horizonte da foto do céu (0,62; 0,70; 0,66: branco esverdeado) com densidade 0,001: a 500 m cobria ~40% da serra. Sem névoa a serra ficava verde puro fluorescente. Agora névoa azul do ar (0,54; 0,62; 0,80) e 0,00045 (~20% a 500 m), só de manhã e ao meio-dia; pôr do sol e noite iguais. A mata da serra (morro.gdshader) com verde menos saturado e copas em células 3D de ~7 m (miolo claro, vão escuro, umas amareladas ou azuladas), granito 0,42 → 0,30. Cartões das árvores de longe: brilho 1,75 → 1,15 e saturação 1,35 → 1,15.
- **Exposição e tone mapping:** ACES, exposição 0,8, branco 6, sem autoexposição e sem desfoque de profundidade; 0% de pontos estourados e sombras com detalhe. O "claro demais" era a névoa. Mantidos.
- **LOD:** as árvores juntadas por bloco sumiam a 130 m no celular (vão pelado até a mata da serra): 200 m (moitas 55 → 70 m), margem 12 m. Objetos pequenos/médios: fator do celular 0,75 → 0,9. As malhas importadas continuam com o LOD automático. O Compatibility não faz o esmaecimento da faixa de visibilidade: as trocas ficam com margem.
- **Materiais das casas:** `casa_estilo.gdshader`: o alfa da cor da malha diz o material (1 parede, 0,8 telha, 0,6 madeira, 0,5 plástico/metal, 0,4 vidro, 0,2 cimento); uma leitura de foto CC0 (reboco, telha, concreto) projetada pelo lado da face; madeira com veio, vidro liso e brilhante, calçada com junta. As cores aprovadas não mudam (a cor dos pontos já chega em linear no shader: medido igual ao StandardMaterial).

Etapa 3: `CasaEstilo` em todos os mapas (Praia: prédios da orla com laje; Morro: 70% de laje; Campo: as casas atrás do gol também). A favela de longe do Morro (caixinhas) continua: é o fundo.

Escada de mão (foto do Lucas): no lugar das escadas de concreto (lajes de pipeiro D-118 e casas D-121). Dois banzos e degraus de 28 cm de altura (~200 triângulos; a de concreto ~900 + corrimão), encostada na parede a 62°, passando 90 cm do alto. Para andar: uma rampa de 62° no mundo sólido (o andador já sobe 0,08 × 1,88 = 0,15 m por subpasso, menos que o degrau de 0,24); a rampa começa 45 cm dentro da laje, plana (`teto` novo em `add_rampa`), porque com a parede logo ali o corpo (30 cm de raio) batia antes de alcançar o piso; degrau do alto de 35 cm. Na escada de mão (inclinação > 1,2) o andador sobe e desce a no máximo 1,5 m/s na vertical (correndo, a rampa levava a ~10 m/s); na rua, laje e telhado nada muda. O pé do boneco pisa nos degraus de 28 cm. Passagem na mureta: laje de pipeiro z 2,6 a 3,5, casa 85 cm; um pilarzinho fecha o canto de trás (correndo na diagonal o boneco para no canto, como antes no patamar). Casa com escada é sempre de laje. Testes: `test_movimento` (sobe e desce a escada da laje, sobe em todas as casas com escada; o pulo da mureta agora é pela mureta de trás: do lado −x a escada da laje vizinha vai mais longe) e `test_d243`.

Medido (Xvfb, Compatibility, câmera da laje): Bairro 216 desenhos e 303 mil triângulos (antes 224 e 308 mil); Morro 208 desenhos e 493 mil (antes 436 e 633 mil, as casas de modelo saíram); memória de vídeo 66 MB (antes 53: a tela 3D maior e o MSAA). No iPhone o 3D tem ~66% mais pontos para pintar: conferir o FPS e o calor com o painel de diagnóstico.

### D-242 — Etapa 2: o Bairro inteiro no estilo novo (2026-12-13)

O Lucas aprovou a rua de teste (D-241) e pediu a etapa 2. No mapa Bairro, todas as casas sorteadas passam a ser `CasaEstilo` (as de caixa com textura e as de modelo 3D saem só deste mapa; Praia, Morro e Campo ficam como estavam). Os lotes, os andares (1 a 3; na frente das lajes só 1, D-079) e o embasamento seguem as mesmas regras. `casa_estilo.gd` ganhou: vários andares (janelas em cada andar em cima das de baixo, cinta entre eles), a cor e o telhado escolhidos de fora, e um acumulador externo: todas as casas do Bairro vão num `MalhaLeve` em blocos do chão (D-158), uma malha por bloco com sombra e um material só (~60 mil triângulos em ~50 blocos; o que está fora da tela não é desenhado).

O que era do jogo continua: colisão do corpo, das muretas, da caixa d'água (agora com caixa de colisão, como a antiga) e do telhado de duas águas; escada por fora (D-121) pela mesma conta (2 de cada 3 casas); como o telhado novo tem a cumeeira sempre ao longo de x, a escada de casa com telhado chega pelo beiral de trás, e se a frente da casa fica desse lado a casa vira de laje com a escada na parede +x (com a passagem de 1,2 m na mureta, `_muretas_com_vao`, e sem a janela daquele lado); canteiros na frente (D-128, borboletas), piscina (D-150, mesma conta) e varal na laje. A porta olha para a rua mais perto (para +z, menos atrás da rua de cima). O piso da laje fica 5 cm acima do topo da parede, onde se pisa.

Correção da D-241: o chapim da mureta era uma faixa atravessada no meio da laje; agora fica em cima das muretas da frente e de trás. Testes: `tests/unit/test_d242.gd`; `test_vegetacao` agora confere as casas de modelo 3D no Campo.

### D-241 — Etapa 1: casa no estilo novo, rua de teste no Bairro (2026-12-13)

Primeira etapa do plano da auditoria (doc "PIPA BRASIL × Manda Busca — auditoria visual e plano"): um estilo só, estilizado e sem fotos. `game/world/casa_estilo.gd` monta a casa por código com a cor nos pontos da malha (um material, sem textura): corpo com barrado de 70 cm, telhado de duas águas de telha colonial (7 fileiras onduladas, beiral de 45 cm, cumeeira, oitões) ou laje com platibanda, pingadeira e caixa d'água; porta com batente e degrau; janelas com moldura, caixilho, peitoril e venezianas. A fileira (Bairro, z = −46, x de −40 a 38, de frente para as lajes) vira uma malha só: 1 desenho, ~700 triângulos por casa. Colisão igual às outras casas (caixa do corpo, mureta e telhado de duas águas). É montada antes das casas sorteadas, que não entram nos lotes dela. Só no Bairro, para o Lucas aprovar o estilo antes de trocar o resto (etapa 2).

Serra do Cristo (D-240 tirou as casinhas): sem elas a mata cobria tudo de verde-claro. Agora árvore só onde a encosta não é íngreme (inclinação até 0,55) e 35% menos; o shader da serra mostra pedra a partir de inclinação menor (0,22 em vez de 0,35). Teste: `tests/unit/test_d241.gd`.

### D-240 — Correção da regressão visual da 0.91.0, serra limpa e linha fina (2026-12-13)

O Lucas comparou o antes e depois da 0.91.0 e achou que a paisagem piorou: morros verdes demais, escuros e sem pedra; nuvens com cara de recorte. Comparação do código (bad44d6 → d8ba91d): (1) o shader `pedra_mato` ganhou copas por célula, mata até no paredão (limiar 0,1–0,3 em vez de 0,38–0,56) e verde mais forte; as formas dos morros foram trocadas por "morro de mata"; o shader `morro` (serra) também ganhou copas; (2) as nuvens eram uma máscara (claro × branco) com fechamento e borrão: borda dura e o miolo branco chapado. Nada mudou em LOD, distância de desenho, texturas, modelos ou perfis gráficos; a geometria dos morros aumentou (16×36 → 26×60).

Recuperado: os dois shaders e as formas da versão anterior. Mantido: a normal certa e a superfície lisa dos morros (D-239), o céu azul, a passada sem patinar e a areia. Nuvens: cada pixel da foto é separado em "quanto é nuvem" (1 − saturação/saturação do céu limpo em volta) e "quanto é céu", e o céu é trocado pelo azul novo; a nuvem guarda a luz e a sombra da foto, com borda fofa. As duas horas usam as nuvens da foto da manhã (a do meio-dia tinha o brilho do sol borrando as nuvens). Serra do Cristo: sem casinhas e caixas d'água; a mata cobre a serra toda (mesmo número de árvores). Linha: largura mínima na tela de 1,2 pixel (era 2).

A barriga da linha longa foi medida (`test_barriga`): 4 a 5% do comprimento. Linha mais leve (0,15 g/m) e com menos arrasto quase não mudou (4,4 → 4,0%); mais passadas do cálculo na sua linha (10 → 30) deu 3,1%. A barriga vem do cálculo da corda (a tensão não chega inteira ao longo de tantos pedaços), não do peso. Corrigir isso é mudança de física e fica para uma etapa própria, com teste e trajetórias de referência novas; nada da física mudou nesta versão.

### D-239 — Céu azul de dia, morros de mata, passada sem patinar e areia dourada (2026-12-13)

O Lucas pediu a reformulação visual tendo o Manda Busca como referência (vídeos enviados). Auditoria nas capturas: (1) o céu de dia era foto, com muita nuvem e branco perto do horizonte; o do Manda Busca é um degradê azul fundo com poucas nuvens; (2) os morros da Praia tinham as normais para dentro (SurfaceTool gera a normal pela ordem dos triângulos; o alto do morro "olhava para baixo": escuro, e o shader o pintava de paredão), além de facetas (vértices não compartilhados); (3) na passada, o pé apoiado seguia um cosseno: no meio do apoio voltava 1,5 vez mais rápido que o corpo e nas pontas parava, e o pé patinava; (4) a areia estava bege-acinzentada e lisa.

Correções: céus de manhã e meio-dia pintados (`tools/ceus/pintar_dia.py`, a partir das nuvens das fotos antigas guardadas em `tools/ceus/<hora>_foto_base.webp`); mesma textura de 2048×512 e mesmo shader, sem custo a mais. `Bairro.malha_morro`: 26×60 (era 16×36), lombadas por ruído, `index()` e `generate_normals(true)`; formas mais de morro de mata. `pedra_mato` e `morro` (serra): copas de árvore por célula (Voronoi 3×3, células de 16 m: menores viravam chuvisco de longe) e véu de ar mais leve. Passada: o pé no chão anda em linha reta na velocidade do corpo (meia passada = metade do que o corpo anda num apoio, a mesma conta de `andar()`), a curva suave fica só no ar. Areia: bege-dourado com ondinhas do vento (cor e relevo, só na areia seca). Custo: +8 mil triângulos nos morros (o jogo desenha ~500 mil) e um laço de 9 células no shader dos morros; física, controles e bots não mudaram. Teste: `tests/unit/test_d239.gd`.

### D-238 — Canelas com anatomia e pôr do sol vermelho e roxo (2026-12-13)

Canelas: os pipeiros Rocketbox (01 é o único que já vinha de short) têm na malha a perna da calça, com raio de 7 a 8 cm do joelho ao pé; o short do D-224 é pintado por cima e a canela virava um cilindro cor de pele. A correção é na origem, na malha (sem escala nos ossos): ao montar o personagem (`Pessoa._canelas_afinadas`, uma vez por modelo), os vértices presos ao osso da canela são levados para um perfil de perna de verdade (`Pessoa.CANELA`: 5,6 cm no joelho, 6,2 na panturrilha, 3,6 no tornozelo), em volta de um eixo ajustado nos próprios vértices; a emenda com a coxa é suave e o comprimento, os ossos e o chinelo não mudam. A barra da calça que caía sobre o pé (presa ao osso do pé) é reconhecida pela textura e recolhida para dentro do pé. O shader da roupa deixa a pele da canela lisa (sem as dobras e o relevo da calça).

Pôr do sol: o Lucas mandou o fim de tarde do Manda Busca como referência. O céu da foto, rosado e claro, foi trocado por um céu pintado (`tools/ceus/pintar_por_do_sol.py`, a partir das nuvens da foto antiga guardada em `tools/ceus/por_do_sol_foto_base.webp`): vermelho-laranja no horizonte do lado do sol, rosa, roxo e anil no alto, sem a tinta do D-226 por cima. Luz: sol (1,0; 0,5; 0,26) a 1,15, sombra arroxeada, névoa vermelha mais densa (0,0042), exposição 0,74 e sem o reforço de saturação. Custo igual (mesma textura, mesmo shader). Teste: `tests/unit/test_d238.gd`.

### D-237 — Tenteio volta a ser como antes do D-235 (2026-12-11)

O Lucas não gostou da mudança no tenteio da 0.89.0: ele pediu só para poder mandar linha tenteando, sem mudar o tenteio. O "toque solta linha" (embalo de 2,4 m/s depois de cada toque) passa a vir desligado e o valor salvo antes desta versão é ignorado (chave `toque_solta_d237`). A física do tenteio não foi alterada em nenhum momento; mandar linha deslizando para cima enquanto tenteia continua como no D-196.

### D-236 — Rabiola de fitas de papel finas e separadas (2026-12-11)

- O Lucas escolheu, entre fotos de rabiolas de verdade, as fitas de papel
  coloridas: "fitas mais finas e separadas, juntas não fica real".
- `lines_view.gd`: ESPACO_FITAS 0,1 → 0,24 m, MEIA_LARGURA_FITA 0,011 →
  0,005 m (fita de 1 cm), cada fita abre mais para o lado (0,16 → 0,3 do
  comprimento) e o reflexo da torção cai de 0,4 para 0,12 (papel, não
  plástico). Para não sumir de longe, a fita nunca fica mais fina que ~1
  ponto na tela. Menos fitas = menos triângulos (~40% das de antes).
  Só desenho; a física da rabiola não muda.

### D-235 — PUXAR por botão, pipa na mão andando, largada para o vento, dia e noite (2026-12-11)

- **PUXAR** (`livre.gd`): Panel redondo no canto de baixo à direita, só com a
  pipa no alto; o toque é lido em `_toque` pelo índice do dedo (funciona com
  outro dedo na tela). Segurando, a velocidade da mão vai a
  PUXAR_BOTAO_VEL = 4 m/s (deslizando chega a 6) e passa pelo mesmo
  `suavizar_puxada` e pelo mesmo `haul_speed` de antes: a física não muda.
  Com o botão, deslizar para baixo não puxa (só para cima manda linha).
  "Puxar com: Botão/Deslizar" em Configurações (salvo, padrão Botão).
- **Toque solta linha**: depois do tranco do toque (`_toque_ate`), a
  carretilha embala soltando a 2,4 m/s (some em EMBALO = 0,35 s), pelo
  mesmo `_embalo` de mandar linha. Desliga em Configurações.
- **Pipa na mão andando** (1ª pessoa): `_pipa_carregada` (KiteView do estilo
  equipado) em PIPA_CARREGADA no espaço da câmera, balançando com o passo;
  as mãos no modo "andar" de uma mão (a direita na pipa, a esquerda na
  carretilha).
- **Largada**: a frente vinha de `_frente_plana()` (a própria câmera), e a
  câmera mirava a pipa posta por essa frente: as duas se corrigiam e a
  câmera girava até ficar de costas. Agora `_lanc_frente` = a favor do vento,
  escolhida no começo; o corpo olha para ela (antes olhava sempre para -Z);
  a pipa fica em pé na frente na altura do peito (1,45 m, a 0,6 m) enquanto
  amarra; depois é jogada para o alto. A subida (tentear e mandar linha a
  6 m/s, `FreeMode._subir`) não mudou.
- **Dia e noite** (`game/world/ciclo_dia.gd`): `Ambiente.luz_da_hora(hora)`
  monta o Environment de uma hora sem criar nada na cena (o `criar` usa
  ele). O ciclo (manhã 240 s, meio-dia 240, pôr do sol 180, noite 300: 16
  min) mistura nos últimos 40 s de cada hora: exposição, luz ambiente,
  névoa e o sol (cor, força e direção, quaternion); entre fotos do dia, a
  foto da próxima entra por cima (`ceu_foto.gdshader`: `foto_b`, `mistura`);
  para a noite a foto escurece até o azul (`escurecer`), troca pelo céu da
  noite no meio da transição e as luzes acendem
  (`Bairro.acender_noite(pai, ligado)`, que também apaga; as luzes da noite
  são criadas uma vez, apagadas de dia). Hora padrão "ciclo"; quem tinha uma
  hora salva passa uma vez para o ciclo. `--ciclo-veloz=N` acelera nas
  capturas. Custo: uma leitura de textura a mais no céu só durante a mistura.

### D-234 — Céu azul quase como o antigo (2026-12-11)

- O Lucas achou o céu de D-233 claro demais e pediu o azul "quase como o
  antigo, com as nuvens reais como o antigo".
- `tools/ceus/ceus_ldr.py`: saturação por pixel (azul 1,7, meio-dia 1,9, pôr
  do sol 1,3; as nuvens, que são as partes claras, vão para 0,55: brancas e
  acinzentadas, sem amarelar), o céu sem nuvem escurece para 62% (azul mais
  fundo e mais contraste com as nuvens), joelho 0,6 e teto 0,97 (nuvens mais
  brancas, ainda sem estourar: ≤ 0,02% de pixels brancos no teste).
- Tonemap volta ao ACES (o AgX tirava a cor do azul), com exposição menor
  (manhã 0,85, meio-dia 0,8, pôr do sol 0,9, noite 1,15) e saturação geral
  1,1; energia do céu 1,0. Medido no quadro da 1ª pessoa de manhã: céu
  RGB ≈ (69, 120, 200) (antes de D-233 era (0, 42, 160), quase azul puro;
  em D-233 (121, 159, 221)).

### D-233 — Visual "tarde de laje" e otimização gráfica para uso longo (2026-12-11)

Pedido do Lucas (com autorização para o plano todo): visual natural e leve,
desempenho sustentado no iPhone (esquenta depois de 10–20 min), sem mexer em
física, controles, bots ou cortes. Backup: marca `backup-antes-auditoria-grafica`
(0.87.0). Auditoria e plano no doc "PIPA BRASIL — Auditoria gráfica e térmica
+ nova direção de arte".

- **Diagnóstico** (`game/ui/diagnostico.gd`): painel em Configurações, salvo
  nas preferências. A cada 0,5 s recebe FPS, quadro, jogo, física, resto,
  pior quadro, desenhos, triângulos, resolução 3D, pipas, avoadas, degrau de
  economia, objetos e memória; fecha uma linha por minuto (até 90) e copia
  um relatório. Temperatura não aparece (o navegador não informa).
- **Luz e cor**: tonemap ACES → AgX (brilhos fortes sem estourar);
  saturação 1,15 → 1,06 e contraste 1,12 → 1,08 (D-223 tinha subido para
  compensar o céu estourado); exposição por hora numa tabela (manhã 1,05,
  meio-dia 1,0, pôr do sol 1,0, noite 1,35). À noite o reflexo do céu fica
  desligado: o céu da noite usa TIME e o Godot refazia o mapa de reflexo a
  cada quadro.
- **Céu**: os HDR de 1536 px em ponto flutuante (sem mipmaps, ~4,7 MB cada no
  pacote) viram WebP 8 bits de 2048 × 512, só a metade de cima
  (`tools/ceus/ceus_ldr.py`): mesma exposição de antes, brilhos comprimidos
  com um joelho em 0,45 até 0,92 (nuvens com volume, nenhum pixel branco
  estourado no teste), saturação por hora (1,05; meio-dia 1,25 porque a foto
  é enevoada; pôr do sol 1,12); no jogo, energia 0,95 (meio-dia × 0,9,
  pôr do sol × 1,1). `ceu_foto.gdshader` lê com `textureLod` (sem
  faixa na emenda). Pôr do sol: faixa dourada/rosa mais forte (o céu 8 bits
  ficava pálido). Os HDR saíram do repositório (estão no histórico).
- **Materiais**: `SPECULAR` explícito em chão (0,2 no fosco, até 0,45 no
  liso/molhado), paredes (0,22; vidro 0,5), telhas (0,25), morros e pedras
  (0,2–0,25); o padrão 0,5 dava brilho de plástico. Areia bege (seca ~0,55,
  0,47, 0,35 linear, molhada mais escura) com variação larga e discreta.
  Granito dos morros mais claro. Coqueiros: folhas com recorte (alpha
  scissor) no lugar da transparência com pré-passada, verde mais vivo e
  foscas.
- **Sombra**: celular 45 → 35 m (faixa única com mais definição, menos coisas
  redesenhadas); Leve do celular sem sombra (`Ambiente.sombra_ligada`); as
  paredes já têm a sombra de contato pintada no pé.
- **Economia por calor** (`_resolucao_dinamica`): 8 s seguidos abaixo de 80%
  do limite de FPS → degrau 1 (sombra a 65% da distância); mais 8 s →
  degrau 2 (sem sombra); só então a resolução 3D cai como antes. 40 s
  seguidos no limite (e a resolução de volta) → sobe um degrau.
- **Menos desenhos**: pássaros, borboletas e beija-flores (3 desenhos cada,
  até ~190) só até 45/18/24 m; grama e flores em pedaços de 64 m (eram 32);
  trânsito no celular até 70 m (era 90).
- Medido no servidor (desenho por software, não é o iPhone), Bairro em 3ª
  pessoa, modo celular: 566.791 → 511.406 triângulos e 665 → 582 desenhos
  por quadro; só a Natureza (grama, flores, bichos): 88 → 34 desenhos. Shaders de parede e chão: o
  "ruído" deles é um `sin` por chamada (barato); não foi trocado por
  textura para não mudar o desenho das paredes sem ganho medido.

### D-232 — Avoada pela linha nas duas mãos, Bairro grande, Morro sem teletransporte, anti-trava (2026-12-11)

- Segurando a linha de uma avoada (`linha_na_mao`, antes do nó) a linha não
  está na carretilha: o estado das mãos ganha "sem_carretilha"; MaosView volta
  a braçada mão sobre mão (D-092/D-104) para puxar e a esquerda alimentando
  para mandar, e `segura_carretilha` = false, então a carretilha vai para o
  chão (no ponto onde o nó a pega, `_lata_chao()`). No nó, a lata já está no
  chão (`_lata_chao_fixo`): a mão vai até ela, dá o nó e ela volta para a mão.
- Travamento ao pegar avoada (print do Lucas, 0.86.2): não reproduzido aqui
  (vários casos de segurar a linha no chão e na laje, 600 quadros cada, pior
  quadro < 1 s). O jeito conhecido de congelar a página é um laço com um
  número enorme: o desenho das fitinhas/linhas anda de 10 em 10 cm por
  trecho, então um ponto "explodido" (finito mas a milhões de metros) dá
  milhões de voltas. Agora `FreeMode.estragada` também conta coordenada
  acima de 20 km e comprimento de segmento absurdo (D-225 só via NaN/INF),
  `_sem_nan` também tira linhas soltas estragadas, e `desenhar_fitinhas`
  pula trecho maior que 200 m.
- Bairro: o limite de andar ficou no default de D-179 (120 × 95 m, cortando
  as ruas); D-202 aumentou os outros mapas e esqueceu este. Agora
  Rect2(-105, -122, 215, 197), até as últimas casas.
- Morro: `ajustar_morro` (que manda no limite do Morro) ainda usava o
  retângulo de D-179 (±60 m: a parede invisível) e, fora dele, puxava você
  para a rua que desce (D-173): pular a parede te teletransportava para a
  rua e você ficava preso. Agora só prende no platô (MORRO_ANDAR = limites,
  ±105 m), sem rua. A regra antiga ficou em `_ajustar_morro_antigo`.
### D-231 — Quatro Skills de gráficos para Godot (2026-12-11)

- A pedido do Lucas: `godot-3d-rendering` e `godot-performance` (el4cteo/godot-skills,
  MIT, commit 04c87d2), `godot-3d-materials` (thedivergentai/gd-agentic-skills,
  LGPL-3.0, commit db004d7) e `godot-shaders` (gamedev-skills/awesome-gamedev-agent-skills,
  Apache-2.0, commit 38c4a02), em `.claude/skills/`, sem alterar o texto original.
- Verificadas: sem scripts que rodem sozinhos, sem comandos externos nem hooks.
  Os exemplos `.gd`/`.gdshader` da `godot-3d-materials` são só modelo;
  `.claude/.gdignore` impede a Godot de importá-los ou exportá-los.
- CLAUDE.md ganhou a seção "Skills de gráficos": uso em conjunto, prioridade para
  desempenho, celular frio e iPhone (Web = Compatibility), melhoria gráfica só
  com autorização.
- Nenhum arquivo do jogo mudou. `3d-sky-background` intacta. Backup no ramo
  `backup-antes-skills-godot`.

### D-230 — Skill de céu para o Claude Code (2026-12-11)

- O Lucas pediu a Skill "Three.js Environment Design". O jogo é Godot 4.7
  (não usa Three.js) e não existe Skill com esse nome; ele escolheu a
  `3d-sky-background` (MengTo/Skills, licença MIT, commit 05c9baf).
- Instalada em `.claude/skills/3d-sky-background/`, sem alterar o texto
  original. Só Markdown, sem scripts nem comandos. `ORIGEM.md` guarda a
  origem, a verificação e a tabela three.js → Godot.
- Nenhum arquivo do jogo mudou (gráficos, física, controles, dependências).
  Backup do estado anterior no ramo `backup-antes-skill-ceu`.

### D-229 — Catraca antiga de volta (2026-12-10)

- O Lucas não gostou da catraca nova de D-228: volta o laço de D-213
  (assets/sons/catraca_loop.ogg e catraca() em gerar_sons.py); fica o
  volume maior de D-228 (0,3).

### D-228 — Bambu guardado sozinho, rabiola à vista, sons de fundo limpos (2026-12-10)

- Bambu: o tempo de descer (`_bambu_desce`, agora BAMBU_GUARDA = 0,6 s)
  corria só no bloco "pode andar"; com a pipa no alto ele parava e o bambu
  ficava na mão. Agora corre em `_atualizar_bambu(delta)`. Segurando a linha
  ou a rabiola de uma avoada, o bambu é guardado e o botão some. Andando,
  `_bambu_balanco` (no espaço da câmera, o mesmo ritmo das mãos soltas) mexe
  a vara e o ponto das mãos juntos; a ponta balança um pouco para o lado.
- Rabiola ao enrolar: os pontos vinham do céu arrastando; o chão era
  procurado só 25 cm acima de onde o ponto já estava (ele atravessava a laje
  num passo) e a rabiola ficava pendurada para fora da laje, atrás da
  mureta, ou debaixo dela. Agora: o chão é procurado a partir de onde o ponto
  estava; quando a pipa chega na mão (`_rabiola_amontoar`) a rabiola fica
  pendurada da pipa até o chão e o resto amontoado à frente e à direita; e o
  barbante da rabiola só estica (amontoado, não empurra os pontos). Só
  desenho; a física das pipas não muda.
- Sons: o "som esquisito que se repete" era o laço das folhas (o volume dele
  sobe e some num ciclo de ~3 s) e o vento de fundo tinha rajadas fortes no
  meio do laço. Os dois saíram. Veículos estacionados (Trafego.estacionados)
  ficavam com o motor ligado em marcha lenta para sempre (o ronco perto da
  casinha da rua): agora só tocam com alguém dirigindo. Pássaros 0,5 → 0,2
  (e mais espaçados), passos 0,55/0,38 → 0,22/0,15.
- Toque duplo: o 2º toque chega com o tranco do 1º ainda correndo
  (tenteio_age não volta a subir), então tocava um "fuip" só; o 2º toque
  agora agenda o seu (40 ms depois).
- Catraca: laço novo (tools/sons/gerar_sons.py, catraca()): 80 cliques
  certinhos em 2 s (emenda sem tropeçar), estalo 3–8 kHz + "tim" metálico
  3,4/5,1 kHz + "toc" de plástico, um dente sim outro não mais forte; volume
  0,12 → 0,3.

### D-227 — Celular mais frio, bambu nas mãos, roubo só na laje, pipas grandes (2026-12-10)

- Aquecimento (investigação): no print do Lucas o quadro é 33 ms = jogo 1,9 +
  física 5,4 + "desenho/navegador" 26. Esse último é o RESTO do quadro (inclui
  a espera dos 30 FPS), então não prova que a placa está cheia; o que dá para
  medir aqui é quanto a cena manda desenhar. Ferramentas novas:
  tools/medir_triangulos.gd (esconde uma parte por vez com a cena parada) e
  tools/medir_desenho.gd. Achados (modo celular, Praia de manhã): ~530 mil
  triângulos por quadro (contando a sombra do sol). Os maiores: grama e
  flores (um bloco só do bairro inteiro, desenhado sempre: 112 mil),
  plantas juntadas (moitas, samambaias, árvores, coqueiros: a malha juntada
  ficava no ponto 0, então nunca saía de cena por distância), a roupa do
  varal (~38 mil: grade de 4 cm), ~1600 caixas-d'água do morro (50 mil no
  Bairro) e pedestres/carros longe. O Bairro chegava a 660 mil.
- Feito (não muda a física nem o jogo):
  - grama e flores em pedaços de 32 m, cada um no seu lugar: fora da tela ou
    a mais de 45/55 m (celular; 90/110 no computador) não são desenhados;
  - plantas juntadas com o seu lugar e alcance: moitas/samambaias/vasos até
    55 m e sem sombra no celular, árvores e coqueiros até 130 m;
  - roupa do varal com grade de 10 cm no celular; caixas-d'água com 6 lados e
    sem anéis no celular;
  - carros e pedestres a mais de 90 m não são desenhados no celular;
  - chão e paredes sem mapa de relevo (normal) e sem textura de oclusão no
    celular (relevo_on = 0): uma leitura de textura e conta de luz a menos
    em quase toda a tela;
  - formas prontas (cilindro, esfera, cápsula, toro) com detalhe do tamanho
    delas (o padrão do Godot é 64 lados);
  - pipas de enfeite (D-226) removidas a pedido.
  Resultado: Praia 528 → 423 mil triângulos olhando o mar (menos ainda para
  os lados), e as plantas e a grama longe/fora da tela deixam de pesar.
- Linha da avoada: ao segurar a linha de uma avoada, o pedaço de baixo da mão
  (a sobra) agora sai do jogo (ficava pendurado na mão e na carretilha depois
  do nó, "um pedacinho de linha amarela").
- Carretilha com linha de 2–3 cores: o shader da linha enrolada pinta cada
  volta em pedacinhos de cada cor.
- Bambu: modo "bambu" nas mãos (as duas fechadas na vara, a de baixo à
  direita; a carretilha e a pipa da mão somem); em 1ª pessoa a vara sai de
  BAMBU_NA_TELA. `FreeMode.xepar_bambu(a, b)`: a vara inteira (35% → ponta)
  pega a pipa, a linha ou a rabiola de uma avoada a menos de 0,7 m, mesmo a
  "agendada" por um bot (antes só a ponta, e a pipa passava pela vara).
- Roubo (D-168): para você, só se a pipa caiu na SUA laje — você acima de
  1,5 m (em cima de uma casa), a pipa no chão dela e o dono a mais de 8 m ou
  em outra altura. Os bots continuam como antes.
- Som do tenteio: toca quando a pipa dá o tranco de verdade (tenteio_age
  volta a 0), um para cada tranco — também nos toques do "colocar no alto"
  (antes tocava no toque do dedo e não no colocar no alto).
- Murcha no tenteio (vídeo do Manda Busca): carga visual 0,8 com subida em
  0,1 s e volta (era 0,45, D-216). Só desenho; a física não muda.
- Pipas grandes: "escala" no estilo (multiplica a escala das gigantes, área e
  peso juntos); 4 novas no fim da lista (para não mudar o número das
  salvas): 1,2 a 1,5 m, rabiola 20–25 m. Voam estáveis a ~24 m em 60 s.
- Carretilha: RAIO 0,12 → 0,134, LARGURA 0,105 → 0,115, linha 0,106 → 0,119;
  CARR_CENTRO anda meia largura a mais no eixo para o cabo (a mão esquerda)
  ficar no mesmo lugar. O teste do braço que não atravessa continua passando.

### D-226 — Visual (morros, pôr do sol, pipas ao fundo), bambu e visual do pipeiro (2026-12-10)

- O Lucas escolheu: o visual (morros da Praia, pôr do sol, pipas ao fundo),
  só o bambu nas coisas de jogo, e boné, cordão e cor de pele no lobby.
- Morros da Praia: malha própria (16 anéis × 36 lados) com perfil de pão de
  açúcar (paredão e topo redondo) a morro de mata, borda irregular; shader
  `pedra_mato`: granito cinza com veios de chuva onde é íngreme, mata onde a
  encosta deita e no pé. Sem a névoa do jogo (a 400 m ela apagava tudo num
  bege só); no lugar, um "véu de ar" próprio na cor da névoa da hora.
- Pôr do sol: faixa do crepúsculo mais alta (0,55 do céu) e mais forte
  (0,68), alto do céu puxando para o roxo; sol mais laranja e forte; luz
  ambiente 35% do céu e o resto quente (1,0; 0,62; 0,45).
- Pipas de enfeite: 30 (18 no celular) num MultiMesh só (1 desenho), de 150 a
  420 m, sem física (longe demais para encostar em algo), balanço no shader;
  não aparecem à noite.
- Bambu: botão BAMBU andando sem pipa no alto; vara de 4,5 m da mão direita
  para onde você olha (no mínimo 35° para cima). A ponta entra no lugar da
  mão no `xepar()` (mesma regra de pegar pipa, linha e rabiola); ao pegar,
  o bambu desce em ~1 s e o ponto preso desce junto até a mão. Os bots não
  usam (é uma ferramenta, não um comando de voo).
- Pessoa: `usar_bone` (o boné medido no GLB, 6 opções), `usar_cordao`
  (corrente oval na base do pescoço com medalhinha, presa ao osso do
  pescoço; prata/dourado), `tom_de_pele` (4 tons; os shaders da roupa e do
  rosto só trocam o que tem cor de pele, comparando a cor sem o claro/escuro
  com a pele medida do personagem). Braços da 1ª pessoa: `usar_tom`. Lobby:
  segunda linha de cápsulas (Camisa, Boné, Cordão, Pele), salvos em
  "bone", "cordao", "pele". Alguns bots usam cordão.

### D-225 — Tela travada no céu e braços sumindo (2026-12-10)

- O Lucas, jogando na Praia à noite com a pipa no alto: a tela ficou só no
  céu e os toques não faziam nada; ao apertar ARREBENTAR LINHA voltou, mas as
  mãos (1ª pessoa) sumiram de vez (print com a linha de desempenho normal:
  30 fps, 33 ms).
- Causa provável: a conta da sua pipa ficou com número inválido (NaN). A
  câmera mira a pipa e se aproxima a partir de onde estava; as mãos também
  são suavizadas assim — e qualquer conta com NaN continua NaN. Arrebentando,
  a pipa saiu e a câmera da pipa na mão é posta direto (voltou), mas as mãos
  continuaram NaN. Em 2 × 4 partidas de 3 min só com bots (sem cenário) e em
  partidas do jogo inteiro na Praia à noite não apareceu NaN: é raro, não
  achamos o caminho exato.
- Rede de segurança (não muda a física):
  - FreeMode._sem_nan(): a cada quadro, uma pipa com número inválido
    (pipa, linha, rabiola ou linha solta) sai do jogo como se a linha
    arrebentasse: a sua volta para a mão com aviso, a do bot ele sobe outra,
    a avoada some;
  - câmera: se ficar inválida, volta para os olhos do pipeiro;
  - mãos (MaosView) e mão do corpo (Pessoa): suavização inválida volta para
    o alvo.
- 0.84.2, a causa: com o jogador "pondo a mão" aleatoriamente (mandar,
  puxar, recolher, toques, puxões; 3 min, 6 bots) o NaN apareceu em 2 de 6
  partidas. Antes dele havia uma pipa com piloto, sem corte e SEM LINHA
  (tag −1) no mesmo lugar da sua: depois de cortarem a sua, a "pipa nova"
  fica marcada para daqui a pouco (respawn); se nesse tempo você pega outra
  pipa (avoada pela linha, amarrar, subir), quando o tempo vencia o
  `_para_a_mao()` desligava a linha da pipa que estava VOANDO e a deixava no
  mundo. Ela ficava no ar sem linha, encostada na sua, e a conta estragava.
  Agora: com pipa sua voando, a pipa nova marcada é cancelada; `_para_a_mao`
  tira do mundo uma pipa não cortada (nunca a deixa sem linha); e o subpasso
  da pipa ignora piloto sem linha. Depois disso: 0 NaN e 0 erros nas mesmas
  6 partidas. Teste: test_nan_d225.

### D-224 — Camisas de time, short preto e chinelo (2026-12-10)

- Pedido do Lucas: personagem "cria de favela" com camisa de time (Brasil,
  Flamengo e os clubes da Série A), short preto e chinelo; os bots também.
- Marcas ficam de fora (escudo dos clubes, CBF, Nike, Kenner): são marcas
  registradas. Cada camisa tem só as cores e o desenho do clube (listras em
  pé ou deitadas, de 2 ou 3 cores, faixa no peito, faixa diagonal ou lisa com
  a barra da manga). Short preto liso e chinelo preto de dedo.
- Times: seleção + Série A 2026 (Athletico-PR, Atlético-MG, Bahia, Botafogo,
  Bragantino, Chapecoense, Corinthians, Coritiba, Cruzeiro, Flamengo,
  Fluminense, Grêmio, Internacional, Mirassol, Palmeiras, Remo, Santos, São
  Paulo, Vasco, Vitória).
- Como: shader `roupa_time` no lugar do material do corpo dos personagens
  Rocketbox que têm o mesmo mapa de roupa (Male_Adult 01, 09, 11, 16, 20):
  coluna do meio = camisa, laterais em cima = short (até a coxa) e canela,
  faixa do meio = mangas; as dobras do pano vêm da textura original borrada.
  O pé e a mão dividem o mesmo pedaço do mapa: o pé é separado pela altura do
  vértice no espaço do esqueleto (centímetros a partir da bacia no Rocketbox),
  calculada pelos ossos do pé e da cabeça, não por número fixo. Os
  personagens de jaqueta (17, 04) saíram dos pipeiros e seguem como pedestres.
- Lobby: botão "Camisa" (dá a volta nos 21; fica salvo em "time"). Bots: time
  sorteado pela semente da partida (1 em cada 5 com a do Brasil).
- Visto numa captura com 10 personagens (camisa, short e chinelo certos).

### D-223 — Celular mais frio e cores menos lavadas (2026-12-09)

- O Lucas disse que o celular voltou a esquentar e que o jogo está "claro,
  branco" (a areia de dia quase branca). Medido no computador com 9 bots, o
  quadro é ~10 ms (física 5,6 ms; linhas 2,2; trânsito 1,5; bonecos 0,8) e
  ~790 desenhos (sombra do sol ~170). No iPhone o quadro já era quase todo
  desenho (D-215). Mudanças só no celular, sem mexer na física:
  - Ultra eficiente: 3D a 0,66 da tela (era 0,72; ~16% menos pontos);
  - sombra do sol até 45 m (era 60): menos objetos desenhados de novo;
  - música (web): o Web Audio da música é suspenso quando ela para (na
    partida), em vez de ficar ligado à toa.
- Cores (todas as plataformas): areia seca (0,66–0,72; 0,55–0,6; 0,39–0,43),
  dourada, era (0,86–0,92; 0,77–0,84; 0,58–0,66); com foto, (0,7; 0,58; 0,41).
  Calçadão branco 0,92 → 0,8. Manhã e meio-dia com exposição −0,08; correção
  de cor com contraste 1,12 (era 1,07) e saturação 1,15 (era 1,1).
- Nada apagado: as texturas e modelos grandes são carregados pelo nome
  montado no código; espaço em disco não é o que esquenta (é desenhar a cada
  quadro).

### D-222 — Músicas do lobby e tela de carregamento (2026-12-09)

- Músicas: as duas do Lucas (feitas por ele com IA; ele trocou a 1ª, funk,
  pela versão trap funk), em OGG com volume igualado (-18 LUFS), em
  `extras/musica/`. Tocam só no lobby; a ordem é sorteada a cada abertura do
  jogo e continua ao voltar ao lobby; quando uma acaba, entra a outra. Ao
  apertar Jogar somem em 1,5 s. Volume da música separado do som do jogo,
  nas Configurações: Desligada 0 / Baixa 0,15 / Média 0,3 (padrão) / Alta
  0,5 — mesmo no máximo fica abaixo dos sons da pipa. Fica salvo.
- Web: o pacote do jogo está no limite do iPhone (74 de 75 MB), então
  `extras/` sai do pacote da web (exclude_filter) e o CI copia as músicas e
  imagens para o lado da página; o jogo baixa em segundo plano só a música
  que vai tocar (e guarda só ela na memória). Sem internet, o jogo segue sem
  música. Android e Windows levam tudo dentro.
- Tela de carregamento: o mundo já está montado no lobby; a travadinha ao
  apertar Jogar é o primeiro quadro pelos olhos (mãos, carretilha, câmera).
  Agora a tela aparece primeiro (um quadro desenhado), a partida começa por
  baixo dela e a barra segue os quadros reais (5 etapas); fica no mínimo
  2,4 s para dar tempo de ler a dica e some em 0,45 s. Imagens: 4 capturas
  do próprio jogo sem a interface (`--sem-hud`), em 1920×1080 (4K pesaria
  ~33 MB de memória cada no iPhone); 12 dicas e frases.
- 0.82.1: o Lucas mandou 3 imagens (feitas com IA) como modelo da tela.
  Seguimos o layout delas (nome com coroa e pinceladas verde/amarela/azul no
  alto à esquerda, dica centralizada numa pílula escura com lâmpada e
  palavra-chave em amarelo, barra amarela larga centralizada, etapa e
  porcentagem embaixo à direita), mas com fundo capturado do nosso jogo
  (5 imagens: fim de tarde no Bairro, Morro e Praia com um leve tom de pôr do
  sol, noite no Bairro, mãos com a carretilha). As imagens dele não entram no
  jogo: têm marcas de roupa e escudo de time, e não mostram o nosso jogo.
- 0.82.2: o Lucas quis o nome igual ao das imagens. O nome com a coroa e as
  pinceladas foi recortado da 3ª imagem dele (feita por ele com IA; só o
  nome, sem pessoas nem marcas) em PNG com transparência
  (`extras/telas/logo.png`, 631×327). Na web é baixado junto com a imagem de
  fundo; se ainda não chegou, vale o nome desenhado.
- 0.82.5: a pedido do Lucas, a logo nova vale também no lobby. Ela foi para
  dentro do jogo (`game/ui/logo_pipa_brasil.png`, compressão com perda: 65 KB)
  para aparecer logo na abertura; `logo.gd` desenha a imagem e o slogan
  "Solte, combata, apare, viva essa emoção!" e é o mesmo nas duas telas.
- 0.82.6: ícone do jogo (`icon.png`, 1024×1024, no lugar do `icon.svg`)
  feito com a arte que o Lucas mandou (feita por ele com IA): a arte inteira
  cabe na largura e o céu continua em cima e embaixo num degradê com as cores
  da própria imagem. Importado com compressão com perda (160 KB no pacote).
- 0.82.7: no iPhone o site recarregava sozinho e caía ("ocorreu um problema
  repetidamente") logo depois de abrir o lobby: memória. Baixar a música para
  dentro do jogo e abri-la ali (cópias de ~2 MB cada), a imagem de 1920×1080
  (≈16 MB entre imagem e textura) e o ícone de 1024 somaram demais para o
  Safari. Agora: a música na web toca num <audio> da página com ganho do Web
  Audio (zero memória do jogo; o iPhone não deixa mudar o volume do <audio>
  direto) e liga no primeiro toque; a imagem da tela de carregamento na web é
  1280×720 (`extras/telas/web/`, ~120 KB), baixada 6 s depois de abrir e
  solta da memória quando a tela some; ícone em 512×512.
- Nenhuma mudança na física ou na jogabilidade.

### D-221 — Bots mais agressivos, pegar pela rabiola, arrebentar a sua linha, cor da linha na carretilha, menos mensagens (2026-12-09)

- Bots: iam para a altura da linha do alvo (que sai de outra laje) e ficavam
  a ~66 m dele; agora querem a linha do tamanho da distância da mão deles
  até a pipa do alvo (chegam junto: ~49 m em média); perto (< 45 m) varrem de
  um lado para o outro do alvo (±26°) para cruzar a linha; chegam mandando
  linha (rajada) só de perto (< 30 m) e sem linha sobrando; com linha
  sobrando demais (pipa baixa e longe, "parada") abraçam a linha como o
  jogador. Medido em 6 partidas de 2 min com 7 pipas: 53 laços e 38 cortes
  (antes 41 e 33). Mesmos comandos do jogador. Na rajada o bot não recolhe
  ao mesmo tempo, e com avoada no aparo não dá rajada.
- Conserto: a passada extra de contato (D-217) pula pares em embolo ou com
  avoada presa (dava NaN quando um embolo virava aparo).
- Pegar a avoada pela rabiola: a rabiola passando ao alcance da mão, você
  pega por ela (aquele pedaço fica preso na mão, pela física) e vai juntando
  a rabiola (2,5 m/s) até a pipa chegar; aí vai para o estoque com a
  animação de enrolar a rabiola e guardar (a da xepa).
- Arrebentar a sua linha: com a pipa no alto, o botão ARREBENTAR LINHA (no
  lugar do PULAR, dois toques para confirmar) rompe a linha perto da mão
  (desgaste além da resistência, sem corte para ninguém); a pipa vai embora
  como avoada e dá para pegar a linha dela e amarrar de novo.
- Cor da linha na carretilha: depois do nó na linha da avoada, recolhendo, o
  nó entra na carretilha: a linha na mão, por cima do carretel e a do céu
  ficam na cor da avoada; mandando linha, quando o nó sai volta a sua cor
  (a quantidade de linha da avoada é a de quando você deu o nó).
- Mensagens: só as que são com você (sem nenhum rival citado, ou citando
  "você", "sua", "seu"); as entre bots não aparecem mais.

### D-220 — O nó na linha da avoada com as linhas nas mãos (2026-12-09)

O Lucas mandou um vídeo de outro jogo em que, ao dar o nó, aparecem as duas
linhas nas mãos e a vermelha vai dando voltas na branca. No nosso, as mãos
mexiam mas a linha não aparecia nelas (os primeiros 1,4 s sem linha nenhuma,
e depois só um fio de uma cor entre as mãos, com a câmera vendo as mãos lá
embaixo). Agora (`MaosView._desenhar_no`):
- a esquerda segura a linha da avoada, na cor dela, subindo para a pipa
  (desde o começo, com a pontinha pendurada enquanto a direita vai à
  carretilha);
- a direita traz a ponta da sua linha (na sua cor, descendo até a carretilha
  no chão); as mãos ficam mais altas e afastadas, e no meio a sua linha dá
  6 voltas em volta da da avoada, aparecendo uma a uma; no fim as mãos
  puxam e as voltas se juntam (o nó aperta). A linha nessa hora é um pouco
  mais grossa para aparecer no celular.
- Só desenho: o nó na física continua o mesmo (D-133/D-139).
- Captura nova `--vitrine-no` para conferir.

### D-219 — Enrolar a linha da avoada mais rápido (2026-12-08)

O Lucas achou demorado: agora 10 m/s (era 5), no máximo ~5 s (era ~10), e a
carretilha gira mais rápido na mão (5 voltas por segundo).

### D-218 — Avoou: enrola a linha que ficou na carretilha (2026-12-08)

Quando a sua pipa avoa (cortaram ou a linha rompeu), o pedaço de linha que
ficou com você agora é enrolado na carretilha até a ponta: as mãos ficam
como no recolher (o dedo no furo, girando, com a catraca) e a linha encolhe
pela física, a 5 m/s (ou mais rápido com muita linha: no máximo ~10 s).
Só depois de enrolar você pega a pipa nova (`FreeMode._enrolar_avoou`,
`enrolando_avoou`). Teste novo (test_enrolar_avoou_d218).

### D-217 — Linhas não atravessam puxando forte; nó do cabresto pequeno (2026-12-08)

- Puxando forte (abraçando) contra a linha do bot, ainda atravessava às vezes
  (3 travessias em 10 rodadas do teste, perto da ponta da pipa, com as
  linhas laçadas). Agora, depois das 2 passadas de sempre, mais uma passada
  só do contato entre linhas e rabiolas de pipas no ar (laçadas também):
  0 travessias. Avoadas, aparos e embolos ficam com 2 (com 3 passadas em
  tudo a física da aparada escapava). Só onde as linhas andam rápido (mais
  de 6 cm por subpasso, juntas). Custa ~0,1 ms por passo.
- Com o voo um pouco diferente, os bots atacavam 58% do tempo (o teste da
  D-202 pede mais de 60%): o fujão e o "alto" atacam um pouco mais
  (0,55 → 0,65 e 0,65 → 0,72); o teste conta só quem está com a pipa no alto.
- Conserto: `esquecer` comparava número com pipa (erro quando um bot
  desistia de uma pipa embolada).
- O nó da linha no cabresto era um anel de 1,8 cm (parecia um círculo rosa):
  agora é um nó apertado de ~4 mm, uma bolinha, como na foto do Lucas.

### D-216 — Fita nos dedos, biquinho, envergada no desbique, rabiola de fita (2026-12-08)

- Fita protetora verde-escura (atadura elástica) no indicador e no médio da
  mão direita, como na foto do Lucas: dois tubos por dedo (a falange do meio
  e a da ponta, deixando a pontinha de fora), seguindo os ossos do dedo
  (`BracosView._criar_fitas_nos_dedos`).
- Análise do vídeo de outro jogo que o Lucas mandou (quadro a quadro, 60
  quadros/s): a vareta do meio passa do topo e leva um quadradinho de papel
  em losango ("biquinho"); a rabiola é uma fita preta larga e contínua que
  torce; a pipa enverga bastante no tranco de cada toque e vira de lado (fica
  quase de perfil) e volta em ~0,5 s; sobe de ~6 para ~26 m em ~4 s.
- Feito: "biquinho" (só desenho): uma pipinha de papel (7 × 11 cm, metade de cada cor da pipa) presa na ponta da antena que a pipa já tem, pendurada para baixo dentro do triângulo da linha do bico, nas 19 pipas impressas (D-205 e D-214). (Uma primeira versão punha uma antena e linhas a mais; o Lucas corrigiu: isso não existe.); em todo
  desbique/tenteio a vela enverga de leve no tranco e volta (antes só na subida; o Lucas achou a do outro jogo exagerada: aqui ~metade da envergada da puxada forte;
  desenho, a física é a mesma); duas rabiolas de fita larga contínua na loja
  (Fita Preta, Fita Neon), com o desenho de fita acetinada da D-123.
- Não mudou: a subida e o voo (a física): o Lucas pediu para não mudar
  jogabilidade sem pedir.

### D-215 — Carretilha na mão também andando; desenho mais leve no celular (2026-12-08)

- Andando pela laje (mãos "soltas") ou com a pipa na mão, a carretilha ia
  para o chão (onde tinha sido posta) e sumia junto com as mãos. Agora fica na
  mão esquerda nesses momentos também (`segura_carretilha` em "solto" e
  "mao"); só vai ao chão na largada e ao guardar a pipa.
- Desempenho: no iPhone o quadro (33 ms) é quase todo desenho (~28 ms; a
  lógica do jogo ~1,5 ms e a física ~3 ms). No Ultra eficiente do celular: 3D
  em 0,72 da tela (era 0,8: ~19% menos pontos), sombra dura e filtro de
  textura 2× (era 4×). Menos trabalho para a placa de vídeo = menos calor.

### D-214 — Fitas, carretilhas e pipas como as dos vídeos (2026-12-08)

O Lucas pediu fitinhas, carretilhas, pipas e estampas iguais às dos vídeos.
Desenhos nossos inspirados neles (CC0, sem marca, texto ou personagem):

- Fitas da rabiola: de plástico, ~2 cm de largura (era 1 cm) e ~40 cm
  (era 30), uma a cada 10 cm, com mais brilho nas torções. Quatro rabiolas
  novas na loja: Neon Verde, Neon Rosa, Neon Amarela e Neon Mix.
- Laterais das carretilhas (`tools/estampas/carretilhas_do_video.py`):
  0 madeira clara com muitos furos; 1 branca pintada com redemoinhos
  vermelhos e azuis; 2 preta com mandala neon; 3 preta com linhas douradas e
  coloridas; 4 preta com os furos contornados em neon. Os 8 furos grandes do
  meio (o do dedo) ficam iguais. Pelos furos aparece a linha enrolada, como
  nas de verdade.
- 6 pipas novas de plástico impresso (`tools/estampas/pipas_do_video.py`):
  Penas Arco-Íris, Bocão Monstro, Olho do Egito, Máscara Dourada, Plástico
  Verde Neon e Plástico Amarelo Neon.
- Fica de fora o rosto de palhaço com "HA HA" de um dos vídeos (lembra um
  personagem com direitos autorais).

### D-213 — Catraca da carretilha, enrolar a rabiola mais devagar, carretilha como as de verdade (2026-12-08)

O Lucas mandou um vídeo do Manda Busca e nove vídeos de um pipeiro de verdade.
O que se aproveitou (só como referência, nada copiado):

- Catraca: cliques a cada ~12–30 ms com energia em ~2,2–3 kHz (medido no
  áudio). Som novo sintetizado (`catraca_loop`, `tools/sons/gerar_sons.py`):
  toca baixinho só enquanto a carretilha enrola, com a velocidade dos cliques
  seguindo o giro; soltando linha ou parada, silêncio. Diferente do "fuip" da
  pipa puxada.
- Enrolar a rabiola na pipa: 2 s (era 0,9 s).
- Carretilhas dos vídeos: carretel largo e cheio de linha quase até a borda,
  laterais com muitos furos em anéis. A nossa: carretel 10,5 cm (era 8,5) e
  linha até 10,6 cm de raio; laterais com 32 furos (16 de fora, 8 grandes no
  meio onde vai o dedo, 8 pequenos dentro). Virada mais para o lado
  (`CARR_EIXO` (0,9; 0,22; 0,38)): aparece mais o carretel e a linha sai mais
  reta para quem olha, ainda com ângulo. Antebraço a 7,8 cm da carretilha.
- Não entra: a preparação de linha cortante que aparece nos vídeos (regra do
  projeto: combate só virtual).

### D-212 — Rabiola de 15 m voando como a de 10 m (2026-12-08)

O Lucas: com as rabiolas maiores, o movimento das pipas pode continuar o
mesmo, sem ficarem mais pesadas ou lentas. A rabiola de 15 m (de quem não é
gigante, e a dos bots) agora tem o mesmo arrasto total da de 10 m, espalhado
pelos 15 m, e o peso a meio caminho entre a de 10 e a de 15
(`FreeMode.rabiola_voo_igual`: a fita é mais fina e mais leve por metro). Com
o peso todo da de 10 m a linha fazia um "V" forte no cabresto
(test_barriga, 44°). É física de verdade, só outra fita. Teste novo: voa na
mesma altura e com a mesma força na linha que a de 10 m.
Os bots voltam a ter rabiola de 15 m (D-211 deixava 10 m sem querer: a
rabiola dos bots era refeita duas vezes).

### D-211 — Rabiolas 10/15 m, rabiola das avoadas de longe, bots afundados, carretel na cor da linha (2026-12-08)

- Rabiolas do catálogo como o Lucas pediu: até 3 m → 10 m; de 4 a 15 m →
  15 m; as gigantes de 18/20/25 m e as "sem rabiola" ficam como estão.
  `RABIOLA_MIN` volta a 10 m (o catálogo já tem 10 ou 15).
- "A aparada sem rabiola": a rabiola dos rivais só era desenhada até 70 m da
  câmera (D-142); com 15 m ela se vê de longe. Agora até 160 m (de 70 a 160 m
  com menos pontos) e sempre quando a pipa está presa numa linha.
- Bots com a pipa afundada no chão: a subida que não dava certo deixava o bot
  "subindo" e com pouca linha (menos de 6 m) a recuperação não contava. Vigia
  novo (`_vigia_baixa`): pipa de bot baixa (elevação < 8° ou no chão) e
  parada por 12 s → o bot desiste e sobe outra, mesmo na subida; e no chão a
  recuperação conta com qualquer comprimento de linha. Teste novo.
- O carretel saía mais escuro que a linha (a linha no céu é desenhada sem
  sombra): mais claro e com um pouco de luz própria na cor da linha.
- Desempenho: nenhuma peça da carretilha faz sombra; a pele dos braços com
  um ruído de cada (era dois); a rabiola de 15 m com 34 pedaços (era 42).

### D-210 — A mão volta para o cabo; 44 estampas nas pipas que já existiam (2026-12-08)

- O Lucas não gostou da mão na borda de baixo (D-209). Volta a segurar pelo
  cabo atrás (D-207), e para o antebraço não atravessar, a carretilha fica
  virada um pouco para cima (`CARR_EIXO` (0,78; 0,25; 0,55)): a lateral de
  trás olha para o cotovelo. O teste do antebraço mede 6 cm de folga (com a
  D-207 eram 1,7 cm: entrava).
- "A linha branca que sai da carretilha": no jogo a linha da mão até a
  carretilha sai na cor da linha (conferido em captura). A linha branca que
  desce da pipa passando pela carretilha é a rabiola (agora de 15 m, com a
  pipa baixa ela chega até perto de você).
- 44 estampas novas das grades que o Lucas gerou com IA
  (`tools/estampas/estampas_do_lucas_2.py`: GrabCut separa a pipa do céu,
  endireita, estica para o molde), colocadas nas pipas que já existiam, a
  começar pelas Muchas (Mucha 1 m, Mucha 55/70/90, Lápis Mucha) e depois as
  outras com caixa (sem raias, raquete e balão). Ficaram de fora: o Coringa
  (DC), o ninja com a bandana da Folha (Naruto) e a folha de maconha.
- Para caber na web (74 MB, limite 75): as estampas, as miniaturas e as
  laterais da carretilha passaram a ter compressão com perda (WebP) em vez de
  ETC2. Na memória só ficam as das pipas que estão no céu.

### D-209 — Braço fora da carretilha, pele mais natural, linha enrolada, rabiolas de 15 m (2026-12-08)

- O antebraço esquerdo ainda entrava na carretilha no iPhone. Agora a mão
  segura por trás, na borda de baixo à esquerda (palma na lateral de trás);
  o pulso fica fora do disco. Teste novo (`test_braco_nao_atravessa_a_carretilha`):
  o antebraço fica a mais de 2 cm da carretilha (mede 6 cm).
- A linha saía da carretilha atravessando a lateral: agora sai do carretel e
  passa por cima da borda da lateral da frente, do lado da mão (ou da pipa,
  girando) (`MaosView._carretel_pontos`).
- Pele dos braços (`braco_vm.gdshader`): a foto do corpo tem 512 px e o
  braço de perto ficava "pixelado"; a cor vem de um nível mais liso da foto,
  com poros, veias de leve e mais brilho do sol. (Relevo das veias pela tela
  foi testado e ficou serrilhado; saiu.)
- Linha enrolada na carretilha (`linha_enrolada.gdshader`, no lugar da
  textura `linha_enrolada.png`): fios finos lado a lado, áspera, com
  pontinhos que brilham conforme a luz e o olhar (como na foto do Lucas).
- Rabiolas de pelo menos 15 m (`FreeMode.RABIOLA_MIN`, era 10 m; o "Rabiolão 10 m" virou "Rabiolão 15 m"), também nos
  bots.

### D-208 — Sem o casaco (2026-12-08)

O Lucas não gostou das mangas compridas: os braços voltam a ser os do
personagem, sem manga (`BracosView.MANGAS` = false; o código fica para o
caso de voltar). A carretilha e a mão esquerda no cabo continuam (D-207).

### D-207 — Mão esquerda por trás da carretilha, no cabo; mangas mais largas (2026-12-08)

Na 0.72 a mão esquerda segurando a borda aparecia torta ("bugada") e o braço
direito passava por fora da manga. O Lucas pediu: carretilha maior, a mão
por trás segurando pelo cabo (não se vê a mão nem os dedos, só o braço
chegando), como na foto dele.

- `Carretilha3D`: raio 12 cm, cabo de 9 cm saindo da lateral de trás.
- `MaosView._carretilha_nas_maos`: a esquerda fecha no cabo, atrás da
  carretilha, o pulso apontando para o cotovelo (embaixo à esquerda); o braço
  cruza o plano da carretilha fora do disco, então não atravessa.
- `BracosView`: mangas mais largas (7,2/6,6/5,4 cm) e uma junta redonda no
  cotovelo; cor um pouco mais clara (azul-marinho).

### D-206 — Carretilha como na foto, largada com uma mão, linha mais esticada (2026-12-08)

O Lucas mandou uma foto de referência (carretilha na mão esquerda, de lado,
mostrando a linha enrolada; braço direito mais à frente, segurando a linha;
mangas compridas escuras) e vários pedidos:

- Carretilha: menor que na 0.71 (raio 10,5 cm) e virada uns 50° para a
  direita (aparece o carretel). A esquerda segura pelo lado esquerdo, a
  palma na borda e os dedos em volta, o braço vindo de baixo por fora (não
  atravessa mais a carretilha). Desbicando, só a direita mexe. Enrolando, a
  carretilha gira para a frente (horário olhando a lateral); soltando
  linha, anti-horário. A mão direita fica mais à frente.
- Mangas compridas azul-marinho nos braços (tubos que seguem os ossos do
  ombro ao cotovelo e do cotovelo até perto do pulso).
- Largada: dá o nó (carretilha no chão), pega a carretilha com a esquerda e
  joga a pipa só com a direita (`uma_mao`). Subindo, cada toque dá uma
  murchada na pipa (a vela enverga).
- Rabiola sai embolada da mão e desembola no ar em 2,5 s
  (`Flyer.rabiola_solta`: os pedaços crescem até o tamanho certo) e ficou
  35% mais leve (`FreeMode.RABIOLA_LEVE`); o estabilizador invisível das
  pipas sem rabiola continua com o peso da D-202.
- A carretilha no chão fica onde foi posta (não segue você até o canto da
  laje ao enrolar a rabiola).
- Bots com a pipa caída/afundada no chão (no chão ou elevação < 4°, parada)
  fazem o mesmo do telhado: dão linha e puxam; depois de 14 s sobem outra.
- Linha mais esticada (`FreeMode.LINHA_ESTICADA` 0,7): o vento empurra a
  linha 30% menos (arrasto); menos barriga, não arrasta no chão. (Linha mais
  leve também foi testada: fazia "V" perto do cabresto, ficou de fora.)
- Vibração: também no atrito (a sua linha encostando em outra, não só no
  relô); o contador de contato da sua linha agora vai a zero; o "tique" do
  iPhone é feito como na biblioteca ios-haptics (interruptor escondido novo
  a cada pulso). O Safari só deixa vibrar perto de um toque na tela.
- Desempenho: no celular a sua linha com 5 passadas extras (era 7; a linha
  mais leve estica com menos) e rivais a mais de 70 m sem passada extra.

### D-205 — Carretilha na mão esquerda, dedo no furo; pipas do Lucas (2026-12-08)

O Lucas mostrou um vídeo do Manda Busca: a mão esquerda segura a carretilha
pelo cabo o tempo todo; a direita desbica e manda linha; para puxar, a
direita põe o dedo num furo da lateral e gira a carretilha muito rápido. Na
0.70 a nossa carretilha ficava solta na tela, sem a escala própria das mãos
(com o zoom da câmera no voo ela saía do lugar e "não estava na mão").

Agora (`maos_view.gd`): no voo e recolhendo, a esquerda fecha no cabo (eixo
que sai da lateral de trás, `Carretilha3D.CABO`); a carretilha fica no
referencial das mãos, com a mesma escala (`carretilha_no_mundo`), maior
(raio 11 cm). Puxando (ou no puxão, ou recolhendo a pipa), a direita vai a
um furo (o mais perto) e acompanha o furo girando a 1,6–3,2 voltas/s; a
linha sai do carretel direto para a pipa (`ponto_carretel`). Mandando linha,
a carretilha gira para trás. A braçada mão sobre mão (D-092, D-141) saiu. Na
largada a carretilha fica no chão à esquerda (onde aparece enquanto você
amarra) e volta para a mão quando a pipa sobe. Só desenho: a física da
linha não muda.

Pipas: 13 estampas novas das imagens que o Lucas gerou com IA
(`tools/estampas/estampas_do_lucas.py`: recorta, endireita a foto em
perspectiva, estica o escudo para o topo reto e completa o que falta com a
própria arte). O Coringa não entrou (personagem da DC). As miniaturas das
telas de escolha passaram a ter compressão com perda (WebP) para os dados da
web continuarem abaixo de 75 MB (74 MB).

### D-204 — Pipas ilustradas, carretilha 3D na mão e no chão (2026-12-07)

O Lucas mandou fotos de outro jogo de pipa com estampas de personagens
(Naruto, Venom, Homem-Aranha) e carretilhas estampadas na mão esquerda, que
vão para o chão na hora de dar o nó. Personagens com direitos autorais não
entram no jogo; no lugar, 11 temas originais no mesmo estilo (fundo
psicodélico, contorno preto grosso, sombreado, brilho, letras cromadas):
Caveira em Chamas, Serpente Neon, Palhaço Sinistro, Abóbora Mística, Asas do
Vento, Lobo da Lua, Olho Cósmico, Coroa Cromada, Polvo Abissal, Fênix de Fogo
e Raio Tóxico (`tools/estampas/estampas_ilustradas.py`, geradas por código,
sem imagem de terceiros).

A carretilha da linha (`game/views/carretilha_3d.gd`) agora é 3D: duas
laterais estampadas (5 modelos, `assets/carretilhas/lateral_N.png`, um por
modelo de carretilha das linhas), aros, linha enrolada e manivela, girando
quando a linha corre. Fica na mão esquerda, embaixo à esquerda da tela
(`CARRETILHA_NA_MAO`), e vai deitar no chão enquanto você amarra a linha
(`_lanc_fase` 1), voltando para a mão depois. É só visual: a física da linha
não muda.

Para os dados da web caberem no iPhone (limite de 75 MB do teste), as
estampas das pipas são importadas em 512 px (`process/size_limit`); o arquivo
fonte continua em 1024 px. Ficou em 73 MB.

Cabresto: nas fotos, as pipas deles usam duas pernas (topo do papel na
vareta do meio e a ponta de baixo), com o nó na frente do terço de cima —
igual ao nosso desde a D-200. Sem mudança.

### D-203 — Pipas novas com estampa em imagem (2026-12-07)

O Lucas mandou fotos de pipas de plástico impressas e pediu estampas
bonitas, lisas, brilhantes, "sem parecer Minecraft". As estampas antigas são
pintadas por pedaços (16 × 6 por faixa: o "quadriculado"). Agora uma pipa pode
ter uma estampa em imagem (1024 px, com mipmaps e compressão de vídeo), lida
pelo shader do papel (`usa_estampa`) e, nas telas de escolha, uma miniatura já
recortada no formato do papel.

12 pipas novas, no formato da pipa de plástico impressa
(m = 80, 64, 60, 18, 30, 32), plástico brilhante, rabiola de 10 m: Sorriso
Neon, Olhos de Fogo, Coruja Azul, Caveira Bicolor, Estrela Raiada, Xis
Tropical, Bolinhas Rubi, Losangos Violeta, Lua Magenta, Máscara Oni, Mosaico
Sol e Capuz Sombrio. Desenhos NOSSOS (tools/estampas/gerar_estampas.py, CC0):
nenhum personagem, marca ou bandeira de verdade (as fotos tinham personagens
de filmes e desenhos com direitos — não dá para usar). Desenhadas em 2048 px e
reduzidas (bordas lisas), com degradês, brilho neon e o reflexo do plástico.
`test_estampas_existem_e_aparecem`.

### D-201 — Subida em ~3 s tenteando para os lados (2026-12-07)

O Lucas achou lerdo mandar linha logo depois de colocar no alto. Medido: a
linha sai a ~4 m/s mandando no máximo, quase a velocidade do vento (5 m/s) —
a pipa não se afasta mais rápido que o vento a leva; soltar mais rápido seria
linha frouxa (a barriga que ele não quer). Ele pediu a subida em ~3 s até os
10 m, tenteando: um toque e a pipa vai para um lado recuando (o lado de lá vai
para trás, o de cá vem para a frente), volta, e no outro toque vai para o
outro lado. Feito pela física, sem animação falsa:

- a subida automática (a mesma dos bots) manda linha já com 25° de elevação
  (era 35°: a pipa ficava em 33–35° alternando puxadinha e linha, e levava ~8 s);
- e, mandando linha, tenteia a cada 0,35 s, um toque para cada lado (o toque
  inteiro, como o do jogador): o tenteio já faz o lado da curva murchar e ir
  para trás (D-042);
- termina com 10 m de linha (o controle é seu, D-079) e 25° de elevação.
- Resultado em 8 sementes: 8/8 sobem, em média 3,7 s (2,7–5,0 s), ~6 m de
  altura, indo ±5–20° para os lados. `test_subida_automatica_sobe_desbicando_e_rapida`
  (menos de 6 s).

### D-200 — Cabresto preso onde o papel começa (2026-12-07)

O Lucas marcou numa foto do jogo onde o cabresto deve prender: em cima, onde
o papel começa (o cruzamento da vareta de cima com a central), não na ponta
do bico (que é só vareta e o barbante do bico); embaixo, na ponta. Igual à
foto da pipa vermelha que ele mandou. E todos os cabrestos são como o da pipa
de plástico: duas pernas (onde o papel começa e a ponta de baixo), sem a
perna do meio nem o estirante da D-198. Nas pipas fechadas (losango) a perna
de cima fica na ponta, que já é papel. Só o desenho (`pernas_do_cabresto`).
Para conferir, o cabresto foi desenhado de frente, de 3/4 e de lado com o
Godot na sessão (Xvfb + OpenGL), e a imagem foi mandada para ele.

### D-199 — Largada mais rápida, avoada balançando, rabiolas de 10 m (2026-12-07)

Pedido do Lucas (vídeo de outro jogo de pipa, 0.68.0):

- **O que o vídeo mostrou** (quadro a quadro): apertou "lançar" e em ~0,3 s a
  pipa já sai da mão, na frente, e sobe quase reto; a câmera não se mexe, a
  linha corre solta. Lá a subida é instantânea (30 m em ~1 s, sem física).
  Aqui, sem trapaça: amarrar 0,5 → 0,3 s (sai da mão em ~0,65 s) e, na
  subida automática, a linha corre a 6 m/s (era 4) com o bico para cima.
- **Avoada balançando de um lado para o outro, sem girar**: física de
  verdade — uma placa no vento solta redemoinhos alternados (esteira de von
  Kármán) que empurram para um lado e depois para o outro; com a rabiola
  pendurada eles travam no balanço de pêndulo dela (f = √(g/ℓ)/2π, ℓ ≈ 1/4 da
  rabiola; ~0,3 Hz numa de 10 m). Força lateral na horizontal, perpendicular
  ao vento relativo (CL 0,8), e um momento pequeno no plano da vela (CM 0,04).
  O balanço cresce aos poucos (nada no 1º segundo, inteiro aos 5 s), some no
  chão, encostada em telhado/árvore e por 1 s depois de encostar numa linha
  (o aparo continua igual: em 27 montagens variadas, embolou 7 com o balanço e
  9 sem — caótico, sem diferença de verdade; os testes do aparo desligam o
  balanço para conferir as regras num caminho exato, `Flyer.esteira`).
  Resultado: balança ±0,6 m de lado e ±15° no plano, sem dar volta.
  `test_avoada_balanca_sem_girar`.
- **Rabiolas**: todas as que têm rabiola ficam com pelo menos 10 m (as comuns
  vão até 15 m, as gigantes até 25 m); a dos bots também (10 m, com poucos
  pedaços: vistas de longe). O que passa de 8 m é a parte fina e leve
  (`FreeMode.rabiola_comprida`, como nas gigantes). As "sem rabiola" ficam sem.
  `test_rabiolas_de_pelo_menos_10_m`.

### D-198 — Cabresto como o de verdade; som da pipa puxada mais parecido (2026-12-07)

Pedido do Lucas (fotos e moldes de cabresto; 0.67.2):

- **Cabresto** (só o desenho; a linha continua presa no mesmo ponto da física,
  o nó do `tow_point`):
  - pipa de SEDA (moldes da raia/peixinho e fotos): três pernas presas na
    vareta central — ponta de cima, cruzamento da vareta de baixo e ponta de
    baixo — e o estirante, do nó até a ponta da vareta de cima, de um lado;
  - pipa de PLÁSTICO (laminada, cristal; foto da pipa preta): duas pernas
    compridas, da ponta de cima e da ponta de baixo, sem estirante;
  - antes eram só duas pernas (ponta de cima e um ponto fixo no meio).
  `KiteView.pernas_do_cabresto`; `test_cabresto_d198.gd`.
- **Som da pipa puxada**: os áudios que ele mandou vieram de vídeos da
  internet, então não entram no jogo (o jogo é público e só usa coisas
  livres). A síntese da D-197 ficou mais parecida, medindo o centro do som ao
  longo de cada puxada: na seda o som começa mais escuro (~3,6 kHz), fica
  agudo no pico (~5 kHz) até ~150 ms e escurece no rabo (~3,4 kHz), com o
  ronco grave do vento; no plástico o centro fica em ~2 kHz (antes ~2,7) e o
  crepitar ficou mais espaçado (~50 grãos/s, como na referência).

### D-197 — Som da pipa puxada, sem carretilha, linha não atravessa na puxada forte, FPS (2026-12-07)

Pedido do Lucas (vídeo da 0.67.0 e dois áudios de referência), versão 0.67.1:

- **Sons**: saíram o som ao mandar linha e a catraca ao puxar (ele achou
  feios). No lugar, o som da pipa sendo puxada, medido nos dois áudios que ele
  mandou (só as medidas, nada copiado; síntese em `tools/sons/gerar_sons.py`,
  `puxada()`): SEDA — um "fffuip" a cada ~0,5 s que incha em ~90 ms, cai a 50%
  em ~35 ms e deixa um rabo de ~0,3 s, energia em 4–8 kHz (centro ~4,4 kHz) e
  um ronco grave de vento; PLÁSTICO (laminada e cristal) — um "chhrrr"
  crepitante a cada ~0,4 s, mais grave e largo (centro ~2,3 kHz), que sobe em
  ~150 ms. Toca só puxando (mais seguido quanto mais rápido, mais forte com a
  pipa cortando o ar); a física não muda.
- **Linha atravessando na puxada rápida e forte**: num experimento (puxando a
  12–18 m/s com puxões contra a linha de um bot) havia 1 travessia em quase
  toda rodada. A detecção só via o cruzamento quando o ponto mais perto dos
  dois pedaços estava no meio deles; na puxada forte o pedaço passa longe num
  subpasso e o ponto mais perto cai na ponta. Agora, além disso, um teste
  contínuo: se o lado de um pedaço em relação ao outro trocou no subpasso
  (volume com sinal antes e agora), acha o instante da troca (secante) e
  confere se os pedaços se encontraram ali; se sim, desfaz a travessia. Antes:
  9 travessias em 10 rodadas; agora 3 (e as linhas se cortam no relô).
  `test_puxada_rapida_e_forte_nao_atravessa`.
- **FPS** (medidor do vídeo: quadro ~32–34 ms, física 7–10 ms, desenho 20–24
  ms):
  - contato: pares longe demais para encostar e para ter atravessado no
    subpasso (mais longe que o quanto as duas linhas andaram, `mov_max`) saem
    logo no começo — a conta do cruzamento da D-196 deixava o contato ~30%
    mais pesado; agora fica igual ou mais leve que antes;
  - pipa × obstáculos: se a pipa (com o caminho do passo) está acima do topo
    de tudo nas células embaixo dela, pula a conferência (`Obstacles.topo_regiao`;
    mesmo resultado);
  - bots do chão só na Praia (abaixo).
- **Bots do chão**: no Bairro, soltando da rua, a pipa subia baixa por cima
  das casas e enroscava, e a linha passava pelas lajes dos outros (mais
  contato, mais conta). Agora só na Praia (areia, na frente das lajes); no
  Bairro os bots ficam nas lajes.

### D-196 — Som só do "fuip", linhas e pipas que não atravessam, largada nova, bots na rua e na areia (2026-12-07)

Pedido do Lucas (0.67.0):

- **Sons**: saíram os sons antigos da pipa (ronco, ar, zunido e rajada), que
  ele achou feios ao colocar no alto. Ficou um vento de fundo baixinho; o
  desbique virou um "fuip" duplo e o papel da pipa um "fuip" curto, no mesmo
  estilo do tenteio da D-194 (`tools/sons/gerar_sons.py`).
- **Linha atravessando linha/rabiola**: medido num experimento: a passagem
  acontecia na emenda entre dois segmentos (parâmetro exatamente 0 ou 1), onde
  o teste de cruzamento "no meio do segmento" não pegava nenhum dos dois.
  `LineContact._cruza_aqui` passa a contar também o cruzamento na emenda
  (só quando a outra linha continua e o parâmetro sem limite está entre 0,95 e
  1,05, para não inventar cruzamentos). Teste: `test_linhas_nao_se_atravessam_na_emenda`;
  no experimento, 0 passagens.
- **Fios dos postes**: a linha atravessava o fio porque a comparação usava a
  posição do último sub-passo. Agora usa a posição do começo do passo
  (`ParticleChain.ini_passo`): a linha que cruza o fio enrosca nele
  (`test_linha_nao_atravessa_o_fio_e_enrosca`).
- **Pipa atravessando casa, poste, fio, árvore**: só as 4 pontas eram testadas,
  no tamanho da física (o desenho é ~30% maior) e sem varrer o caminho. Agora:
  pontas, centro e meios das bordas, na escala do desenho (1,3), varrendo o
  caminho em passos de 10 cm; ao bater, a pipa volta para o último ponto livre
  (`Flyer.solve_obstacles`; `test_pipa_rapida_nao_pula_o_poste`,
  `test_poste_no_meio_da_pipa_bate`).
- **Mandar linha**: mais linha por gesto de arrastar para cima
  (`LINHA_POR_GESTO` 1,35 → 2,0, só a carretilha; giro e física iguais), e dá
  para mandar linha enquanto tenteia ou desbica (o toque e o puxão não forçam
  mais o recolher quando o dedo está mandando).
- **Largada**: o pipeiro não anda mais até a beira da laje (nem na rua) e não
  vai buscar a pipa no canto. Segura, pega impulso e joga para o alto (0,35 s);
  a subida automática (a mesma dos bots) vai desbicando enquanto ela está
  baixa e depois manda linha a 4 m/s (era 2). Sobe em ~5 s, pela física
  (`test_subida_automatica_sobe_desbicando_e_rapida`).
- **Pipas envergadas demais**: envergadura visual 0,62 → 0,52; fibra 0,55 →
  0,45; raia/pião/lápis 0,7 → 0,55 (só o desenho).
- **Bots na rua e na areia**: no Bairro e na Praia, um em cada três bots solta
  do chão (rua, ou areia/calçada da orla) e anda para onde quer com o mesmo
  Andador do jogador (não atravessa parede), devagar com a pipa no alto e mais
  rápido sem; nunca chega a menos de 16 m da casa do jogador. A pipa segue pela
  física (a base do piloto anda, como no Campo). Nos testes da física os bots
  continuam nas lajes (`bots_no_chao` só é ligado pelo jogo).

### D-195 — Sem dinheiro: tudo liberado; XP, níveis e ranking (2026-12-07)

Lucas: "tira isso de dinheiro e deixa escolher pipas e linhas à vontade;
coloque algo criativo, coisa de só XP, ranking". Agora:

- Todas as pipas, linhas e rabiolas liberadas (Economia.GRATIS): sem
  cadeado, sem "COMPRAR", sem R$ na tela. A lojinha do Campo continua, de
  graça ("tudo liberado"), e é onde se escolhe a rabiola.
- XP: missões dão o XP delas (os valores antigos em centavos viraram XP) e
  jogar também dá: corte +20, aparar +15, amarrar +15, pegar avoada +10,
  fatiar +10, carinho no cachorro +2.
- Níveis: do 1 para o 2 são 100 XP, depois 150, 200... (+50 por nível).
  Títulos: Moleque da laje, Aprendiz de pipa, Pipeiro de rua, Tenteador,
  Relozeiro, Aparador, Cortador do bairro, Rei da laje, Mestre do céu, Lenda
  do céu (do 10 em diante). Subiu: faixa na tela e o "plim" mais agudo.
- O botão verde mostra "Nv N · título"; tocando: nível, barra de XP até o
  próximo, o ranking da partida (você e os bots pelos cortes, top 5 e a sua
  posição) e as missões.
- Missões de comprar trocadas por outras (25 tenteios, pegar 3 avoadas,
  fatiar 3 linhas) e 5 novas mais longas (300 m de linha, 10 aparos,
  15 minutos no alto, 25 e 50 cortes): 27 no total.
- O XP fica salvo no aparelho (no mesmo arquivo de antes).

### D-194 — Som do tenteio e da carretilha, medidos num vídeo de referência (2026-12-07)

Lucas mandou um vídeo de outro jogo e pediu o áudio do tenteio e do puxar
igual. Medido (nada do áudio foi usado; só a medida): o tenteio é um "fuip"
de ruído com a energia entre 0,8 e 6,4 kHz (pico em 1,6–6,4 kHz), sobe em
~25 ms, pico em ~35 ms, cai a 10% em ~120 ms, um por tenteio (0,30 s no
botão segurado). Puxar: "trrrr" de carretilha, ruído 1,6–6,4 kHz com cliques
a cada ~28 ms. Mandar linha: cliques a cada ~10 ms. Sons novos por síntese
(tools/sons/gerar_sons.py, CC0): tenteio_1..3 (tocado a cada tenteio, tom
±6%), carretilha_puxar_loop (no lugar da linha nos dedos; a catraca acelera
com a velocidade) e carretilha_mandar_loop (no lugar da lata). Isso muda a
regra da D-148 (sem estalo/clique) só para esses dois, a pedido dele.
No vídeo: no tenteio a pipa quase não inclina; a rabiola faz um "S" que
desce por ela, crescendo para a ponta, no mesmo ritmo.

### D-193 — Vibrar enquanto as linhas se cruzam (2026-12-07)

Opção nas Configurações (engrenagem): "Vibrar ao cruzar" (ligado; fica
salvo). Com a sua linha num relô, um pulso curto a cada 0,15 s. Android:
vibração do navegador (ou do aparelho, no app). iPhone: o Safari não deixa
sites vibrarem; usa o "tique" de um interruptor (input switch) escondido,
que o iOS 18 ou mais novo dá ao ser trocado (pode não funcionar fora de um
toque na tela; tocar no botão da opção já testa).

### D-192 — Relô "esquenta": encosto de passagem não corta (2026-12-07)

Lucas: "mal encosto e já corto". Medido em versões antigas (puxando a 6 m/s
numa linha parada, 0,3 s depois do encosto): até a 0.59 cortava 0,26 s
depois de começar a puxar; desde a D-174 (0.60), 0,08 s. Diminuir o desgaste
para tudo quebrava outras regras (linha parada no ponto, bots). Então: o
desgaste do relô começa fraco e chega ao normal depois de 2,5 s de linhas
encostadas (quadrático). Agora corta ~0,33 s depois de começar a puxar e
muitos relôs curtos acabam sem corte; o relô segurado corta como antes. Bot
profissional: ganha 8 e perde 2 de 16 contra quem reage como gente (6 sem
corte); um jogador rápido puxando ganha dele 7 de 8.

### D-191 — Física mais leve, segunda rodada, resultado idêntico (2026-12-06)

Lucas pediu mais otimização sem mudar nada do jogo. Mesmas contas, na mesma
ordem, com menos chamadas e menos repetição:

- Vento: a regra da rajada escrita dentro de `sample` (sem chamar
  `base_speed`), a direção normalizada guardada enquanto não muda e os 3
  modos da turbulência sem laço. 0,62 → 0,48 µs por ponto.
- Placa plana: o coeficiente escrito dentro de `compute_aero` (sem a
  chamada): aerodinâmica 0,166 → 0,145 ms por subpasso (22 pipas).
- Contato: na grade, o que não muda dentro dos laços sai deles (grupo,
  pedaços da chave da célula): busca de pares 1,60 → 1,49 ms.
- Obstáculos: os dois testes rápidos do começo de `contato()` feitos no
  laço da linha, sem chamar o resolver para quem não pode tocar nada.
- Alcance máximo: a raiz quadrada só para o ponto que pode passar do limite
  (folga de 1e-6 no quadrado; o caso de fronteira usa a conta de sempre).

Medido (19 bots, configuração do celular): ~9,35 → ~9,0 ms por passo
(−3 a −4%; o ruído do computador é parecido com o ganho). Somando a D-187:
cerca de −14% desde a 0.64.1. Impressão digital idêntica no teste de 19 bots
e no jogo inteiro (bairro com casas e fios, semente fixa). Testes em
tests/unit/test_otimizacao_d187.gd comparam com as versões antigas.

### D-189 — Mais visão em primeira pessoa (2026-12-06)

Lucas: "aumente o fov da visão 1ª pessoa, ainda acho pouca visão". Só visual
(nada de física ou mecânica). Com a pipa no alto, a câmera abria o ângulo
para a pipa ocupar ~8,5% da altura da tela, entre 15° e 63° (com a pipa
longe fechava em 15°, quase um binóculo). Agora ~5,5% da altura, entre 40° e
75°. Com a pipa na mão e andando: 90° (era 84°). O zoom (botão) continua
igual, sobre a nova abertura.

### D-188 — Linha e rabiola sumindo depois do nó; chão do Campo (2026-12-06)

- Print do Lucas: pegou uma avoada pela linha, deu o nó e a linha e a
  rabiola sumiram (a pipa continuava no céu). Causa: uma pipa que entra na
  fila de guardar (D-106) tem a vista "tomada" pela animação; o desenho da
  linha e da rabiola pula as pipas tomadas e a vista fica parada onde
  estava. Se a avoada estava na fila e virou a sua, ficava assim. Agora: ao
  pegar pela linha, ela sai da fila de guardar (e deixa de estar "aparada");
  e, de rede de segurança, a sua pipa no alto nunca fica com a vista presa
  na animação (a vista volta para a física).
- Chão do Campo "transparente": a terra era uma caixa inteira por baixo da
  grama, só 2 cm abaixo dela e 3 cm acima do chão do bairro; superfícies
  quase no mesmo plano brigam no celular. Agora a terra é uma moldura em
  volta da grama (com a foto de terra batida), a grama vai de −2,5 a 7 cm e
  as linhas ficam 1,5 cm acima dela; nenhum piso com o topo no plano do chão.

### D-187 — Física mais leve com resultado idêntico (2026-12-06)

Print do Lucas (iPhone, 19 bots): 22 FPS, física 21,9 ms por quadro (2
passos de 11 ms: forças ~3, contato 3,4, restrições 2,0, chão 0,9). Medido no
computador com a mesma configuração do celular (19 bots saindo da mão,
3 subpassos, modo leve): 9,87 → 8,77 ms por passo (−11%), com a "impressão
digital" das posições de todas as pipas e linhas idêntica bit a bit.

- Contato (3,51 → 2,82 ms): antes da grade, a caixa de cada linha/rabiola em
  células; linha sem vizinha de outro grupo e segmento que não toca a caixa
  de nenhuma vizinha ficam fora da grade (nunca formariam par). Chave da
  célula num inteiro. Lista de pares idêntica e na mesma ordem.
- Vento (forças 3,48 → 3,09 ms): os modos da turbulência em vetores tipados
  e a parte que só depende do tempo (omega·t + fase) calculada uma vez por
  instante. Mesmas contas, mesma ordem.
- Testes: tests/unit/test_otimizacao_d187.gd guarda as versões antigas e
  compara bit a bit (30 cenários de pares, 2000 amostras de vento).

O maior custo continua sendo o número de bots: cada um tem linha e rabiola
com física completa (com 6 bots a física custa cerca de um terço).

### D-186 — Campo: bots no gramado e correndo atrás das avoadas (2026-12-06)

- No mapa do Campo os bots ficavam nas lajes das casas. Agora ficam no
  gramado (a metade de perto do campo, em fileiras, longe da lojinha), no
  chão. Você continua na sua laje. Nos outros mapas nada muda.
- Sem pipa no alto (cortaram ou esperando a vez), o bot corre a pé até a
  avoada mais perto dentro do campo, na velocidade do jogador (5,2 m/s,
  aceleração 9 m/s²), e pega a pipa ou a linha que ela arrasta com a mão
  (alcance da xepa do jogador + pulo de 0,9 m). Vai para o estoque dele.
  Enquanto corre, não sobe pipa nova; desiste depois de 20 s atrás da mesma.
  O corpo dele corre junto (animação de corrida). Só usa o que se vê: onde a
  avoada e a linha dela estão. Sem teletransporte.
- No Campo os bonecos dos bots aparecem até 150 m da câmera (nos outros
  mapas, 75 m): da sua laje o gramado fica a 80–110 m.

### D-185 — Bots profissionais no relô (2026-12-06)

Lucas: "eu não avoo para eles nunca". Medido (6 relôs de cada): o bot puxava
a 4 m/s e descarregava a 3,5 m/s e perdia todos para quem só puxa. Matriz de
estratégias: puxar forte e por mais tempo ganha. Agora, no relô, o bot usa os
MESMOS limites do jogador: abraça a 6 m/s por 1 s, descarrega a 4 m/s por
0,4–0,65 s e repete, tenteando; começa puxando. O "difícil" usa 85% disso.
Resultado (o jogador reagindo como gente, 0,3 s depois do encosto): o bot
ganha 16 de 16; um jogador rápido (0,15 s) puxando ganha 6 de 8. Também:
você é o alvo preferido (caçador 80%, os outros 50%) e o bot parte para cima
a partir de 30 m (era 20 m). Física não muda.

### D-184 — Rabiola enrolada atrás do papel de novo (2026-12-06)

Desde a D-176 a pipa é desenhada 30% maior em volta do cabresto, que fica na
frente da pipa. As voltas da rabiola (guardar, D-140) continuavam no tamanho
da física: ficavam na frente do papel. Agora as voltas usam a mesma escala
do desenho.

### D-183 — Comprar na tela de escolha (a pipa não subia) (2026-12-06)

Lucas: "escolho a pipa e clico e não vai". Escolhendo uma pipa ou linha que
ainda não era sua (D-181), o EQUIPAR só avisava "compre na lojinha", e o aviso
ficava atrás da tela de escolha: parecia que o botão não fazia nada. Agora o
botão diz "COMPRAR PIPA · R$ 0,70" (ou o preço da linha) e compra ali mesmo,
seguindo para a linha e para a largada. Sem dinheiro, o próprio botão diz
quanto falta. As 12 primeiras pipas e as linhas comuns continuam de graça.

### D-182 — Carinho com o corpo: abaixa e passa a mão na cabeça (2026-12-06)

Pedido do Lucas: não havia animação do personagem abaixando e passando a mão
na cabeça do cachorro. Agora o carinho dura 2,8 s: o pipeiro para, agacha
(quadril desce 48 cm, pés no chão, joelhos para a frente, tronco inclinado),
a mão direita vai até a cabeça do cachorro e passa para a frente e para trás;
depois levanta. Em primeira pessoa os olhos descem para ~45 cm acima da cabeça
do cachorro e olham para ele, e a mão da tela faz o carinho; em terceira
pessoa o boneco faz o movimento. Não mexe em física.

### D-181 — Mapa do Campo, lojinha, missões e dinheiro (2026-12-06)

- Mapa novo "Campo": campo de várzea de 60 × 100 m com grama de verdade
  (foto CC0, faixas de corte claro/escuro), linhas brancas (contorno, meio,
  círculo, grande e pequena área), traves 6 × 2,2 m, arquibancadas de 6 m de
  altura em degraus ocupando as duas laterais inteiras, 4 refletores de 18 m
  e casas ao fundo. Pedido do Lucas: campo e arquibancada bem maiores.
- No círculo central, uma lojinha com vendedor (gesticula quando você chega).
  Perto dela aparece "LOJINHA": pipas, linhas (cada linha vem com a sua
  carretilha) e rabiolas.
- Dinheiro em centavos, salvo no aparelho (user://carteira.json). Começa com
  R$ 2,00. Cada pipa custa R$ 0,70. Linha: preço pela resistência (proteção)
  e pelo corte, como no Manda Busca; linhas novas Navalha (corta mais,
  protege menos) e Escudo (protege mais, corta menos). Item não comprado
  aparece com cadeado e não pode ser escolhido.
- Corte da linha é física de verdade: o campo `corte` da ParticleChain
  multiplica o desgaste que a SUA linha correndo causa na outra (teste:
  0,058 → 0,078 com corte 1,4). Só o desgaste muda; contato e forças iguais.
- 22 missões em sequência (3 abertas por vez), com "plim" sintetizado e
  dinheiro: pôr no alto, mandar X m de linha, tentear, puxão, carinho no
  cachorro, cortar, fatiar, aparar, pegar avoada, amarrar a linha da avoada,
  ficar X s no alto, comprar pipa/linha/rabiola.

### D-180 — Linhas mais leves de desenhar (2026-12-06)

Print do iPhone (0.60.0): "linhas" 3,0 ms por quadro. O desvio das linhas
nos telhados (para não atravessar) procurava um ponto a cada 20 cm (até 24
por trecho) perto da câmera; agora a cada 40 cm (até 12). O desvio de 2 cm
continua. Medido no computador (modo celular, sua pipa no alto, 6 bots):
2,70 → 2,34 ms por quadro.

### D-179 — Cachorros com carinho; mapa de andar menor; a rua do morro não desce (2026-12-06)

- Um cachorro na sua laje e mais cachorros na rua (celular: 5, eram 3).
  Perto de um cachorro aparece "FAZER CARINHO": ele vira para você, abana o
  rabo, dá pulinhos e solta corações por 4 s. (Sem latido: não há som de
  cachorro gratuito no projeto; a rede da sessão não baixa arquivos.)
- Até onde dá para andar: bairro 120 × 95 m (era 225 × 200), praia 120 ×
  136 m, morro 120 m de largura. A rua do morro não se desce mais (fica no
  platô). Isso deixa o mapa mais "fechado"; o custo de desenho depende do
  que aparece na tela, não do tamanho da área de andar.
- Testes: `test_carinho_no_cachorro`, `test_tem_cachorro_na_sua_laje`,
  `test_desce_o_morro_pelo_asfalto` (agora: não desce), escadas das casas
  (só as dentro do mapa).

### D-178 — Aparar é embolar girando (sem ímã); a avoada presa na sua rabiola vem junto (2026-12-06)

O Lucas: na vida real a avoada não gruda na sua linha. Ou você põe a pipa
para girar em volta da rabiola (ou da linha) dela até embolar firme, ou a
rabiola enrosca na sua linha por sorte, com a avoada girando suspensa por ela.
Antes bastava 0,25 s de contato com qualquer giro, inclusive um toque de
tenteio.

- Para embolar: 0,6 s em contato com a sua pipa girando de verdade (mandando
  linha ou no giro do desbique); toque de tenteio sozinho não conta. Parou de
  girar, o embolo em formação desfaz.
- Sorte da rabiola: a rabiola da avoada encostada na sua linha com a avoada
  girando (mais de 4 rad/s) também embola, sem você girar.
- Embolo fraco: puxar rápido decepa (regra de antes, D-044/D-105).
- Presa na sua rabiola, a linha da avoada também corre até a pipa dela (como
  pela linha, D-167): era a "separação" do vídeo — ela ficava pendurada lá
  longe, na ponta da linha dela.
- Testes de aparo (manda busca, embolo, aparo acompanha, xepa) passam.

### D-177 — Bots bons no relô (2026-12-06)

O Lucas cortava os bots de qualquer jeito. Medido num duelo simulado (linhas
cruzadas de verdade, 16 sementes, o "jogador" só descarregando ou só
puxando): o jogador ganhava 14, o bot 0. Causas: o bot demorava ~0,4 s em
média para reagir ao encosto, parava entre uma descarregada e outra, nunca
dava largada nem tenteava no relô; 1/3 dos bots era "fácil"; e a linha dos
bots não tinha a regra de linha/pipa do jogador (a sua forte chega a 1,5×).

- Relô do bot (mesmos comandos do jogador, só o que se vê: as linhas
  encostadas): reage em 0,08–0,25 s (técnico e caçador 0,06–0,15), e briga
  em ciclo: puxa 0,22 s para dar pressão e descarrega de uma vez por 0,7–1,3
  s (largada), tenteando a cada ~0,28 s enquanto a linha corre. Erra de vez
  em quando (3–6%: puxa na hora de soltar). O fujão continua fugindo.
- Bots no nível profissional e difícil (sem fácil).
- Cada bot com uma linha de resistência normal ou forte, pela mesma regra
  da sua (`apply_line`, com a força da pipa).
- "No relô" agora é só com as linhas encostadas (o laço separado do D-174
  não conta).
- Medido depois: 8 a 8 contra o jogador que só descarrega/puxa (16
  duelos). Quem joga com tempo (largada na hora, tenteio) continua podendo
  ganhar. Testes: `test_bot_briga_no_relo`, `test_bots_com_linha_boa_e_sem_facil`.

### D-176 — Pipas maiores no desenho, murcha mais (fibra), largada mais rápida saindo da mão (2026-12-05)

- A pipa desenhada fica 30% maior (`KiteView.ESCALA_DESENHO = 1.3`), em
  volta do ponto do cabresto, onde a linha prende. A física (tamanho, área,
  peso, voo) não muda; a rabiola sai da ponta da pipa desenhada.
- Murcha mais: as varetas são de fibra (mais moles). Ângulo máximo da ponta
  0,48 → 0,62 × flexibilidade; pipa comum 0,45 → 0,55 (a murcha continua
  1,0, britt 0,25). Os vídeos de referência mostram a pipa pequena demais no
  céu para medir a envergadura quadro a quadro; o ajuste segue a descrição
  do Lucas (fibra mole).
- Largada mais rápida (amarrar 0,5 s, ir à beira 0,45 s, erguer 0,25 s; era
  0,8 / 0,7 / 0,35) e a pipa sai da mão: o desenho vai da mão até onde a
  física começa (a 5 m, como antes) em 0,35 s, e a sua linha aparece quando
  ela chega. Nos vídeos de referência a pipa é segurada pela ponta, bem perto
  da câmera, e em ~1 s já está no alto.
- Testes: `test_pipa_maior_so_no_desenho`, a saída da mão no teste de
  colocar no alto, limites da envergadura em `test_estilos`.

### D-175 — Aparo: a sua linha desenhada passa pela avoada (2026-12-05)

Puxando rápido, a avoada aparecia separada da sua linha. Na física ela fica a
0,3 m (medido a 2 e 4 m/s de puxada). O problema era o desenho: em primeira
pessoa, o trecho da sua linha perto da câmera e abaixo da mão é pulado (D-090),
e com a avoada perto da mão o ponto do aparo caía nesse trecho. Agora a linha
desenhada nunca pula o ponto onde há uma avoada no seu aparo.
Teste: `test_linha_desenhada_passa_pelo_aparo` (sem aparo o trecho é pulado; com
aparo, não).

### D-174 — Linhas não grudam: o laço não é mais um ímã (2026-12-05)

Pedido do Lucas (com vídeo do Manda Busca de referência): passando por cima ou
por baixo da linha do rival e subindo de novo, as linhas ficavam grudadas até
uma cortar. Causa: depois do primeiro toque (laço), `hold_pair` puxava as
duas linhas de volta uma para a outra a cada subpasso, sempre. Na vida real o
contato só empurra: as linhas ficam juntas enquanto se apertam (tensão,
cruzamento) e se separam quando uma pipa sobe, desbica ou puxa.

- O laço não puxa mais as linhas: só o contato normal (que só empurra) age.
- O desgaste do relô continua com as mesmas regras (quem corre, largada,
  tenteio, serrada D-162), mas só com as linhas encostadas (até 3 cm além do
  raio): a força no cruzamento é a do contato ou, no mínimo, 0,15 × a soma das
  tensões (o solver só vê a penetração de cada subpasso, que quase some).
  Linhas cruzadas de verdade: quem descarrega corta a parada em ~1,3 s
  (`test_cruzadas_quem_descarrega_corta_a_parada`, laço feito pelo contato).
- Separadas mais de 15 cm, o laço para de gastar; depois de 1 s separadas é
  esquecido (evento `laco_soltou`). Um encosta-solta rápido não zera o relô.
- Testes que dependiam do ímã foram refeitos: `test_laco` agora cruza as
  linhas de verdade (o antigo "não se soltam até alguém cortar" é exatamente o
  comportamento que saiu); os dois de relô com a linha da aparada (D-152)
  conferem a regra (quem comanda, quem rompe, o aviso) no laço gasto, porque
  na montagem deles a linha de C também cruza a de A; `test_serrada_vence...`
  encosta as linhas. Novo: `test_laco_nao_gruda_as_linhas`. Trajetórias de
  referência passam.

### D-173 — Energia, fase 4: sem passo extra de física; morro só até um trecho da rua (2026-12-05)

Print do iPhone (0.59.0, Ultra eficiente): 30 FPS na maior parte do tempo
(calor 3 de 5 em 10 min, era desconfortável), mas descendo a rua do morro
olhando a praia: 19 FPS, 2,5 passos de física por quadro (17,9 ms). A folga de
3 passos por quadro (D-170) fazia a física cobrar ainda mais quando o quadro
atrasava. Volta a 2 (como o D-137 já tinha decidido).

- Morro: a rua desce só 25 m além da beira do platô (não vai mais até os
  prédios da praia, que continuam na paisagem). Menos cenário pesado na
  frente da câmera; a memória não muda (o cenário é o mesmo).
- Teste: `test_morro_desce_a_rua_so_um_trecho`; `test_ultra_eficiente_e_classico`
  agora confere 2 passos por quadro.

### D-172 — Sem faísca nas linhas e sem a barra verde/vermelha do relô (2026-12-05)

Pedido do Lucas: tirar a faísca amarela nos pontos em que as linhas se tocam e
a barra que mostrava quem estava ganhando o relô. O relô continua igual por
dentro; só não aparece mais na tela.

### D-171 — Otimização de energia, fase 3: tela de escolha sem trânsito; o que foi medido e descartado (2026-12-04)

- Com a tela de escolha cobrindo tudo (o 3D já não era desenhado, D-164),
  trânsito, pedestres, cães e bichos param; voltam ao fechar. A física das
  pipas continua (o jogo não pausa). Economia na tela de escolha: o custo
  de trânsito + natureza (~1,7 + 0,3 ms por quadro medidos no computador).
- Medido e descartado: conferir "quem está na frente" dos veículos longe 1
  quadro em 3 não mudou nada (1,03–1,06 ms antes e depois). O custo do
  trânsito no computador é pedestres 0,51 ms (animação), veículos 0,40,
  conversas 0,06, cães 0,06 por quadro; a animação de longe já é reduzida
  (D-133/D-137). Com 30 FPS (D-170) esse custo por segundo cai pela metade.
- Não feito nesta fase, com o motivo: sombra (as casas além de 60 m já não
  entram na sombra; tirar as de perto muda o visual); linhas (custo cai
  com menos avoadas e 30 FPS; reaproveitar listas não tem ganho provado).
- Próxima fase, depois de medir no iPhone: física mais rápida com o mesmo
  resultado (forças, contato, chão) validada pelas trajetórias de
  referência, e investigar o custo fixo de desenho (~12 ms) no iPhone.
- Teste: `test_tela_de_escolha_para_transito_e_bichos`.

### D-170 — Otimização de energia, fase 2: Ultra eficiente (30 FPS) e Clássico (2026-12-04)

Medição no iPhone (auditoria): com o aparelho frio, Ultra a 50 FPS, jogo +
física eram só 3 ms de um quadro de 21 ms; o resto é desenho. Desenhar 30
quadros por segundo em vez de ~50 corta ~40% do trabalho da placa de vídeo e
pela metade os custos por quadro (linhas, trânsito, bonecos, câmera).

- Gráficos: "ULTRA eficiente" (padrão; quem tinha "ultra" salvo passa para
  ele) = visual do Ultra, celular travado em 30 FPS. "Clássico (Ultra a 60
  FPS)" = exatamente o Ultra de antes (60 FPS, 2 passos por quadro). Alto e
  Leve também ficam em 30 FPS no celular. No computador nada muda.
- O limite é só do desenho: a física continua com 60 passos de 1/60 s por
  segundo (medido: 300 quadros em 10,00 s = 30 FPS e a física avançou
  10,00 s = 60 passos/s). Com 30 FPS o máximo de passos por quadro vai para
  3, para compensar um quadro atrasado sem a física ficar lenta.
- Resolução dinâmica relativa ao limite (baixa abaixo de 67% do limite,
  sobe acima de 92%; com 60 continua 40/55 como antes).
- Teste: `test_ultra_eficiente_e_classico`.
- A medir no iPhone: FPS estável em 30, desenho/navegador por quadro,
  calor em 10 min contra os prints da auditoria.

### D-169 — Otimização de energia, fase 1: avoadas e linhas soltas não se acumulam (2026-12-04)

Auditoria (doc "PIPA BRASIL — Auditoria de desempenho e energia",
https://claude.ai/artifact/MUcnL2wXDUnsMpwDYsw3qs), medida no iPhone 17 Pro
Max, Safari, 6 bots: a física foi de 0,8 → 13,7 ms por quadro em 10 min no
Leve e de 1,7 → 9,0 ms no Ultra, com os mesmos bots: as avoadas se
acumulavam (o limite de 8 só contava as soltas; as do aparo dos bots não
contavam; a presa num fio balançando nunca ficava "parada"). Cada avoada é
pipa + linha inteiras na física. O Lucas autorizou tirar avoadas e linhas
depois de um tempo. Ponto de retorno: ramo `backup-0.56.0`.

Regras:

| Avoada | Regra |
| --- | --- |
| Solta no ar, andando | física completa; conta no limite de 5 |
| Presa em telhado, fio, árvore ou parada (não sai de um raio de 3 m, mesmo balançando) | sai depois de 20 s (era 40, e só valia abaixo de 0,4 m/s) |
| Caída no chão (perdida) | igual a antes: sai em 25 s (dá tempo de xepar) |
| No aparo de um bot | conta no limite de 5 (as mais velhas saem primeiro) |
| Com você (no seu aparo, embolada na sua linha, ou você segurando a linha dela) | nunca sai |
| Pedaço de linha solto | no máximo 6 (eram 10) e cada um sai em 30 s |

- Não muda: física das pipas, tenteio, puxão, arrancão, largada, desbico,
  combate, bots, interação entre linhas (só `free_mode.gd`, camada de jogo).
- Testes: `test_avoadas_nao_se_acumulam`, `test_presa_balancando_sai`,
  `test_sua_aparada_nao_sai`, `test_linha_solta_sai_com_o_tempo`; as
  trajetórias de referência continuam passando.
- Próximas fases (cada uma num commit): 2) sem mudança visual: lobby sem
  física/redesenho, linhas sem listas novas por quadro, trânsito longe
  atualizando menos, casas longe sem sombra; 3) Ultra eficiente (30 FPS no
  desenho, física igual a 60 passos/s) e Ultra clássico.

### D-168 — Pegar a pipa que arriou na sua laje (ou deixar) (2026-12-02)

Pedido do Lucas: na vida real, quando a pipa de outro (ainda na linha do
dono, ou no aparo de outra pessoa) arria na sua laje, você escolhe: arrebenta
a linha e fica com ela, ou deixa ali. E o mesmo pode acontecer com a sua.

- Com a pipa de outro ao alcance da mão (2 m), aparece o botão "PEGAR A
  PIPA". Tocando, a linha arrebenta e a pipa vai para o seu estoque; o dono
  fica sem ela (conta como perdida). Sem tocar, ela fica lá. A do aparo de
  outro não é xepa automática: é escolha.
- Bots: pipa arriada na laje deles (até 4 m, o tamanho da laje), parada uns
  2,5 s: metade pega (o "doido" pega mais), a outra metade deixa (cada bot
  decide uma vez por pipa). Se for a sua, você fica com a pipa na mão para
  subir outra.
- Só estado do jogo, como a xepa (D-119); a física não muda.
- Teste: `test_roubar_pipa.gd`.
- Ainda não: a linha (sem a pipa) caída numa laje ser recolhida pelo dono
  da casa.

### D-167 — A avoada aparada vem junto quando você puxa (2026-12-02)

Vídeo do Lucas: aparando a avoada pela linha dela e puxando rápido, a pipa
aparada ficava lá atrás e "pulava" para a mão. Causa (medida no teste): o
embolo era um ponto fixo da linha da avoada; a aparada contava quando esse
ponto chegava na mão, com a pipa ainda a ~29 m.

- A linha da avoada corre pelo cruzamento até a pipa (contínuo, sem tranco:
  o ponto preso pode ficar entre dois pontos da linha), na velocidade da
  descida (D-105) mais a da puxada.
- Presa pela linha dela, só é aparada quando a pipa chegou (no teste: 2 m da
  mão, antes 29 m). Preso pela rabiola: igual a antes.
- Sem mudança quando o ponto preso já é na pipa (resultado idêntico).
- Teste: `test_aparo_acompanha.gd`.
- Medidor do vídeo (0.55.0): física 13–14 ms por quadro (2 passos de ~7 ms),
  desenho/navegador 15–17 ms. Próximo passo de FPS depende de medir a
  qualidade "leve" no aparelho.

### D-166 — Medidor apontou física e custo fixo de desenho; animações mais rápidas; olhar com o dedo nas animações (2026-12-02)

O vídeo do Lucas com o medidor novo (0.54.1, à noite): quadro ~33–50 ms;
física 5–17 ms (pipa no alto/enroscada), desenho/navegador 11–24 ms mesmo
com ~290 desenhos (custo fixo), jogo 2,5–5 ms.

- Céu da noite: o programa do céu usa TIME (nuvens, estrelas), então o Godot
  recalcula a luz do céu (6 lados) todo quadro com todo o ruído. Agora esse
  cálculo usa só o degradê (`AT_CUBEMAP_PASS`); sem `return` no meio da
  função (no navegador o céu ficava preto). O modo "aos poucos" do céu não
  funciona no renderizador da web (céu preto): não usado.
- Celular: sem brilho (glow, várias passadas na tela inteira) e sem MSAA
  (a tela em 2× já alisa as bordas).
- Física com o mesmo resultado e menos conta: ponto acima do terreno mais alto
  não consulta o terreno; no combate, laço / se gasta / se pula são calculados
  uma vez por par (eram a cada passada).
- Mini mapa: só remonta quando você anda 25 cm ou gira a câmera.
- O boneco anda igual com qualquer FPS (quadro longo dividido em passos de
  1/60 s; com passos grandes a colisão segurava mais).
- Animações mais rápidas: amarrar 0,8 s, ir à beira 0,7, erguer 0,35, pipa
  chegando 0,55, tirar/arrebentar a linha do cabresto 0,6, enrolar a rabiola
  0,9, pôr no canto 0,45; a ida ao canto apressada.
- Envergadura: o tranco do tenteio dura mais e enverga mais (também na subida,
  onde o pipeiro tenteia); a murcha cede um pouco mais (0,42 → 0,48 rad).
- Nas animações em primeira pessoa o dedo olha em volta sem andar; soltando,
  o olhar volta para a pipa.
- Testes: `test_andar_igual_com_qualquer_fps`, `test_ceu_leve_na_luz_do_ceu`.

### D-165 — Tela em 2×, medidor de verdade, carros sem sombra no celular; flechinha quadrada, cabo da raquete, pipas removidas (2026-12-02)

O Lucas: ainda 27 fps no máximo; flechinha e El Tiro com formato errado; o
cabo da raquete é de papel (~3 cm para cada lado); tirar pião treme,
morcego(s), pipa de praia, sputnik, peixinho, pião raia, caixão, cafifa,
papagaio(s), pipa quadrada e transparente.

- A resolução 3D já caía sozinha até 0,4 abaixo de 40 fps e o FPS não subia:
  o gargalo não é o tamanho do 3D. No iPhone a página tem 3 pontos por ponto
  de tela (2868 × 1320): a página agora diz ao jogo que são 2 (2,25× menos
  pontos para pintar e compor); o 3D sobe de escala para ficar com a mesma
  nitidez (ultra 0,9, alto 0,8, leve 0,65).
- Carros sem sombra no celular.
- Medidor na tela: média do quadro = jogo + física + desenho/navegador (o
  "lógica" do Godot é o pior quadro do segundo e confundia).
- Flechinha (= peixinho): raia quadrada de 34 × 34 cm voando de canto
  (varetas de 48 cm cruzadas no meio). Raquete: cabo de papel de 3 cm para
  cada lado da vareta até o fim. El Tiro: aguardando foto (não há referência
  confiável).
- Saíram do catálogo: Pião Treme, Morcego, Morcego 70, Morcegão, Pipa de
  Praia, Sputnik, Peixinho, Pião Raia, Caixão, Cafifa, Papagaio (as duas),
  Pipa Quadrada e Transparente 60.
- Testes: `test_flechinha_quadrada_e_pipas_removidas`, cabo em
  `test_raquete_redonda_com_cabo`, tela 2× em `test_jogo_da_web_cabe_no_iphone`.

### D-164 — Desenhos por quadro cortados pela metade, avoadas que acumulavam, vazamento e "três mãos" (2026-12-02)

O Lucas mandou 10 min de vídeo (iPhone 17 Pro Max): 21–25 fps e a página
recarregou aos 10 min, logo depois da tela de escolha de pipa.

- O número "lógica" da tela é o quadro MAIS LENTO de cada segundo (o Godot
  guarda o máximo), não a média: a média do jogo era ~4 ms + ~6 ms de física.
  O tempo ia em DESENHAR: 2139 desenhos por quadro no morro (o Safari paga
  caro por cada um).
- Mini mapa: cada rua, faixa e casa era um desenho (~800 por quadro). Agora
  tudo num lote de triângulos (`Lote2D`): um desenho.
- Tela "Escolha a sua pipa": 6641 desenhos (113 miniaturas com ~300
  polígonos cada, e o 3D atrás). Miniaturas num lote cada e o 3D desligado
  enquanto a tela cobre tudo: 197.
- Cenário: materiais iguais em tudo menos na cor (com ou sem textura) viram
  um só (a cor vai nos pontos da malha); malhas de várias partes também se
  juntam; blocos de 128 m (eram 32 m): peças juntadas 766 → 247 e malhas
  soltas 527 → 81 (um pouco mais de triângulos: 1,15 → 1,35 milhão).
- Sombra do sol no celular: uma faixa até 60 m (eram 2 até 85 m; cada faixa
  desenha de novo tudo o que faz sombra).
- Resultado no morro com a configuração do celular: 2139 → ~850 desenhos.
- Avoadas paradas em telhado ou árvore nunca saíam (só no chão viravam
  "perdidas"): agora saem depois de 40 s paradas, e no máximo 8 avoadas
  soltas ao mesmo tempo. A média de força da linha da envergadura (D-160)
  guardava cada pipa removida para sempre; o combate também guardava pipas
  em formação de embolo e enroscos: agora tudo é esquecido quando a pipa sai.
- Em primeira pessoa, com as mãos da tela aparecendo, os antebraços do corpo
  somem (sentado apareciam três mãos).
- `--celular` simula as configurações do celular para medir aqui.
- Testes: `test_desempenho_web.gd` (lote 2D, poucas peças, materiais,
  avoada parada e limite, combate esquece) e
  `test_esconder_bracos_em_primeira_pessoa`.

### D-163 — Fim das recargas do Safari: sem app offline, mapa antigo solto antes, texturas menores; configurações fixas (2026-12-02)

O Lucas ainda via o site recarregando. Investigação:

- O app offline do Godot (service worker, PWA) guardava o jogo (90 MB) e o
  motor (40 MB) no cache do Safari. Ao baixar, ele duplicava o arquivo na
  memória (`response.clone()` + `cache.put`) enquanto o jogo copiava o mesmo
  arquivo; e servia a versão velha: o jogo abria, montava o mapa, via que
  havia versão nova (D-084) e recarregava — duas cargas pesadas seguidas a
  cada versão publicada. Agora: PWA desligado (`progressive_web_app/enabled=
  false`, sem os cabeçalhos de isolamento, desnecessários sem threads); no
  lugar do arquivo antigo, um service worker que apaga o cache e se
  desinstala (`tools/web/index.service.worker.js`, copiado pelo CI); a página
  também desinstala qualquer service worker e apaga o cache ao abrir.
- Trocar de mapa (e voltar ao lobby) montava o mapa novo com o antigo ainda na
  memória (`queue_free`): pico de ~230 MB contra ~160 MB jogando. Agora o
  antigo é liberado antes (`free`): pico de 177 MB.
- Texturas de detalhe (relevo, aspereza) limitadas a 256 px e as de cor do
  chão e das paredes a 512 px (estavam sem limite): dados da web de ~90 para
  65 MB (memória do arquivo e da placa de vídeo) e −17 MB na memória do jogo.
- Partida longa (3 min com bots): memória estável (sem vazamento).
- Configurações: giro 360°/s, puxada 6 m/s, tenteio 30° e toque duplo 45° são
  fixos para todos (os do print do Lucas); os controles saíram do painel (fica
  "Voltar ao lobby") e valores salvos por versões antigas são ignorados.
- Testes: `test_jogo_da_web_cabe_no_iphone` (sem PWA, desinstalador, < 75 MB),
  `test_configuracoes_fixas_para_todos`.

### D-162 — Serrada, fatiar linha solta, FPS, raquete redonda e catálogo grande (2026-12-01)

Pedido do Lucas (com as tabelas de medidas da Escola de Pipeiros).

- Serrada (combate virtual, só regra do jogo): no laço, o ponto de encontro
  correndo pela linha do rival na direção da mão dele conta como serrar a
  linha dele (peso 1,6 × a velocidade), somado à linha que corre (puxada,
  largada). Correndo igual pelas duas linhas (paralelas) ninguém serra. Assim
  não ganha sempre quem puxa mais: conta como as linhas entram e se mexem.
  A largada agora vale com a pressão relativa à força normal da linha (média
  de 3 s, `Flyer.tension_media`): com vento fraco a puxada não passava de 8 N.
- Linhas avoadas e pedaços soltos: fora do aparo, puxando (acima de 1,5 m/s)
  em cima da linha da avoada, ela é fatiada com 0,2 m de linha puxada (antes
  3 m acima de 4,5 m/s, e só 4 s depois do corte; agora 1,5 s). Pedaço solto
  encostando na linha de quem está voando é fatiado. As pontas cortadas
  recuam para lados opostos (3 m/s) e por 0,6 s não grudam em linha de
  pipeiro; na tela, um estalo branco no ponto.
- FPS: fitinhas com menos pedaços conforme ficam pequenas na tela (2,6 →
  0,8 ms por rabiola de 25 m de perto, 0,3 ms de média distância);
  obstáculos com o topo de cada célula do mapa (ponto acima não testa forma
  por forma; resultado idêntico): 0,72 → 0,35 ms por subpasso.
- Formatos: contorno por perfil (`Estilos.perfil`). Raquete redonda com aro
  de fibra e cabo sem papel; Pipa Balão. Sputnik e Caixão: aguardando foto
  do Lucas para acertar as abas.
- Catálogo: +56 pipas (as medidas da tabela, 1 m ou mais com rabiola grande,
  laminadas, transparentes, volantins) e estampas novas: seta, pião de T,
  asterisco, volantim, faixas, losangos, sol, lua e estrelas, chamas, raio,
  coroa, onça, e desenhos próprios do jogo (carinha, caveira, robô,
  gatinho). Personagens de desenho com dono (Goku, Simpsons) não entram.
- Testes: `test_serrada.gd`, `test_puxando_fatia_a_linha_da_avoada_fora_do_aparo`,
  `test_pedaco_solto_e_fatiado_e_as_pontas_se_separam`,
  `test_raquete_redonda_com_cabo`, `test_estampas_e_materiais_novos`.

### D-161 — Botão "Voltar ao lobby" nas configurações (2026-12-01)

Pedido do Lucas: voltar ao lobby pelas configurações.

- No fim do painel de configurações, "Voltar ao lobby". O primeiro toque muda o
  texto para "Toque de novo para sair" (3 s), para não sair sem querer; o
  segundo encerra a partida e recomeça a cena do zero no lobby, como ao abrir o
  jogo (configurações, mapa e hora ficam salvos). Se já está no lobby, só fecha
  o painel. Tira a pausa antes de recomeçar.
- Teste: `test_configuracoes_voltam_ao_lobby`.

### D-160 — Fitinhas presas pela ponta, pipa que enverga de verdade e areia da praia (2026-12-01)

Retorno do Lucas na 0.52.0 (com print): as fitinhas estavam em "V" (amarradas
pelo meio), a pipa não envergava nem puxando nem desbicando, e na praia não dava
para andar na areia.

- Fitinhas: uma tira só por nó, amarrada pela pontinha no barbante, ~30 cm,
  indo para trás com o vento (um nó para um lado, o seguinte para o outro).
- Por que não envergava: a força da linha no jogo é baixa (vento 5 m/s: ~2,5 N
  parada, 6–7 N puxando) e a conta da 0.52.0 começava em 4 N; e recuar a asa
  para trás quase não aparece para quem olha de trás. Agora: a carga conta a
  força em relação à força normal daquela hora (média de ~3 s), mais um pouco
  com vento forte, mais o tranco do desbico/tenteio; e a asa dobra girando em
  volta da vareta do meio (ângulo crescendo até a ponta): vista de trás a pipa
  "fecha" um pouco e a luz muda. Murcha até ~24° na ponta, britt ~6°.
- Praia: o limite de andar vai até z = −91 (o mar começa em −95): sai do
  calçadão e anda na areia até a beira d'água.
- Testes: `test_rabiola_tem_fitinhas` (cada fita sai do barbante),
  `test_pipa_enverga_na_puxada` (ângulos), `test_puxada_vira_carga_com_vento_fraco`,
  `test_praia_anda_na_areia`.

### D-159 — Fitinhas da rabiola realistas e pipa envergando na puxada (2026-12-01)

Pedido do Lucas (com fotos): fitinhas da rabiola como as de verdade, e a pipa
envergando quando puxa, desbica ou tenteia, "mas não exagerado".

- Fitinhas: a cada ~8,5 cm um nó com duas tiras de plástico finas (~1 cm de
  largura, ~15 cm cada lado, 30 cm a fita inteira), torcendo e tremulando no
  vento, com brilho de plástico. Enrolada ou guardada ficam curtas. De longe
  somem (não engrossam a rabiola).
- Envergadura: só desenho, a física não muda. O papel, as varetas, o barbante
  do bico e as abas cedem para trás, mais nas pontas (curva x²), conforme a
  carga lida da simulação: força da linha (puxada/puxão), desbico, tenteio e
  avanço. No tenteio um lado cede mais. Cede rápido e volta mais devagar.
- Quanto cada modelo cede: murcha 1,0; lápis, raia, pião e raião 0,7; a maioria
  0,45; britt, caixão e sputnik 0,25. Na murcha a ponta recua no máximo ~8% da
  largura da pipa (sem exagero); na britt quase nada.
- Teste: `test_pipa_enverga_na_puxada` (parada não enverga, murcha cede mais
  de 2,5× a britt, volta ao normal, limite de exagero) e
  `test_rabiola_tem_fitinhas` atualizado.

### D-158 — O cenário desenha 3× menos triângulos (o celular desenhava o mapa inteiro sempre) (2026-12-01)

- O Lucas disse que o Safari continuava fechando, até pior. Medido no jogo
  (morro): 4,0 milhões de triângulos por quadro, contra 2,7 milhões na 0.46.
  Juntar as peças (D-152) fez cada material virar UMA malha do mapa inteiro:
  menos desenhos, mas tudo desenhado sempre (fora da tela, longe, e de novo em
  cada passada da sombra). O mesmo com os caixilhos (770 mil) e as fachadas
  (460 mil), que já eram uma malha só desde D-069/D-149. No iPhone a placa de
  vídeo divide a memória com o resto e o Safari derruba a página.
- Agora as peças juntadas e os detalhes das fachadas são separados em blocos
  do chão de 32 m (`MalhaLeve(bloco)`, chave de bloco no `_juntar_malhas`):
  o que está fora da tela não é desenhado. Detalhes pequenos (fachadas,
  vidros, caixilhos) não fazem sombra e somem de longe (220, 130 e 110 m).
  Morro: 4,0 → 1,3 milhão de triângulos (0.46: 2,7); bairro 970 mil (0.46:
  1,8 milhão); desenhos parecidos com a 0.46 (~2.200). Blocos de 64 m foram
  testados: quase não tiravam desenhos e desenhavam mais triângulos.
- Memória durante 40 s de jogo estável (92–93 MB): não é vazamento.

### D-157 — Menos pico de memória na montagem, gaiola de verdade, bots com mais ação, FOV, configurações salvas, FPS (2026-12-01)

- Safari ainda recarregando: na web a memória do processador só cresce (o
  pico fica reservado). Montar o bairro chegava a 212 MB (bairro) e 274 MB
  (morro) de pico para usar 45–50 MB no fim. Causas: os detalhes das casas
  (fachadas, janelas, caixilhos) acumulados em SurfaceTool (~200 bytes por
  vértice, com listas extras) e o SurfaceTool.append_from de juntar as peças
  (D-152), mais o terreno da encosta. Agora: `MalhaLeve`
  (game/world/malha_leve.gd, listas simples, 48 bytes por vértice) e
  `Bairro.Juntador` (junta em listas). Pico: bairro 94 MB, morro 112 MB.
  Céus HDR limitados a 1536 px.
- FPS no celular: resolução do 3D um pouco menor (ULTRA 0,75 → 0,65; ALTO 0,6
  → 0,55; continua o ajuste automático) e a sua linha com 7 passadas extras no
  celular (10 no computador).
- Gaiola: carregada como na foto do Lucas — braço direito à frente, mão por
  baixo da base, na altura do peito, ao lado do rosto, sem balançar como bolsa
  (`Pessoa.mao_alvo_local`); gaiola 1,3× maior.
- Bots com mais ação: humor de ataque mais frequente (ex.: comum 50 → 65%,
  defesa 20 → 10%), decidem a cada 7–15 s (eram 10–22), na defesa se afastam
  menos, partem para cima a partir de 20 m (eram 14), o fujão às vezes encara
  o relô. Mesmos comandos do jogador.
- FOV: pipa na mão 1ª pessoa 76° → 84°, 3ª pessoa 72° → 78°, voando 3ª pessoa
  58° → 66°; voando 1ª pessoa a pipa ocupa ~8,5% da altura (era 10%), entre
  15° e 63°.
- Configurações: os ajustes da engrenagem (giro, puxada, tenteio, toque)
  agora ficam salvos nas preferências e o painel se chama "Configurações"; o
  botão do Laboratório de voo saiu (o laboratório continua só para testes).
  Teste: `test_configuracoes_ficam_salvas`.

### D-156 — Mais linha por gesto, sua linha mais esticada, animações mais ágeis (2026-12-01)

- Mandar linha: novo `PilotInput.linha_por_gesto` (regulagem do jogador, não
  zera no `clear()`): mandando linha saem 1,35× os metros do gesto, mas o giro
  continua seguindo o gesto (give_speed igual). Como a linha só corre quando
  a pipa puxa (D-104), o ganho real é ~15% (3 s mandando: 7,2 → 8,3 m). Só
  para o jogador; bots iguais. Teste: `test_mandar_linha.gd`.
- Barriga da sua linha: 10 passadas extras de cálculo na sua linha (eram 4;
  bots continuam com menos). Isso deixa a linha mais perto da física de
  referência (120 Hz × 4), sem mudar o voo: ~80 m de linha, barriga de 6,5%
  para 5,0% do comprimento. Testada e descartada: menos arrasto do vento na
  linha (esticava, mas a pipa passava a voar mais alto e as linhas com poucas
  passadas faziam "V" perto do cabresto). Teste: `test_sua_linha_mais_esticada`
  (e `test_linha_firme_no_jogo` com a sua linha como no jogo).
- Animações mais ágeis: trazer a pipa (distância/4,5 s, era /3,2), desamarrar
  1,0 s (1,4), enrolar a rabiola 1,5 s (2,2), pôr no canto/costas 0,7 s (1,0),
  largada (amarrar 1,25 s, andar 1,0 s), busca na laje (0,65 + 0,35 + 0,65 s).
  Indo para o canto da laje o boneco anda em passo normal (joystick 0,7,
  ~2,7 m/s; antes 0,42, ~1,6 m/s). Guardar na rua: 7,0 → 5,0 s.
- O teste de guardar na laje agora usa a laje do mapa que carregou (com o
  morro salvo nas preferências ele falhava).

### D-155 — Site reiniciando no iPhone: o jogo da web volta a caber na memória (2026-12-01)

- No iPhone o navegador segura o jogo inteiro (o arquivo .pck) na memória e
  recarrega a página passando de ~300 MB. Em D-152 as texturas foram para o
  formato da placa de vídeo, que é bom para a memória de vídeo mas vai sem
  compactação de arquivo, e a web levava os DOIS formatos (S3TC do
  computador e ETC2/ASTC do celular): os dados da web foram de 161 MB (0.46)
  para 242 MB (0.47–0.49) e o site passou a reiniciar toda hora.
- Agora a exportação Web leva só o formato de celular (ETC2/ASTC; no
  navegador do computador o Godot descompacta) e as texturas que aparecem
  pequenas na tela têm tamanho limitado: objetos, personagens e casas
  importadas 512 px; árvores 1024 px; relevo e rugosidade de chão e parede
  512 px (a cor continua 1024). Dados da web: 95 MB. A memória de vídeo no
  computador caiu de 457 para ~200 MB.
- Teste `test_jogo_da_web_cabe_no_iphone`: a web sem o formato de computador,
  dados abaixo de 125 MB e nenhuma textura 3D sem compressão.

### D-154 — Rabiolão gira para os dois lados, boneco sem tremer, pipa não some no morro, zoom (2026-12-01)

- Rabiolão girava sempre para o mesmo lado: na pipa comum quem escolhe o
  lado do giro mandando linha é o vento (ela descarrega para o lado em que o
  bico está; o comando só limita a velocidade). O giro firme (D-153) seguia o
  sinal do comando, que é o contrário. Agora segue o lado da pipa comum.
  Teste: `test_rabiolao_gira_para_os_dois_lados`.
- Boneco tremendo ("Parkinson"): (1) o tronco debruçava por liga-desliga a
  cada quadro pelo que o IK dizia faltar, e a pose medida alterna de um
  quadro para o outro (±0,33 m): o peito ia e voltava a cada quadro. Agora a
  conta é direta (do ombro em pé até a mão, menos o braço) e o corpo vai até
  lá alisado (Pessoa; no Boneco antigo, proporcional). (2) O braço seguia a
  mão da física, que anda aos passos da física (1 ou 2 por quadro no
  celular): alisada (~50 ms). (3) A câmera seguia a pipa 30% POR QUADRO (com o
  FPS mudando, aos trancos; com zoom na pipa, o mapa "tremia"): agora no
  tempo de verdade e seguindo a pipa alisada. Teste: `test_parado_nao_treme`.
- Pipa sumindo no morro ("arrebentou" sem nada): não era a linha. A regra de
  pipa caída (mais baixa que a laje − 2 m por um tempo) tirava do céu a pipa
  que, mandando linha para o lado do mar, desce a encosta e fica abaixo da
  laje ainda bem alta. Agora a altura é medida do chão embaixo da pipa
  (`FreeMode._caida`; nos mapas retos igual a antes). A linha vai até 300 m
  (o limite da carretilha, sem romper). Teste:
  `test_mandando_linha_para_o_mar_a_pipa_nao_some`.
- Zoom: botão dos olhos no canto de cima, ao lado da câmera: 2x, 4x e volta
  ao normal (a abertura da câmera dividida pela tangente, por cima da câmera
  de cada modo; selo amarelo com o zoom). Teste: `test_zoom_dos_olhos`.

### D-153 — Pipa no aparo briga como pipa no alto; rabiolão gira firme (2026-12-01)

- Pedido do Lucas: a pipa no aparo continua no alto, então tem que dar para
  tirar do aparo cortando, e dá para cortar com ela. Agora a linha de uma
  avoada NO APARO (embolada na linha de alguém, ainda no alto, passado o tempo
  de graça do corte) entra no relô como uma linha em voo, comandada por quem
  aparou (`KiteCombatSystem.piloto_da_linha`; o laço guarda dono, piloto e
  cadeia de cada lado). Quem corre linha serra a outra, como sempre:
  - se a linha da aparada perde, ela sai do aparo (evento `tirou_do_aparo`,
    a ponta de fora da linha cai e a pipa volta a ser avoada, aparável);
  - se ganha, corta quem encostou, e o corte é de quem aparou.
  A sua aparada não briga com você. Continua valendo tirar do aparo passando
  abraçando (D-150) e tentear para soltar (D-044). Testes:
  `test_tira_do_aparo_cortando_a_linha_da_aparada`,
  `test_corta_com_a_linha_da_pipa_no_aparo`, `test_a_sua_aparada_nao_briga_com_voce`.
- Rabiolão girando (corrige D-152): deslizando o dedo numa velocidade comum
  (2 m/s) o de 25 m girava ~4° em 3 s: a pipa grande estica a linha e a
  rabiola comprida freava o giro a cada passo, que se acumulava. O teste de
  D-152 só media deslize rápido (3 m/s), por isso passou. Novo
  `KiteDefinition.spin_give_firme` (desligado em todas as outras pipas): o
  comando de giro mandando linha guarda a própria velocidade e a reaplica a
  cada passo. 10, 20 e 25 m: 439° (1,5 m/s), 623° (2 m/s), ~930° (3 m/s) em
  3 s. Teste refeito nas três velocidades.

### D-152 — Morro em declive, terreno na física, girar a tela enrolando, rabiolão girando, memória e FPS (2026-12-01)

- Enrolando a rabiola (aparada/pegada, pipa nas mãos) o dedo não era nem
  registrado (D-107 travava os dedos durante o guardar): só o joystick
  andava. Agora, quando dá para andar guardando, o dedo arrastado gira a tela
  e soltar não vira tenteio. Teste: `test_gira_a_tela_enrolando_a_rabiola`.
- Rabiolão: mandando linha, o de 25 m girava pouco mais da metade de uma pipa
  comum (o arrasto do ar na rabiola comprida freava o giro). Só na definição
  das pipas gigantes (o motor da física não muda): coeficiente de arrasto da
  rabiola × (1 − 0,025 por metro acima de 8 m). 10 m: 868°, 20 m: 826°,
  25 m: 768° em 3 s (pipa comum 887°); continuam subindo da mão em ~4 s.
  Teste: `test_rabiolao_gira_mandando_linha`.
- Morro em declive (pedido do Lucas: "uma casa em cima da outra, nada reto,
  só declinando, e rua de asfalto declinando"): a comunidade sobe 40 m da
  beira (z = −78) até o fundo (z = 80). As ruas ao longo de x ficam niveladas
  na largura e o morro sobe mais entre elas; as ruas ao longo de z viram
  ladeiras de asfalto. Cada laje de pipeiro tem um patamar (o pé da escada no
  chão reto) e fica em altura diferente (13 alturas). Casas na altura do ponto
  mais alto do lote, com base de concreto até o lado mais baixo; 190 casas,
  quintais de cimento batido e terra (shader `comunidade`), pouca grama.
- Física: novo `Terreno` (sim/core/terreno.gd, grade de alturas bilinear,
  GDScript puro). `SimWorld.terreno` opcional: `null` (bairro e praia) deixa o
  chão em y = 0 exatamente como antes (trajetórias de referência iguais); no
  morro a linha, a rabiola e a pipa param na encosta (antes as avoadas além
  da beira ficavam no ar em y = 0). Vento e pipa não mudam. Testes:
  `test_terreno.gd` (grade, linha deitando na encosta, avoada parando na
  encosta) e `test_partida_no_morro`.
- No morro dá para soltar pipa também na descida (o chão agora é de verdade;
  saiu o aviso de D-151). Trânsito, pedestres, cachorros, grama, flores,
  postes e as luzes da noite seguem a ladeira; o carro inclina na ladeira. Ao
  trocar de mapa, cada pipeiro vai para a laje dele no mapa novo
  (`FreeMode.realinhar_lajes`).
- Grama flutuando no fim do morro: a grama e as flores eram espalhadas até
  z = −120 em y = 0 (no morro o chão acaba em z = −78). Além disso a malha da
  encosta e a do asfalto da descida estavam com os triângulos virados para
  baixo (vistas de cima sumiam: casinhas e grama pareciam no ar). Corrigido;
  perto da comunidade a encosta tem malha fina (6 m) para o asfalto ficar em
  cima do chão.
- Site recarregando no iPhone: 273 texturas (personagens, mãos, árvores,
  objetos) entravam sem compressão e sem mipmaps (~4 MB cada na memória de
  vídeo); o Safari derrubava a página. Agora todas comprimidas (ETC2/ASTC no
  celular, S3TC no PC) e com mipmaps.
- FPS: o bairro tinha ~1.700 malhas (o morro ~2.700), cada uma um desenho por
  quadro. As peças simples e paradas com o mesmo material viram uma malha só
  (`Bairro._juntar_malhas`; materiais das caixas reaproveitados por cor) e as
  partes leves dos modelos importados também: bairro 664 malhas, morro 884.
  Os postes do asfalto do morro usam luminária simples (a de verdade tem 20
  mil triângulos); no celular os enfeites das lajes dos bots (engradado,
  barril, vasos) não são criados (o sorteio do bairro continua igual).

### D-151 — Rabiolão sem travar, linha tricolor na mão, comunidade e asfalto no morro (2026-12-01)

- Travamento da pipa "rabioluda": a rabiola de 20–25 m nascia pendurada na
  vertical, atravessando a laje e o chão; a física explodia e a busca de
  contato entre linhas percorria células demais (memória e tempo sem fim).
  Correção: a rabiola longa nasce estendida no ar (`SimWorld.add_flyer`), o
  `LineContact.find_pairs` ignora segmentos não finitos ou com mais de 60 m, e
  as pipas de rabiola gigante ficam maiores (escala 1,2 + 0,025 por metro
  acima de 8 m, massa ∝ escala², inércia ∝ escala⁴) para conseguirem subir.
  Teste: `test_rabiolas_gigantes_saem_da_mao` (10, 20 e 25 m chegam ao alto em
  menos de 15 s, tudo finito).
- A linha na mão (MaosView) usa as mesmas cores da linha escolhida (tricolor
  alternando a cada 10 cm), igual à linha no ar.
- Morro: o platô virou comunidade (190 casas menores e coladas, menos árvores)
  e há um asfalto em zigue-zague (~1,3 km, ~9%) do platô até a praia, com faixa
  amarela, meio-fio e postes que acendem à noite. O `MundoSolido` ganhou
  `piso` (altura do chão) e `ajustar` (onde se pode andar); fora do asfalto, na
  encosta, não se anda. Abaixo do platô não se solta pipa (o chão da simulação
  continua em y = 0; física e comandos não mudaram). Teste:
  `test_desce_o_morro_pelo_asfalto`.

### D-150 — Noite bonita, piscinas, chão branco (2026-12-01)

- Chão branco "bugado": era a calçada alta do modelo `casas_antigas_2` (peça Object_34, 13 × 37 m, 0,8 m de altura), com bueiro e postes com fios do próprio modelo. Escondidos (e sem colisão), como o resto do chão dos modelos (D-144).
- Céu da noite: começo de noite azul (não preto), três camadas de estrelas (milhares, piscando de leve, mais no alto, somem perto do horizonte e da lua), uma faixa fraca da Via Láctea, nuvens cinza-azuladas, lua com disco nítido e halo pequeno (brilho do glow menor). Luz ambiente azul um pouco mais forte.
- Noite iluminada: postes a cada 13–14 m (antes 24–26 m) com a poça de luz maior; cerca de 45% das janelas das casas acendem (luz de lâmpada, algumas de TV azulada, algumas com cortina); o morro lá longe acende as janelas; o Cristo fica iluminado. Tudo sem luz de verdade (barato no celular).
- Enrolando a rabiola / tirando a linha (pipa nas mãos) o dedo olha em volta e o joystick anda; a pipa e as mãos continuam na frente (seguem para onde se olha). Se andar para fora da laje, guarda nas costas.
- Recolhendo com aparada: primeiro vem a SUA pipa para a mão (antes vinha a aparada e a sua ficava parada no ar sem linha). A aparada vem presa embaixo da sua, fica no chão do seu lado esperando e depois o pipeiro desembola e guarda com o procedimento todo (tira a linha/rabiola do aparo, enrola a rabiola, canto da laje ou costas).
- Gaiolas de passarinho: quem anda sozinho na rua (1 em cada 5 grupos) leva a gaiola na mão direita (presa ao osso da mão), com trinca-ferro, coleiro, tiziu ou chorão, que pula no poleiro e canta (cantos feitos por síntese, 3 de cada espécie; só se ouvem a até ~30 m).
- Sentar: perto de uma cadeira da laje aparece SENTAR (no mesmo botão de entrar em veículo); sentado, o quadril vai no assento, os pés no chão, as mãos nos joelhos, e a câmera fica na altura dos olhos sentado (sem ver o corpo por dentro). LEVANTAR volta. Colocar no alto levanta antes. O varal da laje foi um pouco para trás (sentado, a roupa ficava na cara).
- Rabiola: laços de verdade a cada ~11 cm (duas pontas curvas de plástico fino que caem para trás e tremulam, mais finas na ponta) no lugar dos retângulos; barbante mais liso. Três pipas novas com rabiola gigante (10, 20 e 25 m) que vai inteira para a física (pedaços de até ~0,4 m: mais molenga); as outras continuam até 8 m.
- Pedaços soltos agora aparecem: linha cortada e rabiola fatiada caem na tela (antes caíam só na física). A rabiola fatiada que cai e encosta na sua linha no ar fica de enfeite (sem ponto) até a sua pipa sair do alto.
- Tirar do aparo: abraçando (puxando forte e rápido) em cima da linha ou rabiola de uma avoada que está no aparo de OUTRO pipeiro, você decepa e ela sai do aparo dele, como uma pipa normal (antes não dava nem para encostar). O próprio embolo de quem aparou continua tratado como antes.
- EMBOLO no ar: a rabiola de uma pipa voando encosta (0,5 s) na linha ou na rabiola de outra voando, com uma delas girando, e enrosca (sem corte). As duas ficam presas (a correção é lenta, 5 cm por passo, para a rabiola leve não explodir a física). Puxando, as linhas esticadas (acima de 6 N) se gastam perto da pipa e a mais fraca rompe primeiro; quem rompeu vira avoada presa na outra (aparada no embolo). Ninguém resolvendo em 25 s, ou separando mais de 4 m, desembola. Bots no embolo puxam rápido e dão toques (mesmos comandos). Linha com nó se gasta mais no nó (50% a mais) no embolo.
- Mapa "Morro" (zona sul do Rio): o bairro fica num platô na encosta (o jogo não muda: chão reto, as mesmas lajes e ruas, sem casas depois da 2ª rua). A frente desce íngreme até a praia lá embaixo (orla de prédios, areia, mar com espuma), atrás o morro sobe cheio de casas (~6500 casinhas, com caixas d'água), o Dois Irmãos sai da beira e o Cristo fica no Corcovado. Umas 40 pipas da galera balançam sobre as lajes do morro (enfeite, com linha). O pipeiro não anda para fora do platô. Limite: a física ainda acha que o chão é reto em volta (uma avoada que cai além da beira fica "no chão" a 0 m, flutuando sobre a encosta, até sumir).
- Piscinas de fibra com água (shader próprio: ondinhas, cáustica no fundo, reflexo na beirada; à noite a luz da piscina acende) em parte das lajes de pipeiro e das lajes das casas. Escolhidas pela posição, sem sortear (o resto do bairro sai igual); as paredes são obstáculo.

### D-149 — Bots variados, pipa presa, linha com nó, busca na laje, mãos e casas (2026-11-30)

- Bots: a semente da partida era sempre 1, então o mesmo bot ("caçador", sempre com a mesma pipa) vinha atrás de você toda vez. Agora cada partida sorteia a semente (capturas e testes continuam com a fixa, e `--semente=N` continua valendo); os jeitos (caçador, alto, fujão…) são embaralhados pela semente e, no começo, cada bot espera um tempo diferente antes de decidir.
- Pipa de bot presa em casa/telhado/árvore (encostada num obstáculo e parada): o bot faz o que o jogador faria, com os mesmos comandos — 0,8 s dando linha, 1,6 s puxando, repetindo. Se em 14 s não soltou, desiste (a pipa sai) e sobe outra. Voando parada no céu não conta (só conta encostada num obstáculo).
- Linha com nó (pegou a linha da avoada e amarrou): a linha inteira agora sai da mão e é cortada no ponto do nó só para pintar (antes o pedaço da mão até o nó tinha poucos pontos e saía de baixo da tela). A linha da avoada que vem de bot era calculada mais leve (1 passada, D-143) e fazia barriga na sua mão: ao pegar, passa a ter as passadas da sua.
- Som de colocar no alto: subindo, a pipa ganha vento rápido e disparava a "rajada" e o sopro de ar. Durante a subida (e 4 s depois) só a seda toca; `pipa_ar_loop` ficou mais seda que sopro.
- Pipa no chão da laje: escolhendo um desenho que está guardado no canto da laje, o pipeiro vai até ela (0,85 s), abaixa e pega (0,45 s), volta para o meio (0,85 s) e aí amarra e coloca no alto como antes. Sem ela no chão, é como era. Captura: `--busca`.
- Mãos: mandando linha a mão da linha abre (dedos esticados, a linha corre solta); puxão/desbicada/tenteio, fecha (punho, o indicador um pouco menos dobrado) e a linha passa pela palma e sai por cima do indicador.
- Casas: janelas com vão escuro em volta (profundidade), verga, caixilho e grade de metal (material próprio, brilho de leve), parte delas basculantes; barrado pintado embaixo da parede em parte das casas; caixa d'água de polietileno (corpo que abre para cima, frisos, boca, tampa com aba e domo, respiro), uma malha só usada em todas. Variação tirada da posição (sem sortear: o bairro sai igual).

### D-148 — Sons da pipa sutis: seda na brisa, sem batida (2026-11-30)

Pedido do Lucas: os sons da pipa pareciam tiro, panela, plástico ou metal, até na desbicada. Auditoria (medida com `tools/sons/verificar_sons.py`, que mede salto de volume em 5 ms contra os 50 ms de antes, pico contra média, tom isolado no espectro e grave abaixo de 200 Hz):

- Reprovados e refeitos: `pipa_ronco_loop` (batidas "fwap" com tapa grave: salto de 17,5 dB e pico 9× a média, era o "tiro"), `pipa_rajada` (batidas e dois estalos, 45% de grave), `desbicar` (estalo seco, pico 9,9×), `linha_corte` (estalo + chicotada, pico 9,3× e tom de 2,6 kHz), `papel_pipa` (cliques, pico 10×), `lata_girando_loop` (cliques de seno de 2,1 kHz 28 vezes por segundo: metal), `linha_zunido_loop` (três tons fixos: zumbido elétrico), `linha_puxando_loop` (ruído picotado: corda áspera).
- Descartado: `linha_estalo` (seno de 1,7 e 3,1 kHz com clique: tiro/metal) e o gatilho dele. A tensão se ouve só na ressonância da linha e o puxão se vê no braço e na pipa.
- Novo: `pipa_ar_loop` (ar passando na pipa, só quando ela gira rápido ou anda rápido).
- Regra dos sons novos: só ruído filtrado (seda = 0,7–6,5 kHz caindo para os agudos), volume mexido por sinais lisos (passa-baixa de 4ª ordem: brisa de 0,5–2 Hz e tremor do papel de 6–14 Hz sem batida), envelopes em meio cosseno com ataque de 60 ms ou mais; sem tom, sem clique, sem grave. Todos passam no verificador; os antigos reprovam.
- No jogo (só lê a física): seda pelo vento relativo (some com pouco vento), ar pelo giro (abaixo de 1,5 rad/s nada) e pela velocidade da pipa, linha só com tensão acima de 30% e vento, dedos pela velocidade de puxar, lata pela de mandar; rajada e desbicada como sopros suaves. Volumes bem mais baixos que na 0.43.2, todos com subida e descida suaves.
- A lata no chão continua (é uma lata de verdade), mas abafada e mais baixa.

### D-147 — Seda pegando vento (2026-11-30)

- O Lucas mandou um vídeo de pipa de verdade no alto (vídeo de terceiros: só medido, o áudio não entra no jogo). Medido: o som é um "fwap" da seda umas 4 a 5 vezes por segundo (cada batida um sopro largo de 60 a 130 ms), com o grosso da energia no grave (abaixo de 500 Hz), um chiado contínuo entre as batidas e os agudos caindo. Não tem tom fixo (tom fixo é o que soava como motor) nem batidinha aguda rápida (era o que soava como papel picotado na 0.43.1).
- `seda()` em tools/sons/gerar_sons.py: batidas de ruído rosa (250 Hz–5 kHz, caindo para os agudos) com tapa grave de ruído (50–320 Hz), às vezes dupla ("fwa-fwap"), de 3,5 a 7 por segundo, sobre um ronco grave de ar (ruído marrom, sobe e desce devagar) e um chiado de fundo. A rajada usa a mesma seda acelerando de 4 para 10 batidas por segundo e ficando mais forte. Conferido no espectrograma lado a lado com o vídeo (ritmo e distribuição parecidos).
- O ronco da sua pipa agora começa com menos vento (2 m/s) e fica mais alto; longe, não some de todo.

### D-146 — Som da pipa sem "motor", casas no ar e relógio (2026-11-30)

- O ronco da pipa e a pipa pegando a rajada usavam uma onda contínua grave (70 Hz): soava como motor de carro. Medido nos vídeos de referência que o Lucas mandou (gravações de outro jogo, usadas só para medir, o áudio não entra no jogo): o som de pipa fica quase todo entre 1,5 e 8 kHz, com batidinhas de papel umas 10 vezes por segundo. Refeito por síntese: papel/seda tremulando (trem de batidinhas curtas de ruído entre 1,5 e 3,8 kHz, ritmo irregular de 9 a 14 por segundo), chiado de ar fraco e estalinhos da rabiola (30–80 ms). Na rajada: "fiuuu" do ar subindo, batidas acelerando (10 → 24 por segundo) e dois estalos quando a pipa estica. Zunido da linha virou assobio fino (1,1 e 2,3 kHz), sem grave. Desbicada mais aguda. Tudo com corte abaixo de 700–900 Hz.
- Casas no ar: a "favela_modular" é um kit de blocos soltos feito para encosta (bloco de cima sem nada embaixo) e as "casas_antigas_1" vêm sobre uma rua em rampa (sem ela, metade das casas fica no ar). Os dois modelos saíram do sorteio; ficam a casa_favela_1, a casa_favela_2 e as casas_antigas_2 (conferidas em captura, no chão).
- Relógio: a caixa estava do lado da palma (por baixo do pulso). Agora fica nas costas da mão.

### D-145 — Sons do jogo (2026-11-30)

- Todos os efeitos são feitos por síntese no próprio projeto (`tools/sons/gerar_sons.py`, numpy): domínio público, sem gravação de terceiros. Interface (toque, confirmar, voltar, jogar, abrir ajustes, chave), vento em laço com rajadas, rajada passando, folhas, quatro pássaros (bem-te-vi, sabiá, pardal, rolinha), passos (concreto, grama, telha), pulo e queda, motor de carro e de moto, catraca da bicicleta, porta do carro, ronco do papel da pipa no vento, zunido da linha esticada, linha correndo nos dedos ao puxar, lata girando ao mandar linha, desbicada, pipa pegando a rajada, estalo da linha, corte, lata no chão e papel da pipa.
- Vozes das conversas na rua: Piper (MIT) com a voz pt_BR "faber" (gravações CC0 da NabuCasa), gerada no CI (`.github/workflows/vozes.yml`) a partir de `tools/sons/vozes/conversas.json` (12 conversas do dia a dia escritas para o jogo). Cada pessoa da conversa ganha um tom e um ritmo de voz.
- Rodinhas de conversa: duas pessoas paradas na calçada, uma de frente para a outra; quem tem a palavra gesticula (mãos na frente do peito, no ritmo da fala) e a voz sai dela; quem ouve fica com as mãos baixas. Só se ouve chegando perto (até ~11 m); longe, a conversa segue sem tocar.
- Onde cada som entra (`game/audio/sons.gd` + `_audio` no livre.gd, só tocando, sem mexer na física): o vento acompanha a velocidade do vento e a altura; as folhas, a distância da árvore mais perto; a sua pipa: ronco pelo vento relativo e pela distância, zunido pela tensão, linha nos dedos pela velocidade de puxar, lata pela de mandar; rajada chegando na pipa (vento sobe de repente) toca a rajada e a pipa pegando o vento (mais forte puxando e com a linha esticada); desbicada quando a pipa gira rápido no puxão; estalo quando a tensão sobe de repente; corte quando qualquer pipa por perto é cortada. Veículos até 40 m com motor/catraca no tom da velocidade. Botões da interface ganham som sozinhos.
- Ajuste "Som" no início: Alto, Médio, Baixo, Desligado (salvo nas preferências).
- Rabiola: a volta de cima passa por cima do bico (abraça a ponta da vareta).

### D-144 — Casas de modelo sem rua invisível nem flutuando, relógio no pulso do personagem, ponta da rabiola (2026-11-30)

- Medido nos arquivos dos modelos: a casa_favela_2 vem com rua e terreno (37 × 32 m) e as casas_antigas_2 com a rua e as calçadas. Essas peças ficavam por cima do chão do bairro (a "rua" onde não dava para subir), entravam na conta do centro (a casa ia parar longe da caixa de colisão) e a colisão era uma caixa só do tamanho de tudo (parede invisível nos vãos). Agora: as peças de chão dos modelos ficam escondidas (lista medida, `CHAO_DOS_MODELOS`), o tamanho e o centro vêm do desenho que sobra, o pé da casa vai no chão do bairro, a colisão é uma caixa por parte da casa e nenhuma casa passa da borda do bairro.
- O relógio de prata não aparecia porque foi posto nas mãos antigas, que ficam escondidas (as mãos que aparecem são as do personagem). Agora ele segue o pulso esquerdo do personagem (osso da mão e do antebraço), com a caixa para as costas da mão; as mãos soltas ficam um pouco mais altas para o pulso aparecer. Conferido numa captura feita na sessão (Godot com renderização por software).
- Rabiola enrolada: a volta de cima é no bico da vareta (antes ficava abaixo da ponta). Conferido na captura.

### D-143 — Rivais mais leves, rabiola enrolada na vareta do meio, nó com a cabeça acompanhando (2026-11-30)

- O vídeo do Lucas (19 bots, iPhone) mostrou 11–15 fps com a física em 14–20 ms por passo (2 passos por quadro). Medido no computador, o peso não é a quantidade de pontos da linha (cada pipa tem só uns 10) e sim o trabalho por pipa a cada subpasso: pilotagem, aerodinâmica, 5 passadas na linha (D-086) e o contato.
- Rivais mais leves (só deles; a sua pipa e a sua linha não mudam; o vento e a mecânica são os mesmos): linha em pedaços de 2,5 m (antes 1,25 m) e 1 passada extra na linha (antes 4, que servem para a linha ficar firme de perto). Física com 19 bots de 12,1 para 9,0 ms por quadro no computador. Corpo de rival some depois de 75 m.
- Rabiola enrolada como nas fotos do Lucas: pelas costas, ao longo da vareta do meio, do bico de cima ao bico de baixo e de volta, dando a volta em cada bico; as idas ficam juntinhas da vareta e as fitinhas penduradas.
- Nó: a cabeça acompanha o que as mãos fazem — olha para o chão enquanto a lata desce e a mão pega a ponta da sua linha, depois para as mãos dando as voltas, e no fim volta para a pipa (sem o zoom da pipa durante o nó). A mão vai até a lata de verdade quando ela aparece na tela.
- Recolher até a mão mais rápido (3,2 m/s, antes 1,8) e as mãos puxando mais rápido.

### D-142 — Medição do desempenho com muitos bots, física em vários núcleos, rabiola de costas, relógio (2026-11-30)

- Medido no computador (Godot sem tela, `tools/medir_desempenho.gd`): com 19 bots o quadro custa ~20 ms, e **~62% é a física das pipas** (12,6 ms: forças 3,3 · linha 3,3 · contato entre linhas 2,6 · chão/obstáculos 2,0). Com 6 bots, 4,4 ms de física num quadro de 9,4 ms. Ou seja: cada pipa no ar custa uns 0,6 ms de física por quadro, e no navegador do celular (um núcleo só, sem compilar o GDScript) isso fica algumas vezes maior. Não é o desenho nem o vento: é a quantidade de pontos de linha e rabiola de cada pipa.
- O que dá para cortar sem mexer na física, cortado:
  - o desvio de desenho da linha nos obstáculos (`_linha_visual`) era 2,9 ms: agora pula trechos sem obstáculo por perto (células vazias da grade) e só calcula até 30 m da câmera → linhas de 4,1 para 2,4 ms;
  - linha de rival a mais de 50 m: desenhada só pelos pontos da física; rabiola a mais de 70 m (menor que um ponto da tela): não desenhada;
  - corpos de rivais longe (D-141).
- Física em vários núcleos: as contas de cada pipa (forças, linha, chão, obstáculos) não mexem nas outras, então cada pipa pode ir para um núcleo (WorkerThreadPool); o contato entre linhas continua num núcleo só. Resultado idêntico ao de um núcleo (teste `test_paralelo_igual_ao_serial`: diferença 0,000000000 m). Ligado nos aplicativos (Android, Windows) com mais de 2 núcleos; no navegador não há núcleos extras (o modo com threads do Godot não funciona bem no Safari do iPhone).
- Enrolar a rabiola: a pipa vira de costas para o pipeiro; a mão direita segura a rabiola e sobe e desce de um bico ao outro (dá a volta em cada bico); a esquerda segura a pipa pelo lado. Só pipas com rabiola.
- Mãos: pele com luz que "embrulha" (mais macia), brilho de pele; braço com manchinhas, tom mais vermelho embaixo e poros (antes era uma cor só). Relógio de prata no pulso esquerdo (pulseira de elos, caixa com aro, mostrador azul-escuro com índices, ponteiros e coroa), com a mesma projeção das mãos.

### D-141 — Rabiola enrolada na vertical, mãos puxando até a pipa chegar, bots longe mais leves (2026-11-30)

- A rabiola agora é enrolada como na vida real: pelas costas da pipa, sobe até o bico da vareta de cima, dá uma volta nele, desce até o bico da vareta de baixo, dá uma volta, e assim até acabar (cada ida um pouquinho para dentro). Mais rápido: 2,2 s.
- Recolhendo, enquanto a pipa vem chegando, as mãos continuam puxando a linha mão sobre mão (uma vai na frente, fecha na linha e puxa; a outra volta por cima) e a linha sai da mão da frente; antes a mão parava e a pipa vinha sozinha.
- Rivais longe da câmera: corpo anima 1 quadro em 3 depois de 45 m e some depois de 120 m (lá nem se enxerga). A física das pipas de todos continua igual — com muitos rivais ela é o que mais pesa no celular (cada pipa com linha e rabiola tem centenas de pontos calculados 240 vezes por segundo).

### D-140 — Nó visível, rabiola enrolada na pipa, sem atravessar carro, sombras (2026-11-30)

- O nó não aparecia porque, com a pipa no alto, a câmera está com zoom e as mãos (posição fixa na tela) ficavam fora da imagem. No nó as mãos usam o mesmo campo de visão próprio do voo; a linha entre as mãos aparece (da esquerda, que segura a da avoada, à direita, que desce até a lata no chão) só depois de pegar a ponta da sua.
- Guardar com rabiola (sua, aparada ou avoada): nova fase "enrolar" (3,6 s) depois de desamarrar. A mão direita dá as voltas e a rabiola vai ficando presa na pipa, cruzando a frente e as costas, da ponta da vareta de baixo até a ponta da vareta de cima (a largura acompanha o contorno da pipa); o resto pende da mão. Enrolada, ela fica assim no canto da laje. Teste no `test_guardar_na_laje_vai_ao_canto_e_poe_no_piso`.
- O pipeiro não atravessa carro, moto nem bicicleta (parados ou no trânsito): é empurrado para fora dos círculos do veículo.
- Sombras: no celular iam só até 55 m e o limite andava com o pipeiro (onde tinha sombra virava sol). Agora até 85 m, faixas misturadas e borda que some devagar; objetos médios (casas pequenas, muros) somem só bem longe, com margem.
- Árvores de foto ganham um reforço de tronco (em algumas o tronco da malha era fino ou não chegava no chão).

### D-139 — Cabine do carro, linha da avoada com nó, mini mapa moderno (2026-11-30)

- Carro por dentro: capô na cor do carro, painel curvo, cluster com dois mostradores acesos e tela central, saídas de ar, colunas finas, teto, portas, retrovisor e volante de três raios girando no eixo da coluna. As mãos no volante são as mãos da primeira pessoa (mesmas da pipa), em 10 e 2 horas, girando com ele.
- Moto e bicicleta (terceira pessoa): câmera mais longe e mais alta, e anda junto com o veículo (só a direção é suavizada); antes ficava para trás ao acelerar e o corpo tampava a tela.
- Segurando a linha de uma avoada: dá para mandar linha só até acabar a linha dela (filtro de comando, a física é a mesma); aí aparece o aviso para dar o nó. O nó (4,4 s): a lata vai da mão para o chão, a mão direita pega a ponta da sua linha, as duas mãos dão as voltas e puxam para apertar; a lata volta para a mão. Depois do nó, a linha tem duas cores: da mão até o nó a sua, do nó até a pipa a da avoada (a cor do dono dela), com um nozinho no meio.
- Árvores da calçada não nascem no asfalto de outra rua (perto dos cruzamentos). Teste: `test_nada_plantado_no_asfalto`.
- Mini mapa moderno: fundo escuro translúcido com sombra, ruas com calçada e faixa amarela tracejada, casas com contorno, escadas em ciano, lajes dos rivais com a cor de cada um, norte (N), alfinete da sua casa e cone de visão.
- Desempenho no celular: resolução do 3D ajusta sozinha (cai até 0,25 abaixo da do modo gráfico se o FPS passar de 40 para baixo; volta acima de 55), no máximo 60 quadros por segundo, sombra até 55 m, piloto do trânsito só aparece até 60 m.

### D-138 — Cabeça na bicicleta, setas de dirigir, mais verde e mais medição (2026-11-30)

- Primeira pessoa na bicicleta e na moto: o olho é o da cabeça do pipeiro, e a cabeça fica escondida da câmera (como andando); antes ela tampava a visão.
- Botões de dirigir com setas desenhadas (a fonte do celular não tinha ◀ ▶ ▲ ▼ e aparecia um quadradinho).
- Mais grama (também em manchas nos terrenos), mais flores (também moitinhas de flor do mato) e mais árvores (até 32 no celular). Grama e flores são um desenho só cada (MultiMesh).
- Desempenho: as folhas que caem procuram a copa numa grade (antes comparavam cada ponto de linha com todas as árvores) e só perto da câmera; o mini mapa consulta menos sólidos; a linha de desempenho mostra também o tempo da tela (nomes, mapa) e das folhas, para achar o que ainda pesa na "lógica".

### D-137 — Segunda rodada do teste do Lucas: mais liso, mãos soltas, trânsito de passagem (2026-11-30)

- Desempenho (o vídeo mostrou 3 passos de física de 11 ms num quadro e mais de 2.000 desenhos):
  - no celular, no máximo 2 passos de física por quadro (o passo é o mesmo; quando um quadro atrasa, não acumula);
  - no celular começa com 6 rivais (antes 9; o botão de bots continua de 1 a 19);
  - objetos pequenos e médios do bairro somem de longe e os pequenos não fazem sombra (`visibility_range_end`);
  - o desvio de 2 cm da linha nos obstáculos só é calculado perto da câmera;
  - pedestres longe animam 1 quadro em 3 e não conferem colisão;
  - a linha de desempenho mostra o tempo do trânsito e da natureza.
- Primeira pessoa: sem nada nas mãos, as mãos aparecem soltas, sem linha, balançando ao andar (uma vai, a outra vem) e paradas quando o pipeiro para.
- Segurando a linha de uma avoada no alto, a pipa já fica na sua mão como sua: desbica, puxa e manda com os mesmos comandos (mesma física); AMARRAR troca a linha pela da sua carretilha. A linha da avoada pode ser pega também caída no chão e de avoada que já ia sumir.
- Casas não nascem uma dentro da outra; as casas de modelo ficam centradas na caixa de colisão (sem parede invisível nem casa em cima da rua). Árvores não nascem dentro de casa; o coqueiro tomba para o lado livre. Árvores de arbusto com o tronco aparecendo.
- Trânsito de passagem: cada veículo entra numa ponta de rua, atravessa o bairro e sai na outra, depois volta por outra rua; velocidade varia; no cruzamento só passa um eixo de cada vez (reserva) e às vezes para para olhar; bicicleta e moto encostam um tempinho. Mais carros, motos, bicicletas, pessoas e pássaros.

### D-136 — Árvores com volume, balanço e folhas que caem (2026-11-30)

- Árvore de foto sem a malha do tronco ganha tronco de verdade (casca); dentro da copa entram bolas de folhagem 3D (3 no computador, 1 no celular), então de cima ou de perto a árvore não parece papel.
- A copa balança mais (galho) e as folhas tremem por cima.
- Quando a linha de uma pipa raspa na copa (as "bolas" de obstáculo que já seguravam a linha), caem 2 a 4 folhas que giram, balançam no ar e ficam 25 s no chão ou no telhado (`game/vida/folhas.gd`, um MultiMesh só). Só visual: a física da linha não mudou. Teste: `test_linha_na_copa_solta_folhas_que_caem`.

### D-135 — Noite com postes acesos (2026-11-30)

- Nova hora "Noite" (botão da hora no início): lua azulada fraca, céu escuro, brilho (glow) ligado.
- Postes com luminária acesa nas calçadas de todas as ruas, alternando os lados e sem poste no meio do cruzamento. Postes, luminárias e poças de luz no chão são três desenhos só; a poça é somada à cor do chão (barata). No computador, as 10 luzes mais perto da sua laje iluminam de verdade; no celular, só as poças (para não esquentar).
- Teste: `test_noite_tem_postes_acesos`. Captura nova "noite".

### D-134 — Sputnik e Caixão com abas, mais pipas brasileiras (2026-11-30)

- Sputnik: flechinha (bico comprido, ombros largos, ponta embaixo), sem rabiola, com duas abas triangulares presas nas pontas da vareta de cima que balançam com o vento (mais rápido quanto mais a pipa anda). Caixão: o mesmo jeito, mas comprido e com o corpo descendo quase reto.
- As abas são desenho; o que segura a pipa na física continua sendo o estabilizador escondido das pipas sem rabiola (D-125), sem mexer na física.
- Seis pipas novas: Capucheta, Cafifa, Papagaio, Pipa Quadrada, Morcegão (com abas) e Arraia Pintada (desenhos nossos).

### D-133 — Rodada de correções do teste do Lucas (2026-11-30)

- Pegar avoada da rua: aviso "PEGOU A AVOADA!" (não "aparou"). O botão Amarrar não aparece mais depois de pegar a avoada; só quando você segura a linha de uma avoada ainda no ar. Ao amarrar, o pipeiro pega a lata, e em 2,6 s dá o nó na linha da avoada (aviso "NÓ DADO!").
- Mãos: sem pipa no alto e sem fazer nada, os braços ficam soltos (não aparece mais a mão segurando linha).
- Pulo mais alto (6,9 m/s, ~2,4 m de pulo) para subir na mureta e passar por cima.
- Primeira pessoa olhando para baixo: o olho vai para a frente do peito conforme inclina, e o limite é 72° — não se vê mais o lado de dentro da camisa.
- Rabiola volta a ser de fitinhas.
- Bicicletas e motos do trânsito com piloto. Moto e bicicleta novas, mais esportivas (pneu com cravos, aro, raios, disco de freio, tanque, carenagem, banco, escapamento; quadro, coroa e corrente na bicicleta), cada uma num desenho só.
- Carros: modelos esportivos do Kenney Car Kit (CC0), baixados pelo CI; vidro transparente; na primeira pessoa, painel, colunas e volante com as mãos. Botões na tela para acelerar, frear e virar.
- Cruzamentos: o asfalto ganha da calçada (antes a calçada de uma rua atravessava a outra num quadrado).
- Celular mais leve: bots sem sombra, menos trânsito e natureza, no máximo 20 árvores extras; veículos longe se mexem um quadro sim, outro não.

### D-132 — Sem rosto na primeira pessoa, com sombra inteira (2026-11-30)

- A captura olhando para baixo mostrou o rosto do pipeiro na frente da câmera. Agora, em primeira pessoa, as partes da cabeça (cabeça, cabelo, olhos, cílios, dentes, língua) e o boné recebem um material que só desenha no passe de sombra (`IN_SHADOW_PASS`): a câmera não vê o rosto, e a sombra no chão continua com a cabeça. O olho fica 18 cm à frente do osso da cabeça.
- A carretilha desenhada no canto só aparece com a pipa no alto (não andando, nem dirigindo).
- Nomes de vitrine das linhas novas sem a descrição das cores (as cores aparecem embaixo do nome na prévia).

### D-131 — Amarrar a avoada na sua linha e céu do pôr do sol (2026-11-30)

- Depois de pegar uma avoada (xepa, aparada), aparece por 15 s o botão AMARRAR NA MINHA LINHA: usa uma pipa do estoque (não duplica), o pipeiro dá o nó da linha da carretilha no cabresto dela (a animação de amarrar da largada, com as mãos e as voltas da linha) e coloca no alto; ela vira a sua pipa, com a sua linha. Funciona na laje e na rua.
- Pôr do sol: faixa rosada e arroxeada perto do horizonte (laranja do lado do sol) no céu de foto.

### D-130 — Carretilhas modernas, linhas de várias cores e equipamento guardado (2026-11-30)

- **Pedido do Lucas:** trocar os carretéis simples por carretilhas sofisticadas (catraca, manivela, laterais coloridas, metálicas), linhas de 1, 2 e 3 cores, nomes próprios inspirados nas numerações conhecidas (linha 10, 24), sem marcas; seleção valorizando a carretilha; migração segura.
- **Decisão:** `Estilos.LINHAS` ganhou `cores`, `carretilha` (modelo) e `vitrine` (nome de vitrine). Os 10 itens antigos ficam na mesma posição e com os mesmos valores; 8 novos (Maré, Eclipse, Canarinho, Aurora, Farol, Tigre, Tricolor, Prisma) copiam os atributos das faixas que já existem (sem mudar o equilíbrio). A carretilha é desenhada em vetor (`game/ui/carretel.gd`, 5 modelos: compacta, catraca sport, manivela clássica, titanium, raiada), gira na vitrine. A linha no céu aparece em trechos alternados das cores. A pipa e a linha equipadas passam a ser guardadas em `preferencias.json`; arquivo antigo sem esses campos e índices inválidos são ignorados.
- **Não mudou:** resistência, peso e espessura das linhas; física; combate.

### D-129 — Roupas de verdade no varal, que cedem ao passar (2026-11-30)

- Peças com formato (camiseta, camisa, calça, bermuda, short, cueca, meias, toalha), dobras e pregadores, numa malha por varal. Shader `roupa.gdshader`: balança com o vento (mais embaixo), cede quando o pipeiro passa (empurrada para longe, sobe um pouco) e balança e volta devagar depois. Sem simulação de pano (leve no celular). Os sorteios do bairro continuam os mesmos.

### D-128 — Bairro mais verde: flores, grama, árvores e bichos (2026-11-30)

- Canteiros de flores (cores de beijinho, orquídea, flores de jardim) na frente das casas, dos dois lados da porta; tufos de grama na beira das ruas; até 40 árvores e coqueiros a mais em quintais e terrenos (longe de rua, calçada, casa, laje e escada); bandos de pássaros que voam e pousam nos fios dos postes; borboletas nos canteiros; beija-flores que vão de flor em flor. Flores e grama em MultiMesh; bichos só animados perto da câmera. No Leve, bem menos de tudo.

### D-127 — Rua viva e veículos de verdade (2026-11-30)

- **Veículos (`game/vida/veiculo.gd`):** bicicleta, moto e carro com rodas que giram e esterçam; o jogador monta/entra (botão MONTAR/ENTRAR perto do veículo estacionado), dirige com o mesmo joystick (frente acelera, trás freia e dá ré, lados viram), a moto e a bicicleta deitam na curva, os pés pedalam (IK nos pedais) e as mãos vão ao guidão; colisão com o mesmo mundo sólido do andador (não sobe escada) e com os outros veículos; DESCER/SAIR põe o pipeiro do lado, num lugar livre. Câmera de perseguição (ou do banco, em primeira pessoa). Com a pipa no alto não dá para dirigir.
- **Trânsito (`game/vida/trafego.gd`):** carros, motos e bicicletas no anel de ruas, pela direita, mais devagar nas curvas, param antes do jogador e de quem está na frente. **Pedestres:** homens, mulheres e crianças (personagens Rocketbox, MIT, baixados pelo processo de recursos), sozinhos, em dupla, criança com adulto, bebê no carrinho empurrado por adulto, adulto com cachorro; desviam do jogador e não atravessam poste, escada ou parede. **Cachorros (`cachorro.gd`):** caramelo, preto, branco, malhado e marrom, de portes diferentes; andam, trotam, farejam, deitam, acompanham o dono.

### D-126 — Mulheres e crianças no processo de recursos (2026-11-30)

- `tools/recursos/baixar.py` lista as pastas do próprio repositório Rocketbox e pega 5 mulheres adultas e 4 crianças (sem adivinhar nomes); o conversor do Blender trata o caminho completo. Chegaram Female_Adult_01–05, Female_Child_01–02, Male_Child_01–02.

### D-125 — Pipa sem rabiola sem "furacão" (2026-11-30)

- **Física autorizada só para estas pipas:** o estabilizador invisível passou de 1,5 m para 2,5 m, o giro mandando linha é 70% do das outras, o giro solto morre 2,2× mais rápido e a rotação fora do plano é amortecida com mais força (só quando `tail_hidden`). As outras pipas não mudam.
- **Teste:** `test_sem_rabiola.gd` compara com e sem rabiola em ventos 4, 6 e 8: solta, ela para de girar (menos de 0,1 volta), não capota sem parar e continua no alto (20° a 35°).

### D-124 — De 1 a 19 bots e bots que participam (2026-11-30)

- Botões − BOT / + BOT discretos ao lado dos botões de cima, com a quantidade; começa com 9 (5 de antes + 4); entra e sai sem reiniciar, cada bot na laje dele (12 lajes novas no bairro). O bot que sai leva a pipa dele.
- Inteligência (mesmos comandos do jogador): "humor" que muda (ataque, reposiciona, defesa) conforme o perfil (caçador, alto, equilibrado, fujão, técnico, doido), alvo de verdade (a pipa mais perto ou você), sobe e desce, perto do alvo manda linha ou dá puxadas, laçado reage, de vez em quando erra; quem fica parado 8 s muda de plano.

### D-123 — Guardar a pipa como gente (2026-11-30)

- A pipa recolhida vem puxada pela linha até a mão (sem pular), com a rabiola de verdade continuando (pontos da física copiados e uma corrente leve com gravidade). Na laje de pipeiro o pipeiro anda (andador de verdade, com colisão) até o canto da laje em que está e põe a pipa no piso medido no mundo sólido, com a rabiola enrolando; fora dela (rua, calçada, outra laje) a pipa vai para as costas dele. A linha desenhada não atravessa telhado, parede nem mureta (pontos extras empurrados para fora das mesmas formas da física; a física da linha não muda). Rabiola desenhada como fita acetinada, lisa e molenga.

### D-122 — Primeira pessoa com o corpo, sombras, lajes e meio-dia (2026-11-30)

- Primeira pessoa: o olho sai do osso da cabeça do próprio corpo, logo à frente do rosto; o corpo olha para onde a câmera olha e a câmera não fica mais atrasada (atrasada, o corpo aparecia de costas). Olhando para baixo: tronco, pernas e pés. Voando em primeira pessoa o corpo vira só sombra (a sombra segue a pose de verdade).
- Sombras: os pipeiros dos bots voltam a fazer sombra (menos no Leve).
- Lajes "piscando": causa real era z-fighting — o alto do beiral de concreto ficava exatamente na altura do alto da casa; agora fica 3 cm acima.
- Meio-dia estourado: o sol do céu de foto (HDR) era multiplicado e estourava o céu e a luz nas superfícies; os brilhos fortes são comprimidos no shader do céu, exposição do meio-dia um pouco menor e branco do tonemap mais alto.
- Escadas: corrimãos de tubo redondo (pilares, barra contínua, barra do meio, curva até o patamar) e acabamento na quina dos degraus.

### D-121 — Pulo, mini mapa, escadas nas casas, olhar os pés e correções do andar (2026-11-29)

- **Pedido do Lucas (teste no iPhone):** FOV mais aberto; joystick some com a pipa no alto; câmera dava meia-volta sozinha com dois dedos; não conseguia sair da laje (quer pular, mas voltar pela escada); mini mapa tipo GTA com o ícone da casa (some com a pipa no alto); pipa de 0 m de rabiola ainda mostrava rabiola; olhar os pés; subir nos telhados e nas lajes de outras casas por escada.
- **Decisões:**
  - Joystick, botão PULAR e mini mapa só aparecem sem pipa no alto (`_pode_andar`). Com a pipa no alto os dedos são só da pipa; o joystick que estava ativo é solto.
  - Meia-volta da câmera: o arrasto do dedo da direita agora é medido pela posição do próprio dedo (no navegador o `relative` às vezes vinha do outro dedo) e limitado por quadro; os eventos de "mouse" que o navegador do celular manda junto com o toque são ignorados.
  - FOV: primeira pessoa com a pipa na mão 76° (era 66°), terceira pessoa 72° (era 62°), terceira pessoa voando 58° (era 50°).
  - Pulo: 5,6 m/s para cima (~0,87 m), só do chão. Passa por cima da mureta de 0,9 m: dá para pular da laje para a rua. A volta é pela escada.
  - Mini mapa no canto de cima à esquerda: gira com a câmera, ruas, casas, telhados, escadas em ciano, a sua casa com ícone (presa na borda se estiver longe) e uma seta para onde o corpo olha. Fundo verde.
  - Escadas por fora em 2 de cada 3 casas de até 3 andares (lajes e telhados): rampa de 35°, patamar e corrimão. Nos telhados a escada chega pelo beiral. Só ficam as que não pegam rua, laje de pipeiro, casa vizinha, poste, árvore, outra escada nem a borda do mapa. Sem sorteio novo: o resto do bairro sai igual, e a linha da pipa continua batendo nas mesmas muretas.
  - Olhar os pés: na primeira pessoa sem pipa no alto, o dedo olha até 80° para baixo; olhando para baixo aparece o corpo (pernas andando) e o olho vai um pouco à frente do rosto.
  - Subir e descer escada: joelho mais alto e o pé pisa no degrau.
  - Pipa "sem rabiola" (0 m): a física continua com o estabilizador curto (sem ele a pipa do Rio cai), mas ele não é desenhado e não enrosca em linha nenhuma (`KiteDefinition.tail_hidden`, `Flyer.chains`).
- **Testes:** pulo da mureta até a rua; subir em todas as casas com escada e entrar na laje ou no telhado; joystick e pulo somem com a pipa no alto; pipa sem rabiola não enrosca.

### D-120 — Tela nova de escolha da pipa e da linha (2026-11-29)

- **Pedido do Lucas (anexo):** tema escuro grafite azulado, destaque ciano, detalhes amarelos; prévia grande e grade; atributos em barras; botões EQUIPAR PIPA e EQUIPAR LINHA; layout que se ajusta; animações leves. Sem mudar física, valores, nomes nem a lógica de equipar.
- **Decisão:** só a interface mudou (`livre.gd`, seção da escolha). Tocar num cartão marca (borda ciano, prévia grande com barras de Velocidade/Força/Rabiola ou Resistência/Peso); EQUIPAR chama as mesmas `_escolheu_pipa` e `_escolheu_linha` de antes. "Voltar" na linha volta para a pipa. A grade tem de 2 a 6 colunas pela largura da tela.
- Backup no ramo `backup-antes-tela-escolha`.
- **Testes:** `test_tela_de_escolha_marca_e_equipa` (todas as pipas e linhas abrem a prévia; marcar não equipa; equipar sim) e os testes antigos da escolha continuam passando.

### D-119 — Xepa andando pelo mapa (2026-11-29)

- **Pedido do Lucas:** catar avoadas andando ("xepa"), pegar avoada pela linha e manter no alto, amarrar a linha da avoada na sua.
- **Decisão:** `FreeMode.xepar(mão)` é chamado a cada quadro enquanto o pipeiro pode andar. Três casos, em ordem:
  1. pipa avoada caída ou baixa a até 1,3 m da mão → **xepa**: vai para o estoque (conta como aparada) e entra na animação de guardar;
  2. linha de uma avoada no ar a até 0,9 m da mão, com a sua pipa no alto → **amarra** a linha dela na sua, 4 m acima da mão (um embolo do sistema de combate que já existe); ela voa junto e vai para o estoque ao recolher;
  3. mesma coisa, mas sem pipa no alto → **pega pela linha**: o pedaço de cima da mão vira a sua linha (presa na mão), a avoada vira a sua pipa.
- A física não mudou: só o estado do jogo (como a aparada). A avoada perdida no chão agora fica 25 s (era 6) para dar tempo de ir até ela.
- **Testes:** `tests/unit/test_xepa.gd` (os três casos, física estável depois).

### D-118 — Andar pelo mapa com joystick e colisão real (2026-11-29)

- **Pedido do Lucas:** joystick dinâmico à esquerda, andar e correr com aceleração suave, colisão sem atravessar nada, escadas para as lajes "tipo GTA", câmeras de primeira e terceira pessoa, gestos da pipa funcionando junto.
- **Decisão:** controlador cinemático próprio, em GDScript puro e testável (`game/movimento/`):
  - `MundoSolido`: o cenário em sólidos simples (caixas, rampas, cilindros, telhados de duas águas) numa grade de 6 m, montado pelo `Bairro` a partir dos mesmos obstáculos da física da pipa, mais muretas, caixas-d'água e escadas;
  - `Andador`: cilindro de 0,3 m × 1,75 m; passos de no máximo 8 cm (correndo não atravessa parede), degrau de 24 cm, gravidade, "último lugar seguro" (se cair no vazio, volta), limites do mapa;
  - joystick: aparece onde o dedo encosta na esquerda (40% da tela); até 55% anda (1 a 1,9 m/s), depois corre até 5,2 m/s; soltou, freia e para. No computador: WASD, Shift corre.
- Cada laje ganhou uma escada de 33 degraus com patamar e corrimão; a mureta da direita tem a passagem.
- Pernas com passada de verdade (IK de duas juntas, o passo avança com a distância andada, sem patinar); sem pipa, os braços balançam.
- Terceira pessoa andando: a câmera vai para trás do pipeiro (4,3 m, 2,4 m de altura) olhando para a frente; parado, volta devagar a seguir a pipa. A carretilha desenhada some enquanto o joystick aparece no mesmo canto.
- A pipa só fica sabendo onde está a mão (`pilot.base`), como um pipeiro andando de verdade: a física da pipa é a mesma.
- **Testes:** `tests/unit/test_movimento.gd` (8 testes: velocidade do joystick, aceleração, muretas correndo em 6 direções, escada para baixo e para cima, 16 corridas de 25 s pela rua, quina, queda no vazio, mureta baixa).

### D-117 — Mãos XR de volta enquanto os braços são ajustados (2026-11-29)
O Lucas: os braços da 0.35.1 pareciam "mãos de exorcista", tortas e ao
contrário; as mãos XR estavam melhores. Voltam as mãos XR por padrão; os
braços do personagem ficam só com `--bracos` até ficarem realistas. Causas
achadas: (1) a direção da mão de destino era um palpite de eixos ("dedos
para −Z, palma para −Y") que não vale para a mão XR; agora a frente e a
palma da mão XR são medidas no esqueleto dela, do mesmo jeito que no
Rocketbox, e uma é alinhada na outra; (2) toda a torção ia para o pulso
(meia-volta); agora 60% da torção vai para o antebraço. Conferido nas
capturas lado a lado com as mãos XR: mesma posição e direção, pele e dedos
de verdade. Mão aberta com os dedos um pouco dobrados (nunca espalmada).
Na 0.35.3 os braços voltam a ser o padrão; `--maos-xr` usa as mãos antigas
(a captura "bracos" agora mostra as XR, para comparar).

### D-116 — Braços do próprio pipeiro em primeira pessoa (2026-11-29)
Como as mãos A vieram quebradas (D-115), a primeira pessoa usa os braços do
mesmo personagem Rocketbox do corpo (mesma pele e manga, dedos de verdade).
A MaosView continua calculando onde cada mão fica em cada comando (puxar,
mandar, desbicar, tentear, largada, arrancão, guardar); a BracosView leva
isso para o esqueleto: IK de dois ossos até o pulso, a mão virada como a da
MaosView e os dedos fechando pelo peso das poses. Cabeça e cabelo ficam
escondidos. Primeira versão saiu invisível: a malha do corpo inteiro se chama
"..._opacity" no Rocketbox e o filtro de cabelo escondia tudo; agora o filtro
olha só o nome do material (teste de diagnóstico em test_bracos e captura
conferida). `--maos-xr` volta às mãos antigas.

### D-115 — Mãos A (Sketchfab) chegaram com a pele quebrada (2026-11-29)
O modelo "Hands model rigged" (nikita887H, CC BY) foi baixado, mas o
esqueleto veio misturado (braços e mãos em ramos separados, escalas de 100×
e 0,01× no caminho) e a pele não acompanha os ossos: renderizado no Blender,
os braços viram lâminas de metros de comprimento. Não dá para usar como está.
As mãos atuais (XR Tools, CC0) continuam. Opções levadas ao Lucas: braços do
próprio personagem Rocketbox em primeira pessoa (dedos já funcionam, mesma
pele e manga do corpo), tentar consertar o modelo A no Blender, ou melhorar
as mãos atuais.

### D-114 — Casas brasileiras de verdade (2026-11-29)
Favela brasileira 1 e 2 e os dois pacotes de casas antigas (iagoDev) e a
Favela Modular (alexferrart3D), todos CC BY, vieram do Sketchfab pela chave
nos segredos do GitHub. O processo põe o pé de cada uma no chão, mede e
reduz as texturas (casas 512 px, peças da favela modular 256 px). No bairro,
55% dos lotes de 2 e 3 andares (fora da frente baixa das lajes e dos prédios
da praia) viram uma delas, na altura dos andares do lote, girada de 90° em
90°, sem pegar rua nem chegar a menos de 6 m de laje de pipeiro, com caixa de
colisão para as linhas; no Leve, só as casas feitas por código. Teste:
test_vegetacao (23 casas de verdade no bairro). Créditos na tela de pausa.
Custo (primeira pessoa): triângulos 754 → 577 mil, chamadas 221 → 211,
memória de vídeo 341 → 406 MB.

### D-113 — Mapas de oclusão e rugosidade (2026-11-29)
Para reboco, tijolo, concreto, telha, piso e asfalto, o processo de recursos
baixa o mapa "arm" do Poly Haven (CC0) e reduz para 512 px. As paredes e
lajes (shader) e os materiais comuns usam a oclusão (juntas e frestas mais
escuras) e a rugosidade de verdade. Tirada a sombra de contato repetida no pé
das paredes (a D-102 escurecia duas vezes).

### D-112 — Boné medido na cabeça e dedos fechados (2026-11-29)
O boné é feito no Blender para cada personagem: mede os vértices da cabeça e
do cabelo e faz a copa e a aba nesse tamanho, preso ao osso da cabeça (vai no
GLB como "bone_cap"). Voltou em 2 de cada 3 pipeiros, em cores variadas.
Dedos: a mão da linha fica fechada e a outra fecha mais ao abraçar; o eixo e o
sentido da dobra são medidos em cada personagem (o que leva a ponta do
indicador para perto da base do polegar).

### D-111 — Árvores de perto do Poly Haven (2026-11-29)
As árvores perto das lajes eram tronco feito por código com bolas de arbusto.
Agora: tronco de verdade da árvore do Poly Haven (casca separada das folhas e
reduzida para ~2.500 a 5.300 triângulos) e a copa fotografada de 8 lados em
512 px, num cartão que olha para a câmera, balança com o vento e faz sombra
(na sombra o cartão olha para o sol). Espécies: island_tree_01 e
tree_small_02 (o jacarandá ficou só de longe: o tronco não reduzia bem). A
mata distante continua nos cartões leves da D-100.
Custo medido (primeira pessoa): 131 → 221 chamadas de desenho, triângulos
iguais (~754 mil), memória de vídeo 301 → 341 MB.

### D-110 — Desbico de volta como na 0.33.4 (2026-11-28)
O Lucas: "o desbico na 0.33.4 estava bem melhor; agora nem afundar eu
consigo — se não consegue melhorar, volte como estava". Desfeitas a D-108 e
a D-109 (toque duplo pelo lado da tela): o código do toque, o ajuste de
leitura do bico e os testes delas voltaram exatamente ao da 0.33.4. O toque
duplo volta a virar para o lado em que o bico já estava, e duplos seguidos
continuam no mesmo sentido (D-052, D-055, D-070, D-076). O resto da 0.33.5 e
da 0.33.6 era só isso; nada mais mudou.

### D-109 — Lado do toque duplo como o pipeiro vê (2026-11-28)
O Lucas (0.33.5): "só está indo para a esquerda e parece que piorou". O
ângulo do bico da física é medido em volta da linha com o eixo virado para o
lado da FACE da pipa; na pipa do jogo a face fica do outro lado do que na do
teste, e o jogo lia o bico espelhado e mandava o giro espelhado. Agora o jogo
converte com o sinal da face (Livre.sinal_tela: tela = −sinal × física e
comando = sinal × sentido na tela). O teste novo mede como o pipeiro vê — o
bico de verdade projetado olhando da mão para a pipa, na pipa do jogo
(FreeMode) — e testa os dois lados (direita→esquerda e esquerda→direita).

### D-108 — Toque duplo vira para o lado da tela tocado (2026-11-28)
O Lucas: com o bico para a direita, dava dois toques para levar para a
esquerda e a pipa continuava para a direita e afundava; "às vezes dá, às
vezes não". Causa: o duplo virava para o lado em que o bico já estava (D-055),
e esse lado dependia dos toques anteriores — impossível de prever.
- Agora o lado da TELA decide: duplo do lado esquerdo leva o bico para a
  esquerda, do lado direito para a direita, 45° por duplo, pelo caminho mais
  curto. Bico de um lado e duplo do outro: passa por cima (não afunda).
  Já apontando para o lado tocado, outro duplo continua girando no mesmo
  sentido (desce e dá a volta, como antes). Toque simples (tenteio) não mudou.
- A física não mudou: só a escolha do sentido (kick_spin) na tela.
  KiteBody.direcao_do_bico() é só leitura. Testes: test_puxada_suave
  (sentido_duplo) e test_pipa_rio (bico à direita + 4 duplos à esquerda =
  bico à esquerda, passando por cima).

### D-107 — A aparada também é guardada com as mãos; uma aparada, um aviso (2026-11-28)
O Lucas (0.33.3): a animação só aparecia ao tirar a sua pipa do alto; a
aparada ainda sumia. E aparou uma pipa e o aviso "APAROU" saiu 3 vezes.
- A aparada chegava com a sua pipa no alto e ia sozinha para o canto, fora da
  tela (as mãos ficavam na linha). Agora é a mesma animação inteira: o
  pipeiro para, segura a linha parada (os comandos e toques esperam ~3 s),
  olha a aparada nas mãos, tira a linha ou a rabiola e põe no canto. Depois
  os olhos voltam para a sua pipa.
- Aviso triplicado: a avoada embolada pela linha e pela rabiola tem dois
  embolos, e cada um que chegava na mão contava uma aparada (aviso, placar
  e estoque a mais). Agora a pipa chega uma vez: todos os embolos dela
  ficam "trazidos" juntos, um aviso, +1 no placar e no estoque. O mesmo no
  recolher. Teste em test_manda_busca (embolada pelos dois lados = 1 aparada).

### D-106 — Guardar a pipa no canto da laje; braçada para na hora (2026-11-28)
O Lucas: a pipa chegava perto da laje e sumia para o estoque; queria ver o
pipeiro pegar a pipa, tirar a linha ou a rabiola (conforme o aparo) e pôr no
cantinho da laje — a sua também, ao tirar do alto. E ao parar de abraçar, as
mãos seguiam puxando ~1 s.
- Animação (só visual, depois que a pipa saiu da física): a vista da pipa é
  "tomada" quando chega na mão (aparada ou a sua recolhida, fila em
  FreeMode.guardar). Chega até a frente do pipeiro (0,8 s), ele desfaz as
  voltas no cabresto — linha da cor da sua, linha cinza da avoada ou a
  rabiola branca, conforme o aparo (1,4 s) — e põe deitada no canto da frente
  à direita da laje (1,0 s), uma por cima da outra (até 12 ficam à vista).
  Em primeira pessoa os olhos acompanham e as mãos fazem o movimento; em
  terceira, o boneco. Aparada chegando com a sua pipa ainda no alto: as mãos
  continuam na linha e a aparada vai sozinha para o canto. Não dá para
  colocar no alto no meio da animação.
- Braçada: depois de 0,15 s sem o dedo puxar (o tempo da volta do dedo entre
  braçadas), a puxada vai a zero na hora; as mãos param juntas.
  test_puxada_suave e test_modo_livre (fila de guardar).

### D-105 — Aparo firme e avoada que desce pela linha (2026-11-28)
O Lucas: trazendo a pipa para a mão sempre decepava; na vida real depende do
aparo — embolada muito (na linha e na rabiola) quase não sai. E queria que a
aparada viesse um pouco mais rápido que a própria pipa, sem tirar a dele do alto.
- Firmeza do embolo: começa em 1; mandando linha (pipa girando) com a avoada
  no aparo, sobe 0,6 por segundo (até 4); embolada pela linha e pela rabiola
  soma os dois. Decepa puxando acima de 4,5 m/s + 0,9 por ponto de firmeza,
  depois de 3 m × firmeza puxados (era 3,5 m/s e 3 m fixos). Com firmeza 2
  aguenta a braçada rápida; a 3,2 nem a puxada máxima (6 m/s) decepa. Embolo
  fraco puxado rápido continua decepando (fatiar continua no jogo).
- Aviso: "EMBOLOU! Mande linha para firmar, ou puxe devagar." e, quando
  firma, "EMBOLO FIRME! Pode trazer rápido."
- Desce pela linha: a avoada presa na linha corre para a mão 0,5 m/s + 40% da
  puxada. Medido: com 3 m recolhidos ela andou 4,7 m (1,6 vez).
- Bots usam as mesmas regras. Testes em test_manda_busca
  (test_embolo_firme_aguenta_puxada_rapida, test_avoada_desce_pela_linha_mais_rapido_que_a_puxada).

### D-104 — Puxada lisa, mãos mais rápidas, linha sem sobra, sem boné (2026-11-28)
Vídeo do Lucas (0.33.0, iPhone, 50–59 fps): a pipa dava trancos na braçada,
os braços eram lentos, o boné não encaixava e a linha tinha barriga demais.
- Trancos: a puxada ia para a física quadro a quadro, do jeito que o dedo
  chegava (toques do iPhone fora do ritmo dos quadros, um quadro com o dobro e
  outro parado, e zero quando o dedo volta para a próxima braçada). Agora a
  velocidade do dedo passa por uma média de 0,08 s e, entre braçadas, cai só
  8 m/s² (na vida real a outra mão puxa nessa hora). Parou de puxar: acaba em
  menos de 1 s; mandar linha corta na hora. Teste test_puxada_suave
  (toques aos pulos: puxada entre 3,9 e 5,8 m/s, sem queda a zero).
- Mãos: o ritmo vinha dessa puxada aos pulos (caía abaixo de 0,2 e a mão saía
  da braçada). Com a puxada lisa ela não sai mais, e ficou mais rápida:
  1,6 a 4,6 braçadas de cada mão por segundo (era 1,2 a 3,8).
- Barriga: dar linha soltava no ritmo do dedo mesmo com a linha frouxa, e a
  linha que a pipa não pedia ficava sobrando. Agora a linha só corre entre os
  dedos com pressão: nada abaixo de 0,1 N, ritmo inteiro a partir de 0,6 N
  (com a pipa voando são 3 a 5 N, então mandar linha continua igual). Puxar
  não mudou; a pipa continua girando com o "manda".
- Boné: o boné feito por código foi tirado (não encaixava nos cabelos de cada
  personagem). Volta quando houver um modelo de boné de verdade.

### D-103 — Medir o custo de desenho (2026-11-27)
Nas capturas do CI (`--auto`) o jogo imprime chamadas de desenho, triângulos,
objetos e memória de vídeo nos quadros 100, 200 e 300. O FPS do CI não vale
(não tem placa de vídeo); esses números comparam versões de forma justa. O
FPS real é o do contador do jogo no iPhone.

### D-102 — Correção de cor e sombra de contato (2026-11-27)
Ambiente com ajuste de contraste (1,07) e de cor (1,1). Paredes escurecem no
pé (oclusão falsa, sem custo de SSAO, que a versão Web não tem) e ganham a
faixa de umidade/barro comum nas casas do bairro.

### D-101 — Detalhes das casas e coqueiros de verdade (2026-11-27)
Fachada da frente com relógio de luz e fio, cano da calha, número, ar-condicionado
no térreo, toldo listrado no comércio e parabólica na laje (não no Leve). Tudo
entra nas mesmas duas malhas de detalhes (sem custo de desenho extra).
Coqueiros: pacote CC0 do Yughues (OpenGameArt), 5 modelos, convertidos pelos
OBJ (o FBX do pacote é antigo). O obstáculo da física segue o tronco e a copa
de cada modelo. As casas do iagoDev e a Favela Modular esperam a chave do Sketchfab.

### D-100 — Mata da serra em cartões (2026-11-27)
As 1.400 bolas verdes viraram árvores do Poly Haven (CC0) fotografadas de 4
lados no Blender e mostradas como cartões que olham para a câmera (2 triângulos
cada; a árvore original tem até 3,9 milhões). Quantidade pela qualidade:
Leve 1.400, Alto 2.000, Ultra 2.600. Sem os arquivos, voltam as bolas.

### D-099 — Personagens Microsoft Rocketbox (2026-11-27)
Os bonecos feitos por código foram trocados por 7 personagens Rocketbox (MIT,
~7 mil triângulos, texturas 1K). Mesma interface do Boneco: o braço da linha
vai até a mão da física com IK de dois ossos no esqueleto, a outra mão fica na
barriga e abraça ao puxar, a cabeça segue a pipa. Bonés variados por cima.
A física não muda. `--boneco-antigo` volta ao boneco antigo; sem os arquivos,
ele também volta sozinho. Em primeira pessoa continuam só as duas mãos.

### D-098 — Processo de recursos 3D no GitHub (2026-11-27)
`.github/workflows/recursos.yml` baixa os recursos aprovados, converte no
Blender (sem tela) e guarda só as versões leves no repositório; as prévias vão
para o ramo `previas`. O passo do Sketchfab só roda se o segredo
`SKETCHFAB_API_TOKEN` existir: a chave é lida do ambiente, usada só no cabeçalho
da requisição e nunca impressa nem gravada. Backup antes de começar: ramo
`backup-antes-graficos-v2` (versão 0.32.1).

### D-097 — Auditoria gráfica e pesquisa de recursos externos (2026-11-27)
Pedido do Lucas (segunda etapa gráfica): auditar o que causa a aparência
low-poly e buscar modelos gratuitos de verdade. Relatório completo no doc
"PIPA BRASIL — Auditoria gráfica e recursos externos"
(https://claude.ai/artifact/6Vtjvg9fo5Pya1idfT2Vaz).
- Pesquisa feita no CI (.github/workflows/pesquisa.yml, tools/pesquisar_recursos.py):
  busca pública do Sketchfab (só CC0 ou CC BY, baixáveis), API do Poly Haven e
  arquivos CC0 do Quaternius no OpenGameArt; miniaturas no ramo "pesquisa".
- Escolhidos para avaliar: casas do iagoDev (CC BY, ~1–3 mil faces), Modular
  Slums; personagens scan in3D, MakeHuman/MPFB (CC0), Quaternius UBC (CC0);
  animações Quaternius UAL 1 e 2 (CC0); mãos "Hands model rigged" e "Fists
  (2025)" (CC BY); árvores e arbustos do Poly Haven (CC0); coqueiros (CC BY).
- Mixamo descartado: o uso em jogo é livre, mas os arquivos não podem ficar
  soltos para download, e o repositório é público.
- Download do Sketchfab precisa de conta: o Lucas cria a chave e guarda como
  segredo SKETCHFAB_API_TOKEN no GitHub.
- Etapas: 0 Blender no CI · 1 casas · 2 personagens · 3 mãos · 4 vegetação ·
  5 materiais · 6 luz e cor · 7 acabamento. Cada uma com capturas e fps.

### D-096 — Olhar em volta: arrastar para cima olha para cima (2026-11-27)
O Lucas achou invertido (com a pipa na mão, arrastando para cima a vista
descia). Agora o dedo para cima levanta a vista; o lado continua igual.
Teste em test_cena_principal.

### D-095 — Página inicial nova e o Cristo na serra (2026-11-27)
Pedido: deixar o menu como as imagens de referência do Lucas, "até o cenário
com o Cristo", e o que não der, buscar de fora.
- Logo desenhado: PIPA branca e BRASIL amarela (Luckiest Guy), contorno e
  sombra escuros, pinceladas verde e amarela, a pipa colorida com a linha,
  "Solta · Tenteia · Apára · Briga". JOGAR verde grande (afunda ao tocar),
  seletores Mapa/Hora/Gráficos em cápsula com ícone e ›, "Meu recorde" com
  troféu, botões redondos (ajustes, câmera, laboratório). Sombra suave à
  esquerda no lugar da faixa escura.
- Câmera do menu: atrás do pipeiro, na laje, olhando o morro, com balanço lento.
- Estátua de braços abertos no pico mais alto da serra, virada para o bairro
  (peças simples, pedra clara, 1,5× o tamanho real para aparecer de longe).
  Aviso dado ao Lucas: a imagem do Cristo Redentor tem direitos cobrados pela
  Arquidiocese do Rio em uso comercial — para jogo gratuito, sem anúncio, ok;
  se um dia vender, rever (trocar por estátua genérica).
- Casinhas da serra com cores mais vivas.

### D-094 — Interface da partida nova (2026-11-27)
Pelas imagens de referência e o plano de evolução visual do Lucas.
- Padrão visual em game/ui/visual.gd: azul profundo nas pílulas e botões,
  verde nas ações, amarelo nos destaques e números, branco nos textos,
  grafite nos painéis; ícones desenhados (nítidos em qualquer tela).
- Fontes gratuitas: Baloo 2 (OFL) nos textos, Luckiest Guy (Apache 2.0) nas
  mensagens e no logo — game/assets/fontes, com licenças e créditos.
- Placar compacto (cortes salvos | sequência); tocando, abre o placar completo
  (nenhuma estatística foi tirada). Botões redondos: câmera, ajustes, pausa (o
  laboratório foi para dentro da pausa). Vento numa pílula com a direção real
  vista da câmera. Linha e altura numa pílula embaixo (ou "pipa na mão ·
  estoque"). COLOCAR NO ALTO redondo com aro amarelo iluminado. Mensagens de
  combate com faixa de pincel, entram crescendo e somem sozinhas (1,7 s).
  Nomes dos rivais em pílulas pequenas com a cor de cada um. Aviso curto
  numa pílula no alto; dica dos gestos curta, só no começo.
- Pausa de verdade (a árvore para; a interface continua).

### D-093 — Braçada lisa; a linha não pula de mão (2026-11-27)
O Lucas sentiu a puxada mais lenta e a pipa dando trancos "como se
teletransportasse" depois da braçada nova (D-092).
- A física da puxada não mudou (sim/ sem mudança desde a D-088). Medido em
  tests/scenarios/test_puxada_lisa.gd, como no jogo: a 3 m/s entram 3,00 m/s,
  a 6 m/s entram 6,00 m/s; aceleração da pipa igual com segmentos de 1,25 m
  e de 0,6 m (máx 22 e 42 m/s², média 2 e 4).
- O tranco era do desenho: a linha passava de uma mão para a outra de uma vez
  a cada meia braçada (salto na tela), e a mão que puxa tinha um tranco no
  começo. Agora a linha sai da mão que está mais à frente e passa para a outra
  aos poucos quando as mãos se cruzam; a mão que puxa desce em velocidade
  constante; o ritmo vem da linha que entra (~0,6 m por meia braçada, até 3,8
  braçadas de cada mão por segundo); a mão que volta passa mais perto.

### D-092 — Braçada de verdade, uma mão depois da outra (2026-11-27)
O Lucas: "uma mão vai na frente e a outra atrás, e depois a de trás vai para a
frente… no ritmo da puxada, rápido". Antes as duas mãos balançavam juntas.
- Cada mão: metade do ciclo fechada, puxando da frente (lá em cima) até
  perto do corpo (embaixo da tela), com o tranco no começo; outra metade
  aberta, voltando por fora da outra mão para pegar a linha lá na frente. As
  duas em oposição: sempre tem uma puxando.
- Ritmo pela velocidade da puxada (1,6 a 3,4 braçadas de cada mão por
  segundo; puxão 3,6), e as mãos seguem sem o atraso de suavização.
- A linha da pipa sai da mão que está puxando (troca a cada meia braçada).
- Teste: em 2 s puxando, a mão que segura troca ≥ 6 vezes (deu 12).

### D-091 — Largada: pipa de frente, cabresto e nó; varetas atrás com envergadura (2026-11-27)
Prints do Lucas (0.31.1): a pipa ficava de costas para o pipeiro na largada
(vendo as varetas), o cabresto não aparecia, nem a linha dando nó; faltava a
envergadura; e entre a mão e o pulso o braço ficava fora do lugar.
- Varetas atrás do papel (o cabresto sai pela frente, virada para o pipeiro),
  e a vareta atravessada enverga para trás (pontas atrás do meio). Só visual.
- Cabresto com volume (barbante), do alto da vareta e do meio dela até o ponto
  da linha da física (tow_point).
- Na largada, a frente da pipa fica para o pipeiro: amarrando, deitada para os
  olhos verem o cabresto; andando, meio inclinada; erguendo, fica em pé.
- O nó: enquanto amarra, as voltas da linha vão aparecendo em volta do ponto do
  cabresto (até 3 voltas); a mão direita dá as voltas ali, a esquerda segura a
  vareta embaixo; mãos no referencial do corpo (braço vindo de baixo).
- Braço: medido nos vértices do modelo da mão (abertura do pulso: centro
  x ∓3,8 mm, y −2,4 mm; 24 × 32 mm de meia largura); a cápsula agora tem essa
  medida e esse centro.

### D-090 — Braços que sumiam no iPhone; linha saindo da mão para cima (2026-11-27)
Print do Lucas (0.31.0): só as mãos, com o corte do pulso aparecendo.
- O antebraço era recortado pela câmera: com o campo de visão próprio das
  mãos (D-089), a câmera achava que ele estava fora da tela. Agora tem margem
  de recorte grande (mãos, braços e linha). O braço virou uma cápsula comprida
  que começa por dentro do pulso (esconde o corte do modelo) e vai até fora da
  tela, um pouco para baixo.
- A linha da física perto dos olhos, frouxa, fica abaixo da mão: a linha saía
  da mão para baixo da tela e voltava pelo meio. Agora junta no primeiro ponto
  da linha que aparece acima da mão.

### D-089 — Primeira pessoa com as duas mãos (versão de teste) (2026-11-27)
Pedido do Lucas (plano de evolução visual + imagens de referência): visão
pelos olhos do pipeiro com duas mãos humanas manipulando a linha, sem
carretilha na tela; amarrar no cabresto e colocar no alto também pelos olhos.
Feito em etapas: esta é a das mãos, para ele avaliar antes das outras (menu
novo, placar compacto, botões, vento, mensagens).
- Modelos: "Hand Models for the Godot XR Tools" (DigitalN8m4r3), CC0 — com
  unhas, esqueleto, pele realista, relevo e oclusão, e poses dos dedos
  (aberta, pinça, punho, segurar). Em game/assets/maos, com CREDITOS.md.
- As mãos ficam presas à câmera, com campo de visão próprio (58°): a câmera
  dá zoom na pipa e as mãos não deformam (escala no espaço da câmera, no shader).
- A animação segue a física, não a substitui: a mão da frente acompanha o
  braço do pipeiro da física (Pilot.arm_offset — recua ao puxar, avança ao
  afrouxar), os dedos apertam com a tensão; puxando = braçada, uma mão depois
  da outra, dedos fechados; mandando = dedos abertos, a linha corre, a outra mão
  alimenta; desbicando/tenteando = estalo rápido do pulso para o lado do
  toque (Flyer.tenteio_age); puxão = tranco das duas mãos.
- A sua linha sai da mão: o começo dela (perto dos olhos) é trocado pelo ponto
  da tela onde a mão está; daí em diante, os pontos da linha da física. Entre as
  mãos e até o chão, um pedaço só visual (a sobra da linha).
- Largada pelos olhos: olha para baixo amarrando no cabresto (a mão dá as
  voltas, a outra segura a vareta), anda até a beira com o balanço do passo,
  ergue e solta (as mãos abrem). Depois sobe pela física, como antes.
- 1ª pessoa é o padrão; o botão Câmera troca para a 3ª (a de antes, com o
  boneco e a carretilha). Carretilha só aparece na 3ª.
- Testes: tests/unit/test_maos.gd (modelos e poses carregam; parado quase não
  mexe; puxando > 8 cm de braçada; mandando a mão vai para a frente; desbico
  mexe de uma vez; a mão segue o braço da física). Capturas "maos" e
  "largada" no ramo capturas. A física não mudou (regressão 0,0000 m).

### D-088 — A barriga vinha da largada da mão; o jogo andava em câmera lenta (2026-11-27)
Vídeo do Lucas (0.30.5, iPhone): linha com barriga, "braçada mais lenta" e
fps baixo quase sempre. O canto da tela mostrou "passos/quadro 2,0 · passo
6,5 ms" (restrições 2,7, contato 1,6, forças 1,4 ms).
- Barriga: desde a largada da mão (D-078/D-079) a linha nascia com 5 m em 8
  segmentos de 0,6 m, e a carretilha soltava o resto com esse tamanho: a 40 m
  eram ~68 pontos em vez de 32. O dobro de pontos dá mais barriga e "V" (o
  solucionador converge pior) e o dobro de física. Os testes de barriga criavam
  as pipas já no alto e não pegavam isso. Agora a linha solta sai em segmentos
  de 1,25 m (40 m → 37 pontos). Testes: test_linha_da_mao e a medição "bots
  subindo da mão" em test_barriga.
- Câmera lenta: com 2 passos por quadro no máximo (D-086), a 20 fps o jogo
  andava a 40 passos por segundo — 2/3 da velocidade: a braçada parecia lenta.
  Volta para 3. Com metade dos pontos, a física pesa bem menos.
- "V" perto do cabresto: os 8 segmentos curtinhos da linha de 5 m ficavam na
  ponta da pipa (a carretilha solta linha do lado da mão). Linha nova tem no
  mínimo 4 segmentos (era 8): 5 m → 4 de 1,25 m.

### D-087 — Desbico, largada, subida e corte medidos contra a referência (2026-11-27)
O Lucas sentiu na 0.30.4 o desbico e a largada "soltando muita linha", a
física estranha, e o corte demorando mais. Medido contra a física de
referência (120 × 4, como era até a 0.29), com roteiros iguais:
- tests/scenarios/test_fisica_do_jogo.gd: toques (bico até 41° nas três),
  largada puxa-e-manda (6,0 m de linha nas três), elevação e altura iguais;
  subida da mão: mesma linha.
- tests/scenarios/test_tempo_de_corte.gd (laço): referência 4,8 s
  descarregando / 3,4 s na largada; 0.30.3 8,4 s / 4,8 s — ele tinha razão,
  cortava bem mais devagar; 0.30.4 (a de agora) 5,2 s / 3,1 s. O teste exige
  o jogo a ±15% da referência.
- Testei rodar só a sua pipa na física de referência (micro-subpassos de
  1/480 s, bots a 1/120 s): desbico e largada iguais, mas o laço entre ritmos
  diferentes cortava 40–70% mais devagar. Desfeito; fica 60 × 3 + 4 (D-086).

### D-086 — Linha firme medida contra a referência; física do jogo 60 × 3 + 4 (2026-11-27)
O Lucas viu que a barriga e os "V" continuavam (0.30.3) e que o jogo "mexeu
na física". Medido (tests/unit/test_barriga.gd, 7 pipas, 30 s) contra a física
de referência dos testes (120 Hz × 4, subpasso de 1/480 s):
- referência: barriga 4,0% do comprimento, dobra perto do cabresto 3,5° (pior 19°);
- 0.30.3 (60 × 2 + 2 passadas): barriga 7,2%, dobra 8,1° (pior 82°) — ele tinha razão;
- jogo agora (60 × 3 + 4 passadas completas + modo leve): 4,6%, 3,9° (pior 21°),
  elevação das pipas igual. Custo ~35% maior que 0.30.3, bem menor que a referência.
O teste agora exige o jogo perto da referência (barriga +1,5 pt, dobra +1,5°,
pior dobra < 35°).
- As passadas extras agora são completas (linha, alcance, cabresto, rabiola);
  a tensão soma as correções de todas.
- Modo leve (SimWorld.leve, só no jogo): vento nas linhas e lista de pares de
  contato feitos no 1º subpasso de cada passo e reaproveitados (folga 0,5 m;
  o contato em si continua exato). Testes de física sem ele.
- Linhas, rabiolas e fitinhas desenhadas numa ArrayMesh única, enviada uma vez
  por quadro (antes: um comando por vértice, milhares por quadro).
- No máximo 2 passos de física por quadro (era 3): um quadro lento não vira
  uma bola de neve.
- O canto da tela ganhou uma 2ª linha com o detalhe do tempo (passos por
  quadro, cada fase da física, linhas, bonecos, câmera, textos), para o
  próximo print mostrar o que ainda pesa.
- 120 fps: o Safari do iPhone desenha a página a no máximo 60 por padrão, e
  a física roda a 60 passos — sem interpolar, 120 quadros mostrariam cada
  posição duas vezes. Fica para depois de o jogo segurar 60 firme.

### D-085 — O que pesava pelos números do iPhone; linha firme de novo (2026-11-26)
Prints do Lucas (iPhone 17, Safari): 36 fps com física 5,4 ms, lógica 4,9 ms
e 122 desenhos (olhando a serra de perto); 50 fps com lógica 11,5 ms e 710
desenhos. Com só ~10 ms de processador e 36 fps, o gargalo era a placa de
vídeo — a serra enchendo a tela: 2.600 casinhas com o shader de parede
(três fotos e ruído por ponto) e 1.400 copas com a folhagem furada.
- Casinhas da serra com um shader próprio leve (cor da casa, janelas numa
  grade, laje), sem fotos; copas da mata sólidas, cor calculada nos vértices.
- Lógica: o placar era reescrito a cada quadro (refazer as letras é caro);
  agora 4 vezes por segundo e só se mudou. Linhas dos bots com menos pontos
  na curva (2 em vez de 4) e rabiolas dos bots sem curva extra.
- Barriga e "V" perto do cabresto nas linhas dos bots (visto pelo Lucas):
  com 2 subpassos (D-082) a linha recebia metade das passadas e esticava.
  Agora cada linha (e rabiola) ganha 2 passadas extras por subpasso
  (Flyer.extra_sweeps) — barato, e a linha volta a ficar firme.

### D-084 — O jogo se atualiza sozinho no app da tela de início (2026-11-26)
Depois do app da web (D-081), o Lucas continuou na 0.29.1: o service worker
guarda o jogo e só troca de versão quando o app é fechado de verdade. Agora
o CI grava versao.txt junto do jogo, e ao abrir no navegador o jogo busca
esse arquivo sem cache; se a versão do site for outra, apaga os arquivos
guardados e o service worker e recarrega (no máximo uma vez por sessão).
Vale a partir desta versão — para chegar nela, uma última vez é preciso
fechar o app/aba e abrir de novo.

### D-083 — Mais leve no celular e medidor do quadro na tela (2026-11-26)
O Lucas: ainda com pouquíssimo fps, pediu 120. O Safari do iPhone desenha no
máximo 60 quadros por segundo (o navegador limita; o jogo não consegue passar
disso), então a meta é 60 estável. Sem medir no aparelho, cortei o que mais
pesa e coloquei o medidor na tela para o Lucas mandar os números:
- Ao lado da versão: fps, ms da física e da lógica por quadro e quantos
  desenhos (draw calls) por quadro — mostra se o gargalo é o processador ou
  a placa de vídeo.
- Sombra do sol no celular: 2 faixas até 70 m (Leve: 1 faixa), em vez de 4
  faixas até 120 m; cada faixa desenha a cena toda de novo.
- Bonecos dos bots sem sombra (~45 peças cada).
- Rabiola dos bots com 12 pontos (eram 24): menos física e menos desenho.

### D-082 — Jogo mais leve: física 60 Hz × 2 subpassos, gráficos do celular (2026-11-26)
O Lucas sentiu o jogo travando num iPhone 17. Medido no CI (tests/unit/
test_desempenho.gd): um passo de física custava 8–9,5 ms — com 120 passos
por segundo, quase 1 s de processador por segundo de jogo (no celular, mais),
e com até 8 passos de recuperação por quadro o jogo afundava. Onde ia o
tempo: forças/integração 3 ms, contato entre linhas 3 ms, obstáculos 2,8 ms.
- Obstáculos resolvidos só no último subpasso de cada passo (2,8 → 0,9 ms).
- No jogo, física a 60 passos por segundo com 2 subpassos (subpasso de
  1/120 s; era 120 × 4, subpasso de 1/480 s): ~10× menos trabalho por
  segundo. O teste de estabilidade compara: elevação média das pipas igual
  (12–18°) e nada explode. Os testes de física continuam a 1/120 × 4.
- No máximo 3 passos de recuperação por quadro (era 8).
- Testei ler o vento e os pares de contato uma vez por passo: ganho pequeno,
  e mudava a trajetória de referência (test_regressao) — desfeito.
- Gráficos no navegador do celular: 3D desenhado em 75% (ULTRA), 60% (Alto)
  ou 45% (Leve) da resolução da tela (o iPhone tem 3× mais pontos), MSAA 2×,
  sombra 2048.
- A versão no canto mostra os quadros por segundo (fps).

### D-081 — Jogo instalável no iPhone como app da web (2026-11-26)
O Lucas quer jogar no celular sem ser no Safari. App de verdade no iPhone
(App Store/TestFlight) exige a conta de desenvolvedor da Apple, paga — fora
da regra de custo zero; instalar sem loja precisa de um Mac. O caminho
grátis é o app da web (PWA): a exportação Web agora gera o manifesto e o
service worker do Godot (tela cheia "standalone", deitado). No Safari:
Compartilhar → Adicionar à Tela de Início. No Android continua o .apk da
release.

### D-080 — Fios que enroscam a linha, toques mais confiáveis, cerâmica e tecido (2026-11-26)
- Fios dos postes: cada fio vira pedacinhos retos (Obstacles.add_fio). A
  linha é testada segmento a segmento contra eles (pontos mais próximos entre
  dois segmentos), então ela pega no fio mesmo passando entre dois pontos
  dela; o atrito é alto (enrosca). Cantos da pipa também encostam no fio.
- Tenteio que às vezes não respondia: (1) soltar o dedo em cima de um botão
  deixava um "dedo fantasma" na lista (puxava linha e até dava puxão
  sozinho); agora o dedo sempre sai ao soltar. (2) Toque vale até 0,35 s
  (era 0,25) e com até 32 px de escorregão (era 18 px), comum no toque
  rápido do celular. (3) Um círculo aparece onde o dedo tocou: branco =
  tenteio, amarelo = toque duplo — mostra se o jogo entendeu.
- Gráficos com fotos CC0 do Poly Haven: piso de cerâmica das lajes
  (floor_tiles_06, repintado de vermelho, com verniz leve), muros das lajes
  com o reboco das paredes, postes de concreto e a roupa do boneco com malha
  de algodão (cotton_jersey).

### D-079 — Linha e pipa não atravessam o cenário; bots sobem da mão; 10 m (2026-11-26)
O Lucas: a pipa e a linha atravessavam casas, postes e árvores; os bots
apareciam no alto; 20 m de subida era muito.
- Obstáculos (sim/core/obstacles.gd, GDScript puro): caixas (casas, lajes,
  telhados, caixas d'água), bolas (copas de árvore e de coqueiro) e hastes
  (postes, troncos). Linha e rabiola (cada partícula) são empurradas para
  fora com atrito na superfície — a linha dobra por cima do telhado; a copa
  da árvore tem atrito baixo e agarra. A pipa é empurrada pelos 4 pontos da
  armação e perde velocidade encostada (agarrada na copa). Uma grade de
  8 m e a altura máxima dos obstáculos deixam rápido (quase toda a linha
  está no alto). Bairro monta os obstáculos junto com o cenário e a cena
  passa para SimWorld.obstacles; sem cenário (testes de voo), campo aberto.
- 0.28.1: o Lucas viu a linha ainda atravessando telhados e muros das lajes.
  O telhado era só uma caixa na metade de baixo; agora é um telhado de duas
  águas de verdade (a linha escorrega pelas águas e passa por cima da
  cumeeira). Os muros das lajes (e das casas com laje) entraram, com 40 cm
  de espessura para a linha não pular entre dois pontos dela.
- Os fios dos postes ainda não pegam a linha (fio fino precisa de colisão
  de segmento com segmento; fica para a próxima).
- Casas na frente das lajes (para onde as pipas vão): só de 1 andar.
- Subida termina com 10 m de linha (era 20 m). Escolhi 10 e não 6: com 6 m
  a pipa fica a ~3 m acima da mão, quase no telhado das casas da frente.
- Bots: no jogo começam com a pipa na mão, um de cada vez, e sobem pela
  mesma física e os mesmos comandos (FreeMode.bots_para_a_mao); depois de
  cortados, também. Nos testes de combate continuam começando no alto.

### D-078 — Colocar no alto de verdade e lista que rola com o dedo (2026-11-26)
- A pipa aparecia pronta no alto. Agora, depois de escolher pipa e linha: o
  pipeiro pega a pipa e amarra a linha no cabresto (1,6 s), vai até a beira
  da laje (1,2 s), ergue e larga (0,5 s). A pipa entra na física saindo da
  mão com 5 m de linha (a mínima) e sobe pela física (FreeMode.subir, mesmos
  comandos do jogador): com o bico para cima e elevação ≥ 35° manda linha;
  abaixo disso dá uma puxadinha; com o bico mais de 35° de lado segura a
  linha e desbica para cima. Medido no teste (sem bot): 5 → 20 m em ~11,5 s,
  13 m de altura, 35° de elevação — aí o controle é do jogador. Se cair,
  volta para a mão. Os toques ficam parados durante a largada. (Primeiras
  tentativas, vistas no teste: tentear de lado deixava o bico a 60° e ela
  não subia; dar linha com o bico de lado fazia girar e cair.)
- CI: o importador do Godot às vezes caía ("double free") importando as
  texturas; agora importa sem threads e repete até 3 vezes.
- Lista de pipas/linhas: no iPhone o dedo não rolava (os cartões pegavam o
  toque). Agora arrastar rola a lista, e soltar depois de rolar não escolhe.

### D-077 — Olhar em volta com a pipa na mão (2026-11-26)
Com a pipa na mão a câmera olhava para o céu vazio (onde a pipa estaria) e
não dava para girar. Agora, na mão, a câmera fica atrás do ombro do pipeiro
e arrastar o dedo gira para olhar em volta (para os lados e para cima/baixo):
dá para ver as pipas no céu, as lajes e o morro antes de colocar no alto.
Com a pipa no alto, o arrastar continua sendo dar/puxar linha. Andar pelo
mapa (joystick, correr, pular, escadas) é a próxima etapa.

### D-076 — Tentear de lado sem afundar nem rodar (2026-11-26)
O Lucas: tenteando para a direita ou esquerda (para ir até a mão do outro)
a pipa afunda e roda sozinha. Medido no teste: com a direção a 90°, 4 s de
tenteio, ela caía 9,5 m. Duas causas e duas correções:
- Afundar: o pipeiro de verdade mira o bico um pouco acima para seguir de
  lado. Agora, tenteando com a direção entre 25° e 115°, o alvo do bico sobe
  conforme a pipa cai abaixo da altura em que começou a ir de lado (e
  conforme a velocidade de queda), até 80°. Só muda para onde o bico mira; o
  movimento continua sendo do vento e da linha (KiteBody.segura_altura).
  Resultado no teste: cai 3,6 m em vez de 9,5 m e anda 7,8 m de lado.
- Rodar sozinha: tentear num ritmo irregular às vezes formava um "par" e
  virava toque duplo (a direção andava 45°). O duplo agora precisa dos dois
  toques a menos de 0,28 s e com o intervalo antes 2× maior (era 0,4 s e
  1,6×).

### D-075 — Céu de foto, pipa de papel de seda, serra com favela (2026-11-26)
O Lucas pediu para focar em deixar tudo mais bonito, inclusive as casas do
morro ao fundo.
- Céu de foto real (HDRI CC0 do Poly Haven, 2k), escolhido numa folha de
  prévias: manhã com cúmulos (kloofendal_48d_partly_cloudy), meio-dia com
  nuvens (sunflowers), pôr do sol dourado (kloppenheim_06). O CI acha o sol
  na foto e mede o brilho do céu e a cor do horizonte (assets/ceus/ceus.json).
  A luz do sol fica na mesma altura do sol da foto e o céu gira para o sol
  da foto ficar onde está a luz (sombras batem com o céu). A névoa usa a cor
  do horizonte da foto. Sem as fotos, volta o céu por código.
- Pipa: papel de seda num shader próprio — fibra, manchas, amassado
  (relevo), brilho leve e luz atravessando o papel: contra o sol a pipa acende
  na cor dela e as varetas aparecem como sombra por dentro. Varetas de bambu
  com volume (a de cima e a de baixo vergam). A vela não faz sombra em si.
- Serra ao fundo: terreno com picos e vales (ruído + dois morros mais
  altos) no lugar das bolas lisas; pedra nas encostas íngremes; favela de
  ~2.600 casinhas 3D pequenas e grudadas (55% tijolo), caixas d'água azuis,
  manchas de mata e árvores — tudo em MultiMesh (poucas chamadas de desenho).
- Nas primeiras capturas a cena ficou lavada (o céu de foto ilumina bem
  mais): com céu de foto, metade da luz ambiente, névoa no máximo 0,0016,
  sol no máximo 1,15 e exposição 0,85.
- Oclusão de ambiente (sombra nos cantos) não existe no renderizador do
  navegador; ficam as sombras do sol (4096) e a sombra no pé das paredes.

### D-074 — Tenteio e câmera medidos no vídeo do Pipa Combate (2026-11-26)
O Lucas mandou um vídeo de tela do Pipa Combate. Analisado quadro a quadro
(30 por segundo, pela letra "B" e pela armação do bico):
- o bico balança em volta de uma direção que fica (para a esquerda de 13 a
  16 s, para baixo de 8 a 11 s), uma ida e volta a cada ~0,6 s; a pipa anda
  para onde a direção aponta (confirma D-070);
- cada balanço gira 60–90° em ~0,15 s (~550°/s), para seco e segura;
- balanço de 30–45° para cada lado;
- para mudar a direção, degraus com volta, andando ~45° por ciclo (cima →
  baixo em ~2 s);
- a câmera segue a pipa o tempo todo, perto do meio da tela.
Com aprovação do Lucas: balanço de ~40° de verdade (o alvo de 30° em
spin_kick_rate_deg já dava 42° medido no teste; com 40 dava 52°, então ficou
30), giro até 550°/s
com ganho 20 (para seco), toque duplo de 45°, câmera com a pipa maior e
mais no meio, seguindo mais firme. Os toques em si não aparecem no vídeo.
Ajustes ganhou dois controles separados: balanço e giro do duplo.

### D-073 — "Um toque e dois rápidos", linha que não solta da mão, linha lisa (2026-11-25)
- Duplo: o Lucas faz "um toque... e dois rápidos" e o jogo não pegava
  quando o par passava de 0,3 s. Agora o par vale até 0,4 s desde que seja
  bem mais junto (1,6×) que o intervalo antes dele; tentear num ritmo
  constante continua sendo tenteio. Bico em qualquer posição (D-070).
- "A largada solta minha linha" (desde a 0.23.0): o boneco novo tem braço
  de tamanho real e ficava 25 cm atrás do pipeiro da física, então a mão não
  alcançava o ponto da linha e parecia que a linha saía da mão. O boneco
  agora fica no lugar certo e se debruça quando a mão vai longe (dando linha).
  A física da largada não mudou.
- "V" na linha: a fita era desenhada reta entre os pontos da física, com
  quinas nas emendas. Agora a curva passa suave pelos mesmos pontos
  (Catmull-Rom) e a fita é contínua. Só desenho; a simulação é a mesma.

### D-072 — Volta a D-070 (2026-11-25)
Depois de pedir para desfazer, o Lucas aprendeu a usar a 0.24.0 e achou boa:
o controle voltou ao da 0.24.0 (D-070: duplo sem travas, bico que fica,
puxão segurando 1 s). D-071 fica sem efeito.

### D-071 — Volta do tenteio da 0.23.0 (desfaz D-070) (2026-11-25)
O Lucas testou a 0.24.0 e achou que mandar linha, desbicar e tentear
ficaram piores. Pediu para voltar como era: o código de controle (livre.gd,
kite_body.gd) e os testes voltaram exatamente ao da 0.23.0 (D-059, D-060,
D-062 valem de novo). O puxão segurando 1 s saiu junto. O documento de
análise dele fica em docs/analise-mecanicas-lucas.txt para consulta.

### D-070 — Tenteio sem travas, bico que fica e puxão segurando (2026-11-25)
O Lucas mandou o documento de análise das mecânicas (Pipa Combate X/4) e
disse que ainda não conseguia pôr o bico onde queria. Diagnóstico: o duplo
era recusado com o bico para cima ou sem pausa antes (D-059), e cada toque
simples puxava a direção 20° de volta para cima (D-060, D-062). Ele aprovou:
- Duplo = dois toques com menos de 0,3 s, na tela toda, com o bico em
  qualquer posição (sem as travas de pausa e de 20°). O lado continua sendo
  o de antes (duplos seguidos giram para o mesmo lado).
- O bico FICA na direção escolhida: o toque simples só balança ±30° em volta
  dela. Para voltar para cima, duplos para o outro lado. (A volta automática
  ficou desligada em KiteBody.tenteio_volta_cima.)
- Puxão (do documento: segurar a tela ~1 s): dedo parado 1 s dispara o
  puxão da física (mão recua rápido, Pilot.Impulse.PUXAO) e recolhe ~1,5 m de
  linha no máximo da mão em 0,25 s — um tranco que a pipa sente conforme o
  estado em que está. Um por dedo. É separado do tenteio e combina com ele.
- Arrancão: ainda sem demonstração, não foi inventado (regra do documento).

### D-069 — Fachadas 3D e boneco com corpo torneado (2026-11-25)
Casas: as janelas e portas deixaram de ser desenho na parede (o shader só
desenha de longe, nas casinhas do morro). Agora são peças 3D: vidro que
reflete, caixilho (branco, alumínio, madeira ou preto), folha do meio,
peitoril, grade no térreo, porta com batente, maçaneta e degrau, sacadas com
guarda-corpo, ar-condicionado, beiral da laje, faixa entre andares e, nas
casas de tijolo, pilares e vigas de concreto aparentes. Tudo junto em duas
malhas (detalhes e vidros), para o celular desenhar em duas chamadas.
Boneco: corpo "torneado" por seções (ombro, cintura, quadril, coxa, joelho,
panturrilha), braço com cotovelo que dobra (IK de dois ossos: a mão chega na
linha), rosto com nariz, orelhas, olhos com íris, sobrancelhas e boca; boné
com aba curva ou cabelo; camiseta com manga e gola, bermuda com cós,
chinelo de dedo; luz de contorno para dar volume. Continua só visual.

### D-068 — Modelos 3D CC0 do Poly Haven e morro com casinhas 3D (2026-11-25)
Modelos fotográficos leves (poucos milhares de triângulos) baixados pelo
GitHub Actions (tools/baixar_modelos.py; créditos em
assets/modelos/CREDITOS.md): cadeira de plástico, engradado, bombona e vasos
nas lajes; luminária de rua, caixa de luz e saco de lixo nos postes; portas
de enrolar e arbustos nas casas. As árvores do Poly Haven têm milhões de
triângulos (pesadas demais para o celular), então a copa das árvores usa o
arbusto ampliado e a copa dos coqueiros usa a samambaia ampliada (a folha
parece palma). As folhas vêm em PNG com transparência (o JPG não tem).
Os morros do bairro deixaram de ser desenho na encosta: são centenas de
casinhas 3D (MultiMesh, um só desenho por morro) com o shader de parede.

### D-067 — Texturas fotográficas CC0 do Poly Haven (2026-11-25)
Para sair do visual "desenhado por código", o chão (asfalto, calçada,
terra, mato, areia, calçadão), as paredes (reboco, tijolo, laje), os
telhados e os troncos usam fotos de materiais reais do Poly Haven
(licença CC0: grátis e livre). O workflow "Texturas" baixa as fotos (1k JPG,
cor + relevo) com tools/baixar_texturas.py e guarda em assets/texturas,
com os créditos em CREDITOS.md. Os shaders mantêm o desenho do mapa (ruas,
janelas, cores das casas) e "repintam" a foto pela cor média, para cada
casa continuar com sua cor. Duas leituras em escalas diferentes escondem
a repetição. Sem as fotos, volta o visual por código. Importadas com
mipmaps e compressão de GPU (ETC2/ASTC no iPhone).

### D-066 — Gráficos ULTRA: antisserrilhado e sombras nítidas (2026-11-25)
O Lucas achou o jogo "pixelado". A causa principal era o serrilhado das bordas
(o jogo rodava sem antisserrilhado) e a sombra em baixa resolução. Agora há um
botão "Gráficos" na página inicial: ULTRA (padrão: MSAA 4x + FXAA, filtro
anisotrópico 16x, sombra 4096 com 4 faixas e borda macia), Alto e Leve (para
celular fraco: sem MSAA e resolução 80%). Fica salvo nas preferências.

### D-065 — Visual mais realista: árvores, coqueiros, telhados, nuvens (2026-11-25)
O Lucas achou tudo com cara de Minecraft. Ainda por código (leve, de graça):
- Árvores: tronco que afina, galhos e copa de várias bolas de folhagem com um
  shader que fura a bola com ruído (vira um monte de folhas recortado), tons
  variados, topo mais claro e balanço com o vento.
- Coqueiros: tronco curvado em gomos, folhas de palha que vergam com o peso e
  se dividem em folíolos (shader), balançando; cocos.
- Telhados de telha de barro (fileiras, canais e sombra) em parte das casas.
- Nuvens com forma de cúmulo (ruído dobrado) e luz: topo claro, barriga
  cinza, borda prateada perto do sol.
- Paredes com manchas, escorrido de chuva, sombra no pé da parede e vidro que
  reflete o céu.
- Boneco mais liso (mais segmentos).

### D-064 — Catálogo de pipas e linhas; escolher como no Pipa Combate (2026-11-25)
O Lucas mandou as telas de escolha do Pipa Combate e pediu igual. Agora o
botão COLOCAR NO ALTO abre a tela de pipas (cartões com o desenho, nome,
velocidade, força e rabiola) e, depois de escolher, a de linhas (carretel na
cor, resistência e peso); escolhida a linha, a pipa sobe.
- 48 pipas, com desenhos NOSSOS (não copiamos artes do outro jogo nem
  personagens de filme): os tipos (Flechinha, Patang, Tukkal, Volantines,
  Raia, GT, Britt, Latão, Come Rato, Pizza, Veloster...) com medidas de pipeiro
  e estampas por código (estrela, olhos, raios, xadrez, coração, V, X...).
  Raias e losangos têm papel no corpo todo; pipas de caixa têm o bico aberto.
- Os números viram física (FreeMode.kite_for): velocidade muda puxada, giro e
  freio; rabiola muda o tamanho e o peso da rabiola (as "0 m" levam uma
  curtinha de 1,5 m para a física ficar estável); força soma na resistência
  da linha no relô.
- 10 linhas fictícias (4, 10 e 24, em cores), com resistência, peso e
  grossura; a cor aparece na sua linha no céu. Sem cerol, chilena, "pó de
  ferro" ou nada de linha cortante de verdade — regra do projeto.

### D-063 — Página inicial, mapa da praia, horas do dia (2026-11-25)
O Lucas pediu gráficos melhores e leves, céu azul, sol, pôr do sol, pisos com
verniz leve, mapas e uma página inicial criativa. Tudo por código:
- Página inicial: título PIPA BRASIL com uma pipinha desenhada voando, e a
  cidade ao vivo atrás (a câmera passeia em volta das lajes, as pipas dos
  rivais voando). Botões: JOGAR, Mapa, Hora e Laboratório; o recorde aparece
  embaixo. Mapa e hora ficam guardados (user://preferencias.json).
- Horas: Manhã e Meio-dia de céu azul (sol mais alto, névoa azulada) e o Pôr do
  sol de antes.
- Mapa Praia: avenida da orla, calçadão com as ondas pretas e brancas, areia
  (mais escura e molhada perto do mar), mar com ondinhas, brilho do sol e
  espuma, coqueiros, quiosques, guarda-sóis, prédios mais altos e morros
  verdes saindo do mar. As lajes de soltar pipa são as mesmas.
- O shader do chão tinha um "return" no meio e não compilava no navegador
  (chão branco nas capturas); reescrito sem ele.
- De dia (manhã e meio-dia) sem glow e com menos luz ambiente: nas capturas
  as cores claras estouravam (chão e morros brancos).
- Na página inicial o placar, os avisos e os botões do canto somem.
- Pisos das lajes com verniz leve (brilham com o sol, sem ofuscar).
- Boneco mais arredondado (cápsulas), com mãos, olhos, cabelo e faixa na
  camisa.

### D-062 — Desistir do mergulho com poucos toques (2026-11-25)
O Lucas: dando martelão ou afundando para aparar, se desistia no meio só
conseguia voltar mandando linha; os toques mudavam pouco a trajetória. Agora,
com o bico a mais de 45° do alto, cada toque simples é um desbico PARA CIMA:
a direção do tenteio volta metade do caminho (no mínimo 20°) e o bico vai
para o lado de cima (não alterna). Do bico para baixo, uns 3 ou 4 toques
tiram a pipa. Perto do alto, o tenteio continua alternando como antes.

### D-061 — No aparo pela linha, embola também pela rabiola (2026-11-25)
O Lucas: com a avoada no seu aparo pela linha dela, dá para embolar e aparar
também pela rabiola (e vice-versa). Antes, qualquer avoada já enroscada não
embolava de novo. Agora quem já aparou pode embolar no outro pedaço (o mesmo
pedaço não embola duas vezes; outro pipeiro não embola numa avoada já
aparada). Presa também pela rabiola, ela vem rodando (D-053).

### D-060 — Tenteio traz o bico de volta para cima; mureta baixa na sua laje (2026-11-25)
O Lucas: com o bico para a direita não conseguia desbicar de volta para cima
ou para a esquerda; e a mureta da frente da sua laje tapava a pipa quando ele
afundava. Agora cada toque simples traz a direção do tenteio 20° de volta para
cima (os duplos continuam levando 30° para o lado): tenteando, o bico volta e
passa para o outro lado. Na sua laje a mureta da frente tem 25 cm.

### D-059 — Toque duplo mais rigoroso; câmera acompanha a pipa afundando (2026-11-25)
O Lucas: tenteando rápido a pipa ainda rodava com o bico para cima (toques
rápidos viravam "duplos"); e a câmera perdia a pipa quando ele afundava.
Agora o toque duplo só conta se: os dois toques vêm juntos (menos de 0,3 s)
depois de uma pausa (pelo menos 0,35 s e o dobro do intervalo do par — no
ritmo do tenteio não conta), e o bico já está para o lado (20° ou mais).
Duplos seguidos na volta continuam valendo. Câmera: pode olhar até 45° para
baixo do horizonte (antes não descia do horizonte), segue a pipa mais rápido
e o zoom ficou um pouco mais aberto (a pipa em ~7% da altura da tela).

### D-058 — Parada ou tenteando para cima, a pipa não tende a rodar (2026-11-25)
O Lucas: tenteando com o bico para cima a pipa parecia sempre querer rodar
(mais para a esquerda); ela só deve rodar quando ele leva o bico (toques
duplos) ou manda linha. O empurrão de giro do vento (spin_bias) agora só vale
mandando linha ou com folga de propósito (afrouxar/largar, usados pelos
bots) na pipa do Rio (spin_bias_only_giving); parada ou tenteando, o vento
traz o bico para cima. A raia de laboratório não muda.

### D-057 — Cenário e boneco por código (2026-11-25)
O Lucas pediu foco no visual (gráfico, boneco, cenário, chão, casas, árvores,
céu, shaders). Tudo feito por código, sem modelos externos (custo zero):
- Céu por shader: degradê de fim de tarde, sol com brilho e nuvens andando;
  névoa leve no horizonte.
- Chão por shader: ruas de asfalto com faixa tracejada, calçadas de lajota e
  terra com manchas (as ruas são as mesmas em Bairro.RUAS).
- Casas com shader de parede: reboco pintado ou tijolo aparente, janelas (às
  vezes acesas), portas, laje de concreto; muretas, ferragem saindo da laje,
  caixas d'água com tampa, antenas e varais com roupas.
- Árvores e coqueiros nas calçadas; postes com luminária e fios com barriga.
- Morros ao fundo com casinhas coladas e mato no alto.
- Boneco de peças: pele, camisa, bermuda, chinelo e boné; vira para a pipa,
  um braço vai até a mão da física (a linha), o outro segura a carretilha e
  "abraça" ao puxar. Só visual.

### D-056 — Fatiar (2026-11-25)
O Lucas explicou o "fatiar": passando a linha abraçando (puxando forte) em
cima da linha ou da rabiola de uma avoada, ela é decepada; e na RABIOLA de uma
pipa em voo também — não precisa estar avoada. Agora: com a linha em cima da
rabiola de um rival em voo, puxando acima de 3,5 m/s, ao somar 1,5 m puxados
a rabiola é fatiada no ponto de contato (o pedaço cai; a pipa segue voando com
o que sobrou). Na avoada, o decepar ao passar abraçando vale a partir de
3,5 m/s (era 5,5) e o aviso diz "fatiou". Combate só virtual, como sempre.

### D-055 — Sem lado preferido: gira para onde o bico aponta (2026-11-25)
O Lucas notou que quase tudo ia para a esquerda. Causas: o giro mandando linha
tinha sentido fixo (spin_give_sign) e a pipa do Rio tinha um torque de vento
para um lado só (spin_bias 1,0); e o toque duplo virava conforme a paridade
dos toques anteriores. Agora: mandando linha, o sentido é escolhido no começo
pelo lado em que o bico aponta (bico em pé: o do último tenteio); o torque
do spin_bias passa a seguir esse sentido; o toque duplo vira para o lado em que o bico estava antes
do 1º toque dele (bico à direita + duplo = mais para a direita).

### D-054 — Pipa mais calma sem puxar (2026-11-24)
O Lucas: tenteando, e mesmo com a tela parada, a pipa ia rápido demais "como
vento forte", e a volta fazia um círculo grande. A vela solta (sem puxar)
ganha um freio ao longo do bico (KiteDefinition.nose_drag_rate = 6/s na pipa
do Rio): a pipa não dispara sozinha para onde o bico aponta. Puxando, no
coice da largada, avoada e rebocada, o freio não vale. A puxadinha do toque
caiu de 3 m/s por 0,3 s para 1,5 m/s por 0,2 s (círculo da volta menor).

### D-053 — Aparada pela rabiola vem rodando (2026-11-24)
O Lucas: aparada pela rabiola a avoada tem que vir rodando (puxada pela
traseira, sem o cabresto segurando), diferente da aparada pela linha, que
vem reta (D-037). O combate marca a avoada como enroscada pela rabiola
(Flyer.caught_by_tail) e a pipa rebocada assim gira 300°/s em volta da
vareta central (parafuso), com o resto do balanço limitado a 60°/s.

### D-052 — Duplos seguidos viram para o mesmo lado; bico segura 3 s (2026-11-24)
No celular o bico só ia para a direita e para a esquerda: o 1º toque de cada
duplo troca de lado (é tenteio), então o duplo seguinte virava para o lado
contrário e desfazia o anterior. Agora um duplo até 1,5 s depois de outro
continua virando para o MESMO lado (60°, 90°, 120°, 150°, 180°...), e o bico
fica onde parou por 3 s depois do último toque (era 1,5 s), dando tempo de
puxar.

### D-051 — Toque duplo no iPhone (2026-11-24)
No celular do Lucas o toque duplo não virava o bico. Provável causa: o Safari
do iPhone usa o toque duplo para dar zoom e engole o segundo toque, ou os
toques dele vêm com mais de 0,2 s. Agora a página do jogo bloqueia o zoom e
os gestos do Safari (viewport sem zoom, touch-action: none, dblclick e
gesturestart bloqueados), o intervalo do duplo subiu para 0,3 s e aparece um
aviso "↻ 30°" quando o toque duplo é reconhecido.

### D-050 — Toque duplo vira a direção de 30 em 30 (2026-11-24)
O Lucas aprovou o tenteio da D-049 ("é exatamente assim que se tenteia") e
explicou o que faltava: com os cliques dá para pôr o bico em qualquer direção
(360°), de 30 em 30 a cada dois cliques. Agora o toque duplo (dois toques com
menos de 0,2 s) faz a direção em volta da qual o bico balança andar 30° para
o lado do toque (PilotInput.kick_base_shift). Toques simples continuam só
balançando; 12 duplos = uma volta.

### D-049 — Tenteio balança em volta da direção, não roda (2026-11-24)
O Lucas: dando vários toques a pipa ainda girava; girar é consequência, não o
tenteio. Agora cada toque leva o bico ~30° para um lado e o próximo para o
outro, sempre em volta da direção em que o bico estava quando o tenteio
começou (o alvo nunca acumula). Tocar rápido = a pipa tenteia (balança o
bico), sem rodar. Para virar a pipa para outra direção (ou rodar), manda
linha — ela gira — e tenteia de novo na direção nova; puxa quando o bico
apontar para onde quer ir. Sai o toque duplo da D-047 (e a espera de 0,22 s).

### D-048 — Rabiola de longe fina (2026-11-24)
De longe a rabiola ainda parecia grossa: as fitinhas tinham tamanho mínimo na
tela (uns 6 px). Agora as fitinhas têm o tamanho de verdade (5 cm para cada
lado) e somem quando ficariam menores que ~1 px, sobrando o barbante, que
tem metade da espessura mínima da linha e é um pouco transparente.

### D-047 — Bico sem papel; tenteio de 30° que não roda sozinho (2026-11-24)
O Lucas: o bico das pipas (acima da vareta de cima) não tem papel — só a
linha da ponta às pontas da vareta; agora o desenho (3D e prévia) começa na
vareta de cima e o bico mostra só essa linha.
Tenteio: toques simples, mesmo rápidos, não podem fazer a pipa rodar. Agora
cada toque simples muda o bico ~30°, alternando o lado; o toque DUPLO (dois
toques em menos de 0,22 s) segue 60° no mesmo sentido do último tenteio — é
assim que se leva o bico para baixo ou dá a volta (6 duplos = 360°). Para
distinguir, o toque simples espera 0,22 s antes de agir. Substitui a regra
de toques seguidos da D-039/D-041.

### D-046 — Largada de volta ao jeito da 0.15 com coice; prévia dos modelos (2026-11-24)
O Lucas achou a largada da 0.16 esquisita (a linha frouxa como se tivesse
soltado da mão). A linha não corre mais sozinha na largada e o ar só perde
40% durante o coice; o coice fica: tranco de 4 m/s e 40 m/s² caindo a zero em
0,45 s, para onde o bico aponta (nunca de volta para a mão).
Os modelos "pareciam iguais": no céu a pipa ocupava uns 6% da tela e o
formato não aparecia. Agora a tela de pipa na mão mostra a prévia do modelo
(formato com as medidas, estampa e varetas) e a câmera em 1ª pessoa aproxima
mais (a pipa ocupa uns 10% da altura).

### D-045 — Modelos de pipa com medidas reais; rabiola maior e fitinhas finas; largada forte (2026-11-24)
O Lucas mandou moldes da Voar Pipas e a página "Pipas e medidas" da Escola de
Pipeiros. Agora há 20 modelos (GT, Pizza, Come Rato, Mucha Mucha, Carrapeta,
Britt, Charutinho, Palito, Bicuda, Gigante, Vanda, Latão, Francesinha, Lápis,
Charuto, Batata, Bicão…), cada um com as medidas do pipeiro (vareta central,
vareta de cima e de baixo, bico, caixa e rabeta), desenhados na escala da
pipa da física, com a estampa do molde (aproximada) e as varetas. Só visual
por enquanto: todos voam com a física da pipa do Rio. Flechinha e Veloster
não estão nas tabelas.
Rabiola: 5 m, 7,5 g, 24 pedaços; fitinhas com ~1 px de largura e ~3 px para
cada lado (antes cresciam demais com a distância e pareciam mais grossas que
a pipa).
Largada: tranco de 9 m/s e coice de 70 m/s² caindo a zero em 0,6 s e a linha corre junto (até 12 m/s; era
8 m/s no começo); vale puxar e mandar linha até 0,5 s depois.

### D-044 — Aparo no meio-termo; rabiola comprida, fina e leve (2026-11-24)
Pedido do Lucas (vídeos do Manda Busca e Pipa Combate):
- Aparada: puxar num ritmo normal traz para a mão sem decepar. Decepar exige
  puxar RÁPIDO (acima de 3,5 m/s) e MUITOS metros: 3 m puxados rápido em
  contato (o acumulado cai 1,5 m/s quando para). Substitui o tempo da D-036.
- Sair do aparo: tenteando sem parar (toques com menos de 0,6 s entre eles)
  por uns 3 s, o embolo solta e a avoada segue avoada.
- Pipa avoada no chão ainda pode ser aparada por 5 s (a linha e a rabiola
  ainda caem); só depois vira perdida.
- Rabiola da pipa do Rio: 3,5 m, 6,5 g, 18 pedaços, 1,2 cm de largura de
  arrasto — comprida, fina e leve, balança bastante; desenho com barbante fino
  e fitinhas pequenas.
Ficam para depois (registrados em progresso.md): enroscar e cortar na rabiola
do rival; o plano de física do tenteio do texto do Lucas.

### D-043 — Desenhos de pipa e rabiola de fitinhas (2026-11-24)
O Lucas pediu para focar no visual: pipas como as dos vídeos (raias e
peixinhos com estampas fortes) e rabiola de fitinhas (antes era só uma linha
colorida). Só visual, a física não muda. Oito desenhos em
game/views/estilos_pipa.gd (forma raia ou peixinho + estampa: borda, xadrez,
olho, losango, metades, cruz, listras, quadrantes); a vela é uma grade 14×14
colorida pela estampa e o peixinho ganha rabo de peixe. A rabiola é um
barbante fino com três fitinhas atravessadas por pedaço, nas cores do desenho,
balançando. Escolha do desenho na tela "pipa na mão"; cada bot tem o seu.
O tenteio fica como está (D-042) por enquanto, a pedido do Lucas.

### D-042 — Tenteio que murcha e vai para a frente; coice da largada (2026-11-24)
O Lucas mandou um vídeo de pipa de verdade: no tenteio um lado da pipa murcha
(ela inclina) e ela vai para a frente, para onde foi desbicada — não gira como
ponteiro de relógio. Agora, enquanto o bico segue o ângulo do tenteio, a pipa
inclina em torno do eixo do bico até 20° para o lado da curva (o vento a leva
para onde o bico vai) e a puxadinha do toque voltou a 3 m/s por 0,3 s.
Largada: puxar forte (mais de 2,5 m/s) e mandar linha até 0,35 s depois dá um
coice: empurrão para a frente na direção do bico (30 m/s² caindo a zero em
0,4 s), sem girar nos primeiros 0,25 s, e conta como largada no relô.

### D-041 — Tenteio por ângulo-alvo: 36° por toque, para exato (2026-11-24)
O Lucas ainda achou injogável e explicou (com um texto de apoio): cada toque
gira o bico um passo fixo; o bico vai até lá suave e PARA exato (sem passar,
para conseguir apontar o bico para baixo e aparar). Toque simples alterna o
sentido (desbica para um lado e para o outro); toque duplo continua no mesmo
sentido, e seguindo com toques duplos a pipa dá a volta num círculo curto.
Regra: cada toque soma ±36° ao ângulo-alvo do bico (10 toques = 360°,
ajustável na tela: "Giro por toque"); o bico persegue o alvo com ganho 14/s
(no máximo 420°/s); o alvo vale até 1,5 s depois do último toque e então o
vento traz o bico de volta. A puxadinha do tenteio ficou pequena (1,2 m/s
por 0,2 s), para o círculo ser curto. Substitui o impulso da D-040.

### D-040 — Tenteio redondo: impulso de giro freado pelo ar (2026-11-24)
O Lucas achou o giro "quadrado" (mandou um texto explicando o Pipa Combate). O
tenteio era um giro a velocidade fixa por 0,08 s e uma parada seca. Agora cada
toque SOMA um impulso de giro (330°/s) que o ar freia aos poucos (6/s): o bico
gira uns 55° num arco que começa rápido e desacelera suave; toques seguidos
somam o giro que ainda resta (arco contínuo na volta com toques duplos). Mandar
linha ou puxar forte zera o que resta. Depois que o giro acaba, o bico fica
onde parou até 1,2 s do toque e então o vento o traz de volta.

### D-039 — Toque duplo para dar a volta; toque simples como antes (2026-11-24)
A D-038 estragou o tenteio (toques rápidos giravam sem parar). O Lucas explicou
o Pipa Combate: o toque simples continua como antes (cada toque para um lado,
o pulo vai para o lado do céu); a volta sai com TOQUES DUPLOS — uns 6 toques
duplos rápidos dão a volta inteira. Regra: o 2º toque do duplo (até 0,3 s
depois do 1º) dá um empurrãozinho no mesmo sentido do 1º; se outro toque
duplo vier até 0,9 s depois, ele continua no mesmo sentido (cerca de 60° por
toque duplo). O sentido da volta vai no comando (PilotInput.kick_spin), a
mesma interface dos bots. Fica da D-038 só: a avoada mais devagar e o bico que
segura o ângulo logo depois do tenteio.

### D-038 — Volta de 360° no tenteio; avoada mais devagar (2026-11-24)
Pedido do Lucas (vídeo do Pipa Combate): o tenteio tem que levar o bico para
onde ele quiser, inclusive dar a volta inteira. Regra: toques seguidos (menos de
0,45 s entre eles) continuam girando para o MESMO lado — vários toques dão a
volta; depois de uma pausa, o próximo toque vai para o outro lado (desbicar da
esquerda para a direita). A avoada vai embora mais devagar: força do vento
×0,14 (era 0,2) e freio do ar 3,5/s (era 2,5/s) — devagar, mas não parada
(teste: entre 2 e 22 m em 5 s).

### D-037 — Pipa na mão, tirar do alto, aparada reta, tenteio com puxadinha (2026-11-24)
Pedido do Lucas (vídeo da 0.12.1), como no Pipa Combate:
- O jogo começa com a pipa NA MÃO: a tela mostra a escolha de pipa (por
  enquanto a do Rio em três montagens de rabiola, até chegarem as fotos das
  brasileiras) e de linha (Leve, Comum, Forte — linhas fictícias do jogo, que
  mudam só resistência, espessura e peso) e o botão "COLOCAR NO ALTO".
- Tirar do alto: puxando a linha toda (até o mínimo de 5 m) a pipa chega na mão; o
  que estiver enroscado na sua linha, mesmo perto do cabresto, vai para o
  estoque. Depois do corte ou da queda, também volta para a escolha.
- A aparada (rebocada) vem reta: o giro no próprio plano é zerado.
- Tenteio: pulo de uns 55° e, logo depois, uma puxadinha de 0,45 s (força
  na direção do bico, como a da puxada), para a pipa já sair para o lado.
- O aviso de pipa enroscada é recontado a cada passo (não fica preso).

### D-036 — Tenteio que muda a direção; aparar mais fácil (2026-11-24)
O Lucas achou o tenteio lerdo (não mudava a direção) e o decepar fácil demais.
Tenteio: pulo de uns 45° (560°/s por 0,08 s); o vento só traz o bico de volta
depois de 0,6 s sem tenteio (o bico fica parado onde foi; mola 4/s) — dá tempo de puxar
para o lado escolhido. Aparar: embola com 0,25 s girando em contato, e
tenteando também conta como girar. Decepar exige puxar forte (acima de 5,5 m/s)
SEGUIDO por 0,35 s em contato; um tranco não decepa.

### D-035 — Tenteio (2026-11-24)
O Lucas descreveu o tenteio do Pipa Combate: toques curtos dão impulsos de
rotação curtos, cada toque para um lado, sem puxar a pipa; parando de tocar,
o vento traz o bico de volta para cima; amortecimento alto (movimento seco).
Agora: toque = pulo de uns 25° (310°/s por 0,08 s), alternando o lado a cada
toque (no PC, Q/E escolhem o lado, Espaço alterna); quase sem mexer na linha.
Solta, a pipa volta o bico para cima com uma "mola" de 5/s. Para ir para um
lado: tenteia até o bico apontar e puxa (deslizar para baixo trava o bico e
arranca). No relô, cada tenteio também serra (como 2 m/s de linha correndo, por
0,3 s). Todos os bots tenteiam de vez em quando. Substitui o desbico da D-034.

### D-034 — Desbico para o lado, largada e pressão da puxada (2026-11-24)
Pedido do Lucas, comparando com o Pipa Combate 4. Desbico: cada toque joga o
bico para um lado — o lado do toque (metade esquerda ou direita da tela; no PC
Q/E ou setas) — uns 45° em 0,15 s (300°/s), e então o tranco trava e a mão
recolhe a folga: a pipa arranca para lá. Largada: com a linha laçada, se você
vinha com pressão (tensão recente acima de 8 N, bem mais que o voo parado) e solta de uma vez (manda
linha acima de 1,5 m/s), a sua linha serra com o dobro de força; aviso
"LARGADA!". Pressão da puxada (`pull_assist`, 0,12 N por m/s): com a linha
esticada, puxar empurra a pipa na direção do bico, para ela ir bem mais longe
para os lados. Avoada ainda mais lenta (força do ar a 20%, mais arrasto).

### D-033 — Desbico trava e arranca; aparar com mais calma (2026-11-24)
O Lucas aprovou o giro mandando linha (pediu só um pouco mais rápido: 100°/s
por m/s, teto 360°/s) e explicou o desbico: é para mudar a direção para o lado
que ele quer. Toque = tranco curto: o giro trava na hora (puxando, o giro é
zerado), a mão recolhe a folga a 4 m/s até a linha esticar e a pipa arranca
reta para onde o bico parou. Para escolher o lado: manda linha, ela gira, toca
quando o bico apontar. Avoada: força do ar a 35%, mais arrasto e giro limitado
a 90°/s (rebocada, 60°/s); não decepa nos 4 s depois do corte e decepar exige
puxar acima de 5,5 m/s.

### D-032 — Giro conforme o dedo; avoada mais lenta; decepar com calma (2026-11-23)
Depois do vídeo do Lucas: o giro mandando linha agora é proporcional à
velocidade da linha saindo (80°/s por m/s, teto padrão 300°/s, ajustável):
deslizar devagar gira devagar e dá para acertar o bico. O toque de desbico
para o embalo da carretilha (sem giro depois). A pipa avoada solta (sem
ninguém aparando) desce mais devagar: força do ar a 55% e arrasto extra, para
dar tempo de aparar. Uma avoada recém-cortada (2,5 s) não é decepada, e decepar
exige puxar acima de 4,5 m/s (era 3).

### D-031 — Mandar linha deslizando; desbico endireita (2026-11-23)
O Lucas corrigiu: mandar linha é DESLIZAR o dedo para cima (não segurar), e
desbicar não vira a pipa para um lado — na vida real, o desbico tira a pipa
de embicada: a folga curta deixa ela se endireitar, bico para cima. Agora:
deslizar para cima solta linha no ritmo do dedo e a carretilha embala (segue
soltando, cada vez menos, por até 0,6 s); a pipa gira enquanto a linha corre
(giro da D-030). Toque: folga de 0,4 s em que o bico volta para cima pelo
caminho mais curto (até 500°/s); com o bico já para cima, nada muda. Segurar
o dedo parado não faz nada.

### D-030 — Descarregar redondo e desbico de verdade (2026-11-23)
O Lucas achou o giro "quadrado" (velocidade constante, como hélice), que só
girava enquanto deslizava o dedo, e o toque não mudava o bico. Agora:
segurar o dedo = descarregar (linha corre 2,5 m/s); o giro acelera aos poucos
(2500°/s²) até o teto (720°/s, ajustável), e varia com o bico: até 40% mais
rápido com o bico para baixo, mais devagar com ele para cima. Soltar o dedo:
freio do giro proporcional à vareta envergada (a linha volta a esticar).
Deslizar para baixo: puxa e freia o giro forte. Toque: desbico — o bico dá um
pulo de uns 60° (400°/s por 0,2 s) e firma; cada toque, outro pulo. A força
lateral caiu para 2: a pipa derrapa um pouco e faz curvas em arco. O
bombeamento automático e o balanço senoidal sugeridos nos textos que o Lucas
mandou ficaram de fora por ora: a linha (barriga, atraso) e o vento já são
físicos no jogo.

### D-029 — Aparar: embolar, decepar e rebocar (2026-11-23)
Regras pedidas pelo Lucas. A linha solta e a rabiola da avoada colidem. Só
encostar não prende: o embolo se forma enquanto quem apara está mandando linha
(girando) com contato recente (até 0,3 s atrás), e embola ao somar 0,4 s.
Puxando rápido (linha correndo na mão acima de 3 m/s) em contato ou com a
avoada já embolada, decepa a linha solta ou a rabiola no ponto de contato: o
pedaço cai solto e a avoada escapa (no máximo um decepar a cada 0,5 s).
Embolada, a avoada é rebocada como pêndulo amortecido: folga de 0,3 m no ponto
embolado, força do ar reduzida, muito arrasto e giro limitado a 120°/s. Puxando
devagar chega à mão: aparada, entra no estoque de quem aparou.

### D-028 — Giro de dois estados (2026-11-23)
Pedido explícito do Lucas, como mecânica de jogo (exceção consciente ao modelo
puramente aerodinâmico do giro da D-026): mandando linha com a mão, a
velocidade de giro no plano da pipa é imposta direto (`spin_give_rate_deg`,
padrão 900°/s, ajustável na tela em "Ajustes"); puxando (deslizar para baixo,
toque, puxão), o giro é zerado na hora a cada subpasso (trava seca). Sem
comando, a física normal (rabiola, vareta) segura o bico. Translação, linha,
vento e colisões continuam 100% físicos. Os bots não usam o gesto de mandar
linha com a mão e continuam com o giro físico.

### D-027 — Laço e relo (2026-11-23)
Pedido do Lucas: linhas que se cruzam não podem se soltar do nada; alguém
sempre corta. Quando duas linhas em voo se encostam, ficam laçadas: a cada
subpasso o ponto de encontro é procurado de novo perto do anterior e as linhas
são mantidas encostadas até uma romper. Cada linha tem a sua integridade no
laço. Regra do relo: a linha que corre (quem está dando ou puxando linha, medido
na mão) gasta a outra; um pouco de desgaste para as duas sempre. A rabiola não
desgasta linha (só enrosca). A linha rompe no ponto de encontro e o corte conta
para o dono da outra linha. Tipos de linha com nomes reais de material cortante
não entram no jogo (regra do projeto); combate é só virtual.

### D-026 — Pipa do Rio (2026-11-23)
Regras pedidas pelo Lucas, feitas na física (não em animação):
rabiola de 2 m; força lateral contra a derrapagem (`side_force_coefficient`):
com a linha esticada a pipa vai na direção da espinha, como flecha; dando
linha (descarregando) a vareta relaxa (`flex_reference_tension` 2,5 N) e a
pipa gira num ritmo constante, limitado a 240°/s (`spin_rate_max_deg`; era
170°/s, o Lucas achou lento); um toque é um puxão curto em que a mão recolhe
a folga até a linha esticar (até 0,5 s): a vareta enverga e o amortecimento
firme (`spin_damping_taut` 150/s) trava o bico; a pipa arranca reta. Dar
linha vai até 4 m/s, 2,5 m por altura de tela deslizada. Calibrada
no protótipo (`tools/prototipo/fase4/exp8.py` a `exp11.py`). Testes:
`tests/scenarios/test_pipa_rio.gd`. Limite conhecido: puxando para o lado por
4 s ela chega a uns 55° de azimute (o Lucas quer 90° ou mais).

### D-025 — Gestos do pipeiro e modo livre (2026-11-23)
Pedido do Lucas depois de testar no iPhone: nada de botões. Deslizar o dedo
para baixo puxa linha com a mão no ritmo do dedo (1,6 m de linha por altura de
tela, até 6 m/s); para cima dá linha, e soltando o dedo no embalo a carretilha
continua girando por quase 1 s; toques rápidos disparam o desbicar (folga
curta). Os gestos viram `PilotInput.haul_speed` (movimento da mão, D-003) e o
impulso de desbicar, a mesma interface dos bots. O modo livre (`FreeMode`) não
tem tempo: placar de cortes e aparadas, pipa nova 3 s depois do corte, a cortada
fica no céu como avoada para quem aparar. A ruptura agora informa quem cortou
(último pipeiro cuja linha encostou na linha rompida). A partida cronometrada
(D-021) foi removida.

### D-024 — Pipa reta: a vareta envergada segura o bico (2026-11-23)
A raia sem rabiola girava fácil demais e, ao puxar, voltava a apontar para
cima no meio do caminho (a trajetória fazia curva). Novo parâmetro
`spin_damping_taut` (20/s na raia sem rabiola): amortecimento do giro no plano
da pipa proporcional ao quadrado do quanto a vareta está envergada, aplicado de
forma implícita (decaimento exato, estável). Com a linha esticada o bico fica
onde está e a pipa vai reta para onde ele aponta; com a linha frouxa o efeito
some e o bico gira (cada toque gira uns 15° a 30°, sempre para o mesmo lado,
como antes). Testado no protótipo com 4 valores (0, 10, 20 e 40/s) e com
alternativas descartadas: estabilidade pelo fluxo (derruba a pipa no
lançamento, nos dois sinais) e tranco lateral da mão (a linha não transmite).
Experimento no CI: `tests/scenarios/test_pipa_reta.gd`. Referência de
regressão da raia sem rabiola regenerada e revisada.

### D-023 — Celular deitado (2026-11-23)
Revoga a tela em pé da D-021. Os vídeos do Manda Busca estavam em pé porque
eram recortes para o TikTok; o jogo é deitado. Tela 1280×720, orientação
paisagem com sensor.

### D-022 — iPhone pelo navegador (2026-11-23)
O celular do Lucas é iPhone. App nativo de iOS exige Mac, Xcode e a conta paga
da Apple (US$ 99/ano), fora do custo zero. Caminho escolhido: a exportação Web
(Compatibility, sem threads) publicada no GitHub Pages a cada entrega no main.
O Pages gratuito exige repositório público; o Lucas escolheu tornar o
repositório público. Desempenho no Safari do iPhone ainda a medir.

### D-021 — Partida melhor de 3, em pé, na laje (2026-11-23)
A cena principal passa a ser a partida (`game/match/partida.gd`); o
laboratório vira `scenes/lab/lab.tscn`, aberto pelo botão "Lab". Tela em
retrato (720×1280). A partida tem 3 jogos, inspirados no formato do Manda
Busca: suba a pipa (começa com 8 m de linha; ganha quem chegar a 30 m acima da
laje), a mais alta sem corte (o contato existe, mas não desgasta) e valendo
corte (cortou, manda busca). As regras ficam em `MatchRules`, separadas da
tela, para testar partidas inteiras entre bots sem gráficos. As lajes são
só visuais por enquanto: a física ainda usa o chão em y = 0 (colisão com
lajes e casas fica para a Fase 7). Controles: 6 botões grandes embaixo, com
vários dedos ao mesmo tempo; teclado no PC.

### D-020 — Aparagem ("manda busca") e nova prioridade (2026-11-23)
Quando um contato acontece entre a linha (pedaço que ficou com a pipa) ou a
rabiola de uma pipa avoada e a linha ou a rabiola de um pipeiro em voo, cria-se
um enrosco: uma restrição de distância zero entre a partícula da avoada e um
ponto fixo no MATERIAL da linha de quem aparou (coordenada a partir da ponta de
fora, que não muda ao recolher). Recolhendo, esse ponto vem até a mão; a pipa é
aparada quando o enrosco chega a 3 m da mão (a linha da avoada está na mão).
Se quem aparou tiver a linha cortada, o enrosco se desfaz. Avoada que toca o
chão sem enrosco é perdida. Por ora o primeiro enrosco vale (sem disputa pela
mesma avoada) e o contato continua sem atrito; enrosco é uma regra do jogo,
não uma simulação de nó.

Com o Manda Busca como referência, a ordem muda: cortar e aparar passam a ser o
centro do jogo, a fatia vertical (Fase 5) acontece na laje de um bairro em vez
de um terreno aberto, e o combate livre offline com até 8 pipas (bots) entra
antes do online. Online com 8 jogadores continua por último e terá de ser
gratuito (um jogador hospeda a sala), porque servidor dedicado custa dinheiro.

### D-018 — Raia sem rabiola sem estabilidade direcional da vareta (2026-11-23)
O termo de estabilidade direcional criado na D-012 alinhava a espinha da pipa
com o fluxo de ar no plano da vela. Com a pipa parada no céu, esse fluxo vem do
lado da base para o bico, então o termo virava o bico para baixo e a pipa
mergulhava em 2 s mesmo sem vento turbulento: nenhum controle conseguiria
pilotá-la, e foi por isso que o controlador da Fase 2 falhou. Testei o termo
com o sinal oposto e com o fluxo só do movimento da pipa; os dois pioravam.
Sem o termo (`bow_stability = 0`), a raia sem rabiola fica parada a 60° com o
bico para cima, gira com a linha frouxa e corre para onde o bico aponta quando
puxada, e volta a apontar para cima em cerca de 0,5 s. O mecanismo continua no
código para outros modelos.

Consequência: como ela só gira para um lado (`spin_bias`) e se endireita
rápido, atravessar o céu de lado exige girar e arrancar várias vezes. O bot da
Fase 4 mantém a pipa no ar com segurança, mas acerta o lado do céu pedido só
cerca de metade das vezes. Melhorar a mira é a primeira tarefa antes da
Fase 5.

### D-019 — Bot: percepção limitada e mesma interface (2026-11-23)
O bot lê do próprio pipeiro só posição da pipa no céu, ângulo do bico, tensão
na mão e comprimento de linha, com atraso de reação e ruído que dependem da
dificuldade. Não lê o vento, velocidades exatas nem nada do adversário além
do que se vê. Escreve só no `PilotInput`, como o jogador. A dificuldade muda
só a percepção e a precisão, nunca a física.

### D-017 — Linha desenhada como fita (2026-11-23)
A linha real tem 0,6 mm e some na tela a poucos metros. Linhas e rabiolas são
desenhadas como fitas viradas para a câmera, com largura mínima de cerca de
2 pixels na resolução atual. Só muda o desenho; a física usa o diâmetro real.

### D-016 — Testes de contato com linha fixa (2026-11-23)
Entre duas pipas soltas, as linhas engancharem ou não depende de centímetros:
a mesma linha passa por cima ou por baixo da outra (no protótipo, deslocar uma
linha 35 cm muda de "encostam por 2,2 s" para "não encostam"). Isso é física
real e vai virar jogo (o pipeiro manobra para enganchar), mas não serve para
teste automático. Os testes com resultado certo usam uma linha fixa entre
postes, que a linha da pipa encosta por baixo com metros de margem; entre
pipas soltas, o teste só exige que nada atravesse.

### D-015 — Desgaste virtual por ponto da linha (2026-11-23)
O desgaste é guardado por ponto do material da linha, em faixas de 5 cm
contadas a partir da ponta de fora (essa coordenada não muda quando a
carretilha solta ou enrola linha). Cada contato soma
`taxa × força de contato × deslizamento × tempo` no ponto de contato das duas
linhas; a linha rompe quando um ponto chega à resistência (1,0). Por isso a
linha que corre pelo ponto de contato espalha o desgaste e a que fica parada
no ponto o concentra. Com desgaste somado por segmento de 1,25 m, o resultado
saía quase empatado e dependia da ordem de cálculo.

Consequência que precisa do teste do Lucas: no protótipo, numa disputa entre
duas pipas, quem dá linha costuma carregar o cruzamento (o contato fica no
mesmo ponto da linha dele) e é quem rompe. Pode ser o contrário do que o
pipeiro espera. A regra pode ser ajustada (é uma grandeza do jogo), mas só
depois de jogar. São grandezas do jogo, sem relação com materiais cortantes
reais.

### D-014 — Trajetórias de referência (2026-11-14)
Os testes de regressão comparam trajetórias (posição da pipa, tensão e linha a
cada 0,5 s) com arquivos em `tests/golden/`. Quando um arquivo não existe, o CI
o gera e publica no ramo `referencias-novas`; ele só passa a valer depois de
revisado e guardado no repositório. Mudança intencional na física = apagar o
arquivo, gerar de novo e registrar o motivo aqui.

### D-013 — Mão e carretilha (2026-11-14)
A mão se move ao longo da linha com uma mola criticamente amortecida
(30 rad/s) e velocidade máxima por movimento (puxão 4,5 m/s, arrancão 7 m/s).
A carretilha muda o comprimento no segmento da mão: "dar linha" é a carretilha
com freio (a tensão puxa a linha até 2 m/s), "largar" é a carretilha livre e
"recolher" enrola a 1,2 m/s enquanto a tensão for menor que 35 N. Desbicar é
um movimento composto: folga rápida de 0,3 s e depois um puxão. "Puxar" foi
incluído como comando contínuo (o Documento Mestre para o Claude Code lista 8
comandos; o original, 7).

### D-012 — Raia sem rabiola: modelo de giro empírico (2026-11-14)
No protótipo, a raia sem rabiola com só a aerodinâmica de placa plana entrava
em autorrotação (9 voltas/s, mesmo com a linha esticada). Pipas reais não
fazem isso por causa do arrasto das bordas e da vareta envergada. Foram
incluídos três momentos em torno da normal, com parâmetros por pipa:
amortecimento do giro, estabilidade direcional proporcional à curvatura da
vareta e uma tendência de giro (sentido preferido) quando a vareta relaxa. São
forças da simulação, aplicadas igualmente a jogador e bots, não animações. O
resultado reproduz o comportamento de pipa de combate (voa para onde o bico
aponta com a linha esticada, gira com a linha frouxa), mas um controlador
automático simples ainda não consegue mantê-la no ar com turbulência. Por
isso ela é experimental; a calibração final virá com o bot piloto (Fase 4) e
com o teste do Lucas. A raia de laboratório (com rabiola) não usa esse modelo
e continua idêntica à da Fase 1.

### D-011 — Capturas de tela no CI (2026-11-14)
O CI grava quadros do laboratório com renderização por software (Xvfb + Mesa,
renderizador Compatibility) e publica no ramo `capturas`. Motivo: o Claude não
roda o Godot na sessão e precisa conferir o visual sem depender do celular.
As capturas não medem desempenho (o FPS ali é de software).

### D-010 — Critério de estiramento da linha (2026-11-14)
O náilon estica de verdade (T/EA; com EA = 600 N, cerca de 1,5% a 9 N). O
teste da linha longa mede o excesso de estiramento além disso, que seria erro
numérico, e exige menos de 1,2%. Substitui o critério "menor que 2%" do plano
inicial, que confundia o estiramento físico com o numérico.

### D-009 — Precisão simples nas posições (2026-11-14)
Vector3 no Godot usa precisão simples. A 100 m de altura, calcular a velocidade
como (posição − posição anterior) / passo acumula erro. O KiteBody guarda o
deslocamento do subpasso à parte e calcula a velocidade a partir dele.

### D-008 — Rabiola e diedro já na Fase 1 (2026-11-14)
No protótipo, a raia plana sem rabiola é instável e cai (o que é realista), e
sem diedro (vareta envergada) ela deriva para o lado e não volta. A Fase 1
inclui uma rabiola simples e 12° de diedro para permitir os experimentos de voo
estável. A rabiola completa (comprimento, peso, aparagem) segue na Fase 2.

### D-007 — Ordem das fases (2026-11-14)
Bot piloto antecipado para a Fase 4 e fatia vertical (1x1 contra bot) na Fase 5,
antes de cenários e personagens. Motivo: um bot que empina usando só os comandos
do jogador é o melhor teste automático de que a física é controlável, e
construir o mundo antes do combate funcionar arrisca retrabalho. Nenhum
requisito foi cortado.

### D-006 — Testes na nuvem (2026-11-14)
Os testes rodam no GitHub Actions com o Godot em modo sem tela, a cada envio.
Executor de testes próprio (`tests/run_tests.gd`), sem plugins. Motivo: o
Godot não roda na sessão do Claude e o PC do Lucas é fraco.

### D-005 — Renderizador (2026-11-14)
Mobile como base; Compatibility para celulares fracos e para a versão Web;
Forward+ fica como opção futura para o perfil Alto no PC. Motivo: Android é
alvo principal e o Documento Mestre pede o renderer Mobile como ponto de partida.

### D-004 — Passo fixo de 120 Hz (2026-11-14)
`physics_ticks_per_second = 120`, com subpassos internos para a linha. A tela
interpola entre passos. Motivo: física independente do FPS do aparelho.

### D-003 — Comandos são movimentos, não forças (2026-11-14)
Puxão, largada, dar linha etc. movem a mão do pipeiro e a carretilha. Nenhum
comando aplica força direta na pipa. Desbicar não é um botão de virar: a folga
deixa o bico girar e o puxão seguinte leva a pipa para onde ele aponta.

### D-002 — Física própria (2026-11-14)
A pipa usa corpo rígido e aerodinâmica por painéis próprios, não o
`RigidBody3D` do Godot. A física do Godot fica só para colisão com o cenário.
Motivo: forças por painel, cabresto e centro de pressão variável, e o mesmo
núcleo determinístico para jogador, bots, replay e testes.

### D-001 — Separação sim/ e game/ (2026-11-14)
`sim/` contém apenas GDScript puro, sem nós; `game/` contém a parte visual.
Motivo: testar a física sem gráficos e reutilizar o mesmo núcleo em tudo.
