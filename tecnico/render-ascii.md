# Renderização ASCII

## 1. Objetivo

Transformar a cena 3D em caracteres com profundidade, escala e materialidade, sem parecer um terminal. Referências: os vídeos do MMORPG ASCII (grama em traços, água em pontos brilhantes, células de tamanho variável) e a arte da cena "A volta" no canvas de design.

## 2. Pipeline por quadro

> **Implementação atual (M1):** em vez de `CompositorEffect`, o filtro é um shader `canvas_item` sobre `SubViewport`s, em `jogo/render/ascii/`. É mais simples, funciona em qualquer renderizador e cabe no orçamento (§10). Migrar para `CompositorEffect` só se o custo dos SubViewports pesar.
>
> | Viewport | Resolução | O que faz |
> |---|---|---|
> | cor | 1× a tela (`color_scale`), MSAA 2× | cena 3D normal; a grama em traços finos precisa da resolução cheia |
> | ID | ½ da cor (`id_scale`) | gêmeos na camada 20: material (R) e profundidade linear (G) |
> | reflexo | ¼ da cor (`refl_scale`), a cada 2 quadros (`refl_every`) | câmera espelhada no plano da água, sem névoa (§7) |
> | estado | 1 pixel por célula base | histerese e todo o trabalho por célula (§5, §6) |
>
> O `ascii_screen.gdshader` lê o estado e só calcula por pixel o que depende do pixel: o material do pixel, o glifo, a paleta e, perto dos personagens, o halo e o brilho.


```
Cena 3D ──► [1] cor + profundidade + normais   (render normal do Godot)
        ──► [2] ID de material                 (SubViewport, ver §4)
        ──► [3] reflexo planar da água         (SubViewport com cull mask, ver §7)
                         │
                         ▼
               [4] Filtro ASCII (compute)
                   por célula:
                   a. luminância média        → índice na rampa do material
                   b. bordas (profundidade/normal) → / \ | _ -
                   c. ID de material          → rampa, tamanho de célula, cor
                   d. histerese temporal      → evita piscar
                   e. máscara de proteção     → anel vazio das luzes
                         │
                         ▼
               [5] Camada nítida (CanvasLayer)
                   UI, avisos de ataque, luzes habitadas, texto do mapa
```

## 3. A grade

- **Célula base:** 8 × 14 px em 1080p (≈ 240 × 77 células). O tamanho é parâmetro global; a proporção vem da fonte.
- **Células por material:** cada material escolhe 0,5×, 1× ou 2× a célula base (`cell_size` em `materials.tres`). Personagens usam 0,5× (4 × 7 px), pedra maciça (muralha, casas, torres) usa 2×. O tamanho é decidido pelo material **do pixel**: a borda de um objeto corta o glifo do vizinho, o que se lê como contorno. Glifos de célula 0,5× têm a tinta multiplicada (`small_ink`), porque o atlas reduzido perde contraste.
- **Fonte:** monoespaçada com bom contraste de tinta entre glifos (JetBrains Mono ou IBM Plex Mono). Licença OFL.

## 4. Buffer de ID de material

O Godot não expõe um G-buffer customizado. Para a fatia vertical:

- Cada `MeshInstance3D` relevante recebe, ao carregar a região, um "gêmeo" na camada visual 20, com a mesma malha e um material `unshaded` que escreve só a cor do ID (`instance uniform int material_id`).
- Uma `SubViewport` com câmera espelhada renderiza apenas a camada 20, a 1/4 da resolução da tela (mesma proporção), amostrada no centro de cada célula. O custo é o dobro de draw calls, aceitável na fatia.
- O script `render/ascii/id_pass.gd` cria e destrói os gêmeos automaticamente; ninguém os mantém à mão.

**Depois da fatia:** avaliar trocar os gêmeos por uma única passada (stencil, se a versão do Godot em uso suportar, ou um módulo de motor), caso o número de draw calls pese.

### Materiais

A tabela vive em `jogo/render/ascii/materials.tres` (um `AsciiMaterialDef` por ID), não no shader. Mudar rampa, exposição, cor ou modo de um material não exige mexer em código. As rampas são reordenadas no início do jogo pela tinta medida de cada glifo no atlas (técnica da biblioteca `ascii-magic-art`, ver §12).

| ID | Material | Modo | Célula | Rampa (menos → mais tinta) | Notas |
|---|---|---|---|---|---|
| 0 | céu / vazio | vazio | — | — | portão aberto, lâmpadas das luzes habitadas |
| 1 | névoa | grade | 1 | ` .'`:;` | |
| 2 | pedra | grade | 1 | ` .-:+=*` | rocha natural e penhascos mantêm valor mínimo para as camadas não sumirem na sombra; sem `# % @` para não competir |
| 3 | madeira | grade | 1 | ` .-:+=x` | |
| 4 | água | grade | 1 | ` .-~=` | reflexiva (§7) |
| 5 | vegetação rasteira | **passagem** | — | — | grama em traços e o chão quase preto embaixo |
| 6 | personagem | grade | **0,5** | ` .:-=+oO0@` | valor mínimo 0,5; halo; brilho branco-azulado |
| 7 | tecido do manto | grade | 0,5 | ` .:;%&` | halo; brilho |
| 8 | metal | grade | 0,5 | ` .:!\|I#` | valor mínimo 0,65; brilho azul (espada) |
| 9 | sombra falsa | vazio | — | — | disco sob Aren |
| 10 | folhagem (copas) | grade | 1 | ` .,':;` | |
| 11 | pedra maciça | grade | **2** | ` .:-+=*#%@` | muralha, casas, torres |
| 12 | estandarte | grade | 1 | ` .:;%&` | tecido no mundo, sem halo |
| 13 | cachoeira | **passagem** | — | — | riscos caindo desenhados no shader da queda |
| 14 | insígnia | grade | 0,5 | ` .:+#@` | cruz vermelha de Aren; valor mínimo 0,75 |
| 15 | armadura | grade | 0,5 | ` =+x%#@` | placa escura: glifo denso, cor escura |
| 16 | interativo | grade | 0,5 | ` .:=+#@` | baú fechado: dourado, com halo; a mesma cor para tudo que se pode usar |
| 17 | brasa | grade | 0,5 | ` .,:*` | fogueira do abrigo |
| 18 | inimigo | grade | 0,5 | ` .:-=+xX%` | desertores (material único, para trocar de uma vez) |
| 19 | inimigo em antecipação | grade | 0,5 | ` :=+#%@` | silhueta clara durante a antecipação do golpe (combate.md §2) |
| 20 | chefe | grade | 0,5 | ` .:=+x#%@` | Garran |
| 21 | folhagem clara | grade | 1 | ` .,:;+*%` | pontas das copas (a 10 vira o miolo escuro): profundidade |
| 23 | NPC (Mara) | grade | 0,5 | ` .:-=+oO0@` | tom de pele quente |
| 24 | roupa comum | grade | 0,5 | ` .:-=+oO0@` | Aren no prólogo: quase sem tingir, as cores reais da roupa aparecem |
| 22 | poça | grade | 1 | ` .-~=` | reflexiva, plano em 0 (o filtro desloca o reflexo planar do rio pela diferença de altura) |

**Codificação:** até 25 IDs (0–24). O passe de ID escreve `id / 32` (a viewport é float16), e o estado por célula guarda `material*80 + nível*5 + aresta`, que é exato em float16 até 2048.

**Raio-x:** os personagens (materiais com halo) ganham um segundo gêmeo na camada 19, renderizado sem mais nada (`xray_vp`). Onde o pixel visível não é personagem, mas o raio-x é, o filtro desenha a silhueta apagada, com contorno claro (`xray_strength`). Halo, brilho e raio-x são testados só dentro de até 8 retângulos de tela em volta dos nós do grupo `ascii_halo` (o jogador primeiro, depois o que está na tela).

**Contorno do personagem:** nos materiais com halo, a aresta é só a da silhueta (vizinho que não é personagem, nos quatro lados) e é desenhada clara. Arestas internas (placa × sobreveste) viravam ruído em células de 4 px. Aren também tem uma luz de recorte própria (`LuzPersonagem`, camada visual 5, que só ilumina o personagem): com a lua atrás da cidade, a frente dele ficava na sombra e a silhueta apagava.

**Modos de desenho:**

- `grade`: glifos na grade, com o tamanho de célula do material.
- `passagem`: o pixel da cena passa direto, só com a paleta da região. A grama é geometria de verdade (traço de ~1 px + ponto de ~3 px na ponta, montados em espaço de vista em `world/props/grass.gdshader`), não caracteres; o contraste vem do chão quase preto.
- `vazio`: não desenha nada (fundo).

**Exposição por material:** cada material tem pontos de preto e branco, uma curva (`gamma`) e um valor mínimo depois da curva. É o que separa os planos: o personagem nunca cai abaixo de 0,5, a pedra maciça na sombra (lua atrás da cidade) tem o branco em 0,14 para não sumir, a pedra da ponte tem o branco em 0,3. Uma normalização automática pelo quadro inteiro (como a `ascii-magic-art` faz) foi descartada porque faz a imagem inteira mudar quando algo claro entra na tela, e isso conta como piscar.

**Personagem legível:** células de 0,5×, valor mínimo, cor puxada para o branco, halo escuro de ~5 px (tudo que não é personagem vira fundo perto dele) e brilho somado num raio de ~14 px, com a cor de `glow` de cada material. O halo e o brilho só são testados dentro de retângulos de tela em volta dos nós do grupo `ascii_halo` (`halo_boxes`). A sombra falsa é um disco preto (ID 9), e a grama se recolhe num raio de ~0,9 m em volta de Aren (`ascii_clear_center`, uniform global). O personagem não projeta sombra real.

## 5. Escolha do glifo

Para cada célula:

1. `lum` = luminância média da célula no passe de cor, com curva de contraste por região (exposição definida no `WorldEnvironment`).
2. Se houver quebra de profundidade (segunda derivada, para planos inclinados não virarem aresta) ou troca de material entre células vizinhas → glifo direcional pela orientação da borda: `|`, `_`, `/`, `\`. O contorno aparece **mesmo na sombra** (valor mínimo `edge_min`): com a lua atrás da cidade, a muralha e o portão só se leem pela silhueta.
3. Senão → `rampa[material][lum × tamanho_rampa]`.
4. **Cor:** média da cor da célula (só com as amostras do próprio material), puxada para a cor do material e depois para a **paleta da região** (`palette_strength`). A densidade do glifo carrega a luz; a cor só tinge.

**Paleta por região:** cada região é um `Gradient` (luminância → cor) em `materials.tres`, assado numa LUT com uma linha por região. O fundo da tela é a cor da paleta em 0. Hoje há duas: *Ponte de Arken (noite)*, azulada, e *Campos de Veyr (dia nublado)*, ocre, ainda sem cena (tecla P alterna).

**Onde é calculado:** cor média, nível da rampa e aresta das células 1× e 2× são calculados **uma vez por célula** no passe de estado (`ascii_state.gdshader`) e guardados numa textura RGBA16F (R = material×16 + nível + aresta/8, GBA = cor). O filtro só lê essa textura. Fazer isso por pixel custava ~2,8 ms em 1080p; por célula, ~1,1 ms.

## 6. Estabilidade temporal

ASCII em movimento pisca. Três medidas, todas implementadas:

1. **Câmera em passos de célula.** A posição da câmera no plano da tela é arredondada para múltiplos de uma célula (`CameraRig.cell_coord`). O tamanho da célula em metros vem da altura visível (`size`) e da altura da tela em pixels, para o passo bater exatamente com 8 × 14 px. Os personagens se movem livremente; o fundo anda em passos.
2. **Histerese.** O passe de estado guarda o nível da rampa de cada célula. O nível só muda se o valor novo sair da faixa atual por mais que `margin` (0,04). O estado anterior é lido deslocado pelo passo da câmera daquele quadro, então a histerese acompanha o mundo e não a tela. O estado anterior vem de uma cópia (`copy_vp`, filha da viewport de estado e por isso desenhada antes dela): atraso fixo de um quadro.
3. **Ruído preso ao mundo.** A variação de glifo por célula usa `célula da tela + cam_cell`, que é fixa no mundo porque a câmera anda em células inteiras.

4. **Histerese do passo da câmera.** A câmera só troca de célula quando o alvo se afasta mais de 0,65 célula da atual (`CameraRig.snap_margin`). Arredondar direto fazia a tela alternar entre duas células quando o alvo parava perto do meio de uma.

**Medição** (`--flicker`): compara quadros consecutivos célula a célula, descontado o passo da câmera, fora de Aren e **só em materiais que devem ficar parados** (céu, pedra, madeira, pedra maciça, estandarte); água, grama, copas e cachoeira se movem de propósito. Resultado: 0 célula por quadro parado. Andando, de 1 a 2 células por quadro (de ~8160). A medição só vale com a janela em foco: sem foco, o macOS deixa de desenhar as SubViewports, e o teste avisa.

**Animação e estabilidade:** o que se move de propósito (vento, água, partículas) é ancorado no mundo, não na tela. Partículas transparentes **não podem passar sobre material estático**: cada partícula que nasce ou morre muda a mistura de uma vez e acende uma faixa de células (era a névoa do rio sobre a ponte).

## 7. Reflexo controlável

A água usa reflexo planar: uma `SubViewport` com a câmera espelhada no plano da água. A `cull_mask` dessa câmera decide o que aparece refletido. É o mesmo mecanismo para três regras do roteiro:

| Camada visual | Visível acima da água | Refletida | Uso |
|---|---|---|---|
| 1 `mundo` | sim | sim | padrão |
| 2 `luz_desconhecida` | sim | **não** | luz habitada cujo dono Aren não conhece |
| 3 `so_reflexo` | **não** | sim | ilusões do Santo da Retirada; a figura refletida sem ninguém em cima |
| 4 `sem_reflexo` | sim | **não** | a figura do Chefe 4 |

Quando `Events.light_owner_known(id)` dispara, a luz passa da camada 2 para a 1.

**Implementação:** `refl_vp` renderiza com a câmera espelhada (posição, frente e "para cima" refletidos no plano `water_height`). A imagem resultante tem a mesma linha e a coluna invertida em relação à tela, então o filtro a amostra em `(1 − u, v)` e soma à cor dos materiais `reflective`. Dois cuidados:

- A câmera espelhada fica abaixo da água; com a névoa de altura ela só via névoa. Ela usa uma cópia do `Environment` sem névoa.
- Tudo o que está abaixo do plano da água aparece no reflexo (não há plano de corte oblíquo). As margens e os pilares do greybox começam na linha d'água por isso. Na arte final: nada de geometria abaixo da água perto do rio, ou um plano de corte no shader dos materiais.

A luz habitada também tem um caractere refletido: o filtro projeta a lâmpada pela câmera do reflexo e desenha a estrela com anel vazio só se a célula for de material reflexivo **e** o dono for conhecido. A luz de teste fica numa torre de vigia baixa na margem (≈3,6 m acima da água), para a luz e o lugar do reflexo caberem na mesma tela; com a câmera de 8 m, uma luz a 11 m de altura tinha o reflexo ~110 linhas abaixo, fora da tela, e a ausência não podia ser notada. Tecla L (depuração) torna o dono conhecido.

**Água parada (M8).** O material tem `mirror` (0..1, vai em `mat_glow.w`): com 1, o reflexo não ondula e fica mais forte, como espelho. Usado nas poças e na Lagoa Parada, que fica cheia até a borda (altura 0,015, a mesma das poças, para o deslocamento do reflexo bater). A câmera é ortográfica, então a lua (posta no prolongamento do raio refletido) acompanha Aren como se estivesse no infinito e o reflexo dela cai 3,5 m à frente dele, na água onde ele estiver. O reflexo de Aren cai abaixo dele na tela: aparece quando a água está ao sul dele (no píer, na beira norte).

## 8. Luzes habitadas (a regra da luz)

`world/props/light_beacon.tscn`:

- Tem uma `OmniLight3D` fraca e âmbar (ilumina o entorno na cena 3D) e um `id` de dono.
- Não é desenhada pelo filtro. A camada nítida projeta a posição dela na tela, arredonda para a célula e desenha **um** caractere âmbar.
- Envia ao filtro a célula ocupada. O filtro zera o anel de 8 células em volta (máscara de proteção), garantindo o espaço vazio em qualquer fundo.
- Respeita oclusão: se a profundidade da cena na célula for menor que a da luz, não desenha.
- Implementação: `world/props/light_beacon.gd` (grupo `luz_habitada`; `owner_id`, `known`). A lâmpada é uma esfera na camada 2 ou 1; a `OmniLight3D` tem energia baixa (0,45) para não deixar a parede mais clara que Aren.

## 9. Camada nítida

`CanvasLayer` acima do filtro, alinhada à grade, para o que precisa ser lido com precisão:

- avisos de ataque dos chefes (glifo pisca na célula de origem do golpe durante a antecipação);
- barra de vida e estamina em caracteres;
- diálogo, mapa e menus;
- luzes habitadas.

Nada de combate é comunicado só pelo filtro.

## 10. Orçamento

- Filtro completo ≤ 1,5 ms em GPU integrada de notebook, em 1080p.
- Se passar: reduzir a resolução do passe de ID primeiro, depois o tamanho de células grandes.

**Medido (MacBook Air M1, 1080p, sem vsync, `--bench`):**

| Parte | Custo |
|---|---|
| Quadro completo | 10,2 ms (~98 fps) |
| Filtro (estado + tela) | ~1,2 ms |
| Reflexo (¼, a cada 2 quadros) | ~0,8 ms |
| Grama (57 902 lâminas em blocos de 8 m) | ~0,5 ms |
| Passe de ID (½) | ~0,35 ms |

Em 720p o quadro completo leva 5,5 ms. Antes da otimização, em 1080p: filtro 2,8 ms, reflexo 2,3 ms (½ resolução, todo quadro), ID 1,3 ms (1×), quadro 13,9 ms.

**Como medir:** o Godot não preenche o tempo de GPU por viewport no Metal (`viewport_get_measured_render_time_gpu` volta 0), então o custo de cada parte sai por ablação. `--bench` mede o tempo de quadro com tudo ligado e depois desligando uma parte por vez. Rode sem vsync, senão o tempo trava em 16,7 ms:

```
godot --path jogo --disable-vsync --max-fps 0 --resolution 1920x1080 -- --shot=/tmp/b.png --bench
```

No jogo, F3 mostra fps e região. Para detalhe de GPU no Mac, use o depurador de Metal do Xcode/Instruments (RenderDoc não suporta Metal).

**Se não bater 60 fps**, na ordem: `refl_every = 3` ou `refl_scale = 0.125`; `id_scale = 0.25`; `msaa = MSAA_DISABLED`; `color_scale = 0.75` (a grama fica mais grossa); menos `density` ou menor `cut_distance` na grama.

## 11. Critério de pronto (fatia vertical)

- A cena da ponte em greybox é legível só pelas silhuetas: dá para apontar ponte, portão, água e Aren num print sem cor.
- Andando por 30 s, nenhum glifo de fundo pisca parado.
- A luz da torre não aparece no reflexo; uma luz conhecida aparece (`--pos=1.5,-3.5`, com e sem `--known`).
- 60 fps estáveis na máquina de desenvolvimento.

## 12. Técnicas portadas da `ascii-magic-art`

A biblioteca (JavaScript, MIT) não roda no Godot e não tem entrada de imagem; as ideias foram portadas:

- **Rampas ordenadas por tinta medida.** `ascii_view.gd` mede a cobertura de cada glifo no próprio `glyph_atlas.png` e reordena as rampas de `materials.tres` por ela. Trocar a fonte do atlas não desorganiza as rampas.
- **Curva e "lift".** `gamma` e `min_value` por material vêm da curva de densidade e do `lift()` da biblioteca, que impede glifos coloridos de sumirem no escuro.
- **Camada de cor separada.** A densidade do glifo carrega a luz; a cor vem da cena, do material e da paleta, à parte.
- **Dithering Bayer 4×4** no modo de comparação (tecla B), em blocos de 3 px presos ao mundo.
- **Não portado:** a normalização pelo intervalo do quadro (ver §4, causa pisca).

## 13. Animação do mundo

- **Vento** (`world/ambience/wind.gd` + `wind.gdshaderinc`): uniform global `ascii_wind` (direção, força, rajadas). Faixas de rajada atravessam o campo na direção do vento, em coordenadas de mundo. Lido pela grama, pelas copas (`foliage.gdshader`) e pelo passe de ID (`sway_amount`, para o gêmeo balançar junto). A capa de Aren usa a mesma conta em GDScript (`wind_at`).
- **Grama:** além do vento, um **mapa de pisoteio** na GPU (`trail_stamp.gdshader`, ping-pong como a histerese, 6 texels/m, float16). Aren carimba as lâminas em volta; elas deitam para fora do pé e na direção do passo, ficam mais escuras e se levantam com meia-vida de 7 s (`trail_half_life`). A sombra falsa também escurece as lâminas em volta dele. Flores: 3,5% das lâminas com ponto branco maior (`INSTANCE_CUSTOM.a`).
- **Água** (`world/props/water.gdshader`): ondulação alongada e brilhos piscando, que andam com a correnteza (`flow`, rio em +x, lago devagar). Espuma turbulenta na base da cachoeira. O reflexo ondula na horizontal, preso à linha do mundo (`refl_wobble`).
- **Cachoeira** (`waterfall.gdshader`, material 13 em passagem): colunas de riscos caindo com velocidade própria, mais claras embaixo; respingos e névoa em partículas.
- **Ambiente:** vaga-lumes sobre a grama, névoa rente ao rio (só sobre a água), lua atrás da cidade, que só aparece refletida.
- **Ciclo do dia** (`world/ambience/sky_cycle.gd`, grupo `tempo`): relógio (12 min por dia, começa às 22 h). Move a luz principal (lua fixa atrás da cidade à noite; sol de leste a oeste de dia; laranja no crepúsculo), a luz ambiente e os vaga-lumes (só à noite), e **mistura as paletas do filtro** (noite, dia, crepúsculo e chuva) numa linha dinâmica da LUT, refeita 4× por segundo (`AsciiView.set_palette_weights`). P ainda força uma paleta fixa por vez.
- **Clima** (`weather.gd`, grupo `clima`): limpo, nublado, chuva e tempestade, com transição de ~6 s e troca automática a cada 2–5 min (para estados vizinhos). Nuvens escurecem a luz e puxam para a paleta de chuva. Chuva: riscos (2400 partículas alinhadas à velocidade, em volta do jogador), respingos, anéis na água e grama molhada (`ascii_rain`), e vento até 2,6× mais forte.
- **Sombras das copas na grama:** a grama é desenhada sem iluminação e não recebe sombra. As árvores viram uma textura global (`ascii_trees`: x, z, raio, altura), e `grass.gdshader` escurece as lâminas sob a sombra projetada pela direção da luz (`ascii_shadow`, escrita pelo ciclo do dia), balançando com o mesmo vento das copas.
- **Chão molhado:** `clima.wetness` sobe com a chuva e seca em ~1 min; poças (material 22) aparecem e refletem. Com chuva, pontas de lâmina piscam em azul (gotas).
- **Raios** (tempestade, a cada 5–14 s; J chama um): fita em zigue-zague com galhos, luz forte por ~0,3 s e clarão no filtro (`flash`). Onde cai na grama, queima: o canal A do mapa de pisoteio guarda a queimada (borda irregular; meia-vida de 2 min para voltar a crescer). As lâminas queimadas ficam curtas, tortas e carbonizadas, com brasas nas pontas, e sobem brasas, fumaça e uma luz de fogo que tremula. A chuva apaga as brasas e encurta o fogo.
- **Subir degrau** (`aren.gd`): ao bater numa parede baixa, testa se o corpo cabe erguido até 35 cm e um pouco à frente, sobe e assenta no degrau. Junto com a rampa da cabeceira sul e os lados da ponte abertos em terra, ele volta para a ponte de qualquer lado.
- **Peso da armadura** (`aren.gd`): a velocidade tem módulo e direção separados. A direção gira com limite (9 rad/s andando, 3 correndo), e curvas fechadas custam até 45% da velocidade. Inverter correndo obriga a frear primeiro (≈0,65 s até andar para o outro lado), e soltar o direcional correndo freia em ≈0,5 s, em ≈1,3 m, com pose própria: pé da frente fincado, tronco para trás, agachado, braços e capa jogados para a frente. O corpo olha para onde o movimento vai (sem deslizar de lado), inclina para dentro nas curvas, e o tronco é uma mola puxada pela aceleração, que balança ao parar.
- **Aren** (`actors/aren/`): modelo de primitivas arredondadas sobre um esqueleto de pivôs; animação procedural por tabelas de 8 poses de marcha (caminhada e corrida, Catmull-Rom periódico, misturadas pela velocidade), altura do quadril pela perna de apoio, peso lateral, rotação de quadril e tronco, abas da sobreveste empurradas pelas coxas, capa em molas. Ver comentários em `aren.gd`.

## 14. Intensidade do ASCII e células menores (M8, pedido do usuário)

Referência: um vídeo em que "só se vê que é ASCII prestando atenção". O filtro mistura duas saídas no modo grade: a clássica (só glifos) e uma suave, que é a cor da cena no pixel (com a paleta) modulada pelo glifo (clareia onde há tinta, escurece onde não há). `ascii_amount` (0..1) escolhe a mistura; 1 é o visual de antes.

- Configuração do jogador (`Profile.config`): `ascii` (intensidade, padrão 0,3) e `celula` (0 grandes 8×14, 1 médios 6×10, padrão, 2 pequenos 5×8). Tela de título → Configurações. `AsciiView.apply_style()`; capturas podem forçar com `--ascii=N` e `--celula=N`.
- O tamanho visível da câmera não muda com a célula (a célula só define o passo de encaixe).
- **Materiais 25..31:** o estado por célula guarda `material×80 + nível×5 + aresta` em float16; até 24 é exato. Os materiais 25 a 31 usam o lado negativo (`state_encode` em `ascii_common.gdshaderinc`). O 25 é o **penhasco** (rocha em estratos, tom de arenito, arestas nas saliências).
- **Poça × pedra:** a poça usa só `.,~` e tom azul forte; a pedra usa `-:+=*`. Antes as duas tinham `-` e `=` e se confundiam.

## 15. Grama, chão, nuvens e névoa pelas referências (pedido do usuário)

Referências em `producao/referencias/` (`ref-*.webp/jpg/png`, quadros do vídeo em `video/` e `video-contato.jpg`); comparação em `antes-depois-grama.jpg` e `antes-depois-agua.jpg`.

- **Cor da grama em sRGB.** A lâmina é `unshaded`: a cor vai direto para a tela depois da conversão linear → sRGB. As cores eram escritas como se fossem de tela e saíam claras e "menta". Agora a paleta padrão (`grass_field.gd`, `DEFAULT_COLORS`) é escrita em sRGB e convertida com `srgb_to_linear()` no build; verdes saturados como os das referências.
- **Ponto só no orvalho e nas flores.** Antes toda lâmina tinha ponto na ponta e o campo parecia alfinetes (ou chuva). Agora a lâmina comum é só o traço (`INSTANCE_CUSTOM.a = 0`); ~9% têm ponto: orvalho branco e, às vezes, pétalas amarelas, laranja ou lilás. O caule dessas continua verde (`grass.gdshader`).
- **Mais densa e mais curta:** densidade padrão 52/m² (chunks e Estrada de Veyr: 26), lâminas de 0,22 a 0,52 m, traço de 1,3 px, base mais escura (profundidade).
- **Sombras de nuvem** na grama: manchas grandes e suaves de ruído andando com o tempo (`cloud_shadow` em `grass.gdshader`), como o "fake shadows" do vídeo.
- **Chão verde-escuro** sob a grama (era quase preto): `Color(0.03, 0.065, 0.045)` no terreno contínuo, na Estrada de Veyr, nos Campos e no prólogo.
- **Paleta da vegetação:** o material 5 passava 20% para a paleta da região (azul à noite); agora 6%.
- **Nuvens no reflexo** (`world/props/mist.gd`, `mist.gdshader`): uma camada de nuvens a 30 m que segue Aren e só a câmera do reflexo vê (`LAYER_SO_REFLEXO`): a água mostra nuvens passando pela lua.
- **Névoa baixa** sobre o rio, o lago e a lagoa: bancos translúcidos de ruído que andam devagar (material 1, névoa).
- Custo medido: pior quadro igual (22 ms no `--stream-test`); anexar um chunk subiu de 3,6 para 8,6 ms (mais grama), abaixo do limite de 12 ms.

## 16. Densidade e personalidade, 2ª passada (pedido do usuário)

- **Atlas com 60 glifos** (`tools/build_atlas.py`, agora sem numpy, gerado com Menlo): além dos de antes, `$ 8 B M W N Q X z c v u n r m s w a e Z h k d p q t 1 i ? < > ( )`. As rampas de pedra, madeira, copas, alvenaria, penhasco e água em `materials.tres` usam esses glifos: as massas viram texto variado (`$%&8@`) em vez de fileiras de `+` ou `=`. Depois de refazer o atlas, rodar `godot --headless --import` (senão o Godot usa a importação antiga com o layout novo e os glifos saem trocados).
- **Textura nas massas** (`ascii_screen.gdshader`, `texture_amount = 0.2`): a escolha do glifo numa face lisa varia por célula e em manchas, preso ao mundo (não pisca com o tempo); o personagem fica limpo.
- **Copas com cor e folhas** (`foliage.gdshader`): duas cores misturadas por ruído preso ao mundo (folhas), mais claras em cima, com brilho fraco para não sumirem à noite. As árvores de folha larga dos Campos sorteiam verde, outono vermelho ou ocre (a árvore vermelha do vídeo). Os materiais de copa (10 e 21) quase não tingem mais (`tint_strength 0.12`, paleta 8%): a cor da copa passa.
- **Moitas** (`world/props/bush.gd`): bolas de folhas verdes vivas (às vezes floridas ou de outono) na beira do rio, da lagoa, nas bordas dos Campos, na Estrada de Veyr e nos chunks.
- **Cachoeira:** brilhos que acendem e apagam na frente da queda e espuma onde ela bate na água.
- **Lua com mares e crateras** (`world/props/moon.gdshader`); a água usa uma rampa mais rica e uma curva mais fechada (só o reflexo da lua e das nuvens claras vira glifo cheio).
- **Grama de dia:** global `ascii_daylight` (de `sky_cycle.gd`); a grama, desenhada sem luz, clareia com o dia e a base da lâmina fica menos escura.
- **Correção: o chão do mundo contínuo estava virado para baixo.** Os triângulos do chão e da rocha dos chunks (e da Estrada de Veyr) tinham a face da frente para baixo; o material desenha os dois lados, mas o lado de trás usa a normal invertida e não recebe o sol. Todo o mundo contínuo (Cinzas, Lúmen, Porto Velho, Halven, Salmar) era iluminado só pelo ambiente e parecia quase preto. Agora a ordem dos vértices é `a, c, b`.
- **Personagens** (3ª passada): a placa da armadura é aço (`aren_model.gd`: metal 0,3, brilho especular, borda clara), com volume e reflexo; as rampas de glifos de pessoa, roupa, inimigo, chefe e NPC usam mais caracteres (`coxO08%@`) e um piso de brilho mais baixo, para ter sombra no corpo em vez de um boneco claro e liso.
- **Rochas** (3ª passada): cada face de rocha dos chunks tem estratos (uma faixa clara a cada quatro), manchas quentes e frias por ruído, musgo nas faces menos íngremes e fendas escuras; afloramentos de rocha na face da beira sul. Pinheiros mais verdes, com camadas mais claras em cima.
- **Vida no mundo:** fumaça nas fogueiras (`rest_point.gd`), bandos de pássaros cruzando o céu sobre Aren (`world/props/flock.gd`), pessoas que viram para Aren quando ele chega perto (`world/props/npc_life.gd`). Teste: `--vida-test`.
- **Capturas** (`--shot`): `--zoom=N` aproxima a câmera (N = altura visível em metros); esperam a grama da Estrada de Veyr e os chunks em volta de Aren terminarem (senão a captura saía sem chão).
- **Vegetação misturada** (referências `ref-vegetacao-1/2/3.jpg`): o campo de grama (`grass_field.gd`) tem manchas presas ao mundo: tufos altos e claros (capim verde-amarelado, quase o dobro da altura, às vezes com sementes na ponta), grama baixa e escura, canteiros de rosas (vermelhas e rosadas) e vãos sem grama (o chão escuro, como poças). `patches`/`puddle_gaps` desligam isso (os juncos da lagoa não usam). A rajada de vento clareia a grama em faixas que atravessam o campo; a paleta ganhou verdes-azulados apagados. Grama dos chunks em 22/m² (custo: pior quadro 34 ms no `--stream-test`).
- **Borda da grama irregular** (pedido do usuário: "parece que a grama segue uma parede invisível"): as áreas sem grama (`exclude` em retângulos, `edge_fn` para formas livres como a estrada que faz curva) não cortam mais em linha reta. A borda ondula por ruído (forma grande e tufos pequenos), a grama invade a beira, fica mais rala e mais baixa na faixa de ~1,2 m. O mesmo nas estradas do mundo contínuo (`TerrainGen.grass_allowed`) e da Estrada de Veyr.
- **Grama dos chunks pela grade de alturas:** a altura de cada lâmina é interpolada da grade que o chunk já calculou, em vez de calcular o relevo de novo (eram 1 a 5 s por chunk numa thread; agora ~0,1 s). Sem isso, ao chegar num chunk novo o jogo esperava a grama (soluço de 1 s).
- **Grama densa** (referências `ref-densidade-*.jpg`: um tapete fechado, quase sem chão aparecendo): padrão 95/m² (chunks e Estrada de Veyr 64/m²), lâminas de 0,32 a 0,72 m, traço de 1,6 px, orvalho e flores em 4%; o chão sob a grama é verde de sombra (`Color(0.03, 0.075, 0.06)`) para os vãos lerem como grama no escuro. Custo: pior quadro 33 ms no `--stream-test`.

## 17. Cenário pelo roteiro (pedido do usuário: "se o roteiro fala de um campo de batalha, precisamos ver como um se parece de verdade")

Regra: cada ambiente segue a descrição do roteiro, com o máximo de detalhe onde Aren está (o que não aparece não é montado; ver `world/props/near_detail.gd`).

- **Campos de Veyr (Cap. 1, campo de batalha):** mais destruído que bonito. Crateras com lama, torrões e poça (nada de disco preto); trincheira com parapeito e estacas; ossos, ossada de cavalo, espadas enferrujadas, elmos meio enterrados; capim seco, papoulas só perto das covas e crateras; névoa baixa; a estrada militar abandonada com capim no meio e sulcos de roda (`battlefield.gd`, `ponte_arken.gd`).
- **Estrada das Cinzas (Cap. 2, §14 "Campos abandonados"):** quatro lavouras ao norte da estrada (`TerrainGen.FIELDS`, montadas por `cinzas_props.build_fields`): sulcos do arado em leiras de terra, o capim voltando só em manchas (`TerrainGen.in_field`), restolho de trigo de pé e tombado, cerca de varas com vãos, mourões tortos e caídos, espantalho rasgado (às vezes com um corvo).
- **Lúmen (Cap. 3, §15 "novas construções ocupam os campos"):** ~18% dos lotes de casa são obras (`lumen_city._obra`): alicerce, paredes pela metade, armação de madeira nova (clara) com caibros, andaime de varas com duas plataformas e travessas em X, escada, pilhas de tábuas e de pedra cortada.
- **Halven (Cap. 5, §18 "Cinzas, livros e objetos religiosos flutuam entre os bancos"):** película de cinza em manchas na água (uma malha só), folhas soltas de livro, cruzes de madeira, ícones com moldura dourada, velas apagadas e pedaços de banco queimados, boiando (grupo `boia`).
- **Salmar (Cap. 6, §20 "falésias, praias rochosas e um farol"):** pedras roladas na linha da água (as de baixo, molhadas, mais escuras), faixa de algas da maré, poças de maré cercadas de pedra (grupo `poca`); sob o farol o relevo cai em falésia direto no mar (`TerrainGen.cliff_k`), com blocos caídos e espuma no pé e rochedos de pedras empilhadas na água. Pedras da costa ficam fora do reflexo (`LAYER_SEM_REFLEXO`): o reflexo de pedra na beira parecia pedra voando.
- **Mar agitado em Salmar** (`world/props/surf.gd`, nó "Ondas"; pedido do usuário: "ondas fortes batendo nas pedras"): só roda com Aren na costa. Frentes de espuma vêm do largo em linha torta e rendada (pedaços com largura própria e vãos); no largo não aparecem (só a crista dos últimos ~6 m), quebram, sobem a areia, param e escorrem de volta. Ao passar por uma pedra do mar (grupo `rocha_mar`, meta = raio) ou bater na falésia, o mar explode em respingo (MultiMesh de gotas com gravidade). Som: o laço `mar` (área até a linha da praia, mais alto com chuva), o estrondo `onda` onde a onda quebra mais perto de Aren e `onda_pedra` no respingo (`Synth.wave_crash`). O clima manda: calmo uma onda a cada ~8,5 s; na tempestade a cada ~3,8 s, mais rápidas, sobem mais e o respingo é maior. Teste: `--ondas-test`.
- **Grama sem grade** (pedido do usuário: "parece que a grama segue uma grade"): eram três fontes. (1) A zona da lâmina (capim alto, baixo, rosas, poça) era decidida por célula de meio metro com limiar seco: agora o ruído fica em cache por célula, mas a célula é escolhida com o ponto sacudido (±0,45 m) e o limiar varia por lâmina, então a borda da mancha sai esfarrapada (`grass_field._zone_noise`). (2) O ruído de valor puro deixa manchas alinhadas a x/z: as coordenadas das manchas de grama e das manchas de cinza (`TerrainGen.ash`) são giradas e entortadas por outro ruído; a borda da cinza ondula bem mais. (3) A grama sumia em encosta por célula de 1 m do chunk: agora a inclinação é a do ponto e o limite ondula. A beira da praia de Salmar também ondula (não é mais um z fixo).

## 18. Tempo por lugar (pedido do usuário: tempo ligado ao lugar e ao roteiro)

`world/ambience/weather.gd`, `PERFIS`: cada região sorteia o seu céu (pesos de limpo, nublado, chuva e tempestade) e anda um passo por troca até ele, com vento, névoa baixa em volta de Aren e cinza no ar próprios.

| Região | Céu | Vento | Névoa | Cinza |
|---|---|---|---|---|
| Ponte de Arken | pesado (nublado e chuva) | 1,0 | leve | pouca (fogueiras do campo de batalha) |
| Estrada de Veyr | misto | 1,0 | leve | quase nada |
| Estrada das Cinzas | seco, nublado | 1,2 | — | muita, sempre (a chuva lava) |
| Lúmen | aberto | 0,8 | — | — |
| Porto Velho | garoa | 0,9 | do rio | — |
| Halven | nunca abre | 0,6 | na baixada | do incêndio |
| Salmar | aberto, vento do mar | 1,7 | — | — |

- Ao mudar de região o tempo vai para o do lugar em 15 a 35 s. O roteiro manda na primeira chegada: Salmar abre o céu ("o ambiente muda"), Halven nunca chega limpo. A tempestade do abrigo (Cap. 2) continua forçada.
- Tempo pedido de fora (`set_estado`: história, teste, tecla K) fica 2 min sem o lugar mexer.
- Névoa: um plano de névoa (material 1) que segue Aren, rente ao chão onde ele pisa. Cinza: partículas de flocos girando com turbulência.

Teste: `--tempo-test`.

## 19. Ajustes visuais que sobraram (2026-12-01)

- **Sulcos das lavouras** (`cinzas_props.gd _field`): leiras mais altas e largas, com mais contraste entre o topo e os lados, e o rego escuro entre elas (`_trough`): são as linhas que se leem de cima.
- **Borda da cinza** (`terrain_gen.gd ash_blocks`): a cinza tem a transição mais larga (smoothstep 0,44–0,76), o limite da grama é recortado por ruído e, na faixa da borda, há tufos de capim avançando na cinza e manchas de cinza no capim. Antes a borda corria reta por uns 15 m ao lado da lavoura do x 70. O `ash()` ganhou um entorte de média escala.
- **Serra oeste das Cinzas**: a borda leste dela ondula com z (de x 45 a 55) em vez de uma parede reta em x 42,5–47.
- **Espuma do mar** (`surf.gd`): com luz (não mais sem sombreamento), de noite escurece com o resto em vez de virar barras brancas.
- **Lua sobre o mar de Salmar**: o reflexo virava uma coluna pesada no horizonte; na região de Salmar a lua fica com 55% do tamanho.

## 20. Personagens: peças com ângulo e gente diferente uma da outra (backlog 22)

Pedido do usuário: "Aren parece um monte de círculos; a mão é uma bola" e "o polimento vai cair pra maioria dos NPCs? Pra poder diferenciar um do outro". Todos usam o mesmo esqueleto (`actors/aren/aren_model.gd`), então a mudança vale para todos; os pivôs da animação não mudaram.

- **Armadura** (Aren, Garran, desertores, guarda): ombreiras em três lâminas que descem em leque, com a borda clara; joelheira em placa com asa; cotoveleira em leque; sapato em lâminas até o bico; gola do manto facetada; fivela em placa. As arestas dão ao filtro onde desenhar contorno, em vez de bolas lisas.
- **Mãos**: punho, palma, dedos dobrados e polegar (manopla na armadura, pele na roupa comum).
- **Roupa comum** (material 24, ou `"roupa": "civil"`): túnica com cinto de corda e gola aberta, mangas, calça e bota de couro, abas da túnica no lugar das da sobreveste. Antes os pescadores eram cavaleiros pintados de outra cor, com chapéu de ferro.
- **Variação por pessoa** (`_vary`): sorteada pelo nome (sempre a mesma), só onde a aparência não diz: tom de pele (5), cor de cabelo (6), corte (curto, careca, rabo, coque, desgrenhado), barba, largura do corpo (0,88–1,2), avental, chapéu (palha, gorro, feltro; o "chapéu" de civil não é mais o de ferro), capuz, calça e bota com cor própria. Desertores variam só a largura.
- **Fixos**: quem a história define (`"fixo": true`) não varia: Mara (roupa comum, cabelo longo) e Edran (batina longa, careca, barba grisalha, cruz de madeira no peito). Aren jogador nunca varia.

Ver: `--elenco` (fila com a gente da vida do mundo, Mara, Edran e dois desertores; grava a imagem com e sem o filtro).

## 21. Corpo de verdade (caminho B, pedido do usuário: "como o cara do exemplo fez os personagens")

O boneco de cones e caixas deu lugar a modelos humanos com esqueleto, CC0, de Quaternius (`jogo/actors/modelos/`, `LICENCA.txt`): *Universal Base Characters* e *Modular Character Outfits – Fantasy* (versões gratuitas; texturas reduzidas a 1024 px).

- **Roupas:** cavaleiros, Garran e desertores usam o patrulheiro (couro, malha e ombreira) com a nossa sobreveste com a cruz, o elmo, a capa e o escudo por cima; a gente comum, o camponês (homem ou mulher). A textura da roupa vira cinza (`*_cinza.png`) e a cor vem da aparência de cada um (túnica para o camponês, tom da malha para o soldado). Pele no tom sorteado.
- **Cabeça:** o corpo da roupa não tem cabeça; ela é recortada do corpo-base (triângulos acima do ombro, a mesma pele de ossos). Cabelo (raspado, repartido, longo, coque), barba e sobrancelhas presos ao osso da cabeça, na cor sorteada; o elmo e o chapéu de ferro cobrem o cabelo.
- **Animação continua por código** (`actors/aren/skinned_body.gd`): os pivôs de `aren_model.gd` ficam nas posições dos ossos; a cada quadro cada osso copia a rotação do seu pivô (com a diferença de repouso guardada no começo; os braços em T são baixados). Coxa e canela agora medem 0,425 e 0,452 m; o IK de duas mãos usa o braço do modelo. Dedos fechados em punho.
- **Filtro:** o gêmeo de ID e o de raio-x usam a mesma pele e o mesmo esqueleto (`_follow_skin`), senão ficariam na pose de repouso.
- **Decepar:** o osso da cabeça ou do braço some do corpo (escala ~0) e um pedaço simples voa no lugar.
- O boneco antigo fica disponível com `"boneco": true` na aparência.

**Roupa da época (pedido do usuário: "vê como os cavaleiros cruzados e o povo daquela época se vestia").** Referência: fim do séc. XII (cruzadas).
- **Cavaleiro:** cota de malha da cabeça aos pés (o couro e o pano do patrulheiro tingidos no tom da malha; a ombreira de placa e as braçadeiras saíram, placa é do séc. XIV), saia de malha até o joelho, sobreveste branca com a cruz até o meio da canela, aberta na frente e atrás (para montar), cinto por cima; elmo fechado de topo quase plano com o camal (coifa de malha) no pescoço.
- **Homem do povo:** túnica de lã até o joelho, cinto, meias de lã (calça) e sapato de couro com cores próprias; capuz com gola nos ombros (30% das pessoas), chapéu de palha, gorro ou feltro.
- **Mulher do povo:** vestido até o tornozelo e véu de linho com a touca sob o queixo, cobrindo o cabelo (lista `MULHERES` em `aren_model.gd`). Mara mantém o cabelo solto (é dela), com o vestido longo.
- **Edran:** batina até o tornozelo.
- Cores: lã tingida em tons apagados (as cores de cada aparência).
- Os modelos são carregados uma vez no começo (`SkinnedBody.warm()`), senão a primeira pessoa de cada tipo travava um quadro.

**Capa (pedido do usuário: "a capa precisa de detalhes, está estranha").** `aren_model._cape_strip`: cada faixa tem 22×4 quadros com pregas (3,5 ondas em volta das costas, mais fundas para baixo, casando de uma faixa para a outra), forro mais escuro por dentro, faixas sobrepostas 4 cm (as frestas brancas sumiram), gola franzida nos ombros, broches dourados e cordão na frente. No Aren (sujo), lã encardida de barro embaixo e a barra puída.
