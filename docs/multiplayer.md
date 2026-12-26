# Jogar com amigos online — pesquisa (D-330, 2026-12-26)

Pergunta do Lucas: dá para jogar online com amigos, de graça, com o jogo
rodando no Safari do iPhone (versão Web) e no Android/Windows?

## Resposta curta

Dá, com custo zero para até alguns milhares de partidas por mês, mas é um
trabalho grande (várias entregas) e precisa de uma conta gratuita da
Cloudflare criada pelo Lucas (o Claude não cria contas).

## Peças

| Peça | O que faz | Grátis? |
| --- | --- | --- |
| WebRTC (já vem no Godot na versão Web: `WebRTCPeerConnection`, `WebRTCMultiplayerPeer`) | conexão direta entre os celulares (rápida, sem servidor no meio) | sim; no Android/Windows precisa do plugin gratuito webrtc-native |
| Servidor de "apresentação" (signaling) | só troca os dados para os celulares se acharem (sala, código da sala) | Cloudflare Workers + Durable Objects no plano grátis (desde abril de 2025): 100 mil pedidos por dia; mensagens de WebSocket recebidas contam 20 por 1 |
| STUN | descobre o endereço de cada celular | `stun.cloudflare.com`, grátis e sem limite |
| TURN | repassa os dados quando a operadora não deixa conexão direta (comum no 4G/5G) | Cloudflare Realtime TURN: 1.000 GB por mês grátis, depois US$ 0,05/GB |

O código da sala (ex.: "PIPA-4821") seria criado por quem hospeda; os amigos
digitam o código.

## Como o jogo ficaria

- Quem cria a sala ("anfitrião") roda a física de todo mundo (como hoje roda a
  dos bots). Os outros mandam só os comandos (PUXAR, dar linha, tenteio...) —
  a mesma interface que os bots já usam (`PilotInput`).
- O anfitrião manda de volta, ~15 vezes por segundo, a posição das pipas e
  uns 12 pontos de cada linha; cada celular desenha suavizando entre um
  pacote e outro (a interpolação de desenho da D-323 já faz isso).
- Conta de dados: ~1 KB por jogador por pacote × 15/s ≈ 15 KB/s por amigo.
  Uma partida de 30 min com 4 amigos ≈ 80 MB; mesmo tudo passando pelo TURN,
  o grátis dá para ~12 mil partidas assim por mês.
- Bots podem continuar completando a partida.

## Riscos

- O anfitrião faz toda a física: no iPhone ela já usa ~7–12 ms por quadro;
  com 3–4 pessoas, o anfitrião ideal é um celular bom ou o Windows.
- Atraso: quem não é anfitrião sente ~50–150 ms entre apertar e a pipa
  reagir. No relô isso pesa; dá para prever a própria pipa localmente
  (trabalho extra).
- Safari do iPhone: WebRTC funciona, mas a página precisa estar aberta e na
  frente (bloquear a tela derruba a conexão).
- Não dá para testar dois celulares de verdade pelo ambiente do Claude: o
  teste final precisa do Lucas e de um amigo.

## Passos se o Lucas quiser seguir

1. O Lucas cria uma conta grátis na Cloudflare e um token (o Claude explica
   clique por clique).
2. Servidor de salas (Worker + Durable Object) e TURN com senha temporária.
3. Sala no lobby: CRIAR SALA / ENTRAR COM CÓDIGO.
4. Partida em rede (anfitrião + convidados), com teste automático local
   (dois jogos na mesma máquina) no CI.
5. Teste do Lucas com um amigo.

Fontes: documentação da Cloudflare (limites e preços de Durable Objects e do
Realtime TURN) e do Godot (WebRTC), consultadas em 2026-12-26.
