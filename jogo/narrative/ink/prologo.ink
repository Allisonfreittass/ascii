// PRÓLOGO — A PROMESSA (roteiro/o-ultimo-mapa.md, Parte IV)
// Falas: "# fala:NOME". Escolhas com peso: "# tend:presenca=1".
// Eventos para o jogo: "# item:id", "# cena:id" (transições do prólogo).
// As falas dos objetos de cena (árvore, pedra, casa, praia) são provisórias:
// o roteiro só lista os objetos; trocar pelo texto final da equipe.

VAR prologo_promessa = ""
VAR prologo_mapa = false

EXTERNAL tendencia_dominante()

// ---------------------------------------------------------------- Cena 1
== cena1_arvore ==
A árvore onde os dois costumavam descansar. A casca guarda dois riscos de faca, um mais alto que o outro.
{cena1_arvore > 1: Mara ainda alcança o risco dela sem esticar o braço.}
-> END

== cena1_pedra ==
Uma pedra com marcações de distância. "Lúmen — 2 léguas." Alguém riscou o 2 e escreveu 3.
-> END

== cena1_casa ==
Uma pequena construção abandonada. O telhado cedeu de um lado. Dentro, só vento e um banco de madeira.
-> END

== cena1_praia ==
O caminho desce até a praia. O mar está calmo. Daqui, a estrada parece mesmo terminar na água.
-> END

== cena1_mara ==
{prologo_mapa: -> depois}
Você desenhou a estrada errada. # fala:MARA
Está no lugar certo. # fala:AREN
Então por que ela termina no mar? # fala:MARA
Porque ainda não terminei. # fala:AREN
Você sempre diz isso. # fala:MARA
Aren mostra o mapa. Há três lugares marcados: a casa, o campo e o mar.
Mara aponta para uma área vazia.
E aqui? # fala:MARA
* [Ainda não sei o que existe.]
  Ainda não sei o que existe. # fala:AREN
- Então não desenhe. # fala:MARA
Um cartógrafo não pode deixar espaços vazios. # fala:AREN
Pode. Se tiver honestidade suficiente para admitir que não conhece o lugar. # fala:MARA
~ prologo_mapa = true
Ela devolve o mapa. # item:mapa_lumen
-> END
= depois
O sol vai baixar logo. # fala:MARA
-> END

// ---------------------------------------------------------------- Cena 2
== cena2_despedida ==
Quanto tempo? # fala:MARA
Não sei. # fala:AREN
Antes das primeiras neves? # fala:MARA
Aren não responde imediatamente.
Se a guerra durar mais do que você espera, o que eu devo fazer? # fala:MARA
* [Espere por mim.] # tend:imposicao=1
  ~ prologo_promessa = "esperar"
  Espere por mim. # fala:AREN
  Mara observa o rosto dele.
  E se eu cansar? # fala:MARA
  Você não vai. # fala:AREN
  Ela não responde.
* [Viva como quiser. Eu volto quando puder.] # tend:fuga=1
  ~ prologo_promessa = "viver"
  Viva como quiser. Eu volto quando puder. # fala:AREN
  Você fala como se isso fosse simples. # fala:MARA
  Não é. # fala:AREN
  Então por que parece que está tentando tornar simples? # fala:MARA
  Aren olha para o portão.
* [Queria poder escolher isso com você.] # tend:presenca=1
  ~ prologo_promessa = "escolher"
  Não sei. Queria poder escolher isso com você. # fala:AREN
  Mara segura o mapa.
  Pelo menos isso é verdade. # fala:MARA
  Ela dobra o mapa cuidadosamente.
  Vou guardar. # fala:MARA
- # cena:partida
-> END
