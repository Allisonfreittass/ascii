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
