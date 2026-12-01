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

### Implementação (M7)

- `jogo/world/props/world_variant.gd` (`WorldVariant`): `condition` é uma expressão sobre flags (`cap1.estandarte` vira `cap1_estandarte`; flag ausente vale `null`). Reavalia ao entrar e a cada `Events.flag_changed`; escondido também desliga as colisões.
- Ponte de Arken: depois de Garran, o mastro original sai e fica uma das quatro versões (`levado`: mastro vazio, corda solta; `deixado`: estandarte rasgado no mastro; `enterrado`: túmulo de pedras com cruz de madeira; `nomes_guardados`: estandarte sem as tiras). A escolha é feita no Ink (`cap1_estandarte`), logo depois da cena final de Garran.
- Capela de Veyr: nomes nas paredes, o flashback de Oren (cor de sépia na tela, sem controle) e o livro de registros. O que Aren escreve aparece no livro sempre que ele se aproxima (texto no mundo, `world_label.gd`), é lido por Elian no Cap. 2 e volta no epílogo.
- O soldado ferido ignorado aparece caído na volta pela estrada (depois de Garran).
- Luz habitada: na capela, um bilhete diz que Tomas, da torre, ainda acende a luz; ler o bilhete torna o dono conhecido e a luz passa a aparecer no reflexo do rio.
- Teste: `--world-test=A` e `--world-test=B` jogam as duas partidas opostas e salvam capturas da ponte, da capela e da estrada.

## 6. Save

- Um arquivo JSON por slot, com versão de esquema.
- Conteúdo: `NarrativeState` (flags e log de escolhas), `Telemetry` (acumulados), `Cartography` (entradas), `GameState` (região e checkpoint) e o estado interno do Ink (`story.state.ToJson()`).
- O save é automático nos checkpoints (fogueiras/abrigos) e nas escolhas narrativas. Não existe save manual em qualquer ponto, porque as escolhas precisam ter peso.

## 7. Câmera

- 3/4 de cima, ortográfica ou com perspectiva estreita (FOV ≤ 30°). A perspectiva estreita dá profundidade sem distorcer a grade de caracteres.
- A posição da câmera se move em passos do tamanho de uma célula (ver `render-ascii.md` §6).
- Enquadramentos de cena (prólogo, farol) usam câmeras fixas com transição de corte, não de movimento, para não fazer a grade "nadar".

## 8. Mundo contínuo (decisão de 2026-11-28)

O jogo acontece num mundo só, sem bordas e sem telas de load, carregado em chunks em segundo plano. Detalhes e consequências em `producao/backlog.md`.

**Implementado (1ª etapa, 2026-11-28).** A margem norte da Ponte de Arken abre a nordeste para a **Estrada para Lúmen**, que segue sem fim, carregada em chunks:

| Peça | Arquivo | O que faz |
|---|---|---|
| Gerador | `jogo/world/stream/terrain_gen.gd` | Funções puras e determinísticas (seguras em thread): altura, estrada serpenteando, garganta do rio ao sul, serra a oeste, outeiros, rocha em degraus nas encostas, superfície dos passos e onde há grama. Domínio: x ≥ 40, z ≤ −7, chunks de 32 m. Emenda com a Ponte de Arken em altura 0 na linha x = 40. |
| Streamer | `jogo/world/stream/world_streamer.gd` | Monta cada chunk inteiro numa thread (`WorkerThreadPool`): malha do chão e da rocha (materiais separados), estrada, colisão (`HeightMapShape3D`), grama (`GrassField.build()` fora da árvore), pinheiros e pedras (nada alto entre a estrada e a câmera) e os gêmeos de ID do filtro. A thread principal só põe um chunk pronto por quadro. Carrega até 58 m, solta além de 84 m. Se Aren aparece dentro do domínio sem chão (save, `--pos`), o chunk sob os pés é montado na hora. |

Teste: `--stream-test` (anda pela estrada até x 190: chunks montados e soltos, nenhum quadro travado, Aren sempre acima do chão).

**2ª etapa (2026-11-28): Estrada das Cinzas e muralhas de Lúmen.** A estrada é a do Cap. 2: campos com manchas de cinza e árvores mortas, e lugares fixos (`TerrainGen.LANDMARKS`) montados no chunk onde caem (`world/stream/cinzas_props.gd`): Posto da Cruzada destruído, a carroça de Elian (com Elian e a conversa `cap2_elian`), cemitério improvisado, Ruínas de Cardo e a mina inundada. Em x = 300 as muralhas novas de Lúmen cruzam o vale, do rio à serra do norte, com o portão na estrada e a guarda (`cap3_guarda`); ao fim da conversa o portão sobe (flag `cap3.portao_aberto`, lembrada quando o chunk recarrega). O vale é fechado por relevo: garganta do rio ao sul, serra ao norte, morro a leste atrás da cidade. Personagens dos chunks são criados na thread principal ao anexar o chunk.

- **Mapa da região** (`world/stream/estrada_cinzas_map.gd`): ao cruzar x = 40, a `Cartography` troca para a Estrada das Cinzas (e volta ao voltar); cada região guarda o próprio conhecimento. Diferenças com o mapa antigo: Cardo era povoado, a mina era de ferro, o posto e o cemitério não existiam, a muralha de Lúmen é nova.
- **Pisoteio em qualquer lugar:** o mapa de rastro da grama é uma janela de 64 m que acompanha Aren (`GrassField.follow_window`); os campos de grama dos chunks leem o mesmo mapa.

Testes: `--cinzas-test`, `--trail-test`.

**3ª etapa (2026-11-28): o interior de Lúmen** (`world/stream/lumen_city.gd`, montado nos chunks dentro das muralhas). Rua do Portão (portão → arquivo) e Rua do Porto (transversal), calçadas; quadras de casas geminadas (a colisão é a própria casa), com duas janelas de luz habitada; o porto com cais de pedra baixo, píer, água do rio e a outra margem (nada de vazio). Lugares das cenas do Cap. 3, cada um com o personagem e a conversa: a casa antiga com a moradora, o quintal e a árvore (`cap3_casa`, `cap3_arvore`: o círculo de Mara só aparece se Aren não insistir em entrar), o arquivo com Ysra (`cap3_ysra`), o porto com Tovan e os armazéns militares (`cap3_tovan`; a escolha muda o primeiro armazém e as fitas dos moradores) e a oficina com Neris (`cap3_neris`). Mapa próprio (`world/stream/lumen_map.gd`), trocado ao passar o portão. Teste: `--lumen-test`.

**4ª etapa (2026-11-28): Porto Velho, Cap. 4 (1ª parte).** De Lúmen, a trilha segue pelo cais e por uma passagem que o rio abre no morro (z > −27) até Porto Velho (x 410–490, `world/stream/porto_velho.gd`): os quatro armazéns do ano 10 com a cruz da cruzada riscada, cais de pedra baixo, píeres com barcos presos por correntes, dois guindastes, passarelas de madeira entre os armazéns (a arena de Seris), caixotes, o memorial com os nomes e a barricada na passagem costeira. Depois dela, a passagem alagada: a maré empurra de volta ("A maré não deixa passar por aqui."); a falésia fecha o leste. A água do rio diante de Lúmen e do porto é montada por chunk, e a correnteza do porto empurra para o cais. Cenas em `narrative/ink/cap4.ink`: a barricada (começa sozinha ao chegar perto; Seris pergunta por que ele não foi a Lúmen no ano 10, com silêncio cronometrado), o depois do confronto (um ramo por resolução: derrotou, protegeu, correntes, recuou), o memorial e Tovan com os documentos de Edran. Mapa próprio (`porto_velho_map.gd`). Teste: `--porto-test`.

**Chefe 2, Seris** (`actors/bosses/seris/fight.gd`, nó próprio do streamer, fora dos chunks): começa ao entrar no cais entre os armazéns depois da barricada (faixa `boss2`). Ela é rápida, não forte (`seris_corte`, `seris_estocada`); interrompe o golpe pesado de Aren soltando uma carga entre os dois (acerta quem está embaixo e fica como obstáculo) e derruba outras cargas com aviso; três moradores ficam presos. Resoluções (gravam `cap4.seris` e abrem `cap4_depois`): derrotou (vida a 12%: ela se senta, não morre), protegeu (7 s junto dos moradores, mesmo sob ataque), correntes (E nos três postes dos barcos), recuou (depois de ela pedir distância, afastar-se sem atacar). Se Aren morre, tudo volta ao começo. Teste: `--seris-test`.

**Cap. 5: Catedral de Halven** (`world/stream/halven.gd`): ao norte dos armazéns de Porto Velho, numa baixada alagada (`TerrainGen.HALVEN`; chão 40 cm abaixo da água: anda-se com água na canela, com rastros). Nave arruinada com colunas, vigas caídas, bancos e livros boiando, velas acesas (luz habitada), o altar num degrau seco e a sala lateral com os mapas de Mara (`cap5_mapas`: a cópia da costa, Salmar pelo caminho alternativo). Mapa próprio (`halven_map.gd`). **Chefe 3, Edran** (`actors/bosses/edran/fight.gd`): a conversa (`cap5_edran`) termina com `# cena:luta_edran`; ele luta em formação (`edran_lanca`, `edran_formacao`) e chama "Formação!": um soldado real e uma ilusão que só existe na camada do reflexo (`LAYER_SO_REFLEXO`; material claro, sem corpo, não fere, não faz anéis na água). Falas do roteiro pela vida dele e vozes dos companheiros mortos; ao cair abre `cap5_fim` (a insígnia: guardar, destruir, deixar no altar). Faixa `boss3`. O chão dos chunks fica fora do reflexo (onde está abaixo da água, a câmera do reflexo o veria por baixo e ele taparia tudo). Teste: `--edran-test`.

**Cap. 6: Costa de Salmar** (`world/stream/salmar.gd`): a serra ao norte vira uma faixa sobre Porto Velho e Halven, com uma passagem (x ≈ 468) logo ao norte da catedral; depois dela, o campo de Salmar, a vila de pescadores (casas caiadas, banca da comerciante, redes, barcos na praia), o mar (as ondas devolvem para a praia) e o promontório do farol. O farol tem escada em espiral por fora (34 degraus de 0,3 m, colisão redonda da torre e plataforma redonda menor que a escada) e a lanterna é luz habitada de dono desconhecido: só entra no reflexo quando Mara diz "Você demorou." (`luz_conhecida("farol_salmar")`). A subida é silenciosa: a música some (`Sound.music_hold`) e entram as faixas de cinema até a primeira conversa. Mara fica no topo até a Cena 1 (conversa sozinha ao chegar) e depois na casa dela, onde `cap6_mara` leva às cenas seguintes em ordem (vida, carta com os ecos, o que Aren fez, o passado). A Cena 6 é na casa de hóspedes: a mesa com os dois mapas, à luz da vela, e a câmera termina de cima sobre eles (o telhado sai do caminho). Ink em `cap6_salmar.ink`; mapa `salmar_map.gd`. Teste: `--salmar-test`.

**Cap. 7: a estrada antiga e o Homem que Voltou** (`world/stream/estrada_antiga.gd`, `actors/bosses/figura/fight.gd`): a costa de Salmar continua para oeste até `COAST_X0 = 372` (lá a serra desce até o mar); por ela corre a estrada antiga (`Gen.old_road_z`), parecida com a do prólogo, mas tomada pela grama: a árvore parecida com a dos dois, derrubada pela metade (sem os riscos de faca), a placa militar com as marcas de combate, poças nos sulcos. Depois da noite dos mapas, `cap6_mara` leva à introdução (`cap7_inicio`). Ler a placa traz os passos: a figura vem andando do oeste, com a armadura antiga de Aren (sem a carta no cinto), e a conversa (`cap7_figura`) abre a luta. A figura não tem reflexo (as malhas saem da câmera do reflexo), mas tem sombra, passos e mexe as poças. Luta com os golpes de Aren (`figura_*.tres`: o combo de três e o pesado, com aviso e um pouco mais lentos) e o estilo vem da `Telemetry` da jornada inteira: agressivo (cadeias, encurta correndo), recuo (esquiva para trás quando Aren ataca e volta correndo no contra-ataque) ou paciente (guarda, rodeia e pune a recuperação de Aren); o estilo dominante pesa mais, mas os três aparecem. Na metade da vida ela para 5 s: atacar grava `cap7.parado = atacou`; esperar faz ela abaixar a espada ("Você ainda quer vencer alguma coisa?", `esperou`) e voltar a avançar. Ao cair, `cap7_fim` (guardar, deixar ou enterrar a insígnia) e um corte para a base do farol ao entardecer; a armadura e a insígnia deixada/enterrada ficam na estrada. Se Aren cai, levanta ali perto e a figura volta com a entrada curta.

**Cap. 8 e os finais** (`narrative/ink/cap8.ink`, `narrative/ink/finais.ink`, `world/cinematics/ending.gd`): depois da estrada antiga (`cena:volta_farol`), Mara volta ao alto do farol, ao pôr do sol, e a última conversa (`cap8_ultima`) começa sozinha quando Aren chega ao topo (a subida é silenciosa, como no Cap. 6); depois dela, Mara não tem mais conversa (o nó não recomeça). `cena:final` abre o nó `Finais` (filho do streamer), que calcula o final do padrão inteiro (`NarrativeState.finish_game`, que grava no perfil; o título muda depois do IV) e dirige cada um: I — sentados no alto à noite, a câmera desce para o mar; II — Aren desce e vai embora pela costa com a câmera, que volta para a luz acesa ("É apenas uma luz."); III — Mara desce, corte para o amanhecer, a luz do farol se apaga; IV — os dois descem e entram na casa dela, a câmera fica do lado de fora, "A porta fica aberta.". Planos seguros durante as conversas (`_hold`/`_move`/`_release` sobre a `Cutscene`, sem voltar à câmera de jogo no meio). Depois, a última cena (§29) de cima, na mesa dos dois mapas, a frase final, os créditos e o título. Teste: `--final-test` (os quatro finais até os créditos, sem gravar no perfil).

**Histórias secundárias e o epílogo secreto** (`narrative/ink/secundarias.ink`, `world/stream/side_stories.gd`): as cinco do roteiro (§30–34), com as pessoas espalhadas pelo mundo contínuo (lista em `SideStories.npcs()`, de pé no chão da estrada pela altura do terreno) e o que se monta nos chunks (o túmulo de Ivar no cemitério; a casa das janelas acesas, um lugar novo da estrada, `janelas`, com quatro velas de dono conhecido e a moldura do canto que muda depois do conserto). A última entrega: o mensageiro (cemitério) dá a carta de Ivar (`carta_ivar`) para o irmão (Porto Velho), a mãe (Lúmen), o túmulo, ou Aren guarda; e conta da caixa no arquivo. O nome da ponte: a Ponte de Arken leva o nome do comandante da retirada de Varn ("Se parar, todos morrem!"); a conselheira (Lúmen), o registro com Ysra e o velho do cais; quem decide são os moradores. O cartógrafo cego (Lúmen). O soldado que não voltou: Elian (a carroça) pede notícias de Hask (Porto Velho). Elian e Ysra levam a essas histórias depois da primeira conversa (`cap2_elian` → `sec_soldado`, `cap3_ysra` → `sec_ysra`). O epílogo secreto (§28): na caixa de Ysra, a carta do ano 8 (`carta_aren`); depois do final, se Aren guardou o mapa antigo (`prologo.mapa`), a carta (entregar a Mara só nos finais I e IV, deixar no farol, queimar, guardar) e, se ele mexeu no livro da capela, a anotação de Oren no mapa. Não muda o final. Teste: `--side-test`.

**Estrada de Veyr** (`world/greybox/estrada_veyr.gd`, `estrada_veyr_map.gd`, `veyr_grass.gd`, `narrative/ink/estrada_veyr.ink`): ao sul da ravina dos Campos, ~360 m de vale entre serras (relevo próprio, `EstradaVeyr.height`, montado inteiro na cena em faixas de 32 m com colisão de mapa de altura). Aren começa na beira sul, onde a estrada de onde ele veio caiu numa ravina (do lado da câmera); a ravina dos Campos ganhou uma ponte natural de pedra na estrada. No caminho: marco, carroça tombada, cavalo morto (desvio), desertor, abrigo, acampamento (fogueira `DescansoVeyr`, Odile, Calo, Brenna), caixa de mapas (desvio), dois desertores, mirante (a vista abre sozinha uma vez), torre caída com baú, restos da defesa. Mapa próprio na Cartography (região `estrada_veyr`, z > 38,5). A grama é montada em faixas em segundo plano só perto de Aren. Teste: `--veyr-test`.

**Estrada das Cinzas com gente** (`world/stream/cinzas_life.gd`, `world/props/road_walker.gd`, `narrative/ink/cap2_estrada.ink`): as cenas 2 a 4 do Cap. 2 e o caminho. No posto, três coisas para olhar (os mapas com a assinatura de Aren, o registro da operação, a mesa com "...PORTO"); as três juntas gravam `cap2_mapas`, que a Cena 2 do Cap. 4 já lê. A aldeia (lugar novo `aldeia`, fora do mapa antigo): três moradores; o nome que Aren registra ("Pouso", "Pouso (Ardel)" ou nada) vira o nome no mapa. Viajantes com carroça de mão andando pela estrada (`road_walker.gd`, param quando alguém fala com eles). O abrigo nas ruínas de Cardo: chegar perto pela primeira vez traz a tempestade e o velho fala sozinho; a fogueira fica (`DescansoCinzas`: descanso e atributos). Cinco saqueadores (um na estrada, dois no posto, dois na mina) criados pelo streamer na fila de pessoas; os mortos ficam mortos (`cinzas.morto.<nome>`). Na boca da mina, a caixa de lata (pão e um ponto). O buffer de variáveis de instância dos shaders subiu para 262144 (`project.godot`): cada gêmeo de ID usa duas e o mundo tem muitos objetos. Teste: `--cinzas-vida-test`.

**Porto Velho com gente** (`world/stream/porto_life.gd`, `world/props/point_walker.gd`, `narrative/ink/cap4_porto.ink`): ao norte dos armazéns, o bairro dos pescadores (casas com luz, a banca da peixeira, redes secando, o braseiro `DescansoPorto`); a peixeira (comenta Seris antes e depois); as crianças brincando de cruzada (menores: `escala` no modelo e a cápsula sobe para o pé ficar no chão; Aren pode cair morto com elas, corrigir ou passar); os operários de Tovan indo e voltando entre o monte de madeira e a casa nova (`point_walker.gd`); dois desertores na entrada dos túneis (o caminho de Halven), que ficam mortos como os saqueadores; o barco afundado na beira do cais com o pote de barro (um ponto). Teste: `--porto-vida-test`.

**Atributos** (`core/attributes.gd`, autoload `Atributos`; painel `ui/hud/attributes_panel.gd`): força (dano), destreza (velocidade dos golpes, pela velocidade da animação, só no golpe), velocidade (passo e esquiva), fôlego (estamina e recuperação), com retorno decrescente depois de 10. Pontos de três fontes: +3 por chefe resolvido, +1 por tarefa (flags em `TASK_FLAGS`; o Ink também dá com `# ponto:id`), +1 a cada 4 lugares descobertos. Aplicados no painel que abre ao descansar numa fogueira com pontos; vão no save; não se perdem ao morrer. A aba de status do inventário mostra os quatro. Ao cair na Ponte de Arken ou na Estrada de Veyr, Aren volta à última fogueira usada (`descanso.ultimo`). Teste: `--attr-test`.

**Bordas: rocha ou queda, nunca parede invisível** (pedido do usuário). Onde a rocha é alta (paredões, serras), a colisão é a própria rocha; as travas de segurança ficam atrás dela, onde não se chega. Onde há beira (a ravina dos Campos e da Estrada de Veyr, a borda sul do mundo contínuo, que agora desce em penhasco para a garganta do rio), não há trava: quem passa da beira cai, e abaixo de y −5 a queda mata (`aren.gd`, `_check_fall_death`): "Aren cai.", e ele levanta no último lugar seguro (ou na última fogueira). O desmoronamento da estrada é de pedras com colisão cada uma. Verificação: `--bug-hunt` (20 pontos do mundo, 8 direções correndo cada: paredes invisíveis, presos abaixo do chão, fora do mapa, quedas em penhasco) e `--edge-test` (rocha segura, ravina derruba).

**Cair no mundo contínuo:** em vez da fogueira da Ponte de Arken, Aren levanta no último lugar seguro fora de combate (fora da água, no chão), guardado a cada segundo em `ponte_arken.gd` (`_safe_pos`); as bandagens se recompõem. Vale para todas as lutas do mundo contínuo (Seris, Edran, a figura, desertores da estrada).

**Falta (produção):** passarelas que cedem durante a luta; os interiores das casas; o prólogo e a Ponte de Arken ainda são cenas separadas (o corte do prólogo é um salto de 13 anos, e continua sendo corte); Lúmen ainda não existe no fim da estrada; o filtro ASCII e o pisoteio da grama precisam seguir Aren quando o mundo crescer muito (hoje o mapa de pisoteio cobre só o campo); a cartografia ainda não registra a estrada nova.

**Nada de parede invisível, em lugar nenhum** (pedido do usuário). Água tem leito em toda parte e o que segura Aren é a correnteza (rio: raso de 2,4 m junto às margens, depois o leito desce até o joelho e a correnteza empurra de volta, cada vez mais forte para o meio; Aren comenta "A correnteza é forte demais com a armadura."), a queda d'água (lago da cachoeira) ou as ondas (mar do prólogo). A lagoa é rasa. A ilhota do moinho tem borda de entulho com colisão; o vau aparece como pedras e acalma a correnteza no corredor dele. Testes: `--river-test`, `--river-walk-test`, `--ford-test`, prólogo `--sea-test`.

**Bordas são geografia, nunca parede invisível.** Onde o mundo acaba há paredão de rocha (lados e fundo, em duas fileiras, a de trás mais alta como serra), mar, ou, do lado da câmera (sul), a beira de uma ravina, porque um paredão ali taparia Aren; estradas que saem do mapa terminam num desmoronamento. Código: `jogo/world/props/borders.gd` (`cliff`, `ravine`, `rockslide`); verificação: `--edge-test`.

**Terreno alto (2ª versão, pelas referências do usuário).** Nos lados, a borda é uma faixa de planalto (`Borders.ridge`): parede em estratos com contorno irregular (`LowPoly.strata_walls`: camadas de 0,5–0,9 m com saliências, mais escuras embaixo, beirada de capim sobrando no topo), topo com o mesmo chão escuro do campo e **a mesma grama do campo por cima** (`GrassField.height_fn` = `ground_height` da cena), e a serra de rocha com pinheiros atrás. O platô Alto de Veyr segue a mesma receita, com uma rampa de capim. Paredes de penhasco usam o material 11 (pedra maciça); o 2 (pedra) as deixa escuras demais. Uma luz de preenchimento fraca vinda do lado da câmera (`SkyCycle.fill`) ilumina o que olha para a câmera, já que o sol e a lua vêm de trás da cidade. As cores por vértice das peças low-poly são sRGB (`vertex_color_is_srgb`), como o albedo do resto. Beiras de rio e lago continuam com colisão, mas sempre junto de água visível.

## 9. Cutscenes (2026-11-28)

`jogo/world/cinematics/cutscene.gd` (`Cutscene`): uma lista de planos de câmera sobre o `CameraRig` (alvo fixo ou seguido, `size`, `pitch_deg`, transição suave, pausa e legenda por plano), com as faixas de cinema e a HUD escondida (`Events.cinematic`); Esc pula e a câmera volta sem corte. Regras tiradas de referências de direção: plano aberto com panorâmica para mostrar o terreno e o resultado de uma luta; revelar o chefe com a câmera baixa subindo devagar; câmera calma, sem cortes que confundam a direção. Usos: chegada ao Cap. 1 (`ponte_arken.gd`, `arrival_cutscene`) e a entrada de Garran (`garran/brain.gd`, `_intro_shots`). Teste: `--cutscene-test`.

## 10. Rotina por hora do dia (2026-12-01)

`world/props/routine.gd`, posto pelo streamer em quem tem `"rotina": [porta, sai, volta]` (gente da vida do mundo: `porto_life.gd`, `halven_life.gd`, `salmar_life.gd`).

- Fora do horário a pessoa larga o que faz (o `point_walker` para), anda até a porta e some: invisível, sem colisão, conversa desligada, processamento parado. Na hora de sair aparece na porta e volta ao lugar de trabalho; só então o vaivém retoma.
- Chunk montado de noite: a pessoa já nasce em casa.
- Horários: crianças 8h–19h; peixeira e salgadeira até 18–19h; operários 7h–18h; pescador do cesto 5h–18h; o velho das redes fica no braseiro até 22h; a mulher do pão de Halven só de manhã (6h–14h), indo e voltando pelos túneis.
- Quem a história precisa não tem rotina: Mara, Edran, Seris, as quatro pessoas de Salmar e a gente das cenas das Cinzas ficam sempre no lugar.
- As portas ficam do lado de onde a pessoa vem (em Salmar, o lado do mar): o andar é em linha reta, sem desvio de obstáculos.

Teste: `--rotina-test`.

## 11. Menu de pausa (2026-12-01)

`ui/pause/pause_menu.gd`, filho da HUD (CanvasLayer 30, roda pausado). Esc abre: **Continuar**, **Configurações** (as mesmas da tela de título, em `ui/config_opcoes.gd`, compartilhado) e **Salvar e sair para o título** (`SaveSystem.save_now("pausa")` e troca de cena).

- Não abre por cima de outra tela: inventário e mapa (pausam o jogo), painel de atributos, diálogo (`InkBridge.active`), cena ou Aren morto (`estado` MORTO/CENA). Nesses casos o Esc continua fechando a tela que estiver aberta.
- Em combate não salva (o save é sempre fora de luta): o item vira "Sair para o título (volta ao último save)" e pede confirmação.
- O save continua automático (fogueira, capítulo, escolhas, chefe, atributos, mapa); a pausa só acrescenta um save ao sair.
- Corrigido junto: fechar o inventário com Esc deixava o jogo pausado.
- Teste: `--pausa-test`.
