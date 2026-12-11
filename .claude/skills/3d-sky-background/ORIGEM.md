# Origem desta Skill

- Nome: `3d-sky-background`
- Autor: Meng To — repositório https://github.com/MengTo/Skills
- Pasta original: `agent-skills/3d/3d-sky-background/`
- Versão copiada: commit `05c9baf082f31086c43b7d1d4824bba89c2974b4` (2026-12-10)
- Licença: MIT (arquivo `LICENSE` nesta pasta). Gratuita, compatível com a regra
  de custo zero do projeto.
- Instalada em 2026-12-11 a pedido do Lucas (D-230). Os arquivos `SKILL.md`,
  `REFERENCES.md` e `agents/openai.yaml` estão iguais ao original.

## Verificação de segurança (2026-12-11)

- Só texto (Markdown e um YAML de nome/descrição). Nenhum script, nenhum
  comando, nenhum hook, nenhuma permissão extra.
- Os links em `REFERENCES.md` são só documentação para leitura (three.js e o
  projeto Seijaku do mesmo autor).
- `agents/openai.yaml` é usado só pelo Codex (OpenAI); o Claude Code ignora.

## Como ler esta Skill no PIPA BRASIL (Godot 4.7)

A Skill fala em termos gerais e cita APIs do three.js como exemplo. No PIPA
BRASIL ela vale como guia de qualidade, sempre traduzida para a Godot, sem
trocar o motor nem o renderizador (a própria Skill manda manter o renderizador
do projeto):

| Termo da Skill (three.js) | Equivalente na Godot 4.7 |
| --- | --- |
| scene background / dome do céu | `WorldEnvironment` + `Sky` (`ProceduralSkyMaterial`, `PhysicalSkyMaterial`, `PanoramaSkyMaterial` ou `shader_type sky`) |
| PMREM / environment map | radiância do `Sky` (`Environment.reflected_light_source`, `sky.radiance_size`, `process_mode`) |
| luz do sol direcional | `DirectionalLight3D` (mesma direção do disco do sol no céu) |
| tone mapping / sRGB | `Environment.tonemap_mode`, `tonemap_exposure`; texturas de cor em sRGB |
| fog do horizonte | `Environment.fog_*` (e `fog_sky_affect`) |
| painel equiretangular | os `.hdr` em `assets/ceus/` com `PanoramaSkyMaterial` ou `ceu_foto.gdshader` |

Arquivos do jogo ligados ao céu hoje: `game/world/ambiente.gd`,
`game/world/shaders/ceu.gdshader`, `game/world/shaders/ceu_foto.gdshader`,
`assets/ceus/` (manhã, meio-dia, pôr do sol).

Regras do projeto continuam valendo: não mexer em física, mecânica, controles
nem movimento das pipas; manter o celular leve (renderizador Mobile, iPhone pela
versão Web).
