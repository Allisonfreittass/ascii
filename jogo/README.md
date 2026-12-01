# O Último Mapa — projeto Godot

Marco atual: **M1 (filtro ASCII sobre greybox)**, em andamento. Ver `../producao/fatia-vertical.md`.

## Resolução

O jogo renderiza sempre em **1920×1080** (`display/window/stretch/mode = viewport`); a janela abre em 1600×900 e escala. Com a célula de 8×14 px, a grade tem 240×77 células, e todas as medidas visuais (ortográfica de 8 m, linhas da grama em px) foram ajustadas a ela.

## Abrir

1. Instale o **Godot 4.7** (edição padrão; a edição .NET só será necessária no M3, por causa do Ink).
2. No Godot, *Importar* → selecione `jogo/project.godot`.
3. F5 abre o título (Continuar · Novo jogo · Configurações · Sair). Novo jogo começa no prólogo; o capítulo 1 é a Ponte de Arken.

## Controles (provisórios)

| Tecla | Ação |
|---|---|
| W A S D | andar |
| Shift | correr |
| J / clique | golpe leve (apertando de novo: combo de 3) |
| K / botão direito | golpe pesado |
| L / Ctrl (segurar) | defender (no tempo certo: defesa perfeita) |
| Espaço | esquivar (duas vezes: rolar) |
| Q | curar (bandagem ou pão duro) |
| E | interagir (abrir baú, descansar na fogueira) |
| F10 | painel de telemetria de combate |
| F4 | painel narrativo (flags, escolhas, tendências, final calculado) |
| 1–9 / ↑↓ + E | escolher no diálogo |
| Tab ou I | inventário (pausa o jogo) |
| M | mapa (pausa o jogo; na primeira vez, "Não era assim.") |
| F8 ou G | depuração: dá Garran por resolvido (abre a grade norte) |
| T / Shift+T | avança / volta uma hora |
| F5 | próximo clima (limpo → nublado → chuva → tempestade) |
| F6 | chama um raio perto de Aren |
| F7 | torna conhecido o dono da luz da torre |
| F9 | alterna ASCII / imagem 3D crua (depuração) |
| V | alterna o modo de visão "terminal verde", com transição em glitch |
| B | modo de comparação: pontilhado Bayer 4×4 em vez de glifos |
| P | troca a paleta da região (Ponte de Arken noite ↔ Campos de Veyr dia nublado) |
| L | depuração: torna conhecido o dono da luz da torre (ela passa a aparecer no reflexo) |
| F3 | mostra fps e região |

## Como o filtro funciona

- `render/ascii/ascii_view.gd`: cria as `SubViewport`s (cor, ID de material, reflexo planar e estado da histerese) e desenha o resultado em caracteres.
- `render/ascii/materials.tres`: **um modo de desenho por material** (`grade`, `passagem`, `vazio`), tamanho de célula, rampa, exposição, cor, halo e brilho, mais as paletas por região. É aqui que se ajusta o visual.
- `render/ascii/ascii_state.gdshader`: roda uma vez por célula: cor média, nível da rampa com histerese, aresta.
- `render/ascii/ascii_screen.gdshader`: monta a tela (glifos, grama em passagem, halo e brilho dos personagens, luzes habitadas e reflexo delas, paleta, visão verde, dithering).
- `render/ascii/ascii_common.gdshaderinc`: código comum aos dois shaders.
- `render/ascii/id_pass.gdshader`: material dos "gêmeos" na camada 20, que escrevem o ID de material e a profundidade.
- `world/props/grass_field.gd` + `grass.gdshader`: grama em traços finos com ponto na ponta (MultiMesh em blocos de 8 m com distância de corte).
- `world/props/light_beacon.gd`: luz habitada; `core/events.gd`: autoload `Events`.
- `world/ambience/wind.gd` + `wind.gdshaderinc`: vento (grama, copas, capa).
- `world/props/water.gdshader`, `waterfall.gdshader`, `foliage.gdshader`, `trail_stamp.gdshader`: água, cachoeira, copas com vento e o pisoteio da grama.
- `actors/aren/aren_model.gd` (modelo de cruzado em primitivas) e `aren.gd` (controle e animação procedural de caminhada, corrida e respiração).
- O material de cada malha vem do metadado `ascii_material` no nó (ou no ancestral mais próximo). Os IDs estão em `tecnico/render-ascii.md` §4. Nós com `ascii_no_twin` não ganham gêmeo de ID.

### Parâmetros principais

| Onde | Parâmetro | Padrão | Efeito |
|---|---|---|---|
| `AsciiView` | `color_scale` | 1.0 | resolução da cena; abaixo de 1 a grama engrossa |
| `AsciiView` | `id_scale` | 0.5 | resolução do passe de ID em relação à cena |
| `AsciiView` | `refl_scale` / `refl_every` | 0.25 / 2 | resolução e frequência do reflexo |
| `AsciiView` | `msaa` | 2× | suaviza os traços da grama |
| `AsciiView` | `halo_radius` | 1.6 m | área em volta dos personagens onde halo e brilho são testados |
| `CameraRig` | `size` / `pitch_deg` | 8 m / 42° | altura visível (Aren ≈ 1/4 da tela) e inclinação 3/4 |
| `GrassField` | `density` / `cut_distance` | 26 por m² / 42 m | quantidade de lâminas e corte |
| shader da tela | `halo_px`, `glow_px`, `glow_strength`, `small_ink`, `edge_min` | 5, 14, 0.22, 2.6, 0.3 | halo, brilho, tinta das células pequenas, contorno na sombra |

## Regenerar o atlas de glifos

```
python3 tools/build_atlas.py caminho/para/fonte.ttf
```

Gera `glyph_atlas.png`, `ramp_lut.png` e `glyphs.json` em `render/ascii/`. Hoje usa DejaVu Sans Mono. As rampas usadas no jogo são as de `materials.tres` (reordenadas pela tinta medida no atlas); a `ramp_lut.png` gerada aqui não é mais lida. Os glifos de uma rampa precisam existir no atlas.

## Captura automática (para testes)

```
godot --path jogo -- --shot=/tmp/cena.png [--raw] [--vision] [--walk] [--pos=x,z] [--known] [--dither] [--palette=N] [--debug]
```

- `--pos=x,z`: coloca Aren num ponto (ex.: `--pos=0,-5` mostra muralha e portão; `--pos=1.5,-3.5` mostra a luz da torre e o lugar do reflexo).
- `--known`: torna conhecido o dono da luz da torre.
- `--debug`: salva também os buffers de ID, estado e reflexo, e imprime as células das luzes.
- `--flicker` (com ou sem `--walk`): conta células de material estático que mudam entre quadros, descontado o passo da câmera. Só vale com a janela em foco.
- `--walk-left`, `--run`: anda para a esquerda (vista de lado) e corre.
- `--hide=No1,No2`: esconde nós (ex.: `--hide=NevoaRio,VagaLumes`) para isolar a causa de uma mudança.
- `--pos=-21.5,-8.3`: lago e cachoeira; `--pos=16.6,19`: píer da lagoa; `--pos=0,-2`: arena.
- `--interact`, `--inventory`, `--resolve`: abre o baú ao alcance, abre o inventário, resolve Garran.
- `--hour=13`, `--weather=tempestade`, `--strike`: hora, clima e um raio perto de Aren. Nas capturas o relógio fica parado e o clima não troca sozinho; `--timelapse` deixa correr.
- `--scene=prologo` / `--scene=titulo`: abre o prólogo ou o título; `--story=N` joga o prólogo inteiro escolhendo a opção N; `--save-test` + `--continue-test` testam o save em dois processos; `--narrative-test` roda as garantias dos finais.
- `--world-test=A` / `--world-test=B`: duas partidas com escolhas opostas (capela, soldado, estandarte) e capturas da ponte, da capela e da estrada.
- `--carto-test`: cartografia na cena real (12 regras), com capturas `_mapa1.png` e `_mapa2.png`.
- `--climb`: testa subir na ponte pela lateral e pela rampa.
- `--combat-test`: 11 regras de combate na cena real (`tecnico/combate.md` §7).
- `--boss`, `--boss-hp=0.69`, `--finisher`: luta com Garran sem a introdução, com vida ajustada, e o golpe final cinematográfico.
- `--swing=leve|pesado|leve_3`: golpe e captura no impacto (`_golpe.png`, `_golpe_cru.png`).
- `--swing-test`: imprime para onde a lâmina aponta (frente/lado/cima) em cada fase de cada golpe, na guarda e na defesa.
- `--audio-test`: som (M8): síntese, laços sem emenda, rio/cachoeira pela distância, superfície dos passos, poça e lama na chuva, golpe, trovão, silêncio. `--audio-dump=pasta` grava todos os sons em .wav para ouvir.
- `--hud-test`: a HUD some andando à toa e volta ao parar e com dano.
- `--map`: abre o mapa ilustrado com o Cap. 1 conhecido e grava `_mapa.png`.
- `--playtest-test`: registro do teste da fatia (mapa, janela de Garran, luz na tela, capela, arquivo).
- `--greybox`: as caixas de antes da arte low-poly (comparação).
- `--ford-test`: o vau fecha antes do relato do soldado e se atravessa andando depois.
- `--edge-test`: anda contra os paredões e a ravina das bordas; ninguém sai do mundo.
- `--alto-test`: sobe a rampa de capim até o platô Alto de Veyr.
- `--river-test`: entra no raso do rio (o pé afunda), deixa rastros, a correnteza segura, sai pela margem; e rastros numa poça.
- `--river-walk-test`: segue o rio pelo raso dos dois lados da ponte sem bater em parede invisível.
- `--scene=prologo --sea-test`: entra no mar do prólogo, as ondas seguram, volta à praia.
- `--cutscene-test`: a chegada do Cap. 1 em planos (plano aberto do campo de batalha, câmera descendo até Aren) e a entrada de Garran (câmera baixa, revelando de baixo para cima); grava `_chegada1.png`, `_chegada2.png`, `_garran.png`.
- `--garran-retry-test`: a conversa de entrada de Garran só na primeira vez; depois de cair, uma linha ("De novo.") e a luta.
- `--vida-test`: fumaça em todas as fogueiras, um bando de pássaros, uma pessoa que vira para Aren e de novo quando ele muda de lado (`_acampamento.png`).
- `--ondas-test`, `--mapa-pintado-test`, `--costa-vida-test`, `--tempo-test`, `--rotina-test`, `--elenco`, `--escudo` (print da defesa com escudo), `--postura-save-test`, `--forca-test`: mar agitado em Salmar: ondas chegam e quebram na praia, o estrondo toca, respingo nas pedras do mar, na tempestade vêm mais seguidas, longe da costa não há ondas (`_calmo.png`, `_tempestade.png`).
- `--tipos-test`: os saqueadores têm tipos variados; o lanceiro luta mais longe que o espadachim; o brutamontes é maior e aguenta mais (`_espadachim.png`, `_lanceiro.png`, `_brutamontes.png`).
- `--musica-test`: as seções das trilhas (abertura, meio quando a luta começa, clímax na metade da vida, pausa que volta sozinha, laço dentro da seção, volta à ambientação). Ver `tecnico/audio-trilhas.md`.
- `--bug-hunt`: de 20 pontos do mundo inteiro, Aren corre em 8 direções; lista paredes invisíveis, quedas e saídas do mapa.
- `--porto-vida-test`: Porto Velho com gente: as seis pessoas do bairro (`_bairro.png`), as crianças menores e de pé no chão, os operários indo e voltando, o braseiro, os desertores dos túneis e o barco afundado.
- `--cinzas-vida-test`: a Estrada das Cinzas com gente: a aldeia (três moradores; o nome registrado vai para o mapa; `_aldeia.png`), o posto (três coisas, dois saqueadores, grava os mapas), saqueador morto fica marcado, os viajantes andam, o abrigo (tempestade, o velho fala sozinho, a fogueira; `_abrigo.png`).
- `--veyr-test`: a Estrada de Veyr: o começo no chão e no mapa certo (`_comeco.png`), correndo pela estrada inteira até os Campos sem cair nem travar, os lugares descobertos, o acampamento com três pessoas e a fogueira (`_acampamento.png`), ajudar Odile dá um ponto, o mirante abre a vista (`_mirante.png`), os três desertores.
- `--attr-test`: atributos: as três fontes de pontos (chefe uma vez, tarefa, ignorar não conta, lugares, Ink), descansar com pontos abre o painel (`_painel.png`), confirmar aplica (passo, dano, estamina, golpe mais rápido só no golpe) e os pontos vão no save.
- `--side-test`: histórias secundárias: as oito pessoas no mundo (de pé no chão), a carta de Ivar do mensageiro ao irmão, a caixa de Ysra (a carta do ano 8), a casa das janelas acesas e o túmulo (`_janelas.png`), e o epílogo secreto depois do final IV.
- `--final-test`: Cap. 8: Mara volta ao alto do farol, a última conversa começa sozinha e não recomeça; cada um dos quatro finais com a sua direção (II: a luz continua acesa; III: o farol se apaga ao amanhecer), a última cena na mesa dos mapas e os créditos (`_finalI..IV.png`, `_mapa.png`). Não grava no perfil.
- `--figura-test`: Cap. 7: introdução com Mara, a estrada antiga (no mapa antigo), a placa e os passos, a figura sem reflexo e com sombra (`_figura.png`), a conversa abre a luta, telemetria vira estilo, agressivo encadeia, recuo esquiva e contra-ataca, paciente pune (`_luta.png`), a parada na metade, cair e levantar ali perto com a entrada curta, a faixa do chefe e a insígnia com a volta ao farol.
- `--salmar-test`: Cap. 6: atravessa a serra até Salmar, sobe a escada do farol degrau por degrau, subida silenciosa, Mara fala no topo, o farol entra no reflexo, as cenas da casa em ordem e a noite com os dois mapas (`_noite.png`).
- `--edran-test`: Chefe 3: mapa de Halven, nave alagada, a luta começa pela conversa, "Formação!" com um soldado real e uma ilusão só no reflexo (`_formacao.png`), Edran cai e a luta se resolve.
- `--seris-test`: Chefe 2: começa no cais, faixa de Seris, golpe pesado vira carga caindo e as quatro resoluções (proteger, correntes, recuar, derrotar).
- `--porto-test`: Porto Velho: atravessa o morro pela trilha do rio, troca de mapa, a cena da barricada começa sozinha, Seris e Tovan, a barricada no mapa.
- `--lumen-test`: interior de Lúmen: mapa da cidade, os quatro personagens das cenas com as conversas, andar pela rua até o arquivo, lugares no mapa.
- `--cinzas-test`: Estrada das Cinzas: mapa da região, Elian na carroça, lugar entra no mapa, portão de Lúmen fechado até a conversa com a guarda.
- `--trail-test`: o rastro na grama existe longe do campo (janela que acompanha Aren).
- `--arrival-test`: chegada do capítulo 1 no fim sul da Estrada de Veyr, longe de Garran, que não se mexe até Aren entrar na arena.
- `--pausa-test`: menu de pausa (Esc): abre e pausa, configurações mudam e voltam, Esc fecha; com o inventário aberto o Esc só fecha o inventário; "Salvar e sair" chega ao título. `--pausa`: print do menu aberto (`_pausa.png`).
- `--stream-test`: mundo contínuo; segue a Estrada para Lúmen até x 190 com os chunks carregando e soltando (nenhum quadro travado, sempre com chão).
- `--ascii=N` e `--celula=N`: força a intensidade do ASCII (0..1) e o tamanho dos caracteres (0, 1, 2) numa captura.
- `--pond-test`: peixes da lagoa (aparecem perto, chegam perto de Aren parado, fogem da corrida).

Teste com pessoas: `producao/teste-m8.md`; números das sessões: `godot --headless --path jogo --script res://tools/playtest_report.gd`.
- `--brake`, `--reverse` (com `--walk-left --run`): corre e solta, ou corre e inverte. Imprime tempo e distância e salva `_meio.png` e `_meio_cru.png` no meio da manobra.
- No modo de captura, Aren ignora o teclado real e só usa a entrada simulada: a janela de teste rouba o foco, e o que você digitasse em outro app chegaria ao jogo.
- `--bench`: tempo de quadro por ablação (rode com `--disable-vsync --max-fps 0`).

## Som (M8)

Trilhas gravadas (feitas pelo usuário, `audio/*.mp3`): `ambinteacao.mp3` toca em laço na exploração (baixa em combate comum e um pouco à noite); ao entrar na arena de um chefe, a faixa dele entra com transição de 3 s (`boss1` Garran, `boss2` Seris, `boss3` o Santo da Retirada, `boss4` o Homem que Voltou) e volta à ambientação quando o chefe é resolvido ou Aren morre. Ligação em `audio/sound.gd` (`TRACKS`). Sem os arquivos, toca a música sintetizada abaixo.

Música sintetizada (reserva; barramento Musica, volume próprio nas configurações), medieval: bordões de sanfona em quintas e oitavas (sem terças, como o organum), alaúde no modo dórico de lá, cantochão em quintas paralelas (vozes distantes) e um tambor de moldura longe, de dia. Some no combate. Ambiente: vento, rio, cachoeira, mar, chuva, trovão, grilos, pássaros, fogueira, folhas, sapos (noite), coruja e corvos.

Nada de arquivo de áudio: `audio/synth.gd` gera cada som ao abrir o jogo (≈1 s, numa thread) e `audio/sound.gd` (autoload `Sound`) mistura as camadas pelo lugar onde Aren está. A cena diz onde há água (`Sound.add_area` / `add_point`) e qual é o chão (`surface_at(pos)`: grama, terra, pedra, madeira, água). Na chuva, grama e terra viram lama e pisar numa poça é um respingo. Barramentos: Master (volume da configuração) ← Mundo (`Sound.silence()` / `unsilence()`) ← Ambiente (abaixa nas conversas) e Efeitos. O título começa em silêncio e o prólogo cala o mundo antes de "O ÚLTIMO MAPA".

## Nível

Grafo, ritmo, baús e HUD em `../tecnico/nivel-ponte-arken.md`. Para verificar o nível:

```
godot --headless --path jogo --script res://tools/level_check.gd
```

## Desempenho: como medir e o que fazer se não bater 60 fps

```
godot --path jogo --disable-vsync --max-fps 0 --resolution 1920x1080 -- --shot=/tmp/b.png --bench
```

Imprime o tempo de quadro completo e quanto cai ao desligar filtro, reflexo, passe de ID e grama. **Deixe a janela em foco até o fim**: sem foco o macOS deixa de desenhar e o teste marca a medida como inválida. No M1 em 1080p: ~11,5 ms por quadro (~87 fps) com vento, água, cachoeira e partículas; filtro ~1,2 ms. Se não bater 60 fps (16,7 ms), na ordem: `refl_every = 3`, `id_scale = 0.25`, `msaa = MSAA_DISABLED`, `color_scale = 0.75`, menos `density` na grama. Detalhes em `tecnico/render-ascii.md` §10.

## Falta no M1

- Plano de corte do reflexo para geometria abaixo da água (hoje evitado no próprio greybox).
- Paleta de Veyr só testada na cena da ponte (a região não tem cena).
- Aren ainda é feito de primitivas; a carta na mão esquerda é pequena demais para ler a esta distância.
