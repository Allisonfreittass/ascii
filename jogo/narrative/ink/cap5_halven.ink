// CAPÍTULO 5 — sinais de vida em Halven (roteiro §18: "Aren encontra sinais
// de que alguém continua vivendo ali"). O canto de Edran no degrau seco e a
// mulher que deixa pão na porta (world/stream/halven_life.gd).

VAR cap5_cama = false
VAR cap5_livros = false
VAR cap5_padeira = false

== cap5_cama ==
{cap5_cama: O cobertor continua dobrado em quatro. A caneca, virada para baixo. -> END}
Uma cama de palha no degrau seco, rente ao altar. Um cobertor de soldado, dobrado em quatro, com as pontas certas.
Ao lado, uma tigela com pão duro e uma caneca virada para baixo, para a cinza não entrar.
Alguém dorme aqui. Alguém que ainda dobra o cobertor como mandaram.
~ cap5_cama = true
-> END

== cap5_livros ==
{cap5_livros: As páginas secaram um pouco mais. A letra do fim continua pequena. -> END}
Livros abertos sobre as pedras do degrau, secando. As páginas onduladas como água parada.
Alguém tirou cada um da nave e abriu na mesma parte: listas de nomes. Batismos. Casamentos. Enterros.
Os últimos enterros estão todos na mesma letra. Uma letra cada vez menor.
~ cap5_livros = true
-> END

== cap5_padeira ==
{cap5_padeira: -> cap5_padeira_depois}
Uma mulher deixa um cesto coberto com pano na soleira. Não entra.
Ele não sai mais. A gente deixa pão. De manhã o cesto está vazio e o pano dobrado. # fala:MULHER
Você o conhece? # fala:AREN
Ele enterrou meu marido. E o marido da minha irmã. E todo mundo que veio depois. # fala:MULHER
Ela olha a água escura lá dentro.
Diz pra ele que hoje é de centeio. Ele não pergunta. Mas eu digo. # fala:MULHER
~ cap5_padeira = true
-> END
== cap5_padeira_depois ==
{cap5_edran == "": A mulher do pão arruma o pano sobre o cesto. Não olha para dentro. -> END}
Ele comeu tudo hoje. Fazia tempo que não comia tudo. # fala:MULHER
-> END
