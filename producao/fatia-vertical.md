# Fatia vertical

## 1. Objetivo

Provar, numa versão curta e jogável, que os sistemas do jogo funcionam juntos e que o visual ASCII se sustenta em movimento e em combate. Se a fatia funcionar, o resto do jogo é conteúdo. Se não funcionar, é aqui que se descobre, e barato.

## 2. Escopo

**Dentro:**

| Conteúdo | Roteiro | O que testa |
|---|---|---|
| Prólogo, Cenas 1 a 3 | Prólogo | Exploração sem combate, diálogo, primeira escolha com peso, objeto "Mapa de Lúmen" |
| Cap. 1, Cena 1: o homem na estrada | Cap. 1 | Escolha com custo (recurso médico), consequência posterior (o corpo) |
| Cap. 1, Cena 3: a capela | Cap. 1 | Flashback não controlável, registro que persiste no mundo |
| Cap. 1, Cena 4: o mapa incompleto | Cap. 1 | Mapa antigo × atual, anotação reescrita |
| Chefe 1: o Porta-Estandarte | Cap. 1 | Combate completo, chefe com mecânica própria, variante de mundo (4 destinos do estandarte) |
| Uma luz habitada | — | Regra da luz: âmbar, anel vazio, ausente no reflexo |

**Fora (de propósito):** Cap. 1, Cena 2 (a carroça), as demais regiões, os finais e as histórias secundárias. A carroça entra se sobrar tempo, porque reaproveita tudo.

**Duração-alvo:** 25 a 40 minutos de jogo.

## 3. Marcos

Em ordem. Cada marco só começa quando o anterior cumpre o critério de pronto.

### M0 — Projeto

> **Feito (2026-11-28), com mudança:** Godot 4.7 só com GDScript (sem .NET) e Ink por interpretador próprio em vez do plugin `godot-ink` (`tecnico/estado-narrativo.md` §10).

- Godot 4 .NET instalado; repositório com Git LFS; estrutura de pastas de `tecnico/arquitetura.md` §3.
- Plugin `godot-ink` funcionando com um `.ink` de teste.
- **Pronto quando:** um botão na tela roda uma fala do Ink e grava uma variável.

### M1 — Filtro ASCII sobre greybox

> **Feito (2026-11-28):** filtro em SubViewports (cor, ID de material com 25 materiais, reflexo planar, histerese por célula), em 1920×1080. Ver `tecnico/render-ascii.md` e `jogo/README.md`.

- Greybox da Ponte de Arken: ponte, portão, água, torre com uma luz, cápsula no lugar de Aren.
- `CompositorEffect` com luminância → rampa, bordas, paleta e histerese.
- Passe de ID com 4 materiais (pedra, água, névoa, personagem).
- **Pronto quando:** os critérios de `tecnico/render-ascii.md` §11 forem cumpridos.

> Este é o marco de maior risco. Se a imagem não for legível ou piscar demais, ajustar aqui antes de qualquer outra coisa. A arte "A volta" no canvas de design é a referência de leitura.

### M2 — Aren e câmera

> **Feito (2026-11-28):** Aren cruzado com marcha por poses, peso de armadura, câmera 3/4 ortográfica em passos de célula. Ver `.claude/skills/combate-espada` §4.

- Controlador 3/4 (andar, correr, interagir), câmera em passos de célula.
- Modelo low-poly provisório com manto, espada e carta.
- **Pronto quando:** andar pela greybox é confortável e a silhueta de Aren é reconhecível em ASCII a qualquer distância da câmera.

### M3 — Narrativa e save

> **Feito (2026-11-28):** Ink por interpretador próprio em GDScript (sem .NET; decisão registrada em `tecnico/estado-narrativo.md` §10), prólogo jogável, save automático, painel no F4.

- `NarrativeState`, `InkBridge`, log de escolhas, tendências, painel de depuração (F9).
- Caixa de diálogo em caracteres na camada nítida.
- Save automático em checkpoint.
- **Pronto quando:** o prólogo inteiro roda em Ink, a escolha da despedida aparece no painel com os pesos certos e sobrevive a fechar e abrir o jogo.

### M4 — Cartografia

> **Feito (2026-11-28):** ver `tecnico/cartografia.md` §8.

- `Cartography` com `MapEntry`/`MapNote`; tela do mapa com antigo e atual sobrepostos.
- Registro automático, deliberado e relatado (a passagem ao norte, dita pelo soldado).
- **Pronto quando:** os critérios de `tecnico/cartografia.md` §7 forem cumpridos.

### M5 — Combate base

> **Feito (2026-11-28):** golpes com combo, defesa cruzada, esquiva e rolamento, desertores que punem repetição, desmembramento, telemetria. `--combat-test` (12), `--block-test`, `--kill-test`, `--dodge-test`. Ver `tecnico/combate.md` §7.

- Estamina, `AttackData`, hitboxes por animação, esquiva, defesa, cura.
- Um inimigo comum (soldado desertor) que pune repetição.
- `Telemetry` gravando.
- **Pronto quando:** lutar contra dois desertores ao mesmo tempo é difícil, mas cada morte parece culpa do jogador.

### M6 — Garran

> **Feito (2026-11-28):** duas fases, quatro golpes, estandarte com janela de punição, finalização cinematográfica com execução (`--finisher`).

- Duas fases, quatro golpes, mecânica do estandarte, avisos na camada nítida.
- Cena de entrada e de finalização em Ink.
- **Pronto quando:** os critérios de `tecnico/combate.md` §6 forem cumpridos.

### M7 — Mundo que muda

> **Feito (2026-11-28):** ver `tecnico/arquitetura.md` §5 (Implementação). Duas partidas opostas (`--world-test=A|B`) deixam a ponte, a capela e a estrada diferentes.

- `WorldVariant` na Ponte de Arken com os 4 destinos do estandarte.
- Registro da capela persistindo (visível ao voltar).
- O corpo do soldado aparecendo se ele foi ignorado.
- `light_beacon` com a regra do reflexo e um evento de teste que torna o dono conhecido.
- **Pronto quando:** duas partidas com escolhas opostas deixam a ponte, a capela e a estrada visivelmente diferentes.

### M8 — Conteúdo e teste

> **Feito na parte do código (2026-11-28):** som sintetizado (`jogo/audio/`, sem arquivos de áudio: vento, rio, cachoeira, mar, chuva, trovão, grilos, pássaros, passos por superfície, lama e poças na chuva, armadura, aço) e o silêncio antes do título; alvenaria, ameias, telhados, pedras e pilares low-poly (`jogo/world/props/lowpoly.gd`) no prólogo, na ponte e na capela; mapa ilustrado em pergaminho; HUD que some andando à toa; registro de sessão e roteiro do teste em `producao/teste-m8.md`. **Falta:** o teste com 5 pessoas.

- Troca do greybox por arte low-poly, só nas três áreas da fatia.
- Som ambiente (vento, água, passos) e o silêncio antes do título.
- Teste com 5 pessoas que não conhecem o projeto.
- **Pronto quando:** as perguntas de §5 tiverem resposta.

## 4. Riscos

| Risco | Sinal | Resposta |
|---|---|---|
| ASCII ilegível em combate | Testadores não veem o golpe chegando | Mais peso na camada nítida; reduzir densidade de glifos ao redor do chefe durante a antecipação |
| Glifos piscando | Fundo "ferve" com a câmera parada | Aumentar a histerese; revisar ruído preso ao mundo |
| Custo do passe de ID | Queda de fps em regiões densas | Passe de ID em meia resolução; avaliar a alternativa de passada única |
| Plugin de Ink desatualizado para a versão do Godot | Erros de build no M0 | Fixar a versão do Godot compatível com o plugin antes de começar |
| Escopo crescendo | M7 começa sem M6 pronto | A tabela de §2 é o contrato; o que não está nela vai para depois |

## 5. O que o teste precisa responder

1. Sem explicação, o jogador entende que o mapa antigo e o atual são diferentes, e por quê?
2. O jogador percebe sozinho a janela de vulnerabilidade de Garran?
3. Alguém comenta a luz na torre? Alguém nota que ela não aparece na água?
4. Depois da capela, o jogador sabe dizer o que escreveu no livro e por quê?
5. A imagem ASCII cansa depois de 30 minutos?

## 6. Depois da fatia

Pela ordem do roteiro (§43): primeira exploração de Lúmen, depois Seris e o Chefe 2. Lúmen é o primeiro teste de escala: cidade grande, muitos NPCs e muitas luzes habitadas.
