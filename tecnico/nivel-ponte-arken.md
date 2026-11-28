# Nível: Ponte de Arken (fatia vertical)

Montado com o método da skill de level design (`gamedev-skills/awesome-gamedev-agent-skills`, `disciplines/level-design`): grafo de salas com o que cada saída exige e o que cada sala dá, lista de ritmo, caminho crítico e caminho dourado, desvios que voltam e pagam o desvio, guiar com luz e marcos, e uma cor única para o que é interativo. Os dados ficam em `jogo/world/greybox/ponte_arken_layout.gd`; a cena usa as salas para as regiões e a arena.

## Grafo

```
                 ┌──────── bosque (pedra de amolar)
campo (início) ──┼──────── lagoa  (carta sem destinatário, no píer)
                 └── abrigo (bandagens, descanso)
                        │
                     arena (Garran)  ── precisa: garran_resolvido ──▶ margem norte ── lago da cachoeira (correia reforçada)
```

- **Caminho crítico:** campo → abrigo → arena → margem norte.
- **Caminho dourado:** campo → bosque → lagoa → abrigo → arena → margem norte → lago da cachoeira.
- Bosque e lagoa são desvios curtos que voltam ao campo. Cada um paga o desvio com um item.

## Ritmo

| Momento | Sala | Intensidade |
|---|---|---|
| ensinar | campo | 0,2 |
| explorar | bosque | 0,3 |
| explorar | lagoa | 0,25 |
| **descanso** | abrigo | 0,05 |
| **clímax** | arena | 1,0 |
| alívio | margem norte | 0,3 |
| recompensa | lago da cachoeira | 0,25 |

O descanso vem logo antes do clímax: a fogueira do abrigo, com o baú de bandagens. A cura é escassa e só se reabastece em abrigos (`combate.md`).

## Verificação

```
godot --headless --path jogo --script res://tools/level_check.gd
```

Confere itens e salas existentes, saídas com volta (ou marcadas `one_way`, sem beco sem saída), alcance com chaves na ordem certa (a chave não pode ficar atrás da própria porta), no máximo 2 momentos intensos seguidos e descanso antes do clímax. Sai com código 1 se algo falhar.

## Arena de Garran

- A ponte (4,4 m) alarga no meio numa **plataforma de 12 × 9 m** sobre o rio. A câmera mostra ~14 m de largura, então a arena inteira cabe na tela e os avisos de ataque ficam legíveis.
- **Mastro do estandarte no centro:** marco visível de longe, e o centro da mecânica do roteiro (Garran tenta levantar o estandarte e fica vulnerável).
- **Pilares quebrados** nos cantos: cobertura e escala. **Mureta baixa** em volta, aberta onde os lances da ponte chegam.
- **Grade levadiça** ao norte, na beira do rio: só abre quando `Events.boss_resolved("garran")` dispara. Até o M6 (combate), a tecla **G** simula isso.
- **Raio-x do personagem:** em 3/4, o estandarte e as árvores podem cobrir Aren. Um passe extra só com os personagens (camada 19) deixa o filtro desenhar a silhueta dele apagada, com contorno claro, por cima do que o cobre.

## Baús e itens

| Item | Tipo | Onde |
|---|---|---|
| A última carta de Mara | história | inicial (roteiro: ele a carrega) |
| Mapa de Lúmen | história | inicial (roteiro: o mapa antigo feito com Mara) |
| Carta sem destinatário | história | ponta do píer da lagoa (gancho para "A última entrega") |
| Pedra de amolar | melhoria (+10% dano) | no meio do bosque oeste |
| Bandagens | suprimento (cura) | abrigo, antes da ponte |
| Correia reforçada | melhoria (+15% estamina) | beira do lago da cachoeira, depois do chefe |

Os itens ficam em `jogo/core/item_db.gd` (nome, tipo, descrição, ícone ASCII, bônus). O inventário é o autoload `Inventory` (`core/inventory.gd`). Baú fechado usa o material **16 (interativo, dourado)**, a mesma cor para tudo que se pode usar; aberto, vira madeira comum.

## Inimigos e descanso

- Dois desertores no caminho do bosque (o momento "explorar" do bosque agora tem combate). Eles revezam o ataque e punem repetição (`combate.md` §7).
- Garran na arena; a introdução começa ao entrar nela.
- A fogueira do abrigo é o ponto de descanso (E): cura, reabastece as bandagens até 3 e reinicia os inimigos. Aren volta para ela ao morrer.

## Limites

O rio, o lago, a lagoa (menos o píer), as laterais do píer, as bordas do mapa, a muralha e o portão da cidade têm colisão invisível. Antes, Aren podia cair no rio e não voltar.

## HUD

Estilo de terminal (referência do usuário): tudo em fonte monoespaçada, painéis pretos com borda fina clara e cantos retos, títulos em caixa alta espaçada, glifos em caixinhas.

Camada nítida (`render-ascii.md` §9), em `jogo/ui/hud/hud.gd`. Os contêineres são interface comum (painéis escuros e translúcidos, borda fina); os ícones dos itens são arte ASCII em fonte monoespaçada, na cor do tipo (pergaminho para história, aço para melhoria, vermelho para suprimento).

- Barra de itens (canto inferior esquerdo): um glifo por item, numa caixinha, como runas, na ordem em que foram obtidos.
- Vida e estamina em caracteres (`[|||||....]`), embaixo, no centro. A estamina é curta e cresce com as melhorias (a correia alonga a barra).
- Linha de atalhos no rodapé.
- Aviso "OBTIDO" no topo, com ícone e descrição.
- Nome do lugar na primeira entrada em cada sala.
- Prompt de interação (`E`).
- Barra inferior: arma equipada, cura rápida (Q), vida e estamina com régua e os glifos dos itens. Local e objetivo no canto superior esquerdo.
- Janela de inventário (`Tab` ou `I`), no layout da tela de armadura da referência: abas por peça (Arma, Elmo, Ombros, Peito, Manoplas, Pernas, Botas, Capa, Escudo), Itens e Registros; fileira de glifos dos itens; chips de material; **Aren ao vivo em ASCII** à esquerda (câmera própria só da camada do personagem; botão direito gira, roda aproxima); detalhe e atributos à direita; atalhos no rodapé.
- Combate: barra do chefe, barrinhas ASCII sobre desertores feridos, `!` piscando na célula de origem dos golpes, legendas, vinheta de dano, "Você caiu" e faixas de cinema no golpe final.
