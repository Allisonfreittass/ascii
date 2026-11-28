// CAPÍTULO 6 — Cena 5: O passado de Mara (roteiro, revisão v1.2)
// A resposta depende de jogo_mara_vida, sorteada no novo jogo ("sozinha" ou
// "com_alguem"): a vida dela não é decidida por Aren.
// Insistir sobre o relacionamento é ponto de virada (imposição 3) e marca
// cap6_insistiu_relacionamento, que fecha o Final IV (estado-narrativo.md §6).
// Técnicas: .claude/skills/roteiro-escolhas.

VAR jogo_mara_vida = ""
VAR cap6_passado = ""
VAR cap6_insistiu_relacionamento = false

== cap6_passado ==
Mara conserta uma rede de pesca enquanto fala. Não olha para ele.
Depois de Lúmen, eu conheci uma pessoa. # fala:MARA
Ele era diferente de você. # fala:MARA
Imagino. # fala:AREN
Não estou dizendo isso para machucar. # fala:MARA
Eu sei. # fala:AREN
Eu fui feliz por algum tempo. # fala:MARA
* [Você ainda está com ele?]
  ~ cap6_passado = "perguntou"
  Você ainda está com ele? # fala:AREN
  Ela termina o nó antes de responder.
  {jogo_mara_vida == "com_alguem": Estou. Ele sabe que você está aqui. Eu contei.} # fala:MARA
  {jogo_mara_vida == "com_alguem": Ele perguntou se eu queria que ele fosse para o barco por uns dias. Eu disse que não.} # fala:MARA
  {jogo_mara_vida != "com_alguem": Não. Acabou faz dois anos. Ele foi para o sul.} # fala:MARA
  {jogo_mara_vida != "com_alguem": Não foi por sua causa. Quero que isso fique claro.} # fala:MARA
* [Quer me contar dele?] # tend:presenca=1
  ~ cap6_passado = "contar"
  Quer me contar dele? # fala:AREN
  Mara para as mãos na rede.
  Ele cantarolava consertando as coisas. Errava a letra sempre no mesmo lugar. # fala:MARA
  E nunca me pediu para esperar por nada. # fala:MARA
  {jogo_mara_vida == "com_alguem": Ainda não pede.} # fala:MARA
* [Escutar.] # tend:presenca=1
  ~ cap6_passado = "escutou"
  Aren não pergunta nada. Pega a outra ponta da rede e segura.
  Mara olha as mãos dele, depois volta ao nó.
  {jogo_mara_vida == "com_alguem": Eu ainda estou com ele. Achei que você ia perguntar.} # fala:MARA
  {jogo_mara_vida != "com_alguem": Acabou. Achei que você ia perguntar.} # fala:MARA
  Pensei em perguntar. # fala:AREN
- Agora sou outra pessoa. # fala:MARA
Uma onda maior bate nas pedras lá embaixo.
* [Fico feliz que você não ficou sozinha.] # tend:presenca=2
  Fico feliz que você não ficou sozinha. # fala:AREN
  Mara para de vez. Olha para ele pela primeira vez na cena.
  Você está dizendo isso para mim ou para você? # fala:MARA
  Para os dois. # fala:AREN
  Ela assente, devagar. Volta à rede.
* [Ele te fazia feliz? Mais do que eu?] # tend:imposicao=3
  ~ cap6_insistiu_relacionamento = true
  Ele te fazia feliz? Mais do que eu? # fala:AREN
  As mãos de Mara param. Ela solta a rede no chão.
  Você atravessou treze anos para me fazer essa pergunta? # fala:MARA
  Aren não responde.
  Eu não vou medir ele por você. Nem você por ele. # fala:MARA
* [Não dizer nada.] # silencio # tempo:12 # tend:fuga=1
  As ondas batem mais duas vezes. Aren não diz nada.
  Mara amarra o último nó e corta a linha com os dentes.
- Não vivi esses anos só para que você tivesse uma resposta quando voltasse. # fala:MARA
-> END
