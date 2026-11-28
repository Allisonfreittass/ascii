// CAPÍTULO 2 — Cena 1: O reconhecimento (roteiro, revisão v1.2)
// Elian, que perdeu a perna na retirada, ouviu a versão que os soldados contam
// da noite em que Oren ficou para trás. Técnicas: .claude/skills/roteiro-escolhas.
// Ecos: cap2_elian volta no Cap. 6, Cena 4 (a confissão a Mara).

VAR cap2_elian = ""
VAR cap2_elian_gesto = ""

== cap2_elian ==
{cap2_elian != "": Elian bate o pino da roda, duas vezes, como quem bate numa porta. Não levanta os olhos. -> END}
Você sabe usar essas ferramentas? # fala:ELIAN
Depende. # fala:AREN
De quê? # fala:ELIAN
Do que precisa ser consertado. # fala:AREN
Elian ri. Aren segura a carroça enquanto ele bate o pino da roda.
Depois de algum tempo, Elian para de bater e olha para ele.
Aren? # fala:ELIAN
Elian. # fala:AREN
Pensei que tivesse morrido. # fala:ELIAN
Quase. # fala:AREN
Quase é um lugar muito populoso ultimamente. # fala:ELIAN
Elian bate na perna de madeira com o martelo, duas vezes, como quem bate numa porta.
Retirada de Varn. Ficou lá. # fala:ELIAN
{cap1_oren_registro == "justificativa": Vi o que você escreveu na capela. A tinta ainda estava fresca.} # fala:ELIAN
Ele volta a bater o pino. Não olha para Aren quando pergunta.
Você se lembra daquela noite? A do Oren? # fala:ELIAN
Eu não estava lá. Só sei o que contam. # fala:ELIAN
* [Fiz o que precisava.] # tend:imposicao=1
  ~ cap2_elian = "precisava"
  Fiz o que precisava. # fala:AREN
  Elian para o martelo no ar.
  Era o que o comandante dizia. # fala:ELIAN
  Ele bate na perna de madeira, uma vez.
  Também fizeram o que precisavam comigo. # fala:ELIAN
  Volta ao pino. As batidas ficam mais fortes.
* [Não quero falar sobre isso.] # tend:fuga=1
  ~ cap2_elian = "evitou"
  Não quero falar sobre isso. # fala:AREN
  Tudo bem. Ninguém quer. # fala:ELIAN
  Por isso a história que ficou é a deles. # fala:ELIAN
  Nos acampamentos, contam que você nem olhou para trás. # fala:ELIAN
  Aren não corrige.
* [Ele chamou meu nome. Eu ouvi.] # tend:presenca=2
  ~ cap2_elian = "confessou"
  Ele chamou meu nome. Eu ouvi. # fala:AREN
  O martelo fica parado.
  Eu olhei para trás. O comandante gritou. Eu continuei andando. # fala:AREN
  Elian fica um tempo olhando a roda.
  Contam que você nem olhou. # fala:ELIAN
  Olhei. Não sei se é melhor ou pior. # fala:AREN
  Pior. # fala:ELIAN
  Ele diz isso sem raiva.
  Agora somos dois carregando. # fala:ELIAN
* [Não dizer nada.] # silencio # tempo:12 # tend:fuga=1
  ~ cap2_elian = "silencio"
  Elian bate o pino até o fim. Aren não diz nada.
  Entendi. # fala:ELIAN
  Ele não diz o que entendeu.
- Elian tenta subir no banco da carroça. A perna de madeira escorrega no degrau.
* [Oferecer o ombro.] # tend:presenca=1
  ~ cap2_elian_gesto = "ombro"
  Aren se abaixa. Elian hesita, depois apoia a mão no ombro dele e sobe.
  Na retirada, ninguém me ofereceu isso. # fala:ELIAN
  Ele não agradece. Não precisa.
* [Segurar a carroça e olhar para o outro lado.]
  ~ cap2_elian_gesto = "carroca"
  Aren segura a roda. Elian sobe sozinho, devagar, e finge que não demorou.
* [Pegar a mochila e seguir.] # tend:fuga=1
  ~ cap2_elian_gesto = "seguiu"
  Aren pega a mochila. Atrás dele, a perna de madeira escorrega de novo no degrau.
  Ele ouve. Não volta.
- # cena:fim_elian
-> END

// Eco no Cap. 6, Cena 4: como Aren conta a noite de Oren a Mara.
== cap6_oren ==
{cap2_elian == "confessou": Ele chamou meu nome. Eu já contei isso uma vez, para o Elian. Achei que da segunda fosse mais fácil.} # fala:AREN
{cap2_elian == "precisava": Fiz o que precisava.} # fala:AREN
{cap2_elian == "precisava": Mara não responde. Aren ouve a própria frase e percebe de quem ela era.}
{cap2_elian == "evitou" || cap2_elian == "silencio": Teve um homem. Oren. Ele ficou para trás.} # fala:AREN
{cap2_elian == "evitou" || cap2_elian == "silencio": É a primeira vez que diz o nome em voz alta desde a capela.}
{cap2_elian_gesto == "ombro": Elian mancava. Eu ajudei ele a subir numa carroça. Pareceu pouco. Era o que eu tinha.} # fala:AREN
-> END
