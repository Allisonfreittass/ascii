---
name: combate-espada
description: Use ao criar ou ajustar combate corpo a corpo com espada (golpes, defesa, esquiva, combos, inimigos, chefes, finalizações, desmembramento) ou a movimentação de personagens (andar, correr, inércia, giro, frenagem, poses) no jogo O Último Mapa (Godot 4.7, GDScript, filtro ASCII). Também quando o usuário reclamar que o combate "não tem peso", "desliza", "está fácil" ou que a animação "está ruim".
---

# Combate com espada e movimentação — O Último Mapa

Regras de design e de implementação aprendidas neste projeto. A especificação é `tecnico/combate.md` (§1–§7); este guia diz **como** fazer e **como verificar**.

## 1. Princípios (não negociáveis)

- **O jogo não sabe que é ASCII** (`tecnico/arquitetura.md` §1): hitbox, tempos e física são 3D comum. O filtro só desenha.
- **Comprometimento:** todo golpe tem antecipação, janela ativa e recuperação (`AttackData`). Nada cancela a recuperação, exceto a esquiva, pagando o dobro.
- **Hitbox por trilha de animação, nunca por temporizador.** `combat_rig.gd` gera a animação com as trilhas `.:atk_phase` (0→1→2→3), `Hitbox:active` e `_attack_finished`.
- **Legível em ASCII:** todo golpe inimigo com `aviso = true` emite `Events.telegraph` (um `!` piscando na célula de origem) e troca a silhueta para o material 19 durante a antecipação. Nada essencial depende só da densidade de glifos.
- **Aren não é herói lendário:** estamina curta, sem contra-ataque automático, cura lenta e escassa. A dificuldade nunca pune escolhas narrativas, e `Telemetry` nunca muda a dificuldade.

## 2. Peso (game feel)

| Técnica | Onde | Valor de partida |
|---|---|---|
| Hitstop no impacto | `aren.gd _hitstop` | 0,05 s acerto, 0,03 s defesa (`time_scale` 0,05) |
| Overshoot + segurar no impacto | `attack_poses.gd` | ease-out-back, segura de 2,0 a 2,3 da fase |
| Passo/avanço na janela ativa | `AttackData.avanco` | 0,35 m leve, 0,6 m pesado |
| Mira suave só na antecipação | `_combat_motion` | gira para o alvo até a fase 1, depois trava |
| Rastro da espada e faíscas | `_update_trail`, `_sparks` | 0,16 s; laranja acerto, azul defesa |
| Empurrão em quem apanha | `AttackData.empurrao` | 1,5–9 m/s, amortece a 30 m/s² |
| Lutador pesado não recua de golpe comum | `equilibrio_max >= 100` | Garran |

Golpe sem antecipação visível = injusto; golpe sem impacto (hitstop, passo, faísca) = sem peso. Ajuste nessa ordem.

## 3. Ações de Aren

- **Espada:** começa na bainha das costas. Atacar ou defender **saca primeiro** (0,4 s; a ação pedida fica no buffer e sai em seguida). Guarda sozinha após 6 s sem combate.
- **Duas mãos:** em guarda, golpes e defesa, a mão esquerda vai ao punho por IK de 2 ossos (`_arm_ik`). Correndo (`_run > 0,35`), uma mão só.
- **Defesa cruzada:** espada horizontal à frente do peito, ponta para a esquerda e para cima (orientação imposta no mundo em `_apply_weapon_pose`), mão esquerda na lâmina por IK; cobre ~200° à frente. Com a espada guardada, defender saca às pressas (metade do tempo).
- **Feedback da defesa:** faíscas azuis na lâmina e um tranco; **sem vinheta vermelha** (ela só aparece quando o golpe passa). Sem isso o jogador acha que a defesa "não bloqueia". Perfeita nos primeiros 0,15 s (sem dano, +20 de estamina); comum: 10% do dano, gasta estamina; chute (`quebra_defesa`) quebra a guarda.
- **Combo:** `combo_next` encadeia leve → leve_2 → leve_3 se o botão vier com a fase ≥ 2,1.
- **Esquiva:** passo curto, invulnerável de 0,03 a 0,36 s, por trilha `Combatant:invulneravel`. **Dois toques** (o segundo em até 0,3 s) emendam um **rolamento**: 0,62 s, invulnerável de 0 a 0,5 s, 25% mais rápido, 90% do custo a mais.
- **Mira do inimigo trava** nos últimos 40% da antecipação. Se o inimigo mira até o golpe sair, nenhuma esquiva para o lado funciona e o jogador sente que "acerta sempre".
- **Janelas ativas longas são inesquiváveis:** a janela ativa não pode passar muito da invulnerabilidade da esquiva (investida de Garran: era 0,45 s com 5,5 m de corrida, agora 0,35 s e 4 m).

## 3b. Direção da lâmina (não pelo pulso)

- A pose dos braços sozinha não garante para onde a espada aponta: com o pulso girado o golpe "vai para baixo". Em `aren.gd`, `LAMINA` guarda, por golpe, a direção da ponta **no espaço do personagem** (x = lado, y = cima, z = frente) em três chaves: preparo (fase 1), meio (1,5) e impacto (2). `_blade_dir()` interpola com slerp e `_orient_sword()` gira a espada na mão. Lembre: a frente do Godot é −Z.
- Corte leve atravessa na altura do peito (cima ≈ 0 no impacto); pesado vem de cima-trás e termina à frente, levemente abaixo.
- Legibilidade em ASCII: a lâmina tem largura de verdade e o metal (material 8) contorna contra qualquer material vizinho.
- Medir: `--swing-test` imprime frente/lado/cima por fase. Se "cima" for grande no impacto de um corte, ou "frente" negativa, está errado.

## 4. Movimentação com peso de armadura

- Velocidade em **módulo e direção separados**: o giro é limitado (9 rad/s andando, 3 correndo) e curva fechada custa até 45% da velocidade.
- Inverter correndo → frear primeiro (pé fincado, tronco para trás, braços e capa pela inércia). Soltar o direcional → frenagem de ~0,5 s, não parada instantânea.
- O corpo olha para onde o movimento vai (sem deslizar de lado); inclina para dentro nas curvas; tronco em mola puxado pela aceleração.
- Marcha por tabelas de 8 poses (caminhada e corrida), Catmull-Rom periódico, quadril pela perna de apoio. Cadência = velocidade / comprimento do ciclo (1,45 m andando, 3,0 m correndo): se mudar a velocidade, mude o ciclo, ou o pé escorrega.
- Degraus até 35 cm (`_try_step`); rampas para desníveis maiores.

## 5. Inimigos

- A punição de repetição tem intervalo (4 s por inimigo, 60% de chance): punir uma vez ensina; punir sempre parece trapaça. O chute que quebra a guarda é raro no sorteio (12% contra quem defende).

- **Comum (desertor):** máquina de estados com pesos; dois revezam a "vez de atacar"; memória das 6 últimas ações do jogador, e com 3 iguais escolhe a resposta que pune (ver `tecnico/combate.md` §7).
- **Chefe:** golpe pela distância; janela de punição clara e espacial (estandarte de Garran: vulnerável 2,5 s; investe se Aren estiver no caminho). Fases mudam o espaço e os golpes, não só os números.

## 6. Finalização e desmembramento

- `aren.gd sever("cabeca" | "braco", empurrão)`: a parte vira `RigidBody3D` e voa, com sangue e poça; o esqueleto continua animando nós vazios no lugar.
- Garran: o golpe que o derruba leva o **braço da espada** → câmera lenta 20%, zoom, faixas de cinema → falas → se o último golpe foi pesado (`cap1.garran_fim = morreu`), **execução**: Aren se aproxima e a cabeça voa; senão ele tomba sozinho.
- Desertor: **toda morte decepa**. Golpe pesado leva a cabeça; leve leva o braço (30%: a cabeça).
- **Morto cai no chão:** `fall_down()` tomba o corpo até deitado (de costas se o golpe veio da frente), tira a colisão e o halo. Nunca deixe morto agachado.
- Corte e sangue servem à história (o peso da guerra), não ao espetáculo: uma vez por inimigo, sem repetição gratuita.

## 7. Como verificar (sempre, depois de mexer)

```
godot --path jogo -- --shot=/tmp/c.png --combat-test          # regras de combate (todas OK)
godot --path jogo -- --shot=/tmp/s.png --pos=4,14 --swing=pesado   # pose no impacto: _golpe.png e _golpe_cru.png
godot --path jogo -- --shot=/tmp/f.png --finisher              # golpe final (imprime "FINAL cabeça/braço/flag")
godot --path jogo -- --shot=/tmp/bl.png --block-test           # desertor de verdade contra a defesa: resultados por golpe
godot --path jogo -- --shot=/tmp/k.png --kill-test             # mortes: decepado, deitado, sem colisão
godot --path jogo -- --shot=/tmp/d.png --dodge-test            # cada golpe de Garran × tempo de esquiva × passo/rolamento
godot --path jogo -- --shot=/tmp/b.png --walk-left --run --pos=8,14 --brake   # frenagem: tempo e distância
godot --path jogo -- --shot=/tmp/fl.png --flicker               # a imagem parada não pode piscar
```

- Olhe as capturas **crua** (`--raw` / `_cru.png`) e **em ASCII**: a pose precisa ler nas duas.
- Com a janela sem foco, o macOS não redesenha: capturas ficam velhas e `--flicker`/`--bench` avisam "medida inválida". Confie nos números impressos e repita com foco.
- Acrescente uma checagem ao `--combat-test` para cada regra nova.
- Teste com a IA de verdade, não só chamando `receive_hit`: o `--combat-test` passava enquanto, jogando, a defesa parecia não funcionar (vinheta vermelha, chute em excesso, saque lento).
- Nós com nome repetido ganham nome automático (`@Desertor@2`): dê nomes únicos aos atores para os testes acharem todos.
- **Meta do `--dodge-test`:** com o passo, desviar de tudo entre 0,05 e 0,35 s antes do golpe; com o rolamento, desviar de tudo até 0,7 s antes. Esquiva curta cedo demais contra golpe largo (corte, varredura) pode acertar: é de propósito.
- **UI aberta pausa o jogo** (`get_tree().paused`, HUD com `PROCESS_MODE_ALWAYS`): sem isso, o clique na janela vira ataque.
- Quem decide se "está bom" é quem joga: peça ao usuário um teste concreto ("corra e inverta", "defenda o corte do Garran") depois de cada mudança de sensação.
