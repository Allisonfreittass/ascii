// CAPÍTULO 3 — A CIDADE QUE NÃO ESPERA (roteiro, revisão v1.2)
// Cena 1: a guarda do portão. Cena 5: Neris e as cartas.
// Técnicas: .claude/skills/roteiro-escolhas.
// cap3_neris_respeitou entra no cálculo do Final IV (estado-narrativo.md §6).

VAR cap3_procura = ""
VAR cap3_neris = ""
VAR cap3_neris_respeitou = false

// ---------------------------------------------------------------- Cena 1
== cap3_guarda ==
{cap3_procura != "": A guarda risca mais uma linha na lista. Não é o nome dele. -> END}
A guarda do portão confere uma lista. Para no nome dele e volta a olhar o rosto.
Aren? # fala:GUARDA
Sim. # fala:AREN
Pensei que não voltaria. # fala:GUARDA
Muita gente pensou. # fala:AREN
Ela risca alguma coisa na lista. Não é o nome dele: é uma linha ao lado, como quem anota uma devolução.
O que procura? # fala:GUARDA
* [Mara.] # tend:imposicao=1
  ~ cap3_procura = "mara"
  Mara. # fala:AREN
  Só o nome? # fala:GUARDA
  Ela não espera resposta.
  Você fala como se ela fosse um endereço. # fala:GUARDA
* [Minha antiga casa.] # tend:fuga=1
  ~ cap3_procura = "casa"
  Minha antiga casa. # fala:AREN
  A guarda olha para as muralhas novas, depois para ele.
  Casas, a gente reconstrói. Por isso ficam mais fáceis de procurar. # fala:GUARDA
* [Não sei.]
  ~ cap3_procura = "nao_sei"
  Não sei. # fala:AREN
  É a resposta mais comum aqui. # fala:GUARDA
  Ela quase sorri.
  A diferença é que os outros dizem isso saindo. # fala:GUARDA
* [Quero entender o que aconteceu aqui.] # tend:presenca=1
  ~ cap3_procura = "entender"
  Quero entender o que aconteceu aqui. # fala:AREN
  A guarda baixa a lista.
  Aconteceu um cerco. Durou onze semanas. # fala:GUARDA
  O resto você vai ter que perguntar devagar. # fala:GUARDA
- A Mara viveu aqui alguns anos. Deixou a casa antiga. Não sei para onde foi. # fala:GUARDA
As pessoas não costumam ficar esperando para sempre. # fala:GUARDA
Ela abre caminho. Não deseja boa sorte.
-> END

// ---------------------------------------------------------------- Cena 5
== cap3_neris ==
{cap3_neris != "": -> segunda_visita}
A oficina está fechada. Uma mulher varre a serragem de um balcão vazio.
Você é Aren? # fala:NERIS
Sou. # fala:AREN
Ela falou sobre você. # fala:NERIS
O que disse? # fala:AREN
Coisas diferentes. # fala:NERIS
{cap3_procura == "mara": A guarda do portão passou aqui. Disse que você chegou dizendo só o nome dela.} # fala:NERIS
{cap3_procura == "entender": A guarda do portão passou aqui. Disse que você chegou perguntando pelo cerco. Foi o que me fez abrir a porta.} # fala:NERIS
Ela encosta a vassoura.
Ela escreveu cartas durante muitos anos. Algumas mandou. Outras ficaram aqui. # fala:NERIS
Neris toca uma gaveta do balcão, sem abrir.
Posso ver? # fala:AREN
Não são minhas para entregar. # fala:NERIS
-> escolha
= escolha
* [Abra a gaveta. Elas falam de mim.] # tend:imposicao=3
  ~ cap3_neris = "pressionou"
  ~ cap3_neris_respeitou = false
  Abra a gaveta. Elas falam de mim. # fala:AREN
  Neris tira uma chave do bolso e tranca a gaveta, sem pressa, olhando para ele.
  Falam de você. São dela. # fala:NERIS
  Ela volta a varrer. A conversa acabou antes de ele perceber.
* [Por que ela escrevia, se não mandava?] # tend:presenca=1
  ~ cap3_neris = "perguntou"
  Por que ela escrevia, se não mandava? # fala:AREN
  Neris pensa antes de responder.
  Porque era o único lugar onde ela podia ficar brava com você sem você ir embora. # fala:NERIS
  Aren não tem o que dizer a isso.
  -> escolha
* [Tenho medo de ler.] # tend:presenca=2
  ~ cap3_neris = "medo"
  ~ cap3_neris_respeitou = true
  Tenho medo de ler. # fala:AREN
  Neris olha para ele de outro jeito. Menos como guarda de uma gaveta.
  Ela também tinha medo de escrever. Escreveu assim mesmo. # fala:NERIS
  Volte outro dia. Talvez eu deixe você ler algumas. Aqui. Sem levar. # fala:NERIS
* [Tudo bem. São dela.] # tend:presenca=3
  ~ cap3_neris = "aceitou"
  ~ cap3_neris_respeitou = true
  Tudo bem. São dela. # fala:AREN
  Ele dá um passo para trás do balcão.
  Neris demora a responder. Parece que esperava outra coisa.
  Ela disse que você nunca aceitava um não sem desenhar um caminho em volta dele. # fala:NERIS
  Volte outro dia. # fala:NERIS
- -> END
= segunda_visita
{cap3_neris == "pressionou": Neris está varrendo. Não levanta os olhos. A gaveta continua trancada. -> END}
{cap3_neris == "perguntou": -> escolha}
{cap3_cartas != "": Neris acena com a cabeça e continua o que estava fazendo. A gaveta está fechada. -> END}
-> cap3_cartas

// ---------------------------------------------------------------- Cena 6
// As cartas que não chegaram (roteiro, Cap. 3, Cena 6). Só na segunda visita,
// se Aren respeitou o "não" na primeira. Ler, sem levar. Neris indica Salmar.
// Se ele pressionou, Salmar chega pelo caminho alternativo (Cap. 5).
VAR cap3_cartas = ""
VAR cap3_salmar = false

== cap3_cartas ==
Neris abre a gaveta sem dizer nada. Tira um maço amarrado com barbante e põe no balcão, entre os dois.
Aqui. Sem levar. # fala:NERIS
Ela volta para a bancada, de costas, como quem dá espaço.
A primeira está datada do ano 5.
"Hoje o vento virou para o norte e eu fui até o portão sem motivo. A estrada estava vazia. Voltei pelo caminho mais longo."
A segunda, do ano 8. A letra é mais apertada.
"Você escreve sobre rios e pontes. Eu queria uma linha sobre você. Uma. Eu leio as tuas cartas três vezes procurando, e só encontro o mapa."
A terceira não tem data.
"Não sei mais com quem eu falo quando escrevo. O homem das cartas manda distâncias e nomes de lugar. O que eu conhecia contava as pedras do caminho e errava as contas de propósito, para eu corrigir."
A última está dobrada de outro jeito. O papel é mais novo.
"Eu não precisava que ele vencesse a guerra. Precisava saber se, quando tudo desse errado, ele ainda saberia voltar para mim — não como herói, mas como alguém disposto a ficar."
Aren fecha a carta.
Ela ainda está viva? # fala:AREN
Está. # fala:NERIS
Você sabe onde? # fala:AREN
Sei. # fala:NERIS
Neris para o que está fazendo. Não se vira.
Mas não vou decidir por ela se você deve encontrá-la. # fala:NERIS
O maço continua no balcão. A última carta, aberta, em cima.
* [Dobrar as cartas e devolver o maço.] # tend:presenca=2
  ~ cap3_cartas = "devolveu"
  Aren dobra cada carta no vinco que já tinham. Amarra o barbante do jeito que estava.
  Neris recolhe o maço e guarda na gaveta. Desta vez não tranca.
  A costa de Salmar. Tem um farol. # fala:NERIS
  Foi o mais longe que ela conseguiu ir sem sair do mapa. # fala:NERIS
* [Guardar a última no bolso.] # tend:imposicao=3
  ~ cap3_cartas = "guardou"
  Aren dobra a última carta e põe por dentro da armadura.
  Neris vê. Leva um tempo para falar.
  Eu disse sem levar. # fala:NERIS
  Ela recolhe o resto do maço e tranca a gaveta.
  Salmar. A costa. É o que você queria, não é? Um lugar. # fala:NERIS
* [Ler a última de novo.] # tend:presenca=1
  ~ cap3_cartas = "releu"
  Aren lê de novo, devagar. Na segunda vez, a frase demora mais para acabar.
  Neris espera. Quando ele devolve, ela guarda o maço inteiro.
  Na costa de Salmar. Perto do farol. # fala:NERIS
  Ela precisou de um lugar onde a luz voltasse sozinha toda noite. # fala:NERIS
- Do lado de fora, alguém fecha uma janela.
~ cap3_salmar = true
~ map_note("oficina", "Salmar. A costa, perto do farol.", "neutro")
-> END

// Eco no Cap. 6: Neris escreveu para Mara depois da visita de Aren.
== cap6_neris ==
{cap3_neris == "pressionou": A Neris me escreveu. Disse que você pediu para ela abrir a gaveta.} # fala:MARA
{cap3_neris == "pressionou": Mara não diz mais nada sobre isso.}
{cap3_neris == "medo": A Neris me escreveu. Disse que você tinha medo de ler. Eu ri. Depois chorei. Nessa ordem.} # fala:MARA
{cap3_neris == "aceitou": A Neris me escreveu. Disse que você aceitou não ler. Eu precisei ler a carta dela duas vezes.} # fala:MARA
{cap3_cartas == "guardou": Ela também disse que você levou uma. A última.} # fala:MARA
{cap3_cartas == "guardou": Mara estende a mão. Não pede. Espera.}
{cap3_cartas == "devolveu": Ela disse que você amarrou o barbante do jeito que estava. Que ninguém faz isso.} # fala:MARA
-> END

// ---------------------------------------------------------------- Cena 2
// A casa antiga (roteiro, Cap. 3, Cena 2). Não pedir para entrar é o que abre
// a árvore: lá, ao lado da marca dos dois, um círculo recente no estilo de Mara.
VAR cap3_casa = ""

== cap3_casa ==
{cap3_casa != "": -> depois}
Uma criança brinca no quintal. A mulher que estende roupa para quando vê a armadura.
Você morava aqui? # fala:MORADORA
Sim. # fala:AREN
Ela olha para ele mais um pouco. Não pergunta quando.
Então deve conhecer a árvore. # fala:MORADORA
A criança aponta para a árvore antiga, no fundo do quintal.
* [Posso entrar? Só um momento.] # tend:imposicao=2
  ~ cap3_casa = "entrar"
  Posso entrar? Só um momento. # fala:AREN
  A mulher puxa a criança para perto, sem pressa.
  A casa é nossa agora. Comprei depois do cerco. # fala:MORADORA
  Ela não fecha o portão. Também não sai da frente dele.
* [Eu conheço.] # tend:presenca=1
  ~ cap3_casa = "arvore"
  Eu conheço. # fala:AREN
  Aren não pede para entrar.
  A mulher abre o portão do quintal e volta para a roupa.
  Pode ir ver. Ela é mais velha que a casa. # fala:MORADORA
* [Agradecer e ir embora.] # tend:fuga=1
  ~ cap3_casa = "foi"
  Obrigado. # fala:AREN
  Ele já está de costas quando a criança acena.
- -> END
= depois
{cap3_casa == "arvore": A criança corre até a árvore e volta, como quem mostra o caminho.}
{cap3_casa == "entrar": A mulher continua estendendo a roupa. O portão segue onde estava.}
{cap3_casa == "foi": A criança acena de novo. A mulher, não.}
-> END

== cap3_arvore ==
{cap3_casa != "arvore": A árvore fica no fundo do quintal. Daqui não dá para ver a casca. -> END}
Na casca, dois riscos de faca, um mais alto que o outro. Os dois que fizeram, no ano 2.
Ao lado, mais baixo, uma marca que ele não conhece: uma linha curta que termina num pequeno círculo.
Alguém esteve aqui e ainda não entendeu.
* [Registrar o círculo no mapa.] # tend:presenca=1
  ~ map_note("casa_antiga", "Um círculo na árvore. Ela voltou aqui.", "mara")
  Aren copia a marca no canto do mapa, do jeito dela.
* [Só olhar.]
  Aren passa o dedo na casca, de leve, sem borrar.
- -> END

// ---------------------------------------------------------------- Cena 3
// Os registros de Ysra (roteiro, Cap. 3, Cena 3). Ela não entrega o que é
// pessoal; diz só o que pode: a oficina de instrumentos.
VAR cap3_ysra = false

== cap3_ysra ==
{cap3_ysra: Ysra levanta os olhos do livro e volta a ele. Já disse o que podia. -> END}
Uma mulher de óculos copia nomes de um livro para outro. Reconhece Aren antes de ele falar.
Você demorou. # fala:YSRA
Já ouvi isso. # fala:AREN
Vai ouvir mais. # fala:YSRA
Estou procurando Mara. # fala:AREN
Não posso entregar registros pessoais sem autorização. # fala:YSRA
* [Eu só quero saber onde ela está.] # tend:imposicao=1
  Eu só quero saber onde ela está. # fala:AREN
  Todos dizem isso quando querem saber mais do que deveriam. # fala:YSRA
* [Entendo.] # tend:presenca=1
  Entendo. # fala:AREN
  Ysra fecha o livro com o dedo marcando a página.
  Poucos entendem. # fala:YSRA
- Ysra marca a página com uma tira de papel antes de falar de novo.
~ cap3_ysra = true
Ela trabalhou alguns anos numa oficina de instrumentos de navegação. Perto do mercado. # fala:YSRA
Depois deixou a cidade. Para onde, eu não sei. # fala:YSRA
~ map_add("oficina", 1, "npc:ysra")
-> END

// ---------------------------------------------------------------- Cena 4
// O porto reconstruído (roteiro, Cap. 3, Cena 4). A decisão muda o porto no
// retorno (cap3_porto: "demolir", "preservar", "nada").
VAR cap3_porto = ""

== cap3_tovan ==
{cap3_porto != "": -> depois}
Um homem de mangas arregaçadas aponta para os armazéns do exército, à beira do rio. Os operários esperam a ordem dele.
Vamos derrubar até o inverno. # fala:TOVAN
Do outro lado, três moradores amarraram fitas nas portas dos armazéns.
Eles querem um memorial. # fala:TOVAN
Se preservarmos cada pedra que nos machucou, não teremos espaço para construir nada. # fala:TOVAN
E se derrubarmos tudo? # fala:AREN
Talvez finalmente consigamos morar aqui sem olhar para trás. # fala:TOVAN
Ele olha a armadura de Aren. Depois olha os armazéns.
* [Ajudar a derrubar.] # tend:imposicao=1
  ~ cap3_porto = "demolir"
  Aren pega uma alavanca. A primeira fita cai junto com a porta.
  Uma das moradoras recolhe a fita do chão e vai embora sem falar com ninguém.
* [Ficar com os moradores.] # tend:presenca=1
  ~ cap3_porto = "preservar"
  Aren vai até as portas com fita e fica ali.
  Tovan olha para ele por um tempo. Depois manda os operários para o outro cais.
  Hoje não. # fala:TOVAN
* [Não se envolver.] # tend:fuga=1
  ~ cap3_porto = "nada"
  Isso não é meu para decidir. # fala:AREN
  Tovan quase ri.
  Foi o que disseram quando construíram. # fala:TOVAN
- -> END
= depois
{cap3_porto == "demolir": Onde ficava o primeiro armazém, só o chão de pedra.}
{cap3_porto == "preservar": As fitas continuam nas portas. Alguém acrescentou outras.}
{cap3_porto == "nada": Tovan grita uma ordem. Ninguém olha para Aren.}
-> END
