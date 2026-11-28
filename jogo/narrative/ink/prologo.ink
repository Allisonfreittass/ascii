// PRÓLOGO — A PROMESSA (roteiro/o-ultimo-mapa.md, Parte IV, revisão v1.2)
// Falas: "# fala:NOME". Escolhas com peso: "# tend:presenca=1".
// Eventos: "# item:id", "# cena:id". Escolha com tempo: a opção marcada
// "# silencio # tempo:N" é escolhida sozinha se o jogador não responder em N s.
// Técnicas: .claude/skills/roteiro-escolhas.
// As falas dos objetos (árvore, pedra, casa, praia) são provisórias.

VAR prologo_promessa = ""
VAR prologo_mapa = false
VAR prologo_circulo = false
VAR prologo_gesto = ""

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
Ainda não sei o que existe. # fala:AREN
Então não desenhe. # fala:MARA
Um cartógrafo não pode deixar espaços vazios. # fala:AREN
Pode. Se tiver honestidade suficiente para admitir que não conhece o lugar. # fala:MARA
Ela tira o carvão da mão dele.
Eu faço assim quando não sei. # fala:MARA
No espaço vazio, ela traça uma linha curta que termina num pequeno círculo.
Quer dizer: alguém esteve aqui e ainda não entendeu. # fala:MARA
* [Deixar o círculo.]
  ~ prologo_circulo = true
  Aren não apaga.
  Vai ficar feio. # fala:AREN
  Vai ficar verdadeiro. # fala:MARA
* [Apagar com o polegar.]
  ~ prologo_circulo = false
  Aren esfrega o carvão até o círculo virar uma mancha cinza.
  Mara olha a mancha por um momento. Depois ri, sem muita vontade.
  Um dia você vai deixar um. # fala:MARA
- Ela devolve o mapa. # item:mapa_lumen
~ prologo_mapa = true
-> END
= depois
O sol vai baixar logo. # fala:MARA
{prologo_circulo: Ela passa o dedo no círculo, de leve, sem borrar.|Ela olha a mancha cinza no canto do mapa e não diz nada.}
-> END

// ---------------------------------------------------------------- Cena 2
// Meses depois, a noite antes da partida. A corneta do acampamento toca três
// vezes chamando os que partem ao amanhecer: é o tempo da escolha.
== cena2_despedida ==
Mara está sentada na mureta do portão, com a bússola dela no colo.
Ela não olha para ele quando fala.
O capitão perguntou por você hoje. Pelo nome. # fala:MARA
Eles precisam de alguém que conheça a costa. # fala:AREN
Eles precisam do mapa. # fala:MARA
Ela olha a bolsa no ombro dele, onde está o caderno.
O único que sabe por que a estrada termina no mar. # fala:MARA
É o nosso mapa. # fala:AREN
Eles não sabem disso. # fala:MARA
Uma pausa. Mais baixo:
Você podia ter dito que não era seu. # fala:MARA
Aren não responde.
Quanto tempo? # fala:MARA
Não sei. # fala:AREN
Ela gira a bússola. A agulha treme e volta para o norte.
Antes das primeiras neves? # fala:MARA
Longe, no acampamento, a corneta toca a primeira vez.
Se a guerra durar mais do que você espera, o que eu devo fazer? # fala:MARA
* [Antes das primeiras neves. Eu prometo.] # tend:imposicao=1
  ~ prologo_promessa = "neves"
  Antes das primeiras neves. Eu prometo. # fala:AREN
  Ela finalmente olha para ele.
  Você não gosta de prometer o que não pode medir. # fala:MARA
  Dessa vez eu meço. # fala:AREN
  Mara quase sorri. Guarda a frase como quem guarda uma moeda que talvez não valha nada.
  Então eu vou contar os invernos. # fala:MARA
* [Não espere por mim.] # tend:fuga=1
  ~ prologo_promessa = "nao_espere"
  Não espere por mim. # fala:AREN
  A agulha da bússola para.
  Você está me dando liberdade ou está fugindo dela? # fala:MARA
  Aren não responde.
  Tudo bem. Eu entendi. # fala:MARA
  Ela diz isso como quem não entendeu.
* [Não sei. E isso me dá medo.] # tend:presenca=1
  ~ prologo_promessa = "medo"
  Não sei. E isso me dá medo. # fala:AREN
  Mara fecha a bússola.
  É a primeira coisa que você me diz hoje que não parece um mapa. # fala:MARA
  Ela encosta a cabeça no ombro dele. Os dois ficam quietos até a corneta tocar de novo.
* [Não dizer nada.] # silencio # tempo:14 # tend:fuga=1
  ~ prologo_promessa = "silencio"
  A corneta toca a terceira vez.
  Aren não diz nada.
  Mara espera. Depois guarda a bússola no bolso, devagar, como quem guarda a resposta que não veio.
  Tudo bem. Também é uma resposta. # fala:MARA
- Ela se levanta e estende a mão. Na palma, a bússola.
Leva. Para não errar o caminho de volta. # fala:MARA
* [Segurar a mão dela, não a bússola.] # tend:presenca=1
  ~ prologo_gesto = "mao"
  Aren fecha a mão sobre a dela, com a bússola entre as duas.
  Fica com ela. Eu volto pelo mapa. # fala:AREN
  Mara aperta a mão dele uma vez e solta.
* [Pegar a bússola.]
  ~ prologo_gesto = "bussola"
  Aren pega a bússola. Ainda está quente.
  Ela recolhe a mão antes que ele possa segurá-la.
* [Ir sem pegar nada.] # tend:fuga=1
  ~ prologo_gesto = "nada"
  Aren dá um passo para trás.
  Se eu levar, vou olhar para ela todo dia. # fala:AREN
  Então olha. # fala:MARA
  Ele já está de costas.
- # cena:partida
-> END

// ---------------------------------------------------------------- Capítulo 1: eco da promessa
// Ao chegar à Ponte de Arken, ano 15, a carta. A lembrança muda com o que foi dito.
== cap1_lembranca ==
{prologo_promessa == "neves": Treze invernos. Treze neves. Ele contou todas.}
{prologo_promessa == "nao_espere": Ele disse a ela para não esperar. Nunca soube se ela obedeceu.}
{prologo_promessa == "medo": Ele disse que tinha medo. Foi a última coisa verdadeira que disse a ela.}
{prologo_promessa == "silencio": Ele não respondeu. Treze anos depois, ainda procura a resposta.}
{prologo_gesto == "bussola": No bolso, a bússola dela. A agulha ainda treme antes de achar o norte.}
-> END
