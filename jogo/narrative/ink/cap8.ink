// CAPÍTULO 8 — O QUE FICA: a última decisão (roteiro, revisão v1.2)
// No alto do farol, ao pôr do sol. A pergunta de Mara espelha a do portão;
// a luz do farol passa três vezes (o tempo da escolha, como a corneta).
// Pesos 3: ponto de virada (estado-narrativo.md §5). O final é calculado do
// padrão inteiro, não desta escolha sozinha: nenhuma escolha isolada decide.
// Técnicas: .claude/skills/roteiro-escolhas.

// prologo_promessa e prologo_circulo vêm de prologo.ink
VAR cap8_decisao = ""
VAR cap8_gesto = ""

== cap8_ultima ==
Mara está no alto do farol. O sol está se pondo. Ela observa a costa.
Pensei que tivesse ido embora. # fala:MARA
Também pensei. # fala:AREN
E agora? # fala:MARA
Agora quero saber se ainda podemos conversar. # fala:AREN
Conversar não é o mesmo que voltar. # fala:MARA
Eu sei. # fala:AREN
Você aprendeu a dizer isso. # fala:MARA
Estou tentando aprender o que significa. # fala:AREN
Ela abre a portinhola da lanterna. A luz começa a girar sobre o mar.
{prologo_promessa == "neves": Da última vez, você me deu uma data.} # fala:MARA
{prologo_promessa == "nao_espere": Da última vez, você me mandou não esperar.} # fala:MARA
{prologo_promessa == "medo": Da última vez, você me disse que tinha medo.} # fala:MARA
{prologo_promessa == "silencio": Da última vez, você não respondeu.} # fala:MARA
Se eu pedir tempo, o que você faz? # fala:MARA
A luz passa pela janela uma vez.
* [Eu fico em Salmar. Até você decidir.] # tend:imposicao=3
  ~ cap8_decisao = "ficar"
  Eu fico em Salmar. Até você decidir. # fala:AREN
  Mara fecha a portinhola devagar.
  Você está me dando tempo ou está ocupando ele? # fala:MARA
  Aren abre a boca para responder. Não encontra a diferença.
* [Eu vou. E escrevo. Dessa vez, mando as cartas.] # tend:presenca=3
  ~ cap8_decisao = "cartas"
  Eu vou. E escrevo. Dessa vez, mando as cartas. # fala:AREN
  Mara fica um tempo olhando a luz girar.
  Todas? # fala:MARA
  Até as que eu tiver vergonha de mandar. # fala:AREN
  Ela ri pelo nariz, sem querer.
  Essas são as únicas que eu quero ler. # fala:MARA
* [Você não me deve tempo nenhum. Eu vou embora.] # tend:fuga=3
  ~ cap8_decisao = "partir"
  Você não me deve tempo nenhum. Eu vou embora. # fala:AREN
  Mara assente, como quem já tinha feito essa conta.
  Você sempre foi bom em ir embora com educação. # fala:MARA
* [Não dizer nada.] # silencio # tempo:16 # tend:fuga=2
  ~ cap8_decisao = "silencio"
  A luz passa a terceira vez. Aren não diz nada.
  Mara espera até a luz voltar ao mesmo ponto do mar.
  Treze anos e ainda é a mesma resposta. # fala:MARA
- Ela abre o mapa novo da costa sobre a mesa, ao lado do mapa antigo.
{prologo_circulo: No antigo, no canto, o círculo que ela desenhou continua lá.|No antigo, no canto, a mancha cinza do círculo que ele apagou.}
* [Desenhar um círculo no mapa dela.] # tend:presenca=1
  ~ cap8_gesto = "circulo"
  Aren pega o carvão. No mapa novo, num ponto onde a costa ainda está em branco, traça uma linha curta que termina num pequeno círculo.
  {prologo_circulo: Mara olha os dois círculos, o velho e o novo.|Mara olha o círculo. Depois a mancha cinza no mapa antigo.}
  {not prologo_circulo: Você deixou um.} # fala:MARA
  {prologo_circulo: Você não sabe o que tem aí.} # fala:MARA
  Não. # fala:AREN
* [Dobrar o mapa antigo e guardar.]
  ~ cap8_gesto = "guardar"
  Aren dobra o mapa antigo pelas mesmas marcas de sempre e guarda no casaco.
  O mapa novo de Mara fica aberto, sozinho, sobre a mesa.
* [Deixar o mapa antigo com ela.] # tend:fuga=1
  ~ cap8_gesto = "deixar"
  Aren empurra o mapa antigo para o lado dela da mesa.
  Isso não é seu para me dar de volta. # fala:MARA
  Ela não pega. Ele não pega.
- # cena:final
-> END
