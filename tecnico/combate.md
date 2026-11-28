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
