# Backlog (polimento e decisões para depois da fatia vertical)

Pedidos registrados durante a fatia vertical que ficam para o polimento (M8) ou para a produção.

| # | Pedido | Onde | Notas |
|---|---|---|---|
| 1 | ~~**Ícones de itens normais**, não em arte ASCII.~~ **Feito.** | HUD: aviso "OBTIDO", barra de itens, inventário | `jogo/ui/hud/item_icon.gd` (`ItemIcon`): ícones vetoriais com contorno, um por item e um por peça de equipamento (`"eq:Elmo"`). Item novo no `ItemDB` precisa de um desenho ali (sem desenho: um círculo neutro). |
| 2 | **Mundo contínuo, sem bordas e sem telas de load.** *1ª e 2ª etapas feitas: Estrada das Cinzas em chunks até as muralhas de Lúmen, com mapa próprio (`tecnico/arquitetura.md` §8). 3ª etapa: o interior de Lúmen com as cenas 2 a 5 do Cap. 3.* O jogo inteiro acontece num mundo só, carregado em chunks. | Arquitetura (`tecnico/arquitetura.md` §8) | Ver a decisão abaixo. Hoje cada região é uma cena com limites invisíveis e troca de cena (prólogo → ponte). |
| 3 | ~~**A espada some ao bloquear e atacar.**~~ **Feito.** | Render/animação | Lâmina mais larga (7,5 × 3,5 cm), metal com valor mínimo 0,8 e contorno próprio no filtro (o metal contorna contra qualquer outro material, inclusive o corpo de Aren). |
| 4 | ~~**O golpe parece ir para baixo.**~~ **Feito.** | Animação (`aren.gd`) | A direção da lâmina no mundo vem de chaves por golpe (`LAMINA`: preparo, meio, impacto), não de ângulos do pulso. Corte leve: de trás-direita para frente-esquerda na altura do peito; pesado: de cima-trás para a frente. Medir com `--swing-test`. |
| 5 | ~~**Mapa mais detalhado** (referência: mapa de fantasia desenhado à mão).~~ **Feito (M8).** | Tela do mapa | `tecnico/cartografia.md` §9. |
| 6 | ~~**Poça faz "plash", passos diferentes na chuva.**~~ **Feito (M8).** | Som | `Sound.step`: poça visível → respingo; chão molhado → lama. |
| 7 | ~~**HUD some andando à toa** (mais cinematográfico).~~ **Feito (M8).** | HUD | 4 s andando livre: relógio, objetivo, barra e atalhos somem; voltam ao parar 1,6 s, em combate, conversa, menu, aviso de interação, dano ou vida abaixo de 60%. |
| 8 | ~~**Ruínas do moinho inacessíveis andando.**~~ **Feito.** | Nível | O vau era um botão de teletransporte. Agora é um caminho de pedras: some sob a água até o soldado contar dele e depois se atravessa andando. |
| 9 | ~~**Bordas do mundo sem parede invisível.**~~ **Feito.** | Nível | Paredões a oeste, leste e norte; ravina ao sul (lado da câmera); estrada cortada por desmoronamento; no prólogo, o mar ao norte. `tecnico/arquitetura.md` §8. |
| 10 | ~~**Água parada como espelho, peixes; terreno alto com capim** (referências de poças e "high ground").~~ **Feito.** | Render/nível | Material de poça com `mirror` (sem ondulação, reflexo forte); a Lagoa Parada cheia até a borda com ele, refletindo a lua (que acompanha Aren, como no infinito) e Aren; peixes que vagam, fogem da corrida e chegam perto de quem fica parado. Capim e pinheiros no topo dos paredões; platô "Alto de Veyr" com degraus, baú e marco de pedras. |
| 11 | ~~**Penhascos e platô destoando das referências.**~~ **Feito.** | Nível/arte | Penhascos em estratos com contorno irregular; a grama do campo continua no alto; rampa de capim no platô; luz de preenchimento do lado da câmera. `tecnico/arquitetura.md` §8. |
| 12 | ~~**Material próprio de penhasco; poça parecida com pedra.**~~ **Feito.** | Filtro | Material 25 (penhasco); poça só com `.,~`. `tecnico/render-ascii.md` §14. |
| 13 | ~~**Rio: fluxo melhor, andar no raso, rastros na água e nas poças.**~~ **Feito.** | Água | Fluxo mais rápido no meio (flow map), esteiras atrás da ponte e da ilhota, faixa rasa mais clara; rastros em anéis (`world/props/ripples.gd`). |
| 14 | ~~**Visual muito ASCII; deveria ser suave, ASCII só de perto.**~~ **Feito.** | Filtro | Intensidade do ASCII e tamanho dos caracteres nas configurações. |
| 15 | ~~**Sons ambientes melhores e música ambiente.**~~ **Feito.** | Som | Música sintetizada medieval (bordões em quintas, alaúde dórico, cantochão, tambor distante; some no combate), fogueira, folhas, sapos, coruja, corvos. |
| 16 | ~~**Paredes invisíveis no rio e nas bordas.**~~ **Feito.** | Nível | Correnteza, queda d'água e ondas no lugar das paredes; colisão dos penhascos é a rocha. `tecnico/arquitetura.md` §8. |
| 17 | ~~**Garran perto demais do início.**~~ **Feito.** Aren chega em (0, 33), no fim sul da Estrada de Veyr (agora desenhada em terra), de frente para o norte, a 36 m de Garran; Garran só age quando Aren entra na arena (`--arrival-test`). O início em (0, 10,5) ficou só para testes. Antes: Aren nasce em (0, 1.2, 10.5), no pé da ponte, a ~14 m de Garran (z −3,2): sobra do M1/M2. | Nível/combate | Pedido: (1) nascer no fim sul da Estrada de Veyr (z ≈ 33, junto do desmoronamento), de frente para o norte, com a ponte só como marco distante; (2) Garran só reage quando Aren entra na arena (`boss_arena_entered`), nunca de longe; (3) a ponte continua visível do Alto de Veyr. Conferir os testes que dependem da posição inicial. |
| 18 | ~~**Trilhas gravadas do usuário (ambientação e uma por chefe).**~~ **Feito.** | Som | `jogo/audio/*.mp3`, ligadas em `audio/sound.gd` (`TRACKS`); a do chefe entra na arena e sai quando ele é resolvido. |
| 19 | ~~**Mais cinematográfico; o campo não parece campo de batalha; não repetir a conversa do Garran.**~~ **Feito.** | Direção | Ferramenta de cutscene em planos (`world/cinematics/cutscene.gd`: alvo, zoom, ângulo, transição, pausa, legenda; faixas de cinema; Esc pula). Chegada do Cap. 1 em três planos; entrada de Garran com câmera baixa (só na primeira vez; depois, "De novo." e luta). Campos de Veyr com restos da batalha (`world/props/battlefield.gd`) e corvos (`crows.gd`). |
| 20 | ~~**Objetivo do HUD parado no Cap. 1.**~~ **Feito.** | HUD | `hud.gd objective_for_story()`: lê as flags do roteiro do fim para o começo e mostra o primeiro passo ainda não dado (para onde ir, nunca o que escolher); o nome do lugar no canto segue a região do mapa. Teste no `--hud-test`. |
| 21 | ~~**Mapa cru; o chefe chega cedo demais; falta progressão.**~~ **Feito:** Estrada de Veyr (~400 m até a ponte) e atributos. Pedido do usuário. | Nível/sistemas | Do início ao Garran são ~36 m. Alongar o trecho (estrada com encontros, acampamento com pessoas, segredos, desertores) e dar uma progressão: pontos (combate, ajudar pessoas, explorar) aplicados em força, destreza, velocidade e fôlego, na fogueira. Pesquisa: `producao/prompt-pesquisa-mundo-vivo.md` (para o Codex). |
| 22 | ~~**Polimento final: Aren parece um monte de círculos; a mão é uma bola.**~~ **Feito** (`tecnico/render-ascii.md` §20). Pedido do usuário (deixar para o fim). | Personagem/arte | Referências: `producao/referencias/ref-armadura-1.jpg` e `ref-armadura-2.jpg` (um "ASCII MMO"): o corpo é desenhado por glifos com estrutura — parênteses e barras fazendo o contorno e as dobras (`( ) / \ _`), massas de `@ & 8 % 6` no peito e nos ombros, a roupa com padrão próprio em faixas (`$ S s` em linhas, uma barra dourada na borda), a cabeça pequena e o pescoço marcado; um brilho quente (a auréola de fogo) contra o fundo escuro. O que fazer: trocar as esferas do modelo (`actors/aren/aren_model.gd`) por peças com ângulo (ombreiras em placas, luva com dedos/manopla, cintura e saia de malha em faixas); um material de personagem que use a normal para escolher glifos de contorno (como as arestas `| / \ _` do filtro) e padrões por peça (malha, tecido, placa); aplicar em Aren, Garran, desertores e NPCs. |


## Decisão: mundo contínuo em chunks

- O mundo é dividido em chunks (ex.: 64 × 64 m) carregados e descarregados em segundo plano (`ResourceLoader.load_threaded_request`) conforme a distância de Aren. Nenhuma tela de load durante o jogo; só o título.
- As regiões do roteiro (Campos de Veyr, Ponte de Arken, Estrada das Cinzas, Lúmen…) viram áreas contínuas de um mesmo mapa; as "salas" de cada região continuam existindo como áreas de gatilho (nomes, música, cartografia).
- Bordas: sem paredes invisíveis no limite do mundo. O que não pode ser atravessado é geografia (mar, falésias, rio largo) ou narrativa (a grade de Garran).
- Estado por chunk (baús abertos, variantes de mundo) já vive em flags globais (`NarrativeState`), então descarregar um chunk não perde nada.
- Transições do roteiro que pedem corte (prólogo → ano 16) continuam sendo cortes de cena: são saltos no tempo, não viagens.
- O filtro ASCII, o pisoteio da grama e o mapa de sombras das árvores precisam seguir Aren (texturas centradas nele, não na região), e a cartografia passa a ter um mapa por região do roteiro sobre o mesmo mundo.

## Ideias de direção (guardadas)

### Cena de revelação: o mundo inteiro mostrado a Aren

Referência: `producao/referencias/cena-revelacao.jpg` (uma figura pequena no alto de uma duna, de costas; à frente, um vale imenso sob uma abóbada de rocha aberta no céu, nuvens rolando pela borda, um oásis no canto).

- Em algum momento da jornada, Aren caminha e a câmera se afasta e sobe até mostrar o cenário inteiro, com ele minúsculo no quadro. É uma pausa, não um combate nem uma escolha.
- Pede: câmera que sai do enquadramento 3/4 de sempre (sequência de câmera com Aren ainda controlável, andando devagar), escala grande (o mundo contínuo em chunks ajuda) e a regra da luz (alguma luz habitada lá longe, sem reflexo).
- Onde encaixar no roteiro: a decidir (candidatos: chegada a Lúmen; antes do Cap. 6). Não implementar antes disso.
