// PORTO VELHO COM GENTE (Cap. 4; world/stream/porto_life.gd põe no mundo).
// O bairro dos pescadores ao norte dos armazéns: a peixeira, as crianças que
// brincam de cruzada, os operários de Tovan, a fogueira; os desertores na
// entrada dos túneis; o barco afundado na margem.
// Técnicas: .claude/skills/roteiro-escolhas.

VAR cap4_criancas = ""
VAR cap4_peixeira = false
VAR cap4_barco = false
VAR cap4_operarios = false

// ---------------------------------------------------------------- o bairro
== cap4_peixeira ==
{cap4_peixeira: A peixeira escama um peixe com três golpes de faca. Hoje tem mais que ontem. -> END}
Uma mulher escama peixe numa tábua apoiada em dois barris. As escamas grudam no braço dela até o cotovelo.
Você não é daqui. # fala:PEIXEIRA
Já fui. Por uns dias. Ano 10. # fala:AREN
Ela para a faca no meio de um peixe.
No ano 10 ninguém daqui era daqui. A gente estava escondido nos porões. # fala:PEIXEIRA
Ela volta ao peixe.
{cap4_seris == "": Se quer passar pela barricada, fala com a Seris. Ela não morde. Corta.} # fala:PEIXEIRA
{cap4_seris != "": A Seris voltou para casa. Dormiu, pela primeira vez em muito tempo.} # fala:PEIXEIRA
~ cap4_peixeira = true
-> END

== cap4_criancas ==
{cap4_criancas != "": -> depois}
Três crianças brincam no meio da rua com pedaços de pau. Uma tem um pano vermelho amarrado no peito.
Eu sou o cruzado! Vocês são o porto! # fala:MENINO
As outras duas caem no chão, mortas de mentira, e riem.
O menino do pano vermelho vê Aren. Vê a cruz no peito dele. Para de rir.
* [Ajoelhar e cair morto também.] # tend:presenca=2
  ~ cap4_criancas = "caiu"
  Aren se ajoelha devagar, com o barulho da armadura, e deita na terra.
  As crianças ficam em silêncio. Depois uma ri. Depois as três.
  O menino tira o pano vermelho e dá para a menina. Agora é a vez dela.
* [Dizer que não era assim.] # tend:imposicao=1
  ~ cap4_criancas = "corrigiu"
  Não era assim. Ninguém ria. # fala:AREN
  As crianças olham para ele. O menino desamarra o pano devagar, como se tivesse feito alguma coisa errada.
  Elas vão brincar mais longe.
* [Passar sem olhar.] # tend:fuga=1
  ~ cap4_criancas = "passou"
  Aren passa. Atrás dele, a brincadeira recomeça, mais baixo.
- -> END
= depois
{cap4_criancas == "caiu": A menina agora usa o pano vermelho. Quando vê Aren, cai morta de mentira e ri.}
{cap4_criancas == "corrigiu": As crianças brincam de pescar agora. Não olham para ele.}
{cap4_criancas == "passou": As crianças continuam brincando de cruzada. Alguém sempre morre.}
-> END

== cap4_operarios ==
{cap4_operarios: Os operários sobem a terceira parede. Tovan grita uma medida errada e ninguém corrige. -> END}
Dois homens carregam uma viga do monte de madeira até a casa nova. Param para respirar quando veem Aren.
Tovan disse para construir por cima. Seris disse para não construir. # fala:OPERÁRIO
A gente constrói uma casa só. Aqui, onde não tinha nada. # fala:OPERÁRIO
Ninguém morreu aqui. A gente perguntou. # fala:OPERÁRIO
~ cap4_operarios = true
Eles levantam a viga de novo.
-> END

// ---------------------------------------------------------------- a margem
== cap4_barco ==
{cap4_barco: O barco afundado continua com a proa para fora da água. -> END}
Na margem, um barco afundado pela metade, a proa para fora d'água. No banco, preso com um prego, um pote de barro tampado.
Dentro, um bilhete enrolado: "Para quem chegar depois: a gente foi pela água. Os que ficaram na estrada não chegaram."
Embaixo, um desenho de criança: um barco e um sol.
~ cap4_barco = true
Aren guarda o bilhete. Deixa o desenho no pote. # ponto:porto_barco
-> END
