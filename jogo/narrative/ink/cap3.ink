// CAPÍTULO 3 — A CIDADE QUE NÃO ESPERA (roteiro, revisão v1.2)
// Cena 1: a guarda do portão. Cena 5: Neris e as cartas.
// Técnicas: .claude/skills/roteiro-escolhas.
// cap3_neris_respeitou entra no cálculo do Final IV (estado-narrativo.md §6).

VAR cap3_procura = ""
VAR cap3_neris = ""
VAR cap3_neris_respeitou = false

// ---------------------------------------------------------------- Cena 1
== cap3_guarda ==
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

// Eco no Cap. 6: Neris escreveu para Mara depois da visita de Aren.
== cap6_neris ==
{cap3_neris == "pressionou": A Neris me escreveu. Disse que você pediu para ela abrir a gaveta.} # fala:MARA
{cap3_neris == "pressionou": Mara não diz mais nada sobre isso.}
{cap3_neris == "medo": A Neris me escreveu. Disse que você tinha medo de ler. Eu ri. Depois chorei. Nessa ordem.} # fala:MARA
{cap3_neris == "aceitou": A Neris me escreveu. Disse que você aceitou não ler. Eu precisei ler a carta dela duas vezes.} # fala:MARA
-> END
