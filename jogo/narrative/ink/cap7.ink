// CAPÍTULO 7 — O HOMEM QUE VOLTOU (roteiro, Cap. 7, §21–22).
// Introdução (Mara, alguns dias depois), Cena 1 (a estrada antiga: a árvore,
// a placa, os passos), a entrada do Chefe 4 e a finalização (a insígnia).
// A luta grava cap7_parado: "esperou" (Aren não atacou quando a figura parou)
// ou "atacou". cap7_insignia: "guardou", "deixou" ou "enterrou".
// Técnicas: .claude/skills/roteiro-escolhas.

VAR cap7_inicio = false
VAR cap7_arvore = ""
VAR cap7_placa = false
VAR cap7_visto = false
VAR cap7_parado = ""
VAR cap7_insignia = ""
VAR cap7_fim = false

// ---------------------------------------------------------------- Introdução
== cap7_inicio ==
Alguns dias passam. Aren conserta redes que não são dele, carrega água, dorme mal. Ninguém pergunta quando ele vai embora.
Mara o encontra na porta da casa de hóspedes, cedo, com o vento ainda frio.
O que vai fazer agora? # fala:MARA
* [Não sei.] # tend:presenca=1
  Não sei. # fala:AREN
  Ela acena com a cabeça, como se fosse a resposta que esperava.
* [Ficar mais uns dias. Se você deixar.] # tend:imposicao=1
  Ficar mais uns dias. Se você deixar. # fala:AREN
  Não é a mim que você tem que pedir. # fala:MARA
* [Não dizer nada.] # silencio # tempo:9 # tend:fuga=1
  Aren olha para o mar.
  Mara espera. Ele não responde.
- Você sempre soube desenhar caminhos. # fala:MARA
Caminhos são mais fáceis. # fala:AREN
Eu sei. # fala:MARA
Ela volta para o farol sem decidir nada por ele.
Aren abre o mapa antigo. A estrada da costa, a que os dois desenharam, ainda sai da vila para oeste.
~ cap7_inicio = true
~ map_add("estrada_antiga", 1, "mapa_antigo")
-> END

// ---------------------------------------------------------------- Cena 1
== cap7_arvore ==
{cap7_arvore != "": A árvore continua deitada sobre a própria sombra. -> END}
Uma árvore parecida com aquela onde os dois descansavam. O vento a derrubou pela metade: o tronco se apoia no chão e as raízes ainda seguram um lado.
Ainda tem folhas.
Aren procura os dois riscos de faca na casca. Não há nenhum.
* [Riscar a casca.] # tend:imposicao=1
  ~ cap7_arvore = "riscou"
  Aren risca um traço com a ponta da faca. Depois para, sem saber à altura de quem.
* [Deixar como está.] # tend:presenca=1
  ~ cap7_arvore = "deixou"
  Aren passa a mão na casca lisa e segue.
- -> END

== cap7_placa ==
{cap7_placa: A placa continua apontando para uma guerra que já acabou. -> END}
Uma placa militar, torta, pregada num poste. A tinta da cruz descascou. Embaixo, uma seta e uma palavra: RETAGUARDA.
Em volta, o chão guarda o resto: lanças quebradas, um escudo amassado, a grama crescendo por dentro de um elmo.
Aren conhece esse tipo de placa. Ele desenhou os mapas que diziam onde pregá-las.
O mapa antigo ainda indica o caminho. A estrada segue para oeste, até onde a serra encontra o mar.
~ cap7_placa = true
~ map_add("estrada_antiga", 2, "explorado")
Passos. Na estrada, vindo do oeste. # cena:passos
-> END

// ---------------------------------------------------------------- Chefe 4: entrada
== cap7_figura ==
{cap7_visto: -> de_novo}
Um homem para no meio da estrada. Usa uma armadura igual à de Aren: o mesmo amassado no ombro, a mesma cruz desbotada no peito.
Não tem carta no cinto.
~ cap7_visto = true
Você voltou. # fala:FIGURA
Sim. # fala:AREN
Para quê? # fala:FIGURA
Para terminar. # fala:AREN
Você sempre diz isso. # fala:FIGURA
A figura levanta a espada.
Então termine. # fala:FIGURA # cena:luta_figura
-> END
= de_novo
A figura espera no mesmo trecho da estrada. Levanta a espada.
Então termine. # fala:FIGURA # cena:luta_figura
-> END

// ---------------------------------------------------------------- Chefe 4: finalização
== cap7_fim ==
{cap7_insignia != "": -> END}
A figura cai de joelhos, depois de lado. A espada fica na grama.
{cap7_parado == "esperou": Desta vez ela não levanta.}
Aren se aproxima. Diante dele, só a armadura antiga. Ele não levanta o elmo para ver o que tem dentro.
Aren tira a insígnia da cruzada do próprio peito.
* [Guardar a insígnia.] # tend:imposicao=1
  ~ cap7_insignia = "guardou"
  Aren guarda a insígnia no bolso, junto do mapa. # item:insignia_aren
* [Deixá-la no chão.] # tend:fuga=1
  ~ cap7_insignia = "deixou"
  Aren a deixa na grama, ao lado da espada. Não olha para trás.
* [Enterrá-la.] # tend:presenca=2
  ~ cap7_insignia = "enterrou"
  Aren cava com as mãos, ao pé da placa. A terra é macia. Demora menos do que ele esperava.
- O vento passa pela estrada.
~ cap7_fim = true
Aren volta para o farol. A luz já está acesa quando ele chega. # cena:volta_farol
-> END
