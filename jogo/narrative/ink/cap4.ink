// CAPÍTULO 4 — OS QUE FICARAM (roteiro, Cap. 4). Porto Velho.
// Cena 1: a barricada (Seris e Tovan). Cena 2: depois do confronto (o jogo
// grava cap4_seris: "derrotou", "protegeu", "correntes" ou "recuou").
// Cena 3: o memorial. Cena 4: o caminho para Salmar (documentos de Edran).
// Técnicas: .claude/skills/roteiro-escolhas.

VAR cap4_resposta = ""
VAR cap4_seris = ""
VAR cap4_memorial = ""
VAR cap4_edran = false
// do Cap. 2 (os mapas queimados no posto); o Cap. 2 ainda não grava, então
// fica falso até lá
VAR cap2_mapas = false

// ---------------------------------------------------------------- Cena 1
== cap4_barricada ==
{cap4_resposta != "": -> depois}
Carroças viradas e caixotes fecham a passagem para a costa. Dos dois lados, gente parada, esperando quem vai ceder.
Uma mulher de cabelo curto aponta para os armazéns. Do outro lado, Tovan, com as mangas arregaçadas.
Você está construindo sobre os mortos. # fala:SERIS
Estou construindo para os vivos. # fala:TOVAN
Os vivos também estavam aqui quando vocês chegaram. # fala:SERIS
Aren conhece os armazéns. Dormiu num deles, no ano 10, com a unidade de reconhecimento. Conhece também o rosto dela, mais novo, entre os moradores daquele tempo.
Ela olha para ele. Para o manto. Para o que o manto não cobre.
Você estava aqui. # fala:SERIS
Estava. # fala:AREN
A poucas horas de Lúmen. E não foi até lá. # fala:SERIS
Os moradores param de falar. Tovan também.
* [Eu tinha ordens.] # tend:imposicao=1
  ~ cap4_resposta = "ordens"
  Eu tinha ordens. # fala:AREN
  Todos tinham. As ordens nunca moram em lugar nenhum. # fala:SERIS
* [Eu sei.] # tend:presenca=1
  ~ cap4_resposta = "sei"
  Eu sei. # fala:AREN
  Seris espera mais alguma coisa. Não vem.
  Pelo menos isso você sabe. # fala:SERIS
* [Não dizer nada.] # silencio # tempo:10 # tend:fuga=1
  ~ cap4_resposta = "silencio"
  Aren não responde.
  Uma gaivota pousa na barricada e vai embora.
- Então sabe por que não quero vocês reconstruindo nada. # fala:SERIS
Não vim por causa do porto. # fala:AREN
Todos dizem que vieram por outra coisa. # fala:SERIS
Ela sobe na barricada e aponta os armazéns com o queixo.
Quer passar? Passe por onde vocês passaram. Pelos armazéns. # fala:SERIS
-> END
= depois
{cap4_seris == "": Seris está de pé na barricada. Não desce para falar com ele.}
{cap4_seris != "": A barricada continua lá. Ninguém está de guarda nela.}
-> END

// ---------------------------------------------------------------- Cena 2
== cap4_depois ==
{cap4_seris == "derrotou": -> derrota}
{cap4_seris == "protegeu": -> protegeu}
{cap4_seris == "correntes": -> correntes}
{cap4_seris == "recuou": -> recuou}
-> END
= derrota
Seris se senta no chão, entre as caixas caídas. Não larga a faca, mas também não a levanta.
Você não é o único que voltou cheio de histórias. # fala:SERIS
* [Eu fiz o que precisava.] # tend:imposicao=1
  Eu fiz o que precisava. # fala:AREN
  Todos fizeram. # fala:SERIS
* [Eu não sabia o que vocês estavam passando.] # tend:fuga=1
  Eu não sabia o que vocês estavam passando. # fala:AREN
  Você não precisava saber tudo. Só precisava olhar. # fala:SERIS
* [Eu sabia que alguém pagaria o preço. Só não quis olhar.] # tend:presenca=2
  Eu sabia que alguém pagaria o preço. Só não quis olhar. # fala:AREN
  Seris olha para ele por muito tempo. Não o perdoa.
  Pelo menos agora você está olhando. # fala:SERIS
- {cap2_mapas: Aren diz que os mapas da ocupação eram dele. Seris escuta em silêncio. Não muda o que ela sente. Muda o que ele sabe que ela sabe.}
-> END
= protegeu
Os moradores que estavam presos atrás da carga saem um por um. Ninguém agradece em voz alta.
Seris abaixa a faca. Olha para eles, depois para ele.
Você ficou na frente deles. # fala:SERIS
Alguém tinha que ficar. # fala:AREN
No ano 10, ninguém ficou. # fala:SERIS
Ela desce da passarela e vai embora pelo cais, sem pressa.
-> END
= correntes
A última corrente cai na água. Os barcos se soltam devagar e a maré os afasta do cais.
Seris para no meio de um golpe e olha os barcos.
Você abriu outra saída. # fala:SERIS
Ninguém precisava passar por cima de ninguém. # fala:AREN
Agora eles vão dizer que fui eu que deixei os barcos irem. # fala:SERIS
Ela quase ri. Não ri.
-> END
= recuou
Aren dá um passo para trás. Depois outro. Seris abaixa a faca só quando ele está fora dos armazéns.
Volte quando souber o que veio fazer. # fala:SERIS
Ela some entre as caixas. Ele vai encontrá-la de novo.
-> END

// ---------------------------------------------------------------- Cena 3
== cap4_memorial ==
{cap4_memorial != "": As pedras continuam no mesmo lugar. Alguém pôs flores secas na base. -> END}
Um memorial feito com pedras das muralhas antigas. Em cada pedra, nomes riscados a faca.
Civis. Soldados. Crianças. Alguns nomes estão pela metade: a pessoa que gravava parou, ou não sabia o resto.
"MAR..." "...ENA" "O FILHO DE TÉO".
* [Registrar os nomes no mapa.] # tend:presenca=2
  ~ cap4_memorial = "registrou"
  ~ map_note("memorial", "Nomes pela metade. Ninguém para completar.", "pessoal")
  Aren copia os nomes como estão. Não completa nenhum.
* [Completar um dos nomes.] # tend:imposicao=2
  ~ cap4_memorial = "completou"
  Aren risca com a ponta da faca o resto de um nome que ele acha que sabe.
  Uma mulher que varria ali perto para de varrer.
  Não era esse. # fala:MORADORA
* [Ler e seguir.]
  ~ cap4_memorial = "leu"
  Aren lê todos. Demora mais do que esperava.
- -> END

// ---------------------------------------------------------------- Cena 4
== cap4_tovan ==
{cap4_seris == "": -> antes}
{cap4_edran: Tovan está ocupado com os operários. Acena de longe. -> END}
Tovan enrola uma planta do porto quando Aren chega.
A passagem costeira está meio debaixo d'água. A maré não deixa passar com carga. # fala:TOVAN
Tem uma rota por dentro das estruturas militares. Os túneis do armazém velho. # fala:TOVAN
Ele estende uma pasta de couro, úmida nas bordas.
Achamos isso lá dentro. É do capelão. Edran. # fala:TOVAN
Os papéis falam de uma catedral ao norte dos armazéns, onde o chão afunda e a água entrou, e de um homem que não foi embora quando todos foram.
Ele ainda vive lá. Dizem. # fala:TOVAN
~ cap4_edran = true
~ map_add("tuneis", 1, "npc:tovan")
-> END
= antes
Enquanto Seris estiver naquela barricada, ninguém passa. Nem eu. # fala:TOVAN
-> END
