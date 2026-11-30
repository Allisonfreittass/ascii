// CAPÍTULO 2 — A ESTRADA DAS CINZAS: as cenas 2, 3 e 4 do roteiro e a gente
// do caminho (world/stream/cinzas_life.gd põe tudo no mundo).
//   Cena 2 — a aldeia sem nome (opcional; o nome agora é de quem mora);
//   Cena 3 — os mapas queimados no posto (três coisas para olhar; a assinatura
//            de Aren; a palavra "porto"): grava cap2_mapas, que a Cena 2 do
//            Cap. 4 (Seris) já lê;
//   Cena 4 — o abrigo: um velho e uma fogueira durante a tempestade (a fogueira
//            fica: descanso e atributos);
//   e os viajantes da estrada, os saqueadores e a mina.
// Técnicas: .claude/skills/roteiro-escolhas.

VAR cap2_posto_mapas = false
VAR cap2_posto_registro = false
VAR cap2_posto_mesa = false
VAR cap2_aldeia = ""
VAR cap2_abrigo = false
VAR cap2_mina = false
VAR cap2_viajantes = ""

// ---------------------------------------------------------------- Cena 3
== cap2_posto_mapas ==
{cap2_posto_mapas: Os mapas continuam no chão, onde ele deixou. Ninguém vai vir buscar. -> END}
Um posto de cartografia militar. Pranchetas viradas, um baú arrombado, papel queimado grudado na lama.
Aren pega um mapa pela ponta que não queimou. O traço é firme, as distâncias certas.
No canto, a assinatura. A dele.
~ cap2_posto_mapas = true
-> fim
= fim
{cap2_posto_mapas and cap2_posto_registro and cap2_posto_mesa: -> cap2_posto_entende}
-> END

== cap2_posto_registro ==
{cap2_posto_registro: O livro de registros continua aberto na mesma página. -> END}
Um livro de registros, a capa molhada. Uma operação de reconhecimento, ano 10.
"Resistência na região indicada. Baixas entre civis: muitas. Número a confirmar."
Embaixo, a lista dos mapas usados. Aren conhece os números. Eram os dele.
~ cap2_posto_registro = true
-> cap2_posto_mapas.fim

== cap2_posto_mesa ==
{cap2_posto_mesa: A mesa de campanha continua de pé. O mapa grande, queimado no meio. -> END}
Na mesa de campanha, um mapa grande pregado com facas. Setas a carvão, de cima para baixo, até a água.
O nome da região queimou. Sobrou o fim de uma palavra: "...PORTO".
~ cap2_posto_mesa = true
-> cap2_posto_mapas.fim

== cap2_posto_entende ==
Aren junta as três coisas: o mapa dele, o registro, a seta até a água.
Ele não comandou nada. Ele desenhou onde ficavam as casas, os poços, a estrada boa para as carroças.
Alguém usou.
* [Guardar o registro.] # tend:presenca=2
  ~ cap2_mapas = true
  Aren arranca a página do livro e guarda junto do mapa antigo. Não sabe ainda para quê.
  ~ map_note("posto", "Os meus mapas. A operação do porto.", "pessoal")
* [Queimar o que sobrou.] # tend:fuga=1
  ~ cap2_mapas = true
  Aren junta os papéis e põe fogo. Demora menos do que deveria.
  ~ map_note("posto", "Posto queimado.", "neutro")
* [Deixar tudo onde está.] # tend:imposicao=1
  ~ cap2_mapas = true
  Aren larga o mapa no chão, com a assinatura para baixo.
  ~ map_note("posto", "Posto de cartografia. Abandonado.", "militar")
- -> END

// ---------------------------------------------------------------- Cena 2
== cap2_aldeia_moradora ==
{cap2_aldeia != "": -> depois}
Uma mulher carrega água do poço. Não para quando Aren chega; ele anda do lado dela.
Esta aldeia não está no meu mapa. # fala:AREN
Estava. Com outro nome. # fala:MORADORA
Qual era? # fala:AREN
O nome anterior pertencia a quem mandava aqui. # fala:MORADORA
E agora? # fala:AREN
Agora pertence a quem mora. # fala:MORADORA
Ela põe o balde no chão.
Pouso. Porque a gente parou aqui. # fala:MORADORA
* [Escrever "Pouso" no mapa.] # tend:presenca=2
  ~ cap2_aldeia = "novo"
  Aren escreve com a letra que usa para os nomes de lugar. A mulher olha, não diz nada, pega o balde.
* [Escrever os dois nomes, o velho e o novo.] # tend:imposicao=1
  ~ cap2_aldeia = "dois"
  Aren escreve "Pouso" e, embaixo, entre parênteses, o nome antigo, Ardel.
  A mulher vê o parêntese. Pega o balde sem comentar.
* [Não escrever nada.] # tend:fuga=1
  ~ cap2_aldeia = "nenhum"
  Aren guarda o carvão. O lugar continua em branco no mapa.
- A aldeia continua do mesmo jeito. O mapa é que mudou.
~ map_add("aldeia", 2, "npc:moradora")
-> END
= depois
{cap2_aldeia == "novo": A mulher que carregava água acena com o queixo, de longe. Pouso.}
{cap2_aldeia == "dois": A mulher passa por Aren com o balde. Não olha para o mapa dele.}
{cap2_aldeia == "nenhum": A mulher tira água do poço. Ninguém pergunta o que ele escreveu.}
-> END

== cap2_aldeia_ferreiro ==
Um homem bate uma enxada torta numa pedra, porque não tem bigorna.
A gente fez as casas com as pedras do posto. # fala:HOMEM
Ele aponta o sul com o queixo, para a estrada.
O que o exército deixou, a gente usou. É o mínimo. # fala:HOMEM
-> END

== cap2_aldeia_menina ==
Uma menina conta pedras num muro baixo. Para no sete e começa de novo.
Você é soldado? # fala:MENINA
Fui. # fala:AREN
Ela pensa.
E agora é o quê? # fala:MENINA
Aren não tem resposta pronta. A menina volta a contar.
-> END

// ---------------------------------------------------------------- Cena 4
== cap2_abrigo ==
{cap2_abrigo: O velho cutuca o fogo. Senta, se quiser. -> END}
A chuva aperta. Entre as ruínas, uma casa ainda tem meio telhado. Dentro, um velho tenta manter uma fogueira pequena acesa.
Você está indo para algum lugar? # fala:VELHO
Lúmen. # fala:AREN
Conhece alguém lá? # fala:VELHO
Conhecia. # fala:AREN
O velho coloca mais madeira no fogo.
Então talvez esteja indo para o lugar errado. # fala:VELHO
Aren não responde.
~ cap2_abrigo = true
A chuva continua. O fogo também.
-> END

// ---------------------------------------------------------------- a estrada
== cap2_viajantes ==
{cap2_viajantes != "": -> depois}
Um homem empurra uma carroça de mão; uma mulher anda atrás, com uma criança dormindo no ombro. Param quando veem a espada.
Vamos para o oeste. Disseram que a ponte abriu. # fala:VIAJANTE
{cap1_garran_fim != "": Abriu.} # fala:AREN
{cap1_garran_fim == "": Ainda não. Tem um homem nela.} # fala:AREN
A mulher ajeita a criança no ombro.
* [Dar o pão que tem.] # tend:presenca=1
  ~ cap2_viajantes = "pao"
  Aren tira o pão duro do bolso. O homem pega sem cerimônia e divide em três.
* [Avisar dos saqueadores na mina.] # tend:presenca=1
  ~ cap2_viajantes = "aviso"
  Tem gente armada perto da mina. Passem longe, pela beira do campo. # fala:AREN
  O homem olha para a mina, depois para Aren, e muda a carroça de lado na estrada.
* [Seguir.] # tend:fuga=1
  ~ cap2_viajantes = "seguiu"
  Aren acena e segue. Eles esperam ele passar antes de voltar a andar.
- -> END
= depois
O homem da carroça de mão levanta a mão quando Aren passa. Não para de empurrar.
-> END

== cap2_mina ==
{cap2_mina: A boca da mina continua escura. A água não mexe. -> END}
Logo na entrada da mina, acima da água, uma prateleira de pedra com uma caixa de lata.
Dentro, a ração de uma semana que ninguém veio buscar e uma lista de nomes de mineiros. Metade riscada.
~ cap2_mina = true
Aren leva o pão, duro como a lata. Deixa a lista. # item:pao_duro
O nome de quem escreveu a lista está no fim, sem risco. # ponto:cinzas_mina
-> END
