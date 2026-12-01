# Combate

Implementa a Parte IX do roteiro. Difícil, preciso e comprometido. A dificuldade nunca pune decisões narrativas.

## 1. Núcleo

| Sistema | Regra |
|---|---|
| **Estamina** | Ataque, esquiva e defesa consomem. Recupera só sem agir por ~0,6 s. A barra é curta: Aren está desgastado. |
| **Comprometimento** | Todo ataque tem janelas de antecipação, ativa e recuperação, definidas em `AttackData`. Não há cancelamento durante a recuperação, exceto esquiva com custo dobrado. |
| **Equilíbrio (poise)** | Ataques pesados quebram o equilíbrio do alvo e abrem uma janela de punição. Garran tem equilíbrio alto. |
| **Cura** | Poucos itens, uso lento (~1,2 s parado). Reabastece só em abrigos. |
| **Defesa** | Reduz dano e gasta estamina. Defesa no tempo certo (janela de 0,15 s) devolve parte da estamina. Sem parry com contra-ataque automático: Aren não é um herói lendário. |

```gdscript
class_name AttackData extends Resource
@export var nome: StringName
@export var antecipacao: float   # s
@export var ativa: float
@export var recuperacao: float
@export var dano: int
@export var dano_equilibrio: int
@export var custo_estamina: int
@export var aviso: bool          # desenha o aviso na camada nítida?
```

As hitboxes são ligadas e desligadas por trilhas de animação, nunca por temporizador em código.

## 2. Legibilidade em ASCII

- Toda antecipação de golpe de chefe tem um aviso na camada nítida (ver `render-ascii.md` §9): um glifo pisca na célula de origem e o golpe tem um som próprio.
- A silhueta do inimigo em antecipação ganha borda mais clara, via material de personagem com emissão.
- Nada essencial depende só da densidade de caracteres.

## 3. Inimigos que punem repetição

Cada inimigo comum guarda as últimas 6 ações do jogador. Se a mesma ação se repetir 3 vezes seguidas (por exemplo, esquiva para o mesmo lado ou o mesmo combo), ele escolhe a resposta que pune essa ação. O comportamento fica em `actors/enemies/<tipo>/brain.gd`, como máquina de estados com pesos.

## 4. Telemetria (para o Chefe 4)

Autoload `Telemetry`. Registra desde o prólogo, em contadores acumulados por capítulo:

| Métrica | Definição |
|---|---|
| `agressao` | Ataques iniciados por segundo de combate |
| `paciencia` | Tempo médio entre o fim de um golpe inimigo e o próximo ataque do jogador |
| `esquiva_vs_defesa` | Razão entre esquivas e defesas |
| `recuo` | Tempo andando para longe do inimigo mais próximo |
| `ataque_na_abertura` | Fração de ataques feitos dentro de janelas de punição |
| `dialogo_interrompido` | Conversas encerradas antes do fim (vem de `NarrativeState`) |

O Homem que Voltou lê esses valores ao começar e monta seus pesos de comportamento. Exemplo: `agressao` alta → cadeias de ataque longas; `recuo` alto → recuos e contra-ataques; `paciencia` alta → pausas de observação. A dificuldade base é a mesma em todos os casos; só o estilo muda.

`Telemetry` nunca altera a dificuldade de nada.

## 4b. Tipos de inimigo comum (combate variado)

O cérebro do desertor (`actors/enemies/desertor/brain.gd`) tem um `tipo`:

| Tipo | Como luta | Corpo |
|---|---|---|
| espadachim | corte e estocada, revezando com o outro (como antes) | normal, 80 de vida |
| lanceiro | quer distância (2,7 m): se Aren chega a menos de 2,2 m, recua antes de atacar; estoca de mais longe e recua depois de cada golpe | lança longa (`"lanca": true` na aparência), 65 de vida |
| brutamontes | chega perto (1,5 m), lento, chuta para quebrar a guarda (mais ainda se Aren defende), espera mais entre golpes | 18% maior, elmo fechado, 150 de vida, equilíbrio 110 (golpe leve não o faz recuar) |

O tipo de cada saqueador do mundo contínuo vem do nome (estável entre visitas, `world_streamer.gd`, `enemy_kind`). Na Estrada de Veyr o primeiro desertor (o que ensina) é espadachim; a dupla tem um lanceiro. Teste: `--tipos-test`.

## 5. Chefe 1 — O Porta-Estandarte (Garran)

**Arena:** a Ponte de Arken. Estreita, com parapeitos baixos e o mastro do estandarte no meio. O espaço é o tema: Garran controla a largura da ponte.

**Golpes:**

| Golpe | Antecipação | Notas |
|---|---|---|
| Corte horizontal | 0,9 s | Cobre a largura da ponte; esquiva para trás ou por baixo |
| Investida com escudo | 1,1 s | Empurra Aren; perto do parapeito, causa queda de equilíbrio |
| Golpe de cima | 1,4 s | Dano alto; abre 1,2 s de punição se errar |
| Varredura com o mastro | 1,6 s | Só na fase 2, depois que ele arranca o mastro |

**Mecânica do estandarte:**

- Com 70%, 45% e 20% de vida, o estandarte cai em um ponto da ponte.
- Garran interrompe o que estiver fazendo e vai buscá-lo. Ao se abaixar, fica vulnerável por ~2,5 s.
- Se Aren estiver entre Garran e o estandarte, ele não para: ataca com a investida. Aproveitar a abertura exige posicionamento, não só reflexo.
- Na terceira queda, as tiras com os nomes se soltam e ficam visíveis no chão, em caracteres. É o momento em que o jogador "percebe que os nomes estão costurados".

**Fim:** com vida zerada, Garran ajoelha (cena do roteiro). A flag `cap1.garran_fim` depende de como o combate terminou: `morreu` se o golpe final foi um ataque pesado, `sucumbiu` nos outros casos.

## 6. Critério de pronto (fatia vertical)

- Ataque leve, pesado, esquiva, defesa, cura e estamina funcionando, com dados em `AttackData`.
- Um tipo de inimigo comum que pune repetição.
- Garran com as duas fases e a mecânica do estandarte.
- Telemetria gravando e visível no painel de depuração.
- Um teste cego com 3 pessoas: todas conseguem dizer, sem ajuda, quando Garran está vulnerável.

## 7. Implementação (M5 e M6)

### Peças

| Arquivo | O que faz |
|---|---|
| `jogo/combat/attack_data.gd` + `attack_data/*.tres` | `AttackData` desta especificação, mais `alcance`, `tamanho` (hitbox), `avanco`, `empurrao`, `quebra_defesa`, `punicao_se_errar`, `pose` e `combo_next` |
| `jogo/combat/combat_rig.gd` | Gera um `AnimationPlayer` por lutador, com uma animação por `AttackData`. Trilhas: `.:atk_phase` (0→1 antecipação, 1→2 ativa, 2→3 recuperação), **`Hitbox:active`** (liga e desliga a hitbox: por trilha de animação, nunca por temporizador) e o método `_attack_finished`. A esquiva é uma animação igual, com a trilha `Combatant:invulneravel` |
| `jogo/combat/combatant.gd` | Vida, estamina (recupera só depois de 0,6 s sem agir), equilíbrio, defesa (perfeita nos primeiros 0,15 s: sem dano e devolve estamina) e "vulnerável" (dano ×1,5 e equilíbrio ×2) |
| `jogo/combat/hitbox.gd` | Área ligada pela trilha; acerta cada corpo uma vez por golpe |
| `jogo/combat/attack_poses.gd` | Poses procedurais: preparação e impacto por golpe, com passar do ponto e segurar no impacto, mais poses mantidas (defesa, cura, golpeado, atordoado, abaixado, morto) |
| `jogo/actors/aren/aren.gd` | O mesmo lutador serve a Aren e aos inimigos (cérebro em vez de teclado): estados, ações, mira suave, combo, reação a golpes, faíscas e rastro da espada |
| `jogo/actors/enemies/desertor/brain.gd` | Desertor (§3) |
| `jogo/actors/bosses/garran/brain.gd` | Garran (§5) |
| `jogo/core/telemetry.gd` | Autoload `Telemetry` (§4); painel no F10 |
| `jogo/core/narrative_state.gd` | Flags (`cap1.garran_fim`) e registros (aba do inventário) até o M3 |

### Controles

J ou clique: golpe leve (apertando de novo no fim, o combo corte → corte de volta → estocada) · K ou botão direito: golpe pesado · L ou Ctrl (segurar): defender · Espaço: esquivar (cancela a recuperação de um golpe pagando o dobro) · Q: curar (bandagem; sem ela, pão duro).

### Números de partida

| | Antecipação | Ativa | Recuperação | Dano | Equilíbrio | Estamina |
|---|---|---|---|---|---|---|
| Aren, leve 1 / 2 / 3 | 0,20 / 0,16 / 0,28 | 0,12 / 0,12 / 0,14 | 0,34 / 0,32 / 0,50 | 14 / 14 / 22 | 12 / 12 / 28 | 16 / 16 / 20 |
| Aren, pesado | 0,55 | 0,15 | 0,55 | 34 | 45 | 32 |
| Desertor: corte, estocada, chute | 0,55 / 0,70 / 0,45 | | | 16 / 20 / 6 | 15 / 18 / 60 | — |
| Garran: corte, investida, golpe de cima, varredura | 0,9 / 1,1 / 1,4 / 1,6 | | | 28 / 22 / 45 / 30 | | — |

Aren: 100 de vida e de estamina (+15% com a correia), esquiva de 22 de estamina com invulnerabilidade de 0,06 a 0,36 s. Desertor: 80 de vida, 35 de equilíbrio. Garran: 650 de vida, 140 de equilíbrio (não recua com golpe comum).

### Desertor

Máquina de estados com pesos: aproxima, rodeia, golpeia e às vezes defende. Dois desertores revezam a "vez de atacar"; o outro rodeia a uma distância segura. Memória das 6 últimas ações do jogador; com 3 iguais seguidas:

- golpe leve → defende e responde com estocada;
- golpe pesado → interrompe a antecipação com um chute;
- esquiva para o mesmo lado → espera e estoca onde Aren vai cair;
- defesa → chute que quebra a guarda.

Silhueta clara na antecipação (material 19) e `!` piscando na célula de onde o golpe sai. Ao morrer, deixa moedas e às vezes pão.

### Garran

- Introdução com as falas do roteiro (legendas até o Ink do M3) ao entrar na arena.
- Escolhe o golpe pela distância; controla o espaço avançando devagar.
- Estandarte com 70%, 45% e 20% de vida. Ele larga o que está fazendo e vai buscá-lo; se Aren estiver no caminho, investe. Fica 2,5 s abaixado e vulnerável. Na segunda queda, arranca o mastro (fase 2, varredura). Na terceira, os nomes caem e ficam no chão, em caracteres, na camada nítida.
- Golpe de cima que erra: 1,2 s de punição. Investida perto da mureta derruba o equilíbrio.
- **Golpe final:** câmera lenta (20%), clarão, faíscas, a câmera se aproxima entre os dois (8 → 4,5 m), faixas de cinema e a HUD some. Ele ajoelha, o estandarte desce devagar ao lado dele, vêm as falas finais e `Events.boss_resolved` abre a grade. `cap1.garran_fim` = `morreu` se o último golpe foi pesado, `sucumbiu` nos outros casos.

### Morte e descanso

Aren morto volta à fogueira do abrigo depois de ~3 s. Descansar na fogueira (E) cura, reabastece as bandagens até 3 e reinicia os desertores e Garran (se ainda não resolvido).

### Verificação

```
godot --path jogo -- --shot=/tmp/c.png --combat-test
```

Confere 11 regras na cena real: gasto e recuperação da estamina, defesa perfeita e comum, chute que quebra a defesa, invulnerabilidade da esquiva, quebra de equilíbrio, hitbox pela trilha, desertor percebendo repetição, estandarte caindo com 70% e Garran vulnerável. Resultado atual: 11 ok, 0 falhas.

### Espada, defesa e mortes (revisão)

- **Espada de duas mãos:** em guarda e nos golpes, a mão esquerda segura o punho (IK de 2 ossos); correndo, uma mão. Sem combate por 6 s, Aren guarda a espada numa **bainha nas costas**, em diagonal, com o punho sobre o ombro direito; atacar ou defender saca primeiro (0,4 s; 0,2 s para defender). A carta foi para uma bolsa no cinto.
- **Defesa cruzada:** a lâmina atravessa à frente do peito, com a mão esquerda nela. Defende ~200° à frente, recebe 10% do dano, solta faíscas azuis e não mostra vinheta vermelha.
- **Desmembramento:** desertores sempre perdem a cabeça (golpe pesado) ou o braço (leve) ao morrer. Garran perde o braço da espada no golpe que o derruba e, se o último golpe foi pesado, é executado depois das falas: a cabeça voa em câmera lenta.
- **Mortos caem deitados no chão** e perdem a colisão.
- `--block-test` (desertor de verdade contra a defesa) e `--kill-test` (mortes) além do `--combat-test` (12 regras).

### Esquiva e hitbox de Garran (revisão)

- **Rolamento:** dois toques na esquiva. Vai mais longe, fica invulnerável por 0,5 s e custa mais estamina.
- A mira dos inimigos trava nos últimos 40% da antecipação; a investida de Garran ficou mais curta (4 m, janela ativa de 0,35 s).
- `--dodge-test`: com o passo, 100% de desvio entre 0,05 e 0,35 s antes do golpe; com o rolamento, 100% até 0,7 s antes. Antes da revisão, a investida acertava qualquer esquiva feita cedo.
- O inventário aberto pausa o jogo.

**Ainda falta (§6):** sons de golpe; animações por esqueleto (as poses são procedurais); o teste cego com 3 pessoas.

## Postura: duas mãos ou espada e escudo (pedido do usuário, 2026-12-01)

Tecla **R** (só parado ou andando, fora de golpe). `aren.gd set_postura`.
- **Duas mãos** (padrão): escudo nas costas, mão esquerda no punho (IK), defesa cruzada; dano cheio.
- **Espada e escudo**: escudo no braço esquerdo; na defesa ele passa para um suporte preso ao tronco, 0,5 m à frente do peito (no braço ele atravessava o corpo), e a mão esquerda vai à alça por IK; espada de lado com a ponta para a frente (não cruza o peito); a defesa cobre um arco maior (≈ 240°), gasta metade da estamina e deixa passar 4% do dano (contra 10%); golpe 15% mais fraco.
Vai no save (`save_scene_state`, chave "postura"; teste `--postura-save-test`).
