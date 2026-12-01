// CAPÍTULO 6 — a costa de Salmar com gente trabalhando (world/stream/salmar_life.gd).
// Não são as quatro perspectivas sobre Mara (cap6_salmar.ink): é a vida da
// vila, que segue sem saber de Aren. Mara aparece de passagem, de lado.

VAR cap6_remendeiro = false
VAR cap6_salgadeira = false
VAR cap6_praia = false
VAR cap6_cesto = false

== cap6_remendeiro ==
{cap6_remendeiro: O velho passa a agulha de madeira, puxa, dá o nó. Não levanta os olhos. -> END}
Um velho remenda uma rede estendida na areia. A agulha de madeira entra e sai sem ele olhar.
Rasga sempre no mesmo lugar. Onde segura mais peso. # fala:VELHO
Ele dá um nó e corta o fio com o dente.
O senhor veio de longe. Dá pra ver pelo jeito de pisar na areia. Pisa como quem espera o chão fugir. # fala:VELHO
* [Perguntar se ele sempre viveu aqui.]
  Sempre. Vi a guerra passar ao largo, num barco cheio de bandeira. Nem parou. # fala:VELHO
  A gente rezou pra ela não parar. Ela não parou. Às vezes Deus ouve, às vezes é só o vento. # fala:VELHO
* [Sentar e olhar o mar com ele.] # tend:presenca=1
  Aren se senta ao lado da rede. O velho não diz nada. As ondas dizem por ele.
  Depois de um tempo, ele empurra uma ponta da rede para Aren segurar. Aren segura.
- ~ cap6_remendeiro = true
-> END

== cap6_salgadeira ==
{cap6_salgadeira: A mulher esfrega sal num peixe aberto. As mãos dela são brancas até o pulso. -> END}
Uma mulher abre peixes com uma faca curta e esfrega sal por dentro. Pendura cada um no varal, pela cauda.
Três dias de sol e ele dura o inverno inteiro. Peixe é como gente: o sal conserva, mas muda o gosto. # fala:MULHER
Ela pendura mais um.
Se for subir pro farol, manda a moça de lá comer. Ela esquece quando está desenhando. # fala:MULHER
Ela não espera resposta. Já está abrindo o próximo.
~ cap6_salgadeira = true
-> END

== cap6_praia ==
{cap6_praia: As crianças correm até a onda chegar e voltam gritando antes dela. -> END}
Duas crianças correm atrás da onda quando ela volta e fogem dela quando ela vem.
Quem molhar o pé perde! # fala:MENINA
A onda vem mais longe dessa vez. As duas molham os pés. As duas riem. Ninguém perdeu.
~ cap6_praia = true
-> END

== cap6_cesto ==
{cap6_cesto: O pescador ajeita o cesto nas costas e segue. -> END}
Um pescador passa com um cesto de peixe nas costas, o corpo inclinado para a frente pelo peso.
Com licença, cavaleiro. Peixe não espera. # fala:PESCADOR
Ele para dois passos depois.
É o homem do mapa? Do farol? Ela falou que um dia ia aparecer alguém com cara de quem andou demais. # fala:PESCADOR
Ele segue sem esperar a resposta.
~ cap6_cesto = true
-> END
