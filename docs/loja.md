# PIPA BRASIL — textos para lançar (lojas e página)

Rascunho para o Lucas revisar antes de publicar (D-325). Tudo é combate
virtual: não citar cerol, linha chilena nem corte de verdade.

## Nome

PIPA BRASIL

## Frase curta (até 80 letras)

Solte, combata, apare: o jogo de pipa brasileiro com física de verdade.

## Descrição curta (até 170 letras)

Suba na laje, solte a pipa e entre no relô com pipeiros de todo canto.
Corte, apare as avoadas, junte pipas e monte a sua coleção.

## Descrição completa

PIPA BRASIL é um jogo de pipa feito no Brasil, do jeito que se solta na laje.

A física é de verdade: o vento empurra a vela, a linha tem peso, a rabiola
balança e a pipa obedece à mão. No relô não tem sorteio: só corta quando as
linhas encostam, e quem decide é a física. Linha esticada, bico apontado e
mão firme.

- Solte a sua pipa da laje, dê linha, puxe, tenteie e vire.
- Entre no relô com os pipeiros do bairro: cada um tem o seu jeito.
- Apare as avoadas com a sua linha, pegue na mão, com o bambu ou com a
  marimba, e leve para o estoque.
- Mais de 140 pipas: flechinha, raia, peixinho, gigantes de 1,5 m, rabiolas
  de 30 e 40 metros.
- Bairro, Praia, Morro e Campo, com dia e noite passando sozinhos.
- Missões do dia, conquistas, loja de pipas e linhas, carretilhas.
- Em primeira pessoa (as suas mãos na carretilha) ou vendo o seu pipeiro.

O combate é só virtual. Na vida real, solte pipa longe da rede elétrica e
sem cerol.

## Palavras-chave

pipa, papagaio, raia, relô, laje, rabiola, linha, carretilha, avoada,
aparar, combate de pipa, simulador, Brasil

## Classificação

Livre. Sem violência contra pessoas, sem compras com dinheiro de verdade
(os Kcoins são ganhos jogando), sem bate-papo.

## Privacidade

Página: https://lucaskaeller201-ui.github.io/Pipa-Brasil/privacidade.html
(fonte: `tools/web/privacidade.html`, D-362). Atualizar antes de entrar
compra, anúncio, conta ou jogo online. Falta o Lucas decidir um e-mail de
contato (a loja pede).

O jogo não coleta dados. O progresso fica salvo só no aparelho. O botão
"Enviar problema" (Ajustes > Conta) só abre a página de problemas do GitHub
com a versão, o aparelho e os ajustes escritos; nada é enviado sozinho.

## O que já está pronto para lançar

- Salvamento automático (a cada 4 s, ao pausar e ao sair; D-285).
- Ícone (icon.png, 512×512) usado no Android, no Windows e na página.
- No iPhone: "Adicionar à Tela de Início" no Safari abre em tela cheia, com
  o nome e o ícone do jogo (D-325).
- Tutorial da primeira vez (D-325).

- Política de privacidade e botão em Ajustes > Conta (D-362).
- Idade pelo sinal da loja; sem ele, modo para todas as idades (D-362).
- AAB para a Play Store gerado pelo CI (preset "Android Loja", D-362).

## O que falta (decisão do Lucas)

- Chave de envio da Play Store (upload key) guardada nos segredos do GitHub
  (PLAY_UPLOAD_KEYSTORE_BASE64, _ALIAS, _PASSWORD): sem ela o AAB sai só de
  teste.
- Compras (gemas, passe de temporada) com o Google Play Billing e o StoreKit,
  o plugin do sinal de idade da loja (Google Play Age Signals / Apple Declared
  Age Range) e anúncios opcionais: só adulto confirmado pela loja
  (`game/main/idade.gd`).

- Conta de desenvolvedor na Google Play (taxa única) ou publicar o .apk por
  fora; a App Store da Apple exige conta paga anual e um Mac para o build
  nativo. Sem custo: a página (GitHub Pages) e o itch.io.
- Capturas de tela da loja (o CI já tira algumas no ramo `capturas`).
