# Arquitetura

## 1. Princípio central

**O jogo não sabe que é ASCII.**

Lógica, combate, IA, colisão e narrativa rodam sobre uma cena 3D comum. O ASCII é só a última etapa de renderização. Isso garante três coisas:

- **Combate justo.** Hitbox e timing nunca dependem do que o filtro desenha.
- **Arte trocável.** Dá para ajustar o filtro, ou desligá-lo para depurar, sem mexer no jogo.
- **Arte barata.** Modelos low-poly com texturas simples ficam bons depois da conversão.

```
┌──────────────────────── Jogo (3D comum) ────────────────────────┐
│  Atores · Combate · IA · Física · Mundo · Narrativa · Mapa      │
└──────────────┬──────────────────────────────────┬───────────────┘
               │ cena 3D                          │ eventos
               ▼                                  ▼
┌─────────── Renderização ───────────┐   ┌──── Estado ─────────────┐
│ 1. Passe de cor/profundidade/normal│   │ Flags · Tendências      │
│ 2. Passe de ID de material         │   │ Telemetria · Mapa       │
│ 3. Reflexo planar (com máscaras)   │   │ Save                    │
│ 4. Filtro ASCII (compute shader)   │   └─────────────────────────┘
│ 5. Camada nítida (UI, avisos, luz) │
└────────────────────────────────────┘
```

## 2. Motor e ferramentas

| Peça | Escolha | Por quê |
|---|---|---|
| Motor | **Godot 4, edição .NET** (versão estável ≥ 4.3) | `CompositorEffect` permite o filtro como compute shader; motor gratuito e leve; aguenta 3D em 3/4. A edição .NET é exigida pelo plugin de Ink. |
| Linguagem | **GDScript** no jogo; **C#** só na ponte com o Ink | GDScript é mais rápido de iterar. O C# fica isolado em uma classe. |
| Diálogo | **Ink** (inkle), com o plugin `godot-ink` | Feito para ramificação com estado. Os roteiristas editam arquivos `.ink` legíveis. |
| Shaders | GLSL (compute) para o filtro; shader espacial do Godot para materiais | |
| Controle de versão | Git + Git LFS para `.glb`, `.png` e `.wav` | |

**Alternativa web:** Three.js com um passe de pós-processamento. Faz sentido só se o jogo precisar rodar no navegador, porque física, animação e ferramentas teriam que ser montadas à mão.

## 3. Estrutura do projeto

```
o-ultimo-mapa/
├── project.godot
├── addons/
│   └── godot-ink/
├── core/                     # autoloads (singletons)
│   ├── events.gd             # barramento de eventos
│   ├── game_state.gd         # região atual, tempo, checkpoint
│   ├── narrative_state.gd    # flags + tendências (ver estado-narrativo.md)
│   ├── telemetry.gd          # padrões de combate (ver combate.md)
│   ├── cartography.gd        # dados do mapa (ver cartografia.md)
│   ├── save_system.gd
│   └── ink_bridge.cs         # única classe em C#
├── render/
│   └── ascii/
│       ├── ascii_effect.gd   # CompositorEffect
│       ├── ascii.glsl        # compute shader
│       ├── id_pass.gd        # gera o buffer de ID de material
│       ├── glyph_atlas.png   # gerado por ferramenta
│       ├── materials.tres    # rampas, tamanho de célula e paleta por material
│       └── tools/build_atlas.gd
├── world/
│   ├── regions/
│   │   ├── prologo/
│   │   ├── campos_veyr/
│   │   └── ponte_arken/
│   └── props/                # inclui light_beacon.tscn (luz habitada)
├── actors/
│   ├── aren/
│   ├── enemies/
│   ├── bosses/garran/
│   └── npcs/
├── combat/
│   ├── attack_data/          # Resources: janelas, dano, custo de estamina
│   ├── hitbox.gd
│   └── stamina.gd
├── narrative/
│   └── ink/                  # prologo.ink, cap1.ink, ...
├── ui/
│   ├── dialogue/
│   ├── map_view/
│   └── hud/
└── docs/                     # estes documentos
```

## 4. Autoloads e responsabilidades

| Autoload | Responsável por | Não faz |
|---|---|---|
| `Events` | Sinais globais: `choice_made`, `place_discovered`, `boss_resolved`, `light_owner_known` | Guardar estado |
| `NarrativeState` | Flags, acumuladores de tendência, cálculo de final | Mostrar diálogo |
| `InkBridge` | Rodar histórias Ink e sincronizar variáveis com `NarrativeState` | Decidir regras de jogo |
| `Telemetry` | Registrar o comportamento de combate do jogador | Alterar dificuldade |
| `Cartography` | Entradas do mapa, níveis de conhecimento, anotações | Renderizar o mapa (isso é `ui/map_view`) |
| `SaveSystem` | Serializar todos os autoloads acima em um arquivo | |

**Regra:** os sistemas se falam por `Events`. Uma cena nunca chama outra cena diretamente. Exemplo: Aren derrota Garran → `Events.boss_resolved("garran", "derrotado")` → `NarrativeState` grava a flag, `Cartography` adiciona a anotação e a região troca de variante.

## 5. Variantes de mundo

O roteiro pede lugares que mudam conforme as decisões: o estandarte, o porto, os registros.

- Cada região tem nós marcados com o componente `WorldVariant`, que tem uma `condition` (expressão sobre flags) e uma lista de nós para mostrar ou esconder.
- Ao entrar na região e quando `Events.flag_changed` dispara, as variantes são reavaliadas.
- As variantes ficam na própria cena da região, não em cenas duplicadas.

Exemplo da Ponte de Arken:

| Flag `cap1.estandarte` | Variante |
|---|---|
| `levado` | Mastro vazio, corda solta |
| `deixado` | Estandarte no mastro, rasgado |
| `enterrado` | Túmulo de pedra ao pé do mastro |
| `nomes_guardados` | Estandarte sem as tiras de nomes |

## 6. Save

- Um arquivo JSON por slot, com versão de esquema.
- Conteúdo: `NarrativeState` (flags e log de escolhas), `Telemetry` (acumulados), `Cartography` (entradas), `GameState` (região e checkpoint) e o estado interno do Ink (`story.state.ToJson()`).
- O save é automático nos checkpoints (fogueiras/abrigos) e nas escolhas narrativas. Não existe save manual em qualquer ponto, porque as escolhas precisam ter peso.

## 7. Câmera

- 3/4 de cima, ortográfica ou com perspectiva estreita (FOV ≤ 30°). A perspectiva estreita dá profundidade sem distorcer a grade de caracteres.
- A posição da câmera se move em passos do tamanho de uma célula (ver `render-ascii.md` §6).
- Enquadramentos de cena (prólogo, farol) usam câmeras fixas com transição de corte, não de movimento, para não fazer a grade "nadar".
