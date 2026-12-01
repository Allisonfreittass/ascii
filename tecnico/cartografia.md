# Cartografia

Implementa o §37 do roteiro. O mapa é ferramenta de navegação, registro de descobertas e, no fim, documento pessoal. Autoload `Cartography`; tela em `ui/map_view`.

## 1. Princípios

- O jogador nunca recebe um mapa completo. Só existe no mapa o que Aren descobriu ou ouviu.
- O mapa é desenhado com os mesmos glifos e a mesma paleta do mundo. É uma grade de caracteres, como um papel quadriculado.
- Há dois mapas: o **antigo** (de Aren e Mara, ano 2), que não muda, e o **atual**, que Aren desenha por cima. Na tela, os dois aparecem sobrepostos: o antigo em traço apagado, o atual em traço firme. Diferenças entre os dois são informação ("Esta ponte não existia antes").

## 2. Modelo de dados

```gdscript
class_name MapEntry extends Resource

@export var id: StringName              # "ponte_arken", "capela_oren"
@export var tipo: StringName            # estrada, ruina, abrigo, passagem, ponto, combate, rota_maritima
@export var celulas: PackedVector2Array # posições na grade do mapa
@export var conhecimento: int           # 0 desconhecida, 1 relatada, 2 conhecida
@export var fonte: StringName           # "explorado", "npc:elian", "documento:mapas_queimados"
@export var no_mapa_antigo: bool        # existia no mapa de Aren e Mara?
@export var anotacoes: Array[MapNote]
```

```gdscript
class_name MapNote extends Resource

@export var texto: String
@export var tom: StringName             # militar, neutro, pessoal
@export var versao: int                 # anotações são reescritas, não apagadas
@export var substituida_por: int = -1
```

Anotações antigas nunca são apagadas, só marcadas como substituídas. No epílogo, o jogador pode ver o histórico de uma anotação, como "Local onde Oren morreu".

## 3. Níveis de conhecimento na tela

| Nível | Desenho |
|---|---|
| Desconhecida | Papel vazio. Nada de névoa ou "?" decorativo; o vazio é honesto, como Mara pede no prólogo. |
| Relatada | Traço pontilhado `. . .` e nome entre colchetes, com a fonte ("[Abrigo — disse Elian]"). |
| Conhecida | Traço contínuo com os glifos do tipo: `=` estrada, `#` ruína, `^` abrigo, `~` água, `x` combate. |

## 4. Como o jogador registra

- **Automático:** ao entrar numa área nomeada, ela passa a conhecida.
- **Deliberado:** em pontos de interesse, o comando "Registrar" abre uma escolha de anotação (2 a 3 opções escritas no tom atual de Aren). Registrar consome alguns segundos de jogo; em área hostil, isso é um risco.
- **Relatado:** diálogos chamam `map_add(id, nivel=1, fonte)` pelo Ink.
- **Atalhos e passagens:** só abrem depois de existir no mapa como relatada ou conhecida. Exemplo: a passagem ao norte do soldado ferido no Cap. 1.

## 5. Tom das anotações

As opções de anotação seguem o padrão atual de tendência (ver `estado-narrativo.md` §4):

| Padrão | Exemplo para a capela |
|---|---|
| Imposição | "Posição sem valor tático." |
| Fuga | "Evitar." |
| Presença | "Oren está aqui." |
| Misto | "Capela. Nomes nas paredes." |

O jogador escolhe entre as opções disponíveis, mas não escolhe o tom. O tom é o sinal diegético de quem Aren está se tornando.

## 6. O espaço em branco final

A área "onde o mapa terminava no mar" é uma entrada especial, `mar_vazio`, com `conhecimento = 0` permanente. Na última cena, o jogo oferece o instrumento de desenho sobre ela e aceita "não desenhar" como ação (segurar o botão de recuar). É a única vez em que o jogo pede ao jogador para não registrar.

## 7. Critério de pronto (fatia vertical)

- Mapa antigo sobreposto ao atual, com pelo menos três diferenças visíveis no Cap. 1.
- Os três níveis de conhecimento aparecem.
- Uma anotação reescrita (a ponte destruída) com histórico.
- O tom das anotações muda conforme o padrão.

## 8. Implementação (M4)

| Arquivo | O que faz |
|---|---|
| `jogo/core/cartography.gd` | Autoload `Cartography`: entradas por região, níveis (0 desconhecida, 1 relatada, 2 conhecida, nunca rebaixa), anotações reescritas com histórico, tom atual pelo padrão de Aren, diferenças com o mapa antigo, save por região |
| `jogo/core/map/map_entry.gd`, `map_note.gd` | `MapEntry` e `MapNote` desta especificação, mais `antigo_tipo`/`antigo_nome`/`antigo_celulas` (o que era no mapa de Aren e Mara) e `revela` (a lagoa revela o píer) |
| `jogo/world/greybox/ponte_arken_map.gd` | Mapa da região do Cap. 1 numa grade de 96 × 44 |
| `jogo/ui/map_view/map_view.gd` | Tela do mapa (M): grade de caracteres; mapa antigo em sépia por baixo, atual por cima; relatado em pontilhado com a fonte; legenda, diferenças, lugares e anotações com histórico riscado. Pausa o jogo |
| `jogo/world/props/map_point.gd` | Registro deliberado: E, alguns segundos agachado (recusado em combate), escolha de anotação no Ink |
| `jogo/world/props/ford.gd` | Passagem que só aparece depois de estar no mapa (o vau do moinho): antes do relato as pedras ficam sob a água; depois, atravessa-se andando, e chegar à ilhota torna o vau conhecido (`--ford-test`) |
| `jogo/narrative/ink/cap1.ink` | O soldado ferido (Cena 1), "Não era assim" (Cena 4, na primeira vez que o mapa abre) e as opções de anotação por tom |

**No Cap. 1:**
- **Três diferenças:** a Ponte do Moinho virou ruínas no rio; o Vilarejo de Veyr virou o Bosque das Carroças; o píer da lagoa é novo (o abrigo e o vau também).
- **Três níveis:** rio, estrada e muralha começam conhecidos; o vau começa relatado pelo soldado ("[Vau do Moinho — disse o soldado]"); o resto começa como papel vazio.
- **Relatado → atalho:** o soldado ferido relata o vau se Aren o ajuda (gasta a única bandagem), negocia ou fica com ele; ignorar não dá a passagem. O vau leva à ilhota com as ruínas, andando pelas pedras da ponte caída.
- **Anotação reescrita:** nas ruínas, a anotação de Mara ("Ponte do Moinho. Atravessamos aqui na chuva.") vira histórico riscado quando Aren escreve a dele. "Não escrever nada" mantém a dela.
- **Tom:** as opções seguem o padrão de Aren: militar ("Travessia perdida. Sem valor tático."), neutro ("Destruída. Contornar.") ou pessoal ("Caiu. Atravessamos aqui, uma vez.").

**Teste:** `godot --path jogo -- --shot=/tmp/m.png --carto-test` confere os critérios do §7 na cena real (12 regras) e salva capturas da tela do mapa.

## 9. Mapa ilustrado (M8)

A tela do mapa deixou de ser uma grade de caracteres e virou um mapa desenhado em pergaminho (`jogo/ui/map_view/map_canvas.gd`), a partir da mesma grade da `Cartography`. As regras de §1 e §3 continuam: o desconhecido é papel vazio, o relatado é pontilhado com o nome entre colchetes e a fonte, o conhecido é desenho a tinta (árvores, água com linhas de costa, estrada, muralha com a cidade, ponte, ruínas, abrigo, capela) e o mapa antigo fica por baixo em sépia apagada, com o nome antigo sob o atual. O lugar escolhido na lista ganha um círculo vermelho; Aren é um X vermelho. Captura: `--map`.

## 10. Carta do cartógrafo (pedido do usuário: "precisa parecer um mapa de cartógrafo, já que o Aren era um cartógrafo")

A tela do mapa virou uma página inteira de pergaminho (`ui/map_view/parchment.gdshader`: manchas, fibras, dobras, borda queimada), com a carta à esquerda (recortada na moldura) e as anotações do cartógrafo à direita, a tinta, em serifa. O desenho (`ui/map_view/map_canvas.gd`) continua vindo da grade da `Cartography`, mas sem cara de grade:

- **Contornos orgânicos:** cada área (água, mata, campo, colina, povoado) vira um campo suavizado (borrão 3×), deslocado por um ruído largo preso ao papel (até ~25 px) e traçado em curva de nível por *marching squares* (3 subdivisões por célula). Área fina (rio de uma célula) não some: a célula fica acima do nível. Área que toca a borda da região continua para fora até a moldura (o mar não termina em linha reta). Os contornos ficam em cache por região.
- **Água:** lâmina com a margem a tinta, três linhas de costa repetidas para fora (cada vez mais fracas), uma linha interna tracejada, ondinhas e um barco quando a água é grande.
- **Mata:** árvores desenhadas uma a uma (copa em gomos com luz e sombra, ou pinheiro), em grade sacudida, as de baixo cobrindo as de cima. **Colina:** montes com o lado da sombra hachurado. **Campo:** tufos de capim. **Povoado:** casinhas espalhadas. **Estrada e muralha:** curvas suaves (média móvel pelas células).
- **Marcas da carta:** moldura graduada (faixas pretas alternadas), cantos, rosa dos ventos de 16 pontas com flor-de-lis vermelha, escala em passos (1 passo = 0,75 m), faixa com o título, "levantado a pé por Aren, cartógrafo". Aren é uma agulha vermelha que aponta para onde ele olha. O lugar escolhido ganha um círculo vermelho feito à mão.
- O mapa antigo (ano 2) é traço de lápis sépia, um pouco desencontrado; o relatado, contorno pontilhado com o nome entre colchetes.

Captura: `--map` (com `--pos=x,z` para outra região).

## 11. Mapas pintados fora do jogo (pedido do usuário: "gerar os mapas completos no ChatGPT, daí só vamos escondendo as partes ou borrando e quando o Aren desenhar apenas exibe")

A carta desenhada por código (§10) não convenceu. O plano agora: cada região ganha uma pintura feita no ChatGPT, e o jogo só revela o que Aren conhece (desconhecido = pergaminho em branco; rumor = pintura fraca e borrada; explorado = inteira, com borda de tinta irregular). Nomes, agulha de Aren e círculo do lugar continuam desenhados pelo jogo.

Para a pintura bater com o terreno, cada região tem uma **guia** tirada do próprio mundo:

- `jogo/tools/map_guide.gd` (`--shot=x.png --guias=<pasta> [--so=regiao]`): câmera ortográfica de cima, em ladrilhos de 48 m a 6 px/m, levando Aren junto para o mundo contínuo montar os chunks (espera todos os chunks do ladrilho). Grava `<regiao>_cor.png` (foto de dia) e `<regiao>_id.png` (R = material × 8, G = altura, B = cinza do chão ou 255 em lavoura).
- `jogo/tools/map_guide_paint.py <pasta>`: classifica cada pixel nas cores do prompt (água, mata, campo, lavoura, morro, queimado, rocha, calçamento, estrada/madeira, construção), tira os pontinhos com filtro de moda e centra a guia numa tela que o ChatGPT gera (1024², 1536×1024 ou 1024×1536), com `recortes.txt` dizendo onde a região está.

Guias, prompt base e o bloco de cada região: `producao/mapas/` (`prompts.md`, `guias/`). As pinturas voltam em `producao/mapas/pintados/<regiao>.png` (e `_antigo.png`). As pinturas (feitas no Gemini) ficam em `jogo/pintados/`. O Gemini não seguiu as guias ao metro (pôs faixa com o título e mudou proporções; a Estrada de Veyr veio com os lugares fora de ordem e foi refeita no Gemini pedindo a ordem do mundo), então a ligação com o mundo é por pontos de amarração.

**No jogo** (`ui/map_view/painted_maps.gd`, `painted_reveal.gdshader`, `map_canvas.gd`):

- **Amarração:** cada região lista pontos mundo (x, z) → pixel da pintura (a ponte, o farol, os armazéns, os cantos). Um ajuste afim por mínimos quadrados, mais a correção de Shepard com alcance gaussiano (exata em cada ponto, some longe deles). `rotulos` põe nome e revelação de um lugar onde ele está pintado, quando o pintor mudou a ordem.
- **Revelação:** máscara (¼ da pintura) com 1 onde Aren conhece o lugar ou andou, 0,45 no relatado, 0 no resto, borrada e com ruído. Percorrido = pintura inteira; relatado = só os traços, a lápis cinza; desconhecido = transparente (o pergaminho da tela). Fio de tinta na borda. A faixa pintada com o nome da região fica sempre à vista; o branco que o gerador deixou nos cantos some.
- **Caminho:** `Cartography.visit()` marca as células num raio de 9 m em volta de Aren (a cada 0,3 s), por região, e vai no save (`vistos`, base64).
- Por cima da pintura: nomes (centrados, presos à tela), nomes do mapa antigo em sépia, a agulha de Aren e o círculo do lugar. Sem moldura, rosa dos ventos e escala (a pintura tem os seus). Região sem pintura cai na carta desenhada do §10.

Teste: `--mapa-pintado-test` (Salmar usa a pintura, começa quase em branco, andar revela, o farol do mundo cai no farol pintado, o caminho vai no save).

**Mapa antigo pintado (ano 2).** Cada região tem também `pintados/<regiao>_antigo.*`, feito no Gemini a partir da pintura de hoje (mesmo enquadramento): antes da guerra, traço mais leve, tinta desbotada (Cardo inteiro, a mina seca, Lúmen menor, o farol apagado, nenhuma catedral em Halven...). Na tela do mapa, **A** troca para ele: mostra inteiro o que os dois desenharam juntos (entradas `no_mapa_antigo`), com os nomes antigos a sépia; o caminho de hoje não aparece. A antiga pode ter outro tamanho: tudo é medido na de hoje e ela estica no mesmo retângulo (`_psize`). Teste: o último item de `--mapa-pintado-test`.
