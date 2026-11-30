// PARTE V — OS FINAIS e a última cena (roteiro §24–27 e §29).
// O jogo calcula o final do padrão inteiro (NarrativeState.compute_ending) e
// abre um destes nós depois de cap8_ultima. A direção (câmera, hora, luz,
// quem anda para onde) fica em world/cinematics/ending.gd; aqui só o texto.
// A última linha de cada final emite # cena:final_fim; a última cena,
// # cena:creditos.

// ---------------------------------------------------------------- Final I
== final_I ==
Mara se senta no parapeito da lanterna. Fala da casa, dos mapas, da partida. Lembra de tudo, mas fala como quem conta a história de outra mulher.
Você fala dela como se fosse outra pessoa. # fala:MARA
Talvez seja. # fala:AREN
E você? # fala:MARA
Aren olha para a praia.
Também. # fala:AREN
Ela aponta o banco ao lado. Ele se senta.
Falam de coisas pequenas. O tempo, o farol, os barcos que saem cedo, os mapas que ainda faltam.
Mais tarde, Aren ajuda a ajustar um instrumento de navegação. Ela mostra onde apertar. Ele aperta.
{prologo_gesto == "bussola": Em algum momento, ele fala da bússola que ela deu no portão.|Em algum momento, ele fala da estrada que os dois desenhavam juntos.}
Mara escuta. Não comenta. Volta a falar do farol.
Os dois ficam olhando o mar.
Aren não recuperou nada. Mas parou de pedir que ela reconhecesse quem ele lembra ter sido. # cena:final_fim
-> END

// ---------------------------------------------------------------- Final II
== final_II ==
Mara fecha a portinhola da lanterna e fica de frente para ele.
Eu gostei de conhecer você. # fala:MARA
Gostou? # fala:AREN
Gostei. E gostei de quem você foi durante algum tempo. # fala:MARA
Isso não é suficiente? # fala:AREN
Não para construir uma vida juntos. # fala:MARA
Aren abaixa a cabeça.
Entendo. # fala:AREN
Não precisa entender agora. # fala:MARA
Tudo bem. # fala:AREN
Ela tira de uma gaveta uma cópia do mapa da costa e entrega a ele.
Você sempre gostou de registrar caminhos. # fala:MARA
Aren aceita. Os dois se despedem na escada. # cena:final_fim
-> END

== final_II_luz ==
Ele não olha para trás logo.
Quando olha, a luz continua acesa.
Não é um convite. É apenas uma luz. # cena:final_fim
-> END

// ---------------------------------------------------------------- Final III
== final_III ==
Mara não abre a portinhola. Fica de costas para o mar.
Você voltou querendo que eu entendesse tudo. # fala:MARA
Estou tentando explicar. # fala:AREN
Não. Está tentando me convencer. # fala:MARA
Eu mudei. # fala:AREN
Talvez. # fala:MARA
Então por que não podemos tentar? # fala:AREN
Porque não quero. # fala:MARA
Aren dá um passo. Começa a falar de novo, mais baixo, como se o volume fosse o problema.
Você ainda está fazendo isso. # fala:MARA
O quê? # fala:AREN
Decidindo o que eu deveria sentir. # fala:MARA
Ela desce a escada. Não bate a porta lá embaixo. Só fecha. # cena:final_fim
-> END

== final_III_aurora ==
Aren fica no farol a noite inteira.
Quando amanhece, a luz se apaga sozinha. # cena:final_fim
-> END

// ---------------------------------------------------------------- Final IV
== final_IV ==
Mara não olha para ele. Olha para a luz girando sobre a água.
Não sei se consigo confiar em você. # fala:MARA
Eu sei. # fala:AREN
Não quero voltar a ser quem eu era. # fala:MARA
Não quero que volte. # fala:AREN
Não sei se ainda amo você. # fala:MARA
Aren olha para ela.
Também não sei o que isso significa agora. # fala:AREN
Mara se aproxima da janela.
E se não der certo? # fala:MARA
Então teremos tentado. # fala:AREN
Você não vai prometer que ficará? # fala:MARA
Aren pensa antes de responder.
Posso prometer que não vou usar essa promessa para decidir por você. # fala:AREN
Mara segura a mão dele. Não há beijo.
Os dois descem a escada juntos. # cena:final_fim
-> END

// ---------------------------------------------------------------- Última cena (§29)
== ultima_cena ==
Aren abre o mapa antigo.
A região da costa está incompleta.
Ele pega o carvão e começa a registrar os caminhos novos: a passagem na serra, a vila, a estrada antiga, o farol.
Encontra o espaço vazio onde o mapa terminava no mar.
Desta vez, não tenta preenchê-lo. # cena:mapa_branco
Deixa o espaço em branco. # cena:creditos
-> END
